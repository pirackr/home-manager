{ config, pkgs, lib, dms ? null, ... }:

let
  cfg = config.modules.hypr;
  hyprDir = "${config.home.homeDirectory}/.config/home-manager/dotfiles/hypr";
  dmsSettings = "${config.home.homeDirectory}/.config/home-manager/dotfiles/dms/settings.json";
  systemHasHyprland =
    builtins.pathExists "/usr/bin/Hyprland" || builtins.pathExists "/usr/bin/hyprland";
  systemHasDms = builtins.pathExists "/usr/bin/dms";
in
{
  options.modules.hypr = {
    enable = lib.mkEnableOption "Hyprland config links (system hyprland, config tracked in repo)";

    installHyprland = lib.mkOption {
      type = lib.types.bool;
      default = !systemHasHyprland;
      description = "Install Hyprland from nixpkgs when the system does not provide it";
    };

    installDms = lib.mkOption {
      type = lib.types.bool;
      default = !systemHasDms;
      description = "Install DankMaterialShell from the dms flake when the system does not provide it";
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

    home.packages =
      lib.optionals cfg.installHyprland [ pkgs.hyprland ]
      ++ lib.optionals (cfg.installDms && dms != null) [
        dms.packages.${pkgs.system}.default
        dms.packages.${pkgs.system}.quickshell
      ];

    home.file = {
      ".config/hypr/hyprland.lua".source =
        config.lib.file.mkOutOfStoreSymlink "${hyprDir}/hyprland.lua";

      # DMS (DankMaterialShell) real config. Note: the generated
      # ~/.config/hypr/dms/*.lua files are tool outputs, not tracked here.
      ".config/DankMaterialShell/settings.json".source =
        config.lib.file.mkOutOfStoreSymlink "${dmsSettings}";
    };
  };
}

