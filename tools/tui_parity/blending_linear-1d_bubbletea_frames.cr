require "./report"
require "../../examples/blending/linear-1d/bubbletea/model"

# Crystal side of tools/tui_parity for examples/blending/linear-1d/bubbletea,
# mirroring linear_1d_bubbletea_probe_test.go (the Go side). The gradient bars
# are driven by the window width, so the script sends WindowSizeMsg before
# looking at a gradient frame.
module TuiParity::Linear1DBubbletea
  extend self

  def frames : String
    String.build do |io|
      model = Linear1DBubbleteaExample::Model.new(Linear1DBubbleteaExample::Styles.new(true))
      report(io, "initial", model, nil)

      model, cmd = step(model, Tea::WindowSizeMsg.new(80, 24))
      report(io, "window 80x24", model, cmd)

      model, cmd = step(model, Tea::BackgroundColorMsg.new(Colorful.hex("#000000")))
      report(io, "bg dark", model, cmd)

      model, cmd = step(model, Tea::BackgroundColorMsg.new(Colorful.hex("#FFFFFF")))
      report(io, "bg light", model, cmd)

      model, cmd = step(model, key_code(Ultraviolet::KeyEscape))
      report(io, "key esc", model, cmd)
    end
  end

  private def report(io : IO, step : String, model : Linear1DBubbleteaExample::Model, cmd : Tea::Cmd?) : Nil
    state = "width=#{model.width} height=#{model.height}"
    Report.frame(io, step, state, model.view, cmd)
  end

  private def key_code(code : Int32) : Tea::KeyPressMsg
    Tea::Key.new("", 0, code)
  end

  private def step(model : Linear1DBubbleteaExample::Model, msg : Tea::Msg) : {Linear1DBubbleteaExample::Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(Linear1DBubbleteaExample::Model), cmd}
  end
end

{% if flag?(:tui_probe) %}
  print TuiParity::Linear1DBubbletea.frames
{% end %}
