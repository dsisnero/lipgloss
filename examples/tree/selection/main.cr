require "../../../src/lipgloss"

# Upstream: examples/tree/selection — a file browser that highlights one
# selected path through per-item and per-indenter style functions. The Go
# program prints with fmt.Println, so escape codes are not stripped.

SELECTED = "/Users/bash/.config/doom-emacs"

record Styles,
  base : Lipgloss::Style,
  container : Lipgloss::Style,
  dir : Lipgloss::Style,
  selected : Lipgloss::Style,
  dimmed : Lipgloss::Style,
  toggle : Lipgloss::Style

def default_styles : Styles
  base = Lipgloss::Style.new
  container = base
    .margin(1, 2)
    .padding(1, 0)
  dir = base
    .inline(true)
  toggle = base
    .foreground(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 5))
    .padding_right(1)
  selected = base
    .background(Lipgloss::Color.new(Lipgloss::Color::Type::Named, 8))
    .foreground(Lipgloss::Color.indexed(207))
    .bold(true)
  dimmed = base
    .foreground(Lipgloss::Color.indexed(241))

  Styles.new(base: base, container: container, dir: dir, selected: selected, dimmed: dimmed, toggle: toggle)
end

class DirNode
  getter name : String
  getter? open : Bool
  getter styles : Styles

  def initialize(@name : String, @open : Bool, @styles : Styles)
  end

  def to_s(io : IO) : Nil
    t = @styles.toggle.padding_left(1)
    n = @styles.dir
    io << t.render(open? ? "▼" : "▶") << n.render(@name)
  end
end

# A file is a leaf node: only its base name is shown, and it carries the full
# path so the style functions can spot the selected entry.
class FileNode
  include Lipgloss::Tree::Node

  getter name : String
  getter styles : Styles

  def initialize(@name : String, @styles : Styles)
  end

  def to_s(io : IO) : Nil
    io << ::File.basename(@name)
  end

  def value : String
    to_s
  end

  def value=(value : String)
  end

  def children : Lipgloss::Tree::Children
    Lipgloss::Tree::NodeChildren.new
  end

  def hidden? : Bool
    false
  end

  # ameba:disable Naming/AccessorMethodName
  def set_value(value) : Nil
  end

  # ameba:disable Naming/AccessorMethodName
  def set_hidden(hidden : Bool) : Nil
  end
end

def item_selected?(children : Lipgloss::Tree::Children, index : Int32) : Bool
  child = children.at(index)
  child.is_a?(FileNode) && child.name == SELECTED
end

def item_style(children : Lipgloss::Tree::Children, index : Int32) : Lipgloss::Style
  s = default_styles
  return s.selected if item_selected?(children, index)

  s.base
end

def indenter_style(children : Lipgloss::Tree::Children, index : Int32) : Lipgloss::Style
  s = default_styles
  return s.dimmed.background(s.selected.get_background) if item_selected?(children, index)

  s.dimmed
end

def enumerator(children : Lipgloss::Tree::Children, index : Int32) : String
  " │ "
end

def indenter(children : Lipgloss::Tree::Children, index : Int32) : String
  " │ "
end

s = default_styles

t = Lipgloss::Tree.root(DirNode.new("~/charm", true, s))
  .child(
    DirNode.new("ayman", false, s),
    Lipgloss::Tree.root(DirNode.new("bash", true, s))
      .child(
        FileNode.new("/Users/bash/.config/doom-emacs", s),
      ),
    Lipgloss::Tree.root(DirNode.new("carlos", true, s))
      .child(
        Lipgloss::Tree.root(DirNode.new("emotes", true, s))
          .child(
            FileNode.new("/home/caarlos0/Pictures/chefkiss.png", s),
            FileNode.new("/home/caarlos0/Pictures/kekw.png", s),
          ),
      ),
    DirNode.new("maas", false, s),
  )
  .width(30)
  .indenter(->(children : Lipgloss::Tree::Children, index : Int32) { indenter(children, index) })
  .enumerator(->(children : Lipgloss::Tree::Children, index : Int32) { enumerator(children, index) })
  .enumerator_style_func(->(children : Lipgloss::Tree::Children, index : Int32) { indenter_style(children, index) })
  .indenter_style_func(->(children : Lipgloss::Tree::Children, index : Int32) { indenter_style(children, index) })
  .item_style_func(->(children : Lipgloss::Tree::Children, index : Int32) { item_style(children, index) })

puts s.container.render(t.to_s)
