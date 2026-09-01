import QtQuick
import qs.Common
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "codexLimit"

    StyledText {
        width: parent.width
        text: "Codex Limit"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }
    StyledText {
        width: parent.width
        text: "Shows 5h + weekly usage from pi auth. Auth is read from ~/.pi/agent/auth.json (same as pi/Codex CLI)."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }
    SliderSetting {
        settingKey: "pollInterval"
        label: "Poll interval"
        description: "How often to refresh from chatgpt.com/backend-api"
        defaultValue: 30
        minimum: 10
        maximum: 1800
        stepSize: 5
        unit: "s"
    }
}
