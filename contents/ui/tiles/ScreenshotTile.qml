import QtQuick
import ".."

// Spectacle's capture modes, through ScreenshotControl. Click for a region; › for the rest.
Tile {
    id: tile

    iconName: "camera-photo-symbolic"
    label: i18n("Screenshot")
    status: i18n("Select a region")
    hasDetails: true
    detailsTooltip: i18n("More capture modes")

    onActivated: screenshot.capture("RectangularRegionScreenShot")
    onDetailsRequested: screenshot.menu.open(tile.width / 2, tile.height / 2)

    ScreenshotControl {
        id: screenshot
        visualParent: tile
    }
}
