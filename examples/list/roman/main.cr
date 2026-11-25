require "../../../src/lipgloss"

# Upstream: examples/list/roman — Roman-numeral enumerators with separate
# enumerator and item styles.

enumerator_style = Lipgloss::Style.new.foreground(Lipgloss.color("99")).margin_right(1)
item_style = Lipgloss::Style.new.foreground(Lipgloss.color("255")).margin_right(1)

l = Lipgloss::List.new(
  "Glossier",
  "Claire’s Boutique",
  "Nyx",
  "Mac",
  "Milk",
)
  .enumerator(->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.roman(items, index) })
  .enumerator_style(enumerator_style)
  .item_style(item_style)

Lipgloss.println(l)
