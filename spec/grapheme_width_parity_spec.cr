require "./spec_helper"

# Expected values captured from the Go implementation (vendor/lipgloss @ v2.0.5)
# during the differential fuzz sweep in plans/parity.md (Phase 16).
#
# Go measures with x/ansi, which widths grapheme clusters rather than code
# points, so a ZWJ sequence is one 2-cell cluster, a flag is one cluster, VS16
# promotes the base to an emoji presentation, and emoji modifiers/keycaps add
# nothing. MaxWidth truncation follows ansi.Truncate: whole clusters up to the
# limit, escape sequences passed through (so the closing reset survives), and
# keycap sequences counted as one cell - an inconsistency inside x/ansi that
# Crystal mirrors so the cut points stay identical.
describe "Lipgloss parity: grapheme width and truncation" do
  family = "👨‍👩‍👧‍👦"

  width_cases = [
    {family, 2},
    {"#{family} emoji", 8},
    {"#{family}#{family}", 4},
    {"👍🏽", 2},
    {"☺️", 2},
    {"☺", 1},
    {"🇺🇸", 2},
    {"🇺", 2},
    {"1️⃣", 2},
    {"©️", 2},
    {"e\u0301", 1},
    {"ㅤ", 2},
  ]

  it "measures grapheme clusters like go" do
    width_cases.each do |(text, expected)|
      Lipgloss.width(text).should eq(expected), "width of #{text.inspect}"
    end
  end

  truncate_cases = [
    {"#{family} emoji", 12, "\e[100m#{family} emoji\e[m"},
    {"☺️ smile 1️⃣ key", 12, "☺️ smile 1️⃣ k"},
  ]

  it "truncates on cluster boundaries like go" do
    styled = Lipgloss::Style.new.background(Lipgloss.color("8")).width(8).max_width(12)
    styled.render("#{family} emoji").should eq(truncate_cases[0][2])

    bordered = Lipgloss::Style.new.border(Lipgloss::Border.rounded, true).max_width(12)
    bordered.render("☺️ smile 1️⃣ key").should eq("╭───────────\n│☺️ smile 1️⃣ \n╰───────────")
  end

  it "keeps the closing reset when truncating styled text" do
    Lipgloss::Style.new.underline_color(Lipgloss.color("8")).max_width(5)
      .render("verylongwordwithoutanyspacesatall")
      .should eq("\e[58;5;8mveryl\e[m")

    Lipgloss::Style.new.faint.max_width(3)
      .render("mixed 日本 and text")
      .should eq("\e[2mmix\e[m")
  end

  it "sizes blocks with grapheme widths" do
    Lipgloss::Style.new.width(12).background(Lipgloss.color("0"))
      .render("#{family} emoji")
      .should eq("\e[40m#{family} emoji\e[m\e[40m    \e[m")

    Lipgloss::Style.new.width(10).render("🇺🇸 flag").should eq("🇺🇸 flag   ")
  end
end
