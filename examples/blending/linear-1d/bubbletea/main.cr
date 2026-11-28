require "./model"

# Port of vendor/lipgloss/examples/blending/linear-1d/bubbletea — the program
# wiring. The model lives in `model.cr` so the TUI parity harness can require it.

model = Linear1DBubbleteaExample::Model.new(Linear1DBubbleteaExample::Styles.new(true))
_, err = Tea::Program.new(model).run
if error = err
  STDERR.puts "Uh oh: #{error.message}"
  exit 1
end
