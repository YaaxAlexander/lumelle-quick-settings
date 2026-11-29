import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root

    Plasmoid.icon: Plasmoid.configuration.icon
    preferredRepresentation: compactRepresentation
    hideOnWindowDeactivate: true
    // Over a tray icon the applet's own tooltip shows that app instead. One tooltip, placed by
    // the shell: a second tooltip area per icon would compete with this one.
    property string trayHoverSource: ""
    readonly property var trayHover: trayHoverSource !== "" ? (tray.bySource[trayHoverSource] ?? null) : null
    toolTipMainText: trayHover ? trayHover.title : Plasmoid.title
    toolTipSubText: trayHover ? trayHover.description : i18n("Quick settings, volume, brightness and media")

    // Same accent handling as Laetum Launcher: the colour scheme's accent colour, even with
    // Plasma styles that ship their own highlight colour
    property color accentColor: Kirigami.Theme.highlightColor
    readonly property string accentCommand: "sh -c 'a=$(kreadconfig6 --group General --key AccentColor); "
        + "[ -n \"$a\" ] || a=$(kreadconfig6 --group Colors:Selection --key BackgroundNormal); echo \"$a\"'"

    function refreshAccent() {
        accentReader.connectSource(accentCommand);
    }

    P5Support.DataSource {
        id: accentReader
        engine: "executable"
        onNewData: (source, data) => {
            const parts = (data.stdout || "").trim().split(",").map(Number);
            if (parts.length >= 3 && parts.every(n => !isNaN(n))) {
                root.accentColor = Qt.rgba(parts[0] / 255, parts[1] / 255, parts[2] / 255, 1);
            }
            disconnectSource(source);
        }
    }

    // ---- Helpers used by the tiles and rows ----
    P5Support.DataSource {
        id: executable
        engine: "executable"
        onNewData: (source) => disconnectSource(source)
    }

    function run(command) {
        // The executable engine ignores a source that is still connected, so make each run unique
        executable.connectSource(command + " # " + Date.now());
    }

    // Launch by desktop file ID if one exists, otherwise as a command
    function runApp(id) {
        const quoted = "'" + String(id).replace(/'/g, "'\\''") + "'";
        run("sh -c 'for d in \"${XDG_DATA_HOME:-$HOME/.local/share}\" $(echo \"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}\" | tr : \" \"); do "
            + "[ -e \"$d/applications/$0.desktop\" ] && exec kstart --application \"$0\"; done; exec kstart -- \"$0\"' " + quoted);
        root.expanded = false;
    }

    function openKcm(name) {
        KCMUtils.KCMLauncher.openSystemSettings(name);
        root.expanded = false;
    }

    // Tiles ask the popup to slide in one of the pages in pages/ ("wifi", "bluetooth", "audio", ...)
    signal pageRequested(string page)

    // A Dark Mode switch (tile or Display page) has applied light or dark: every
    // DarkModeControl reads the result back, so the others don't keep the old state
    signal darkModeApplied()

    // Applying takes a moment, so the read-back waits. The delay lives here, not in the
    // DarkModeControl that switched: leaving the Display page destroys that one.
    function scheduleDarkModeRead() {
        darkModeReadDelay.restart();
    }

    Timer {
        id: darkModeReadDelay
        interval: 1500
        onTriggered: root.darkModeApplied()
    }

    // Night Light, shared by its tile and page. Loaded on its own, so a missing Plasma
    // component only hides the Night Light tile.
    readonly property var nightLight: nightLightLoader.status === Loader.Ready ? nightLightLoader.item : null
    Loader {
        id: nightLightLoader
        source: "NightLightControl.qml"
    }

    // ---- Tray ----
    // One StatusNotifierModel per Lumelle, here so it lives with the popup closed and the panel
    // icons and the popup share it. Loaded on its own: without the private module only the
    // tray goes away.
    Loader {
        id: trayModelLoader
        source: "backends/TrayModelBackend.qml"
    }

    readonly property alias tray: trayControl
    TrayControl {
        id: trayControl
        backend: trayModelLoader.status === Loader.Ready ? trayModelLoader.item : null
        popupOpen: root.expanded
    }

    // Through Klipper, so it works with the popup closed and lands in the clipboard history.
    // Without Klipper (the tray's Clipboard entry turned off) through Qt's clipboard instead.
    function copyText(text) {
        if (!klipper.registered) {
            copyHelper.text = text;
            copyHelper.selectAll();
            copyHelper.copy();
            return;
        }
        // No "signature" key: the D-Bus plugin then reads the argument types from Klipper's
        // introspection. A signature has to be a structure, "(s)": a bare "s" sends the call
        // without its arguments.
        DBus.SessionBus.asyncCall({
            "service": "org.kde.klipper",
            "path": "/klipper",
            "iface": "org.kde.klipper.klipper",
            "member": "setClipboardContents",
            "arguments": [new DBus.string(text)]
        });
    }

    // Only inside plasmashell. Anywhere else (plasmoidviewer) it would start a second Klipper
    // in that process: a second watcher of the clipboard writing to the same history database,
    // which deletes the saved history on start when history isn't kept between sessions, and
    // Klipper's global shortcuts (Meta+V…) registered again under that program's name.
    Loader {
        active: Qt.application.name === "plasmashell"
        source: "KlipperHolder.qml"
    }

    DBus.DBusServiceWatcher {
        id: klipper
        busType: DBus.BusType.Session
        watchedService: "org.kde.klipper"
    }

    TextEdit {
        id: copyHelper
        visible: false
    }

    // ---- Colour picker ----
    readonly property int colorHistoryLength: 12

    function rememberColor(hex) {
        const history = Array.from(Plasmoid.configuration.colorHistory).filter(c => c !== hex);
        history.unshift(hex);
        Plasmoid.configuration.colorHistory = history.slice(0, colorHistoryLength);
    }

    // KWin's picker (the one the Color Picker applet uses): crosshair, click, ARGB back.
    // The popup closes first so it isn't in the way.
    function pickColor() {
        root.expanded = false;
        pickDelay.start();
    }

    Timer {
        id: pickDelay
        interval: Kirigami.Units.longDuration * 2
        onTriggered: DBus.SessionBus.asyncCall({
            "service": "org.kde.KWin",
            "path": "/ColorPicker",
            "iface": "org.kde.kwin.ColorPicker",
            "member": "pick"
        }, (reply) => {
            let argb = reply.value;
            if (Array.isArray(argb)) {
                argb = argb[0];
            }
            argb = Number(argb);
            if (isNaN(argb)) {
                return;
            }
            const hex = "#" + (argb & 0xffffff).toString(16).padStart(6, "0").toUpperCase();
            root.rememberColor(hex);
            root.copyText(hex);
        }, () => {
            // Escape cancels the pick with an error reply
        })
    }

    onExpandedChanged: {
        if (root.expanded) {
            refreshAccent();
        } else {
            // Timers only run while the popup is open; reopening reads Dark Mode back anyway
            darkModeReadDelay.stop();
        }
    }

    compactRepresentation: CompactRepresentation {}
    fullRepresentation: Panel {}

    Component.onCompleted: refreshAccent()
}
