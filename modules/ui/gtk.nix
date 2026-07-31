{ config, pkgs, lib, ... }:

{
  options.modules.ui.gtk = {
    enable = lib.mkEnableOption "GTK configuration with Catppuccin theme";
  };

  config = lib.mkIf config.modules.ui.gtk.enable {
    # NOTE: no home.packages here. HM's gtk module installs whatever is set as
    # theme/iconTheme/cursorTheme.package below. Listing them again installed
    # each twice -- and bare `catppuccin-cursors` is the frappeBlue set, not the
    # frappeDark one used below and in XCURSOR_THEME, so it was dead weight.

    gtk = {
      enable = true;

      theme = {
        name = "catppuccin-frappe-lavender-standard+normal";
        package = pkgs.catppuccin-gtk.override {
          accents = ["lavender"];
          size = "standard";
          tweaks = ["normal"];
          variant = "frappe";
        };
      };

      iconTheme = {
        name = "Papirus-Dark";
        package = pkgs.papirus-icon-theme;
      };

      cursorTheme = {
        name = "catppuccin-frappe-dark-cursors";
        package = pkgs.catppuccin-cursors.frappeDark;
        size = 24;
      };

      gtk4.theme = config.gtk.theme;

      font = {
        name = "Noto Sans";
        size = 11;
      };

      gtk3.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };

      gtk4.extraConfig = {
        gtk-application-prefer-dark-theme = 1;
      };
    };

    # Configure qt applications to use GTK theme
    qt = {
      enable = true;
      platformTheme.name = "gtk3";
      style.name = "adwaita-dark";
    };

    # Set environment variables for consistent theming
    home.sessionVariables = {
      GTK_THEME = "catppuccin-frappe-lavender-standard+normal";
      XCURSOR_THEME = "catppuccin-frappe-dark-cursors";
      XCURSOR_SIZE = "24";
    };

  };
}
