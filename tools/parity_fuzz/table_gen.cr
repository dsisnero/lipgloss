# Generates deterministic table cases shared by table_probe_test.go and
# table_run.cr. Writes NDJSON to ARGV[0].
require "json"

path = ARGV[0]? || "temp/parity_fuzz/table_cases.ndjson"
seed = (ARGV[1]? || "1").to_i
count = (ARGV[2]? || "400").to_i
rng = Random.new(20261125 + seed * 7919)

cells = [
  "a", "bb", "ccc", "hello", "", " ", "long cell content here",
  "日本語", "👨‍👩‍👧‍👦", "🇺🇸", "☺️", "x\ty", "line1\nline2",
  "\e[31mred\e[0m", "  padded  ", "é", "mixed 日本 and text",
  "wrap me please", "12345",
]
headers_pool = ["Name", "値", "Qty", "", "Description", "👷"]
borders = %w[normal rounded thick double hidden ascii markdown]
style_exprs = ["", "bold", "fg:196", "bg:236", "italic", "underline", "fg:33,bold", "pad:1", "alignh:center", "alignh:right", "alignv:middle", "fg:99,bg:17,pad:1"]
style_funcs = %w[none header_bold alternate_bg first_col_fg]

alias TableCase = NamedTuple(
  id: String, headers: Array(String), rows: Array(Array(String)), ops: Array(String))

cases = [] of TableCase

count.times do |i|
  cols = rng.rand(1..4)
  nrows = rng.rand(0..4)
  headers = rng.rand(2) == 0 ? Array.new(cols) { headers_pool.sample(rng) } : [] of String
  rows = Array.new(nrows) { Array.new(cols) { cells.sample(rng) } }

  ops = [] of String
  ops << "border:#{borders.sample(rng)}" if rng.rand(3) != 0
  ops << "bt:#{rng.rand(2)}" if rng.rand(4) == 0
  ops << "bb:#{rng.rand(2)}" if rng.rand(4) == 0
  ops << "bl:#{rng.rand(2)}" if rng.rand(4) == 0
  ops << "br:#{rng.rand(2)}" if rng.rand(4) == 0
  ops << "bh:#{rng.rand(2)}" if rng.rand(3) == 0
  ops << "bc:#{rng.rand(2)}" if rng.rand(3) == 0
  ops << "brow:#{rng.rand(2)}" if rng.rand(4) == 0
  ops << "bs:#{style_exprs.sample(rng)}" if rng.rand(3) == 0
  ops << "base:#{style_exprs.sample(rng)}" if rng.rand(3) == 0
  ops << "sf:#{style_funcs.sample(rng)}" if rng.rand(2) == 0
  ops << "w:#{rng.rand(1..30)}" if rng.rand(3) == 0
  ops << "h:#{rng.rand(1..6)}" if rng.rand(5) == 0
  ops << "y:#{rng.rand(0..3)}" if rng.rand(6) == 0
  ops << "wrap:#{rng.rand(2)}" if rng.rand(3) == 0
  ops << "fitc" if rng.rand(4) == 0

  cases << {id: "t#{i}", headers: headers, rows: rows, ops: ops}
end

File.open(path, "w") do |file|
  cases.each { |case_data| file.puts case_data.to_json }
end
puts "wrote #{cases.size} table cases to #{path}"
