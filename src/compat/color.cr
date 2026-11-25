module Lipgloss
  # Compat mirrors Go's lipgloss/compat package behavior by exposing mutable
  # global profile/background settings and color helper types.
  module Compat
    alias AdaptiveColor = Lipgloss::AdaptiveColor
    alias CompleteColor = Lipgloss::CompleteColor
    alias CompleteAdaptiveColor = Lipgloss::CompleteAdaptiveColor

    # Go parity: compat/color.go's HasDarkBackground, including the NO_COLOR
    # short-circuit (v2.1.1, lipgloss#692). The value is shared with the root
    # module, which is where the memoized query lives.
    def self.has_dark_background : Bool
      Lipgloss.has_dark_background?
    end

    def self.has_dark_background=(value : Bool)
      Lipgloss.has_dark_background = value
    end

    # Go parity: compat/color.go's `Profile` is whatever colorprofile.Detect
    # resolved for the terminal. Crystal's writer already runs that detection, so
    # the default is the writer's profile; an explicit assignment (as specs and
    # callers do) overrides it.
    @@profile : ColorProfile? = nil

    def self.profile : ColorProfile
      value = @@profile
      return value unless value.nil?
      detected = Lipgloss.writer_profile
      @@profile = detected
      detected
    end

    def self.profile=(value : ColorProfile) : ColorProfile
      @@profile = value
    end

    # Go runs both detections in `init`; Crystal defers them to first use (see
    # `Lipgloss.has_dark_background?` and `Compat.profile`), which keeps requiring
    # the library free of terminal side effects without changing the values.
  end
end
