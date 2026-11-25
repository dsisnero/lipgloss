require "../../../../src/lipgloss"

# Upstream: examples/blending/linear-1d/standalone — Blend1D gradients rendered
# as rows of blocks inside a rounded border.

gradients = [
  [
    Lipgloss::Color.from_hex("#FF6B6B"), # Coral
    Lipgloss::Color.from_hex("#FFB74D"), # Orange
    Lipgloss::Color.from_hex("#FFDFBA"), # Peach
  ],
  [
    Lipgloss::Color.from_hex("#0077B6"), # Deep Blue
    Lipgloss::Color.from_hex("#48CAE4"), # Sky Blue
    Lipgloss::Color.from_hex("#ADE8F4"), # Light Blue
  ],
  [
    Lipgloss::Color.from_hex("#228B22"), # Forest Green
    Lipgloss::Color.from_hex("#90EE90"), # Light Green
    Lipgloss::Color.from_hex("#FFFFE0"), # Cream
  ],
  [
    Lipgloss::Color.from_hex("#9370DB"), # Medium Purple
    Lipgloss::Color.from_hex("#DDA0DD"), # Plum
    Lipgloss::Color.from_hex("#FFB6C1"), # Light Pink
  ],
  [
    Lipgloss::Color.from_hex("#9900FF"), # Purple
    Lipgloss::Color.from_hex("#00FA68"), # Lime
    Lipgloss::Color.from_hex("#ED5353"), # Red
  ],
]

has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)
light_dark = Lipgloss.light_dark(has_dark_bg)

# Create styles.
title_style = Lipgloss::Style.new
  .bold
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#2D3748"), Lipgloss::Color.from_hex("#E2E8F0")))
  .margin_bottom(1)
  .align(Lipgloss::Position::Center)

gradient_style = Lipgloss::Style.new
  .border(Lipgloss::Border.rounded)
  .border_foreground(light_dark.call(Lipgloss::Color.from_hex("#718096"), Lipgloss::Color.from_hex("#A0AEC0")))

content = String.build do |io|
  io << title_style.render("Color Gradient Examples with Blend1D")
  io << "\n"

  gradients.each do |gradient|
    blended_colors = Lipgloss.blend1d(40, gradient[0], gradient[1], gradient[2]) || raise "no gradient colours"

    gradient_bar = String.build do |bar|
      blended_colors.each do |color|
        block_style = Lipgloss::Style.new.foreground(color)
        bar << block_style.render("█")
      end
    end

    io << gradient_style.render(gradient_bar)
    io << "\n"
  end
end

Lipgloss.println(content)
