{ config, lib, ... }:
let
  # Single source: files live next to this module and are symlinked out.
  dotfile = name: "${config.home.homeDirectory}/.config/home-manager/modules/noctalia-codex/plugin/${name}";
  pluginDir = "noctalia/plugins/pirackr-codex";
in
{
  options.modules.noctalia-codex.enable = lib.mkEnableOption "Noctalia Codex limit widget (reads pi auth via codex-limit.py)";

  config = lib.mkIf config.modules.noctalia-codex.enable {
    assertions = [{ assertion = config.modules.hypr.enable; message = "noctalia-codex requires modules.hypr.enable"; }];

    # Noctalia discovers local plugins in ~/.local/share/noctalia/plugins/<id>/
    # (XDG_DATA_HOME/noctalia/plugins). We symlink the whole plugin dir there.
    # HM needs each file individually because mkOutOfStoreSymlink works per-file.
    xdg.dataFile = {
      "${pluginDir}/plugin.toml".source = config.lib.file.mkOutOfStoreSymlink (dotfile "plugin.toml");
      "${pluginDir}/widget.luau".source = config.lib.file.mkOutOfStoreSymlink (dotfile "widget.luau");
      "${pluginDir}/codex-limit.py".source = config.lib.file.mkOutOfStoreSymlink (dotfile "codex-limit.py");
      "${pluginDir}/translations/en.json".source = config.lib.file.mkOutOfStoreSymlink (dotfile "translations/en.json");
    };
  };
}
