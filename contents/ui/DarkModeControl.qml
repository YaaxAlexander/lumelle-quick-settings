import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

// Switches between light and dark. Shared by the Dark Mode tile and the Display page.
// With default light and dark global themes set in System Settings (Plasma 6.5+) it applies
// those. Otherwise it switches the three things that make up "light" or "dark": the colour
// scheme, the Plasma style (some, like Nobara or Breeze Dark, are always dark) and the icon
// theme. It remembers the ones it switched away from, so custom choices come back.
Item {
    id: control

    // What's applied right now, read from the config files
    property var current: ({})
    readonly property bool useLookAndFeel: (current.lightLookAndFeel ?? "") !== "" && (current.darkLookAndFeel ?? "") !== ""

    // From the applied window colours, not this popup's: the Plasma style can stay dark
    // under a light colour scheme
    readonly property bool isDark: {
        const parts = String(current.windowColor ?? "").split(",").map(Number);
        if (parts.length >= 3 && parts.every(n => !isNaN(n))) {
            return (0.299 * parts[0] + 0.587 * parts[1] + 0.114 * parts[2]) / 255 < 0.5;
        }
        return Kirigami.ColorUtils.brightnessForColor(Kirigami.Theme.backgroundColor) === Kirigami.ColorUtils.Dark;
    }

    // What the tile and the switch show: the side just asked for, until a read-back has that
    // side, the 6 s timeout passes or the popup closes, so they don't flip back while it
    // applies. toggle() goes by shownDark, so a second click while a side is pending reverts it.
    property var pendingDark: undefined
    readonly property bool shownDark: pendingDark ?? isDark

    readonly property string readCommand: "sh -c '"
        + "kreadconfig6 --group General --key ColorScheme; "
        + "kreadconfig6 --file plasmarc --group Theme --key name; "
        + "kreadconfig6 --group Icons --key Theme; "
        + "kreadconfig6 --group Colors:Window --key BackgroundNormal; "
        + "kreadconfig6 --group KDE --key DefaultLightLookAndFeel; "
        + "kreadconfig6 --group KDE --key DefaultDarkLookAndFeel'"

    function quoted(text) {
        return "'" + String(text).replace(/'/g, "'\\''") + "'";
    }

    function toggle() {
        // Act on the side the user sees: during a pending switch a click means "go back"
        const toLight = shownDark;
        // current was read before that pending switch, so it can't tell which style and
        // icons are applied now: when reverting, apply them instead of skipping equal ones
        const reverting = pendingDark !== undefined;
        pendingDark = !toLight;
        pendingTimeout.restart();
        if (useLookAndFeel) {
            root.run("plasma-apply-lookandfeel -a " + quoted(toLight ? current.lightLookAndFeel : current.darkLookAndFeel));
        } else {
            const config = Plasmoid.configuration;
            const leaving = toLight ? "dark" : "light";
            const going = toLight ? "light" : "dark";
            const remember = (key, value) => {
                // Don't remember a value the other side uses: after a half-done switch the
                // style or icons can still be the other side's
                if (value && value !== config[going + key]) {
                    config[leaving + key] = value;
                }
            };
            // When reverting, current still holds the other side's values: nothing to remember
            if (!reverting) {
                remember("ColorScheme", current.colorScheme);
                remember("PlasmaStyle", current.plasmaStyle);
                remember("IconTheme", current.iconTheme);
            }

            const scheme = config[going + "ColorScheme"];
            const style = config[going + "PlasmaStyle"];
            const icons = config[going + "IconTheme"];
            let command = "plasma-apply-colorscheme " + quoted(scheme);
            if (style && (reverting || style !== current.plasmaStyle)) {
                command += "; plasma-apply-desktoptheme " + quoted(style);
            }
            if (icons && (reverting || icons !== current.iconTheme)) {
                // plasma-changeicons isn't on PATH; it lives in the libexec directory
                command += "; for d in /usr/libexec /usr/lib/libexec /usr/lib64/libexec /usr/lib/*/libexec; do "
                    + "[ -x \"$d/plasma-changeicons\" ] && exec \"$d/plasma-changeicons\" " + quoted(icons) + "; done";
            }
            root.run("sh -c " + quoted(command));
        }
        root.scheduleDarkModeRead();
    }

    P5Support.DataSource {
        id: reader
        engine: "executable"
        onNewData: (source, data) => {
            const lines = (data.stdout || "").split("\n").map(l => l.trim());
            control.current = {
                "colorScheme": lines[0] || "",
                // An empty value means the default
                "plasmaStyle": lines[1] || "default",
                "iconTheme": lines[2] || "breeze",
                "windowColor": lines[3] || "",
                "lightLookAndFeel": lines[4] || "",
                "darkLookAndFeel": lines[5] || ""
            };
            // Only once the switch shows up: a read that comes before the theme has finished
            // applying still has the old side, and the switch would jump back
            if (control.pendingDark === control.isDark) {
                control.pendingDark = undefined;
                pendingTimeout.stop();
            }
            disconnectSource(source);
        }
    }

    // Well past the read-back delay: if no read has shown the switch, show the real state
    // again and read once more, here and in any other DarkModeControl
    Timer {
        id: pendingTimeout
        interval: 6000
        onTriggered: {
            control.pendingDark = undefined;
            root.darkModeApplied();
        }
    }

    function refresh() {
        reader.connectSource(readCommand + " # " + Date.now());
    }

    Connections {
        target: root
        function onExpandedChanged() {
            if (root.expanded) {
                control.refresh();
            } else {
                // Timers only run while the popup is open; the next open reads the real state
                pendingTimeout.stop();
                control.pendingDark = undefined;
            }
        }
        // After a switch from here or from another DarkModeControl (the tile and the Display
        // page can both be loaded)
        function onDarkModeApplied() {
            control.refresh();
        }
    }

    Component.onCompleted: refresh()
}
