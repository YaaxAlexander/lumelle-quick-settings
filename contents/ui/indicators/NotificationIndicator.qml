import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.notificationmanager as NotificationManager
import ".."

// Bell while there are unread notifications, crossed out while Do Not Disturb is on.
// Reading them in the Notifications tab clears it (same shared model).
// With alwaysShow, it stays in an idle icon while there's nothing unread.
Kirigami.Icon {
    id: indicator

    // Set by the panel button
    property bool alwaysShow: false

    readonly property int unreadCount: unread.count
    readonly property bool inhibited: NotificationManager.Server.inhibited
    // Server.valid is only true in the process that hosts the notification server (plasmashell,
    // not plasmoidviewer): elsewhere the bell would have no state to show, even with alwaysShow
    readonly property bool available: NotificationManager.Server.valid && (alwaysShow || unreadCount > 0 || inhibited)

    source: inhibited ? "notifications-disabled-symbolic"
          : unreadCount > 0 ? "notification-active-symbolic"
          : "notification-inactive-symbolic"

    UnreadCounter {
        id: unread
        model: history
    }

    NotificationManager.Settings {
        id: settings
    }

    // The same filters as the Notifications tab, so the bell and the tab badge agree
    NotificationManager.Notifications {
        id: history
        showExpired: true
        showDismissed: true
        showJobs: false
        groupMode: NotificationManager.Notifications.GroupDisabled
        ignoreBlacklistDuringInhibition: true
        blacklistedDesktopEntries: settings.historyBlacklistedApplications
        blacklistedNotifyRcNames: settings.historyBlacklistedServices
        urgencies: {
            let urgencies = NotificationManager.Notifications.CriticalUrgency | NotificationManager.Notifications.NormalUrgency;
            if (settings.lowPriorityHistory) {
                urgencies |= NotificationManager.Notifications.LowUrgency;
            }
            return urgencies;
        }
    }
}
