#!/usr/bin/env bash

# --- Configuration ---
# Directory to save wallpapers
WALLPAPER_DIR="$HOME/Pictures/BingWallpapers"
# Country code for the Bing market (e.g., en-US, de-DE, ja-JP)
MARKET="en-US"
# Refresh interval in seconds (86400 seconds = 24 hours)
REFRESH_INTERVAL=86400
# Set to true to also update SDDM login screen wallpaper (requires sudo)
UPDATE_SDDM=true
# SDDM theme directory (adjust if using a different theme)
SDDM_THEME_DIR="/usr/share/sddm/themes/breeze"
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

# Function to check if sudo commands will work without password prompt
check_sudo_access() {
    # Test if we can run sudo commands without password prompt
    if sudo -n true 2>/dev/null; then
        return 0  # Success - passwordless sudo works
    else
        return 1  # Failure - would prompt for password
    fi
}

# Function to update SDDM login screen wallpaper
set_sddm_wallpaper() {
    local image_path="$1"

    if [ "$UPDATE_SDDM" != "true" ]; then
        return
    fi

    echo "Updating SDDM login screen wallpaper..."

    # Check if SDDM theme directory exists
    if [ ! -d "$SDDM_THEME_DIR" ]; then
        echo "Warning: SDDM theme directory not found at $SDDM_THEME_DIR"
        echo "You may need to adjust SDDM_THEME_DIR in the script configuration."
        return
    fi

    # Check if we can use sudo without password prompt
    if ! check_sudo_access; then
        echo "Warning: SDDM wallpaper update skipped - sudo requires password prompt."
        echo "To enable SDDM wallpaper updates, either:"
        echo "1. Run 'make setup-sudo' to configure passwordless sudo, or"
        echo "2. Use '--no-sddm' flag to disable login screen updates"
        echo "Desktop wallpaper will still be updated normally."
        return
    fi

    # Method 1: Copy wallpaper to SDDM theme directory
    local sddm_wallpaper="$SDDM_THEME_DIR/bing_wallpaper.jpg"
    if sudo cp "$image_path" "$sddm_wallpaper" 2>/dev/null; then
        echo "Wallpaper copied to SDDM theme directory."

        # Method 2: Update theme.conf if it exists
        local theme_conf="$SDDM_THEME_DIR/theme.conf"
        if [ -f "$theme_conf" ]; then
            # Backup original theme.conf if not already backed up
            if [ ! -f "$theme_conf.backup" ]; then
                sudo cp "$theme_conf" "$theme_conf.backup"
            fi

            # Update background setting in theme.conf
            if sudo grep -q "^background=" "$theme_conf" 2>/dev/null; then
                sudo sed -i "s|^background=.*|background=bing_wallpaper.jpg|" "$theme_conf"
            elif sudo grep -q "^\[General\]" "$theme_conf" 2>/dev/null; then
                # Add background setting under [General] section
                sudo sed -i "/^\[General\]/a background=bing_wallpaper.jpg" "$theme_conf"
            else
                # Add [General] section and background setting
                echo -e "\n[General]\nbackground=bing_wallpaper.jpg" | sudo tee -a "$theme_conf" >/dev/null
            fi
            echo "SDDM theme configuration updated."
        fi

        # Method 3: Alternative approach using SDDM configuration
        local sddm_conf="/etc/sddm.conf"
        if [ -f "$sddm_conf" ]; then
            # Backup original sddm.conf if not already backed up
            if [ ! -f "$sddm_conf.backup" ]; then
                sudo cp "$sddm_conf" "$sddm_conf.backup"
            fi

            # Update or add background setting in [Theme] section
            if sudo grep -q "^\[Theme\]" "$sddm_conf" 2>/dev/null; then
                if sudo grep -q "^Current=" "$sddm_conf" 2>/dev/null; then
                    # Theme section exists, ensure our wallpaper is referenced
                    echo "SDDM configuration found, wallpaper should be updated."
                fi
            fi
        fi

        # Method 4: Try to force SDDM to reload (if not in an active session)
        attempt_sddm_reload

    else
        echo "Warning: Could not copy wallpaper to SDDM directory."
        echo "SDDM wallpaper updates have been disabled for this session."
    fi
}

# Function to attempt SDDM reload without disrupting current session
attempt_sddm_reload() {
    # Force restart if requested
    if [ "$FORCE_SDDM_RESTART" = "true" ]; then
        echo "Force SDDM restart requested..."
        echo "WARNING: This will log you out immediately!"
        echo "Press Ctrl+C within 5 seconds to cancel..."
        sleep 5
        if check_sudo_access; then
            sudo systemctl restart sddm
        else
            echo "Cannot restart SDDM - sudo requires password prompt."
        fi
        return
    fi

    # Only attempt reload if we're not in a display manager session AND sudo works
    if [ -z "$DISPLAY" ] || [ "$XDG_SESSION_TYPE" = "tty" ]; then
        if check_sudo_access; then
            echo "Attempting to reload SDDM service..."
            if sudo systemctl reload sddm 2>/dev/null; then
                echo "SDDM service reloaded successfully."
            elif sudo systemctl restart sddm 2>/dev/null; then
                echo "SDDM service restarted successfully."
            else
                echo "Could not reload SDDM service. Login screen will update on next reboot/logout."
            fi
        else
            echo "SDDM login screen will update on next logout/reboot."
            echo "Cannot reload SDDM service - sudo requires password prompt."
        fi
    else
        echo "SDDM login screen will update on next logout/reboot."
        if check_sudo_access; then
            echo "To force immediate update, run the script with --force-sddm flag"
            echo "(Warning: --force-sddm will log you out immediately!)"
        else
            echo "To enable immediate SDDM updates, run 'make setup-sudo' first."
        fi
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
        set_sddm_wallpaper "$IMAGE_PATH"
    else
        echo "Today's wallpaper already exists. Ensuring it is set."
        # Set wallpaper even if it exists, in case it was changed manually
        set_wallpaper "$IMAGE_PATH"
        set_sddm_wallpaper "$IMAGE_PATH"
    fi
    echo "--------------------------"
}

# Function to display help information
show_help() {
    echo "Bing Wallpaper Script - Automatically downloads and sets Bing's daily wallpaper"
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --no-sddm      Disable SDDM login screen wallpaper updates"
    echo "  --force-sddm   Force SDDM restart after wallpaper update (logs you out!)"
    echo "  --once         Run once and exit (don't start daemon loop)"
    echo "  --help         Show this help message"
    echo ""
    echo "Configuration can be modified at the top of this script."
    echo ""
    echo "Note: SDDM login screen changes typically require logout/reboot to take effect."
}

# Parse command line arguments
FORCE_SDDM_RESTART=false
RUN_ONCE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --no-sddm)
            UPDATE_SDDM=false
            shift
            ;;
        --force-sddm)
            FORCE_SDDM_RESTART=true
            shift
            ;;
        --once)
            RUN_ONCE=true
            shift
            ;;
        --help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# --- Main Execution Loop ---
check_dependencies

if [ "$RUN_ONCE" = "true" ]; then
    echo "Running once and exiting..."
    update_wallpaper
    exit 0
fi

while true; do
    update_wallpaper
    echo "Sleeping for ${REFRESH_INTERVAL} seconds (24 hours)..."
    sleep "$REFRESH_INTERVAL"
done
