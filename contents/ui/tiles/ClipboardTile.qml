import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import ".."

// Clipboard history from Klipper (which runs inside plasmashell); click to browse it
Tile {
    id: tile

    property int itemCount: 0
    // Same condition as the KlipperHolder Loader in main.qml. The Clipboard page builds its own
    // history model, which in any other process (plasmoidviewer) is a second Klipper on the
    // same history database: it can wipe the saved history and registers Klipper's shortcuts
    // again. Outside plasmashell the tile isn't offered, so that page can't be opened.
    readonly property bool inPlasmashell: Qt.application.name === "plasmashell"

    available: inPlasmashell && klipper.registered
    iconName: "klipper-symbolic"
    label: i18n("Clipboard")
    status: itemCount > 0 ? i18ncp("Number of clipboard history entries", "%1 item", "%1 items", itemCount) : i18n("Empty")

    onActivated: root.pageRequested("clipboard")

    DBus.DBusServiceWatcher {
        id: klipper
        busType: DBus.BusType.Session
        watchedService: "org.kde.klipper"
    }

    function refresh() {
        if (!inPlasmashell) {
            return;
        }
        DBus.SessionBus.asyncCall({
            "service": "org.kde.klipper",
            "path": "/klipper",
            "iface": "org.kde.klipper.klipper",
            "member": "getClipboardHistoryMenu"
        }, (reply) => {
            tile.itemCount = Array.from(reply.value || []).length;
        }, () => {
            tile.itemCount = 0;
        });
    }

    Connections {
        target: root
        function onExpandedChanged() {
            if (root.expanded) {
                tile.refresh();
            }
        }
    }

    Component.onCompleted: refresh()
}
