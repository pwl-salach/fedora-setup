#!/usr/bin/env bash

source "$(dirname -- "${BASH_SOURCE[0]}")/scripts/setup-workdir.sh" || exit 1

run_installer() {
  local shell=$1
  shift
  curl -fsSL -o "$workdir/installer" "$@" || return 1
  TMPDIR="$workdir" "$shell" < "$workdir/installer"
}

install_if_needed() {
  pck=$1
  exec_pck=$2
  if [ -z "$exec_pck" ]; then
    exec_pck=$pck
  fi
  echo "Ensuring $pck is installed"
  if which $exec_pck &>/dev/null; then
    echo "$exec_pck is already available"
    return
  fi
  echo "${pck} not installed"
  if ! which dnf &>/dev/null; then
    echo "dnf not found, make sure to install $pck manually"
  elif dnf list installed $pck &>/dev/null; then
    echo "Installing ${pck}"
    sudo dnf install -y $pck
  fi
}

install_nerd_font() {
  font_name=$1
  target_dir="$HOME/.local/share/fonts"
  regular_name="${font_name}NerdFont-Regular.ttf"
  if [ -f "$target_dir/$regular_name" ]; then
    echo $regular_name already installed
    return
  fi
  setup_workdir "$target_dir" || return 1
  wget -O "$workdir/font.zip" "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/${font_name}.zip" || return 1
  unzip -o "$workdir/font.zip" "$regular_name" -d "$workdir" || return 1
  # The staging directory is on the same filesystem as the final font.
  mv -fT -- "$workdir/$regular_name" "$target_dir/$regular_name" || return 1
  rm -rf -- "$workdir" || return 1
  trap - EXIT HUP INT TERM
}

mkdir -p ~/.local/bin/
mkdir -p ~/.local/share/fonts/
install_nerd_font JetBrainsMono || exit 1
setup_workdir || exit 1

if ! rustc --version &>/dev/null; then
  run_installer sh --proto '=https' --tlsv1.2 https://sh.rustup.rs || exit 1
fi

export PATH="$PATH:${CARGO_HOME:-$HOME/.cargo}/bin"
if ! command -v zellij &>/dev/null; then
  cargo install --locked zellij || exit 1
fi

install_if_needed alacritty
mkdir -p ~/.config/alacritty/
ln -sf $PWD/configs/alacritty.toml ~/.config/alacritty/alacritty.toml

# ln -sf $PWD/configs/.wezterm.lua ~/.wezterm.lua

configure_tmux_for_alacritty() {
  VAR_LINE="export SETUP_REPO_PATH=\"$PWD\""
  if [ -f "$HOME/.bash_profile" ]; then
    profile_file="$HOME/.bash_profile"
  elif [ -f "$HOME/zprofile" ]; then
    profile_file="$HOME/.zprofile"
  else
    profile_file="$HOME/.profile"
  fi

  echo "Using profile file: $profile_file"
  if ! grep -Fxq "$VAR_LINE" "$profile_file"; then
    echo "$VAR_LINE" >>"$profile_file"
    echo "Added SETUP_REPO_PATH to $profile_file"
  else
    echo "SETUP_REPO_PATH already set in $profile_file"
  fi
  ln -sf $PWD/configs/.tmux.conf ~/.tmux.conf
}
# configure_tmux_for_alacritty

# mc
install_if_needed mc
mkdir -p ~/.local/share/mc/skins/
ln -sf $PWD/configs/modarin-orange.ini ~/.local/share/mc/skins/modarin-orange.ini
ln -sf $PWD/mc-show-image.sh ~/.local/bin/mc-show-image.sh
mkdir -p ~/.config/mc/
ln -sf $PWD/configs/mc.ini ~/.config/mc/ini
ln -sf $PWD/configs/mc.ext.ini ~/.config/mc/mc.ext.ini
sed -i '/^\[Midnight-Commander\]/,/^\[/{s/^\s*skin\s*=.*/skin=modarin-orange/;}' ~/.config/mc/ini

install_if_needed ImageMagick identify
install_if_needed libsixel-utils img2sixel
install_if_needed fd-find fd
install_if_needed golang go

# nvim
install_if_needed neovim nvim
ln -sfn $PWD/configs/nvim ~/.config/nvim
ln -sf $PWD/configs/starship.toml ~/.config/starship.toml

echo 123 | grep -oP "\d+" >/dev/null 2>&1
if [ $? -ne 0 ]; then
  grep "ggrep" ~/.zshenv >/dev/null
  if [ $? -ne 0 ]; then
    echo "alias grep='ggrep'" >>~/.zshenv
    echo "Added alias for ggrep"
  fi
fi

if ! command -v pyenv &>/dev/null && [[ ! -x "$HOME/.pyenv/bin/pyenv" ]]; then
  run_installer bash https://pyenv.run || exit 1
fi

if command -v pyenv &>/dev/null || [[ -x "$HOME/.pyenv/bin/pyenv" ]]; then
  profile_file="$HOME/.profile"
  if [[ -f "$HOME/.bash_profile" ]]; then
    profile_file="$HOME/.bash_profile"
  fi

  for file in "$profile_file" "$HOME/.bashrc"; do
    if ! grep -Fxq 'eval "$(pyenv init - bash)"' "$file" 2>/dev/null; then
      cat >>"$file" <<'EOF'

export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - bash)"
EOF
    fi
  done
  if ! grep -Fxq 'eval "$(pyenv virtualenv-init -)"' "$HOME/.bashrc"; then
    echo 'eval "$(pyenv virtualenv-init -)"' >>"$HOME/.bashrc"
  fi
fi

if ! which codex &>/dev/null; then
  run_installer sh https://chatgpt.com/codex/install.sh || exit 1
fi
if ! which claude &>/dev/null; then
  run_installer bash https://claude.ai/install.sh || exit 1
fi
