require "./report"
require "../../examples/compat/bubbletea/model"

# Crystal side of tools/tui_parity for examples/compat/bubbletea, mirroring
# compat_bubbletea_probe_test.go (the Go side). The compat colours resolve through
# a global background flag, so the script pins it on both sides and renders the
# same model first dark, then light, before exercising the keys.
module TuiParity::CompatBubbletea
  extend self

  def frames : String
    String.build do |io|
      Lipgloss::Compat.has_dark_background = true
      model = CompatBubbleteaExample::Model.new
      report(io, "dark", model, nil)

      Lipgloss::Compat.has_dark_background = false
      report(io, "light", model, nil)

      model, cmd = step(model, Tea::Key.new("", 0, Ultraviolet::KeyLeft))
      report(io, "light key left", model, cmd)

      model, cmd = step(model, Tea::Key.new("y", 0, 'y'.ord))
      report(io, "light key y", model, cmd)

      light = CompatBubbleteaExample::Model.new
      report(io, "light fresh", light, nil)

      light, cmd = step(light, Tea::Key.new("n", 0, 'n'.ord))
      report(io, "light key n", light, cmd)

      Lipgloss::Compat.has_dark_background = true
      dark = CompatBubbleteaExample::Model.new
      dark, cmd = step(dark, Tea::Key.new("", 0, Ultraviolet::KeyEscape))
      report(io, "dark key esc", dark, cmd)
    end
  end

  private def report(io : IO, step : String, model : CompatBubbleteaExample::Model, cmd : Tea::Cmd?) : Nil
    state = "yes=#{model.yes?} chosen=#{model.chosen?} aborted=#{model.aborted?}"
    Report.frame(io, step, state, model.view, cmd)
  end

  private def step(model : CompatBubbleteaExample::Model, msg : Tea::Msg) : {CompatBubbleteaExample::Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(CompatBubbleteaExample::Model), cmd}
  end
end

{% if flag?(:tui_probe) %}
  print TuiParity::CompatBubbletea.frames
{% end %}
