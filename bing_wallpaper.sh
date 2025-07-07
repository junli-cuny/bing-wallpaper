#!/usr/bin/env bash

# --- Configuration ---
# Directory to save wallpapers
WALLPAPER_DIR="$HOME/Pictures/BingWallpapers"
# Country code for the Bing market (e.g., en-US, de-DE, ja-JP)
MARKET="en-US"
# Refresh interval in seconds (86400 seconds = 24 hours)
REFRESH_INTERVAL=86400
# --- End Configuration ---

# Function to check for necessary commands
check_dependencies() {
    for cmd in curl jq; do
        if ! command -v "$cmd" &> /dev/null; then
            echo "Error: Dependency '$cmd' not found. Please install it." >&2
            exit 1
        fi
    done
}

# Function to set the wallpaper based on the Desktop Environment
set_wallpaper() {
    local image_path="$1"
    local de="$XDG_CURRENT_DESKTOP"

    echo "Detected Desktop Environment: $de"

    if [[ "$de" == *"GNOME"* ]]; then
        echo "Setting wallpaper for GNOME..."
        gsettings set org.gnome.desktop.background picture-uri "file://$image_path"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$image_path"
    elif [[ "$de" == *"KDE"* || "$de" == *"plasma"* ]]; then
        echo "Setting wallpaper for KDE Plasma..."
        # This D-Bus script is the standard way to set the wallpaper in Plasma 5/6
        qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
            var allDesktops = desktops();
            for (i=0;i<allDesktops.length;i++) {
                d = allDesktops[i];
                d.wallpaperPlugin = 'org.kde.image';
                d.currentConfigGroup = Array('Wallpaper', 'org.kde.image', 'General');
                d.writeConfig('Image', 'file://${image_path}');
            }"
    else
        echo "Warning: Unsupported desktop environment '$de'. Could not set wallpaper." >&2
    fi
}


# Main function to fetch and set the wallpaper
update_wallpaper() {
    echo "--- $(date) ---"
    echo "Fetching new wallpaper..."

    # Ensure the wallpaper directory exists
    mkdir -p "$WALLPAPER_DIR"

    # Fetch today's wallpaper metadata
    JSON=$(curl -s "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=$MARKET")

    if ! echo "$JSON" | jq -e '.images[0].url' > /dev/null; then
        echo "Error: Failed to fetch or parse wallpaper metadata from Bing. Retrying later." >&2
        return
    fi

    URL_BASE=$(echo "$JSON" | jq -r '.images[0].urlbase')
    IMAGE_URL="https://www.bing.com${URL_BASE}_1920x1080.jpg"
    TODAY=$(date +%Y-%m-%d)
    IMAGE_PATH="$WALLPAPER_DIR/bing_$TODAY.jpg"

    if [ ! -f "$IMAGE_PATH" ]; then
        echo "Downloading today's wallpaper to $IMAGE_PATH..."
        if ! curl -sfLo "$IMAGE_PATH" "$IMAGE_URL"; then
            echo "Error: Failed to download wallpaper. Retrying later." >&2
            rm -f "$IMAGE_PATH"
            return
        fi
        set_wallpaper "$IMAGE_PATH"
    else
        echo "Today's wallpaper already exists. Ensuring it is set."
        # Set wallpaper even if it exists, in case it was changed manually
        set_wallpaper "$IMAGE_PATH"
    fi
    echo "--------------------------"
}

# --- Main Execution Loop ---
check_dependencies

while true; do
    update_wallpaper
    echo "Sleeping for ${REFRESH_INTERVAL} seconds (24 hours)..."
    sleep "$REFRESH_INTERVAL"
done
