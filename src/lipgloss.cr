require "uniwidth"
require "textseg"
require "ultraviolet"

require "./view"
require "./color_profile"
require "./renderer"
require "./geometry"
require "./canvas"
require "./layer"
require "./style"
require "./join"
require "./range"
require "./style_table"
require "./wrap"
require "./writer"
require "./query"
require "./compat/color"
require "./lipgloss/tree"
require "./lipgloss/list"

module Lipgloss
  VERSION = "2.0.0"

  # Non-breaking space rune.
  NBSP = '\u00A0'

  # Underline style constants (re-exported from Ansi::Style)
  UnderlineNone   = Ansi::Style::UnderlineNone
  UnderlineSingle = Ansi::Style::UnderlineSingle
  UnderlineDouble = Ansi::Style::UnderlineDouble
  UnderlineCurly  = Ansi::Style::UnderlineCurly
  UnderlineDotted = Ansi::Style::UnderlineDotted
  UnderlineDashed = Ansi::Style::UnderlineDashed

  # Underline style type alias
  alias Underline = Ansi::Style::Underline

  # ANSI color type alias (indexed color)
  alias ANSIColor = Int32

  # RGB color struct (no alpha)
  struct RGBColor
    # Go parity: color.go shift const used by RGBColor.RGBA.
    SHIFT = 8

    getter r : UInt8
    getter g : UInt8
    getter b : UInt8

    def initialize(@r : UInt8, @g : UInt8, @b : UInt8)
    end

    # Go parity: color.go RGBColor.RGBA (16-bit channels).
    def rgba : {UInt32, UInt32, UInt32, UInt32}
      {@r.to_u32 << SHIFT, @g.to_u32 << SHIFT, @b.to_u32 << SHIFT, 0xFFFF_u32}
    end
  end

  struct RGBAColor
    getter r : UInt8
    getter g : UInt8
    getter b : UInt8
    getter a : UInt8

    def initialize(@r : UInt8, @g : UInt8, @b : UInt8, @a : UInt8 = 255_u8)
    end

    # Converts RGBAColor to Color (drops alpha channel)
    def to_color : Color
      Color.rgb(r.to_i32, g.to_i32, b.to_i32)
    end
  end

  # Gets the first UTF-8 rune from a string.
  def self.get_first_rune_as_string(str : String) : String
    return "" if str.empty?
    str[0].to_s
  end

  def self.parse_hex?(hex : String) : RGBAColor?
    return nil if hex.empty? || hex[0] != '#'

    parse_nibble = ->(byte : UInt8) : Int32? do
      case byte
      when '0'.ord.to_u8..'9'.ord.to_u8
        byte.to_i - '0'.ord
      when 'a'.ord.to_u8..'f'.ord.to_u8
        byte.to_i - 'a'.ord + 10
      when 'A'.ord.to_u8..'F'.ord.to_u8
        byte.to_i - 'A'.ord + 10
      else
        nil
      end
    end

    bytes = hex.to_slice
    case bytes.size
    when 7
      r_hi = parse_nibble.call(bytes[1]); return nil unless r_hi
      r_lo = parse_nibble.call(bytes[2]); return nil unless r_lo
      g_hi = parse_nibble.call(bytes[3]); return nil unless g_hi
      g_lo = parse_nibble.call(bytes[4]); return nil unless g_lo
      b_hi = parse_nibble.call(bytes[5]); return nil unless b_hi
      b_lo = parse_nibble.call(bytes[6]); return nil unless b_lo
      r = ((r_hi << 4) + r_lo).to_u8
      g = ((g_hi << 4) + g_lo).to_u8
      b = ((b_hi << 4) + b_lo).to_u8
      RGBAColor.new(r, g, b)
    when 4
      r = parse_nibble.call(bytes[1]); return nil unless r
      g = parse_nibble.call(bytes[2]); return nil unless g
      b = parse_nibble.call(bytes[3]); return nil unless b
      RGBAColor.new((r * 17).to_u8, (g * 17).to_u8, (b * 17).to_u8)
    else
      nil
    end
  end

  def self.color(spec : String) : Color | NoColor
    if spec.starts_with?('#')
      parsed = parse_hex?(spec)
      return NoColor.new unless parsed
      return Color.rgb(parsed.r, parsed.g, parsed.b)
    end

    parsed = spec.to_i?
    return NoColor.new unless parsed

    numeric = parsed.abs
    if numeric < 16
      Color.new(Color::Type::Named, numeric)
    elsif numeric < 256
      Color.indexed(numeric)
    else
      r = (numeric >> 16) & 0xFF
      g = (numeric >> 8) & 0xFF
      b = numeric & 0xFF
      Color.rgb(r, g, b)
    end
  end

  def self.alpha(color : Color | RGBAColor | Nil, alpha : Float64) : RGBAColor?
    return nil if color.nil?
    r, g, b, _a = to_rgba(color)
    alpha_u8 = (clamp(alpha, 0.0, 1.0) * 255.0).to_i.clamp(0, 255).to_u8
    RGBAColor.new(r.to_u8, g.to_u8, b.to_u8, alpha_u8)
  end

  def self.complementary(color : Color | RGBAColor | Nil) : RGBAColor?
    return nil if color.nil?
    r, g, b, a = to_rgba(color)
    a = 255 if a == 0

    hue, saturation, value = rgb_to_hsv(r, g, b)
    hue += 180.0
    hue -= 360.0 if hue >= 360.0
    nr, ng, nb = hsv_to_rgb(hue, saturation, value)
    RGBAColor.new(nr.to_u8, ng.to_u8, nb.to_u8, a.to_u8)
  end

  def self.darken(color : Color | RGBAColor | Nil, percent : Float64) : RGBAColor?
    return nil if color.nil?
    r, g, b, a = to_rgba(color)
    mult = 1.0 - clamp(percent, 0.0, 1.0)
    RGBAColor.new(
      (r * mult).to_i.clamp(0, 255).to_u8,
      (g * mult).to_i.clamp(0, 255).to_u8,
      (b * mult).to_i.clamp(0, 255).to_u8,
      a.clamp(0, 255).to_u8
    )
  end

  def self.lighten(color : Color | RGBAColor | Nil, percent : Float64) : RGBAColor?
    return nil if color.nil?
    r, g, b, a = to_rgba(color)
    add = 255.0 * clamp(percent, 0.0, 1.0)
    RGBAColor.new(
      [255.0, r + add].min.to_i.to_u8,
      [255.0, g + add].min.to_i.to_u8,
      [255.0, b + add].min.to_i.to_u8,
      a.clamp(0, 255).to_u8
    )
  end

  # CompleteFunc is a function that returns the appropriate color based on the
  # given color profile.
  #
  # Example usage:
  #   p = Colorprofile.detect(io, ENV.to_a)
  #   complete = Lipgloss.complete(p)
  #   color = complete.call(
  #     Lipgloss.color("1"),     # ANSI
  #     Lipgloss.color("124"),   # ANSI256
  #     Lipgloss.color("#ff34ac") # TrueColor
  #   )
  alias CompleteFunc = Proc((Color | NoColor)?, (Color | NoColor)?, (Color | NoColor)?, (Color | NoColor)?)
  alias LightDarkColor = Color | RGBAColor | NoColor | Nil
  alias LightDarkFunc = Proc(LightDarkColor, LightDarkColor, LightDarkColor)

  # Go parity: style colour setters take any `color.Color`. That surface covers
  # the palette and compat kinds the renderer keeps as-is, plus `RGBAColor`
  # (what `Lighten`/`Darken` return and what `LightDark` can pick) and an
  # explicit nil (`Foreground(nil)` sets the property without a colour).
  alias StyleColor = Color | AdaptiveColor | CompleteColor | CompleteAdaptiveColor | NoColor | RGBAColor | Nil

  # Complete returns a function that will return the appropriate color based on
  # the given color profile.
  #
  # Example usage:
  #   p = Colorprofile.detect(io, ENV.to_a)
  #   complete = Lipgloss.complete(p)
  #   color = complete.call(
  #     Lipgloss.color("1"),     # ANSI
  #     Lipgloss.color("124"),   # ANSI256
  #     Lipgloss.color("#ff34ac") # TrueColor
  #   )
  def self.complete(profile : Colorprofile::Profile) : CompleteFunc
    ->(ansi : (Color | NoColor)?, ansi256 : (Color | NoColor)?, truecolor : (Color | NoColor)?) do
      case profile
      when Colorprofile::Profile::ANSI
        ansi
      when Colorprofile::Profile::ANSI256
        ansi256
      when Colorprofile::Profile::TrueColor
        truecolor
      else
        nil
      end
    end
  end

  private def self.to_rgba(color : Color | RGBAColor) : {Int32, Int32, Int32, Int32}
    case color
    when Color
      r, g, b = color.to_rgb
      {r, g, b, 255}
    else
      {color.r.to_i, color.g.to_i, color.b.to_i, color.a.to_i}
    end
  end

  private def self.clamp(value : Float64, low : Float64, high : Float64) : Float64
    [high, [low, value].max].min
  end

  private def self.rgb_to_hsv(r : Int32, g : Int32, b : Int32) : {Float64, Float64, Float64}
    rf = r / 255.0
    gf = g / 255.0
    bf = b / 255.0

    c_max = [rf, gf, bf].max
    c_min = [rf, gf, bf].min
    delta = c_max - c_min

    hue =
      if delta == 0.0
        0.0
      elsif c_max == rf
        60.0 * (((gf - bf) / delta) % 6.0)
      elsif c_max == gf
        60.0 * (((bf - rf) / delta) + 2.0)
      else
        60.0 * (((rf - gf) / delta) + 4.0)
      end
    hue += 360.0 if hue < 0.0

    saturation = c_max == 0.0 ? 0.0 : delta / c_max
    {hue, saturation, c_max}
  end

  private def self.hsv_to_rgb(hue : Float64, saturation : Float64, value : Float64) : {Int32, Int32, Int32}
    c = value * saturation
    x = c * (1.0 - (((hue / 60.0) % 2.0) - 1.0).abs)
    m = value - c

    rp, gp, bp =
      case hue
      when 0.0...60.0
        {c, x, 0.0}
      when 60.0...120.0
        {x, c, 0.0}
      when 120.0...180.0
        {0.0, c, x}
      when 180.0...240.0
        {0.0, x, c}
      when 240.0...300.0
        {x, 0.0, c}
      else
        {c, 0.0, x}
      end

    {
      ((rp + m) * 255.0).round.to_i.clamp(0, 255),
      ((gp + m) * 255.0).round.to_i.clamp(0, 255),
      ((bp + m) * 255.0).round.to_i.clamp(0, 255),
    }
  end

  private struct LabColor
    getter l : Float64
    getter a : Float64
    getter b : Float64

    def initialize(@l : Float64, @a : Float64, @b : Float64)
    end
  end

  def self.blend1d(steps : Int32, *stops : Color | RGBAColor | Nil) : Array(Color)?
    blend1d(steps, stops.to_a)
  end

  def self.blend1d(steps : Int32, stops : Array(Color | RGBAColor | Nil)) : Array(Color)?
    safe_steps = [steps, 0].max
    compact_stops = normalize_stops(stops)
    return nil if compact_stops.empty?

    if safe_steps <= compact_stops.size
      return compact_stops.first(safe_steps).map { |rgba| rgba_to_color(rgba) }
    end

    if compact_stops.size == 1
      single = rgba_to_color(compact_stops[0])
      return Array.new(safe_steps, single)
    end

    blended_rgba = blend1d_from_colors(safe_steps, compact_stops)
    return nil unless blended_rgba

    blended_rgba.map { |rgba| rgba_to_color(rgba) }
  end

  def self.blend1d(steps : Int32) : Array(Color)?
    safe_steps = [steps, 0].max
    return [] of Color if safe_steps == 0
    nil
  end

  # Go parity: `Blend2D(width, height, angle, stops ...color.Color)` takes the
  # stops as a slice, so the port accepts both a splat and an array (blend1d has
  # the same pair).
  def self.blend2d(width : Int32, height : Int32, angle : Float64, *stops : Color | RGBAColor | Nil) : Array(Color)?
    blend2d(width, height, angle, stops.to_a)
  end

  def self.blend2d(width : Int32, height : Int32, angle : Float64, stops : Array(Color | RGBAColor | Nil)) : Array(Color)?
    safe_width = [width, 1].max
    safe_height = [height, 1].max

    compact_stops = normalize_stops(stops)
    return nil if compact_stops.empty?

    if compact_stops.size == 1
      single = rgba_to_color(compact_stops[0])
      return Array.new(safe_width * safe_height, single)
    end

    normalized_angle = angle % 360.0
    normalized_angle += 360.0 if normalized_angle < 0.0

    diagonal_gradient = blend1d_from_colors([safe_width, safe_height].max, compact_stops)
    return nil unless diagonal_gradient

    result = Array(Color).new(safe_width * safe_height)
    center_x = (safe_width - 1) / 2.0
    center_y = (safe_height - 1) / 2.0
    angle_radians = normalized_angle * Math::PI / 180.0
    cos_angle = Math.cos(angle_radians)
    sin_angle = Math.sin(angle_radians)
    diagonal_length = Math.sqrt((safe_width * safe_width + safe_height * safe_height).to_f)
    gradient_len = (diagonal_gradient.size - 1).to_f

    (0...safe_height).each do |row_index|
      dy = row_index.to_f - center_y
      (0...safe_width).each do |column_index|
        dx = column_index.to_f - center_x
        rotated_x = dx * cos_angle - dy * sin_angle
        gradient_pos = clamp((rotated_x + diagonal_length / 2.0) / diagonal_length, 0.0, 1.0)
        gradient_index = (gradient_pos * gradient_len).to_i
        gradient_index = diagonal_gradient.size - 1 if gradient_index >= diagonal_gradient.size
        result << rgba_to_color(diagonal_gradient[gradient_index])
      end
    end

    result
  end

  def self.blend2d(width : Int32, height : Int32, angle : Float64) : Array(Color)?
    nil
  end

  # Border constructor functions matching Go lipgloss API

  # NormalBorder returns a standard-type border with a normal weight and 90 degree corners.
  def self.normal_border : Border
    Border.normal
  end

  # RoundedBorder returns a border with rounded corners.
  def self.rounded_border : Border
    Border.rounded
  end

  # BlockBorder returns a border that takes the whole block.
  def self.block_border : Border
    Border.block
  end

  # OuterHalfBlockBorder returns a half-block border that sits outside the frame.
  def self.outer_half_block_border : Border
    Border.outer_half_block
  end

  # InnerHalfBlockBorder returns a half-block border that sits inside the frame.
  def self.inner_half_block_border : Border
    Border.inner_half_block
  end

  # ThickBorder returns a border that's thicker than the one returned by NormalBorder.
  def self.thick_border : Border
    Border.thick
  end

  # DoubleBorder returns a border comprised of two thin strokes.
  def self.double_border : Border
    Border.double
  end

  # HiddenBorder returns a border that renders as a series of single-cell spaces.
  # It's useful for cases when you want to remove a standard border but maintain layout positioning.
  def self.hidden_border : Border
    Border.hidden
  end

  # MarkdownBorder returns a table border in markdown style.
  # Make sure to disable top and bottom border for the best result. This will
  # ensure that the output is valid markdown.
  def self.markdown_border : Border
    Border.markdown
  end

  # ASCIIBorder returns a table border with ASCII characters.
  def self.ascii_border : Border
    Border.ascii
  end

  private def self.ensure_not_transparent(color : Color | RGBAColor) : RGBAColor
    rgba = to_rgba_color(color)
    return RGBAColor.new(rgba.r, rgba.g, rgba.b, 255_u8) if rgba.a == 0_u8
    rgba
  end

  private def self.normalize_stops(stops : Array(Color | RGBAColor | Nil)) : Array(RGBAColor)
    normalized = [] of RGBAColor
    stops.each do |stop_value|
      next if stop_value.nil?
      case stop_value
      when Color
        normalized << ensure_not_transparent(stop_value)
      when RGBAColor
        normalized << stop_value
      end
    end
    normalized
  end

  private def self.blend1d_from_colors(steps : Int32, stops : Array(RGBAColor)) : Array(RGBAColor)?
    return [] of RGBAColor if steps == 0
    return nil if stops.empty?

    if steps <= stops.size
      return stops.first(steps)
    end

    if stops.size == 1
      single = stops[0]
      return Array.new(steps, single)
    end

    lab_stops = stops.map { |stop| rgb_to_lab(*to_rgb_triplet(stop)) }
    segments = lab_stops.size - 1
    default_size = steps // segments
    remaining_steps = steps % segments
    blended = Array(RGBAColor).new(steps)

    (0...segments).each do |segment_index|
      from = lab_stops[segment_index]
      to = lab_stops[segment_index + 1]
      segment_size = default_size + (segment_index < remaining_steps ? 1 : 0)
      divisor = (segment_size - 1).to_f

      (0...segment_size).each do |step_index|
        blend_factor = segment_size > 1 ? step_index.to_f / divisor : 0.0
        l = from.l + (to.l - from.l) * blend_factor
        a = from.a + (to.a - from.a) * blend_factor
        b = from.b + (to.b - from.b) * blend_factor
        blended << lab_to_rgb(l, a, b)
      end
    end

    blended.first(steps)
  end

  private def self.to_rgb_triplet(color : RGBAColor) : {Float64, Float64, Float64}
    {color.r.to_f / 255.0, color.g.to_f / 255.0, color.b.to_f / 255.0}
  end

  private def self.to_rgba_color(color : Color | RGBAColor) : RGBAColor
    case color
    when Color
      r, g, b = color.to_rgb
      RGBAColor.new(r.to_u8, g.to_u8, b.to_u8, 255_u8)
    else
      color
    end
  end

  private def self.rgba_to_color(rgba : RGBAColor) : Color
    rgba.to_color
  end

  private def self.rgb_to_lab(r : Float64, g : Float64, b : Float64) : LabColor
    # Go parity: go-colorful v1.4.0 (the version pinned by vendor/lipgloss).
    # Its sRGB matrices carry more digits than the classic rounded ones, which
    # is enough to shift individual blend steps by 1/255, and it keeps L*a*b*
    # in the 0..1 range rather than 0..100.
    r_lin = srgb_to_linear(r)
    g_lin = srgb_to_linear(g)
    b_lin = srgb_to_linear(b)

    x = r_lin * 0.41239079926595948 + g_lin * 0.35758433938387796 + b_lin * 0.18048078840183429
    y = r_lin * 0.21263900587151036 + g_lin * 0.71516867876775593 + b_lin * 0.072192315360733715
    z = r_lin * 0.019330818715591851 + g_lin * 0.11919477979462599 + b_lin * 0.95053215224966058

    fx = lab_f(x / 0.95047)
    fy = lab_f(y / 1.00000)
    fz = lab_f(z / 1.08883)

    l = 1.16 * fy - 0.16
    a = 5.0 * (fx - fy)
    b_value = 2.0 * (fy - fz)
    LabColor.new(l, a, b_value)
  end

  private def self.lab_to_rgb(l : Float64, a : Float64, b : Float64) : RGBAColor
    l2 = (l + 0.16) / 1.16
    x = 0.95047 * lab_finv(l2 + a / 5.0)
    y = 1.00000 * lab_finv(l2)
    z = 1.08883 * lab_finv(l2 - b / 2.0)

    r_lin = 3.2409699419045214 * x - 1.5373831775700935 * y - 0.49861076029300328 * z
    g_lin = -0.96924363628087983 * x + 1.8759675015077207 * y + 0.041555057407175613 * z
    b_lin = 0.055630079696993609 * x - 0.20397695888897657 * y + 1.0569715142428786 * z

    r = linear_to_srgb(r_lin)
    g = linear_to_srgb(g_lin)
    b_value = linear_to_srgb(b_lin)

    RGBAColor.new(
      float_channel_to_u8(r),
      float_channel_to_u8(g),
      float_channel_to_u8(b_value),
      255_u8
    )
  end

  private def self.srgb_to_linear(value : Float64) : Float64
    if value <= 0.04045
      value / 12.92
    else
      ((value + 0.055) / 1.055) ** 2.4
    end
  end

  private def self.linear_to_srgb(value : Float64) : Float64
    clamped = clamp(value, 0.0, 1.0)
    if clamped <= 0.0031308
      12.92 * clamped
    else
      (1.055 * (clamped ** (1.0 / 2.4))) - 0.055
    end
  end

  # Go parity: go-colorful's lab_f / lab_finv. The thresholds and the formulas
  # are written the way go-colorful writes them (6/29 cubes, 3*6/29*6/29) so the
  # floating point results match bit for bit.
  private def self.lab_f(value : Float64) : Float64
    if value > 6.0 / 29.0 * 6.0 / 29.0 * 6.0 / 29.0
      Math.cbrt(value)
    else
      value / 3.0 * 29.0 / 6.0 * 29.0 / 6.0 + 4.0 / 29.0
    end
  end

  private def self.lab_finv(value : Float64) : Float64
    if value > 6.0 / 29.0
      value * value * value
    else
      3.0 * 6.0 / 29.0 * 6.0 / 29.0 * (value - 4.0 / 29.0)
    end
  end

  # Go parity, two layers deep: go-colorful reports a float channel as
  # `uint32(v*65535 + 0.5)`, and x/ansi then writes that 16-bit value with
  # `shift(v) = v > 0xff ? v >> 8 : v`. The shift only scales values above 0xff,
  # so a nearly black channel (16-bit 1..255) is emitted as that raw byte instead
  # of 0 — visible in border blend output, where channels are floats.
  private def self.float_channel_to_u8(value : Float64) : UInt8
    clamped = clamp(value, 0.0, 1.0)
    channel16 = ((clamped * 65535.0) + 0.5).to_i
    byte = channel16 > 0xFF ? channel16 >> 8 : channel16
    byte.clamp(0, 255).to_u8
  end

  # EnableLegacyWindowsANSI enables support for ANSI color sequences in the
  # Windows default console (cmd.exe and the PowerShell application). Note that
  # this only works with Windows 10 and greater. Also note that Windows Terminal
  # supports colors by default.
  #
  # This is a no-op on non-Windows platforms.
  def self.enable_legacy_windows_ansi(file : IO) : Nil
    {% if flag?(:win32) %}
      # Windows implementation would go here
      # Currently a no-op due to lack of Windows API bindings
      nil
    {% else %}
      # Not needed on Unix platforms
      nil
    {% end %}
  end

  # LightDark returns a function that selects between a light and dark color based
  # on the given boolean. If `is_dark` is true, the returned function will pick
  # the dark color; otherwise it will pick the light color.
  def self.light_dark(is_dark : Bool) : LightDarkFunc
    ->(light : LightDarkColor, dark : LightDarkColor) do
      is_dark ? dark : light
    end
  end
end
