# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running `nixos-help`).

{ config, pkgs, lib, ... }:

{
  imports = [ ./default.nix ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager = {
    enable = true; # Easiest to use and most distros use this by default.
    plugins = with pkgs; [
      networkmanager-openconnect
    ];

  };


  # Set your time zone.
  time.timeZone = "America/New_York";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_CA.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkbOptions in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Other programs
  programs.nix-ld.enable = true;




  services.gnome.gnome-keyring.enable = true; #for git auth

  security.pam.services.hyprlock.text = "auth include login";

  programs.niri.enable = config.system.compositor == "niri";
  programs.hyprland.enable = config.system.compositor == "hyprland";

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command =
          "${pkgs.tuigreet}/bin/tuigreet --time --cmd "
          + (if config.system.compositor == "niri" then "niri-session" else "start-hyprland");
        user = "nasir";
      };
    };
  };


  # Hint electrons apps to use wayland...
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # use xwayland-satellite 

  # Configure keymap in X11
  # services.xserver.layout = "us";
  # services.xserver.xkbOptions = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  hardware.bluetooth.enable = true; # enables support for Bluetooth
  hardware.bluetooth.powerOnBoot = true; # powers up the default Bluetooth controller on boot
  services.blueman.enable = true;
  programs.fish.enable = true;



  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.nasir = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "power" "audio" ]; # Enable ‘sudo’ for the user.
    shell = pkgs.fish;
  };
  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    brightnessctl
    dunst
    libnotify
    wl-clipboard
    playerctl
    jq
    tuigreet
    cachix # maybe we install at user levl?
  ];

  # xdg.portal.enable = true;
  # xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Fonts

  fonts.packages = with pkgs; [
    noto-fonts
    fira-code
    font-awesome
    nerd-fonts.jetbrains-mono
    kawkab-mono-font # arabic fallback
  ];

  # Kawkab Mono is the arabic fallback for the mono fonts this config actually
  # uses (foot, fuzzel, waybar, dunst, rofi, hyprlock). It is deliberately *not*
  # a global arabic preference: sans/serif arabic text keeps DejaVu/Noto.
  #   * a mono family request that asks for arabic (lang=ar) resolves to Kawkab;
  #   * the mono families get Kawkab Mono appended weakly, so it is tried after
  #     the latin glyphs of JetBrains Mono but before DejaVu in the fallback list.
  fonts.fontconfig = {
    defaultFonts.monospace = [
      "JetBrainsMono Nerd Font"
      "Kawkab Mono"
    ];
    localConf = ''
      <?xml version="1.0"?>
      <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
      <fontconfig>
        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test name="family" compare="eq" ignore-blanks="true">
            <string>monospace</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Kawkab Mono</string>
          </edit>
        </match>
        <match target="pattern">
          <test name="lang" compare="contains">
            <string>ar</string>
          </test>
          <test name="family" compare="eq" ignore-blanks="true">
            <string>DejaVu Sans Mono</string>
          </test>
          <edit name="family" mode="prepend" binding="strong">
            <string>Kawkab Mono</string>
          </edit>
        </match>
        <match target="pattern">
          <test name="family" compare="eq" ignore-blanks="true">
            <string>JetBrainsMono Nerd Font</string>
          </test>
          <edit name="family" mode="append" binding="weak">
            <string>Kawkab Mono</string>
          </edit>
        </match>
        <match target="pattern">
          <test name="family" compare="eq" ignore-blanks="true">
            <string>JetBrainsMono Nerd Font Mono</string>
          </test>
          <edit name="family" mode="append" binding="weak">
            <string>Kawkab Mono</string>
          </edit>
        </match>
        <match target="pattern">
          <test name="family" compare="eq" ignore-blanks="true">
            <string>monospace</string>
          </test>
          <edit name="family" mode="append" binding="weak">
            <string>Kawkab Mono</string>
          </edit>
        </match>
      </fontconfig>
    '';
  };

  nix = {
    settings = {
      allowed-users = [ "nasir" ];
      substituters = [
        "https://nix-community.cachix.org"
        "https://niri-epireyn.cachix.org"
        "https://cache.numtide.com"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "niri-epireyn.cachix.org-1:tlVyFN7CtsDT+ZcLPS+ekFWeT1X6X4OqvWqbBMyIzFA="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
    package = pkgs.nixVersions.stable;
    extraOptions = ''
      experimental-features = nix-command flakes  
      trusted-users = root nasir
    '';
  };

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  # i was told to add this..
  environment.pathsToLink = [ "/share/applications" "/share/xdg-desktop-portal" ];


  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?

}

