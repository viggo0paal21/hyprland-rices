#!/usr/bin/env bash
# =============================================================================
#  apps-transparent.sh - Discord, Steam, TIDAL and Zen as see-through black
#
#    bash apps-transparent.sh              all four apps
#    bash apps-transparent.sh steam zen    only these (discord steam tidal zen)
#    bash apps-transparent.sh undo         everything back to how it was
#    bash apps-transparent.sh undo steam   only one app back
#
#  Downloads nothing, needs no sudo, never touches the desktop configs
#  (Hyprland, Waybar, rofi, GTK, kitty ...). Files it writes:
#    Discord  ~/.config/Vencord/themes/transparent.theme.css
#             ~/.config/Vencord/settings/settings.json   (transparent, enabledThemes)
#    Steam    ~/.config/millennium/quick.css             (only its own marked block)
#             ~/.config/millennium/config.json           (activeTheme, enabledPlugins)
#             ~/.local/bin/steam-glass                   (starts Steam see-through)
#             ~/.local/share/applications/steam.desktop  (starts steam-glass)
#    TIDAL    <tidal-hifi folder>/themes/transparent.css
#             <tidal-hifi folder>/config.json            (theme, windowTransparency)
#    Zen      <your profile>/user.js                     (only its own marked block:
#             see-through window and the fonts from about:config)
#    The old values for "undo" are kept in ~/.local/share/apps-transparent/
# =============================================================================
set -u

# ---- change these and run the script again ----------------------------------
OPACITY=0.6                              # 0 = invisible, 1 = solid black
FONT="sans-serif"                        # font in all four apps: sans-serif = the one your
                                         # fonts.conf decides, or a name like "Inter"
ZEN_WEBSITES=yes                         # yes = websites in Zen use this font too, no = their own
DISCORD_STYLE=boxes                      # boxes = panels with gaps, flat = one surface
# -----------------------------------------------------------------------------

ALL="discord steam tidal zen"
STATE="$HOME/.local/share/apps-transparent"
BEGIN=">>> apps-transparent >>>"
END="<<< apps-transparent <<<"

VENCORD="$HOME/.config/Vencord"
MILL_CONF="$HOME/.config/millennium"
STEAM_DIR="$HOME/.local/share/Steam"
STEAM_THEME="$STEAM_DIR/millennium/themes/transparent-steam"
STEAM_PLUGIN="$HOME/.local/share/millennium/plugins/steam-linux-transparency.star"
STEAM_GLASS="$HOME/.local/bin/steam-glass"
STEAM_ENTRY="$HOME/.local/share/applications/steam.desktop"
STEAM_ENTRY_SYS="/usr/share/applications/steam.desktop"
ZEN_MOD="642854b5-88b4-4c40-b256-e035532109df"   # Transparent Zen

ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
miss() { printf '  \033[33m!\033[0m %s\n' "$*"; }
bad()  { printf '  \033[31m✗\033[0m %s\n' "$*"; }

UNDO=0
[ "${1:-}" = undo ] && { UNDO=1; shift; }
APPS="${*:-$ALL}"
for a in $APPS; do
    case " $ALL " in *" $a "*) ;; *) echo "Kenne ich nicht: $a (möglich: $ALL, undo)"; exit 1 ;; esac
done
want() { case " $APPS " in *" $1 "*) return 0 ;; esac; return 1; }

command -v python3 >/dev/null || { echo "python fehlt: sudo pacman -S python"; exit 1; }
[[ "$OPACITY" =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || { echo "OPACITY muss zwischen 0 und 1 liegen, z. B. 0.6"; exit 1; }
HEX="$(python3 -c 'import sys; print("%02x" % round(float(sys.argv[1]) * 255))' "$OPACITY")"

# these apps write their settings when they quit, so they have to be closed first
open_apps=""
want discord && pgrep -x Discord >/dev/null && open_apps="$open_apps Discord"
want steam && { pgrep -x steam || pgrep -x steamwebhelper; } >/dev/null && open_apps="$open_apps Steam"
want tidal && pgrep -x tidal-hifi >/dev/null && open_apps="$open_apps TIDAL"
want zen && { pgrep -x zen || pgrep -x zen-bin; } >/dev/null && open_apps="$open_apps Zen"
if [ -n "$open_apps" ]; then
    echo "Bitte erst ganz schließen:$open_apps"
    exit 1
fi

# which font? "sans-serif" follows fonts.conf; code in Zen follows it too (monospace)
if [ "$UNDO" = 0 ]; then
    [ "$FONT" = sans-serif ] && FONT="$(fc-match -f '%{family[0]}' 'sans\-serif')"
    MONO="$(fc-match -f '%{family[0]}' monospace)"
    case "$ZEN_WEBSITES" in yes|no) ;; *) echo "ZEN_WEBSITES muss yes oder no sein"; exit 1 ;; esac
    if ! fc-list : family | tr ',' '\n' | tr -d '\\' | grep -Fx -- "$FONT" >/dev/null; then
        echo "Die Schrift „$FONT“ ist nicht installiert (Tippfehler bei FONT?), nichts geändert"
        exit 1
    fi
    echo "Schrift: $FONT"
fi

fill() { sed "s/@A@/$OPACITY/g; s/@FONT@/$FONT/g"; }

# json_set <app> <file> <key=json> ...   sets keys (a.b = nested), remembers the old values once
# json_undo <app> <file>                 puts the old values back
json_set() { python3 - set "$STATE" "$@" <<'PY'
import json, os, sys
_, state, app, path, *pairs = sys.argv[1:]
try:
    data = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    assert isinstance(data, dict)
except Exception:
    sys.exit("  kaputte JSON-Datei, nichts geändert: " + path)
os.makedirs(state, exist_ok=True)
sf = os.path.join(state, app + ".json")
saved = json.load(open(sf, encoding="utf-8")) if os.path.exists(sf) else {}
old = saved.setdefault(path, {})
for pair in pairs:
    key, value = pair.split("=", 1)
    add = key.endswith("+")                 # key+ = add to a list
    key = key.rstrip("+")
    value = json.loads(value)
    *parents, last = key.split(".")
    d = data
    for p in parents:
        if not isinstance(d.get(p), dict): d[p] = {}
        d = d[p]
    if key not in old: old[key] = {"had": last in d, "value": d.get(last)}
    if add:
        cur = d.get(last) if isinstance(d.get(last), list) else []
        value = cur + [v for v in value if v not in cur]
    d[last] = value
json.dump(saved, open(sf, "w", encoding="utf-8"), indent=2, ensure_ascii=False)
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=4, ensure_ascii=False); f.write("\n")
os.replace(tmp, path)
PY
}
json_undo() { python3 - "$STATE" "$1" <<'PY'
import json, os, sys
state, app = sys.argv[1:]
sf = os.path.join(state, app + ".json")
if not os.path.exists(sf): sys.exit(0)
for path, old in json.load(open(sf, encoding="utf-8")).items():
    if not os.path.exists(path): continue
    try: data = json.load(open(path, encoding="utf-8"))
    except Exception: sys.exit("  kaputte JSON-Datei, nichts geändert: " + path)
    for key, o in old.items():
        *parents, last = key.split(".")
        d = data
        for p in parents: d = d.setdefault(p, {})
        if o["had"]: d[last] = o["value"]
        else: d.pop(last, None)
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=4, ensure_ascii=False); f.write("\n")
    os.replace(tmp, path)
os.remove(sf)
PY
}

# block_set <file> <open> <close>  (text from stdin)   own marked block in a file, the rest stays
# block_undo <file>                                     takes the block out again
block_set() {
    local text; text="$(cat)"
    python3 - "$1" "$2$BEGIN$3" "$2$END$3" "$text" <<'PY'
import os, sys
path, begin, end, text = sys.argv[1:]
s = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
if begin in s and end in s:
    a = s.index(begin); b = s.index(end) + len(end)
    s = s[:a] + begin + "\n" + text + "\n" + end + s[b:]
else:
    if s and not s.endswith("\n"): s += "\n"
    s += begin + "\n" + text + "\n" + end + "\n"
os.makedirs(os.path.dirname(path), exist_ok=True)
open(path, "w", encoding="utf-8").write(s)
PY
}
block_undo() { python3 - "$1" "$BEGIN" "$END" <<'PY'
import os, sys
path, begin, end = sys.argv[1:]
if not os.path.exists(path): sys.exit(0)
out, inside = [], False
for line in open(path, encoding="utf-8"):
    if begin in line: inside = True
    elif end in line: inside = False
    elif not inside: out.append(line)
if "".join(out).strip(): open(path, "w", encoding="utf-8").writelines(out)
else: os.remove(path)
PY
}

# zen_prefs set <profile>    (lines from stdin)  writes the block in user.js, remembers your own values once
# zen_prefs undo <profile>                       takes the block out and puts your own values back
# Zen copies user.js into prefs.js, so what leaves user.js has to leave prefs.js too
zen_prefs() {
    local text=""
    [ "$1" = set ] && text="$(cat)"
    python3 - "$STATE/zen.json" "$BEGIN" "$END" "$2" "$text" <<'PY' || return 1
import json, os, re, shutil, sys
sf, begin, end, profile, text = sys.argv[1:]
PREF = re.compile(r'user_pref\("([^"]+)"')
IO = dict(encoding="utf-8", errors="surrogateescape", newline="\n")
def lines(path):
    if not os.path.exists(path): return []
    with open(path, **IO) as f: return f.readlines()
def name(line):
    m = PREF.match(line); return m.group(1) if m else None
prefs_js = os.path.join(profile, "prefs.js")
prefs = lines(prefs_js)
mine, inside = [], False                        # names from the last run of this script
for l in lines(os.path.join(profile, "user.js")):
    if begin in l: inside = True
    elif end in l: inside = False
    elif inside and name(l): mine.append(name(l))
new = [name(l) for l in text.split("\n") if name(l)]
saved = json.load(open(sf, encoding="utf-8")) if os.path.exists(sf) else {}
old = saved.setdefault(profile, {})
now = {name(l): l for l in prefs if name(l)}
for n in new:
    if n not in old: old[n] = None if n in mine else now.get(n)
gone = {n for n in [*mine, *old] if n not in new}
if gone and prefs:
    out = [l for l in prefs if name(l) not in gone]
    if out and not out[-1].endswith("\n"): out[-1] += "\n"
    out += [old[n] for n in sorted(gone) if old.get(n)]
    with open(prefs_js + ".tmp", "w", **IO) as f: f.writelines(out)
    shutil.copymode(prefs_js, prefs_js + ".tmp")
    os.replace(prefs_js + ".tmp", prefs_js)
for n in gone: old.pop(n, None)
if not old: del saved[profile]
if saved:
    os.makedirs(os.path.dirname(sf), exist_ok=True)
    with open(sf, "w", encoding="utf-8") as f: json.dump(saved, f, indent=2)
elif os.path.exists(sf): os.remove(sf)
PY
    if [ "$1" = set ]; then printf '%s\n' "$text" | block_set "$2/user.js" "// " ""
    else block_undo "$2/user.js"; fi
}

# the folder(s) of tidal-hifi: Flatpak and/or a normal package
tidal_dirs() {
    local d
    for d in "$HOME/.var/app/com.mastermindzh.tidal-hifi/config/tidal-hifi" "$HOME/.config/tidal-hifi"; do
        [ -f "$d/config.json" ] && printf '%s\n' "$d"
    done
}

# the Zen profile that is really used
zen_profiles() { python3 - "$HOME/.config/zen" "$HOME/.zen" <<'PY'
import configparser, os, sys
def read(path):
    c = configparser.ConfigParser(interpolation=None, strict=False); c.optionxform = str
    c.read(path, encoding="utf-8"); return c
for d in sys.argv[1:]:
    ini = os.path.join(d, "profiles.ini")
    if not os.path.isfile(ini): continue
    ins, prof = read(os.path.join(d, "installs.ini")), read(ini)
    paths = [ins[s]["Default"] for s in ins.sections() if ins[s].get("Default")]
    paths = paths or [prof[s]["Default"] for s in prof.sections() if s.startswith("Install") and prof[s].get("Default")]
    paths = paths or [prof[s]["Path"] for s in prof.sections() if prof[s].get("Default") == "1" and prof[s].get("Path")]
    for p in dict.fromkeys(paths):
        full = p if os.path.isabs(p) else os.path.join(d, p)
        if os.path.isdir(full): print(full)
PY
}

# =============================================================================
if [ "$UNDO" = 1 ]; then
    if want discord; then
        json_undo discord && rm -f "$VENCORD/themes/transparent.theme.css" && ok "Discord wie vorher"
    fi
    if want steam; then
        json_undo steam; block_undo "$MILL_CONF/quick.css"
        [ -f "$STEAM_ENTRY" ] && grep -q 'steam-glass' "$STEAM_ENTRY" && rm -f "$STEAM_ENTRY"
        # give Steam its own file back (steam-glass keeps the original)
        for f in $(grep -lF 'eCreationFlags|4194560' "$STEAM_DIR"/steamui/*.js 2>/dev/null); do
            for b in $(ls -1d "$HOME"/.local/share/steam-glass-backup/*/ 2>/dev/null | sort -r); do
                o="$b$(basename "$f")"
                [ -f "$o" ] && [ "$(stat -c %s "$o")" = "$(stat -c %s "$f")" ] && { cp "$o" "$f"; break; }
            done
        done
        rm -f "$STEAM_GLASS"; ok "Steam wie vorher"
    fi
    if want tidal; then
        json_undo tidal
        while IFS= read -r d; do rm -f "$d/themes/transparent.css"; done < <(tidal_dirs)
        ok "TIDAL wie vorher"
    fi
    if want zen; then
        while IFS= read -r p; do
            zen_prefs undo "$p"
        done < <(zen_profiles)
        ok "Zen wie vorher (den Mod „Transparent Zen“ kannst du in Zen selbst ausschalten)"
    fi
    rmdir "$STATE" 2>/dev/null
    echo "Fertig."
    exit 0
fi

# =============================================================================
if want discord; then
    echo "Discord"
    if [ ! -d "$VENCORD" ]; then
        miss "Vencord fehlt (oder Discord wurde danach noch nie gestartet), übersprungen"
    else
        mkdir -p "$VENCORD/themes" "$VENCORD/settings"
        if [ "$DISCORD_STYLE" = flat ]; then PANEL="transparent"; BASE="rgba(0, 0, 0, $OPACITY)"
        else PANEL="rgba(0, 0, 0, $OPACITY)"; BASE="transparent"; fi
        fill <<'CSS_END' | sed "s/@PANEL@/$PANEL/; s/@BASE@/$BASE/" > "$VENCORD/themes/transparent.theme.css"
/**
 * @name Transparent
 * @author apps-transparent.sh (based on refact0r/midnight-discord)
 * @description See-through black, the blur comes from Hyprland
 * @version 1.0
 */
@import url('https://refact0r.github.io/midnight-discord/build/midnight.css');

body {
    --font: '@FONT@';
    --code-font: 'JetBrainsMono Nerd Font Mono';
    font-weight: 400;

    /* space between the panels */
    --gap: 10px;
    --divider-thickness: 4px;
    --border-thickness: 2px;

    --animations: on;
    --list-item-transition: 0.2s ease;
    --dms-icon-svg-transition: 0.4s ease;
    --border-hover-transition: 0.2s ease;

    --top-bar-height: var(--gap);
    --top-bar-button-position: titlebar;
    --top-bar-title-position: off;
    --subtle-top-bar-title: off;

    --custom-window-controls: off;
    --window-control-size: 14px;

    /* DM button: Discord's own icon */
    --custom-dms-icon: off;
    --custom-dms-background: off;

    --background-image: off;

    /* takes away Discord's lowest layer, behind it is the see-through window */
    --transparency-tweaks: on;
    --remove-bg-layer: on;
    /* only needed so that --bg-floating (menus and popups) works */
    --panel-blur: on;
    --blur-amount: 12px;
    --bg-floating: rgba(0, 0, 0, 0.92);

    --custom-chatbar: off;
    --chatbar-height: 47px;
    --small-user-panel: on;
}

:root {
    --colors: on;

    /* text */
    --text-0: #000000;              /* text on white buttons */
    --text-1: hsl(0, 0%, 100%);
    --text-2: hsl(0, 0%, 85%);
    --text-3: hsl(0, 0%, 75%);
    --text-4: hsl(0, 0%, 55%);
    --text-5: hsl(0, 0%, 35%);

    /* surfaces */
    --bg-1: rgba(255, 255, 255, 0.12);   /* buttons while clicking */
    --bg-2: rgba(255, 255, 255, 0.08);   /* buttons */
    --bg-3: rgba(255, 255, 255, 0.04);   /* text field and other small surfaces */
    --bg-4: @PANEL@;   /* the panels */
    --hover: rgba(255, 255, 255, 0.06);
    --active: rgba(255, 255, 255, 0.10);
    --active-2: rgba(255, 255, 255, 0.16);
    --message-hover: rgba(255, 255, 255, 0.03);

    /* accent: white instead of blue */
    --accent-1: hsl(0, 0%, 100%);
    --accent-2: hsl(0, 0%, 90%);
    --accent-3: hsl(0, 0%, 100%);
    --accent-4: hsl(0, 0%, 85%);
    --accent-5: hsl(0, 0%, 75%);
    --accent-new: var(--accent-2);
    --mention: linear-gradient(to right, rgba(255, 255, 255, 0.08) 40%, transparent);
    --mention-hover: linear-gradient(to right, rgba(255, 255, 255, 0.05) 40%, transparent);
    --reply: linear-gradient(to right, rgba(255, 255, 255, 0.06) 40%, transparent);
    --reply-hover: linear-gradient(to right, rgba(255, 255, 255, 0.04) 40%, transparent);

    /* status dots keep their colors */
    --online: #40a258;
    --dnd: #d83a41;
    --idle: #cc954c;
    --streaming: #9147ff;
    --offline: var(--text-4);

    /* no borders */
    --border-light: transparent;
    --border: transparent;
    --border-hover: transparent;
    --button-border: transparent;

    /* base colors */
    --red-1: oklch(75% 0.12 0);
    --red-2: oklch(70% 0.12 0);
    --red-3: oklch(65% 0.12 0);
    --red-4: oklch(60% 0.12 0);
    --red-5: oklch(55% 0.12 0);
    --green-1: oklch(75% 0.11 170);
    --green-2: oklch(70% 0.11 170);
    --green-3: oklch(65% 0.11 170);
    --green-4: oklch(60% 0.11 170);
    --green-5: oklch(55% 0.11 160);
    --blue-1: hsl(0, 0%, 100%);
    --blue-2: hsl(0, 0%, 90%);
    --blue-3: hsl(0, 0%, 80%);
    --blue-4: hsl(0, 0%, 70%);
    --blue-5: hsl(0, 0%, 60%);
    --yellow-1: oklch(80% 0.11 90);
    --yellow-2: oklch(75% 0.11 90);
    --yellow-3: oklch(70% 0.11 90);
    --yellow-4: oklch(65% 0.11 90);
    --yellow-5: oklch(60% 0.11 90);
    --purple-1: oklch(75% 0.11 310);
    --purple-2: oklch(70% 0.11 310);
    --purple-3: oklch(65% 0.11 310);
    --purple-4: oklch(60% 0.11 310);
    --purple-5: oklch(55% 0.11 310);
}

/* Midnight would blur behind every panel once more and make it darker, Hyprland does the blur */
#app-mount {
    background: @BASE@ !important;
    --panel-backdrop-filter: none !important;
}

/* voice call: no blue glow before joining, no solid black while you are in it */
[class*="pulseGradient"] { display: none !important; }
[class*="callContainer"] > [class*="root"] { background: transparent !important; }
/* no dark gradient at the top and bottom when the mouse is over the call */
[class*="videoControls"] [class*="gradientContainer"] { background: none !important; }

/* no minimize / maximize / close buttons, Hyprland does that */
.winButtons_3zSH5d { display: none !important; }
CSS_END
        json_set discord "$VENCORD/settings/settings.json" \
            'transparent=true' 'enabledThemes=["transparent.theme.css"]' \
            && ok "Theme „Transparent“ an, Fenster durchsichtig"
    fi
fi

# =============================================================================
if want steam; then
    echo "Steam"
    if [ ! -d "$STEAM_DIR/steamui" ] || [ ! -d "$MILL_CONF" ]; then
        miss "Steam oder Millennium fehlt (oder Steam wurde danach noch nie gestartet), übersprungen"
    elif [ ! -f "$STEAM_THEME/skin.json" ]; then
        miss "das Theme transparent-steam fehlt, übersprungen"
    elif [ ! -s "$STEAM_PLUGIN" ]; then
        miss "das Plugin steam-linux-transparency.star fehlt, übersprungen"
    else
        fill <<'CSS_END' | block_set "$MILL_CONF/quick.css" "/* " " */"
* { font-family: "@FONT@" !important; }
/* not in store/community pages: they keep the normal Steam background */
html:not(.MillenniumWindow_SteamBrowser) body { background: rgba(0, 0, 0, @A@) !important; }
/* library: Steam paints its own dark background there */
.CejrUD0B-k8-._4jbG0oe2QO4- { background: transparent !important; }
/* window with the properties of a game */
html.MillenniumWindow_GameProperties body::before { content: ""; position: fixed; inset: 0; z-index: -1; pointer-events: none; background: rgba(0, 0, 0, @A@); }
html.MillenniumWindow_GameProperties .PageListColumn { background: transparent !important; }
html.MillenniumWindow_GameProperties .DialogContentTransition,
html.MillenniumWindow_GameProperties .DialogContent { background-image: none !important; -webkit-background-clip: text !important; background-clip: text !important; }
CSS_END
        json_set steam "$MILL_CONF/config.json" \
            'themes.activeTheme="transparent-steam"' 'plugins.enabledPlugins+=["steam-linux-transparency"]' \
            && ok "Theme und Plugin an"
        mkdir -p "$(dirname "$STEAM_GLASS")" "$(dirname "$STEAM_ENTRY")"
        cat > "$STEAM_GLASS" <<'STEAM_GLASS_END'
#!/usr/bin/env bash
# steam-glass - start Steam with a see-through main window.
#
# Since the Steam update of 16.12.2026 Steam creates its main window before Millennium's
# plugin "Steam Linux Transparency" is loaded, so the window gets no transparency flags.
# This launcher writes the two flags (Composited | TransparentParentWindow = 4194560)
# into the one line of Steam's UI that gives every window its flags, then starts Steam.
# Steam checks only the SIZE of its files at start, so the file keeps its size (the
# license comment at the top gets shorter by the same number of bytes).
# A Steam update brings the original file back: then this launcher patches it again and
# restarts Steam once, so the window is see-through again.
# Light on the CPU: finding the line is one grep; python only runs on the one file that
# needs the patch. If Steam already runs (a steam:// link), the arguments go straight to it,
# and only one launcher at a time watches for updates.
#   steam-glass [steam arguments]     start Steam (from the start menu entry)
#   steam-glass --check               only show whether the line is patched (changes nothing)

UI="$HOME/.local/share/Steam/steamui"
BK="$HOME/.local/share/steam-glass-backup"
LOCK="${XDG_RUNTIME_DIR:-/tmp}/steam-glass.lock"
STEAM=/usr/bin/steam
ORIG_RE='\.push\(`createflags=`\+[A-Za-z_$]'   # the line without the flags

unpatched() { grep -lE "$ORIG_RE" "$UI"/*.js 2>/dev/null; }

patch() {   # prints "patched", "already" or "missing"
    local files
    mapfile -t files < <(unpatched)
    if [ "${#files[@]}" -eq 0 ]; then
        if grep -qF 'eCreationFlags|4194560' "$UI"/*.js 2>/dev/null; then echo already; else echo missing; fi
        return
    fi
    python3 - "$BK" "${files[@]}" <<'PY'
import re, sys, os, shutil, time
bk, files = sys.argv[1], sys.argv[2:]
ORIG = re.compile(rb'\.push\(`createflags=`\+([A-Za-z_$][\w$]*)\.eCreationFlags\)')
state = "missing"
for f in files:
    s = open(f, 'rb').read()
    t, n = ORIG.subn(rb'.push(`createflags=`+(\1.eCreationFlags|4194560))', s)
    if not n: continue
    delta = len(t) - len(s)
    m = re.match(rb'/\*(.*?)\*/', t, re.S)
    if not m or len(m.group(1)) <= delta: continue
    body = m.group(1)
    t = b"/*" + body[:len(body) - delta] + b"*/" + t[m.end():]
    if len(t) != len(s): continue
    b = os.path.join(bk, time.strftime('%Y-%m-%d_%H%M%S')); os.makedirs(b, exist_ok=True)
    shutil.copy2(f, os.path.join(b, os.path.basename(f)))
    open(f, 'wb').write(t); state = "patched"
print(state)
PY
}

if [ "${1:-}" = "--check" ]; then
    if [ -n "$(unpatched)" ]; then echo "steam-glass: not patched (starting Steam with steam-glass patches it)"
    elif grep -qF 'eCreationFlags|4194560' "$UI"/*.js 2>/dev/null; then echo "steam-glass: patched"
    else echo "steam-glass: line not found (a Steam update changed it)"; fi
    exit 0
fi

# Steam already runs (for example a steam:// link): just hand the arguments to it
pgrep -x steam >/dev/null 2>&1 && exec "$STEAM" "$@"
# another launcher is already watching: just start Steam
exec 9>"$LOCK"
flock -n 9 || exec 9>&- "$STEAM" "$@"

[ -d "$UI" ] && patch >/dev/null
"$STEAM" "$@" 9>&- &
pid=$!
# during the first 3 minutes: did a Steam update bring back the original line? patch + restart once
for _ in $(seq 60); do
    sleep 3
    [ -d "$UI" ] && [ -n "$(unpatched)" ] || continue
    if [ "$(patch)" = patched ]; then
        notify-send -a Steam "steam-glass" "Steam was updated: window transparency set again, Steam restarts" 2>/dev/null
        sleep 10
        "$STEAM" -shutdown >/dev/null 2>&1
        wait "$pid" 2>/dev/null
        sleep 3
        exec 9>&-
        exec "$STEAM" "$@"
    fi
done
exit 0
STEAM_GLASS_END
        chmod +x "$STEAM_GLASS"
        if [ -f "$STEAM_ENTRY" ] && ! grep -q 'steam-glass' "$STEAM_ENTRY"; then
            miss "du hast schon eine eigene steam.desktop, die bleibt. Starte Steam mit: steam-glass"
        elif [ -f "$STEAM_ENTRY_SYS" ]; then
            sed -E "s#^Exec=(/usr/bin/)?steam( |\$)#Exec=$STEAM_GLASS\\2#" "$STEAM_ENTRY_SYS" > "$STEAM_ENTRY"
            ok "Steam in rofi startet jetzt durchsichtig (steam-glass)"
        fi
    fi
fi

# =============================================================================
if want tidal; then
    echo "TIDAL"
    if [ -z "$(tidal_dirs)" ]; then
        miss "TIDAL Hi-Fi fehlt (oder wurde noch nie gestartet), übersprungen"
    fi
    while IFS= read -r d; do
        mkdir -p "$d/themes"
        fill > "$d/themes/transparent.css" <<'CSS_END'
* { font-family: "@FONT@" !important; }

/* the only layer that paints */
body { background: rgba(0, 0, 0, @A@) !important; }

#main,
#mainHeader,
#sidebar,
#nowPlaying,
#nowPlaying > [class*="_background_"],
[data-test="main-layout-sidebar-wrapper"],
[class*="_sectionHeader_"] {
    background-color: transparent !important;
}

/* "Now playing": hide the page behind it and the blurred cover */
#nowPlaying > [class*="_background_"],
[class*="_scrollSlot_"][class*="_nowPlayingVisible_"],
[data-test="main-layout-sidebar-wrapper"][class*="_nowPlayingVisible_"] {
    visibility: hidden !important;
}
CSS_END
        json_set tidal "$d/config.json" 'theme="user:transparent.css"' 'windowTransparency=true' \
            && ok "Theme „transparent“ an, Fenster durchsichtig"
    done < <(tidal_dirs)
fi

# =============================================================================
if want zen; then
    echo "Zen"
    [ -n "$(zen_profiles)" ] || miss "kein Zen-Profil gefunden (Zen einmal starten), übersprungen"
    while IFS= read -r p; do
        glass=yes
        grep -qs "$ZEN_MOD" "$p/zen-themes.json" || {
            glass=no; miss "der Mod „Transparent Zen“ fehlt in Zen, nur die Schrift wird gesetzt"; }
        {
            [ "$glass" = yes ] && sed "s/@HEX@/$HEX/" <<'JS_END'
user_pref("zen.widget.linux.transparency", true);
user_pref("browser.tabs.allow_transparent_browser", true);
user_pref("zen.view.grey-out-inactive-windows", false);
user_pref("mod.sameerasw.zen_bg_color_enabled", true);
user_pref("mod.sameerasw.zen_transparency_color", "#000000@HEX@");
user_pref("mod.sameerasw_zen_light_tint", "2");
user_pref("mod.sameerasw.zen_transparent_sidebar_enabled", true);
user_pref("mod.sameerasw.zen_transparent_glance_enabled", true);
JS_END
            for l in x-western x-unicode; do
                printf 'user_pref("font.name.sans-serif.%s", "%s");\n' "$l" "$FONT"
                printf 'user_pref("font.name.serif.%s", "%s");\n' "$l" "$FONT"
                printf 'user_pref("font.name.monospace.%s", "%s");\n' "$l" "$MONO"
            done
            # 0 = websites have to use the fonts above, 1 = they may bring their own
            if [ "$ZEN_WEBSITES" = yes ]; then echo 'user_pref("browser.display.use_document_fonts", 0);'
            else echo 'user_pref("browser.display.use_document_fonts", 1);'; fi
        } | zen_prefs set "$p" || { bad "Zen: nichts geändert"; continue; }
        [ "$glass" = yes ] && ok "Fenster durchsichtig"
        ok "Schrift: $FONT, Code: $MONO"
    done < <(zen_profiles)
fi

echo "Fertig. Starte die Apps neu. Rückgängig: bash $0 undo"
