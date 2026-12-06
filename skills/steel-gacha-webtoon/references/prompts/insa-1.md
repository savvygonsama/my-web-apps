# 인사발령 ① 「강도 순」(가제) 한 번에 요청판 v3 (12컷, 2026-12-06)

- **ChatGPT판(2026-12-06~)**: 그림 규칙은 `references/rules-gpt.md`를 사용자가 ChatGPT에 한 번 저장해 두고, 화마다 아래 **장면 프롬프트만** 첨부 2장과 함께 보낸다. 본문에 코드 블록으로 준다(txt 금지). Gemini로 돌아가면 규칙 전체를 첫 메시지로 보내고 이걸 두 번째로 보낸다.
- 첨부: `assets/kit/REF_BOARD_EP15_INSA.jpg`(위: 화풍 기준판, 아래: 씨알·도금이 / 포오·이지 / 마트·알스 / 알스 새침 패널 「ALS - PRIM FACE」. `scripts/make_ref_board.py`로 만듦) + `assets/kit/LOCK_BOARD.jpg`.
- **v3 콘티(사용자 지시 2026-12-06)**: 신입 둘이 강도 순으로 부장이 됨 → **마트는 사과 방문에서 허리가 안 굽어 사과를 제대로 못 함, 알스는 고객사 접대 회식에서 한 모금 마시고 실려 나와 역할을 못 함** → 연신율 순 → 씨알 부장은 센 주문을 못 받음 → 곱하기 → 포오 부장.
  1 이지 공지 "올해부터 직급은 강도 순이에요!"/씨알 "인장강도 높은 순?!" → 2 발령표 씨알 "1470 신입 둘이 부장?!"/포오 "…440인 난 대리네." → 3 씨알이 서류 둘 "마트 부장님은 사과 방문! 알스 부장님은 접대 회식!"/알스 "회식? Easy랄까요." → 4 고객사 회의실, 마트 눈썹 인사 "…죄송합니다."/도금이 45도 "센 만큼 안 굽잖아~ 내가 대신 숙일게~" → 5 접대 회식, 알스 자기 잔 "Cheers는 기본이랄까요."/포오 찻잔 "…괜찮겠어?" → 6 밤, 식당 앞, 포오가 빨개져 조는 알스를 업고 나옴 "…한 모금이었는데."/알스 "…부장 임기도 한 sip이었달까요…"(처음 "…Cheers랄까요…"는 5컷과 겹쳐 더 다크하게 바꾸라 함. 포오의 "한 모금"을 영어 섞는 알스 말투로 받아 "한 sip", 사용자 확정 2026-12-06) → 7 씨알 "센 것만 보면 안 되겠어! 이번엔 연신율 순!"/이지 "잘 늘어나는 순이요? 좋아요!" → 8 새 발령표 "연신율 40%! 내가 부장!"/마트 "넵. 저는 6%입니다." → 9 전화 "범퍼 빔은 부장님만큼 센 걸로요!"/씨알 "늘어나는 만큼 약한데…!" → 10 화이트보드(계산 결과) 이지 "잘 굽고, 잘 버텨야죠! 둘을 곱해 볼게요."/씨알 "강도 곱하기 연신율?!" → 11 최종 발령표 "곱하면 포오가 1등?!"/도금이 "딱 중간이 최고잖아~" → 12 부장석 포오 "…귀찮게 됐네."
- 지금까지 고친 것 모두 반영: 알스 PRIM(귀여운 새침, 반눈·한쪽 입꼬리 금지, 팔 단순), 도금이 45도 인사(B8), 대사에 숫자, 강도↔연신율이 반대로 간다는 짝 대사(4·7컷 "센 만큼…" / 9컷 "늘어나는 만큼…"), 화이트보드에 결과까지, 고객은 화면에 안 나옴.
- 술: 알스 자기 잔 하나뿐, 권하는 사람 없음. 포오는 걱정만 한다("…괜찮겠어?"). 6컷 알스는 다치거나 아픈 게 아니라 졸려서 업혀 나오는 것. 포오가 업는 건 '묵묵히 받치는 맏이' 설정과 이어진다.
- **이미 받은 그림 재사용 가능**: 1컷(=예전 1), 9컷(=예전 7, 글자 고친 판), 10컷(=예전 8, 글자·화이트보드 고친 판), 11컷(=예전 9), 12컷(=예전 10), 7컷(=예전 5, 씨알 글자를 "센 것만 보면 안 되겠어! / 이번엔 연신율 순!"으로 다시 고침). 그래서 **새로 그릴 컷은 2·3·4·5·6·8**. 전체를 새로 그려도 된다.
- 숫자(대표값 가정): 270 × 40 = 10,800 / 440 × 30 = 13,200 / 1470 × 6 = 8,820 → 포오 1위.
- 이전 판(v1 10컷, v2 고침)의 사용자 피드백은 `episodes.md` 사용자 피드백 기록.

```
EPISODE 15 of "스틸가챠s" — follow my saved STEEL GACHA RULES for every image.
Attached: 1) REFERENCE BOARD (sheets: SSIAL, DOGEUM, PO, EG, MART, ALS, and the panel "ALS - PRIM FACE"), 2) LOCK BOARD.
Make 12 SEPARATE images, one per scene, in order from scene 1 to scene 12. Each is ONE single full-bleed portrait image, 2:3 (1024 x 1536), no panels, no borders. If you can make only one image per reply, make scene 1 and wait for "next".

THIS EPISODE ONLY
- EG is the HR clerk: holds a plain light brown CLIPBOARD, bright work-mode smile, teal side toward the viewer.
- ALS is SILVER in the whole episode (no furnace). ALS's RED FACE only in scene 6: flat bright red face plate, eyes closed as two calm small curves (sleepy), small wavy mouth.
- The ONLY alcohol in the episode: ALS's OWN one small glass of beer in scene 5. No bottles on the table.
- Scene 6: ALS is only sleepy, peacefully dozing on PO's back; not hurt, not sick.
- Customers are never shown.

SETS
C1. OFFICE (daytime): light beige wall (#F3E6D3), light wood desks with plain monitors (blank screens), a potted plant, a window with daylight, light grey floor. On the wall a cork NOTICE BOARD; what is pinned on it is given in each scene, word for word. By the window one slightly bigger desk with a small desk nameplate reading exactly "부장" and a plain grey desk phone.
C2. CUSTOMER MEETING ROOM: a plain, tidy meeting room, light grey wall, a long light wood table, plain grey chairs, a window with daylight, a potted plant. On the door glass a small sign reading exactly "고객사 회의실". The customer is NOT shown: at the right edge of the image only the end of an empty chair and one teacup on the table, as if the customer sits just outside the picture.
C3. CUSTOMER DINNER (evening): a cozy Korean barbecue restaurant, a light wood table with a round grill in the middle (a few flat brown meat strips, no flames, no smoke), small side dishes in plain white bowls, wooden chairs, a window dark blue outside. The customer is NOT shown: at the right edge only the end of an empty chair and one teacup on the table.
C4. RESTAURANT ENTRANCE (night): outside the restaurant, a plain wooden door with warm light inside, a small street lamp, a dark blue night sky, a quiet clean sidewalk. No signs, no text.
C5. WHITEBOARD: a plain white whiteboard on a stand in the office (C1), with three lines written in neat black marker, exactly:
"씨알  270 × 40 = 10,800"
"포오  440 × 30 = 13,200"
"마트  1470 × 6 = 8,820"
No other writing on it.

SCENES

Scene 1 of 12. SET: OFFICE (C1).
EG (left) pins one white paper onto the NOTICE BOARD with one mitten, holding its clipboard in the other, bright WORK MODE smile (rules C4). The paper reads exactly, big: "직급은 강도 순!". SSIAL (right) has just walked in and stops, eyebrows raised, curious.
Bubble from EG (higher, left): "올해부터 직급은 강도 순이에요!"
Bubble from SSIAL (lower, right): "인장강도 높은 순?!"

Scene 2 of 12. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board one big white paper, clearly readable, exactly four lines:
"발령"
"부장  마트 · 알스"
"대리  포오"
"사원  씨알 · 도금이"
SSIAL (left) points at the paper, shocked, eyebrows raised high. MART stands perfectly upright and symmetrical, calm. ALS stands a little turned with the PRIM face, both arms relaxed at its sides (rules C7), no bubble. PO (right) stands deadpan, glancing at the paper. Left to right: SSIAL, MART, ALS, PO.
Bubble from SSIAL (higher, left): "1470 신입 둘이 부장?!"
Bubble from PO (lower, right): "…440인 난 대리네."

Scene 3 of 12. SET: OFFICE (C1), at the "부장" desk.
MART and ALS stand side by side in front of the bigger desk with the nameplate "부장". SSIAL (left), standing, holds out two plain folders, one to each of them, eyebrows up, a little mischievous smile. MART takes its folder perfectly upright. ALS (right) takes its folder with the PRIM face, chin up (rules C7).
Bubble from SSIAL (higher, left): "마트 부장님은 사과 방문! 알스 부장님은 접대 회식!"
Bubble from ALS (lower, right): "회식? Easy랄까요."

Scene 4 of 12. SET: CUSTOMER MEETING ROOM (C2), the door sign "고객사 회의실" visible.
MART (left) and DOGEUM (right of MART) stand side by side on the near side of the table, both facing right toward the unseen customer, in a 3/4 side view. MART does the EYEBROW BOW (rules C6): body perfectly straight, only the face bows. DOGEUM does the polite 45-degree bow (rules C3). The customer is NOT shown (C2), only the empty chair end and the teacup at the right edge.
Bubble from MART (higher, left): "…죄송합니다."
Bubble from DOGEUM (lower, right): "센 만큼 안 굽잖아~ 내가 대신 숙일게~"

Scene 5 of 12. SET: CUSTOMER DINNER (C3), the customer NOT shown (only the empty chair end and teacup at the right edge).
ALS (left) sits upright and holds its OWN small glass of beer (amber with a little white foam) a little stiffly in front of it, about to take one small sip. ALS's words are brave but its FACE is NERVOUS (this scene only, instead of PRIM): the two small round dot eyes stare straight down at the glass, the tiny mouth is a small wobbly wavy line, the head is pulled slightly down into its shoulders, as if the one glass feels like a heavy job. Cute and a little scared, never crying, no sweat drops, no tremble lines, no RED face yet. Nobody else touches ALS's glass and nobody pushes it to drink. PO (right) sits beside it holding a teacup, deadpan, glancing at ALS.
Bubble from ALS (higher, left): "Cheers는 기본이랄까요."
Bubble from PO (lower, right): "…괜찮겠어?"

Scene 6 of 12. SET: RESTAURANT ENTRANCE (C4), night.
PO walks out of the restaurant door toward the right, seen in a 3/4 side view, carrying ALS PIGGYBACK, deadpan, calm. A real piggyback: PO leans its upper body a little forward; ALS's whole body lies on PO's back, slanted, with ALS's chin resting on PO's shoulder right beside PO's crest; ALS's two arms hang loosely down over PO's shoulders in front of PO's chest (this pose only, an exception to ALS's arm rule); ALS's legs are hooked around PO's sides, and PO's two mittens hold ALS's legs at the knees behind its own hips; ALS's lower legs and feet dangle beside PO's hips, both feet clearly OFF the ground. ALS is NOT standing behind PO and is NOT floating; we see ALS's whole body on PO's back, not just a head above PO. ALS's badge and ID card are hidden against PO's back, and PO's emblem may be partly covered by ALS's arms; that is fine. ALS has the RED FACE (see THIS EPISODE ONLY): eyes closed, sleepy, small wavy mouth. Both are the same sizes as on the LOCK BOARD (ALS is taller than PO, so ALS's feet hang low, almost to PO's knees). Nobody is hurt.
Bubble from PO (higher, left): "…한 모금이었는데."
Bubble from ALS (lower, right, small): "…부장 임기도 한 sip이었달까요…"

Scene 7 of 12. SET: OFFICE (C1), next morning.
SSIAL (left) raises one mitten like making a proposal, eyebrows slanted with determination. EG (right) holds its clipboard to its chest, bright WORK MODE smile (rules C4), nodding.
Bubble from SSIAL (higher, left): "센 것만 보면 안 되겠어! 이번엔 연신율 순!"
Bubble from EG (lower, right): "잘 늘어나는 순이요? 좋아요!"

Scene 8 of 12. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board a NEW big white paper, clearly readable, exactly four lines:
"발령"
"부장  씨알 · 도금이"
"대리  포오"
"사원  마트 · 알스"
SSIAL (left) stands proud with one mitten raised in a fist, eyebrows up, big confident smile. ALS (middle, behind) turns its head away with the HMPH face, chin up, both arms relaxed at its sides (rules C7), no bubble. MART (right) stands perfectly upright and calm, straight eyebrows.
Bubble from SSIAL (higher, left): "연신율 40%! 내가 부장!"
Bubble from MART (lower, right): "넵. 저는 6%입니다."

Scene 9 of 12. SET: OFFICE (C1), at the "부장" desk by the window.
SSIAL sits at the bigger desk with the nameplate "부장", holding the desk phone handset to its head, shocked, eyebrows raised. A speech bubble with a JAGGED spiky outline comes out of the phone handset (the customer's voice on the phone; no customer is drawn).
Bubble from the PHONE (jagged outline, higher, right, tail to the handset): "범퍼 빔은 부장님만큼 센 걸로요!"
Bubble from SSIAL (normal oval, lower, left): "늘어나는 만큼 약한데…!"

Scene 10 of 12. SET: OFFICE (C1) with the WHITEBOARD (C5) clearly readable.
EG (left) stands beside the whiteboard, pointing at it with a black marker, bright WORK MODE smile (rules C4). SSIAL (right) stares at the whiteboard, eyebrows raised, one mitten on its chin.
Bubble from EG (higher, left): "잘 굽고, 잘 버텨야죠! 둘을 곱해 볼게요."
Bubble from SSIAL (lower, right): "강도 곱하기 연신율?!"

Scene 11 of 12. SET: OFFICE (C1), in front of the NOTICE BOARD.
On the board the FINAL big white paper, clearly readable, exactly four lines:
"발령"
"부장  포오"
"대리  씨알 · 도금이"
"사원  마트 · 알스"
SSIAL (left) points at the paper, shocked, eyebrows raised high. DOGEUM (right) smiles easily, one mitten raised, relaxed. PO stands in the middle background looking at the paper, deadpan, no bubble.
Bubble from SSIAL (higher, left): "곱하면 포오가 1등?!"
Bubble from DOGEUM (lower, right): "딱 중간이 최고잖아~"

Scene 12 of 12, the final scene. SET: OFFICE (C1), at the "부장" desk by the window.
PO sits alone at the bigger desk with the nameplate "부장", a tall neat stack of papers beside it, holding a teacup, deadpan, sleepy half-closed eyes looking straight ahead. Calm afternoon light. No confetti, no sparkles.
Bubble from PO (upper area): "…귀찮게 됐네."
```
