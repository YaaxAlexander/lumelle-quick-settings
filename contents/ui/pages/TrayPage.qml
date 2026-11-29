/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Transplanted from Quick Settings (org.community.quicksettings 0.13.1,
    Quick Settings contributors).

    Tray page: every StatusNotifierItem, passive ones and the ones hidden
    from the panel included, from the shared list in main.qml (root.tray).
    Click a row for the app's main action (its menu for menu-only items),
    ≡ for its own menu.  Quick Settings' Background
    Apps section is left out.
*/
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import ".."

ColumnLayout {
    id: page

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: i18n("Tray")
    readonly property string subtitle: root.tray.items.length > 0
        ? i18ncp("Number of tray apps", "%1 app", "%1 apps", root.tray.items.length)
        : i18n("Empty")
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: true
    function toggleSwitch() {
    }

    spacing: Kirigami.Units.largeSpacing

    PC3.ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true

        contentWidth: availableWidth

        ColumnLayout {
            width: scroll.availableWidth
            spacing: 2

            Repeater {
                model: root.tray.keys

                delegate: ListRow {
                    id: sniRow

                    required property string source
                    readonly property var sni: root.tray.bySource[source] ?? null

                    Layout.fillWidth: true
                    visible: sni !== null
                    iconSource: sni ? (sni.icon || "application-x-executable") : ""
                    title: sni ? sni.title.split("\n")[0] : ""
                    subtitle: {
                        if (!sni) {
                            return "";
                        }
                        const notes = [];
                        if (sni.passive) {
                            notes.push(i18n("Passive"));
                        }
                        if (!sni.passive && !root.tray.inPanel(sni)) {
                            notes.push(i18n("Hidden from the panel"));
                        }
                        return [sni.description].concat(notes).filter(t => t !== "").join(" · ");
                    }

                    onClicked: root.tray.activate(sni, sniRow, PlasmaExtras.Menu.LeftPosedTopAlignedPopup, true)

                    PC3.ToolButton {
                        id: menuButton
                        icon.name: "application-menu-symbolic"
                        display: PC3.AbstractButton.IconOnly
                        text: i18n("Menu")
                        onClicked: root.tray.openMenu(sniRow.sni, menuButton, PlasmaExtras.Menu.LeftPosedTopAlignedPopup, true)

                        PC3.ToolTip.text: text
                        PC3.ToolTip.visible: hovered
                        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                }
            }

            PC3.Label {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.gridUnit * 2
                visible: root.tray.items.length === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: i18n("No app is in the tray")
                opacity: 0.7
            }
        }
    }
}
