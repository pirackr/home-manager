#!/usr/bin/env bash
# Mac-like screenshot for Hyprland — mimics Cmd+Shift+4 (region) / Cmd+Shift+3 (fullscreen)
#   region:     slurp -> grim -> ~/Pictures/Screenshots/Screenshot YYYY-MM-DD at HH.MM.SS.png
#   fullscreen: grim all outputs -> same location
# - copies to Wayland clipboard via wl-copy
# - notifies with thumbnail + "Open folder" action
# Usage: screenshot [region|fullscreen|full]
set -euo pipefail

MODE="${1:-region}"
DIR="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
# Fallback to XDG user dirs if configured
if command -v xdg-user-dir >/dev/null 2>&1; then
  XDG_PICS="$(xdg-user-dir PICTURES 2>/dev/null || true)"
  [[ -n "${XDG_PICS:-}" ]] && DIR="$XDG_PICS/Screenshots"
fi
mkdir -p "$DIR"

STAMP="$(date '+%Y-%m-%d at %H.%M.%S')"
FILE="$DIR/Screenshot $STAMP.png"
# Handle collision within same second (Mac would overwrite; we make it unique)
if [[ -e "$FILE" ]]; then
  i=1
  while [[ -e "$DIR/Screenshot $STAMP ($i).png" ]]; do ((i++)); done
  FILE="$DIR/Screenshot $STAMP ($i).png"
fi

# grim args: include cursor? Mac includes cursor in screenshot region? Keep without cursor for cleanliness.
# Use -l 0 (no compression) is default; keep default.

case "$MODE" in
  region|select|4)
    if ! command -v slurp >/dev/null 2>&1; then
      notify-send -u critical -a "Screenshot" "slurp not found" "Install slurp to select a region."
      exit 1
    fi
    # Mac-like crosshair: slurp dims background, shows dimensions. Catppuccin blue selection.
    # Exit cleanly if user cancels (Esc) — slurp returns non-zero.
    GEOM="$(slurp -d -c '#8caaeeff' -s '#8caaeebb' -w 2 -b '#1e1e2e66' 2>/dev/null || true)"
    if [[ -z "${GEOM:-}" ]]; then
      exit 0
    fi
    # Let Hyprland drop the slurp overlay before grim samples — otherwise the
    # dim/border/fill and dimension text get baked into the capture.
    sleep 0.15
    if ! grim -g "$GEOM" "$FILE"; then
      notify-send -u critical -a "Screenshot" "Capture failed" "grim -g failed"
      exit 1
    fi
    ;;
  fullscreen|full|3)
    if ! grim "$FILE"; then
      notify-send -u critical -a "Screenshot" "Capture failed" "grim failed"
      exit 1
    fi
    ;;
  *)
    echo "Usage: screenshot [region|fullscreen]" >&2
    exit 2
    ;;
esac

# Copy to clipboard (Wayland). Mac does this with Ctrl modifier; we always copy — the file is the source of truth,
# clipboard is a convenience. Failure is non-fatal.
if command -v wl-copy >/dev/null 2>&1; then
  wl-copy --type image/png < "$FILE" 2>/dev/null || true
fi

# Optional shutter sound (like Mac). Uses canberra if available, otherwise silent.
if command -v canberra-gtk-play >/dev/null 2>&1; then
  canberra-gtk-play -i camera-shutter 2>/dev/null || true
elif command -v paplay >/dev/null 2>&1 && [[ -f /usr/share/sounds/freedesktop/stereo/camera-shutter.oga ]]; then
  paplay /usr/share/sounds/freedesktop/stereo/camera-shutter.oga 2>/dev/null || true
fi

# Notify with thumbnail (non-blocking). File is already copied to clipboard.
if command -v notify-send >/dev/null 2>&1; then
  notify-send -a "Screenshot" -i "$FILE" -t 4000 "Screenshot saved" "$FILE" 2>/dev/null || true
fi

# For debugging / hyprctl exec, also echo path
echo "$FILE"
