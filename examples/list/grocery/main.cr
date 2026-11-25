require "../../../src/lipgloss"

# Upstream: examples/list/grocery — checkmarks and strikethrough for the items
# already purchased.

purchased = [
  "Bananas",
  "Barley",
  "Cashews",
  "Coconut Milk",
  "Dill",
  "Eggs",
  "Fish Cake",
  "Leeks",
  "Papaya",
]

grocery_enumerator = ->(items : Lipgloss::List::Items, i : Int32) do
  value = items.at(i).try(&.value)
  purchased.any? { |purchased_item| purchased_item == value } ? "✓" : "•"
end

dim_enum_style = Lipgloss::Style.new.foreground(Lipgloss.color("240")).margin_right(1)
highlighted_enum_style = Lipgloss::Style.new.foreground(Lipgloss.color("10")).margin_right(1)

enum_style_func = ->(items : Lipgloss::List::Items, i : Int32) do
  value = items.at(i).try(&.value)
  purchased.any? { |purchased_item| purchased_item == value } ? highlighted_enum_style : dim_enum_style
end

item_style_func = ->(items : Lipgloss::List::Items, i : Int32) do
  item_style = Lipgloss::Style.new.foreground(Lipgloss.color("255"))
  value = items.at(i).try(&.value)
  purchased.any? { |purchased_item| purchased_item == value } ? item_style.strikethrough(true) : item_style
end

l = Lipgloss::List.new(
  "Artichoke",
  "Baking Flour", "Bananas", "Barley", "Bean Sprouts",
  "Cashew Apple", "Cashews", "Coconut Milk", "Curry Paste", "Currywurst",
  "Dill", "Dragonfruit", "Dried Shrimp",
  "Eggs",
  "Fish Cake", "Furikake",
  "Jicama",
  "Kohlrabi",
  "Leeks", "Lentils", "Licorice Root",
)
  .enumerator(grocery_enumerator)
  .enumerator_style_func(enum_style_func)
  .item_style_func(item_style_func)

Lipgloss.println(l)
