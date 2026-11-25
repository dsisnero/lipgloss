require "./spec_helper"

private def rgb_tuple(color : Lipgloss::Color | Lipgloss::RGBAColor) : {Int32, Int32, Int32}
  case color
  when Lipgloss::Color
    color.to_rgb
  else
    {color.r.to_i, color.g.to_i, color.b.to_i}
  end
end

private def require_rgba(value : Lipgloss::RGBAColor?, label : String) : Lipgloss::RGBAColor
  value.should_not be_nil, label
  value.as(Lipgloss::RGBAColor)
end

describe "Lipgloss parity: color profiles" do
  it "renders foreground colors according to profile" do
    renderer = Lipgloss::StyleRenderer.new
    input = "hello"
    color = Lipgloss::Color.from_hex("#5A56E0")

    cases = {
      Lipgloss::ColorProfile::ASCII     => "hello",
      Lipgloss::ColorProfile::ANSI      => "\e[94mhello\e[m",
      Lipgloss::ColorProfile::ANSI256   => "\e[38;5;62mhello\e[m",
      Lipgloss::ColorProfile::TrueColor => "\e[38;2;90;86;224mhello\e[m",
    }

    cases.each do |profile, expected|
      renderer.color_profile = profile
      style = Lipgloss::Style.new.renderer(renderer).foreground(color).string = input
      style.render.should eq(expected)
    end
  end
end

describe "Lipgloss parity: color profile preservation" do
  renderer = Lipgloss::StyleRenderer.new
  renderer.color_profile = Lipgloss::ColorProfile::TrueColor

  # Expected values captured from the Go implementation (vendor/lipgloss @ v2.0.5).
  it "keeps indexed and named colors as-is under truecolor" do
    Lipgloss::Style.new.renderer(renderer)
      .foreground(Lipgloss::Color.indexed(99))
      .render("x")
      .should eq("\e[38;5;99mx\e[m")

    Lipgloss::Style.new.renderer(renderer)
      .foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 1))
      .render("x")
      .should eq("\e[31mx\e[m")
  end
end

describe "Lipgloss parity: color utilities" do
  it "parses hex with go-compatible rules" do
    red_hex = require_rgba(Lipgloss.parse_hex?("#FF0000"), "expected #FF0000 to parse")
    {red_hex.r, red_hex.g, red_hex.b, red_hex.a}.should eq({255_u8, 0_u8, 0_u8, 255_u8})

    green_hex = require_rgba(Lipgloss.parse_hex?("#0F0"), "expected #0F0 to parse")
    {green_hex.r, green_hex.g, green_hex.b, green_hex.a}.should eq({0_u8, 255_u8, 0_u8, 255_u8})

    lowercase_red = require_rgba(Lipgloss.parse_hex?("#ff0000"), "expected lowercase hex to parse")
    {lowercase_red.r, lowercase_red.g, lowercase_red.b, lowercase_red.a}.should eq({255_u8, 0_u8, 0_u8, 255_u8})

    Lipgloss.parse_hex?("FF0000").should be_nil
    Lipgloss.parse_hex?("").should be_nil
    Lipgloss.parse_hex?("#").should be_nil
    Lipgloss.parse_hex?("#F0").should be_nil
    Lipgloss.parse_hex?("#FF00000").should be_nil
    Lipgloss.parse_hex?("#FG0000").should be_nil
  end

  it "maps color string specs like go Color()" do
    rgb_tuple(Lipgloss.color("#FF0000").as(Lipgloss::Color)).should eq({255, 0, 0})
    rgb_tuple(Lipgloss.color("9").as(Lipgloss::Color)).should eq({255, 0, 0})
    rgb_tuple(Lipgloss.color("21").as(Lipgloss::Color)).should eq({0, 0, 255})
    rgb_tuple(Lipgloss.color("16711680").as(Lipgloss::Color)).should eq({255, 0, 0})
    Lipgloss.color("invalid color").should be_a(Lipgloss::NoColor)
  end

  it "applies alpha with clamping" do
    require_rgba(Lipgloss.alpha(Lipgloss::RGBAColor.new(255_u8, 0_u8, 0_u8, 255_u8), 1.0), "alpha(1.0)").a.should eq(255_u8)
    require_rgba(Lipgloss.alpha(Lipgloss::RGBAColor.new(0_u8, 255_u8, 0_u8, 255_u8), 0.5), "alpha(0.5)").a.should eq(127_u8)
    require_rgba(Lipgloss.alpha(Lipgloss::RGBAColor.new(0_u8, 0_u8, 255_u8, 255_u8), 0.25), "alpha(0.25)").a.should eq(63_u8)
    require_rgba(Lipgloss.alpha(Lipgloss::RGBAColor.new(255_u8, 0_u8, 255_u8, 255_u8), 1.5), "alpha(1.5)").a.should eq(255_u8)
    require_rgba(Lipgloss.alpha(Lipgloss::RGBAColor.new(255_u8, 255_u8, 0_u8, 255_u8), -0.5), "alpha(-0.5)").a.should eq(0_u8)
    Lipgloss.alpha(nil, 0.5).should be_nil
  end

  it "computes complementary colors" do
    rgb_tuple(require_rgba(Lipgloss.complementary(Lipgloss::Color.from_hex("#FF0000")), "complementary red")).should eq({0, 255, 255})
    rgb_tuple(require_rgba(Lipgloss.complementary(Lipgloss::Color.from_hex("#00FF00")), "complementary green")).should eq({255, 0, 255})
    rgb_tuple(require_rgba(Lipgloss.complementary(Lipgloss::Color.from_hex("#0000FF")), "complementary blue")).should eq({255, 255, 0})
    rgb_tuple(require_rgba(Lipgloss.complementary(Lipgloss::Color.from_hex("#000000")), "complementary black")).should eq({0, 0, 0})
    rgb_tuple(require_rgba(Lipgloss.complementary(Lipgloss::Color.from_hex("#FFFFFF")), "complementary white")).should eq({255, 255, 255})
    Lipgloss.complementary(nil).should be_nil
  end

  it "darkens colors with go-compatible clamping" do
    rgb_tuple(require_rgba(Lipgloss.darken(Lipgloss::Color.from_hex("#FFFFFF"), 0.5), "darken white 50%")).should eq({127, 127, 127})
    rgb_tuple(require_rgba(Lipgloss.darken(Lipgloss::Color.from_hex("#FF0000"), 0.25), "darken red 25%")).should eq({191, 0, 0})
    rgb_tuple(require_rgba(Lipgloss.darken(Lipgloss::Color.from_hex("#0000FF"), 0.75), "darken blue 75%")).should eq({0, 0, 63})
    rgb_tuple(require_rgba(Lipgloss.darken(Lipgloss::Color.from_hex("#FFFFFF"), 0.0), "darken clamp min")).should eq({255, 255, 255})
    rgb_tuple(require_rgba(Lipgloss.darken(Lipgloss::Color.from_hex("#FFFFFF"), 1.0), "darken clamp max")).should eq({0, 0, 0})
    Lipgloss.darken(nil, 0.5).should be_nil
  end

  it "lightens colors with go-compatible clamping" do
    rgb_tuple(require_rgba(Lipgloss.lighten(Lipgloss::Color.from_hex("#000000"), 0.5), "lighten black 50%")).should eq({127, 127, 127})
    rgb_tuple(require_rgba(Lipgloss.lighten(Lipgloss::Color.from_hex("#800000"), 0.25), "lighten dark red 25%")).should eq({191, 63, 63})
    rgb_tuple(require_rgba(Lipgloss.lighten(Lipgloss::Color.from_hex("#000080"), 0.75), "lighten dark blue 75%")).should eq({191, 191, 255})
    rgb_tuple(require_rgba(Lipgloss.lighten(Lipgloss::Color.from_hex("#000000"), 0.0), "lighten clamp min")).should eq({0, 0, 0})
    rgb_tuple(require_rgba(Lipgloss.lighten(Lipgloss::Color.from_hex("#000000"), 1.0), "lighten clamp max")).should eq({255, 255, 255})
    Lipgloss.lighten(nil, 0.5).should be_nil
  end
end

# Expected values captured from Go's colorprofile writer (vendor/lipgloss @
# v2.0.5) during the large sweep in plans/parity.md (Phase 17). The render-time
# profile delegates to the shard's Profile#convert (a port of x/ansi
# Convert256/Convert16), which is the same path Go's writer takes, so both
# Crystal entry points give Go's colours.
describe "Lipgloss parity: render-time profile downsampling" do
  it "matches go's ANSI and ANSI256 colours" do
    expected = {
      Lipgloss::ColorProfile::ANSI => {
        "#5A56E0" => "\e[94mX\e[m", "#123456" => "\e[36mX\e[m",
        "#FF8800" => "\e[91mX\e[m", "#00FFCC" => "\e[92mX\e[m",
        "#808080" => "\e[37mX\e[m", "#1E1E1E" => "\e[30mX\e[m",
        "#7F5F8F" => "\e[35mX\e[m",
      },
      Lipgloss::ColorProfile::ANSI256 => {
        "#5A56E0" => "\e[38;5;62mX\e[m", "#123456" => "\e[38;5;23mX\e[m",
        "#FF8800" => "\e[38;5;208mX\e[m", "#00FFCC" => "\e[38;5;50mX\e[m",
        "#808080" => "\e[38;5;244mX\e[m", "#1E1E1E" => "\e[38;5;234mX\e[m",
        "#7F5F8F" => "\e[38;5;96mX\e[m",
      },
    }

    expected.each do |profile, colors|
      renderer = Lipgloss::StyleRenderer.new
      renderer.color_profile = profile
      colors.each do |hex, want|
        style = Lipgloss::Style.new.renderer(renderer).foreground(Lipgloss::Color.from_hex(hex))
        style.render("X").should eq(want), "#{hex} under #{profile}"
      end
    end
  end
end

# Go's colour setters take any `color.Color`, so a value that is not one of the
# palette kinds — `Lighten`/`Darken` results, a `LightDark` pick, an explicit nil
# — can be assigned directly. Expected bytes dumped from Go at the pin.
describe "Lipgloss parity: any color.Color through the colour setters" do
  red = Lipgloss::Color.from_hex("#FF0000")
  light_dark = Lipgloss.light_dark(true)

  it "renders lighten and darken results" do
    Lipgloss::Style.new.foreground(Lipgloss.lighten(red, 0.35)).render("x").should eq("\e[38;2;255;89;89mx\e[m")
    Lipgloss::Style.new.background(Lipgloss.darken(red, 0.35)).render("x").should eq("\e[48;2;165;0;0mx\e[m")
  end

  it "renders a light-dark pick" do
    pick = light_dark.call(Lipgloss::Color.from_hex("#111111"), Lipgloss::Color.from_hex("#EEEEEE"))
    Lipgloss::Style.new.foreground(pick).render("x").should eq("\e[38;2;238;238;238mx\e[m")
  end

  it "sets the property for an explicit nil without a colour" do
    style = Lipgloss::Style.new.foreground(nil)
    style.render("x").should eq("x")
    style.foreground_color.should be_nil
  end

  it "renders rgba colours through the border and underline setters" do
    Lipgloss::Style.new.border(Lipgloss::Border.normal)
      .border_foreground(Lipgloss.lighten(red, 0.35))
      .render("x")
      .should eq("\e[38;2;255;89;89m┌─┐\e[m\n\e[38;2;255;89;89m│\e[mx\e[38;2;255;89;89m│\e[m\n\e[38;2;255;89;89m└─┘\e[m")

    Lipgloss::Style.new.border(Lipgloss::Border.normal)
      .border_foreground_blend(Lipgloss.lighten(red, 0.35), Lipgloss::Color.from_hex("#00FF00"))
      .render("x")
      .should eq("\e[38;2;255;89;89m┌\e[38;2;246;113;86m─\e[38;2;237;132;82m┐\e[m\n\e[38;2;0;255;0m│\e[mx\e[38;2;201;180;69m│\e[m\n\e[38;2;91;244;27m└\e[38;2;125;232;40m─\e[38;2;150;219;50m┘\e[m")

    Lipgloss::Style.new.underline.underline_color(Lipgloss.darken(red, 0.35)).render("x").should eq("\e[4;58;2;165;0;0;4mx\e[m")
  end

  it "renders an rgba margin background" do
    Lipgloss::Style.new.margin(1)
      .margin_background(Lipgloss.lighten(red, 0.35))
      .render("x")
      .should eq("\e[48;2;255;89;89m   \e[m\n\e[48;2;255;89;89m \e[mx\e[48;2;255;89;89m \e[m\n\e[48;2;255;89;89m   \e[m")
  end
end
