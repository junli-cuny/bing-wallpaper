# Bing Wallpaper Daemon for GNOME & KDE

A lightweight background daemon that automatically downloads the **Bing Wallpaper of the Day** and sets it as your desktop background on **GNOME** and **KDE Plasma**. Now with **SDDM login screen support**!

The script runs continuously in the background, checking for a new wallpaper every 24 hours.

## Features

- **Multi-Desktop Support**: Works out-of-the-box on both **GNOME** and **KDE Plasma**.
- **SDDM Login Screen Support**: Updates both desktop and login screen wallpapers (KDE Plasma).
- **Daemon Mode**: Runs as a persistent background process after you log in.
- **Daily Refresh**: Automatically checks for and downloads a new wallpaper every 24 hours.
- **Wallpaper Collection**: Saves all downloaded wallpapers to `~/Pictures/BingWallpapers/`.
- **Flexible Installation**: Multiple installation options including SDDM support setup.
- **Command Line Options**: Control SDDM updates, run once, or force immediate updates.

## Dependencies

You must have the following command-line tools installed:

- `curl` (for downloading)
- `jq` (for reliably parsing data from Bing's API)

For **KDE Plasma** support, you also need:

- `qdbus` (usually included in a `qt5-tools`, `qt6-tools`, or `qttools5-dev-tools` package)

On Debian/Ubuntu, you can install them with:

```bash
# For all users
sudo apt update
sudo apt install curl jq

# Additionally for KDE users
sudo apt install qttools5-dev-tools
```

## Installation

### Basic Installation (Desktop wallpaper only)

```bash
make install
```

This installs the script to `~/.local/bin/bing-wallpaper` and creates an autostart entry that launches it when you log in.

### Full Installation (Desktop + Login Screen)

```bash
make install-with-sddm
```

This performs the basic installation plus sets up passwordless sudo for SDDM wallpaper updates.

### Manual SDDM Setup

If you prefer to handle sudo permissions manually:

```bash
make install
make setup-sudo
```

## Usage

### Running the Script

```bash
# Standard mode (updates desktop + login screen if configured)
bing-wallpaper

# Desktop wallpaper only (disable SDDM updates)
bing-wallpaper --no-sddm

# Run once and exit (useful for testing)
bing-wallpaper --once

# Force immediate SDDM restart (WARNING: logs you out!)
bing-wallpaper --force-sddm

# Show help
bing-wallpaper --help
```

### Starting the Daemon

After installation, the daemon will start automatically when you log in. To start it immediately without logging out:

```bash
# If you installed with SDDM support (recommended)
pkill -f bing-wallpaper && nohup bing-wallpaper &

# If you haven't set up passwordless sudo yet
pkill -f bing-wallpaper && nohup bing-wallpaper --no-sddm &
```

**Note**: If you use `nohup` with SDDM updates enabled but haven't configured passwordless sudo, the script will automatically disable SDDM updates for that session to avoid password prompts.

## SDDM Login Screen Support

### How It Works

The script can update both your desktop wallpaper and the SDDM login screen wallpaper. SDDM support includes:

- Copying wallpapers to the SDDM theme directory
- Updating theme configuration files
- Attempting to reload SDDM when possible

### Important Notes About SDDM Updates

- **Requires sudo**: Login screen updates need system-level file access
- **Update timing**: SDDM changes typically require logout/login or reboot to be visible
- **Automatic setup**: Use `make install-with-sddm` for hassle-free configuration
- **Theme compatibility**: Works with most SDDM themes (default path: `/usr/share/sddm/themes/breeze`)

### SDDM Configuration

You can customize the SDDM theme directory by editing the script:

```bash
# In bing_wallpaper.sh, change this line:
SDDM_THEME_DIR="/usr/share/sddm/themes/your-theme-name"
```

## Configuration

Edit the top of `bing_wallpaper.sh` to customize:

```bash
# Directory to save wallpapers
WALLPAPER_DIR="$HOME/Pictures/BingWallpapers"

# Country code for the Bing market (e.g., en-US, de-DE, ja-JP)
MARKET="en-US"

# Refresh interval in seconds (86400 seconds = 24 hours)
REFRESH_INTERVAL=86400

# Set to true to also update SDDM login screen wallpaper
UPDATE_SDDM=true

# SDDM theme directory (adjust if using a different theme)
SDDM_THEME_DIR="/usr/share/sddm/themes/breeze"
```

## Makefile Targets

```bash
make install           # Basic installation (desktop wallpaper only)
make install-with-sddm # Full installation with SDDM support
make setup-sudo        # Configure passwordless sudo for SDDM
make uninstall         # Remove everything
make help              # Show available targets
```

## Troubleshooting

### Password Prompts with nohup

If you see the script hanging when run with `nohup`, it's likely trying to prompt for a password for SDDM updates:

```bash
# Solution 1: Set up passwordless sudo (recommended)
make setup-sudo

# Solution 2: Disable SDDM updates when using nohup
nohup bing-wallpaper --no-sddm &

# Solution 3: The script will auto-detect and disable SDDM updates if sudo requires a password
```

### SDDM Wallpaper Not Updating

1. **Check theme directory**: Ensure `SDDM_THEME_DIR` points to your actual SDDM theme
2. **Verify permissions**: Run `make setup-sudo` or use `sudo` when running the script
3. **Force update**: Use `bing-wallpaper --force-sddm` (warning: logs you out)
4. **Manual restart**: `sudo systemctl restart sddm` (warning: logs you out)

### Desktop Wallpaper Not Setting

1. **Check dependencies**: Ensure `curl`, `jq`, and `qdbus` (for KDE) are installed
2. **Test once**: Run `bing-wallpaper --once` to test without the daemon loop
3. **Check desktop environment**: The script auto-detects GNOME and KDE

### Permission Issues

```bash
# Set up SDDM permissions
make setup-sudo

# Or run with sudo (not recommended for regular use)
sudo bing-wallpaper
```

## Files and Directories

- **Script location**: `~/.local/bin/bing-wallpaper`
- **Wallpapers**: `~/Pictures/BingWallpapers/`
- **Autostart**: `~/.config/autostart/bing-wallpaper.desktop`
- **Sudo config**: `/etc/sudoers.d/bing-wallpaper-sddm` (if using SDDM support)

## Uninstalling

```bash
make uninstall
```

This removes:
- The installed script
- The autostart entry
- Any running background processes
- Sudo configuration (if present)

## Security Notes

- The script only requires sudo for SDDM login screen updates
- Sudo permissions are configured for specific file operations only
- You can disable SDDM updates entirely with `--no-sddm`
- All network requests go to official Bing APIs only

## Supported Systems

- **Linux distributions**: Any modern Linux distribution
- **Desktop environments**: GNOME, KDE Plasma
- **Display managers**: SDDM (for login screen support)
- **Architectures**: Any architecture supported by the dependencies
