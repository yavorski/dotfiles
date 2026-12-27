#!/usr/bin/env bash
# Saves/restores monitor brightness for hypridle.
# Avoids brightnessctl -s overwriting the saved level on repeated idle timeouts
# while locked/asleep, and waits for the panel to wake after DPMS/sleep.

set -euo pipefail

# In-memory tmpfs, wiped on reboot
state="/tmp/hypridle-brightness"

restore() {
  [[ -f "$state" ]] || exit 0
  brightnessctl set "$(<"$state")"
  pidof hyprlock >/dev/null || rm -f "$state"
}

case "${1:-}" in
  (dim)
    [[ -f "$state" ]] || brightnessctl get > "$state"
    brightnessctl set "${2:-10%}"
    ;;
  (restore)
    restore
    ;;
  (wake)
    sleep 1 # wait for panel to wake after DPMS/sleep
    restore
    ;;
  (unlock)
    [[ -f "$state" ]] || exit 0
    brightnessctl set "$(<"$state")"
    rm -f "$state"
    ;;
  (*)
    echo "Usage: $0 {dim [level]|restore|wake|unlock}" >&2
    exit 1
    ;;
esac
