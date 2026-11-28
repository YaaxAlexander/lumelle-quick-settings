import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import ".."

Tile {
    id: tile

    readonly property string profile: power.profile

    available: power.available
    // Highlighted whenever a non-default profile is active, like the battery applet's status
    checked: profile !== "" && profile !== (power.configuredProfile || "balanced")
    iconName: power.icons[profile] ?? "speedometer"
    label: i18n("Power Mode")
    status: power.names[profile] ?? profile
    hasDetails: true
    detailsTooltip: i18n("Power management settings")

    onActivated: menu.open(tile.width / 2, tile.height / 2)
    onDetailsRequested: root.openKcm("kcm_powerdevilprofilesconfig")

    PowerProfileControl {
        id: power
        visible: false
    }

    PlasmaExtras.Menu {
        id: menu
        visualParent: tile
    }

    Instantiator {
        model: power.profileList
        delegate: PlasmaExtras.MenuItem {
            required property string modelData
            text: power.names[modelData] ?? modelData
            icon: power.icons[modelData] ?? ""
            checkable: true
            checked: modelData === tile.profile
            onClicked: power.setProfile(modelData)
        }
        onObjectAdded: (index, object) => menu.addMenuItem(object)
        onObjectRemoved: (index, object) => menu.removeMenuItem(object)
    }
}
