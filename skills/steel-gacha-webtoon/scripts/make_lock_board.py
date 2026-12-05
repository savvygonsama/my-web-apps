#!/usr/bin/env python3
"""LOCK 보드(키 비교 + 엠블럼 확대)를 캐릭터 시트에서 잘라 만든다.

Gemini에 화마다 참고 보드와 함께 두 번째 첨부로 넣는다.
캐릭터 키를 같은 배율로 나란히 세우고, 가슴 엠블럼을 크게 보여 줘서
키·비율·엠블럼이 컷마다 바뀌는 문제를 막는다.

사용: python3 scripts/make_lock_board.py [출력 경로]
기본 출력: assets/kit/LOCK_BOARD.jpg
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
KIT = ROOT / "assets" / "kit"
NEW = ROOT / "assets" / "new-cast"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else KIT / "LOCK_BOARD.jpg"

# (이름, 시트, 엠블럼 중심 x, y) — 시트를 1200x800으로 맞춘 좌표. 앞모습(FRONT)은 왼쪽 위 칸.
CAST = [
    ("PO", KIT / "03_sheet_PO.jpg", (172, 300)),
    ("SSIAL", KIT / "04_sheet_SSIAL.jpg", (165, 300)),
    ("DOGEUM", KIT / "05_sheet_DOGEUM.jpg", (175, 300)),
    ("EG", KIT / "06_sheet_EG.jpg", None),
    ("TARAE", KIT / "07_sheet_TARAE.jpg", (190, 292)),
    ("MART", NEW / "s00-mart.webp", (190, 270)),
    ("ALS", NEW / "s00-als.webp", NEW / "emblem-als.png"),  # 엠블럼은 가열 후 칸에서 잘라 은색으로 바꾼 것
]

FONT_DIRS = [Path("/usr/share/fonts/opentype/inter")]


def font(size):
    for d in FONT_DIRS:
        f = d / "Inter-ExtraBold.otf"
        if f.exists():
            return ImageFont.truetype(str(f), size)
    return ImageFont.load_default()


BG = (248, 246, 238)
INK = (43, 47, 54)
GUIDE = (200, 120, 110)

sheets = {n: Image.open(p).convert("RGB").resize((1200, 800), Image.LANCZOS) for n, p, _ in CAST}

# 앞모습 잘라 내기: 칸 (0,70)-(300,400) 안에서 배경과 다른 픽셀의 경계 상자
fronts = {}
for n, _, _ in CAST:
    im = sheets[n]
    a = np.asarray(im).astype(int)
    bg = a[5, 5]
    reg = a[70:400, 0:300]
    ys, xs = np.where(np.abs(reg - bg).sum(2) > 60)
    box = (xs.min() - 6, ys.min() + 70 - 6, xs.max() + 6, ys.max() + 70 + 2)
    c = np.asarray(im.crop(box)).copy()
    near = np.abs(c.astype(int) - bg).sum(2) < 30
    c[near] = BG  # 시트마다 다른 바탕색을 보드 바탕색으로
    fronts[n] = Image.fromarray(c)

S = 1.3  # 모든 캐릭터 같은 배율
W, PAD = 2100, 40
col = (W - 2 * PAD) // len(CAST)
maxh = max(int(f.height * S) for f in fronts.values())
base = 120 + maxh  # 발바닥 기준선
H = base + 70 + 60 + 300 + 80
board = Image.new("RGB", (W, H), BG)
d = ImageDraw.Draw(board)
d.text((PAD, 30), "PROPORTION & EMBLEM LOCK  -  same scale, feet on one line. Copy these heights and emblems exactly.", font=font(30), fill=INK)

tops = {}
for i, (n, _, _) in enumerate(CAST):
    f = fronts[n].resize((int(fronts[n].width * S), int(fronts[n].height * S)), Image.LANCZOS)
    x = PAD + i * col + (col - f.width) // 2
    y = base - f.height
    tops[n] = y
    board.paste(f, (x, y))
    tw = d.textlength(n, font=font(34))
    d.text((PAD + i * col + (col - tw) / 2, base + 18), n, font=font(34), fill=INK)


def dashed(y, label):
    for x in range(PAD, W - PAD, 24):
        d.line([(x, y), (x + 12, y)], fill=GUIDE, width=3)
    d.rectangle([PAD, y - 30, PAD + d.textlength(label, font=font(20)) + 8, y - 4], fill=BG)
    d.text((PAD + 4, y - 28), label, font=font(20), fill=GUIDE)


dashed(base, "FEET")


# 엠블럼 확대
y0 = base + 80
d.text((PAD, y0), "CHEST EMBLEMS (never change the shape, symbol or colors; size = about 1/3 of the chest width)", font=font(26), fill=INK)
y1 = y0 + 50
ems = [(n, c) for n, _, c in CAST if c]
# 같은 캐릭터의 다른 모습(가열 후 알스)도 엠블럼 확대에 넣는다: (표시 이름, 시트 이름, 중심)
EXTRA = [("ALS hot", "ALS", (995, 262))]
for label, n, c in EXTRA:
    sheets[label] = sheets[n]
    ems.append((label, c))
ew = 200
gap = (W - 2 * PAD - ew * (len(ems) + 1)) // len(ems)
for i, (n, c) in enumerate(ems):
    if isinstance(c, Path):
        e = Image.open(c).convert("RGB").resize((ew, ew), Image.LANCZOS)
    else:
        cx, cy = c
        e = sheets[n].crop((cx - 40, cy - 40, cx + 40, cy + 40)).resize((ew, ew), Image.LANCZOS)
    x = PAD + i * (ew + gap)
    board.paste(e, (x, y1))
    d.rectangle([x, y1, x + ew, y1 + ew], outline=INK, width=3)
    tw = d.textlength(n, font=font(28))
    d.text((x + (ew - tw) / 2, y1 + ew + 10), n, font=font(28), fill=INK)
x = PAD + len(ems) * (ew + gap)
d.text((x, y1 + 70), "EG: NO emblem.", font=font(26), fill=INK)
d.text((x, y1 + 110), "Body split", font=font(26), fill=INK)
d.text((x, y1 + 150), "TEAL | GREY.", font=font(26), fill=INK)

board = board.crop((0, 0, W, y1 + ew + 60))
board.save(OUT, quality=90)
print({n: round((base - t) / S) for n, t in tops.items()})
print(OUT, board.size)
