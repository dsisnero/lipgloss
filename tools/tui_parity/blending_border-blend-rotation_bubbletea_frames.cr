require "./report"
require "../../examples/blending/border-blend-rotation/bubbletea/model"

# Crystal side of tools/tui_parity for
# examples/blending/border-blend-rotation/bubbletea, mirroring
# blending_border-blend-rotation_bubbletea_probe_test.go (the Go side). The
# rotation is driven by tick messages; the script sends them directly (the tick
# command the model returns is reported but never executed), so no timer runs.
module TuiParity::BorderBlendRotationBubbletea
  extend self

  def frames : String
    String.build do |io|
      model = BorderBlendRotationExample::Model.new
      report(io, "initial", model, nil)

      model, cmd = step(model, BorderBlendRotationExample::BorderRotationTickMsg.new(5))
      report(io, "tick 5", model, cmd)

      model, cmd = step(model, BorderBlendRotationExample::BorderRotationTickMsg.new(10))
      report(io, "tick 10", model, cmd)

      model, cmd = step(model, BorderBlendRotationExample::BorderRotationTickMsg.new(355))
      report(io, "tick 355", model, cmd)

      model, cmd = step(model, BorderBlendRotationExample::BorderRotationTickMsg.new(360))
      report(io, "tick 360", model, cmd)

      model, cmd = step(model, BorderBlendRotationExample::BorderRotationTickMsg.new(725))
      report(io, "tick 725", model, cmd)

      model, cmd = step(model, Tea::Key.new("", 0, Ultraviolet::KeyEscape))
      report(io, "key esc", model, cmd)
    end
  end

  private def report(io : IO, step : String, model : BorderBlendRotationExample::Model, cmd : Tea::Cmd?) : Nil
    Report.frame(io, step, "rotation=#{model.border_rotation}", model.view, cmd)
  end

  private def step(model : BorderBlendRotationExample::Model, msg : Tea::Msg) : {BorderBlendRotationExample::Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(BorderBlendRotationExample::Model), cmd}
  end
end

{% if flag?(:tui_probe) %}
  print TuiParity::BorderBlendRotationBubbletea.frames
{% end %}
