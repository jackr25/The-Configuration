# The Configuration

One set of keybinds and configs across Windows, Linux/WSL and macOS, mirroring Omarchy.

Keyboard-first setup: Colemak in the keyboard (Windows stays US QWERTY), GlazeWM driven by a
WM key (Ctrl+Alt+Win), AeroSpace on macOS with the same key (Ctrl+Option+Cmd), and Neovim (LazyVim) as the editor.

## Layout

| Path | Goes to | What |
|---|---|---|
| `glazewm/config.yaml` | `%USERPROFILE%\.glzr\glazewm\config.yaml` | GlazeWM: WM-key binds mirroring Omarchy, 10px gaps, hidden title bars, 90% unfocused |
| `aerospace/aerospace.toml` | `~/.config/aerospace/aerospace.toml` (macOS) | AeroSpace: the GlazeWM binds on macOS |
| `Brewfile` | | macOS apps, installed by `install_macos.sh` |
| `zebar/settings.json` | `%USERPROFILE%\.glzr\zebar\settings.json` | Zebar: starts the `y4m3.tokyo-silence` bar (26px, docked top). Install the pack from the Zebar marketplace first |
| `nvim/` | `%LOCALAPPDATA%\nvim` (Windows), `~/.config/nvim` (Linux, WSL, macOS) | LazyVim config, same on every OS. See [nvim/README.md](nvim/README.md) |
| `nvim/lua/config/keymaps.lua` | | Arrow-key versions of hjkl binds; Enter between brackets opens an indented line |
| `nvim/lua/config/options.lua` | | No format-on-save; Git Bash as the shell on Windows, `$SHELL` elsewhere |
| `nvim/lua/user/` | | OS detection and per-machine settings (`local.lua`, gitignored) |
| `nvim/lua/plugins/embedded.lua` | | clangd for GCC/cross toolchains, finds `cmake-build-*`/`build*` databases; treesitter for devicetree/Kconfig |
| `nvim/lua/plugins/dap-cortex.lua` | | Cortex-M debugging: `:DebugFlash`, `:DebugAttach`, `:DebugFlashAttach`, `:DebugStop` via OpenOCD + GDB DAP |
| `nvim/lua/plugins/local-fim.lua` | | Local autocomplete through llama.cpp. On by default on macOS only |
| `clangd/config.yaml` | `%LOCALAPPDATA%\clangd\config.yaml`, `~/.config/clangd/` (Linux), `~/Library/Preferences/clangd/` (macOS) | Strips GCC-only flags clangd rejects |
| `kanata/kanata.kbd` | next to `kanata_windows_wintercept_x64.exe` | Laptop built-in keyboard only: Colemak, Caps = Esc/Nav, WM on left Alt |
| `kanata/kanata_macos.kbd` | read in place by the Kanata daemon | MacBook built-in keyboard only: Colemak, Caps = Esc/Nav, WM on left Command |
| `keyboards/go60-colemak-wm.json` | MoErgo Layout Editor | Go60 layout (import + flash) |
| `keyboards/q13-colemak-wm.json` | Keychron Launcher | Q13 Ultra layout (Mac/Win switch = Omarchy/Windows) |

## Setup

macOS (needs [Homebrew](https://brew.sh)):

```sh
./install_macos.sh         # apps + links, then see "macOS steps"
```

Linux, WSL:

```sh
./install_wsl.sh           # WSL/Ubuntu only: installs nvim and its tooling (--embedded adds gdb/openocd/cmake)
./install.sh               # links nvim and clangd configs
```

Windows:

```powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\install.ps1              # installs apps with winget, links configs
.\install.ps1 -SkipApps    # after a git pull, just re-link configs
```

Turn on Developer Mode first (Settings > System > For developers) so configs are symlinked
instead of copied. Then a `git pull` updates both machines' live configs.

## Manual steps

1. **Office-key fix (hyperenable).** WM+Shift is Ctrl+Alt+Shift+Win, which Windows reserves.
   Download hyperenable from https://github.com/midrare/hyperenable/releases, then in an
   *admin* PowerShell in its folder:
   `Set-ExecutionPolicy Bypass -Scope Process -Force; ./install.ps1 -action install -exe "./hyperenable.exe"`
   Sign out and back in. Test: WM+Shift+N should move a window, not open OneNote.
2. **PowerToys Run** activation shortcut: Win+Ctrl+Alt+Space (the Go60's ← ↓ → combo and the
   Q13's M1 key send it).
3. **Keyboard layout:** Settings > Time & language > Language & region: keep only English (US) - US.
4. **GlazeWM:** start it, enable "run on startup" from its tray menu. Zebar starts from the config.
5. **Neovim:** run `nvim` and let plugins install. Extras are already listed in `nvim/lazyvim.json`
   (claudecode, dap.core, clangd, cmake, git, python, rust, svelte, yaml). Run `:Lazy restore`
   so both machines use the plugin versions in `lazy-lock.json`, then `:LazyHealth`.
   After updating plugins with `:Lazy update`, commit `lazy-lock.json`.
   Set your terminal font to JetBrainsMono Nerd Font.
   Per-machine tools some extras need (install where you use them):
   - Rust: `winget install Rustlang.Rustup`
   - claudecode: the Claude Code CLI on PATH
   - Cortex-M debugging: `openocd` and `arm-none-eabi-gdb-py` on PATH (GDB 14+), plus Python 3.8 in
     `%LOCALAPPDATA%\Programs\Python\Python38` for the Arm GDB build. Presets come from a
     `.debug-presets.json` in the project.
6. **Default apps:** Settings > Apps > Default apps > Visual Studio Code, switch each file type to Neovide.
7. **CMake projects:** add `set(CMAKE_EXPORT_COMPILE_COMMANDS ON)` so clangd has a database.

### Laptop only: Kanata

1. Download the latest kanata Windows zip from https://github.com/jtroo/kanata/releases.
2. Install the Interception driver from the zip: admin shell, `install-interception.exe /install`, reboot.
   Known issue: Interception can stop all keyboards/mice until reboot after lots of USB
   plugging (docking). If that bites, use plain `kanata.exe` and Nav+\ (QWERTY passthrough)
   while the Go60 is plugged in.
3. Put `kanata_windows_wintercept_x64.exe`, `interception.dll` and `kanata.kbd` in one folder.
4. Run it once, press a laptop key, copy the hwid from the log into
   `windows-interception-keyboard-hwids` in `kanata.kbd`. Until then it remaps *every* keyboard.
5. Restart kanata. Add a Task Scheduler task "At log on", "Run with highest privileges".

## macOS steps

1. **AeroSpace:** open it once and allow it under Privacy & Security > Accessibility.
2. **Input source:** keep only *U.S.* Colemak comes from the keyboard or Kanata.
3. **Free Ctrl+arrows:** System Settings > Keyboard > Keyboard Shortcuts > Mission Control: turn off
   Mission Control, Application windows, and Move left/right a space. Neovim uses these keys.
4. **Launcher:** in Keyboard Shortcuts > Spotlight (or in Raycast), set Ctrl+Option+Cmd+Space.
5. **Ghostty:** add `macos-option-as-alt = true` and `font-family = JetBrainsMono Nerd Font` to its config.
6. **Local autocomplete:** run `llama-server --fim-qwen-3b-default` and leave it running while you code.
7. **External keyboards:** Q13: keep the Mac/Win switch on **Windows**, because the Mac side sends plain
   Super. Go60: use the Base layer, not Omarchy mode. Their cut/copy/paste keys still send Ctrl, so in
   Mac apps use Cmd (Go60: tap WM, then the letter).

### Mac only: Kanata (built-in keyboard)

1. Install the Karabiner driver that matches your Kanata version (`kanata --version`). 1.13 needs
   [v8.0.0](https://github.com/pqrs-org/Karabiner-DriverKit-VirtualHIDDevice/releases/tag/v8.0.0). Then:
   `sudo /Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager forceActivate`
   and turn it on in System Settings > General > Login Items & Extensions > Driver Extensions.
2. Run `sudo kanata --list` and check that the name in `kanata_macos.kbd` matches the built-in keyboard.
3. `./install_macos.sh --kanata`, then allow `/usr/local/bin/kanata` in Privacy & Security under both
   Input Monitoring and Accessibility. Run it again after `brew upgrade kanata`.
4. Keep this repo out of Desktop, Documents and Downloads, or the daemon may not be allowed to read it.

Way out if typing goes wrong: Caps+\ gives plain QWERTY, Ctrl+Space+Esc (physical keys) quits Kanata,
`./install_macos.sh --no-kanata` removes it.

| MacBook key | Does |
|---|---|
| left Command | hold = WM (Ctrl+Option+Cmd), tap = Cmd for the next key |
| right Command | Backspace |
| right Option | Cmd |
| Caps Lock | tap = Esc, hold = Nav layer (F1-F12 there too, except F5/F6) |

## Keyboard cheat sheet

https://claude.ai/artifact/8fYwhDGCUjA63hVYn8yLCh (Go60 layers, WM keys, combos)
