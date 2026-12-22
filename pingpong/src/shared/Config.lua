-- 탁구 설정: 대 크기와 물리, 기술, 서브, 선수 능력, 라켓
local Config = {}

Config.VERSION = "0.2.0"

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
Config.Rackets = {
	-- 생김새: wood 날 나무 · ply 날 옆면 겹판 줄 · tape 테두리 테이프 · front/back 고무 (빨강 + 검정/파랑/초록/분홍/보라)
	--         handle 손잡이 · accent 손잡이 무늬 · grip 손잡이 모양 (flare 끝이 넓은 · straight 곧은 · anatomic 가운데 볼록)
	--         logo 고무 로고 글씨 · glow 빛 (전설 라켓)
	{ id = "basic", name = "연습용 라켓", price = 0, speed = 0, spin = 0, control = 2,
		wood = Color3.fromRGB(214, 180, 132), ply = Color3.fromRGB(176, 136, 90), tape = Color3.fromRGB(40, 40, 40),
		front = Color3.fromRGB(196, 38, 38), back = Color3.fromRGB(28, 28, 30),
		handle = Color3.fromRGB(205, 168, 118), accent = Color3.fromRGB(150, 110, 70), grip = "straight", logo = "PRACTICE", logoColor = Color3.fromRGB(255, 230, 200) },
	{ id = "allround", name = "올라운드", price = 400, speed = 1, spin = 1, control = 2,
		wood = Color3.fromRGB(226, 196, 150), ply = Color3.fromRGB(150, 96, 60), tape = Color3.fromRGB(200, 30, 40),
		front = Color3.fromRGB(214, 30, 46), back = Color3.fromRGB(22, 22, 24),
		handle = Color3.fromRGB(236, 214, 176), accent = Color3.fromRGB(170, 40, 40), grip = "flare", logo = "ALL-R", logoColor = Color3.fromRGB(255, 255, 255) },
	{ id = "carbon", name = "카본 공격형", price = 2000, speed = 4, spin = 1, control = 0,
		wood = Color3.fromRGB(198, 162, 112), ply = Color3.fromRGB(30, 30, 34), tape = Color3.fromRGB(20, 20, 22),
		front = Color3.fromRGB(226, 20, 32), back = Color3.fromRGB(16, 16, 18),
		handle = Color3.fromRGB(30, 30, 34), accent = Color3.fromRGB(220, 30, 40), grip = "flare", logo = "CARBON", logoColor = Color3.fromRGB(255, 210, 60), carbon = true },
	{ id = "spinner", name = "회전형 점착", price = 2000, speed = 1, spin = 4, control = 1,
		wood = Color3.fromRGB(176, 120, 76), ply = Color3.fromRGB(110, 70, 40), tape = Color3.fromRGB(40, 70, 160),
		front = Color3.fromRGB(180, 10, 36), back = Color3.fromRGB(36, 70, 170),
		handle = Color3.fromRGB(150, 96, 56), accent = Color3.fromRGB(60, 100, 200), grip = "anatomic", logo = "TACKY", logoColor = Color3.fromRGB(200, 230, 255) },
	{ id = "defender", name = "수비형 커트", price = 2000, speed = 0, spin = 2, control = 4, cutBonus = true,
		wood = Color3.fromRGB(236, 220, 186), ply = Color3.fromRGB(190, 160, 120), tape = Color3.fromRGB(30, 140, 80),
		front = Color3.fromRGB(190, 34, 40), back = Color3.fromRGB(30, 150, 80),
		handle = Color3.fromRGB(240, 226, 196), accent = Color3.fromRGB(40, 140, 80), grip = "straight", logo = "DEFENSE", logoColor = Color3.fromRGB(230, 255, 230) },
	{ id = "thunder", name = "번개", price = 9000, speed = 5, spin = 4, control = 2,
		wood = Color3.fromRGB(40, 46, 70), ply = Color3.fromRGB(120, 180, 255), tape = Color3.fromRGB(110, 190, 255),
		front = Color3.fromRGB(220, 24, 40), back = Color3.fromRGB(140, 60, 200),
		handle = Color3.fromRGB(26, 30, 52), accent = Color3.fromRGB(255, 220, 60), grip = "flare", logo = "THUNDER", logoColor = Color3.fromRGB(255, 230, 90),
		glow = Color3.fromRGB(120, 190, 255), carbon = true },
	{ id = "phoenix", name = "불사조", price = 25000, speed = 6, spin = 6, control = 4,
		wood = Color3.fromRGB(70, 20, 14), ply = Color3.fromRGB(255, 170, 40), tape = Color3.fromRGB(255, 150, 30),
		front = Color3.fromRGB(236, 30, 30), back = Color3.fromRGB(230, 70, 160),
		handle = Color3.fromRGB(56, 16, 12), accent = Color3.fromRGB(255, 190, 60), grip = "anatomic", logo = "PHOENIX", logoColor = Color3.fromRGB(255, 220, 120),
		glow = Color3.fromRGB(255, 130, 40), carbon = true },
}
function Config.racket(id: string?): any
	for _, r in ipairs(Config.Rackets) do
		if r.id == id then
			return r
		end
	end
	return Config.Rackets[1]
end

-- 능력 + 라켓 → 실제 수치
function Config.player(stats: { [string]: number }, racketId: string?): { [string]: number }
	local r = Config.racket(racketId)
	local s = function(k: string): number
		return math.clamp(stats[k] or 0, 0, Config.STAT_MAX)
	end
	return {
		speedMul = 1 + 0.018 * s("power") + 0.03 * r.speed,
		spinMul = 1 + 0.025 * s("spin") + 0.04 * r.spin,
		err = math.max(0.15, 1.0 - 0.03 * s("acc") - 0.04 * r.control), -- 빗나가는 반지름 (칸)
		read = math.min(0.95, 0.02 * s("spin") + 0.025 * r.control), -- 회전 읽기 보탬
		walk = 10 + 0.3 * s("foot"),
		reach = 2.6 + 0.06 * s("foot"),
		serveSpin = 1 + 0.035 * s("serve") + 0.02 * r.spin,
		serveErr = math.max(0.1, 0.6 - 0.022 * s("serve") - 0.03 * r.control),
	}
end

------------------------------------------------------------------------
-- 경기
------------------------------------------------------------------------
Config.LOBBY_WALK = 13
Config.LOBBY_JUMP = 3.5 -- 원래 7.2
Config.POINTS_TO_WIN = 11
Config.SERVES_EACH = 2
Config.AI = {
	{ id = "easy", name = "쉬움", walk = 9, reach = 3.6, err = 1.0, miss = 0.18, shots = { "block", "drive", "cut" }, xp = 20, coins = 15 },
	{ id = "normal", name = "보통", walk = 11.5, reach = 4.0, err = 0.6, miss = 0.08, shots = { "drive", "block", "cut", "flick" }, xp = 35, coins = 30 },
	{ id = "hard", name = "어려움", walk = 14, reach = 4.4, err = 0.32, miss = 0.03, shots = { "drive", "drive", "smash", "cut", "flick", "block" }, xp = 60, coins = 60 },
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
