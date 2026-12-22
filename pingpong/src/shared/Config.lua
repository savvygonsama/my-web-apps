-- 탁구 설정: 대 크기와 물리, 기술, 서브, 선수 능력, 라켓
local Config = {}

Config.VERSION = "0.3.0"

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
Config.BALL_SIZE = 0.42 -- 보이는 공 크기 (잘 보이게 조금 크게)

------------------------------------------------------------------------
-- 랠리 기술
--   speed: 수평 속도, top: 윗회전 (음수면 아랫회전), side: 옆회전
--   readTop / readBack: 들어오는 윗회전 / 아랫회전을 얼마나 이겨 내는지 (0~1), err: 빗나가는 정도 배율
--   (블록은 윗회전에 강하고 아랫회전에 약하다. 커트 · 드라이브 · 플릭은 아랫회전을 잘 걷어 낸다)
------------------------------------------------------------------------
Config.Shots = {
	{ id = "drive", key = "1", name = "드라이브", icon = "🔥", speed = 22, top = 120, side = 0, readTop = 0.65, readBack = 0.7, err = 1.0,
		desc = "강한 윗회전. 상대 쪽에서 낮게 꺾여 앞으로 뻗는다" },
	{ id = "smash", key = "2", name = "스매시", icon = "💥", speed = 34, top = 30, side = 0, readTop = 0.5, readBack = 0.45, err = 1.1, needHigh = true,
		desc = "높이 뜬 공을 내리꽂는다. 낮은 공에 쓰면 잘 빗나간다" },
	{ id = "cut", key = "3", name = "커트", icon = "🔪", speed = 12, top = -110, side = 0, readTop = 0.8, readBack = 0.9, err = 0.8,
		desc = "아랫회전. 느리고 낮게, 상대가 들어 올리기 어렵다" },
	{ id = "block", key = "4", name = "블록", icon = "🛡", speed = 0, top = 25, side = 0, readTop = 0.75, readBack = 0.3, err = 0.7, useIncoming = true,
		desc = "빠른 공의 힘을 그대로 돌려준다. 실수가 적다" },
	{ id = "flick", key = "5", name = "플릭", icon = "⚡", speed = 18, top = 70, side = 55, readTop = 0.45, readBack = 0.75, err = 0.95,
		desc = "짧은 공을 손목으로 튕겨 옆회전을 섞어 공격" },
	{ id = "lob", key = "6", name = "로브", icon = "🌙", speed = 9, top = 60, side = 0, readTop = 0.85, readBack = 0.7, err = 0.9, lob = true,
		desc = "멀리서 높이 띄워 버틴다" },
}

------------------------------------------------------------------------
-- 서브: toss = 공을 띄우는 높이 속도, depth = 떨어뜨릴 깊이 범위 (상대 반쪽의 비율, 0 = 네트, 1 = 끝줄)
------------------------------------------------------------------------
Config.Serves = {
	{ id = "pendulum", key = "1", name = "펜듈럼 서브", icon = "🌀", speed = 10, top = -35, side = 95, toss = 8, depth = { 0.2, 0.65 },
		desc = "시계추처럼 몸 바깥에서 안으로. 옆회전으로 크게 휜다" },
	{ id = "reverse", key = "2", name = "역펜듈럼 서브", icon = "🔄", speed = 10, top = -35, side = -95, toss = 8, depth = { 0.2, 0.65 },
		desc = "펜듈럼과 반대 방향으로 휜다. 섞어 쓰면 상대가 헷갈린다" },
	{ id = "hightoss", key = "3", name = "하이토스 서브", icon = "🚀", speed = 12, top = -25, side = 125, toss = 15, depth = { 0.3, 0.7 },
		desc = "공을 높이 띄워 떨어지는 힘까지 실어 회전이 가장 세다" },
	{ id = "shortback", key = "4", name = "숏 백스핀 서브", icon = "⬇", speed = 7.5, top = -120, side = 0, toss = 7, depth = { 0.12, 0.4 },
		desc = "네트 앞에 짧게 떨어지는 강한 아랫회전. 세게 치면 네트에 걸린다" },
	{ id = "fastlong", key = "5", name = "롱 서브", icon = "🏹", speed = 19, top = 75, side = 20, toss = 7, depth = { 0.75, 0.95 },
		desc = "끝줄까지 빠르게 찔러 넣는다" },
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
Config.Blades = {
	{ id = "basic", name = "연습용 5겹", price = 0, speed = 0, spin = 0, control = 2,
		wood = Color3.fromRGB(214, 180, 132), ply = Color3.fromRGB(176, 136, 90), tape = Color3.fromRGB(40, 40, 40),
		handle = Color3.fromRGB(205, 168, 118), accent = Color3.fromRGB(150, 110, 70), metal = Color3.fromRGB(190, 190, 196), grip = "straight", logo = "PRACTICE" },
	{ id = "allround", name = "올라운드 5겹", price = 400, speed = 1, spin = 1, control = 2,
		wood = Color3.fromRGB(226, 196, 150), ply = Color3.fromRGB(150, 96, 60), tape = Color3.fromRGB(200, 30, 40),
		handle = Color3.fromRGB(236, 214, 176), accent = Color3.fromRGB(170, 40, 40), metal = Color3.fromRGB(210, 210, 216), grip = "flare", logo = "ALL-ROUND" },
	{ id = "spinner", name = "편백 단판", price = 2000, speed = 2, spin = 3, control = 1,
		wood = Color3.fromRGB(240, 214, 160), ply = Color3.fromRGB(240, 214, 160), tape = Color3.fromRGB(40, 70, 160),
		handle = Color3.fromRGB(150, 96, 56), accent = Color3.fromRGB(60, 100, 200), metal = Color3.fromRGB(200, 205, 220), grip = "anatomic", logo = "HINOKI" },
	{ id = "carbon", name = "카본 공격형", price = 2000, speed = 4, spin = 0, control = 0, carbon = true,
		wood = Color3.fromRGB(198, 162, 112), ply = Color3.fromRGB(30, 30, 34), tape = Color3.fromRGB(20, 20, 22),
		handle = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(220, 30, 40), metal = Color3.fromRGB(230, 190, 80), grip = "flare", logo = "CARBON 5+2" },
	{ id = "defender", name = "수비형 커트 (넓은 날)", price = 2000, speed = -1, spin = 2, control = 4, cutBonus = true, head = 1.08,
		wood = Color3.fromRGB(236, 220, 186), ply = Color3.fromRGB(190, 160, 120), tape = Color3.fromRGB(30, 140, 80),
		handle = Color3.fromRGB(240, 226, 196), accent = Color3.fromRGB(40, 140, 80), metal = Color3.fromRGB(200, 210, 200), grip = "straight", logo = "DEFENSE" },
	{ id = "thunder", name = "번개 (아릴레이트 카본)", price = 9000, speed = 5, spin = 2, control = 2, carbon = true,
		wood = Color3.fromRGB(40, 46, 70), ply = Color3.fromRGB(120, 180, 255), tape = Color3.fromRGB(110, 190, 255),
		handle = Color3.fromRGB(26, 30, 52), accent = Color3.fromRGB(255, 220, 60), metal = Color3.fromRGB(255, 214, 90), grip = "flare", logo = "THUNDER",
		glow = Color3.fromRGB(120, 190, 255) },
	{ id = "phoenix", name = "불사조 (자일론 카본)", price = 25000, speed = 6, spin = 3, control = 3, carbon = true,
		wood = Color3.fromRGB(70, 20, 14), ply = Color3.fromRGB(255, 170, 40), tape = Color3.fromRGB(255, 150, 30),
		handle = Color3.fromRGB(56, 16, 12), accent = Color3.fromRGB(255, 190, 60), metal = Color3.fromRGB(255, 200, 90), grip = "anatomic", logo = "PHOENIX",
		glow = Color3.fromRGB(255, 130, 40) },
}
Config.Rackets = Config.Blades -- 예전 이름

-- 러버 종류: inverted 평면 (민러버) · tacky 점착 (끈적이) · short 숏핌플 · long 롱핌플
--   own = 내가 거는 회전 배율 · keep = 상대 회전을 그대로 돌려보내는 몫 (롱핌플: 윗회전이 아랫회전으로 돌아간다)
--   read = 상대 회전에 덜 휘둘림 · serve = 서브 회전 보탬
Config.RubberKinds = {
	inverted = { name = "평면", desc = "고르게 빠르고 회전도 잘 걸린다" },
	tacky = { name = "점착", desc = "끈적해서 회전이 아주 세다. 대신 조금 느리다" },
	short = { name = "숏핌플", desc = "돌기가 짧다. 빠르고 납작하게, 상대 회전에 덜 휘둘린다" },
	long = { name = "롱핌플", desc = "돌기가 길다. 상대 회전을 거꾸로 돌려보낸다 (윗회전 → 아랫회전)" },
}
Config.Rubbers = {
	{ id = "flat", name = "기본 평면", kind = "inverted", price = 0, speed = 0, spin = 1, control = 2, gloss = 0.03, logo = "BASIC" },
	{ id = "tension", name = "텐션 평면", kind = "inverted", price = 900, speed = 3, spin = 2, control = 0, gloss = 0.05, logo = "TENSION" },
	{ id = "tacky", name = "점착 러버", kind = "tacky", price = 900, speed = -1, spin = 4, control = 1, serve = 0.12, gloss = 0.2, logo = "STICKY" },
	{ id = "short", name = "숏핌플", kind = "short", price = 700, speed = 3, spin = 0, control = 1, own = 0.6, read = 0.1, gloss = 0.02, logo = "SHORT P" },
	{ id = "long", name = "롱핌플", kind = "long", price = 1200, speed = -2, spin = 0, control = 0, own = 0.25, keep = 0.75, read = 0.2, gloss = 0.02, logo = "LONG P" },
	{ id = "hitension", name = "하이텐션 평면", kind = "inverted", price = 5000, speed = 4, spin = 3, control = 1, gloss = 0.08, logo = "HYPER-T" },
	{ id = "tackypro", name = "강점착 프로", kind = "tacky", price = 5000, speed = 1, spin = 6, control = 1, serve = 0.2, gloss = 0.26, logo = "STICKY PRO" },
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

local function find(list: { any }, id: string?): any
	for _, r in ipairs(list) do
		if r.id == id then
			return r
		end
	end
	return list[1]
end
function Config.blade(id: string?): any
	return find(Config.Blades, id)
end
Config.racket = Config.blade
function Config.rubber(id: string?): any
	return find(Config.Rubbers, id)
end
function Config.rubberColor(id: string?): any
	return find(Config.RubberColors, id)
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
function Config.player(stats: { [string]: number }, lo: any?): { [string]: number }
	local L = Config.loadout(lo)
	local b, f, k = L.blade, L.front, L.back
	local s = function(key: string): number
		return math.clamp(stats[key] or 0, 0, Config.STAT_MAX)
	end
	local rs, rsp, rc, rr = (f.speed + k.speed) / 2, (f.spin + k.spin) / 2, (f.control + k.control) / 2, ((f.read or 0) + (k.read or 0)) / 2
	return {
		speedMul = 1 + 0.018 * s("power") + 0.02 * (b.speed + rs),
		spinMul = math.max(0.5, 1 + 0.025 * s("spin") + 0.03 * (b.spin + rsp)),
		err = math.max(0.15, 1.0 - 0.03 * s("acc") - 0.035 * (b.control + rc)), -- 빗나가는 반지름 (칸)
		read = math.min(0.95, 0.02 * s("spin") + 0.02 * (b.control + rc) + rr), -- 회전 읽기 보탬
		walk = 10 + 0.3 * s("foot"),
		reach = 2.6 + 0.06 * s("foot"),
		serveSpin = 1 + 0.035 * s("serve") + 0.025 * (b.spin + f.spin) + (f.serve or 0),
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
Config.LOBBY_WALK = 13
Config.LOBBY_JUMP = 3.5 -- 원래 7.2
Config.POINTS_TO_WIN = 11
Config.SERVES_EACH = 2
Config.AI = {
	{ id = "easy", name = "쉬움", lo = { racket = "basic", front = "flat", back = "flat", fc = "red", bc = "black" }, walk = 9, reach = 3.6, err = 1.0, miss = 0.18, shots = { "block", "drive", "cut" }, xp = 20, coins = 15 },
	{ id = "normal", name = "보통", lo = { racket = "allround", front = "tacky", back = "flat", fc = "red", bc = "black" }, walk = 11.5, reach = 4.0, err = 0.6, miss = 0.08, shots = { "drive", "block", "cut", "flick" }, xp = 35, coins = 30 },
	{ id = "hard", name = "어려움", lo = { racket = "carbon", front = "tension", back = "short", fc = "red", bc = "black" }, walk = 14, reach = 4.4, err = 0.32, miss = 0.03, shots = { "drive", "drive", "smash", "cut", "flick", "block" }, xp = 60, coins = 60 },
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

return Config
