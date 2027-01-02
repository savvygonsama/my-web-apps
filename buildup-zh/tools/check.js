/* BUILD-UP 中文 — 원고 검사
   실행: node tools/check.js        (buildup-zh 폴더에서)
         node tools/check.js --py   완성 문장을 병음과 함께 모두 찍는다(다음자 확인용. 틀리면 data.js의 BU.PY에)
   - 카테고리(track)가 BU.TRACKS에 있는지, 카테고리마다 회차 번호가 1부터 차례대로인지, 단계마다 새 덩어리 {역할:…} 가 있고 역할 이름이 맞는지
   - 각 단계에 한국어 뜻·해설(gram)이 있는지, 표현 노트 분류(k)가 맞는지
   - 앞 단계에서 붙인 덩어리가 다음 단계 문장에 그대로 남아 있는지(빠지면 '늘려 가기'가 아니다)
   - 문장에 띄어쓰기·영문 문장부호가 섞이지 않았는지, 완성 문장에 같은 덩어리 글자가 두 번 나와 색이 엉뚱한 데 입혀질 수 있는지
   - 조립 퀴즈 블록을 띄어쓰기 없이 이으면 완성 문장과 같은지, 정답 순서가 블록을 한 번씩 다 쓰는지 */
const fs = require("fs"), path = require("path"), vm = require("vm");
const root = path.join(__dirname, "..");
const ctx = {}; ctx.window = ctx.self = ctx; vm.createContext(ctx);
["vendor/pinyin-pro.js", "js/data.js", "js/days-w1.js", "js/days-w2.js", "js/days-w3.js", "js/days-w4.js", "js/days-daily.js", "js/days-biz.js"].forEach((f) => {
  const p = path.join(root, f); if (fs.existsSync(p)) vm.runInContext(fs.readFileSync(p, "utf8"), ctx);
});
const BU = ctx.BU, errs = [], warn = [];
const plain = (r) => r.replace(/\{\w+:/g, "").replace(/\}/g, "");
const fresh = (r) => [...r.matchAll(/\{(\w+):([^}]*)\}/g)].map((m) => ({ role: m[1], t: m[2] }));
const tk = (D) => D.track || "core", seen = {};
BU.DAYS.forEach((D) => {
  const t = tk(D), T = BU.TRACKS.find((x) => x.id === t);
  const w = `[${T ? T.name : t}] DAY ${D.day}`;
  if (!T) errs.push(`${w}: 카테고리 ${t}가 BU.TRACKS에 없음`);
  seen[t] = (seen[t] || 0) + 1;
  if (D.day !== seen[t]) errs.push(`${w}: 이 카테고리에서 ${seen[t]}번째 회차`);
  ["title", "titleKo", "cat", "gist"].forEach((k) => { if (!D[k]) errs.push(`${w}: ${k} 없음`); });
  D.steps.forEach((s, i) => {
    const ws = `${w} ${i + 1}단계`;
    const o = (s.r.match(/\{/g) || []).length, c = (s.r.match(/\}/g) || []).length;
    if (o !== c) errs.push(`${ws}: { } 짝`);
    const fr = fresh(s.r);
    if (!fr.length) errs.push(`${ws}: 새 덩어리 {역할:…} 없음`);
    fr.forEach((f) => { if (!BU.ROLES[f.role]) errs.push(`${ws}: 역할 ${f.role} 없음`); });
    if (!s.ko) errs.push(`${ws}: 한국어 뜻 없음`);
    if (!(s.gram || []).length) errs.push(`${ws}: 해설(gram) 없음`);
    (s.notes || []).forEach((n) => { if (!BU.KINDS[n.k]) errs.push(`${ws}: 노트 분류 ${n.k} 없음`); if (!n.t || !n.m) errs.push(`${ws}: 노트 t/m 없음`); });
    if (/\s/.test(plain(s.r))) errs.push(`${ws}: 띄어쓰기가 들어 있음 「${plain(s.r)}」`);
    if (/[,.;?!:]/.test(plain(s.r))) errs.push(`${ws}: 영문 문장부호가 들어 있음(，。；？！：로) 「${plain(s.r)}」`);
    if (i > 0) {
      // 앞 단계의 새 덩어리가 이 단계 문장에 남아 있는가(바뀌었으면 경고만)
      fresh(D.steps[i - 1].r).forEach((f) => { if (!plain(s.r).includes(f.t)) warn.push(`${ws}: 앞 단계 덩어리 「${f.t}」가 바뀜`); });
    }
  });
  const fin = plain(D.steps[D.steps.length - 1].r);
  const joined = D.quiz.blocks.join("");
  // 같은 글자가 완성 문장에 두 번 나오는 짧은 덩어리 → 색이 앞쪽에 잘못 입혀질 수 있다
  const all = D.steps.flatMap((s) => fresh(s.r)).map((f) => f.t).sort((a, b) => b.length - a.length);
  // 어느 단계의 덩어리든 완성 문장에 그대로 남아 있어야 색이 입혀진다(중간에 말이 끼어들 곳은 미리 나눠 둔다)
  all.forEach((t) => { if (!fin.includes(t)) errs.push(`${w}: 덩어리 「${t}」가 완성 문장에 그대로 남아 있지 않음 — 끼워 넣는 자리에서 덩어리를 미리 나눌 것`); });
  all.forEach((t) => { if (fin.split(t).length > 2) warn.push(`${w}: 덩어리 「${t}」가 완성 문장에 두 번 이상 나옴(색은 맨 앞 것에 입혀진다. 앞 것이 그 덩어리면 괜찮다)`); });
  if (process.argv.includes("--py")) {
    const py = ctx.pinyinPro; if (BU.PY) py.customPinyin(BU.PY);
    console.log(`\n${w} ${D.title}\n  ${fin}\n  ${py.pinyin(fin)}`);
  }
  if (fin !== joined) errs.push(`${w} 퀴즈: 블록 「${joined}」\n      ≠ 완성 「${fin}」`);
  D.quiz.orders.forEach((o) => {
    if (o.length !== D.quiz.blocks.length || [...o].sort((a, b) => a - b).some((x, k) => x !== k)) errs.push(`${w} 퀴즈: 순서 ${o} 이상`);
  });
});
if (warn.length) console.log("참고 " + warn.length + "개\n- " + warn.join("\n- "));
if (errs.length) { console.log("문제 " + errs.length + "개\n- " + errs.join("\n- ")); process.exit(1); }
BU.TRACKS.forEach((T) => {
  const n = seen[T.id] || 0;
  if (n > T.total) console.log(`경고: [${T.name}] 원고 ${n}회차가 total ${T.total}보다 많습니다(data.js의 total을 올리세요)`);
  else if (n < T.total) console.log(`참고: [${T.name}] ${n}회차뿐입니다(전체 ${T.total}) — 나머지는 「준비 중」으로 보입니다`);
});
console.log(`통과: ${BU.DAYS.length}회차, 단계 ${BU.DAYS.reduce((a, d) => a + d.steps.length, 0)}개 — ` +
  BU.TRACKS.map((T) => `${T.name} ${seen[T.id] || 0}`).join(" · "));
