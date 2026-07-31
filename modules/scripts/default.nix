{ config, lib, pkgs, ... }:

let
  # Create script packages
  scriptPackages = {
    splunk-query = pkgs.writeScriptBin "splunk-query"
      (builtins.readFile ./splunk-query);

    workspace = pkgs.writeShellApplication {
      name = "workspace";
      # findutils/gnugrep: the script uses find(1) and grep(1), which are in
      # neither coreutils nor the other inputs. writeShellApplication prepends
      # to PATH rather than replacing it, so without these they silently
      # resolved to BSD find/grep on darwin.
      runtimeInputs = [
        pkgs.stow
        pkgs.git
        pkgs.coreutils
        pkgs.findutils
        pkgs.gnugrep
      ];
      text = builtins.readFile ./workspace;
    };
  };
in
{
  options.modules.scripts = {
    enable = lib.mkEnableOption "utility scripts";
  };

  config = lib.mkIf config.modules.scripts.enable {
    # Install all utility scripts
    home.packages = builtins.attrValues scriptPackages;
  };
}
