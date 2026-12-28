#!/usr/bin/env sh

set -eu

IMAGE_PATH="${1:-$HOME/wallpapers/wallpaper.jpg}"
SETTINGS_FILE="$HOME/.config/quickshell/settings.ini"

read_setting() {
    awk -F= -v wanted="$1" '
        $1 == wanted {
            value = substr($0, index($0, "=") + 1)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", value)
            gsub(/^"|"$/, "", value)
            print value
            exit
        }
    ' "$SETTINGS_FILE" 2>/dev/null || true
}

STYLE="$(read_setting wallustStyle)"
EXTRACTION="$(read_setting wallustExtraction)"
STYLE="${STYLE:-dark}"
EXTRACTION="${EXTRACTION:-salience}"

case "$STYLE" in
    dark|light) ;;
    *) STYLE=dark ;;
esac

[ -f "$IMAGE_PATH" ] || exit 1
if ! command -v wallust >/dev/null 2>&1; then
    command -v notify-send >/dev/null 2>&1 && notify-send "Veyra Appearance" "Install wallust to generate a palette."
    exit 127
fi

case "$EXTRACTION" in
    salience|ansi|kmeans) ;;
    *) EXTRACTION=salience ;;
esac

# Wallust 4 separates the extraction palette from the dark/light style. Its
# v3 CLI used --colorspace / --backend for extraction and --palette for style.
if wallust run --help 2>&1 | grep -q -- '--style <STYLE>'; then
    wallust run "$IMAGE_PATH" --palette "$EXTRACTION" --style "$STYLE"
else
    case "$EXTRACTION" in
        salience)
            wallust run "$IMAGE_PATH" --colorspace salience --palette "$STYLE"
            ;;
        ansi)
            wallust run "$IMAGE_PATH" --colorspace lchansi --palette "$STYLE"
            ;;
        kmeans)
            wallust run "$IMAGE_PATH" --backend kmeans --palette "$STYLE"
            ;;
    esac
fi

# Hyprland and Quickshell can refresh live. The toolkit and login-theme files
# are regenerated too, for applications and greeters that read them on launch.
if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi
