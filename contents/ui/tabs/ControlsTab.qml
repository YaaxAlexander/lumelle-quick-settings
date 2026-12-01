import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.kirigami as Kirigami
import ".."

// Sliders, tiles and the now-playing card. Every tile and row is its own Loader, so a
// missing Plasma component only hides that part.
Item {
    id: controls

    // Tile id (as stored in the "tiles" setting) → file in tiles/
    readonly property var tileFiles: ({
        "wifi": "WifiTile.qml",
        "bluetooth": "BluetoothTile.qml",
        "nightlight": "NightLightTile.qml",
        "dnd": "DndTile.qml",
        "airplane": "AirplaneTile.qml",
        "powerprofile": "PowerProfileTile.qml",
        "microphone": "MicrophoneTile.qml",
        "kdeconnect": "KdeConnectTile.qml",
        "keepawake": "KeepAwakeTile.qml",
        "darkmode": "DarkModeTile.qml",
        "clipboard": "ClipboardTile.qml",
        "colorpicker": "ColorPickerTile.qml",
        "screenshot": "ScreenshotTile.qml",
        "hotspot": "HotspotTile.qml",
        "vpn": "VpnTile.qml",
        "custom1": "Custom1Tile.qml",
        "custom2": "Custom2Tile.qml"
    })

    // The tab area can be taller than this (when a page needs more room); the content stays
    // at the top
    implicitHeight: content.implicitHeight

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Math.round(Kirigami.Units.largeSpacing * 2.5)

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing
            visible: Plasmoid.configuration.showSliders && (volumeRow.shown || microphoneRow.shown || brightnessRows.shown || displayRow.shown || keyboardBrightnessRow.shown)

            Loader {
                id: volumeRow
                readonly property bool shown: status === Loader.Ready && item !== null && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showSliders
                source: "../rows/VolumeRow.qml"
            }
            Loader {
                id: microphoneRow
                readonly property bool shown: status === Loader.Ready && item !== null && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showSliders
                source: "../rows/MicrophoneRow.qml"
            }
            Loader {
                id: brightnessRows
                readonly property bool shown: status === Loader.Ready && item !== null && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showSliders
                source: "../rows/BrightnessRows.qml"
            }
            // Without adjustable brightness: just the way to the Display page
            Loader {
                id: displayRow
                // item goes null before status leaves Ready when brightness turns up and this
                // row is unloaded
                readonly property bool shown: status === Loader.Ready && item !== null && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showSliders && !brightnessRows.shown
                source: "../rows/DisplayRow.qml"
            }
            Loader {
                id: keyboardBrightnessRow
                readonly property bool shown: status === Loader.Ready && item !== null && item.available
                Layout.fillWidth: true
                visible: shown
                active: Plasmoid.configuration.showSliders && Plasmoid.configuration.showKeyboardBrightness
                source: "../rows/KeyboardBrightnessRow.qml"
            }
        }

        GridLayout {
            id: grid
            Layout.fillWidth: true
            // Two columns, more when the popup is dragged wider, as in Quick Settings. A pill
            // needs about 11 grid units for its icon, title, status and › without eliding; at the
            // default width the tab is 23.5 grid units wide, so that gives two columns.
            // The width doesn't depend on the height, so the extra rows can't loop back.
            columns: Math.max(2, Math.floor(controls.width / (Kirigami.Units.gridUnit * 11)))
            rowSpacing: Math.round(Kirigami.Units.largeSpacing * 1.25)
            columnSpacing: rowSpacing

            Repeater {
                model: Plasmoid.configuration.tiles

                delegate: Loader {
                    required property string modelData
                    readonly property bool shown: status === Loader.Ready && item !== null && item.available

                    visible: shown
                    source: controls.tileFiles[modelData] ? "../tiles/" + controls.tileFiles[modelData] : ""
                    Layout.fillWidth: true
                    // Equal preferred widths + fillWidth = equal columns
                    Layout.preferredWidth: Kirigami.Units.gridUnit
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                }
            }

            // Every tray app, passive and panel-hidden ones too, after the tiles in the same
            // columns. The list comes from main.qml: nothing to load per pill.
            Repeater {
                model: root.tray.keys

                delegate: SniTile {
                    required property string source
                    sni: root.tray.bySource[source] ?? null
                    visible: sni !== null
                    Layout.fillWidth: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit
                    Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                }
            }
        }

        // The way to the Tray page, with the number of apps
        Loader {
            readonly property bool shown: status === Loader.Ready && item !== null && item.available
            Layout.fillWidth: true
            visible: shown
            active: root.tray.available
            source: "../rows/TrayRow.qml"
        }

        Loader {
            readonly property bool shown: status === Loader.Ready && item !== null && item.available
            Layout.fillWidth: true
            visible: shown
            active: Plasmoid.configuration.showMedia
            source: "../rows/MediaCard.qml"
        }

        // Pop up like the media card while there is something to show
        Loader {
            readonly property bool shown: status === Loader.Ready && item !== null && item.available
            Layout.fillWidth: true
            visible: shown
            active: Plasmoid.configuration.showDevices
            source: "../rows/DevicesCard.qml"
        }

        Loader {
            readonly property bool shown: status === Loader.Ready && item !== null && item.available
            Layout.fillWidth: true
            visible: shown
            active: Plasmoid.configuration.showPrintQueue
            source: "../rows/PrintQueueCard.qml"
        }
    }
}
