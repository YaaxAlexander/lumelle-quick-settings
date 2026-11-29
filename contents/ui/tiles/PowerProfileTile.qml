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

    // Wheel up: one profile towards performance; down: towards power saving; nothing past the ends.
    // The daemon's list has no guaranteed order, so it's sorted by this rank; unknown profiles
    // are left out of the steps (from one of them the wheel does nothing).
    readonly property var profileRank: ({ "power-saver": 0, "balanced": 1, "performance": 2 })
    // A touchpad sends many small deltas: they add up here and every 120 (one wheel notch) is one
    // step, the remainder is kept for the next event. Turning back the other way drops it, so a
    // leftover half gesture can't add to a later one in the opposite direction
    property int wheelDelta: 0

    function stepProfile(steps) {
        const ordered = Array.from(power.profileList)
            .filter(name => name in profileRank)
            .sort((a, b) => profileRank[a] - profileRank[b]);
        const index = ordered.indexOf(profile);
        if (index < 0) {
            return;
        }
        const target = Math.max(0, Math.min(ordered.length - 1, index + steps));
        if (target !== index) {
            power.setProfile(ordered[target]);
        }
    }

    function addWheelDelta(delta) {
        if (delta === 0) {
            return;
        }
        if (wheelDelta !== 0 && Math.sign(delta) !== Math.sign(wheelDelta)) {
            wheelDelta = 0;
        }
        wheelDelta += delta;
        const steps = Math.trunc(wheelDelta / 120);
        wheelDelta -= steps * 120;
        if (steps !== 0) {
            stepProfile(steps);
        }
    }

    WheelHandler {
        enabled: power.available
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            // angleDelta, like the volume applet: Qt fills it for touchpads too, in 1/8 degree
            tile.addWheelDelta(event.inverted ? -event.angleDelta.y : event.angleDelta.y);
        }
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
