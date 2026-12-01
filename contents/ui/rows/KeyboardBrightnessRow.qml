import QtQuick
import QtQuick.Templates as T
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.brightnesscontrolplugin
import ".."

// Keyboard backlight, in the few whole levels the hardware has
RowLayout {
    id: row

    readonly property bool available: control.isBrightnessAvailable && control.brightnessMax > 0
    readonly property int percent: control.brightnessMax > 0 ? Math.round(control.brightness / control.brightnessMax * 100) : 0

    Layout.minimumHeight: Kirigami.Units.gridUnit * 2
    spacing: Kirigami.Units.largeSpacing

    KeyboardBrightnessControl {
        id: control
        isSilent: true
    }

    // The keyboard backlight settings (level on AC and battery, dimming) live in the
    // Power Management KCM
    PC3.ToolButton {
        icon.name: "input-keyboard-brightness"
        display: PC3.AbstractButton.IconOnly
        text: i18n("Power management settings")
        onClicked: root.openKcm("kcm_powerdevilprofilesconfig")

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    AccentSlider {
        Layout.fillWidth: true
        from: 0
        to: control.brightnessMax
        stepSize: 1
        snapMode: T.Slider.SnapAlways
        value: control.brightness
        Accessible.name: i18n("Keyboard brightness")
        // brightness is the property's WRITE accessor; setBrightness isn't callable from QML
        onMoved: control.brightness = Math.round(value)
    }

    PC3.Label {
        Layout.preferredWidth: valueMetrics.width + Kirigami.Units.smallSpacing
        horizontalAlignment: Text.AlignRight
        text: row.percent
        opacity: 0.7
        font.features: ({ "tnum": 1 })

        TextMetrics {
            id: valueMetrics
            text: "100"
        }
    }

    // Invisible twin of the other rows' ›, so this slider stays the same length as theirs
    PC3.ToolButton {
        icon.name: "go-next-symbolic"
        icon.width: Kirigami.Units.iconSizes.small
        icon.height: Kirigami.Units.iconSizes.small
        display: PC3.AbstractButton.IconOnly
        opacity: 0
        enabled: false
        Accessible.ignored: true
    }
}
