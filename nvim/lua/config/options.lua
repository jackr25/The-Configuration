-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
--
-- Values that differ between machines live in lua/user/settings.lua (and lua/user/local.lua).
-- Options for one OS live in lua/config/os/<windows|macos|linux|wsl>.lua.
local platform = require("user.platform")
local settings = require("user.settings")

-- Do not format on save by default. A save reformatted whole C++ files that use hand-formatted style.
-- Format on demand with <leader>cf. Toggle with <leader>uf.
vim.g.autoformat = settings.autoformat

-- Shell for :terminal and shell commands (Git Bash on Windows, $SHELL elsewhere).
require("user.shell").setup(settings.shell)

-- OS-specific options.
require("config.os." .. platform.os)
