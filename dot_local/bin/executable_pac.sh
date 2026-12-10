#!/bin/sh
# pac - Full system update for Arch/CachyOS including AUR packages and Paseo
#
# Updates all pacman packages (including paseo-desktop-bin), then AUR packages
# via paru, then cleans the cache.
#
# The old error you saw ("sudo: Zum Lesen des Passworts ist ein Terminal
# erforderlich") simply means sudo needs a terminal to ask for your password.
# Run this from your normal terminal and it will prompt you normally.

set -e

if [ -t 1 ]; then
    GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
else
    GREEN=''; YELLOW=''; NC=''
fi

printf "${YELLOW}=== System update (pacman) ===${NC}\n"

# Full system upgrade (this also updates paseo-desktop-bin)
sudo pacman -Syyu --noconfirm

printf "${YELLOW}=== AUR update (paru) ===${NC}\n"

# Update AUR packages if paru is installed
if command -v paru >/dev/null 2>&1; then
    paru -Syu --noconfirm --skipreview
else
    printf "paru not installed, skipping AUR update.\n"
fi

# Clean package cache (remove all cached versions of uninstalled packages)
printf "${YELLOW}=== Cleaning cache ===${NC}\n"
sudo paccache -r

# Show Paseo status
printf "${YELLOW}=== Paseo status ===${NC}\n"
if pacman -Q paseo-desktop-bin >/dev/null 2>&1; then
    printf "${GREEN}Paseo: %s (installed as pacman package, updated above)${NC}\n" \
        "$(pacman -Q paseo-desktop-bin | awk '{print $2}')"
else
    printf "Paseo not installed as a pacman package.\n"
fi

printf "${GREEN}=== Done ===${NC}\n"
