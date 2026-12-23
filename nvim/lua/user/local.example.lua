-- Per-machine overrides. Copy to lua/user/local.lua (gitignored) and keep only what you change.
-- Anything here wins over the defaults in lua/user/settings.lua.
return {
  -- autoformat = true,

  -- shell = "git-bash",           -- Windows: Git Bash (the Windows default)
  -- shell = "/usr/bin/zsh",       -- any POSIX shell
  -- shell = "pwsh",               -- PowerShell 7

  -- local_fim = { enabled = true },   -- autocomplete from a local llama.cpp server (on by default on macOS)

  -- cortex = {
  --   gdb = { "C:/Arm/bin/arm-none-eabi-gdb-py.exe" },   -- list or single string
  --   gdb_python_home = "C:/Python38",
  --   interface = "interface/cmsis-dap.cfg",
  --   target = "target/stm32h7x.cfg",
  -- },
}
