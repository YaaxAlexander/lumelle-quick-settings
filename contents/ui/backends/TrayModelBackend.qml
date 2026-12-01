/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Transplanted from Quick Settings (org.community.quicksettings 0.13.1,
    Quick Settings contributors).

    Live StatusNotifierItem list.

    The stock system tray does not poll: `StatusNotifierItemHost` keeps a
    QObject per tray item on the session bus and the applet renders a model
    that is updated by D-Bus signals.  `StatusNotifierModel` is that model,
    and plasma-workspace exports it to QML for plasma-mobile (`QML_ELEMENT`),
    so this applet can instantiate it too.  Every NewIcon / NewTitle /
    NewStatus / NewToolTip signal (and item add/remove) reaches the model
    immediately: no polling, no subprocesses.

    The rest of the plasmoid never touches the model's roles.  This bridge
    flattens each row into a plain object
    `{source, service, path, id, title, description, icon, isMenu, passive,
    attention}`:

      - a hidden Repeater creates one zero-sized delegate per model row;
      - each delegate's bindings track the roles it needs, so a
        `dataChanged` for that row re-evaluates them;
      - on any change the delegate writes its current values into `rows`
        (keyed by DataEngineSource, "service/path") and asks for one
        batched rebuild.

    The rebuild publishes `sniItems` (sorted array), `bySource` (source ->
    object) and `keys`, a ListModel of sources only.  Views repeat over
    `keys` and look their item up in `bySource`: a row that only changes
    its icon or tooltip keeps its delegate, so hover, a press in progress
    and the anchor of an opening menu survive an app that updates its icon
    often.  A Repeater over the array would recreate every delegate.

    Only instantiated from main.qml behind a Loader: if this private module
    is missing (non-Plasma system, future rename), only the tray goes away.

    Never read the model's `effectiveStatus` role: Quick Settings documents
    a crash on reading it, blamed on the SystemTraySettings the model
    exported to QML is created without.  The 6.8 code looks guarded against
    that, but nothing here needs the role, so it stays unread.  This bridge
    only reads
    DataEngineSource / Id / Title / ToolTipTitle / ToolTipSubTitle / Icon /
    IconName / AttentionIcon / AttentionIconName / ItemIsMenu / Status.
    `Id` and `Status` are safe: in plasma-workspace 6.8
    (StatusNotifierModel::data()) they come from the item alone.  `Id` is
    the same value as the base `itemId` role, extractItemId(), which tells
    Chromium and Electron apps apart by process name.
*/
pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.systemtray as SystemTrayPrivate

Item {
    id: bridge
    visible: false

    property var sniItems: []
    property var bySource: ({})
    readonly property alias keys: keyModel
    readonly property int count: sniItems.length

    // DataEngineSource -> row.  A JS object (not a QML list property) so
    // writing one key does not rebuild everything by itself; rebuild() is
    // batched through Qt.callLater instead.
    property var rows: ({})
    // DataEngineSource -> the delegate that wrote rows[source].  Kept apart from the rows,
    // which views see.  An app that unregisters and comes back under the same source gets a
    // new delegate before the old one is destroyed (destruction can be deferred), so remove()
    // only drops an entry its caller still owns.
    property var owners: ({})
    property bool rebuildQueued: false
    // Set while the bridge itself is being destroyed (its Loader turned inactive). The row
    // delegates' onDestruction still call remove(), and a rebuild queued then would run after
    // keyModel is gone: keyModel.get() on it crashes in QQmlListModel::get.
    property bool dying: false
    Component.onDestruction: dying = true

    ListModel {
        id: keyModel
    }

    function queueRebuild() {
        if (rebuildQueued)
            return
        rebuildQueued = true
        Qt.callLater(rebuild)
    }

    function rebuild() {
        rebuildQueued = false
        if (dying)
            return
        const list = []
        const map = {}
        for (const key in rows) {
            list.push(rows[key])
            map[key] = rows[key]
        }
        list.sort((a, b) => a.index - b.index)

        // Gone rows leave first, while their delegates can still read the
        // old entry; then the new entries, then new rows and moves
        for (let i = keyModel.count - 1; i >= 0; --i) {
            if (map[keyModel.get(i).source] === undefined)
                keyModel.remove(i)
        }
        bySource = map
        sniItems = list
        for (let i = 0; i < list.length; ++i) {
            let at = -1
            for (let j = i; j < keyModel.count; ++j) {
                if (keyModel.get(j).source === list[i].source) {
                    at = j
                    break
                }
            }
            if (at === -1)
                keyModel.insert(i, {source: list[i].source})
            else if (at !== i)
                keyModel.move(at, i, 1)
        }
    }

    function upsert(row) {
        const source = row.source
        if (source.length === 0)
            return
        const sep = source.indexOf("/")
        if (sep <= 0)
            return
        rows[source] = {
            index: row.index,
            source: source,
            service: source.slice(0, sep),
            path: source.slice(sep),
            id: row.itemId,
            title: row.itemTitle || source,
            description: row.itemDescription,
            icon: row.iconSource,
            isMenu: row.itemIsMenu,
            passive: row.itemStatus === PlasmaCore.Types.PassiveStatus,
            attention: row.itemStatus === PlasmaCore.Types.NeedsAttentionStatus
        }
        owners[source] = row
        queueRebuild()
    }

    function remove(source, owner) {
        if (dying || rows[source] === undefined || owners[source] !== owner)
            return
        delete rows[source]
        delete owners[source]
        queueRebuild()
    }

    // Tooltips may carry rich text: drop the tags, then decode the basic entities.
    // &amp; goes last, so "&amp;lt;" stays the text "&lt;" instead of becoming "<".
    function plainText(text) {
        return text.replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&#39;/g, "'")
            .replace(/&apos;/g, "'")
            .replace(/&nbsp;/g, "\u00a0")
            .replace(/&amp;/g, "&")
            .trim()
    }

    SystemTrayPrivate.StatusNotifierModel {
        id: sniModel
        // Rows appear/disappear through these; the delegates below react to
        // per-row role changes on their own.
        onRowsInserted: bridge.queueRebuild()
        onRowsRemoved: bridge.queueRebuild()
        onModelReset: bridge.queueRebuild()
        onLayoutChanged: bridge.queueRebuild()
    }

    Repeater {
        model: sniModel

        delegate: Item {
            id: row

            required property int index
            required property var model

            width: 0
            height: 0

            readonly property string source: model.DataEngineSource || ""
            readonly property string itemId: model.Id || ""
            // Like the stock tray: apps such as Discord only set the tooltip title
            readonly property string itemTitle: model.Title || model.ToolTipTitle || ""
            // Plain text for the tile and the panel tooltip. Tooltips may carry
            // rich text (KStatusNotifierItem allows it); see plainText().
            readonly property string itemDescription: {
                const sub = bridge.plainText(model.ToolTipSubTitle || "")
                if (sub !== "")
                    return sub
                const tip = model.ToolTipTitle || ""
                return tip !== itemTitle ? bridge.plainText(tip) : ""
            }
            readonly property int itemStatus: model.Status ?? PlasmaCore.Types.UnknownStatus
            // As the stock tray (StatusNotifierItem.qml): the attention icon
            // only while the app asks for attention.  Icon is a QIcon (pixmaps,
            // or the IconName drawn with the app's IconThemePath); Kirigami.Icon
            // takes either.
            readonly property var iconSource: {
                if (itemStatus === PlasmaCore.Types.NeedsAttentionStatus) {
                    if (model.AttentionIcon)
                        return model.AttentionIcon
                    if (model.AttentionIconName)
                        return model.AttentionIconName
                }
                return model.Icon || model.IconName || ""
            }
            readonly property bool itemIsMenu: model.ItemIsMenu === true

            // Captured in sync() so onDestruction never has to touch the
            // model again (the row may already be gone by then).
            property string rowKey: ""

            function sync() {
                // A source change on a live delegate: its old entry would never be removed
                if (rowKey !== "" && rowKey !== source)
                    bridge.remove(rowKey, row)
                rowKey = source
                bridge.upsert(row)
            }

            Component.onCompleted: sync()
            Component.onDestruction: bridge.remove(rowKey, row)
            onIndexChanged: sync()
            onSourceChanged: sync()
            onItemIdChanged: sync()
            onItemTitleChanged: sync()
            onItemDescriptionChanged: sync()
            onItemStatusChanged: sync()
            onIconSourceChanged: sync()
            onItemIsMenuChanged: sync()
        }
    }
}
