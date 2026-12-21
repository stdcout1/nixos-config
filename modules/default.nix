{ inputs, pkgs, config,... }:


{
  home.stateVersion = "23.05";
  imports = [
    ./desktop
    ./firefox
    ./dunst
    ./hyprland
    ./niri
    ./fuzzel
    ./waybar
    ./foot
    ./fish
    ./starship
    ./tmux
    ./lf
    ./xdg
    ./scripts
    ./webcord-vencord
    ./spotify
    ./theming
    ./zathura
    ./git
    ./stremio
    ./feynman
    ./hyprlock
    ./hypridle
    # cli
    ./rmapi
    ./nix

    #emulation

    #gaming
    ./steam
    ./minecraft

    #programming
    ./nvim
    ./pi
    ./pi-voice
  ];
}
