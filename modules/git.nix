{ config, pkgs, lib, ... }:

{
  options.modules.git = {
    enable = lib.mkEnableOption "Git configuration";
  };

  config = lib.mkIf config.modules.git.enable {
    programs.git = {
      enable = true;
      # Adopt the new default (null): no commit signing configured, so the
      # legacy "openpgp" signing.format default is not needed.
      signing.format = null;
      settings.user = {
        name= "username";
        email= "user@mail.com";
      };
    };
  };
}
