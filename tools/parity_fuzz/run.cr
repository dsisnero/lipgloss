require "../../src/lipgloss"
require "json"

# Crystal side of the differential fuzz harness: reads the shared NDJSON cases
# and writes id -> rendered output as JSON. See temp/fuzz/README.md.
module FuzzRunner
  extend self

  def style_for(ops : Array(String)) : Lipgloss::Style
    s = Lipgloss::Style.new
    ops.each do |op|
      key, _, value = op.partition(':')
      case key
      when "bold"             then s = s.bold
      when "italic"           then s = s.italic
      when "faint"            then s = s.faint
      when "blink"            then s = s.blink
      when "reverse"          then s = s.reverse
      when "strike"           then s = s.strikethrough
      when "underline"        then s = s.underline
      when "underline_spaces" then s = s.underline_spaces
      when "strike_spaces"    then s = s.strikethrough_spaces
      when "inline"           then s = s.inline
      when "upper"            then s = s.transform ->(t : String) { t.upcase }
      when "lower"            then s = s.transform ->(t : String) { t.downcase }
      when "nocolorws"        then s = s.color_whitespace(false)
      when "maxw"             then s = s.max_width(value.to_i32)
      when "maxh"             then s = s.max_height(value.to_i32)
      when "pchar"            then s = s.padding_char(value[0])
      when "mchar"            then s = s.margin_char(value[0])
      when "afg"
        light, dark = value.split(',')
        s = s.foreground(Lipgloss::AdaptiveColor.new(Lipgloss.color(light).as(Lipgloss::Color), Lipgloss.color(dark).as(Lipgloss::Color)))
      when "cfg"
        tc, a256, ansi = value.split(',')
        s = s.foreground(Lipgloss::CompleteColor.new(
          ansi: Lipgloss.color(ansi).as(Lipgloss::Color),
          ansi256: Lipgloss.color(a256).as(Lipgloss::Color),
          true_color: Lipgloss.color(tc).as(Lipgloss::Color)))
      when "mbg" then s = s.margin_background(Lipgloss.color(value))
      when "bbg" then s = s.border_background(Lipgloss.color(value))
      when "blend"
        # A runtime array cannot be splatted into the typed varargs overload, so
        # dispatch on the (generator-capped) arity.
        blend_colors = value.split(',').map { |color_spec| Lipgloss.color(color_spec) }
        s = case blend_colors.size
            when 1 then s.border_foreground_blend(blend_colors[0])
            when 2 then s.border_foreground_blend(blend_colors[0], blend_colors[1])
            when 3 then s.border_foreground_blend(blend_colors[0], blend_colors[1], blend_colors[2])
            else        raise "blend arity must be 1..3, got #{blend_colors.size}"
            end
      when "blendoff" then s = s.border_foreground_blend_offset(value.to_i32)
      when "ustyle"   then s = s.underline_style(underline_style(value))
      when "link"     then s = s.hyperlink(value)
      when "bd"
        side = case value
               when "top"    then Lipgloss::Position::Top
               when "right"  then Lipgloss::Position::Right
               when "bottom" then Lipgloss::Position::Bottom
               else               Lipgloss::Position::Left
               end
        s = side == Lipgloss::Position::Top ? s.border_top : side == Lipgloss::Position::Right ? s.border_right : side == Lipgloss::Position::Bottom ? s.border_bottom : s.border_left
      when "fg"  then s = s.foreground(value)
      when "bg"  then s = s.background(value)
      when "ul"  then s = s.underline_color(Lipgloss.color(value))
      when "bfg" then s = s.border_foreground(Lipgloss.color(value))
      when "pad"
        parts = value.split(',').map(&.to_i32)
        s = parts.size == 1 ? s.padding(parts[0]) : s.padding(parts[0], parts[1])
      when "margin"
        parts = value.split(',').map(&.to_i32)
        s = parts.size == 1 ? s.margin(parts[0]) : s.margin(parts[0], parts[1])
      when "w"      then s = s.width(value.to_i32)
      when "h"      then s = s.height(value.to_i32)
      when "alignh" then s = s.align_horizontal(position(value))
      when "alignv" then s = s.align_vertical(position(value))
      when "tab"    then s = s.tab_width(value.to_i32)
      when "border" then s = s.border(border(value))
      else
        raise "unknown op #{op}"
      end
    end
    s
  end

  def position(name : String) : Lipgloss::Position
    case name
    when "left"   then Lipgloss::Position::Left
    when "center" then Lipgloss::Position::Center
    when "right"  then Lipgloss::Position::Right
    when "top"    then Lipgloss::Position::Top
    when "middle" then Lipgloss::Position::Center
    when "bottom" then Lipgloss::Position::Bottom
    else               raise "unknown position #{name}"
    end
  end

  def underline_style(name : String) : Lipgloss::UnderlineStyle
    case name
    when "none"   then Lipgloss::UnderlineNone
    when "single" then Lipgloss::UnderlineSingle
    when "double" then Lipgloss::UnderlineDouble
    when "curly"  then Lipgloss::UnderlineCurly
    when "dotted" then Lipgloss::UnderlineDotted
    when "dashed" then Lipgloss::UnderlineDashed
    else               raise "unknown underline style #{name}"
    end
  end

  def border(name : String) : Lipgloss::Border
    case name
    when "normal"  then Lipgloss::Border.normal
    when "rounded" then Lipgloss::Border.rounded
    when "double"  then Lipgloss::Border.double
    when "thick"   then Lipgloss::Border.thick
    when "hidden"  then Lipgloss::Border.hidden
    else                raise "unknown border #{name}"
    end
  end

  def run(cases_path : String, out_path : String)
    results = {} of String => String
    File.each_line(cases_path) do |line|
      next if line.strip.empty?

      c = JSON.parse(line)
      id = c["id"].as_s
      text = c["text"].as_s
      results[id] = case c["kind"].as_s
                    when "render"
                      ops = c["ops"].as_a.map(&.as_s)
                      style_for(ops).render(text)
                    when "wrap"
                      Lipgloss.wrap(text, c["width"].as_i)
                    else
                      raise "unknown kind"
                    end
    end
    File.write(out_path, results.to_json)
    puts "crystal: #{results.size} cases -> #{out_path}"
  end
end

FuzzRunner.run(ARGV[0]? || "temp/fuzz/cases.ndjson", ARGV[1]? || "temp/fuzz/crystal.json")
