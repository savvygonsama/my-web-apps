-- 탁구 설정: 대 크기와 물리, 기술, 서브, 선수 능력, 라켓
local Config = {}

Config.VERSION = "0.45.1"

------------------------------------------------------------------------
-- 탁구대와 공 (칸 단위. 실제 비율 그대로, 시간은 조금 느리게 해서 받아칠 여유를 준다)
------------------------------------------------------------------------
Config.Phys = {
	L = 12, -- 대 길이 (Z)
	W = 6.7, -- 대 너비 (X)
	TOP = 2.6, -- 대 윗면 높이
	NETH = 0.62, -- 네트 높이
	R = 0.2, -- 공 반지름 (물리)
	G = 18, -- 중력
	K_D = 0.006, -- 공기 저항
	K_M = 0.0035, -- 회전에 따른 휨
	E_TABLE = 0.88, -- 대에서 튀는 정도
	MU = 0.25, -- 대 마찰 (회전이 속도로 바뀌는 정도)
	SPIN_DECAY = 0.15,
	E_FLOOR = 0.55,
}
Config.BALL_SIZE = 0.6 -- 보이는 공 크기 (잘 보이게 크게)

-- 보이는 크기: 물리는 위 칸 단위 그대로, 세계에 그릴 때만 가로세로 1.5배 · 높이 1.1배 (사람에 비해 탁구대가 크게)
Config.VIS_XZ = 1.5
Config.VIS_Y = 1.1
function Config.toWorld(o: Vector3, p: Vector3): Vector3
	return o + Vector3.new(p.X * Config.VIS_XZ, p.Y * Config.VIS_Y, p.Z * Config.VIS_XZ)
end
function Config.toLocal(o: Vector3, w: Vector3): Vector3
	local d = w - o
	return Vector3.new(d.X / Config.VIS_XZ, d.Y / Config.VIS_Y, d.Z / Config.VIS_XZ)
end
function Config.velWorld(v: Vector3): Vector3
	return Vector3.new(v.X * Config.VIS_XZ, v.Y * Config.VIS_Y, v.Z * Config.VIS_XZ)
end

------------------------------------------------------------------------
-- 랠리 기술
--   speed: 수평 속도, top: 윗회전 (음수면 아랫회전), side: 옆회전
--   readTop / readBack: 들어오는 윗회전 / 아랫회전을 얼마나 이겨 내는지 (0~1), err: 빗나가는 정도 배율
--   (블록은 윗회전에 강하고 아랫회전에 약하다. 커트 · 드라이브 · 플릭은 아랫회전을 잘 걷어 낸다)
------------------------------------------------------------------------
-- 치기 기술: 포핸드 (fh) · 백핸드 (bh) 는 실제 탁구에서 쓰는 이름만. 시그니처 (sp) 는 선수들이 실제로 보여 주는 묘기
--   cat = 어느 슬롯에 들어가나, anim = 휘두르는 동작 (banim = 공이 백핸드 쪽일 때. 스페셜 · AI 만)
--   tier = 단계 (찍는 값), lv = 처음 찍을 수 있는 레벨, req = 먼저 찍어야 하는 기술 { id, 등급 }
--   arc = 네트 위로 띄우는 여유 (클수록 높이 넘어간다)
Config.Shots = {
	-- 포핸드
	{ id = "drive", cat = "fh", anim = "drive", banim = "back", tier = 1, lv = 1, key = "1", name = "포핸드 드라이브", icon = "🔥", speed = 22, top = 120, side = 0, readTop = 0.65, readBack = 0.7, err = 1.0,
		desc = "강한 윗회전. 상대 쪽에서 낮게 꺾여 앞으로 뻗는다" },
	{ id = "block", cat = "fh", anim = "block", banim = "bblock", tier = 1, lv = 1, key = "4", name = "포핸드 블록", icon = "🛡", speed = 0, top = 25, side = 0, readTop = 0.75, readBack = 0.3, err = 0.7, useIncoming = true,
		desc = "빠른 공의 힘을 그대로 돌려준다. 실수가 적다. 아랫회전엔 약하다" },
	{ id = "cut", cat = "fh", anim = "cut", banim = "bcut", tier = 1, lv = 2, key = "3", name = "포핸드 커트", icon = "🔪", speed = 12, top = -110, side = 0, readTop = 0.8, readBack = 0.9, err = 0.8,
		desc = "면을 열고 공 밑을 깎는다 (아랫회전). 느리고 낮게, 상대가 들어 올리기 어렵다" },
	{ id = "long", cat = "fh", anim = "drive", tier = 1, lv = 3, req = { "drive", 1 }, name = "포핸드 롱", icon = "➰", speed = 26, top = 45, side = 0, readTop = 0.72, readBack = 0.4, err = 0.9,
		desc = "회전을 적게, 평평하고 빠르게 받아친다. 아랫회전 공엔 걸리기 쉽다" },
	{ id = "flick", cat = "fh", anim = "flick", banim = "bflick", tier = 2, lv = 6, req = { "cut", 1 }, key = "5", name = "포핸드 플릭", icon = "⚡", speed = 18, top = 70, side = 55, readTop = 0.45, readBack = 0.75, err = 0.95,
		desc = "네트 앞 짧은 공을 손목으로 튕긴다. 옆회전이 섞여 휜다" },
	{ id = "loop", cat = "fh", anim = "drive", tier = 3, lv = 12, req = { "drive", 2 }, arc = 0.7, name = "루프 드라이브", icon = "🌀", speed = 15, top = 200, side = 0, readTop = 0.55, readBack = 0.92, err = 0.85,
		desc = "느리지만 아주 센 윗회전. 높이 넘어가 상대 쪽에서 뚝 떨어지며 튄다. 아랫회전도 걷어 올린다" },
	-- 백핸드
	{ id = "bdrive", cat = "bh", anim = "back", tier = 1, lv = 1, name = "백핸드 드라이브", icon = "🔥", speed = 20, top = 105, side = 0, readTop = 0.6, readBack = 0.65, err = 1.0,
		desc = "몸 앞에서 팔뚝을 펴며 윗회전을 건다" },
	{ id = "bshort", cat = "bh", anim = "bblock", tier = 1, lv = 1, name = "백핸드 쇼트", icon = "🛡", speed = 0, top = 30, side = 0, readTop = 0.8, readBack = 0.3, err = 0.65, useIncoming = true,
		desc = "몸 앞에서 짧게 대 주며 상대 힘으로 돌려보낸다. 가장 안정적" },
	{ id = "bpush", cat = "bh", anim = "bcut", tier = 1, lv = 2, name = "백핸드 커트", icon = "🔪", speed = 11, top = -100, side = 0, readTop = 0.8, readBack = 0.9, err = 0.75,
		desc = "배 앞에서 면을 열고 밀어 깎는다. 짧은 아랫회전 공을 받을 때" },
	{ id = "bflick", cat = "bh", anim = "bflick", tier = 2, lv = 6, req = { "bpush", 1 }, name = "백핸드 플릭", icon = "⚡", speed = 17, top = 75, side = 40, readTop = 0.45, readBack = 0.75, err = 0.95,
		desc = "손목을 감았다가 튕겨 짧은 공을 공격한다" },
	{ id = "chiquita", cat = "bh", anim = "bflick", tier = 3, lv = 14, req = { "bflick", 2 }, name = "치키타", icon = "🍌", speed = 19, top = 95, side = 85, readTop = 0.5, readBack = 0.9, err = 1.0,
		desc = "손목을 크게 감아 공 옆을 긁는 백핸드 플릭. 옆회전이 아주 세서 크게 휜다" },
	-- 포핸드 (계속): 띄우기 · 내리꽂기 · 수비 · 맞받기
	{ id = "lob", cat = "fh", anim = "lob", tier = 1, lv = 4, key = "6", name = "포핸드 로브", icon = "🌙", speed = 9, top = 60, side = 0, readTop = 0.85, readBack = 0.7, err = 0.9, lob = true,
		desc = "멀리 물러나 높이 띄워 버틴다. 스매시를 받아낼 때" },
	{ id = "smash", cat = "fh", anim = "smash", tier = 2, lv = 5, req = { "drive", 1 }, key = "2", name = "포핸드 스매시", icon = "💥", speed = 34, top = 30, side = 0, readTop = 0.5, readBack = 0.45, err = 1.1, needHigh = true,
		desc = "높이 뜬 공을 내리꽂는다. 낮은 공에 쓰면 잘 빗나간다" },
	{ id = "chop", cat = "fh", anim = "cut", tier = 2, lv = 8, req = { "cut", 1 }, arc = 0.45, name = "포핸드 커트 수비", icon = "🪓", speed = 12, top = -175, side = 0, readTop = 0.92, readBack = 0.85, err = 0.85,
		desc = "탁구대에서 멀리 떨어져 위에서 아래로 크게 깎아 넘긴다. 센 드라이브도 아랫회전으로 돌려준다" },
	{ id = "counter", cat = "fh", anim = "drive", tier = 3, lv = 15, req = { "drive", 3 }, counter = true, name = "포핸드 카운터 드라이브", icon = "🎯", speed = 0, top = 150, side = 0, readTop = 0.85, readBack = 0.35, err = 1.15,
		desc = "상대 드라이브를 맞받아 더 빠르게 되돌린다. 들어온 공이 빠를수록 세다" },
	-- 백핸드 (계속)
	{ id = "bchop", cat = "bh", anim = "bcut", tier = 2, lv = 8, req = { "bpush", 1 }, arc = 0.45, name = "백핸드 커트 수비", icon = "🪓", speed = 12, top = -165, side = 0, readTop = 0.92, readBack = 0.85, err = 0.85,
		desc = "몸 앞에서 크게 깎아 내려 센 공을 아랫회전으로 돌려준다" },
	{ id = "bcounter", cat = "bh", anim = "back", tier = 3, lv = 15, req = { "bdrive", 3 }, counter = true, name = "백핸드 카운터 드라이브", icon = "🎯", speed = 0, top = 135, side = 0, readTop = 0.85, readBack = 0.35, err = 1.15,
		desc = "빠른 공을 몸 앞에서 맞받아 더 빠르게 되돌린다" },
	-- 시그니처 (4 · 5 · 6): 기세가 꽉 차야 쓴다 (PERFECT +1, GOOD +0.5, 3 이면 한 번)
	{ id = "switch", cat = "sp", sig = true, anim = "switch", tier = 2, lv = 8, req = { "drive", 2 }, reach = 2.2, name = "핸드 스위치", icon = "🔁", speed = 23, top = 110, side = 0, readTop = 0.65, readBack = 0.7, err = 0.95,
		desc = "라켓을 왼손으로 바꿔 쥐고 친다. 멀리 왼쪽으로 빠지는 공도 닿는다 (팔 닿는 곳 +2.2)" },
	{ id = "behind", cat = "sp", sig = true, anim = "behind", tier = 2, lv = 10, req = { "block", 2 }, reach = 1.8, name = "비하인드 백", icon = "🙃", speed = 15, top = 45, side = 0, readTop = 0.7, readBack = 0.7, err = 1.1,
		desc = "몸을 지나친 공을 라켓을 등 뒤로 돌려 쳐 넘긴다 (팔 닿는 곳 +1.8)" },
	{ id = "tweener", cat = "sp", sig = true, anim = "tweener", tier = 2, lv = 12, req = { "lob", 2 }, reach = 1.5, lob = true, needLow = true, name = "다리 사이 샷", icon = "🦵", speed = 10, top = 55, side = 0, readTop = 0.8, readBack = 0.75, err = 1.0,
		desc = "멀리 물러나 낮게 떨어지는 공을 다리 사이로 쳐 높이 넘긴다. 높은 공엔 잘 빗나간다" },
	{ id = "jsmash", cat = "sp", sig = true, anim = "jsmash", tier = 3, lv = 14, req = { "smash", 2 }, needHigh = true, name = "점프 스매시", icon = "🦅", speed = 42, top = 40, side = 0, readTop = 0.5, readBack = 0.45, err = 1.0,
		desc = "뛰어올라 높은 공을 위에서 내리꽂는다. 스매시보다 훨씬 빠르다" },
	{ id = "around", cat = "sp", sig = true, anim = "drive", tier = 3, lv = 16, req = { "loop", 1 }, reach = 1.6, around = true, name = "어라운드 더 네트", icon = "🌀", speed = 22, top = 70, side = 170, readTop = 0.6, readBack = 0.6, err = 1.05,
		desc = "탁구대 옆으로 크게 빠진 공을 네트 기둥 바깥으로 낮게 돌려 넣는다. 공이 대 밖 멀리 있어야 된다" },
	{ id = "dive", cat = "sp", sig = true, anim = "dive", tier = 2, lv = 9, req = { "block", 1 }, reach = 3.2, name = "다이빙 리턴", icon = "🤸", speed = 14, top = 60, side = 0, readTop = 0.7, readBack = 0.7, err = 1.15,
		desc = "몸을 날려 멀리 빠진 공을 걷어 낸다 (팔 닿는 곳 +3.2). 치고 나면 1초쯤 느리게 일어난다" },
	{ id = "nolook", cat = "sp", sig = true, anim = "nolook", tier = 2, lv = 11, req = { "drive", 2 }, deceive = true, name = "노룩 샷", icon = "😎", speed = 22, top = 100, side = 0, readTop = 0.7, readBack = 0.65, err = 1.0,
		desc = "고개를 딴 데로 돌린 채 친다. 받는 쪽이 방향을 못 읽어 잘 빗나간다" },
	{ id = "turn360", cat = "sp", sig = true, anim = "turn360", tier = 3, lv = 18, req = { "loop", 1 }, spin360 = true, name = "360 턴 샷", icon = "🌪", speed = 30, top = 130, side = 0, readTop = 0.6, readBack = 0.55, err = 1.25,
		desc = "제자리에서 한 바퀴 돌며 그 힘으로 세게 친다. 아주 빠르지만 잘 빗나간다" },
}
Config.SHOT_CATS = { { id = "fh", name = "포핸드" }, { id = "bh", name = "백핸드" }, { id = "sp", name = "시그니처" } }
Config.SIG_NEED = 3 -- 시그니처 기세: PERFECT +1, GOOD +0.5. 꽉 차면 한 번 쓰고 0
Config.REMOVED_TIER = { snake = 2, knuckle = 2, ghost = 3 } -- 없앤 기술: 찍었던 SP 를 돌려준다
Config.BASIC_SHOT = { fh = "drive", bh = "bdrive", sp = "drive" } -- 안 찍은 기술 대신 나가는 것
function Config.shotDef(id: any): any?
	for _, d in ipairs(Config.Shots) do
		if d.id == id then
			return d
		end
	end
	return nil
end

-- 기술 포인트 (SP): 레벨이 오를 때마다 1, 5 레벨마다 1 더. 기술은 3등급까지 찍는다
--   찍는 값 = 단계 + 등급 - 1 (1단계: 1 · 2 · 3, 2단계: 2 · 3 · 4, 3단계: 3 · 4 · 5)
--   등급마다 필요한 레벨 = 처음 레벨 + (등급 - 1) × 5
Config.RANK_MAX = 3
function Config.spForLevel(level: number): number
	return 1 + (level % 5 == 0 and 1 or 0)
end
function Config.skillCost(d: any, rank: number): number
	return d.tier + rank - 1
end
-- 서브는 SP 로 한 번 찍으면 끝 (등급 없음). 배우는 레벨이 높을수록 비싸다
function Config.serveCost(id: string): number?
	for _, l in ipairs(Config.Lessons) do
		if l.id == id and l.kind == "serve" then
			return l.level <= 1 and 0 or (l.level <= 3 and 1 or (l.level <= 7 and 2 or 3))
		end
	end
	return nil
end
function Config.skillLv(d: any, rank: number): number
	return d.lv + (rank - 1) * 5
end
-- 등급이 오를수록: 빠르기 +5%, 회전 +8%, 빗나감 -10% (한 등급마다)
function Config.rankMul(rank: number): (number, number, number)
	local r = math.clamp(rank, 1, Config.RANK_MAX) - 1
	return 1 + 0.05 * r, 1 + 0.08 * r, 1 - 0.1 * r
end

-- 기술 슬롯: 포핸드 3칸 (1 · 2 · 3) · 백핸드 3칸 (1 · 2 · 3) · 시그니처 3칸 (4 · 5 · 6)
--   받을 때 포핸드 · 백핸드는 공 위치로 저절로. 경기 밖에서만 바꿀 수 있다. 안 찍은 기술은 기본 기술로 나간다
Config.SLOTS_DEFAULT = { fh = { "drive", "block", "cut" }, bh = { "bdrive", "bshort", "bpush" }, sp = { "switch", "behind", "tweener" } }
function Config.isShot(id: any): boolean
	return Config.shotDef(id) ~= nil
end
-- 저장된 값이 이상하면 기본으로 채운다 (칸마다 그 쪽 기술만)
function Config.cleanSlots(v: any): { fh: { string }, bh: { string }, sp: { string } }
	local out = { fh = table.clone(Config.SLOTS_DEFAULT.fh), bh = table.clone(Config.SLOTS_DEFAULT.bh), sp = table.clone(Config.SLOTS_DEFAULT.sp) }
	if type(v) == "table" then
		for _, sd in ipairs({ "fh", "bh", "sp" }) do
			local arr = v[sd]
			if type(arr) == "table" then
				for i = 1, 3 do
					local d = Config.shotDef(arr[i])
					if d and d.cat == sd then
						out[sd][i] = arr[i]
					end
				end
			end
		end
	end
	return out
end

------------------------------------------------------------------------
-- 서브: toss = 공을 띄우는 높이 속도, depth = 떨어뜨릴 깊이 범위 (상대 반쪽의 비율, 0 = 네트, 1 = 끝줄)
------------------------------------------------------------------------
Config.Serves = {
	-- 쉬운 것부터: 기본 → 숏 백스핀 → 롱 → 펜듈럼 (고급) → 역펜듈럼 → 하이토스
	{ id = "basic", key = "1", name = "기본 서브", icon = "🏓", speed = 11, top = 25, side = 0, toss = 6, depth = { 0.4, 0.75 },
		desc = "공을 살짝 띄워 앞으로 밀어 넣는다. 회전이 거의 없어 쉽지만 받기도 쉽다" },
	{ id = "shortback", key = "2", name = "숏 백스핀 서브", icon = "⬇", speed = 7.5, top = -120, side = 0, toss = 7, depth = { 0.12, 0.4 },
		desc = "네트 앞에 짧게 떨어지는 강한 아랫회전. 세게 치면 네트에 걸린다" },
	{ id = "fastlong", key = "3", name = "롱 서브", icon = "🏹", speed = 19, top = 75, side = 20, toss = 7, depth = { 0.75, 0.95 },
		desc = "끝줄까지 빠르게 찔러 넣는다" },
	{ id = "pendulum", key = "4", name = "펜듈럼 서브", icon = "🌀", speed = 10, top = -40, side = 110, toss = 8, depth = { 0.2, 0.65 },
		desc = "고급 기술. 팔꿈치를 들고 시계추처럼 몸 바깥에서 안으로 쓸어 친다. 옆회전으로 크게 휜다" },
	{ id = "reverse", key = "5", name = "역펜듈럼 서브", icon = "🔄", speed = 10, top = -40, side = -110, toss = 8, depth = { 0.2, 0.65 },
		desc = "펜듈럼보다 더 어렵다. 반대 방향으로 휘어 섞어 쓰면 상대가 헷갈린다" },
	{ id = "hightoss", key = "6", name = "하이토스 서브", icon = "🚀", speed = 12, top = -25, side = 125, toss = 15, depth = { 0.3, 0.7 },
		desc = "공을 아주 높이 띄워 떨어지는 힘까지 실어 회전이 가장 세다" },
	{ id = "tomahawk", key = "7", anim = "servehit", name = "토마호크 서브", icon = "🪓", speed = 11, top = 30, side = -120, toss = 9, depth = { 0.3, 0.75 },
		desc = "라켓을 세워 들고 몸 안쪽에서 바깥으로 쓸어 친다. 펜듈럼과 반대로 휘는 옆회전" },
	{ id = "bhserve", key = "8", anim = "bflick", name = "백핸드 서브", icon = "🔙", speed = 9, top = -60, side = 95, toss = 7, depth = { 0.15, 0.55 },
		desc = "몸 앞에서 백핸드로 공 옆을 깎아 넣는다. 옆회전 섞인 아랫회전" },
	{ id = "ghost", key = "9", anim = "servebasic", name = "고스트 서브", icon = "👻", speed = 5.5, top = -240, side = 0, toss = 7, depth = { 0.08, 0.2 },
		desc = "아주 짧고 아랫회전이 아주 세다. 두 번째 튐도 네트 앞에 머물러 길게 밀어 받기 어렵다" },
	{ id = "squat", key = "0", anim = "servesquat", name = "스쿼트 서브", icon = "🧎", speed = 10, top = -60, side = -130, toss = 9, depth = { 0.2, 0.6 },
		desc = "치는 순간 무릎을 굽혀 확 주저앉으며 쓸어 친다. 역방향 옆회전이 세다" },
}

------------------------------------------------------------------------
-- 선수 능력 (레벨이 오를 때마다 한 점, 한 능력 최대 20)
------------------------------------------------------------------------
Config.STAT_MAX = 20
Config.Stats = {
	{ id = "power", name = "파워", icon = "💪", desc = "공이 빨라진다" },
	{ id = "spin", name = "회전", icon = "🌀", desc = "거는 회전이 세지고, 상대 회전을 잘 읽는다" },
	{ id = "acc", name = "정확도", icon = "🎯", desc = "노린 곳에 떨어진다" },
	{ id = "foot", name = "발놀림", icon = "👟", desc = "빨리 움직이고 팔이 멀리 닿는다" },
	{ id = "serve", name = "서브", icon = "🎾", desc = "서브 회전이 세지고 정확해진다" },
}
function Config.xpNeed(level: number): number
	return 60 + level * 45
end

------------------------------------------------------------------------
-- 라켓: speed / spin / control 은 능력에 더해진다 (점수 1 = 능력 1.5 쯤)
------------------------------------------------------------------------
-- 라켓 = 날 (나무) + 앞면 러버 + 뒷면 러버. 따로 사서 자유롭게 갈아 끼운다
-- 포핸드는 앞면, 백핸드는 뒷면 러버로 친다 (서브는 앞면)
-- 날 모양: wood 날 · ply 겹판 줄 · tape 테두리 · handle 손잡이 · accent 손잡이 무늬 · metal 손잡이 로고판
--          grip 손잡이 모양 (flare 끝이 넓은 · straight 곧은 · anatomic 가운데 볼록) · head 날 크기 배율
-- 등급
Config.Tiers = {
	{ name = "하급", color = Color3.fromRGB(150, 150, 150) },
	{ name = "보통", color = Color3.fromRGB(230, 230, 230) },
	{ name = "고급", color = Color3.fromRGB(110, 220, 120) },
	{ name = "희귀", color = Color3.fromRGB(90, 170, 255) },
	{ name = "전설", color = Color3.fromRGB(255, 170, 50) },
	{ name = "신화", color = Color3.fromRGB(255, 80, 140) },
}
local function B(t: { [string]: any }): { [string]: any }
	t.tape = t.tape or Color3.fromRGB(40, 40, 40)
	t.handle = t.handle or t.wood
	t.ply = t.ply or t.wood
	t.accent = t.accent or t.ply
	t.metal = t.metal or Color3.fromRGB(200, 200, 206)
	t.grip = t.grip or "flare"
	-- 날은 회전을 정하지 않는다 (회전은 러버가). 대신 무게 (g) · 구조를 보여 준다
	t.weight = t.weight or math.floor(80 + t.speed * 1.2 + (t.carbon and 3 or 0) + (t.head and t.head > 1 and 4 or 0) + 0.5)
	t.layers = t.layers or (t.carbon and "나무 5겹 + 카본 2겹" or "나무 5겹")
	return t
end
Config.Blades = {
	-- 하급: 싸지만 나쁘다
	B({ id = "toy", layers = "합판 1장", name = "문방구 라켓", tier = 1, price = 30, speed = -2, spin = -2, control = 0, grip = "straight", logo = "TOY",
		wood = Color3.fromRGB(232, 206, 160), tape = Color3.fromRGB(232, 206, 160), handle = Color3.fromRGB(225, 200, 155), accent = Color3.fromRGB(200, 60, 60), metal = Color3.fromRGB(230, 230, 230) }),
	B({ id = "plywood", layers = "합판 3겹", name = "합판 연습채", tier = 1, price = 80, speed = -1, spin = -1, control = 1, head = 1.1, grip = "straight", logo = "PLY",
		wood = Color3.fromRGB(176, 140, 96), ply = Color3.fromRGB(130, 100, 66), tape = Color3.fromRGB(120, 90, 60), handle = Color3.fromRGB(166, 130, 88) }),
	-- 보통
	B({ id = "basic", name = "연습용 5겹", tier = 2, price = 0, speed = 0, spin = 0, control = 2, grip = "straight", logo = "PRACTICE",
		wood = Color3.fromRGB(214, 180, 132), ply = Color3.fromRGB(176, 136, 90), handle = Color3.fromRGB(205, 168, 118), accent = Color3.fromRGB(150, 110, 70), metal = Color3.fromRGB(190, 190, 196) }),
	B({ id = "allround", name = "올라운드 5겹", tier = 2, price = 400, speed = 1, spin = 1, control = 2, logo = "ALL-ROUND",
		wood = Color3.fromRGB(226, 196, 150), ply = Color3.fromRGB(150, 96, 60), tape = Color3.fromRGB(200, 30, 40), handle = Color3.fromRGB(236, 214, 176), accent = Color3.fromRGB(170, 40, 40), metal = Color3.fromRGB(210, 210, 216) }),
	-- 고급
	B({ id = "spinner", layers = "편백 단판", name = "편백 단판", tier = 3, price = 2000, speed = 2, spin = 3, control = 1, grip = "anatomic", logo = "HINOKI",
		wood = Color3.fromRGB(240, 214, 160), tape = Color3.fromRGB(40, 70, 160), handle = Color3.fromRGB(150, 96, 56), accent = Color3.fromRGB(60, 100, 200), metal = Color3.fromRGB(200, 205, 220) }),
	B({ id = "carbon", name = "카본 공격형", tier = 3, price = 2000, speed = 4, spin = 0, control = 0, carbon = true, logo = "CARBON 5+2",
		wood = Color3.fromRGB(198, 162, 112), ply = Color3.fromRGB(30, 30, 34), tape = Color3.fromRGB(20, 20, 22), handle = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(220, 30, 40), metal = Color3.fromRGB(230, 190, 80) }),
	B({ id = "defender", layers = "나무 5겹 (수비용 넓은 날)", name = "수비형 커트 (넓은 날)", tier = 3, price = 2000, speed = -1, spin = 2, control = 4, cutBonus = true, head = 1.08, grip = "straight", logo = "DEFENSE",
		wood = Color3.fromRGB(236, 220, 186), ply = Color3.fromRGB(190, 160, 120), tape = Color3.fromRGB(30, 140, 80), handle = Color3.fromRGB(240, 226, 196), accent = Color3.fromRGB(40, 140, 80), metal = Color3.fromRGB(200, 210, 200) }),
	B({ id = "balsa", layers = "발사 + 나무 7겹", name = "발사 경량 7겹", tier = 3, price = 3000, speed = 2, spin = 3, control = 3, grip = "anatomic", logo = "LIGHT 7",
		wood = Color3.fromRGB(246, 232, 200), ply = Color3.fromRGB(200, 170, 120), tape = Color3.fromRGB(240, 240, 240), handle = Color3.fromRGB(244, 230, 196), accent = Color3.fromRGB(90, 170, 220), metal = Color3.fromRGB(220, 225, 235) }),
	-- 희귀
	B({ id = "koto", layers = "나무 7겹 (고토 겉판)", name = "고토 7겹 공격형", tier = 4, price = 5000, speed = 4, spin = 2, control = 2, logo = "KOTO 7",
		wood = Color3.fromRGB(232, 200, 140), ply = Color3.fromRGB(120, 70, 36), tape = Color3.fromRGB(200, 150, 40), handle = Color3.fromRGB(120, 70, 36), accent = Color3.fromRGB(230, 180, 60), metal = Color3.fromRGB(240, 200, 90) }),
	B({ id = "ebony", layers = "나무 5겹 (흑단 겉판)", name = "흑단 공격형", tier = 4, price = 7000, speed = 5, spin = 3, control = 1, grip = "anatomic", logo = "EBONY",
		wood = Color3.fromRGB(46, 34, 30), ply = Color3.fromRGB(150, 110, 70), tape = Color3.fromRGB(180, 150, 90), handle = Color3.fromRGB(40, 28, 24), accent = Color3.fromRGB(200, 170, 100), metal = Color3.fromRGB(230, 200, 120) }),
	B({ id = "titanium", layers = "나무 5겹 + 티타늄 카본", name = "티타늄 카본", tier = 4, price = 12000, speed = 6, spin = 2, control = 1, carbon = true, logo = "TI-CARBON",
		wood = Color3.fromRGB(226, 206, 170), ply = Color3.fromRGB(40, 44, 52), tape = Color3.fromRGB(60, 64, 72), handle = Color3.fromRGB(60, 64, 72), accent = Color3.fromRGB(120, 200, 255), metal = Color3.fromRGB(220, 226, 236) }),
	-- 전설
	B({ id = "thunder", layers = "나무 5겹 + 아릴레이트 카본", name = "아릴레이트 카본 프로", tier = 5, price = 20000, speed = 6, spin = 3, control = 3, carbon = true, logo = "ALC PRO",
		wood = Color3.fromRGB(236, 214, 172), ply = Color3.fromRGB(120, 180, 255), tape = Color3.fromRGB(110, 190, 255), handle = Color3.fromRGB(26, 30, 52), accent = Color3.fromRGB(255, 220, 60), metal = Color3.fromRGB(255, 214, 90),
		glow = Color3.fromRGB(120, 190, 255) }),
	B({ id = "phoenix", layers = "나무 5겹 + 자일론 카본", name = "자일론 카본 프로", tier = 5, price = 35000, speed = 7, spin = 4, control = 3, carbon = true, grip = "anatomic", logo = "ZLC PRO",
		wood = Color3.fromRGB(240, 220, 178), ply = Color3.fromRGB(255, 170, 40), tape = Color3.fromRGB(255, 150, 30), handle = Color3.fromRGB(56, 16, 12), accent = Color3.fromRGB(255, 190, 60), metal = Color3.fromRGB(255, 200, 90),
		glow = Color3.fromRGB(255, 130, 40) }),
	-- 신화
	B({ id = "galaxy", layers = "나무 5겹 + 슈퍼 자일론 카본", name = "슈퍼 자일론 (한정판)", tier = 6, price = 90000, speed = 8, spin = 6, control = 5, carbon = true, logo = "SUPER ZLC",
		wood = Color3.fromRGB(242, 228, 192), ply = Color3.fromRGB(180, 120, 255), tape = Color3.fromRGB(170, 110, 255), handle = Color3.fromRGB(24, 16, 50), accent = Color3.fromRGB(120, 230, 255), metal = Color3.fromRGB(230, 220, 255),
		glow = Color3.fromRGB(170, 120, 255) }),
	B({ id = "sunking", layers = "장인 수제 편백 7겹 + 자일론", name = "장인 수제 마스터", tier = 6, price = 160000, speed = 9, spin = 7, control = 6, carbon = true, grip = "anatomic", logo = "MASTER",
		wood = Color3.fromRGB(238, 206, 166), ply = Color3.fromRGB(255, 150, 30), tape = Color3.fromRGB(255, 220, 90), handle = Color3.fromRGB(120, 60, 20), accent = Color3.fromRGB(255, 240, 160), metal = Color3.fromRGB(255, 215, 80),
		glow = Color3.fromRGB(255, 200, 60) }),
	-- ── 0.21 추가: 브랜드마다 라인업 (DONGNE · PING PRO · MOKU WORKS · KAIRO · GLITCH) ──
	B({ id = "dn_kids", layers = "합판 3겹 (작은 날)", name = "어린이 라켓", tier = 1, price = 50, speed = -2, spin = -1, control = 1, head = 0.94, grip = "straight", logo = "KIDS",
		wood = Color3.fromRGB(240, 214, 150), tape = Color3.fromRGB(250, 200, 40), handle = Color3.fromRGB(250, 200, 40), accent = Color3.fromRGB(40, 160, 230), metal = Color3.fromRGB(240, 240, 240) }),
	B({ id = "dn_market", name = "시장표 5겹", tier = 2, price = 250, speed = 0, spin = 0, control = 1, grip = "straight", logo = "MARKET 5",
		wood = Color3.fromRGB(214, 176, 120), ply = Color3.fromRGB(160, 120, 76), tape = Color3.fromRGB(230, 190, 50), handle = Color3.fromRGB(200, 160, 100), accent = Color3.fromRGB(230, 190, 50) }),
	B({ id = "pp_club", name = "PING PRO 클럽 5겹", tier = 2, price = 700, speed = 1, spin = 1, control = 3, logo = "CLUB 5",
		wood = Color3.fromRGB(228, 200, 156), ply = Color3.fromRGB(140, 100, 64), tape = Color3.fromRGB(30, 30, 32), handle = Color3.fromRGB(232, 226, 210), accent = Color3.fromRGB(30, 30, 32), metal = Color3.fromRGB(210, 210, 214) }),
	B({ id = "pp_tour", name = "PING PRO 투어 7겹", tier = 3, price = 2500, speed = 3, spin = 2, control = 2, logo = "TOUR 7",
		wood = Color3.fromRGB(230, 202, 150), ply = Color3.fromRGB(110, 70, 40), tape = Color3.fromRGB(212, 255, 64), handle = Color3.fromRGB(36, 36, 38), accent = Color3.fromRGB(212, 255, 64), metal = Color3.fromRGB(220, 220, 224) }),
	B({ id = "pp_carbon", name = "PING PRO 클럽 카본", tier = 3, price = 2800, speed = 4, spin = 1, control = 1, carbon = true, logo = "CLUB CARBON",
		wood = Color3.fromRGB(220, 190, 140), ply = Color3.fromRGB(28, 28, 30), tape = Color3.fromRGB(28, 28, 30), handle = Color3.fromRGB(238, 234, 222), accent = Color3.fromRGB(28, 28, 30), metal = Color3.fromRGB(200, 200, 204) }),
	B({ id = "pp_elite", name = "PING PRO 엘리트 ALC", tier = 4, price = 9000, speed = 5, spin = 3, control = 2, carbon = true, grip = "anatomic", logo = "ELITE ALC",
		wood = Color3.fromRGB(236, 214, 170), ply = Color3.fromRGB(200, 200, 190), tape = Color3.fromRGB(238, 234, 222), handle = Color3.fromRGB(20, 20, 22), accent = Color3.fromRGB(212, 255, 64), metal = Color3.fromRGB(230, 230, 236) }),
	B({ id = "mk_kiri", layers = "오동 단판", name = "MOKU 오동 단판", tier = 2, price = 900, speed = 0, spin = 2, control = 3, grip = "straight", logo = "KIRI",
		wood = Color3.fromRGB(222, 196, 160), tape = Color3.fromRGB(120, 84, 50), handle = Color3.fromRGB(200, 170, 128), accent = Color3.fromRGB(120, 84, 50), metal = Color3.fromRGB(196, 180, 150) }),
	B({ id = "mk_limba", layers = "림바 겉판 5겹", name = "MOKU 림바 5겹", tier = 3, price = 1800, speed = 1, spin = 3, control = 3, logo = "LIMBA 5",
		wood = Color3.fromRGB(236, 214, 168), ply = Color3.fromRGB(180, 140, 90), tape = Color3.fromRGB(90, 120, 70), handle = Color3.fromRGB(176, 136, 90), accent = Color3.fromRGB(90, 120, 70), metal = Color3.fromRGB(200, 196, 170) }),
	B({ id = "mk_walnut", layers = "호두 겉판 7겹", name = "MOKU 호두 7겹", tier = 4, price = 6000, speed = 4, spin = 3, control = 2, logo = "WALNUT 7",
		wood = Color3.fromRGB(120, 84, 56), ply = Color3.fromRGB(200, 160, 110), tape = Color3.fromRGB(196, 150, 96), handle = Color3.fromRGB(96, 64, 40), accent = Color3.fromRGB(230, 200, 140), metal = Color3.fromRGB(220, 196, 140) }),
	B({ id = "mk_hinoki9", layers = "편백 단판 9mm", name = "MOKU 편백 9mm", tier = 4, price = 8000, speed = 3, spin = 5, control = 2, grip = "anatomic", logo = "HINOKI 9",
		wood = Color3.fromRGB(244, 222, 176), tape = Color3.fromRGB(160, 40, 40), handle = Color3.fromRGB(140, 90, 52), accent = Color3.fromRGB(160, 40, 40), metal = Color3.fromRGB(220, 200, 160) }),
	B({ id = "mk_ancient", layers = "천년 고목 단판", name = "MOKU 천년 고목", tier = 5, price = 40000, speed = 5, spin = 7, control = 4, grip = "anatomic", logo = "ANCIENT",
		wood = Color3.fromRGB(180, 140, 96), ply = Color3.fromRGB(90, 60, 36), tape = Color3.fromRGB(240, 210, 140), handle = Color3.fromRGB(70, 46, 28), accent = Color3.fromRGB(255, 220, 140), metal = Color3.fromRGB(255, 214, 120), glow = Color3.fromRGB(255, 200, 120) }),
	B({ id = "kr_rookie", name = "KAIRO 루키 카본", tier = 3, price = 2200, speed = 4, spin = 0, control = 0, carbon = true, logo = "ROOKIE C",
		wood = Color3.fromRGB(210, 178, 130), ply = Color3.fromRGB(30, 30, 32), tape = Color3.fromRGB(230, 50, 50), handle = Color3.fromRGB(30, 30, 32), accent = Color3.fromRGB(230, 50, 50), metal = Color3.fromRGB(220, 220, 224) }),
	B({ id = "kr_blitz", name = "KAIRO 블리츠", tier = 4, price = 10000, speed = 6, spin = 1, control = 0, carbon = true, logo = "BLITZ",
		wood = Color3.fromRGB(222, 196, 150), ply = Color3.fromRGB(230, 50, 50), tape = Color3.fromRGB(20, 20, 22), handle = Color3.fromRGB(230, 50, 50), accent = Color3.fromRGB(20, 20, 22), metal = Color3.fromRGB(240, 240, 244) }),
	B({ id = "kr_inferno", layers = "나무 5겹 + 자일론 카본", name = "KAIRO 인페르노", tier = 5, price = 45000, speed = 8, spin = 3, control = 1, carbon = true, logo = "INFERNO",
		wood = Color3.fromRGB(232, 206, 160), ply = Color3.fromRGB(255, 80, 30), tape = Color3.fromRGB(255, 80, 30), handle = Color3.fromRGB(24, 10, 8), accent = Color3.fromRGB(255, 160, 40), metal = Color3.fromRGB(255, 190, 80), glow = Color3.fromRGB(255, 70, 30) }),
	B({ id = "kr_zero", layers = "나무 5겹 + 슈퍼 자일론 카본", name = "KAIRO 제로 (한정판)", tier = 6, price = 120000, speed = 9, spin = 4, control = 3, carbon = true, logo = "ZERO",
		wood = Color3.fromRGB(236, 220, 186), ply = Color3.fromRGB(10, 10, 12), tape = Color3.fromRGB(240, 240, 244), handle = Color3.fromRGB(10, 10, 12), accent = Color3.fromRGB(255, 40, 40), metal = Color3.fromRGB(240, 240, 244), glow = Color3.fromRGB(255, 40, 60) }),
	B({ id = "gl_wall", layers = "나무 5겹 (수비용 넓은 날)", name = "GLITCH 더 월", tier = 3, price = 2400, speed = -2, spin = 2, control = 5, cutBonus = true, head = 1.08, grip = "straight", logo = "THE WALL",
		wood = Color3.fromRGB(226, 212, 178), ply = Color3.fromRGB(60, 60, 64), tape = Color3.fromRGB(212, 255, 64), handle = Color3.fromRGB(40, 40, 44), accent = Color3.fromRGB(212, 255, 64), metal = Color3.fromRGB(200, 210, 200) }),
	B({ id = "gl_chaos", layers = "나무 7겹 (수비용 넓은 날)", name = "GLITCH 카오스", tier = 4, price = 9000, speed = 0, spin = 3, control = 6, cutBonus = true, head = 1.1, grip = "straight", logo = "CHAOS",
		wood = Color3.fromRGB(214, 204, 176), ply = Color3.fromRGB(212, 255, 64), tape = Color3.fromRGB(10, 10, 12), handle = Color3.fromRGB(212, 255, 64), accent = Color3.fromRGB(150, 60, 255), metal = Color3.fromRGB(212, 255, 64), glow = Color3.fromRGB(170, 255, 60) }),
	-- ── 0.25 추가: 매장마다 라켓 · 러버 둘 다 (SURGE · MOCHI · BACKCOURT · HOPSTEP 라켓) ──
	B({ id = "sgb_spring", name = "SURGE 스프링 5겹", tier = 2, price = 600, speed = 1, spin = 0, control = 2, logo = "SPRING",
		wood = Color3.fromRGB(226, 200, 156), ply = Color3.fromRGB(70, 160, 255), tape = Color3.fromRGB(70, 160, 255), handle = Color3.fromRGB(24, 40, 70), accent = Color3.fromRGB(70, 160, 255) }),
	B({ id = "sgb_coil", name = "SURGE 코일 카본", tier = 3, price = 2400, speed = 4, spin = 1, control = 1, carbon = true, logo = "COIL",
		wood = Color3.fromRGB(218, 190, 144), ply = Color3.fromRGB(30, 34, 44), tape = Color3.fromRGB(70, 160, 255), handle = Color3.fromRGB(30, 34, 44), accent = Color3.fromRGB(70, 160, 255), metal = Color3.fromRGB(210, 226, 240) }),
	B({ id = "sgb_alc", layers = "나무 5겹 + 아릴레이트 카본", name = "SURGE 볼트 ALC", tier = 4, price = 9500, speed = 5, spin = 2, control = 2, carbon = true, grip = "anatomic", logo = "VOLT ALC",
		wood = Color3.fromRGB(232, 210, 166), ply = Color3.fromRGB(120, 190, 255), tape = Color3.fromRGB(240, 240, 244), handle = Color3.fromRGB(18, 30, 60), accent = Color3.fromRGB(120, 190, 255), metal = Color3.fromRGB(230, 236, 244) }),
	B({ id = "sgb_bolt", layers = "나무 5겹 + 자일론 카본", name = "SURGE 썬더볼트 ZLC", tier = 5, price = 38000, speed = 7, spin = 3, control = 2, carbon = true, logo = "THUNDERBOLT",
		wood = Color3.fromRGB(236, 216, 172), ply = Color3.fromRGB(60, 150, 255), tape = Color3.fromRGB(60, 150, 255), handle = Color3.fromRGB(10, 18, 40), accent = Color3.fromRGB(160, 220, 255), metal = Color3.fromRGB(220, 236, 255), glow = Color3.fromRGB(80, 170, 255) }),
	B({ id = "mcb_soft", name = "MOCHI 말랑 5겹", tier = 2, price = 650, speed = 0, spin = 2, control = 3, grip = "anatomic", logo = "SOFT 5",
		wood = Color3.fromRGB(240, 220, 190), ply = Color3.fromRGB(255, 160, 200), tape = Color3.fromRGB(255, 160, 200), handle = Color3.fromRGB(250, 236, 226), accent = Color3.fromRGB(255, 120, 180) }),
	B({ id = "mcb_chewy", layers = "나무 7겹", name = "MOCHI 쫀득 7겹", tier = 3, price = 2100, speed = 2, spin = 3, control = 2, logo = "CHEWY 7",
		wood = Color3.fromRGB(236, 212, 176), ply = Color3.fromRGB(200, 120, 150), tape = Color3.fromRGB(255, 120, 180), handle = Color3.fromRGB(255, 200, 220), accent = Color3.fromRGB(255, 120, 180) }),
	B({ id = "mcb_rice", name = "MOCHI 찹쌀 카본", tier = 4, price = 8500, speed = 4, spin = 4, control = 2, carbon = true, grip = "anatomic", logo = "RICE C",
		wood = Color3.fromRGB(244, 234, 214), ply = Color3.fromRGB(250, 248, 240), tape = Color3.fromRGB(255, 120, 180), handle = Color3.fromRGB(250, 248, 240), accent = Color3.fromRGB(255, 120, 180), metal = Color3.fromRGB(255, 220, 236) }),
	B({ id = "mcb_moon", layers = "나무 5겹 + 슈퍼 자일론 카본", name = "MOCHI 보름달 (한정판)", tier = 6, price = 110000, speed = 8, spin = 6, control = 4, carbon = true, grip = "anatomic", logo = "FULL MOON",
		wood = Color3.fromRGB(246, 238, 220), ply = Color3.fromRGB(255, 230, 160), tape = Color3.fromRGB(255, 236, 200), handle = Color3.fromRGB(40, 30, 60), accent = Color3.fromRGB(255, 200, 220), metal = Color3.fromRGB(255, 240, 210), glow = Color3.fromRGB(255, 220, 230) }),
	B({ id = "bcb_guard", layers = "나무 5겹 (수비용 넓은 날)", name = "BACKCOURT 가드 5겹", tier = 2, price = 550, speed = -1, spin = 1, control = 4, cutBonus = true, head = 1.06, grip = "straight", logo = "GUARD",
		wood = Color3.fromRGB(228, 210, 176), ply = Color3.fromRGB(180, 140, 100), tape = Color3.fromRGB(255, 140, 50), handle = Color3.fromRGB(60, 44, 34), accent = Color3.fromRGB(255, 140, 50) }),
	B({ id = "bcb_rally", layers = "나무 7겹", name = "BACKCOURT 랠리 7겹", tier = 3, price = 2300, speed = 1, spin = 2, control = 4, grip = "straight", logo = "RALLY 7",
		wood = Color3.fromRGB(224, 198, 150), ply = Color3.fromRGB(140, 90, 50), tape = Color3.fromRGB(255, 140, 50), handle = Color3.fromRGB(240, 230, 214), accent = Color3.fromRGB(255, 140, 50) }),
	B({ id = "bcb_wall", layers = "나무 5겹 + 카본 (수비용 넓은 날)", name = "BACKCOURT 벽 카본", tier = 4, price = 9000, speed = 3, spin = 2, control = 5, carbon = true, cutBonus = true, head = 1.06, logo = "BACK WALL",
		wood = Color3.fromRGB(230, 212, 176), ply = Color3.fromRGB(30, 30, 32), tape = Color3.fromRGB(30, 30, 32), handle = Color3.fromRGB(255, 140, 50), accent = Color3.fromRGB(255, 170, 90), metal = Color3.fromRGB(240, 220, 200) }),
	B({ id = "hsb_feather", layers = "발사 + 나무 5겹", name = "HOPSTEP 깃털 경량", tier = 3, price = 2000, speed = 3, spin = 1, control = 2, logo = "FEATHER",
		wood = Color3.fromRGB(248, 238, 214), ply = Color3.fromRGB(80, 230, 220), tape = Color3.fromRGB(80, 230, 220), handle = Color3.fromRGB(240, 250, 250), accent = Color3.fromRGB(80, 230, 220) }),
	B({ id = "hsb_jump", name = "HOPSTEP 점프 카본", tier = 4, price = 8800, speed = 5, spin = 2, control = 1, carbon = true, logo = "JUMP C",
		wood = Color3.fromRGB(226, 206, 166), ply = Color3.fromRGB(20, 60, 70), tape = Color3.fromRGB(80, 230, 220), handle = Color3.fromRGB(20, 60, 70), accent = Color3.fromRGB(80, 230, 220), metal = Color3.fromRGB(210, 250, 246) }),
	B({ id = "hsb_sky", layers = "나무 5겹 + 자일론 카본", name = "HOPSTEP 스카이 ZLC", tier = 5, price = 36000, speed = 7, spin = 3, control = 3, carbon = true, grip = "anatomic", logo = "SKY ZLC",
		wood = Color3.fromRGB(240, 230, 200), ply = Color3.fromRGB(140, 240, 255), tape = Color3.fromRGB(140, 240, 255), handle = Color3.fromRGB(10, 40, 60), accent = Color3.fromRGB(255, 255, 255), metal = Color3.fromRGB(220, 250, 255), glow = Color3.fromRGB(100, 240, 255) }),
	-- ── 0.26 추가: 브랜드마다 라켓 6개 이상 ──
	B({ id = "dn_pencil", layers = "나무 7겹 (연필 나무)", name = "DONGNE 연필깎이 7겹", tier = 2, price = 400, speed = 1, spin = 0, control = 1, grip = "straight", logo = "PENCIL 7",
		wood = Color3.fromRGB(236, 204, 140), ply = Color3.fromRGB(240, 200, 60), tape = Color3.fromRGB(240, 200, 60), handle = Color3.fromRGB(232, 190, 60), accent = Color3.fromRGB(40, 40, 40) }),
	B({ id = "dn_bargain", name = "DONGNE 떨이 카본", tier = 3, price = 1200, speed = 3, spin = 0, control = 0, carbon = true, grip = "straight", logo = "SALE CARBON",
		wood = Color3.fromRGB(214, 182, 130), ply = Color3.fromRGB(40, 40, 40), tape = Color3.fromRGB(230, 60, 50), handle = Color3.fromRGB(200, 170, 120), accent = Color3.fromRGB(230, 60, 50) }),
	B({ id = "sgb_wave", layers = "나무 7겹", name = "SURGE 웨이브 7겹", tier = 3, price = 1800, speed = 3, spin = 2, control = 2, logo = "WAVE 7",
		wood = Color3.fromRGB(230, 206, 160), ply = Color3.fromRGB(90, 150, 220), tape = Color3.fromRGB(240, 240, 244), handle = Color3.fromRGB(70, 160, 255), accent = Color3.fromRGB(70, 160, 255) }),
	B({ id = "sgb_supercell", layers = "나무 5겹 + 슈퍼 자일론 카본", name = "SURGE 슈퍼셀 (한정판)", tier = 6, price = 130000, speed = 9, spin = 5, control = 3, carbon = true, logo = "SUPERCELL",
		wood = Color3.fromRGB(238, 222, 184), ply = Color3.fromRGB(40, 120, 255), tape = Color3.fromRGB(20, 24, 40), handle = Color3.fromRGB(20, 24, 40), accent = Color3.fromRGB(120, 200, 255), metal = Color3.fromRGB(210, 230, 255), glow = Color3.fromRGB(60, 140, 255) }),
	B({ id = "mcb_mugwort", layers = "편백 단판", name = "MOCHI 쑥떡 편백", tier = 3, price = 2600, speed = 2, spin = 4, control = 2, grip = "anatomic", logo = "MUGWORT",
		wood = Color3.fromRGB(236, 214, 164), tape = Color3.fromRGB(110, 150, 90), handle = Color3.fromRGB(120, 160, 100), accent = Color3.fromRGB(255, 120, 180) }),
	B({ id = "mcb_sakura", layers = "나무 5겹 + 아릴레이트 카본", name = "MOCHI 벚꽃 ALC", tier = 5, price = 36000, speed = 6, spin = 5, control = 3, carbon = true, grip = "anatomic", logo = "SAKURA ALC",
		wood = Color3.fromRGB(244, 228, 210), ply = Color3.fromRGB(255, 170, 200), tape = Color3.fromRGB(255, 170, 200), handle = Color3.fromRGB(250, 240, 244), accent = Color3.fromRGB(255, 120, 180), metal = Color3.fromRGB(255, 220, 236), glow = Color3.fromRGB(255, 150, 200) }),
	B({ id = "glb_pixel", layers = "나무 5겹 (수비용 넓은 날)", name = "GLITCH 픽셀 5겹", tier = 2, price = 700, speed = -1, spin = 1, control = 3, cutBonus = true, head = 1.06, grip = "straight", logo = "PIXEL",
		wood = Color3.fromRGB(222, 206, 172), ply = Color3.fromRGB(212, 255, 64), tape = Color3.fromRGB(212, 255, 64), handle = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(212, 255, 64) }),
	B({ id = "glb_buffer", layers = "나무 7겹 (수비용 넓은 날)", name = "GLITCH 버퍼 7겹", tier = 3, price = 2300, speed = 0, spin = 2, control = 4, cutBonus = true, head = 1.06, grip = "straight", logo = "BUFFER",
		wood = Color3.fromRGB(218, 204, 174), ply = Color3.fromRGB(150, 60, 255), tape = Color3.fromRGB(150, 60, 255), handle = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(212, 255, 64) }),
	B({ id = "glb_404", layers = "나무 7겹 + 카본 (수비용 넓은 날)", name = "GLITCH 404", tier = 5, price = 34000, speed = 2, spin = 4, control = 6, carbon = true, cutBonus = true, head = 1.1, grip = "straight", logo = "404",
		wood = Color3.fromRGB(214, 206, 180), ply = Color3.fromRGB(10, 10, 12), tape = Color3.fromRGB(212, 255, 64), handle = Color3.fromRGB(10, 10, 12), accent = Color3.fromRGB(212, 255, 64), metal = Color3.fromRGB(212, 255, 64), glow = Color3.fromRGB(190, 255, 60) }),
	B({ id = "glb_void", layers = "나무 7겹 + 슈퍼 자일론 (수비용 넓은 날)", name = "GLITCH 보이드 (한정판)", tier = 6, price = 120000, speed = 4, spin = 5, control = 8, carbon = true, cutBonus = true, head = 1.1, grip = "straight", logo = "VOID",
		wood = Color3.fromRGB(40, 34, 50), ply = Color3.fromRGB(150, 60, 255), tape = Color3.fromRGB(150, 60, 255), handle = Color3.fromRGB(8, 8, 10), accent = Color3.fromRGB(212, 255, 64), metal = Color3.fromRGB(190, 150, 255), glow = Color3.fromRGB(150, 70, 255) }),
	B({ id = "bcb_warmup", layers = "합판 3겹", name = "BACKCOURT 몸풀기 합판", tier = 1, price = 90, speed = -1, spin = -1, control = 2, grip = "straight", logo = "WARM-UP",
		wood = Color3.fromRGB(200, 170, 120), ply = Color3.fromRGB(150, 116, 80), tape = Color3.fromRGB(255, 140, 50), handle = Color3.fromRGB(190, 160, 110), accent = Color3.fromRGB(255, 140, 50) }),
	B({ id = "bcb_endline", layers = "나무 5겹 + 자일론 카본", name = "BACKCOURT 엔드라인 ZLC", tier = 5, price = 34000, speed = 5, spin = 4, control = 5, carbon = true, cutBonus = true, logo = "ENDLINE",
		wood = Color3.fromRGB(234, 216, 180), ply = Color3.fromRGB(255, 140, 50), tape = Color3.fromRGB(255, 140, 50), handle = Color3.fromRGB(30, 26, 24), accent = Color3.fromRGB(255, 200, 120), metal = Color3.fromRGB(255, 220, 180), glow = Color3.fromRGB(255, 140, 50) }),
	B({ id = "bcb_final", layers = "나무 7겹 + 슈퍼 자일론 카본", name = "BACKCOURT 파이널 (한정판)", tier = 6, price = 120000, speed = 7, spin = 5, control = 7, carbon = true, cutBonus = true, head = 1.04, logo = "FINAL",
		wood = Color3.fromRGB(240, 226, 196), ply = Color3.fromRGB(255, 120, 30), tape = Color3.fromRGB(250, 250, 246), handle = Color3.fromRGB(255, 120, 30), accent = Color3.fromRGB(30, 26, 24), metal = Color3.fromRGB(255, 210, 150), glow = Color3.fromRGB(255, 150, 60) }),
	B({ id = "hsb_bunny", name = "HOPSTEP 토끼 5겹", tier = 2, price = 500, speed = 1, spin = 0, control = 2, logo = "BUNNY",
		wood = Color3.fromRGB(244, 226, 196), ply = Color3.fromRGB(255, 170, 200), tape = Color3.fromRGB(80, 230, 220), handle = Color3.fromRGB(250, 250, 250), accent = Color3.fromRGB(80, 230, 220) }),
	B({ id = "hsb_cloud", layers = "발사 + 나무 7겹", name = "HOPSTEP 구름 경량 7겹", tier = 4, price = 7500, speed = 4, spin = 3, control = 3, grip = "anatomic", logo = "CLOUD 7",
		wood = Color3.fromRGB(248, 240, 222), ply = Color3.fromRGB(180, 230, 255), tape = Color3.fromRGB(250, 250, 255), handle = Color3.fromRGB(200, 240, 250), accent = Color3.fromRGB(80, 230, 220) }),
	B({ id = "hsb_orbit", layers = "나무 5겹 + 슈퍼 자일론 카본", name = "HOPSTEP 오빗 (한정판)", tier = 6, price = 130000, speed = 9, spin = 5, control = 4, carbon = true, logo = "ORBIT",
		wood = Color3.fromRGB(236, 228, 206), ply = Color3.fromRGB(80, 230, 220), tape = Color3.fromRGB(10, 30, 40), handle = Color3.fromRGB(10, 30, 40), accent = Color3.fromRGB(200, 255, 250), metal = Color3.fromRGB(200, 255, 250), glow = Color3.fromRGB(80, 240, 230) }),
	-- ── BACKDOOR (뒷골목 비밀 상점) 전용 ──
	B({ id = "bd_iron", layers = "녹슨 쇠판 1장", name = "BACKDOOR 녹슨 쇠판", tier = 4, price = 6666, speed = 6, spin = -1, control = 0, grip = "straight", logo = "IRON",
		wood = Color3.fromRGB(120, 84, 66), tape = Color3.fromRGB(60, 40, 34), handle = Color3.fromRGB(50, 40, 36), accent = Color3.fromRGB(176, 36, 48), metal = Color3.fromRGB(140, 120, 110) }),
	B({ id = "bd_shadow", layers = "흑단 7겹 + 카본", name = "BACKDOOR 그림자 7겹", tier = 5, price = 33333, speed = 6, spin = 5, control = 4, carbon = true, grip = "anatomic", logo = "SHADOW",
		wood = Color3.fromRGB(36, 30, 34), ply = Color3.fromRGB(120, 60, 160), tape = Color3.fromRGB(20, 18, 22), handle = Color3.fromRGB(20, 18, 22), accent = Color3.fromRGB(150, 80, 200), metal = Color3.fromRGB(150, 120, 180), glow = Color3.fromRGB(130, 60, 200) }),
	B({ id = "bd_master", layers = "??? (아무도 모른다)", name = "BACKDOOR 마스터키 (비밀)", tier = 6, price = 199999, speed = 9, spin = 8, control = 7, carbon = true, logo = "MASTER KEY",
		wood = Color3.fromRGB(30, 24, 26), ply = Color3.fromRGB(176, 36, 48), tape = Color3.fromRGB(176, 36, 48), handle = Color3.fromRGB(14, 12, 14), accent = Color3.fromRGB(255, 200, 120), metal = Color3.fromRGB(220, 180, 120), glow = Color3.fromRGB(220, 40, 50) }),
}
Config.Rackets = Config.Blades -- 예전 이름

-- 러버 종류. own = 내가 거는 회전 배율 · keep = 들어온 회전을 그대로 두는 몫 (방향이 바뀌니 윗회전이 아랫회전으로)
--   read = 상대 회전에 덜 휘둘림 · serve = 서브 회전 보탬 · sparkle = 반짝이 (전설 이상)
Config.RubberKinds = {
	inverted = { name = "평면", desc = "고르게 빠르고 회전도 잘 걸린다" },
	tacky = { name = "점착", desc = "끈적해서 회전이 아주 세다" },
	short = { name = "숏핌플", desc = "돌기가 짧다. 빠르고 납작하게, 상대 회전에 덜 휘둘린다" },
	long = { name = "롱핌플", desc = "돌기가 길다. 상대 회전을 거꾸로 돌려보낸다 (윗회전 → 아랫회전)" },
	anti = { name = "안티", desc = "미끄러워서 회전이 거의 안 걸리고, 상대 회전도 죽인다. 느리다" },
	sand = { name = "사포", desc = "옛날 러버. 까끌까끌, 회전도 빠르기도 약하다" },
}
Config.Rubbers = {
	-- 하급
	{ id = "cheap", name = "문방구 고무", tier = 1, kind = "inverted", price = 20, speed = -1, spin = -1, control = 0, gloss = 0, logo = "RUBBER" },
	{ id = "sand", name = "사포 러버", tier = 1, kind = "sand", price = 50, speed = -2, spin = -2, control = 3, own = 0.5, logo = "SAND" },
	-- 보통
	{ id = "flat", name = "기본 평면", tier = 2, kind = "inverted", price = 0, speed = 0, spin = 1, control = 2, gloss = 0.03, logo = "BASIC" },
	{ id = "anti", name = "안티 러버", tier = 2, kind = "anti", price = 600, speed = -3, spin = 0, control = 3, own = 0.2, read = 0.3, gloss = 0, logo = "ANTI" },
	-- 고급
	{ id = "tension", name = "텐션 평면", tier = 3, kind = "inverted", price = 900, speed = 3, spin = 2, control = 0, gloss = 0.05, logo = "TENSION" },
	{ id = "tacky", name = "점착 러버", tier = 3, kind = "tacky", price = 900, speed = -1, spin = 4, control = 1, serve = 0.12, gloss = 0.2, logo = "STICKY" },
	{ id = "short", name = "숏핌플", tier = 3, kind = "short", price = 700, speed = 3, spin = 0, control = 1, own = 0.6, read = 0.1, gloss = 0.02, logo = "SHORT P" },
	{ id = "long", name = "롱핌플", tier = 3, kind = "long", price = 1200, speed = -2, spin = 0, control = 0, own = 0.25, keep = 0.75, read = 0.2, gloss = 0.02, logo = "LONG P" },
	-- 희귀
	{ id = "hitension", name = "하이텐션 평면", tier = 4, kind = "inverted", price = 5000, speed = 4, spin = 3, control = 1, gloss = 0.08, logo = "HYPER-T" },
	{ id = "tackypro", name = "강점착 프로", tier = 4, kind = "tacky", price = 5000, speed = 1, spin = 6, control = 1, serve = 0.2, gloss = 0.26, logo = "STICKY PRO" },
	{ id = "shortpro", name = "숏핌플 프로", tier = 4, kind = "short", price = 4500, speed = 5, spin = 1, control = 2, own = 0.7, read = 0.15, gloss = 0.03, logo = "SHORT PRO" },
	-- 전설
	{ id = "storm", name = "하이텐션 투어", tier = 5, kind = "inverted", price = 30000, speed = 7, spin = 5, control = 2, gloss = 0.1, logo = "TOUR-H", sparkle = Color3.fromRGB(255, 230, 90) },
	{ id = "frost", name = "점착 투어", tier = 5, kind = "tacky", price = 30000, speed = 3, spin = 8, control = 2, serve = 0.3, gloss = 0.3, logo = "TOUR-S", sparkle = Color3.fromRGB(150, 220, 255) },
	{ id = "phantom", name = "롱핌플 OX 투어", tier = 5, kind = "long", price = 25000, speed = 0, spin = 0, control = 3, own = 0.3, keep = 0.95, read = 0.3, gloss = 0.03, logo = "LONG OX", sparkle = Color3.fromRGB(190, 140, 255) },
	-- 신화
	{ id = "divine", name = "마스터 투어", tier = 6, kind = "inverted", price = 200000, speed = 8, spin = 9, control = 5, serve = 0.3, gloss = 0.15, logo = "MASTER", sparkle = Color3.fromRGB(255, 220, 120) },
	-- ── 0.21 추가: 브랜드마다 라인업 (DONGNE · PING PRO · SURGE · MOCHI · GLITCH) ──
	{ id = "dn_red", name = "DONGNE 시장 고무", tier = 1, kind = "inverted", price = 40, speed = 0, spin = -1, control = 1, gloss = 0, logo = "MARKET" },
	{ id = "pp_soft", name = "PING PRO 소프트", tier = 2, kind = "inverted", price = 500, speed = 1, spin = 1, control = 3, gloss = 0.03, logo = "SOFT" },
	{ id = "pp_control", name = "PING PRO 컨트롤", tier = 3, kind = "inverted", price = 1500, speed = 1, spin = 3, control = 4, gloss = 0.04, logo = "CONTROL" },
	{ id = "pp_tour", name = "PING PRO 투어", tier = 4, kind = "inverted", price = 7000, speed = 4, spin = 4, control = 2, gloss = 0.07, logo = "PP TOUR" },
	{ id = "sg_spark", name = "SURGE 스파크", tier = 3, kind = "inverted", price = 1800, speed = 4, spin = 1, control = 0, gloss = 0.06, logo = "SPARK" },
	{ id = "sg_volt", name = "SURGE 볼트", tier = 4, kind = "inverted", price = 6500, speed = 5, spin = 3, control = 0, gloss = 0.08, logo = "VOLT" },
	{ id = "sg_thunder", name = "SURGE 썬더 투어", tier = 5, kind = "inverted", price = 38000, speed = 8, spin = 4, control = 1, gloss = 0.1, logo = "THUNDER", sparkle = Color3.fromRGB(90, 180, 255) },
	{ id = "sg_plasma", name = "SURGE 플라즈마 (한정판)", tier = 6, kind = "inverted", price = 150000, speed = 9, spin = 6, control = 3, gloss = 0.12, logo = "PLASMA", sparkle = Color3.fromRGB(120, 220, 255) },
	{ id = "mc_dango", name = "MOCHI 당고", tier = 2, kind = "tacky", price = 700, speed = -2, spin = 3, control = 2, serve = 0.08, gloss = 0.15, logo = "DANGO" },
	{ id = "mc_yuzu", name = "MOCHI 유자", tier = 3, kind = "tacky", price = 2200, speed = 0, spin = 4, control = 2, serve = 0.12, gloss = 0.2, logo = "YUZU" },
	{ id = "mc_kinako", name = "MOCHI 콩가루 하드", tier = 4, kind = "tacky", price = 8000, speed = 2, spin = 6, control = 0, serve = 0.18, gloss = 0.24, logo = "KINAKO" },
	{ id = "mc_sakura", name = "MOCHI 벚꽃 투어", tier = 5, kind = "tacky", price = 42000, speed = 4, spin = 8, control = 3, serve = 0.3, gloss = 0.28, logo = "SAKURA", sparkle = Color3.fromRGB(255, 150, 200) },
	{ id = "mc_moon", name = "MOCHI 달떡 (한정판)", tier = 6, kind = "tacky", price = 180000, speed = 6, spin = 10, control = 4, serve = 0.35, gloss = 0.32, logo = "MOON", sparkle = Color3.fromRGB(255, 240, 200) },
	{ id = "gl_static", name = "GLITCH 스태틱", tier = 2, kind = "short", price = 800, speed = 2, spin = 0, control = 1, own = 0.55, read = 0.08, gloss = 0.02, logo = "STATIC" },
	{ id = "gl_null", name = "GLITCH 널", tier = 3, kind = "anti", price = 2000, speed = -2, spin = 0, control = 4, own = 0.15, read = 0.35, gloss = 0, logo = "NULL" },
	{ id = "gl_lag", name = "GLITCH 렉", tier = 3, kind = "long", price = 2500, speed = -2, spin = 0, control = 1, own = 0.25, keep = 0.8, read = 0.2, gloss = 0.02, logo = "LAG" },
	{ id = "gl_bug", name = "GLITCH 버그", tier = 4, kind = "short", price = 7000, speed = 4, spin = 2, control = 1, own = 0.65, read = 0.2, gloss = 0.03, logo = "BUG" },
	{ id = "gl_crash", name = "GLITCH 크래시 투어", tier = 5, kind = "long", price = 36000, speed = 1, spin = 0, control = 3, own = 0.3, keep = 1.0, read = 0.35, gloss = 0.03, logo = "CRASH", sparkle = Color3.fromRGB(212, 255, 64) },
	-- ── 0.25 추가: 매장마다 라켓 · 러버 둘 다 (MOKU · KAIRO · BACKCOURT · HOPSTEP 러버) ──
	{ id = "mkr_pine", name = "MOKU 송진 소프트", tier = 2, kind = "inverted", price = 550, speed = 0, spin = 2, control = 3, gloss = 0.02, logo = "PINE" },
	{ id = "mkr_grain", name = "MOKU 나뭇결 컨트롤", tier = 3, kind = "inverted", price = 1600, speed = 1, spin = 3, control = 3, gloss = 0.04, logo = "GRAIN" },
	{ id = "mkr_sap", name = "MOKU 수액 점착", tier = 4, kind = "tacky", price = 7500, speed = 1, spin = 6, control = 2, serve = 0.15, gloss = 0.22, logo = "SAP" },
	{ id = "mkr_natural", name = "MOKU 천연 고무 투어", tier = 5, kind = "inverted", price = 34000, speed = 5, spin = 6, control = 4, gloss = 0.08, logo = "NATURAL", sparkle = Color3.fromRGB(255, 210, 140) },
	{ id = "krr_laser", name = "KAIRO 레이저", tier = 3, kind = "inverted", price = 2000, speed = 4, spin = 1, control = 0, gloss = 0.06, logo = "LASER" },
	{ id = "krr_blaze", name = "KAIRO 블레이즈", tier = 4, kind = "inverted", price = 7800, speed = 5, spin = 3, control = 0, gloss = 0.08, logo = "BLAZE" },
	{ id = "krr_redline", name = "KAIRO 레드라인 투어", tier = 5, kind = "inverted", price = 40000, speed = 8, spin = 4, control = 1, gloss = 0.1, logo = "REDLINE", sparkle = Color3.fromRGB(255, 70, 60) },
	{ id = "krr_zero", name = "KAIRO 제로 러버 (한정판)", tier = 6, kind = "inverted", price = 170000, speed = 9, spin = 6, control = 2, gloss = 0.12, logo = "ZERO-R", sparkle = Color3.fromRGB(255, 40, 60) },
	{ id = "bcr_grip", name = "BACKCOURT 그립", tier = 2, kind = "inverted", price = 600, speed = 0, spin = 2, control = 3, gloss = 0.02, logo = "GRIP" },
	{ id = "bcr_rally", name = "BACKCOURT 롱 랠리", tier = 3, kind = "inverted", price = 1700, speed = 1, spin = 2, control = 4, gloss = 0.03, logo = "LONG RALLY" },
	{ id = "bcr_marathon", name = "BACKCOURT 마라톤 투어", tier = 5, kind = "inverted", price = 30000, speed = 4, spin = 5, control = 6, gloss = 0.06, logo = "MARATHON", sparkle = Color3.fromRGB(255, 160, 70) },
	{ id = "hsr_bounce", name = "HOPSTEP 통통", tier = 2, kind = "inverted", price = 650, speed = 2, spin = 0, control = 1, gloss = 0.04, logo = "BOUNCE" },
	{ id = "hsr_spring", name = "HOPSTEP 스프링", tier = 3, kind = "inverted", price = 1900, speed = 3, spin = 2, control = 1, gloss = 0.05, logo = "SPRING" },
	{ id = "hsr_rocket", name = "HOPSTEP 로켓 투어", tier = 5, kind = "inverted", price = 36000, speed = 8, spin = 3, control = 1, gloss = 0.09, logo = "ROCKET", sparkle = Color3.fromRGB(100, 240, 255) },
	-- ── 0.26 추가: 브랜드마다 러버 6개 이상 ──
	{ id = "dn_eraser", name = "DONGNE 지우개 고무", tier = 1, kind = "inverted", price = 30, speed = -2, spin = 0, control = 2, gloss = 0, logo = "ERASER" },
	{ id = "dn_pips", name = "DONGNE 문방구 돌기", tier = 2, kind = "long", price = 400, speed = -2, spin = 0, control = 0, own = 0.2, keep = 0.65, read = 0.15, gloss = 0.01, logo = "PIPS" },
	{ id = "dn_yeot", name = "DONGNE 엿 점착", tier = 2, kind = "tacky", price = 450, speed = -2, spin = 2, control = 1, serve = 0.05, gloss = 0.14, logo = "YEOT" },
	{ id = "pp_eliteh", name = "PING PRO 엘리트 하이텐션", tier = 5, kind = "inverted", price = 32000, speed = 6, spin = 5, control = 3, gloss = 0.09, logo = "PP ELITE", sparkle = Color3.fromRGB(240, 240, 236) },
	{ id = "mkr_bark", name = "MOKU 나무껍질 숏핌플", tier = 3, kind = "short", price = 1800, speed = 3, spin = 1, control = 2, own = 0.6, read = 0.1, gloss = 0.02, logo = "BARK" },
	{ id = "mkr_root", name = "MOKU 뿌리 (한정판)", tier = 6, kind = "tacky", price = 160000, speed = 6, spin = 9, control = 5, serve = 0.32, gloss = 0.28, logo = "ROOT", sparkle = Color3.fromRGB(255, 200, 120) },
	{ id = "krr_spark", name = "KAIRO 스파크 루키", tier = 2, kind = "inverted", price = 700, speed = 3, spin = 0, control = 0, gloss = 0.04, logo = "SPARK-R" },
	{ id = "krr_turbo", name = "KAIRO 터보 하이텐션", tier = 4, kind = "inverted", price = 6800, speed = 6, spin = 2, control = 0, gloss = 0.08, logo = "TURBO" },
	{ id = "bcr_chop", name = "BACKCOURT 촙 롱핌플", tier = 3, kind = "long", price = 2000, speed = -2, spin = 0, control = 2, own = 0.25, keep = 0.8, read = 0.2, gloss = 0.02, logo = "CHOP" },
	{ id = "bcr_wall", name = "BACKCOURT 벽 안티", tier = 4, kind = "anti", price = 5500, speed = -2, spin = 0, control = 5, own = 0.15, read = 0.4, gloss = 0, logo = "WALL" },
	{ id = "bcr_final", name = "BACKCOURT 파이널 투어 (한정판)", tier = 6, kind = "inverted", price = 150000, speed = 6, spin = 7, control = 8, gloss = 0.1, logo = "FINAL-R", sparkle = Color3.fromRGB(255, 150, 60) },
	{ id = "hsr_pop", name = "HOPSTEP 팝", tier = 1, kind = "inverted", price = 60, speed = 1, spin = -1, control = 0, gloss = 0.03, logo = "POP" },
	{ id = "hsr_jet", name = "HOPSTEP 제트", tier = 4, kind = "inverted", price = 7200, speed = 5, spin = 2, control = 1, gloss = 0.07, logo = "JET" },
	{ id = "hsr_orbit", name = "HOPSTEP 오빗 러버 (한정판)", tier = 6, kind = "inverted", price = 160000, speed = 9, spin = 5, control = 3, gloss = 0.11, logo = "ORBIT-R", sparkle = Color3.fromRGB(80, 240, 230) },
	-- ── BACKDOOR (뒷골목 비밀 상점) 전용 ──
	{ id = "bd_gum", name = "BACKDOOR 검은 껌", tier = 4, kind = "tacky", price = 6666, speed = 0, spin = 7, control = 1, serve = 0.25, gloss = 0.3, logo = "BLACK GUM" },
	{ id = "bd_ghost", name = "BACKDOOR 유령 핌플", tier = 5, kind = "long", price = 33333, speed = 0, spin = 0, control = 4, own = 0.3, keep = 1.0, read = 0.45, gloss = 0.02, logo = "GHOST", sparkle = Color3.fromRGB(180, 160, 220) },
	{ id = "bd_masterr", name = "BACKDOOR 마스터키 러버 (비밀)", tier = 6, kind = "inverted", price = 199999, speed = 9, spin = 9, control = 6, serve = 0.3, gloss = 0.14, logo = "MASTER-R", sparkle = Color3.fromRGB(220, 40, 50) },
}
-- 러버 색 (양면 색은 달라야 한다)
Config.RubberColors = {
	{ id = "red", name = "빨강", c = Color3.fromRGB(204, 30, 40) },
	{ id = "black", name = "검정", c = Color3.fromRGB(24, 24, 26) },
	{ id = "blue", name = "파랑", c = Color3.fromRGB(30, 84, 200) },
	{ id = "green", name = "초록", c = Color3.fromRGB(30, 150, 80) },
	{ id = "pink", name = "분홍", c = Color3.fromRGB(236, 84, 164) },
	{ id = "purple", name = "보라", c = Color3.fromRGB(128, 60, 200) },
}

local function find(list: { any }, id: string?, default: string): any
	local fallback = list[1]
	for _, r in ipairs(list) do
		if r.id == id then
			return r
		end
		if r.id == default then
			fallback = r
		end
	end
	return fallback
end
function Config.blade(id: string?): any
	return find(Config.Blades, id, "basic")
end
Config.racket = Config.blade
function Config.rubber(id: string?): any
	return find(Config.Rubbers, id, "flat")
end
function Config.rubberColor(id: string?): any
	return find(Config.RubberColors, id, "red")
end

-- 라켓 한 벌 (날 · 앞 · 뒤 · 색). lo 는 기록 (racket · front · back · fc · bc) 그대로
function Config.loadout(lo: any?): any
	lo = lo or {}
	return {
		blade = Config.blade(lo.racket), front = Config.rubber(lo.front), back = Config.rubber(lo.back),
		fc = Config.rubberColor(lo.fc or "red").c, bc = Config.rubberColor(lo.bc or "black").c,
	}
end

-- 능력 + 라켓 → 실제 수치 (앞뒤 러버 평균. 칠 때는 Config.face 로 그 면 러버만)
------------------------------------------------------------------------
-- 탁구화: 걷기 빠르기 · 대시 도약 거리 · 대시 다시 쓰기까지 시간
--   walk = 걷기 더하기 (탁구대 칸/초) · dash = 도약 거리 더하기 (×3 스터드) · cd = 대시 대기 (초) 더하기
--   style: slipper 슬리퍼 · low 낮은 운동화 · high 발목 높은 운동화
------------------------------------------------------------------------
Config.Shoes = {
	{ id = "slipper", name = "고무 슬리퍼", tier = 1, price = 30, walk = -1, dash = -0.4, cd = 0.3, style = "slipper",
		upper = Color3.fromRGB(40, 90, 200), sole = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(240, 240, 240), desc = "미끄러워요. 대시가 약하다" },
	{ id = "sneaker", name = "기본 운동화", tier = 2, price = 0, walk = 0, dash = 0, cd = 0, style = "low",
		upper = Color3.fromRGB(235, 235, 240), sole = Color3.fromRGB(70, 70, 76), accent = Color3.fromRGB(60, 120, 220), desc = "처음 신는 운동화" },
	{ id = "canvas", name = "캔버스화", tier = 2, price = 300, walk = 0.5, dash = 0, cd = -0.05, style = "high",
		upper = Color3.fromRGB(200, 40, 50), sole = Color3.fromRGB(245, 240, 225), accent = Color3.fromRGB(245, 240, 225), desc = "가볍고 발목을 잡아 준다" },
	{ id = "court", name = "실내 코트화", tier = 3, price = 1500, walk = 1, dash = 0.2, cd = -0.1, style = "low",
		upper = Color3.fromRGB(245, 245, 250), sole = Color3.fromRGB(180, 120, 60), accent = Color3.fromRGB(220, 50, 60), desc = "생고무 바닥. 잘 안 미끄러진다" },
	{ id = "grip", name = "문어발 그립화", tier = 3, price = 2000, walk = 0.5, dash = 0.1, cd = -0.25, style = "low",
		upper = Color3.fromRGB(40, 44, 54), sole = Color3.fromRGB(230, 120, 40), accent = Color3.fromRGB(230, 120, 40), desc = "착 붙는다. 대시를 자주 쓸 수 있다" },
	{ id = "pro", name = "프로 탁구화", tier = 4, price = 6000, walk = 1.5, dash = 0.3, cd = -0.2, style = "low",
		upper = Color3.fromRGB(20, 40, 110), sole = Color3.fromRGB(245, 245, 245), accent = Color3.fromRGB(255, 200, 40), desc = "선수들이 신는 가벼운 코트화" },
	{ id = "feather", name = "깃털 경량화", tier = 4, price = 9000, walk = 2, dash = 0.2, cd = -0.15, style = "low",
		upper = Color3.fromRGB(250, 250, 255), sole = Color3.fromRGB(200, 230, 255), accent = Color3.fromRGB(120, 200, 255), desc = "신은 줄도 모를 만큼 가볍다" },
	{ id = "lightning", name = "번개 운동화", tier = 5, price = 25000, walk = 2.5, dash = 0.5, cd = -0.3, style = "high",
		upper = Color3.fromRGB(30, 30, 40), sole = Color3.fromRGB(255, 220, 40), accent = Color3.fromRGB(255, 230, 60), glow = Color3.fromRGB(255, 230, 60), desc = "번쩍! 대시가 번개처럼" },
	{ id = "cloud", name = "구름 운동화", tier = 5, price = 30000, walk = 2, dash = 0.7, cd = -0.35, style = "low",
		upper = Color3.fromRGB(240, 245, 255), sole = Color3.fromRGB(255, 255, 255), accent = Color3.fromRGB(150, 200, 255), glow = Color3.fromRGB(180, 220, 255), desc = "폭신한 구름 바닥. 멀리 튄다" },
	{ id = "rocket", name = "로켓 부스터", tier = 6, price = 100000, walk = 3, dash = 0.9, cd = -0.4, style = "high", flame = true,
		upper = Color3.fromRGB(200, 40, 40), sole = Color3.fromRGB(60, 60, 66), accent = Color3.fromRGB(255, 150, 40), glow = Color3.fromRGB(255, 120, 30), desc = "뒤꿈치에 로켓. 대시하면 불꽃" },
	{ id = "wings", name = "천사의 날개", tier = 6, price = 180000, walk = 3.5, dash = 1.0, cd = -0.5, style = "low", wings = true,
		upper = Color3.fromRGB(255, 250, 235), sole = Color3.fromRGB(255, 215, 90), accent = Color3.fromRGB(255, 215, 90), glow = Color3.fromRGB(255, 235, 150), desc = "발목에 작은 날개. 거의 날아다닌다" },
	-- 0.26 추가: DONGNE · PING PRO · BACKCOURT · HOPSTEP 신발 더
	{ id = "dn_gomu", name = "DONGNE 고무신", tier = 1, price = 50, walk = -0.5, dash = -0.2, cd = 0.2, style = "slipper",
		upper = Color3.fromRGB(240, 240, 236), sole = Color3.fromRGB(226, 226, 222), accent = Color3.fromRGB(60, 60, 64), desc = "할머니 고무신. 의외로 바닥에 잘 붙는다" },
	{ id = "pp_trainer", name = "PING PRO 트레이너", tier = 3, price = 1800, walk = 1, dash = 0.15, cd = -0.15, style = "low",
		upper = Color3.fromRGB(24, 24, 26), sole = Color3.fromRGB(240, 240, 236), accent = Color3.fromRGB(212, 255, 64), desc = "연습용 코트화. 무난하게 다 잘한다" },
	{ id = "pp_elite", name = "PING PRO 엘리트 코트", tier = 4, price = 7000, walk = 1.8, dash = 0.35, cd = -0.2, style = "low",
		upper = Color3.fromRGB(240, 240, 236), sole = Color3.fromRGB(24, 24, 26), accent = Color3.fromRGB(212, 255, 64), desc = "가볍고 단단한 경기용 코트화" },
	{ id = "bc_spider", name = "BACKCOURT 거미발", tier = 2, price = 500, walk = 0.3, dash = 0, cd = -0.15, style = "low",
		upper = Color3.fromRGB(60, 50, 44), sole = Color3.fromRGB(255, 140, 50), accent = Color3.fromRGB(255, 140, 50), desc = "바닥을 쫙 잡는다. 대시를 자주 쓸 수 있다" },
	{ id = "bc_anchor", name = "BACKCOURT 앵커", tier = 5, price = 26000, walk = 1.5, dash = 0.6, cd = -0.45, style = "high",
		upper = Color3.fromRGB(30, 26, 24), sole = Color3.fromRGB(255, 140, 50), accent = Color3.fromRGB(255, 190, 120), glow = Color3.fromRGB(255, 140, 50), desc = "닻처럼 버틴다. 대시 대기가 아주 짧다" },
	{ id = "bc_final", name = "BACKCOURT 파이널 코트 (한정판)", tier = 6, price = 120000, walk = 3, dash = 0.8, cd = -0.55, style = "high",
		upper = Color3.fromRGB(250, 250, 246), sole = Color3.fromRGB(255, 120, 30), accent = Color3.fromRGB(255, 120, 30), glow = Color3.fromRGB(255, 150, 60), desc = "결승전용. 어디든 버티고 어디든 닿는다" },
	{ id = "hs_bunny", name = "HOPSTEP 토끼 슬립온", tier = 2, price = 400, walk = 1, dash = 0.1, cd = 0, style = "low",
		upper = Color3.fromRGB(255, 200, 220), sole = Color3.fromRGB(250, 250, 250), accent = Color3.fromRGB(80, 230, 220), desc = "가볍게 톡톡. 걷기가 빨라진다" },
	{ id = "hs_pogo", name = "HOPSTEP 포고", tier = 3, price = 2200, walk = 1.2, dash = 0.45, cd = -0.1, style = "high",
		upper = Color3.fromRGB(20, 60, 70), sole = Color3.fromRGB(80, 230, 220), accent = Color3.fromRGB(80, 230, 220), desc = "스프링 바닥. 대시가 멀리 튄다" },
	{ id = "bd_cat", name = "BACKDOOR 고양이 발 (비밀)", tier = 5, price = 44444, walk = 3, dash = 0.6, cd = -0.5, style = "low",
		upper = Color3.fromRGB(22, 20, 24), sole = Color3.fromRGB(40, 36, 40), accent = Color3.fromRGB(176, 36, 48), glow = Color3.fromRGB(120, 255, 120), desc = "발소리가 안 난다. 고양이처럼 빠르고 조용하게" },
}
function Config.shoe(id: string?): any
	for _, x in ipairs(Config.Shoes) do
		if x.id == id then
			return x
		end
	end
	return Config.Shoes[2]
end
-- 대시 = 순간 도약: DASH_TIME 초 동안 DASH_DIST 스터드를 튀어 나가며 살짝 뜬다 (DASH_HOP = 위로 튀는 속도)
Config.DASH_TIME, Config.DASH_DIST, Config.DASH_HOP, Config.DASH_CD = 0.14, 7, 15, 1.1
-- 걷기 빠르기 전체 배율 (너무 빠르다는 의견으로 0.72)
Config.WALK_SCALE = 0.72
-- 신발 포함 대시 (도약 거리 스터드, 대기 초)
function Config.dash(shoeId: string?): (number, number)
	local sh = Config.shoe(shoeId)
	return Config.DASH_DIST + sh.dash * 3, math.max(0.45, Config.DASH_CD + sh.cd)
end

function Config.player(stats: { [string]: number }, lo: any?): { [string]: number }
	local L = Config.loadout(lo)
	local b, f, k = L.blade, L.front, L.back
	local s = function(key: string): number
		return math.clamp(stats[key] or 0, 0, Config.STAT_MAX)
	end
	local rs, rsp, rc, rr = (f.speed + k.speed) / 2, (f.spin + k.spin) / 2, (f.control + k.control) / 2, ((f.read or 0) + (k.read or 0)) / 2
	return {
		speedMul = 1 + 0.018 * s("power") + 0.02 * (b.speed + rs),
		spinMul = math.max(0.5, 1 + 0.025 * s("spin") + 0.03 * rsp),
		err = math.max(0.15, 1.0 - 0.03 * s("acc") - 0.035 * (b.control + rc)), -- 빗나가는 반지름 (칸)
		read = math.min(0.95, 0.02 * s("spin") + 0.02 * (b.control + rc) + rr), -- 회전 읽기 보탬
		walk = (10 + 0.3 * s("foot") + Config.shoe(lo and lo.shoe).walk) * Config.WALK_SCALE,
		reach = 2.6 + 0.06 * s("foot"),
		serveSpin = 1 + 0.035 * s("serve") + 0.025 * f.spin + (f.serve or 0),
		serveErr = math.max(0.1, 0.6 - 0.022 * s("serve") - 0.025 * (b.control + f.control)),
	}
end

-- 한쪽 면으로 칠 때: 평균 대신 그 면 러버 값으로 고친 수치 + own · keep
function Config.face(st: { [string]: number }, lo: any?, face: string): { [string]: number }
	local L = Config.loadout(lo)
	local f, k = L.front, L.back
	local r = face == "back" and k or f
	local rs, rsp, rc, rr = (f.speed + k.speed) / 2, (f.spin + k.spin) / 2, (f.control + k.control) / 2, ((f.read or 0) + (k.read or 0)) / 2
	local c = table.clone(st)
	c.speedMul = st.speedMul + 0.02 * (r.speed - rs)
	c.spinMul = math.max(0.5, st.spinMul + 0.03 * (r.spin - rsp))
	c.err = math.max(0.15, st.err - 0.035 * (r.control - rc))
	c.read = math.clamp(st.read + 0.02 * (r.control - rc) + (r.read or 0) - rr, 0, 0.95)
	c.own = r.own or 1
	c.keep = r.keep or 0
	return c
end

------------------------------------------------------------------------
-- 경기
------------------------------------------------------------------------
Config.LOBBY_WALK = 24 -- 경기 밖 (동네 · 탁구장 안) 걷기. 경기 중은 능력 · 신발로 정해진다
Config.LOBBY_JUMP = 3.5 -- 원래 7.2
Config.POINTS_TO_WIN = 11
-- 치기 판정 (사람 · 컴퓨터 똑같이). p, v = 공 (탁구대 기준), dn = 공까지 거리 / 팔 닿는 거리
--   꼭대기 근처 (또는 끝 뒤에서 허리~가슴 높이) + 몸 가까이 = PERFECT, 팔 끝 = GOOD, 아슬아슬 = OK
function Config.hitQuality(p: Vector3, v: Vector3, dn: number): string
	local PH = Config.Phys
	local h, vy = p.Y, v.Y
	local deep = math.abs(p.Z) > PH.L / 2 + 0.6
	local comfy = h >= PH.TOP - 1 and h <= PH.TOP + 3.2
	local apex = vy > -3.2 and vy < 2.6
	if dn <= 0.78 and (apex or (deep and comfy and vy > -9)) then
		return "perfect"
	elseif dn <= 1 and h >= PH.TOP - 1.6 then
		return "good"
	end
	return "ok"
end
-- 닿나: 공 (p) 과 선수 발 (me, 탁구대 기준). 탁구대 위 앞쪽 공은 숙여서 1칸 더
function Config.canHit(p: Vector3, me: Vector3, reach: number, slack: number): (boolean, number)
	local PH = Config.Phys
	local d = Vector3.new(p.X - me.X, 0, p.Z - me.Z).Magnitude
	local lean = (math.abs(p.Z) < PH.L / 2 and math.abs(p.Z) < math.abs(me.Z)) and 1 or 0
	local ok = d <= reach + lean + slack and p.Y <= PH.TOP + 7 and p.Y >= PH.R + 0.12
	return ok, d / reach
end
-- 보상 배율: 장비 값에 비해 판당 코인이 너무 적었다
Config.COIN_MUL = 4
Config.XP_MUL = 1.5
-- 오늘의 미션 (매일 UTC 0시에 새로). 코인은 배율 없이 그대로
Config.Missions = {
	{ id = "win", name = "경기 한 판 이기기", need = 1, coins = 300 },
	{ id = "rally", name = "랠리 12번 이어 가기", need = 12, coins = 200 },
	{ id = "perfect", name = "PERFECT 15번", need = 15, coins = 250 },
}
-- 랠리 보너스: 한 점 안에서 공을 이만큼 주고받으면 (양쪽 합) 코인
Config.RALLY_BONUS = { [10] = 10, [20] = 25, [30] = 50, [50] = 100 }
Config.SERVES_EACH = 2
-- ── 가상 브랜드 (전부 이 게임에서 만든 것. 실제 회사 · 상표와 관계없음) ──
--   name = 장비에 찍히는 이름 · tag = 한 줄 소개 · c = 상표 색 · font = 간판 글꼴 (Enum.Font 이름) · hi = 매장에 들어가면 점원 한마디
--   PING PRO 는 탁구장 공식 상점 (메뉴의 상점) 에서, 나머지는 바깥 동네 자기 매장에서만 판다 (server/World.lua 가 매장을 세운다)
Config.Brands = {
	pingpro = { name = "PING PRO", tag = "동네 탁구장 기본 장비. 무난하고 튼튼하다", c = Color3.fromRGB(238, 234, 222), font = "Oswald", hi = "PING PRO 공식 상점. 산 장비는 여기서 언제든 바꿔 낄 수 있어요", lines = { "기본이 제일 오래가요", "산 장비는 메뉴 상점에서 바꿔 낄 수 있어요", "엘리트 ALC, 요즘 제일 잘 나가요" } },
	dongne = { name = "DONGNE", tag = "문방구, 시장표. 싸고 그만큼 대충이다", c = Color3.fromRGB(240, 200, 60), font = "PatrickHand", hi = "어서 와~ 싸게 줄게. 대신 환불은 없어", lines = { "그거 우리 할머니 때부터 팔던 거야", "깎아 달라고? …음, 안 돼", "어린이 라켓도 있어. 작아서 귀여워" } },
	moku = { name = "MOKU WORKS", tag = "나무 깎는 장인 공방. 천연 러버까지, 손맛, 회전 위주", c = Color3.fromRGB(196, 150, 96), font = "Garamond", hi = "나무는 거짓말을 안 하지. 천천히 골라 봐", lines = { "이 나무는 3년을 말렸어", "손잡이를 쥐어 봐. 다르지?", "천년 고목은… 아무한테나 안 팔아" } },
	kairo = { name = "KAIRO", tag = "카본 라켓, 고속 러버. 빠르고 거칠다", c = Color3.fromRGB(230, 50, 50), font = "Michroma", hi = "느린 탁구는 안 팔아. 세게 칠 준비 됐어?", lines = { "느리면 지는 거야", "인페르노 한번 쳐 봐. 손이 뜨거워져", "제로? 한정판이야. 서둘러" } },
	surge = { name = "SURGE", tag = "고탄성 러버, 튀는 라켓. 맞으면 튀어 나간다", c = Color3.fromRGB(70, 160, 255), font = "Sarpanch", hi = "SURGE 붙이면 공이 알아서 날아가요. 진짜로", lines = { "공이 튀어 나가요. 조심!", "볼트 붙이면 드라이브가 쭉 뻗어요", "플라즈마는 만지면 찌릿해요. 농담이에요" } },
	mochi = { name = "MOCHI", tag = "끈적한 점착 러버, 쫀득한 라켓. 공이 붙었다 떨어진다", c = Color3.fromRGB(255, 120, 180), font = "FredokaOne", hi = "쫀득쫀득~ 손으로 만져 봐도 돼요. 붙어요", lines = { "당고는 처음 쓰는 사람용이에요", "끈적함이 곧 회전이에요~", "달떡 붙이면 서브가 안 돌아와요" } },
	glitch = { name = "GLITCH", tag = "핌플, 안티. 상대 회전을 엉망으로 만든다", c = Color3.fromRGB(212, 255, 64), font = "Arcade", hi = "상대가 화나는 러버만 있어요. 환영합니다", lines = { "상대가 짜증 내면 성공이야", "렉 러버, 진짜 렉 걸린 것처럼 보여", "더 월 들면 다 받아 낸다" } },
	backcourt = { name = "BACKCOURT", tag = "실내 코트화, 버티는 수비 장비. 미끄러지지 않고 오래 친다", c = Color3.fromRGB(255, 140, 50), font = "Oswald", hi = "발이 버텨야 공이 산다. 신어 보고 골라", lines = { "미끄러지면 끝이야", "생고무 밑창, 꽉 잡아 줘", "발이 버텨야 공이 산다" } },
	hopstep = { name = "HOPSTEP", tag = "가볍게 통통. 빠른 발, 가벼운 라켓 전문", c = Color3.fromRGB(80, 230, 220), font = "LuckiestGuy", hi = "통통! 신으면 몸이 가벼워져요", lines = { "통통! 가볍죠?", "로켓 신으면 날아가요. 비유 아니고", "날개는 진짜 비싸요. 진짜로" } },
	-- 비밀 상점: 뒷골목 끝, 길에서는 안 보이는 문. 메뉴 상점에는 안 나온다 (산 뒤에만 보인다)
	backdoor = { name = "BACKDOOR", secret = true, tag = "뒷골목 비밀 상점. 어디서도 안 파는 물건", c = Color3.fromRGB(176, 36, 48), font = "SpecialElite",
		hi = "…누가 알려 줬어? 아무한테도 말하지 마", lines = { "여기 있는 건 다른 데선 못 구해", "고양이가 길을 알려 줬구나", "값은 안 깎아. 대신 비밀은 지켜 줄게", "마스터키? 그건… 진짜 실력자만" } },
}
-- 장비 → 브랜드
local BRAND_OF = {
	blade = {
		toy = "dongne", plywood = "dongne", basic = "pingpro", allround = "pingpro",
		spinner = "moku", defender = "moku", balsa = "moku", koto = "moku", ebony = "moku", sunking = "moku",
		carbon = "kairo", titanium = "kairo", thunder = "kairo", phoenix = "kairo", galaxy = "kairo",
		dn_kids = "dongne", dn_market = "dongne", pp_club = "pingpro", pp_tour = "pingpro", pp_carbon = "pingpro", pp_elite = "pingpro",
		mk_kiri = "moku", mk_limba = "moku", mk_walnut = "moku", mk_hinoki9 = "moku", mk_ancient = "moku",
		kr_rookie = "kairo", kr_blitz = "kairo", kr_inferno = "kairo", kr_zero = "kairo", gl_wall = "glitch", gl_chaos = "glitch",
		sgb_spring = "surge", sgb_coil = "surge", sgb_alc = "surge", sgb_bolt = "surge",
		mcb_soft = "mochi", mcb_chewy = "mochi", mcb_rice = "mochi", mcb_moon = "mochi",
		bcb_guard = "backcourt", bcb_rally = "backcourt", bcb_wall = "backcourt",
		hsb_feather = "hopstep", hsb_jump = "hopstep", hsb_sky = "hopstep",
		dn_pencil = "dongne", dn_bargain = "dongne", sgb_wave = "surge", sgb_supercell = "surge", mcb_mugwort = "mochi", mcb_sakura = "mochi",
		glb_pixel = "glitch", glb_buffer = "glitch", glb_404 = "glitch", glb_void = "glitch",
		bcb_warmup = "backcourt", bcb_endline = "backcourt", bcb_final = "backcourt", hsb_bunny = "hopstep", hsb_cloud = "hopstep", hsb_orbit = "hopstep",
		bd_iron = "backdoor", bd_shadow = "backdoor", bd_master = "backdoor",
	},
	rubber = {
		cheap = "dongne", sand = "dongne", flat = "pingpro", tension = "pingpro",
		hitension = "surge", storm = "surge", divine = "surge",
		tacky = "mochi", tackypro = "mochi", frost = "mochi",
		anti = "glitch", short = "glitch", long = "glitch", shortpro = "glitch", phantom = "glitch",
		dn_red = "dongne", pp_soft = "pingpro", pp_control = "pingpro", pp_tour = "pingpro",
		sg_spark = "surge", sg_volt = "surge", sg_thunder = "surge", sg_plasma = "surge",
		mc_dango = "mochi", mc_yuzu = "mochi", mc_kinako = "mochi", mc_sakura = "mochi", mc_moon = "mochi",
		gl_static = "glitch", gl_null = "glitch", gl_lag = "glitch", gl_bug = "glitch", gl_crash = "glitch",
		mkr_pine = "moku", mkr_grain = "moku", mkr_sap = "moku", mkr_natural = "moku",
		krr_laser = "kairo", krr_blaze = "kairo", krr_redline = "kairo", krr_zero = "kairo",
		bcr_grip = "backcourt", bcr_rally = "backcourt", bcr_marathon = "backcourt",
		hsr_bounce = "hopstep", hsr_spring = "hopstep", hsr_rocket = "hopstep",
		dn_eraser = "dongne", dn_pips = "dongne", dn_yeot = "dongne", pp_eliteh = "pingpro", mkr_bark = "moku", mkr_root = "moku",
		krr_spark = "kairo", krr_turbo = "kairo", bcr_chop = "backcourt", bcr_wall = "backcourt", bcr_final = "backcourt",
		hsr_pop = "hopstep", hsr_jet = "hopstep", hsr_orbit = "hopstep",
		bd_gum = "backdoor", bd_ghost = "backdoor", bd_masterr = "backdoor",
	},
	shoe = {
		slipper = "dongne", sneaker = "pingpro", canvas = "pingpro",
		court = "backcourt", grip = "backcourt", pro = "backcourt",
		feather = "hopstep", lightning = "hopstep", cloud = "hopstep", rocket = "hopstep", wings = "hopstep",
		dn_gomu = "dongne", pp_trainer = "pingpro", pp_elite = "pingpro",
		bc_spider = "backcourt", bc_anchor = "backcourt", bc_final = "backcourt", hs_bunny = "hopstep", hs_pogo = "hopstep",
		bd_cat = "backdoor",
	},
}
for cat, list in pairs({ blade = Config.Blades, rubber = Config.Rubbers, shoe = Config.Shoes }) do
	for _, it in ipairs(list) do
		local b = Config.Brands[(BRAND_OF :: any)[cat][it.id] or "pingpro"]
		it.brand = (BRAND_OF :: any)[cat][it.id] or "pingpro"
		it.brandName = b.name
	end
end
-- 카테고리와 id 로 브랜드 이름표 (없으면 nil)
function Config.brandIdOf(cat: string, id: string): string?
	local m = (BRAND_OF :: any)[cat]
	return m and m[id] or nil
end
-- 카테고리 (blade · rubber · shoe) 와 id 로 브랜드 찾기 (없으면 nil)
function Config.brandOf(cat: string, id: string): { name: string, tag: string, c: Color3, font: string, hi: string, lines: { string } }?
	local m = (BRAND_OF :: any)[cat]
	local key = m and m[id]
	return key and Config.Brands[key] or nil
end

-- 관리자 (테스트용 기능). Studio 에서는 늘 관리자, 게임을 만든 사람도 관리자. 더 넣으려면 UserId 를 여기에
Config.ADMINS = {} :: { number }

Config.AI = {
	{ id = "easy", name = "쉬움", lo = { racket = "basic", front = "flat", back = "flat", fc = "red", bc = "black" }, walk = 9, reach = 3.6, err = 1.0, miss = 0.18, shots = { "block", "drive", "cut" }, xp = 20, coins = 15 },
	{ id = "normal", name = "보통", lo = { racket = "allround", front = "tacky", back = "flat", fc = "red", bc = "black" }, walk = 11.5, reach = 4.0, err = 0.6, miss = 0.08, shots = { "drive", "block", "cut", "flick" }, xp = 35, coins = 30 },
	{ id = "hard", name = "어려움", lo = { racket = "carbon", front = "tension", back = "short", fc = "red", bc = "black", shoe = "pro" }, walk = 14, reach = 4.4, err = 0.32, miss = 0.03, shots = { "drive", "drive", "smash", "cut", "flick", "block" }, xp = 60, coins = 60 },
	-- 4번: 두 번째 탁구장 SPIN LAB 의 에이스 (로봇 메뉴에는 안 나온다. SPIN LAB 3번 탁구대에서만)
	{ id = "ace", name = "진", title = "SPIN LAB 에이스", shirt = Color3.fromRGB(18, 18, 20), statLv = 17,
		lo = { racket = "kr_inferno", front = "sg_thunder", back = "mc_sakura", fc = "red", bc = "black", shoe = "lightning" },
		walk = 15, reach = 4.6, err = 0.22, miss = 0.02, shots = { "drive", "drive", "smash", "flick", "cut", "block", "lob" }, xp = 150, coins = 150 },
}
Config.PVP_REWARD = { winXp = 80, winCoins = 80, loseXp = 30, loseCoins = 25 }
Config.LOSE_RATE = 0.4 -- 컴퓨터에게 져도 보상의 40%

------------------------------------------------------------------------
-- 로벅스 (번호를 넣기 전까지는 '준비 중')
------------------------------------------------------------------------
Config.Passes = {
	{ id = "coins2x", gamepass = 0, price = 149, name = "코인 두 배", desc = "경기 코인 두 배" },
	{ id = "xp2x", gamepass = 0, price = 199, name = "경험치 두 배", desc = "경기 경험치 두 배" },
}


------------------------------------------------------------------------
-- 탁구장 배치 (서버 · 화면 같이 쓴다)
------------------------------------------------------------------------
-- 탁구장 건물: 동네 탁구장 하나 (server/Club.lua 가 짓는다)
--   오픈 월드로 키울 때는 CLUB_ORIGIN 만 옮기면 건물 · 탁구대 · 시작 자리가 같이 간다
Config.CLUB_ORIGIN = Vector3.new(0, 0, 0)
Config.CLUB = { name = "TABLE TENNIS CLUB", x0 = -60, x1 = 60, z0 = -82, z1 = 102, h = 16 }
-- 두 번째 탁구장 SPIN LAB (길 건너, 깔끔한 프로 아카데미). 앞 z0 = 건너편 건물 앞면 (World 의 FRONT)
Config.LAB = { name = "SPIN LAB", x0 = 112, x1 = 226, z0 = 165, z1 = 232,
	-- 안내 데스크 직원 (매장 점원과 같은 방식, 상점은 없다)
	clerk = { name = "SPIN LAB", role = "안내", c = Color3.fromRGB(212, 255, 64), font = "Michroma",
		hi = "SPIN LAB 에 온 걸 환영해요. 처음이세요?",
		lines = { "1번은 탁구 로봇, 2번은 사람끼리, 3번은 우리 에이스 진이에요", "진한테 이기면 ⭐ 150, 💰 150. 아직 이긴 사람은 거의 없어요", "트로피 장 보셨어요? 전부 진이 딴 거예요", "늦게까지 열어요. 천천히 치다 가세요" } },
}
Config.HALL_H = Config.CLUB.h -- 천장 높이 (탁구대 등 높이에 쓴다)
Config.COURT_X, Config.COURT_Z = 36, 51 -- 탁구대마다 칸막이로 둘러싼 경기장 (세계 크기)
local O = Config.CLUB_ORIGIN
Config.SPAWN = O + Vector3.new(0, 0.2, 91) -- 입구 안쪽
Config.Tables = {
	-- 앞줄 (입구 쪽): 사람끼리 · 가운데 줄: 탁구 로봇 · 안쪽 줄: 레슨대 두 개 사이에 로봇 하나
	-- 탁구 로봇: 들어가면 메뉴 (쉬움 · 보통 · 어려움 경기, 서브 연습, 서브 받기, 로봇 랠리)
	{ kind = "robot", pos = O + Vector3.new(-38, 0, 0) },
	{ kind = "robot", pos = O + Vector3.new(0, 0, 0) },
	{ kind = "robot", pos = O + Vector3.new(38, 0, 0) },
	{ kind = "robot", pos = O + Vector3.new(0, 0, -53) },
	{ kind = "pvp", pos = O + Vector3.new(-38, 0, 53) },
	{ kind = "pvp", pos = O + Vector3.new(0, 0, 53) },
	{ kind = "pvp", pos = O + Vector3.new(38, 0, 53) },
	{ kind = "train", pos = O + Vector3.new(-38, 0, -53) },
	{ kind = "train", pos = O + Vector3.new(38, 0, -53) },
	-- 두 번째 탁구장 SPIN LAB (길 건너): 로봇 · 사람끼리 · 에이스 도전
	{ kind = "robot", pos = O + Vector3.new(132, 0, 203.5), club = "lab" },
	{ kind = "pvp", pos = O + Vector3.new(169, 0, 203.5), club = "lab" },
	{ kind = "ai", ai = 4, pos = O + Vector3.new(206, 0, 203.5), club = "lab" },
	-- 강변 야외 코트 (RIVERSIDE): 동네 탁구 고수들과 배틀하는 곳 (노란 자리 없음, 사람에게 말을 걸면 시작)
	{ kind = "street", pos = O + Vector3.new(390, 0, 70) },
	{ kind = "street", pos = O + Vector3.new(440, 0, 70) },
	{ kind = "street", pos = O + Vector3.new(490, 0, 70) },
}

------------------------------------------------------------------------
-- 기술 배우기: 연습대에서 공 기계가 주는 공으로 정해진 만큼 성공하면 배운다
--   feed = 기계가 주는 공 (speed · top 윗회전(-면 아랫회전) · depth 내 반쪽 깊이 · margin 네트 위 여유 · mix 회전 섞기)
------------------------------------------------------------------------
Config.START_SKILLS = { drive = true, block = true, bdrive = true, bshort = true, basic = true }
-- 탁구 로봇 연습 (점수 대신 성공 수. total 번 하면 끝)
Config.Practice = {
	{ id = "p_serve", name = "서브 연습", icon = "🎯", total = 10, desc = "배운 서브를 골라 10번. 상대 쪽에 제대로 들어가면 성공" },
	{ id = "p_return", name = "서브 받기 연습", icon = "🛡", total = 10, desc = "로봇이 여러 회전의 서브를 넣는다. 받아 넘기면 성공" },
	{ id = "p_feed", name = "로봇 랠리 연습", icon = "🤖", total = 20, desc = "로봇이 쉬지 않고 공을 준다. 연속으로 넘길수록 빨라진다" },
}
function Config.practice(id: string?): any?
	for _, d in ipairs(Config.Practice) do
		if d.id == id then
			return d
		end
	end
	return nil
end
Config.Feeds = {
	topspin = { speed = 15, top = 90, depth = 0.65, margin = 0.15 },
	mixed = { speed = 13, top = 90, depth = 0.6, margin = 0.15, mix = true },
	backspin = { speed = 11, top = -90, depth = 0.6, margin = 0.15 },
	high = { speed = 8, top = 40, depth = 0.75, margin = 2.4 },
	shortback = { speed = 7.5, top = -70, depth = 0.22, margin = 0.12 },
	fast = { speed = 21, top = 110, depth = 0.7, margin = 0.15 },
	smashed = { speed = 25, top = 20, depth = 0.75, margin = 0.2 },
}
Config.Lessons = {
	{ id = "drive", kind = "shot", level = 1, price = 0, need = 5, feed = "mixed", tips = { "공이 튀어 올라 꼭대기를 지날 때 친다", "아래에서 위로 감아 올리듯 (윗회전)", "아랫회전 공도 드라이브면 걷어 올린다" } },
	{ id = "block", kind = "shot", level = 1, price = 0, need = 5, feed = "fast", tips = { "빠른 윗회전 공을 짧게 대 준다", "상대 힘을 그대로 돌려보낸다", "아랫회전엔 약하니 조심" } },
	{ id = "cut", kind = "shot", level = 1, price = 0, need = 5, feed = "backspin", tips = { "라켓을 눕혀 공 밑을 깎는다 (아랫회전)", "낮고 느리게 상대 쪽 깊숙이", "어떤 회전도 잘 받아낸다" } },
	{ id = "smash", kind = "shot", level = 1, price = 0, need = 4, feed = "high", tips = { "높이 뜬 공을 위에서 내리친다", "공이 낮으면 잘 빗나간다", "W 를 누르고 치면 깊게 꽂힌다" } },
	{ id = "lob", kind = "shot", level = 1, price = 0, need = 4, feed = "smashed", tips = { "뒤로 물러나 높이 띄워 버틴다", "스매시를 받아낼 때 쓴다", "깊이 띄울수록 안전하다" } },
	{ id = "flick", kind = "shot", level = 1, price = 0, need = 4, feed = "shortback", tips = { "네트 앞 짧은 공을 손목으로 튕긴다", "옆회전이 섞여 휜다", "짧은 아랫회전 서브를 공격할 때" } },
	{ id = "basic", kind = "serve", level = 1, price = 0, need = 3, tips = { "공을 살짝 띄우고 앞으로 밀어 넣는다", "S 를 누르면 짧게, W 는 길게", "스페이스로 서브" } },
	{ id = "shortback", kind = "serve", level = 2, price = 120, need = 4, tips = { "네트 앞에 짧게 떨어지는 아랫회전", "상대가 공격하기 어렵다", "S 를 누르고 서브" } },
	{ id = "fastlong", kind = "serve", level = 3, price = 180, need = 4, tips = { "끝줄까지 빠르게 찌르는 서브", "W 를 누르고 서브", "기습으로 쓴다" } },
	{ id = "pendulum", kind = "serve", level = 6, price = 500, need = 6, tips = { "고급 기술: 팔꿈치를 높이 들고 손목을 꺾는다", "시계추처럼 몸 바깥에서 안으로 공 옆을 쓸어 친다", "옆회전으로 상대 쪽에서 크게 휜다" } },
	{ id = "reverse", kind = "serve", level = 8, price = 800, need = 6, tips = { "펜듈럼보다 더 어렵다: 손목을 반대로 틀어 안에서 바깥으로", "펜듈럼과 반대로 휜다", "두 서브를 섞으면 상대가 헷갈린다" } },
	{ id = "hightoss", kind = "serve", level = 10, price = 1200, need = 6, tips = { "공을 아주 높이 띄워 떨어지는 힘으로", "타이밍이 가장 어렵다", "회전이 가장 세다" } },
	{ id = "bhserve", kind = "serve", level = 5, price = 400, need = 5, tips = { "몸 앞에서 백핸드로 공 옆을 깎는다", "옆회전 섞인 아랫회전", "S 를 누르면 짧게" } },
	{ id = "ghost", kind = "serve", level = 7, price = 700, need = 6, tips = { "아주 짧게, 공 밑을 세게 깎는다", "네트 앞에 머무르는 아랫회전", "세게 치면 길어진다" } },
	{ id = "tomahawk", kind = "serve", level = 9, price = 1000, need = 6, tips = { "라켓을 세워 엄지 쪽으로 쓸어 친다", "펜듈럼과 반대로 휜다", "펜듈럼과 섞어 쓴다" } },
	{ id = "squat", kind = "serve", level = 12, price = 1500, need = 6, tips = { "치는 순간 무릎을 굽혀 주저앉는다", "떨어지는 힘으로 회전을 건다", "가장 어려운 서브" } },
}
function Config.lesson(id: string?): any?
	for _, l in ipairs(Config.Lessons) do
		if l.id == id then
			return l
		end
	end
	return nil
end

------------------------------------------------------------------------
-- 스토리: 동네 탁구장에서 전설까지. 이기면 다음 장이 열린다
--   who: "them" 상대 · "me" 나 · "coach" 관장님
------------------------------------------------------------------------
Config.Story = {
	{ name = "민수 형", title = "1장, 골목 탁구장", shirt = Color3.fromRGB(90, 140, 90), statLv = 1,
		walk = 9, reach = 3.5, err = 1.1, miss = 0.2, shots = { "block", "drive" }, serves = { "basic" },
		lo = { racket = "toy", front = "cheap", back = "cheap", fc = "red", bc = "black", shoe = "slipper" }, xp = 40, coins = 60,
		intro = { { "coach", "여기가 우리 동네 탁구장이다. 오늘부터 넌 내 제자야." }, { "them", "관장님 새 제자? 문방구 라켓으로도 이길 수 있겠는데!" }, { "me", "…해 보자." } },
		win = { "them", "헉… 진짜 잘하네. 다음엔 탁구부 주장한테 가 봐." }, lose = { "them", "하하! 연습 좀 더 하고 와!" } },
	{ name = "하나", title = "2장, 학교 탁구부", shirt = Color3.fromRGB(60, 120, 200), statLv = 4,
		walk = 10.5, reach = 3.7, err = 0.85, miss = 0.13, shots = { "drive", "block", "cut" }, serves = { "basic", "shortback" },
		lo = { racket = "allround", front = "flat", back = "flat", fc = "red", bc = "black" }, xp = 60, coins = 100,
		intro = { { "them", "탁구부에 들어오고 싶다고? 나를 이기면 받아 줄게." }, { "coach", "주장은 커트를 섞는다. 파란 꼬리 = 아랫회전, 드라이브로 걷어 올려!" } },
		win = { "them", "좋아, 넌 이제 탁구부야. 근데 다음 상대는… 끈적이 쓰는 애야." }, lose = { "them", "기본기부터 다시!" } },
	{ name = "도윤", title = "3장, 끈적이 회전왕", shirt = Color3.fromRGB(200, 60, 60), statLv = 7,
		walk = 11, reach = 3.8, err = 0.7, miss = 0.1, shots = { "drive", "drive", "cut", "flick" }, serves = { "hightoss", "pendulum", "shortback" },
		lo = { racket = "spinner", front = "tacky", back = "flat", fc = "red", bc = "black", shoe = "court" }, xp = 80, coins = 150,
		intro = { { "them", "내 점착 러버 회전, 받을 수 있겠어?" }, { "coach", "회전이 세다. 화면에 뜨는 회전 이름을 꼭 봐라." } },
		win = { "them", "내 회전을 읽다니… 다음엔 진짜 이상한 사람이 기다려." }, lose = { "them", "회전 앞에 무릎 꿇어라!" } },
	{ name = "순자 할머니", title = "4장, 롱핌플의 벽", shirt = Color3.fromRGB(170, 90, 170), statLv = 10,
		walk = 10, reach = 4.0, err = 0.55, miss = 0.08, shots = { "block", "block", "cut", "lob" }, serves = { "shortback", "pendulum" },
		lo = { racket = "defender", front = "flat", back = "long", fc = "red", bc = "purple", shoe = "canvas" }, xp = 100, coins = 200, gift = { rubber = "long" },
		intro = { { "them", "호호, 젊은이. 이 할미 백핸드는 조심하게나." }, { "coach", "롱핌플이다! 네 드라이브(윗회전)가 아랫회전으로 돌아온다. 커트로 받아라!" } },
		win = { "them", "허허, 대단하구먼. 이 롱핌플 하나 가져가게." }, lose = { "them", "호호, 회전이 거꾸로지?" } },
	{ name = "지훈", title = "5장, 숏핌플 속사포", shirt = Color3.fromRGB(240, 170, 40), statLv = 12,
		walk = 12, reach = 4.0, err = 0.5, miss = 0.07, shots = { "drive", "smash", "block", "flick" }, serves = { "fastlong", "pendulum", "reverse" },
		lo = { racket = "carbon", front = "tension", back = "short", fc = "red", bc = "black", shoe = "grip" }, xp = 120, coins = 260,
		intro = { { "them", "내 공은 빠르고 납작해. 눈 깜빡이면 끝이야." }, { "coach", "빠른 상대엔 블록! 몸을 미리 옮겨 둬라." } },
		win = { "them", "졌다… 시 대회에서 보자." }, lose = { "them", "너무 느려!" } },
	{ name = "태오", title = "6장, 커트의 벽", shirt = Color3.fromRGB(240, 240, 240), statLv = 14,
		walk = 12, reach = 4.3, err = 0.42, miss = 0.06, shots = { "cut", "cut", "cut", "lob", "block" }, serves = { "shortback", "reverse" },
		lo = { racket = "defender", front = "tackypro", back = "anti", fc = "red", bc = "black", shoe = "pro" }, xp = 150, coins = 320,
		intro = { { "them", "나는 절대 먼저 실수하지 않아. 몇 번이든 받아 줄게." }, { "coach", "끈질긴 수비다. 높이 뜨면 스매시로 끝내라!" } },
		win = { "them", "내 벽을 뚫다니. 넌 전국 대회에 나갈 자격이 있어." }, lose = { "them", "한 번 더?" } },
	{ name = "레오", title = "7장, 드라이브 괴물", shirt = Color3.fromRGB(30, 30, 30), statLv = 16,
		walk = 13.5, reach = 4.4, err = 0.33, miss = 0.04, shots = { "drive", "drive", "drive", "smash", "flick" }, serves = { "hightoss", "fastlong", "shortback" },
		lo = { racket = "koto", front = "hitension", back = "tension", fc = "red", bc = "black", shoe = "feather" }, xp = 190, coins = 420,
		intro = { { "them", "전국 대회 8강. 여기서부터는 장난이 아니야." }, { "coach", "드라이브끼리 맞붙는다. 쳐낼 방향(A/D)을 꼭 섞어라." } },
		win = { "them", "…강하다. 결승에서 서린을 만나게 될 거야." }, lose = { "them", "드라이브가 약해!" } },
	{ name = "서린", title = "8장, 전국 대회 결승", shirt = Color3.fromRGB(255, 120, 160), statLv = 18,
		walk = 14, reach = 4.5, err = 0.26, miss = 0.03, shots = { "drive", "drive", "smash", "cut", "flick", "block" }, serves = { "hightoss", "shortback", "fastlong", "reverse" },
		lo = { racket = "thunder", front = "storm", back = "hitension", fc = "red", bc = "black", shoe = "lightning" }, xp = 260, coins = 700, gift = { blade = "thunder" },
		intro = { { "them", "결승까지 왔네. 근데 우승은 내 거야." }, { "coach", "지금까지 배운 걸 다 써라. 넌 할 수 있다." } },
		win = { "them", "축하해, 챔피언. 근데… '탁신' 얘기 들어 봤어?" }, lose = { "them", "다음 대회에서 다시 와." } },
	{ name = "탁신", title = "9장, 전설의 은둔 고수", shirt = Color3.fromRGB(255, 210, 80), statLv = 20,
		walk = 15, reach = 4.7, err = 0.18, miss = 0.02, shots = { "drive", "smash", "cut", "flick", "block", "lob" }, serves = { "hightoss", "shortback", "fastlong", "reverse", "pendulum" },
		lo = { racket = "sunking", front = "divine", back = "frost", fc = "red", bc = "black", shoe = "wings" }, xp = 400, coins = 1500, gift = { rubber = "frost" },
		intro = { { "coach", "…저분이 탁신이다. 나도 한 번도 못 이겼지." }, { "them", "오랜만이군, 제자를 데려왔나. 덤벼 보거라." }, { "me", "전부 쏟아붓겠습니다!" } },
		win = { "them", "…훌륭하다. 이제 네가 전설이다." }, lose = { "them", "아직 멀었다. 하지만 눈빛은 좋구나." } },
}


------------------------------------------------------------------------
-- 탁구 배틀: 동네 곳곳에 서 있는 고수들. 말을 걸면 강변 코트에서 한 판 (11점)
--   처음 이기면 bonus 코인 · 경험치 더. 다시 이겨도 보통 보상은 받는다
--   spot = 서 있는 자리 (세계 좌표), face = 보는 방향 (도)
------------------------------------------------------------------------
Config.Challengers = {
	{ id = "jaeho", name = "재호", title = "공원 아침 탁구 반장", spot = Vector3.new(300, 0, 96), face = 200, stars = 1,
		walk = 9.5, reach = 3.6, err = 1.0, miss = 0.16, shots = { "block", "drive" }, serves = { "basic" }, statLv = 2, shirt = Color3.fromRGB(90, 160, 110),
		lo = { racket = "basic", front = "flat", back = "flat", fc = "red", bc = "black", shoe = "sneaker" }, xp = 40, coins = 50, bonus = 200,
		hi = "아침마다 여기서 치는데, 한 판 할래?", win = "오, 제법인데? 내일 아침에 또 와!", lose = "하하, 아침 운동 좀 더 하고 와" },
	{ id = "mina", name = "미나", title = "카페 알바생, 숨은 커트 장인", spot = Vector3.new(-197, 0, 112), face = 180, stars = 2,
		walk = 10.5, reach = 3.8, err = 0.8, miss = 0.1, shots = { "cut", "cut", "block", "drive" }, serves = { "basic", "shortback" }, statLv = 5, shirt = Color3.fromRGB(230, 200, 150),
		lo = { racket = "allround", front = "tacky", back = "flat", fc = "red", bc = "black", shoe = "canvas" }, xp = 60, coins = 80, bonus = 300,
		hi = "쉬는 시간 10분! 그 안에 끝내 줄게", win = "아… 커트가 다 읽혔어", lose = "쉬는 시간 끝! 다음에 또" },
	{ id = "gun", name = "건", title = "PC방 단골, 반응속도 괴물", spot = Vector3.new(-6, 0, 160), face = 0, stars = 2,
		walk = 12.5, reach = 3.9, err = 0.7, miss = 0.08, shots = { "block", "block", "flick", "drive" }, serves = { "shortback", "reverse" }, statLv = 7, shirt = Color3.fromRGB(70, 90, 200),
		lo = { racket = "balsa", front = "short", back = "flat", fc = "red", bc = "black", shoe = "court" }, xp = 70, coins = 100, bonus = 350,
		hi = "게임이랑 똑같아. 반응 빠른 사람이 이겨", win = "렉 걸렸어… 아니 인정", lose = "GG. 연습하고 와" },
	{ id = "boram", name = "보람", title = "강변 코트 관리인", spot = Vector3.new(372, 0, 98), face = 160, stars = 3,
		walk = 12, reach = 4.0, err = 0.55, miss = 0.06, shots = { "drive", "block", "cut", "lob" }, serves = { "basic", "shortback", "fastlong" }, statLv = 9, shirt = Color3.fromRGB(40, 120, 150),
		lo = { racket = "allround", front = "tension", back = "flat", fc = "red", bc = "black", shoe = "grip" }, xp = 90, coins = 130, bonus = 450,
		hi = "여기 코트 내가 관리해. 쓰려면 나부터 이겨 봐", win = "좋아, 코트 마음껏 써!", lose = "코트는 아직 내 거야" },
	{ id = "kang", name = "강 사장", title = "버거집 사장, 왕년의 선수", spot = Vector3.new(246, 0, 160), face = 0, stars = 3,
		walk = 11, reach = 4.2, err = 0.5, miss = 0.05, shots = { "drive", "drive", "smash", "block" }, serves = { "fastlong", "pendulum" }, statLv = 11, shirt = Color3.fromRGB(255, 170, 60),
		lo = { racket = "carbon", front = "tension", back = "tension", fc = "red", bc = "black", shoe = "pro" }, xp = 110, coins = 160, bonus = 600,
		hi = "가게 한가할 때만 친다. 지금이 딱이야", win = "허허, 버거 하나 공짜로 줄게… 말로만", lose = "왕년 실력 아직 안 죽었지?" },
	{ id = "shadow", name = "그림자", title = "뒷골목의 소문", spot = Vector3.new(-233, 0, 108), face = 180, stars = 4,
		walk = 13.5, reach = 4.3, err = 0.38, miss = 0.04, shots = { "drive", "flick", "cut", "block", "smash" }, serves = { "reverse", "pendulum", "shortback" }, statLv = 14, shirt = Color3.fromRGB(28, 28, 32),
		lo = { racket = "defender", front = "tackypro", back = "long", fc = "red", bc = "black", shoe = "feather" }, xp = 150, coins = 220, bonus = 900,
		hi = "…골목 안 가게를 찾았다면, 나도 찾은 거지", win = "…좋은 손이다", lose = "…아직이다" },
	{ id = "yuna", name = "유나", title = "SPIN LAB 연습생", spot = Vector3.new(150, 0, 159), face = 0, stars = 4,
		walk = 14, reach = 4.4, err = 0.32, miss = 0.03, shots = { "drive", "drive", "flick", "smash", "cut" }, serves = { "hightoss", "shortback", "fastlong" }, statLv = 15, shirt = Color3.fromRGB(212, 255, 64),
		lo = { racket = "koto", front = "hitension", back = "tension", fc = "red", bc = "black", shoe = "grip" }, xp = 170, coins = 260, bonus = 1000,
		hi = "진 언니한테 도전하기 전에 저부터요!", win = "언니한테 혼나겠다…", lose = "이 정도면 언니는 아직 무리예요" },
	{ id = "river", name = "리버", title = "강변의 왕", spot = Vector3.new(512, 0, 160), face = 0, stars = 5,
		walk = 15, reach = 4.6, err = 0.24, miss = 0.02, shots = { "drive", "drive", "smash", "flick", "cut", "block", "lob" }, serves = { "hightoss", "shortback", "fastlong", "reverse", "pendulum" }, statLv = 18, shirt = Color3.fromRGB(240, 240, 236),
		lo = { racket = "thunder", front = "storm", back = "hitension", fc = "red", bc = "black", shoe = "lightning" }, xp = 300, coins = 450, bonus = 2500,
		hi = "강바람 맞으면서 치는 탁구가 진짜야", win = "…강변의 왕 자리는 이제 네 거다", lose = "강은 쉽게 건너는 게 아니야" },
}
function Config.challenger(id: string?): any?
	for _, c in ipairs(Config.Challengers) do
		if c.id == id then
			return c
		end
	end
	return nil
end

return Config
