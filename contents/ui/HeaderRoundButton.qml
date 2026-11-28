import QtQuick
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami

// The home header's round buttons, as in Quick Settings: icon only, with a tooltip
PC3.RoundButton {
    id: button

    property string iconName
    property string tooltip
    property int iconSize: Kirigami.Units.iconSizes.smallMedium
    // The thin header: less room around the icon
    property bool thin: false

    icon.name: iconName
    icon.width: iconSize
    icon.height: iconSize
    // No text: with text, RoundButton switches to the wider text padding
    Accessible.name: tooltip
    // RoundButton sets each side itself, so all four are overridden. Roughly its own padding
    // for these icon sizes; half that in the thin header.
    readonly property real sidePadding: thin ? Kirigami.Units.smallSpacing : Kirigami.Units.smallSpacing * 2
    leftPadding: sidePadding
    rightPadding: sidePadding
    topPadding: sidePadding
    bottomPadding: sidePadding

    // RoundButton's own content fixes the icon at smallMedium and ignores icon.width, so the
    // Large header buttons wouldn't grow. The icon alone, at the header's size.
    contentItem: Kirigami.Icon {
        implicitWidth: button.iconSize
        implicitHeight: button.iconSize
        source: button.icon.name
    }

    PC3.ToolTip.text: tooltip
    PC3.ToolTip.visible: hovered
    PC3.ToolTip.delay: Kirigami.Units.toolTipDelay
}
