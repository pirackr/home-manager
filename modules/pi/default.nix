{ config, lib, ... }:

let
  # Absolute string path (NOT a path value) so Nix does not copy the file
  # into the store — the symlink must point at the live repo checkout.
  dotfile = name:
    "${config.home.homeDirectory}/.config/home-manager/modules/pi/${name}";
in
{
  options.modules.pi = {
    enable = lib.mkEnableOption "pi agent extensions";
  };

  config = lib.mkIf config.modules.pi.enable {
    # Directly editable: symlinks point into the repo, so edits apply on the
    # next pi /reload without a `home-manager switch`. Pi auto-discovers
    # extensions in ~/.pi/agent/extensions/.
    home.file.".pi/agent/extensions/tmux-window-name.ts".source =
      config.lib.file.mkOutOfStoreSymlink (dotfile "tmux-window-name.ts");
  };
}
