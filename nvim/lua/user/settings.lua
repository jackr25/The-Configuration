-- Machine settings: one place for values that differ between computers.
--
-- Precedence (later wins):
--   1. defaults below
--   2. per-OS defaults below (windows / macos / linux / wsl)
--   3. lua/user/local.lua on this machine (gitignored; copy local.example.lua)
--
-- Read with require("user.settings").<key>.
local platform = require("user.platform")

local defaults = {
  -- Format on save. Off: saves reformatted hand-formatted C++ files.
  autoformat = false,

  -- Shell for :terminal and :!. nil = Neovim's default ($SHELL, or cmd.exe on Windows).
  -- "git-bash" = Git Bash found from git on PATH (Windows only).
  -- Any other string = path or name of a POSIX shell.
  shell = nil,

  -- Local autocomplete from a llama.cpp server (lua/plugins/local-fim.lua).
  local_fim = {
    enabled = false,
    endpoint = "http://127.0.0.1:8012/infill",
  },

  -- Cortex-M debugging (lua/plugins/dap-cortex.lua).
  cortex = {
    -- GDB with the DAP interpreter (GDB 14+, built with Python). First one on PATH wins.
    gdb = { "arm-none-eabi-gdb-py", "arm-none-eabi-gdb", "gdb-multiarch" },
    -- Python install for GDB only (PYTHONHOME + PATH). nil = leave the environment alone.
    gdb_python_home = nil,
    -- Default OpenOCD probe/target when .debug-presets.json gives none.
    interface = "interface/stlink.cfg",
    target = "target/stm32f4x.cfg",
    port = 3333,
  },
}

local os_defaults = {
  windows = {
    shell = "git-bash",
    cortex = {
      -- The Arm GNU Windows build of arm-none-eabi-gdb-py links python38.dll.
      gdb_python_home = vim.env.LOCALAPPDATA
        and platform.path(vim.env.LOCALAPPDATA, "Programs", "Python", "Python38"),
    },
  },
  macos = {
    local_fim = { enabled = true },
  },
  linux = {},
  wsl = {},
}

local settings = vim.tbl_deep_extend("force", defaults, os_defaults[platform.os] or {})

-- Per-machine overrides. A missing file is fine; a broken one is reported, not fatal.
local ok, local_settings = pcall(require, "user.local")
if ok and type(local_settings) == "table" then
  settings = vim.tbl_deep_extend("force", settings, local_settings)
elseif not ok and not tostring(local_settings):find("module 'user.local' not found", 1, true) then
  vim.schedule(function()
    vim.notify("lua/user/local.lua: " .. tostring(local_settings), vim.log.levels.WARN)
  end)
end

-- Lists replace rather than merge (tbl_deep_extend merges list indexes).
if ok and type(local_settings) == "table" and local_settings.cortex and local_settings.cortex.gdb then
  settings.cortex.gdb = local_settings.cortex.gdb
end

return settings
