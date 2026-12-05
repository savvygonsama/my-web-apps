#!/usr/bin/env python3
"""알스 전용 참고 패널 2장과 14화 참고 보드를 만든다.

- assets/kit/ALS_SNOOTY.jpg : 새침 표정 기준(옆눈질 반쯤 감은 눈 + 한쪽 입꼬리, 흥 하고 눈 감기)
- assets/kit/ALS_AFTER_FURNACE.jpg : 가열로를 나온 뒤(시트의 AFTER HEATING) 모습
- assets/kit/REF_BOARD_ALS_MART_SSIAL_DOGEUM_PO.jpg : 위 화풍 기준판 + 시트 격자 + 위 두 패널

사용: python3 scripts/make_als_panels.py
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
K = ROOT / "assets" / "kit"
N = ROOT / "assets" / "new-cast"
FB = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf"
INK = (43, 47, 54)
BG = (246, 241, 229)
F = ImageFont.truetype(FB, 40)
F2 = ImageFont.truetype(FB, 25)
F3 = ImageFont.truetype(FB, 30)

als = Image.open(N / "s00-als.webp").convert("RGB")


def face(bust_box, plate_box, kind, tilt):
    """시트의 상반신 칸을 잘라 얼굴판을 지우고 새 표정을 4배로 그린 뒤 줄인다."""
    S = 4
    b = als.crop(bust_box)
    big = b.resize((b.width * S, b.height * S), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    x0, y0, x1, y1 = [(v - o) * S for v, o in zip(plate_box, (bust_box[0], bust_box[1]) * 2)]
    plate = big.getpixel(((x0 + x1) // 2, y0 + 6 * S))
    # 얼굴판 테두리는 두고 안쪽의 눈·입(어두운 픽셀)만 지운다
    import numpy as np
    a = np.asarray(big).copy()
    # 눈·입이 있는 가운데 영역만: 얼굴판 색과 다른 픽셀(선과 그 번진 가장자리)을 얼굴판 색으로
    pw, ph = x1 - x0, y1 - y0
    reg = a[int(y0 + ph * 0.18):int(y1 - ph * 0.12), int(x0 + pw * 0.14):int(x1 - pw * 0.14)]
    reg[np.abs(reg.astype(int) - plate).sum(2) > 18] = plate
    big = Image.fromarray(a)
    d = ImageDraw.Draw(big)
    cx = (x0 + x1) / 2
    ey = y0 + (y1 - y0) * 0.47
    gap = (x1 - x0) * 0.21
    w = 3.2 * S  # 선 굵기
    if kind == "snooty":
        # 반쯤 감은 눈: 위가 평평하게 잘린 검은 반원, 눈동자는 옆(오른쪽)으로 흘김
        for sx in (-1, 1):
            ex = cx + sx * gap
            r = 7.5 * S
            d.chord([ex - r + 2 * S, ey - r, ex + r + 2 * S, ey + r], 0, 180, fill=INK)
            d.line([ex - r - 2 * S, ey, ex + r + 4 * S, ey - 1.5 * S], fill=INK, width=int(w))
        # 한쪽 입꼬리만 올라간 작은 미소
        my = ey + (y1 - y0) * 0.27
        d.line([cx - 9 * S, my + 1 * S, cx + 3 * S, my + 1 * S], fill=INK, width=int(w))
        d.arc([cx - 4 * S, my - 9 * S, cx + 12 * S, my + 1.5 * S], 20, 100, fill=INK, width=int(w))
    else:  # hmph: 눈을 감고 고개를 듦
        for sx in (-1, 1):
            ex = cx + sx * gap
            d.line([ex - 8 * S, ey - 1 * S * sx, ex + 8 * S, ey + 1 * S * sx], fill=INK, width=int(w))
        my = ey + (y1 - y0) * 0.27
        d.arc([cx - 6 * S, my - 7 * S, cx + 6 * S, my + 1 * S], 20, 160, fill=INK, width=int(w))
    out = big.resize(b.size, Image.LANCZOS)
    return out.rotate(tilt, resample=Image.BICUBIC, fillcolor=BG)


# 상반신: 은색 POUTING 칸 / 청동 CONFIDENT 칸
SIL = ((612, 480, 884, 735), (676, 537, 819, 619))
BRZ = ((906, 480, 1179, 735), (967, 537, 1110, 619))
items = [
    (face(*SIL, "snooty", 7), "SNOOTY (default)"),
    (face(*SIL, "hmph", 10), "HMPH (chin up)"),
    (face(*BRZ, "snooty", 7), "SNOOTY, after furnace"),
]
s = 1.45
panel = Image.new("RGB", (1200, 800), BG)
d = ImageDraw.Draw(panel)
t = "ALS  -  SNOOTY FACE (its signature)"
d.text(((1200 - d.textlength(t, font=F)) / 2, 26), t, font=F, fill=INK)
col = 1200 // 3
for i, (im, lab) in enumerate(items):
    im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
    x = i * col + (col - im.width) // 2
    panel.paste(im, (x, 100))
    d.text((i * col + (col - d.textlength(lab, font=F3)) / 2, 100 + im.height + 8), lab, font=F3, fill=INK)
y = 100 + int(255 * s) + 62
for k, line in enumerate([
    "Chin tilted up, head turned a little away, eyes half-lidded glancing sideways,",
    "one mouth corner up. Light and cool, never angry, never sad. No eyebrows.",
    "Signature pose: one mitten brushing dust off its own shoulder, other on the hip.",
]):
    d.text(((1200 - d.textlength(line, font=F2)) / 2, y + k * 34), line, font=F2, fill=INK)
panel.save(K / "ALS_SNOOTY.jpg", quality=90)

# 가열 후 패널
hot = als.crop((885, 70, 1200, 398))
fc = als.crop((892, 468, 1200, 722))
s = 1.6
h1 = hot.resize((int(hot.width * s), int(hot.height * s)), Image.LANCZOS)
h2 = fc.resize((int(fc.width * s), int(fc.height * s)), Image.LANCZOS)
p2 = Image.new("RGB", (1200, 800), BG)
d = ImageDraw.Draw(p2)
t = "ALS  -  AFTER THE FURNACE"
d.text(((1200 - d.textlength(t, font=F)) / 2, 28), t, font=F, fill=INK)
p2.paste(h1, (90, 95))
p2.paste(h2, (1200 - 90 - h2.width, 95 + (h1.height - h2.height) // 2))
y = 95 + h1.height + 18
for k, line in enumerate([
    "Same character after 900°C: suit and helmet dark bronze, seams copper orange.",
    "Lanyard purple, ID card white, face plate light, hexagon badge white with dark bar.",
]):
    d.text(((1200 - d.textlength(line, font=F2)) / 2, y + k * 34), line, font=F2, fill=INK)
p2.save(K / "ALS_AFTER_FURNACE.jpg", quality=90)

# 14화 참고 보드
top = Image.open(K / "REF_BOARD_SSIAL_DOGEUM_PO.jpg").convert("RGB").crop((0, 0, 1536, 790))
W = 2400
top = top.resize((W, int(790 * W / 1536)), Image.LANCZOS)
cells = [K / "04_sheet_SSIAL.jpg", K / "05_sheet_DOGEUM.jpg", K / "03_sheet_PO.jpg",
         N / "s00-mart.webp", N / "s00-als.webp", K / "ALS_SNOOTY.jpg", K / "ALS_AFTER_FURNACE.jpg"]
rows = (len(cells) + 1) // 2
out = Image.new("RGB", (W, top.height + 20 + rows * 800), (248, 246, 238))
out.paste(top, (0, 0))
for i, f in enumerate(cells):
    im = Image.open(f).convert("RGB").resize((1200, 800), Image.LANCZOS)
    out.paste(im, ((i % 2) * 1200, top.height + 20 + (i // 2) * 800))
out.save(K / "REF_BOARD_ALS_MART_SSIAL_DOGEUM_PO.jpg", quality=88)
print(out.size)
