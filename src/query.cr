require "ansi"

module Lipgloss
  # OSC 11 request for the terminal background color.
  OSC_BG_QUERY = Ansi::RequestBackgroundColor

  # Go's queryBackgroundColor asks for OSC 11 and a DA1 response: terminals that
  # do not answer OSC 11 still reply to DA1, which lets the loop stop.
  BACKGROUND_QUERY = Ansi::RequestBackgroundColor + Ansi::RequestPrimaryDeviceAttributes

  # Go parity: terminal.go defaultQueryTimeout.
  DEFAULT_QUERY_TIMEOUT = 2.seconds

  # Go parity: terminal.go queryTerminalFilter. Returning false stops the loop.
  alias QueryTerminalFilter = Proc(String, Ansi::Parser, Bool)

  def self.background_color(input : IO = STDIN, output : IO = STDOUT) : Color
    if color = query_background_color(input, output)
      return color
    end

    # Fallback to renderer preference when a terminal query is unavailable.
    has_dark_background? ? Color.new(Color::Type::Named, 0) : Color.new(Color::Type::Named, 15)
  end

  # Go parity (v2.1.1): a failed query means "dark", otherwise the answer comes
  # from the background colour's CIELAB lightness.
  def self.has_dark_background(input : IO = STDIN, output : IO = STDOUT) : Bool
    bg = query_background_color(input, output)
    return true unless bg
    dark_color?(bg)
  end

  # Go parity: color.go isDarkColor (v2.1.1 measures the CIELAB lightness, not
  # the HSL lightness). go-colorful keeps L in 0..1. Crystal naming drops the
  # `is_` prefix for predicates.
  def self.dark_color?(color : Color?) : Bool
    return true unless color
    r, g, b = color.to_rgb
    lab = rgb_to_lab(r / 255.0, g / 255.0, b / 255.0)
    lab.l < 0.5
  end

  # Go parity: terminal.go queryBackgroundColor.
  #
  # Note: you will need to set the input to raw mode before calling this, which
  # is why the public entry point above is the supported surface.
  private def self.query_background_color(input : IO, output : IO) : Color?
    # On Unix, one of the given files must be a tty. Non-terminal IO (memory
    # buffers, pipes) is allowed so the loop can be exercised without a pty.
    if input.is_a?(IO::FileDescriptor) && output.is_a?(IO::FileDescriptor)
      return nil unless input.tty? && output.tty?
    end

    color = nil
    query_terminal(input, output, DEFAULT_QUERY_TIMEOUT, BACKGROUND_QUERY) do |sequence, parser|
      if Ansi.has_osc_prefix?(sequence)
        if parser.command == 11 # OSC 11
          parts = String.new(parser.data_slice).split(';', remove_empty: false)
          # Invalid replies still let the loop parse the next sequence.
          color = parse_reported_color(parts[1]) if parts.size == 2
        end
      elsif Ansi.has_csi_prefix?(sequence)
        # DA1: the terminal does not support the background color query.
        next false if parser.command == Ansi.command('?'.ord.to_u8, 0_u8, 'c'.ord.to_u8)
      end
      true
    end
    color
  end

  private def self.parse_reported_color(value : String) : Color?
    if ansi_color = Ansi.x_parse_color(value)
      Color.rgb(ansi_color.r.to_i32, ansi_color.g.to_i32, ansi_color.b.to_i32)
    end
  end

  # Go parity: terminal.go queryTerminal. Reads input in chunks, decodes one
  # sequence at a time and hands each completed sequence to the filter, which
  # returns false to stop reading.
  #
  # Go arms a cancel reader with a single deadline; Crystal has no cancelable
  # reader, so the remaining budget is applied as the per-read timeout before
  # every read to keep the same total deadline.
  #
  # Go decodes each chunk with the carried parser state, so an OSC string whose
  # terminator lands in a later chunk (no ESC ] at the chunk start) never returns
  # to the normal state. This loop keeps the unconsumed tail and re-decodes it
  # from the sequence start instead, which yields Go's documented behaviour
  # (a filter call per complete sequence) for split responses too.
  MAX_PENDING_BYTES = 4096

  private def self.query_terminal(
    input : IO,
    output : IO,
    timeout : Time::Span,
    query : String,
    &filter : QueryTerminalFilter
  ) : Nil
    previous_timeout = input.responds_to?(:read_timeout) ? input.read_timeout : nil

    output << query
    output.flush

    deadline = Time.instant + timeout
    pending = Bytes.new(0)
    buffer = Bytes.new(256)
    stopped = false

    until stopped
      remaining = deadline - Time.instant
      break if remaining <= Time::Span.zero

      if input.responds_to?(:read_timeout=)
        input.read_timeout = remaining
      end

      count = begin
        input.read(buffer)
      rescue IO::TimeoutError
        nil
      end
      break if count.nil? || count.zero?

      bytes = pending + buffer[0, count]
      pending = Bytes.new(0)
      offset = 0

      while offset < bytes.size
        parser = Ansi::Parser.new
        sequence, _width, read, new_state = Ansi.decode_sequence(bytes[offset..], Ansi::NormalState, parser)

        if new_state == Ansi::NormalState
          stopped = true unless filter.call(String.new(sequence), parser)
          break if stopped
          break if read <= 0
          offset += read
        else
          # Incomplete sequence: keep it and wait for the rest of the response.
          pending = bytes[offset..]
          break
        end
      end

      break if pending.size > MAX_PENDING_BYTES
    end
  ensure
    if input.responds_to?(:read_timeout=)
      input.read_timeout = previous_timeout
    end
  end
end
