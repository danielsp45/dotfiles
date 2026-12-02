# Quick Settings panel

A GNOME-style quick-settings dropdown for the Quickshell bar. Click the status
cluster (volume · network · battery) on the right of the bar to open it, or:

```sh
qs ipc call quickSettings toggle
```

(bind that to a key in Hyprland if you like).

## Layout

- **Header** — battery pill (laptops) and optional settings gear. Lock, the
  power menu and the per-device idle timeouts (lock, screen off, sleep) live in the NixOS
  menu (`SystemInfoPanel.qml`, top-left of the bar).
- **Wired banner** — when an Ethernet device is connected, a non-toggle
  "Wired / <connection>" row appears above the grid (the Wi-Fi tile stays put);
  tapping it opens network settings. Hidden when nothing is plugged in.
- **Toggle grid** — Wi-Fi, Bluetooth, and Tailscale (chevron opens a sliding
  sub-panel — networks/devices for Wi-Fi/Bluetooth; connect toggle, accounts,
  exit nodes, and peers for Tailscale), Dark Style, Night Light, Power Saver,
  LocalSend (starts/stops `localsend_app` in the background for receiving).
- **Sliders** — volume (click the icon to mute) and brightness.
- **Media** — MPRIS controls, shown only when a player is active.

## Data sources

Native Quickshell singletons (no polling): `Quickshell.Networking` (Wi-Fi),
`Quickshell.Bluetooth` (BlueZ), `Quickshell.Services.Pipewire` (audio),
`Quickshell.Services.Mpris` (media). Brightness and power-profiles use the small
Process-backed `BrightnessService` / `PowerProfileService`. Tailscale uses the
Process-backed `TailscaleService` (polls the `tailscale` CLI; parsing lives in
`TailscaleModel.js`).

## Optional dependencies (features hide themselves if missing)

| Tool | Powers | If missing |
| --- | --- | --- |
| `brightnessctl` (+ `/sys/class/backlight`) | Brightness slider | slider hidden |
| `powerprofilesctl` | Power Saver toggle | tile hidden |
| `nm-connection-editor` | "Wi-Fi Settings" button | button opens nothing |
| `blueman-manager` | "Bluetooth Settings" button | button opens nothing |
| `toggle-hyprsunset` script | Night Light toggle | no-op |
| `localsend_app` | LocalSend toggle | toggle does nothing |
| `tailscale` | Tailscale tile + sub-panel | tile shows "Not installed" |
| `wl-copy` (wl-clipboard) | Copy peer IP/name/DNS | copy actions no-op |
| `xdg-open` | Opening the Tailscale login URL | login can't open browser |
| `pkexec` | "Authorize Tailscale operator" | authorization prompt fails |
| Symbols Nerd Font | all icons | tofu glyphs |

To enable the header gear,
set `UserHeader.settingsCommand` (no `gnome-control-center` is installed here).

## Theming

`Theme.qml` is a singleton palette; `Theme.darkMode` follows `DarkMode.qml`, which
owns the system dark style (dconf `gtk-theme` + `color-scheme`). The Dark Style
tile toggles it, and auto mode switches to dark at sunset and light at sunrise
using the weather location (or IP geolocation). A manual toggle holds until the
next sunrise/sunset.
