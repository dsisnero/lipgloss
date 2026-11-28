require "./model"

# Port of vendor/lipgloss/examples/compat/bubbletea — the program wiring. The
# model lives in `model.cr` so the TUI parity harness can require it.

model = CompatBubbleteaExample::Model.new
final, err = Tea::Program.new(model).run
if error = err
  STDERR.puts "Uh oh: #{error.message}"
  exit 1
end

if result = final.as?(CompatBubbleteaExample::Model)
  if result.chosen?
    if result.yes?
      puts "Are you sure? It's not ripe yet."
    else
      puts "Well, alright. It was probably good, though."
    end
  end
end
