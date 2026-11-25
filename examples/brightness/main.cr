require "../../src/lipgloss"

# Upstream: examples/brightness — Lighten/Darken brightness ramps for a few base
# colors, standalone (no Bubble Tea).

has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)
light_dark = Lipgloss.light_dark(has_dark_bg)

# Base colors to demonstrate lightening and darkening. Go iterates a map, which
# makes the block order random upstream; this port fixes the order and the
# parity checker sorts the blocks before comparing.
base_colors = [
  {"Red", Lipgloss::Color.from_hex("#FF0000")},
  {"Blue", Lipgloss::Color.from_hex("#0066FF")},
  {"Green", Lipgloss::Color.from_hex("#00FF00")},
  {"Gray", Lipgloss::Color.from_hex("#808080")},
]

# Percentage to lighten/darken by.
percentage = 0.05 # 5%

# Number of steps to generate.
steps = 20

color_name_style = Lipgloss::Style.new
  .bold
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#2D3748"), Lipgloss::Color.from_hex("#E2E8F0")))

content = String.build do |io|
  base_colors.each do |name, base_color|
    io << color_name_style.render(name)
    io << "\n"

    # Create lightened variations.
    io << "Lightened: "
    steps.times do |i|
      lightened = Lipgloss.lighten(base_color, percentage * (i + 1))
      io << Lipgloss::Style.new
        .foreground(lightened)
        .render("██")
    end
    io << "\n"

    # Create darkened variations.
    io << "Darkened:  "
    steps.times do |i|
      darkened = Lipgloss.darken(base_color, percentage * (i + 1))
      io << Lipgloss::Style.new
        .foreground(darkened)
        .render("██")
    end
    io << "\n\n"
  end
end

Lipgloss.println(content)
