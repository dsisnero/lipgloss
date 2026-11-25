require "../../../src/lipgloss"

# Upstream: examples/table/languages — a thick-bordered table of greetings,
# with header, alternating row and right-to-left cell styles.

PURPLE     = "99"
GRAY       = "245"
LIGHT_GRAY = "241"

header_style = Lipgloss::Style.new
  .foreground(Lipgloss.color(PURPLE))
  .bold(true)
  .align(Lipgloss::Position::Center)
cell_style = Lipgloss::Style.new.padding(0, 1).width(14)
odd_row_style = cell_style.foreground(Lipgloss.color(GRAY))
even_row_style = cell_style.foreground(Lipgloss.color(LIGHT_GRAY))
border_style = Lipgloss::Style.new.foreground(Lipgloss.color(PURPLE))

rows = [
  ["Chinese", "您好", "你好"],
  ["Japanese", "こんにちは", "やあ"],
  ["Arabic", "أهلين", "أهلا"],
  ["Russian", "Здравствуйте", "Привет"],
  ["Spanish", "Hola", "¿Qué tal?"],
]

t = Lipgloss::StyleTable::Table.new
  .border(Lipgloss::Border.thick)
  .border_style(border_style)
  .style_func(->(row : Int32, col : Int32) {
    style = if row == Lipgloss::StyleTable::HEADER_ROW
              header_style
            elsif row % 2 == 0
              even_row_style
            else
              odd_row_style
            end

    # Make the second column a little wider.
    if col == 1
      style = style.width(22)
    end

    # Arabic is a right-to-left language, so right align the text.
    if row < rows.size && rows[row][0] == "Arabic" && col != 0
      style = style.align(Lipgloss::Position::Right)
    end

    style
  })
  .headers("LANGUAGE", "FORMAL", "INFORMAL")
  .rows(rows)

t.row("English", "You look absolutely fabulous.", "How's it going?")

Lipgloss.println(t.render)
