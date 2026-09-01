{ config, pkgs, lib, dms ? null, ... }:

let
  cfg = config.modules.hypr;
in
{
  options.modules.hypr = {
    enable = lib.mkEnableOption "Hyprland + DankMaterialShell configuration";

    # Binaries stay system packages (system hyprland uses nixGL wrapper for the
    # GPU stack; HM only installs fallbacks when the system lacks them).
    installHyprland = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Hyprland from nixpkgs via home-manager (system does not provide it)";
    };

    installDms = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install DankMaterialShell from the dms flake via home-manager (system does not provide it)";
    };

    dms.settings = lib.mkOption {
      type = lib.types.attrs;
      description = "DankMaterialShell settings (modules/hypr/dms-settings.json is the default source)";
      default = builtins.fromJSON (builtins.readFile ./dms-settings.json);
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.isLinux;
        message = "Hyprland is only supported on Linux";
      }
      {
        assertion = !cfg.installDms || dms != null;
        message = "installDms requires the dms flake input (extraSpecialArgs dms)";
      }
    ];

    home.packages = (lib.optionals cfg.installHyprland [ pkgs.hyprland ])
      ++ (lib.optionals cfg.installDms [
        dms.packages.${pkgs.system}.default
        dms.packages.${pkgs.system}.quickshell
      ]);

    # Hyprland config fully generated from Nix via the home-manager module.
    # NOTE: system hyprland 0.56 loads hyprland.lua if present, else
    # hyprland.conf (hyprlang, deprecated but supported).
    wayland.windowManager.hyprland = {
      enable = true;
      package = null; # system package (nixGL wrapper)
      configType = "hyprlang";

      settings = {
        monitor = [ ", preferred, auto, auto" ];

        env = [
          "XCURSOR_SIZE, 24"
          "HYPRCURSOR_SIZE, 24"
          "QT_QPA_PLATFORM, wayland"
        ];

        exec-once = [ "dms run" "thunar --daemon" ];

        general = {
          gaps_in = 5;
          gaps_out = 20;
          border_size = 2;
          "col.active_border" = "rgba(8caaeeff) rgba(ca9ee6ff) 45deg";
          "col.inactive_border" = "rgba(838ba7aa)";
          resize_on_border = false;
          allow_tearing = false;
          layout = "dwindle";
        };

        decoration = {
          rounding = 10;
          rounding_power = 2;
          active_opacity = 1.0;
          inactive_opacity = 1.0;
          shadow = {
            enabled = true;
            range = 4;
            render_power = 3;
            color = "rgba(ee1a1a1a)";
          };
          blur = {
            enabled = true;
            size = 3;
            passes = 1;
            vibrancy = 0.1696;
          };
        };

        animations = {
          enabled = true;
          bezier = [
            "easeOutQuint, 0.23, 1, 0.32, 1"
            "easeInOutCubic, 0.65, 0.05, 0.36, 1"
            "linear, 0, 0, 1, 1"
            "almostLinear, 0.5, 0.5, 0.75, 1"
            "quick, 0.15, 0, 0.1, 1"
          ];
          # lua spring "easy" has no hyprlang equivalent; windows use
          # easeOutQuint as a close approximation.
          animation = [
            "global, 1, 10, default"
            "border, 1, 5.39, easeOutQuint"
            "windows, 1, 4.79, easeOutQuint"
            "windowsIn, 1, 4.1, easeOutQuint, popin 87%"
            "windowsOut, 1, 1.49, linear, popin 87%"
            "fadeIn, 1, 1.73, almostLinear"
            "fadeOut, 1, 1.46, almostLinear"
            "fade, 1, 3.03, quick"
            "layers, 1, 3.81, easeOutQuint"
            "layersIn, 1, 4, easeOutQuint, fade"
            "layersOut, 1, 1.5, linear, fade"
            "fadeLayersIn, 1, 1.79, almostLinear"
            "fadeLayersOut, 1, 1.39, almostLinear"
            "workspaces, 1, 1.94, almostLinear, fade"
            "workspacesIn, 1, 1.21, almostLinear, fade"
            "workspacesOut, 1, 1.94, almostLinear, fade"
            "zoomFactor, 1, 7, quick"
          ];
        };

        dwindle.preserve_split = true;
        master.new_status = "master";
        scrolling.fullscreen_on_one_column = true;

        misc = {
          force_default_wallpaper = -1;
          disable_hyprland_logo = false;
        };

        input = {
          kb_layout = "us";
          kb_variant = "";
          kb_model = "";
          kb_options = "";
          kb_rules = "";
          follow_mouse = 1;
          sensitivity = 0;
        };

        "input:touchpad".natural_scroll = false;

        device = {
          name = "logitech-wireless-mouse-1";
          sensitivity = -0.5;
        };

        bind = [
          "SUPER, Return, exec, kitty"
          # Mac-like screenshots (grim + slurp) — SUPER is Cmd on Mac keyboards
          # SUPER SHIFT 4: region (crosshair) -> ~/Pictures/Screenshots, clipboard, notification
          # SUPER SHIFT 3: fullscreen -> same location
          # These steal SUPER SHIFT 3/4 from movetoworkspace; alternatives are SUPER ALT 3/4 below.
          "SUPER SHIFT, 4, exec, ${config.home.homeDirectory}/.local/bin/screenshot region"
          "SUPER SHIFT, 3, exec, ${config.home.homeDirectory}/.local/bin/screenshot fullscreen"
          "SUPER SHIFT, Q, killactive"
          "SUPER, M, exec, sh -c 'command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit'"
          "SUPER, E, exec, dolphin"
          "SUPER, V, togglefloating"
          "SUPER, R, exec, rofi -show drun"
          "SUPER, D, exec, rofi -show drun"
          "SUPER, P, pseudo"
          "SUPER, J, layoutmsg, dwindle:togglesplit"
          "SUPER, left, movefocus, l"
          "SUPER, right, movefocus, r"
          "SUPER, up, movefocus, u"
          "SUPER, down, movefocus, d"
          "SUPER, 1, workspace, 1"
          "SUPER, 2, workspace, 2"
          "SUPER, 3, workspace, 3"
          "SUPER, 4, workspace, 4"
          "SUPER, 5, workspace, 5"
          "SUPER, 6, workspace, 6"
          "SUPER, 7, workspace, 7"
          "SUPER, 8, workspace, 8"
          "SUPER, 9, workspace, 9"
          "SUPER, 0, workspace, 10"
          "SUPER SHIFT, 1, movetoworkspace, 1"
          "SUPER SHIFT, 2, movetoworkspace, 2"
          "SUPER ALT, 3, movetoworkspace, 3" # was SUPER SHIFT 3, now screenshot
          "SUPER ALT, 4, movetoworkspace, 4" # was SUPER SHIFT 4, now screenshot
          "SUPER SHIFT, 5, movetoworkspace, 5"
          "SUPER SHIFT, 6, movetoworkspace, 6"
          "SUPER SHIFT, 7, movetoworkspace, 7"
          "SUPER SHIFT, 8, movetoworkspace, 8"
          "SUPER SHIFT, 9, movetoworkspace, 9"
          "SUPER SHIFT, 0, movetoworkspace, 10"
          "SUPER, S, togglespecialworkspace, magic"
          "SUPER SHIFT, S, movetoworkspace, special:magic"
          "SUPER, mouse_down, workspace, e+1"
          "SUPER, mouse_up, workspace, e-1"
        ];

        bindm = [
          "SUPER, mouse:272, movewindow"
          "SUPER, mouse:273, resizewindow"
        ];

        bindl = [
          ", XF86AudioRaiseVolume, exec, wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
          ", XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
          ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
          ", XF86AudioMicMute, exec, wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
          ", XF86MonBrightnessUp, exec, brightnessctl -e4 -n2 set 5%+"
          ", XF86MonBrightnessDown, exec, brightnessctl -e4 -n2 set 5%-"
          ", XF86AudioNext, exec, playerctl next"
          ", XF86AudioPause, exec, playerctl play-pause"
          ", XF86AudioPlay, exec, playerctl play-pause"
          ", XF86AudioPrev, exec, playerctl previous"
        ];

        windowrule = [
          "suppress_event maximize, match:class .*"
          "no_focus on, match:class ^$, match:title ^$, match:xwayland 1, match:float 1, match:fullscreen 0"
          "float on, match:class hyprland-run"
          "move 20 monitor_h-120, match:class hyprland-run"
        ];
      };
    };

    # DMS settings managed through the module option; note: the generated
    # ~/.config/hypr/dms/*.lua files are tool outputs, not tracked here.
    home.file = {
      ".config/DankMaterialShell/settings.json".text =
        builtins.toJSON cfg.dms.settings;
    };

    # Hyprland 0.56 prefers hyprland.lua over hyprland.conf; remove the stale
    # lua we previously installed so the module-generated conf is used.
    home.activation.removeStaleHyprlandLua = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      rm -f "${config.home.homeDirectory}/.config/hypr/hyprland.lua"
    '';
  };
}
