# my-web-apps

혼자 쓰려고, 또 팀원들과 같이 쓰려고 만든 웹앱 모음입니다.
전부 **HTML 파일 하나로 끝나는 앱**입니다. 설치도 서버도 필요 없고, 파일을 내려받아
브라우저로 열면 바로 돌아갑니다. 인터넷이 끊겨도 동작합니다.

## 앱 목록

| 앱 | 무엇을 하는가 | 폴더 |
|---|---|---|
| 🚂 **자정 열차** | 선택으로 이야기를 만들어가는 인터랙티브 소설. 장면 65개, 결말 11개(숨은 결말 1개) | [`midnight-train/`](midnight-train/) |
| 🔰 **스틸링고 입문** | 일본어를 하나도 모르는 사람이 히라가나부터. 하루 10분·25회(히라가나 → 점·작은 글자·긴 소리 → 가타카나 → 인사 → Lite 문장 졸업). 회차마다 원리 카드·글자 유래·헷갈리는 글자 비교·단어장. 스틸 그레이드 가챠 캐릭터가 학습 도우미, 음성 VOICEVOX:No.7. 원고는 `tools/content.py` | [`steel-lingo/nyumon/`](steel-lingo/nyumon/) |
| 🧱 **한문장** | 하루 한 문장을 권하는 일본어 쉐도잉(ます체, 30일). 「ご飯を食べます」처럼 짧은 문장에 블록을 하나씩 붙여 늘려 가며 단계마다 3번씩 따라 읽고, 따라 읽는 화면 바로 아래에서 단어·한자·문법·틀리기 쉬운 것을 해설합니다. 앞 문장·다음 문장 이동, 저장하고 나가기, 조립 퀴즈, 회차 목록(끝낸 회차는 언제든 다시). 끝내면 다음 문장이 바로 열립니다. 마지막 주는 철강 영업 일본어(자동차·가전·건설·조선·에너지). 스틸 그레이드 가챠 캐릭터가 도우미. 원고는 `js/days*.js`(30일치) | [`steel-lingo/hanmunjang/`](steel-lingo/hanmunjang/) |
| 🏭 **스틸링고 Lite** | 철강·자동차 업계 일본어 입문. 생활 소재로 가볍게 시작 | [`steel-lingo/lite/`](steel-lingo/lite/) |
| 🏭 **스틸링고 Pro** | 철강·자동차 업계 실무 일본어 훈련. 용어·예문·기사 독해·상담 회화·퀴즈 | [`steel-lingo/pro/`](steel-lingo/pro/) |
| ✈️ **스틸링고 出張編** | 일본 출장 서바이벌 분기형 스토리. 고객사 방문·회식·상담에서 경어 수위를 골라 익힘. 문장마다 🔍 뜯어보기 | [`steel-lingo/shucchou/`](steel-lingo/shucchou/) |
| 🐙 **스틸링고 大阪編** | 여행편 ①. 오사카 2박 3일 먹방 여행으로 익히는 일상 일본어(초급). 간사이 사투리와 현지 매너, 문장마다 🔍 뜯어보기 | [`steel-lingo/osaka/`](steel-lingo/osaka/) |
| 🏮 **스틸링고 大阪物語** | 大阪編을 **정답 없는 분기 이야기**로 다시 쓴 판. 점수도 정답 예문도 없이, 내가 한 말에 상대가 반응하고 뒤 이야기가 갈라진다. 엔딩 18개와 엔딩 앨범, 장 골라 다시 걷기 | [`steel-lingo/osaka-monogatari/`](steel-lingo/osaka-monogatari/) |
| 🗼 **스틸링고 東京物語** | 엄마가 30년 동안 현상하지 않은 **1995년 필름 36장**을 들고 사진 속 도쿄를 다시 걷는 사흘. 아사쿠사·스카이트리·긴자·메이지신궁·오모테산도·아오야마·시부야·다이칸야마·롯폰기·도쿄타워에서 엄마의 단짝 '유미'의 흔적을 모으는 분기 이야기, 엔딩 18개. 장면마다 삽화(1995년 필름 액자 포함, `tools/ILLUSTRATIONS.md`에 제미나이용 프롬프트). **한국어편·초급편·상급편** 세 판(판마다 기록 따로) | [`steel-lingo/tokyo-monogatari/`](steel-lingo/tokyo-monogatari/) |
| 🇰🇷 **ハングリンゴ Lite** | 스틸링고 Lite를 뒤집은 앱. **일본인이 한국어를 배웁니다** — 화면 글은 일본어, 한글 위에는 가타카나 | [`hangul-lingo/lite/`](hangul-lingo/lite/) |
| 📖 **ことば日和** | 일본어 어휘 확장. `index.html`은 중급(N3), `beginner.html`은 초급판 | [`kotoba-biyori/`](kotoba-biyori/) |
| 🗣️ **ROUNDTABLE** | 토론형 영어 회화 쉐도잉. 하루 20분 | [`roundtable/`](roundtable/) |
| 🧱 **BUILD-UP** | 문장을 늘려 가는 영어 쉐도잉. 뼈대 문장 하나에서 이유·조건·부탁·대안·두 번째 문장을 하나씩 붙여 두세 문장까지 늘리며 단계마다 3번 따라 읽습니다. 카테고리 탭으로 고릅니다: **일상 회화**(B1+~B2, 7회차) · **비즈니스 회화**(B2, 7회차, 전화·납기·가격·클레임·회의·후속 연락) · **시사·논지**(B2~B2+, 30회차). 진도는 카테고리마다 따로 남습니다. 읽는 화면 바로 아래에 구조 해설과 표현 노트, 조립 퀴즈, 여기까지 저장. 음성·속도·끊어 읽기·자동 진행은 ROUNDTABLE과 같습니다. 원고는 `js/days-*.js` | [`buildup/`](buildup/) |
| 🧱 **BUILD-UP 中文** | BUILD-UP의 중국어판. 영어판과 같은 내용·같은 구성(일상 회화 7 · 비즈니스 회화 7 · 시사·논지 30회차)을 중국어 어순으로 다시 써서, 뼈대 한 문장을 두세 문장까지 늘리며 따라 읽습니다. 모든 한자 위에 성조 색 병음(켬/끔), 중국어 음성(zh-CN), 한국어로 쓴 어법 해설(把·被·越…越…·只有…才… 등)과 표현 노트. 진도는 영어판과 따로 남습니다. 병음은 pinyin-pro(MIT)를 앱 안에 넣어 오프라인에서도 붙습니다. 원고 검사는 `node tools/check.js --py` | [`buildup-zh/`](buildup-zh/) |
| 🍵 **茶馆 CHÁGUǍN** | 중국어 일상 회화 쉐도잉. HSK 3~4급, 병음과 성조 색 표시 | [`chaguan/`](chaguan/) |
| 🧭 **스틸 워크 스타일** | 8축 32문항 자가진단. 결과를 에피소드로 읽고, 코드를 주고받아 1:1 궁합과 팀 지도까지 | [`workstyle/`](workstyle/) |
| 🏭 **코일센터 경영 시뮬레이터** | 해외 코일센터 사장으로 4년. 호황·공급과잉·불황·회복을 한 번씩 겪으며 발주·재고·증설을 결정 | [`coil-center/`](coil-center/) |
| 🍚 **이번 주 식탁** | 조건을 고르면 주간 식단표·레시피·장보기 목록을 뽑아줌 | [`meal-planner/`](meal-planner/) |
| 🌅 **제자리** | 업무 중 긴장될 때 1분 동안 숨 고르기나 주의 돌리기를 따라 하는 휴식 도구. 루틴 3종(회의 전·아침·퇴근 후 정리). 의료기기 아님 | [`jejari/`](jejari/) |

> ハングリンゴ Lite는 파일 하나로 끝나는 판이 따로 있습니다 — [`hangul-lingo/lite/hangul-lingo-lite.html`](hangul-lingo/lite/hangul-lingo-lite.html).
> 이 파일 한 개만 받아서 더블클릭하면 바로 열립니다. 남에게 보낼 때도 이것만 보내면 됩니다.

## 쓰는 법

1. 위에서 폴더를 하나 고릅니다
2. `index.html`을 열고 우측 상단 **Download raw file** 버튼을 누릅니다
3. 내려받은 파일을 더블클릭하면 브라우저에서 열립니다

저장소 전체를 한 번에 받으려면 초록색 **Code → Download ZIP** 버튼을 쓰세요.

### 휴대폰에 앱으로 두기

**위 목록의 앱은 전부 홈 화면에 설치**해서 쓸 수 있습니다. 아래 웹 주소로 열면 📲 설치 버튼이 보입니다
(앱마다 위치가 조금 다릅니다 — 상단 바, 표지 화면 아래, 또는 화면 오른쪽 아래).
안드로이드·PC 크롬은 안내 창의 **「지금 설치」**로 바로 설치되고,
아이폰은 Safari의 공유(□↑) → **「홈 화면에 추가」**를 쓰면 됩니다. 대부분의 앱은 휴대폰으로 처음 열면 안내가 한 번 저절로 뜹니다.

| 앱 | 웹 주소 |
|---|---|
| 스틸링고 입문 | https://savvygonsama.github.io/my-web-apps/steel-lingo/nyumon/ |
| 한문장 | https://savvygonsama.github.io/my-web-apps/steel-lingo/hanmunjang/ |
| 스틸링고 Lite | https://savvygonsama.github.io/my-web-apps/steel-lingo/lite/ |
| 스틸링고 Pro | https://savvygonsama.github.io/my-web-apps/steel-lingo/pro/ |
| 스틸링고 出張編 | https://savvygonsama.github.io/my-web-apps/steel-lingo/shucchou/ |
| 스틸링고 大阪編 | https://savvygonsama.github.io/my-web-apps/steel-lingo/osaka/ |
| 스틸링고 大阪物語 | https://savvygonsama.github.io/my-web-apps/steel-lingo/osaka-monogatari/ |
| ハングリンゴ Lite | https://savvygonsama.github.io/my-web-apps/hangul-lingo/lite/ |
| ことば日和 (N3) | https://savvygonsama.github.io/my-web-apps/kotoba-biyori/ |
| ことば日和 初級 | https://savvygonsama.github.io/my-web-apps/kotoba-biyori/beginner.html |
| ROUNDTABLE | https://savvygonsama.github.io/my-web-apps/roundtable/ |
| BUILD-UP | https://savvygonsama.github.io/my-web-apps/buildup/ |
| BUILD-UP 中文 | https://savvygonsama.github.io/my-web-apps/buildup-zh/ |
| 茶馆 CHÁGUǍN | https://savvygonsama.github.io/my-web-apps/chaguan/ |
| 스틸 워크 스타일 | https://savvygonsama.github.io/my-web-apps/workstyle/ |
| 코일센터 경영 시뮬레이터 | https://savvygonsama.github.io/my-web-apps/coil-center/ |
| 이번 주 식탁 | https://savvygonsama.github.io/my-web-apps/meal-planner/ |
| 자정 열차 | https://savvygonsama.github.io/my-web-apps/midnight-train/ |
| 제자리 | https://savvygonsama.github.io/my-web-apps/jejari/ |

설치하면 주소창 없이 앱처럼 열리고 인터넷이 끊겨도 그대로 돌아갑니다.

> 카카오톡·팀즈로 받은 링크를 그 앱 안에서 열면 설치도 소리도 되지 않습니다.
> 그럴 때는 화면에 뜨는 안내대로 크롬·사파리로 열어 주세요.

> 일본어·중국어 앱은 글꼴을 파일 안에 넣어둬서 하나에 7MB쯤 됩니다.
> 어느 컴퓨터에서 열어도 글자가 깨지지 않게 하려는 것이라, 원래 그렇습니다.

## 만든 방식

전부 [Claude Code](https://claude.com/claude-code)로 만들었습니다.
학습 기록이나 진행 상황은 브라우저 안(localStorage)에만 저장되고 어디로도 전송되지 않습니다.
서버가 없으니 계정도, 로그인도 없습니다.

## 스킬 (skills/)

앱 화면(`index.html`)과는 별개로, 각 앱에 **새 회차·새 단어를 만들어 넣을 때 쓰는 작업 설명서**입니다. Claude에게 "오늘 일본어", "새 회화 추가" 같은 말을 하면 이 설명서를 보고 형식에 맞는 원고를 만들어 줍니다. 사람이 직접 열어볼 일은 거의 없고, 백업 겸 참고용으로 올려둡니다.

| 스킬 | 대상 앱 | 폴더 |
|---|---|---|
| ことば日和 | `kotoba-biyori/` | [`skills/kotoba-biyori/`](skills/kotoba-biyori/) |
| 스틸링고 Lite | `steel-lingo/lite/` | [`skills/steel-lingo-lite/`](skills/steel-lingo-lite/) |
| 스틸링고 Pro | `steel-lingo/pro/` | [`skills/steel-lingo-pro/`](skills/steel-lingo-pro/) |
| ハングリンゴ Lite | `hangul-lingo/lite/` | [`skills/hangul-lingo-lite/`](skills/hangul-lingo-lite/) |
| 철강 일본어 매일 훈련 (팀원용, 앱과 별개) | 팀원용 훈련 자료 | [`skills/steel-japanese-drill/`](skills/steel-japanese-drill/) |
| 쉐도잉 회차 (茶馆·ROUNDTABLE 공용) | `chaguan/`, `roundtable/` | [`skills/shadowing-decks/`](skills/shadowing-decks/) |
| 스틸 워크 스타일 | `workstyle/` | [`skills/workstyle/`](skills/workstyle/) |
| 스틸 그레이드 가챠 웹툰 「스틸가챠s」 (아이디어·세로 콘티·ChatGPT 프롬프트·화풍 고정·앱 반영 스크립트) | 별도 저장소 `steel-grade-gacha` | [`skills/steel-gacha-webtoon/`](skills/steel-gacha-webtoon/) |

`meal-planner/`, `midnight-train/`, `coil-center/`는 한 번 만들고 끝나는 앱이라 별도 스킬이 없습니다.
