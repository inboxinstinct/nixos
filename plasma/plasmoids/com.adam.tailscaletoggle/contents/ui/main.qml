import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // "running", "stopped", "needslogin", "daemonoff", "busy"
    property string tsState: "busy"
    readonly property string statusCmd: "tailscale status --json --peers=false 2>/dev/null"
    // `up` must repeat every non-default pref, so keep these in sync with services.tailscale.extraSetFlags
    readonly property string upCmd: "tailscale up --ssh --operator=adam"
    readonly property string downCmd: "tailscale down"
    readonly property string startDaemonCmd: "ghostty -e bash -ic 'tson; read -p \"Press Enter to close\"'"

    preferredRepresentation: fullRepresentation
    toolTipMainText: "Tailscale"
    toolTipSubText: ({
        running: "Connected. Click to disconnect.",
        stopped: "Disconnected. Click to connect.",
        needslogin: "Needs login. Click to connect.",
        daemonoff: "Fully off (tsoff). Click to turn on.",
        busy: "Working…"
    })[tsState]

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            if (source === root.statusCmd) {
                var out = (data["stdout"] || "").trim()
                if (out === "") { root.tsState = "daemonoff"; return }
                try {
                    var s = JSON.parse(out).BackendState
                    root.tsState = s === "Running" ? "running" : (s === "NeedsLogin" ? "needslogin" : "stopped")
                } catch (e) { root.tsState = "daemonoff" }
            } else {
                refresh()
            }
        }
    }

    function refresh() { exec.connectSource(statusCmd) }

    function toggle() {
        var cmd = tsState === "running" ? downCmd
                : tsState === "daemonoff" ? startDaemonCmd
                : upCmd
        tsState = "busy"
        exec.connectSource(cmd)
    }

    Timer { interval: 5000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

    fullRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        Layout.preferredWidth: Math.max(Kirigami.Units.iconSizes.small, height)
        hoverEnabled: true
        onClicked: root.toggle()

        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing / 2
            source: "network-vpn"
            active: parent.containsMouse
            opacity: root.tsState === "running" ? 1.0 : 0.45
        }
        Rectangle {
            width: Math.round(parent.height * 0.3); height: width; radius: width / 2
            anchors.right: parent.right; anchors.bottom: parent.bottom
            color: ({ running: "#3fb950", stopped: "#8b949e", needslogin: "#d29922", daemonoff: "#f85149", busy: "#58a6ff" })[root.tsState]
            border.width: 1; border.color: Kirigami.Theme.backgroundColor
        }
    }
}
