{ pkgs, lib, config, ... }:

with lib;

let
  cfg = config.modules.hyprland;
in
{
  options.modules.hyprland = { enable = mkEnableOption "hyprland"; };
  config = mkIf cfg.enable {
    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;
      configType = "hyprlang";
      settings.exec-once = map (command: escapeShellArgs command) config.desktop.sessionCommands;
      extraConfig =
        builtins.readFile ./hyprland.conf
        + optionalString config.desktop.enable (builtins.readFile ./hyprland_desktop.conf)
        + optionalString (!config.desktop.enable) (builtins.readFile ./hyprland_laptop.conf);
    };

    home.packages = [ pkgs.hyprland ];
  };
}
