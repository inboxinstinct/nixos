import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    fullRepresentation: Item {
        readonly property int thickness: Kirigami.Units.largeSpacing
        Layout.minimumWidth: root.vertical ? -1 : thickness
        Layout.preferredWidth: root.vertical ? -1 : thickness
        Layout.maximumWidth: root.vertical ? -1 : thickness
        Layout.minimumHeight: root.vertical ? thickness : -1
        Layout.preferredHeight: root.vertical ? thickness : -1
        Layout.maximumHeight: root.vertical ? thickness : -1

        Rectangle {
            anchors.centerIn: parent
            width: root.vertical ? parent.width * 0.5 : 1
            height: root.vertical ? 1 : parent.height * 0.5
            color: Kirigami.Theme.textColor
            opacity: 0.25
        }
    }
}
