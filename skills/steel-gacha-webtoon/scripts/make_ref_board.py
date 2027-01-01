#!/usr/bin/env python3
"""화마다 Gemini에 넣을 참고 보드 한 장을 만든다.

위: 화풍 기준판 두 장 + 주연 다섯(REF_BOARD_SSIAL_DOGEUM_PO.jpg의 윗줄),
아래: 넘겨준 시트·패널을 1200x800 칸으로 두 줄씩.

사용: python3 scripts/make_ref_board.py 출력.jpg 시트1 시트2 ...
예:   python3 scripts/make_ref_board.py assets/kit/REF_BOARD_EP15.jpg \\
        assets/kit/04_sheet_SSIAL.jpg assets/kit/05_sheet_DOGEUM.jpg ...
"""
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
K = ROOT / "assets" / "kit"
out_path, cells = sys.argv[1], sys.argv[2:]
top = Image.open(K / "REF_BOARD_SSIAL_DOGEUM_PO.jpg").convert("RGB").crop((0, 0, 1536, 790))
W = 2400
top = top.resize((W, int(790 * W / 1536)), Image.LANCZOS)
rows = (len(cells) + 1) // 2
out = Image.new("RGB", (W, top.height + 20 + rows * 800), (248, 246, 238))
out.paste(top, (0, 0))
for i, f in enumerate(cells):
    im = Image.open(f).convert("RGB").resize((1200, 800), Image.LANCZOS)
    out.paste(im, ((i % 2) * 1200, top.height + 20 + (i // 2) * 800))
out.save(out_path, quality=88)
print(out_path, out.size)
