/* BUILD-UP — 공통 설정
   역할(role)은 문장에 새로 붙은 덩어리가 어떤 일을 하는지 알려 주는 이름표다. 색과 이름은 여기서 정한다.
   한 단계에 새 덩어리는 하나가 원칙이다. 나중에 가운데에 끼워 넣을 자리가 있으면 처음부터 덩어리를 나눠 둔다
   ({core:The port was} {core:congested} → 다음 단계에서 so를 사이에 넣어도 앞 덩어리가 깨지지 않는다).
   원고는 카테고리(track)마다 파일을 나눈다. 회차 번호(day)는 카테고리 안에서 1부터 센다.
     시사·논지(core)    js/days-w1.js ~ days-w4.js   track을 적지 않으면 core
     일상 회화(daily)   js/days-daily.js             track: "daily"
     비즈니스 회화(biz) js/days-biz.js               track: "biz"
   원고를 고친 뒤에는 node tools/check.js 로 검사한다. 새 카테고리를 늘리면 BU.TRACKS에 한 줄, index.html·sw.js·check.js에 파일 이름을 더한다. */
window.BU = window.BU || {};
BU.DAYS = BU.DAYS || [];
/* 카테고리 — 주제만이 아니라 말투(레지스터)도 다르다. 탭에 보이는 순서대로.
   total: 그 카테고리에 넣을 회차 수(원고가 모자라면 목록 끝에 「준비 중」). 회차를 더 쓰면 total을 같이 올린다. */
BU.TRACKS = [
  { id: "daily", name: "일상 회화",     en: "Everyday",      level: "B1+~B2", total: 7,
    desc: "약속·식당·약국·쇼핑·여행에서 바로 쓰는 말. 이유를 대고 부드럽게 부탁하기. 30단어 안팎" },
  { id: "biz",   name: "비즈니스 회화", en: "Business Talk", level: "B2",     total: 7,
    desc: "전화·납기·가격·클레임·회의·후속 연락. 쿠션어로 묻고 대안까지 내놓기. 40~50단어" },
  { id: "core",  name: "시사·논지",     en: "Argument",      level: "B2~B2+", total: 30,
    desc: "경제·조직·산업 이야기를 두세 문장짜리 논지로. 30~50단어" }
];
BU.TOTAL = 30;   // 시사·논지 회차 수(예전 이름 그대로 둔다)
BU.ROLES = {
  core:     { name: "뼈대",       c: "ink" },
  obj:      { name: "목적어",     c: "red" },
  mod:      { name: "꾸밈",       c: "plum" },
  quant:    { name: "수치·정도",  c: "gold" },
  time:     { name: "때",         c: "blue" },
  place:    { name: "범위·장소",  c: "teal" },
  reason:   { name: "이유",       c: "gold" },
  cond:     { name: "조건",       c: "blue" },
  contrast: { name: "양보·대조",  c: "plum" },
  purpose:  { name: "목적",       c: "teal" },
  result:   { name: "결과",       c: "gold" },
  rel:      { name: "관계절",     c: "plum" },
  part:     { name: "분사구",     c: "teal" },
  hedge:    { name: "완곡",       c: "plum" },
  focus:    { name: "강조",       c: "red" },
  link:     { name: "연결어",     c: "blue" },
  compl:    { name: "보어",       c: "teal" },
  clause:   { name: "명사절",     c: "teal" },
  compare:  { name: "비교",       c: "blue" },
  add:      { name: "덧붙임",     c: "red" },
  ask:      { name: "부탁·질문",  c: "red" },
  offer:    { name: "제안·대안",  c: "teal" }
};
/* 표현 노트 분류 — ROUNDTABLE과 같은 이름 */
BU.KINDS = { idiom: "관용", colloquial: "구어", phrasal: "구동사", collocation: "연어", business: "실무어", grammar: "문법" };
