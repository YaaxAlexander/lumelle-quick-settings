import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami

// Panel button: tray apps (if turned on), then the indicators in the order set in the settings
// (panelIndicators), side by side like the system tray.
// Each indicator lives in its own file so a missing Plasma component only hides that icon.
MouseArea {
    id: compact

    property bool wasExpanded: false
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int iconSize: {
        const thickness = vertical ? width : height;
        // Same default as the system tray: small-medium icons, smaller only on thin panels
        return Math.min(Kirigami.Units.iconSizes.smallMedium, Kirigami.Units.iconSizes.roundedIconSize(thickness));
    }
    readonly property bool anyIndicator: network.shown || volume.shown || battery.shown || notifications.shown

    // Each indicator sits in its own grid cell, so the order comes from the setting without
    // recreating them (the wheel needs the volume one). Cell 0 is the tray; unknown ids in the
    // setting are skipped, and cells left empty by hidden indicators take no space.
    readonly property var indicatorOrder: Array.from(Plasmoid.configuration.panelIndicators)
        .filter(id => ["notifications", "network", "volume", "battery"].includes(id))
    readonly property int lastSlot: indicatorOrder.length + 1
    // 1-based cell, 0 when the indicator isn't in the list
    function slotOf(id) {
        return indicatorOrder.indexOf(id) + 1;
    }

    Layout.minimumWidth: vertical ? -1 : layout.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.maximumWidth: vertical ? -1 : Layout.minimumWidth
    Layout.minimumHeight: vertical ? layout.implicitHeight + Kirigami.Units.smallSpacing * 2 : -1
    Layout.maximumHeight: vertical ? Layout.minimumHeight : -1

    hoverEnabled: true
    onPressed: wasExpanded = root.expanded
    onClicked: root.expanded = !wasExpanded

    // Scroll anywhere on the button to change the volume
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            if (volume.item && volume.item.step) {
                volume.item.step(event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x);
            }
        }
    }

    GridLayout {
        id: layout
        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.smallSpacing

        // Tray apps, left of the indicators, only if turned on (they're always in the popup).
        // They take their own clicks and wheel; the list lives in main.qml, so this view can
        // come and go without the model.
        Loader {
            id: trayIcons
            readonly property bool shown: status === Loader.Ready && root.tray.panelCount > 0
            visible: shown
            Layout.row: 0
            Layout.column: 0
            Layout.alignment: Qt.AlignCenter
            active: root.tray.available && Plasmoid.configuration.showPanelTrayIcons
            source: "TrayIcons.qml"
            Binding {
                target: trayIcons.item
                property: "vertical"
                value: compact.vertical
                when: trayIcons.status === Loader.Ready
            }
            Binding {
                target: trayIcons.item
                property: "iconSize"
                value: compact.iconSize
                when: trayIcons.status === Loader.Ready
            }
        }

        Loader {
            id: network
            readonly property int slot: compact.slotOf("network")
            readonly property bool shown: slot > 0 && status === Loader.Ready && item.available
            visible: shown
            active: slot > 0
            source: "indicators/NetworkIndicator.qml"
            Layout.row: compact.vertical ? slot : 0
            Layout.column: compact.vertical ? 0 : slot
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            Layout.alignment: Qt.AlignCenter
        }
        // Always loaded, even when hidden: the wheel changes the volume through it
        Loader {
            id: volume
            readonly property int slot: compact.slotOf("volume")
            readonly property bool shown: slot > 0 && status === Loader.Ready && item.available
            visible: shown
            source: "indicators/VolumeIndicator.qml"
            Layout.row: compact.vertical ? slot : 0
            Layout.column: compact.vertical ? 0 : slot
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            Layout.alignment: Qt.AlignCenter
        }
        // Sized by its content: the icon plus, if on, the percentage
        Loader {
            id: battery
            readonly property int slot: compact.slotOf("battery")
            readonly property bool shown: slot > 0 && status === Loader.Ready && item.available
            visible: shown
            active: slot > 0
            source: "indicators/BatteryIndicator.qml"
            Layout.row: compact.vertical ? slot : 0
            Layout.column: compact.vertical ? 0 : slot
            Layout.alignment: Qt.AlignCenter
            Binding {
                target: battery.item
                property: "vertical"
                value: compact.vertical
                when: battery.status === Loader.Ready
            }
            Binding {
                target: battery.item
                property: "iconSize"
                value: compact.iconSize
                when: battery.status === Loader.Ready
            }
            Binding {
                target: battery.item
                property: "showPercent"
                value: Plasmoid.configuration.showBatteryPercent
                when: battery.status === Loader.Ready
            }
            Binding {
                target: battery.item
                property: "maximumTextWidth"
                value: compact.width - Kirigami.Units.smallSpacing * 2
                when: battery.status === Loader.Ready && compact.vertical
            }
        }
        Loader {
            id: notifications
            readonly property int slot: compact.slotOf("notifications")
            readonly property bool shown: slot > 0 && status === Loader.Ready && item.available
            visible: shown
            active: slot > 0
            source: "indicators/NotificationIndicator.qml"
            Layout.row: compact.vertical ? slot : 0
            Layout.column: compact.vertical ? 0 : slot
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            Layout.alignment: Qt.AlignCenter
            Binding {
                target: notifications.item
                property: "alwaysShow"
                value: Plasmoid.configuration.alwaysShowNotificationIndicator
                when: notifications.status === Loader.Ready
            }
        }

        // Fallback when every indicator is hidden or unavailable
        Kirigami.Icon {
            visible: !compact.anyIndicator
            Layout.row: compact.vertical ? compact.lastSlot : 0
            Layout.column: compact.vertical ? 0 : compact.lastSlot
            source: Plasmoid.icon
            active: compact.containsMouse
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            Layout.alignment: Qt.AlignCenter
        }
    }
}
