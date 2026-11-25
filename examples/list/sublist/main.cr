require "../../../src/lipgloss"

# Upstream: examples/list/sublist — a deeply nested list mixing styles,
# gradients, rendered blocks and a table.

has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)
light_dark = Lipgloss.light_dark(has_dark_bg)

purple = Lipgloss::Style.new.foreground(Lipgloss.color("99")).margin_right(1)

pink = Lipgloss::Style.new.foreground(Lipgloss.color("212")).margin_right(1)

base = Lipgloss::Style.new.margin_bottom(1).margin_left(1)

faint = Lipgloss::Style.new.faint(true)

dim = Lipgloss.color("250")
highlight = Lipgloss::Color.from_hex("#EE6FF8")

special = light_dark.call(Lipgloss::Color.from_hex("#43BF6D"), Lipgloss::Color.from_hex("#73F59F"))

checklist_enum_style = ->(_items : Lipgloss::List::Items, index : Int32) do
  case index
  when 1, 2, 4
    Lipgloss::Style.new.foreground(special).padding_right(1)
  else
    Lipgloss::Style.new.padding_right(1)
  end
end

checklist_enum = ->(_items : Lipgloss::List::Items, index : Int32) do
  case index
  when 1, 2, 4
    "✓"
  else
    "•"
  end
end

checklist_style = ->(_items : Lipgloss::List::Items, index : Int32) do
  case index
  when 1, 2, 4
    Lipgloss::Style.new.strikethrough(true).foreground(
      light_dark.call(Lipgloss::Color.from_hex("#969B86"), Lipgloss::Color.from_hex("#696969"))
    )
  else
    Lipgloss::Style.new
  end
end

gradient = Lipgloss.blend1d(
  5,
  Lipgloss::Color.from_hex("#F25D94"),
  Lipgloss::Color.from_hex("#643AFF"),
).as(Array(Lipgloss::Color))

title_style = Lipgloss::Style.new.italic(true).foreground(Lipgloss::Color.from_hex("#FFF7DB"))

lipgloss_style_func = ->(items : Lipgloss::List::Items, index : Int32) do
  if index == items.length - 1
    title_style.padding(1, 2).margin(0, 0, 1, 0).max_width(20).background(gradient[index])
  else
    title_style.padding(0, 5 - index, 0, index + 2).max_width(20).background(gradient[index])
  end
end

history = "Medieval quince preserves, which went by the French name cotignac, produced in a clear version and a fruit pulp version, began to lose their medieval seasoning of spices in the 16th century. In the 17th century, La Varenne provided recipes for both thick and clear cotignac."

l = Lipgloss::List.new
  .enumerator_style(purple)
  .item("Lip Gloss")
  .item("Blush")
  .item("Eye Shadow")
  .item("Mascara")
  .item("Foundation")
  .item(
    Lipgloss::List.new
      .enumerator_style(pink)
      .item("Citrus Fruits to Try")
      .item(
        Lipgloss::List.new
          .item_style_func(checklist_style)
          .enumerator_style_func(checklist_enum_style)
          .enumerator(checklist_enum)
          .item("Grapefruit")
          .item("Yuzu")
          .item("Citron")
          .item("Kumquat")
          .item("Pomelo")
      )
      .item("Actual Lip Gloss Vendors")
      .item(
        Lipgloss::List.new
          .item_style_func(checklist_style)
          .enumerator_style_func(checklist_enum_style)
          .enumerator(checklist_enum)
          .item("Glossier")
          .item("Claire‘s Boutique")
          .item("Nyx")
          .item("Mac")
          .item("Milk")
          .item(
            Lipgloss::List.new
              .enumerator_style(purple)
              .enumerator(->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.dash(items, index) })
              .item_style_func(lipgloss_style_func)
              .item("Lip Gloss")
              .item("Lip Gloss")
              .item("Lip Gloss")
              .item("Lip Gloss")
              .item(
                Lipgloss::List.new
                  .enumerator_style(Lipgloss::Style.new.foreground(gradient[4]).margin_right(1))
                  .item("\nStyle Definitions for Nice Terminal Layouts\n─────")
                  .item("From Charm")
                  .item("https://github.com/charmbracelet/lipgloss")
                  .item(
                    Lipgloss::List.new
                      .enumerator_style(Lipgloss::Style.new.foreground(gradient[3]).margin_right(1))
                      .item("Emperors: Julio-Claudian dynasty")
                      .item(
                        Lipgloss::Style.new.padding(1).render(
                          Lipgloss::List.new(
                            "Augustus",
                            "Tiberius",
                            "Caligula",
                            "Claudius",
                            "Nero",
                          ).enumerator(->(items : Lipgloss::List::Items, index : Int32) { Lipgloss::List.roman(items, index) }).to_s
                        )
                      )
                      .item(
                        Lipgloss::Style.new
                          .bold(true)
                          .foreground(Lipgloss::Color.from_hex("#FAFAFA"))
                          .background(Lipgloss::Color.from_hex("#7D56F4"))
                          .align_horizontal(Lipgloss::Position::Center)
                          .align_vertical(Lipgloss::Position::Center)
                          .padding(1, 3)
                          .margin(0, 1, 1, 1)
                          .width(40)
                          .render(history)
                      )
                      .item(
                        Lipgloss::StyleTable::Table.new
                          .width(30)
                          .border_style(purple.margin_right(0))
                          .style_func(->(row : Int32, col : Int32) do
                            style = Lipgloss::Style.new

                            if col == 0
                              style = style.align(Lipgloss::Position::Center)
                            else
                              style = style.align(Lipgloss::Position::Right).padding_right(2)
                            end
                            if row == 0
                              style.bold(true).align(Lipgloss::Position::Center).padding_right(0)
                            else
                              style.faint(true)
                            end
                          end)
                          .headers("ITEM", "QUANTITY")
                          .row("Apple", "6")
                          .row("Banana", "10")
                          .row("Orange", "2")
                          .row("Strawberry", "12")
                      )
                      .item("Documents")
                      .item(
                        Lipgloss::List.new
                          .enumerator(->(_items : Lipgloss::List::Items, i : Int32) do
                            i == 1 ? "│\n│" : " "
                          end)
                          .item_style_func(->(_items : Lipgloss::List::Items, i : Int32) do
                            i == 1 ? base.foreground(highlight) : base.foreground(dim)
                          end)
                          .enumerator_style_func(->(_items : Lipgloss::List::Items, i : Int32) do
                            i == 1 ? Lipgloss::Style.new.foreground(highlight) : Lipgloss::Style.new.foreground(dim)
                          end)
                          .item("Foo Document\n" + faint.render("1 day ago"))
                          .item("Bar Document\n" + faint.render("2 days ago"))
                          .item("Baz Document\n" + faint.render("10 minutes ago"))
                          .item("Qux Document\n" + faint.render("1 month ago"))
                      )
                      .item("EOF")
                  )
                  .item("go get github.com/charmbracelet/lipgloss/list\n")
              )
              .item("See ya later")
          )
      )
      .item("List")
  )
  .item("xoxo, Charm_™")

Lipgloss.println(l)
