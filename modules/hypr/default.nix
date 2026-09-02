{ config, pkgs, lib, noctalia ? null, ... }:

let
  cfg = config.modules.hypr;
in
{
  options.modules.hypr = {
    enable = lib.mkEnableOption "Hyprland + Noctalia configuration";

    # Binaries stay system packages when possible (system hyprland uses nixGL
    # wrapper for the GPU stack; HM only installs fallbacks when the system
    # lacks them).
    installHyprland = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Hyprland from nixpkgs via home-manager (system does not provide it)";
    };

    installNoctalia = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install Noctalia from the noctalia flake via home-manager (system does not provide it). When false the system package is used (programs.noctalia.package = null) — enable only if you need HM to own the binary.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.isLinux;
        message = "Hyprland is only supported on Linux";
      }
      {
        assertion = !cfg.installNoctalia || noctalia != null;
        message = "installNoctalia requires the noctalia flake input (extraSpecialArgs noctalia)";
      }
    ];

    home.packages = lib.optionals cfg.installHyprland [ pkgs.hyprland ];

    # Noctalia — the shell/bar layer. Hyprland itself is the compositor.
    # HM owns the config (plain TOML symlinked via mkOutOfStoreSymlink — edits
    # apply on reload without a switch, same as modules/emacs).
    #
    # Arch (pacman extra/noctalia) vs NixOS: on Arch the Nix-built noctalia
    # (mesa 26.1.3 from cachix) fails eglGetDisplay (Arch uses /usr/lib/dri,
    # Nix expects /run/opengl-driver). Pacman extra/noctalia uses host mesa
    # and works. So installNoctalia=false (default) means *system* owns the
    # binary — we disable HM's programs.noctalia and run /usr/bin/noctalia
    # directly. Set installNoctalia=true to have HM build it (NixOS or
    # nixGL wrapper).
    # System-owned noctalia (pacman) — HM only manages config + service shim.
    systemd.user.services.noctalia = lib.mkIf (!cfg.installNoctalia) {
      Unit = {
        Description = "Noctalia - A lightweight Wayland shell and bar";
        Documentation = "https://docs.noctalia.dev/noctalia/";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = "/usr/bin/noctalia";
        Restart = "on-failure";
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };

    xdg.configFile."noctalia/config.toml".source =
      config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/.config/home-manager/modules/hypr/noctalia.toml";

    # The Noctalia Settings UI writes this state overlay. Keep it as an
    # out-of-store symlink so UI changes update the versioned source instead
    # of silently drifting from this configuration.
    home.file.".local/state/noctalia/settings.toml" = {
      force = true;
      source = config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/.config/home-manager/modules/hypr/settings.toml";
    };

    # Hyprland config fully generated from Nix via the home-manager module.
    wayland.windowManager.hyprland = {
      enable = true;
      package = null; # system package (nixGL wrapper)
      configType = "hyprlang";

      settings = {
        monitor = [ ", preferred, auto, auto" ];

        # Hyprland is launched by the system wrapper, which may retain legacy
        # toolkit overrides. Set Qt/cursor values in the graphical session;
        # leave GTK_THEME unset so Noctalia's GTK template can select adw-gtk3
        # dynamically through gsettings.
        env = [
          "HYPRCURSOR_SIZE, 24"
          "QT_QPA_PLATFORM, wayland"
          "QT_QPA_PLATFORMTHEME, qt6ct"
          "XCURSOR_THEME, catppuccin-frappe-dark-cursors"
          "XCURSOR_SIZE, 24"
        ];

        # Declarative include for Noctalia's generated palette. Keeping it
        # here lets Noctalia update noctalia.conf without mutating this
        # Home Manager-managed config.
        source = [ "~/.config/hypr/noctalia.conf" ];

        # Noctalia is the shell/bar. Use systemd service + exec-once fallback.
        # Hyprland-Lua equivalent: hl.on("hyprland.start", -> hl.exec_cmd("noctalia"))
        # Do not let a legacy GTK_THEME inherited by the system launcher pin
        # Thunar to Catppuccin. Without that override it follows Noctalia's
        # GTK3 CSS and gsettings-selected adw-gtk3 theme.
        exec-once = [ "noctalia" "env -u GTK_THEME thunar --daemon" ];

        general = {
          gaps_in = 5;
          gaps_out = 10;
          border_size = 2;
          # Border colors come from Noctalia's hyprland template.
          resize_on_border = false;
          allow_tearing = false;
          layout = "dwindle";
        };

        decoration = {
          rounding = 12;
          rounding_power = 2;
          active_opacity = 1.0;
          inactive_opacity = 1.0;
          shadow = {
            enabled = true;
            range = 4;
            render_power = 3;
          };
          blur = {
            enabled = true;
            size = 3;
            passes = 2;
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

        # --- Noctalia-recommended Hyprland integration ---
        # Blur + animation policy for Noctalia's layer-shell surfaces.
        layerrule = [
          "no_anim on, match:namespace ^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
          "ignore_alpha 0.5, match:namespace ^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
          "blur on, match:namespace ^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
          "blur_popups on, match:namespace ^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"
        ];

        windowrule = [
          "suppress_event maximize, match:class .*"
          "no_focus on, match:class ^$, match:title ^$, match:xwayland 1, match:float 1, match:fullscreen 0"
          "float on, match:class hyprland-run"
          "move 20 monitor_h-120, match:class hyprland-run"
          # Settings app should float (docs: dev.noctalia.Noctalia)
          "float on, match:class dev.noctalia.Noctalia"
          "size 1080 920, match:class dev.noctalia.Noctalia"
        ];

        bind = [
          "SUPER, Return, exec, kitty"
          "SUPER SHIFT, 4, exec, ${config.home.homeDirectory}/.local/bin/screenshot region"
          "SUPER SHIFT, 3, exec, ${config.home.homeDirectory}/.local/bin/screenshot fullscreen"
          "SUPER SHIFT, Q, killactive"
          "SUPER, M, exec, sh -c 'command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch exit'"
          "SUPER, E, exec, dolphin"
          "SUPER, V, togglefloating"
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
          "SUPER ALT, 3, movetoworkspace, 3"
          "SUPER ALT, 4, movetoworkspace, 4"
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
          # Noctalia core binds (replaces DMS launcher/control-center)
          "SUPER, Space, exec, noctalia msg panel-toggle launcher"
          "SUPER, comma, exec, noctalia msg settings-toggle"
          "ALT, Tab, exec, noctalia msg window-switcher"
        ];

        # Noctalia also handles volume/brightness via IPC; keep legacy
        # wpctl/brightnessctl binds as fallback and add IPC shortcuts.
        bindl = [
          ", XF86AudioRaiseVolume, exec, noctalia msg volume-up || wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
          ", XF86AudioLowerVolume, exec, noctalia msg volume-down || wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
          ", XF86AudioMute, exec, noctalia msg volume-mute || wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
          ", XF86AudioMicMute, exec, wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
          ", XF86MonBrightnessUp, exec, noctalia msg brightness-up || brightnessctl -e4 -n2 set 5%+"
          ", XF86MonBrightnessDown, exec, noctalia msg brightness-down || brightnessctl -e4 -n2 set 5%-"
          ", XF86AudioNext, exec, playerctl next"
          ", XF86AudioPause, exec, playerctl play-pause"
          ", XF86AudioPlay, exec, playerctl play-pause"
          ", XF86AudioPrev, exec, playerctl previous"
        ];

        bindm = [
          "SUPER, mouse:272, movewindow"
          "SUPER, mouse:273, resizewindow"
        ];
      };
    };

    # One-time cleanup of legacy hyprland.lua (previous file-based Hyprland config)
    home.activation.removeStaleHyprlandLua = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      rm -f "${config.home.homeDirectory}/.config/hypr/hyprland.lua"
    '';
  } // lib.optionalAttrs (noctalia != null) {
    # programs.noctalia is only declared when the noctalia flake's HM module
    # is imported (framework profile). Structurally omit this attribute on
    # profiles without it (e.g. work/darwin) — even `lib.mkIf false` would
    # still define the key and trip "option does not exist".
    programs.noctalia = lib.mkIf (cfg.enable && cfg.installNoctalia) {
      enable = true;
      systemd.enable = true;
      # package is provided by noctalia.homeModules.default (mkDefault) —
      # don't set it here to avoid duplicate-definition priority clash.
      checkConfig = true;
      settings = { };
    };
  };
}
