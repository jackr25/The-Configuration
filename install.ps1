<#
  dotfiles setup for Windows (work laptop + home desktop).
  Run from this folder in PowerShell:
      Set-ExecutionPolicy -Scope Process Bypass -Force
      .\install.ps1            # apps + configs
      .\install.ps1 -SkipApps  # configs only (e.g. after a git pull)

  Configs are symlinked so editing them here (and git pull) updates the live copy.
  Symlinks need Developer Mode (Settings > System > For developers) or an admin shell;
  otherwise the script falls back to copying and tells you.
#>
param([switch]$SkipApps)
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot

$Apps = @(
  'glzr-io.glazewm',            # tiling window manager
  'glzr-io.zebar',              # status bar (started by the GlazeWM config)
  'Microsoft.PowerToys',        # PowerToys Run launcher
  'Git.Git',
  'Neovim.Neovim',
  'Neovide.Neovide',            # GUI wrapper for file associations
  'BurntSushi.ripgrep.MSVC',    # live grep
  'sharkdp.fd',                 # file finder
  'junegunn.fzf',
  'JesseDuffield.lazygit',
  'zig.zig',                    # C compiler for treesitter parsers
  'OpenJS.NodeJS.LTS',          # needed for tree-sitter-cli
  'DEVCOM.JetBrainsMonoNerdFont'
)

function Install-Apps {
  foreach ($id in $Apps) {
    Write-Host "==> $id" -ForegroundColor Cyan
    winget install --id $id -e --accept-package-agreements --accept-source-agreements
  }
  # pick up PATH changes from the installs above
  $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
  npm install -g tree-sitter-cli
}

$script:Copied = @()
function Link-Config([string]$Source, [string]$Target) {
  $src = Join-Path $Root $Source
  New-Item -ItemType Directory -Force -Path (Split-Path $Target) | Out-Null
  if (Test-Path $Target) {
    $item = Get-Item $Target -Force
    if ($item.LinkType -eq 'SymbolicLink' -and $item.Target -eq $src) { Write-Host "ok   $Target"; return }
    $bak = "$Target.bak-$(Get-Date -Format yyyyMMddHHmmss)"
    Move-Item $Target $bak
    Write-Host "bak  $Target -> $bak" -ForegroundColor Yellow
  }
  try {
    New-Item -ItemType SymbolicLink -Path $Target -Target $src | Out-Null
    Write-Host "link $Target" -ForegroundColor Green
  } catch {
    Copy-Item $src $Target -Recurse
    $script:Copied += $Target
    Write-Host "copy $Target (no symlink permission)" -ForegroundColor Yellow
  }
}

if (-not $SkipApps) { Install-Apps }

# GlazeWM
Link-Config 'glazewm\config.yaml' "$HOME\.glzr\glazewm\config.yaml"

# Zebar
Link-Config 'zebar\settings.json' "$HOME\.glzr\zebar\settings.json"

# clangd
Link-Config 'clangd\config.yaml' "$env:LOCALAPPDATA\clangd\config.yaml"

# Neovim: the whole config folder (LazyVim, extras list, plugins, lazy-lock.json).
# An existing %LOCALAPPDATA%\nvim is backed up first. Plugins live in nvim-data, not here.
Link-Config 'nvim' "$env:LOCALAPPDATA\nvim"

# Neovim as the editor for git and anything that reads EDITOR
git config --global core.editor nvim
[Environment]::SetEnvironmentVariable('EDITOR', 'nvim', 'User')

Write-Host ""
if ($script:Copied.Count) {
  Write-Host "Copied instead of linked (re-run -SkipApps after git pull, or enable Developer Mode):" -ForegroundColor Yellow
  $script:Copied | ForEach-Object { Write-Host "  $_" }
}
Write-Host @"

Done. Manual steps left (see README.md):
  1. hyperenable (Office-key fix): admin PowerShell, run its install.ps1. Then sign out and in.
  2. PowerToys Run: set activation shortcut to Win+Ctrl+Alt+Space.
  3. Windows keyboard layout: English (US) QWERTY only.
  4. Start GlazeWM (and set it to launch on startup in its tray menu).
  5. Open nvim once and let plugins install (extras are already chosen in lazyvim.json),
     then run :Lazy restore to match lazy-lock.json, and :LazyHealth.
  6. Laptop only: Kanata (see README).
"@ -ForegroundColor Cyan
