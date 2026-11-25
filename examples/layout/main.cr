require "../../src/lipgloss"

# Port of vendor/lipgloss/examples/layout: a full document assembled from tabs,
# a gradient title, a dialog, a colour grid, two lists, paragraphs, a status bar
# and a composited modal.

# In real life situations we'd adjust the document to fit the width we've
# detected. In the case of this example we're hardcoding the width, and later
# using the detected width only to truncate in order to avoid jaggy wrapping.
WIDTH = 96

# How wide to render various columns in the layout.
COLUMN_WIDTH = 30

# Go's term.GetSize, with its "0 when not a terminal" contract.
private def terminal_width(io : IO) : Int32
  return 0 unless io.is_a?(IO::FileDescriptor) && io.tty?
  Ultraviolet::Console.new(input: io, output: io).winsize.col.to_i
rescue
  0
end

private def blend!(steps : Int32, *stops : Lipgloss::Color) : Array(Lipgloss::Color)
  Lipgloss.blend1d(steps, stops.to_a) || raise "blend1d(#{steps}) produced no colours"
end

# colorGrid blends colors from 4 corner quadrants, into a box region.
private def color_grid(x_steps : Int32, y_steps : Int32) : Array(Array(Lipgloss::Color))
  left_colors = blend!(y_steps, Lipgloss::Color.from_hex("#F25D94"), Lipgloss::Color.from_hex("#643AFF"))
  right_colors = blend!(y_steps, Lipgloss::Color.from_hex("#EDFF82"), Lipgloss::Color.from_hex("#14F9D5"))

  grid = Array(Array(Lipgloss::Color)).new(y_steps)
  y_steps.times do |y|
    row_colors = blend!(x_steps, left_colors[y], right_colors[y])
    grid << row_colors.first(x_steps)
  end
  grid
end

# applyGradient applies a gradient to the given string, one grapheme at a time.
private def apply_gradient(base : Lipgloss::Style, input : String, from : Lipgloss::Color, to : Lipgloss::Color) : String
  chars = [] of String
  input.each_grapheme { |grapheme| chars << grapheme.to_s }

  gradient = blend!(chars.size, from, to)
  String.build do |io|
    chars.each_with_index do |char, i|
      io << base.foreground(gradient[i]).render(char)
    end
  end
end

# Detect the background color.
has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)

# A helper function for choosing either a light or dark color based on the
# detected background color.
light_dark = Lipgloss.light_dark(has_dark_bg)

# Style definitions.

# General.

subtle = light_dark.call(Lipgloss::Color.from_hex("#D9DCCF"), Lipgloss::Color.from_hex("#383838"))
highlight = light_dark.call(Lipgloss::Color.from_hex("#874BFD"), Lipgloss::Color.from_hex("#7D56F4"))
special = light_dark.call(Lipgloss::Color.from_hex("#43BF6D"), Lipgloss::Color.from_hex("#73F59F"))

divider = Lipgloss::Style.new
  .set_string("•")
  .padding(0, 1)
  .foreground(subtle)
  .string

url = ->(str : String) { Lipgloss::Style.new.foreground(special).render(str) }

# Tabs.

active_tab_border = Lipgloss::Border.new(
  top: "─",
  bottom: " ",
  left: "│",
  right: "│",
  top_left: "╭",
  top_right: "╮",
  bottom_left: "┘",
  bottom_right: "└",
)

tab_border = Lipgloss::Border.new(
  top: "─",
  bottom: "─",
  left: "│",
  right: "│",
  top_left: "╭",
  top_right: "╮",
  bottom_left: "┴",
  bottom_right: "┴",
)

tab = Lipgloss::Style.new
  .border(tab_border, true)
  .border_foreground(highlight)
  .padding(0, 1)

active_tab = tab.border(active_tab_border, true)

tab_gap = tab
  .border_top(false)
  .border_left(false)
  .border_right(false)

# Title.

title_style = Lipgloss::Style.new
  .margin_left(1)
  .margin_right(5)
  .padding(0, 1)
  .italic
  .foreground(Lipgloss::Color.from_hex("#FFF7DB"))
  .set_string("Lip Gloss")

desc_style = Lipgloss::Style.new.margin_top(1)

info_style = Lipgloss::Style.new
  .border_style(Lipgloss::Border.normal)
  .border_top(true)
  .border_foreground(subtle)

# Dialog.

dialog_box_style = Lipgloss::Style.new
  .border(Lipgloss::Border.rounded)
  .border_foreground(Lipgloss::Color.from_hex("#874BFD"))
  .padding(1, 0)
  .border_top(true)
  .border_left(true)
  .border_right(true)
  .border_bottom(true)

button_style = Lipgloss::Style.new
  .foreground(Lipgloss::Color.from_hex("#FFF7DB"))
  .background(Lipgloss::Color.from_hex("#888B7E"))
  .padding(0, 3)
  .margin_top(1)

active_button_style = button_style
  .foreground(Lipgloss::Color.from_hex("#FFF7DB"))
  .background(Lipgloss::Color.from_hex("#F25D94"))
  .margin_right(2)
  .underline

# List.

list_style = Lipgloss::Style.new
  .border(Lipgloss::Border.normal, false, true, false, false)
  .border_foreground(subtle)
  .margin_right(1)
  .height(8)
  .width(WIDTH // 3)

list_header_style = Lipgloss::Style.new
  .border_style(Lipgloss::Border.normal)
  .border_bottom(true)
  .border_foreground(subtle)
  .margin_right(2)

list_header = ->(str : String) { list_header_style.render(str) }

list_item_style = Lipgloss::Style.new.padding_left(2)
list_item = ->(str : String) { list_item_style.render(str) }

check_mark = Lipgloss::Style.new
  .set_string("✓")
  .foreground(special)
  .padding_right(1)
  .string

list_done = ->(str : String) do
  check_mark + Lipgloss::Style.new
    .strikethrough
    .foreground(light_dark.call(Lipgloss::Color.from_hex("#969B86"), Lipgloss::Color.from_hex("#696969")))
    .render(str)
end

# Paragraphs/History.

history_style = Lipgloss::Style.new
  .align(Lipgloss::Position::Left)
  .foreground(Lipgloss::Color.from_hex("#FAFAFA"))
  .background(highlight)
  .margin(1, 3, 0, 0)
  .padding(1, 2)
  .height(19)
  .width(COLUMN_WIDTH)

# Status Bar.

status_nugget = Lipgloss::Style.new
  .foreground(Lipgloss::Color.from_hex("#FFFDF5"))
  .padding(0, 1)

status_bar_style = Lipgloss::Style.new
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#343433"), Lipgloss::Color.from_hex("#C1C6B2")))
  .background(light_dark.call(Lipgloss::Color.from_hex("#D9DCCF"), Lipgloss::Color.from_hex("#353533")))

status_style = Lipgloss::Style.new
  .inherit(status_bar_style)
  .foreground(Lipgloss::Color.from_hex("#FFFDF5"))
  .background(Lipgloss::Color.from_hex("#FF5F87"))
  .padding(0, 1)
  .margin_right(1)

encoding_style = status_nugget
  .background(Lipgloss::Color.from_hex("#A550DF"))
  .align(Lipgloss::Position::Right)

status_text = Lipgloss::Style.new.inherit(status_bar_style)

fish_cake_style = status_nugget.background(Lipgloss::Color.from_hex("#6124DF"))

# Floating thing.

floating_style = Lipgloss::Style.new
  .italic
  .foreground(Lipgloss::Color.from_hex("#FFF7DB"))
  .background(Lipgloss::Color.from_hex("#F25D94"))
  .padding(1, 6)
  .align(Lipgloss::Position::Center)

# Page.

doc_style = Lipgloss::Style.new.padding(1, 2, 1, 2)

physical_width = terminal_width(STDOUT)
doc = String::Builder.new

# Tabs.
row = Lipgloss.join_horizontal(
  Lipgloss::Position::Top,
  active_tab.render("Lip Gloss"),
  tab.render("Blush"),
  tab.render("Eye Shadow"),
  tab.render("Mascara"),
  tab.render("Foundation"),
)
gap = tab_gap.render(" " * Math.max(0, WIDTH - Lipgloss.width(row) - 2))
row = Lipgloss.join_horizontal(Lipgloss::Position::Bottom, row, gap)
doc << row << "\n\n"

# Title.
colors = color_grid(1, 5)
title = String::Builder.new
colors.each_with_index do |col, i|
  offset = 2
  title << title_style.margin_left(i * offset).background(col[0]).string
  title << '\n' if i < colors.size - 1
end

desc = Lipgloss.join_vertical(
  Lipgloss::Position::Left,
  desc_style.render("Style Definitions for Nice Terminal Layouts"),
  info_style.render("From Charm" + divider + url.call("https://github.com/charmbracelet/lipgloss")),
)

row = Lipgloss.join_horizontal(Lipgloss::Position::Top, title.to_s, desc)
doc << row << "\n\n"

# Dialog.
ok_button = active_button_style.render("Yes")
cancel_button = button_style.render("Maybe")

grad = apply_gradient(
  Lipgloss::Style.new,
  "Are you sure you want to eat marmalade?",
  Lipgloss::Color.from_hex("#EDFF82"),
  Lipgloss::Color.from_hex("#F25D94"),
)

question = Lipgloss::Style.new
  .width(50)
  .align(Lipgloss::Position::Center)
  .render(grad)

buttons = Lipgloss.join_horizontal(Lipgloss::Position::Top, ok_button, cancel_button)
ui = Lipgloss.join_vertical(Lipgloss::Position::Center, question, buttons)

dialog = Lipgloss.place(
  WIDTH, 9,
  Lipgloss::Position::Center, Lipgloss::Position::Center,
  dialog_box_style.render(ui),
  Lipgloss.with_whitespace_chars("猫咪"),
  Lipgloss.with_whitespace_style(Lipgloss::Style.new.foreground(subtle)),
)

doc << dialog << "\n\n"

# Color grid.
color_block = String.build do |io|
  color_grid(14, 8).each do |row_colors|
    row_colors.each do |color|
      io << Lipgloss::Style.new.set_string("  ").background(color).string
    end
    io << '\n'
  end
end

lists = Lipgloss.join_horizontal(
  Lipgloss::Position::Top,
  list_style.render(
    Lipgloss.join_vertical(
      Lipgloss::Position::Left,
      list_header.call("Citrus Fruits to Try"),
      list_done.call("Grapefruit"),
      list_done.call("Yuzu"),
      list_item.call("Citron"),
      list_item.call("Kumquat"),
      list_item.call("Pomelo"),
    ),
  ),
  list_style.render(
    Lipgloss.join_vertical(
      Lipgloss::Position::Left,
      list_header.call("Actual Lip Gloss Vendors"),
      list_item.call("Glossier"),
      list_item.call("Claire‘s Boutique"),
      list_done.call("Nyx"),
      list_item.call("Mac"),
      list_done.call("Milk"),
    ),
  ),
)

doc << Lipgloss.join_horizontal(
  Lipgloss::Position::Top,
  lists,
  Lipgloss::Style.new.margin_left(1).render(color_block),
)

# Marmalade history.
history_a = "The Romans learned from the Greeks that quinces slowly cooked with honey would “set” when cool. The Apicius gives a recipe for preserving whole quinces, stems and leaves attached, in a bath of honey diluted with defrutum: Roman marmalade. Preserves of quince and lemon appear (along with rose, apple, plum and pear) in the Book of ceremonies of the Byzantine Emperor Constantine VII Porphyrogennetos."
history_b = "Medieval quince preserves, which went by the French name cotignac, produced in a clear version and a fruit pulp version, began to lose their medieval seasoning of spices in the 16th century. In the 17th century, La Varenne provided recipes for both thick and clear cotignac."
history_c = "In 1524, Henry VIII, King of England, received a “box of marmalade” from Mr. Hull of Exeter. This was probably marmelada, a solid quince paste from Portugal, still made and sold in southern Europe today. It became a favourite treat of Anne Boleyn and her ladies in waiting."

doc << Lipgloss.join_horizontal(
  Lipgloss::Position::Top,
  history_style.align(Lipgloss::Position::Right).render(history_a),
  history_style.align(Lipgloss::Position::Center).render(history_b),
  history_style.margin_right(0).render(history_c),
)

doc << "\n\n"

# Status bar.
status_key = status_style.render("STATUS")
encoding = encoding_style.render("UTF-8")
fish_cake = fish_cake_style.render("🍥 Fish Cake")
light_dark_state = has_dark_bg ? "Dark" : "Light"
status_val = status_text
  .width(WIDTH - Lipgloss.width(status_key) - Lipgloss.width(encoding) - Lipgloss.width(fish_cake))
  .render("Ravishingly " + light_dark_state + "!")

bar = Lipgloss.join_horizontal(
  Lipgloss::Position::Top,
  status_key,
  status_val,
  encoding,
  fish_cake,
)

doc << status_bar_style.width(WIDTH).render(bar.to_s)

doc_style = doc_style.max_width(physical_width) if physical_width > 0

# Render the document.
document = doc_style.render(doc.to_s)

# Surprise! Composite some bonus content on top of the document.
modal = floating_style.render("Now with Compositing!")
comp = Lipgloss.new_compositor(
  Lipgloss.new_layer(document),
  Lipgloss.new_layer(modal).x(58).y(44),
)

# We use a special Lipgloss writer to downsample colors to the terminal's color
# palette. And, if output's not a TTY, we will remove color entirely.
Lipgloss.println(comp.render)
