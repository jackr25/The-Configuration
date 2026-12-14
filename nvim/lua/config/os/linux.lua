-- Linux-only options (not WSL; see wsl.lua). Loaded from config/options.lua.
-- Clipboard: Neovim picks wl-copy (Wayland) or xclip/xsel (X11) by itself. Install one of them.

-- Omarchy ships lua/config/remote_clipboard.lua (clipboard over SSH/tmux via OSC 52).
-- Use it when present; other Linux machines skip this.
local ok, remote_clipboard = pcall(require, "config.remote_clipboard")
if ok then
  remote_clipboard.setup()
end
