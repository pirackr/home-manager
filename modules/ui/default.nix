{ config, lib, ... }:

{
  imports = [
    ./gtk.nix
  ];

  # UI module enable options
  options.modules.ui = {
    enable = lib.mkEnableOption "Enable all UI components";
  };

  config = lib.mkIf config.modules.ui.enable {
    # Enable all UI components when ui.enable is true
    modules.ui = {
      gtk.enable = lib.mkDefault true;
    };
  };
}