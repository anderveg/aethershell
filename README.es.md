# AetherShell

[FR](README.md) · [EN](README.en.md) · [ES](README.es.md) · [DE](README.de.md)

Entorno de escritorio para [Hyprland](https://hyprland.org) (QML/Qt mediante [Quickshell](https://quickshell.org) + backend Rust `as-core`), que incluye barra, isla dinámica, paneles, widgets de escritorio y tematización automática.

> **Nota:** Proyecto personal en evolución continua (ciclo `0.4.x`), diseñado para uso diario en Arch Linux y Fedora sin pretender convertirse en un estándar.

![Panel de configuración y perfiles de tema](docs/screenshots/config_panel.png)
![Cheatsheet de teclado visual interactivo](docs/screenshots/cheatsheet.png)

---

## Qué ofrece

* **Barra o Isla dinámica**: dos modos intercambiables en caliente: barra clásica de 3 islas o píldora central (`DynamicIsland`) que agrupa hora, multimedia, notificaciones, OSD y un panel extendido controlable por teclado.
* **Atajos y navegación**: lanzador de aplicaciones/comandos (`SUPER + R`), vista general de ventanas (`SUPER + G`), scratchpad (`SUPER + ,`) y cheatsheet en teclado visual interactivo (`SUPER + K`).
* **Temas y apariencia**: paletas Matugen propagadas al shell, GTK/Qt y terminales, perfiles de tema completos en un clic, modo claro/oscuro, selectores de fondo de pantalla (`SUPER + W`) y esquemas de color (`SUPER + C`), gestor de cursores y configuración de SDDM.
* **Widgets y Applets** *(no exhaustivo)*: reloj, clima, reproductor multimedia, monitorización de sistema/red, tareas y notas rápidas, pegatinas, cuotas de IA, portapapeles, Bluetooth, visualizador de audio (`pwscope` / `cava`).
* **Panel de ajustes** (`SUPER + SHIFT + H`): ajuste en caliente de apariencia, pantallas, suspensión (`hypridle`), inicio automático, teclado e idioma (`FR / EN / ES / DE`).

---

## Instalar y Actualizar

Compatible con **Arch Linux** y **Fedora**:

```sh
mkdir -p "$HOME/.cache/quickshell" \
  && curl -fsSL -o "$HOME/.cache/quickshell/install_aethershell.sh" \
     https://raw.githubusercontent.com/anderveg/aethershell/master/install.sh \
  && bash "$HOME/.cache/quickshell/install_aethershell.sh"
```

Desde el repositorio, [`install.sh`](install.sh) admite `--deps`, `--diff`, `--deploy-only`, `--check` y `--uninstall` (`--purge`). Los archivos personales (`~/.config/hypr/user/`, ajustes y estado local) no se sobrescriben y se crea una copia de seguridad antes de cada despliegue.

---

## Requisitos previos

* [Hyprland](https://hyprland.org) `>= 0.57` (configuración modular en Lua) y [Quickshell](https://quickshell.org) `>= 0.3.2`
* `0xProto Nerd Font` (`dev/core/install_fonts.sh`)
* `cargo` (compilación de `as-core` en el despliegue)
* Dependencias del sistema listadas en [`dev/dependencies.txt`](dev/dependencies.txt) (`matugen`, `wireplumber`, `NetworkManager`, etc.)

---

## Agradecimientos

AetherShell se basa en componentes e ideas de proyectos de código abierto (en particular, [Noctalia Community Plugins](https://github.com/noctalia-dev/community-plugins)):

| Componente / Idea | Autor | Uso |
|---|---|---|
| [Visualizer+](https://github.com/noctalia-dev/community-plugins/tree/main/visualizerp) | **al3x** | Captura PipeWire `pwscope.c` para la onda de audio. |
| [Agentik](https://github.com/noctalia-dev/community-plugins/tree/main/agentik) | **notfinaldev** | Seguimiento no bloqueante de sesiones y estados de agentes. |
| [USB Manager](https://github.com/noctalia-dev/community-plugins/tree/main/usb-manager) | **Marco Ziliani** | Lectura directa de hardware mediante `sysfs` / `udev`. |
| [To Do](https://github.com/noctalia-dev/community-plugins/tree/main/todo) | **nightwatch75** | Desacoplamiento de applet / widget de escritorio para tareas. |
| [NVTOP](https://github.com/noctalia-dev/community-plugins/tree/main/nvtop) | **tordex** | Sondas de sistema lanzadas bajo demanda. |
| [Wallpaper Depth](https://github.com/noctalia-dev/official-plugins/tree/main/wallpaper_depth) | **noctalia** | Máscaras de profundidad alrededor de las islas. |
| [WallpaperFx (`pocket-dots`)](https://github.com/diegoMalagrida/pocket-dots) | **diegoMalagrida** | Transiciones de fondo de pantalla basadas en shader. |
| [Impasto](https://github.com/andreumassanet/impasto) | **andreumassanet** | Morfismo de la isla y edición directa de widgets. |
| **Quickshell & Hyprland** | **outfoxxed & vaxerski** | Bases del compositor y del shell. |

---

## Licencia

Distribuido bajo la licencia MIT — ver [`LICENSE`](LICENSE).
