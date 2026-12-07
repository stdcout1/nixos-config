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
      configType = "lua";
      extraConfig =
        builtins.readFile ./hyprland.lua
        + optionalString config.desktop.enable (builtins.readFile ./hyprland_desktop.lua)
        + optionalString (!config.desktop.enable) (builtins.readFile ./hyprland_laptop.lua)
        + ''
          hl.on("hyprland.start", function()
          ${concatMapStrings (command: "  hl.exec_cmd(${builtins.toJSON (escapeShellArgs command)})\n") config.desktop.sessionCommands}end)
        '';
    };

    home.packages = [ pkgs.hyprland ];
  };
}
