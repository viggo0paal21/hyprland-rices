-- fixes.lua - keeps apps working (nothing about looks)

-- mouse cursor: without it Hyprland shows its own logo as cursor
hl.env("XCURSOR_THEME", "Simp1e-Catppuccin-Mocha")
hl.env("HYPRCURSOR_THEME", "Simp1e-Catppuccin-Mocha")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- file dialogs of GTK apps through the portal
hl.env("GTK_USE_PORTAL", "1")

hl.config({
	misc = {
		force_default_wallpaper = 0, -- no Hyprland mascot as wallpaper
	},
})

-- apps can't maximize themselves
hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })

-- fixes dragging issues under XWayland
hl.window_rule({
	name = "fix-xwayland-drags",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})
