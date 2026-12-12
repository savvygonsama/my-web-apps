# 화풍 고정

## 1~3화에서 본 흔들림과 원인

| 증상 | 어디서 | 원인 |
|---|---|---|
| 선 굵기·채도가 확 다름 | 2화 전체(굵고 진함) vs 1·3화(가늘고 연함) | **도구를 바꿈**(2화만 Gemini) |
| 한 화 안에서 마지막 컷만 톤이 다름 | 2화 7·8컷(회색 톤, 굵은 선, 칸 나눔) | 대화가 길어지며 앞 장면을 덜 참고, '위·아래 반쪽' 지시가 칸 나누기로 읽힘 |
| 화마다 색온도가 다름 | 2화 밤 고깃집 노란 조명, 3화 낮 견본실 | 장면마다 조명을 따로 지시 |
| 인물 크기·여백이 들쭉날쭉 | 3화 넓은 방에 작은 인물, 2화 꽉 찬 클로즈업 | 화면에서 인물이 차지하는 비율을 정하지 않음 |
| 캐릭터 디자인이 바뀜(타래 더듬이에 공, 반짝이 눈) | 4화 초안 | 프롬프트의 캐릭터 문장을 원본 피규어가 아니라 흐트러진 시안 그림을 보고 씀 |
| 시간이 갈수록 조금씩 달라짐 | 화마다 '직전 화 그림'을 화풍 기준으로 첨부 | **복사의 복사**: 기준이 매번 바뀌어 차이가 쌓임 |

## 고정 방법 (위에서부터 효과 큼)

1. **도구 하나로 고정**: ChatGPT. Gemini·다른 도구로 바꾸지 않는다.
2. **화풍 기준판(스타일 앵커) 한 장을 영구 고정**: 주연 다섯이 견본실에 나란히 선 그림 + 아래 색 견본 띠. 매 화 [0] 메시지에 **이 한 장과 캐릭터 시트만** 첨부한다. 직전 화 그림은 기준으로 쓰지 않는다.
3. **ChatGPT 프로젝트에 넣어 두기**: ChatGPT 왼쪽 메뉴의 '프로젝트'로 「스틸가챠s 작화」를 만들고, 프로젝트 지침에 아래 STYLE LOCK 문단을, 프로젝트 파일에 기준판·캐릭터 시트를 넣는다. 매 화 그 프로젝트 안에서 새 채팅을 연다. (메뉴 이름은 바뀔 수 있으니 사용자 화면 기준으로 안내)
4. **STYLE LOCK 문단을 글자 그대로 재사용**: 화마다 문장을 고치지 않는다. 바꿔야 하면 여기서 고치고 판 번호를 올린다.
5. **조명·배경을 고정**: 실내는 늘 '맑은 낮, 부드러운 자연광'. 밤 장면은 창밖만 어둡게 하고 인물 색은 그대로("characters keep their daytime colors").
6. **인물 크기 고정**: 기본 '허리 위 미디엄 숏, 인물이 화면 높이의 55~70%'. 넓은 장면은 그 장면에만 "wide shot"을 쓴다.
7. **한 화 = 한 채팅**, 장면 1이 마음에 들면 이후 메시지에 "Same style as scene 1" 한 줄을 붙인다.
8. **캐릭터 문장은 원본에서**: 피규어 사진(`steel-grade-gacha/src/img/`)과 캐릭터 시트만 보고 쓴다. 완성 컷을 보고 고치지 않는다.
9. **무대는 이야기에 맞게, 어색한 소품 금지**: 실내에 자동차를 들이는 식의 어색한 배치는 피하고, 차·코일·트럭이 나오면 야외 마당이나 출하동에서.
10. **검수 후 다시 그리기**: 받은 장면을 기준판 옆에 놓고 아래 체크리스트로 본다. 하나라도 어긋나면 그 장면만 다시.

## STYLE LOCK v1 (글자 그대로 붙여 넣기)
```
STYLE LOCK v1 (never change between scenes or episodes):
- Match the attached STYLE ANCHOR image exactly: same line weight, same colors, same character proportions, same face style.
- Simple 2D webtoon art. One uniform dark charcoal outline (#2B2F36), medium weight, the SAME weight on characters and background.
- Flat cel colors only: no gradients, no metallic shine, no texture, no 3D rendering. Only one soft flat oval shadow under the feet.
- Soft, slightly muted colors. Background lighter and less saturated than the characters. Calm daylight; no colored mood lighting on the characters.
- Chibi proportions about 2.2 heads tall, big head, mitten hands, stubby legs. Faces: dot eyes, short mouth line, light face plate #EEF0F2.
- Default camera: waist-up medium shot, characters fill about 55-70% of the image height. Simple background with at most 5 props.
- One single full-bleed portrait image (2:3, 1024x1536). Never a comic page with multiple panels, no panel borders.
- Clean white rounded speech bubbles with black Korean text. No logos, no brand names, no other text.
```

## 화풍 기준판 만들기 (한 번만)
새 채팅(또는 프로젝트)에서 주연 다섯 시트 + 가장 마음에 드는 완성 컷 1~2장(현재 권장: 3화 9컷 중 '다 같이 차 한잔' 컷)을 첨부하고 보낸다. 결과를 `style_anchor.png`로 저장해 두고 이후 매 화 첨부한다.
```
Create an image: a STYLE ANCHOR reference for my webtoon. Use the attached character sheets and match the attached finished panel's art style exactly.
Portrait 2:3. Daytime cozy steel sample room (light beige walls, wooden shelves with small flat steel sample plates and mini coils, a window with soft daylight).
The five main characters stand side by side, front-facing, full body, same scale, friendly neutral expressions, left to right: PO, SSIAL, DOGEUM, EG (teal half on the viewer's LEFT), TARAE.
At the bottom, a simple row of flat color swatch squares (no text): #BE473D, #2A6DA8, #7C5D91, #B9B2A8, #2A8F96, #A3A9B0, #5F646B, #C5CBD2, #EEF0F2, #2B2F36.
[STYLE LOCK v1 문단을 여기 붙인다]
No text, no labels.
```

## 검수 체크리스트 (장면마다)
- [ ] 선 굵기가 기준판과 같다(눈에 띄게 굵거나 가늘지 않다)
- [ ] 배경 색온도가 기준판과 같다(노랗거나 회색으로 쏠리지 않았다)
- [ ] 캐릭터 디자인이 시트와 같다(타래: 머리와 고리를 잇는 직선 지지대 둘, 공 없음, 점 눈. 이지: 청록이 보는 사람 왼쪽)
- [ ] 캐릭터가 섞이지 않았다(포오 볏·씨알 앞머리 볏·도금이 볏 없는 헬멧·이지 청록 왼쪽·타래 철사 몸)
- [ ] 한 장에 한 장면, 칸 나누기·테두리 없음
- [ ] 말풍선 글자가 맞다(틀리면 빈 말풍선으로 다시 → 직접 입력)
- [ ] 인물 크기가 앞 장면과 비슷하다

## 앱 쪽에서 맞추는 것
`scripts/add_episode.py`가 모든 컷을 같은 폭(1000px)·WebP로 맞춘다. 비율이 다른 컷이 섞여도 뷰어는 세로로 이어 보여 주지만, 가능하면 모든 컷을 2:3으로 받는다.

## Gemini 무료판으로 그릴 때 (8화부터)
- **기준 이미지 묶음**(앱 저장소에서 만든 PNG): 01 다섯 단체(`webtoon/s00-1`), 02 완성 컷 견본실(`webtoon/ep07-1`), 03~07 캐릭터 시트(`webtoon/s00-po`·`ssial`·`dogeum`·`eg`·`tarae`), 08 빈 2:3 캔버스. Gemini는 글보다 첨부 이미지를 더 강하게 따른다. 매 화 새 채팅 첫 메시지에 01·02와 그 화 등장 캐릭터 시트를 첨부하고, 3~4장마다 01을 다시 첨부한다.
- **Gem**: 「스틸가챠s 작화」 Gem의 지침에 STYLE LOCK G1과 캐릭터 문장을 넣는다(무료 계정에 Gem이 없으면 매 채팅 첫 메시지에 붙여 넣는다).
- **Gemini에서 잘 생기는 흔들림과 막는 문장**: 선이 굵어짐 → "lines thinner, like the anchor"; 채도·대비 상승 → "tone colors down to the anchor's soft muted colors"; 광택·그림자·3D → "flat cel colors only, remove all shading and shine"; 정사각형 → 08 빈 캔버스를 첨부하고 "draw on this 2:3 canvas"; 한글 깨짐 → 빈 말풍선으로 받고 글자는 따로 넣는다.
- **한 메시지에 한 장면**: 무료판은 한 번에 한 장이 기본이고 하루 생성 횟수 제한이 있다. 한 화를 하루에 다 못 뽑을 수 있으니 일정을 넉넉히 잡는다.
- **첫 보정 테스트**: 새 Gem에서 01을 첨부해 "포오와 씨알이 견본실에서 차를 마시는 한 장"을 먼저 그려 보고, 아래 체크리스트로 02와 나란히 비교한다. 맞을 때까지 고친 뒤 본편을 시작한다.

- **첫 보정 결과(2026-11-18)**: 배경·선 굵기·채도·말풍선·한글 모두 02와 거의 같음(채도 평균 차 약 5%, 2:3 비율, 848×1264). 어긋난 곳은 **씨알 눈썹이 빠져 순한 얼굴이 됨** 하나 → Gem의 씨알 문장에 "ALWAYS two short slanted eyebrows above the eyes, even when smiling"을 넣는다. 해상도가 1024보다 작게 나오므로 받을 때 원본 크기로 내려받는다. 눈썹 보강 문장으로 다시 그린 결과 씨알 눈썹이 들어가 **보정 통과**. Gemini 프롬프트는 [0] 시작 메시지(이 화 전용 규칙, 이미지 만들지 말 것) + 장면별 메시지(한 메시지 한 장면, 핵심 규칙을 매번 짧게 반복) 형식으로 준다.

- **8화 2컷 흔들림(2026-11-18)**: 선 굵기·명암은 기준과 같았지만 채도가 51 → 65로 오르고, 꽃·반짝이·볼터치가 스티커 같은 다른 그림체로 붙고, 이지 눈에 애니메이션 하이라이트가 생겼다. 원인은 프롬프트의 장식 지시("sparkle in the eye", "tiny flowers", "pink blush"). **Gemini에서는 장식 단어를 쓰지 않는다.** 격차는 말풍선 모양(구름/네모)과 배경 톤, 표정으로만 낸다. 눈은 늘 단색 점(이지 청록 쪽 눈은 청록 점, 하이라이트 없음). 색은 "same muted saturation as the anchor, teal stays a muted dark teal #2A8F96"을 장면마다 반복. 장면마다 02와 그 화 핵심 캐릭터 시트를 다시 첨부한다. 이지 얼굴 참고는 `webtoon/ep03-6`(09번 파일).

- **이지 옆모습은 글로 설명하지 말고 자세 그림을 붙인다(11화 준비 중, 2026-11-24)**: Gemini는 "오른쪽을 보면 청록만 보인다" 같은 방향 설명을 이해하지 못하고 비스듬한 정면으로 그렸다. 이지 시트의 옆면 두 그림을 잘라 만든 `12_EG_TEAL_side_pose`(청록, 오른쪽을 봄), `13_EG_GREY_side_pose`(회색, 왼쪽을 봄)를 해당 장면에 첨부하고 "copy this exact pose"로 지시한다. 그래도 안 되면 다른 반쪽을 문틀·기둥·선물 더미로 가리는 구도로 바꾼다. 숫자 풍선 같은 글자 소품은 순서가 뒤집히기 쉬워 꼭 필요할 때만 쓴다("20"이 "02"로 나옴).

- **첨부는 한두 장만 가능(사용자 용량 제한)** → 기준 그림을 **참고 보드 한 장**으로 합친다. 예: `REF_BOARD_EG_TARAE.jpg`(1536×2856, 약 500KB) = 위 줄(7화 1컷 화풍 기준 `ep07-1` · 3화 이지 정면 `ep03-6` · 다섯 단체 `s00-1`) + 이지 시트 `s00-eg` + 타래 시트 `s00-tarae`. 그 화에 나오는 캐릭터 시트로 매 화 새로 만든다. 장면마다 보드 + 잘 나온 앞 컷 하나(최대 두 장)를 첨부한다. 보드 속 글자·말풍선·이름표는 따라 쓰지 말라고 [0]에 적는다.

- **유아틱해짐(기가 스파 8컷판, 2026-11-28)**: 사용자 "그림체가 너무 유아틱". 기준판과 비교한 원인: 얼굴이 화면 절반을 채우는 큰 머리 클로즈업, 화면 40%를 덮는 큰 말풍선·큰 글씨, 목에 두른 흰 수건이 **아기 턱받이처럼** 보임, 땀방울·노란 강조선, 소품이 거의 없는 빈 배경, 굵은 선. 대책(A5): 머리는 화면 높이의 1/5 이하, 무릎 위나 전신으로 몸통·팔·조끼가 보이게, 화면 40% 이상을 소품 있는 방으로, 말풍선은 폭 절반 이하·글자 약 45px, 땀방울·강조선 금지(꼭 필요하면 한 컷에 하나), 수건은 선반·벤치 위에만, 선은 3px.

- **컷마다 엠블럼·키·비율이 바뀜(2026-12-05, 사용자)**: "가슴의 엠블렘이 자꾸 바뀌거나 지나치게 키가 커지거나 작아지거나 얼굴과 몸 비율이 안맞거나". 원인: 시트는 캐릭터마다 따로 있어 **서로의 키를 비교할 그림이 없었고**, 엠블럼은 시트 속에서 작아 Gemini가 대충 비슷한 무늬로 새로 그렸다. 비율은 "2.2 heads"라는 말 하나뿐이었다. 대책: **LOCK 보드**(`assets/kit/LOCK_BOARD.jpg`, `scripts/make_lock_board.py`로 만듦: 모든 캐릭터 앞모습을 같은 배율로 발을 한 줄에 맞춰 세우고, 엠블럼을 크게 잘라 보여 줌)를 **매 화 두 번째 첨부**로 고정하고, 아래 **STYLE LOCK G2**를 매 채팅 첫 메시지로 보낸다.

## 매 화 작화를 시작하는 법 (G2, 반드시 이 순서)
1. Gem 「스틸가챠s 작화」에서 **새 채팅**.
2. **첫 메시지 = 전제사항**: 첨부 2장(그 화 참고 보드 `REF_BOARD_*.jpg` + `LOCK_BOARD.jpg`) + 아래 STYLE LOCK G2 글 전체. 그림은 그리지 말고 "G2 OK"와 캐릭터별 엠블럼 한 줄씩만 답하게 한다. 답의 엠블럼 설명이 틀리면 바로잡고 나서 넘어간다.
3. **두 번째 메시지 = 그 화 장면 프롬프트** (`prompts/` 파일).
4. 장면을 이어 받을 때는 `next` 대신 **`next — G2 check: emblems, heights and head-to-body ratio exactly as the LOCK BOARD.`** 을 보낸다.
5. 한 장이라도 엠블럼·키·비율이 어긋나면 그 장면만: **`Redraw scene N. G2 broken: <어긋난 것>. Copy the LOCK BOARD exactly.`**
6. 4장쯤마다 또는 흔들리기 시작하면 LOCK 보드를 다시 첨부한다.
- 캐릭터 추가 기록: 마트(2026-12-05), 알스(2026-12-05: R3 키는 마트와 같음, R5 육각형 + 굵은 가로 막대 하나, R6 은색 슈트·보라 솔기. 가열로를 나온 뒤에는 시트의 AFTER HEATING 판(짙은 청동색 + 구리색 솔기)으로 그린다는 사용자 결정. LOCK 보드에 'ALS hot' 엠블럼 확대, 참고 보드에 `ALS_AFTER_FURNACE.jpg` 패널. R4에 기본 표정 새침 추가, 참고 보드에 `ALS_SNOOTY.jpg` 패널, 사용자 요청 2026-12-05. 2026-12-06 반눈·한쪽 입꼬리(SNOOTY)가 거만해 보인다고 해서 귀여운 새침 PRIM(점눈 옆보기 + 'ㅅ' 입)으로 바꾸고 팔은 단순하게). 알스 엠블럼 확대는 시트의 가열 후 칸을 잘라 바탕을 은색으로 바꾼 `assets/new-cast/emblem-als.png`.
- Claude는 화마다 프롬프트를 줄 때 **[1] G2 전제사항 메시지 → [2] 장면 프롬프트** 두 덩어리로 준다. [1]을 빼먹지 않는다. 새 캐릭터가 나오면 G2의 R3(키)·R5(엠블럼)에 줄을 더하고 `make_lock_board.py`의 CAST에 넣어 LOCK 보드를 다시 만든다.

- **G2 첫 결과(13화, 2026-12-05)**: 10장 모두 엠블럼(포오·씨알·도금이 육각형·마트)과 키, 머리·몸 비율이 고르게 나왔다. 마트 눈썹 인사(웃으며 감은 눈 + 일자 눈썹)도 한 번에 맞음. 남은 약점은 장면 연출(8컷 코너가 안 보임, 10컷 씨알이 놀람 대신 화난 얼굴) 정도. 주의: Gemini에서 기능 칩이 켜져 있거나 그림을 구글 드라이브에서 첨부하면 "Google Drive 도구를 못 쓴다"며 그리지 않는다 → 칩 해제, 그림은 기기에서 업로드.

### STYLE LOCK G2 (전제사항, 글자 그대로 붙여 넣기. G1을 대신한다)
```
STYLE LOCK G2 — the drawing rules of my webtoon "스틸가챠s". Read them now and keep them for EVERY image in this chat. Do NOT draw anything for this message. Reply only "G2 OK" and then one short line per character describing its chest emblem, so I can check you understood.

ATTACHMENTS (they are the law; if my words and the images disagree, follow the images)
1. REFERENCE BOARD: STYLE ANCHOR pages on top, character sheets below.
2. LOCK BOARD: every character at the SAME SCALE with the feet on one line, and big close-ups of every chest emblem.

R1. SAME ARTIST: every image looks like the next page drawn by the same artist as the STYLE ANCHOR pages. One thin uniform charcoal outline (#2B2F36, about 3 px on a 1024 px wide image), flat cel colors, soft muted saturation. No gradients, no shine, no 3D, no texture, no glow.

R2. BODY PROPORTION (LOCKED, every character, every image):
 - Total height about 2.2 heads. The head (helmet included, crest not included) is about 45% of the whole height, the torso about 30%, the legs about 25%.
 - The head is about as wide as the torso. Never a small head on a long body, never a huge head on a tiny body.
 - Short stubby legs, round mitten hands without fingers, boots exactly as on the sheets.
 - Never stretch a character taller or thinner, never squash it shorter. No long legs, no necks, no adult bodies, no baby bodies.

R3. RELATIVE HEIGHT (copy the LOCK BOARD line-up): PO, SSIAL, DOGEUM and EG are the same height from feet to top of head. The top of TARAE's head ring is level with the tip of PO's crest. MART and ALS are the tallest and exactly the same height as each other: the tops of their helmets are slightly above the tip of PO's crest. When characters stand on the same floor their feet are on one line and these heights stay true in every image. A character further away is smaller only because of distance.

R4. FACES: the face plate keeps the same shape and size on the head as on the sheet (PO, SSIAL, DOGEUM, ALS: big rounded face plate; MART: rectangle with cut corners; EG: split face). Eyes are small solid black dots or short lines like the sheets. SSIAL always has two short slanted eyebrows. MART always has two thick STRAIGHT eyebrows. PO, DOGEUM, EG, TARAE and ALS have no eyebrows. ALS's DEFAULT face is PRIM (copy the panel "ALS - PRIM FACE"): head turned a little away, chin slightly up, normal small round dot eyes glancing aside, a tiny pouty mouth like a small "^". Cute and a bit aloof, NEVER arrogant: never half-lidded eyes, never a smirk. ALS's arms stay simple like the sheet (relaxed at the sides or one mitten on the hip), never a mitten on the chest or shoulder.

R5. CHEST EMBLEMS (LOCKED — copy the LOCK BOARD close-ups, never invent a new symbol):
 - PO: round badge with a white ring on the red vest; inside split vertically, left half dark charcoal with two thin crack lines, right half silver, a white droplet in the center.
 - SSIAL: round badge with a white ring on the blue vest; inside four light grey circles (two on top, two at the bottom) and one white horizontal bar across the middle.
 - DOGEUM: a HEXAGON (points left and right), not a circle, on the purple vest; filled with three light grey horizontal stripes separated by two dark lines.
 - TARAE: a small round bronze disc with a dark spiral, on the front of its coil body at belly height.
 - EG: NO emblem. The whole body is split down the middle: muted teal on the viewer's left, grey on the right.
 - MART: round light grey badge with a dark ring, NO vest; inside two rows of three dark dots separated by one horizontal bar. Below it, at belly level, a white ID card "1470M" on a blue lanyard.
 - ALS: a flat light grey HEXAGON badge with ONE thick dark horizontal bar in the middle (not three stripes like DOGEUM), NO vest. Below it, at belly level, a white ID card "1470H" on a PURPLE lanyard.
 - Every emblem: centered on the chest, about one third of the chest width. Never bigger, never smaller, never moved, never swapped between characters.
 - The emblem and the ID card do NOT have to show in every image. Choose the natural pose first: when a character turns sideways or away, is carried on someone's back, hugs, bows, sits behind a table or overlaps another character, its emblem and ID card may be partly or fully hidden. Whenever an emblem IS visible, it matches its close-up exactly.

R6. VESTS: PO red, SSIAL blue, DOGEUM purple — sleeveless, V collar, V-pointed hem. EG, TARAE, MART and ALS never wear a vest. ALS wears a smooth light silver suit with thin purple seam lines (around the face opening, over the helmet top, at the wrists, waist and ankles). Only when I say ALS is AFTER THE FURNACE, ALS becomes the sheet's AFTER HEATING version: the same shape, suit and helmet flat dark bronze (#5A4E4B), every seam line copper orange (#C9733A), lanyard still purple, ID card still white, face plate still light, hexagon badge white with the dark bar (the "ALS hot" close-up on the LOCK BOARD).

R7. CAMERA AND ROOM: medium-wide, knees-up or full body. One head is at most one fifth of the image height. At least 40% of every image is the room with real props. No giant close-up faces unless I ask for one.

R8. CLEAN: no sweat drops, no emphasis lines, no motion lines, no sparkles, no blush, no anime eyes, no towels on bodies, no extra characters, no logos, no brands.

R9. FORMAT: one single full-bleed portrait image per scene, 2:3 (1024 x 1536). No panels, no borders, no captions unless I ask.

R10. TEXT: only the exact Korean text I give, in clean white oval bubbles, each bubble at most half the image width. If you cannot write it exactly, leave the bubble empty.

R11. CHECK BEFORE EVERY IMAGE: compare with the LOCK BOARD — (a) each emblem that is visible matches its close-up (a hidden emblem is fine), (b) the heights match the line-up, (c) the head-to-body ratio matches, (d) the line weight matches the STYLE ANCHOR. If one check fails, fix it before showing the image.
```

### STYLE LOCK G1 (옛 판. G2로 대신함)
Gem 「스틸가챠s 작화」의 지침도 G2로 바꾼다. 이때 G2의 첫 문단("Read them now … Reply only …")은 빼고 R1~R11만 넣고, Gem 파일 첨부가 되면 LOCK 보드도 넣어 둔다. 그래도 매 채팅 첫 메시지 G2 전제사항은 그대로 보낸다.
```
STYLE LOCK G1 — apply to EVERY image in this webtoon.
1. REFERENCE FIRST: the attached STYLE ANCHOR images are the absolute standard. Copy their line weight, colors, proportions, face style and amount of detail exactly. If my words and the anchor disagree, follow the anchor.
2. LINES: one uniform, thin-to-medium dark charcoal outline (#2B2F36), about 4 px wide on a 1024 px image, the SAME weight on characters and background. NOT thick, NOT bold marker lines, no brush-pressure variation, no sketchy or double lines.
3. COLOR: flat cel colors only, soft and slightly muted, close to pastel. Do NOT raise saturation or contrast. No gradients, no gloss, no metallic shine, no highlights, no rim light, no airbrush, no texture or grain, no 3D rendering. The only shadow is one soft flat oval under the feet.
4. PALETTE (keep exactly): PO vest #BE473D, SSIAL vest #2A6DA8, DOGEUM vest #7C5D91, DOGEUM body #B9B2A8, EG teal #2A8F96, EG grey #A3A9B0, TARAE wire #5F646B, silver body #C5CBD2, face plate #EEF0F2, outline #2B2F36.
5. LIGHT: calm daylight. Background lighter and less saturated than the characters. No colored mood lighting on the characters; at night only the window gets dark.
6. PROPORTIONS: chibi about 2.2 heads tall, big head, mitten hands with no fingers, stubby legs. Faces: small solid black dot eyes, one short simple mouth line, light face plate. No realistic anatomy, no detailed shiny anime eyes.
7. CAMERA: default waist-up medium shot, characters fill 55-70% of the image height. Simple background with at most 5 props.
8. FORMAT: ONE single full-bleed PORTRAIT image, ratio 2:3 (1024x1536). Never square, never landscape, never several panels, no borders, no frames, no captions, no signature.
9. TEXT: clean white speech bubbles with black text only where I give it. No other text, logos or brand names. If you cannot write the Korean text exactly, leave the bubble EMPTY instead of writing wrong letters.
10. CHARACTERS: never redesign; copy the attached character sheets; never mix features between characters. All characters are genderless; refer to them only by name.
11. CONSISTENCY: every image must look like the next page of the same webtoon as the anchor, drawn by the same artist on the same day.
```

## 같은 사물이 여러 장면에 나올 때 (4화 우산에서 배운 것)
- **형태를 번호 매긴 문장으로 [0]에 못 박는다**: 손잡이 하나, 살 정확히 4개(좌 2·우 2), 천 없음, 머리는 꼭대기 한가운데. "LOCKED, IDENTICAL IN EVERY SCENE"을 대문자로 쓴다.
- **정의 장면을 하나 정한다**: 그 사물만 크게, 정면, 전신으로 그리는 장면(4화는 4컷). 이후 장면은 "copy it exactly from scene N"으로 그 장면을 가리킨다.
- **8장을 한 번에 요청**해도 되지만, 한 장씩만 나오면 "next scene" 문장으로 이어 가고, 정의 장면이 어긋나면 그 장면부터 다시 그린다.
- 결과: 4화 우산 4·5·7·8컷의 모양이 일치했다(화풍 기준판 + 캐릭터 시트 첨부, 비 장면 색 고정 문단 포함).

## 작화 붕괴 막기 (2026-12-12 「부서 이동」 검수, 사용자 "앞으로 이런 작화 붕괴가 일어나지 않도록")
받은 그림에서 되풀이된 붕괴 세 가지와 규칙. `rules-gpt.md`에 C2 고침, R17~R19, R11 (e)~(h)로 넣었다.
1. **씨알 볏이 납작하게 누움**(3·9컷): 옛 C2 문구 "LOW side-swept crest like a swoop of bangs"가 머리카락·앞머리처럼 읽혀 볏이 이마에 눕는다. → 볏은 머리 위로 **서 있는 작은 둥근 지느러미**(머리 높이의 약 1/4), 끝이 옆·살짝 위로 말림. 눕거나 이마로 처지거나 머리카락처럼 그리지 않는다. 프롬프트에 'bangs', 'hair', 'low' 같은 말을 쓰지 않는다.
2. **팔이 너무 길다 + 등에 엠블럼**(7컷): 창문에 손을 대려고 팔이 늘어남, 뒤에서 본 조끼에 엠블럼. → 팔은 시트처럼 짧은 통팔, 내리면 손이 조끼 밑단(엉덩이)까지. 멀리 있는 걸 만질 땐 팔을 늘이지 말고 다가간다. 엠블럼은 **조끼 앞에만**, 뒷모습은 민무늬 조끼.
3. **옆모습에서 팔이 둘 이상**(1컷 이지, 그전에도 반복): 옆모습 시트의 내린 팔 + 앞으로 내미는 팔을 둘 다 그린다. → 옆·3/4 모습은 **가까운 팔 하나만**. 먼 팔은 몸 뒤에 숨고, 두 손으로 같은 걸 들 때만 손끝이 살짝. 내미는 팔이 곧 그 팔이다. 그리기 전에 팔 개수를 센다(R11 e).
- 장면 프롬프트를 쓸 때: 옆모습·뒷모습·손을 뻗는 동작이 있는 컷에는 "only the near arm", "short arms, steps close", "plain vest back"을 그 장면 줄에도 한 번 더 적는다. 씨알이 나오면 "crest stands up like the sheet".

