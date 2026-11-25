require "../../../src/lipgloss"

# Upstream: examples/tree/styles — per-level enumerator and indenter colours.
# The Go program prints with fmt.Println, so escape codes are not stripped.

purple = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(99)).margin_right(1)
pink = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(212)).margin_right(1)

t = Lipgloss::Tree.new
  .child(
    "Glossier",
    "Claire’s Boutique",
    Lipgloss::Tree.root("Nyx")
      .child("Lip Gloss", "Foundation")
      .enumerator_style(pink)
      .indenter_style(purple),
    "Mac",
    "Milk",
  )
  .enumerator_style(purple)
  .indenter_style(purple)

puts t
