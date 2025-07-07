# Bing Wallpaper Daemon for GNOME & KDE

A lightweight background daemon that automatically downloads the **Bing Wallpaper of the Day** and sets it as your desktop background on **GNOME** and **KDE Plasma**.

The script runs continuously in the background, checking for a new wallpaper every 24 hours.

## Features

-   **Multi-Desktop Support**: Works out-of-the-box on both **GNOME** and **KDE Plasma**.
-   **Daemon Mode**: Runs as a persistent background process after you log in.
-   **Daily Refresh**: Automatically checks for and downloads a new wallpaper every 24 hours.
-   **Wallpaper Collection**: Saves all downloaded wallpapers to `~/Pictures/BingWallpapers/`.
-   **Simple Installation**: Uses a `Makefile` to install the script and set it up to launch on login. No `sudo` required!

## Dependencies

You must have the following command-line tools installed:
-   `curl` (for downloading)
-   `jq` (for reliably parsing data from Bing's API)

For **KDE Plasma** support, you also need:
-   `qdbus` (usually included in a `qt5-tools`, `qt6-tools`, or `qttools5-dev-tools` package)

On Debian/Ubuntu, you can install them with:
```bash
# For all users
sudo apt update
sudo apt install curl jq

# Additionally for KDE users
sudo apt install qttools5-dev-tools
```
