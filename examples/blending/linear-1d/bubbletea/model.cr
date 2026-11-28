require "lipgloss"
require "bubbletea"

# Port of vendor/lipgloss/examples/blending/linear-1d/bubbletea.
#
# The upstream program keeps the gradient table, style definitions, the model and
# the program wiring in one `main.go`. They are split here into `model.cr` and
# `main.cr` so the TUI parity harness can require the model without running a
# program.
#
# `require "lipgloss"` (not a relative path) is deliberate: bubbletea depends on
# the published lipgloss shard, and `shard.override.yml` maps that dependency to
# this working tree, so both sides resolve to the same files.

module Linear1DBubbleteaExample
  record Gradient, name : String, stops : Array(Lipgloss::Color)

  GRADIENTS = [
    Gradient.new("Sunset", [
      Lipgloss::Color.from_hex("#FF6B6B"), # Coral
      Lipgloss::Color.from_hex("#FFB74D"), # Orange
      Lipgloss::Color.from_hex("#FFDFBA"), # Peach
    ] of Lipgloss::Color),
    Gradient.new("Ocean", [
      Lipgloss::Color.from_hex("#0077B6"), # Deep Blue
      Lipgloss::Color.from_hex("#48CAE4"), # Sky Blue
      Lipgloss::Color.from_hex("#ADE8F4"), # Light Blue
    ] of Lipgloss::Color),
    Gradient.new("Forest", [
      Lipgloss::Color.from_hex("#228B22"), # Forest Green
      Lipgloss::Color.from_hex("#90EE90"), # Light Green
      Lipgloss::Color.from_hex("#FFFFE0"), # Cream
    ] of Lipgloss::Color),
    Gradient.new("Purple Dream", [
      Lipgloss::Color.from_hex("#9370DB"), # Medium Purple
      Lipgloss::Color.from_hex("#DDA0DD"), # Plum
      Lipgloss::Color.from_hex("#FFB6C1"), # Light Pink
    ] of Lipgloss::Color),
    Gradient.new("Fire", [
      Lipgloss::Color.from_hex("#FF0000"), # Red
      Lipgloss::Color.from_hex("#FFA500"), # Orange
      Lipgloss::Color.from_hex("#FFFF00"), # Yellow
    ] of Lipgloss::Color),
  ]

  # Style definitions.
  class Styles
    getter title : Lipgloss::Style
    getter gradient_name : Lipgloss::Style
    getter info : Lipgloss::Style

    def initialize(dark : Bool)
      light_dark = Lipgloss.light_dark(dark)

      @title = Lipgloss::Style.new
        .bold(true)
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#2D3748"),
          Lipgloss::Color.from_hex("#E2E8F0")))
        .margin_bottom(1)
        .align(Lipgloss::Position::Center)

      @gradient_name = Lipgloss::Style.new
        .bold(true)
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#4A5568"),
          Lipgloss::Color.from_hex("#CBD5E0")))
        .padding_right(1)

      @info = Lipgloss::Style.new
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#718096"),
          Lipgloss::Color.from_hex("#A0AEC0")))
        .italic(true)
    end
  end

  class Model
    include Tea::Model

    property width : Int32
    property height : Int32
    getter styles : Styles

    def initialize(@styles : Styles, @width = 0, @height = 0)
    end

    def init : Tea::Cmd?
      Tea.request_background_color
    end

    def update(msg : Tea::Msg) : {Tea::Model, Tea::Cmd?}
      case msg
      when Tea::WindowSizeMsg
        @width = msg.width
        @height = msg.height
      when Tea::BackgroundColorMsg
        @styles = Styles.new(msg.is_dark?)
      when Tea::Key
        case msg.string
        when "q", "esc", "ctrl+c"
          return {self, Tea.quit}
        end
      end

      {self, nil}
    end

    def view : Tea::View
      max_title_width = 0
      GRADIENTS.each do |gradient|
        width = Lipgloss.width(@styles.gradient_name.render(gradient.name))
        max_title_width = width if width > max_title_width
      end

      content = String::Builder.new
      content << @styles.title.render("Color Gradient Examples with Blend1D")
      content << "\n\n"

      GRADIENTS.each do |gradient|
        title = @styles.gradient_name.width(max_title_width).render(gradient.name)
        content << title

        blended_colors = Lipgloss.blend1d(@width - max_title_width, gradient.stops) || [] of Lipgloss::Color
        blended_colors.each do |color|
          content << Lipgloss::Style.new.background(color).foreground(color).render("█")
        end

        content << "\n"
      end

      content << "\n"
      content << @styles.info.render("Press Q to exit")

      view = Tea.new_view(content.to_s)
      view.cursor = Tea::Cursor.new(0, 0)
      view.alt_screen = true
      view
    end
  end
end
