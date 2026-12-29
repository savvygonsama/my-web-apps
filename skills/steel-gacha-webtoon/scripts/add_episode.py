#!/usr/bin/env python3
"""스틸가챠s 웹툰 한 화를 steel-grade-gacha 앱에 올린다.

하는 일
  1. 컷 그림을 순서대로 webtoon/epNN-1.webp ... 로 저장 (폭 1000px 이하, WebP)
  2. 목록용 썸네일 webtoon/th-epNN.webp 생성
  3. src/app_tpl.html 의 TOON 목록 맨 끝에 화 정보를 추가 (이미 있으면 --replace 일 때만 교체)
  4. sw.js 캐시 버전을 하나 올림
  5. src/build.sh 로 index.html 을 다시 만듦

쓰는 법
  python3 add_episode.py --app /path/to/steel-grade-gacha --ep 4 --title "우산" \
      컷1.png 컷2.png ... 컷8.png
  특별편: --ep 대신 --special 1  (목록에는 '특별편', 파일은 sp01-1.webp …)
  외전:   --ep 대신 --side 18     (목록에는 '18화 외전', 파일은 ex18-1.webp …)
          id가 ep로 시작하지 않아 '지금까지 N화' 수에는 들어가지 않는다. 다른 화처럼 목록 맨 끝에 붙인다
          (앱의 NEW 표시가 '맨 끝 = 최신'을 전제로 하므로 중간에 끼워 넣지 않는다).
  선택: --date 2026.10.28 (기본 오늘) --thumb 6 (썸네일로 쓸 컷 번호, 기본 2)
        --thumb-y 0.85 --thumb-x 0.5 --thumb-w 0.5 (썸네일 자리 조정: 세로·가로 중심, 가로 폭 비율. 기본 0.5, 0.5, 0.8)
        --replace (같은 화를 다시 올릴 때) --no-build
"""
import argparse, datetime, json, re, subprocess, sys
from pathlib import Path

from PIL import Image

MAX_W = 1000


def save_webp(src, dst):
    im = Image.open(src).convert("RGB")
    if im.width > MAX_W:
        im = im.resize((MAX_W, round(im.height * MAX_W / im.width)), Image.LANCZOS)
    im.save(dst, "WEBP", quality=82, method=6)
    return im.size


def save_thumb(src, dst, cy=0.5, wr=0.8, cx=0.5):
    # 목록 칸(76x64)에 맞춰 잘라 낸다. cy·cx=잘라 낼 칸의 세로·가로 중심(0~1), wr=가로 폭 비율
    im = Image.open(src).convert("RGB")
    w, h = im.size
    cw = int(w * wr)
    ch = int(cw * 64 / 76)
    x0 = min(max(0, int(w * cx - cw / 2)), w - cw)
    y0 = min(max(0, int(h * cy - ch / 2)), h - ch)
    im.crop((x0, y0, x0 + cw, y0 + ch)).resize((240, round(240 * 64 / 76)), Image.LANCZOS) \
      .save(dst, "WEBP", quality=80)


def entry_js(ep_id, no, title, date, note, pages):
    q = lambda s: json.dumps(s, ensure_ascii=False)
    lines = [f'  {{ id: {q(ep_id)}, no: {q(no)}, title: {q(title)}, date: {q(date)}, thumb: {q("webtoon/th-" + ep_id + ".webp")},']
    if note:
        lines.append(f"    note: {q(note)},")
    lines.append("    pages: [")
    lines.append(",\n".join(f'      {{ img: {q(p)}, w: {w}, h: {h} }}' for p, w, h in pages))
    lines.append("    ] }")
    return "\n".join(lines)


def find_entry(s, ep_id):
    """TOON 안에서 id가 ep_id인 항목의 [시작, 끝) 위치. 없으면 None."""
    m = re.search(r'\n  \{ id: "' + re.escape(ep_id) + r'"', s)
    if not m:
        return None
    start = m.start() + 1
    ends = [i for i in (s.find("\n  { id:", start), s.find("\n];", start)) if i != -1]
    end = min(ends)
    if s[end - 1] == ",":  # 뒤에 다른 화가 이어지면 쉼표는 남긴다
        end -= 1
    return start, end


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", required=True, help="steel-grade-gacha 저장소 경로")
    ap.add_argument("--ep", type=int, default=None)
    ap.add_argument("--special", type=int, default=None, help="특별편 번호(1부터). --ep 대신")
    ap.add_argument("--side", type=int, default=None, help="외전: 몇 화의 외전인지. --ep 대신")
    ap.add_argument("--title", required=True)
    ap.add_argument("--note", default="", help="화 끝 각주. 쓰지 않는다(사용자 결정), 예전 호환용")
    ap.add_argument("--date", default=datetime.date.today().strftime("%Y.%m.%d"))
    ap.add_argument("--thumb", type=int, default=None)
    ap.add_argument("--thumb-y", type=float, default=0.5, help="썸네일 세로 중심 0~1 (주인공이 컷 아래쪽이면 0.8 정도)")
    ap.add_argument("--thumb-x", type=float, default=0.5, help="썸네일 가로 중심 0~1 (주인공이 오른쪽이면 0.65 정도)")
    ap.add_argument("--thumb-w", type=float, default=0.8, help="썸네일 가로 폭 비율 (작게 그려진 캐릭터는 0.5 정도로 당겨 잡기)")
    ap.add_argument("--replace", action="store_true")
    ap.add_argument("--no-build", action="store_true")
    ap.add_argument("images", nargs="+")
    a = ap.parse_args()

    app = Path(a.app)
    tpl = app / "src" / "app_tpl.html"
    sw = app / "sw.js"
    outdir = app / "webtoon"
    if not tpl.exists() or not sw.exists():
        sys.exit("!! 앱 저장소가 아닙니다: " + str(app))
    if a.thumb is None:
        a.thumb = min(2, len(a.images))
    if not (1 <= a.thumb <= len(a.images)):
        sys.exit("!! --thumb 는 1~컷 수 사이")

    if sum(x is not None for x in (a.ep, a.special, a.side)) != 1:
        sys.exit("!! --ep, --special, --side 중 하나만 주세요")
    if a.side:
        ep_id = f"ex{a.side:02d}"
        no = f"{a.side}화 외전"
    elif a.special:
        ep_id = f"sp{a.special:02d}"
        no = "특별편" if a.special == 1 else f"특별편 {a.special}"
    else:
        ep_id = f"ep{a.ep:02d}"
        no = f"{a.ep}화"
    s = tpl.read_text(encoding="utf-8")
    if "var TOON = [" not in s:
        sys.exit("!! app_tpl.html 에 TOON 목록이 없습니다")
    old = find_entry(s, ep_id)
    if old and not a.replace:
        sys.exit(f"!! {ep_id} 가 이미 있습니다. 다시 올리려면 --replace")

    outdir.mkdir(exist_ok=True)
    for f in outdir.glob(f"{ep_id}-*.webp"):  # 컷 수가 줄었을 때 남는 파일 정리
        f.unlink()
    pages = []
    for i, src in enumerate(a.images, 1):
        rel = f"webtoon/{ep_id}-{i}.webp"
        w, h = save_webp(src, app / rel)
        pages.append((rel, w, h))
    save_thumb(a.images[a.thumb - 1], outdir / f"th-{ep_id}.webp", a.thumb_y, a.thumb_w, a.thumb_x)

    block = entry_js(ep_id, no, a.title, a.date, a.note, pages)
    if old:
        s = s[:old[0]] + block + s[old[1]:]
    else:
        t0 = s.index("var TOON = [")
        close = s.index("\n];", t0)
        s = s[:close] + ",\n" + block + s[close:]
    tpl.write_text(s, encoding="utf-8")

    v = sw.read_text(encoding="utf-8")
    m = re.search(r"steel-grade-gacha-v(\d+)", v)
    if m:
        nv = int(m.group(1)) + 1
        sw.write_text(v.replace(m.group(0), f"steel-grade-gacha-v{nv}"), encoding="utf-8")
        print(f"sw 캐시: v{m.group(1)} -> v{nv}")

    print(f"{ep_id} 「{a.title}」 {len(pages)}컷 저장")
    if not a.no_build:
        subprocess.run(["bash", str(app / "src" / "build.sh")], check=True)


if __name__ == "__main__":
    main()
