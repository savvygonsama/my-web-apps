#!/usr/bin/env python3
"""20화 「모드 체인지」용 패널: 도금이 GA 모드(평소) / GI 모드(광택 스팽글 + 쿨한 얼굴).

사용: python3 scripts/make_gi_panel.py assets/kit/DOGEUM_GI_MODE.jpg
시트 05_sheet_DOGEUM.jpg의 정면 그림을 가져와 몸 색(따뜻한 회색)을 스팽글 무늬로 바꾸고 얼굴만 다시 그린다.
"""
import sys, glob
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "kit" / "05_sheet_DOGEUM.jpg"
out_path = sys.argv[1]
S = 2  # 2배로 키워서 그린다

fig = Image.open(SRC).convert("RGB").crop((60, 60, 300, 410))
fig = fig.resize((fig.width * S, fig.height * S), Image.LANCZOS)
ga = fig.copy()
a = np.asarray(fig).astype(int)
H, W = a.shape[:2]

# 몸(따뜻한 회색) 마스크
body = (abs(a[..., 0] - 185) < 18) & (abs(a[..., 1] - 178) < 18) & (abs(a[..., 2] - 168) < 18) & (a[..., 0] - a[..., 2] > 6)
# 엠블럼 줄무늬 같은 작은 조각은 빼고 큰 덩어리(몸·헬멧)만
_lab, _n = nd.label(body)
_sz = nd.sum(body, _lab, range(1, _n + 1))
body = np.isin(_lab, [i + 1 for i, v in enumerate(_sz) if v > 4000])

# 스팽글: 큰 결정 조각(보로노이) 3~4가지 은색 + 조각 경계 가는 선 + 몇 조각에 꽃잎 모양 가지
rng = np.random.default_rng(7)
n = 48
pts = np.c_[rng.uniform(0, W, n), rng.uniform(0, H, n)]
yy, xx = np.mgrid[0:H, 0:W]
d = (xx[..., None] - pts[:, 0]) ** 2 + (yy[..., None] - pts[:, 1]) ** 2
lab = d.argmin(-1)
dd = np.sort(d, -1)
edge = (np.sqrt(dd[..., 1]) - np.sqrt(dd[..., 0])) < 1.6
tones = np.array([(228, 233, 238), (200, 208, 216), (246, 248, 250), (182, 191, 201)])
cell_tone = rng.integers(0, 4, n)
tex = tones[cell_tone[lab]]
tex[edge] = (165, 173, 182)
out = a.copy()
out[body] = tex[body]
img = Image.fromarray(out.astype("uint8"))
dr = ImageDraw.Draw(img)

# 꽃잎 가지(덴드라이트) 몇 개: 중심에서 6갈래 짧은 선
for k in range(0, n, 6):
    cx, cy = pts[k]
    if not body[int(min(cy, H - 1)), int(min(cx, W - 1))]:
        continue
    for t in range(6):
        ang = t * np.pi / 3 + 0.3
        x2, y2 = cx + 16 * np.cos(ang), cy + 16 * np.sin(ang)
        dr.line([(cx, cy), (x2, y2)], fill=(250, 251, 252), width=2)
# 다시 몸 바깥으로 삐진 가지 지우기
o2 = np.asarray(img).astype(int)
o2[~body] = a[~body]
img = Image.fromarray(o2.astype("uint8"))
dr = ImageDraw.Draw(img)

# 광택 반짝 몇 개(흰 4각 별)
def glint(x, y, r):
    dr.polygon([(x, y - r), (x + r * 0.28, y - r * 0.28), (x + r, y), (x + r * 0.28, y + r * 0.28),
                (x, y + r), (x - r * 0.28, y + r * 0.28), (x - r, y), (x - r * 0.28, y - r * 0.28)],
               fill=(255, 255, 255), outline=(150, 158, 168))
for gx, gy, r in [(150, 70, 14), (330, 120, 11), (75, 470, 12), (395, 480, 10), (190, 620, 10), (260, 40, 9), (110, 210, 9)]:
    if body[gy, gx]:
        glint(gx, gy, r)

# 얼굴: 원래 눈·입 지우고 쿨한 얼굴(반쯤 내린 눈, 한쪽 눈썹만 올림, 일자 입)
light = np.asarray(ga).min(-1) > 200
flab, _ = nd.label(light)
plate = nd.binary_fill_holes(flab == flab[300, 235])
inner = nd.binary_erosion(plate, iterations=7)
fy, fx = np.where(inner)
FC = np.median(np.asarray(ga)[fy, fx], 0).astype(int)
o3 = np.asarray(img).astype(int); o3[inner] = FC
img = Image.fromarray(o3.astype("uint8")); dr = ImageDraw.Draw(img)
ink = (43, 47, 54)
for ex in (175, 285):  # 반쯤 감은 눈: 위는 일자 눈꺼풀, 아래 반달 눈동자
    dr.line([(ex - 22, 296), (ex + 22, 296)], fill=ink, width=6)
    dr.chord([ex - 11, 288, ex + 11, 310], 0, 180, fill=ink)
dr.line([(152, 274), (196, 274)], fill=ink, width=5)        # 보는 사람 왼쪽 눈썹: 수평
dr.line([(262, 270), (308, 256)], fill=ink, width=5)        # 오른쪽 눈썹: 올림
dr.line([(214, 334), (250, 334)], fill=ink, width=5)        # 일자 입

# 판 짜기
P = Image.new("RGB", (1200, 800), Image.open(SRC).convert("RGB").getpixel((70, 70)))
fontp = sorted(glob.glob("/root/.claude/plugins/synced/*/slide-library/docs/assets/fonts/*Bold*"))
f1 = ImageFont.truetype(fontp[0], 44) if fontp else ImageFont.load_default()
f2 = ImageFont.truetype(fontp[0], 26) if fontp else ImageFont.load_default()
pd = ImageDraw.Draw(P)
t = "DOGEUM - GA MODE / GI MODE"
pd.text((600, 50), t, font=f1, fill=ink, anchor="mm")
sc = 610 / ga.height
ga2 = ga.resize((int(ga.width * sc), 610), Image.LANCZOS); gi2 = img.resize(ga2.size, Image.LANCZOS)
P.paste(ga2, (300 - ga2.width // 2, 100))
P.paste(gi2, (900 - gi2.width // 2, 100))
pd.line([(600, 110), (600, 760)], fill=(200, 200, 200), width=2)
for x, s in [(300, "GA: matte warm grey, warm smile"), (900, "GI: glossy silver SPANGLE, cool face")]:
    pd.rounded_rectangle([x - 270, 732, x + 270, 778], 24, outline=ink, width=3, fill=(255, 255, 255))
    pd.text((x, 755), s, font=f2, fill=ink, anchor="mm")
P.save(out_path, quality=92)
print(out_path, P.size)
