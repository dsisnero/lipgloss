require "../../src/lipgloss"

# Upstream: examples/canvas — layers composited onto a canvas, with cards whose
# rounded borders use a blended foreground and charmtone colors.

# Charmtone hex values, copied from
# github.com/charmbracelet/x/exp/charmtone (pinned by examples/go.mod).
CHERRY   = Lipgloss::Color.from_hex("#FF388B") # charmtone.Cherry
CHARPLE  = Lipgloss::Color.from_hex("#6B50FF") # charmtone.Charple
GUAC     = Lipgloss::Color.from_hex("#00b875") # charmtone.Guac
SRIRACHA = Lipgloss::Color.from_hex("#EB4268") # charmtone.Sriracha
IRON     = Lipgloss::Color.from_hex("#4D4C57") # charmtone.Iron
BUTTER   = Lipgloss::Color.from_hex("#FFFAF1") # charmtone.Butter
SMOKE    = Lipgloss::Color.from_hex("#BFBCC8") # charmtone.Smoke
PEPPER   = Lipgloss::Color.from_hex("#201F26") # charmtone.Pepper
SQUID    = Lipgloss::Color.from_hex("#858392") # charmtone.Squid
CHARCOAL = Lipgloss::Color.from_hex("#3A3943") # charmtone.Charcoal

# new_field fills a rectangular area with a given character in a given color.
def new_field(rows : Int32, cols : Int32, color : Lipgloss::StyleColor) : String
  field_style = Lipgloss::Style.new.foreground(color)
  field_builder = String::Builder.new
  rows.times do |i|
    cols.times do
      field_builder << "/"
    end
    field_builder << "\n" if i < rows - 1
  end
  field_style.render(field_builder.to_s)
end

# new_card creates a little card with rounded borders and a text label.
def new_card(dark_mode : Bool, text : String) : String
  light_dark = Lipgloss.light_dark(dark_mode)

  Lipgloss::Style.new
    .border(Lipgloss::Border.rounded)
    .border_foreground_blend(
      CHERRY,
      CHARPLE,
      GUAC,
      CHARPLE,
      SRIRACHA,
    )
    .foreground(light_dark.call(IRON, BUTTER))
    .height(9)
    .width(16)
    .padding_top(3)
    .align(Lipgloss::Position::Center)
    .render(text)
end

dark_mode = Lipgloss.has_dark_background(STDIN, STDOUT)
light_dark = Lipgloss.light_dark(dark_mode)

# A few text blocks.
lighter_field = new_field(17, 43, light_dark.call(SMOKE, PEPPER))
darker_field = new_field(17, 43, light_dark.call(SQUID, CHARCOAL))

# A few layers. Layers are created from strings (or blocks of text).
pickles = Lipgloss.new_layer(new_card(dark_mode, "Pickles"))
melon = Lipgloss.new_layer(new_card(dark_mode, "Bitter Melon"))
sriracha = Lipgloss.new_layer(new_card(dark_mode, "Sriracha"))

# Let's create our layers.
layers = {
  # Layers can have X, Y, and Z offsets. By default, X, Y, and Z are all 0.
  Lipgloss.new_layer(lighter_field).x(5).y(2),

  # Layers can be nested.
  Lipgloss.new_layer(darker_field).add_layers(
    pickles.x(4).y(2).z(1), # the Z index places this layer above the others
    melon.x(22).y(1),
    sriracha.x(11).y(7),
  ),
}

# A compositor takes multiple layers and composites them together into a single
# output.
comp = Lipgloss.new_compositor(*layers)

Lipgloss.println(comp.render)
