import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.private.sessions as Sessions
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils

// The popup:
//   header row on the popup's own background, as in Quick Settings (battery and layout pills +
//   buttons, or Back + page title on a drill-in page)
//   tabs with a sliding accent underline: Controls · Notifications
//   body: the current tab or a drill-in page
// Tabs and pages are each loaded on their own, so a broken or missing Plasma component
// only affects that tab or page, never the whole popup.
FocusScope {
    id: panel

    readonly property int pad: Kirigami.Units.gridUnit
    // Header buttons: Default or Large (the old Small, 0, shows as Default)
    readonly property int headerIconSize: Math.round(Kirigami.Units.iconSizes.smallMedium * (Plasmoid.configuration.headerIconSize >= 2 ? 1.6 : 1.3))
    // Compact header (the setting keeps Laetum's name, headerHeight): less padding
    // around the round buttons and Back, lower pills and a smaller page title. The header
    // follows its tallest content, so that is what makes it lower; its own minimum height is
    // below both.
    readonly property bool thinHeader: Plasmoid.configuration.headerHeight === 1

    // ---- Tabs ----
    readonly property var tabs: {
        const t = [{ key: "controls", label: i18n("Controls") }];
        if (notificationsLoader.status === Loader.Ready && notificationsLoader.item !== null && notificationsLoader.item.available) {
            t.push({ key: "notifications", label: i18n("Notifications") });
        }
        return t;
    }
    property string currentTab: "controls"
    // Falls back to Controls when the chosen tab is switched off or failed to load
    readonly property string effectiveTab: tabs.some(t => t.key === currentTab) ? currentTab : "controls"
    readonly property int currentTabIndex: Math.max(0, tabs.findIndex(t => t.key === effectiveTab))
    readonly property int unreadCount: notificationsLoader.status === Loader.Ready && notificationsLoader.item !== null
        ? notificationsLoader.item.unreadCount : 0

    function selectTab(key) {
        currentTab = key;
        panel.forceActiveFocus();
    }

    function cycleTab(delta) {
        const n = tabs.length;
        selectTab(tabs[(currentTabIndex + delta + n) % n].key);
    }

    // ---- Drill-in pages ----
    property string page: ""
    // The page in the loader: stays set while a closing page slides out
    property string loadedPage: ""
    readonly property var pageFiles: ({
        "wifi": "pages/WifiPage.qml",
        "bluetooth": "pages/BluetoothPage.qml",
        "audio": "pages/AudioPage.qml",
        "battery": "pages/BatteryPage.qml",
        "display": "pages/DisplayPage.qml",
        "clipboard": "pages/ClipboardPage.qml",
        "colors": "pages/ColorsPage.qml",
        "kdeconnect": "pages/KdeConnectPage.qml",
        "hotspot": "pages/HotspotPage.qml",
        "nightlight": "pages/NightLightPage.qml",
        "vpn": "pages/VpnPage.qml",
        "tray": "pages/TrayPage.qml"
    })
    // Where a tile's › goes if its page can't load (e.g. an older Plasma)
    readonly property var pageFallbackKcm: ({
        "wifi": "kcm_networkmanagement",
        "bluetooth": "kcm_bluetooth",
        "audio": "kcm_pulseaudio",
        "battery": "kcm_powerdevilprofilesconfig",
        "display": "kcm_kscreen",
        "clipboard": "",
        "colors": "",
        "kdeconnect": "",
        "hotspot": "kcm_networkmanagement",
        "nightlight": "kcm_nightlight",
        "vpn": "kcm_networkmanagement",
        "tray": ""
    })
    readonly property bool pageOpen: page !== "" && pageLoader.status === Loader.Ready
    readonly property var pageItem: pageOpen ? pageLoader.item : null

    function openPage(name) {
        if (!pageFiles[name]) {
            return;
        }
        page = name;
        loadedPage = name;
        if (pageLoader.status === Loader.Error) {
            page = "";
            loadedPage = "";
            if (pageFallbackKcm[name]) {
                root.openKcm(pageFallbackKcm[name]);
            }
            return;
        }
        pageLoader.forceActiveFocus();
    }

    function closePage() {
        page = "";
        panel.forceActiveFocus();
    }

    Connections {
        target: root
        function onPageRequested(name) {
            panel.openPage(name);
        }
        function onExpandedChanged() {
            if (root.expanded) {
                panel.reset();
            }
        }
    }

    // A page whose hardware went away (e.g. a USB Wi-Fi stick) closes itself
    Connections {
        target: panel.pageItem
        ignoreUnknownSignals: true
        function onAvailableChanged() {
            if (panel.pageItem && !panel.pageItem.available) {
                panel.closePage();
            }
        }
    }

    // 0 = tabs, 1 = page; slides between them. Instant when the popup opens.
    property bool animatePages: false
    property real slide: pageOpen ? 1 : 0
    Behavior on slide {
        enabled: panel.animatePages
        NumberAnimation {
            duration: Kirigami.Units.longDuration
            easing.type: Easing.OutCubic
        }
    }
    onSlideChanged: {
        if (slide === 0 && page === "") {
            loadedPage = "";
        }
    }

    function reset() {
        animatePages = false;
        page = "";
        loadedPage = "";
        Qt.callLater(() => panel.animatePages = true);
        currentTab = "controls";
        panel.forceActiveFocus();
    }

    Component.onCompleted: reset()

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            if (panel.pageOpen) {
                panel.closePage();
            } else {
                root.expanded = false;
            }
            event.accepted = true;
        } else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && (event.modifiers & Qt.ControlModifier) && !panel.pageOpen) {
            panel.cycleTab(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1);
            event.accepted = true;
        }
    }

    // Follows the Controls tab, which shrinks when tiles or rows are hidden, so the popup
    // doesn't jump when switching tabs or opening a page. Pages scroll within this height.
    // The floor keeps a page usable under a very short Controls tab: room for a page's
    // fixed rows plus a few list entries.
    readonly property real bodyHeight: Math.max(controlsLoader.implicitHeight, Kirigami.Units.gridUnit * 12)
    // Pages laid out at a fixed height, without a list that scrolls on its own: these scroll
    // as a whole when taller than the body
    readonly property var unscrolledPages: ["battery", "colors", "display", "hotspot", "nightlight"]

    // The width can be dragged from the popup's edge (minimum and maximum differ); the height
    // follows the content only. The minimum keeps two tile columns readable: about 9.5 grid
    // units per pill, room for the icon, a short title and the › segment. The maximum, 47 grid
    // units, leaves a 45-unit tab, room for four 11-unit columns, past which tiles only stretch.
    Layout.preferredWidth: chosenWidth
    Layout.minimumWidth: Kirigami.Units.gridUnit * 22
    Layout.maximumWidth: Kirigami.Units.gridUnit * 47

    // The width the user dragged to. Plasma's popup resizes itself to Layout.preferredWidth
    // whenever the preferred or implicit size changes (AppletPopup::updateSize), and dragging
    // changes the tile columns and so the height: with a fixed preferred width the popup
    // jumped back to it mid-drag. Following the real width keeps that resize where it is.
    // Assigned, not bound to width, and only from the shown popup, so a size from before it
    // is laid out never counts.
    // The parent is the popup's main item in the shell's CompactApplet.qml. On a side panel it
    // asks for our preferred width plus extraWidth, 1 px for the line between panel and popup,
    // also when a floating panel has no such line and we get that pixel too. Taking our own
    // width there would add it back on every round, until the popup reached its maximum.
    property real chosenWidth: Kirigami.Units.gridUnit * 25.5
    onWidthChanged: {
        if (width > 0 && parent && Window.window && Window.window.visible) {
            chosenWidth = Math.max(Layout.minimumWidth, Math.min(Layout.maximumWidth, parent.width - (parent.extraWidth ?? 0)));
        }
    }
    Layout.preferredHeight: column.implicitHeight
    Layout.minimumHeight: column.implicitHeight
    Layout.maximumHeight: column.implicitHeight

    // While a side edge is dragged, every configure from KWin carries the height from the
    // drag's start, even outside the limits, and AppletPopup only refits when the size hints
    // change. After a column change that left a gap under the tiles, or cut them off.
    // Minimum above maximum (content taller than the screen allows): no height satisfies
    // both, and AppletPopup and this would keep undoing each other.
    function fitHeight() {
        const w = Window.window;
        if (!w || !w.visible || w.minimumHeight > w.maximumHeight) {
            return;
        }
        const h = Math.min(w.maximumHeight, Math.max(w.minimumHeight, w.height));
        if (h !== w.height) {
            w.height = h;
        }
    }
    onHeightChanged: Qt.callLater(fitHeight)

    Sessions.SessionManagement {
        id: session
    }

    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: 0

        // ---- Header: a row on the same background as the body, aligned with its margins ----
        Item {
            id: header
            Layout.fillWidth: true
            // The same height on the home and page headers, so opening a page doesn't move things.
            // The taller of the two: the home header's round buttons and the page header's Back
            // button differ in height, and which one is taller depends on the size settings.
            readonly property real contentHeight: Math.max(pageHeader.implicitHeight, homeHeader.implicitHeight)
            // Without a band of its own there is no padding above and below; Compact keeps a lower
            // minimum, and its buttons have less room around the icon
            implicitHeight: Math.max(Kirigami.Units.gridUnit * (panel.thinHeader ? 1.5 : 2.5), contentHeight)

            // Home, as in Quick Settings: battery and keyboard layout pills on the left; screenshot,
            // System Settings and Power as round buttons on the right
            RowLayout {
                id: homeHeader
                anchors.fill: parent
                anchors.leftMargin: panel.pad
                anchors.rightMargin: panel.pad
                spacing: Kirigami.Units.smallSpacing
                visible: !panel.pageOpen

                readonly property real pillHeight: panel.thinHeader ? Kirigami.Units.gridUnit * 1.6 : Kirigami.Units.gridUnit * 2.2

                Loader {
                    id: batteryPill
                    readonly property bool shown: status === Loader.Ready && item.available
                    Layout.preferredHeight: homeHeader.pillHeight
                    visible: shown
                    source: "BatteryPill.qml"
                }

                // Its own Loader: without the keyboard layout module only this pill goes away.
                // Switched off in the settings it isn't created at all, so nothing listens to
                // the layout service for a pill that doesn't show.
                Loader {
                    id: keyboardPill
                    // item goes null as the Loader turns inactive, while status still reads Ready
                    readonly property bool shown: status === Loader.Ready && item !== null && item.hasLayouts
                    Layout.preferredHeight: homeHeader.pillHeight
                    visible: shown
                    active: Plasmoid.configuration.showKeyboardLayoutPill
                    // Created as a pill from the start, not as the panel icon and then switched
                    Component.onCompleted: setSource("KeyboardLayoutIndicator.qml", {
                        "pill": true,
                        "iconSize": Kirigami.Units.iconSizes.smallMedium
                    })
                }
                Binding {
                    target: keyboardPill.item
                    property: "displayStyle"
                    value: Plasmoid.configuration.keyboardLayoutDisplayStyle
                    when: keyboardPill.status === Loader.Ready
                }

                Item {
                    Layout.fillWidth: true
                }

                RowLayout {
                    spacing: Kirigami.Units.smallSpacing

                    // Click for a region, like the Screenshot tile; right-click or press and
                    // hold for the other modes
                    HeaderRoundButton {
                        id: screenshotButton
                        iconSize: panel.headerIconSize
                        thin: panel.thinHeader
                        iconName: "camera-photo-symbolic"
                        tooltip: i18n("Screenshot of a region (right-click for more)")
                        onClicked: screenshot.capture("RectangularRegionScreenShot")
                        onPressAndHold: screenshot.menu.openRelative()

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            onClicked: screenshot.menu.openRelative()
                        }

                        ScreenshotControl {
                            id: screenshot
                            visualParent: screenshotButton
                        }
                    }
                    HeaderRoundButton {
                        iconSize: panel.headerIconSize
                        thin: panel.thinHeader
                        iconName: "configure-symbolic"
                        tooltip: i18n("System Settings")
                        onClicked: {
                            KCMUtils.KCMLauncher.openSystemSettings("");
                            root.expanded = false;
                        }
                    }
                    HeaderRoundButton {
                        id: powerButton
                        iconSize: panel.headerIconSize
                        thin: panel.thinHeader
                        iconName: "system-shutdown-symbolic"
                        tooltip: i18n("Power")
                        onClicked: powerMenu.openRelative()
                    }
                }
            }

            // Page: Back, the page's title and status, and its on/off switch
            RowLayout {
                id: pageHeader
                anchors.fill: parent
                anchors.leftMargin: panel.pad - Kirigami.Units.smallSpacing
                anchors.rightMargin: panel.pad
                spacing: Kirigami.Units.largeSpacing
                visible: panel.pageOpen

                HeaderButton {
                    iconSize: panel.headerIconSize
                    thin: panel.thinHeader
                    iconName: Qt.application.layoutDirection === Qt.RightToLeft ? "go-next-symbolic" : "go-previous-symbolic"
                    tooltip: i18n("Back")
                    onClicked: panel.closePage()
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    PC3.Label {
                        id: pageTitle
                        Layout.fillWidth: true
                        text: panel.pageItem ? panel.pageItem.title : ""
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * (panel.thinHeader ? 1 : 1.25)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                    PC3.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: panel.pageItem ? panel.pageItem.subtitle : ""
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                    }
                }

                PC3.Switch {
                    visible: panel.pageItem ? panel.pageItem.hasSwitch : false
                    enabled: panel.pageItem ? panel.pageItem.switchEnabled : false
                    checked: panel.pageItem ? panel.pageItem.switchChecked : false
                    Accessible.name: pageTitle.text
                    onToggled: {
                        panel.pageItem.toggleSwitch();
                        // Follow the real state, not the click
                        checked = Qt.binding(() => panel.pageItem ? panel.pageItem.switchChecked : false);
                    }
                }
            }
        }

        // ---- Tabs with a sliding accent underline ----
        ListView {
            id: tabList
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.min(panel.width - panel.pad * 2, contentWidth)
            Layout.preferredHeight: Kirigami.Units.gridUnit * 2.6
            visible: !panel.pageOpen && panel.tabs.length > 1
            orientation: ListView.Horizontal
            spacing: Kirigami.Units.smallSpacing
            // Only clip when the tabs overflow
            clip: interactive
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            model: panel.tabs
            currentIndex: panel.currentTabIndex
            highlightMoveDuration: Kirigami.Units.longDuration
            highlightResizeDuration: Kirigami.Units.longDuration
            highlightFollowsCurrentItem: true

            highlight: Item {
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: Kirigami.Units.largeSpacing
                    // Under the tab's label
                    anchors.bottom: parent.bottom
                    height: 3
                    radius: 1.5
                    color: root.accentColor
                }
            }

            delegate: MouseArea {
                id: tabItem
                required property int index
                required property var modelData
                readonly property bool current: panel.currentTabIndex === index
                readonly property int badge: modelData.key === "notifications" ? panel.unreadCount : 0

                width: tabRow.implicitWidth + Kirigami.Units.gridUnit * 2
                height: ListView.view.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: panel.selectTab(modelData.key)

                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.label
                Accessible.onPressAction: panel.selectTab(modelData.key)

                RowLayout {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: Kirigami.Units.smallSpacing

                    PC3.Label {
                        text: tabItem.modelData.label
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                        font.weight: tabItem.current ? Font.DemiBold : Font.Normal
                        opacity: tabItem.current || tabItem.containsMouse ? 1 : 0.7
                        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    }

                    // Unread notifications
                    Rectangle {
                        visible: tabItem.badge > 0
                        Layout.preferredHeight: Math.round(Kirigami.Units.gridUnit * 1.05)
                        Layout.preferredWidth: Math.max(height, badgeLabel.contentWidth + Kirigami.Units.smallSpacing * 2)
                        radius: height / 2
                        color: root.accentColor

                        // Fill + centred alignment rather than centerIn: the label's line
                        // height includes leading, which pushes a centred digit off-centre
                        PC3.Label {
                            id: badgeLabel
                            anchors.fill: parent
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            padding: 0
                            text: tabItem.badge > 99 ? "99+" : tabItem.badge
                            color: Kirigami.Theme.highlightedTextColor
                            font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.9
                            font.weight: Font.Bold
                        }
                    }
                }
            }
        }

        // ---- Body ----
        // The tabs slide a little to the left and fade as a page slides in from the right
        Item {
            id: body
            Layout.fillWidth: true
            Layout.preferredHeight: panel.bodyHeight
            Layout.leftMargin: panel.pad
            Layout.rightMargin: panel.pad
            Layout.topMargin: tabList.visible ? Kirigami.Units.smallSpacing : panel.pad
            clip: panel.slide > 0 && panel.slide < 1

            readonly property real travel: width * 0.3

            StackLayout {
                id: tabStack
                width: body.width
                height: body.height
                x: -panel.slide * body.travel
                opacity: 1 - panel.slide
                visible: panel.slide < 1 || !panel.pageOpen
                currentIndex: ["controls", "notifications"].indexOf(panel.effectiveTab)

                Loader {
                    id: controlsLoader
                    source: "tabs/ControlsTab.qml"
                }
                Loader {
                    id: notificationsLoader
                    active: Plasmoid.configuration.showNotificationsTab
                    source: "tabs/NotificationsTab.qml"
                }
            }

            Flickable {
                id: pageFlick
                width: body.width
                height: body.height
                x: (1 - panel.slide) * body.travel
                opacity: panel.slide
                // Visible from the start of the slide, so the page can take keyboard focus
                visible: panel.slide > 0 || panel.pageOpen
                contentWidth: width
                contentHeight: Math.max(height, panel.unscrolledPages.includes(panel.loadedPage) && pageLoader.item
                    ? pageLoader.item.implicitHeight : 0)
                interactive: contentHeight > height
                clip: interactive
                boundsBehavior: Flickable.StopAtBounds
                PC3.ScrollBar.vertical: PC3.ScrollBar {}

                Loader {
                    id: pageLoader
                    width: pageFlick.width
                    height: pageFlick.contentHeight
                    source: panel.loadedPage !== "" ? (panel.pageFiles[panel.loadedPage] ?? "") : ""
                    onLoaded: pageFlick.contentY = 0
                }
            }
        }

        // Tell the Notifications tab when it's on screen, to mark notifications read
        Binding {
            target: notificationsLoader.item
            property: "current"
            value: root.expanded && !panel.pageOpen && panel.effectiveTab === "notifications"
            when: notificationsLoader.status === Loader.Ready
        }

        Item {
            Layout.preferredHeight: panel.pad
        }
    }

    PlasmaExtras.Menu {
        id: powerMenu
        visualParent: powerButton

        PlasmaExtras.MenuItem { text: i18n("Lock"); icon: "system-lock-screen"; visible: session.canLock; onClicked: { root.expanded = false; session.lock(); } }
        PlasmaExtras.MenuItem { text: i18n("Sleep"); icon: "system-suspend"; visible: session.canSuspend; onClicked: { root.expanded = false; session.suspend(); } }
        PlasmaExtras.MenuItem { text: i18n("Hibernate"); icon: "system-suspend-hibernate"; visible: session.canHibernate; onClicked: { root.expanded = false; session.hibernate(); } }
        PlasmaExtras.MenuItem { text: i18n("Restart"); icon: "system-reboot"; visible: session.canReboot; onClicked: { root.expanded = false; session.requestReboot(); } }
        PlasmaExtras.MenuItem { text: i18n("Shut Down"); icon: "system-shutdown"; visible: session.canShutdown; onClicked: { root.expanded = false; session.requestShutdown(); } }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem { text: i18n("Switch User"); icon: "system-switch-user"; visible: session.canSwitchUser; onClicked: { root.expanded = false; session.switchUser(); } }
        PlasmaExtras.MenuItem { text: i18n("Log Out"); icon: "system-log-out"; visible: session.canLogout; onClicked: { root.expanded = false; session.requestLogout(); } }
    }
}
