{ pkgs, lib, config, ... }:

with lib;

let
  cfg = config.modules.hyprland;
in
{
  options.modules.hyprland = { enable = mkEnableOption "hyprland"; };
  config = mkIf cfg.enable {
    # The compositor module owns everything the session needs, so hosts only
    # enable one module instead of wiring portal/polkit/keyring themselves.
    wayland.windowManager.hyprland = {
      enable = true;
      systemd.enable = true;

      # hyprland still defaults to hyprlang on this home-manager version; pin it
      # so a stateVersion bump cannot silently rewrite the config format.
      configType = "hyprlang";

      settings.exec-once = map (command: escapeShellArgs command) config.desktop.sessionCommands;

      # The shared body carries every keybind; the per-machine files only add
      # hardware that the other host does not have (monitors/nvidia, lid switch).
      extraConfig =
        builtins.readFile ./hyprland.conf
        + optionalString config.desktop.enable (builtins.readFile ./hyprland_desktop.conf)
        + optionalString (!config.desktop.enable) (builtins.readFile ./hyprland_laptop.conf);
    };

    # hypridle's hyprland listener needs hyprctl on its service PATH.
    home.packages = [ pkgs.hyprland ];

    # The NixOS side (programs.hyprland.enable, portal, xwayland, greetd) is
    # wired from modules/system/configuration.nix via system.compositor. XWayland
    # comes from hyprland itself, so niri's xwayland-satellite is not shared.
  };
}
