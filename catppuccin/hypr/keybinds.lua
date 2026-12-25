-- keybinds.lua - all shortcuts

local mod = "SUPER"
local terminal = "kitty"
local filemanager = "nautilus"
local menu = "rofi -show drun"

local focus = require("focus") -- scripts/focus.lua
local float = require("float") -- scripts/float.lua

-- ==== APPS ==== --
hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + E", hl.dsp.exec_cmd(filemanager))
hl.bind(mod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"))

hl.bind(mod .. " + T", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/rice-theme"))

hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | rofi -dmenu -display-columns 2 | cliphist decode | wl-copy"))
hl.bind(mod .. " + Home", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/check-direct-scanout"))

-- ==== SCREENSHOTS ==== --
hl.bind(mod .. " + SHIFT + S", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim -g "$(slurp)" "$f" && wl-copy < "$f"]]))
hl.bind("Print", hl.dsp.exec_cmd([[f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; grim "$f" && wl-copy < "$f"]]))

-- ==== WINDOWS ==== --
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + C", hl.dsp.window.kill())
hl.bind(mod .. " + M", hl.dsp.exit())
hl.bind(mod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mod .. " + V", float.toggle)
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + S", hl.dsp.workspace.toggle_special("special1"))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ==== FOCUS / MOVE / SWAP ==== --
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mod .. " + " .. dir, function()
		focus.go(dir)
	end)
	hl.bind(mod .. " + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }))
end
hl.bind(mod .. " + CTRL + left", hl.dsp.window.swap({ direction = "left" }))
hl.bind(mod .. " + CTRL + right", hl.dsp.window.swap({ direction = "right" }))

-- ==== VOLUME ==== --
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise --max-volume 100"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })

-- ==== WORKSPACES 1-10 ==== --
for i = 1, 10 do
	local key = i % 10
	hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
