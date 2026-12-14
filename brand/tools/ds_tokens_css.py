#!/usr/bin/env python3
"""Compile brand/design-system/project/tokens.json into tokens.css (the design-system page layout)."""
import json
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "design-system", "project")
tok = json.load(open(os.path.join(ROOT, "tokens.json")))
themes = [t["id"] for t in tok["color"]["themes"]]
first = themes[0]


def val(v, theme):
    if isinstance(v, str):
        return v if theme == first else None
    return v.get(theme)


def css_value(v):
    m = re.fullmatch(r"\{(.+)\}", v)
    return f"var(--{m.group(1)})" if m else v


out = [f"/* {tok['name']} — generated from tokens.json */"]
per_theme = tok["color"]["tokens"] + tok.get("shadow", {}).get("tokens", [])
for i, th in enumerate(themes):
    sel = f':root, [data-theme="{th}"]' if i == 0 else f'[data-theme="{th}"]'
    lines = []
    for t in per_theme:
        v = val(t["value"], th)
        if v is not None:
            lines.append(f"  --{t['name']}: {css_value(v)};")
    out.append(sel + " {\n" + "\n".join(lines) + "\n}")
root = []
for fam in ("spacing", "radius"):
    for t in tok.get(fam, {}).get("tokens", []):
        root.append(f"  --{t['name']}: {t['value']};")
for k, stack in tok["type"]["families"].items():
    root.append(f"  --font-{k}: {stack};")
out.append(":root {\n" + "\n".join(root) + "\n}")
for g in tok["type"]["groups"]:
    for s in g["styles"]:
        fam = s.get("family", g["family"])
        decl = [f"font-family: var(--font-{fam})", f"font-size: {s['fontSize']}",
                f"line-height: {s['lineHeight']}", f"font-weight: {s['fontWeight']}"]
        if "letterSpacing" in s:
            decl.append(f"letter-spacing: {s['letterSpacing']}")
        out.append(f".{s['name']} {{ " + "; ".join(decl) + "; }")
open(os.path.join(ROOT, "tokens.css"), "w").write("\n".join(out) + "\n")
print("tokens.css written")
