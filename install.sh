#!/usr/bin/env bash
# dotfiles setup for Linux, WSL and macOS. Windows uses install.ps1.
#   ./install.sh            link configs
# Configs are symlinked, so a `git pull` updates the live copies.
# Existing files are moved to <name>.bak-<timestamp> first.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

link() {
  local src="$ROOT/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "ok   $dst"; return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local bak="$dst.bak-$(date +%Y%m%d%H%M%S)"
    mv "$dst" "$bak"; echo "bak  $dst -> $bak"
  fi
  ln -s "$src" "$dst"; echo "link $dst"
}

case "$(uname -s)" in
  Darwin) CLANGD_DIR="$HOME/Library/Preferences/clangd" ;;
  *)      CLANGD_DIR="$XDG_CONFIG_HOME/clangd" ;;
esac

link nvim "$XDG_CONFIG_HOME/nvim"
link clangd/config.yaml "$CLANGD_DIR/config.yaml"
if [ "$(uname -s)" = Darwin ]; then
  link aerospace/aerospace.toml "$XDG_CONFIG_HOME/aerospace/aerospace.toml"
fi

cat <<'MSG'

Done. Next:
  1. Install the tools: neovim (0.11+), git, ripgrep, fd, fzf, lazygit, a C compiler,
     node + tree-sitter-cli, a Nerd Font. Linux also needs a clipboard tool
     (wl-clipboard or xclip). On WSL, win32yank.exe on PATH is best; clip.exe works.
  2. Run nvim, let plugins install, then :Lazy restore and :LazyHealth.
  3. Per-machine settings: cp nvim/lua/user/local.example.lua nvim/lua/user/local.lua
MSG
