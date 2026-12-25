#!/usr/bin/env python3
"""matugen-apps.py <copy of matugen/config.toml>   (used by install.sh)

matugen stops halfway if a block points to a template that doesn't exist. The blocks of
Discord, Steam, TIDAL and Zen point to templates that apps/apps-matugen.sh makes, so on a
new PC they are not there yet. Then these blocks are commented out (with #), and Zen's
profile folder, which has another name on every PC, is put in.
"""
import configparser, os, re, sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()

zen = os.path.expanduser("~/.config/zen")
ini = configparser.ConfigParser(interpolation=None, strict=False)
ini.read(os.path.join(zen, "installs.ini"), encoding="utf-8")
profile = next((s["Default"] for s in ini.values() if s.get("Default")), None)
if profile:
    text = re.sub(r"(~/\.config/zen/)[^/'\"]+(/chrome/)", lambda m: m[1] + profile + m[2], text)

parts = re.split(r"(?m)^(?=\[)", text)          # one part per [block]
for i, part in enumerate(parts):
    m = re.search(r"(?m)^input_path\s*=\s*['\"]([^'\"]+)", part)
    if not m or "/matugen/templates/" in m[1] or os.path.exists(os.path.expanduser(m[1])):
        continue
    body = part.rstrip("\n")
    note = "# off until apps/apps-matugen.sh has made the template, then delete the # in front\n"
    parts[i] = note + "\n".join("# " + l if l else l for l in body.split("\n")) + part[len(body):]
    print("  ! matugen block", part.split("\n", 1)[0], "is off: run apps/apps-matugen.sh first", file=sys.stderr)
open(path, "w", encoding="utf-8").write("".join(parts))
