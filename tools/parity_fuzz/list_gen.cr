# Generates deterministic list/tree cases shared by list_probe_test.go and
# list_run.cr. Writes NDJSON to ARGV[0].
require "json"

path = ARGV[0]? || "temp/parity_fuzz/list_cases.ndjson"
seed = (ARGV[1]? || "1").to_i
count = (ARGV[2]? || "300").to_i
rng = Random.new(20261125 + seed * 104729)

labels = [
  "Foo", "Bar", "Baz", "hello world", "", " ", "日本語", "👨‍👩‍👧‍👦",
  "\e[31mred\e[0m", "  padded  ", "averylongwordwithnobreaks", "x\ty",
]
list_enums = %w[dash bullet asterisk arabic roman alphabet]
tree_enums = %w[default rounded]
style_exprs = ["", "bold", "fg:196", "bg:236", "italic", "fg:33,bold", "pad:1", "underline"]

# A random nested structure of depth 1-3.
def build_items(rng : Random, labels : Array(String), depth : Int32) : Array(JSON::Any)
  Array.new(rng.rand(1..4)) do |_i|
    if depth < 3 && rng.rand(3) == 0
      JSON::Any.new(build_items(rng, labels, depth + 1))
    else
      JSON::Any.new(labels.sample(rng))
    end
  end
end

lines = [] of String
count.times do |i|
  is_tree = rng.rand(2) == 0
  ops = [] of String
  ops << "enum:#{(is_tree ? tree_enums : list_enums).sample(rng)}" if rng.rand(3) != 0
  ops << "indent:#{rng.rand(0..4)}" if rng.rand(3) == 0
  ops << "is:#{style_exprs.sample(rng)}" if rng.rand(2) == 0
  ops << "es:#{style_exprs.sample(rng)}" if rng.rand(2) == 0
  ops << "ind:#{style_exprs.sample(rng)}" if rng.rand(3) == 0
  ops << "rs:#{style_exprs.sample(rng)}" if is_tree && rng.rand(3) == 0
  ops << "w:#{rng.rand(1..30)}" if is_tree && rng.rand(5) == 0
  ops << "hide:#{rng.rand(2)}" if rng.rand(5) == 0
  if rng.rand(4) == 0
    a = rng.rand(0..2)
    ops << "o:#{a},#{a + rng.rand(0..2)}"
  end

  id = "#{is_tree ? "tree" : "list"}#{i}"
  lines << {id: id, items: build_items(rng, labels, 0), ops: ops}.to_json
end

File.write(path, lines.join('\n') + '\n')
puts "wrote #{lines.size} list/tree cases to #{path}"
