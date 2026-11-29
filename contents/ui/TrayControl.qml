import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.workspace.dbus as DBus

// The tray for the panel icons, the popup's pills and the Tray page: the shared item list
// and what a click does. The list comes from backends/TrayModelBackend.qml (the private
// module stays there); each item is a plain object, see that file.
Item {
    id: tray

    // The loaded TrayModelBackend, or null when the private module is missing
    property var backend: null

    readonly property bool available: backend !== null
    readonly property var items: backend ? backend.sniItems : []
    readonly property var bySource: backend ? backend.bySource : ({})
    // ListModel of sources: repeat over this and look the item up in bySource, so a delegate
    // survives icon and tooltip changes
    readonly property var keys: backend ? backend.keys : null

    readonly property alias menu: menu

    // True while the popup is open: a menu opened from it closes with it
    property bool popupOpen: false

    // Ids hidden from the panel; they stay in the popup
    readonly property var hiddenIds: Array.from(Plasmoid.configuration.hiddenPanelSni)

    // Passive apps only show in the popup, like the stock tray's hidden section
    function inPanel(sni) {
        return sni !== null && sni !== undefined && !sni.passive && !hiddenIds.includes(sni.id);
    }
    readonly property int panelCount: items.filter(sni => inPanel(sni)).length

    // Menus dock on the screen-facing side of a panel icon, like the keyboard layout menu
    readonly property int panelMenuPlacement: {
        switch (Plasmoid.location) {
        case PlasmaCore.Types.TopEdge:
            return PlasmaExtras.Menu.BottomPosedLeftAlignedPopup;
        case PlasmaCore.Types.LeftEdge:
            return PlasmaExtras.Menu.RightPosedTopAlignedPopup;
        case PlasmaCore.Types.RightEdge:
            return PlasmaExtras.Menu.LeftPosedTopAlignedPopup;
        case PlasmaCore.Types.BottomEdge:
        default:
            return PlasmaExtras.Menu.TopPosedLeftAlignedPopup;
        }
    }

    // The click position the app gets, in screen coordinates as in the stock tray. Apps that
    // ignore it (most on Wayland) lose nothing.
    function screenPoint(item) {
        if (!item) {
            return Qt.point(0, 0);
        }
        const p = item.mapToGlobal(item.width / 2, item.height / 2);
        return Qt.point(Math.round(p.x), Math.round(p.y));
    }

    function sniCall(sni, member, signature, args, onError) {
        DBus.SessionBus.asyncCall({
            "service": sni.service,
            "path": sni.path,
            "iface": "org.kde.StatusNotifierItem",
            "member": member,
            "signature": signature,
            "arguments": args
        }, () => {}, error => {
            if (onError) {
                onError(error);
            }
        });
    }

    // Left click. Menu-only items (ItemIsMenu) have no Activate: they open their menu, and so
    // does an item whose Activate fails (libappindicator apps), as in the stock tray.
    // Wayland: the stock tray first asks KWin for an activation token and hands it over with
    // ProvideXdgActivationToken. QML can't request one, so an app may not be able to raise
    // its window; nothing replaces the token here.
    function activate(sni, anchor, placement, popup) {
        if (!sni) {
            return;
        }
        const pos = screenPoint(anchor);
        if (sni.isMenu) {
            openMenu(sni, anchor, placement, popup);
            return;
        }
        const source = sni.source;
        sniCall(sni, "Activate", "(ii)", [pos.x, pos.y], () => {
            // Only if the app is still there and the popup didn't close in the meantime
            const current = tray.bySource[source];
            if (current && (!popup || tray.popupOpen)) {
                openMenu(current, anchor, placement, popup);
            }
        });
    }

    // Middle click
    function secondaryActivate(sni, anchor) {
        if (!sni) {
            return;
        }
        const pos = screenPoint(anchor);
        sniCall(sni, "SecondaryActivate", "(ii)", [pos.x, pos.y]);
    }

    // Wheel. A zero delta is never sent: some clients break on it (stock tray, kmix).
    function scroll(sni, angleDelta) {
        if (!sni) {
            return;
        }
        if (angleDelta.y !== 0) {
            sniCall(sni, "Scroll", "(is)", [angleDelta.y, "vertical"]);
        }
        if (angleDelta.x !== 0) {
            sniCall(sni, "Scroll", "(is)", [angleDelta.x, "horizontal"]);
        }
    }

    function openMenu(sni, anchor, placement, popup) {
        if (!sni) {
            return;
        }
        const pos = screenPoint(anchor);
        menu.openFor(sni, anchor, placement, pos.x, pos.y, popup);
    }

    onPopupOpenChanged: {
        if (!popupOpen && menu.fromPopup) {
            menu.close();
        }
    }

    SniMenu {
        id: menu
        items: tray.items
    }
}
