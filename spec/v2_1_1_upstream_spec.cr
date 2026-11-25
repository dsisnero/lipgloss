require "./spec_helper"

# Ports of the tests Go added in v2.1.0/v2.1.1 (the pin this repo tracks).
# Each example mirrors its Go test: same inputs, same assertions, same goldens.
describe "Lipgloss parity: v2.1.1 upstream tests" do
  describe "Render" do
    # Go: embedded_ansi_test.go TestSpaceStylerPreservesEmbeddedANSI.
    it "preserves embedded ansi when styling spaces" do
      {"strikethrough" => Lipgloss::Style.new.strikethrough,
       "underline"     => Lipgloss::Style.new.underline}.each do |name, style|
        inner = Lipgloss::Style.new.bold.render("hi")
        got = style.render(inner)

        Lipgloss.width(got).should eq(2), "#{name}: visible width (embedded ANSI leaked as text): #{got.inspect}"
        got.should contain("\e[1m"), "#{name}: embedded bold sequence was mangled: #{got.inspect}"
      end
    end

    # Go: style_test.go TestInlinePreservesWordBoundaries.
    it "keeps word boundaries in inline mode" do
      test_style = Lipgloss::Style.new.inline

      test_style.render("hello\nworld").should eq("hello world")
      test_style.render("hello\r\nworld").should eq("hello world")
      test_style.render("a\n\nb").should eq("a  b")
    end

    # Go: style_test.go TestMarginBackground.
    it "terminates the margin background on each line" do
      s = Lipgloss::Style.new.margin_background(Lipgloss.color("9")).margin(1, 0)
      s.render("hi").should eq("\e[101m  \e[m\nhi\n\e[101m  \e[m")
    end

    # Go: style_test.go TestUnsetUnderlineAllowsInheritance.
    it "lets an unset underline be inherited" do
      parent = Lipgloss::Style.new.underline

      explicit_off = Lipgloss::Style.new.underline(false).inherit(parent)
      explicit_off.underline?.should be_false

      unset = Lipgloss::Style.new.underline.unset_underline.inherit(parent)
      unset.underline?.should be_true
    end

    # Go: attrs_test.go TestBoolPropsBeyond32Bits.
    it "reads bool props past the 32nd bit" do
      s = Lipgloss::Style.new.border_style(Lipgloss::Border.normal).border_left.inline
      s.border_left?.should be_true
      s.inline?.should be_true

      s = s.border_left(false).inline(false)
      s.border_left?.should be_false
      s.inline?.should be_false
    end
  end

  describe "Color" do
    # Go: color_test.go TestIsDarkColor.
    it "detects dark colors by CIELAB lightness" do
      cases = [
        {"black", "#000000", true},
        {"white", "#FFFFFF", false},
        {"pure-blue-issue-743", "#0000FF", true},
        {"pure-green", "#00FF00", false},
        {"pure-red", "#FF0000", false},
        {"mid-gray", "#808080", false},
        {"gray-just-dark", "#767676", true},
        {"gray-just-light", "#777777", false},
        {"solarized-dark-background", "#002B36", true},
        {"solarized-light-background", "#FDF6E3", false},
        {"dracula-background", "#282A36", true},
      ]

      cases.each do |(name, hex, dark)|
        Lipgloss.dark_color?(Lipgloss::Color.from_hex(hex)).should eq(dark), name.to_s
      end
    end

    # Go: color_test.go TestRGBColorRGBA — RGBColor.RGBA duplicates the 8-bit
    # channel (`r | r<<8`) rather than shifting it.
    it "reports 16-bit color.RGBA channels for RGBColor" do
      256.times do |value|
        c = Lipgloss::Color.rgb(value, value * 3 % 256, value * 7 % 256)
        r, g, b, a = c.rgba

        {c.to_rgb[0] => r, c.to_rgb[1] => g, c.to_rgb[2] => b}.each do |eight, sixteen|
          sixteen.should eq((eight.to_u32 * 0x101_u32) & 0xFFFF_u32), "value #{value}"
        end
        a.should eq(0xFFFF_u32)
      end
    end

    # Go: color_test.go TestRGBColorNormalizedWhite — colorful.MakeColor reads
    # the 16-bit channels and divides by 0xffff, so white must land on exactly
    # 1.0. Checked through the public RGBA surface, which is what feeds it.
    it "normalizes white to 1.0" do
      r, g, b, a = Lipgloss::Color.rgb(255, 255, 255).rgba
      [r, g, b].each { |channel| (channel.to_f64 / 0xFFFF_u32).should eq(1.0) }
      a.should eq(0xFFFF_u32)
    end
  end

  describe "List" do
    # Go: list/enumerator.go Alphabet is bijective base-26; check the boundary
    # past "Z" that the old formula got wrong.
    it "labels items past Z with two letters" do
      items = Lipgloss::Tree.new.child("a", "b").children

      Lipgloss::List.alphabet(items, 25).should eq("Z.")
      Lipgloss::List.alphabet(items, 26).should eq("AA.")
      Lipgloss::List.alphabet(items, 27).should eq("AB.")
      Lipgloss::List.alphabet(items, 51).should eq("AZ.")
      Lipgloss::List.alphabet(items, 52).should eq("BA.")
      Lipgloss::List.alphabet(items, 701).should eq("ZZ.")
      Lipgloss::List.alphabet(items, 702).should eq("AAA.")
    end
  end

  describe "Table" do
    # Go: table/table_test.go TestFitContent. Width(120) is the cap; in
    # fit-content mode the table shrinks to its content width unless the content
    # is wider than the cap.
    it "renders at content width with FitContent" do
      max_width = 120
      table_style = ->(row : Int32, _col : Int32) do
        if row == Lipgloss::StyleTable::HEADER_ROW
          Lipgloss::Style.new.padding(0, 1).align_horizontal(Lipgloss::Position::Center)
        else
          Lipgloss::Style.new.padding(0, 1)
        end
      end

      narrow = [
        {"Chinese", "Nǐn hǎo", "Nǐ hǎo"},
        {"French", "Bonjour", "Salut"},
        {"Spanish", "Hola", "¿Qué tal?"},
      ]
      wide = [
        {"English", "Good morning, I truly hope that you are having a wonderful and relaxing day so far", "Hey there, how is absolutely everything going for you today?"},
        {"French", "Bonjour, j'espère sincèrement que vous passez une journée merveilleuse et reposante", "Salut, comment se passe vraiment toute ta journée jusqu'ici?"},
        {"Spanish", "Buenos días, espero de verdad que esté teniendo un día maravilloso y muy relajante", "Hola, ¿cómo va absolutamente todo por aquí el día de hoy?"},
      ]

      golden_dir = File.join(__DIR__, "..", "vendor", "lipgloss", "table", "testdata", "TestFitContent")

      {
        {"narrow-default", narrow, false, max_width},
        {"narrow-fit-content", narrow, true, 34},
        {"wide-default", wide, false, max_width},
        {"wide-fit-content", wide, true, max_width},
      }.each do |(name, data, fit, want_width)|
        table = Lipgloss::StyleTable::Table.new
          .width(max_width)
          .style_func(table_style)
          .border(Lipgloss::Border.normal)
          .headers("LANGUAGE", "FORMAL", "INFORMAL")
        data.each { |row| table = table.row(row.to_a) }
        table = table.fit_content if fit

        rendered = table.string
        Lipgloss.width(rendered).should eq(want_width), "#{name}: table width"
        rendered.should eq(File.read(File.join(golden_dir, "#{name}.golden"))), name.to_s
      end
    end
  end

  describe "Tree" do
    # Go: tree/tree_test.go TestTreeOffsetAsymmetric.
    it "skips from both ends with an asymmetric offset" do
      tr = Lipgloss::Tree.new.child("Duck", "Duck", "Duck", "Goose", "Duck").offset(2, 1)
      got = tr.to_s

      got.should contain("Duck")
      got.should contain("Goose")
      got.scan("Duck").size.should eq(1), "Offset(2,1) output:\n#{got}"
    end

    # Go: tree/tree_test.go TestNilValues.
    it "treats nil values as empty strings" do
      Lipgloss::Tree.new_leaf(nil).value.should eq("")

      leaf = Lipgloss::Tree.new_leaf("value")
      leaf.value = nil
      leaf.value.should eq("")

      Lipgloss::Tree.root(nil).value.should eq("")

      tree = Lipgloss::Tree.root("value")
      tree.value = nil
      tree.value.should eq("")
    end

    # Go: tree/tree_test.go TestTreeOffsetClampsNegative.
    it "clamps a negative offset to zero" do
      got = Lipgloss::Tree.new.child("a", "b", "c").offset(-5, -5).to_s
      {"a", "b", "c"}.each { |want| got.should contain(want) }
    end
  end
end
