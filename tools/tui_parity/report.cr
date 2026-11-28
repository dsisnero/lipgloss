require "lipgloss"
require "bubbletea"

# Shared report framing for the TUI parity probes. Each target prints its own
# state summary, then this frame: alt-screen, cursor, mouse mode and the view on
# one quoted line, so frames that end in padding never leave trailing whitespace
# in the report or its golden (the repo hook rejects that in fixtures).
#
# The Go probes implement the same framing; keep them in step.
module TuiParity::Report
  extend self

  def cmd_state(cmd : Tea::Cmd?) : String
    cmd.nil? ? "nil" : "set"
  end

  def cursor_state(cursor : Tea::Cursor?) : String
    cursor.nil? ? "nil" : "#{cursor.x},#{cursor.y}"
  end

  def frame(io : IO, step : String, state : String, view : Tea::View, cmd : Tea::Cmd?) : Nil
    io << "== " << step << '\n'
    io << state << " cmd=" << cmd_state(cmd) << '\n'
    io << "alt_screen=" << view.alt_screen? << '\n'
    io << "cursor=" << cursor_state(view.cursor) << '\n'
    io << "mouse_mode=" << view.mouse_mode.value << '\n'
    io << "content=\"" << escape(view.content) << "\"\n"
  end

  # ESC as \e, backslashes doubled, newlines and tabs escaped.
  def escape(input : String) : String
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
end
