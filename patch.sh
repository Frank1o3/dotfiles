#!/usr/bin/env bash
set -euo pipefail

if (( EUID != 0 )); then
    if ! command -v sudo >/dev/null 2>&1; then
        printf 'patch.sh needs root privileges, but sudo was not found.\n' >&2
        exit 1
    fi
    exec sudo -- "$(realpath -- "$0")" "$@"
fi

target_user=${SUDO_USER:-}
if [[ -z "$target_user" || "$target_user" == root ]]; then
    printf 'Run this script as your desktop user so it can grant access to that account.\n' >&2
    exit 1
fi
if ! getent passwd "$target_user" >/dev/null; then
    printf 'Could not find the invoking user account: %s\n' "$target_user" >&2
    exit 1
fi

printf 'Installing I2C tools...\n'
pacman -S --needed --noconfirm i2c-tools

for group in i2c video; do
    if ! getent group "$group" >/dev/null; then
        groupadd --system "$group"
    fi
    usermod -aG "$group" "$target_user"
done

rules_file=/etc/udev/rules.d/90-dotfiles-display-permissions.rules
install -d -m 0755 /etc/udev/rules.d
rules_tmp=$(mktemp)
trap 'rm -f "$rules_tmp"' EXIT
cat >"$rules_tmp" <<'EOF'
# Let members of i2c use I2C adapters for monitor DDC/CI control.
SUBSYSTEM=="i2c-dev", KERNEL=="i2c-[0-9]*", GROUP="i2c", MODE="0660"

# Let members of video write kernel backlight brightness values.
ACTION=="add", SUBSYSTEM=="backlight", RUN+="/usr/bin/chgrp video $sys$devpath/brightness", RUN+="/usr/bin/chmod g+w $sys$devpath/brightness"
EOF
install -o root -g root -m 0644 "$rules_tmp" "$rules_file"

printf 'Reloading udev rules and applying them to connected devices...\n'
udevadm control --reload-rules
udevadm trigger --action=add --subsystem-match=i2c-dev
udevadm trigger --action=add --subsystem-match=backlight
udevadm settle

printf '\nConfigured display permissions for %s.\n' "$target_user"
printf 'Account groups: '
id -nG "$target_user"
printf 'I2C devices:\n'
found_i2c=false
for device in /dev/i2c-*; do
    [[ -e "$device" ]] || continue
    found_i2c=true
    stat -c '  %A %U:%G %n' "$device"
done
if [[ "$found_i2c" == false ]]; then
    printf '  No /dev/i2c-* devices are currently present.\n'
fi

shopt -s nullglob
backlights=(/sys/class/backlight/*)
if ((${#backlights[@]} == 0)); then
    printf 'No kernel backlight device is currently exposed.\n'
else
    printf 'Backlight brightness permissions:\n'
    for device in "${backlights[@]}"; do
        if [[ -e "$device/brightness" ]]; then
            stat -c '  %A %U:%G %n' "$device/brightness"
        fi
    done
fi

printf '\nLog out of the desktop session and back in before restarting Quickshell.\n'

sudo install -d -o "$target_user" -g "$target_user" -m 0755 \
  /home/"$target_user"/.local \
  /home/"$target_user"/.local/state \
  /home/"$target_user"/.local/state/paru
sudo chown -R "$target_user":"$target_user" /home/"$target_user"/.local/state/paru
sudo /usr/local/lib/veyra/firstboot-aur.sh