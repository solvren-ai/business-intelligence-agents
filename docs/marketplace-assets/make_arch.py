from PIL import Image, ImageDraw, ImageFont

W, H = 780, 439
BG      = (255, 255, 255)
INK     = (26, 32, 44)
MUTED   = (108, 122, 137)
BLUE    = (66, 133, 244)
GREEN   = (52, 168, 83)
AMBER   = (245, 158, 11)
LINE    = (203, 213, 224)

def font(sz, bold=False):
    for p in ("/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else
              "/System/Library/Fonts/Supplemental/Arial.ttf",
              "/System/Library/Fonts/Helvetica.ttc"):
        try:
            return ImageFont.truetype(p, sz)
        except Exception:
            continue
    return ImageFont.load_default()

F_TITLE, F_BOX, F_SUB, F_TINY = font(19, True), font(12, True), font(10), font(9)

img = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(img)

def center(text, f, x0, x1, y, fill=INK):
    w = d.textbbox((0, 0), text, font=f)[2]
    d.text(((x0 + x1 - w) / 2, y), text, font=f, fill=fill)

def box(x0, y0, x1, y1, accent, title, subs):
    d.rounded_rectangle([x0, y0, x1, y1], radius=7, fill=(252, 253, 255), outline=LINE, width=1)
    d.rounded_rectangle([x0, y0, x0 + 4, y1], radius=2, fill=accent)
    center(title, F_BOX, x0, x1, y0 + 9)
    for i, s in enumerate(subs):
        center(s, F_SUB, x0, x1, y0 + 27 + i * 13, MUTED)

def arrow(x0, y, x1, label=None):
    d.line([x0, y, x1 - 6, y], fill=(148, 163, 184), width=2)
    d.polygon([(x1, y), (x1 - 7, y - 4), (x1 - 7, y + 4)], fill=(148, 163, 184))
    if label:
        w = d.textbbox((0, 0), label, font=F_TINY)[2]
        d.text(((x0 + x1 - w) / 2, y - 15), label, font=F_TINY, fill=MUTED)

# header
d.text((32, 24), "Target Account Intelligence Agent", font=F_TITLE, fill=INK)
d.text((32, 48), "Runs entirely in your AWS account on Amazon Bedrock AgentCore",
       font=F_SUB, fill=MUTED)
d.line([32, 70, W - 32, 70], fill=LINE, width=1)

# request path
y0, y1 = 92, 152
box(32,  y0, 210, y1, BLUE,  "CopilotKit UI",      ["React on Amplify", "Cognito sign-in"])
box(300, y0, 478, y1, BLUE,  "Bridge Lambda",      ["verifies JWT (RS256)", "rate limits per user"])
box(568, y0, 748, y1, GREEN, "AgentCore Runtime",  ["chat agent", "Memory + Gateway"])
arrow(212, y0 + 30, 298, "Bearer token")
arrow(480, y0 + 30, 566, "AG-UI")

# pipeline
d.text((32, 176), "run_business_analysis  —  four-model research pipeline", font=F_BOX, fill=INK)
py0, py1 = 198, 258
box(32,  py0, 210, py1, AMBER, "financial analyst",   ["Haiku 4.5", "web search"])
box(226, py0, 404, py1, AMBER, "competitive analyst", ["Haiku 4.5", "web search"])
box(420, py0, 578, py1, GREEN, "analyst",             ["Sonnet 4.6", "TAI report"])
box(594, py0, 748, py1, GREEN, "innovator",           ["Sonnet 4.6", "opportunities"])
arrow(406, py0 + 30, 418)
arrow(580, py0 + 30, 592)

# controls
d.line([32, 284, W - 32, 284], fill=LINE, width=1)
d.text((32, 296), "Security controls on every request", font=F_BOX, fill=INK)
controls = [
    "Bedrock Guardrails on every model call",
    "SSRF allowlist on the research tool",
    "Prompt-injection filtering of retrieved content",
    "Identity bound server-side to the verified JWT",
    "Reports marked unverified when research finds nothing",
    "Per-user and per-actor rate limits",
]
for i, c in enumerate(controls):
    cx = 32 if i % 2 == 0 else 400
    cy = 320 + (i // 2) * 19
    d.ellipse([cx, cy + 4, cx + 5, cy + 9], fill=GREEN)
    d.text((cx + 13, cy), c, font=F_SUB, fill=MUTED)

d.text((32, H - 30), "Solvren AI", font=F_BOX, fill=INK)
w = d.textbbox((0, 0), "No data leaves your AWS account", font=F_SUB)[2]
d.text((W - 32 - w, H - 28), "No data leaves your AWS account", font=F_SUB, fill=MUTED)

img.save("01-architecture.png", "PNG")
print(f"wrote 01-architecture.png  {img.size}  mode={img.mode}")
