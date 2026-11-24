require "./spec_helper"

# Expected output captured from the Go implementation (vendor/lipgloss @ v2.0.5).
# Covers JoinHorizontal/JoinVertical at every position, Place variants, ranges,
# runes, and the size helpers.
describe "Lipgloss parity: layout helpers" do
  red = Lipgloss::Style.new.foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 1))
  blue = Lipgloss::Style.new.foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 4))
  pos = {
    "Left"   => Lipgloss::Position::Left,
    "Center" => Lipgloss::Position::Center,
    "Right"  => Lipgloss::Position::Right,
    "Top"    => Lipgloss::Position::Top,
    "Bottom" => Lipgloss::Position::Bottom,
  }

  it "matches go's JoinHorizontal" do
    cases = [
      {pos["Left"], ["a\nbb\nccc", "x", "yy\nzz"], "a  xyy\nbb  zz\nccc   "},
      {pos["Left"], [red.render("hi\nthere"), "plain"], "\e[31mhi\e[m   plain\n\e[31mthere\e[m     "},
      {pos["Left"], ["", "x"], "x"},
      {pos["Center"], ["a\nbb\nccc", "x", "yy\nzz"], "a     \nbb xyy\nccc zz"},
      {pos["Center"], [red.render("hi\nthere"), "plain"], "\e[31mhi\e[m        \n\e[31mthere\e[mplain"},
      {pos["Center"], ["", "x"], "x"},
      {pos["Right"], ["a\nbb\nccc", "x", "yy\nzz"], "a     \nbb  yy\ncccxzz"},
      {pos["Right"], [red.render("hi\nthere"), "plain"], "\e[31mhi\e[m        \n\e[31mthere\e[mplain"},
      {pos["Right"], ["", "x"], "x"},
      {pos["Top"], ["a\nbb\nccc", "x", "yy\nzz"], "a  xyy\nbb  zz\nccc   "},
      {pos["Top"], [red.render("hi\nthere"), "plain"], "\e[31mhi\e[m   plain\n\e[31mthere\e[m     "},
      {pos["Top"], ["", "x"], "x"},
      {pos["Bottom"], ["a\nbb\nccc", "x", "yy\nzz"], "a     \nbb  yy\ncccxzz"},
      {pos["Bottom"], [red.render("hi\nthere"), "plain"], "\e[31mhi\e[m        \n\e[31mthere\e[mplain"},
      {pos["Bottom"], ["", "x"], "x"},
    ]
    cases.each do |(position, blocks, expected)|
      Lipgloss.join_horizontal(position, blocks).should eq(expected)
    end
  end

  it "matches go's JoinVertical" do
    cases = [
      {pos["Left"], ["abc", "z\ny\nx", "héllo"], "abc  \nz    \ny    \nx    \nhéllo"},
      {pos["Left"], [red.render("a"), blue.render("bbb")], "\e[31ma\e[m  \n\e[34mbbb\e[m"},
      {pos["Center"], ["abc", "z\ny\nx", "héllo"], " abc \n  z  \n  y  \n  x  \nhéllo"},
      {pos["Center"], [red.render("a"), blue.render("bbb")], " \e[31ma\e[m \n\e[34mbbb\e[m"},
      {pos["Right"], ["abc", "z\ny\nx", "héllo"], "  abc\n    z\n    y\n    x\nhéllo"},
      {pos["Right"], [red.render("a"), blue.render("bbb")], "  \e[31ma\e[m\n\e[34mbbb\e[m"},
    ]
    cases.each do |(position, blocks, expected)|
      Lipgloss.join_vertical(position, blocks).should eq(expected)
    end
  end

  it "matches go's Place" do
    cases = [
      {8, 3, pos["Left"], pos["Top"], "hi\nyo", "hi      \nyo      \n        "},
      {3, 2, pos["Left"], pos["Top"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Left"], pos["Center"], "hi\nyo", "hi      \nyo      \n        "},
      {3, 2, pos["Left"], pos["Center"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Left"], pos["Bottom"], "hi\nyo", "        \nhi      \nyo      "},
      {3, 2, pos["Left"], pos["Bottom"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Center"], pos["Top"], "hi\nyo", "   hi   \n   yo   \n        "},
      {3, 2, pos["Center"], pos["Top"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Center"], pos["Center"], "hi\nyo", "   hi   \n   yo   \n        "},
      {3, 2, pos["Center"], pos["Center"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Center"], pos["Bottom"], "hi\nyo", "        \n   hi   \n   yo   "},
      {3, 2, pos["Center"], pos["Bottom"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Right"], pos["Top"], "hi\nyo", "      hi\n      yo\n        "},
      {3, 2, pos["Right"], pos["Top"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Right"], pos["Center"], "hi\nyo", "      hi\n      yo\n        "},
      {3, 2, pos["Right"], pos["Center"], "longer\ncontent", "longer\ncontent"},
      {8, 3, pos["Right"], pos["Bottom"], "hi\nyo", "        \n      hi\n      yo"},
      {3, 2, pos["Right"], pos["Bottom"], "longer\ncontent", "longer\ncontent"},
    ]
    cases.each do |(width, height, h_pos, v_pos, content, expected)|
      Lipgloss.place(width, height, h_pos, v_pos, content).should eq(expected)
    end

    Lipgloss.place_horizontal(10, pos["Center"], red.render("xy")).should eq("    \e[31mxy\e[m    ")
    Lipgloss.place_vertical(4, pos["Bottom"], "a\nb").should eq(" \n \na\nb")
  end

  it "matches go's range and rune styling" do
    Lipgloss.style_ranges("abcdef", Lipgloss.new_range(1, 3, red), Lipgloss.new_range(4, 6, blue)).should eq("a\e[31mbc\e[md\e[34mef\e[m")
    Lipgloss.style_runes("abcabc", [0, 3], red, blue).should eq("\e[31ma\e[m\e[34mbc\e[m\e[31ma\e[m\e[34mbc\e[m")
  end

  it "keeps go's size helpers" do
    Lipgloss.width("a\nbb").should eq(2)
    Lipgloss.width(red.render("hi")).should eq(2)
    Lipgloss.width("日本").should eq(4)
    Lipgloss.size("abc\nde").should eq({3, 2})
    Lipgloss.height("a\nb\nc").should eq(3)
  end

  it "matches go's whitespace options" do
    style = Lipgloss::Style.new.background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 4))

    Lipgloss.place(
      7, 3, pos["Center"], pos["Center"], "ab", Lipgloss.with_whitespace_chars(".-")
    ).should eq(".-.-.-.\n.-ab.-.\n.-.-.-.")

    Lipgloss.place(
      7, 3, pos["Right"], pos["Bottom"], "ab", Lipgloss.with_whitespace_style(style)
    ).should eq("\e[44m       \e[m\n\e[44m       \e[m\n\e[44m     \e[mab")

    Lipgloss.place_horizontal(6, pos["Center"], "x", Lipgloss.with_whitespace_chars("=")).should eq("==x===")
    Lipgloss.place_vertical(4, pos["Center"], "x", Lipgloss.with_whitespace_chars("~")).should eq("~\nx\n~\n~")
  end
end
