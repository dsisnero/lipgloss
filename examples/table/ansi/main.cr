require "../../../src/lipgloss"

# Upstream: examples/table/ansi — a default table whose second column is
# rendered with a dim foreground style.

s = Lipgloss::Style.new.foreground(Lipgloss.color("240"))

t = Lipgloss::StyleTable::Table.new
t.row("Bubble Tea", s.render("Milky"))
t.row("Milk Tea", s.render("Also milky"))
t.row("Actual milk", s.render("Milky as well"))
Lipgloss.println(t.render)
