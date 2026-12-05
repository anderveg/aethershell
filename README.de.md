# AetherShell

[FR](README.md) · [EN](README.en.md) · [ES](README.es.md) · [DE](README.de.md)

Desktop-Umgebung für [Hyprland](https://hyprland.org) (QML/Qt über [Quickshell](https://quickshell.org) + Rust-Backend `as-core`), bestehend aus Leiste, dynamischer Insel, Bedienpanel, Desktop-Widgets und automatischer Themengestaltung.

> **Hinweis:** Persönliches Projekt in fortlaufender Entwicklung (`0.4.x`-Zyklus), entworfen für den täglichen Einsatz unter Arch Linux und Fedora ohne den Anspruch, ein Industriestandard zu werden.

![Konfigurationspanel und Themeprofile](docs/screenshots/config_panel.png)
![Interaktive visuelle Tastatur-Tastenkombinationen (Cheatsheet)](docs/screenshots/cheatsheet.png)

---

## Funktionen

* **Leiste oder Dynamische Insel**: Zwei im laufenden Betrieb umschaltbare Modi — klassische 3-Insel-Leiste oder zentrale Pille (`DynamicIsland`) mit Uhrzeit, Medien, Benachrichtigungen, OSD und einem über die Tastatur steuerbaren erweiterten Panel.
* **Tastenkombinationen & Navigation**: App-/Befehlsstarter (`SUPER + R`), Fensterübersicht (`SUPER + G`), Scratchpad (`SUPER + ,`) und interaktives visuelles Cheatsheet (`SUPER + K`).
* **Themen & Erscheinungsbild**: Matugen-Farbpaletten übertragen auf Shell, GTK/Qt und Terminals, vollständige Themeprofile mit einem Klick, Hell-/Dunkelmodus, Hintergrundbild-Auswahl (`SUPER + W`) und Farbschemata (`SUPER + C`), Cursor-Manager und SDDM-Konfiguration.
* **Widgets & Applets** *(nicht erschöpfend)*: Uhr, Wetter, Medienwiedergabe, System-/Netzwerküberwachung, Aufgaben & Schnellnotizen, Sticker, KI-Kontingente, Zwischenablage, Bluetooth, Audio-Visualisierer (`pwscope` / `cava`).
* **Einstellungs-Panel** (`SUPER + SHIFT + H`): Live-Anpassung von Aussehen, Bildschirmen, Ruhemodus (`hypridle`), Autostart, Tastatur und Sprache (`FR / EN / ES / DE`).

---

## Installation & Aktualisierung

Kompatibel mit **Arch Linux** und **Fedora**:

```sh
mkdir -p "$HOME/.cache/quickshell" \
  && curl -fsSL -o "$HOME/.cache/quickshell/install_aethershell.sh" \
     https://raw.githubusercontent.com/anderveg/aethershell/master/install.sh \
  && bash "$HOME/.cache/quickshell/install_aethershell.sh"
```

Aus dem Repository heraus unterstützt [`install.sh`](install.sh) unter anderem `--deps`, `--diff`, `--deploy-only`, `--check` und `--uninstall` (`--purge`). Persönliche Dateien (`~/.config/hypr/user/`, Einstellungen und lokaler Status) werden nicht überschrieben, und vor jeder Bereitstellung wird ein Backup erstellt.

---

## Voraussetzungen

* [Hyprland](https://hyprland.org) `>= 0.57` (modulare Lua-Konfiguration) & [Quickshell](https://quickshell.org) `>= 0.3.2`
* `0xProto Nerd Font` (`dev/core/install_fonts.sh`)
* `cargo` (Kompilierung von `as-core` bei der Bereitstellung)
* Systemabhängigkeiten aufgelistet in [`dev/dependencies.txt`](dev/dependencies.txt) (`matugen`, `wireplumber`, `NetworkManager` usw.)

---

## Danksagungen

AetherShell baut auf Bausteinen und Ideen von Open-Source-Projekten auf (insbesondere [Noctalia Community Plugins](https://github.com/noctalia-dev/community-plugins)):

| Komponente / Idee | Autor | Verwendung |
|---|---|---|
| [Visualizer+](https://github.com/noctalia-dev/community-plugins/tree/main/visualizerp) | **al3x** | PipeWire-Erfassung `pwscope.c` für die Audiowelle. |
| [Agentik](https://github.com/noctalia-dev/community-plugins/tree/main/agentik) | **notfinaldev** | Nicht-blockierende Verfolgung von Agentensitzungen und -status. |
| [USB Manager](https://github.com/noctalia-dev/community-plugins/tree/main/usb-manager) | **Marco Ziliani** | Direktes Hardware-Lesen über `sysfs` / `udev`. |
| [To Do](https://github.com/noctalia-dev/community-plugins/tree/main/todo) | **nightwatch75** | Entkopplung von Applet / Desktop-Widget für Aufgaben. |
| [NVTOP](https://github.com/noctalia-dev/community-plugins/tree/main/nvtop) | **tordex** | Bei Bedarf gestartete System-Probes. |
| [Wallpaper Depth](https://github.com/noctalia-dev/official-plugins/tree/main/wallpaper_depth) | **noctalia** | Tiefenmasken um Inseln herum. |
| [WallpaperFx (`pocket-dots`)](https://github.com/diegoMalagrida/pocket-dots) | **diegoMalagrida** | Shader-basierte Hintergrundbild-Übergänge. |
| [Impasto](https://github.com/andreumassanet/impasto) | **andreumassanet** | Insel-Morphing und direkte Widget-Bearbeitung. |
| **Quickshell & Hyprland** | **outfoxxed & vaxerski** | Grundlagen des Compositors und der Shell. |

---

## Lizenz

Vertrieben unter der MIT-Lizenz — siehe [`LICENSE`](LICENSE).
