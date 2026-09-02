{ config, lib, pkgs, nano-emacs ? null, ... }:

let
  # Absolute string path (NOT a path value) so Nix does not copy the file
  # into the store — the symlink must point at the live repo checkout. The
  # elisp lives next to this module (modules/emacs/), so the path is spelled
  # out relative to the checkout root rather than derived from ./.
  dotfile = name:
    "${config.home.homeDirectory}/.config/home-manager/modules/emacs/${name}";
in
{
  options.modules.emacs = {
    enable = lib.mkEnableOption "Emacs configuration";
    nanoTheme.enable = lib.mkEnableOption "nano-emacs theme (dark) as the active Emacs theme";

    # Language toolchains are opt-in: they are enormous and were previously
    # installed on every profile that enabled Emacs. Measured on aarch64-darwin,
    # the haskell-tools buildEnv alone was 9.2 GiB / 868 paths -- 47% of the
    # whole activation closure -- and added ~2.8s to every eval. The elisp modes
    # (haskell-ts-mode, scala-ts-mode, sbt-mode) stay installed regardless, so
    # files still open in the right major mode; you just don't get the LSP
    # server / formatter / REPL until you flip these on.
    haskell.enable = lib.mkEnableOption "Haskell toolchain (GHC, HLS, hoogle, ormolu, cabal)";
    scala.enable = lib.mkEnableOption "Scala toolchain (metals, sbt, jdk, scalafmt)";
    orgDirectory = lib.mkOption {
      type = lib.types.str;
      default = "~/org";
      description = ''
        Org directory used by Emacs org-mode.
      '';
    };
    orgRoamDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/ssh:org.pirackr.xyz:/data/org-roam";
      description = ''
        Org-roam directory used by Emacs.
        Deprecated: edit `org-roam-directory` in modules/emacs/init.el directly.
      '';
    };
  };

  config = lib.mkIf config.modules.emacs.enable {
    programs.emacs = {
      enable = true;
      extraPackages = epkgs: [
        # core
        epkgs.exec-path-from-shell
        epkgs.super-save
        epkgs.undo-fu
        epkgs.undo-fu-session
        epkgs.editorconfig
        epkgs.jinx
        epkgs.treesit-auto
        # completion
        epkgs.vertico
        epkgs.orderless
        epkgs.marginalia
        epkgs.consult
        epkgs.corfu
        epkgs.cape
        epkgs.kind-icon
        epkgs.yasnippet
        epkgs.anzu
        epkgs.bind-key
        # editing
        epkgs.move-text
        epkgs.treemacs
        epkgs.treemacs-nerd-icons
        epkgs.treemacs-magit
        epkgs.treemacs-icons-dired
        epkgs.magit
        epkgs.forge
        epkgs.diff-hl
        epkgs.org
        epkgs.org-ql
        epkgs.org-roam
        epkgs.org-modern
        epkgs.org-appear
        epkgs.apheleia
        # development
        epkgs.eglot-booster
        # languages
        epkgs.nix-mode
        epkgs.poetry
        (epkgs.scala-ts-mode or epkgs.scala-mode)
        epkgs.sbt-mode
        epkgs.hcl-mode
        epkgs.terraform-mode
        epkgs.doom-modeline
        epkgs.nerd-icons
        epkgs.nerd-icons-completion
        epkgs.catppuccin-theme
        # evil
        epkgs.evil
        epkgs.evil-leader
        epkgs.evil-surround
        epkgs.evil-collection
        epkgs.treemacs-evil
        epkgs.evil-org
        # haskell -- haskell-ts-mode handles .hs and is cheap, so it stays.
        # ormolu and consult-hoogle are gated with the toolchain: the elisp
        # `ormolu' package propagates the 219 MiB ormolu *binary*, and
        # consult-hoogle is inert without the hoogle binary anyway.
        epkgs.haskell-mode
        epkgs.haskell-ts-mode
        # vterm
        epkgs.vterm
      ]
      ++ lib.optionals config.modules.emacs.haskell.enable [
        epkgs.ormolu
        epkgs.consult-hoogle
      ];
    };

    # NOTE: no cmake here. nixpkgs ships epkgs.vterm with vterm-module.so
    # already built, so nothing compiles at runtime.

    # NOTE: eglot-booster has no EGLOT_BOOTSTRAP_EXEC setting -- it locates the
    # binary with (executable-find "emacs-lsp-booster"), which works because
    # emacs-lsp-booster is in modules/common.nix's home.packages.

    # kitty's terminfo entry (`xterm-kitty`) is not on this Nix Emacs build's
    # search path, so running `emacsclient -nw` in kitty fails with
    # "*ERROR*: Terminal type xterm-kitty is not defined". `~/.terminfo` is
    # always searched (and works for the systemd daemon, whose environment has
    # no TERMINFO_DIRS), so symlink the entry from the kitty package in store.
    home.file = {
      ".terminfo/x/xterm-kitty".source =
        "${pkgs.kitty.terminfo}/share/terminfo/x/xterm-kitty";

      # Per-user Emacs settings generated from users/*.nix.
      ".emacs.d/hm-settings.el".text = ''
        (setq org-directory ${builtins.toJSON config.modules.emacs.orgDirectory})
        (setq hm/nano-theme-enabled ${if config.modules.emacs.nanoTheme.enable then "t" else "nil"})
      '';

      # Directly editable config: symlinks point into the repo, so edits
      # apply on restart without a `home-manager switch`.
      ".emacs.d/init.el".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "init.el");
      ".emacs.d/early-init.el".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "early-init.el");
    } // lib.optionalAttrs (config.modules.emacs.nanoTheme.enable && nano-emacs != null) {
      # Nano-emacs theme files (fetched from GitHub)
      ".emacs.d/nano".source = nano-emacs;
    };
  };
}
