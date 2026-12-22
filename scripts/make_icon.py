#!/usr/bin/env python3
# 生成红果Plus App 图标（酒红底 + 金环 + 果形 + 金色加号徽标）。
# 用法：python3 scripts/make_icon.py（需 Pillow）。CI 构建前跑一遍即可，图标 PNG 不必进仓库。
from PIL import Image, ImageDraw, ImageFilter
import math
S=4096
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def make(dark=False):
    img=Image.new('RGB',(S,S))
    px=img.load()
    top=(58,4,14) if not dark else (26,2,7)
    mid=(122,10,28) if not dark else (74,6,18)
    bot=(40,2,10) if not dark else (16,1,5)
    for y in range(S):
        t=y/S
        c=lerp(top,mid,t*2) if t<0.5 else lerp(mid,bot,(t-0.5)*2)
        for x in range(0,S,4):
            # radial glow upper-left
            d=math.hypot(x-S*0.32,y-S*0.26)/(S*0.85)
            g=max(0,1-d)**2*46
            col=tuple(min(255,int(c[i]+g*(1 if i==0 else 0.35))) for i in range(3))
            for dx in range(4): px[x+dx,y]=col
    d=ImageDraw.Draw(img,'RGBA')
    cx,cy=S//2,int(S*0.545)
    # thin gold ring
    r=int(S*0.355)
    for w,alpha in [(26,90),(13,255)]:
        d.ellipse([cx-r,cy-r,cx+r,cy+r],outline=(212,175,55,alpha),width=w)
    # fruit body: glossy red sphere slightly left-down
    fr=int(S*0.245); fx,fy=cx-int(S*0.035),cy+int(S*0.045)
    sphere=Image.new('RGBA',(S,S),(0,0,0,0)); sd=ImageDraw.Draw(sphere)
    for i in range(fr,0,-2):
        t=i/fr
        col=lerp((255,92,86),(150,8,26),t)
        sd.ellipse([fx-i,fy-i,fx+i,fy+i],fill=col+(255,))
    img.paste(Image.alpha_composite(img.convert('RGBA'),sphere).convert('RGB'),(0,0))
    d=ImageDraw.Draw(img,'RGBA')
    # highlight
    hl=Image.new('RGBA',(S,S),(0,0,0,0)); hd=ImageDraw.Draw(hl)
    hd.ellipse([fx-fr*0.62,fy-fr*0.78,fx-fr*0.05,fy-fr*0.28],fill=(255,220,210,85))
    img.paste(Image.alpha_composite(img.convert('RGBA'),hl.filter(ImageFilter.GaussianBlur(110))).convert('RGB'),(0,0))
    d=ImageDraw.Draw(img,'RGBA')
    # stem + leaf (gold)
    sx,sy=fx+int(S*0.01),fy-fr+int(S*0.012)
    d.line([(sx,sy),(sx+int(S*0.035),sy-int(S*0.085))],fill=(212,175,55,255),width=int(S*0.02))
    # leaf: rotated ellipse via polygon approximation
    lx,ly=sx+int(S*0.105),sy-int(S*0.085)
    pts=[]
    for a in range(0,360,4):
        rad=math.radians(a); ex=math.cos(rad)*S*0.085; ey=math.sin(rad)*S*0.034
        rot=math.radians(-28); pts.append((lx+ex*math.cos(rot)-ey*math.sin(rot),ly+ex*math.sin(rot)+ey*math.cos(rot)))
    d.polygon(pts,fill=(226,190,80,255))
    # gold plus badge bottom-right overlapping ring
    px_,py_=cx+int(S*0.235),cy+int(S*0.235); br=int(S*0.115)
    d.ellipse([px_-br,py_-br,px_+br,py_+br],fill=(24,3,9,255),outline=(212,175,55,255),width=int(S*0.012))
    arm=int(S*0.062); th=int(S*0.021)
    d.rounded_rectangle([px_-arm,py_-th,px_+arm,py_+th],radius=th,fill=(240,205,105,255))
    d.rounded_rectangle([px_-th,py_-arm,px_+th,py_+arm],radius=th,fill=(240,205,105,255))
    return img.resize((1024,1024),Image.LANCZOS)
import os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
icon_dir=os.path.join(root,'HongGuo/Assets.xcassets/AppIcon.appiconset')
make().save(os.path.join(icon_dir,'icon-1024.png'))
make(dark=True).save(os.path.join(icon_dir,'icon-1024-dark.png'))
print('done')
