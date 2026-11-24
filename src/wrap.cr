require "ansi"
require "ultraviolet"

module Lipgloss
  # WrapWriter is a writer that writes to a buffer and keeps track of the
  # current pen style and link state for the purpose of wrapping with newlines.
  #
  # When it encounters a newline, it resets the style and link, writes the
  # newline, and then reapplies the style and link to the next line.
  class WrapWriter
    @io : IO
    @parser : Ansi::Parser?
    @style : Ultraviolet::Style
    @link : Ultraviolet::Link
    # Lossless SGR state. Ultraviolet's Style stores colors as RGB, but Go's
    # pen re-emits the original color kind (e.g. `31`, `38;5;196`), so the raw
    # attribute/color tokens are tracked separately for emission.
    @sgr_attrs = [] of Int32
    @sgr_fg : String? = nil
    @sgr_bg : String? = nil
    @sgr_ul : String? = nil

    # Returns a new WrapWriter.
    def initialize(@io : IO)
      @style = Ultraviolet::Style.new
      @link = Ultraviolet::Link.new
      parser = Ansi.get_parser
      @parser = parser
      handle_csi = ->(cmd : Ansi::Cmd, params : Ansi::Params) do
        if cmd == 'm'.ord
          raw = params_to_style_string(params)
          @style = Ultraviolet.read_style_from_params(raw, @style)
          apply_sgr(raw)
        end
      end
      handle_osc = ->(cmd : Int32, data : Bytes) do
        if cmd == 8
          @link = Ultraviolet.read_link_from_data(data, @link)
        end
      end
      parser.set_handler(Ansi::Handler.new(
        handle_csi: handle_csi,
        handle_osc: handle_osc
      ))
    end

    # Returns the current pen style.
    def style : Ultraviolet::Style
      @style
    end

    # Returns the current pen link.
    def link : Ultraviolet::Link
      @link
    end

    # Write writes to the buffer.
    def write(p : Bytes) : Int32
      return p.size if @parser.nil?
      parser = @parser
      p.each do |b|
        parser.advance(b) if parser
        if b == '\n'.ord
          unless sgr_zero?
            @io << Ansi::ResetStyle
          end
          unless @link.empty?
            @io << Ansi.reset_hyperlink
          end
        end

        @io.write_byte(b)

        if b == '\n'.ord
          unless @link.empty?
            @io << Ansi.set_hyperlink(@link.url, @link.params)
          end
          unless sgr_zero?
            @io << sgr_string
          end
        end
      end
      p.size
    end

    # Write writes a string to the buffer.
    def write(s : String) : Int32
      write(s.to_slice)
    end

    # Close closes the writer, resets the style and link if necessary, and releases
    # its parser. Calling it is performance critical, but forgetting it does not
    # cause safety issues or leaks.
    def close : Nil
      unless sgr_zero?
        @io << Ansi::ResetStyle
      end
      unless @link.empty?
        @io << Ansi.reset_hyperlink
      end
      if parser = @parser
        Ansi.put_parser(parser)
        @parser = nil
      end
    end

    # Applies one SGR parameter string to the lossless pen, mirroring Go's
    # ultraviolet pen: attributes are re-emitted first, then colors in the
    # original color space.
    private def apply_sgr(params : String) : Nil
      tokens = params.split(';', remove_empty: false)
      tokens = [""] of String if params.empty?

      index = 0
      while index < tokens.size
        token = tokens[index]
        # Colon-form groups ("38:2::10:20:30") only expose their leading code.
        code = if token.empty?
                 0
               else
                 token.to_i? || token.split(':').first.to_i? || 0
               end

        case code
        when 0
          @sgr_attrs.clear
          @sgr_fg = nil
          @sgr_bg = nil
          @sgr_ul = nil
        when 1..9
          @sgr_attrs << code unless @sgr_attrs.includes?(code)
        when 21, 22
          @sgr_attrs.reject! { |attr| attr == 1 || attr == 2 }
        when 23
          @sgr_attrs.reject! { |attr| attr == 3 }
        when 24
          @sgr_attrs.reject! { |attr| attr == 4 }
        when 25
          @sgr_attrs.reject! { |attr| attr == 5 || attr == 6 }
        when 27
          @sgr_attrs.reject! { |attr| attr == 7 }
        when 28
          @sgr_attrs.reject! { |attr| attr == 8 }
        when 29
          @sgr_attrs.reject! { |attr| attr == 9 }
        when 30..37, 90..97
          @sgr_fg = code.to_s
        when 39
          @sgr_fg = nil
        when 40..47, 100..107
          @sgr_bg = code.to_s
        when 49
          @sgr_bg = nil
        when 38, 48, 58
          color, consumed = read_extended_color(tokens, index)
          case code
          when 38 then @sgr_fg = color
          when 48 then @sgr_bg = color
          else         @sgr_ul = color
          end
          # `consumed` counts the tokens in this color group, including the
          # current one, so the loop's own increment supplies the last step.
          index += consumed - 1
        when 59
          @sgr_ul = nil
        else
          @sgr_attrs << code unless @sgr_attrs.includes?(code)
        end

        index += 1
      end
    end

    # Returns the color token for an extended color and how many tokens it spans.
    private def read_extended_color(tokens : Array(String), index : Int32) : {String?, Int32}
      token = tokens[index]
      code = token.to_i? || 0

      # Colon form arrives as a single token, e.g. "38:2::10:20:30".
      return {token, 1} if token.includes?(':')

      kind = tokens[index + 1]?
      case kind
      when "5"
        value = tokens[index + 2]?
        return {"#{code};5;#{value}", 3} if value
      when "2"
        if index + 4 < tokens.size
          return {"#{code};2;#{tokens[index + 2]};#{tokens[index + 3]};#{tokens[index + 4]}", 5}
        end
      end

      {nil, 1}
    end

    private def sgr_zero? : Bool
      @sgr_attrs.empty? && @sgr_fg.nil? && @sgr_bg.nil? && @sgr_ul.nil?
    end

    private def sgr_string : String
      parts = @sgr_attrs.sort.map(&.to_s)
      if fg = @sgr_fg
        parts << fg
      end
      if bg = @sgr_bg
        parts << bg
      end
      if ul = @sgr_ul
        parts << ul
      end
      return "" if parts.empty?
      "\e[#{parts.join(';')}m"
    end

    private def params_to_style_string(params : Ansi::Params) : String
      tokens = [] of String
      i = 0
      while i < params.size
        value, more, ok = params.param(i, 0)
        break unless ok

        if more
          subparams = [] of String
          subparams << value.to_s
          i += 1
          while i < params.size && more
            subvalue, more, ok = params.param(i, 0)
            break unless ok
            subparams << subvalue.to_s
            i += 1
          end
          tokens << subparams.join(":")
        else
          tokens << value.to_s
          i += 1
        end
      end
      tokens.join(";")
    end
  end

  # Wrap wraps the given string to the given width, preserving ANSI styles and links.
  def self.wrap(s : String, width : Int32, breakpoints : String = "") : String
    wrapped = Ansi.wrap(s, width, breakpoints)
    io = IO::Memory.new
    w = WrapWriter.new(io)
    w.write(wrapped)
    # Go captures the buffer before `defer w.Close()` runs, so the reset written
    # by Close is not part of the returned string.
    output = io.to_s
    w.close
    output
  end
end
