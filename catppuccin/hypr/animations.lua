local tempo = 2.75

hl.animation({ leaf = "global", enabled = true, speed = 8 / tempo, bezier = "default" })

--[[
-- ==== ANIMATIONS (old glass rice, with overshoot) ==== --
hl.curve("wind", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("winIn", { type = "bezier", points = { { 0.1, 1.1 }, { 0.1, 1.1 } } })
hl.curve("winOut", { type = "bezier", points = { { 0.3, -0.3 }, { 0, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })

-- speed = duration in tenths of a second, divided by tempo: tempo 1.5 = everything 1.5x faster
hl.animation({ leaf = "windows", enabled = true, speed = 6 / tempo, bezier = "wind", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 6 / tempo, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5 / tempo, bezier = "winOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5 / tempo, bezier = "wind", style = "slide" })
hl.animation({ leaf = "layers", enabled = true, speed = 6 / tempo, bezier = "wind", style = "popin 90%" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 6 / tempo, bezier = "winIn", style = "popin 90%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 5 / tempo, bezier = "winOut", style = "popin 90%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5 / tempo, bezier = "wind" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03 / tempo, bezier = "almostLinear" })
]]

-- ==== BORDER FIX ==== --
-- When a second window opens next to a window that was alone, Hyprland takes
-- the surface0 rule color away from the old window and fades its border
-- starting from the bright accent color. That is the short flash.
-- So exactly then the border fade is switched off for a moment.

hl.curve("smartBorderFade", { type = "bezier", points = { { 0.25, 0.1 }, { 0.25, 1 } } })
local border_fade = { leaf = "border", enabled = true, speed = 6 / tempo, bezier = "smartBorderFade" }
hl.animation(border_fade)

-- true if `old` was the only tiled window on its workspace (or maximized) before `new` opened
-- true if `old` was the only tiled window on its workspace (or maximized) before `new` opened
local function was_alone(old, new)
	if not old or not new or old.address == new.address then
		return false
	end
	if old.floating or new.floating then
		return false
	end
	if not old.workspace or not new.workspace or old.workspace.id ~= new.workspace.id then
		return false
	end
	if (old.fullscreen or 0) ~= 0 then
		return true
	end
	for _, w in ipairs(hl.get_workspace_windows(old.workspace)) do
		if w.address ~= old.address and w.address ~= new.address and not w.floating and not w.hidden then
			return false -- another tiled window was there: no flash
		end
	end
	return true
end

local pause_id = 0 -- counts the pauses, so only the newest one switches the fade back on

-- "open_early" comes before the focus moves, so the old window is still the active one
hl.on("window.open_early", function(new)
	if not was_alone(hl.get_active_window(), new) then
		return
	end

	pause_id = pause_id + 1
	local this_pause = pause_id
	hl.animation({ leaf = "border", enabled = false })
	hl.timer(function()
		if this_pause ~= pause_id then
			return
		end
		hl.animation(border_fade)
	end, { timeout = 200, type = "oneshot" })
end)
