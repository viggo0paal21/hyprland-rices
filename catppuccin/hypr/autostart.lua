-- autostart.lua - programs at login (nothing about looks)

hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprpolkitagent") -- password prompt for admin actions
	hl.exec_cmd("swaync") -- notifications (Super+Home scanout check)
	hl.exec_cmd("swayosd-server") -- volume popup (volume keys)
	hl.exec_cmd("wl-paste --watch cliphist store") -- clipboard history (Super+Shift+V)
	hl.exec_cmd("waybar") -- status bar
	hl.exec_cmd("awww-daemon") -- wallpaper daemon
	hl.exec_cmd("sh -c 'sleep 1 && waypaper --restore'") -- last wallpaper from waypaper
	hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/app-themes watch") -- app colours follow the theme
end)
