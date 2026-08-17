from PIL import Image, ImageDraw, ImageFont

INK   = (26, 32, 44)
BLUE  = (66, 133, 244)
GREEN = (52, 168, 83)
AMBER = (245, 158, 11)
WHITE = (255, 255, 255)

def font(sz, bold=True):
    for p in ("/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else
              "/System/Library/Fonts/Supplemental/Arial.ttf",
              "/System/Library/Fonts/Helvetica.ttc"):
        try: return ImageFont.truetype(p, sz)
        except Exception: continue
    return ImageFont.load_default()

def mark(d, cx, cy, r, lw):
    """Three agents converging on one synthesis — the product in one glyph."""
    import math
    pts = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
           for a in (210, 330, 90)]
    for p in pts:
        d.line([p[0], p[1], cx, cy], fill=(203, 213, 224), width=max(2, lw // 2))
    for p, c in zip(pts, (BLUE, AMBER, GREEN)):
        d.ellipse([p[0]-r*0.28, p[1]-r*0.28, p[0]+r*0.28, p[1]+r*0.28], fill=c)
    d.ellipse([cx-r*0.34, cy-r*0.34, cx+r*0.34, cy+r*0.34], fill=INK)

def wide(path, W=640, H=320):
    img = Image.new("RGB", (W, H), WHITE); d = ImageDraw.Draw(img)
    mark(d, 150, H//2, 62, 6)
    f1, f2 = font(58), font(20, bold=False)
    d.text((250, H//2 - 44), "Solvren", font=f1, fill=INK)
    w = d.textbbox((0,0), "Solvren", font=f1)[2]
    d.text((250 + w + 12, H//2 - 40), "AI", font=f1, fill=BLUE)
    d.text((252, H//2 + 22), "Forward Deployment Engineering", font=f2, fill=(108,122,137))
    img.save(path, "PNG"); return img

def square(path, S=512):
    img = Image.new("RGB", (S, S), WHITE); d = ImageDraw.Draw(img)
    mark(d, S//2, S//2 - 46, 116, 9)
    f1 = font(60)
    t = "Solvren AI"; w = d.textbbox((0,0), t, font=f1)[2]
    d.text(((S-w)/2, S - 150), t, font=f1, fill=INK)
    img.save(path, "PNG"); return img

a = wide("logo-wide-640x320.png")
b = square("logo-square-512x512.png")
print(f"wide   {a.size} mode={a.mode}  ratio 2:1")
print(f"square {b.size} mode={b.mode}  ratio 1:1")
