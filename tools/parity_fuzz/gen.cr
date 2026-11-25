# Generates deterministic differential cases shared by the Go probe and the
# Crystal runner. Writes NDJSON to the path given as ARGV[0].
require "json"

path = ARGV[0]? || "temp/fuzz/cases.ndjson"
seed = (ARGV[1]? || "1").to_i
count = (ARGV[2]? || "1500").to_i
rng = Random.new(20261124 + seed * 7919)

texts = [
  "hello",
  "hello world",
  "",
  " ",
  "日本語テキスト",
  "👨‍👩‍👧‍👦 emoji",
  "a\tb\tc",
  "line1\nline2",
  "line1\nline2\nline3",
  "\e[31mred\e[0m plain",
  "\e[1;38;5;196mbold red\e[m",
  "  padded  ",
  "verylongwordwithoutanyspacesatall",
  "مرحبا بالعالم",
  "mixed 日本 and text",
  "tab\tand\nnewline",
  "wide ＡＢＣ fullwidth",
  "combining é and e\u0301",
  "👩‍💻 dev",
  "🇺🇸 flag 🇯🇵",
  "☺️ smile 1️⃣ key",
  "ไทย ภาษา",
  "한국어 조합",
  "a\u0300\u0301\u0302 stacked",
  "x\ny\nz\n",
  "\n\nleading",
  "trailing\n\n",
  "multi   spaces   here",
  "h\eyperlink",
  "\t\t",
]

alias FuzzCase = NamedTuple(id: String, kind: String, text: String, ops: Array(String), width: Int32)

colors = ["1", "9", "16", "196", "255", "#ff0000", "#0a141e", "#abc", "0", "8", "244"]

style_ops = [
  "bold", "italic", "faint", "blink", "reverse", "strike", "underline",
  "underline_spaces", "strike_spaces", "inline", "upper", "lower", "nocolorws",
]
borders = %w[normal rounded double thick hidden]
underline_styles = %w[none single double curly dotted dashed]
fills = ["*", "·", ".", "-", "0"]

cases = [] of FuzzCase

build_ops = -> do
  ops = [] of String
  rng.rand(0..8).times do
    case rng.rand(0..24)
    when 0
      ops << style_ops.sample(rng)
      ops << "ustyle:#{underline_styles.sample(rng)}" if rng.rand(4) == 0
    when  1 then ops << "fg:#{colors.sample(rng)}"
    when  2 then ops << "bg:#{colors.sample(rng)}"
    when  3 then ops << "ul:#{colors.sample(rng)}"
    when 22 then ops << "mbg:#{colors.sample(rng)}"
    when 23 then ops << "afg:#{colors.sample(rng)},#{colors.sample(rng)}"
    when 24 then ops << "cfg:#{colors.sample(rng)},#{colors.sample(rng)},#{colors.sample(rng)}"
    when 4
      ops << (rng.rand(2) == 0 ? "pad:#{rng.rand(0..3)}" : "pad:#{rng.rand(0..2)},#{rng.rand(0..3)}")
    when 5
      ops << (rng.rand(2) == 0 ? "margin:#{rng.rand(0..2)}" : "margin:#{rng.rand(0..2)},#{rng.rand(0..3)}")
    when  6 then ops << "w:#{rng.rand(0..20)}"
    when  7 then ops << "h:#{rng.rand(0..5)}"
    when  8 then ops << "alignh:#{%w[left center right].sample(rng)}"
    when  9 then ops << "alignv:#{%w[top middle bottom].sample(rng)}"
    when 10 then ops << "border:#{borders.sample(rng)}"
    when 11 then ops << "bfg:#{colors.sample(rng)}"
    when 12 then ops << "tab:#{rng.rand(0..6)}"
    when 13 then ops << "maxw:#{rng.rand(1..12)}"
    when 14 then ops << "maxh:#{rng.rand(1..4)}"
    when 15 then ops << "pchar:#{fills.sample(rng)}"
    when 16 then ops << "mchar:#{fills.sample(rng)}"
    when 17 then ops << "bd:#{%w[top right bottom left].sample(rng)}"
    when 18 then ops << "link:https://example.com/#{rng.rand(0..9)}"
    when 19 then ops << "bbg:#{colors.sample(rng)}"
    when 20 then ops << "blend:#{Array.new(rng.rand(1..3)) { colors.sample(rng) }.join(',')}"
    when 21 then ops << "blendoff:#{rng.rand(-3..3)}"
    end
  end
  ops
end

(count * 6 // 10).times do |i|
  cases << {id: "r#{i}", kind: "render", text: texts.sample(rng), ops: build_ops.call, width: 0}
end

# Focused border/padding/tab combinations, where the render paths differ most.
(count * 15 // 100).times do |i|
  ops = ["border:#{borders.sample(rng)}"]
  ops << "pad:#{rng.rand(0..2)},#{rng.rand(0..2)}" if rng.rand(2) == 0
  ops << "margin:#{rng.rand(0..1)},#{rng.rand(0..2)}" if rng.rand(2) == 0
  ops << "w:#{rng.rand(1..16)}" if rng.rand(2) == 0
  ops << "alignh:#{%w[left center right].sample(rng)}" if rng.rand(2) == 0
  ops << "alignv:#{%w[top middle bottom].sample(rng)}" if rng.rand(2) == 0
  ops << "inline" if rng.rand(3) == 0
  ops << "fg:#{colors.sample(rng)}" if rng.rand(2) == 0
  ops << "bfg:#{colors.sample(rng)}" if rng.rand(3) == 0
  ops << "bbg:#{colors.sample(rng)}" if rng.rand(4) == 0
  ops << "tab:#{rng.rand(1..4)}" if rng.rand(3) == 0
  ops << "h:#{rng.rand(1..4)}" if rng.rand(4) == 0
  ops << "blend:#{Array.new(rng.rand(1..3)) { colors.sample(rng) }.join(',')}" if rng.rand(4) == 0
  ops << "blendoff:#{rng.rand(-3..3)}" if rng.rand(6) == 0
  ops << "ustyle:#{underline_styles.sample(rng)}" if rng.rand(6) == 0
  cases << {id: "b#{i}", kind: "render", text: texts.sample(rng), ops: ops, width: 0}
end

(count * 25 // 100).times do |i|
  cases << {id: "w#{i}", kind: "wrap", text: texts.sample(rng), ops: [] of String, width: rng.rand(1..40)}
end

File.open(path, "w") do |file|
  cases.each { |case_data| file.puts case_data.to_json }
end
puts "wrote #{cases.size} cases to #{path}"
