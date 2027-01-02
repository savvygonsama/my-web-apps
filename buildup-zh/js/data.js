/* BUILD-UP 中文 — 공통 설정 (영어판 buildup/js/data.js와 같은 틀)
   영어판과 같은 장면·같은 흐름을 중국어로 옮긴 판이다. 원고는 번역이 아니라 중국어 어순으로 다시 쌓는다.
   중국어는 꾸밈말(때·장소·이유·的 꾸밈)이 앞에 붙으므로 새 덩어리가 문장 가운데나 앞에 끼어드는 일이 많다.
   그래서 나중에 사이에 끼워 넣을 자리가 있으면 처음부터 덩어리를 나눠 둔다
   ({core:我们的生产成本} {core:上涨了} → 다음 단계에서 去年을 사이에 넣어도 앞 덩어리가 깨지지 않는다).
   원고는 카테고리(track)마다 파일을 나눈다. 회차 번호(day)는 카테고리 안에서 1부터 센다.
     시사·논지(core)    js/days-w1.js ~ days-w4.js   track을 적지 않으면 core
     일상 회화(daily)   js/days-daily.js             track: "daily"
     비즈니스 회화(biz) js/days-biz.js               track: "biz"
   숫자는 한자로 쓴다(百分之十二). 그래야 병음이 붙고 음성도 자연스럽다.
   원고를 고친 뒤에는 node tools/check.js 로 검사하고, node tools/check.js --py 로 병음을 훑어본다. */
window.BU = window.BU || {};
BU.DAYS = BU.DAYS || [];
BU.TRACKS = [
  { id: "daily", name: "일상 회화",     en: "Everyday",      level: "HSK 3~4", total: 7,
    desc: "약속·식당·약국·쇼핑·여행에서 바로 쓰는 말. 이유를 대고 부드럽게 부탁하기. 30~45자" },
  { id: "biz",   name: "비즈니스 회화", en: "Business Talk", level: "HSK 4~5", total: 7,
    desc: "전화·납기·가격·클레임·회의·후속 연락. 완곡하게 묻고 대안까지 내놓기. 50~70자" },
  { id: "core",  name: "시사·논지",     en: "Argument",      level: "HSK 5~6", total: 30,
    desc: "경제·조직·산업 이야기를 두세 문장짜리 논지로. 50~75자" }
];
BU.TOTAL = 30;
/* 병음 바로잡기 — pinyin-pro가 틀리게 읽는 말만 적는다. 열쇠는 단어(두 글자 이상이 안전), 값은 띄어 쓴 병음.
   node tools/check.js --py 로 전체 병음을 보고, 틀린 곳이 있으면 여기에 더한다. */
BU.PY = {
  "位子": "wèi zi", "晚上": "wǎn shang", "要是": "yào shi", "把手": "bǎ shou",
  "得开车": "děi kāi chē", "的量": "de liàng", "谢谢": "xiè xie", "钢卷": "gāng juǎn",
  "得多": "de duō", "学得": "xué de", "用量": "yòng liàng", "东西": "dōng xi", "不好意思": "bù hǎo yì si",
  "压得": "yā de", "做得": "zuò de", "时候": "shí hou",
  "联系得上": "lián xì de shàng", "解释得清": "jiě shì de qīng", "稳定地": "wěn dìng de", "只会": "zhǐ huì",
  "活儿": "huó r", "例子": "lì zi", "增长": "zēng zhǎng", "来得": "lái de"
};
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
  rel:      { name: "的 꾸밈",    c: "plum" },
  part:     { name: "동작 잇기",  c: "teal" },
  hedge:    { name: "완곡",       c: "plum" },
  focus:    { name: "강조",       c: "red" },
  link:     { name: "연결어",     c: "blue" },
  compl:    { name: "보어",       c: "teal" },
  clause:   { name: "내용절",     c: "teal" },
  compare:  { name: "비교",       c: "blue" },
  add:      { name: "덧붙임",     c: "red" },
  ask:      { name: "부탁·질문",  c: "red" },
  offer:    { name: "제안·대안",  c: "teal" }
};
/* 표현 노트 분류 — 茶馆과 비슷한 이름. 영어판의 구동사(phrasal) 자리에 보어(compl)를 둔다 */
BU.KINDS = { idiom: "성어·관용", colloquial: "구어", compl: "보어", collocation: "연어", business: "실무어", grammar: "문법", word: "어휘" };
