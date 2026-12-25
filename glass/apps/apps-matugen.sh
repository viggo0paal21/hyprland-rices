#!/usr/bin/env bash
# =============================================================================
#  apps-matugen.sh - Discord, Steam, TIDAL and Zen in the matugen colors
#
#    bash apps-matugen.sh              all four apps
#    bash apps-matugen.sh steam zen    only these (discord steam tidal zen)
#    bash apps-matugen.sh undo         takes the colors out again
#
#  How it works: this script takes the theme each app already has (made by
#  apps-transparent.sh), adds a color block with {{colors...}} and saves that as
#  a template NEXT TO the app's config. matugen fills the template with every new
#  wallpaper and writes the real theme file.
#
#  It writes ONLY these files:
#    Discord  ~/.config/Vencord/matugen.css
#    Steam    ~/.config/millennium/matugen.css
#    TIDAL    ~/.config/tidal-hifi/matugen.css
#    Zen      <your profile>/chrome/matugen.css
#             <your profile>/user.js   (own marked block: lets Zen load userChrome.css)
#  "undo" also takes the color block out of the four theme files.
#  It only READS matugen's config.toml (to tell you if a block is missing) and
#  Steam's own CSS. It never writes to matugen, Hyprland, Waybar, rofi, GTK, kitty ...
#
#  Order: 1. this script, 2. the blocks in config.toml, 3. a new wallpaper.
#  For undo the other way round: first delete the blocks, then "undo".
#
#  Run it again after: apps-transparent.sh, or a Steam update (new class names).
# =============================================================================
set -u

ALL="discord steam tidal zen"
BEGIN="/* >>> apps-matugen >>> */"
END="/* <<< apps-matugen <<< */"
JS_BEGIN="// >>> apps-matugen >>>"
JS_END="// <<< apps-matugen <<<"

VENCORD="$HOME/.config/Vencord"
MILL="$HOME/.config/millennium"
TIDAL="$HOME/.config/tidal-hifi"
STEAM_CSS="$HOME/.local/share/Steam/steamui/css"
MATUGEN_TOML="$HOME/.config/matugen/config.toml"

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

# the Zen profile that is really used
zen_profile() { python3 - "$HOME/.config/zen" "$HOME/.zen" <<'PY'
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
    for p in paths:
        full = p if os.path.isabs(p) else os.path.join(d, p)
        if os.path.isdir(full): print(full); sys.exit(0)
PY
}

# strip <file> <begin> <end>   prints the file without the own marked block
strip() { python3 - "$1" "$2" "$3" <<'PY'
import os, sys
path, begin, end = sys.argv[1:]
if not os.path.exists(path): sys.exit(0)
out, inside = [], False
for line in open(path, encoding="utf-8"):
    if begin in line: inside = True
    elif end in line: inside = False
    elif not inside: out.append(line)
sys.stdout.write("".join(out).rstrip("\n") + "\n" if "".join(out).strip() else "")
PY
}

# save <file>   (text from stdin)  writes the file in one go
save() { local t="$1.new-$$"; cat > "$t" && mv -f "$t" "$1"; }

# template <theme file> <template>   (color block from stdin)
template() {
    local block base
    block="$(cat)"; base="$(strip "$1" "$BEGIN" "$END")"
    case "$base" in *'{{'*|*'<*'*) bad "in $1 steht schon {{ oder <*, nichts geändert"; return 1 ;; esac
    { [ -n "$base" ] && printf '%s\n\n' "$base"; printf '%s\n%s\n%s\n' "$BEGIN" "$block" "$END"; } | save "$2"
}

# check <output path>   is there a block in config.toml that writes this file? (only reads)
check() { python3 - "$MATUGEN_TOML" "$1" "$2" <<'PY'
import os, sys
try: import tomllib
except ImportError: sys.exit(0)
toml, tpl, out = sys.argv[1:]
full = lambda p: os.path.normpath(os.path.expanduser(p))
try: t = tomllib.load(open(toml, "rb")).get("templates", {})
except Exception as e: print("  \033[33m!\033[0m config.toml ist nicht lesbar:", e); sys.exit(0)
for name, b in t.items():
    if full(str(b.get("output_path", ""))) == full(out):
        if full(str(b.get("input_path", ""))) == full(tpl): print(f"  \033[32m✓\033[0m Block [templates.{name}] passt")
        else: print(f"  \033[33m!\033[0m Block [templates.{name}]: input_path stimmt nicht")
        break
else: print("  \033[33m!\033[0m Block in config.toml fehlt noch (oder nicht gespeichert)")
PY
}

ZEN=""; want zen && ZEN="$(zen_profile)"

# =============================================================================
if [ "$UNDO" = 1 ]; then
    # matugen stops halfway when a block points to a template that is gone, and then Waybar,
    # kitty ... would miss their new colors too. So the blocks have to go first.
    left=""
    has() { python3 - "$MATUGEN_TOML" "$1" <<'PY'
import os, sys
try: import tomllib; t = tomllib.load(open(sys.argv[1], "rb")).get("templates", {})
except Exception: sys.exit(1)
sys.exit(0 if any(os.path.normpath(os.path.expanduser(str(b.get("input_path", "")))) == os.path.normpath(sys.argv[2]) for b in t.values()) else 1)
PY
    }
    want discord && has "$VENCORD/matugen.css" && left="$left Discord"
    want steam && has "$MILL/matugen.css" && left="$left Steam"
    want tidal && has "$TIDAL/matugen.css" && left="$left TIDAL"
    [ -n "$ZEN" ] && has "$ZEN/chrome/matugen.css" && left="$left Zen"
    if [ -n "$left" ]; then
        echo "Lösche zuerst diese Blöcke aus deiner config.toml:$left"
        echo "Sonst bricht matugen beim nächsten Wallpaper ab. Dann undo noch mal starten. Nichts geändert."
        exit 1
    fi
    unhook() {   # unhook <theme file> <template>
        if [ -f "$1" ]; then
            if [ -n "$(strip "$1" "$BEGIN" "$END")" ]; then strip "$1" "$BEGIN" "$END" | save "$1"; else rm -f "$1"; fi
        fi
        rm -f "$2"
    }
    want discord && { unhook "$VENCORD/themes/transparent.theme.css" "$VENCORD/matugen.css"; ok "Discord ohne matugen"; }
    want steam   && { unhook "$MILL/quick.css" "$MILL/matugen.css"; ok "Steam ohne matugen"; }
    want tidal   && { unhook "$TIDAL/themes/transparent.css" "$TIDAL/matugen.css"; ok "TIDAL ohne matugen"; }
    if [ -n "$ZEN" ]; then
        unhook "$ZEN/chrome/userChrome.css" "$ZEN/chrome/matugen.css"
        [ -f "$ZEN/user.js" ] && strip "$ZEN/user.js" "$JS_BEGIN" "$JS_END" | save "$ZEN/user.js"
        ok "Zen ohne matugen"
    fi
    echo "Fertig. Starte die Apps neu."
    exit 0
fi

# =============================================================================
if want discord; then
    echo "Discord"
    if [ ! -f "$VENCORD/themes/transparent.theme.css" ]; then
        miss "transparent.theme.css fehlt (erst apps-transparent.sh laufen lassen), übersprungen"
    else
        template "$VENCORD/themes/transparent.theme.css" "$VENCORD/matugen.css" <<'CSS_END' && ok "Vorlage geschrieben"
:root {
    --wp-text: {{colors.on_surface.default.hex}};
    --wp-accent: {{colors.primary.default.hex}};

    /* text, then the two greys (as bright as before, with the hint) */
    --text-1: var(--wp-text);
    --text-2: var(--wp-text);
    --text-3: var(--wp-text);
    --text-4: {{colors.outline.default.hex | set_lightness: 55.0}};
    --text-5: {{colors.outline.default.hex | set_lightness: 35.0}};

    /* buttons, switches, links; the text on them stays black (--text-0) */
    --accent-1: var(--wp-accent);
    --accent-2: var(--wp-accent);
    --accent-3: var(--wp-accent);
    --accent-4: color-mix(in srgb, var(--wp-accent) 85%, black);
    --accent-5: color-mix(in srgb, var(--wp-accent) 75%, black);
    --blue-1: var(--wp-accent);
    --blue-2: color-mix(in srgb, var(--wp-accent) 90%, black);
    --blue-3: color-mix(in srgb, var(--wp-accent) 80%, black);
    --blue-4: color-mix(in srgb, var(--wp-accent) 70%, black);
    --blue-5: color-mix(in srgb, var(--wp-accent) 60%, black);
}
CSS_END
        check "$VENCORD/matugen.css" "$VENCORD/themes/transparent.theme.css"
    fi
fi

# =============================================================================
# Steam has no color variables, every color is fixed in its CSS. So this reads Steam's
# CSS and writes the same color rules again, with the matugen colors in them:
#   white text -> text, grey text -> the same grey with the hint, blue -> accent.
# Green, red, orange ... and all backgrounds that are not blue stay as they are.
steam_rules() { python3 - "$STEAM_CSS" <<'PY'
import colorsys, glob, math, os, re, sys
folder = sys.argv[1]
files = sorted(glob.glob(os.path.join(folder, "chunk~*.css"))) or sorted(glob.glob(os.path.join(folder, "*.css")))
if not files: sys.exit(1)

def blocks(css):
    """yields (selector, body) of the outer level, knows strings and backslashes"""
    i = start = depth = 0; pre = ""; q = None; n = len(css)
    while i < n:
        c = css[i]
        if c == "\\": i += 2; continue
        if q:
            if c == q: q = None
        elif c in "\"'": q = c
        elif c == "{":
            if depth == 0: pre = css[start:i].strip(); start = i + 1
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0: yield pre, css[start:i]; start = i + 1
            depth = max(depth, 0)
        elif c == ";" and depth == 0: start = i + 1
        i += 1

def split_top(s, sep):
    out, depth, q, a, i = [], 0, None, 0, 0
    while i < len(s):
        c = s[i]
        if c == "\\": i += 2; continue
        if q:
            if c == q: q = None
        elif c in "\"'": q = c
        elif c in "([": depth += 1
        elif c in ")]": depth -= 1
        elif c == sep and depth == 0: out.append(s[a:i]); a = i + 1
        i += 1
    out.append(s[a:])
    return [x.strip() for x in out if x.strip()]

COLOR = re.compile(r"#[0-9a-fA-F]{3,8}\b|(?:rgb|hsl)a?\([^()]*\)|(?<![\w-])white(?![\w-])")
def parse(tok):
    if tok == "white": return 255, 255, 255, 1.0
    if tok[0] == "#":
        h = tok[1:]
        if len(h) in (3, 4): h = "".join(c * 2 for c in h)
        if len(h) not in (6, 8): return None
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (int(h[6:8], 16) / 255 if len(h) == 8 else 1.0,)
    v = re.findall(r"-?[\d.]+(?:%|deg)?", tok)
    if len(v) < 3: return None
    num = lambda x, full: float(x[:-1]) / 100 * full if x.endswith("%") else float(x.replace("deg", ""))
    a = num(v[3], 1) if len(v) > 3 else 1.0
    if tok[0] in "hH":
        r, g, b = colorsys.hls_to_rgb(num(v[0], 360) / 360 % 1, num(v[2], 1), num(v[1], 1))
        return round(r * 255), round(g * 255), round(b * 255), a
    return tuple(max(0, min(255, round(num(x, 255)))) for x in v[:3]) + (a,)

def oklch(r, g, b):
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = f(r / 255), f(g / 255), f(b / 255)
    l, m, s = (x ** (1 / 3) for x in (0.4122214708*r + 0.5363325363*g + 0.0514459929*b,
              0.2119034982*r + 0.6806995451*g + 0.1073969566*b, 0.0883024619*r + 0.2817188376*g + 0.6299787005*b))
    A = 1.9779984951*l - 2.4285922050*m + 0.4505937099*s; B = 0.0259040371*l + 0.7827717662*m - 0.8086757660*s
    return 0.2104542553*l + 0.7936177850*m - 0.0040720468*s, math.hypot(A, B), math.degrees(math.atan2(B, A)) % 360

greys = set()
def var(name, a): return f"var(--wp-{name})" if a >= 0.995 else f"color-mix(in srgb,var(--wp-{name}) {round(a * 100)}%,transparent)"
def is_blue(c): L, C, H = oklch(*c[:3]); return C >= 0.13 and 215 <= H <= 285
def text(m):
    c = parse(m.group(0))
    if not c or c[3] == 0: return m.group(0)
    if is_blue(c): return var("accent", c[3])
    if oklch(*c[:3])[1] >= 0.055: return m.group(0)
    light = round((max(c[:3]) + min(c[:3])) / 5.1)
    if light >= 85: return var("text", c[3])
    if light >= 30: greys.add(light); return var(f"g{light}", c[3])
    return m.group(0)
def line(m):
    c = parse(m.group(0))
    return var("accent", c[3]) if c and c[3] and is_blue(c) else m.group(0)
def fill(m):          # blue areas with text on them: darker accent, so the light text stays readable
    c = parse(m.group(0))
    if not c or not c[3] or not is_blue(c): return m.group(0)
    return var("accent-dark" if oklch(*c[:3])[0] >= 0.5 else "accent-darker", c[3])

TEXT = {"color", "fill", "stroke", "caret-color", "-webkit-text-fill-color"}
AREA = {"background", "background-color", "background-image"}
LINE = re.compile(r"^(border|outline|column-rule|text-decoration)|^(box-shadow|accent-color)$")
PSEUDO = re.compile(r"(::?(?:before|after|first-line|first-letter|placeholder|selection|marker|backdrop)|::[\w-]+(?:\([^)]*\))?)((?::[\w-]+(?:\([^)]*\))?)*)$")
def bump(sel):        # one step stronger than Steam's own rule, still the same element
    m = PSEUDO.search(sel)
    return sel[:m.start()] + ":not(_)" + sel[m.start():] if m else sel + ":not(_)"

raw = [re.sub(r"/\*.*?\*/", "", open(f, encoding="utf-8", errors="ignore").read(), flags=re.S) for f in files]
# the on-screen keyboard brings its own color themes with thousands of rules: leave it alone
keyboard = {m for css in raw for m in re.findall(r"[{},](\.[\w-]+)\.[\w-]+ [^{},]*\.KeyTheme_", css)}
def skip(sel):
    return ".BasicUI" in sel or "KeyTheme_" in sel or any(sel.startswith(k) for k in keyboard)

def outer(body):      # the declarations of a rule without the blocks nested in it
    nested, rest, at = list(blocks(body)), [], 0
    for pre, inner in nested:
        i = body.index(pre + "{", at) if pre + "{" in body[at:] else body.index("{", at) - len(pre)
        rest.append(body[at:i]); at = body.index(inner, i + len(pre)) + len(inner) + 1
    return "".join(rest) + body[at:], nested

def convert(css, parents=None):
    out = []
    for pre, body in ([("", css)] if parents else blocks(css)):
        if pre.startswith("@"):
            if pre.split()[0].lower() in ("@media", "@supports", "@container"):
                inner = convert(body)
                if inner: out.append((pre + "{" + "".join(s if d is None else s + "{" + d + "}" for s, d in inner) + "}", None))
            continue
        sels = parents or [s for s in split_top(pre, ",") if not skip(s)]
        if not sels or any(re.search(r":-(ms|moz)-", s) for s in sels): continue      # not for Steam's engine
        text_only, nested = outer(body)
        rule(sels, text_only, out)
        for np, nb in nested:                                    # rules inside a rule
            if np.startswith("@"):
                if np.split()[0].lower() in ("@media", "@supports", "@container"):
                    inner = convert(nb, sels)
                    if inner: out.append((np + "{" + "".join(s if d is None else s + "{" + d + "}" for s, d in inner) + "}", None))
            else:
                own = split_top(np, ",")
                full = [n.replace("&", s) if "&" in n else s + " " + n for s in sels for n in own]
                out += convert(nb, full)
    return out

def rule(sels, body, out):
    thin = all(re.search(r":(before|after)$|Slider|ProgressBar|InnerCircle", s) for s in sels)
    decls = [tuple(x.strip() for x in d.split(":", 1)) for d in split_top(body, ";") if ":" in d]
    own = [parse(t) for p, v in decls if p.lower() == "color" for t in COLOR.findall(v)]
    thin = thin or any(c and oklch(*c[:3])[0] < 0.4 for c in own)      # dark text: light accent behind it
    new = []
    for p, v in decls:
        p = p.lower()
        if p in TEXT: new.append(p + ":" + COLOR.sub(text, v))
        elif "url(" in v: continue
        elif p in AREA or LINE.search(p):
            w = COLOR.sub(line if p not in AREA or thin else fill, v)
            if w != v: new.append(p + ":" + w)
    if new: out.append((",".join(bump(s) for s in sels), ";".join(new)))

res = [r for css in raw for r in convert(css)]
print(":root {")
print("    --wp-text: {{colors.on_surface.default.hex}};")
print("    --wp-accent: {{colors.primary.default.hex}};")
print("    --wp-accent-dark: {{colors.inverse_primary.default.hex}};")
print("    --wp-accent-darker: color-mix(in srgb, var(--wp-accent-dark) 75%, black);")
for g in sorted(greys): print("    --wp-g%d: {{colors.outline.default.hex | set_lightness: %d.0}};" % (g, g))
print("}")
for s, d in res: print(s if d is None else s + "{" + d + "}")
PY
}
if want steam; then
    echo "Steam"
    if [ ! -f "$MILL/quick.css" ]; then
        miss "quick.css fehlt (erst apps-transparent.sh laufen lassen), übersprungen"
    elif ! rules="$(steam_rules)" || [ -z "$rules" ]; then
        bad "Steams CSS nicht gefunden ($STEAM_CSS), nichts geändert"
    else
        printf '%s\n' "$rules" | template "$MILL/quick.css" "$MILL/matugen.css" && ok "Vorlage geschrieben ($(printf '%s\n' "$rules" | wc -l) Zeilen aus Steams eigenem CSS)"
        check "$MILL/matugen.css" "$MILL/quick.css"
    fi
fi

# =============================================================================
if want tidal; then
    echo "TIDAL"
    if [ ! -f "$TIDAL/themes/transparent.css" ]; then
        miss "transparent.css fehlt (erst apps-transparent.sh laufen lassen), übersprungen"
    else
        template "$TIDAL/themes/transparent.css" "$TIDAL/matugen.css" <<'CSS_END' && ok "Vorlage geschrieben"
:root {
    --wp-text: {{colors.on_surface.default.hex}};
    --wp-accent: {{colors.primary.default.hex}};

    /* TIDAL's white and the greys made from it */
    --wave-color-solid-contrast-fill: var(--wp-text) !important;
    --wave-color-solid-contrast-dark: color-mix(in srgb, var(--wp-text) 89%, black) !important;
    --wave-color-solid-contrast-darker: color-mix(in srgb, var(--wp-text) 69%, black) !important;
    --wave-color-solid-contrast-darkest: color-mix(in srgb, var(--wp-text) 49%, black) !important;
    --wave-color-opacity-contrast-fill-transparent: var(--wp-text) !important;
    --wave-color-opacity-contrast-fill-ultra-thick: color-mix(in srgb, var(--wp-text) 80%, transparent) !important;
    --wave-color-opacity-contrast-fill-thick: color-mix(in srgb, var(--wp-text) 60%, transparent) !important;
    --wave-color-opacity-contrast-fill-regular: color-mix(in srgb, var(--wp-text) 40%, transparent) !important;
    --wave-color-opacity-contrast-fill-thin: color-mix(in srgb, var(--wp-text) 20%, transparent) !important;
    --wave-color-opacity-contrast-fill-ultra-thin: color-mix(in srgb, var(--wp-text) 10%, transparent) !important;
    --wave-color-text-main: var(--wp-text) !important;
    --wave-color-text-primary: var(--wp-text) !important;
}

/* the newer parts of TIDAL */
:root,
[data-market-theme] {
    --market-core-text-10-dark-mode-color: var(--wp-text) !important;
    --market-core-text-20-dark-mode-color: color-mix(in srgb, var(--wp-text) 55%, transparent) !important;
    --market-core-text-30-dark-mode-color: color-mix(in srgb, var(--wp-text) 30%, transparent) !important;
    --market-core-text-white-dark-mode-color: var(--wp-text) !important;
    --market-core-fill-white-dark-mode-color: var(--wp-text) !important;
    --market-core-surface-inverse-dark-mode-color: var(--wp-text) !important;
    --market-core-fill-10-dark-mode-color: var(--wp-text) !important;
    --market-core-fill-20-dark-mode-color: color-mix(in srgb, var(--wp-text) 35%, transparent) !important;
}

/* TIDAL sets these on single elements (from the cover), so they are set on every element */
* {
    --profile-foreground: var(--wp-text) !important;
    --market-core-text-white-color: var(--wp-text) !important;
    --market-core-fill-white-color: var(--wp-text) !important;
    --market-core-text-10-color: var(--wp-text) !important;

    /* the filled buttons (Play): accent */
    --market-button-normal-variant-primary-rank-normal-state-background-color: var(--wp-accent) !important;
    --market-button-normal-variant-primary-rank-focus-state-background-color: var(--wp-accent) !important;
    --market-button-normal-variant-primary-rank-hover-state-background-color: color-mix(in srgb, var(--wp-accent) 85%, black) !important;
    --market-button-normal-variant-primary-rank-pressed-state-background-color: color-mix(in srgb, var(--wp-accent) 75%, black) !important;
}

[data-test="footer-track-title"],
[data-test="footer-track-title"] * { color: var(--wp-text) !important; }

/* progress bar, shuffle / repeat when on, the song that plays: accent */
[data-test="progress-bar"],
[class*="_progressBarWrapper_"],
[data-test="shuffle"][aria-checked="true"],
[data-test="repeat"][aria-checked="true"],
[class*="_trackRow_"][data-test-is-playing="true"] [data-test="table-row-title"] { color: var(--wp-accent) !important; }
[class*="_progressBar_"] [class*="_progressBarFill_"],
[class*="_indicator_"][class*="_fillingBlock_"] { background-color: var(--wp-accent) !important; }
[data-test="play-controls"] button[aria-checked="true"] path { fill: var(--wp-accent) !important; }
CSS_END
        check "$TIDAL/matugen.css" "$TIDAL/themes/transparent.css"
    fi
fi

# =============================================================================
if want zen; then
    echo "Zen"
    if [ -z "$ZEN" ]; then
        miss "kein Zen-Profil gefunden (Zen einmal starten), übersprungen"
    else
        mkdir -p "$ZEN/chrome"
        template "$ZEN/chrome/userChrome.css" "$ZEN/chrome/matugen.css" <<'CSS_END' && ok "Vorlage geschrieben"
:root {
    --wp-text: {{colors.on_surface.default.hex}};
    --wp-accent: {{colors.primary.default.hex}};

    --zen-primary-color: var(--wp-accent) !important;
    --toolbox-textcolor: var(--wp-text) !important;
    --toolbox-text-color: var(--wp-text) !important;
    --toolbox-text-color-inactive: var(--wp-text) !important;
    --toolbar-color: var(--wp-text) !important;
    --toolbar-text-color: var(--wp-text) !important;
    --toolbar-field-color: var(--wp-text) !important;
    --toolbar-field-text-color: var(--wp-text) !important;
    --toolbar-field-text-color-focus: var(--wp-text) !important;
    --panel-text-color: var(--wp-text) !important;
    --sidebar-text-color: var(--wp-text) !important;
}
menupopup, panel { color: var(--wp-text) !important; }
CSS_END
        { base="$(strip "$ZEN/user.js" "$JS_BEGIN" "$JS_END")"
          [ -n "$base" ] && printf '%s\n' "$base"
          printf '%s\n%s\n%s\n' "$JS_BEGIN" 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);' "$JS_END"
        } | save "$ZEN/user.js" && ok "Zen darf userChrome.css laden"
        check "$ZEN/chrome/matugen.css" "$ZEN/chrome/userChrome.css"
    fi
fi

echo "Fertig. Fehlt oben noch ein Block, trag ihn in config.toml ein. Danach: waypaper --restore"
