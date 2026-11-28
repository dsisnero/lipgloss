require "./report"
require "../../examples/color/bubbletea/model"

# Crystal side of tools/tui_parity for examples/color/bubbletea: drives the model
# through the same scripted message sequence as color_bubbletea_probe_test.go (the
# Go side), so the harness can diff them byte for byte and the specs can snapshot
# the frames with `golden`.
#
# The frames are the model's `view` output plus its state flags. They are not a
# whole-program capture: the renderer belongs to bubbletea, not lipgloss, so the
# parity target is the view lipgloss produces.
module TuiParity::ColorBubbletea
  extend self

  def frames : String
    String.build do |io|
      model = ColorBubbleteaExample::Model.new
      report(io, "initial", model, nil)

      model, cmd = step(model, Tea::WindowSizeMsg.new(80, 24))
      report(io, "window 80x24", model, cmd)

      model, cmd = step(model, Tea::BackgroundColorMsg.new(Colorful.hex("#000000")))
      report(io, "bg dark", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyLeft))
      report(io, "key left", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyLeft))
      report(io, "key left again", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyRight))
      report(io, "key right", model, cmd)

      model, cmd = step(model, key_text("y"))
      report(io, "key y", model, cmd)

      light = ColorBubbleteaExample::Model.new
      light, cmd = step(light, Tea::BackgroundColorMsg.new(Colorful.hex("#FFFFFF")))
      report(io, "bg light", light, cmd)

      light, cmd = step(light, key_code(Ultraviolet::KeyLeft))
      report(io, "light key left", light, cmd)

      light, cmd = step(light, key_text("n"))
      report(io, "light key n", light, cmd)

      quit = ColorBubbleteaExample::Model.new
      quit, _ = step(quit, Tea::BackgroundColorMsg.new(Colorful.hex("#000000")))
      quit, cmd = step(quit, key_code(Ultraviolet::KeyEscape))
      report(io, "key esc", quit, cmd)
    end
  end

  private def report(io : IO, step : String, model : ColorBubbleteaExample::Model, cmd : Tea::Cmd?) : Nil
    state = String.build do |state_io|
      state_io << "styles=" << (!model.styles.nil?)
      state_io << " yes=" << model.yes? << " chosen=" << model.chosen? << " aborted=" << model.aborted?
    end
    Report.frame(io, step, state, model.view, cmd)
  end

  private def key_code(code : Int32) : Tea::KeyPressMsg
    Tea::Key.new("", 0, code)
  end

  private def key_text(text : String) : Tea::KeyPressMsg
    Tea::Key.new(text, 0, text[0].ord)
  end

  # `Tea::Model#update` returns the interface type; the example's model is the
  # only implementation it ever produces.
  private def step(model : ColorBubbleteaExample::Model, msg : Tea::Msg) : {ColorBubbleteaExample::Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(ColorBubbleteaExample::Model), cmd}
  end
end

# Built with -Dtui_probe, this file is the Crystal half of the harness; the spec
# requires it without the flag and asserts the same frames from a golden.
{% if flag?(:tui_probe) %}
  print TuiParity::ColorBubbletea.frames
{% end %}
