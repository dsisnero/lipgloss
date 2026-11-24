require "./spec_helper"

# Expected output captured from the Go implementation (vendor/lipgloss @ v2.0.5,
# lipgloss.Wrap). Covers English, unbreakable words, CJK, Korean, Arabic, ZWJ
# emoji, multi-line input, ANSI-styled text, and trailing spaces.
describe "Lipgloss parity: word wrapping" do
  cases = [
    {"the quick brown fox jumps over the lazy dog", 8, "the\nquick\nbrown\nfox\njumps\nover the\nlazy dog"},
    {"the quick brown fox jumps over the lazy dog", 12, "the quick\nbrown fox\njumps over\nthe lazy dog"},
    {"the quick brown fox jumps over the lazy dog", 20, "the quick brown fox\njumps over the lazy\ndog"},
    {"averylongwordthatcannotbreakanywhere", 8, "averylon\ngwordtha\ntcannotb\nreakanyw\nhere"},
    {"averylongwordthatcannotbreakanywhere", 12, "averylongwor\ndthatcannotb\nreakanywhere"},
    {"averylongwordthatcannotbreakanywhere", 20, "averylongwordthatcan\nnotbreakanywhere"},
    {"日本語のテキストはスペースなしで折り返されます", 8, "日本語の\nテキスト\nはスペー\nスなしで\n折り返さ\nれます"},
    {"日本語のテキストはスペースなしで折り返されます", 12, "日本語のテキ\nストはスペー\nスなしで折り\n返されます"},
    {"日本語のテキストはスペースなしで折り返されます", 20, "日本語のテキストはス\nペースなしで折り返さ\nれます"},
    {"안녕하세요 여러분 반갑습니다", 8, "안녕하세\n요\n여러분\n반갑습니\n다"},
    {"안녕하세요 여러분 반갑습니다", 12, "안녕하세요\n여러분\n반갑습니다"},
    {"안녕하세요 여러분 반갑습니다", 20, "안녕하세요 여러분\n반갑습니다"},
    {"مرحبا بالعالم هذا نص عربي طويل", 8, "مرحبا\nبالعالم\nهذا نص\nعربي\nطويل"},
    {"مرحبا بالعالم هذا نص عربي طويل", 12, "مرحبا\nبالعالم هذا\nنص عربي طويل"},
    {"مرحبا بالعالم هذا نص عربي طويل", 20, "مرحبا بالعالم هذا نص\nعربي طويل"},
    {"👨‍👩‍👧‍👦 family emoji here", 8, "👨‍👩‍👧‍👦\nfamily\nemoji\nhere"},
    {"👨‍👩‍👧‍👦 family emoji here", 12, "👨‍👩‍👧‍👦 family\nemoji here"},
    {"👨‍👩‍👧‍👦 family emoji here", 20, "👨‍👩‍👧‍👦 family emoji here"},
    {"line one\nline two is longer than the rest", 8, "line one\nline two\nis\nlonger\nthan the\nrest"},
    {"line one\nline two is longer than the rest", 12, "line one\nline two is\nlonger than\nthe rest"},
    {"line one\nline two is longer than the rest", 20, "line one\nline two is longer\nthan the rest"},
    {"\e[31mred text that should wrap across lines\e[0m", 8, "\e[31mred text\e[m\n\e[31mthat\e[m\n\e[31mshould\e[m\n\e[31mwrap\e[m\n\e[31macross\e[m\n\e[31mlines\e[0m"},
    {"\e[31mred text that should wrap across lines\e[0m", 12, "\e[31mred text\e[m\n\e[31mthat should\e[m\n\e[31mwrap across\e[m\n\e[31mlines\e[0m"},
    {"\e[31mred text that should wrap across lines\e[0m", 20, "\e[31mred text that should\e[m\n\e[31mwrap across lines\e[0m"},
    {"trailing spaces   ", 8, "trailing\nspaces"},
    {"trailing spaces   ", 12, "trailing\nspaces   "},
    {"trailing spaces   ", 20, "trailing spaces   "},
  ]

  it "matches go's lipgloss.Wrap output" do
    cases.each do |(text, width, expected)|
      Lipgloss.wrap(text, width).should eq(expected), "width #{width} for #{text.inspect}"
    end
  end

  # Style pen parity: attributes are re-emitted first, then the original color
  # kind, and partial resets clear only their own attribute/color. Expected
  # values captured from Go's lipgloss.Wrap.
  style_cases = [
    {"\e[31;1mX\nY", "\e[31;1mX\e[m\n\e[1;31mY"},
    {"\e[1m\e[31mX\nY", "\e[1m\e[31mX\e[m\n\e[1;31mY"},
    {"\e[31m\e[1mX\nY", "\e[31m\e[1mX\e[m\n\e[1;31mY"},
    {"\e[31;4;1mX\nY", "\e[31;4;1mX\e[m\n\e[1;4;31mY"},
    {"\e[38;5;196mX\nY", "\e[38;5;196mX\e[m\n\e[38;5;196mY"},
    {"\e[38;2;10;20;30;1mX\nY", "\e[38;2;10;20;30;1mX\e[m\n\e[1;38;2;10;20;30mY"},
    # ITU-T T.416 colon form: both implementations read it as a truecolor SGR
    # and re-emit the pen with semicolons on the continuation line.
    {"\e[38:2:10:20:30mX\nY", "\e[38:2:10:20:30mX\e[m\n\e[38;2;10;20;30mY"},
    {"\e[1mX\e[22m\nY", "\e[1mX\e[22m\nY"},
    {"\e[31mX\e[39m\nY", "\e[31mX\e[39m\nY"},
    {"\e[4mX\e[24m\nY", "\e[4mX\e[24m\nY"},
    {"\e[31;48;5;33mX\nY", "\e[31;48;5;33mX\e[m\n\e[31;48;5;33mY"},
  ]

  it "re-emits the pen like go across wrapped lines" do
    style_cases.each do |(text, expected)|
      Lipgloss.wrap(text, 40).should eq(expected), "input #{text.inspect}"
    end
  end

  # Malformed SGR with mixed separators (`;` opening a colon list, or a colon
  # inside a semicolon list). Go's ansiparser and the upstream `ansi` shard both
  # misread these, in different ways, so they are deliberate divergences rather
  # than parity cases. Crystal's expectations below are locked so a shard bump
  # that changes them shows up here; Go's output is in the comments.
  mixed_sgr_cases = [
    # Go:   "\e[38;2::10:20:30mX\e[m\n\e[30mY"    (black foreground)
    {"\e[38;2::10:20:30mX\nY", "\e[38;2::10:20:30mX\e[m\n\e[2mY"},
    # Go:   "\e[38;2;10:20:30mX\e[m\n\e[2;30mY"   (faint + black)
    {"\e[38;2;10:20:30mX\nY", "\e[38;2;10:20:30mX\e[m\n\e[2mY"},
    # Go:   "\e[1;31:4mX\e[m\n\e[1;4;31mY"        (keeps the underline)
    {"\e[1;31:4mX\nY", "\e[1;31:4mX\e[m\n\e[1;31mY"},
    # Go:   "\e[38;5::196mX\nY"                   (drops the pen entirely)
    {"\e[38;5::196mX\nY", "\e[38;5::196mX\e[m\n\e[5mY"},
  ]

  it "locks crystal's reading of malformed mixed-separator sgr" do
    mixed_sgr_cases.each do |(text, expected)|
      Lipgloss.wrap(text, 40).should eq(expected), "input #{text.inspect}"
    end
  end
end
