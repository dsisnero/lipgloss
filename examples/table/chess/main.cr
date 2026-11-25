require "../../../src/lipgloss"

# Upstream: examples/table/chess — a chess board drawn as a bordered table,
# with rank and file labels joined around it.

label_style = Lipgloss::Style.new.foreground(Lipgloss.color("241"))

board = [
  ["♜", "♞", "♝", "♛", "♚", "♝", "♞", "♜"],
  ["♟", "♟", "♟", "♟", "♟", "♟", "♟", "♟"],
  [" ", " ", " ", " ", " ", " ", " ", " "],
  [" ", " ", " ", " ", " ", " ", " ", " "],
  [" ", " ", " ", " ", " ", " ", " ", " "],
  [" ", " ", " ", " ", " ", " ", " ", " "],
  ["♙", "♙", "♙", "♙", "♙", "♙", "♙", "♙"],
  ["♖", "♘", "♗", "♕", "♔", "♗", "♘", "♖"],
]

t = Lipgloss::StyleTable::Table.new
  .border(Lipgloss::Border.normal)
  .border_row(true)
  .border_column(true)
  .rows(board)
  .style_func(->(_row : Int32, _col : Int32) { Lipgloss::Style.new.padding(0, 1) })

ranks = label_style.render([" A", "B", "C", "D", "E", "F", "G", "H  "].join("   "))
files = label_style.render([" 1", "2", "3", "4", "5", "6", "7", "8 "].join("\n\n "))

Lipgloss.println(
  Lipgloss.join_vertical(
    Lipgloss::Position::Right,
    Lipgloss.join_horizontal(Lipgloss::Position::Center, files, t.render),
    ranks,
  ) + "\n",
)
