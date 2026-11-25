require "../../../src/lipgloss"

# Upstream: examples/tree/files — walks the current working directory and
# renders it as a tree, skipping dot-prefixed entries.

def add_branches(root : Lipgloss::Tree::Tree, path : String) : Nil
  Dir.children(path).sort.each do |name|
    next if name.starts_with?(".")

    full = ::File.join(path, name)
    if ::File.info(full, follow_symlinks: false).type.directory?
      branch = Lipgloss::Tree.root(name)
      root.child(branch)
      add_branches(branch, full)
    else
      root.child(name)
    end
  end
end

enumerator_style = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(240)).padding_right(1)
item_style = Lipgloss::Style.new.foreground(Lipgloss::Color.indexed(99)).bold(true).padding_right(1)

pwd = begin
  Dir.current
rescue ex
  STDERR.puts "Error getting current working directory: #{ex.message}"
  exit 1
end

t = Lipgloss::Tree.root(pwd)
  .indenter_style(enumerator_style)
  .enumerator_style(enumerator_style)
  .root_style(item_style)
  .item_style(item_style)

begin
  add_branches(t, ".")
rescue ex
  STDERR.puts "Error building tree: #{ex.message}"
  exit 1
end

Lipgloss.println(t)
