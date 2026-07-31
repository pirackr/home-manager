{ config, pkgs, lib, ... }:

let
  cfg = config.modules.kitty;
  kittyDir = "${config.home.homeDirectory}/.config/home-manager/dotfiles/kitty";
in
{
  options.modules.kitty = {
    enable = lib.mkEnableOption "kitty terminal config (tracked in dotfiles/kitty)";
  };

  config = lib.mkIf cfg.enable {
    # Config only — kitty itself comes from the system package (not managed by
    # home-manager), so we only symlink our tracked config file.
    home.file = {
      ".config/kitty/kitty.conf".source =
        config.lib.file.mkOutOfStoreSymlink "${kittyDir}/kitty.conf";
    };
  };
}
