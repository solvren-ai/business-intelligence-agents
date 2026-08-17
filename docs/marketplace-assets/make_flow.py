from PIL import Image, ImageDraw, ImageFont

W, H = 780, 439
BG, INK, MUTED = (255,255,255), (26,32,44), (108,122,137)
BLUE, GREEN, AMBER, LINE = (66,133,244), (52,168,83), (245,158,11), (203,213,224)

def font(sz, bold=False):
    for p in ("/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else
              "/System/Library/Fonts/Supplemental/Arial.ttf",
              "/System/Library/Fonts/Helvetica.ttc"):
        try: return ImageFont.truetype(p, sz)
        except Exception: continue
    return ImageFont.load_default()

F_H, F_BIG, F_BOX, F_SUB, F_TINY = font(19,True), font(30,True), font(12,True), font(10), font(9)
img = Image.new("RGB",(W,H),BG); d = ImageDraw.Draw(img)
def center(t,f,x0,x1,y,fill=INK):
    w=d.textbbox((0,0),t,font=f)[2]; d.text(((x0+x1-w)/2,y),t,font=f,fill=fill)

d.text((32,24),"From company name to decision-ready intelligence",font=F_H,fill=INK)
d.text((32,48),"One prompt. Four models. Cited sources.",font=F_SUB,fill=MUTED)
d.line([32,70,W-32,70],fill=LINE,width=1)

# steps
steps=[("1","Ask",'"analyze Acme Corp"',BLUE),
       ("2","Confirm",'one click, cost shown',AMBER),
       ("3","Research",'parallel, cited',GREEN),
       ("4","Reports",'intelligence + actions',GREEN)]
x=32; bw=166; gap=16
for i,(n,t,s,c) in enumerate(steps):
    x0=x+i*(bw+gap); x1=x0+bw
    d.rounded_rectangle([x0,92,x1,168],radius=8,fill=(252,253,255),outline=LINE,width=1)
    d.ellipse([x0+12,104,x0+32,124],fill=c)
    center(n,F_BOX,x0+12,x0+32,108,(255,255,255))
    d.text((x0+42,106),t,font=F_BOX,fill=INK)
    d.text((x0+14,136),s,font=F_SUB,fill=MUTED)
    if i<3:
        ax=x1+3; d.line([ax,130,ax+9,130],fill=(148,163,184),width=2)
        d.polygon([(ax+12,130),(ax+6,127),(ax+6,133)],fill=(148,163,184))

# value band
d.rounded_rectangle([32,192,W-32,286],radius=8,fill=(246,250,247),outline=(206,232,214),width=1)
center("Time per company analysis",F_SUB,32,W/2,212,MUTED)
center("2-4 minutes",F_BIG,32,W/2,230,GREEN)
d.line([W/2,208,W/2,270],fill=(206,232,214),width=1)
center("Sources cited, measured live run",F_SUB,W/2,W-32,212,MUTED)
center("18",F_BIG,W/2,W-32,230,GREEN)
center("replacing what takes an analyst days  -  figures measured, not estimated",F_TINY,32,W-32,268,MUTED)

# what you get
d.text((32,306),"What the buyer receives",font=F_BOX,fill=INK)
items=[("Target Account Intelligence report","financials, competitors, risks, next steps"),
       ("Opportunity report","ranked concepts, quick wins, strategic bets")]
for i,(t,s) in enumerate(items):
    x0=32+i*372
    d.rounded_rectangle([x0,328,x0+356,384],radius=7,fill=(252,253,255),outline=LINE,width=1)
    d.rounded_rectangle([x0,328,x0+4,384],radius=2,fill=GREEN)
    d.text((x0+16,340),t,font=F_BOX,fill=INK)
    d.text((x0+16,360),s,font=F_SUB,fill=MUTED)

d.text((32,H-28),"Solvren AI",font=F_BOX,fill=INK)
w=d.textbbox((0,0),"Deployed in your AWS account",font=F_SUB)[2]
d.text((W-32-w,H-26),"Deployed in your AWS account",font=F_SUB,fill=MUTED)
img.save("02-how-it-works.png","PNG")
print(f"wrote 02-how-it-works.png {img.size} mode={img.mode}")
