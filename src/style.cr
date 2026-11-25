# Lipgloss Style - A complete port of Lipgloss styling
# This is the core styling primitive for Lipgloss

require "./color_profile"
require "./view"
require "uniwidth"
require "ansi"
require "./initialize_with"

module Lipgloss
  # Go parity: compat/color.go's `HasDarkBackground`. Go sets it in the compat
  # package's `init`, querying OSC 11 unless NO_COLOR is set. Crystal has a
  # single require graph, so an init-time query would run for every consumer of
  # the library (including `crystal spec`); the query is deferred to first use
  # and memoized instead. The value, the NO_COLOR short-circuit and the
  # "query failed means dark" rule are Go's.
  @@has_dark_background : Bool? = nil

  def self.has_dark_background? : Bool
    # Explicit nil check: `false` is a real value here, not "unset".
    value = @@has_dark_background
    return value unless value.nil?

    detected = detect_dark_background
    @@has_dark_background = detected
    detected
  end

  def self.has_dark_background=(value : Bool) : Bool
    @@has_dark_background = value
  end

  # NO_COLOR disables colour behaviour, so the background is treated as light
  # and no query is attempted (Go v2.1.1, lipgloss#692).
  private def self.detect_dark_background : Bool
    no_color = ENV["NO_COLOR"]?
    return false if no_color && !no_color.empty?
    has_dark_background(STDIN, STDOUT)
  end

  # Go parity: style.go abs.
  def self.abs(value : Int32) : Int32
    value < 0 ? -value : value
  end

  # Go's math.Round rounds halves away from zero; Crystal's Float#round rounds
  # halves to even (0.5 -> 0), which shifts centred joins and placements.
  def self.round_half_up(value : Float64) : Int32
    (value + (value < 0 ? -0.5 : 0.5)).floor.to_i
  end

  # Go parity: style.go joinString (space-separated join).
  def self.join_string(*strs : String) : String
    strs.join(' ')
  end

  # Go parity: get.go getLines: splits on newlines and reports the widest line.
  def self.get_lines(str : String) : {Array(String), Int32}
    # Go parity: get.go#getLines expands tabs before splitting, so widths and
    # the emitted lines agree with Go when a style keeps tabs (tab_width -1).
    str = str.gsub("\t", "    ").gsub("\r\n", "\n")
    lines = str.split('\n')
    widest = 0
    lines.each do |line|
      width = Text.width(line)
      widest = width if width > widest
    end
    {lines, widest}
  end

  # Go parity: style.go pad/padLeft/padRight. `padding` is the run of padding
  # characters for one side, already styled by the caller (Go passes an
  # *ansi.Style; Crystal wraps the run with SGR sequences before calling).
  def self.pad(str : String, n : Int32, padding : String) : String
    return str if n == 0

    lines = str.split('\n')
    padded = lines.map { |line| n > 0 ? "#{line}#{padding}" : "#{padding}#{line}" }
    padded.join('\n')
  end

  def self.pad_left(str : String, n : Int32, padding : String) : String
    pad(str, -n, padding)
  end

  def self.pad_right(str : String, n : Int32, padding : String) : String
    pad(str, n, padding)
  end

  # Tab width default
  TAB_WIDTH_DEFAULT = 4

  # NoTabConversion can be passed to TabWidth to disable tab replacement
  NO_TAB_CONVERSION = -1

  # Position for alignment
  enum Position
    Left   = 0
    Center = 1
    Right  = 2
    Top    = 3
    Bottom = 4
  end

  # Edges represents the four sides of a box (top, right, bottom, left)
  struct Edges
    property top : Int32 = 0
    property right : Int32 = 0
    property bottom : Int32 = 0
    property left : Int32 = 0

    def initialize(@top = 0, @right = 0, @bottom = 0, @left = 0)
    end

    def self.all(val : Int32)
      new(val, val, val, val)
    end

    def self.symmetric(vertical : Int32, horizontal : Int32)
      new(vertical, horizontal, vertical, horizontal)
    end

    def horizontal
      @left + @right
    end

    def vertical
      @top + @bottom
    end
  end

  # Border contains a series of values which comprise the various parts of a border
  struct Border
    property top : String = ""
    property bottom : String = ""
    property left : String = ""
    property right : String = ""
    property top_left : String = ""
    property top_right : String = ""
    property bottom_left : String = ""
    property bottom_right : String = ""
    property middle_left : String = ""
    property middle_right : String = ""
    property middle : String = ""
    property middle_top : String = ""
    property middle_bottom : String = ""

    def initialize(@top = "", @bottom = "", @left = "", @right = "",
                   @top_left = "", @top_right = "", @bottom_left = "", @bottom_right = "",
                   @middle_left = "", @middle_right = "", @middle = "",
                   @middle_top = "", @middle_bottom = "")
    end

    def self.normal
      new("─", "─", "│", "│", "┌", "┐", "└", "┘", "├", "┤", "┼", "┬", "┴")
    end

    def self.rounded
      new("─", "─", "│", "│", "╭", "╮", "╰", "╯", "├", "┤", "┼", "┬", "┴")
    end

    def self.thick
      new("━", "━", "┃", "┃", "┏", "┓", "┗", "┛", "┣", "┫", "╋", "┳", "┻")
    end

    def self.double
      new("═", "═", "║", "║", "╔", "╗", "╚", "╝", "╠", "╣", "╬", "╦", "╩")
    end

    def self.hidden
      new(" ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ", " ")
    end

    def self.block
      new("█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█", "█")
    end

    def self.outer_half_block
      new("▀", "▄", "▌", "▐", "▛", "▜", "▙", "▟", "", "", "", "", "")
    end

    def self.inner_half_block
      new("▄", "▀", "▐", "▌", "▗", "▖", "▝", "▘", "", "", "", "", "")
    end

    def self.ascii
      new("-", "-", "|", "|", "+", "+", "+", "+", "+", "+", "+", "+", "+")
    end

    def self.markdown
      new("-", "-", "|", "|", "|", "|", "|", "|", "|", "|", "|", "|", "|")
    end

    private def max_rune_width(str : String) : Int32
      return 0 if str.empty?
      max_width = 0
      str.each_grapheme do |grapheme|
        w = UnicodeCharWidth.width(grapheme.to_s)
        max_width = w if w > max_width
      end
      max_width
    end

    private def get_border_edge_width(*border_pieces : String) : Int32
      max_width = 0
      border_pieces.each do |piece|
        w = max_rune_width(piece)
        max_width = w if w > max_width
      end
      max_width
    end

    def top_size : Int32
      get_border_edge_width(@top_left, @top, @top_right)
    end

    # Go parity wrapper for Border.GetTopSize.
    # ameba:disable Naming/AccessorMethodName
    def get_top_size : Int32
      top_size
    end

    def bottom_size : Int32
      get_border_edge_width(@bottom_left, @bottom, @bottom_right)
    end

    # Go parity wrapper for Border.GetBottomSize.
    # ameba:disable Naming/AccessorMethodName
    def get_bottom_size : Int32
      bottom_size
    end

    def left_size : Int32
      get_border_edge_width(@top_left, @left, @bottom_left)
    end

    # Go parity wrapper for Border.GetLeftSize.
    # ameba:disable Naming/AccessorMethodName
    def get_left_size : Int32
      left_size
    end

    def right_size : Int32
      get_border_edge_width(@top_right, @right, @bottom_right)
    end

    # Go parity wrapper for Border.GetRightSize.
    # ameba:disable Naming/AccessorMethodName
    def get_right_size : Int32
      right_size
    end
  end

  # Per-edge gradients used by border foreground blending. Mirrors Go's
  # borderBlend: gradients are sliced from one rotated gradient in draw order.
  private struct BorderBlend
    getter top_gradient : Array(Color)
    getter right_gradient : Array(Color)
    getter bottom_gradient : Array(Color)
    getter left_gradient : Array(Color)

    def initialize(@top_gradient, @right_gradient, @bottom_gradient, @left_gradient)
    end
  end

  # Color represents terminal colors (ANSI, 256-color, or TrueColor)
  struct Color
    enum Type
      Named
      Indexed
      RGB
    end

    getter type : Type
    getter value : Int32 | Tuple(Int32, Int32, Int32)

    # Named colors (ANSI 16)
    BLACK   = new(Type::Named, 0)
    RED     = new(Type::Named, 1)
    GREEN   = new(Type::Named, 2)
    YELLOW  = new(Type::Named, 3)
    BLUE    = new(Type::Named, 4)
    MAGENTA = new(Type::Named, 5)
    CYAN    = new(Type::Named, 6)
    WHITE   = new(Type::Named, 7)

    # Bright named colors
    BRIGHT_BLACK   = new(Type::Named, 8)
    BRIGHT_RED     = new(Type::Named, 9)
    BRIGHT_GREEN   = new(Type::Named, 10)
    BRIGHT_YELLOW  = new(Type::Named, 11)
    BRIGHT_BLUE    = new(Type::Named, 12)
    BRIGHT_MAGENTA = new(Type::Named, 13)
    BRIGHT_CYAN    = new(Type::Named, 14)
    BRIGHT_WHITE   = new(Type::Named, 15)

    def initialize(@type : Type, @value : Int32 | Tuple(Int32, Int32, Int32))
    end

    # Create from hex string like "#FF5500", "FF5500", "#F50", or "F50"
    def self.from_hex(hex : String) : Color
      hex = hex.lstrip('#')

      # Handle short hex format (#RGB -> #RRGGBB)
      if hex.size == 3
        r = hex[0].to_s * 2
        g = hex[1].to_s * 2
        b = hex[2].to_s * 2
        hex = r + g + b
      end

      return BLACK if hex.size < 6

      begin
        r = hex[0, 2].to_i(16)
        g = hex[2, 2].to_i(16)
        b = hex[4, 2].to_i(16)
        rgb(r, g, b)
      rescue ArgumentError
        BLACK
      end
    end

    # Compatibility alias used by some example ports.
    def self.hex(hex : String) : Color
      from_hex(hex)
    end

    # Create an indexed color (0-255)
    def self.indexed(index : Int32) : Color
      new(Type::Indexed, index.clamp(0, 255))
    end

    # Create an RGB color
    def self.rgb(r : Int32, g : Int32, b : Int32) : Color
      new(Type::RGB, {r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255)})
    end

    # Get foreground escape codes
    def foreground_codes : Array(Int32)
      case @type
      when Type::Named
        val = @value.as(Int32)
        if val < 8
          [30 + val]
        else
          [90 + (val - 8)]
        end
      when Type::Indexed
        [38, 5, @value.as(Int32)]
      when Type::RGB
        r, g, b = @value.as(Tuple(Int32, Int32, Int32))
        [38, 2, r, g, b]
      else
        [] of Int32
      end
    end

    # Get background escape codes
    def background_codes : Array(Int32)
      case @type
      when Type::Named
        val = @value.as(Int32)
        if val < 8
          [40 + val]
        else
          [100 + (val - 8)]
        end
      when Type::Indexed
        [48, 5, @value.as(Int32)]
      when Type::RGB
        r, g, b = @value.as(Tuple(Int32, Int32, Int32))
        [48, 2, r, g, b]
      else
        [] of Int32
      end
    end

    # Get underline color escape codes (58 = underline color, same format as foreground/background)
    def underline_color_codes : Array(Int32)
      case @type
      when Type::Named
        val = @value.as(Int32)
        if val < 8
          [58, 5, val]
        else
          [58, 5, val]
        end
      when Type::Indexed
        [58, 5, @value.as(Int32)]
      when Type::RGB
        r, g, b = @value.as(Tuple(Int32, Int32, Int32))
        [58, 2, r, g, b]
      else
        [] of Int32
      end
    end

    # For equality comparison
    def ==(other : Color) : Bool
      @type == other.type && @value == other.value
    end

    # Go parity: x/ansi's `ansiHex` table (color.go), which is what a
    # `color.Color` reports through RGBA(). It is the VGA/system palette, not
    # the xterm one, so `Color("1")` resolves to #800000 — the border blend
    # interpolates through these values.
    ANSI_HEX_PALETTE = [
      {0, 0, 0},       # 0 black
      {128, 0, 0},     # 1 red
      {0, 128, 0},     # 2 green
      {128, 128, 0},   # 3 yellow
      {0, 0, 128},     # 4 blue
      {128, 0, 128},   # 5 magenta
      {0, 128, 128},   # 6 cyan
      {192, 192, 192}, # 7 white
      {128, 128, 128}, # 8 bright black
      {255, 0, 0},     # 9 bright red
      {0, 255, 0},     # 10 bright green
      {255, 255, 0},   # 11 bright yellow
      {0, 0, 255},     # 12 bright blue
      {255, 0, 255},   # 13 bright magenta
      {0, 255, 255},   # 14 bright cyan
      {255, 255, 255}, # 15 bright white
    ]

    # Go parity: color.go RGBA (16-bit channels, image/color convention).
    # v2.1.1 delegates to color.RGBA, which duplicates the 8-bit channel
    # (`r | r<<8`, i.e. r*0x101) rather than shifting it left by 8.
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      r, g, b = to_rgb
      {r.to_u32 * 0x101_u32, g.to_u32 * 0x101_u32, b.to_u32 * 0x101_u32, 0xFFFF_u32}
    end

    def to_rgb : Tuple(Int32, Int32, Int32)
      case @type
      when Type::RGB
        @value.as(Tuple(Int32, Int32, Int32))
      when Type::Named
        ANSI_HEX_PALETTE[@value.as(Int32).clamp(0, 15)]
      when Type::Indexed
        Color.ansi256_index_to_rgb(@value.as(Int32))
      else
        {0, 0, 0}
      end
    end

    def self.ansi256_index_to_rgb(index : Int32) : Tuple(Int32, Int32, Int32)
      idx = index.clamp(0, 255)

      if idx < 16
        return ANSI_HEX_PALETTE[idx]
      end

      # 6x6x6 color cube: 16-231
      if idx <= 231
        i = idx - 16
        r = i // 36
        g = (i % 36) // 6
        b = i % 6
        steps = [0, 95, 135, 175, 215, 255]
        return {steps[r], steps[g], steps[b]}
      end

      # Grayscale ramp: 232-255
      gray = 8 + (idx - 232) * 10
      {gray, gray, gray}
    end
  end

  # Text utilities for measuring and manipulating styled text
  module Text
    # Strip ANSI escape codes from text.
    #
    # Handles common CSI/OSC sequences and Bubblezone markers (CSI ... z).
    def self.strip_ansi(text : String) : String
      bytes = text.to_slice
      String.build do |io|
        i = 0
        while i < bytes.size
          if bytes[i] == 0x1b_u8
            i = consume_escape_sequence(bytes, i)
            next
          end
          io.write_byte(bytes[i])
          i += 1
        end
      end
    end

    # Calculate the display width of text (ignoring ANSI codes).
    #
    # Go measures with x/ansi, which widths grapheme clusters rather than code
    # points: a ZWJ sequence (👨‍👩‍👧‍👦, 👩‍💻) is one 2-cell cluster, VS16 makes the
    # preceding base an emoji presentation (☺️ = 2), a flag is one cluster
    # (🇺🇸 = 2) and emoji modifiers/keycaps add nothing (👍🏽 = 2, 1️⃣ = 2).
    # Escape sequences also end a cluster, because ansi.StringWidth parses them
    # as it meets them.
    def self.width(text : String) : Int32
      bytes = text.to_slice
      return 0 if bytes.empty?

      max_width = 0
      cur_width = 0
      i = 0

      while i < bytes.size
        b = bytes[i]

        if b == 0x1b_u8
          i = consume_escape_sequence(bytes, i)
          next
        end

        if b == '\n'.ord.to_u8
          max_width = cur_width if cur_width > max_width
          cur_width = 0
          i += 1
          next
        end

        if b == '\r'.ord.to_u8
          cur_width = 0
          i += 1
          next
        end

        end_i, cluster_width, _base_width, _keycap = cluster_at(bytes, i)
        cur_width += cluster_width
        i = end_i
      end

      max_width = cur_width if cur_width > max_width
      max_width
    end

    # Go parity: ansi.StringWidth. Same cluster widths as `width`, but it sums
    # across newlines instead of reporting the widest line, which is what
    # ansi.Truncate measures with (lipgloss.Width is `width`).
    def self.sum_width(text : String) : Int32
      bytes = text.to_slice
      total = 0
      i = 0

      while i < bytes.size
        b = bytes[i]
        if b == 0x1b_u8
          i = consume_escape_sequence(bytes, i)
          next
        end

        end_i, cluster_width = cluster_at(bytes, i)
        total += cluster_width
        i = end_i
      end

      total
    end

    # Byte range and display width of the grapheme cluster starting at `i`.
    #
    # The cluster is the base rune plus everything that attaches to it: emoji
    # presentation selectors (which force 2 cells), combining marks, emoji
    # modifiers, keycaps, tag sequences, a regional-indicator pair (one flag),
    # and the members of a ZWJ sequence (which keep the base width). An escape
    # sequence or newline always ends the cluster.
    private def self.cluster_at(bytes : Bytes, i : Int32) : {Int32, Int32, Int32, Bool}
      cp, len = decode_utf8(bytes, i)
      j = i + len
      base_width = cell_width_codepoint(cp)
      cluster_width = base_width
      regional = regional_indicator?(cp)
      paired = false
      keycap = false

      while j < bytes.size
        b = bytes[j]
        break if b == 0x1b_u8 || b == '\n'.ord.to_u8 || b == '\r'.ord.to_u8

        next_cp, next_len = decode_utf8(bytes, j)

        if next_cp == 0x200D # zero-width joiner joins the next base rune
          j += next_len
          break if j >= bytes.size || bytes[j] == 0x1b_u8
          _joined_cp, joined_len = decode_utf8(bytes, j)
          j += joined_len
          next
        end

        if next_cp == 0xFE0F # emoji presentation selector
          cluster_width = 2 if cluster_width < 2
          j += next_len
          next
        end

        if next_cp == 0x20E3 # combining enclosing keycap
          keycap = true
          j += next_len
          next
        end

        if extending_codepoint?(next_cp)
          j += next_len
          next
        end

        if regional && !paired && regional_indicator?(next_cp)
          paired = true
          j += next_len
          next
        end

        break
      end

      {j, cluster_width, base_width, keycap}
    end

    # Calculate text height based on newline count.
    def self.height(text : String) : Int32
      bytes = text.to_slice
      return 0 if bytes.empty?

      visible = false
      lines = 1
      i = 0
      while i < bytes.size
        b = bytes[i]
        if b == 0x1b_u8
          i = consume_escape_sequence(bytes, i)
          next
        end
        visible = true
        lines += 1 if b == '\n'.ord.to_u8
        i += 1
      end

      visible ? lines : 0
    end

    # Get width of a single character (handles wide chars)
    def self.char_width(c : Char) : Int32
      UnicodeCharWidth.width(c)
    end

    # Truncate text to width, respecting ANSI codes and grapheme clusters.
    #
    # Go parity with ansi.Truncate: measured with ansi.StringWidth (summed
    # across newlines), a string that already fits comes back untouched,
    # otherwise whole clusters are kept up to `width` cells, the tail is written
    # at the cut point, and every escape sequence is passed through - including
    # the ones after the cut, so a trailing reset survives.
    def self.truncate(text : String, width : Int32, tail : String = "") : String
      return text if sum_width(text) <= width

      length = width - sum_width(tail)
      return "" if length < 0

      cur_width = 0
      ignoring = false

      String.build do |io|
        bytes = text.to_slice
        i = 0
        while i < bytes.size
          b = bytes[i]

          if b == 0x1b_u8
            j = consume_escape_sequence(bytes, i)
            io.write(bytes[i, j - i])
            i = j
            next
          end

          end_i, cluster_width, base_width, keycap = cluster_at(bytes, i)
          # x/ansi's truncate counts a keycap sequence (base + VS16 + U+20E3) as
          # one cell even though StringWidth reports two, so mirror that here to
          # keep the cut points identical to Go's.
          measured = keycap ? base_width : cluster_width
          if !ignoring && cur_width + measured > length
            ignoring = true
            io << tail
          end

          if ignoring
            i = end_i
            next
          end

          io.write(bytes[i, end_i - i])
          cur_width += measured
          i = end_i
        end
      end
    end

    private def self.consume_escape_sequence(bytes : Bytes, i : Int32) : Int32
      return i + 1 if i + 1 >= bytes.size

      second = bytes[i + 1]

      # CSI: ESC [ ... final-byte(@-~)
      if second == '['.ord.to_u8
        j = i + 2
        while j < bytes.size
          final = bytes[j]
          j += 1
          break if final >= 0x40_u8 && final <= 0x7E_u8
        end
        return j
      end

      # OSC: ESC ] ... BEL or ST(ESC \)
      if second == ']'.ord.to_u8
        j = i + 2
        while j < bytes.size
          b = bytes[j]
          j += 1
          break if b == 0x07_u8
          if b == 0x1b_u8 && j < bytes.size && bytes[j] == '\\'.ord.to_u8
            j += 1
            break
          end
        end
        return j
      end

      # Other single-char escape sequence. A bare ESC followed by another ESC
      # consumes only itself, so the following escape still parses (Go's parser
      # behaves the same way when ESC appears as content).
      return i + 1 if second == 0x1b_u8

      i + 2
    end

    private def self.decode_utf8(bytes : Bytes, idx : Int32) : {Int32, Int32}
      b0 = bytes[idx]
      return {b0.to_i32, 1} if b0 < 0x80_u8

      len =
        if (b0 & 0xE0_u8) == 0xC0_u8
          2
        elsif (b0 & 0xF0_u8) == 0xE0_u8
          3
        elsif (b0 & 0xF8_u8) == 0xF0_u8
          4
        else
          1
        end
      len = 1 if idx + len > bytes.size

      cp =
        case len
        when 2
          ((b0 & 0x1F_u8).to_i32 << 6) | (bytes[idx + 1] & 0x3F_u8).to_i32
        when 3
          ((b0 & 0x0F_u8).to_i32 << 12) |
            ((bytes[idx + 1] & 0x3F_u8).to_i32 << 6) |
            (bytes[idx + 2] & 0x3F_u8).to_i32
        when 4
          ((b0 & 0x07_u8).to_i32 << 18) |
            ((bytes[idx + 1] & 0x3F_u8).to_i32 << 12) |
            ((bytes[idx + 2] & 0x3F_u8).to_i32 << 6) |
            (bytes[idx + 3] & 0x3F_u8).to_i32
        else
          b0.to_i32
        end

      {cp, len}
    end

    private def self.cell_width_codepoint(cp : Int32) : Int32
      return 0 if cp == 0xFE0E || cp == 0xFE0F
      return 0 if (0x1F3FB..0x1F3FF).includes?(cp)
      return 0 if combining_mark_codepoint?(cp)

      w = UnicodeCharWidth.width(cp)
      if w == 1 && (0x1F000..0x1FFFF).includes?(cp)
        2
      else
        w
      end
    end

    private def self.combining_mark_codepoint?(cp : Int32) : Bool
      return true if (0x0300..0x036F).includes?(cp)
      return true if (0x1AB0..0x1AFF).includes?(cp)
      return true if (0x1DC0..0x1DFF).includes?(cp)
      return true if (0x20D0..0x20FF).includes?(cp)
      return true if (0xFE20..0xFE2F).includes?(cp)
      return true if (0x0610..0x061A).includes?(cp)
      return true if (0x064B..0x065F).includes?(cp)
      return true if cp == 0x0670
      return true if (0x06D6..0x06ED).includes?(cp)

      return true if cp == 0x0E31
      return true if (0x0E34..0x0E3A).includes?(cp)
      return true if (0x0E47..0x0E4E).includes?(cp)
      false
    end

    # Extending marks that join the preceding grapheme cluster and add no
    # width of their own: combining marks, the text presentation selector,
    # emoji modifiers (skin tones), the enclosing keycap and emoji tag
    # sequences. ZWJ and VS16 are handled before this check because they
    # change the cluster rather than just extending it.
    private def self.extending_codepoint?(cp : Int32) : Bool
      return true if cp == 0xFE0E
      return true if (0x1F3FB..0x1F3FF).includes?(cp)
      return true if cp == 0x20E3
      return true if (0xE0020..0xE007F).includes?(cp)
      combining_mark_codepoint?(cp)
    end

    # Regional indicators (U+1F1E6..U+1F1FF) pair up into flag clusters.
    private def self.regional_indicator?(cp : Int32) : Bool
      (0x1F1E6..0x1F1FF).includes?(cp)
    end
  end

  # AdaptiveColor provides different colors for light and dark backgrounds
  struct AdaptiveColor
    getter light : Color
    getter dark : Color

    def initialize(@light : Color, @dark : Color)
    end

    def resolve : Color
      Lipgloss.has_dark_background? ? @dark : @light
    end

    # Go parity: compat/color.go AdaptiveColor.RGBA.
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      resolve.rgba
    end
  end

  # CompleteColor provides ANSI16, ANSI256, and TrueColor options
  struct CompleteColor
    getter ansi : Color?
    getter ansi256 : Color?
    getter true_color : Color?

    def initialize(@ansi : Color? = nil, @ansi256 : Color? = nil, @true_color : Color? = nil)
    end

    # Select best color for current terminal
    def resolve : Color?
      # For now, prefer true color > ansi256 > ansi
      @true_color || @ansi256 || @ansi
    end

    # Go parity: compat/color.go CompleteColor.RGBA. The variant is chosen by
    # the compat profile (the detected terminal profile), and profiles outside
    # TrueColor/ANSI256/ANSI fall back to NoColor's opaque black.
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      chosen = case Compat.profile
               when ColorProfile::TrueColor then @true_color
               when ColorProfile::ANSI256   then @ansi256
               when ColorProfile::ANSI      then @ansi
               else                              nil
               end
      chosen ? chosen.rgba : {0_u32, 0_u32, 0_u32, 0xFFFF_u32}
    end
  end

  # CompleteAdaptiveColor provides CompleteColor options for light/dark backgrounds.
  struct CompleteAdaptiveColor
    getter light : CompleteColor
    getter dark : CompleteColor

    def initialize(@light : CompleteColor, @dark : CompleteColor)
    end

    def resolve : CompleteColor
      Lipgloss.has_dark_background? ? @dark : @light
    end

    # Go parity: compat/color.go CompleteAdaptiveColor.RGBA.
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      resolve.rgba
    end
  end

  # NoColor represents the explicit absence of color styling.
  struct NoColor
    # Go parity: color.go NoColor.RGBA (fully transparent black).
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      {0_u32, 0_u32, 0_u32, 0_u32}
    end
  end

  # Underline style type (alias to Ansi::Style::Underline)
  alias UnderlineStyle = Ansi::Style::Underline

  # Style is the core styling primitive - a complete Lipgloss port
  struct Style
    include Raven::Mixin::InitializeWith

    # Create a copy with modified attributes
    def with_attrs(**attributes) : Style
      dup = self.dup
      dup.initialize_with(attributes)
      dup
    end

    WRAP_CACHE_MAX = 256

    @@wrap_cache = Hash(Tuple(String, Int32), String).new
    @@wrap_cache_order = Deque(Tuple(String, Int32)).new
    @@wrap_cache_lock = Mutex.new

    # Bitflags for which properties are set
    @[Flags]
    enum Props : UInt64
      Bold
      Italic
      Underline
      Strikethrough
      Reverse
      Blink
      Faint
      UnderlineSpaces
      StrikethroughSpaces
      ColorWhitespace
      Foreground
      Background
      Width
      Height
      AlignHorizontal
      AlignVertical
      PaddingTop
      PaddingRight
      PaddingBottom
      PaddingLeft
      MarginTop
      MarginRight
      MarginBottom
      MarginLeft
      MarginBackground
      BorderStyle
      BorderTop
      BorderRight
      BorderBottom
      BorderLeft
      BorderTopForeground
      BorderRightForeground
      BorderBottomForeground
      BorderLeftForeground
      BorderForegroundBlend
      BorderForegroundBlendOffset
      BorderTopBackground
      BorderRightBackground
      BorderBottomBackground
      BorderLeftBackground
      Inline
      MaxWidth
      MaxHeight
      TabWidth
      Transform
      PaddingChar
      MarginChar
      Hyperlink
      UnderlineStyle
      UnderlineColor
    end

    @props : Props = Props::None

    # String value for SetString
    @value : String = ""

    # Boolean attributes stored as a bitfield for efficiency
    @attrs : UInt64 = 0

    # Color properties
    @fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil

    private COLORS = %w[black red green yellow blue magenta cyan bright_gray dark_gray bright_red bright_green bright_yellow bright_blue bright_magenta bright_cyan white]

    {% for name in COLORS %}
      def {{ name.id }}
         @fg_color = Color::{{ name.upcase.id }}
         self
      end

      def on_{{ name.id }}
        @bg_color = Color::{{ name.upcase.id }}
        self
      end

    {% end %}

    # Dimensions
    @width : Int32 = 0
    @height : Int32 = 0
    @max_width : Int32 = 0
    @max_height : Int32 = 0

    # Alignment
    @align_horizontal : Position = Position::Left
    @align_vertical : Position = Position::Top

    # Padding
    @padding_top : Int32 = 0
    @padding_right : Int32 = 0
    @padding_bottom : Int32 = 0
    @padding_left : Int32 = 0

    # Margin
    @margin_top : Int32 = 0
    @margin_right : Int32 = 0
    @margin_bottom : Int32 = 0
    @margin_left : Int32 = 0
    @margin_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil

    # Border
    @border_style : Border = Border.new
    @border_top_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_right_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_bottom_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_left_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_blend_fg_color : Array(Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor)? = nil
    @border_foreground_blend_offset : Int32 = 0
    @border_top_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_right_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_bottom_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil
    @border_left_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil

    # Other
    @tab_width : Int32 = TAB_WIDTH_DEFAULT
    @transform : Proc(String, String)? = nil
    @padding_char : Char = ' '
    @margin_char : Char = ' '
    @hyperlink_url : String? = nil
    @hyperlink_params : String = ""
    @underline_style : UnderlineStyle = UnderlineStyle::None
    @underline_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil = nil

    # StyleRenderer for lipgloss-like color/profile behavior
    @style_renderer : StyleRenderer = StyleRenderer.default

    def initialize
    end

    # Create a new style (factory method like Lipgloss)
    def self.new_style : Style
      new
    end

    def renderer(r : StyleRenderer) : Style
      # Set global state
      Lipgloss.has_dark_background = r.has_dark_background?
      # Return copy with updated renderer
      with_attrs(style_renderer: r)
    end

    # ========== SETTERS (Fluent API) ==========

    # Text formatting
    def bold(v : Bool = true) : Style
      set_bool(Props::Bold, v)
    end

    def italic(v : Bool = true) : Style
      set_bool(Props::Italic, v)
    end

    def underline(v : Bool = true) : Style
      if v
        underline_style(UnderlineSingle)
      else
        underline_style(UnderlineNone)
      end
    end

    def strikethrough(v : Bool = true) : Style
      set_bool(Props::Strikethrough, v)
    end

    def reverse(v : Bool = true) : Style
      set_bool(Props::Reverse, v)
    end

    def blink(v : Bool = true) : Style
      set_bool(Props::Blink, v)
    end

    def faint(v : Bool = true) : Style
      set_bool(Props::Faint, v)
    end

    def underline_spaces(v : Bool = true) : Style
      set_bool(Props::UnderlineSpaces, v)
    end

    def strikethrough_spaces(v : Bool = true) : Style
      set_bool(Props::StrikethroughSpaces, v)
    end

    def color_whitespace(v : Bool = true) : Style
      set_bool(Props::ColorWhitespace, v)
    end

    # Colors
    def foreground(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      # Create a copy with modified foreground color
      result = Style.new
      result.copy_from(
        @props | Props::Foreground, @value, @attrs,
        c, @bg_color, # Modified fg_color
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        @border_style,
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )
      result
    end

    def foreground(spec : String) : Style
      foreground(Lipgloss.color(spec))
    end

    # Compatibility helpers for older example code.
    def fg_indexed(idx : Int32) : Style
      foreground(Color.indexed(idx))
    end

    def fg_hex(hex : String) : Style
      foreground(hex)
    end

    def background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      # Create a copy with modified background color
      result = Style.new
      result.copy_from(
        @props | Props::Background, @value, @attrs,
        @fg_color, c, # Modified bg_color
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        @border_style,
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )
      result
    end

    def background(spec : String) : Style
      background(Lipgloss.color(spec))
    end

    # Compatibility helpers for older example code.
    def bg_indexed(idx : Int32) : Style
      background(Color.indexed(idx))
    end

    def bg_hex(hex : String) : Style
      background(hex)
    end

    # Dimensions
    def width(w : Int32) : Style
      with_attrs(width: Math.max(0, w), props: @props | Props::Width)
    end

    def width=(w : Int32) : Int32
      @width = Math.max(0, w)
      @props |= Props::Width
      @width
    end

    # ameba:disable Naming/AccessorMethodName
    def set_width(w : Int32) : Style
      self.width = w
      self
    end

    def height(h : Int32) : Style
      with_attrs(height: Math.max(0, h), props: @props | Props::Height)
    end

    def height=(h : Int32) : Int32
      @height = Math.max(0, h)
      @props |= Props::Height
      @height
    end

    # ameba:disable Naming/AccessorMethodName
    def set_height(h : Int32) : Style
      self.height = h
      self
    end

    def max_width(w : Int32) : Style
      with_attrs(max_width: Math.max(0, w), props: @props | Props::MaxWidth)
    end

    def max_height(h : Int32) : Style
      with_attrs(max_height: Math.max(0, h), props: @props | Props::MaxHeight)
    end

    # Alignment - single argument sets horizontal
    def align(p : Position) : Style
      with_attrs(align_horizontal: p, props: @props | Props::AlignHorizontal)
    end

    # Alignment - two arguments set horizontal and vertical
    def align(h : Position, v : Position) : Style
      with_attrs(
        align_horizontal: h,
        align_vertical: v,
        props: @props | Props::AlignHorizontal | Props::AlignVertical
      )
    end

    def align_horizontal(p : Position) : Style
      with_attrs(align_horizontal: p, props: @props | Props::AlignHorizontal)
    end

    def align_vertical(p : Position) : Style
      with_attrs(align_vertical: p, props: @props | Props::AlignVertical)
    end

    # Padding - CSS shorthand style (Go parity: Padding(i ...int)).
    def padding(*values : Int32) : Style
      top, right, bottom, left, ok = which_sides_int(values.to_a)
      return self unless ok

      with_attrs(
        padding_top: Math.max(0, top),
        padding_right: Math.max(0, right),
        padding_bottom: Math.max(0, bottom),
        padding_left: Math.max(0, left),
        props: @props | Props::PaddingTop | Props::PaddingRight | Props::PaddingBottom | Props::PaddingLeft
      )
    end

    def padding_top(i : Int32) : Style
      with_attrs(padding_top: Math.max(0, i), props: @props | Props::PaddingTop)
    end

    def padding_right(i : Int32) : Style
      with_attrs(padding_right: Math.max(0, i), props: @props | Props::PaddingRight)
    end

    def padding_bottom(i : Int32) : Style
      with_attrs(padding_bottom: Math.max(0, i), props: @props | Props::PaddingBottom)
    end

    def padding_left(i : Int32) : Style
      with_attrs(padding_left: Math.max(0, i), props: @props | Props::PaddingLeft)
    end

    # Margin - CSS shorthand style (Go parity: Margin(i ...int)).
    def margin(*values : Int32) : Style
      top, right, bottom, left, ok = which_sides_int(values.to_a)
      return self unless ok

      with_attrs(
        margin_top: Math.max(0, top),
        margin_right: Math.max(0, right),
        margin_bottom: Math.max(0, bottom),
        margin_left: Math.max(0, left),
        props: @props | Props::MarginTop | Props::MarginRight | Props::MarginBottom | Props::MarginLeft
      )
    end

    def margin_top(i : Int32) : Style
      with_attrs(margin_top: Math.max(0, i), props: @props | Props::MarginTop)
    end

    def margin_right(i : Int32) : Style
      with_attrs(margin_right: Math.max(0, i), props: @props | Props::MarginRight)
    end

    def margin_bottom(i : Int32) : Style
      with_attrs(margin_bottom: Math.max(0, i), props: @props | Props::MarginBottom)
    end

    def margin_left(i : Int32) : Style
      with_attrs(margin_left: Math.max(0, i), props: @props | Props::MarginLeft)
    end

    def margin_background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(margin_bg_color: c, props: @props | Props::MarginBackground)
    end

    # Border
    # [FIX] Explicit overload for single argument to satisfy compiler
    def border(b : Border) : Style
      border(b, true, true, true, true)
    end

    def border(b : Border, *sides : Bool) : Style
      # Create a copy with modified border style
      result = Style.new
      result.copy_from(
        @props | Props::BorderStyle, @value, @attrs,
        @fg_color, @bg_color,
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        b, # Modified border_style
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )

      # Parse sides argument similar to CSS
      top, right, bottom, left = which_sides_bool(sides.to_a)

      # Apply border sides to the copy
      result = result.border_top(top)
      result = result.border_right(right)
      result = result.border_bottom(bottom)
      result = result.border_left(left)
      result
    end

    def border_style(b : Border) : Style
      # Create a copy with modified border style
      result = Style.new
      result.copy_from(
        @props | Props::BorderStyle, @value, @attrs,
        @fg_color, @bg_color,
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        b, # Modified border_style
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )
      result
    end

    def border_top(v : Bool = true) : Style
      set_bool(Props::BorderTop, v)
    end

    def border_right(v : Bool = true) : Style
      set_bool(Props::BorderRight, v)
    end

    def border_bottom(v : Bool = true) : Style
      set_bool(Props::BorderBottom, v)
    end

    def border_left(v : Bool = true) : Style
      set_bool(Props::BorderLeft, v)
    end

    def border_foreground(*colors : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      return self if colors.empty?
      top, right, bottom, left, ok = which_sides_color(*colors)
      return self unless ok
      with_attrs(
        border_top_fg_color: top,
        border_right_fg_color: right,
        border_bottom_fg_color: bottom,
        border_left_fg_color: left,
        props: @props | Props::BorderTopForeground | Props::BorderRightForeground |
               Props::BorderBottomForeground | Props::BorderLeftForeground
      )
    end

    def border_top_foreground(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_top_fg_color: c, props: @props | Props::BorderTopForeground)
    end

    def border_right_foreground(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_right_fg_color: c, props: @props | Props::BorderRightForeground)
    end

    def border_bottom_foreground(c : Color | AdaptiveColor | CompleteAdaptiveColor | CompleteColor | NoColor) : Style
      with_attrs(border_bottom_fg_color: c, props: @props | Props::BorderBottomForeground)
    end

    def border_left_foreground(c : Color | AdaptiveColor | CompleteAdaptiveColor | CompleteColor | NoColor) : Style
      with_attrs(border_left_fg_color: c, props: @props | Props::BorderLeftForeground)
    end

    def border_foreground_blend(*colors : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      # Convert to array first to work around compile-time bounds check issues
      arr = colors.to_a
      case arr.size
      when 0
        self
      when 1
        border_foreground(arr[0])
      else
        # The array needs to have the full union type for the instance variable
        blend_array = arr.map { |color| color.as(Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) }
        with_attrs(border_blend_fg_color: blend_array, props: @props | Props::BorderForegroundBlend)
      end
    end

    def border_foreground_blend_offset(v : Int32) : Style
      with_attrs(border_foreground_blend_offset: v, props: @props | Props::BorderForegroundBlendOffset)
    end

    def border_foreground_blend : Array(Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor)?
      @border_blend_fg_color
    end

    def border_foreground_blend_offset : Int32
      @border_foreground_blend_offset
    end

    def border_background(*colors : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      return self if colors.empty?
      top, right, bottom, left, ok = which_sides_color(*colors)
      return self unless ok
      with_attrs(
        border_top_bg_color: top,
        border_right_bg_color: right,
        border_bottom_bg_color: bottom,
        border_left_bg_color: left,
        props: @props | Props::BorderTopBackground | Props::BorderRightBackground |
               Props::BorderBottomBackground | Props::BorderLeftBackground
      )
    end

    def border_top_background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_top_bg_color: c, props: @props | Props::BorderTopBackground)
    end

    def border_right_background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_right_bg_color: c, props: @props | Props::BorderRightBackground)
    end

    def border_bottom_background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_bottom_bg_color: c, props: @props | Props::BorderBottomBackground)
    end

    def border_left_background(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(border_left_bg_color: c, props: @props | Props::BorderLeftBackground)
    end

    # Other
    def inline(v : Bool = true) : Style
      set_bool(Props::Inline, v)
    end

    def tab_width(n : Int32) : Style
      with_attrs(tab_width: n < -1 ? -1 : n, props: @props | Props::TabWidth)
    end

    def transform(fn : Proc(String, String)) : Style
      with_attrs(transform: fn, props: @props | Props::Transform)
    end

    def padding_char(char : Char) : Style
      with_attrs(padding_char: char, props: @props | Props::PaddingChar)
    end

    def margin_char(char : Char) : Style
      with_attrs(margin_char: char, props: @props | Props::MarginChar)
    end

    def underline_style(style : UnderlineStyle) : Style
      with_attrs(underline_style: style, props: @props | Props::UnderlineStyle)
    end

    def underline_color(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : Style
      with_attrs(underline_color: c, props: @props | Props::UnderlineColor)
    end

    def underline_color(hex : String) : Style
      underline_color(Color.from_hex(hex))
    end

    def hyperlink(url : String, params : String = "") : Style
      with_attrs(hyperlink_url: url, hyperlink_params: params, props: @props | Props::Hyperlink)
    end

    # SetString sets the underlying string value for the style
    @[Deprecated("Use `string=` instead")]
    def string(*strs : String) : Style
      self.string = strs.join(" ")
    end

    # Stringer-style getter parity with Go's Style.String().
    def string : String
      render
    end

    def string=(str : String) : Style
      with_attrs(value: str)
    end

    # Go parity helper for SetString.
    # ameba:disable Naming/AccessorMethodName
    def set_string(*strs : String) : Style
      self.string = strs.join(" ")
    end

    # ========== GETTERS ==========

    # Crystal-idiomatic boolean getters
    def bold? : Bool
      get_bool(Props::Bold)
    end

    def bold=(value : Bool) : Bool
      set_bool(Props::Bold, value)
      value
    end

    def italic? : Bool
      get_bool(Props::Italic)
    end

    def italic=(value : Bool) : Bool
      set_bool(Props::Italic, value)
      value
    end

    def underline? : Bool
      @underline_style != UnderlineNone
    end

    def underline=(value : Bool) : Bool
      underline(value)
      value
    end

    def strikethrough? : Bool
      get_bool(Props::Strikethrough)
    end

    def strikethrough=(value : Bool) : Bool
      set_bool(Props::Strikethrough, value)
      value
    end

    def reverse? : Bool
      get_bool(Props::Reverse)
    end

    def reverse=(value : Bool) : Bool
      set_bool(Props::Reverse, value)
      value
    end

    def blink? : Bool
      get_bool(Props::Blink)
    end

    def blink=(value : Bool) : Bool
      set_bool(Props::Blink, value)
      value
    end

    def faint? : Bool
      get_bool(Props::Faint)
    end

    def faint=(value : Bool) : Bool
      set_bool(Props::Faint, value)
      value
    end

    def underline_spaces? : Bool
      get_bool(Props::UnderlineSpaces)
    end

    def strikethrough_spaces? : Bool
      get_bool(Props::StrikethroughSpaces)
    end

    def color_whitespace? : Bool
      set?(Props::ColorWhitespace) ? get_bool(Props::ColorWhitespace) : true
    end

    def foreground_color : Color?
      case fg = @fg_color
      when Color
        fg
      when AdaptiveColor
        fg.resolve
      when CompleteColor
        fg.resolve
      when CompleteAdaptiveColor
        fg.resolve.resolve
      when NoColor
        nil
      else
        nil
      end
    end

    def background_color : Color?
      case bg = @bg_color
      when Color
        bg
      when AdaptiveColor
        bg.resolve
      when CompleteColor
        bg.resolve
      when CompleteAdaptiveColor
        bg.resolve.resolve
      when NoColor
        nil
      else
        nil
      end
    end

    @[Deprecated("Use `foreground_color` instead")]
    def foreground : Color?
      foreground_color
    end

    @[Deprecated("Use `background_color` instead")]
    def background : Color?
      background_color
    end

    # Crystal-idiomatic property getters
    def width_value : Int32
      @width
    end

    def height_value : Int32
      @height
    end

    def max_width_value : Int32
      @max_width
    end

    def max_height_value : Int32
      @max_height
    end

    def align_value : Position
      @align_horizontal
    end

    def align_horizontal_value : Position
      @align_horizontal
    end

    def align_vertical_value : Position
      @align_vertical
    end

    # Backwards compatibility aliases
    def width : Int32
      width_value
    end

    def height : Int32
      height_value
    end

    def max_width : Int32
      max_width_value
    end

    def max_height : Int32
      max_height_value
    end

    def align : Position
      align_value
    end

    def align_horizontal : Position
      align_horizontal_value
    end

    def align_vertical : Position
      align_vertical_value
    end

    def padding : Tuple(Int32, Int32, Int32, Int32)
      {@padding_top, @padding_right, @padding_bottom, @padding_left}
    end

    def padding_top : Int32
      @padding_top
    end

    def padding_right : Int32
      @padding_right
    end

    def padding_bottom : Int32
      @padding_bottom
    end

    def padding_left : Int32
      @padding_left
    end

    def horizontal_padding : Int32
      @padding_left + @padding_right
    end

    def vertical_padding : Int32
      @padding_top + @padding_bottom
    end

    def margin : Tuple(Int32, Int32, Int32, Int32)
      {@margin_top, @margin_right, @margin_bottom, @margin_left}
    end

    def margin_top : Int32
      @margin_top
    end

    def margin_right : Int32
      @margin_right
    end

    def margin_bottom : Int32
      @margin_bottom
    end

    def margin_left : Int32
      @margin_left
    end

    def horizontal_margins : Int32
      @margin_left + @margin_right
    end

    def vertical_margins : Int32
      @margin_top + @margin_bottom
    end

    def border : Tuple(Border, Bool, Bool, Bool, Bool)
      {
        @border_style,
        set?(Props::BorderTop) ? get_bool(Props::BorderTop) : false,
        set?(Props::BorderRight) ? get_bool(Props::BorderRight) : false,
        set?(Props::BorderBottom) ? get_bool(Props::BorderBottom) : false,
        set?(Props::BorderLeft) ? get_bool(Props::BorderLeft) : false,
      }
    end

    def border_style : Border
      @border_style
    end

    def underline_style : UnderlineStyle
      @underline_style
    end

    def underline_color : Color?
      resolve_color(@underline_color)
    end

    # Border color getters
    def border_top_foreground_color : Color?
      resolve_color(@border_top_fg_color)
    end

    def border_right_foreground_color : Color?
      resolve_color(@border_right_fg_color)
    end

    def border_bottom_foreground_color : Color?
      resolve_color(@border_bottom_fg_color)
    end

    def border_left_foreground_color : Color?
      resolve_color(@border_left_fg_color)
    end

    def border_top_background_color : Color?
      resolve_color(@border_top_bg_color)
    end

    def border_right_background_color : Color?
      resolve_color(@border_right_bg_color)
    end

    def border_bottom_background_color : Color?
      resolve_color(@border_bottom_bg_color)
    end

    def border_left_background_color : Color?
      resolve_color(@border_left_bg_color)
    end

    def margin_background_color : Color?
      resolve_color(@margin_bg_color)
    end

    def hyperlink : Tuple(String?, String)
      {@hyperlink_url, @hyperlink_params}
    end

    def border_top? : Bool
      set?(Props::BorderTop) ? get_bool(Props::BorderTop) : implicit_borders?
    end

    def border_right? : Bool
      set?(Props::BorderRight) ? get_bool(Props::BorderRight) : implicit_borders?
    end

    def border_bottom? : Bool
      set?(Props::BorderBottom) ? get_bool(Props::BorderBottom) : implicit_borders?
    end

    def border_left? : Bool
      set?(Props::BorderLeft) ? get_bool(Props::BorderLeft) : implicit_borders?
    end

    def border_top_size : Int32
      border_top? ? @border_style.top_size : 0
    end

    def border_right_size : Int32
      border_right? ? @border_style.right_size : 0
    end

    def border_bottom_size : Int32
      border_bottom? ? @border_style.bottom_size : 0
    end

    def border_left_size : Int32
      border_left? ? @border_style.left_size : 0
    end

    def horizontal_border_size : Int32
      border_left_size + border_right_size
    end

    def vertical_border_size : Int32
      border_top_size + border_bottom_size
    end

    def inline? : Bool
      get_bool(Props::Inline)
    end

    def tab_width : Int32
      @tab_width
    end

    def padding_char : Char
      @padding_char
    end

    def margin_char : Char
      @margin_char
    end

    def transform : Proc(String, String)?
      @transform
    end

    # Frame size calculations
    def horizontal_frame_size : Int32
      horizontal_margins + horizontal_padding + horizontal_border_size
    end

    def vertical_frame_size : Int32
      vertical_margins + vertical_padding + vertical_border_size
    end

    def frame_size : Tuple(Int32, Int32)
      {horizontal_frame_size, vertical_frame_size}
    end

    # Go parity accessors from get.go.
    # ameba:disable Naming/AccessorMethodName
    def get_bold : Bool
      bold?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_italic : Bool
      italic?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_underline : Bool
      underline?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_underline_style : UnderlineStyle
      underline_style
    end

    # ameba:disable Naming/AccessorMethodName
    def get_underline_color : Color | NoColor
      underline_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_strikethrough : Bool
      strikethrough?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_reverse : Bool
      reverse?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_blink : Bool
      blink?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_faint : Bool
      faint?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_foreground : Color | NoColor
      foreground_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_background : Color | NoColor
      background_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_width : Int32
      width
    end

    # ameba:disable Naming/AccessorMethodName
    def get_height : Int32
      height
    end

    # ameba:disable Naming/AccessorMethodName
    def get_align : Position
      align_horizontal
    end

    # ameba:disable Naming/AccessorMethodName
    def get_align_horizontal : Position
      align_horizontal
    end

    # ameba:disable Naming/AccessorMethodName
    def get_align_vertical : Position
      align_vertical
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding : Tuple(Int32, Int32, Int32, Int32)
      padding
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding_top : Int32
      padding_top
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding_right : Int32
      padding_right
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding_bottom : Int32
      padding_bottom
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding_left : Int32
      padding_left
    end

    # ameba:disable Naming/AccessorMethodName
    def get_padding_char : Char
      padding_char
    end

    # ameba:disable Naming/AccessorMethodName
    def get_horizontal_padding : Int32
      horizontal_padding
    end

    # ameba:disable Naming/AccessorMethodName
    def get_vertical_padding : Int32
      vertical_padding
    end

    # ameba:disable Naming/AccessorMethodName
    def get_color_whitespace : Bool
      color_whitespace?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin : Tuple(Int32, Int32, Int32, Int32)
      margin
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin_top : Int32
      margin_top
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin_right : Int32
      margin_right
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin_bottom : Int32
      margin_bottom
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin_left : Int32
      margin_left
    end

    # ameba:disable Naming/AccessorMethodName
    def get_margin_char : Char
      margin_char
    end

    # ameba:disable Naming/AccessorMethodName
    def get_horizontal_margins : Int32
      horizontal_margins
    end

    # ameba:disable Naming/AccessorMethodName
    def get_vertical_margins : Int32
      vertical_margins
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border : Tuple(Border, Bool, Bool, Bool, Bool)
      {border_style, border_top?, border_right?, border_bottom?, border_left?}
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_style : Border
      border_style
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_top : Bool
      border_top?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_right : Bool
      border_right?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_bottom : Bool
      border_bottom?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_left : Bool
      border_left?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_top_foreground : Color | NoColor
      border_top_foreground_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_right_foreground : Color | NoColor
      border_right_foreground_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_bottom_foreground : Color | NoColor
      border_bottom_foreground_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_left_foreground : Color | NoColor
      border_left_foreground_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_foreground_blend : Array(Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor)?
      border_foreground_blend
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_foreground_blend_offset : Int32
      border_foreground_blend_offset
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_top_background : Color | NoColor
      border_top_background_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_right_background : Color | NoColor
      border_right_background_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_bottom_background : Color | NoColor
      border_bottom_background_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_left_background : Color | NoColor
      border_left_background_color || NoColor.new
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_top_width : Int32
      border_top_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_top_size : Int32
      border_top_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_left_size : Int32
      border_left_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_bottom_size : Int32
      border_bottom_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_border_right_size : Int32
      border_right_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_horizontal_border_size : Int32
      horizontal_border_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_vertical_border_size : Int32
      vertical_border_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_inline : Bool
      inline?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_max_width : Int32
      max_width
    end

    # ameba:disable Naming/AccessorMethodName
    def get_max_height : Int32
      max_height
    end

    # ameba:disable Naming/AccessorMethodName
    def get_tab_width : Int32
      tab_width
    end

    # ameba:disable Naming/AccessorMethodName
    def get_underline_spaces : Bool
      underline_spaces?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_strikethrough_spaces : Bool
      strikethrough_spaces?
    end

    # ameba:disable Naming/AccessorMethodName
    def get_horizontal_frame_size : Int32
      horizontal_frame_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_vertical_frame_size : Int32
      vertical_frame_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_frame_size : Tuple(Int32, Int32)
      frame_size
    end

    # ameba:disable Naming/AccessorMethodName
    def get_transform : Proc(String, String)?
      transform
    end

    # ameba:disable Naming/AccessorMethodName
    def get_hyperlink : Tuple(String?, String)
      hyperlink
    end

    # Value returns the raw, unformatted string value
    def value : String
      @value
    end

    # ========== UNSET METHODS ==========

    def unset_bold : Style
      unset(Props::Bold)
    end

    def unset_italic : Style
      unset(Props::Italic)
    end

    # Go parity (v2.1.1, lipgloss#686): unset the rule rather than setting it to
    # false, and reset the underline style with it. Crystal keeps underline in
    # `Props::UnderlineStyle`, so that is the prop to clear.
    def unset_underline : Style
      @underline_style = UnderlineStyle::None
      unset(Props::UnderlineStyle)
    end

    def unset_strikethrough : Style
      unset(Props::Strikethrough)
    end

    def unset_reverse : Style
      unset(Props::Reverse)
    end

    def unset_blink : Style
      unset(Props::Blink)
    end

    def unset_faint : Style
      unset(Props::Faint)
    end

    def unset_underline_spaces : Style
      unset(Props::UnderlineSpaces)
    end

    def unset_strikethrough_spaces : Style
      unset(Props::StrikethroughSpaces)
    end

    def unset_color_whitespace : Style
      unset(Props::ColorWhitespace)
    end

    def unset_foreground : Style
      @fg_color = nil
      unset(Props::Foreground)
    end

    def unset_background : Style
      @bg_color = nil
      unset(Props::Background)
    end

    def unset_width : Style
      @width = 0
      unset(Props::Width)
    end

    def unset_height : Style
      @height = 0
      unset(Props::Height)
    end

    def unset_max_width : Style
      @max_width = 0
      unset(Props::MaxWidth)
    end

    def unset_max_height : Style
      @max_height = 0
      unset(Props::MaxHeight)
    end

    def unset_align : Style
      @align_horizontal = Position::Left
      @align_vertical = Position::Top
      unset(Props::AlignHorizontal)
      unset(Props::AlignVertical)
    end

    def unset_align_horizontal : Style
      @align_horizontal = Position::Left
      unset(Props::AlignHorizontal)
    end

    def unset_align_vertical : Style
      @align_vertical = Position::Top
      unset(Props::AlignVertical)
    end

    def unset_padding : Style
      @padding_top = 0
      @padding_right = 0
      @padding_bottom = 0
      @padding_left = 0
      unset(Props::PaddingTop)
      unset(Props::PaddingRight)
      unset(Props::PaddingBottom)
      unset(Props::PaddingLeft)
    end

    def unset_padding_top : Style
      @padding_top = 0
      unset(Props::PaddingTop)
    end

    def unset_padding_right : Style
      @padding_right = 0
      unset(Props::PaddingRight)
    end

    def unset_padding_bottom : Style
      @padding_bottom = 0
      unset(Props::PaddingBottom)
    end

    def unset_padding_left : Style
      @padding_left = 0
      unset(Props::PaddingLeft)
    end

    def unset_margins : Style
      @margin_top = 0
      @margin_right = 0
      @margin_bottom = 0
      @margin_left = 0
      unset(Props::MarginTop)
      unset(Props::MarginRight)
      unset(Props::MarginBottom)
      unset(Props::MarginLeft)
    end

    def unset_margin_top : Style
      @margin_top = 0
      unset(Props::MarginTop)
    end

    def unset_margin_right : Style
      @margin_right = 0
      unset(Props::MarginRight)
    end

    def unset_margin_bottom : Style
      @margin_bottom = 0
      unset(Props::MarginBottom)
    end

    def unset_margin_left : Style
      @margin_left = 0
      unset(Props::MarginLeft)
    end

    def unset_margin_background : Style
      @margin_bg_color = nil
      unset(Props::MarginBackground)
    end

    def unset_border_style : Style
      @border_style = Border.new
      unset(Props::BorderStyle)
    end

    def unset_border_top : Style
      unset(Props::BorderTop)
    end

    def unset_border_right : Style
      unset(Props::BorderRight)
    end

    def unset_border_bottom : Style
      unset(Props::BorderBottom)
    end

    def unset_border_left : Style
      unset(Props::BorderLeft)
    end

    def unset_border_foreground : Style
      @border_top_fg_color = nil
      @border_right_fg_color = nil
      @border_bottom_fg_color = nil
      @border_left_fg_color = nil
      unset(Props::BorderTopForeground)
      unset(Props::BorderRightForeground)
      unset(Props::BorderBottomForeground)
      unset(Props::BorderLeftForeground)
    end

    def unset_border_top_foreground : Style
      @border_top_fg_color = nil
      unset(Props::BorderTopForeground)
    end

    def unset_border_right_foreground : Style
      @border_right_fg_color = nil
      unset(Props::BorderRightForeground)
    end

    def unset_border_bottom_foreground : Style
      @border_bottom_fg_color = nil
      unset(Props::BorderBottomForeground)
    end

    def unset_border_left_foreground : Style
      @border_left_fg_color = nil
      unset(Props::BorderLeftForeground)
    end

    def unset_border_foreground_blend : Style
      @border_blend_fg_color = nil
      unset(Props::BorderForegroundBlend)
    end

    def unset_border_foreground_blend_offset : Style
      @border_foreground_blend_offset = 0
      unset(Props::BorderForegroundBlendOffset)
    end

    def unset_border_background : Style
      @border_top_bg_color = nil
      @border_right_bg_color = nil
      @border_bottom_bg_color = nil
      @border_left_bg_color = nil
      unset(Props::BorderTopBackground)
      unset(Props::BorderRightBackground)
      unset(Props::BorderBottomBackground)
      unset(Props::BorderLeftBackground)
    end

    def unset_border_top_background : Style
      @border_top_bg_color = nil
      unset(Props::BorderTopBackground)
    end

    # Deprecated Go parity alias.
    def unset_border_top_background_color : Style
      unset_border_top_background
    end

    def unset_border_right_background : Style
      @border_right_bg_color = nil
      unset(Props::BorderRightBackground)
    end

    def unset_border_bottom_background : Style
      @border_bottom_bg_color = nil
      unset(Props::BorderBottomBackground)
    end

    def unset_border_left_background : Style
      @border_left_bg_color = nil
      unset(Props::BorderLeftBackground)
    end

    def unset_inline : Style
      unset(Props::Inline)
    end

    def unset_tab_width : Style
      @tab_width = TAB_WIDTH_DEFAULT
      unset(Props::TabWidth)
    end

    def unset_padding_char : Style
      @padding_char = ' '
      unset(Props::PaddingChar)
    end

    def unset_transform : Style
      @transform = nil
      unset(Props::Transform)
    end

    def unset_hyperlink : Style
      @hyperlink_url = nil
      @hyperlink_params = ""
      unset(Props::Hyperlink)
    end

    def unset_underline_style : Style
      @underline_style = UnderlineStyle::None
      unset(Props::UnderlineStyle)
    end

    def unset_underline_color : Style
      @underline_color = nil
      unset(Props::UnderlineColor)
    end

    def unset_string : Style
      @value = ""
      self
    end

    # ========== INHERIT ==========

    # Inherit overlays the style in the argument onto this style
    # Only unset rules on the receiver are inherited.
    # Margins, padding, and underlying string values are not inherited.
    def inherit(other : Style) : Style
      # Text attributes
      inherit_bool(Props::Bold, other) unless set?(Props::Bold)
      inherit_bool(Props::Italic, other) unless set?(Props::Italic)
      inherit_bool(Props::Strikethrough, other) unless set?(Props::Strikethrough)
      inherit_bool(Props::Reverse, other) unless set?(Props::Reverse)
      inherit_bool(Props::Blink, other) unless set?(Props::Blink)
      inherit_bool(Props::Faint, other) unless set?(Props::Faint)
      inherit_bool(Props::UnderlineSpaces, other) unless set?(Props::UnderlineSpaces)
      inherit_bool(Props::StrikethroughSpaces, other) unless set?(Props::StrikethroughSpaces)
      inherit_bool(Props::ColorWhitespace, other) unless set?(Props::ColorWhitespace)

      # Colors
      if !set?(Props::Foreground) && other.set?(Props::Foreground)
        @fg_color = other.@fg_color
        @props |= Props::Foreground
      end

      if !set?(Props::Background) && other.set?(Props::Background)
        @bg_color = other.@bg_color
        @props |= Props::Background
        # Background also sets margin background if not already set
        if !set?(Props::MarginBackground) && !other.set?(Props::MarginBackground)
          @margin_bg_color = other.@bg_color
          @props |= Props::MarginBackground
        end
      end

      # Dimensions (but not margins/padding)
      if !set?(Props::Width) && other.set?(Props::Width)
        @width = other.@width
        @props |= Props::Width
      end

      if !set?(Props::Height) && other.set?(Props::Height)
        @height = other.@height
        @props |= Props::Height
      end

      # Alignment
      if !set?(Props::AlignHorizontal) && other.set?(Props::AlignHorizontal)
        @align_horizontal = other.@align_horizontal
        @props |= Props::AlignHorizontal
      end

      if !set?(Props::AlignVertical) && other.set?(Props::AlignVertical)
        @align_vertical = other.@align_vertical
        @props |= Props::AlignVertical
      end

      # Underline style
      if !set?(Props::UnderlineStyle) && other.set?(Props::UnderlineStyle)
        @underline_style = other.@underline_style
        @props |= Props::UnderlineStyle
      end

      # Underline color
      if !set?(Props::UnderlineColor) && other.set?(Props::UnderlineColor)
        @underline_color = other.@underline_color
        @props |= Props::UnderlineColor
      end

      # Border style (but not border visibility)
      if !set?(Props::BorderStyle) && other.set?(Props::BorderStyle)
        @border_style = other.@border_style
        @props |= Props::BorderStyle
      end

      # Border colors
      inherit_border_color(Props::BorderTopForeground, other, other.@border_top_fg_color) { |color_value| @border_top_fg_color = color_value }
      inherit_border_color(Props::BorderRightForeground, other, other.@border_right_fg_color) { |color_value| @border_right_fg_color = color_value }
      inherit_border_color(Props::BorderBottomForeground, other, other.@border_bottom_fg_color) { |color_value| @border_bottom_fg_color = color_value }
      inherit_border_color(Props::BorderLeftForeground, other, other.@border_left_fg_color) { |color_value| @border_left_fg_color = color_value }
      inherit_border_color(Props::BorderTopBackground, other, other.@border_top_bg_color) { |color_value| @border_top_bg_color = color_value }
      inherit_border_color(Props::BorderRightBackground, other, other.@border_right_bg_color) { |color_value| @border_right_bg_color = color_value }
      inherit_border_color(Props::BorderBottomBackground, other, other.@border_bottom_bg_color) { |color_value| @border_bottom_bg_color = color_value }
      inherit_border_color(Props::BorderLeftBackground, other, other.@border_left_bg_color) { |color_value| @border_left_bg_color = color_value }

      # Other
      if !set?(Props::Inline) && other.set?(Props::Inline)
        inherit_bool(Props::Inline, other)
      end

      if !set?(Props::MaxWidth) && other.set?(Props::MaxWidth)
        @max_width = other.@max_width
        @props |= Props::MaxWidth
      end

      if !set?(Props::MaxHeight) && other.set?(Props::MaxHeight)
        @max_height = other.@max_height
        @props |= Props::MaxHeight
      end

      if !set?(Props::TabWidth) && other.set?(Props::TabWidth)
        @tab_width = other.@tab_width
        @props |= Props::TabWidth
      end

      if !set?(Props::Transform) && other.set?(Props::Transform)
        @transform = other.@transform
        @props |= Props::Transform
      end

      self
    end

    # ========== COPY ==========

    def copy : Style
      dup
    end

    # Merge another style into this one
    # Properties that are set in the other style will override this style's properties
    def merge(other : Style) : Style
      result = copy
      result.merge_from(other)
      result
    end

    # Merge another style's set properties into this style (mutates)
    protected def merge_from(other : Style) : Nil
      # Merge text attributes (bold, italic, etc.) - copy attr bits for set props
      # For each attribute prop that's set in other, copy both the prop flag and attr bit
      {% for prop in [:Bold, :Faint, :Italic, :Blink, :Reverse, :Strikethrough] %}
        if other.@props.{{ prop.id.underscore }}?
          @props = Props.new(@props.value | Props::{{ prop.id }}.value)
          # Copy the attr bit from other
          bit_mask = 1u64 << Props::{{ prop.id }}.value.trailing_zeros_count
          if (other.@attrs & bit_mask) != 0
            @attrs |= bit_mask
          else
            @attrs &= ~bit_mask
          end
        end
      {% end %}

      # Colors
      if other.@props.foreground?
        @fg_color = other.@fg_color
        @props = Props.new(@props.value | Props::Foreground.value)
      end
      if other.@props.background?
        @bg_color = other.@bg_color
        @props = Props.new(@props.value | Props::Background.value)
      end

      # Dimensions
      if other.@props.width?
        @width = other.@width
        @props = Props.new(@props.value | Props::Width.value)
      end
      if other.@props.height?
        @height = other.@height
        @props = Props.new(@props.value | Props::Height.value)
      end
      if other.@props.max_width?
        @max_width = other.@max_width
        @props = Props.new(@props.value | Props::MaxWidth.value)
      end
      if other.@props.max_height?
        @max_height = other.@max_height
        @props = Props.new(@props.value | Props::MaxHeight.value)
      end

      # Alignment
      if other.@props.align_horizontal?
        @align_horizontal = other.@align_horizontal
        @props = Props.new(@props.value | Props::AlignHorizontal.value)
      end
      if other.@props.align_vertical?
        @align_vertical = other.@align_vertical
        @props = Props.new(@props.value | Props::AlignVertical.value)
      end

      # Padding
      if other.@props.padding_top?
        @padding_top = other.@padding_top
        @props = Props.new(@props.value | Props::PaddingTop.value)
      end
      if other.@props.padding_right?
        @padding_right = other.@padding_right
        @props = Props.new(@props.value | Props::PaddingRight.value)
      end
      if other.@props.padding_bottom?
        @padding_bottom = other.@padding_bottom
        @props = Props.new(@props.value | Props::PaddingBottom.value)
      end
      if other.@props.padding_left?
        @padding_left = other.@padding_left
        @props = Props.new(@props.value | Props::PaddingLeft.value)
      end

      # Margin
      if other.@props.margin_top?
        @margin_top = other.@margin_top
        @props = Props.new(@props.value | Props::MarginTop.value)
      end
      if other.@props.margin_right?
        @margin_right = other.@margin_right
        @props = Props.new(@props.value | Props::MarginRight.value)
      end
      if other.@props.margin_bottom?
        @margin_bottom = other.@margin_bottom
        @props = Props.new(@props.value | Props::MarginBottom.value)
      end
      if other.@props.margin_left?
        @margin_left = other.@margin_left
        @props = Props.new(@props.value | Props::MarginLeft.value)
      end
      if other.@props.margin_background?
        @margin_bg_color = other.@margin_bg_color
        @props = Props.new(@props.value | Props::MarginBackground.value)
      end

      # Border style
      if other.@props.border_style?
        @border_style = other.@border_style
        @props = Props.new(@props.value | Props::BorderStyle.value)
      end

      # Underline style
      if other.@props.underline_style?
        @underline_style = other.@underline_style
        @props = Props.new(@props.value | Props::UnderlineStyle.value)
      end

      # Underline color
      if other.@props.underline_color?
        @underline_color = other.@underline_color
        @props = Props.new(@props.value | Props::UnderlineColor.value)
      end

      # Border foreground colors
      if other.@props.border_top_foreground?
        @border_top_fg_color = other.@border_top_fg_color
        @props = Props.new(@props.value | Props::BorderTopForeground.value)
      end
      if other.@props.border_right_foreground?
        @border_right_fg_color = other.@border_right_fg_color
        @props = Props.new(@props.value | Props::BorderRightForeground.value)
      end
      if other.@props.border_bottom_foreground?
        @border_bottom_fg_color = other.@border_bottom_fg_color
        @props = Props.new(@props.value | Props::BorderBottomForeground.value)
      end
      if other.@props.border_left_foreground?
        @border_left_fg_color = other.@border_left_fg_color
        @props = Props.new(@props.value | Props::BorderLeftForeground.value)
      end

      # Border background colors
      if other.@props.border_top_background?
        @border_top_bg_color = other.@border_top_bg_color
        @props = Props.new(@props.value | Props::BorderTopBackground.value)
      end
      if other.@props.border_right_background?
        @border_right_bg_color = other.@border_right_bg_color
        @props = Props.new(@props.value | Props::BorderRightBackground.value)
      end
      if other.@props.border_bottom_background?
        @border_bottom_bg_color = other.@border_bottom_bg_color
        @props = Props.new(@props.value | Props::BorderBottomBackground.value)
      end
      if other.@props.border_left_background?
        @border_left_bg_color = other.@border_left_bg_color
        @props = Props.new(@props.value | Props::BorderLeftBackground.value)
      end

      # Tab width and transform
      if other.@props.tab_width?
        @tab_width = other.@tab_width
        @props = Props.new(@props.value | Props::TabWidth.value)
      end
      if other.@props.transform?
        @transform = other.@transform
        @props = Props.new(@props.value | Props::Transform.value)
      end
    end

    # Internal method to copy all properties to another style
    protected def copy_to(other : Style) : Nil
      other.copy_from(
        @props, @value, @attrs, @fg_color, @bg_color,
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        @border_style,
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )
    end

    # Internal method to receive copied properties
    protected def copy_from(
      props : Props, value : String, attrs : UInt64,
      fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      width : Int32, height : Int32, max_width : Int32, max_height : Int32,
      align_horizontal : Position, align_vertical : Position,
      padding_top : Int32, padding_right : Int32, padding_bottom : Int32, padding_left : Int32,
      margin_top : Int32, margin_right : Int32, margin_bottom : Int32, margin_left : Int32,
      margin_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_style : Border,
      border_top_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_right_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_bottom_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_left_fg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_blend_fg_color : Array(Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor)?,
      border_foreground_blend_offset : Int32,
      border_top_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_right_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_bottom_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      border_left_bg_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      tab_width : Int32, transform : Proc(String, String)?,
      padding_char : Char, margin_char : Char,
      hyperlink_url : String?, hyperlink_params : String,
      underline_style : UnderlineStyle, underline_color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil,
      style_renderer : StyleRenderer,
    ) : Nil
      @props = props
      @value = value
      @attrs = attrs
      @fg_color = fg_color
      @bg_color = bg_color
      @width = width
      @height = height
      @max_width = max_width
      @max_height = max_height
      @align_horizontal = align_horizontal
      @align_vertical = align_vertical
      @padding_top = padding_top
      @padding_right = padding_right
      @padding_bottom = padding_bottom
      @padding_left = padding_left
      @margin_top = margin_top
      @margin_right = margin_right
      @margin_bottom = margin_bottom
      @margin_left = margin_left
      @margin_bg_color = margin_bg_color
      @border_style = border_style
      @border_top_fg_color = border_top_fg_color
      @border_right_fg_color = border_right_fg_color
      @border_bottom_fg_color = border_bottom_fg_color
      @border_left_fg_color = border_left_fg_color
      @border_blend_fg_color = border_blend_fg_color
      @border_foreground_blend_offset = border_foreground_blend_offset
      @border_top_bg_color = border_top_bg_color
      @border_right_bg_color = border_right_bg_color
      @border_bottom_bg_color = border_bottom_bg_color
      @border_left_bg_color = border_left_bg_color
      @tab_width = tab_width
      @transform = transform
      @padding_char = padding_char
      @margin_char = margin_char
      @hyperlink_url = hyperlink_url
      @hyperlink_params = hyperlink_params
      @underline_style = underline_style
      @underline_color = underline_color
      @style_renderer = style_renderer
    end

    # ========== STRING / RENDER ==========

    # String implements the Stringer interface
    def to_s : String
      render(@value)
    end

    # Render applies the style to the given string(s)
    def render(*strs : String) : String
      render(strs.to_a)
    end

    # Stringer parity: rendering with the currently set underlying value.
    def to_s : String
      render
    end

    def to_s(io : IO) : Nil
      io << to_s
    end

    def render(strs : Array(String)) : String
      str =
        if strs.empty?
          @value
        elsif @value.empty?
          strs.join(" ")
        else
          "#{@value} #{strs.join(" ")}"
        end
      render_string(str)
    end

    def render : String
      render([] of String)
    end

    private def render_string(str : String) : String
      # Apply transform
      if transform = @transform
        str = transform.call(str)
      end

      # If no props set, just handle tabs
      if @props.none?
        return maybe_convert_tabs(str)
      end

      bold = get_bool(Props::Bold)
      italic = get_bool(Props::Italic)
      underline_val = @underline_style != UnderlineNone
      strikethrough_val = get_bool(Props::Strikethrough)
      reverse_val = get_bool(Props::Reverse)
      blink_val = get_bool(Props::Blink)
      faint_val = get_bool(Props::Faint)

      fg = resolve_color(@fg_color)
      bg = resolve_color(@bg_color)
      ul = resolve_color(@underline_color)

      width_val = set?(Props::Width) ? @width : 0
      height_val = set?(Props::Height) ? @height : 0

      top_padding = @padding_top
      right_padding = @padding_right
      bottom_padding = @padding_bottom
      left_padding = @padding_left

      inline_val = get_bool(Props::Inline)
      max_width_val = @max_width
      max_height_val = @max_height
      color_whitespace = set?(Props::ColorWhitespace) ? get_bool(Props::ColorWhitespace) : true

      underline_spaces = set?(Props::UnderlineSpaces) ? get_bool(Props::UnderlineSpaces) : underline_val
      strikethrough_spaces = set?(Props::StrikethroughSpaces) ? get_bool(Props::StrikethroughSpaces) : strikethrough_val
      style_whitespace = reverse_val

      # Convert tabs
      str = maybe_convert_tabs(str)

      # Strip carriage returns
      str = str.gsub("\r\n", "\n")

      # Strip newlines in inline mode. Go replaces them with a space so words on
      # separate lines stay separated ("hello\nworld" -> "hello world").
      if inline_val
        str = str.gsub("\n", " ")
      end

      border_width = 0
      border_height = 0
      # Go subtracts the border size from width/height even in inline mode (it
      # only skips drawing the border), and uses 1 per side when a border style
      # is set without explicit sides.
      if set?(Props::BorderStyle)
        implicit = border_style_set_without_sides?
        border_width += implicit ? 1 : border_left_size
        border_width += implicit ? 1 : border_right_size
        border_height += implicit ? 1 : border_top_size
        border_height += implicit ? 1 : border_bottom_size
      end

      content_width_val = width_val > 0 ? Math.max(width_val - border_width, 0) : 0
      content_height_val = height_val > 0 ? Math.max(height_val - border_height, 0) : 0

      # Word wrap if width is set
      if !inline_val && content_width_val > 0
        wrap_at = content_width_val - left_padding - right_padding
        str = self.class.word_wrap_cached(str, wrap_at) if wrap_at > 0
      end

      # Build ANSI escape codes in Go's order: bold, italic, underline,
      # reverse, blink, faint, colours, underline style, strikethrough.
      pen_codes = [] of String
      pen_codes << "1" if bold
      pen_codes << "3" if italic
      pen_codes << "4" if underline_val
      pen_codes << "7" if reverse_val
      pen_codes << "5" if blink_val
      pen_codes << "2" if faint_val

      if fg
        pen_codes.concat(fg.foreground_codes.map(&.to_s))
      end
      if bg
        pen_codes.concat(bg.background_codes.map(&.to_s))
      end

      underline_color_strings = ul.try(&.underline_color_codes) || [] of Int32
      ul_codes_strings = underline_color_strings.map(&.to_s)
      pen_codes.concat(ul_codes_strings) unless ul_codes_strings.empty?

      if underline_val
        # Go always appends the underline style code ("4" for single).
        pen_codes << (underline_style_code || "4")
      end
      pen_codes << "9" if strikethrough_val

      # Lip Gloss applies underline/strikethrough on a per-rune basis when
      # space styling is enabled, which also affects escape sequences.
      use_space_styler =
        (underline_val && !underline_spaces) ||
          (strikethrough_val && !strikethrough_spaces) ||
          underline_spaces ||
          strikethrough_spaces

      # Go styles whitespace characters with a separate pen (teSpace): the
      # colours plus underline/strikethrough-to-spaces, but no attributes.
      space_codes = [] of String
      if use_space_styler
        if fg
          space_codes.concat(fg.foreground_codes.map(&.to_s))
        end
        if bg
          space_codes.concat(bg.background_codes.map(&.to_s))
        end
        space_codes.concat(ul_codes_strings) unless ul_codes_strings.empty?
      end
      space_codes << "4" if underline_spaces
      space_codes << "9" if strikethrough_spaces

      if use_space_styler
        # Go parity (v2.1.1, lipgloss#233): walk the line as ANSI sequences, not
        # runes, so escape sequences already in the text pass through verbatim
        # instead of being wrapped in the pen.
        lines = str.split('\n')
        str = lines.map do |line|
          String.build do |io|
            state = 0_u8
            rest = line
            until rest.empty?
              seq, seq_width, consumed, new_state = Ansi.decode_sequence(rest, state)
              break if consumed == 0

              if seq_width == 0
                io << seq
              else
                codes = space_sequence?(seq) ? space_codes : pen_codes
                if codes.empty?
                  io << seq
                else
                  io << "\e[#{codes.join(';')}m" << seq << "\e[m"
                end
              end

              rest = rest.byte_slice(consumed)
              state = new_state
            end
          end
        end.join('\n')
      elsif !pen_codes.empty?
        # Go wraps every line in the pen, empty lines included, so a blank line
        # inside a styled block still emits open/reset sequences.
        pen = "\e[#{pen_codes.join(';')}m"
        lines = str.split('\n')
        str = lines.map { |line| "#{pen}#{line}\e[m" }.join('\n')
      end

      # Go wraps only the rendered text in the hyperlink, before padding,
      # alignment, borders and margins, so those stay outside the link.
      if set?(Props::Hyperlink) && (url = @hyperlink_url)
        link_open = if @hyperlink_params.empty?
                      "\e]8;;#{url}\a"
                    else
                      "\e]8;#{@hyperlink_params};#{url}\a"
                    end
        str = "#{link_open}#{str}\e]8;;\a"
      end

      whitespace_codes = [] of String
      whitespace_codes << "7" if reverse_val
      if style_whitespace && fg
        whitespace_codes.concat(fg.foreground_codes.map(&.to_s))
      end
      if color_whitespace && bg
        whitespace_codes.concat(bg.background_codes.map(&.to_s))
      end
      if color_whitespace && ul
        whitespace_codes.concat(ul_codes_strings)
      end
      whitespace_open = whitespace_codes.empty? ? "" : "\e[#{whitespace_codes.join(';')}m"
      whitespace_close = whitespace_codes.empty? ? "" : "\e[m"

      # Apply padding
      if !inline_val
        if left_padding > 0 || right_padding > 0
          pad_char = @padding_char.to_s
          left_str = pad_char * left_padding
          right_str = pad_char * right_padding
          if !whitespace_open.empty?
            left_str = "#{whitespace_open}#{left_str}#{whitespace_close}" if left_padding > 0
            right_str = "#{whitespace_open}#{right_str}#{whitespace_close}" if right_padding > 0
          end
          str = Lipgloss.pad_left(str, left_padding, left_str)
          str = Lipgloss.pad_right(str, right_padding, right_str)
        end

        # Go appends bare newlines for vertical padding; the alignment pass pads
        # those lines with spaces (and the padding character is only used on the
        # horizontal sides).
        if top_padding > 0
          str = ("\n" * top_padding) + str
        end

        if bottom_padding > 0
          str = str + ("\n" * bottom_padding)
        end
      end

      # Apply height
      if content_height_val > 0
        str = align_text_vertical(str, @align_vertical, content_height_val)
      end

      # Apply width/alignment. Go runs this on every multi-line block (not only
      # when a width is set), which is what fills the bare newlines left by
      # vertical padding, height and margins.
      if str.includes?('\n') || content_width_val != 0
        str = align_text_horizontal(str, @align_horizontal, content_width_val,
          whitespace_open, whitespace_close)
      end

      # Apply border
      if !inline_val
        str = apply_border(str)
      end

      # Apply margins
      if !inline_val
        str = apply_margins(str)
      end

      # Truncate to MaxWidth
      if max_width_val > 0
        lines = str.split('\n')
        str = lines.map { |line| truncate_ansi(line, max_width_val) }.join('\n')
      end

      # Truncate to MaxHeight
      if max_height_val > 0
        lines = str.split('\n')
        if lines.size > max_height_val
          str = lines[0, max_height_val].join('\n')
        end
      end

      str
    end

    # ========== PRIVATE HELPERS ==========

    private def set_bool(prop : Props, v : Bool) : Style
      # Create a copy with modified bool property
      new_attrs = if v
                    @attrs | (1u64 << prop.value.trailing_zeros_count)
                  else
                    @attrs & ~(1u64 << prop.value.trailing_zeros_count)
                  end

      result = Style.new
      result.copy_from(
        @props | prop, @value, new_attrs,
        @fg_color, @bg_color,
        @width, @height, @max_width, @max_height,
        @align_horizontal, @align_vertical,
        @padding_top, @padding_right, @padding_bottom, @padding_left,
        @margin_top, @margin_right, @margin_bottom, @margin_left, @margin_bg_color,
        @border_style,
        @border_top_fg_color, @border_right_fg_color, @border_bottom_fg_color, @border_left_fg_color,
        @border_blend_fg_color, @border_foreground_blend_offset,
        @border_top_bg_color, @border_right_bg_color, @border_bottom_bg_color, @border_left_bg_color,
        @tab_width, @transform,
        @padding_char, @margin_char,
        @hyperlink_url, @hyperlink_params,
        @underline_style, @underline_color,
        @style_renderer
      )
      result
    end

    private def set_bool_internal(prop : Props, v : Bool) : Nil
      # Modify self in place (for internal use only)
      if v
        @attrs |= (1u64 << prop.value.trailing_zeros_count)
      else
        @attrs &= ~(1u64 << prop.value.trailing_zeros_count)
      end
      @props |= prop
    end

    private def set_int_internal(prop : Props, value : Int32, & : Int32 ->) : Nil
      # Modify self in place (for internal use only)
      actual_value = yield value

      # Set the appropriate instance variable based on prop
      case prop
      when Props::Width
        @width = actual_value
      when Props::Height
        @height = actual_value
      when Props::MaxWidth
        @max_width = actual_value
      when Props::MaxHeight
        @max_height = actual_value
      when Props::PaddingTop
        @padding_top = actual_value
      when Props::PaddingRight
        @padding_right = actual_value
      when Props::PaddingBottom
        @padding_bottom = actual_value
      when Props::PaddingLeft
        @padding_left = actual_value
      when Props::MarginTop
        @margin_top = actual_value
      when Props::MarginRight
        @margin_right = actual_value
      when Props::MarginBottom
        @margin_bottom = actual_value
      when Props::MarginLeft
        @margin_left = actual_value
      when Props::TabWidth
        @tab_width = actual_value
      when Props::BorderForegroundBlendOffset
        @border_foreground_blend_offset = actual_value
      end

      @props |= prop
    end

    def get_bool(prop : Props) : Bool
      (@attrs & (1u64 << prop.value.trailing_zeros_count)) != 0
    end

    def set?(prop : Props) : Bool
      (@props & prop) != Props::None
    end

    private def unset(prop : Props) : Style
      @props &= ~prop
      bit = prop.value.trailing_zeros_count
      if bit < 64
        @attrs &= ~(1u64 << bit)
      end
      self
    end

    private def inherit_bool(prop : Props, other : Style)
      if other.set?(prop)
        set_bool_internal(prop, other.get_bool(prop))
      end
    end

    private def inherit_border_color(prop : Props, other : Style, color : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil, &block : (Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil) ->)
      if !set?(prop) && other.set?(prop)
        block.call(color)
        @props |= prop
      end
    end

    private def which_sides_color(*colors : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor) : {Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil, Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil, Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil, Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil, Bool}
      arr = colors.to_a
      case arr.size
      when 1
        top = arr[0]
        bottom = arr[0]
        left = arr[0]
        right = arr[0]
        {top, right, bottom, left, true}
      when 2
        top = arr[0]
        bottom = arr[0]
        left = arr[1]
        right = arr[1]
        {top, right, bottom, left, true}
      when 3
        top = arr[0]
        left = arr[1]
        right = arr[1]
        bottom = arr[2]
        {top, right, bottom, left, true}
      when 4
        top = arr[0]
        right = arr[1]
        bottom = arr[2]
        left = arr[3]
        {top, right, bottom, left, true}
      else
        {nil, nil, nil, nil, false}
      end
    end

    private def underline_style_code : String?
      return nil unless set?(Props::UnderlineStyle)

      case @underline_style
      when UnderlineStyle::Double
        "4:2"
      when UnderlineStyle::Curly
        "4:3"
      when UnderlineStyle::Dotted
        "4:4"
      when UnderlineStyle::Dashed
        "4:5"
      else
        nil
      end
    end

    private def implicit_borders? : Bool
      set?(Props::BorderStyle) &&
        !set?(Props::BorderTop) &&
        !set?(Props::BorderRight) &&
        !set?(Props::BorderBottom) &&
        !set?(Props::BorderLeft)
    end

    private def resolve_color(c : Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | Nil) : Color?
      case c
      when Color
        apply_color_profile(c)
      when AdaptiveColor, CompleteColor, CompleteAdaptiveColor
        # Go parity: compat colours satisfy color.Color through RGBA, so the
        # renderer writes their resolved 16-bit channels as a truecolor SGR
        # instead of keeping the palette kind of the colour they pick.
        rgba_to_color(c.rgba)
      when NoColor
        nil
      else
        nil
      end
    end

    # Expands a compat colour's 16-bit channels back into an RGB colour.
    private def rgba_to_color(rgba : {UInt32, UInt32, UInt32, UInt32}) : Color
      r, g, b, _a = rgba
      Color.rgb((r >> 8).to_i, (g >> 8).to_i, (b >> 8).to_i)
    end

    # Go parity: compat/color.go CompleteColor.RGBA switches on the compat
    # `Profile` global, which is the detected terminal profile, not a
    # per-style render-time setting.
    private def apply_color_profile(color : Color) : Color?
      profile = @style_renderer.color_profile
      return nil if profile == ColorProfile::ASCII

      # Delegate to the shard's Profile#convert, which is a direct port of
      # x/ansi's Convert256/Convert16 — the same path Go's colorprofile writer
      # uses. That keeps the render-time profile and the writer consistent.
      converted = profile.convert(to_palette_color(color))
      return nil unless converted

      from_palette_color(converted)
    end

    private def to_palette_color(color : Color) : Ansi::PaletteColor
      case color.type
      in Color::Type::Named
        Ansi::BasicColor.new(color.value.as(Int32).clamp(0, 15).to_u8)
      in Color::Type::Indexed
        Ansi::IndexedColor.new(color.value.as(Int32).clamp(0, 255).to_u8)
      in Color::Type::RGB
        r, g, b = color.value.as(Tuple(Int32, Int32, Int32))
        Ansi::RGBColor.new(r.clamp(0, 255).to_u8, g.clamp(0, 255).to_u8, b.clamp(0, 255).to_u8)
      end
    end

    private def from_palette_color(color : Ansi::PaletteColor) : Color?
      case color
      when Ansi::BasicColor
        Color.new(Color::Type::Named, color.value.to_i)
      when Ansi::IndexedColor
        Color.indexed(color.value.to_i)
      when Ansi::RGBColor
        Color.rgb(color.r.to_i, color.g.to_i, color.b.to_i)
      when Ansi::TrueColor
        r, g, b = Ansi.hex_to_rgb(color.value)
        Color.rgb(r, g, b)
      else
        nil
      end
    end

    # Go parity (v2.1.1): isSpaceSequence reports whether a grapheme consists
    # solely of whitespace runes.
    private def space_sequence?(seq : String) : Bool
      return false if seq.empty?
      seq.each_char { |char| return false unless char.whitespace? }
      true
    end

    # Go parity: get.go isBorderStyleSetWithoutSides.
    private def border_style_set_without_sides? : Bool
      border = @border_style
      return false if border.top.empty? && border.bottom.empty? && border.left.empty? && border.right.empty?

      !(set?(Props::BorderTop) || set?(Props::BorderRight) || set?(Props::BorderBottom) || set?(Props::BorderLeft))
    end

    # Go parity: set.go whichSidesInt.
    private def which_sides_int(values : Array(Int32)) : Tuple(Int32, Int32, Int32, Int32, Bool)
      case values.size
      when 1
        {values[0], values[0], values[0], values[0], true}
      when 2
        {values[0], values[1], values[0], values[1], true}
      when 3
        {values[0], values[1], values[2], values[1], true}
      when 4
        {values[0], values[1], values[2], values[3], true}
      else
        {0, 0, 0, 0, false}
      end
    end

    private def which_sides_bool(sides : Array(Bool)) : Tuple(Bool, Bool, Bool, Bool)
      case sides.size
      when 0
        {true, true, true, true}
      when 1
        v = sides[0]
        {v, v, v, v}
      when 2
        {sides[0], sides[1], sides[0], sides[1]}
      when 3
        {sides[0], sides[1], sides[2], sides[1]}
      else
        {sides[0], sides[1], sides[2], sides[3]}
      end
    end

    private def maybe_convert_tabs(str : String) : String
      return str if @tab_width == NO_TAB_CONVERSION
      return str.gsub("\t", "") if @tab_width == 0
      str.gsub("\t", " " * @tab_width)
    end

    protected def self.word_wrap_cached(str : String, width : Int32) : String
      return str if width <= 0

      key = {str, width}
      cached = @@wrap_cache_lock.synchronize { @@wrap_cache[key]? }
      return cached if cached

      wrapped = word_wrap_uncached(str, width)

      @@wrap_cache_lock.synchronize do
        unless @@wrap_cache.has_key?(key)
          @@wrap_cache[key] = wrapped
          @@wrap_cache_order << key
          if @@wrap_cache_order.size > WRAP_CACHE_MAX
            evicted = @@wrap_cache_order.shift
            @@wrap_cache.delete(evicted)
          end
        end
      end

      wrapped
    end

    protected def self.word_wrap_uncached(str : String, width : Int32) : String
      return str if width <= 0
      # Go parity: lipgloss.Wrap is ansi.Wrap piped through the WrapWriter.
      Lipgloss.wrap(str, width)
    end

    # Go parity: align.go#alignTextHorizontal. Every line is padded to
    # max(widest line, width) - including empty lines, which is how Go fills
    # the bare newlines left by vertical padding, height and top/bottom
    # margins. The added spaces are wrapped in the whitespace pen when one is
    # active (`teWhitespace` in Go: reverse plus, depending on
    # color_whitespace/style_whitespace, the colours).
    private def align_text_horizontal(str : String, pos : Position, width : Int32,
                                      whitespace_open : String = "", whitespace_close : String = "") : String
      lines, widest = Lipgloss.get_lines(str)
      target = Math.max(widest, width)

      style_spaces = ->(count : Int32) do
        spaces = " " * count
        whitespace_open.empty? ? spaces : "#{whitespace_open}#{spaces}#{whitespace_close}"
      end

      lines.map do |line|
        short_amount = target - Text.width(line)
        next line if short_amount <= 0

        case pos
        when Position::Right
          style_spaces.call(short_amount) + line
        when Position::Center
          # Go puts the remainder on the right and styles each side separately.
          left = short_amount // 2
          right = left + short_amount % 2
          style_spaces.call(left) + line + style_spaces.call(right)
        else # Left
          line + style_spaces.call(short_amount)
        end
      end.join('\n')
    end

    private def align_text_vertical(str : String, pos : Position, height : Int32) : String
      lines = str.split('\n')
      gap = height - lines.size

      return str if gap <= 0
      empty_line = ""

      case pos
      when Position::Bottom
        Array.new(gap, empty_line).concat(lines).join('\n')
      when Position::Center
        top = gap // 2
        bottom = gap - top
        (Array.new(top, empty_line) + lines + Array.new(bottom, empty_line)).join('\n')
      else # Top
        lines.concat(Array.new(gap, empty_line)).join('\n')
      end
    end

    private def apply_border(str : String) : String
      return str unless set?(Props::BorderStyle)

      has_top = border_top?
      has_right = border_right?
      has_bottom = border_bottom?
      has_left = border_left?

      # Go parity: a border style set without explicit sides shows all sides.
      if border_style_set_without_sides?
        has_top = true
        has_right = true
        has_bottom = true
        has_left = true
      end

      return str if !has_top && !has_right && !has_bottom && !has_left

      lines, content_width = Lipgloss.get_lines(str)

      border = @border_style

      # Go fills in a space for missing side glyphs and corners, then limits
      # corners to a single grapheme so blending indices line up per cell.
      left_glyph = has_left ? (border.left.empty? ? " " : border.left) : ""
      right_glyph = has_right ? (border.right.empty? ? " " : border.right) : ""

      top_left = Lipgloss.get_first_rune_as_string(has_left ? (border.top_left.empty? ? " " : border.top_left) : "")
      top_right = Lipgloss.get_first_rune_as_string(has_right ? (border.top_right.empty? ? " " : border.top_right) : "")
      bottom_left = Lipgloss.get_first_rune_as_string(has_left ? (border.bottom_left.empty? ? " " : border.bottom_left) : "")
      bottom_right = Lipgloss.get_first_rune_as_string(has_right ? (border.bottom_right.empty? ? " " : border.bottom_right) : "")

      # The render width includes the side borders, matching Go's applyBorder.
      width = content_width
      width += max_glyph_width(left_glyph) if has_left
      width += max_glyph_width(right_glyph) if has_right

      top_bg = resolve_color(@border_top_bg_color)
      right_bg = resolve_color(@border_right_bg_color)
      bottom_bg = resolve_color(@border_bottom_bg_color)
      left_bg = resolve_color(@border_left_bg_color)

      blend = border_blend(width, lines.size)

      unless blend
        top_fg = resolve_color(@border_top_fg_color)
        right_fg = resolve_color(@border_right_fg_color)
        bottom_fg = resolve_color(@border_bottom_fg_color)
        left_fg = resolve_color(@border_left_fg_color)
      end

      result = [] of String

      # Top border
      if has_top
        top_edge = render_horizontal_edge(top_left, border.top, top_right, width)
        result << if blend
          style_border_blend(top_edge, blend.top_gradient, top_bg)
        else
          style_border(top_edge, top_fg, top_bg)
        end
      end

      # Content with side borders
      left_runes = left_glyph.chars
      right_runes = right_glyph.chars

      lines.each_with_index do |line, index|
        bordered_line = ""
        if has_left
          glyph = left_runes[index % left_runes.size].to_s
          bordered_line += if blend
                             style_border_blend(glyph, [blend.left_gradient[index]], left_bg)
                           else
                             style_border(glyph, left_fg, left_bg)
                           end
        end

        bordered_line += line
        # Pad line to width
        line_gap = content_width - Text.width(line)
        bordered_line += " " * line_gap if line_gap > 0

        if has_right
          glyph = right_runes[index % right_runes.size].to_s
          bordered_line += if blend
                             style_border_blend(glyph, [blend.right_gradient[index]], right_bg)
                           else
                             style_border(glyph, right_fg, right_bg)
                           end
        end
        result << bordered_line
      end

      # Bottom border
      if has_bottom
        bottom_edge = render_horizontal_edge(bottom_left, border.bottom, bottom_right, width)
        result << if blend
          style_border_blend(bottom_edge, blend.bottom_gradient, bottom_bg)
        else
          style_border(bottom_edge, bottom_fg, bottom_bg)
        end
      end

      result.join('\n')
    end

    # Go's maxRuneWidth: widest grapheme, so a multi-rune side still costs one cell.
    private def max_glyph_width(str : String) : Int32
      width = 0
      str.each_grapheme do |grapheme|
        glyph_width = Text.width(grapheme.to_s)
        width = glyph_width if glyph_width > width
      end
      width
    end

    # Builds the per-edge gradient used by border foreground blending.
    private def border_blend(width : Int32, height : Int32) : BorderBlend?
      colors = resolved_border_blend_colors
      return nil if colors.empty?

      gradient = Lipgloss.blend1d((height + width + 2) * 2, colors.map { |color| color.as(Color | RGBAColor | Nil) })
      return nil unless gradient

      offset = @border_foreground_blend_offset
      if offset != 0 && !gradient.empty?
        shift = -offset % gradient.size
        shift += gradient.size if shift < 0
        gradient = gradient[shift..] + gradient[0, shift] unless shift.zero?
      end

      top_size = width + 2
      position = 0

      top = gradient[position, top_size] || [] of Color
      position += top_size
      right = gradient[position, height] || [] of Color
      position += height
      bottom = gradient[position, top_size] || [] of Color
      position += top_size
      left = gradient[position, height] || [] of Color

      # Bottom and left gradients are drawn in reverse order.
      BorderBlend.new(top, right, bottom.reverse, left.reverse)
    end

    # Resolves the configured blend stops. Go's noColor is transparent black made
    # opaque by ensureNotTransparent, so mirror that instead of dropping the stop.
    private def resolved_border_blend_colors : Array(Color)
      colors = @border_blend_fg_color
      return [] of Color unless colors

      colors.compact_map do |color|
        if color.is_a?(NoColor)
          Color.new(Color::Type::RGB, {0, 0, 0})
        else
          resolve_color(color)
        end
      end
    end

    # Renders the horizontal (top or bottom) portion of a border.
    private def render_horizontal_edge(left : String, middle : String, right : String, width : Int32) : String
      middle = " " if middle.empty?

      left_width = Text.width(left)
      right_width = Text.width(right)

      runes = middle.chars
      index = 0

      String.build do |io|
        io << left
        drawn = 0
        limit = width - left_width - right_width
        while drawn < limit && !runes.empty?
          rune = runes[index]
          io << rune
          # Go parity (v2.1.1): a zero-width border rune still advances the
          # loop, or a combining-only middle would spin forever.
          rune_width = Text.width(rune.to_s)
          drawn += rune_width < 1 ? 1 : rune_width
          index += 1
          index = 0 if index >= runes.size
        end
        io << right
      end
    end

    # Applies foreground and background styling to a border, using blending.
    private def style_border_blend(border : String, fg : Array(Color), bg : Color?) : String
      String.build do |io|
        index = 0
        Ansi.each_grapheme_cluster(border) do |grapheme, _width|
          codes = [] of Int32
          color = fg[index]?
          codes.concat(color.foreground_codes) if color
          codes.concat(bg.background_codes) if bg
          io << "\e[#{codes.join(';')}m" unless codes.empty?
          io << grapheme
          index += 1
        end
        io << "\e[m"
      end
    end

    private def style_border(str : String, fg : Color?, bg : Color?) : String
      return str if fg.nil? && bg.nil?

      codes = [] of Int32
      codes.concat(fg.foreground_codes) if fg
      codes.concat(bg.background_codes) if bg

      "\e[#{codes.join(';')}m#{str}\e[m"
    end

    private def apply_margins(str : String) : String
      return str if @margin_top == 0 && @margin_right == 0 && @margin_bottom == 0 && @margin_left == 0

      # Horizontal margins use the margin character.
      if @margin_left > 0 || @margin_right > 0
        margin_char = @margin_char.to_s
        left_margin = style_margin_spaces(margin_char * @margin_left)
        right_margin = style_margin_spaces(margin_char * @margin_right)
        str = Lipgloss.pad_left(str, @margin_left, left_margin)
        str = Lipgloss.pad_right(str, @margin_right, right_margin)
      end

      # Vertical margins style the whole block, newlines included (Go wraps
      # `spaces+"\n"` and `"\n"+spaces` with the margin style).
      if @margin_top > 0 || @margin_bottom > 0
        _lines, width = Lipgloss.get_lines(str)
        spaces = " " * width
        # Each margin line is styled on its own so the reset lands before the
        # newline (Go v2.1.1, lipgloss#115).
        if @margin_top > 0
          line = style_margin_block(spaces)
          str = (line + "\n") * @margin_top + str
        end
        if @margin_bottom > 0
          line = style_margin_block(spaces)
          str = str + ("\n" + line) * @margin_bottom
        end
      end

      str
    end

    private def style_margin_block(block : String) : String
      bg = resolve_color(@margin_bg_color)
      return block unless bg

      codes = bg.background_codes
      return block if codes.empty?

      "\e[#{codes.join(';')}m#{block}\e[m"
    end

    private def style_margin_spaces(spaces : String) : String
      bg = resolve_color(@margin_bg_color)
      return spaces unless bg

      codes = bg.background_codes
      return spaces if codes.empty?

      "\e[#{codes.join(';')}m#{spaces}\e[m"
    end

    private def truncate_ansi(str : String, width : Int32) : String
      Text.truncate(str, width)
    end
  end

  # Place content within a box of given dimensions
  alias WhitespaceOption = Proc(Whitespace, Nil)

  class Whitespace
    property chars : String
    property style_proc : Proc(String, String)

    def initialize
      @chars = " "
      @style_proc = ->(value : String) { value }
    end

    def render(width : Int32) : String
      return "" if width <= 0

      chars = @chars.empty? ? " " : @chars
      graphemes = chars.each_grapheme.map(&.to_s).to_a
      graphemes = [" "] if graphemes.empty?

      rendered = String.build do |io|
        current = 0
        index = 0
        while current < width
          glyph = graphemes[index]
          glyph_width = Text.width(glyph)
          glyph_width = 1 if glyph_width <= 0
          break if current + glyph_width > width
          io << glyph
          current += glyph_width
          index = (index + 1) % graphemes.size
        end

        short = width - current
        io << (" " * short) if short > 0
      end

      @style_proc.call(rendered)
    end
  end

  def self.with_whitespace_style(style : Style) : WhitespaceOption
    ->(whitespace : Whitespace) { whitespace.style_proc = ->(value : String) { style.render(value) } }
  end

  def self.with_whitespace_chars(chars : String) : WhitespaceOption
    ->(whitespace : Whitespace) { whitespace.chars = chars }
  end

  private def self.new_whitespace(opts : Array(WhitespaceOption)) : Whitespace
    whitespace = Whitespace.new
    opts.each(&.call(whitespace))
    whitespace
  end

  # Go parity: position.go `Position.value()` (clamped 0..1 ratio).
  def self.position_value(pos : Position) : Float64
    case pos
    when Position::Left, Position::Top
      0.0
    when Position::Center
      0.5
    else
      1.0
    end
  end

  def self.position_value(pos : Float64) : Float64
    Math.max(0.0, Math.min(1.0, pos))
  end

  private def self.place_horizontal_with_value(width : Int32, pos_value : Float64, content : String, opts : Array(WhitespaceOption)) : String
    lines = content.split('\n')
    content_width = lines.max_of? { |line| Text.width(line) } || 0
    gap = width - content_width
    return content if gap <= 0

    whitespace = new_whitespace(opts)
    lines.map do |line|
      short = Math.max(0, content_width - Text.width(line))
      if pos_value == 0.0
        line + whitespace.render(gap + short)
      elsif pos_value == 1.0
        whitespace.render(gap + short) + line
      else
        total_gap = gap + short
        split = round_half_up(total_gap.to_f * pos_value)
        left = total_gap - split
        right = total_gap - left
        whitespace.render(left) + line + whitespace.render(right)
      end
    end.join('\n')
  end

  private def self.place_vertical_with_value(height : Int32, pos_value : Float64, content : String, opts : Array(WhitespaceOption)) : String
    content_height = content.count('\n') + 1
    gap = height - content_height
    return content if gap <= 0

    lines = content.split('\n')
    width = lines.max_of? { |line| Text.width(line) } || 0
    whitespace = new_whitespace(opts)
    empty_line = whitespace.render(width)

    if pos_value == 0.0
      content + "\n" + Array.new(gap, empty_line).join('\n')
    elsif pos_value == 1.0
      Array.new(gap, empty_line).join('\n') + "\n" + content
    else
      split = round_half_up(gap.to_f * pos_value)
      top = gap - split
      bottom = gap - top
      String.build do |io|
        if top > 0
          io << Array.new(top, empty_line).join('\n')
          io << '\n'
        end
        io << content
        if bottom > 0
          io << '\n'
          io << Array.new(bottom, empty_line).join('\n')
        end
      end
    end
  end

  # Go allows omitting whitespace options; a typed splat cannot be empty here,
  # so explicit arities forward with no options.
  def self.place(width : Int32, height : Int32, h_pos : Position, v_pos : Position, content : String) : String
    place_vertical_with_value(
      height,
      position_value(v_pos),
      place_horizontal_with_value(width, position_value(h_pos), content, [] of WhitespaceOption),
      [] of WhitespaceOption
    )
  end

  def self.place(width : Int32, height : Int32, h_pos : Float64, v_pos : Float64, content : String) : String
    place_vertical_with_value(
      height,
      position_value(v_pos),
      place_horizontal_with_value(width, position_value(h_pos), content, [] of WhitespaceOption),
      [] of WhitespaceOption
    )
  end

  def self.place(width : Int32, height : Int32, h_pos : Position, v_pos : Position, content : String, *opts : WhitespaceOption) : String
    place_vertical(height, v_pos, place_horizontal(width, h_pos, content, *opts), *opts)
  end

  def self.place(width : Int32, height : Int32, h_pos : Float64, v_pos : Float64, content : String, *opts : WhitespaceOption) : String
    place_vertical(height, v_pos, place_horizontal(width, h_pos, content, *opts), *opts)
  end

  def self.place_horizontal(width : Int32, pos : Position, content : String) : String
    place_horizontal_with_value(width, position_value(pos), content, [] of WhitespaceOption)
  end

  def self.place_horizontal(width : Int32, pos : Float64, content : String) : String
    place_horizontal_with_value(width, position_value(pos), content, [] of WhitespaceOption)
  end

  def self.place_horizontal(width : Int32, pos : Position, content : String, *opts : WhitespaceOption) : String
    place_horizontal_with_value(width, position_value(pos), content, opts.to_a)
  end

  def self.place_horizontal(width : Int32, pos : Float64, content : String, *opts : WhitespaceOption) : String
    place_horizontal_with_value(width, position_value(pos), content, opts.to_a)
  end

  def self.place_vertical(height : Int32, pos : Position, content : String) : String
    place_vertical_with_value(height, position_value(pos), content, [] of WhitespaceOption)
  end

  def self.place_vertical(height : Int32, pos : Float64, content : String) : String
    place_vertical_with_value(height, position_value(pos), content, [] of WhitespaceOption)
  end

  def self.place_vertical(height : Int32, pos : Position, content : String, *opts : WhitespaceOption) : String
    place_vertical_with_value(height, position_value(pos), content, opts.to_a)
  end

  def self.place_vertical(height : Int32, pos : Float64, content : String, *opts : WhitespaceOption) : String
    place_vertical_with_value(height, position_value(pos), content, opts.to_a)
  end

  # Measure width of rendered string (max line width)
  def self.width(str : String) : Int32
    return 0 if str.empty?
    str.split('\n').max_of? { |line| Text.width(line) } || 0
  end

  # Measure height of rendered string (line count)
  def self.height(str : String) : Int32
    str.split('\n').size
  end

  # Get both width and height
  def self.size(str : String) : Tuple(Int32, Int32)
    lines = str.split('\n')
    max_line_width = lines.max_of? { |line| Text.width(line) } || 0
    {max_line_width, lines.size}
  end

  # Create a new style (convenience)
  def self.new_style : Style
    Style.new
  end
end
