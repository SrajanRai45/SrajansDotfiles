[![Watch the showcase](https://img.youtube.com/vi/57ZaPcP9p1U/maxresdefault.jpg)](https://www.youtube.com/watch?v=57ZaPcP9p1U)
<div align="center">

# Srajan's Dotfiles

### A Modular Wayland Desktop Environment Built with Hyprland, Qt/QML, and Dynamic Theming

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Compositor: Hyprland](<https://img.shields.io/badge/Compositor-Hyprland_(Lua)-00A86B.svg>)](https://hyprland.org/)
[![UI: Quickshell (Qt6/QML)](<https://img.shields.io/badge/Desktop_Shell-Quickshell_(QML)-41CD52.svg>)](https://quickshell.outfoxxed.me/)
[![Theme Engine: Pywal16](https://img.shields.io/badge/Theming-Pywal16-FF69B4.svg)](https://github.com/eylles/pywal16)
[![Shell: Fish](https://img.shields.io/badge/Shell-Fish-blue.svg)](https://fishshell.com/)

---

A high-performance, keyboard-driven Linux desktop architecture. Rather than an unstructured configuration backup, this repository is engineered as an interconnected, modular desktop ecosystem: custom **Qt/QML layer surfaces**, **Lua-driven compositor rules**, an **on-the-fly cross-application color pipeline**, and **background IPC daemons**.

</div>

---

## 🌟 Architecture & Engineering Highlights

```mermaid
flowchart TD
    subgraph UI ["Desktop Shell & Compositor"]
        HYPR["Hyprland (Lua Modules)"] <-->|IPC / Sockets| QS["Quickshell (590-line QML Shell Root)"]
        QS --> WIDGETS["Workspaces · Pipewire Audio · UPower · SystemTray · Notifier"]
    end

    subgraph Theming ["Dynamic Retheming Pipeline"]
        WP["themeSwitcher.fish\n(fzf + chafa live preview)"] --> WAL["pywal16 Engine"]
        WAL -->|Compile| GHOSTTY["Ghostty"]
        WAL -->|Compile| KITTY["Kitty"]
        WAL -->|Compile| FUZZEL["Fuzzel App Launcher"]
        WAL -->|Compile| SWAYNC["SwayNC Notification Center"]
    end

    subgraph Daemons ["Custom CLI Utilities & Daemons"]
        BAT["batteryNotify (sysfs polling daemon)"]
        WEB["create-webapp (Chromium app manifest generator)"]
        TIMER["timerNotify (async CLI countdown)"]
        ORBIT["Orbit WiFi/Bluetooth daemon"]
        VOX["voxtype push-to-talk"]
    end
```

### 1. Custom Qt6/QML Desktop Shell (`quickshell`)

A lightweight, declarative desktop shell written entirely from scratch in **590 lines of QML** using [Quickshell](https://quickshell.outfoxxed.me/):

- **Native Wayland Layer Surfaces**: Hardware-accelerated status capsules with zero Xwayland dependencies.
- **Hyprland IPC Integration**: Real-time workspace indicators and active window tracking responding to compositor events.
- **Scrolling 10-Workspace Bar**: Workspaces 1–10 are tracked, with a five-slot sliding window that follows the active workspace.
- **Hardware & Daemon Bindings**: Declarative integrations for PipeWire (audio/volume), UPower (battery levels & power states), NetworkManager, and Bluetooth services.
- **Built-in System Tray & Notification Daemon**: Custom notification popup engine ([`Notifications.qml`](quickshell/.config/quickshell/Notifications.qml)) designed with modular capsules and auto-dismiss timers.

### 2. Composition-as-Code: Modular Lua Hyprland

Instead of a monolithic `hyprland.conf`, the compositor is structured into isolated, testable Lua modules under [`hyprland/.config/hypr/conf/`](hyprland/.config/hypr/conf/):

- **`monitors.lua` & `workspaceRules.lua`**: Automated window layout assignments and Wayland layer rules.
- **`autostart.lua`**: Controlled daemon lifecycle management (portals, cliphist, wallpaper, Quickshell, Orbit, battery, voxtype integration).
- **`keybindings.lua`**: Fluid ergonomic bindings separating window management from utility scripts.

### 3. Dynamic Automated Theming Pipeline (`pywal16`)

One wallpaper selection synchronizes the visual palette across the entire desktop:

- **Interactive Terminal Selector** ([`themeSwitcher.fish`](customeBashScripts/.local/bin/themeSwitcher.fish)): Uses `fzf` combined with `chafa` to render terminal image previews directly in the shell.
- **Cross-Application Templating**: Passes the image to `pywal16`, instantaneously recompiling stylesheets and templates for:
  - **Ghostty** (`~/.cache/wal/colors-ghostty`)
  - **Kitty** (`~/.cache/wal/colors-kitty.conf`)
  - **Fuzzel** (`~/.config/wal/templates/colors-fuzzel.ini`)
  - **SwayNC** (`~/.config/wal/templates/swaync.css`)

### 4. Custom Daemons & Linux Tooling

Self-authored utility scripts located in [`customeBashScripts/.local/bin/`](customeBashScripts/.local/bin/):

- **`batteryNotify`**: Continuous sysfs monitoring with threshold-state tracking (50%, 20%, 10%, 5%) preventing notification storms. Auto-detects the battery device or honors `BATTERY_DEVICE`.
- **`create-webapp`**: Standalone bash tool to convert any web application URL into a first-class desktop citizen with custom desktop entry and icon integration.
- **`timerNotify`**: Headless timer dispatching desktop notifications over DBus upon completion.

### 5. Networking, Voice & Optional Integrations

- **Orbit** (`orbit-wifi`): GTK4 layer-shell WiFi/Bluetooth/VPN manager, started through its systemd user service and toggled with <kbd>Super</kbd>+<kbd>Shift</kbd>+<kbd>O</kbd> / <kbd>Super</kbd>+<kbd>Shift</kbd>+<kbd>P</kbd>.
- **voxtype**: Push-to-talk dictation. [`quickInstall/installVoxtype/installVoxtype.sh`](quickInstall/installVoxtype/installVoxtype.sh) installs the AUR package and writes a config that disables voxtype's internal hotkey, leaving <kbd>Super</kbd>+<kbd>Shift</kbd>+<kbd>V</kbd> in charge.
- **hyprlock**: Session locking for the power capsule and <kbd>Super</kbd>+<kbd>Ctrl</kbd>+<kbd>L</kbd>; Hypridle uses the same lock command when enabled.

---

## ⌨️ Essential Keybindings

| Keybinding                                         | Action                     | Target / Utility                       |
| -------------------------------------------------- | -------------------------- | -------------------------------------- |
| <kbd>Super</kbd> + <kbd>T</kbd>                    | Launch Terminal            | Kitty                                  |
| <kbd>Super</kbd> + <kbd>Space</kbd>                | Application Launcher       | Fuzzel                                 |
| <kbd>Super</kbd> + <kbd>H</kbd>                    | Dynamic Theme Switcher     | `themeSwitcher.fish` (`fzf` + `chafa`) |
| <kbd>Super</kbd> + <kbd>V</kbd>                    | Clipboard History          | `cliphist` + `fuzzel`                  |
| <kbd>Super</kbd> + <kbd>N</kbd>                    | Dismiss Notifications      | Quickshell IPC                         |
| <kbd>Super</kbd> + <kbd>W</kbd>                    | Launch Browser             | Zen Browser                            |
| <kbd>Super</kbd> + <kbd>E</kbd>                    | File Manager               | Nautilus                               |
| <kbd>Super</kbd> + <kbd>Return</kbd>               | Open Neovim                | Kitty + Neovim                         |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>O</kbd> | Show Orbit                 | WiFi/Bluetooth/VPN                     |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd> | Hide Orbit                 | WiFi/Bluetooth/VPN                     |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>V</kbd> | Push-to-Talk               | `voxtype record start/stop`            |
| <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>L</kbd>  | Lock Screen                | `hyprlock`                             |
| <kbd>Super</kbd> + <kbd>Q</kbd>                    | Close Window               | Active Window                          |
| <kbd>Super</kbd> + <kbd>P</kbd>                    | Pseudo-Tiling Toggle       | Hyprland Tiling                        |
| <kbd>Super</kbd> + <kbd>J</kbd>                    | Toggle Split               | Hyprland Layout                        |
| <kbd>Print</kbd>                                   | Fullscreen Screenshot      | `grim` + `wl-copy`                     |
| <kbd>Super</kbd> + <kbd>Print</kbd>                | Selected Region Screenshot | `slurp` + `grim` + `wl-copy`           |

---

## 📂 Repository Structure

All configurations follow standard [GNU Stow](https://www.gnu.org/software/stow/) conventions:

```text
.
├── install.sh            # Single entry point: packages, stow, doctor, uninstall
├── quickshell/           # Custom 590-line Qt6/QML desktop shell
├── hyprland/             # Modular Lua compositor configuration
├── pywal16/              # Templating pipeline for cross-app colors
├── customeBashScripts/   # Custom daemons (battery, theme switcher, webapp creator)
├── fuzzel/               # Dynamic-themed Wayland app launcher
├── swaync/               # Optional notification center CSS styling
├── ghostty/              # Ghostty terminal config
├── kitty/                # Kitty terminal config
├── fish/                 # Interactive shell config, functions & prompt theme
├── fastfetch/            # System fetch telemetry layout
├── animations/           # Terminal ascii & animation utilities
├── repairKit/            # Pacman mirror optimization scripts
└── quickInstall/         # Optional dependency installers (voxtype, gaming, LaTeX, ...)
```

The stowable packages are explicit in [`install.sh`](install.sh): `animations`,
`customeBashScripts`, `fastfetch`, `fish`, `fuzzel`, `ghostty`, `hyprland`,
`kitty`, `nvim`, `pywal16`, `quickshell`, `repairKit`, and `swaync`.
`quickInstall/`, `README.md`, `LICENSE`, `.env*`, and `install.sh` are never stowed.

---

## 🚀 Quick Setup & Installation

### 1. Clone the Repository

```sh
git clone https://github.com/SrajanRai45/SrajansDotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. One-Command Setup

```sh
./install.sh
```

The installer handles the whole machine:

- installs official + AUR packages through `yay`/`paru` (bootstrapping `yay-bin` when neither exists),
  GitHub-hosted AUR sources are fetched through mirrors by default (see `DOTFILES_GITHUB_MIRRORS` below) while PKGBUILD checksums are still verified,
- installs `pywal16` with `uv` and creates `.env` from `.env.example`,
- stows every package with GNU Stow, backing up conflicting files to `~/.dotfiles-backup/<timestamp>/`,
- installs the voxtype config with its internal hotkey disabled (Hyprland owns the shortcut),
- enables the Orbit, ydotool, and voxtype user services (plus NetworkManager and Bluetooth).

### 3. Verify & Finish

```sh
./install.sh doctor   # commands, stow links, fonts, services, Hyprland config errors
```

Download a voxtype speech model (skipped during setup because it is large):

```sh
voxtype setup --download --model large-v3-turbo
```

Log out and back in so Hyprland starts with the new session environment.

### Other Modes

| Command                                   | Purpose                       |
| ----------------------------------------- | ----------------------------- |
| `./install.sh packages`                   | dependencies only             |
| `./install.sh stow`                       | link configs only             |
| `./install.sh doctor`                     | diagnose an existing install  |
| `./install.sh uninstall`                  | remove only the stow symlinks |
| `./install.sh --dry-run`                  | preview any action            |
| `./install.sh --with-gaming --with-latex` | optional package groups       |

Run `./install.sh --help` for every flag. The legacy `quickInstall/setup.sh`
still works and forwards to `install.sh`. Individual installers remain under
`quickInstall/<tool>/`.

---

## ⚙️ Path Customization & Environment Variables

All configurations are sanitized with no hardcoded personal paths. You can configure private paths, private repositories, and machine-specific variables using a local `.env` file that is **automatically ignored by Git and never committed to the web**.

### 1. Setting Up Your Local `.env`

Copy the included template to `.env`:

```sh
cp .env.example .env
```

Open `.env` in your editor and configure your private paths:

```sh
# Paths to your private repositories / workspaces
PRIVATE_REPO_DIR="$HOME/Repositories/private-repo"
OBSIDIAN_VAULT_DIR="$HOME/Repositories/obsidian_notes_sync"

# Custom directories
WALLPAPERS_DIR="$HOME/Pictures/Wallpapers"
SCREENSHOTS_DIR="$HOME/Pictures/Screenshots"
```

### 2. Using Variables Across Your Environment

- **In Fish Shell (`fish`)**:
  - Automatically loaded on shell start via [`fish/.config/fish/config.fish`](fish/.config/fish/config.fish#L1-L45).
  - Access any variable as `$PRIVATE_REPO_DIR`, `$WALLPAPERS_DIR`, etc.
  - To add private shell aliases or functions without committing them, create `~/.config/fish/config.local.fish` (ignored by Git).

- **In Custom Bash Scripts (`customeBashScripts`)**:
  - Source the environment loader helper at the top of your scripts:

    ```bash
    [ -f "$HOME/.local/bin/load-env.sh" ] && . "$HOME/.local/bin/load-env.sh"
    cd "$PRIVATE_REPO_DIR"
    ```

  - Or in Fish scripts (like [`themeSwitcher.fish`](customeBashScripts/.local/bin/themeSwitcher.fish#L3-L7)), use `set -q WALLPAPERS_DIR` with a fallback.

- **In Hyprland Compositor (`hyprland`)**:
  - Modular Lua configs under [`hyprland/.config/hypr/conf/variables.lua`](hyprland/.config/hypr/conf/variables.lua#L18-L34) read environment variables via `os.getenv("PRIVATE_REPO_DIR")`.
  - For machine-specific Hyprland binds or settings, create `hyprland/.config/hypr/conf/local.lua` (ignored by Git).

### 3. Other Overrides

- **Installer Downloads**:
  - The installer routes GitHub-hosted AUR source downloads through mirrors because GitHub's release CDN is often throttled. Default: `https://gh-proxy.com https://ghfast.top`.
  - Override or disable it with an environment variable (PKGBUILD checksums are always verified):

    ```sh
    DOTFILES_GITHUB_MIRRORS="https://my-mirror.example" ./install.sh
    DOTFILES_GITHUB_MIRRORS="" ./install.sh   # always download from GitHub directly
    ```

- **Pywal Color Linking**:
  - In [`ghostty/.config/ghostty/config.ghostty`](ghostty/.config/ghostty/config.ghostty#L29-L33): uncomment `config-file = ~/.cache/wal/colors-ghostty`
  - In [`kitty/.config/kitty/kitty.conf`](kitty/.config/kitty/kitty.conf#L39-L43): uncomment `include ~/.cache/wal/colors-kitty.conf`
- **Shell Tool Aliases**:
  - In [`fish/.config/fish/config.fish`](fish/.config/fish/config.fish): uncomment aliases for tools you have installed (`eza`, `zellij`, `taskwarrior-tui`, `ryzenadj`).

---

## 📄 License

This repository is distributed under the [MIT License](LICENSE). Feel free to adapt, modify, and build upon any part of the configurations, QML code, or scripts.
