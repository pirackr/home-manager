{ config, pkgs, lib, ... }:

{
  # User-specific configuration for user
  # Add any user-specific packages, settings, or overrides here

  home.username = "pirackr";
  home.homeDirectory = "/home/pirackr";

  home.packages = with pkgs; [
    gvfs
    xfconf
    firefox
    libreoffice
    lm_sensors
    doppler
    thunar
    thunar-archive-plugin
    thunar-media-tags-plugin
    thunar-volman
    nvtopPackages.full
    ddgr
    rsync
    which
    texlive.combined.scheme-basic
    zathura

    # network diagnosis (used for homelab/router debugging)
    dnsutils # dig, nslookup, host
    tcpdump
  ];

  home.sessionVariables.GIO_EXTRA_MODULES = "${pkgs.gvfs}/lib/gio/modules";
  xdg.systemDirs.data = [ "${pkgs.gvfs}/share" ];

  systemd.user.services.xfconfd = {
    Unit = {
      Description = "Xfce configuration service";
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.xfconf}/lib/xfce4/xfconf/xfconfd";
      Restart = "always";
      RestartSec = 1;
    };
    Install.WantedBy = [ "graphical-session.target" "default.target" ];
  };

  # Nix gvfs D-Bus activated services (replaces Arch gvfs systemd units)
  systemd.user.services.gvfs-daemon = {
    Unit = { Description = "Virtual filesystem service"; PartOf = [ "graphical-session.target" ]; };
    Service = { Type = "dbus"; BusName = "org.gtk.vfs.Daemon"; ExecStart = "${pkgs.gvfs}/libexec/gvfsd"; Slice = "session.slice"; };
  };
  systemd.user.services.gvfs-mtp-volume-monitor = {
    Unit = { Description = "Virtual filesystem service - Media Transfer Protocol monitor"; PartOf = [ "graphical-session.target" ]; };
    Service = { Type = "dbus"; BusName = "org.gtk.vfs.MTPVolumeMonitor"; ExecStart = "${pkgs.gvfs}/libexec/gvfs-mtp-volume-monitor"; Slice = "session.slice"; };
  };
  systemd.user.services.gvfs-udisks2-volume-monitor = {
    Unit = { Description = "Virtual filesystem service - disk device monitor"; PartOf = [ "graphical-session.target" ]; };
    Service = { Type = "dbus"; BusName = "org.gtk.vfs.UDisks2VolumeMonitor"; ExecStart = "${pkgs.gvfs}/libexec/gvfs-udisks2-volume-monitor"; Slice = "session.slice"; };
  };
  systemd.user.services.gvfs-afc-volume-monitor = {
    Unit = { Description = "Virtual filesystem service - Apple File Conduit monitor"; PartOf = [ "graphical-session.target" ]; };
    Service = { Type = "dbus"; BusName = "org.gtk.vfs.AfcVolumeMonitor"; ExecStart = "${pkgs.gvfs}/libexec/gvfs-afc-volume-monitor"; Slice = "session.slice"; };
  };
  systemd.user.services.gvfs-gphoto2-volume-monitor = {
    Unit = { Description = "Virtual filesystem service - GPhoto2 monitor"; PartOf = [ "graphical-session.target" ]; };
    Service = { Type = "dbus"; BusName = "org.gtk.vfs.GPhoto2VolumeMonitor"; ExecStart = "${pkgs.gvfs}/libexec/gvfs-gphoto2-volume-monitor"; Slice = "session.slice"; };
  };

  programs.git.settings.user = {
    name = "pirackr";
    email = "pirackr.inbox@gmail.com";
  };

  # Noctalia updates this palette file at runtime. Keep the include here so
  # other profiles can select a static Kitty theme instead.
  programs.kitty = {
    settings.background_opacity = "0.95";
    extraConfig = ''
      include themes/noctalia.conf
    '';
  };

  # trace: warning: xdg-desktop-portal 1.18 reworked how portal implementations are loaded, you
  # should either set `xdg.portal.config` or `xdg.portal.configPackages`
  # to specify which portal backend to use for the requested interface.
  # https://github.com/flatpak/xdg-desktop-portal/blob/1.18.1/doc/portals.conf.rst.in
  # If you simply want to keep the behaviour in < 1.17, which uses the first
  # portal implementation found in lexicographical order, use the following:
  xdg.portal.config.common.default = "*";

  # No /etc/dbus-1 on this machine; HM's dconf activation step (via
  # dbus-run-session) would abort the whole switch. Run only the user service
  # so Noctalia's GTK template can persist its gsettings changes instead.
  dconf.enable = false;
  systemd.user.services.dconf = {
    Unit = {
      Description = "User preferences database";
      Documentation = [ "man:dconf-service(1)" ];
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "ca.desrt.dconf";
      ExecStart = "/usr/lib/dconf-service";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

 # User-specific configurations can override or extend common settings
  modules = {
    # Core modules
    vim.enable = true;  # Enable vim for this user
    git.enable = true;  # Enable git for this user
    fish.enable = true;  # Enable fish for this user
    tmux.enable = true;  # tmux binary + config via programs.tmux
    k8s.enable = true;  # Enable Kubernetes tools
    kitty.enable = true; # Kitty config via programs.kitty (system binary)
    pi.enable = true;    # pi extension: name tmux window after first prompt
    noctalia-codex.enable = true; # Noctalia bar widget: Codex 5h/weekly limits from pi auth (was dms-codex)
    screenshot.enable = true; # Mac-like Cmd+Shift+4 region screenshot (grim+slurp)
    emacs.enable = true;
    emacs.orgDirectory = "~/Working/planning";
    emacs.orgRoamDirectory = "~/Working/memory/notes";
    fcitx.enable = true;

    # UI modules
    ui = {
      gtk.enable = true;       # Noctalia GTK/Qt template prerequisites
    };

    # System hyprland config, tracked in the repo (modules/hypr/)
    hypr.enable = true;
  };
}
