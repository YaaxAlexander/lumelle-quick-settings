import QtQuick
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.private.battery

// The overall battery state in words, from the battery applet's own module. Shared by the
// header's battery pill and the battery page.
Item {
    id: status

    // The model itself: one row per battery, peripherals included
    readonly property alias model: battery
    readonly property bool hasInternalBatteries: battery.hasInternalBatteries
    readonly property bool hasBatteries: battery.hasBatteries
    readonly property int percent: Math.round(battery.percent)
    readonly property bool pluggedIn: battery.pluggedIn
    readonly property int chargeState: battery.state
    readonly property int chargeStopThreshold: battery.chargeStopThreshold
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
    // Same icon as the panel's battery indicator
    readonly property string iconName: iconFor(battery.percent, battery.pluggedIn && battery.state === BatteryControlModel.Charging)

    function iconFor(percent, charging) {
        const level = Math.max(0, Math.min(100, Math.round(percent / 10) * 10));
        return "battery-" + String(level).padStart(3, "0") + (charging ? "-charging" : "") + "-symbolic";
    }

    BatteryControlModel {
        id: battery
    }
}
