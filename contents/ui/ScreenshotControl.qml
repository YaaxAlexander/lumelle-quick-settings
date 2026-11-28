import QtQuick
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.workspace.dbus as DBus

// Spectacle, through its own global shortcuts: the same as pressing Meta+Shift+Print etc., so
// Spectacle's settings (save, copy, open the editor) apply. Shared by the Screenshot tile and
// the header's screenshot button: capture() takes a region; the menu has the other modes.
Item {
    id: control

    // Where the menu of capture modes opens
    property alias visualParent: menu.visualParent
    readonly property alias menu: menu

    property string pendingShortcut: ""

    // The popup closes first so it isn't in the picture
    function capture(shortcut) {
        pendingShortcut = shortcut;
        root.expanded = false;
        captureDelay.restart();
    }

    Timer {
        id: captureDelay
        interval: 500
        onTriggered: DBus.SessionBus.asyncCall({
            "service": "org.kde.kglobalaccel",
            "path": "/component/org_kde_spectacle_desktop",
            "iface": "org.kde.kglobalaccel.Component",
            "member": "invokeShortcut",
            "arguments": [new DBus.string(control.pendingShortcut)]
        }, () => {}, () => {})
    }

    PlasmaExtras.Menu {
        id: menu

        PlasmaExtras.MenuItem {
            text: i18n("Region")
            icon: "transform-crop-symbolic"
            onClicked: control.capture("RectangularRegionScreenShot")
        }
        PlasmaExtras.MenuItem {
            text: i18n("Full screen")
            icon: "view-fullscreen-symbolic"
            onClicked: control.capture("FullScreenScreenShot")
        }
        PlasmaExtras.MenuItem {
            text: i18n("Active window")
            icon: "window-symbolic"
            onClicked: control.capture("ActiveWindowScreenShot")
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            text: i18n("Record a region")
            icon: "media-record-symbolic"
            onClicked: control.capture("RecordRegion")
        }
        PlasmaExtras.MenuItem {
            text: i18n("Record the screen")
            icon: "media-record-symbolic"
            onClicked: control.capture("RecordScreen")
        }
        PlasmaExtras.MenuItem {
            separator: true
        }
        PlasmaExtras.MenuItem {
            text: i18n("Open Spectacle")
            icon: "camera-photo-symbolic"
            onClicked: control.capture("OpenWithoutScreenshot")
        }
    }
}
