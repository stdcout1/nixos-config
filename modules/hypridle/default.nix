{ pkgs, lib, config, osConfig, ...}: 

with lib;

let
    cfg = config.modules.hypridle;
    # how this compositor blanks the screen; hyprctl only exists under hyprland
    dpmsOff = if osConfig.system.compositor == "niri"
      then "niri msg action power-off-monitors"
      else "hyprctl dispatch dpms off";
    dpmsOn = if osConfig.system.compositor == "niri"
      then "niri msg action power-on-monitors"
      else "hyprctl dispatch dpms on";
in { 
  options.modules.hypridle = { enable = mkEnableOption "hypridle"; };
  config = mkIf cfg.enable {
      home.packages = [pkgs.hypridle];

      # Generated rather than copied from ./hypridle.conf because the dpms
      # commands are compositor-specific; the rest of the file is verbatim.
      home.file.".config/hypr/hypridle.conf".text = ''
        general {
            lock_cmd = hyprlock                     # dbus/sysd lock command (loginctl lock-session)
            before_sleep_cmd = hyprlock             # command ran before sleep
            ignore_dbus_inhibit = false             # whether to ignore dbus-sent idle-inhibit requests (used by e.g. firefox or steam)
        }

        listener {
            timeout = 300                           # 5 mins
            on-timeout = ${dpmsOff} && hyprlock
            on-resume = ${dpmsOn}                   # command to run when activity is detected after timeout has fired.
        }
      '';
  };
}

