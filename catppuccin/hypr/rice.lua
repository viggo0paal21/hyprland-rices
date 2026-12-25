local colors = dofile(os.getenv("HOME") .. "/.config/themes/current/colors.lua")

local accent = colors.accent

hl.config({
	general = {
		border_size = 3,

		gaps_in = 10,
		gaps_out = { top = 10, right = 20, bottom = 20, left = 20 },

		col = {
			active_border = accent,
			inactive_border = colors.surface,
		},
	},

	decoration = {

		rounding = 15,

		shadow = {
			enabled = false,
		},

		blur = {
			enabled = false,
			size = 4,
			passes = 4,
		}
	},
})

hl.window_rule({ match = { float = false, workspace = "w[tv1]" }, border_color = colors.surface })
hl.window_rule({ match = { float = false, workspace = "f[1]" }, border_color = colors.surface })
