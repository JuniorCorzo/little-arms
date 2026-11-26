# /// script
# dependencies = ["fonttools", "uharfbuzz"]
# ///
"""Build the Little Arms lockups in docs/brand: the standalone mark plus
"Little Arms" in Adwaita Sans Bold, with the text converted to outlines.

    uv run scripts/brand-lockups.py

Needs resvg, ImageMagick and the Adwaita Sans font."""
import os, re, subprocess, tempfile
import uharfbuzz as hb
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen

FONT = "/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MARK = os.path.join(ROOT, "packaging/icons/little-arms-mark.svg")
OUT = os.path.join(ROOT, "docs/brand")
WGHT = 700
TRACK = -0.02  # em

src = open(MARK).read()
vb = [float(v) for v in re.search(r'viewBox="([^"]+)"', src).group(1).split()]
inner = re.search(r"<svg[^>]*>(.*)</svg>", src, re.S).group(1)

# Tight ink bbox of the mark in its own user units: render 1 unit = 4 px and trim.
png = os.path.join(tempfile.mkdtemp(), "mark.png")
subprocess.run(["resvg", "-w", str(int(vb[2] * 4)), MARK, png], check=True)
geo = subprocess.run(["magick", png, "-alpha", "extract", "-threshold", "1%", "-format", "%@", "info:"],
                     capture_output=True, text=True, check=True).stdout
w, h, x, y = map(int, re.match(r"(\d+)x(\d+)\+(\d+)\+(\d+)", geo).groups())
mx0, my0, mw, mh = vb[0] + x / 4, vb[1] + y / 4, w / 4, h / 4

# Shape the text.
blob = hb.Blob.from_file_path(FONT)
face = hb.Face(blob)
font = hb.Font(face)
font.set_variations({"wght": WGHT})
upem = face.upem
buf = hb.Buffer()
buf.add_str("Little Arms")
buf.guess_segment_properties()
hb.shape(font, buf, {"kern": True, "liga": True})

tt = TTFont(FONT)
gs = tt.getGlyphSet(location={"wght": WGHT})
order = tt.getGlyphOrder()

def text_paths(size):
    s = size / upem
    pen_x = 0.0
    out = []
    bp = BoundsPen(gs)
    for info, pos in zip(buf.glyph_infos, buf.glyph_positions):
        name = order[info.codepoint]
        sp = SVGPathPen(gs)
        gs[name].draw(TransformPen(sp, (s, 0, 0, -s, pen_x + pos.x_offset * s, -pos.y_offset * s)))
        gs[name].draw(TransformPen(bp, (s, 0, 0, -s, pen_x + pos.x_offset * s, -pos.y_offset * s)))
        if sp.getCommands():
            out.append(sp.getCommands())
        pen_x += pos.x_advance * s + TRACK * size
    return " ".join(out), bp.bounds  # bounds: xmin, ymin, xmax, ymax (y down)

def fmt(d):
    return re.sub(r"(\d+\.\d{2})\d+", r"\1", d)

def build(layout, text_fill, path):
    if layout == "row":
        mark_h = 140.0
        k = mark_h / mh
        size = 92.0
        d, (tx0, ty0, tx1, ty1) = text_paths(size)
        gap = 30.0
        pad = 24.0
        mark_w = mw * k
        tx = pad + mark_w + gap - tx0
        ty = pad + mark_h / 2 - (ty0 + ty1) / 2
        W = pad + mark_w + gap + (tx1 - tx0) + pad
        H = mark_h + 2 * pad
        mt = f"translate({pad - mx0 * k:.2f} {pad - my0 * k:.2f}) scale({k:.5f})"
    else:
        mark_h = 260.0
        k = mark_h / mh
        size = 84.0
        d, (tx0, ty0, tx1, ty1) = text_paths(size)
        gap = 40.0
        pad = 24.0
        mark_w = mw * k
        text_w = tx1 - tx0
        W = max(mark_w, text_w) + 2 * pad
        mt = f"translate({(W - mark_w) / 2 - mx0 * k:.2f} {pad - my0 * k:.2f}) scale({k:.5f})"
        tx = (W - text_w) / 2 - tx0
        ty = pad + mark_h + gap - ty0
        H = pad + mark_h + gap + (ty1 - ty0) + pad
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {H:.0f}" width="{W:.0f}" height="{H:.0f}">'
           f'<g transform="{mt}">{inner}</g>'
           f'<path transform="translate({tx:.2f} {ty:.2f})" fill="{text_fill}" d="{fmt(d)}"/></svg>\n')
    open(path, "w").write(svg)

for layout in ("row", "stacked"):
    for variant, fill in (("dark", "#f4f4f5"), ("light", "#14111f")):
        build(layout, fill, f"{OUT}/little-arms-{'lockup' if layout == 'row' else 'stacked'}-{variant}.svg")
