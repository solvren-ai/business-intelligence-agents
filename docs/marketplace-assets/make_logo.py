"""Product logo for the AWS Marketplace listing.

This identifies the PRODUCT (Target Account Intelligence Agent), not the seller.
It appears above the listing title and in search results, so it has to read at
small sizes.

Mark: a target with three agent nodes converging on the bullseye — the target
account, researched by the multi-agent pipeline. Both halves of the product name
in one glyph.
"""
import math
from PIL import Image, ImageDraw, ImageFont

INK   = (26, 32, 44)
BLUE  = (66, 133, 244)
GREEN = (52, 168, 83)
AMBER = (245, 158, 11)
RING  = (203, 213, 224)
MUTED = (108, 122, 137)
WHITE = (255, 255, 255)

def font(sz, bold=True):
    for p in ("/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else
              "/System/Library/Fonts/Supplemental/Arial.ttf",
              "/System/Library/Fonts/Helvetica.ttc"):
        try: return ImageFont.truetype(p, sz)
        except Exception: continue
    return ImageFont.load_default()

def mark(d, cx, cy, r):
    """Target rings + three agents converging on the bullseye."""
    d.ellipse([cx-r, cy-r, cx+r, cy+r], outline=RING, width=max(3, int(r*0.10)))
    r2 = r * 0.60
    d.ellipse([cx-r2, cy-r2, cx+r2, cy+r2], outline=RING, width=max(3, int(r*0.09)))
    # agents converging
    nr = r * 0.20
    for ang, col in zip((205, 335, 90), (BLUE, AMBER, GREEN)):
        px = cx + r * 1.02 * math.cos(math.radians(ang))
        py = cy + r * 1.02 * math.sin(math.radians(ang))
        d.line([px, py, cx, cy], fill=RING, width=max(2, int(r*0.055)))
        d.ellipse([px-nr, py-nr, px+nr, py+nr], fill=col)
    # bullseye
    br = r * 0.30
    d.ellipse([cx-br, cy-br, cx+br, cy+br], fill=INK)

def wide(path, W=640, H=320):
    img = Image.new("RGB", (W, H), WHITE); d = ImageDraw.Draw(img)
    mark(d, 128, H//2, 74)
    f1, f2 = font(44), font(19, bold=False)
    d.text((240, H//2 - 62), "Target Account", font=f1, fill=INK)
    d.text((240, H//2 - 12), "Intelligence", font=f1, fill=INK)
    w = d.textbbox((0,0), "Intelligence", font=f1)[2]
    d.text((240 + w + 12, H//2 - 12), "Agent", font=f1, fill=BLUE)
    d.text((242, H//2 + 44), "by Solvren AI", font=f2, fill=MUTED)
    img.save(path, "PNG"); return img

def square(path, S=512):
    img = Image.new("RGB", (S, S), WHITE); d = ImageDraw.Draw(img)
    mark(d, S//2, S//2 - 52, 132)
    f1, f2 = font(52), font(30)
    for i, (t, c) in enumerate((("Target Account", INK), ("Intelligence Agent", INK))):
        f = f2 if i else f2
        w = d.textbbox((0,0), t, font=f)[2]
        d.text(((S-w)/2, S - 132 + i*38), t, font=f, fill=c)
    img.save(path, "PNG"); return img

a = wide("product-logo-wide-640x320.png")
b = square("product-logo-square-512x512.png")
print(f"wide   {a.size} mode={a.mode} ratio 2:1")
print(f"square {b.size} mode={b.mode} ratio 1:1")
