import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Laptops: a small pill in the header with the charge, as in Quick Settings. Whether it's
// plugged in and charging, and the time left, are in the tooltip; a click opens the battery
// page.
Rectangle {
    id: pill

    readonly property bool available: battery.hasInternalBatteries

    implicitHeight: Kirigami.Units.gridUnit * 2.2
    implicitWidth: batteryRow.implicitWidth + Kirigami.Units.largeSpacing * 2
    radius: height / 2
    color: Qt.alpha(Kirigami.Theme.textColor, hover.hovered ? 0.16 : 0.1)
    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

    Accessible.role: Accessible.Button
    Accessible.name: i18nc("Battery charge, for screen readers", "Battery %1%", battery.percent)
    Accessible.description: pill.toolTipText
    Accessible.onPressAction: root.pageRequested("battery")

    readonly property string toolTipText: battery.timeText !== "" ? battery.stateText + "\n" + battery.timeText : battery.stateText

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        onTapped: root.pageRequested("battery")
    }

    PC3.ToolTip.text: pill.toolTipText
    PC3.ToolTip.visible: hover.hovered
    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

    RowLayout {
        id: batteryRow
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            source: battery.iconName
        }
        PC3.Label {
            text: i18nc("Battery charge in the header pill", "%1%", battery.percent)
            font.weight: Font.Bold
            font.features: ({ "tnum": 1 })
        }
    }

    BatteryStatus {
        id: battery
        visible: false
    }
}
