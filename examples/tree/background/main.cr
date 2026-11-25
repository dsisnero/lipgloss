require "../../../src/lipgloss"

# Upstream: examples/tree/background — a table of contents where every tree
# element is padded and painted with a background colour.

dark_bg = Lipgloss::Style.new
  .background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 0))
  .padding(0, 1)

header_item_style = Lipgloss::Style.new
  .background(Lipgloss::Color.from_hex("#ee6ff8"))
  .foreground(Lipgloss::Color.from_hex("#ecfe65"))
  .bold(true)
  .padding(0, 1)

item_style = header_item_style.background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 0))

t = Lipgloss::Tree.root("# Table of Contents")
  .root_style(item_style)
  .item_style(item_style)
  .enumerator_style(dark_bg)
  .indenter_style(dark_bg)
  .child(
    Lipgloss::Tree.root("## Chapter 1")
      .child("Chapter 1.1")
      .child("Chapter 1.2"),
  )
  .child(
    Lipgloss::Tree.root("## Chapter 2")
      .child("Chapter 2.1")
      .child("Chapter 2.2"),
  )

Lipgloss.println(t)
