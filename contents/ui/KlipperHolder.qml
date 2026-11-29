import QtQuick
import org.kde.plasma.private.clipboard as Klipper

// Keeps plasmashell's Klipper alive: Klipper::self() only holds a weak_ptr, so Klipper (the
// clipboard history and the org.kde.klipper service copyText() uses) lives only while some
// applet holds an instance. Without the stock tray's Clipboard entry nothing else might.
// Its own file so the private import stays here: if the module is missing only this goes.
Klipper.KlipperInterface {
}
