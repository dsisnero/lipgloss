require "lipgloss"
require "bubbletea"

# Port of vendor/lipgloss/examples/compat/bubbletea.
#
# The upstream program keeps the compat colours, style definitions, the model and
# the program wiring in one `main.go`. They are split here into `model.cr` and
# `main.cr` so the TUI parity harness can require the model without running a
# program.
#
# `require "lipgloss"` (not a relative path) is deliberate: bubbletea depends on
# the published lipgloss shard, and `shard.override.yml` maps that dependency to
# this working tree, so both sides resolve to the same files.

module CompatBubbleteaExample
  FRAME_COLOR       = Lipgloss::Compat::AdaptiveColor.new(Lipgloss::Color.from_hex("#C5ADF9"), Lipgloss::Color.from_hex("#864EFF"))
  TEXT_COLOR        = Lipgloss::Compat::AdaptiveColor.new(Lipgloss::Color.from_hex("#696969"), Lipgloss::Color.from_hex("#bdbdbd"))
  KEYWORD_COLOR     = Lipgloss::Compat::AdaptiveColor.new(Lipgloss::Color.from_hex("#37CD96"), Lipgloss::Color.from_hex("#22C78A"))
  INACTIVE_BG_COLOR = Lipgloss::Compat::AdaptiveColor.new(Lipgloss::Color.from_hex("#988F95"), Lipgloss::Color.from_hex("#978692"))
  INACTIVE_FG_COLOR = Lipgloss::Compat::AdaptiveColor.new(Lipgloss::Color.from_hex("#FDFCE3"), Lipgloss::Color.from_hex("#FBFAE7"))

  # Style definitions.
  class Styles
    getter frame : Lipgloss::Style
    getter paragraph : Lipgloss::Style
    getter text : Lipgloss::Style
    getter keyword : Lipgloss::Style
    getter active_button : Lipgloss::Style
    getter inactive_button : Lipgloss::Style

    # Styles are initialized based on the background color of the terminal.
    def initialize
      # adaptive.Color() can be used to choose the appropriate light or dark
      # color based on the detected background color.
      @frame = Lipgloss::Style.new
        .border(Lipgloss::Border.rounded)
        .border_foreground(FRAME_COLOR)
        .padding(1, 3)
        .margin(1, 3)
      @paragraph = Lipgloss::Style.new
        .width(40)
        .margin_bottom(1)
        .align(Lipgloss::Position::Center)
      @text = Lipgloss::Style.new
        .foreground(TEXT_COLOR)
      @keyword = Lipgloss::Style.new
        .foreground(KEYWORD_COLOR)
        .bold(true)

      @active_button = Lipgloss::Style.new
        .padding(0, 3)
        .background(Lipgloss::Color.from_hex("#FF6AD2"))
        .foreground(Lipgloss::Color.from_hex("#FFFCC2"))
      @inactive_button = @active_button
        .background(INACTIVE_BG_COLOR)
        .foreground(INACTIVE_FG_COLOR)
    end
  end

  class Model
    include Tea::Model

    getter styles : Styles
    property? yes : Bool
    property? chosen : Bool
    property? aborted : Bool

    def initialize(@yes = true, @styles = Styles.new, @chosen = false, @aborted = false)
    end

    def init : Tea::Cmd?
      nil
    end

    def update(msg : Tea::Msg) : {Tea::Model, Tea::Cmd?}
      case msg
      when Tea::Key
        case msg.string
        when "q", "esc", "ctrl+c"
          @aborted = true
          return {self, Tea.quit}
        when "enter"
          @chosen = true
          return {self, Tea.quit}
        when "left", "right", "h", "l"
          @yes = !@yes
        when "y"
          @yes = true
          @chosen = true
          return {self, Tea.quit}
        when "n"
          @yes = false
          @chosen = true
          return {self, Tea.quit}
        end
      end

      {self, nil}
    end

    def view : Tea::View
      # We're about to exit, so wipe the UI.
      return Tea.new_view("") if @chosen || @aborted

      s = @styles
      yes = "Yes"
      no = "No"

      if @yes
        yes = s.active_button.render(yes)
        no = s.inactive_button.render(no)
      else
        yes = s.inactive_button.render(yes)
        no = s.active_button.render(no)
      end

      content = s.frame.render(
        Lipgloss.join_vertical(
          Lipgloss::Position::Center,
          s.paragraph.render(
            s.text.render("Are you sure you want to eat that ") +
            s.keyword.render("moderatly ripe") +
            s.text.render(" banana?"),
          ),
          yes + "  " + no,
        ),
      )
      Tea.new_view(content)
    end
  end
end
