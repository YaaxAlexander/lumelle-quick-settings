# Laetum Control Center

[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-KDE%20Plasma%206-1D99F3?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support%20me-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/pcmciakai)

A quick-settings popup for KDE Plasma 6, designed as a companion to [Laetum Launcher](https://github.com/PcmciaKai/Laetum-Launcher). It has the same opaque header over a translucent body, the same accent bars, and quick-toggle tiles in the spirit of the Windows 11 quick settings.

It talks to the same Plasma components as the built-in system tray applets (Networks, Bluetooth, Audio Volume, Brightness and Color, Power and Battery, Notifications, Media Player), so toggling something here is the same as toggling it there.

<p align="center">
  <img src="docs/screenshot.png" alt="Laetum Control Center open on a Plasma 6 panel, on a desktop computer, with CPU usage in the header" width="45%">
  &nbsp;
  <img src="docs/screenshot-all-tiles.png" alt="Laetum Control Center with all tiles and the battery header of a laptop" width="45%">
</p>
<p align="center"><sub>Left: a desktop with a selection of tiles and CPU usage in the header. Right: all tiles, with the battery in the header and the panel, as on a laptop.</sub></p>

> **Status: 0.5.2, early version.** Controls and Notifications tabs, the Wi-Fi, Bluetooth, Sound (with per-app volume), Night Light, VPN, KDE Connect, Clipboard, Color Picker and Hotspot pages, and the removable devices and print queue cards are in. Ideas and requests are welcome as [issues](../../issues).

## Features

- **Two tabs** with Laetum Launcher's sliding accent indicator: **Controls** and **Notifications** (with an unread badge)
- **Quick-toggle tiles:** Wi-Fi, Bluetooth, Night Light, Do Not Disturb, Airplane Mode, Power Mode, Microphone, KDE Connect, Keep awake, Dark Mode, Clipboard, Color Picker, Screenshot, Hotspot and VPN, plus two **custom tiles** that run your own commands
  - Click a tile to toggle it; the › button opens more options
  - Wi-Fi, Bluetooth and Microphone (and the volume slider's ›) slide in a page inside the popup (with a short slide animation): pick and connect to Wi-Fi networks (with an inline password field), connect paired Bluetooth devices or pair a new one, choose the default sound output and input and set each app's volume (click an app's icon to mute it)
  - **Night Light** pauses and resumes on click; › has Pause for an hour, Pause until tomorrow morning, the night colour temperature (shown live while you drag) and an on/off switch
  - The other tiles' › opens the matching System Settings page
  - **Dark Mode** applies your default light or dark global theme (System Settings → Colors & Themes) if both are set, and otherwise switches the colour scheme, remembering the one you switched away from
  - **KDE Connect** shows the phone's battery on the tile and opens a page like the KDE Connect applet: each connected device's battery, ring / browse files / send files (or drop them on the device) / send clipboard, the remote keyboard field and the phone's notifications (dismiss or reply)
  - **Clipboard** opens Klipper's history, with thumbnails for pictures; click an entry to copy it again (needs the tray's Clipboard entry, which can be set to "Always hidden")
  - **Screenshot** takes a region screenshot with Spectacle (with your Spectacle settings, like the Print key); › offers full screen, active window, screen recording and opening Spectacle
  - **Hotspot** shares this computer's connection over Wi-Fi; › shows and edits the network name and password (a random password is created if none is set)
  - **VPN** connects and disconnects the VPN connections set up in the network settings (OpenVPN, WireGuard, …): with one, a click toggles it; › lists them all and warns when IPv6 traffic goes around the VPN (a common leak with OpenVPN configuration files)
  - **Color Picker** picks a colour from the screen and copies its hex code; › shows the picked colours
  - Tiles for hardware you don't have (e.g. Wi-Fi on a desktop) hide themselves
  - Choose which tiles appear and their order in the settings
- **Volume and brightness sliders**, one brightness slider per display that supports it (laptop panels and DDC/CI monitors)
- **Notifications tab:** your notification history as cards, with their action buttons, Close, notification settings, Do Not Disturb and Clear all. Notifications are grouped by app (Show more / Show fewer), file copies and downloads show their progress with Pause, Cancel and Open, and attached pictures such as a saved screenshot get a thumbnail. It uses the same history as Plasma's Notifications applet, so reading or closing a notification here does the same there
- **Now playing card** for the current MPRIS player, with previous / play-pause / next and a progress bar; click it to raise the player
- **Removable devices card** while a USB stick, SD card, external disk or disc is plugged in: free space, click to open it, eject to safely remove it
- **Print queue card** while something is printing, with a cancel button per job
- **Header** with a ring: the battery's charge, whether it's plugged in and charging, and the time left (on laptops), or, if you choose, CPU usage with the RAM in use, or GPU usage with the VRAM in use. Next to it are System Settings and Power (lock, sleep, hibernate, restart, shut down, switch user, log out). The header comes in a default and a thin height
- **Keyboard:** Ctrl+Tab to switch tabs, Esc to go back from a page or close
- **Panel indicators:** a bell while there are unread notifications (crossed out during Do Not Disturb), network, volume and battery with its percentage, in the order you choose; scroll on them to change the volume
- Uses your **colour scheme's accent colour**, like Laetum Launcher

## Requirements

- KDE Plasma 6 (written against the Plasma 6.7 sources)

Each tile and row loads on its own, so a missing component only hides that part:

| Part | Comes from |
| --- | --- |
| Wi-Fi, Airplane Mode, Hotspot, VPN, network indicator | `plasma-nm` (VPNs also need the NetworkManager plugin for their type, e.g. `NetworkManager-openvpn`) |
| Bluetooth | `bluedevil` |
| Volume, Microphone | `plasma-pa` |
| Brightness, Night Light, Power Mode, Keep awake | `powerdevil` and KWin (Power profiles also need `power-profiles-daemon` or `tuned-ppd`) |
| Battery | `plasma-workspace` |
| CPU and GPU usage in the header | `ksystemstats` (also used by Plasma's System Monitor widgets) |
| Do Not Disturb, Notifications tab, notification bell | Plasma's Notifications applet (the tray's Notifications entry; keep it enabled, see [below](#system-tray-entries-hide-dont-disable)) |
| Clipboard | Klipper (part of `plasma-workspace`; the tray's Clipboard entry must stay enabled, see [below](#system-tray-entries-hide-dont-disable)) |
| Color Picker | KWin |
| Removable devices | `plasma-workspace` and `udisks2` |
| Print queue | `print-manager` |
| KDE Connect | `kdeconnect` |

## Install

Download `laetum-control-center-<version>.plasmoid` from the [Releases](../../releases) page, then:

```bash
kpackagetool6 -t Plasma/Applet -i laetum-control-center-0.5.2.plasmoid
```

Or from a checkout of this repository:

```bash
kpackagetool6 -t Plasma/Applet -i .
```

To update an existing install, use `-u` instead of `-i`. Plasma caches QML, so after updating run `plasmashell --replace &` (or log out and back in) if you don't see your changes.

Then right-click the panel → **Add Widgets…** → **Laetum Control Center**. It works well next to the system tray; you can hide the tray entries it replaces in the tray's own settings (see below).

### System tray entries: hide, don't disable

Most of the tray entries the control center replaces can be hidden or disabled freely. Two of them must stay **enabled**, because they run parts of Plasma that the control center relies on. Set them to **Always hidden** instead of **Disabled** (right-click the tray → **Configure System Tray…** → **Entries**):

| Tray entry | What breaks when it's disabled |
| --- | --- |
| **Notifications** | Do Not Disturb (tile, switch and the crossed-out bell), notification popups, and the Notifications tab's history: the notification server lives in this entry |
| **Clipboard** | The Clipboard tile and page, and copying from the Color Picker and Hotspot pages into the clipboard history: Klipper only runs while this entry is enabled |

Because of this, keep the system tray in your panel, even if every entry in it is hidden.

To try it in a window without touching your panel:

```bash
plasmoidviewer -a local.laetum.controlcenter -l bottomedge -f horizontal
```

## Settings

Right-click the icon → **Configure Laetum Control Center…**.

![The settings dialog: panel icon, panel indicators and the tile list](docs/settings.png)

| Setting | What it does |
| --- | --- |
| Panel icon | Shown when all panel indicators are hidden or unavailable |
| Panel indicators | Which of the notification, network, volume and battery icons show on the panel, and their order; the battery percentage next to its icon; tray app icons left of them (off by default: tray apps are always in the popup) |
| Tiles | Which tiles appear, and their order |
| Show | Volume and brightness sliders, media player, removable devices, print queue |
| Tabs | Show or hide the Notifications tab |
| Header shows | Battery (on laptops; desktops show nothing there), CPU and RAM usage, GPU and VRAM usage, or nothing |
| Header height | Default or Thin |
| Header buttons | Default or Large |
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
journalctl --user -f | grep -i -E "laetum|qml"
```

This widget uses some of Plasma's **private** QML modules (the same ones the tray applets use, just as Laetum Launcher uses Kickoff's). They have no stability promise, so a Plasma update can occasionally break a tile until it is adjusted. Please open an issue with the log line if that happens.

## Roadmap

Everything from the earlier roadmap is in. Ideas and requests are welcome as [issues](../../issues).

## Credits

- The custom tiles are based on an idea from [Kontrol Center](https://github.com/ItsNotMeBro87/plasma6-kontrol-center) by ItsNotMeBro87, whose custom buttons run an ON and an OFF command.

## AI Disclosure

The majority of this project's source code was written with the help of AI tools. Because the code is largely AI-generated, it builds on the collective work of countless developers who share their knowledge openly — and it should give back in the same way. For this reason, this project is and must always remain open source.

## License

Laetum Control Center is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version (GPL-3.0-or-later). See [LICENSE](LICENSE).
