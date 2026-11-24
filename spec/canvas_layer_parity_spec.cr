require "./spec_helper"

# Expected output captured from the Go implementation (vendor/lipgloss @ v2.0.5).
# Covers canvas sizing/resizing/clearing/cells, compositor rendering, hit testing,
# nested layers, and layer geometry.
describe "Lipgloss parity: canvas and layers" do
  it "matches go's canvas cell buffer" do
    cell = ->(content : String) { Ultraviolet::Cell.new(content, 1) }

    canvas = Lipgloss.new_canvas(6, 3)
    canvas.width.should eq(6)
    canvas.height.should eq(3)
    canvas.render.should eq("\n\n")

    canvas.set_cell(0, 0, cell.call("A"))
    canvas.set_cell(5, 2, cell.call("Z"))
    canvas.render.should eq("A\n\n     Z")

    canvas.resize(4, 2)
    canvas.width.should eq(4)
    canvas.height.should eq(2)
    canvas.render.should eq("A\n")

    canvas.clear
    canvas.render.should eq("\n")
  end

  it "matches go's compositor rendering and hit testing" do
    base = Lipgloss.new_layer(Lipgloss::Style.new.width(6).height(3).render("hello"))
    overlay = Lipgloss.new_layer("XX").x(1).y(1).z(2).id("over")

    compositor = Lipgloss.new_compositor(base, overlay)
    compositor.render.should eq("hello\n XX\n")
    base.width.should eq(6)
    base.height.should eq(3)
    base.max_z.should eq(0)

    hit = compositor.hit(1, 1)
    hit.empty?.should be_false
    hit.id.should eq("over")

    miss = compositor.hit(5, 2)
    miss.empty?.should be_true
    miss.id.should eq("")
  end

  it "matches go's nested layers and layer lookup" do
    base = Lipgloss.new_layer(Lipgloss::Style.new.width(6).height(3).render("hello"))
    nested = Lipgloss.new_layer("").add_layers(Lipgloss.new_layer("deep").x(2).y(0).id("deep"))

    compositor = Lipgloss.new_compositor(base, nested)
    compositor.render.should eq("hedeep\n\n")
    compositor.get_layer("deep").should_not be_nil
  end
end
