#!/usr/bin/env bash
# macOS setup.
#   ./install_macos.sh             install apps with Homebrew, link configs
#   ./install_macos.sh --kanata    start Kanata at boot (uses sudo; do the driver step in README first)
#   ./install_macos.sh --no-kanata stop Kanata and remove it from boot
# Safe to re-run.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ "$(uname -s)" = Darwin ] || { echo "install_macos.sh is for macOS" >&2; exit 1; }

DAEMONS=/Library/LaunchDaemons
KANATA_LABEL=dev.kanata.kanata
VHID_LABEL=org.pqrs.Karabiner-VirtualHIDDevice-Daemon
VHID_BIN="/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon"

# write_daemon <label> <log> <program> [args...]
write_daemon() {
  local label="$1" log="$2" tmp arg; shift 2
  tmp="$(mktemp)"
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    echo '<plist version="1.0"><dict>'
    echo "  <key>Label</key><string>$label</string>"
    echo '  <key>ProgramArguments</key><array>'
    for arg in "$@"; do echo "    <string>$arg</string>"; done
    echo '  </array>'
    echo '  <key>RunAtLoad</key><true/>'
    # Restart after a crash, but not after Kanata's own exit chord (Ctrl+Space+Esc).
    echo '  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>'
    echo "  <key>StandardOutPath</key><string>$log</string>"
    echo "  <key>StandardErrorPath</key><string>$log</string>"
    echo '</dict></plist>'
  } > "$tmp"
  plutil -lint "$tmp" >/dev/null
  sudo launchctl bootout "system/$label" 2>/dev/null || true
  sudo install -o root -g wheel -m 644 "$tmp" "$DAEMONS/$label.plist"
  rm -f "$tmp"
  # bootout finishes in the background, so the first bootstrap can fail.
  sudo launchctl bootstrap system "$DAEMONS/$label.plist" 2>/dev/null ||
    { sleep 2; sudo launchctl bootstrap system "$DAEMONS/$label.plist"; }
  echo "started $label"
}

case "${1:-}" in
  --kanata)
    command -v kanata >/dev/null || { echo "kanata is missing; run ./install_macos.sh first" >&2; exit 1; }
    [ -x "$VHID_BIN" ] || { echo "Karabiner driver is missing; see 'Mac only: Kanata' in README.md" >&2; exit 1; }
    kanata --check -c "$ROOT/kanata/kanata_macos.kbd"
    # A copy owned by root: the daemon runs as root, and the macOS permission stays on one fixed path.
    sudo mkdir -p /usr/local/bin
    sudo install -o root -g wheel -m 755 "$(command -v kanata)" /usr/local/bin/kanata
    # Karabiner-Elements, if installed, already runs this daemon.
    if ! sudo launchctl list | grep 'org.pqrs.*VirtualHIDDevice-Daemon' >/dev/null; then
      write_daemon "$VHID_LABEL" /var/log/karabiner-vhid-daemon.log "$VHID_BIN"
    fi
    write_daemon "$KANATA_LABEL" /var/log/kanata.log /usr/local/bin/kanata -c "$ROOT/kanata/kanata_macos.kbd"
    echo "If keys are not remapped, check Input Monitoring for /usr/local/bin/kanata and /var/log/kanata.log"
    ;;
  --no-kanata)
    sudo launchctl bootout "system/$KANATA_LABEL" 2>/dev/null || true
    sudo rm -f "$DAEMONS/$KANATA_LABEL.plist"
    echo "Kanata is off"
    ;;
  "")
    command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh" >&2; exit 1; }
    brew bundle --file "$ROOT/Brewfile"
    "$ROOT/install.sh"
    echo
    echo "Now do the macOS steps in README.md (permissions, shortcuts, Kanata)."
    ;;
  *) sed -n '2,6p' "${BASH_SOURCE[0]}"; exit 1 ;;
esac
