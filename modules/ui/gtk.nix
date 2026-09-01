{ config, pkgs, lib, ... }:

{
  options.modules.ui.gtk = {
    enable = lib.mkEnableOption "Noctalia GTK/Qt theme integration";
  };

  config = lib.mkIf config.modules.ui.gtk.enable {
    # Noctalia renders GTK and Qt palettes. adw-gtk3 supplies the widget theme
    # selected by its GTK template hook; qt6ct loads Noctalia's generated Qt6
    # palette. Icons and cursors are separate from palette theming.
    home.packages = [
      pkgs.adw-gtk3
      pkgs.qt6Packages.qt6ct
      pkgs.papirus-icon-theme
      pkgs.catppuccin-cursors.frappeDark
    ];

    # This only selects Noctalia's mutable generated palette; it contains no
    # color values and must not be managed by the template engine itself.
    xdg.configFile."qt6ct/qt6ct.conf" = {
      force = true;
      text = ''
        [Appearance]
        color_scheme_path=$HOME/.config/qt6ct/colors/noctalia.conf
        custom_palette=true
        icon_theme=Papirus
        style=Fusion
      '';
    };

    home.sessionVariables = {
      QT_QPA_PLATFORMTHEME = "qt6ct";
      XCURSOR_THEME = "catppuccin-frappe-dark-cursors";
      XCURSOR_SIZE = "24";
    };
  };
}
