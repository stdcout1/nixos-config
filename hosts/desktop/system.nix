{
  # Session type for this machine. modules/system/configuration.nix turns this
  # into programs.niri.enable / programs.hyprland.enable (portal, polkit,
  # xwayland, greetd session), and modules/desktop asserts that the matching
  # modules.<compositor>.enable is set in hosts/desktop/user.nix.
  system.compositor = "niri";
}
