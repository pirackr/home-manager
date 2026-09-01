{ config, lib, ... }:
let
  dotfile = name: "${config.home.homeDirectory}/.config/home-manager/modules/dms-codex/plugin/${name}";
in
{
  options.modules.dms-codex.enable = lib.mkEnableOption "DMS Codex limit widget (reads pi auth)";

  config = lib.mkIf config.modules.dms-codex.enable {
    assertions = [{ assertion = config.modules.hypr.enable; message = "dms-codex requires modules.hypr.enable"; }];

    home.file = {
      ".config/DankMaterialShell/plugins/codexLimit/plugin.json".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "plugin.json");
      ".config/DankMaterialShell/plugins/codexLimit/CodexLimit.qml".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "CodexLimit.qml");
      ".config/DankMaterialShell/plugins/codexLimit/CodexSettings.qml".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "CodexSettings.qml");
      ".config/DankMaterialShell/plugins/codexLimit/codex-limit.py".source =
        config.lib.file.mkOutOfStoreSymlink (dotfile "codex-limit.py");
    };
  };
}
