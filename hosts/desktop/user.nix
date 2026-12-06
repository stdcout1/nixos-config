{ config, lib, inputs, ... }:

{
  imports = [ ../../modules/default.nix ];

  # Desktop: two external monitors, no lid, no fingerprint, nvidia.
  config.desktop.enable = true;

  config.modules = {
    # compositor -- pick exactly one, see modules/desktop/default.nix
    niri.enable = true;
    # hyprland.enable = true;

    # the session itself (started by both compositors)
    hyprlock.enable = true;
    hypridle.enable = true;

    # gui
    firefox.enable = true;
    dunst.enable = true;
    # rofi-wayland.enable = true;
    fuzzel.enable = true;
    waybar.enable = true;
    foot.enable = true;
    fish.enable = true;
    tmux.enable = true;
    starship.enable = true;
    lf.enable = true;
    scripts.enable = true;
    webcord-vencord.enable = true;
    spotify.enable = true;
    theming.enable = true;
    xdg.enable = true;
    zathura.enable = true;
    nvim.enable = true;
    git.enable = true;
    stremio.enable = true;
    steam.enable = true;
    minecraft.enable = true;
  };
}
