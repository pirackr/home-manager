{ config, pkgs, lib, ... }:

{
  # User-specific configuration for user
  # Add any user-specific packages, settings, or overrides here

  home.username = "pirackr";
  home.homeDirectory = "/home/pirackr";

  home.packages = with pkgs; [
    firefox
    lm_sensors
    doppler
    thunar
    thunar-archive-plugin
    thunar-media-tags-plugin
    thunar-volman
  ];

  # Example: User-specific git configuration
  programs.git.settings.user = {
      name = lib.mkForce "pirackr";
      email = lib.mkForce "pirackr.inbox@gmail.com";  # Replace with actual email
  };

  # trace: warning: xdg-desktop-portal 1.18 reworked how portal implementations are loaded, you
  # should either set `xdg.portal.config` or `xdg.portal.configPackages`
  # to specify which portal backend to use for the requested interface.
  # https://github.com/flatpak/xdg-desktop-portal/blob/1.18.1/doc/portals.conf.rst.in
  # If you simply want to keep the behaviour in < 1.17, which uses the first
  # portal implementation found in lexicographical order, use the following:
  xdg.portal.config.common.default = "*";

  # No /etc/dbus-1 on this machine; HM's dconf activation step (via
  # dbus-run-session) would abort the whole switch.
  dconf.enable = false;

 # User-specific configurations can override or extend common settings
  modules = {
    # Core modules
    vim.enable = true;  # Enable vim for this user
    git.enable = true;  # Enable git for this user
    fish.enable = true;  # Enable fish for this user
    tmux.enable = true;  # tmux binary + config via programs.tmux
    k8s.enable = true;  # Enable Kubernetes tools
    kitty.enable = true; # Kitty config via programs.kitty (system binary)
    emacs.enable = true;
    fcitx.enable = true;

    # UI modules (alternatively, can use ui.enable = true to enable all)
    ui = {
      gtk.enable = true;       # GTK theme with Catppuccin
      rofi.enable = true;      # Rofi launcher
    };

    # System hyprland config, tracked in the repo (dotfiles/hypr/)
    hypr.enable = true;
  };
}
