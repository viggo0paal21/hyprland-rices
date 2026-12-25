-- ==========================================================
--  hyprland.lua - only loads my files, everything is in them
-- ==========================================================

-- my scripts live in hypr/scripts/
package.path = os.getenv("HOME") .. "/.config/hypr/scripts/?.lua;" .. package.path

require("settings")    -- keyboard, layout
require("fixes")       -- keeps apps working (cursor, portals, XWayland)
require("performance") -- gaming, MangoHud, latency, direct scanout
require("autostart")   -- programs at login
require("keybinds")    -- all shortcuts
require("rice")        -- personal visual stuff
require("animations")  -- self explanatory bruh
-- ==== MONITOR ==== --
hl.monitor({ output = "DP-1", mode = "2560x1440@170", position = "auto", scale = "auto" })
