/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Transplanted from Quick Settings (org.community.quicksettings 0.13.1,
    Quick Settings contributors).

    A StatusNotifierItem's own context menu, rendered as a NATIVE menu.

    Per the StatusNotifierItem spec the HOST (whoever shows the icon) owns
    the menu: the item serves a com.canonical.dbusmenu tree at the object
    path in its `Menu` property, and the host displays it and reports clicks
    with Event(id, "clicked", …).  The item's own ContextMenu(x, y) is a
    no-op stub in most apps, so it is only the fallback for items without a
    DBusMenu, as in the stock tray (StatusNotifierItemSource::contextMenu).

    The tree is built as a PlasmaExtras.Menu, libplasma's light wrapper
    around a plain QMenu.  That is what stacks correctly above an applet
    popup: a QQC2 menu opens its own window that the popup paints over.
    Submenus nest through visualParent: giving a Menu the QAction of an item
    turns that QMenu into the item's submenu.

    Transport, all through DBus.SessionBus.asyncCall with the signature as a
    structure and plain JS values.  A bare "iias" is not split into
    arguments and the call goes out empty.  Without a signature the plugin
    takes the types from introspection, and Chromium
    and Electron publish an empty one, so their calls went out without
    arguments.

      1. Properties.Get(org.kde.StatusNotifierItem, Menu)     "(ss)"
      2. AboutToShow(0), plus Event(0, "opened"), like the stock importer:
         Firefox ignores the first and Qt apps the second   "(i)" "(isvu)"
      3. GetLayout(0, -1, the properties used here)          "(iias)"
      4. For each submenu that came back empty, AboutToShow(id) and
         GetLayout(id, -1): apps that build submenus on demand fill them
         only then.  The stock importer asks when a submenu opens, but
         PlasmaExtras.Menu doesn't tell us that, so it happens before the
         menu opens.
      5. A click sends Event(id, "clicked", variant "", 0)    "(isvu)"
         The "v" needs `new DBus.variant(…)`: a plain JS string is encoded
         as itself and the call goes out as "issu", which apps reject.

    Every request carries a serial: a reply for a menu that was closed,
    replaced by another one or whose app went away is dropped.

    Wayland: the stock tray asks KWin for an activation token before a
    click (PlasmaDBusMenuImporter::actionActivated) and hands it to the app
    with ProvideXdgActivationToken.  QML has no way to request one, so a
    window raised from this menu may only flash in the task manager instead
    of coming to the front.
*/
pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.workspace.dbus as DBus

Item {
    id: menu

    // The tray's items, to notice when the app of the open menu goes away
    property var items: []

    // The item whose menu is open or being fetched
    property string source: ""
    property string service: ""
    property string menuPath: ""
    // Requested from the popup: closing the popup closes this menu too
    property bool fromPopup: false

    property Item anchorItem: null
    property int placement: PlasmaExtras.Menu.LeftPosedTopAlignedPopup

    // Bumped by every open and teardown; replies for an older value are stale
    property int serial: 0

    // Every QMenuProxy/QMenuItem built for the current tree; destroyed on
    // rebuild.  QMenuItem is a bare QObject, so the proxies and entries
    // live under this invisible Item.
    property var objects: []
    property var rootProxy: null

    // The DBusMenu properties this menu uses.  icon-data (PNG bytes) is left
    // out: PlasmaExtras.MenuItem.icon only takes a QIcon or a theme name.
    readonly property var layoutProperties: ["type", "label", "enabled", "visible", "icon-name",
        "toggle-type", "toggle-state", "children-display"]

    readonly property bool busy: source !== ""

    Component {
        id: entryComp
        PlasmaExtras.MenuItem {
            required property int nodeId
            // A checkable QAction already flips itself when triggered; the
            // app's own state wins the next time the menu is fetched
            onClicked: menu.sendEvent(nodeId, "clicked")
        }
    }
    Component {
        id: sepComp
        PlasmaExtras.MenuItem {
            separator: true
        }
    }
    Component {
        id: submenuComp
        PlasmaExtras.Menu {}
    }
    Component {
        id: rootComp
        PlasmaExtras.Menu {}
    }

    // Simple values come back wrapped by the D-Bus plugin ({value: x});
    // booleans, arrays and maps don't
    function plain(v) {
        return (v !== null && typeof v === "object" && v.value !== undefined) ? v.value : v
    }

    function call(member, iface, path, signature, args, onReply, onError) {
        const request = serial
        DBus.SessionBus.asyncCall({
            "service": menu.service,
            "path": path,
            "iface": iface,
            "member": member,
            "signature": signature,
            "arguments": args
        }, reply => {
            if (request === menu.serial && onReply)
                onReply(reply)
        }, error => {
            if (request === menu.serial && onError)
                onError(error)
        })
    }

    function isPresent(source) {
        return items.some(sni => sni.source === source)
    }

    // A DBusMenu node arrives as [id, {prop: value}, [children]].  The lists
    // are Qt sequences, not JS arrays (Array.isArray() is false), hence
    // Array.from().
    function parseNode(node) {
        if (!node || typeof node.length !== "number" || node.length < 3)
            return null
        node = Array.from(node)
        const props = {}
        const raw = node[1] || {}
        for (const key in raw)
            props[key] = plain(raw[key])
        const children = []
        for (const child of Array.from(node[2] || [])) {
            const parsed = parseNode(child)
            if (parsed)
                children.push(parsed)
        }
        return {id: Number(plain(node[0])), props: props, children: children}
    }

    function isSubmenu(node) {
        return node.props["children-display"] === "submenu" || node.children.length > 0
    }

    // DBusMenu marks the mnemonic with "_" and a literal underscore with
    // "__"; QAction uses "&" and "&&".  Same rules as libdbusmenuqt's
    // swapMnemonicChar(): only the first mnemonic counts, a trailing "_" is
    // dropped and a literal "&" is escaped.
    function mnemonicLabel(text) {
        let out = ""
        let found = false
        for (let i = 0; i < text.length; ++i) {
            const ch = text[i]
            if (ch === "_") {
                if (i === text.length - 1)
                    continue
                if (text[i + 1] === "_") {
                    out += "_"
                    ++i
                } else if (!found) {
                    found = true
                    out += "&"
                }
            } else if (ch === "&") {
                out += "&&"
            } else {
                out += ch
            }
        }
        return out
    }

    function getLayout(parentId, onTree, onError) {
        call("GetLayout", "com.canonical.dbusmenu", menuPath, "(iias)",
             [parentId, -1, layoutProperties],
             reply => onTree(parseNode(reply.values[1])),
             onError)
    }

    function sendEvent(nodeId, eventId) {
        if (!service || !menuPath || !isPresent(source))
            return
        DBus.SessionBus.asyncCall({
            "service": service,
            "path": menuPath,
            "iface": "com.canonical.dbusmenu",
            "member": "Event",
            "signature": "(isvu)",
            "arguments": [nodeId, eventId, new DBus.variant(""), 0]
        }, () => {}, () => {})
    }

    // Items without a DBusMenu draw their own menu, if any
    function legacyContextMenu(sni, x, y) {
        DBus.SessionBus.asyncCall({
            "service": sni.service,
            "path": sni.path,
            "iface": "org.kde.StatusNotifierItem",
            "member": "ContextMenu",
            "signature": "(ii)",
            "arguments": [x, y]
        }, () => {}, () => {})
    }

    // Recursively add a parsed node as an entry of targetProxy.  Hidden
    // entries are skipped; QMenu collapses leading, trailing and doubled
    // separators on its own.  Returns how many entries were added.
    function buildNode(node, targetProxy) {
        const p = node.props
        if (p.visible === false)
            return 0

        if (p.type === "separator") {
            const sep = sepComp.createObject(null)
            objects.push(sep)
            targetProxy.addMenuItem(sep)
            return 1
        }

        const toggleType = p["toggle-type"] || ""
        const item = entryComp.createObject(null, {
            nodeId: node.id,
            text: mnemonicLabel(String(p.label || "")),
            enabled: p.enabled !== false,
            // Radio entries show as checkmarks: an exclusive QActionGroup
            // can't be made from QML
            checkable: toggleType === "checkmark" || toggleType === "radio",
            checked: p["toggle-state"] === 1
        })
        if (p["icon-name"])
            item.icon = String(p["icon-name"])
        objects.push(item)

        if (isSubmenu(node)) {
            // Attaching the new proxy to the item's action turns it into
            // that item's native submenu
            const sub = submenuComp.createObject(menu, {visualParent: item.action})
            objects.push(sub)
            for (const child of node.children)
                buildNode(child, sub)
        }

        targetProxy.addMenuItem(item)
        return 1
    }

    // Close and destroy the menu (if any) and everything built for it;
    // replies still on their way are dropped
    function teardown() {
        serial++
        if (rootProxy) {
            const r = rootProxy
            rootProxy = null
            if (r.status !== PlasmaExtras.Menu.Closed)
                r.close()
            if (service && menuPath && isPresent(source))
                sendEvent(0, "closed")
            r.destroy()
        }
        for (const obj of objects)
            obj.destroy()
        objects = []
        source = ""
        service = ""
        menuPath = ""
        fromPopup = false
    }

    // x, y: the click in screen coordinates, for the ContextMenu fallback
    function openFor(sni, anchor, menuPlacement, x, y, popup) {
        if (!sni || !sni.service || !sni.path)
            return
        teardown()
        source = sni.source
        service = sni.service
        anchorItem = anchor ?? null
        placement = menuPlacement
        fromPopup = !!popup

        call("Get", "org.freedesktop.DBus.Properties", sni.path, "(ss)", ["org.kde.StatusNotifierItem", "Menu"], reply => {
            const path = String(plain(reply.values[0]) ?? "")
            // "/NO_DBUSMENU" is how KStatusNotifierItem says "no menu"
            if (path === "" || path === "/" || path === "/NO_DBUSMENU") {
                legacyContextMenu(sni, x, y)
                teardown()
                return
            }
            menuPath = path
            const fetch = () => getLayout(0, tree => fillEmptySubmenus(tree), error => {
                console.warn("Lumelle tray: GetLayout failed for", sni.service, error && error.error ? error.error.message : "")
                teardown()
            })
            // The answer doesn't matter: GetLayout comes next either way
            call("AboutToShow", "com.canonical.dbusmenu", path, "(i)", [0], fetch, fetch)
            sendEvent(0, "opened")
        }, () => {
            legacyContextMenu(sni, x, y)
            teardown()
        })
    }

    function fillEmptySubmenus(tree) {
        if (!tree) {
            teardown()
            return
        }
        const empty = []
        const walk = node => {
            for (const child of node.children) {
                if (child.props.visible === false)
                    continue
                if (isSubmenu(child) && child.children.length === 0)
                    empty.push(child)
                else
                    walk(child)
            }
        }
        walk(tree)
        let pending = empty.length
        if (pending === 0) {
            commit(tree)
            return
        }
        // A submenu the app can't fill stays empty; the rest of the menu still opens
        const done = () => {
            if (--pending === 0)
                commit(tree)
        }
        for (const node of empty) {
            const fetch = () => getLayout(node.id, sub => {
                if (sub)
                    node.children = sub.children
                done()
            }, done)
            call("AboutToShow", "com.canonical.dbusmenu", menuPath, "(i)", [node.id], fetch, fetch)
        }
    }

    function commit(tree) {
        // The root node (id 0) is not an entry: per the DBusMenu protocol its
        // children are the menu's top-level items.
        rootProxy = rootComp.createObject(menu, {visualParent: anchorItem, placement: placement})
        let built = 0
        for (const child of tree.children)
            built += buildNode(child, rootProxy)
        if (built > 0) {
            rootProxy.openRelative()
        } else {
            console.warn("Lumelle tray: empty menu for", service)
            teardown()
        }
    }

    function close() {
        if (busy)
            teardown()
    }

    // The app went away: close its menu or drop the pending request
    onItemsChanged: {
        if (busy && !isPresent(source))
            teardown()
    }

    // Whichever way the menu goes away (selection, Escape, focus loss),
    // release everything.  Later, so a clicked entry still sends its Event:
    // QMenu hides before it triggers the action.  The serial keeps that late
    // teardown from cancelling a menu requested in between.
    Connections {
        target: menu.rootProxy
        function onStatusChanged() {
            if (menu.rootProxy && menu.rootProxy.status === PlasmaExtras.Menu.Closed) {
                const closing = menu.serial
                Qt.callLater(() => {
                    if (menu.serial === closing)
                        menu.teardown()
                })
            }
        }
    }
}
