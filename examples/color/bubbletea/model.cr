require "lipgloss"
require "bubbletea"

# Port of vendor/lipgloss/examples/color/bubbletea.
#
# The upstream program keeps style definitions, the model and the program wiring
# in one `main.go`. They are split here into `model.cr` (numbered 1:1 with the
# Go declarations) and `main.cr`, so the TUI parity harness can require the
# model and drive it without running a program.
#
# `require "lipgloss"` (not a relative path) is deliberate: bubbletea depends on
# the published lipgloss shard, and `shard.override.yml` maps that dependency to
# this working tree, so both sides resolve to the same files.

module ColorBubbleteaExample
  # Style definitions.
  class Styles
    getter frame : Lipgloss::Style
    getter paragraph : Lipgloss::Style
    getter text : Lipgloss::Style
    getter keyword : Lipgloss::Style
    getter active_button : Lipgloss::Style
    getter inactive_button : Lipgloss::Style

    # Styles are initialized based on the background color of the terminal.
    def initialize(background_is_dark : Bool)
      # Create a new helper function for choosing either a light or dark color
      # based on the detected background color.
      light_dark = Lipgloss.light_dark(background_is_dark)

      # adaptive.Color() can be used to choose the appropriate light or dark
      # color based on the detected background color.
      @frame = Lipgloss::Style.new
        .border(Lipgloss::Border.rounded)
        .border_foreground(light_dark.call(
          Lipgloss::Color.from_hex("#C5ADF9"),
          Lipgloss::Color.from_hex("#864EFF")))
        .padding(1, 3)
        .margin(1, 3)
      @paragraph = Lipgloss::Style.new
        .width(40)
        .margin_bottom(1)
        .align(Lipgloss::Position::Center)
      @text = Lipgloss::Style.new
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#696969"),
          Lipgloss::Color.from_hex("#bdbdbd")))
      @keyword = Lipgloss::Style.new
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#37CD96"),
          Lipgloss::Color.from_hex("#22C78A")))
        .bold(true)

      @active_button = Lipgloss::Style.new
        .padding(0, 3)
        .background(Lipgloss::Color.from_hex("#FF6AD2"))
        .foreground(Lipgloss::Color.from_hex("#FFFCC2"))
      @inactive_button = @active_button
        .background(light_dark.call(
          Lipgloss::Color.from_hex("#988F95"),
          Lipgloss::Color.from_hex("#978692")))
        .foreground(light_dark.call(
          Lipgloss::Color.from_hex("#FDFCE3"),
          Lipgloss::Color.from_hex("#FBFAE7")))
    end
  end

  class Model
    include Tea::Model

    getter styles : Styles?
    property? yes = false
    property? chosen = false
    property? aborted = false

    def init : Tea::Cmd?
      # Go's Init does `m.yes = true` through a value receiver, so the store is
      # lost and the initial state is the one a zero model has: "No" active.
      Tea.request_background_color
    end

    def update(msg : Tea::Msg) : {Tea::Model, Tea::Cmd?}
      case msg
      # Bubble Tea automatically detects the background color on start. We listen
      # for the response here, then initialize our styles accordingly.
      when Tea::BackgroundColorMsg
        @styles = Styles.new(msg.is_dark?)
        {self, nil}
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
        {self, nil}
      else
        {self, nil}
      end
    end

    def view : Tea::View
      styles = @styles
      # We haven't received tea.BackgroundColorMsg yet. Don't worry, it'll be
      # here in a flash.
      return Tea.new_view("") if styles.nil?
      # We're about to exit, so wipe the UI.
      return Tea.new_view("") if @chosen || @aborted

      s = styles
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
