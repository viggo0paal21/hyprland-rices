# glass

See-through black with blur, colored by the wallpaper.

| | |
|---|---|
| Background | black at 0.6, the blur comes from Hyprland |
| Corners | 15 px |
| Active window border | matugen `primary` |
| Gaps | 20 px to the edge of the screen, 10 px at the top, the same for Waybar and swaync |
| Other borders | matugen `secondary_container`, 2 px |
| Text | matugen `on_surface` |
| Accent (selection, buttons) | matugen `primary` |
| Greys | matugen `outline`, as bright as the grey before |
| Font | Inter at 600, JetBrainsMono Nerd Font in the terminal. Only `fontconfig/fonts.conf` decides it |

## How the colors work

waypaper starts matugen with every new wallpaper (`post_command` in `waypaper/config.ini`). matugen
fills the templates in `matugen/templates/` and writes one color file per program, for example
`~/.config/waybar/colors.css`. The configs only use the names from there, like `@text`.
The color files are not in this repo, they change with every wallpaper.

Fixed colors are in the configs, only colors from the wallpaper are in the templates.

`hypr/hyprland.lua` is only the look. It loads `misc.lua` (keybinds, autostart, monitor), which is in
the [Arch-Linux-Vault](https://github.com/viggo0paal21/Arch-Linux-Vault).

## Discord, Steam, TIDAL and Zen

| Script | Does |
|---|---|
| `apps/apps-transparent.sh` | makes the four apps see-through. They have to be closed |
| `apps/apps-matugen.sh` | gives them the matugen colors |

They need Vencord (Discord), Millennium with the theme `transparent-steam` and the plugin
`steam-linux-transparency` (Steam), tidal-hifi, and the mod "Transparent Zen" (Zen).

Run them in this order. Then turn on the four app blocks in `~/.config/matugen/config.toml`
(delete the `#`) and set a wallpaper. Run `apps-matugen.sh` again after a Steam update.
Both have `undo`; before `apps-matugen.sh undo`, delete the four blocks.
