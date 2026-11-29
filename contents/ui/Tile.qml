import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// One quick-settings tile. The files in tiles/ wrap this with a Plasma backend.
// A pill, as in Quick Settings' QuickTile: [icon  Title / status | ›]. The main part toggles;
// the optional › is a separate segment with its own hit area that opens more options.
Item {
    id: tile

    property string iconName
    // A theme name or a QIcon (tray apps); the theme name by default
    property var iconSource: iconName
    // Symbolic icons are tinted with the text colour; tray apps keep their own colours
    property bool iconMask: true
    property string label
    // Unabbreviated name for the tooltip and screen readers
    property string fullLabel: label
    property string status
    property bool checked: false
    property bool available: true
    property bool hasDetails: false
    // When false the tile can't be toggled (e.g. Wi-Fi in airplane mode), but › still works
    property bool toggleEnabled: true
    property string detailsTooltip: i18n("More options")
    property string detailsIconName: "go-next-symbolic"

    signal activated()
    signal detailsRequested()

    readonly property color accent: root.accentColor
    readonly property color fg: checked ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    readonly property alias detailsButton: more

    implicitHeight: Kirigami.Units.gridUnit * 3

    Item {
        id: body
        anchors.fill: parent

        scale: Plasmoid.configuration.animateClick && main.pressed ? 0.95 : 1
        Behavior on scale {
            NumberAnimation {
                duration: Kirigami.Units.longDuration
                easing.type: main.pressed ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 2
            }
        }

        Rectangle {
            id: background
            anchors.fill: parent
            radius: height / 2
            color: tile.checked ? tile.accent : Qt.alpha(Kirigami.Theme.textColor, 0.06)
            border.width: tile.checked ? 0 : 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        }

        T.AbstractButton {
            id: main
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: tile.hasDetails ? more.left : parent.right
            leftPadding: Kirigami.Units.largeSpacing * 2
            rightPadding: Kirigami.Units.smallSpacing
            hoverEnabled: true
            background: Item {
                // Hover and press wash, limited to the main part so the › segment reads apart
                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: tile.fg
                    opacity: main.pressed ? 0.16 : (main.hovered ? 0.08 : 0)
                    Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                }
                // Keyboard focus ring
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -3
                    radius: height / 2
                    color: "transparent"
                    border.width: 2
                    border.color: tile.checked ? tile.fg : tile.accent
                    visible: main.visualFocus
                }
            }
            enabled: tile.toggleEnabled
            opacity: enabled ? 1 : 0.5

            Accessible.role: Accessible.Button
            Accessible.name: tile.fullLabel
            Accessible.description: tile.status
            Accessible.checkable: true
            Accessible.checked: tile.checked

            onClicked: tile.activated()

            PC3.ToolTip.text: tile.fullLabel
            PC3.ToolTip.visible: hovered && tile.fullLabel !== tile.label
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

            contentItem: RowLayout {
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    source: tile.iconSource
                    // "transparent" leaves the icon's own colours alone
                    color: tile.iconMask ? tile.fg : "transparent"
                    isMask: tile.iconMask
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    PC3.Label {
                        Layout.fillWidth: true
                        text: tile.label
                        color: tile.fg
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }

                    PC3.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: tile.status
                        color: tile.fg
                        opacity: tile.checked ? 0.86 : 0.7
                        font: Kirigami.Theme.smallFont
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }
            }
        }

        T.AbstractButton {
            id: more
            visible: tile.hasDetails
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Kirigami.Units.gridUnit * 2.5
            hoverEnabled: true

            Accessible.role: Accessible.Button
            Accessible.name: tile.detailsTooltip

            onClicked: tile.detailsRequested()

            // Always tinted, so the segment stays visible as its own button
            background: Rectangle {
                radius: height / 2
                color: Qt.alpha(tile.fg, more.pressed ? 0.25 : (more.hovered ? 0.15 : 0.08))
                border.width: more.visualFocus ? 2 : 0
                border.color: tile.checked ? tile.fg : tile.accent
                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
            }

            contentItem: Item {
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: Kirigami.Units.iconSizes.small
                    height: width
                    source: tile.detailsIconName
                    color: tile.fg
                    isMask: true
                }
            }

            PC3.ToolTip.text: tile.detailsTooltip
            PC3.ToolTip.visible: hovered
            PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
    }
}
