require "./spec_helper"
require "golden"
require "../tools/tui_parity/color_bubbletea_frames"

# Frames of the Bubble Tea examples: the model's `view` output for a scripted
# message sequence (window size, background colour, keys), captured from the
# pinned Go program by tools/tui_parity/run.sh. Treat these goldens as Go
# output: re-capture with `make tui-capture` (which re-runs the differential
# harness first) after a pin bump or a new scripted step — never edit them to
# match Crystal.
describe "Lipgloss parity: TUI example frames" do
  Golden.dir = "spec/testdata"
  # Golden.init honours GOLDEN_UPDATE=1; without it the first run only writes a
  # .golden.new pending file.
  Golden.init

  it "matches go's color/bubbletea views" do
    Golden.assert_snapshot("tui/color_bubbletea", TuiParity::ColorBubbletea.frames)
  end
end
