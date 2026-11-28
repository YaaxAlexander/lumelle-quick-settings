import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.volume
import ".."

// The default input device, like the Microphone tile (PreferredDevice.source)
RowLayout {
    id: row

    readonly property var source: PreferredDevice.source
    readonly property bool available: source !== null
    readonly property int percent: source ? Math.round(source.volume / PulseAudio.NormalVolume * 100) : 0

    Layout.minimumHeight: Kirigami.Units.gridUnit * 2
    spacing: Kirigami.Units.largeSpacing

    PC3.ToolButton {
        icon.name: row.source ? AudioIcon.forVolume(row.percent, row.source.muted, "microphone-sensitivity") : "microphone-sensitivity-muted"
        display: PC3.AbstractButton.IconOnly
        text: row.source && row.source.muted ? i18n("Unmute") : i18n("Mute")
        onClicked: row.source.muted = !row.source.muted

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    AccentSlider {
        Layout.fillWidth: true
        from: 0
        to: 100
        stepSize: 1
        value: row.percent
        Accessible.name: i18n("Microphone volume")
        onMoved: {
            if (row.source.muted && value > 0) {
                row.source.muted = false;
            }
            row.source.volume = Math.round(value / 100 * PulseAudio.NormalVolume);
        }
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

    PC3.ToolButton {
        icon.name: "go-next-symbolic"
        display: PC3.AbstractButton.IconOnly
        // Same arrow size as on the tiles
        icon.width: Kirigami.Units.iconSizes.small
        icon.height: Kirigami.Units.iconSizes.small
        text: i18n("Sound devices and apps")
        onClicked: root.pageRequested("audio")

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }
}
