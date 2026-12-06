# 인사발령 ① 「강도 순」(가제) 한 번에 요청판 (10컷, 2026-12-05)

- **먼저 G2 전제사항**(`style-lock.md`)을 첨부 2장과 함께 보내고 "G2 OK"를 받은 뒤 아래를 보낸다.
- 첨부: `assets/kit/REF_BOARD_EP15_INSA.jpg`(위: 화풍 기준판, 아래: 씨알·도금이 / 포오·이지 / 마트·알스 / 알스 새침 패널. `scripts/make_ref_board.py`로 만듦) + `assets/kit/LOCK_BOARD.jpg`.
- 콘티는 `episodes.md` 15 후보 행. 사용자가 "프롬프트 주세요"로 진행(2026-12-05). 확인 대기였던 세 가지는 이렇게 정함:
  - 4컷 고객사 사람은 **화면에 안 나온다**(A8 등장인물 추가 금지). 탁자 건너편 빈 의자 끝과 찻잔만 보이고, 마트·도금이가 화면 밖을 향해 인사. 대사가 비어 보이지 않게 마트 "…죄송합니다."를 넣음.
  - 7컷 고객사는 **전화 목소리**(전화기에서 나오는 뾰족한 말풍선).
  - 독자가 곱셈을 따라오게 8컷에 **화이트보드 숫자**(씨알 270 × 40 / 포오 440 × 30 / 마트 1470 × 6)를 넣음(13화 "설명 부족" 교훈). 결과는 9컷 발령표로만 보여 준다.
- 알스는 이번 화 내내 은색(가열로 장면 없음), 대사 없이 새침 연기(2컷 PRIM, 6컷 HMPH). 이지는 인사 담당이라 클립보드.
- **2026-12-06 고침(사용자: 알스 표정이 너무 거만, 알스 팔이 이상, 설명이 짧아 무슨 말인지 모름, 도금이 허리 숙이는 장면이 이상)**:
  - 받은 그림 중 1·3·9·10컷은 그대로, **5·7·8컷은 Claude가 글자만 고침**(5컷 씨알 "센 만큼 안 굽혀지네! / 이번엔 연신율 순!", 7컷 전화 "범퍼 빔은 / 부장님만큼 / 센 걸로요!" + 씨알 "늘어나는 만큼 / 약한데…!", 8컷 이지 "잘 굽고, / 잘 버텨야죠! / 둘을 곱해 볼게요." + 화이트보드에 계산 결과).
  - 7컷 고침 이유(2026-12-06, 사용자: "연신율만으로는 부장이 안 된다는 게 납득이 안 돼"): 처음 "나는 270이라 범퍼는 무리야!"는 '부장 = 제일 센 소재'라는 연결이 안 보였다. 고객이 "부장님만큼 센 걸로"라고 부장을 제일 센 것으로 여기는 말을 하게 하고, 씨알 대사를 5컷 "센 만큼 안 굽혀지네!"와 짝이 되는 "늘어나는 만큼 약한데…!"로 맞췄다. 8컷 이지는 4컷(굽히기)과 7컷(버티기) 두 실패를 묶어 "잘 굽고, 잘 버텨야죠!". 고친 방법은 `scripts/bubble_text.py`(말풍선 안 글자만 지우고 Pretendard ExtraBold로 다시 씀). 화이트보드는 세 줄에 결과까지(씨알 270 × 40 = 10,800 / 포오 440 × 30 = 13,200 / 마트 1470 × 6 = 8,820).
  - **2·4·6컷은 다시 그림**: 알스 B5a를 PRIM(귀여운 새침)으로, 팔은 단순하게, 도금이 인사는 B8(45도, 몸 모양 유지), 2컷 대사에 숫자("1470 신입 둘이 부장?!" / "…440인 난 대리네."), 6컷 마트 "넵. 저는 6%입니다."
  - 다시 그리기 묶음은 `insa-1-redraw.txt`로 뽑아 준다(아래 PART A~E + 2·4·6컷만).
- 숫자(대표값 가정): 270 × 40 = 10,800 / 440 × 30 = 13,200 / 1470 × 6 = 8,820 → 포오 1위.

```
Create 10 SEPARATE images for one episode of an ongoing Korean webtoon, one image per scene, in order from scene 1 to scene 10. Each image is ONE single full-bleed portrait image, ratio 2:3 (1024 x 1536). Never combine scenes into one image, never draw a comic page with multiple panels, no borders. If you can only make one image per reply, make scene 1 and wait; I will type "next" with a G2 check for each following scene. Every rule below applies to EVERY image. Never improvise anything I did not ask for.

PART A — ART STYLE (identical in every image)
A1. The first attachment, the REFERENCE BOARD, is the absolute standard. TOP ROW, left and middle: two STYLE ANCHOR pages. Copy their line weight, flat colors, body proportions, face size, bubble size and amount of background detail exactly. TOP ROW, right: the five main characters together. BELOW: a grid of character sheets, each with its name on top: SSIAL and DOGEUM, then PO and EG, then MART and ALS, and last the panel "ALS - PRIM FACE". Copy designs only: NEVER copy any text, speech bubbles, labels, flames, sparkles, oil bottles, brushes, towels or the rooms from the board. Never use the "no vest" version of PO. Never use ALS's dark AFTER HEATING version in this episode. The second attachment, the LOCK BOARD, fixes every character's height, head-to-body ratio and chest emblem: follow it in every image (STYLE LOCK G2). If anything I write conflicts with the boards, follow the boards.
A2. OUTLINES: one single uniform dark charcoal line (#2B2F36), thin-to-medium, about 3 px on a 1024 px wide image, exactly as thin as the STYLE ANCHOR pages, on everything. NOT thick, NOT bold marker lines, no sketchy or double lines.
A3. COLORING: flat cel fill only. NO gradients, NO soft shading, NO highlights or shine, NO texture, NO 3D look, NO glow, NO light rays, NO smoke, NO steam. The only shadow: one soft flat oval under each character's feet.
A4. SATURATION: soft and slightly muted, exactly like the STYLE ANCHOR pages. Never boost saturation or contrast.
A5. NOT A TODDLER PICTURE BOOK:
 - One head is at most ONE FIFTH of the image height. Never giant heads, never a face filling half the image.
 - Characters are shown knees-up or full-body with the whole torso and both arms visible. Never cropped at the chin or chest.
 - At least 40% of every image is the room itself, with real details.
 - Eyes are SMALL solid black dots like the sheets. No big round eyes, no open pink mouths, no tongues.
 - NO sweat drops, NO emphasis lines, NO motion lines, NO sparkles, NO hearts, NO dizzy spirals.
A6. CHARACTER BODIES: chibi about 2.2 heads tall like the sheets, round mitten hands without fingers, short stubby legs, small dot eyes, one short simple mouth line, light face plate (#EEF0F2). No anime eyes, no eyelashes, no blush, no nose.
A7. TEXT: only inside the speech bubbles I specify, plus the few signs and labels I specify word for word, in clean bold black sans-serif letters, spelled exactly as given. No other text anywhere. No logos, no brands, no labels on bottles or cans. If you cannot write the Korean exactly, leave it empty.
A8. NEVER ADD: no extra characters, no staff, no customers, no visitors, no animals. Only the characters I name in each scene. Nobody else, not even a silhouette.
A9. SAFETY: nobody is ever hurt.

PART B — CHARACTERS (copy the sheets and the LOCK BOARD, never redesign, all genderless; heights and proportions exactly as STYLE LOCK G2)
B1. SSIAL: light silver-grey body (#C5CBD2), a LOW side-swept crest like a swoop of bangs, light face plate. ALWAYS two short slanted eyebrows above the dot eyes. Blue vest (#2A6DA8) with its round emblem exactly as on the LOCK BOARD (four light grey circles and one white bar).
B2. DOGEUM: warm grey body (#B9B2A8), a smooth round dome helmet with NO crest and a raised headband rim, relaxed lowered eyelids, wide easy smile. Purple vest (#7C5D91) with its HEXAGON emblem exactly as on the LOCK BOARD (three light grey stripes), never round.
B3. PO: light silver-grey body (#C5CBD2), ONE tall teardrop-shaped crest whose tip curls backward, sleepy half-closed eyes, flat mouth, always deadpan, no eyebrows. Red vest (#BE473D) with its round emblem exactly as on the LOCK BOARD (left half dark charcoal, right half silver, white droplet).
B4. MART: dark steel navy faceted body and helmet (#4A5A72 / #5E6E86), rectangular face plate, TWO THICK STRAIGHT eyebrows, NO vest, round emblem with two rows of three dark dots and one bar, blue lanyard with a white ID card "1470M" at belly level. Always perfectly upright, never bends at the waist.
B4b. EG (the HR clerk in this episode): NO vest, NO emblem. The whole body and head are split down the exact middle: flat TEAL (#2A8F96) and flat matte GREY (#A3A9B0); in the front view the TEAL half is on the viewer's LEFT. A light face plate across both halves; the eye on the teal side is a small teal oval, the eye on the grey side a small dark charcoal oval, a small polite smile, no eyebrows. A small binder clip on top of the head, a small round fuel-cap shape on the TEAL-side shoulder. Same height as PO. In this episode EG holds a plain light brown CLIPBOARD and smiles brightly (the sheet's WORK MODE face, teal side toward the viewer).
B5. ALS: a smooth round light silver suit and round dome helmet (#C5CBD2, one flat tone, no shine) with THIN PURPLE SEAM LINES (#7C5D91): one around the face opening, one over the top of the helmet, and at the wrists, waist and ankles. Big round light face plate, small dot eyes, NO eyebrows. NO VEST, no cape, no scarf. Chest: a flat light grey HEXAGON badge with ONE thick dark horizontal bar, exactly as on the LOCK BOARD. A PURPLE lanyard with a white ID card at belly level reading exactly "1470H". Same height as MART.
B5a. ALS's PERSONALITY = PRIM (LOCKED: cute and a bit aloof, NEVER arrogant): ALS's default face is the PRIM face (copy the panel "ALS - PRIM FACE"): head turned a little away, chin slightly up, normal small round dot eyes glancing aside, a tiny pouty mouth like a small "^". The other face is HMPH (same panel): eyes calmly closed as two small curves, the same tiny "^" mouth, chin up. NEVER half-lidded eyes, NEVER a smirk, never looking down at anyone, never a wide grin, never a cheerful wave, never a front-facing symmetrical stance (that is MART). ARMS stay simple exactly like the sheet: both arms relaxed at the sides, or one mitten on the hip. Never a mitten on its chest or shoulder, never bent, twisted or extra-long arms.
B6. ALS IS SILVER IN THIS WHOLE EPISODE: there is no furnace in this episode, so ALS always wears the light silver suit with purple seams. Never the dark bronze version.
B7. MART's EYEBROW BOW (scene 4, LOCKED, copy the sheet's EYEBROW BOW cell): the body stays perfectly straight, NOT bent at all; only the face bows: eyes closed as two happy upward curves, the two thick eyebrows stay STRAIGHT and LEVEL and move down a little, a small smile. Never tilted or drooping eyebrows.
B8. DOGEUM's BOW (scene 4, LOCKED): seen from the side, DOGEUM bows politely: its upper body and head lean forward about 45 degrees from the hips, both mittens together in front of its belly, eyes closed, gentle smile, the face still visible in side view. Head, body and legs keep exactly their normal shapes and sizes: never folded in half, the head never upside down or tucked under the body, the legs never stretched, the vest and its hexagon emblem still visible.

PART C — SETS
C1. OFFICE (daytime): light beige wall (#F3E6D3), light wood desks with plain monitors (blank screens), a potted plant, a window with daylight, light grey floor. On the wall a cork NOTICE BOARD; what is pinned on it is given in each scene, word for word. By the window one slightly bigger desk with a small desk nameplate reading exactly "부장" and a plain grey desk phone.
C2. CUSTOMER MEETING ROOM: a plain, tidy meeting room, light grey wall, a long light wood table, plain grey chairs, a window with daylight, a potted plant. On the door glass a small sign reading exactly "고객사 회의실". The customer is NOT shown: at the right edge of the image only the end of an empty chair and one teacup on the table, as if the customer sits just outside the picture.
C3. WHITEBOARD: a plain white whiteboard on a stand in the office (C1), with three lines written in neat black marker, exactly:
"씨알  270 × 40 = 10,800"
"포오  440 × 30 = 13,200"
"마트  1470 × 6 = 8,820"
No other writing on it.

PART D — SPEECH BUBBLES
D1. Clean white oval bubbles, thin black outline, bold black text. Each bubble at most HALF the image width, letters about 45 px tall. A long line may break into two lines. Never giant bubbles.
D2. Bubbles sit in the upper third of the image and never cover a face. With two bubbles, the first speaker's bubble is HIGHER and the second is clearly LOWER.

PART E — CAMERA
E1. Medium-wide shot at eye level, knees-up or full-body, the room visible around the characters (see A5). Characters fill 50-65% of the image height together with their bodies, not with giant heads. Sitting characters at the table are shown from the waist up with the table and room visible.

SCENES

Scene 1 of 10. SET: OFFICE (C1).
EG (left) pins one white paper onto the NOTICE BOARD with one mitten, holding its clipboard in the other, bright WORK MODE smile (B4b). The paper reads exactly, big: "직급은 강도 순!". SSIAL (right) has just walked in and stops, eyebrows raised, curious.
Bubble from EG (higher, left): "올해부터 직급은 강도 순이에요!"
Bubble from SSIAL (lower, right): "인장강도 높은 순?!"

Scene 2 of 10. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board one big white paper, clearly readable, exactly four lines:
"발령"
"부장  마트 · 알스"
"대리  포오"
"사원  씨알 · 도금이"
SSIAL (left) points at the paper, shocked, eyebrows raised high. MART stands perfectly upright and symmetrical, calm. ALS stands a little turned with the PRIM face, both arms relaxed at its sides (B5a), no bubble. PO (right) stands deadpan, glancing at the paper. Left to right: SSIAL, MART, ALS, PO.
Bubble from SSIAL (higher, left): "1470 신입 둘이 부장?!"
Bubble from PO (lower, right): "…440인 난 대리네."

Scene 3 of 10. SET: OFFICE (C1), at the "부장" desk.
MART sits perfectly upright at the bigger desk with the nameplate "부장". SSIAL (left), standing, holds out a plain folder to MART with both mittens, eyebrows up, a little mischievous smile.
Bubble from SSIAL (higher, left): "부장님, 첫 업무! 고객사 사과 방문!"
Bubble from MART (lower, right): "…넵."

Scene 4 of 10. SET: CUSTOMER MEETING ROOM (C2), the door sign "고객사 회의실" visible.
MART (left) and DOGEUM (right of MART) stand side by side on the near side of the table, both facing right toward the unseen customer, in a 3/4 side view. MART does the EYEBROW BOW (B7): body perfectly straight, only the face bows. DOGEUM does the polite 45-degree bow (B8). The customer is NOT shown (C2), only the empty chair end and the teacup at the right edge.
Bubble from MART (higher, left): "…죄송합니다."
Bubble from DOGEUM (lower, right): "내가 대신 숙여 줄게~"

Scene 5 of 10. SET: OFFICE (C1).
SSIAL (left) raises one mitten like making a proposal, eyebrows slanted with determination. EG (right) holds its clipboard to its chest, bright WORK MODE smile (B4b), nodding.
Bubble from SSIAL (higher, left): "센 만큼 안 굽혀지네! 이번엔 연신율 순!"
Bubble from EG (lower, right): "잘 늘어나는 순이요? 좋아요!"

Scene 6 of 10. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board a NEW big white paper, clearly readable, exactly four lines:
"발령"
"부장  씨알 · 도금이"
"대리  포오"
"사원  마트 · 알스"
SSIAL (left) stands proud with one mitten raised in a fist, eyebrows up, big confident smile. ALS (middle, behind) turns its head away with the HMPH face, chin up, both arms relaxed at its sides (B5a), no bubble. MART (right) stands perfectly upright and calm, straight eyebrows.
Bubble from SSIAL (higher, left): "연신율 40%! 내가 부장!"
Bubble from MART (lower, right): "넵. 저는 6%입니다."

Scene 7 of 10. SET: OFFICE (C1), at the "부장" desk by the window.
SSIAL sits at the bigger desk with the nameplate "부장", holding the desk phone handset to its head, shocked, eyebrows raised. A speech bubble with a JAGGED spiky outline comes out of the phone handset (the customer's voice on the phone; no customer is drawn).
Bubble from the PHONE (jagged outline, higher, right, tail to the handset): "범퍼 빔은 부장님만큼 센 걸로요!"
Bubble from SSIAL (normal oval, lower, left): "늘어나는 만큼 약한데…!"

Scene 8 of 10. SET: OFFICE (C1) with the WHITEBOARD (C3) clearly readable.
EG (left) stands beside the whiteboard, pointing at it with a black marker, bright WORK MODE smile (B4b). SSIAL (right) stares at the whiteboard, eyebrows raised, one mitten on its chin.
Bubble from EG (higher, left): "잘 굽고, 잘 버텨야죠! 둘을 곱해 볼게요."
Bubble from SSIAL (lower, right): "강도 곱하기 연신율?!"

Scene 9 of 10. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board the FINAL big white paper, clearly readable, exactly four lines:
"발령"
"부장  포오"
"대리  씨알 · 도금이"
"사원  마트 · 알스"
SSIAL (left) points at the paper, shocked, eyebrows raised high. DOGEUM (right) smiles easily, one mitten raised, relaxed. PO stands in the middle background looking at the paper, deadpan, no bubble.
Bubble from SSIAL (higher, left): "곱하면 포오가 1등?!"
Bubble from DOGEUM (lower, right): "딱 중간이 최고잖아~"

Scene 10 of 10, the final scene. SET: OFFICE (C1), at the "부장" desk by the window.
PO sits alone at the bigger desk with the nameplate "부장", a tall neat stack of papers beside it, holding a teacup, deadpan, sleepy half-closed eyes looking straight ahead. Calm afternoon light. No confetti, no sparkles.
Bubble from PO (upper area): "…귀찮게 됐네."
```
