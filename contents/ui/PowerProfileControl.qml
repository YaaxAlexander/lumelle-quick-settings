import QtQuick
import org.kde.plasma.private.batterymonitor

// Power profiles (power-profiles-daemon, through the battery applet's own module), with
// their names and icons. Shared by the Power Mode tile and the battery page.
Item {
    id: control

    readonly property string profile: profiles.activeProfile
    readonly property var profileList: profiles.profiles
    readonly property string configuredProfile: profiles.configuredProfile
    readonly property bool available: profiles.isPowerProfileDaemonInstalled && profiles.profiles.length > 0
    readonly property var names: ({
        "power-saver": i18n("Power Save"),
        "balanced": i18n("Balanced"),
        "performance": i18n("Performance")
    })
    readonly property var icons: ({
        "power-saver": "battery-profile-powersave-symbolic",
        "balanced": "speedometer",
        "performance": "battery-profile-performance-symbolic"
    })

    function setProfile(name) {
        profiles.setProfile(name);
    }

    PowerProfilesControl {
        id: profiles
        isSilent: true
    }
}
