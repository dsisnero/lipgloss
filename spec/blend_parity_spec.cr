require "./spec_helper"

# Expected values captured from the Go implementation (vendor/lipgloss @ v2.0.5)
# during the large differential fuzz sweep in plans/parity.md (Phase 17).
#
# Border foreground blends interpolate in CIELAB through go-colorful, whose
# matrices carry more digits than the classic rounded ones and whose named
# colors resolve through x/ansi's `ansiHex` table (the VGA palette: red is
# #800000, not the xterm #cd0000). The near-black cells (`210;1;3`, `137;11;1`)
# are another upstream quirk: x/ansi writes a 16-bit channel with
# `v > 0xff ? v >> 8 : v`, so a channel whose 16-bit value is at most 0xff is
# emitted raw instead of scaled down.
describe "Lipgloss parity: border foreground blend" do
  s = -> { Lipgloss::Style.new }

  blend_cases = [
    {"black_to_navy", s.call.border(Lipgloss::Border.normal, true).border_foreground_blend(Lipgloss.color("0"), Lipgloss.color("#0a141e")), "hi", "\e[38;2;0;0;0m┌\e[38;2;210;1;3m─\e[38;2;1;3;6m─\e[38;2;2;5;9m┐\e[m\n\e[38;2;10;20;30m│\e[mhi\e[38;2;4;10;17m│\e[m\n\e[38;2;9;18;28m└\e[38;2;8;17;26m─\e[38;2;8;16;25m─\e[38;2;7;15;23m┘\e[m"},
    {"named_vga_red", s.call.border(Lipgloss::Border.normal, true).border_foreground_blend(Lipgloss.color("1"), Lipgloss.color("9")), "hi", "\e[38;2;128;0;0m┌\e[38;2;137;11;1m─\e[38;2;146;20;2m─\e[38;2;156;27;2m┐\e[m\n\e[38;2;255;0;0m│\e[mhi\e[38;2;185;30;2m│\e[m\n\e[38;2;245;6;163m└\e[38;2;235;12;1m─\e[38;2;225;17;1m─\e[38;2;215;21;2m┘\e[m"},
    {"offset", s.call.border(Lipgloss::Border.rounded, true).border_foreground_blend(Lipgloss.color("196"), Lipgloss.color("33")).border_foreground_blend_offset(3), "hi", "\e[38;2;129;124;217m╭\e[38;2;94;130;236m─\e[38;2;0;135;255m─\e[38;2;255;0;0m╮\e[m\n\e[38;2;153;118;198m│\e[mhi\e[38;2;236;65;71m│\e[m\n\e[38;2;171;112;179m╰\e[38;2;186;106;161m─\e[38;2;199;99;143m─\e[38;2;210;91;125m╯\e[m"},
  ]

  it "matches go's CIELAB gradient and palette" do
    blend_cases.each do |(name, style, text, expected)|
      style.render(text).should eq(expected), "case #{name}"
    end
  end

  it "resolves named colors through the vga palette like go" do
    Lipgloss.color("1").as(Lipgloss::Color).to_rgb.should eq({128, 0, 0})
    Lipgloss.color("8").as(Lipgloss::Color).to_rgb.should eq({128, 128, 128})
    Lipgloss.color("12").as(Lipgloss::Color).to_rgb.should eq({0, 0, 255})
  end

  it "keeps the underline style on non-space characters" do
    Lipgloss::Style.new.underline.underline_style(Lipgloss::UnderlineStyle::Curly).underline_spaces
      .render("a b")
      .should eq("\e[4;4:3ma\e[m\e[4m \e[m\e[4;4:3mb\e[m")
  end
end
