require "./spec_helper"
require "golden"
require "../tools/tui_parity/color_bubbletea_frames"
require "../tools/tui_parity/compat_bubbletea_frames"
require "../tools/tui_parity/blending_linear-1d_bubbletea_frames"
require "../tools/tui_parity/blending_linear-2d_bubbletea_frames"
require "../tools/tui_parity/blending_border-blend-rotation_bubbletea_frames"

# Frames of the Bubble Tea examples: each model's `view` output for a scripted
# message sequence (window size, background colour, keys, ticks, mouse), captured
# from the pinned Go program by tools/tui_parity/run.sh. Treat these goldens as Go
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

  it "matches go's compat/bubbletea views" do
    Golden.assert_snapshot("tui/compat_bubbletea", TuiParity::CompatBubbletea.frames)
  end

  it "matches go's blending/linear-1d/bubbletea views" do
    Golden.assert_snapshot("tui/blending_linear-1d_bubbletea", TuiParity::Linear1DBubbletea.frames)
  end

  it "matches go's blending/linear-2d/bubbletea views" do
    Golden.assert_snapshot("tui/blending_linear-2d_bubbletea", TuiParity::Linear2DBubbletea.frames)
  end

  it "matches go's blending/border-blend-rotation/bubbletea views" do
    Golden.assert_snapshot(
      "tui/blending_border-blend-rotation_bubbletea",
      TuiParity::BorderBlendRotationBubbletea.frames
    )
  end
end
