{ config, pkgs, lib, ... }:

{
  imports = [
    ./git.nix
    ./fish.nix
    ./vim.nix
    ./tmux.nix
    ./emacs/default.nix
    ./k8s.nix
    ./kitty.nix
    ./pi/default.nix
    ./noctalia-codex/default.nix
    ./screenshot/default.nix
    ./fcitx.nix
    ./rq-cli.nix
    ./ui
    ./hypr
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
  # environment.
  home.packages = [
      pkgs.fastfetch
      pkgs.herdr
      pkgs.nix-prefetch-github
      pkgs.nixpkgs-fmt
      pkgs.curl
      pkgs.wget
      pkgs.gh
      pkgs.less
      pkgs.ripgrep
      pkgs.htop
      pkgs.sccache
      pkgs.openssh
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
      pkgs.uv
      pkgs.cloudflared
      # texlive removed: scheme-medium was a 3.2 GiB closure on aarch64-darwin
      # (and it dragged in a 341 MiB JDK, because texlive's `texplate` is a Java
      # program). It existed for occasional org-mode LaTeX/PDF export.
      # To get it back on demand:
      #   nix shell nixpkgs#texliveSmall
      # For org export specifically you also need wrapfig, capt-of and latexmk,
      # which scheme-small lacks:
      #   nix shell --impure --expr 'with import <nixpkgs> {}; \
      #     texlive.withPackages (ps: with ps; [ scheme-small wrapfig capt-of latexmk ])'
      pkgs.tree
      pkgs.podman
      # Docker compatibility for tools that shell out to `docker compose`
      # (e.g. Harbor / terminal-bench). `podman-docker` was dropped from
      # nixpkgs, so provide the same `docker` -> podman wrapper ourselves.
      (pkgs.writeShellScriptBin "docker" ''
        exec "${pkgs.podman}/bin/podman" "$@"
      '')
      # Compose provider that `podman compose` delegates to. Must be real
      # docker-compose — podman-compose rejects Harbor's `docker compose` flags
      # (--project-directory, stacked -f overrides).
      pkgs.docker-compose
      pkgs.duckdb
      pkgs.rclone
      pkgs.nmap
      pkgs.tcpdump
    ]
    # FreeBSD/KVM test VMs for gig (x86_64-linux only)
    ++ lib.optionals pkgs.stdenv.isLinux [
      pkgs.qemu_kvm
    ];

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
  #  /etc/profiles/per-user/<user>/etc/profile.d/hm-session-vars.sh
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

  # Let Home Manager install and manage itself.
  programs.home-manager = {
    enable = true;
  };

  # This generated ~/.config/nix/nix.conf is load-bearing: /etc/nix/nix.conf has
  # only build-users-group, so `nix-command flakes` comes from here.
  # `enable = true` is the HM default, and `pure-eval = false` was a no-op --
  # pure eval is the flake default, so nix ignores it (verified via
  # `nix config show`: pure-eval = true despite the file saying otherwise).
  nix = {
    package = pkgs.nix;
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      max-jobs = "auto";
      cores = 0;
    };
  };

  # Enable podman socket for rootless containers (Linux only)
  services.podman = lib.mkIf pkgs.stdenv.isLinux {
    enable = true;
  };

  # Podman API socket and service (Linux only)
  systemd.user.services.podman = lib.mkIf pkgs.stdenv.isLinux {
    Unit = {
      Description = "Podman API Service";
      Requires = [ "podman.socket" ];
      After = [ "podman.socket" ];
      Documentation = [ "man:podman-system-service(1)" ];
      StartLimitIntervalSec = 0;
    };
    Service = {
      Delegate = true;
      Type = "exec";
      KillMode = "process";
      Environment = [ "LOGGING=\"--log-level=info\"" ];
      ExecStart = "${pkgs.podman}/bin/podman \$LOGGING system service";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  systemd.user.sockets.podman = lib.mkIf pkgs.stdenv.isLinux {
    Unit = {
      Description = "Podman API Socket";
      Documentation = [ "man:podman-system-service(1)" ];
    };
    Socket = {
      ListenStream = "%t/podman/podman.sock";
      SocketMode = "0660";
    };
    Install = {
      WantedBy = [ "sockets.target" ];
    };
  };

  # Enable Emacs daemon service
  services.emacs = {
    enable = true;
    startWithUserSession = true;
  };
}
