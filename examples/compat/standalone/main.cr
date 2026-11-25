require "../../../src/lipgloss"

# Upstream: examples/compat/standalone — the same standalone adaptive-color
# layout as examples/color/standalone, but using the compat package's
# AdaptiveColor values instead of a LightDark helper.

FRAME_COLOR       = Lipgloss::Compat::AdaptiveColor.new(light: Lipgloss::Color.from_hex("#C5ADF9"), dark: Lipgloss::Color.from_hex("#864EFF"))
TEXT_COLOR        = Lipgloss::Compat::AdaptiveColor.new(light: Lipgloss::Color.from_hex("#696969"), dark: Lipgloss::Color.from_hex("#bdbdbd"))
KEYWORD_COLOR     = Lipgloss::Compat::AdaptiveColor.new(light: Lipgloss::Color.from_hex("#37CD96"), dark: Lipgloss::Color.from_hex("#22C78A"))
INACTIVE_BG_COLOR = Lipgloss::Compat::AdaptiveColor.new(light: Lipgloss::Color.from_hex("#988F95"), dark: Lipgloss::Color.from_hex("#978692"))
INACTIVE_FG_COLOR = Lipgloss::Compat::AdaptiveColor.new(light: Lipgloss::Color.from_hex("#FDFCE3"), dark: Lipgloss::Color.from_hex("#FBFAE7"))

# Define some styles. AdaptiveColor picks the appropriate light or dark color
# based on the detected background color.
frame_style = Lipgloss::Style.new
  .border(Lipgloss::Border.rounded)
  .border_foreground(FRAME_COLOR)
  .padding(1, 3)
  .margin(1, 3)
paragraph_style = Lipgloss::Style.new
  .width(40)
  .margin_bottom(1)
  .align(Lipgloss::Position::Center)
text_style = Lipgloss::Style.new
  .foreground(TEXT_COLOR)
keyword_style = Lipgloss::Style.new
  .foreground(KEYWORD_COLOR)
  .bold

active_button = Lipgloss::Style.new
  .padding(0, 3)
  .background(Lipgloss::Color.from_hex("#FF6AD2"))
  .foreground(Lipgloss::Color.from_hex("#FFFCC2"))
inactive_button = active_button
  .background(INACTIVE_BG_COLOR)
  .foreground(INACTIVE_FG_COLOR)

# Build layout.
text = paragraph_style.render(
  text_style.render("Are you sure you want to eat that ") +
  keyword_style.render("moderatly ripe") +
  text_style.render(" banana?")
)
buttons = active_button.render("Yes") + "  " + inactive_button.render("No")
block = frame_style.render(
  Lipgloss.join_vertical(Lipgloss::Position::Center, text, buttons)
)

# Print the block to stdout. It's important to use Lip Gloss's print functions
# to ensure that colors are downsampled correctly. If output isn't a TTY (i.e.
# we're logging to a file) colors will be stripped entirely.
Lipgloss.println(block)
