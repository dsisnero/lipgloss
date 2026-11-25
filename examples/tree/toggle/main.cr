require "../../../src/lipgloss"

# Upstream: examples/tree/toggle — a file-browser look with ▼/▶ toggles, an
# inline directory style and the whole tree painted into a 40-wide block.

record Styles,
  base : Lipgloss::Style,
  block : Lipgloss::Style,
  pink : Lipgloss::Style,
  dir : Lipgloss::Style,
  toggle : Lipgloss::Style,
  file : Lipgloss::Style

def default_styles : Styles
  base = Lipgloss::Style.new
    .background(Lipgloss::Color.indexed(57))
    .foreground(Lipgloss::Color.indexed(225))
  block = base
    .padding(1, 3)
    .margin(1, 3)
    .width(40)
  pink = base
    .foreground(Lipgloss::Color.indexed(212))
    .padding_right(1)
  dir = base
    .inline(true)
  toggle = base
    .foreground(Lipgloss::Color.indexed(207))
    .padding_right(1)
  file = base

  Styles.new(base: base, block: block, pink: pink, dir: dir, toggle: toggle, file: file)
end

class DirNode
  getter name : String
  getter? open : Bool
  getter styles : Styles

  def initialize(@name : String, @open : Bool, @styles : Styles)
  end

  def to_s(io : IO) : Nil
    t = @styles.toggle
    n = @styles.dir
    io << t.render(open? ? "▼" : "▶") << n.render(@name)
  end
end

class FileNode
  getter name : String
  getter styles : Styles

  def initialize(@name : String, @styles : Styles)
  end

  def to_s(io : IO) : Nil
    io << @styles.file.render(@name)
  end
end

s = default_styles

t = Lipgloss::Tree.root(DirNode.new("~/charm", true, s))
  .enumerator(->(children : Lipgloss::Tree::Children, index : Int32) { Lipgloss::Tree.rounded_enumerator(children, index) })
  .indenter_style(s.pink)
  .enumerator_style(s.pink)
  .child(
    DirNode.new("ayman", false, s),
    Lipgloss::Tree.root(DirNode.new("bash", true, s))
      .child(
        Lipgloss::Tree.root(DirNode.new("tools", true, s))
          .child(
            FileNode.new("zsh", s),
            FileNode.new("doom-emacs", s),
          ),
      ),
    Lipgloss::Tree.root(DirNode.new("carlos", true, s))
      .child(
        Lipgloss::Tree.root(DirNode.new("emotes", true, s))
          .child(
            FileNode.new("chefkiss.png", s),
            FileNode.new("kekw.png", s),
          ),
      ),
    DirNode.new("maas", false, s),
  )

Lipgloss.println(s.block.render(t.to_s))
