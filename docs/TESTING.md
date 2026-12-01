# Testing checklist

There's no automated test for a plasmoid, so this is the list to walk through after a change. Install with `kpackagetool6 -t Plasma/Applet -u .` (or `-i` the first time), then run `plasmashell --replace &` so Plasma drops its cached QML.

Keep a log open while testing; anything wrong in the QML shows up here:

```bash
journalctl --user -f | grep -i -E "lumelle|qml"
```

Quicker, without touching your panel (from the package root):

```bash
plasmoidviewer -a . -l topedge -f horizontal
```

## Panel button

- [ ] By default, left to right: bell (only while there are unread notifications or Do Not Disturb is on), network, volume, battery (only on a laptop) with its percentage, e.g. "65 %", right of the icon
- [ ] Scrolling on the button changes the volume, also with the volume icon unticked
- [ ] A bell appears while there are unread notifications and goes away after opening the Notifications tab; it is crossed out during Do Not Disturb
- [ ] Settings → General → Panel indicators: unticking an indicator hides it, the arrows reorder them, and the panel follows after Apply; the order and ticks are still there after reopening the settings and after `plasmashell --replace`
- [ ] Ticking "Always show the notification bell" keeps the bell in the panel with nothing unread, in its idle (empty) icon; it turns into the active bell with unread notifications and is crossed out during Do Not Disturb. Unticked (default), the bell behaves as above. The checkbox is greyed out while the bell is unticked in Panel indicators
- [ ] Unticking "Battery percentage" leaves the icon alone; the button gets narrower and keeps touching its neighbours
- [ ] Hiding all indicators in the settings shows the panel icon instead
- [ ] On a vertical (side) panel the indicators stack, centred, and the percentage sits under the battery icon in smaller text that fits the panel's width. Known limit: on a panel under about 26 px wide the text, already at its smallest size, can overflow the button slightly

## Tray

What the viewer can show and what needs the real panel are listed apart. In `plasmoidviewer` the tray lists the apps of your session, but Lumelle runs in another process: Klipper is not kept alive there (on purpose, see `main.qml`), and the viewer's desktop containment gives the panel button only 48 px, so with many tray icons the row overflows it.

By default tray apps are only in the popup: with "Tray apps" off under Panel indicators, no tray icon shows in the panel. The panel-icon checks below need it on.

In the viewer:

- [ ] With "Tray apps" off (the default), the panel shows no tray icon, and the popup's pills and Tray page still list every app
- [ ] With it on, tray apps show left of the indicators, in their own colours; passive apps don't
- [ ] Hovering an icon: the applet's tooltip shows that app's title and description
- [ ] Left click: the app's main action (a menu-only app opens its menu); the popup stays closed
- [ ] Right click: the app's own menu, under the icon; submenus open, including ones the app fills on demand; check boxes and radio entries show their state; greyed-out entries can't be clicked; `_` mnemonics show underlined and a literal `__` as `_`
- [ ] Middle click: the app's secondary action (if it has one)
- [ ] Wheel over an icon: the app's scroll action (e.g. a player's volume); the system volume doesn't change. Wheel elsewhere on the button still changes the volume
- [ ] Closing an app while its menu is open closes the menu; the panel keeps working
- [ ] Starting and quitting an app with the popup closed adds and removes its icon; then the popup and the Tray page list the same apps, once each
- [ ] Popup: one pill per tray app after the tiles, passive ones included; the main part does the left-click action and ≡ opens the menu; closing the popup closes a menu opened from it
- [ ] The Tray row's › opens the Tray page: every app, passive and panel-hidden ones marked; a row click does the main action, ≡ opens the menu
- [ ] Settings → General → Hidden from the panel: lists the tray apps running now with their icon and title, plus any hidden app that isn't running ("not running"); the whole list is greyed out while "Tray apps" is off; ticking an app enables Apply
- [ ] With tray apps on, an app ticked there leaves the panel after Apply and stays in the popup; unticking it brings it back; a hidden app that isn't running can be unticked, and its row stays until the settings are reopened
- [ ] An app asking for attention switches to its attention icon and shows in the panel

Only in the real panel (Lumelle in plasmashell, without the stock System Tray):

- [ ] An app's window comes to the front from its icon or a menu entry. Lumelle can't pass a Wayland activation token (QML can't request one), so an app may only flash in the task manager
- [ ] After logging out and in, the same tray apps show
- [ ] Klipper: copy two texts and get the first back from the Clipboard page; pick a colour and paste it; note whether the standalone Clipboard widget is on the panel
- [ ] With the popup closed, Lumelle starts no processes and stays near 0 % CPU

## Header

- [ ] The header has no band of its own: pills and buttons sit on the popup's background, lined up with the sliders and tiles; the same on a page (Back, title, status, switch)
- [ ] Laptop: a battery pill on the left with the icon and percentage; its tooltip shows the plugged in/charging state and the time left; hovering it shows a hand cursor and a darker tint; desktop: no battery pill
- [ ] Keyboard layout pill next to it shows the current layout; clicking opens the layout list and picking one switches it; the wheel cycles layouts; the tooltip shows the layout's full name; hidden without keyboard layouts
- [ ] Keyboard layout settings: "Show in the header" off removes the pill; Display style Layout name, Flag and Flag with layout name each show as in the stock Keyboard Layout applet (a layout without a flag shows its name); Display style is greyed out while the pill is off
- [ ] There's no CPU/GPU option any more, in the header or in the settings
- [ ] Round buttons on the right: screenshot, System Settings, Power
- [ ] Screenshot button: click closes the popup and starts Spectacle's region selection; right-click and press and hold open the menu with the other modes, which work
- [ ] The System Settings button opens System Settings, Power opens the session menu
- [ ] Compact header: less room around the round buttons and Back and lower pills, so a slightly lower header; the pills and the buttons fit, also with Large buttons and on a page (Back, title, status, switch)
- [ ] Opening and closing a page doesn't change the header's height, with the header compact and not, and with Default and Large buttons
- [ ] Header buttons: Default and Large; a setting saved as the old Small shows as Default
- [ ] About page: the website links to GitHub, "Report an issue" to the GitHub issues

## Controls tab

- [ ] Sliders on top (volume, microphone, brightness), then the tiles as pills in two columns at the default width
- [ ] Dragging the popup's side edge changes its width (not below the minimum, where tile titles still fit); the tiles reflow to three and then four columns as it widens; dragging to the far edge stops at the maximum (about 47 grid units) and stays there, without jumping back to the minimum or the default; the height still follows the content and can't be dragged: after letting go, widening leaves no gap under the tiles and narrowing doesn't cut them off
- [ ] After closing and reopening the popup, the dragged width is kept, the height still fits the content and the popup touches the panel again
- Known limit, accepted: while a side edge is dragged across a column change the height changes, so the popup can flicker and move away from the panel until it is closed and reopened. On a bottom panel it is expected to leave a gap or cover the panel (not tested)
- [ ] On the real panel only (plasmoidviewer adds a new applet on every start, so it never restores a saved size): after `plasmashell --replace` the dragged width is kept, the height fits the content, and dragging again leaves no gap and cuts nothing off
- [ ] On a side panel, docked and floating, the popup opens at its default width and doesn't grow by itself
- [ ] On each tile, clicking the main part toggles and the › segment opens its options; each does only its own action
- [ ] Every tile toggles the real setting, and the matching tray applet shows the same state
- [ ] Wi-Fi off in airplane mode: the tile can't be toggled but its › still works
- [ ] Do Not Disturb toggles and shows Plasma's OSD
- [ ] Power Mode opens a menu with the available profiles
- [ ] Mouse wheel up over Power Mode (also over its ›) moves one profile towards Performance per notch, wheel down towards Power Save; the tile shows the profile the daemon reports
- [ ] At Performance, wheel up does nothing; at Power Save, wheel down does nothing (no wrap-around)
- [ ] Touchpad: a short two-finger scroll (less than about two grid units, ~36 px at the default font) doesn't change the profile; a longer one moves exactly one profile, however far it goes; lifting the fingers and scrolling again moves one more; scrolling back the other way within a gesture before it has stepped starts counting afresh; with natural scrolling on or off, the same finger movement steps the same way, as with the volume applet
- [ ] After scrolling, clicking the tile still opens the menu and › still opens the power settings
- [ ] The wheel over the other tiles, the sliders' empty space and the rest of the popup does nothing new
- [ ] Tile titles and statuses fit on one line (or elide), and the › segment stays clear of the text
- [ ] Dark Mode (not in the default tile list; switch it on in the settings) switches light ↔ dark and back to the original scheme or theme
- [ ] Only in the real panel: Clipboard shows the item count; its page lists the history, clicking an entry copies it, Clear history empties it
- [ ] In plasmoidviewer the Clipboard tile isn't there, even when it's in the tile list: its page's HistoryModel would be a second Klipper history in another process, writing to the same `~/.local/share/klipper/history3.sqlite` (Clear history there deletes the saved history). The tile only exists inside plasmashell
- [ ] KDE Connect tile shows the phone's name and battery (when the phone sends it); its page: battery, ring / browse / send files / send clipboard work, files dropped on a device are sent; the remote keyboard field appears while the phone asks for it; phone notifications can be dismissed and replied to
- [ ] Screenshot (not in the default tile list; switch it on in the settings): click closes the popup and starts Spectacle's region selection; › menu modes work
- [ ] Night Light (not in the default tile list; switch it on in the settings): click pauses and resumes; › page: Pause for an hour / until tomorrow morning show the time on the tile and resume by themselves, Resume now works, the temperature slider shows the colour while dragging and is kept after release, the header switch turns Night Light off and on
- [ ] VPN: without VPNs the tile says Not set up and › shows Add a VPN…; with one VPN a click connects and disconnects it; with several, › lists them and clicking one toggles it; with a VPN that only carries IPv4 on a network with IPv6, the page shows the IPv6 warning
- [ ] Custom tiles: without commands they say Not set up and a click opens the settings; with ON and OFF commands a click runs them and the tile shows On / Off; with a status command the tile follows it (also after changing the state outside); with only an ON command the tile is a button
- [ ] Hotspot: tile starts and stops it; › page shows name and password, switch works, fields are locked while it runs; hidden without a capable Wi-Fi card
- [ ] Color Picker: clicking closes the popup and shows KWin's picker; the hex code is copied and appears on the tile and in the › page; Esc cancels
- [ ] Tiles for missing hardware are hidden
- [ ] Volume slider, mute button and the number stay in sync with the tray's volume
- [ ] Microphone slider, mute button and the number follow the default input device and stay in sync with the Microphone tile and the tray; › opens the Sound page; the row is hidden without an input device and with the sliders switched off
- [ ] Brightness slider appears on a laptop or with a DDC/CI monitor; its › opens the Display page (with several screens, only the first slider has it)
- [ ] Without adjustable brightness a Display row (icon, label, ›, no slider) takes its place and opens the same page; hidden with the sliders switched off
- [ ] Keyboard brightness slider under the brightness one, only with a keyboard backlight; it moves in whole levels, the Fn keys move it while the popup is open, no OSD when dragging it, and the Keyboard brightness setting (or the sliders one) hides it
- [ ] Media card is off by default; once switched on in the settings it appears while something plays; buttons and progress work; clicking the card raises the player
- [ ] Removable devices card appears with a USB stick plugged in; clicking opens it (mounting first); eject unmounts and powers it off, or says it's in use
- [ ] Print queue card appears while printing; cancel removes the job
- [ ] The popup's height follows the Controls tab: hiding tiles, the sliders or a card makes it shorter, with no empty space below

## Notifications tab

- [ ] Hidden when Plasma's Notifications applet isn't in use
- [ ] Badge counts unread notifications and clears when the tab is opened
- [ ] Cards show app, time, summary, body and action buttons; actions work
- [ ] Close and Clear all also remove the notifications from the tray's history
- [ ] Several notifications from one app are grouped under the app's name; Show more / Show fewer and the group's close button work
- [ ] A file copy shows a progress bar with percentage and speed; Pause / Resume and Cancel work; when done, Open shows the destination
- [ ] A notification with an attached picture (e.g. a saved screenshot) shows a thumbnail; clicking it opens the picture
- [ ] Do Not Disturb switch follows the tile and the tray

## Pages

- [ ] Wi-Fi ›: list of networks, connected one tinted; Disconnect works; a saved network connects; a new WPA network asks for the password inline; Esc in the field cancels
- [ ] Bluetooth ›: paired devices; clicking connects/disconnects; Pair device… opens the wizard
- [ ] Brightness › (or the Display row's ›): Display page; the Dark Mode switch and row do the same as the Dark Mode tile; the Night Light switch and row turn it on and off; Pause for an hour / until tomorrow morning, Resume now and the temperature slider work as on the Night Light page; without Night Light only Dark Mode shows
- [ ] Microphone › and volume ›: Sound page; clicking a device makes it the default; apps playing sound are listed under Apps (with a note when none is playing) with their own slider, and clicking an app's icon mutes it
- [ ] The switch in a page's header turns Wi-Fi / Bluetooth on and off
- [ ] Pages slide in from the right and back out; Back and Esc return to the tabs; opening a page doesn't change the popup's height
- [ ] With few tiles (a short Controls tab), pages still have room (at least about 12 grid units); lists scroll inside the page, and Colors, Display, Hotspot and Night Light scroll as a whole when they don't fit

## Pages (battery)

- [ ] Battery pill: a click opens the Battery page; the header shows the percentage and the state
- [ ] Batteries: one row per battery, peripherals (mouse, keyboard, headset…) with their device icon; the laptop's battery shows the percentage, the time left while charging or on battery, the charge limit when one is set, and the health
- [ ] Power mode: the available profiles, the active one tinted; clicking one switches it, and the Power Mode tile follows
- [ ] Blocking sleep: apps keeping the computer awake are listed while they do; the section is hidden otherwise
- [ ] Power management settings opens the power settings in System Settings
- [ ] Taller than the popup's body, the page scrolls as a whole

## Settings

- [ ] In the real panel, General and Custom Tiles both open, one after the other and in either order, and Apply saves the page on screen; the log shows no "Could not set initial property" for `cfg_expanding` or `cfg_length`
- [ ] Tiles can be hidden and reordered
- [ ] Each "Show" and "Tabs" checkbox hides its part
