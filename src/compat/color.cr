module Lipgloss
  # Compat mirrors Go's lipgloss/compat package behavior by exposing mutable
  # global profile/background settings and color helper types.
  module Compat
    alias AdaptiveColor = Lipgloss::AdaptiveColor
    alias CompleteColor = Lipgloss::CompleteColor
    alias CompleteAdaptiveColor = Lipgloss::CompleteAdaptiveColor

    # Go parity (v2.1.1, lipgloss#692): with NO_COLOR set (any non-empty value)
    # the background is reported as light and no query is attempted. Crystal has
    # no init-time terminal query at all, so there is nothing to skip.
    def self.has_dark_background : Bool
      no_color = ENV["NO_COLOR"]?
      return false if no_color && !no_color.empty?
      Lipgloss.has_dark_background?
    end

    def self.has_dark_background=(value : Bool)
      Lipgloss.has_dark_background = value
    end

    def self.profile : ColorProfile
      StyleRenderer.default.color_profile
    end

    def self.profile=(value : ColorProfile)
      StyleRenderer.default.color_profile = value
    end

    # Initialize defaults from current runtime state.
    self.has_dark_background = Lipgloss.has_dark_background?
    self.profile = StyleRenderer.default.color_profile
  end
end
