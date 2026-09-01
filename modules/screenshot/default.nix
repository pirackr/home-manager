{ config, pkgs, lib, ... }:
let
  # Absolute string path (NOT a Nix path) so we don't copy into store — live-edit without rebuild, like modules/pi.
  dotfile = name: "${config.home.homeDirectory}/.config/home-manager/modules/screenshot/${name}";
in
{
  options.modules.screenshot.enable = lib.mkEnableOption "Mac-like screenshot (grim + slurp, Cmd+Shift+4 region)";

  config = lib.mkIf config.modules.screenshot.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.isLinux;
        message = "screenshot module is Linux-only (grim/slurp Wayland)";
      }
    ];

    home.packages = with pkgs; [
      grim
      slurp
      wl-clipboard
      libnotify # notify-send
      # optional shutter sound
      libcanberra-gtk3 # canberra-gtk-play
    ];

    # Directly editable script — changes apply immediately, no home-manager switch needed.
    # Hyprland binds call it via absolute path, so it works even before PATH includes ~/.local/bin.
    home.file.".local/bin/screenshot".source = config.lib.file.mkOutOfStoreSymlink (dotfile "screenshot.sh");
  };
}
