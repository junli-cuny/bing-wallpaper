# Bing Wallpaper Fetcher

A lightweight script to automatically download and set the **Bing Wallpaper of the Day (US version)** as your desktop background on GNOME.

## Features

- Downloads Bing's daily wallpaper (United States version).
- Saves all wallpapers in `~/Pictures/BingWallpapers/`.
- Automatically sets it as your GNOME background.
- Supports both light and dark mode backgrounds.

## Installation

1. Clone this repository or download the script.
2. Run:

```bash
make install
```

This will install the `bing-wallpaper` command to `~/bin`.

## Usage

Simply run:

```bash
bing-wallpaper
```

The latest Bing US wallpaper will be downloaded and applied to your desktop background.

## Auto-Run Daily

You can add a cron job:

```bash
crontab -e
```

And add:

```bash
@daily bing-wallpaper
```

Or add it to your **Startup Applications** in GNOME.

## Uninstallation

To remove:

```bash
make uninstall
```

---

# 📦 Folder structure you should have:

```
bing-wallpaper/
├── bing_wallpaper.sh
├── Makefile
└── README.md
```

# ✅ Final Summary

| Item | Done |
|:-----|:-----|
| Updated Script (US version) | ✅ |
| Makefile for install/uninstall | ✅ |
| README.md for usage | ✅ |

