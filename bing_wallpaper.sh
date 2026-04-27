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

# Detect desktop environment, session type, and display manager. Run once at
# startup; results are stashed in DETECTED_* globals consumed by other functions.
# Env-var-based detection is preferred (authoritative when launched from the
# session) but falls back to running processes / systemd state so that manual
# runs from a TTY or SSH still produce useful output.
detect_environment() {
    # Desktop environment
    local de_lower=${XDG_CURRENT_DESKTOP,,}
    if [[ $de_lower == *gnome* ]]; then
        DETECTED_DE=gnome
    elif [[ $de_lower == *kde* || $de_lower == *plasma* ]]; then
        DETECTED_DE=kde
    elif pgrep -x gnome-shell >/dev/null 2>&1; then
        DETECTED_DE=gnome
    elif pgrep -x plasmashell >/dev/null 2>&1; then
        DETECTED_DE=kde
    else
        DETECTED_DE=unknown
    fi

    # Session type
    if [ -n "${XDG_SESSION_TYPE:-}" ]; then
        DETECTED_SESSION_TYPE=$XDG_SESSION_TYPE
    elif [ -n "${WAYLAND_DISPLAY:-}" ]; then
        DETECTED_SESSION_TYPE=wayland
    elif [ -n "${DISPLAY:-}" ]; then
        DETECTED_SESSION_TYPE=x11
    else
        DETECTED_SESSION_TYPE=unknown
    fi

    # Display manager — systemd points display-manager.service at the active DM unit
    local dm_link=/etc/systemd/system/display-manager.service
    if [ -L "$dm_link" ]; then
        local dm_unit
        dm_unit=$(basename "$(readlink -f "$dm_link")")
        DETECTED_DM=${dm_unit%.service}
    else
        DETECTED_DM=none
        local candidate
        for candidate in gdm gdm3 sddm lightdm lxdm; do
            if systemctl is-active --quiet "$candidate" 2>/dev/null; then
                DETECTED_DM=$candidate
                break
            fi
        done
    fi

    echo "Environment: DE=$DETECTED_DE, session=$DETECTED_SESSION_TYPE, display-manager=$DETECTED_DM"
}

# Function to set the wallpaper based on the Desktop Environment
set_wallpaper() {
    local image_path="$1"

    case $DETECTED_DE in
        gnome)
            echo "Setting wallpaper for GNOME..."
            gsettings set org.gnome.desktop.background picture-uri "file://$image_path"
            gsettings set org.gnome.desktop.background picture-uri-dark "file://$image_path"
            ;;
        kde)
            echo "Setting wallpaper for KDE Plasma..."
            qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
                var allDesktops = desktops();
                for (i=0;i<allDesktops.length;i++) {
                    d = allDesktops[i];
                    d.wallpaperPlugin = 'org.kde.image';
                    d.currentConfigGroup = Array('Wallpaper', 'org.kde.image', 'General');
                    d.writeConfig('Image', 'file://${image_path}');
                }"
            ;;
        *)
            echo "Warning: Unsupported or undetected desktop environment. Could not set wallpaper." >&2
            ;;
    esac
}

SDDM_HELPER="/usr/local/sbin/bing-wallpaper-sddm-update"

# Returns 0 iff the user has NOPASSWD sudo for the SDDM helper specifically.
# `sudo -ln <cmd>` lists policy non-interactively without running the command.
check_sudo_access() {
    sudo -ln "$SDDM_HELPER" >/dev/null 2>&1
}

# Function to update SDDM login screen wallpaper
set_sddm_wallpaper() {
    local image_path="$1"

    if [ "$UPDATE_SDDM" != "true" ]; then
        return
    fi

    if [ "$DETECTED_DM" != "sddm" ]; then
        echo "Skipping SDDM update: active display manager is '$DETECTED_DM', not sddm."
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

    if sudo -n "$SDDM_HELPER" "$image_path"; then
        attempt_sddm_reload
    else
        echo "Warning: SDDM wallpaper update failed (helper exited non-zero)."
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
detect_environment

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
