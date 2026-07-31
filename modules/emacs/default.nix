{ config, lib, pkgs, ... }:

let
  # Absolute string path (NOT a path value) so Nix does not copy the file
  # into the store — the symlink must point at the live repo checkout.
  dotfile = name:
    "${config.home.homeDirectory}/.config/home-manager/dotfiles/emacs/${name}";
in
{
  options.modules.emacs = {
    enable = lib.mkEnableOption "Emacs configuration";
    orgDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/ssh:org.pirackr.xyz:/data/org/";
      description = ''
        Org directory used by Emacs org-mode.
        Deprecated: edit `org-directory` in dotfiles/emacs/init.el directly.
      '';
    };
    orgRoamDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/ssh:org.pirackr.xyz:/data/org-roam";
      description = ''
        Org-roam directory used by Emacs.
        Deprecated: edit `org-roam-directory` in dotfiles/emacs/init.el directly.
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
        epkgs.dap-mode
        # languages
        epkgs.nix-mode
        epkgs.poetry
        (epkgs.scala-ts-mode or epkgs.scala-mode)
        epkgs.sbt-mode
        epkgs.hcl-mode
        epkgs.terraform-mode
        # themes
        epkgs.catppuccin-theme
        epkgs.doom-modeline
        epkgs.nerd-icons
        epkgs.nerd-icons-completion
        # evil
        epkgs.evil
        epkgs.evil-leader
        epkgs.evil-surround
        epkgs.evil-collection
        epkgs.treemacs-evil
        epkgs.evil-org
        # haskell
        epkgs.haskell-mode
        epkgs.haskell-ts-mode
        epkgs.ormolu
        epkgs.consult-hoogle
        # vterm
        epkgs.vterm
      ];
    };

    home.packages = [
      # NOTE: no cmake here. nixpkgs ships epkgs.vterm with vterm-module.so
      # already built, so nothing compiles at runtime.
      # Scala toolchain on PATH for Eglot/Metals and formatting
      pkgs.metals
      pkgs.sbt
      pkgs.jdk
      pkgs.scalafmt
      (pkgs.buildEnv {
        name = "haskell-tools";
        paths = with pkgs.haskellPackages; [
          ghc
          ormolu
          hoogle
          cabal-install
          haskell-language-server
        ];
        ignoreCollisions = true;
      })
    ];

    # NOTE: eglot-booster has no EGLOT_BOOTSTRAP_EXEC setting -- it locates the
    # binary with (executable-find "emacs-lsp-booster"), which works because
    # emacs-lsp-booster is in modules/common.nix's home.packages.

    # Directly editable config: symlinks point into the repo, so edits
    # apply on restart without a `home-manager switch`.
    home.file = {
      ".emacs.d/init.el".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "init.el");
      ".emacs.d/early-init.el".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "early-init.el");
    };
  };
}
