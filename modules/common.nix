{ config, pkgs, lib, ... }:

let
  # Local helper to disable check phases when building packages
  dontCheck = drv:
    if lib.isDerivation drv then
      drv.overrideAttrs (_: {
        doCheck = false;
        doInstallCheck = false;
      })
    else drv;
in
{
  imports = [
    ./git.nix
    ./fish.nix
    ./vim.nix
    ./emacs/default.nix
    ./k8s.nix
    ./kitty.nix
    ./fcitx.nix
    ./scripts
    ./rq-cli.nix
    ./ui
    ./hypr.nix
  ];

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please rea the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment. We wrap packages with `pkgs.dontCheck` to skip checkPhase tests
  # during local builds.
  home.packages =
    (map dontCheck [
      pkgs.fastfetch
      pkgs.nix-prefetch-github
      pkgs.nixpkgs-fmt
      pkgs.curl
      pkgs.wget
      pkgs.less
      pkgs.ripgrep
      pkgs.htop
      pkgs.sccache
      pkgs.openssh
      pkgs.kind
      pkgs.kubernetes-helm
      pkgs.jq
      pkgs.bun

      pkgs.enchant
      pkgs.hunspell
      pkgs.hunspellDicts.en_US

      # Language server performance booster
      pkgs.emacs-lsp-booster

      # Language servers
      pkgs.nixd
      pkgs.yaml-language-server

      # Fonts
      pkgs.noto-fonts
      pkgs.noto-fonts-cjk-sans
      pkgs.noto-fonts-color-emoji
      pkgs.nerd-fonts.fira-code
      pkgs.font-awesome # FontAwesome icons

      pkgs.nodejs
      pkgs.mermaid-cli
      pkgs.uv
      pkgs.awscli2
      pkgs.cookiecutter
      pkgs.cloudflared
      pkgs.doppler
      pkgs.texlive.combined.scheme-full 
      pkgs.prometheus.cli
      pkgs.azure-cli 

      pkgs.gh
      pkgs.git-crypt
      pkgs.argocd
      pkgs.tree
      pkgs.podman
      pkgs.duckdb
      pkgs.rclone
    ])
    ++ lib.optionals pkgs.stdenv.isLinux (map dontCheck [
      pkgs.firefox
      pkgs.pcmanfm
      pkgs.pwvucontrol
      pkgs.lm_sensors
      pkgs.wallutils
    ]);

  # Font configuration for proper emoji support
  # NOTE: fontconfig should be installed as systemPackages in NixOS configuration:
  # environment.systemPackages = [ pkgs.fontconfig ];
  fonts.fontconfig.enable = true;

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.

  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3599999
    # '';
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/user/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    # EDITOR is now set by vim module
    EDITOR = "vim";
    # sccache for Rust builds
    RUSTC_WRAPPER = "${pkgs.sccache}/bin/sccache";
    SCCACHE_DIR = "${config.home.homeDirectory}/.cache/sccache";
    SCCACHE_CACHE_SIZE = "20G";
  };

  # Enable direnv for automatic environment loading
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Start sccache server automatically on Linux (optional convenience)
  systemd.user.services.sccache = lib.mkIf pkgs.stdenv.isLinux {
    Unit = {
      Description = "sccache server";
      After = [ "network.target" ];
    };
    Service = {
      ExecStart = "${pkgs.sccache}/bin/sccache --start-server";
      ExecStop = "${pkgs.sccache}/bin/sccache --stop-server";
      Restart = "on-failure";
    };
    Install = { WantedBy = [ "default.target" ]; };
  };

  # Configure tmux
  programs.tmux = {
    enable = true;
    prefix = "C-b";
    baseIndex = 1; # Start window numbering at 1
    escapeTime = 0; # No delay for escape key press
    keyMode = "emacs"; # Use vi-style key bindings
    mouse = true; # Enable mouse support

    # Terminal settings
    terminal = "xterm-kitty";
    shell = "${pkgs.fish}/bin/fish";

    # Additional configuration
    extraConfig = ''
      # Enable extended keys for modified Enter keys to work properly
      set -g extended-keys on
      set -g extended-keys-format csi-u

      # Reload config file
      bind r source-file ~/.config/tmux/tmux.conf \; display-message "Config reloaded!"

      # Pane splitting
      bind | split-window -h -c "#{pane_current_path}"
      bind - split-window -v -c "#{pane_current_path}"

      # Pane navigation with vi-style keys
      bind h select-pane -L
      bind j select-pane -D
      bind k select-pane -U
      bind l select-pane -R

      # Pane resizing
      bind -r H resize-pane -L 5
      bind -r J resize-pane -D 5
      bind -r K resize-pane -U 5
      bind -r L resize-pane -R 5

      # Window navigation
      bind -n M-H previous-window
      bind -n M-L next-window

      # Copy mode improvements
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

      # Status bar styling (Catppuccin Frappe theme to match kitty)
      set -g status-bg "#303446"
      set -g status-fg "#c6d0f5"
      set -g status-left-length 40
      set -g status-right-length 50
      set -g status-left "#[fg=#303446,bg=#ca9ee6,bold] #S #[fg=#ca9ee6,bg=#303446]"
      set -g status-right "#[fg=#737994]%H:%M %d-%b-%y"

      # Window status styling
      set -g window-status-format "#[fg=#737994] #I:#W "
      set -g window-status-current-format "#[fg=#303446,bg=#a6d189,bold] #I:#W #[fg=#a6d189,bg=#303446]"

      # Pane border styling
      set -g pane-border-style "fg=#737994"
      set -g pane-active-border-style "fg=#ca9ee6"

      # Message styling
      set -g message-style "bg=#e78284,fg=#303446"

      # Clock styling
      set -g clock-mode-colour "#8caaee"
    '';
  };

  # Let Home Manager install and manage itself.
  programs.home-manager = {
    enable = true;
  };

  nix = {
    enable = true;
    package = pkgs.nix;
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      pure-eval = false;
      max-jobs = "auto";
      cores = 0;
    };
  };

  # Enable Emacs daemon service
  services.emacs = {
    enable = true;
    startWithUserSession = true;
  };
}
