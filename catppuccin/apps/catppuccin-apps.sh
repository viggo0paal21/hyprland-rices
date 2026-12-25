#!/usr/bin/env bash
# =============================================================================
#  Catppuccin Mocha (Lavender accent) for single apps
#  Discord (Vencord) · Steam (Millennium) · TIDAL Hi-Fi ·
#  ZapZap (WhatsApp) · Zen Browser
#
#  Only touches these apps' own theme settings. Your desktop configs
#  (Hyprland, Waybar, rofi, GTK, kitty, swaync ...) are never touched.
#  Every file that gets changed is copied to <file>.bak-catppuccin first.
#
#  All apps:      bash catppuccin-apps.sh
#  Single apps:   bash catppuccin-apps.sh steam      (or: discord tidal zapzap zen,
#                 several at once: bash catppuccin-apps.sh steam zen)
#                 -> only those apps have to be closed
#  Undo:          bash catppuccin-apps.sh undo       (or: undo steam ...)
#
#  Theme sources (official Catppuccin ports):
#    Discord : https://github.com/catppuccin/discord  (loaded online by Vencord)
#    Steam   : own Millennium theme "Catppuccin Mocha Lavender": normal Steam
#              layout, recoloured from Steam's own stylesheets
#              (there is no maintained Catppuccin Steam theme; run
#               "bash catppuccin-apps.sh steam" again after a Steam update)
#    TIDAL   : tidal-hifi's own Catppuccin theme, primary accent Mauve -> Lavender
#    ZapZap  : https://github.com/catppuccin/userstyles  (whatsapp-web, Mocha/Lavender)
#    Zen     : https://github.com/catppuccin/zen-browser (themes/Mocha/Lavender)
#  Extra on top (made for you, not part of the official themes):
#    Discord, Steam, TIDAL, ZapZap: one font for all text (UI_FONT below, Inter),
#      code in Discord in MONO_FONT
#    Steam: rounder corners everywhere (Steam's small radii made bigger, pictures 6 px)
#    TIDAL: like the Waybar - everything Base, no darker sidebar / top bar,
#           "For you" tiles and player bar darker (Crust), fields with a Surface0
#           edge, now-playing background always Base,
#           rounded corners
#    Zen: Catppuccin Base behind websites that "Zen Internet" makes transparent
# =============================================================================

set -u
B=".bak-catppuccin"
ALL="discord steam tidal zapzap zen"

UNDO=0
[ "${1:-}" = "undo" ] && { UNDO=1; shift; }
SEL="${*:-$ALL}"
for a in $SEL; do
    case " $ALL " in *" $a "*) ;; *) echo "Unbekannt: $a  (erlaubt: $ALL, undo)"; exit 1;; esac
done
want() { case " $SEL " in *" $1 "*) return 0;; esac; return 1; }

VENCORD="$HOME/.config/Vencord/settings/settings.json"
VENCORD_EXTRA="$HOME/.config/Vencord/themes/catppuccin-extras.theme.css"
VENCORD_EXTRA_NAME="catppuccin-extras.theme.css"
DISCORD_URL="https://catppuccin.github.io/discord/dist/catppuccin-mocha-lavender.theme.css"

MILLENNIUM="$HOME/.config/millennium/config.json"
QUICKCSS="$HOME/.config/millennium/quick.css"
STEAMUI_CSS="$HOME/.local/share/Steam/steamui/css"
STEAM_THEME_NAME="Catppuccin-Mocha-Lavender"
STEAM_THEME="$HOME/.local/share/Steam/millennium/themes/$STEAM_THEME_NAME"
ACCENT="b4befe"   # Lavender

# font for all text in Discord, Steam, TIDAL and ZapZap (code blocks in Discord use MONO_FONT).
# Change it here and run the script again for those apps.
UI_FONT="Inter"
MONO_FONT="JetBrainsMono Nerd Font Mono"

TIDAL_DIR="$HOME/.var/app/com.mastermindzh.tidal-hifi/config/tidal-hifi"
TIDAL_CONF="$TIDAL_DIR/config.json"
TIDAL_THEME="Catppuccin-Mocha-Lavender.css"
TIDAL_CSS="$TIDAL_DIR/themes/$TIDAL_THEME"

ZAPZAP_CONF="$HOME/.config/ZapZap/ZapZap.conf"
ZAPZAP_CSS="$HOME/.local/share/ZapZap/customizations/global/css/catppuccin-mocha-lavender.css"

ZEN_PROFILE="$HOME/.config/zen/3ov5iht7.Default (release)"
ZEN_CHROME="$ZEN_PROFILE/chrome"
ZEN_USERJS="$ZEN_PROFILE/user.js"
ZEN_PREF='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'

ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
skip() { printf '  \033[33m–\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗\033[0m %s\n' "$*"; }

# copy a file to <file>.bak-catppuccin once (a second run keeps the original backup)
backup()  { [ -e "$1" ] && [ ! -e "$1$B" ] && cp -a -- "$1" "$1$B"; return 0; }
restore() { if [ -e "$1$B" ]; then mv -f -- "$1$B" "$1" && ok "zurück: ${1#$HOME/}"; fi; }
remove()  { if [ -e "$1" ]; then rm -f -- "$1" && ok "entfernt: ${1#$HOME/}"; fi; }
# puts the fonts into a theme file (the themes below are written with @UI_FONT@ / @MONO_FONT@)
setfont() { sed -i "s/@UI_FONT@/$UI_FONT/g; s/@MONO_FONT@/$MONO_FONT/g" "$1"; }

# --- these apps rewrite their settings when they quit, so they must be closed --
# (Zen only has to be restarted afterwards)
running=""
want discord && pgrep -x Discord >/dev/null 2>&1 && running="$running Discord"
want steam   && pgrep -x steam   >/dev/null 2>&1 && running="$running Steam"
want tidal   && pgrep -f 'com\.mastermindzh\.tidal-hifi|(^|/)tidal-hifi( |$)' >/dev/null 2>&1 && running="$running TIDAL"
# ZapZap is a Python app, so it is also searched in the command lines - but not in this
# script's own ones (they contain "zapzap" when you name the app)
zapzap_running() {
    local p
    for p in $(pgrep -x zapzap; pgrep -f '(^|/| )zapzap( |$)'); do
        case "$(tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null)" in
            *catppuccin-apps*|'') ;;
            *) return 0 ;;
        esac
    done
    return 1
}
want zapzap  && zapzap_running && running="$running ZapZap"
if [ -n "$running" ]; then
    echo "Bitte zuerst komplett schließen:$running"
    echo "(ZapZap läuft im Tray weiter: Rechtsklick aufs Tray-Icon -> Quit)"
    exit 1
fi
command -v python3 >/dev/null || { echo "python3 fehlt"; exit 1; }

# =============================================================================
if [ "$UNDO" = 1 ]; then
    if want discord; then echo "== Undo Discord"; restore "$VENCORD"; remove "$VENCORD_EXTRA"; fi
    if want steam; then
        echo "== Undo Steam"; restore "$MILLENNIUM"; restore "$QUICKCSS"
        if [ -f "$STEAM_THEME/skin.json" ] && grep -q '"author": "catppuccin-apps.sh"' "$STEAM_THEME/skin.json"; then
            rm -f -- "$STEAM_THEME/skin.json" "$STEAM_THEME/catppuccin.css" && rmdir -- "$STEAM_THEME" 2>/dev/null
            ok "entfernt: ${STEAM_THEME#$HOME/}"
        fi
    fi
    if want tidal;  then echo "== Undo TIDAL";  restore "$TIDAL_CONF";  remove "$TIDAL_CSS"; fi
    if want zapzap; then echo "== Undo ZapZap"; restore "$ZAPZAP_CONF"; remove "$ZAPZAP_CSS"; fi
    if want zen; then
        echo "== Undo Zen"
        for f in "$ZEN_CHROME/userChrome.css" "$ZEN_CHROME/userContent.css"; do
            if [ -e "$f$B" ]; then restore "$f"
            elif [ -e "$f" ] && head -1 "$f" | grep -q "Catppuccin Mocha Lavender"; then remove "$f"; fi
        done
        remove "$ZEN_CHROME/zen-logo-mocha.svg"
        if [ -e "$ZEN_USERJS$B" ]; then restore "$ZEN_USERJS"
        elif [ -e "$ZEN_USERJS" ] && [ "$(grep -v -e '^//' -e '^$' "$ZEN_USERJS")" = "$ZEN_PREF" ]; then remove "$ZEN_USERJS"; fi
    fi
    echo "Fertig. Die Apps neu starten."
    exit 0
fi

# =============================================================================
if want discord; then
echo "== Discord (Vencord)"
if [ -f "$VENCORD" ]; then
    mkdir -p "$(dirname "$VENCORD_EXTRA")"
    cat > "$VENCORD_EXTRA" <<'CATPPUCCIN_DISCORD_EXTRA_END'
/**
 * @name Catppuccin extras (font)
 * @author catppuccin-apps.sh
 * @description One font for all text, mono font for code. Goes together with Catppuccin Mocha (Online Themes).
 * @version 1.0
 */

/* --- Font: one font for all text, mono for code (set in catppuccin-apps.sh) -- */
:root, .theme-dark, .theme-light, .visual-refresh {
  --font-primary: "@UI_FONT@", sans-serif !important;
  --font-display: "@UI_FONT@", sans-serif !important;
  --font-headline: "@UI_FONT@", sans-serif !important;
  --font-code: "@MONO_FONT@", monospace !important;
}
body, body *:not(code):not(pre):not(code *):not(pre *) {
  font-family: "@UI_FONT@", sans-serif !important;
}
code, pre, code *, pre * {
  font-family: "@MONO_FONT@", monospace !important;
}
CATPPUCCIN_DISCORD_EXTRA_END
    setfont "$VENCORD_EXTRA"
    backup "$VENCORD"
    python3 - "$VENCORD" "$DISCORD_URL" "$VENCORD_EXTRA_NAME" <<'PY' && ok "Catppuccin Mocha Lavender (online) + Schrift $UI_FONT (lokales Theme) eingeschaltet"
import json, sys
path, url, extra = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path) as f: d = json.load(f)
links = d.get("themeLinks") or []
if url not in links: links.append(url)
d["themeLinks"] = links
themes = d.get("enabledThemes") or []
if extra not in themes: themes.append(extra)
d["enabledThemes"] = themes
with open(path, "w") as f: json.dump(d, f, indent=2, ensure_ascii=False); f.write("\n")
PY
else skip "Vencord nicht gefunden ($VENCORD)"; fi
fi

# =============================================================================
if want steam; then
echo "== Steam (Millennium)"
if [ -f "$MILLENNIUM" ] && [ -d "$STEAMUI_CSS" ] && [ -d "$(dirname "$(dirname "$STEAM_THEME")")" ]; then
    # Catppuccin colours: Steam's own stylesheets with the colours swapped
    gen=$(mktemp)
    if python3 - "$STEAMUI_CSS" "$ACCENT" > "$gen" <<'CATPPUCCIN_STEAM_RECOLOR_PY'
#!/usr/bin/env python3
"""
Recolour the normal Steam client to Catppuccin Mocha (layout stays 100 % Steam).

Reads Steam's own stylesheets (steamui/css/*.css), finds every rule that sets a
colour and writes the same rule again with the colour swapped for its Catppuccin
counterpart:
  - greys / blue-greys  -> the Catppuccin grey ramp (crust ... text), by brightness
  - colours             -> the Catppuccin colour of the same hue (blue -> accent)
Each selector gets "html " in front, which makes it a tiny bit more specific than
Steam's own rule, so it wins no matter in which order Steam loads its files.
Inline styles (game artwork etc.) still win, nothing gets !important unless
Steam's own rule had it.

Rounded corners: every corner Steam already rounds a little (1-8 px) gets
rounder (6-10 px), pictures get 6 px. Circles and big radii stay as they are.

Steam renames its classes with updates -> run again after a Steam update.
usage: steam_recolor.py <steamui/css dir> <accent hex> > output.css
"""
import math, os, re, sys

# --- Catppuccin Mocha ---------------------------------------------------------
RAMP = ["11111b", "181825", "1e1e2e", "313244", "45475a", "585b70", "6c7086",
        "7f849c", "9399b2", "a6adc8", "bac2de", "cdd6f4"]   # crust ... text
ACC = {"rosewater": "f5e0dc", "flamingo": "f2cdcd", "pink": "f5c2e7", "mauve": "cba6f7",
       "red": "f38ba8", "maroon": "eba0ac", "peach": "fab387", "yellow": "f9e2af",
       "green": "a6e3a1", "teal": "94e2d5", "sky": "89dceb", "sapphire": "74c7ec",
       "blue": "89b4fa", "lavender": "b4befe"}

def hex2rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def lin(c): c /= 255; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def oklab(rgb):
    r, g, b = (lin(c) for c in rgb)
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (x ** (1 / 3) if x > 0 else 0 for x in (l, m, s))
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(A, B), (math.degrees(math.atan2(B, A)) + 360) % 360
def mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

RAMP_RGB = [hex2rgb(h) for h in RAMP]
RAMP_L = [oklab(c)[0] for c in RAMP_RGB]
# Steam grey  ->  position on the Catppuccin ramp (0 = crust, 11 = text)
ANCHORS = [("000000", 0.0), ("0e141b", 0.0), ("171a21", 1.0), ("1e2329", 1.6), ("23262e", 2.0),
           ("2a2e33", 2.5), ("3d4450", 3.0), ("4e5561", 4.0), ("67707b", 6.0), ("8b929a", 8.0),
           ("b8bcbf", 10.0), ("dcdedf", 11.0), ("ffffff", 11.0)]
ANCH = sorted((oklab(hex2rgb(h))[0], p) for h, p in ANCHORS)

def ramp_at(pos):
    pos = max(0.0, min(11.0, pos)); i = min(10, int(pos))
    return mix(RAMP_RGB[i], RAMP_RGB[i + 1], pos - i)

def grey(L):
    for (l0, p0), (l1, p1) in zip(ANCH, ANCH[1:]):
        if L <= l1:
            t = 0 if l1 == l0 else (L - l0) / (l1 - l0)
            return ramp_at(p0 + (p1 - p0) * max(0.0, t))
    return ramp_at(11)

def hue_accent(h, accent):
    if h < 15 or h >= 345: return ACC["maroon"]
    if h < 45:  return ACC["red"]
    if h < 75:  return ACC["peach"]
    if h < 115: return ACC["yellow"]
    if h < 165: return ACC["green"]
    if h < 200: return ACC["teal"]
    if h < 225: return ACC["sky"]
    if h < 280: return accent            # Steam's own blue = your accent
    if h < 315: return ACC["mauve"]
    return ACC["pink"]

BASE_RGB = hex2rgb("1e1e2e")
_cache = {}
def recolor(rgb, accent):
    key = (rgb, accent)
    if key in _cache: return _cache[key]
    L, C, H = oklab(rgb)
    if C < 0.055:                         # grey or blue-grey -> grey ramp
        out = grey(L)
    else:                                 # real colour -> Catppuccin colour, same darkness
        acc = hex2rgb(hue_accent(H, accent)); La = oklab(acc)[0]
        if L >= 0.55:                     # normal/bright colours -> the Catppuccin colour itself
            out = acc
        else:                             # dark shades: mix the colour into Base, keep it dark
            t = max(0.0, min(0.9, (La - L) / max(0.01, La - RAMP_L[2])))
            out = mix(acc, BASE_RGB, t)
    _cache[key] = out
    return out

COLOR_RE = re.compile(r'#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3,4})\b|rgba?\(\s*[0-9.]+%?\s*,?\s*[0-9.]+%?\s*,?\s*[0-9.]+%?\s*(?:[,/]\s*[0-9.]+%?\s*)?\)')

def parse_color(tok):
    if tok.startswith('#'):
        h = tok[1:]
        if len(h) in (3, 4): h = ''.join(c * 2 for c in h)
        a = int(h[6:8], 16) / 255 if len(h) == 8 else None
        return hex2rgb(h[:6]), a
    nums = re.findall(r'[0-9.]+%?', tok)
    def ch(v): return round(float(v[:-1]) * 2.55) if v.endswith('%') else round(float(v))
    rgb = tuple(max(0, min(255, ch(v))) for v in nums[:3])
    a = None
    if len(nums) > 3:
        v = nums[3]; a = float(v[:-1]) / 100 if v.endswith('%') else float(v)
    return rgb, a

def fmt(rgb, a):
    if a is None or a >= 1: return '#%02x%02x%02x' % rgb
    return 'rgba(%d, %d, %d, %s)' % (rgb + (('%.3f' % a).rstrip('0').rstrip('.') or '0',))

def map_value(val, accent):
    def rep(m):
        rgb, a = parse_color(m.group(0))
        if a == 0: return m.group(0)                      # fully transparent: leave
        return fmt(recolor(rgb, accent), a)
    return COLOR_RE.sub(rep, val)

# --- which properties carry colours -------------------------------------------
PURE = {"color", "background-color", "border-color", "border-top-color", "border-right-color",
        "border-bottom-color", "border-left-color", "border-block-color", "border-inline-color",
        "border-block-start-color", "border-block-end-color", "border-inline-start-color",
        "border-inline-end-color", "outline-color", "fill", "stroke", "caret-color",
        "text-decoration-color", "column-rule-color", "accent-color", "scrollbar-color",
        "box-shadow", "text-shadow", "background-image", "-webkit-text-fill-color",
        "-webkit-text-stroke-color", "stop-color", "flood-color", "lighting-color"}
SHORT = {"border": "border-color", "border-top": "border-top-color", "border-right": "border-right-color",
         "border-bottom": "border-bottom-color", "border-left": "border-left-color",
         "outline": "outline-color", "text-decoration": "text-decoration-color",
         "column-rule": "column-rule-color"}

def gradients(val):
    out, i = [], 0
    while True:
        m = re.compile(r'(?:repeating-)?(?:linear|radial|conic)-gradient\(').search(val, i)
        if not m: return out
        depth, j = 0, m.end() - 1
        while j < len(val):
            if val[j] == '(': depth += 1
            elif val[j] == ')':
                depth -= 1
                if depth == 0: break
            j += 1
        out.append(val[m.start():j + 1]); i = j + 1

# --- rounder corners ---------------------------------------------------------
RADIUS_PROPS = {"border-radius", "border-top-left-radius", "border-top-right-radius",
                "border-bottom-left-radius", "border-bottom-right-radius",
                "border-start-start-radius", "border-start-end-radius",
                "border-end-start-radius", "border-end-end-radius"}
PX_RE = re.compile(r'(?<![\w.-])(\d*\.?\d+)px\b')

def rounder(val):
    """small px radii -> bigger: 1 px -> 4, 2 -> 6, 3-4 -> 8, 5-8 -> 10; rest unchanged"""
    def rep(m):
        v = float(m.group(1))
        if v <= 0: return m.group(0)
        if v <= 1: return '4px'
        if v <= 2: return '6px'
        if v <= 4: return '8px'
        if v <= 8: return '10px'
        return m.group(0)
    return PX_RE.sub(rep, val)

def convert_decl(prop, val, accent):
    """-> list of (prop, newval) or []"""
    imp = ''
    v = val.strip()
    if v.lower().endswith('!important'):
        imp = ' !important'; v = v[:-10].strip()
    p = prop.strip().lower()
    if p in RADIUS_PROPS or (p.startswith('--') and 'radius' in p):
        if 'calc(' in v or 'var(' in v or 'min(' in v or 'max(' in v: return []
        nv = rounder(v)
        return [(prop.strip(), nv + imp)] if nv != v else []
    if not COLOR_RE.search(v): return []
    res = []
    if p.startswith('--') or p in PURE or p == 'filter':
        nv = map_value(v, accent)
        if nv != v: res.append((prop.strip(), nv + imp))
    elif p in SHORT:
        cols = COLOR_RE.findall(v)
        if len(cols) == 1:
            res.append((SHORT[p], map_value(cols[0], accent) + imp))
    elif p == 'background':
        g = gradients(v)
        rest = v
        for x in g: rest = rest.replace(x, ' ')
        if g and 'url(' not in v:
            res.append(('background-image', ', '.join(map_value(x, accent) for x in g) + imp))
        cols = COLOR_RE.findall(rest)
        if len(cols) == 1:
            res.append(('background-color', map_value(cols[0], accent) + imp))
    return res

# --- tiny CSS parser (Steam's CSS is minified webpack output) -------------------
def strip_comments(s): return re.sub(r'/\*.*?\*/', '', s, flags=re.S)

def split_top(s, sep):
    parts, depth, cur, q = [], 0, [], None
    for c in s:
        if q:
            cur.append(c)
            if c == q: q = None
            continue
        if c in '"\'': q = c
        elif c in '([': depth += 1
        elif c in ')]': depth -= 1
        if c == sep and depth == 0:
            parts.append(''.join(cur)); cur = []
        else: cur.append(c)
    parts.append(''.join(cur))
    return parts

def blocks(s):
    """yield (prelude, body) for each top-level 'prelude { body }'"""
    i, n = 0, len(s)
    while i < n:
        j, q = i, None
        while j < n:
            c = s[j]
            if q:
                if c == q: q = None
            elif c in '"\'': q = c
            elif c == '{': break
            elif c == ';' and s[i:j].lstrip().startswith('@'):   # @import/@charset
                break
            j += 1
        if j >= n: return
        if s[j] == ';': i = j + 1; continue
        depth, k, q = 1, j + 1, None
        while k < n and depth:
            c = s[k]
            if q:
                if c == q: q = None
            elif c in '"\'': q = c
            elif c == '{': depth += 1
            elif c == '}': depth -= 1
            k += 1
        yield s[i:j].strip(), s[j + 1:k - 1]
        i = k

def bump(sel):
    sel = sel.strip()
    if not sel: return sel
    low = sel.lower()
    if low.startswith(':root'): return ':root:is(html)' + sel[5:]
    if re.match(r'html(?![\w-])', low): return 'html:is(html)' + sel[4:]
    return 'html ' + sel

# Steam's big library button: one component, these classes say which state it is in.
# Its background becomes a light Catppuccin colour, so its text + icon get dark text (Crust).
BUTTON_STATES = ("Launch", "Play", "PlayMusic", "Stream", "Connect", "Download", "Update",
                 "PreLoad", "Resume", "Pause", "Install", "BorrowApp", "Stop")
BUTTON_RE = re.compile(r'\.(?:%s)(?![\w-])' % '|'.join(BUTTON_STATES))
BUTTON_SELECTORS = []

def convert(css, accent, out):
    for pre, body in blocks(css):
        if pre.startswith('@'):
            name = pre.split()[0].lower()
            if name in ('@media', '@supports', '@container', '@layer', '@document'):
                buf = []
                convert(body, accent, buf)
                if buf: out.append(pre + '{' + ''.join(buf) + '}')
            continue
        if '{' in body: continue                       # nested CSS: skip
        decls = []
        for d in split_top(body, ';'):
            if ':' not in d: continue
            prop, val = d.split(':', 1)
            decls += convert_decl(prop, val, accent)
        if decls:
            sels = ','.join(bump(x) for x in split_top(pre, ','))
            out.append(sels + '{' + ';'.join('%s:%s' % pv for pv in decls) + '}')
            if any(pv[0].startswith('background') for pv in decls):
                for x in split_top(pre, ','):
                    if BUTTON_RE.search(x) and '::' not in x:
                        BUTTON_SELECTORS.append(bump(x))

def main():
    d, accent = sys.argv[1], sys.argv[2].lstrip('#').lower()
    files = sorted(f for f in os.listdir(d) if f.endswith('.css'))
    out = []
    for f in files:
        with open(os.path.join(d, f), encoding='utf-8', errors='ignore') as fh:
            convert(strip_comments(fh.read()), accent, out)
    sys.stdout.write('/* catppuccin-apps.sh: Steam recoloured to Catppuccin Mocha from %d Steam stylesheets */\n' % len(files))
    sys.stdout.write('/* pictures (game art, icons, avatars) with rounded corners; radii Steam sets itself win */\n')
    sys.stdout.write(':where(img){border-radius:6px}\n')
    sys.stdout.write('\n'.join(out) + '\n')
    if BUTTON_SELECTORS:
        seen = list(dict.fromkeys(BUTTON_SELECTORS))
        crust = '#' + RAMP[0]
        sys.stdout.write('/* Play / Install / Update button: dark text and icon on the light Catppuccin colour */\n')
        sys.stdout.write(','.join(seen) + '{color:%s}\n' % crust)
        sys.stdout.write(','.join(s + ' svg :is(path,polygon,rect,circle):not([fill="none"])' for s in seen)
                         + '{fill:currentColor}\n')
        sys.stdout.write(','.join(s + ' svg [stroke]:not([stroke="none"])' for s in seen)
                         + '{stroke:currentColor}\n')

if __name__ == '__main__':
    main()
CATPPUCCIN_STEAM_RECOLOR_PY
    then
        # 1) own Millennium theme: ~/.local/share/Steam/millennium/themes/Catppuccin-Mocha-Lavender
        mkdir -p -- "$STEAM_THEME"
        { cat <<'CATPPUCCIN_STEAM_THEME_CSS_END'
/* --- Catppuccin Mocha Lavender (Millennium theme by catppuccin-apps.sh) ------
   Normal Steam layout. Below: the font from catppuccin-apps.sh,
   then Steam's own colour rules again with Catppuccin Mocha colours
   and rounder corners.
   Generated from your Steam files: after a Steam update run
   "bash catppuccin-apps.sh steam" again. */
* {
  font-family: "@UI_FONT@" !important;
}
CATPPUCCIN_STEAM_THEME_CSS_END
          cat "$gen"; } > "$STEAM_THEME/catppuccin.css"
        setfont "$STEAM_THEME/catppuccin.css"
        cat > "$STEAM_THEME/skin.json" <<'CATPPUCCIN_STEAM_SKIN_END'
{
  "name": "Catppuccin Mocha Lavender",
  "author": "catppuccin-apps.sh",
  "description": "Normal Steam layout in Catppuccin Mocha with the Lavender accent, one font for all text and rounder corners. Made from your own Steam files: after a Steam update run 'bash catppuccin-apps.sh steam' again.",
  "version": "1.0.0",
  "tags": ["Catppuccin", "Mocha", "Dark"],
  "UseDefaultPatches": false,
  "Patches": [
    { "MatchRegexString": ".*", "TargetCss": "catppuccin.css" }
  ]
}
CATPPUCCIN_STEAM_SKIN_END
        ok "Theme angelegt: ${STEAM_THEME#$HOME/} ($(grep -c '{' "$gen") Steam-Regeln)"

        # 2) Millennium uses this theme
        backup "$MILLENNIUM"
        python3 - "$MILLENNIUM" "$STEAM_THEME_NAME" <<'PY' && ok "Millennium: Theme \"Catppuccin Mocha Lavender\" aktiv"
import json, sys
path, name = sys.argv[1], sys.argv[2]
with open(path) as f: d = json.load(f)
d.setdefault("themes", {})["activeTheme"] = name
with open(path, "w") as f: json.dump(d, f, indent=2, ensure_ascii=False); f.write("\n")
PY

        # 3) the older version of this script wrote everything into the Quick CSS:
        #    put the Quick CSS back the way it was before
        if [ -f "$QUICKCSS" ] && grep -q "catppuccin-apps.sh" "$QUICKCSS"; then
            if [ -e "$QUICKCSS$B" ]; then cp -a -- "$QUICKCSS$B" "$QUICKCSS"
            else printf '/* Quick CSS file created by Millennium */\n' > "$QUICKCSS"; fi
            ok "Quick CSS wieder wie vorher (alles steckt jetzt im Theme)"
        fi
    else
        fail "Umfärben fehlgeschlagen, Steam unverändert"
    fi
    rm -f -- "$gen"
else skip "Millennium oder Steam-Dateien nicht gefunden"; fi
fi

# =============================================================================
if want tidal; then
echo "== TIDAL Hi-Fi"
if [ -f "$TIDAL_CONF" ]; then
    mkdir -p "$(dirname "$TIDAL_CSS")"
    cat > "$TIDAL_CSS" <<'CATPPUCCIN_TIDAL_CSS_END'
html {
  --sidebar-background: #1e1e2e;
  --sidebar-hover-background: #585b70;
  --sidebar-menu-top-text: #a6adc8;
  --sidebar-menu-playlist-text: #a6adc8;
  --search-background: #1e1e2e;
  --main-background: #1e1e2e;
  --main-navigation-control-background: #1e1e2e;
  --main-feed-button-background: #1e1e2e;
  --player-control-background: #313244;
  --player-control-active-button: #b4befe;
  --player-progress-bar: #b4befe;
  --indicator-hifi-background: #a6e3a1;
  --indicator-hifi-span: #11111b;
  --player-control-favorite: #f38ba8;
  --search-dialog-background: #313244;
  --right-queue-background: #1e1e2e;
  --market-divider-fill-color: transparent;
  --market-header-divider-color: transparent;
  --market-core-divider-10-color: transparent;
  --market-core-divider-20-color: transparent;
  --market-row-normal-state-separator-color: transparent;
  --market-row-hover-state-separator-color: transparent;
  --market-row-hover-state-bg-color: transparent;
  --market-row-normal-state-bg-color: transparent;
}

#sidebar {
  background-color: #1e1e2e;
}

[class*=_sidebarWrapper_] {
  background-color: #1e1e2e;
}

#sidebar [class*=_header_] {
  background-color: #1e1e2e;
}

[class*=_navigationItem_] {
  color: #a6adc8;
  transition: background-color 0.15s ease, color 0.15s ease;
}
[class*=_navigationItem_]:hover {
  background-color: #585b70;
  color: #cdd6f4;
}
[class*=_navigationItem_][data-status=active], [class*=_navigationItem_][aria-current=page] {
  color: #cdd6f4;
}

[class*=_contentItem_] {
  color: #a6adc8;
  transition: background-color 0.15s ease;
}
[class*=_contentItem_]:hover {
  background-color: #585b70;
  color: #bac2de;
}
[class*=_contentItem_][data-status=active] {
  color: #b4befe;
}

[class*=_collectionWrapper_] {
  border-color: #313244;
}

[class*=_fixedNavigation_] {
  border-color: #313244;
}

#sidebar ::-webkit-scrollbar {
  width: 6px;
}

#sidebar ::-webkit-scrollbar-thumb {
  background-color: #585b70;
  border-radius: 3px;
}

#sidebar ::-webkit-scrollbar-track {
  background-color: transparent;
}

[class*=_actionButton_] {
  color: #a6adc8;
}
[class*=_actionButton_]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

#mainHeader {
  background-color: #1e1e2e;
}

[data-test=header] {
  background-color: #1e1e2e;
}

[data-test=navigation-arrows] button {
  color: #a6adc8;
  background-color: #1e1e2e;
  border-color: #313244;
}
[data-test=navigation-arrows] button:hover {
  background-color: #585b70;
  color: #cdd6f4;
}
[data-test=navigation-arrows] button:disabled {
  color: #45475a;
}

[class*=_logo_][href="/"] {
  color: #cdd6f4;
}

[class*=_buttonContainer_] button {
  color: #a6adc8;
}
[class*=_buttonContainer_] button:hover {
  color: #cdd6f4;
}

[class*=_searchField_][class*=_searchField_] {
  background-color: #1e1e2e;
  color: #cdd6f4;
  border-color: transparent;
  border-radius: 8px;
}
[class*=_searchField_][class*=_searchField_]::placeholder {
  color: #a6adc8;
}
[class*=_searchField_][class*=_searchField_]:focus {
  border-color: #45475a;
  background-color: #313244;
}

input[class*=_searchField_] {
  background-color: #1e1e2e;
  color: #cdd6f4;
  border-color: transparent;
  border-radius: 8px;
}
input[class*=_searchField_]::placeholder {
  color: #a6adc8;
}
input[class*=_searchField_]:focus {
  border-color: #45475a;
  background-color: #313244;
}

[class*=_searchFieldWithPopover_] [class*=_container_] {
  background-color: #1e1e2e;
  border-color: transparent;
  border-radius: 8px;
}
[class*=_searchFieldWithPopover_] [class*=_container_]:focus-within {
  border-color: #45475a;
  background-color: #313244;
}

[class*=_searchFieldFilter_] {
  background-color: #313244;
  color: #cdd6f4;
  border-color: #45475a;
}

#main {
  background-color: #1e1e2e;
}

[class*=_mainContainer_] {
  background-color: #1e1e2e;
}

[class*=_containerRow_] {
  background-color: #1e1e2e;
}
[class*=_containerRow_]:hover {
  background-color: #1e1e2e !important;
}

.mainContent {
  color: #cdd6f4;
}

[class*=_headerContainer_] {
  background-color: #1e1e2e;
}

[class*=_dataContainer_] {
  background-color: #1e1e2e;
}

[class*=_detailContainer_] {
  background-color: #1e1e2e;
}

[class*=_actionContainer_] button:hover {
  background-color: #585b70;
  color: #cdd6f4;
}

[id^=footerPlayer] {
  background-color: #1e1e2e;
}

[class*=_footerPlayerWrapper_] {
  background-color: #1e1e2e;
}

[class*=_controlWrapper_] {
  background-color: #313244;
}

[class*=_mediaControlButtons_] button {
  color: #a6adc8;
}
[class*=_mediaControlButtons_] button:hover {
  color: #cdd6f4;
}
[class*=_mediaControlButtons_] button[data-status=playing], [class*=_mediaControlButtons_] button[aria-pressed=true] {
  color: #b4befe;
}

[class*=_progressBar_] [class*=_progressBarFill_] {
  background-color: #b4befe;
}

[class*=_volume_] {
  color: #a6adc8;
}
[class*=_volume_]:hover {
  color: #cdd6f4;
}

[class*=_trackListWrapper_] {
  background-color: #1e1e2e;
}

[class*=_tracklistHeaderContainer_] {
  background-color: #1e1e2e;
}

[class*=_trackRow_] {
  color: #bac2de;
}
[class*=_trackRow_]:hover {
  background-color: #585b70;
  color: #cdd6f4;
}
[class*=_trackRow_][data-status=playing] {
  color: #b4befe;
  background-color: #6c7086;
}

[class*=_mediaPlayerControls_] button {
  color: #a6adc8;
}
[class*=_mediaPlayerControls_] button:hover {
  color: #cdd6f4;
}
[class*=_mediaPlayerControls_] button[data-status=playing] {
  color: #b4befe;
}

[class*=_favoriteButton_] {
  color: #a6adc8;
}
[class*=_favoriteButton_]:hover {
  color: #f38ba8;
}
[class*=_favoriteButton_][data-favorite=true] {
  color: #f38ba8;
}

[class*=_feedModule_] {
  background-color: #1e1e2e;
}
[class*=_feedModule_]:hover {
  background-color: #1e1e2e !important;
}

[class*=_cardContainer_] {
  background-color: #1e1e2e;
  transition: background-color 0.15s ease;
}
[class*=_cardContainer_]:hover {
  background-color: #313244;
}

[class*=_feedTitle_] {
  color: #cdd6f4;
}

[class*=_subtitle_] {
  color: #a6adc8;
}

[class*=_container_][class*=_header_] {
  background-color: #1e1e2e;
}

[class*=_sectionHeader_] {
  background-color: #1e1e2e !important;
}

#main [class*=_header_] {
  background-color: transparent;
}

[class*=_header_] [class*=_marketText_] {
  color: #cdd6f4;
}

[class*=_headerColumn_] {
  color: #a6adc8;
}

[class*=_overline_] {
  color: #a6adc8;
}

[class*=_feedItem_],
[class*=_feedCard_] {
  background-color: #313244;
  border-color: #313244;
}

[class*=_textContainer_] {
  color: #cdd6f4;
}

[class*=_filter_] {
  color: #a6adc8;
}

a {
  color: #94e2d5;
}
a:hover {
  color: #89b4fa;
}

::selection {
  background-color: #6c7086;
  color: #cdd6f4;
}

[class*=_queueWrapper_] {
  background-color: #313244;
}

[class*=_modal_],
[class*=_dialog_] {
  background-color: #313244;
  color: #cdd6f4;
}

[class*=_contextMenuWrapper_] {
  background-color: #313244;
  border-color: #45475a;
}

[class*=_contextMenuItem_] {
  color: #bac2de;
}
[class*=_contextMenuItem_]:hover {
  background-color: #585b70;
  color: #cdd6f4;
}

#footerPlayer,
[data-test=footer-player] {
  background-color: #1e1e2e;
  border-top: 1px solid #313244;
}

#footerPlayer [class*=_leftColumn_] {
  color: #cdd6f4;
}
#footerPlayer [class*=_leftColumn_] a {
  color: #cdd6f4;
}
#footerPlayer [class*=_leftColumn_] a:hover {
  color: #89b4fa;
}

[data-test=footer-track-title] a {
  color: #cdd6f4;
}
[data-test=footer-track-title] a:hover {
  color: #89b4fa;
}

#footerPlayer [class*=_descriptionText_] a {
  color: #bac2de;
}
#footerPlayer [class*=_descriptionText_] a:hover {
  color: #89b4fa;
}

#playbackControlBar button,
[data-test=play-controls] button {
  color: #a6adc8;
  transition: color 0.15s ease;
}
#playbackControlBar button:hover,
[data-test=play-controls] button:hover {
  color: #cdd6f4;
}
#playbackControlBar button.withBackground[aria-checked=true],
[data-test=play-controls] button.withBackground[aria-checked=true] {
  background-color: #313244;
}
#playbackControlBar button.withBackground[aria-checked=true] path,
[data-test=play-controls] button.withBackground[aria-checked=true] path {
  fill: #b4befe;
}

[class*=_playbackButton_] button {
  color: #cdd6f4;
}

#progressBar,
[data-test=progress-bar] {
  color: #b4befe;
}

[class*=_progressBarWrapper_] {
  color: #b4befe;
}

[class*=_indicator_][class*=_fillingBlock_] {
  background-color: #b4befe;
}

[data-test=footer-favorite-button][aria-checked=true] svg,
[data-test=now-playing-favorite-button][aria-checked=true] svg {
  color: #f38ba8;
}

[data-test=now-playing],
#nowPlaying,
[class*=_nowPlayingContainer_] {
  background-color: #1e1e2e !important;
  background-image: none !important;
  color: #cdd6f4;
}

[class*=_innerContainer_] {
  background-color: transparent;
}

#nowPlayingHeader,
[data-test=header-container] {
  background-color: transparent;
}

[class*=_playingFrom_] {
  color: #a6adc8;
}
[class*=_playingFrom_] a {
  color: #94e2d5;
}
[class*=_playingFrom_] a:hover {
  color: #89b4fa;
}

[class*=_baseButton_][data-test=close-now-playing],
[class*=_baseButton_][data-test=request-fullscreen],
[class*=_closeButton_] {
  color: #a6adc8;
  background-color: transparent;
}
[class*=_baseButton_][data-test=close-now-playing]:hover,
[class*=_baseButton_][data-test=request-fullscreen]:hover,
[class*=_closeButton_]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}
[class*=_baseButton_][data-test=close-now-playing] span,
[class*=_baseButton_][data-test=request-fullscreen] span,
[class*=_closeButton_] span {
  color: #bac2de;
}

[class*=_leftColumn_][class*=_albumMediaQueries_],
[class*=_leftColumn_] {
  color: #cdd6f4;
}

.overlay[class*=_albumImageOverlay_],
[class*=_albumImageOverlay_] {
  color: #cdd6f4;
  background-color: rgba(0, 0, 0, 0.5);
}

[class*=_infoWrapper_] {
  background-color: transparent;
}

[data-test=now-playing-track-title] {
  color: #cdd6f4;
}

[class*=_artistNameColor_] {
  color: #bac2de;
}
[class*=_artistNameColor_]:hover {
  color: #89b4fa;
}

[class*=_subTitleText_] {
  color: #bac2de;
}
[class*=_subTitleText_] a {
  color: #bac2de;
}
[class*=_subTitleText_] a:hover {
  color: #89b4fa;
}

[class*=_buttonsContainer_] [data-test=now-playing-favorite-button],
[class*=_buttonsContainer_] [data-test=now-playing-context-menu] {
  color: #a6adc8;
}
[class*=_buttonsContainer_] [data-test=now-playing-favorite-button]:hover,
[class*=_buttonsContainer_] [data-test=now-playing-context-menu]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[class*=_tabs_][class*=_tabItems_] {
  background-color: transparent;
  border-color: #45475a;
}

[class*=_tabItem_] {
  color: #a6adc8;
  background-color: transparent;
  transition: color 0.15s ease, background-color 0.15s ease;
}
[class*=_tabItem_]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}
[class*=_tabItem_] span,
[class*=_tabItem_] [data-wave-color] {
  color: inherit !important;
}
[class*=_tabItem_] svg {
  color: inherit;
}

[class*=_tabItem_][class*=_activeTab_] {
  color: #cdd6f4;
}

[class*=_tabPanelStyles_] {
  background-color: transparent;
  color: #cdd6f4;
}

[class*=_playQueueTab_] {
  background-color: transparent;
}

[class*=_playQueueItemsContainer_],
[data-test=nowplaying-playqueue] {
  background-color: transparent;
}

[class*=_stickyHeader_] {
  background-color: #1e1e2e;
  color: #cdd6f4;
}

[class*=_groupTitle_] {
  color: #cdd6f4;
  background-color: transparent;
}
[class*=_groupTitle_] a {
  color: #94e2d5;
}
[class*=_groupTitle_] a:hover {
  color: #89b4fa;
}

[class*=_clearButton_] {
  color: #a6adc8;
}
[class*=_clearButton_]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[data-test=playqueue-item] {
  color: #bac2de;
  background-color: transparent;
}
[data-test=playqueue-item]:hover {
  background-color: #585b70;
}

[class*=_containerPriorityHistory_] {
  opacity: 0.6;
}
[class*=_containerPriorityHistory_]:hover {
  opacity: 1;
}

[class*=_titleLink_] {
  color: #cdd6f4;
}
[class*=_titleLink_]:hover {
  color: #89b4fa;
}

[class*=_textHigh_] {
  color: #b4befe;
}

[class*=_nowPlayingIconContainer_] {
  color: #b4befe;
}

[class*=_iconHigh_] {
  color: #b4befe;
}

[class*=_artistText_] {
  color: #a6adc8;
}
[class*=_artistText_] a {
  color: #a6adc8;
}
[class*=_artistText_] a:hover {
  color: #89b4fa;
}

[class*=_titleArtistGroup_] {
  color: #cdd6f4;
}

[class*=_actions_] button {
  color: #a6adc8;
}
[class*=_actions_] button:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[class*=_removeButton_] {
  color: #a6adc8;
}
[class*=_removeButton_]:hover {
  color: #f38ba8;
  background-color: #585b70;
}

[class*=_nowPlayingCell_] {
  background-color: transparent;
}

[class*=_bottomGradient_] {
  background: linear-gradient(transparent, #1e1e2e);
}

[class*=_dropContainer_] {
  background-color: transparent;
}

[class*=_suggestionsTab_] {
  background-color: transparent;
  color: #cdd6f4;
}

[class*=_creditsTab_] {
  background-color: transparent;
  color: #cdd6f4;
}
[class*=_creditsTab_] [class*=_divider_] {
  background-color: #313244 !important;
}

[data-test=mp-toggle-now-playing],
[class*=_toggleButton_] {
  color: #a6adc8;
}
[data-test=mp-toggle-now-playing]:hover,
[class*=_toggleButton_]:hover {
  color: #cdd6f4;
}

[class*=_nowPlayingVisible_] {
  background-color: inherit;
}

[class*=_toggleArrowIcon_] {
  color: inherit;
}

[class*=_nowPlayingButton_] {
  color: #a6adc8;
}
[class*=_nowPlayingButton_]:hover {
  color: #cdd6f4;
}

[data-test=playqueue-scroll]::-webkit-scrollbar {
  width: 6px;
}
[data-test=playqueue-scroll]::-webkit-scrollbar-thumb {
  background-color: #585b70;
  border-radius: 3px;
}
[data-test=playqueue-scroll]::-webkit-scrollbar-track {
  background-color: transparent;
}

.os-theme-tidal .os-scrollbar-handle {
  background-color: #585b70;
  border-radius: 3px;
}
.os-theme-tidal .os-scrollbar-track {
  background-color: transparent;
}

.settings-window {
  --black: #1e1e2e;
  --black-lighter: #11111b;
  --black-lightest: #313244;
  --grey-darkest: #45475a;
  --grey-darker: #585b70;
  --grey: #a6adc8;
  --white: #cdd6f4;
  --tidal-blue: #94e2d5;
  --tidal-red: #f38ba8;
  color: #cdd6f4;
  background: #1e1e2e;
  overflow: hidden;
}

.settings-window__wrapper {
  background: #1e1e2e;
  box-shadow: inset 0 0 2px 0 #11111b;
}

.settings-window__close-button:hover {
  background: #313244;
}

.tabs__trigger + label {
  color: #a6adc8;
}
.tabs__trigger + label:hover {
  color: #cdd6f4;
}

.tabs__trigger:checked + label {
  color: #b4befe;
}

.tabs__separator {
  border-color: #45475a;
}

.settings input:checked + label {
  border-bottom: 2px solid #b4befe;
  color: #b4befe;
}

.tabs__content::-webkit-scrollbar-thumb {
  background-color: #585b70;
}

.group {
  border-bottom: none;
}

.group__title {
  color: #cdd6f4;
}

.group__option {
  background: #313244;
  border-color: #313244;
}

.group__options-group {
  background: #313244;
  border-color: #313244;
}
.group__options-group .group__option {
  border-bottom-color: #45475a;
}

.group__content h4 {
  color: #cdd6f4;
}

.group__content p,
.group__description p {
  color: #bac2de;
}

.group__description .text-input {
  border-bottom: solid 1px #45475a;
  color: #cdd6f4;
}

.group__description .text-input:focus {
  border-color: #b4befe;
  color: #cdd6f4;
}

.text-input {
  background-color: #45475a;
  color: #cdd6f4;
  border-color: #45475a;
}
.text-input::placeholder {
  color: #a6adc8;
}

.tags__tag {
  background: #89b4fa;
  color: #1e1e2e;
}
.tags__tag:hover, .tags__tag:focus-within {
  background: #cba6f7;
}

.tags__tag__text {
  color: inherit;
}

.tags__tag__remove {
  color: inherit;
  opacity: 0.8;
}
.tags__tag__remove:hover {
  opacity: 1;
}

.button {
  background: #313244;
  color: #cdd6f4;
  border-color: #45475a;
}
.button:hover {
  background: #45475a;
}
.button.primary {
  background: #b4befe;
  color: #1e1e2e;
}
.button.primary:hover {
  background: #89b4fa;
}

.select-input {
  background-color: #313244;
  color: #cdd6f4;
  border-color: #45475a;
}

.select-input option {
  background-color: #313244;
}

.select-input option:disabled {
  color: #a6adc8;
}

.hotkey-binding kbd {
  background: #b4befe;
  color: #1e1e2e;
}

.hotkey-binding.editing {
  background: #45475a;
}

.switch {
  border: none;
  background-color: transparent;
}

.switch input:checked + .switch__slider {
  background-color: #b4befe;
}

.switch input:checked + .switch__slider::before {
  background-color: #1e1e2e;
}

.switch input:focus + .switch__slider {
  box-shadow: none;
}

.switch:has(:focus-visible) {
  outline: 2px solid #b4befe;
  outline-offset: 2px;
  border-radius: 40px;
}

.switch__slider {
  background-color: #585b70;
}

.switch__slider::before {
  background-color: #a6adc8;
}

.textarea {
  background: #313244;
  color: #bac2de;
  border-color: #45475a;
}

.footer__note {
  color: #a6adc8;
}

.footer__button {
  color: #94e2d5;
}

.footer__button:hover {
  color: #a6e3a1;
}

.external-link {
  color: #94e2d5;
}
.external-link:hover {
  color: #a6e3a1;
}

.file-msg {
  color: #94e2d5 !important;
}

#tidal-hifi-titlebar {
  background: #1e1e2e !important;
}

[class*=sidebarWrapper] {
  background-color: #1e1e2e;
}

#sidebar [class*=header_] {
  background-color: #1e1e2e;
}

[class*=_sectionHeader_] {
  background-color: #1e1e2e !important;
}

[class*=logoWrapper] {
  background-color: #1e1e2e;
}

[class*=logoButton],
[data-test=sidebar-logo] {
  color: #cdd6f4;
}

[class*=versionBadge] {
  color: #a6adc8;
}

[class*=submenu_] {
  background-color: #313244;
  border-color: #45475a;
}

[class*=submenuItem] {
  color: #a6adc8;
}
[class*=submenuItem]:hover {
  background-color: #585b70;
  color: #cdd6f4;
}

[class*=collapseButton],
[data-test=sidebar-collapse],
[data-test=sidebar-expand] {
  color: #a6adc8;
}
[class*=collapseButton]:hover,
[data-test=sidebar-collapse]:hover,
[data-test=sidebar-expand]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[data-test=shortcut-list] [class*=shortcutItem] {
  color: #bac2de;
}
[data-test=shortcut-list] [class*=shortcutItem]:hover {
  background-color: #585b70;
}
[data-test=shortcut-list] [class*=textWrapper] {
  color: #bac2de;
}

[data-test=create-folder-or-playlist] {
  color: #a6adc8;
}
[data-test=create-folder-or-playlist]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[class*=_header_]::before {
  -webkit-backdrop-filter: none !important;
  backdrop-filter: none !important;
  background: transparent !important;
}

[class*=logo_][class*=logoVisible] {
  color: #cdd6f4;
}

[data-test=header-profile-menu-button],
[class*=profileMenuButton] {
  color: #a6adc8;
}
[data-test=header-profile-menu-button]:hover,
[class*=profileMenuButton]:hover {
  color: #cdd6f4;
}

[class*=profilePicture] {
  border-color: #313244;
}

[class*=searchField] {
  background-color: #1e1e2e;
  color: #cdd6f4;
  border-color: transparent;
  border-radius: 8px;
}
[class*=searchField]::placeholder {
  color: #a6adc8;
}
[class*=searchField]:focus, [class*=searchField]:focus-within {
  border-color: #45475a;
  background-color: #313244;
}

[class*=searchFieldWithPopover] [class*=container] {
  background-color: #1e1e2e;
  border-color: transparent;
  border-radius: 8px;
}
[class*=searchFieldWithPopover] [class*=container]:focus-within {
  border-color: #45475a;
  background-color: #313244;
}

[data-test=search-popover-container] {
  background-color: #313244;
}

.mainContent {
  color: #cdd6f4;
  background-color: #1e1e2e;
}

[class*=pageHeader] {
  background-color: #1e1e2e;
}

[class*=feed_][data-test=home-page-feed],
[class*=feed_] {
  background-color: #1e1e2e;
}

[data-test=spotlight-banner] [class*=slide_] {
  background-color: #313244;
}
[data-test=spotlight-banner] [class*=leftSection] {
  color: #cdd6f4;
}
[data-test=spotlight-banner] [class*=brandingTitle] {
  color: #cdd6f4;
}

[class*=cardContainer],
[class*=card_] {
  background-color: #1e1e2e;
  transition: background-color 0.15s ease;
}
[class*=cardContainer]:hover,
[class*=card_]:hover {
  background-color: #1e1e2e;
}

[class*=textContent] {
  color: #cdd6f4;
}

[class*=subtitle] {
  color: #a6adc8;
}

[class*=description] {
  color: #bac2de;
}

[class*=headerTitleContainer] {
  color: #cdd6f4;
}

[class*=headerText] {
  color: #cdd6f4;
}

[class*=marketText] {
  color: inherit;
}

[data-test=view-all-link],
[class*=viewAllButton] {
  color: #94e2d5;
}
[data-test=view-all-link]:hover,
[class*=viewAllButton]:hover {
  color: #89b4fa;
}

[class*=overlay] [class*=css-75d7zy] {
  background-color: #b4befe;
  color: #11111b;
}

[class*=playButtonContainer] [class*=playButtonInner] {
  background-color: #b4befe;
}

[class*=headerContainer] {
  background-color: #1e1e2e;
}

[class*=detailContainer] {
  background-color: #1e1e2e;
}

[class*=sortButton] {
  color: #a6adc8;
}
[class*=sortButton]:hover {
  color: #cdd6f4;
}

[class*=trackListWrapper] {
  background-color: #1e1e2e;
}

[data-test=tracklist-row],
[class*=trackRow_] {
  color: #bac2de;
}
[data-test=tracklist-row]:hover,
[class*=trackRow_]:hover {
  background-color: #585b70;
  color: #cdd6f4;
}
[data-test=tracklist-row][data-status=playing], [data-test=tracklist-row][data-test-is-playing=true],
[class*=trackRow_][data-status=playing],
[class*=trackRow_][data-test-is-playing=true] {
  color: #b4befe;
  background-color: #6c7086;
}

[class*=album] {
  color: #bac2de;
}

[class*=favoriteButton] {
  color: #a6adc8;
}
[class*=favoriteButton]:hover {
  color: #f38ba8;
}
[class*=favoriteButton][aria-checked=true] {
  color: #f38ba8;
}

[data-test=explicit-badge],
[class*=explicitBadge],
[data-test=quality-badge-LOSSLESS],
[class*=qualityBadgeContainer] {
  color: #a6adc8;
}

#footerPlayer [class*=background_] {
  background-color: #1e1e2e !important;
}

[class*=playerContent] {
  background-color: #1e1e2e;
}

[data-test=track-info],
[class*=trackInfo] {
  color: #cdd6f4;
}

[class*=artworkContainer],
[data-test=player-details-toggle-now-playing] {
  border-color: #313244;
}

[class*=trackContent] {
  color: #cdd6f4;
}

[class*=titleArtistStack] {
  color: #cdd6f4;
}

[class*=titleContainer] a {
  color: #cdd6f4;
}
[class*=titleContainer] a:hover {
  color: #89b4fa;
}

[class*=artist_] [class*=item_],
[class*=artist_] [class*=link_] {
  color: #bac2de;
}
[class*=artist_] [class*=item_]:hover,
[class*=artist_] [class*=link_]:hover {
  color: #89b4fa;
}

[class*=playingFromText] a {
  color: #94e2d5;
}
[class*=playingFromText] a:hover {
  color: #89b4fa;
}

#footerPlayer [class*=actions_] button {
  color: #a6adc8;
}
#footerPlayer [class*=actions_] button:hover {
  color: #cdd6f4;
}

[class*=blockButton] {
  color: #a6adc8;
}
[class*=blockButton]:hover {
  color: #cdd6f4;
}

[class*=contextMenuButton] {
  color: #a6adc8;
}
[class*=contextMenuButton]:hover {
  color: #cdd6f4;
}

[class*=centerSection] {
  background-color: transparent;
}

#playbackControlBar button[aria-checked=true] path,
[data-test=play-controls] button[aria-checked=true] path {
  fill: #b4befe;
}
#playbackControlBar button.withBackground, #playbackControlBar button[class*=activeButton],
[data-test=play-controls] button.withBackground,
[data-test=play-controls] button[class*=activeButton] {
  background-color: #313244;
}

[class*=shuffleButton][aria-checked=true],
[data-test=shuffle][aria-checked=true] {
  color: #b4befe;
}

[class*=repeatButton][aria-checked=true],
[data-test=repeat][aria-checked=true] {
  color: #b4befe;
}

[class*=skipButton] {
  color: #a6adc8;
}
[class*=skipButton]:hover {
  color: #cdd6f4;
}

[class*=playbackButton],
[data-test=play-controls] [class*=playButtonInner] {
  color: #cdd6f4;
  background-color: transparent;
}

[class*=scrubberRow] {
  color: #a6adc8;
}

[class*=scrubberBar] {
  background-color: #585b70;
}

[class*=scrubberTime],
[class*=scrubberTimeText] {
  color: #a6adc8;
}

[class*=fillingBlock][class*=indicator] {
  background-color: #b4befe;
}

[class*=fillingBlock][class*=range] {
  background-color: #585b70;
}

[class*=knob] {
  background-color: #b4befe;
}

[class*=toolTip] {
  background-color: #45475a;
  color: #cdd6f4;
}

[class*=rightSection] {
  color: #a6adc8;
}

[class*=utilityContainer] {
  color: #a6adc8;
}

[class*=utilityButtons] button {
  color: #a6adc8;
}
[class*=utilityButtons] button:hover {
  color: #cdd6f4;
}

[data-test=play-queue-button] {
  color: #a6adc8;
  background-color: transparent !important;
}
[data-test=play-queue-button]:hover {
  color: #cdd6f4;
}
[data-test=play-queue-button][aria-pressed=true] {
  color: #b4befe;
}

[data-test=volume] {
  color: #a6adc8;
}
[data-test=volume]:hover {
  color: #cdd6f4;
}

[class*=sliderContainer] {
  background-color: transparent;
}

[class*=newNowPlaying] {
  background-color: #1e1e2e !important;
  background-image: none !important;
  --market-button-focus-ring-color: transparent;
  --market-core-focus-ring-color: #b4befe;
}

[data-test=now-playing-similar-tracks] [class*=radioSection] [class*=card_] {
  background-color: transparent;
}
[data-test=now-playing-similar-tracks] [class*=radioSection] [class*=contentContainer] {
  color: #bac2de;
}
[data-test=now-playing-similar-tracks] [class*=radioSection] [class*=subtitle] {
  color: #a6adc8;
}

[data-test=now-playing-mixes-and-radio-header],
[data-test=now-playing-mixes-and-radio-scroll] {
  background-color: transparent !important;
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
}

[data-test=now-playing-mixes-and-radio-scroll] [class*=card] {
  background-color: transparent !important;
}

#playQueueSidebar {
  background-color: #1e1e2e !important;
  background: #1e1e2e !important;
  border: none !important;
  border-color: transparent !important;
  border-width: 0 !important;
  box-shadow: none !important;
  outline: none !important;
}
#playQueueSidebar > * {
  background-color: #1e1e2e !important;
  border: none !important;
  box-shadow: none !important;
}

[class*=playQueueWrapper] {
  background-color: #1e1e2e;
}

[data-test=playqueue-header] {
  background-color: #1e1e2e;
}
[data-test=playqueue-header] [class*=headerButton] {
  color: #a6adc8;
}
[data-test=playqueue-header] [class*=headerButton]:hover {
  color: #cdd6f4;
}

[data-test=playqueue-save-button],
[data-test=playqueue-close-button] {
  color: #a6adc8;
}
[data-test=playqueue-save-button]:hover,
[data-test=playqueue-close-button]:hover {
  color: #cdd6f4;
}

[data-test=playqueue-title] {
  color: #cdd6f4;
}

[class*=playQueueItemsContainer],
[data-test=playqueue] {
  background-color: transparent;
}

[class*=playQueueItems] {
  background-color: transparent;
}

#playQueueSidebar [class*=stickyHeader] {
  background-color: #1e1e2e;
  color: #cdd6f4;
}

[data-test=playqueue-item] {
  color: #bac2de;
  background-color: transparent;
  border-bottom: 1px solid #313244;
}
[data-test=playqueue-item]:hover {
  background-color: #585b70;
}
[data-test=playqueue-item] img {
  border-radius: 4px;
}
[data-test=playqueue-item] [class*=artist] {
  color: #a6adc8;
}
[data-test=playqueue-item] [class*=duration] {
  color: #a6adc8;
}

[class*=dragHandle] {
  color: #a6adc8;
}
[class*=dragHandle]:hover {
  color: #cdd6f4;
}

[data-test=playqueue-item] [class*=more],
[data-test=playqueue-item] [class*=menu] {
  color: #a6adc8;
}
[data-test=playqueue-item] [class*=more]:hover,
[data-test=playqueue-item] [class*=menu]:hover {
  color: #cdd6f4;
}

#playQueueSidebar [class*=actions_] button {
  color: #a6adc8;
}
#playQueueSidebar [class*=actions_] button:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

[class*=removeButton],
[data-test=remove-button] {
  color: #a6adc8;
}
[class*=removeButton]:hover,
[data-test=remove-button]:hover {
  color: #f38ba8;
  background-color: #585b70;
}

[class*=bottomGradient] {
  background: linear-gradient(transparent, #1e1e2e);
}

[data-test=playqueue-scroll]::-webkit-scrollbar {
  width: 6px;
}
[data-test=playqueue-scroll]::-webkit-scrollbar-thumb {
  background-color: #585b70;
  border-radius: 3px;
}
[data-test=playqueue-scroll]::-webkit-scrollbar-track {
  background-color: transparent;
}

[class*=notificationWrapper] {
  color: #cdd6f4;
}

[class*=marketButton][class*=primary] {
  background-color: #b4befe;
  color: #11111b;
}
[class*=marketButton][class*=primary]:hover {
  opacity: 0.9;
}
[class*=marketButton][class*=secondary] {
  background-color: #313244;
  color: #cdd6f4;
  border-color: #45475a;
}
[class*=marketButton][class*=secondary]:hover {
  background-color: #585b70;
}
[class*=marketButton][class*=tertiary] {
  color: #a6adc8;
}
[class*=marketButton][class*=tertiary]:hover {
  color: #cdd6f4;
  background-color: #585b70;
}

#tidal-hifi-titlebar {
  background: #1e1e2e !important;
}

/* ==== catppuccin-apps.sh: TIDAL like the Waybar ===============================
   Everything in Catppuccin Base (#1e1e2e) like the Waybar, no darker sidebar or
   top bar. Cards, search field and arrows: Base with a 2 px Surface0 edge (like
   the Waybar). "For you" tiles and player bar in the same darker colour
   (Crust). Now-playing background always Base instead of the
   cover colour. Rounded corners everywhere. */

/* ---- TIDAL's own greys -> Catppuccin -------------------------------------- */
/* TIDAL writes its colours straight onto the theme element (inline style), so
   the colour names themselves are set here too (!important beats inline style) */
[data-market-theme] {
  --market-core-fill-black-color: #1e1e2e !important;
  --market-core-surface-5-color: #1e1e2e !important;
  --market-core-surface-10-color: #313244 !important;
  --market-core-surface-20-color: #313244 !important;
  --market-core-surface-30-color: #313244 !important;
  --market-action-card-background-color: #1e1e2e !important;
  --market-content-card-background-color: #1e1e2e !important;
}
:root,
[data-market-theme] {
  --market-core-fill-black-dark-mode-color: #1e1e2ee6 !important;
  --market-core-surface-10-dark-mode-color: #313244 !important;
  --market-core-surface-20-dark-mode-color: #313244 !important;
  --market-core-surface-30-dark-mode-color: #313244 !important;
  --market-action-card-background-dark-mode-color: #1e1e2e !important;
  --market-content-card-default-variant-background-dark-mode-color: #1e1e2e !important;
  --wave-color-solid-base-fill: #1e1e2e !important;
  --wave-color-solid-base-bright: #1e1e2e !important;
  --wave-color-solid-base-brighter: #313244 !important;
  --wave-color-solid-base-brightest: #45475a !important;
  --frosted-glass-nav-surface: #1e1e2e !important;
  --frosted-glass-floating-surface: #1e1e2e !important;

  /* rounded corners: TIDAL's corner sizes made rounder */
  --market-core-radius-33: 8px !important;   /* covers and thumbnails (was 2 px) */
  --market-core-radius-6: 8px !important;
  --market-core-radius-66: 8px !important;
  --market-core-radius-10: 10px !important;
  --market-core-radius-100: 10px !important;
  --market-core-radius-20: 15px !important;
  --market-core-radius-200: 15px !important;
  --market-core-radius-266: 15px !important;
  --wave-border-radius--extra-small: 8px !important;
  --wave-border-radius--small: 10px !important;
  --wave-border-radius--regular: 15px !important;
  --floating-panel-border-radius: 15px !important;
}

html,
body {
  background: #1e1e2e !important;
}

/* top bar: no dark shade when the page is scrolled */
[class*="_header_"][class*="_scrolled_"]::before {
  opacity: 0 !important;
}

/* thin line between sidebar and page */
[data-test="main-layout-sidebar-wrapper"]::after {
  background: #313244 !important;
}

/* ---- cards ("For you" tiles etc.): Base with a Surface0 edge -------------- */
[class*="_marketCard_"] {
  --market-action-card-hover-background-color: #313244 !important;
  --market-action-card-pressed-background-color: #45475a !important;
  background-color: #1e1e2e !important;
}
[class*="_marketCard_"],
[class*="_marketCard_"]::before,
[class*="_marketCard_"] [class*="_cardInteractiveTrigger_"] {
  border-radius: 12px !important;
}
[class*="_marketCard_"]::before {
  border: 2px solid #313244 !important;
}

/* ---- search field and back/forward arrows: like the Waybar --------------- */
.searchFieldWithinSearchFieldWithPopover,
[data-test="navigation-arrows"] {
  background: #1e1e2e !important;
  -webkit-backdrop-filter: none !important;
  backdrop-filter: none !important;
  border: none !important;
  box-shadow: inset 0 0 0 2px #313244 !important;
}
.searchFieldWithinSearchFieldWithPopover {
  border-radius: 15px !important;
}
.searchFieldWithinSearchFieldWithPopover:focus-within {
  box-shadow: inset 0 0 0 2px #b4befe !important;
}
.searchFieldWithinSearchFieldWithPopover input,
.searchFieldWithinSearchFieldWithPopover [class*="_searchField_"],
[data-test="navigation-arrows"] button {
  background: transparent !important;
}

/* ---- "For you" tiles at the top: same colour as the player bar (Crust) ---- */
[class*="_shortcutItem_"] {
  background-color: #11111b !important;
}

/* ---- player bar: darker than the rest (Crust), floating and round --------- */
#footerPlayer {
  background: #11111b !important;
  border: none !important;
  border-radius: 15px !important;
  left: 10px !important;
  right: 10px !important;
  bottom: 10px !important;
}
#footerPlayer::before,
#footerPlayer::after,
#footerPlayer [class*="_veil_"] {
  display: none !important;
}
#footerPlayer [class*=background_],
#footerPlayer [class*=playerContent],
#footerPlayer [class*=_footerPlayerWrapper_] {
  background: transparent !important;
}
#footerPlayer [class*="_badge_"] {
  background: #1e1e2e !important;
}

/* ---- now playing (full screen song): always Base, not the cover colour ---- */
#nowPlaying,
#nowPlaying > [class*="_background_"],
[class*="_nowPlayingContainer_"] {
  background: #1e1e2e !important;
}
#nowPlaying > [class*="_background_"] > * {
  display: none !important;
}
[class*="_container_"][class*="_nowPlayingVisible_"] {
  background: #1e1e2e !important;
  -webkit-backdrop-filter: none !important;
  backdrop-filter: none !important;
  box-shadow: inset 0 0 0 2px #313244 !important;
}

/* --- Font (catppuccin-apps.sh): one font for all text, emoji stay emoji ------ */
body, body *:not(code):not(pre):not(code *):not(pre *) {
  font-family: "@UI_FONT@", "Noto Color Emoji", sans-serif !important;
}
CATPPUCCIN_TIDAL_CSS_END
    setfont "$TIDAL_CSS"
    backup "$TIDAL_CONF"
    python3 - "$TIDAL_CONF" "$TIDAL_THEME" <<'PY' && ok "Theme-Datei angelegt und ausgewählt: $TIDAL_THEME"
import json, sys
path, theme = sys.argv[1], sys.argv[2]
with open(path) as f: d = json.load(f)
d["theme"] = theme
with open(path, "w") as f: json.dump(d, f, indent="\t", ensure_ascii=False)
PY
else skip "TIDAL Hi-Fi (Flatpak) nicht gefunden"; fi
fi

# =============================================================================
if want zapzap; then
echo "== ZapZap (WhatsApp)"
if [ -f "$ZAPZAP_CONF" ]; then
    mkdir -p "$(dirname "$ZAPZAP_CSS")"
    cat > "$ZAPZAP_CSS" <<'CATPPUCCIN_WHATSAPP_CSS_END'
/* ==UserStyle==
@name WhatsApp Web Catppuccin
@namespace github.com/catppuccin/userstyles/styles/whatsapp-web
@homepageURL https://github.com/catppuccin/userstyles/tree/main/styles/whatsapp-web
@version 2026.08.16
@updateURL https://github.com/catppuccin/userstyles/raw/main/styles/whatsapp-web/catppuccin.user.less
@supportURL https://github.com/catppuccin/userstyles/issues?q=is%3Aopen+is%3Aissue+label%3Awhatsapp-web
@description Soothing pastel theme for WhatsApp Web
@author Catppuccin
@license MIT

@preprocessor less
@var select lightFlavor "Light Flavor" ["latte:Latte*", "frappe:Frappé", "macchiato:Macchiato", "mocha:Mocha"]
@var select darkFlavor "Dark Flavor" ["latte:Latte", "frappe:Frappé", "macchiato:Macchiato", "mocha:Mocha*"]
@var select accentColor "Accent" ["rosewater:Rosewater", "flamingo:Flamingo", "pink:Pink", "mauve:Mauve*", "red:Red", "maroon:Maroon", "peach:Peach", "yellow:Yellow", "green:Green", "teal:Teal", "blue:Blue", "sapphire:Sapphire", "sky:Sky", "lavender:Lavender", "subtext0:Gray"]

@var checkbox lighterMessages "Elevated incoming messages" 0
==/UserStyle== */
/* deno-fmt-ignore */
/* deno-fmt-ignore */
@media all {
  /* Note: Some variables appear to be applied on :root,
  but without using :has there doesn't seem to be a good
  way to target the root whenever a certain theme is applied.
  */
  :root:has( > :not(.dark)),
  :root .color-refresh,
  .color-refresh,
  .app-wrapper-web.app-wrapper-web,
  .app-wrapper-web.app-wrapper-web:root {
    color-scheme: dark;
    --WDS-accent: #b4befe;
    --WDS-accent-RGB: 180, 190, 254;
    --WDS-accent-rgb: 180, 190, 254;
    --WDS-accent-deemphasized: rgba(180, 190, 254, 0.3);
    --WDS-accent-deemphasized-RGB: 180, 190, 254;
    --WDS-accent-deemphasized-rgb: 180, 190, 254;
    --WDS-accent-emphasized: #e6eaff;
    --WDS-accent-emphasized-RGB: 230.32894737, 233.61842105, 254.67105263;
    --WDS-accent-emphasized-rgb: 230.32894737, 233.61842105, 254.67105263;
    --WDS-secondary-negative: #f38ba8;
    --WDS-secondary-negative-RGB: 243, 139, 168;
    --WDS-secondary-negative-rgb: 243, 139, 168;
    --WDS-secondary-negative-deemphasized: rgba(243, 139, 168, 0.3);
    --WDS-secondary-negative-deemphasized-RGB: 243, 139, 168;
    --WDS-secondary-negative-deemphasized-rgb: 243, 139, 168;
    --WDS-secondary-negative-emphasized: #f38ba8;
    --WDS-secondary-negative-emphasized-RGB: 243, 139, 168;
    --WDS-secondary-negative-emphasized-rgb: 243, 139, 168;
    --WDS-secondary-positive: #a6e3a1;
    --WDS-secondary-positive-RGB: 166, 227, 161;
    --WDS-secondary-positive-rgb: 166, 227, 161;
    --WDS-secondary-positive-deemphasized: rgba(166, 227, 161, 0.3);
    --WDS-secondary-positive-deemphasized-RGB: 166, 227, 161;
    --WDS-secondary-positive-deemphasized-rgb: 166, 227, 161;
    --WDS-secondary-warning: #f9e2af;
    --WDS-secondary-warning-RGB: 249, 226, 175;
    --WDS-secondary-warning-rgb: 249, 226, 175;
    --WDS-secondary-warning-deemphasized: rgba(249, 226, 175, 0.3);
    --WDS-secondary-warning-deemphasized-RGB: 249, 226, 175;
    --WDS-secondary-warning-deemphasized-rgb: 249, 226, 175;
    --WDS-content-default: #cdd6f4;
    --WDS-content-default-RGB: 205, 214, 244;
    --WDS-content-default-rgb: 205, 214, 244;
    --WDS-content-deemphasized: #9399b2;
    --WDS-content-deemphasized-RGB: 147, 153, 178;
    --WDS-content-deemphasized-rgb: 147, 153, 178;
    --WDS-content-disabled: rgba(205, 214, 244, 0.5);
    --WDS-content-disabled-RGB: 205, 214, 244;
    --WDS-content-disabled-rgb: 205, 214, 244;
    --WDS-content-on-accent: #11111b;
    --WDS-content-on-accent-RGB: 17, 17, 27;
    --WDS-content-on-accent-rgb: 17, 17, 27;
    --WDS-content-action-default: #b4befe;
    --WDS-content-action-default-RGB: 180, 190, 254;
    --WDS-content-action-default-rgb: 180, 190, 254;
    --WDS-content-action-emphasized: #e6eaff;
    --WDS-content-action-emphasized-RGB: 230.32894737, 233.61842105, 254.67105263;
    --WDS-content-action-emphasized-rgb: 230.32894737, 233.61842105, 254.67105263;
    --WDS-content-external-link: #89b4fa;
    --WDS-content-external-link-RGB: 137, 180, 250;
    --WDS-content-external-link-rgb: 137, 180, 250;
    --WDS-content-inverse: #11111b;
    --WDS-content-inverse-RGB: 17, 17, 27;
    --WDS-content-inverse-rgb: 17, 17, 27;
    --WDS-content-read: #89b4fa;
    --WDS-content-read-RGB: 137, 180, 250;
    --WDS-content-read-rgb: 137, 180, 250;
    --WDS-background-wash-inset: #11111b;
    --WDS-background-wash-inset-RGB: 17, 17, 27;
    --WDS-background-wash-inset-rgb: 17, 17, 27;
    --WDS-background-wash-plain: #11111b;
    --WDS-background-wash-plain-RGB: 17, 17, 27;
    --WDS-background-wash-plain-rgb: 17, 17, 27;
    --WDS-background-elevated-wash-plain: #11111b;
    --WDS-background-elevated-wash-plain-RGB: 17, 17, 27;
    --WDS-background-elevated-wash-plain-rgb: 17, 17, 27;
    --WDS-background-elevated-wash-inset: #11111b;
    --WDS-background-elevated-wash-inset-RGB: 17, 17, 27;
    --WDS-background-elevated-wash-inset-rgb: 17, 17, 27;
    --WDS-background-dimmer: rgba(0, 0, 0, 0.3);
    --WDS-background-dimmer-RGB: 0, 0, 0;
    --WDS-background-dimmer-rgb: 0, 0, 0;
    --WDS-modal-backdrop-solid: #11111b;
    --WDS-modal-backdrop-solid-RGB: 17, 17, 27;
    --WDS-modal-backdrop-solid-rgb: 17, 17, 27;
    --WDS-surface-default: #181825;
    --WDS-surface-default-RGB: 24, 24, 37;
    --WDS-surface-default-rgb: 24, 24, 37;
    --background-default: var(--WDS-surface-default);
    --search-container-background: var(--WDS-surface-default);
    --WDS-surface-emphasized: #1e1e2e;
    --WDS-surface-emphasized-RGB: 30, 30, 46;
    --WDS-surface-emphasized-rgb: 30, 30, 46;
    --WDS-surface-elevated-default: #1e1e2e;
    --WDS-surface-elevated-default-RGB: 30, 30, 46;
    --WDS-surface-elevated-default-rgb: 30, 30, 46;
    --WDS-surface-elevated-emphasized: #303042;
    --WDS-surface-elevated-emphasized-RGB: 47.5, 48.4, 65.8;
    --WDS-surface-elevated-emphasized-rgb: 47.5, 48.4, 65.8;
    --WDS-surface-highlight: rgba(205, 214, 244, 0.2);
    --WDS-surface-highlight-RGB: 205, 214, 244;
    --WDS-surface-highlight-rgb: 205, 214, 244;
    --WDS-surface-inverse: #cdd6f4;
    --WDS-surface-inverse-RGB: 205, 214, 244;
    --WDS-surface-inverse-rgb: 205, 214, 244;
    --WDS-surface-pressed: rgba(205, 214, 244, 0.2);
    --WDS-surface-pressed-RGB: 205, 214, 244;
    --WDS-surface-pressed-rgb: 205, 214, 244;
    --WDS-lines-divider: rgba(205, 214, 244, 0.1);
    --WDS-lines-divider-RGB: 205, 214, 244;
    --WDS-lines-divider-rgb: 205, 214, 244;
    --WDS-lines-outline-default: #6c7086;
    --WDS-lines-outline-default-RGB: 108, 112, 134;
    --WDS-lines-outline-default-rgb: 108, 112, 134;
    --WDS-lines-outline-deemphasized: rgba(205, 214, 244, 0.3);
    --WDS-lines-outline-deemphasized-RGB: 205, 214, 244;
    --WDS-lines-outline-deemphasized-rgb: 205, 214, 244;
    --WDS-persistent-activity-indicator: rgba(166, 227, 161, 0.9);
    --WDS-persistent-activity-indicator-RGB: 166, 227, 161;
    --WDS-persistent-activity-indicator-rgb: 166, 227, 161;
    --WDS-persistent-always-black: #000;
    --WDS-persistent-always-black-RGB: 0, 0, 0;
    --WDS-persistent-always-black-rgb: 0, 0, 0;
    --WDS-persistent-always-white: #fff;
    --WDS-persistent-always-white-RGB: 255, 255, 255;
    --WDS-persistent-always-white-rgb: 255, 255, 255;
    --WDS-persistent-always-branded: #b4befe;
    --WDS-persistent-always-branded-RGB: 180, 190, 254;
    --WDS-persistent-always-branded-rgb: 180, 190, 254;
    --WDS-systems-bubble-surface-incoming: #1e1e2e;
    --WDS-systems-bubble-surface-incoming-RGB: 30, 30, 46;
    --WDS-systems-bubble-surface-incoming-rgb: 30, 30, 46;
    --WDS-systems-bubble-surface-outgoing: #3c3e58;
    --WDS-systems-bubble-surface-outgoing-RGB: 60, 62, 87.6;
    --WDS-systems-bubble-surface-outgoing-rgb: 60, 62, 87.6;
    --WDS-systems-bubble-content-deemphasized: rgba(205, 214, 244, 0.5);
    --WDS-systems-bubble-content-deemphasized-RGB: 205, 214, 244;
    --WDS-systems-bubble-content-deemphasized-rgb: 205, 214, 244;
    --WDS-systems-bubble-surface-overlay: #181825;
    --WDS-systems-bubble-surface-overlay-RGB: 24, 24, 37;
    --WDS-systems-bubble-surface-overlay-rgb: 24, 24, 37;
    --WDS-systems-bubble-surface-system: #181825;
    --WDS-systems-bubble-surface-system-RGB: 24, 24, 37;
    --WDS-systems-bubble-surface-system-rgb: 24, 24, 37;
    --WDS-systems-bubble-surface-e2e: #454041;
    --WDS-systems-bubble-surface-e2e-RGB: 69, 64.4, 64.6;
    --WDS-systems-bubble-surface-e2e-rgb: 69, 64.4, 64.6;
    --WDS-systems-bubble-content-e2e: #f9e2af;
    --WDS-systems-bubble-content-e2e-RGB: 249, 226, 175;
    --WDS-systems-bubble-content-e2e-rgb: 249, 226, 175;
    --WDS-systems-bubble-surface-business: #314048;
    --WDS-systems-bubble-surface-business-RGB: 48.8, 64.4, 72.2;
    --WDS-systems-bubble-surface-business-rgb: 48.8, 64.4, 72.2;
    --WDS-systems-chat-surface-composer: #1e1e2e;
    --WDS-systems-chat-surface-composer-RGB: 30, 30, 46;
    --WDS-systems-chat-surface-composer-rgb: 30, 30, 46;
    --WDS-systems-chat-background-wallpaper: #11111b;
    --WDS-systems-chat-background-wallpaper-RGB: 17, 17, 27;
    --WDS-systems-chat-background-wallpaper-rgb: 17, 17, 27;
    --WDS-systems-chat-foreground-wallpaper: #181825;
    --WDS-systems-chat-foreground-wallpaper-RGB: 24, 24, 37;
    --WDS-systems-chat-foreground-wallpaper-rgb: 24, 24, 37;
    --WDS-systems-chat-surface-tray: #1e1e2e;
    --WDS-systems-chat-surface-tray-RGB: 30, 30, 46;
    --WDS-systems-chat-surface-tray-rgb: 30, 30, 46;
    --WDS-systems-status-seen: rgba(205, 214, 244, 0.5);
    --WDS-systems-status-seen-RGB: 205, 214, 244;
    --WDS-systems-status-seen-rgb: 205, 214, 244;
    --WDS-components-platform-gesture-bar: rgba(17, 17, 27, 0.5);
    --WDS-components-platform-gesture-bar-RGB: 17, 17, 27;
    --WDS-components-platform-gesture-bar-rgb: 17, 17, 27;
    --WDS-components-platform-status-bar: rgba(17, 17, 27, 0.8);
    --WDS-components-platform-status-bar-RGB: 17, 17, 27;
    --WDS-components-platform-status-bar-rgb: 17, 17, 27;
    --WDS-components-surface-nav-bar: #1e1e2e;
    --WDS-components-surface-nav-bar-RGB: 30, 30, 46;
    --WDS-components-surface-nav-bar-rgb: 30, 30, 46;
    --WDS-app-wash: #313244;
    --WDS-app-wash-RGB: 49, 50, 68;
    --WDS-app-wash-rgb: 49, 50, 68;
    --WDS-white: #11111b;
    --WDS-white-RGB: 17, 17, 27;
    --WDS-white-rgb: 17, 17, 27;
    --white: #11111b;
    --white-rgb: 17, 17, 27;
    --attachment-type-stickers-color: #a6e3a1;
    --attachment-type-stickers-color-rgb: 166, 227, 161;
    --attachment-type-polls-color: #f9e2af;
    --attachment-type-polls-color-rgb: 249, 226, 175;
    --attachment-type-contacts-color: #89dceb;
    --attachment-type-contacts-color-rgb: 137, 220, 235;
    --attachment-type-camera-color: #f5c2e7;
    --attachment-type-camera-color-rgb: 245, 194, 231;
    --attachment-type-photos-color: #89b4fa;
    --attachment-type-photos-color-rgb: 137, 180, 250;
    --attachment-type-documents-color: #cba6f7;
    --attachment-type-documents-color-rgb: 203, 166, 247;
    --attachment-type-audio-color: #fab387;
    --attachment-type-audio-color-rgb: 250, 179, 135;
    /* \/ Note: Seems to be overwritten by a generated
    CSS variable, so has no effect :( */
    --attachment-type-event-color: #f5c2e7;
    --attachment-type-event-color-rgb: 245, 194, 231;
    --toast-background: #45475a;
    --toast-background-rgb: 69, 71, 90;
    --toast-text: #cdd6f4;
    --toast-text-rgb: 205, 214, 244;
    --picker-background: #45475a;
    --picker-background-rgb: 69, 71, 90;
    --butterbar-blue-nux-background: #89dceb;
    --butterbar-blue-nux-background-rgb: 137, 220, 235;
    --butterbar-blue-nux-icon-background: #20a3bb;
    --butterbar-blue-nux-icon-background-rgb: 31.73913043, 163.45652174, 187.26086957;
    --blue-light: #89b4fa;
    --blue-light-rgb: 137, 180, 250;
    --gray-500: #9399b2;
    --gray-500-rgb: 147, 153, 178;
    --focus-animation: #5a5e81;
    --focus-animation-rgb: 90, 94, 129.2;
    --focus-animation-deeper: #4b4e6c;
    --focus-animation-deeper-rgb: 75, 78, 108.4;
    --startup-icon: #45475a;
    --startup-icon-rgb: 69, 71, 90;
    --startup-background: #11111b;
    --startup-background-rgb: 17, 17, 27;
    --progress-background: #313244;
    --progress-background-rgb: 49, 50, 68;
    /* "About AI messages" icon */
    /* TODO: Meta AI/other bot colours */
    /* Toasts */
    /* Date picker */
    --date-picker-text-color: #cdd6f4;
    --date-picker-text-color-rgb: 205, 214, 244;
  }
  :root:has( > :not(.dark)) ::selection,
  :root .color-refresh ::selection,
  .color-refresh ::selection,
  .app-wrapper-web.app-wrapper-web ::selection,
  .app-wrapper-web.app-wrapper-web:root ::selection {
    background-color: rgba(180, 190, 254, 0.3);
  }
  :root:has( > :not(.dark)) input::placeholder,
  :root .color-refresh input::placeholder,
  .color-refresh input::placeholder,
  .app-wrapper-web.app-wrapper-web input::placeholder,
  .app-wrapper-web.app-wrapper-web:root input::placeholder,
  :root:has( > :not(.dark)) textarea::placeholder,
  :root .color-refresh textarea::placeholder,
  .color-refresh textarea::placeholder,
  .app-wrapper-web.app-wrapper-web textarea::placeholder,
  .app-wrapper-web.app-wrapper-web:root textarea::placeholder {
    color: #a6adc8 !important;
  }
  :root:has( > :not(.dark)) .st0,
  :root .color-refresh .st0,
  .color-refresh .st0,
  .app-wrapper-web.app-wrapper-web .st0,
  .app-wrapper-web.app-wrapper-web:root .st0 {
    fill: #b4befe !important;
    stroke: #313244;
  }
  :root:has( > :not(.dark)) input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  :root .color-refresh input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .color-refresh input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  :root:has( > :not(.dark)) input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  :root .color-refresh input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .color-refresh input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  :root:has( > :not(.dark)) input[type="time"]::-webkit-datetime-edit-second-field:focus,
  :root .color-refresh input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .color-refresh input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-second-field:focus,
  :root:has( > :not(.dark)) input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  :root .color-refresh input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .color-refresh input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  :root:has( > :not(.dark)) input[type="date"]::-webkit-datetime-edit-year-field:focus,
  :root .color-refresh input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .color-refresh input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-year-field:focus,
  :root:has( > :not(.dark)) input[type="date"]::-webkit-datetime-edit-month-field:focus,
  :root .color-refresh input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .color-refresh input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-month-field:focus,
  :root:has( > :not(.dark)) input[type="date"]::-webkit-datetime-edit-day-field:focus,
  :root .color-refresh input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .color-refresh input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-day-field:focus {
    background-color: #b4befe;
    color: #11111b;
  }
  :root:has( > :not(.dark)) [data-icon="wa-wordmark-refreshed"] path,
  :root .color-refresh [data-icon="wa-wordmark-refreshed"] path,
  .color-refresh [data-icon="wa-wordmark-refreshed"] path,
  .app-wrapper-web.app-wrapper-web [data-icon="wa-wordmark-refreshed"] path,
  .app-wrapper-web.app-wrapper-web:root [data-icon="wa-wordmark-refreshed"] path {
    fill: currentcolor;
  }
  :root:has( > :not(.dark)) #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  :root .color-refresh #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .color-refresh #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .app-wrapper-web.app-wrapper-web #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .app-wrapper-web.app-wrapper-web:root #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])) {
    color: var(--WDS-accent-emphasized);
  }
  :root:has( > :not(.dark)) .react-calendar__tile:disabled,
  :root .color-refresh .react-calendar__tile:disabled,
  .color-refresh .react-calendar__tile:disabled,
  .app-wrapper-web.app-wrapper-web .react-calendar__tile:disabled,
  .app-wrapper-web.app-wrapper-web:root .react-calendar__tile:disabled {
    color: #a6adc8;
  }
  :root:has( > :not(.dark)) .react-calendar__month-view__days__day--neighboringMonth,
  :root .color-refresh .react-calendar__month-view__days__day--neighboringMonth,
  .color-refresh .react-calendar__month-view__days__day--neighboringMonth,
  .app-wrapper-web.app-wrapper-web .react-calendar__month-view__days__day--neighboringMonth,
  .app-wrapper-web.app-wrapper-web:root .react-calendar__month-view__days__day--neighboringMonth {
    color: #9399b2;
  }
  :root:has(> .dark),
  .dark.color-refresh,
  .color-refresh.dark,
  .dark .app-wrapper-web.app-wrapper-web,
  .dark .app-wrapper-web.app-wrapper-web:root {
    color-scheme: dark;
    --WDS-accent: #b4befe;
    --WDS-accent-RGB: 180, 190, 254;
    --WDS-accent-rgb: 180, 190, 254;
    --WDS-accent-deemphasized: rgba(180, 190, 254, 0.3);
    --WDS-accent-deemphasized-RGB: 180, 190, 254;
    --WDS-accent-deemphasized-rgb: 180, 190, 254;
    --WDS-accent-emphasized: #e6eaff;
    --WDS-accent-emphasized-RGB: 230.32894737, 233.61842105, 254.67105263;
    --WDS-accent-emphasized-rgb: 230.32894737, 233.61842105, 254.67105263;
    --WDS-secondary-negative: #f38ba8;
    --WDS-secondary-negative-RGB: 243, 139, 168;
    --WDS-secondary-negative-rgb: 243, 139, 168;
    --WDS-secondary-negative-deemphasized: rgba(243, 139, 168, 0.3);
    --WDS-secondary-negative-deemphasized-RGB: 243, 139, 168;
    --WDS-secondary-negative-deemphasized-rgb: 243, 139, 168;
    --WDS-secondary-negative-emphasized: #f38ba8;
    --WDS-secondary-negative-emphasized-RGB: 243, 139, 168;
    --WDS-secondary-negative-emphasized-rgb: 243, 139, 168;
    --WDS-secondary-positive: #a6e3a1;
    --WDS-secondary-positive-RGB: 166, 227, 161;
    --WDS-secondary-positive-rgb: 166, 227, 161;
    --WDS-secondary-positive-deemphasized: rgba(166, 227, 161, 0.3);
    --WDS-secondary-positive-deemphasized-RGB: 166, 227, 161;
    --WDS-secondary-positive-deemphasized-rgb: 166, 227, 161;
    --WDS-secondary-warning: #f9e2af;
    --WDS-secondary-warning-RGB: 249, 226, 175;
    --WDS-secondary-warning-rgb: 249, 226, 175;
    --WDS-secondary-warning-deemphasized: rgba(249, 226, 175, 0.3);
    --WDS-secondary-warning-deemphasized-RGB: 249, 226, 175;
    --WDS-secondary-warning-deemphasized-rgb: 249, 226, 175;
    --WDS-content-default: #cdd6f4;
    --WDS-content-default-RGB: 205, 214, 244;
    --WDS-content-default-rgb: 205, 214, 244;
    --WDS-content-deemphasized: #9399b2;
    --WDS-content-deemphasized-RGB: 147, 153, 178;
    --WDS-content-deemphasized-rgb: 147, 153, 178;
    --WDS-content-disabled: rgba(205, 214, 244, 0.5);
    --WDS-content-disabled-RGB: 205, 214, 244;
    --WDS-content-disabled-rgb: 205, 214, 244;
    --WDS-content-on-accent: #11111b;
    --WDS-content-on-accent-RGB: 17, 17, 27;
    --WDS-content-on-accent-rgb: 17, 17, 27;
    --WDS-content-action-default: #b4befe;
    --WDS-content-action-default-RGB: 180, 190, 254;
    --WDS-content-action-default-rgb: 180, 190, 254;
    --WDS-content-action-emphasized: #e6eaff;
    --WDS-content-action-emphasized-RGB: 230.32894737, 233.61842105, 254.67105263;
    --WDS-content-action-emphasized-rgb: 230.32894737, 233.61842105, 254.67105263;
    --WDS-content-external-link: #89b4fa;
    --WDS-content-external-link-RGB: 137, 180, 250;
    --WDS-content-external-link-rgb: 137, 180, 250;
    --WDS-content-inverse: #11111b;
    --WDS-content-inverse-RGB: 17, 17, 27;
    --WDS-content-inverse-rgb: 17, 17, 27;
    --WDS-content-read: #89b4fa;
    --WDS-content-read-RGB: 137, 180, 250;
    --WDS-content-read-rgb: 137, 180, 250;
    --WDS-background-wash-inset: #11111b;
    --WDS-background-wash-inset-RGB: 17, 17, 27;
    --WDS-background-wash-inset-rgb: 17, 17, 27;
    --WDS-background-wash-plain: #11111b;
    --WDS-background-wash-plain-RGB: 17, 17, 27;
    --WDS-background-wash-plain-rgb: 17, 17, 27;
    --WDS-background-elevated-wash-plain: #11111b;
    --WDS-background-elevated-wash-plain-RGB: 17, 17, 27;
    --WDS-background-elevated-wash-plain-rgb: 17, 17, 27;
    --WDS-background-elevated-wash-inset: #11111b;
    --WDS-background-elevated-wash-inset-RGB: 17, 17, 27;
    --WDS-background-elevated-wash-inset-rgb: 17, 17, 27;
    --WDS-background-dimmer: rgba(0, 0, 0, 0.3);
    --WDS-background-dimmer-RGB: 0, 0, 0;
    --WDS-background-dimmer-rgb: 0, 0, 0;
    --WDS-modal-backdrop-solid: #11111b;
    --WDS-modal-backdrop-solid-RGB: 17, 17, 27;
    --WDS-modal-backdrop-solid-rgb: 17, 17, 27;
    --WDS-surface-default: #181825;
    --WDS-surface-default-RGB: 24, 24, 37;
    --WDS-surface-default-rgb: 24, 24, 37;
    --background-default: var(--WDS-surface-default);
    --search-container-background: var(--WDS-surface-default);
    --WDS-surface-emphasized: #1e1e2e;
    --WDS-surface-emphasized-RGB: 30, 30, 46;
    --WDS-surface-emphasized-rgb: 30, 30, 46;
    --WDS-surface-elevated-default: #1e1e2e;
    --WDS-surface-elevated-default-RGB: 30, 30, 46;
    --WDS-surface-elevated-default-rgb: 30, 30, 46;
    --WDS-surface-elevated-emphasized: #303042;
    --WDS-surface-elevated-emphasized-RGB: 47.5, 48.4, 65.8;
    --WDS-surface-elevated-emphasized-rgb: 47.5, 48.4, 65.8;
    --WDS-surface-highlight: rgba(205, 214, 244, 0.2);
    --WDS-surface-highlight-RGB: 205, 214, 244;
    --WDS-surface-highlight-rgb: 205, 214, 244;
    --WDS-surface-inverse: #cdd6f4;
    --WDS-surface-inverse-RGB: 205, 214, 244;
    --WDS-surface-inverse-rgb: 205, 214, 244;
    --WDS-surface-pressed: rgba(205, 214, 244, 0.2);
    --WDS-surface-pressed-RGB: 205, 214, 244;
    --WDS-surface-pressed-rgb: 205, 214, 244;
    --WDS-lines-divider: rgba(205, 214, 244, 0.1);
    --WDS-lines-divider-RGB: 205, 214, 244;
    --WDS-lines-divider-rgb: 205, 214, 244;
    --WDS-lines-outline-default: #6c7086;
    --WDS-lines-outline-default-RGB: 108, 112, 134;
    --WDS-lines-outline-default-rgb: 108, 112, 134;
    --WDS-lines-outline-deemphasized: rgba(205, 214, 244, 0.3);
    --WDS-lines-outline-deemphasized-RGB: 205, 214, 244;
    --WDS-lines-outline-deemphasized-rgb: 205, 214, 244;
    --WDS-persistent-activity-indicator: rgba(166, 227, 161, 0.9);
    --WDS-persistent-activity-indicator-RGB: 166, 227, 161;
    --WDS-persistent-activity-indicator-rgb: 166, 227, 161;
    --WDS-persistent-always-black: #000;
    --WDS-persistent-always-black-RGB: 0, 0, 0;
    --WDS-persistent-always-black-rgb: 0, 0, 0;
    --WDS-persistent-always-white: #fff;
    --WDS-persistent-always-white-RGB: 255, 255, 255;
    --WDS-persistent-always-white-rgb: 255, 255, 255;
    --WDS-persistent-always-branded: #b4befe;
    --WDS-persistent-always-branded-RGB: 180, 190, 254;
    --WDS-persistent-always-branded-rgb: 180, 190, 254;
    --WDS-systems-bubble-surface-incoming: #1e1e2e;
    --WDS-systems-bubble-surface-incoming-RGB: 30, 30, 46;
    --WDS-systems-bubble-surface-incoming-rgb: 30, 30, 46;
    --WDS-systems-bubble-surface-outgoing: #3c3e58;
    --WDS-systems-bubble-surface-outgoing-RGB: 60, 62, 87.6;
    --WDS-systems-bubble-surface-outgoing-rgb: 60, 62, 87.6;
    --WDS-systems-bubble-content-deemphasized: rgba(205, 214, 244, 0.5);
    --WDS-systems-bubble-content-deemphasized-RGB: 205, 214, 244;
    --WDS-systems-bubble-content-deemphasized-rgb: 205, 214, 244;
    --WDS-systems-bubble-surface-overlay: #181825;
    --WDS-systems-bubble-surface-overlay-RGB: 24, 24, 37;
    --WDS-systems-bubble-surface-overlay-rgb: 24, 24, 37;
    --WDS-systems-bubble-surface-system: #181825;
    --WDS-systems-bubble-surface-system-RGB: 24, 24, 37;
    --WDS-systems-bubble-surface-system-rgb: 24, 24, 37;
    --WDS-systems-bubble-surface-e2e: #454041;
    --WDS-systems-bubble-surface-e2e-RGB: 69, 64.4, 64.6;
    --WDS-systems-bubble-surface-e2e-rgb: 69, 64.4, 64.6;
    --WDS-systems-bubble-content-e2e: #f9e2af;
    --WDS-systems-bubble-content-e2e-RGB: 249, 226, 175;
    --WDS-systems-bubble-content-e2e-rgb: 249, 226, 175;
    --WDS-systems-bubble-surface-business: #314048;
    --WDS-systems-bubble-surface-business-RGB: 48.8, 64.4, 72.2;
    --WDS-systems-bubble-surface-business-rgb: 48.8, 64.4, 72.2;
    --WDS-systems-chat-surface-composer: #1e1e2e;
    --WDS-systems-chat-surface-composer-RGB: 30, 30, 46;
    --WDS-systems-chat-surface-composer-rgb: 30, 30, 46;
    --WDS-systems-chat-background-wallpaper: #11111b;
    --WDS-systems-chat-background-wallpaper-RGB: 17, 17, 27;
    --WDS-systems-chat-background-wallpaper-rgb: 17, 17, 27;
    --WDS-systems-chat-foreground-wallpaper: #181825;
    --WDS-systems-chat-foreground-wallpaper-RGB: 24, 24, 37;
    --WDS-systems-chat-foreground-wallpaper-rgb: 24, 24, 37;
    --WDS-systems-chat-surface-tray: #1e1e2e;
    --WDS-systems-chat-surface-tray-RGB: 30, 30, 46;
    --WDS-systems-chat-surface-tray-rgb: 30, 30, 46;
    --WDS-systems-status-seen: rgba(205, 214, 244, 0.5);
    --WDS-systems-status-seen-RGB: 205, 214, 244;
    --WDS-systems-status-seen-rgb: 205, 214, 244;
    --WDS-components-platform-gesture-bar: rgba(17, 17, 27, 0.5);
    --WDS-components-platform-gesture-bar-RGB: 17, 17, 27;
    --WDS-components-platform-gesture-bar-rgb: 17, 17, 27;
    --WDS-components-platform-status-bar: rgba(17, 17, 27, 0.8);
    --WDS-components-platform-status-bar-RGB: 17, 17, 27;
    --WDS-components-platform-status-bar-rgb: 17, 17, 27;
    --WDS-components-surface-nav-bar: #1e1e2e;
    --WDS-components-surface-nav-bar-RGB: 30, 30, 46;
    --WDS-components-surface-nav-bar-rgb: 30, 30, 46;
    --WDS-app-wash: #313244;
    --WDS-app-wash-RGB: 49, 50, 68;
    --WDS-app-wash-rgb: 49, 50, 68;
    --WDS-white: #11111b;
    --WDS-white-RGB: 17, 17, 27;
    --WDS-white-rgb: 17, 17, 27;
    --white: #11111b;
    --white-rgb: 17, 17, 27;
    --attachment-type-stickers-color: #a6e3a1;
    --attachment-type-stickers-color-rgb: 166, 227, 161;
    --attachment-type-polls-color: #f9e2af;
    --attachment-type-polls-color-rgb: 249, 226, 175;
    --attachment-type-contacts-color: #89dceb;
    --attachment-type-contacts-color-rgb: 137, 220, 235;
    --attachment-type-camera-color: #f5c2e7;
    --attachment-type-camera-color-rgb: 245, 194, 231;
    --attachment-type-photos-color: #89b4fa;
    --attachment-type-photos-color-rgb: 137, 180, 250;
    --attachment-type-documents-color: #cba6f7;
    --attachment-type-documents-color-rgb: 203, 166, 247;
    --attachment-type-audio-color: #fab387;
    --attachment-type-audio-color-rgb: 250, 179, 135;
    /* \/ Note: Seems to be overwritten by a generated
    CSS variable, so has no effect :( */
    --attachment-type-event-color: #f5c2e7;
    --attachment-type-event-color-rgb: 245, 194, 231;
    --toast-background: #45475a;
    --toast-background-rgb: 69, 71, 90;
    --toast-text: #cdd6f4;
    --toast-text-rgb: 205, 214, 244;
    --picker-background: #45475a;
    --picker-background-rgb: 69, 71, 90;
    --butterbar-blue-nux-background: #89dceb;
    --butterbar-blue-nux-background-rgb: 137, 220, 235;
    --butterbar-blue-nux-icon-background: #20a3bb;
    --butterbar-blue-nux-icon-background-rgb: 31.73913043, 163.45652174, 187.26086957;
    --blue-light: #89b4fa;
    --blue-light-rgb: 137, 180, 250;
    --gray-500: #9399b2;
    --gray-500-rgb: 147, 153, 178;
    --focus-animation: #5a5e81;
    --focus-animation-rgb: 90, 94, 129.2;
    --focus-animation-deeper: #4b4e6c;
    --focus-animation-deeper-rgb: 75, 78, 108.4;
    --startup-icon: #45475a;
    --startup-icon-rgb: 69, 71, 90;
    --startup-background: #11111b;
    --startup-background-rgb: 17, 17, 27;
    --progress-background: #313244;
    --progress-background-rgb: 49, 50, 68;
    /* "About AI messages" icon */
    /* TODO: Meta AI/other bot colours */
    /* Toasts */
    /* Date picker */
    --date-picker-text-color: #cdd6f4;
    --date-picker-text-color-rgb: 205, 214, 244;
  }
  :root:has(> .dark) ::selection,
  .dark.color-refresh ::selection,
  .color-refresh.dark ::selection,
  .dark .app-wrapper-web.app-wrapper-web ::selection,
  .dark .app-wrapper-web.app-wrapper-web:root ::selection {
    background-color: rgba(180, 190, 254, 0.3);
  }
  :root:has(> .dark) input::placeholder,
  .dark.color-refresh input::placeholder,
  .color-refresh.dark input::placeholder,
  .dark .app-wrapper-web.app-wrapper-web input::placeholder,
  .dark .app-wrapper-web.app-wrapper-web:root input::placeholder,
  :root:has(> .dark) textarea::placeholder,
  .dark.color-refresh textarea::placeholder,
  .color-refresh.dark textarea::placeholder,
  .dark .app-wrapper-web.app-wrapper-web textarea::placeholder,
  .dark .app-wrapper-web.app-wrapper-web:root textarea::placeholder {
    color: #a6adc8 !important;
  }
  :root:has(> .dark) .st0,
  .dark.color-refresh .st0,
  .color-refresh.dark .st0,
  .dark .app-wrapper-web.app-wrapper-web .st0,
  .dark .app-wrapper-web.app-wrapper-web:root .st0 {
    fill: #b4befe !important;
    stroke: #313244;
  }
  :root:has(> .dark) input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .dark.color-refresh input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .color-refresh.dark input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-hour-field:focus,
  :root:has(> .dark) input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .dark.color-refresh input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .color-refresh.dark input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-minute-field:focus,
  :root:has(> .dark) input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .dark.color-refresh input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .color-refresh.dark input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-second-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-second-field:focus,
  :root:has(> .dark) input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .dark.color-refresh input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .color-refresh.dark input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="time"]::-webkit-datetime-edit-ampm-field:focus,
  :root:has(> .dark) input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .dark.color-refresh input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .color-refresh.dark input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-year-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-year-field:focus,
  :root:has(> .dark) input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .dark.color-refresh input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .color-refresh.dark input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-month-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-month-field:focus,
  :root:has(> .dark) input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .dark.color-refresh input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .color-refresh.dark input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .dark .app-wrapper-web.app-wrapper-web input[type="date"]::-webkit-datetime-edit-day-field:focus,
  .dark .app-wrapper-web.app-wrapper-web:root input[type="date"]::-webkit-datetime-edit-day-field:focus {
    background-color: #b4befe;
    color: #11111b;
  }
  :root:has(> .dark) [data-icon="wa-wordmark-refreshed"] path,
  .dark.color-refresh [data-icon="wa-wordmark-refreshed"] path,
  .color-refresh.dark [data-icon="wa-wordmark-refreshed"] path,
  .dark .app-wrapper-web.app-wrapper-web [data-icon="wa-wordmark-refreshed"] path,
  .dark .app-wrapper-web.app-wrapper-web:root [data-icon="wa-wordmark-refreshed"] path {
    fill: currentcolor;
  }
  :root:has(> .dark) #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .dark.color-refresh #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .color-refresh.dark #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .dark .app-wrapper-web.app-wrapper-web #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])),
  .dark .app-wrapper-web.app-wrapper-web:root #wa-popovers-bucket + span > div button:nth-of-type(1):not(:has(> [data-icon="x-alt"])) {
    color: var(--WDS-accent-emphasized);
  }
  :root:has(> .dark) .react-calendar__tile:disabled,
  .dark.color-refresh .react-calendar__tile:disabled,
  .color-refresh.dark .react-calendar__tile:disabled,
  .dark .app-wrapper-web.app-wrapper-web .react-calendar__tile:disabled,
  .dark .app-wrapper-web.app-wrapper-web:root .react-calendar__tile:disabled {
    color: #a6adc8;
  }
  :root:has(> .dark) .react-calendar__month-view__days__day--neighboringMonth,
  .dark.color-refresh .react-calendar__month-view__days__day--neighboringMonth,
  .color-refresh.dark .react-calendar__month-view__days__day--neighboringMonth,
  .dark .app-wrapper-web.app-wrapper-web .react-calendar__month-view__days__day--neighboringMonth,
  .dark .app-wrapper-web.app-wrapper-web:root .react-calendar__month-view__days__day--neighboringMonth {
    color: #9399b2;
  }
  [style^="--splashscreen-startup-background: #F7F5F3;"] {
    --splashscreen-startup-background: #11111b !important;
    --splashscreen-startup-background-rgb: 17, 17, 27 !important;
    --splashscreen-startup-icon: #313244 !important;
    --splashscreen-startup-icon-rgb: 49, 50, 68 !important;
    --splashscreen-primary-title: #cdd6f4 !important;
    --splashscreen-primary-title-rgb: 205, 214, 244 !important;
    --splashscreen-progress-primary: #b4befe !important;
    --splashscreen-progress-primary-rgb: 180, 190, 254 !important;
    --splashscreen-progress-background: #45475a !important;
    --splashscreen-progress-background-rgb: 69, 71, 90 !important;
    --splashscreen-secondary-lighter: #9399b2 !important;
    --splashscreen-secondary-lighter-rgb: 147, 153, 178 !important;
    --startup-icon: #45475a !important;
    --startup-icon-rgb: 69, 71, 90 !important;
    --startup-background: #11111b !important;
    --startup-background-rgb: 17, 17, 27 !important;
    --progress-background: #6c7086 !important;
    --progress-background-rgb: 108, 112, 134 !important;
  }
  [style^="--splashscreen-startup-background: #0A1014;"] {
    --splashscreen-startup-background: #11111b !important;
    --splashscreen-startup-background-rgb: 17, 17, 27 !important;
    --splashscreen-startup-icon: #313244 !important;
    --splashscreen-startup-icon-rgb: 49, 50, 68 !important;
    --splashscreen-primary-title: #cdd6f4 !important;
    --splashscreen-primary-title-rgb: 205, 214, 244 !important;
    --splashscreen-progress-primary: #b4befe !important;
    --splashscreen-progress-primary-rgb: 180, 190, 254 !important;
    --splashscreen-progress-background: #45475a !important;
    --splashscreen-progress-background-rgb: 69, 71, 90 !important;
    --splashscreen-secondary-lighter: #9399b2 !important;
    --splashscreen-secondary-lighter-rgb: 147, 153, 178 !important;
    --startup-icon: #45475a !important;
    --startup-icon-rgb: 69, 71, 90 !important;
    --startup-background: #11111b !important;
    --startup-background-rgb: 17, 17, 27 !important;
    --progress-background: #6c7086 !important;
    --progress-background-rgb: 108, 112, 134 !important;
  }
}

/* --- Font (catppuccin-apps.sh): one font for all text, emoji stay emoji ------ */
body, body *:not(code):not(pre):not(code *):not(pre *) {
  font-family: "@UI_FONT@", "Noto Color Emoji", sans-serif !important;
}
CATPPUCCIN_WHATSAPP_CSS_END
    setfont "$ZAPZAP_CSS"
    backup "$ZAPZAP_CONF"
    if grep -q '^global\\css\\enabled=' "$ZAPZAP_CONF"; then
        sed -i 's/^global\\css\\enabled=.*/global\\css\\enabled=true/' "$ZAPZAP_CONF"
    else
        sed -i 's/^\[custom\]$/[custom]\nglobal\\css\\enabled=true/' "$ZAPZAP_CONF"
    fi
    grep -q '^global\\css\\enabled=true' "$ZAPZAP_CONF" \
        && ok "CSS angelegt und \"Custom CSS\" eingeschaltet" \
        || fail "Konnte Custom CSS nicht einschalten: ZapZap -> Settings -> Customizations"
else skip "ZapZap nicht gefunden"; fi
fi

# =============================================================================
if want zen; then
echo "== Zen Browser"
if [ -d "$ZEN_PROFILE" ]; then
    mkdir -p "$ZEN_CHROME"
    # back up an existing userChrome/userContent unless it is already this theme
    for f in "$ZEN_CHROME/userChrome.css" "$ZEN_CHROME/userContent.css"; do
        [ -e "$f" ] && ! head -1 "$f" | grep -q "Catppuccin Mocha Lavender" && backup "$f"
    done
    cat > "$ZEN_CHROME/userChrome.css" <<'CATPPUCCIN_ZEN_CHROME_END'
/* Catppuccin Mocha Lavender userChrome.css*/

@media (prefers-color-scheme: dark) {
  :root {
    --zen-colors-primary: #313244 !important;
    --zen-primary-color: #b4befe !important;
    --zen-colors-secondary: #313244 !important;
    --zen-colors-tertiary: #181825 !important;
    --zen-colors-border: #b4befe !important;
    --toolbarbutton-icon-fill: #b4befe !important;
    --lwt-text-color: #cdd6f4 !important;
    --toolbar-field-color: #cdd6f4 !important;
    --tab-selected-textcolor: rgb(192, 202, 249) !important;
    --toolbar-field-focus-color: #cdd6f4 !important;
    --toolbar-color: #cdd6f4 !important;
    --newtab-text-primary-color: #cdd6f4 !important;
    --arrowpanel-color: #cdd6f4 !important;
    --arrowpanel-background: #1e1e2e !important;
    --sidebar-text-color: #cdd6f4 !important;
    --lwt-sidebar-text-color: #cdd6f4 !important;
    --lwt-sidebar-background-color: #11111b !important;
    --toolbar-bgcolor: #313244 !important;
    --newtab-background-color: #1e1e2e !important;
    --zen-themed-toolbar-bg: #181825 !important;
    --zen-main-browser-background: #181825 !important;
    --toolbox-bgcolor-inactive: #181825 !important;
  }

  #permissions-granted-icon {
    color: #181825 !important;
  }

  .sidebar-placesTree {
    background-color: #1e1e2e !important;
  }

  #zen-workspaces-button {
    background-color: #1e1e2e !important;
  }

  #TabsToolbar {
    background-color: #181825 !important;
  }

  .urlbar-background {
    background-color: #1e1e2e !important;
  }

  .content-shortcuts {
    background-color: #1e1e2e !important;
    border-color: #b4befe !important;
  }

  .urlbarView-url {
    color: #b4befe !important;
  }

  #zenEditBookmarkPanelFaviconContainer {
    background: #11111b !important;
  }

  #zen-media-controls-toolbar {
    & #zen-media-progress-bar {
      &::-moz-range-track {
        background: #313244 !important;
      }
    }
  }

  toolbar .toolbarbutton-1 {
    &:not([disabled]) {
      &:is([open], [checked])
        > :is(
          .toolbarbutton-icon,
          .toolbarbutton-text,
          .toolbarbutton-badge-stack
        ) {
        fill: #11111b;
      }
    }
  }

  .identity-color-blue {
    --identity-tab-color: #89b4fa !important;
    --identity-icon-color: #89b4fa !important;
  }

  .identity-color-turquoise {
    --identity-tab-color: #94e2d5 !important;
    --identity-icon-color: #94e2d5 !important;
  }

  .identity-color-green {
    --identity-tab-color: #a6e3a1 !important;
    --identity-icon-color: #a6e3a1 !important;
  }

  .identity-color-yellow {
    --identity-tab-color: #f9e2af !important;
    --identity-icon-color: #f9e2af !important;
  }

  .identity-color-orange {
    --identity-tab-color: #fab387 !important;
    --identity-icon-color: #fab387 !important;
  }

  .identity-color-red {
    --identity-tab-color: #f38ba8 !important;
    --identity-icon-color: #f38ba8 !important;
  }

  .identity-color-pink {
    --identity-tab-color: #f5c2e7 !important;
    --identity-icon-color: #f5c2e7 !important;
  }

  .identity-color-purple {
    --identity-tab-color: #cba6f7 !important;
    --identity-icon-color: #cba6f7 !important;
  }

  hbox#titlebar {
    background-color: #181825 !important;
  }

  #zen-appcontent-navbar-container {
    background-color: #181825 !important;
  }
}
CATPPUCCIN_ZEN_CHROME_END
    cat > "$ZEN_CHROME/userContent.css" <<'CATPPUCCIN_ZEN_CONTENT_END'
/* Catppuccin Mocha Lavender userContent.css*/

@media (prefers-color-scheme: dark) {

  /* Common variables affecting all pages */
  @-moz-document url-prefix("about:") {
    :root {
      --in-content-page-color: #cdd6f4 !important;
      --color-accent-primary: #b4befe !important;
      --color-accent-primary-hover: rgb(206, 212, 254) !important;
      --color-accent-primary-active: rgb(189, 180, 254) !important;
      background-color: #1e1e2e !important;
      --in-content-page-background: #1e1e2e !important;
    }

  }

  /* Variables and styles specific to about:newtab and about:home */
  @-moz-document url("about:newtab"), url("about:home") {

    :root {
      --newtab-background-color: #1e1e2e !important;
      --newtab-background-color-secondary: #313244 !important;
      --newtab-element-hover-color: #313244 !important;
      --newtab-text-primary-color: #cdd6f4 !important;
      --newtab-wordmark-color: #cdd6f4 !important;
      --newtab-primary-action-background: #b4befe !important;
    }

    .icon {
      color: #b4befe !important;
    }

    .search-wrapper .logo-and-wordmark .logo {
      background: url("zen-logo-mocha.svg"), url("https://raw.githubusercontent.com/IAmJafeth/zen-browser/main/themes/Mocha/Lavender/zen-logo-mocha.svg") no-repeat center !important;
      display: inline-block !important;
      height: 82px !important;
      width: 82px !important;
      background-size: 82px !important;
    }

    @media (max-width: 609px) {
      .search-wrapper .logo-and-wordmark .logo {
        background-size: 64px !important;
        height: 64px !important;
        width: 64px !important;
      }
    }

    .card-outer:is(:hover, :focus, .active):not(.placeholder) .card-title {
      color: #b4befe !important;
    }

    .top-site-outer .search-topsite {
      background-color: #89b4fa !important;
    }

    .compact-cards .card-outer .card-context .card-context-icon.icon-download {
      fill: #a6e3a1 !important;
    }
  }

  /* Variables and styles specific to about:preferences */
  @-moz-document url-prefix("about:preferences") {
    :root {
      --zen-colors-tertiary: #181825 !important;
      --in-content-text-color: #cdd6f4 !important;
      --link-color: #b4befe !important;
      --link-color-hover: rgb(206, 212, 254) !important;
      --zen-colors-primary: #313244 !important;
      --in-content-box-background: #313244 !important;
      --zen-primary-color: #b4befe !important;
    }

    groupbox , moz-card{
      background: #1e1e2e !important;
    }

    button,
    groupbox menulist {
      background: #313244 !important;
      color: #cdd6f4 !important;
    }

    .main-content {
      background-color: #11111b !important;
    }

    .identity-color-blue {
      --identity-tab-color: #8aadf4 !important;
      --identity-icon-color: #8aadf4 !important;
    }

    .identity-color-turquoise {
      --identity-tab-color: #8bd5ca !important;
      --identity-icon-color: #8bd5ca !important;
    }

    .identity-color-green {
      --identity-tab-color: #a6da95 !important;
      --identity-icon-color: #a6da95 !important;
    }

    .identity-color-yellow {
      --identity-tab-color: #eed49f !important;
      --identity-icon-color: #eed49f !important;
    }

    .identity-color-orange {
      --identity-tab-color: #f5a97f !important;
      --identity-icon-color: #f5a97f !important;
    }

    .identity-color-red {
      --identity-tab-color: #ed8796 !important;
      --identity-icon-color: #ed8796 !important;
    }

    .identity-color-pink {
      --identity-tab-color: #f5bde6 !important;
      --identity-icon-color: #f5bde6 !important;
    }

    .identity-color-purple {
      --identity-tab-color: #c6a0f6 !important;
      --identity-icon-color: #c6a0f6 !important;
    }
  }

  /* Variables and styles specific to about:addons */
  @-moz-document url-prefix("about:addons") {
    :root {
      --zen-dark-color-mix-base: #181825 !important;
      --background-color-box: #1e1e2e !important;
    }
  }

  /* Variables and styles specific to about:protections */
  @-moz-document url-prefix("about:protections") {
    :root {
      --zen-primary-color: #1e1e2e !important;
      --social-color: #cba6f7 !important;
      --coockie-color: #89dceb !important;
      --fingerprinter-color: #f9e2af !important;
      --cryptominer-color: #b4befe !important;
      --tracker-color: #a6e3a1 !important;
      --in-content-primary-button-background-hover: rgb(81, 83, 105) !important;
      --in-content-primary-button-text-color-hover: #cdd6f4 !important;
      --in-content-primary-button-background: #45475a !important;
      --in-content-primary-button-text-color: #cdd6f4 !important;
    }


    .card {
      background-color: #313244 !important;
    }
  }
}

/* ---------------------------------------------------------------------------
   Extra (not part of the official theme): websites that the extension
   "Zen Internet" makes transparent get Catppuccin Mocha Base behind them,
   the same colour as kitty (#1e1e2e). Only applies while Zen Internet's
   styles are active on that page (Global Styling on, site not skipped).
   A userContent.css !important rule beats the extension's !important rules.
   --------------------------------------------------------------------------- */
html:has(> head > style#zeninternet-styles:not(:empty)) {
  background-color: #1e1e2e !important;
}
CATPPUCCIN_ZEN_CONTENT_END
    cat > "$ZEN_CHROME/zen-logo-mocha.svg" <<'CATPPUCCIN_ZEN_LOGO_END'
<svg width="1024" height="1024" viewBox="0 0 1024 1024" fill="none" xmlns="http://www.w3.org/2000/svg">
  <g clip-path="url(#clip0_15_9)">
    <rect width="1024" height="1024" rx="225" fill="#11111b"/>
    <circle cx="512" cy="512" r="340" stroke="#cdd6f4" stroke-width="70"/>
    <circle cx="512" cy="512" r="224.915" stroke="#cdd6f4" stroke-width="51"/>
    <circle cx="512" cy="512" r="129.018" stroke="#cdd6f4" stroke-width="31"/>
  </g>
  <defs>
    <clipPath id="clip0_15_9">
      <rect width="1024" height="1024" fill="white"/>
    </clipPath>
  </defs>
</svg>
CATPPUCCIN_ZEN_LOGO_END
    # Firefox/Zen only read userChrome.css with this pref switched on
    if [ -e "$ZEN_USERJS" ]; then
        if ! grep -qF "$ZEN_PREF" "$ZEN_USERJS"; then
            backup "$ZEN_USERJS"
            printf '\n%s\n' "$ZEN_PREF" >> "$ZEN_USERJS"
        fi
    else
        printf '// Catppuccin: let Zen load chrome/userChrome.css and userContent.css\n%s\n' "$ZEN_PREF" > "$ZEN_USERJS"
    fi
    ok "userChrome.css, userContent.css, Logo und user.js angelegt"
else skip "Zen-Profil nicht gefunden ($ZEN_PROFILE)"; fi
fi

echo
echo "Fertig. Neu starten:$(for a in $SEL; do printf ' %s' "$a"; done)"
echo "Rückgängig: bash catppuccin-apps.sh undo$( [ "$SEL" != "$ALL" ] && printf ' %s' "$SEL")"
