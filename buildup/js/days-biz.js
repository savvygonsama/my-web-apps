/* BUILD-UP — 비즈니스 회화 1~7회차 (track: "biz")
   회의실에서 논지를 펴는 시사·논지와 달리, 상대와 주고받는 말이다. 전화·납기·가격·클레임·회의·후속 연락·마무리.
   흐름은 대개 「인정·감사 → 사실 → 근거 → 제안·대안 → 확인 질문」. 쿠션어(I was wondering if, Would it help if)를 익힌다.
   장면은 철강·소재 영업에서 가져오되 회사 이름은 쓰지 않는다. 형식은 days-w1.js 머리말과 같다. */
window.BU = window.BU || {};
BU.DAYS = BU.DAYS || [];
BU.DAYS.push(
{
  track: "biz", day: 1, cat: "전화", level: "B2", title: "Calling About the Quote", titleKo: "용건 꺼내기 — I'm calling about / check whether",
  gist: "I'm calling about · 관계사 생략 · I wanted to check whether · have had a chance to · , and if · I'm happy to",
  steps: [
    { r: "{core:I'm calling about the quote}.", ko: "견적 건으로 전화드렸습니다.",
      gram: [ { t: "뼈대: I'm calling about ~", d: "= ~ 건으로 전화드렸어요. 인사 다음 첫 문장에서 용건을 밝힙니다. 지금 하고 있는 일이라 진행형입니다." } ],
      notes: [ { t: "quote", k: "business", m: "견적(서)", tip: "quotation을 줄인 말입니다. send a quote(견적을 보내다), RFQ = request for quotation(견적 요청)." } ] },
    { r: "I'm calling about the quote {rel:we sent last Tuesday}.", ko: "지난 화요일에 보내 드린 견적 건으로 전화드렸습니다.",
      gram: [ { t: "명사 + (that) 주어 + 동사", d: "the quote (that) we sent = 우리가 보낸 견적. 말할 때는 that을 거의 빼고 씁니다." } ] },
    { r: "I'm calling about the quote we sent last Tuesday. {clause:I wanted to check whether you've had a chance to look at it}.", ko: "…검토해 보실 시간이 있으셨는지 여쭤보려고요.",
      gram: [ { t: "I wanted to check whether + 절", d: "I wanted to ~(과거형)는 I want to보다 한 걸음 물러난 말투입니다. check whether ~ = ~인지 확인하다. have had a chance to ~ = ~해 볼 짬이 있었다. 재촉하지 않고 진행 상황을 묻는 틀입니다." } ],
      notes: [ { t: "have a chance to ~", k: "colloquial", m: "~할 짬이 나다", tip: "Did you get a chance to ~?도 같은 뜻입니다. Have you had a chance to read my email?" } ] },
    { r: "I'm calling about the quote we sent last Tuesday. I wanted to check whether you've had a chance to look at it{clause:, and if there's anything you'd like us to adjust}.", ko: "…검토해 보셨는지, 그리고 조정했으면 하는 부분이 있는지 여쭤보려고요.",
      gram: [ { t: ", and if + 절 = 그리고 ~인지", d: "이 if는 '~라면'이 아니라 '~인지'입니다(whether와 같은 뜻). would like + 사람 + to ~ = ~가 ~해 주길 바라다." } ],
      notes: [ { t: "adjust", k: "business", m: "조정하다", tip: "adjust the price / the delivery schedule / the specs. 견적 협상에서 가장 많이 쓰는 동사입니다." } ] },
    { r: "I'm calling about the quote we sent last Tuesday. I wanted to check whether you've had a chance to look at it, and if there's anything you'd like us to adjust {time:before your meeting on Friday}.", ko: "…금요일 회의 전에 조정했으면 하는 부분이 있는지 여쭤보려고요.",
      gram: [ { t: "before + 상대의 일정", d: "우리 마감이 아니라 상대의 일정(금요일 회의)에 맞춰 시한을 말합니다. 재촉 없이 시한을 건네는 방법입니다." } ] },
    { r: "I'm calling about the quote we sent last Tuesday. I wanted to check whether you've had a chance to look at it, and if there's anything you'd like us to adjust before your meeting on Friday. {offer:I'm happy to walk you through the numbers}.", ko: "지난 화요일에 보내 드린 견적 건으로 전화드렸습니다. 검토해 보실 시간이 있으셨는지, 그리고 금요일 회의 전에 조정했으면 하는 부분이 있는지 여쭤보려고요. 숫자는 제가 하나하나 설명드릴 수 있습니다.",
      gram: [ { t: "I'm happy to ~ = 기꺼이 ~해 드릴게요", d: "제안으로 통화를 닫습니다. 상대가 할 일을 줄여 주는 말이라 답을 받기 쉬워집니다." } ],
      notes: [ { t: "walk someone through ~", k: "phrasal", m: "~에게 ~를 차근차근 설명하다", tip: "Let me walk you through the proposal(제안서를 차근차근 설명드릴게요)." } ] }
  ],
  quiz: {
    blocks: ["I'm calling about the quote", "we sent last Tuesday.", "I wanted to check whether you've had a chance to look at it,", "and if there's anything you'd like us to adjust", "before your meeting on Friday.", "I'm happy to walk you through the numbers."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "biz", day: 2, cat: "납기", level: "B2", title: "Moving the Delivery Date", titleKo: "납기 미루기 — I was wondering if + 대안 제시",
  gist: "I was wondering if we could · push back to · , since · Alternatively, · on schedule · if that works better for you",
  steps: [
    { r: "{core:I was wondering if we could push the delivery back}.", ko: "납기를 좀 미룰 수 있을까 해서요.",
      gram: [ { t: "뼈대: I was wondering if we could ~", d: "= ~할 수 있을까 해서요. 과거진행형으로 한 걸음 물러나 부탁합니다. Can we ~?보다 훨씬 부드러워 납기·가격처럼 민감한 부탁에 씁니다." } ],
      notes: [ { t: "push back", k: "phrasal", m: "(일정을) 미루다", tip: "push back the deadline. 반대로 앞당길 때는 bring forward / move up." } ],
      trap: [ { ng: "I was wondering if we can push the delivery back.", why: "과거형 was wondering에 시제를 맞춰 could를 씁니다. could가 더 정중하기도 합니다." } ] },
    { r: "I was wondering if we could push the delivery back {time:to next Friday}.", ko: "납기를 다음 주 금요일로 미룰 수 있을까 해서요.",
      gram: [ { t: "push back to + 날짜 / by + 기간", d: "to next Friday = 다음 주 금요일로. by a week라고 하면 '일주일만큼'입니다." } ] },
    { r: "I was wondering if we could push the delivery back to next Friday{reason:, since our line will be down for maintenance}.", ko: "저희 라인이 정비로 멈출 예정이라, 납기를 다음 주 금요일로 미룰 수 있을까 해서요.",
      gram: [ { t: ", since + 절 = ~이니까", d: "since는 듣는 쪽도 수긍할 만한 이유를 가볍게 붙일 때 씁니다. because보다 변명처럼 들리지 않습니다." } ],
      notes: [ { t: "be down", k: "business", m: "(설비·시스템이) 멈춰 있다", tip: "The system is down(시스템이 먹통이에요). scheduled maintenance(정기 정비)." } ] },
    { r: "I was wondering if we could push the delivery back to next Friday, since our line will be down for maintenance. {offer:Alternatively, we could ship half the order on schedule}.", ko: "…아니면 주문 물량의 절반은 예정대로 보내 드릴 수도 있습니다.",
      gram: [ { t: "Alternatively, = 아니면, 다른 방법으로는", d: "부탁만 하지 않고 대안을 바로 내놓습니다. could는 '그렇게 할 수도 있다'는 제안입니다." } ],
      notes: [ { t: "on schedule", k: "collocation", m: "예정대로", tip: "ahead of schedule(예정보다 빨리), behind schedule(예정보다 늦게)." } ] },
    { r: "I was wondering if we could push the delivery back to next Friday, since our line will be down for maintenance. Alternatively, we could ship half the order on schedule {add:and the rest early the following week}.", ko: "…아니면 절반은 예정대로, 나머지는 그다음 주 초에 보내 드릴 수도 있습니다.",
      gram: [ { t: "and the rest + 때 (동사 생략)", d: "and (ship) the rest에서 ship을 빼도 뜻이 통합니다. 같은 동사를 반복하지 않아 리듬이 좋아집니다." } ],
      notes: [ { t: "the following week", k: "grammar", m: "그다음 주", tip: "next week는 '지금 기준 다음 주', the following week는 '말한 그때 기준 다음 주'입니다." } ] },
    { r: "I was wondering if we could push the delivery back to next Friday, since our line will be down for maintenance. Alternatively, we could ship half the order on schedule and the rest early the following week{cond:, if that works better for you}.", ko: "저희 라인이 정비로 멈출 예정이라, 납기를 다음 주 금요일로 미룰 수 있을까 해서요. 그쪽이 더 편하시면, 절반은 예정대로 보내 드리고 나머지는 그다음 주 초에 보내 드릴 수도 있습니다.",
      gram: [ { t: ", if that works better for you", d: "= 그쪽이 더 편하시면. 마지막 결정을 상대에게 넘깁니다. 두 안을 내놓고 고르게 하면 거절보다 선택이 돌아옵니다." } ],
      notes: [ { t: "work for someone", k: "colloquial", m: "(일정·조건이) ~에게 괜찮다", tip: "Does Tuesday work for you?(화요일 괜찮으세요?)" } ] }
  ],
  quiz: {
    blocks: ["I was wondering if we could push the delivery back", "to next Friday,", "since our line will be down for maintenance.", "Alternatively, we could ship half the order on schedule", "and the rest early the following week,", "if that works better for you."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "biz", day: 3, cat: "가격 협상", level: "B2", title: "But It Costs More", titleKo: "가격 반론에 답하기 — I understand that … But if you factor in …",
  gist: "I understand that · than what ~ · if you factor in · come out + 비교급 · Would it help if we + 과거형? · so you could",
  steps: [
    { r: "{core:I understand that our price is higher}.", ko: "저희 가격이 더 높다는 건 잘 압니다.",
      gram: [ { t: "뼈대: I understand that ~", d: "= ~라는 점 이해합니다. 고객의 반론을 먼저 인정하면 상대가 방어할 필요가 없어집니다. 반박은 그다음입니다." } ] },
    { r: "I understand that our price is higher {compare:than what you're paying now}.", ko: "지금 내고 계신 가격보다 저희 가격이 더 높다는 건 잘 압니다.",
      gram: [ { t: "than + what절", d: "what you're paying now = 지금 내고 계신 것(가격). what이 '~하는 것'을 뜻하는 명사절을 만듭니다." } ] },
    { r: "I understand that our price is higher than what you're paying now. {contrast:But} {contrast:the total cost per part comes out lower}.", ko: "…하지만 부품 하나당 총비용은 더 낮게 나옵니다.",
      gram: [ { t: "come out + 비교급 = (따져 보면) ~하게 나오다", d: "단가가 아니라 '부품 하나당 총비용'으로 비교 기준을 바꾸는 것이 요점입니다. But와 뒷부분 사이에는 다음 단계에서 조건을 끼워 넣습니다." } ],
      notes: [ { t: "come out (lower / higher)", k: "business", m: "계산하면 ~로 나오다", tip: "It comes out to about fifty dollars a ton(톤당 50달러쯤 나옵니다)." } ] },
    { r: "I understand that our price is higher than what you're paying now. But {cond:if you factor in the lower scrap rate,} the total cost per part comes out lower.", ko: "…하지만 더 낮은 불량률까지 감안하면 부품 하나당 총비용은 더 낮게 나옵니다.",
      gram: [ { t: "if you factor in ~ = ~까지 계산에 넣으면", d: "주어 앞에 조건을 끼워 '무엇을 계산에 넣을지'부터 말합니다. 고객이 놓친 비용을 보이게 만드는 틀입니다." } ],
      notes: [ { t: "factor in", k: "phrasal", m: "~를 계산에 넣다, 감안하다", tip: "factor in shipping costs(운송비까지 감안하다)." },
               { t: "scrap rate", k: "business", m: "불량률(버려지는 비율)", tip: "yield(수율)와 짝입니다. 소재가 좋으면 가공 중 버리는 양이 줄어듭니다." } ] },
    { r: "I understand that our price is higher than what you're paying now. But if you factor in the lower scrap rate, the total cost per part comes out lower. {offer:Would it help if we ran a trial on one of your lines}?", ko: "…라인 하나에서 시험 생산을 해 보면 도움이 될까요?",
      gram: [ { t: "Would it help if we + 과거형?", d: "= ~하면 도움이 될까요? 가정법 과거(ran)로 제안을 부담 없이 내밉니다. 말로 다투지 않고 직접 확인하게 하는 제안입니다." } ],
      notes: [ { t: "run a trial", k: "business", m: "시험 생산(트라이얼)을 하다", tip: "trial run, sample order(샘플 주문)도 같은 자리에 씁니다." } ],
      trap: [ { ng: "Would it help if we run a trial?", why: "would와 짝을 맞춰 if절은 과거형(ran)이 정석입니다." } ] },
    { r: "I understand that our price is higher than what you're paying now. But if you factor in the lower scrap rate, the total cost per part comes out lower. Would it help if we ran a trial on one of your lines{purpose:, so you could see the numbers for yourself}?", ko: "지금 내고 계신 가격보다 저희 가격이 더 높다는 건 잘 압니다. 하지만 더 낮은 불량률까지 감안하면 부품 하나당 총비용은 더 낮게 나옵니다. 라인 하나에서 시험 생산을 해서 숫자를 직접 확인해 보시면 도움이 될까요?",
      gram: [ { t: ", so (that) you could ~ = ~할 수 있도록", d: "앞의 would·ran에 맞춰 could를 씁니다. for yourself = 남의 말이 아니라 직접." } ],
      notes: [ { t: "see for yourself", k: "idiom", m: "직접 확인하다", tip: "Don't take my word for it. See for yourself(제 말만 믿지 마시고 직접 보세요)." } ] }
  ],
  quiz: {
    blocks: ["I understand that our price is higher", "than what you're paying now.", "But if you factor in the lower scrap rate,", "the total cost per part comes out lower.", "Would it help if we ran a trial on one of your lines,", "so you could see the numbers for yourself?"],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "biz", day: 4, cat: "클레임", level: "B2", title: "When a Customer Complains", titleKo: "품질 클레임 응대 — 감사 → 조치 → 일정 → 임시 대책",
  gist: "Thank you for -ing · 현재완료로 조치 보고 · should have ~ by · In the meantime, · so (that) + 수동태",
  steps: [
    { r: "{core:Thank you for flagging this}.", ko: "이 문제를 알려 주셔서 감사합니다.",
      gram: [ { t: "뼈대: Thank you for + -ing", d: "클레임의 첫마디는 변명이 아니라 감사입니다. 문제를 알려 준 것을 고마워하면 대화가 싸움이 되지 않습니다." } ],
      notes: [ { t: "flag", k: "business", m: "(문제를) 짚다, 알리다", tip: "flag an issue / a risk. raise an issue와 비슷합니다." } ] },
    { r: "Thank you for flagging this {mod:so quickly}.", ko: "이렇게 빨리 알려 주셔서 감사합니다.",
      gram: [ { t: "so + 부사", d: "빨리 알려 준 덕에 피해를 줄일 수 있었다는 인정까지 담깁니다." } ] },
    { r: "Thank you for flagging this so quickly. {add:We've pulled samples from the same batch}.", ko: "…같은 배치에서 샘플을 뽑아 두었습니다.",
      gram: [ { t: "현재완료 = 이미 해 둔 조치", d: "We've pulled는 '벌써 해 놓았다'입니다. 과거형보다 지금 움직이고 있다는 느낌이 강해 고객이 안심합니다." } ],
      notes: [ { t: "batch", k: "business", m: "같은 때 만든 생산 단위, 로트", tip: "lot number(로트 번호). 철강에서는 heat number(용강 번호)나 coil number로 추적합니다." } ] },
    { r: "Thank you for flagging this so quickly. We've pulled samples from the same batch {add:and sent them to our lab}.", ko: "…같은 배치에서 샘플을 뽑아 연구소로 보냈습니다.",
      gram: [ { t: "have + p.p. and p.p.", d: "have를 한 번만 쓰고 pulled and sent로 잇습니다. 두 조치를 한 호흡에 보고합니다." } ] },
    { r: "Thank you for flagging this so quickly. We've pulled samples from the same batch and sent them to our lab{time:, and we should have results by Thursday}.", ko: "…연구소로 보냈고, 목요일까지는 결과가 나올 겁니다.",
      gram: [ { t: "should = ~일 것이다(예상) · by = ~까지(마감)", d: "should have results는 확약보다 한 단계 낮은 예상입니다. by Thursday는 '목요일까지는 나온다'는 마감입니다." } ],
      trap: [ { ng: "...we should have results until Thursday.", why: "그때까지 끝나는 일은 by입니다. until은 '그때까지 계속'." } ] },
    { r: "Thank you for flagging this so quickly. We've pulled samples from the same batch and sent them to our lab, and we should have results by Thursday. {offer:In the meantime, we'll send replacement coils}.", ko: "…그사이에 대체 코일을 보내 드리겠습니다.",
      gram: [ { t: "In the meantime, = 그사이에", d: "결과가 나오기 전까지 고객이 기다리기만 하지 않도록 임시 대책을 내놓습니다. we'll은 그 자리에서 하는 약속입니다." } ],
      notes: [ { t: "replacement", k: "business", m: "대체품", tip: "send replacements at no charge(무상으로 대체품을 보내다)." } ] },
    { r: "Thank you for flagging this so quickly. We've pulled samples from the same batch and sent them to our lab, and we should have results by Thursday. In the meantime, we'll send replacement coils {purpose:so your production isn't affected}.", ko: "이렇게 빨리 알려 주셔서 감사합니다. 같은 배치에서 샘플을 뽑아 연구소로 보냈고, 목요일까지는 결과가 나올 겁니다. 그사이에 생산에 지장이 없도록 대체 코일을 보내 드리겠습니다.",
      gram: [ { t: "so (that) + 주어 + isn't p.p.", d: "= ~되지 않도록. 대책의 목적을 고객 쪽(생산)에 둡니다. be affected = 영향을 받다." } ],
      notes: [ { t: "affect / effect", k: "grammar", m: "영향을 주다(동사) / 영향(명사)", tip: "It won't affect your production. It has no effect on your production." } ] }
  ],
  quiz: {
    blocks: ["Thank you for flagging this so quickly.", "We've pulled samples from the same batch", "and sent them to our lab,", "and we should have results by Thursday.", "In the meantime, we'll send replacement coils", "so your production isn't affected."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "biz", day: 5, cat: "회의", level: "B2", title: "Let's Keep This Short", titleKo: "회의 여는 말 — The main thing I'd like us to decide is whether",
  gist: "Let's get started · , since · 긴 주어 + is whether to ~ · until · If we run out of time · rather than",
  steps: [
    { r: "{core:Let's get started}.", ko: "시작하겠습니다.",
      gram: [ { t: "뼈대: Let's + 동사원형", d: "회의를 여는 가장 흔한 말입니다. 더 부드럽게는 Shall we get started?" } ],
      notes: [ { t: "get started", k: "colloquial", m: "시작하다", tip: "Let's get down to business(본론으로 들어가죠)도 같은 자리에 씁니다." } ] },
    { r: "Let's get started{reason:, since we only have thirty minutes}.", ko: "30분밖에 없으니 시작하겠습니다.",
      gram: [ { t: ", since + 절", d: "가벼운 이유를 붙입니다. only have = ~밖에 없다. 시간이 짧다는 걸 먼저 알리면 참석자들이 곁가지로 새지 않습니다." } ] },
    { r: "Let's get started, since we only have thirty minutes. {clause:The main thing I'd like us to decide today is whether to delay the launch}.", ko: "…오늘 꼭 정하고 싶은 건 출시를 미룰지 말지입니다.",
      gram: [ { t: "긴 주어 + is + whether to ~", d: "The main thing (that) I'd like us to decide today까지가 주어입니다. whether to + 동사 = ~할지 말지. 회의의 목적을 한 문장으로 못 박습니다." } ],
      notes: [ { t: "would like + 사람 + to ~", k: "grammar", m: "~가 ~하기를 바라다", tip: "I'd like us to decide(우리가 정했으면 해요), I'd like you to review it(검토해 주셨으면 해요)." } ] },
    { r: "Let's get started, since we only have thirty minutes. The main thing I'd like us to decide today is whether to delay the launch {time:until April}.", ko: "…오늘 꼭 정하고 싶은 건 출시를 4월까지 미룰지 말지입니다.",
      gram: [ { t: "delay + until + 시점", d: "4월까지 계속 미룬다는 뜻이라 until입니다." } ],
      notes: [ { t: "delay / postpone / push back", k: "business", m: "미루다", tip: "delay는 늦춰지는 느낌, postpone은 날짜를 정해 연기, push back은 구어." } ] },
    { r: "Let's get started, since we only have thirty minutes. The main thing I'd like us to decide today is whether to delay the launch until April. {add:If we run out of time, let's pick it up by email}.", ko: "…시간이 모자라면 이메일로 이어서 논의하죠.",
      gram: [ { t: "If + 현재형, let's ~", d: "시간이 모자랄 경우의 계획까지 미리 말해 둡니다. 회의가 길어지지 않게 하는 진행자의 말입니다." } ],
      notes: [ { t: "run out of ~", k: "phrasal", m: "~가 다 떨어지다", tip: "run out of time / money / stock(재고)." },
               { t: "pick it up", k: "phrasal", m: "(논의를) 이어서 하다", tip: "Let's pick this up next week(다음 주에 이어서 하죠)." } ] },
    { r: "Let's get started, since we only have thirty minutes. The main thing I'd like us to decide today is whether to delay the launch until April. If we run out of time, let's pick it up by email {compare:rather than schedule another meeting}.", ko: "30분밖에 없으니 시작하겠습니다. 오늘 꼭 정하고 싶은 건 출시를 4월까지 미룰지 말지입니다. 시간이 모자라면 회의를 또 잡기보다 이메일로 이어서 논의하죠.",
      gram: [ { t: "rather than + 동사원형 = ~하는 대신", d: "앞의 let's pick에 맞춰 동사원형 schedule을 씁니다. '회의를 또 잡지 말자'를 부드럽게 말하는 방법입니다." } ],
      notes: [ { t: "schedule a meeting", k: "collocation", m: "회의를 잡다", tip: "set up a meeting, book a meeting room(회의실을 예약하다)." } ] }
  ],
  quiz: {
    blocks: ["Let's get started,", "since we only have thirty minutes.", "The main thing I'd like us to decide today is whether to delay the launch", "until April.", "If we run out of time, let's pick it up by email", "rather than schedule another meeting."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "biz", day: 6, cat: "영업", level: "B2", title: "Following Up After the Show", titleKo: "전시회 뒤 후속 연락 — You mentioned that …, so I've …",
  gist: "It was great meeting you · You mentioned that · be looking for · , so I've sent over · that might fit · Would you be open to ~?",
  steps: [
    { r: "{core:It was great meeting you}.", ko: "만나 뵙게 되어 정말 반가웠습니다.",
      gram: [ { t: "뼈대: It was great + -ing", d: "만난 뒤 다시 연락할 때의 첫마디입니다. 처음 만나는 순간에는 Nice to meet you, 헤어질 때나 그 뒤에는 Nice meeting you." } ] },
    { r: "It was great meeting you {place:at the trade show last week}.", ko: "지난주 전시회에서 만나 뵙게 되어 정말 반가웠습니다.",
      gram: [ { t: "at + 행사 + 때", d: "어디서 만났는지 바로 밝혀 상대가 기억을 떠올리게 합니다." } ],
      notes: [ { t: "trade show", k: "business", m: "전시회, 박람회", tip: "exhibition, fair, booth(부스)." } ] },
    { r: "It was great meeting you at the trade show last week. {clause:You mentioned that your team is looking for thinner steel}.", ko: "…팀에서 더 얇은 강재를 찾고 계신다고 하셨죠.",
      gram: [ { t: "You mentioned that + 절", d: "= ~라고 하셨죠. 상대가 한 말을 기억해서 꺼내는 것이 후속 연락의 핵심입니다. be looking for = 찾고 있는 중." } ],
      notes: [ { t: "You mentioned ~", k: "colloquial", m: "~라고 하셨죠", tip: "As you mentioned, ~(말씀하신 대로 ~)도 회의에서 자주 씁니다." } ] },
    { r: "It was great meeting you at the trade show last week. You mentioned that your team is looking for thinner steel {purpose:for the new washing machine line}.", ko: "…새 세탁기 제품군에 쓸 더 얇은 강재를 찾고 계신다고 하셨죠.",
      gram: [ { t: "for + 용도", d: "어디에 쓸지까지 기억하고 있다는 게 드러납니다. 이 한 덩어리가 다음 제안의 근거가 됩니다." } ],
      notes: [ { t: "product line", k: "business", m: "제품군", tip: "line은 생산 라인도, 제품군도 됩니다. a new line of washing machines." } ] },
    { r: "It was great meeting you at the trade show last week. You mentioned that your team is looking for thinner steel for the new washing machine line{result:, so I've sent over spec sheets for two grades}.", ko: "…그래서 두 가지 강종의 사양서를 보내 드렸습니다.",
      gram: [ { t: ", so + 현재완료 = 그래서 ~해 두었습니다", d: "상대의 필요(앞 문장)와 우리의 행동(사양서 발송)을 so 하나로 잇습니다." } ],
      notes: [ { t: "send over", k: "phrasal", m: "보내 드리다", tip: "I'll send it over this afternoon(오후에 보내 드릴게요). send보다 친근합니다." },
               { t: "spec sheet", k: "business", m: "사양서", tip: "spec = specification. data sheet라고도 합니다." } ] },
    { r: "It was great meeting you at the trade show last week. You mentioned that your team is looking for thinner steel for the new washing machine line, so I've sent over spec sheets for two grades {rel:that might fit}.", ko: "…그래서 맞을 만한 강종 두 가지의 사양서를 보내 드렸습니다.",
      gram: [ { t: "that might fit = 맞을 수도 있는", d: "might로 단정을 피합니다. 맞는지는 고객이 판단하도록 여지를 남기는 영업의 말투입니다." } ],
      notes: [ { t: "fit the bill", k: "idiom", m: "딱 맞다, 요건을 채우다", tip: "I think this grade might fit the bill(이 강종이 딱 맞을 것 같습니다)." } ] },
    { r: "It was great meeting you at the trade show last week. You mentioned that your team is looking for thinner steel for the new washing machine line, so I've sent over spec sheets for two grades that might fit. {ask:Would you be open to a short call next week}?", ko: "지난주 전시회에서 만나 뵙게 되어 정말 반가웠습니다. 새 세탁기 제품군에 쓸 더 얇은 강재를 찾고 계신다고 하셔서, 맞을 만한 강종 두 가지의 사양서를 보내 드렸습니다. 다음 주에 짧게 통화 한번 하실 수 있을까요?",
      gram: [ { t: "Would you be open to + 명사?", d: "= ~할 의향이 있으세요? 부담 없이 거절할 수 있게 묻는 말이라 오히려 승낙을 받기 쉽습니다. a short call처럼 '짧게'를 붙이는 것도 요령입니다." } ],
      notes: [ { t: "be open to ~", k: "collocation", m: "~에 열려 있다, ~할 의향이 있다", tip: "We're open to suggestions(제안은 언제든 환영합니다)." } ],
      trap: [ { ng: "Would you be open to have a call?", why: "open to의 to는 전치사라 뒤에 명사나 -ing가 옵니다. open to a call / open to having a call." } ] }
  ],
  quiz: {
    blocks: ["It was great meeting you", "at the trade show last week.", "You mentioned that your team is looking for thinner steel", "for the new washing machine line,", "so I've sent over spec sheets for two grades", "that might fit.", "Would you be open to a short call next week?"],
    orders: [[0,1,2,3,4,5,6]]
  }
},
{
  track: "biz", day: 7, cat: "계약", level: "B2", title: "Just to Recap", titleKo: "합의 정리하고 마무리 — 비즈니스 회화 1주 총정리",
  gist: "just to recap · lock in · provided that · 단위 + a month · by tomorrow · once + 현재완료 · Is there anything I've missed?",
  steps: [
    { r: "{core:So, just to recap, we'll lock in the price}.", ko: "그럼 정리하자면, 가격은 고정하겠습니다.",
      gram: [ { t: "뼈대: just to recap + we'll ~", d: "just to recap = 정리하자면. 회의·통화 끝에 합의를 다시 말해 오해를 막습니다. we'll은 합의한 약속입니다." } ],
      notes: [ { t: "lock in", k: "phrasal", m: "(가격·금리를) 고정하다", tip: "lock in a rate(금리를 고정하다). 변동 가격은 floating / index-linked price." } ] },
    { r: "So, just to recap, we'll lock in the price {time:for six months}.", ko: "그럼 정리하자면, 가격은 6개월 동안 고정하겠습니다.",
      gram: [ { t: "for + 기간", d: "얼마 동안인지 숫자로 못 박습니다. 합의 정리에서는 기간·수량·날짜를 빠짐없이." } ] },
    { r: "So, just to recap, we'll lock in the price for six months{cond:, provided that the volume stays above five hundred tons a month}.", ko: "그럼 정리하자면, 월 물량이 500톤 이상 유지된다는 조건으로 가격은 6개월 동안 고정하겠습니다.",
      gram: [ { t: ", provided that + 절 = ~라는 조건으로", d: "if보다 조건을 분명하게 거는 말입니다. 계약 조건을 말할 때 씁니다. stay above ~ = ~ 이상을 유지하다." } ],
      notes: [ { t: "a month / a ton", k: "grammar", m: "한 달에 / 톤당", tip: "단위 앞의 a는 '~마다'입니다. five hundred tons a month, fifty dollars a ton." } ] },
    { r: "So, just to recap, we'll lock in the price for six months, provided that the volume stays above five hundred tons a month. {add:I'll send over the revised contract by tomorrow}.", ko: "…수정한 계약서는 내일까지 보내 드리겠습니다.",
      gram: [ { t: "I'll + 동사 + by + 마감", d: "다음 할 일과 마감을 내 쪽에서 먼저 말합니다. 누가 언제까지 무엇을 할지가 분명해집니다." } ],
      notes: [ { t: "revised", k: "business", m: "수정된", tip: "revised quote(수정 견적), the latest draft(최신 초안)." } ] },
    { r: "So, just to recap, we'll lock in the price for six months, provided that the volume stays above five hundred tons a month. I'll send over the revised contract by tomorrow. {time:Once you've signed it, we can schedule the first shipment}.", ko: "…서명하시면 바로 첫 선적 일정을 잡겠습니다.",
      gram: [ { t: "Once + 현재완료, 주어 + can ~", d: "once = 일단 ~하고 나면. 끝난 뒤를 말하니 현재완료(you've signed)를 씁니다. 다음 단계까지 보여 주면 상대가 서명을 미루지 않습니다." } ],
      notes: [ { t: "shipment", k: "business", m: "선적, 출하(분)", tip: "the first shipment(첫 출하분), ship = 보내다, 출하하다." } ] },
    { r: "So, just to recap, we'll lock in the price for six months, provided that the volume stays above five hundred tons a month. I'll send over the revised contract by tomorrow. Once you've signed it, we can schedule the first shipment. {ask:Is there anything I've missed}?", ko: "그럼 정리하자면, 월 물량이 500톤 이상 유지된다는 조건으로 가격은 6개월 동안 고정하겠습니다. 수정한 계약서는 내일까지 보내 드리겠습니다. 서명하시면 바로 첫 선적 일정을 잡겠습니다. 제가 빠뜨린 게 있을까요?",
      gram: [ { t: "확인 질문으로 닫기", d: "Is there anything I've missed? = 제가 빠뜨린 게 있나요? 정리한 내용을 상대가 고칠 기회를 줍니다. 현재완료 = 지금까지 말한 것 가운데." } ],
      notes: [ { t: "Did I miss anything?", k: "colloquial", m: "제가 빠뜨린 게 있나요?", tip: "Anything to add?(덧붙일 것 있으세요?)도 같은 자리에 씁니다." } ] }
  ],
  quiz: {
    blocks: ["So, just to recap, we'll lock in the price", "for six months,", "provided that the volume stays above five hundred tons a month.", "I'll send over the revised contract by tomorrow.", "Once you've signed it, we can schedule the first shipment.", "Is there anything I've missed?"],
    orders: [[0,1,2,3,4,5]]
  }
}
);
