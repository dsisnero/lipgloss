require "./model"

# Port of vendor/lipgloss/examples/blending/border-blend-rotation/bubbletea — the
# program wiring. The model lives in `model.cr` so the TUI parity harness can
# require it.

model = BorderBlendRotationExample::Model.new
_, err = Tea::Program.new(model).run
if error = err
  STDERR.puts "Uh oh: #{error.message}"
  exit 1
end
