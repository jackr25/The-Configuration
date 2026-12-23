# Neovim

LazyVim config shared by every machine (Windows, Linux, WSL, macOS). Needs Neovim 0.11+.

## Layout

| Path | What |
|---|---|
| `init.lua` | Bootstraps lazy.nvim (`lua/config/lazy.lua`) |
| `lazyvim.json` | Enabled LazyVim extras |
| `lazy-lock.json` | Pinned plugin versions. Run `:Lazy restore` after a pull, commit it after `:Lazy update` |
| `lua/config/options.lua` | Shared options. Reads settings, sets the shell, loads the OS file |
| `lua/config/os/<os>.lua` | Options for one OS: `windows`, `macos`, `linux`, `wsl` |
| `lua/config/keymaps.lua` | Arrow-key versions of hjkl binds, smart Enter between brackets |
| `lua/config/autocmds.lua` | Extra autocmds |
| `lua/plugins/*.lua` | Plugin specs, one file per area (`embedded.lua`, `dap-cortex.lua`, `local-fim.lua`) |
| `lua/user/platform.lua` | OS detection and path/executable helpers |
| `lua/user/settings.lua` | Values that differ by machine, with per-OS defaults |
| `lua/user/shell.lua` | Shell setup (Git Bash on Windows, `$SHELL` elsewhere, PowerShell if asked) |
| `lua/user/local.example.lua` | Template for per-machine overrides |

## Per-machine changes

Nothing machine-specific is committed. To change something on one computer:

- **Settings** (shell, format on save, GDB path, Python for GDB, default OpenOCD target):
  copy `lua/user/local.example.lua` to `lua/user/local.lua` and edit. It is gitignored.
- **Plugins** for one machine only: put specs in `lua/plugins/local/*.lua`. Also gitignored.

## Adding things

- A new tool or language: a new file in `lua/plugins/`, or an extra via `:LazyExtras`
  (that updates `lazyvim.json`, commit it).
- Something only one OS needs: `lua/config/os/<os>.lua`.
- A value that differs between machines: add a default to `lua/user/settings.lua`
  (and the OS table if it differs by OS), then read it with `require("user.settings")`.
- Check the OS in code with `require("user.platform")`: `.is_windows`, `.is_mac`, `.is_linux`,
  `.is_wsl`, or `.os`.

## Per-OS notes

- **Windows**: shell is Git Bash, found from `git` on PATH. Cortex-M GDB gets Python 3.8 from
  `%LOCALAPPDATA%\Programs\Python\Python38` (change with `cortex.gdb_python_home`).
- **Linux**: install `wl-clipboard` (Wayland) or `xclip` (X11) for the system clipboard.
- **WSL**: `win32yank.exe` on PATH is the best clipboard; without it `clip.exe` + PowerShell is used.
- **macOS**: set the terminal to send Option as Meta, or the `<A-Up>`/`<A-Down>` line moves won't fire
  (see `lua/config/os/macos.lua`).
- **Local autocomplete** (`local-fim.lua`): on by default on macOS. Run `llama-server --fim-qwen-3b-default`.
  Tab accepts, Shift+Tab accepts one line. Elsewhere set `local_fim = { enabled = true }` in `local.lua`.
- **Cortex-M debugging** (`:DebugFlash`, `:DebugAttach`, `:DebugFlashAttach`, `:DebugStop`): needs
  `openocd` and a GDB 14+ with Python on PATH. The first of `arm-none-eabi-gdb-py`,
  `arm-none-eabi-gdb`, `gdb-multiarch` is used; override with `cortex.gdb`.
