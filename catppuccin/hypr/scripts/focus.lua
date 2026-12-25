-- focus.lua - Super + arrow keys: focus the window in that direction,
-- without the mouse cursor flashing up
--
--   * any key press hides the mouse cursor (cursor:hide_on_key_press); it comes
--     back where it was as soon as the mouse moves
--   * changing the focus with the keyboard doesn't move the cursor (cursor:no_warps)
--   * hovering with the mouse still focuses windows as usual
--
-- Why not simply hl.dsp.focus({ direction = ... }): Hyprland then moves the
-- cursor into the new window and fakes a mouse movement afterwards. That fake
-- movement counts as "the mouse moved", so the hidden cursor shows up until the
-- key is released - a short flash.
-- Focusing a window by its address (hl.dsp.focus({ window = "address:..." }))
-- fakes no mouse movement. So go() looks for the neighbor window itself and
-- focuses it that way: the nearest window in that direction, then the one with
-- the longer shared edge, then the one focused last (like Hyprland does).
-- Fullscreen, nothing focused, or no window in that direction (e.g. an empty
-- other monitor): Hyprland's own hl.dsp.focus({ direction = ... }).
--
-- Loaded from hyprland.lua:
--   local focus = require("focus")
--   hl.bind(mod .. " + left", function() focus.go("left") end)   -- same for right, up, down

local M = {}

hl.config({
    cursor = {
        hide_on_key_press = true,   -- hide the mouse cursor on any key press until the mouse moves
        no_warps          = true,   -- keyboard focus changes don't move the mouse cursor
    },
})

-- focus the window in that direction: "left", "right", "up" or "down"
function M.go(dir)
    local active = hl.get_active_window()
    if not active or (active.fullscreen or 0) ~= 0 then
        hl.dispatch(hl.dsp.focus({ direction = dir }))   -- nothing focused or fullscreen: Hyprland's own way
        return
    end

    local a = { x = active.at.x, y = active.at.y, w = active.size.x, h = active.size.y }
    local best

    for _, w in ipairs(hl.get_windows()) do
        -- windows on the same workspace, or on the shown workspace of another monitor
        local same_ws   = w.workspace and active.workspace and w.workspace.id == active.workspace.id
        local other_mon = w.workspace and w.workspace.active and w.monitor and active.monitor
                          and w.monitor.id ~= active.monitor.id
        if w.address ~= active.address and w.visible and not w.hidden and (same_ws or other_mon) then
            local b = { x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
            -- gap: space between the two windows in that direction
            -- overlap: how much they lie next to each other on the other axis
            local gap, overlap
            if dir == "left" then
                gap, overlap = a.x - (b.x + b.w), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
            elseif dir == "right" then
                gap, overlap = b.x - (a.x + a.w), math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
            elseif dir == "up" then
                gap, overlap = a.y - (b.y + b.h), math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
            else
                gap, overlap = b.y - (a.y + a.h), math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
            end
            -- nearest window wins, then the longer shared edge, then the one focused last
            if gap > -5 and overlap > 0 then
                local c = { address = w.address, gap = gap, overlap = overlap, history = w.focus_history_id or 0 }
                if not best or c.gap < best.gap
                   or (c.gap == best.gap and (c.overlap > best.overlap
                       or (c.overlap == best.overlap and c.history < best.history))) then
                    best = c
                end
            end
        end
    end

    if best then
        hl.dispatch(hl.dsp.focus({ window = "address:" .. best.address }))
    else
        hl.dispatch(hl.dsp.focus({ direction = dir }))   -- nothing there (e.g. an empty other monitor): Hyprland's own way
    end
end

return M
