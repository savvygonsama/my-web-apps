# 3D 프린터 피규어용 그림: 포오 (2026-12-06, 사용자 요청)

- 목적: 캐릭터 피규어를 3D 프린터로 뽑을 그림 데이터. 이미지 → 3D 변환 도구(이미지 한 장 또는 앞·옆·뒤 여러 장을 받는 종류)에 넣는다.
- 웹툰 그림과 다른 점: 말풍선·방·배경 없음, 외곽선 없는 무광 3D 장난감 렌더, 흰 배경, 정면 직교 시점, 한 장에 한 캐릭터, 같은 포즈를 여러 방향에서.
- 출력 걱정을 줄이는 형태: 팔을 몸에 붙이고(틈 없음), 찻잔을 가슴에 붙여 들고, 볏 끝은 두툼하게, 두 발은 둥근 받침에 붙임. 증기·가는 손잡이처럼 얇은 것은 넣지 않는다.
- 포즈(무심): 가만히 서서 한쪽 다리에 살짝 무게, 두 손으로 찻잔을 가슴 앞에 감싸 쥠, 고개를 아주 살짝 기울이고, 반쯤 감은 눈은 정면(characters.md 표정 대비 표: 포오 = 가만히 서 있음, 찻잔).
- 그리는 법: ChatGPT에서 **새 대화**를 열고 `assets/kit/03_sheet_PO.jpg`를 첨부한다. 웹툰 규칙(말풍선, 방 40%)이 끼어들지 않게 첫 문장에서 웹툰 규칙을 쓰지 말라고 한다.
- 순서: [1] 정면(메인) → [2] 3/4 → [3] 옆 → [4] 뒤. 정면 한 장만 받는 도구면 [1]만, 여러 장 받는 도구면 [1][3][4](+[2]).

## [1] 정면 (메인)
```
This is NOT a webtoon panel. Do not use my STEEL GACHA webtoon rules in this chat (no speech bubbles, no room, no outlines). I am making a 3D-printed figure of my character PO, and I need clean reference images for an image-to-3D tool. The attached sheet shows PO.

Draw ONE image: PO as a small matte vinyl toy figure, soft clay-like 3D render, standing on a plain round base about 1 cm thick.
VIEW: straight FRONT view, orthographic, camera at chest height, the whole figure and base centered with empty margin all around. Pure white background, soft even studio light, only a faint shadow under the base. No text, no logo, no other objects.
SHAPE (copy the sheet exactly): chunky round body, short thick arms and legs, round mitten hands, big rounded head. ONE tall teardrop-shaped crest on top whose tip curls backward; make the crest thick and solid, the curled tip rounded, never thin or sharp. Same head-to-body ratio as the sheet.
COLORS (flat matte, no texture): body light silver-grey #C5CBD2; face plate off-white; eyes and mouth black. Red sleeveless vest #BE473D with a simple flat V collar (no hood, no thick rolled collar) and a V-pointed hem. On the vest chest, a round badge as a slightly raised flat disc: white ring; inside split vertically, left half dark charcoal with two thin crack lines, right half silver; a white droplet in the center.
FACE: sleepy half-closed eyes looking STRAIGHT ahead, a short flat line mouth, completely deadpan, no eyebrows.
POSE (indifferent and calm): PO stands still with its weight slightly on one leg and its head tilted just a little to one side. Both mittens hold a small plain round teacup (no handle) in front of its chest; the cup touches the vest and both arms stay pressed against the body, so there are no thin gaps. Both feet stand flat on the base.
PRINTABLE: no thin parts, no floating parts, no steam, no hair-thin lines; every part is thick, rounded and joined to the body.
```

## [2] 3/4 · [3] 옆 · [4] 뒤 (정면을 받은 뒤 같은 대화에서 하나씩)
```
Same figure, same pose, same base, same colors, same lighting and white background. Now draw the 3/4 FRONT-LEFT view (turned 45 degrees). Keep the exact same body shape and proportions as the front view.
```
```
Same figure, same pose, same base, same colors, same lighting and white background. Now draw the exact LEFT SIDE view (turned 90 degrees, orthographic): the figure faces the viewer's LEFT. Show the crest's backward curl clearly in profile and the teacup held against the chest.
```
```
Same figure, same pose, same base, same colors, same lighting and white background. Now draw the exact BACK view (turned 180 degrees, orthographic). The back of the vest is plain red with the V-pointed hem; no badge on the back.
```

## 받은 결과 (2026-12-06, 1차)
- 네 장(정면·3/4·왼쪽 옆·뒤) 받음. 전체 높이 차이 1% 안(1124~1132px), 볏 하나·뒤로 말림·두툼, 엠블럼 시트와 같음, 찻잔이 가슴에 붙고 팔 틈 없음 → **3D 변환에 그대로 써도 됨**.
- 어긋난 점: 조끼 깃이 두툼한 후드/말린 깃처럼 나옴(시트는 납작한 V 깃). 그래서 세 캐릭터 프롬프트에 "no hood, no thick rolled collar"를 넣음. 고개 기울임·한쪽 다리 무게는 거의 안 들어갔지만 곧게 선 자세도 무심해 보여 통과.
- 옆 그림은 얼굴이 보는 사람 오른쪽을 보는 판 = 캐릭터의 **오른쪽 옆**(right). 처음에 left라고 잘못 안내했다가 정정(2026-12-06). 시트의 SIDE (RIGHT)도 얼굴이 오른쪽을 본다. 규칙: **보는 사람 오른쪽을 보면 오른쪽 옆, 왼쪽을 보면 왼쪽 옆**. 이후 프롬프트에는 "faces the viewer's LEFT/RIGHT"를 같이 적는다.

## 검수 기준
- 볏이 하나이고 끝이 뒤로 말렸는지, 얇지 않은지.
- 네 장의 키·비율·받침 크기가 같은지(다르면 3D 변환이 어긋남).
- 팔과 몸 사이, 찻잔과 가슴 사이에 틈이 없는지.
- 엠블럼이 시트와 같은지(왼쪽 짙은 회색 + 금 두 줄, 오른쪽 은색, 흰 물방울).
