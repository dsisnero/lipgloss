require "lipgloss"
require "bubbletea"

# Port of vendor/lipgloss/examples/blending/linear-2d/bubbletea.
#
# The upstream program keeps the gradient table, the model and the program wiring
# in one `main.go`. They are split here into `model.cr` and `main.cr` so the TUI
# parity harness can require the model without running a program.
#
# `require "lipgloss"` (not a relative path) is deliberate: bubbletea depends on
# the published lipgloss shard, and `shard.override.yml` maps that dependency to
# this working tree, so both sides resolve to the same files.

module Linear2DBubbleteaExample
  # Charmtone hex values, copied from github.com/charmbracelet/x/exp/charmtone
  # (pinned by examples/go.mod).
  CHERRY   = Lipgloss::Color.from_hex("#FF388B") # charmtone.Cherry
  CHARPLE  = Lipgloss::Color.from_hex("#6B50FF") # charmtone.Charple
  GUAC     = Lipgloss::Color.from_hex("#00b875") # charmtone.Guac
  SRIRACHA = Lipgloss::Color.from_hex("#EB4268") # charmtone.Sriracha

  GRADIENTS = [
    [
      Lipgloss::Color.from_hex("#FF6B6B"), # Coral
      Lipgloss::Color.from_hex("#FFB74D"), # Orange
      Lipgloss::Color.from_hex("#FFDFBA"), # Peach
    ] of Lipgloss::Color,
    [
      Lipgloss::Color.from_hex("#0077B6"), # Deep Blue
      Lipgloss::Color.from_hex("#48CAE4"), # Sky Blue
      Lipgloss::Color.from_hex("#ADE8F4"), # Light Blue
    ] of Lipgloss::Color,
    [
      Lipgloss::Color.from_hex("#228B22"), # Forest Green
      Lipgloss::Color.from_hex("#90EE90"), # Light Green
      Lipgloss::Color.from_hex("#FFFFE0"), # Cream
    ] of Lipgloss::Color,
    [
      Lipgloss::Color.from_hex("#9370DB"), # Medium Purple
      Lipgloss::Color.from_hex("#DDA0DD"), # Plum
      Lipgloss::Color.from_hex("#FFB6C1"), # Light Pink
    ] of Lipgloss::Color,
    [
      Lipgloss::Color.from_hex("#9900FF"), # Purple
      Lipgloss::Color.from_hex("#00FA68"), # Lime
      Lipgloss::Color.from_hex("#ED5353"), # Red
    ] of Lipgloss::Color,
  ]

  class Model
    include Tea::Model

    # UI state.
    property window_width : Int32
    property window_height : Int32
    property box_width : Int32
    property box_height : Int32
    property angle : Float64
    property selected_gradient : Int32

    # UI styles.
    getter info_style : Lipgloss::Style
    getter controls_style : Lipgloss::Style
    getter gradient_box_style : Lipgloss::Style
    getter gradients : Array(Lipgloss::Color)

    def initialize(
      @box_width = 20,
      @box_height = 10,
      @angle = 45.0,
      @selected_gradient = 0,
      @window_width = 0,
      @window_height = 0,
      @info_style = Lipgloss::Style.new.foreground(Lipgloss::Color.from_hex("#888888")).margin_top(1),
      @controls_style = Lipgloss::Style.new.foreground(Lipgloss::Color.from_hex("#666666")).margin_top(1),
      @gradient_box_style = Lipgloss::Style.new
        .border(Lipgloss::Border.rounded)
        .border_foreground_blend(CHERRY, CHARPLE, GUAC, CHARPLE, SRIRACHA),
    )
      @gradients = [] of Lipgloss::Color
    end

    def init : Tea::Cmd?
      nil
    end

    def update(msg : Tea::Msg) : {Tea::Model, Tea::Cmd?}
      case msg
      when Tea::WindowSizeMsg
        @window_width = msg.width
        @window_height = msg.height
        update_gradient
      when Tea::Key
        case msg.string
        when "q", "ctrl+c", "esc"
          return {self, Tea.quit}
        when "a"
          @angle = (@angle + 15) % 360
          update_gradient
        when "d"
          @angle = (@angle - 15 + 360) % 360
          update_gradient
        when "left"
          @box_width -= 2
          update_gradient
        when "right"
          @box_width += 2
          update_gradient
        when "up"
          @box_height -= 1
          update_gradient
        when "down"
          @box_height += 1
          update_gradient
        when "1", "2", "3", "4", "5", "6", "7", "8", "9"
          selected = msg.string[0].ord - '1'.ord
          @selected_gradient = Math.max(0, Math.min(selected, GRADIENTS.size - 1))
          update_gradient
        end
      when Tea::MouseClickMsg
        if msg.mouse.button == Ultraviolet::MouseButton::Left
          @box_width = msg.mouse.x
          @box_height = msg.mouse.y
          update_gradient
        end
      end

      {self, nil}
    end

    private def update_gradient : Nil
      @box_width = clamp(@box_width, 5, @window_width - @gradient_box_style.get_horizontal_frame_size)
      @box_height = clamp(
        @box_height,
        3,
        @window_height - @gradient_box_style.get_vertical_frame_size -
        @info_style.get_vertical_frame_size - @controls_style.get_vertical_frame_size - 2,
      )

      # Since gradients that might be large can take up more memory, only generate
      # gradients when the box size (potentially) changes.
      @gradients = Lipgloss.blend2d(
        @box_width, @box_height, @angle, GRADIENTS[@selected_gradient]
      ) || [] of Lipgloss::Color
    end

    def view : Tea::View
      view = Tea.new_view("")
      view.alt_screen = true
      view.mouse_mode = Tea::MouseMode::CellMotion

      # Wait until we generate the initial gradient/get window size.
      return view if @gradients.empty? || @window_width == 0 || @window_height == 0

      # Build the gradient content.
      gradient_content = String::Builder.new
      @box_height.times do |y| # Uses 1D row-major order.
        @box_width.times do |x|
          index = y * @box_width + x
          gradient_content << Lipgloss::Style.new
            .background(@gradients[index])
            .render(" ")
        end
        gradient_content << "\n" if y < @box_height - 1 # End of row.
      end

      gradient = @gradient_box_style.render(gradient_content.to_s)

      info = @info_style.width(@window_width).render(
        "Size: %dx%d | Angle: %.1f° | Colors: %d" % [
          @box_width,
          @box_height,
          @angle,
          GRADIENTS[@selected_gradient].size,
        ]
      )

      controls = @controls_style.width(@window_width).render(
        "Controls: a/d (angle) | ←→ (width) | ↑↓ (height) | 1-%d (color scheme) | mouse click" % [
          GRADIENTS.size,
        ]
      )

      content = Lipgloss::Style.new
        .width(@window_width)
        .height(@window_height)
        .render(
          Lipgloss.join_vertical(
            Lipgloss::Position::Top,
            Lipgloss::Style.new
              .width(@window_width)
              .height(@window_height - Lipgloss.height(info) - Lipgloss.height(controls))
              .render(gradient),
            info,
            controls,
          ),
        )
      view.content = content
      view
    end

    private def clamp(value : Int32, low : Int32, high : Int32) : Int32
      Math.min(high, Math.max(low, value))
    end
  end
end
