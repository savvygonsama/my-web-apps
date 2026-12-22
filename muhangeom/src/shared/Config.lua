-- 무한검: 휘두를수록 무기가 커진다. 막대기에서 시작해 행성을 가르는 검까지
local Config = {}

Config.VERSION = "0.1.0"

------------------------------------------------------------------------
-- 힘과 무기
------------------------------------------------------------------------
-- 힘 (P) 은 때린 만큼 쌓인다. 한 번 휘두를 때의 피해는 1 + P^DMG_POW (힘이 클수록 천천히 오른다)
Config.DMG_POW = 0.35
Config.SWING_CD = 0.4 -- 휘두르기 사이 (초)
Config.AUTO_CD = 0.45 -- 자동 휘두르기

function Config.damage(power: number): number
	return 1 + math.max(0, power) ^ Config.DMG_POW
end

-- 검 길이 (칸): 크기는 거의 그대로. 단계마다 조금만 길어진다 (커지는 대신 멋있어진다)
function Config.bladeLength(power: number): number
	return 3.6 + 0.22 * (Config.formIndex(power) - 1)
end

-- 닿는 거리: 단계가 오를수록 검기 (베는 기운) 가 멀리 뻗는다
function Config.reach(power: number): number
	return 8 + 2.5 * (Config.formIndex(power) - 1)
end

-- 무기 모습 (힘이 이만큼 넘으면 바뀐다). blade = 날 색, glow = 빛남, width = 날 너비 비율
Config.Forms = {
	{ at = 0, name = "나무 막대기", blade = Color3.fromRGB(120, 84, 52), mat = Enum.Material.Wood, width = 0.5, guard = false },
	{ at = 50, name = "목검", blade = Color3.fromRGB(176, 132, 84), mat = Enum.Material.WoodPlanks, width = 0.8, guard = true },
	{ at = 2e3, name = "철검", blade = Color3.fromRGB(190, 196, 204), mat = Enum.Material.Metal, width = 0.9, guard = true },
	{ at = 1e5, name = "강철 대검", blade = Color3.fromRGB(150, 160, 175), mat = Enum.Material.DiamondPlate, width = 1.4, guard = true },
	{ at = 5e6, name = "불꽃검", blade = Color3.fromRGB(255, 120, 40), mat = Enum.Material.Neon, width = 1.1, guard = true, glow = Color3.fromRGB(255, 90, 20) },
	{ at = 2e8, name = "뇌전검", blade = Color3.fromRGB(150, 200, 255), mat = Enum.Material.Neon, width = 1.0, guard = true, glow = Color3.fromRGB(120, 180, 255) },
	{ at = 1e10, name = "빙결검", blade = Color3.fromRGB(180, 240, 255), mat = Enum.Material.Glass, width = 1.3, guard = true, glow = Color3.fromRGB(160, 230, 255) },
	{ at = 5e11, name = "용린검", blade = Color3.fromRGB(60, 200, 120), mat = Enum.Material.Neon, width = 1.5, guard = true, glow = Color3.fromRGB(80, 255, 150) },
	{ at = 2e13, name = "성운검", blade = Color3.fromRGB(200, 120, 255), mat = Enum.Material.Neon, width = 1.4, guard = true, glow = Color3.fromRGB(220, 140, 255) },
	{ at = 1e15, name = "은하검", blade = Color3.fromRGB(255, 240, 200), mat = Enum.Material.Neon, width = 1.6, guard = true, glow = Color3.fromRGB(255, 255, 255) },
	{ at = 1e18, name = "무한검", blade = Color3.fromRGB(20, 20, 30), mat = Enum.Material.Neon, width = 1.8, guard = true, glow = Color3.fromRGB(255, 60, 90) },
}
function Config.formIndex(power: number): number
	local idx = 1
	for i, f in ipairs(Config.Forms) do
		if power >= f.at then
			idx = i
		end
	end
	return idx
end
-- 한 번에 같이 베는 수
function Config.cleave(power: number): number
	return 2 + Config.formIndex(power)
end

------------------------------------------------------------------------
-- 세계 (땅마다 들어가려면 힘이 이만큼 있어야 한다)
--   things: 부술 것 { name, hits, size (칸), shape, color, n (그 땅에 몇 개) }
--   hits: 그 땅에 막 들어온 힘으로 몇 번 때려야 부서지는지. 체력은 아래에서 계산한다
--   때린 만큼 힘을 준다
------------------------------------------------------------------------
Config.Zones = {
	{ id = "yard", name = "뒷마당", need = 0, ground = Color3.fromRGB(96, 160, 72), sky = Color3.fromRGB(150, 200, 255), size = 220,
		things = {
			{ name = "풀포기", hits = 3, size = 2, shape = "grass", color = Color3.fromRGB(70, 170, 60), n = 26 },
			{ name = "돌멩이", hits = 8, size = 2.5, shape = "rock", color = Color3.fromRGB(140, 140, 135), n = 18 },
			{ name = "나무 상자", hits = 20, size = 4, shape = "crate", color = Color3.fromRGB(160, 110, 60), n = 12 },
		} },
	{ id = "forest", name = "숲", need = 400, ground = Color3.fromRGB(60, 120, 50), sky = Color3.fromRGB(160, 210, 230), size = 300,
		things = {
			{ name = "덤불", hits = 3, size = 5, shape = "bush", color = Color3.fromRGB(50, 130, 50), n = 20 },
			{ name = "나무", hits = 8, size = 9, shape = "tree", color = Color3.fromRGB(40, 110, 45), n = 18 },
			{ name = "큰 바위", hits = 20, size = 8, shape = "rock", color = Color3.fromRGB(110, 110, 105), n = 10 },
		} },
	{ id = "village", name = "마을", need = 2e4, ground = Color3.fromRGB(170, 150, 110), sky = Color3.fromRGB(255, 210, 170), size = 400,
		things = {
			{ name = "수레", hits = 3, size = 9, shape = "crate", color = Color3.fromRGB(130, 90, 50), n = 16 },
			{ name = "초가집", hits = 8, size = 16, shape = "house", color = Color3.fromRGB(200, 170, 110), n = 12 },
			{ name = "망루", hits = 20, size = 20, shape = "tower", color = Color3.fromRGB(120, 100, 80), n = 6 },
		} },
	{ id = "castle", name = "성", need = 8e5, ground = Color3.fromRGB(120, 120, 125), sky = Color3.fromRGB(200, 200, 220), size = 520,
		things = {
			{ name = "성벽", hits = 3, size = 22, shape = "wall", color = Color3.fromRGB(150, 150, 150), n = 16 },
			{ name = "성탑", hits = 8, size = 34, shape = "tower", color = Color3.fromRGB(130, 130, 140), n = 10 },
			{ name = "왕궁", hits = 20, size = 44, shape = "house", color = Color3.fromRGB(180, 60, 60), n = 4 },
		} },
	{ id = "mountain", name = "산맥", need = 4e7, ground = Color3.fromRGB(100, 90, 80), sky = Color3.fromRGB(190, 210, 240), size = 700,
		things = {
			{ name = "언덕", hits = 3, size = 40, shape = "peak", color = Color3.fromRGB(90, 120, 70), n = 14 },
			{ name = "봉우리", hits = 8, size = 70, shape = "peak", color = Color3.fromRGB(120, 110, 100), n = 9 },
			{ name = "설산", hits = 20, size = 100, shape = "peak", color = Color3.fromRGB(235, 240, 250), n = 5 },
		} },
	{ id = "sky", name = "구름 위", need = 2e9, ground = Color3.fromRGB(235, 240, 255), sky = Color3.fromRGB(120, 170, 255), size = 900,
		things = {
			{ name = "구름 덩이", hits = 3, size = 60, shape = "cloud", color = Color3.fromRGB(250, 250, 255), n = 14 },
			{ name = "하늘 섬", hits = 8, size = 100, shape = "rock", color = Color3.fromRGB(120, 160, 90), n = 8 },
			{ name = "천공성", hits = 20, size = 140, shape = "tower", color = Color3.fromRGB(240, 220, 150), n = 4 },
		} },
	{ id = "space", name = "우주", need = 1.5e11, ground = Color3.fromRGB(40, 40, 60), sky = Color3.fromRGB(8, 8, 20), size = 1200, dark = true,
		things = {
			{ name = "소행성", hits = 3, size = 90, shape = "rock", color = Color3.fromRGB(110, 100, 95), n = 14 },
			{ name = "달", hits = 8, size = 180, shape = "planet", color = Color3.fromRGB(200, 200, 195), n = 6 },
			{ name = "붉은 행성", hits = 20, size = 260, shape = "planet", color = Color3.fromRGB(200, 90, 60), n = 3 },
		} },
	{ id = "galaxy", name = "은하 중심", need = 1e13, ground = Color3.fromRGB(30, 20, 50), sky = Color3.fromRGB(10, 0, 25), size = 1600, dark = true,
		things = {
			{ name = "가스 행성", hits = 3, size = 320, shape = "planet", color = Color3.fromRGB(220, 170, 110), n = 6 },
			{ name = "별", hits = 8, size = 420, shape = "star", color = Color3.fromRGB(255, 230, 140), n = 4 },
			{ name = "블랙홀", hits = 20, size = 500, shape = "hole", color = Color3.fromRGB(10, 5, 20), n = 2 },
		} },
}
for _, z in ipairs(Config.Zones) do
	local base = Config.damage(z.need)
	for _, t in ipairs(z.things) do
		t.hp = math.max(1, math.floor(base * t.hits))
	end
end
Config.RESPAWN = 6 -- 부순 것이 다시 생기는 시간 (초)
Config.ZONE_GAP = 120 -- 땅 사이 다리 길이

------------------------------------------------------------------------
-- 환생: 힘과 땅을 처음으로 돌리고, 얻는 힘 배율이 영구로 오른다
------------------------------------------------------------------------
Config.REBIRTH_BASE = 1e5
Config.REBIRTH_GROW = 4
function Config.rebirthNeed(rebirths: number): number
	return Config.REBIRTH_BASE * Config.REBIRTH_GROW ^ rebirths
end
function Config.rebirthMult(rebirths: number): number
	return 2 ^ rebirths
end
Config.AUTO_FREE_REBIRTH = 5 -- 환생 다섯 번이면 자동 휘두르기가 공짜로 열린다

------------------------------------------------------------------------
-- 로벅스 (번호는 크리에이터 허브에서 만든 뒤 넣는다. 0이면 '준비 중')
------------------------------------------------------------------------
Config.Passes = {
	{ id = "power2x", gamepass = 0, price = 199, name = "힘 두 배", desc = "얻는 힘이 영원히 두 배" },
	{ id = "auto", gamepass = 0, price = 149, name = "자동 휘두르기", desc = "가만히 있어도 알아서 휘두른다" },
}

------------------------------------------------------------------------
-- 숫자 (만 · 억 · 조 · 경 · 해 ...)
------------------------------------------------------------------------
local UNITS = { "", "만", "억", "조", "경", "해", "자", "양", "구", "간", "정", "재", "극" }
function Config.fmt(n: number): string
	n = math.floor(n)
	if n < 1e4 then
		return tostring(n)
	end
	local k = math.floor(math.log10(n) / 4)
	k = math.min(k, #UNITS - 1)
	local v = n / 10 ^ (4 * k)
	local s = v >= 100 and string.format("%d", math.floor(v)) or string.format("%.1f", math.floor(v * 10) / 10)
	return s .. UNITS[k + 1]
end

return Config
