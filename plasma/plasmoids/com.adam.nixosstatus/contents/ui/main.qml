import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string repo: "/home/adam/nixos"
    // Prints: <uncommitted files> <commits since last switch that touch config> <unpushed commits>
    // Last switch time = mtime of the /run/current-system symlink, which is replaced on every switch.
    readonly property string statusCmd: "cd " + repo + " && "
        + "u=$(git status --porcelain | wc -l); "
        + "s=$(stat -c %Y /run/current-system); "
        // plasma/plasmoids and plasma/icons are used live from the repo, so changes there need no rebuild
        + "r=$(git log --since=@$s --format=%H -- . ':!*.md' ':!plasma/plasmoids' ':!plasma/icons' | wc -l); "
        + "p=$(git rev-list --count @{u}..HEAD 2>/dev/null || echo 0); "
        + "echo $u $r $p"
    readonly property string rebuildCmd: "ghostty --working-directory=" + repo
        + " -e bash -ic 'nh os switch; read -p \"Press Enter to close\"'"

    property int uncommitted: 0
    property int unbuilt: 0
    property int unpushed: 0
    // Most important first: needs rebuild > uncommitted > unpushed > all good
    readonly property string level: unbuilt > 0 ? "rebuild" : uncommitted > 0 ? "dirty" : unpushed > 0 ? "unpushed" : "clean"

    preferredRepresentation: fullRepresentation
    toolTipMainText: "NixOS config"
    toolTipSubText: {
        var lines = []
        if (unbuilt > 0) lines.push(unbuilt + " commit(s) not rebuilt yet")
        if (uncommitted > 0) lines.push(uncommitted + " uncommitted change(s)")
        if (unpushed > 0) lines.push(unpushed + " commit(s) not pushed")
        if (lines.length === 0) lines.push("Up to date")
        lines.push("Click to rebuild")
        return lines.join("\n")
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            disconnectSource(source)
            if (source !== root.statusCmd) return
            var f = (data["stdout"] || "").trim().split(/\s+/)
            if (f.length === 3) {
                root.uncommitted = parseInt(f[0]) || 0
                root.unbuilt = parseInt(f[1]) || 0
                root.unpushed = parseInt(f[2]) || 0
            }
        }
    }

    Timer { interval: 10000; running: true; repeat: true; triggeredOnStart: true; onTriggered: exec.connectSource(root.statusCmd) }

    fullRepresentation: MouseArea {
        Layout.minimumWidth: Kirigami.Units.iconSizes.small
        Layout.preferredWidth: Math.max(Kirigami.Units.iconSizes.small, height)
        hoverEnabled: true
        onClicked: exec.connectSource(root.rebuildCmd)

        Kirigami.Icon {
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing / 2
            source: "/home/adam/nixos/plasma/icons/nix-pixel.svg"
            active: parent.containsMouse
        }
        Rectangle {
            visible: root.level !== "clean"
            width: Math.round(parent.height * 0.3); height: width; radius: width / 2
            anchors.right: parent.right; anchors.bottom: parent.bottom
            color: ({ rebuild: "#f0883e", dirty: "#d29922", unpushed: "#58a6ff" })[root.level] || "transparent"
            border.width: 1; border.color: Kirigami.Theme.backgroundColor
        }
    }
}
