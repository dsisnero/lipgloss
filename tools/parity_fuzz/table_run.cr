require "../../src/lipgloss"
require "json"

# Crystal side of the table fuzz sweep. Mirrors tools/parity_fuzz/table_probe_test.go.
module TableFuzzRunner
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
      when "alignh"
        s = s.align_horizontal(case value
        when "center" then Lipgloss::Position::Center
        when "right"  then Lipgloss::Position::Right
        else               Lipgloss::Position::Left
        end)
      when "alignv"
        s = s.align_vertical(case value
        when "middle" then Lipgloss::Position::Center
        when "bottom" then Lipgloss::Position::Bottom
        else               Lipgloss::Position::Top
        end)
      else
        raise "unknown style op #{op}"
      end
    end
    s
  end

  def style_func(mode : String) : Lipgloss::StyleTable::StyleFunc
    case mode
    when "none"
      ->(_row : Int32, _col : Int32) { Lipgloss::Style.new }
    when "header_bold"
      ->(row : Int32, _col : Int32) do
        row == Lipgloss::StyleTable::HEADER_ROW ? Lipgloss::Style.new.bold : Lipgloss::Style.new
      end
    when "alternate_bg"
      ->(row : Int32, _col : Int32) do
        # The explicit header guard keeps this identical in both languages.
        row >= 0 && row % 2 == 1 ? Lipgloss::Style.new.background("236") : Lipgloss::Style.new
      end
    when "first_col_fg"
      ->(_row : Int32, col : Int32) do
        col == 0 ? Lipgloss::Style.new.foreground("196") : Lipgloss::Style.new
      end
    else
      raise "unknown style func #{mode}"
    end
  end

  def border_for(name : String) : Lipgloss::Border
    case name
    when "normal"   then Lipgloss::Border.normal
    when "rounded"  then Lipgloss::Border.rounded
    when "thick"    then Lipgloss::Border.thick
    when "double"   then Lipgloss::Border.double
    when "hidden"   then Lipgloss::Border.hidden
    when "ascii"    then Lipgloss::Border.ascii
    when "markdown" then Lipgloss::Border.markdown
    else                 raise "unknown border #{name}"
    end
  end

  def run(cases_path : String, out_path : String)
    results = {} of String => String
    File.each_line(cases_path) do |line|
      next if line.strip.empty?

      c = JSON.parse(line)
      headers = c["headers"].as_a.map(&.as_s)
      rows = c["rows"].as_a.map(&.as_a.map(&.as_s))

      tbl = Lipgloss::StyleTable::Table.new
      tbl = tbl.headers(headers) unless headers.empty?
      rows.each { |row| tbl = tbl.row(row) }

      c["ops"].as_a.map(&.as_s).each do |op|
        key, _, value = op.partition(':')
        case key
        when "border" then tbl = tbl.border(border_for(value))
        when "bt"     then tbl = tbl.border_top(value == "1")
        when "bb"     then tbl = tbl.border_bottom(value == "1")
        when "bl"     then tbl = tbl.border_left(value == "1")
        when "br"     then tbl = tbl.border_right(value == "1")
        when "bh"     then tbl = tbl.border_header(value == "1")
        when "bc"     then tbl = tbl.border_column(value == "1")
        when "brow"   then tbl = tbl.border_row(value == "1")
        when "bs"     then tbl = tbl.border_style(style_for(value))
        when "base"   then tbl = tbl.base_style(style_for(value))
        when "sf"     then tbl = tbl.style_func(style_func(value))
        when "w"      then tbl = tbl.width(value.to_i32)
        when "h"      then tbl = tbl.height(value.to_i32)
        when "y"      then tbl = tbl.y_offset(value.to_i32)
        when "wrap"   then tbl = tbl.wrap(value == "1")
        when "fitc"   then tbl = tbl.fit_content
        else
          raise "unknown op #{op}"
        end
      end

      results[c["id"].as_s] = tbl.render
    end

    File.write(out_path, results.to_json)
    puts "crystal table: #{results.size} cases -> #{out_path}"
  end
end

TableFuzzRunner.run(ARGV[0]? || "temp/parity_fuzz/table_cases.ndjson",
  ARGV[1]? || "temp/parity_fuzz/table_crystal.json")
