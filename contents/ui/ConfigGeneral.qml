import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.iconthemes as KIconThemes

KCM.SimpleKCM {
    id: page

    // Not in main.xml: Plasma (seen on 6.8) passes these to every applet config page too,
    // often as undefined or null. A bool or int can't take that, and then the whole page
    // fails to load, so they're var. The settings from main.xml always come with a value of
    // their type (their *Default too), so those keep their types.
    property var cfg_expanding
    property var cfg_length
    property string cfg_icon
    property var cfg_panelIndicators: []
    property alias cfg_showBatteryPercent: batteryPercentCheck.checked
    property alias cfg_alwaysShowNotificationIndicator: alwaysBellCheck.checked
    property alias cfg_showPanelTrayIcons: trayIconsCheck.checked
    // Ids of the tray apps kept out of the panel
    property var cfg_hiddenPanelSni: []
    property var cfg_tiles: []
    property alias cfg_showSliders: slidersCheck.checked
    property alias cfg_showKeyboardBrightness: keyboardBrightnessCheck.checked
    property alias cfg_showMedia: mediaCheck.checked
    property alias cfg_showDevices: devicesCheck.checked
    property alias cfg_showPrintQueue: printQueueCheck.checked
    // Kept by the popup, not edited here
    property var cfg_colorHistory
    property string cfg_lightColorScheme
    property string cfg_darkColorScheme
    property string cfg_lightPlasmaStyle
    property string cfg_darkPlasmaStyle
    property string cfg_lightIconTheme
    property string cfg_darkIconTheme
    property alias cfg_showNotificationsTab: notificationsTabCheck.checked
    // 1 = Default, 2 = Large; 0 was Small and now counts as Default
    property int cfg_headerIconSize
    // 0 = Default, 1 = Compact header (the key keeps Laetum's name)
    property int cfg_headerHeight
    property alias cfg_showKeyboardLayoutPill: keyboardPillCheck.checked
    property alias cfg_keyboardLayoutDisplayStyle: keyboardStyleCombo.currentIndex
    property alias cfg_animateClick: clickCheck.checked

    // Defaults Plasma passes in alongside the values
    property string cfg_iconDefault
    property var cfg_panelIndicatorsDefault
    property bool cfg_showBatteryPercentDefault
    property bool cfg_alwaysShowNotificationIndicatorDefault
    property bool cfg_showPanelTrayIconsDefault
    property var cfg_hiddenPanelSniDefault
    property var cfg_tilesDefault
    property bool cfg_showSlidersDefault
    property bool cfg_showKeyboardBrightnessDefault
    property bool cfg_showMediaDefault
    property bool cfg_showDevicesDefault
    property bool cfg_showPrintQueueDefault
    property var cfg_colorHistoryDefault
    property string cfg_lightColorSchemeDefault
    property string cfg_darkColorSchemeDefault
    property string cfg_lightPlasmaStyleDefault
    property string cfg_darkPlasmaStyleDefault
    property string cfg_lightIconThemeDefault
    property string cfg_darkIconThemeDefault
    property bool cfg_showNotificationsTabDefault
    property int cfg_headerIconSizeDefault
    property int cfg_headerHeightDefault
    property bool cfg_showKeyboardLayoutPillDefault
    property int cfg_keyboardLayoutDisplayStyleDefault
    property bool cfg_animateClickDefault

    // Custom tiles: edited on the Custom Tiles page (only the page on screen is saved)
    property var cfg_custom1Name
    property var cfg_custom1NameDefault
    property var cfg_custom1Icon
    property var cfg_custom1IconDefault
    property var cfg_custom1OnCommand
    property var cfg_custom1OnCommandDefault
    property var cfg_custom1OffCommand
    property var cfg_custom1OffCommandDefault
    property var cfg_custom1StatusCommand
    property var cfg_custom1StatusCommandDefault
    property var cfg_custom1On
    property var cfg_custom1OnDefault
    property var cfg_custom2Name
    property var cfg_custom2NameDefault
    property var cfg_custom2Icon
    property var cfg_custom2IconDefault
    property var cfg_custom2OnCommand
    property var cfg_custom2OnCommandDefault
    property var cfg_custom2OffCommand
    property var cfg_custom2OffCommandDefault
    property var cfg_custom2StatusCommand
    property var cfg_custom2StatusCommandDefault
    property var cfg_custom2On
    property var cfg_custom2OnDefault

    readonly property var allTiles: [
        { id: "wifi", name: i18n("Wi-Fi"), icon: "network-wireless-symbolic" },
        { id: "bluetooth", name: i18n("Bluetooth"), icon: "network-bluetooth" },
        { id: "nightlight", name: i18n("Night Light"), icon: "redshift-status-on" },
        { id: "dnd", name: i18n("Do Not Disturb"), icon: "notifications-disabled-symbolic" },
        { id: "airplane", name: i18n("Airplane Mode"), icon: "network-flightmode-on" },
        { id: "powerprofile", name: i18n("Power Mode"), icon: "speedometer" },
        { id: "microphone", name: i18n("Microphone"), icon: "microphone-sensitivity-high" },
        { id: "kdeconnect", name: i18n("KDE Connect"), icon: "kdeconnect-tray-symbolic" },
        { id: "keepawake", name: i18n("Keep awake"), icon: "system-suspend-inhibited" },
        { id: "darkmode", name: i18n("Dark Mode"), icon: "weather-clear-night-symbolic" },
        { id: "clipboard", name: i18n("Clipboard"), icon: "klipper-symbolic" },
        { id: "colorpicker", name: i18n("Color Picker"), icon: "color-picker-symbolic" },
        { id: "screenshot", name: i18n("Screenshot"), icon: "camera-photo-symbolic" },
        { id: "hotspot", name: i18n("Hotspot"), icon: "network-wireless-hotspot-symbolic" },
        { id: "vpn", name: i18n("VPN"), icon: "network-vpn-symbolic" },
        // Named and set up on the Custom Tiles page
        { id: "custom1", name: page.cfg_custom1Name || i18n("Custom tile 1"), icon: page.cfg_custom1Icon || "system-run-symbolic" },
        { id: "custom2", name: page.cfg_custom2Name || i18n("Custom tile 2"), icon: page.cfg_custom2Icon || "system-run-symbolic" }
    ]
    // The tray apps running now, then the hidden Ids of apps that aren't, so those can still be
    // unticked: [{ id, source, name, running, passive }]. One row per Id: hiding goes by Id, so
    // two items of one app go together.
    readonly property var hiddenTrayIds: Array.from(cfg_hiddenPanelSni || [])
    // The rows for apps that aren't running come from the list as it was saved, not as it's
    // being edited: unticking one keeps its row (it can be ticked again), and a tick doesn't
    // rebuild the list under the checkbox being clicked.
    property var savedHiddenTrayIds: []
    Component.onCompleted: {
        savedHiddenTrayIds = hiddenTrayIds;
        syncShownTrayEntries();
    }
    // The loaded TrayModelBackend, or null without the private module (as TrayControl.backend)
    readonly property var trayBackend: trayLoader.status === Loader.Ready ? trayLoader.item : null
    readonly property var trayEntries: {
        const items = trayBackend ? trayBackend.sniItems : [];
        const seen = [];
        const entries = [];
        for (const sni of items) {
            // Without an Id an app can't be told apart, so it can't be hidden either
            if (!sni.id || seen.includes(sni.id)) {
                continue;
            }
            seen.push(sni.id);
            entries.push({
                id: sni.id,
                // The backend falls back to the D-Bus address for an app without a title
                name: sni.title !== sni.source ? sni.title : sni.id,
                source: sni.source,
                running: true,
                passive: sni.passive
            });
        }
        // By name: the model's order is just the order the apps registered in this process
        entries.sort((a, b) => a.name.localeCompare(b.name));
        for (const id of savedHiddenTrayIds) {
            if (!seen.includes(id)) {
                seen.push(id);
                entries.push({ id: id, source: "", name: id, running: false, passive: false });
            }
        }
        return entries;
    }
    // What the rows repeat over. The backend hands out a new item list whenever any app changes
    // its icon, tooltip or status, and a Repeater over a new array recreates every row (losing a
    // click in progress and keyboard focus). So this only changes when the rows themselves do;
    // each row reads its icon live from the backend.
    property var shownTrayEntries: []
    property string shownTrayKey: ""
    function syncShownTrayEntries() {
        const key = JSON.stringify(trayEntries);
        if (key !== shownTrayKey) {
            shownTrayKey = key;
            shownTrayEntries = trayEntries;
        }
    }
    onTrayEntriesChanged: syncShownTrayEntries()

    function setTrayHidden(id, hidden) {
        const ids = hiddenTrayIds.filter(x => x !== id);
        if (hidden) {
            ids.push(id);
        }
        cfg_hiddenPanelSni = ids;
    }

    readonly property var allIndicators: [
        { id: "notifications", name: i18n("Notifications"), icon: "notification-active-symbolic" },
        { id: "network", name: i18n("Network"), icon: "network-wireless-symbolic" },
        { id: "volume", name: i18n("Volume"), icon: "audio-volume-high-symbolic" },
        { id: "battery", name: i18n("Battery"), icon: "battery-080-symbolic" }
    ]

    // A list to tick and reorder, used for the panel indicators and the tiles: the shown ids
    // first, in their order, then the hidden ones. Hands back the new list of shown ids.
    component OrderedList: ColumnLayout {
        id: list

        // [{ id, name, icon }]
        required property var entries
        required property var shownIds
        signal edited(var ids)

        readonly property var enabledIds: Array.from(shownIds).filter(id => entries.some(e => e.id === id))
        readonly property var order: enabledIds.concat(entries.map(e => e.id).filter(id => !enabledIds.includes(id)))

        function info(id) {
            return entries.find(e => e.id === id);
        }

        function setShown(id, shown) {
            const set = enabledIds.filter(x => x !== id);
            if (shown) {
                set.push(id);
            }
            edited(set);
        }

        function move(id, delta) {
            const ids = enabledIds.slice();
            const i = ids.indexOf(id);
            const j = i + delta;
            if (i < 0 || j < 0 || j >= ids.length) {
                return;
            }
            ids[i] = ids[j];
            ids[j] = id;
            edited(ids);
        }

        spacing: 0

        Repeater {
            model: list.order

            delegate: RowLayout {
                id: row

                required property string modelData
                readonly property var info: list.info(modelData)
                readonly property bool shown: list.enabledIds.includes(modelData)
                readonly property int position: list.enabledIds.indexOf(modelData)

                spacing: Kirigami.Units.smallSpacing

                QQC2.CheckBox {
                    checked: row.shown
                    onToggled: list.setShown(row.modelData, checked)
                    Accessible.name: row.info.name
                }
                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    source: row.info.icon
                    opacity: row.shown ? 1 : 0.5
                }
                QQC2.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 8
                    text: row.info.name
                    opacity: row.shown ? 1 : 0.6
                }
                QQC2.ToolButton {
                    icon.name: "arrow-up"
                    display: QQC2.AbstractButton.IconOnly
                    text: i18n("Move up")
                    enabled: row.shown && row.position > 0
                    onClicked: list.move(row.modelData, -1)
                    QQC2.ToolTip.text: text
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
                QQC2.ToolButton {
                    icon.name: "arrow-down"
                    display: QQC2.AbstractButton.IconOnly
                    text: i18n("Move down")
                    enabled: row.shown && row.position < list.enabledIds.length - 1
                    onClicked: list.move(row.modelData, 1)
                    QQC2.ToolTip.text: text
                    QQC2.ToolTip.visible: hovered
                    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                }
            }
        }
    }

    Kirigami.FormLayout {
        QQC2.Button {
            Kirigami.FormData.label: i18n("Panel icon:")
            icon.name: cfg_icon
            icon.width: Kirigami.Units.iconSizes.large
            icon.height: Kirigami.Units.iconSizes.large
            onClicked: iconDialog.open()

            QQC2.ToolTip.text: i18n("Shown when all panel indicators are hidden or unavailable")
            QQC2.ToolTip.visible: hovered
            QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay

            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: cfg_icon = iconName || "preferences-system-symbolic"
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Panel indicators:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0

            OrderedList {
                entries: page.allIndicators
                shownIds: page.cfg_panelIndicators
                onEdited: ids => page.cfg_panelIndicators = ids
            }

            QQC2.Label {
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.maximumWidth: Kirigami.Units.gridUnit * 18
                text: i18n("Unless it's set to always show, the bell only shows while there are unread notifications or Do Not Disturb is on. Scrolling anywhere on the panel button changes the volume, even with its icon hidden.")
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                wrapMode: Text.WordWrap
            }
        }
        QQC2.CheckBox {
            id: batteryPercentCheck
            text: i18n("Battery percentage next to its icon")
            enabled: Array.from(page.cfg_panelIndicators).includes("battery")
        }
        QQC2.CheckBox {
            id: alwaysBellCheck
            text: i18n("Always show the notification bell")
            enabled: Array.from(page.cfg_panelIndicators).includes("notifications")
        }
        QQC2.CheckBox {
            id: trayIconsCheck
            text: i18n("Tray apps, left of the indicators (they're always in the popup)")
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Hidden from the panel:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            enabled: trayIconsCheck.checked
            spacing: 0

            // The running tray apps. The settings window has a QML engine of its own
            // (PlasmaQuick::ConfigView creates one), so the applet's root.tray can't be reached
            // from here, and Plasmoid on this side is the bare Plasma::Applet, which exposes no
            // QML items. This is a second StatusNotifierModel, but not a second tray: every
            // model in a process reads the same StatusNotifierItemHost (one per process), so
            // it adds no D-Bus host or call, and it only lives while this page is open.
            // Hidden: a layout skips it.
            Loader {
                id: trayLoader
                visible: false
                source: "backends/TrayModelBackend.qml"
            }

            Repeater {
                model: page.shownTrayEntries

                delegate: RowLayout {
                    id: trayRow

                    required property var modelData
                    readonly property bool hidden: page.hiddenTrayIds.includes(modelData.id)
                    readonly property var sni: page.trayBackend && modelData.source !== "" ? (page.trayBackend.bySource[modelData.source] ?? null) : null

                    spacing: Kirigami.Units.smallSpacing

                    QQC2.CheckBox {
                        checked: trayRow.hidden
                        onToggled: page.setTrayHidden(trayRow.modelData.id, checked)
                        Accessible.name: trayRow.modelData.name
                    }
                    Kirigami.Icon {
                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        source: (trayRow.sni && trayRow.sni.icon) || "application-x-executable-symbolic"
                        opacity: trayRow.modelData.running ? 1 : 0.5
                    }
                    QQC2.Label {
                        text: trayRow.modelData.name
                        textFormat: Text.PlainText
                        opacity: trayRow.modelData.running ? 1 : 0.6
                    }
                    QQC2.Label {
                        visible: text !== ""
                        text: !trayRow.modelData.running ? i18n("not running")
                            : trayRow.modelData.passive ? i18n("idle, only in the popup now")
                            : ""
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                    }
                }
            }

            QQC2.Label {
                Layout.maximumWidth: Kirigami.Units.gridUnit * 18
                visible: page.shownTrayEntries.length === 0
                text: trayLoader.status === Loader.Error
                    ? i18n("The running tray apps can't be listed here.")
                    : i18n("No tray apps are running.")
                opacity: 0.7
                wrapMode: Text.WordWrap
            }
            QQC2.Label {
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.maximumWidth: Kirigami.Units.gridUnit * 18
                text: i18n("Ticked apps stay in the popup. Apps show up here while they're running, and hidden ones also when they aren't, so they can be unticked.")
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                wrapMode: Text.WordWrap
            }
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Tiles:")
            Kirigami.FormData.labelAlignment: Qt.AlignTop
            spacing: 0

            OrderedList {
                entries: page.allTiles
                shownIds: page.cfg_tiles
                onEdited: ids => page.cfg_tiles = ids
            }

            QQC2.Label {
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.maximumWidth: Kirigami.Units.gridUnit * 18
                text: i18n("Tiles for hardware this computer doesn't have (for example Wi-Fi on a desktop) hide themselves. The custom tiles' commands are set on the Custom Tiles page.")
                font: Kirigami.Theme.smallFont
                opacity: 0.7
                wrapMode: Text.WordWrap
            }
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: slidersCheck
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Volume, microphone and brightness sliders")
        }
        QQC2.CheckBox {
            id: keyboardBrightnessCheck
            text: i18n("Keyboard brightness")
            enabled: slidersCheck.checked
        }
        QQC2.CheckBox {
            id: mediaCheck
            text: i18n("Media player")
        }
        QQC2.CheckBox {
            id: devicesCheck
            text: i18n("Removable devices, while plugged in")
        }
        QQC2.CheckBox {
            id: printQueueCheck
            text: i18n("Print queue, while printing")
        }

        QQC2.CheckBox {
            id: notificationsTabCheck
            Kirigami.FormData.label: i18n("Tabs:")
            text: i18n("Notifications")
        }

        QQC2.CheckBox {
            id: compactHeaderCheck
            Kirigami.FormData.label: i18n("Header:")
            text: i18n("Compact header")
            checked: page.cfg_headerHeight === 1
            onToggled: page.cfg_headerHeight = checked ? 1 : 0
        }
        QQC2.ComboBox {
            id: iconSizeCombo
            Kirigami.FormData.label: i18n("Header buttons:")
            model: [i18nc("Header button size", "Default"), i18nc("Header button size", "Large")]
            currentIndex: page.cfg_headerIconSize >= 2 ? 1 : 0
            onActivated: index => page.cfg_headerIconSize = index + 1
        }

        QQC2.CheckBox {
            id: keyboardPillCheck
            Kirigami.FormData.label: i18n("Keyboard layout:")
            text: i18n("Show in the header")
        }
        // The stock Keyboard Layout applet's display styles, in its order
        QQC2.ComboBox {
            id: keyboardStyleCombo
            Kirigami.FormData.label: i18n("Display style:")
            enabled: keyboardPillCheck.checked
            model: [i18n("Layout name"), i18n("Flag"), i18n("Flag with layout name")]
        }

        QQC2.CheckBox {
            id: clickCheck
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Squeeze tiles when clicked")
        }
    }
}
