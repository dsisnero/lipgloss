require "../../../src/lipgloss"

# Upstream: examples/color/standalone — detect the terminal background and pick
# light or dark colors accordingly, without Bubble Tea.

# Query for the background color. We only need to do this once, and only when
# using Lip Gloss standalone.
has_dark_bg = Lipgloss.has_dark_background(STDIN, STDOUT)

# Create a new helper function for choosing either a light or dark color based
# on the detected background color.
light_dark = Lipgloss.light_dark(has_dark_bg)

# Define some styles.
frame_style = Lipgloss::Style.new
  .border(Lipgloss::Border.rounded)
  .border_foreground(light_dark.call(Lipgloss::Color.from_hex("#C5ADF9"), Lipgloss::Color.from_hex("#864EFF")))
  .padding(1, 3)
  .margin(1, 3)
paragraph_style = Lipgloss::Style.new
  .width(40)
  .margin_bottom(1)
  .align(Lipgloss::Position::Center)
text_style = Lipgloss::Style.new
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#696969"), Lipgloss::Color.from_hex("#bdbdbd")))
keyword_style = Lipgloss::Style.new
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#37CD96"), Lipgloss::Color.from_hex("#22C78A")))
  .bold

active_button = Lipgloss::Style.new
  .padding(0, 3)
  .background(Lipgloss::Color.from_hex("#FF6AD2"))
  .foreground(Lipgloss::Color.from_hex("#FFFCC2"))
inactive_button = active_button
  .background(light_dark.call(Lipgloss::Color.from_hex("#988F95"), Lipgloss::Color.from_hex("#978692")))
  .foreground(light_dark.call(Lipgloss::Color.from_hex("#FDFCE3"), Lipgloss::Color.from_hex("#FBFAE7")))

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
