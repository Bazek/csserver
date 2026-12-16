#!/bin/bash
set -euo pipefail
export LC_ALL=C

if [[ $# != 1 || ! -d "$1/maps" ]]; then
    echo "Usage: $0 <cstrike-directory> (must contain maps/)" >&2
    exit 1
fi

profiles="$1/addons/amxmodx/configs/maplists"
mkdir -p "$profiles"
shopt -s nullglob nocaseglob
files=("$1"/maps/*.bsp)
maps=()
for file in "${files[@]}"; do
    [[ -f "$file" && ! -L "$file" ]] || continue
    name="${file##*/}"
    name="${name:0:-4}"
    if [[ ! "$name" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ || ${#name} -gt 31 ]]; then
        echo "Unsupported map name: $name (use 1-31 letters, digits, '_' or '-', starting with a letter or digit)." >&2
        exit 1
    fi
    maps+=("$name")
done
if (( ${#maps[@]} == 0 )); then
    echo "No BSP maps found in $1/maps." >&2
    exit 1
fi

temporary=""
trap 'if [[ -n "$temporary" ]]; then rm -f -- "$temporary"; fi' EXIT
for profile in all aim fy gg christmas; do
    target="$profiles/$profile.ini"
    if [[ -f "$target" && ! -L "$target" ]]; then
        echo "Keeping existing profile: $target"
        continue
    fi
    if [[ -e "$target" || -L "$target" ]]; then
        echo "Cannot create profile: $target already exists and is not a regular file." >&2
        exit 1
    fi
    temporary="$(mktemp "$profiles/.generate.XXXXXX")"
    printf '; Map profile: %s\n' "$profile" > "$temporary"
    for name in "${maps[@]}"; do
        lower="${name,,}"
        case "$profile:$lower" in
            all:*|aim:aim_*|fy:fy_*|gg:gg_*|christmas:*christmas*|christmas:*xmas*|christmas:*x-mas*)
                printf '%s\n' "$name" >> "$temporary"
                ;;
        esac
    done
    chmod 644 "$temporary"
    # Publish without replacing a profile created concurrently.
    ln -T -- "$temporary" "$target"
    rm -f -- "$temporary"
    temporary=""
    echo "Created profile: $target"
done
