#!/bin/bash

# Directory to save wallpapers
WALLPAPER_DIR="$HOME/Pictures/BingWallpapers"
mkdir -p "$WALLPAPER_DIR"

# Country code ("en-US" for United States)
MARKET="en-US"

# Fetch today's wallpaper metadata
JSON=$(curl -s "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=$MARKET")

# Parse image URL
URL="https://www.bing.com$(echo "$JSON" | grep -oP '(?<="url":")[^"]*')"

# Get today's date
TODAY=$(date +%Y-%m-%d)

# Path to save the image
IMAGE="$WALLPAPER_DIR/bing_$TODAY.jpg"

# Download if not already downloaded
if [ ! -f "$IMAGE" ]; then
    curl -s -o "$IMAGE" "$URL"
fi

# Set wallpaper (GNOME)
gsettings set org.gnome.desktop.background picture-uri "file://$IMAGE"
gsettings set org.gnome.desktop.background picture-uri-dark "file://$IMAGE"
