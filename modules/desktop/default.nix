{ pkgs, lib, config, osConfig, ... }:

with lib;

let
  cfg = config.desktop;
  # compositor this home-manager profile was configured for, set system-side in
  # hosts/<host>/system.nix
  compositor = osConfig.system.compositor;
  awww-randomize = pkgs.writeShellScriptBin "awww-randomize" ''${builtins.readFile ./awww-randomize.sh}'';
in
{
  options.desktop = {
    enable = mkEnableOption ''
      desktop-machine mode: external monitors, no lid switch, no fingerprint
      sensor, nvidia environment. Laptops leave this off.
    '';

    wallpaperDir = mkOption {
      type = types.str;
      default = "${config.home.homeDirectory}/stuff/pictures";
      description = "Directory that awww-randomize rotates wallpapers from.";
    };

    sessionCommands = mkOption {
      type = types.listOf (types.listOf types.str);
      default = [
        [ "hypridle" ]
        [ "awww-daemon" ]
        [ "adthand-dameon" ]
        [ "awww-randomize" cfg.wallpaperDir ]
        [ "waybar" ]
        [ "dunst" ]
      ];
      description = ''
        Programs to start with the graphical session, as argv lists. Both the
        niri and the hyprland module consume this, so the two compositors start
        the same session instead of drifting apart. Compositor-specific extras
        (niri's xwayland-satellite) are added by the compositor module.
      '';
    };
  };

  config = {
    assertions = [
      {
        assertion = !(config.modules.niri.enable && config.modules.hyprland.enable);
        message = ''
          modules.niri and modules.hyprland are mutually exclusive.
          Enable exactly one compositor in hosts/<host>/user.nix.
        '';
      }
      {
        assertion = compositor != "niri" || config.modules.niri.enable;
        message = ''
          hosts/<host>/system.nix sets system.compositor = "niri", but
          modules.niri.enable is false. Enable it in hosts/<host>/user.nix.
        '';
      }
      {
        assertion = compositor != "hyprland" || config.modules.hyprland.enable;
        message = ''
          hosts/<host>/system.nix sets system.compositor = "hyprland", but
          modules.hyprland.enable is false. Enable it in hosts/<host>/user.nix.
        '';
      }
    ];

    # Needed by every compositor, not by one of them in particular.
    home.packages = with pkgs; [
      awww
      wl-clipboard
      awww-randomize
    ];
  };
}
