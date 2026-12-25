# hyprland-rices

My Hyprland rices for Arch Linux, one folder per rice.

| Rice | Look |
|---|---|
| [`glass`](glass/) | **The one I use.** See-through black (0.6) with blur, 15 px corners, white active border. Text, greys, borders and the accent come from the wallpaper (matugen) |
| [`catppuccin`](catppuccin/) | Catppuccin Mocha with Lavender, solid windows. Super + T switches to Tokyo Night, Dracula, Everforest, Moonfly or Plattenbau |

These are only the looks. What stays the same in every rice (keybinds and autostart in `misc.lua`,
MangoHud, low latency, `/etc`) is in [Arch-Linux-Vault](https://github.com/viggo0paal21/Arch-Linux-Vault).

## Install

```bash
git clone https://github.com/viggo0paal21/hyprland-rices ~/hyprland-rices
cd ~/hyprland-rices
./install.sh          # shows the rices
./install.sh glass    # installs one
```

On a new PC install the [Arch-Linux-Vault](https://github.com/viggo0paal21/Arch-Linux-Vault) first.
To switch, run `./install.sh` with the other name. Every file that gets replaced is moved to
`~/.rice-backup/<date>/`, nothing is deleted.

## Folders

Everything in a rice belongs into `~/.config` (`waybar/` is `~/.config/waybar/`), except:

| | |
|---|---|
| `home/` | belongs into `~` |
| `apps/` | scripts for Discord, Steam, TIDAL and Zen, started by hand |
| `packages.txt` | the programs the rice needs |
| `gsettings.txt` | GTK settings that are not in a file |
| `sddm/` | login screen theme, not installed by the script |

To add a rice, make a new folder with its own `hypr/hyprland.lua` in it.
