import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// Under the tray pills: how many apps are in the tray, and › to the Tray page with all of them
RowLayout {
    id: row

    readonly property bool available: true
    readonly property int count: root.tray.items.length

    Layout.minimumHeight: Kirigami.Units.gridUnit * 2
    spacing: Kirigami.Units.largeSpacing

    Kirigami.Icon {
        Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
        Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
        Layout.leftMargin: Kirigami.Units.smallSpacing
        source: "view-list-icons-symbolic"
        color: Kirigami.Theme.textColor
        isMask: true
    }

    PC3.Label {
        text: i18n("Tray")
        textFormat: Text.PlainText
    }

    PC3.Label {
        Layout.fillWidth: true
        text: row.count > 0 ? i18ncp("Number of tray apps", "%1 app", "%1 apps", row.count) : i18n("Empty")
        opacity: 0.7
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    PC3.ToolButton {
        icon.name: "go-next-symbolic"
        display: PC3.AbstractButton.IconOnly
        // Same arrow size as on the tiles
        icon.width: Kirigami.Units.iconSizes.small
        icon.height: Kirigami.Units.iconSizes.small
        text: i18n("All tray apps")
        onClicked: root.pageRequested("tray")

        PC3.ToolTip.text: text
        PC3.ToolTip.visible: hovered
        PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
    }
}
