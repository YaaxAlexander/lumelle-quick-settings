import QtQuick
import org.kde.kirigami as Kirigami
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
    // Mouse wheel: the deltas add up here and every 120 (one notch) is one step, the remainder is
    // kept for the next event. Turning back the other way drops it
    property int wheelDelta: 0
    // Touchpad: at most one step per gesture, once its fingers have scrolled this far. Qt's
    // angleDelta doesn't work here: on Wayland, QtWayland makes it 12 × the scroll distance, so
    // every 10 px was a notch and a short swipe went through several profiles
    readonly property real gestureThreshold: Kirigami.Units.gridUnit * 2
    property real gestureDelta: 0
    property bool gestureStepped: false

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

    function addGestureDelta(delta) {
        if (gestureStepped || delta === 0) {
            return;
        }
        if (gestureDelta !== 0 && Math.sign(delta) !== Math.sign(gestureDelta)) {
            gestureDelta = 0;
        }
        gestureDelta += delta;
        if (Math.abs(gestureDelta) >= gestureThreshold) {
            gestureStepped = true;
            stepProfile(Math.sign(gestureDelta));
        }
    }

    function endGesture() {
        gestureDelta = 0;
        gestureStepped = false;
    }

    WheelHandler {
        enabled: power.available
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        // The handler goes inactive at the touchpad's ScrollEnd (fingers lifted)
        onActiveChanged: if (!active) tile.endGesture()
        onWheel: (event) => {
            // Inverted (natural scrolling): negated, like the volume applet
            const sign = event.inverted ? -1 : 1;
            // Only a touchpad gesture has scroll phases. Not event.device: on Wayland every wheel
            // event comes from the seat's one pointer, which on a laptop reports itself as the
            // touchpad, mouse wheel included
            if (event.phase === Qt.NoScrollPhase) {
                tile.addWheelDelta(sign * event.angleDelta.y);
                return;
            }
            // Momentum keeps scrolling after the fingers are lifted: not a deliberate gesture
            if (event.phase === Qt.ScrollMomentum) {
                return;
            }
            if (event.phase === Qt.ScrollBegin) {
                tile.endGesture();
            }
            // Only pixelDelta counts: QtWayland rounds it and carries the remainder, so a frame under
            // half a pixel has pixelDelta 0 but angleDelta not, and that distance comes back later
            tile.addGestureDelta(sign * event.pixelDelta.y);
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
