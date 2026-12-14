#!/usr/bin/env python3
"""Generate the Leyline brand kit (SVG sources + PNG/ICNS exports).

Usage:  python3 brand/tools/make_brand.py
Needs:  rsvg-convert (librsvg) for PNG exports, iconutil (macOS) for .icns.
"""
import json
import os
import shutil
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
BRAND = os.path.dirname(HERE)
OUT = {k: os.path.join(BRAND, k) for k in ("logo", "icon", "social", "tokens")}
for d in OUT.values():
    os.makedirs(d, exist_ok=True)

# ---------------------------------------------------------------- palette
C = {
    "ember": "#FF7A2E",      # primary: the line's origin, heat of a running game
    "rune": "#E5267A",       # secondary: the node's charge
    "spark": "#FFB547",      # accent: the core, success/verified states
    "spark_soft": "#FFD98A",
    "night": "#17151A",      # dark background
    "night_hi": "#25212A",
    "night_lo": "#141216",
    "paper": "#F4F1EC",      # light background
    "ink": "#1C1A1F",        # text on light
    "chalk": "#F3EEE8",      # text on dark
    "mist": "#A39DAA",       # secondary text on dark
}
FONT = "'Space Grotesk', 'SF Pro Display', 'Helvetica Neue', Arial, sans-serif"

# ---------------------------------------------------------------- geometry
# 1024 grid. The L is a single carved stroke ("the line"); both ends sheared at 45deg.
L_PATH = "M176 312 L320 168 V620.4 L411.6 712 H856 L712 856 H352 L176 680 Z"
# The waystone: a diamond node with a glowing core, on the L's 45deg diagonal.
NODE_C = (636, 396)


def diamond(cx, cy, r):
    return f"M{cx} {cy - r} L{cx + r} {cy} L{cx} {cy + r} L{cx - r} {cy} Z"


def defs(extra=""):
    return f"""<defs>
  <linearGradient id="ley" gradientUnits="userSpaceOnUse" x1="176" y1="856" x2="856" y2="168">
    <stop offset="0" stop-color="{C['ember']}"/><stop offset="1" stop-color="{C['rune']}"/>
  </linearGradient>
  {extra}
</defs>"""


def mark_shapes(fill_line="url(#ley)", fill_node="url(#ley)", core=C["spark"],
                ley=True, ley_color=C["spark"]):
    cx, cy = NODE_C
    parts = [f'<path fill="{fill_line}" d="{L_PATH}"/>']
    if ley:
        # the ley line: dotted path from the L's bevel to the waystone (drop below 64px)
        parts.append(f'<path d="M382 650 L516 516" stroke="{ley_color}" stroke-opacity="0.8" '
                     f'stroke-width="18" stroke-linecap="round" stroke-dasharray="1 33" fill="none"/>')
    parts.append(f'<path d="{diamond(cx, cy, 138)}" fill="none" stroke="{fill_node}" '
                 f'stroke-width="60" stroke-linejoin="miter"/>')
    parts.append(f'<path d="{diamond(cx, cy, 42)}" fill="{core}"/>')
    return "\n  ".join(parts)


def svg(w, h, body, title, vb=None):
    vb = vb or f"0 0 {w} {h}"
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" width="{w}" height="{h}" '
            f'role="img" aria-label="{title}">\n<title>{title}</title>\n{body}\n</svg>\n')


def write(path, text):
    with open(path, "w") as f:
        f.write(text)
    return path


files = []
# ---------------------------------------------------------------- marks
files.append(write(f"{OUT['logo']}/mark.svg",
                   svg(1024, 1024, defs() + "\n<g>\n  " + mark_shapes() + "\n</g>", "Leyline mark")))
files.append(write(f"{OUT['logo']}/mark-small.svg",  # <= 64px: no ley dots
                   svg(1024, 1024, defs() + "\n<g>\n  " + mark_shapes(ley=False) + "\n</g>",
                       "Leyline mark (small sizes)")))
for name, col, core in (("mark-mono-dark", C["chalk"], C["night"]), ("mark-mono-light", C["ink"], C["paper"])):
    files.append(write(f"{OUT['logo']}/{name}.svg",
                       svg(1024, 1024, "<g>\n  " + mark_shapes(col, col, core, ley=False) + "\n</g>",
                           "Leyline mark (one colour)")))

# ---------------------------------------------------------------- app icon (macOS grid: 824 body, 100 margin)
def icon_body(ley=True):
    cx, cy = NODE_C
    extra = f"""<linearGradient id="tile" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{C['night_hi']}"/><stop offset="1" stop-color="{C['night_lo']}"/>
  </linearGradient>
  <radialGradient id="glow" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="380">
    <stop offset="0" stop-color="{C['rune']}" stop-opacity="0.34"/><stop offset="1" stop-color="{C['rune']}" stop-opacity="0"/>
  </radialGradient>
  <clipPath id="sq"><rect x="100" y="100" width="824" height="824" rx="185"/></clipPath>"""
    return (defs(extra) + f"""
<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#tile)"/>
<g clip-path="url(#sq)"><rect x="100" y="100" width="824" height="824" fill="url(#glow)"/></g>
<rect x="101.5" y="101.5" width="821" height="821" rx="183.5" fill="none" stroke="#FFFFFF" stroke-opacity="0.07" stroke-width="3"/>
<g transform="translate(512 512) scale(0.84) translate(-500 -506)">
  {mark_shapes(ley=ley)}
</g>""")


files.append(write(f"{OUT['icon']}/icon.svg", svg(1024, 1024, icon_body(), "Leyline app icon")))
files.append(write(f"{OUT['icon']}/icon-small.svg", svg(1024, 1024, icon_body(ley=False), "Leyline app icon (small)")))

# ---------------------------------------------------------------- wordmarks
def wordmark(text_color, w=1360, h=420):
    s = 0.36  # mark scale inside lockup
    return svg(w, h, defs() + f"""
<g transform="translate(30 25) scale({s})">
  {mark_shapes()}
</g>
<text x="408" y="292" font-family="{FONT}" font-weight="700" font-size="250" letter-spacing="-6"
      fill="{text_color}">leyline</text>""", "Leyline")


files.append(write(f"{OUT['logo']}/wordmark-on-dark.svg", wordmark(C["chalk"])))
files.append(write(f"{OUT['logo']}/wordmark-on-light.svg", wordmark(C["ink"])))

# ---------------------------------------------------------------- social preview (GitHub: 1280x640)
def social(tagline, sub):
    cx, cy = NODE_C
    extra = f"""<radialGradient id="bg" gradientUnits="userSpaceOnUse" cx="980" cy="260" r="700">
    <stop offset="0" stop-color="{C['rune']}" stop-opacity="0.30"/><stop offset="1" stop-color="{C['rune']}" stop-opacity="0"/>
  </radialGradient>"""
    lines = "".join(
        f'<path d="M{x} 640 L{x + 640} 0" stroke="{C["ember"]}" stroke-opacity="{o}" stroke-width="2" '
        f'stroke-dasharray="2 22"/>' for x, o in ((520, 0.18), (700, 0.12), (880, 0.08)))
    return svg(1280, 640, defs(extra) + f"""
<rect width="1280" height="640" fill="{C['night']}"/>
<rect width="1280" height="640" fill="url(#bg)"/>
{lines}
<g transform="translate(860 150) scale(0.34)">{mark_shapes()}</g>
<text x="96" y="300" font-family="{FONT}" font-weight="700" font-size="128" letter-spacing="-4" fill="{C['chalk']}">leyline</text>
<text x="100" y="380" font-family="{FONT}" font-weight="600" font-size="44" fill="{C['spark']}">{tagline}</text>
<text x="100" y="440" font-family="{FONT}" font-weight="400" font-size="30" fill="{C['mist']}">{sub}</text>
<rect x="100" y="500" width="120" height="6" rx="3" fill="url(#ley)"/>""", "Leyline social preview")


TAGLINE = "Every game finds its way."
SUB = "Open-source Windows game layer for Apple Silicon Macs."
files.append(write(f"{OUT['social']}/social-preview.svg", social(TAGLINE, SUB)))

# ---------------------------------------------------------------- tokens
tokens = {
    "name": "Leyline",
    "tagline": TAGLINE,
    "description": SUB,
    "color": C,
    "gradient": {"ley": f"linear-gradient(45deg, {C['ember']}, {C['rune']})",
                 "node": f"linear-gradient(45deg, {C['rune']}, {C['spark']})"},
    "font": {"family": FONT, "display_weight": 700, "body_weight": 400,
             "mono": "'JetBrains Mono', 'SF Mono', Menlo, monospace"},
    "radius": {"sm": 6, "md": 12, "lg": 20, "icon": "22.45% (macOS grid 185/824)"},
}
write(f"{OUT['tokens']}/tokens.json", json.dumps(tokens, indent=2) + "\n")
css = ":root {\n" + "".join(f"  --ley-{k.replace('_', '-')}: {v};\n" for k, v in C.items())
css += f"  --ley-gradient: {tokens['gradient']['ley']};\n  --ley-gradient-node: {tokens['gradient']['node']};\n"
css += f"  --ley-font: {FONT};\n  --ley-font-mono: {tokens['font']['mono']};\n}}\n"
write(f"{OUT['tokens']}/tokens.css", css)

# ---------------------------------------------------------------- exports
def png(src, dst, w):
    subprocess.run(["rsvg-convert", "-w", str(w), src, "-o", dst], check=True)


if shutil.which("rsvg-convert"):
    for f in files:
        base = os.path.splitext(f)[0]
        png(f, base + ".png", 1280 if "social" in f else 1024)
    # macOS .icns
    iconset = os.path.join(OUT["icon"], "Leyline.iconset")
    os.makedirs(iconset, exist_ok=True)
    for size in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            px = size * scale
            src = f"{OUT['icon']}/icon-small.svg" if px <= 64 else f"{OUT['icon']}/icon.svg"
            suffix = "" if scale == 1 else "@2x"
            png(src, f"{iconset}/icon_{size}x{size}{suffix}.png", px)
    if shutil.which("iconutil"):
        subprocess.run(["iconutil", "-c", "icns", iconset, "-o", f"{OUT['icon']}/Leyline.icns"], check=True)
        shutil.rmtree(iconset)
    png(f"{OUT['logo']}/mark-small.svg", f"{OUT['logo']}/favicon-32.png", 32)
print("brand kit written to", BRAND)
