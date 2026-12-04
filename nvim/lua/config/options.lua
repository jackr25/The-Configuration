-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Do not format on save. A save reformatted whole C++ files that use hand-formatted style.
-- Format on demand with <leader>cf. Toggle with <leader>uf.
vim.g.autoformat = false

-- Use Git Bash for :terminal and shell commands.
-- Found from git.exe on PATH (Git\cmd\git.exe -> Git\bin\bash.exe), so the same file works on
-- every machine whatever the user name or install location. Falls back to the default shell.
local function git_bash()
  local git = vim.fn.exepath("git")
  if git == "" then
    return nil
  end
  local dir = vim.fs.dirname(git)
  for _ = 1, 3 do
    dir = vim.fs.dirname(dir)
    local bash = vim.fs.joinpath(dir, "bin", "bash.exe")
    if vim.fn.executable(bash) == 1 then
      return vim.fs.normalize(bash)
    end
  end
end

local bash = vim.fn.has("win32") == 1 and git_bash()
if bash then
  vim.opt.shell = bash
  vim.opt.shellcmdflag = "-c"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
  vim.opt.shellredir = ">%s 2>&1"
  vim.opt.shellpipe = "2>&1| tee"
end
