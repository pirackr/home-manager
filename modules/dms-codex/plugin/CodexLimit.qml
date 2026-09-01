import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginComponent {
    id: root
    layerNamespacePlugin: "codex-limit"

    property var payload: null
    property bool loading: true
    property string lastError: ""
    property string lastUpdated: ""

    // from settings (seconds)
    property int pollInterval: (pluginData.pollInterval ?? 30)

    // derived
    property int primaryUsed: payload ? (payload.primary_used ?? 0) : 0
    property int primaryLeft: payload ? (payload.primary_left ?? 0) : 0
    property int secondaryUsed: payload ? (payload.secondary_used ?? 0) : 0
    property int secondaryLeft: payload ? (payload.secondary_left ?? 0) : 0
    property int resetsAvailable: payload ? (payload.resets_available ?? 0) : 0
    property string planType: payload ? (payload.plan ?? "") : ""

    function colorForLeft(left) {
        if (left <= 15) return Theme.error
        if (left <= 35) return Theme.secondary  // amber-ish via secondary
        return Theme.primary
    }

    function barColor(used) {
        let left = 100 - used
        return colorForLeft(left)
    }

    function fmtResetAfter(sec) {
        if (sec == null || sec === undefined) return "—"
        if (sec < 0) return "expired"
        let h = Math.floor(sec / 3600)
        let m = Math.floor((sec % 3600) / 60)
        if (h > 24) {
            let d = Math.floor(h / 24)
            let rh = h % 24
            return "in " + d + "d " + rh + "h"
        }
        if (h > 0) return "in " + h + "h " + m + "m"
        return "in " + m + "m"
    }

    function fmtDate(epochSec) {
        if (!epochSec) return "—"
        let d = new Date(epochSec * 1000)
        try { return d.toLocaleString(Qt.locale(), "MMM d, hh:mm") } catch(e) { return d.toLocaleString() }
    }

    function fmtTimeOnly(epochSec) {
        if (!epochSec) return "—"
        let d = new Date(epochSec * 1000)
        try { return d.toLocaleTimeString() } catch(e) { return d.toLocaleTimeString() }
    }

    function refresh() {
        loading = true
        lastError = ""
        fetcher.running = true
    }

    // fetcher
    Process {
        id: fetcher
        // sh -c expands $HOME / ~
        command: ["sh", "-c", "python3 ~/.config/DankMaterialShell/plugins/codexLimit/codex-limit.py"]
        stdout: SplitParser {
            onRead: line => {
                let t = line.trim()
                if (!t) return
                try {
                    let j = JSON.parse(t)
                    if (j.ok) {
                        root.payload = j
                        root.lastError = ""
                    } else {
                        root.lastError = j.error || "unknown error"
                        if (j.body) console.log("codex-limit body:", j.body)
                    }
                    root.lastUpdated = new Date().toLocaleTimeString()
                } catch (e) {
                    root.lastError = "parse: " + e + " | " + t.slice(0,120)
                    console.log("codex-limit parse error", e, t)
                }
                root.loading = false
            }
        }
        stderr: SplitParser {
            onRead: line => {
                if (line.trim()) {
                    console.log("codex-limit stderr:", line)
                    root.lastError = line.trim().slice(0,120)
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0 && root.loading) {
                root.lastError = "exit " + code
                root.loading = false
            }
        }
    }

    Timer {
        id: pollTimer
        interval: root.pollInterval * 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: root.refresh()

    // --- Bar pill (horizontal) ---
    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS
            anchors.verticalCenter: parent.verticalCenter

            DankIcon {
                name: "code"
                size: Theme.iconSize - 2
                color: root.loading ? Theme.surfaceVariantText : root.barColor(root.primaryUsed)
                anchors.verticalCenter: parent.verticalCenter
            }
            StyledText {
                text: {
                    if (root.loading && !root.payload) return "codex…"
                    if (root.lastError && !root.payload) return "codex err"
                    return root.primaryLeft + "% · " + root.secondaryLeft + "%"
                }
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: root.loading ? Theme.surfaceVariantText : Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
            // subtle dot for resets
            Rectangle {
                visible: root.resetsAvailable > 0
                width: 6; height: 6; radius: 3
                color: Theme.secondary
                anchors.verticalCenter: parent.verticalCenter
                opacity: 0.9
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS
            anchors.horizontalCenter: parent.horizontalCenter
            DankIcon {
                name: "code"
                size: Theme.iconSize - 2
                color: root.loading ? Theme.surfaceVariantText : root.barColor(root.primaryUsed)
                anchors.horizontalCenter: parent.horizontalCenter
            }
            StyledText {
                text: root.loading && !root.payload ? "…" : root.primaryLeft + "%"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // --- Popout ---
    popoutContent: Component {
        PopoutComponent {
            id: popout
            headerText: "Codex Limits"
            detailsText: (root.planType ? (root.planType + " · ") : "") + (root.lastUpdated ? "updated " + root.lastUpdated : "fetching…")
            showCloseButton: true

            Column {
                width: parent.width
                spacing: Theme.spacingM

                // Error banner
                Rectangle {
                    visible: root.lastError !== ""
                    width: parent.width
                    height: errText.implicitHeight + Theme.spacingS*2
                    radius: Theme.cornerRadius
                    color: Theme.withAlpha(Theme.error, 0.12)
                    border.color: Theme.withAlpha(Theme.error, 0.25)
                    border.width: 1
                    StyledText {
                        id: errText
                        anchors.fill: parent
                        anchors.margins: Theme.spacingS
                        text: "⚠ " + root.lastError
                        color: Theme.error
                        font.pixelSize: Theme.fontSizeSmall
                        wrapMode: Text.WordWrap
                    }
                }

                // 5h window
                Column {
                    width: parent.width
                    spacing: Theme.spacingXS
                    Row {
                        width: parent.width
                        spacing: Theme.spacingS
                        StyledText { text: "5-hour"; font.weight: Font.DemiBold; font.pixelSize: Theme.fontSizeMedium; color: Theme.surfaceText }
                        Item { width: Theme.spacingS; height: 1 }
                        StyledText {
                            text: root.loading && !root.payload ? "…" : root.primaryLeft + "% left · " + root.primaryUsed + "% used"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    // bar
                    Rectangle {
                        width: parent.width; height: 10; radius: 5
                        color: Theme.surfaceContainerHigh
                        clip: true
                        Rectangle {
                            width: parent.width * (root.primaryUsed / 100.0)
                            height: parent.height; radius: 5
                            color: root.barColor(root.primaryUsed)
                            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }
                    Row {
                        width: parent.width
                        StyledText {
                            text: root.payload ? fmtResetAfter(root.payload.primary_reset_after) : "—"
                            font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText
                        }
                        Item { width: 6; height: 1 }
                        StyledText {
                            text: root.payload && root.payload.primary_reset_at ? "· " + fmtDate(root.payload.primary_reset_at) : ""
                            font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.outlineVariant; opacity: 0.35 }

                // Weekly window
                Column {
                    width: parent.width
                    spacing: Theme.spacingXS
                    Row {
                        width: parent.width
                        spacing: Theme.spacingS
                        StyledText { text: "Weekly"; font.weight: Font.DemiBold; font.pixelSize: Theme.fontSizeMedium; color: Theme.surfaceText }
                        StyledText {
                            text: root.loading && !root.payload ? "…" : root.secondaryLeft + "% left · " + root.secondaryUsed + "% used"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Rectangle {
                        width: parent.width; height: 10; radius: 5
                        color: Theme.surfaceContainerHigh
                        clip: true
                        Rectangle {
                            width: parent.width * (root.secondaryUsed / 100.0)
                            height: parent.height; radius: 5
                            color: root.barColor(root.secondaryUsed)
                            Behavior on width { NumberAnimation { duration: 400 } }
                        }
                    }
                    Row {
                        width: parent.width
                        StyledText {
                            text: root.payload ? fmtResetAfter(root.payload.secondary_reset_after) : "—"
                            font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText
                        }
                        Item { width: 6; height: 1 }
                        StyledText {
                            text: root.payload && root.payload.secondary_reset_at ? "· " + fmtDate(root.payload.secondary_reset_at) : ""
                            font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceVariantText
                        }
                    }
                }

                Rectangle { width: parent.width; height: 1; color: Theme.outlineVariant; opacity: 0.35 }

                // Resets
                Row {
                    width: parent.width
                    spacing: Theme.spacingS
                    DankIcon { name: "restart_alt"; size: Theme.iconSize - 2; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        StyledText {
                            text: root.resetsAvailable > 0 ? root.resetsAvailable + " reset credit available" : "No reset credits"
                            font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Medium; color: Theme.surfaceText
                        }
                        StyledText {
                            visible: root.payload && root.payload.resets_expires_at
                            text: root.payload && root.payload.resets_expires_at ? "expires " + new Date(root.payload.resets_expires_at).toLocaleDateString(Qt.locale()) : ""
                            font.pixelSize: Theme.fontSizeSmall - 1; color: Theme.surfaceVariantText
                        }
                    }
                    Item { width: 12; height: 1 }
                }

                // Actions
                Row {
                    width: parent.width
                    spacing: Theme.spacingS
                    Rectangle {
                        width: (parent.width - Theme.spacingS) / 2
                        height: 32; radius: Theme.cornerRadius
                        color: refreshArea.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                        border.color: Theme.outlineVariant; border.width: 1
                        Row {
                            anchors.centerIn: parent; spacing: Theme.spacingXS
                            DankIcon { name: "refresh"; size: 14; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                            StyledText { text: root.loading ? "Refreshing…" : "Refresh"; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceText; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: refreshArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.refresh() }
                    }
                    Rectangle {
                        width: (parent.width - Theme.spacingS) / 2
                        height: 32; radius: Theme.cornerRadius
                        color: openArea.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer
                        border.color: Theme.outlineVariant; border.width: 1
                        Row {
                            anchors.centerIn: parent; spacing: Theme.spacingXS
                            DankIcon { name: "open_in_new"; size: 14; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                            StyledText { text: "Open usage"; font.pixelSize: Theme.fontSizeSmall; color: Theme.surfaceText; anchors.verticalCenter: parent.verticalCenter }
                        }
                        MouseArea { id: openArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["xdg-open", "https://chatgpt.com/codex/settings/usage"]) }
                    }
                }

                StyledText {
                    width: parent.width
                    text: "Reads ~/.pi/agent/auth.json like Codex-Usage. Polls every " + (root.pollInterval < 60 ? root.pollInterval + "s" : (root.pollInterval/60).toFixed(0) + "m") + " (configurable)."
                    font.pixelSize: Theme.fontSizeSmall - 1
                    color: Theme.surfaceVariantText
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    popoutWidth: 380
    popoutHeight: 420
}
