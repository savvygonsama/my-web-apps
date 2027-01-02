/* BUILD-UP 中文 — 화면 (영어판 buildup/js/app.js를 중국어에 맞춘 것)

   영어판과 다른 점
   - 글자마다 병음을 위에 단다(ruby). 병음은 vendor/pinyin-pro.js가 문장 전체를 한 번에 읽어 만든다(앞뒤 글자를 보고 다음자를 고른다).
     틀리게 읽는 말은 data.js의 BU.PY에 적어 고친다. 병음은 「병음」 단추로 끄고 켠다. 성조 색은 茶馆과 같다.
   - 길이는 단어 수가 아니라 글자 수(한자)로 센다. 끊어 읽기는 ，；。？！ 같은 중국어 문장부호에서 끊는다.
   - 조립 퀴즈 블록은 띄어쓰기 없이 이어 붙인다. 음성은 기기의 중국어(보통화) 음성.
   - 기록 열쇠 앞머리(bz1-)와 캐시 이름(buildupzh-)이 영어판과 다르다. 같은 주소에 살아도 기록이 섞이지 않는다.

   훈련 구조는 스틸링고 한문장을 따른다.
     시작 → (지난 회차 완성 문장 한 번) → [문장마다 3번 따라 읽기 + 바로 아래 해설] × 단계 수 → 조립 퀴즈 → 완성 문장 3번 → 끝
   - 뼈대 문장 하나에서 출발해 단계마다 덩어리를 하나씩 붙인다. 마지막엔 두세 문장이 된다.
   - ← 앞 문장 · 다음 문장 → 으로 언제든 오간다. 3번을 채우지 않아도 된다. 문장마다 따라 읽은 횟수는 남는다.
   - 📌 여기까지 저장하면 홈의 「이어서 하기」로 그 문장부터. 화면을 덮거나 앱을 내려도 자리는 남는다.
   - 끝내면 다음 회차가 바로 열린다. 앞 회차를 건너뛰고 뒤로 가는 것만 막는다. 끝낸 회차는 언제든 다시.
   - 카테고리(BU.TRACKS: 일상 회화·비즈니스 회화·시사·논지)는 홈의 탭으로 고른다. 진도와 잠금은 카테고리마다 따로다.
     기록 열쇠: 시사·논지는 예전 그대로 "1"~"30", 다른 카테고리는 "daily:1"처럼 앞에 이름을 붙인다(예전 기록이 그대로 남는다).
   음성·속도·자동 진행·설치 안내는 영어판과 같다(기기의 중국어 음성). */
(function () {
"use strict";

/* ---------- 저장 ---------- */
const K = "bz1-";
const store = {
  get(k, d){ try{ const v = localStorage.getItem(K+k); return v===null? d : JSON.parse(v); }catch(e){ return d; } },
  set(k, v){ try{ localStorage.setItem(K+k, JSON.stringify(v)); return true; }catch(e){ toast("저장 공간이 부족합니다"); return false; } }
};
const S = {
  done: store.get("done", {}),       // {열쇠: "YYYY-MM-DD"} 처음 끝낸 날. 열쇠는 keyOf(track, day)
  cur:  store.get("cur", null),      // 하던 훈련 {track,day,i,reps,plan,review,picked,order,miss}
  cfg:  store.get("cfg", { rate: 0.9, reps: 3, intro: false, py: true })
};
if(S.cur && !S.cur.track) S.cur.track = "core";   // 카테고리가 생기기 전에 저장한 자리
function save(){ store.set("done", S.done); store.set("cur", S.cur); store.set("cfg", S.cfg); }

/* ---------- utils ---------- */
const $ = s => document.querySelector(s);
const esc = s => String(s==null?"":s).replace(/[&<>"]/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const today = () => { const d = new Date(); return d.getFullYear()+"-"+String(d.getMonth()+1).padStart(2,"0")+"-"+String(d.getDate()).padStart(2,"0"); };
function toast(m){ const t=$("#toast"); t.textContent=m; t.classList.add("on"); clearTimeout(t._x); t._x=setTimeout(()=>t.classList.remove("on"),2200); }
/* 카테고리 */
const tk = D => D.track || "core";
const trackOf = id => BU.TRACKS.find(t => t.id === id) || BU.TRACKS.find(t => t.id === "core");
const keyOf = (track, n) => track === "core" ? String(n) : track + ":" + n;
const daysOf = track => BU.DAYS.filter(D => tk(D) === track);
const dayOf = (n, track) => BU.DAYS.find(d => d.day === n && tk(d) === (track || "core"));
const isDone = (track, n) => !!S.done[keyOf(track, n)];
const doneCount = track => daysOf(track).filter(D => isDone(track, D.day)).length;
const nextDay = track => { const T = trackOf(track); for(let i=1;i<=T.total;i++) if(!isDone(track, i)) return i; return T.total+1; };
/* 고른 탭. 처음 연 사람은 첫 탭(일상 회화), 카테고리가 생기기 전의 시사·논지 기록(열쇠가 숫자)이 있는 사람은 시사·논지.
   한 번 정하면 cfg.track에 남겨 둔다(다른 카테고리 기록이 생겨도 탭이 저절로 바뀌지 않게) */
function curTrack(){
  if(!BU.TRACKS.some(t => t.id === S.cfg.track)){
    S.cfg.track = Object.keys(S.done).some(k => /^\d+$/.test(k)) || (S.cur && S.cur.track === "core") ? "core" : BU.TRACKS[0].id;
    save();
  }
  return S.cfg.track;
}
const curDay = () => dayOf(S.cur.day, S.cur.track);
const doneToday = () => Object.values(S.done).includes(today());
const READS = 3;

/* ---------- 음성 (TTS) — ROUNDTABLE과 같은 방식 ---------- */
let VOICES = [];
function loadVoices(){
  const all = window.speechSynthesis ? speechSynthesis.getVoices() : [];
  VOICES = all.filter(v=>/^zh(-|_|$)/i.test(v.lang) || /chinese|中文|普通话|mandarin/i.test(v.name));
  if(!VOICES.length) VOICES = all;
}
if(window.speechSynthesis){ loadVoices(); speechSynthesis.onvoiceschanged = ()=>{ loadVoices(); }; }
function pickVoice(){
  let v = VOICES.find(x=>x.name===S.cfg.voice);
  if(!v){
    /* 보통화(zh-CN) 먼저, 광둥어(zh-HK)·대만(zh-TW)은 뒤로 */
    const cn = VOICES.filter(x=>/zh[-_]CN|cmn|mandarin|普通话/i.test(x.lang+" "+x.name));
    const f = cn.filter(x=>/xiaoxiao|xiaoyi|tingting|yaoyao|huihui|female|女/i.test(x.name));
    v = f[0] || cn[0] || VOICES.find(x=>!/HK|TW|yue|cantonese/i.test(x.lang+" "+x.name)) || VOICES[0];
  }
  return v;
}
let autoTok = null;
function stopSpeak(){ autoTok=null; if(window.speechSynthesis) speechSynthesis.cancel();
  document.querySelectorAll(".chunk.on").forEach(x=>x.classList.remove("on")); }
function speak(text, rate, cb){
  if(!window.speechSynthesis){ toast("이 브라우저는 음성 재생을 지원하지 않습니다"); cb&&cb(); return; }
  speechSynthesis.cancel();
  const u = new SpeechSynthesisUtterance(text);
  const v = pickVoice(); if(v){ u.voice=v; u.lang=v.lang; } else u.lang="zh-CN";
  u.rate = rate || S.cfg.rate; u.pitch = 1.0;
  u.onend = ()=> cb && cb();
  u.onerror = ()=> cb && cb();
  speechSynthesis.speak(u);
}

/* 끊어 읽기 — 중국어판. 띄어쓰기가 없으니 문장부호(，；。？！：、)에서만 끊는다.
   조각을 먼저 문장부호 단위로 자르고, 너무 짧은 조각은 앞뒤와 붙여 한 줄 6~16자 안팎이 되게 한다. */
function chunkify(s){
  const text = String(s).trim();
  const parts = text.match(/[^，；。？！：、]+[，；。？！：、」”]*/g) || [text];
  const len = t => (t.match(/[\u4e00-\u9fff]/g) || []).length;
  const out = [];
  parts.forEach(p => {
    const last = out[out.length-1];
    if(last !== undefined && (len(last) < 6 || len(p) < 4) && len(last) + len(p) <= 18 && !/[。？！]$/.test(last)) out[out.length-1] = last + p;
    else out.push(p);
  });
  if(out.length > 1 && len(out[out.length-1]) < 4 && !/[。？！]$/.test(out[out.length-2])) { const t = out.pop(); out[out.length-1] += t; }
  return out;
}

/* ---------- 병음 (pinyin-pro) ----------
   문장 전체를 한 번에 넘겨 글자마다 {origin, pinyin, num}을 받는다. 틀리게 읽는 말은 BU.PY로 고친다. */
const PP = window.pinyinPro;
if(PP && BU.PY && PP.customPinyin) PP.customPinyin(BU.PY);
const PYCACHE = {};
function pyOf(text){
  if(PYCACHE[text]) return PYCACHE[text];
  let arr = [];
  try{ arr = PP ? PP.pinyin(text, { type:"all" }) : []; }catch(e){ arr = []; }
  const chars = Array.from(text);
  if(arr.length !== chars.length) arr = chars.map(c => ({ origin:c, pinyin:"", num:0 }));
  return (PYCACHE[text] = arr);
}
/* text를 글자마다 <ruby>로. off: 병음을 숨길 때도 줄 높이를 맞추려고 rt는 늘 넣고 CSS로 감춘다 */
function rubyHTML(text, pys, from){
  const chars = Array.from(text); let h = "";
  chars.forEach((c, k) => {
    const p = pys[from + k];
    if(p && p.pinyin && /[\u4e00-\u9fff]/.test(c)) h += '<ruby>'+esc(c)+'<rt class="t'+(p.num||5)+'">'+esc(p.pinyin)+'</rt></ruby>';
    else h += esc(c);
  });
  return h;
}
const rubyText = t => rubyHTML(t, pyOf(t), 0);

/* ---------- 문장 표기: {역할:새로 붙은 덩어리} ---------- */
const plain = r => r.replace(/\{\w+:/g, "").replace(/\}/g, "");
function parse(raw){
  const out = [], re = /\{(\w+):([^}]*)\}/g;
  let last = 0, m;
  while((m = re.exec(raw))){
    if(m.index > last) out.push({ t: raw.slice(last, m.index) });
    out.push({ t: m[2], role: m[1], fresh: true });
    last = re.lastIndex;
  }
  if(last < raw.length) out.push({ t: raw.slice(last) });
  return out;
}
/* 완성 문장: 그날 붙인 덩어리를 모두 찾아 색을 입힌다(긴 덩어리부터) */
function fullSegs(D){
  const spans = [];
  D.steps.forEach(s => parse(s.r).forEach(p => { if(p.role) spans.push(p); }));
  spans.sort((a,b) => b.t.length - a.t.length);
  let segs = [{ t: plain(D.steps[D.steps.length-1].r) }];
  spans.forEach(sp => {
    for(let i=0;i<segs.length;i++){
      const g = segs[i]; if(g.role) continue;
      const at = g.t.indexOf(sp.t); if(at < 0) continue;
      const parts = [];
      if(at > 0) parts.push({ t: g.t.slice(0, at) });
      parts.push({ t: sp.t, role: sp.role });
      if(at + sp.t.length < g.t.length) parts.push({ t: g.t.slice(at + sp.t.length) });
      segs.splice(i, 1, ...parts); break;
    }
  });
  return segs;
}
function sentHTML(segs, o){
  o = o || {};
  const text = segs.map(p => p.t).join(""), pys = pyOf(text);
  let at = 0;
  return segs.map(p => {
    const h = rubyHTML(p.t, pys, at); at += Array.from(p.t).length;
    if(!p.role || (o.onlyFresh && !p.fresh)) return h;
    return '<span class="blk c-'+BU.ROLES[p.role].c+(o.onlyFresh?' grow':'')+'">'+h+'</span>';
  }).join("");
}
function chipsHTML(segs, withText){
  /* withText: 이번 단계에 새로 붙은 덩어리를 역할별로 묶어 글자까지 보여 준다(나눠 둔 덩어리는 … 로 잇는다)
     아니면: 완성 문장에 쓰인 역할 이름만 */
  const groups = [];
  segs.filter(p => p.role && (!withText || p.fresh)).forEach(p => {
    const g = groups.find(x => x.role === p.role);
    if(g) g.t.push(p.t.trim()); else groups.push({ role: p.role, t: [p.t.trim()] });
  });
  return '<div class="legend">'+groups.map(g => {
    const txt = g.t.join(" … ").replace(/^[，；,;]\s*/, "").replace(/[，；]$/, "");
    return '<span class="chip c-'+BU.ROLES[g.role].c+'">'+BU.ROLES[g.role].name+
      (withText ? '<i>'+esc(txt.length>20 ? txt.slice(0,19)+"…" : txt)+'</i>' : '')+'</span>';
  }).join("")+'</div>';
}
const finalText = D => plain(D.steps[D.steps.length-1].r);
/* 길이는 한자 수로 센다 */
const words = s => (String(s).match(/[\u4e00-\u9fff]/g) || []).length;

/* ---------- 훈련 계획 ---------- */
function buildPlan(D){
  const plan = [{ t:"start" }];
  const prev = dayOf(D.day - 1, tk(D));
  if(prev && isDone(tk(D), prev.day)) plan.push({ t:"warm" });
  D.steps.forEach((_, i) => plan.push({ t:"read", s:i }));
  plan.push({ t:"quiz" }, { t:"final" }, { t:"done" });
  return plan;
}
function startDay(n, review, track){
  track = track || curTrack();
  const D = dayOf(n, track); if(!D) return;
  stopSpeak();
  if(S.cur && S.cur.day === n && S.cur.track === track){ go("session"); return; }    // 멈춘 자리가 있으면 그 자리부터
  S.cfg.track = track;    // 훈련을 마치고 홈에 오면 이 카테고리 탭
  S.cur = { track, day:n, i:0, reps:{}, plan:buildPlan(D), review:!!review, picked:[], order:null, miss:0 };
  save(); go("session");
}
function step(d){
  stopSpeak();
  S.cur.i = Math.max(0, Math.min(S.cur.plan.length-1, S.cur.i + d));
  save(); go("session");
}
/* 여기까지 하고 저장 — 저장됐는지 읽어 보고 나서 알린다(ROUNDTABLE과 같다) */
function saveAndExit(){
  stopSpeak(); save();
  const kept = store.get("cur", null);
  toast(kept ? "여기까지 저장했습니다. 다음에 열면 이어집니다."
             : "저장하지 못했습니다. 브라우저 저장 공간을 확인해 주세요.");
  go("home");
}
document.addEventListener("visibilitychange", ()=>{ if(document.hidden && view==="session") save(); });
window.addEventListener("pagehide", ()=>{ if(view==="session") save(); });

/* ---------- 라우팅 ---------- */
let view = "home";
function go(v, keepScroll){
  view = v;
  if(!keepScroll) window.scrollTo(0, 0);
  $("#footbar").classList.remove("on");
  if(v === "session" && S.cur) return renderSession();
  view = "home";
  renderHome();
}

/* ---------- 홈 ---------- */
function renderHome(){
  const track = curTrack(), T = trackOf(track);
  const n = doneCount(track), nx = nextDay(track), D = dayOf(nx, track);
  const C = S.cur && S.cur.plan[S.cur.i].t !== "done" ? S.cur : null;
  const here = C && C.track === track ? C : null;          // 이 탭에서 하던 훈련
  let h = "";
  if(!S.cfg.intro) h += introHTML();
  h += '<div class="tabs" role="tablist">'+BU.TRACKS.map(t =>
         '<button class="tab'+(t.id===track?' on':'')+'" role="tab" aria-selected="'+(t.id===track)+'" data-track="'+t.id+'">'+
         esc(t.name)+'<small>'+doneCount(t.id)+' / '+t.total+(C && C.track===t.id ? ' · 이어서' : '')+'</small></button>').join("")+'</div>';
  h += '<div class="trackdesc"><span class="tag">'+esc(T.level)+'</span> '+esc(T.desc)+'</div>';
  h += '<div class="hd" style="margin-top:14px"><small>'+esc(T.en)+' · 하루 한 회차 권장</small>'+esc(T.name)+' '+n+' / '+T.total+' 회차 완료</div>';
  if(C){
    const X = curDay(), it = C.plan[C.i], CT = trackOf(C.track);
    const where = it.t==="read" ? (it.s+1)+"번째 문장" : it.t==="quiz" ? "조립 퀴즈" : it.t==="final" ? "완성 문장" : "시작";
    h += '<div class="card resume"><b>📌 이어서 하기</b>'+
         '<div class="sub" style="margin:4px 0 10px">'+esc(CT.name)+' DAY '+C.day+' · '+esc(X.title)+' — '+where+'에서 멈췄습니다.</div>'+
         '<button class="btn acc" id="goResume">이어서 하기 →</button></div>';
  }
  if(nx > T.total){
    h += '<div class="today"><span class="tag">COMPLETE</span><h2>'+T.total+' build-ups, done.</h2>'+
         '<div class="kotitle">'+esc(T.name)+' '+T.total+'회차를 모두 끝냈습니다. 아래 목록에서 언제든 다시 해 보거나, 위 탭에서 다른 카테고리를 골라 보세요.</div></div>';
  }else if(D && !(here && here.day === nx)){
    const first = plain(D.steps[0].r), fin = finalText(D);
    const label = n===0 ? "첫 회차 시작" : doneToday() ? "다음 회차 바로 하기" : "오늘 훈련 시작";
    h += '<div class="today">'+
         '<span class="tag">DAY '+D.day+'</span> <span class="tag r">'+esc(D.cat)+'</span>'+
         '<h2>'+esc(D.title)+'</h2><div class="kotitle">'+esc(D.titleKo)+'</div>'+
         '<p class="seed">'+rubyText(first)+'</p><p class="grow">→ '+D.steps.length+'단계를 거쳐 '+words(fin)+'자, '+sentCount(fin)+'문장으로</p>'+
         '<div class="row"><button class="btn'+(here?' ghost':' acc')+'" id="goSess">'+label+' →</button>'+
         '<span class="sub">오늘의 문형: '+esc(D.gist)+'</span></div>'+
         (doneToday() ? '<div class="sub" style="margin-top:10px">오늘 한 회차는 끝냈습니다. 하루 한 회차를 권하지만, 더 하고 싶으면 바로 이어서 해도 됩니다.</div>' : '')+
         '</div>';
  }
  h += '<button class="btn ghost wide" id="installBig" hidden>📲 앱으로 설치하기<small>홈 화면에 아이콘 · 인터넷 없이도 열림</small></button>';
  h += '<div class="hd"><small>Curriculum</small>'+esc(T.name)+' 회차 목록</div><div class="sub">완성 문장이 위에서 아래로 보입니다. 끝낸 회차는 눌러서 언제든 다시 할 수 있습니다.</div><div class="dlist">';
  const list = daysOf(track);
  list.forEach(X => {
    const d = X.day, done = isDone(track, d), open = done || d === nx;
    const st = here && here.day===d ? '<span class="st now">이어서</span>' : done ? '<span class="st ok">완료 ✓</span>' :
               open ? '<span class="st next">'+(n===0?"시작":"다음")+'</span>' : '<span class="st lock">🔒</span>';
    h += '<div class="ditem'+(open?'':' locked')+'"'+(open?' data-day="'+d+'" role="button" tabindex="0"':'')+'>'+
         '<div class="num">'+d+'</div><div class="t"><b>'+esc(X.title)+'</b> <span class="tk">· '+esc(X.titleKo)+'</span>'+
         '<span class="fin">'+esc(firstSentence(finalText(X)))+'</span></div>'+st+
         (done?'<button class="play" data-say="'+d+'" aria-label="듣기">▶</button>':'')+'</div>';
  });
  if(list.length < T.total) h += '<div class="ditem locked"><div class="num">…</div><div class="t"><b>'+(list.length+1)+'~'+T.total+'회차</b><span class="fin">준비 중</span></div></div>';
  h += '</div>';
  $("#view").innerHTML = h;
  const on = (id, fn) => { const el = document.getElementById(id); if(el) el.onclick = fn; };
  on("goResume", ()=> go("session"));
  on("goSess", ()=> startDay(nx, false, track));
  on("introOk", ()=>{ S.cfg.intro = true; save(); go("home"); });
  document.querySelectorAll(".tab[data-track]").forEach(b => b.onclick = ()=>{
    if(b.dataset.track === track) return;
    stopSpeak(); S.cfg.track = b.dataset.track; save(); renderHome();
  });
  document.querySelectorAll(".ditem[data-day]").forEach(el => {
    const open = ()=>{ const d = +el.dataset.day; startDay(d, isDone(track, d), track); };
    el.onclick = e => { if(!e.target.closest(".play")) open(); };
    el.onkeydown = e => { if(e.key==="Enter") open(); };
  });
  document.querySelectorAll("[data-say]").forEach(b => b.onclick = e => { e.stopPropagation(); speak(finalText(dayOf(+b.dataset.say, track)), S.cfg.rate); });
  Install.attach();
}
const firstSentence = s => { const m = s.match(/^.*?[。？！；]/); return m && m[0].length < s.length ? m[0].replace(/；$/, "")+" …" : s; };
const sentCount = s => (s.match(/[。？！]/g) || []).length || 1;
function introHTML(){
  const D = daysOf(BU.TRACKS[0].id)[0] || BU.DAYS[0];
  const demo = D ? D.steps.slice(0,3).map(s=>'<div class="from" style="color:var(--ink)">'+sentHTML(parse(s.r),{onlyFresh:true})+'</div>').join("") : "";
  return '<div class="card" style="margin-top:20px">'+
    '<div class="hd" style="margin:0 0 8px"><small>How it works</small>뼈대 한 문장에서 두세 문장까지</div>'+
    demo+'<div class="sub" style="margin:6px 0 12px">⋯ 덩어리를 하나씩 붙여 두세 문장까지. 중국어는 꾸밈말이 앞에 붙으니 덩어리가 문장 한가운데에도 끼어듭니다</div>'+
    '<ol class="sub" style="padding-left:20px;margin:0 0 12px;line-height:1.9">'+
    '<li><b>뼈대 문장에서 출발</b> — 주어와 술어만 있는 문장부터</li>'+
    '<li><b>덩어리를 하나씩</b> — 때·이유·조건·양보·꾸밈(的)·두 번째 문장을 차례로 붙입니다</li>'+
    '<li><b>문장마다 3번</b> — 천천히(0.7x) → 보통 속도 → 소리와 동시에. 병음은 「병음」 단추로 끄고 켭니다</li>'+
    '<li><b>바로 아래에서 해설</b> — 이번에 붙인 덩어리가 하는 일과 표현 노트</li>'+
    '<li><b>조립하고 통으로</b> — 완성 문장을 블록으로 맞추고 처음부터 끝까지 3번</li></ol>'+
    '<div class="sub" style="margin-bottom:12px">영어판 BUILD-UP과 같은 장면·같은 흐름을 중국어로 옮겼습니다. 카테고리는 위 탭에서 고릅니다. 일상 회화(HSK 3~4) · 비즈니스 회화(HSK 4~5) · 시사·논지(HSK 5~6), 진도는 카테고리마다 따로 남습니다. 소리는 기기의 중국어 음성으로 나옵니다.</div>'+
    '<button class="btn ghost sm" id="introOk">알겠습니다</button></div>';
}

/* ---------- 세션 ---------- */
const GUIDE = [["1번째","천천히 듣고 따라 읽기 — 「천천히 0.7x」를 권합니다"],["2번째","보통 속도로 따라 읽기"],["3번째","소리와 동시에 겹쳐 읽기"]];
function dotsHTML(n){ return Array.from({length:READS},(_,k)=>'<span class="dot '+(k<n?"on":"")+'"></span>').join(""); }
function speedBar(){
  return '<span class="speedbar" id="spd">속도 '+[0.7,0.8,0.9,1.0].map(r=>
    '<button data-r="'+r+'" class="'+(Math.abs(S.cfg.rate-r)<0.01?"on":"")+'">'+r+'x</button>').join("")+'</span>'+
    '<span class="speedbar"><button id="pyBtn" class="'+(S.cfg.py!==false?"on":"")+'">병음 '+(S.cfg.py!==false?"켬":"끔")+'</button></span>';
}
function applyPy(){ document.documentElement.classList.toggle("nopy", S.cfg.py === false); }
function bindSpeed(){
  const pb = $("#pyBtn");
  if(pb) pb.onclick = ()=>{ S.cfg.py = S.cfg.py === false; save(); applyPy();
    pb.classList.toggle("on", S.cfg.py); pb.textContent = "병음 "+(S.cfg.py?"켬":"끔"); };
  document.querySelectorAll("#spd button").forEach(b=> b.onclick = ()=>{
    S.cfg.rate = +b.dataset.r; save();
    document.querySelectorAll("#spd button").forEach(x=>x.classList.toggle("on", x===b));
  });
}
function shadowControls(text, reps){
  const chunks = words(text) >= 14 ? chunkify(text) : [];
  return (chunks.length > 1 ? '<div class="chunks"><div class="sub">덩어리로 끊어 읽기 — 줄을 누르면 그 부분만 들립니다</div>'+
            chunks.map((c,ci)=>'<div class="chunk" data-c="'+ci+'">'+rubyText(c)+'</div>').join("")+'</div>' : '')+
    '<div class="rule"></div>'+
    '<div class="guide">'+(reps>=READS ? '<b>3번 끝</b>더 읽어도 좋고, 다음 문장으로 가도 됩니다' : '<b>'+GUIDE[reps][0]+'</b>'+GUIDE[reps][1])+'</div>'+
    '<div class="row"><button class="btn" id="pLine">듣기 ▶</button>'+
    '<button class="btn ghost sm" id="pSlow">천천히 0.7x</button>'+
    '<button class="btn ghost sm" id="pAuto">자동 진행 ▶▶</button>'+
    '<span style="flex:1"></span><span class="counter" id="dots">'+dotsHTML(reps)+'</span></div>'+
    '<div class="row" style="margin-top:10px">'+speedBar()+'</div>';
}
function bumpRep(){
  const C = S.cur; C.reps[C.i] = Math.min(9, (C.reps[C.i]||0)+1);
  const n = C.reps[C.i], dots = $("#dots");
  if(dots) dots.innerHTML = dotsHTML(n);
  const g = document.querySelector(".guide");
  if(g) g.innerHTML = n>=READS ? '<b>3번 끝</b>더 읽어도 좋고, 다음 문장으로 가도 됩니다' : '<b>'+GUIDE[n][0]+'</b>'+GUIDE[n][1];
  save();
}
function bindShadow(text, chunks){
  const play = rate => { stopSpeak(); bumpRep(); speak(text, rate); };
  $("#pLine").onclick = ()=> play();
  $("#pSlow").onclick = ()=> play(0.7);
  $("#pAuto").onclick = ()=>{ if(autoTok){ stopSpeak(); $("#pAuto").textContent = "자동 진행 ▶▶"; } else autoRun(); };
  const cs = chunkify(text);
  document.querySelectorAll(".chunk").forEach(el => el.onclick = ()=>{
    stopSpeak(); el.classList.add("on");
    speak(cs[+el.dataset.c], Math.min(S.cfg.rate, 0.9), ()=> el.classList.remove("on"));
  });
  bindSpeed();
}
/* 자동 진행 — 재생 → 따라 읽을 여유 → 재생 … 3번 채우면 다음 문장 (ROUNDTABLE과 같은 리듬) */
function autoRun(){
  const token = {}; autoTok = token;
  const b = $("#pAuto"); if(b){ b.textContent = "■ 자동 정지"; b.classList.remove("ghost"); }
  const gap = t => Math.max(1200, words(t) * 260);
  (function run(){
    if(autoTok!==token) return;
    const C = S.cur, it = C.plan[C.i];
    if(it.t!=="read" && it.t!=="final"){ autoTok=null; return; }
    const text = it.t==="read" ? plain(curDay().steps[it.s].r) : finalText(curDay());
    if((C.reps[C.i]||0) >= READS){
      if(it.t==="final"){ autoTok=null; renderSession(true); toast("3번 끝 — 아래 「다음」으로 마무리하세요"); return; }
      C.i++; save(); renderSession(true);
      const nt = C.plan[C.i].t;
      if(nt==="read" || nt==="final"){ autoTok = token; const b2=$("#pAuto"); if(b2){ b2.textContent="■ 자동 정지"; b2.classList.remove("ghost"); } setTimeout(run, 600); }
      else { autoTok=null; toast("문장 쌓기 끝 — 조립 퀴즈로 넘어왔습니다"); }
      return;
    }
    const slow = (C.reps[C.i]||0) === 0;
    bumpRep();
    speak(text, slow ? 0.7 : S.cfg.rate, ()=>{
      if(autoTok!==token) return;
      setTimeout(run, gap(text) * (slow ? 1.3 : 1));
    });
  })();
}

function renderSession(keepScroll){
  const C = S.cur, D = curDay(), it = C.plan[C.i];
  if(!D){ S.cur = null; save(); go("home"); return; }
  if(it.t === "done") return renderDone();
  if(!keepScroll) window.scrollTo(0,0);
  const reps = C.reps[C.i] || 0;
  const bar = '<div class="steps">'+C.plan.slice(0,-1).map((_,k)=>'<div class="'+(k<C.i?"past":k===C.i?"on":"")+'"></div>').join("")+'</div>';
  const head = (name, em) => '<div class="sesshead"><span class="tag">DAY '+D.day+'</span><span class="stepname">'+name+(em?'<em>'+em+'</em>':'')+'</span></div>';
  let h = bar, after = null;

  if(it.t === "start"){
    h += head("시작", C.review ? "다시 하기" : "");
    h += '<div class="today"><span class="tag">'+esc(trackOf(C.track).name)+'</span> <span class="tag r">'+esc(D.cat)+'</span> <span class="tag">'+esc(D.level||"B2")+'</span>'+
         '<h2>'+esc(D.title)+'</h2><div class="kotitle">'+esc(D.titleKo)+'</div>'+
         '<div class="sub"><b>오늘의 문형</b> · '+esc(D.gist)+'</div>'+
         '<div class="rule"></div><div class="sub">뼈대 문장</div><p class="seed" style="margin-top:4px">'+rubyText(plain(D.steps[0].r))+'</p>'+
         '<div class="sub">→ '+D.steps.length+'단계를 거쳐 '+words(finalText(D))+'자로 늘어납니다. 아래 「다음 문장 →」으로 시작하세요.</div></div>';
  }

  if(it.t === "warm"){
    const P = dayOf(C.day-1, C.track), text = finalText(P);
    h += head("지난 회차 완성 문장", "한 번 듣고 따라 읽기");
    h += '<div class="shadowbox"><div class="lbl">DAY '+P.day+' · '+esc(P.title)+'</div>'+
         '<div class="bigen">'+sentHTML(fullSegs(P))+'</div><div class="bigko">'+esc(P.steps[P.steps.length-1].ko)+'</div>'+
         shadowControls(text, reps)+'</div>';
    after = ()=> bindShadow(text);
  }

  if(it.t === "read"){
    const st = D.steps[it.s], segs = parse(st.r), text = plain(st.r);
    h += head("문장 "+(it.s+1)+" / "+D.steps.length, it.s===0 ? "뼈대 문장" : words(text)+"자");
    h += '<div class="shadowbox"><div class="lbl">'+(it.s===0?"STEP 1 · 뼈대":"STEP "+(it.s+1)+" · 새로 붙은 덩어리")+'</div>'+
         chipsHTML(segs, true)+
         '<div class="bigen">'+sentHTML(segs,{onlyFresh:true})+'</div><div class="bigko">'+esc(st.ko)+'</div>'+
         shadowControls(text, reps)+'</div>';
    h += explHTML(st);
    h += '<div class="sub" style="margin-top:14px">스페이스바 = 듣기 · Enter = 다음 문장</div>';
    after = ()=> bindShadow(text);
  }

  if(it.t === "quiz"){
    const Q = D.quiz;
    if(!C.order){ C.order = shuffle(Q.blocks.map((_,k)=>k)); save(); }
    const picked = C.picked || [], complete = picked.length === Q.blocks.length;
    h += head("조립 퀴즈", "완성 문장을 블록으로");
    h += '<div class="shadowbox"><div class="lbl">ASSEMBLE</div><div class="bigko" style="margin-top:6px">'+esc(D.steps[D.steps.length-1].ko)+'</div>'+
         '<div class="slots'+(complete?" ok":"")+'">'+(picked.map(k=>'<span>'+esc(Q.blocks[k])+'</span>').join("") || '<span class="ph">블록을 순서대로 눌러 주세요</span>')+'</div>'+
         '<div class="pool">'+C.order.map(k=>'<button class="opt" data-k="'+k+'" '+(picked.includes(k)?"disabled":"")+'>'+esc(Q.blocks[k])+'</button>').join("")+'</div>'+
         '<div class="row">'+(picked.length && !complete ? '<button class="btn ghost sm" id="undo">↩ 하나 되돌리기</button>' : '')+
         (complete ? '<span class="sub" style="color:var(--ok);font-weight:700">완성! 아래 「다음 문장 →」으로 통째로 읽기</span>' :
           C.miss ? '<span class="sub">문장 순서를 떠올려 보세요. 뼈대(주어+동사)가 어디였는지부터.</span>' : '')+'</div></div>';
    after = ()=>{
      document.querySelectorAll(".pool .opt").forEach(b=> b.onclick = ()=>{
        const k = +b.dataset.k, next = picked.concat(k);
        if(Q.orders.some(o=>next.every((x,j)=>o[j]===x))){ C.picked = next; save(); renderSession(true); }
        else { b.classList.add("ng"); setTimeout(()=>b.classList.remove("ng"),450); if(!C.miss){ C.miss=1; save(); renderSession(true); } }
      });
      const u = $("#undo"); if(u) u.onclick = ()=>{ C.picked = picked.slice(0,-1); save(); renderSession(true); };
    };
  }

  if(it.t === "final"){
    const segs = fullSegs(D), text = finalText(D);
    h += head("완성 문장", "처음부터 끝까지 3번");
    h += '<div class="shadowbox"><div class="lbl">FULL BUILD-UP · '+words(text)+'자</div>'+chipsHTML(segs,false)+
         '<div class="bigen">'+sentHTML(segs)+'</div><div class="bigko">'+esc(D.steps[D.steps.length-1].ko)+'</div>'+
         shadowControls(text, reps)+'</div>';
    after = ()=> bindShadow(text);
  }

  $("#view").innerHTML = h;
  renderFoot();
  if(after) after();
}
function explHTML(st){
  let h = '<div class="expl"><h4>🔍 이번에 붙인 것</h4>';
  (st.gram||[]).forEach(g=>{ h += '<div class="gram"><b>'+esc(g.t)+'</b><p>'+esc(g.d)+'</p></div>'; });
  if(st.notes && st.notes.length){
    h += '<div class="notes">'+st.notes.map(n=>'<div class="note"><b>'+esc(n.t)+'</b><span class="k">'+esc(BU.KINDS[n.k]||n.k)+'</span> — '+esc(n.m)+
         (n.tip?'<span class="tip">'+esc(n.tip)+'</span>':'')+'</div>').join("")+'</div>';
  }
  (st.trap||[]).forEach(t=>{ h += '<div class="trap"><p class="ng">✗ '+esc(t.ng)+'</p><p>'+esc(t.why)+'</p></div>'; });
  return h + '</div>';
}
function renderFoot(){
  const C = S.cur, last = C.i >= C.plan.length-2;
  let h = '<button class="btn ghost sm" id="fPrev"'+(C.i===0?" disabled":"")+'>← 앞 문장</button>';
  h += '<span class="sub" style="font-size:12px">'+(C.i+1)+'/'+(C.plan.length-1)+'</span><span class="sp"></span>';
  h += '<button class="btn ghost sm" id="fSave">📌 여기까지 저장</button>';
  h += '<button class="btn '+(last?"acc":"")+' sm" id="fNext">'+(C.i===0?"시작 →":last?"훈련 완료 ✓":"다음 문장 →")+'</button>';
  $("#footin").innerHTML = h;
  $("#footbar").classList.add("on");
  $("#fPrev").onclick = ()=> step(-1);
  $("#fSave").onclick = saveAndExit;
  $("#fNext").onclick = ()=> step(1);
}
function renderDone(){
  const C = S.cur, D = curDay(), track = C.track, T = trackOf(track);
  if(!C.review && !isDone(track, C.day)) S.done[keyOf(track, C.day)] = today();
  const segs = fullSegs(D), text = finalText(D);
  const reads = Object.values(C.reps).reduce((a,b)=>a+b,0);
  const nx = nextDay(track), N = dayOf(nx, track);
  S.cur = null; save();
  let h = '<div class="hd" style="margin-top:30px"><small>Session complete</small>DAY '+D.day+' 완성</div>'+
    '<div class="card"><div class="sub">뼈대</div><p class="from">'+rubyText(plain(D.steps[0].r))+'</p>'+
    '<p class="arrow">↓ 덩어리 '+(D.steps.length-1)+'개를 붙여서</p>'+
    '<div class="bigen">'+sentHTML(segs)+'</div>'+chipsHTML(segs,false)+
    '<div class="bigko">'+esc(D.steps[D.steps.length-1].ko)+'</div>'+
    '<div class="row" style="margin-top:12px"><button class="btn ghost sm" id="dPlay">다시 듣기 ▶</button></div>'+
    '<div class="streak"><div><b>'+words(text)+'</b><span>글자</span></div><div><b>'+reads+'</b><span>따라 읽은 횟수</span></div>'+
    '<div><b>'+doneCount(track)+'</b><span>'+esc(T.name)+' 완료</span></div></div></div>';
  if(D.day === T.total) h += '<div class="today"><span class="tag">COMPLETE</span><h2>'+T.total+' build-ups, done.</h2><div class="kotitle">'+esc(T.name)+' '+T.total+'회차를 다 쌓았습니다. 목록에서 언제든 다시 읽어 보거나, 홈의 탭에서 다른 카테고리로 넘어가 보세요.</div></div>';
  h += '<div class="card sub">내일 시작하기 전에 오늘 완성 문장을 <b>보지 않고</b> 한 번 말해 보세요. 덩어리 순서가 떠오르면 성공입니다.</div>';
  h += '<div class="row" style="margin-top:6px">'+(N ? '<button class="btn acc" id="dNext">다음 회차 바로 하기 → <small>DAY '+N.day+' · '+esc(N.title)+'</small></button>' : '')+
       '<button class="btn ghost" id="dHome">홈으로</button></div>';
  $("#view").innerHTML = h;
  $("#footbar").classList.remove("on");
  $("#dPlay").onclick = ()=> speak(text, S.cfg.rate);
  $("#dHome").onclick = ()=> go("home");
  const dn = $("#dNext"); if(dn) dn.onclick = ()=> startDay(N.day, false, track);
}
function shuffle(a){ a=a.slice(); for(let i=a.length-1;i>0;i--){ const j=Math.floor(Math.random()*(i+1)); [a[i],a[j]]=[a[j],a[i]]; } return a; }

/* 키보드 — ROUNDTABLE과 같다: 스페이스바 = 듣기, Enter = 다음 */
document.addEventListener("keydown", e=>{
  if(view!=="session" || !S.cur) return;
  if(e.target && /INPUT|TEXTAREA|BUTTON/.test(e.target.tagName) && e.code!=="Space" && e.code!=="Enter") return;
  const it = S.cur.plan[S.cur.i];
  if(e.code==="Space" && (it.t==="read" || it.t==="final" || it.t==="warm")){
    e.preventDefault(); const b = $("#pLine"); if(b) b.click();
  }
  if(e.code==="Enter"){ e.preventDefault(); step(1); }
});
$("#brand").onclick = ()=>{ if(view==="session") saveAndExit(); else go("home"); };

/* ---------- 화면 밝기: 휴대폰 설정을 따른다 ---------- */
function applyTheme(){
  const dark = window.matchMedia && matchMedia("(prefers-color-scheme: dark)").matches;
  document.documentElement.setAttribute("data-theme", dark ? "dark" : "light");
}
applyTheme(); applyPy();
if(window.matchMedia) matchMedia("(prefers-color-scheme: dark)").addEventListener?.("change", applyTheme);

/* ═══════════ 앱으로 설치하기 (ROUNDTABLE과 같다) ═══════════
   링크를 카카오톡·팀즈로 보내면 대개 그 앱 안의 브라우저로 열린다.
   거기서는 설치도 소리도 되지 않으므로, 그 경우를 가장 먼저 잡아 크롬·사파리로 넘긴다. */
const Install = (function(){
  if("serviceWorker" in navigator){
    window.addEventListener("load", ()=> navigator.serviceWorker.register("./sw.js").then(()=>{
      if(navigator.serviceWorker.controller) navigator.serviceWorker.controller.postMessage({type:"ensure-cache"});
    }).catch(()=>{}));
  }
  const UA = navigator.userAgent;
  const isIOS = /iPhone|iPad|iPod/i.test(UA) || (/Macintosh/.test(UA) && navigator.maxTouchPoints > 1);
  const isAndroid = /Android/i.test(UA);
  const isMobile = isIOS || isAndroid;
  const inApp = /KAKAOTALK|Teams|MSTeams|NAVER|Line\/|band|DaumApps|Instagram|FB_IAB|FBAN|FBAV|everytime/i.test(UA);
  const TARGET = isIOS ? "사파리" : "크롬";
  const TO = isIOS ? "사파리로" : "크롬으로";
  function copyLink(){
    const url = location.href;
    const done = ()=> toast("주소를 복사했습니다. " + TARGET + "에 붙여 넣어 주세요.");
    if(navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(url).then(done, done);
    else{
      const ta = document.createElement("textarea"); ta.value = url; ta.style.position = "fixed"; ta.style.opacity = "0";
      document.body.appendChild(ta); ta.select(); try{ document.execCommand("copy"); }catch(e){} document.body.removeChild(ta); done();
    }
  }
  function openOutside(){
    const url = location.href;
    if(/KAKAOTALK/i.test(UA)){ location.href = "kakaotalk://web/openExternal?url=" + encodeURIComponent(url); return; }
    if(isIOS){
      location.href = url.replace(/^https:/, "x-safari-https:").replace(/^http:/, "x-safari-http:");
      setTimeout(()=>{ if(!document.hidden) copyLink(); }, 1200); return;
    }
    if(isAndroid){
      location.href = "intent://" + url.replace(/^https?:\/\//, "") + "#Intent;scheme=" + location.protocol.replace(":", "") +
        ";package=com.android.chrome;S.browser_fallback_url=" + encodeURIComponent(url) + ";end";
      return;
    }
    window.open(url, "_blank");
  }
  if(inApp && isMobile){
    const box = $("#openChrome"); box.hidden = false;
    $("#ocApp").textContent = /KAKAOTALK/i.test(UA) ? "지금은 카카오톡 안에서 열려 있습니다." : "지금은 다른 앱 안에서 열려 있습니다.";
    $("#ocMsg").textContent = "여기서는 중국어 발음이 나오지 않고 설치도 되지 않습니다. " + TO + " 열면 소리가 납니다.";
    $("#ocGo").textContent = TO + " 열기";
    $("#ocGo").onclick = openOutside; $("#ocCopy").onclick = copyLink;
    $("#ocClose").onclick = ()=>{ box.hidden = true; };
  }
  const note = $("#installNote"), title = $("#installTitle"), steps = $("#installSteps"), nowBtn = $("#installNow");
  const standalone = window.matchMedia("(display-mode: standalone)").matches || navigator.standalone === true;
  let deferred = null;
  window.addEventListener("beforeinstallprompt", e=>{ e.preventDefault(); deferred = e; if(!note.hidden) open(); });
  window.addEventListener("appinstalled", ()=>{ $("#installBtn").hidden = true; const b=$("#installBig"); if(b) b.hidden = true; note.hidden = true; });
  function build(){
    if(inApp){
      title.textContent = "📲 먼저 브라우저로 열어 주세요";
      return "<p><b>지금 카카오톡·팀즈 같은 앱 안에서 열려 있습니다.</b> 여기서는 설치가 되지 않습니다.</p><ol>" +
        "<li>화면 <b>오른쪽 위 메뉴</b>(⋯ 또는 ⋮)를 누릅니다</li><li><b>「다른 브라우저로 열기」</b>를 고릅니다" +
        (isIOS ? " — 아이폰은 <b>Safari</b>" : isAndroid ? " — 안드로이드는 <b>Chrome</b>" : "") + "</li>" +
        "<li>열린 화면에서 이 안내가 다시 나오면 그대로 따라 하시면 됩니다</li></ol>";
    }
    if(isIOS){
      title.textContent = "📲 홈 화면에 추가하기";
      return "<p><b>아이폰 · 아이패드 (Safari)</b></p><ol><li>화면 <b>아래쪽 공유 버튼</b>(□ 위에 화살표)을 누릅니다</li>" +
        "<li>목록을 내려 <b>「홈 화면에 추가」</b>를 고릅니다</li><li>오른쪽 위 <b>「추가」</b>를 누르면 끝입니다</li></ol>";
    }
    if(isAndroid){
      title.textContent = "📲 앱으로 설치하기";
      return "<p><b>안드로이드 (Chrome)</b></p><ol>" + (deferred ? "<li>아래 <b>「지금 설치」</b> 버튼을 누릅니다</li>" :
        "<li>화면 <b>오른쪽 위 메뉴(⋮)</b>를 누릅니다</li><li><b>「앱 설치」</b> 또는 <b>「홈 화면에 추가」</b>를 고릅니다</li>") + "</ol>";
    }
    title.textContent = "📲 앱으로 설치하기";
    return "<p><b>컴퓨터 (Chrome · Edge)</b></p><ol>" + (deferred ? "<li>아래 <b>「지금 설치」</b> 버튼을 누릅니다</li>" : "") +
      "<li>주소창 오른쪽 끝의 <b>설치 아이콘</b>을 누릅니다</li><li>없으면 메뉴 → <b>「앱 설치」</b></li></ol>";
  }
  function open(){
    steps.innerHTML = build() + "<p>설치하면 아이콘을 눌러 주소창 없이 앱처럼 열리고, 인터넷이 끊겨도 계속 쓸 수 있습니다. 지금까지의 기록은 그대로 남습니다.</p>";
    nowBtn.hidden = !deferred; note.hidden = false;
  }
  nowBtn.onclick = async ()=>{
    if(!deferred) return;
    deferred.prompt(); const { outcome } = await deferred.userChoice; deferred = null; nowBtn.hidden = true;
    if(outcome === "accepted"){ $("#installBtn").hidden = true; const b=$("#installBig"); if(b) b.hidden = true; note.hidden = true; }
  };
  const SEEN = "buildupzh-install-seen";
  $("#installNoteClose").onclick = ()=>{ note.hidden = true; try{ localStorage.setItem(SEEN, "1"); }catch(e){} };
  let asked = false;
  return {
    /* 설치한 앱으로 열었을 때만 버튼을 숨긴다. 처음 연 휴대폰에는 한 번 저절로 띄운다. */
    attach(){
      if(standalone) return;
      $("#installBtn").hidden = false; $("#installBtn").onclick = open;
      const big = $("#installBig"); if(big){ big.hidden = false; big.onclick = open; }
      if(asked) return; asked = true;
      let seen = false; try{ seen = localStorage.getItem(SEEN) === "1"; }catch(e){}
      if(!seen && isMobile && $("#openChrome").hidden) setTimeout(()=>{ if(note.hidden) open(); }, 1200);
    }
  };
})();

go("home");
window.__bu = { S, go, plain, fullSegs, chunkify, pyOf };
})();
