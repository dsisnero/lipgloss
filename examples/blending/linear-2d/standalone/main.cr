require "../../../../src/lipgloss"

# Upstream: examples/blending/linear-2d/standalone — Blend2D gradients rendered
# as 2D blocks, each with its own name and angle label.

record Gradient, name : String, stops : Array(Lipgloss::Color), angle : Float64

has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)
light_dark = Lipgloss.light_dark(has_dark_bg)

gradients = [
  Gradient.new("Sunset Diagonal", [
    Lipgloss::Color.from_hex("#FF6B6B"), # Coral
    Lipgloss::Color.from_hex("#FFB74D"), # Orange
    Lipgloss::Color.from_hex("#FFDFBA"), # Peach
  ], 45.0),
  Gradient.new("Ocean Wave", [
    Lipgloss::Color.from_hex("#0077B6"), # Deep Blue
    Lipgloss::Color.from_hex("#48CAE4"), # Sky Blue
    Lipgloss::Color.from_hex("#ADE8F4"), # Light Blue
  ], 90.0),
  Gradient.new("Forest Mist", [
    Lipgloss::Color.from_hex("#228B22"), # Forest Green
    Lipgloss::Color.from_hex("#90EE90"), # Light Green
    Lipgloss::Color.from_hex("#FFFFE0"), # Cream
  ], 135.0),
  Gradient.new("Purple Dream", [
    Lipgloss::Color.from_hex("#9370DB"), # Medium Purple
    Lipgloss::Color.from_hex("#DDA0DD"), # Plum
    Lipgloss::Color.from_hex("#FFB6C1"), # Light Pink
  ], 180.0),
  Gradient.new("Fire Gradient", [
    Lipgloss::Color.from_hex("#FF0000"), # Red
    Lipgloss::Color.from_hex("#FFA500"), # Orange
    Lipgloss::Color.from_hex("#FFFF00"), # Yellow
  ], 225.0),
]

# Create styles.
title_style = Lipgloss::Style.new
  .bold
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#2D3748"), Lipgloss::Color.from_hex("#E2E8F0")))
  .margin_bottom(1)
  .align(Lipgloss::Position::Center)

gradient_style = Lipgloss::Style.new
  .border(Lipgloss::Border.rounded)
  .border_foreground(light_dark.call(Lipgloss::Color.from_hex("#718096"), Lipgloss::Color.from_hex("#A0AEC0")))
  .margin_bottom(1)

gradient_name_style = Lipgloss::Style.new
  .bold
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#4A5568"), Lipgloss::Color.from_hex("#CBD5E0")))
  .margin_bottom(1)

content = String.build do |io|
  io << title_style.render("2D Color Gradient Examples with Blend2D")
  io << "\n\n"

  gradients.each do |gradient|
    # Generate the gradient using Blend2D.
    width, height = 30, 12
    blended_colors = Lipgloss.blend2d(width, height, gradient.angle, gradient.stops[0], gradient.stops[1], gradient.stops[2]) || raise "no gradient colours"

    # Create the gradient box using individual character styling.
    gradient_box = String.build do |box|
      height.times do |y| # Uses 1D row-major order.
        width.times do |x|
          index = y * width + x
          box << Lipgloss::Style.new
            .foreground(blended_colors[index])
            .render("█")
        end
        box << "\n" if y < height - 1 # End of row.
      end
    end

    io << gradient_name_style.render("%s (Angle: %.0f°)" % [gradient.name, gradient.angle])
    io << "\n"
    io << gradient_style.render(gradient_box)
    io << "\n"
  end
end

Lipgloss.println(content)
