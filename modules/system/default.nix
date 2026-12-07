{ lib, ... }:

with lib;

{
  options.system.compositor = mkOption {
    type = types.enum [ "niri" "hyprland" ];
    default = "niri";
    description = ''
      Wayland compositor to configure this machine for. The matching module
      must also be enabled in hosts/<host>/user.nix.
    '';
  };
}
