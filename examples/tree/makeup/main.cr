require "../../../src/lipgloss"

# Upstream: examples/tree/makeup — a rootless nested tree with the rounded
# enumerator and separate enumerator, root and item styles.

enumerator_style = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(63)).margin_right(1)
root_style = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(35))
item_style = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(212))

t = Lipgloss::Tree.root("⁜ Makeup")
  .child(
    "Glossier",
    "Fenty Beauty",
    Lipgloss::Tree.new.child(
      "Gloss Bomb Universal Lip Luminizer",
      "Hot Cheeks Velour Blushlighter",
    ),
    "Nyx",
    "Mac",
    "Milk",
  )
  .enumerator(->(children : Lipgloss::Tree::Children, index : Int32) { Lipgloss::Tree.rounded_enumerator(children, index) })
  .enumerator_style(enumerator_style)
  .indenter_style(enumerator_style)
  .root_style(root_style)
  .item_style(item_style)

Lipgloss.println(t)
