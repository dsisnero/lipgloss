require "./spec_helper"

alias Table = Lipgloss::StyleTable::Table
alias StringData = Lipgloss::StyleTable::StringData
alias Filter = Lipgloss::StyleTable::Filter

TABLE_GOLDEN_DIR = File.join(__DIR__, "table", "testdata")

def load_golden(*parts)
  path = File.join(TABLE_GOLDEN_DIR, *parts)
  File.read(path)
end

def normalize_table_output(str : String) : String
  str.lines.join('\n', &.rstrip)
end

def table_style(row, col)
  case
  when row == Lipgloss::StyleTable::HEADER_ROW
    Lipgloss::Style.new.padding(0, 1).align(Lipgloss::Position::Center)
  when row.even?
    Lipgloss::Style.new.padding(0, 1)
  else
    Lipgloss::Style.new.padding(0, 1)
  end
end

def add_rows(table : Table, rows : Enumerable(Enumerable(String)))
  rows.each { |row| table.row(row) }
end

describe "Lipgloss parity: table renderer" do
  around_each do |example|
    renderer = Lipgloss::StyleRenderer.default
    previous_profile = renderer.color_profile
    renderer.color_profile = Lipgloss::ColorProfile::ASCII
    begin
      example.run
    ensure
      renderer.color_profile = previous_profile
    end
  end

  it "renders basic table" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, [
      ["Chinese", "Nǐn hǎo", "Nǐ hǎo"],
      ["French", "Bonjour", "Salut"],
      ["Japanese", "こんにちは", "やあ"],
      ["Russian", "Zdravstvuyte", "Privet"],
      ["Spanish", "Hola", "¿Qué tal?"],
    ])

    table.string.should eq(load_golden("TestTable.golden"))
  end

  it "renders table with background" do
    renderer = Lipgloss::StyleRenderer.default
    previous_profile = renderer.color_profile
    begin
      renderer.color_profile = Lipgloss::ColorProfile::ANSI256

      table = Table.new
        .border(Lipgloss::Border.normal)
        .base_style(Lipgloss::Style.new.background(Lipgloss::Color.indexed(18)))
        .border_style(Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(15)))
        .style_func(->(_row : Int32, _col : Int32) { Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(15)) })
        .headers("LANGUAGE", "FORMAL", "INFORMAL")
      add_rows(table, [
        ["Chinese", "Nǐn hǎo", "Nǐ hǎo"],
        ["French", "Bonjour", "Salut"],
        ["Japanese", "こんにちは", "やあ"],
        ["Russian", "Zdravstvuyte", "Privet"],
        ["Spanish", "Hola", "¿Qué tal?"],
      ])

      Lipgloss::Text.strip_ansi(table.string).should eq(Lipgloss::Text.strip_ansi(load_golden("TestTableWithBackground.golden")))
    ensure
      renderer.color_profile = previous_profile
    end
  end

  it "renders example table" do
    header_style = Lipgloss::Style.new.padding(0, 1).align(Lipgloss::Position::Center)
    even_row_style = Lipgloss::Style.new.padding(0, 1)
    odd_row_style = Lipgloss::Style.new.padding(0, 1)

    rows = [
      {"Chinese", "您好", "你好"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Здравствуйте", "Привет"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    truecolor = Lipgloss::StyleRenderer.new
    truecolor.color_profile = Lipgloss::ColorProfile::TrueColor

    table = Table.new
      .border(Lipgloss::Border.normal)
      .border_style(Lipgloss::Style.new.renderer(truecolor).foreground(Lipgloss::Color.indexed(99)))
      .style_func(->(row : Int32, _col : Int32) {
        case
        when row == Lipgloss::StyleTable::HEADER_ROW
          header_style
        when row.even?
          even_row_style
        else
          odd_row_style
        end
      })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))
    table.row("English", "You look absolutely fabulous.", "How's it going?")

    table.string.should eq(load_golden("TestTableExample.golden"))
  end

  it "renders empty table" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")

    table.string.should eq(load_golden("TestTableEmpty.golden"))
  end

  it "renders without style func" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(nil)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")

    table.string.should eq(load_golden("TestTableNoStyleFunc.golden"))
  end

  it "renders with margin and right alignment" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(_r : Int32, _c : Int32) { Lipgloss::Style.new.margin(0, 1).align(Lipgloss::Position::Right) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Arabic", "أهلين", "أهلا")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")

    table.string.should eq(load_golden("TestTableMarginAndRightAlignment.golden"))
  end

  it "renders with offset" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
      .offset(1)

    table.string.should eq(load_golden("TestTableOffset.golden"))
  end

  it "renders with double border" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.double)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableBorder.golden"))
  end

  it "supports set rows" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableSetRows.golden"))
  end

  it "handles more cells than headers" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestMoreCellsThanHeaders.golden"))
  end

  it "handles more cells than headers extra" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet", "Privet", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestMoreCellsThanHeadersExtra.golden"))
  end

  it "renders without headers" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")

    table.string.should eq(load_golden("TestTableNoHeaders.golden"))
  end

  it "renders without column separators" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
    table.border_column = false

    table.string.should eq(load_golden("TestTableNoColumnSeparators.golden"))
  end

  it "renders without column separators with headers" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
    table.border_column = false

    table.string.should eq(load_golden("TestTableNoColumnSeparatorsWithHeaders.golden"))
  end

  it "renders inner borders only" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
    table.border_column = false
    table.border_top = false
    table.border_right = false
    table.border_bottom = false
    table.border_left = false
    table.border_row = true
    table.border_column = true

    # Trailing spaces are normalised here: the repo pre-commit hook rejects
    # fixture files with trailing whitespace.
    normalize_table_output(table.string).should eq(normalize_table_output(load_golden("TestInnerBordersOnly.golden")))
  end

  it "defaults to a normal border like go" do
    table = Table.new.headers("A", "B").row("x", "y")

    rendered = table.string
    rendered.starts_with?("┌").should be_true
    rendered.includes?("╭").should be_false
  end

  it "styles inner column separators with the border style" do
    truecolor = Lipgloss::StyleRenderer.new
    truecolor.color_profile = Lipgloss::ColorProfile::TrueColor

    table = Table.new
      .border(Lipgloss::Border.normal)
      .border_style(Lipgloss::Style.new.renderer(truecolor).foreground(Lipgloss::Color.indexed(99)))
      .headers("A", "B")
      .row("x", "y")

    table.string.should contain("\e[38;5;99m│\e[mx")
  end

  it "renders empty table from new" do
    Table.new.string.should eq("")
  end

  it "handles border columns with extra rows" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet", "Privet", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL")
    table.border_column = false
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestBorderColumnsWithExtraRows.golden"))
  end

  it "handles unset borders" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))
    table.border_top = false
    table.border_bottom = false
    table.border_left = false
    table.border_right = false

    table.string.should eq(load_golden("TestTableUnsetBorders.golden"))
  end

  it "handles unset header separator" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))
    table.border_header = false
    table.border_top = false
    table.border_bottom = false
    table.border_left = false
    table.border_right = false

    table.string.should eq(load_golden("TestTableUnsetHeaderSeparator.golden"))
  end

  it "handles unset header separator with border" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))
    table.border_header = false

    table.string.should eq(load_golden("TestTableUnsetHeaderSeparatorWithBorder.golden"))
  end

  it "renders row separators" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))
    table.border_row = true

    table.string.should eq(load_golden("TestTableRowSeparators", "no_overflow.golden"))

    table_height = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table_height, rows)
    table_height.height(8)
    table_height.border_row = true

    table_height.string.should eq(load_golden("TestTableRowSeparators", "with_overflow.golden"))
  end

  it "renders width expand" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .width(80)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))

    Lipgloss::Text.width(table.string).should eq(80)
    table.string.should eq(load_golden("TestTableWidthExpand.golden"))
  end

  it "renders width shrink" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidthShrink.golden"))
  end

  it "renders width smart crop" do
    rows = [
      {"Kini", "40", "New York"},
      {"Eli", "30", "London"},
      {"Iris", "20", "Paris"},
    ]

    table = Table.new
      .width(25)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("Name", "Age of Person", "Location")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidthSmartCrop.golden"))
  end

  it "renders width smart crop extensive" do
    rows = [
      {"Chinese", "您好", "你好"},
      {"Japanese", "こんにちは", "やあ"},
      {"Arabic", "أهلين", "أهلا"},
      {"Russian", "Здравствуйте", "Привет"},
      {"Spanish", "Hola", "¿Qué tal?"},
      {"English", "You look absolutely fabulous.", "How's it going?"},
    ]

    table = Table.new
      .width(18)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.thick)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .wrap(false)
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidthSmartCropExtensive.golden"))
  end

  it "renders width smart crop tiny" do
    rows = [
      {"Chinese", "您好", "你好"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Здравствуйте", "Привет"},
      {"Spanish", "Hola", "¿Qué tal?"},
      {"English", "You look absolutely fabulous.", "How's it going?"},
    ]

    table = Table.new
      .width(1)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidthSmartCropTiny.golden"))
  end

  it "renders y offset with fixed height" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
      .y_offset(1)
      .height(8)

    table.string.should eq(load_golden("TestTableHeightWithOffset.golden"))
  end

  it "renders width shrink with no borders" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    table.border_left = false
    table.border_right = false
    table.border_column = false
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidthShrinkNoBorders.golden"))
  end

  it "renders table widths parity case" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    table = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    table.border_left = false
    table.border_right = false
    table.border_column = false
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableWidths.golden"))
  end

  it "renders ansi content correctly" do
    code = "\e[31mC\e[0m\e[32mo\e[0m\e[34md\e[0m\e[33me\e[0m"
    rows = [
      {"Apple", "Red", "\e[31m31\e[0m"},
      {"Lime", "Green", "\e[32m32\e[0m"},
      {"Banana", "Yellow", "\e[33m33\e[0m"},
      {"Blueberry", "Blue", "\e[34m34\e[0m"},
    ]

    table = Table.new
      .width(29)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("Fruit", "Color", code)
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableANSI.golden"))
  end

  it "renders exact and extra heights" do
    exact = Table.new
      .height(9)
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
    exact.string.should eq(load_golden("TestTableHeightExact.golden"))

    extra = Table.new
      .height(100)
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .row("French", "Bonjour", "Salut")
      .row("Japanese", "こんにちは", "やあ")
      .row("Russian", "Zdravstvuyte", "Privet")
      .row("Spanish", "Hola", "¿Qué tal?")
    extra.string.should eq(load_golden("TestTableHeightExtra.golden"))
  end

  it "clear_rows resets data without raising" do
    table = Table.new
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .row("Chinese", "Nǐn hǎo", "Nǐ hǎo")
    table.clear_rows
    table.row("French", "Bonjour", "Salut")

    output = table.string
    output.includes?("French").should be_true
    output.includes?("Chinese").should be_false
  end

  it "renders table heights scenario" do
    style_func = ->(row : Int32, col : Int32) {
      if row == Lipgloss::StyleTable::HEADER_ROW
        Lipgloss::Style.new.padding(0, 1)
      elsif col == 0
        Lipgloss::Style.new.width(18).padding(1)
      else
        Lipgloss::Style.new.width(25).padding(1, 2)
      end
    }

    rows = [
      {"Chutar o balde", "Literally translates to \"kick the bucket.\" It's used when someone gives up or loses patience."},
      {"Engolir sapos", "Literally means \"to swallow frogs.\" It's used to describe someone who has to tolerate or endure unpleasant situations."},
      {"Arroz de festa", "Literally means \"party rice.\" It´s used to refer to someone who shows up everywhere."},
    ]

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(style_func)
      .headers("EXPRESSION", "MEANING")
    add_rows(table, rows.map(&.to_a))

    table.string.should eq(load_golden("TestTableHeights.golden"))
  end

  it "renders multiline row separator scenario" do
    style_func = ->(row : Int32, col : Int32) {
      if row == Lipgloss::StyleTable::HEADER_ROW
        Lipgloss::Style.new.padding(0, 1)
      elsif col == 0
        Lipgloss::Style.new.width(18).padding(1)
      else
        Lipgloss::Style.new.width(25).padding(1, 2)
      end
    }

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(style_func)
      .headers("EXPRESSION", "MEANING")
      .row("Chutar o balde", "Literally translates to \"kick the bucket.\" It's used when someone gives up or loses patience.")
      .row("Engolir sapos", "Literally means \"to swallow frogs.\" It's used to describe someone who has to tolerate or endure unpleasant situations.")
      .row("Arroz de festa", "Literally means \"party rice.\" It´s used to refer to someone who shows up everywhere.")
    table.border_row = true

    table.string.should eq(load_golden("TestTableMultiLineRowSeparator.golden"))
  end

  it "renders style func variants" do
    common_rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    right_aligned = ->(row : Int32, _col : Int32) {
      if row == Lipgloss::StyleTable::HEADER_ROW
        Lipgloss::Style.new.align(Lipgloss::Position::Center)
      else
        Lipgloss::Style.new.margin(0, 1).align(Lipgloss::Position::Right)
      end
    }
    table1 = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(right_aligned)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table1, common_rows.map(&.to_a))
    table1.string.should eq(load_golden("TestStyleFunc", "RightAlignedTextWithMargins.golden"))

    margin_padding = ->(row : Int32, _col : Int32) {
      if row == Lipgloss::StyleTable::HEADER_ROW
        Lipgloss::Style.new.align(Lipgloss::Position::Center)
      else
        Lipgloss::Style.new.padding(1).margin(1).align(Lipgloss::Position::Right).background(Lipgloss::Color.from_hex("#874bfc"))
      end
    }
    table2 = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(margin_padding)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(table2, common_rows.map(&.to_a))
    Lipgloss::Text.strip_ansi(table2.string).should eq(Lipgloss::Text.strip_ansi(load_golden("TestStyleFunc", "MarginAndPaddingSet.golden")))
  end

  it "handles carriage return content" do
    data = [
      {"a0", "b0", "c0", "d0"},
      {"a1", "b1.0\r\nb1.1\r\nb1.2\r\nb1.3\r\nb1.4\r\nb1.5\r\nb1.6", "c1", "d1"},
      {"a2", "b2", "c2", "d2"},
      {"a3", "b3", "c3", "d3"},
    ]

    table = Table.new.border(Lipgloss::Border.normal)
    add_rows(table, data.map(&.to_a))

    table.string.should eq(load_golden("TestCarriageReturn.golden"))
  end

  it "wraps pre-styled content without overflow" do
    headers = {"Package", "Version", "Link"}
    styled_link = Lipgloss.join_horizontal(
      Lipgloss::Position::Left,
      Lipgloss::Style.new.foreground(Lipgloss::Color.from_hex("#31BB71")).render("https://aur.archlinux.org/packages/sourcegit-bin")
    )
    data = [
      {"sourcegit", "0.19", styled_link},
      [] of String,
      {"Welcome", "いらっしゃいませ", "مرحباً", "환영", "欢迎"},
      {"Goodbye", "さようなら", "مع السلامة", "안녕히 가세요", "再见"},
    ]

    table = Table.new
      .headers(*headers)
      .width(80)
      .wrap(true)
    add_rows(table, data.map(&.to_a))

    Lipgloss::Text.strip_ansi(table.string).should eq(
      Lipgloss::Text.strip_ansi(load_golden("TestWrapPreStyledContent.golden"))
    )
  end

  it "wraps style-func content without overflow" do
    headers = {"Package", "Version", "Link"}
    data = [
      {"sourcegit", "0.19", "https://aur.archlinux.org/packages/sourcegit-bin"},
      {"Welcome", "いらっしゃいませ", "مرحباً"},
      {"Goodbye", "さようなら", "مع السلامة"},
    ]

    table = Table.new
      .headers(*headers)
      .style_func(->(row : Int32, col : Int32) {
        if row == Lipgloss::StyleTable::HEADER_ROW
          Lipgloss::Style.new
        elsif data[row][col].includes?("https://")
          Lipgloss::Style.new.foreground(Lipgloss::Color.from_hex("#31BB71"))
        else
          Lipgloss::Style.new
        end
      })
      .width(60)
      .wrap(true)
    add_rows(table, data.map(&.to_a))

    Lipgloss::Text.strip_ansi(table.string).should eq(
      Lipgloss::Text.strip_ansi(load_golden("TestWrapStyleFuncContent.golden"))
    )
  end

  it "renders filtered table" do
    data = StringData.new
      .item("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .item("French", "Bonjour", "Salut")
      .item("Japanese", "こんにちは", "やあ")
      .item("Russian", "Zdravstvuyte", "Privet")
      .item("Spanish", "Hola", "¿Qué tal?")

    filter = Filter.new(data).filter { |row| data.at(row, 0) != "French" }

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .data(filter)

    table.string.should eq(load_golden("TestFilter.golden"))
  end

  it "renders inverse filtered table" do
    data = StringData.new
      .item("Chinese", "Nǐn hǎo", "Nǐ hǎo")
      .item("French", "Bonjour", "Salut")
      .item("Japanese", "こんにちは", "やあ")
      .item("Russian", "Zdravstvuyte", "Privet")
      .item("Spanish", "Hola", "¿Qué tal?")

    filter = Filter.new(data).filter { |row| data.at(row, 0) == "French" }

    table = Table.new
      .border(Lipgloss::Border.normal)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .data(filter)

    table.string.should eq(load_golden("TestFilterInverse.golden"))
  end

  it "renders width shrink variants (Go v2.0.5 parity)" do
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]

    no_borders = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border_left(false)
      .border_right(false)
      .border(Lipgloss::Border.normal)
      .border_column(false)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(no_borders, rows.map(&.to_a))
    no_borders.string.should eq(load_golden("TestTableWidthShrink", "NoBorders.golden"))

    default_borders = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
    add_rows(default_borders, rows.map(&.to_a))
    default_borders.string.should eq(load_golden("TestTableWidthShrink", "DefaultBorders.golden"))

    outline_only = Table.new
      .width(30)
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .border(Lipgloss::Border.normal)
      .headers("LANGUAGE", "FORMAL", "INFORMAL")
      .border_top(true)
      .border_bottom(true)
      .border_left(true)
      .border_right(true)
      .border_column(false)
      .border_row(false)
      .border_header(true)
    add_rows(outline_only, rows.map(&.to_a))
    outline_only.string.should eq(load_golden("TestTableWidthShrink", "OutlineBordersOnly.golden"))
  end

  it "renders height shrink variants (Go v2.0.5 parity)" do
    headers = ["LANGUAGE", "FORMAL", "INFORMAL"]
    rows = [
      {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
      {"French", "Bonjour", "Salut"},
      {"Japanese", "こんにちは", "やあ"},
      {"Russian", "Zdravstvuyte", "Privet"},
      {"Spanish", "Hola", "¿Qué tal?"},
    ]
    padding_style = ->(row : Int32, col : Int32) {
      table_style(row, col).padding(1)
    }

    hdrs = {"LANGUAGE", "FORMAL", "INFORMAL"}

    (1..9).each do |i|
      table = Table.new
        .height(i)
        .border(Lipgloss::Border.normal)
        .border_row(false)
        .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
        .headers(hdrs[0], hdrs[1], hdrs[2])
      add_rows(table, rows.map(&.to_a))
      table.string.should eq(load_golden("TestTableHeightShrink", "NoBorderRow", "HeightOf#{sprintf("%02d", i)}.golden"))
    end

    (1..13).each do |i|
      table = Table.new
        .height(i)
        .border(Lipgloss::Border.normal)
        .border_row(true)
        .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
        .headers(hdrs[0], hdrs[1], hdrs[2])
      add_rows(table, rows.map(&.to_a))
      table.string.should eq(load_golden("TestTableHeightShrink", "WithBorderRow", "HeightOf#{sprintf("%02d", i)}.golden"))
    end

    (1..21).each do |i|
      table = Table.new
        .height(i)
        .border(Lipgloss::Border.normal)
        .border_row(false)
        .style_func(padding_style)
        .headers(hdrs[0], hdrs[1], hdrs[2])
      add_rows(table, rows.map(&.to_a))
      table.string.should eq(load_golden("TestTableHeightShrink", "NoBorderRowPadding", "HeightOf#{sprintf("%02d", i)}.golden"))
    end

    (1..25).each do |i|
      table = Table.new
        .height(i)
        .border(Lipgloss::Border.normal)
        .border_row(true)
        .style_func(padding_style)
        .headers(hdrs[0], hdrs[1], hdrs[2])
      add_rows(table, rows.map(&.to_a))
      table.string.should eq(load_golden("TestTableHeightShrink", "WithBorderRowPadding", "HeightOf#{sprintf("%02d", i)}.golden"))
    end
  end

  it "renders shrink with y-offset variants (Go v2.0.5 parity)" do
    rows = [
      {"1", "Tokyo", "Japan", "37,274,000"},
      {"2", "Delhi", "India", "32,065,760"},
      {"3", "Shanghai", "China", "28,516,904"},
      {"4", "Dhaka", "Bangladesh", "22,478,116"},
      {"5", "São Paulo", "Brazil", "22,429,800"},
      {"6", "Mexico City", "Mexico", "22,085,140"},
      {"7", "Cairo", "Egypt", "21,750,020"},
      {"8", "Beijing", "China", "21,333,332"},
      {"9", "Mumbai", "India", "20,961,472"},
      {"10", "Osaka", "Japan", "19,059,856"},
      {"11", "Chongqing", "China", "16,874,740"},
      {"12", "Karachi", "Pakistan", "16,839,950"},
      {"13", "Istanbul", "Turkey", "15,636,243"},
      {"14", "Kinshasa", "DR Congo", "15,628,085"},
      {"15", "Lagos", "Nigeria", "15,387,639"},
      {"16", "Buenos Aires", "Argentina", "15,369,919"},
      {"17", "Kolkata", "India", "15,133,888"},
      {"18", "Manila", "Philippines", "14,406,059"},
      {"19", "Tianjin", "China", "14,011,828"},
      {"20", "Guangzhou", "China", "13,964,637"},
      {"21", "Rio De Janeiro", "Brazil", "13,634,274"},
      {"22", "Lahore", "Pakistan", "13,541,764"},
      {"23", "Bangalore", "India", "13,193,035"},
      {"24", "Shenzhen", "China", "12,831,330"},
      {"25", "Moscow", "Russia", "12,640,818"},
      {"26", "Chennai", "India", "11,503,293"},
      {"27", "Bogota", "Colombia", "11,344,312"},
      {"28", "Paris", "France", "11,142,303"},
      {"29", "Jakarta", "Indonesia", "11,074,811"},
      {"30", "Lima", "Peru", "11,044,607"},
      {"31", "Bangkok", "Thailand", "10,899,698"},
      {"32", "Hyderabad", "India", "10,534,418"},
      {"33", "Seoul", "South Korea", "9,975,709"},
      {"34", "Nagoya", "Japan", "9,571,596"},
      {"35", "London", "United Kingdom", "9,540,576"},
      {"36", "Chengdu", "China", "9,478,521"},
      {"37", "Nanjing", "China", "9,429,381"},
      {"38", "Tehran", "Iran", "9,381,546"},
      {"39", "Ho Chi Minh City", "Vietnam", "9,077,158"},
      {"40", "Luanda", "Angola", "8,952,496"},
      {"41", "Wuhan", "China", "8,591,611"},
      {"42", "Xi An Shaanxi", "China", "8,537,646"},
      {"43", "Ahmedabad", "India", "8,450,228"},
      {"44", "Kuala Lumpur", "Malaysia", "8,419,566"},
      {"45", "New York City", "United States", "8,177,020"},
      {"46", "Hangzhou", "China", "8,044,878"},
      {"47", "Surat", "India", "7,784,276"},
      {"48", "Suzhou", "China", "7,764,499"},
      {"49", "Hong Kong", "Hong Kong", "7,643,256"},
      {"50", "Riyadh", "Saudi Arabia", "7,538,200"},
      {"51", "Shenyang", "China", "7,527,975"},
      {"52", "Baghdad", "Iraq", "7,511,920"},
      {"53", "Dongguan", "China", "7,511,851"},
      {"54", "Foshan", "China", "7,497,263"},
      {"55", "Dar Es Salaam", "Tanzania", "7,404,689"},
      {"56", "Pune", "India", "6,987,077"},
      {"57", "Santiago", "Chile", "6,856,939"},
      {"58", "Madrid", "Spain", "6,713,557"},
      {"59", "Haerbin", "China", "6,665,951"},
      {"60", "Toronto", "Canada", "6,312,974"},
      {"61", "Belo Horizonte", "Brazil", "6,194,292"},
      {"62", "Khartoum", "Sudan", "6,160,327"},
      {"63", "Johannesburg", "South Africa", "6,065,354"},
      {"64", "Singapore", "Singapore", "6,039,577"},
      {"65", "Dalian", "China", "5,930,140"},
      {"66", "Qingdao", "China", "5,865,232"},
      {"67", "Zhengzhou", "China", "5,690,312"},
      {"68", "Ji Nan Shandong", "China", "5,663,015"},
      {"69", "Barcelona", "Spain", "5,658,472"},
      {"70", "Saint Petersburg", "Russia", "5,535,556"},
      {"71", "Abidjan", "Ivory Coast", "5,515,790"},
      {"72", "Yangon", "Myanmar", "5,514,454"},
      {"73", "Fukuoka", "Japan", "5,502,591"},
      {"74", "Alexandria", "Egypt", "5,483,605"},
      {"75", "Guadalajara", "Mexico", "5,339,583"},
      {"76", "Ankara", "Turkey", "5,309,690"},
      {"77", "Chittagong", "Bangladesh", "5,252,842"},
      {"78", "Addis Ababa", "Ethiopia", "5,227,794"},
      {"79", "Melbourne", "Australia", "5,150,766"},
      {"80", "Nairobi", "Kenya", "5,118,844"},
      {"81", "Hanoi", "Vietnam", "5,067,352"},
      {"82", "Sydney", "Australia", "5,056,571"},
      {"83", "Monterrey", "Mexico", "5,036,535"},
      {"84", "Changsha", "China", "4,809,887"},
      {"85", "Brasilia", "Brazil", "4,803,877"},
      {"86", "Cape Town", "South Africa", "4,800,954"},
      {"87", "Jiddah", "Saudi Arabia", "4,780,740"},
      {"88", "Urumqi", "China", "4,710,203"},
      {"89", "Kunming", "China", "4,657,381"},
      {"90", "Changchun", "China", "4,616,002"},
      {"91", "Hefei", "China", "4,496,456"},
      {"92", "Shantou", "China", "4,490,411"},
      {"93", "Xinbei", "Taiwan", "4,470,672"},
      {"94", "Kabul", "Afghanistan", "4,457,882"},
      {"95", "Ningbo", "China", "4,405,292"},
      {"96", "Tel Aviv", "Israel", "4,343,584"},
      {"97", "Yaounde", "Cameroon", "4,336,670"},
      {"98", "Rome", "Italy", "4,297,877"},
      {"99", "Shijiazhuang", "China", "4,285,135"},
      {"100", "Montreal", "Canada", "4,276,526"},
    ]

    no_headers = Table.new
      .border(Lipgloss::Border.normal)
      .y_offset(80)
      .height(45)
    add_rows(no_headers, rows.map(&.to_a))
    no_headers.string.should eq(load_golden("TestTableShrinkWithYOffset", "NoHeaders.golden"))

    with_headers = Table.new
      .border(Lipgloss::Border.normal)
      .headers("Rank", "City", "Country", "Population")
      .y_offset(80)
      .height(45)
    add_rows(with_headers, rows.map(&.to_a))
    with_headers.string.should eq(load_golden("TestTableShrinkWithYOffset", "WithHeaders.golden"))

    with_border_row = Table.new
      .border(Lipgloss::Border.normal)
      .headers("Rank", "City", "Country", "Population")
      .border_row(true)
      .y_offset(80)
      .height(43)
    add_rows(with_border_row, rows.map(&.to_a))
    with_border_row.string.should eq(load_golden("TestTableShrinkWithYOffset", "WithBorderRow.golden"))
  end

  it "renders content wrapping with height (Go v2.0.5 parity)" do
    [5, 15, 25, 35].each do |height|
      table = Table.new
        .height(height)
        .width(60)
        .border(Lipgloss::Border.normal)
        .border_row(false)
        .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
        .headers("Destination", "Why are you going on this trip? Is it a hot or cold climate?", "Affordability")
        .row("Mexico", "I want to go somewhere hot, dry, and affordable. Mexico has really good food, just don't drink tap water!", "$")
        .row("New York", "I'm thinking about going during the Christmas season to check out Rockefeller center. Might be cold though...", "$$$")
        .row("California", "", "$$$")
        .row("Florida", "I want to go somewhere hot, humid, and affordable. Florida has really good food, just don't go during hurricane season!", "$$")
        .row("Maine", "I'm thinking about going during the summer to check out Acadia National Park. Might be cold though...", "$$")

      table.string.should eq(load_golden("TestContentWrapping_WithHeight", "LongHeaderContentLongAndShortRows", "HeightOf#{sprintf("%02d", height)}.golden"))
    end
  end
end

private VENDOR_TABLE_GOLDEN_DIR = File.join(__DIR__, "..", "vendor", "lipgloss", "table", "testdata")

private def vendor_table_golden(*parts : String) : String
  File.read(File.join(VENDOR_TABLE_GOLDEN_DIR, *parts)).chomp
end

describe "Lipgloss parity: table golden families" do
  around_each do |example|
    renderer = Lipgloss::StyleRenderer.default
    previous_profile = renderer.color_profile
    renderer.color_profile = Lipgloss::ColorProfile::ASCII
    begin
      example.run
    ensure
      renderer.color_profile = previous_profile
    end
  end

  it "renders bordered cells" do
    table = Table.new
      .headers("Name", "Country of Origin", "Dunk-able")
      .style_func(->(_row : Int32, _col : Int32) { Lipgloss::Style.new.border_style(Lipgloss::Border.normal) })
    add_rows(table, [
      ["Chocolate Digestives", "UK", "Yes"],
      ["Tim Tams", "Australia", "No"],
      ["Hobnobs", "UK", "Yes"],
    ])

    table.string.should eq(vendor_table_golden("TestBorderedCells.golden"))
  end

  it "renders every border style" do
    rows = [
      ["Chinese", "Nǐn hǎo", "Nǐ hǎo"],
      ["French", "Bonjour", "Salut"],
      ["Japanese", "こんにちは", "やあ"],
      ["Russian", "Zdravstvuyte", "Privet"],
      ["Spanish", "Hola", "¿Qué tal?"],
    ]

    border_styles = [
      {"NormalBorder", Lipgloss::Border.normal, true},
      {"RoundedBorder", Lipgloss::Border.rounded, true},
      {"BlockBorder", Lipgloss::Border.block, true},
      {"ThickBorder", Lipgloss::Border.thick, true},
      {"HiddenBorder", Lipgloss::Border.hidden, true},
      {"MarkdownBorder", Lipgloss::Border.markdown, false},
      {"ASCIIBorder", Lipgloss::Border.ascii, true},
    ]

    border_styles.each do |(name, border, top_bottom)|
      table = Table.new
        .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
        .border(border)
        .headers("LANGUAGE", "FORMAL", "INFORMAL")
        .border_top(top_bottom)
        .border_bottom(top_bottom)
      add_rows(table, rows)

      table.string.should eq(vendor_table_golden("TestBorderStyles", "#{name}.golden")), "border #{name}"
    end
  end

  it "renders extra padding on headings" do
    style_func = ->(_row : Int32, _col : Int32) { Lipgloss::Style.new.padding(2, 2) }

    table = Table.new
      .headers("Name", "Country of Origin", "Dunk-able")
      .style_func(style_func)
    add_rows(table, [
      ["Chocolate Digestives", "UK", "Yes"],
      ["Tim Tams", "Australia", "No"],
      ["Hobnobs", "UK", "Yes"],
    ])

    table.string.should eq(vendor_table_golden("TestExtraPaddingHeading.golden"))

    long_table = Table.new
      .width(46)
      .headers("Looong Name", "Looong Country of Origin", "Looong Dunk-able")
      .style_func(style_func)
    add_rows(long_table, [
      ["Chocolate Digestives", "UK", "Yes"],
      ["Tim Tams", "Australia", "No"],
      ["Hobnobs", "UK", "Yes"],
    ])

    long_table.string.should eq(vendor_table_golden("TestExtraPaddingHeadingLong.golden"))
  end

  it "omits the final empty row when overflowing" do
    table = Table.new
      .headers("Rank", "City", "Country", "Population")
      .border_row(true)
      .height(16)
    add_rows(table, [
      ["1", "Tokyo", "Japan", "37,274,000"],
      ["2", "Delhi", "India", "32,065,760"],
      ["3", "Shanghai", "China", "28,516,904"],
      ["4", "Dhaka", "Bangladesh", "22,478,116"],
      ["5", "São Paulo", "Brazil", "22,429,800"],
      ["6", "Mexico City", "Mexico", "22,085,140"],
      ["7", "Cairo", "Egypt", "21,750,020"],
      ["8", "Beijing", "China", "21,333,332"],
      ["9", "Mumbai", "India", "20,961,472"],
      ["10", "Osaka", "Japan", "19,059,856"],
      ["11", "Chongqing", "China", "16,874,740"],
      ["12", "Karachi", "Pakistan", "16,839,950"],
      ["13", "Istanbul", "Turkey", "15,636,243"],
      ["14", "Kinshasa", "DR Congo", "15,628,085"],
      ["15", "Lagos", "Nigeria", "15,387,639"],
      ["16", "Buenos Aires", "Argentina", "15,369,919"],
    ])

    table.string.should eq(vendor_table_golden("TestNoFinalEmptyRowWhenOverflow.golden"))
  end

  it "keeps the requested height when overflowing without wrap" do
    table = Table.new
      .headers("Hello", "你好", "مرحبًا", "안녕하세요")
      .style_func(->(r : Int32, c : Int32) { table_style(r, c) })
      .height(6)
      .width(80)
      .wrap(false)
    add_rows(table, [
      [
        "Lorem ipsum dolor sit amet, regione detracto eos an. Has ei quidam hendrerit intellegebat, id tamquam iudicabit necessitatibus ius, at errem officiis hendrerit mei.",
        "耐許ヱヨカハ調出あゆ監件び理別よン國給災レホチ権輝モエフ会割もフ響3現エツ文時しだびほ経機ムイメフ敗文ヨク現義なさド請情ゆじょて憶主管州けでふく。",
        "شيء قد للحكومة والكوري الأوروبيّون, بوابة تعديل واعتلاء ضرب بـ. إذ أسر اتّجة اعلان, ٣٠ اكتوبر العصبة استمرار ومن.",
        "각급 선거관리위원회의 조직·직무범위 기타 필요한 사항은 법률로 정한다.",
        "版応道潟部中幕爆営報門案名見壌府。博健必権次覧編仕断青場内凄新東深簿代供供。",
      ],
      ["Welcome", "いらっしゃいませ", "مرحباً", "환영", "欢迎"],
      ["Goodbye", "さようなら", "مع السلامة", "안녕히 가세요", "再见"],
    ])

    output = table.string
    Lipgloss.height(output).should eq(6)
    output.should eq(vendor_table_golden("TestTableOverFlowNoWrap.golden"))
  end
end
