require "../../../src/lipgloss"

# Upstream: examples/list/duckduckgoose — a custom enumerator that honks only
# for the goose.

duck_duck_goose_enumerator = ->(items : Lipgloss::List::Items, i : Int32) do
  items.at(i).try(&.value) == "Goose" ? "Honk →" : " "
end

enum_style = Lipgloss::Style.new.foreground(Lipgloss::Color.from_hex("#00d787")).margin_right(1)
item_style = Lipgloss::Style.new.foreground(Lipgloss.color("255"))

l = Lipgloss::List.new("Duck", "Duck", "Duck", "Goose", "Duck")
  .item_style(item_style)
  .enumerator_style(enum_style)
  .enumerator(duck_duck_goose_enumerator)

Lipgloss.println(l)
