require "./model"

# Port of vendor/lipgloss/examples/blending/linear-2d/bubbletea — the program
# wiring. The model lives in `model.cr` so the TUI parity harness can require it.

model = Linear2DBubbleteaExample::Model.new
_, err = Tea::Program.new(model).run
if error = err
  STDOUT.puts "Alas, there's been an error: #{error.message}"
  exit 1
end
