/*
    SPDX-License-Identifier: GPL-2.0-or-later

    Transplanted from Quick Settings (org.community.quicksettings 0.13.1,
    Quick Settings contributors).

    A tray app as a pill in the Controls grid, on Lumelle's common Tile:
      - main part: Activate (or the app's menu for menu-only items, or when
        Activate fails), the same as a left click on its panel icon;
      - ≡ segment: the app's own menu.
    The icon keeps its own colours.  `sni` is one item of root.tray (see
    backends/TrayModelBackend.qml); it can turn null for a moment while the
    app goes away.
*/
import QtQuick
import org.kde.plasma.extras as PlasmaExtras

Tile {
    id: tile

    property var sni: null

    // Titles can be multiline ("IBus Panel\n…"): the pill has room for the first line
    iconSource: sni ? (sni.icon || "application-x-executable") : ""
    iconMask: false
    label: sni ? sni.title.split("\n")[0] : ""
    fullLabel: sni ? sni.title : ""
    status: sni ? sni.description : ""
    hasDetails: true
    detailsIconName: "application-menu-symbolic"
    detailsTooltip: i18n("Menu")

    onActivated: root.tray.activate(sni, tile, PlasmaExtras.Menu.LeftPosedTopAlignedPopup, true)
    onDetailsRequested: root.tray.openMenu(sni, tile.detailsButton, PlasmaExtras.Menu.LeftPosedTopAlignedPopup, true)
}
