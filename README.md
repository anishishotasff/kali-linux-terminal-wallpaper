<div align="center">

# 🖼️ wallpaper

**A terminal wallpaper manager built for Kali Linux**

Set, rotate, and restore your desktop background entirely from the command line — no GUI, no root, no fuss.

[![Platform](https://img.shields.io/badge/platform-Kali%20Linux-557C94?style=flat-square&logo=kalilinux&logoColor=white)](https://www.kali.org/)
[![Shell](https://img.shields.io/badge/shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Desktop](https://img.shields.io/badge/desktop-XFCE%20%7C%20GNOME-blue?style=flat-square)](#desktop-support)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)

</div>

---

## What it does

`wallpaper` is a single Bash script that manages your desktop background from the terminal. It automatically detects whether you're running XFCE or GNOME and uses the right backend — no configuration needed to get started.

```bash
wallpaper set ~/Pictures/kali-dragon.png
wallpaper random ~/Pictures/Wallpapers --interval 15
wallpaper current
wallpaper stop
```

---

## Features

- 🖼️ **Set any image** — PNG, JPG, JPEG, or WebP, with format validation before applying
- 🎲 **Random rotation** — picks a random image from a folder; run on a timer in the background
- 🖥️ **Auto-detects your desktop** — XFCE, GNOME, or falls back to `feh`
- 🔁 **Restore on login** — saves the last wallpaper and reapplies it at startup
- 📐 **5 scaling modes** — fill, fit, stretch, center, tile — mapped correctly per desktop
- 🔍 **Resolution check** — warns if an image is smaller than your screen (needs `imagemagick`)
- 🗂️ **Gallery view** — lists images in a folder with their resolutions
- 🧪 **59 bats tests** — covers argument parsing, DE detection, style mapping, and more
- 🔧 **Tab completion** — bash completion included for all subcommands and flags
- 🚫 **No root required** — installs entirely into `~/.local/bin/`

---

## Desktop support

| Desktop | Backend | Notes |
|---|---|---|
| XFCE | `xfconf-query` | Updates all monitors and workspaces |
| GNOME | `gsettings` | Sets both light and dark wallpapers |
| Any / fallback | `feh` | Used when neither XFCE nor GNOME is detected |

Detection uses `XDG_CURRENT_DESKTOP` first, then checks running processes.

---

## Requirements

| Tool | Required | Install |
|---|---|---|
| `bash` ≥ 4.0 | ✅ | pre-installed on Kali |
| `xrandr` | ✅ | `sudo apt install x11-xserver-utils` |
| `xfconf-query` | XFCE only | `sudo apt install xfce4-utils` |
| `gsettings` | GNOME only | `sudo apt install libglib2.0-bin` |
| `feh` | fallback | `sudo apt install feh` |
| `identify` | optional | `sudo apt install imagemagick` — for resolution checking |

You need at least one of `xfconf-query`, `gsettings`, or `feh`. The installer checks all of them and offers to install missing ones.

---

## Installation

```bash
git clone https://github.com/anishishotasff/kali-linux-terminal-wallpaper.git
cd kali-linux-terminal-wallpaper
bash install.sh
source ~/.bashrc
```

The installer:
1. Copies `wallpaper` to `~/.local/bin/` and makes it executable
2. Adds `~/.local/bin` to your `PATH` in `~/.bashrc` if missing
3. Checks dependencies and offers to `sudo apt install` any that are missing
4. Writes a default config to `~/.config/wallpaper/config`
5. Installs bash tab-completion

> `sudo` is only used if you choose to install missing apt packages. The script itself installs to your home directory without root.

### Manual install

```bash
cp wallpaper ~/.local/bin/
chmod +x ~/.local/bin/wallpaper
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

---

## Usage

### Set a wallpaper

```bash
wallpaper set ~/Pictures/beach.png
wallpaper set ~/Pictures/mountain.jpg --style fit
wallpaper set ~/Pictures/pattern.png  --style tile
```

**Scaling modes:**

| Mode | Behaviour |
|---|---|
| `fill` | Zoom to fill — edges cropped if needed **(default)** |
| `fit` | Scale to fit inside screen — letterboxed |
| `stretch` | Stretch to exact screen size — ignores aspect ratio |
| `center` | Original size, centred on a solid background |
| `tile` | Repeat to fill the screen |

---

### Random wallpaper

Pick one image at random:

```bash
wallpaper random ~/Pictures/Wallpapers
```

Rotate every N minutes in the background:

```bash
wallpaper random ~/Pictures/Wallpapers --interval 10
```

---

### Stop rotation

```bash
wallpaper stop
```

Kills the background process and removes the PID file at `~/.cache/wallpaper-rotation.pid`.

---

### Check the current wallpaper

```bash
wallpaper current
```

Queries XFCE or GNOME directly. Falls back to the saved state file if the desktop can't be queried.

---

### Restore on login

Reapply the last saved wallpaper:

```bash
wallpaper restore
```

Register it as a login autostart entry automatically:

```bash
wallpaper autostart
```

This writes `~/.config/autostart/wallpaper-restore.desktop`, which XFCE Session Manager and GNOME both pick up.

#### Autostart the rotation instead

If you want the rotation daemon to restart on login rather than a single image:

```bash
# Create a startup script
cat > ~/.local/bin/wallpaper-startup.sh << 'EOF'
#!/usr/bin/env bash
wallpaper random ~/Pictures/Wallpapers --interval 15
EOF
chmod +x ~/.local/bin/wallpaper-startup.sh

# Register it as an autostart entry
cat > ~/.config/autostart/wallpaper-rotation.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=Wallpaper Rotation
Exec=/home/kali/.local/bin/wallpaper-startup.sh
X-GNOME-Autostart-enabled=true
Hidden=false
NoDisplay=false
EOF
```

---

### Gallery

List all images in a directory with their resolutions:

```bash
wallpaper gallery ~/Pictures/Wallpapers
```

---

### Dry run

Preview every command that would run, without executing anything:

```bash
wallpaper set ~/Pictures/beach.png --dry-run
wallpaper random ~/Pictures/Wallpapers --interval 10 --dry-run
```

`--dry-run` works anywhere on the command line.

---

### Help

```bash
wallpaper --help
wallpaper set --help
wallpaper random --help
wallpaper gallery --help
```

---

## Configuration

The config file is at `~/.config/wallpaper/config`. Generate it with:

```bash
wallpaper config
```

```bash
# ~/.config/wallpaper/config

# Default directory for 'wallpaper random' (leave empty to require explicit arg)
DEFAULT_DIR=/home/kali/Pictures/Wallpapers

# Default scaling mode: fill | fit | stretch | center | tile
DEFAULT_STYLE=fill

# Default rotation interval in minutes
INTERVAL=30
```

All three keys are optional — any missing key falls back to the built-in default.

---

## Project structure

```
kali-linux-terminal-wallpaper/
├── wallpaper                   # main script (~560 lines, pure Bash)
├── install.sh                  # user-space installer
├── config.example              # annotated config reference
├── .gitattributes              # enforces LF line endings for Linux
├── completions/
│   └── wallpaper.bash          # bash tab-completion
├── tests/
│   └── wallpaper.bats          # 59-test bats-core suite
└── README.md
```

---

## Tests

Install bats-core:

```bash
# From apt
sudo apt install bats

# Or latest from source
git clone https://github.com/bats-core/bats-core.git /tmp/bats-core
sudo /tmp/bats-core/install.sh /usr/local
```

Run the suite:

```bash
bats tests/wallpaper.bats
```

**59 tests across 6 sections:**

| Section | What's covered |
|---|---|
| Argument parser | All subcommands, flags, missing args, bad values |
| DE detection | `XDG_CURRENT_DESKTOP` variants, case sensitivity, process fallback |
| Style mapping | All 5 modes for XFCE (int) and GNOME (string), invalid input |
| Image validation | Accept PNG/JPG/JPEG/WebP, reject GIF/BMP/missing files |
| Random picker | Valid output, correct extension, empty directory error |
| State file | Save/load roundtrip, missing style default, absent file error |

Tests run in an isolated `$HOME` tmpdir — your real `~/.config` and `~/.cache` are never touched. No backend tools (`xfconf-query`, `gsettings`, `feh`) are called.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `wallpaper: command not found` | Run `source ~/.bashrc` or open a new terminal |
| `'xfconf-query' not found` | `sudo apt install xfce4-utils` |
| `'gsettings' not found` | `sudo apt install libglib2.0-bin` |
| `'feh' not found` | `sudo apt install feh` |
| Wallpaper set but desktop unchanged | Run `xfdesktop --reload` or log out and back in |
| Rotation stops after logout | Re-run `wallpaper random <dir> --interval N` or use the autostart approach above |
| Resolution warning on a valid image | Install `imagemagick`: `sudo apt install imagemagick` |

---

## Limitations

- **X11 only.** Wayland sessions (`sway`, `hyprland`) are detected as unknown and fall back to `feh`, which won't work on Wayland. Wayland backend support (`swaybg`, `swww`) is a planned future addition.
- **Extension-based validation.** Image format is checked by file extension, not magic bytes. A renamed file with a `.png` extension will pass validation but may fail to render.
- **XFCE fresh sessions.** If no wallpaper has ever been set via XFCE's desktop manager, no `xfconf` properties exist yet. The script builds paths using `xrandr` monitor names targeting `screen0`. Non-default screen numbers are not covered.
- **KDE Plasma** falls through to `feh`. Native `plasma-apply-wallpaperimage` is not implemented.
- **Multi-screen span** (`--style span`) is not wired up. XFCE supports style `6` (Spanned) but it needs coordinate mapping across monitors.

---

<div align="center">

Made for Kali Linux · X11 · XFCE & GNOME · Pure Bash

</div>
