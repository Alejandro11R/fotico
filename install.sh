#!/usr/bin/env bash
# Installs fotico for your user, without sudo.   ./install.sh | ./install.sh --remove
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
BIN="$HOME/.local/bin"; DATA="${XDG_DATA_HOME:-$HOME/.local/share}/fotico"
case "${1:-}" in
  "") ;;
  --remove) rm -f "$BIN/fotico" "$DATA/fotico.qml"; rmdir "$DATA" 2>/dev/null || true
    echo "Removed. Your settings, if any, are still in ~/.config/fotico"; exit 0 ;;
  *) echo "Usage: ./install.sh [--remove]"; exit 2 ;;
esac
[[ $EUID -ne 0 ]] || { echo "Do not run it with sudo."; exit 1; }
python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' || { echo "Python 3.11 or newer is needed."; exit 1; }
install -Dm755 fotico "$BIN/fotico"
install -Dm644 fotico.qml "$DATA/fotico.qml"
for c in qs grim slurp; do command -v "$c" >/dev/null || echo "Missing: $c$([[ $c != qs ]] || echo ' (Quickshell)')"; done
command -v wl-copy >/dev/null || echo "Optional: wl-clipboard, to copy the picture"
echo "Done. Try it: ~/.local/bin/fotico area"
