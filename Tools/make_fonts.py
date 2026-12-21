#!/usr/bin/env python3
"""
Builds the animation fonts used by the Home Screen widget.

Widgets can't run animations, but they can show a live clock (Text with a timer) that
updates every second. Each font here draws an animation frame instead of the digits 0–9,
so the seconds digit of that clock plays a 10-frame loop at one frame per second.

Each chicken animation is split into one font per colour (outline, white, grey, red,
orange, eye) because a font draws in a single colour.

Run from the project folder:  python3 Tools/make_fonts.py   (needs: pip install fonttools)
Fonts are written to Widget/Fonts/.
"""
import os
import re
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(ROOT, "Shared", "PixelArt.swift")).read()
OUT = os.path.join(ROOT, "Widget", "Fonts")
UNIT = 100  # font units per pixel


def sprite(name):
    m = re.search(r"static let %s: \[String\] = \[(.*?)\]\n" % name, SRC, re.S)
    return re.findall(r'"([^"]*)"', m.group(1))


STAND = sprite("stand")
PECK = sprite("peck")
SIT = sprite("sit")
LOOK = re.findall(r'"([^"]*)"', re.search(r"static let look: \[String\] = \[(.*?)\] \+", SRC, re.S).group(1)) + STAND[-8:]
PANT = STAND[:3] + re.findall(r'"([^"]*)"', re.search(r"static let pant: \[String\] = Array\(stand.prefix\(3\)\) \+ \[(.*?)\] \+", SRC, re.S).group(1)) + STAND[-8:]
Z = sprite("z")
for name, s in dict(STAND=STAND, PECK=PECK, SIT=SIT, LOOK=LOOK, PANT=PANT).items():
    assert len(s) == 16 and all(len(r) == 16 for r in s), name


def blink(s):
    return [r.replace("K", "W") for r in s]


def outlined(s):
    """18×18 grid: the 16×16 sprite at (1,1) with a 1px outline ('P') around it."""
    h, w = len(s), len(s[0])
    g = [["."] * (w + 2) for _ in range(h + 2)]
    at = lambda x, y: s[y][x] if 0 <= x < w and 0 <= y < h else "."
    for y in range(-1, h + 1):
        for x in range(-1, w + 1):
            if at(x, y) == "." and any(at(a, b) != "." for a, b in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                g[y + 1][x + 1] = "P"
            elif at(x, y) != ".":
                g[y + 1][x + 1] = at(x, y)
    return ["".join(r) for r in g]


# 10 frames each = a 10-second loop. Every frame in a set has the same lowest row,
# so they all stand on the grass at the same height.
CHICKEN_SETS = {
    "Idle": [STAND, STAND, LOOK, LOOK, STAND, blink(STAND), STAND, PECK, PECK, STAND],
    "Eat": [PECK, STAND] * 5,
    "Sit": [SIT, SIT, SIT, SIT, SIT, blink(SIT), SIT, SIT, SIT, SIT],
    "Pant": [PANT, STAND] * 5,
}
COLOURS = ["P", "W", "G", "R", "O", "K"]


def blank(w, h):
    return [["."] * w for _ in range(h)]


def stamp(g, art, x, y, ch="X"):
    for dy, row in enumerate(art):
        for dx, c in enumerate(row):
            if c != "." and 0 <= y + dy < len(g) and 0 <= x + dx < len(g[0]):
                g[y + dy][x + dx] = ch


def hsh(a, b):
    n = (a * 374761393 + b * 668265263) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    n = n ^ (n >> 16)
    return n / 4294967296.0


def zzz_frames():
    """Two z's floating up and drifting right, 13×15."""
    frames = []
    for i in range(10):
        g = blank(13, 15)
        for phase, ox in ((0, 0), (5, 6)):
            p = (i + phase) % 10
            stamp(g, Z, ox + p // 4, 10 - p)
        frames.append(["".join(r) for r in g])
    return frames


def rain_frames(w=72, h=30, drops=70):
    """Two-pixel streaks falling 3 rows per second; 30 rows tall so the loop is seamless."""
    base = [(int(hsh(i, 5) * w), int(hsh(i, 9) * h)) for i in range(drops)]
    frames = []
    for i in range(10):
        g = blank(w, h)
        for x, y in base:
            yy = (y + i * 3) % h
            g[yy][x] = "X"
            g[(yy - 1) % h][x] = "X"
        frames.append(["".join(r) for r in g])
    return frames


def snow_frames(w=72, h=30, flakes=24):
    """Flakes falling 1 row per second; the pattern repeats every 10 rows so the loop is seamless."""
    base = [(int(hsh(i, 3) * w), int(hsh(i, 7) * 10)) for i in range(flakes)]
    frames = []
    for i in range(10):
        g = blank(w, h)
        for k, (x, y) in enumerate(base):
            sway = 1 if ((i + k) // 3) % 2 else 0
            for band in range(0, h, 10):
                yy = band + (y + i) % 10
                g[yy][(x + sway) % w] = "X"
        frames.append(["".join(r) for r in g])
    return frames


def build_font(name, frames, colour_char="X"):
    """frames: 10 grids of equal size; pixels equal to colour_char are drawn."""
    h, w = len(frames[0]), len(frames[0][0])
    upm = h * UNIT
    fb = FontBuilder(upm, isTTF=True)
    digits = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
    order = [".notdef", "space", "colon", "blank"] + digits
    fb.setupGlyphOrder(order)
    cmap = {ord(" "): "space", ord(":"): "colon"}
    cmap.update({ord(str(d)): digits[d] for d in range(10)})
    fb.setupCharacterMap(cmap)

    def glyph(grid):
        pen = TTGlyphPen(None)
        for r, row in enumerate(grid):
            x = 0
            while x < w:
                if row[x] != colour_char:
                    x += 1
                    continue
                x2 = x
                while x2 < w and row[x2] == colour_char:
                    x2 += 1
                # Slight overlap between pixel rows/runs avoids hairline seams when scaled.
                x0, x1 = x * UNIT - 2, x2 * UNIT + 2
                y0, y1 = (h - 1 - r) * UNIT - 2, (h - r) * UNIT + 2
                pen.moveTo((x0, y0)); pen.lineTo((x0, y1)); pen.lineTo((x1, y1)); pen.lineTo((x1, y0)); pen.closePath()
                x = x2
        return pen.glyph()

    empty = TTGlyphPen(None).glyph()
    glyphs = {".notdef": empty, "space": empty, "colon": empty, "blank": empty}
    for d in range(10):
        glyphs[digits[d]] = glyph(frames[d])
    fb.setupGlyf(glyphs)
    # The left side bearing must equal each glyph's xMin, or renderers shift the drawing sideways.
    glyf = fb.font["glyf"]
    metrics = {}
    for g in order:
        gl = glyf[g]
        gl.recalcBounds(glyf)
        metrics[g] = (w * UNIT, getattr(gl, "xMin", 0) if gl.numberOfContours else 0)
    metrics["blank"] = (0, 0)
    fb.setupHorizontalMetrics(metrics)
    # Every character except the last becomes a zero-width blank, so the clock text draws one frame.
    # (Drawing all 8 characters made iOS spend too long rendering the widget.)
    fb.addOpenTypeFeatures("""
languagesystem DFLT dflt;
@CLOCK = [space colon zero one two three four five six seven eight nine];
lookup hide { sub @CLOCK' @CLOCK by blank; } hide;
feature calt { lookup hide; } calt;
feature liga { lookup hide; } liga;
feature rlig { lookup hide; } rlig;
""")
    fb.setupHorizontalHeader(ascent=upm, descent=0, lineGap=0)
    fb.setupNameTable({"familyName": name, "styleName": "Regular", "psName": name, "fullName": name,
                       "uniqueFontIdentifier": name})
    fb.setupOS2(version=4, sTypoAscender=upm, sTypoDescender=0, sTypoLineGap=0, usWinAscent=upm, usWinDescent=0,
                fsSelection=0x80, achVendID="PCHK")  # 0x80 = use typo metrics
    fb.setupPost(isFixedPitch=1)
    path = os.path.join(OUT, name + ".ttf")
    fb.save(path)
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    made = []
    for set_name, sprites in CHICKEN_SETS.items():
        frames = [outlined(s) for s in sprites]
        for c in COLOURS:
            made.append(build_font(f"PC{set_name}{c}", frames, c))
    made.append(build_font("PCZzz", zzz_frames()))
    made.append(build_font("PCRain", rain_frames()))
    made.append(build_font("PCSnow", snow_frames()))
    print("\n".join(os.path.relpath(p, ROOT) for p in made))


if __name__ == "__main__":
    sys.exit(main())
