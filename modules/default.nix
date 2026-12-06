{ inputs, pkgs, config,... }:


{
  home.stateVersion = "23.05";
  imports = [
    # shared session glue: assertions + programs every compositor needs
    ./desktop
    # gui
    ./firefox
    ./dunst
    ./hyprland
    ./niri
    ./rofi-wayland
    ./fuzzel
    ./bemenu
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
    ./jetbrains
    ./nvim
    ./pi
  ];
}
