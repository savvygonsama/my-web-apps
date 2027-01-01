/* BUILD-UP — 일상 회화 1~7회차 (track: "daily")
   시사·논지와 말투가 다르다. 구어·축약형·구동사. 한 사람이 한 번에 말하는 분량(한 턴)을 쌓는다.
   흐름은 대개 「사실 → 이유 → 부탁(또는 대안) → 한마디 덧붙임」. 완성 문장은 30단어 안팎.
   형식은 days-w1.js 머리말과 같다. track과 day(카테고리 안에서 1부터)를 꼭 적는다. */
window.BU = window.BU || {};
BU.DAYS = BU.DAYS || [];
BU.DAYS.push(
{
  track: "daily", day: 1, cat: "약속", level: "B1+", title: "Running Late", titleKo: "약속에 늦을 때 — 이유 대고 부탁하기",
  gist: "be running late · 시간 + late · because · , so could you ~? · 사과 한마디",
  steps: [
    { r: "{core:I'm running} {core:late}.", ko: "저 좀 늦을 것 같아요.",
      gram: [ { t: "뼈대: be running late", d: "이미 가는 중인데 늦어지고 있다는 말입니다. I'm late는 '이미 늦었다'는 상태라, 가는 길에 연락할 때는 진행형 running late가 자연스럽습니다." } ],
      notes: [ { t: "run late", k: "colloquial", m: "늦어지다", tip: "사람뿐 아니라 일정에도 씁니다. The meeting is running late(회의가 길어지고 있어요)." } ],
      trap: [ { ng: "I'm being late.", why: "be late는 상태라 진행형으로 쓰지 않습니다. 늦어지는 중이면 I'm running late." } ] },
    { r: "I'm running {quant:about ten minutes} late.", ko: "10분쯤 늦을 것 같아요.",
      gram: [ { t: "시간 + late = ~만큼 늦게", d: "ten minutes late처럼 시간의 양은 late 앞에 둡니다. about(대략)을 붙이면 딱 잘라 약속하지 않아 듣는 쪽도 편합니다." } ],
      trap: [ { ng: "I'm running late about ten minutes.", why: "시간의 양은 late 앞입니다. ten minutes late, two hours early." } ] },
    { r: "I'm running about ten minutes late {reason:because the subway stopped between stations}.", ko: "지하철이 역 사이에서 멈춰서 10분쯤 늦을 것 같아요.",
      gram: [ { t: "because + 절 = 이유", d: "이유를 한 덩어리로 붙입니다. 구체적일수록 변명이 아니라 설명으로 들립니다. because 뒤에는 주어 + 동사가 옵니다." } ],
      notes: [ { t: "between stations", k: "collocation", m: "역과 역 사이에서", tip: "The train is stuck between stations(열차가 역 사이에 서 있습니다). 안내 방송에서 자주 듣는 말입니다." } ] },
    { r: "I'm running about ten minutes late because the subway stopped between stations{ask:, so could you grab us a table}?", ko: "지하철이 역 사이에서 멈춰서 10분쯤 늦을 것 같아요. 먼저 자리 좀 잡아 줄래요?",
      gram: [ { t: ", so + 부탁 = 그러니 ~해 줄래요?", d: "이유 뒤에 so로 부탁을 이어 붙입니다. 이유 → 부탁 순서라 부탁이 갑작스럽지 않습니다. 문장 끝이 물음표로 바뀝니다." } ],
      notes: [ { t: "grab a table", k: "colloquial", m: "자리를 잡다", tip: "grab은 '얼른 잡다'. grab a coffee(커피 한잔하다), grab lunch(점심 간단히 먹다)." } ] },
    { r: "I'm running about ten minutes late because the subway stopped between stations, so could you grab us a table {place:by the window}?", ko: "…먼저 창가 쪽에 자리 좀 잡아 줄래요?",
      gram: [ { t: "by + 장소 = ~ 바로 옆", d: "by the window = 창가에. 부탁을 구체적으로 만들수록 상대가 움직이기 쉽습니다." } ],
      notes: [ { t: "a window seat", k: "collocation", m: "창가 자리", tip: "비행기에서는 window seat / aisle seat(통로 자리)." } ] },
    { r: "I'm running about ten minutes late because the subway stopped between stations, so could you grab us a table by the window? {add:Sorry, I'll make it up to you}.", ko: "지하철이 역 사이에서 멈춰서 10분쯤 늦을 것 같아요. 먼저 창가 쪽에 자리 좀 잡아 줄래요? 미안해요, 이건 꼭 갚을게요.",
      gram: [ { t: "두 번째 문장: 사과 + 보상 약속", d: "Sorry 한마디로 끝내지 않고 '갚겠다'를 붙이면 훨씬 따뜻합니다. 말하는 순간 정한 약속이라 will(I'll)을 씁니다." } ],
      notes: [ { t: "make it up to someone", k: "idiom", m: "~에게 (잘못을) 만회하다, 갚다", tip: "Let me make it up to you. Coffee's on me(커피는 제가 살게요)." } ] }
  ],
  quiz: {
    blocks: ["I'm running about ten minutes late", "because the subway stopped between stations,", "so could you grab us a table", "by the window?", "Sorry, I'll make it up to you."],
    orders: [[0,1,2,3,4]]
  }
},
{
  track: "daily", day: 2, cat: "건강", level: "B1+", title: "At the Pharmacy", titleKo: "약국에서 — 증상 말하고 묻기",
  gist: "have had + since · get worse · Is there anything I can take? · that won't + 동사",
  steps: [
    { r: "{core:I've had a sore throat}.", ko: "목이 아파요.",
      gram: [ { t: "뼈대: have had + 증상", d: "현재완료라 '얼마 전부터 지금까지 계속 아프다'는 뜻이 됩니다. have a sore throat / a headache / a cold처럼 증상에는 have를 씁니다." } ],
      notes: [ { t: "a sore throat", k: "collocation", m: "인후통, 목 아픔", tip: "sore = 쑤시는, 따끔한. sore muscles(근육통), sore eyes(눈이 뻑뻑함)." } ] },
    { r: "I've had a sore throat {time:since Sunday}.", ko: "일요일부터 목이 아파요.",
      gram: [ { t: "since + 시작점", d: "since Sunday = 일요일부터 (지금까지). 기간을 말할 때는 for three days. 둘 다 현재완료와 짝입니다." } ],
      trap: [ { ng: "I have a sore throat since Sunday.", why: "since로 시작점을 말하면 지금까지 이어진 일이라 현재완료 I've had를 씁니다." } ] },
    { r: "I've had a sore throat since Sunday{add:, and it gets worse at night}.", ko: "일요일부터 목이 아픈데, 밤이 되면 더 심해져요.",
      gram: [ { t: "and + 현재형 = 되풀이되는 패턴", d: "it gets worse at night는 '밤마다 그렇다'는 습관입니다. get + 비교급 = 점점 ~해지다." } ],
      notes: [ { t: "get worse / get better", k: "collocation", m: "심해지다 / 나아지다", tip: "It's getting better(나아지고 있어요). 의사·약사가 가장 먼저 묻는 것이 이 변화입니다." } ] },
    { r: "I've had a sore throat since Sunday, and it gets worse at night. {ask:Is there anything I can take}?", ko: "…먹을 만한 약이 있을까요?",
      gram: [ { t: "Is there anything (that) I can take?", d: "anything 뒤의 that이 생략된 관계절입니다. 약을 '먹다'는 take를 씁니다." } ],
      trap: [ { ng: "Is there anything I can eat?", why: "약은 eat이 아니라 take입니다. take medicine / take two pills." } ] },
    { r: "I've had a sore throat since Sunday, and it gets worse at night. Is there anything I can take {rel:that won't make me drowsy}?", ko: "…졸리지 않은 약으로 먹을 만한 게 있을까요?",
      gram: [ { t: "꾸밈이 두 겹: anything (that) I can take + that won't ~", d: "앞은 생략된 관계절, 뒤는 주어 역할의 that 관계절입니다. make + 사람 + 형용사 = ~를 ~하게 만들다." } ],
      notes: [ { t: "drowsy", k: "colloquial", m: "(약 기운·피로로) 졸린, 몽롱한", tip: "약 설명서에 may cause drowsiness(졸음을 일으킬 수 있음)라고 적혀 있습니다." } ] },
    { r: "I've had a sore throat since Sunday, and it gets worse at night. Is there anything I can take that won't make me drowsy? {reason:I have to drive for work}.", ko: "일요일부터 목이 아픈데, 밤이 되면 더 심해져요. 졸리지 않은 약으로 먹을 만한 게 있을까요? 일 때문에 운전을 해야 해서요.",
      gram: [ { t: "이유를 짧은 새 문장으로", d: "말할 때는 because 없이 이유를 한 문장 더 붙이는 일이 많습니다. for work = 일 때문에, 업무로." } ] }
  ],
  quiz: {
    blocks: ["I've had a sore throat", "since Sunday,", "and it gets worse at night.", "Is there anything I can take", "that won't make me drowsy?", "I have to drive for work."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "daily", day: 3, cat: "식당", level: "B1+", title: "That's Not What I Ordered", titleKo: "주문이 잘못 나왔을 때 — 탓하지 않고 바로잡기",
  gist: "Sorry, (말 거는 쿠션) · there's been a mix-up · , but · , and + 이유 · Would it be possible to ~?",
  steps: [
    { r: "{core:I think there's been a mix-up}.", ko: "착오가 있었던 것 같아요.",
      gram: [ { t: "뼈대: I think + there's been ~", d: "there's been = there has been(현재완료). '당신이 틀렸다'가 아니라 '착오가 생겼다'라고 말해 누구도 탓하지 않습니다. I think가 한 번 더 부드럽게 만듭니다." } ],
      notes: [ { t: "mix-up", k: "colloquial", m: "(주문·예약의) 착오, 혼선", tip: "There's been a mix-up with my booking(예약에 착오가 있었네요). 동사로는 mix up(헷갈리다)." } ] },
    { r: "{hedge:Sorry,} I think there's been a mix-up.", ko: "저, 죄송한데 착오가 있었던 것 같아요.",
      gram: [ { t: "문장 앞 Sorry, = 저기요, 죄송한데요", d: "잘못을 빌어서가 아니라 말을 거는 쿠션입니다. Excuse me보다 부드럽습니다." } ] },
    { r: "Sorry, I think there's been a mix-up. {add:I ordered the chicken salad}.", ko: "…저는 치킨 샐러드를 시켰어요.",
      gram: [ { t: "새 문장: 사실만 과거형으로", d: "무엇을 시켰는지 먼저 말해야 착오가 뭔지 보입니다. 감정 없이 사실부터." } ],
      notes: [ { t: "I'll have ~", k: "colloquial", m: "(주문할 때) ~로 할게요", tip: "주문할 때는 I'll have the chicken salad. 시킨 뒤에 말할 때는 I ordered ~." } ] },
    { r: "Sorry, I think there's been a mix-up. I ordered the chicken salad{contrast:, but this one has shrimp in it}.", ko: "…저는 치킨 샐러드를 시켰는데, 이건 새우가 들어 있어요.",
      gram: [ { t: ", but + 절 = 그런데", d: "this one = 지금 나온 이것. have ~ in it = ~가 들어 있다. 무엇이 다른지 한 가지만 짚습니다." } ],
      notes: [ { t: "have ~ in it", k: "colloquial", m: "~가 들어 있다", tip: "Does this have nuts in it?(견과류 들어 있나요?) 알레르기가 있으면 주문할 때 그대로 씁니다." } ] },
    { r: "Sorry, I think there's been a mix-up. I ordered the chicken salad, but this one has shrimp in it{reason:, and I'm allergic}.", ko: "…이건 새우가 들어 있는데, 제가 알레르기가 있어서요.",
      gram: [ { t: ", and + 이유", d: "because 대신 and로 이유를 덧붙이면 말이 부드럽습니다. 말할 때 아주 흔한 방식입니다." } ],
      notes: [ { t: "be allergic to ~", k: "collocation", m: "~에 알레르기가 있다", tip: "I'm allergic to shellfish(갑각류·조개류). 명사 allergy의 발음은 [앨러지]." } ] },
    { r: "Sorry, I think there's been a mix-up. I ordered the chicken salad, but this one has shrimp in it, and I'm allergic. {ask:Would it be possible to swap it}?", ko: "저, 죄송한데 착오가 있었던 것 같아요. 저는 치킨 샐러드를 시켰는데 이건 새우가 들어 있고, 제가 알레르기가 있어서요. 바꿔 주실 수 있을까요?",
      gram: [ { t: "Would it be possible to + 동사원형?", d: "= ~할 수 있을까요? Can you ~?보다 훨씬 정중합니다. 식당·호텔·회사 어디서든 그대로 씁니다." } ],
      notes: [ { t: "swap", k: "colloquial", m: "바꾸다", tip: "swap A for B(A를 B로 바꾸다). exchange보다 가볍게 씁니다." } ],
      trap: [ { ng: "Would it be possible swap it?", why: "possible 뒤에 to가 필요합니다. possible to swap." } ] }
  ],
  quiz: {
    blocks: ["Sorry,", "I think there's been a mix-up.", "I ordered the chicken salad,", "but this one has shrimp in it,", "and I'm allergic.", "Would it be possible to swap it?"],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "daily", day: 4, cat: "이웃", level: "B1+", title: "A Word With the Neighbor", titleKo: "이웃에게 부탁하기 — Would you mind ~ing?",
  gist: "Would you mind -ing? · after + 시각 · Sorry to bother you · have been -ing · It would mean a lot",
  steps: [
    { r: "{core:Would you mind keeping the music down}?", ko: "음악 소리 좀 줄여 주시겠어요?",
      gram: [ { t: "뼈대: Would you mind + -ing?", d: "= ~해 주시겠어요? 직역하면 '~하는 게 싫으신가요?'라서 들어줄 때는 No, not at all(아뇨, 괜찮아요)이라고 답합니다." } ],
      notes: [ { t: "keep ~ down", k: "phrasal", m: "(소리를) 낮추다", tip: "Could you keep it down, please?(좀 조용히 해 주실래요?)" } ],
      trap: [ { ng: "Would you mind to keep the music down?", why: "mind 뒤에는 -ing가 옵니다. mind keeping." } ] },
    { r: "Would you mind keeping the music down {time:after ten}?", ko: "10시 이후에는 음악 소리 좀 줄여 주시겠어요?",
      gram: [ { t: "after + 시각", d: "after ten = 10시 이후. 늘 그러지 말라는 게 아니라 '이 시간 뒤에만'이라고 범위를 좁히면 부탁이 가벼워집니다." } ] },
    { r: "{hedge:Sorry to bother you.} Would you mind keeping the music down after ten?", ko: "번거롭게 해서 죄송해요. 10시 이후에는 음악 소리 좀 줄여 주시겠어요?",
      gram: [ { t: "부탁 앞에 한 문장: Sorry to bother you.", d: "= 귀찮게 해 드려 죄송해요. 문을 두드리고 바로 본론으로 들어가지 않게 해 주는 쿠션입니다." } ],
      notes: [ { t: "bother", k: "colloquial", m: "귀찮게 하다, 방해하다", tip: "I don't want to bother you, but ~(번거롭게 하고 싶진 않지만 ~)." } ] },
    { r: "Sorry to bother you. Would you mind keeping the music down after ten? {reason:My daughter has exams this week}.", ko: "…딸아이가 이번 주에 시험이 있어서요.",
      gram: [ { t: "이유를 새 문장으로", d: "부탁 뒤에 바로 이유를 대면 상대가 '왜?'라고 생각할 틈이 없습니다. this week 앞에는 in을 쓰지 않습니다." } ],
      notes: [ { t: "have exams", k: "collocation", m: "시험이 있다", tip: "take an exam(시험을 치르다), finals(기말고사)." } ] },
    { r: "Sorry to bother you. Would you mind keeping the music down after ten? My daughter has exams this week{add:, and she's been struggling to sleep}.", ko: "…딸아이가 이번 주에 시험인데 요즘 잠을 잘 못 자고 있거든요.",
      gram: [ { t: "have been -ing = 요 며칠 계속", d: "현재완료진행으로 '며칠째 이어지는 일'을 말합니다. struggle to + 동사 = ~하는 데 애먹다." } ],
      notes: [ { t: "struggle to ~", k: "collocation", m: "~하느라 애먹다", tip: "I'm struggling to keep up(따라가기 벅차요)." } ] },
    { r: "Sorry to bother you. Would you mind keeping the music down after ten? My daughter has exams this week, and she's been struggling to sleep. {add:It would mean a lot to us}.", ko: "번거롭게 해서 죄송해요. 10시 이후에는 음악 소리 좀 줄여 주시겠어요? 딸아이가 이번 주에 시험인데 요즘 잠을 잘 못 자고 있거든요. 그래 주시면 정말 고맙겠어요.",
      gram: [ { t: "It would mean a lot (to us)", d: "= 그래 주시면 저희한테 큰 힘이 돼요. would는 '그렇게 해 주신다면'이라는 가정입니다. 부탁을 따뜻하게 닫는 말입니다." } ],
      notes: [ { t: "mean a lot", k: "idiom", m: "큰 의미가 있다, 정말 고맙다", tip: "Thanks for coming. It means a lot(와 줘서 고마워요, 정말 큰 힘이 돼요)." } ] }
  ],
  quiz: {
    blocks: ["Sorry to bother you.", "Would you mind keeping the music down", "after ten?", "My daughter has exams this week,", "and she's been struggling to sleep.", "It would mean a lot to us."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "daily", day: 5, cat: "약속", level: "B1+", title: "Maybe Another Day", titleKo: "초대를 거절하고 다른 날 제안하기 — I'd love to, but",
  gist: "I'd love to ~ · , but + 현재완료 · promise + 사람 + (that) · How about ~ instead? · , if you're free",
  steps: [
    { r: "{core:I'd love to join you on Saturday}.", ko: "토요일에 정말 같이 가고 싶어요.",
      gram: [ { t: "뼈대: I'd love to + 동사원형", d: "= 정말 ~하고 싶어요. 거절하기 전에 '마음은 있다'를 먼저 말하면 상대가 서운해하지 않습니다." } ],
      trap: [ { ng: "I'd love to join with you.", why: "join은 바로 목적어를 받습니다. join you, join the team." } ] },
    { r: "I'd love to join you on Saturday{contrast:, but I've already promised my sister}.", ko: "토요일에 정말 같이 가고 싶은데, 동생한테 이미 약속을 해서요.",
      gram: [ { t: ", but + 현재완료 + already", d: "거절의 이유를 '이미 정해 둔 일'로 말합니다. 핑계가 아니라 먼저 한 약속이라는 게 전해집니다." } ] },
    { r: "I'd love to join you on Saturday, but I've already promised my sister {clause:I'd help her move}.", ko: "토요일에 정말 같이 가고 싶은데, 동생 이사를 도와주기로 이미 약속을 해서요.",
      gram: [ { t: "promise + 사람 + (that) 주어 + would", d: "약속한 내용을 절로 붙입니다. 약속한 때가 과거라 will이 would가 됩니다. help her move = help + 사람 + 동사원형." } ],
      notes: [ { t: "help someone move", k: "grammar", m: "~의 이사를 돕다", tip: "help 뒤의 동사는 to 없이 원형으로 많이 씁니다. move = 이사하다." } ] },
    { r: "I'd love to join you on Saturday, but I've already promised my sister I'd help her move. {offer:How about Sunday instead}?", ko: "…대신 일요일은 어때요?",
      gram: [ { t: "How about + 명사? = ~는 어때요?", d: "거절하고 끝내지 않고 바로 다른 날을 내놓습니다. instead = 그 대신. 관계를 지키는 거절의 핵심입니다." } ] },
    { r: "I'd love to join you on Saturday, but I've already promised my sister I'd help her move. How about Sunday instead{cond:, if you're free}?", ko: "…시간 되면 대신 일요일은 어때요?",
      gram: [ { t: ", if you're free = 시간 괜찮으면", d: "제안 끝에 조건을 붙여 상대에게 고를 여지를 남깁니다." } ],
      notes: [ { t: "if that works for you", k: "colloquial", m: "그게 괜찮으면", tip: "if you're free와 같은 자리에 씁니다. 일정 잡을 때 가장 흔한 말 가운데 하나입니다." } ] },
    { r: "I'd love to join you on Saturday, but I've already promised my sister I'd help her move. How about Sunday instead, if you're free? {add:I could pick you up around nine}.", ko: "토요일에 정말 같이 가고 싶은데, 동생 이사를 도와주기로 이미 약속을 해서요. 시간 되면 대신 일요일은 어때요? 9시쯤 제가 데리러 갈 수도 있어요.",
      gram: [ { t: "I could ~ = ~할 수도 있어요(제안)", d: "could로 가능성을 내밀면 강요가 아니라 제안이 됩니다. around nine = 9시쯤." } ],
      notes: [ { t: "pick someone up", k: "phrasal", m: "(차로) ~를 데리러 가다", tip: "대명사는 가운데에 넣습니다. pick you up, pick her up." } ] }
  ],
  quiz: {
    blocks: ["I'd love to join you on Saturday,", "but I've already promised my sister", "I'd help her move.", "How about Sunday instead,", "if you're free?", "I could pick you up around nine."],
    orders: [[0,1,2,3,4,5]]
  }
},
{
  track: "daily", day: 6, cat: "쇼핑", level: "B1+", title: "Taking It Back", titleKo: "반품·교환 — the first time + 절",
  gist: "I'd like to ~ · , but · the first time + 주어 + 동사 · still · , so could I ~ or ~?",
  steps: [
    { r: "{core:I'd like to return this jacket}.", ko: "이 재킷을 반품하고 싶어요.",
      gram: [ { t: "뼈대: I'd like to + 동사원형", d: "= ~하고 싶습니다. I want to보다 정중해서 가게·호텔·전화 어디서나 첫마디로 씁니다. return = 반품하다." } ],
      notes: [ { t: "return", k: "collocation", m: "반품하다", tip: "return an item(상품을 반품하다), a return policy(반품 규정)." } ] },
    { r: "I'd like to return this jacket. {add:I bought it last week}.", ko: "…지난주에 샀어요.",
      gram: [ { t: "새 문장: 언제 샀는지부터", d: "사실을 짧게 먼저 말합니다. last week 앞에는 in을 붙이지 않습니다." } ] },
    { r: "I'd like to return this jacket. I bought it last week{contrast:, but the zipper broke}.", ko: "…지난주에 샀는데 지퍼가 고장 났어요.",
      gram: [ { t: "break = 고장 나다", d: "물건이 '고장 나다'도 break입니다. 과거형 broke. 고장 난 상태는 It's broken." } ],
      notes: [ { t: "stop working", k: "colloquial", m: "작동을 멈추다, 고장 나다", tip: "기계·전자 제품에는 It stopped working이 가장 흔합니다." } ] },
    { r: "I'd like to return this jacket. I bought it last week, but the zipper broke {time:the first time I wore it}.", ko: "…지난주에 샀는데 처음 입은 날 지퍼가 고장 났어요.",
      gram: [ { t: "the first time + 주어 + 동사 = 처음 ~했을 때", d: "the first time이 when처럼 절을 이끕니다. '한 번 입자마자'라는 억울함이 정확히 전해집니다." } ],
      trap: [ { ng: "...at the first time I wore it.", why: "the first time + 절 앞에는 전치사를 쓰지 않습니다." } ] },
    { r: "I'd like to return this jacket. I bought it last week, but the zipper broke the first time I wore it. {add:I still have the receipt}.", ko: "…영수증은 아직 갖고 있어요.",
      gram: [ { t: "still = 아직(도)", d: "still은 일반동사 앞에 둡니다. 반품에서 가장 먼저 확인하는 것을 먼저 꺼내 줍니다." } ],
      notes: [ { t: "receipt", k: "colloquial", m: "영수증", tip: "p는 소리 나지 않습니다 [리씻]. proof of purchase(구매 증빙)." } ] },
    { r: "I'd like to return this jacket. I bought it last week, but the zipper broke the first time I wore it. I still have the receipt{ask:, so could I get a refund}?", ko: "…영수증은 아직 있으니 환불받을 수 있을까요?",
      gram: [ { t: ", so could I ~? = 그러니 ~해도 될까요?", d: "could I는 '내가 ~해도 될까'를 묻는 정중한 허락 구하기입니다. 앞 문장(영수증이 있다)이 근거가 됩니다." } ] },
    { r: "I'd like to return this jacket. I bought it last week, but the zipper broke the first time I wore it. I still have the receipt, so could I get a refund {offer:or an exchange}?", ko: "이 재킷을 반품하고 싶어요. 지난주에 샀는데 처음 입은 날 지퍼가 고장 났어요. 영수증은 아직 있으니 환불이나 교환을 받을 수 있을까요?",
      gram: [ { t: "A or B로 고를 거리 주기", d: "환불만 고집하지 않고 교환도 괜찮다고 하면 가게가 '안 된다'고 하기 어렵습니다." } ],
      notes: [ { t: "refund / exchange", k: "business", m: "환불 / 교환", tip: "store credit = 환불 대신 주는 적립금. full refund(전액 환불)." } ] }
  ],
  quiz: {
    blocks: ["I'd like to return this jacket.", "I bought it last week,", "but the zipper broke", "the first time I wore it.", "I still have the receipt,", "so could I get a refund", "or an exchange?"],
    orders: [[0,1,2,3,4,5,6]]
  }
},
{
  track: "daily", day: 7, cat: "여행", level: "B2", title: "Where's My Suitcase?", titleKo: "짐이 안 나왔을 때 — 일상 회화 1주 총정리",
  gist: "come out · one(대신 받는 말) · with + 명사 + 장소 · let me know as soon as + 현재형 · until",
  steps: [
    { r: "{core:My suitcase didn't come out}.", ko: "제 가방이 안 나왔어요.",
      gram: [ { t: "뼈대: didn't + 동사원형", d: "come out = 나오다. 무슨 일인지 한 문장으로 먼저 말합니다." } ] },
    { r: "My suitcase didn't come out {place:on the carousel}.", ko: "수하물 벨트에 제 가방이 안 나왔어요.",
      gram: [ { t: "on + 장소", d: "돌아가는 벨트 '위에' 나오는 것이라 on입니다." } ],
      notes: [ { t: "baggage carousel", k: "collocation", m: "수하물 컨베이어 벨트", tip: "baggage claim(수하물 찾는 곳), lost and found(분실물 센터)." } ] },
    { r: "My suitcase didn't come out on the carousel. {add:It's a navy hard-shell one}.", ko: "…남색 하드 케이스예요.",
      gram: [ { t: "one = 같은 명사를 다시 받는 말", d: "a navy hard-shell suitcase를 one으로 받습니다. 형용사는 색 → 종류 순서로 놓습니다." } ],
      notes: [ { t: "hard-shell suitcase", k: "collocation", m: "하드 케이스 여행 가방", tip: "carry-on(기내용 가방), checked bag(부친 짐)." } ] },
    { r: "My suitcase didn't come out on the carousel. It's a navy hard-shell one {mod:with a yellow tag on the handle}.", ko: "…손잡이에 노란 태그가 달린 남색 하드 케이스예요.",
      gram: [ { t: "with + 명사 + 장소 = ~가 달린", d: "생김새를 말할 때 가장 많이 쓰는 틀입니다. a bag with a red ribbon on it(빨간 리본이 달린 가방)." } ] },
    { r: "My suitcase didn't come out on the carousel. It's a navy hard-shell one with a yellow tag on the handle. {ask:Could you let me know as soon as it turns up}?", ko: "…찾으면 바로 알려 주시겠어요?",
      gram: [ { t: "let me know + as soon as + 현재형", d: "let me know = 알려 주세요. as soon as 뒤는 앞으로 일어날 일이어도 현재형(turns up)을 씁니다." } ],
      notes: [ { t: "turn up", k: "phrasal", m: "(잃어버린 것이) 나타나다, 나오다", tip: "Don't worry, it'll turn up(걱정 마, 어디서 나올 거야)." } ],
      trap: [ { ng: "as soon as it will turn up", why: "때를 나타내는 접속사(when, as soon as, once) 뒤에는 will을 쓰지 않습니다." } ] },
    { r: "My suitcase didn't come out on the carousel. It's a navy hard-shell one with a yellow tag on the handle. Could you let me know as soon as it turns up? {add:I'm staying at a hotel near the station}.", ko: "…역 근처 호텔에 묵고 있어요.",
      gram: [ { t: "현재진행 = 지금 묵고 있는 중", d: "연락받을 곳을 알려 주면 부탁이 끝까지 구체적입니다. stay at a hotel(호텔에 묵다)." } ] },
    { r: "My suitcase didn't come out on the carousel. It's a navy hard-shell one with a yellow tag on the handle. Could you let me know as soon as it turns up? I'm staying at a hotel near the station {time:until Friday}.", ko: "수하물 벨트에 제 가방이 안 나왔어요. 손잡이에 노란 태그가 달린 남색 하드 케이스예요. 찾으면 바로 알려 주시겠어요? 금요일까지 역 근처 호텔에 묵어요.",
      gram: [ { t: "until = ~까지 계속", d: "금요일까지 '계속' 머문다는 뜻이라 until입니다. 그때까지 '끝내야' 하는 일에는 by를 씁니다." } ],
      trap: [ { ng: "I'm staying at a hotel near the station by Friday.", why: "계속되는 일은 until, 마감은 by. 비즈니스 회화 4회차 by Thursday와 비교해 보세요." } ] }
  ],
  quiz: {
    blocks: ["My suitcase didn't come out", "on the carousel.", "It's a navy hard-shell one", "with a yellow tag on the handle.", "Could you let me know as soon as it turns up?", "I'm staying at a hotel near the station", "until Friday."],
    orders: [[0,1,2,3,4,5,6]]
  }
}
);
