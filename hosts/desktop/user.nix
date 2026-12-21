{ config, lib, inputs, ... }:

{
  imports = [ ../../modules/default.nix ];

  config.desktop.enable = true;

  config.modules = {
    niri.enable = true;
    # hyprland.enable = true;

    hyprlock.enable = true;
    hypridle.enable = true;

    # gui
    firefox.enable = true;
    dunst.enable = true;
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

    pi.enable = true;
    pi-voice.enable = true;
    feynman.enable = true;
  };
}
