require "./report"
require "../../examples/blending/linear-2d/bubbletea/model"

# Crystal side of tools/tui_parity for examples/blending/linear-2d/bubbletea,
# mirroring blending_linear-2d_bubbletea_probe_test.go (the Go side). The view is
# empty until a window size arrives and the gradient is generated, so the script
# sends WindowSizeMsg first, then exercises every key the model handles plus a
# mouse click.
module TuiParity::Linear2DBubbletea
  extend self

  def frames : String
    String.build do |io|
      model = Linear2DBubbleteaExample::Model.new
      report(io, "initial", model, nil)

      model, cmd = step(model, Tea::WindowSizeMsg.new(80, 24))
      report(io, "window 80x24", model, cmd)

      model, cmd = step(model, key_text("a"))
      report(io, "key a", model, cmd)

      model, cmd = step(model, key_text("d"))
      report(io, "key d", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyRight))
      report(io, "key right", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyLeft))
      report(io, "key left", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyDown))
      report(io, "key down", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyUp))
      report(io, "key up", model, cmd)

      model, cmd = step(model, key_text("3"))
      report(io, "key 3", model, cmd)

      model, cmd = step(model, mouse_click(30, 8))
      report(io, "mouse click 30,8", model, cmd)

      model, cmd = step(model, key_text("q"))
      report(io, "key q", model, cmd)
    end
  end

  private def report(io : IO, step : String, model : Linear2DBubbleteaExample::Model, cmd : Tea::Cmd?) : Nil
    state = String.build do |state_io|
      state_io << "window=" << model.window_width << 'x' << model.window_height
      state_io << " box=" << model.box_width << 'x' << model.box_height
      state_io << " angle=" << ("%.1f" % model.angle)
      state_io << " gradient=" << model.selected_gradient
      state_io << " colors=" << model.gradients.size
    end
    Report.frame(io, step, state, model.view, cmd)
  end

  private def key_code(code : Int32) : Tea::KeyPressMsg
    Tea::Key.new("", 0, code)
  end

  private def key_text(text : String) : Tea::KeyPressMsg
    Tea::Key.new(text, 0, text[0].ord)
  end

  private def mouse_click(x : Int32, y : Int32) : Tea::MouseClickMsg
    Tea::MouseClickMsg.new(Tea::Mouse.new(x, y, Ultraviolet::MouseButton::Left))
  end

  private def step(model : Linear2DBubbleteaExample::Model, msg : Tea::Msg) : {Linear2DBubbleteaExample::Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(Linear2DBubbleteaExample::Model), cmd}
  end
end

{% if flag?(:tui_probe) %}
  print TuiParity::Linear2DBubbletea.frames
{% end %}
