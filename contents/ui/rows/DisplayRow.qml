import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Shown in place of the brightness slider when no screen has adjustable brightness, so the
// Display page (Dark Mode, Night Light) is still one click away
RowLayout {
    id: row

    readonly property bool available: true

    Layout.minimumHeight: Kirigami.Units.gridUnit * 2
    spacing: Kirigami.Units.largeSpacing

    PC3.ToolButton {
        icon.name: "video-display"
        display: PC3.AbstractButton.IconOnly
        text: i18n("Display settings")
        onClicked: root.openKcm("kcm_kscreen")

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }

    PC3.Label {
        Layout.fillWidth: true
        text: i18n("Display")
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    PC3.ToolButton {
        icon.name: "go-next-symbolic"
        display: PC3.AbstractButton.IconOnly
        // Same arrow size as on the tiles
        icon.width: Kirigami.Units.iconSizes.small
        icon.height: Kirigami.Units.iconSizes.small
        text: i18n("Dark Mode and Night Light")
        onClicked: root.pageRequested("display")

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }
}
