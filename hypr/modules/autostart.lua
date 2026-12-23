-- =========================================================
-- AUTOSTART
-- =========================================================

return function(WALLPAPER_DIR)
	hl.on("hyprland.start", function()
		-- Update D-Bus / systemd activation environment
		-- so applications inherit the current session variables.
		hl.exec_cmd(
			"dbus-update-activation-environment --systemd --all"
		)

		-- GTK theme
		hl.exec_cmd(
			"gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark"
		)

		-- Icon theme
		hl.exec_cmd(
			"gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark"
		)

		-- Cursor theme
		hl.exec_cmd(
			"gsettings set org.gnome.desktop.interface cursor-theme catppuccin-mocha-dark-cursors"
		)

		-- Start wallpaper daemon
		hl.exec_cmd(
			"sh -c 'pgrep -x awww-daemon >/dev/null || awww-daemon >/dev/null 2>&1 &'"
		)

		-- Give the daemon a moment to initialize before setting the wallpaper
		local home = os.getenv("HOME") or "/home/default"
		local palette_script = home .. "/.config/quickshell/scripts/apply-palette.sh"
		hl.exec_cmd(
			"sleep 0.5 && (command -v wallust >/dev/null 2>&1 && '" .. palette_script .. "' '" .. WALLPAPER_DIR .. "/wallpaper.jpg'; awww img '" .. WALLPAPER_DIR .. "/wallpaper.jpg')"
		)

		-- QuickShell
		hl.exec_cmd(
			"sh -c 'pgrep -x quickshell >/dev/null || quickshell >/dev/null 2>&1 &'"
		)

		-- Show the post-install AUR work in a Kitty window on the first login.
		hl.exec_cmd(
			"sh -c 'if [ -x /usr/local/lib/veyra/firstboot-launch.sh ]; then /usr/local/lib/veyra/firstboot-launch.sh >/dev/null 2>&1 & fi'"
		)

		-- Idle management (lock / dpms off / suspend on timers)
		hl.exec_cmd(
			"sh -c 'pgrep -x hypridle >/dev/null || hypridle >/dev/null 2>&1 &'"
		)
	end)
end
