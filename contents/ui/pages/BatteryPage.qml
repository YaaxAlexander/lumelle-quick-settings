import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components as PC3
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.battery
import org.kde.plasma.private.batterymonitor
import ".."

// Battery, opened from the header's battery pill: every battery (peripherals too), the power
// mode and the apps keeping the computer awake, all from the battery applet's own modules
ColumnLayout {
    id: page

    // ---- Page contract (read by the panel's header) ----
    readonly property string title: i18n("Battery")
    readonly property string subtitle: status.hasInternalBatteries
        ? i18nc("Battery charge and state, e.g. 65% · On battery", "%1% · %2", status.percent, status.stateText) : ""
    readonly property bool hasSwitch: false
    readonly property bool switchChecked: false
    readonly property bool switchEnabled: false
    readonly property bool available: status.hasBatteries
    function toggleSwitch() {
    }

    // Peripherals get their device's icon, like the battery applet
    readonly property var typeIcons: ({
        "Mouse": "input-mouse",
        "Keyboard": "input-keyboard",
        "Touchpad": "input-touchpad",
        "GamingInput": "input-gaming",
        "Tablet": "input-tablet",
        "Phone": "smartphone",
        "Headset": "audio-headset",
        "Headphone": "audio-headphones",
        "Ups": "battery-ups"
    })

    readonly property bool hasBlockers: Array.from(inhibition.requestedInhibitions).some(r => r.active)

    spacing: Kirigami.Units.largeSpacing

    // Hidden so they take no cell in the layout; they keep working
    BatteryStatus {
        id: status
        visible: false
    }
    PowerProfileControl {
        id: power
        visible: false
    }
    InhibitionControl {
        id: inhibition
        isSilent: true
    }

    // ---- Batteries ----
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        PC3.Label {
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Batteries")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        Repeater {
            model: status.model

            delegate: ListRow {
                required property var model

                // The computer's own battery: time left and the charge limit
                readonly property bool own: model.IsPowerSupply
                // The bolt: the computer's battery shows the power supply (see BatteryStatus.iconName),
                // a peripheral its own charge state
                readonly property bool charging: own ? status.pluggedIn : model.ChargeState === BatteryControlModel.Charging

                Layout.fillWidth: true
                // Information only
                hoverEnabled: false
                focusPolicy: Qt.NoFocus
                iconName: page.typeIcons[model.Type] ?? status.iconFor(model.Percent, charging)
                title: model.PrettyName
                subtitle: {
                    const parts = [i18nc("Battery charge", "%1%", model.Percent)];
                    if (own && status.timeText !== "") {
                        parts.push(status.timeText);
                    }
                    if (own && status.chargeStopThreshold > 0 && status.chargeStopThreshold < 100) {
                        parts.push(i18nc("Charging stops at this percentage", "Charge limit %1%", status.chargeStopThreshold));
                    }
                    if (model.Capacity > 0) {
                        parts.push(i18nc("Battery health, as a percentage of its design capacity", "Health %1%", model.Capacity));
                    }
                    return parts.join(" · ");
                }
            }
        }
    }

    // ---- Power mode ----
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        visible: power.available

        PC3.Label {
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Power mode")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        Repeater {
            model: power.profileList

            delegate: ListRow {
                required property string modelData

                Layout.fillWidth: true
                iconName: power.icons[modelData] ?? "speedometer"
                title: power.names[modelData] ?? modelData
                active: modelData === power.profile
                onClicked: power.setProfile(modelData)
            }
        }
    }

    // ---- Apps keeping the computer awake ----
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        visible: page.hasBlockers

        PC3.Label {
            Layout.leftMargin: Kirigami.Units.smallSpacing
            Layout.bottomMargin: Kirigami.Units.smallSpacing
            text: i18n("Blocking sleep")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }

        Repeater {
            model: inhibition.requestedInhibitions

            delegate: ListRow {
                required property var modelData

                Layout.fillWidth: true
                visible: modelData.active
                hoverEnabled: false
                focusPolicy: Qt.NoFocus
                iconName: modelData.icon
                title: modelData.prettyName
                subtitle: modelData.reason
            }
        }
    }

    Item {
        Layout.fillHeight: true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        PC3.Button {
            icon.name: "configure-symbolic"
            text: i18n("Power management settings")
            onClicked: root.openKcm("kcm_powerdevilprofilesconfig")
        }
        Item {
            Layout.fillWidth: true
        }
    }
}
