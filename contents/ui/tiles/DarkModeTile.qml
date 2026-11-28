import QtQuick
import ".."

// Light or dark, through DarkModeControl
Tile {
    id: tile

    checked: darkMode.shownDark
    iconName: checked ? "weather-clear-night-symbolic" : "contrast-symbolic"
    label: i18n("Dark Mode")
    status: checked ? i18n("On") : i18n("Off")

    onActivated: darkMode.toggle()

    DarkModeControl {
        id: darkMode
        visible: false
    }
}
