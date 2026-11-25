require "../../src/lipgloss"
require "json"

# Crystal side of the list/tree fuzz sweep. Mirrors tools/parity_fuzz/list_probe_test.go.
module ListFuzzRunner
  extend self

  def style_for(expr : String) : Lipgloss::Style
    s = Lipgloss::Style.new
    return s if expr.empty?

    expr.split(',').each do |op|
      key, _, value = op.partition(':')
      case key
      when "bold"      then s = s.bold
      when "italic"    then s = s.italic
      when "underline" then s = s.underline
      when "fg"        then s = s.foreground(value)
      when "bg"        then s = s.background(value)
      when "pad"       then s = s.padding(value.to_i32)
      else
        raise "unknown style op #{op}"
      end
    end
    s
  end

  def build_list(items : Array(JSON::Any)) : Lipgloss::List::List
    l = Lipgloss::List.new
    items.each do |item|
      if nested = item.as_a?
        l = l.item(build_list(nested))
      else
        l = l.item(item.as_s)
      end
    end
    l
  end

  def build_tree(items : Array(JSON::Any)) : Lipgloss::Tree::Tree
    t = Lipgloss::Tree.new
    items.each do |item|
      if nested = item.as_a?
        t = t.child(build_tree(nested))
      else
        t = t.child(item.as_s)
      end
    end
    t
  end

  def list_enumerator(name : String) : Lipgloss::List::Enumerator
    items_fn = case name
               when "dash"     then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.dash(items, index) }
               when "bullet"   then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.bullet(items, index) }
               when "asterisk" then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.asterisk(items, index) }
               when "arabic"   then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.arabic(items, index) }
               when "roman"    then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.roman(items, index) }
               when "alphabet" then ->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.alphabet(items, index) }
               else
                 raise "unknown list enumerator #{name}"
               end
    items_fn
  end

  def tree_enumerator(name : String) : Lipgloss::Tree::Enumerator
    case name
    when "default"
      ->(children : Lipgloss::Tree::Children, index : Int32) { Lipgloss::Tree.default_enumerator(children, index) }
    when "rounded"
      ->(children : Lipgloss::Tree::Children, index : Int32) { Lipgloss::Tree.rounded_enumerator(children, index) }
    else
      raise "unknown tree enumerator #{name}"
    end
  end

  def run(cases_path : String, out_path : String)
    results = {} of String => String
    File.each_line(cases_path) do |line|
      next if line.strip.empty?

      c = JSON.parse(line)
      id = c["id"].as_s
      items = c["items"].as_a
      ops = c["ops"].as_a.map(&.as_s)

      results[id] = if id.starts_with?("tree")
                      run_tree(items, ops)
                    else
                      run_list(items, ops)
                    end
    end

    File.write(out_path, results.to_json)
    puts "crystal list/tree: #{results.size} cases -> #{out_path}"
  end

  private def run_list(items : Array(JSON::Any), ops : Array(String)) : String
    l = build_list(items)
    ops.each do |op|
      key, _, value = op.partition(':')
      case key
      when "enum"   then l = l.enumerator(list_enumerator(value))
      when "indent" then l = l.indenter(->(_items : Lipgloss::List::Items, _index : Int32) { " " * value.to_i32 })
      when "is"     then l = l.item_style(style_for(value))
      when "es"     then l = l.enumerator_style(style_for(value))
      when "ind"    then l = l.indenter_style(style_for(value))
      when "hide"   then l = l.hide(value == "1")
      when "o"
        parts = value.split(',')
        l = l.offset(parts[0].to_i32, parts[1].to_i32)
      else
        raise "unknown list op #{op}"
      end
    end
    l.to_s
  end

  private def run_tree(items : Array(JSON::Any), ops : Array(String)) : String
    t = build_tree(items)
    ops.each do |op|
      key, _, value = op.partition(':')
      case key
      when "enum"   then t = t.enumerator(tree_enumerator(value))
      when "indent" then t = t.indenter(->(_children : Lipgloss::Tree::Children, _index : Int32) { " " * value.to_i32 })
      when "is"     then t = t.item_style(style_for(value))
      when "es"     then t = t.enumerator_style(style_for(value))
      when "ind"    then t = t.indenter_style(style_for(value))
      when "rs"     then t = t.root_style(style_for(value))
      when "w"      then t = t.width(value.to_i32)
      when "hide"   then t = t.hide(value == "1")
      when "o"
        parts = value.split(',')
        t = t.offset(parts[0].to_i32, parts[1].to_i32)
      else
        raise "unknown tree op #{op}"
      end
    end
    t.to_s
  end
end

ListFuzzRunner.run(ARGV[0]? || "temp/parity_fuzz/list_cases.ndjson",
  ARGV[1]? || "temp/parity_fuzz/list_crystal.json")
