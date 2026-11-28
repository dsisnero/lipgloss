require "lipgloss"
require "bubbletea"

# Port of vendor/lipgloss/examples/blending/border-blend-rotation/bubbletea.
#
# The upstream program keeps the tick message, the model and the program wiring
# in one `main.go`. They are split here into `model.cr` and `main.cr` so the TUI
# parity harness can require the model without running a program.
#
# `require "lipgloss"` (not a relative path) is deliberate: bubbletea depends on
# the published lipgloss shard, and `shard.override.yml` maps that dependency to
# this working tree, so both sides resolve to the same files.

module BorderBlendRotationExample
  BORDER_ROTATION_FPS   = 15
  BORDER_ROTATION_STEPS =  5

  struct BorderRotationTickMsg
    include Tea::Msg

    getter value : Int32

    def initialize(@value : Int32)
    end
  end

  def self.border_rotation_tick(current : Int32) : Tea::Cmd
    Tea.tick(Time::Span.new(nanoseconds: 1_000_000_000 // BORDER_ROTATION_FPS)) do |_time|
      BorderRotationTickMsg.new(current + BORDER_ROTATION_STEPS)
    end
  end

  class Model
    include Tea::Model

    property border_rotation : Int32

    def initialize(@border_rotation = 0)
    end

    def init : Tea::Cmd?
      BorderBlendRotationExample.border_rotation_tick(0)
    end

    def update(msg : Tea::Msg) : {Tea::Model, Tea::Cmd?}
      case msg
      when Tea::Key
        case msg.string
        when "q", "esc", "ctrl+c"
          return {self, Tea.quit}
        end
      when BorderRotationTickMsg
        @border_rotation = msg.value
        return {self, BorderBlendRotationExample.border_rotation_tick(msg.value)}
      end

      {self, nil}
    end

    def view : Tea::View
      view = Tea.new_view(
        Lipgloss::Style.new
          .border(Lipgloss::Border.rounded)
          .border_foreground_blend(
            Lipgloss::Color.from_hex("#00FA68"),
            Lipgloss::Color.from_hex("#9900FF"),
            Lipgloss::Color.from_hex("#ED5353"),
            Lipgloss::Color.from_hex("#9900FF"),
            Lipgloss::Color.from_hex("#00FA68"),
          )
          .border_foreground_blend_offset(@border_rotation)
          .width(60)
          .height(15)
          .render("Hello, world!")
      )
      view.alt_screen = true
      view
    end
  end
end
