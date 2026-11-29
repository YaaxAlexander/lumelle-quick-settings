/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Transplanted from Quick Settings (org.community.quicksettings 0.13.1,
    Quick Settings contributors).

    Tray apps as their own panel icons, like the stock system tray, left of
    Lumelle's indicators.  Loaded by CompactRepresentation.qml; the item list
    lives in main.qml (root.tray), so unloading this view never touches the
    StatusNotifierModel.

    Rendered in real colours (no isMask): tray icons are the apps' own
    artwork.  Every mouse button and the wheel are taken here, so a click on
    an icon doesn't toggle Lumelle's popup and the wheel doesn't change the
    volume:
      - left: Activate, or the app's menu for menu-only items
      - right: the app's menu
      - middle: SecondaryActivate
      - wheel: Scroll
    Passive apps and the ones hidden by Id (hiddenPanelSni) only show in the
    popup.
*/
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

GridLayout {
    id: icons

    property bool vertical: false
    property int iconSize: Kirigami.Units.iconSizes.smallMedium

    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rowSpacing: Kirigami.Units.smallSpacing
    columnSpacing: Kirigami.Units.smallSpacing

    Repeater {
        model: root.tray.keys

        delegate: MouseArea {
            id: panelSni

            required property string source
            readonly property var sni: root.tray.bySource[source] ?? null

            visible: root.tray.inPanel(sni)
            Layout.preferredWidth: icons.iconSize
            Layout.preferredHeight: icons.iconSize

            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor

            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    root.tray.openMenu(sni, panelSni, root.tray.panelMenuPlacement, false)
                } else if (mouse.button === Qt.MiddleButton) {
                    root.tray.secondaryActivate(sni, panelSni)
                } else {
                    root.tray.activate(sni, panelSni, root.tray.panelMenuPlacement, false)
                }
            }

            onWheel: wheel => {
                root.tray.scroll(sni, wheel.angleDelta)
                wheel.accepted = true
            }

            // The applet's tooltip shows this app while hovered (see main.qml)
            onContainsMouseChanged: {
                if (containsMouse)
                    root.trayHoverSource = source
                else if (root.trayHoverSource === source)
                    root.trayHoverSource = ""
            }
            Component.onDestruction: {
                if (root.trayHoverSource === source)
                    root.trayHoverSource = ""
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Kirigami.Theme.textColor
                opacity: panelSni.pressed ? 0.15 : 0
            }

            // The stock tray icon "bounces": the glyph shrinks to 80 % while
            // the button is held (AbstractItem.qml) and springs back on release
            Kirigami.Icon {
                anchors.fill: parent
                source: panelSni.sni ? (panelSni.sni.icon || "application-x-executable") : ""
                fallback: "application-x-executable"
                active: panelSni.containsMouse
                scale: panelSni.pressed ? 0.8 : 1
                Behavior on scale {
                    NumberAnimation {
                        duration: Kirigami.Units.longDuration
                        easing.type: panelSni.pressed ? Easing.OutCubic : Easing.InCubic
                    }
                }
            }
        }
    }
}
