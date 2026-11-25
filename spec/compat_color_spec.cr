require "./spec_helper"

# Go's `compat` package has no tests of its own, so this mirrors its contract
# directly: `HasDarkBackground` and `Profile` are plain globals that the compat
# colour types read, and those types satisfy `color.Color` through RGBA, so they
# always render as a truecolor SGR built from the resolved channels.
#
# Expected strings captured from Go at the v2.1.1 pin.
describe "Lipgloss parity: compat color" do
  it "exposes mutable globals like go" do
    original_dark = Lipgloss::Compat.has_dark_background
    original_profile = Lipgloss::Compat.profile

    begin
      Lipgloss::Compat.has_dark_background = false
      Lipgloss::Compat.has_dark_background.should be_false

      Lipgloss::Compat.has_dark_background = true
      Lipgloss::Compat.has_dark_background.should be_true

      Lipgloss::Compat.profile = Lipgloss::ColorProfile::ANSI
      Lipgloss::Compat.profile.should eq(Lipgloss::ColorProfile::ANSI)
    ensure
      Lipgloss::Compat.has_dark_background = original_dark
      Lipgloss::Compat.profile = original_profile
    end
  end

  it "selects adaptive colors using the compat background mode" do
    original_dark = Lipgloss::Compat.has_dark_background

    begin
      adaptive = Lipgloss::Compat::AdaptiveColor.new(
        Lipgloss::Color.from_hex("#112233"),
        Lipgloss::Color.from_hex("#AABBCC")
      )

      Lipgloss::Compat.has_dark_background = false
      adaptive.resolve.to_rgb.should eq({17, 34, 51})

      Lipgloss::Compat.has_dark_background = true
      adaptive.resolve.to_rgb.should eq({170, 187, 204})
    ensure
      Lipgloss::Compat.has_dark_background = original_dark
    end
  end

  # Captured from Go: `NewStyle().Foreground(<compat colour>).Render("x")` for
  # each profile/darkness combination.
  it "renders compat colors through RGBA like go" do
    adaptive = Lipgloss::AdaptiveColor.new(
      Lipgloss.color("1").as(Lipgloss::Color),
      Lipgloss.color("9").as(Lipgloss::Color)
    )
    complete = Lipgloss::CompleteColor.new(
      ansi: Lipgloss.color("4").as(Lipgloss::Color),
      ansi256: Lipgloss.color("62").as(Lipgloss::Color),
      true_color: Lipgloss::Color.from_hex("#123456")
    )
    complete_adaptive = Lipgloss::CompleteAdaptiveColor.new(
      Lipgloss::CompleteColor.new(
        ansi: Lipgloss.color("8").as(Lipgloss::Color),
        ansi256: Lipgloss.color("59").as(Lipgloss::Color),
        true_color: Lipgloss::Color.from_hex("#111111")
      ),
      Lipgloss::CompleteColor.new(
        ansi: Lipgloss.color("0").as(Lipgloss::Color),
        ansi256: Lipgloss.color("60").as(Lipgloss::Color),
        true_color: Lipgloss::Color.from_hex("#222222")
      )
    )

    original_dark = Lipgloss::Compat.has_dark_background
    original_profile = Lipgloss::Compat.profile

    begin
      {
        {Lipgloss::ColorProfile::TrueColor, true, "\e[38;2;255;0;0m", "\e[38;2;18;52;86m", "\e[38;2;34;34;34m"},
        {Lipgloss::ColorProfile::TrueColor, false, "\e[38;2;128;0;0m", "\e[38;2;18;52;86m", "\e[38;2;17;17;17m"},
        {Lipgloss::ColorProfile::ANSI256, true, "\e[38;2;255;0;0m", "\e[38;2;95;95;215m", "\e[38;2;95;95;135m"},
        {Lipgloss::ColorProfile::ANSI256, false, "\e[38;2;128;0;0m", "\e[38;2;95;95;215m", "\e[38;2;95;95;95m"},
        {Lipgloss::ColorProfile::ANSI, true, "\e[38;2;255;0;0m", "\e[38;2;0;0;128m", "\e[38;2;0;0;0m"},
        {Lipgloss::ColorProfile::ANSI, false, "\e[38;2;128;0;0m", "\e[38;2;0;0;128m", "\e[38;2;128;128;128m"},
        {Lipgloss::ColorProfile::NoTTY, true, "\e[38;2;255;0;0m", "\e[38;2;0;0;0m", "\e[38;2;0;0;0m"},
        {Lipgloss::ColorProfile::NoTTY, false, "\e[38;2;128;0;0m", "\e[38;2;0;0;0m", "\e[38;2;0;0;0m"},
      }.each do |(profile, dark, adaptive_want, complete_want, complete_adaptive_want)|
        Lipgloss::Compat.profile = profile
        Lipgloss::Compat.has_dark_background = dark

        Lipgloss::Style.new.foreground(adaptive).render("x").should eq("#{adaptive_want}x\e[m")
        Lipgloss::Style.new.foreground(complete).render("x").should eq("#{complete_want}x\e[m")
        Lipgloss::Style.new.foreground(complete_adaptive).render("x").should eq("#{complete_adaptive_want}x\e[m")
      end
    ensure
      Lipgloss::Compat.has_dark_background = original_dark
      Lipgloss::Compat.profile = original_profile
    end
  end
end
