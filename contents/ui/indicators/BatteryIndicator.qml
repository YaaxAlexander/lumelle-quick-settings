import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import ".."

// Battery icon and, optionally, its charge in text: right of the icon on a horizontal panel,
// under it on a vertical one, where there's no room beside it. Icon and percentage come from
// BatteryStatus, like the header's battery pill.
GridLayout {
    id: indicator

    // Set by the panel button
    property bool vertical: false
    property int iconSize: Kirigami.Units.iconSizes.smallMedium
    property bool showPercent: true
    // Only on a vertical panel: its width, which the text mustn't exceed
    property real maximumTextWidth: -1

    readonly property bool available: batteryStatus.hasInternalBatteries

    flow: vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
    rowSpacing: 0
    columnSpacing: Kirigami.Units.smallSpacing / 2

    Kirigami.Icon {
        source: batteryStatus.iconName
        Layout.preferredWidth: indicator.iconSize
        Layout.preferredHeight: indicator.iconSize
        Layout.alignment: Qt.AlignCenter
    }

    PC3.Label {
        visible: indicator.showPercent
        text: i18nc("Battery charge in the panel, next to its icon", "%1 %", batteryStatus.percent)
        // A vertical panel can't grow wider for the text: there it's smaller, and shrinks
        // further to fit the panel's width
        font: indicator.vertical ? Kirigami.Theme.smallFont : Kirigami.Theme.defaultFont
        fontSizeMode: indicator.vertical ? Text.HorizontalFit : Text.FixedSize
        minimumPointSize: 6
        horizontalAlignment: Text.AlignHCenter
        Layout.maximumWidth: indicator.vertical && indicator.maximumTextWidth > 0 ? indicator.maximumTextWidth : -1
        Layout.alignment: Qt.AlignCenter
    }

    // Hidden so the layout doesn't give it a cell (and spacing): it only holds the data
    BatteryStatus {
        id: batteryStatus
        visible: false
    }
}
