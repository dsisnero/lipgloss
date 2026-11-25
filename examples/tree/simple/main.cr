require "../../../src/lipgloss"

# Upstream: examples/tree/simple — a tree with the default enumerator and
# indenter, mixing root leaves and nested trees.

t = Lipgloss::Tree.root(".")
  .child("macOS")
  .child(
    Lipgloss::Tree.new
      .root("Linux")
      .child("NixOS")
      .child("Arch Linux (btw)")
      .child("Void Linux"),
  )
  .child(
    Lipgloss::Tree.new
      .root("BSD")
      .child("FreeBSD")
      .child("OpenBSD"),
  )

Lipgloss.println(t)
