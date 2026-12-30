#!/bin/bash
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "Error: do not run as root - this fix is user-level." >&2
  exit 1
fi

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

SESSION_SCRIPT=/usr/lib/steamos/gamescope-session

undo() {
  rm -rf "$HOME/.config/systemd/user/gamescope-session.service.d" \
         "$HOME/.local/lib/gamescope-session-60hz" \
         "$HOME/.local/lib/gamescope-shim" \
         "$HOME/.config/gamescope/scripts/no-dynamic-refresh.lua"
  systemctl --user daemon-reload
  echo "Removed. Restart game mode to return to stock behavior."
}

if [[ "${1:-}" == "--undo" ]]; then
  undo
  exit 0
fi

if [[ $# -eq 0 ]]; then
  echo "1) Install the workaround"
  echo "2) Remove the workaround"
  read -rp "Choose [1/2]: " choice || choice=""
  case "$choice" in
    1) ;;
    2) undo; exit 0 ;;
    *) echo "Invalid choice." >&2; exit 1 ;;
  esac
fi

if [[ ! -x "$SESSION_SCRIPT" ]]; then
  echo "Error: $SESSION_SCRIPT not found - this does not look like a CachyOS Handheld game mode setup." >&2
  exit 1
fi

mkdir -p "$HOME/.config/systemd/user/gamescope-session.service.d" \
         "$HOME/.local/lib/gamescope-shim" \
         "$HOME/.config/gamescope/scripts"

cat > "$HOME/.config/systemd/user/gamescope-session.service.d/override.conf" <<'EOF'
[Service]
ExecStart=
ExecStart=%h/.local/lib/gamescope-session-60hz
EOF

cat > "$HOME/.local/lib/gamescope-session-60hz" <<'EOF'
#!/bin/bash
export PATH="$HOME/.local/lib/gamescope-shim:$PATH"
exec /usr/lib/steamos/gamescope-session "$@"
EOF
chmod +x "$HOME/.local/lib/gamescope-session-60hz"

cat > "$HOME/.local/lib/gamescope-shim/gamescope" <<'EOF'
#!/bin/bash
exec /usr/bin/gamescope -r 60 "$@"
EOF
chmod +x "$HOME/.local/lib/gamescope-shim/gamescope"

cat > "$HOME/.config/gamescope/scripts/no-dynamic-refresh.lua" <<'EOF'
local kd = gamescope.config.known_displays
if kd and kd.rogally_lcd then
    kd.rogally_lcd.dynamic_refresh_rates = nil
end
EOF

systemctl --user daemon-reload

echo "Installed. Restart game mode: fps will never exceed 60."
echo "To verify from desktop mode (terminal), run:"
echo "  journalctl --user -u gamescope-session.service | grep 'selecting mode'"
echo "Expected: only 1920x1080@60Hz, never 120 Hz."
