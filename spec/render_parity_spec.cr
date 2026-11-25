require "./spec_helper"

# Expected output captured from the Go implementation (vendor/lipgloss @ v2.0.5).
# Covers attribute ordering, colour kinds, borders, padding/margin characters,
# alignment, inline mode, tabs, transforms, hyperlinks, and whitespace styling.
describe "Lipgloss parity: render corpus" do
  s = -> { Lipgloss::Style.new }

  cases = [
    {"fg_named", s.call.foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 2)), "hi", "\e[32mhi\e[m"},
    {"fg_indexed", s.call.foreground(Lipgloss::Color.indexed(99)), "hi", "\e[38;5;99mhi\e[m"},
    {"fg_truecolor", s.call.foreground(Lipgloss::Color.from_hex("#5A56E0")), "hi", "\e[38;2;90;86;224mhi\e[m"},
    {"bg_indexed", s.call.background(Lipgloss::Color.indexed(18)), "hi", "\e[48;5;18mhi\e[m"},
    {"underline_curly_color", s.call.underline(true).underline_style(Lipgloss::UnderlineStyle::Curly).underline_color(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 9)), "hi", "\e[4;58;5;9;4:3mh\e[m\e[4;58;5;9;4:3mi\e[m"},
    {"attrs", s.call.bold(true).italic(true).faint(true).reverse(true).blink(true).strikethrough(true).strikethrough_spaces(true), "hi", "\e[1;3;7;5;2;9mh\e[m\e[1;3;7;5;2;9mi\e[m"},
    {"border_fg_named", s.call.border(Lipgloss::Border.normal, true).border_foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 2)), "hi", "\e[32m┌──┐\e[m\n\e[32m│\e[mhi\e[32m│\e[m\n\e[32m└──┘\e[m"},
    {"border_padding_char", s.call.border(Lipgloss::Border.normal, true).padding(1, 2).padding_char('*'), "hi", "┌──────┐\n│      │\n│**hi**│\n│      │\n└──────┘"},
    {"margin_char_bg", s.call.margin(1, 2).margin_char('.').margin_background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 4)), "hi", "\e[44m      \n\e[m\e[44m..\e[mhi\e[44m..\e[m\e[44m\n      \e[m"},
    {"width_align", s.call.width(10).align(Lipgloss::Position::Center), "hi", "    hi    "},
    {"height_align", s.call.height(3).align_vertical(Lipgloss::Position::Bottom), "hi", "  \n  \nhi"},
    {"inline_padding", s.call.inline(true).padding(1, 2), "hi", "hi"},
    {"tab_width", s.call.tab_width(4), "a\tb", "a    b"},
    {"transform", s.call.transform(->(str : String) { "[#{str}]" }), "hi", "[hi]"},
    {"hyperlink", s.call.hyperlink("https://example.com"), "hi", "\e]8;;https://example.comhi\e]8;;"},
    {"color_whitespace", s.call.margin(0, 1).color_whitespace(true).background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 4)), "hi", " \e[44mhi\e[m "},
  ]

  it "matches go's Render output" do
    cases.each do |(name, style, text, expected)|
      style.render(text).should eq(expected), "case #{name}"
    end
  end

  # Whitespace fill, captured from Go after the differential fuzz sweep in
  # plans/parity.md (Phase 16). Go runs the horizontal alignment pass on every
  # multi-line block, pads each line to max(widest, width) - empty lines
  # included, which is what fills the bare newlines left by vertical padding,
  # height and top/bottom margins - and wraps the fill in the whitespace pen
  # (reverse always, plus colours per color_whitespace/style_whitespace).
  fill_cases = [
    {"padding_fills", s.call.padding(1), "  padded  ", "            \n   padded   \n            "},
    {"padding_fills_fg", s.call.padding(1).foreground(Lipgloss.color("196")), "  padded  ", "            \n \e[38;5;196m  padded  \e[m \n            "},
    {"margin_padding_fills", s.call.margin(2).padding(1), "  padded  ", "                \n                \n                \n     padded     \n                \n                \n                "},
    {"bg_height", s.call.background(Lipgloss.color("0")).height(2), "text", "\e[40mtext\e[m\n\e[40m    \e[m"},
    {"bg_padding", s.call.background(Lipgloss.color("0")).padding(1), "text", "\e[40m      \e[m\n\e[40m \e[m\e[40mtext\e[m\e[40m \e[m\n\e[40m      \e[m"},
    {"bg_width", s.call.background(Lipgloss.color("0")).width(6), "abc", "\e[40mabc\e[m\e[40m   \e[m"},
    {"ul_width", s.call.underline_color(Lipgloss.color("196")).width(6), "abc", "\e[58;5;196mabc\e[m\e[58;5;196m   \e[m"},
    {"bg_height_width", s.call.background(Lipgloss.color("0")).height(2).width(6), "abc", "\e[40mabc\e[m\e[40m   \e[m\n\e[40m      \e[m"},
    {"bg_center", s.call.background(Lipgloss.color("0")).width(9).align_horizontal(Lipgloss::Position::Center), "abc", "\e[40m   \e[m\e[40mabc\e[m\e[40m   \e[m"},
    {"nocolorws", s.call.background(Lipgloss.color("0")).width(6).color_whitespace(false), "abc", "\e[40mabc\e[m   "},
    {"reverse_width", s.call.reverse.width(6), "abc", "\e[7mabc\e[m\e[7m   \e[m"},
    {"empty_styled", s.call.foreground(Lipgloss.color("1")).italic.width(15), "", "\e[3;31m\e[m               "},
    {"blank_line_pen", s.call.background(Lipgloss.color("0")), "a\n\nb", "\e[40ma\e[m\n\e[40m\e[m\e[40m \e[m\n\e[40mb\e[m"},
    # Inline mode still subtracts the border size from width/height; it only
    # skips drawing the border, so the block fits inside the requested size.
    {"inline_border_size", s.call.inline.height(3).width(11).border(Lipgloss::Border.double), "wide ＡＢＣ fullwidth", "wide ＡＢＣ fullwidth"},
    # Go wraps only the rendered text in a hyperlink, so padding, margins and
    # borders stay outside the link.
    {"hyperlink_padding", s.call.hyperlink("https://example.com").padding(1), "hi", "    \n \e]8;;https://example.com\ahi\e]8;;\a \n    "},
    {"hyperlink_margin", s.call.hyperlink("https://example.com").margin(1), "hi", "    \n \e]8;;https://example.com\ahi\e]8;;\a \n    "},
    {"hyperlink_border", s.call.hyperlink("https://example.com/9", "id=1").border(Lipgloss::Border.normal, true), "hi", "┌──┐\n│\e]8;id=1;https://example.com/9\ahi\e]8;;\a│\n└──┘"},
  ]

  it "matches go's whitespace fill and hyperlink placement" do
    fill_cases.each do |(name, style, text, expected)|
      style.render(text).should eq(expected), "case #{name}"
    end
  end
end
