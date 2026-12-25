# catppuccin

My rice from December 2026, before `glass`: Catppuccin Mocha with the Lavender accent.
It is complete, with its own keybinds and autostart in `hypr/`, so it doesn't use `misc.lua`.

- **Themes:** `themes/` has one folder per color theme. Super + T (or `rice-theme <name>`) switches,
  every program reads its colors through the link `~/.config/themes/current`.
- **Apps:** `apps/catppuccin-apps.sh` gives Discord, Steam, TIDAL, ZapZap and Zen the same look (with
  `undo`), `app-themes` makes them follow the theme.
- **Login screen:** `sddm/` is the theme for SDDM. It isn't installed by the script, and its two
  pictures (`background.jpg`, `avatar.png`) are not in here.
- **Another PC:** the monitor is in `hypr/hyprland.lua`, the keyboard layout in `hypr/settings.lua`.
  Change both by hand. The old installer that did this by itself is in
  [Arch-Linux-Vault](https://github.com/viggo0paal21/Arch-Linux-Vault), commit `97698ef`.
