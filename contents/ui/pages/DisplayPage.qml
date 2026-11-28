import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import ".."

// Display: Dark Mode and Night Light, opened from the brightness slider's › (or the Display
// row when no screen has adjustable brightness). Dark Mode goes through DarkModeControl, and
// Night Light reuses the Night Light page itself, so neither has a second copy of its logic.
ColumnLayout {
    id: page

    readonly property var nightLight: root.nightLight
    readonly property bool hasNightLight: nightLight !== null && nightLight.available

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: i18n("Display")
    readonly property string subtitle: ""
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: true
    function toggleSwitch() {
    }

    spacing: Kirigami.Units.largeSpacing

    // Hidden so it takes no cell (and no spacing) in the layout; it keeps working
    DarkModeControl {
        id: darkMode
        visible: false
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        ListRow {
            Layout.fillWidth: true
            iconName: darkMode.shownDark ? "weather-clear-night-symbolic" : "contrast-symbolic"
            title: i18n("Dark Mode")
            subtitle: darkMode.shownDark ? i18n("On") : i18n("Off")
            onClicked: darkMode.toggle()

            PC3.Switch {
                checked: darkMode.shownDark
                Accessible.name: i18n("Dark Mode")
                onToggled: {
                    darkMode.toggle();
                    // Follow the control (the side asked for, then the real state), not the click
                    checked = Qt.binding(() => darkMode.shownDark);
                }
            }
        }

        ListRow {
            Layout.fillWidth: true
            visible: page.hasNightLight
            iconName: page.nightLight && page.nightLight.active ? "redshift-status-on" : "redshift-status-off"
            title: i18n("Night Light")
            subtitle: nightLightPage.subtitle
            onClicked: nightLightPage.toggleSwitch()

            PC3.Switch {
                checked: nightLightPage.switchChecked
                enabled: nightLightPage.switchEnabled
                Accessible.name: i18n("Night Light")
                onToggled: {
                    nightLightPage.toggleSwitch();
                    checked = Qt.binding(() => nightLightPage.switchChecked);
                }
            }
        }
    }

    // Pauses, temperature and the Night Light settings button
    NightLightPage {
        id: nightLightPage
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.topMargin: Kirigami.Units.smallSpacing
        visible: page.hasNightLight
    }

    Item {
        Layout.fillHeight: true
        visible: !page.hasNightLight
    }
}
