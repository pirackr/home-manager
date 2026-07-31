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
      # Identity is inherently per-user: set it in users/*.nix. These are
      # mkDefault so a plain assignment there wins without needing mkForce.
      settings.user = {
        name = lib.mkDefault "username";
        email = lib.mkDefault "user@mail.com";
      };
    };
  };
}
