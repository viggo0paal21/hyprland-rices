-- float.lua - Super + V: float the window, the first time at 5:3 in the center

local M = {}
local FLOAT_SHARE = 0.5 -- width = 50 % of the screen width
local already_floated = {} -- memory: which windows have floated before

function M.toggle()
	local w = hl.get_active_window()
	if not w then
		return
	end
	-- already floating -> back to normal tiling
	if w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "unset" }))
		return
	end
	hl.dispatch(hl.dsp.window.float({ action = "set" }))
	-- floated before? Hyprland restores size and position by itself
	if already_floated[w.address] then
		return
	end
	already_floated[w.address] = true
	-- first time: 5:3 in the center
	local m = w.monitor
	local width = math.floor(m.width / m.scale * FLOAT_SHARE)
	local height = math.floor(width * 3 / 5)
	hl.dispatch(hl.dsp.window.resize({ x = width, y = height, relative = false }))
	hl.dispatch(hl.dsp.window.center())
end

-- window closed -> remove it from memory
hl.on("window.close", function(w)
	already_floated[w.address] = nil
end)

return M
