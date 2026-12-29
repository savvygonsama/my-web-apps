"""공장 배경의 차가운 회청색(벽·바닥·천장)을 따뜻한 크림·베이지로 바꾼다. 19화에서 처음 씀.

  python3 warm_grade.py 원본1.jpg 원본2.jpg ... --out 출력폴더
  → 출력폴더/warm_1.jpg, warm_2.jpg ... (넘긴 순서대로 번호)

- 채도가 낮은 파란 기 픽셀(색상 215±30°, 채도 0.04~0.32, 밝기 0.45 이상)만 색상 38°로 옮긴다.
  창문·대차 같은 진한 파랑(채도 0.32 이상)과 캐릭터 조끼는 그대로.
- 캐릭터 보호: 파랑/빨강 조끼를 찾아 그 주변 상자 안에 통째로 들어가는 밝은 덩어리(회색 몸, 흰 위생복)는 건드리지 않는다.
- 필요: numpy, pillow, scipy (pip install scipy)
"""
import argparse, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def rgb2hsv(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx = a.max(-1); mn = a.min(-1); d = mx - mn
    h = np.zeros_like(mx); m = d > 1e-6
    rr = (mx == r) & m; gg = (mx == g) & m & ~rr; bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6; h[gg] = ((b - r)[gg] / d[gg]) + 2; h[bb] = ((r - g)[bb] / d[bb]) + 4
    return h * 60, np.where(mx > 0, d / np.maximum(mx, 1e-6), 0), mx


def hsv2rgb(h, s, v):
    c = v * s; x = c * (1 - np.abs((h / 60) % 2 - 1)); m = v - c
    z = np.zeros_like(h); k = (h // 60).astype(int) % 6
    rs = [(c, x, z), (x, c, z), (z, c, x), (z, x, c), (x, z, c), (c, z, x)]
    out = np.zeros(h.shape + (3,))
    for i, (R, G, B) in enumerate(rs):
        sel = k == i; out[sel] = np.stack([R[sel], G[sel], B[sel]], -1)
    return out + m[..., None]


def warm(src, dst):
    a = np.asarray(Image.open(src).convert("RGB")).astype(float) / 255
    H, W = a.shape[:2]
    h, s, v = rgb2hsv(a)
    wh = np.clip(1 - np.abs(h - 215) / 30, 0, 1)
    ws = np.clip((s - 0.04) / 0.05, 0, 1) * np.clip((0.32 - s) / 0.04, 0, 1)
    wv = np.clip((v - 0.45) / 0.1, 0, 1)
    w = nd.gaussian_filter(wh * ws * wv, 1.2)
    # 조끼(파랑·빨강)로 캐릭터 자리 상자 잡기
    boxes = []
    blue = (np.abs(h - 215) < 14) & (s > 0.55) & (v > 0.4)
    red = ((h < 15) | (h > 345)) & (s > 0.5) & (v > 0.5)
    for m in (blue, red):
        lab, _ = nd.label(m)
        for sl in nd.find_objects(lab):
            y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
            if (y1 - y0) * (x1 - x0) < 600:
                continue
            bh, bw = y1 - y0, x1 - x0
            boxes.append((max(0, int(x0 - 0.5 * bw)), max(0, int(y0 - 1.7 * bh)),
                          min(W, int(x1 + 0.5 * bw)), min(H, int(y1 + 1.0 * bh))))
    lum = a.mean(-1)
    lab, _ = nd.label(lum > 0.42)
    prot = np.zeros((H, W), bool)
    for i, sl in enumerate(nd.find_objects(lab), 1):
        y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
        for X0, Y0, X1, Y1 in boxes:
            if x0 > X0 and x1 < X1 and y0 > Y0 and y1 < Y1:
                prot[sl] |= lab[sl] == i
                break
    prot = nd.binary_dilation(prot, iterations=2)
    w = np.where(prot, 0, w)[..., None]
    out = a * (1 - w) + hsv2rgb(np.full_like(h, 38.0), np.clip(s * 0.85 + 0.03, 0, 1), np.clip(v * 1.03 + 0.03, 0, 1)) * w
    Image.fromarray((np.clip(out, 0, 1) * 255).astype("uint8")).save(dst, quality=93)
    print(os.path.basename(src), "->", dst, f"(캐릭터 상자 {len(boxes)}개)")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("images", nargs="+")
    ap.add_argument("--out", required=True)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for i, f in enumerate(a.images, 1):
        warm(f, os.path.join(a.out, f"warm_{i}.jpg"))
