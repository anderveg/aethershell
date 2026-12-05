# AetherShell

[FR](README.md) · [EN](README.en.md) · [ES](README.es.md) · [DE](README.de.md)

Desktop environment for [Hyprland](https://hyprland.org) (QML/Qt via [Quickshell](https://quickshell.org) + Rust `as-core` backend), featuring a panel, dynamic island, control center, desktop widgets, and automatic theming.

> **Note:** Personal project under continuous evolution (`0.4.x` cycle), designed for daily use on Arch Linux and Fedora without aiming to become an industry standard.

![Configuration panel and theme profiles](docs/screenshots/config_panel.png)
![Interactive visual keyboard cheatsheet](docs/screenshots/cheatsheet.png)

---

## Features

* **Panel or Dynamic Island**: Two hot-swappable modes — classic 3-island bar or central pill (`DynamicIsland`) grouping clock, media, notifications, OSD, and a keyboard-driven expanded panel.
* **Shortcuts & Navigation**: App/command launcher (`SUPER + R`), window overview (`SUPER + G`), scratchpad (`SUPER + ,`), and interactive visual keyboard cheatsheet (`SUPER + K`).
* **Themes & Appearance**: Matugen palettes propagated to shell, GTK/Qt, and terminals, one-click full theme profiles, light/dark mode, wallpaper selectors (`SUPER + W`) and color schemes (`SUPER + C`), cursor manager, and SDDM configuration.
* **Widgets & Applets** *(non-exhaustive)*: Clock, weather, media player, system/network monitoring, tasks & quick notes, stickers, AI quotas, clipboard, Bluetooth, audio visualizer (`pwscope` / `cava`).
* **Settings Panel** (`SUPER + SHIFT + H`): Live tuning of appearance, displays, sleep (`hypridle`), autostart, keyboard, and language (`FR / EN / ES / DE`).

---

## Installation & Updates

Compatible with **Arch Linux** and **Fedora**:

```sh
mkdir -p "$HOME/.cache/quickshell" \
  && curl -fsSL -o "$HOME/.cache/quickshell/install_aethershell.sh" \
     https://raw.githubusercontent.com/anderveg/aethershell/master/install.sh \
  && bash "$HOME/.cache/quickshell/install_aethershell.sh"
```

From the repository, [`install.sh`](install.sh) supports `--deps`, `--diff`, `--deploy-only`, `--check`, and `--uninstall` (`--purge`). Personal files (`~/.config/hypr/user/`, settings, and local state) are not overwritten, and a backup is created before each deployment.

---

## Prerequisites

* [Hyprland](https://hyprland.org) `>= 0.57` (modular Lua config) & [Quickshell](https://quickshell.org) `>= 0.3.2`
* `0xProto Nerd Font` (`dev/core/install_fonts.sh`)
* `cargo` (building `as-core` on deployment)
* System dependencies listed in [`dev/dependencies.txt`](dev/dependencies.txt) (`matugen`, `wireplumber`, `NetworkManager`, etc.)

---

## Acknowledgments

AetherShell relies on building blocks and ideas from open source projects (notably [Noctalia Community Plugins](https://github.com/noctalia-dev/community-plugins)):

| Component / Idea | Author | Usage |
|---|---|---|
| [Visualizer+](https://github.com/noctalia-dev/community-plugins/tree/main/visualizerp) | **al3x** | PipeWire capture `pwscope.c` for audio wave. |
| [Agentik](https://github.com/noctalia-dev/community-plugins/tree/main/agentik) | **notfinaldev** | Non-blocking tracking of agent sessions and statuses. |
| [USB Manager](https://github.com/noctalia-dev/community-plugins/tree/main/usb-manager) | **Marco Ziliani** | Direct hardware reading via `sysfs` / `udev`. |
| [To Do](https://github.com/noctalia-dev/community-plugins/tree/main/todo) | **nightwatch75** | Decoupling applet / desktop widget for tasks. |
| [NVTOP](https://github.com/noctalia-dev/community-plugins/tree/main/nvtop) | **tordex** | System probes launched on demand. |
| [Wallpaper Depth](https://github.com/noctalia-dev/official-plugins/tree/main/wallpaper_depth) | **noctalia** | Depth masks around islands. |
| [WallpaperFx (`pocket-dots`)](https://github.com/diegoMalagrida/pocket-dots) | **diegoMalagrida** | Shader-based wallpaper transitions. |
| [Impasto](https://github.com/andreumassanet/impasto) | **andreumassanet** | Island morphing and direct widget editing. |
| **Quickshell & Hyprland** | **outfoxxed & vaxerski** | Compositor and shell foundations. |

---

## License

Distributed under the MIT license — see [`LICENSE`](LICENSE).
