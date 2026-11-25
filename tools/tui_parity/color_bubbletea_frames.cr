require "../../examples/color/bubbletea/model"

# Crystal side of tools/tui_parity: drives the example's model through the same
# scripted message sequence as color_bubbletea_probe_test.go (the Go side) and
# renders the same report, so the harness can diff them byte for byte and the
# specs can snapshot the frames with `golden`.
#
# The frames are the model's `view` output plus its state flags. They are not a
# whole-program capture: the renderer belongs to bubbletea, not lipgloss, so the
# parity target is the view lipgloss produces.
module TuiParity::ColorBubbletea
  extend self

  def frames : String
    String.build do |io|
      model = Model.new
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

      light = Model.new
      light, cmd = step(light, Tea::BackgroundColorMsg.new(Colorful.hex("#FFFFFF")))
      report(io, "bg light", light, cmd)

      light, cmd = step(light, key_code(Ultraviolet::KeyLeft))
      report(io, "light key left", light, cmd)

      light, cmd = step(light, key_text("n"))
      report(io, "light key n", light, cmd)

      quit = Model.new
      quit, _ = step(quit, Tea::BackgroundColorMsg.new(Colorful.hex("#000000")))
      quit, cmd = step(quit, key_code(Ultraviolet::KeyEscape))
      report(io, "key esc", quit, cmd)
    end
  end

  private def cmd_state(cmd : Tea::Cmd?) : String
    cmd.nil? ? "nil" : "set"
  end

  private def report(io : IO, step : String, model : Model, cmd : Tea::Cmd?) : Nil
    view = model.view
    content = view.content

    io << "== " << step << '\n'
    io << "styles=" << (!model.styles.nil?) << " yes=" << model.yes? << " chosen=" << model.chosen?
    io << " aborted=" << model.aborted? << " cmd=" << cmd_state(cmd) << '\n'
    io << "alt_screen=" << view.alt_screen? << '\n'
    io << "content=\"" << escape_view(content) << "\"\n"
  end

  # Render a view as a single line: escapes as \e, newlines as \n, tabs as
  # \t. The line is quoted, so it never ends in a space even when the frame
  # does — the repo hook rejects trailing whitespace in fixtures. The Go probe
  # implements the same rules.
  private def escape_view(input : String) : String
    String.build do |io|
      input.each_char do |char|
        case char
        when '\\' then io << "\\\\"
        when '\e' then io << "\\e"
        when '\n' then io << "\\n"
        when '\t' then io << "\\t"
        else           io << char
        end
      end
    end
  end

  private def key_code(code : Int32) : Tea::KeyPressMsg
    Tea::Key.new("", 0, code)
  end

  private def key_text(text : String) : Tea::KeyPressMsg
    Tea::Key.new(text, 0, text[0].ord)
  end

  # `Tea::Model#update` returns the interface type; the example's model is the
  # only implementation it ever produces.
  private def step(model : Model, msg : Tea::Msg) : {Model, Tea::Cmd?}
    updated, cmd = model.update(msg)
    {updated.as(Model), cmd}
  end
end

# Built with -Dtui_probe, this file is the Crystal half of the harness; the spec
# requires it without the flag and asserts the same frames from a golden.
{% if flag?(:tui_probe) %}
  print TuiParity::ColorBubbletea.frames
{% end %}
