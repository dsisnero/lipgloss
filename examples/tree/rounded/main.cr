require "../../../src/lipgloss"

# Upstream: examples/tree/rounded — nested roots with the rounded enumerator
# and a shared item/enumerator style.

item_style = Lipgloss::Style.new.margin_right(1)
enumerator_style = Lipgloss::Style.new.foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 8)).margin_right(1)

t = Lipgloss::Tree.root("Groceries")
  .child(
    Lipgloss::Tree.root("Fruits")
      .child(
        "Blood Orange",
        "Papaya",
        "Dragonfruit",
        "Yuzu",
      ),
    Lipgloss::Tree.root("Items")
      .child(
        "Cat Food",
        "Nutella",
        "Powdered Sugar",
      ),
    Lipgloss::Tree.root("Veggies")
      .child(
        "Leek",
        "Artichoke",
      ),
  )
  .item_style(item_style)
  .enumerator_style(enumerator_style)
  .enumerator(->(children : Lipgloss::Tree::Children, index : Int32) { Lipgloss::Tree.rounded_enumerator(children, index) })
  .indenter_style(enumerator_style)

Lipgloss.println(t)
