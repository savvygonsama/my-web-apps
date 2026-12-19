#!/usr/bin/env python3
"""Make character sheets with the Korean name and a one-line intro.

The top title pill "PO" becomes "PO (포오)". A strip with one intro line
("material · intro") is added under the sheet.

usage: make_named_sheets.py OUT_DIR
Fonts: Pretendard OTF in $PRETENDARD_DIR (Bold, ExtraBold, Medium).
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "assets")
FONT_DIR = os.environ.get("PRETENDARD_DIR", "fonts/package/dist/public/static/")
INK = (34, 34, 34)
GREY = (110, 110, 110)

# (source, out name, english, korean, material, intro)
SHEETS = [
    ("kit/03_sheet_PO.jpg", "1_PO", "PO", "포오", "산세강판",
     "차 밑을 묵묵히 받치는, 무심한 듯 따뜻한 성격. 피클을 좋아하고 퇴근이 낙."),
    ("kit/04_sheet_SSIAL.jpg", "2_SSIAL", "SSIAL", "씨알", "냉연강판",
     "외판 표면과 숫자에 집착하는 깐깐이. 티끌 하나도 그냥 못 넘긴다."),
    ("kit/05_sheet_DOGEUM.jpg", "3_DOGEUM", "DOGEUM", "도금이", "합금화도금강판",
     "웬만한 건 먼저 맞아 주는 느긋한 보호자. 입버릇은 '~잖아~'."),
    ("kit/06_sheet_EG.jpg", "4_EG", "EG", "이지", "편면도금강판",
     "한쪽은 청록, 한쪽은 회색. 웃으면서 선을 딱 긋는 해요체."),
    ("kit/07_sheet_TARAE.jpg", "5_TARAE", "TARAE", "타래", "선재",
     "'~해도 돼?' 묻고는 대답 전에 벌써 하고 있는 순둥이."),
    ("new-cast/s00-mart.webp", "6_MART", "MART", "마트", "마르텐사이트강 1470M",
     "각 잡히고 예의 바르지만 허리가 안 굽는 신입. 취미는 마트 장보기."),
    ("new-cast/s00-als.webp", "7_ALS", "ALS", "알스", "Al-Si 핫프레스포밍강 1470H",
     "알루미늄 '옷'이 자랑인 유럽 유학파 멋쟁이 신입."),
    ("kit/SHEET_ALS_SILVER.jpg", "7b_ALS_SILVER", "ALS", "알스", "Al-Si 핫프레스포밍강 1470H",
     "알루미늄 '옷'이 자랑인 유럽 유학파 멋쟁이 신입."),
    ("new-cast/s00-hukkeun.webp", "8_HUKKEUNI", "HUKKEUNI", "후끈이", "핫프레스포밍강 PHS",
     "늘 졸린 신입. 가열로만 다녀오면 눈이 번쩍."),
]


def font(weight, size):
    return ImageFont.truetype(os.path.join(FONT_DIR, "Pretendard-%s.otf" % weight), size)


def title_band(im):
    """Rows and columns of the top title (dashes + pill)."""
    a = np.asarray(im.convert("L")).astype(int) < 90
    rows = np.where(a[:, 300:900].sum(1) > 0)[0]
    top = r = rows[0]
    while a[r + 1, 300:900].sum() > 0:
        r += 1
    cols = np.where(a[top:r + 1].sum(0) > 0)[0]
    return top, r, cols.min(), cols.max()


def redo_title(im, eng, kor):
    W = im.width
    top, bot, x0, x1 = title_band(im)
    bg = im.getpixel((10, 10))
    d = ImageDraw.Draw(im)
    d.rectangle([x0 - 6, top - 4, x1 + 6, bot + 4], fill=bg)
    h = bot - top
    cy = (top + bot) / 2
    f_en = font("ExtraBold", int(h * 0.62))
    f_ko = font("Bold", int(h * 0.50))
    t_en, t_ko = eng + " ", "(" + kor + ")"
    w_en, w_ko = d.textlength(t_en, font=f_en), d.textlength(t_ko, font=f_ko)
    tw = w_en + w_ko
    pw = tw + h * 1.1
    px0, px1 = W / 2 - pw / 2, W / 2 + pw / 2
    d.rounded_rectangle([px0, top, px1, bot], radius=h / 2, fill=bg, outline=INK, width=3)
    tx = W / 2 - tw / 2
    d.text((tx, cy), t_en, font=f_en, fill=INK, anchor="lm")
    d.text((tx + w_en, cy), t_ko, font=f_ko, fill=INK, anchor="lm")
    dash = h * 0.75
    gap = h * 0.35
    for s in (-1, 1):
        a = (px0 - gap) if s < 0 else (px1 + gap)
        b = a + s * dash
        d.line([min(a, b), cy, max(a, b), cy], fill=INK, width=3)


def add_intro(im, material, intro):
    W, H = im.size
    bg = im.getpixel((10, 10))
    strip = 104
    out = Image.new("RGB", (W, H + strip), bg)
    out.paste(im, (0, 0))
    d = ImageDraw.Draw(out)
    d.line([48, H + 10, W - 48, H + 10], fill=(190, 186, 176), width=2)
    size = 30
    while True:
        f_m, f_i = font("Bold", size), font("Medium", size)
        t_m, t_s = material, "  ·  "
        wm, ws, wi = (d.textlength(t_m, font=f_m), d.textlength(t_s, font=f_m),
                      d.textlength(intro, font=f_i))
        if wm + ws + wi <= W - 80 or size <= 20:
            break
        size -= 1
    x = W / 2 - (wm + ws + wi) / 2
    cy = H + 10 + (strip - 10) / 2
    d.text((x, cy), t_m, font=f_m, fill=GREY, anchor="lm")
    d.text((x + wm, cy), t_s, font=f_m, fill=GREY, anchor="lm")
    d.text((x + wm + ws, cy), intro, font=f_i, fill=INK, anchor="lm")
    return out


def main(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for src, name, eng, kor, material, intro in SHEETS:
        im = Image.open(os.path.join(KIT, src)).convert("RGB")
        redo_title(im, eng, kor)
        out = add_intro(im, material, intro)
        out.save(os.path.join(out_dir, name + ".jpg"), quality=92)
        print(name, out.size)


if __name__ == "__main__":
    main(sys.argv[1])
