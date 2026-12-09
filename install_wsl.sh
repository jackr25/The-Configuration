#!/usr/bin/env bash
# Installs the tooling this nvim config needs on Ubuntu/Debian under WSL.
#   ./install_wsl.sh               core tooling
#   ./install_wsl.sh --embedded    also gdb-multiarch, openocd, cmake, ninja (Cortex-M debugging)
# Safe to re-run. Only the apt step uses sudo; everything else goes to ~/.local.
set -euo pipefail

EMBEDDED=0
for arg in "$@"; do
  case "$arg" in
    --embedded) EMBEDDED=1 ;;
    -h|--help) sed -n '2,5p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 1 ;;
  esac
done

PREFIX="$HOME/.local"
BIN="$PREFIX/bin"
mkdir -p "$BIN" "$PREFIX/opt"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

case "$(uname -m)" in
  x86_64)        NVIM_ARCH=x86_64; LG_ARCH=x86_64; YANK=1 ;;
  aarch64|arm64) NVIM_ARCH=arm64;  LG_ARCH=arm64;  YANK=0 ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

say() { printf '\n==> %s\n' "$*"; }

# Prints the tag a GitHub "latest" release redirects to, e.g. v0.35.0.
latest_tag() {
  curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" | sed 's|.*/||'
}

# --- apt packages -----------------------------------------------------------
say "apt packages"
PKGS=(git curl unzip tar build-essential ripgrep fd-find fzf nodejs npm python3 python3-venv xclip clangd)
if [ "$EMBEDDED" = 1 ]; then
  PKGS+=(cmake ninja-build gdb-multiarch openocd)
fi
sudo apt-get update
sudo apt-get install -y "${PKGS[@]}"

# Ubuntu names the binary fdfind.
if command -v fdfind >/dev/null && ! command -v fd >/dev/null; then
  ln -sf "$(command -v fdfind)" "$BIN/fd"
  echo "linked fd -> fdfind"
fi

# --- neovim (apt is too old on some releases; need 0.11+) --------------------
say "neovim"
nvim_ok() {
  command -v nvim >/dev/null || return 1
  local v; v="$(nvim --version | head -1 | sed -E 's/^NVIM v([0-9]+)\.([0-9]+).*/\1 \2/')"
  set -- $v
  [ "$1" -gt 0 ] || [ "$2" -ge 11 ]
}
if nvim_ok; then
  echo "already installed: $(nvim --version | head -1)"
else
  name="nvim-linux-$NVIM_ARCH"
  curl -fsSL -o "$TMP/nvim.tar.gz" "https://github.com/neovim/neovim/releases/latest/download/$name.tar.gz"
  rm -rf "$PREFIX/opt/$name"
  tar -xzf "$TMP/nvim.tar.gz" -C "$PREFIX/opt"
  ln -sf "$PREFIX/opt/$name/bin/nvim" "$BIN/nvim"
  echo "installed $("$BIN/nvim" --version | head -1)"
fi

# --- lazygit ----------------------------------------------------------------
say "lazygit"
if command -v lazygit >/dev/null; then
  echo "already installed: $(lazygit --version | head -1)"
else
  tag="$(latest_tag jesseduffield/lazygit)"
  curl -fsSL -o "$TMP/lazygit.tar.gz" \
    "https://github.com/jesseduffield/lazygit/releases/download/$tag/lazygit_${tag#v}_Linux_${LG_ARCH}.tar.gz"
  tar -xzf "$TMP/lazygit.tar.gz" -C "$TMP" lazygit
  install -m 755 "$TMP/lazygit" "$BIN/lazygit"
  echo "installed lazygit $tag"
fi

# --- tree-sitter CLI (nvim-treesitter builds parsers with it) ---------------
say "tree-sitter-cli"
if command -v tree-sitter >/dev/null; then
  echo "already installed: $(tree-sitter --version)"
else
  npm install -g --prefix "$PREFIX" tree-sitter-cli
fi

# --- win32yank: clipboard bridge between nvim and Windows -------------------
say "win32yank"
if [ "$YANK" = 0 ]; then
  echo "skipped (no arm64 build); nvim falls back to clip.exe"
elif command -v win32yank.exe >/dev/null; then
  echo "already installed"
else
  curl -fsSL -o "$TMP/win32yank.zip" "https://github.com/equalsraf/win32yank/releases/latest/download/win32yank-x64.zip"
  unzip -oq "$TMP/win32yank.zip" win32yank.exe -d "$TMP"
  install -m 755 "$TMP/win32yank.exe" "$BIN/win32yank.exe"
  echo "installed win32yank.exe"
fi

# --- summary ----------------------------------------------------------------
say "check"
case ":$PATH:" in
  *":$BIN:"*) ;;
  *) echo "WARNING: $BIN is not on PATH. Add this to ~/.bashrc:  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
for t in nvim git rg fd fzf lazygit gcc make node npm tree-sitter clangd xclip win32yank.exe; do
  if command -v "$t" >/dev/null; then printf '  ok       %s\n' "$t"; else printf '  MISSING  %s\n' "$t"; fi
done

cat <<'MSG'

Done. Remaining manual steps:
  - Install a Nerd Font on the Windows side and select it in Windows Terminal (WSL has no fonts of its own).
  - ./install.sh to symlink the nvim config, then run nvim and :Lazy restore, :LazyHealth.
MSG
