require "../../../src/lipgloss"

# Upstream: examples/list/simple — a nested bulleted list with roman numerals
# for the sub-list.

l = Lipgloss::List.new(
  "A",
  "B",
  "C",
  Lipgloss::List.new(
    "D",
    "E",
    "F",
  ).enumerator(->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.roman(items, index) }),
  "G",
)

Lipgloss.println(l)
