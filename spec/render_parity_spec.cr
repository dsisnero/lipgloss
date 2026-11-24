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
end
