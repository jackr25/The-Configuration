-- Pick the shell for :terminal, :! and system() from the "shell" setting.
local platform = require("user.platform")
local M = {}

-- Git Bash from git on PATH (Git\cmd\git.exe -> Git\bin\bash.exe), so no user name
-- or install path is hard-coded.
function M.git_bash()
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

local function use_posix_on_windows(sh)
  vim.opt.shell = sh
  vim.opt.shellcmdflag = "-c"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
  vim.opt.shellredir = ">%s 2>&1"
  vim.opt.shellpipe = "2>&1| tee"
end

-- From :help shell-powershell
local function use_powershell(sh)
  vim.opt.shell = sh
  vim.opt.shellcmdflag =
    "-NoLogo -NonInteractive -ExecutionPolicy RemoteSigned -Command [Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();$PSDefaultParameterValues['Out-File:Encoding']='utf8';Remove-Alias -Force -ErrorAction SilentlyContinue tee;"
  vim.opt.shellredir = '2>&1 | %%{ "$_" } | Out-File %s; exit $LastExitCode'
  vim.opt.shellpipe = '2>&1 | %%{ "$_" } | tee %s; exit $LastExitCode'
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
end

---@param choice string|nil the "shell" setting
function M.setup(choice)
  if not choice then
    return
  end
  if choice == "git-bash" then
    if not platform.is_windows then
      return -- the setting only means something on Windows; keep $SHELL elsewhere
    end
    local bash = M.git_bash()
    if bash then
      use_posix_on_windows(bash)
    end
    return
  end
  if vim.fn.executable(choice) == 0 then
    vim.schedule(function()
      vim.notify("shell setting: '" .. choice .. "' is not executable; keeping the default", vim.log.levels.WARN)
    end)
    return
  end
  local name = vim.fs.basename(choice):lower():gsub("%.exe$", "")
  if name == "pwsh" or name == "powershell" then
    use_powershell(choice)
  elseif platform.is_windows then
    use_posix_on_windows(choice)
  else
    vim.opt.shell = choice
  end
end

return M
