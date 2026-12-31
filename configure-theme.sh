#!/usr/bin/env bash

if (( $# > 1 )) || [[ $# == 1 && $1 != --gruvbox ]]; then
    echo "Usage: $0 [--gruvbox]" >&2
    exit 2
fi

set -e
source "$(dirname -- "${BASH_SOURCE[0]}")/scripts/setup-workdir.sh"
sudo dnf install -y gnome-shell-extension-appindicator

if [[ ${1:-} != --gruvbox ]]; then
    gsettings set org.gnome.desktop.interface accent-color orange

    # Override only full-color folders and inherit all other icons from Adwaita.
    icons="${XDG_DATA_HOME:-$HOME/.local/share}/icons/Adwaita-Orange-Folders"
    places="$icons/scalable/places"
    mkdir -p "$places"
    setup_workdir "$icons"
    cat > "$workdir/index.theme" <<'EOF'
[Icon Theme]
Name=Adwaita Orange Folders
Inherits=Adwaita
Directories=scalable/places

[scalable/places]
Context=Places
Size=128
MinSize=8
MaxSize=512
Type=Scalable
EOF
    for icon in /usr/share/icons/Adwaita/scalable/places/{folder*,user-desktop}.svg; do
        sed -e 's/#438de6/#c65c00/g' -e 's/#62a0ea/#ed850e/g' \
            -e 's/#a4caee/#ffbb68/g' -e 's/#afd4ff/#ffca86/g' \
            -e 's/#c0d5ea/#ffdbab/g' "$icon" > "$workdir/${icon##*/}"
    done
    cp "$workdir/folder.svg" "$workdir/inode-directory.svg"
    mv -f -- "$workdir"/*.svg "$places/"
    mv -fT -- "$workdir/index.theme" "$icons/index.theme"
    # Refresh running GTK apps when new icons are added to the active theme.
    if [[ $(gsettings get org.gnome.desktop.interface icon-theme) == "'Adwaita-Orange-Folders'" ]]; then
        gsettings set org.gnome.desktop.interface icon-theme Adwaita
        sleep 0.3
    fi
    gsettings set org.gnome.desktop.interface icon-theme Adwaita-Orange-Folders
    gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com
    exit 0
fi

setup_workdir
export TMPDIR="$workdir"
cd "$workdir"

# install dependencies
sudo dnf install -y gnome-tweaks gnome-themes-extra sassc gtk-murrine-engine gnome-shell-extension-user-theme

# color theme
git clone https://github.com/Fausto-Korpsvart/Gruvbox-GTK-Theme.git
cd Gruvbox-GTK-Theme/themes/
./install.sh --theme orange --color dark --libadwaita --tweaks medium float outline

# icon theme
cd "$workdir"
git clone https://github.com/SylEleuth/gruvbox-plus-icon-pack.git
cd gruvbox-plus-icon-pack
mkdir -p ~/.local/share/icons
cp -r Gruvbox-Plus-Dark ~/.local/share/icons
cd scripts
chmod +x folders-color-chooser
./folders-color-chooser --color=pumpkin

gnome-extensions enable appindicatorsupport@rgcjonas.gmail.com

gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com
# apply settings
gsettings set org.gnome.desktop.interface gtk-theme 'Gruvbox-Orange-Dark-Medium'
gsettings set org.gnome.shell.extensions.user-theme name 'Gruvbox-Orange-Dark-Medium'
gsettings set org.gnome.desktop.interface icon-theme 'Gruvbox-Plus-Dark'
