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
    salience)
        exec wallust run "$IMAGE_PATH" --colorspace salience --palette "$STYLE"
        ;;
    ansi)
        exec wallust run "$IMAGE_PATH" --colorspace lchansi --palette "$STYLE"
        ;;
    kmeans)
        exec wallust run "$IMAGE_PATH" --backend kmeans --palette "$STYLE"
        ;;
    *)
        exec wallust run "$IMAGE_PATH" --colorspace salience --palette "$STYLE"
        ;;
esac
