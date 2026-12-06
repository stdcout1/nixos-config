{ lib, ... }:

with lib;

{
  # Which compositor this machine is set up for. Hosts set it in
  # hosts/<host>/system.nix; the compositor modules and the home-manager
  # desktop module read it (over osConfig) instead of guessing from hostnames.
  options.system.compositor = mkOption {
    type = types.enum [ "niri" "hyprland" ];
    default = "niri";
    description = ''
      Wayland compositor to configure this machine for. The matching module
      must also be enabled in hosts/<host>/user.nix (asserted by modules/desktop).
    '';
  };
}
