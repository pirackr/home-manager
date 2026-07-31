{ config, pkgs, lib, dms ? null, ... }:

let
  cfg = config.modules.hypr;
in
{
  options.modules.hypr = {
    enable = lib.mkEnableOption "Hyprland + DankMaterialShell config";

    # Default false: the system provides hyprland/dms (hyprland runs via the
    # system nixGL wrapper). NOTE: cannot auto-detect via builtins.pathExists —
    # pure flakes eval returns false for absolute paths. Set these explicitly
    # on machines that lack the system packages.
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

    # Binaries stay system packages (system hyprland uses nixGL wrapper for the
    # GPU stack; HM only installs fallbacks when the system lacks them).
    home.packages = (lib.optionals cfg.installHyprland [ pkgs.hyprland ])
      ++ (lib.optionals cfg.installDms [
        dms.packages.${pkgs.system}.default
        dms.packages.${pkgs.system}.quickshell
      ]);

    # Config files: lua + json formats Nix cannot express, so the repo files
    # are the source and are baked into the store by home-manager (edit = switch).
    home.file = {
      ".config/hypr/hyprland.lua".text =
        builtins.readFile ../dotfiles/hypr/hyprland.lua;

      # DMS (DankMaterialShell) real config. Note: the generated
      # ~/.config/hypr/dms/*.lua files are tool outputs, not tracked here.
      ".config/DankMaterialShell/settings.json".text =
        builtins.readFile ../dotfiles/dms/settings.json;
    };
  };
}
