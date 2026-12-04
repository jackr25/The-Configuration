-- WSL-only options. Loaded from config/options.lua.

-- Clipboard: Neovim uses win32yank.exe on its own when it is on PATH (best: fast, keeps line endings).
-- Without it, and with no Linux clipboard tool, fall back to the Windows tools that every WSL has.
local function has(cmd)
  return vim.fn.executable(cmd) == 1
end
local linux_tool = (vim.env.WAYLAND_DISPLAY and has("wl-copy")) or (vim.env.DISPLAY and (has("xclip") or has("xsel")))
if not has("win32yank.exe") and not linux_tool and has("clip.exe") then
  local paste = {
    "powershell.exe",
    "-NoLogo",
    "-NoProfile",
    "-Command",
    '[Console]::Out.Write($(Get-Clipboard -Raw).ToString().Replace("`r", ""))',
  }
  vim.g.clipboard = {
    name = "WslClipboard",
    copy = { ["+"] = "clip.exe", ["*"] = "clip.exe" },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
end
