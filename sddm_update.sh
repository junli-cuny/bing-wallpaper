#!/usr/bin/env bash
# Privileged helper for the bing-wallpaper script.
# Invoked as: sudo /usr/local/sbin/bing-wallpaper-sddm-update <wallpaper.jpg>
# The matching sudoers rule allows ONLY this exact path with no other arguments
# accepted, so all argument validation happens here as root.

set -euo pipefail

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 <wallpaper.jpg>" >&2
    exit 2
fi

src=$1

# The source must be a Bing-wallpaper file under a user's home directory.
# Anchoring the pattern prevents a non-root caller from using this helper to
# overwrite arbitrary system files via the destination cp.
case $src in
    /home/*/Pictures/BingWallpapers/*.jpg) ;;
    *)
        echo "Refusing: $src is not under /home/*/Pictures/BingWallpapers/" >&2
        exit 3
        ;;
esac

[ -f "$src" ] || { echo "Refusing: $src is not a regular file" >&2; exit 4; }

SDDM_THEME_DIR=${SDDM_THEME_DIR:-/usr/share/sddm/themes/breeze}
[ -d "$SDDM_THEME_DIR" ] || { echo "SDDM theme dir not found: $SDDM_THEME_DIR" >&2; exit 5; }

dest=$SDDM_THEME_DIR/bing_wallpaper.jpg
cp -- "$src" "$dest"

theme_conf=$SDDM_THEME_DIR/theme.conf
if [ -f "$theme_conf" ]; then
    [ -f "$theme_conf.backup" ] || cp -- "$theme_conf" "$theme_conf.backup"
    if grep -q '^background=' "$theme_conf"; then
        sed -i 's|^background=.*|background=bing_wallpaper.jpg|' "$theme_conf"
    elif grep -q '^\[General\]' "$theme_conf"; then
        sed -i '/^\[General\]/a background=bing_wallpaper.jpg' "$theme_conf"
    else
        printf '\n[General]\nbackground=bing_wallpaper.jpg\n' >> "$theme_conf"
    fi
fi

sddm_conf=/etc/sddm.conf
if [ -f "$sddm_conf" ] && [ ! -f "$sddm_conf.backup" ]; then
    cp -- "$sddm_conf" "$sddm_conf.backup"
fi

echo "SDDM wallpaper updated: $dest"
