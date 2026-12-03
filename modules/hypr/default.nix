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
    # binary — we disable HM's programs.noctalia and launch the system
    # binary from Hyprland. Set installNoctalia=true to have HM build it (NixOS or
    # nixGL wrapper).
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

    # Keep Home Manager's session integration while using native Lua.
    wayland.windowManager.hyprland = {
      enable = true;
      package = null; # system package (nixGL wrapper)
      configType = "lua";
      extraConfig = builtins.readFile ./hyprland.lua;
    };
  } // lib.optionalAttrs (noctalia != null) {
    # Only declared when the noctalia flake HM module is imported (framework).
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
