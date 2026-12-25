#!/usr/bin/env bash
# =============================================================================
#  install.sh - puts one of my rices onto this PC
#
#    ./install.sh                  shows the rices
#    ./install.sh glass            installs the rice "glass"
#    ./install.sh glass --no-packages   only the config files, no programs
#
#  Every folder in this repo is one rice. In it, every folder and file belongs
#  into ~/.config (waybar/ -> ~/.config/waybar/), except:
#    home/         -> ~
#    apps/         scripts for Discord, Steam, TIDAL and Zen, you start them yourself
#    packages.txt  the programs the rice needs
#    gsettings.txt GTK settings that are not in a file (theme, dark mode, cursor, font)
#    sddm/         login screen theme, not installed
#
#  A file that gets replaced is moved to ~/.rice-backup/<date>/ first. Files of the
#  rice that was installed before and that the new one doesn't have go there too.
#  The things that are the same in every rice (misc.lua, MangoHud, /etc ...) are in
#  the other repo: https://github.com/viggo0paal21/Arch-Linux-Vault
# =============================================================================
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
STATE="$HOME/.local/state/hyprland-rices"      # which rice is on, and its files
BACKUP="$HOME/.rice-backup/$(date +%Y-%m-%d_%H%M%S)"
OLD_HOME="/home/viggo"                         # written in some files, becomes your home folder

say()  { printf '\n\033[1m%s\033[0m\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  \033[33m! %s\033[0m\n' "$*"; }

rices() { for d in "$REPO"/*/hypr/hyprland.lua; do basename "$(dirname "$(dirname "$d")")"; done; }

RICE="" PACKAGES=1
for a in "$@"; do
    case "$a" in
        --no-packages) PACKAGES=0 ;;
        -*) echo "unknown option: $a"; exit 1 ;;
        *)  RICE="$a" ;;
    esac
done
if [ -z "$RICE" ] || [ ! -f "$REPO/$RICE/hypr/hyprland.lua" ]; then
    [ -n "$RICE" ] && echo "There is no rice \"$RICE\"."
    echo "Rices:"; rices | sed 's/^/  /'
    [ -f "$STATE/current" ] && echo "Installed now: $(cat "$STATE/current")"
    echo "Install one with: ./install.sh <name>"
    exit 1
fi
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, not with sudo."; exit 1; }
DIR="$REPO/$RICE"

# ---- 1. programs -------------------------------------------------------------
if [ "$PACKAGES" = 1 ] && [ -f "$DIR/packages.txt" ]; then
    say "1. Programs"
    mapfile -t want < <(sed 's/#.*//' "$DIR/packages.txt" | tr -s ' \t' '\n' | grep .)
    official=() aur=()
    for p in "${want[@]}"; do
        if pacman -Si "$p" >/dev/null 2>&1; then official+=("$p"); else aur+=("$p"); fi
    done
    [ "${#official[@]}" -gt 0 ] && sudo pacman -S --needed "${official[@]}"
    if [ "${#aur[@]}" -gt 0 ]; then
        if command -v yay >/dev/null; then
            # one by one: a single broken AUR package doesn't stop the others
            for p in "${aur[@]}"; do yay -S --needed "$p" || warn "$p could not be installed"; done
        else warn "yay is missing, install these from the AUR yourself: ${aur[*]}"; fi
    fi
fi

# ---- 2. files ----------------------------------------------------------------
say "2. Config files of \"$RICE\""
target() {      # path in the rice -> path on the PC, nothing for files that are not copied
    case "$1" in
        packages.txt|gsettings.txt|README.md|apps/*|sddm/*) ;;
        home/*) printf '%s' "$HOME/${1#home/}" ;;
        *)      printf '%s' "$HOME/.config/$1" ;;
    esac
}
back_up() { mkdir -p "$BACKUP/$(dirname "${1#"$HOME"/}")"; mv "$1" "$BACKUP/${1#"$HOME"/}"; saved=$((saved + 1)); }

# your name for fastfetch: the full name of the account, else the login name
NAME="$(getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1 | tr -d '"\\/&')"
[ -n "$NAME" ] || NAME="$(id -un)"; NAME="${NAME^}"

mkdir -p "$STATE"
new="$(mktemp)"; tmp="$(mktemp)"; trap 'rm -f "$new" "$tmp"' EXIT
copied=0 same=0 saved=0
while IFS= read -r -d '' f; do
    rel="${f#"$DIR"/}"; to="$(target "$rel")"
    [ -n "$to" ] || continue
    printf '%s\n' "$to" >> "$new"
    if [ -L "$f" ]; then
        [ "$(readlink "$to" 2>/dev/null)" = "$(readlink "$f")" ] && { same=$((same + 1)); continue; }
        if [ -e "$to" ] || [ -L "$to" ]; then back_up "$to"; fi
        mkdir -p "$(dirname "$to")"; cp -P "$f" "$to"
    else
        sed "s#$OLD_HOME\\([^A-Za-z0-9._-]\\|\$\\)#$HOME\\1#g" "$f" > "$tmp"
        case "$rel" in
            fastfetch/ff.jsonc) sed -i "/\"User:\"/ s/\"Viggo\"/\"$NAME\"/" "$tmp" ;;   # your name
            matugen/config.toml) "$REPO/lib/matugen-apps.py" "$tmp" ;;
            waypaper/config.ini)      # your wallpaper and folder stay, only the matugen line is set
                if [ -f "$to" ] && grep -q '^post_command' "$to"; then
                    line="$(grep -m1 '^post_command' "$tmp")"
                    awk -v l="$line" '/^post_command/ { print l; next } { print }' "$to" > "$tmp.w" && mv "$tmp.w" "$tmp"
                fi ;;
        esac
        cmp -s "$tmp" "$to" && { same=$((same + 1)); continue; }
        if [ -e "$to" ] || [ -L "$to" ]; then back_up "$to"; fi
        install -D -m "$([ -x "$f" ] && echo 755 || echo 644)" "$tmp" "$to"
    fi
    copied=$((copied + 1))
done < <(find "$DIR" \( -type f -o -type l \) -print0)

# files only the rice before had: out of the way
if [ -f "$STATE/files" ]; then
    while IFS= read -r old; do
        case "$old" in */waypaper/config.ini) continue ;; "$HOME"/*) ;; *) continue ;; esac
        if grep -qxF -- "$old" "$new"; then continue; fi
        if [ -e "$old" ] || [ -L "$old" ]; then back_up "$old"; fi
    done < "$STATE/files"
fi
cp "$new" "$STATE/files"; printf '%s\n' "$RICE" > "$STATE/current"
info "$copied files written, $same were already the same"
[ "$saved" -gt 0 ] && info "$saved old files are in $BACKUP"

# ---- 3. finish ---------------------------------------------------------------
say "3. Finish"
if grep -qs 'require("misc")' "$DIR/hypr/hyprland.lua" && [ ! -f "$HOME/.config/hypr/misc.lua" ]; then
    warn "hypr/misc.lua is missing (keybinds, autostart, monitor): install the Arch-Linux-Vault too"
fi
if [ -d "$DIR/matugen" ]; then
    # the color files (colors.css, colors.lua ...) are not in the repo, matugen makes them
    if [ ! -f "$HOME/.config/hypr/colors.lua" ] && command -v matugen >/dev/null; then
        matugen color hex "#8caee0" -t scheme-content -q >/dev/null 2>&1 || true
    fi
    if [ -f "$HOME/.config/hypr/colors.lua" ]; then info "matugen color files are there, a new wallpaper changes them"
    else warn "no color files yet: install matugen and pick a wallpaper in waypaper"; fi
fi
if [ -f "$DIR/gsettings.txt" ] && command -v gsettings >/dev/null; then
    while read -r key value; do
        [ -n "$key" ] || continue
        gsettings set org.gnome.desktop.interface "$key" "$value" 2>/dev/null || warn "gsettings: $key could not be set"
    done < <(sed 's/#.*//' "$DIR/gsettings.txt")
    info "GTK settings set (gsettings.txt)"
fi
command -v fc-cache >/dev/null && fc-cache -f >/dev/null 2>&1 || true
[ -d "$DIR/apps" ] && info "Discord, Steam, TIDAL and Zen: see $RICE/apps/"
info "Log out and in again, then everything is loaded."
