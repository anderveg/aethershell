# AetherShell

[FR](README.md) · [EN](README.en.md) · [ES](README.es.md) · [DE](README.de.md)

Environnement de bureau pour [Hyprland](https://hyprland.org) (QML/Qt via [Quickshell](https://quickshell.org) + backend Rust `as-core`), regroupant barre, îlot dynamique, panneaux, widgets de bureau et thémage automatique.

> **Note :** Projet personnel en évolution continue (cycle `0.4.x`), conçu pour un usage personnel quotidien sur Arch Linux et Fedora sans la prétention de devenir un standard.

![Panneau de configuration et profils de thème](docs/screenshots/config_panel.png)
![Cheatsheet clavier visuel interactif](docs/screenshots/cheatsheet.png)

---

## Ce qu'il propose

* **Barre ou Îlot dynamique** : deux modes interchangeables à chaud — barre classique en 3 îlots ou pilule centrale (`DynamicIsland`) regroupant heure, média, notifications, OSD et panneau étendu pilotable au clavier.
* **Raccourcis & Navigation** : lanceur d'applications/commandes (`SUPER + R`), vue d'ensemble des fenêtres (`SUPER + G`), scratchpad (`SUPER + ,`) et cheatsheet en clavier visuel interactif (`SUPER + K`).
* **Thèmes & Apparence** : palettes Matugen propagées vers le shell, GTK/Qt et les terminaux, profils de thème complets en un clic, mode clair/sombre, sélecteurs de fonds d'écran (`SUPER + W`) et jeux de couleurs (`SUPER + C`), gestionnaire de curseurs et configuration SDDM.
* **Widgets & Applets** *(non exhaustif)* : horloge, météo, lecteur média, monitoring système/réseau, tâches & notes rapides, stickers, quotas IA, presse-papiers, Bluetooth, visualiseur audio (`pwscope` / `cava`).
* **Panneau de réglages** (`SUPER + SHIFT + H`) : ajustement à chaud de l'apparence, des écrans, de la veille (`hypridle`), du démarrage automatique, du clavier et de la langue (`FR / EN / ES / DE`).

---

## Installation & Mise à jour

Compatible **Arch Linux** et **Fedora** :

```sh
mkdir -p "$HOME/.cache/quickshell" \
  && curl -fsSL -o "$HOME/.cache/quickshell/install_aethershell.sh" \
     https://raw.githubusercontent.com/anderveg/aethershell/master/install.sh \
  && bash "$HOME/.cache/quickshell/install_aethershell.sh"
```

Depuis le dépôt, [`install.sh`](install.sh) accepte notamment `--deps`, `--diff`, `--deploy-only`, `--check` et `--uninstall` (`--purge`). Les fichiers personnels (`~/.config/hypr/user/`, réglages et états locaux) ne sont pas écrasés et une sauvegarde est créée avant chaque déploiement.

---

## Prérequis

* [Hyprland](https://hyprland.org) `>= 0.57` (config modulaire Lua) & [Quickshell](https://quickshell.org) `>= 0.3.2`
* `0xProto Nerd Font` (`dev/core/install_fonts.sh`)
* `cargo` (compilation de `as-core` au déploiement)
* Dépendances système listées dans [`dev/dependencies.txt`](dev/dependencies.txt) (`matugen`, `wireplumber`, `NetworkManager`, etc.)

---

## Remerciements

AetherShell s'appuie sur des briques et idées issues de projets open source (notamment [Noctalia Community Plugins](https://github.com/noctalia-dev/community-plugins)) :

| Composant / Idée | Auteur | Usage |
|---|---|---|
| [Visualizer+](https://github.com/noctalia-dev/community-plugins/tree/main/visualizerp) | **al3x** | Capture PipeWire `pwscope.c` pour l'onde audio. |
| [Agentik](https://github.com/noctalia-dev/community-plugins/tree/main/agentik) | **notfinaldev** | Suivi non bloquant des sessions et statuts d'agents. |
| [USB Manager](https://github.com/noctalia-dev/community-plugins/tree/main/usb-manager) | **Marco Ziliani** | Lecture matérielle directe via `sysfs` / `udev`. |
| [To Do](https://github.com/noctalia-dev/community-plugins/tree/main/todo) | **nightwatch75** | Découplage applet / widget de bureau pour les tâches. |
| [NVTOP](https://github.com/noctalia-dev/community-plugins/tree/main/nvtop) | **tordex** | Sondes système lancées à la demande. |
| [Wallpaper Depth](https://github.com/noctalia-dev/official-plugins/tree/main/wallpaper_depth) | **noctalia** | Masques de profondeur autour des îlots. |
| [WallpaperFx (`pocket-dots`)](https://github.com/diegoMalagrida/pocket-dots) | **diegoMalagrida** | Transitions de fond d'écran par shader. |
| [Impasto](https://github.com/andreumassanet/impasto) | **andreumassanet** | Morphing de l'îlot et édition directe des widgets. |
| **Quickshell & Hyprland** | **outfoxxed & vaxerski** | Fondations du compositeur et du shell. |

---

## Licence

Distribué sous licence MIT — voir [`LICENSE`](LICENSE).
