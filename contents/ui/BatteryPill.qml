import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery

// Laptops: a small pill in the header with the charge, as in Quick Settings. Whether it's
// plugged in and charging, and the time left, are in the tooltip.
Rectangle {
    id: pill

    readonly property bool available: battery.hasInternalBatteries
    readonly property int remaining: battery.smoothedRemainingMsec

    readonly property string stateText: {
        switch (battery.state) {
        case BatteryControlModel.Charging:
            return i18n("Plugged in, charging");
        case BatteryControlModel.FullyCharged:
            return i18n("Plugged in, fully charged");
        default:
            return battery.pluggedIn ? i18n("Plugged in, not charging") : i18n("On battery");
        }
    }
    readonly property string timeText: {
        if (remaining <= 0) {
            return "";
        }
        const time = KCoreAddons.Format.formatDuration(remaining, KCoreAddons.FormatTypes.HideSeconds);
        switch (battery.state) {
        case BatteryControlModel.Charging:
            return i18nc("Time until the battery is full", "%1 until full", time);
        case BatteryControlModel.Discharging:
            return i18nc("Battery time left", "%1 remaining", time);
        default:
            return "";
        }
    }

    implicitHeight: Kirigami.Units.gridUnit * 2.2
    implicitWidth: batteryRow.implicitWidth + Kirigami.Units.largeSpacing * 2
    radius: height / 2
    color: Qt.alpha(Kirigami.Theme.textColor, 0.1)

    Accessible.role: Accessible.StaticText
    Accessible.name: i18nc("Battery charge, for screen readers", "Battery %1%", Math.round(battery.percent))
    Accessible.description: pill.toolTipText

    readonly property string toolTipText: timeText !== "" ? stateText + "\n" + timeText : stateText

    HoverHandler {
        id: hover
    }

    PC3.ToolTip.text: pill.toolTipText
    PC3.ToolTip.visible: hover.hovered
    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay

    RowLayout {
        id: batteryRow
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        // Same icon as the panel's battery indicator
        Kirigami.Icon {
            Layout.preferredWidth: Kirigami.Units.iconSizes.small
            Layout.preferredHeight: Kirigami.Units.iconSizes.small
            source: {
                const level = Math.max(0, Math.min(100, Math.round(battery.percent / 10) * 10));
                const charging = battery.pluggedIn && battery.state === BatteryControlModel.Charging;
                return "battery-" + String(level).padStart(3, "0") + (charging ? "-charging" : "") + "-symbolic";
            }
        }
        PC3.Label {
            text: i18nc("Battery charge in the header pill", "%1%", Math.round(battery.percent))
            font.weight: Font.Bold
            font.features: ({ "tnum": 1 })
        }
    }

    BatteryControlModel {
        id: battery
    }
}
