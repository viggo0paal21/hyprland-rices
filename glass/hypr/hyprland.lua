-- ==== FIXES ==== --
-- GTK 4 apps: lets Hyprland do the blur behind transparent windows
hl.env("GDK_WAYLAND_DISABLE", "ext_background_effect_manager_v1")

require("colors") -- Matugen Borders

hl.config({
    general = {
         
        col = {
            active_border = ACTIVE_BORDER,
            inactive_border = INACTIVE_BORDER,
        },

        gaps_in  = 15,
        gaps_out = { top = 10, right = 30, bottom = 30, left = 30 },

        border_size = 2,
    },
    decoration = {
        shadow = {
            enabled      = true,
            range        = 40,
            render_power = 4,
            color        = "rgba(00000050)",
        },
        border_part_of_window = false,
        rounding = 15,

        blur = {
            enabled = true,
            size = 4,
            passes = 4,
            noise = 0.0,       -- no grain
            contrast = 1.0,    -- contrast unchanged
            brightness = 1.0,  -- brightness unchanged
            vibrancy = 0.0,    -- no extra color boost
            vibrancy_darkness = 0.0,
            popups = true,
        },    
    },

})


-- LAYER RULES --
hl.layer_rule({
  name = "waybar-blur",
  match = { namespace = "waybar" },
  blur = true,
  blur_popups = true,
  ignore_alpha = 0.5,
})

hl.layer_rule({
    name = "rofi-blur",
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0,
})

hl.layer_rule({
    name = "swaync-blur",
    match = { namespace = "swaync-.*" },
    blur = true,
    ignore_alpha = 0,
})


local tempo = 1.25

-- ==== ANIMATIONS ==== --
hl.curve("wind", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("winIn", { type = "bezier", points = { { 0.1, 1.1 }, { 0.1, 1.1 } } })
hl.curve("winOut", { type = "bezier", points = { { 0.3, -0.3 }, { 0, 1 } } })
hl.curve("liner", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })

-- speed = duration in tenths of a second, divided by tempo: tempo 1.5 = everything 1.5x faster
hl.animation({ leaf = "windows", enabled = true, speed = 6 / tempo, bezier = "wind", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 6 / tempo, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 5 / tempo, bezier = "winOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5 / tempo, bezier = "wind", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 1 / tempo, bezier = "liner" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 30 / tempo, bezier = "liner", style = "loop" })
hl.animation({ leaf = "layers", enabled = true, speed = 6 / tempo, bezier = "wind", style = "popin 90%" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 6 / tempo, bezier = "winIn", style = "popin 90%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 5 / tempo, bezier = "winOut", style = "popin 90%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5 / tempo, bezier = "wind" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46 / tempo, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03 / tempo, bezier = "almostLinear" })
-- the border animation is in misc.lua (border fade fix)


require("misc") -- always the last line
