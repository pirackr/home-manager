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

        # Noctalia owns all palette colors through themes/noctalia.conf.
        background_opacity = "0.95";

        # OS Window titlebar colors
        wayland_titlebar_color = "system";
        macos_titlebar_color = "system";
      };

      # Keep this in the declarative source so Noctalia's hook does not need
      # to rewrite Home Manager's immutable kitty.conf symlink.
      extraConfig = ''
        include themes/noctalia.conf
      '';
    };
  };
}
