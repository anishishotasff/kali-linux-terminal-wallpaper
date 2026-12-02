# wallpaper

A terminal wallpaper manager for Kali Linux, supporting XFCE, GNOME, and a `feh` fallback.  Set a specific image, rotate randomly on a timer, query the current wallpaper, and restore it on login — all from the command line without root access.

---

## Project layout

```
wallpaper-tool/
├── wallpaper              # main executable (Bash)
├── install.sh             # installs into ~/.local/bin/
├── config.example         # annotated example config file
├── completions/
│   └── wallpaper.bash     # bash tab-completion
├── tests/
│   └── wallpaper.bats     # bats-core test suite
└── README.md
```

---

## Requirements

| Tool | Purpose | Install |
|---|---|---|
| `bash` ≥ 4.0 | runtime | pre-installed |
| `xrandr` | monitor detection | `sudo apt install x11-xserver-utils` |
| `xfconf-query` | XFCE backend | `sudo apt install xfce4-utils` |
| `gsettings` | GNOME backend | `sudo apt install libglib2.0-bin` |
| `feh` | fallback backend | `sudo apt install feh` |
| `identify` _(optional)_ | resolution check | `sudo apt install imagemagick` |

You need **at least one** of `xfconf-query`, `gsettings`, or `feh` for the tool to work.  `install.sh` checks all of these and offers to install them for you.

---

## Installation

```bash
git clone <repo-url> wallpaper-tool
cd wallpaper-tool
bash install.sh
```

`install.sh` does the following without root:

1. Copies `wallpaper` to `~/.local/bin/wallpaper` and makes it executable.
2. Adds `~/.local/bin` to your `PATH` in `~/.bashrc` if it is not already there.
3. Checks for optional dependencies and offers to `sudo apt install` the missing ones.
4. Writes a default config to `~/.config/wallpaper/config` (safe to run more than once).
5. Installs bash tab-completion to `~/.local/share/bash-completion/completions/wallpaper`.

After installation, open a new terminal or run `source ~/.bashrc`.

### Manual install

```bash
cp wallpaper ~/.local/bin/
chmod +x ~/.local/bin/wallpaper
export PATH="$HOME/.local/bin:$PATH"   # add to ~/.bashrc to make permanent
```

---

## Usage

### Set a wallpaper

```bash
wallpaper set ~/Pictures/beach.png
wallpaper set ~/Pictures/mountain.jpg --style fit
wallpaper set ~/Pictures/pattern.png  --style tile
```

**Supported image formats:** PNG, JPG / JPEG, WebP.

**Scaling modes:**

| Mode | Description |
|---|---|
| `fill` | Zoom to fill the screen; edges may be cropped (default) |
| `fit` | Scale to fit inside the screen; letterboxes if needed |
| `stretch` | Stretch to exact screen dimensions; ignores aspect ratio |
| `center` | Show at original size, centred on the desktop |
| `tile` | Repeat the image to fill the screen |

### Random wallpaper

Pick one random image from a directory:

```bash
wallpaper random ~/Pictures/Wallpapers
wallpaper random ~/Pictures/Wallpapers --style fit
```

Rotate automatically every N minutes (runs in the background):

```bash
wallpaper random ~/Pictures/Wallpapers --interval 15
```

### Stop rotation

```bash
wallpaper stop
```

This kills the background rotation process and removes the PID file at `~/.cache/wallpaper-rotation.pid`.

### Current wallpaper

```bash
wallpaper current
```

Queries the desktop environment directly (XFCE: `xfconf-query`; GNOME: `gsettings`).  Falls back to the saved state file if the desktop cannot be queried.

### Restore on login

Reapply the last saved wallpaper manually:

```bash
wallpaper restore
```

Add automatic restore at login:

```bash
wallpaper autostart
```

This creates `~/.config/autostart/wallpaper-restore.desktop`, which both XFCE Session Manager and GNOME honour.

### Gallery

List all images in a directory with their resolution:

```bash
wallpaper gallery ~/Pictures/Wallpapers
```

Images smaller than the connected screen resolution are flagged with a warning.

### Dry run

Preview the commands that would be executed without running them:

```bash
wallpaper set ~/Pictures/beach.png --dry-run
wallpaper random ~/Pictures/Wallpapers --interval 10 --dry-run
```

The `--dry-run` flag can appear anywhere on the command line.

### Help

```bash
wallpaper --help
wallpaper set --help
wallpaper random --help
wallpaper gallery --help
```

---

## Configuration

The config file lives at `~/.config/wallpaper/config`.  Create it with defaults by running:

```bash
wallpaper config
```

### Format

```bash
# Lines beginning with '#' are comments.
# Inline comments (KEY=value  # note) are supported.

# Default directory for 'wallpaper random'
DEFAULT_DIR=/home/kali/Pictures/Wallpapers

# Default scaling mode (fill | fit | stretch | center | tile)
DEFAULT_STYLE=fill

# Default rotation interval in minutes
INTERVAL=30
```

All three keys are optional.  Any key not present falls back to the built-in default shown above.

---

## Autostart (rotation on login)

If you want the **rotation** to restart after a reboot rather than a single image restore:

1. Create a small wrapper script, e.g. `~/.local/bin/wallpaper-startup.sh`:

   ```bash
   #!/usr/bin/env bash
   wallpaper random ~/Pictures/Wallpapers --interval 15
   ```

2. Make it executable: `chmod +x ~/.local/bin/wallpaper-startup.sh`

3. Add it to XFCE Session and Startup:
   - Open **XFCE Application Menu → Settings → Session and Startup → Application Autostart**
   - Click **Add**, set the command to `~/.local/bin/wallpaper-startup.sh`

   Or create a `.desktop` file manually:

   ```ini
   # ~/.config/autostart/wallpaper-rotation.desktop
   [Desktop Entry]
   Type=Application
   Name=Wallpaper Rotation
   Exec=/home/kali/.local/bin/wallpaper-startup.sh
   X-GNOME-Autostart-enabled=true
   Hidden=false
   NoDisplay=false
   ```

---

## Running the tests

Install [bats-core](https://bats-core.readthedocs.io/):

```bash
# Option A — from apt (older version, still works)
sudo apt install bats

# Option B — latest from source (recommended)
git clone https://github.com/bats-core/bats-core.git /tmp/bats-core
sudo /tmp/bats-core/install.sh /usr/local
```

Run the full suite:

```bash
bats tests/wallpaper.bats
```

Run a specific test:

```bash
bats --filter "set requires a path" tests/wallpaper.bats
```

Run with TAP output (for CI):

```bash
bats --tap tests/wallpaper.bats
```

The test suite covers:

- Argument parser (all subcommands, flags, edge cases)
- Desktop environment detection logic (all `XDG_CURRENT_DESKTOP` variants)
- XFCE / GNOME style mapping functions
- Image extension validation
- Random image picker
- State file read/write

The tests do **not** call `xfconf-query`, `gsettings`, or `feh` — they mock or bypass the backend so the suite runs on any machine including CI.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| `'xfconf-query' not found` | `sudo apt install xfce4-utils` |
| `'gsettings' not found` | `sudo apt install libglib2.0-bin` |
| `'feh' not found` | `sudo apt install feh` |
| `wallpaper: command not found` | Ensure `~/.local/bin` is on `PATH`; run `source ~/.bashrc` |
| Wallpaper set but not visible | Log out and back in, or run `xfdesktop --reload` |
| Rotation keeps stopping | Check `~/.cache/wallpaper-rotation.pid`; the background shell may have been killed by the session manager |
| Resolution warning on a valid image | Install `imagemagick` for accurate resolution detection: `sudo apt install imagemagick` |

---

## Assumptions and known limitations

### Assumptions

- **X11 only.** Wayland support would require `swaybg` or `hyprpaper`; the detection and backend code targets X11 sessions exclusively.
- **XFCE property enumeration.** The script enumerates existing `/backdrop/.../last-image` properties.  On a fresh XFCE session that has never had a custom wallpaper, no properties exist yet; the script then falls back to `xrandr`-detected monitor names to build paths for screen 0.  If XFCE uses a non-default screen number, that fallback targets screen 0 only.
- **Background rotation process management.** The rotation loop runs as a plain background subshell.  Some desktop session managers kill orphaned subshells on logout.  If that happens, run `wallpaper random <dir> --interval N` again after login, or use the autostart approach described above.
- **Image resolution detection** requires `imagemagick` (`identify`) or `ffprobe`.  Without either, the resolution check is silently skipped rather than blocking the set operation.
- **WebP validation** is extension-based.  `validate_image` checks the file extension, not the magic bytes, so a renamed non-WebP file with a `.webp` extension will pass validation but may fail to render.
- **Single XFCE session / display.** The script assumes `DISPLAY=:0` and a single running `xfdesktop` instance.  Multi-seat setups are not tested.

### Features not fully implemented

- **Multi-screen span mode** (`--style span`): XFCE supports style `6` (Spanned) but spanning requires careful coordinate mapping across monitors.  It is not wired up in this release.
- **Wayland backends** (`swaybg`, `hyprpaper`, `swww`): detected as `unknown` DE and fall back to `feh`, which does not work on Wayland.  Wayland support is left as a future extension point.
- **KDE Plasma backend**: falls through to the `feh` fallback.  Native `plasma-apply-wallpaperimage` support is not implemented.
- **`--dry-run` with rotation daemon**: the `--dry-run` flag is honoured for the first image application but the daemon loop itself is still spawned.  Fully dry-running a daemon start would require additional logic.
#   k a l i - l i n u x - t e r m i n a l - w a l l p a p e r  
 