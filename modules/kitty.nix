{ config, pkgs, lib, ... }:

let
  cfg = config.modules.kitty;
in
{
  options.modules.kitty = {
    enable = lib.mkEnableOption "kitty terminal configuration";
  };

  config = lib.mkIf cfg.enable {
    # kitty's `xterm-kitty' terminfo entry ships *inside* the kitty store path
    # (Applications/kitty.app/.../kitty/terminfo) and is only findable because
    # kitty exports TERMINFO into the shells it spawns. Anything started outside
    # kitty therefore cannot resolve TERM=xterm-kitty: the emacs daemon is
    # launched by launchd with TERM=dumb and no TERMINFO/TERMINFO_DIRS, and
    # terminfo lookup for a `-nw' frame happens in the daemon process, not in
    # emacsclient -- so `emacsclient -nw' failed with "Terminal type xterm-kitty
    # is not defined". Apple's /usr/share/terminfo has no entry either.
    # ncurses always searches $HOME/.terminfo with no env var involved, so put
    # the entry there. Darwin only: here kitty comes from nixpkgs, so the entry
    # is version-matched; on Linux the system kitty package owns its own copy.
    home.file = lib.mkIf pkgs.stdenv.isDarwin {
      ".terminfo/78/xterm-kitty".source =
        "${pkgs.kitty.terminfo}/share/terminfo/78/xterm-kitty";
    };

    programs.kitty = {
      enable = true;
      # Linux: kitty binary comes from the system package (/usr/bin/kitty),
      # only the config is managed here. Darwin: install via nixpkgs.
      package = if pkgs.stdenv.isLinux then null else pkgs.kitty;

      font = {
        name = "FiraCode Nerd Font Mono Regular";
        size = 14;
      };

      settings = {
        # Basic settings
        confirm_os_window_close = 0;
        dynamic_background_opacity = true;

        # Font settings
        disable_ligatures = "never";

        # Window settings
        remember_window_size = true;

        # Tab settings
        tab_bar_edge = "bottom";
        tab_bar_style = "powerline";

        # macOS Option key configuration for Emacs keybindings
        # Makes Option keys send Alt/Meta sequences instead of special characters
        macos_option_as_alt = "yes";

        # Catppuccin Frappe theme
        background_opacity = "0.95";

        # Catppuccin Frappe colors
        foreground = "#c6d0f5";
        background = "#303446";
        selection_foreground = "#303446";
        selection_background = "#f2d5cf";

        # Cursor colors
        cursor = "#f2d5cf";
        cursor_text_color = "#303446";

        # URL underline color when hovering with mouse
        url_color = "#f2d5cf";

        # Kitty window border colors
        active_border_color = "#babbf1";
        inactive_border_color = "#737994";
        bell_border_color = "#e5c890";

        # OS Window titlebar colors
        wayland_titlebar_color = "system";
        macos_titlebar_color = "system";

        # Tab bar colors
        active_tab_foreground = "#232634";
        active_tab_background = "#ca9ee6";
        inactive_tab_foreground = "#c6d0f5";
        inactive_tab_background = "#292c3c";
        tab_bar_background = "#232634";

        # Colors for marks (marked text in the terminal)
        mark1_foreground = "#303446";
        mark1_background = "#babbf1";
        mark2_foreground = "#303446";
        mark2_background = "#ca9ee6";
        mark3_foreground = "#303446";
        mark3_background = "#85c1dc";

        # The 16 terminal colors

        # black
        color0 = "#51576d";
        color8 = "#626880";

        # red
        color1 = "#e78284";
        color9 = "#e78284";

        # green
        color2 = "#a6d189";
        color10 = "#a6d189";

        # yellow
        color3 = "#e5c890";
        color11 = "#e5c890";

        # blue
        color4 = "#8caaee";
        color12 = "#8caaee";

        # magenta
        color5 = "#f4b8e4";
        color13 = "#f4b8e4";

        # cyan
        color6 = "#81c8be";
        color14 = "#81c8be";

        # white
        color7 = "#b5bfe2";
        color15 = "#a5adce";
      };
    };
  };
}
