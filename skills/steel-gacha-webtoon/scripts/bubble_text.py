#!/usr/bin/env python3
"""받은 그림에서 말풍선(또는 종이·화이트보드) 안 글자만 지우고 새 글자를 쓴다.

그림은 좋은데 대사만 바꾸고 싶을 때 Gemini로 다시 그리지 않고 고친다(15화 5·7·8컷에서 씀).
말풍선 안의 흰 영역을 씨앗 점에서 채워 찾고, 그 안에 갇힌 글자만 지우므로 테두리와 바깥 그림은 그대로 남는다.
글꼴은 Pretendard ExtraBold(말풍선) / Bold·SemiBold(종이). `npm pack pretendard@1.3.9`로 받아 FONT_DIR에 둔다.

사용 예 (파이썬에서):
    from bubble_text import *
    im = Image.open("in.webp").convert("RGB")
    im = wipe_bubble(im, (140, 470))            # 말풍선 안 흰 점 하나
    im = text(im, (258, 540), ["둘 다 중요하니까", "곱해 볼게요."], F("ExtraBold", 50))
    im.save("out.png")
글자 크기는 같은 그림의 다른 말풍선 글자 높이에 맞춘다(1024px 폭에서 48~53).
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT_DIR = os.environ.get("PRETENDARD_DIR", "fonts/package/dist/public/static/")


def F(weight, size):
    return ImageFont.truetype(os.path.join(FONT_DIR, "Pretendard-%s.otf" % weight), size)

def text(im,center,lines,font,fill=(25,25,25),gap=1.22,align='center',left=None):
    d=ImageDraw.Draw(im); cx,cy=center
    h=font.size*gap; y=cy-h*len(lines)/2
    for l in lines:
        w=d.textlength(l,font=font)
        x = left if align=='left' else cx-w/2
        d.text((x,y+(h-font.size)/2-font.size*0.12),l,font=font,fill=fill)
        y+=h
    return im

def dilate(m, r):
    out = m.copy()
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy <= r * r:
                out |= np.roll(np.roll(m, dy, 0), dx, 1)
    return out

def wipe_bubble(im, seed, fill=None):
    """말풍선 안(seed가 있는 흰 영역)에 갇힌 글자만 지운다. 테두리와 바깥은 그대로."""
    from PIL import ImageDraw as D
    a = np.asarray(im).astype(int)
    dark = a.sum(2) < 330
    m = Image.fromarray(np.where(dark, 0, 255).astype('uint8')).copy()
    D.floodfill(m, seed, 128)
    I = np.asarray(m) == 128          # 말풍선 안 흰 부분
    M = Image.fromarray(np.where(I, 0, 255).astype('uint8')).copy()
    D.floodfill(M, (0, 0), 50)        # 바깥 + 테두리
    holes = np.asarray(M) == 255      # 안에 갇힌 것 = 글자
    if fill is None:
        fill = np.median(a[I], axis=0).astype(int)
    off = np.abs(a - fill).sum(2) > 6
    zone = holes | (dilate(holes, 3) & I) | (dilate(holes, 10) & I & off)
    b = a.copy(); b[zone] = fill
    return Image.fromarray(b.astype('uint8'))
