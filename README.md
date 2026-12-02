# Lumelle Quick Settings

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-KDE%20Plasma%206-1D99F3?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)

One plasmoid for the top panel of KDE Plasma 6 that does the work of three: the **System Tray**, **Quick Settings** and **Laetum Control Center**. It is a fork of [Laetum Control Center](https://github.com/PcmciaKai/Laetum-Control-Center), whose tiles, pages and controls it keeps, with the look and the tray of [Quick Settings](https://store.kde.org/p/2382597) brought over.

Plasma's own **Notifications** widget stays separate: it shows the notification popups and runs the notification server that Do Not Disturb and the Notifications tab rely on.

Like Laetum, it talks to the same Plasma components as the built-in tray applets (Networks, Bluetooth, Audio Volume, Brightness and Color, Power and Battery, Notifications, Media Player), so toggling something here is the same as toggling it there.

<p align="center">
  <img src="docs/popup.png" alt="Offscreen render of the Lumelle popup with default settings: battery pill and round buttons in the header, Controls and Notifications tabs, volume and microphone sliders, a Display row, tiles in two columns and an empty Tray row. Rendered without network, brightness or tray services and outside plasmashell, so those parts and the Clipboard tile are missing" width="42%">
  &nbsp;
  <img src="docs/popup-wide.png" alt="Offscreen render of the Lumelle popup widened to three tile columns, with the Dark Mode and Screenshot tiles added" width="56%">
</p>
<p align="center"><sub>Offscreen renders of the plasmoid itself (Qt's <code>grabToImage</code>), with Breeze, a simulated battery and simulated audio devices. There was no network, Bluetooth, brightness, keyboard layout or tray service, so the Wi-Fi, Airplane Mode, Power Mode and Hotspot tiles, the brightness slider, the keyboard layout pill and the tray apps are missing, as is the Clipboard tile, which only exists inside plasmashell; Bluetooth shows Off. Left: default settings. Right: the popup dragged wider, with more tiles.</sub></p>

> **Status: 0.2.0, early version.** It is in daily use on one laptop, on a top panel, with Plasma 6.8.3 on Wayland. Other panel positions and Plasma versions are untested. Bugs and ideas are welcome as [issues](../../issues).

## Features

- **Tiles as pills**, in two columns by default and up to four when the popup is dragged wider. Click a tile to toggle it; the › segment on its right is a separate button that opens more options
- **Popup size:** drag its side edge to set the width (22 to 47 grid units); the height follows the content, also when tiles or rows are hidden
- **Sliders at the top:** volume, microphone (the default input device) and brightness, one brightness slider per display that supports it. The › of the volume and microphone sliders opens the Sound page; the › of brightness opens the **Display** page, with Dark Mode and Night Light. Without adjustable brightness, a Display row leads there instead. With a keyboard backlight, a keyboard brightness slider in whole levels sits below
- **Header** on the popup's own background: a **battery pill** (on laptops; click it for the Battery page with every battery, the power mode and the apps blocking sleep), a **keyboard layout pill** (layout name, flag, or both; it can be hidden), and round buttons for a region screenshot (right-click or press and hold for the other modes), System Settings and Power (lock, sleep, hibernate, restart, shut down, switch user, log out)
- **Two tabs**, **Controls** and **Notifications** (with an unread badge); the Notifications tab can be switched off
- **Built-in tiles:** Wi-Fi, Bluetooth, Night Light, Do Not Disturb, Airplane Mode, Power Mode, Microphone, KDE Connect, Keep awake, Dark Mode, Clipboard, Color Picker, Screenshot, Hotspot and VPN, plus two **custom tiles** that run your own commands. Night Light, Dark Mode, Screenshot and the custom tiles are off by default; turn them on in the settings
  - Wi-Fi, Bluetooth and Microphone open a page inside the popup: pick and connect to Wi-Fi networks (with an inline password field), connect paired Bluetooth devices or pair a new one, choose the default sound output and input and set each app's volume (click an app's icon to mute it)
  - **Night Light** pauses and resumes on click; › has Pause for an hour, Pause until tomorrow morning, the night colour temperature and an on/off switch
  - **Dark Mode** applies your default light or dark global theme (System Settings → Colors & Themes) if both are set, and otherwise switches the colour scheme, remembering the one you switched away from
  - **KDE Connect** shows the phone's battery on the tile and opens a page like the KDE Connect applet: each connected device's battery, ring / browse files / send files / send clipboard, the remote keyboard field and the phone's notifications (dismiss or reply)
  - **Clipboard** opens Klipper's history, with thumbnails for pictures; click an entry to copy it again. It is only offered when Lumelle runs inside plasmashell (see [Requirements](#requirements))
  - **Power Mode** opens a menu with the available profiles; scrolling over it moves one profile towards Performance (up) or Power Save (down), stopping at the ends: one per mouse wheel notch, and at most one per touchpad gesture
  - **Screenshot** takes a region screenshot with Spectacle; › offers full screen, active window, screen recording and opening Spectacle
  - **Hotspot** shares this computer's connection over Wi-Fi; › shows and edits the network name and password
  - **VPN** connects and disconnects the VPN connections set up in the network settings; › lists them all and warns when IPv6 traffic goes around the VPN
  - **Color Picker** picks a colour from the screen and copies its hex code; › shows the picked colours
  - Tiles for hardware you don't have (e.g. Wi-Fi on a desktop) hide themselves
- **Tray:** every tray app (StatusNotifierItem) shows as a pill after the tiles. Click it to activate the app; its ≡ button opens the app's own menu. A **Tray** row under the tiles leads to the Tray page with the full list
- **Tray icons in the panel** (optional, off by default): the apps' own icons left of the indicators, as in the System Tray. Left click activates, right click opens the menu, middle click is the secondary action and the wheel scrolls the app. Idle (passive) apps and the ones you hide in the settings stay in the popup only
- **Panel indicators:** notification bell, network, volume and battery, in the order you choose, with the battery percentage to the right of its icon. The bell shows while there are unread notifications or Do Not Disturb is on (crossed out), or always if you choose. Scroll anywhere on the panel button to change the volume. The bolt on the battery icon means it's on AC power, as in Plasma, not necessarily charging

  <img src="docs/panel-indicators.png" alt="The panel indicators on a real top panel: the notification bell, network, volume and a battery icon with the bolt, followed by 18 %"><br><sub>Screenshot of the real panel (Plasma 6.8.3, Wayland), at its actual size: bell, network, volume and battery on AC power at 18 %.</sub>

- **Notifications tab:** your notification history as cards, with their action buttons, grouped by app, with job progress (Pause, Cancel, Open) and picture thumbnails. It uses the same history as Plasma's Notifications widget
- **Cards** for removable devices (free space, open, eject) and the print queue while something is printing; a **media player card** for the current MPRIS player (off by default)
- **Keyboard:** Ctrl+Tab to switch tabs, Esc to go back from a page or close
- Follows the active **colour scheme**, including its accent colour

## Requirements

- KDE Plasma 6. Lumelle has only been tested on Plasma 6.8.3, on Wayland

Each tile, row and pill loads on its own, so a missing component only hides that part:

| Part | Comes from |
| --- | --- |
| Wi-Fi, Airplane Mode, Hotspot, VPN, network indicator | `plasma-nm` (VPNs also need the NetworkManager plugin for their type, e.g. `NetworkManager-openvpn`) |
| Bluetooth | `bluedevil` |
| Volume, Microphone | `plasma-pa` |
| Brightness, Night Light, Power Mode, Keep awake | `powerdevil` and KWin (Power profiles also need `power-profiles-daemon` or `tuned-ppd`) |
| Battery pill, page and indicator | `plasma-workspace` (the page also needs `powerdevil`) |
| Keyboard layout pill | `plasma-workspace` and `plasma-desktop` |
| Tray apps | `plasma-workspace` (its private `StatusNotifierModel`) |
| Do Not Disturb, Notifications tab, notification bell | Plasma's Notifications widget, which must stay on a panel |
| Clipboard | Klipper (part of `plasma-workspace`) |
| Color Picker | KWin |
| Removable devices | `plasma-workspace` and `udisks2` |
| Print queue | `print-manager` |
| KDE Connect | `kdeconnect` |

### Without the System Tray

Lumelle replaces the System Tray widget, which can be removed from the panel:

- **Tray apps:** Lumelle lists them itself, through the same model as the System Tray.
- **Clipboard:** Klipper only runs while some widget holds it. Inside plasmashell, Lumelle does, so the clipboard history, the Clipboard tile and copying from the Color Picker keep working without the System Tray or the Clipboard widget.
- **Notifications:** keep Plasma's **Notifications** widget on a panel. The notification server lives there: without it there are no notification popups, no Do Not Disturb and no Notifications tab.

## Install

**From the KDE Store:** right-click the panel → **Add Widgets…** → **Get New Widgets** → **Download New Plasma Widgets**, and search for **Lumelle Quick Settings**.

**From a release:** download the `.plasmoid` file from [Releases](../../releases) and install it:

```bash
kpackagetool6 -t Plasma/Applet -i lumelle-quick-settings-0.2.0.plasmoid
```

**From source:** install from a checkout of this repository:

```bash
git clone https://github.com/YaaxAlexander/lumelle-quick-settings.git
cd lumelle-quick-settings
kpackagetool6 -t Plasma/Applet -i .
```

To update an existing install, run `kpackagetool6 -t Plasma/Applet -u .` from the checkout. Plasma caches QML, so after updating run `plasmashell --replace &` (or log out and back in) if you don't see your changes.

Then right-click the panel → **Add Widgets…** → **Lumelle Quick Settings**.

To try it in a window without touching your panel (needs `plasma-sdk`), from the checkout:

```bash
plasmoidviewer -a . -l topedge -f horizontal
```

The viewer runs outside plasmashell, so it has no Do Not Disturb tile, no Notifications tab and no Clipboard tile, and it doesn't keep the popup width between runs. Test those on a real panel. A manual test checklist is in [docs/TESTING.md](docs/TESTING.md).

## Settings

Right-click the panel button → **Configure Lumelle Quick Settings…**.

<p align="center">
  <img src="docs/settings-general.png" alt="Offscreen render of the General settings page with default values: panel icon, panel indicators, tray options with no tray apps running, the tile list and the popup options" width="60%">
</p>
<p align="center"><sub>The General page, rendered offscreen with default values and no tray apps running.</sub></p>

| Setting | What it does |
| --- | --- |
| Panel icon | Shown when all panel indicators are hidden or unavailable |
| Panel indicators | Which of the notification, network, volume and battery icons show on the panel, and their order |
| Battery percentage next to its icon | Shows the charge to the right of the battery icon (on by default) |
| Always show the notification bell | Shows the bell even with nothing unread; otherwise it only shows with unread notifications or during Do Not Disturb |
| Tray apps, left of the indicators | Tray app icons in the panel too (off by default; tray apps are always in the popup) |
| Hidden from the panel | Tray apps to keep out of the panel; they stay in the popup. Lists the running apps, and hidden ones also while they aren't running. Apps are matched by their Id, so apps that share one are hidden together. Only active while tray apps are shown in the panel |
| Tiles | Which tiles appear, and their order |
| Show | Volume, microphone and brightness sliders; keyboard brightness; media player (off by default); removable devices; print queue |
| Tabs | Show or hide the Notifications tab |
| Header | Compact header: less padding around the round buttons, lower pills and a smaller page title |
| Header buttons | Default or Large |
| Keyboard layout | Show the layout pill in the header, as the layout name, a flag, or a flag with the layout name |
| Animations | Squeeze tiles when clicked |

### Custom tiles

The **Custom Tiles** page sets up two tiles that run your own shell commands. Add them to the popup under **Tiles** on the General page.

- **ON and OFF command:** the tile is a toggle and runs one or the other when clicked.
- **Only an ON command:** the tile is a button that runs it on every click.
- **Status command (optional):** tells the tile whether it is on, so it shows the real state even when something else changed it. Exit code 0 means on. Without one, the tile remembers the state you last set.

For example, a Syncthing toggle: `systemctl --user start syncthing`, `systemctl --user stop syncthing` and `systemctl --user is-active syncthing`. Commands run with `sh`. A command that keeps running (a server or a program) should be started with something that returns, such as `systemctl --user start` or `setsid -f`.

> **Security note:** the commands run as you, with your permissions. Only use commands you understand and trust.

## Troubleshooting

If a tile or the whole widget is missing, the reason is usually in the log:

```bash
journalctl --user -f | grep -i -E "lumelle|qml"
```

This widget uses some of Plasma's **private** QML modules, the same ones the tray applets use. The tray in particular depends on `StatusNotifierModel`, a private part of the System Tray. They have no stability promise, so a Plasma update can break a tile or the tray until it is adjusted. Lumelle was tested on Plasma 6.8.3; please open an issue with the log line if something breaks on another version.

**Known limitation:** while you drag the popup's edge to change its width, the popup can flicker and come loose from the panel. Closing and reopening it puts it back, at the width you chose.

## Credits

- **[Laetum Control Center](https://github.com/PcmciaKai/Laetum-Control-Center)** by PcmciaKai: the base of this fork (version 0.5.2, commit `4fb53d1`) and its engine: the tiles, the pages, per-app volume, the output switcher, the colour picker with its history, the custom tiles and the Notifications tab. You can support PcmciaKai on [Ko-fi](https://ko-fi.com/pcmciakai).
- **Quick Settings contributors**: [Quicksettings for Plasma](https://store.kde.org/p/2382597) (`org.community.quicksettings` 0.13.1, published on the KDE Store by blurry-penguin): the look (pill tiles, the header on the popup's background, the battery and keyboard layout pills) and the tray. The files taken from it say so in their headers.
- **[Kontrol Center](https://github.com/ItsNotMeBro87/plasma6-kontrol-center)** by ItsNotMeBro87: the idea behind the custom tiles, whose custom buttons run an ON and an OFF command (already credited by Laetum).

## AI Disclosure

Laetum Control Center, the base of this fork, was already written mostly with the help of AI tools. In this fork, the code and the documentation were written by Claude (Anthropic) through Claude Code, and changes were audited by a separate Claude instance acting as reviewer. Yaax decided the architecture, the scope and the design, and tested each stage by hand, first in `plasmoidviewer` and, from the tray stage on, in a real top panel (Plasma 6.8.3, Wayland). The automated checks (offscreen runs with an isolated configuration, and private test D-Bus buses with simulated tray apps) and the offscreen screenshots in this README were made by Claude. Version 0.1.0 also got an independent technical audit by Gemini (Google), kept in [docs/AUDIT.md](docs/AUDIT.md); 0.2.0 fixes some of its findings and the rest are still open.

Because the code is largely AI-generated, it builds on the collective work of countless developers who share their knowledge openly — and it should give back in the same way. For this reason, this project is and must always remain open source.

## License

Lumelle Quick Settings is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version (GPL-3.0-or-later). See [LICENSE](LICENSE).

The files taken from Quick Settings keep their own license, GPL-2.0-or-later, as stated in their `SPDX-License-Identifier` headers: `contents/ui/backends/TrayModelBackend.qml`, `contents/ui/KeyboardLayoutIndicator.qml`, `contents/ui/pages/TrayPage.qml`, `contents/ui/SniMenu.qml`, `contents/ui/SniTile.qml` and `contents/ui/TrayIcons.qml` (adapted from Quick Settings' `CompactRepresentation.qml`). The "or later" makes them compatible with GPL-3.0, under which the whole widget is distributed. The GPL-2.0 text is in [LICENSES/GPL-2.0-or-later.txt](LICENSES/GPL-2.0-or-later.txt).
