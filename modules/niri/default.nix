{ inputs, pkgs, lib, config, ... }:

with lib;


let
  cfg = config.modules.niri;
  desktop = config.desktop;

  #function stolen from https://github.com/sodiboo/system/blob/main/personal/niri.mod.nix

  binds =
    { suffixes
    , prefixes
    , substitutions ? { }
    ,
    }:
    let
      replacer = replaceStrings (attrNames substitutions) (attrValues substitutions);
      format =
        prefix: suffix:
        let
          actual-suffix =
            if isList suffix.action then
              {
                action = head suffix.action;
                args = tail suffix.action;
              }
            else
              {
                inherit (suffix) action;
                args = [ ];
              };

          action = replacer "${prefix.action}-${actual-suffix.action}";
        in
        {
          name = "${prefix.key}+${suffix.key}";
          value.action.${action} = actual-suffix.args;
        };
      pairs =
        attrs: fn:
        concatMap
          (
            key:
            fn {
              inherit key;
              action = attrs.${key};
            }
          )
          (attrNames attrs);
    in
    listToAttrs (pairs prefixes (prefix: pairs suffixes (suffix: [ (format prefix suffix) ])));
in
{
  imports = [
    inputs.niri.homeModules.niri
  ];
  options.modules.niri = { enable = mkEnableOption "niri"; };
  config = mkIf cfg.enable {
    # The system side (programs.niri.enable, portal, polkit, pam) is wired from
    # modules/system/configuration.nix via system.compositor, not from here:
    # home-manager cannot set NixOS options.
    home.packages = [
      pkgs.xwayland-satellite
    ];
    programs.niri = {
      enable = true;
      settings = {
        # xwayland-satellite is niri's XWayland; hyprland brings its own.
        spawn-at-startup = map (command: { inherit command; })
          (desktop.sessionCommands ++ [ [ "xwayland-satellite" ] ]);

        # Monitor layout is per-machine: the laptop has one internal panel at
        # scale 2, the desktop has two 1080p panels side by side (same geometry
        # as the `monitor=`/`workspace=` lines in hyprland_desktop.conf).
        outputs = mkMerge [
          (mkIf (!desktop.enable) {
            "eDP-1" = {
              scale = 2;
              backdrop-color = "#111111";
              background-color = "#111111";
            };
          })
          (mkIf desktop.enable {
            "DP-2" = {
              mode = {
                width = 1920;
                height = 1080;
                refresh = 144.0;
              };
              position = {
                x = -1920;
                y = 0;
              };
              backdrop-color = "#111111";
              background-color = "#111111";
            };
            "HDMI-A-1" = {
              mode = {
                width = 1920;
                height = 1080;
                refresh = 144.0;
              };
              position = {
                x = 0;
                y = 0;
              };
              backdrop-color = "#111111";
              background-color = "#111111";
            };
          })
        ];

        # niri's first *used* workspace is 2 (see the workspace binds below), so
        # mirror hyprland's `workspace = 2, monitor:DP-2, default:true` there.
        workspaces = mkIf desktop.enable {
          "2" = {
            open-on-output = "DP-2";
          };
          "3" = {
            open-on-output = "HDMI-A-1";
          };
        };

        input = {
          touchpad = {
            tap = true;
            natural-scroll = true;
            dwt = true;
            click-method = "clickfinger";
          };
          # mod-key = "Alt";
        };

        environment = {
          DISPLAY = ":0";
        } // optionalAttrs desktop.enable {
          # nvidia, mirroring modules/hyprland/hyprland_desktop.conf
          LIBVA_DRIVER_NAME = "nvidia";
          GBM_BACKEND = "nvidia-drm";
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          WLR_NO_HARDWARE_CURSORS = "1";
        };
        prefer-no-csd = true;


        layout = {
          background-color = "#111111";
          gaps = 2;
          border.width = 4;
          always-center-single-column = true;
          empty-workspace-above-first = true;

          # fog of war
          focus-ring = {
            enable = false;
          };
          border.active.gradient = {
            from = "red";
            to = "blue";
            in' = "oklch shorter hue";
          };

          shadow.enable = true;
          # default-column-display = "tabbed";

          tab-indicator = {
            position = "top";
            gaps-between-tabs = 10;

            # hide-when-single-tab = true;
            # place-within-tab = true;

            # active.color = "red";
          };

        };
        hotkey-overlay.skip-at-startup = true;

        screenshot-path = "~/stuff/pictures/screenshots/%Y-%m-%dT%H:%M:%S.png";

        # The lid switch only exists on the laptop; binding it on the desktop
        # made niri hibernate the desktop on an event that never fires.
        switch-events = mkIf (!desktop.enable) {
          lid-close.action.spawn = [ "sh" "-c" "systemctl" "hibernate" ];
        };

        binds =
          with config.lib.niri.actions;
          let
            sh = spawn "sh" "-c";
          in
          lib.attrsets.mergeAttrsList [
            {
              "Mod+T".action = spawn "foot";
              "Mod+D".action = spawn "fuzzel";

              "Mod+S".action = sh ''fd -e pdf -e djvu -e epub . ~ | fuzzel -d --width 80 --prompt "Open with Zathura:" \ | xargs -r -d '\n' -I {} zathura "{}"'';

              "Mod+L".action = spawn "hyprlock";

              "Mod+O".action = toggle-overview;

              "Print".action.screenshot = [];
              "Mod+Shift+S".action.screenshot-screen = [ ];
              "Mod+Print".action.screenshot-window = [];

              "Mod+Insert".action = set-dynamic-cast-window;
              "Mod+Shift+Insert".action = set-dynamic-cast-monitor;
              "Mod+Delete".action = clear-dynamic-cast-target;

              "XF86AudioRaiseVolume".action = sh "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+";
              "XF86AudioLowerVolume".action = sh "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
              "XF86AudioMute".action = sh "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";

              "XF86MonBrightnessUp".action = sh "brightnessctl set +10%";
              "XF86MonBrightnessDown".action = sh "brightnessctl set -10%";

              "XF86AudioPlay".action = sh ''playerctl --player playerctld play-pause'';

              "Mod+Q".action = close-window;

              "Mod+Space".action = toggle-column-tabbed-display;

              "XF86AudioNext".action = focus-column-right;
              "XF86AudioPrev".action = focus-column-left;

              "Mod+Tab".action = focus-window-down-or-column-right;
              "Mod+Shift+Tab".action = focus-window-up-or-column-left;

              "Mod+V".action = toggle-window-floating;
            }
            # set up move controls for windows. 
            (binds {
              suffixes."Left" = "column-left";
              suffixes."Down" = "window-down";
              suffixes."Up" = "window-up";
              suffixes."Right" = "column-right";
              prefixes."Mod" = "focus";
              prefixes."Mod+Shift" = "move";
              prefixes."Mod+Ctrl" = "focus-monitor";
              prefixes."Mod+Shift+Ctrl" = "move-window-to-monitor";
              substitutions."monitor-column" = "monitor";
              substitutions."monitor-window" = "monitor";
            })

            #i dont really use these but what the heck
            (binds {
              suffixes."Home" = "first";
              suffixes."End" = "last";
              prefixes."Mod" = "focus-column";
              prefixes."Mod+Ctrl" = "move-column-to";
            })

            (binds {
              suffixes."U" = "workspace-down";
              suffixes."I" = "workspace-up";
              prefixes."Mod" = "focus";
              prefixes."Mod+Shift" = "move-window-to";
              prefixes."Mod+Ctrl" = "move";
            })

            #just like hyprland!
            (binds {
              suffixes = builtins.listToAttrs (
                map
                  (n: {
                    name = toString n;
                    value = [
                      "workspace"
                      (n + 1)
                    ]; # workspace 1 is empty; workspace 2 is the logical first.
                  })
                  (range 1 9)
              );
              prefixes."Mod" = "focus";
              prefixes."Mod+Ctrl" = "move-window-to";
            })

            {
              "Mod+Comma".action = consume-window-into-column;
              "Mod+Period".action = expel-window-from-column;

              "Mod+R".action = switch-preset-column-width;
              "Mod+F".action = maximize-column;
              "Mod+Shift+F".action = fullscreen-window;
              "Mod+C".action = center-column;

              "Mod+Minus".action = set-column-width "-10%";
              "Mod+Plus".action = set-column-width "+10%";
              "Mod+Shift+Minus".action = set-window-height "-10%";
              "Mod+Shift+Plus".action = set-window-height "+10%";

              "Mod+Shift+Escape".action = toggle-keyboard-shortcuts-inhibit;
              "Mod+Shift+M".action = quit;
              "Mod+Shift+P".action = power-off-monitors;
            }
          ];

        gestures.dnd-edge-view-scroll = {
          trigger-width = 64;
          delay-ms = 250;
          max-speed = 12000;
        };

      };

    };
  };
}
