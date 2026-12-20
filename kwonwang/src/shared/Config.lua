-- 권왕(拳王): 맨손의 강호. 서버와 화면이 함께 쓰는 설정
local Config = {}

Config.GAME_TITLE = "권왕"
Config.VERSION = "3.102.50" -- 화면 오른쪽 아래 구석에 작게 보인다 (게시한 판이 맞는지 확인용)
-- 스튜디오와 게임 주인은 테스트 계정 (기록 저장 안 함, 테스트 창).
-- 공개판(public.project.json)으로 만들면 ReplicatedStorage.KwonBuild가 들어가 테스트가 모두 꺼진다
local buildMod = script.Parent and script.Parent:FindFirstChild("KwonBuild")
local okBuild, build = pcall(function()
	return buildMod and require(buildMod :: any) or nil
end)
Config.PUBLIC = okBuild and type(build) == "table" and build.public == true
Config.TEST_MODE = not Config.PUBLIC
-- 3.70판: 게임을 만든 계정 · 스튜디오에 게임패스를 저절로 켤까 (로블록스는 만든 사람을 모든 게임패스의 주인으로 친다). false = 처음 하는 사람처럼
Config.CREATOR_GETS_PASSES = false
-- 3.3판: 배틀그라운드 (따로 게시하는 PvP 세계). battleground.project.json으로 만들면 ReplicatedStorage.KwonBattle이 들어간다
local battleMod = script.Parent and script.Parent:FindFirstChild("KwonBattle")
Config.BATTLE_MODE = battleMod ~= nil

------------------------------------------------------------------------
-- 싸움의 기본 규칙
-- 흘리기: 막기(F)를 누른 직후 짧은 순간에 맞으면 피해 없이 흘려 내고 상대 균형이 무너진다
-- 균형: 막히거나 흘려질 때 차오른다. 꽉 차면 파훼(자세 무너짐) → 큰 피해가 들어간다
-- 격돌: 서로 같은 순간에 치면 주먹이 부딪혀 둘 다 튕겨 난다
------------------------------------------------------------------------
Config.DEFLECT_WINDOW = 0.2 -- 흘리기 판정 (초)
Config.BLOCK_DAMAGE = 0.15 -- 막으면 받는 피해 비율
Config.BOSS_HIT_CAP = 0.3 -- 3.98판: 보스 한 방은 내 최대 체력의 30% 까지 (적어도 네 대는 버틴다)
Config.BLOCK_POSTURE = 1.0 -- 막을 때 내 균형에 쌓이는 비율
Config.DEFLECT_POSTURE = 1.3 -- 흘려질 때 공격한 쪽 균형에 쌓이는 비율
Config.DEFLECT_STAGGER = 0.45 -- 흘려진 쪽이 휘청이는 시간
Config.POSTURE_MAX = 100
Config.POSTURE_REGEN = 20 -- 1초에 회복 (마지막으로 맞고 1.2초 뒤부터)
Config.POSTURE_REGEN_DELAY = 1.2
Config.BREAK_STUN = 1.6 -- 파훼되면 움직이지 못하는 시간
Config.BROKEN_MULT = 1.6 -- 파훼된 상대에게 들어가는 피해 배율
Config.CLASH_WINDOW = 0.12 -- 서로 이 시간 안에 치면 격돌
Config.HIT_TOLERANCE = 4.5 -- 화면 판정을 서버가 믿어 주는 거리 여유
Config.SKILL_CANCEL = 0.45 -- 3.99.11판: 연타 동작을 이만큼 지나면 기술로 끊는다
Config.ACT_SLACK = 0.12 -- 3.99.11판: 서버가 받아 주는 입력의 이른 여유 (초)
Config.COMBO_WINDOW = 0.6 -- 연타가 이어지는 시간
Config.CHI_MAX = 100
Config.CHI_REGEN = 5 -- 1초에 (3.68판: 2.5 → 5. 기술 둘 (E 20 · R 25) 을 대기 시간마다 쓰면 내공이 금방 바닥났다)
Config.CHI_HIT_MIN = 2
-- 3.86판: 내공은 피해 숫자가 아니라 그 동작의 기본 위력 (hit.dmg) 과 체력 비율로 찬다.
-- 예전엔 '준 피해 × 0.5' 라 후반 (한 대에 수천) 엔 한 대에 가득 찼다. 연타 한 대 약 4, 강타 약 10 · 오의의 맞힘은 내공을 채우지 않는다
Config.CHI_HIT = { per = 0.4, max = 12, skill = 0.5 }
Config.CHI_HURT = { full = 60, max = 15 } -- 최대 체력만큼 맞으면 60 (한 대에 15까지) -- 3.68판: 맞힐 때마다 적어도 이만큼 (초반에는 피해가 작아 거의 차지 않았다)
Config.CHI_ON_HIT = 0.5 -- 준 피해 1당
Config.CHI_ON_HURT = 0.3 -- 받은 피해 1당
Config.CHI_ON_DEFLECT = 12
Config.ENEMY_DEFLECT_MUL = 0.5 -- 3.82판: 적이 흘리는 틈 (막기를 잡은 직후) 은 사람의 절반

-- 이동과 경공
Config.WALK_SPEED = 22
Config.DASH_SPEED = 85
-- 빠를수록 대시가 멀리 간다 (걸음 빠르기 비율만큼, 최대 1.7배)
Config.DASH_SPEED_MAX = 1.7
-- 강타(Z)는 쉬지 않고 연달아 쓸 수 없다
Config.HEAVY_CD = 1.4
-- 오의(G)는 모두 이만큼 더 세다
Config.ULT_MULT = 1.0 -- 3.24.2판: 1.4 → 1.0 (오의 피해가 너무 높았다: 한 방이 연타 수십 대와 맞먹었다)
-- 사람이 받는 균형 피해 비율 (쉽게 무너지지 않게)
Config.PLAYER_POSTURE_TAKEN = 0.6
Config.DASH_TIME = 0.18
Config.DASH_IFRAMES = 0.22
Config.DASH_CD = 0.55
Config.DOUBLE_JUMP = 58 -- 공중에서 한 번 더 뛰는 힘
Config.RESPAWN_TIME = 4
Config.COMBAT_TAG = 6 -- 싸운 뒤 이 시간 동안은 '전투 중'
-- 자연 회복: 마지막으로 맞고 이만큼 지나면 1초에 최대 체력의 몇 %씩 (마을·사부 자리 같은 안전 지대에선 더 빨리)
-- 3.102.50판: 내 체력이 너무 빨리 찼다. 싸우는 중 (때려도 · 맞아도 '전투 중' 6초) 에는 차지 않고, 그 뒤로도 천천히
Config.REGEN_DELAY = 8 -- 마지막으로 맞은 뒤 이만큼 지나야 체력이 차오른다 (6 → 8)
Config.REGEN_RATE = 0.015 -- 초당 최대 체력의 1.5% (2.5% → 1.5%: 다 차는 데 40초 → 67초)
Config.REGEN_SAFE_RATE = 0.06 -- 마을 같은 안전한 곳 (8% → 6%)

------------------------------------------------------------------------
-- 수련 능력치 4종. 효과는 로그로 완만하게 오른다 (수련 반, 실력 반)
-- 배율 = 1 + 0.3 × ln(1 + 능력치 ÷ 15)  →  100이면 ×1.61, 1000이면 ×2.26, 10000이면 ×2.95
-- 여기에 경지 배율(경지마다 +15%)이 곱해진다
------------------------------------------------------------------------
Config.Stats = {
	{ id = "str", name = "근골", icon = "💪", desc = "주는 피해" },
	{ id = "vit", name = "체력", icon = "❤", desc = "최대 체력" },
	{ id = "agi", name = "경공", icon = "🍃", desc = "이동 속도와 대시" },
	{ id = "chi", name = "내공", icon = "🌀", desc = "내공 회복과 기술 위력" },
}

-- 2.0판: 능력치 숫자를 줄였다 (천외천 5억 → 50만). 세기는 그대로 두려고 효과는 예전 숫자로 되돌려 셈한다 (Config.statEquiv)
function Config.statMult(x: number): number
	return 1 + 0.3 * math.log(1 + Config.statEquiv(math.max(0, x)) / 15)
end

function Config.maxHp(vit: number): number
	return math.floor(100 * Config.statMult(vit))
end

-- 내공 그릇: 내공 능력치와 경지가 오를수록 커진다 (100 → 최대 500). 오의는 늘 100을 쓴다
function Config.chiMax(chi: number, realm: number): number
	return math.min(500, 100 + math.floor(40 * math.log(1 + Config.statEquiv(math.max(0, chi)) / 60)) + 8 * (realm - 1))
end

function Config.walkSpeed(agi: number): number
	return Config.WALK_SPEED * (0.85 + 0.15 * Config.statMult(agi))
end

-- 경지: 능력치 합으로 정해진다 (베타 8: 오르는 데 수련이 1.5배 든다). 경지가 오를 때마다 피해·체력 +15% (경지 배율), 수련 효과 +25%
-- 삼류·일류·특급·사경에 이르면 그 경지의 새 수련이 열린다
Config.Realms = {
	{ name = "삼류", need = 0, color = Color3.fromRGB(200, 200, 200) },
	{ name = "이류", need = 150, color = Color3.fromRGB(150, 220, 150) },
	{ name = "일류", need = 600, color = Color3.fromRGB(110, 190, 255) },
	{ name = "특급", need = 1500, color = Color3.fromRGB(90, 230, 200) },
	{ name = "절정", need = 5000, color = Color3.fromRGB(190, 130, 255) },
	{ name = "초절정", need = 10000, color = Color3.fromRGB(255, 190, 70) },
	{ name = "화경", need = 20000, color = Color3.fromRGB(255, 110, 80) },
	{ name = "현경", need = 36000, color = Color3.fromRGB(120, 255, 230) },
	{ name = "사경", need = 60000, color = Color3.fromRGB(255, 80, 120) },
	-- 2.2판: 문턱은 다시 예전 (1.9판) 숫자 그대로. 대신 적이 주는 능력치를 줄였다
	{ name = "생사경", need = 218000, color = Color3.fromRGB(255, 255, 255) },
	{ name = "신화경", need = 791000, color = Color3.fromRGB(255, 220, 120) },
	{ name = "천인합일", need = 2874000, color = Color3.fromRGB(160, 220, 255) },
	{ name = "무극", need = 10438000, color = Color3.fromRGB(255, 150, 255) },
	-- 무극 너머 (허공 균열의 적과 천마를 상대하려면)
	{ name = "반선", need = 37908000, color = Color3.fromRGB(200, 255, 255) },
	{ name = "등선", need = 137674000, color = Color3.fromRGB(255, 240, 200) },
	{ name = "천외천", need = 500000000, color = Color3.fromRGB(255, 255, 160) },
	-- 1.9판: 천외천 너머. 환생해야 하나씩 열린다 (환생 한 번에 한 경지)
	{ name = "혼원경", need = 2500000000, color = Color3.fromRGB(255, 120, 200), rebirth = 1 },
	{ name = "무량경", need = 12500000000, color = Color3.fromRGB(130, 255, 170), rebirth = 2 },
	{ name = "태허경", need = 62500000000, color = Color3.fromRGB(150, 170, 255), rebirth = 3 },
	{ name = "권왕", need = 312500000000, color = Color3.fromRGB(255, 70, 70), rebirth = 4 },
	-- 3.21판: 환생 둘 더 (지옥으로 가는 길). 환생 한 번에 한 경지
	{ name = "대라경", need = 1562500000000, color = Color3.fromRGB(190, 110, 255), rebirth = 5 },
	{ name = "허무경", need = 7812500000000, color = Color3.fromRGB(235, 40, 60), rebirth = 6 },
	-- 3.99.57판: 칠환 · 팔환에도 경지가 하나씩 열린다 (예전엔 허무경에서 멈춰 칠환 · 팔환의 능력치 조건이 같았다)
	{ name = "적멸경", need = 39062500000000, color = Color3.fromRGB(150, 110, 220), rebirth = 7 },
	{ name = "열반경", need = 195312500000000, color = Color3.fromRGB(255, 235, 180), rebirth = 8 },
}
-- 예전 (1.9판까지) 문턱. 능력치의 효과는 이 숫자로 되돌려 셈한다 (경지마다 세기가 예전과 같게)
local OLD_NEED = { 0, 150, 600, 2000, 5000, 10000, 20000, 36000, 60000, 218000, 791000, 2874000, 10438000, 37908000, 137674000, 500000000, 2500000000, 12500000000, 62500000000, 312500000000, 1562500000000, 7812500000000 }
-- 2.0판의 문턱 (2.0판 기록을 2.1판 숫자로 옮길 때 쓴다)
local V2_NEED = { 0, 150, 600, 2000, 5000, 10000, 20000, 36000, 60000, 90000, 130000, 180000, 240000, 310000, 400000, 500000, 650000, 850000, 1100000, 1500000 }
-- 능력치 합 total(문턱표 N의 숫자)을 예전 숫자로 (문턱 사이는 로그로 잇는다)
local function toOldBy(N: { number }, total: number): number
	if total <= N[9] then
		return total -- 사경까지는 그대로
	end
	for i = 9, #N - 1 do
		local a, b = N[i], N[i + 1]
		if total <= b then
			local t = (total - a) / (b - a)
			return math.exp(math.log(OLD_NEED[i]) + (math.log(OLD_NEED[i + 1]) - math.log(OLD_NEED[i])) * t)
		end
	end
	-- 권왕 너머: 마지막 마디의 기울기로 늘린다
	local n = #N
	local slope = (math.log(OLD_NEED[n]) - math.log(OLD_NEED[n - 1])) / (N[n] - N[n - 1])
	return math.exp(math.log(OLD_NEED[n]) + slope * (total - N[n]))
end
-- 2.1판의 문턱
local V21_NEED = { 0, 150, 600, 2000, 5000, 10000, 20000, 36000, 60000, 170000, 500000, 1450000, 4200000, 12000000, 35000000, 100000000, 180000000, 320000000, 560000000, 1000000000 }
-- 2.2판: 문턱이 예전 숫자로 돌아와 능력치 숫자가 곧 그 효과다
function Config.statEquiv(x: number): number
	return x
end
-- 2.0판 (ver 2) · 2.1판 (ver 3) 기록의 능력치 하나를 지금 (예전과 같은) 숫자로 (세기는 그대로)
function Config.statFromVer(ver: number, x: number): number
	local N = ver == 2 and V2_NEED or V21_NEED
	return math.floor(toOldBy(N, math.max(0, x) * 4) / 4 + 0.5)
end
-- 경지 배율은 겹으로 쌓인다: 사경까지 경지마다 ×1.22, 그 위로는 ×1.38씩 (후반일수록 크게 뛴다)
-- (일류 ×1.5, 절정 ×2.2, 사경 ×4.9, 무극 ×18.6, 천외천 ×46)
function Config.realmPower(idx: number): number
	return 1.22 ^ (math.min(idx, 9) - 1) * 1.38 ^ math.max(0, idx - 9)
end
-- 2.4.1판: 주는 피해의 경지 배율. 천외천까지는 위와 같고 환생으로 열린 경지는 피해가 경지마다 ×1.08만 (체력은 그대로 ×1.38씩)
-- 2.8판: 체력의 경지 배율은 피해보다 완만하게 (경지 배율의 0.75제곱). 후반에 적이 스무 대를 때려야 쓰러질 만큼 단단했다
-- 3.24판: 경지에 따른 공격은 덜 가파르게, 체력은 더 가파르게 (공격 ^1 → ^0.9, 체력 ^0.75 → ^0.85: 곱은 그대로라 전투력은 같고 후반 주먹이 한 방에 너무 세지 않게)
Config.REALM_DMG_EXP = 0.9
Config.REALM_HP_EXP = 0.85
function Config.realmHp(idx: number): number
	return Config.realmPower(idx) ^ Config.REALM_HP_EXP
end
function Config.realmDmg(idx: number): number
	return Config.realmPower(math.min(idx, 16)) ^ Config.REALM_DMG_EXP * 1.1 ^ math.max(0, idx - 16)
end
-- 1.8판: 후반 경지의 공격력 (피해에만 곱한다). 능력치가 로그로 자라 후반에 주먹이 너무 가벼웠다
-- 생사경 ×1.5 · 신화경 ×2.2 · 천인합일 ×3 · 무극 ×4 · 반선 ×5.5 · 등선 ×7 · 천외천 ×9
-- (1.9판: 혼원경 ×11 · 무량경 ×13.5 · 태허경 ×16.5 · 권왕 ×20)
-- 2.4.1판: 후반 공격력 배율을 아주 작게 (공격력 자체가 너무 세서 다 한 방이었다). 2.5판: 아주 조금 올렸다 (약 +10%)
-- 생사경 ×1.2 · 무극 ×1.6 · 천외천 ×2.2, 그 너머는 더 오르지 않는다
Config.LATE_ATK = { [10] = 1.2, [11] = 1.3, [12] = 1.45, [13] = 1.6, [14] = 1.75, [15] = 1.95, [16] = 2.2, [17] = 2.2, [18] = 2.2, [19] = 2.2, [20] = 2.2 }
function Config.lateAtk(idx: number): number
	return Config.LATE_ATK[idx] or (idx > 20 and 2.2 or 1)
end

-- cap: 오를 수 있는 가장 높은 경지 (환생으로 열린 만큼). 없으면 끝까지
function Config.realmOf(total: number, cap: number?): (number, any)
	local idx = 1
	for i, r in ipairs(Config.Realms) do
		if total >= r.need and i <= (cap or #Config.Realms) then
			idx = i
		end
	end
	return idx, Config.Realms[idx]
end

------------------------------------------------------------------------
-- 1.9판: 환생. 열린 가장 높은 경지(처음엔 천외천)에 오르면 환생할 수 있다
-- 능력치를 모두 내려놓고 삼류로 돌아간다. 권법·숙련·깨달음·심법·탈것·은자·관문 기록은 그대로 남는다
-- 환생할 때마다: 체력 영구 +25% · 주는 피해 +10% (2.4.1판), 적을 쓰러뜨려 얻는 능력치·수련 배수 +1 (2.1판), 천외천 너머의 경지가 하나 열린다
------------------------------------------------------------------------
Config.REBIRTH = {
	max = 8, -- 3.21판: 4 → 6 (오환 · 육환). 3.99.43판: 6 → 8 (칠환 · 팔환: 천겁의 길을 넘어야 한다)
	base = 16, -- 환생 전 끝 경지 (천외천)
	power = 0.25,
	gain = 1, -- 2.1판: 환생 한 번마다 얻는 능력치 배수 +1 (×2 · ×3 · ×4 · ×5)
	coins = 1000000, -- 환생할 때 받는 은자 (횟수만큼)
	-- 3.99.18판: 환생하면 삼류부터가 아니라 이 경지에서 다시 시작한다 (n번째 환생 → startRealm[n]). 낮은 경지를 다시 오르는 건 지루했다
	startRealm = { 5, 7, 9, 10, 11, 12, 12, 12 }, -- 절정 · 화경 · 사경 · 생사경 · 신화경 · 천인합일 (칠환 · 팔환도 천인합일)
	names = { "일환", "이환", "삼환", "사환", "오환", "육환", "칠환", "팔환" },
	colors = { Color3.fromRGB(255, 120, 200), Color3.fromRGB(130, 255, 170), Color3.fromRGB(150, 170, 255), Color3.fromRGB(255, 70, 70), Color3.fromRGB(190, 110, 255), Color3.fromRGB(235, 40, 60), Color3.fromRGB(255, 215, 90), Color3.fromRGB(240, 240, 255) },
	-- 3.99.43판: 칠환 · 팔환은 천겁의 길을 이만큼 넘어야 한다 (n번째 환생 → 겁 수)
	geopReq = { [7] = 20, [8] = 40 },
}
function Config.realmCap(rebirth: number): number
	return math.min(#Config.Realms, Config.REBIRTH.base + math.clamp(rebirth, 0, Config.REBIRTH.max))
end
-- 환생 배율: 피해·체력 (겹치지 않고 더한다)
function Config.rebirthPower(rebirth: number): number
	return 1 + Config.REBIRTH.power * rebirth
end
-- 2.4.1판: 환생의 피해 배율은 작게 (한 번에 +10%). 체력은 rebirthPower (+25%)
function Config.rebirthDmg(rebirth: number): number
	return 1 + 0.1 * rebirth
end
function Config.rebirthGain(rebirth: number): number
	return 1 + Config.REBIRTH.gain * rebirth
end

------------------------------------------------------------------------
-- 2.9판: 환생 공덕과 윤회의 시련
-- 환생 한 번에 공덕 둘, 윤회의 시련 하나를 넘을 때마다 공덕 하나 (모두 열둘). 공덕으로 특전을 한 단계씩 산다 (특전마다 세 단계)
-- 특전은 모두 합쳐 스물한 단계라 다 살 수는 없다. 되돌리기는 은자 없이 언제든 (싸우는 중만 빼고)
------------------------------------------------------------------------
Config.PERKS = {
	{ id = "hp", icon = "🛡", name = "금강불괴", desc = "체력", per = 0.08 },
	{ id = "dmg", icon = "👊", name = "파천력", desc = "주는 피해", per = 0.06 },
	{ id = "gain", icon = "🌀", name = "흡성", desc = "얻는 능력치 (처치·수련 모두)", per = 0.1 },
	{ id = "train", icon = "🧘", name = "심공", desc = "수련으로 얻는 능력치 (흡성에 더해)", per = 0.2 },
	{ id = "coin", icon = "💰", name = "재물운", desc = "적이 떨구는 은자", per = 0.15 },
	{ id = "mastery", icon = "📈", name = "오성", desc = "권법 숙련", per = 0.2 },
	{ id = "spd", icon = "💨", name = "질풍", desc = "걷는 빠르기", per = 0.04 },
}
Config.PERK_BY_ID = {}
for _, pk in ipairs(Config.PERKS) do
	Config.PERK_BY_ID[pk.id] = pk
end
Config.PERK_MAX = 3
Config.PERK_PER_REBIRTH = 2
function Config.perkPoints(rebirth: number, samsara: number): number
	return rebirth * Config.PERK_PER_REBIRTH + samsara
end
function Config.perkMult(perks: { [string]: number }?, id: string): number
	local pk = Config.PERK_BY_ID[id]
	return 1 + (pk and pk.per or 0) * ((perks and perks[id]) or 0)
end

-- 윤회의 시련: n번째 환생 뒤 생사경에 다시 오르면 n번째 시련이 열린다. 전생의 그림자는 지금 내 힘보다 조금 세다
-- 3.99.9판: 허무경 너머 ★ (환생을 모두 마치고 허무경에 오른 뒤에도 끝없이). 능력치 합이 허무경의 growth 배가 될 때마다 별 하나,
-- 별마다 피해 · 체력 +3% (더한다)
Config.STAR = { growth = 1.2, dmg = 0.03, hp = 0.03, fromRebirth = 6 } -- 3.99.43판: 별은 육환부터 (환생이 여덟으로 늘어도)
Config.SAMSARA = {
	realm = 10, -- 생사경
	power = { 1.15, 1.25, 1.35, 1.5, 1.65, 1.8, 2.0, 2.2 },
	hp = { 4, 5, 6, 8, 10, 12, 15, 18 },
	time = 180,
	cooldown = 20,
	gems = { 80, 150, 250, 400, 600, 900, 1300, 1800 },
	scrolls = { 5, 8, 12, 20, 28, 40, 55, 75 },
	coins = { 2000000, 5000000, 12000000, 30000000, 60000000, 120000000, 250000000, 500000000 },
	lines = {
		"다시 삼류부터다. 앞을 막는 건 지난 삶의 네 그림자다. 넘어서라.",
		"두 번째 그림자. 지난번보다 조금 더 단단하다.",
		"세 번째 삶의 그림자는 네 버릇을 모두 안다. 버릇을 버려라.",
		"네 번째 그림자다. 이걸 넘으면 권왕 자리가 코앞이다.",
		"다섯 번째 그림자. 이쯤 되면 그림자도 끈질기다. 오래 버틸 각오를 해라.",
		"여섯 번째 그림자. 이것을 넘으면 첫 윤회가 끝난다. 그다음은 천겁의 길이다.",
		"일곱 번째 그림자. 천겁을 지나온 몸의 그림자다. 겁의 무게까지 짊어지고 있다.",
		"마지막 그림자. 팔환의 끝이다. 이것을 넘으면 더 넘을 그림자가 없다.",
	},
}

------------------------------------------------------------------------
-- 2.0판: 적을 쓰러뜨리면 능력치가 오른다. 얻는 양은 그 적의 전투력만으로 정해진다 (내 경지·필요 마릿수와 상관없다)
-- 그 경지 적이면 앞 경지는 열다섯 마리 남짓, 천외천은 백육십 마리 남짓에 다음 경지 (보스 ×3, 정예 ×1.5)
------------------------------------------------------------------------
-- overCap (2.7.4판): 나보다 센 적을 쓰러뜨려도 능력치는 내 전투력과 같은 적의 이 배수까지만 (보스·정예 배수는 그 위에 곱한다)
Config.KILL_GAIN = { boss = 3, elite = 1.5, tower = 0.5, overCap = 1.5 } -- 3.2.2판: overCap 2 → 1.5, 잣대는 내 경지의 기준 적 (shareGain)
Config.BOSS_TUNE = { -- 3.99판: [보스 id] = { 체력 배율, 피해 배율 }. 가상 플레이어 (bot.luau) 가 그 장에 이를 때의 몸으로 맞췄다: 싸움 18 + 1.2 × 경지 초 (6초에 한 대 맞아도 버틸 만큼까지), 네 대 남짓 버틴다
	heukho = { 0.53, 0.62 }, hyeolrang = { 0.64, 0.58 }, bingma = { 0.83, 1.09 }, hyeolma = { 0.49, 0.39 }, cheonma = { 2.00, 1.54 },
	yeomje = { 2.00, 1.44 }, sawang = { 2.00, 0.66 }, cheonmun = { 0.79, 0.35 }, noeje = { 0.40, 0.49 }, cheonjon = { 0.35, 0.35 },
	hwangsa = { 0.57, 0.38 }, dongguckgun = { 0.69, 0.47 }, bukmyeongje = { 0.45, 0.76 }, seoyeoksawang = { 0.93, 0.35 }, bingje = { 0.48, 0.37 },
	pokryong = { 0.57, 0.35 }, geukgwang = { 0.56, 0.35 }, seonhak = { 0.36, 0.35 }, jukwang = { 0.36, 0.35 }, yeombong = { 0.46, 0.35 },
	wolyeong = { 0.58, 0.35 }, doseon = { 0.55, 0.35 }, geumgang = { 0.38, 0.35 }, biryong = { 0.49, 0.35 }, yuriwang = { 0.48, 0.35 },
	cheonroeok = { 0.38, 0.35 }, unryongwang = { 0.40, 0.35 }, sinsunwang = { 0.38, 0.41 }, bisangwang = { 0.36, 0.37 }, talui = { 0.51, 0.38 },
	hwatang = { 0.39, 0.35 }, dosan = { 0.45, 0.35 }, agwiwang = { 0.35, 0.35 }, yeomra = { 0.73, 0.35 }, dokssawang = { 0.73, 0.35 },
	balseolwang = { 0.61, 0.35 }, mugunwang = { 0.46, 0.35 }, hyeolwang = { 0.46, 0.35 }, hanbingwang = { 0.39, 0.35 }, cheolhwanwang = { 0.35, 0.35 },
}
-- 3.102.22판: 보스 은자 손질 [보스 id] = 배율. 뒤 보스가 앞 보스보다 은자를 적게 주던 곳을 메웠다 (체력이 클수록 더 주게)
Config.BOSS_COIN = {
	bingma = 1.7, seokwang = 1.3, gyunwang = 1.3, dason = 1.4, hwangsa = 1.2,
	bingje = 1.6, pokryong = 1.6, seonhak = 1.6, jukwang = 1.55, geumgang = 1.5, sinsunwang = 1.15, bisangwang = 1.15,
	yeomra = 1.3, dokssawang = 1.3, balseolwang = 1.2, cheolhwanwang = 1.8,
}
-- 3.102.23판: 보스 경험치 (숙련) 손질 [보스 id] = 배율. 세상 끝 땅 보스가 이웃보다 3~4배 주고, 지옥 첫 보스가 천상 끝보다 덜 줬다
Config.BOSS_XP = {
	hwangsa = 0.25, seoyeoksawang = 0.4, dongguckgun = 0.42, mumyeong = 0.7, bukmyeongje = 2.2,
	talui = 1.4, dokssawang = 1.2,
}
Config.KILL_STAT_MULT = 0.7 -- 3.99.1판: 적을 쓰러뜨려 얻는 능력치 ×0.7 (싸움이 수련보다 너무 많이 주었다)
Config.BOSS_STAT_MOBS = 3 -- 3.99판: 후반이 아닌 보스 한 마리의 능력치 몫 (그 땅 졸병 세 마리. 보스는 은자 · 두루마리 쪽)
Config.LATE_BOSS_KILLS = 15 -- 2.7.2판: 후반 보스 하나의 능력치 몫은 그 땅 졸병 열다섯 마리까지 (전엔 표 끝에 걸려 모두 6억 3천만)
-- { 적 전투력, 얻는 능력치 합 } (사이는 로그로 잇는다)
-- 2.2판: 문턱은 예전 숫자, 적이 주는 양은 2.0판 비율의 2/3 (경지 하나에 처치 수 1.5배: 앞 경지 스무 마리 남짓 · 천외천 이백오십 마리 남짓)
-- 환생으로 열리는 경지의 적은 그 환생 배수만큼 덜 준다 (환생 배수는 다시 오르는 앞 경지를 빠르게 하는 몫)
-- 3.2.6판: 초반 적이 너무 적게 줬다 (특급~현경은 경지 하나에 그 경지 적 80~130마리). 삼류~사경을 올려
-- 삼류 10 · 이류 15 · 일류 16 · 특급 25 · 절정 26 · 초절정 31 · 화경 36 · 현경 39 · 사경 88마리 남짓. 생사경부터는 그대로
-- 3.77판: 현경 31 → 사경 70 → 생사경 127 로 갑자기 뛰었다. 사경 · 생사경 적이 주는 양을 올려 31 → 50 → 85 → 139 로 고르게
local GAIN_TABLE: { { number } } = {
	{ 100, 15 }, { 168, 30 }, { 256, 55 }, { 374, 140 }, { 516, 190 }, { 686, 320 }, { 905, 450 }, { 1174, 620 }, { 1508, 2520 }, { 2343, 5380 },
	{ 3595, 12000 }, { 5460, 40000 }, { 8223, 130000 }, { 12298, 470000 }, { 18283, 1600000 }, { 27041, 8000000 }, { 40433, 19000000 }, { 60098, 63000000 }, { 88871, 210000000 }, { 130833, 210000000 },
}
-- 그 경지 적의 전투력 (경지 번호로 위 표를 읽는다)
function Config.realmRefPower(idx: number): number
	return GAIN_TABLE[math.clamp(idx, 1, #GAIN_TABLE)][1]
end
-- 3.24.3판 적 밸런스: 내 쪽을 바꾼 만큼 (경지의 공격 지수 ↓ · 체력 지수 ↑, 체력 쪽 이동 ×1.2) 적도 따라간다.
-- 내 공격이 줄었으니 적 체력도 그만큼, 내 체력이 늘었으니 적 피해도 그만큼 (곱은 같아 전투력 숫자는 그대로, 싸움 길이도 그대로)
function Config.enemyShift(power: number): (number, number)
	local idx = 1
	for i = 1, #GAIN_TABLE do
		if power >= GAIN_TABLE[i][1] then
			idx = i
		end
	end
	local P1 = Config.realmPower(math.min(idx, 16))
	local P2 = Config.realmPower(idx)
	local S = Config.PLAYER_HP_SHIFT or 1
	local fd = (P1 ^ Config.REALM_DMG_EXP / P1) / S
	local fh = (P2 ^ Config.REALM_HP_EXP / P2 ^ 0.75) * S
	return math.clamp(fd, 0.3, 1), math.clamp(fh, 1, 4)
end
function Config.killGain(power: number): number
	local p = math.max(1, power)
	local first, last = GAIN_TABLE[1], GAIN_TABLE[#GAIN_TABLE]
	if p <= first[1] then
		return math.max(1, first[2] * p / first[1])
	end
	if p >= last[1] then
		return last[2]
	end
	for i = 1, #GAIN_TABLE - 1 do
		local a, b = GAIN_TABLE[i], GAIN_TABLE[i + 1]
		if p <= b[1] then
			local t = math.log(p / a[1]) / math.log(b[1] / a[1])
			return math.exp(math.log(a[2]) + (math.log(b[2]) - math.log(a[2])) * t)
		end
	end
	return last[2]
end

------------------------------------------------------------------------
-- 수련 4종 (월드 곳곳). 화면의 박자 맞추기: 완벽 2배, 좋음 1배, 놓침 0
------------------------------------------------------------------------
Config.Training = {
	-- 3.3판: 수련마다 한 번에 오르는 양이 1~24로 들쭉날쭉했다. 이제 단계마다 거의 같다 (삼류 넷 · 일류·특급 다섯 · 상급 여섯 · 천상 여섯),
	-- 박자가 빠른 수련은 그만큼 조금 덜 (1분에 오르는 양이 고르게). 새 수련은 능력치 섞임이 다를 뿐 크게 앞서지 않는다
	rock = { name = "바위 들기", stat = "str", gains = { str = 3, vit = 1 }, icon = "🪨", desc = "고리가 줄어들 때 맞춰 누르세요. 근골과 체력이 오른다", base = 1 },
	waterfall = { name = "폭포 명상", stat = "chi", gains = { chi = 3, vit = 1 }, icon = "💧", desc = "숨이 가장 커질 때 누르세요. 내공과 체력이 오른다", base = 1 },
	-- 목인장: 나무팔을 흘리며 몸과 발놀림을 함께 단련한다 (경공 수련은 없앴다)
	dummy = { name = "목인장", stat = "vit", gains = { vit = 2, agi = 2 }, icon = "🪵", desc = "나무팔이 들어오는 순간 흘리세요 (F). 체력과 경공이 함께 오른다", base = 1 },
	-- 경지마다 열리는 수련 (gains = 한 번에 오르는 능력치들, realm = 이 경지부터)
	mabo = { name = "마보 참장", stat = "vit", gains = { vit = 2, str = 1, agi = 1 }, icon = "🧱", desc = "말뚝 위에서 버티세요. 누를 때마다 몸이 오른쪽으로, 가만두면 왼쪽으로 기운다", base = 1, realm = 1 },
	ironpalm = { name = "철사장 수련", stat = "str", gains = { str = 3, vit = 1 }, icon = "🔥", desc = "달군 쇠모래가 튀어 오를 때 내리치세요 (빠르다)", base = 1, realm = 3, period = 1.25 },
	breathing = { name = "운기조식", stat = "chi", gains = { chi = 3, vit = 2 }, icon = "🌀", desc = "기가 몸을 한 바퀴 돌아 가득 찰 때 누르세요", base = 1, realm = 4 },
	simma = { name = "심마 대련", stat = "str", icon = "👁", desc = "마음속의 마귀가 형체를 얻는다. 이기면 모든 능력치가 크게 오른다", base = 1, realm = 9, fight = true, reward = 60 },
	-- 상급 수련 (상급 수련장, 천궁): 판정은 앞의 수련과 같고 (ui = 같은 화면), 한 번에 오르는 양이 크다. 조금 더 빠르다
	geumjong = { name = "금종조 수련", stat = "vit", gains = { vit = 4, str = 1, agi = 1 }, icon = "🔔", desc = "큰 종 아래에서 버티세요 (마보 참장처럼 가운데에 붙잡기)", base = 1, realm = 6, ui = "mabo", advanced = true },
	cheongeun = { name = "천근추 수련", stat = "str", gains = { str = 4, vit = 1 }, icon = "🏋", desc = "천 근 쇳덩이를 고리가 가장 작을 때 들어 올리세요", base = 1, realm = 7, ui = "rock", period = 1.3, advanced = true },
	jucheon = { name = "주천 운기", stat = "chi", gains = { chi = 3, vit = 1, agi = 1 }, icon = "☯", desc = "기가 온몸을 크게 한 바퀴 돌아 가득 찰 때 누르세요", base = 1, realm = 8, ui = "breathing", period = 1.35, advanced = true },
	heogong = { name = "허공답보", stat = "agi", gains = { agi = 3, str = 1 }, icon = "🦶", desc = "떠 있는 디딤돌이 번쩍이는 순간 밟으세요 (빠르다)", base = 1, realm = 9, ui = "ironpalm", period = 1.15, advanced = true },
	cheonsang = { name = "천상 수련", stat = "str", gains = { str = 2, vit = 2, agi = 1, chi = 1 }, icon = "🌤", desc = "천궁의 구름 연꽃 위에서 숨을 고르세요 (모든 능력치)", base = 1, realm = 12, ui = "breathing", period = 1.3, advanced = true },
}
Config.TRAIN_COOLDOWN = 0.6 -- 한 번 수련하고 다음까지
-- 수련으로 오르는 양 (판정은 그대로, 오르는 양만 줄였다): 기본 배율, 경지마다 더해지는 수련 효과
Config.TRAIN_GAIN = 0.6 -- 1.5판: 강해지는 길의 중심은 싸움 (적을 쓰러뜨려 능력치를 얻는다). 수련은 처음에 거드는 정도
Config.TRAIN_REALM_BONUS = 0.12
-- 2.7.5판: 후반 수련. 수련 효과가 경지마다 +12%씩만 늘어 후반엔 한 번에 수십밖에 오르지 않았다 (적 한 마리는 수백만).
-- 이제 그 경지 적 한 마리 몫에 견준다: 상급 수련(천상 수련)을 '완벽'으로 한 번 하면 그 경지 적 한 마리의 TRAIN_LATE_SHARE만큼.
-- 생사경 무렵부터 이쪽이 커진다 (그 앞은 예전 그대로). 싸움보다 훨씬 느리지만 오르는 게 눈에 보이게
Config.TRAIN_LATE_SHARE = 1 / 16 -- 3.99.1판: 1/100 → 1/16 (절정부터 수련이 사냥의 5 ~ 50%뿐이었다. 이제 40 ~ 100%). 2.8판: -- 2.7.7판: 1/50 → 1/150. 2.8판: 1/100 (싸움의 약 1/7 빠르기: 수련은 덤이되, 하는 만큼 보이게)
-- 3.99.26판 자리를 비운 동안의 수련: 1초에 수련 perSec 몫의 rate 만큼 (10분 ~ 여덟 시간). 한 번에 다음 경지까지의 gapCap 넘게는 오르지 않는다
Config.OFFLINE = { minSec = 600, maxSec = 8 * 3600, perSec = 4, rate = 0.2, gapCap = 0.25 }
-- 3.99.27판 출석 (하루 한 번, 한국 시각 자정): 일곱 날이 한 바퀴. coins = 은자 몫 (Config.productCoins), 빠지면 첫날부터
-- 3.99.78판 출석 31일: 이어서 들어올수록 크다. 7 · 14 · 21 · 28일째는 큰 보상, 31일째가 가장 크다 (하루라도 빠지면 첫날부터, 31일 뒤엔 다시 첫날)
--   coins = 은자 몫 (그 경지의 Config.productCoins 배) · shards 비급 조각 · gems 천정 · scrolls 두루마리 · mats 천상 재료 (아무거나)
-- 3.99.80판 출석 100일: 들어온 날만큼 쌓인다 (빠져도 끊기지 않는다). 100일을 채우면 끝. 들어올 때마다 그 주 (7일) 보상판이 뜬다
--   한 주의 결: 1 은자 · 2 조각 · 3 은자 + 두루마리 · 4 천정 · 5 은자 + 조각 · 6 두루마리 + 재료 · 7 큰 보상. 주가 지날수록 12%씩 커진다
--   권법: 7일째 칠성보권 · 21일째 진 칠성보권 · 31일째 광음신권 · 45일째 초 칠성보권 · 60일째 진 광음신권 · 100일째 초 광음신권 (이미 익혔으면 비급 조각 alt)
Config.ATTEND = { tz = 9 * 3600, total = 100, big = {}, days = {} }
do
	local A = Config.ATTEND
	local WEEK = {
		{ coins = 2 },
		{ shards = 3 },
		{ coins = 2, scrolls = 1 },
		{ gems = 300 },
		{ coins = 3, shards = 4 },
		{ scrolls = 2, mats = 1 },
		{ coins = 6, shards = 12, gems = 800, scrolls = 3, mats = 2 },
	}
	local STYLE = {
		[7] = { style = "chilseong", alt = 25 },
		[21] = { style = "chilseong2", alt = 40 },
		[45] = { style = "chilseong3", alt = 60, coins = 8, shards = 20, gems = 1500, scrolls = 4, mats = 3 },
		[31] = { style = "gwangeum", alt = 80, coins = 10, shards = 30, gems = 2500, scrolls = 6, mats = 4 },
		[60] = { style = "gwangeum2", alt = 120, coins = 15, shards = 45, gems = 4000, scrolls = 8, mats = 6 },
		[100] = { style = "gwangeum3", alt = 200, coins = 30, shards = 80, gems = 8000, scrolls = 15, mats = 12 },
	}
	for d = 1, A.total do
		local k = 1 + (math.ceil(d / 7) - 1) * 0.12
		local fixed = STYLE[d] and STYLE[d].coins ~= nil -- 권법 주는 큰 날은 정해 둔 그대로 (주마다 커지지 않는다)
		local base = fixed and STYLE[d] or WEEK[(d - 1) % 7 + 1]
		local kk = fixed and 1 or k
		local rw: any = {}
		for key, v in pairs(base) do
			if type(v) == "number" and key ~= "alt" then
				rw[key] = (key == "gems") and math.floor(v * kk / 50 + 0.5) * 50 or math.max(1, math.floor(v * kk + 0.5))
			end
		end
		if STYLE[d] then
			rw.style, rw.alt = STYLE[d].style, STYLE[d].alt
		end
		A.days[d] = rw
		if d % 7 == 0 or STYLE[d] then
			A.big[d] = true
		end
	end
end
Config.TRAIN_LATE_REF = 12 -- 천상 수련 '완벽' 한 번에 오르는 몫의 합 (2 × 6). 3.3판: 천상 수련이 24 → 6이 되어 48 → 12 (후반 수련 몫은 그대로)
function Config.trainMult(idx: number): number
	local lin = Config.TRAIN_GAIN * (1 + Config.TRAIN_REALM_BONUS * (idx - 1))
	local late = Config.killGain(Config.realmRefPower(idx)) * Config.TRAIN_LATE_SHARE / Config.TRAIN_LATE_REF
	return math.max(lin, late)
end
-- 경지의 관문: 특급부터는 능력치가 닿아도 그 경지의 관문 수호자를 꺾어야 오른다
-- 3.2.5판: 관문을 껐다 (enabled = false). 능력치가 닿으면 경지가 바로 오른다. 다시 켜려면 true
Config.GATE = { enabled = false, from = 4, hp = 3, hpPerRealm = 0.3, power = 1.05, time = 180, cooldown = 20, easeHp = 0.08, easeDmg = 0.25, easeRealms = 6 }
-- 3.2.4판: 초반 관문은 순하게. 3.2.5판: 훨씬 순하게. 특급 관문은 체력 ×0.08 · 피해 ×0.25에서 시작해
-- 여섯 경지(생사경)에 걸쳐 원래 세기로 돌아온다. 처음 몇 경지는 천천히, 생사경에 가까울수록 빨리 오른다
function Config.gateEase(nxt: number): (number, number)
	local G = Config.GATE
	local a = math.clamp((nxt - G.from) / G.easeRealms, 0, 1) ^ 2
	return G.easeHp + (1 - G.easeHp) * a, G.easeDmg + (1 - G.easeDmg) * a
end
-- 강화 수련: 박자가 빠르고 판정이 좁지만 얻는 능력치가 세 배. 경지 이류부터
Config.HARD_TRAIN = { mult = 2, realm = 2, period = 1.05, perfect = 0.065, good = 0.14 }
-- 보통 수련 판정 (넓을수록 쉽다)
Config.TRAIN_JUDGE = { period = 1.6, perfect = 0.09, good = 0.2, mabo = 0.38, maboHard = 0.26, ring = 9 }

------------------------------------------------------------------------
-- 권법 7종
-- 기술: pose = Poses 이름, dur = 길이(초), hits = 맞히는 순간들
--   hit = { t, range(앞으로 거리), radius, dmg, posture, stun, kb(밀어냄), up(띄움), aoe(나를 둘러싼 원) }
--   lunge = 시작할 때 앞으로 미끄러지는 거리, armor = 맞아도 안 밀림, iframes = 무적 시간
--   proj = 날아가는 장풍 { speed, life, radius, dmg, posture, stun, kb }
-- combo 4개는 클릭, heavy는 Z, skills.E·R·G (G = 오의, 내공 100)
-- 숙련도: E는 처음부터, R은 숙련 3, G는 숙련 5
------------------------------------------------------------------------
type Hit = { t: number, range: number, radius: number, dmg: number, posture: number, stun: number, kb: number, up: number?, aoe: boolean? }

local function hit(t: number, range: number, radius: number, dmg: number, posture: number, stun: number, kb: number, up: number?, aoe: boolean?): Hit
	return { t = t, range = range, radius = radius, dmg = dmg, posture = posture, stun = stun, kb = kb, up = up, aoe = aoe }
end

Config.Styles = {
	{
		id = "taeheo",
		name = "태허유수권",
		hanja = "太虛流水拳",
		icon = "☯",
		color = Color3.fromRGB(110, 190, 255),
		color2 = Color3.fromRGB(220, 245, 255),
		fx = "water",
		desc = "물처럼 받아 흘리고 되돌려 친다. 흘리기 판정이 넓고 흘릴 때마다 기류가 쌓여 반탄장이 강해진다.",
		gimmick = "기류: 흘릴 때마다 1 (최대 3). Z 반탄장이 기류만큼 강해진다",
		deflect = 0.32,
		stance = "stance_taeheo",
		combo = {
			{ id = "th1", name = "유수장", pose = "palm_r", dur = 0.36, lunge = 2, hits = { hit(0.14, 5, 3.5, 8, 8, 0.35, 6) } },
			{ id = "th2", name = "회수장", pose = "palm_l", dur = 0.36, lunge = 2, hits = { hit(0.14, 5, 3.5, 8, 8, 0.35, 6) } },
			{ id = "th3", name = "운수", pose = "circle_palm", dur = 0.42, lunge = 1, hits = { hit(0.2, 5, 4.5, 9, 10, 0.4, 8) } },
			{ id = "th4", name = "쌍장추", pose = "double_palm", dur = 0.55, lunge = 3, hits = { hit(0.24, 6, 4, 12, 16, 0.5, 30) } },
		},
		heavy = { id = "thH", name = "반탄장", pose = "tide_push", dur = 0.6, lunge = 2, hits = { hit(0.28, 6, 4.5, 15, 26, 0.6, 45) }, stackDmg = 0.6 },
		skills = {
			E = { id = "thE", name = "유수회선", desc = "0.8초 동안 받아넘기기 자세. 맞으면 저절로 흘리고 되받아친다", pose = "flow_stance", dur = 0.8, cd = 7, chi = 15, counter = 0.8,
				counterHit = { pose = "push_palm", hit = hit(0, 7, 5, 18, 30, 0.8, 40) } },
			R = { id = "thR", name = "선풍기류", desc = "앞에 물의 소용돌이를 3초 남긴다. 둘레의 적을 계속 끌어당기며 균형을 깎는다", pose = "water_spiral", dur = 0.8, cd = 11, chi = 25,
				mech = { kind = "zone", dist = 9, radius = 12, dur = 3, every = 0.4, delay = 0.3, pull = 26, hit = hit(0, 0, 0, 4, 14, 0.3, 0), fx = "water" } },
			G = { id = "thG", name = "만류귀해", desc = "발밑이 호수가 된다. 3초 동안 소용돌이가 둘레의 적을 모두 가운데로 삼키고 마지막에 물기둥이 솟아 하늘로 쳐올린다", pose = "ult_tide", dur = 1.6, cd = 30, chi = 100, armor = true,
				mech = { kind = "lake", radius = 26, dur = 3, every = 0.3, pull = 36, hit = hit(0, 0, 0, 5, 12, 0.25, 0), geyserRadius = 13, geyser = hit(0, 0, 0, 75, 110, 1.4, 0, 0) } },
		},
	},
	{
		id = "geumgang",
		name = "불괴금강신권",
		hanja = "不壞金剛神拳",
		icon = "🔔",
		color = Color3.fromRGB(255, 200, 80),
		color2 = Color3.fromRGB(255, 245, 200),
		fx = "gold",
		desc = "무너지지 않는 금강의 몸. 공격하는 동안은 맞아도 밀리지 않고 피해도 덜 받는다. 느리지만 한 방이 무겁다.",
		gimmick = "금강체: 공격 중엔 안 밀리고 받는 피해 30% 감소. 대시는 조금 느리다",
		deflect = 0.18,
		armorWhileAttacking = 0.7,
		dashCd = 0.85,
		stance = "stance_geumgang",
		combo = {
			{ id = "gg1", name = "금강권", pose = "vajra_r", dur = 0.5, lunge = 2, hits = { hit(0.22, 5, 3.5, 11, 12, 0.45, 10) } },
			{ id = "gg2", name = "나한권", pose = "vajra_l", dur = 0.5, lunge = 2, hits = { hit(0.22, 5, 3.5, 11, 12, 0.45, 10) } },
			{ id = "gg3", name = "복호권", pose = "elbow_r", dur = 0.55, lunge = 1, hits = { hit(0.26, 5, 4.5, 13, 16, 0.5, 14) } },
			{ id = "gg4", name = "금강추", pose = "hammer_down", dur = 0.7, lunge = 2, hits = { hit(0.34, 5, 5, 18, 28, 0.7, 20, 10) } },
		},
		heavy = { id = "ggH", name = "대력금강장", pose = "buddha_palm", dur = 0.8, lunge = 2, hits = { hit(0.4, 6, 5, 20, 45, 0.8, 50) } },
		skills = {
			E = { id = "ggE", name = "철포삼", desc = "6초 동안 무엇에도 밀리지 않고 받는 피해 절반", pose = "brace", dur = 0.5, cd = 14, chi = 20, buff = { kind = "ironshirt", dur = 6 } },
			R = { id = "ggR", name = "사자후", desc = "앞쪽 부채꼴로 포효한다. 맞은 적은 막기가 깨지고(파훼) 오래 기절한다", pose = "roar", dur = 0.8, cd = 12, chi = 30,
				mech = { kind = "cone", range = 20, angle = 80, delay = 0.32, hit = hit(0, 0, 0, 14, 20, 1.6, 30), guardBreak = true, fx = "gold" } },
			G = { id = "ggG", name = "금강법신", desc = "6초 동안 내 몸이 금빛 거인이 된다: 무엇에도 안 밀리고 받는 피해 절반, 주먹 1.6배에 맞은 자리 둘레까지 울린다. 커지며 땅을 구른다", pose = "ult_buddha", dur = 1.2, cd = 30, chi = 100, armor = true,
				mech = { kind = "giant", dur = 8.5, scale = 2.4, delay = 0.7, radius = 16, hit = hit(0, 0, 0, 60, 60, 1.0, 45, 12) } },
		},
	},
	{
		id = "maehwa",
		name = "매화난무권",
		hanja = "梅花亂舞拳",
		icon = "🌸",
		color = Color3.fromRGB(255, 130, 190),
		color2 = Color3.fromRGB(255, 220, 235),
		fx = "petal",
		desc = "꽃잎이 어지럽게 흩날리는 빠른 연격. 연타를 끊기지 않게 이으면 꽃잎이 쌓이고 다 차면 만개해 터진다.",
		gimmick = "꽃잎: 1.2초 안에 계속 맞히면 1씩 (최대 20). 20이면 다음 Z 강타가 만개 폭발",
		deflect = 0.2,
		speed = 1.15,
		stance = "stance_maehwa",
		combo = {
			{ id = "mh1", name = "매화일지", pose = "plum_finger_l", dur = 0.26, lunge = 2, hits = { hit(0.1, 5, 3.2, 6, 5, 0.3, 4) } },
			{ id = "mh2", name = "매화이지", pose = "plum_finger_r", dur = 0.26, lunge = 2, hits = { hit(0.1, 5, 3.2, 6, 5, 0.3, 4) } },
			{ id = "mh3", name = "낙화권", pose = "petal_spin", dur = 0.34, lunge = 2, hits = { hit(0.16, 5, 4, 7, 6, 0.35, 6) } },
			{ id = "mh4", name = "매화선퇴", pose = "crescent_kick", dur = 0.42, lunge = 2, hits = { hit(0.2, 6, 4.5, 9, 10, 0.45, 22) } },
		},
		heavy = { id = "mhH", name = "매화일섬", pose = "plum_flash", dur = 0.5, lunge = 14, iframes = 0.2, hits = { hit(0.2, 7, 4, 13, 14, 0.5, 16) }, bloom = { radius = 12, dmg = 30, posture = 40 } },
		skills = {
			E = { id = "mhE", name = "낙화연격", desc = "눈에 보이지 않는 여덟 번의 연타", pose = "petal_flurry", dur = 1.0, cd = 8, chi = 20, lunge = 2,
				hits = { hit(0.12, 5, 4, 3, 4, 0.3, 1), hit(0.22, 5, 4, 3, 4, 0.3, 1), hit(0.32, 5, 4, 3, 4, 0.3, 1), hit(0.42, 5, 4, 3, 4, 0.3, 1),
					hit(0.52, 5, 4, 3, 4, 0.3, 1), hit(0.62, 5, 4, 3, 4, 0.3, 1), hit(0.72, 5, 4, 3, 4, 0.3, 1), hit(0.85, 5, 4.5, 8, 12, 0.5, 25) } },
			R = { id = "mhR", name = "암향표", desc = "향기만 남기고 꿰뚫고 지나간다 (무적). 0.7초 뒤 지나온 길이 꽃잎으로 터진다", pose = "fragrance_step", dur = 0.45, cd = 9, chi = 20, lunge = 22, iframes = 0.45,
				hits = { hit(0.15, 6, 4, 10, 8, 0.4, 6) },
				mech = { kind = "trail", delay = 0.7, count = 5, radius = 6, hit = hit(0, 0, 0, 16, 14, 0.5, 14, 10) } },
			G = { id = "mhG", name = "일순천참", desc = "세상이 멈춘 듯 보이지 않게 둘레의 적 여덟을 꿰뚫고 지나간다. 한 박자 뒤, 모두가 한꺼번에 베인다 (그동안 무적)", pose = "ult_bloom", dur = 1.4, cd = 30, chi = 100, armor = true,
				mech = { kind = "flash", n = 8, range = 30, delay = 0.35, every = 0.07, hit = hit(0, 0, 0, 62, 60, 1.0, 30, 10) } },
		},
	},
	{
		id = "cheonryong",
		name = "천룡파천장",
		hanja = "天龍破天掌",
		icon = "🐉",
		color = Color3.fromRGB(70, 230, 200),
		color2 = Color3.fromRGB(210, 255, 245),
		fx = "dragon",
		desc = "하늘의 용이 하늘을 깨뜨리는 장풍. Z를 누르고 있다 놓으면 모은 만큼 큰 장풍이 날아간다. 멀리서 견제하는 거리 싸움.",
		gimmick = "용기 모으기: Z를 길게 누를수록 장풍이 커진다 (최대 1.5초)",
		deflect = 0.2,
		charge = 1.5,
		stance = "stance_cheonryong",
		combo = {
			{ id = "cr1", name = "용조장", pose = "dragon_claw_r", dur = 0.34, lunge = 2, hits = { hit(0.14, 5, 3.5, 8, 6, 0.3, 6) } },
			{ id = "cr2", name = "용미장", pose = "dragon_claw_l", dur = 0.34, lunge = 2, hits = { hit(0.14, 5, 3.5, 8, 6, 0.3, 6) } },
			{ id = "cr3", name = "잠룡장", pose = "low_palm", dur = 0.4, lunge = 1, hits = { hit(0.18, 5, 4, 9, 8, 0.35, 8) } },
			{ id = "cr4", name = "현룡파", pose = "dragon_wave", dur = 0.5, lunge = 1, proj = { speed = 90, life = 0.35, radius = 4, dmg = 13, posture = 14, stun = 0.5, kb = 28, size = 3 }, hits = {} },
		},
		heavy = { id = "crH", name = "항룡장", pose = "dragon_cannon", dur = 0.55, lunge = 0, proj = { speed = 110, life = 0.6, radius = 4, dmg = 15, posture = 16, stun = 0.5, kb = 30, size = 3 }, hits = {}, chargeMult = 2.2 },
		skills = {
			E = { id = "crE", name = "항룡유회", desc = "꿰뚫고 나아가는 용의 기운 (맞은 적 모두)", pose = "dragon_coil", dur = 0.6, cd = 7, chi = 20,
				proj = { speed = 80, life = 0.7, radius = 6, dmg = 21, posture = 20, stun = 0.6, kb = 35, size = 6, pierce = true }, hits = {} },
			R = { id = "crR", name = "비룡승천", desc = "용처럼 솟구치며 올려 친다 (적을 띄움)", pose = "dragon_rise", dur = 0.7, cd = 9, chi = 20, lunge = 3, jump = 40,
				hits = { hit(0.2, 5, 5, 18, 18, 0.9, 6, 55) } },
			G = { id = "crG", name = "진룡강림", desc = "땅을 뚫고 진짜 용이 솟아올라 적에게 세 번 내리꽂히고 마지막에 앞으로 용의 숨을 뿜는다", pose = "ult_dragon", dur = 1.7, cd = 30, chi = 100, armor = true,
				mech = { kind = "avatar", look = "dragon", dur = 2.6, strikes = {
					{ t = 0.9, at = "targets", n = 1, radius = 9, hit = hit(0, 0, 0, 48, 40, 0.8, 20, 30) },
					{ t = 1.3, at = "targets", n = 1, radius = 9, hit = hit(0, 0, 0, 48, 40, 0.8, 20, 30) },
					{ t = 1.7, at = "targets", n = 1, radius = 9, hit = hit(0, 0, 0, 48, 40, 0.8, 20, 30) },
					{ t = 2.2, at = "front", dist = 14, radius = 16, hit = hit(0, 0, 0, 78, 80, 1.2, 60) },
				} } },
		},
	},
	{
		id = "muyeong",
		name = "무영귀각",
		hanja = "無影鬼脚",
		icon = "🌑",
		color = Color3.fromRGB(150, 100, 255),
		color2 = Color3.fromRGB(40, 20, 70),
		fx = "shadow",
		desc = "그림자도 없이 들어오는 귀신의 발. 대시를 두 번 할 수 있고 공중에서 발차기가 이어진다. 뒤에서 차면 치명타.",
		gimmick = "귀영: 대시 2번, 공중 연격, 등 뒤를 차면 피해 1.6배",
		deflect = 0.18,
		backstab = 1.6,
		dashCharges = 2,
		stance = "stance_muyeong",
		combo = {
			{ id = "my1", name = "귀각", pose = "side_kick", dur = 0.34, lunge = 2, hits = { hit(0.14, 6, 3.5, 7, 6, 0.3, 6) } },
			{ id = "my2", name = "선풍각", pose = "roundhouse", dur = 0.38, lunge = 2, hits = { hit(0.17, 6, 4.5, 8, 7, 0.35, 8) } },
			{ id = "my3", name = "후려차기", pose = "back_spin_kick", dur = 0.44, lunge = 2, hits = { hit(0.24, 6, 4.5, 9, 9, 0.4, 10) } },
			{ id = "my4", name = "낙영각", pose = "axe_kick", dur = 0.5, lunge = 2, hits = { hit(0.28, 6, 4, 12, 16, 0.5, 6, 20) } },
		},
		heavy = { id = "myH", name = "귀영낙각", pose = "flying_kick", dur = 0.55, lunge = 12, hits = { hit(0.25, 6, 4.5, 15, 18, 0.6, 30) } },
		skills = {
			E = { id = "myE", name = "그림자 걸음", desc = "가장 가까운 적의 등 뒤로 순간이동해 찬다 (치명타)", pose = "shadow_heel", dur = 0.5, cd = 7, chi = 15, teleport = 26,
				hits = { hit(0.2, 6, 4.5, 12, 14, 0.6, 20) } },
			R = { id = "myR", name = "귀영난각", desc = "공중으로 솟아 회오리처럼 여섯 번 찬다", pose = "tornado_kick", dur = 1.0, cd = 10, chi = 25, jump = 38,
				hits = { hit(0.2, 4, 7, 5, 6, 0.4, 2, 10, true), hit(0.32, 4, 7, 5, 6, 0.4, 2, 10, true), hit(0.44, 4, 7, 5, 6, 0.4, 2, 10, true),
					hit(0.56, 4, 7, 5, 6, 0.4, 2, 10, true), hit(0.68, 4, 7, 5, 6, 0.4, 2, 10, true), hit(0.8, 4, 7.5, 10, 14, 0.6, 30, nil, true) } },
			G = { id = "myG", name = "무영분신", desc = "그림자 분신이 둘레의 적마다 하나씩 나타나 동시에 세 번씩 걷어찬다 (나는 그 자리에서 지휘한다)", pose = "ult_shadow", dur = 1.8, cd = 30, chi = 100, armor = true,
				mech = { kind = "clones", n = 6, range = 32, delay = 0.45, every = 0.08, hitsEach = 3, hit = hit(0, 0, 0, 17, 16, 0.5, 12, 6) } },
		},
	},
	{
		id = "byeokryeok",
		name = "벽력신권",
		hanja = "霹靂神拳",
		icon = "⚡",
		color = Color3.fromRGB(255, 235, 90),
		color2 = Color3.fromRGB(180, 220, 255),
		fx = "lightning",
		desc = "벼락처럼 빠르고 곧은 주먹. 맞힐 때마다 전하가 차오르고 다 차면 다음 공격에서 번개가 주변으로 튀어 모두 마비시킨다.",
		gimmick = "전하: 맞힐 때마다 1 (최대 5). 5가 되면 다음 공격이 연쇄 번개 (주변 적 마비)",
		deflect = 0.2,
		chargeEvery = 5,
		stance = "stance_byeokryeok",
		combo = {
			{ id = "bk1", name = "섬전권", pose = "thunder_jab", dur = 0.3, lunge = 3, hits = { hit(0.12, 5, 3.5, 7, 7, 0.35, 6) } },
			{ id = "bk2", name = "뇌정권", pose = "thunder_cross", dur = 0.32, lunge = 3, hits = { hit(0.13, 5, 3.5, 7, 7, 0.35, 6) } },
			{ id = "bk3", name = "뇌명각", pose = "knee_strike", dur = 0.38, lunge = 2, hits = { hit(0.17, 6, 4, 8, 8, 0.4, 10) } },
			{ id = "bk4", name = "벽력추", pose = "thunder_hammer", dur = 0.5, lunge = 4, hits = { hit(0.22, 6, 4, 12, 15, 0.55, 30) } },
		},
		heavy = { id = "bkH", name = "벽력일권", pose = "lightning_dash", dur = 0.55, lunge = 18, hits = { hit(0.22, 6, 4.5, 15, 20, 0.6, 35) } },
		skills = {
			E = { id = "bkE", name = "뇌전보", desc = "번개처럼 지그재그로 꺾어 달린다 (무적, 지나간 적 마비)", pose = "zigzag", dur = 0.5, cd = 7, chi = 15, lunge = 20, iframes = 0.45,
				hits = { hit(0.15, 4, 5, 6, 8, 0.8, 4) } },
			R = { id = "bkR", name = "뇌격", desc = "둘레의 적 다섯을 골라 그 머리 위로 벼락을 내리꽂는다 (마비)", pose = "point_sky", dur = 0.8, cd = 11, chi = 25,
				mech = { kind = "targets", n = 5, range = 34, delay = 0.4, stagger = 0.06, radius = 5, hit = hit(0, 0, 0, 20, 18, 1.1, 4), fx = "lightning" } },
			G = { id = "bkG", name = "뇌신화", desc = "몸이 번개가 되어 적에서 적으로 일곱 번 튄다. 닿는 순간마다 벼락이 떨어지고 마지막에 하늘이 갈라진다", pose = "ult_thunder", dur = 1.8, cd = 30, chi = 100, armor = true,
				mech = { kind = "bolt", n = 7, range = 34, delay = 0.4, every = 0.14, radius = 6, hit = hit(0, 0, 0, 26, 24, 0.8, 10), finalRadius = 18, final = hit(0, 0, 0, 50, 70, 1.2, 40, 15) } },
		},
	},
	{
		id = "chwi",
		name = "취팔선권",
		hanja = "醉八仙拳",
		icon = "🍶",
		color = Color3.fromRGB(240, 150, 60),
		color2 = Color3.fromRGB(255, 220, 160),
		fx = "drunk",
		desc = "술 취한 여덟 신선의 권법. 비틀거리는 몸이 공격을 저절로 피하고 엉뚱한 각도에서 주먹이 날아든다. 막기는 약하다.",
		gimmick = "취보: 움직이거나 공격하는 중에 25% 확률로 공격을 저절로 피한다. 막을 때 받는 피해는 더 크다",
		deflect = 0.2,
		dodgeChance = 0.25,
		weakBlock = 1.8,
		stance = "stance_chwi",
		combo = {
			{ id = "cw1", name = "취권", pose = "drunk_swing_r", dur = 0.38, lunge = 3, hits = { hit(0.18, 5, 4, 8, 7, 0.35, 8) } },
			{ id = "cw2", name = "도선", pose = "drunk_swing_l", dur = 0.4, lunge = 2, hits = { hit(0.2, 5, 4, 8, 7, 0.35, 8) } },
			{ id = "cw3", name = "철괴리", pose = "drunk_low", dur = 0.42, lunge = 3, hits = { hit(0.22, 5, 4.5, 9, 9, 0.4, 10) } },
			{ id = "cw4", name = "여동빈", pose = "drunk_flop", dur = 0.6, lunge = 4, hits = { hit(0.32, 5, 5, 14, 16, 0.6, 30, 12) } },
		},
		heavy = { id = "cwH", name = "취선도", pose = "headbutt", dur = 0.6, lunge = 9, hits = { hit(0.3, 5, 4.5, 16, 22, 0.7, 35) } },
		skills = {
			E = { id = "cwE", name = "취보", desc = "3초 동안 크게 비틀거려 공격을 60% 피하고 피할 때마다 되받아친다", pose = "drunk_sway", dur = 0.5, cd = 12, chi = 20, buff = { kind = "sway", dur = 3 } },
			R = { id = "cwR", name = "팔선과해", desc = "앞으로 데굴데굴 구르며 지나가는 적을 모두 차 올린다", pose = "drunk_roll", dur = 0.9, cd = 10, chi = 25, lunge = 16, iframes = 0.35,
				hits = { hit(0.25, 3, 5, 9, 10, 0.4, 8), hit(0.5, 3, 5, 9, 10, 0.4, 8), hit(0.75, 4, 6, 14, 16, 0.6, 10, 30) } },
			G = { id = "cwG", name = "취선굴렁쇠", desc = "불붙은 술독처럼 몸을 말아 적에서 적으로 여섯 번 튕겨 다니며 터진다. 마지막에 술불이 크게 터진다 (그동안 무적)", pose = "drunk_roll", dur = 2.2, cd = 30, chi = 100, armor = true,
				mech = { kind = "pinball", n = 6, range = 30, delay = 0.25, every = 0.3, radius = 7, hit = hit(0, 0, 0, 30, 20, 0.6, 30, 10), finalRadius = 16, final = hit(0, 0, 0, 65, 60, 1.2, 50, 15) } },
		},
	},
}

-- 처음 받는 기본 권법과, 숨겨진 권법 둘 (사부에게 배우지 않는다)
table.insert(Config.Styles, 1, {
	id = "samjae",
	name = "삼재권",
	hanja = "三才拳",
	icon = "👊",
	color = Color3.fromRGB(215, 200, 170),
	color2 = Color3.fromRGB(255, 250, 235),
	fx = "basic",
	grade = "하급",
	starter = true,
	desc = "강호에 나서는 누구나 처음 배우는 기본 권법. 하늘·땅·사람 세 갈래의 바른 주먹. 화려하지 않지만 흐트러지지 않는다.",
	gimmick = "기본: 별다른 장치는 없지만 막기와 흘리기가 안정적이다. 청운 장로에게 받는다",
	deflect = 0.22,
	stance = "stance_base",
	combo = {
		{ id = "sj1", name = "천권", pose = "jab_l", dur = 0.34, lunge = 2, hits = { hit(0.13, 5, 3.5, 5, 6, 0.3, 5) } },
		{ id = "sj2", name = "지권", pose = "punch_r", dur = 0.36, lunge = 2, hits = { hit(0.14, 5, 3.5, 6, 7, 0.32, 6) } },
		{ id = "sj3", name = "인권", pose = "hook_r", dur = 0.42, lunge = 1, hits = { hit(0.2, 5, 4, 7, 8, 0.35, 8) } },
		{ id = "sj4", name = "삼재각", pose = "front_kick", dur = 0.5, lunge = 2, hits = { hit(0.22, 6, 4, 10, 14, 0.5, 26) } },
	},
	heavy = { id = "sjH", name = "정권 지르기", pose = "punch_r_heavy", dur = 0.6, lunge = 2, hits = { hit(0.28, 6, 4.5, 13, 22, 0.6, 35) } },
	skills = {
		E = { id = "sjE", name = "삼재보", desc = "한 걸음에 파고들며 주먹을 꽂는다", pose = "dash_punch", dur = 0.5, cd = 8, chi = 15, lunge = 12, hits = { hit(0.2, 6, 4, 11, 14, 0.45, 22) } },
		R = { id = "sjR", name = "연환삼격", desc = "세 번 이어 치는 연환권", pose = "flurry", dur = 0.8, cd = 10, chi = 20, lunge = 2,
			hits = { hit(0.2, 5, 4, 6, 6, 0.3, 3), hit(0.4, 5, 4, 6, 6, 0.3, 3), hit(0.65, 5, 4.5, 10, 14, 0.5, 24) } },
		G = { id = "sjG", name = "천지인 일권", desc = "하늘·땅·사람의 기를 1초 동안 한 주먹에 모았다가, 앞으로 단 한 번 지른다. 앞의 모든 것이 날아간다", pose = "one_punch", dur = 1.6, cd = 30, chi = 100, armor = true,
		mech = { kind = "onepunch", delay = 1.0, range = 46, angle = 36, hit = hit(0, 0, 0, 120, 220, 1.4, 130, 12) } },
	},
})
table.insert(Config.Styles, {
	id = "mugeuk",
	name = "무극신권",
	hanja = "無極神拳",
	icon = "🌌",
	color = Color3.fromRGB(190, 170, 255),
	color2 = Color3.fromRGB(255, 255, 255),
	fx = "void",
	grade = "전설",
	hidden = true,
	unlockHint = "강호 곳곳에 흩어진 비급 조각 다섯을 모두 모은 자만이 익힌다",
	desc = "끝도 시작도 없는 권. 모든 권법이 하나로 돌아가는 자리. 손이 닿기도 전에 상대의 균형이 무너진다.",
	gimmick = "무극: 모든 타격이 상대 균형을 두 배로 깎고 흘리기 판정이 넓다",
	deflect = 0.32,
	postureMult = 2,
	stance = "stance_mugeuk",
	combo = {
		{ id = "mg1", name = "허공수", pose = "void_palm_r", dur = 0.32, lunge = 3, hits = { hit(0.12, 6, 4, 11, 12, 0.35, 8) } },
		{ id = "mg2", name = "역류수", pose = "void_palm_l", dur = 0.32, lunge = 3, hits = { hit(0.12, 6, 4, 11, 12, 0.35, 8) } },
		{ id = "mg3", name = "환원장", pose = "void_circle", dur = 0.4, lunge = 2, hits = { hit(0.18, 6, 5, 13, 16, 0.4, 12) } },
		{ id = "mg4", name = "귀일장", pose = "void_push", dur = 0.5, lunge = 3, hits = { hit(0.22, 7, 5, 20, 28, 0.6, 36) } },
	},
	heavy = { id = "mgH", name = "무극장", pose = "void_sink", dur = 0.6, lunge = 3, hits = { hit(0.28, 7, 5.5, 28, 50, 0.8, 50) } },
	skills = {
		-- 2.6판: 무극신권의 기술 셋을 흑백 음양으로 새로
		E = { id = "mgE", name = "음양탄", desc = "두 손을 맞댔다가 밀어낸다. 검은 구슬과 흰 구슬이 서로 감아 돌며 앞으로 날아가 길의 적을 치고 끝에서 부딪쳐 둘레의 적을 빨아들이며 터진다", pose = "void_point", dur = 0.55, cd = 6, chi = 15,
			mech = { kind = "yinyangShot", delay = 0.15, length = 30, travel = 0.45, width = 4, radius = 8, pull = 30, hit = hit(0, 0, 0, 12, 22, 0.4, 10), burst = hit(0, 0, 0, 16, 30, 0.6, 0) } },
		R = { id = "mgR", name = "태극선회", desc = "제자리에서 원을 그린다. 검은 구슬과 흰 구슬이 나를 축으로 소용돌이치며 16칸까지 퍼졌다가 되돌아오고 돌아올 때 둘레의 적을 내 앞으로 끌어 모아 한 번 더 친다", pose = "void_circle", dur = 0.9, cd = 9, chi = 25,
			mech = { kind = "taijiOrbit", delay = 0.1, radius = 16, dur = 1.1, every = 0.1, turns = 1.5, orbRadius = 4.5, pull = 36, hit = hit(0, 0, 0, 8, 14, 0.3, 0), final = hit(0, 0, 0, 16, 36, 0.6, 0) } },
		G = { id = "mgG", name = "태극인", desc = "세상의 빛깔이 빠지고 발밑에 30칸 넓이의 태극이 그려진다. 그 위의 적은 모두 멈춘다. 태극이 돌며 하늘로 떠올라 뒤집힌 뒤 도장처럼 내리찍고 흑과 백의 물결이 한 번 더 지나간다", pose = "ult_taiji", dur = 2.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "taijiSeal", delay = 0.35, radius = 30, liftAt = 1.1, hitAt = 1.75, hit = hit(0, 0, 0, 80, 300, 1.0, 50, 20), waveAt = 0.3, wave = hit(0, 0, 0, 24, 60, 0.4, 60, 8) } },
	},
})
table.insert(Config.Styles, {
	id = "hyeolma",
	name = "혈마신수",
	hanja = "血魔神手",
	icon = "🩸",
	color = Color3.fromRGB(210, 30, 45),
	color2 = Color3.fromRGB(255, 130, 130),
	fx = "blood",
	grade = "절세",
	hidden = true,
	unlockHint = "혈교의 주인 혈마를 쓰러뜨린 자에게 그 손이 넘어간다",
	desc = "혈교의 주인이 쓰던 마공. 손톱 끝에 피의 기운이 맺힌다. 베어 낸 만큼 내 몸이 살아난다.",
	gimmick = "흡혈: 준 피해의 2%만큼 체력을 되찾는다 (한 번에 최대 체력의 1.5%, 1초에 4%까지)",
	deflect = 0.2,
	lifesteal = 0.02,
	stance = "stance_hyeolma",
	combo = {
		{ id = "hm1", name = "혈조", pose = "blood_claw_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 5, 4, 10, 9, 0.3, 6) } },
		{ id = "hm2", name = "역조", pose = "blood_claw_l", dur = 0.34, lunge = 3, hits = { hit(0.15, 5, 4, 10, 9, 0.3, 6) } },
		{ id = "hm3", name = "혈영수", pose = "blood_rake", dur = 0.4, lunge = 2, hits = { hit(0.18, 5, 4.5, 12, 12, 0.35, 10) } },
		{ id = "hm4", name = "혈마조", pose = "blood_lunge", dur = 0.5, lunge = 6, hits = { hit(0.2, 6, 4.5, 20, 22, 0.55, 30) } },
	},
	heavy = { id = "hmH", name = "혈수천강", pose = "blood_crush", dur = 0.65, lunge = 3, hits = { hit(0.3, 6, 6, 28, 34, 0.8, 40, 10, true) } },
	skills = {
		E = { id = "hmE", name = "혈영보", desc = "피의 그림자가 되어 적을 꿰뚫고 지나간다 (무적)", pose = "blood_phantom", dur = 0.45, cd = 7, chi = 15, lunge = 24, iframes = 0.4,
			hits = { hit(0.15, 6, 4, 18, 18, 0.5, 10) } },
		R = { id = "hmR", name = "혈해", desc = "발밑에 피의 바다를 4초 펼친다. 안의 적을 계속 베고 벨 때마다 내 체력이 돌아온다", pose = "blood_spread", dur = 0.9, cd = 12, chi = 25,
				mech = { kind = "zone", at = "self", radius = 14, dur = 4, every = 0.5, delay = 0.3, heal = 0.012, hit = hit(0, 0, 0, 7, 6, 0.2, 0), fx = "blood" } },
		G = { id = "hmG", name = "혈마강림", desc = "등 뒤로 거대한 혈마의 허상이 솟아 손톱으로 적들을 네 번 찢고 포효한다. 그 뒤 8초 광란 (동작 ×1.2, 흡혈 1.5배)", pose = "ult_blood", dur = 1.8, cd = 30, chi = 100, armor = true, buff = { kind = "frenzy", dur = 8 },
				mech = { kind = "avatar", look = "demon", dur = 4.2, strikes = {
					{ t = 0.9, at = "targets", n = 3, radius = 8, hit = hit(0, 0, 0, 30, 28, 0.7, 30) },
					{ t = 1.5, at = "targets", n = 3, radius = 8, hit = hit(0, 0, 0, 30, 28, 0.7, 30) },
					{ t = 2.1, at = "targets", n = 3, radius = 8, hit = hit(0, 0, 0, 30, 28, 0.7, 30) },
					{ t = 2.7, at = "targets", n = 3, radius = 8, hit = hit(0, 0, 0, 30, 28, 0.7, 30) },
					{ t = 3.5, at = "around", radius = 22, hit = hit(0, 0, 0, 66, 90, 1.2, 60, 12) },
				} } },
	},
})
-- 시크릿 권법: 무극의 경지에 오른 자만 숨은 사부를 찾아 익힌다 (지도에 나오지 않는다)
table.insert(Config.Styles, {
	id = "gaecheon",
	name = "천제신권",
	hanja = "天帝神拳",
	icon = "👑",
	color = Color3.fromRGB(255, 210, 110),
	color2 = Color3.fromRGB(190, 225, 255),
	fx = "celestial",
	grade = "천외천",
	hidden = true,
	secret = true,
	realmReq = 10,
	unlockHint = "생사경에 오른 자만이 이름 없는 노인을 만난다. 강호의 끝, 아무도 가지 않는 구석에서",
	desc = "하늘의 임금이 땅에 남긴 주먹. 손이 닿는 곳마다 하늘의 검이 따라 내린다. 이 권을 쓰는 자의 머리 위로는 늘 하늘의 문이 열려 있다.",
	gimmick = "천위: 다섯 번 맞힐 때마다 하늘에서 빛의 검이 떨어져 둘레를 친다. 흘리기 판정이 넓고 균형을 1.5배로 깎는다",
	deflect = 0.3,
	postureMult = 1.5,
	starEvery = 5,
	stance = "stance_gaecheon",
	combo = {
		{ id = "gc1", name = "천제권", pose = "star_punch_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4, 13, 12, 0.35, 8) } },
		{ id = "gc2", name = "역천권", pose = "star_punch_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4, 13, 12, 0.35, 8) } },
		{ id = "gc3", name = "천월각", pose = "heaven_kick", dur = 0.42, lunge = 2, hits = { hit(0.24, 6, 5.5, 16, 16, 0.4, 14) } },
		{ id = "gc4", name = "천광장", pose = "galaxy_palm", dur = 0.5, lunge = 3, hits = { hit(0.28, 8, 6, 24, 30, 0.6, 40) } },
	},
	heavy = { id = "gcH", name = "천검일섬", pose = "heaven_split", dur = 0.7, lunge = 6, hits = { hit(0.36, 9, 7, 38, 60, 0.9, 50, 10, true) } },
	skills = {
		E = { id = "gcE", name = "천검강림", desc = "둘레의 적 셋 위로 하늘에서 빛의 검을 꽂는다", pose = "meteor_drop", dur = 0.9, cd = 7, chi = 20, jump = 40,
			mech = { kind = "targets", n = 3, range = 30, delay = 0.45, stagger = 0.1, radius = 6, hit = hit(0, 0, 0, 30, 30, 0.7, 20, 8), fx = "sword" } },
		R = { id = "gcR", name = "천제의 창", desc = "등 뒤에 하늘의 문이 열리고 빛의 창이 앞으로 한 줄 쏟아져 꿰뚫는다", pose = "starfall", dur = 1.1, cd = 10, chi = 30,
			mech = { kind = "line", count = 9, start = 4, spacing = 4.2, step = 0.05, delay = 0.5, radius = 5.5, hit = hit(0, 0, 0, 22, 24, 0.5, 20), fx = "spear" } },
		G = { id = "gcG", name = "만검천벌", desc = "하늘이 열려 천 자루의 빛의 검이 내려다본다. 적마다 검이 꽂히고 마지막에 거대한 하늘의 검이 내리꽂혀 터진다", pose = "ult_heaven", dur = 2.0, cd = 28, chi = 100, armor = true,
			mech = { kind = "swords", dur = 2.6, n = 10, range = 30, delay = 0.6, stagger = 0.08, radius = 6, hit = hit(0, 0, 0, 24, 24, 0.5, 10), bigAt = 1.5, bigRadius = 16, big = hit(0, 0, 0, 110, 150, 1.4, 60, 20) } },
	},
})
-- 극강: 파천신권 (천마를 꺾은 자에게). 하늘을 부수는 중력의 주먹
table.insert(Config.Styles, {
	id = "pacheon",
	name = "파천신권",
	hanja = "破天神拳",
	icon = "🌑",
	color = Color3.fromRGB(150, 90, 255),
	color2 = Color3.fromRGB(255, 205, 110),
	fx = "gravity",
	grade = "천외천",
	hidden = true,
	unlockHint = "강호의 마지막 적, 천마를 쓰러뜨려야 그 마공을 거꾸로 익힐 수 있다",
	desc = "천마의 마공을 꺾어 거꾸로 익힌 주먹. 주먹이 닿는 곳의 무게가 열 배가 되고 마지막에는 하늘에 검은 해를 띄워 모든 것을 끌어당겨 으스러뜨린다.",
	gimmick = "중압: 여섯 번 맞힐 때마다 상대 자리에 중력 우물이 열려 둘레의 적을 끌어당겨 바닥에 짓누른다. 맞힌 적은 잠깐 느려진다",
	deflect = 0.25,
	postureMult = 1.45,
	pulse = { every = 6, kind = "gravity", radius = 13, delay = 0.35, pull = 34, name = "중력 우물", dmg = 30, posture = 40, stun = 0.9, kb = 0, up = -10 },
	stance = "stance_gravity",
	combo = {
		{ id = "pc1", name = "중력권", pose = "grav_press_r", dur = 0.3, lunge = 3, hits = { hit(0.13, 6, 4.5, 15, 14, 0.35, 6) } },
		{ id = "pc2", name = "역중권", pose = "grav_press_l", dur = 0.3, lunge = 3, hits = { hit(0.13, 6, 4.5, 15, 14, 0.35, 6) } },
		{ id = "pc3", name = "천근각", pose = "grav_stomp", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 6, 18, 20, 0.45, 4, -6) } },
		{ id = "pc4", name = "추성장", pose = "grav_hammer", dur = 0.5, lunge = 3, hits = { hit(0.26, 7, 7, 26, 32, 0.6, 30) } },
	},
	heavy = { id = "pcH", name = "흑성추", pose = "grav_meteor", dur = 0.8, lunge = 5, hits = { hit(0.42, 9, 9, 44, 70, 1.0, 20, -8, true) } },
	skills = {
		E = { id = "pcE", name = "인력장", desc = "앞에 중력 우물을 연다. 1.2초 동안 둘레의 적을 한가운데로 빨아들이며 짓누른다", pose = "grav_pull", dur = 0.7, cd = 7, chi = 20,
			mech = { kind = "zone", dist = 10, radius = 12, dur = 1.2, every = 0.3, delay = 0.25, pull = 40, hit = hit(0, 0, 0, 9, 14, 0.5, 0), fx = "gravity" } },
		R = { id = "pcR", name = "천근추", desc = "가장 가까운 적 위로 몸이 천 근 무게가 되어 떨어진다. 떨어진 자리가 움푹 꺼진다", pose = "grav_drop", dur = 1.0, cd = 10, chi = 30, jump = 45,
			mech = { kind = "drop", range = 28, radius = 13, delay = 0.55, hit = hit(0, 0, 0, 46, 60, 1.0, 10, -12), fx = "gravity" } },
		G = { id = "pcG", name = "흑일강림", desc = "주먹으로 하늘을 찢어 검은 해를 띄운다. 검은 해가 둘레의 모든 적을 하늘로 끌어올려 짓이기고 마지막에 안으로 무너지며 터진다", pose = "ult_gravity", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "blackhole", dist = 12, radius = 30, height = 16, delay = 0.7, dur = 2.6, every = 0.2, hit = hit(0, 0, 0, 7, 8, 0.3, 0), final = hit(0, 0, 0, 120, 160, 1.4, 70, 18) } },
	},
})
-- 궁극: 태초신권 (무극의 경지에 오른 자만, 천외봉의 시원자에게). 세상이 처음 열리던 때의 주먹
table.insert(Config.Styles, {
	id = "taecho",
	name = "태초신권",
	hanja = "太初神拳",
	icon = "✴",
	color = Color3.fromRGB(255, 245, 215),
	color2 = Color3.fromRGB(140, 200, 255),
	fx = "origin",
	grade = "태초",
	hidden = true,
	secret = true,
	realmReq = 13,
	trialHp = 10, -- 시험의 분신 체력 열 배
	unlockHint = "무극의 경지에 오른 자만이 하늘 끝 봉우리, 천외봉의 시원자를 만난다",
	desc = "하늘과 땅이 갈라지기 전, 세상이 처음 열리던 그 한순간을 담은 주먹. 이 권을 쓰는 자는 땅을 딛지 않고 떠 있으며 마지막 한 주먹에 세상이 유리처럼 깨졌다가 다시 맞춰진다.",
	gimmick = "창세: 네 번 맞힐 때마다 상대 자리에 빛의 결정이 피어나 터진다. 모든 기술 대기 20% 짧음, 몸이 땅에서 떠 있다",
	deflect = 0.3,
	postureMult = 1.6,
	speed = 1.08,
	cdMult = 0.8,
	pulse = { every = 4, kind = "prism", radius = 11, delay = 0.25, name = "창세 결정", dmg = 34, posture = 36, stun = 0.6, kb = 24, up = 10 },
	stance = "stance_origin",
	combo = {
		{ id = "tc1", name = "일원장", pose = "origin_palm_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 17, 14, 0.35, 8) } },
		{ id = "tc2", name = "양의장", pose = "origin_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 17, 14, 0.35, 8) } },
		{ id = "tc3", name = "삼재각", pose = "origin_kick", dur = 0.4, lunge = 2, hits = { hit(0.2, 6, 6, 20, 20, 0.45, 18) } },
		{ id = "tc4", name = "사상권", pose = "origin_punch", dur = 0.46, lunge = 3, hits = { hit(0.2, 8, 5, 26, 30, 0.55, 30) } },
	},
	heavy = { id = "tcH", name = "개천일권", pose = "origin_strike", dur = 0.75, lunge = 4, hits = { hit(0.4, 16, 6, 52, 80, 1.0, 60) } },
	skills = {
		E = { id = "tcE", name = "성운보", desc = "빛이 되어 둘레의 적 사이를 다섯 번 건너뛰며 친다 (그동안 무적)", pose = "origin_step", dur = 0.9, cd = 7, chi = 20,
			mech = { kind = "chainTp", n = 5, range = 30, delay = 0.1, every = 0.14, hit = hit(0, 0, 0, 16, 16, 0.4, 12) } },
		R = { id = "tcR", name = "창세주", desc = "둘레의 적 다섯 아래에서 빛의 결정 기둥이 솟아 하늘로 띄운다", pose = "origin_rise", dur = 1.0, cd = 10, chi = 30,
			mech = { kind = "targets", n = 5, range = 34, delay = 0.4, stagger = 0.08, radius = 7, hit = hit(0, 0, 0, 30, 30, 0.7, 10, 22), fx = "prism" } },
		G = { id = "tcG", name = "천지개벽", desc = "세상이 멈추고 하늘과 땅이 별바다로 바뀐다. 주먹을 쥐면 세상에 금이 가고 내지르면 세상이 유리처럼 깨지며 모든 적이 함께 부서진다", pose = "ult_origin", dur = 3.0, cd = 34, chi = 100, armor = true,
			mech = { kind = "genesis", radius = 60, freeze = 2.6, crackAt = 1.6, breakAt = 2.5, final = hit(0, 0, 0, 180, 240, 1.6, 50, 26) } },
	},
})
-- 정점: 일월신권 (태초신권을 익힌 무극의 고수만, 일월대의 권존에게). 해와 달을 두 손에 쥔 주먹
table.insert(Config.Styles, {
	id = "ilwol",
	name = "일월신권",
	hanja = "日月神拳",
	icon = "☀",
	color = Color3.fromRGB(255, 185, 60),
	color2 = Color3.fromRGB(205, 220, 255),
	fx = "eclipse",
	grade = "지존",
	hidden = true,
	secret = true,
	realmReq = 13,
	styleReq = "taecho",
	trialHp = 10, -- 시험 (권존이 직접 보스로) 체력 열 배
	unlockHint = "태초신권을 익힌 무극의 고수만이 세상 동남쪽 끝 일월대에서 권존을 만난다",
	desc = "권법의 정점. 오른손에 해를, 왼손에 달을 쥐었다. 낮에는 해처럼 태우고 밤에는 달처럼 베며 마지막 한 수에 해와 달을 하나로 겹쳐 하늘을 일식으로 덮는다.",
	gimmick = "일월: 세 번 맞힐 때마다 해와 달이 번갈아 떨어진다 (해는 터지고 달은 벤다). 낮에는 주는 피해 +15%, 밤에는 받는 피해 -15%. 모든 기술 대기 25% 짧음",
	deflect = 0.32,
	postureMult = 1.7,
	speed = 1.1,
	cdMult = 0.75,
	sunMoon = { day = 1.15, night = 0.85 },
	pulse = { every = 3, kind = "eclipse", radius = 12, delay = 0.3, name = "일월", dmg = 40, posture = 40, stun = 0.6, kb = 20, up = 8 },
	stance = "stance_sunmoon",
	combo = {
		{ id = "iw1", name = "일출장", pose = "sun_palm_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 18, 15, 0.35, 8) } },
		{ id = "iw2", name = "월하장", pose = "moon_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 18, 15, 0.35, 8) } },
		{ id = "iw3", name = "일륜각", pose = "sun_wheel", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 6, 22, 22, 0.45, 18, 6) } },
		{ id = "iw4", name = "월인권", pose = "moon_seal", dur = 0.48, lunge = 3, hits = { hit(0.24, 9, 5.5, 28, 34, 0.6, 34) } },
	},
	heavy = { id = "iwH", name = "일월합벽", pose = "eclipse_push", dur = 0.75, lunge = 4, hits = { hit(0.42, 14, 7, 57, 90, 1.0, 60, 10, true) } },
	skills = {
		E = { id = "iwE", name = "만월참", desc = "보름달만 한 빛의 초승달을 던진다. 앞의 모든 적을 꿰뚫고 벤다", pose = "moon_throw", dur = 0.6, cd = 6, chi = 20,
			proj = { speed = 110, life = 0.55, radius = 7, dmg = 40, posture = 40, stun = 0.5, kb = 26, size = 6, pierce = true }, hits = {} },
		R = { id = "iwR", name = "대일강림", desc = "둘레의 적 여섯 머리 위로 작은 해가 떨어져 불기둥이 되어 터진다", pose = "sun_call", dur = 1.0, cd = 9, chi = 30,
			mech = { kind = "targets", n = 6, range = 36, delay = 0.45, stagger = 0.07, radius = 8, hit = hit(0, 0, 0, 36, 34, 0.7, 14, 12), fx = "sun" } },
		G = { id = "iwG", name = "일월동천", desc = "하늘이 밤이 되고 해와 달이 함께 떠오른다. 달빛이 둘레를 베고 해와 달이 겹쳐 일식이 되면 검은 해의 빛살이 모든 적을 꿰뚫은 뒤, 새벽처럼 터진다", pose = "ult_eclipse", dur = 3.4, cd = 34, chi = 100, armor = true,
			mech = { kind = "eclipse", radius = 60, slashes = 5, slashFrom = 0.6, slashEvery = 0.24, slash = hit(0, 0, 0, 16, 16, 0.4, 0),
				bindAt = 1.9, eclipseAt = 2.0, beamAt = 2.55, beam = hit(0, 0, 0, 70, 60, 0.9, 0, 10), finalAt = 3.2, final = hit(0, 0, 0, 220, 280, 1.8, 70, 30) } },
	},
})
-- 바다: 창해신권 (서해 바닷가 창해각의 창해옹에게). 받아 흘리는 태허와 달리, 밀려와 모든 것을 삼키는 파도
table.insert(Config.Styles, {
	id = "changhae",
	name = "창해신권",
	hanja = "滄海神拳",
	icon = "🌊",
	color = Color3.fromRGB(40, 130, 230),
	color2 = Color3.fromRGB(205, 245, 255),
	fx = "ocean",
	grade = "전설",
	desc = "끝없는 바다를 두 손에 담은 권법. 태허유수권이 받아 흘리는 물이라면, 창해신권은 밀려와 모든 것을 삼키는 파도다. 한 번 밀리기 시작하면 끝까지 쓸려 간다.",
	gimmick = "파도: 네 번 맞힐 때마다 상대 자리에서 물기둥이 솟아 둘레를 쓸어 낸다. 모든 공격의 밀어냄 1.3배",
	deflect = 0.24,
	kbMult = 1.3,
	pulse = { every = 4, kind = "tide", radius = 11, delay = 0.25, name = "파도", dmg = 24, posture = 26, stun = 0.5, kb = 34, up = 14 },
	stance = "stance_ocean",
	combo = {
		{ id = "ch1", name = "파랑장", pose = "wave_palm_r", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 4.5, 9, 9, 0.35, 10) } },
		{ id = "ch2", name = "역랑장", pose = "wave_palm_l", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 4.5, 9, 9, 0.35, 10) } },
		{ id = "ch3", name = "소용돌이각", pose = "whirl_kick", dur = 0.42, lunge = 2, hits = { hit(0.22, 0, 7, 11, 12, 0.4, 16, nil, true) } },
		{ id = "ch4", name = "해일권", pose = "tidal_punch", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 5, 17, 22, 0.55, 40) } },
	},
	heavy = { id = "chH", name = "노도격", pose = "billow_strike", dur = 0.7, lunge = 3, hits = { hit(0.36, 10, 6.5, 26, 40, 0.8, 70, 8) } },
	skills = {
		E = { id = "chE", name = "파도타기", desc = "파도를 타고 앞으로 미끄러지며 꿰뚫는다 (무적). 지나간 길에 물보라가 솟아 터진다", pose = "surf_dash", dur = 0.5, cd = 7, chi = 15, lunge = 26, iframes = 0.42,
			hits = { hit(0.15, 6, 4.5, 14, 14, 0.45, 24) },
			mech = { kind = "trail", delay = 0.5, count = 5, radius = 6, hit = hit(0, 0, 0, 16, 16, 0.5, 20, 12), fx = "tide" } },
		R = { id = "chR", name = "해일벽", desc = "앞으로 물의 벽이 차례로 솟아 한 줄을 휩쓸고 맞은 적을 멀리 밀어낸다", pose = "wall_raise", dur = 1.0, cd = 10, chi = 25,
			mech = { kind = "line", count = 8, start = 4, spacing = 4.4, step = 0.05, delay = 0.35, radius = 6, hit = hit(0, 0, 0, 20, 22, 0.6, 40, 16), fx = "tide" } },
		G = { id = "chG", name = "창해일소", desc = "등 뒤의 바다가 일어선다. 하늘을 가리는 해일이 앞으로 밀려가며 모든 적을 휩쓸어 끌고 가고 마지막에 부서지며 거대한 소용돌이가 된다", pose = "ult_tsunami", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "tsunami", delay = 0.5, start = -6, width = 46, depth = 10, speed = 34, dur = 1.8, every = 0.2, hit = hit(0, 0, 0, 10, 10, 0.4, 0), finalRadius = 22, final = hit(0, 0, 0, 90, 120, 1.3, 60, 22) } },
	},
})
-- 정점 둘째: 영겁신권 (태초신권을 익힌 무극의 고수만, 천 개의 계단 위 영겁노인에게). 시간을 쥔 주먹
table.insert(Config.Styles, {
	id = "yeonggeop",
	name = "영겁신권",
	hanja = "永劫神拳",
	icon = "⏳",
	color = Color3.fromRGB(110, 200, 255),
	color2 = Color3.fromRGB(255, 215, 130),
	fx = "time",
	grade = "지존",
	hidden = true,
	secret = true,
	realmReq = 13,
	styleReq = "taecho",
	trialHp = 12,
	unlockHint = "태초신권을 익힌 무극의 고수만이 북서쪽 끝 천 개의 계단 위, 떠 있는 문 앞에서 영겁노인을 만난다",
	desc = "시간을 쥔 주먹. 맞은 자의 시간이 멎고 지나간 주먹이 메아리처럼 되돌아와 다시 친다. 마지막 한 수에 하늘에 거대한 해시계가 열리고 열두 번의 종이 울린다.",
	gimmick = "정지: 다섯 번 맞힐 때마다 상대 둘레의 시간이 1.4초 멎고 메아리가 친다. 모든 기술 대기 30% 짧음, 동작 +10%",
	deflect = 0.3,
	postureMult = 1.6,
	speed = 1.1,
	cdMult = 0.7,
	pulse = { every = 5, kind = "time", radius = 12, delay = 0.35, name = "시간 정지", dmg = 44, posture = 44, stun = 1.4, kb = 0, up = 0 },
	stance = "stance_time",
	combo = {
		{ id = "yg1", name = "찰나장", pose = "time_palm_r", dur = 0.27, lunge = 3, hits = { hit(0.11, 6, 4.5, 17, 15, 0.35, 8) } },
		{ id = "yg2", name = "순간장", pose = "time_palm_l", dur = 0.27, lunge = 3, hits = { hit(0.11, 6, 4.5, 17, 15, 0.35, 8) } },
		{ id = "yg3", name = "회귀각", pose = "rewind_kick", dur = 0.4, lunge = 2, hits = { hit(0.2, 6, 6, 21, 22, 0.45, 16) } },
		{ id = "yg4", name = "정시권", pose = "hour_punch", dur = 0.46, lunge = 3, hits = { hit(0.22, 9, 5.5, 28, 34, 0.6, 32) } },
	},
	heavy = { id = "ygH", name = "영겁일격", pose = "hour_strike", dur = 0.75, lunge = 4, hits = { hit(0.4, 14, 7, 56, 92, 1.1, 60, 8, true) } },
	skills = {
		E = { id = "ygE", name = "역행보", desc = "앞으로 꿰뚫고 지나간 뒤 (무적), 0.6초 뒤 시간이 거꾸로 돌아 제자리로 되돌아오며 지나온 길의 적을 다시 벤다", pose = "rewind_step", dur = 0.5, cd = 6, chi = 20, lunge = 24, iframes = 0.45,
			hits = { hit(0.15, 6, 4.5, 26, 24, 0.5, 10) },
			mech = { kind = "rewind", delay = 0.6, radius = 6, hit = hit(0, 0, 0, 34, 30, 0.6, 8) } },
		R = { id = "ygR", name = "정지된 시간", desc = "앞에 시간이 멎은 구역을 2초 연다. 안의 적은 꼼짝 못 하고 째깍일 때마다 베인다", pose = "stop_palm", dur = 0.9, cd = 9, chi = 30,
			mech = { kind = "zone", dist = 10, radius = 13, dur = 2, every = 0.25, delay = 0.25, hit = hit(0, 0, 0, 8, 10, 0.45, 0), fx = "time" } },
		G = { id = "ygG", name = "만겁귀환", desc = "하늘에 거대한 해시계가 열리고 시곗바늘이 거꾸로 돈다. 둘레의 모든 적의 시간이 멎고 열두 번의 종이 울릴 때마다 베이며 자정에 시간이 깨진다", pose = "ult_clock", dur = 3.2, cd = 32, chi = 100, armor = true,
			mech = { kind = "clock", radius = 55, delay = 0.6, bells = 12, every = 0.17, hit = hit(0, 0, 0, 20, 18, 0.3, 0), final = hit(0, 0, 0, 200, 260, 1.6, 60, 24) } },
	},
})
-- 불: 열화신권 (붉은 황야 동쪽 불 제단의 염백에게). 맞은 자에게 불이 붙는다
table.insert(Config.Styles, {
	id = "yeolhwa",
	name = "열화신권",
	hanja = "烈火神拳",
	icon = "🔥",
	color = Color3.fromRGB(255, 105, 30),
	color2 = Color3.fromRGB(255, 225, 120),
	fx = "fire",
	grade = "전설",
	desc = "타오르는 불꽃을 주먹에 담았다. 맞은 자는 불이 붙어 계속 타고 불붙은 적에게 꽂는 강타는 터진다.",
	gimmick = "연소: 맞힌 적이 3초 동안 불탄다 (0.5초마다 피해). 불타는 적에게 강타(Z)를 꽂으면 폭발해 둘레까지 태운다",
	deflect = 0.2,
	burn = { dur = 3, every = 0.5, dmg = 5 },
	stance = "stance_fire",
	combo = {
		{ id = "yh1", name = "화염장", pose = "fire_jab_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4, 10, 9, 0.35, 8) } },
		{ id = "yh2", name = "염조권", pose = "fire_jab_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4, 10, 9, 0.35, 8) } },
		{ id = "yh3", name = "화륜각", pose = "flame_wheel", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 5.5, 13, 14, 0.4, 14, 8) } },
		{ id = "yh4", name = "열화권", pose = "blaze_punch", dur = 0.48, lunge = 4, hits = { hit(0.24, 8, 5, 19, 24, 0.55, 34) } },
	},
	heavy = { id = "yhH", name = "폭염추", pose = "blaze_hammer", dur = 0.7, lunge = 3, hits = { hit(0.36, 8, 6.5, 28, 40, 0.8, 50, 6, true) }, ignite = { radius = 11, dmg = 30, posture = 30 } },
	skills = {
		E = { id = "yhE", name = "화룡보", desc = "불길이 되어 앞으로 꿰뚫고 지나간다 (무적). 지나간 길에 불기둥이 솟는다", pose = "flame_dash", dur = 0.45, cd = 7, chi = 15, lunge = 24, iframes = 0.4,
			hits = { hit(0.15, 6, 4.5, 14, 12, 0.4, 16) },
			mech = { kind = "trail", delay = 0.45, count = 5, radius = 6, hit = hit(0, 0, 0, 16, 14, 0.5, 10, 10), fx = "fire" } },
		R = { id = "yhR", name = "염화폭풍", desc = "앞쪽 부채꼴로 불길을 1.2초 동안 내뿜는다 (맞은 적은 불탄다)", pose = "fire_breath_palm", dur = 1.2, cd = 10, chi = 25,
			mech = { kind = "cone", range = 20, angle = 70, delay = 0.2, dur = 1.2, every = 0.2, hit = hit(0, 0, 0, 7, 8, 0.3, 6), fx = "fire" } },
		G = { id = "yhG", name = "열화천멸", desc = "땅이 갈라져 용암이 둘레의 모든 적 발밑으로 흐르고 적마다 불기둥이 솟는다. 마지막에 내 자리에서 화산이 터진다", pose = "ult_volcano", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "eruption", radius = 32, delay = 0.6, stagger = 0.08, pillar = hit(0, 0, 0, 48, 40, 0.8, 20, 30), finalAt = 1.7, finalRadius = 18, final = hit(0, 0, 0, 110, 130, 1.3, 60, 25) } },
	},
})
-- 비무: 무쌍신권 (비무대에서 백 번 이긴 자에게). 사람을 이기기 위해 다듬어진 주먹
table.insert(Config.Styles, {
	id = "musang",
	name = "무쌍신권",
	hanja = "無雙神拳",
	icon = "⚔",
	color = Color3.fromRGB(230, 50, 60),
	color2 = Color3.fromRGB(240, 240, 255),
	fx = "duel",
	grade = "신화",
	hidden = true,
	unlockHint = "배틀그라운드에서 백 명을 쓰러뜨린 자만이 강호 제일의 비무 권법을 얻는다",
	desc = "배틀그라운드에서 백 명을 쓰러뜨린 자의 주먹. 화려함 없이 오직 상대를 꺾는 데만 다듬어졌다. 적을 쓰러뜨릴 때마다 숨이 돌아온다.",
	gimmick = "무쌍: 사람을 상대로 주는 피해 +20%. 적을 쓰러뜨릴 때마다 체력 10%와 내공 20을 되찾는다. 흘리기 판정이 넓다",
	deflect = 0.3,
	pvpDmg = 1.2,
	killHeal = 0.1,
	stance = "stance_duel",
	combo = {
		{ id = "ms1", name = "선수", pose = "jab_l", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 4, 12, 12, 0.35, 6) } },
		{ id = "ms2", name = "결수", pose = "punch_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4, 13, 13, 0.35, 8) } },
		{ id = "ms3", name = "회선퇴", pose = "roundhouse", dur = 0.4, lunge = 2, hits = { hit(0.2, 6, 5, 16, 18, 0.45, 20) } },
		{ id = "ms4", name = "단수", pose = "uppercut", dur = 0.45, lunge = 3, hits = { hit(0.22, 6, 4.5, 22, 28, 0.6, 10, 30) } },
	},
	heavy = { id = "msH", name = "필살권", pose = "punch_r_heavy", dur = 0.6, lunge = 4, hits = { hit(0.28, 7, 5, 34, 50, 0.8, 50) } },
	skills = {
		E = { id = "msE", name = "일기당천", desc = "번개처럼 파고들며 앞의 적을 모두 베고 지나간다 (무적)", pose = "dash_strike", dur = 0.45, cd = 6, chi = 15, lunge = 24, iframes = 0.4,
			hits = { hit(0.15, 6, 5, 24, 24, 0.5, 20) } },
		R = { id = "msR", name = "무쌍난무", desc = "제자리에서 사방으로 주먹과 발을 퍼붓는다 (1.2초)", pose = "whirl", dur = 1.2, cd = 9, chi = 25,
			mech = { kind = "zone", at = "self", radius = 10, dur = 1.2, every = 0.15, delay = 0.1, hit = hit(0, 0, 0, 7, 9, 0.3, 4), fx = "duel" } },
		G = { id = "msG", name = "천하무쌍", desc = "빛의 울타리가 둘레를 가두고 모든 적을 한가운데로 끌어당긴다. 여덟 번 몰아친 뒤 마지막 한 주먹으로 하늘 높이 쳐올린다", pose = "ult_spin", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "arena", radius = 26, delay = 0.5, strikeCount = 8, every = 0.15, strikeRadius = 14, hit = hit(0, 0, 0, 16, 16, 0.4, 0), finalAt = 1.9, final = hit(0, 0, 0, 120, 150, 1.3, 20, 45) } },
	},
})
-- 천상계의 숨은 권법: 아공신권 (금 간 허공의 아공선인에게). 공간을 접고 찢는 주먹
table.insert(Config.Styles, {
	id = "agong",
	name = "아공신권",
	hanja = "亞空神拳",
	icon = "🌌",
	color = Color3.fromRGB(70, 30, 140),
	color2 = Color3.fromRGB(140, 255, 230),
	fx = "subspace",
	grade = "지존",
	hidden = true,
	secret = true,
	realmReq = 14,
	unlockHint = "천상계 어딘가, 허공에 금이 간 작은 섬. 보이지 않는 다리를 건넌 반선의 고수만이 아공선인을 만난다",
	desc = "공간의 틈에 사는 노인의 주먹. 주먹이 닿는 곳마다 공간이 접히고 오의를 펼치면 그 자리에 바깥과 끊긴 공간이 열린다.",
	gimmick = "틈새: 뒤에서 치면 1.4배. 기술 대기 15% 짧고 회피를 두 번 이어 쓴다",
	deflect = 0.3,
	backstab = 1.4,
	cdMult = 0.85,
	dashCharges = 2,
	stance = "stance_subspace",
	combo = {
		{ id = "ag1", name = "접은 손", pose = "void_palm_r", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 4, 13, 12, 0.35, 6) } },
		{ id = "ag2", name = "틈새 손", pose = "void_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4, 14, 13, 0.35, 8) } },
		{ id = "ag3", name = "공간 돌려차기", pose = "back_spin_kick", dur = 0.42, lunge = 2, hits = { hit(0.22, 6.5, 5, 18, 20, 0.45, 22) } },
		{ id = "ag4", name = "허공 원장", pose = "void_circle", dur = 0.45, lunge = 3, hits = { hit(0.24, 6, 5, 24, 28, 0.6, 12, 26) } },
	},
	heavy = { id = "agH", name = "공간 밀치기", pose = "void_push", dur = 0.6, lunge = 4, hits = { hit(0.28, 8, 5.5, 36, 50, 0.8, 55) } },
	skills = {
		E = { id = "agE", name = "공간 접기", desc = "공간을 접어 가장 가까운 적의 등 뒤로 나타나 친다 (치명타)", pose = "shadow_heel", dur = 0.5, cd = 6, chi = 15, teleport = 30,
			hits = { hit(0.2, 6, 4.5, 26, 24, 0.6, 20) } },
		R = { id = "agR", name = "공간 균열", desc = "앞의 공간을 찢어 1.5초 동안 둘레의 적을 빨아들이며 벤다", pose = "void_gather", dur = 0.7, cd = 9, chi = 25,
			mech = { kind = "zone", radius = 11, dist = 10, dur = 1.5, every = 0.15, delay = 0.15, pull = 40, hit = hit(0, 0, 0, 8, 9, 0.3, 0), fx = "subspace" } },
		G = { id = "agG", name = "아공간", desc = "그 자리에 바깥과 끊긴 공간을 연다. 10초 동안 안의 적은 빠져나가지 못하고 사방에서 공간이 베어 든다. 마지막에 공간이 닫히며 터진다", pose = "ult_void", dur = 1.6, cd = 32, chi = 100, armor = true,
			mech = { kind = "subspace", radius = 26, dur = 10, every = 0.4, delay = 0.6, hit = hit(0, 0, 0, 13, 12, 0.3, 0), final = hit(0, 0, 0, 150, 170, 1.4, 30, 45) } },
	},
})
-- 천상계의 권법 (약): 운류장 (천궁 정자의 운류자에게). 구름처럼 밀어내는 손바닥
table.insert(Config.Styles, {
	id = "unryu",
	name = "운류장",
	hanja = "雲流掌",
	icon = "☁",
	color = Color3.fromRGB(190, 220, 255),
	color2 = Color3.fromRGB(255, 255, 255),
	fx = "cloud",
	grade = "상급",
	desc = "구름이 흐르듯 손바닥을 밀어 적을 흩어 놓는다. 세지는 않지만 몸이 가볍고 빠져나가기 좋다.",
	gimmick = "구름 걸음: 회피를 두 번 이어 쓰고 흘리기 판정이 넓다. 손바닥은 적을 멀리 밀어낸다",
	deflect = 0.34,
	dashCharges = 2,
	kbMult = 1.4,
	stance = "stance_cloud",
	combo = {
		{ id = "ur1", name = "운수장", pose = "palm_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 8, 10, 0.35, 10) } },
		{ id = "ur2", name = "류수장", pose = "palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 8, 10, 0.35, 10) } },
		{ id = "ur3", name = "회운장", pose = "circle_palm", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 5.5, 11, 14, 0.45, 18) } },
		{ id = "ur4", name = "추운장", pose = "push_palm", dur = 0.46, lunge = 3, hits = { hit(0.24, 7, 5, 14, 20, 0.55, 32) } },
	},
	heavy = { id = "urH", name = "쌍운장", pose = "double_palm", dur = 0.6, lunge = 4, hits = { hit(0.28, 7.5, 5.5, 21, 34, 0.7, 50) } },
	skills = {
		E = { id = "urE", name = "운보", desc = "구름을 밟듯 앞으로 미끄러지며 지나가는 적을 친다 (무적)", pose = "dash_strike", dur = 0.45, cd = 6, chi = 15, lunge = 18, iframes = 0.35,
			hits = { hit(0.14, 6, 5, 14, 14, 0.45, 26) } },
		R = { id = "urR", name = "운해장", desc = "앞에 구름 소용돌이를 펼쳐 1초 동안 둘레의 적을 친다", pose = "push_palm", dur = 0.6, cd = 9, chi = 25,
			mech = { kind = "zone", radius = 10, dist = 9, dur = 1.0, every = 0.2, delay = 0.15, hit = hit(0, 0, 0, 7, 9, 0.3, 12), fx = "cloud" } },
		G = { id = "urG", name = "만리운해", desc = "발밑에서 구름 바다가 넓게 퍼져 2초 동안 둘레의 모든 적을 친다", pose = "ult_raise", dur = 1.4, cd = 28, chi = 100, armor = true,
			mech = { kind = "zone", at = "self", radius = 18, dur = 2.0, every = 0.2, delay = 0.2, hit = hit(0, 0, 0, 12, 12, 0.35, 16), fx = "cloud" } },
	},
})
-- 천상계의 권법 (강): 성하신권 (성운원 깊은 곳의 성하노군에게). 은하를 끌어내리는 주먹
table.insert(Config.Styles, {
	id = "seongha",
	name = "성하신권",
	hanja = "星河神拳",
	icon = "🌠",
	color = Color3.fromRGB(60, 80, 200),
	color2 = Color3.fromRGB(255, 235, 170),
	fx = "galaxy",
	grade = "태초",
	hidden = true,
	secret = true,
	realmReq = 15,
	trialHp = 10,
	unlockHint = "천상계 성운원의 가장 깊은 곳, 성군의 등 뒤에서 별을 헤아리는 노인. 등선에 오른 자에게만 별의 길을 보여 준다",
	desc = "별의 강을 주먹에 담았다. 주먹이 닿는 곳마다 별빛이 흩어지고 오의를 펼치면 머리 위에 은하가 열려 별이 쏟아진다.",
	gimmick = "성하: 균형을 1.5배로 깎고 기술 대기 20% 짧다",
	deflect = 0.28,
	postureMult = 1.5,
	cdMult = 0.8,
	stance = "stance_galaxy",
	combo = {
		{ id = "sh1", name = "성권", pose = "star_punch_r", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 4.5, 15, 14, 0.35, 8) } },
		{ id = "sh2", name = "월권", pose = "star_punch_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 15, 14, 0.35, 8) } },
		{ id = "sh3", name = "은하장", pose = "galaxy_palm", dur = 0.42, lunge = 2, hits = { hit(0.22, 6.5, 5.5, 20, 24, 0.5, 20) } },
		{ id = "sh4", name = "천성각", pose = "heaven_kick", dur = 0.46, lunge = 3, hits = { hit(0.24, 6.5, 5, 26, 30, 0.6, 12, 30) } },
	},
	heavy = { id = "shH", name = "유성추", pose = "meteor_drop", dur = 0.65, lunge = 4, hits = { hit(0.3, 8, 6, 40, 56, 0.85, 50) } },
	skills = {
		E = { id = "shE", name = "유성 돌진", desc = "유성처럼 꼬리를 끌며 돌진해 앞의 적을 꿰뚫는다 (무적)", pose = "lightning_dash", dur = 0.45, cd = 6, chi = 15, lunge = 26, iframes = 0.4,
			hits = { hit(0.15, 6, 5.5, 28, 28, 0.5, 24) } },
		R = { id = "shR", name = "은하 소용돌이", desc = "둘레에 별의 소용돌이를 일으켜 1.4초 동안 적을 빨아들이며 친다", pose = "void_circle", dur = 0.7, cd = 9, chi = 25,
			mech = { kind = "zone", at = "self", radius = 13, dur = 1.4, every = 0.14, delay = 0.1, pull = 50, hit = hit(0, 0, 0, 9, 10, 0.3, 0), fx = "galaxy" } },
		G = { id = "shG", name = "성하강림", desc = "머리 위에 은하가 열리고 별이 나선을 그리며 스물네 번 쏟아진 뒤 한가운데에서 별이 터진다", pose = "ult_heaven", dur = 3.0, cd = 34, chi = 100, armor = true,
			mech = { kind = "galaxy", radius = 32, delay = 0.8, count = 24, stagger = 0.09, strikeRadius = 7, hit = hit(0, 0, 0, 30, 30, 0.5, 10, 10), finalAt = 3.3, finalRadius = 20, final = hit(0, 0, 0, 160, 180, 1.5, 40, 50) } },
	},
})
-- 중간: 풍신각 (풍신대의 풍백에게)
table.insert(Config.Styles, {
	id = "pungsin",
	name = "풍신각",
	hanja = "風神脚",
	icon = "🌪",
	color = Color3.fromRGB(140, 235, 200),
	color2 = Color3.fromRGB(240, 255, 250),
	fx = "wind",
	grade = "최상급",
	desc = "바람을 차는 다리. 잡을 수도 막을 수도 없는 바람처럼 들어갔다 빠진다. 발끝이 지나간 자리에 바람의 칼이 남는다.",
	gimmick = "질풍: 대시 대기가 짧고(0.6초), 발차기가 바람을 일으켜 더 멀리 날린다 (밀어냄 1.3배)",
	deflect = 0.2,
	dashCd = 0.6,
	speed = 1.08,
	kbMult = 1.3,
	stance = "stance_gale",
	combo = {
		{ id = "ps1", name = "질풍각", pose = "gale_snap", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4, 7, 7, 0.3, 10) } },
		{ id = "ps2", name = "선풍후각", pose = "gale_hook", dur = 0.36, lunge = 2, hits = { hit(0.17, 6, 4.5, 8, 8, 0.35, 12) } },
		{ id = "ps3", name = "쌍비각", pose = "gale_double", dur = 0.44, lunge = 3, hits = { hit(0.14, 6, 4, 6, 6, 0.3, 6, 8), hit(0.28, 6, 4.5, 8, 8, 0.35, 10, 12) } },
		{ id = "ps4", name = "회선풍", pose = "gale_cyclone", dur = 0.5, lunge = 2, hits = { hit(0.24, 0, 8, 12, 14, 0.5, 30, nil, true) } },
	},
	heavy = { id = "psH", name = "풍인각", pose = "gale_blast", dur = 0.6, lunge = 0, proj = { speed = 100, life = 0.5, radius = 5, dmg = 20, posture = 22, stun = 0.6, kb = 40 } },
	skills = {
		E = { id = "psE", name = "질풍보", desc = "바람처럼 꿰뚫고 지나간다 (무적). 지나간 길에 바람의 칼이 남았다 베어 낸다", pose = "gale_dash", dur = 0.45, cd = 7, chi = 15, lunge = 24, iframes = 0.4,
			hits = { hit(0.15, 6, 4, 12, 10, 0.4, 20) },
			mech = { kind = "trail", delay = 0.4, count = 4, radius = 6, hit = hit(0, 0, 0, 14, 12, 0.4, 16, 8) } },
		R = { id = "psR", name = "회오리", desc = "앞에 회오리를 2.5초 세운다. 둘레의 적을 빨아들이며 계속 벤다", pose = "gale_spin", dur = 0.9, cd = 11, chi = 25,
			mech = { kind = "zone", dist = 9, radius = 11, dur = 2.5, every = 0.3, delay = 0.3, pull = 24, hit = hit(0, 0, 0, 5, 8, 0.3, 0), fx = "wind" } },
		G = { id = "psG", name = "풍신강림", desc = "거대한 회오리가 일어 앞으로 나아가며 모든 적을 빨아올리고 끝에서 사방으로 내던진다", pose = "ult_gale", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "tornado", dist = 8, speed = 10, dur = 3.2, every = 0.2, radius = 13, hit = hit(0, 0, 0, 6, 6, 0.3, 0), final = hit(0, 0, 0, 45, 60, 1.0, 0, 0) } },
	},
})
-- 각성 권법 (진): 원래 권법을 완전 각성하고 두 번 깨달은 자가, 각성 시련에서 '각성한 자기 그림자'를 넘으면 얻는다
-- 기술은 원래 권법 그대로 (버전 2): 모든 기술이 더 세고 빛깔이 바뀌고 고유 장치와 오의가 한층 커진다
local function deepCopy(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in pairs(t) do
		out[k] = deepCopy(v)
	end
	return out
end
-- 표 안의 모든 타격(dmg가 있는 표)을 k배로 (기술 이름 id 앞에는 v를 붙여 원래 것과 구별)
local function boostHits(t: any, k: number)
	if type(t) ~= "table" then
		return
	end
	if type(t.dmg) == "number" then
		t.dmg *= k
		if type(t.posture) == "number" then
			t.posture *= 1 + (k - 1) * 0.5
		end
	end
	if type(t.id) == "string" then
		t.id = "v" .. t.id
	end
	for _, v in pairs(t) do
		if type(v) == "table" then
			boostHits(v, k)
		end
	end
end
local function awakened(baseId: string, k: number, over: { [string]: any }): any
	local base
	for _, st in ipairs(Config.Styles) do
		if st.id == baseId then
			base = st
		end
	end
	local v = deepCopy(base)
	v.combo = deepCopy(base.combo)
	boostHits(v.combo, k)
	boostHits(v.heavy, k)
	boostHits(v.skills, k)
	for key, x in pairs(over) do
		v[key] = x
	end
	v.awakenOf = baseId
	v.hidden = true
	table.insert(Config.Styles, v)
	return v
end
-- 각성 조건 (세 권법 모두): 원래 권법 숙련 최대 + 깨달음 두 번 + 무극 경지 + 은자
Config.AWAKEN_STYLE = { realm = 10, coins = 200000, trialHp = 6 }
do
	local v = awakened("hyeolma", 1.5, {
		id = "hyeolma2", name = "진 혈마신수", hanja = "眞血魔神手", icon = "🩸", grade = "신화",
		color = Color3.fromRGB(240, 20, 50), color2 = Color3.fromRGB(255, 205, 110),
		lifesteal = 0.03,
		unlockHint = "혈마신수를 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 피에 물든 자기 그림자를 넘어라",
		desc = "혈마의 손이 주인을 알아보고 깨어났다. 손톱 끝의 피가 금빛으로 끓는다. 혈마신수의 모든 기술이 그대로, 그러나 한층 더 깊고 붉다.",
		gimmick = "진 흡혈: 준 피해의 3%를 되찾는다 (광란 중엔 1.5배, 1초에 최대 체력의 5%까지). 모든 기술 1.5배. 진 혈마강림: 더 큰 혈마가 여섯 번 찢고 광란 10초",
	})
	local G = v.skills.G
	G.buff = { kind = "frenzy", dur = 10 }
	G.desc = "등 뒤로 하늘을 가릴 만큼 거대한 혈마가 솟아 손톱으로 적들을 여섯 번 찢고 포효한다. 그 뒤 10초 광란 (동작 ×1.2, 흡혈 1.5배)"
	local strike = G.mech.strikes[1].hit
	G.mech.dur = 5
	G.mech.scale = 1.35
	G.mech.strikes = {}
	for i = 0, 5 do
		table.insert(G.mech.strikes, { t = 0.9 + i * 0.5, at = "targets", n = 4, radius = 10, hit = strike })
	end
	table.insert(G.mech.strikes, { t = 4.2, at = "around", radius = 28, hit = hit(0, 0, 0, 110, 140, 1.4, 70, 14) })
end
do
	local v = awakened("cheonryong", 1.5, {
		id = "cheonryong2", name = "진 천룡파천장", hanja = "眞天龍破天掌", icon = "🐲", grade = "신화",
		color = Color3.fromRGB(255, 195, 60), color2 = Color3.fromRGB(255, 248, 215),
		charge = 1.0,
		unlockHint = "천룡파천장을 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 금빛 용을 두른 자기 그림자를 넘어라",
		desc = "푸른 용이 허물을 벗고 금빛 진룡이 되었다. 장풍은 더 빨리 모이고 땅을 뚫고 나오는 용은 하늘을 다 덮는다.",
		gimmick = "진 용기: 1초면 장풍이 가득 모인다. 모든 기술 1.5배. 진 진룡강림: 거대한 금룡이 다섯 번 내리꽂히고 더 큰 숨을 뿜는다",
	})
	local G = v.skills.G
	G.desc = "땅을 뚫고 거대한 금룡이 솟아 적에게 다섯 번 내리꽂히고 마지막에 앞으로 하늘을 가르는 용의 숨을 뿜는다"
	local strike = G.mech.strikes[1].hit
	local breath = G.mech.strikes[#G.mech.strikes].hit
	G.mech.dur = 3.6
	G.mech.scale = 1.4
	G.mech.strikes = {}
	for i = 0, 4 do
		table.insert(G.mech.strikes, { t = 0.9 + i * 0.4, at = "targets", n = 1, radius = 11, hit = strike })
	end
	table.insert(G.mech.strikes, { t = 3.1, at = "front", dist = 18, radius = 22, hit = breath })
end
do
	local v = awakened("byeokryeok", 1.5, {
		id = "byeokryeok2", name = "진 벽력신권", hanja = "眞霹靂神拳", icon = "🌩", grade = "신화",
		color = Color3.fromRGB(175, 110, 255), color2 = Color3.fromRGB(235, 228, 255),
		chargeEvery = 4, chainDmg = 22, chainRange = 22,
		unlockHint = "벽력신권을 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 보랏빛 벼락이 된 자기 그림자를 넘어라",
		desc = "노란 벼락이 보랏빛 천뢰가 되었다. 주먹이 닿기 전에 소리가 먼저 터지고 연쇄 번개가 더 멀리 더 세게 튄다.",
		gimmick = "진 전하: 네 번 맞히면 연쇄 천뢰 (더 넓고 더 세다). 모든 기술 1.5배. 진 뇌신화: 열한 번 튀고 하늘이 크게 갈라진다",
	})
	local G = v.skills.G
	G.desc = "몸이 보랏빛 천뢰가 되어 적에서 적으로 열한 번 튄다. 닿을 때마다 벼락이 떨어지고 마지막에 하늘이 크게 갈라진다"
	G.mech.n = 11
	G.mech.finalRadius = 26
end

------------------------------------------------------------------------
-- 1.9판: 새 각성 권법 셋. 원래 권법을 그대로 키운 진 권법(혈마·천룡·벽력)과 달리, 기술도 고유 장치도 새로 짰다
-- 조건: 원래 권법 숙련 최대 + 깨달음 두 번 + 무극 경지 + 은자 + 환생 한 번 (rebirthReq) → 각성 시련
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "geumgang2", name = "진 금강불괴신공", hanja = "眞金剛不壞神功", icon = "🗿", grade = "신화",
	color = Color3.fromRGB(255, 176, 40), color2 = Color3.fromRGB(255, 250, 225), fx = "gold",
	awakenOf = "geumgang", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "불괴금강신권을 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 금빛 불상이 된 자기 그림자를 넘어라",
	desc = "환생한 몸에 금강이 박혔다. 온몸이 무기다. 맞을수록 단단해지고 쌓인 충격은 땅을 울리며 되돌아간다.",
	gimmick = "불괴: 받는 피해 30% 감소. 여덟 번 맞을 때마다 (막아도 센다) 몸에서 금강 진동이 저절로 터져 둘레를 날린다. 오의 만불조종: 하늘에서 거대한 금빛 손바닥이 내려와 땅을 누른다",
	deflect = 0.2, speed = 0.92, hurtTaken = 0.7, armorWhileAttacking = 0.8,
	hurtPulse = { every = 8, radius = 16, dmg = 38, posture = 60, stun = 0.8, kb = 40, up = 14, name = "불괴진동" },
	stance = "stance_geumgang",
	combo = {
		{ id = "gk1", name = "항마장", pose = "buddha_palm", dur = 0.48, lunge = 3, hits = { hit(0.2, 6, 5, 17, 18, 0.45, 16, nil, true) } },
		{ id = "gk2", name = "금강주", pose = "elbow_r", dur = 0.46, lunge = 3, hits = { hit(0.2, 5, 4.5, 17, 18, 0.45, 16) } },
		{ id = "gk3", name = "천근각", pose = "grav_stomp", dur = 0.55, lunge = 1, hits = { hit(0.26, 3, 8, 15, 22, 0.55, 22, 10, true) } },
		{ id = "gk4", name = "불괴추", pose = "hammer_down", dur = 0.68, lunge = 3, hits = { hit(0.34, 6, 7, 30, 40, 0.8, 30, 18, true) } },
	},
	heavy = { id = "gkH", name = "금강파산권", pose = "punch_r_heavy", dur = 0.75, lunge = 6, hits = { hit(0.36, 8, 6.5, 36, 55, 0.9, 60) }, chargeMult = 1.8 },
	skills = {
		E = { id = "gkE", name = "금강반탄", desc = "1.2초 동안 금빛 종이 몸을 덮는다. 그동안 받는 모든 공격을 튕겨 되돌리고 끝에 종이 울려 둘레를 친다", pose = "brace", dur = 0.6, cd = 11, chi = 25,
			mech = { kind = "reflect", dur = 1.2, radius = 14, hit = hit(0, 0, 0, 22, 30, 0.6, 30), wave = hit(0, 0, 0, 28, 40, 0.8, 40, 12) } },
		R = { id = "gkR", name = "항마금강저", desc = "땅을 내리찍으면 앞으로 금강저 일곱 개가 차례로 솟아 길을 가르고 적을 띄운다", pose = "grav_hammer", dur = 0.8, cd = 10, chi = 25,
			mech = { kind = "line", count = 7, start = 5, spacing = 4.6, step = 0.07, delay = 0.35, radius = 6, hit = hit(0, 0, 0, 26, 30, 0.6, 18, 26), fx = "gold" } },
		G = { id = "gkG", name = "만불조종", desc = "하늘이 갈라지며 산만 한 금빛 손바닥이 내려와 둘레의 땅을 누른다. 눌린 적은 오래 묶이고 땅이 세 번 울린다", pose = "ult_buddha", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "palm", radius = 26, delay = 1.0, hit = hit(0, 0, 0, 120, 150, 1.6, 10, -10), quake = hit(0, 0, 0, 24, 30, 0.5, 20, 14), quakes = 3, every = 0.35 } },
	},
})
table.insert(Config.Styles, {
	id = "muyeong2", name = "진 무영귀각", hanja = "眞無影鬼脚", icon = "👤", grade = "신화",
	color = Color3.fromRGB(110, 60, 220), color2 = Color3.fromRGB(215, 200, 255), fx = "shadow",
	awakenOf = "muyeong", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "무영귀각을 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 그림자뿐인 자기 그림자를 넘어라",
	desc = "환생하고 나니 그림자가 따로 걷는다. 내 발이 닿은 곳에 한 박자 늦게 그림자의 발이 또 닿는다. 상대는 두 번 맞고도 한 번 본다.",
	gimmick = "영각: 연타·강타가 맞을 때마다 그림자가 한 박자 뒤 같은 자리를 한 번 더 찬다 (45%). 대시 세 번, 등 뒤를 차면 1.7배. 오의 백귀야행: 그림자 여덟이 둘레를 가로지르며 짓밟는다",
	deflect = 0.2, speed = 1.12, backstab = 1.7, dashCharges = 3, shadowEcho = 0.45,
	stance = "stance_muyeong",
	combo = {
		{ id = "mk1", name = "영각", pose = "side_kick", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4, 9, 8, 0.3, 6) } },
		{ id = "mk2", name = "쌍영각", pose = "roundhouse", dur = 0.36, lunge = 2, hits = { hit(0.12, 6, 4.5, 6, 6, 0.25, 4), hit(0.24, 6, 4.5, 6, 6, 0.3, 8) } },
		{ id = "mk3", name = "귀선퇴", pose = "whirl_kick", dur = 0.42, lunge = 2, hits = { hit(0.2, 5, 6, 11, 10, 0.4, 12, nil, true) } },
		{ id = "mk4", name = "낙귀각", pose = "axe_kick", dur = 0.5, lunge = 3, hits = { hit(0.26, 6, 4.5, 18, 22, 0.55, 8, 24) } },
	},
	heavy = { id = "mkH", name = "귀영섬각", pose = "flying_kick", dur = 0.5, lunge = 20, iframes = 0.25, hits = { hit(0.22, 7, 5, 24, 26, 0.6, 34) } },
	skills = {
		E = { id = "mkE", name = "영보삼연", desc = "그림자를 밟고 가장 가까운 적 셋의 등 뒤로 차례로 건너뛰며 찬다 (무적, 모두 등 뒤 치명)", pose = "shadow_heel", dur = 0.5, cd = 8, chi = 20,
			mech = { kind = "chainTp", n = 3, range = 30, delay = 0.06, every = 0.16, hit = hit(0, 0, 0, 22, 18, 0.5, 18) } },
		R = { id = "mkR", name = "그림자 감옥", desc = "발밑의 그림자가 둘레로 번져 적들의 발을 붙든다. 1.2초 뒤 그림자가 솟아 한꺼번에 걷어찬다", pose = "point_sky", dur = 0.7, cd = 12, chi = 25,
			mech = { kind = "freeze", delay = 0.2, radius = 16, dur = 1.3, hitAt = 1.2, hit = hit(0, 0, 0, 34, 36, 0.8, 26, 22) } },
		G = { id = "mkG", name = "백귀야행", desc = "세상이 어두워지고 그림자 여덟이 둘레의 땅에서 솟는다. 그림자들이 적들 사이를 엇갈려 가로지르며 열두 번 짓밟고 마지막에 모두 한가운데로 모여 하늘로 걷어찬다 (그동안 무적)", pose = "ult_shadow", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "parade", radius = 24, ghosts = 8, passes = 12, delay = 0.45, every = 0.16, width = 5, hit = hit(0, 0, 0, 14, 14, 0.4, 10), final = hit(0, 0, 0, 90, 110, 1.3, 20, 60), finalRadius = 18 } },
	},
})
table.insert(Config.Styles, {
	id = "taeheo2", name = "진 태허유수장", hanja = "眞太虛流水掌", icon = "🌊", grade = "신화",
	color = Color3.fromRGB(50, 200, 255), color2 = Color3.fromRGB(225, 252, 255), fx = "water",
	awakenOf = "taeheo", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "태허유수장을 완전 각성하고 두 번 깨달은 뒤, 각성 시련에서 물이 된 자기 그림자를 넘어라",
	desc = "몸이 물이 되었다. 흘려 낸 힘이 그대로 물결이 되어 둘레를 덮친다.",
	gimmick = "역류: 흘리기 틈이 넓고 (0.3초), 흘려 낼 때마다 물결이 둘레로 터져 적을 밀어낸다. 오의 천하수류: 물의 용 셋이 나를 감아 돌며 둘레를 휩쓸고 마지막에 한데 모여 앞으로 덮친다",
	deflect = 0.3, speed = 1.05, deflectWave = { radius = 14, dmg = 26, posture = 40, stun = 0.6, kb = 36, up = 8 },
	stance = "stance_taeheo",
	combo = {
		{ id = "tk1", name = "유수장", pose = "wave_palm_r", dur = 0.32, lunge = 2, hits = { hit(0.13, 6, 4.5, 9, 10, 0.35, 8) } },
		{ id = "tk2", name = "역수장", pose = "wave_palm_l", dur = 0.32, lunge = 2, hits = { hit(0.13, 6, 4.5, 9, 10, 0.35, 8) } },
		{ id = "tk3", name = "회류", pose = "circle_palm", dur = 0.4, lunge = 1, hits = { hit(0.18, 4, 7, 10, 12, 0.4, 10, nil, true) } },
		{ id = "tk4", name = "해일장", pose = "double_palm", dur = 0.52, lunge = 3, hits = { hit(0.24, 7, 5.5, 17, 24, 0.55, 40) } },
	},
	heavy = { id = "tkH", name = "만류반탄장", pose = "tide_push", dur = 0.6, lunge = 2, hits = { hit(0.28, 7, 6, 22, 34, 0.65, 55) }, stackDmg = 0.6 },
	skills = {
		E = { id = "tkE", name = "수벽파", desc = "두 손으로 물의 벽을 밀어낸다. 1초 동안 앞쪽 부채꼴로 물결이 계속 밀려가 적을 밀어내고 균형을 깎는다", pose = "push_palm", dur = 0.6, cd = 9, chi = 20,
			mech = { kind = "cone", range = 22, angle = 70, dur = 1.0, every = 0.2, delay = 0.2, hit = hit(0, 0, 0, 8, 16, 0.35, 26), fx = "water" } },
		R = { id = "tkR", name = "용오름", desc = "발밑에서 물기둥이 솟아 둘레의 적을 하늘로 띄운다. 떠오른 적에게 물줄기가 내리꽂힌다", pose = "water_spiral", dur = 0.8, cd = 11, chi = 25,
			mech = { kind = "launch", delay = 0.3, radius = 14, up = 60, stun = 1.4, hitAt = 0.55, hit = hit(0, 0, 0, 30, 30, 0.8, 0, -10) } },
		G = { id = "tkG", name = "천하수류", desc = "물의 용 셋이 몸을 감고 솟아올라 2.6초 동안 둘레를 휘감아 돌며 휩쓴다. 마지막에 셋이 하나로 엉겨 앞으로 거대한 물결이 되어 덮친다", pose = "ult_tide", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "waterDragons", n = 3, radius = 20, dur = 2.6, every = 0.22, delay = 0.3, hit = hit(0, 0, 0, 9, 12, 0.3, 12), final = hit(0, 0, 0, 100, 130, 1.4, 70, 18), finalDist = 16, finalRadius = 18 } },
	},
})

------------------------------------------------------------------------
-- 2.0판: 새 각성 권법 셋 (열화·창해·풍신). 1.9판의 셋처럼 기술과 고유 장치를 새로 짰다. 각성 사부에게서 각성한다
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "yeolhwa2", name = "진 열화신권", hanja = "眞烈火神拳", icon = "🔥", grade = "신화",
	color = Color3.fromRGB(255, 70, 20), color2 = Color3.fromRGB(255, 235, 150), fx = "fire",
	awakenOf = "yeolhwa", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "열화신권을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 불이 된 자기 그림자를 넘어라",
	desc = "꺼지지 않는 업화. 불붙은 적은 계속 타다가 쓰러지는 순간 터져 곁에 있던 적까지 태운다.",
	gimmick = "업화: 맞힌 적이 4초 동안 더 세게 불탄다. 불타는 적이 쓰러지면 그 자리에서 터져 둘레를 태운다. 오의 화룡천멸: 하늘을 돈 불의 용이 적들에게 내리꽂히고 떨어진 자리가 용암이 되어 터진다",
	deflect = 0.2, speed = 1.05,
	burn = { dur = 4, every = 0.5, dmg = 8 },
	burnBurst = { radius = 11, dmg = 26, posture = 30 },
	stance = "stance_fire",
	combo = {
		{ id = "yk1", name = "업화장", pose = "fire_jab_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
		{ id = "yk2", name = "화염쌍조", pose = "fire_jab_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
		{ id = "yk3", name = "염륜선풍", pose = "flame_wheel", dur = 0.44, lunge = 2, hits = { hit(0.16, 5, 6.5, 9, 9, 0.35, 10, 6, true), hit(0.3, 5, 6.5, 9, 9, 0.35, 12, 8, true) } },
		{ id = "yk4", name = "멸화권", pose = "blaze_punch", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 5.5, 24, 28, 0.6, 38) } },
	},
	heavy = { id = "ykH", name = "업화폭추", pose = "blaze_hammer", dur = 0.72, lunge = 3, hits = { hit(0.36, 8, 7, 34, 46, 0.85, 50, 8, true) }, ignite = { radius = 14, dmg = 40, posture = 40 } },
	skills = {
		E = { id = "ykE", name = "염룡질주", desc = "불길이 되어 앞으로 꿰뚫고 지나간다 (무적). 지나간 길이 한 박자 뒤 불기둥으로 터진다", pose = "flame_dash", dur = 0.45, cd = 7, chi = 15, lunge = 26, iframes = 0.42,
			hits = { hit(0.15, 6, 5, 16, 14, 0.4, 16) },
			mech = { kind = "trail", delay = 0.45, count = 6, radius = 7, hit = hit(0, 0, 0, 22, 18, 0.5, 10, 14), fx = "fire" } },
		R = { id = "ykR", name = "화산주", desc = "땅을 내리쳐 앞으로 불기둥 여덟을 차례로 세운다", pose = "blaze_hammer", dur = 0.9, cd = 10, chi = 25,
			mech = { kind = "line", count = 8, start = 4, spacing = 4.4, step = 0.06, delay = 0.35, radius = 6, hit = hit(0, 0, 0, 24, 22, 0.6, 14, 24), fx = "fire" } },
		G = { id = "ykG", name = "화룡천멸", desc = "몸에서 불의 용이 솟아 하늘을 한 바퀴 돌고 적들에게 네 번 내리꽂힌다. 마지막에 떨어진 자리가 용암이 되어 세 번 터진다", pose = "ult_volcano", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "fireDragon", n = 1, ringRadius = 8, rise = 1.1, riseHit = hit(0, 0, 0, 24, 24, 0.6, 10, 26), range = 40, dives = 4, every = 0.34, diveRadius = 11, hit = hit(0, 0, 0, 44, 40, 0.8, 20, 10), finalRadius = 18, final = hit(0, 0, 0, 90, 110, 1.3, 50, 22), lava = 3, lavaHit = hit(0, 0, 0, 22, 24, 0.5, 10, 16) } },
	},
})
table.insert(Config.Styles, {
	id = "changhae2", name = "진 창해신권", hanja = "眞滄海神拳", icon = "🐋", grade = "신화",
	color = Color3.fromRGB(20, 90, 210), color2 = Color3.fromRGB(190, 240, 255), fx = "ocean",
	awakenOf = "changhae", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "창해신권을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 바다가 된 자기 그림자를 넘어라",
	desc = "한층 깊어진 바다. 파도가 더 자주, 더 깊이 밀려온다.",
	gimmick = "심해: 세 번 맞힐 때마다 상대 자리에서 큰 물기둥이 솟는다 (더 넓고 세다). 밀어냄 1.4배. 오의 심해강림: 땅이 깊은 바다가 되어 적이 가라앉고 거대한 물기둥이 하늘로 쳐올린다",
	deflect = 0.24, kbMult = 1.4,
	pulse = { every = 3, kind = "tide", radius = 14, delay = 0.25, name = "심해 파도", dmg = 30, posture = 30, stun = 0.6, kb = 38, up = 18 },
	stance = "stance_ocean",
	combo = {
		{ id = "cy1", name = "심해장", pose = "wave_palm_r", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 11, 10, 0.35, 12) } },
		{ id = "cy2", name = "역류장", pose = "wave_palm_l", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 11, 10, 0.35, 12) } },
		{ id = "cy3", name = "와류각", pose = "whirl_kick", dur = 0.42, lunge = 2, hits = { hit(0.22, 0, 8, 13, 14, 0.4, 18, nil, true) } },
		{ id = "cy4", name = "대해권", pose = "tidal_punch", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 6, 22, 26, 0.6, 46) } },
	},
	heavy = { id = "cyH", name = "해룡노도", pose = "billow_strike", dur = 0.7, lunge = 3, hits = { hit(0.36, 10, 7, 32, 46, 0.85, 80, 10) } },
	skills = {
		E = { id = "cyE", name = "해류보", desc = "물살을 타고 미끄러져 꿰뚫는다 (무적). 지나간 길에 물기둥이 솟는다", pose = "surf_dash", dur = 0.5, cd = 7, chi = 15, lunge = 28, iframes = 0.44,
			hits = { hit(0.15, 6, 5, 16, 16, 0.45, 26) },
			mech = { kind = "trail", delay = 0.5, count = 6, radius = 7, hit = hit(0, 0, 0, 20, 20, 0.5, 24, 16), fx = "tide" } },
		R = { id = "cyR", name = "해일용권", desc = "발밑에서 물기둥이 솟아 둘레의 적을 하늘로 띄우고 물줄기가 내리꽂힌다", pose = "wall_raise", dur = 0.9, cd = 11, chi = 25,
			mech = { kind = "launch", delay = 0.3, radius = 15, up = 64, stun = 1.4, hitAt = 0.55, hit = hit(0, 0, 0, 34, 34, 0.8, 0, -12) } },
		G = { id = "cyG", name = "심해강림", desc = "앞의 땅이 깊은 바다가 된다. 1.8초 동안 적이 가라앉아 움직이지 못하고 마지막에 한가운데서 거대한 물기둥이 솟아 모두 하늘로 쳐올린다", pose = "ult_tsunami", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "abyss", radius = 24, dist = 6, dur = 1.8, every = 0.3, delay = 0.4, hit = hit(0, 0, 0, 10, 14, 0.3, 0), final = hit(0, 0, 0, 120, 150, 1.4, 20, 70) } },
	},
})
table.insert(Config.Styles, {
	id = "pungsin2", name = "진 풍신각", hanja = "眞風神脚", icon = "🌀", grade = "신화",
	color = Color3.fromRGB(90, 240, 190), color2 = Color3.fromRGB(235, 255, 248), fx = "wind",
	awakenOf = "pungsin", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "풍신각을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 바람이 된 자기 그림자를 넘어라",
	desc = "바람의 칼을 차는 다리. 발끝이 지나간 자리마다 칼날이 남고 그 칼날이 모여 하늘까지 닿는 회오리가 된다.",
	gimmick = "칼바람: 대시 두 번, 대시 대기 0.4초, 밀어냄 1.5배, 더 빠르다. 오의 천풍만검: 바람의 칼날 열둘이 몸을 돌다가 사방으로 쏘아지고 거대한 회오리가 모두 들어 올린다",
	deflect = 0.22, dashCd = 0.4, dashCharges = 2, speed = 1.15, kbMult = 1.5,
	stance = "stance_gale",
	combo = {
		{ id = "pk1", name = "풍인각", pose = "gale_snap", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 4.5, 9, 8, 0.3, 12) } },
		{ id = "pk2", name = "회선풍각", pose = "gale_hook", dur = 0.34, lunge = 2, hits = { hit(0.16, 6, 5, 10, 9, 0.35, 14) } },
		{ id = "pk3", name = "쌍풍비각", pose = "gale_double", dur = 0.42, lunge = 3, hits = { hit(0.14, 6, 4.5, 8, 7, 0.3, 8, 10), hit(0.28, 6, 5, 10, 9, 0.35, 12, 14) } },
		{ id = "pk4", name = "대선풍", pose = "gale_cyclone", dur = 0.5, lunge = 2, hits = { hit(0.24, 0, 9, 16, 18, 0.5, 36, nil, true) } },
	},
	heavy = { id = "pkH", name = "천풍인", pose = "gale_blast", dur = 0.6, lunge = 0, proj = { speed = 120, life = 0.55, radius = 6, dmg = 26, posture = 26, stun = 0.6, kb = 46 } },
	skills = {
		E = { id = "pkE", name = "질풍만보", desc = "바람처럼 꿰뚫고 지나간다 (무적). 지나간 길의 바람 칼날이 한 박자 뒤 베어 낸다", pose = "gale_dash", dur = 0.45, cd = 6, chi = 15, lunge = 28, iframes = 0.42,
			hits = { hit(0.15, 6, 4.5, 14, 12, 0.4, 22) },
			mech = { kind = "trail", delay = 0.4, count = 5, radius = 7, hit = hit(0, 0, 0, 18, 14, 0.4, 18, 10) } },
		R = { id = "pkR", name = "칼바람 회오리", desc = "앞에 칼바람 회오리를 2.5초 세운다. 둘레의 적을 빨아들이며 계속 벤다", pose = "gale_spin", dur = 0.9, cd = 11, chi = 25,
			mech = { kind = "zone", dist = 9, radius = 13, dur = 2.5, every = 0.25, delay = 0.3, pull = 30, hit = hit(0, 0, 0, 7, 9, 0.3, 0), fx = "wind" } },
		G = { id = "pkG", name = "천풍만검", desc = "바람의 칼날 열둘이 몸을 감아 돌며 둘레를 베고 사방으로 쏘아진다. 마지막에 앞에서 하늘까지 닿는 회오리가 모두 들어 올려 내던진다", pose = "ult_gale", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "galeBlades", blades = 12, orbit = 9, spin = 1.2, every = 0.2, delay = 0.3, hit = hit(0, 0, 0, 12, 10, 0.3, 6), range = 24, shoot = hit(0, 0, 0, 34, 30, 0.6, 30, 10), finalRadius = 16, final = hit(0, 0, 0, 90, 110, 1.3, 40, 60) } },
	},
})
-- 2.7판 진 무극신권 (각성): 먹과 붓의 권. 허공에 획을 긋고 땅에 원을 그리고 하늘의 붓이 먹의 꽃을 그린다
table.insert(Config.Styles, {
	id = "mugeuk2", name = "진 무극신권", hanja = "眞無極神拳", icon = "🖌", grade = "신화",
	color = Color3.fromRGB(30, 30, 38), color2 = Color3.fromRGB(255, 214, 120), fx = "void",
	awakenOf = "mugeuk", hidden = true, -- 3.99.14판: 환생 조건을 뺐다 (이야기 「각성 권법」 이 환생 전에 나온다)
	unlockHint = "무극신권을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 먹으로 그린 자기 그림자를 넘어라",
	desc = "붓을 든 무극. 손끝이 지나간 자리에 먹이 번지고 번진 먹이 금빛으로 탄다.",
	gimmick = "먹 번짐: 네 번 맞힐 때마다 상대 발밑에 먹이 번졌다가 금빛으로 터진다. 모든 타격이 균형을 두 배로 깎는다. 오의 무극필: 하늘의 큰 붓이 땅에 먹의 꽃을 그리고 그림이 금빛으로 타오르며 터진다",
	deflect = 0.32, postureMult = 2,
	pulse = { every = 4, kind = "ink", radius = 10, delay = 0.45, name = "먹 번짐", dmg = 32, posture = 40, stun = 0.7, kb = 10, up = 10 },
	stance = "stance_mugeuk",
	combo = {
		{ id = "mq1", name = "묵장", pose = "void_palm_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 15, 16, 0.35, 10) } },
		{ id = "mq2", name = "획장", pose = "void_palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 15, 16, 0.35, 10) } },
		{ id = "mq3", name = "점각", pose = "void_circle", dur = 0.38, lunge = 2, hits = { hit(0.18, 6, 5.5, 18, 22, 0.4, 14) } },
		{ id = "mq4", name = "일필권", pose = "void_push", dur = 0.48, lunge = 3, hits = { hit(0.22, 7, 5.5, 28, 40, 0.6, 40) } },
	},
	heavy = { id = "mqH", name = "낙관", pose = "void_sink", dur = 0.6, lunge = 3, hits = { hit(0.28, 7, 6.5, 40, 70, 0.8, 50, 8, true) } },
	skills = {
		E = { id = "mqE", name = "일획", desc = "팔을 크게 휘둘러 허공에 먹으로 한 획을 긋는다. 앞의 26칸을 가르는 굵은 먹 획이 지나간 적을 베고, 0.5초 뒤 획이 금빛으로 타오르며 한 번 더 터진다", pose = "brush_sweep", dur = 0.5, cd = 7, chi = 18,
			mech = { kind = "inkSlash", length = 26, width = 5, delay = 0.15, hit = hit(0, 0, 0, 24, 34, 0.5, 10), burstAt = 0.5, burst = hit(0, 0, 0, 22, 30, 0.5, 0, 12) } },
		R = { id = "mqR", name = "원상", desc = "붓 끝으로 발밑에 커다란 먹 원을 한 번에 그린다. 원 안의 적은 먹에 붙잡혀 1초 동안 움직이지 못하고 원이 다 그려지면 먹 벽이 솟았다가 금빛으로 무너진다", pose = "brush_circle", dur = 0.8, cd = 11, chi = 26,
			mech = { kind = "enso", radius = 16, draw = 0.55, hold = 1.0, hit = hit(0, 0, 0, 20, 40, 1.0, 0), burstAt = 0.35, burst = hit(0, 0, 0, 34, 44, 0.6, 30, 14) } },
		G = { id = "mqG", name = "무극필", desc = "하늘에 커다란 붓이 나타나 둘레의 땅에 먹의 꽃을 그린다. 소용돌이치는 획 여덟이 차례로 내리그어질 때마다 그 아래의 적을 베고 마지막에 둘레에 원을 둘러 그림 전체가 금빛으로 타오르며 터진다", pose = "ult_taiji", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "inkFlower", radius = 22, strokes = 8, delay = 0.35, every = 0.16, width = 5, hit = hit(0, 0, 0, 30, 50, 0.6, 10), ringAt = 0.3, finalAt = 0.45, finalRadius = 26, final = hit(0, 0, 0, 110, 260, 1.2, 50, 22) } },
	},
})

-- 2.9판 진 매화난무권 (각성): 눈 속에 피는 붉은 매화 (설중매). 초·매화(벚꽃 부채)와 달리 가지와 눈과 매화
awakened("maehwa", 1.5, {
	id = "maehwa2", name = "진 매화난무권", hanja = "眞梅花亂舞拳", icon = "❄", grade = "신화",
	color = Color3.fromRGB(215, 30, 60), color2 = Color3.fromRGB(240, 248, 255), fx = "petal",
	petals = true, petalMax = 20, -- 3.99.14판: 환생 조건을 뺐다
	unlockHint = "매화난무권을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 눈 속에 핀 자기 그림자를 넘어라",
	desc = "한겨울 눈 속에 피는 매화의 권. 손끝이 지나간 자리마다 매화 가지가 뻗고 눈 속에서 꽃이 터진다.",
	gimmick = "설중매: 다섯 번 맞힐 때마다 상대 발밑에 매화 가지가 뻗어 꽃이 피고 터진다 (눈에 덮여 잠깐 굼뜨다). 꽃잎이 차면 강타가 만개. 오의 설중매화: 둘레에 눈이 내리며 붉은 꽃잎이 휘몰아치고 하늘에 거대한 매화가 피어 꽃잎이 쏟아진다",
	deflect = 0.24, speed = 1.2,
	pulse = { every = 5, kind = "plum", radius = 10, delay = 0.35, name = "설중매", dmg = 31, posture = 28, stun = 0.6, kb = 8, up = 8 },
	skills = {
		E = { id = "mxE", name = "설중매", desc = "앞으로 손을 뻗으면 땅을 따라 매화 가지가 24칸 뻗는다. 마디마다 차례로 꽃이 피며 베고 잠시 뒤 가지 전체의 꽃이 한꺼번에 터진다", pose = "plum_flash", dur = 0.55, cd = 7, chi = 18, lunge = 4,
			mech = { kind = "plumBranch", length = 24, nodes = 6, delay = 0.15, step = 0.08, radius = 5.5, hit = hit(0, 0, 0, 22, 20, 0.5, 8), burstAt = 0.45, burst = hit(0, 0, 0, 19, 18, 0.4, 0, 10) } },
		R = { id = "mxR", name = "한매오판", desc = "둘레 다섯 곳에 커다란 매화가 핀다. 꽃이 둘레의 적을 꽃술로 끌어당긴 뒤 눈보라와 함께 터진다 (맞은 적은 1초 굼뜨다)", pose = "petal_spin", dur = 0.8, cd = 11, chi = 25,
			mech = { kind = "plumRing", radius = 13, flowers = 5, delay = 0.3, pull = 26, hold = 0.6, every = 0.2, hit = hit(0, 0, 0, 12, 12, 0.3, 0), burst = hit(0, 0, 0, 36, 34, 0.7, 30, 14), slow = 1 } },
		G = { id = "mxG", name = "설중매화", desc = "둘레에 2초 동안 함박눈이 내리며 붉은 꽃잎이 휘몰아쳐 계속 벤다. 마지막에 하늘에 거대한 매화가 피어 꽃잎이 비처럼 쏟아진다", pose = "ult_bloom", dur = 2.4, cd = 30, chi = 100, armor = true,
			mech = { kind = "plumSnow", radius = 24, dur = 2.0, every = 0.25, delay = 0.3, hit = hit(0, 0, 0, 11, 10, 0.3, 0), finalRadius = 26, final = hit(0, 0, 0, 132, 140, 1.3, 40, 30) } },
	},
})
-- 2.9판 진 취팔선권 (각성): 술 취한 신선. 달빛 아래 호리병을 든 취선. 초·취(소주병 난타)와 달리 술의 강과 여덟 신선
awakened("chwi", 1.5, {
	id = "chwi2", name = "진 취팔선권", hanja = "眞醉八仙拳", icon = "🏺", grade = "신화",
	color = Color3.fromRGB(200, 120, 255), color2 = Color3.fromRGB(255, 225, 150), fx = "drunk",
	dodgeChance = 0.3, weakBlock = 1.4, -- 3.99.14판: 환생 조건을 뺐다
	unlockHint = "취팔선권을 완전 각성하고 두 번 깨달은 뒤, 각성 사부를 찾아가 술에 취한 자기 그림자를 넘어라",
	desc = "여덟 신선이 함께 취한 권. 호리병의 술이 강이 되어 흐르고 비틀거리는 걸음 하나하나가 신선의 걸음이 된다.",
	gimmick = "취선: 30% 확률로 공격을 저절로 피한다. 네 번 맞힐 때마다 상대 자리에서 술이 튀어 어지럽힌다. 오의 팔선강림: 여덟 신선의 그림자가 둘레에 나타나 차례로 덮치고 하늘에서 거대한 호리병이 내리꽂힌다",
	deflect = 0.22,
	pulse = { every = 4, kind = "wine", radius = 9, delay = 0.25, name = "술 튐", dmg = 22, posture = 26, stun = 0.8, kb = 10, up = 6 },
	skills = {
		E = { id = "cxE", name = "취월삼보", desc = "비틀비틀 세 걸음, 좌우로 크게 휘청이며 9칸씩 뛰어든다 (무적). 내려설 때마다 둘레를 걷어찬다", pose = "drunk_low", dur = 0.7, cd = 7, chi = 18, iframes = 0.6,
			mech = { kind = "drunkZig", hops = 3, dist = 9, every = 0.18, radius = 7, hit = hit(0, 0, 0, 16, 16, 0.5, 20, 8) } },
		R = { id = "cxR", name = "주천강", desc = "호리병을 기울여 앞으로 술의 강을 쏟는다. 2초 동안 강 위의 적은 굼뜨고 젖어 들며 마지막에 강에 불이 붙어 한꺼번에 타오른다", pose = "soju_spray", dur = 0.8, cd = 11, chi = 25,
			mech = { kind = "wineRiver", length = 26, width = 6, dur = 2.0, every = 0.3, delay = 0.25, hit = hit(0, 0, 0, 7, 8, 0.25, 0), burst = hit(0, 0, 0, 30, 30, 0.6, 10, 12) } },
		G = { id = "cxG", name = "팔선강림", desc = "여덟 신선의 그림자가 둘레에 나타나 차례로 가까운 적에게 덮쳐 든다. 마지막에 하늘에서 거대한 호리병이 내리꽂혀 술 물결이 사방으로 터진다", pose = "drunk_sway", dur = 2.4, cd = 30, chi = 100, armor = true,
			mech = { kind = "eightImmortals", n = 8, radius = 12, delay = 0.35, every = 0.18, range = 30, hit = hit(0, 0, 0, 30, 30, 0.6, 20, 10), finalAt = 0.45, finalRadius = 18, final = hit(0, 0, 0, 110, 130, 1.3, 50, 25) } },
	},
})

------------------------------------------------------------------------
-- 2.0판: 각성 오의 여섯을 새로 (원래 오의를 키운 것이 아니라, 전혀 다른 장치로)
------------------------------------------------------------------------
do
	local NEW_G: { [string]: any } = {
		hyeolma2 = { id = "vhmG", name = "혈해만마", desc = "발밑이 피의 바다가 된다. 피에서 마수의 손톱이 열두 번 솟아 적들을 찢고 (찢을 때마다 체력이 돌아온다), 마지막에 바다가 핏빛 소용돌이 기둥으로 솟아 터진다. 그 뒤 10초 광란", pose = "ult_blood", dur = 1.8, cd = 30, chi = 100, armor = true, buff = { kind = "frenzy", dur = 10 },
			mech = { kind = "bloodSea", radius = 26, delay = 0.45, claws = 12, every = 0.18, clawRadius = 7, heal = 0.006, hit = hit(0, 0, 0, 26, 24, 0.6, 10, 18), final = hit(0, 0, 0, 110, 140, 1.4, 50, 30) } },
		cheonryong2 = { id = "vcrG", name = "구룡승천", desc = "땅을 뚫고 금룡 아홉이 둘레에서 솟아 하늘로 감아 오른다. 하늘을 돈 용들이 적들에게 하나씩 내리꽂히고 마지막에 한가운데로 모여 터진다", pose = "ult_dragon", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "nineDragons", n = 9, ringRadius = 14, rise = 1.1, riseHit = hit(0, 0, 0, 24, 24, 0.6, 10, 30), range = 40, dives = 9, every = 0.13, diveRadius = 8, hit = hit(0, 0, 0, 30, 28, 0.7, 20, -6), finalRadius = 22, final = hit(0, 0, 0, 100, 130, 1.4, 60, 24) } },
		byeokryeok2 = { id = "vbkG", name = "뇌정천망", desc = "둘레의 적 열을 보랏빛 번개 그물로 모두 잇는다. 그물이 다섯 번 고동치며 묶인 적을 지지고 마지막에 적마다 천뢰가 떨어진다", pose = "ult_thunder", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "thunderNet", range = 34, n = 10, delay = 0.4, pulses = 5, every = 0.36, hit = hit(0, 0, 0, 16, 16, 0.4, 0), finalRadius = 8, final = hit(0, 0, 0, 70, 90, 1.2, 30, 20) } },
		geumgang2 = { id = "gkG", name = "천수여래", desc = "등 뒤로 팔이 여럿 달린 거대한 금빛 여래가 솟아 적들을 차례로 여덟 번 내리친다. 마지막에 하늘이 갈라지며 산만 한 손바닥이 땅을 누른다", pose = "ult_buddha", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "thousandArms", range = 34, count = 8, delay = 0.7, every = 0.2, armRadius = 8, hit = hit(0, 0, 0, 28, 34, 0.7, 20, -8), radius = 26, palmDelay = 0.9, final = hit(0, 0, 0, 110, 150, 1.6, 10, -10) } },
		muyeong2 = { id = "mkG", name = "무영천살", desc = "세상이 어두워지고 몸이 사라진다. 적들의 몸에 붉은 표식이 하나씩 새겨지고 빛이 돌아오는 순간 모두 한꺼번에 터진다. 마지막에 하늘에서 그림자의 발이 짓밟는다 (그동안 무적)", pose = "ult_shadow", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "shadowKill", range = 36, n = 10, delay = 0.4, every = 0.12, hold = 0.5, hit = hit(0, 0, 0, 60, 60, 1.0, 20, 30), finalRadius = 20, final = hit(0, 0, 0, 80, 110, 1.3, 40, -10) } },
		taeheo2 = { id = "tkG", name = "창해만류", desc = "발밑에 거대한 소용돌이가 일어 적들을 가운데로 빨아들인다. 둘레에 물의 벽이 높이 솟았다가, 마지막에 안쪽으로 한꺼번에 무너져 내린다", pose = "ult_tide", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "maelstrom", radius = 24, dur = 2.4, every = 0.24, delay = 0.3, pull = 34, hit = hit(0, 0, 0, 8, 12, 0.3, 0), final = hit(0, 0, 0, 110, 140, 1.4, 60, 30) } },
	}
	for _, st in ipairs(Config.Styles) do
		local g = NEW_G[st.id]
		if g then
			st.skills.G = g
			st.gimmick = string.gsub(st.gimmick, "진 혈마강림: .*$", "진 오의 혈해만마: 피의 바다에서 마수의 손톱이 열두 번 솟는다")
			st.gimmick = string.gsub(st.gimmick, "진 진룡강림: .*$", "진 오의 구룡승천: 금룡 아홉이 솟아 하늘을 돌고 내리꽂힌다")
			st.gimmick = string.gsub(st.gimmick, "진 뇌신화: .*$", "진 오의 뇌정천망: 번개 그물이 적들을 모두 잇는다")
			st.gimmick = string.gsub(st.gimmick, "오의 만불조종: .*$", "오의 천수여래: 팔이 여럿 달린 금빛 여래가 내리치고 하늘의 손바닥이 누른다")
			st.gimmick = string.gsub(st.gimmick, "오의 백귀야행: .*$", "오의 무영천살: 어둠 속에서 적마다 표식이 새겨지고 한꺼번에 터진다")
			st.gimmick = string.gsub(st.gimmick, "오의 천하수류: .*$", "오의 창해만류: 소용돌이가 빨아들이고 물의 벽이 무너진다")
		end
	end
end

------------------------------------------------------------------------
-- 3.99.85판 진 권법 연타: 예전엔 원래 권법의 연타 몸짓 · 이름을 그대로 물려받아 '기술만 바뀐' 느낌이었다.
--   연타 넷 · 강타 · 띄우기의 이름과 몸짓을 진마다 새로 (때 · 세기는 그대로). 진 천룡파천장 G 는 구룡패천권과 겹쳐 새로
------------------------------------------------------------------------
do
	-- { 연타 1 ~ 4, 강타, 띄우기 } = { 이름, 몸짓 }
	local NEW_COMBO: { [string]: { { string } } } = {
		hyeolma2 = { { "혈랑조", "blood_phantom" }, { "혈귀수", "ghost_palm_l" }, { "혈화선각", "back_spin_kick" }, { "혈해장", "blood_spread" }, { "혈마폭쇄", "karma_smash" }, { "진 혈마천승", "uppercut" } },
		cheonryong2 = { { "용린장", "palm_strike" }, { "반룡수", "dragon_coil" }, { "회룡각", "tornado_kick" }, { "쌍룡장", "double_palm" }, { "항룡일권", "punch_l_heavy" }, { "비룡승천각", "flying_kick" } },
		byeokryeok2 = { { "섬광", "jab_l" }, { "뇌권", "hook_r" }, { "뇌영보", "zigzag" }, { "낙뢰각", "front_kick" }, { "천뢰일권", "punch_r_heavy" }, { "진 뇌정승천", "uppercut" } },
		muyeong2 = { { "영종", "shadow_heel" }, { "귀반권", "spin_backfist" }, { "영회각", "tornado_kick" }, { "귀락각", "dive_kick" }, { "귀영천회", "air_spin" }, { "귀영승천각", "heaven_kick" } },
		taeheo2 = { { "유수", "palm_l" }, { "선류장", "water_spiral" }, { "소용장", "whirl" }, { "노도장", "billow_strike" }, { "수벽장", "wall_raise" }, { "유수승천", "ult_raise" } },
		yeolhwa2 = { { "화권", "punch_r" }, { "염주", "elbow_r" }, { "화염장", "fire_breath_palm" }, { "화산추", "hammer_down" }, { "화산폭", "grav_meteor" }, { "염천승천", "uppercut" } },
		changhae2 = { { "해조장", "palm_r" }, { "노도", "billow_strike" }, { "해각", "front_kick" }, { "해벽장", "wall_raise" }, { "심해일격", "punch_r_heavy" }, { "해룡승천", "dragon_rise" } },
		pungsin2 = { { "풍편각", "side_kick" }, { "선풍각", "tornado_kick" }, { "회풍각", "gale_spin" }, { "월풍각", "crescent_kick" }, { "질풍돌", "gale_dash" }, { "풍신승천각", "flying_kick" } },
		mugeuk2 = { { "일획", "brush_sweep" }, { "원획", "brush_circle" }, { "점묵", "void_point" }, { "귀묵장", "void_gather" }, { "낙묵", "grav_press_r" }, { "무극승천", "ult_raise" } },
		maehwa2 = { { "매엽장", "palm_r" }, { "낙화연", "petal_flurry" }, { "암향보", "fragrance_step" }, { "설매각", "heaven_kick" }, { "매화반권", "spin_backfist" }, { "매화승천각", "front_kick" } },
		chwi2 = { { "주정권", "hook_r" }, { "취주", "elbow_r" }, { "취곤", "drunk_roll" }, { "취선각", "roundhouse" }, { "취중추", "hammer_down" }, { "취선승천", "uppercut" } },
	}
	for _, st in ipairs(Config.Styles) do
		local nc = NEW_COMBO[st.id]
		if nc then
			for i = 1, 4 do
				local mv = st.combo and st.combo[i]
				if mv then
					mv.name, mv.pose = nc[i][1], nc[i][2]
				end
			end
			if st.heavy then
				st.heavy.name, st.heavy.pose = nc[5][1], nc[5][2]
			end
			if st.finisher then
				st.finisher.name, st.finisher.pose = nc[6][1], nc[6][2]
			end
		end
		if st.id == "cheonryong2" then
			st.skills.G = { id = "vcrG", name = "진룡파지", desc = "금룡의 거대한 앞발이 땅을 움켜쥔다. 둘레 18칸의 땅이 발톱 사이로 들려 올라 위의 적이 하늘로 튀어 오르고, 앞발이 그대로 내리눌러 땅을 짓뭉갠 뒤 용의 숨이 앞을 쓴다", pose = "ult_dragon", dur = 1.9, cd = 30, chi = 100, armor = true,
				mech = { kind = "forgeSeq", steps = {
					{ t = 0.3, shape = "circle", at = "self", radius = 18, pull = 16, life = 0.6, vfx = "jlClawGrip", hit = hit(0, 0, 0, 40, 60, 0.6, 0) },
					{ t = 0.8, shape = "circle", at = "self", radius = 18, vfx = "jlEarthLift", hit = hit(0, 0, 0, 50, 60, 0.7, 0, 45) },
					{ t = 1.3, shape = "circle", at = "self", radius = 18, vfx = "jlPawSlam", big = true, hit = hit(0, 0, 0, 90, 130, 1.3, 40, -10) },
					{ t = 1.6, shape = "line", at = "self", length = 30, width = 10, vfx = "jlBreath", hit = hit(0, 0, 0, 50, 70, 0.7, 30, 8) },
				} } }
			st.gimmick = string.gsub(st.gimmick, "진 오의 구룡승천: .*$", "진 오의 진룡파지: 금룡의 앞발이 땅을 움켜쥐어 들어 올렸다가 짓뭉갠다")
		end
	end
end

------------------------------------------------------------------------
-- 2.2판: 각성 권법 아홉의 E·R을 모두 새 장치로 (원래 권법과도, 서로와도 겹치지 않게)
-- 진 열화·진 창해의 오의, 초·벽력신권의 R·오의도 새로 (용 오의 셋, 소용돌이 오의 둘, 벼락 비 둘이 겹쳤다)
------------------------------------------------------------------------
do
	local NEW: { [string]: { [string]: any } } = {
		hyeolma2 = {
			E = { id = "vhmE2", name = "혈침", desc = "손톱 끝의 피를 바늘로 날려 둘레의 적 넷에게 꽂는다. 1초 뒤 바늘이 몸속에서 터지고 터진 만큼 체력을 빨아온다", pose = "blood_phantom", dur = 0.45, cd = 8, chi = 20,
				mech = { kind = "bloodNeedles", n = 4, range = 30, delay = 0.2, mark = 1.0, radius = 5, heal = 0.012, hit = hit(0, 0, 0, 14, 10, 0.3, 0), burst = hit(0, 0, 0, 40, 34, 0.7, 14, 8) } },
			R = { id = "vhmR2", name = "혈마수인", desc = "앞의 땅에서 거대한 피의 손이 솟아 둘레의 적을 움켜쥔다. 세 번 쥐어짜고 마지막에 땅에 내리꽂는다", pose = "blood_spread", dur = 0.9, cd = 12, chi = 25,
				mech = { kind = "bloodGrip", dist = 10, radius = 10, delay = 0.35, squeezes = 3, every = 0.3, hit = hit(0, 0, 0, 16, 16, 0.4, 0), squeeze = hit(0, 0, 0, 14, 16, 0.3, 0), final = hit(0, 0, 0, 52, 60, 1.0, 10, -20) } },
		},
		cheonryong2 = {
			E = { id = "vcrE2", name = "용음", desc = "금룡의 울음을 앞으로 토해낸다. 부채꼴 안의 적이 멀리 날아가고 1초 동안 몸이 굳는다 (막을 수 없다)", pose = "dragon_coil", dur = 0.55, cd = 8, chi = 20,
				mech = { kind = "dragonRoar", range = 22, angle = 80, delay = 0.22, stun = 1.0, hit = hit(0, 0, 0, 26, 40, 0.6, 70, 10, true) } },
			R = { id = "vcrR2", name = "항룡장", desc = "금룡의 머리 모양 장력이 앞으로 길게 뻗어 나가며 닿는 적을 모두 꿰뚫고 끝에서 터진다", pose = "dragon_rise", dur = 0.7, cd = 10, chi = 25,
				mech = { kind = "dragonPalm", delay = 0.2, length = 34, speed = 70, width = 5, hit = hit(0, 0, 0, 34, 34, 0.6, 40), finalRadius = 10, final = hit(0, 0, 0, 40, 40, 0.8, 30, 20) } },
		},
		byeokryeok2 = {
			E = { id = "vbkE2", name = "뇌인진", desc = "땅을 내리쳐 둘레 네 곳에 보랏빛 뇌인을 새긴다. 2.6초 동안 적이 밟으면 벼락이 떨어지고 (뇌인마다 두 번), 끝에 모두 터진다", pose = "thunder_hammer", dur = 0.5, cd = 9, chi = 20,
				mech = { kind = "sigils", n = 4, dist = 9, radius = 4, dur = 2.6, every = 0.2, delay = 0.25, charges = 2, hit = hit(0, 0, 0, 22, 20, 0.6, 6), finalRadius = 7, final = hit(0, 0, 0, 30, 30, 0.7, 20, 10) } },
			R = { id = "vbkR2", name = "섬뢰포", desc = "주먹에 뇌전을 모았다가 앞으로 곧게 쏜다. 한 줄의 적을 모두 꿰뚫고 지나간 줄이 1.2초 동안 지지직 지진다", pose = "thunder_jab", dur = 0.8, cd = 11, chi = 25,
				mech = { kind = "railBeam", delay = 0.4, length = 40, width = 3.2, linger = 1.2, every = 0.3, hit = hit(0, 0, 0, 50, 46, 0.8, 30), tick = hit(0, 0, 0, 8, 8, 0.2, 0) } },
		},
		geumgang2 = {
			E = { id = "gkE2", name = "금강종", desc = "하늘에서 금빛 큰 종이 떨어져 몸을 덮는다 (1.4초 무적). 종이 세 번 울릴 때마다 둘레를 밀어내고 마지막 울림이 가장 크다", pose = "brace", dur = 0.6, cd = 11, chi = 25,
				mech = { kind = "goldenBell", dur = 1.4, rings = 3, every = 0.45, delay = 0.35, radius = 10, hit = hit(0, 0, 0, 18, 26, 0.5, 30), final = hit(0, 0, 0, 40, 50, 1.0, 50, 10) } },
			R = { id = "gkR2", name = "항마저", desc = "금강저를 던진다. 앞으로 날아갔다가 손으로 되돌아오며 가는 길과 오는 길에 한 번씩 친다", pose = "grav_hammer", dur = 0.7, cd = 10, chi = 25,
				mech = { kind = "vajra", delay = 0.25, dist = 26, time = 0.45, radius = 5, hit = hit(0, 0, 0, 30, 34, 0.6, 24) } },
		},
		muyeong2 = {
			E = { id = "mkE2", name = "분영", desc = "양옆에 그림자 분신 둘이 떨어져 나와, 저마다 가까운 적에게 세 번 덮쳐 찬다", pose = "shadow_heel", dur = 0.5, cd = 9, chi = 20,
				mech = { kind = "shadowClones", side = 6, delay = 0.35, waves = 3, every = 0.35, range = 22, radius = 6, hit = hit(0, 0, 0, 20, 18, 0.5, 20, 8) } },
			R = { id = "mkR2", name = "그림자 밟기", desc = "내 그림자만 앞으로 미끄러져 나가며 밟은 적의 그림자를 땅에 꿰맨다 (1.6초 묶임). 그림자 끝으로 몸이 옮겨 가 되돌아 걷어찬다", pose = "point_sky", dur = 0.7, cd = 11, chi = 25,
				mech = { kind = "shadowStep", dist = 24, slide = 0.45, width = 4, pin = 1.6, hit = hit(0, 0, 0, 14, 16, 0.4, 0), final = hit(0, 0, 0, 48, 50, 1.0, 40, 16) } },
		},
		taeheo2 = {
			E = { id = "tkE2", name = "회류환", desc = "물방울 셋이 3초 동안 몸을 감아 돌며 닿는 적을 친다. 끝에 물결로 퍼진다", pose = "push_palm", dur = 0.5, cd = 10, chi = 20,
				mech = { kind = "waterOrbit", n = 3, radius = 8, dur = 3, every = 0.15, gap = 0.45, hit = hit(0, 0, 0, 12, 16, 0.3, 14), final = hit(0, 0, 0, 30, 40, 0.7, 40, 10) } },
			R = { id = "tkR2", name = "간헐천", desc = "가까운 적 여섯의 발밑에서 차례로 뜨거운 물기둥이 솟아 하늘로 쳐올린다", pose = "water_spiral", dur = 0.8, cd = 11, chi = 25,
				mech = { kind = "geysers", n = 6, range = 28, delay = 0.3, every = 0.14, radius = 5, hit = hit(0, 0, 0, 30, 30, 0.9, 0, 48) } },
		},
		yeolhwa2 = {
			E = { id = "ykE2", name = "화륜", desc = "불의 바퀴를 앞으로 굴린다. 닿는 적을 치고 바퀴가 지나간 길이 2초 동안 불탄다", pose = "blaze_punch", dur = 0.45, cd = 8, chi = 20,
				mech = { kind = "fireWheel", dist = 36, time = 0.8, radius = 4.5, trail = 3, burn = 2.0, every = 0.4, hit = hit(0, 0, 0, 26, 22, 0.5, 24, 10), tick = hit(0, 0, 0, 6, 4, 0.1, 0) } },
			R = { id = "ykR2", name = "폭염륜", desc = "솟구쳤다가 내려앉으며 둘레로 불의 고리를 퍼뜨린다. 고리가 지나가는 순간 맞는다", pose = "blaze_hammer", dur = 0.9, cd = 10, chi = 25, jump = 26,
				mech = { kind = "flameRing", delay = 0.5, radius = 20, expand = 0.55, hit = hit(0, 0, 0, 40, 36, 0.7, 40, 14) } },
			G = { id = "ykG2", name = "화산천붕", desc = "앞의 땅이 부풀어 오른다. 적의 발밑마다 용암이 뿜어지고 한가운데에서 화산이 터져 불덩이 열 개가 쏟아진다", pose = "ult_volcano", dur = 1.8, cd = 30, chi = 100, armor = true,
				mech = { kind = "volcano", dist = 8, radius = 26, range = 34, delay = 0.4, vents = 8, every = 0.12, ventRadius = 6, hit = hit(0, 0, 0, 30, 30, 0.6, 10, 30), mainDelay = 0.35, mainRadius = 16, main = hit(0, 0, 0, 100, 130, 1.3, 50, 30), meteors = 10, meteorEvery = 0.13, meteorRadius = 6, meteor = hit(0, 0, 0, 26, 24, 0.5, 16, 8) } },
		},
		changhae2 = {
			E = { id = "cyE2", name = "수포옥", desc = "가까운 적 셋을 물방울 감옥에 가둬 띄운다. 1.6초 동안 지지고 끝에 펑 터진다", pose = "push_palm", dur = 0.5, cd = 9, chi = 20,
				mech = { kind = "bubbles", n = 3, range = 26, delay = 0.25, dur = 1.6, every = 0.4, radius = 7, hit = hit(0, 0, 0, 10, 10, 0.3, 0), tick = hit(0, 0, 0, 8, 10, 0.2, 0), final = hit(0, 0, 0, 40, 40, 0.8, 30, 26) } },
			R = { id = "cyR2", name = "해룡창", desc = "하늘에서 물의 창 일곱이 적들에게 차례로 내리꽂힌다 (적이 없으면 앞으로 한 줄)", pose = "point_sky", dur = 0.8, cd = 10, chi = 25,
				mech = { kind = "waterSpears", count = 7, range = 30, start = 5, spacing = 4.5, delay = 0.3, every = 0.08, radius = 4.5, hit = hit(0, 0, 0, 30, 30, 0.6, 10, -8) } },
			G = { id = "cyG2", name = "고래강림", desc = "발밑에서 거대한 물의 고래가 솟구쳐 앞으로 크게 뛰어오른다. 고래가 땅을 덮치며 떨어지는 자리의 적은 모두 짓눌린다", pose = "ult_tsunami", dur = 1.8, cd = 30, chi = 100, armor = true,
				mech = { kind = "whaleBreach", dist = 30, delay = 0.35, flight = 1.3, launchRadius = 12, launch = hit(0, 0, 0, 40, 40, 0.8, 10, 50), radius = 20, hit = hit(0, 0, 0, 20, 20, 0.4, 10, 10), final = hit(0, 0, 0, 120, 150, 1.4, 60, 20) } },
		},
		pungsin2 = {
			E = { id = "pkE2", name = "회풍", desc = "작은 회오리를 풀어 놓는다. 3초 동안 가까운 적을 쫓아다니며 들어 올리고 끝에 흩어지며 친다", pose = "gale_spin", dur = 0.5, cd = 9, chi = 20,
				mech = { kind = "wanderTornado", radius = 5, seek = 30, speed = 20, dur = 3, every = 0.1, gap = 0.35, hit = hit(0, 0, 0, 10, 10, 0.3, 0, 22), final = hit(0, 0, 0, 30, 30, 0.6, 30, 30) } },
			R = { id = "pkR2", name = "풍압", desc = "솟구친 뒤 하늘의 바람을 끌어내린다. 둘레의 적을 가운데로 빨아들여 땅에 짓누른다 (1.2초 기절)", pose = "gale_spin", dur = 0.9, cd = 11, chi = 25, jump = 30,
				mech = { kind = "downdraft", delay = 0.55, radius = 15, stun = 1.2, hit = hit(0, 0, 0, 40, 46, 0.8, 0, -30) } },
		},
	}
	for _, st in ipairs(Config.Styles) do
		local n = NEW[st.id]
		if n then
			for slot, sk in pairs(n) do
				st.skills[slot] = sk
			end
			st.gimmick = string.gsub(st.gimmick, "오의 화룡천멸: .*$", "오의 화산천붕: 적의 발밑마다 용암이 뿜어지고 화산이 터져 불덩이가 쏟아진다")
			st.gimmick = string.gsub(st.gimmick, "오의 심해강림: .*$", "오의 고래강림: 거대한 물의 고래가 솟구쳤다가 땅을 덮친다")
		end
	end
end

-- 모든 기술을 한 치수 크게 (장치의 반경·범위, 기술 타격의 반경), 맨 타격뿐인 E·R에는 마지막 충격파를 더한다
Config.SKILL_SCALE = 1.25
local RADIUS_KEYS = { radius = true, finalRadius = true, bigRadius = true, geyserRadius = true, outer = true, width = true }
local function widen(t: any, k: number)
	for key, v in pairs(t) do
		if type(v) == "number" and RADIUS_KEYS[key] then
			t[key] = v * k
		elseif key == "range" and type(v) == "number" then
			t[key] = v * (1 + (k - 1) * 0.6)
		end
	end
	for _, st in ipairs(t.strikes or {}) do
		widen(st, k)
	end
end
for _, st in ipairs(Config.Styles) do
	for slot, sk in pairs(st.skills) do
		if sk.mech then
			widen(sk.mech, Config.SKILL_SCALE)
		end
		for _, h in ipairs(sk.hits or {}) do
			h.radius *= 1.15
			h.range *= 1.1
		end
		if sk.proj then
			sk.proj.radius *= 1.2
			sk.proj.size = (sk.proj.size or 3) * 1.3
		end
		-- 허술한 기술 보완: 장치도 장풍도 없는 E·R은 마지막 타격 뒤에 앞쪽으로 충격파가 터진다
		if slot ~= "G" and not sk.mech and not sk.proj and not sk.buff and not sk.counter and sk.hits and #sk.hits > 0 then
			local last = sk.hits[#sk.hits]
			local far = (sk.lunge and sk.lunge >= 12) or sk.teleport ~= nil
			sk.mech = { kind = "shock", delay = last.t + 0.06, dist = 4, radius = far and 11 or 9, hit = hit(0, 0, 0, last.dmg * 0.7 + 6, last.posture * 0.6 + 6, 0.5, 18, 6) }
			sk.desc ..= ". 마지막에 충격파가 둘레를 친다"
		end
	end
end

-- 3.5판 권법 등급: 다섯 단계 (상급 · 전설 · 신화 · 태초 · 윤회). 지존은 나중에 새 권법이 나오면 쓰려고 비워 둔다.
-- 진 (각성) · 초 · 극은 등급이 아니라 권법이 변한 모습이라 예전 그대로 둔다 (진 = 신화, 초 = 초월, 극 = 극).
-- 모습의 한계: 상급·전설 권법은 초 신권까지, 신화 이상 권법은 초와 극까지 변할 수 있다 (FORM_LIMIT)
-- 3.99.28판 제작소 권법 정련 (+1 ~ +10): 단계마다 피해 +3%. 값은 조리법의 part 에서 시작해 단계마다 growth 배 (Config.refineCost)
Config.REFINE = { max = 10, dmg = 0.03, part = 0.2, growth = 1.4 }
Config.GRADE_ORDER = { "상급", "전설", "신화", "태초", "지존", "윤회", "초월", "권왕", "극", "신" }
Config.GRADES = { ["상급"] = 1.0, ["전설"] = 1.5, ["신화"] = 1.8, ["태초"] = 2.5, ["지존"] = 2.75, ["윤회"] = 3.0, ["초월"] = 3.1, ["권왕"] = 3.4, ["극"] = 3.8, ["신"] = 4.3 }
Config.GRADE_COLOR = {
	["상급"] = Color3.fromRGB(120, 190, 255),
	["전설"] = Color3.fromRGB(255, 200, 80),
	["신화"] = Color3.fromRGB(255, 120, 90),
	["태초"] = Color3.fromRGB(190, 225, 255),
	["지존"] = Color3.fromRGB(255, 200, 90),
	["윤회"] = Color3.fromRGB(170, 140, 255),
	["초월"] = Color3.fromRGB(255, 160, 210),
	["권왕"] = Color3.fromRGB(255, 70, 70),
	["극"] = Color3.fromRGB(255, 140, 90),
	["신"] = Color3.fromRGB(255, 238, 170),
}
Config.FORM_LIMIT = { ["상급"] = "초", ["전설"] = "초", ["신화"] = "극", ["태초"] = "극", ["지존"] = "극", ["윤회"] = "극" }
-- 예전 열네 등급 → 다섯 등급 (진·초·극은 그대로)
local GRADE_REMAP = { ["하급"] = "상급", ["중급"] = "상급", ["상급"] = "상급", ["최상급"] = "전설", ["절세"] = "전설", ["전설"] = "전설", ["신화"] = "신화", ["천외천"] = "신화", ["태초"] = "태초", ["지존"] = "태초", ["윤회"] = "윤회", ["권왕"] = "윤회" }
-- 예전 등급 순위 (동작 빠르기·배틀그라운드 몫은 예전 열네 칸 그대로 센다)
local OLD_RANK = { ["하급"] = 1, ["중급"] = 2, ["상급"] = 3, ["최상급"] = 4, ["절세"] = 5, ["전설"] = 6, ["신화"] = 7, ["천외천"] = 8, ["태초"] = 9, ["지존"] = 10, ["윤회"] = 11, ["초월"] = 12, ["권왕"] = 13, ["극"] = 14, ["신"] = 15 }
-- (등급 다시 매기기는 모든 권법이 들어온 뒤, STYLE_BY_ID 바로 앞에서 한다)
function Config.gradeIndex(name: string): number
	return table.find(Config.GRADE_ORDER, name) or 1
end
-- 권법 승급 (깨달음): 숙련 10인 권법을 한 단계씩 끌어올린다 (두 번까지). 경지와 은자가 든다
Config.BREAKTHROUGH = {
	{ realm = 3, coins = 3000, name = "1차 깨달음" },
	{ realm = 7, coins = 20000, name = "2차 깨달음" },
}
-- 그 권법의 등급 (3.5판: 깨달음은 등급을 바꾸지 않고 피해를 올린다)
function Config.styleGrade(style: any, _up: number?): string
	return style.grade
end
-- 깨달음 한 번에 오르는 피해 (예전 등급 두 칸과 비슷하게). 신화는 예전처럼 한 칸만, 태초 이상과 초·극은 오르지 않는다
local BREAK_BONUS = { ["상급"] = { 0.13, 0.26 }, ["전설"] = { 0.13, 0.26 }, ["신화"] = { 0.17, 0.17 } }
-- 3.24판: 후반 권법이 지나치게 셌다. 권법 등급 배율은 공격에 g^0.55, 체력에 g^0.15만 (예전엔 공격에 g^1 전부): 극 ×3.8 → 전투력 ×1.95에서 ×1.6
Config.GRADE_DMG_EXP = 1 -- 3.24.2판: 원인은 권법 등급이 아니라 오의였다. 되돌린다
Config.GRADE_HP_EXP = 0
function Config.gradeDmg(style: any, up: number?): number
	return Config.gradeMult(style, up) ^ Config.GRADE_DMG_EXP
end
function Config.gradeHp(style: any, up: number?): number
	return Config.gradeMult(style, up) ^ Config.GRADE_HP_EXP
end
function Config.gradeMult(style: any, up: number?): number
	-- 3.41판 게임패스 권법: up 은 강화 단계 (깨달음 대신)
	if style.enh then
		return Config.enhMult(style, up)
	end
	if style.forge then
		return (Config.GRADES[style.grade] or 1) * (1 + Config.REFINE.dmg * math.clamp(math.floor(up or 0), 0, Config.REFINE.max))
	end
	local base = Config.GRADES[style.grade] or 1
	local b = BREAK_BONUS[style.grade]
	local u = math.clamp(math.floor(up or 0), 0, 2)
	return base * (1 + ((b and u > 0) and b[u] or 0))
end
-- 빠르기 순위: 예전 열네 칸 순위 + 깨달음 (예전처럼 천외천 칸까지, 태초 이상과 초·극은 그대로)
function Config.gradeRank(style: any, up: number?): number
	local r = style.rank or 1
	if style.enh then
		return r
	end
	if r >= OLD_RANK["태초"] then
		return r
	end
	return math.min(OLD_RANK["천외천"], r + math.clamp(math.floor(up or 0), 0, 2))
end
-- 등급이 높을수록 조금씩 빠르다: 한 칸마다 동작 +2.5%, 걸음 +1.5%
function Config.gradeSpeed(style: any, up: number?): number
	-- 배틀그라운드: 등급이 높아도 아주 조금만 빠르다 (극이 하급보다 약 10%)
	local k = Config.BATTLE_MODE and 0.008 or 0.025
	return 1 + k * (Config.gradeRank(style, up) - 1)
end
function Config.gradeWalk(style: any, up: number?): number
	return 1 + 0.015 * (Config.gradeRank(style, up) - 1)
end
-- 기술 동작 속도 (권법 고유 빠르기 × 등급 × 혈마 광란)
function Config.actSpeed(style: any, up: number?, frenzy: boolean?): number
	return (style.speed or 1) * Config.gradeSpeed(style, up) * (frenzy and 1.2 or 1)
end
------------------------------------------------------------------------
-- 1.5판: 초월 권법. 기존 권법을 넘어선 권법으로, 모든 기술이 새로 짜였고 오의(G) 위에 초 오의(X)가 하나 더 있다
-- 초·매화난무권: 두 손에 벚꽃 부채. 모든 기술을 벚꽃 칼바람이 따라 인다
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chomaehwa",
	name = "초·매화난무권",
	hanja = "超梅花亂舞拳",
	icon = "🌸",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(255, 138, 192),
	color2 = Color3.fromRGB(255, 238, 247),
	fx = "petal",
	fans = true, -- 두 손에 벚꽃 부채 (화면이 그린다)
	petals = true, -- 매화난무권의 꽃잎 쌓기를 이어받는다 (더 많이, 더 크게)
	petalMax = 30,
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "maehwa",
	trialHp = 10,
	unlockHint = "매화난무권을 익히고 천외천에 오른 자만이, 매화원 가장 깊은 벚꽃 언덕의 천앵선을 만난다",
	desc = "매화난무권 다음 단계. 두 손의 벚꽃 부채가 펼쳐질 때마다 꽃잎이 칼날이 되어 흩날린다.",
	gimmick = "벚꽃: 1.2초 안에 계속 맞히면 꽃잎이 쌓인다 (최대 30). 다 차면 Z가 천앵만개로 크게 터진다. 오의 위에 초 오의(X)가 있다",
	deflect = 0.25,
	speed = 1.25,
	stance = "stance_sakura",
	combo = {
		{ id = "cm1", name = "앵선일섬", pose = "fan_slash_r", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 8, 7, 0.3, 5) } },
		{ id = "cm2", name = "앵선이섬", pose = "fan_slash_l", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 8, 7, 0.3, 5) } },
		{ id = "cm3", name = "화선회", pose = "fan_twirl", dur = 0.36, lunge = 2, hits = { hit(0.12, 4, 7, 6, 6, 0.3, 6, nil, true), hit(0.26, 4, 7, 6, 6, 0.3, 6, nil, true) } },
		{ id = "cm4", name = "낙앵선퇴", pose = "fan_kick", dur = 0.44, lunge = 3, hits = { hit(0.2, 7, 6, 13, 14, 0.5, 26) } },
	},
	heavy = { id = "cmH", name = "천앵일섬", pose = "fan_dash", dur = 0.5, lunge = 18, iframes = 0.25, hits = { hit(0.2, 8, 5.5, 20, 20, 0.55, 18) }, bloom = { radius = 18, dmg = 55, posture = 60 } },
	skills = {
		-- 2.7판: 초 오의를 뺀 기술을 새로 (부채가 날아가고 꽃 그림자가 베고 하늘의 큰 부채가 쓸어 낸다)
		E = { id = "cmE", name = "선풍낙화", desc = "두 부채를 펼쳐 양옆으로 던진다. 부채는 꽃잎을 흘리며 둥글게 앞으로 날아갔다 되돌아오고 지나는 길의 적을 오갈 때 한 번씩 벤다", pose = "fan_twirl", dur = 0.5, cd = 8, chi = 20,
			mech = { kind = "fanBoomerang", dist = 24, width = 9, time = 1.0, every = 0.08, radius = 4.8, hit = hit(0, 0, 0, 20, 16, 0.35, 8) } },
		R = { id = "cmR", name = "화영보", desc = "꽃잎이 되어 앞으로 미끄러진다 (무적). 지나간 길에 꽃 그림자 셋이 남아 차례로 부채를 휘두르고 마지막에 모두 꽃잎으로 터진다", pose = "sakura_step", dur = 0.5, cd = 10, chi = 25, lunge = 22, iframes = 0.4,
			mech = { kind = "petalShadow", n = 3, gap = 7, delay = 0.25, every = 0.14, radius = 7.5, hit = hit(0, 0, 0, 26, 22, 0.45, 16), burstAt = 0.45, burst = hit(0, 0, 0, 22, 24, 0.5, 20, 10) } },
		G = { id = "cmG", name = "만화천선", desc = "하늘에 커다란 벚꽃 부채가 펼쳐진다. 부채가 앞의 땅을 칼날처럼 두 번 쓸고 지나가고 마지막에 접히며 탁 소리와 함께 꽃잎 폭풍이 둘레를 휘감는다", pose = "ult_sakura", dur = 2.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "skyFan", open = 0.6, sweeps = 2, sweepTime = 0.55, range = 34, angle = 200, hit = hit(0, 0, 0, 44, 48, 0.8, 30), closeAt = 0.35, closeRadius = 26, final = hit(0, 0, 0, 100, 120, 1.4, 60, 20) } },
		X = { id = "cmX", name = "만앵참월", desc = "초 오의. 보이지 않게 둘레의 적 열을 베고 지나가며 하늘에 칼자국을 남긴다. 세상이 잿빛으로 멈춘 한 박자 뒤, 칼바람이 일어 적들을 휘감고 마지막에 터지며 화면까지 한칼에 두 동강 낸다 (그동안 무적)", pose = "ult_sever", dur = 1.2, cd = 60, chi = 150, armor = true,
			mech = { kind = "sakuraSever", n = 10, range = 45, delay = 0.25, every = 0.06, still = 0.9, wind = 1.3, windEvery = 0.18, cut = hit(0, 0, 0, 40, 40, 0.8, 0), windHit = hit(0, 0, 0, 9, 10, 0.3, 0), final = hit(0, 0, 0, 170, 200, 1.8, 80, 26), finalRadius = 22 } },
	},
})

------------------------------------------------------------------------
-- 초·취팔선권: 초록 술병을 들고 머리엔 넥타이를 질끈 동여맨 채, 쓰러질 듯 비틀거린다.
-- 막기는 아예 안 되고 (맞는다), 흘리기만 된다. 대신 흘리는 틈이 넓고 움직이는 동안 저절로 잘 피한다
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chochwi",
	name = "초·취팔선권",
	hanja = "超醉八仙拳",
	icon = "🍾",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(70, 200, 110),
	color2 = Color3.fromRGB(215, 255, 225),
	fx = "drunk",
	soju = true, -- 오른손에 초록 술병, 머리엔 넥타이 (화면이 그린다)
	wobble = true, -- 서 있어도 쓰러질 듯 크게 비틀거린다
	noBlock = true, -- 막기가 안 된다. 흘리기만 된다
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "chwi",
	trialHp = 10,
	unlockHint = "취팔선권을 익히고 천외천에 오른 자만이, 취선 주막 남쪽 술독 마루의 만취선을 만난다",
	desc = "취팔선권 다음 단계. 술병 하나와 넥타이 하나로 천하를 비틀거린다. 넘어지는 것처럼 보이는 몸짓이 모두 공격이다.",
	gimmick = "만취: 막기가 되지 않는다 (막아도 그대로 맞는다). 대신 흘리기 틈이 넓고 움직이거나 기술을 쓰는 동안 30% 확률로 저절로 피한다. 오의 위에 초 오의(X)가 있다",
	deflect = 0.32,
	dodgeChance = 0.3,
	speed = 1.2,
	stance = "stance_soju",
	combo = {
		{ id = "cc1", name = "병나발 휘두르기", pose = "soju_swing_r", dur = 0.32, lunge = 3, hits = { hit(0.14, 6, 5, 9, 8, 0.3, 8) } },
		{ id = "cc2", name = "비틀 팔꿈치", pose = "soju_elbow_l", dur = 0.32, lunge = 3, hits = { hit(0.14, 5, 4.5, 9, 8, 0.3, 8) } },
		{ id = "cc3", name = "자빠지며 걷어차기", pose = "soju_fallkick", dur = 0.44, lunge = 2, hits = { hit(0.16, 5, 6, 7, 6, 0.3, 8, nil, true), hit(0.32, 5, 6, 7, 6, 0.3, 10, nil, true) } },
		{ id = "cc4", name = "술병 내려찍기", pose = "soju_smash", dur = 0.5, lunge = 3, hits = { hit(0.26, 6, 6.5, 16, 18, 0.6, 30, nil, true) } },
	},
	heavy = { id = "ccH", name = "취선 몸통박치기", pose = "soju_lurch", dur = 0.55, lunge = 16, iframes = 0.2, hits = { hit(0.28, 7, 6, 22, 24, 0.6, 42) } },
	skills = {
		E = { id = "ccE", name = "취화방사", desc = "술병을 흔들어 입구에 불똥을 튀긴다. 1.6초 동안 앞으로 초록 불길이 뿜어져 나가 부채꼴을 계속 태운다", pose = "soju_spray", dur = 0.7, cd = 10, chi = 25,
			mech = { kind = "cone", range = 20, angle = 60, dur = 1.6, every = 0.2, delay = 0.25, hit = hit(0, 0, 0, 6, 7, 0.2, 4), fx = "soju" } },
		R = { id = "ccR", name = "팔선취보", desc = "쓰러질 듯 여덟 걸음을 갈지자로 내딛는다. 걸음마다 둘레를 후려치고 그동안 무엇도 맞히지 못한다", pose = "soju_stagger", dur = 0.9, cd = 10, chi = 25,
			mech = { kind = "zigzag", n = 8, step = 4.5, side = 4, every = 0.09, delay = 0.05, radius = 6.5, hit = hit(0, 0, 0, 10, 10, 0.3, 10) } },
		G = { id = "ccG", name = "취몽팔선진", desc = "술병을 하늘 높이 던진다. 병이 깨지며 둘레에 술비가 쏟아져 적을 적시고 불똥 하나에 온 땅이 초록 불길로 타오르며 여덟 취선의 그림자가 한꺼번에 덮친다", pose = "soju_throw", dur = 1.4, cd = 30, chi = 100, armor = true,
			mech = { kind = "sojuRain", radius = 26, delay = 0.6, rain = 1.6, every = 0.3, slow = 0.5, hit = hit(0, 0, 0, 6, 8, 0.2, 0), ghosts = 8, final = hit(0, 0, 0, 95, 120, 1.4, 55, 22) } },
		X = { id = "ccX", name = "취선만권", desc = "초 오의. 세상이 멈춘 듯한 한순간, 점점 빨라지는 앞구르기로 굴러 들어가 (그동안 무적) 적들에게 와다다다 수백 주먹을 퍼붓고 마지막에 술병을 깨뜨리며 터뜨린다", pose = "soju_rolls", dur = 3.4, cd = 60, chi = 150, armor = true,
			mech = { kind = "drunkRush", cut = 1.6, roll = 26, rush = 1.8, every = 0.06, hop = 0.45, range = 36, n = 5, reach = 8, hit = hit(0, 0, 0, 4.5, 5, 0.15, 2), final = hit(0, 0, 0, 180, 200, 1.8, 80, 26), finalRadius = 22 } },
	},
})

------------------------------------------------------------------------
-- 1.9판 초·혈마신수: 오른손에 피처럼 붉은 큰 낫을 거머쥐고 짐승처럼 웅크려 낫을 머리 위로 치켜든다
-- 피의 계약: 체력이 깎일수록 낫이 무거워진다 (주는 피해가 오른다). 벤 만큼 되찾는다
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chohyeolma",
	name = "초·혈마신수",
	hanja = "超血魔神手",
	icon = "🩸",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(220, 20, 40),
	color2 = Color3.fromRGB(255, 170, 170),
	fx = "blood",
	scythe = true, -- 오른손에 붉은 큰 낫 (화면이 그린다)
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "hyeolma",
	trialHp = 10,
	unlockHint = "혈마신수를 익히고 천외천에 오른 자만이, 혈교 본산 성벽 너머 혈월 제단의 혈월선을 만난다",
	desc = "혈마신수 다음 단계. 손톱이 자라 낫이 되었다. 피처럼 붉은 큰 낫을 휘두를 때마다 핏빛 초승달이 하늘에 걸린다. 피를 흘릴수록 더 깊이 벤다.",
	gimmick = "피의 계약: 체력이 깎일수록 주는 피해가 오른다 (체력이 바닥이면 최대 1.6배). 벤 피해의 3%를 되찾는다. 오의 위에 초 오의(X)가 있다",
	deflect = 0.24,
	lifesteal = 0.03,
	bloodPact = 0.6,
	speed = 1.15,
	stance = "stance_reaper",
	combo = {
		{ id = "cq1", name = "혈겸 내려베기", pose = "reap_slash_r", dur = 0.34, lunge = 4, hits = { hit(0.15, 8, 6, 10, 9, 0.3, 8) } },
		{ id = "cq2", name = "역겸 올려베기", pose = "reap_slash_l", dur = 0.34, lunge = 3, hits = { hit(0.15, 8, 6, 10, 9, 0.3, 10, 8) } },
		{ id = "cq3", name = "혈륜참", pose = "reap_spin", dur = 0.46, lunge = 2, hits = { hit(0.16, 6, 9, 8, 7, 0.3, 8, nil, true), hit(0.34, 6, 9, 8, 7, 0.3, 12, nil, true) } },
		{ id = "cq4", name = "참수", pose = "reap_overhead", dur = 0.56, lunge = 4, hits = { hit(0.3, 8, 7.5, 19, 22, 0.65, 26, nil, true) } },
	},
	heavy = { id = "cqH", name = "혈월 회선참", pose = "reap_wave", dur = 0.6, lunge = 14, iframes = 0.2, hits = { hit(0.24, 9, 9, 15, 16, 0.45, 14, nil, true), hit(0.4, 9, 9, 15, 16, 0.55, 34, nil, true) } },
	skills = {
		E = { id = "cqE", name = "혈사슬", desc = "낫을 사슬에 매달아 던진다. 둘레의 적 셋을 낫 끝으로 낚아 내 앞으로 끌어온 뒤, 한 바퀴 돌며 벤다", pose = "reap_hook", dur = 0.75, cd = 9, chi = 20,
			mech = { kind = "reapHook", n = 3, range = 30, delay = 0.2, pull = 0.28, hit = hit(0, 0, 0, 10, 12, 0.6, 0), slash = hit(0, 0, 0, 22, 26, 0.6, 24), radius = 9 } },
		R = { id = "cqR", name = "혈월낙참", desc = "하늘로 솟아 낫을 거꾸로 쥐고 내리꽂는다. 앞의 땅에 핏빛 초승달 자국이 새겨지고 한 박자 뒤 자국이 터진다", pose = "reap_leap", dur = 0.85, cd = 10, chi = 25, jump = 34,
			mech = { kind = "reapCleave", delay = 0.5, dist = 9, length = 22, width = 8, burst = 0.45, hit = hit(0, 0, 0, 34, 36, 0.8, 10, -10), burstHit = hit(0, 0, 0, 22, 26, 0.6, 20, 30) } },
		G = { id = "cqG", name = "혈마수확", desc = "등 뒤로 하늘만 한 피의 낫이 솟아 둘레를 두 바퀴 휩쓴다. 베인 적마다 핏빛 낙인이 찍히고 낫이 땅에 꽂히는 순간 낙인이 한꺼번에 터진다. 벤 만큼 체력이 돌아온다", pose = "ult_reap", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "harvest", radius = 26, delay = 0.45, sweeps = 2, sweepTime = 0.55, heal = 0.01, hit = hit(0, 0, 0, 30, 30, 0.6, 20), mark = 0.6, burst = hit(0, 0, 0, 60, 80, 1.2, 40, 24) } },
		X = { id = "cqX", name = "혈월만겸", desc = "초 오의. 하늘이 핏빛으로 물들고 거대한 붉은 달이 뜬다 (그동안 무적). 달빛을 받은 낫이 수백 개의 핏빛 초승달이 되어 둘레에 쏟아지고 마지막에 달까지 닿는 한 줄기 낫질이 하늘과 땅을, 화면까지 가른다", pose = "reap_moon", dur = 3.2, cd = 60, chi = 150, armor = true,
			mech = { kind = "bloodMoon", cut = 1.4, rain = 1.4, every = 0.1, range = 40, n = 3, radius = 6, hit = hit(0, 0, 0, 7, 6, 0.2, 4), final = hit(0, 0, 0, 190, 210, 1.8, 80, 26), finalRadius = 26 } },
	},
})

------------------------------------------------------------------------
-- 2.0판 초·벽력신권: 두 팔에 뇌전을 두른 토시. 맞힐 때마다 전하, 세 번이면 연쇄 천뢰. 초 오의는 하늘의 천둥 눈
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chobyeok",
	name = "초·벽력신권",
	hanja = "超霹靂神拳",
	icon = "⚡",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(150, 120, 255),
	color2 = Color3.fromRGB(255, 245, 170),
	fx = "lightning",
	gauntlets = true, -- 두 팔에 뇌전 토시 (화면이 그린다)
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "byeokryeok",
	trialHp = 10,
	unlockHint = "벽력신권을 익히고 천외천에 오른 자만이, 뇌운 고원 동쪽 벼랑 끝 쇠기둥 봉우리의 뇌천선을 만난다",
	desc = "벽력신권 다음 단계. 두 팔에 두른 토시에 하늘의 번개가 깃들었다. 주먹은 소리보다 빠르고 세 번째 주먹마다 하늘에서 번개가 떨어진다.",
	gimmick = "천뢰: 세 번 맞힐 때마다 둘레로 연쇄 천뢰가 튄다 (더 넓고 세다). 몸이 가볍다 (동작 ×1.25). 오의 위에 초 오의(X)가 있다",
	deflect = 0.24,
	chargeEvery = 3, chainDmg = 26, chainRange = 24,
	speed = 1.25,
	stance = "stance_byeokryeok",
	combo = {
		{ id = "cb1", name = "뇌섬", pose = "thunder_jab", dur = 0.26, lunge = 4, hits = { hit(0.1, 6, 4.5, 10, 9, 0.35, 8) } },
		{ id = "cb2", name = "쌍뢰", pose = "thunder_cross", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 10, 9, 0.35, 8) } },
		{ id = "cb3", name = "뇌명선풍", pose = "roundhouse", dur = 0.38, lunge = 2, hits = { hit(0.18, 5, 6.5, 12, 11, 0.4, 14, nil, true) } },
		{ id = "cb4", name = "벽력천추", pose = "thunder_hammer", dur = 0.46, lunge = 4, hits = { hit(0.22, 7, 6.5, 20, 22, 0.6, 30, 10, true) } },
	},
	heavy = { id = "cbH", name = "뇌광일섬", pose = "lightning_dash", dur = 0.5, lunge = 22, iframes = 0.25, hits = { hit(0.2, 7, 6, 26, 26, 0.6, 36, nil, true) } },
	skills = {
		E = { id = "cbE", name = "뇌전쇄", desc = "손을 뻗어 둘레의 적 여섯에게 차례로 벼락을 꽂는다 (마비)", pose = "point_sky", dur = 0.6, cd = 8, chi = 20,
			mech = { kind = "targets", n = 6, range = 34, delay = 0.3, stagger = 0.05, radius = 6, hit = hit(0, 0, 0, 20, 20, 1.0, 6), fx = "lightning" } },
		R = { id = "cbR", name = "뇌운", desc = "머리 위로 먹구름을 부른다. 2.4초 동안 둘레의 적에게 번개가 떨어지고 마지막에 큰 벼락이 내리친다", pose = "point_sky", dur = 0.8, cd = 11, chi = 25,
			mech = { kind = "storm", range = 22, dur = 2.4, every = 0.2, delay = 0.3, radius = 5, hit = hit(0, 0, 0, 10, 12, 0.5, 4), finalRadius = 16, final = hit(0, 0, 0, 41, 60, 1.0, 30, 12) } },
		G = { id = "cbG", name = "뇌룡승천", desc = "몸에서 번개의 용이 솟아 하늘을 감아 돌고 적들에게 여섯 번 내리꽂힌다. 마지막에 용이 내 자리로 떨어지며 천둥이 터진다", pose = "ult_thunder", dur = 1.7, cd = 30, chi = 100, armor = true,
			mech = { kind = "thunderDragon", n = 1, ringRadius = 8, rise = 0.9, riseHit = hit(0, 0, 0, 18, 22, 0.8, 8, 24), range = 40, dives = 6, every = 0.18, diveRadius = 8, hit = hit(0, 0, 0, 30, 32, 1.0, 16, 8), finalRadius = 20, final = hit(0, 0, 0, 82, 120, 1.4, 50, 22) } },
		X = { id = "cbX", name = "구천뇌정", desc = "초 오의. 하늘이 갈라지고 구름 사이로 거대한 천둥의 눈이 뜬다 (그동안 무적). 둘레에 벼락이 쏟아지고 마지막에 하늘에서 땅까지 닿는 벼락 기둥이 내리꽂힌다", pose = "ult_thunder", dur = 3.0, cd = 60, chi = 150, armor = true,
			mech = { kind = "heavenThunder", cut = 1.3, rain = 1.4, every = 0.1, range = 40, n = 3, radius = 6, hit = hit(0, 0, 0, 7, 7, 0.3, 4), final = hit(0, 0, 0, 156, 210, 1.8, 80, 26), finalRadius = 24 } },
	},
})

------------------------------------------------------------------------
-- 2.7판 초·창해신권 (초월): 창해신권과 진 창해신권을 모두 숙련 20까지, 비천폭의 진주를 모아 고경선을 넘는다.
-- 손목의 진주 고리와 등 뒤로 흐르는 물의 띠 (화면이 그린다). 세 번째 주먹마다 소용돌이.
-- E 조류창 · R 경음 (고래의 노래) · G 만경창파 (사방의 파도) · X 고경승천 (고대의 고래가 뛰어올라 머리 위를 지나간다)
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chochanghae",
	name = "초·창해신권",
	hanja = "超滄海神拳",
	icon = "🐋",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(40, 150, 200),
	color2 = Color3.fromRGB(215, 250, 255),
	fx = "ocean",
	pearls = true, -- 손목의 진주 고리와 물의 띠 (화면이 그린다)
	whale = true, -- 초 오의 컷씬: 바다 밑의 고래
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "changhae",
	trialHp = 10,
	unlockHint = "창해신권을 익히고 천외천에 오른 자만이, 서해 바닷가 고래 뼈 바위에 앉은 고경선을 만난다",
	desc = "창해신권 다음 단계. 손목의 진주가 바다의 숨결을 머금었다. 밀물처럼 다가와 썰물처럼 끌고 간다.",
	gimmick = "조수: 세 번 맞힐 때마다 상대 자리에 소용돌이가 생겨 둘레를 끌어들였다가 물기둥으로 터진다. 밀어냄 1.4배, 물살을 타 빠르다 (동작 ×1.15). 오의 위에 초 오의(X)가 있다",
	deflect = 0.24,
	kbMult = 1.4,
	speed = 1.15,
	pulse = { every = 3, kind = "tide", radius = 13, delay = 0.25, name = "조수", dmg = 30, posture = 30, stun = 0.6, kb = 20, up = 18, pull = 40 },
	stance = "stance_ocean",
	combo = {
		{ id = "xc1", name = "창랑장", pose = "wave_palm_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.8, 11, 10, 0.35, 10) } },
		{ id = "xc2", name = "회류장", pose = "wave_palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.8, 11, 10, 0.35, 10) } },
		{ id = "xc3", name = "대와각", pose = "whirl_kick", dur = 0.4, lunge = 2, hits = { hit(0.2, 0, 7.5, 13, 12, 0.4, 18, nil, true) } },
		{ id = "xc4", name = "경파권", pose = "tidal_punch", dur = 0.46, lunge = 4, hits = { hit(0.22, 8, 6, 21, 24, 0.6, 44, 8) } },
	},
	heavy = { id = "xcH", name = "거경격", pose = "billow_strike", dur = 0.65, lunge = 3, hits = { hit(0.32, 10, 7, 30, 44, 0.8, 76, 10, true) } },
	skills = {
		E = { id = "xcE", name = "조류창", desc = "손끝에 바다를 모아 소용돌이치는 물의 창을 던진다. 창은 앞의 적을 모두 꿰뚫고 끝에서 1.2초 동안 소용돌이가 되어 둘레를 끌어당기다 물기둥으로 터진다", pose = "tidal_punch", dur = 0.55, cd = 8, chi = 20,
			mech = { kind = "tideSpear", delay = 0.18, length = 34, travel = 0.3, width = 4.5, hit = hit(0, 0, 0, 26, 22, 0.5, 10), vortexDur = 1.2, every = 0.3, radius = 9, pull = 30, tick = hit(0, 0, 0, 8, 8, 0.3, 0), burst = hit(0, 0, 0, 30, 30, 0.6, 20, 18) } },
		R = { id = "xcR", name = "경음", desc = "두 손을 모아 깊은 바다의 노래를 부른다. 고래의 울음이 물의 고리 셋이 되어 차례로 퍼지고 맞은 적을 밀어내며 굼뜨게 만든다. 마지막 고리가 가장 넓다", pose = "wall_raise", dur = 0.8, cd = 11, chi = 25,
			mech = { kind = "whaleSong", delay = 0.25, rings = 3, gap = 0.28, radius = 24, slow = 2.0, hit = hit(0, 0, 0, 22, 24, 0.5, 34) } },
		G = { id = "xcG", name = "만경창파", desc = "둘레 26칸의 땅이 바다가 된다. 사방에서 큰 파도 넷이 차례로 가운데로 밀려와 적을 쓸어 모으고 마지막에 한가운데서 거대한 소용돌이가 솟아 모두 삼킨다", pose = "ult_tsunami", dur = 2.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "fourWaves", delay = 0.4, radius = 26, waves = 4, travel = 0.8, gap = 0.25, pull = 40, hit = hit(0, 0, 0, 26, 26, 0.5, 0), final = hit(0, 0, 0, 110, 130, 1.4, 30, 40) } },
		X = { id = "xcX", name = "고경승천", desc = "초 오의. 하늘이 어두워지고 땅이 깊은 바다가 된다 (그동안 무적). 바다 밑에서 고대의 고래가 솟구쳐 머리 위를 지나 하늘 높이 뛰어오른다. 고래가 지나가는 그림자 아래의 적은 물살에 휩쓸려 떠오르고 고래가 앞의 바다로 떨어지며 거대한 해일이 둘레를 덮친다", pose = "ult_tsunami", dur = 4.6, cd = 60, chi = 150, armor = true,
			mech = { kind = "ancientWhale", cut = 1.4, behind = 58, ahead = 58, flight = 2.4, height = 50, scale = 3.0, every = 0.25, width = 14, hit = hit(0, 0, 0, 16, 16, 0.4, 0, 30), finalRadius = 30, final = hit(0, 0, 0, 200, 220, 1.8, 80, 26), waveAt = 0.4, waveRadius = 30, wave = hit(0, 0, 0, 60, 70, 0.8, 60, 10) } },
	},
})

------------------------------------------------------------------------
-- 3.4판 초·성하신권 (초월): 성하신권을 숙련 20까지, 성운원의 별가루를 모아 관성대의 천성선을 넘는다.
-- 오른손에 별이 달린 지팡이 (화면이 그린다). 때릴 때마다 가끔 상대 둘레에 마법진이 열리고 별이 튀어나와 찌른다.
-- E 별똥 화살 · R 성좌진 · G 은하수 (지팡이를 꽂아 세 빛 안개 속에 별의 소용돌이) · X 성천궁 (남색 돔, 마법진, 별과 메테오, 별자리 폭발)
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "chosengha",
	name = "초·성하신권",
	hanja = "超星河神拳",
	icon = "🪄",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(60, 50, 170),
	color2 = Color3.fromRGB(255, 226, 120),
	fx = "galaxy",
	staff = true, -- 오른손에 별 지팡이 (화면이 그린다)
	starDome = true, -- 초 오의 컷씬: 별이 뜨는 남색 하늘
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "seongha",
	trialHp = 10,
	unlockHint = "성하신권을 익히고 천외천에 오른 자만이, 천상계 성운원 남쪽 끝 관성대에서 별을 헤아리는 천성선을 만난다",
	desc = "성하신권 다음 단계. 주먹에 담던 별을 이제 지팡이 끝에 매달았다. 휘두를 때마다 마법진이 열리고 별이 쏟아지고 하늘에 별자리가 그려진다.",
	gimmick = "별진: 맞힐 때마다 25% (네 번째는 반드시) 상대 둘레에 마법진이 열리고 별이 튀어나와 찌른다. 균형을 1.3배로 깎고 기술 대기 15% 짧다. 오의 위에 초 오의(X)가 있다",
	deflect = 0.24,
	postureMult = 1.3,
	cdMult = 0.85,
	speed = 1.1,
	pulse = { every = 4, chance = 0.25, kind = "starSigil", radius = 8, delay = 0.35, name = "별진", dmg = 24, posture = 24, stun = 0.5, kb = 12, up = 10 },
	stance = "stance_staff",
	combo = {
		{ id = "cg1", name = "성장 휘두르기", pose = "staff_swing_r", dur = 0.32, lunge = 3, hits = { hit(0.13, 7, 5.2, 11, 10, 0.35, 10) } },
		{ id = "cg2", name = "역성장", pose = "staff_swing_l", dur = 0.32, lunge = 3, hits = { hit(0.13, 7, 5.2, 11, 10, 0.35, 10, 6) } },
		{ id = "cg3", name = "성환", pose = "staff_spin", dur = 0.44, lunge = 2, hits = { hit(0.16, 0, 8, 7, 6, 0.3, 8, nil, true), hit(0.33, 0, 8, 8, 7, 0.3, 14, nil, true) } },
		{ id = "cg4", name = "낙성추", pose = "staff_slam", dur = 0.5, lunge = 4, hits = { hit(0.25, 8, 7, 21, 24, 0.6, 30, 10, true) } },
	},
	heavy = { id = "cgH", name = "유성장", pose = "staff_thrust", dur = 0.62, lunge = 6, hits = { hit(0.28, 10, 6.5, 30, 42, 0.8, 70, 8) } },
	skills = {
		E = { id = "cgE", name = "별똥 화살", desc = "지팡이 끝에 마법진을 펼쳐 별 다섯을 쏜다. 별은 둘레의 적을 쫓아가 꽂히고 꽂힌 자리에서 작게 터진다", pose = "staff_point", dur = 0.55, cd = 7, chi = 20,
			mech = { kind = "starVolley", n = 5, range = 36, delay = 0.18, every = 0.07, travel = 0.28, radius = 4, hit = hit(0, 0, 0, 16, 14, 0.35, 10, 4) } },
		R = { id = "cgR", name = "성좌진", desc = "앞의 땅에 큰 마법진을 그린다. 둘레에 별 일곱이 떠올라 하나씩 선으로 이어져 별자리가 되는 동안 적을 끌어모으고 별자리가 완성되면 별빛 기둥이 솟는다", pose = "staff_sigil", dur = 0.8, cd = 10, chi = 25,
			mech = { kind = "starSeal", dist = 10, radius = 12, delay = 0.35, stars = 7, link = 0.1, pull = 26, tick = hit(0, 0, 0, 6, 8, 0.3, 0), burst = hit(0, 0, 0, 40, 44, 0.8, 20, 30) } },
		G = { id = "cgG", name = "은하수", desc = "지팡이가 커다랗게 자라 땅에 꽂힌다. 둘레 24칸에 보라·남색·노란 안개가 피어오르고 그 안에서 별들이 소용돌이치며 은하수가 된다. 소용돌이는 적을 끌어들이며 계속 치고 마지막에 은하가 한가운데로 모여 터진다", pose = "staff_plant", dur = 1.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "galaxyStaff", dist = 5, delay = 0.55, radius = 24, dur = 3.2, every = 0.25, pull = 24, tick = hit(0, 0, 0, 9, 9, 0.3, 0), final = hit(0, 0, 0, 100, 120, 1.4, 30, 36) } },
		X = { id = "cgX", name = "성천궁", desc = "초 오의. 하늘이 밤이 되고 (그동안 무적) 둘레 34칸을 덮는 커다란 남색 돔이 내려앉는다. 돔 안 곳곳에 마법진이 열려 별이 쏟아지고 메테오가 떨어진다. 마지막에 돔 표면에 별자리들이 빛으로 그려지고 모두 한꺼번에 터진다", pose = "staff_dome", dur = 4.6, cd = 60, chi = 150, armor = true,
			mech = { kind = "starDome", cut = 1.4, radius = 34, rain = 2.6, every = 0.15, n = 3, hit = hit(0, 0, 0, 6, 6, 0.2, 4), meteorEvery = 4, meteorRadius = 8, meteor = hit(0, 0, 0, 20, 24, 0.5, 20, 10), draw = 0.9, final = hit(0, 0, 0, 190, 210, 1.8, 60, 30) } },
	},
})

------------------------------------------------------------------------
-- 2.4판 만목신권 (태초): 자연의 권법. 맞힐 때마다 씨앗이 박히고 네 번이면 가시덤불이 터진다.
-- E 종자탄 · R 개화 (거대한 꽃봉오리가 피며 꽃가루로 잠재운다) · G 목령강림 (거대한 나무 정령이 솟아 내리친다)
------------------------------------------------------------------------
table.insert(Config.Styles, {
	id = "manmok",
	name = "만목신권",
	hanja = "萬木神拳",
	icon = "🌳",
	color = Color3.fromRGB(90, 200, 90),
	color2 = Color3.fromRGB(240, 255, 190),
	fx = "nature",
	grade = "태초",
	hidden = true,
	secret = true,
	realmReq = 14,
	trialHp = 10,
	unlockHint = "반선의 경지에 오른 자만이, 남서쪽 들판 깊은 숲 만목원의 이끼 좌대에 앉은 목선을 만난다",
	desc = "서두르지도 멈추지도 않는 나무의 권. 대숲 바람처럼 부드럽게 흐르다 천 년 은행나무처럼 무겁게 내려앉는다. 끝에는 숲 전체가 일어선다.",
	gimmick = "죽순: 네 번 맞힐 때마다 상대 발밑에서 죽순이 창처럼 솟아 띄운다. 몸이 단단하다 (균형 1.4배). 오의 신목강림: 천 년 은행나무가 솟아 금빛 잎을 쏟는다",
	deflect = 0.28,
	postureMult = 1.4,
	speed = 1.0,
	pulse = { every = 4, kind = "bamboo", radius = 7, delay = 0.2, name = "죽순", dmg = 32, posture = 34, stun = 0.8, kb = 6, up = 20 },
	stance = "stance_wood",
	combo = {
		{ id = "mm1", name = "청엽장", pose = "wood_palm_r", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 18, 15, 0.35, 10) } },
		{ id = "mm2", name = "죽절장", pose = "wood_palm_l", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 18, 15, 0.35, 10) } },
		{ id = "mm3", name = "송풍퇴", pose = "wood_sweep", dur = 0.5, lunge = 1, hits = { hit(0.28, 0, 8, 20, 24, 0.5, 14, 10, true) } },
		{ id = "mm4", name = "고목권", pose = "wood_palm_r", dur = 0.48, lunge = 5, hits = { hit(0.22, 8, 6, 30, 34, 0.6, 38) } },
	},
	heavy = { id = "mmH", name = "천년송", pose = "wood_slam", dur = 0.75, lunge = 2, hits = { hit(0.36, 6, 9, 50, 76, 1.0, 40, 12, true) } },
	skills = {
		-- 2.7판: 만목신권 기술을 모두 새로 (대숲 · 잎 · 은행나무)
		E = { id = "mmE", name = "죽림창", desc = "손바닥으로 땅을 누른다. 앞으로 곧게 대나무 일곱 그루가 차례로 창처럼 솟구쳐 위의 적을 띄우고 잠시 대숲으로 서 있다가 잎을 날리며 가라앉는다", pose = "wood_slam", dur = 0.5, cd = 8, chi = 20,
			mech = { kind = "bambooLine", n = 7, start = 4, gap = 4.2, delay = 0.18, step = 0.06, radius = 3.8, stand = 0.9, hit = hit(0, 0, 0, 33, 40, 0.7, 8, 24) } },
		R = { id = "mmR", name = "천엽비수", desc = "두 손을 돌리면 둘레에 푸른 잎 수십 장이 소용돌이친다. 잎은 가까운 적 여덟을 골라 세 줄기로 날아가 베고 나는 체력 6%를 되찾는다", pose = "wood_bloom", dur = 0.8, cd = 11, chi = 28,
			mech = { kind = "leafVolley", gather = 0.45, range = 30, n = 8, waves = 3, every = 0.12, travel = 0.22, heal = 0.06, hit = hit(0, 0, 0, 16, 18, 0.35, 6) } },
		G = { id = "mmG", name = "신목강림", desc = "무릎을 꿇고 땅에 손을 대면 등 뒤에서 천 년 은행나무가 하늘 높이 솟는다. 2.4초 동안 금빛 잎이 둘레 24칸에 쏟아져 적을 베고 나는 그 숲의 기운으로 체력 12%를 되찾는다. 끝에 나무가 빛나며 금빛 잎이 사방으로 휘몰아친다", pose = "ult_wood", dur = 2.2, cd = 32, chi = 100, armor = true,
			mech = { kind = "worldTree", back = 10, rise = 0.8, dur = 2.4, every = 0.3, radius = 24, heal = 0.12, hit = hit(0, 0, 0, 15, 16, 0.25, 0), finalRadius = 28, final = hit(0, 0, 0, 98, 140, 1.4, 70, 18) } },
	},
})

-- 2.2판: 초·벽력신권의 새 R·오의, 두 초 오의를 더 길게 (구천뇌정은 벼락 비 대신 하나하나 겨눠 내리꽂는 심판의 벼락)
do
	local NEW: { [string]: { [string]: any } } = {
		chobyeok = {
			R = { id = "cbR2", name = "뇌신낙", desc = "하늘로 솟았다가 벼락이 되어 가까운 적에게 내리꽂힌다. 떨어진 자리에서 네 갈래로 땅이 갈라지며 번개가 달린다", pose = "thunder_hammer", dur = 0.85, cd = 11, chi = 25, jump = 30,
				mech = { kind = "thunderDive", range = 26, delay = 0.45, radius = 8, hit = hit(0, 0, 0, 36, 44, 0.9, 20, 14), crackDelay = 0.2, length = 18, width = 3.5, crack = hit(0, 0, 0, 21, 24, 0.6, 16, 10) } },
			-- 2.6판: 천뢰구 → 뇌성강림
			G = { id = "cbG2", name = "뇌성강림", desc = "두 팔을 들어 머리 위에 고리 둘이 도는 천둥별을 띄운다. 별에서 작은 별 여섯이 떨어져 나와 둘레를 돌며 2.4초 동안 저마다 가까운 적에게 번개 줄기를 쏜다. 끝에 여섯이 다시 하나로 모여 천둥별이 땅에 떨어진다", pose = "ult_star", dur = 1.8, cd = 30, chi = 100, armor = true,
				mech = { kind = "thunderStar", dist = 4, delay = 0.45, spread = 0.4, n = 6, orbit = 13, height = 11, spin = 1.1, dur = 2.4, every = 0.35, beamRange = 16, hit = hit(0, 0, 0, 15, 14, 0.35, 0), converge = 0.4, finalRadius = 20, final = hit(0, 0, 0, 98, 140, 1.4, 60, 22) } },
		},
	}
	for _, st in ipairs(Config.Styles) do
		for slot, sk in pairs(NEW[st.id] or {}) do
			st.skills[slot] = sk
		end
	end
	for _, st in ipairs(Config.Styles) do
		if st.id == "chohyeolma" then
			local X = st.skills.X
			X.mech.rain = 2.4
			X.dur = 4.2
			X.desc = "초 오의. 하늘이 핏빛으로 물들고 거대한 붉은 달이 뜬다 (그동안 무적). 등 뒤에서 날개 달린 우두머리 악마가 솟아 큰 낫을 휘두르고 핏빛 초승달이 2.4초 동안 쏟아진다. 마지막에 악마의 낫이 하늘과 땅을, 화면까지 가른다"
		elseif st.id == "chobyeok" then
			-- 2.3판: 구천뇌정 → 뇌고천무 (하늘의 뇌고 여덟을 두드리는 춤)
			st.skills.X = { id = "cbX2", name = "뇌고천무", desc = "초 오의. 등 뒤 하늘에 뇌고(천둥 북) 여덟이 둥글게 뜬다 (그동안 무적). 북을 열여섯 번 두드릴 때마다 그 북에서 적에게 벼락이 꽂히고 박자는 점점 빨라진다. 네 번째마다 둘레로 천둥이 울린다. 마지막에 북이 모두 모여 하나의 뇌구가 되어 땅에 내리꽂힌다", pose = "ult_thunder", dur = 4.8, cd = 60, chi = 150, armor = true,
				mech = { kind = "thunderDrums", cut = 1.3, drums = 8, beats = 16, first = 0.3, last = 0.1, range = 40, n = 10, radius = 7, hit = hit(0, 0, 0, 25, 24, 0.5, 10), shockRadius = 13, shock = hit(0, 0, 0, 20, 30, 0.5, 30, 8), finaleDelay = 0.35, finaleDist = 8, finalRadius = 26, final = hit(0, 0, 0, 164, 220, 1.8, 80, 26) } }
		end
	end
end

------------------------------------------------------------------------
-- 3.0판: 환생 권법 넷. n번째 윤회의 시련을 넘으면 전생의 그림자가 n번째 권법을 남기고 간다
-- 초 권법처럼 모든 기술이 새로 짜였고 몸에 두르는 것이 있다 (3.2판부터 초 오의 X도 있다)
------------------------------------------------------------------------
Config.REBIRTH_STYLES = { "rinne", "eophwa", "musangkwon", "kwonwangsin" }
-- 윤회권: 등 뒤에 금빛 윤회륜이 돈다. 맞힐 때마다 지난 삶의 그림자가 한 박자 늦게 따라 친다
table.insert(Config.Styles, {
	id = "rinne",
	name = "윤회권",
	hanja = "輪廻拳",
	icon = "☸",
	grade = "윤회",
	rebirthStyle = 1,
	color = Color3.fromRGB(130, 100, 255),
	color2 = Color3.fromRGB(255, 226, 150),
	fx = "rinne",
	wheel = true, -- 등 뒤의 윤회륜 (화면이 그린다)
	hidden = true,
	unlockHint = "한 번 환생한 몸으로 첫 번째 윤회의 시련을 넘으면, 전생의 그림자가 이 권을 남기고 간다",
	desc = "돌고 도는 삶의 바퀴를 등에 진 권. 주먹이 닿을 때마다 지난 삶의 내가 한 박자 늦게 같은 자리를 다시 친다. 바퀴가 구를 때 여섯 갈래 세상이 함께 돈다.",
	gimmick = "전생의 메아리: 네 번 맞힐 때마다 지난 삶의 그림자가 나타나 같은 자리를 다시 친다. 등 뒤의 윤회륜을 던지고 부르고 하늘에 띄운다",
	deflect = 0.25,
	speed = 1.2,
	pulse = { every = 4, kind = "echo", radius = 8, delay = 0.4, name = "전생의 메아리", dmg = 28, posture = 26, stun = 0.5, kb = 10, up = 4 },
	stance = "stance_rinne",
	combo = {
		{ id = "rn1", name = "윤장", pose = "rinne_palm_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 9, 8, 0.3, 6) } },
		{ id = "rn2", name = "회장", pose = "rinne_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 9, 8, 0.3, 6) } },
		{ id = "rn3", name = "법륜각", pose = "rinne_wheel_kick", dur = 0.42, lunge = 2, hits = { hit(0.14, 5, 8, 7, 7, 0.3, 8, nil, true), hit(0.3, 5, 8, 7, 7, 0.3, 8, nil, true) } },
		{ id = "rn4", name = "전생일격", pose = "rinne_thrust", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 6, 20, 22, 0.6, 28) } },
	},
	heavy = { id = "rnH", name = "윤회일장", pose = "rinne_seal", dur = 0.6, lunge = 10, iframes = 0.15, hits = { hit(0.28, 8, 8, 24, 26, 0.6, 22, nil, true) } },
	skills = {
		E = { id = "rnE", name = "윤회삼륜", desc = "등 뒤의 윤회륜을 던진다. 금빛 바퀴가 세워진 채 구르며 26칸을 나아가고 지난 삶의 쪽빛 바퀴 둘이 양옆으로 부채꼴을 그리며 뒤따른다. 셋 모두 땅에 금빛 바퀴 자국을 새기며 갈고 되돌아와 등에 붙는다", pose = "rinne_throw", dur = 0.6, cd = 8, chi = 20,
			mech = { kind = "rinneTriWheel", dist = 26, time = 1.3, every = 0.08, spread = 24, lag = 0.12, radius = 5.5, hit = hit(0, 0, 0, 14, 12, 0.3, 6), echo = hit(0, 0, 0, 10, 9, 0.25, 4) } },
		R = { id = "rnR", name = "삼생보", desc = "앞으로 18칸 미끄러지며 벤다 (무적). 떠난 자리에 지난 세 삶의 그림자가 멈춰 서 있다가 차례로 같은 길을 다시 내달려 베고 끝에서 나에게 하나로 모여드는 순간 바퀴 무늬로 터진다", pose = "rinne_dash", dur = 0.5, cd = 10, chi = 25, lunge = 18, iframes = 0.35,
			mech = { kind = "threeLives", dist = 18, width = 5, delay = 0.4, gap = 0.16, merge = 1.05, hit = hit(0, 0, 0, 24, 22, 0.5, 12), echo = hit(0, 0, 0, 16, 14, 0.4, 10), burstRadius = 9, burst = hit(0, 0, 0, 40, 40, 0.7, 24, 14) } },
		G = { id = "rnG", name = "육도윤회", desc = "윤회륜이 하늘로 올라 집채만큼 커진다. 여섯 구슬 (여섯 갈래 세상) 이 차례로 떨어져 적 둘레의 여섯 자리에 빛기둥으로 꽂히고 기둥끼리 이어져 땅에 육각별이 그려진다. 거대한 바퀴가 누워 내려와 별 위를 갈며 돌다가 내리박혀 터진다", pose = "ult_rinne", dur = 3.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "sixRealms", dist = 10, hexR = 14, rise = 0.55, every = 0.18, fly = 0.22, radius = 7, hit = hit(0, 0, 0, 30, 30, 0.6, 8, 16), link = 0.35, grind = 1.0, grindEvery = 0.2, pull = 20, grindHit = hit(0, 0, 0, 12, 12, 0.3, 0), finalRadius = 24, final = hit(0, 0, 0, 140, 160, 1.5, 60, 26) } },
		X = { id = "rnX", name = "윤회전생", desc = "초 오의. 컷씬: 하늘이 쪽빛으로 저물고 등 뒤 하늘에 거대한 윤회륜이 걸리며 둘레의 땅에서 지난 네 삶의 내가 일어선다 (그동안 무적). 전생의 군세가 적에게 번갈아 덮쳐 친다. 바퀴가 땅에 누워 둘레를 가두고 돌며 끌어당기고 모두가 나에게 모여드는 순간 다시 태어나며 금빛으로 터진다", pose = "ult_rinne_x", dur = 5.0, cd = 60, chi = 150, armor = true,
			mech = { kind = "rebirthCycle", cut = 1.5, army = 1.8, every = 0.15, range = 45, n = 2, strike = hit(0, 0, 0, 22, 20, 0.4, 6), cage = 1.0, cageEvery = 0.2, cageR = 34, pull = 30, grind = hit(0, 0, 0, 14, 12, 0.3, 0), merge = 0.4, finalRadius = 38, final = hit(0, 0, 0, 240, 270, 1.8, 80, 30) } },
	},
})
-- 업화권: 검은 불꽃과 붉은 사슬. 쌓인 업이 상대 발밑에서 지옥불로 터진다
table.insert(Config.Styles, {
	id = "eophwa",
	name = "업화권",
	hanja = "業火拳",
	icon = "🔥",
	grade = "윤회",
	rebirthStyle = 2,
	color = Color3.fromRGB(235, 40, 30),
	color2 = Color3.fromRGB(40, 12, 24),
	fx = "karma",
	chains = true, -- 두 팔에 감긴 붉게 달군 사슬과 검은 불꽃 (화면이 그린다)
	hidden = true,
	unlockHint = "두 번 환생한 몸으로 두 번째 윤회의 시련을 넘으면, 업을 진 그림자가 이 권을 남기고 간다",
	desc = "두 삶 동안 쌓인 업이 검은 불꽃이 되었다. 달군 사슬을 팔에 감고 치는 주먹마다 업이 상대에게 옮겨 붙고 업이 차면 발밑에서 지옥불이 솟는다.",
	gimmick = "업보: 다섯 번 맞힐 때마다 상대에게 업의 낙인이 찍히고 반 박자 뒤 발밑에서 검은 지옥불 기둥이 솟아 띄운다. 맞을수록 불은 더 무겁다 (균형 1.25배)",
	deflect = 0.24,
	postureMult = 1.25,
	speed = 1.1,
	pulse = { every = 5, kind = "karma", radius = 7, delay = 0.5, name = "업보", dmg = 36, posture = 32, stun = 0.6, kb = 6, up = 16 },
	stance = "stance_karma",
	combo = {
		{ id = "ep1", name = "업화탄권", pose = "karma_jab_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 11, 10, 0.3, 8) } },
		{ id = "ep2", name = "흑염권", pose = "karma_jab_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 11, 10, 0.3, 8) } },
		{ id = "ep3", name = "사슬회권", pose = "karma_chain", dur = 0.46, lunge = 2, hits = { hit(0.18, 6, 9, 9, 9, 0.35, 10, nil, true), hit(0.34, 6, 9, 9, 9, 0.35, 12, nil, true) } },
		{ id = "ep4", name = "겁화추", pose = "karma_smash", dur = 0.56, lunge = 4, hits = { hit(0.3, 7, 7, 24, 28, 0.7, 20, 12, true) } },
	},
	heavy = { id = "epH", name = "업화일권", pose = "karma_charge", dur = 0.66, lunge = 14, iframes = 0.2, hits = { hit(0.3, 9, 7, 30, 34, 0.7, 34) } },
	skills = {
		E = { id = "epE", name = "업화쇄", desc = "두 팔의 달군 사슬을 내던진다. 사슬은 가까운 적 셋에게 날아가 걸리고 검은 불이 사슬을 타고 번지며 적을 끌어온 뒤 발밑에서 지옥불로 터진다", pose = "karma_throw", dur = 0.6, cd = 8, chi = 20,
			mech = { kind = "karmaChains", n = 3, range = 28, hook = 0.18, hold = 0.42, pull = 40, hit = hit(0, 0, 0, 16, 14, 0.4, 0), burstRadius = 6, burst = hit(0, 0, 0, 30, 28, 0.6, 10, 14) } },
		R = { id = "epR", name = "겁화질주", desc = "검은 불꽃이 되어 앞으로 22칸 내달린다 (무적). 지나간 땅이 용암 틈으로 갈라져 타고 양옆으로 사슬이 휘몰아친다. 잠시 뒤 도화선처럼 불기둥 여덟이 차례로 치솟고 끝에서 크게 터진다", pose = "karma_dash", dur = 0.5, cd = 11, chi = 25, lunge = 22, iframes = 0.4,
			mech = { kind = "hellDash", dist = 22, width = 4.5, burn = 1.2, every = 0.3, hit = hit(0, 0, 0, 22, 20, 0.5, 10), burnHit = hit(0, 0, 0, 7, 6, 0.2, 0), erupt = 1.3, pillars = 8, step = 0.06, pillarRadius = 4.5, pillar = hit(0, 0, 0, 20, 20, 0.5, 4, 18), finalRadius = 9, final = hit(0, 0, 0, 40, 40, 0.8, 20, 24) } },
		G = { id = "epG", name = "업화지옥문", desc = "주먹으로 땅을 치면 앞의 땅이 갈라지며 붉은 글이 새겨진 거대한 지옥문이 솟는다. 문이 열리며 붉은 빛과 검은 불이 쏟아지고 문 안에서 뻗은 사슬이 둘레의 적을 문 앞으로 끌고 간다. 문이 쾅 닫히고 땅속으로 가라앉으며 지옥불 고리로 터진다", pose = "ult_karma", dur = 2.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "hellGate", dist = 14, rise = 0.6, open = 0.4, drag = 1.0, every = 0.2, dragR = 26, pull = 34, hit = hit(0, 0, 0, 12, 12, 0.3, 0), shut = 0.4, sink = 0.5, shutR = 12, shutHit = hit(0, 0, 0, 70, 70, 0.9, 20, 10), finalRadius = 20, final = hit(0, 0, 0, 120, 140, 1.5, 50, 28) } },
		X = { id = "epX", name = "팔열지옥", desc = "초 오의. 컷씬: 하늘이 핏빛이 되고 땅이 갈라지며 둘레에 검은 불기둥 여덟이 솟는다 (그동안 무적). 기둥이 하나씩 적에게 지옥불을 내리꽂고 땅에서 솟은 거대한 불의 두 손이 가운데를 맞잡아 짓누른다. 여덟 기둥이 머리 위로 모여 검은 해가 되고 땅을 내리치면 검은 해가 떨어져 둘레가 지옥불의 돔으로 터진다", pose = "ult_karma_x", dur = 5.0, cd = 60, chi = 150, armor = true,
			mech = { kind = "eightHells", cut = 1.4, every = 0.2, ringR = 30, range = 42, radius = 8, hit = hit(0, 0, 0, 40, 40, 0.7, 6, 20), hands = 0.9, pull = 34, clapR = 16, clap = hit(0, 0, 0, 90, 90, 1.0, 10, 10), sun = 0.9, finalRadius = 40, final = hit(0, 0, 0, 230, 260, 1.8, 80, 30) } },
	},
})
-- 무상권 (3.6판 새로): 모든 것은 지나간다. 닿는 것마다 사기처럼 금이 가고 재로 흩어진다. 머리 뒤에 이 빠진 은빛 후광
-- E 잔영멸 (재로 빚은 나 다섯) · R 화무십일 (잿빛 꽃이 피었다 시든다) · G 제행무상 (모래시계) · X 경화수월 (거울 열둘이 깨진다)
table.insert(Config.Styles, {
	id = "musangkwon",
	name = "무상권",
	hanja = "無常拳",
	icon = "🕯",
	grade = "윤회",
	rebirthStyle = 3,
	color = Color3.fromRGB(205, 212, 228),
	color2 = Color3.fromRGB(110, 210, 255),
	fx = "mist",
	ashHalo = true, -- 머리 뒤의 이 빠진 은빛 후광과 떨어지는 재 (화면이 그린다)
	hidden = true,
	unlockHint = "세 번 환생한 몸으로 세 번째 윤회의 시련을 넘으면, 재가 된 그림자가 이 권을 남기고 간다",
	desc = "세 번을 살고 나니 모든 것이 지나간다는 것을 알았다. 닿는 것마다 금이 가고 금 간 것은 재가 되어 흩어진다.",
	gimmick = "무상: 25% 확률로 공격이 몸을 비켜 간다. 네 번 맞힐 때마다 상대에게 사기 같은 금이 가고 잠시 뒤 산산이 깨져 재로 흩어진다. 빠르다 (동작 ×1.3)",
	deflect = 0.26,
	dodgeChance = 0.25,
	speed = 1.3,
	pulse = { every = 4, kind = "ashCrack", radius = 6, delay = 0.45, name = "무상인", dmg = 28, posture = 26, stun = 0.7, kb = 8, up = 6 },
	stance = "stance_mist",
	combo = {
		{ id = "xq1", name = "허장", pose = "ghost_palm_r", dur = 0.24, lunge = 4, hits = { hit(0.09, 6, 5, 8, 7, 0.25, 5) } },
		{ id = "xq2", name = "실장", pose = "ghost_palm_l", dur = 0.24, lunge = 4, hits = { hit(0.09, 6, 5, 8, 7, 0.25, 5) } },
		{ id = "xq3", name = "연무퇴", pose = "ghost_sweep", dur = 0.4, lunge = 2, hits = { hit(0.14, 0, 8, 8, 9, 0.35, 8, 6, true), hit(0.28, 0, 8, 8, 9, 0.35, 8, 6, true) } },
		{ id = "xq4", name = "멸영장", pose = "ghost_flash", dur = 0.44, lunge = 7, hits = { hit(0.2, 8, 6, 18, 20, 0.55, 22) } },
	},
	heavy = { id = "xqH", name = "일장무상", pose = "ghost_flash", dur = 0.52, lunge = 16, iframes = 0.3, hits = { hit(0.22, 9, 6, 24, 24, 0.6, 26) } },
	skills = {
		E = { id = "xqE", name = "잔영멸", desc = "재가 되어 앞으로 20칸을 스친다 (무적). 지나간 자리에 재로 빚은 내 모습 다섯이 남아 있다가, 차례로 금이 가고 무너지며 둘레를 친다", pose = "ghost_flash", dur = 0.5, cd = 8, chi = 20, lunge = 20, iframes = 0.4,
			mech = { kind = "ashStatues", dist = 20, n = 5, width = 4, hit = hit(0, 0, 0, 14, 12, 0.4, 8), crumble = 0.45, step = 0.1, radius = 6, burst = hit(0, 0, 0, 20, 18, 0.5, 12, 8) } },
		R = { id = "xqR", name = "화무십일", desc = "앞의 땅에 커다란 잿빛 꽃이 피어난다. 꽃잎 여덟이 적을 감싸 안으로 끌어들이다가, 꽃이 시들어 재로 무너지며 터진다", pose = "ghost_split", dur = 0.6, cd = 11, chi = 25,
			mech = { kind = "witherBloom", dist = 9, radius = 11, bloom = 0.35, hold = 0.9, every = 0.3, pull = 28, tick = hit(0, 0, 0, 10, 10, 0.3, 0), burst = hit(0, 0, 0, 42, 40, 0.8, 16, 12) } },
		G = { id = "xqG", name = "제행무상", desc = "둘레 26칸 위로 커다란 모래시계가 내려선다. 모래가 흐르는 동안 그 안의 적은 굼뜨고 재의 비를 맞는다. 모래가 다 흐르면 모래시계에 금이 가고 산산이 깨지며 모든 것이 모래 폭풍으로 흩어진다", pose = "ult_mist", dur = 2.4, cd = 30, chi = 100, armor = true,
			mech = { kind = "hourglass", radius = 26, descend = 0.5, run = 2.4, every = 0.3, slow = 0.5, tick = hit(0, 0, 0, 10, 10, 0.3, 0), crack = 0.35, final = hit(0, 0, 0, 130, 150, 1.5, 60, 20) } },
		X = { id = "mkX", name = "경화수월", desc = "초 오의. 세상의 빛깔이 빠진다 (그동안 무적). 둘레 36칸에 사람 키 세 배의 거울 열둘이 솟아 원을 이룬다. 거울 속에서 유리로 된 나의 그림자가 튀어나와 적을 치고 다른 거울로 돌아가기를 거듭한다. 거울마다 금이 번지고 모든 거울이 한가운데로 산산이 깨져 쏟아지며 모든 것이 재가 된다", pose = "ult_mist_x", dur = 4.6, cd = 60, chi = 150, armor = true,
			mech = { kind = "mirrorWorld", cut = 1.4, radius = 36, rise = 0.5, echo = 1.6, every = 0.25, hit = hit(0, 0, 0, 12, 10, 0.3, 0), crack = 0.5, final = hit(0, 0, 0, 230, 260, 1.8, 70, 26) } },
	},
})
-- 권왕신권: 머리 위의 금빛 관과 붉은 망토, 금빛 팔찌. 앞의 셋을 모두 품은 마지막 권
table.insert(Config.Styles, {
	id = "kwonwangsin",
	name = "권왕신권",
	hanja = "拳王神拳",
	icon = "👑",
	grade = "권왕",
	rebirthStyle = 4,
	color = Color3.fromRGB(255, 204, 70),
	color2 = Color3.fromRGB(200, 30, 45),
	fx = "king",
	crown = true, -- 머리 위의 금빛 관, 붉은 망토, 금빛 팔찌 (화면이 그린다)
	hidden = true,
	unlockHint = "네 번 환생한 몸으로 마지막 윤회의 시련을 넘으면, 네 삶의 그림자가 하나가 되어 이 권을 남기고 간다",
	desc = "네 번의 삶을 모두 넘은 자의 권. 주먹을 들면 하늘에서 금빛 주먹이 함께 내려오고 마지막에는 금빛 왕이 일어선다.",
	gimmick = "왕의 주먹: 네 번 맞힐 때마다 하늘에서 거대한 금빛 주먹이 상대를 내리찍는다. 앞의 세 권을 품었다: 공격의 10%를 비켜 가고 준 피해의 1.5%를 되찾는다",
	deflect = 0.3,
	dodgeChance = 0.1,
	lifesteal = 0.015,
	speed = 1.15,
	pulse = { every = 4, kind = "king", radius = 8, delay = 0.45, name = "왕의 주먹", dmg = 40, posture = 44, stun = 0.7, kb = 4, up = 12 },
	stance = "stance_king",
	combo = {
		{ id = "kw1", name = "왕권직타", pose = "king_jab_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 13, 12, 0.35, 10) } },
		{ id = "kw2", name = "왕권횡타", pose = "king_jab_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 13, 12, 0.35, 10) } },
		{ id = "kw3", name = "승천권", pose = "king_uppercut", dur = 0.44, lunge = 3, hits = { hit(0.2, 6, 6, 16, 18, 0.5, 6, 26) } },
		{ id = "kw4", name = "천하일권", pose = "king_hammer", dur = 0.56, lunge = 4, hits = { hit(0.3, 8, 8, 28, 32, 0.7, 24, 10, true) } },
	},
	heavy = { id = "kwH", name = "왕권일격", pose = "king_cannon", dur = 0.66, lunge = 10, iframes = 0.2, hits = { hit(0.3, 10, 8, 36, 40, 0.8, 40, nil, true) } },
	skills = {
		E = { id = "kwE", name = "왕권천타", desc = "등 뒤에 금빛 주먹 여섯이 부채꼴로 나타나 차례로 28칸을 내지른다. 마지막에 커다란 왕의 주먹이 가운데를 꿰뚫고 금빛 충격파가 줄지어 터진다", pose = "king_cannon", dur = 0.9, cd = 8, chi = 22,
			mech = { kind = "kingBarrage", n = 6, delay = 0.15, every = 0.08, length = 28, width = 3.5, hit = hit(0, 0, 0, 12, 12, 0.3, 10), finalAt = 0.12, final = hit(0, 0, 0, 34, 34, 0.7, 34, 8) } },
		R = { id = "kwR", name = "왕도강림", desc = "발밑에서 앞으로 붉은 길이 깔리고 그 위로 크게 뛰어올라 24칸 앞에 내려앉는다 (무적). 내려앉은 자리 둘레에서 왕관의 금빛 가시 여덟이 솟고 가시가 안으로 무너지며 터진다", pose = "king_dash", dur = 0.6, cd = 11, chi = 25, lunge = 24, jump = 36, iframes = 0.5,
			mech = { kind = "kingLeap", dist = 24, land = 0.42, landR = 9, hit = hit(0, 0, 0, 30, 30, 0.6, 14, 10), collapse = 0.4, spikeR = 8, burst = hit(0, 0, 0, 30, 30, 0.6, 8, 22) } },
		G = { id = "kwG", name = "패왕난무", desc = "둘레에 금빛 기둥 여덟이 솟아 왕의 투기장이 되고 적을 안으로 끌어들인다. 기둥마다 붉은 소매의 거대한 금빛 주먹이 나타나 차례로 한가운데를 내지르고 마지막에 땅속에서 솟은 주먹이 모두를 하늘로 올려친다", pose = "ult_king", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "kingArena", radius = 22, rise = 0.35, pull = 34, fists = 8, every = 0.12, width = 6, hit = hit(0, 0, 0, 14, 14, 0.5, 10, 4), upper = 0.3, final = hit(0, 0, 0, 140, 160, 1.6, 10, 46) } },
		X = { id = "kwX", name = "천하제일권", desc = "초 오의. 컷씬: 하늘이 금빛으로 갈라진다 (그동안 무적). 몸에서 금빛이 솟아 등 뒤에 관과 망토를 두른 하늘만 한 금빛 왕 (나의 모습)이 일어선다. 왕이 주먹을 당겨 하늘의 금빛을 모으고 가장 강한 적에게 내리꽂는다. 땅이 꺼지며 충격파 세 겹, 금빛 빛기둥 넷이 십자로 내달린 뒤, 하늘에서 빛의 왕관이 내려와 터진다", pose = "ult_king_x", dur = 5.0, cd = 60, chi = 150, armor = true,
			mech = { kind = "kingAvatar", cut = 1.5, rise = 0.8, charge = 0.6, punch = 0.3, range = 44, fistR = 20, fist = hit(0, 0, 0, 170, 180, 1.4, 40, 20), rings = 3, ringEvery = 0.2, ringHit = hit(0, 0, 0, 26, 26, 0.6, 40, 8), cross = 0.6, crossLen = 40, crossW = 7, crossHit = hit(0, 0, 0, 40, 40, 0.7, 20, 14), crownAt = 0.4, finalRadius = 28, final = hit(0, 0, 0, 190, 220, 1.8, 60, 30) } },
	},
})

-- 3.10판 몽유권 (두 번째 윤회의 꿈, 예전 호접몽권): 반쯤 잠든 채 꿈속을 걷는 권. 꿈에서는 문이 허공에 열리고 땅과 하늘이 뒤집히고,
-- 달이 손에 닿는다. 빛깔은 밤하늘빛과 달빛 (안개처럼 번지는 보라·남빛, 따뜻한 달빛 금빛)
-- E 꿈길 걸음 (달빛 디딤돌 길) · R 거꾸로 꿈 (중력이 뒤집힌다) · G 몽중몽 (떠다니는 섬·계단·문) · X 월하몽 (보름달과 밤 호수)
table.insert(Config.Styles, {
	id = "hojeop",
	name = "몽유권",
	hanja = "夢遊拳",
	icon = "🌙",
	grade = "윤회",
	rebirthStyle = 2,
	rebirthReq = 2,
	color = Color3.fromRGB(120, 124, 230),
	color2 = Color3.fromRGB(255, 232, 170),
	fx = "cloud",
	dreamMoon = true, -- 머리 뒤를 천천히 도는 초승달과 작은 별, 발밑에 번지는 꿈 안개 (화면이 그린다)
	hidden = true,
	secret = true,
	realmReq = 16,
	trialHp = 10,
	unlockHint = "두 번 환생한 몸으로, 연화정에서 꾸벅꾸벅 조는 몽선의 꿈 이야기를 들어주어라",
	desc = "두 번째 삶의 꿈속을 걷는 권. 반쯤 잠든 채 싸운다. 꿈에서는 문이 허공에 열리고 땅과 하늘이 뒤집히고 달이 손에 닿는다.",
	gimmick = "꿈길: 네 번 맞힐 때마다 상대 등 뒤 허공에 꿈의 문이 열려 상대를 빨아들였다가 뱉어 낸다. 잠결처럼 가볍다: 공격의 15%가 비켜 가고 동작 ×1.2",
	deflect = 0.24,
	dodgeChance = 0.15,
	speed = 1.2,
	pulse = { every = 4, kind = "dreamDoor", radius = 6, delay = 0.6, name = "꿈의 문", dmg = 28, posture = 26, stun = 0.8, kb = 2, up = 22 },
	stance = "stance_cloud",
	combo = {
		{ id = "hj1", name = "잠결 손", pose = "palm_r", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 9, 8, 0.3, 6) } },
		{ id = "hj2", name = "꿈결 손", pose = "palm_l", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 9, 8, 0.3, 6) } },
		{ id = "hj3", name = "뒤척임", pose = "circle_palm", dur = 0.42, lunge = 2, hits = { hit(0.16, 0, 8, 8, 8, 0.3, 8, 4, true), hit(0.3, 0, 8, 8, 8, 0.3, 8, 6, true) } },
		{ id = "hj4", name = "깨는 손", pose = "double_palm", dur = 0.46, lunge = 4, hits = { hit(0.22, 8, 6, 20, 22, 0.6, 24, 8) } },
	},
	heavy = { id = "hjH", name = "몽중일장", pose = "push_palm", dur = 0.6, lunge = 8, hits = { hit(0.28, 9, 7, 26, 28, 0.7, 40, 10, true) } },
	skills = {
		E = { id = "hjE", name = "꿈길 걸음", desc = "눈을 감은 채 앞으로 18칸을 걷는다 (그동안 무적). 발 앞 허공에 달빛 디딤돌이 하나씩 놓여 밤하늘 길이 되고 길 위의 적은 꾸벅 잠이 든다 (0.8초 기절). 길 끝에 닿으면 디딤돌이 차례로 별가루가 되어 솟구치며 잠든 적을 한 번 더 친다", pose = "dash_strike", dur = 0.55, cd = 8, chi = 20,
			mech = { kind = "dreamWalk", dist = 18, slide = 0.45, width = 4.5, sleep = 0.8, hit = hit(0, 0, 0, 20, 18, 0.3, 0, 4), final = hit(0, 0, 0, 50, 50, 0.9, 20, 14) } },
		R = { id = "hjR", name = "거꾸로 꿈", desc = "앞의 땅이 밤하늘이 되고 중력이 뒤집힌다. 그 안의 적은 하늘로 떨어지듯 거꾸로 떠오르다가, 꿈이 바로 서는 순간 땅에 내리꽂힌다", pose = "circle_palm", dur = 0.6, cd = 11, chi = 25,
			mech = { kind = "upsideDown", dist = 9, radius = 11, delay = 0.25, hold = 1.2, every = 0.3, tick = hit(0, 0, 0, 8, 8, 0.3, 0, 12), slam = hit(0, 0, 0, 40, 40, 0.8, 10, 0) } },
		G = { id = "hjG", name = "몽중몽", desc = "둘레 26칸이 꿈속이 된다. 밤하늘에 커다란 달이 뜨고 풀이 덮인 작은 섬과 끝이 없는 계단과 문들이 둥실 떠다닌다. 문이 적 곁에서 열렸다 닫힐 때마다 꿈에 베이고 마지막에 모든 것이 아래로 떨어지며 꿈에서 깬다", pose = "ult_raise", dur = 2.4, cd = 30, chi = 100, armor = true,
			mech = { kind = "dreamIsles", radius = 26, delay = 0.4, dur = 3.0, every = 0.3, slow = 0.6, tick = hit(0, 0, 0, 10, 10, 0.3, 0), final = hit(0, 0, 0, 130, 150, 1.5, 40, 24) } },
		X = { id = "hjX", name = "월하몽", desc = "초 오의. 컷씬: 밤이 내리고 하늘을 가득 채우는 보름달이 떠오른다 (그동안 무적). 둘레 40칸의 땅이 달을 비추는 고요한 밤 호수가 되고 등불과 문이 떠오른다. 적은 잠든 듯 둥실 떠올라 별의 소용돌이에 감기고 마지막에 달이 천천히 내려와 호수에 닿는 순간 하얀 빛이 소리 없이 번지며 모두 떨어진다", pose = "ult_bloom", dur = 4.6, cd = 60, chi = 150, armor = true,
			mech = { kind = "moonDream", cut = 1.4, rise = 0.5, drift = 2.0, every = 0.25, range = 40, hit = hit(0, 0, 0, 10, 10, 0.3, 0, 6), descend = 0.8, finalRadius = 36, final = hit(0, 0, 0, 230, 260, 1.8, 40, 20) } },
	},
})

-- 3.8판 공백권 (숨은 윤회 권법): 지워진 것, 있어서는 안 되는 빈칸. 검정과 흰색, 가끔 번쩍이는 붉은빛, 깨진 화면
-- 지도에도 이야기에도 나오지 않는다. 세상의 남동쪽 끝 '빈칸'의 이름 없는 자에게서만 (이스터에그)
-- E 소거 (선택 상자 속을 지운다) · R 끊김 (화면이 끊기듯 순간이동하며 친다) · G 허공 격자 · X 존재소거
table.insert(Config.Styles, {
	id = "gongbaek",
	name = "공백권",
	hanja = "空白拳",
	icon = "⬛",
	grade = "윤회",
	rebirthReq = 1,
	color = Color3.fromRGB(24, 22, 28),
	color2 = Color3.fromRGB(235, 235, 240),
	fx = "subspace",
	nullCubes = true, -- 몸 둘레에서 지직거리며 튀는 빈칸 상자 셋 (화면이 그린다)
	hidden = true,
	secret = true,
	realmReq = 16,
	trialHp = 10,
	unlockHint = "???",
	desc = "null. 이 권법의 설명은 지워졌다. 주먹이 닿은 자리는 비어 버리고 비어 버린 자리는 다시 채워지지 않는다.",
	gimmick = "빈칸: 네 번 맞힐 때마다 상대가 검은 네모 칸에 지워졌다가 깨진 화면처럼 돌아온다. 끊김: 공격의 12%가 몸을 비켜 간다 (지직). 동작 ×1.25",
	deflect = 0.24,
	dodgeChance = 0.12,
	speed = 1.25,
	pulse = { every = 4, kind = "voidCell", radius = 6, delay = 0.4, name = "빈칸", dmg = 30, posture = 28, stun = 0.7, kb = 4, up = 4 },
	stance = "stance_subspace",
	combo = {
		{ id = "gb1", name = "지직", pose = "void_palm_r", dur = 0.24, lunge = 4, hits = { hit(0.09, 6, 5, 9, 8, 0.28, 6) } },
		{ id = "gb2", name = "끊김", pose = "void_palm_l", dur = 0.24, lunge = 4, hits = { hit(0.09, 6, 5, 9, 8, 0.28, 6) } },
		{ id = "gb3", name = "되감기", pose = "back_spin_kick", dur = 0.42, lunge = 2, hits = { hit(0.16, 0, 8, 8, 8, 0.3, 10, nil, true), hit(0.3, 0, 8, 8, 8, 0.3, 10, nil, true) } },
		{ id = "gb4", name = "덮어쓰기", pose = "void_push", dur = 0.46, lunge = 5, hits = { hit(0.22, 8, 6, 20, 22, 0.6, 26) } },
	},
	heavy = { id = "gbH", name = "빈 주먹", pose = "void_point", dur = 0.58, lunge = 10, iframes = 0.2, hits = { hit(0.26, 9, 6, 26, 28, 0.7, 36, 6) } },
	skills = {
		E = { id = "gbE", name = "소거", desc = "앞에 흰 선택 상자가 그어지고 깜박인다. 상자 안의 모든 것이 검게 지워졌다가, 상자가 화소 조각으로 부서진다", pose = "void_point", dur = 0.55, cd = 8, chi = 20,
			mech = { kind = "eraseBox", dist = 3, length = 24, width = 9, delay = 0.35, hit = hit(0, 0, 0, 34, 30, 0.7, 10, 6), shardAt = 0.25, shard = hit(0, 0, 0, 14, 12, 0.3, 14) } },
		R = { id = "gbR", name = "끊김", desc = "화면이 끊기듯 둘레의 적 넷 사이를 순간이동하며 친다 (그동안 무적). 지나간 자리마다 어긋난 잔상이 남고 마지막 적의 등 뒤에 나타난다", pose = "void_sink", dur = 0.7, cd = 11, chi = 25, iframes = 0.7,
			mech = { kind = "glitchBlink", n = 4, range = 26, delay = 0.08, every = 0.13, hit = hit(0, 0, 0, 22, 20, 0.5, 8, 4) } },
		G = { id = "gbG", name = "허공 격자", desc = "둘레 26칸의 빛깔이 빠지고 땅이 흰 격자의 검은 허공이 된다. 허공 위로 붉은 null 글자가 떠다니며 적을 가운데로 끌어 지우다가, 허공이 한 점으로 오그라든 뒤 흰 잡음으로 터진다", pose = "void_gather", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "voidGrid", radius = 26, delay = 0.35, dur = 2.6, every = 0.3, pull = 26, tick = hit(0, 0, 0, 10, 10, 0.3, 0), collapse = 0.35, final = hit(0, 0, 0, 130, 150, 1.5, 30, 20) } },
		X = { id = "gbX", name = "존재소거", desc = "초 오의. 화면이 깨진다 (그동안 무적). 둘레 40칸에 검은 화면 균열이 미끄러지고 하늘에서 빈칸 상자들이 적에게 떨어진다. 모든 것이 멈추고 빛깔이 뒤집힌 뒤, 삑 소리 한 번에 둘레가 화소 조각으로 무너진다", pose = "ult_void", dur = 4.4, cd = 60, chi = 150, armor = true,
			mech = { kind = "nullOut", cut = 1.4, range = 40, rain = 2.0, every = 0.12, n = 2, cubeRadius = 5, hit = hit(0, 0, 0, 10, 10, 0.3, 4, 4), freeze = 0.5, finalRadius = 40, final = hit(0, 0, 0, 230, 260, 1.8, 50, 20) } },
	},
})

------------------------------------------------------------------------
-- 3.1판: 극 권법. 초 권법을 넘어선 권법으로, 세 번 환생한 몸만 얻는다 (천상 윤회대의 사부에게)
-- 초 오의(X) 위에 극 패시브가 있다: 싸우며 극을 채우면 서버 전체에 컷씬이 흐르고 세상이 바뀌고 기술이 모두 바뀐다
------------------------------------------------------------------------
Config.GEUK_REQ = { geukilwol = { base = "ilwol", lv = 20, rebirth = 3 } }
-- 극 일월신권: 어깨 뒤에 작은 해와 달이 떠 돈다. 극이 차면 해와 달이 미친 듯이 번갈아 뜨다가 세상이 황혼에 멈춘다
table.insert(Config.Styles, {
	id = "geukilwol",
	name = "극 일월신권",
	hanja = "極日月神拳",
	icon = "🌗",
	grade = "극",
	geuk = true,
	color = Color3.fromRGB(255, 190, 70),
	color2 = Color3.fromRGB(205, 220, 255),
	fx = "eclipse",
	sunMoonOrbs = true, -- 어깨 뒤의 해와 달 (화면이 그린다). 황혼에는 머리 뒤의 황혼 고리로 합쳐진다
	hidden = true,
	secret = true,
	realmReq = 12,
	styleReq = "ilwol",
	trialHp = 12,
	unlockHint = "일월신권을 숙련 20까지 쌓고 세 번 환생한 자만이, 천상 윤회대의 황혼권존을 만난다",
	desc = "일월신권의 끝. 해와 달을 쥐던 손이 이제 해와 달을 부린다. 싸움이 무르익으면 해와 달이 미친 듯이 번갈아 뜨다가 세상이 황혼에 멈추고 그 황혼 속에서 모든 수가 다른 것이 된다.",
	gimmick = "극 패시브 · 일월극변: 맞히고 맞으며 극(100)을 채우면 서버 전체에 컷씬이 흐르고 40초 동안 세상이 황혼이 된다. 그동안 모든 기술이 황혼의 기술로 바뀌고 (더 세다), 연타·강타 피해 1.3배. 낮에는 주는 피해 +20%, 밤에는 받는 피해 -20%. 모든 기술 대기 30% 짧음. 초 오의(X)가 있다",
	deflect = 0.34,
	postureMult = 1.8,
	speed = 1.15,
	cdMult = 0.7,
	sunMoon = { day = 1.2, night = 0.8 },
	pulse = { every = 3, kind = "eclipse", radius = 13, delay = 0.3, name = "일월", dmg = 55, posture = 46, stun = 0.6, kb = 20, up = 8 },
	-- 극: 맞힐 때 2 (기술은 1), 맞을 때 4. 100이면 일월극변 (컷씬 3초 뒤 황혼 40초)
	geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 3, dur = 40 },
	stance = "stance_sunmoon",
	combo = {
		{ id = "gw1", name = "극 일출장", pose = "sun_palm_r", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 28, 18, 0.35, 9) } },
		{ id = "gw2", name = "극 월하장", pose = "moon_palm_l", dur = 0.26, lunge = 3, hits = { hit(0.1, 6, 5, 28, 18, 0.35, 9) } },
		{ id = "gw3", name = "극 일륜각", pose = "sun_wheel", dur = 0.4, lunge = 2, hits = { hit(0.2, 6, 7, 32, 26, 0.45, 18, 6, true) } },
		{ id = "gw4", name = "극 월인권", pose = "moon_seal", dur = 0.46, lunge = 3, hits = { hit(0.22, 9, 6, 44, 42, 0.6, 36) } },
	},
	heavy = { id = "gwH", name = "일월극벽", pose = "eclipse_push", dur = 0.72, lunge = 5, hits = { hit(0.4, 15, 8, 85, 110, 1.0, 64, 10, true) } },
	skills = {
		E = { id = "gwE", name = "일월쌍륜", desc = "해의 원반과 달의 원반을 양옆으로 던진다. 두 원반은 서로 엇갈리는 활을 그리며 앞으로 날아가 지나는 적을 태우고 베다가, 30칸 앞에서 만나 일식처럼 터진다", pose = "moon_throw", dur = 0.6, cd = 7, chi = 20,
			mech = { kind = "twinDiscs", dist = 30, swing = 9, time = 0.6, every = 0.06, radius = 5.5, hit = hit(0, 0, 0, 34, 26, 0.45, 10), burstRadius = 10, burst = hit(0, 0, 0, 57, 56, 0.8, 30, 10) } },
		R = { id = "gwR", name = "일월환보", desc = "제자리에 해를 터뜨리며 앞으로 22칸 사라졌다 나타난다 (무적). 지나간 길을 달빛이 베고 내려선 자리에서 초승달이 둥글게 터진다", pose = "sun_wheel", dur = 0.6, cd = 10, chi = 25, lunge = 22, iframes = 0.45,
			mech = { kind = "solarLunarStep", dist = 22, width = 5, sunRadius = 9, sun = hit(0, 0, 0, 46, 40, 0.7, 24, 10), moon = hit(0, 0, 0, 46, 36, 0.6, 10), landRadius = 10, land = hit(0, 0, 0, 57, 56, 0.8, 30, 12) } },
		G = { id = "gwG", name = "대일월천", desc = "등 뒤에 해와 달이 떠오른다. 해는 불의 빛줄기로 앞의 땅을 앞뒤로 쓸어 태우고 달은 거대한 초승달 셋을 차례로 내리꽂는다. 둘이 적 위에서 부딪쳐 일식이 되고 땅이 갈라지며 일식이 땅에 박혀 빛의 돔으로 터진다", pose = "sun_moon_call", dur = 2.6, cd = 30, chi = 100, armor = true,
			mech = { kind = "sunMoonFall", dist = 14, summon = 0.7, beam = 1.2, every = 0.15, sweep = 9, width = 5, hit = hit(0, 0, 0, 18, 14, 0.3, 0), slams = 3, slamEvery = 0.36, travel = 0.22, slamRadius = 10, slam = hit(0, 0, 0, 57, 50, 0.7, 16, 12), merge = 0.5, finalRadius = 26, final = hit(0, 0, 0, 288, 290, 1.6, 70, 28) } },
		X = { id = "gwX", name = "일월개벽", desc = "초 오의. 컷씬: 세상이 어두워지고 등 뒤 지평선 양쪽에서 거대한 해와 달이 솟는다 (그동안 무적). 해와 달이 나를 두고 점점 빨리 돌며 번갈아 적을 친다 (해는 불기둥, 달은 초승달). 둘이 머리 위에서 부딪쳐 하늘에 거대한 일식이 걸리면 세상의 빛깔이 빠지고 일식의 빛살이 쏟아진다. 하늘로 주먹을 내지르면 일식이 금 가고 깨지며 새벽빛으로 터진다", pose = "ult_genesis", dur = 5.2, cd = 60, chi = 150, armor = true,
			mech = { kind = "eclipseGenesis", cut = 1.5, orbit = 1.4, orbitEvery = 0.2, orbitN = 3, orbitR = 30, orbitHit = hit(0, 0, 0, 28, 20, 0.35, 4), collide = 0.4, rays = 1.4, every = 0.1, range = 55, n = 5, radius = 6, hit = hit(0, 0, 0, 23, 16, 0.35, 4), finalAt = 0.4, finalRadius = 40, final = hit(0, 0, 0, 379, 370, 1.8, 80, 32) } },
	},
	-- 황혼 (일월극변 동안): 기술이 모두 바뀐다. 해와 달이 하나로 겹친 노을빛
	twilight = {
		name = "황혼",
		color = Color3.fromRGB(255, 120, 60),
		color2 = Color3.fromRGB(165, 95, 235),
		dmg = 1.3,
		pulse = { every = 3, kind = "dusk", radius = 15, delay = 0.3, name = "황혼", dmg = 74, posture = 60, stun = 0.7, kb = 24, up = 10 },
		heavy = { id = "gtH", name = "황혼일권", pose = "eclipse_push", dur = 0.72, lunge = 6, hits = { hit(0.4, 18, 10, 115, 140, 1.1, 70, 12, true) } },
		skills = {
			E = { id = "gtE", name = "황혼참", desc = "노을빛 초승달 다섯을 부채꼴로 던진다. 초승달은 28칸 날아갔다가 되돌아오며 오갈 때 한 번씩 벤다", pose = "moon_throw", dur = 0.55, cd = 6, chi = 18,
				mech = { kind = "duskFan", n = 5, spread = 80, dist = 28, time = 0.7, every = 0.05, radius = 4.5, hit = hit(0, 0, 0, 49, 30, 0.45, 10) } },
			R = { id = "gtR", name = "석양보", desc = "노을이 되어 가까운 적 다섯의 등 뒤로 차례로 나타나며 벤다 (무적). 지나간 노을빛 줄이 모두 한꺼번에 터진다", pose = "sun_wheel", dur = 0.8, cd = 9, chi = 22,
				mech = { kind = "duskChain", n = 5, range = 30, every = 0.12, delay = 0.08, hit = hit(0, 0, 0, 58, 36, 0.6, 8, 6), burstAt = 0.35, width = 4, burst = hit(0, 0, 0, 66, 50, 0.7, 20, 10) } },
			G = { id = "gtG", name = "황혼낙일", desc = "하늘 저편에서 거대한 석양이 내려와 앞의 땅에 닿고 땅이 노을빛 바다가 된다. 석양이 가라앉는 동안 바다 위의 적은 타며 굼뜨고 노을빛 물결 넷이 퍼지고 달빛 기둥이 솟는다. 다 잠기면 바다가 잠깐 식어 고요해졌다가 노을 불꽃의 왕관으로 솟구친다", pose = "sun_moon_call", dur = 2.6, cd = 26, chi = 100, armor = true,
				mech = { kind = "sunsetSea", dist = 12, descend = 0.7, sink = 1.6, every = 0.2, radius = 24, hit = hit(0, 0, 0, 18, 10, 0.3, 0), waves = 4, wave = hit(0, 0, 0, 55, 36, 0.6, 24, 8), beams = 8, beamRadius = 5, beam = hit(0, 0, 0, 51, 32, 0.6, 4, 20), dark = 0.3, finalRadius = 28, final = hit(0, 0, 0, 418, 330, 1.6, 70, 30) } },
			X = { id = "gtX", name = "일월동귀", desc = "황혼의 초 오의. 컷씬: 하늘이 노을로 물들고 양쪽에서 거대한 석양과 달이 내려온다 (그동안 무적). 둘은 빨려 들며 작아져 두 손에 맺히고 손을 떠나 발밑 진의 테두리를 서로 반대로 내달려 불의 원을 그린다. 앞에서 만난 둘은 황혼의 구슬이 되어 머리 위로 떠올라 둘레를 빨아들이다가 한 점으로 줄어들고 세상이 노을빛으로 하얗게 터진다", pose = "ult_dusk", dur = 4.4, cd = 50, chi = 150, armor = true,
				mech = { kind = "twilightCollapse", cut = 1.3, gather = 0.8, circle = 1.2, every = 0.15, rim = 26, rimHit = hit(0, 0, 0, 40, 22, 0.4, 4), fuse = 0.6, pull = 40, collapse = 0.35, finalRadius = 50, final = hit(0, 0, 0, 618, 470, 2.0, 90, 34) } },
		},
	},
})

-- 3.16판: 극 공백권. 공백권의 끝. 세상 끝 벼랑 너머 망각의 정원에서만 (격자지기에게)
-- 극 패시브 · 격자 전개: 극이 차면 선 자리에서 흰 3차원 격자 공간이 한 점에서 천천히 펼쳐져 30초 동안 머문다
Config.GEUK_REQ.geuknull = { base = "gongbaek", lv = 20, rebirth = 3 }
table.insert(Config.Styles, {
	id = "geuknull",
	name = "극 공백권",
	hanja = "極空白拳",
	icon = "⬜",
	grade = "극",
	geuk = true,
	color = Color3.fromRGB(238, 238, 244),
	color2 = Color3.fromRGB(230, 40, 60),
	fx = "subspace",
	nullCubes = true,
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "gongbaek",
	trialHp = 14,
	unlockHint = "공백권을 숙련 20까지 쌓고 세 번 환생한 자만이, 세상 끝 너머 망각의 정원에서 격자지기를 만난다",
	desc = "공백권의 끝. 지우던 손이 이제 빈 곳에 좌표를 긋는다. 싸움이 무르익으면 그가 선 자리에서 흰 격자가 한 점에서부터 천천히 펼쳐져 공간이 되고 그 격자 안은 모두 그의 것이 된다.",
	gimmick = "극 패시브 · 격자 전개: 맞히고 맞으며 극(100)을 채우면 서버 전체에 알림이 뜨고 선 자리에서 흰 3차원 격자 공간이 한 점에서부터 천천히 펼쳐져 (4.5초) 30초 동안 머문다 (반지름 100칸, 높이 84칸. 둘레는 허공에서 끊긴다). 격자 안의 적은 굼뜨고 1초마다 격자에 베이며 그동안 모든 기술이 격자의 기술로 바뀌고 연타·강타 피해 1.3배. 빈칸: 세 번 맞힐 때마다 빈칸이 터진다. 끊김: 공격의 15%가 몸을 비켜 간다. 동작 ×1.3",
	deflect = 0.26,
	dodgeChance = 0.15,
	postureMult = 1.6,
	speed = 1.3,
	cdMult = 0.75,
	pulse = { every = 3, kind = "voidCell", radius = 9, delay = 0.35, name = "극 빈칸", dmg = 52, posture = 48, stun = 0.7, kb = 8, up = 6 },
	geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.6, dur = 30 },
	-- 격자 전개 (3.16.2판): 반지름 radius, 높이 top, 격자 칸 step (가로) · levels (층 높이), 펼쳐지는 시간 unfold. 둘레는 둥글고 들쭉날쭉하게 허공에서 끊긴다
	geukDomain = { radius = 100, top = 84, step = 26, levels = { 6, 28, 50, 72 }, unfold = 4.5, slow = 0.55, every = 1, tick = hit(0, 0, 0, 16, 16, 0.3, 0) },
	stance = "stance_subspace",
	combo = {
		{ id = "gn1", name = "극 지직", pose = "void_palm_r", dur = 0.22, lunge = 4, hits = { hit(0.08, 6, 5, 24, 18, 0.3, 8) } },
		{ id = "gn2", name = "극 끊김", pose = "void_palm_l", dur = 0.22, lunge = 4, hits = { hit(0.08, 6, 5, 24, 18, 0.3, 8) } },
		{ id = "gn3", name = "극 되감기", pose = "back_spin_kick", dur = 0.4, lunge = 2, hits = { hit(0.15, 0, 8, 22, 20, 0.35, 12, nil, true), hit(0.28, 0, 8, 22, 20, 0.35, 12, nil, true) } },
		{ id = "gn4", name = "극 덮어쓰기", pose = "void_push", dur = 0.44, lunge = 5, hits = { hit(0.22, 9, 6, 40, 44, 0.6, 30) } },
	},
	heavy = { id = "gnH", name = "극 빈 주먹", pose = "void_point", dur = 0.56, lunge = 12, iframes = 0.25, hits = { hit(0.26, 10, 7, 72, 100, 0.9, 50, 8) } },
	skills = {
		E = { id = "gnE", name = "좌표선", desc = "앞의 허공에 흰 좌표축 세 줄이 별 모양으로 그어진다. 줄을 따라 공간이 위아래로 어긋나며 베고 다시 붙으며 한 번 더 벤다", pose = "void_point", dur = 0.5, cd = 7, chi = 20,
			mech = { kind = "coordSlash", dist = 13, len = 32, n = 3, width = 3.5, delay = 0.35, hit = hit(0, 0, 0, 58, 52, 0.7, 12, 6), seamAt = 0.3, seam = hit(0, 0, 0, 26, 22, 0.35, 8) } },
		R = { id = "gnR", name = "좌표 교환", desc = "가장 가까운 적과 나를 흰 격자 상자에 가두고 좌표를 맞바꾼다 (그동안 무적). 적이 서 있던 자리에 내가, 내가 서 있던 자리에 적이 놓이고 그 상자가 오그라들며 터진다", pose = "void_sink", dur = 0.6, cd = 9, chi = 22, iframes = 0.6,
			mech = { kind = "coordSwap", n = 1, range = 36, delay = 0.18, every = 0.3, radius = 9, hit = hit(0, 0, 0, 70, 64, 0.8, 4, 4), implode = 0.3, final = hit(0, 0, 0, 110, 100, 0.9, 20, 10) } },
		G = { id = "gnG", name = "천공 격자", desc = "가까운 적의 하늘에 거대한 흰 격자 정육면체가 짜여 내려꽂힌다. 땅에 격자가 새겨지고 칸마다 붉게 세 번 터지다가, 정육면체가 산산이 흩어진다", pose = "void_gather", dur = 1.6, cd = 26, chi = 100, armor = true,
			mech = { kind = "latticeDrop", range = 40, dist = 14, size = 26, appear = 0.55, fall = 0.3, hit = hit(0, 0, 0, 100, 140, 1.2, 10, 14), waves = 3, every = 0.28, tick = hit(0, 0, 0, 34, 40, 0.45, 0), finalAt = 0.35, final = hit(0, 0, 0, 200, 260, 1.5, 44, 20) } },
		X = { id = "gnX", name = "차원 절단", desc = "초 오의. 컷씬 (그동안 무적): 손끝에서 흰 격자가 하늘로 뻗는다. 둘레 52칸에 흰 격자 하늘이 둥글게 짜이고 거대한 빛의 칼날 판이 공간을 여섯 번 가른다 (가를 때마다 공간이 어긋난다). 멈추고 빛깔이 뒤집힌 뒤, 모든 격자가 한 점으로 빨려 들어 하얗게 터진다", pose = "ult_void", dur = 4.6, cd = 55, chi = 150, armor = true,
			mech = { kind = "dimensionCut", cut = 1.6, range = 52, build = 0.7, slices = 6, every = 0.32, hit = hit(0, 0, 0, 48, 56, 0.6, 0), freeze = 0.45, finalRadius = 52, final = hit(0, 0, 0, 340, 440, 2.0, 70, 26) } },
	},
	-- 격자 공간 (격자 전개 동안): 기술이 모두 바뀐다
	twilight = {
		name = "격자 공간",
		color = Color3.fromRGB(255, 255, 255),
		color2 = Color3.fromRGB(230, 40, 60),
		dmg = 1.3,
		pulse = { every = 3, kind = "voidCell", radius = 12, delay = 0.3, name = "격자", dmg = 70, posture = 64, stun = 0.8, kb = 10, up = 8 },
		heavy = { id = "gxH", name = "좌표 고정", pose = "void_point", dur = 0.56, lunge = 14, iframes = 0.3, hits = { hit(0.26, 12, 9, 110, 150, 1.1, 60, 10) } },
		skills = {
			E = { id = "gxE", name = "격자선 베기", desc = "펼친 격자 공간 안의 적 여섯 (어디 있든)이 선 자리를 지나는 격자선 셋 (가로·세로·높이)이 공간 끝에서 끝까지 붉게 켜졌다가, 선째 벤다. 그 둘레의 격자도 함께 붉게 지직인다", pose = "void_point", dur = 0.5, cd = 6, chi = 18,
				mech = { kind = "gridLine", n = 6, delay = 0.35, hit = hit(0, 0, 0, 80, 72, 0.8, 8, 6), seamAt = 0.25, seam = hit(0, 0, 0, 38, 34, 0.4, 6) } },
			R = { id = "gxR", name = "격자 질주", desc = "격자선을 따라 직각으로 꺾어 달리며 공간 안의 적 다섯을 차례로 친다 (무적). 지나간 격자선이 하얗게 타오른다", pose = "void_sink", dur = 0.9, cd = 8, chi = 22, iframes = 0.9,
				mech = { kind = "gridRun", n = 5, delay = 0.08, every = 0.14, hit = hit(0, 0, 0, 70, 62, 0.6, 8, 4) } },
			G = { id = "gxG", name = "격자 수축", desc = "펼친 격자 공간 전체가 적이 가장 많은 곳으로 오그라들며 (선이 붉어진다) 공간 안의 적을 모두 끌어모은다. 잠깐 버티다가 다시 튕겨 펼쳐지며 그 자리가 하얗게 터진다", pose = "void_gather", dur = 2.0, cd = 22, chi = 90, armor = true,
				mech = { kind = "gridCrush", pull = 1.0, every = 0.2, power = 46, tick = hit(0, 0, 0, 30, 30, 0.3, 0), hold = 0.3, finalRadius = 26, final = hit(0, 0, 0, 340, 380, 1.7, 60, 28) } },
			X = { id = "gxX", name = "공간 접기", desc = "격자의 초 오의 (그동안 무적). 펼친 공간의 네 벽이 네 번에 걸쳐 안으로 접혀 들며 공간 안의 적을 짓누르고 위아래로 눌려 한 점이 된 뒤, 공간째 지워진다. 격자 공간은 여기서 끝난다", pose = "ult_void", dur = 4.4, cd = 50, chi = 140, armor = true,
				mech = { kind = "domainFold", cut = 1.3, folds = 4, every = 0.38, power = 30, hit = hit(0, 0, 0, 72, 72, 0.8, 0), squash = 0.5, final = hit(0, 0, 0, 520, 560, 2.2, 80, 30) } },
		},
	},
})

-- 3.22판: 극 광속권. 진 풍신각의 끝. 지옥 황천 나루의 질주귀에게 (세 번 환생한 몸만)
-- 극 패시브 · 초가속: 극이 차면 세상이 느려 보일 만큼 빨라지고 (둘레의 적이 굼뜨다), 30초 동안 모든 기술이 바뀌고 모든 타격이 잔상으로 한 번 더 친다
-- 평소 패시브 · 가속: 맞힐수록 걸음이 빨라지고 (최대 5단계), 맞으면 풀린다. 네 번 맞힐 때마다 음속 충격
Config.GEUK_REQ.geukspeed = { base = "pungsin2", lv = 20, rebirth = 3 }
table.insert(Config.Styles, {
	id = "geukspeed",
	name = "극 광속권",
	hanja = "極光速拳",
	icon = "🌠",
	grade = "극",
	geuk = true,
	color = Color3.fromRGB(120, 225, 255),
	color2 = Color3.fromRGB(255, 215, 110),
	fx = "wind",
	speedTrail = true, -- 달릴 때 잔상이 늘어선다 (화면이 그린다)
	hidden = true,
	secret = true,
	realmReq = 17,
	styleReq = "pungsin2",
	trialHp = 13,
	unlockHint = "진 풍신각을 숙련 20까지 쌓고 세 번 환생한 자만이, 지옥 황천 나루에서 질주귀를 만난다",
	desc = "진 풍신각의 끝. 바람을 앞지르던 발이 소리를 앞지르고 끝내 빛까지 앞지른다. 그의 주먹은 맞고 나서야 보이고 그가 지나간 자리엔 잔상만 남는다. 싸움이 무르익으면 세상이 느려 보일 만큼 빨라지고 그 속에서 그만 홀로 번개처럼 달린다.",
	gimmick = "극 패시브 · 초가속: 맞히고 맞으며 극(100)을 채우면 서버 전체에 컷씬이 흐르고 30초 동안 초가속에 든다. 둘레 90칸의 적은 굼뜨고 (이동 ×0.35), 내 걸음은 ×1.6, 모든 타격이 0.2초 뒤 잔상으로 절반만큼 한 번 더 친다. 그동안 기술이 모두 초가속의 기술로 바뀌고 (더 세다), 연타·강타 피해 1.3배. 가속: 맞힐 때마다 걸음이 5%씩 빨라진다 (최대 5단계, 3초 안 맞히면 풀리고 맞으면 반으로). 네 번 맞힐 때마다 음속 충격. 모든 기술 대기 28% 짧음. 초 오의(X)가 있다",
	deflect = 0.3,
	postureMult = 1.5,
	speed = 1.4,
	dashCd = 0.45,
	cdMult = 0.72,
	haste = { max = 5, move = 0.05, decay = 3 },
	pulse = { every = 4, kind = "sonic", radius = 11, delay = 0.12, name = "음속 충격", dmg = 50, posture = 42, stun = 0.5, kb = 26, up = 4 },
	geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.3, dur = 30 },
	geukHaste = { radius = 90, every = 0.25, slow = 0.35, walk = 1.6, echo = 0.5, echoDelay = 0.2 },
	stance = "stance_light",
	combo = {
		{ id = "gs1", name = "극 광권", pose = "lt_flick", dur = 0.2, lunge = 4, hits = { hit(0.07, 6, 5, 26, 16, 0.3, 6) } },
		{ id = "gs2", name = "극 섬권", pose = "lt_flick2", dur = 0.2, lunge = 4, hits = { hit(0.07, 6, 5, 26, 16, 0.3, 6) } },
		{ id = "gs3", name = "극 쾌타", pose = "lt_blitz", dur = 0.4, lunge = 3, hits = { hit(0.08, 6, 5, 10, 8, 0.2, 2), hit(0.16, 6, 5, 10, 8, 0.2, 2), hit(0.24, 6, 5, 10, 8, 0.2, 2), hit(0.32, 6, 5, 14, 12, 0.3, 6) } },
		{ id = "gs4", name = "극 음속각", pose = "lt_sonic", dur = 0.46, lunge = 4, hits = { hit(0.2, 7, 6, 46, 44, 0.6, 34, 6, true) } },
	},
	heavy = { id = "gsH", name = "극 관통", pose = "lt_pierce", dur = 0.6, lunge = 18, iframes = 0.25, hits = { hit(0.28, 16, 7, 80, 100, 0.9, 56, 8, true) } },
	skills = {
		E = { id = "gsE", name = "광속 관통", desc = "몸을 빛으로 쏘아 앞의 적들을 34칸 꿰뚫고 나타난다 (무적). 지나간 자리에 빛의 줄이 남고 잠시 뒤 줄 전체가 한꺼번에 터지며 한 번 더 벤다", pose = "lt_lance", dur = 0.55, cd = 7, chi = 20, lunge = 34, iframes = 0.35,
			mech = { kind = "lightLance", dist = 34, width = 5, hit = hit(0, 0, 0, 62, 52, 0.7, 10, 6), delay = 0.5, det = hit(0, 0, 0, 40, 34, 0.5, 18, 12) } },
		R = { id = "gsR", name = "음속 돌파", desc = "소리의 벽을 뚫고 26칸을 달린다 (무적). 벽이 깨지는 순간 몸 뒤로 하얀 증기 원뿔이 터지며 닿은 적이 크게 튕겨 나간다", pose = "lt_boom", dur = 0.6, cd = 10, chi = 25, lunge = 26, iframes = 0.5,
			mech = { kind = "sonicBoom", dist = 26, width = 6, hit = hit(0, 0, 0, 48, 40, 0.6, 14, 4), coneAt = 0.3, coneLen = 22, coneWidth = 16, cone = hit(0, 0, 0, 78, 76, 1.0, 46, 12) } },
		G = { id = "gsG", name = "유성 질주", desc = "순식간에 사라져 둘레를 별 모양으로 열 번 가로지른다 (무적). 달린 길마다 빛의 선이 남아 지나는 적을 베고 마지막에 모든 선이 한꺼번에 번쩍이며 터진다", pose = "lt_run", dur = 2.0, cd = 28, chi = 100, armor = true,
			mech = { kind = "meteorRun", radius = 22, n = 10, every = 0.14, width = 5, hit = hit(0, 0, 0, 26, 22, 0.35, 6, 6), finalAt = 0.3, finalRadius = 26, final = hit(0, 0, 0, 250, 260, 1.5, 60, 24) } },
		X = { id = "gsX", name = "광속 일섬", desc = "초 오의. 짧은 컷씬 (그동안 무적): 출발선에서 몸을 낮춘다. 음속, 광속, 초광속, 세 걸음으로 점점 더 길게 내달린다. 첫 걸음은 소리를 넘고 둘째는 빛이 되고 셋째는 지나간 자리마저 남기지 않는다. 달린 길 위의 모든 적을 베고 끝에서 소리가 한꺼번에 따라붙어 충격파로 터진다", pose = "lt_ult", dur = 4.2, cd = 55, chi = 150, armor = true,
			mech = { kind = "lightDash", cut = 1.0, charge = 0.5, gap = 0.3, lens = { 24, 38, 56 }, mul = { 0.25, 0.3, 0.45 }, width = 9, hit = hit(0, 0, 0, 340, 330, 1.6, 70, 26), boomAt = 0.45, boomRadius = 36, boom = hit(0, 0, 0, 220, 230, 1.5, 70, 30) } },
	},
	-- 초가속 (극 패시브 동안): 기술이 모두 바뀐다. 빛과 소리가 아닌 '시간'을 다룬다
	twilight = {
		name = "초가속",
		color = Color3.fromRGB(255, 215, 110),
		color2 = Color3.fromRGB(120, 225, 255),
		dmg = 1.3,
		pulse = { every = 3, kind = "sonicx", radius = 14, delay = 0.1, name = "초가속", dmg = 68, posture = 56, stun = 0.6, kb = 32, up = 6 },
		heavy = { id = "gtsH", name = "초 관통", pose = "lt_pierce", dur = 0.55, lunge = 22, iframes = 0.3, hits = { hit(0.26, 18, 8, 112, 140, 1.1, 66, 10, true) } },
		skills = {
			E = { id = "gtsE", name = "광침", desc = "손목을 튕겨 빛의 바늘 아홉을 부채꼴로 쏜다. 바늘은 34칸을 순식간에 꿰뚫고 사라지며 지나간 줄이 번쩍인다", pose = "lt_needle", dur = 0.4, cd = 5, chi = 16,
				mech = { kind = "lightNeedles", n = 9, spread = 100, length = 34, width = 2.8, delay = 0.12, hit = hit(0, 0, 0, 46, 38, 0.5, 8, 4) } },
			R = { id = "gtsR", name = "지그재그 질주", desc = "직각으로 꺾으며 앞으로 다섯 번 번개처럼 도약한다 (무적). 내려서는 자리마다 사방이 터지고 지나간 길이 번개 줄로 남는다", pose = "lt_zig", dur = 0.7, cd = 8, chi = 22, iframes = 0.6,
				mech = { kind = "zigzagStep", steps = 5, forward = 11, side = 9, every = 0.09, radius = 8, hit = hit(0, 0, 0, 54, 46, 0.6, 12, 6) } },
			G = { id = "gtsG", name = "마하 폭풍", desc = "앞으로 뻗은 한 줄기 길을 64칸씩 네 번 왕복한다 (무적). 지날 때마다 소리의 벽이 깨지며 길 양옆의 적을 한가운데로 쓸어 모으고 마지막에 길 한복판에서 충격파가 터진다", pose = "lt_run", dur = 2.2, cd = 24, chi = 100, armor = true,
				mech = { kind = "machStorm", length = 64, passes = 4, every = 0.28, width = 14, pull = 38, hit = hit(0, 0, 0, 56, 46, 0.6, 10, 8), finalAt = 0.3, finalRadius = 34, final = hit(0, 0, 0, 330, 330, 1.6, 60, 28) } },
			X = { id = "gtsX", name = "유성 연쇄", desc = "초가속의 초 오의 (그동안 무적). 몸이 빛의 구슬이 되어 눈에 보이지 않는 속도로 적들 사이를 열 번 튕겨 다닌다. 지나간 자리마다 빛의 줄이 거미줄처럼 남고 마지막에 하늘로 솟았다가 혜성처럼 한가운데로 내리꽂힌다. 거미줄이 한꺼번에 번쩍인다", pose = "lt_comet", dur = 4.4, cd = 50, chi = 140, armor = true,
				mech = { kind = "ricochet", cut = 1.2, n = 6, range = 56, bounces = 10, every = 0.11, hit = hit(0, 0, 0, 72, 64, 0.7, 16, 10), diveAt = 0.45, finalRadius = 44, final = hit(0, 0, 0, 380, 380, 1.8, 70, 32) } },
		},
	},
})

-- 3.27판: 신 삼재권. 극을 넘어선 궁극의 권법 (등급 신). 처음의 주먹으로 돌아온다
-- 세 극 권법 (극 일월 · 극 공백 · 극 광속)을 모두 얻은 몸으로 청운 장로에게 말을 걸면, 장로가 마지막 가르침을 내린다 (컷씬)
-- 하늘·땅·사람: 연타는 팔을 몸 둘레로 휘두르고 세 번 맞힐 때마다 땅이 울린다. 초 오의는 얻을 때의 그 동작 그대로
Config.SIN_NEED = { "geukilwol", "geuknull", "geukspeed" }
table.insert(Config.Styles, {
	id = "sinsamjae",
	name = "신 삼재권",
	hanja = "神三才拳",
	icon = "🌅",
	grade = "신",
	keepGrade = true,
	color = Color3.fromRGB(255, 238, 170),
	color2 = Color3.fromRGB(190, 225, 255),
	fx = "basic",
	hidden = true,
	secret = true,
	unlockHint = "환생 5번 + 극 권법 셋 (극 일월 · 극 공백 · 극 광속)을 얻고 세상 북서쪽 끝의 사람 모양 돌에게 은자 9,990,000을 바쳐 땅 밑 동굴의 제단에서 얻는다",
	desc = "극 다음의 마지막 권법. 돌고 돌아 처음 배운 주먹으로 돌아왔다. 하늘을 받치고 땅을 딛고 사람이 휘두른다. 팔이 몸 둘레를 돌 때마다 하늘과 땅과 사람이 하나로 모이고 땅을 한 번 찍으면 천지가 갈라진다.",
	gimmick = "신 채우기: 싸우며 신(100)을 채우면 신의 모습으로 바뀐다 (쓰러질 때까지). 몸이 떠올라 날아다니고 금빛 갑옷과 거대한 신의 잔상이 따르며 기술이 모두 바뀐다 (더 세다, 영역은 없다). 체술: 팔꿈치 · 쓸어차기 · 무릎 · 진각 · 메치기로 싸우는 몸의 권법. 붙잡아 휘돌리고 내리꽂는다. 삼재 진동: 연타·강타를 세 번 맞힐 때마다 발밑에서 땅이 울려 둘레를 흔든다. 막기와 흘리기가 가장 단단하고 (균형 ×1.5), 모든 기술 대기 25% 짧음. 초 오의(X)가 있다",
	deflect = 0.38,
	postureMult = 1.5,
	speed = 1.25,
	dashCd = 0.5,
	cdMult = 0.75,
	pulse = { every = 3, kind = "gravity", radius = 11, delay = 0.12, name = "삼재 진동", dmg = 60, posture = 48, stun = 0.45, kb = 20, up = 3 },
	-- 신 채우기: 싸우며 신(100)을 채우면 신의 모습으로 바뀐다 (쓰러질 때까지). 영역은 없다. 몸이 조금 떠올라 날아다니고,
	-- 몸을 감싼 금빛 갑옷과 뒤따르는 거대한 신의 잔상이 생기며 기술이 모두 바뀐다 (더 세다)
	geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 2.2, dur = 99999 },
	godForm = { lift = 2.6, walk = 1.3 },
	stance = "stance_sin",
	combo = {
		{ id = "sn1", name = "승천 팔꿈치", pose = "sn_elbow", dur = 0.34, lunge = 4, hits = { hit(0.16, 6, 5, 34, 24, 0.4, 14, 10, true) } },
		{ id = "sn2", name = "쓸어차기", pose = "sn_lowkick", dur = 0.38, lunge = 3, hits = { hit(0.18, 7, 7, 34, 26, 0.5, 18, nil, true) } },
		{ id = "sn3", name = "목 잡고 무릎", pose = "sn_knee", dur = 0.44, lunge = 3, hits = { hit(0.2, 6, 5, 46, 34, 0.6, 22, 12, true), hit(0.28, 6, 5, 30, 20, 0.4, 14, nil, true) } },
		{ id = "sn4", name = "삼재 진각", pose = "sn_stomp", dur = 0.52, lunge = 2, hits = { hit(0.28, 8, 9, 78, 70, 0.8, 40, 12, true) } },
	},
	heavy = { id = "snH", name = "철산고", pose = "sn_tackle", dur = 0.62, lunge = 16, iframes = 0.3, hits = { hit(0.3, 14, 7, 130, 140, 1.1, 70, 10, true) } },
	skills = {
		E = { id = "snE", name = "삼재 메치기", desc = "앞의 적 셋을 한꺼번에 붙잡아 끌어당긴 뒤 땅에 내리꽂는다. 내리꽂힌 자리마다 땅이 터지며 둘레의 적도 크게 다친다 (보스는 붙잡지 못하고 그 자리에서 맞는다)", pose = "cs_slam", dur = 0.9, cd = 7, chi = 22,
			mech = { kind = "grabThrow", mode = "slam", range = 18, angle = 120, n = 3, reel = 0.2, hold = 0.35, hit = hit(0, 0, 0, 120, 120, 1.2, 8, 0), splashRadius = 12, splash = hit(0, 0, 0, 56, 60, 0.7, 30, 14) } },
		R = { id = "snR", name = "지축 진각", desc = "무릎을 높이 들어 땅을 찍는다. 발밑에서 충격이 사방으로 퍼져 둘레의 적이 크게 튕겨 오른다", pose = "sn_stomp", dur = 0.7, cd = 9, chi = 26,
			mech = { kind = "shock", delay = 0.38, dist = 0, radius = 17, hit = hit(0, 0, 0, 120, 120, 1.1, 50, 18) } },
		G = { id = "snG", name = "삼재천진", desc = "하늘 · 땅 · 사람 세 기둥이 둘레에 세모꼴로 솟아 둘레 22칸의 적을 끌어당긴다 (그동안 무적). 세 기둥이 차례로 빛줄기를 쏘아 안의 적을 꿰뚫고, 마지막에 세 줄기가 한가운데서 만나 터진다", pose = "sn_palm", dur = 2.4, cd = 28, chi = 100, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.3, shape = "circle", at = "self", radius = 22, pull = 28, life = 1.6, vfx = "snTriad", hit = hit(0, 0, 0, 60, 70, 0.6, 0) },
				{ t = 0.8, at = "each", n = 6, range = 24, radius = 6, col = 1, vfx = "snBeam", hit = hit(0, 0, 0, 110, 120, 0.6, 10, 10) },
				{ t = 1.1, at = "each", n = 6, range = 24, radius = 6, col = 2, vfx = "snBeam", hit = hit(0, 0, 0, 110, 120, 0.6, 10, -6) },
				{ t = 1.4, at = "each", n = 6, range = 24, radius = 6, col = 3, vfx = "snBeam", hit = hit(0, 0, 0, 110, 120, 0.6, 20) },
				{ t = 1.9, shape = "circle", at = "self", radius = 22, vfx = "snUnity", big = true, hit = hit(0, 0, 0, 140, 160, 1.2, 50, 20) },
			} } },
		X = { id = "snX", name = "천지개벽", desc = "초 오의. 얻을 때의 그 동작 그대로 (그동안 무적): 둘레의 적 여섯을 붙잡아 팔을 여섯 번 휘두르며 몸째 휘돌린다. 무릎을 들어 땅을 찍는 순간 모두를 사방으로 내던져 떨어진 자리마다 천지가 갈라진다 (보스는 붙잡지 못하고 그 자리에서 맞는다)", pose = "sn_get", dur = 5.2, cd = 55, chi = 150, armor = true,
			mech = { kind = "grabThrow", mode = "spin", range = 32, angle = 360, n = 6, reel = 0.5, spin = 3.3, every = 0.18, orbit = 9, radius = 15, tick = hit(0, 0, 0, 34, 40, 0.3, 16), dist = 40, flight = 0.5, hit = hit(0, 0, 0, 420, 480, 1.6, 0, 0), splashRadius = 15, splash = hit(0, 0, 0, 220, 260, 1.2, 60, 24) } },
	},
	-- 각성 (숙련 6 이상): E · R · G · X가 모두 새 기술로 바뀐다. 하늘 · 땅 · 사람의 연속 타격 (장치 sinSeq: 때와 자리를 정한 타격의 연쇄)
	awaken = {
		skills = {
			E = { id = "snaE", name = "천지인 삼연격", desc = "각성. 한 걸음 파고들며 하늘로 올려 치고 (적이 뜬다), 땅으로 내리꽂고 사람의 정권으로 앞을 꿰뚫는다. 세 번의 타격이 하나로 이어진다 (무적)", pose = "sn_palm", dur = 1.15, cd = 7, chi = 22,
				mech = { kind = "sinSeq", steps = {
					{ t = 0.15, shape = "circle", at = "self", dash = 7, radius = 10, hit = hit(0, 0, 0, 80, 56, 0.6, 18, 24), name = "천" },
					{ t = 0.55, shape = "circle", at = "target", range = 26, radius = 10, hit = hit(0, 0, 0, 110, 80, 0.9, 10, 0), name = "지" },
					{ t = 0.9, shape = "line", at = "self", length = 28, width = 6, hit = hit(0, 0, 0, 150, 100, 1.0, 60, 8), name = "인" },
				} } },
			R = { id = "snaR", name = "지축 진동", desc = "각성. 땅을 찍으면 충격이 안에서 바깥으로 세 겹의 물결이 되어 퍼져 나간다. 마지막에 발밑이 크게 솟는다", pose = "sn_stomp", dur = 1.7, cd = 10, chi = 28,
				mech = { kind = "sinSeq", steps = {
					{ t = 0.38, shape = "circle", at = "self", radius = 11, hit = hit(0, 0, 0, 64, 52, 0.5, 26, 8) },
					{ t = 0.72, shape = "ring", at = "self", inner = 9, radius = 19, hit = hit(0, 0, 0, 84, 66, 0.6, 34, 10) },
					{ t = 1.06, shape = "ring", at = "self", inner = 17, radius = 27, hit = hit(0, 0, 0, 104, 80, 0.7, 40, 12) },
					{ t = 1.45, shape = "circle", at = "self", radius = 16, hit = hit(0, 0, 0, 170, 130, 1.2, 70, 28), big = true },
				} } },
			G = { id = "snaG", name = "천지인 일권", desc = "각성. 하늘·땅·사람의 기를 1초 모았다가 단 한 번 지른다. 주먹이 앞으로 길게 꿰뚫고 (무적), 뒤따르는 충격이 부채꼴로 퍼지고 먼 땅이 터진다", pose = "one_punch", dur = 2.0, cd = 28, chi = 100, armor = true,
				mech = { kind = "sinSeq", steps = {
					{ t = 1.0, shape = "line", at = "self", length = 72, width = 11, hit = hit(0, 0, 0, 340, 420, 1.6, 150, 14), big = true },
					{ t = 1.35, shape = "cone", at = "self", length = 38, angle = 110, hit = hit(0, 0, 0, 200, 220, 1.2, 70, 10) },
					{ t = 1.65, shape = "circle", at = "front", dist = 34, radius = 15, hit = hit(0, 0, 0, 170, 160, 1.0, 50, 18) },
				} } },
			X = { id = "snaX", name = "천지개벽 · 각", desc = "각성 초 오의. 컷씬 동작 그대로 (그동안 무적): 팔을 여섯 번 휘두를 때마다 몸 둘레로 큰 물결이 터져 나간다 (점점 커진다). 무릎을 들어 땅을 찍는 순간 천지가 갈라져 둘레 48칸이 터지고 바깥 70칸까지 충격이 퍼진다", pose = "sn_get", dur = 5.4, cd = 55, chi = 150, armor = true,
				mech = { kind = "sinSeq", steps = {
					{ t = 0.75, shape = "circle", at = "self", radius = 22, hit = hit(0, 0, 0, 60, 60, 0.5, 20, 8) },
					{ t = 1.2, shape = "circle", at = "self", radius = 25, hit = hit(0, 0, 0, 60, 60, 0.5, 20, 8) },
					{ t = 1.65, shape = "circle", at = "self", radius = 28, hit = hit(0, 0, 0, 70, 70, 0.5, 20, 10) },
					{ t = 2.1, shape = "circle", at = "self", radius = 31, hit = hit(0, 0, 0, 70, 70, 0.5, 20, 10) },
					{ t = 2.55, shape = "circle", at = "self", radius = 34, hit = hit(0, 0, 0, 80, 80, 0.6, 20, 12) },
					{ t = 3.0, shape = "circle", at = "self", radius = 37, hit = hit(0, 0, 0, 80, 80, 0.6, 20, 12) },
					{ t = 4.3, shape = "circle", at = "self", radius = 48, hit = hit(0, 0, 0, 720, 760, 2.0, 80, 30), big = true },
					{ t = 4.6, shape = "ring", at = "self", inner = 40, radius = 70, hit = hit(0, 0, 0, 280, 300, 1.2, 70, 20), big = true },
				} } },
		},
	},
	-- 신의 모습: 기술이 모두 바뀐다 (영역 없음, 날며 싸운다)
	twilight = {
		name = "신강림",
		color = Color3.fromRGB(255, 236, 160),
		color2 = Color3.fromRGB(190, 225, 255),
		dmg = 1.35,
		pulse = { every = 3, kind = "gravity", radius = 15, delay = 0.1, name = "신벌", dmg = 90, posture = 70, stun = 0.6, kb = 28, up = 6 },
		-- 연타도 모두 바뀐다: 공중에서 이어지는 발차기 (날며 싸운다)
		combo = {
			{ id = "sns1", name = "천룡각", pose = "heaven_kick", dur = 0.3, lunge = 6, hits = { hit(0.12, 8, 6, 44, 28, 0.4, 16, 12, true) } },
			{ id = "sns2", name = "회천각", pose = "tornado_kick", dur = 0.36, lunge = 4, hits = { hit(0.14, 8, 10, 40, 28, 0.4, 20, nil, true), hit(0.24, 8, 10, 40, 28, 0.4, 20, nil, true) } },
			{ id = "sns3", name = "낙성슬", pose = "knee_strike", dur = 0.34, lunge = 6, hits = { hit(0.16, 8, 6, 62, 40, 0.6, 24, 14, true) } },
			{ id = "sns4", name = "신 강하각", pose = "axe_kick", dur = 0.5, lunge = 4, hits = { hit(0.26, 9, 10, 110, 90, 0.9, 50, 10, true) } },
		},
		heavy = { id = "snsH", name = "신 천벌권", pose = "sn_tackle", dur = 0.55, lunge = 24, iframes = 0.3, hits = { hit(0.26, 16, 8, 190, 200, 1.1, 90, 12, true) } },
		skills = {
			E = { id = "snsE", name = "비천 신각", desc = "하늘을 날며 가까운 적 다섯 사이를 번개처럼 오가며 두 번씩 걷어찬다 (무적). 마지막에 내려서며 둘레가 터진다", pose = "flying_kick", dur = 0.95, cd = 5, chi = 22, iframes = 0.9,
				mech = { kind = "rushChain", n = 5, range = 44, delay = 0.06, every = 0.16, hitsEach = 2, hit = hit(0, 0, 0, 76, 64, 0.6, 26, 12), finalRadius = 18, final = hit(0, 0, 0, 150, 130, 1.0, 50, 18) } },
			R = { id = "snsR", name = "천강 낙하", desc = "하늘 높이 솟았다가 가장 가까운 적을 향해 벼락처럼 내리꽂힌다 (무적). 떨어진 자리에서 땅이 네 갈래로 갈라지며 금빛 균열이 멀리 달린다", pose = "dive_slam", dur = 1.0, cd = 8, chi = 26,
				mech = { kind = "thunderDive", range = 40, delay = 0.5, radius = 13, hit = hit(0, 0, 0, 180, 170, 1.2, 70, 24), crackDelay = 0.25, length = 32, width = 5, crack = hit(0, 0, 0, 100, 100, 0.8, 50, 14) } },
			-- 3.42판: 예전 '만상 천수' 는 진 금강불괴신공의 천수여래 (팔 여럿 달린 형상 + 하늘 손바닥) 와 장치 · 연출이 똑같았다. 신 삼재권만의 체술로 바꾼다
			G = { id = "snsG", name = "신행 십이각", desc = "신의 걸음으로 둘레의 적들 사이를 오가며 열 번 걷어차고 (무적), 앞을 부채꼴로 쓸어 찬 뒤, 하늘에서 내리찍는 발꿈치로 둘레 30칸의 땅을 가른다", pose = "air_spin", dur = 3.0, cd = 24, chi = 100, armor = true,
				mech = { kind = "sinSeq", steps = {
					{ t = 0.3, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12), name = "일" },
					{ t = 0.46, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 0.62, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 0.78, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 0.94, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12), name = "오" },
					{ t = 1.1, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 1.26, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 1.42, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 1.58, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12) },
					{ t = 1.74, shape = "circle", at = "target", range = 40, radius = 9, hit = hit(0, 0, 0, 80, 80, 0.6, 24, 12), name = "십" },
					{ t = 2.1, shape = "cone", at = "self", length = 30, angle = 120, hit = hit(0, 0, 0, 180, 180, 1.0, 60, 10) },
					{ t = 2.6, shape = "circle", at = "self", radius = 30, hit = hit(0, 0, 0, 360, 420, 1.8, 40, 20), big = true, name = "신" },
				} } },
			X = { id = "snsX", name = "천지개벽 · 신", desc = "신의 초 오의 (그동안 무적). 얻을 때의 그 동작: 팔을 여섯 번 휘두르는 동안 둘레 70칸의 시간이 멈춰 모두 묶이고 세상에 금이 간다. 무릎을 들어 땅을 찍는 순간 하늘과 땅이 갈라지며 모두 부서진다", pose = "sn_get", dur = 5.4, cd = 50, chi = 150, armor = true,
				mech = { kind = "genesis", radius = 70, freeze = 4.6, crackAt = 3.0, breakAt = 4.3, final = hit(0, 0, 0, 720, 760, 2.0, 80, 30) } },
		},
	},
})

------------------------------------------------------------------------
-- 3.19판: 등급마다 새 권법 하나 (상급은 셋). 권법 소개창은 등급 순으로 늘어선다
------------------------------------------------------------------------
-- 상급 1 · 철쇄금나수: 붙잡아 메치고 던진다. 던진 적에 부딪힌 적도 다친다
table.insert(Config.Styles, {
	id = "cheolsae",
	name = "철쇄금나수",
	hanja = "鐵鎖擒拿手",
	icon = "⛓",
	color = Color3.fromRGB(165, 175, 190),
	color2 = Color3.fromRGB(255, 205, 130),
	fx = "basic",
	grade = "상급",
	desc = "쇠사슬처럼 붙잡는 손. 치고 받기보다 붙잡아 메치고 집어 던진다. 던진 적이 다른 적과 부딪혀 함께 쓰러진다.",
	gimmick = "금나: 기술이 적을 붙잡아 메치거나 던진다 (던진 적에 부딪힌 적도 다친다). 모든 타격이 균형을 1.3배 깎는다",
	deflect = 0.22,
	postureMult = 1.3,
	stance = "stance_grapple",
	combo = {
		{ id = "cs1", name = "쇄수", pose = "cs_snatch", dur = 0.32, lunge = 2, hits = { hit(0.13, 5, 4, 9, 10, 0.35, 6) } },
		{ id = "cs2", name = "견비", pose = "cs_forearm", dur = 0.36, lunge = 2, hits = { hit(0.16, 5, 4, 10, 12, 0.4, 8) } },
		{ id = "cs3", name = "금나수", pose = "cs_collar", dur = 0.4, lunge = 1, hits = { hit(0.2, 5, 4, 11, 16, 0.45, 8) } },
		{ id = "cs4", name = "업어치기", pose = "cs_hipthrow", dur = 0.55, lunge = 1, hits = { hit(0.3, 5, 4.5, 17, 26, 0.7, 26, 22) } },
	},
	heavy = { id = "csH", name = "철산고", pose = "cs_ram", dur = 0.6, lunge = 8, hits = { hit(0.28, 6, 5, 22, 36, 0.7, 45) } },
	skills = {
		E = { id = "csE", name = "금나 메치기", desc = "앞의 적을 붙잡아 끌어당긴 뒤 땅에 내리꽂는다. 둘레의 적도 흔들린다", pose = "cs_slam", dur = 0.8, cd = 7, chi = 15,
			mech = { kind = "grabThrow", mode = "slam", range = 14, angle = 80, n = 1, reel = 0.22, hold = 0.3, hit = hit(0, 0, 0, 28, 44, 1.0, 6, 0), splashRadius = 8, splash = hit(0, 0, 0, 12, 16, 0.5, 18, 8) } },
		R = { id = "csR", name = "철쇄 던지기", desc = "적을 붙잡아 앞으로 멀리 집어 던진다. 날아가는 적에 부딪힌 적과 떨어진 자리의 적도 다친다", pose = "cs_heave", dur = 0.8, cd = 10, chi = 25,
			mech = { kind = "grabThrow", mode = "throw", range = 14, angle = 80, n = 1, reel = 0.2, hold = 0.25, dist = 44, flight = 0.6, hit = hit(0, 0, 0, 26, 36, 1.0, 0, 0), splashRadius = 8, splash = hit(0, 0, 0, 18, 24, 0.7, 30, 12) } },
		G = { id = "csG", name = "천근 대회전", desc = "둘레의 적 셋을 한꺼번에 붙잡아 크게 휘돌린다. 도는 동안 닿는 적이 모두 맞고 마지막에 사방으로 내던진다", pose = "cs_swing", dur = 2.2, cd = 28, chi = 100, armor = true,
			mech = { kind = "grabThrow", mode = "spin", range = 20, angle = 360, n = 3, reel = 0.25, spin = 1.4, every = 0.2, orbit = 7, radius = 11, tick = hit(0, 0, 0, 8, 10, 0.3, 14), dist = 36, flight = 0.6, hit = hit(0, 0, 0, 46, 60, 1.0, 0, 0), splashRadius = 9, splash = hit(0, 0, 0, 24, 30, 0.7, 36, 14) } },
	},
})
-- 상급 2 · 역류반격권: 자세를 잡고 기다렸다가, 맞는 순간 거슬러 받아친다
table.insert(Config.Styles, {
	id = "yeokryu",
	name = "역류반격권",
	hanja = "逆流反擊拳",
	icon = "🔄",
	color = Color3.fromRGB(110, 215, 225),
	color2 = Color3.fromRGB(235, 255, 255),
	fx = "water",
	grade = "상급",
	desc = "흐름을 거스르는 주먹. 먼저 치지 않는다. 받아칠 자세를 잡고 기다렸다가, 상대가 들어오는 순간 그 힘을 그대로 되돌려 준다.",
	gimmick = "역류: 흘리기 판정이 넓고 (0.34초), 흘리기에 성공하면 저절로 되받아친다. 받아칠 자세 (E·G) 동안 맞으면 피해 없이 되받아친다",
	deflect = 0.34,
	deflectCounter = { pose = "yr_deflect", hit = hit(0, 6, 5, 13, 20, 0.5, 26) },
	stance = "stance_counter",
	combo = {
		{ id = "yr1", name = "역수", pose = "yr_redirect", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 8, 9, 0.35, 8) } },
		{ id = "yr2", name = "류수", pose = "yr_sweep", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 8, 9, 0.35, 8) } },
		{ id = "yr3", name = "회선장", pose = "yr_whirl", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 5, 11, 14, 0.45, 14) } },
		{ id = "yr4", name = "역류장", pose = "yr_tide", dur = 0.46, lunge = 3, hits = { hit(0.24, 7, 5, 15, 20, 0.55, 32) } },
	},
	heavy = { id = "yrH", name = "반탄장", pose = "yr_rebound", dur = 0.55, lunge = 3, hits = { hit(0.26, 7, 5.5, 20, 32, 0.7, 42) } },
	skills = {
		E = { id = "yrE", name = "역류세", desc = "0.9초 동안 받아칠 자세. 그 사이 맞으면 피해 없이 상대 앞으로 미끄러져 크게 되받아친다", pose = "yr_wait", dur = 0.9, cd = 7, chi = 15, counter = 0.9,
			counterHit = { pose = "yr_counter", tp = true, hit = hit(0, 7, 5, 30, 40, 0.9, 40) } },
		R = { id = "yrR", name = "회류파", desc = "두 손을 돌려 앞으로 거센 물결을 밀어낸다. 앞의 적을 모두 밀어내며 균형을 크게 깎는다", pose = "yr_wave", dur = 0.6, cd = 9, chi = 20,
			mech = { kind = "cone", range = 16, angle = 80, delay = 0.18, dur = 0.4, every = 0.2, hit = hit(0, 0, 0, 12, 20, 0.5, 36), fx = "water" } },
		G = { id = "yrG", name = "역천반격", desc = "1.6초 동안 받아칠 자세 (무적은 아니다). 맞으면 상대 앞으로 미끄러져 세 번 몰아치고 둘레로 역류가 터진다. 아무도 치지 않으면 끝에 역류만 터진다", pose = "yr_reverse", dur = 1.6, cd = 28, chi = 100, armor = true, counter = 1.6,
			counterHit = { pose = "yr_counter3", tp = true, strikes = 3, hit = hit(0, 7, 6, 26, 28, 0.6, 10), burstRadius = 16, burst = hit(0, 0, 0, 44, 54, 1.0, 50, 16), fallback = hit(0, 0, 0, 26, 30, 0.6, 30, 10) } },
	},
})
-- 상급 3 · 질풍연권: 파고들어 띄우고 공중에서 이어 친다
table.insert(Config.Styles, {
	id = "jilpung",
	name = "질풍연권",
	hanja = "疾風連拳",
	icon = "💨",
	color = Color3.fromRGB(255, 175, 95),
	color2 = Color3.fromRGB(255, 245, 210),
	fx = "wind",
	grade = "상급",
	desc = "거센 바람처럼 이어지는 주먹. 짧게 파고들어 적을 띄우고 떠오른 적을 공중에서 몇 번이고 이어 친다. 빠르고 가볍다.",
	gimmick = "연타: 몸이 빠르고 (1.1배) 대시 대기가 짧다 (0.8초). 기술이 적에게 파고들어 띄우고 공중에서 이어 친다",
	deflect = 0.2,
	speed = 1.1,
	dashCd = 0.8,
	stance = "stance_rush",
	combo = {
		{ id = "jp1", name = "질권", pose = "jp_jab", dur = 0.26, lunge = 3, hits = { hit(0.1, 5, 4, 7, 6, 0.3, 4) } },
		{ id = "jp2", name = "풍권", pose = "jp_cross", dur = 0.26, lunge = 3, hits = { hit(0.1, 5, 4, 7, 6, 0.3, 4) } },
		{ id = "jp3", name = "연환권", pose = "jp_burst", dur = 0.42, lunge = 2, hits = { hit(0.12, 5, 4, 4, 4, 0.2, 2), hit(0.22, 5, 4, 4, 4, 0.2, 2), hit(0.32, 5, 4, 5, 6, 0.3, 4) } },
		{ id = "jp4", name = "승풍권", pose = "jp_liftup", dur = 0.45, lunge = 2, hits = { hit(0.2, 5, 4, 13, 16, 0.6, 6, 28) } },
	},
	heavy = { id = "jpH", name = "질풍각", pose = "jp_knee", dur = 0.55, lunge = 14, hits = { hit(0.25, 6, 4.5, 18, 20, 0.6, 30) } },
	skills = {
		E = { id = "jpE", name = "섬전돌", desc = "가장 가까운 적에게 번개처럼 파고들어 두 번 치고 띄운다 (무적)", pose = "jp_dash", dur = 0.55, cd = 6, chi = 15,
			mech = { kind = "rushChain", n = 1, range = 26, delay = 0.08, every = 0.2, hitsEach = 2, hit = hit(0, 0, 0, 10, 12, 0.5, 4, 26) } },
		R = { id = "jpR", name = "연환비격", desc = "파고들어 띄운 적을 따라 뛰어올라 공중에서 세 번 치고 땅에 내리꽂는다", pose = "jp_aerial", dur = 1.3, cd = 10, chi = 25,
			mech = { kind = "rushChain", n = 1, range = 24, delay = 0.08, every = 0.2, hitsEach = 1, hit = hit(0, 0, 0, 10, 12, 0.5, 2, 34), air = 3, airEvery = 0.13, airHit = hit(0, 0, 0, 7, 8, 0.3, 2, 6), slam = hit(0, 0, 0, 20, 26, 0.9, 16, -30), slamRadius = 8 } },
		G = { id = "jpG", name = "질풍백렬", desc = "둘레의 적 여섯 사이를 바람처럼 오가며 둘씩 치고 띄운다. 마지막에 한가운데서 바람이 터진다 (무적)", pose = "jp_gale", dur = 2.2, cd = 28, chi = 100, armor = true,
			mech = { kind = "rushChain", n = 6, range = 34, delay = 0.1, every = 0.22, hitsEach = 2, hit = hit(0, 0, 0, 11, 12, 0.4, 6, 14), finalRadius = 14, final = hit(0, 0, 0, 34, 44, 0.9, 40, 18) } },
	},
})
-- 전설 · 산악붕권: 느리지만 모아 친 한 방이 산을 무너뜨린다
table.insert(Config.Styles, {
	id = "sanak",
	name = "산악붕권",
	hanja = "山岳崩拳",
	icon = "⛰",
	color = Color3.fromRGB(200, 150, 95),
	color2 = Color3.fromRGB(255, 225, 160),
	fx = "sand",
	grade = "전설",
	desc = "산을 무너뜨리는 주먹. 느리고 무겁다. Z를 눌러 모았다가 놓으면 땅이 갈라지며 적이 멀리 날아간다. 한 방 한 방이 균형을 크게 깎는다.",
	gimmick = "붕산: Z를 길게 누르면 (최대 1.6초) 강타가 2.6배까지 세진다. 몸이 느리지만 (0.92배) 모든 타격이 균형을 1.4배, 밀어냄을 1.2배",
	deflect = 0.18,
	charge = 1.6,
	speed = 0.92,
	postureMult = 1.4,
	kbMult = 1.2,
	stance = "stance_mountain",
	combo = {
		{ id = "sa1", name = "붕권", pose = "sa_rock", dur = 0.42, lunge = 2, hits = { hit(0.2, 6, 4.5, 11, 14, 0.4, 12) } },
		{ id = "sa2", name = "산권", pose = "sa_hook", dur = 0.42, lunge = 2, hits = { hit(0.2, 6, 4.5, 11, 14, 0.4, 12) } },
		{ id = "sa3", name = "추산", pose = "sa_hammer", dur = 0.5, lunge = 1, hits = { hit(0.26, 5, 6, 14, 20, 0.5, 10, nil, true) } },
		{ id = "sa4", name = "지진각", pose = "sa_quake", dur = 0.6, lunge = 1, hits = { hit(0.3, 5, 8, 18, 26, 0.6, 22, 10, true) } },
	},
	heavy = { id = "saH", name = "붕산일권", pose = "sa_crush", dur = 0.7, lunge = 3, hits = { hit(0.32, 7, 6, 26, 42, 0.8, 60) }, chargeMult = 2.6 },
	skills = {
		E = { id = "saE", name = "지열각", desc = "발을 굴러 앞으로 땅을 가른다. 갈라진 금을 따라 바위가 차례로 솟는다", pose = "sa_fissure", dur = 0.6, cd = 8, chi = 20,
			mech = { kind = "line", count = 5, start = 5, spacing = 5, step = 0.07, delay = 0.2, radius = 5, hit = hit(0, 0, 0, 17, 22, 0.6, 14, 18), fx = "rock" } },
		R = { id = "saR", name = "낙석추", desc = "가장 가까운 적 머리 위에 집채만 한 바위를 떨어뜨린다", pose = "sa_boulder", dur = 0.7, cd = 10, chi = 25,
			mech = { kind = "drop", range = 26, delay = 0.5, radius = 10, hit = hit(0, 0, 0, 43, 50, 1.0, 20, -10), fx = "rock" } },
		G = { id = "saG", name = "천붕지열", desc = "1초 동안 힘을 모아 땅을 내리친다. 둘레의 땅이 산처럼 솟았다 무너지며 모두 띄우고 떨어질 때 한 번 더 친다", pose = "sa_collapse", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "launch", delay = 1.0, radius = 20, stun = 1.6, up = 60, hitAt = 0.8, hit = hit(0, 0, 0, 130, 140, 1.4, 40, -20) } },
	},
})
-- 신화 · 빙혼신장: 얼음의 넋을 담은 손바닥. 맞은 자리가 얼어붙는다
table.insert(Config.Styles, {
	id = "binghon",
	name = "빙혼신장",
	hanja = "氷魂神掌",
	icon = "🧊",
	color = Color3.fromRGB(140, 215, 255),
	color2 = Color3.fromRGB(240, 252, 255),
	fx = "ice",
	grade = "신화",
	hidden = true,
	realmReq = 9,
	unlockHint = "사경의 경지에 오른 자만이, 북방 설산 얼음 벼랑 아래 얼어붙은 폭포 앞의 빙혼노니를 만난다",
	desc = "얼음의 넋을 담은 손바닥. 닿는 곳마다 서리가 내리고 네 번 맞히면 상대가 얼어붙는다. 오의는 둘레를 만년 빙하로 덮는다.",
	gimmick = "빙결: 네 번 맞힐 때마다 상대 자리에 서리가 터지며 1초 동안 얼어붙는다 (움직이지 못함)",
	deflect = 0.26,
	pulse = { every = 4, kind = "frost", radius = 9, delay = 0.25, name = "빙결", dmg = 26, posture = 28, stun = 1.0, kb = 0, up = 0 },
	stance = "stance_ice",
	combo = {
		{ id = "bh1", name = "빙장", pose = "bh_slice", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 11, 0.35, 8) } },
		{ id = "bh2", name = "설장", pose = "bh_heel", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 11, 0.35, 8) } },
		{ id = "bh3", name = "한풍장", pose = "bh_turn", dur = 0.42, lunge = 2, hits = { hit(0.22, 6, 5.5, 16, 16, 0.45, 14) } },
		{ id = "bh4", name = "빙혼장", pose = "bh_soul", dur = 0.48, lunge = 3, hits = { hit(0.24, 7, 5, 22, 24, 0.8, 24) } },
	},
	heavy = { id = "bhH", name = "빙벽장", pose = "bh_wall", dur = 0.6, lunge = 4, hits = { hit(0.28, 7.5, 5.5, 32, 38, 0.8, 44) } },
	skills = {
		E = { id = "bhE", name = "빙창진", desc = "앞으로 얼음 창이 줄지어 솟는다", pose = "bh_spear", dur = 0.55, cd = 7, chi = 20,
			mech = { kind = "line", count = 6, start = 4, spacing = 4.5, step = 0.06, delay = 0.15, radius = 4.5, hit = hit(0, 0, 0, 24, 24, 0.7, 6, 14), fx = "ice" } },
		R = { id = "bhR", name = "한빙결", desc = "둘레를 얼려 적을 1.6초 동안 얼음에 가둔 뒤 얼음째 깨뜨린다", pose = "bh_gather", dur = 0.7, cd = 10, chi = 25,
			mech = { kind = "freeze", delay = 0.25, radius = 15, dur = 1.6, hitAt = 1.2, hit = hit(0, 0, 0, 60, 60, 0.8, 24, 10) } },
		G = { id = "bhG", name = "만년빙하", desc = "하늘에서 얼음 기둥이 둘레의 적 여덟에게 차례로 내리꽂히고 마지막에 발밑에서 빙하가 솟는다", pose = "bh_glacier", dur = 1.9, cd = 30, chi = 100, armor = true,
			mech = { kind = "targets", n = 8, range = 32, delay = 0.35, stagger = 0.12, radius = 7, hit = hit(0, 0, 0, 52, 52, 1.0, 10, 10), fx = "ice" } },
	},
})
-- 태초 · 천옥신권: 하늘의 옥을 깎아 만든 주먹. 맞은 자리에 옥 결정이 피어 터진다
table.insert(Config.Styles, {
	id = "cheonok",
	name = "천옥신권",
	hanja = "天玉神拳",
	icon = "💎",
	color = Color3.fromRGB(90, 230, 170),
	color2 = Color3.fromRGB(235, 255, 245),
	fx = "celestial",
	grade = "태초",
	hidden = true,
	secret = true,
	realmReq = 13,
	trialHp = 10,
	unlockHint = "무극의 경지에 오른 자만이, 서쪽 끝 석림의 옥 기둥 사이에 앉은 옥진인을 만난다",
	desc = "하늘의 옥을 깎아 만든 주먹. 맞을 때마다 옥 결정이 피어나 쌓이고 오의를 펼치면 둘레가 옥의 숲이 되어 모두 꿰뚫는다.",
	gimmick = "옥결: 네 번 맞힐 때마다 상대 자리에 옥 결정이 피어 터진다. 몸이 단단해 받는 피해 10% 덜",
	deflect = 0.28,
	hurtTaken = 0.9,
	pulse = { every = 4, kind = "jade", radius = 10, delay = 0.3, name = "옥결", dmg = 29, posture = 44, stun = 0.6, kb = 18, up = 12 },
	stance = "stance_jade",
	combo = {
		{ id = "co1", name = "옥수", pose = "co_finger", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 16, 22, 0.35, 8) } },
		{ id = "co2", name = "벽옥", pose = "co_chop", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 16, 22, 0.35, 8) } },
		{ id = "co3", name = "옥광장", pose = "co_prism", dur = 0.42, lunge = 2, hits = { hit(0.2, 6, 6, 20, 30, 0.45, 14) } },
		{ id = "co4", name = "천옥권", pose = "co_backfist", dur = 0.48, lunge = 3, hits = { hit(0.24, 7, 5.5, 28, 44, 0.6, 30) } },
	},
	heavy = { id = "coH", name = "옥쇄일권", pose = "co_shatter", dur = 0.6, lunge = 4, hits = { hit(0.28, 7.5, 6, 40, 70, 0.8, 50) } },
	skills = {
		E = { id = "coE", name = "옥창림", desc = "앞으로 옥 기둥이 줄지어 솟아 꿰뚫는다", pose = "co_lance", dur = 0.55, cd = 7, chi = 20,
			mech = { kind = "line", count = 7, start = 4, spacing = 4.5, step = 0.05, delay = 0.12, radius = 5, hit = hit(0, 0, 0, 26, 40, 0.6, 10, 18), fx = "crystal" } },
		R = { id = "coR", name = "옥우", desc = "둘레의 적 다섯 머리 위로 옥 덩이가 떨어진다", pose = "co_rain", dur = 0.8, cd = 10, chi = 25,
			mech = { kind = "targets", n = 5, range = 30, delay = 0.4, stagger = 0.1, radius = 7, hit = hit(0, 0, 0, 42, 64, 0.8, 14, 10), fx = "crystal" } },
		G = { id = "coG", name = "천옥결계", desc = "발밑에서 옥의 숲이 넓게 자라나 2.4초 동안 둘레의 적을 모두 꿰뚫는다", pose = "co_forest", dur = 2.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "zone", at = "self", radius = 22, dur = 2.4, every = 0.2, delay = 0.3, hit = hit(0, 0, 0, 20, 30, 0.35, 6, 6), fx = "crystal" } },
	},
})
-- 지존 · 천종신권: 하늘의 종을 울리는 주먹. 울림이 쌓여 터진다 (지존 등급 그대로)
table.insert(Config.Styles, {
	id = "cheonjong",
	name = "천종신권",
	hanja = "天鐘神拳",
	icon = "🔔",
	color = Color3.fromRGB(240, 195, 95),
	color2 = Color3.fromRGB(255, 250, 225),
	fx = "gold",
	grade = "지존",
	keepGrade = true,
	hidden = true,
	secret = true,
	realmReq = 14,
	trialHp = 10,
	unlockHint = "반선의 경지에 오른 자만이, 동북쪽 끝 단풍산 꼭대기의 낡은 종 아래 선 종지기를 만난다",
	desc = "하늘의 종을 울리는 주먹. 칠 때마다 울림이 쌓이고 다섯 번째에 종소리가 둘레로 퍼져 모두 흔든다. 오의는 하늘에 거대한 종을 건다.",
	gimmick = "울림: 다섯 번 맞힐 때마다 종소리 파동이 둘레로 퍼진다 (둘레 모두 맞는다). 막기가 단단하다 (막을 때 받는 피해 절반)",
	deflect = 0.28,
	weakBlock = 0.5,
	pulse = { every = 5, kind = "bell", radius = 14, delay = 0.2, name = "종소리", dmg = 46, posture = 60, stun = 0.8, kb = 30, up = 8 },
	stance = "stance_bell",
	combo = {
		{ id = "cj1", name = "종타", pose = "cj_ram", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 18, 26, 0.35, 10) } },
		{ id = "cj2", name = "명타", pose = "cj_toll", dur = 0.32, lunge = 3, hits = { hit(0.13, 6, 5, 18, 26, 0.35, 10) } },
		{ id = "cj3", name = "범종장", pose = "cj_gong", dur = 0.42, lunge = 2, hits = { hit(0.2, 6, 6, 23, 36, 0.45, 16) } },
		{ id = "cj4", name = "대종권", pose = "cj_swing", dur = 0.5, lunge = 3, hits = { hit(0.24, 7, 7, 32, 50, 0.6, 32, nil, true) } },
	},
	heavy = { id = "cjH", name = "천종일격", pose = "cj_bellram", dur = 0.6, lunge = 4, hits = { hit(0.28, 7.5, 6, 44, 80, 0.8, 54) } },
	skills = {
		E = { id = "cjE", name = "종명파", desc = "앞으로 종소리를 내질러 부채꼴 안의 적을 모두 흔들고 막기를 깨뜨린다", pose = "cj_shout", dur = 0.6, cd = 7, chi = 20,
			mech = { kind = "cone", range = 20, angle = 80, delay = 0.15, dur = 0.45, every = 0.15, hit = hit(0, 0, 0, 20, 40, 0.5, 26), guardBreak = true, fx = "bell" } },
		R = { id = "cjR", name = "금종조", desc = "몸을 금빛 종으로 덮고 1.2초 동안 둘레를 울린다. 그동안 오는 공격은 모두 되받아친다", pose = "cj_dome", dur = 0.6, cd = 11, chi = 25,
			mech = { kind = "reflect", dur = 1.2, radius = 12, hit = hit(0, 0, 0, 26, 40, 0.6, 20), wave = hit(0, 0, 0, 46, 70, 0.8, 34, 10) } },
		G = { id = "cjG", name = "천종만향", desc = "하늘에서 거대한 금종이 내려와 나를 덮는다. 종이 열 번 울릴 때마다 둘레 24칸으로 소리의 물결이 퍼져 모두 치고, 마지막 울림은 크게 터진다", pose = "cj_heavenbell", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.25, shape = "circle", at = "self", radius = 24, life = 2.0, vfx = "bellDescend", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 0.45, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 0.65, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 0.85, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 1.05, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 1.25, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 1.45, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 1.65, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 1.85, shape = "circle", at = "self", radius = 24, vfx = "bellToll", hit = hit(0, 0, 0, 26, 30, 0.4, 6) },
				{ t = 2.05, shape = "circle", at = "self", radius = 26, vfx = "bellToll", big = true, hit = hit(0, 0, 0, 26, 60, 0.8, 30, 10) },
			} } },
	},
})
-- 윤회 · 명경권: 맑은 거울의 주먹. 거울 속 내가 되받아 친다 (한 번 환생한 몸)
table.insert(Config.Styles, {
	id = "myeonggyeong",
	name = "명경권",
	hanja = "明鏡拳",
	icon = "🪞",
	color = Color3.fromRGB(190, 225, 255),
	color2 = Color3.fromRGB(255, 255, 255),
	fx = "mist",
	grade = "윤회",
	hidden = true,
	rebirthReq = 1,
	trialHp = 10,
	unlockHint = "한 번 환생한 몸으로, 서북쪽 끝 운무 차밭 한가운데 거울 연못 앞의 명경선을 찾아가라",
	desc = "맑은 거울과 같은 주먹. 거울 속의 내가 함께 싸운다. 네 번 맞히면 거울 분신이 같은 자리를 되받아 치고 받아칠 자세에서 맞으면 그 힘을 거울처럼 되돌린다.",
	gimmick = "거울: 네 번 맞힐 때마다 거울 속 분신이 나타나 같은 자리를 되받아 친다. E는 받아칠 자세 (맞으면 피해 없이 되받아친다)",
	deflect = 0.3,
	speed = 1.1,
	pulse = { every = 4, kind = "mirror", radius = 9, delay = 0.35, name = "거울 분신", dmg = 29, posture = 30, stun = 0.5, kb = 12, up = 6 },
	stance = "stance_mirror",
	combo = {
		{ id = "xm1", name = "경수", pose = "mg_shard_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 9, 10, 0.3, 6) } },
		{ id = "xm2", name = "명수", pose = "mg_shard_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 9, 10, 0.3, 6) } },
		{ id = "xm3", name = "쌍경각", pose = "mg_twinkick", dur = 0.42, lunge = 2, hits = { hit(0.14, 5, 7, 7, 8, 0.3, 8, nil, true), hit(0.3, 5, 7, 7, 8, 0.3, 8, nil, true) } },
		{ id = "xm4", name = "파경권", pose = "mg_break", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 6, 20, 24, 0.6, 28) } },
	},
	heavy = { id = "xmH", name = "명경일장", pose = "mg_flash", dur = 0.6, lunge = 10, iframes = 0.15, hits = { hit(0.28, 8, 8, 24, 28, 0.6, 22, nil, true) } },
	skills = {
		E = { id = "xmE", name = "명경지수", desc = "0.8초 동안 거울처럼 고요한 자세. 맞으면 피해 없이 상대 앞에 나타나 그 힘을 되돌려 친다", pose = "mg_still", dur = 0.8, cd = 7, chi = 15, counter = 0.8,
			counterHit = { pose = "mg_counter", tp = true, hit = hit(0, 7, 5, 39, 44, 0.8, 30) } },
		R = { id = "xmR", name = "경중분신", desc = "둘레의 적 넷 앞에 거울 속의 내가 하나씩 나타나 두 번씩 친다", pose = "mg_summon", dur = 0.8, cd = 10, chi = 25,
			mech = { kind = "clones", n = 4, range = 28, delay = 0.3, every = 0.1, hitsEach = 2, hit = hit(0, 0, 0, 26, 26, 0.5, 10, 6) } },
		G = { id = "xmG", name = "만경회랑", desc = "둘레에 거울 열 장이 솟아 원을 이룬다. 거울과 거울 사이를 빛이 꺾여 튀며 둘레의 적 열에게 두 번 꽂히고, 마지막에 거울이 모두 깨지며 조각이 사방으로 터진다", pose = "mg_gallery", dur = 1.9, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.25, shape = "circle", at = "self", radius = 1, life = 1.4, vfx = "mirrorRing" },
				{ t = 0.6, at = "each", n = 10, range = 34, radius = 6, vfx = "mirrorBounce", hit = hit(0, 0, 0, 30, 40, 0.5, 6) },
				{ t = 1.0, at = "each", n = 10, range = 34, radius = 6, vfx = "mirrorBounce", hit = hit(0, 0, 0, 30, 40, 0.5, 6) },
				{ t = 1.45, shape = "circle", at = "self", radius = 16, vfx = "mirrorShards", big = true, hit = hit(0, 0, 0, 40, 60, 0.8, 24, 8) },
			} } },
		X = { id = "xmX", name = "천경파쇄", desc = "초 오의. 하늘과 땅이 거울이 된다. 둘레의 적 여덟 앞에 거울 속의 내가 셋씩 나타나 몰아치고 마지막에 거울이 모두 깨지며 둘레가 터진다", pose = "mg_shatter", dur = 3.0, cd = 50, chi = 140, armor = true,
			mech = { kind = "clones", n = 8, range = 40, delay = 0.6, every = 0.12, hitsEach = 3, hit = hit(0, 0, 0, 48, 50, 0.6, 10, 6) } },
	},
})
-- 초월 · 초·천룡파천장: 천룡파천장의 끝. 황금 천룡을 부린다
table.insert(Config.Styles, {
	id = "chocheonryong",
	name = "초·천룡파천장",
	hanja = "超天龍破天掌",
	icon = "🐉",
	grade = "초월",
	transcend = true,
	color = Color3.fromRGB(255, 210, 80),
	color2 = Color3.fromRGB(120, 255, 220),
	fx = "dragon",
	hidden = true,
	secret = true,
	realmReq = 16,
	styleReq = "cheonryong",
	trialHp = 10,
	unlockHint = "천룡파천장을 익히고 천외천에 오른 자만이, 천룡봉 동쪽 구름 위 용의 등뼈 바위에 선 천룡진인을 만난다",
	desc = "천룡파천장의 끝. 장풍 하나하나가 용이 되어 날아가고 오의를 펼치면 황금 천룡이 하늘을 덮는다. 멀리서도, 가까이서도 무섭다.",
	gimmick = "천룡기: Z를 0.8초만 눌러도 장풍이 가득 모인다. 연격 네 번째와 강타가 용의 장풍. 네 번 맞힐 때마다 작은 용이 상대를 물어뜯는다",
	deflect = 0.24,
	charge = 0.8,
	pulse = { every = 4, kind = "dragonBite", radius = 9, delay = 0.3, name = "용의 이빨", dmg = 24, posture = 36, stun = 0.6, kb = 20, up = 14 },
	stance = "stance_skydragon",
	combo = {
		{ id = "ccr1", name = "천룡조", pose = "ccr_rake", dur = 0.32, lunge = 2, hits = { hit(0.13, 5, 4, 12, 16, 0.3, 6) } },
		{ id = "ccr2", name = "천룡미", pose = "ccr_tail", dur = 0.32, lunge = 2, hits = { hit(0.13, 5, 4, 12, 16, 0.3, 6) } },
		{ id = "ccr3", name = "잠룡승천", pose = "ccr_ascend", dur = 0.4, lunge = 1, hits = { hit(0.18, 5, 4.5, 14, 22, 0.35, 8, 14) } },
		{ id = "ccr4", name = "현룡파천", pose = "ccr_breath", dur = 0.5, lunge = 1, proj = { speed = 100, life = 0.4, radius = 5, dmg = 20, posture = 30, stun = 0.5, kb = 30, size = 4, pierce = true }, hits = {} },
	},
	heavy = { id = "ccrH", name = "항룡파천장", pose = "ccr_cannon", dur = 0.55, lunge = 0, proj = { speed = 120, life = 0.6, radius = 6, dmg = 28, posture = 40, stun = 0.6, kb = 36, size = 5, pierce = true }, hits = {}, chargeMult = 2.4 },
	skills = {
		E = { id = "ccrE", name = "황룡유회", desc = "금빛 용 한 마리가 손에서 풀려나 앞으로 30칸을 헤엄쳐 나가며 적을 꿰뚫고, 끝에서 몸을 틀어 같은 길로 되돌아온다", pose = "ccr_coil", dur = 0.8, cd = 7, chi = 20,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.12, shape = "line", at = "self", length = 30, width = 8, vfx = "goldSerpent", hit = hit(0, 0, 0, 22, 30, 0.5, 10) },
				{ t = 0.5, shape = "line", at = "self", length = 30, width = 8, vfx = "goldSerpentBack", hit = hit(0, 0, 0, 18, 26, 0.5, 24, 6) },
			} } },
		R = { id = "ccrR", name = "비룡천", desc = "등에 금빛 용의 날개가 펼쳐지며 솟구쳐 둘레의 적을 모두 하늘로 올려 치고, 날개를 접으며 내려와 한 번 더 내리친다", pose = "ccr_soar", dur = 0.9, cd = 10, chi = 25,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.2, shape = "circle", at = "self", radius = 14, vfx = "dragonWingRise", hit = hit(0, 0, 0, 30, 40, 1.2, 10, 55) },
				{ t = 0.65, shape = "circle", at = "self", radius = 14, vfx = "dragonWingFall", hit = hit(0, 0, 0, 20, 30, 0.6, 30, -10) },
			} } },
		G = { id = "ccrG", name = "천룡파천", desc = "구름을 찢고 하늘보다 큰 천룡 한 마리가 머리를 내민다. 천룡이 앞으로 길게 내리꽂히며 지나는 길을 휩쓸고, 땅에 박힌 자리에서 용의 비늘이 사방으로 터진다", pose = "ccr_nine", dur = 2.0, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.2, shape = "circle", at = "self", radius = 1, life = 0.9, vfx = "crSkyTear" },
				{ t = 1.0, shape = "line", at = "self", length = 40, width = 12, vfx = "crDragonDive", big = true, hit = hit(0, 0, 0, 90, 160, 1.2, 40, 10) },
				{ t = 1.4, shape = "circle", at = "front", dist = 34, radius = 14, vfx = "crScaleBurst", hit = hit(0, 0, 0, 60, 100, 0.9, 40, 20) },
			} } },
		X = { id = "ccrX", name = "용린천개", desc = "초 오의 (그동안 무적). 하늘이 금빛 용의 비늘로 뒤덮여 둘레 30칸에 비늘의 지붕이 선다. 비늘이 칼날처럼 네 번 쏟아져 적 여덟을 베고, 마지막에 지붕 전체가 한 점으로 모여 여의주가 되었다가 터진다", pose = "ccr_heaven", dur = 3.4, cd = 50, chi = 140, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.1, shape = "circle", at = "self", radius = 30, life = 3.0, vfx = "scaleDome" },
				{ t = 0.8, at = "each", n = 8, range = 34, radius = 7, vfx = "scaleRain", hit = hit(0, 0, 0, 42, 50, 0.5, 8, 6) },
				{ t = 1.3, at = "each", n = 8, range = 34, radius = 7, vfx = "scaleRain", hit = hit(0, 0, 0, 42, 50, 0.5, 8, 6) },
				{ t = 1.8, at = "each", n = 8, range = 34, radius = 7, vfx = "scaleRain", hit = hit(0, 0, 0, 42, 50, 0.5, 8, 6) },
				{ t = 2.3, at = "each", n = 8, range = 34, radius = 7, vfx = "scaleRain", hit = hit(0, 0, 0, 42, 50, 0.5, 8, 6) },
				{ t = 3.0, shape = "circle", at = "self", radius = 30, vfx = "pearlBurst", big = true, hit = hit(0, 0, 0, 156, 240, 1.8, 80, 30) },
			} } },
	},
})
-- 권왕 · 천하패권: 권왕을 넘어선 패자의 주먹 (권왕 등급 그대로). 네 번 환생하고 권왕신권을 익힌 자만이
table.insert(Config.Styles, {
	id = "cheonha",
	name = "천하패권",
	hanja = "天下霸拳",
	icon = "🔱",
	color = Color3.fromRGB(255, 110, 60),
	color2 = Color3.fromRGB(255, 225, 140),
	fx = "king",
	grade = "권왕",
	keepGrade = true,
	hidden = true,
	secret = true,
	rebirthReq = 4,
	realmReq = 12,
	styleReq = "kwonwangsin",
	trialHp = 12,
	unlockHint = "네 번 환생해 권왕신권을 익힌 자만이, 동쪽 끝 황사 협곡의 무너진 왕좌에 앉은 패왕을 만난다",
	desc = "권왕을 넘어선 패자의 주먹. 꾸밈이 없다. 파고들고 붙잡아 내던지고 단 한 주먹으로 앞을 모두 지운다. 여섯 번 맞히면 패기에 눌려 둘레의 적이 무릎을 꿇는다.",
	gimmick = "패기: 여섯 번 맞힐 때마다 둘레로 패기가 터져 적이 무릎을 꿇는다 (오래 굳는다). 앞의 권왕신권처럼 공격의 10%를 비켜 간다",
	deflect = 0.3,
	dodgeChance = 0.1,
	pulse = { every = 6, kind = "overlord", radius = 14, delay = 0.4, name = "패기", dmg = 51, posture = 90, stun = 1.6, kb = 0, up = -10 },
	stance = "stance_overlord",
	combo = {
		{ id = "chp1", name = "패권", pose = "ch_jab", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
		{ id = "chp2", name = "왕권", pose = "ch_backhand", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
		{ id = "chp3", name = "패왕승천", pose = "ch_lift", dur = 0.44, lunge = 2, hits = { hit(0.2, 6, 5, 13, 24, 0.5, 10, 26) } },
		{ id = "chp4", name = "천하일격", pose = "ch_stomp", dur = 0.52, lunge = 3, hits = { hit(0.26, 7, 7, 18, 34, 0.7, 36, nil, true) } },
	},
	heavy = { id = "chpH", name = "패왕추", pose = "ch_bash", dur = 0.6, lunge = 6, hits = { hit(0.28, 8, 7, 25, 48, 0.8, 60) } },
	skills = {
		E = { id = "chpE", name = "패왕돌진", desc = "가장 가까운 적 셋 사이를 차례로 파고들어 한 주먹씩 꽂는다 (무적)", pose = "ch_charge", dur = 0.9, cd = 7, chi = 20,
			mech = { kind = "rushChain", n = 3, range = 30, delay = 0.08, every = 0.2, hitsEach = 1, hit = hit(0, 0, 0, 34, 60, 0.7, 24, 10) } },
		R = { id = "chpR", name = "패왕투", desc = "앞의 적을 붙잡아 머리 위로 들어 앞으로 내던진다. 날아가는 적에 부딪힌 적과 떨어진 자리의 적이 모두 다친다", pose = "ch_throw", dur = 0.9, cd = 10, chi = 25,
			mech = { kind = "grabThrow", mode = "throw", range = 16, angle = 90, n = 1, reel = 0.18, hold = 0.3, dist = 50, flight = 0.6, hit = hit(0, 0, 0, 51, 90, 1.2, 0, 0), splashRadius = 10, splash = hit(0, 0, 0, 34, 60, 0.8, 34, 14) } },
		G = { id = "chpG", name = "패왕진각", desc = "땅을 세 번 구른다. 구를 때마다 앞의 땅이 더 길게 갈라지고, 세 번째에 갈라진 틈 끝에서 바위 기둥이 솟아 적을 하늘로 띄운다", pose = "ch_onefist", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.3, shape = "circle", at = "self", radius = 10, vfx = "chStomp", hit = hit(0, 0, 0, 40, 90, 0.6, 20, 6) },
				{ t = 0.7, shape = "line", at = "self", length = 20, width = 9, vfx = "chCrack", hit = hit(0, 0, 0, 50, 110, 0.7, 20, 8) },
				{ t = 1.1, shape = "line", at = "self", length = 32, width = 12, vfx = "chCrack", hit = hit(0, 0, 0, 60, 120, 0.8, 20, 10) },
				{ t = 1.45, shape = "circle", at = "front", dist = 32, radius = 12, vfx = "chPillars", big = true, hit = hit(0, 0, 0, 67, 140, 1.4, 40, 40) },
			} } },
		X = { id = "chpX", name = "천하일통", desc = "초 오의 (그동안 무적). 둘레 30칸의 적을 패기로 끌어당겨 무릎 꿇린다. 모두를 한꺼번에 하늘로 쳐올린 뒤, 하늘에서 산만 한 금빛 주먹이 내려와 내리찍고 땅이 물결처럼 뒤집힌다", pose = "ch_crush", dur = 3.2, cd = 50, chi = 140, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.2, shape = "circle", at = "self", radius = 30, pull = 40, life = 1.0, vfx = "chAura", hit = hit(0, 0, 0, 30, 60, 0.8, 0) },
				{ t = 1.1, shape = "circle", at = "self", radius = 30, vfx = "chLift", hit = hit(0, 0, 0, 50, 90, 0.8, 0, 50) },
				{ t = 2.0, shape = "circle", at = "self", radius = 30, vfx = "chSkyFist", big = true, hit = hit(0, 0, 0, 280, 460, 1.8, 60, -10) },
				{ t = 2.5, shape = "ring", at = "self", inner = 10, radius = 34, vfx = "chQuake", hit = hit(0, 0, 0, 60, 90, 0.8, 60, 20) },
			} } },
	},
})

-- 3.75판 권왕 · 사신천왕권: 동쪽의 청룡 · 서쪽의 백호 · 남쪽의 주작 · 북쪽의 현무. 네 방위의 신수를 주먹에 깃들인 왕의 권법
-- 세기는 천하패권과 같은 줄 (권왕 ×3.4). 얻는 길: 환생 세 번 + 천외천 + 초·천룡파천장 → 동북쪽 끝 사신대의 사신왕 · 긴 부탁
table.insert(Config.Styles, {
	id = "sashin",
	name = "사신천왕권",
	hanja = "四神天王拳",
	icon = "🧭",
	color = Color3.fromRGB(240, 205, 110),
	color2 = Color3.fromRGB(130, 225, 255),
	fx = "king",
	grade = "권왕",
	keepGrade = true,
	hidden = true,
	secret = true,
	rebirthReq = 3,
	realmReq = 16,
	styleReq = "chocheonryong",
	trialHp = 12,
	unlockHint = "세 번 환생해 초·천룡파천장을 익힌 자만이, 동북쪽 맨 끝 네 신수의 석상이 둘러선 사신대에서 사신왕을 만난다",
	desc = "동쪽의 청룡, 서쪽의 백호, 남쪽의 주작, 북쪽의 현무. 네 방위의 신수를 주먹에 깃들인 왕의 권법. 연타마다 신수가 번갈아 깃들고 기술마다 다른 신수가 나타난다.",
	gimmick = "사신진: 네 번 맞힐 때마다 둘레에 네 신수의 기운이 한꺼번에 터진다. 공격의 10%를 비켜 간다",
	deflect = 0.3,
	dodgeChance = 0.1,
	pulse = { every = 4, kind = "fourgods", radius = 13, delay = 0.3, name = "사신진", dmg = 40, posture = 70, stun = 0.8, kb = 18, up = 8 },
	stance = "stance_king",
	combo = {
		{ id = "ssn1", name = "청룡조", pose = "dragon_claw_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
		{ id = "ssn2", name = "백호조", pose = "blood_claw_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
		{ id = "ssn3", name = "주작권", pose = "fire_jab_r", dur = 0.44, lunge = 2, hits = { hit(0.2, 6, 5, 13, 24, 0.5, 10, 26) } },
		{ id = "ssn4", name = "현무진", pose = "grav_press_r", dur = 0.52, lunge = 3, hits = { hit(0.26, 7, 7, 18, 34, 0.7, 36, nil, true) } },
	},
	heavy = { id = "ssnH", name = "사신일격", pose = "punch_r_heavy", dur = 0.6, lunge = 6, hits = { hit(0.28, 8, 7, 25, 48, 0.8, 60) } },
	skills = {
		E = { id = "ssnE", name = "백호질주", desc = "흰 범의 혼이 되어 세 번 덮치며 21칸을 내달린다 (그동안 무적). 덮칠 때마다 범의 발톱이 땅을 할퀴고, 마지막엔 앞발로 내리친다", pose = "lightning_dash", dur = 0.8, cd = 7, chi = 20,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.1, dash = 7, shape = "circle", at = "self", radius = 6, vfx = "ssTigerLeap", hit = hit(0, 0, 0, 14, 22, 0.4, 10) },
				{ t = 0.3, dash = 7, shape = "circle", at = "self", radius = 6, vfx = "ssTigerLeap", hit = hit(0, 0, 0, 14, 22, 0.4, 10) },
				{ t = 0.5, dash = 7, shape = "circle", at = "front", dist = 3, radius = 8, vfx = "ssTigerMaul", hit = hit(0, 0, 0, 20, 30, 0.6, 22, 6) },
			} } },
		R = { id = "ssnR", name = "주작연익", desc = "등 뒤로 주작의 불 날개가 활짝 펼쳐지며 둘레를 태우고, 불새 넷이 날아올라 가까운 적에게 내리꽂힌 뒤 앞에서 불꽃으로 터진다", pose = "eclipse_push", dur = 0.9, cd = 10, chi = 25,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.15, shape = "ring", at = "self", inner = 3, radius = 13, vfx = "ssBirdWings", hit = hit(0, 0, 0, 20, 28, 0.4, 10) },
				{ t = 0.45, at = "each", n = 4, range = 24, radius = 6, vfx = "ssBirdDive", hit = hit(0, 0, 0, 18, 26, 0.4, 8, 6) },
				{ t = 0.75, shape = "circle", at = "front", dist = 10, radius = 10, vfx = "ssBirdBurst", hit = hit(0, 0, 0, 22, 32, 0.6, 20, 8) },
			} } },
		G = { id = "ssnG", name = "청룡승천", desc = "땅속에서 청룡이 깨어난다. 가장 가까운 적 발밑에서 솟구쳐 적을 하늘로 띄우고, 둘레를 한 바퀴 휘감아 적을 끌어모은 뒤 앞으로 길게 내리꽂힌다", pose = "one_punch", dur = 1.9, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.3, at = "target", range = 30, shape = "circle", radius = 9, vfx = "ssDragonRise", hit = hit(0, 0, 0, 60, 120, 0.8, 10, 40) },
				{ t = 0.9, shape = "circle", at = "self", radius = 18, pull = 22, vfx = "ssDragonCoil", hit = hit(0, 0, 0, 40, 90, 0.6, 0) },
				{ t = 1.5, shape = "line", at = "self", length = 34, width = 10, vfx = "ssDragonDive", big = true, hit = hit(0, 0, 0, 115, 245, 1.6, 120, 14) },
			} } },
		X = { id = "ssnX", name = "사신강림", desc = "초 오의 (그동안 무적). 네 방위에 네 신수가 차례로 내려선다. 백호가 적 여섯을 할퀴고, 주작이 불비를 뿌리고, 청룡이 둘레를 휘감아 돈 뒤, 마지막에 하늘에서 현무의 등껍질이 내려와 둘레 30칸을 짓누른다", pose = "heaven_split", dur = 3.2, cd = 50, chi = 140, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.3, at = "each", n = 6, range = 36, radius = 6, vfx = "ssGodTiger", hit = hit(0, 0, 0, 45, 70, 0.5, 10, 6) },
				{ t = 0.8, at = "each", n = 6, range = 36, radius = 6, vfx = "ssGodBird", hit = hit(0, 0, 0, 45, 70, 0.5, 10, 8) },
				{ t = 1.3, shape = "circle", at = "self", radius = 30, pull = 30, life = 0.8, vfx = "ssGodDragon", hit = hit(0, 0, 0, 45, 70, 0.5, 0) },
				{ t = 2.4, shape = "circle", at = "self", radius = 30, vfx = "ssGodTurtle", big = true, hit = hit(0, 0, 0, 285, 455, 1.8, 80, 30) },
			} } },
	},
})

------------------------------------------------------------------------
-- 3.41판 게임패스 권법 둘: 산 날부터 최강이 아니다. 강화 (+0 ~ +15) 로 조금씩 세지고 강화할수록 생김새가 바뀐다
-- enh = { base = +0 의 등급 배율, top = +15 의 등급 배율 } (사이는 고르게). 극 (3.8) · 신 (4.3) 은 넘지 않는다
-- 깨달음 (승급) 대신 강화. 배틀그라운드에서는 전설 등급과 같은 세기
------------------------------------------------------------------------
-- 전설 · 구미호권: 푸른 여우불과 꼬리. 강화할수록 꼬리가 늘어난다 (+15에 아홉 꼬리)
table.insert(Config.Styles, {
	id = "gumiho",
	name = "구미호권",
	hanja = "九尾狐拳",
	icon = "🦊",
	color = Color3.fromRGB(90, 175, 255),
	color2 = Color3.fromRGB(225, 245, 255),
	fx = "basic",
	grade = "전설",
	keepGrade = true,
	hidden = true,
	premium = "gumiho",
	enh = { base = 1.5, top = 2.75 },
	unlockHint = "💎 상점의 '구미호권' 게임패스로 얻는다. 강화할수록 꼬리가 늘어난다 (+15에 아홉 꼬리)",
	desc = "푸른 여우불을 두른 요호의 권법. 빠르고 가볍게 스치며 맞힐 때마다 여우불이 쌓인다. 강화할수록 등 뒤의 꼬리가 늘어난다.",
	gimmick = "여우불: 다섯 번 맞힐 때마다 상대 자리에서 푸른 여우불이 터진다. 몸이 가벼워 (1.06배) 공격의 8%를 흘려 보낸다",
	deflect = 0.24,
	dodgeChance = 0.08, -- 3.41.3판: 0.12 → 0.08 (전설인데 권왕 권법 (0.1) 보다 많이 흘렸다)
	speed = 1.06,
	pulse = { every = 5, kind = "foxfire", radius = 10, delay = 0.2, name = "여우불", dmg = 22, posture = 16, stun = 0.4, kb = 6, up = 6 },
	stance = "stance_mist",
	combo = {
		{ id = "gm1", name = "호미장", pose = "ghost_palm_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 9, 10, 0.35, 8) } },
		{ id = "gm2", name = "여우발톱", pose = "ghost_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 4.5, 9, 10, 0.35, 8) } },
		{ id = "gm3", name = "월하선각", pose = "crescent_kick", dur = 0.4, lunge = 2, hits = { hit(0.2, 6, 5.5, 12, 15, 0.45, 12) } },
		{ id = "gm4", name = "구미선풍", pose = "tornado_kick", dur = 0.48, lunge = 3, hits = { hit(0.24, 7, 5.5, 17, 22, 0.7, 22, 10) } },
	},
	heavy = { id = "gmH", name = "호혼일격", pose = "ghost_flash", dur = 0.6, lunge = 5, hits = { hit(0.28, 7.5, 5.5, 25, 34, 0.8, 40) } },
	skills = {
		-- 3.55판: E · R 새로 (G는 그대로)
		E = { id = "gmE", name = "여우구슬", desc = "푸른 여우구슬 둘을 던진다. 구슬은 불씨를 꼬리처럼 끌며 엇갈리는 활을 그려 날아가 지나는 적을 태우고 앞에서 만나 여우불 꽃으로 터진다", pose = "eclipse_push", dur = 0.55, cd = 8, chi = 20,
			mech = { kind = "twinDiscs", dist = 26, swing = 7, time = 0.55, every = 0.055, radius = 4.5, hit = hit(0, 0, 0, 14, 14, 0.4, 8), burstRadius = 9, burst = hit(0, 0, 0, 24, 24, 0.6, 16, 6) } },
		R = { id = "gmR", name = "호혼도약", desc = "몸이 푸른 여우 혼령이 되어 둘레의 적 사이를 활을 그리며 네 번 뛰어 할퀸다 (무적). 마지막에 하늘에서 큰 여우 혼령이 한가운데로 내리 덮친다", pose = "ghost_flash", dur = 1.0, cd = 10, chi = 25,
			mech = { kind = "ricochet", cut = 0.2, n = 4, range = 30, bounces = 4, every = 0.14, hit = hit(0, 0, 0, 10, 12, 0.4, 8, 4), diveAt = 0.3, finalRadius = 12, final = hit(0, 0, 0, 24, 26, 0.7, 20, 10) } },
		G = { id = "gmG", name = "구미천화", desc = "땅에서 거대한 꼬리 혼령 아홉이 솟아 일렁이는 동안 여우불 유성이 둘레의 적에게 쏟아지고 마지막에 아홉 꼬리가 한가운데로 내리치며 푸른 불이 터진다", pose = "gale_cyclone", dur = 2.2, cd = 30, chi = 100, armor = true,
			mech = { kind = "storm", dur = 1.8, every = 0.15, delay = 0.3, range = 26, radius = 6, hit = hit(0, 0, 0, 16, 14, 0.3, 6, 4), finalRadius = 20, final = hit(0, 0, 0, 90, 90, 1.2, 40, 20) } },
	},
})
-- 지존 · 흑염마검장: 검은 불꽃으로 손에 검을 빚어 벤다. 검은 둘까지, 강화할수록 불꽃이 짙고 화려해진다
-- 3.75판: 권왕 → 지존 (권왕은 오래 걸려 얻는 권법만). +0 지존 아래 (×2.5) → +15 초월 (×3.1)
table.insert(Config.Styles, {
	id = "heukyeom",
	name = "흑염마검장",
	hanja = "黑炎魔劍掌",
	icon = "🗡",
	color = Color3.fromRGB(40, 16, 56),
	color2 = Color3.fromRGB(196, 70, 255),
	fx = "shadow",
	grade = "지존",
	keepGrade = true,
	hidden = true,
	premium = "heukyeom",
	enh = { base = 2.5, top = 3.1 },
	unlockHint = "💎 상점의 '흑염마검장' 게임패스로 얻는다. 강화할수록 검은 불꽃 검이 둘로 늘고 화려해진다",
	desc = "검은 불꽃으로 손에 검을 빚어 베는 마검의 권법. 처음엔 한 손, +5부터 두 손에 검이 선다. 강화할수록 불꽃이 짙어지고 보랏빛 · 핏빛으로 타오른다.",
	gimmick = "흑염 각인: 여섯 번 맞힐 때마다 상대 자리에서 검은 불꽃이 터진다. 마지막 오의 흑염멸천은 하늘에서 불꽃 검이 쏟아진다",
	deflect = 0.3,
	pulse = { every = 6, kind = "blackflame", radius = 12, delay = 0.3, name = "흑염 폭발", dmg = 48, posture = 70, stun = 1.0, kb = 20, up = 8 },
	stance = "stance_blade",
	combo = {
		{ id = "hy1", name = "흑염참", pose = "reap_slash_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6.5, 5, 9, 14, 0.35, 8) } },
		{ id = "hy2", name = "역염참", pose = "reap_slash_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6.5, 5, 9, 14, 0.35, 8) } },
		{ id = "hy3", name = "염륜", pose = "reap_spin", dur = 0.44, lunge = 2, hits = { hit(0.2, 6.5, 6, 13, 22, 0.5, 12) } },
		{ id = "hy4", name = "마검낙", pose = "reap_overhead", dur = 0.52, lunge = 3, hits = { hit(0.26, 7, 6, 18, 32, 0.7, 30, nil, true) } },
	},
	heavy = { id = "hyH", name = "흑염일섬", pose = "reap_hook", dur = 0.6, lunge = 7, hits = { hit(0.28, 8.5, 6, 25, 46, 0.8, 56) } },
	skills = {
		-- 3.55판: E · R · G 새로 (X는 그대로)
		E = { id = "hyE", name = "흑염발도", desc = "칼을 허리에 거두고 숨을 죽였다가 앞으로 18칸을 지나며 벤다 (그동안 무적). 한 박자 늦게, 지나온 길에 검은 불꽃 칼자국 셋이 엇갈려 그어지며 터진다", pose = "dash", dur = 0.8, cd = 7, chi = 20,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.3, dash = 18, shape = "circle", at = "self", radius = 6, vfx = "hyDraw", hit = hit(0, 0, 0, 26, 40, 0.6, 12) },
				{ t = 0.65, shape = "circle", at = "front", dist = -9, radius = 10, vfx = "hyLateCuts", hit = hit(0, 0, 0, 24, 36, 0.6, 14, 6) },
			} } },
		R = { id = "hyR", name = "마검윤무", desc = "마검 둘이 손을 떠나 몸 둘레를 돈다. 세 바퀴 돌며 점점 멀어져 둘레 14칸을 베고, 마지막에 앞으로 날아가 땅에 꽂히며 검은 불길이 솟는다", pose = "reap_wave", dur = 1.1, cd = 10, chi = 25,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.1, shape = "circle", at = "self", radius = 6, life = 0.8, vfx = "hyOrbit", hit = hit(0, 0, 0, 14, 20, 0.3, 6) },
				{ t = 0.35, shape = "ring", at = "self", inner = 4, radius = 10, hit = hit(0, 0, 0, 14, 20, 0.3, 6) },
				{ t = 0.6, shape = "ring", at = "self", inner = 7, radius = 14, hit = hit(0, 0, 0, 14, 20, 0.3, 6) },
				{ t = 0.9, shape = "circle", at = "front", dist = 22, radius = 8, vfx = "hySwordPlant", hit = hit(0, 0, 0, 18, 30, 0.6, 20, 8) },
			} } },
		G = { id = "hyG", name = "마왕참", desc = "등 뒤 하늘에 검은 불꽃을 모아 집채만 한 마검을 빚고 앞으로 내리찍는다. 땅이 한 줄로 갈라지고, 갈라진 틈을 따라 검은 불길 기둥이 차례로 솟는다", pose = "reap_moon", dur = 1.8, cd = 30, chi = 100, armor = true,
			mech = { kind = "forgeSeq", steps = {
				{ t = 0.15, shape = "circle", at = "self", radius = 1, life = 0.9, vfx = "hyGiantForm" },
				{ t = 1.0, shape = "line", at = "self", length = 40, width = 9, vfx = "hyGiantSlash", big = true, hit = hit(0, 0, 0, 150, 320, 1.6, 100, 10) },
				{ t = 1.35, shape = "line", at = "self", length = 40, width = 9, vfx = "hyRiftFlames", hit = hit(0, 0, 0, 60, 120, 0.8, 20, 20) },
			} } },
		X = { id = "hyX", name = "흑염멸천", desc = "초 오의 (그동안 무적). 발밑에 검은 불의 진이 열리고 마검 여섯이 땅에서 솟아 둘레를 에워싼다. 불의 고리가 세 번 바깥으로 번져 나가며 적을 태우고, 마지막에 하늘에서 거대한 마검이 한가운데로 내리꽂혀 둘레 30칸에 검은 불기둥이 솟는다", pose = "ult_sever", dur = 3.2, cd = 50, chi = 140, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.2, shape = "circle", at = "self", radius = 30, pull = 24, life = 2.4, vfx = "hyCircle", hit = hit(0, 0, 0, 20, 40, 0.4, 0) },
				{ t = 0.7, shape = "ring", at = "self", inner = 0, radius = 12, vfx = "hyFlameRing", hit = hit(0, 0, 0, 40, 60, 0.5, 10) },
				{ t = 1.2, shape = "ring", at = "self", inner = 10, radius = 22, vfx = "hyFlameRing", hit = hit(0, 0, 0, 40, 60, 0.5, 10) },
				{ t = 1.7, shape = "ring", at = "self", inner = 18, radius = 30, vfx = "hyFlameRing", hit = hit(0, 0, 0, 40, 60, 0.5, 10) },
				{ t = 2.5, shape = "circle", at = "self", radius = 30, vfx = "hyDemonSword", big = true, hit = hit(0, 0, 0, 280, 450, 1.8, 80, 30) },
			} } },
	},
})
-- 3.41판 강화: 단계마다 드는 비급 조각과 은자 (+1 ~ +15). 실패는 없다
-- 3.41.1판: 초반에 산 사람도 바로 키우게. 앞 단계는 싸고 (은자 5천부터), 조각은 초반 보스 · 정예도 떨어뜨린다. +10부터는 크게 늘어 후반을 계속 돈다
Config.ENH = {
	max = 15,
	-- 3.41.2판: +11부터 (후반) 조각과 은자를 크게 늘렸다
	shards = { 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 10, 14, 18, 24, 32 },
	coins = function(lv: number): number
		if lv <= 10 then
			return math.floor(5000 * 1.6 ^ (lv - 1))
		end
		return math.floor(5000 * 1.6 ^ 9 * 1.8 ^ (lv - 10)) -- 3.44판: 보스 은자를 줄인 만큼 ×3 → ×1.8
	end,
	-- 비급 조각이 떨어지는 확률 (천층탑 · 시험 보스는 빼고): 모든 보스 절반 · 지옥 보스 70% (가끔 둘) · 정예 졸병 3%
	drop = { boss = 0.5, late = 0.5, hell = 0.7, extra = 0.3, elite = 0.03 },
}
-- 강화 단계의 등급 배율 (enh가 있는 권법만)
function Config.enhMult(style: any, lv: number?): number
	local E = style.enh
	local l = math.clamp(math.floor(lv or 0), 0, Config.ENH.max)
	return E.base + (E.top - E.base) * l / Config.ENH.max
end

-- 3.5판: 모든 권법이 들어온 뒤 등급을 다섯 단계로 다시 매긴다
for _, st in ipairs(Config.Styles) do
	local g = ({ taeheo = "상급", geumgang = "상급", cheonryong = "최상급", maehwa = "중급", muyeong = "상급", byeokryeok = "중급", chwi = "중급", hyeolma = "전설", mugeuk = "신화", pungsin = "최상급" })[st.id]
	local old = g or st.grade or "중급"
	st.rank = OLD_RANK[old] or 2
	if st.awakenOf or st.transcend or st.geuk or st.keepGrade or st.id == "kwonwangsin" then
		st.grade = old -- 진·초·극과 권왕신권 (권왕 ×3.4), 3.19판 지존·권왕 새 권법 (keepGrade): 예전 그대로
	else
		st.grade = GRADE_REMAP[old] or "상급"
	end
end
-- 극 모습은 신화 이상 권법에서만 (어기면 경고만)
for _, st in ipairs(Config.Styles) do
	if st.geuk and st.styleReq then
		local base
		for _, b in ipairs(Config.Styles) do
			if b.id == st.styleReq then
				base = b
			end
		end
		if base and Config.FORM_LIMIT[base.grade] ~= "극" then
			warn("[권왕] " .. st.name .. ": 극 모습은 신화 이상 권법에서만")
		end
	end
end
Config.STYLE_BY_ID = {}
for i, s in ipairs(Config.Styles) do
	s.index = i
	Config.STYLE_BY_ID[s.id] = s
end

------------------------------------------------------------------------
-- 각성: 숙련 6이면 각성 (기술이 세지고 연타 다섯 번째 '각성 마무리'가 열린다)
--       숙련 10이면 완전 각성 (모든 기술이 더 세지고 그림자 메아리가 기술을 한 번 더 되풀이한다)
------------------------------------------------------------------------
Config.AWAKEN = {
	{ lv = 6, name = "각성", mark = "⭐", dmg = 1.25, cd = 0.85 },
	{ lv = 10, name = "완전 각성", mark = "🌟", dmg = 1.55, cd = 0.7, echo = 0.5, echoDelay = 0.3 },
}
function Config.awakenTier(lv: number): number
	if lv >= Config.AWAKEN[2].lv then
		return 2
	elseif lv >= Config.AWAKEN[1].lv then
		return 1
	end
	return 0
end
-- 각성 마무리 (연타 다섯 번째): 상대를 하늘로 띄운다 → 공중 연격으로 이어진다
local FINISHERS = {
	cheolsae = { name = "철쇄승천투", pose = "cs_fin" },
	yeokryu = { name = "역류승천장", pose = "yr_fin" },
	jilpung = { name = "질풍승천권", pose = "jp_fin" },
	sanak = { name = "산악승천권", pose = "sa_fin" },
	binghon = { name = "빙혼승천장", pose = "bh_fin" },
	cheonok = { name = "천옥승천권", pose = "co_fin" },
	cheonjong = { name = "천종승천권", pose = "cj_fin" },
	myeonggyeong = { name = "명경승천각", pose = "mg_fin" },
	chocheonryong = { name = "초 승룡파천", pose = "ccr_fin" },
	cheonha = { name = "패왕승천권", pose = "ch_fin" },
	sashin = { name = "사신승천권", pose = "king_uppercut" },
	taeheo = { name = "만류회류장", pose = "double_palm" },
	geumgang = { name = "금강파산추", pose = "elbow_r" },
	maehwa = { name = "매화낙영각", pose = "crescent_kick" },
	cheonryong = { name = "승룡장", pose = "dragon_rise" },
	muyeong = { name = "귀영회선각", pose = "back_spin_kick" },
	byeokryeok = { name = "벽력천추", pose = "knee_strike" },
	chwi = { name = "취선번천", pose = "drunk_flop" },
	samjae = { name = "삼재연환각", pose = "front_kick" },
	mugeuk = { name = "무극승천장", pose = "void_push" },
	hyeolma = { name = "혈마승천조", pose = "blood_rake" },
	gaecheon = { name = "천제승천각", pose = "heaven_kick" },
	pacheon = { name = "파천승천권", pose = "grav_hammer" },
	taecho = { name = "태초승천각", pose = "origin_kick" },
	ilwol = { name = "일월승천각", pose = "sun_wheel" },
	hyeolma2 = { name = "진 혈마승천조", pose = "blood_rake" },
	cheonryong2 = { name = "진 승룡장", pose = "dragon_rise" },
	byeokryeok2 = { name = "진 벽력천추", pose = "knee_strike" },
	changhae = { name = "창해승천장", pose = "tidal_punch" },
	yeonggeop = { name = "영겁승천각", pose = "rewind_kick" },
	yeolhwa = { name = "열화승천권", pose = "blaze_punch" },
	musang = { name = "무쌍승천권", pose = "uppercut" },
	pungsin = { name = "풍신승천각", pose = "gale_double" },
	agong = { name = "아공승천장", pose = "void_push" },
	unryu = { name = "운류승천장", pose = "double_palm" },
	seongha = { name = "성하승천권", pose = "star_punch_r" },
	chomaehwa = { name = "앵화승천선", pose = "fan_rise" },
	chochwi = { name = "취선승천권", pose = "soju_rise" },
	geumgang2 = { name = "불괴승천추", pose = "elbow_r" },
	muyeong2 = { name = "귀영승천각", pose = "back_spin_kick" },
	taeheo2 = { name = "유수승천장", pose = "double_palm" },
	chohyeolma = { name = "혈겸승천", pose = "reap_rise" },
	yeolhwa2 = { name = "업화승천권", pose = "blaze_punch" },
	changhae2 = { name = "심해승천장", pose = "tidal_punch" },
	pungsin2 = { name = "천풍승천각", pose = "gale_double" },
	chobyeok = { name = "천뢰승천권", pose = "knee_strike" },
	chochanghae = { name = "고경승천장", pose = "tidal_punch" },
	chosengha = { name = "성장승천", pose = "staff_rise" },
	mugeuk2 = { name = "진 무극승천장", pose = "void_push" },
	maehwa2 = { name = "설중매영각", pose = "crescent_kick" },
	chwi2 = { name = "취선번천각", pose = "drunk_flop" },
	rinne = { name = "윤회승천장", pose = "rinne_thrust" },
	eophwa = { name = "겁화승천권", pose = "karma_smash" },
	musangkwon = { name = "무상승천각", pose = "ghost_flash" },
	hojeop = { name = "몽유승천", pose = "petal_spin" },
	gongbaek = { name = "빈칸승천", pose = "void_point" },
	geuknull = { name = "격자승천", pose = "void_point" },
	geukspeed = { name = "광속승천권", pose = "lt_fin" },
	sinsamjae = { name = "삼재승천권", pose = "sn_fin" },
	kwonwangsin = { name = "천하승천권", pose = "king_uppercut" },
	geukilwol = { name = "일월극승천각", pose = "sun_wheel" },
	manmok = { name = "만목귀원", pose = "double_palm" },
}
for id, fin in pairs(FINISHERS) do
	local s = Config.STYLE_BY_ID[id]
	s.finisher = { id = id .. "F", name = fin.name, pose = fin.pose, dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } }
end

-- 연타 박자: 앞 동작이 이만큼 지났을 때 누르면 '딱 맞음(連)', 너무 일찍 두 번 누르면 흐트러진다
Config.RHYTHM = { early = 0.3, perfectFrom = 0.62, perfectTo = 1.0, late = 0.18, bonus = 1.15, chain = 3, chainBonus = 1.3, breakLock = 0.25, earlyLimit = 4 }

-- 권법 배우는 값 (이미 배운 권법 수에 따라). 첫 권법은 공짜
-- 3.17.6판: 처음 몇 권법은 싸게 (두 번째 300 → 100, 세 번째 750 → 300, 네 번째 1500 → 700)
Config.LEARN_COST = { 0, 100, 300, 700, 1500, 3000, 5000, 7500, 9000, 12000, 20000, 50000, 50000, 50000, 100000, 300000, 300000, 300000, 300000, 300000, 300000, 300000, 300000, 500000, 500000, 500000 }

-- 숙련도: 그 권법으로 맞힐 때마다 오른다. 레벨마다 그 권법 피해 +3%
-- 2.5판: 숙련은 20까지 (각성·승급은 그대로 숙련 10에서). 11부터는 레벨마다 피해 +1%, 오르기는 점점 더디다
Config.MASTERY_MAX = 20
Config.MASTERY_FULL = 10
function Config.masteryNeed(level: number): number
	return math.floor(40 * level ^ 1.5 * (1 + 0.35 * math.max(0, level - 10)))
end
function Config.masteryDmg(lv: number): number
	return 1 + 0.03 * (math.min(lv, 10) - 1) + 0.01 * math.max(0, lv - 10)
end
Config.SKILL_UNLOCK = { E = 1, R = 3, G = 5, X = 5 }
-- 3.99.75판 초반 성장: 첫 삶에서 경지 n 이하일 때 얻는 능력치 배 ({ 경지, 배 } 차례로 본다)
Config.EARLY_GAIN = { { 4, 2 }, { 6, 1.5 } }
-- 3.102.13판 후반 성장: 후반 경지에서 얻는 능력치 (처치 · 수련 · 자리 비운 동안 모두) 를 조금 더. { 이 경지부터, 배수 } (높은 것부터 본다)
Config.LATE_GAIN = { { 20, 1.45 }, { 17, 1.35 }, { 14, 1.25 }, { 10, 1.15 } }
-- 3.102.14판: 적 처치로 얻는 능력치만 후반에 한 번 더 (위의 LATE_GAIN 에 곱한다)
Config.LATE_KILL = { { 20, 1.4 }, { 17, 1.3 }, { 14, 1.2 }, { 10, 1.1 } }
function Config.lateKill(idx: number): number
	for _, e in ipairs(Config.LATE_KILL) do
		if idx >= e[1] then
			return e[2]
		end
	end
	return 1
end
function Config.lateGain(idx: number): number
	for _, e in ipairs(Config.LATE_GAIN) do
		if idx >= e[1] then
			return e[2]
		end
	end
	return 1
end
-- 초 오의 (초월 권법의 X): 오의보다 이만큼 더 세다
-- 매화·벚꽃 꽃잎: 마지막으로 때린 뒤 6초 (가득 차면 15초) 남아 있다가 1초에 3잎씩 진다
Config.PETAL_KEEP = 6
Config.PETAL_KEEP_FULL = 15
Config.PETAL_DRAIN = 3
-- 3.78판: 오의 · 초 오의의 여러 번 때리는 타격 (벼락 비 같은 것) 은 한 상대에게 FULL 번까지 제대로, 그 뒤로는 TAIL 배.
-- 벼락 비는 여럿에게 나눠 맞는다고 어림했는데 보스 하나만 있으면 열여섯 번이 모두 꽂혀 한 방에 끝났다. 마지막 큰 한 방은 따로 센다 (그대로 세다)
Config.ULT_REPEAT = { full = 6, tail = 0.3 }
Config.SUPER_ULT_MULT = 1.25 -- 3.24.2판: 1.6 → 1.25 (초 오의: 예전 ×2.24 → ×1.25)

-- 모든 권법이 함께 쓰는 몸놀림 기술
-- D = 대시 직후 클릭 (돌진 일격), A = 공중에서 클릭 (낙하격), C = 흘리기 직후 클릭 (반격)
Config.ACTION_MOVES = {
	D = { id = "actD", name = "돌진 일격", pose = "dash_punch", dur = 0.42, lunge = 12, hits = { hit(0.16, 6, 4.5, 8, 14, 0.45, 26) } },
	A = { id = "actA", name = "낙하격", pose = "dive_slam", dur = 0.6, dive = 85, hits = { hit(0.32, 0, 9, 9, 20, 0.6, 22, 14, true) } },
	C = { id = "actC", name = "반격", pose = "punch_r_heavy", dur = 0.42, lunge = 5, hits = { hit(0.14, 6, 4.5, 13, 40, 0.8, 34) } },
	-- J = 띄운 상대를 공중에서 잇는 연격 (나도 상대도 공중에 머문다, 세 번까지)
	J = { id = "actJ", name = "공중 연격", pose = "air_spin", dur = 0.34, hover = 30, hits = { hit(0.12, 7, 5, 6, 8, 0.6, 4, 32) } },
}
Config.ACTION_WINDOW = { D = 0.6, C = 0.8 } -- 대시·흘리기 뒤 이만큼 안에 눌러야 나간다
-- 권법마다 몸놀림 자세만 다르게
local ACTION_POSE = {
	maehwa = { D = "dash_strike", C = "spin_backfist" },
	muyeong = { D = "flying_kick", A = "dive_kick", C = "back_spin_kick", J = "roundhouse" },
	chwi = { D = "headbutt", C = "drunk_swing_r" },
	taeheo = { D = "push_palm", C = "double_palm" },
	cheonryong = { D = "push_palm", C = "double_palm" },
}
local actionCache: { [string]: any } = {}

-- 기술 하나 찾기 (서버·화면이 같은 표를 본다). slot = 1~4(연타), "H", "E", "R", "G", "D", "A", "C"
-- alt: 극 권법의 황혼 (일월극변) 동안이면 바뀐 기술을 돌려준다
function Config.move(styleId: string, slot: any, alt: boolean?, awk: boolean?): any
	local s = Config.STYLE_BY_ID[styleId]
	if not s then
		return nil
	end
	local tw = alt and s.twilight
	if type(slot) == "number" then
		return (tw and tw.combo and tw.combo[slot]) or s.combo[slot]
	elseif slot == "H" then
		return tw and tw.heavy or s.heavy
	elseif slot == "F" then
		return s.finisher
	elseif Config.ACTION_MOVES[slot] then
		local key = styleId .. slot
		if not actionCache[key] then
			local m = table.clone(Config.ACTION_MOVES[slot])
			local over = ACTION_POSE[styleId]
			if over and over[slot] then
				m.pose = over[slot]
			end
			actionCache[key] = m
		end
		return actionCache[key]
	end
	-- 3.33판: 각성 (숙련 6 이상)하면 기술이 바뀐다 (s.awaken.skills). 신의 모습 (twilight)이 있으면 그쪽이 먼저
	return tw and tw.skills[slot] or (awk and s.awaken and s.awaken.skills and s.awaken.skills[slot]) or s.skills[slot]
end

------------------------------------------------------------------------
-- 적: 모두 무기를 든다. windup = 휘두르기 전 멈칫 (보고 흘릴 수 있게)
-- unblockable = 붉게 번쩍이는 큰 공격 (막을 수 없다, 대시로 피해야 한다)
------------------------------------------------------------------------
Config.Weapons = {
	saber = { name = "도", length = 4.2, color = Color3.fromRGB(200, 205, 215), handle = Color3.fromRGB(90, 50, 30) },
	spear = { name = "창", length = 8, color = Color3.fromRGB(190, 195, 205), handle = Color3.fromRGB(120, 80, 40) },
	club = { name = "곤봉", length = 5.5, color = Color3.fromRGB(120, 80, 45), handle = Color3.fromRGB(80, 50, 30) },
	dual = { name = "쌍도", length = 3, color = Color3.fromRGB(170, 175, 190), handle = Color3.fromRGB(40, 30, 30) },
	greatsword = { name = "대도", length = 7, color = Color3.fromRGB(150, 150, 160), handle = Color3.fromRGB(60, 30, 20) },
	staff = { name = "몽둥이", length = 4.5, color = Color3.fromRGB(140, 100, 60), handle = Color3.fromRGB(100, 70, 40) },
}

Config.Enemies = {
	-- 아주 먼 곳에만 있는 강한 적
	ironguard = {
		name = "철갑 무사", weapon = "greatsword", hp = 240, posture = 200, speed = 13, aggro = 50, keep = 6, shirt = Color3.fromRGB(70, 72, 82), pants = Color3.fromRGB(40, 40, 48), scale = 1.3,
		coins = 45, xp = 30,
		moves = {
			{ id = "ig1", name = "대검 베기", pose = "w_slash", windup = 0.55, dur = 1.0, range = 8, hits = { hit(0.55, 8, 5.5, 11, 24, 0.5, 18) } },
			{ id = "ig2", name = "회전 베기", pose = "w_sweep", windup = 0.7, dur = 1.2, range = 9, hits = { hit(0.7, 0, 10, 13, 28, 0.6, 28, nil, true) } },
			{ id = "ig3", name = "분쇄", pose = "w_overhead", windup = 0.9, dur = 1.4, range = 8, unblockable = true, hits = { hit(0.9, 7, 6, 21, 45, 1.0, 35, 15, true) } },
		},
	},
	shadowblade = {
		name = "흑영 자객", weapon = "dual", hp = 150, posture = 110, speed = 22, aggro = 60, keep = 4, shirt = Color3.fromRGB(25, 20, 35), pants = Color3.fromRGB(15, 12, 22),
		coins = 40, xp = 26,
		moves = {
			{ id = "sb1", name = "그림자 연격", pose = "w_dual", windup = 0.25, dur = 1.0, range = 6, lunge = 6, hits = { hit(0.25, 6, 4, 6, 10, 0.3, 4), hit(0.42, 6, 4, 6, 10, 0.3, 4), hit(0.6, 6, 4.5, 8, 16, 0.4, 14) } },
			{ id = "sb2", name = "그림자 습격", pose = "w_thrust", windup = 0.35, dur = 0.85, range = 28, teleport = true, hits = { hit(0.35, 6, 4, 11, 20, 0.5, 15) } },
			{ id = "sb3", name = "암살", pose = "w_overhead", windup = 0.55, dur = 1.0, range = 6, unblockable = true, hits = { hit(0.55, 6, 4.5, 18, 30, 0.8, 25) } },
		},
	},
	-- 심마 대련에서만 나타난다 (마음속의 마귀)
	simma = {
		name = "심마", weapon = "dual", hp = 700, posture = 300, speed = 22, aggro = 90, keep = 4, shirt = Color3.fromRGB(35, 10, 45), pants = Color3.fromRGB(20, 5, 25), scale = 1.15,
		coins = 300, xp = 120,
		moves = {
			{ id = "sm1", name = "마영 연격", pose = "w_dual", windup = 0.25, dur = 1.1, range = 6, lunge = 6, hits = { hit(0.25, 6, 4.5, 10, 16, 0.3, 4), hit(0.45, 6, 4.5, 10, 16, 0.3, 4), hit(0.7, 6, 5, 15, 26, 0.5, 18) } },
			{ id = "sm2", name = "마영 습격", pose = "w_thrust", windup = 0.3, dur = 0.85, range = 30, teleport = true, hits = { hit(0.3, 6, 4, 17, 26, 0.5, 15) } },
			{ id = "sm3", name = "심마 참", pose = "w_sweep", windup = 0.6, dur = 1.2, range = 10, unblockable = true, hits = { hit(0.6, 0, 11, 28, 50, 0.9, 35, nil, true) } },
		},
	},
	-- 수련 목인: 테스트용 허수아비. 움직이지도 치지도 않고 맞은 피해를 초당으로 보여 준다
	dummy = {
		name = "수련 목인", dummy = true, hp = 1000000, posture = 100000, speed = 0, aggro = 0, keep = 0,
		shirt = Color3.fromRGB(150, 110, 70), pants = Color3.fromRGB(110, 80, 50), coins = 0, xp = 0, moves = {},
	},
	-- 3.9판 큰 목인: 권법 시험장의 큰 허수아비 (보스만 한 몸집)
	bigdummy = {
		name = "큰 수련 목인", dummy = true, hp = 1000000000, posture = 100000000, speed = 0, aggro = 0, keep = 0, scale = 3.2,
		shirt = Color3.fromRGB(130, 96, 62), pants = Color3.fromRGB(96, 70, 46), coins = 0, xp = 0, moves = {},
	},
	-- 3.19.6판 흘리기 사범: 권법 시험장 반격 코너. 박자를 읽기 쉽게 천천히 치지만, 맞아도 피해·경직·균형은 없다 (흘리기·막기·반격 연습).
	-- 흘리면 사범이 휘청이고 균형이 다 깎이면 무너져 반격할 틈이 난다. 붉은 공격은 막을 수 없으니 피하는 연습
	practice = {
		name = "흘리기 사범", practice = true, duel = true, weapon = "staff", hp = 1000000000, posture = 140, speed = 8, aggro = 18, keep = 5,
		shirt = Color3.fromRGB(70, 92, 120), pants = Color3.fromRGB(40, 48, 62), coins = 0, xp = 0,
		moves = {
			{ id = "pr1", name = "곧은 치기", pose = "w_slash", windup = 0.85, dur = 1.25, range = 7, hits = { hit(0.85, 7, 4.5, 1, 8, 0.3, 8) } },
			{ id = "pr2", name = "빠른 치기", pose = "w_slash2", windup = 0.55, dur = 0.95, range = 7, hits = { hit(0.55, 7, 4.5, 1, 8, 0.3, 8) } },
			{ id = "pr3", name = "찌르기", pose = "w_thrust", windup = 0.7, dur = 1.1, range = 8, hits = { hit(0.7, 8, 4, 1, 8, 0.3, 8) } },
			{ id = "pr4", name = "내려치기 (붉은 공격 · 피하세요)", pose = "w_overhead", windup = 1.1, dur = 1.5, range = 7, unblockable = true, hits = { hit(1.1, 7, 5, 1, 10, 0.4, 10) } },
		},
	},
	-- 3.19.6판 데미지 챌린지 목인: 20초 동안 준 피해를 모두 센다
	cdummy = {
		name = "데미지 챌린지 목인", dummy = true, challenge = true, hp = 1000000000000, posture = 1000000000, speed = 0, aggro = 0, keep = 0, scale = 1.8,
		shirt = Color3.fromRGB(150, 60, 50), pants = Color3.fromRGB(100, 40, 34), coins = 0, xp = 0, moves = {},
	},
	thug = {
		-- 3.9판: 처음 싸우는 적이라 훨씬 순하게 (체력 55 → 34, 피해 거의 반, 덤비는 거리 38 → 24, 휘두르기 전 틈이 길다)
		name = "무뢰배", weapon = "staff", hp = 34, posture = 36, speed = 12, aggro = 24, keep = 5, shirt = Color3.fromRGB(150, 130, 100), pants = Color3.fromRGB(80, 70, 55),
		coins = 6, xp = 5,
		moves = {
			{ id = "t1", name = "몽둥이질", pose = "w_slash", windup = 0.75, dur = 1.05, range = 6, hits = { hit(0.75, 6, 4, 3, 6, 0.3, 8) } },
			{ id = "t2", name = "내려치기", pose = "w_overhead", windup = 1.0, dur = 1.4, range = 6, unblockable = true, hits = { hit(1.0, 6, 4.5, 5, 12, 0.5, 16) } },
		},
	},
	bandit = {
		name = "산적 도객", weapon = "saber", hp = 72, posture = 60, speed = 14, aggro = 36, keep = 5, shirt = Color3.fromRGB(120, 90, 60), pants = Color3.fromRGB(60, 50, 40),
		coins = 12, xp = 8,
		moves = {
			{ id = "b1", name = "베기", pose = "w_slash", windup = 0.55, dur = 0.9, range = 6, hits = { hit(0.55, 6, 4, 5, 10, 0.35, 10) } },
			{ id = "b2", name = "연속 베기", pose = "w_slash2", windup = 0.5, dur = 1.2, range = 6, hits = { hit(0.5, 6, 4, 4, 8, 0.3, 6), hit(0.8, 6, 4, 4, 9, 0.35, 12) } },
			{ id = "b3", name = "내려찍기", pose = "w_overhead", windup = 0.85, dur = 1.3, range = 6, unblockable = true, hits = { hit(0.85, 6, 4.5, 9, 22, 0.6, 25) } },
		},
	},
	spearman = {
		name = "창병", weapon = "spear", hp = 100, posture = 80, speed = 14, aggro = 50, keep = 8, shirt = Color3.fromRGB(70, 90, 120), pants = Color3.fromRGB(40, 50, 70),
		coins = 15, xp = 10,
		moves = {
			{ id = "s1", name = "찌르기", pose = "w_thrust", windup = 0.5, dur = 0.85, range = 10, lunge = 4, hits = { hit(0.5, 10, 3, 7, 14, 0.45, 18) } },
			{ id = "s2", name = "휘두르기", pose = "w_sweep", windup = 0.55, dur = 1.0, range = 8, hits = { hit(0.55, 3, 9, 6, 14, 0.45, 14, nil, true) } },
			{ id = "s3", name = "돌진 찌르기", pose = "w_thrust", windup = 0.7, dur = 1.1, range = 14, lunge = 12, unblockable = true, hits = { hit(0.7, 10, 3.5, 12, 28, 0.7, 30) } },
		},
	},
	brute = {
		name = "곤봉 산적", weapon = "club", hp = 150, posture = 110, speed = 13, aggro = 40, keep = 6, shirt = Color3.fromRGB(110, 60, 50), pants = Color3.fromRGB(50, 35, 30), scale = 1.25,
		coins = 20, xp = 14,
		moves = {
			{ id = "c1", name = "후려치기", pose = "w_slash", windup = 0.6, dur = 1.0, range = 7, hits = { hit(0.6, 7, 5.5, 8, 20, 0.5, 22) } },
			{ id = "c2", name = "땅 내려치기", pose = "w_overhead", windup = 0.85, dur = 1.4, range = 7, unblockable = true, hits = { hit(0.85, 5, 8, 14, 35, 0.9, 30, 20, true) } },
		},
	},
	assassin = {
		name = "쌍도 자객", weapon = "dual", hp = 75, posture = 60, speed = 19, aggro = 55, keep = 4, shirt = Color3.fromRGB(30, 30, 40), pants = Color3.fromRGB(20, 20, 28),
		coins = 18, xp = 12,
		moves = {
			{ id = "a1", name = "쌍도 연격", pose = "w_dual", windup = 0.28, dur = 0.9, range = 5, lunge = 4, hits = { hit(0.28, 5, 4, 4, 7, 0.3, 4), hit(0.45, 5, 4, 4, 7, 0.3, 4), hit(0.62, 5, 4, 5, 10, 0.35, 10) } },
			{ id = "a2", name = "기습 찌르기", pose = "w_thrust", windup = 0.35, dur = 0.8, range = 9, lunge = 10, hits = { hit(0.35, 6, 3.5, 7, 12, 0.4, 12) } },
		},
	},
}

-- 보스: phase2 = 체력 절반 아래에서 빨라지고 기술이 늘어난다
Config.Bosses = {
	heukho = {
		name = "흑호 · 산적 두목", weapon = "greatsword", hp = 1100, posture = 260, speed = 15, aggro = 60, keep = 7, scale = 1.45,
		shirt = Color3.fromRGB(30, 25, 25), pants = Color3.fromRGB(70, 20, 20), coins = 400, xp = 120, respawn = 120,
		moves = {
			{ id = "h1", name = "대도 삼연참", pose = "w_slash2", windup = 0.5, dur = 1.5, range = 9, hits = { hit(0.5, 9, 5, 8, 18, 0.45, 10), hit(0.85, 9, 5, 8, 18, 0.45, 10), hit(1.2, 9, 6, 13, 26, 0.6, 30) } },
			{ id = "h2", name = "회전 베기", pose = "w_sweep", windup = 0.7, dur = 1.3, range = 10, hits = { hit(0.7, 0, 12, 11, 24, 0.5, 25, nil, true) } },
			{ id = "h3", name = "뛰어 내려찍기", pose = "w_overhead", windup = 0.9, dur = 1.5, range = 20, lunge = 16, unblockable = true, hits = { hit(0.9, 6, 9, 20, 45, 1.0, 35, 20, true) } },
		},
		phase2 = { speed = 1.25, extra = { id = "h4", name = "흑호 돌진", pose = "w_thrust", windup = 0.6, dur = 1.1, range = 24, lunge = 24, hits = { hit(0.6, 9, 5, 15, 35, 0.8, 45) } } },
	},
	hyeolrang = {
		name = "혈랑 · 자객 우두머리", weapon = "dual", hp = 850, posture = 200, speed = 21, aggro = 60, keep = 5, scale = 1.15,
		shirt = Color3.fromRGB(110, 10, 20), pants = Color3.fromRGB(25, 10, 15), coins = 450, xp = 140, respawn = 120,
		moves = {
			{ id = "r1", name = "혈랑 오연격", pose = "w_dual", windup = 0.3, dur = 1.3, range = 6, lunge = 6, hits = { hit(0.3, 6, 4.5, 4, 9, 0.3, 3), hit(0.5, 6, 4.5, 4, 9, 0.3, 3), hit(0.7, 6, 4.5, 4, 9, 0.3, 3), hit(0.9, 6, 4.5, 4, 9, 0.3, 3), hit(1.1, 6, 5, 8, 18, 0.5, 20) } },
			{ id = "r2", name = "그림자 습격", pose = "w_thrust", windup = 0.4, dur = 0.9, range = 30, teleport = true, hits = { hit(0.4, 6, 4, 10, 18, 0.5, 15) } },
			{ id = "r3", name = "혈류참", pose = "w_overhead", windup = 0.7, dur = 1.2, range = 7, unblockable = true, hits = { hit(0.7, 7, 5, 17, 35, 0.8, 30) } },
		},
		phase2 = { speed = 1.3, extra = { id = "r4", name = "혈랑 회오리", pose = "w_sweep", windup = 0.5, dur = 1.2, range = 10, hits = { hit(0.5, 0, 11, 7, 15, 0.4, 5, nil, true), hit(0.8, 0, 11, 10, 20, 0.6, 30, nil, true) } } },
	},
}

-- 먼 땅의 적: 기존 적을 바탕으로 이름·빛깔·세기만 바꾼다
local function variant(base: any, over: { [string]: any }): any
	local v = table.clone(base)
	for k, x in pairs(over) do
		v[k] = x
	end
	return v
end
local E = Config.Enemies
E.ironguard.elite = true
E.shadowblade.elite = true
E.simma.elite = true
-- 관문 수호자: 경지의 관문을 지키는 그림자 무인 (심마를 바탕으로)
E.gatekeeper = variant(E.simma, { name = "관문 수호자", shirt = Color3.fromRGB(60, 50, 30), pants = Color3.fromRGB(30, 25, 15), scale = 1.3, coins = 500, xp = 200, duel = true })
-- 2.9판: 윤회의 시련의 전생의 그림자 (지난 삶의 나)
E.samsara = variant(E.simma, { name = "전생의 그림자", shirt = Color3.fromRGB(70, 30, 90), pants = Color3.fromRGB(25, 10, 35), scale = 1.35, coins = 2000, xp = 600, duel = true })
E.iceguard = variant(E.ironguard, { name = "빙궁 무사", shirt = Color3.fromRGB(170, 210, 235), pants = Color3.fromRGB(90, 120, 150), hp = 260 })
E.snowblade = variant(E.assassin, { name = "설원 자객", shirt = Color3.fromRGB(230, 235, 245), pants = Color3.fromRGB(150, 160, 175), hp = 95 })
E.swampfang = variant(E.shadowblade, { name = "독수 자객", shirt = Color3.fromRGB(60, 90, 50), pants = Color3.fromRGB(35, 50, 30) })
E.bogbrute = variant(E.brute, { name = "늪 거한", shirt = Color3.fromRGB(80, 95, 60), pants = Color3.fromRGB(50, 55, 40), hp = 200, scale = 1.4 })
E.marauder = variant(E.bandit, { name = "마적", shirt = Color3.fromRGB(150, 90, 50), pants = Color3.fromRGB(90, 60, 40), hp = 130, speed = 17, elite = true })
E.lancer = variant(E.spearman, { name = "황야 창수", shirt = Color3.fromRGB(170, 120, 70), pants = Color3.fromRGB(100, 70, 45), hp = 140 })
E.pirate = variant(E.bandit, { name = "해적 도객", shirt = Color3.fromRGB(50, 70, 110), pants = Color3.fromRGB(40, 40, 50), hp = 120 })
E.cultist = variant(E.bandit, { name = "혈교도", shirt = Color3.fromRGB(110, 15, 25), pants = Color3.fromRGB(30, 10, 12), hp = 150, speed = 17 })
E.cultelder = variant(E.shadowblade, { name = "혈교 장로", shirt = Color3.fromRGB(60, 10, 15), pants = Color3.fromRGB(20, 5, 8), hp = 260, scale = 1.15 })
E.cultguard = variant(E.cultelder, { name = "혈교 호법", shirt = Color3.fromRGB(90, 12, 20), pants = Color3.fromRGB(30, 6, 10), hp = 280, mult = 2.4, scale = 1.25, coins = 140, xp = 60 })
-- 허공 균열 (북서쪽 끝): 사경 이후의 적. mult = 체력·피해를 겹으로 더 세게
E.riftling = variant(E.assassin, { name = "균열 마물", shirt = Color3.fromRGB(80, 50, 120), pants = Color3.fromRGB(40, 25, 60), hp = 90, mult = 4 })
-- 3.2.6판: 사경의 사냥터 (전투력 1500~2300이 비어 있었다). 균열 어귀의 야차와 혈교 본산 깊은 곳의 호법
E.riftyaksha = variant(E.riftling, { name = "균열 야차", shirt = Color3.fromRGB(110, 40, 90), pants = Color3.fromRGB(50, 20, 45), hp = 110, mult = 6, scale = 1.1 })
E.voidwalker = variant(E.shadowblade, { name = "허공 마인", shirt = Color3.fromRGB(30, 20, 60), pants = Color3.fromRGB(15, 10, 30), hp = 150, mult = 6 })
E.stonegolem = variant(E.ironguard, { name = "석상 수호자", shirt = Color3.fromRGB(130, 125, 140), pants = Color3.fromRGB(90, 85, 100), hp = 240, scale = 1.8, speed = 11, mult = 8 })
E.apostle = variant(E.cultelder, { name = "천마 사도", shirt = Color3.fromRGB(20, 10, 40), pants = Color3.fromRGB(10, 5, 20), hp = 260, mult = 10, elite = true })
-- 넓어진 강호의 바깥 세 땅 (천마 뒤): 화염산, 사왕릉, 천외봉 운해
E.flameimp = variant(E.assassin, { name = "화염 귀졸", shirt = Color3.fromRGB(210, 80, 25), pants = Color3.fromRGB(70, 20, 10), hp = 110, mult = 6 })
E.magmabrute = variant(E.brute, { name = "용암 거한", shirt = Color3.fromRGB(95, 35, 20), pants = Color3.fromRGB(45, 15, 10), hp = 260, scale = 1.7, speed = 12, mult = 8 })
E.sandwraith = variant(E.shadowblade, { name = "모래 망령", shirt = Color3.fromRGB(215, 185, 125), pants = Color3.fromRGB(150, 120, 80), hp = 170, mult = 8 })
E.tombguard = variant(E.ironguard, { name = "왕릉 수호병", shirt = Color3.fromRGB(195, 155, 60), pants = Color3.fromRGB(110, 80, 40), hp = 270, scale = 1.3, mult = 10 })
E.skyguard = variant(E.ironguard, { name = "천병", shirt = Color3.fromRGB(235, 240, 255), pants = Color3.fromRGB(170, 190, 230), hp = 300, mult = 14, elite = true })
E.starblade = variant(E.shadowblade, { name = "성검객", shirt = Color3.fromRGB(200, 215, 255), pants = Color3.fromRGB(90, 110, 170), hp = 210, mult = 13, elite = true })
-- 천상계 (세계 2)의 적: 땅의 적보다 한참 세다
E.cloudguard = variant(E.spearman, { name = "운병", shirt = Color3.fromRGB(235, 240, 250), pants = Color3.fromRGB(160, 180, 220), hp = 320, mult = 14, elite = true })
E.cranesword = variant(E.assassin, { name = "학익 검객", shirt = Color3.fromRGB(245, 245, 245), pants = Color3.fromRGB(40, 40, 50), hp = 240, mult = 14, elite = true })
E.thunderguard = variant(E.ironguard, { name = "뇌신병", shirt = Color3.fromRGB(70, 80, 140), pants = Color3.fromRGB(40, 45, 80), hp = 340, mult = 16, elite = true })
E.thunderimp = variant(E.assassin, { name = "뇌령", shirt = Color3.fromRGB(150, 170, 255), pants = Color3.fromRGB(60, 70, 140), hp = 230, mult = 16 })
E.starspirit = variant(E.shadowblade, { name = "성령", shirt = Color3.fromRGB(120, 90, 200), pants = Color3.fromRGB(40, 30, 80), hp = 260, mult = 18, elite = true })
E.starsage = variant(E.cultelder, { name = "성운 도사", shirt = Color3.fromRGB(70, 50, 140), pants = Color3.fromRGB(30, 20, 60), hp = 280, mult = 18, elite = true })
E.throneguard = variant(E.ironguard, { name = "천위병", shirt = Color3.fromRGB(250, 235, 190), pants = Color3.fromRGB(180, 150, 80), hp = 380, mult = 20, elite = true, scale = 1.3 })
E.meteorguard = variant(E.stonegolem, { name = "운석 수호수", shirt = Color3.fromRGB(90, 60, 120), pants = Color3.fromRGB(50, 30, 70), hp = 900, mult = 16, elite = true, scale = 1.8 })
E.throneblade = variant(E.shadowblade, { name = "천위 검객", shirt = Color3.fromRGB(255, 245, 220), pants = Color3.fromRGB(150, 120, 60), hp = 300, mult = 20, elite = true })
-- 1.7판: 새 섬의 적 (옥좌대보다 한 단계, 두 단계 위)
E.frostguard = variant(E.spearman, { name = "빙정 수위", shirt = Color3.fromRGB(200, 230, 255), pants = Color3.fromRGB(90, 130, 180), hp = 400, mult = 23, elite = true, scale = 1.2 })
E.icespirit = variant(E.shadowblade, { name = "얼음 정령", shirt = Color3.fromRGB(170, 230, 255), pants = Color3.fromRGB(110, 170, 220), hp = 320, mult = 23, elite = true })
E.waterspirit = variant(E.shadowblade, { name = "물보라 정령", shirt = Color3.fromRGB(140, 200, 255), pants = Color3.fromRGB(60, 110, 170), hp = 330, mult = 24, elite = true })
E.fallsguard = variant(E.spearman, { name = "폭포 수문장", shirt = Color3.fromRGB(80, 130, 110), pants = Color3.fromRGB(40, 70, 60), hp = 410, mult = 24, elite = true, scale = 1.2 })
E.craneguard = variant(E.spearman, { name = "학익 위사", shirt = Color3.fromRGB(250, 250, 250), pants = Color3.fromRGB(30, 30, 40), hp = 450, mult = 28, elite = true, scale = 1.2 })
E.cranemaster = variant(E.assassin, { name = "청학 검선", shirt = Color3.fromRGB(240, 245, 240), pants = Color3.fromRGB(60, 120, 100), hp = 360, mult = 28, elite = true })
E.phoenixguard = variant(E.ironguard, { name = "봉황 무사", shirt = Color3.fromRGB(220, 70, 40), pants = Color3.fromRGB(120, 40, 20), hp = 440, mult = 27, elite = true, scale = 1.3 })
-- 2.7판: 천상의 새 세 섬 (청학봉과 같거나 조금 위)
E.jukgeom = variant(E.assassin, { name = "죽림 검객", shirt = Color3.fromRGB(110, 150, 90), pants = Color3.fromRGB(50, 70, 40), hp = 380, mult = 30, elite = true })
E.jukseon = variant(E.cultelder, { name = "죽림 선인", shirt = Color3.fromRGB(200, 215, 170), pants = Color3.fromRGB(80, 100, 60), hp = 420, mult = 30, elite = true, scale = 1.1 })
E.moonspirit = variant(E.shadowblade, { name = "월광 정령", shirt = Color3.fromRGB(220, 230, 255), pants = Color3.fromRGB(140, 150, 200), hp = 380, mult = 31, elite = true })
E.lakeguard = variant(E.spearman, { name = "호수 수호병", shirt = Color3.fromRGB(70, 90, 130), pants = Color3.fromRGB(30, 40, 70), hp = 480, mult = 31, elite = true, scale = 1.2 })
E.goldmonk = variant(E.brute, { name = "금운 무승", shirt = Color3.fromRGB(230, 170, 60), pants = Color3.fromRGB(140, 80, 30), hp = 520, mult = 34, elite = true, scale = 1.2 })
E.guardlion = variant(E.brute, { name = "사자 수호수", shirt = Color3.fromRGB(220, 180, 90), pants = Color3.fromRGB(170, 120, 50), hp = 640, mult = 34, elite = true, scale = 1.5, weapon = "none" })
-- 1.8판: 세상 끝 네 땅의 적
E.mapleblade = variant(E.shadowblade, { name = "단풍 검객", shirt = Color3.fromRGB(210, 90, 40), pants = Color3.fromRGB(90, 40, 25), hp = 230, mult = 14 })
E.maplemonk = variant(E.brute, { name = "낙엽 승병", shirt = Color3.fromRGB(180, 120, 50), pants = Color3.fromRGB(80, 55, 30), hp = 300, scale = 1.4, mult = 14, elite = true })
E.karstsprite = variant(E.assassin, { name = "석림 정령", shirt = Color3.fromRGB(170, 170, 160), pants = Color3.fromRGB(110, 110, 100), hp = 220, mult = 15 })
E.stonewarden = variant(E.stonegolem, { name = "석림 수호석", shirt = Color3.fromRGB(150, 150, 140), pants = Color3.fromRGB(100, 100, 95), hp = 420, scale = 2, mult = 15, elite = true })
E.sporeimp = variant(E.assassin, { name = "포자 귀졸", shirt = Color3.fromRGB(150, 90, 200), pants = Color3.fromRGB(70, 40, 90), hp = 230, mult = 16 })
E.shroombrute = variant(E.brute, { name = "버섯 거한", shirt = Color3.fromRGB(190, 60, 60), pants = Color3.fromRGB(240, 230, 210), hp = 360, scale = 1.8, speed = 12, mult = 16, elite = true })
E.teaguard = variant(E.spearman, { name = "차밭 지기", shirt = Color3.fromRGB(110, 160, 90), pants = Color3.fromRGB(60, 80, 50), hp = 250, mult = 17 })
E.teasage = variant(E.cultelder, { name = "운무 다인", shirt = Color3.fromRGB(220, 235, 210), pants = Color3.fromRGB(90, 120, 80), hp = 280, mult = 17, elite = true })
E.flamesage = variant(E.cultelder, { name = "불새 술사", shirt = Color3.fromRGB(255, 150, 60), pants = Color3.fromRGB(150, 60, 20), hp = 340, mult = 27, elite = true })
local B = Config.Bosses
B.bingma = variant(B.heukho, { name = "빙마 · 설산의 주인", shirt = Color3.fromRGB(200, 230, 255), pants = Color3.fromRGB(80, 110, 150), hp = 1600, posture = 320, scale = 1.6, coins = 900, xp = 300 })
B.hyeolma = variant(B.hyeolrang, { name = "혈마 · 혈교의 주인", shirt = Color3.fromRGB(150, 0, 20), pants = Color3.fromRGB(20, 0, 5), hp = 2400, posture = 420, scale = 1.5, speed = 23, coins = 3000, xp = 800, respawn = 300 })
B.cheonma = variant(B.hyeolrang, { name = "천마 · 마교의 교주", shirt = Color3.fromRGB(25, 10, 50), pants = Color3.fromRGB(10, 0, 20), hp = 2400, posture = 520, scale = 1.75, speed = 24, coins = 12000, xp = 2000, respawn = 300, mult = 6 })
B.yeomje = variant(B.heukho, { name = "염제 · 화염산의 주인", shirt = Color3.fromRGB(235, 95, 25), pants = Color3.fromRGB(80, 20, 10), hp = 2600, posture = 560, scale = 1.7, coins = 20000, xp = 3000, respawn = 300, mult = 8 })
B.sawang = variant(B.hyeolrang, { name = "사왕 · 모래 왕릉의 주인", shirt = Color3.fromRGB(215, 175, 70), pants = Color3.fromRGB(90, 60, 30), hp = 2600, posture = 560, scale = 1.6, speed = 22, coins = 24000, xp = 3500, respawn = 300, mult = 10 })
B.cheonmun = variant(B.heukho, { name = "천문장 · 하늘 문지기", shirt = Color3.fromRGB(240, 245, 255), pants = Color3.fromRGB(120, 150, 210), hp = 3000, posture = 700, scale = 1.8, coins = 40000, xp = 6000, respawn = 300, mult = 16 })
-- 큰 보스: 몸이 크고(팔도 길다) 체력이 많고 세 단계 패턴을 쓴다 (체력 2/3·1/3에서 다음 단계)
local function boss(id: string, over: { [string]: any })
	local b = B[id]
	for k, v in pairs(over) do
		b[k] = v
	end
end
local P = function(kind: string, name: string, phase: number, opt: { [string]: any })
	local t = { kind = kind, name = name, phase = phase }
	for k, v in pairs(opt) do
		t[k] = v
	end
	return t
end
boss("heukho", { hp = 2200, scale = 2.4, reach = 1.5, patterns = {
	P("quake", "흑호 지진", 1, { radius = 16, warn = 1.1, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 21, 40, 0.9, 40, 18) }),
	P("leap", "호랑이 도약", 1, { radius = 13, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 25, 50, 1.0, 35, 15) }),
	P("charge", "흑호 돌진", 2, { length = 46, width = 9, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 21, 40, 0.8, 50) }),
	P("summon", "부하들아!", 2, { enemy = "bandit", count = 3, max = 5, warn = 0.9, cd = 14, pose = "w_overhead" }),
	P("donut", "대도 회오리", 3, { inner = 7, outer = 24, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 28, 50, 1.0, 45) }),
} })
boss("hyeolrang", { hp = 2400, scale = 2.0, reach = 1.4, patterns = {
	P("charge", "혈랑 질주", 1, { length = 40, width = 7, warn = 0.75, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 15, 28, 0.6, 30) }),
	P("rain", "핏빛 비", 1, { count = 4, radius = 7, spread = 16, warn = 1.0, cd = 8, pose = "w_dual", fx = "blood", color = Color3.fromRGB(220, 30, 45), hit = hit(0, 0, 0, 18, 30, 0.7, 20) }),
	P("summon", "그림자 무리", 2, { enemy = "assassin", count = 3, max = 6, warn = 0.8, cd = 13, pose = "w_dual" }),
	P("quake", "혈류 폭발", 3, { radius = 15, warn = 0.9, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 21, 36, 0.8, 40) }),
} })
boss("bingma", { hp = 4600, scale = 2.8, reach = 1.6, patterns = {
	P("rain", "얼음 창비", 1, { count = 6, radius = 7, spread = 20, warn = 1.1, cd = 8, pose = "w_overhead", fx = "ice", color = Color3.fromRGB(150, 210, 255), hit = hit(0, 0, 0, 22, 40, 1.2, 20) }),
	P("quake", "빙결 진동", 1, { radius = 18, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 24, 50, 1.4, 30) }),
	P("donut", "설풍 고리", 2, { inner = 8, outer = 28, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 28, 50, 1.2, 40) }),
	P("leap", "빙산 낙하", 2, { radius = 15, warn = 1.2, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 31, 60, 1.2, 40, 20) }),
	P("summon", "설원의 자객들", 3, { enemy = "snowblade", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
} })
boss("hyeolma", { hp = 6200, scale = 2.6, reach = 1.6, patterns = {
	P("donut", "혈해 고리", 1, { inner = 8, outer = 26, warn = 1.1, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 28, 50, 1.0, 40) }),
	P("rain", "혈우", 1, { count = 6, radius = 7, spread = 20, warn = 1.0, cd = 8, pose = "w_dual", fx = "blood", color = Color3.fromRGB(220, 30, 45), hit = hit(0, 0, 0, 21, 36, 0.8, 20) }),
	P("charge", "혈마 돌진", 2, { length = 50, width = 9, warn = 0.8, cd = 7, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 24, 40, 0.8, 50) }),
	P("summon", "혈교도들아!", 2, { enemy = "cultist", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
	P("quake", "혈마 강림", 3, { radius = 22, warn = 1.3, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 38, 80, 1.4, 60, 20) }),
} })
boss("cheonma", { hp = 4600, scale = 3.2, reach = 1.8, patterns = {
	P("rain", "천마 낙성", 1, { count = 7, radius = 8, spread = 24, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(170, 110, 255), hit = hit(0, 0, 0, 24, 40, 0.8, 20) }),
	P("donut", "허공 고리", 1, { inner = 9, outer = 30, warn = 1.1, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 31, 60, 1.0, 45) }),
	P("leap", "하늘 짓밟기", 1, { radius = 16, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 35, 70, 1.2, 45, 20) }),
	P("charge", "천마 돌격", 2, { length = 56, width = 10, warn = 0.75, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 28, 50, 0.9, 60) }),
	P("summon", "허공의 마인들", 2, { enemy = "voidwalker", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
	P("quake", "천마멸세", 3, { radius = 26, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 49, 100, 1.5, 70, 25) }),
} })

boss("yeomje", { hp = 5500, scale = 3.0, reach = 1.7, patterns = {
	P("rain", "화산탄", 1, { count = 7, radius = 8, spread = 24, warn = 1.0, cd = 7, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 120, 30), hit = hit(0, 0, 0, 25, 40, 0.8, 25) }),
	P("donut", "불꽃 고리", 1, { inner = 9, outer = 28, warn = 1.1, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 31, 55, 1.0, 45) }),
	P("charge", "용암 돌진", 2, { length = 52, width = 10, warn = 0.8, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 28, 50, 0.9, 55) }),
	P("summon", "불의 귀졸들", 2, { enemy = "flameimp", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
	P("quake", "화산 폭발", 3, { radius = 24, warn = 1.3, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 46, 90, 1.4, 60, 22) }),
} })
boss("sawang", { hp = 5800, scale = 2.8, reach = 1.6, patterns = {
	P("charge", "모래 질주", 1, { length = 46, width = 8, warn = 0.75, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 24, 40, 0.8, 40) }),
	P("rain", "모래 창", 1, { count = 6, radius = 7, spread = 22, warn = 1.0, cd = 8, pose = "w_dual", fx = "sand", color = Color3.fromRGB(230, 195, 120), hit = hit(0, 0, 0, 24, 40, 0.8, 20, 14) }),
	P("donut", "모래 회오리", 2, { inner = 8, outer = 26, warn = 1.1, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 31, 55, 1.0, 45) }),
	P("summon", "무덤의 망령들", 2, { enemy = "sandwraith", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
	P("leap", "왕의 낙하", 3, { radius = 18, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 42, 80, 1.3, 50, 20) }),
} })
boss("cheonmun", { hp = 6700, scale = 3.4, reach = 1.9, patterns = {
	P("rain", "천벌", 1, { count = 8, radius = 8, spread = 26, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(200, 225, 255), hit = hit(0, 0, 0, 28, 46, 0.8, 25) }),
	P("leap", "하늘 문 내려닫기", 1, { radius = 18, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 42, 80, 1.2, 50, 20) }),
	P("donut", "천문 고리", 2, { inner = 10, outer = 32, warn = 1.1, cd = 7, pose = "w_sweep", hit = hit(0, 0, 0, 35, 66, 1.0, 50) }),
	P("summon", "천병들아!", 2, { enemy = "skyguard", count = 2, max = 4, warn = 0.9, cd = 15, pose = "w_overhead" }),
	P("charge", "천문 돌파", 3, { length = 60, width = 11, warn = 0.75, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 32, 60, 1.0, 60) }),
	P("quake", "하늘이 무너진다", 3, { radius = 28, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 56, 110, 1.5, 70, 25) }),
} })

-- 초월의 시련: 천앵선이 직접, 보스처럼 세 단계로 싸운다 (벚꽃비 → 화륜 → 만개)
for _, st in ipairs(Config.Styles) do
	if st.id == "chomaehwa" then
		local pink = Color3.fromRGB(255, 150, 200)
		st.trialIntro = { title = "초월의 시련", text = "매화를 넘어서겠다고? 그럼 꽃이 지는 모습을 끝까지 보아라. 세 번 피고 세 번 질 때까지 서 있다면 이 부채를 넘겨주지." }
		st.trialBoss = { hp = 3600, posture = 760, scale = 1.6, reach = 1.4, speed = 24, patterns = {
			P("rain", "벚꽃비", 1, { count = 7, radius = 7, spread = 22, warn = 0.9, cd = 6, pose = "fan_dance", fx = "star", color = pink, hit = hit(0, 0, 0, 22, 36, 0.7, 20) }),
			P("donut", "화륜", 1, { inner = 7, outer = 24, warn = 1.0, cd = 8, pose = "fan_twirl", hit = hit(0, 0, 0, 28, 50, 0.9, 40) }),
			P("charge", "앵선돌진", 2, { length = 52, width = 8, warn = 0.7, cd = 6, times = 3, pose = "fan_dash", hit = hit(0, 0, 0, 25, 44, 0.8, 50) }),
			P("rain", "낙화난무", 2, { count = 10, radius = 6, spread = 26, warn = 0.8, cd = 6, pose = "fan_dance", fx = "star", color = Color3.fromRGB(255, 235, 245), hit = hit(0, 0, 0, 20, 34, 0.7, 20) }),
			P("leap", "천앵낙하", 3, { radius = 18, warn = 0.9, cd = 7, pose = "ult_sakura", hit = hit(0, 0, 0, 36, 72, 1.1, 45, 20) }),
			P("quake", "만개", 3, { radius = 27, warn = 1.3, cd = 9, pose = "ult_sever", hit = hit(0, 0, 0, 52, 104, 1.4, 60, 24) }),
		} }
	end
end

-- 3.1판 극의 시련: 황혼권존이 직접 (해의 비 → 달의 고리 → 일식). 일월신권의 권존보다 훨씬 세다
for _, st in ipairs(Config.Styles) do
	if st.id == "geukilwol" then
		local sun, moon = Color3.fromRGB(255, 170, 60), Color3.fromRGB(190, 210, 255)
		st.trialIntro = { title = "극의 시련", text = "세 번을 죽고 세 번을 살았구나. 그래도 아직 부족하다. 내 황혼을 끝까지 버텨 보아라. 해가 지고 달이 뜨는 그 사이에 서 있을 수 있다면, 극을 넘겨주마." }
		st.trialBoss = { hp = 5200, posture = 900, scale = 1.7, reach = 1.5, speed = 26, patterns = {
			P("rain", "해의 비", 1, { count = 9, radius = 8, spread = 26, warn = 0.9, cd = 6, pose = "sun_call", fx = "star", color = sun, hit = hit(0, 0, 0, 28, 44, 0.8, 22) }),
			P("donut", "달의 고리", 1, { inner = 8, outer = 28, warn = 1.0, cd = 7, pose = "moon_seal", hit = hit(0, 0, 0, 34, 58, 0.9, 40) }),
			P("charge", "일월환보", 2, { length = 56, width = 9, warn = 0.65, cd = 6, times = 3, pose = "sun_wheel", hit = hit(0, 0, 0, 31, 52, 0.9, 50) }),
			P("rain", "월광우", 2, { count = 12, radius = 6, spread = 28, warn = 0.8, cd = 6, pose = "moon_throw", fx = "star", color = moon, hit = hit(0, 0, 0, 24, 40, 0.7, 20) }),
			P("leap", "대일낙하", 3, { radius = 20, warn = 0.9, cd = 7, pose = "eclipse_push", hit = hit(0, 0, 0, 45, 84, 1.2, 50, 22) }),
			P("quake", "황혼", 3, { radius = 30, warn = 1.2, cd = 8, pose = "ult_eclipse", hit = hit(0, 0, 0, 63, 120, 1.5, 60, 26) }),
		} }
	end
end

-- 초월의 시련: 만취선이 직접 (술비 → 굴렁쇠 → 만취)
for _, st in ipairs(Config.Styles) do
	if st.id == "chochwi" then
		local green = Color3.fromRGB(90, 220, 120)
		st.trialIntro = { title = "초월의 시련", text = "술에 취한 듯 보여도 내 발은 한 번도 헛디딘 적이 없다. 이 비틀거림을 끝까지 버텨 내면, 이 병을 넘겨주마." }
		st.trialBoss = { hp = 3600, posture = 760, scale = 1.6, reach = 1.4, speed = 24, patterns = {
			P("rain", "술비", 1, { count = 7, radius = 7, spread = 22, warn = 0.9, cd = 6, pose = "soju_throw", fx = "fire", color = green, hit = hit(0, 0, 0, 22, 36, 0.7, 20) }),
			P("donut", "취선 회오리", 1, { inner = 7, outer = 24, warn = 1.0, cd = 8, pose = "soju_fallkick", hit = hit(0, 0, 0, 28, 50, 0.9, 40) }),
			P("charge", "굴렁쇠", 2, { length = 52, width = 8, warn = 0.7, cd = 6, times = 3, pose = "drunk_roll", hit = hit(0, 0, 0, 25, 44, 0.8, 50) }),
			P("rain", "취화", 2, { count = 10, radius = 6, spread = 26, warn = 0.8, cd = 6, pose = "soju_spray", fx = "fire", color = Color3.fromRGB(180, 255, 200), hit = hit(0, 0, 0, 20, 34, 0.7, 20) }),
			P("leap", "술병 내려찍기", 3, { radius = 18, warn = 0.9, cd = 7, pose = "soju_smash", hit = hit(0, 0, 0, 36, 72, 1.1, 45, 20) }),
			P("quake", "만취", 3, { radius = 27, warn = 1.3, cd = 9, pose = "soju_rolls", hit = hit(0, 0, 0, 52, 104, 1.4, 60, 24) }),
		} }
	end
end

-- 1.9판 초월의 시련: 혈월선이 직접 (핏빛 비 → 낫 돌진 → 혈월)
for _, st in ipairs(Config.Styles) do
	if st.id == "chohyeolma" then
		local red = Color3.fromRGB(230, 30, 45)
		st.trialIntro = { title = "초월의 시련", text = "혈마의 손을 쥐었다고? 그 손톱은 아직 짧다. 내 낫 앞에서 끝까지 서 있어 보아라. 그러면 이 낫을 넘겨주마." }
		st.trialBoss = { hp = 3800, posture = 780, scale = 1.6, reach = 1.6, speed = 24, patterns = {
			P("rain", "핏빛 초승달", 1, { count = 7, radius = 7, spread = 22, warn = 0.9, cd = 6, pose = "reap_hook", fx = "fire", color = red, hit = hit(0, 0, 0, 22, 36, 0.7, 20) }),
			P("donut", "혈륜", 1, { inner = 7, outer = 25, warn = 1.0, cd = 8, pose = "reap_spin", hit = hit(0, 0, 0, 29, 52, 0.9, 40) }),
			P("charge", "혈겸 돌진", 2, { length = 54, width = 9, warn = 0.7, cd = 6, times = 3, pose = "reap_wave", hit = hit(0, 0, 0, 27, 46, 0.8, 50) }),
			P("rain", "피의 비", 2, { count = 10, radius = 6, spread = 26, warn = 0.8, cd = 6, pose = "ult_reap", fx = "fire", color = Color3.fromRGB(255, 120, 120), hit = hit(0, 0, 0, 20, 34, 0.7, 20) }),
			P("leap", "참수", 3, { radius = 18, warn = 0.9, cd = 7, pose = "reap_leap", hit = hit(0, 0, 0, 38, 74, 1.1, 45, 20) }),
			P("quake", "혈월", 3, { radius = 28, warn = 1.3, cd = 9, pose = "reap_moon", hit = hit(0, 0, 0, 53, 106, 1.4, 60, 24) }),
		} }
	end
end

-- 2.4판 만목신권의 시련: 목선이 직접 (가시 비 → 뿌리 고리 → 숲의 분노)
for _, st in ipairs(Config.Styles) do
	if st.id == "manmok" then
		local green = Color3.fromRGB(120, 220, 110)
		st.trialIntro = { title = "목선의 시련", text = "내 대숲의 창과 잎을 다 받아 내고도 서 있으면 나무의 주먹을 가르쳐 주마." }
		st.trialBoss = { hp = 3400, posture = 760, scale = 1.5, reach = 1.4, speed = 22, patterns = {
			P("rain", "죽창 비", 1, { count = 9, radius = 6, spread = 24, warn = 0.9, cd = 6, pose = "point_sky", fx = "star", color = green, hit = hit(0, 0, 0, 21, 34, 0.8, 16) }),
			P("donut", "대숲 고리", 1, { inner = 8, outer = 24, warn = 1.0, cd = 8, pose = "grav_hammer", hit = hit(0, 0, 0, 28, 50, 1.0, 30) }),
			P("leap", "고목 내리치기", 2, { radius = 16, warn = 1.0, cd = 7, pose = "grav_hammer", hit = hit(0, 0, 0, 35, 70, 1.1, 40, 18) }),
			P("rain", "은행잎 폭풍", 2, { count = 12, radius = 6, spread = 28, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = Color3.fromRGB(255, 240, 150), hit = hit(0, 0, 0, 18, 30, 0.7, 14) }),
			P("quake", "숲의 분노", 3, { radius = 28, warn = 1.3, cd = 9, pose = "ult_origin", hit = hit(0, 0, 0, 52, 100, 1.4, 50, 24) }),
		} }
	end
end

-- 2.0판 초월의 시련: 뇌천선이 직접 (벼락 비 → 뇌광 돌진 → 구천뇌정)
for _, st in ipairs(Config.Styles) do
	if st.id == "chochanghae" then
		local sea = Color3.fromRGB(90, 200, 240)
		st.trialIntro = { title = "초월의 시련", text = "내 바다 한가운데서 끝까지 숨이 붙어 있으면 고래의 노래를 가르쳐 주마." }
		st.trialBoss = { hp = 3800, posture = 780, scale = 1.6, reach = 1.5, speed = 24, patterns = {
			P("rain", "물방울 비", 1, { count = 9, radius = 6, spread = 24, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = sea, hit = hit(0, 0, 0, 21, 34, 0.8, 18) }),
			P("donut", "소용돌이 고리", 1, { inner = 7, outer = 25, warn = 1.0, cd = 8, pose = "wall_raise", hit = hit(0, 0, 0, 28, 50, 0.9, 40) }),
			P("charge", "파도타기", 2, { length = 54, width = 9, warn = 0.6, cd = 6, times = 3, pose = "surf_dash", hit = hit(0, 0, 0, 25, 44, 0.8, 50) }),
			P("rain", "해일 비", 2, { count = 12, radius = 6, spread = 27, warn = 0.7, cd = 6, pose = "point_sky", fx = "star", color = Color3.fromRGB(215, 250, 255), hit = hit(0, 0, 0, 20, 32, 0.7, 20) }),
			P("leap", "거경격", 3, { radius = 18, warn = 0.9, cd = 7, pose = "billow_strike", hit = hit(0, 0, 0, 38, 74, 1.1, 45, 20) }),
			P("quake", "고경승천", 3, { radius = 28, warn = 1.3, cd = 9, pose = "ult_tsunami", hit = hit(0, 0, 0, 53, 106, 1.4, 60, 24) }),
		} }
	end
	if st.id == "gongbaek" then
		local red = Color3.fromRGB(230, 40, 60)
		st.trialIntro = { title = "???", text = "..." }
		st.trialBoss = { hp = 3700, posture = 780, scale = 1.5, reach = 1.5, speed = 26, patterns = {
			P("rain", "빈칸 비", 1, { count = 10, radius = 6, spread = 24, warn = 0.7, cd = 6, pose = "point_sky", fx = "star", color = Color3.fromRGB(20, 20, 24), hit = hit(0, 0, 0, 21, 34, 0.8, 16) }),
			P("donut", "격자 고리", 1, { inner = 7, outer = 24, warn = 0.9, cd = 8, pose = "void_circle", hit = hit(0, 0, 0, 28, 50, 0.9, 30) }),
			P("charge", "끊김", 2, { length = 52, width = 8, warn = 0.5, cd = 5, times = 4, pose = "void_sink", hit = hit(0, 0, 0, 24, 42, 0.8, 30) }),
			P("rain", "ERROR", 2, { count = 8, radius = 8, spread = 26, warn = 0.8, cd = 7, pose = "point_sky", fx = "star", color = red, hit = hit(0, 0, 0, 25, 40, 0.8, 20) }),
			P("quake", "존재소거", 3, { radius = 28, warn = 1.2, cd = 9, pose = "ult_void", hit = hit(0, 0, 0, 53, 106, 1.4, 50, 24) }),
		} }
	end
	if st.id == "geuknull" then
		local red = Color3.fromRGB(230, 40, 60)
		st.trialIntro = { title = "격자의 시련", text = "빈칸을 지우는 법은 알겠지. 그럼 빈칸에 좌표를 긋는 법은? 내 격자 안에서 끝까지 서 있어 봐라. 무너지는 돌을 건너온 다리라면, 버틸 수 있을 거다." }
		st.trialBoss = { hp = 5600, posture = 980, scale = 1.7, reach = 1.6, speed = 28, patterns = {
			P("rain", "좌표 낙하", 1, { count = 11, radius = 7, spread = 28, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = Color3.fromRGB(240, 240, 245), hit = hit(0, 0, 0, 28, 46, 0.8, 18) }),
			P("donut", "격자 고리", 1, { inner = 8, outer = 30, warn = 0.9, cd = 7, pose = "void_circle", hit = hit(0, 0, 0, 35, 60, 0.9, 34) }),
			P("charge", "좌표 도약", 2, { length = 60, width = 9, warn = 0.5, cd = 5, times = 4, pose = "void_sink", hit = hit(0, 0, 0, 31, 52, 0.9, 34) }),
			P("rain", "ERROR", 2, { count = 10, radius = 8, spread = 30, warn = 0.7, cd = 6, pose = "point_sky", fx = "star", color = red, hit = hit(0, 0, 0, 31, 50, 0.8, 22) }),
			P("quake", "공간 삭제", 3, { radius = 32, warn = 1.2, cd = 8, pose = "ult_void", hit = hit(0, 0, 0, 63, 124, 1.5, 60, 26) }),
		} }
	end
	if st.id == "geukspeed" then
		local gold, cyan = Color3.fromRGB(255, 215, 110), Color3.fromRGB(120, 225, 255)
		st.trialIntro = { title = "속도의 시련", text = "저승길은 급할수록 멀다 했다. 나는 그 길을 누구보다 빨리 걸었다. 내 빠르기를 눈으로 따라잡거든, 그 걸음을 가르쳐 주마." }
		st.trialBoss = { hp = 5400, posture = 940, scale = 1.7, reach = 1.6, speed = 34, patterns = {
			P("charge", "섬전", 1, { length = 58, width = 8, warn = 0.45, cd = 5, times = 4, pose = "void_sink", hit = hit(0, 0, 0, 27, 44, 0.8, 28) }),
			P("rain", "광침비", 1, { count = 11, radius = 7, spread = 28, warn = 0.7, cd = 6, pose = "point_sky", fx = "star", color = cyan, hit = hit(0, 0, 0, 28, 44, 0.8, 18) }),
			P("donut", "음속 고리", 1, { inner = 8, outer = 28, warn = 0.85, cd = 7, pose = "void_circle", hit = hit(0, 0, 0, 33, 56, 0.9, 32) }),
			P("charge", "잔상 돌격", 2, { length = 64, width = 9, warn = 0.4, cd = 4, times = 5, pose = "void_sink", hit = hit(0, 0, 0, 30, 50, 0.9, 34) }),
			P("rain", "초가속", 2, { count = 12, radius = 8, spread = 30, warn = 0.6, cd = 6, pose = "point_sky", fx = "star", color = gold, hit = hit(0, 0, 0, 31, 50, 0.8, 22) }),
			P("quake", "광속 일섬", 3, { radius = 30, warn = 1.0, cd = 8, pose = "ult_void", hit = hit(0, 0, 0, 60, 118, 1.5, 60, 26) }),
		} }
	end
	if st.id == "hojeop" then
		local pink = Color3.fromRGB(255, 180, 220)
		st.trialIntro = { title = "꿈의 시련", text = "꿈속에서도 정신을 붙들어야 한다. 내 꿈길 끝까지 정신을 놓지 않거든, 그 걸음을 가르쳐 주마. 꿈에서 입은 상처도 아프다." }
		st.trialBoss = { hp = 3600, posture = 760, scale = 1.5, reach = 1.4, speed = 22, patterns = {
			P("rain", "잠의 별비", 1, { count = 10, radius = 6, spread = 24, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = pink, hit = hit(0, 0, 0, 20, 32, 0.8, 16) }),
			P("donut", "꿈문 고리", 1, { inner = 7, outer = 24, warn = 1.0, cd = 8, pose = "circle_palm", hit = hit(0, 0, 0, 28, 48, 0.9, 30) }),
			P("charge", "몽유 돌진", 2, { length = 50, width = 8, warn = 0.6, cd = 6, times = 3, pose = "dash_strike", hit = hit(0, 0, 0, 24, 42, 0.8, 40) }),
			P("rain", "달 조각", 2, { count = 7, radius = 8, spread = 26, warn = 0.9, cd = 7, pose = "point_sky", fx = "star", color = Color3.fromRGB(180, 220, 255), hit = hit(0, 0, 0, 24, 38, 0.8, 20) }),
			P("quake", "월하몽", 3, { radius = 28, warn = 1.3, cd = 9, pose = "ult_bloom", hit = hit(0, 0, 0, 52, 100, 1.4, 50, 24) }),
		} }
	end
	if st.id == "chosengha" then
		local star = Color3.fromRGB(255, 226, 120)
		st.trialIntro = { title = "초월의 시련", text = "내 별 돔 아래서 끝까지 버티면 이 지팡이 끝의 별을 네게 걸어 주마." }
		st.trialBoss = { hp = 3800, posture = 780, scale = 1.6, reach = 1.5, speed = 24, patterns = {
			P("rain", "별똥비", 1, { count = 9, radius = 6, spread = 24, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = star, hit = hit(0, 0, 0, 21, 34, 0.8, 18) }),
			P("donut", "성좌 고리", 1, { inner = 7, outer = 25, warn = 1.0, cd = 8, pose = "staff_sigil", hit = hit(0, 0, 0, 28, 50, 0.9, 40) }),
			P("charge", "유성장", 2, { length = 52, width = 8, warn = 0.6, cd = 6, times = 3, pose = "staff_thrust", hit = hit(0, 0, 0, 25, 44, 0.8, 50) }),
			P("rain", "메테오", 2, { count = 6, radius = 9, spread = 26, warn = 0.9, cd = 7, pose = "point_sky", fx = "star", color = Color3.fromRGB(150, 120, 255), hit = hit(0, 0, 0, 25, 40, 0.8, 24) }),
			P("leap", "낙성추", 3, { radius = 18, warn = 0.9, cd = 7, pose = "staff_slam", hit = hit(0, 0, 0, 38, 74, 1.1, 45, 20) }),
			P("quake", "성천궁", 3, { radius = 28, warn = 1.3, cd = 9, pose = "staff_dome", hit = hit(0, 0, 0, 53, 106, 1.4, 60, 24) }),
		} }
	end
	if st.id == "chobyeok" then
		local violet = Color3.fromRGB(170, 130, 255)
		st.trialIntro = { title = "초월의 시련", text = "내 벼락을 세 번 맞고도 서 있으면 이 토시를 네 팔에 채워 주마." }
		st.trialBoss = { hp = 3800, posture = 780, scale = 1.6, reach = 1.5, speed = 26, patterns = {
			P("rain", "벼락 비", 1, { count = 8, radius = 6, spread = 24, warn = 0.8, cd = 6, pose = "point_sky", fx = "star", color = violet, hit = hit(0, 0, 0, 22, 36, 0.8, 20) }),
			P("donut", "뇌전 고리", 1, { inner = 7, outer = 25, warn = 1.0, cd = 8, pose = "thunder_hammer", hit = hit(0, 0, 0, 29, 52, 0.9, 40) }),
			P("charge", "뇌광 돌진", 2, { length = 56, width = 8, warn = 0.6, cd = 6, times = 3, pose = "lightning_dash", hit = hit(0, 0, 0, 27, 46, 0.8, 50) }),
			P("rain", "천뢰", 2, { count = 11, radius = 6, spread = 26, warn = 0.7, cd = 6, pose = "point_sky", fx = "star", color = Color3.fromRGB(255, 245, 170), hit = hit(0, 0, 0, 20, 34, 0.7, 20) }),
			P("leap", "벽력천추", 3, { radius = 18, warn = 0.9, cd = 7, pose = "thunder_hammer", hit = hit(0, 0, 0, 38, 74, 1.1, 45, 20) }),
			P("quake", "구천뇌정", 3, { radius = 28, warn = 1.3, cd = 9, pose = "ult_thunder", hit = hit(0, 0, 0, 53, 106, 1.4, 60, 24) }),
		} }
	end
end

-- 일월의 시련: 권존이 분신 없이 직접, 보스처럼 세 단계로 싸운다 (한낮 → 밤 → 새벽)
for _, st in ipairs(Config.Styles) do
	if st.id == "ilwol" then
		st.trialBoss = { hp = 3200, posture = 720, scale = 1.9, reach = 1.5, speed = 21, patterns = {
			P("rain", "대일낙하", 1, { count = 6, radius = 8, spread = 22, warn = 1.0, cd = 7, pose = "sun_call", fx = "fire", color = Color3.fromRGB(255, 185, 60), hit = hit(0, 0, 0, 24, 40, 0.8, 20) }),
			P("donut", "만월 고리", 1, { inner = 8, outer = 26, warn = 1.1, cd = 8, pose = "moon_throw", hit = hit(0, 0, 0, 28, 50, 0.9, 40) }),
			P("charge", "월광 돌진", 2, { length = 50, width = 9, warn = 0.8, cd = 7, times = 3, pose = "moon_seal", hit = hit(0, 0, 0, 25, 44, 0.8, 50) }),
			P("rain", "월하 낙성", 2, { count = 8, radius = 7, spread = 24, warn = 0.9, cd = 7, pose = "sun_call", fx = "star", color = Color3.fromRGB(205, 220, 255), hit = hit(0, 0, 0, 21, 36, 0.7, 20) }),
			P("leap", "일륜 낙하", 3, { radius = 17, warn = 1.0, cd = 7, pose = "sun_wheel", hit = hit(0, 0, 0, 35, 70, 1.1, 45, 20) }),
			P("quake", "일식", 3, { radius = 26, warn = 1.4, cd = 9, pose = "ult_eclipse", hit = hit(0, 0, 0, 49, 100, 1.4, 60, 24) }),
		} }
	end
end

-- 2.7.6판: 일월신권의 밤 (18시~6시). 해의 금빛이 달의 은빛으로, ☀가 🌙로, 해의 기술은 달의 기술로 이름이 바뀐다.
-- 낮과 밤은 온 세상이 같으니 모든 화면이 함께 바뀐다 (화면이 Config.setIlwolNight를 부른다)
local function ilwolMoves(st: any): { any }
	local list = {}
	for _, m in ipairs(st.combo or {}) do
		table.insert(list, m)
	end
	if st.heavy then
		table.insert(list, st.heavy)
	end
	for _, m in pairs(st.skills or {}) do
		table.insert(list, m)
	end
	return list
end
for _, st in ipairs(Config.Styles) do
	if st.id == "ilwol" then
		st.dayTheme = { color = st.color, color2 = st.color2, icon = st.icon, names = {}, descs = {} }
		st.nightTheme = {
			color = Color3.fromRGB(175, 200, 255),
			color2 = Color3.fromRGB(130, 110, 235),
			icon = "🌙",
			names = { iw1 = "월출장", iw3 = "월륜각", iwH = "월영합벽", iwR = "월광낙하" },
			descs = { iwR = "둘레의 적 여섯 머리 위로 작은 달이 떨어져 차가운 달빛 기둥이 되어 터진다" },
		}
		for _, m in ipairs(ilwolMoves(st)) do
			st.dayTheme.names[m.id] = m.name
			st.dayTheme.descs[m.id] = m.desc
		end
	end
end
function Config.isNightClock(h: number): boolean
	return h < 6 or h >= 18
end
function Config.setIlwolNight(night: boolean)
	for _, st in ipairs(Config.Styles) do
		if st.id == "ilwol" and st.dayTheme and st.night ~= night then
			st.night = night
			local th = night and st.nightTheme or st.dayTheme
			st.color, st.color2, st.icon = th.color, th.color2, th.icon
			for _, m in ipairs(ilwolMoves(st)) do
				m.name = (night and st.nightTheme.names[m.id]) or st.dayTheme.names[m.id] or m.name
				m.desc = (night and st.nightTheme.descs[m.id]) or st.dayTheme.descs[m.id] or m.desc
			end
		end
	end
end

------------------------------------------------------------------------
-- 월드: 가운데 마을, 서쪽 대나무 숲, 북쪽 산적 소굴, 동쪽 폭포 계곡
-- 적은 근처에 사람이 있을 때만 움직인다
------------------------------------------------------------------------
Config.Regions = {
	{ id = "village", name = "청운 마을", center = Vector3.new(0, 0, 0), size = Vector3.new(480, 0, 480), ground = Color3.fromRGB(150, 135, 105), material = Enum.Material.Ground, safe = true },
	{ id = "bamboo", name = "대나무 숲", center = Vector3.new(-480, 0, 0), size = Vector3.new(480, 0, 440), ground = Color3.fromRGB(95, 130, 70), material = Enum.Material.Grass,
		camps = { { enemy = "bandit", count = 3, at = Vector3.new(-300, 0, 120) }, { enemy = "bandit", count = 2, at = Vector3.new(-330, 0, -110) }, { enemy = "spearman", count = 3, at = Vector3.new(-570, 0, -110) } } },
	-- 먼 북쪽의 산적 소굴 (강한 적과 두목)
	{ id = "fort", name = "흑호채 (산적 소굴)", center = Vector3.new(0, 0, -900), size = Vector3.new(440, 0, 480), ground = Color3.fromRGB(110, 90, 70), material = Enum.Material.Mud,
		camps = { { enemy = "spearman", count = 3, at = Vector3.new(0, 0, -790) }, { enemy = "brute", count = 3, at = Vector3.new(90, 0, -880) }, { enemy = "ironguard", count = 2, at = Vector3.new(-90, 0, -880) } },
		boss = { id = "heukho", at = Vector3.new(0, 0, -1020) } },
	{ id = "valley", name = "비류 폭포 계곡", center = Vector3.new(480, 0, 0), size = Vector3.new(480, 0, 440), ground = Color3.fromRGB(85, 120, 95), material = Enum.Material.Grass,
		camps = { { enemy = "bandit", count = 3, at = Vector3.new(320, 0, 130) }, { enemy = "assassin", count = 2, at = Vector3.new(540, 0, 120) }, { enemy = "assassin", count = 2, at = Vector3.new(540, 0, -90) } } },
	-- 마을 남쪽 들판: 처음 싸워 보기 좋은 무뢰배
	{ id = "dojo", name = "상급 수련장", center = Vector3.new(330, 0, -330), size = Vector3.new(170, 0, 170), ground = Color3.fromRGB(165, 150, 125), material = Enum.Material.Cobblestone, safe = true },
	{ id = "field", name = "청운 들판", center = Vector3.new(0, 0, 400), size = Vector3.new(340, 0, 220), ground = Color3.fromRGB(125, 150, 85), material = Enum.Material.Grass,
		camps = { { enemy = "thug", count = 3, at = Vector3.new(-120, 0, 360) }, { enemy = "thug", count = 3, at = Vector3.new(60, 0, 330) }, -- 3.88판: (130, 400) 은 철쇄노인 바로 옆이었다
			 { enemy = "thug", count = 2, at = Vector3.new(0, 0, 460) } } },
	-- 사부를 찾아가는 길목의 적 (바닥은 따로 깔지 않는다)
	{ id = "wilds", name = "강호 들판", center = Vector3.new(0, 0, 0), size = Vector3.new(0, 0, 0), noGround = true,
		camps = {
			-- 가운데쯤 (사부 가는 길목)
			{ enemy = "spearman", count = 2, at = Vector3.new(-430, 0, 470) }, { enemy = "brute", count = 2, at = Vector3.new(-300, 0, -560) },
			{ enemy = "spearman", count = 2, at = Vector3.new(430, 0, -470) }, { enemy = "brute", count = 2, at = Vector3.new(450, 0, 470) },
			{ enemy = "assassin", count = 2, at = Vector3.new(760, 0, -170) }, { enemy = "assassin", count = 2, at = Vector3.new(-760, 0, 130) },
			-- 아주 먼 곳 (강한 적)
			{ enemy = "shadowblade", count = 2, at = Vector3.new(-1050, 0, -550) }, { enemy = "ironguard", count = 2, at = Vector3.new(380, 0, -1000) },
			{ enemy = "ironguard", count = 1, at = Vector3.new(-1000, 0, 700) }, { enemy = "shadowblade", count = 2, at = Vector3.new(1050, 0, 300) },
		} },
	-- 먼 남동쪽 끝: 혈랑의 소굴
	{ id = "lair", name = "혈월곡", center = Vector3.new(1000, 0, 1000), size = Vector3.new(380, 0, 380), ground = Color3.fromRGB(85, 45, 45), material = Enum.Material.Slate,
		camps = { { enemy = "shadowblade", count = 3, at = Vector3.new(930, 0, 930) }, { enemy = "ironguard", count = 2, at = Vector3.new(1060, 0, 920) } },
		boss = { id = "hyeolrang", at = Vector3.new(1080, 0, 1080) } },
	-- 넓어진 강호: 먼 바깥의 다섯 땅 (멀수록 세다)
	{ id = "snow", name = "북방 설산", center = Vector3.new(0, 0, -1720), size = Vector3.new(1100, 0, 700), ground = Color3.fromRGB(235, 240, 248), material = Enum.Material.Snow, ambient = "snow",
		camps = { { enemy = "snowblade", count = 3, at = Vector3.new(-250, 0, -1500) }, { enemy = "iceguard", count = 2, at = Vector3.new(250, 0, -1600) }, { enemy = "snowblade", count = 2, at = Vector3.new(-100, 0, -1800) }, { enemy = "iceguard", count = 2, at = Vector3.new(150, 0, -1880) } },
		boss = { id = "bingma", at = Vector3.new(0, 0, -1980) } },
	{ id = "swamp", name = "독안개 늪", center = Vector3.new(0, 0, 1520), size = Vector3.new(1000, 0, 640), ground = Color3.fromRGB(70, 85, 55), material = Enum.Material.Mud, ambient = "swamp",
		camps = { { enemy = "swampfang", count = 3, at = Vector3.new(-250, 0, 1400) }, { enemy = "bogbrute", count = 2, at = Vector3.new(250, 0, 1500) }, { enemy = "swampfang", count = 2, at = Vector3.new(0, 0, 1700) } } },
	{ id = "badlands", name = "붉은 황야", center = Vector3.new(1720, 0, 120), size = Vector3.new(700, 0, 1100), ground = Color3.fromRGB(190, 120, 75), material = Enum.Material.Sand, ambient = "badlands",
		camps = { { enemy = "marauder", count = 3, at = Vector3.new(1600, 0, -150) }, { enemy = "lancer", count = 3, at = Vector3.new(1800, 0, 250) }, { enemy = "marauder", count = 2, at = Vector3.new(1650, 0, 500) } } },
	{ id = "coast", name = "서해 절벽", center = Vector3.new(-1720, 0, 0), size = Vector3.new(700, 0, 1200), ground = Color3.fromRGB(160, 155, 120), material = Enum.Material.Sand, ambient = "coast",
		camps = { { enemy = "pirate", count = 4, at = Vector3.new(-1800, 0, -250) }, { enemy = "pirate", count = 3, at = Vector3.new(-1650, 0, 300) }, { enemy = "lancer", count = 2, at = Vector3.new(-1850, 0, 450) } } },
	{ id = "cult", name = "혈교 본산", center = Vector3.new(1750, 0, -1750), size = Vector3.new(700, 0, 700), ground = Color3.fromRGB(60, 30, 32), material = Enum.Material.Slate, ambient = "cult",
		camps = { { enemy = "cultist", count = 4, at = Vector3.new(1600, 0, -1550) }, { enemy = "cultist", count = 3, at = Vector3.new(1850, 0, -1600) }, { enemy = "cultelder", count = 2, at = Vector3.new(1700, 0, -1800) }, { enemy = "cultelder", count = 2, at = Vector3.new(1850, 0, -1850) },
			{ enemy = "cultguard", count = 2, at = Vector3.new(1560, 0, -1960) }, { enemy = "cultguard", count = 2, at = Vector3.new(2000, 0, -1700) } },
		boss = { id = "hyeolma", at = Vector3.new(1800, 0, -1950) } },
	{ id = "rift", name = "허공 균열", center = Vector3.new(-1750, 0, -1750), size = Vector3.new(700, 0, 700), ground = Color3.fromRGB(35, 25, 55), material = Enum.Material.Slate, ambient = "rift",
		camps = { { enemy = "riftling", count = 4, at = Vector3.new(-1500, 0, -1500) }, { enemy = "riftling", count = 3, at = Vector3.new(-1650, 0, -1450) }, { enemy = "riftyaksha", count = 3, at = Vector3.new(-1420, 0, -1650) }, { enemy = "riftyaksha", count = 2, at = Vector3.new(-1650, 0, -1600) },
			{ enemy = "voidwalker", count = 3, at = Vector3.new(-1550, 0, -1700) },
			{ enemy = "stonegolem", count = 2, at = Vector3.new(-1800, 0, -1600) }, { enemy = "apostle", count = 2, at = Vector3.new(-1850, 0, -1850) }, { enemy = "apostle", count = 2, at = Vector3.new(-1700, 0, -1900) } },
		boss = { id = "cheonma", at = Vector3.new(-1950, 0, -1950) } },
	-- 더 넓어진 강호: 천마 뒤의 세 땅 (가장 멀고 가장 세다)
	{ id = "volcano", name = "화염산", center = Vector3.new(2850, 0, -900), size = Vector3.new(900, 0, 1100), ground = Color3.fromRGB(62, 48, 44), material = Enum.Material.Basalt, ambient = "volcano",
		camps = { { enemy = "flameimp", count = 4, at = Vector3.new(2550, 0, -600) }, { enemy = "flameimp", count = 3, at = Vector3.new(2700, 0, -1250) }, { enemy = "magmabrute", count = 2, at = Vector3.new(2850, 0, -450) }, { enemy = "magmabrute", count = 2, at = Vector3.new(2600, 0, -950) } },
		boss = { id = "yeomje", at = Vector3.new(2950, 0, -1150) } },
	{ id = "tomb", name = "사왕릉 (모래 왕릉)", center = Vector3.new(-900, 0, 2850), size = Vector3.new(1200, 0, 900), ground = Color3.fromRGB(215, 188, 135), material = Enum.Material.Sand, ambient = "desert",
		camps = { { enemy = "sandwraith", count = 4, at = Vector3.new(-600, 0, 2600) }, { enemy = "sandwraith", count = 3, at = Vector3.new(-1250, 0, 2650) }, { enemy = "tombguard", count = 2, at = Vector3.new(-700, 0, 2950) }, { enemy = "tombguard", count = 2, at = Vector3.new(-1150, 0, 2950) } },
		boss = { id = "sawang", at = Vector3.new(-900, 0, 2930) } },
	{ id = "skysea", name = "천외봉 운해", center = Vector3.new(0, 0, -2900), size = Vector3.new(1400, 0, 900), ground = Color3.fromRGB(232, 238, 250), material = Enum.Material.SmoothPlastic, ambient = "sky",
		camps = { { enemy = "starblade", count = 3, at = Vector3.new(-400, 0, -2650) }, { enemy = "skyguard", count = 2, at = Vector3.new(400, 0, -2700) }, { enemy = "starblade", count = 2, at = Vector3.new(-350, 0, -3050) }, { enemy = "skyguard", count = 2, at = Vector3.new(380, 0, -3000) } },
		boss = { id = "cheonmun", at = Vector3.new(0, 0, -2760) } },
	-- 창해각: 서해 남쪽 바닷가의 사당 (창해신권의 사부)
	{ id = "seashrine", name = "창해각 (바다 사당)", center = Vector3.new(-1700, 0, 950), size = Vector3.new(260, 0, 260), ground = Color3.fromRGB(190, 185, 150), material = Enum.Material.Sand, safe = true,
		master = "changhae", rumor = "서해 절벽 남쪽 바닷가 사당에 파도와 함께 숨 쉬는 노인이 있다더라", quote = "육십 년을 이 바다만 보며 살았다. 파도가 어디서 꺾이는지는 안다.", masterName = "창해옹", masterAt = Vector3.new(-1700, 2.2, 950) },
	-- 불 제단: 붉은 황야 동쪽, 꺼지지 않는 불 (열화신권의 사부)
	{ id = "fireshrine", name = "염화단 (불 제단)", center = Vector3.new(2300, 0, 250), size = Vector3.new(240, 0, 240), ground = Color3.fromRGB(95, 60, 50), material = Enum.Material.Basalt, safe = true,
		master = "yeolhwa", rumor = "동쪽 붉은 황야 너머, 꺼지지 않는 불 제단에 불을 다루는 노장이 산다더라", quote = "더 가까이 오지 마라. 옷자락에 불이 옮겨붙는다.", masterName = "염백", masterAt = Vector3.new(2300, 3, 250) },
	-- 일월대: 해와 달의 단 (정점의 사부, 권존이 홀로 선다)
	{ id = "sunmoon", name = "일월대", center = Vector3.new(2500, 0, 2500), size = Vector3.new(420, 0, 420), ground = Color3.fromRGB(70, 62, 78), material = Enum.Material.Slate, safe = true },
	-- 풍신대: 바람이 그치지 않는 언덕 (여덟째 사부)
	{ id = "windhill", name = "풍신대 (바람의 언덕)", center = Vector3.new(-1100, 0, 1100), size = Vector3.new(260, 0, 260), ground = Color3.fromRGB(120, 165, 115), material = Enum.Material.Grass, safe = true,
		master = "pungsin", rumor = "남서쪽 먼 언덕, 바람이 그치지 않는 곳에 바람을 차는 사람이 산다더라", quote = "이 언덕은 바람이 그치지 않는다. 흔들리지 않고 서 있을 수 있느냐.", masterName = "풍백", masterAt = Vector3.new(-1100, 6, 1100) },
	-- 일곱 사부의 자리 (안전 지대). master = 그 권법, masterAt = 사부가 서 있는 곳
	{ id = "lake", name = "태허호 (호수 정자)", center = Vector3.new(-650, 0, 650), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(110, 150, 110), material = Enum.Material.Grass, safe = true,
		master = "taeheo", rumor = "남서쪽 호수 한가운데 정자에 물처럼 앉은 노인이 있다더라", quote = "차 한잔 들게. 식기 전에 배우는 것이 절반이네.", masterName = "수월진인", masterAt = Vector3.new(-650, 1.6, 650) },
	{ id = "temple", name = "금강사", center = Vector3.new(650, 0, -650), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(150, 140, 120), material = Enum.Material.Cobblestone, safe = true,
		master = "geumgang", rumor = "북동쪽 돌 기단 위 절에서 종소리가 끊이지 않는다더라", quote = "아미타불. 먼 길 오셨습니다. 신발의 흙부터 털고 드시지요.", masterName = "혜공대사", masterAt = Vector3.new(650, 6, -680) },
	{ id = "plum", name = "매화원", center = Vector3.new(-650, 0, -650), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(140, 150, 105), material = Enum.Material.Grass, safe = true,
		master = "maehwa", rumor = "북서쪽 매화 숲 깊은 곳에 꽃잎과 함께 춤추는 여인이 있다더라", quote = "향이 좋지요? 이 철에만 피는 매화랍니다. 앉으세요.", masterName = "매향선자", masterAt = Vector3.new(-650, 0, -660) },
	{ id = "peak", name = "천룡봉", center = Vector3.new(1000, 0, -280), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(120, 115, 105), material = Enum.Material.Slate, safe = true,
		master = "cheonryong", rumor = "동쪽 끝 바위 봉우리, 금빛 용 기둥 아래에 노인이 산다더라", quote = "이 봉우리를 걸어서 올라왔구나. 숨부터 고르고 말하거라.", masterName = "용천노조", masterAt = Vector3.new(1030, 14, -280) },
	{ id = "ravine", name = "무영곡", center = Vector3.new(-1000, 0, 0), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(60, 58, 70), material = Enum.Material.Slate, safe = true,
		master = "muyeong", rumor = "서쪽 끝 검은 골짜기에 발소리 없는 그림자가 산다더라", quote = "방금 내가 네 뒤에 서 있었다. 알아챘느냐.", masterName = "무영객", masterAt = Vector3.new(-1060, 3, 0) },
	{ id = "plateau", name = "뇌운 고원", center = Vector3.new(650, 0, 650), size = Vector3.new(300, 0, 300), ground = Color3.fromRGB(125, 125, 135), material = Enum.Material.Granite, safe = true,
		master = "byeokryeok", rumor = "남동쪽 쇠기둥 고원에 번개가 떨어지지 않는 날이 없다더라", quote = "구름이 낮게 깔렸다. 벼락이 치기 전에 용건을 말해라.", masterName = "뇌정진군", masterAt = Vector3.new(650, 2, 650) },
	{ id = "tavern", name = "취선 주막", center = Vector3.new(0, 0, 700), size = Vector3.new(260, 0, 220), ground = Color3.fromRGB(150, 130, 95), material = Enum.Material.Ground, safe = true,
		master = "chwi", rumor = "남쪽 주막에 늘 취해 있는 노인이 있는데, 넘어지는 걸 본 사람이 없다더라", quote = "끄윽… 누구더라. 술을 가져왔으면 앉게.", masterName = "취선옹", masterAt = Vector3.new(0, 0, 690) },
	-- 1.8판: 세상 끝 네 귀퉁이의 새 땅 (천외봉보다 한층 위, 천상계 바로 아래의 세기)
	{ id = "maple", name = "단풍산", center = Vector3.new(3200, 0, -3150), size = Vector3.new(1000, 0, 900), ground = Color3.fromRGB(150, 95, 60), material = Enum.Material.LeafyGrass, ambient = "maple",
		camps = { { enemy = "mapleblade", count = 4, at = Vector3.new(2900, 0, -2900) }, { enemy = "maplemonk", count = 3, at = Vector3.new(3450, 0, -2950) }, { enemy = "mapleblade", count = 3, at = Vector3.new(3000, 0, -3400) }, { enemy = "maplemonk", count = 2, at = Vector3.new(3450, 0, -3400) } },
		boss = { id = "pungyeop", at = Vector3.new(3250, 0, -3250) } },
	{ id = "stoneforest", name = "석림", center = Vector3.new(-3300, 0, 1300), size = Vector3.new(900, 0, 1100), ground = Color3.fromRGB(150, 150, 140), material = Enum.Material.Pebble, ambient = "stone",
		camps = { { enemy = "karstsprite", count = 4, at = Vector3.new(-3100, 0, 1000) }, { enemy = "stonewarden", count = 2, at = Vector3.new(-3450, 0, 1000) }, { enemy = "karstsprite", count = 3, at = Vector3.new(-3100, 0, 1600) }, { enemy = "stonewarden", count = 2, at = Vector3.new(-3500, 0, 1550) } },
		boss = { id = "seokwang", at = Vector3.new(-3350, 0, 1300) } },
	{ id = "mushroom", name = "거균림 (버섯 숲)", center = Vector3.new(3350, 0, 2050), size = Vector3.new(900, 0, 1000), ground = Color3.fromRGB(70, 55, 85), material = Enum.Material.Mud, ambient = "mushroom",
		camps = { { enemy = "sporeimp", count = 4, at = Vector3.new(3100, 0, 1750) }, { enemy = "shroombrute", count = 2, at = Vector3.new(3550, 0, 1800) }, { enemy = "sporeimp", count = 3, at = Vector3.new(3150, 0, 2350) }, { enemy = "shroombrute", count = 2, at = Vector3.new(3600, 0, 2300) } },
		boss = { id = "gyunwang", at = Vector3.new(3400, 0, 2100) } },
	{ id = "teafield", name = "운무 차밭", center = Vector3.new(-3300, 0, -3000), size = Vector3.new(900, 0, 900), ground = Color3.fromRGB(95, 140, 80), material = Enum.Material.Grass, ambient = "tea",
		camps = { { enemy = "teaguard", count = 4, at = Vector3.new(-3050, 0, -2800) }, { enemy = "teasage", count = 3, at = Vector3.new(-3550, 0, -2800) }, { enemy = "teaguard", count = 3, at = Vector3.new(-3050, 0, -3250) }, { enemy = "teasage", count = 2, at = Vector3.new(-3550, 0, -3250) } },
		boss = { id = "dason", at = Vector3.new(-3300, 0, -3050) } },
	-- 3.15판 지상 확장: 남쪽 세상 끝 벼랑 (벼랑 끝 무너지는 돌길 너머에 숨은 정원), 동쪽 끝 황사 협곡
	{ id = "edge", name = "세상 끝 벼랑", center = Vector3.new(0, 0, 4450), size = Vector3.new(1500, 0, 760), ground = Color3.fromRGB(150, 160, 150), material = Enum.Material.Grass, ambient = "rift",
		camps = { { enemy = "voidwalker", count = 3, at = Vector3.new(-450, 0, 4300) }, { enemy = "stonewarden", count = 2, at = Vector3.new(450, 0, 4300) }, { enemy = "riftyaksha", count = 3, at = Vector3.new(-300, 0, 4600) }, { enemy = "apostle", count = 2, at = Vector3.new(350, 0, 4620) } },
		boss = { id = "mumyeong", at = Vector3.new(-520, 0, 4600) } },
	{ id = "canyon", name = "황사 협곡", center = Vector3.new(4520, 0, -250), size = Vector3.new(760, 0, 1500), ground = Color3.fromRGB(206, 150, 96), material = Enum.Material.Sandstone, ambient = "badlands", mult = 20,
		camps = { { enemy = "marauder", count = 3, at = Vector3.new(4400, 0, -700) }, { enemy = "lancer", count = 3, at = Vector3.new(4600, 0, -300) }, { enemy = "lancer", count = 2, at = Vector3.new(4450, 0, 150) }, { enemy = "marauder", count = 3, at = Vector3.new(4650, 0, 350) } },
		boss = { id = "hwangsa", at = Vector3.new(4600, 0, -850) } },
}
-- 3.36판 지상 확장: 세상을 사방으로 더 넓혔다 (WORLD_HALF 5200 → 6200). 북쪽 끝 북명 빙원 · 서쪽 끝 서역 사구 · 동쪽 끝 동극 불길 평원
table.insert(Config.Regions, { id = "northice", name = "북명 빙원", center = Vector3.new(-1600, 0, -5750), size = Vector3.new(3000, 0, 900), ground = Color3.fromRGB(226, 236, 248), material = Enum.Material.Glacier, ambient = "snow", mult = 19,
	camps = { { enemy = "snowblade", count = 3, at = Vector3.new(-2500, 0, -5900) }, { enemy = "iceguard", count = 3, at = Vector3.new(-2000, 0, -5600) }, { enemy = "snowblade", count = 3, at = Vector3.new(-1200, 0, -5900) }, { enemy = "iceguard", count = 2, at = Vector3.new(-700, 0, -5600) } },
	boss = { id = "bukmyeongje", at = Vector3.new(-1600, 0, -5850) } })
table.insert(Config.Regions, { id = "westdune", name = "서역 사구", center = Vector3.new(-5750, 0, -1500), size = Vector3.new(900, 0, 3000), ground = Color3.fromRGB(226, 196, 138), material = Enum.Material.Sand, ambient = "desert", mult = 1.7,
	camps = { { enemy = "sandwraith", count = 3, at = Vector3.new(-5700, 0, -2600) }, { enemy = "tombguard", count = 3, at = Vector3.new(-5800, 0, -2000) }, { enemy = "sandwraith", count = 3, at = Vector3.new(-5700, 0, -1000) }, { enemy = "starblade", count = 2, at = Vector3.new(-5800, 0, -450) } },
	boss = { id = "seoyeoksawang", at = Vector3.new(-5750, 0, -2950) } })
table.insert(Config.Regions, { id = "eastember", name = "동극 불길 평원", center = Vector3.new(5750, 0, 1500), size = Vector3.new(900, 0, 3000), ground = Color3.fromRGB(70, 46, 40), material = Enum.Material.Basalt, ambient = "volcano", mult = 2.5,
	camps = { { enemy = "flameimp", count = 3, at = Vector3.new(5700, 0, 650) }, { enemy = "magmabrute", count = 3, at = Vector3.new(5800, 0, 1250) }, { enemy = "flameimp", count = 3, at = Vector3.new(5700, 0, 1850) }, { enemy = "magmabrute", count = 2, at = Vector3.new(5800, 0, 2400) } },
	boss = { id = "dongguckgun", at = Vector3.new(5750, 0, 2900) } })
-- 권법 id → 사부 { name, at, region }
Config.MASTERS = {}
for _, r in ipairs(Config.Regions) do
	if r.master then
		Config.MASTERS[r.master] = { name = r.masterName, at = r.masterAt, region = r.name, regionId = r.id, quote = r.quote, rumor = r.rumor }
	end
end
-- 숨은 사부 (지도에도, 지역 목록에도 없다): 무극에 오른 자에게만 시험을 허락한다
Config.SECRET_MASTER = { style = "gaecheon", name = "무명 노인", at = Vector3.new(-2100, 1.6, 2100), region = "운해 끝자락", quote = "이름 같은 건 오래전에 버렸다. 묻지 마라.",
	rumor = "남서쪽 세상 끝, 구름이 땅에 닿는 곳에 이름 없는 노인이 앉아 있다더라", secret = true }
Config.MASTERS.gaecheon = { name = Config.SECRET_MASTER.name, at = Config.SECRET_MASTER.at, region = Config.SECRET_MASTER.region, regionId = "secret",
	quote = Config.SECRET_MASTER.quote, rumor = Config.SECRET_MASTER.rumor, secret = true }
-- 궁극의 사부: 천외봉 아래의 시원자. 무극에 오른 자에게만 시험을 허락한다 (지도에 나오지 않는다)
Config.MASTERS.taecho = { name = "시원자", at = Vector3.new(0, 3.2, -3080), region = "천외봉", regionId = "skysea", secret = true,
	quote = "여기에 처음 온 게 언제였던가. 아니, 처음부터 여기 있었구나.", rumor = "북쪽 끝 구름바다 위, 하늘에 닿은 봉우리 아래에 세상의 처음을 아는 이가 서 있다더라" }
-- 정점의 사부: 동남쪽 끝 일월대의 권존. 태초신권을 익힌 무극의 고수에게만 시험을 허락한다 (지도에 나오지 않는다)
Config.MASTERS.ilwol = { name = "권존", at = Vector3.new(2500, 6.2, 2500), region = "일월대", regionId = "sunmoon", secret = true,
	quote = "낮에 왔으면 해를, 밤에 왔으면 달을 등지고 서라.", rumor = "동남쪽 세상 끝, 해와 달이 함께 뜨는 단 위에 주먹 하나로 정점에 선 이가 있다더라" }
-- 정점 둘째의 사부: 천 개의 계단 꼭대기, 떠 있는 문 앞의 영겁노인 (지도에 나오지 않는다)
Config.MASTERS.yeonggeop = { name = "영겁노인", at = Vector3.new(-2804, 62.6, -2804), region = "천 개의 계단", regionId = "steps", secret = true,
	quote = "몇 해가 지났는지 세지 마라. 나도 잊었다.", rumor = "북서쪽 끝, 구름까지 닿은 천 개의 계단 위에 시간을 멈춘 노인이 서 있다더라" }
-- 비급 조각 다섯: 강호의 외진 곳에 숨어 있다. 다 모으면 무극신권
Config.Fragments = {
	{ at = Vector3.new(-300, 10.6, 540), hint = "거신상의 발치" },
	{ at = Vector3.new(-1050, 1, -550), hint = "수정 들판 한가운데" },
	{ at = Vector3.new(630, 1, 32), hint = "비류 폭포 뒤" },
	{ at = Vector3.new(-380, 1, -1950), hint = "북방 설산의 얼음 벼랑" },
	{ at = Vector3.new(320, 1, 1700), hint = "독안개 늪의 무너진 사당" },
}

Config.INN_AT = Vector3.new(82, 0, 40)
Config.FORGE_AT = Vector3.new(-170, 0, 172) -- 3.99.23판 권법 제작소 (마을 남서쪽 모퉁이)
Config.ELDER_AT = Vector3.new(-24, 0, -104)

-- 이야기 (강호 이야기): 차례로 이어지는 장. goal = { kind, id, n, at }
-- 2.7.7판: 이야기가 게임 전체를 이끈다 (관문·심법·천층탑·숙련·각성 권법·천상·미궁·천상 보스·레이드·환생·초월·권왕). 장이 끼어들어
-- 번호가 바뀌었으니, 예전 기록은 그 장의 이름으로 새 번호를 찾는다 (STORY_V)
Config.STORY_V = 15 -- 3.102.38판: 사부 장 셋을 앞으로 당겼다 (14판 기록은 장 이름으로 옮긴다). 3.102.30판: 권왕 · 극 장 둘을 뺐다 (13판 기록은 빠진 장이면 그 다음 장으로 옮긴다). 3.102.29판: 지존 장을 끼웠다 (12판 기록은 장 이름으로 옮긴다). 3.102.28판: 태초 · 윤회 권법 장 둘을 끼웠다 (11판 기록은 장 이름으로 옮긴다). 3.102.27판: 전설 · 신화 권법 장 둘을 끼웠다 (10판 기록은 줄기마다 장 이름으로 옮긴다). 3.99.4판: 긴 경지 구간에 졸병 장을 더했다 (9판 기록은 줄기마다 장 이름으로 옮긴다). 3.99.3판: 이야기를 지상 · 천상 · 지옥 세 줄기로 나누고 천상 · 지옥 졸병 장을 더했다 (8판까지는 장 이름으로 STORY_ALL 의 차례를 찾아 옮긴다). 3.99.2판: 사냥터마다 졸병 장을 더 끼웠다. 3.99판: 졸병 장 여덟을 끼웠다. 3.49판: 늘어난 땅 · 지옥 · 극 · 신 권법을 이야기에 넣었다 (장 이름으로 옮긴다)
-- 3.49판: 5판에 이야기를 다 끝낸 사람 (강호의 전설) 은 새로 붙은 권왕 뒤의 첫 장부터 (이미 이룬 목표는 저절로 넘어간다)
Config.STORY_REMAP_V5 = { ["강호의 전설"] = "칼의 산 · 굶주린 길" }
Config.STORY_TITLES_V5 = { "강호의 문", "첫 주먹", "강타", "첫 기술", "들판의 무뢰배", "몸을 만드는 법", "이류의 문턱", "산적의 그림자", "사부를 찾아서", "사부의 시험", "첫 진짜 권법", "손에 익히기", "일류의 벽", "두 번째 사부", "특급에 오르다", "흑호채", "오의를 열어라", "심법 두루마리", "서해의 해적", "심법 셋", "더 많은 사부", "천층탑", "혈월곡의 혈랑", "절정에 오르다", "네 번째 권법", "숙련과 각성", "초절정의 몸", "설산의 빙마", "화경에 들다", "첫 깨달음", "혈교의 그림자", "현경의 고요", "혈마", "두 번째 깨달음", "사경의 문", "생사의 경계", "신화경에 들다", "각성 권법", "천인합일", "천상의 문", "천상의 첫 사냥", "무극에 오르다", "이름 없는 노인", "구름 미궁", "천층탑 서른 층", "허공 균열", "다섯 번째 권법", "천마", "깨어난 화염산", "모래 왕릉", "하늘 문지기", "뇌정봉의 뇌제", "천존", "반선", "등선", "하늘 밖의 하늘", "천공 투기장", "천층탑 쉰 층", "태초", "정점", "환생", "윤회의 공덕", "전생의 그림자", "초월", "천층탑 백 층", "혼원경", "두 번째 삶", "두 번째 그림자", "무량경", "세 번째 삶", "세 번째 그림자", "태허경", "네 번째 삶", "마지막 그림자", "권왕", "강호의 전설" }
-- 3.9판: 4판 장 이름 (튜토리얼과 후반 장이 끼어들어 번호가 바뀌었다)
Config.STORY_TITLES_V4 = { "강호의 문", "들판의 무뢰배", "몸을 만드는 법", "이류의 문턱", "산적의 그림자", "사부를 찾아서", "사부의 시험", "첫 진짜 권법", "손에 익히기", "일류의 벽", "두 번째 사부", "특급에 오르다", "흑호채", "오의를 열어라", "심법 두루마리", "서해의 해적", "더 많은 사부", "천층탑", "혈월곡의 혈랑", "절정에 오르다", "네 번째 권법", "숙련과 각성", "초절정의 몸", "설산의 빙마", "화경에 들다", "첫 깨달음", "혈교의 그림자", "현경의 고요", "혈마", "사경의 문", "생사의 경계", "각성 권법", "천인합일", "천상의 문", "무극에 오르다", "이름 없는 노인", "구름 미궁", "허공 균열", "천마", "깨어난 화염산", "모래 왕릉", "하늘 문지기", "뇌정봉의 뇌제", "천존", "하늘 밖의 하늘", "천공 투기장", "태초", "정점", "환생", "윤회의 공덕", "전생의 그림자", "초월", "천층탑 백 층", "두 번째 삶", "두 번째 그림자", "세 번째 삶", "세 번째 그림자", "네 번째 삶", "마지막 그림자", "권왕", "강호의 전설" }
-- 3.2.6판: 3판 장 이름 (장이 끼어들어 번호가 바뀌었다. 예전 기록은 이 이름으로 새 번호를 찾는다)
Config.STORY_TITLES_V3 = { "강호의 문", "들판의 무뢰배", "몸을 만드는 법", "산적의 그림자", "사부를 찾아서", "사부의 시험", "첫 진짜 권법", "일류의 벽", "경지의 관문", "흑호채", "심법 두루마리", "더 많은 사부", "천층탑", "혈월곡의 혈랑", "절정에 오르다", "숙련과 각성", "설산의 빙마", "혈교의 그림자", "혈마", "생사의 경계", "각성 권법", "천인합일", "천상의 문", "무극에 오르다", "이름 없는 노인", "구름 미궁", "허공 균열", "천마", "깨어난 화염산", "모래 왕릉", "하늘 문지기", "뇌정봉의 뇌제", "천존", "하늘 밖의 하늘", "천공 투기장", "태초", "정점", "환생", "윤회의 공덕", "전생의 그림자", "초월", "천층탑 백 층", "두 번째 삶", "두 번째 그림자", "세 번째 삶", "세 번째 그림자", "네 번째 삶", "마지막 그림자", "권왕", "강호의 전설" }
-- 이름이 바뀐 장 (어느 판 기록이든)
Config.STORY_REMAP_V3 = { ["경지의 관문"] = "특급에 오르다" }
Config.STORY_OLD_TITLES = { "강호의 문", "들판의 무뢰배", "몸을 만드는 법", "산적의 그림자", "사부를 찾아서", "사부의 시험", "첫 진짜 권법", "일류의 벽", "흑호채", "더 많은 사부", "혈월곡의 혈랑", "절정에 오르다", "설산의 빙마", "혈교의 그림자", "혈마", "무극에 오르다", "이름 없는 노인", "허공 균열", "천마", "깨어난 화염산", "모래 왕릉", "하늘 문지기", "하늘 밖의 하늘", "태초", "정점", "강호의 전설" }
-- 2.9판: 권왕 한 장이 환생의 여러 장으로 나뉘었다 (2판 기록의 '권왕'은 그 첫 장으로)
Config.STORY_TITLES_V2 = { "강호의 문", "들판의 무뢰배", "몸을 만드는 법", "산적의 그림자", "사부를 찾아서", "사부의 시험", "첫 진짜 권법", "일류의 벽", "경지의 관문", "흑호채", "심법 두루마리", "더 많은 사부", "천층탑", "혈월곡의 혈랑", "절정에 오르다", "숙련과 각성", "설산의 빙마", "혈교의 그림자", "혈마", "생사의 경계", "각성 권법", "천인합일", "천상의 문", "무극에 오르다", "이름 없는 노인", "구름 미궁", "허공 균열", "천마", "깨어난 화염산", "모래 왕릉", "하늘 문지기", "뇌정봉의 뇌제", "천존", "하늘 밖의 하늘", "천공 투기장", "태초", "정점", "환생", "초월", "천층탑 백 층", "권왕", "강호의 전설" }
Config.STORY_REMAP_V2 = { ["권왕"] = "윤회의 공덕" }
Config.Story = {
	-- 3.2.6판: 초반을 잘게 나눴다 (경지 하나마다 한 장, 권법은 둘째·셋째·넷째를 따로, 숙련 3·5에서 R·G). 능력치 몫은 네 능력치에 각각 붙는다
	{ title = "강호의 문", text = "젊은이, 맨손으로 강호에 나서겠다고? 좋다. 우선 기본부터. 삼재권은 이미 네 몸에 있다. 마을 남쪽 들판의 무뢰배들이 요즘 행패가 심하니, 그놈들부터 손봐 주게.", goal = { kind = "talk" }, reward = { coins = 50 } },
	-- 3.9판 튜토리얼: 마을 목인으로 몸풀기 (공격 · 강타 · 기술)
	{ title = "첫 주먹", text = "몸부터 풀자. 마을 입구의 수련 목인을 여덟 번 쳐라. 클릭 (휴대폰은 👊)을 이어 누르면 연타가 이어진다.", goal = { kind = "hit", n = 8, at = Vector3.new(0, 0, -46) }, reward = { coins = 40, stats = 4 } },
	{ title = "강타", text = "힘을 실어 한 번에. 오른쪽 클릭 (휴대폰은 💥)으로 강타를 목인에게 두 번 맞혀라. 강타는 느리지만 상대의 균형을 크게 깎는다.", goal = { kind = "heavy", n = 2, at = Vector3.new(0, 0, -46) }, reward = { coins = 40, stats = 4 } },
	{ title = "첫 기술", text = "권법마다 기술이 있다. E를 눌러 삼재권의 기술을 목인에게 써 보아라. 기술은 내공을 쓰고 쓰면 잠시 기다려야 한다.", goal = { kind = "skill", n = 1, at = Vector3.new(0, 0, -46) }, reward = { coins = 60, stats = 6 } },
	-- 3.102.38판: 사부 · 시험 · 첫 권법 세 장을 "첫 기술" 바로 뒤로 당겼다 (예전엔 9장 뒤, 권법을 얻기까지 너무 오래 걸렸다)
	{ title = "사부를 찾아서", text = "삼재권만으로는 멀리 못 간다. 강호에는 열 사부가 숨어 산다. 마을 바로 남쪽 들판에 철쇄금나수 · 역류반격권 사부가, 남동쪽에 질풍연권 사부가 있고, 남쪽 주막에는 취한 노인이 있다. 한 분을 찾아가라.", goal = { kind = "found", n = 1, at = Vector3.new(0, 0, 620) }, reward = { coins = 200 } },
	{ title = "사부의 시험", text = "사부는 아무나 받지 않는다. 사부 곁에서 T를 눌러 시험을 청하고 사부마다 다른 시험(흘리기·버티기·제자 연무)을 넘어라.", goal = { kind = "trial", n = 1 }, reward = { coins = 300, stats = 25 } },
	{ title = "첫 진짜 권법", text = "시험을 넘었다면 은자를 바치고 그 권법을 배워라. 권법 창(메뉴)에서 언제든 바꿔 쓸 수 있다.", goal = { kind = "learn", n = 2 }, reward = { coins = 300 } },
	{ title = "들판의 무뢰배", text = "들판의 무뢰배 다섯을 쓰러뜨려라. 마구 휘두르지 말고 놈들이 칠 때 F로 흘린 뒤 파고들어라.", goal = { kind = "kill", id = "thug", n = 5, at = Vector3.new(0, 0, 400) }, reward = { coins = 80, stats = 10 } },
	{ title = "몸을 만드는 법", text = "주먹은 몸에서 나온다. 마을 수련터에서 여덟 번 수련하라. 박자를 맞추면 두 배다.", goal = { kind = "train", n = 8, at = Vector3.new(-70, 0, -40) }, reward = { coins = 80, stats = 10 } },
	{ title = "이류의 문턱", text = "싸움과 수련으로 능력치를 채워 이류에 올라라. 이류부터는 박자가 빠른 대신 세 배로 오르는 강화 수련이 열린다.", goal = { kind = "realm", n = 2 }, reward = { coins = 120, stats = 15 } },
	{ title = "산적의 그림자", text = "서쪽 대나무 숲과 동쪽 계곡에 산적 떼가 진을 쳤다. 산적 도객 여섯을 꺾어라.", goal = { kind = "kill", id = "bandit", n = 6, at = Vector3.new(-300, 0, 120) }, reward = { coins = 200, stats = 20 } },
	{ title = "손에 익히기", text = "새 권법은 써야 손에 붙는다. 그 권법으로 적을 때려 숙련을 3까지 올려라. 숙련 3에 두 번째 기술(R)이 열린다.", goal = { kind = "mastery", n = 3 }, reward = { coins = 400, stats = 30 } },
	{ title = "일류의 벽", text = "수련과 싸움으로 능력치를 쌓아 일류에 올라라. 경지가 오를 때마다 몸이 크게 달라진다. 일류부터 철사장 수련이 열린다.", goal = { kind = "realm", n = 3 }, reward = { coins = 500, stats = 40 } },
	{ title = "두 번째 사부", text = "한 권법만 쓰면 상대가 읽는다. 안내판의 소문을 따라 다른 사부를 찾아가 시험을 넘고 권법을 하나 더 익혀라.", goal = { kind = "learn", n = 3 }, reward = { coins = 600, stats = 50 } },
	{ title = "특급에 오르다", text = "일류를 넘어 특급에 오르면 몸이 한 번 더 달라진다. 특급부터 운기조식이 열린다. 수련과 사냥으로 능력치를 채워 특급에 올라라.", goal = { kind = "realm", n = 4 }, reward = { coins = 800, stats = 100 } },
	{ title = "흑호채", text = "먼 북쪽 산적 소굴의 두목 흑호가 마을을 노린다. 놈을 꺾어라.", goal = { kind = "boss", id = "heukho", at = Vector3.new(0, 0, -1020) }, reward = { coins = 1000, stats = 150 } },
	{ title = "오의를 열어라", text = "한 권법의 숙련을 5까지 올려라. 숙련 5에 그 권법의 오의(G)가 열린다. 내공이 가득 찼을 때 쓰는 한 수다.", goal = { kind = "mastery", n = 5 }, reward = { coins = 1000, stats = 150 } },
	{ title = "심법 두루마리", text = "적과 보스는 가끔 심법 두루마리를 떨어뜨린다. 만물상의 📜 심법 탭에서 두루마리를 펼쳐 심법 하나를 얻고 세 칸 중 하나에 끼워라. 심법 하나가 권법 전체를 받쳐 준다.", goal = { kind = "manual", n = 1 }, reward = { coins = 1000 } },
	{ title = "서해의 해적", text = "서쪽 끝 서해 절벽에 해적 떼가 배를 댔다. 특급이면 해볼 만하다. 해적 도객 여덟을 쓰러뜨려라.", goal = { kind = "kill", id = "pirate", n = 8, at = Vector3.new(-1800, 0, -250) }, reward = { coins = 1200, stats = 200 } },
	{ title = "심법 셋", text = "심법은 셋까지 끼울 수 있다. 두루마리를 펼쳐 심법을 셋 모아라. 좋은 심법이 없어도 칸을 비워 두는 것보다 낫다.", goal = { kind = "manual", n = 3 }, reward = { coins = 1800, stats = 200 } },
	{ title = "더 많은 사부", text = "한 사부의 권법만으로는 부족하다. 안내판의 소문을 따라 강호의 사부를 셋까지 찾아가 보아라. 찾아낸 사부는 지도에 나온다.", goal = { kind = "found", n = 3 }, reward = { coins = 1200, stats = 200 } },
	{ title = "천층탑", text = "마을 안 천층탑에 올라 보아라. 층마다 세기가 정해져 있고 열 층마다 보스가 지킨다. 처음 넘는 보스 층에는 두루마리와 큰 몫이 기다린다. 열 층을 넘어라.", goal = { kind = "tower", n = 10, at = Vector3.new(-185, 0, -185) }, reward = { coins = 2000, stats = 250 } },
	{ title = "혈월곡의 혈랑", text = "남동쪽 끝 핏빛 달 아래에 혈교의 앞잡이 혈랑이 있다. 놈을 쓰러뜨려라.", goal = { kind = "boss", id = "hyeolrang", at = Vector3.new(1080, 0, 1080) }, reward = { coins = 2000, stats = 300 } },
	{ title = "절정에 오르다", text = "혈교와 맞서려면 절정의 경지가 필요하다. 경지별 수련과 사부들의 권법으로 몸을 끌어올려라.", goal = { kind = "realm", n = 5 }, reward = { coins = 2500, stats = 400 } },
	{ title = "네 번째 권법", text = "찾아낸 사부들 가운데 아직 배우지 않은 분이 있다면 시험을 넘고 권법을 하나 더 익혀라. 적마다 잘 듣는 권법이 다르다.", goal = { kind = "learn", n = 4 }, reward = { coins = 3000, stats = 400 } },
	{ title = "숙련과 각성", text = "한 권법을 오래 쓰면 숙련이 오른다. 숙련 6에 이르면 권법이 깨어나 기술이 세지고, 연타를 네 번 이은 뒤 한 번 더 치면 적을 하늘로 띄우는 각성 마무리가 나간다. 지금 쓰는 권법의 숙련을 6까지 올려라.", goal = { kind = "mastery", n = 6 }, reward = { coins = 5000, stats = 500 } },
	{ title = "초절정의 몸", text = "절정을 넘어 초절정에 올라라. 초절정부터 상급 수련장의 금종조 수련이 열린다.", goal = { kind = "realm", n = 6 }, reward = { coins = 5000, stats = 600 } },
	{ title = "설산의 빙마", text = "북방 설산의 주인 빙마가 혈교와 손을 잡았다. 얼음을 깨고 놈을 쓰러뜨려라.", goal = { kind = "boss", id = "bingma", at = Vector3.new(0, 0, -1980) }, reward = { coins = 5000, stats = 800 } },
	{ title = "화경에 들다", text = "기를 불처럼 다루는 화경에 올라라. 화경부터 천근추 수련이 열리고 두 번째 깨달음을 얻을 수 있다.", goal = { kind = "realm", n = 7 }, reward = { coins = 8000, stats = 1000 } },
	{ title = "첫 깨달음", text = "숙련 10에 이른 권법은 깨달음으로 한 등급 올라선다. 권법 창에서 숙련 10인 권법을 골라 깨달아라 (은자가 든다).", goal = { kind = "enlight", n = 1 }, reward = { coins = 8000, stats = 1000 } },
	{ title = "혈교의 그림자", text = "북동쪽 끝 혈교 본산. 혈교도 열을 꺾고 길을 열어라.", goal = { kind = "kill", id = "cultist", n = 10, at = Vector3.new(1600, 0, -1550) }, reward = { coins = 8000, stats = 1000 } },
	{ title = "현경의 고요", text = "현경에 올라라. 현경부터 주천 운기가 열린다. 혈마의 손을 마주하려면 이만한 몸이 필요하다.", goal = { kind = "realm", n = 8 }, reward = { coins = 10000, stats = 1500 } },
	{ title = "혈마", text = "혈교의 주인 혈마. 모든 것을 걸고 맞서라. 그를 꺾으면 그 손이 네 것이 된다.", goal = { kind = "boss", id = "hyeolma", at = Vector3.new(1800, 0, -1950) }, reward = { coins = 15000, stats = 2000 } },
	{ title = "두 번째 깨달음", text = "한 권법을 두 번 깨달으면 피해가 크게 오르고 각성의 문이 열린다. 숙련 10인 권법을 골라 두 번째 깨달음을 얻어라.", goal = { kind = "enlight", n = 2 }, reward = { coins = 15000, stats = 2000 } },
	{ title = "사경의 문", text = "죽음의 문턱, 사경에 올라라. 사경부터 마음속 마귀와 겨루는 심마 대련과 허공답보가 열린다. 심마를 꺾으면 능력치가 크게 오른다.", goal = { kind = "realm", n = 9 }, reward = { coins = 15000, stats = 2500 } },
	{ title = "생사의 경계", text = "혈마를 꺾은 손이라면 생사경이 멀지 않다. 들판의 적은 내 수준의 땅에서 잡을 때 가장 알차다. 지도의 권장 전투력을 보고 땅을 골라 생사경에 올라라.", goal = { kind = "realm", n = 10 }, reward = { coins = 20000, stats = 5000 } },
	{ title = "신화경에 들다", text = "생사경 다음은 신화경이다. 여기까지 온 사람은 손에 꼽는다. 신화경에 올라라.", goal = { kind = "realm", n = 11 }, reward = { coins = 40000, stats = 4000 } },
	{ title = "각성 권법", text = "생사경에 오른 고수는 익힌 권법의 숨은 끝을 본다. 원래 권법의 숙련을 끝까지 올리고 깨달음을 두 번 얻은 뒤, 그 사부를 다시 찾아 각성의 시련을 넘어라. 상급 권법에서 깨는 진 권법은 지금 바로, 전설 이상의 권법에서 깨는 것은 한 번 환생한 뒤에 열린다. 하나를 깨워라.", goal = { kind = "awaken", n = 1 }, reward = { coins = 40000, stats = 4000 } },
	{ title = "천인합일", text = "하늘과 사람이 하나가 되는 경지, 천인합일에 올라라. 그때 마을의 천상 문이 열린다.", goal = { kind = "realm", n = 12 }, reward = { coins = 60000, stats = 6000 } },
	{ title = "천상의 문", text = "마을 안 천상 문으로 하늘에 올라라. 구름 위 천궁은 안전하고 천상 객잔과 천정 상점이 있다. 지도는 하늘에 오르면 저절로 천상 지도로 바뀐다.", goal = { kind = "sky", n = 1, at = Vector3.new(-90, 0, -205) }, reward = { coins = 60000 } },
	{ title = "천상의 첫 사냥", text = "하늘의 적은 땅의 적보다 몫이 크고 천정과 천상 재료를 떨어뜨린다. 천궁 남쪽 운해 평원의 운병 여덟을 쓰러뜨려라.", goal = { kind = "kill", id = "cloudguard", n = 8, at = Vector3.new(-90, 4000, 520) }, reward = { coins = 30000, stats = 3000 } },
	{ title = "무극에 오르다", text = "혈마도 쓰러졌다. 그런데 북서쪽 끝 허공 균열에서 이상한 기운이 새어 나온다. 무극의 경지에 올라라. 권법을 깨달음으로 승급시키는 것도 잊지 마라.", goal = { kind = "realm", n = 13 }, reward = { coins = 10000, stats = 500 } },
	{ title = "이름 없는 노인", text = "무극에 오른 자는 들을 수 있다는 소문. 남서쪽 세상 끝, 구름이 땅에 닿는 곳에 이름 없는 노인이 있다. 그에게서 하늘을 여는 주먹을 얻어라.", goal = { kind = "learn", id = "gaecheon", n = 1 }, reward = { coins = 15000, stats = 800 } },
	{ title = "구름 미궁", text = "천궁 광장의 구름 미궁 문으로 들어가 방들을 넘고 미궁의 주인을 꺾어라. 들어간 사람의 세기에 맞춰 적이 선다.", goal = { kind = "maze", n = 1, at = Vector3.new(72, 4000, -34) }, reward = { coins = 150000, stats = 15000 } },
	{ title = "천층탑 서른 층", text = "마을의 천층탑 서른 층에 올라라. 보스 층마다 두루마리가 기다린다.", goal = { kind = "tower", n = 30, at = Vector3.new(-185, 0, -185) }, reward = { coins = 20000, stats = 1500 } },
	{ title = "허공 균열", text = "허공 균열의 천마 사도 여섯을 꺾고 길을 열어라.", goal = { kind = "kill", id = "apostle", n = 6, at = Vector3.new(-1800, 0, -1850) }, reward = { coins = 20000, stats = 1000 } },
	{ title = "다섯 번째 권법", text = "적마다 잘 듣는 권법이 다르다. 사부를 하나 더 찾아 다섯 번째 권법을 익혀라.", goal = { kind = "learn", n = 5 }, reward = { coins = 25000, stats = 1500 } },
	{ title = "천마", text = "마교의 교주, 천마. 혈교의 뒤에서 강호를 움직이던 자다. 그를 꺾어야 땅의 싸움이 끝난다.", goal = { kind = "boss", id = "cheonma", at = Vector3.new(-1950, 0, -1950) }, reward = { coins = 50000, stats = 3000 } },
	{ title = "깨어난 화염산", text = "천마가 쓰러지자 동쪽 끝 화염산이 깨어났다. 불의 산 아래 염제를 꺾어라.", goal = { kind = "boss", id = "yeomje", at = Vector3.new(2950, 0, -1150) }, reward = { coins = 60000, stats = 3500 } },
	{ title = "모래 왕릉", text = "남쪽 끝 모래 왕릉에서 사왕이 무덤을 박차고 일어났다. 왕릉으로 가 사왕을 다시 눕혀라.", goal = { kind = "boss", id = "sawang", at = Vector3.new(-900, 0, 2930) }, reward = { coins = 70000, stats = 4000 } },
	{ title = "하늘 문지기", text = "북쪽 끝 구름바다 위, 천외봉으로 가는 길을 천문장이 막고 있다.", goal = { kind = "boss", id = "cheonmun", at = Vector3.new(0, 0, -2760) }, reward = { coins = 90000, stats = 5000 } },
	{ title = "뇌정봉의 뇌제", text = "천궁 동쪽 다리 너머 뇌정봉에 벼락을 부리는 뇌제가 있다. 천상의 보스는 천상 재료를 떨어뜨린다. 뇌제를 꺾어라.", goal = { kind = "boss", id = "noeje", at = Vector3.new(720, 4000, -160) }, reward = { coins = 150000, stats = 15000 } },
	{ title = "천존", text = "천궁 북쪽 옥좌대에 하늘의 옥좌를 지키는 천존이 있다. 천상의 주인을 꺾어라.", goal = { kind = "boss", id = "cheonjon", at = Vector3.new(0, 4000, -720) }, reward = { coins = 300000, stats = 40000 } },
	{ title = "반선", text = "사람과 신선의 사이, 반선에 올라라.", goal = { kind = "realm", n = 14 }, reward = { coins = 80000, stats = 4000 } },
	{ title = "등선", text = "구름을 밟고 오르는 등선의 경지에 올라라. 천외천이 멀지 않다.", goal = { kind = "realm", n = 15 }, reward = { coins = 90000, stats = 4500 } },
	{ title = "하늘 밖의 하늘", text = "경지의 끝, 천외천에 올라라. 하늘 밖에 하늘이 있다.", goal = { kind = "realm", n = 16 }, reward = { coins = 100000, stats = 5000 } },
	{ title = "천공 투기장", text = "천궁 광장의 투기장 문 너머, 하늘의 재앙 천겁이 기다린다. 여럿이 함께 들어가 천겁을 쓰러뜨려라.", goal = { kind = "raid", n = 1, at = Vector3.new(-78, 4000, 30) }, reward = { coins = 400000, stats = 60000 } },
	{ title = "천층탑 쉰 층", text = "천층탑 쉰 층에 올라라. 위로 갈수록 몫이 가파르게 붙는다.", goal = { kind = "tower", n = 50, at = Vector3.new(-185, 0, -185) }, reward = { coins = 150000, stats = 8000 } },
	{ title = "태초", text = "천외봉 아래 시원자를 찾아 시험을 넘고 태초신권을 얻어라. 세상이 처음 열리던 그 한 주먹이다.", goal = { kind = "learn", id = "taecho", n = 1 }, reward = { coins = 200000, stats = 10000 } },
	{ title = "정점", text = "태초의 주먹마저 쥐었다면 들어라. 동남쪽 세상 끝 일월대에 해와 달을 두 손에 쥔 권존이 있다. 그를 넘어 일월신권을 얻어라. 그것이 권법의 정점이다.", goal = { kind = "learn", id = "ilwol", n = 1 }, reward = { coins = 500000, stats = 30000 } },
	{ title = "환생", text = "천외천이 끝이 아니다. 환생하면 경지는 처음부터지만 몸은 더 세지고 (얻는 능력치 두 배), 천외천 너머의 경지가 하나씩 열린다. 메뉴에서 환생하라.", goal = { kind = "rebirth", n = 1 }, reward = { coins = 500000 } },
	{ title = "윤회의 공덕", text = "환생할 때마다 공덕 둘이 쌓인다. 능력치 창의 '♻ 환생 특전'에서 공덕으로 특전(체력·피해·흡성·심공·재물운·오성·질풍)을 하나 사라. 특전은 환생해도 남고 언제든 되돌려 다시 고를 수 있다.", goal = { kind = "perk", n = 1 }, reward = { coins = 300000 } },
	{ title = "전생의 그림자", text = "다시 태어난 몸으로 생사경에 닿으면, 지난 삶의 네가 그림자로 나타난다. 능력치 창의 '☯ 윤회의 시련'으로 그림자를 불러 꺾어라. 넘을 때마다 공덕 하나와 천정·두루마리가 따르고 그림자가 환생 권법 하나를 남긴다 (윤회권 · 업화권 · 무상권 · 권왕신권).", goal = { kind = "samsara", n = 1 }, reward = { coins = 1000000, stats = 20000 } },
	{ title = "초월", text = "원래 권법과 그 각성 권법을 숙련 20까지 올리고 천상에서만 나는 재료를 모으면, 숨은 초월의 사부가 시련을 내준다. 매화원 벚꽃 언덕의 천앵선 (매화난무권), 취선 주막 술독 마루의 만취선 (취팔선권), 혈월 제단의 혈월선 (혈마신수), 뇌운 고원 쇠기둥 봉우리의 뇌천선 (벽력신권), 서해 고래 뼈 바위의 고경선 (창해신권), 성운원 관성대의 천성선 (성하신권), 천룡봉 용의 등뼈 바위의 천룡진인 (천룡파천장). 초월 권법(초) 하나를 익혀라. 초 오의(X)는 하늘이 뒤집히는 한 수다.", goal = { kind = "transcend", n = 1 }, reward = { coins = 1000000, stats = 100000 } },
	{ title = "천층탑 백 층", text = "천층탑 백 층에 올라라. 위로 갈수록 은자와 능력치가 가파르게 붙는다.", goal = { kind = "tower", n = 100, at = Vector3.new(-185, 0, -185) }, reward = { coins = 2000000 } },
	{ title = "혼원경", text = "환생한 몸으로 다시 올라 천외천을 넘어라. 혼원경이 열려 있다.", goal = { kind = "realm", n = 17 }, reward = { coins = 1500000, stats = 300000 } },
	{ title = "두 번째 삶", text = "다시 천외천 너머 혼원경에 올라 두 번째로 환생하라. 환생할수록 얻는 능력치가 커져, 다시 오르는 길은 처음보다 훨씬 빠르다.", goal = { kind = "rebirth", n = 2 }, reward = { coins = 2000000 } },
	{ title = "두 번째 그림자", text = "두 번째 삶의 생사경에서 두 번째 그림자가 기다린다. 첫 그림자보다 질기다. 공덕으로 고른 특전을 믿어라.", goal = { kind = "samsara", n = 2 }, reward = { coins = 3000000, stats = 200000 } },
	{ title = "무량경", text = "끝이 없는 경지, 무량경에 올라라.", goal = { kind = "realm", n = 18 }, reward = { coins = 4000000, stats = 800000 } },
	{ title = "세 번째 삶", text = "무량경에 올라 세 번째로 환생하라. 특전을 다시 골라 볼 만하다. 싸움 쪽이든 빨리 오르는 쪽이든.", goal = { kind = "rebirth", n = 3 }, reward = { coins = 5000000 } },
	{ title = "세 번째 그림자", text = "세 번째 그림자는 네 버릇을 안다. 늘 쓰던 기술만 쓰면 막힌다.", goal = { kind = "samsara", n = 3 }, reward = { coins = 8000000, stats = 2000000 } },
	{ title = "태허경", text = "텅 빈 하늘의 경지, 태허경에 올라라. 네 번째 환생이 기다린다.", goal = { kind = "realm", n = 19 }, reward = { coins = 9000000, stats = 1500000 } },
	{ title = "네 번째 삶", text = "태허경에 올라 네 번째로 환생하라. 권왕 자리가 가깝다. 환생은 두 번 더 남았다.", goal = { kind = "rebirth", n = 4 }, reward = { coins = 12000000 } },
	{ title = "마지막 그림자", text = "윤회의 바퀴가 마지막 그림자를 내보낸다. 네 삶을 모두 넘어선 너만이 권왕의 자리에 앉는다.", goal = { kind = "samsara", n = 4 }, reward = { coins = 20000000, stats = 20000000 } },
	{ title = "권왕", text = "네 번의 삶을 넘었다. 이제 권왕에 올라라.", goal = { kind = "realm", n = 20 }, reward = { coins = 50000000 } },
	{ title = "강호의 전설", text = "이제 강호에 네 이름을 모르는 자가 없다. 남은 권법, 숨은 사부, 완전 각성과 승급은 이제 네 뜻대로 걸어가면 된다.", goal = { kind = "done" }, reward = {} },
}

-- 3.9판: 보상을 늘린다. 흑호채부터 은자 ×2.5 · 능력치 ×2, 보스 장에는 심법 두루마리 (뒤로 갈수록 많이)
do
	local from = 0
	for i, ch in ipairs(Config.Story) do
		if ch.title == "흑호채" then
			from = i
		end
	end
	for i, ch in ipairs(Config.Story) do
		local r = ch.reward or {}
		if from > 0 and i >= from then
			if r.coins then
				r.coins = math.floor(r.coins * 2.5)
			end
			if r.stats then
				r.stats = math.floor(r.stats * 2)
			end
		end
		if ch.goal.kind == "boss" then
			r.scrolls = math.clamp(math.floor(i / 8) + 1, 2, 12)
		end
		ch.reward = r
	end
end

-- 3.9판 권법 시험장: 하늘 높이 떠 있는 큰 전투방 (사람끼리는 싸우지 않는다). 작은 목인과 큰 목인, 초당 피해가 보인다
Config.TEST_ROOM = { at = Vector3.new(0, 1200, 0), half = 170 }
-- 3.19.6판: 시험장 안의 반격 코너 (서쪽) 와 데미지 챌린지 (동쪽). 챌린지는 3초 세고 20초 동안 챌린지 목인에게 준 피해를 모두 센다
Config.TEST_CORNERS = { parry = Vector3.new(-110, 0, 40), challenge = Vector3.new(110, 0, 40) }
Config.DMG_CHALLENGE = { countdown = 3, dur = 20 } -- 3.19.7판: 10초 → 20초

-- 큰 볼거리 (지도에도 나온다)
Config.Landmarks = {
	{ id = "colossus", name = "거신상", icon = "🗿", at = Vector3.new(-300, 0, 520) },
	{ id = "skyring", name = "하늘 고리", icon = "⭕", at = Vector3.new(380, 0, 300) },
	{ id = "colosseum", name = "옛 투기장", icon = "🏟", at = Vector3.new(-380, 0, -430) },
	{ id = "crystals", name = "수정 들판", icon = "💎", at = Vector3.new(-1050, 0, -550) },
	{ id = "worldtree", name = "천년 고목", icon = "🌳", at = Vector3.new(380, 0, -1000) },
	{ id = "moon", name = "핏빛 달", icon = "🌕", at = Vector3.new(1000, 0, 1000) },
	{ id = "swordtomb", name = "만검총", icon = "🗡", at = Vector3.new(1300, 0, -1000) },
	{ id = "skybridge", name = "끊어진 하늘다리", icon = "🌉", at = Vector3.new(1400, 0, 1400) },
	{ id = "dragonbones", name = "용의 무덤", icon = "🦴", at = Vector3.new(-1200, 0, -1080) },
	{ id = "volcano", name = "불의 산", icon = "🌋", at = Vector3.new(3080, 0, -700) },
	{ id = "pyramid", name = "사왕의 무덤", icon = "🔺", at = Vector3.new(-900, 0, 3140) },
	{ id = "skyspire", name = "천외봉", icon = "✴", at = Vector3.new(0, 0, -3180) },
	{ id = "sunmoon", name = "일월대", icon = "☀", at = Vector3.new(2500, 0, 2640) },
	{ id = "belltower", name = "천년 종루", icon = "🔔", at = Vector3.new(2700, 0, 900) },
	{ id = "mirrorlake", name = "거울 호수", icon = "🪞", at = Vector3.new(1100, 0, 2500) },
	{ id = "gianthand", name = "거신의 손", icon = "✋", at = Vector3.new(-2500, 0, 1900) },
	{ id = "crater", name = "별똥 분화구", icon = "☄", at = Vector3.new(1100, 0, -2700) },
	{ id = "thousandsteps", name = "천 개의 계단", icon = "🪜", at = Vector3.new(-2700, 0, -2700) },
	-- 2.4판: 허허벌판에 여섯 곳 더
	{ id = "grove", name = "만목원", icon = "🌳", at = Vector3.new(-1700, 0, 1600) },
	{ id = "fallengiant", name = "잠든 석장", icon = "⚔", at = Vector3.new(1900, 0, 1700) },
	{ id = "stonecircle", name = "별바위 고리", icon = "🪨", at = Vector3.new(-1900, 0, -800) },
	{ id = "beacon", name = "옛 봉화대", icon = "🔥", at = Vector3.new(900, 0, -2350) },
	{ id = "hamlet", name = "버려진 마을", icon = "🏚", at = Vector3.new(0, 0, 2250) },
	{ id = "archway", name = "하늘 아치", icon = "🌁", at = Vector3.new(-1400, 0, -2350) },
	-- 3.6판: 아직 비어 있던 바깥 땅에 열 곳 더
	{ id = "pagoda", name = "구층석탑", icon = "🛕", at = Vector3.new(3600, 0, -800) },
	{ id = "lotuspond", name = "연화정", icon = "🪷", at = Vector3.new(-2400, 0, 3100) },
	{ id = "splitrock", name = "일검 바위", icon = "🪨", at = Vector3.new(3700, 0, 200) },
	{ id = "lanternway", name = "천등 회랑", icon = "🏮", at = Vector3.new(1400, 0, 3700) },
	{ id = "oldwall", name = "무너진 장성", icon = "🧱", at = Vector3.new(-700, 0, -3750) },
	{ id = "cranepond", name = "학 연못", icon = "🕊", at = Vector3.new(450, 0, -3750) },
	{ id = "turtlestele", name = "귀부 비석", icon = "🐢", at = Vector3.new(2100, 0, -3700) },
	{ id = "oldmine", name = "버려진 광산", icon = "⛏", at = Vector3.new(3700, 0, -1800) },
	{ id = "lonepine", name = "선인송", icon = "🌲", at = Vector3.new(-2200, 0, -3750) },
	{ id = "sundial", name = "해시계 광장", icon = "🕰", at = Vector3.new(3200, 0, 3300) },
}
-- 3.6판 숨은 것들 (지도에 나오지 않는다). 찾으면 한 번씩 몫이 있다
Config.CAIRNS = {
	Vector3.new(-3500, 0, -600), Vector3.new(3300, 0, 1800), Vector3.new(-300, 0, -3550), Vector3.new(1800, 0, 3950),
	Vector3.new(-3800, 0, 2600), Vector3.new(1650, 0, -3300), Vector3.new(650, 0, 1950),
}
Config.EGGS = {
	cairnEach = { coins = 7777 }, -- 돌탑 하나
	cairnAll = { coins = 777777, scrolls = 7 }, -- 일곱 모두
	cat = { at = Vector3.new(2700, 0, 900) + Vector3.new(-8, 0, 18.6), potions = 3 }, -- 천년 종루 아래 낮잠 자는 고양이
	sword = { at = Vector3.new(-4050, 0, 4050), pulls = 100, coins = 1000000 }, -- 세상 끝 바위에 박힌 검 (백 번 당기면)
	well = { at = Vector3.new(0, 0, 2250), cost = 1000, jackpot = 100000 }, -- 버려진 마을의 소원 우물
	ducks = { at = Vector3.new(1100, 0, 2500) + Vector3.new(40, 0, 30), scrolls = 1 }, -- 거울 호수의 오리 가족
	-- 3.15판: 세상 끝 벼랑 너머 숨은 정원 (무너지는 돌길로만 닿는다). 처음 상자를 열 때 한 번
	edge = { cliff = Vector3.new(0, 0, 4780), garden = Vector3.new(0, 128, 5080), coins = 3000000, gems = 500, scrolls = 7 },
}
-- 3.21판 지옥 입구: 환생 3 이후, 세상 남동쪽 맨 끝의 희미한 풀을 밟으면 땅 밑 저승 방으로 떨어진다.
--   사신에게 은자를 내고 방 안의 원혼 셋을 달래면 사슬이 풀려 큰 포탈이 붉은 오라를 뿜는다 (지옥 맵은 다음 판)
Config.HELL = {
	rebirth = 3, -- 이 환생부터 풀이 밟힌다
	grass = Vector3.new(4880, 0, 4880), -- 희미한 풀 (지상)
	room = Vector3.new(4880, -320, 4880), -- 땅 밑 저승 방 가운데 (바닥 높이)
	cost = 2000000, -- 사신에게 낼 은자 (한 번). 3.49판: 500만 → 200만 (3.44판 은자 경제에 맞춰: 태허경 사냥 약 2시간)
	wisps = 3, -- 달래야 할 원혼
}
-- 3.29판 신 삼재권의 길: 세상 북서쪽 맨 끝, 지옥 입구의 정반대 자리에 사람 모양 돌이 서 있다. 환생 다섯 번 + 은자를 바치면 땅 밑 어두운 동굴로 간다.
-- 동굴의 제단 대좌 셋에 극 권법을 하나씩 장착해 기운을 보내면 (셋 모두) 컷씬과 함께 신 삼재권을 얻는다
Config.SINROAD = {
	rebirth = 5,
	cost = 9990000,
	statue = Vector3.new(-4880, 0, -4880), -- 사람 모양 돌 (지상)
	room = Vector3.new(-4880, -320, -4880), -- 땅 밑 어두운 동굴 가운데 (바닥 높이)
}
-- 적은 마을에서 멀수록 세다: 250칸 넘으면 100칸마다 한 단계
function Config.enemyLevel(home: Vector3): number
	local d = Vector3.new(home.X, 0, home.Z).Magnitude
	-- 지옥: 구역마다 정해진 단계 (천상 끝보다 높다)
	if Config.HELL and Config.HELL.y and home.Y > Config.HELL.y - 300 then
		local z = (Config :: any).hellZoneAt(home)
		return 80 + (z and z.level or 0) * 10
	end
	-- 천상계: 가운데 천궁에서 멀수록, 땅의 끝보다도 높다
	if Config.SKY and home.Y > Config.SKY.y - 300 then
		return 26 + math.floor(d / 60)
	end
	return 1 + math.floor(math.max(0, d - 250) / 100)
end
Config.MASTER_RANGE = 26 -- 사부 곁 이만큼 안에서 배운다
-- 1.4판: 사부의 시험 (분신과 겨루는 대신 사부마다 다른 시험). 각성 시련과 권존의 일월 시련은 그대로
--   deflect = 사부의 공격을 흘려 내기 (F), survive = 사부와 제자들 사이에서 버티기, disciples = 제자들이 세 번 몰려온다 (마지막은 수제자)
Config.TRIAL_KIND = {
	-- 2.1판: 흘리기 시험은 취팔선권의 사부만 낸다 (다른 사부는 버티기나 제자 연무)
	taeheo = "survive", geumgang = "survive", maehwa = "disciples", cheonryong = "disciples", muyeong = "disciples", byeokryeok = "survive",
	chwi = "deflect", changhae = "disciples", yeolhwa = "disciples", pungsin = "disciples", gaecheon = "survive", taecho = "survive",
	yeonggeop = "survive", agong = "survive", unryu = "disciples", seongha = "disciples",
	-- 3.19판 새 권법
	cheolsae = "disciples", yeokryu = "deflect", jilpung = "disciples", sanak = "survive", binghon = "disciples", cheonok = "survive", cheonjong = "survive", myeonggyeong = "deflect",
}
-- need = 해내야 할 수 (버티기는 초), time = 제한 시간 (초). 궁극의 권법(trialHp가 있는 권법)은 1.5배
Config.TRIAL_KINDS = {
	deflect = { icon = "🌊", title = "흘리기 시험", need = 6, time = 120,
		ask = "나를 쓰러뜨릴 필요는 없다. 흘려라. 내 주먹이 닿기 직전, 머리 위에 F가 번쩍일 때 F를 눌러라. %d번 흘려 내면 제자로 받아 주마.", goal = "F가 번쩍이면 F! 사부의 공격을 흘려라" },
	survive = { icon = "⏳", title = "버티기 시험", need = 45, time = 45,
		ask = "%d초를 버텨라. 나와 내 제자들이 한꺼번에 덤빈다. 쓰러지지만 않으면 된다.", goal = "쓰러지지 말고 버텨라" },
	disciples = { icon = "👥", title = "제자 연무", need = 3, time = 180,
		ask = "내 제자들을 넘어 보아라. %d번 몰려온다. 마지막은 수제자다.", goal = "몰려오는 제자들을 꺾어라" },
}
-- 3.17.6판: 초반 권법 (상급 권법의 사부)은 시험이 쉽다. 해낼 수가 적고 사부·제자가 약하다
--   need: 흘리기 6 → 4번 · 버티기 45 → 30초 · 제자 연무 세 번 → 두 번 (제자 둘 → 수제자)
--   power: 사부·제자의 세기 배율 (내 전투력 기준, 보통 0.85 → 0.6), hit: 사부·제자가 주는 피해 배율
Config.EASY_TRIAL = {
	styles = { taeheo = true, geumgang = true, maehwa = true, muyeong = true, byeokryeok = true, chwi = true, unryu = true, cheolsae = true, yeokryu = true, jilpung = true },
	need = { deflect = 4, survive = 30, disciples = 2 },
	power = 0.7,
	hit = 0.65,
}
function Config.trialEasy(styleId: string): boolean
	return Config.EASY_TRIAL.styles[styleId] == true
end
function Config.trialNeed(styleId: string): (string, number)
	local kind = Config.TRIAL_KIND[styleId] or "duel"
	local K = Config.TRIAL_KINDS[kind]
	if not K then
		return "duel", 1
	end
	if Config.trialEasy(styleId) and Config.EASY_TRIAL.need[kind] then
		return kind, Config.EASY_TRIAL.need[kind]
	end
	local st = Config.STYLE_BY_ID[styleId]
	local mul = (st and st.trialHp) and 1.5 or 1
	return kind, math.floor(K.need * mul + 0.5)
end
Config.WORLD_HALF = 6200 -- 세상 끝 (가운데에서). 1.8판: 바깥 네 귀퉁이의 새 땅까지. 3.15판: 4400 → 5200 (남쪽 세상 끝 벼랑 · 동쪽 끝 협곡)
-- 마을에서 각 곳으로 가는 흙길 (꺾이는 점들)
Config.Roads = {
	-- 1.8판: 세상 끝 네 땅으로
	{ Vector3.new(2850, 0, -1450), Vector3.new(3050, 0, -2100), Vector3.new(3150, 0, -2700) },
	{ Vector3.new(-2070, 0, 300), Vector3.new(-2500, 0, 700), Vector3.new(-2850, 0, 1100) },
	{ Vector3.new(2070, 0, 500), Vector3.new(2600, 0, 1200), Vector3.new(2950, 0, 1800) },
	{ Vector3.new(-2100, 0, -2100), Vector3.new(-2500, 0, -2600), Vector3.new(-2850, 0, -2900) },
	{ Vector3.new(-238, 0, 0), Vector3.new(-1000, 0, 0) },
	{ Vector3.new(238, 0, 0), Vector3.new(560, 0, 0) },
	{ Vector3.new(0, 0, -238), Vector3.new(0, 0, -740) },
	{ Vector3.new(0, 0, 238), Vector3.new(0, 0, 640) },
	{ Vector3.new(-238, 0, 0), Vector3.new(-300, 0, -70), Vector3.new(-650, 0, -560) },
	{ Vector3.new(238, 0, 0), Vector3.new(300, 0, -70), Vector3.new(650, 0, -560) },
	{ Vector3.new(300, 0, -70), Vector3.new(272, 0, -262) }, -- 상급 수련장으로
	{ Vector3.new(0, 0, 238), Vector3.new(-90, 0, 290), Vector3.new(-600, 0, 600) },
	{ Vector3.new(0, 0, 238), Vector3.new(90, 0, 290), Vector3.new(600, 0, 600) },
	{ Vector3.new(238, 0, 0), Vector3.new(400, 0, -280), Vector3.new(890, 0, -280) },
	{ Vector3.new(600, 0, 600), Vector3.new(840, 0, 560), Vector3.new(960, 0, 900) },
	-- 바깥 다섯 땅으로
	{ Vector3.new(0, 0, -740), Vector3.new(260, 0, -720), Vector3.new(260, 0, -1250), Vector3.new(0, 0, -1380) },
	{ Vector3.new(0, 0, 810), Vector3.new(0, 0, 1210) },
	{ Vector3.new(1000, 0, -130), Vector3.new(1180, 0, 0), Vector3.new(1380, 0, 0) },
	{ Vector3.new(-1000, 0, 0), Vector3.new(-1380, 0, 0) },
	{ Vector3.new(1700, 0, -430), Vector3.new(1700, 0, -1400) },
	{ Vector3.new(-1380, 0, 0), Vector3.new(-1450, 0, -700), Vector3.new(-1500, 0, -1400) },
	{ Vector3.new(-600, 0, 600), Vector3.new(-850, 0, 850), Vector3.new(-1100, 0, 1060) },
	-- 더 바깥 세 땅으로
	{ Vector3.new(2070, 0, -100), Vector3.new(2420, 0, -420), Vector3.new(2650, 0, -800) },
	{ Vector3.new(0, 0, 1210), Vector3.new(-250, 0, 1950), Vector3.new(-650, 0, 2420), Vector3.new(-860, 0, 2700) },
	{ Vector3.new(0, 0, -1380), Vector3.new(-120, 0, -2000), Vector3.new(-40, 0, -2460), Vector3.new(0, 0, -2650) },
	-- 서해 남쪽 바닷가 창해각으로
	{ Vector3.new(-1380, 0, 0), Vector3.new(-1500, 0, 560), Vector3.new(-1700, 0, 860) },
	-- 붉은 황야 동쪽 염화단으로
	{ Vector3.new(2070, 0, -100), Vector3.new(2300, 0, 140) },
}

Config.ENEMY_DMG = 1.35 -- 적의 공격이 아프다 (막고 흘리지 않으면 버티기 어렵다)
-- 베타 8: 적은 훨씬 질기고 (체력 ×2.2, 멀수록 더), 후반 적의 피해는 크게 줄였다 (오래 겨루는 싸움)
Config.ENEMY_HP = 2.2
Config.BOSS_HP_FINAL = 0.85 -- 3.99.67판: 모든 보스의 체력을 마지막에 이만큼 (전투력 숫자는 그대로)
Config.ENEMY_BOSS_HP = 1.9 -- 3.25판: 0.54 → 1.08, 3.25.2판: → 1.9 (보스에 존재감이 없었다: 처음의 3.5배). 아래 BOSS_POWER_RATIO도 같이 -- 1.0판: 1.6 → 1.35 (보스 체력 조금 낮춤). 2.7.1판: 모든 보스 체력 60% 줄임 (1.35 → 0.54)
Config.ENEMY_HP_LEVEL = 0.35 -- 단계마다 체력 +35%
Config.ENEMY_DMG_LEVEL = 0.12 -- 단계마다 피해 +12%
Config.ENEMY_DMG_MULT_POW = 0.6 -- 후반 땅의 겹 배율(mult)은 피해에 이만큼의 거듭제곱으로만 (×14 → ×4.9)
-- 전투력: 피해 배율과 체력으로 잰다. 차이가 크면 약한 쪽의 공격은 통하지 않는다
function Config.playerPower(dmgMult: number, maxHp: number): number
	return math.floor(100 * math.sqrt(math.max(0.01, dmgMult) * math.max(1, maxHp) / 100))
end
-- 3.2.7판: 적 전투력이 기술의 세기를 보지 않아, 한 방이 센 적 (흑영 자객·철갑 무사·독수 자객·혈교 장로 같은 정예)은 숫자보다 훨씬 셌다.
-- 들판의 적은 그 적 기술의 초당 피해를 보통 적 (산적 도객·혈교도, 7.1)에 견줘 전투력에 곱한다 (약한 적은 깎지 않는다: 1~2.5배)
-- 보스·분신 (duel)은 그대로 (보스는 따로 졸병에 맞춘다)
Config.MOVE_DPS_REF = 7.1
local moveFactorCache: { [any]: number } = {}
function Config.enemyMoveFactor(def: any, boss: boolean?): number
	if boss or def.duel or def.dummy then
		return 1
	end
	local cached = moveFactorCache[def]
	if cached then
		return cached
	end
	local tot, n = 0, 0
	for _, mv in ipairs(def.moves or {}) do
		local d = 0
		for _, h in ipairs(mv.hits or {}) do
			d += h.dmg or 0
		end
		tot += d / ((mv.dur or 1) + 0.9)
		n += 1
	end
	local k = n > 0 and math.clamp(tot / n / Config.MOVE_DPS_REF, 1, 2.5) or 1
	moveFactorCache[def] = k
	return k
end
function Config.enemyPower(dmgMult: number, hp: number, boss: boolean?): number
	return math.floor(100 * math.sqrt((dmgMult / Config.ENEMY_DMG) * math.max(1, hp) / (120 * Config.ENEMY_HP)) * (boss and 1.5 or 1))
end
-- 내 전투력 ÷ 적 전투력: soft 넘으면 덜 아프고, steady 넘으면 끄떡없고 (경직·균형 없음), immune 넘으면 호신강기에 튕겨 나간다
-- 3.19.6판: 호신강기는 4배 → 6배, 그리고 졸병에게만 (보스의 공격은 아무리 약해도 튕겨 내지 못한다)
Config.POWER_GAP = { soft = 1.6, steady = 2.5, immune = 6 }
function Config.powerGap(ratio: number, boss: boolean?): (number, boolean, boolean)
	local G = Config.POWER_GAP
	if ratio >= G.immune and not boss then
		return 0, true, true
	elseif ratio >= G.steady then
		return 0.2, true, false
	elseif ratio >= G.soft then
		return 0.5, false, false
	end
	return 1, false, false
end
-- 3.84판 권법 인플레이션: 후반 플레이어는 등급 말고도 각성 (×1.55) · 숙련 20 · 깨달음 · 심법 · 환생 특전으로 계산보다 훨씬 세다.
-- 그 땅의 적 (그 경지의 적 전투력으로 가른다) 체력 · 피해를 그만큼 키운다. 경지 번호 → { 체력, 피해 }
-- 3.99.33판: 제작소 권법 (신 · 권왕 + 정련 30%) · 비급 권법 · 별 단계로 후반이 다시 세져 사경 (9) 부터 한 번 더 키운다
--   사경 ~ 생사경 체력 ×1.1, 신화경 ~ 천인합일 체력 ×1.2 · 피해 ×1.05, 무극부터 체력 ×1.3 · 피해 ×1.12
Config.INFLATION = {
	{ 1, 1 }, { 1, 1 }, { 1, 1 }, { 1, 1 }, { 1.1, 1 }, { 1.1, 1 }, { 1.12, 1 }, { 1.15, 1 },
	{ 1.43, 1.08 }, { 1.49, 1.08 }, { 1.68, 1.16 }, { 1.74, 1.16 },
	{ 2.15, 1.29 }, { 2.21, 1.29 }, { 2.28, 1.32 }, { 2.34, 1.34 },
	{ 2.47, 1.37 }, { 2.47, 1.37 }, { 2.54, 1.4 }, { 2.6, 1.4 }, { 2.6, 1.4 }, { 2.6, 1.4 },
}
-- 3.87판 이승 · 천상 · 지옥의 세기 차이 (같은 경지 적이라도 하늘은 더, 지옥은 훨씬 세다). 지옥 보스는 모든 보스 가운데 가장 세다
Config.AREA = {
	sky = { hp = 1.25, dmg = 1.15 },
	hell = { hp = 1.6, dmg = 1.3, bossHp = 1.8, bossDmg = 1.3 },
}
-- 3.87판: 후반 보스가 한 방에 쓰러졌다. 보스 체력을 그 보스 경지에 맞춰 (사경부터 ×1.5, 무극부터 ×3)
function Config.bossHpMult(realm: number): number
	return realm >= 13 and 3 or (realm >= 9 and 1.5 or 1)
end
function Config.enemyRealm(power: number): number
	local idx = 1
	for i = 1, 22 do
		if power >= Config.realmRefPower(i) * 0.9 then
			idx = i
		end
	end
	return idx
end
Config.MAX_ATTACKERS = 2 -- 한 사람을 한꺼번에 치는 적은 둘까지 (나머지는 둘레를 돌며 틈을 본다)
-- 3.83판 초반 보호: 처음 삶에서 경지가 낮을 때 졸병 (보스 말고) 의 피해를 줄인다 (삼류 ×0.55 → 초절정 ×1).
-- 일류까지는 졸병이 한 번에 하나씩만 덤빈다. 전투력이 비슷해도 기술 · 숙련이 없는 초반에 졸병 무리가 너무 셌다
Config.EARLY_SHIELD = { upto = 7, from = 0.55, soloUpto = 3 }
function Config.earlyShield(realm: number?, rebirth: number?): number
	local E = Config.EARLY_SHIELD
	if (rebirth or 0) > 0 or not realm or realm >= E.upto then
		return 1
	end
	return E.from + (1 - E.from) * (math.max(1, realm) - 1) / (E.upto - 1)
end
Config.NO_RED_LEVEL = 3 -- 이 단계 이하의 약한 적은 붉은 공격(막을 수 없는 공격)을 쓰지 않는다
Config.ENEMY_ACTIVE_RANGE = 170 -- 이 안에 사람이 있어야 적이 움직인다
Config.ENEMY_RESPAWN = 25
-- 3.102.46판: 초반 사냥터 졸병은 빨리 다시 나온다 (진에 2~3마리뿐이라 스무 마리 장이 한참 걸렸다)
Config.ENEMY_RESPAWN_EARLY = 10
Config.EARLY_ENEMIES = { thug = true, bandit = true, spearman = true, brute = true, assassin = true, ironguard = true, marauder = true, lancer = true }

-- 비무대 (마을 안). 위에 선 사람끼리만 서로 때릴 수 있다
Config.RING = { center = Vector3.new(0, 0, 90), size = 56, height = 3 }

-- 수련 자리 (종류, 자리)
Config.TrainingSpots = {
	{ kind = "rock", at = Vector3.new(-60, 0, -40) },
	{ kind = "rock", at = Vector3.new(-80, 0, -40) },
	{ kind = "dummy", at = Vector3.new(60, 0, -40) },
	{ kind = "dummy", at = Vector3.new(80, 0, -40) },
	{ kind = "waterfall", at = Vector3.new(560, 0, -10) },
	{ kind = "waterfall", at = Vector3.new(580, 0, 15) },
	{ kind = "mabo", at = Vector3.new(-105, 0, -15) },
	{ kind = "mabo", at = Vector3.new(-105, 0, 5) },
	{ kind = "ironpalm", at = Vector3.new(105, 0, -15) },
	{ kind = "ironpalm", at = Vector3.new(105, 0, 5) },
	{ kind = "breathing", at = Vector3.new(372, 0, 306) },
	{ kind = "breathing", at = Vector3.new(388, 0, 294) },
	{ kind = "simma", at = Vector3.new(-380, 0, -430) },
	-- 상급 수련장 (마을 북동쪽 밖)
	{ kind = "geumjong", at = Vector3.new(300, 0, -300) },
	{ kind = "geumjong", at = Vector3.new(300, 0, -360) },
	{ kind = "cheongeun", at = Vector3.new(360, 0, -300) },
	{ kind = "cheongeun", at = Vector3.new(360, 0, -360) },
	{ kind = "jucheon", at = Vector3.new(330, 0, -270) },
	{ kind = "jucheon", at = Vector3.new(330, 0, -390) },
	{ kind = "heogong", at = Vector3.new(270, 0, -330) },
	{ kind = "heogong", at = Vector3.new(390, 0, -330) },
	-- 천궁의 천상 수련 (천상계 높이)
	{ kind = "cheonsang", at = Vector3.new(55, 4000, 55) },
	{ kind = "cheonsang", at = Vector3.new(-55, 4000, -55) },
}
Config.SPAWN = Vector3.new(0, 4, -20)
-- 3.16.4판: 강호 곳곳의 주막. 주막 앞 탁자에서 T를 누르면 쉬고 (체력·내공 가득), 그 주막이 '깨어날 곳'이 된다.
-- 쓰러지거나 다시 들어오면 마지막으로 쉰 주막 앞에서 일어난다 (천상에서 쓰러지면 천궁). face = 주막 앞 (길 쪽)
Config.JUMAK = {
	{ id = "village", name = "청운 마을 객잔", at = Config.INN_AT, village = true },
	{ id = "maple", name = "단풍산 길목 주막", at = Vector3.new(3167, 0, -2574), face = Vector3.new(-0.99, 0, -0.16) },
	{ id = "tea", name = "차밭 언덕 주막", at = Vector3.new(-2546, 0, -2689), face = Vector3.new(-0.65, 0, 0.76) },
	{ id = "mushroom", name = "버섯 숲 어귀 주막", at = Vector3.new(2847, 0, 1699), face = Vector3.new(0.86, 0, -0.5) },
	{ id = "stone", name = "석림 길가 주막", at = Vector3.new(-2809, 0, 994), face = Vector3.new(0.75, 0, 0.66) },
	{ id = "cloudsea", name = "운해 길목 주막", at = Vector3.new(-94, 0, -2375), face = Vector3.new(0.99, 0, 0.17) },
	{ id = "sand", name = "모래 왕릉 가는 길 주막", at = Vector3.new(-542, 0, 2350), face = Vector3.new(-0.76, 0, -0.65) },
	{ id = "flame", name = "불 제단 아래 주막", at = Vector3.new(2324, 0, -385), face = Vector3.new(0.67, 0, 0.74) },
	{ id = "rift", name = "균열 고개 주막", at = Vector3.new(-1513, 0, -1048), face = Vector3.new(1, 0, -0.07) },
	{ id = "wind", name = "바람 언덕 주막", at = Vector3.new(-1000, 0, 925), face = Vector3.new(0.64, 0, 0.77) },
	{ id = "bandit", name = "산채 아랫마을 주막", at = Vector3.new(298, 0, -1144), face = Vector3.new(-1, 0, 0) },
}
Config.JUMAK_BY_ID = {}
for _, j in ipairs(Config.JUMAK) do
	Config.JUMAK_BY_ID[j.id] = j
end
-- 주막 앞에서 일어나는 자리
function Config.jumakSpawn(j: any): CFrame
	if j.village then
		return CFrame.new(Config.SPAWN)
	end
	local face = j.face.Unit
	local at = j.at + face * 13 + Vector3.new(0, 4, 0)
	return CFrame.lookAt(at, at + face)
end

------------------------------------------------------------------------
-- 상점 (마을)
------------------------------------------------------------------------
Config.Shop = {
	-- 3.44판: 값은 경지에 맞춰 오른다 (scale). 후반에도 은자를 쓸 곳이 되게
	{ id = "potion", name = "금창약", icon = "🧪", desc = "체력 40% 회복 (H키, 최대 5개)", cost = 40, max = 5, scale = true },
	{ id = "elixir", name = "소환단", icon = "💊", desc = "5분 동안 수련 효과 2배 (만물상에서는 한 시간까지 쌓인다)", cost = 250, scale = true },
	{ id = "pill", name = "대환단", icon = "🔮", desc = "모든 능력치가 오른다 (영구, 경지에 맞춰 커진다). 경지마다 다섯 알까지, 살수록 비싸진다", cost = 1500, scale = true },
	-- 3.84판: 만물상이 허전했다. 싸움에 쓰는 소모품 다섯 (값은 경지에 맞춰 오른다)
	{ id = "chiPill", name = "내공단", icon = "🌀", desc = "내공이 바로 가득 찬다 (한 번 먹으면 1분 뒤에 다시)", cost = 150, scale = true },
	{ id = "rage", name = "폭혈단", icon = "🩸", desc = "10분 동안 주는 피해 +15% (사면 시간이 늘어난다, 최대 1시간)", cost = 350, scale = true, buff = "dmg" },
	{ id = "ironPill", name = "철갑환", icon = "🛡", desc = "10분 동안 받는 피해 -15% (사면 시간이 늘어난다, 최대 1시간)", cost = 350, scale = true, buff = "def" },
	{ id = "fortune", name = "복전부", icon = "🧧", desc = "10분 동안 적에게서 얻는 은자 +30% (최대 1시간)", cost = 250, scale = true, buff = "coin" },
	{ id = "recall", name = "귀환부", icon = "🏮", desc = "마지막으로 쉰 주막 (없으면 청운 마을) 으로 바로 돌아간다 (싸우는 중엔 못 쓴다)", cost = 25, scale = true },
}
-- 3.84판 소모품의 효과 (buff 가 있는 것: 10분씩, 최대 1시간)
-- 3.96판: 복전부 +25% → +30% · 값 300 → 250 (10분 사냥 몫보다 값이 거의 같아 살 까닭이 없었다). 내공단 1분에 한 번 · 소환단은 만물상에서 한 시간까지
Config.SHOP_BUFF = { dmg = 1.15, def = 0.85, coin = 1.3, dur = 600, max = 3600, chiCd = 60, elixirMax = 3600 }
-- 3.44판 은자의 잣대: 그 경지에서 졸병을 사냥해 버는 은자가 이만큼씩 커진다 (삼류 1 → 허무경 약 744). 경지에 맞춰 오르는 값은 모두 이것으로
-- 3.102.25판: 신화경 (11) 부터는 1.37배씩이 실제 사냥 은자보다 훨씬 빨리 올라, 생사경 ~ 허무경에선 금창약 하나에 졸병 일곱 마리가 들었다.
-- 실제 졸병 은자 (그 경지 땅 한 마리 ÷ 42, 붉은 황야 · 북방 설산 무렵과 같은 몫) 에 맞춘 표로 바꾼다. 생사경 (10) 까지는 그대로
local COIN_SCALE_LATE = { [11] = 18, [12] = 22, [13] = 25, [14] = 28, [15] = 36, [16] = 46, [17] = 70, [18] = 80, [19] = 90, [20] = 110, [21] = 135, [22] = 165 }
function Config.coinScale(realmIdx: number): number
	local r = math.clamp(math.floor(realmIdx or 1), 1, 22)
	return COIN_SCALE_LATE[r] or 1.37 ^ (r - 1)
end
function Config.shopCost(item: any, realmIdx: number): number
	return item.scale and math.floor(item.cost * Config.coinScale(realmIdx)) or item.cost
end
-- 대환단 한 알: 그 경지 기준 적 스무 마리를 쓰러뜨린 만큼의 능력치 (넷으로 나눠). 값 (약 13분 사냥한 은자) 에 비해 사냥 시간의 약 1/4을 더 얻는다
-- 3.95판 대환단: 한 알이 그 경지 구간 (다음 경지까지 필요한 능력치) 의 일정 몫. 경지마다 다섯 알, 살수록 1.6배 비싸진다
-- (예전엔 한 알이 구간의 25~35% 인데 값은 경지마다 1.37배만 올라, 후반에 은자를 모아 두면 몇 초 만에 능력치가 두 배가 됐다)
-- 한 알 몫은 초반엔 크고 경지가 오를수록 줄어든다: 구간의 25% × 0.8^(경지-1), 적어도 1% (삼류 25% · 절정 10% · 생사경 3.4% · 등선 이후 1%)
-- 3.99.17판: 0.25 → 0.1 · 0.8 → 0.85 · 바닥 1% → 0.4%. 다섯 알 합이 어느 경지에서도 다음 경지까지의 절반을 넘지 않게
-- (초반엔 다섯 알로 경지가 오르고, 오른 경지에서 또 다섯 알을 사 연달아 오를 수 있었다)
Config.PILL = { first = 0.1, decay = 0.85, floor = 0.004, max = 5, step = 1.6 }
function Config.pillFrac(realmIdx: number): number
	local P = Config.PILL
	return math.max(P.floor, P.first * P.decay ^ (math.max(1, math.floor(realmIdx or 1)) - 1))
end
function Config.pillStats(realmIdx: number): number
	local i = math.clamp(math.floor(realmIdx or 1), 1, #Config.Realms)
	local R = Config.Realms
	local gap
	if i < #R then
		gap = R[i + 1].need - R[i].need
	else
		gap = R[i].need - R[i - 1].need
	end
	return math.max(1, math.floor(gap * Config.pillFrac(i) / #Config.Stats))
end
function Config.pillCost(realmIdx: number, bought: number): number
	return math.floor(Config.shopCost(Config.SHOP_BY_ID.pill, realmIdx) * Config.PILL.step ^ math.max(0, bought))
end
Config.SHOP_BY_ID = {}
for _, it in ipairs(Config.Shop) do
	Config.SHOP_BY_ID[it.id] = it
end
Config.POTION_HEAL = 0.4

------------------------------------------------------------------------
-- 심법 (내공 수련서): 두루마리나 은자로 뽑는다. 세 칸에 끼우면 늘 효과가 있다
-- 등급이 높을수록 효과가 크다. 같은 심법을 더 높은 등급으로 뽑으면 바뀌고 낮거나 같으면 은자로 돌려받는다
------------------------------------------------------------------------
Config.MANUALS = {
	{ id = "cheolgol", name = "철골공", icon = "🦴", stat = "hp", base = 0.04, desc = "최대 체력" },
	{ id = "pagoe", name = "파괴심법", icon = "💥", stat = "dmg", base = 0.03, desc = "주는 피해" },
	{ id = "hoche", name = "금강호체공", icon = "🛡", stat = "def", base = 0.025, desc = "받는 피해 감소" },
	{ id = "jilpung", name = "질풍심법", icon = "🍃", stat = "speed", base = 0.025, desc = "이동 속도" },
	{ id = "ungi", name = "운기심법", icon = "🌀", stat = "chi", base = 0.06, desc = "내공 회복" },
	{ id = "jipjung", name = "집중심법", icon = "🎯", stat = "cd", base = 0.045, desc = "기술 대기 감소" }, -- 2.1판: 2.5% → 4.5% (혈기공은 빠졌다)
	{ id = "ohui", name = "오의심법", icon = "✴", stat = "ult", base = 0.05, desc = "오의 피해" },
}
Config.MANUAL_BY_ID = {}
for _, m in ipairs(Config.MANUALS) do
	Config.MANUAL_BY_ID[m.id] = m
end
-- 등급: rate = 뽑힐 확률, mult = 효과 배율
Config.MANUAL_RARITY = {
	{ name = "일반", rate = 0.55, mult = 1, color = Color3.fromRGB(200, 200, 200) },
	{ name = "희귀", rate = 0.28, mult = 2, color = Color3.fromRGB(110, 190, 255) },
	{ name = "영웅", rate = 0.12, mult = 3.5, color = Color3.fromRGB(200, 120, 255) },
	{ name = "전설", rate = 0.045, mult = 5.5, color = Color3.fromRGB(255, 200, 80) },
	{ name = "신화", rate = 0.004, mult = 8, color = Color3.fromRGB(255, 110, 90) },
	{ name = "천상", rate = 0.001, mult = 12, color = Color3.fromRGB(150, 245, 255), heavenly = true },
}
-- 뽑기: 두루마리 하나 또는 은자. 60번 안에 전설 이상이 한 번은 나온다 (천장)
-- 천장에서는 전설 88% · 신화 10% · 천상 2%
Config.MANUAL_DRAW = { coins = 30000, pity = 60, slots = 3, refund = 4000 }
-- 3.44판: 은자로 뽑는 값도 경지에 맞춰 (생사경까지는 3만 그대로, 그 뒤로 은자 잣대만큼)
function Config.manualCoins(realmIdx: number): number
	return math.floor(Config.MANUAL_DRAW.coins * math.max(1, Config.coinScale(realmIdx) / Config.coinScale(12)))
end
function Config.manualValue(id: string, rarity: number): number
	local m = Config.MANUAL_BY_ID[id]
	local r = Config.MANUAL_RARITY[rarity]
	return (m and r) and m.base * r.mult or 0
end

------------------------------------------------------------------------
-- 천층탑: 마을 북서쪽의 탑. 하늘의 시련장에서 한 층씩 오른다 (층마다 적이 세진다, 열 층마다 보스)
------------------------------------------------------------------------
Config.TOWER = {
	enter = Vector3.new(-185, 0, -185), -- 마을 안 탑 입구
	arena = Vector3.new(-1700, 1800, 1700), -- 첫 시련장 (사람마다 옆으로 비켜 놓는다)
	slotGap = 520, -- 3.99.10판: 360 → 520 (시련장이 넓어졌다)
	slots = 10,
	radius = 200, -- 3.99.10판: 46 → 80 (좁았다). 3.99.65판: 80 → 160 (아직 좁았다). 3.99.66판: 160 → 200. 열 층마다 무대가 바뀐다
	-- 3.99.10판: 층의 갈래 (보스 층이 아닐 때): 10층 단위로 3 · 7번째 층은 졸병 떼 (약하고 많다), 5번째 층은 정예 하나 (크고 질기다)
	swarm = { at = { 3, 7 }, n = 12, power = 0.4 }, -- 3.99.65판: 넓어진 만큼 떼를 8 → 12 (하나하나는 0.45 → 0.4)
	elite = { at = { 5 }, power = 2.2, hp = 3, scale = 1.5 },
	bossEvery = 10,
	-- 층의 세기는 정해져 있다 (누가 오르든 같다): 1층 전투력 60, 층마다 ×1.07 (1.9.1판: ×1.06 → ×1.07, 위로 갈수록 더 가파르게)
	-- (10층 약 110 · 50층 약 1,640 · 80층 약 12,000 · 100층 약 48,000 · 120층 약 190,000 · 150층 약 1,440,000)
	powerStart = 60,
	powerGrowth = 1.07,
	bossPower = 1.3, -- 보스 층은 전투력 ×1.3, 체력 ×2.5
	coins = 60, -- 층마다 은자 (× 층)
	scrollEvery = 5, -- 최고 기록을 새로 넘을 때, 다섯 층마다 두루마리 하나 (열 층마다 둘 더)
	-- 2.7.6판: 후반 보상. 51층부터 은자가 층마다 ×1.04로 붙고 보스 층을 처음 넘으면 그 층 적 bestStats마리 몫의 능력치와 천정
	coinGrowth = 1.04,
	bestStats = 8,
	bestGems = 10,
	bestGemsPerFloor = 0.5,
	bands = {
		{ 1, { "thug", "bandit" } },
		{ 6, { "bandit", "spearman", "brute" } },
		{ 11, { "assassin", "brute", "ironguard" } },
		{ 21, { "ironguard", "shadowblade", "cultist" } },
		{ 31, { "cultelder", "marauder", "lancer" } },
		{ 41, { "riftling", "voidwalker", "stonegolem" } },
		{ 51, { "flameimp", "sandwraith", "magmabrute" } },
		{ 61, { "apostle", "tombguard", "starblade", "skyguard" } },
	},
	bosses = { "heukho", "hyeolrang", "bingma", "hyeolma", "cheonma", "yeomje", "sawang", "cheonmun" },
}

-- 3.99.30판 문하생: 제자를 한 명 들여 키운다. 맡긴 일은 내가 없을 때도 시간만큼 쌓이고 (열두 시간까지), 문하생 마당에서 받는다
--   일: 수련 (제자 경지가 빨리 오른다) · 채집 (천상 재료 · 비급 조각) · 심부름 (은자). 제자 경지가 높을수록 가져오는 양이 많다
-- 3.99.99판 문하생 자리: 처음 한 명, 환생 2번에 둘, 환생 5번에 셋 (명부에 두고 바꿔 든다. 명부의 제자도 맡은 일을 계속한다)
function Config.discipleSlots(rebirth: number): number
	local n = 0
	for _, r in ipairs(Config.DISCIPLE.slotRebirth) do
		if (rebirth or 0) >= r then
			n += 1
		end
	end
	return math.max(1, n)
end
Config.DISCIPLE = {
	slotRebirth = { 0, 2, 5 },
	yard = Vector3.new(-122, 0, 176), -- 문하생 마당 (제작소 옆)
	hireShares = 5, -- 들일 때 은자 몫
	capSec = 12 * 3600,
	maxLv = 16,
	xpPerHour = { train = 12, gather = 4, errand = 4 },
	lvBonus = 0.15, -- 경지 하나마다 가져오는 양 +15%
	gather = { mats = 0.8, shards = 0.4 }, -- 한 시간에 (경지 1)
	errand = { shares = 0.5 }, -- 한 시간에 은자 몫 (경지 1)
	-- 3.99.56판 지옥 원정: 셋 다 많이 가져오지만, 한 시간마다 다칠 수 있다 (다치면 그때까지 것만 가져오고 rest 초 동안 쉰다)
	hell = { mats = 2.0, shares = 0.8, shards = 1.0, xp = 6, injury = 0.08, rest = 6 * 3600, minLv = 6, rebirth = 3 },
	names = { "청아", "소운", "백린", "무진", "하랑", "설화", "도윤", "연비", "진혁", "운서", "단아", "효월", "강모", "초희", "석우", "한결" },
	robes = { Color3.fromRGB(90, 120, 170), Color3.fromRGB(170, 70, 60), Color3.fromRGB(80, 140, 90), Color3.fromRGB(60, 60, 70), Color3.fromRGB(200, 190, 170), Color3.fromRGB(140, 90, 160) },
	styles = { "samjae", "taeheo", "geumgang", "maehwa", "muyeong", "byeokryeok", "chwi" },
}
function Config.discipleNeed(lv: number): number
	return math.floor(20 * lv ^ 1.35)
end
-- 맡긴 일이 secs초 동안 쌓은 것 (재료 수는 소수 그대로, 받을 때 서버가 나눈다)
function Config.discipleYield(d: any, secs: number): any
	local D = Config.DISCIPLE
	local h = math.clamp(secs, 0, D.capSec) / 3600
	local k = 1 + D.lvBonus * ((d.lv or 1) - 1)
	local job = d.job or "train"
	local out = { xp = (D.xpPerHour[job] or 4) * h, mats = 0, shards = 0, shares = 0 }
	if job == "gather" then
		out.mats = D.gather.mats * h * k
		out.shards = D.gather.shards * h * k
	elseif job == "hell" then
		out.xp = D.hell.xp * h
		out.mats = D.hell.mats * h * k
		out.shards = D.hell.shards * h * k
		out.shares = D.hell.shares * h * k
	elseif job == "errand" then
		out.shares = D.errand.shares * h * k
	end
	return out
end

-- 3.99.43판 천겁의 길 (千劫路): 육환을 마친 자의 끝없는 보스의 길. 층 (겁) 마다 보스뿐이고, 뒤로 갈수록 매우 세지고 오래 걸린다
--   · 세기: 첫 겁부터 마지막 경지의 적만큼, 겁마다 ×1.05. 보스 체력은 겁마다 4% 더 늘어 (싸움이 점점 길어진다)
--   · 다섯 겁마다 겁화가 하나씩 쌓인다 (체력 ×1.15 · 피해 ×1.08 · 걸음 +6%), 열 겁마다 호위 둘, 스무 겁마다 보스 하나 더
--   · 처음 넘는 겁마다 천정 · 비급 조각, 다섯 겁마다 두루마리. 칠환은 20겁, 팔환은 40겁을 넘어야 한다
Config.GEOP = {
	enter = Vector3.new(-570, 0, 280), -- 윤회대 동쪽 (높이는 Config.SKY.y + 40 을 더한다)
	minRebirth = 6,
	startPower = 0.6, -- 마지막 경지 적 전투력의 배
	growth = 1.05,
	hpPerFloor = 0.04,
	affixEvery = 5,
	affixHp = 1.15,
	affixDmg = 1.08,
	affixWalk = 0.06,
	guardsEvery = 10,
	extraBossEvery = 20,
	gemsPerFloor = 40,
	shardsPer = 3, -- 겁 ÷ 이것 (올림)
	scrollEvery = 5,
}
function Config.geopEnter(): Vector3
	return Config.GEOP.enter + Vector3.new(0, (Config.SKY and Config.SKY.y or 4000) + 40, 0)
end

-- 3.99.29판 악몽의 탑: 천층탑 옆에 선 검은 탑. 천층탑 30층을 넘긴 자만 들어간다. 훨씬 세고 가파르며, 매주 (월요일 0시, 한국 시각) 저주가 하나 걸린다
--   기록은 천층탑과 따로 (최고 기록 · 이번 주 기록), 이번 주 순위는 탑 앞 순위판. 이번 주에 다섯 층마다 처음 넘으면 천정 · 두루마리
Config.NIGHTMARE = {
	enter = Vector3.new(-196, 0, -112),
	minTower = 30,
	powerStart = 220, -- 1층부터 천층탑 약 20층만큼
	powerGrowth = 1.09, -- 층마다 ×1.09 (천층탑 ×1.07)
	hp = 1.6, -- 모든 적 체력 ×1.6
	extra = 1, -- 층마다 적 하나 더
	bossEvery = 5, -- 다섯 층마다 보스 (천층탑은 열 층)
	coinMult = 2,
	milestone = 5, -- 이번 주에 처음 넘을 때마다
	gemsPerFloor = 30, -- 천정 = 층 × 30
	tz = 9 * 3600,
	curses = {
		{ id = "swift", name = "질풍의 저주", icon = "🌪", desc = "적이 두 배 빠르다", walk = 2 },
		{ id = "giant", name = "거인의 저주", icon = "🗿", desc = "적의 체력이 세 배", hp = 3 },
		{ id = "fury", name = "광기의 저주", icon = "🩸", desc = "적이 주는 피해 1.8배", dmg = 1.8 },
		{ id = "horde", name = "떼의 저주", icon = "🐜", desc = "적이 두 배로 많다 (하나하나는 조금 약하다)", count = 2, power = 0.7 },
		{ id = "silence", name = "침묵의 저주", icon = "🤐", desc = "오의 · 초 오의를 쓸 수 없다", noUlt = true },
		{ id = "thirst", name = "갈증의 저주", icon = "🏜", desc = "금창약을 쓸 수 없다", noPotion = true },
	},
}
-- 이번 주 번호 (월요일 0시, 한국 시각에 바뀐다. 1970-01-01은 목요일)
function Config.nightmareWeek(): number
	return math.floor((os.time() + Config.NIGHTMARE.tz - 4 * 86400) / (7 * 86400))
end
function Config.nightmareCurse(week: number?): any
	local C = Config.NIGHTMARE.curses
	return C[((week or Config.nightmareWeek()) % #C) + 1]
end

------------------------------------------------------------------------
-- 비무 백 승: 비무대에서 백 번 이긴 자에게 무쌍신권
------------------------------------------------------------------------
Config.PVP_STYLE = { wins = 100, style = "musang" }
-- 들판 PvP: 안전한 곳(마을·사당) 밖에서는 사람끼리도 싸운다. 3.4.1판: 사람에게 한 번 쓰러진 뒤부터만 스스로 끌 수 있다
Config.PVP = { offAfterDeath = true, toggleCooldown = 30 }
------------------------------------------------------------------------
-- 3.3판: 배틀그라운드. 메인 월드에서는 사람끼리 싸우지 않는다 (들판 PvP·비무대 없음).
-- 따로 게시한 배틀그라운드 장소에서 늘 PvP. 모두 체력 200, 공격력도 같다. 메인 월드에서 익힌 권법만 쓴다 (숙련은 모두 끝까지 연 것으로).
-- 권법마다 기본 피해의 크기가 달라 (삼재권 연타 5 · 극 일월 30), 먼저 그 권법의 연타 한 대를 ref로 맞춘다 (기술·오의는 그 권법 안의 비율 그대로).
-- 그다음 눌러 담는다 (dmgK × 피해^dmgPow): 연타 한 대 6 남짓 · 기술 11 남짓 · 오의 25 남짓 · 초 오의는 한 대 상한.
-- 한 대는 hitCap까지, 1초에 받는 피해는 secCap까지 (누구도 한 방에, 한 번의 몰아치기로 쓰러지지 않는다).
-- 좋은 권법은 아주 조금 세다: 등급 한 칸마다 gradeStep (하급 1 → 극 약 1.26 이지만 눌러 담겨 실제로는 15% 남짓)
------------------------------------------------------------------------
Config.BATTLE = {
	placeName = "배틀그라운드", -- 같은 체험 안의 장소 이름 (이 이름이 든 장소로 보낸다)
	placeId = 0, -- 알면 적는다 (0이면 이름으로 찾는다)
	hp = 200,
	ref = 8,
	-- 3.3.1판: 너무 빨리 쓰러졌다 → 1.8 → 1.5, 한 대 34 → 22, 1초 70 → 32 (쓰러지기까지 적어도 6초 남짓)
	dmgK = 1.5,
	dmgPow = 0.6,
	hitCap = 22,
	secCap = 32,
	gradeStep = 0.02,
	-- 3.89판: 내공 그릇 100 → 200 (초 오의 150을 쓸 수 있게). 일어날 때 40, 저절로 차는 속도 1.6배, 맞힐 때 1.5배
	chiMax = 200,
	chiStart = 40,
	chiRegen = 1.6,
	chiHit = 1.5,
	-- 오의 (G) · 초 오의 (X) 한 번이 한 사람에게 넣는 피해는 체력의 이 비율까지 (200의 30% = 60, 45% = 90)
	ultCap = { G = 0.3, X = 0.45 },
	balRef = 22, -- 3.90판: 권법끼리 맞출 기준 초당 피해 (연타 + E · R, 상한 전 어림)
	balClose = 0.9, -- 차이의 이만큼을 메운다
	walk = 18,
	respawn = 4,
	shield = 5, -- 싸움터에 들어가거나 일어난 뒤 맞지 않는 시간 (먼저 때리면 풀린다)
	lobbyLeave = 5, -- 싸운 뒤 이만큼 지나야 대기실로 나갈 수 있다
	mapTime = 300, -- 맵 하나에 5분
	warnAt = 15, -- 바뀌기 전 알림
	fallY = -70, -- 맵 바닥에서 이만큼 아래로 떨어지면 쓰러진다
	store = "KwonBattle_v2", -- 3.99.95판: 모두 처음부터 (예전은 KwonBattle_v1)
	coinsPerKill = 60, -- 메인 월드로 돌아가면 받는 은자 (경지가 높을수록 더: × (1 + 0.5 × (경지 - 1)))
	coinsPerWin = 300, -- 한 판 (맵 하나)에서 가장 많이 쓰러뜨린 사람
	maps = {
		{ id = "bamboo", name = "죽림 비무장", desc = "대숲에 둘러싸인 돌 마당. 대나무 덤불 뒤에 숨어 파고든다" },
		{ id = "frost", name = "빙호 설원", desc = "얼어붙은 호수와 얼음 기둥. 가운데는 탁 트였고 가장자리는 눈 언덕" },
		{ id = "crater", name = "화산 분지", desc = "용암이 흐르는 분화구 안의 두 층 단. 높은 곳을 잡아라" },
		{ id = "cloud", name = "운상 누각", desc = "구름 위에 뜬 누각 셋과 다리. 떨어지면 쓰러진다" },
	},
}
-- 그 권법 연타 한 대의 평균 피해 (배틀그라운드에서 권법마다 크기를 맞출 때)
local battleScaleCache: { [any]: number } = {}
function Config.battleScale(style: any): number
	if not style then
		return 10
	end
	local c = battleScaleCache[style]
	if c then
		return c
	end
	local tot, n = 0, 0
	for _, m in ipairs(style.combo or {}) do
		for _, h in ipairs(m.hits or {}) do
			tot += h.dmg or 0
			n += 1
		end
	end
	local v = n > 0 and math.max(1, tot / n) or 10
	battleScaleCache[style] = v
	return v
end
-- 3.90판: 배틀그라운드 권법끼리 맞추기. 피해를 거듭제곱 (0.6) 으로 눌러 담으니 잘게 여러 번 치는 권법 (극 광속 등) 이
-- 크게 한 번 치는 권법 (금강 등) 보다 두 배 넘게 셌다. 권법마다 연타 · 기술 (E·R) 의 초당 피해를 어림해 기준 (BATTLE.balRef) 과의
-- 차이를 balClose 만큼 메운다 (전부 메우면 권법 개성이 사라진다). 오의 · 초 오의는 ultCap 으로 따로 막는다
local battleBalCache: { [any]: number } = {}
local function battleRaw(style: any): number
	local B = Config.BATTLE
	local sc = Config.battleScale(style)
	local function shape(d: number): number
		return math.min(B.hitCap, B.dmgK * (d * B.ref / sc) ^ B.dmgPow)
	end
	local cd, cdur = 0, 0
	for _, mv in ipairs(style.combo or {}) do
		for _, h in ipairs(mv.hits or {}) do
			cd += shape(h.dmg or 0)
		end
		cdur += mv.dur or 0
	end
	local combo = cdur > 0 and cd / cdur * (style.speed or 1) or 0
	local sk = 0
	for slot, m in pairs(style.skills or {}) do
		if slot == "E" or slot == "R" then
			local tot = 0
			for _, h in ipairs(m.hits or {}) do
				tot += shape(h.dmg or 0)
			end
			local mech = m.mech
			if type(mech) == "table" then
				local n = 1
				if mech.dur and mech.every then
					n = math.max(1, math.floor(mech.dur / mech.every))
				end
				local k = mech.kind
				local function add(h: any, c: number)
					if type(h) == "table" and h.dmg then
						tot += shape(h.dmg) * c
					end
				end
				if k == "zone" or k == "cone" then
					add(mech.hit, n)
				elseif k == "storm" then
					add(mech.hit, math.ceil(n * 0.35))
					add(mech.final, 1)
				elseif k == "rushChain" then
					add(mech.hit, (mech.hitsEach or 1) * math.min(mech.n or 1, 2))
					add(mech.final, 1)
					add(mech.slam, 1)
				elseif k == "line" then
					add(mech.hit, 2)
				elseif k == "forgeSeq" or k == "sinSeq" then
					-- 3.99.37판: 연쇄 기술은 단계마다 한 번씩 (예전엔 0으로 셈해 배틀그라운드에서 지나치게 세졌다)
					for _, st in ipairs(mech.steps or {}) do
						add(st.hit, 1)
					end
				else
					add(mech.hit, mech.hitsEach or 1)
					add(mech.final, 1)
					add(mech.slam, 1)
				end
			end
			sk += tot / math.max(1, m.cd or 10)
		end
	end
	return combo + sk
end
Config.battleRaw = battleRaw
function Config.battleBalance(style: any): number
	if not style then
		return 1
	end
	local c = battleBalCache[style]
	if c then
		return c
	end
	local B = Config.BATTLE
	local raw = battleRaw(style)
	local v = 1
	if raw > 0 then
		v = math.clamp((B.balRef / raw) ^ B.balClose, 0.45, 1.8)
	end
	battleBalCache[style] = v
	return v
end
Config.isBattle = function(): boolean
	return Config.BATTLE_MODE
end

-- 안전한 곳 (마을·사당·사부의 자리): 사람끼리 싸울 수 없고 적이 덤비지 않는다
function Config.inSafe(pos: Vector3): boolean
	-- 3.9판 권법 시험장
	local TR = Config.TEST_ROOM
	if TR and math.abs(pos.X - TR.at.X) <= TR.half and math.abs(pos.Z - TR.at.Z) <= TR.half and math.abs(pos.Y - TR.at.Y) < 120 then
		return true
	end
	-- 지옥에서는 황천 나루만 안전하다
	if Config.HELL and Config.HELL.y and pos.Y > Config.HELL.y - 300 then
		local z = (Config :: any).hellZoneAt(pos)
		return z ~= nil and z.safe == true
	end
	-- 천상계에서는 천궁만 안전하다
	if Config.SKY and pos.Y > Config.SKY.y - 300 then
		local town = Config.SKY.islands[1]
		return Vector3.new(pos.X - town.at.X, 0, pos.Z - town.at.Z).Magnitude <= town.radius
	end
	for _, r in ipairs(Config.Regions) do
		if r.safe and math.abs(pos.X - r.center.X) <= r.size.X / 2 and math.abs(pos.Z - r.center.Z) <= r.size.Z / 2 then
			return true
		end
	end
	return false
end

------------------------------------------------------------------------
-- 탈것: V(휴대폰은 🐎)로 타고 내린다. 공격·막기·피하기를 하거나 맞으면 내린다. 싸우는 중에는 탈 수 없다
-- kind: horse / tiger / cloud (모양), hip = 탄 사람을 이만큼 들어 올린다
------------------------------------------------------------------------
Config.MOUNTS = {
	{ id = "horse", name = "갈색 말", icon = "🐎", kind = "horse", speed = 2.0, cost = 0, color = Color3.fromRGB(130, 85, 50), mane = Color3.fromRGB(50, 35, 25), desc = "누구나 처음부터 가진 말" },
	{ id = "blackhorse", name = "흑룡마", icon = "🐴", kind = "horse", speed = 2.25, cost = 60000, color = Color3.fromRGB(28, 24, 28), mane = Color3.fromRGB(160, 25, 30), desc = "붉은 갈기의 검은 준마" },
	{ id = "tiger", name = "백호", icon = "🐅", kind = "tiger", speed = 2.5, cost = 400000, color = Color3.fromRGB(236, 234, 228), mane = Color3.fromRGB(30, 30, 36), desc = "흰 범. 땅을 박차고 달린다" },
	{ id = "dragon", name = "청룡", icon = "🐉", kind = "dragon", speed = 3.6, cost = 0, premium = "dragon", color = Color3.fromRGB(40, 150, 130), mane = Color3.fromRGB(255, 210, 90), desc = "💎 로벅스 상품. 하늘을 헤엄치는 비늘 용. 가장 빠르다" },
	{ id = "cloud", name = "날개구름", icon = "☁", kind = "cloud", speed = 2.75, cost = 1500000, gemsOnly = true, color = Color3.fromRGB(250, 250, 255), mane = Color3.fromRGB(255, 215, 140), desc = "구름을 타고 미끄러진다. 청룡 다음으로 빠르다" },
	-- 3.14판: 신화 업적 전용 탈것 (살 수 없다. 그 갈래의 신화 업적을 이루면 저절로 얻는다). 모두 날개구름보다 빠르다 (3.38.2판: 금룡을 없앴다. 가장 빠른 탈것은 청룡)
	{ id = "hyeolyeom", name = "혈염마", icon = "🐎", kind = "horse", speed = 3.0, cost = 0, achOnly = true, mythic = true, fx = "flame",
		color = Color3.fromRGB(22, 14, 16), mane = Color3.fromRGB(255, 70, 36), glow = Color3.fromRGB(255, 80, 40),
		desc = "칠흑의 몸에 불타는 갈기. 발굽마다 핏빛 불꽃이 인다 (전투 신화 업적: 천하무적 · 보스의 악몽)" },
	{ id = "cheonho", name = "천상 백호", icon = "🐅", kind = "tiger", speed = 3.0, cost = 0, achOnly = true, mythic = true, fx = "frost",
		color = Color3.fromRGB(236, 246, 255), mane = Color3.fromRGB(90, 170, 255), glow = Color3.fromRGB(150, 230, 255),
		desc = "푸른 빛 줄무늬의 흰 범. 별빛 서리가 흩날린다 (권법·강호 신화 업적: 천하의 모든 권 · 시그니처의 주인 · 천상 심법)" },
	{ id = "rainbowcloud", name = "무지개 구름", icon = "🌈", kind = "cloud", speed = 3.0, cost = 0, achOnly = true, mythic = true, fx = "rainbow",
		color = Color3.fromRGB(255, 246, 252), mane = Color3.fromRGB(255, 170, 220), glow = Color3.fromRGB(255, 200, 240),
		desc = "일곱 빛깔이 도는 구름. 지나간 자리에 무지개가 남는다 (도전·비무 신화 업적: 재앙의 끝 · 구름의 왕 · 탑의 주인 · 강호 제일권)" },
}
Config.MOUNT_BY_ID = {}
for _, m in ipairs(Config.MOUNTS) do
	Config.MOUNT_BY_ID[m.id] = m
end
-- (탈것 모습은 사람보다 1.5~1.6배 크게 그린다. 발이 땅에 닿도록 맞춘 값)
Config.MOUNT_HIP = { horse = 6.0, tiger = 5.0, cloud = 5.2, dragon = 5.6 } -- 1.2판: 모두 더 크게 (구름·용은 땅에서 떠 있도록 높게)

------------------------------------------------------------------------
-- 컷씬: 중요한 장면에서 한 번만 (who = 말하는 이, lines = 대사)
-- boss_<보스>: 그 보스와 처음 맞붙을 때. 사부를 처음 찾았을 때는 사부의 한마디 (MASTERS.quote)
------------------------------------------------------------------------
-- 3.49판 이야기 재구성: 그동안 늘어난 땅 · 천상의 섬 · 지옥 · 극 권법 · 신 삼재권 · 다섯째와 여섯째 삶을 이야기에 넣는다
-- bosses = 그 보스들을 모두 쓰러뜨리기 (예전에 쓰러뜨린 것도 친다) · geuk = 극 권법을 n개 익히기
do
	local function rw(idx: number, k: number): any
		return { coins = math.floor(1500 * Config.coinScale(idx) * k), stats = math.floor(Config.killGain(Config.realmRefPower(idx)) * 6 * k) }
	end
	local ADD: { [string]: { any } } = {
		["천존"] = {
			{ title = "세상의 끝자락", text = "천존이 무릎을 꿇자 땅의 끝자락이 술렁인다. 동쪽 황사 협곡의 주인 황사와, 꺼지지 않는 불길의 평원을 다스리는 동극군이 세를 넓히고 있다. 둘을 꺾어라.", goal = { kind = "bosses", ids = { "hwangsa", "dongguckgun" }, n = 2 }, reward = rw(13, 3) },
		},
		["반선"] = {
			{ title = "북명과 서역", text = "세상의 북쪽 끝은 얼어붙었고 서쪽 끝은 모래에 묻혔다. 북명 빙원의 북명제와 서역 사구의 서역사왕을 꺾어 땅의 네 끝을 모두 밟아라.", goal = { kind = "bosses", ids = { "bukmyeongje", "seoyeoksawang" }, n = 2 }, reward = rw(14, 3) },
		},
		["등선"] = {
			{ title = "하늘의 섬들", text = "천궁 너머 구름 사이에 섬마다 주인이 있다. 빙정궁의 빙제, 비천폭의 비천, 극광대의 극광. 하늘의 재료는 그들이 지키는 곳에서 난다.", goal = { kind = "bosses", ids = { "bingje", "pokryong", "geukgwang" }, n = 3 }, reward = rw(15, 3) },
			{ title = "구름 위의 숲", text = "더 높은 섬에는 오래된 것들이 산다. 청학봉의 선학, 운무 죽림의 죽왕, 봉황대의 염봉을 넘어라.", goal = { kind = "bosses", ids = { "seonhak", "jukwang", "yeombong" }, n = 3 }, reward = rw(15, 3) },
		},
		["하늘 밖의 하늘"] = {
			{ title = "선계의 문", text = "천외천에 오른 몸이면 선계가 문을 연다. 월광 호수의 월영, 선계 정원의 도선, 금운사의 금강천왕. 하늘의 마지막 수문장들이다.", goal = { kind = "bosses", ids = { "wolyeong", "doseon", "geumgang" }, n = 3 }, reward = rw(16, 3) },
		},
		["혼원경"] = {
			{ title = "용의 등성이", text = "환생한 몸에는 하늘의 더 먼 곳이 보인다. 용척령의 비룡, 유리해의 유리 군주, 하늘 감옥의 천뢰를 꺾어라.", goal = { kind = "bosses", ids = { "biryong", "yuriwang", "cheonroeok" }, n = 3 }, reward = rw(17, 3) },
		},
		["무량경"] = {
			{ title = "구름 위의 용", text = "운룡대 꼭대기, 구름을 몸으로 감은 운룡왕이 하늘의 길목을 막고 있다.", goal = { kind = "bosses", ids = { "unryongwang" }, n = 1 }, reward = rw(18, 3) },
		},
		["태허경"] = {
			{ title = "하늘 문 너머", text = "하늘의 끝에는 문이 있다. 신선호의 신선왕과 비상문의 비상왕을 넘으면 하늘에서 더 오를 곳은 없다.", goal = { kind = "bosses", ids = { "sinsunwang", "bisangwang" }, n = 2 }, reward = rw(19, 3) },
			{ title = "황천 나루", text = "하늘 끝까지 가 봤다면 이번엔 땅 아래다. 세상 동남쪽 맨 끝, 희미한 풀이 밟히는 곳에서 사신에게 삯을 치르고 원혼을 달래면 지옥이 열린다. 삼도천의 삼도귀모와 화탕지옥의 업화염왕을 꺾어라.", goal = { kind = "bosses", ids = { "talui", "hwatang" }, n = 2 }, reward = rw(19, 4) },
		},
		["권왕"] = {
			{ title = "칼의 산 · 굶주린 길", text = "왕의 자리는 지옥에서도 시험받는다. 도산지옥의 만검산주와 아귀도의 기갈마왕을 꺾어라.", goal = { kind = "bosses", ids = { "dosan", "agwiwang" }, n = 2 }, reward = rw(20, 4) },
			{ title = "다섯 번째 삶", text = "권왕에 오른 몸으로 다시 환생하라. 다섯 번째 삶에는 권왕 위의 경지, 대라경이 열린다.", goal = { kind = "rebirth", n = 5 }, reward = rw(20, 3) },
			{ title = "대라경", text = "다음 경지, 대라경에 올라라.", goal = { kind = "realm", n = 21 }, reward = rw(21, 3) },
			{ title = "업경대 앞에서", text = "지옥의 한가운데 염라전. 업경대에 비친 네 지난 삶을 마주하고 염라대왕을 꺾어라.", goal = { kind = "bosses", ids = { "yeomra" }, n = 1 }, reward = rw(21, 4) },
			{ title = "극에 닿다", text = "권법에도 끝이 있다. 해와 달 사이의 극 일월신권, 비어 있는 좌표의 극 공백권, 빛보다 먼저 닿는 극 광속권. 숨은 사부를 찾아 극 권법 하나를 익혀라.", goal = { kind = "geuk", n = 1 }, reward = rw(21, 4) },
			{ title = "여섯 번째 삶", text = "마지막 환생이다. 여섯 번째 삶에 허무경이 열린다.", goal = { kind = "rebirth", n = 6 }, reward = rw(21, 3) },
			{ title = "허무경", text = "모든 것이 비어 다시 차는 경지, 허무경에 올라라. 그 너머는 일곱째 · 여덟째 삶에 열린다.", goal = { kind = "realm", n = 22 }, reward = rw(22, 3) },
			{ title = "지옥의 깊은 곳", text = "지옥은 아래로 갈수록 깊다. 독사지옥의 만사독왕, 발설지옥의 단설귀왕, 끝없이 떨어지는 무간의 군주를 꺾어라.", goal = { kind = "bosses", ids = { "dokssawang", "balseolwang", "mugunwang" }, n = 3 }, reward = rw(22, 4) },
			{ title = "세 개의 극", text = "극 권법 셋을 모두 익혀라. 셋을 다 가진 자에게만 다음 소문이 들린다.", goal = { kind = "geuk", n = 3 }, reward = rw(22, 4) },
			{ title = "신의 동굴", text = "세상 북서쪽 맨 끝, 지옥 입구의 정반대 자리에 사람 모양의 돌이 서 있다. 다섯 번 환생한 몸으로 은자 999만을 바치면 땅 밑 동굴이 열린다. 세 대좌에 극 권법의 기운을 차례로 보내 신 삼재권을 얻어라.", goal = { kind = "learn", id = "sinsamjae" }, reward = rw(22, 5) },
			{ title = "지옥의 끝", text = "지옥의 가장 아래, 피의 못, 얼음 감옥, 쇠사슬 골짜기. 혈해마왕 · 빙옥한왕 · 철쇄옥왕을 꺾으면 지옥의 큰 싸움은 끝난다.", goal = { kind = "bosses", ids = { "hyeolwang", "hanbingwang", "cheolhwanwang" }, n = 3 }, reward = rw(22, 6) },
		},
	}
	local i = 1
	while i <= #Config.Story do
		local list = ADD[Config.Story[i].title]
		if list then
			for k, ch in ipairs(list) do
				table.insert(Config.Story, i + k, ch)
			end
			i += #list
		end
		i += 1
	end
	-- 3.102.27판: 전설 · 신화 권법으로 이끄는 장 (batch 11). 3.102.28판: 태초 · 윤회 (batch 12). 3.102.29판: 지존 (batch 13. 권왕 · 극은 스스로 찾게 둔다)
	local GUIDE: { [string]: any } = {
		["네 번째 권법"] = { title = "전설의 권법", batch = 11, text = "사부들의 권법도 끝이 아니다. 권법은 상급 · 전설 · 신화 · 태초 · 윤회 · 극 · 신 순으로 세지고, 강호에는 아직 네가 모르는 권법이 훨씬 많다. 먼저 전설 권법 하나를 익혀라. 붉은 황야의 붕산노조 (산악붕권), 서해 절벽 남쪽 창해각의 창해옹 (창해신권), 붉은 황야 너머 염화단의 염백 (열화신권), 천룡봉과 풍신대의 사부도 전설 권법을 가르친다. 메뉴 → 권법에서 권법마다 얻는 법을 볼 수 있다.", goal = { kind = "grade", grade = "전설", n = 1 }, reward = { coins = 3000, stats = 500 } },
		["무극에 오르다"] = { title = "태초의 권법", batch = 12, text = "무극에 오른 몸이면 태초 권법의 사부들이 너를 만나 준다. 하늘 끝 봉우리 천외봉의 시원자 (태초신권), 석림 옥 기둥 아래 옥진인 (천옥신권). 반선에 오르면 천상의 금 간 허공에서 아공선인 (아공신권), 남서쪽 들판 만목원에서 목선 (만목신권)을 만난다. 혈마 · 천마 · 뇌제가 떨구는 만독비급 넉 장을 모아도 된다. 태초 권법 하나를 익혀라.", goal = { kind = "grade", grade = "태초", n = 1 }, reward = { coins = 40000, stats = 5000 } },
		["전생의 그림자"] = { title = "윤회의 권법", batch = 12, text = "윤회를 지난 자만 닿는 권법이 더 있다. 운무 차밭 거울 연못의 명경선 (명경권)은 한 번 윤회한 자를 받아 준다. 염제 · 사왕 · 천문장 · 천존이 떨구는 귀화비급 다섯 장은 귀화백골장이 된다. 두 번 세 번 윤회하면 윤회의 시련이 업화권 · 무상권을 내주고, 연화정의 몽선도 기다린다. 윤회 권법을 둘 갖춰라.", goal = { kind = "grade", grade = "윤회", n = 2 }, reward = { coins = 120000, stats = 12000 } },
		["반선"] = { title = "지존의 권법", batch = 13, text = "태초 위에 지존이 있다. 반선에 오른 몸이면 동북쪽 끝 단풍산 꼭대기, 낡은 종 아래 선 종지기가 천종신권을 걸고 시험을 낸다. 세 번 환생해 지옥에 들면 무간지옥 가장 깊은 곳의 귀왕 원혼이 무간귀왕권을 지키고, 출석 60일을 채우면 진 광음신권이 내린다. 지존 권법 하나를 익혀라.", goal = { kind = "grade", grade = "지존", n = 1 }, reward = { coins = 150000, stats = 8000 } },
		["사경의 문"] = { title = "신화의 권법", batch = 11, text = "사경에 오른 몸이면 신화 권법에 손이 닿는다. 북방 설산 동쪽 얼음 벼랑 아래 숨은 빙혼노니 (빙혼신장), 강호 곳곳의 비급 조각 다섯 (무극신권), 혈마를 꺾은 뒤 다시 찾는 각성의 시련 (진 권법). 어느 길이든 하나를 골라 신화 권법을 익혀라. 그 위로도 태초 · 윤회 · 극 · 신 권법이 기다린다.", goal = { kind = "grade", grade = "신화", n = 1 }, reward = { coins = 15000, stats = 2500 } },
	}
	do
		local j = 1
		while j <= #Config.Story do
			local ch = GUIDE[Config.Story[j].title]
			if ch then
				table.insert(Config.Story, j + 1, ch)
				j += 1
			end
			j += 1
		end
	end
	local last = Config.Story[#Config.Story]
	if last.title == "강호의 전설" then
		last.text = "하늘의 끝과 지옥의 바닥을 모두 밟았다. 이제 강호에 네 이름을 모르는 자가 없다. 남은 권법과 숨은 사부, 천층탑의 꼭대기. 맨손의 길은 끝나지 않는다."
	end
end
Config.CUTSCENES = {
	intro = { who = "청운 장로", lines = { "강호에 온 것을 환영하네. 맨손 하나로 이름을 떨치겠다는 젊은이가 또 왔구먼.", "먼저 내게 와서 말을 걸게. 노란 길잡이를 따라오면 되네." } },
	gate_first = { who = "관문 수호자", lines = { "몸이 경지에 닿았다고 경지에 오르는 것은 아니다.", "나를 넘어라. 그래야 다음 경지다." } },
	tower_first = { who = "천층탑", lines = { "천층탑. 한 층 오를 때마다 적이 강해진다.", "쓰러지거나 떨어지면 처음부터다. 열 층마다 주인이 기다린다." } },
	pvp100 = { who = "강호", lines = { "배틀그라운드에서 백 명을 쓰러뜨렸다. 강호에 네 이름이 돌기 시작했다.", "무쌍신권. 이제 네 주먹이다." } },
	boss_heukho = { who = "흑호", lines = { "내 산채에 발을 들인 놈은 살아서 나간 적이 없다." } },
	boss_hyeolrang = { who = "혈랑", lines = { "피 냄새를 맡고 왔나. 잘못 찾아왔다." } },
	boss_bingma = { who = "빙마", lines = { "이 설산은 내 집이다. 길을 잃었다면 지금 돌아가라." } },
	boss_hyeolma = { who = "혈마", lines = { "혈교 본산까지 걸어 들어온 놈은 오랜만이군." } },
	boss_cheonma = { who = "천마", lines = { "혈교를 부린 것도 나다. 맨손으로 여기까지 온 건 칭찬해 주지." } },
	boss_yeomje = { who = "염제", lines = { "불의 산은 들어온 자를 돌려보내지 않는다." } },
	boss_sawang = { who = "사왕", lines = { "천 년을 잤다. 깨운 값은 받아야겠다." } },
	boss_cheonmun = { who = "천문장", lines = { "하늘의 문은 아무에게나 열리지 않는다." } },
	sky_first = { who = "천궁 수문장", lines = { "여기는 천상계. 땅에서 쌓은 이름은 이곳에 닿지 않는다.", "천존은 옥좌에서 내려온 적이 없다. 가 보면 알 것이다." } },
	boss_noeje = { who = "뇌제", lines = { "하늘의 벼락은 두 번 묻지 않는다." } },
	boss_seonggun = { who = "성군", lines = { "별을 헤아리는 데 방해가 되는군. 빨리 끝내자." } },
	boss_cheonjon = { who = "천존", lines = { "땅에서 올라온 주먹이 어디까지 닿는지 보자." } },
	boss_bingje = { who = "빙제", lines = { "이 궁에 들어온 자는 다들 발부터 얼었다. 너도 곧 그렇게 된다." } },
	boss_yeombong = { who = "염봉", lines = { "다 타 버려도 괜찮다. 재에서 다시 일어나면 된다." } },
	boss_pungyeop = { who = "풍엽", lines = { "잎이 다 지기 전에 돌아가라. 그게 마지막 충고다." } },
	boss_seokwang = { who = "석왕", lines = { "천 년을 서 있었다. 너 하나에 무너질 돌이 아니다." } },
	boss_gyunwang = { who = "균왕", lines = { "이 숲에서는 숨을 아껴 쉬어라. 포자가 폐에 박힌다." } },
	boss_dason = { who = "다선", lines = { "찻잎이 가라앉기 전에 끝내 주마." } },
	boss_pokryong = { who = "비천", lines = { "하늘에서 떨어지는 물은 바위도 뚫는다." } },
	boss_seonhak = { who = "선학", lines = { "학은 한 번 날개를 펴면 구름 위로만 난다." } },
	boss_jukwang = { who = "죽왕", lines = { "대나무를 꺾어 봐라. 휘었다가 돌아와 너를 친다." } },
	boss_wolyeong = { who = "월영", lines = { "호수에 비친 달을 베어 본 적이 있느냐." } },
	boss_geumgang = { who = "금강천왕", lines = { "이 절의 문을 지킨 지 오래다. 주먹이 버틸지 보자." } },
	boss_talui = { who = "삼도귀모", lines = { "삼도천을 건너려면 이승의 것을 모두 내려놓아라. 네 죄의 무게는 이 나무가 잰다." } },
	boss_hwatang = { who = "업화염왕", lines = { "이 솥은 한 번도 식은 적이 없다. 이번엔 네 차례다." } },
	boss_dosan = { who = "만검산주", lines = { "이 산의 칼날은 모두 죄인의 것이었다. 네 것도 하나 더하마." } },
	boss_agwiwang = { who = "기갈마왕", lines = { "배가 고프다. 얼마나 먹어도 늘 고프다. 너는 좀 오래 씹어야겠군." } },
	boss_yeomra = { who = "염라대왕", lines = { "산 사람이 여기까지 온 건 오랜만이다. 업경대가 너를 어떻게 비추는지 보자." } },
	boss_cheongeop = { who = "천겁", lines = { "천겁이다. 혼자서는 버티기 어렵다. 동료를 모아서 와라." } },
}

------------------------------------------------------------------------
-- 배경 음악: 지역마다 (로블록스 음악 번호. 0이면 조용하다)
-- 로블록스 크리에이터 스토어에서 '모든 경험에서 쓸 수 있는' 음악 번호를 넣으세요
------------------------------------------------------------------------
Config.MUSIC = {
	volume = 0.35,
	-- 3.59판: 땅은 평온한 곡 (APM · Irish Flute 30 Instrumental, 가벼운 피리), 지옥은 무서운 곡 (APM · Demon Dimension). 천상계 · 보스 · 탑은 비워 두어 있는 곳의 곡을 그대로
	default = 1836448915, -- 들판 (지정이 없는 곳 · 비어 있는 칸도 이 곡)
	hell = 1835356065, -- 지옥 · 저승 방
	village = 0, -- 청운 마을
	boss = 0, -- 보스와 싸울 때
	tower = 0, -- 천층탑
	snow = 0,
	cult = 0,
	rift = 0,
	volcano = 0,
	tomb = 0,
	skysea = 0,
	skyworld = 0, -- 천상계
}

------------------------------------------------------------------------
-- 로벅스 상품 (게임패스). gamepass = 로블록스 홈페이지에 만든 게임패스 번호 (0이면 아직 없음)
------------------------------------------------------------------------
Config.Premium = {
	{ id = "train2x", gamepass = 2057242581, price = 199, icon = "🔥", name = "두 배 수련", tag = "영구",
		lines = { "모든 수련의 능력치가 영원히 두 배", "소환단·강화 수련·자동 수련과 겹친다", "심마 대련 보상도 두 배" } },
	{ id = "autoTrain", gamepass = 2056912560, price = 99, icon = "🤖", name = "자동 수련", tag = "영구", toggle = true,
		lines = { "수련 화면에서 박자마다 대신 눌러 준다 ('좋음')", "수련 자리를 떠나면 멈춘다 (어디서나 오르지 않는다)", "손은 편해지지만 사람보다 빠르지 않다" } },
	{ id = "autoTrain2", gamepass = 2058388537, price = 299, icon = "⚙", name = "고급 자동 수련", tag = "영구", toggle = true, best = true,
		lines = { "수련 화면에서 박자마다 '완벽'으로 대신 눌러 준다", "강화 수련에서도 쓸 수 있다", "수련 자리를 떠나면 멈춘다" } },
	{ id = "coin2x", gamepass = 2088521292, price = 199, icon = "💰", name = "은자 두 배", tag = "영구",
		lines = { "적·보스·천층탑에서 얻는 은자가 영원히 두 배", "업적·도감 보상처럼 한 번 받는 것은 그대로", "은자가 필요한 곳 (권법·심법·탈것)을 훨씬 빨리 채운다" } },
	{ id = "dragon", gamepass = 2058382534, price = 399, icon = "🐉", name = "청룡 탈것", tag = "탈것",
		lines = { "비늘이 빛나는 청룡을 타고 하늘을 헤엄치듯 달린다", "모든 탈것 중 가장 빠르다 (×3.6)", "금빛 물결 · 몸을 타고 튀는 번개 · 포효하면 하늘에서 벼락" } },
	-- 3.99.99판: 가방 확장 · 두 배 처치 · 행운의 부적은 팔지 않기로 해 뺐다 (코드는 없는 패스를 '안 가짐' 으로 본다)
	{ id = "vip", gamepass = 2089583365, price = 249, icon = "👑", name = "VIP", tag = "VIP",
		lines = { "머리 위 이름 앞에 금빛 👑", "권법 숙련이 두 배로 빨리 오른다", "적·보스의 은자 +25% (은자 두 배와 겹친다)" } },
	-- 3.38판 게임패스 (블록스피스의 '보관함 +1' 같은 것)
	{ id = "slot4", gamepass = 2089295362, price = 349, icon = "📜", name = "심법 넷째 칸", tag = "영구", best = true,
		lines = { "심법을 넷까지 끼운다", "체력·공격·흡혈·대기 시간 효과가 한 칸 더", "심법 화면에 넷째 칸이 열린다" } },
	-- 3.41판 게임패스 권법 둘 (강화로 키운다)
	{ id = "gumiho", gamepass = 2087939314, price = 899, icon = "🦊", name = "구미호권", tag = "권법", style = "gumiho",
		lines = { "전설 권법 · 푸른 여우불과 여우 꼬리 (빠르고 가볍다)", "강화 +15까지: 꼬리가 하나에서 아홉으로 늘어나며 세진다", "강화 재료는 보스의 비급 조각 · 은자 (게임 안에서 모은다)" } },
	{ id = "heukyeom", gamepass = 2088077217, price = 2199, icon = "🗡", name = "흑염마검장", tag = "권법", best = true, style = "heukyeom",
		lines = { "지존 권법 · 검은 불꽃으로 손에 검을 빚어 벤다 (초 오의 X까지)", "강화 +15까지: 검이 둘로 늘고 불꽃이 보랏빛 · 핏빛으로 타오르며 세진다", "끝까지 강화하면 초월 권법만큼 (권왕 · 극 · 신 아래, 배틀그라운드는 전설과 같은 세기)" } },
	{ id = "gems2x", gamepass = 2088641406, price = 249, icon = "💠", name = "천정 두 배", tag = "영구",
		lines = { "천상계 적·보스에게서 얻는 천정 두 배", "천층탑 최고 층 천정도 두 배", "로벅스 상점에서 영구" } },
}
-- 3.38판: 심법 칸 (넷째 칸 게임패스가 있으면 하나 더)
function Config.manualSlots(hasSlot4: boolean?): number
	return Config.MANUAL_DRAW.slots + (hasSlot4 and 1 or 0)
end
-- 3.37판: 게임패스 효과 숫자 (서버가 이 표를 쓴다)
Config.PASS = { killMult = 2, luckScroll = 0.30, scrollBase = 0.15, luckMat = 2, luckGems = 1.5, vipMastery = 2, vipCoins = 1.25 }
-- 자동 수련: every = 간격(초). kinds = 능력치마다 보통 수련, advKinds = 고급이 쓰는 경지 수련
Config.AUTO_TRAIN = {
	every = 3,
	advEvery = 1,
	advMult = 1,
	kinds = { str = "rock", vit = "dummy", agi = "dummy", chi = "waterfall" },
	advKinds = { str = "ironpalm", vit = "mabo", agi = "mabo", chi = "breathing" },
}
-- 3.40판 개발자 상품 (여러 번 살 수 있다). productId = 로블록스 사이트에서 만든 개발자 상품 번호 (0이면 아직 없음)
-- give: coins = 은자 (내 경지에 맞춰 커진다: Config.productCoins × n) · elixir = 두 배 수련 초 · scrolls = 심법 두루마리
Config.PRODUCTS = {
	{ id = "coinS", productId = 3748712228, price = 49, icon = "💰", name = "은자 주머니", give = { coins = 1 } },
	{ id = "coinM", productId = 3748712391, price = 199, icon = "💰", name = "은자 상자", give = { coins = 5 }, tag = "+25%" },
	{ id = "coinL", productId = 3748712493, price = 499, icon = "💰", name = "은자 궤짝", give = { coins = 15 }, tag = "+50%" },
	{ id = "elixir1h", productId = 3748712592, price = 99, icon = "🧪", name = "소환단 한 시간", give = { elixir = 3600 } },
	{ id = "scroll10", productId = 3748712697, price = 149, icon = "📜", name = "심법 두루마리 10장", give = { scrolls = 10 } },
}
Config.PRODUCT_BY_ID = {}
for _, it in ipairs(Config.PRODUCTS) do
	Config.PRODUCT_BY_ID[it.id] = it
end
-- 은자 상품 한 몫: 경지가 오를수록 커진다 (1경지 2만 → 22경지 약 490만)
function Config.productCoins(realmIdx: number): number
	-- 3.44판: 은자 잣대에 맞춘다 (한 몫 ≈ 그 경지에서 졸병 사냥 약 13분)
	-- 3.102.25판: 로벅스로 사는 몫은 줄이지 않는다 (예전 잣대 1.37배씩 그대로)
	return math.floor(1500 * 1.37 ^ (math.clamp(math.floor(realmIdx or 1), 1, 22) - 1))
end
-- 상품 설명 한 줄 (상점 카드)
function Config.productLine(it: any, realmIdx: number): string
	local g = it.give
	if g.coins then
		return "💰 은자 " .. Config.formatNumber(Config.productCoins(realmIdx) * g.coins) .. " (지금 경지 기준)"
	elseif g.elixir then
		return "🧪 한 시간 동안 수련 두 배 (소환단과 같다, 남은 시간에 더해진다)"
	elseif g.scrolls then
		return "📜 심법 두루마리 " .. g.scrolls .. "장 (심법 뽑기)"
	end
	return ""
end
-- 3.42판: 극 · 신 권법이 게이지를 채웠을 때의 모습 이름 (예전엔 극 일월신권의 '황혼 · 일월극변' 이 모든 극 · 신 권법에 떴다)
function Config.geukForm(style: any): (string, string, string)
	if style.inkForm then
		return "🖌 혼돈화신", "혼돈을 채우면 25초 동안 먹 줄기가 몸을 휘감고 기술이 화신의 기술로 바뀐다", "혼돈"
	elseif style.godForm then
		return "✨ 신의 모습", "신을 채우면 쓰러질 때까지 몸이 떠올라 신의 모습이 되고 기술이 모두 바뀐다", "신"
	elseif style.geukHaste then
		return "🌠 초가속", "극을 채우면 잠시 초가속 (걸음 ×1.6 · 잔상 타격) 이 되고 기술이 모두 바뀐다", "극"
	elseif style.geukDomain then
		return "⬜ 격자 전개", "극을 채우면 3D 격자 공간이 펼쳐지고 기술이 모두 바뀐다", "극"
	elseif style.geukRain then
		return "🗡 만검귀종", "극을 채우면 25초 동안 머리 위에 검의 고리가 서고 둘레의 적에게 검이 비처럼 내리며 기술이 모두 바뀐다", "극"
	elseif style.giantForm then
		return "🗿 거신화", "극을 채우면 40초 동안 산만 한 거신이 되어 받는 피해가 줄고 기술이 모두 바뀐다", "극"
	elseif style.slayForm then
		return "🌘 멸신화", "극을 채우면 40초 동안 검은 그림자가 되어 모든 공격을 막을 수 없고 기술이 모두 바뀐다", "극"
	elseif style.chainForm then
		return "⛓ 천쇄화", "극을 채우면 35초 동안 등 뒤에 금 고리가 열려 사슬이 둘레의 적을 꿰어 묶고 기술이 모두 바뀐다", "극"
	elseif style.phoenixForm then
		return "🐦 불사조 화신", "극을 채우면 35초 동안 등에 검은 불꽃 날개가 돋고 걸음이 빨라지며 지나는 자리를 태우고 기술이 모두 바뀐다", "극"
	end
	return "🌇 황혼 (일월극변)", "극을 채우면 40초 동안 세상이 황혼에 멈추고 기술이 바뀐다", "극"
end
Config.PREMIUM_BY_ID = {}
for _, it in ipairs(Config.Premium) do
	Config.PREMIUM_BY_ID[it.id] = it
end

------------------------------------------------------------------------
-- 숫자
------------------------------------------------------------------------
local SUFFIXES = { "", "K", "M", "B", "T" }
function Config.formatNumber(n: number): string
	if n ~= n then
		return "0"
	end
	if n < 1000 then
		return tostring(math.floor(n))
	end
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	return string.format(n >= 100 and "%.0f%s" or "%.1f%s", n, SUFFIXES[i])
end

------------------------------------------------------------------------
-- 천상계 (세계 2): 땅 위 높은 하늘의 섬들. 땅과 섞이지 않는다 (마을의 천상 문으로 오르내린다)
-- at = 섬 가운데 (가로·세로만, 높이는 y), radius = 섬 반지름
------------------------------------------------------------------------
local SY = 4000
Config.SKY = {
	y = SY,
	realm = 12, -- 천인합일부터 오를 수 있다
	portal = Vector3.new(-90, 0, -205), -- 마을 안 천상 문
	islands = {
		{ id = "skytown", name = "천궁", at = Vector3.new(0, SY, 0), radius = 260, safe = true, ground = Color3.fromRGB(235, 232, 220), material = Enum.Material.Marble },
		{ id = "cloudplain", name = "운해 평원", at = Vector3.new(0, SY, 560), radius = 210, ground = Color3.fromRGB(220, 235, 225), material = Enum.Material.Grass,
			camps = { { enemy = "cloudguard", count = 3, at = Vector3.new(-90, SY, 520) }, { enemy = "cranesword", count = 3, at = Vector3.new(90, SY, 600) }, { enemy = "cloudguard", count = 2, at = Vector3.new(0, SY, 700) } } },
		{ id = "thunder", name = "뇌정봉", at = Vector3.new(620, SY, -160), radius = 190, ground = Color3.fromRGB(70, 78, 100), material = Enum.Material.Slate,
			camps = { { enemy = "thunderguard", count = 3, at = Vector3.new(560, SY, -100) }, { enemy = "thunderimp", count = 3, at = Vector3.new(640, SY, -260) } },
			boss = { id = "noeje", at = Vector3.new(720, SY, -160) } },
		{ id = "nebula", name = "성운원", at = Vector3.new(-620, SY, -160), radius = 190, ground = Color3.fromRGB(90, 70, 130), material = Enum.Material.Glass,
			camps = { { enemy = "starspirit", count = 3, at = Vector3.new(-560, SY, -100) }, { enemy = "starsage", count = 3, at = Vector3.new(-640, SY, -260) } },
			boss = { id = "seonggun", at = Vector3.new(-720, SY, -160) } },
		{ id = "throne", name = "옥좌대", at = Vector3.new(0, SY, -640), radius = 170, ground = Color3.fromRGB(245, 230, 190), material = Enum.Material.Marble,
			camps = { { enemy = "throneguard", count = 3, at = Vector3.new(-80, SY, -580) }, { enemy = "throneblade", count = 3, at = Vector3.new(80, SY, -580) } },
			boss = { id = "cheonjon", at = Vector3.new(0, SY, -720) } },
		-- 숨은 섬: 운해 평원 서쪽 끝에서 거의 보이지 않는 다리로만 건너간다
		{ id = "subspace", name = "금 간 허공", at = Vector3.new(-760, SY, 640), radius = 60, hidden = true, ground = Color3.fromRGB(30, 20, 50), material = Enum.Material.Glass },
		-- 1.7판: 천상 확장. 운해 평원 동쪽 너머 빙정궁, 옥좌대 북쪽 너머 봉황대, 성운원 북쪽의 천공 투기장 (레이드)
		{ id = "frost", name = "빙정궁", at = Vector3.new(620, SY, 520), radius = 190, ground = Color3.fromRGB(215, 235, 250), material = Enum.Material.Glacier,
			camps = { { enemy = "frostguard", count = 3, at = Vector3.new(560, SY, 460) }, { enemy = "icespirit", count = 3, at = Vector3.new(560, SY, 600) }, { enemy = "frostguard", count = 2, at = Vector3.new(680, SY, 620) } },
			boss = { id = "bingje", at = Vector3.new(700, SY, 470) } },
		{ id = "phoenix", name = "봉황대", at = Vector3.new(0, SY, -1120), radius = 180, ground = Color3.fromRGB(150, 60, 40), material = Enum.Material.Basalt,
			camps = { { enemy = "phoenixguard", count = 3, at = Vector3.new(-80, SY, -1060) }, { enemy = "flamesage", count = 3, at = Vector3.new(80, SY, -1060) }, { enemy = "phoenixguard", count = 2, at = Vector3.new(0, SY, -1180) } },
			boss = { id = "yeombong", at = Vector3.new(0, SY, -1220) } },
		{ id = "raidarena", name = "천공 투기장", at = Vector3.new(-620, SY, -760), radius = 300, ground = Color3.fromRGB(200, 190, 175), material = Enum.Material.Slate, raid = true },
		-- 1.8판: 뇌정봉 남쪽의 비천폭 (하늘에서 떨어지는 폭포), 운해 평원 남쪽 너머의 청학봉
		{ id = "falls", name = "비천폭", at = Vector3.new(640, SY, -800), radius = 170, ground = Color3.fromRGB(110, 150, 120), material = Enum.Material.Grass,
			camps = { { enemy = "waterspirit", count = 3, at = Vector3.new(580, SY, -740) }, { enemy = "fallsguard", count = 3, at = Vector3.new(700, SY, -860) } },
			boss = { id = "pokryong", at = Vector3.new(660, SY, -900) } },
		{ id = "crane", name = "청학봉", at = Vector3.new(0, SY, 1250), radius = 180, ground = Color3.fromRGB(225, 235, 230), material = Enum.Material.Marble,
			camps = { { enemy = "craneguard", count = 3, at = Vector3.new(-70, SY, 1200) }, { enemy = "cranemaster", count = 3, at = Vector3.new(70, SY, 1300) } },
			boss = { id = "seonhak", at = Vector3.new(0, SY, 1350) } },
		-- 2.7판: 천상 확장. 청학봉 서쪽의 운무 죽림, 동쪽의 월광 호수, 봉황대 북쪽 너머의 금운사
		{ id = "bamboo", name = "운무 죽림", at = Vector3.new(-560, SY, 1000), radius = 180, ground = Color3.fromRGB(118, 156, 96), material = Enum.Material.Grass,
			camps = { { enemy = "jukgeom", count = 3, at = Vector3.new(-500, SY, 940) }, { enemy = "jukseon", count = 3, at = Vector3.new(-620, SY, 1060) }, { enemy = "jukgeom", count = 2, at = Vector3.new(-640, SY, 920) } },
			boss = { id = "jukwang", at = Vector3.new(-600, SY, 1090) } },
		{ id = "moonlake", name = "월광 호수", at = Vector3.new(560, SY, 1050), radius = 180, ground = Color3.fromRGB(196, 210, 230), material = Enum.Material.Marble,
			camps = { { enemy = "moonspirit", count = 3, at = Vector3.new(500, SY, 990) }, { enemy = "lakeguard", count = 3, at = Vector3.new(620, SY, 1110) }, { enemy = "moonspirit", count = 2, at = Vector3.new(640, SY, 980) } },
			boss = { id = "wolyeong", at = Vector3.new(560, SY, 1150) } },
		{ id = "goldtemple", name = "금운사", at = Vector3.new(0, SY, -1600), radius = 190, ground = Color3.fromRGB(236, 214, 156), material = Enum.Material.Marble,
			camps = { { enemy = "goldmonk", count = 3, at = Vector3.new(-80, SY, -1540) }, { enemy = "guardlion", count = 2, at = Vector3.new(80, SY, -1540) }, { enemy = "goldmonk", count = 2, at = Vector3.new(0, SY, -1650) } },
			boss = { id = "geumgang", at = Vector3.new(0, SY, -1700) } },
		-- 3.1판: 윤회대. 천궁 서쪽, 다른 섬보다 높이 떠 있다. 가운데 환생 제단, 뒤편에 거대한 윤회륜
		{ id = "rinnedae", name = "윤회대", at = Vector3.new(-640, SY + 40, 280), radius = 130, safe = true, ground = Color3.fromRGB(226, 220, 242), material = Enum.Material.Marble },
		-- 3.15판 천상 확장: 뇌정봉 동쪽 너머 극광대 (하늘에 극광이 흐른다), 성운원 서쪽 너머 선계 정원 (복사꽃과 신선의 정원)
		{ id = "aurora", name = "극광대", at = Vector3.new(1280, SY, -160), radius = 185, ground = Color3.fromRGB(180, 220, 220), material = Enum.Material.Glacier,
			camps = { { enemy = "icespirit", count = 3, at = Vector3.new(1210, SY, -90) }, { enemy = "starspirit", count = 3, at = Vector3.new(1300, SY, -260) }, { enemy = "frostguard", count = 3, at = Vector3.new(1360, SY, -80) } },
			boss = { id = "geukgwang", at = Vector3.new(1370, SY, -170) } },
		{ id = "peachgarden", name = "선계 정원", at = Vector3.new(-1280, SY, -160), radius = 185, ground = Color3.fromRGB(150, 196, 120), material = Enum.Material.Grass,
			camps = { { enemy = "cranemaster", count = 3, at = Vector3.new(-1210, SY, -90) }, { enemy = "jukseon", count = 3, at = Vector3.new(-1300, SY, -260) }, { enemy = "moonspirit", count = 3, at = Vector3.new(-1360, SY, -80) } },
			boss = { id = "doseon", at = Vector3.new(-1370, SY, -170) } },
	},
	-- 다리: 섬 번호 둘 (hidden = 거의 보이지 않는다)
	bridges = { { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 2, 6, hidden = true }, { 2, 7 }, { 5, 8 }, { 4, 9 }, { 3, 10 }, { 2, 11 }, { 11, 12 }, { 11, 13 }, { 8, 14 }, { 1, 15 }, { 3, 16 }, { 4, 17 } },
}
Config.SKY_BY_ID = {}
for _, isl in ipairs(Config.SKY.islands) do
	Config.SKY_BY_ID[isl.id] = isl
end
function Config.skyIslandAt(pos: Vector3): any
	if pos.Y < SY - 300 then
		return nil
	end
	-- 지옥 (더 높은 곳)은 지옥의 구역을 돌려준다
	if (Config :: any).hellZoneAt and pos.Y > SY + 2000 then
		return (Config :: any).hellZoneAt(pos)
	end
	for _, isl in ipairs(Config.SKY.islands) do
		if Vector3.new(pos.X - isl.at.X, 0, pos.Z - isl.at.Z).Magnitude <= isl.radius + 4 then
			return isl
		end
	end
	return nil
end
-- 숨은 사부: 금 간 허공의 아공선인 (지도에 나오지 않는다)
Config.MASTERS.agong = { name = "아공선인", at = Vector3.new(-760, SY + 1.6, 640), region = "금 간 허공 (천상계)", regionId = "subspace", secret = true,
	quote = "발밑을 잘 살펴라. 이곳의 땅은 가끔 접힌다.", rumor = "천상계 운해 평원의 서쪽 끝에서, 보이지 않는 다리가 허공으로 이어진다더라" }
-- 천궁 정자의 운류자 (누구나 찾을 수 있다), 성운원 깊은 곳의 성하노군 (숨은 사부)
-- 3.1판 극의 사부: 천상 윤회대의 황혼권존 (세 번 환생한 자에게만 모습을 보인다)
-- 3.16판 극 공백권의 사부: 세상 끝 너머 망각의 정원의 격자지기 (지도에 나오지 않는다. 무너지는 돌길로만 닿는다)
Config.MASTERS.geuknull = { name = "격자지기", at = Config.EGGS.edge.garden + Vector3.new(12, 2.6, -8), region = "세상 끝 너머 (망각의 정원)", regionId = "edge", secret = true,
	quote = "여기까지 온 자는 네가 열한 번째다. 앞의 열은 모두 돌아갔다.", rumor = "세상 끝 벼랑 너머, 무너지는 돌길 끝에 떠 있는 정원에서 허공에 격자를 긋는 자가 있다더라" }
Config.MASTERS.geukilwol = { name = "황혼권존", at = Vector3.new(-590, SY + 41.6, 330), region = "윤회대 (천상계)", regionId = "rinnedae", secret = true,
	quote = "해가 지는 이 짧은 때가 좋다. 해와 달이 함께 보이지.", rumor = "천상 윤회대, 해와 달 사이의 노을 속에 권존보다 먼저 권존이었던 이가 서 있다더라" }
-- 3.22판 극 광속권의 사부: 지옥 황천 나루의 질주귀
Config.MASTERS.geukspeed = { name = "질주귀", at = Vector3.new(96, 8000 + 1.6, 34), region = "지옥 (황천 나루)", regionId = "hwangcheon", secret = true,
	quote = "말을 다 듣고 출발하면 늦는다. 따라와라.", rumor = "저승 너머 황천 나루에, 사신보다 빠르다는 귀신이 서 있다더라" }
Config.MASTERS.unryu = { name = "운류자", at = Vector3.new(-100, SY + 1.6, -100), region = "천궁 (천상계)", regionId = "skytown",
	quote = "밀어 보거라. 구름은 밀린 만큼 되돌아온다.", rumor = "천상계 천궁 북서쪽 정자에 구름처럼 앉은 노인이 있다더라" }
-- 3.19판 새 권법의 사부 열하나 (상급 셋은 마을 남쪽 청운 들판, 지도에 나온다. 나머지는 숨은 사부)
Config.MASTERS.cheolsae = { name = "철쇄노인", at = Vector3.new(150, 1.6, 420), region = "청운 들판 동쪽", regionId = "field",
	quote = "손목을 내밀어 보거라. 쥐는 법부터 다시 가르쳐야겠구나.", rumor = "청운 마을 남쪽 들판 동쪽에 쇠사슬을 허리에 감은 노인이 있다더라" }
Config.MASTERS.yeokryu = { name = "역류객", at = Vector3.new(-150, 1.6, 420), region = "청운 들판 서쪽", regionId = "field",
	quote = "먼저 쳐 보아라. 나는 기다리는 쪽이다.", rumor = "청운 마을 남쪽 들판 서쪽에 늘 눈을 감고 서 있는 사람이 있다더라" }
Config.MASTERS.jilpung = { name = "질풍랑", at = Vector3.new(300, 1.6, 270), region = "청운 마을 동남쪽 들판", regionId = "wilds",
	quote = "따라와 보아라. 따라오면 가르쳐 주마.", rumor = "청운 마을 동남쪽 들판에 잠시도 가만히 있지 않는 젊은이가 있다더라" }
Config.MASTERS.sanak = { name = "붕산노조", at = Vector3.new(1600, 1.6, 420), region = "붉은 황야", regionId = "badlands",
	quote = "저 바위는 내가 쪼갰다. 사십 년이 걸렸지.", rumor = "붉은 황야 남쪽, 갈라진 바위 언덕 위에 산처럼 앉은 노인이 있다더라" }
Config.MASTERS.binghon = { name = "빙혼노니", at = Vector3.new(260, 1.6, -1980), region = "북방 설산 얼음 벼랑", regionId = "snow", secret = true,
	quote = "추위를 견디러 왔느냐, 얼음을 배우러 왔느냐.", rumor = "북방 설산 동쪽 얼음 벼랑 아래, 얼어붙은 폭포 앞에 숨결이 하얀 노니가 있다더라" }
Config.MASTERS.cheonok = { name = "옥진인", at = Vector3.new(-3050, 1.6, 1050), region = "석림 옥 기둥", regionId = "stoneforest", secret = true,
	quote = "기둥에 손대지 마라. 옥은 사람의 손때를 오래 기억한다.", rumor = "서쪽 끝 석림, 옥처럼 푸른 기둥 사이에 앉아 돌을 다듬는 이가 있다더라" }
Config.MASTERS.cheonjong = { name = "종지기", at = Vector3.new(3000, 1.6, -2900), region = "단풍산 꼭대기", regionId = "maple", secret = true,
	quote = "오늘 종은 이미 울렸다. 내일 새벽에 다시 오너라.", rumor = "동북쪽 끝 단풍산 꼭대기, 낡은 종 아래 하루에 한 번 종을 치는 이가 있다더라" }
-- 3.88판: 운무 차밭 보스 (다선) 싸움터 한가운데에 있었다. 차밭 남쪽 가장자리의 조용한 연못가로
Config.MASTERS.myeonggyeong = { name = "명경선", at = Vector3.new(-3300, 1.6, -2610), region = "운무 차밭 거울 연못", regionId = "teafield", secret = true,
	quote = "연못을 오래 들여다보지 마라. 비친 얼굴이 먼저 말을 걸어온다.", rumor = "서북쪽 끝 운무 차밭 남쪽 가장자리, 거울처럼 맑은 연못가에 앉은 신선이 있다더라" }
Config.MASTERS.chocheonryong = { name = "천룡진인", at = Vector3.new(1250, 1.6, -120), region = "천룡봉 동쪽 용의 등뼈", regionId = "peak", secret = true,
	quote = "어깨에 힘이 들어갔구나. 그 힘부터 빼고 오너라.", rumor = "천룡봉 동쪽, 용의 등뼈처럼 솟은 바위 위에 금빛 수염의 진인이 서 있다더라" }
Config.MASTERS.cheonha = { name = "패왕", at = Vector3.new(4300, 1.6, -250), region = "황사 협곡 무너진 왕좌", regionId = "canyon", secret = true,
	quote = "이 자리가 비어 있어 앉았을 뿐이다. 나를 왕이라 부르지 마라.", rumor = "동쪽 끝 황사 협곡, 무너진 돌 왕좌에 홀로 앉은 사내가 있다더라" }
-- 3.75판 사신천왕권의 사부: 동북쪽 맨 끝 사신대 (네 신수의 석상이 둘러선 대. 지도에 나오지 않는다)
Config.MASTERS.sashin = { name = "사신왕", at = Vector3.new(4100, 1.6, -4100), region = "동북쪽 맨 끝 사신대", regionId = "sashin", secret = true,
	quote = "네 방위의 신수가 너를 지켜보고 있다. 함부로 움직이지 마라.", rumor = "동북쪽 맨 끝, 아무도 가지 않는 들판에 네 신수의 석상이 둘러선 돌대가 있다더라" }
Config.MASTERS.seongha = { name = "성하노군", at = Vector3.new(-760, SY + 1.6, -270), region = "성운원 깊은 곳 (천상계)", regionId = "nebula", secret = true,
	quote = "방금 별 하나가 떨어졌다. 주워 오면 이야기를 들려주마.", rumor = "천상계 성운원의 가장 깊은 곳, 성군의 등 뒤에 별을 헤아리는 노인이 있다더라" }
-- 초월 권법의 사부: 매화원 가장 깊은 곳, 철 모르고 벚꽃이 흩날리는 언덕의 천앵선 (지도에 나오지 않는다)
Config.SAKURA_HILL = Vector3.new(-760, 0, -760)
Config.MASTERS.chomaehwa = { name = "천앵선", at = Config.SAKURA_HILL + Vector3.new(0, 4.6, 0), region = "매화원 깊은 곳 (벚꽃 언덕)", regionId = "plum", secret = true,
	quote = "꽃잎을 밟지 말고 돌아서 오너라. 이 철엔 한 장 한 장이 아깝다.", rumor = "매화원 가장 깊은 곳, 철 모르고 벚꽃이 흩날리는 언덕에 부채 든 이가 있다더라" }

-- 초·취팔선권의 사부: 취선 주막 남쪽 길가, 술독이 쌓인 마루의 만취선 (지도에 나오지 않는다)
Config.SOJU_HILL = Vector3.new(-170, 0, 980)
Config.MASTERS.chochwi = { name = "만취선", at = Config.SOJU_HILL + Vector3.new(0, 3.2, 0), region = "취선 주막 남쪽 (술독 마루)", regionId = "tavern", secret = true,
	quote = "한잔하겠느냐. 싫으면 앉아서 바람이나 쐬다 가거라.", rumor = "취선 주막에서 남쪽 길로 조금 내려가면, 술독이 산처럼 쌓인 마루에서 수건을 머리에 동여맨 노인이 코를 곤다더라" }

-- 1.9판 초·혈마신수의 사부: 혈교 본산 성벽 밖 북동쪽 끝, 혈월 제단의 혈월선 (지도에 나오지 않는다)
Config.REAPER_ALTAR = Vector3.new(2080, 0, -2080)
Config.MASTERS.chohyeolma = { name = "혈월선", at = Config.REAPER_ALTAR + Vector3.new(0, 3.3, 0), region = "혈교 본산 밖 (혈월 제단)", regionId = "cult", secret = true,
	quote = "달이 뜨기 전에 볼일을 마치거라. 그 뒤로는 나도 낫을 거두지 못한다.", rumor = "혈교 본산의 북동쪽 성벽 너머, 핏빛 달이 걸린 돌단에 거꾸로 꽂힌 붉은 낫이 있다더라" }

-- 2.0판 초·벽력신권의 사부: 뇌운 고원 동쪽 벼랑 끝, 쇠기둥 봉우리의 뇌천선 (지도에 나오지 않는다)
Config.THUNDER_PEAK = Vector3.new(920, 0, 560)
Config.MASTERS.chobyeok = { name = "뇌천선", at = Config.THUNDER_PEAK + Vector3.new(0, 6.4, 0), region = "뇌운 고원 동쪽 벼랑 끝 (쇠기둥 봉우리)", regionId = "plateau", secret = true,
	quote = "공기가 비릿하지 않으냐. 곧 벼락이 떨어진다. 한 걸음 물러서라.", rumor = "뇌운 고원에서 동쪽 벼랑으로 가면, 벼락이 그치지 않는 쇠기둥 봉우리 위에 앉은 노인이 있다더라" }
-- 2.7판 초·창해신권의 사부: 서해 바닷가, 반쯤 모래에 묻힌 옛 고래 뼈 위의 고경선 (지도에 나오지 않는다)
Config.WHALE_ROCK = Vector3.new(-1880, 0, 1190)
Config.MASTERS.chochanghae = { name = "고경선", at = Config.WHALE_ROCK + Vector3.new(0, 7.4, -6), region = "서해 바닷가 고래 뼈 바위", regionId = "coast", secret = true,
	quote = "고래 뼈에 앉지 마라. 아직 바다의 숨이 남아 있다.", rumor = "창해각에서 북쪽 바닷가로 가면, 모래에 반쯤 묻힌 거대한 고래 뼈 위에 앉아 파도 소리를 듣는 노인이 있다더라" }
-- 3.8판 공백권: 세상의 남동쪽 끝, 지도에 그려지지 않은 '빈칸'에 선 이름 없는 자 (이스터에그, 지도·이야기에 나오지 않는다)
Config.NULL_SPOT = Vector3.new(4120, 0, 4120)
-- 3.16.3판: 이름 없는 자는 빛나는 장식 없이, 큰 바위 바로 옆에 기대어 서 있는 수수한 사람이다 (멀리서는 잘 안 보인다)
--   plain: 발밑 진 없음 · 이름표는 가까이 가야 보인다 · 수수한 빛깔. lean: 바위 쪽 (오른쪽)으로 기운 각도, rock: 바위까지 거리
Config.MASTERS.gongbaek = { name = "???", at = Config.NULL_SPOT + Vector3.new(0, 0.05, 0), region = "???", regionId = "null", secret = true,
	plain = true, lean = 11, rock = 6.3,
	quote = "...", rumor = "...세상 남동쪽 끝, 큰 바위 옆에 누가 서 있다는데, 말을 들은 사람은 없다더라" }
-- 3.7판 몽유권 (예전 호접몽권)의 사부: 남서쪽 연화정 정자 위에서 꾸벅꾸벅 조는 몽선 (지도에 나오지 않는다)
Config.MASTERS.hojeop = { name = "몽선", at = Vector3.new(-2400, 4.1, 3100), region = "남서쪽 연못 연화정", regionId = "lotus", secret = true,
	quote = "으음… 아직 꿈속이다. 나를 만나려거든 꿈에서 만나세.", rumor = "남서쪽 먼 연못 한가운데 정자에서, 해가 떠도 졸고 있는 노인이 있다더라. 두 번 다시 태어난 자의 꿈만 들어준다고" }
-- 3.4판 초·성하신권의 사부: 천상계 성운원 남쪽 끝, 혼천의가 도는 별 관측대 (관성대)의 천성선 (지도에 나오지 않는다)
Config.STAR_TERRACE = Vector3.new(-600, SY, -20)
Config.MASTERS.chosengha = { name = "천성선", at = Config.STAR_TERRACE + Vector3.new(0, 4.4, 0), region = "성운원 남쪽 끝 관성대 (천상계)", regionId = "nebula", secret = true,
	quote = "조용히 하거라. 별을 세던 중이었다.", rumor = "성운원 남쪽 끝, 구리 고리가 저절로 도는 둥근 관측대 위에서 지팡이로 별을 헤아리는 노인이 있다더라" }
-- 2.4판 만목신권의 사부: 남서쪽 들판 만목원의 목선 (지도에는 만목원만 나온다)
Config.ANCIENT_GROVE = Vector3.new(-1700, 0, 1600)
Config.MASTERS.manmok = { name = "목선", at = Config.ANCIENT_GROVE + Vector3.new(0, 2.6, 0), region = "남서쪽 들판 깊은 숲 (만목원)", regionId = "grove", secret = true,
	quote = "나무 한 그루 키우는 데 삼십 년이 걸렸다. 너는 얼마나 걸리겠느냐.", rumor = "남서쪽 들판의 비틀린 고목들이 둥글게 선 숲 한가운데, 이끼 덮인 돌에 앉은 노인이 있다더라" }
-- 2.0판 각성 사부: 모든 각성 권법(진)은 상급 수련장의 각성선인에게서만 각성할 수 있다 (가까이 가야 한다)
Config.AWAKEN_MASTER = { name = "각성선인", at = Vector3.new(330, 0, -395), range = 30, quote = "권법이 바뀌려면 먼저 몸에 완전히 익어야 한다." }

-- 천정 (天晶): 천상계에서만 나오는 빛나는 돌. 천상 상점에서 쓴다
-- 3.12판: 은자는 운 (뽑기·소모품), 천정은 확정 (골라서 올리기·천상 꾸미기). 은자로는 살 수 없는 것만 판다
Config.SKY_GEMS = { enemy = 2, elite = 4, boss = 80, meteor = 60 }
-- 3.102.23판: 천상 보스의 천정을 섬 순서대로 늘린다 (첫 보스 80 → 한 섬마다 +8%, 마지막 비상왕은 약 190). 전엔 모두 80
local skyBossOrder: { [string]: number }? = nil
function Config.skyBossGems(id: string?): number
	local G = Config.SKY_GEMS
	if not skyBossOrder then
		local t = {}
		local k = 0
		for _, isl in ipairs(Config.SKY.islands) do
			if isl.boss and isl.boss.id then
				k += 1
				t[isl.boss.id] = k
			end
		end
		skyBossOrder = t
	end
	local k = (id and skyBossOrder and skyBossOrder[id]) or 1
	return math.floor(G.boss * (1 + 0.08 * (k - 1)))
end
Config.SKY_SHOP = {
	{ id = "skytint", name = "천상 빛깔", icon = "🌌", cost = 500, desc = "지금 쓰는 권법의 시그니처 장신구를 별빛 도는 천상 빛깔로 (권법마다 한 번, 메뉴로 켜고 끈다)" },
	{ id = "skyaura", name = "천상 오라", icon = "💫", cost = 2000, desc = "몸 둘레에 천정 조각 셋이 맴돌고 발밑에 별빛이 인다 (한 번 사면 늘)" },
	{ id = "cloudmount", name = "날개구름 (탈것)", icon = "☁", cost = 600, desc = "가장 빠른 탈것. 천정으로만 얻는다" },
	{ id = "skyelixir", name = "천상 영약", icon = "✨", cost = 30, desc = "10분 동안 주는 피해 +15%" },
	{ id = "wine", name = "선로주", icon = "🍶", cost = 120, desc = "천상의 이슬로 빚은 술 (초·취팔선권의 재료)" },
	{ id = "skyscroll10", name = "천상 두루마리 묶음", icon = "📚", cost = 480, desc = "심법 두루마리 열" },
}
-- 3.12판 심법 확정 강화 (천정): 가진 심법 하나를 골라 등급을 한 칸 올린다 (천상까지). [지금 등급] = 드는 천정
-- 3.102.26판: 뒤 섬 보스가 천정을 더 주게 되어 (80 → 188) 후반에 사는 것만 올렸다. 천상에 갓 올라온 사람이 사는 것 (영약 · 선로주 · 빛깔 · 날개구름 · 앞 세 칸 강화) 은 그대로
Config.SKY_REFINE = { 80, 200, 500, 1800, 4800 }
-- 시그니처 장신구가 있는 권법인가 (천상 빛깔을 입힐 수 있는가)
function Config.hasGear(st: any): boolean
	return st ~= nil and (st.fans or st.soju or st.scythe or st.gauntlets or st.pearls or st.staff or st.ashHalo or st.dreamMoon or st.nullCubes or st.wheel or st.chains or st.wisps or st.crown or st.sunMoonOrbs) == true
end
-- 2.5판: 초월 권법의 재료 (천상계에서만 얻는다). 넷 모두 얻는 길이 다르다
--   천앵 꽃잎: 청학봉 섬의 적이 떨어뜨린다 (선학은 한 무더기)
--   선로주: 천궁 상점에서 천정으로 빚는다
--   혈월정: 밤에만, 천상계 어디서든 적이 떨어뜨린다 (보스는 여럿)
--   뇌정석: 천상계의 보스만 떨어뜨린다 (뇌제는 더 많이)
Config.SKY_MATS = {
	{ id = "petal", name = "천앵 꽃잎", icon = "🌸", how = "청학봉 섬의 적 (선학은 꼭 둘)", island = "crane", chance = 0.35, boss = 12 },
	{ id = "wine", name = "선로주", icon = "🍶", how = "천궁 상점에서 천정으로 빚는다", shop = 120 },
	{ id = "bloodmoon", name = "혈월정", icon = "🔴", how = "밤에 천상계의 적 (보스는 꼭 둘)", night = true, chance = 0.55, boss = 6 }, -- 3.2.7판: 밤이 6분 → 2분이라 0.25 → 0.55,
	{ id = "thunderstone", name = "뇌정석", icon = "⚡", how = "천상계의 보스만 (한 번에 둘)", bossOnly = 3, bossBonus = { noeje = 8 } },
	{ id = "tidepearl", name = "비천 진주", icon = "🐚", how = "비천폭 섬의 적 (비천은 꼭 둘)", island = "falls", chance = 0.3, boss = 10 },
	{ id = "stardust", name = "별가루", icon = "✨", how = "성운원 섬의 적 (성군은 꼭 둘)", island = "nebula", chance = 0.3, boss = 10 },
}
Config.MAT_DROP_MAX = 2 -- 2.7.7판: 한 번에 얻는 천상 재료는 많아야 둘 (보스의 "한 무더기"도 둘)
Config.SKY_MAT_BY_ID = {}
for _, m in ipairs(Config.SKY_MATS) do
	Config.SKY_MAT_BY_ID[m.id] = m
end
-- 초월 권법의 조건: 원래 권법 숙련 20 + 각성 권법 숙련 20 (2.9판: 늘 그 권법 자신의 각성 권법) + 천상 재료 (시련에 한 번, 배울 때 한 번)
Config.TRANSCEND_REQ = {
	chomaehwa = { base = "maehwa", awakened = "maehwa2", lv = 20, challenge = { petal = 15 }, learn = { petal = 30 } },
	chochwi = { base = "chwi", awakened = "chwi2", lv = 20, challenge = { wine = 2 }, learn = { wine = 4 } },
	chohyeolma = { base = "hyeolma", awakened = "hyeolma2", lv = 20, challenge = { bloodmoon = 12 }, learn = { bloodmoon = 24 } },
	chobyeok = { base = "byeokryeok", awakened = "byeokryeok2", lv = 20, challenge = { thunderstone = 10 }, learn = { thunderstone = 20 } },
	chochanghae = { base = "changhae", awakened = "changhae2", lv = 20, challenge = { tidepearl = 10 }, learn = { tidepearl = 20 } },
	-- 3.4판: 성하신권에는 각성 권법(진)이 없어 원래 권법만 (재료를 더 많이)
	chosengha = { base = "seongha", lv = 20, challenge = { stardust = 12 }, learn = { stardust = 24 } },
	-- 3.19판 초·천룡파천장: 진 천룡파천장까지, 뇌석 (용은 뇌운 속에서 자란다)
	chocheonryong = { base = "cheonryong", awakened = "cheonryong2", lv = 20, challenge = { thunderstone = 10 }, learn = { thunderstone = 20 } },
}
for sid, R in pairs(Config.TRANSCEND_REQ) do
	for _, st in ipairs(Config.Styles) do
		if st.id == sid then
			st.unlockHint = (st.unlockHint or "") .. string.format(R.awakened and ". 그리고 원래 권법과 각성 권법(진)을 숙련 %d까지, 천상계에서만 나는 재료를 모아야 한다" or ". 그리고 원래 권법을 숙련 %d까지, 천상계에서만 나는 재료를 모아야 한다", R.lv)
		end
	end
end
Config.SKY_SHOP_BY_ID = {}
for _, it in ipairs(Config.SKY_SHOP) do
	Config.SKY_SHOP_BY_ID[it.id] = it
end

-- 3.19.8판: 처치 연출 (킬 이펙트) 을 없앴다. 천정으로 산 연출은 다음에 들어올 때 산 값만큼 천정으로 돌려준다 (업적 전용 연출은 값이 없다)
Config.KILL_FX_REFUND = {
	plum = 200, sakura = 600, fire = 400, karma = 800, thunder = 400, skythunder = 900, sea = 450, wind = 350, ripple = 250, vajra = 400,
	shadow = 350, blood = 450, sunmoon = 800, null = 700, cloud = 250, galaxy = 900, clock = 900, vine = 500, dream = 700, jar = 300,
	taiji = 800, wheel = 800, mirror = 600, void = 700,
}
-- 운석 낙하: 천상계에 사람이 있으면 몇 분마다 섬 어딘가에 운석이 떨어지고 운석 수호수가 나타난다
Config.METEOR = { every = 300, first = 90, warn = 6, life = 150 }
-- 천상계의 보스 셋: 체력은 아주 많고 공격은 덜 아프다 (전투력은 땅의 마지막 보스보다 조금 위)
Config.Bosses.noeje = variant(Config.Bosses.cheonmun, { name = "뇌제 · 뇌정봉의 주인", shirt = Color3.fromRGB(60, 70, 150), pants = Color3.fromRGB(25, 30, 70), hp = 450000, posture = 1200, scale = 3.0, speed = 15, coins = 120000, xp = 15000, respawn = 300, mult = 2.5,
	patterns = {
		P("rain", "천뢰", 1, { count = 8, radius = 8, spread = 26, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(150, 190, 255), hit = hit(0, 0, 0, 28, 50, 0.9, 25) }),
		P("charge", "뇌광 돌진", 1, { length = 56, width = 10, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 31, 55, 0.9, 55) }),
		P("donut", "뇌운 고리", 2, { inner = 9, outer = 30, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 35, 60, 1.0, 45) }),
		P("summon", "뇌령들아!", 2, { enemy = "thunderimp", count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_overhead" }),
		P("quake", "만뢰 강림", 3, { radius = 26, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 49, 100, 1.4, 70, 25) }),
	} })
Config.Bosses.seonggun = variant(Config.Bosses.hyeolrang, { name = "성군 · 성운원의 주인", shirt = Color3.fromRGB(110, 70, 200), pants = Color3.fromRGB(35, 20, 70), hp = 480000, posture = 1200, scale = 2.8, speed = 17, coins = 130000, xp = 16000, respawn = 300, mult = 2.5,
	patterns = {
		P("rain", "유성우", 1, { count = 9, radius = 8, spread = 28, warn = 1.0, cd = 7, pose = "w_dual", fx = "star", color = Color3.fromRGB(200, 140, 255), hit = hit(0, 0, 0, 28, 50, 0.9, 25) }),
		P("leap", "성운 낙하", 1, { radius = 16, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 38, 70, 1.2, 45, 20) }),
		P("summon", "별의 영들", 2, { enemy = "starspirit", count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_dual" }),
		P("donut", "은하 고리", 2, { inner = 9, outer = 30, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 35, 60, 1.0, 45) }),
		P("quake", "성운 붕괴", 3, { radius = 26, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 49, 100, 1.4, 70, 25) }),
	} })
Config.Bosses.cheonjon = variant(Config.Bosses.cheonmun, { name = "천존 · 천궁 옥좌의 주인", shirt = Color3.fromRGB(255, 245, 215), pants = Color3.fromRGB(200, 160, 70), hp = 650000, posture = 1600, scale = 3.4, speed = 15, coins = 250000, xp = 30000, respawn = 300, mult = 3,
	patterns = {
		P("rain", "천벌", 1, { count = 10, radius = 9, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(255, 230, 150), hit = hit(0, 0, 0, 31, 55, 0.9, 25) }),
		P("donut", "옥좌의 고리", 1, { inner = 10, outer = 32, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 38, 65, 1.0, 45) }),
		P("leap", "하늘 내려찍기", 2, { radius = 18, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 42, 80, 1.3, 50, 20) }),
		P("charge", "천존 돌격", 2, { length = 60, width = 11, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 35, 60, 1.0, 60) }),
		P("summon", "천위대!", 2, { enemy = "throneguard", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("quake", "천지개벽", 3, { radius = 30, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 56, 120, 1.5, 80, 30) }),
	} })

-- 1.8판: 세상 끝 네 땅의 주인 (천문보다 위, 천상계 보스보다 아래)
Config.Bosses.pungyeop = variant(Config.Bosses.cheonmun, { name = "풍엽 · 단풍산의 주인", shirt = Color3.fromRGB(220, 80, 30), pants = Color3.fromRGB(110, 35, 20), hp = 560000, posture = 900, scale = 3.2, speed = 15, coins = 60000, xp = 8000, respawn = 300, mult = 1.9,
	patterns = {
		P("rain", "낙엽비", 1, { count = 10, radius = 8, spread = 28, warn = 1.0, cd = 7, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 140, 50), hit = hit(0, 0, 0, 28, 50, 0.9, 25) }),
		P("donut", "단풍 회오리", 1, { inner = 9, outer = 30, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 35, 60, 1.0, 45) }),
		P("charge", "가을바람", 2, { length = 58, width = 11, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 32, 56, 0.9, 55) }),
		P("quake", "만산홍엽", 3, { radius = 28, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 53, 106, 1.4, 70, 25) }),
	} })
Config.Bosses.seokwang = variant(Config.Bosses.cheonmun, { name = "석왕 · 석림의 주인", shirt = Color3.fromRGB(140, 140, 130), pants = Color3.fromRGB(80, 80, 75), hp = 640000, posture = 1100, scale = 3.8, speed = 13, coins = 65000, xp = 8500, respawn = 300, mult = 2.0,
	patterns = {
		P("leap", "바위 낙하", 1, { radius = 18, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 41, 76, 1.2, 50, 20) }),
		P("donut", "돌기둥 고리", 1, { inner = 10, outer = 30, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 36, 62, 1.0, 45) }),
		P("summon", "석림 정령들아", 2, { enemy = "karstsprite", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("quake", "만석붕괴", 3, { radius = 30, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 56, 110, 1.5, 75, 28) }),
	} })
Config.Bosses.gyunwang = variant(Config.Bosses.cheonmun, { name = "균왕 · 거균림의 주인", shirt = Color3.fromRGB(200, 50, 60), pants = Color3.fromRGB(240, 230, 210), hp = 720000, posture = 1100, scale = 3.6, speed = 14, coins = 70000, xp = 9000, respawn = 300, mult = 2.1,
	patterns = {
		P("rain", "포자비", 1, { count = 12, radius = 8, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(190, 120, 255), hit = hit(0, 0, 0, 29, 52, 0.9, 25) }),
		P("summon", "포자 귀졸들", 2, { enemy = "sporeimp", count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_overhead" }),
		P("charge", "버섯 돌진", 2, { length = 56, width = 12, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 34, 58, 1.0, 60) }),
		P("quake", "독포자 폭발", 3, { radius = 30, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 57, 112, 1.5, 75, 28) }),
	} })
Config.Bosses.dason = variant(Config.Bosses.cheonmun, { name = "다선 · 운무 차밭의 주인", shirt = Color3.fromRGB(230, 240, 220), pants = Color3.fromRGB(100, 140, 90), hp = 800000, posture = 1200, scale = 3.0, speed = 17, coins = 80000, xp = 10000, respawn = 300, mult = 2.2,
	patterns = {
		P("rain", "찻잎비", 1, { count = 11, radius = 8, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(170, 230, 140), hit = hit(0, 0, 0, 31, 54, 0.9, 25) }),
		P("leap", "운무 낙하", 1, { radius = 18, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 42, 78, 1.2, 50, 20) }),
		P("donut", "찻물 고리", 2, { inner = 10, outer = 32, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 38, 64, 1.0, 45) }),
		P("quake", "운무 만개", 3, { radius = 30, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 59, 116, 1.5, 78, 28) }),
	} })

-- 1.7판: 새 섬의 주인 둘과, 천공 투기장에 정해진 때마다 내려오는 레이드 보스
Config.Bosses.bingje = variant(Config.Bosses.cheonmun, { name = "빙제 · 빙정궁의 주인", shirt = Color3.fromRGB(190, 225, 255), pants = Color3.fromRGB(60, 100, 160), hp = 820000, posture = 1800, scale = 3.3, speed = 15, coins = 320000, xp = 36000, respawn = 300, mult = 3.4,
	patterns = {
		P("rain", "빙우", 1, { count = 10, radius = 8, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(190, 235, 255), hit = hit(0, 0, 0, 32, 58, 1.0, 25) }),
		P("donut", "설한 고리", 1, { inner = 10, outer = 32, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 39, 66, 1.1, 45) }),
		P("summon", "얼음 정령들아", 2, { enemy = "icespirit", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("charge", "빙하 돌진", 2, { length = 62, width = 12, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 36, 62, 1.0, 60) }),
		P("quake", "만년빙 붕괴", 3, { radius = 30, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 59, 124, 1.6, 80, 30) }),
	} })
Config.Bosses.yeombong = variant(Config.Bosses.cheonmun, { name = "염봉 · 봉황대의 주인", shirt = Color3.fromRGB(255, 110, 40), pants = Color3.fromRGB(140, 30, 15), hp = 1000000, posture = 2000, scale = 3.5, speed = 16, coins = 420000, xp = 45000, respawn = 300, mult = 3.9,
	patterns = {
		P("rain", "불새비", 1, { count = 11, radius = 9, spread = 32, warn = 1.0, cd = 7, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 150, 60), hit = hit(0, 0, 0, 34, 60, 1.0, 25) }),
		P("leap", "봉황 낙하", 1, { radius = 19, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 43, 82, 1.3, 50, 20) }),
		P("donut", "불꽃 날개", 2, { inner = 10, outer = 34, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 41, 70, 1.1, 50) }),
		P("summon", "불새 술사들", 2, { enemy = "flamesage", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("charge", "열화 돌격", 3, { length = 64, width = 12, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 38, 64, 1.0, 60) }),
		P("quake", "봉황 재생", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 63, 130, 1.6, 80, 30) }),
	} })
Config.Bosses.cheongeop = variant(Config.Bosses.cheonmun, { name = "천겁 · 하늘의 재앙", shirt = Color3.fromRGB(40, 30, 60), pants = Color3.fromRGB(15, 10, 25), hp = 1400000, posture = 3200, scale = 5.2, speed = 15, coins = 600000, xp = 60000, respawn = 99999, mult = 4.2, raid = true,
	patterns = {
		P("rain", "겁화", 1, { count = 14, radius = 9, spread = 40, warn = 1.0, cd = 6, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(190, 80, 255), hit = hit(0, 0, 0, 32, 58, 1.0, 25) }),
		P("donut", "재앙의 고리", 1, { inner = 12, outer = 40, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 39, 68, 1.1, 50) }),
		P("summon", "겁병들아!", 2, { enemy = "throneblade", count = 4, max = 8, warn = 0.9, cd = 18, pose = "w_overhead" }),
		P("charge", "하늘 가르기", 2, { length = 80, width = 14, warn = 0.9, cd = 7, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 38, 66, 1.0, 60) }),
		P("leap", "천붕", 2, { radius = 22, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 46, 86, 1.3, 55, 22) }),
		P("quake", "천겁", 3, { radius = 40, warn = 1.7, cd = 10, pose = "w_overhead", hit = hit(0, 0, 0, 67, 140, 1.7, 90, 32) }),
	} })
Config.Bosses.pokryong = variant(Config.Bosses.cheonmun, { name = "비천 · 비천폭의 주인", shirt = Color3.fromRGB(90, 160, 220), pants = Color3.fromRGB(30, 70, 110), hp = 900000, posture = 1900, scale = 3.4, speed = 16, coins = 360000, xp = 40000, respawn = 300, mult = 3.6,
	patterns = {
		P("rain", "폭포비", 1, { count = 11, radius = 8, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(150, 210, 255), hit = hit(0, 0, 0, 32, 58, 1.0, 25) }),
		P("charge", "급류 돌진", 1, { length = 62, width = 12, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 36, 62, 1.0, 60) }),
		P("summon", "물보라 정령들", 2, { enemy = "waterspirit", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("quake", "천폭 낙하", 3, { radius = 31, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 60, 126, 1.6, 80, 30) }),
	} })
Config.Bosses.seonhak = variant(Config.Bosses.cheonmun, { name = "선학 · 청학봉의 주인", shirt = Color3.fromRGB(250, 250, 250), pants = Color3.fromRGB(40, 110, 90), hp = 1150000, posture = 2100, scale = 3.3, speed = 18, coins = 480000, xp = 50000, respawn = 300, mult = 4.1,
	patterns = {
		P("rain", "깃털비", 1, { count = 12, radius = 8, spread = 32, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(230, 255, 240), hit = hit(0, 0, 0, 34, 60, 1.0, 25) }),
		P("leap", "학 내리꽂기", 1, { radius = 19, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 45, 84, 1.3, 50, 22) }),
		P("donut", "날개 고리", 2, { inner = 10, outer = 34, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 41, 70, 1.1, 50) }),
		P("charge", "청학 비상", 3, { length = 66, width = 12, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 39, 66, 1.0, 60) }),
		P("quake", "학명", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 64, 132, 1.6, 80, 30) }),
	} })
-- 2.7판: 새 섬의 주인 셋
Config.Bosses.jukwang = variant(Config.Bosses.cheonmun, { name = "죽왕 · 운무 죽림의 주인", shirt = Color3.fromRGB(110, 150, 90), pants = Color3.fromRGB(50, 70, 40), hp = 1250000, posture = 2200, scale = 3.2, speed = 19, coins = 520000, xp = 54000, respawn = 300, mult = 4.3,
	patterns = {
		P("rain", "죽창 비", 1, { count = 12, radius = 7, spread = 32, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(150, 210, 110), hit = hit(0, 0, 0, 35, 62, 1.0, 25) }),
		P("charge", "대숲 질주", 1, { length = 66, width = 11, warn = 0.85, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 39, 66, 1.0, 60) }),
		P("summon", "죽림 검객들", 2, { enemy = "jukgeom", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("donut", "대숲 고리", 2, { inner = 10, outer = 34, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 42, 72, 1.1, 50) }),
		P("quake", "만죽 낙하", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 66, 136, 1.6, 80, 30) }),
	} })
Config.Bosses.wolyeong = variant(Config.Bosses.cheonmun, { name = "월영 · 월광 호수의 주인", shirt = Color3.fromRGB(225, 232, 250), pants = Color3.fromRGB(90, 100, 150), hp = 1300000, posture = 2250, scale = 3.2, speed = 18, coins = 540000, xp = 56000, respawn = 300, mult = 4.4,
	patterns = {
		P("rain", "달빛 비", 1, { count = 12, radius = 8, spread = 32, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(220, 230, 255), hit = hit(0, 0, 0, 36, 64, 1.0, 25) }),
		P("leap", "월하 낙영", 1, { radius = 19, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 46, 86, 1.3, 50, 22) }),
		P("summon", "월광 정령들", 2, { enemy = "moonspirit", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("charge", "호수 위 달그림자", 3, { length = 66, width = 12, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 41, 68, 1.0, 60) }),
		P("quake", "만월", 3, { radius = 33, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 67, 138, 1.6, 80, 30) }),
	} })
Config.Bosses.geumgang = variant(Config.Bosses.cheonmun, { name = "금강천왕 · 금운사의 주인", shirt = Color3.fromRGB(235, 175, 60), pants = Color3.fromRGB(140, 80, 30), hp = 1400000, posture = 2400, scale = 3.6, speed = 16, coins = 580000, xp = 60000, respawn = 300, mult = 4.6,
	patterns = {
		P("quake", "금강 진각", 1, { radius = 24, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 49, 96, 1.4, 60, 20) }),
		P("rain", "금빛 법륜", 1, { count = 10, radius = 9, spread = 30, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(255, 220, 120), hit = hit(0, 0, 0, 38, 66, 1.0, 25) }),
		P("summon", "사자 수호수들", 2, { enemy = "guardlion", count = 2, max = 4, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("donut", "금강 고리", 2, { inner = 10, outer = 36, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 43, 76, 1.1, 50) }),
		P("leap", "천왕 낙하", 3, { radius = 22, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 53, 100, 1.4, 60, 24) }),
		P("quake", "금강불괴", 3, { radius = 34, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 70, 144, 1.6, 80, 30) }),
	} })
------------------------------------------------------------------------
-- 3.22판 지옥: 땅 밑 저승 방의 큰 포탈 너머, 하늘이 막힌 거대한 동굴 (y = 8000). 천상계 정도의 넓이
--   황천 나루 (안전한 곳) · 삼도천 · 화탕지옥 · 도산지옥 · 아귀도 · 염라전. 적은 천상 끝 섬보다 한참 세다
------------------------------------------------------------------------
do
	local HY = 8000
	Config.HELL.y = HY
	Config.HELL.radius = 1560 -- 동굴 바닥 반지름
	Config.HELL.ceiling = 300 -- 천장 높이 (바닥에서)
	local E2 = Config.Enemies
	-- 삼도천: 원귀와 아귀
	E2.wongwi = variant(E2.shadowblade, { name = "원귀", shirt = Color3.fromRGB(186, 196, 210), pants = Color3.fromRGB(80, 90, 110), hp = 580, mult = 38, elite = true })
	E2.agwi = variant(E2.brute, { name = "아귀", shirt = Color3.fromRGB(150, 140, 120), pants = Color3.fromRGB(70, 60, 50), hp = 680, mult = 38, elite = true, scale = 1.4 })
	-- 화탕지옥: 옥졸과 화마귀
	E2.okjol = variant(E2.ironguard, { name = "옥졸", shirt = Color3.fromRGB(70, 30, 30), pants = Color3.fromRGB(30, 14, 14), hp = 720, mult = 44, elite = true, scale = 1.3 })
	E2.hwamagwi = variant(E2.assassin, { name = "화마귀", shirt = Color3.fromRGB(230, 90, 30), pants = Color3.fromRGB(90, 24, 12), hp = 600, mult = 44, elite = true })
	-- 도산지옥: 검귀와 검산 수문장
	E2.dosangeom = variant(E2.shadowblade, { name = "도산 검귀", shirt = Color3.fromRGB(160, 170, 185), pants = Color3.fromRGB(50, 54, 66), hp = 660, mult = 50, elite = true })
	E2.swordwarden = variant(E2.ironguard, { name = "검산 수문장", shirt = Color3.fromRGB(120, 124, 136), pants = Color3.fromRGB(60, 62, 72), hp = 820, mult = 50, elite = true, scale = 1.35 })
	-- 아귀도: 굶주린 망령과 아귀군
	E2.hungerwraith = variant(E2.shadowblade, { name = "굶주린 망령", shirt = Color3.fromRGB(120, 140, 120), pants = Color3.fromRGB(50, 62, 52), hp = 700, mult = 56, elite = true })
	E2.agwigun = variant(E2.brute, { name = "아귀군", shirt = Color3.fromRGB(130, 150, 110), pants = Color3.fromRGB(60, 70, 50), hp = 900, mult = 56, elite = true, scale = 1.6 })
	-- 염라전: 옥졸장과 저승 무사
	E2.okjoljang = variant(E2.ironguard, { name = "옥졸장", shirt = Color3.fromRGB(40, 20, 24), pants = Color3.fromRGB(18, 8, 10), hp = 980, mult = 64, elite = true, scale = 1.45 })
	E2.jeoseungmusa = variant(E2.shadowblade, { name = "저승 무사", shirt = Color3.fromRGB(30, 28, 40), pants = Color3.fromRGB(14, 12, 20), hp = 780, mult = 64, elite = true })
	local B2 = Config.Bosses
	local base = B2.cheonmun
	B2.talui = variant(base, { name = "삼도귀모 · 삼도천의 주인", shirt = Color3.fromRGB(176, 186, 200), pants = Color3.fromRGB(60, 70, 96), hp = 1600000, posture = 2500, scale = 3.4, speed = 16, coins = 700000, xp = 66000, respawn = 300, mult = 4.9,
		patterns = {
			P("rain", "원혼비", 1, { count = 12, radius = 9, spread = 34, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(150, 200, 255), hit = hit(0, 0, 0, 40, 70, 1.0, 25) }),
			P("donut", "삼도천 물결", 1, { inner = 10, outer = 36, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 44, 78, 1.1, 50) }),
			P("summon", "원귀들아", 2, { enemy = "wongwi", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("charge", "옷깃 휘감기", 2, { length = 64, width = 12, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 42, 72, 1.0, 60) }),
			P("quake", "물귀신", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 72, 150, 1.6, 80, 30) }),
		} })
	B2.hwatang = variant(base, { name = "업화염왕 · 화탕지옥의 주인", shirt = Color3.fromRGB(230, 80, 30), pants = Color3.fromRGB(90, 20, 10), hp = 1900000, posture = 2800, scale = 3.8, speed = 16, coins = 800000, xp = 74000, respawn = 300, mult = 5.4,
		patterns = {
			P("rain", "끓는 쇳물", 1, { count = 13, radius = 9, spread = 36, warn = 1.0, cd = 7, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 130, 40), hit = hit(0, 0, 0, 44, 78, 1.0, 25) }),
			P("leap", "솥 뒤엎기", 1, { radius = 20, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 50, 92, 1.3, 50, 20) }),
			P("summon", "화마귀들아", 2, { enemy = "hwamagwi", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("donut", "화탕 파도", 2, { inner = 10, outer = 38, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 48, 84, 1.1, 50) }),
			P("charge", "불가마 돌진", 3, { length = 66, width = 12, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 46, 80, 1.0, 60) }),
			P("quake", "화탕 폭발", 3, { radius = 34, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 80, 164, 1.6, 80, 30) }),
		} })
	B2.dosan = variant(base, { name = "만검산주 · 도산지옥의 주인", shirt = Color3.fromRGB(150, 160, 178), pants = Color3.fromRGB(46, 50, 64), hp = 2200000, posture = 3000, scale = 3.8, speed = 17, coins = 900000, xp = 82000, respawn = 300, mult = 5.9,
		patterns = {
			P("rain", "검우", 1, { count = 14, radius = 8, spread = 38, warn = 0.9, cd = 6, pose = "w_overhead", fx = "star", color = Color3.fromRGB(210, 220, 240), hit = hit(0, 0, 0, 48, 86, 1.0, 25) }),
			P("charge", "검산 질주", 1, { length = 68, width = 12, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 50, 88, 1.0, 60) }),
			P("summon", "검귀들아", 2, { enemy = "dosangeom", count = 3, max = 6, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("donut", "칼날 고리", 2, { inner = 10, outer = 38, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 52, 92, 1.1, 50) }),
			P("leap", "검산 낙하", 3, { radius = 22, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 58, 108, 1.4, 60, 24) }),
			P("quake", "검수림", 3, { radius = 36, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 88, 180, 1.6, 80, 30) }),
		} })
	B2.agwiwang = variant(base, { name = "기갈마왕 · 아귀도의 주인", shirt = Color3.fromRGB(120, 140, 100), pants = Color3.fromRGB(50, 60, 44), hp = 2500000, posture = 3300, scale = 4.4, speed = 15, coins = 1000000, xp = 92000, respawn = 300, mult = 6.4,
		patterns = {
			P("quake", "탐욕의 입", 1, { radius = 26, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 56, 104, 1.4, 60, 20) }),
			P("rain", "썩은 비", 1, { count = 14, radius = 9, spread = 40, warn = 1.0, cd = 7, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(150, 200, 90), hit = hit(0, 0, 0, 52, 94, 1.0, 25) }),
			P("summon", "아귀군아", 2, { enemy = "agwigun", count = 2, max = 4, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("donut", "굶주림의 고리", 2, { inner = 12, outer = 40, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 56, 100, 1.1, 50) }),
			P("leap", "포식 낙하", 3, { radius = 24, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 62, 116, 1.4, 60, 24) }),
			P("quake", "아귀의 허기", 3, { radius = 38, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 96, 196, 1.6, 80, 30) }),
		} })
	B2.yeomra = variant(base, { name = "염라대왕 · 지옥의 심판자", shirt = Color3.fromRGB(40, 14, 20), pants = Color3.fromRGB(16, 6, 10), hp = 3600000, posture = 4200, scale = 5.0, speed = 16, coins = 1600000, xp = 140000, respawn = 600, mult = 7.2,
		patterns = {
			P("rain", "업경대", 1, { count = 16, radius = 9, spread = 44, warn = 0.9, cd = 6, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 60, 60), hit = hit(0, 0, 0, 58, 104, 1.0, 25) }),
			P("donut", "심판의 고리", 1, { inner = 12, outer = 42, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 62, 112, 1.1, 50) }),
			P("summon", "저승 무사들아", 2, { enemy = "jeoseungmusa", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
			P("charge", "판결의 돌진", 2, { length = 70, width = 14, warn = 0.8, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 60, 108, 1.0, 60) }),
			P("leap", "대왕 낙하", 3, { radius = 26, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 70, 130, 1.4, 60, 24) }),
			P("quake", "천지 심판", 3, { radius = 42, warn = 1.7, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 110, 230, 1.7, 80, 34) }),
		} })
	-- 3.24.1판 지옥 확장: 독사지옥 · 발설지옥 · 무간지옥 (염라전보다 한 단계씩 위)
	E2.dokssagwi = variant(E2.shadowblade, { name = "독사귀", shirt = Color3.fromRGB(70, 130, 70), pants = Color3.fromRGB(30, 60, 36), hp = 760, mult = 70, elite = true })
	E2.dokchunggwi = variant(E2.assassin, { name = "독충귀", shirt = Color3.fromRGB(120, 150, 50), pants = Color3.fromRGB(50, 66, 24), hp = 700, mult = 70, elite = true })
	E2.seolgwi = variant(E2.shadowblade, { name = "설귀", shirt = Color3.fromRGB(170, 60, 70), pants = Color3.fromRGB(70, 20, 28), hp = 820, mult = 76, elite = true })
	E2.jipgeseolkkun = variant(E2.ironguard, { name = "집게 옥졸", shirt = Color3.fromRGB(70, 60, 64), pants = Color3.fromRGB(30, 26, 30), hp = 980, mult = 76, elite = true, scale = 1.4 })
	E2.mugansu = variant(E2.ironguard, { name = "무간 수문장", shirt = Color3.fromRGB(26, 22, 34), pants = Color3.fromRGB(10, 8, 16), hp = 1100, mult = 84, elite = true, scale = 1.5 })
	E2.muganbul = variant(E2.assassin, { name = "무간 불꽃귀", shirt = Color3.fromRGB(80, 40, 120), pants = Color3.fromRGB(24, 12, 40), hp = 900, mult = 84, elite = true })
	B2.dokssawang = variant(base, { name = "만사독왕 · 독사지옥의 주인", shirt = Color3.fromRGB(70, 140, 70), pants = Color3.fromRGB(28, 56, 34), hp = 2900000, posture = 3500, scale = 4.0, speed = 17, coins = 1200000, xp = 110000, respawn = 300, mult = 7.6,
		patterns = {
			P("rain", "독액비", 1, { count = 15, radius = 9, spread = 42, warn = 0.9, cd = 6, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(120, 255, 100), hit = hit(0, 0, 0, 60, 104, 1.0, 25) }),
			P("charge", "독사 돌진", 1, { length = 70, width = 12, warn = 0.8, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 58, 100, 1.0, 60) }),
			P("summon", "독사귀들아", 2, { enemy = "dokssagwi", count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_overhead" }),
			P("donut", "독무 고리", 2, { inner = 12, outer = 42, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 64, 112, 1.1, 50) }),
			P("leap", "독사 낙하", 3, { radius = 24, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 70, 124, 1.4, 60, 24) }),
			P("quake", "만독 폭발", 3, { radius = 40, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 104, 214, 1.6, 80, 30) }),
		} })
	B2.balseolwang = variant(base, { name = "단설귀왕 · 발설지옥의 주인", shirt = Color3.fromRGB(180, 50, 66), pants = Color3.fromRGB(70, 18, 28), hp = 3300000, posture = 3800, scale = 4.2, speed = 16, coins = 1350000, xp = 124000, respawn = 300, mult = 8.0,
		patterns = {
			P("rain", "핏빛 혀", 1, { count = 15, radius = 9, spread = 44, warn = 0.9, cd = 6, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(255, 60, 80), hit = hit(0, 0, 0, 64, 112, 1.0, 25) }),
			P("donut", "혀 휘감기", 1, { inner = 12, outer = 44, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 68, 120, 1.1, 50) }),
			P("summon", "설귀들아", 2, { enemy = "seolgwi", count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_overhead" }),
			P("charge", "집게 돌진", 2, { length = 72, width = 13, warn = 0.8, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 64, 112, 1.0, 60) }),
			P("leap", "대왕 낙하", 3, { radius = 25, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 76, 136, 1.4, 60, 24) }),
			P("quake", "혀 뽑는 소리", 3, { radius = 42, warn = 1.7, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 112, 232, 1.6, 80, 32) }),
		} })
	B2.mugunwang = variant(base, { name = "무간의 군주 · 끝없는 낙하", shirt = Color3.fromRGB(24, 18, 34), pants = Color3.fromRGB(8, 6, 14), hp = 4200000, posture = 4600, scale = 4.6, speed = 17, coins = 2000000, xp = 170000, respawn = 600, mult = 8.8,
		patterns = {
			P("rain", "무간의 불", 1, { count = 17, radius = 9, spread = 46, warn = 0.8, cd = 6, pose = "w_overhead", fx = "fire", color = Color3.fromRGB(160, 90, 255), hit = hit(0, 0, 0, 72, 126, 1.0, 25) }),
			P("charge", "추락의 질주", 1, { length = 74, width = 14, warn = 0.75, cd = 6, times = 4, pose = "w_thrust", hit = hit(0, 0, 0, 70, 124, 1.0, 60) }),
			P("summon", "수문장들아", 2, { enemy = "mugansu", count = 3, max = 6, warn = 0.9, cd = 14, pose = "w_overhead" }),
			P("donut", "끝없는 고리", 2, { inner = 14, outer = 46, warn = 1.0, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 76, 134, 1.1, 50) }),
			P("leap", "군주 낙하", 3, { radius = 27, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 84, 150, 1.4, 60, 26) }),
			P("quake", "무간", 3, { radius = 46, warn = 1.8, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 126, 260, 1.7, 80, 36) }),
		} })
	for _, id in ipairs({ "talui", "hwatang", "dosan", "agwiwang", "yeomra", "dokssawang", "balseolwang", "mugunwang" }) do
		B2[id].late = true
	end
	-- 3.23.8판: 지옥의 세기를 한 단계 낮춘다 (졸병 전투력 8.7만~22만 → 5.4만~13.6만, 주인 31만~88만 → 19만~54만). 체력과 피해를 함께 ×0.62
	local HELL_EASE = 0.62 -- 주인에게만 (3.25.2판: 졸병은 되돌리고 +20%: 아래 HELL_MOB)
	local HELL_MOB = 1.2
	for _, id in ipairs({ "wongwi", "agwi", "okjol", "hwamagwi", "dosangeom", "swordwarden", "hungerwraith", "agwigun", "okjoljang", "jeoseungmusa", "dokssagwi", "dokchunggwi", "seolgwi", "jipgeseolkkun", "mugansu", "muganbul" }) do
		local d = E2[id]
		d.hp = math.floor(d.hp * HELL_MOB)
		d.dmgScale = (d.dmgScale or 1) * HELL_MOB
	end
	for _, id in ipairs({ "talui", "hwatang", "dosan", "agwiwang", "yeomra", "dokssawang", "balseolwang", "mugunwang" }) do
		local d = B2[id]
		d.hp = math.floor(d.hp * HELL_EASE)
		d.dmgScale = (d.dmgScale or 1) * HELL_EASE
	end
	-- 구역: 황천 나루 (안전한 곳) 가운데, 둘레에 다섯 땅
	Config.HELL.zones = {
		{ id = "hwangcheon", name = "황천 나루", at = Vector3.new(0, HY, 0), radius = 260, safe = true, ground = Color3.fromRGB(70, 66, 76), material = Enum.Material.Basalt },
		{ id = "samdocheon", name = "삼도천", at = Vector3.new(0, HY, 520), radius = 210, ground = Color3.fromRGB(80, 64, 70), material = Enum.Material.Slate, level = 1,
			camps = { { enemy = "wongwi", count = 3, at = Vector3.new(-90, HY, 470) }, { enemy = "agwi", count = 3, at = Vector3.new(90, HY, 560) }, { enemy = "wongwi", count = 2, at = Vector3.new(0, HY, 620) } },
			boss = { id = "talui", at = Vector3.new(0, HY, 650) } },
		{ id = "hwatang", name = "화탕지옥", at = Vector3.new(620, HY, -160), radius = 200, ground = Color3.fromRGB(58, 30, 26), material = Enum.Material.Basalt, level = 2,
			camps = { { enemy = "okjol", count = 3, at = Vector3.new(560, HY, -100) }, { enemy = "hwamagwi", count = 3, at = Vector3.new(650, HY, -260) }, { enemy = "okjol", count = 2, at = Vector3.new(700, HY, -120) } },
			boss = { id = "hwatang", at = Vector3.new(730, HY, -170) } },
		{ id = "dosan", name = "도산지옥", at = Vector3.new(-620, HY, -160), radius = 200, ground = Color3.fromRGB(70, 72, 82), material = Enum.Material.Slate, level = 3,
			camps = { { enemy = "dosangeom", count = 3, at = Vector3.new(-560, HY, -100) }, { enemy = "swordwarden", count = 3, at = Vector3.new(-650, HY, -260) }, { enemy = "dosangeom", count = 2, at = Vector3.new(-700, HY, -120) } },
			boss = { id = "dosan", at = Vector3.new(-730, HY, -170) } },
		{ id = "agwido", name = "아귀도", at = Vector3.new(0, HY, -640), radius = 210, ground = Color3.fromRGB(78, 82, 66), material = Enum.Material.Ground, level = 4,
			camps = { { enemy = "hungerwraith", count = 3, at = Vector3.new(-80, HY, -580) }, { enemy = "agwigun", count = 3, at = Vector3.new(80, HY, -580) }, { enemy = "hungerwraith", count = 2, at = Vector3.new(0, HY, -700) } },
			boss = { id = "agwiwang", at = Vector3.new(0, HY, -740) } },
		{ id = "yeomjeon", name = "염라전", at = Vector3.new(0, HY, -1200), radius = 200, ground = Color3.fromRGB(34, 18, 24), material = Enum.Material.Granite, level = 5,
			camps = { { enemy = "okjoljang", count = 3, at = Vector3.new(-80, HY, -1140) }, { enemy = "jeoseungmusa", count = 3, at = Vector3.new(80, HY, -1140) }, { enemy = "okjoljang", count = 2, at = Vector3.new(0, HY, -1060) } },
			boss = { id = "yeomra", at = Vector3.new(0, HY, -1300) } },
	}
	-- 3.24.1판 확장 셋: 동쪽 독사지옥, 서쪽 발설지옥, 삼도천 너머 무간지옥
	table.insert(Config.HELL.zones, { id = "dokssa", name = "독사지옥", at = Vector3.new(1000, HY, 400), radius = 190, ground = Color3.fromRGB(40, 64, 44), material = Enum.Material.Mud, level = 6,
		camps = { { enemy = "dokssagwi", count = 3, at = Vector3.new(950, HY, 350) }, { enemy = "dokchunggwi", count = 3, at = Vector3.new(1060, HY, 450) }, { enemy = "dokssagwi", count = 2, at = Vector3.new(1080, HY, 330) } },
		boss = { id = "dokssawang", at = Vector3.new(1100, HY, 410) } })
	table.insert(Config.HELL.zones, { id = "balseol", name = "발설지옥", at = Vector3.new(-1000, HY, 400), radius = 190, ground = Color3.fromRGB(78, 36, 44), material = Enum.Material.Slate, level = 7,
		camps = { { enemy = "seolgwi", count = 3, at = Vector3.new(-950, HY, 350) }, { enemy = "jipgeseolkkun", count = 3, at = Vector3.new(-1060, HY, 450) }, { enemy = "seolgwi", count = 2, at = Vector3.new(-1080, HY, 330) } },
		boss = { id = "balseolwang", at = Vector3.new(-1100, HY, 410) } })
	table.insert(Config.HELL.zones, { id = "mugan", name = "무간지옥", at = Vector3.new(0, HY, 1080), radius = 200, ground = Color3.fromRGB(20, 16, 28), material = Enum.Material.Basalt, level = 8,
		camps = { { enemy = "mugansu", count = 3, at = Vector3.new(-80, HY, 1020) }, { enemy = "muganbul", count = 3, at = Vector3.new(80, HY, 1020) }, { enemy = "mugansu", count = 2, at = Vector3.new(0, HY, 960) } },
		boss = { id = "mugunwang", at = Vector3.new(0, HY, 1190) } })
	Config.HELL_BY_ID = {}
	for _, z in ipairs(Config.HELL.zones) do
		Config.HELL_BY_ID[z.id] = z
	end
	-- 지옥의 구역 (높이 + 가로세로로 찾는다)
	function Config.hellZoneAt(pos: Vector3): any
		if pos.Y < HY - 300 then
			return nil
		end
		for _, z in ipairs(Config.HELL.zones) do
			if Vector3.new(pos.X - z.at.X, 0, pos.Z - z.at.Z).Magnitude <= z.radius + 6 then
				return z
			end
		end
		return nil
	end
	function Config.inHell(pos: Vector3): boolean
		return pos.Y > HY - 300
	end
end
------------------------------------------------------------------------
-- 3.24.1판 천상 확장: 비룡령 (동남) · 유리해 (서남) · 천뢰옥 (금운사 동북). 금운사보다 한 단계 위
------------------------------------------------------------------------
do
	local SY2 = Config.SKY.y
	local E3, B3 = Config.Enemies, Config.Bosses
	E3.dragonguard = variant(E3.ironguard, { name = "용린 무사", shirt = Color3.fromRGB(60, 150, 170), pants = Color3.fromRGB(24, 70, 90), hp = 640, mult = 38, elite = true, scale = 1.3 })
	E3.windwyrm = variant(E3.assassin, { name = "풍룡", shirt = Color3.fromRGB(110, 200, 220), pants = Color3.fromRGB(40, 100, 130), hp = 520, mult = 38, elite = true })
	E3.crystalspirit = variant(E3.shadowblade, { name = "수정 정령", shirt = Color3.fromRGB(190, 220, 255), pants = Color3.fromRGB(110, 150, 220), hp = 560, mult = 40, elite = true })
	E3.glassgolem = variant(E3.stonegolem, { name = "유리 거수", shirt = Color3.fromRGB(170, 210, 240), pants = Color3.fromRGB(100, 140, 190), hp = 900, mult = 40, elite = true, scale = 1.8 })
	E3.prisonguard = variant(E3.ironguard, { name = "뇌옥 수문병", shirt = Color3.fromRGB(70, 74, 104), pants = Color3.fromRGB(32, 34, 52), hp = 700, mult = 42, elite = true, scale = 1.3 })
	E3.thunderjailer = variant(E3.cultelder, { name = "뇌옥사", shirt = Color3.fromRGB(150, 170, 255), pants = Color3.fromRGB(50, 60, 120), hp = 620, mult = 42, elite = true })
	local base2 = B3.cheonmun
	B3.biryong = variant(base2, { name = "비룡 · 용척령의 주인", shirt = Color3.fromRGB(60, 160, 180), pants = Color3.fromRGB(24, 70, 100), hp = 1500000, posture = 2600, scale = 3.8, speed = 18, coins = 640000, xp = 66000, respawn = 300, mult = 4.9,
		patterns = {
			P("rain", "용의 비늘비", 1, { count = 12, radius = 9, spread = 36, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(120, 230, 255), hit = hit(0, 0, 0, 40, 72, 1.0, 25) }),
			P("charge", "비룡 돌진", 1, { length = 68, width = 13, warn = 0.85, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 42, 74, 1.0, 60) }),
			P("summon", "용린 무사들아", 2, { enemy = "dragonguard", count = 2, max = 4, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("donut", "용 꼬리 휘두르기", 2, { inner = 11, outer = 38, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 46, 80, 1.1, 50) }),
			P("leap", "승천 낙하", 3, { radius = 23, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 56, 104, 1.4, 60, 24) }),
			P("quake", "용포", 3, { radius = 36, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 74, 150, 1.6, 80, 30) }),
		} })
	B3.yuriwang = variant(base2, { name = "유리 군주 · 유리해의 주인", shirt = Color3.fromRGB(180, 215, 245), pants = Color3.fromRGB(100, 140, 190), hp = 1600000, posture = 2700, scale = 4.0, speed = 15, coins = 680000, xp = 70000, respawn = 300, mult = 5.0,
		patterns = {
			P("quake", "유리 진각", 1, { radius = 26, warn = 1.2, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 52, 98, 1.4, 60, 20) }),
			P("rain", "수정 파편", 1, { count = 13, radius = 9, spread = 38, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(190, 225, 255), hit = hit(0, 0, 0, 42, 76, 1.0, 25) }),
			P("summon", "유리 거수들아", 2, { enemy = "glassgolem", count = 2, max = 4, warn = 0.9, cd = 16, pose = "w_overhead" }),
			P("donut", "깨진 거울 고리", 2, { inner = 11, outer = 38, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 48, 84, 1.1, 50) }),
			P("leap", "군주 낙하", 3, { radius = 24, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 58, 108, 1.4, 60, 24) }),
			P("quake", "유리 붕괴", 3, { radius = 38, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 78, 156, 1.6, 80, 30) }),
		} })
	B3.cheonroeok = variant(base2, { name = "천뢰 · 하늘 감옥의 주인", shirt = Color3.fromRGB(70, 76, 120), pants = Color3.fromRGB(28, 30, 52), hp = 1800000, posture = 2900, scale = 4.0, speed = 17, coins = 760000, xp = 78000, respawn = 300, mult = 5.2,
		patterns = {
			P("rain", "옥중 벼락", 1, { count = 14, radius = 8, spread = 40, warn = 0.9, cd = 6, pose = "w_overhead", fx = "star", color = Color3.fromRGB(170, 190, 255), hit = hit(0, 0, 0, 46, 82, 1.0, 25) }),
			P("charge", "쇠사슬 돌진", 1, { length = 70, width = 12, warn = 0.8, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 48, 84, 1.0, 60) }),
			P("summon", "뇌옥 수문병들아", 2, { enemy = "prisonguard", count = 2, max = 4, warn = 0.9, cd = 15, pose = "w_overhead" }),
			P("donut", "뇌옥 고리", 2, { inner = 12, outer = 40, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 52, 90, 1.1, 50) }),
			P("leap", "감옥지기 낙하", 3, { radius = 25, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 62, 116, 1.4, 60, 24) }),
			P("quake", "천뢰옥", 3, { radius = 40, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 84, 168, 1.6, 80, 32) }),
		} })
	for _, id in ipairs({ "biryong", "yuriwang", "cheonroeok" }) do
		B3[id].late = true
	end
	table.insert(Config.SKY.islands, { id = "dragonridge", name = "비룡령", at = Vector3.new(1240, SY2, 640), radius = 190, ground = Color3.fromRGB(70, 130, 140), material = Enum.Material.Slate,
		camps = { { enemy = "dragonguard", count = 3, at = Vector3.new(1180, SY2, 580) }, { enemy = "windwyrm", count = 3, at = Vector3.new(1280, SY2, 700) }, { enemy = "dragonguard", count = 2, at = Vector3.new(1330, SY2, 600) } },
		boss = { id = "biryong", at = Vector3.new(1330, SY2, 650) } })
	table.insert(Config.SKY.islands, { id = "glasssea", name = "유리해", at = Vector3.new(-1240, SY2, 640), radius = 190, ground = Color3.fromRGB(170, 205, 235), material = Enum.Material.Glass,
		camps = { { enemy = "crystalspirit", count = 3, at = Vector3.new(-1180, SY2, 580) }, { enemy = "glassgolem", count = 3, at = Vector3.new(-1280, SY2, 700) }, { enemy = "crystalspirit", count = 2, at = Vector3.new(-1330, SY2, 600) } },
		boss = { id = "yuriwang", at = Vector3.new(-1330, SY2, 650) } })
	table.insert(Config.SKY.islands, { id = "thunderjail", name = "천뢰옥", at = Vector3.new(720, SY2, -1700), radius = 190, ground = Color3.fromRGB(60, 64, 90), material = Enum.Material.Slate,
		camps = { { enemy = "prisonguard", count = 3, at = Vector3.new(660, SY2, -1640) }, { enemy = "thunderjailer", count = 3, at = Vector3.new(760, SY2, -1760) }, { enemy = "prisonguard", count = 2, at = Vector3.new(810, SY2, -1660) } },
		boss = { id = "cheonroeok", at = Vector3.new(810, SY2, -1710) } })
	table.insert(Config.SKY.bridges, { 7, 18 })
	table.insert(Config.SKY.bridges, { 12, 19 })
	table.insert(Config.SKY.bridges, { 14, 20 })
	for _, isl in ipairs({ Config.SKY.islands[18], Config.SKY.islands[19], Config.SKY.islands[20] }) do
		Config.SKY_BY_ID[isl.id] = isl
	end
end

------------------------------------------------------------------------
-- 3.36판 확장: 지상 (북명 빙원 · 서역 사구 · 동극 불길 평원) · 지옥 (혈지옥 · 한빙지옥 · 철환지옥) · 천상 (운룡대 · 신선호 · 비상문)
------------------------------------------------------------------------
do
	local E4, B4 = Config.Enemies, Config.Bosses
	local HY4, SY4 = Config.HELL.y, Config.SKY.y
	local function pats(tag: string, col: Color3, fxk: string, summon: string, d: number)
		return {
			P("rain", tag .. " 비", 1, { count = 15, radius = 9, spread = 42, warn = 0.9, cd = 6, pose = "w_overhead", fx = fxk, color = col, hit = hit(0, 0, 0, 60 * d, 104 * d, 1.0, 25) }),
			P("charge", tag .. " 돌진", 1, { length = 72, width = 12, warn = 0.8, cd = 6, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 58 * d, 100 * d, 1.0, 60) }),
			P("summon", tag .. "의 부하들아", 2, { enemy = summon, count = 3, max = 6, warn = 0.9, cd = 15, pose = "w_overhead" }),
			P("donut", tag .. " 고리", 2, { inner = 12, outer = 44, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 64 * d, 112 * d, 1.1, 50) }),
			P("leap", tag .. " 낙하", 3, { radius = 25, warn = 1.0, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 72 * d, 128 * d, 1.4, 60, 24) }),
			P("quake", tag .. " 대폭발", 3, { radius = 42, warn = 1.6, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 108 * d, 222 * d, 1.6, 80, 30) }),
		}
	end
	-- 지상 보스 셋 (그 땅의 옛 보스를 바탕으로 더 세게)
	B4.bukmyeongje = variant(B4.bingma, { name = "북명제 · 얼어붙은 끝", hp = B4.bingma.hp * 1.8, posture = (B4.bingma.posture or 2000) * 1.5, mult = (B4.bingma.mult or 4) * 1.6, coins = (B4.bingma.coins or 100000) * 2, xp = (B4.bingma.xp or 10000) * 2, respawn = 300 })
	B4.seoyeoksawang = variant(B4.sawang, { name = "서역사왕 · 모래의 끝", hp = B4.sawang.hp * 1.8, posture = (B4.sawang.posture or 2000) * 1.5, mult = (B4.sawang.mult or 4) * 1.6, coins = (B4.sawang.coins or 100000) * 2, xp = (B4.sawang.xp or 10000) * 2, respawn = 300 })
	B4.dongguckgun = variant(B4.yeomje, { name = "동극군 · 불길의 끝", hp = B4.yeomje.hp * 1.8, posture = (B4.yeomje.posture or 2000) * 1.5, mult = (B4.yeomje.mult or 4) * 1.6, coins = (B4.yeomje.coins or 100000) * 2, xp = (B4.yeomje.xp or 10000) * 2, respawn = 300 })
	for _, id in ipairs({ "bukmyeongje", "seoyeoksawang", "dongguckgun" }) do
		B4[id].late = true
	end
	table.insert(Config.Roads, { Vector3.new(-1750, 0, -2100), Vector3.new(-1650, 0, -3500), Vector3.new(-1550, 0, -4900), Vector3.new(-1600, 0, -5450) })
	table.insert(Config.Roads, { Vector3.new(-3500, 0, 900), Vector3.new(-4400, 0, 300), Vector3.new(-5300, 0, -250), Vector3.new(-5700, 0, -450) })
	table.insert(Config.Roads, { Vector3.new(4880, 0, 200), Vector3.new(5300, 0, 700), Vector3.new(5700, 0, 1000) })

	-- 지옥 확장 셋
	E4.hyeolgwi = variant(E4.shadowblade, { name = "혈귀", shirt = Color3.fromRGB(150, 24, 34), pants = Color3.fromRGB(60, 10, 16), hp = 1200, mult = 92, elite = true })
	E4.hyeolsu = variant(E4.ironguard, { name = "피 옥졸", shirt = Color3.fromRGB(110, 30, 36), pants = Color3.fromRGB(44, 12, 16), hp = 1380, mult = 92, elite = true, scale = 1.5 })
	E4.binggwi = variant(E4.shadowblade, { name = "빙귀", shirt = Color3.fromRGB(150, 200, 235), pants = Color3.fromRGB(60, 96, 140), hp = 1320, mult = 100, elite = true })
	E4.bingok = variant(E4.ironguard, { name = "얼음 옥졸", shirt = Color3.fromRGB(190, 220, 240), pants = Color3.fromRGB(90, 120, 160), hp = 1500, mult = 100, elite = true, scale = 1.5 })
	E4.cheolgwi = variant(E4.assassin, { name = "철귀", shirt = Color3.fromRGB(86, 86, 96), pants = Color3.fromRGB(34, 34, 40), hp = 1440, mult = 108, elite = true })
	E4.hwangsu = variant(E4.ironguard, { name = "쇠고리 옥졸", shirt = Color3.fromRGB(70, 70, 80), pants = Color3.fromRGB(26, 26, 32), hp = 1620, mult = 108, elite = true, scale = 1.6 })
	local hb = B4.mugunwang
	B4.hyeolwang = variant(hb, { name = "혈해마왕 · 피의 못의 주인", shirt = Color3.fromRGB(160, 24, 34), pants = Color3.fromRGB(64, 10, 16), hp = 4800000, posture = 5000, scale = 4.4, speed = 17, coins = 2300000, xp = 190000, respawn = 600, mult = 9.4, patterns = pats("피의", Color3.fromRGB(255, 50, 60), "fire", "hyeolgwi", 1.1) })
	B4.hanbingwang = variant(hb, { name = "빙옥한왕 · 얼어붙은 비명", shirt = Color3.fromRGB(160, 205, 240), pants = Color3.fromRGB(70, 104, 150), hp = 5500000, posture = 5400, scale = 4.6, speed = 16, coins = 2700000, xp = 215000, respawn = 600, mult = 10, patterns = pats("얼음", Color3.fromRGB(160, 225, 255), "star", "binggwi", 1.2) })
	B4.cheolhwanwang = variant(hb, { name = "철쇄옥왕 · 끝없는 사슬", shirt = Color3.fromRGB(90, 90, 100), pants = Color3.fromRGB(30, 30, 38), hp = 6300000, posture = 5900, scale = 4.8, speed = 17, coins = 3200000, xp = 250000, respawn = 600, mult = 10.8, patterns = pats("쇠사슬", Color3.fromRGB(200, 200, 215), "star", "cheolgwi", 1.3) })
	for _, id in ipairs({ "hyeolwang", "hanbingwang", "cheolhwanwang" }) do
		B4[id].late = true
	end
	table.insert(Config.HELL.zones, { id = "hyeolji", name = "혈지옥", at = Vector3.new(-1000, HY4, -650), radius = 190, ground = Color3.fromRGB(86, 20, 28), material = Enum.Material.Slate, level = 9, decor = true,
		camps = { { enemy = "hyeolgwi", count = 3, at = Vector3.new(-950, HY4, -700) }, { enemy = "hyeolsu", count = 3, at = Vector3.new(-1060, HY4, -600) }, { enemy = "hyeolgwi", count = 2, at = Vector3.new(-1090, HY4, -720) } },
		boss = { id = "hyeolwang", at = Vector3.new(-1100, HY4, -650) } })
	table.insert(Config.HELL.zones, { id = "hanbing", name = "한빙지옥", at = Vector3.new(1000, HY4, -650), radius = 190, ground = Color3.fromRGB(80, 110, 140), material = Enum.Material.Glacier, level = 10, decor = true,
		camps = { { enemy = "binggwi", count = 3, at = Vector3.new(950, HY4, -700) }, { enemy = "bingok", count = 3, at = Vector3.new(1060, HY4, -600) }, { enemy = "binggwi", count = 2, at = Vector3.new(1090, HY4, -720) } },
		boss = { id = "hanbingwang", at = Vector3.new(1100, HY4, -650) } })
	table.insert(Config.HELL.zones, { id = "cheolhwan", name = "철환지옥", at = Vector3.new(-1050, HY4, 1000), radius = 190, ground = Color3.fromRGB(46, 46, 56), material = Enum.Material.Metal, level = 11, decor = true,
		camps = { { enemy = "cheolgwi", count = 3, at = Vector3.new(-1000, HY4, 950) }, { enemy = "hwangsu", count = 3, at = Vector3.new(-1110, HY4, 1050) }, { enemy = "cheolgwi", count = 2, at = Vector3.new(-1140, HY4, 930) } },
		boss = { id = "cheolhwanwang", at = Vector3.new(-1150, HY4, 1000) } })

	-- 천상 확장 셋
	E4.dragonmonk = variant(E4.ironguard, { name = "운룡 승려", shirt = Color3.fromRGB(90, 190, 170), pants = Color3.fromRGB(34, 90, 90), hp = 1100, mult = 52, elite = true, scale = 1.3 })
	E4.cloudwyrm = variant(E4.assassin, { name = "구름 이무기", shirt = Color3.fromRGB(190, 240, 235), pants = Color3.fromRGB(80, 140, 150), hp = 960, mult = 52, elite = true })
	E4.immortalsage = variant(E4.cultelder, { name = "선호 신선", shirt = Color3.fromRGB(230, 240, 255), pants = Color3.fromRGB(120, 150, 200), hp = 1000, mult = 56, elite = true })
	E4.lakecrane = variant(E4.shadowblade, { name = "호수 학무사", shirt = Color3.fromRGB(250, 250, 255), pants = Color3.fromRGB(150, 170, 210), hp = 1040, mult = 56, elite = true })
	E4.skygate = variant(E4.ironguard, { name = "비상문 수호병", shirt = Color3.fromRGB(240, 220, 150), pants = Color3.fromRGB(150, 120, 60), hp = 1240, mult = 60, elite = true, scale = 1.4 })
	E4.sunblade = variant(E4.assassin, { name = "일광 검사", shirt = Color3.fromRGB(255, 200, 90), pants = Color3.fromRGB(170, 100, 40), hp = 1100, mult = 60, elite = true })
	local sb = B4.biryong
	B4.unryongwang = variant(sb, { name = "운룡왕 · 구름 위의 용", shirt = Color3.fromRGB(100, 210, 190), pants = Color3.fromRGB(36, 100, 100), hp = 2200000, posture = 3200, scale = 4.0, speed = 18, coins = 900000, xp = 92000, respawn = 300, mult = 5.8, patterns = pats("구름", Color3.fromRGB(150, 255, 230), "star", "dragonmonk", 0.8) })
	B4.sinsunwang = variant(sb, { name = "신선왕 · 호수의 주인", shirt = Color3.fromRGB(235, 242, 255), pants = Color3.fromRGB(130, 160, 210), hp = 2400000, posture = 3400, scale = 4.0, speed = 16, coins = 980000, xp = 100000, respawn = 300, mult = 6.2, patterns = pats("선계", Color3.fromRGB(210, 235, 255), "star", "immortalsage", 0.86) })
	B4.bisangwang = variant(sb, { name = "비상왕 · 하늘 문의 군주", shirt = Color3.fromRGB(250, 226, 150), pants = Color3.fromRGB(160, 124, 60), hp = 2700000, posture = 3700, scale = 4.2, speed = 17, coins = 1100000, xp = 112000, respawn = 300, mult = 6.6, patterns = pats("하늘 문", Color3.fromRGB(255, 230, 150), "star", "skygate", 0.92) })
	for _, id in ipairs({ "unryongwang", "sinsunwang", "bisangwang" }) do
		B4[id].late = true
	end
	local n0 = #Config.SKY.islands
	table.insert(Config.SKY.islands, { id = "unryongdae", name = "운룡대", at = Vector3.new(1900, SY4, -700), radius = 190, ground = Color3.fromRGB(110, 180, 170), material = Enum.Material.Slate,
		camps = { { enemy = "dragonmonk", count = 3, at = Vector3.new(1840, SY4, -760) }, { enemy = "cloudwyrm", count = 3, at = Vector3.new(1950, SY4, -640) }, { enemy = "dragonmonk", count = 2, at = Vector3.new(2000, SY4, -760) } },
		boss = { id = "unryongwang", at = Vector3.new(2000, SY4, -700) } })
	table.insert(Config.SKY.islands, { id = "sinsunho", name = "신선호", at = Vector3.new(-1900, SY4, -700), radius = 190, ground = Color3.fromRGB(205, 225, 245), material = Enum.Material.Marble,
		camps = { { enemy = "immortalsage", count = 3, at = Vector3.new(-1840, SY4, -760) }, { enemy = "lakecrane", count = 3, at = Vector3.new(-1950, SY4, -640) }, { enemy = "immortalsage", count = 2, at = Vector3.new(-2000, SY4, -760) } },
		boss = { id = "sinsunwang", at = Vector3.new(-2000, SY4, -700) } })
	table.insert(Config.SKY.islands, { id = "bisangmun", name = "비상문", at = Vector3.new(0, SY4, 1900), radius = 200, ground = Color3.fromRGB(245, 232, 190), material = Enum.Material.Marble,
		camps = { { enemy = "skygate", count = 3, at = Vector3.new(-80, SY4, 1840) }, { enemy = "sunblade", count = 3, at = Vector3.new(80, SY4, 1840) }, { enemy = "skygate", count = 2, at = Vector3.new(0, SY4, 1780) } },
		boss = { id = "bisangwang", at = Vector3.new(0, SY4, 2010) } })
	table.insert(Config.SKY.bridges, { 16, n0 + 1 })
	table.insert(Config.SKY.bridges, { 17, n0 + 2 })
	table.insert(Config.SKY.bridges, { 11, n0 + 3 })
	for k = 1, 3 do
		local isl = Config.SKY.islands[n0 + k]
		Config.SKY_BY_ID[isl.id] = isl
	end
end
-- 천공 투기장의 레이드: 정해진 때마다 천겁이 내려온다. 그때 천상계에 있는 사람 수만큼 체력이 늘고 친 만큼 나눠 받는다
Config.RAID = {
	island = "raidarena",
	boss = "cheongeop",
	first = 240, -- 서버가 열리고 처음 내려오기까지 (초)
	every = 900, -- 그다음부터 (15분마다)
	warn = 25, -- 알리고 내려오기까지
	life = 480, -- 이만큼 안에 못 쓰러뜨리면 하늘로 돌아간다
	hpPer = 0.6, -- 사람 한 명이 늘 때마다 체력 +60%
	minShare = 0.01, -- 체력의 1% 이상 친 사람만 보상
	gems = 400, -- 천정 (기여 비율에 따라 0.4~1.4배)
	coins = 250000,
	scrolls = 2,
	statKills = 10, -- 능력치: 내 전투력의 적 처치 몫 × 이만큼 × (0.3 + 기여)
	-- 3.99.55판 로그 피해 (Combat.raidShape): 사람 → 보스는 배율 m 대신 (1 + ln(1 + m)) × logK
	logK = 1,
	-- 보스 → 사람은 그 사람 최대 체력의 (한 방 피해 ÷ hitRef) 만큼 (hitMin ~ hitMax 사이)
	hitRef = 260,
	hitMin = 0.03,
	hitMax = 0.3,
	-- 보스 체력 = 참가자마다 (baseDps × (1 + ln(1 + m)) × hpSecs) 를 더한 것. 늦게 와서 처음 친 사람도 그만큼 늘린다
	baseDps = 60,
	hpSecs = 180,
}

-- 1.7판 구름 미궁: 천궁의 🌀 문으로 들어가는 혼자만의 미궁. 구름 다리로 이어진 일곱 방을 차례로 넘는다
-- 앞 방을 넘어야 다음 다리의 구름 문이 걷힌다. 적의 세기는 들어간 사람의 전투력에 맞춘다
Config.Bosses.unmugun = variant(Config.Bosses.cheonmun, { name = "운무군 · 미궁의 주인", shirt = Color3.fromRGB(200, 215, 240), pants = Color3.fromRGB(80, 95, 140), hp = 6000, posture = 900, scale = 2.6, speed = 17, coins = 0, xp = 2000, respawn = 99999,
	patterns = {
		P("rain", "운무우", 1, { count = 8, radius = 7, spread = 22, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(200, 225, 255), hit = hit(0, 0, 0, 25, 44, 0.8, 25) }),
		P("donut", "구름 고리", 1, { inner = 8, outer = 26, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 31, 54, 1.0, 45) }),
		P("summon", "운병들아", 2, { enemy = "cloudguard", count = 2, max = 4, warn = 0.9, cd = 16, pose = "w_overhead" }),
		P("charge", "안개 돌진", 2, { length = 50, width = 10, warn = 0.85, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 28, 50, 0.9, 55) }),
		P("quake", "운해 붕괴", 3, { radius = 26, warn = 1.4, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 46, 96, 1.4, 70, 25) }),
	} })
-- 3.15판: 새 땅·새 섬의 주인 넷
Config.Bosses.mumyeong = variant(Config.Bosses.cheonmun, { name = "무명 · 세상 끝의 파수꾼", shirt = Color3.fromRGB(150, 156, 168), pants = Color3.fromRGB(58, 62, 72), hp = 900000, posture = 1400, scale = 3.4, speed = 16, coins = 95000, xp = 12000, respawn = 300, mult = 2.4,
	patterns = {
		P("rain", "끝의 안개비", 1, { count = 12, radius = 8, spread = 32, warn = 1.0, cd = 7, pose = "w_overhead", fx = "star", color = Color3.fromRGB(190, 200, 220), hit = hit(0, 0, 0, 32, 56, 0.9, 25) }),
		P("charge", "벼랑 가르기", 1, { length = 70, width = 12, warn = 0.9, cd = 7, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 36, 62, 1.0, 55) }),
		P("donut", "망각의 고리", 2, { inner = 10, outer = 34, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 39, 66, 1.0, 45) }),
		P("quake", "세상 끝", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 62, 120, 1.5, 80, 28) }),
	} })
Config.Bosses.hwangsa = variant(Config.Bosses.cheonmun, { name = "황사 · 협곡의 주인", shirt = Color3.fromRGB(206, 130, 64), pants = Color3.fromRGB(110, 62, 30), hp = 860000, posture = 1300, scale = 3.3, speed = 17, coins = 90000, xp = 11500, respawn = 300, mult = 2.3,
	patterns = {
		P("rain", "모래 화살비", 1, { count = 12, radius = 8, spread = 34, warn = 1.0, cd = 7, pose = "w_overhead", fx = "sand", color = Color3.fromRGB(230, 180, 110), hit = hit(0, 0, 0, 31, 54, 0.9, 25) }),
		P("leap", "협곡 낙하", 1, { radius = 18, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 43, 80, 1.2, 50, 20) }),
		P("summon", "모래 도적들아!", 2, { enemy = "marauder", count = 3, max = 6, warn = 0.9, cd = 18, pose = "w_overhead" }),
		P("quake", "황사 폭풍", 3, { radius = 32, warn = 1.5, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 60, 118, 1.5, 80, 28) }),
	} })
Config.Bosses.geukgwang = variant(Config.Bosses.cheonmun, { name = "극광 · 극광대의 주인", shirt = Color3.fromRGB(150, 240, 220), pants = Color3.fromRGB(40, 80, 110), hp = 1500000, posture = 2500, scale = 3.4, speed = 17, coins = 620000, xp = 64000, respawn = 300, mult = 4.8,
	patterns = {
		P("rain", "극광 낙하", 1, { count = 14, radius = 9, spread = 38, warn = 1.0, cd = 6, pose = "w_overhead", fx = "ice", color = Color3.fromRGB(140, 255, 220), hit = hit(0, 0, 0, 35, 62, 1.0, 25) }),
		P("donut", "빛의 장막", 1, { inner = 12, outer = 38, warn = 1.2, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 41, 70, 1.1, 50) }),
		P("charge", "오로라 질주", 2, { length = 80, width = 14, warn = 0.9, cd = 7, times = 3, pose = "w_thrust", hit = hit(0, 0, 0, 39, 68, 1.0, 60) }),
		P("quake", "극야", 3, { radius = 40, warn = 1.7, cd = 10, pose = "w_overhead", hit = hit(0, 0, 0, 70, 146, 1.7, 90, 32) }),
	} })
Config.Bosses.doseon = variant(Config.Bosses.cheonmun, { name = "도선 · 선계 정원의 주인", shirt = Color3.fromRGB(255, 222, 232), pants = Color3.fromRGB(120, 84, 116), hp = 1550000, posture = 2500, scale = 3.2, speed = 18, coins = 640000, xp = 66000, respawn = 300, mult = 4.9,
	patterns = {
		P("rain", "복사꽃 비", 1, { count = 14, radius = 9, spread = 38, warn = 1.0, cd = 6, pose = "w_overhead", fx = "star", color = Color3.fromRGB(255, 170, 200), hit = hit(0, 0, 0, 35, 62, 1.0, 25) }),
		P("leap", "선녀 강림", 1, { radius = 20, warn = 1.1, cd = 8, pose = "w_overhead", hit = hit(0, 0, 0, 48, 88, 1.3, 55, 22) }),
		P("summon", "동자들아!", 2, { enemy = "jukseon", count = 3, max = 6, warn = 0.9, cd = 18, pose = "w_overhead" }),
		P("quake", "무릉도원", 3, { radius = 40, warn = 1.7, cd = 10, pose = "w_overhead", hit = hit(0, 0, 0, 70, 146, 1.7, 90, 32) }),
	} })
Config.MAZE = {
	arena = Vector3.new(1700, 1800, -1700), -- 첫 미궁 자리 (사람마다 옆으로 비켜 놓는다)
	slotGap = 600,
	slots = 8,
	roomGap = 120, -- 방과 방 사이 (가운데끼리)
	roomRadius = 36,
	power = 0.75, -- 적 전투력 = 들어간 사람의 전투력 × 이만큼
	bossPower = 1.15,
	bossHp = 3,
	killGain = 0.5, -- 미궁의 적을 쓰러뜨리면 보통 처치 몫의 절반만큼 능력치
	trap = { every = 1.8, warn = 1.0, radius = 7, count = 3, dmg = 0.1 }, -- 함정 방: 최대 체력의 10%
	chest = { gems = 30, coins = 20000 },
	reward = { gems = 220, coins = 150000, scrolls = 2, statKills = 4 },
	cooldown = 600, -- 다 넘은 보상은 10분에 한 번 (그 사이엔 상자와 처치 몫만)
	rooms = {
		{ kind = "wave", name = "구름 회랑", enemies = { "cloudguard", "cranesword" }, count = 4, color = Color3.fromRGB(225, 238, 255) },
		{ kind = "trap", name = "벼락의 방", enemies = { "thunderimp", "thunderguard" }, count = 4, trap = "bolt", color = Color3.fromRGB(130, 160, 255) },
		{ kind = "elite", name = "수호자의 방", enemies = { "throneguard", "throneblade" }, count = 2, power = 1.6, color = Color3.fromRGB(250, 225, 160) },
		{ kind = "treasure", name = "보물방", color = Color3.fromRGB(255, 205, 90) },
		{ kind = "wave", name = "별의 방", enemies = { "starspirit", "starsage" }, count = 5, color = Color3.fromRGB(190, 140, 255) },
		{ kind = "trap", name = "서리의 방", enemies = { "icespirit", "frostguard" }, count = 4, trap = "ice", color = Color3.fromRGB(180, 230, 255) },
		{ kind = "boss", name = "미궁의 주인", boss = "unmugun", color = Color3.fromRGB(150, 165, 210) },
	},
}

------------------------------------------------------------------------
-- 베타 14: 보스는 덜 아프게 (오래 겨루는 싸움), 후반 보스는 아주 질기게, 조금 느리게
------------------------------------------------------------------------
Config.BOSS_DMG = 0.7 -- 모든 보스의 공격력 배율 (1.0판: 0.6 → 0.7)
-- 3.23.8판: 내 체력이 적고 공격이 너무 세다는 느낌을 덜기 위해, 전투력 (= 공격 × 체력의 제곱근)은 그대로 두고 체력 ×1.2 · 공격 ÷1.2 (3.24판: 1.5 → 1.2, 경지·등급 쪽으로 따로 옮겼다)
Config.PLAYER_HP_SHIFT = 1.2
Config.LATE_BOSS_MAXK = 3 -- 3.23.6판: 후반 보스가 힘을 끌어올려도 제 원래 전투력의 이만큼까지만 (한참 센 사람에게는 여전히 약하다)
Config.LATE_BOSS_MATCH = 0.75 -- 2.3판: 후반 보스는 훨씬 센 상대에게 그 전투력의 이만큼까지 힘을 끌어올린다 (보상은 원래 몫)
Config.LATE_BOSS_DMG = 1.56 -- 후반 보스 (빙마부터 천상계까지)의 공격력 배율 (1.0판: 0.45 → 0.52). 2.7.1판: 3배 (0.52 → 1.56)
Config.BOSS_LEASH = 480 -- 3.25판: 340 → 480 (보스의 영역을 넓혔다)
Config.BOSS_PATTERN = { warn = 1.9, cd = 1.6, area = 1.3, length = 1.2, width = 1.25, hit = 1.15 } -- 3.25.3판: 경고 ×1.4 → ×1.9 · 대기 ×1.3 → ×1.6 · 한 방 ×1.1 → ×1.15
Config.BOSS_ZONE = { arena = 120, clear = 170, min = 110, max = 230, gap = 50, areaCap = 165 } -- 3.102판: 뒤로 갈수록 마당이 커진다 (첫 보스 110 → 마지막 230칸, 둘레 gap 칸까지 보통 적 없음)
Config.BossArenaR = {} :: { [string]: number } -- 3.102판: 보스 자리마다 마당 반지름 (Config.bossArenas 가 채운다)
Config.BossClearR = {} :: { [string]: number }
function Config.arenaKey(at: Vector3): string
	return string.format("%d,%d", math.floor(at.X / 4 + 0.5), math.floor(at.Z / 4 + 0.5))
end
-- 보스 마당 목록 (처음 부를 때 한 번 만든다): { at, R (반지름), t (0 첫 보스 → 1 마지막) }
local arenaList: { { any } }? = nil
function Config.bossArenas(): { { any } }
	if arenaList then
		return arenaList
	end
	local Z = Config.BOSS_ZONE
	local order: { { any } } = {}
	for _, r in ipairs(Config.Regions) do
		if r.boss then
			table.insert(order, { r.boss.at, nil })
		end
	end
	for _, isl in ipairs(Config.SKY.islands) do
		if isl.boss then
			table.insert(order, { isl.boss.at, isl })
		end
	end
	for _, zz in ipairs(Config.HELL.zones or {}) do
		if zz.boss then
			table.insert(order, { zz.boss.at, zz })
		end
	end
	-- 섬 · 지옥 땅: 원래 섬 끝까지만 (fit) 이던 마당을 섬 밖으로 돌판을 덧대 넓힌다 (ext = true).
	--   다만 둘레의 보통 적 자리 (BOSS_ZONE.clear) 를 넘지 않게 areaCap 까지, 이웃 섬과 겹치지 않게
	local areas = {}
	for _, isl in ipairs(Config.SKY.islands) do
		table.insert(areas, isl)
	end
	for _, zz in ipairs(Config.HELL.zones or {}) do
		table.insert(areas, zz)
	end
	local out = {}
	for i, o in ipairs(order) do
		local t = #order > 1 and (i - 1) / (#order - 1) or 0
		local R = math.floor(Z.min + (Z.max - Z.min) * t)
		local area = o[2]
		local ext = false
		if area and area.radius and (area.at or area.center) then
			local c0 = area.at or area.center
			local d = Vector3.new(o[1].X - c0.X, 0, o[1].Z - c0.Z).Magnitude
			local fitR = math.clamp(area.radius - d - 10, 60, Z.arena)
			local room = Z.areaCap + 50 * t -- 하늘 섬 약 170~185 · 지옥 약 190~200
			for _, other in ipairs(areas) do
				local c1 = other.at or other.center
				if other ~= area and c1 and other.radius and math.abs(c1.Y - o[1].Y) < 400 then
					room = math.min(room, Vector3.new(o[1].X - c1.X, 0, o[1].Z - c1.Z).Magnitude - other.radius - 15)
				end
			end
			R = math.floor(math.max(fitR, math.min(R, room)))
			ext = R > fitR + 4
		end
		Config.BossArenaR[Config.arenaKey(o[1])] = R
		-- 보통 적을 비켜 둘 거리: 땅은 마당 + gap, 섬 · 지옥은 예전대로 (섬 밖으로 밀려나 떨어지지 않게)
		Config.BossClearR[Config.arenaKey(o[1])] = area and Z.clear or (R + Z.gap)
		table.insert(out, { o[1], R, t, ext })
	end
	arenaList = out
	return out
end -- 3.99.33판: 92 · 135 → 120 · 170 (보스가 커진 만큼 마당도). 하늘 섬에서는 섬 끝을 넘지 않게 줄인다 (World.bossArenas)
-- -- 3.47판: 78 · 120 → 92 · 135 (보스전 마당을 넓혔다). -- 보스 마당 (바닥에 그려진다) 반지름 · 이 안쪽 +40칸에는 보통 적을 두지 않는다 -- 보스가 자기 자리에서 이만큼 끌려 나와야 돌아간다 (보통 적은 150)
Config.BOSS_CHASE = 200 -- 상대가 이만큼 멀어져야 보스가 쫓기를 그만둔다
-- 흡혈 한도: 거대한 체력의 보스를 치면 한 대에 다 차던 것을 막는다
Config.LIFESTEAL_HIT_CAP = 0.015 -- 한 대에 최대 체력의 이만큼까지
Config.LIFESTEAL_SEC_CAP = 0.04 -- 1초 동안 최대 체력의 이만큼까지 (진 혈마신수는 0.05)
Config.LIFESTEAL_FRENZY = 1.5 -- 광란 중 흡혈 배율
for _, id in ipairs({ "bingma", "hyeolma", "cheonma", "yeomje", "sawang", "cheonmun", "noeje", "seonggun", "cheonjon", "bingje", "yeombong", "cheongeop", "pungyeop", "seokwang", "gyunwang", "dason", "pokryong", "seonhak", "jukwang", "wolyeong", "geumgang" }) do
	local b = Config.Bosses[id]
	if b then
		b.late = true
	end
end
-- 3.99.51판 후반 보스만 더: 범위 · 길이 · 폭 · 손 닿는 거리 배율, 걸음 · 공격 빠르기, 패턴 경고 · 대기 배율 (작을수록 빠르다)
Config.LATE_BOSS_EDGE = { area = 1.3, length = 1.25, width = 1.2, reach = 1.25, walk = 1.12, atk = 1.12, warn = 0.9, cd = 0.88 }
Config.BOSS_SPEED = 0.65 -- 모든 보스의 걸음 배율 (순간이동하듯 붙지 않게)
Config.BOSS_PHASE_SPEED = 0.05 -- 단계마다 걸음이 빨라지는 양
-- 3.41.4판: 흑호가 너무 오래 걸렸다 (그 땅 권장 경지로 약 1분 반) → ×0.6 (빙마 · 염제 같은 보스는 아래 전투력 맞춤 뒤 BOSS_HP_ADJ에서)
for id, k in pairs({ heukho = 0.6, bingma = 4, hyeolma = 5, cheonma = 6, yeomje = 6, sawang = 6, cheonmun = 7 }) do
	local b = Config.Bosses[id]
	if b then
		b.hp = math.floor(b.hp * k)
		b.speed = math.floor(b.speed * 0.85)
	end
end

------------------------------------------------------------------------
-- 1.9판: 업적과 칭호. 조건을 채우면 저절로 이루어지고 보상을 받는다 (칭호가 붙은 업적은 이름표 위에 칭호를 달 수 있다)
-- kind: kills 쓰러뜨린 적 · bossSum 보스 처치 합 · boss 그 보스 · realm 경지 · rebirth 환생 · styles 익힌 권법 · transcend 초월 권법
--       mastery 숙련 최대 권법 · tower 천층탑 최고 층 · pvp 비무 승리 · raid 레이드 승리 · maze 미궁 완주 · masters 찾은 사부 · mounts 탈것 · manuals 심법
------------------------------------------------------------------------
Config.ACHIEVEMENTS = {
	{ id = "k100", icon = "⚔", name = "백인참", desc = "적 100을 쓰러뜨린다", kind = "kills", n = 100, coins = 3000 },
	{ id = "k1000", icon = "⚔", name = "천인참", desc = "적 1,000을 쓰러뜨린다", kind = "kills", n = 1000, coins = 30000, title = "천인참" },
	{ id = "k10000", icon = "⚔", name = "만인적", desc = "적 10,000을 쓰러뜨린다", kind = "kills", n = 10000, coins = 300000, scrolls = 3, title = "만인적" },
	{ id = "k100000", icon = "☠", name = "강호의 재앙", desc = "적 100,000을 쓰러뜨린다", kind = "kills", n = 100000, coins = 3000000, scrolls = 10, title = "강호의 재앙" },
	{ id = "b1", icon = "👹", name = "첫 보스", desc = "보스 하나를 쓰러뜨린다", kind = "bossSum", n = 1, coins = 5000 },
	{ id = "b100", icon = "👹", name = "보스 사냥꾼", desc = "보스를 100번 쓰러뜨린다", kind = "bossSum", n = 100, coins = 500000, scrolls = 5, title = "보스 사냥꾼" },
	{ id = "b1000", icon = "👹", name = "마왕 도살자", desc = "보스를 1,000번 쓰러뜨린다", kind = "bossSum", n = 1000, coins = 5000000, scrolls = 15, title = "마왕 도살자" },
	{ id = "hyeolma", icon = "🩸", name = "혈교 토벌", desc = "혈마를 쓰러뜨린다", kind = "boss", arg = "hyeolma", n = 1, coins = 20000, title = "혈교 토벌자" },
	{ id = "cheonma", icon = "🌑", name = "하늘을 되찾다", desc = "천마를 쓰러뜨린다", kind = "boss", arg = "cheonma", n = 1, coins = 100000, title = "천마를 꺾은 자" },
	{ id = "cheonjon", icon = "👑", name = "옥좌의 주인", desc = "천존을 쓰러뜨린다", kind = "boss", arg = "cheonjon", n = 1, gems = 300, title = "옥좌를 빼앗은 자" },
	{ id = "seonhak", icon = "🕊", name = "학을 꺾다", desc = "선학을 쓰러뜨린다", kind = "boss", arg = "seonhak", n = 1, gems = 400 },
	{ id = "raid1", icon = "☄", name = "재앙을 막다", desc = "천상 레이드 천겁을 쓰러뜨린다 (기여 인정)", kind = "raid", n = 1, gems = 500, title = "재앙을 막은 자" },
	{ id = "raid20", icon = "☄", name = "하늘의 방패", desc = "천상 레이드를 20번 이긴다", kind = "raid", n = 20, gems = 3000, scrolls = 10, title = "하늘의 방패" },
	{ id = "maze1", icon = "🌀", name = "구름 속으로", desc = "구름 미궁을 끝까지 간다", kind = "maze", n = 1, gems = 100 },
	{ id = "maze30", icon = "🌀", name = "미궁의 길잡이", desc = "구름 미궁을 30번 끝까지 간다", kind = "maze", n = 30, gems = 1500, scrolls = 5, title = "미궁의 길잡이" },
	{ id = "r5", icon = "⛰", name = "절정 고수", desc = "절정의 경지에 오른다", kind = "realm", n = 5, coins = 10000 },
	{ id = "r9", icon = "⛰", name = "사경을 넘어", desc = "사경의 경지에 오른다", kind = "realm", n = 9, coins = 100000, title = "사경 고수" },
	{ id = "r13", icon = "⛰", name = "무극", desc = "무극의 경지에 오른다", kind = "realm", n = 13, coins = 1000000, title = "무극" },
	{ id = "r16", icon = "✴", name = "하늘 밖의 하늘", desc = "천외천의 경지에 오른다", kind = "realm", n = 16, coins = 5000000, scrolls = 10, title = "천외천" },
	{ id = "r20", icon = "👑", name = "권왕", desc = "모든 경지의 끝, 권왕에 오른다", kind = "realm", n = 20, coins = 100000000, scrolls = 50, title = "권왕" },
	{ id = "rb1", icon = "♻", name = "다시 태어나다", desc = "처음 환생한다", kind = "rebirth", n = 1, coins = 2000000, title = "환생자" },
	{ id = "rb2", icon = "♻", name = "두 번째 삶", desc = "두 번 환생한다", kind = "rebirth", n = 2, coins = 5000000, scrolls = 10 },
	{ id = "rb3", icon = "♻", name = "윤회의 바퀴", desc = "세 번 환생한다", kind = "rebirth", n = 3, coins = 12000000, scrolls = 15, title = "윤회자" },
	{ id = "rb4", icon = "♻", name = "사환지존", desc = "네 번 환생한다", kind = "rebirth", n = 4, coins = 30000000, scrolls = 25, title = "사환지존" },
	{ id = "rb5", icon = "♻", name = "오환", desc = "다섯 번 환생한다", kind = "rebirth", n = 5, coins = 60000000, scrolls = 35, title = "오환의 주인" },
	{ id = "rb6", icon = "♻", name = "육환 · 끝에 선 자", desc = "여섯 번 환생한다", kind = "rebirth", n = 6, coins = 150000000, scrolls = 60, title = "육환 · 끝에 선 자", tier = 5 },
	{ id = "r21", icon = "🔮", name = "대라경", desc = "권왕 너머, 대라경에 오른다", kind = "realm", n = 21, coins = 200000000, scrolls = 60, title = "대라의 주인" },
	{ id = "r22", icon = "🕳", name = "허무경", desc = "모든 것이 비어 다시 차는 경지, 허무경에 오른다", kind = "realm", n = 22, coins = 500000000, scrolls = 100, title = "허무를 걷는 자", tier = 5 },
	{ id = "r23", icon = "🌑", name = "적멸경", desc = "모든 불이 꺼진 고요, 적멸경에 오른다", kind = "realm", n = 23, coins = 1500000000, scrolls = 150, title = "적멸에 든 자", tier = 5 },
	{ id = "r24", icon = "🪷", name = "열반경", desc = "모든 경지의 진짜 끝, 열반경에 오른다", kind = "realm", n = 24, coins = 5000000000, scrolls = 250, title = "열반에 든 자", tier = 5 },
	{ id = "s5", icon = "🥋", name = "다섯 갈래", desc = "권법 다섯을 익힌다", kind = "styles", n = 5, coins = 20000 },
	{ id = "s15", icon = "🥋", name = "백가쟁명", desc = "권법 열다섯을 익힌다", kind = "styles", n = 15, coins = 1000000, title = "백가의 주인" },
	{ id = "s25", icon = "🥋", name = "만권귀종", desc = "권법 스물다섯을 익힌다", kind = "styles", n = 25, coins = 10000000, scrolls = 20, title = "만권귀종" },
	{ id = "t1", icon = "🌸", name = "초월", desc = "초월 권법 하나를 익힌다", kind = "transcend", n = 1, coins = 3000000, title = "초월자" },
	{ id = "t3", icon = "🌸", name = "삼초", desc = "초월 권법 셋을 모두 익힌다", kind = "transcend", n = 3, coins = 20000000, scrolls = 20, title = "삼초" },
	{ id = "m1", icon = "⭐", name = "완전 각성", desc = "권법 하나의 숙련을 끝까지 올린다", kind = "mastery", n = 1, coins = 20000 },
	{ id = "m10", icon = "⭐", name = "열 손의 달인", desc = "권법 열의 숙련을 끝까지 올린다", kind = "mastery", n = 10, coins = 2000000, title = "열 손의 달인" },
	{ id = "tw30", icon = "🗼", name = "탑의 문턱", desc = "천층탑 30층에 오른다", kind = "tower", n = 30, coins = 20000 },
	{ id = "tw100", icon = "🗼", name = "백층", desc = "천층탑 100층에 오른다", kind = "tower", n = 100, coins = 1000000, scrolls = 5, title = "백층 돌파" },
	{ id = "tw150", icon = "🗼", name = "구름 위의 층", desc = "천층탑 150층에 오른다", kind = "tower", n = 150, coins = 10000000, scrolls = 15, title = "탑의 주인", mount = "rainbowcloud" },
	{ id = "pvp10", icon = "🏆", name = "비무 열 승", desc = "다른 무인을 열 번 이긴다", kind = "pvp", n = 10, coins = 50000 },
	{ id = "pvp100", icon = "🏆", name = "비무왕", desc = "다른 무인을 백 번 이긴다", kind = "pvp", n = 100, coins = 2000000, title = "비무왕" },
	{ id = "mst10", icon = "🧭", name = "사부를 찾아서", desc = "사부 열을 찾는다", kind = "masters", n = 10, coins = 200000, title = "구도자" },
	{ id = "mnt4", icon = "🐎", name = "말 부자", desc = "탈것 넷을 가진다", kind = "mounts", n = 4, gems = 200 },
	{ id = "man10", icon = "📜", name = "심법 수집가", desc = "심법 열을 가진다", kind = "manuals", n = 10, coins = 200000 },
	-- 3.13판: 업적 확장 (tier: 1 일반 · 2 희귀 · 3 영웅 · 4 전설 · 5 신화. 높을수록 머리 위 칭호가 화려하다)
	{ id = "k1m", icon = "💀", name = "천하무적", desc = "적 1,000,000을 쓰러뜨린다", kind = "kills", n = 1000000, coins = 30000000, scrolls = 30, title = "천하무적", tier = 5, mount = "hyeolyeom" },
	{ id = "b5000", icon = "👹", name = "보스의 악몽", desc = "보스를 5,000번 쓰러뜨린다", kind = "bossSum", n = 5000, coins = 20000000, scrolls = 30, title = "보스의 악몽", tier = 5, mount = "hyeolyeom" },
	{ id = "seokwang", icon = "🪨", name = "돌을 깨다", desc = "석왕을 쓰러뜨린다", kind = "boss", arg = "seokwang", n = 1, coins = 60000, title = "돌을 깬 주먹", tier = 2 },
	{ id = "gyunwang", icon = "🍄", name = "버섯 숲의 끝", desc = "균왕을 쓰러뜨린다", kind = "boss", arg = "gyunwang", n = 1, coins = 60000, tier = 2 },
	{ id = "noeje", icon = "⚡", name = "벼락을 꺾다", desc = "뇌제를 쓰러뜨린다", kind = "boss", arg = "noeje", n = 1, gems = 400, title = "벼락을 꺾은 자", tier = 3 },
	{ id = "yeombong", icon = "🔥", name = "불새를 떨구다", desc = "염봉을 쓰러뜨린다", kind = "boss", arg = "yeombong", n = 1, gems = 400, title = "불새를 떨군 자", tier = 3 },
	{ id = "talui", icon = "🌊", name = "삼도천을 건너다", desc = "삼도귀모를 쓰러뜨린다", kind = "boss", arg = "talui", n = 1, gems = 600, title = "삼도천을 건넌 자", tier = 4 },
	{ id = "hwatang", icon = "🍲", name = "화탕을 식히다", desc = "업화염왕을 쓰러뜨린다", kind = "boss", arg = "hwatang", n = 1, gems = 700, title = "화탕을 식힌 자", tier = 4 },
	{ id = "dosan", icon = "🗡", name = "검산을 넘다", desc = "만검산주를 쓰러뜨린다", kind = "boss", arg = "dosan", n = 1, gems = 800, title = "검산을 넘은 자", tier = 4 },
	{ id = "agwiwang", icon = "👺", name = "허기를 채우다", desc = "기갈마왕을 쓰러뜨린다", kind = "boss", arg = "agwiwang", n = 1, gems = 900, title = "아귀를 잠재운 자", tier = 4 },
	{ id = "yeomra", icon = "⚖", name = "심판을 뒤집다", desc = "염라대왕을 쓰러뜨린다", kind = "boss", arg = "yeomra", n = 1, gems = 2000, scrolls = 30, title = "심판을 뒤집은 자", tier = 5 },
	{ id = "biryong", icon = "🐲", name = "비룡을 꺾다", desc = "비룡을 쓰러뜨린다", kind = "boss", arg = "biryong", n = 1, gems = 1200, scrolls = 10, title = "비룡을 꺾은 자", tier = 4 },
	{ id = "yuriwang", icon = "💠", name = "유리를 깨다", desc = "유리 군주를 쓰러뜨린다", kind = "boss", arg = "yuriwang", n = 1, gems = 1200, scrolls = 10, title = "유리를 깬 자", tier = 4 },
	{ id = "cheonroeok", icon = "⛓", name = "감옥을 열다", desc = "천뢰를 쓰러뜨린다", kind = "boss", arg = "cheonroeok", n = 1, gems = 1200, scrolls = 10, title = "하늘 감옥을 연 자", tier = 4 },
	{ id = "dokssawang", icon = "🐍", name = "독을 삼키다", desc = "만사독왕을 쓰러뜨린다", kind = "boss", arg = "dokssawang", n = 1, gems = 1200, scrolls = 10, title = "독을 삼킨 자", tier = 4 },
	{ id = "balseolwang", icon = "👅", name = "혀를 지키다", desc = "단설귀왕을 쓰러뜨린다", kind = "boss", arg = "balseolwang", n = 1, gems = 1200, scrolls = 10, title = "혀를 지킨 자", tier = 4 },
	{ id = "mugunwang", icon = "🕳", name = "끝없는 낙하의 끝", desc = "무간의 군주를 쓰러뜨린다", kind = "boss", arg = "mugunwang", n = 1, gems = 1200, scrolls = 10, title = "무간을 넘은 자", tier = 4 },
	{ id = "bukmyeongje", icon = "🧊", name = "북명을 얼리다", desc = "북명제를 쓰러뜨린다", kind = "boss", arg = "bukmyeongje", n = 1, gems = 1500, scrolls = 12, title = "북명을 꺾은 자", tier = 4 },
	{ id = "seoyeoksawang", icon = "🏜", name = "사구를 건너다", desc = "서역사왕을 쓰러뜨린다", kind = "boss", arg = "seoyeoksawang", n = 1, gems = 1500, scrolls = 12, title = "서역을 평정한 자", tier = 4 },
	{ id = "dongguckgun", icon = "🌋", name = "불길의 끝에 서다", desc = "동극군을 쓰러뜨린다", kind = "boss", arg = "dongguckgun", n = 1, gems = 1500, scrolls = 12, title = "동극의 불을 끈 자", tier = 4 },
	{ id = "hyeolwang", icon = "🩸", name = "피의 못을 말리다", desc = "혈해마왕을 쓰러뜨린다", kind = "boss", arg = "hyeolwang", n = 1, gems = 1500, scrolls = 12, title = "혈지옥을 넘은 자", tier = 4 },
	{ id = "hanbingwang", icon = "❄", name = "비명을 녹이다", desc = "빙옥한왕을 쓰러뜨린다", kind = "boss", arg = "hanbingwang", n = 1, gems = 1500, scrolls = 12, title = "한빙을 녹인 자", tier = 4 },
	{ id = "cheolhwanwang", icon = "⛓", name = "사슬을 끊다", desc = "철쇄옥왕을 쓰러뜨린다", kind = "boss", arg = "cheolhwanwang", n = 1, gems = 1500, scrolls = 12, title = "철환을 끊은 자", tier = 4 },
	{ id = "unryongwang", icon = "🐉", name = "구름 위의 용을 꺾다", desc = "운룡왕을 쓰러뜨린다", kind = "boss", arg = "unryongwang", n = 1, gems = 1500, scrolls = 12, title = "운룡을 꺾은 자", tier = 4 },
	{ id = "sinsunwang", icon = "🪷", name = "선계의 호수를 건너다", desc = "신선왕을 쓰러뜨린다", kind = "boss", arg = "sinsunwang", n = 1, gems = 1500, scrolls = 12, title = "선호를 건넌 자", tier = 4 },
	{ id = "bisangwang", icon = "🚪", name = "하늘 문을 열다", desc = "비상왕을 쓰러뜨린다", kind = "boss", arg = "bisangwang", n = 1, gems = 1500, scrolls = 12, title = "하늘 문을 연 자", tier = 4 },
	{ id = "raid100", icon = "☄", name = "재앙의 끝", desc = "천상 레이드를 100번 이긴다", kind = "raid", n = 100, gems = 15000, scrolls = 30, title = "재앙의 끝", tier = 5, mount = "rainbowcloud" },
	{ id = "maze100", icon = "🌀", name = "구름의 왕", desc = "구름 미궁을 100번 끝까지 간다", kind = "maze", n = 100, gems = 6000, scrolls = 20, title = "구름의 왕", tier = 5, mount = "rainbowcloud" },
	{ id = "sm1", icon = "🔱", name = "시련을 넘다", desc = "윤회의 시련을 한 번 넘는다", kind = "samsara", n = 1, coins = 5000000, title = "시련을 넘은 자", tier = 3 },
	-- 3.99.9판: 허무경 너머 ★
	{ id = "star1", icon = "⭐", name = "허무 너머", desc = "허무경 너머 첫 별에 닿는다", kind = "stars", n = 1, coins = 10000000, title = "허무 너머", tier = 3 },
	{ id = "star10", icon = "🌟", name = "열 개의 별", desc = "허무경 너머 별 열에 닿는다", kind = "stars", n = 10, coins = 50000000, scrolls = 20, title = "별을 센 자", tier = 3 },
	{ id = "star30", icon = "💫", name = "하늘이 좁다", desc = "허무경 너머 별 서른에 닿는다", kind = "stars", n = 30, coins = 200000000, scrolls = 50, title = "하늘이 좁은 자", tier = 3 },
	{ id = "sm3", icon = "🔱", name = "윤회를 끊다", desc = "윤회의 시련을 세 번 넘는다", kind = "samsara", n = 3, coins = 40000000, scrolls = 30, title = "윤회를 끊은 자", tier = 5 },
	{ id = "st20", icon = "📖", name = "강호 입문", desc = "이야기 20장까지 나아간다", kind = "story", n = 20, coins = 50000, tier = 1 },
	{ id = "stAll", icon = "📖", name = "강호를 걸어온 자", desc = "이야기의 마지막 장까지 나아간다", kind = "story", n = #Config.Story, coins = 20000000, scrolls = 20, title = "강호를 걸어온 자", tier = 4 },
	{ id = "sAll", icon = "🥋", name = "천하의 모든 권", desc = "모든 권법을 익힌다", kind = "styles", n = #Config.Styles, coins = 100000000, scrolls = 50, title = "천하의 모든 권", tier = 5, mount = "cheonho" },
	{ id = "rbs1", icon = "♾", name = "윤회의 권", desc = "환생 권법 하나를 익힌다", kind = "rebirthStyles", n = 1, coins = 5000000, title = "윤회의 권", tier = 3 },
	{ id = "m25", icon = "⭐", name = "백련의 손", desc = "권법 스물다섯의 숙련을 끝까지 올린다", kind = "mastery", n = 25, coins = 30000000, scrolls = 20, title = "백련의 손", tier = 4 },
	{ id = "gear5", icon = "🎐", name = "장신구 수집가", desc = "시그니처 장신구가 있는 권법 다섯을 익힌다", kind = "gear", n = 5, gems = 800, title = "장신구 수집가", tier = 3 },
	{ id = "gearAll", icon = "🎐", name = "시그니처의 주인", desc = "시그니처 장신구가 있는 모든 권법을 익힌다", kind = "gear", n = 99, gems = 5000, scrolls = 20, title = "시그니처의 주인", tier = 5, mount = "cheonho" },
	{ id = "tint3", icon = "🌌", name = "천상의 빛깔", desc = "장신구 셋을 천상 빛깔로 물들인다", kind = "tint", n = 3, gems = 600, title = "천상의 빛깔", tier = 3 },
	{ id = "aura1", icon = "💫", name = "별을 두르다", desc = "천상 오라를 얻는다", kind = "aura", n = 1, gems = 300, title = "별을 두른 자", tier = 4 },
	{ id = "manLeg", icon = "📜", name = "심법의 대가", desc = "전설 등급 심법을 가진다", kind = "manualTop", n = 4, coins = 1000000, title = "심법의 대가", tier = 3 },
	{ id = "manTop", icon = "📜", name = "천상 심법", desc = "천상 등급 심법을 가진다", kind = "manualTop", n = 6, gems = 2000, title = "천상 심법", tier = 5, mount = "cheonho" },
	{ id = "egg1", icon = "🔍", name = "호기심", desc = "강호에 숨은 것 하나를 찾는다", kind = "eggs", n = 1, coins = 77777, tier = 2 },
	{ id = "egg4", icon = "🔍", name = "숨은 것을 찾는 자", desc = "강호에 숨은 것 넷을 모두 찾는다 (돌탑 일곱·고양이·오리 가족·바위의 검)", kind = "eggs", n = 4, coins = 7777777, scrolls = 7, title = "숨은 것을 찾는 자", tier = 4 },
	{ id = "edge", icon = "🌫", name = "세상 끝 너머", desc = "세상 끝 벼랑의 무너지는 돌길을 건너 숨은 정원의 상자를 연다", kind = "seen", arg = "egg_edge", n = 1, gems = 300, coins = 1000000, title = "세상 끝을 넘은 자", tier = 4 },
	{ id = "mumyeong", icon = "🌫", name = "파수꾼을 넘다", desc = "무명을 쓰러뜨린다", kind = "boss", arg = "mumyeong", n = 1, coins = 120000, title = "끝을 지킨 자를 넘은 자", tier = 3 },
	{ id = "hwangsa", icon = "🏜", name = "모래를 가르다", desc = "황사를 쓰러뜨린다", kind = "boss", arg = "hwangsa", n = 1, coins = 120000, tier = 2 },
	{ id = "geukgwang", icon = "🌌", name = "극광을 꺾다", desc = "극광을 쓰러뜨린다", kind = "boss", arg = "geukgwang", n = 1, gems = 500, title = "극광을 꺾은 자", tier = 3 },
	{ id = "doseon", icon = "🍑", name = "무릉도원", desc = "도선을 쓰러뜨린다", kind = "boss", arg = "doseon", n = 1, gems = 500, title = "무릉의 객", tier = 3 },
	{ id = "pvp500", icon = "🏆", name = "강호 제일권", desc = "다른 무인을 오백 번 이긴다 (배틀그라운드 포함)", kind = "pvp", n = 500, coins = 30000000, scrolls = 30, title = "강호 제일권", tier = 5, mount = "rainbowcloud" },
}
-- 3.13판: 업적 등급 (칭호의 화려함) · 갈래
Config.ACH_TIERS = {
	{ name = "일반", color = Color3.fromRGB(205, 205, 205) },
	{ name = "희귀", color = Color3.fromRGB(110, 190, 255) },
	{ name = "영웅", color = Color3.fromRGB(200, 120, 255) },
	{ name = "전설", color = Color3.fromRGB(255, 200, 80) },
	{ name = "신화", color = Color3.fromRGB(255, 90, 110) },
}
Config.ACH_CATS = {
	{ id = "combat", name = "전투", icon = "⚔" },
	{ id = "realm", name = "경지", icon = "⛰" },
	{ id = "art", name = "권법", icon = "🥋" },
	{ id = "trial", name = "도전", icon = "🗼" },
	{ id = "jianghu", name = "강호", icon = "🧭" },
	{ id = "duel", name = "비무", icon = "🏆" },
}
local ACH_CAT_OF = {
	kills = "combat", bossSum = "combat", boss = "combat",
	realm = "realm", rebirth = "realm", samsara = "realm", story = "realm",
	styles = "art", transcend = "art", mastery = "art", rebirthStyles = "art", gear = "art", tint = "art",
	tower = "trial", raid = "trial", maze = "trial",
	masters = "jianghu", mounts = "jianghu", manuals = "jianghu", manualTop = "jianghu", eggs = "jianghu", aura = "jianghu", seen = "jianghu",
	pvp = "duel",
}
local ACH_TIER = {
	k100 = 1, k1000 = 2, k10000 = 3, k100000 = 4, b1 = 1, b100 = 3, b1000 = 4, hyeolma = 2, cheonma = 3, cheonjon = 3, seonhak = 3,
	raid1 = 3, raid20 = 4, maze1 = 2, maze30 = 4, r5 = 1, r9 = 2, r13 = 3, r16 = 4, r20 = 5, rb1 = 3, rb2 = 3, rb3 = 4, rb4 = 5,
	s5 = 1, s15 = 3, s25 = 4, t1 = 3, t3 = 4, m1 = 1, m10 = 3, tw30 = 1, tw100 = 3, tw150 = 5, pvp10 = 2, pvp100 = 4, mst10 = 2, mnt4 = 2, man10 = 2,
}
do
	-- 장신구 권법의 수 (모두 모으기 업적의 목표)
	local gearN = 0
	for _, st in ipairs(Config.Styles) do
		if st.fans or st.soju or st.scythe or st.gauntlets or st.pearls or st.staff or st.ashHalo or st.dreamMoon or st.nullCubes or st.wheel or st.chains or st.wisps or st.crown or st.sunMoonOrbs then
			gearN += 1
		end
	end
	for _, a in ipairs(Config.ACHIEVEMENTS) do
		a.tier = a.tier or ACH_TIER[a.id] or 1
		a.cat = ACH_CAT_OF[a.kind] or "jianghu"
		if a.id == "gearAll" then
			a.n = gearN
		end
	end
end
Config.ACH_BY_ID = {}
for i, a in ipairs(Config.ACHIEVEMENTS) do
	a.index = i
	Config.ACH_BY_ID[a.id] = a
end
-- 3.19.9판 업적 오라 (무협 기운): 신화 업적 아홉마다 그 업적만의 기운. 이루면 얻고, 🎨 꾸미기에서 하나를 고른다 (그리는 것은 AchAura.lua)
Config.ACH_AURAS = {
	{ id = "blooddragon", ach = "k1m", name = "혈룡 기운", icon = "🐉", desc = "핏빛 불길이 온몸에서 타오르고 불티가 튄다" },
	{ id = "pacheon", ach = "b5000", name = "파천 기운", icon = "👹", desc = "검보랏빛 연기가 몸을 휘감고 흰 번갯불이 잘게 튄다" },
	{ id = "meteor", ach = "raid100", name = "운석 기운", icon = "☄", desc = "두 손과 두 발에서 주황 불꽃이 일고 재가 날린다" },
	{ id = "rainbow", ach = "maze100", name = "무지개 구름", icon = "🌈", desc = "발밑에 흰 구름이 피어오르고 무지갯빛 가루가 올라간다" },
	{ id = "samsara", ach = "sm3", name = "윤회 기운", icon = "🔱", desc = "보랏빛 영기가 느릿하게 타오르고 금빛 별가루가 가라앉는다" },
	{ id = "crown", ach = "sAll", name = "만권 기운", icon = "🥋", desc = "청백의 맑은 기운이 몸을 감싸고 정수리에서 흰·금빛 반짝임이 흩어진다" },
	{ id = "petals", ach = "gearAll", name = "천상 꽃잎", icon = "🌸", desc = "연분홍·하늘빛 꽃잎이 몸 둘레에서 나풀나풀 떨어진다" },
	{ id = "scripture", ach = "manTop", name = "천서 기운", icon = "📜", desc = "푸른 안개가 깔리고 빛의 글자가 천천히 떠오른다" },
	{ id = "golddragon", ach = "pvp500", name = "금룡 기운", icon = "🏆", desc = "발끝부터 머리 위까지 금빛 화염이 치솟고 흰 불씨가 흩날린다" },
}
Config.ACH_AURA_BY_ID = {}
for _, au in ipairs(Config.ACH_AURAS) do
	Config.ACH_AURA_BY_ID[au.id] = au
	local a = au.ach and Config.ACH_BY_ID[au.ach]
	if a then
		a.aura = au.id
	end
end
-- 칭호 빛깔: 칭호가 붙은 업적의 차례(어려울수록 뒤)로 정하지 않고 업적 갈래로 정한다
Config.ACH_COLOR = {
	kills = Color3.fromRGB(255, 140, 120), bossSum = Color3.fromRGB(255, 110, 80), boss = Color3.fromRGB(255, 90, 90), raid = Color3.fromRGB(255, 170, 70),
	maze = Color3.fromRGB(170, 210, 255), realm = Color3.fromRGB(255, 240, 160), rebirth = Color3.fromRGB(255, 120, 220), styles = Color3.fromRGB(160, 255, 190),
	transcend = Color3.fromRGB(255, 160, 210), mastery = Color3.fromRGB(255, 220, 120), tower = Color3.fromRGB(150, 230, 255), pvp = Color3.fromRGB(255, 200, 80),
	masters = Color3.fromRGB(200, 255, 230), mounts = Color3.fromRGB(220, 200, 160), manuals = Color3.fromRGB(210, 180, 255),
	samsara = Color3.fromRGB(255, 130, 200), story = Color3.fromRGB(240, 220, 180), rebirthStyles = Color3.fromRGB(255, 150, 230), gear = Color3.fromRGB(150, 236, 255),
	tint = Color3.fromRGB(170, 230, 255), aura = Color3.fromRGB(160, 236, 255), manualTop = Color3.fromRGB(220, 190, 255), eggs = Color3.fromRGB(200, 240, 170), seen = Color3.fromRGB(200, 210, 230),
}

------------------------------------------------------------------------
-- 2.8판: 보스와 그 땅 졸병의 전투력 차이. 보스의 체력이 너무 커서 (졸병의 9~21배) 같은 땅의 보스가 딴 세상처럼 셌다.
-- 이제 보스는 그 땅 졸병 (가운데) 전투력의 BOSS_POWER_RATIO배까지만 (넘으면 체력을 깎는다). 한 대는 졸병 한 대의 BOSS_HIT_RATIO배
------------------------------------------------------------------------
Config.BOSS_POWER_RATIO = 7.6 -- 3.25판: 4 → 5.7, 3.25.2판: → 7.6 (체력 ×3.5에 해당: 전투력은 체력의 제곱근에 비례)
Config.BOSS_HP_POW_MAX = 32 -- 3.41.4판: 42 → 32 (한 대는 넘은 몫의 제곱근만큼만 키운다: 싸움이 약 1/4 짧아지고 보스 전투력은 약 7% 낮아진다). 3.37판: 보스 체력은 전투력의 이만큼까지 (넘으면 체력을 덜고 한 대를 키운다. 전투력은 그대로)
Config.BOSS_HP_ADJ = { bingma = 0.45, yeomje = 0.6, gyunwang = 0.75, noeje = 0.75, dongguckgun = 0.75, unryongwang = 0.75 } -- 3.41.4판 (아래 전투력 맞춤 뒤에 곱한다)
Config.BOSS_DODGE_MAX = 0.9 -- 3.47판: 1이면 딱 피할 수 있는 끝 (어렵게: 0.9까지 둔다)
-- 패턴마다 가장 나쁜 자리에서 가야 할 거리 · 경고 시간에 곱할 몫 · 걸음이 느려지는 몫 (흡인)
function Config.patternEscape(pt: any): (number, number, number)
	local k, r = pt.kind, pt.radius or 0
	if k == "donut" then
		return ((pt.outer or 20) - (pt.inner or 0)) / 2, 1, 0
	elseif k == "charge" or k == "cross" or k == "lanes" or k == "shockline" or k == "crisscross" then
		return (pt.width or 8) / 2 + 1, 1, 0
	elseif k == "rings" then
		return (pt.ringWidth or 6) / 2 + 1, 1, 0
	elseif k == "chase" then
		return r, 0.75, 0
	elseif k == "safezone" then
		local R = pt.radius or 40
		local nSafe = math.max(1, (pt.safe or 3) - 2)
		local sr = math.max(5, (pt.safeRadius or 8) - 2)
		return (nSafe == 1 and R * 1.6 or R) - sr, 1.4, 0
	elseif k == "beam" then
		return 12, 1, 0
	elseif k == "meteor" then
		return r, 1.7, 0
	elseif k == "grid" then
		return (pt.cell or 10) * 0.55, 1, 0
	elseif k == "blink" then
		return r, 0.7, 0
	elseif k == "orbit" then
		return 3.5, 1, 0
	elseif k == "half" then
		return r, 1, 0
	elseif k == "pull" then
		return r, 1 + (pt.dur or 1.6) / math.max(0.3, pt.warn or 1), 10
	elseif k == "shower" then
		return r * 1.2, 1, 0
	elseif k == "fan" then
		return 10, 0.7, 0
	end
	return r, 1, 0 -- quake · leap · rain · spiral
end
Config.BOSS_COIN_MOBS = 30 -- 3.44판: 보스 한 마리 은자 = 그 땅 졸병 서른 마리 몫
Config.BOSS_HP_FIX_CAP = 2.5 -- 한 번에 고치는 몫의 한도 (한 대가 너무 갑자기 세지지 않게)
Config.BOSS_HIT_RATIO = 2 --보스의 한 대는 그 땅 졸병 한 대의 이만큼 (늘 이 몫에 맞춘다: 너무 약하거나 한 방에 죽지 않게)
-- 적 한 명의 체력·피해 배율·전투력 (Npc.spawn과 같은 셈)
-- 3.37판 출시 전 밸런스: 세상 끝 땅 (북명 빙원 · 서역 사구 · 동극 불길 평원 · 황사 협곡) 은 초반 적을 그대로 써서
-- 거리 단계 (lv 43~62) 에 비해 전투력이 단풍산·차밭의 1/10 수준이었다. 땅에 mult를 두어 그 땅의 적 (보스 포함) 에 겹으로 곱한다
function Config.regionMultAt(at: Vector3): number
	for _, r in ipairs(Config.Regions) do
		local m = r.mult
		if m and r.center and r.size and math.abs(at.X - r.center.X) <= r.size.X / 2 and math.abs(at.Z - r.center.Z) <= r.size.Z / 2 and math.abs(at.Y) < 200 then
			return m
		end
	end
	return 1
end
function Config.npcStats(def: any, at: Vector3, isBoss: boolean): (number, number, number)
	local lv = Config.enemyLevel(at)
	local mult = (def.mult or 1) * (def.dummy and 1 or Config.regionMultAt(at))
	local hp = math.floor(def.hp * (isBoss and Config.ENEMY_BOSS_HP or Config.ENEMY_HP) * (1 + Config.ENEMY_HP_LEVEL * (lv - 1)) * mult)
	local dm = Config.ENEMY_DMG * (1 + Config.ENEMY_DMG_LEVEL * (lv - 1)) * mult ^ Config.ENEMY_DMG_MULT_POW * (isBoss and (def.late and Config.LATE_BOSS_DMG or Config.BOSS_DMG) or 1) * (def.dmgScale or 1)
	return hp, dm, Config.enemyPower(dm, hp, isBoss)
end
-- 한 대의 크기 (기술마다 가장 센 맞힘의 평균)
local function hitSize(def: any): number
	local sum, n = 0, 0
	for _, mv in ipairs(def.moves or {}) do
		local best = 0
		for _, h in ipairs(mv.hits or {}) do
			best = math.max(best, h.dmg or 0)
		end
		if best > 0 then
			sum += best
			n += 1
		end
	end
	return n > 0 and sum / n or 14
end
do
	local function camp(camps: any): (number?, number?)
		local list = {}
		for _, c in ipairs(camps or {}) do
			local e = Config.Enemies[c.enemy]
			if e then
				local _, dm, pw = Config.npcStats(e, c.at, false)
				table.insert(list, { pw, dm * hitSize(e) })
			end
		end
		if #list == 0 then
			return nil, nil
		end
		table.sort(list, function(x, y)
			return x[1] < y[1]
		end)
		local mid = list[math.ceil(#list / 2)]
		return mid[1], mid[2]
	end
	local function norm(boss: any, camps: any)
		local b = boss and Config.Bosses[boss.id]
		local ep, ehit = camp(camps)
		if not b or not ep or not ehit or b.powerNormed then
			return
		end
		b.powerNormed = true
		-- 한 대를 졸병의 BOSS_HIT_RATIO배로
		local _, dm0 = Config.npcStats(b, boss.at, true)
		b.dmgScale = Config.BOSS_HIT_RATIO * ehit / math.max(1e-6, dm0 * hitSize(b))
		-- 전투력은 졸병의 BOSS_POWER_RATIO배까지 (체력으로 맞춘다)
		local _, _, bp = Config.npcStats(b, boss.at, true)
		local target = ep * Config.BOSS_POWER_RATIO
		if bp > target then
			b.hp = math.max(1, math.floor(b.hp * (target / bp) ^ 2))
		end
	end
	-- 3.31.5판: 보스가 너무 커서 가까이서 보면 몸이 큰 검은 상자 덩어리로 보였다 (사람이 아닌 것처럼). 보스 몸집을 3.4배까지로 줄인다 (사람 모양으로 읽히는 크기)
	for _, b in pairs(Config.Bosses) do
		if (b.scale or 1) > 3.4 then
			b.scale = 3.4
		end
	end
	-- 3.45판 보스 패턴 다양하게: 예전엔 보스 마흔여덟이 모두 같은 여섯 가지 (낙뢰 · 돌진 · 부하 · 고리 · 도약 · 지진) 만 섞어 썼고 열한 보스는 조합까지 똑같았다.
	-- 새 패턴 아홉 가운데 보스마다 다른 둘 (후반 보스는 셋) 을 더한다. 한 방은 그 보스 지진 (없으면 첫 패턴) 의 몫에 견준다. 아래 '더 크고 느리게' 를 함께 받는다
	do
		local NEW: { [string]: any } = {
			cross = { name = "십자 참격", phase = 1, warn = 1.0, cd = 8, length = 34, width = 6, k = 1.0, pose = "w_sweep" },
			chase = { name = "추격의 낙인", phase = 1, warn = 0.9, cd = 9, count = 5, every = 0.32, radius = 6, k = 0.7, pose = "w_thrust" },
			meteor = { name = "거대 운석", phase = 1, warn = 1.0, cd = 12, radius = 17, k = 2.0, pose = "w_overhead" },
			spiral = { name = "나선 낙뢰", phase = 1, warn = 0.8, cd = 9, count = 12, turns = 1.6, spread = 26, radius = 5, k = 0.75, pose = "w_overhead" },
			blink = { name = "그림자 습격", phase = 1, warn = 0.8, cd = 8, radius = 7, k = 1.1, pose = "w_sweep" },
			beam = { name = "휩쓰는 광선", phase = 2, warn = 1.0, cd = 10, length = 38, width = 6, sweep = 150, steps = 9, k = 0.8, pose = "w_thrust" },
			rings = { name = "파문", phase = 2, warn = 0.9, cd = 9, ringWidth = 6, count = 3, k = 1.0, pose = "w_overhead" },
			safezone = { name = "단 하나의 피난처", phase = 2, warn = 1.1, cd = 14, radius = 32, safe = 3, safeRadius = 7, k = 1.6, pose = "w_overhead" },
			grid = { name = "격자 폭발", phase = 3, warn = 0.9, cd = 11, cell = 8, size = 3, k = 1.0, pose = "w_overhead" },
			-- 3.46판 여덟 더
			orbit = { name = "회전 칼날", phase = 1, warn = 0.9, cd = 10, count = 3, orbit = 10, dur = 3.2, speed = 2.2, blade = 4, k = 0.7, pose = "w_sweep" },
			lanes = { name = "줄 폭격", phase = 2, warn = 0.9, cd = 11, width = 6, length = 50, count = 7, k = 1.0, pose = "w_overhead" },
			half = { name = "반쪽 베기", phase = 1, warn = 1.0, cd = 10, radius = 28, k = 1.2, pose = "w_sweep" },
			shockline = { name = "지면 균열", phase = 1, warn = 0.8, cd = 8, length = 40, width = 5, k = 0.9, pose = "w_overhead" },
			pull = { name = "흡인", phase = 2, warn = 0.8, cd = 12, range = 28, radius = 9, dur = 1.6, force = 16, k = 1.5, pose = "w_overhead" },
			shower = { name = "유성우", phase = 1, warn = 0.9, cd = 10, count = 13, spread = 34, radius = 4, k = 0.8, pose = "w_overhead" }, -- 3.47판: 3단계에 바닥을 다 덮어 (빈자리 없음) 넓게 · 적게
			fan = { name = "세 번 부채 베기", phase = 1, warn = 0.9, cd = 9, length = 22, angle = 70, k = 1.0, pose = "w_sweep" },
			crisscross = { name = "분신 교차 돌진", phase = 2, warn = 0.9, cd = 10, count = 3, length = 40, width = 5, k = 1.0, pose = "w_thrust" },
		}
		local ORDER = { "cross", "orbit", "chase", "lanes", "meteor", "half", "spiral", "shockline", "blink", "pull", "beam", "shower", "rings", "fan", "safezone", "crisscross", "grid" }
		local ids = {}
		for id, b in pairs(Config.Bosses) do
			if b.patterns and #b.patterns > 0 then
				table.insert(ids, id)
			end
		end
		table.sort(ids)
		local usedSig: { [string]: boolean } = {}
		for i, id in ipairs(ids) do
			local b = Config.Bosses[id]
			local ref, col, fxk = nil, nil, nil
			for _, pt in ipairs(b.patterns) do
				if pt.hit and (pt.kind == "quake" or not ref) then
					ref = pt.hit
				end
				col = col or pt.color
				fxk = fxk or pt.fx
			end
			if ref then
				local list = table.clone(b.patterns)
				local cnt = b.late and 4 or 3 -- 3.46판: 둘 → 셋 (후반 셋 → 넷)
				-- 다른 보스와 조합이 겹치지 않을 때까지 고른다 (원래 패턴 + 새 패턴, 순서 없이)
				local base = {}
				for _, pt in ipairs(b.patterns) do
					table.insert(base, pt.kind)
				end
				local picks: { string } = {}
				for attempt = 0, 80 do
					picks = {}
					for j = 0, cnt - 1 do
						local kk = ORDER[((i - 1) * 3 + attempt + j * (5 + attempt // 17)) % #ORDER + 1]
						if not table.find(picks, kk) then
							table.insert(picks, kk)
						end
					end
					local sig = table.clone(base)
					for _, kk in ipairs(picks) do
						table.insert(sig, kk)
					end
					table.sort(sig)
					local key = table.concat(sig, ",")
					if #picks == cnt and not usedSig[key] then
						usedSig[key] = true
						break
					end
				end
				for _, kind in ipairs(picks) do
					local T = NEW[kind]
					local opt: { [string]: any } = {}
					for key, v in pairs(T) do
						if key ~= "name" and key ~= "phase" and key ~= "k" then
							opt[key] = v
						end
					end
					opt.color = col
					opt.fx = fxk
					local hh = table.clone(ref)
					hh.dmg = (hh.dmg or 0) * T.k
					hh.posture = (hh.posture or 0) * T.k
					opt.hit = hh
					table.insert(list, P(kind, T.name, T.phase, opt))
				end
				b.patterns = list
			end
		end
	end
	-- 3.25판 보스 싸움: 패턴을 더 크고 느리게 (경고 시간 ×1.4 · 대기 ×1.3 · 범위 ×1.3 · 한 방 ×1.1). 여러 보스가 같은 패턴 표를 나눠 쓰니 한 번씩만
	do
		local seenPat: { [any]: boolean } = {}
		local K = Config.BOSS_PATTERN
		for _, b in pairs(Config.Bosses) do
			for _, pt in ipairs(b.patterns or {}) do
				if not seenPat[pt] then
					seenPat[pt] = true
					pt.warn = (pt.warn or 1) * K.warn
					pt.cd = (pt.cd or 7) * K.cd
					for _, key in ipairs({ "radius", "inner", "outer" }) do
						if pt[key] then
							pt[key] = pt[key] * K.area
						end
					end
					if pt.length then
						pt.length = pt.length * K.length
					end
					if pt.width then
						pt.width = pt.width * K.width
					end
					if pt.hit then
						pt.hit = table.clone(pt.hit)
						pt.hit.dmg = (pt.hit.dmg or 0) * K.hit
						pt.hit.posture = (pt.hit.posture or 0) * K.hit
					end
				end
			end
		end
	end
	-- 3.99.51판 후반 보스 (late): 공격 범위를 더 넓게, 걸음과 손을 조금 더 빠르게.
	--   패턴 표는 여러 보스가 나눠 쓰니 후반 보스 몫은 따로 떠서 키운다. 경고가 너무 짧아지면 바로 아래 '피할 수 있나 보장'이 늘려 준다
	do
		local L = Config.LATE_BOSS_EDGE
		for _, b in pairs(Config.Bosses) do
			if b.late and not b.lateEdged then
				b.lateEdged = true
				b.reach = (b.reach or 1) * L.reach
				b.speed = (b.speed or 16) * L.walk
				b.atkSpeed = L.atk
				local list = {}
				for _, pt in ipairs(b.patterns or {}) do
					local c = table.clone(pt)
					for _, key in ipairs({ "radius", "inner", "outer", "range" }) do
						if c[key] then
							c[key] = c[key] * L.area
						end
					end
					if c.length then
						c.length = c.length * L.length
					end
					if c.width then
						c.width = c.width * L.width
					end
					c.warn = (c.warn or 1) * L.warn
					c.cd = (c.cd or 7) * L.cd
					table.insert(list, c)
				end
				b.patterns = list
			end
		end
	end
	-- 3.47판 피할 수 있나 보장: 3단계 (가장 빠름) 에 가장 나쁜 자리에서 시작해도, 경고 시간 안에 걸음 + 대시 한 번으로 갈 수 있는 거리의
	-- BOSS_DODGE_MAX 이하만 가면 되게. 넘으면 크기는 그대로 두고 경고 시간만 늘린다 (어렵게 두되, 못 피하는 것만 없앤다)
	do
		local fixed: { [any]: boolean } = {}
		local walk, dash = Config.WALK_SPEED, Config.DASH_SPEED * Config.DASH_TIME
		for _, b in pairs(Config.Bosses) do
			for _, pt in ipairs(b.patterns or {}) do
				if not fixed[pt] and pt.kind ~= "summon" then
					fixed[pt] = true
					local d, tf, slow = Config.patternEscape(pt)
					local function ratio(w: number): number
						return d / ((walk - slow) * w / 1.3 * tf + dash)
					end
					if ratio(pt.warn or 1) > Config.BOSS_DODGE_MAX then
						local wNeed = ((d / Config.BOSS_DODGE_MAX) - dash) / ((walk - slow) * tf) * 1.3
						pt.warn = math.max(pt.warn or 1, wNeed)
					end
				end
			end
		end
	end
	for _, r in ipairs(Config.Regions) do
		norm(r.boss, r.camps)
	end
	for _, isl in ipairs(Config.SKY.islands) do
		norm(isl.boss, isl.camps)
	end
	for _, z in ipairs(Config.HELL.zones or {}) do
		norm(z.boss, z.camps)
	end
	-- 3.37판 출시 전 밸런스: 졸병의 한 대가 약한 땅 (철환지옥·죽림 등) 의 보스는 한 대가 약해진 만큼 체력이 부풀어 (전투력의 100배) 싸움이 몇 배 길었다.
	-- 체력이 전투력의 BOSS_HP_POW_MAX배를 넘으면, 넘은 만큼 체력을 덜고 같은 몫만큼 한 대를 키운다 (전투력·권장 전투력은 그대로, 싸움 길이만 고르게)
	local seenFix: { [any]: boolean } = {}
	local function evenOut(boss: any)
		local b = boss and Config.Bosses[boss.id]
		if not b or seenFix[b] then
			return
		end
		seenFix[b] = true
		local hp, _, pw = Config.npcStats(b, boss.at, true)
		local ratio = hp / math.max(1, pw)
		if ratio > Config.BOSS_HP_POW_MAX then
			local k = math.min(Config.BOSS_HP_FIX_CAP, ratio / Config.BOSS_HP_POW_MAX)
			b.hp = math.max(1, math.floor(b.hp / k))
			b.dmgScale = (b.dmgScale or 1) * math.sqrt(k)
		end
	end
	for _, r in ipairs(Config.Regions) do
		evenOut(r.boss)
	end
	for _, isl in ipairs(Config.SKY.islands) do
		evenOut(isl.boss)
	end
	for _, z in ipairs(Config.HELL.zones or {}) do
		evenOut(z.boss)
	end
	-- 3.44판: 보스 은자 = 그 땅 졸병 한 마리 은자의 BOSS_COIN_MOBS배 (예전엔 졸병 사냥 몇 시간 몫이라 보스만 돌면 은자가 넘쳐 쓸 곳이 없었다)
	local function rewardMultAt(def: any, at: Vector3): number
		local lv = Config.enemyLevel(at)
		return (1 + 0.25 * (lv - 1)) * math.sqrt((def.mult or 1) * Config.regionMultAt(at))
	end
	local function coinFix(boss: any, camps: any)
		local b = boss and Config.Bosses[boss.id]
		if not b or not camps or #camps == 0 then
			return
		end
		local list = {}
		for _, c in ipairs(camps) do
			local e = Config.Enemies[c.enemy]
			if e and e.coins then
				table.insert(list, e.coins * rewardMultAt(e, c.at))
			end
		end
		if #list == 0 then
			return
		end
		table.sort(list)
		local mob = list[math.ceil(#list / 2)]
		b.coins = math.max(1, math.floor(mob * Config.BOSS_COIN_MOBS / rewardMultAt(b, boss.at)))
	end
	for _, r in ipairs(Config.Regions) do
		coinFix(r.boss, r.camps)
	end
	for _, isl in ipairs(Config.SKY.islands) do
		coinFix(isl.boss, isl.camps)
	end
	for _, z in ipairs(Config.HELL.zones or {}) do
		coinFix(z.boss, z.camps)
	end
	-- 3.41.4판: 그 땅 권장 경지의 보통 플레이어로 어림해 싸움이 지나치게 긴 보스 (약 1분 40초 넘게) 만 체력을 덜어 낸다
	-- (빙마는 특급이 혼자 약 2분 50초 · 염제 약 2분 · 거균왕 · 뇌제 · 동극군 · 운룡왕 약 1분 50초)
	for id, k in pairs(Config.BOSS_HP_ADJ) do
		local b = Config.Bosses[id]
		if b then
			b.hp = math.max(1, math.floor(b.hp * k))
		end
	end
end

------------------------------------------------------------------------
-- 3.77판 사냥터 보정: 그 경지 보통 플레이어 기준으로 땅마다 어림해 (계산: 졸병 잡는 시간 · 버티는 대 수 · 은자/분)
--   hp: 졸병이 너무 질긴 땅 (한 마리 7초 넘게) 은 체력을 낮춘다 · dmg: 13대 안에 쓰러지는 땅은 피해를 낮추고, 45대 넘게 버티는 땅은 올린다
--   coin: 같은 경지의 땅끼리 은자/분이 ±30% 안에 들고 경지가 오를수록 줄지 않게 · bossCoin: 보스 은자도 같은 식으로
--   (hp · dmg 는 졸병에만. 보스의 체력 · 피해는 그대로)
------------------------------------------------------------------------
Config.ZONE_TUNE = { -- 3.83판: 후반 (천외천 넘어) 졸병은 그 경지에 막 든 사람이 30대 안팎에 쓰러지게 피해를 올렸다
	["비류 폭포 계곡"] = { hp = 1.00, dmg = 1.00, coin = 0.96, bossCoin = 1.00 }, -- 삼류 지상 은자/분 198→190 · 잡기 4.0→4.0s · 버팀 16.4→16.4대 · 보스 0→0
	["강호 들판"] = { hp = 1.00, dmg = 0.76, coin = 1.00, bossCoin = 1.00 }, -- 이류 지상 은자/분 174→174 · 잡기 6.3→6.3s · 버팀 9.8→13.0대 · 보스 0→0
	["흑호채 (산적 소굴)"] = { hp = 1.00, dmg = 0.80, coin = 1.00, bossCoin = 1.00 }, -- 일류 지상 은자/분 233→233 · 잡기 6.8→6.8s · 버팀 10.4→13.0대 · 보스 1499→1499
	["붉은 황야"] = { hp = 1.00, dmg = 1.00, coin = 1.33, bossCoin = 1.00 }, -- 절정 지상 은자/분 411→547 · 잡기 3.8→3.8s · 버팀 23.6→23.6대 · 보스 0→0
	["서해 절벽"] = { hp = 1.00, dmg = 1.00, coin = 1.24, bossCoin = 1.00 }, -- 절정 지상 은자/분 442→547 · 잡기 3.7→3.7s · 버팀 22.5→22.5대 · 보스 0→0
	["혈월곡"] = { hp = 1.00, dmg = 1.00, coin = 0.78, bossCoin = 1.00 }, -- 절정 지상 은자/분 1181→924 · 잡기 3.4→3.4s · 버팀 16.1→16.1대 · 보스 4200→4200
	["독안개 늪"] = { hp = 1.00, dmg = 1.00, coin = 0.78, bossCoin = 1.00 }, -- 절정 지상 은자/분 1192→924 · 잡기 3.6→3.6s · 버팀 15.3→15.3대 · 보스 0→0
	["천외봉 운해"] = { hp = 1.00, dmg = 0.90, coin = 1.00, bossCoin = 1.00 }, -- 무극 지상 은자/분 8439→8439 · 잡기 4.1→4.1s · 버팀 11.7→13.0대 · 보스 34597→34597
	["석림"] = { hp = 1.00, dmg = 1.00, coin = 1.44, bossCoin = 1.27 }, -- 무극 지상 은자/분 4539→6528 · 잡기 4.1→4.1s · 버팀 26.1→26.1대 · 보스 18811→23830
	["운해 평원"] = { hp = 1.00, dmg = 1.00, coin = 2.00, bossCoin = 1.00 }, -- 무극 천상 은자/분 2835→5670 · 잡기 5.7→5.7s · 버팀 15.9→15.9대 · 보스 0→0
	["거균림 (버섯 숲)"] = { hp = 1.00, dmg = 1.00, coin = 1.50, bossCoin = 1.10 }, -- 무극 지상 은자/분 4344→6528 · 잡기 5.1→5.1s · 버팀 22.9→22.9대 · 보스 21597→23830
	["뇌정봉"] = { hp = 1.00, dmg = 1.00, coin = 1.50, bossCoin = 1.10 }, -- 무극 천상 은자/분 4344→6528 · 잡기 5.1→5.1s · 버팀 22.9→22.9대 · 보스 21587→23830
	["황사 협곡"] = { hp = 1.00, dmg = 0.81, coin = 1.26, bossCoin = 1.24 }, -- 무극 지상 은자/분 5191→6528 · 잡기 4.5→4.5s · 버팀 10.6→13.0대 · 보스 19289→23830
	["단풍산"] = { hp = 1.00, dmg = 1.00, coin = 1.26, bossCoin = 1.11 }, -- 반선 지상 은자/분 6189→7790 · 잡기 4.1→4.1s · 버팀 13.6→13.6대 · 보스 27485→30512
	["북명 빙원"] = { hp = 1.00, dmg = 1.00, coin = 0.98, bossCoin = 1.00 }, -- 반선 지상 은자/분 13453→13165 · 잡기 2.5→2.5s · 버팀 18.1→18.1대 · 보스 38116→38116
	["운무 차밭"] = { hp = 1.00, dmg = 1.00, coin = 1.54, bossCoin = 1.43 }, -- 반선 지상 은자/분 5066→7790 · 잡기 4.2→4.2s · 버팀 16.0→16.0대 · 보스 21322→30512
	["옥좌대"] = { hp = 1.00, dmg = 0.74, coin = 1.00, bossCoin = 1.00 }, -- 반선 천상 은자/분 9826→9826 · 잡기 6.1→6.1s · 버팀 9.6→13.0대 · 보스 50970→50970
	["서역 사구"] = { hp = 1.00, dmg = 0.88, coin = 0.63, bossCoin = 0.73 }, -- 반선 지상 은자/분 20892→13165 · 잡기 3.2→3.2s · 버팀 11.4→13.0대 · 보스 70736→51565
	["빙정궁"] = { hp = 1.00, dmg = 1.00, coin = 1.61, bossCoin = 1.39 }, -- 등선 천상 은자/분 5227→8413 · 잡기 4.6→4.6s · 버팀 19.0→19.0대 · 보스 23727→32953
	["비천폭"] = { hp = 1.00, dmg = 1.00, coin = 1.65, bossCoin = 1.27 }, -- 등선 천상 은자/분 5090→8413 · 잡기 5.2→5.2s · 버팀 17.4→17.4대 · 보스 25883→32953
	["극광대"] = { hp = 1.00, dmg = 1.00, coin = 1.58, bossCoin = 0.86 }, -- 등선 천상 은자/분 5331→8413 · 잡기 5.3→5.3s · 버팀 16.6→16.6대 · 보스 64910→55690
	["청학봉"] = { hp = 1.00, dmg = 1.00, coin = 1.29, bossCoin = 1.13 }, -- 등선 천상 은자/분 6511→8413 · 잡기 5.7→5.7s · 버팀 25.0→25.0대 · 보스 29147→32953
	["운무 죽림"] = { hp = 1.00, dmg = 1.11, coin = 1.40, bossCoin = 1.00 }, -- 등선 천상 은자/분 6015→8413 · 잡기 6.0→6.0s · 버팀 25.4→25.4대 · 보스 34750→34750
	["봉황대"] = { hp = 1.00, dmg = 0.66, coin = 1.00, bossCoin = 0.69 }, -- 등선 천상 은자/분 14186→14186 · 잡기 6.2→6.2s · 버팀 8.6→13.0대 · 보스 80655→55690
	["월광 호수"] = { hp = 1.00, dmg = 1.00, coin = 0.95, bossCoin = 1.00 }, -- 천외천 천상 은자/분 20500→19402 · 잡기 3.7→3.7s · 버팀 17.5→17.5대 · 보스 78503→78503
	["선계 정원"] = { hp = 1.00, dmg = 1.00, coin = 0.93, bossCoin = 1.00 }, -- 천외천 천상 은자/분 20787→19402 · 잡기 4.0→4.0s · 버팀 16.2→16.2대 · 보스 83798→83798
	["금운사"] = { hp = 1.00, dmg = 0.94, coin = 1.47, bossCoin = 1.10 }, -- 천외천 천상 은자/분 7801→11480 · 잡기 6.6→6.6s · 버팀 12.2→13.0대 · 보스 47220→52096
	["천뢰옥"] = { hp = 0.86, dmg = 1.00, coin = 1.00, bossCoin = 1.00 }, -- 혼원경 천상 은자/분 17046→19602 · 잡기 8.2→7.0s · 버팀 13.2→13.2대 · 보스 126833→126833
	["운룡대"] = { hp = 0.56, dmg = 1.00, coin = 1.00, bossCoin = 1.00 }, -- 무량경 천상 은자/분 13488→22920 · 잡기 12.5→7.0s · 버팀 17.6→17.6대 · 보스 150857→150857
	["비상문"] = { hp = 0.60, dmg = 1.00, coin = 1.00, bossCoin = 1.00 }, -- 태허경 천상 은자/분 14573→23032 · 잡기 11.6→7.0s · 버팀 28.2→28.2대 · 보스 151596→151596
	["신선호"] = { hp = 0.73, dmg = 1.28, coin = 1.00, bossCoin = 1.00 }, -- 태허경 천상 은자/분 16357→21825 · 잡기 9.6→7.0s · 버팀 41.0→41.0대 · 보스 141431→141431
	["화탕지옥"] = { hp = 0.66, dmg = 1.00, coin = 0.98, bossCoin = 0.96 }, -- 태허경 지옥 은자/분 24050→34236 · 잡기 10.6→7.0s · 버팀 16.4→16.4대 · 보스 230554→221970
	["도산지옥"] = { hp = 0.95, dmg = 1.03, coin = 1.00, bossCoin = 1.00 }, -- 권왕 지옥 은자/분 34782→36412 · 잡기 7.4→7.0s · 버팀 32.9→32.9대 · 보스 239686→239686
	["독사지옥"] = { hp = 1.00, dmg = 1.63, coin = 1.00, bossCoin = 1.00 }, -- 허무경 지옥 은자/분 90439→90439 · 잡기 3.9→3.9s · 버팀 51.8→45.0대 · 보스 358842→358842
	["발설지옥"] = { hp = 1.00, dmg = 1.46, coin = 1.00, bossCoin = 1.00 }, -- 허무경 지옥 은자/분 83602→83602 · 잡기 4.8→4.8s · 버팀 46.2→45.0대 · 보스 400077→400077
	["무간지옥"] = { hp = 0.91, dmg = 1.00, coin = 1.00, bossCoin = 1.00 }, -- 허무경 지옥 은자/분 70729→76587 · 잡기 7.7→7.0s · 버팀 26.7→26.7대 · 보스 504086→504086
	["혈지옥"] = { hp = 0.87, dmg = 1.38, coin = 1.00, bossCoin = 1.00 }, -- 허무경 지옥 은자/분 66433→75616 · 잡기 8.1→7.0s · 버팀 43.9→43.9대 · 보스 497788→497788
	["철환지옥"] = { hp = 0.55, dmg = 2.21, coin = 1.46, bossCoin = 1.19 }, -- 허무경 지옥 은자/분 23846→60151 · 잡기 12.7→7.0s · 버팀 70.2→45.0대 · 보스 270672→321720
	["한빙지옥"] = { hp = 0.68, dmg = 1.25, coin = 1.00, bossCoin = 0.99 }, -- 허무경 지옥 은자/분 59147→83392 · 잡기 10.2→7.0s · 버팀 39.5→39.5대 · 보스 548894→543707
	["아귀도"] = { hp = 1.00, dmg = 1.40, coin = 1.00, bossCoin = 1.00 }, -- 3.83판: 후반이 너무 쉬웠다 (졸병에게 42대 버팀 → 30대)
}
-- 진영 · 보스 자리 → 그 땅의 보정 (Npc.spawn 은 진영의 가운데 자리로 부른다)
local tuneByAt: { [string]: any } = {}
local function atKey(v: Vector3): string
	return string.format("%d:%d:%d", math.floor(v.X + 0.5), math.floor(v.Y + 0.5), math.floor(v.Z + 0.5))
end
-- 3.102.48판: 사냥터 세기를 경지 순서대로 고르게 (비어 있던 단계를 메웠다: 북방 설산 5 → 혈교 본산 8.5 → 허공 균열 11.3 처럼 한 번에 2~3경지씩 뛰었다).
-- 졸병의 체력 · 피해를 같이 곱한다 (전투력이 그만큼). 은자는 f^0.25 만큼만
do
	local SMOOTH = {
		["붉은 황야"] = 0.803,
		["서해 절벽"] = 0.865,
		["북방 설산"] = 1.32,
		["혈교 본산"] = 0.796,
		["허공 균열"] = 0.458,
		["화염산"] = 0.552,
		["사왕릉 (모래 왕릉)"] = 0.771,
		["세상 끝 벼랑"] = 0.47,
		["천외봉 운해"] = 0.775,
	}
	for name, f in pairs(SMOOTH) do
		local t = Config.ZONE_TUNE[name] or { hp = 1, dmg = 1, coin = 1, bossCoin = 1 }
		t.hp = (t.hp or 1) * f
		t.dmg = (t.dmg or 1) * f
		t.coin = (t.coin or 1) * f ^ 0.25 -- 은자는 덜 깎는다 (약해진 땅에서 빨리 잡으니 분당은 비슷하게)
		Config.ZONE_TUNE[name] = t
	end
end
function Config.buildZoneTune()
	local function add(name: string?, zone: any)
		local t = name and Config.ZONE_TUNE[name]
		if not t then
			return
		end
		for _, c in ipairs(zone.camps or {}) do
			tuneByAt[atKey(c.at)] = t
		end
		if zone.boss and zone.boss.at then
			tuneByAt[atKey(zone.boss.at)] = t
		end
	end
	for _, r in ipairs(Config.Regions or {}) do
		add(r.name, r)
	end
	for _, isl in ipairs((Config.SKY and Config.SKY.islands) or {}) do
		add(isl.name or isl.id, isl)
	end
	for _, z in ipairs((Config.HELL and Config.HELL.zones) or {}) do
		add(z.name, z)
	end
end
-- 3.102.24판 졸병 보상 손질 [땅 이름] = { 은자 배율, 경험치 배율 }. 세기 순서대로 줄 세워 앞 땅보다 덜 주던 곳을 메웠다
Config.MOB_REWARD = {
	["붉은 황야"] = { 1.4, 1.3 }, ["서해 절벽"] = { 1.4, 1.3 },
	["허공 균열"] = { 1.3, 1 }, ["화염산"] = { 1.6, 1.3 },
	["황사 협곡"] = { 1.5, 1.3 }, ["거균림 (버섯 숲)"] = { 1.3, 1.2 }, ["동극 불길 평원"] = { 1.6, 1 }, ["서역 사구"] = { 1.2, 1 },
	["운해 평원"] = { 1, 2 }, ["빙정궁"] = { 1, 1.4 }, ["청학봉"] = { 1.9, 1.8 }, ["선계 정원"] = { 1.25, 1 }, ["월광 호수"] = { 1.25, 1 },
	["금운사"] = { 1.25, 1.2 }, ["운룡대"] = { 1.1, 1 }, ["비상문"] = { 1.1, 1.1 },
	["아귀도"] = { 1.3, 1.2 }, ["독사지옥"] = { 1.3, 1.2 }, ["철환지옥"] = { 1, 1.35 },
}
local mobRewardByAt: { [string]: { number } }? = nil
function Config.mobRewardAt(at: Vector3): { number }?
	if not mobRewardByAt then
		local t = {}
		local function add(name: string?, zone: any)
			local v = name and Config.MOB_REWARD[name]
			if v then
				for _, c in ipairs(zone.camps or {}) do
					t[atKey(c.at)] = v
				end
			end
		end
		for _, r in ipairs(Config.Regions or {}) do
			add(r.name, r)
		end
		for _, isl in ipairs((Config.SKY and Config.SKY.islands) or {}) do
			add(isl.name or isl.id, isl)
		end
		for _, z in ipairs((Config.HELL and Config.HELL.zones) or {}) do
			add(z.name, z)
		end
		mobRewardByAt = t
	end
	return (mobRewardByAt :: any)[atKey(at)]
end
local tuneBuilt = false
function Config.tuneAt(at: Vector3): any
	if not tuneBuilt then
		tuneBuilt = true
		Config.buildZoneTune()
	end
	return tuneByAt[atKey(at)]
end
------------------------------------------------------------------------
-- 3.7판 사부의 부탁 (미니 퀘스트): 높은 권법의 사부는 시험 전에 부탁을 하나씩 한다. 다 들어주어야 시험을 낸다
-- 단계: visit (그곳에 가기, night = 밤에만 · day = 낮에만) · find (흩어진 것 찾기, T) · order (차례대로 짚기, T. 틀리면 처음부터) ·
--       kill (그 적 쓰러뜨리기) · return (사부에게 돌아가 말 걸기)
--       3.74판: boss (그 보스 쓰러뜨리기) · offer (사부에게 은자 바치기, 마지막) · mastery (권법 숙련) · tower (천층탑 층)
-- 3.74판: 후반 권법의 부탁을 길게. old = 예전 단계 수 (그때 다 끝낸 사람은 끝난 그대로)
------------------------------------------------------------------------
local function ring(c: Vector3, r: number, n: number, y: number?): { Vector3 }
	local out = {}
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2 + 0.5
		table.insert(out, c + Vector3.new(math.cos(a) * r, y or 0, math.sin(a) * r))
	end
	return out
end
local RAINBOW = { Color3.fromRGB(255, 120, 130), Color3.fromRGB(255, 180, 110), Color3.fromRGB(255, 232, 120), Color3.fromRGB(140, 226, 150), Color3.fromRGB(130, 180, 255) }
Config.MINIQUEST = {
	taecho = { title = "처음의 돌", old = 3, steps = {
		{ kind = "visit", at = Vector3.new(1100, 0, -2700), r = 26, text = "세상의 처음은 하늘에서 떨어졌다. 별똥 분화구 한가운데에 서 보아라", say = "발밑이 따뜻하다. 아주 오래전, 여기에 별이 떨어졌다." },
		{ kind = "find", name = "처음의 돌", icon = "🪨", items = ring(Vector3.new(1100, 0, -2700), 48, 3), text = "분화구 둘레에 흩어진 '처음의 돌' 셋을 주워라 (빛나는 돌, T)" },
		{ kind = "kill", enemy = "meteorguard", n = 10, text = "천상의 운석이 떨어진 자리에서 운석 수호수 열을 쓰러뜨려라. 돌은 하늘에서 왔다" },
		{ kind = "boss", boss = "cheonmun", n = 1, text = "천외봉 아래의 하늘 문지기 천문장을 꺾어라. 처음을 보려면 문을 지나야 한다" },
		{ kind = "return", text = "처음의 돌을 시원자에게 가져가라" },
	} },
	ilwol = { title = "해와 달의 차례", old = 3, steps = {
		{ kind = "order", name = "해의 기둥", stones = { { at = Vector3.new(3200, 0, 3300) + Vector3.new(20, 0, 0), h = 2 }, { at = Vector3.new(3200, 0, 3300) + Vector3.new(0, 0, 20), h = 3.5 }, { at = Vector3.new(3200, 0, 3300) + Vector3.new(-20, 0, 0), h = 5 }, { at = Vector3.new(3200, 0, 3300) + Vector3.new(0, 0, -20), h = 6.5 } },
			text = "해시계 광장의 해의 기둥 넷을, 해가 떠오르듯 가장 낮은 것부터 가장 높은 것까지 차례로 짚어라 (T)" },
		{ kind = "visit", at = Vector3.new(1100, 0, 2500), r = 16, night = true, text = "달이 뜬 밤, 거울 호수 가운데 섬에 서서 물에 비친 달을 보아라", say = "물속의 달이 하늘의 달보다 밝다." },
		{ kind = "kill", enemy = "sunblade", n = 20, text = "천상의 일광 검사 스물을 꺾어 해의 칼을 꺾어라" },
		{ kind = "boss", boss = "wolyeong", n = 1, text = "월광 호수의 주인 월영을 꺾어 달의 칼을 꺾어라" },
		{ kind = "return", text = "해와 달을 모두 꺾은 몸으로 권존에게 돌아가라" },
	} },
	yeonggeop = { title = "멈춘 시계", old = 3, steps = {
		{ kind = "find", name = "시계 톱니", icon = "⚙", items = { Vector3.new(40, 0, 2290), Vector3.new(-46, 0, 2210), Vector3.new(3236, 0, 3336), Vector3.new(3166, 0, 3262) }, text = "버려진 마을과 해시계 광장에 흩어진 멈춘 시계의 톱니 넷을 모아라 (T)" },
		{ kind = "visit", at = Vector3.new(2700, 0, 900), r = 30, text = "천년 종루 아래에서 종소리가 몇 번 울리는지 들어라", say = "종이 한 번 울렸다. 소리가 한참 동안 산을 돈다." },
		{ kind = "kill", enemy = "throneguard", n = 15, text = "천궁 옥좌를 지키는 천위병 열다섯을 꺾어라. 멈춘 시간은 옥좌 아래에 묻혀 있다" },
		{ kind = "boss", boss = "cheonjon", n = 1, text = "천궁 옥좌의 주인 천존을 꺾어라" },
		{ kind = "return", text = "톱니를 영겁노인에게 가져가라" },
	} },
	agong = { title = "허공의 틈", old = 3, steps = {
		{ kind = "kill", enemy = "voidwalker", n = 5, text = "허공 균열의 허공 마인 다섯을 쓰러뜨려 틈을 닫아라" },
		{ kind = "visit", at = Vector3.new(1400, 0, 1400), r = 24, text = "끊어진 하늘다리 끝에 서서, 다리 너머의 허공을 들여다보아라", say = "발밑이 아득하다. 한 걸음만 더 나가면 떨어진다." },
		{ kind = "kill", enemy = "riftyaksha", n = 10, text = "허공 균열 깊은 곳의 균열 야차 열을 쓰러뜨려 틈을 아주 닫아라" },
		{ kind = "return", text = "아공선인에게 돌아가라" },
	} },
	seongha = { title = "별을 헤아리는 밤", old = 3, steps = {
		{ kind = "visit", at = Vector3.new(-1900, 0, -800), r = 22, night = true, text = "밤에 별바위 고리 한가운데에서 별을 헤아려라", say = "별을 다 헤아렸을 즈음, 손끝이 차갑게 맑아졌다." },
		{ kind = "find", name = "떨어진 별 조각", icon = "⭐", items = ring(Vector3.new(-620, SY, -160), 70, 5, 0), text = "천상계 성운원에 떨어진 별 조각 다섯을 주워라 (T)" },
		{ kind = "kill", enemy = "starsage", n = 15, text = "성운원의 성운 도사 열다섯을 꺾어 별을 훔친 자들을 벌하라" },
		{ kind = "boss", boss = "seonggun", n = 1, text = "성운원의 주인 성군을 꺾어라" },
		{ kind = "return", text = "별 조각을 성하노군에게 가져가라" },
	} },
	manmok = { title = "시든 묘목", old = 3, steps = {
		{ kind = "find", name = "시든 묘목", icon = "🌱", items = ring(Vector3.new(-1700, 0, 1600), 46, 4), text = "만목원 둘레의 시든 묘목 넷에 물을 주어라 (T)" },
		{ kind = "kill", enemy = "bogbrute", n = 3, text = "숲을 썩게 하는 독안개 늪의 늪 거한 셋을 쓰러뜨려라" },
		{ kind = "kill", enemy = "shroombrute", n = 15, text = "거균림의 버섯 거한 열다섯을 쓰러뜨려 포자를 걷어 내라" },
		{ kind = "boss", boss = "gyunwang", n = 1, text = "거균림의 주인 균왕을 꺾어라. 숲을 썩게 하는 뿌리다" },
		{ kind = "return", text = "목선에게 돌아가라" },
	} },
	chomaehwa = { title = "떨어진 부채 장식", old = 2, steps = {
		{ kind = "find", name = "부채 장식", icon = "🌸", items = ring(Config.SAKURA_HILL, 40, 3), text = "벚꽃 언덕 아래 떨어진 부채 장식 셋을 찾아라 (T)" },
		{ kind = "kill", enemy = "mapleblade", n = 25, text = "단풍산의 단풍 검객들이 떨어진 꽃잎을 짓밟고 다닌다. 스물다섯을 꺾어라" },
		{ kind = "boss", boss = "pungyeop", n = 1, text = "단풍산의 주인 풍엽을 꺾어 산의 가을을 끝내라" },
		{ kind = "visit", at = Config.SAKURA_HILL, r = 22, night = true, text = "밤, 벚꽃 언덕 꼭대기에 서서 지는 꽃잎을 맞아라", say = "꽃잎 하나가 손바닥에 내려앉더니 녹지 않는다." },
		{ kind = "offer", coins = 1000000, text = "천앵선에게 돌아가 꽃값으로 은자 백만을 바쳐라" },
	} },
	chochwi = { title = "술잔 찾기", old = 2, steps = {
		{ kind = "find", name = "만취선의 술잔", icon = "🍶", items = ring(Config.SOJU_HILL, 36, 4), text = "술독 마루 둘레에 굴러간 만취선의 술잔 넷을 찾아라 (T)" },
		{ kind = "kill", enemy = "pirate", n = 30, text = "서해의 해적 도객들이 만취선의 술독을 털어 갔다. 서른을 꺾어라" },
		{ kind = "boss", boss = "dason", n = 1, text = "운무 차밭의 다선을 꺾어라. 술을 차로 바꾸겠다며 술독을 깨뜨린 자다" },
		{ kind = "visit", at = Config.SOJU_HILL, r = 20, night = true, text = "밤, 술독 마루에 서서 잔에 달을 띄워라", say = "잔 속의 달이 출렁인다. 어디선가 껄껄 웃는 소리가 들린다." },
		{ kind = "offer", coins = 1000000, text = "만취선에게 돌아가 술값으로 은자 백만을 바쳐라" },
	} },
	chohyeolma = { title = "핏빛 달 아래", old = 2, steps = {
		{ kind = "visit", at = Vector3.new(1000, 0, 1000), r = 28, night = true, text = "밤에 혈월곡의 핏빛 달 아래에 서라", say = "달빛이 손톱 끝까지 붉게 스민다." },
		{ kind = "kill", enemy = "cultguard", n = 20, text = "혈교 본산의 혈교 호법 스물을 꺾어라" },
		{ kind = "boss", boss = "hyeolma", n = 2, text = "혈교의 주인 혈마를 두 번 꺾어라. 피는 두 번 흘려야 맑아진다" },
		{ kind = "boss", boss = "cheonma", n = 1, text = "마교의 교주 천마를 꺾어라" },
		{ kind = "offer", coins = 1000000, text = "혈월선에게 돌아가 은자 백만을 바쳐라" },
	} },
	chobyeok = { title = "번개를 기다리다", old = 2, steps = {
		{ kind = "visit", at = Vector3.new(1300, 0, -1000), r = 26, text = "만검총 한가운데, 가장 높은 검 아래에서 번개를 기다려라", say = "검 끝에서 파란 불꽃이 튄다. 팔의 털이 곤두선다." },
		{ kind = "kill", enemy = "thunderimp", n = 30, text = "뇌령 서른을 잡아 번개를 손에 익혀라" },
		{ kind = "boss", boss = "noeje", n = 1, text = "천상 뇌정봉의 뇌제를 꺾어라" },
		{ kind = "boss", boss = "cheonroeok", n = 1, text = "천상 하늘 감옥의 주인 천뢰를 꺾어라" },
		{ kind = "offer", coins = 1000000, text = "뇌천선에게 돌아가 은자 백만을 바쳐라" },
	} },
	chochanghae = { title = "고래 뼈 조각", old = 2, steps = {
		{ kind = "find", name = "고래 뼈 조각", icon = "🦴", items = ring(Config.WHALE_ROCK, 44, 4), text = "서해 바닷가 고래 뼈 바위 둘레의 뼈 조각 넷을 찾아라 (T)" },
		{ kind = "kill", enemy = "pirate", n = 30, text = "서해의 해적 도객 서른을 꺾어 바다를 조용히 하라" },
		{ kind = "boss", boss = "yuriwang", n = 1, text = "천상 유리해의 주인 유리 군주를 꺾어라" },
		{ kind = "visit", at = Config.WHALE_ROCK, r = 20, night = true, text = "밤, 고래 뼈 바위에 올라 고래의 노래를 들어라", say = "바다 밑에서 낮고 긴 소리가 올라온다. 뼈가 따라 운다." },
		{ kind = "offer", coins = 1000000, text = "고경선에게 돌아가 은자 백만을 바쳐라" },
	} },
	chosengha = { title = "별 등의 차례", old = 2, steps = {
		{ kind = "order", name = "별 등", stones = { { at = Config.STAR_TERRACE + Vector3.new(10, 0, 4), h = 1.5 }, { at = Config.STAR_TERRACE + Vector3.new(-9, 0, 6), h = 2.5 }, { at = Config.STAR_TERRACE + Vector3.new(4, 0, -10), h = 3.5 }, { at = Config.STAR_TERRACE + Vector3.new(-6, 0, -8), h = 4.5 }, { at = Config.STAR_TERRACE + Vector3.new(0, 0, 10), h = 5.5 } },
			text = "관성대의 별 등 다섯을, 가장 낮은 별부터 가장 높은 별까지 차례로 밝혀라 (T)" },
		{ kind = "kill", enemy = "starspirit", n = 25, text = "천상의 성령 스물다섯을 거두어라" },
		{ kind = "boss", boss = "seonggun", n = 2, text = "성운원의 주인 성군을 두 번 꺾어라" },
		{ kind = "offer", coins = 1000000, text = "천성선에게 돌아가 은자 백만을 바쳐라" },
	} },
	hojeop = { title = "몽선의 꿈", old = 4, steps = {
		{ kind = "find", name = "잠든 별", icon = "⭐", items = ring(Vector3.new(-2400, 0, 3100), 62, 5), text = "연화정 둘레에 떨어져 잠든 별 다섯을 깨워라 (T)" },
		{ kind = "visit", at = Vector3.new(1100, 0, 2500), r = 18, night = true, text = "달이 뜬 밤, 거울 호수에 비친 달 위에 서 보아라", say = "물에 비친 달이 흔들린다. 졸음이 한꺼번에 밀려온다." },
		{ kind = "order", name = "연꽃 등", stones = { { at = Vector3.new(-2400, 0, 3100) + Vector3.new(30, 0, 52), color = RAINBOW[1] }, { at = Vector3.new(-2400, 0, 3100) + Vector3.new(-26, 0, 54), color = RAINBOW[2] }, { at = Vector3.new(-2400, 0, 3100) + Vector3.new(0, 0, 58), color = RAINBOW[3] }, { at = Vector3.new(-2400, 0, 3100) + Vector3.new(14, 0, 62), color = RAINBOW[4] }, { at = Vector3.new(-2400, 0, 3100) + Vector3.new(-12, 0, 63), color = RAINBOW[5] } },
			text = "연화정 남쪽 물가의 연꽃 등 다섯을 무지개의 차례로 밝혀라 (빨강 → 주황 → 노랑 → 초록 → 파랑, T)" },
		{ kind = "boss", boss = "sinsunwang", n = 1, text = "꿈속의 호수를 다스리는 신선왕을 꺾어라" },
		{ kind = "offer", coins = 2000000, text = "몽선을 깨우고 꿈값으로 은자 이백만을 바쳐라" },
	} },
	gongbaek = { title = "null", old = 4, steps = {
		{ kind = "find", name = "지워진 글자", icon = "⬛", items = { Vector3.new(3700, 0, -1806), Vector3.new(3700, 0, 214), Vector3.new(2100, 0, -3683), Vector3.new(-2200, 0, -3737) }, text = "강호의 랜드마크 넷 (버려진 광산 입구 · 일검 바위 틈 · 귀부 비석 뒤 · 선인송 아래)에 떨어진 지워진 글자를 주워라 (T)" },
		{ kind = "visit", at = Vector3.new(-4120, 0, -4120), r = 30, night = true, text = "밤에, 세상의 반대편 끝 (북서쪽 맨 끝)의 아무것도 없는 곳에 서라", say = "...아무것도 없다. 정말로 아무것도 없다. 소리조차." },
		{ kind = "order", name = "글자 상자", stones = { { at = Config.NULL_SPOT + Vector3.new(-9, 0, 12), label = "N" }, { at = Config.NULL_SPOT + Vector3.new(9, 0, 12), label = "U" }, { at = Config.NULL_SPOT + Vector3.new(-9, 0, -12), label = "L" }, { at = Config.NULL_SPOT + Vector3.new(9, 0, -12), label = "L" } },
			text = "빈칸의 글자 상자 넷을 그 이름의 차례로 짚어라 (T)" },
		{ kind = "kill", enemy = "voidwalker", n = 30, text = "허공 마인 서른을 지워라. 빈칸을 채우려는 것들이다" },
		{ kind = "offer", coins = 2000000, text = "???에게 은자 이백만을 바쳐라. 아무것도 아닌 것을 사려면 그만큼 든다" },
	} },
	binghon = { title = "얼음 속에 잠든 이름", steps = {
		{ kind = "kill", enemy = "snowblade", n = 20, text = "북방 설산의 설원 자객 스물을 꺾어라. 노니의 얼음 벼랑을 노리는 자들이다" },
		{ kind = "find", name = "얼음 꽃", icon = "❄", items = ring(Vector3.new(260, 0, -1980), 46, 4), text = "얼음 벼랑 둘레에 핀 얼음 꽃 넷을 꺾어라 (T)" },
		{ kind = "boss", boss = "bingma", n = 1, text = "설산의 주인 빙마를 꺾어라" },
		{ kind = "visit", at = Vector3.new(0, 0, -1720), r = 30, night = true, text = "달 없는 밤, 설산 한가운데에 서서 얼음이 우는 소리를 들어라", say = "발밑 깊은 곳에서 얼음이 갈라지며 누군가의 이름을 부른다." },
		{ kind = "return", text = "빙혼노니에게 돌아가라" },
	} },
	gaecheon = { title = "이름 없는 길", steps = {
		{ kind = "visit", at = Vector3.new(0, 0, 4450), r = 30, text = "세상 끝 벼랑에 서서 끝 너머를 내려다보아라", say = "바닥이 보이지 않는다. 바람만 위로 올라온다." },
		{ kind = "boss", boss = "mumyeong", n = 1, text = "세상 끝의 파수꾼 무명을 꺾어라. 노인은 그 이름을 오래 빌려 썼다" },
		{ kind = "kill", enemy = "sandwraith", n = 20, text = "사왕릉의 모래 망령 스물을 잠재워라" },
		{ kind = "visit", at = Vector3.new(-2100, 0, 2100), r = 20, night = true, text = "밤, 운해 끝자락으로 돌아와 구름이 걷히기를 기다려라", say = "구름이 갈라지고 그 아래로 아무도 걸은 적 없는 길이 보인다." },
		{ kind = "return", text = "무명 노인에게 말을 걸어라" },
	} },
	cheonok = { title = "옥 기둥의 노래", steps = {
		{ kind = "kill", enemy = "karstsprite", n = 30, text = "석림의 석림 정령 서른을 잠재워라. 옥 기둥의 노래를 흐트러뜨린다" },
		{ kind = "kill", enemy = "stonewarden", n = 10, text = "석림 수호석 열을 깨뜨려라" },
		{ kind = "order", name = "옥 기둥", stones = { { at = Vector3.new(-3050, 0, 1050) + Vector3.new(22, 0, 6), h = 2 }, { at = Vector3.new(-3050, 0, 1050) + Vector3.new(-14, 0, 18), h = 3 }, { at = Vector3.new(-3050, 0, 1050) + Vector3.new(4, 0, -24), h = 4 }, { at = Vector3.new(-3050, 0, 1050) + Vector3.new(-22, 0, -8), h = 5 }, { at = Vector3.new(-3050, 0, 1050) + Vector3.new(14, 0, 20), h = 6 } },
			text = "옥진인 둘레의 옥 기둥 다섯을 낮은 것부터 높은 것까지 차례로 울려라 (T)" },
		{ kind = "boss", boss = "seokwang", n = 2, text = "석림의 주인 석왕을 두 번 꺾어라" },
		{ kind = "offer", coins = 500000, text = "옥진인에게 돌아가 은자 오십만을 바쳐라" },
	} },
	cheonjong = { title = "백여덟 번째 종소리", steps = {
		{ kind = "visit", at = Vector3.new(2700, 0, 900), r = 30, text = "천년 종루 아래에서 종소리를 귀에 새겨라", say = "종이 한 번 울렸다. 소리가 오래도록 귀에 남는다." },
		{ kind = "kill", enemy = "mapleblade", n = 30, text = "단풍산의 단풍 검객 서른을 꺾어라" },
		{ kind = "kill", enemy = "maplemonk", n = 20, text = "단풍산의 낙엽 승병 스물을 꺾어라" },
		{ kind = "find", name = "깨진 종 조각", icon = "🔔", items = ring(Vector3.new(3000, 0, -2900), 52, 5), text = "단풍산 꼭대기 둘레에 묻힌 깨진 종 조각 다섯을 찾아라 (T)" },
		{ kind = "boss", boss = "pungyeop", n = 2, text = "단풍산의 주인 풍엽을 두 번 꺾어라" },
		{ kind = "visit", at = Vector3.new(3000, 0, -2900), r = 18, night = true, text = "밤, 종 아래에서 백여덟 번째 종소리를 기다려라", say = "아무도 치지 않았는데 종이 울린다. 백여덟 번째." },
		{ kind = "offer", coins = 500000, text = "종지기에게 돌아가 종값으로 은자 오십만을 바쳐라" },
	} },
	myeonggyeong = { title = "거울 속의 나", steps = {
		{ kind = "kill", enemy = "teaguard", n = 30, text = "운무 차밭의 차밭 지기 서른을 꺾어라" },
		{ kind = "find", name = "깨진 거울 조각", icon = "🪞", items = ring(Vector3.new(-3300, 0, -2610), 34, 6), text = "거울 연못 둘레에 흩어진 깨진 거울 조각 여섯을 주워라 (T)" },
		{ kind = "boss", boss = "dason", n = 2, text = "운무 차밭의 주인 다선을 두 번 꺾어라" },
		{ kind = "visit", at = Vector3.new(1100, 0, 2500), r = 18, night = true, text = "달 뜬 밤, 거울 호수 한가운데에서 물에 비친 너를 보아라", say = "물속의 내가 먼저 고개를 돌렸다." },
		{ kind = "kill", enemy = "teasage", n = 20, text = "운무 다인 스물을 꺾어라" },
		{ kind = "offer", coins = 2000000, text = "명경선에게 돌아가 은자 이백만을 바쳐라" },
	} },
	chocheonryong = { title = "용의 등뼈", steps = {
		{ kind = "kill", enemy = "dragonguard", n = 20, text = "천상 비룡령의 용린 무사 스물을 꺾어라" },
		{ kind = "boss", boss = "biryong", n = 1, text = "용척령의 주인 비룡을 꺾어라" },
		{ kind = "boss", boss = "unryongwang", n = 1, text = "구름 위의 용, 운룡왕을 꺾어라" },
		{ kind = "visit", at = Vector3.new(1030, 0, -280), r = 22, night = true, text = "밤, 천룡봉 꼭대기에서 용이 잠든 숨소리를 들어라", say = "산 전체가 한 번 숨을 쉬었다." },
		{ kind = "offer", coins = 1000000, text = "천룡진인에게 돌아가 은자 백만을 바쳐라" },
	} },
	cheonha = { title = "패자의 길", steps = {
		{ kind = "boss", boss = "hwangsa", n = 1, text = "황사 협곡의 주인 황사를 꺾어라. 왕좌 앞을 지키는 개다" },
		{ kind = "boss", boss = "cheonma", n = 1, text = "마교의 교주 천마를 꺾어라" },
		{ kind = "boss", boss = "hyeolma", n = 1, text = "혈교의 주인 혈마를 꺾어라" },
		{ kind = "boss", boss = "yeomra", n = 1, text = "지옥의 심판자 염라대왕을 꺾어라" },
		{ kind = "boss", boss = "mugunwang", n = 1, text = "끝없는 낙하의 끝, 무간의 군주를 꺾어라" },
		{ kind = "visit", at = Vector3.new(4300, 0, -250), r = 12, night = true, text = "밤, 무너진 왕좌 앞에 서라", say = "왕좌에 앉았던 자들의 이름이 모래에 묻혀 있다. 네 이름은 아직 없다." },
		{ kind = "offer", coins = 10000000, text = "패왕에게 은자 천만을 바쳐라. 왕좌의 값이다" },
	} },
	sashin = { title = "네 신수의 증표", steps = {
		{ kind = "boss", boss = "unryongwang", n = 1, text = "동쪽의 청룡: 구름 위의 용, 운룡왕을 꺾어 청룡의 비늘을 얻어라" },
		{ kind = "visit", at = Vector3.new(-5750, 0, -1500), r = 40, night = true, text = "서쪽의 백호: 밤, 서쪽 끝 서역 사구에서 흰 범의 발자국을 찾아라", say = "모래 위에 사람 키만 한 범의 발자국이 찍혀 있다. 발자국은 달 쪽으로 사라졌다." },
		{ kind = "boss", boss = "seoyeoksawang", n = 1, text = "백호의 발자국을 지키는 서역사왕을 꺾어라" },
		{ kind = "boss", boss = "yeombong", n = 1, text = "남쪽의 주작: 천상 봉황대의 주인 염봉을 꺾어 주작의 깃을 얻어라" },
		{ kind = "boss", boss = "hanbingwang", n = 1, text = "북쪽의 현무: 지옥 한빙지옥의 빙옥한왕을 꺾어 현무의 등껍질 조각을 얻어라" },
		{ kind = "visit", at = Vector3.new(4100, 0, -4100), r = 18, night = true, text = "밤, 사신대 한가운데에 서서 네 신수를 불러라", say = "네 석상의 눈이 차례로 빛난다. 푸른빛, 흰빛, 붉은빛, 검은빛." },
		{ kind = "offer", coins = 10000000, text = "사신왕에게 은자 천만을 바쳐라" },
	} },
	geukilwol = { title = "황혼을 걷는 자", steps = {
		{ kind = "visit", at = Vector3.new(2500, 0, 2500), r = 24, day = true, text = "한낮, 일월대 한가운데에서 해를 마주하라", say = "해가 정수리에 박힌다. 그림자가 발밑으로 숨는다." },
		{ kind = "visit", at = Vector3.new(2500, 0, 2500), r = 24, night = true, text = "그날 밤, 같은 자리에서 달을 마주하라", say = "해가 있던 바로 그 자리에 달이 걸려 있다. 등 뒤가 서늘하다." },
		{ kind = "boss", boss = "wolyeong", n = 2, text = "월광 호수의 주인 월영을 두 번 꺾어라" },
		{ kind = "boss", boss = "geukgwang", n = 2, text = "극광대의 주인 극광을 두 번 꺾어라" },
		{ kind = "kill", enemy = "sunblade", n = 30, text = "일광 검사 서른을 꺾어라" },
		{ kind = "offer", coins = 5000000, text = "황혼권존에게 은자 오백만을 바쳐라" },
	} },
	geuknull = { title = "네 개의 끝", steps = {
		{ kind = "visit", at = Vector3.new(-1600, 0, -5750), r = 40, text = "북쪽 끝, 북명 빙원에 서라" },
		{ kind = "boss", boss = "bukmyeongje", n = 1, text = "얼어붙은 끝의 북명제를 꺾어라" },
		{ kind = "visit", at = Vector3.new(-5750, 0, -1500), r = 40, text = "서쪽 끝, 서역 사구에 서라" },
		{ kind = "boss", boss = "seoyeoksawang", n = 1, text = "모래의 끝의 서역사왕을 꺾어라" },
		{ kind = "visit", at = Vector3.new(5750, 0, 1500), r = 40, text = "동쪽 끝, 동극 불길 평원에 서라" },
		{ kind = "boss", boss = "dongguckgun", n = 1, text = "불길의 끝의 동극군을 꺾어라" },
		{ kind = "visit", at = Vector3.new(0, 0, 4450), r = 30, night = true, text = "밤, 남쪽 끝 세상 끝 벼랑에 서라. 네 끝을 모두 밟은 자에게만 그 너머가 보인다", say = "벼랑 너머의 허공에 줄 하나가 그어져 있다. 격자의 한 칸이다." },
		{ kind = "offer", coins = 5000000, text = "격자지기에게 은자 오백만을 바쳐라" },
	} },
	geukspeed = { title = "황천을 달리는 자", steps = {
		{ kind = "kill", enemy = "jeoseungmusa", n = 40, text = "지옥의 저승 무사 마흔을 꺾어라" },
		{ kind = "kill", enemy = "wongwi", n = 40, text = "원귀 마흔을 잠재워라" },
		{ kind = "boss", boss = "talui", n = 1, text = "삼도천의 주인 삼도귀모를 꺾어라" },
		{ kind = "boss", boss = "yeomra", n = 1, text = "염라대왕을 꺾어라" },
		{ kind = "boss", boss = "mugunwang", n = 1, text = "무간의 군주를 꺾어라. 끝없이 떨어지는 곳에서 가장 빠른 자가 산다" },
		{ kind = "offer", coins = 5000000, text = "질주귀에게 은자 오백만을 바쳐라" },
	} },
}

------------------------------------------------------------------------
-- 3.20판 도감: 권법 · 적 · 보스 · 사부. 만나거나 익히면 칸이 채워지고 갈래마다 25 · 50 · 75 · 100%에 보상.
-- 적과 보스는 처치 수에 따라 별 (⭐ 셋까지). 아직 못 본 칸도 어디서 만나는지는 보인다 (이름은 ???)
------------------------------------------------------------------------
Config.DEX_CATS = {
	{ id = "styles", name = "권법", icon = "🥋" },
	{ id = "enemies", name = "적", icon = "👹" },
	{ id = "bosses", name = "보스", icon = "👑" },
	{ id = "masters", name = "사부", icon = "🧙" },
}
Config.DEX_MILESTONES = {
	{ at = 0.25, coins = 50000, scrolls = 5 },
	{ at = 0.5, coins = 300000, scrolls = 10, gems = 300 },
	{ at = 0.75, coins = 2000000, scrolls = 20, gems = 800 },
	{ at = 1, coins = 10000000, scrolls = 40, gems = 2000 },
}
-- 별: 이만큼 쓰러뜨리면 ⭐ 하나씩
Config.DEX_STARS = { enemies = { 1, 100, 1000 }, bosses = { 1, 10, 50 } }
do
	local regionName: { [string]: string } = {}
	for _, r in ipairs(Config.Regions) do
		regionName[r.id] = r.name
	end
	local function skyName(at: Vector3): string?
		local isl = Config.skyIslandAt and Config.skyIslandAt(at)
		return isl and ("천상 " .. isl.name) or nil
	end
	-- 적: 들판·천상의 진영에 나오는 적 (목인·시험의 상대는 뺀다) + 운석 수호수
	local where: { [string]: { string } } = {}
	local function addWhere(id: string, w: string)
		where[id] = where[id] or {}
		if not table.find(where[id], w) then
			table.insert(where[id], w)
		end
	end
	local bossWhere: { [string]: string } = {}
	for _, r in ipairs(Config.Regions) do
		for _, c in ipairs(r.camps or {}) do
			addWhere(c.enemy, (c.at and skyName(c.at)) or r.name)
		end
		if r.boss then
			bossWhere[r.boss.id] = (r.boss.at and skyName(r.boss.at)) or r.name
		end
	end
	for _, isl in ipairs(Config.SKY and Config.SKY.islands or {}) do
		for _, c in ipairs(isl.camps or {}) do
			addWhere(c.enemy, "천상 " .. isl.name)
		end
		if isl.boss and isl.boss.id then
			bossWhere[isl.boss.id] = "천상 " .. isl.name
		end
	end
	for _, z in ipairs(Config.HELL.zones or {}) do
		for _, c in ipairs(z.camps or {}) do
			addWhere(c.enemy, "지옥 " .. z.name)
		end
		if z.boss then
			bossWhere[z.boss.id] = "지옥 " .. z.name
		end
	end
	addWhere("meteorguard", "천상 (운석이 떨어진 자리)")
	local enemies = {}
	for id, d in pairs(Config.Enemies) do
		if where[id] and not d.dummy and not d.duel then
			table.insert(enemies, { id = id, name = d.name, where = table.concat(where[id], " · "), rank = (d.mult or 1) * 1000 + (d.hp or 0), elite = d.elite == true })
		end
	end
	table.sort(enemies, function(a, b)
		return a.rank < b.rank
	end)
	local bosses = {}
	for id, d in pairs(Config.Bosses) do
		table.insert(bosses, { id = id, name = d.name, where = bossWhere[id] or "천층탑 · 레이드 · 시련", rank = (d.mult or 1) * 1000000 + (d.hp or 0) })
	end
	table.sort(bosses, function(a, b)
		return a.rank < b.rank
	end)
	local styles = {}
	for i, st in ipairs(Config.Styles) do
		table.insert(styles, { id = st.id, name = st.name, icon = st.icon, grade = st.grade, secret = st.secret == true or st.hidden == true, rank = Config.gradeIndex(st.grade) * 1000 + i })
	end
	table.sort(styles, function(a, b)
		return a.rank < b.rank
	end)
	local masters = {}
	for id, m in pairs(Config.MASTERS) do
		local st = Config.STYLE_BY_ID[id]
		table.insert(masters, { id = id, name = m.name, where = m.region or "", secret = m.secret == true, style = st and st.name or "", rank = (st and Config.gradeIndex(st.grade) or 1) * 1000 + (st and (table.find(Config.Styles, st) or 0) or 0) })
	end
	table.sort(masters, function(a, b)
		return a.rank < b.rank
	end)
	Config.DEX = { styles = styles, enemies = enemies, bosses = bosses, masters = masters }
	Config.DEX_ENEMY = {}
	for _, e in ipairs(enemies) do
		Config.DEX_ENEMY[e.id] = e
	end
	-- 도감을 다 채우면 칭호 (업적)
	local extra = {
		{ id = "dexE", icon = "📖", name = "강호 견문록", desc = "적 도감을 모두 채운다", kind = "dexEnemy", n = #enemies, coins = 20000000, scrolls = 30, gems = 3000, title = "강호 견문록", tier = 4, cat = "combat" },
		{ id = "dexB", icon = "📕", name = "보스 사냥꾼의 책", desc = "보스 도감을 모두 채운다", kind = "dexBoss", n = #bosses, coins = 30000000, scrolls = 30, gems = 4000, title = "보스 사냥꾼", tier = 4, cat = "combat" },
		{ id = "dexS", icon = "📚", name = "백가쟁명", desc = "적·보스 도감에서 별 셋을 모두 채운다", kind = "dexStars", n = #enemies + #bosses, coins = 80000000, scrolls = 50, gems = 8000, title = "백가쟁명", tier = 5 , cat = "combat" },
	}
	for _, a in ipairs(extra) do
		table.insert(Config.ACHIEVEMENTS, a)
		a.index = #Config.ACHIEVEMENTS
		Config.ACH_BY_ID[a.id] = a
	end
end

-- 3.39판: 이 오라를 가졌나 (업적 오라는 그 업적, 증표 오라는 그 게임패스). ach = 이룬 업적 표, premium = 가진 게임패스 표
function Config.auraOwned(au: any, ach: any, premium: any): boolean
	if not au then
		return false
	end
	if au.pass then
		return premium ~= nil and premium[au.pass] == true
	end
	return ach ~= nil and ach[au.ach] == true
end

-- 3.49판: 보스 id → 그 보스가 서는 자리 (이야기의 길잡이)
Config.BOSS_AT = {}
for _, r in ipairs(Config.Regions) do
	if r.boss then
		Config.BOSS_AT[r.boss.id] = r.boss.at
	end
end
for _, isl in ipairs(Config.SKY.islands) do
	if isl.boss then
		Config.BOSS_AT[isl.boss.id] = isl.boss.at
	end
end
for _, z in ipairs(Config.HELL.zones or {}) do
	if z.boss then
		Config.BOSS_AT[z.boss.id] = z.boss.at
	end
end


------------------------------------------------------------------------
-- 3.99판: 이야기가 보스 위주라 졸병을 잡을 까닭이 적었고, 경지 장에 닿기 전에 경지가 먼저 올라 장이 0분 만에 지나갔다.
-- 새 땅마다 그 땅 졸병을 잡는 장을 끼운다 (장 이름으로 예전 기록을 옮기려고 6판 장 이름을 남긴다)
------------------------------------------------------------------------
do
	local v6 = {}
	for i, ch in ipairs(Config.Story) do
		v6[i] = ch.title
	end
	Config.STORY_TITLES_V6 = v6
	local function campAt(id: string): Vector3?
		local function look(camps: any): Vector3?
			for _, c in ipairs(camps or {}) do
				if c.enemy == id then
					return c.at
				end
			end
			return nil
		end
		for _, r in ipairs(Config.Regions) do
			local a = look(r.camps)
			if a then
				return a
			end
		end
		for _, isl in ipairs(Config.SKY.islands) do
			local a = look(isl.camps)
			if a then
				return a
			end
		end
		for _, z in ipairs(Config.HELL.zones or {}) do
			local a = look(z.camps)
			if a then
				return a
			end
		end
		return nil
	end
	local function rw(idx: number, k: number): any
		return { coins = math.floor(1500 * Config.coinScale(idx) * k), stats = math.floor(Config.killGain(Config.realmRefPower(idx)) * 6 * k) }
	end
	local ADD = {
		{ after = "설산의 빙마", title = "독안개 늪", id = "swampfang", n = 25, idx = 6, text = "남쪽 독안개 늪에 독수 자객들이 숨어들었다. 늪의 독기 속에서 오래 머물면 칼보다 숨이 먼저 막힌다. 숨을 아끼며 스물다섯을 쓰러뜨려라." },
		{ after = "생사의 경계", title = "화염산의 귀졸", id = "flameimp", n = 40, idx = 10, text = "화염산의 불길 속에서 귀졸들이 끝없이 기어 나온다. 하나하나는 약해도 무리를 이루면 산을 넘는다. 마흔을 꺼뜨려 길을 터라." },
		{ after = "다섯 번째 권법", title = "버섯 숲의 포자", id = "sporeimp", n = 40, idx = 13, text = "거균림의 포자 귀졸들이 숲 밖으로 번지고 있다. 새로 익힌 권법을 몸에 붙일 때다. 마흔을 쓰러뜨려라." },
		{ after = "반선", title = "북명의 칼바람", id = "snowblade", n = 50, idx = 14, text = "북명 빙원의 설원 자객들은 눈보라에 숨어 다가온다. 반선의 몸이라도 방심하면 등이 언다. 쉰을 쓰러뜨려라." },
		{ after = "하늘 밖의 하늘", title = "달빛 호수", id = "moonspirit", n = 50, idx = 16, text = "월광 호수의 정령들이 밤낮없이 물가를 떠돈다. 하늘 밖의 하늘에 섰다면 그 빛에 눈이 멀지 마라. 쉰을 흩어 버려라." },
		{ after = "혼원경", title = "유리 바다", id = "crystalspirit", n = 60, idx = 17, text = "다시 오른 혼원경이다. 유리해의 수정 정령은 깨질수록 날카로워진다. 예순을 부수고 손에 감을 되찾아라." },
		{ after = "황천 나루", title = "삼도천의 원귀", id = "wongwi", n = 60, idx = 19, text = "삼도천을 건너지 못한 원귀들이 산 자의 숨을 쫓는다. 지옥에서 버티려면 먼저 이 강가에 익숙해져야 한다. 예순을 달래 보내라." },
		{ after = "대라경", title = "독사지옥", id = "dokssagwi", n = 60, idx = 21, text = "독사지옥의 독사귀는 물리면 오래 아프다. 대라경의 몸으로도 독은 독이다. 예순을 쓰러뜨려 길을 내라." },
	}
	local batch: number? = nil
	local function addAll(list: { any })
		for _, a in ipairs(list) do
			local at = campAt(a.id)
			if at and Config.Enemies[a.id] then
				for i0, ch in ipairs(Config.Story) do
					-- 3.99.4판: before = 그 장 앞에 (경지를 올리는 동안 할 일이 되게)
					local i = a.before and (i0 - 1) or i0
					if ch.title == (a.before or a.after) then
						-- 3.99.4판: 졸병 장의 은자는 절반 (장이 늘어 은자가 많아졌다). 능력치는 그대로
						local r = rw(a.idx, 0.6)
						r.coins = math.floor(r.coins * 0.5)
						table.insert(Config.Story, i + 1, { title = a.title, text = a.text, goal = { kind = "kill", id = a.id, n = a.n, at = at }, reward = r, batch = batch })
						break
					end
				end
			end
		end
	end
	addAll(ADD)
	-- 3.99.2판: 7판 장 이름 (이 아래 장들이 끼기 전)
	local v7 = {}
	for i, ch in ipairs(Config.Story) do
		v7[i] = ch.title
	end
	Config.STORY_TITLES_V7 = v7
	-- 3.99.2판: 사냥터마다 그 땅에 머무는 무렵에 졸병 장 (한 땅을 오래 쓰게, 경지 장이 0분 만에 지나가지 않게)
	addAll({
		{ after = "산적의 그림자", title = "폭포의 쌍도", id = "assassin", n = 12, idx = 2, text = "비류 폭포 계곡에 쌍도를 쓰는 자객들이 숨어 있다. 물소리에 발소리가 묻히니 귀보다 눈을 믿어라. 열둘을 쓰러뜨려라." },
		{ after = "두 번째 사부", title = "흑호채의 창병", id = "spearman", n = 12, idx = 3, text = "흑호채 목책을 지키는 창병들이다. 창은 길고 너는 짧다. 찌르기를 흘리고 안으로 파고드는 법을 몸에 익혀라. 열둘을 쓰러뜨려라." },
		{ after = "흑호채", title = "황야의 마적", id = "marauder", n = 15, idx = 5, text = "흑호가 무너지자 그 졸개들이 붉은 황야로 흩어져 마적이 되었다. 무리 지어 달려드니 등을 내주지 마라. 열다섯을 쓰러뜨려라." },
		{ after = "초절정의 몸", title = "빙궁의 무사", id = "iceguard", n = 25, idx = 6, text = "북방 설산의 빙궁 무사들은 막기가 단단하다. 강타로 균형을 무너뜨린 뒤 쳐라. 스물다섯을 쓰러뜨려라." },
		{ after = "현경의 고요", title = "균열의 마물", id = "riftling", n = 30, idx = 8, text = "허공 균열 가장자리에서 작은 마물들이 쏟아진다. 균열이 넓어지기 전에 서른을 쓰러뜨려 밀어 넣어라." },
		{ after = "신화경에 들다", title = "벼랑의 야차", id = "riftyaksha", n = 30, idx = 11, text = "세상 끝 벼랑에 균열 야차들이 진을 쳤다. 발밑이 낭떠러지다. 밀려나지 않게 버티며 서른을 쓰러뜨려라." },
		{ after = "천인합일", title = "왕릉의 망령", id = "sandwraith", n = 30, idx = 12, text = "모래 왕릉의 망령들은 모래바람과 함께 흩어졌다 다시 모인다. 하나도 남기지 말고 서른을 흩어라." },
		{ after = "무극에 오르다", title = "운해의 성검객", id = "starblade", n = 30, idx = 13, text = "천외봉 운해의 성검객들은 별빛을 칼에 싣는다. 무극의 눈으로 칼끝을 읽어라. 서른을 쓰러뜨려라." },
		{ after = "깨어난 화염산", title = "불길 평원의 거한", id = "magmabrute", n = 30, idx = 13, text = "화염산 기슭의 용암 거한은 한 대가 무겁다. 맞받지 말고 흘린 뒤 쳐라. 서른을 쓰러뜨려라." },
		{ after = "등선", title = "단풍산의 검객", id = "mapleblade", n = 40, idx = 15, text = "단풍산의 검객들은 떨어지는 잎보다 빠르다. 등선의 몸이라면 따라잡을 수 있다. 마흔을 쓰러뜨려라." },
		{ after = "구름 위의 숲", title = "성운원의 성령", id = "starspirit", n = 40, idx = 16, text = "성운원의 성령들이 별자리를 흩뜨리고 있다. 하늘의 길이 어지러워지기 전에 마흔을 잠재워라." },
		{ after = "하늘의 섬들", title = "봉황대의 무사", id = "phoenixguard", n = 40, idx = 16, text = "봉황대의 무사들은 쓰러져도 불씨가 남는다. 끝까지 지켜보며 마흔을 쓰러뜨려라." },
		{ after = "두 번째 삶", title = "용척령의 무사", id = "dragonguard", n = 40, idx = 17, text = "다시 태어난 몸을 시험할 곳이다. 비룡령 용린 무사들의 비늘은 칼을 튕겨 낸다. 마흔을 쓰러뜨려라." },
		{ after = "무량경", title = "운룡대의 승려", id = "dragonmonk", n = 40, idx = 18, text = "운룡대의 승려들은 구름 이무기를 부린다. 염불이 끝나기 전에 마흔을 쓰러뜨려라." },
		{ after = "태허경", title = "비상문의 수호병", id = "skygate", n = 40, idx = 19, text = "하늘 문 앞을 지키는 수호병들이다. 문을 열려면 먼저 이들을 넘어야 한다. 마흔을 쓰러뜨려라." },
		{ after = "권왕", title = "도산지옥의 검귀", id = "dosangeom", n = 40, idx = 20, text = "칼로 된 산을 오르내리는 검귀들이다. 권왕이라 불린다고 칼날이 비켜 가지는 않는다. 마흔을 쓰러뜨려라." },
		{ after = "허무경", title = "한빙지옥의 빙귀", id = "binggwi", n = 40, idx = 22, text = "한빙지옥의 빙귀들은 숨결마저 얼린다. 허무경의 몸으로 마지막 지옥에 들어서기 전에 마흔을 깨뜨려라." },
	})
	-- 3.99.3판: 8판 장 이름 (천상 · 지옥 줄기의 장이 끼기 전)
	local v8 = {}
	for i, ch in ipairs(Config.Story) do
		v8[i] = ch.title
	end
	Config.STORY_TITLES_V8 = v8
	-- 3.99.3판: 천상 · 지옥 줄기에도 땅마다 졸병 장 (그 땅 보스 장 앞에. 졸병을 정리하고 주인을 만난다)
	addAll({
		{ after = "천상의 첫 사냥", title = "뇌정봉의 뇌령", id = "thunderimp", n = 40, idx = 14, text = "뇌정봉의 뇌령들은 번개를 머금고 떠다닌다. 봉우리의 주인을 만나기 전에 마흔을 흩어라." },
		{ after = "뇌정봉의 뇌제", title = "옥좌대의 천위병", id = "throneguard", n = 40, idx = 15, text = "옥좌대로 오르는 계단을 천위병들이 지킨다. 옥좌의 주인은 그 위에 있다. 마흔을 쓰러뜨려라." },
		{ after = "천존", title = "빙정궁의 수위", id = "frostguard", n = 40, idx = 16, text = "빙정궁의 수위들은 얼음 갑옷을 입었다. 강타로 금을 내고 연타로 부숴라. 마흔을 쓰러뜨려라." },
		{ after = "천존", title = "비천폭의 수문장", id = "fallsguard", n = 40, idx = 16, text = "비천폭 아래의 수문장들은 물보라 속에서 창을 내지른다. 젖은 바위에서 발을 놓치지 마라. 마흔을 쓰러뜨려라." },
		{ after = "봉황대의 무사", title = "청학봉의 위사", id = "craneguard", n = 40, idx = 16, text = "청학봉의 위사들은 학처럼 가볍게 내려앉는다. 내려앉는 순간을 노려라. 마흔을 쓰러뜨려라." },
		{ after = "봉황대의 무사", title = "운무 죽림의 검객", id = "jukgeom", n = 40, idx = 16, text = "안개 낀 대숲에서 검이 먼저 보이고 사람은 나중에 보인다. 마흔을 쓰러뜨려라." },
		{ after = "달빛 호수", title = "금운사의 무승", id = "goldmonk", n = 40, idx = 17, text = "금운사의 무승들은 맨손으로 바위를 쪼갠다. 같은 맨손이라면 물러설 까닭이 없다. 마흔을 쓰러뜨려라." },
		{ after = "유리 바다", title = "천뢰옥의 수문병", id = "prisonguard", n = 50, idx = 18, text = "하늘 감옥의 문을 지키는 수문병들이다. 갇힌 뇌성이 벽을 울린다. 쉰을 쓰러뜨려라." },
		{ after = "비상문의 수호병", title = "신선호의 신선", id = "immortalsage", n = 50, idx = 19, text = "신선호의 신선들은 싸움을 즐기지 않지만 길을 비켜 주지도 않는다. 쉰을 넘어서라." },
		{ after = "삼도천의 원귀", title = "화탕지옥의 옥졸", id = "okjol", n = 50, idx = 19, text = "끓는 솥을 지키는 옥졸들이다. 김에 눈이 가려도 발소리는 들린다. 쉰을 쓰러뜨려라." },
		{ after = "도산지옥의 검귀", title = "아귀도의 망령", id = "hungerwraith", n = 50, idx = 20, text = "아귀도의 굶주린 망령들은 산 자의 기운을 뜯어 먹는다. 내공을 단단히 여미고 쉰을 쓰러뜨려라." },
		{ after = "독사지옥", title = "염라전의 옥졸장", id = "okjoljang", n = 50, idx = 21, text = "염라전 앞뜰을 옥졸장들이 지킨다. 심판의 자리에 서려면 이들부터 넘어라. 쉰을 쓰러뜨려라." },
		{ after = "업경대 앞에서", title = "발설지옥의 설귀", id = "seolgwi", n = 50, idx = 21, text = "발설지옥의 설귀들은 말로 사람을 홀린다. 귀를 닫고 손을 써라. 쉰을 쓰러뜨려라." },
		{ after = "한빙지옥의 빙귀", title = "무간지옥의 수문장", id = "mugansu", n = 50, idx = 22, text = "끝없이 떨어지는 무간지옥의 문을 수문장들이 지킨다. 한 번 밀리면 바닥이 없다. 쉰을 쓰러뜨려라." },
		{ after = "지옥의 깊은 곳", title = "혈지옥의 혈귀", id = "hyeolgwi", n = 50, idx = 22, text = "피의 못에서 혈귀들이 기어오른다. 흡혈하는 권법이라도 이곳의 피는 독이다. 쉰을 쓰러뜨려라." },
		{ after = "지옥의 깊은 곳", title = "철환지옥의 철귀", id = "cheolgwi", n = 50, idx = 22, text = "쇠사슬을 끌고 다니는 철귀들이다. 사슬이 감기기 전에 끊어라. 쉰을 쓰러뜨려라." },
	})
	-- 3.99.4판: 환생 뒤 다시 오르는 긴 경지 구간 (혼원경 · 무량경 · 태허경 · 권왕 · 대라경 · 허무경) 에 할 일을 더한다.
	-- 그 무렵 실제로 머무는 땅의 다른 졸병들. 이 장들은 batch = 10 (9판 기록을 옮길 때 9판에 없던 장으로 친다)
	batch = 10
	addAll({
		{ after = "무극에 오르다", title = "석림의 정령", id = "karstsprite", n = 40, idx = 13, text = "석림의 돌기둥 사이로 정령들이 숨바꼭질하듯 오간다. 기둥을 등지고 싸워라. 마흔을 쓰러뜨려라." },
		{ after = "반선", title = "운무 차밭의 지기", id = "teaguard", n = 40, idx = 14, text = "운무 차밭을 지키는 지기들은 낯선 발소리에 예민하다. 찻잎을 밟지 말고 마흔을 쓰러뜨려라." },
		{ after = "등선", title = "황사 협곡의 창수", id = "lancer", n = 40, idx = 15, text = "황사 협곡의 창수들은 바람을 등지고 찌른다. 모래가 눈에 들어가기 전에 마흔을 쓰러뜨려라." },
		{ after = "혼원경", title = "유리해의 거수", id = "glassgolem", n = 40, idx = 17, text = "유리해의 거수는 맞을수록 금이 간다. 한곳만 노려라. 마흔을 부숴라." },
		{ after = "혼원경", title = "비룡령의 풍룡", id = "windwyrm", n = 40, idx = 17, text = "비룡령의 풍룡들이 골짜기를 휘감는다. 날갯짓에 휩쓸리지 마라. 마흔을 떨어뜨려라." },
		{ before = "무량경", title = "천뢰옥의 뇌옥사", id = "thunderjailer", n = 40, idx = 18, text = "뇌옥사들은 갇힌 번개를 채찍처럼 휘두른다. 채찍 끝을 흘리고 품으로 들어가라. 마흔을 쓰러뜨려라." },
		{ before = "무량경", title = "운룡대의 이무기", id = "cloudwyrm", n = 40, idx = 18, text = "용이 되지 못한 이무기들이 구름 속에서 몸부림친다. 마흔을 잠재워라." },
		{ before = "태허경", title = "삼도천의 아귀", id = "agwi", n = 40, idx = 19, text = "삼도천 강가의 아귀들은 끝없이 굶주려 있다. 내공을 뜯기지 말고 마흔을 쓰러뜨려라." },
		{ before = "태허경", title = "화탕지옥의 화마귀", id = "hwamagwi", n = 40, idx = 19, text = "끓는 솥 사이를 화마귀들이 날아다닌다. 불길이 옷에 닿기 전에 마흔을 꺼뜨려라." },
		{ before = "권왕", title = "도산지옥의 수문장", id = "swordwarden", n = 40, idx = 20, text = "칼의 산 입구를 지키는 수문장들이다. 권왕의 이름을 걸고 마흔을 넘어서라." },
		{ before = "권왕", title = "아귀도의 아귀군", id = "agwigun", n = 40, idx = 20, text = "아귀군은 무리 지어 몰려온다. 둘러싸이기 전에 한쪽부터 무너뜨려라. 마흔을 쓰러뜨려라." },
		{ before = "대라경", title = "독사지옥의 독충귀", id = "dokchunggwi", n = 40, idx = 21, text = "독충귀는 작지만 수가 많다. 독이 쌓이기 전에 마흔을 쓸어 버려라." },
		{ before = "대라경", title = "염라전의 저승 무사", id = "jeoseungmusa", n = 40, idx = 21, text = "염라전의 저승 무사들은 산 자를 데려가려 한다. 끌려가지 말고 마흔을 쓰러뜨려라." },
		{ before = "대라경", title = "발설지옥의 집게 옥졸", id = "jipgeseolkkun", n = 40, idx = 21, text = "집게를 든 옥졸들이 혀를 노린다. 입을 다물고 손으로 말해라. 마흔을 쓰러뜨려라." },
		{ after = "허무경", title = "혈지옥의 피 옥졸", id = "hyeolsu", n = 40, idx = 22, text = "피의 못을 지키는 옥졸들이다. 발밑이 미끄럽다. 마흔을 쓰러뜨려라." },
		{ after = "허무경", title = "한빙지옥의 얼음 옥졸", id = "bingok", n = 40, idx = 22, text = "얼음 옥졸들의 손이 닿으면 몸이 굳는다. 멈추지 말고 움직이며 마흔을 깨뜨려라." },
		{ after = "허무경", title = "무간지옥의 불꽃귀", id = "muganbul", n = 40, idx = 22, text = "무간지옥의 불꽃귀는 떨어지면서도 타오른다. 마흔을 꺼뜨려라." },
		{ after = "허무경", title = "철환지옥의 쇠고리 옥졸", id = "hwangsu", n = 40, idx = 22, text = "쇠고리를 던지는 옥졸들이다. 고리가 목에 걸리기 전에 마흔을 쓰러뜨려라." },
	})
	batch = nil
end
------------------------------------------------------------------------
-- 3.97판: 이야기 보상 은자가 너무 많았다 (권왕 장 1억 2500만, 태허경 2250만 … 그 경지 사냥 몇 시간 몫).
-- 한 장의 은자는 그 무렵 경지에서 졸병을 STORY_COIN.mins 분 사냥한 만큼까지. 다만 바로 다음 장에 은자가 들면
-- (권법 배우기 · 깨달음 · 각성 · 지옥 삯 · 신의 동굴) 그 값만큼은 남긴다
------------------------------------------------------------------------
Config.STORY_COIN = { mins = 12, perMin = 150 }
do
	local function needOf(ch: any): number
		local g = ch and ch.goal
		if not g then
			return 0
		end
		if g.kind == "learn" then
			if g.id == "sinsamjae" and Config.SINROAD then
				return Config.SINROAD.cost
			end
			if type(g.n) == "number" then
				return Config.LEARN_COST[g.n] or 0
			end
			return 0
		elseif g.kind == "enlight" then
			local b = Config.BREAKTHROUGH[g.n or 1]
			return b and b.coins or 0
		elseif g.kind == "awaken" then
			return Config.AWAKEN_STYLE.coins
		elseif g.kind == "bosses" and Config.HELL and Config.HELL.zones then
			-- 지옥 보스를 처음 잡으러 가는 장: 사신에게 낼 삯
			for _, id in ipairs(g.ids or {}) do
				local b = Config.Bosses[id]
				if b and Config.BOSS_AT and Config.BOSS_AT[id] and Config.inHell(Config.BOSS_AT[id]) then
					return Config.HELL.cost
				end
			end
		end
		return 0
	end
	local realm = 1
	local hellPaid = false
	for i, ch in ipairs(Config.Story) do
		local g = ch.goal
		if g.kind == "realm" and type(g.n) == "number" then
			realm = g.n
		elseif g.kind == "rebirth" then
			realm = math.max(realm, Config.REBIRTH.base)
		end
		local r = ch.reward
		if r and r.coins and r.coins > 0 then
			local cap = math.floor(Config.STORY_COIN.mins * Config.STORY_COIN.perMin * Config.coinScale(realm))
			local need = needOf(Config.Story[i + 1])
			if need == Config.HELL.cost then
				-- 지옥 삯은 한 번만
				if hellPaid then
					need = 0
				end
				hellPaid = true
			end
			r.coins = math.min(r.coins, math.max(cap, need))
		end
		-- 3.102.31판: 능력치는 그 경지 졸병 장 (rw k=2) 만큼은 준다. 경지 · 보스 장이 같은 무렵 졸병 장의 수백분의 일이던 것을 메운다
		-- 3.102.37판: 생사경 (10) 부터만. 초반 장까지 메우니 첫 장마다 180씩 들어와 30초 만에 특급을 넘었다
		if r and r.stats and r.stats > 0 and realm >= 10 then
			r.stats = math.max(r.stats, math.floor(Config.killGain(Config.realmRefPower(realm)) * 6 * 2))
		end
	end
end

------------------------------------------------------------------------
-- 3.99.3판: 이야기 세 줄기. 지상은 청운 장로, 천상은 천궁의 선관, 지옥은 황천 나루의 뱃사공이 따로 이끈다.
-- 줄기마다 따로 이어지고 따로 끝난다 (천상의 장은 천상에서, 지옥의 장은 지옥에서). Config.Story 는 지상 줄기,
-- Config.STORY_ALL 은 예전처럼 한 줄로 늘어놓은 차례 (8판까지의 기록을 옮길 때와 가상 플레이에 쓴다)
------------------------------------------------------------------------
do
	local all = Config.Story
	Config.STORY_ALL = all
	local function where(at: Vector3?): string
		if not at then
			return "ground"
		end
		if Config.inHell(at) then
			return "hell"
		end
		if Config.SKY and at.Y > Config.SKY.y - 300 then
			return "sky"
		end
		return "ground"
	end
	local function lineOf(ch: any): string
		local g = ch.goal
		if g.kind == "raid" then
			return "sky"
		elseif g.kind == "boss" then
			return where(Config.BOSS_AT[g.id] or g.at)
		elseif g.kind == "bosses" then
			local c = { ground = 0, sky = 0, hell = 0 }
			for _, id in ipairs(g.ids or {}) do
				local w = where(Config.BOSS_AT[id])
				c[w] += 1
			end
			if c.hell > 0 and c.hell >= c.sky and c.hell >= c.ground then
				return "hell"
			elseif c.sky > 0 and c.sky >= c.ground then
				return "sky"
			end
			return "ground"
		elseif g.kind == "kill" then
			return where(g.at)
		end
		return "ground"
	end
	local lines = { ground = {}, sky = {}, hell = {} }
	for i, ch in ipairs(all) do
		ch.allIdx = i
		ch.line = lineOf(ch)
		table.insert(lines[ch.line], ch)
	end
	table.insert(lines.sky, { title = "하늘의 끝", text = "천상의 섬들이 모두 너를 안다. 하늘에서 더 할 일은 네가 정하면 된다.", goal = { kind = "done" }, reward = {}, line = "sky" })
	table.insert(lines.hell, { title = "저승의 끝", text = "지옥의 왕들이 모두 고개를 숙였다. 살아서 이 강을 다시 건너는 자는 드물다.", goal = { kind = "done" }, reward = {}, line = "hell" })
	Config.StoryLines = lines
	Config.Story = lines.ground
	-- 3.102.32판: 보스 장 능력치는 그 줄기에서 바로 앞 졸병 장의 1.5배는 된다 (뇌제 · 천존 장이 앞뒤 졸병 장보다 적었다)
	for _, list in pairs(lines) do
		local prev = 0
		for _, ch in ipairs(list) do
			local r = ch.reward
			local k = ch.goal and ch.goal.kind
			if r and r.stats and r.stats > 0 then
				if k == "boss" or k == "bosses" or k == "raid" then
					r.stats = math.max(r.stats, math.floor(prev * 1.5))
				elseif k == "kill" then
					prev = r.stats
				end
			end
		end
	end
	-- 3.99.4판: 9판의 줄기별 장 이름 (batch 10 장이 끼기 전). 3.102.27판: 10판 (batch 11 장이 끼기 전)
	local function titlesBefore(batch: number): { [string]: { string } }
		local out = {}
		for k, list in pairs(lines) do
			local t = {}
			for _, ch in ipairs(list) do
				if (ch.batch or 0) < batch then
					table.insert(t, ch.title)
				end
			end
			out[k] = t
		end
		return out
	end
	Config.STORY_LINE_TITLES_V9 = titlesBefore(10)
	Config.STORY_LINE_TITLES_V10 = titlesBefore(11)
	Config.STORY_LINE_TITLES_V11 = titlesBefore(12)
	Config.STORY_LINE_TITLES_V12 = titlesBefore(13)
	-- 3.102.30판: 13판에는 "권왕의 권법" (세 번째 그림자 다음) · "극의 문턱" (태허경 다음) 이 있었다. 그 자리는 다음 장 이름으로 채워 옮긴다
	do
		local v13 = titlesBefore(14)
		local g = {}
		for i, t in ipairs(v13.ground) do
			table.insert(g, t)
			if t == "세 번째 그림자" or t == "태허경" then
				local nx = v13.ground[i + 1]
				if nx then
					table.insert(g, nx)
				end
			end
		end
		v13.ground = g
		Config.STORY_LINE_TITLES_V13 = v13
	end
	-- 3.102.38판: 14판 지상 줄기는 사부 장 셋이 "폭포의 쌍도" 뒤에 있었다. 그 셋에 있던 기록은 뒤로 돌아가지 않게
	-- (돌아가면 이미 한 들판 · 수련 · 산적 장을 다시 해야 한다) 다음 장 "손에 익히기" 로 옮긴다
	do
		local v14 = titlesBefore(15)
		local MOVED = { "사부를 찾아서", "사부의 시험", "첫 진짜 권법" }
		local g = {}
		for _, t in ipairs(v14.ground) do
			if not table.find(MOVED, t) then
				table.insert(g, t)
				if t == "폭포의 쌍도" then
					for _ = 1, #MOVED do
						table.insert(g, "손에 익히기")
					end
				end
			end
		end
		v14.ground = g
		Config.STORY_LINE_TITLES_V14 = v14
		-- 9 ~ 13판 목록도 지금 차례로 만들었으니 같은 자리로 되돌린다
		for v = 9, 13 do
			local old = Config["STORY_LINE_TITLES_V" .. v]
			if old and old.ground then
				local h = {}
				local anchor = table.find(old.ground, "폭포의 쌍도") and "폭포의 쌍도" or "산적의 그림자"
				for _, t in ipairs(old.ground) do
					if not table.find(MOVED, t) then
						table.insert(h, t)
						if t == anchor then
							for _ = 1, #MOVED do
								table.insert(h, "손에 익히기")
							end
						end
					end
				end
				old.ground = h
			end
		end
	end
	local town = Config.SKY and Config.SKY.islands[1]
	local naru = Config.HELL and Config.HELL.zones and Config.HELL.zones[1]
	Config.STORY_LINE_INFO = {
		ground = { who = "청운 장로", icon = "📜", order = 1 },
		sky = { who = "천궁 선관", icon = "☁", order = 2, at = town and (town.at + Vector3.new(24, 0.35, 24)) or nil }, -- 광장 가장자리 (길과 석등 사이)
		hell = { who = "나루의 뱃사공", icon = "🔥", order = 3, at = naru and (naru.at + Vector3.new(-24, 0.8, 24)) or nil }, -- 나루 광장 위
	}
	Config.STORY_LINE_ORDER = { "ground", "sky", "hell" }
	-- 업적 '강호를 걸어온 자' 는 지상 줄기의 마지막 장
	for _, a in ipairs(Config.ACHIEVEMENTS or {}) do
		if a.id == "stAll" then
			a.n = #lines.ground
		end
	end
end

------------------------------------------------------------------------
-- 3.99.8판: 숨은 사부의 부탁은 3 ~ 5단계 (신화 · 태초 3 · 지존 · 윤회 · 초월 4 · 극 · 권왕 5). 9 ~ 11단계는 너무 늘어졌다.
-- 마지막 단계 (돌아가기 · 바치기) 는 남기고, 앞 단계는 보스 → 찾기 · 차례 → 가기 → 쓰러뜨리기 → 나머지 차례로 남긴다 (원래 순서는 그대로)
------------------------------------------------------------------------
do
	local TARGET = { ["신화"] = 3, ["태초"] = 3, ["지존"] = 4, ["윤회"] = 4, ["초월"] = 4, ["극"] = 5, ["권왕"] = 5 }
	local PRI = { boss = 1, find = 2, order = 2, visit = 3, kill = 4 }
	for sid, q in pairs(Config.MINIQUEST or {}) do
		local st = Config.STYLE_BY_ID[sid]
		local want = st and TARGET[st.grade]
		q.v2len = #q.steps -- 예전 기록 옮기기용 (3.74 판 단계 수)
		q.v3len = q.v3len or #q.steps
		if want and #q.steps > want then
			local last = q.steps[#q.steps]
			local idx = {}
			for i = 1, #q.steps - 1 do
				table.insert(idx, i)
			end
			table.sort(idx, function(x, y)
				local px, py = PRI[q.steps[x].kind] or 5, PRI[q.steps[y].kind] or 5
				if px ~= py then
					return px < py
				end
				return x < y
			end)
			local keep = {}
			for k = 1, want - 1 do
				keep[idx[k]] = true
			end
			local out = {}
			for i = 1, #q.steps - 1 do
				if keep[i] then
					table.insert(out, q.steps[i])
				end
			end
			table.insert(out, last)
			q.steps = out
		end
	end
end
------------------------------------------------------------------------
-- 3.99.6판: 천상 · 지옥 보스는 몸을 두 배로 (많아야 8). 맞는 판정은 몸 크기만큼 넉넉해진다 (Combat.bodyPad)
------------------------------------------------------------------------
do
	local done = {}
	local function grow(def: any)
		if def and not done[def] then
			done[def] = true
			def.scale = math.min(8, (def.scale or 1.5) * 2)
		end
	end
	for bid, at in pairs(Config.BOSS_AT or {}) do
		if Config.inHell(at) or (Config.SKY and at.Y > Config.SKY.y - 300) then
			grow(Config.Bosses[bid])
		end
	end
	for _, def in pairs(Config.Bosses) do
		if def.hiddenBoss and (def.hbLayer == "sky" or def.hbLayer == "hell") then
			grow(def)
		end
	end
	-- 3.99.33판: 이승 (땅) 의 보스도 1.4배 크게 (천상 · 지옥 보스는 이미 두 배)
	for _, def in pairs(Config.Bosses) do
		if not done[def] then
			done[def] = true
			def.scale = math.min(7, (def.scale or 1.5) * 1.4)
		end
	end
end

------------------------------------------------------------------------
-- 3.99.11판: 연타의 첫 타가 늦게 나가는 동작 (금강추 · 지진각 · 여동빈 … 0.3초 넘게 뜸을 들였다) 은 첫 타를 0.24초로 당기고
-- 그만큼 동작을 줄인다 (자세는 첫 타에 맞춰 그려지므로 그대로 어울린다)
------------------------------------------------------------------------
do
	local CAP = 0.24
	local seen = {}
	local function fix(mv: any)
		if type(mv) ~= "table" or seen[mv] or type(mv.hits) ~= "table" or #mv.hits == 0 or not mv.dur then
			return
		end
		seen[mv] = true
		local first, last = math.huge, 0
		for _, h in ipairs(mv.hits) do
			first = math.min(first, h.t or 0)
			last = math.max(last, h.t or 0)
		end
		if first > CAP then
			local shift = first - CAP
			for _, h in ipairs(mv.hits) do
				h.t = (h.t or 0) - shift
			end
			mv.dur = math.max(last - shift + 0.18, mv.dur - shift)
		end
	end
	for _, st in ipairs(Config.Styles) do
		for _, mv in ipairs(st.combo or {}) do
			fix(mv)
		end
		if type(st.awakenFinisher) == "table" then
			fix(st.awakenFinisher)
		end
	end
end

------------------------------------------------------------------------
-- 3.99.15판: 진 권법의 환생 조건은 원래 권법의 등급으로. 상급 권법에서 깨는 것은 환생 없이, 전설 이상에서 깨는 것은 한 번 환생한 뒤
------------------------------------------------------------------------
do
	for _, st in ipairs(Config.Styles) do
		local base = st.awakenOf and Config.STYLE_BY_ID[st.awakenOf]
		if base then
			if base.grade == "상급" then
				st.rebirthReq = nil
			else
				st.rebirthReq = 1
				if type(st.unlockHint) == "string" and not string.find(st.unlockHint, "환생", 1, true) then
					st.unlockHint = string.gsub(st.unlockHint, "두 번 깨달은 뒤, ", "두 번 깨달은 뒤, 한 번 환생한 몸으로 ", 1)
				end
			end
		end
	end
end

------------------------------------------------------------------------
-- 3.99.23판 권법 제작소: 재료를 녹여 새 권법을 벼린다 (신화 · 권왕 · 신 하나씩)
--   기술은 모두 새것: 장치 forgeSeq (때와 자리를 정한 타격의 연쇄 + 연출 이름 vfx, 화면 쪽은 ForgeFx.lua)
--   palette = 연출 빛깔 셋 (step.col 이 고른다)
------------------------------------------------------------------------
do
	local function seq(steps: { any }): any
		return { kind = "forgeSeq", steps = steps }
	end
	local function add(st: any)
		st.keepGrade = true
		st.hidden = true
		st.forge = true
		st.rank = OLD_RANK[st.grade] or 1
		table.insert(Config.Styles, st)
		st.index = #Config.Styles
		Config.STYLE_BY_ID[st.id] = st
	end

	-- 🌀 삼원혼천권 [신화]: 불 · 물 · 벼락이 차례로 돈다
	add({
		id = "samwon", name = "삼원혼천권", hanja = "三元混天拳", icon = "🌀", grade = "신화", fx = "fire",
		color = Color3.fromRGB(255, 120, 60), color2 = Color3.fromRGB(130, 220, 255),
		palette = { Color3.fromRGB(255, 120, 50), Color3.fromRGB(90, 200, 255), Color3.fromRGB(190, 140, 255) },
		desc = "불과 물과 벼락, 서로 먹고 먹히는 세 기운을 한 화로에서 녹여 벼린 권법. 불로 태우고, 물로 띄우고, 벼락으로 끝낸다. 세 기운이 한 바퀴 돌 때마다 김이 되어 터진다.",
		gimmick = "업화: 맞힌 적이 4초 동안 불탄다. 기술은 모두 불 → 물 → 벼락의 순서로 터지고, 오의는 세 기운이 한데 모여 한 번에 터진다",
		unlockHint = "⚒ 청운 마을 남서쪽 권법 제작소에서 재료를 녹여 벼린다 (한 번 환생한 몸으로)",
		deflect = 0.24, speed = 1.08, stance = "stance_fire",
		burn = { dmg = 7, dur = 4, every = 0.5 },
		combo = {
			{ id = "sw1", name = "화장", pose = "palm_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
			{ id = "sw2", name = "수장", pose = "wave_palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
			{ id = "sw3", name = "뇌퇴", pose = "knee_strike", dur = 0.4, lunge = 2, hits = { hit(0.16, 5, 5.5, 10, 10, 0.4, 10, 10, true), hit(0.28, 5, 5.5, 8, 8, 0.3, 12) } },
			{ id = "sw4", name = "삼원권", pose = "tidal_punch", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 5.5, 24, 28, 0.6, 38) } },
		},
		heavy = { id = "swH", name = "증기폭추", pose = "thunder_hammer", dur = 0.7, lunge = 2, hits = { hit(0.34, 7, 7.5, 34, 46, 0.85, 46, 10, true) } },
		finisher = { id = "swF", name = "삼원승천", pose = "uppercut", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "swE", name = "삼원탄", desc = "불길을 한 줄로 내뻗는다. 줄 끝에서 물이 터져 적을 띄우고, 뜬 자리에 벼락이 떨어진다", pose = "push_palm", dur = 0.7, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.15, shape = "line", at = "self", length = 26, width = 5, vfx = "fireLine", col = 1, hit = hit(0, 0, 0, 18, 18, 0.4, 14) },
					{ t = 0.4, shape = "circle", at = "front", dist = 26, radius = 8, vfx = "waterBurst", col = 2, hit = hit(0, 0, 0, 14, 14, 0.4, 6, 16) },
					{ t = 0.62, shape = "circle", at = "front", dist = 26, radius = 7, vfx = "thunder", col = 3, hit = hit(0, 0, 0, 18, 20, 0.5, 10) },
				}) },
			R = { id = "swR", name = "수화뇌진", desc = "발밑에서 불이 터지고, 물결이 고리로 퍼져 적을 띄운 뒤, 가까운 적 넷에게 벼락이 하나씩 떨어진다", pose = "water_spiral", dur = 1.0, cd = 11, chi = 25,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 11, vfx = "fireBurst", col = 1, hit = hit(0, 0, 0, 20, 22, 0.5, 20) },
					{ t = 0.6, shape = "ring", at = "self", inner = 7, radius = 18, vfx = "waterRing", col = 2, hit = hit(0, 0, 0, 16, 18, 0.4, 10, 14) },
					{ t = 0.9, at = "each", n = 4, range = 22, radius = 5, vfx = "thunder", col = 3, hit = hit(0, 0, 0, 18, 20, 0.5, 8) },
				}) },
			G = { id = "swG", name = "삼원개벽", desc = "가까운 적 여섯의 발밑에서 불기둥이, 이어서 물기둥이 솟고, 하늘에서 벼락이 꽂힌다. 마지막에 세 기운이 내 둘레로 모여 김의 폭풍으로 터진다", pose = "ult_star", dur = 2.2, cd = 30, chi = 100, armor = true,
				mech = seq({
					{ t = 0.4, at = "each", n = 6, range = 30, radius = 6, vfx = "firePillar", col = 1, hit = hit(0, 0, 0, 30, 30, 0.6, 6, 20) },
					{ t = 0.9, at = "each", n = 6, range = 30, radius = 6, vfx = "waterSpout", col = 2, hit = hit(0, 0, 0, 30, 30, 0.6, 6, 24) },
					{ t = 1.4, at = "each", n = 6, range = 30, radius = 6, vfx = "thunder", col = 3, hit = hit(0, 0, 0, 30, 34, 0.7, 10) },
					{ t = 1.9, shape = "circle", at = "self", radius = 20, vfx = "triad", big = true, hit = hit(0, 0, 0, 110, 130, 1.3, 50, 20) },
				}) },
		},
	})

	-- 🐲 구룡패천권 [권왕]: 발톱 · 용의 몸 · 내리꽂는 아홉 용
	add({
		id = "guryong", name = "구룡패천권", hanja = "九龍覇天拳", icon = "🐲", grade = "권왕", fx = "dragon",
		color = Color3.fromRGB(255, 200, 70), color2 = Color3.fromRGB(255, 90, 60),
		palette = { Color3.fromRGB(255, 205, 80), Color3.fromRGB(255, 80, 50), Color3.fromRGB(255, 245, 200) },
		desc = "패왕의 주먹에 아홉 용을 깃들인 권법. 발톱으로 찢고, 용의 몸으로 꿰뚫고, 하늘을 돌던 용들이 차례로 내리꽂힌다.",
		gimmick = "용린: 공격의 10%를 비늘로 흘려 비켜 간다. 기술마다 용이 나타나 싸운다. 초 오의(X)가 있다",
		unlockHint = "⚒ 청운 마을 남서쪽 권법 제작소에서 재료를 녹여 벼린다 (세 번 환생한 몸으로)",
		deflect = 0.3, stance = "stance_overlord", dodgeChance = 0.1,
		combo = {
			{ id = "gy1", name = "용조", pose = "dragon_claw_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
			{ id = "gy2", name = "역린", pose = "king_jab_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 5, 9, 14, 0.35, 8) } },
			{ id = "gy3", name = "승룡", pose = "uppercut", dur = 0.44, lunge = 2, hits = { hit(0.2, 6, 5, 13, 24, 0.5, 10, 26) } },
			{ id = "gy4", name = "용미격", pose = "dragon_wave", dur = 0.5, lunge = 3, hits = { hit(0.24, 7, 7, 18, 34, 0.7, 36, nil, true) } },
		},
		heavy = { id = "gyH", name = "항룡격", pose = "dragon_cannon", dur = 0.62, lunge = 3, hits = { hit(0.3, 10, 6, 25, 48, 0.8, 60) } },
		finisher = { id = "gyF", name = "구룡승천", pose = "dragon_rise", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "gyE", name = "용조삼격", desc = "세 걸음 파고들며 금빛 발톱으로 두 번 찢고, 마지막 걸음에 용의 아가리처럼 물어 터뜨린다", pose = "dragon_claw_r", dur = 0.85, cd = 7, chi = 20,
				mech = seq({
					{ t = 0.1, dash = 8, shape = "cone", at = "self", length = 11, angle = 110, vfx = "claw", col = 1, hit = hit(0, 0, 0, 28, 50, 0.5, 10) },
					{ t = 0.35, dash = 8, shape = "cone", at = "self", length = 11, angle = 110, vfx = "claw", col = 2, hit = hit(0, 0, 0, 28, 50, 0.5, 10) },
					{ t = 0.62, dash = 6, shape = "circle", at = "front", dist = 4, radius = 8, vfx = "jaw", col = 1, hit = hit(0, 0, 0, 40, 70, 0.8, 30, 16) },
				}) },
			R = { id = "gyR", name = "황룡출해", desc = "장력이 금빛 용이 되어 앞으로 40칸을 헤엄쳐 나가며 닿는 적을 모두 휩쓸고, 끝에서 똬리를 틀며 터진다", pose = "push_palm", dur = 1.0, cd = 10, chi = 25,
				mech = seq({
					{ t = 0.4, shape = "line", at = "self", length = 40, width = 8, vfx = "serpent", col = 1, hit = hit(0, 0, 0, 50, 80, 0.8, 40, 8) },
					{ t = 0.85, shape = "circle", at = "front", dist = 40, radius = 12, vfx = "coil", col = 2, hit = hit(0, 0, 0, 40, 70, 0.9, 20, 22) },
				}) },
			G = { id = "gyG", name = "구룡천강", desc = "하늘에 금룡 아홉이 돈다. 용이 하나씩 가까운 적에게 내리꽂히고, 마지막에 내 둘레에 금빛 용왕관이 솟으며 땅이 무너진다", pose = "point_sky", dur = 2.2, cd = 30, chi = 100, armor = true,
				mech = seq({
					{ t = 0.5, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 1, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 0.62, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 2, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 0.74, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 1, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 0.86, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 2, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 0.98, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 1, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 1.1, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 2, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 1.22, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 1, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 1.34, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 2, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 1.46, at = "target", range = 34, shape = "circle", radius = 7, vfx = "dragonDive", col = 1, hit = hit(0, 0, 0, 14, 30, 0.4, 10, 10) },
					{ t = 1.9, shape = "circle", at = "self", radius = 20, vfx = "crown", big = true, hit = hit(0, 0, 0, 120, 300, 1.5, 70, 20) },
				}) },
			X = { id = "gyX", name = "구룡멸세", desc = "초 오의 (그동안 무적). 산만 한 황금 용왕이 하늘에 나타나 둘레를 두 바퀴 휘감아 돈다. 돌면서 아래로 금빛 숨을 세 번 뿜어 적 여덟을 태우고, 마지막에 한가운데로 내리꽂혀 하늘까지 닿는 금빛 불기둥이 솟는다", pose = "point_sky", dur = 3.6, cd = 50, chi = 140, armor = true,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.3, shape = "circle", at = "self", radius = 30, life = 2.4, vfx = "goldDragonCircle" },
					{ t = 0.9, at = "each", n = 8, range = 36, radius = 8, vfx = "dragonBreath", hit = hit(0, 0, 0, 90, 140, 0.6, 10, 8) },
					{ t = 1.5, at = "each", n = 8, range = 36, radius = 8, vfx = "dragonBreath", hit = hit(0, 0, 0, 90, 140, 0.6, 10, 8) },
					{ t = 2.1, at = "each", n = 8, range = 36, radius = 8, vfx = "dragonBreath", hit = hit(0, 0, 0, 90, 140, 0.6, 10, 8) },
					{ t = 3.0, shape = "circle", at = "self", radius = 30, vfx = "dragonPillar", big = true, hit = hit(0, 0, 0, 240, 460, 1.8, 80, 30) },
				} } },
		},
	})

	-- 🌌 혼돈개천권 [신]: 무극신권의 끝. 흑과 백이 나뉘기 전의 혼돈, 먹으로 빚은 천마
	add({
		id = "hondon", name = "혼돈개천권", hanja = "混沌開天拳", icon = "🌌", grade = "신", fx = "void",
		color = Color3.fromRGB(235, 235, 245), color2 = Color3.fromRGB(255, 214, 120),
		palette = { Color3.fromRGB(16, 16, 20), Color3.fromRGB(248, 248, 252), Color3.fromRGB(255, 210, 110) },
		desc = "무극신권이 끝에 닿은 자리. 하늘과 땅이 나뉘기 전, 먹이 쉬지 않고 엉키던 혼돈을 주먹에 담았다. 손이 닿는 곳마다 먹 줄기가 휘몰아쳐 감기고, 엉킨 먹이 천마가 되고 용이 된다.",
		gimmick = "혼돈체: 막기와 흘리기가 가장 단단하고 (균형 ×1.5), 모든 기술 대기 20% 짧음. 맞힐 때마다 먹이 튄다. R은 엉킨 먹 줄기로 그린 천마를 타고 내달린다 (그동안 무적). 초 오의(X)가 있다",
		unlockHint = "🖌 마을 단로로는 벼려지지 않는다. 먹물이 땅 밑으로 스며드는 곳을 찾아 재료를 녹여라 (무극신권을 익히고 일곱 번 환생한 몸으로)",
		deflect = 0.34, postureMult = 1.5, speed = 1.2, cdMult = 0.8, dashCd = 0.55, stance = "stance_mugeuk",
		combo = {
			{ id = "hd1", name = "혼원수", pose = "void_palm_r", dur = 0.32, lunge = 4, hits = { hit(0.14, 6, 5, 34, 24, 0.4, 14, nil, true) } },
			{ id = "hd2", name = "역혼수", pose = "void_palm_l", dur = 0.34, lunge = 4, hits = { hit(0.15, 7, 6, 34, 26, 0.5, 18, nil, true) } },
			{ id = "hd3", name = "혼돈환", pose = "void_circle", dur = 0.44, lunge = 2, hits = { hit(0.2, 6, 7, 46, 34, 0.6, 22, 12, true), hit(0.32, 6, 7, 30, 20, 0.4, 14, nil, true) } },
			{ id = "hd4", name = "귀원장", pose = "void_push", dur = 0.5, lunge = 2, hits = { hit(0.26, 8, 9, 78, 70, 0.8, 40, 12, true) } },
		},
		heavy = { id = "hdH", name = "개천장", pose = "void_sink", dur = 0.62, lunge = 6, hits = { hit(0.3, 10, 9, 130, 140, 1.1, 70, 10, true) } },
		finisher = { id = "hdF", name = "혼돈승천", pose = "void_push", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			-- 3.99.38판 새로: 먹 줄기가 엉키고 감기고 터지는 기술 넷
			E = { id = "hdE", name = "묵사박", desc = "손끝에서 먹 줄기 일곱이 휘몰아치며 앞으로 30칸을 가른다. 가까운 적 셋에게 먹이 엉켜 감겼다가 한꺼번에 터진다", pose = "void_point", dur = 0.8, cd = 7, chi = 22,
				mech = seq({
					{ t = 0.12, shape = "line", at = "self", length = 30, width = 7, vfx = "inkLash", hit = hit(0, 0, 0, 80, 70, 0.7, 10) },
					{ t = 0.5, at = "each", n = 3, range = 26, radius = 6, vfx = "inkBind", hit = hit(0, 0, 0, 90, 90, 0.9, 30, 12) },
				}) },
			R = { id = "hdR", name = "묵마천행", desc = "먹 줄기가 쉬지 않고 엉키며 그려 내는 천마를 타고 세 번 박차 30칸을 내달린다 (그동안 무적). 발굽마다 먹이 튀어 적을 베고, 앞발을 들어 내리찍으면 먹이 사방으로 터진다. 그 뒤로도 10초 동안 먹 말을 탄 채 두 배 빠르게 내달리며 둘레를 친다", pose = "void_sink", dur = 1.3, cd = 9, chi = 26,
				mech = { kind = "forgeSeq", iframes = true, afterRide = { dur = 10, every = 0.4, radius = 9, walk = 2, hit = hit(0, 0, 0, 10, 12, 0.25, 10, 4) }, steps = {
					{ t = 0.05, shape = "circle", at = "self", radius = 1, life = 11.3, vfx = "inkSteed" },
					{ t = 0.25, dash = 10, shape = "circle", at = "self", radius = 7, vfx = "inkHoof", hit = hit(0, 0, 0, 36, 40, 0.5, 20, 8) },
					{ t = 0.5, dash = 10, shape = "circle", at = "self", radius = 7, vfx = "inkHoof", hit = hit(0, 0, 0, 36, 40, 0.5, 20, 8) },
					{ t = 0.75, dash = 10, shape = "circle", at = "self", radius = 7, vfx = "inkHoof", hit = hit(0, 0, 0, 36, 40, 0.5, 20, 8) },
					{ t = 1.05, shape = "circle", at = "self", radius = 16, vfx = "inkRear", hit = hit(0, 0, 0, 80, 90, 1.0, 40, 16) },
				} } },
			G = { id = "hdG", name = "혼돈묵해", desc = "발밑에서 먹이 엉키며 둘레 32칸에 바다처럼 번진다. 먹 촉수가 세 번 솟아 적을 가운데로 감아 들이고, 마지막에 모든 먹이 한 점으로 모였다가 금빛으로 터진다", pose = "ult_taiji", dur = 2.4, cd = 28, chi = 100, armor = true,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 32, pull = 40, life = 2.1, vfx = "inkSea", hit = hit(0, 0, 0, 30, 40, 0.5, 0) },
					{ t = 0.8, shape = "circle", at = "self", radius = 30, pull = 30, vfx = "inkTendrils", hit = hit(0, 0, 0, 40, 40, 0.5, 0) },
					{ t = 1.2, shape = "circle", at = "self", radius = 30, pull = 30, vfx = "inkTendrils", hit = hit(0, 0, 0, 40, 40, 0.5, 0) },
					{ t = 1.6, shape = "circle", at = "self", radius = 30, pull = 30, vfx = "inkTendrils", hit = hit(0, 0, 0, 40, 40, 0.5, 0) },
					{ t = 2.1, shape = "circle", at = "self", radius = 34, vfx = "inkCore", big = true, hit = hit(0, 0, 0, 270, 300, 1.6, 60, 30) },
				}) },
			X = { id = "hdX", name = "천지미분", desc = "초 오의 (그동안 무적). 하늘의 먹이 한데 엉켜 산만 한 천마가 되고, 그 등에 올라타 내달린다. 먹의 용이 네 번 적 여덟에게 내리꽂히고, 하늘에서 먹의 회오리가 내려와 적을 빨아들인 뒤, 하늘만 한 붓이 세상을 두 획으로 가른다 (둘레 46칸). 그 뒤로도 10초 동안 거대한 먹 말을 탄 채 내달리며 둘레를 짓밟는다", pose = "ult_star", dur = 3.6, cd = 55, chi = 150, armor = true,
				mech = { kind = "forgeSeq", iframes = true, ride = { hip = 22.5, from = 0.1, dur = 12.9 }, afterRide = { dur = 10, every = 0.4, radius = 16, walk = 2.2, vfx = "inkRear", hit = hit(0, 0, 0, 18, 20, 0.3, 14, 6) }, steps = {
					{ t = 0.05, shape = "circle", at = "self", radius = 46, life = 3.3, vfx = "inkHeaven" },
					{ t = 0.1, shape = "circle", at = "self", radius = 1, life = 12.9, big = true, ride = true, form = true, vfx = "inkSteed" },
					{ t = 0.5, dash = 10, at = "each", n = 8, range = 32, radius = 7, vfx = "inkDragonDive", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 10) },
					{ t = 1.0, dash = 10, at = "each", n = 8, range = 32, radius = 7, vfx = "inkDragonDive", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 10) },
					{ t = 1.5, dash = 10, at = "each", n = 8, range = 32, radius = 7, vfx = "inkDragonDive", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 10) },
					{ t = 2.0, dash = 10, at = "each", n = 8, range = 32, radius = 7, vfx = "inkDragonDive", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 10) },
					{ t = 2.5, shape = "circle", at = "self", radius = 46, pull = 50, life = 0.7, vfx = "inkFunnel", hit = hit(0, 0, 0, 40, 60, 0.6, 0) },
					{ t = 3.2, shape = "circle", at = "self", radius = 46, vfx = "inkCleave", big = true, hit = hit(0, 0, 0, 430, 480, 1.8, 80, 30) },
				} } },
		},
	})
end

------------------------------------------------------------------------
-- 3.99.31판 무공 비급 해독: 보스가 떨어뜨린 찢어진 비급을 다 모아 맞추면 숨은 권법 하나 (셋: 전설 · 태초 · 윤회)
------------------------------------------------------------------------
do
	local function seq(steps: { any }): any
		return { kind = "forgeSeq", steps = steps }
	end
	local function add(st: any)
		st.keepGrade = true
		st.hidden = true
		st.rank = OLD_RANK[st.grade] or 1
		table.insert(Config.Styles, st)
		st.index = #Config.Styles
		Config.STYLE_BY_ID[st.id] = st
	end

	-- 🕸 천잠사수 [전설] (3.99.41판 새로: 예전 잔월검장은 일월신권과 겹쳤다): 하늘누에의 실로 묶고 베고 그물을 친다
	add({
		id = "janwol", name = "천잠사수", hanja = "天蠶絲手", icon = "🕸", grade = "전설", fx = "mist",
		color = Color3.fromRGB(225, 235, 255), color2 = Color3.fromRGB(255, 225, 160),
		palette = { Color3.fromRGB(235, 242, 255), Color3.fromRGB(255, 225, 160), Color3.fromRGB(150, 170, 220) },
		desc = "하늘누에가 뽑은 실을 손끝에 감아 쓰는 무공. 보이지 않을 만큼 가는 실이 적을 묶고, 당기면 벤다. 끝에는 하늘과 땅을 잇는 그물이 된다.",
		gimmick = "천잠사: 맞힐 때마다 손끝의 실이 채찍처럼 휘감긴다. 몸이 가볍고 빠르다",
		unlockHint = "찢어진 비급 「천잠비급」 네 장을 모아 해독한다 (흑호 · 혈랑 · 빙마가 떨어뜨린다)",
		deflect = 0.22, speed = 1.12, stance = "stance_sunmoon",
		combo = {
			{ id = "jw1", name = "섬사", pose = "palm_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 7, 4.5, 8, 8, 0.3, 8) } },
			{ id = "jw2", name = "회사", pose = "moon_palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 7, 4.5, 8, 8, 0.3, 8) } },
			{ id = "jw3", name = "선사각", pose = "crescent_kick", dur = 0.42, lunge = 2, hits = { hit(0.15, 6, 6, 7, 7, 0.3, 8, 8, true), hit(0.28, 6, 6, 8, 8, 0.35, 10, 10, true) } },
			{ id = "jw4", name = "견사", pose = "push_palm", dur = 0.5, lunge = 3, hits = { hit(0.24, 9, 7, 13, 16, 0.5, 30, nil, true) } },
		},
		heavy = { id = "jwH", name = "단사일섬", pose = "moon_throw", dur = 0.6, lunge = 2, hits = { hit(0.28, 13, 5, 22, 26, 0.6, 34) } },
		finisher = { id = "jwF", name = "천잠승천", pose = "crescent_kick", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "jwE", name = "천잠사", desc = "손끝에서 실 여섯 가닥이 앞으로 24칸 뻗어 지나는 적을 벤다. 가까운 적 셋에게 실이 감겼다가 당겨지며 다시 벤다", pose = "push_palm", dur = 0.6, cd = 7, chi = 18,
				mech = seq({
					{ t = 0.12, shape = "line", at = "self", length = 24, width = 5, vfx = "silkShot", hit = hit(0, 0, 0, 16, 14, 0.4, 6) },
					{ t = 0.45, at = "each", n = 3, range = 24, radius = 5, vfx = "silkBind", hit = hit(0, 0, 0, 18, 16, 0.5, 8, 6) },
				}) },
			R = { id = "jwR", name = "사망진", desc = "발밑에 실로 거미줄을 친다. 그물이 둘레의 적을 끌어당겨 붙잡고, 실이 한꺼번에 조여들며 끊어질 때 적을 베어 띄운다", pose = "moon_palm_l", dur = 0.75, cd = 10, chi = 22,
				mech = seq({
					{ t = 0.2, shape = "circle", at = "self", radius = 13, pull = 22, life = 0.5, vfx = "silkWeb", hit = hit(0, 0, 0, 20, 18, 0.6, 0) },
					{ t = 0.6, shape = "ring", at = "self", inner = 3, radius = 14, vfx = "silkSnap", hit = hit(0, 0, 0, 24, 22, 0.5, 14, 10) },
				}) },
			G = { id = "jwG", name = "천라지망", desc = "실이 하늘과 땅을 이어 둘레 22칸에 거대한 그물 지붕을 짠다. 그물 안의 적 여섯을 실이 세 번 가로질러 베고, 마지막에 그물 전체가 한 점으로 조여들어 터진다", pose = "point_sky", dur = 2.1, cd = 30, chi = 100, armor = true,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 22, pull = 28, life = 1.6, vfx = "silkDome", hit = hit(0, 0, 0, 14, 14, 0.4, 0) },
					{ t = 0.7, at = "each", n = 6, range = 24, radius = 6, vfx = "silkCut", hit = hit(0, 0, 0, 16, 16, 0.4, 6, 6) },
					{ t = 1.0, at = "each", n = 6, range = 24, radius = 6, vfx = "silkCut", hit = hit(0, 0, 0, 16, 16, 0.4, 6, 6) },
					{ t = 1.3, at = "each", n = 6, range = 24, radius = 6, vfx = "silkCut", hit = hit(0, 0, 0, 16, 16, 0.4, 6, 6) },
					{ t = 1.8, shape = "circle", at = "self", radius = 18, vfx = "silkCollapse", big = true, hit = hit(0, 0, 0, 60, 70, 1.0, 40, 16) },
				}) },
		},
	})

	-- 🐍 만독천수 [태초] (3.99.41판 새로: 예전 뇌운비보는 벽력신권과 겹쳤다): 만 가지 독을 다루는 손. 독사 · 독안개 · 독꽃
	add({
		id = "noeun", name = "만독천수", hanja = "萬毒天手", icon = "🐍", grade = "태초", fx = "void",
		color = Color3.fromRGB(150, 255, 90), color2 = Color3.fromRGB(180, 90, 255),
		palette = { Color3.fromRGB(150, 255, 90), Color3.fromRGB(180, 90, 255), Color3.fromRGB(30, 20, 40) },
		desc = "만 가지 독을 손에 품은 사파의 절학. 손끝에서 독사가 튀어나와 물고, 독안개가 숨을 막고, 끝에는 땅에서 거대한 독꽃이 피어 터진다.",
		gimmick = "만독: 네 번 맞힐 때마다 상대 자리에 독안개가 터진다. 기술마다 독사 · 독안개 · 독꽃이 나타난다",
		unlockHint = "찢어진 비급 「만독비급」 네 장을 모아 해독한다 (혈마 · 천마 · 뇌제가 떨어뜨린다)",
		deflect = 0.24, speed = 1.08, stance = "stance_wood",
		pulse = { every = 4, kind = "venomCloud", radius = 9, delay = 0.2, name = "독안개", dmg = 26, posture = 24, stun = 0.6, kb = 4, up = 0 },
		combo = {
			{ id = "nu1", name = "독조", pose = "blood_claw_r", dur = 0.32, lunge = 4, hits = { hit(0.13, 6, 5, 18, 15, 0.35, 10) } },
			{ id = "nu2", name = "사아장", pose = "palm_l", dur = 0.34, lunge = 3, hits = { hit(0.15, 6, 5, 18, 15, 0.35, 12) } },
			{ id = "nu3", name = "독무선", pose = "circle_palm", dur = 0.46, lunge = 2, hits = { hit(0.24, 0, 8, 20, 24, 0.5, 14, 10, true) } },
			{ id = "nu4", name = "만사출동", pose = "push_palm", dur = 0.48, lunge = 6, hits = { hit(0.22, 9, 6, 30, 34, 0.6, 38) } },
		},
		heavy = { id = "nuH", name = "독룡추", pose = "grav_hammer", dur = 0.72, lunge = 4, hits = { hit(0.36, 6, 9, 50, 76, 1.0, 40, 12, true) } },
		finisher = { id = "nuF", name = "만독승천", pose = "push_palm", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "nuE", name = "독사편", desc = "손끝에서 독사 세 마리가 튀어나와 앞으로 24칸을 휘감으며 달려들고, 끝에서 독이 터진다", pose = "push_palm", dur = 0.7, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.15, shape = "line", at = "self", length = 24, width = 6, vfx = "venomSnake", hit = hit(0, 0, 0, 30, 30, 0.5, 10) },
					{ t = 0.5, shape = "circle", at = "front", dist = 24, radius = 8, vfx = "venomBurst", hit = hit(0, 0, 0, 34, 36, 0.6, 16, 10) },
				}) },
			R = { id = "nuR", name = "만독무", desc = "둘레에 독안개를 피운다. 안개가 세 번 소용돌이치며 둘레 12칸의 적을 끌어당겨 독을 먹인다", pose = "circle_palm", dur = 0.9, cd = 11, chi = 26,
				mech = seq({
					{ t = 0.2, shape = "circle", at = "self", radius = 12, pull = 14, life = 1.3, vfx = "venomMist", hit = hit(0, 0, 0, 16, 18, 0.4, 0) },
					{ t = 0.6, shape = "circle", at = "self", radius = 12, pull = 14, vfx = "venomPulse", hit = hit(0, 0, 0, 16, 18, 0.4, 0) },
					{ t = 1.0, shape = "circle", at = "self", radius = 12, pull = 14, vfx = "venomPulse", hit = hit(0, 0, 0, 16, 18, 0.4, 0, 8) },
				}) },
			G = { id = "nuG", name = "만독귀원", desc = "땅이 독의 늪이 되어 둘레의 적을 끌어당긴다. 늪에서 독사 열 마리가 차례로 솟아 적을 물고, 마지막에 한가운데서 거대한 독꽃이 피어 터진다", pose = "point_sky", dur = 2.3, cd = 32, chi = 100, armor = true,
				mech = { kind = "forgeSeq", steps = (function()
					local t = { { t = 0.3, shape = "circle", at = "self", radius = 24, pull = 30, life = 1.9, vfx = "venomSea", hit = hit(0, 0, 0, 10, 12, 0.3, 0) } }
					for k = 0, 9 do
						table.insert(t, { t = 0.6 + k * 0.1, at = "target", range = 26, shape = "circle", radius = 6, vfx = "venomFang", hit = hit(0, 0, 0, 14, 16, 0.3, 4) })
					end
					table.insert(t, { t = 1.95, shape = "circle", at = "self", radius = 22, vfx = "venomBloom", big = true, hit = hit(0, 0, 0, 100, 140, 1.4, 60, 18) })
					return t
				end)() } },
		},
	})

	-- 👻 귀화백골장 [윤회]: 저승의 귀화와 백골의 손
	add({
		id = "gwihwa", name = "귀화백골장", hanja = "鬼火白骨掌", icon = "👻", grade = "윤회", fx = "void",
		color = Color3.fromRGB(120, 230, 255), color2 = Color3.fromRGB(235, 250, 255),
		palette = { Color3.fromRGB(120, 230, 255), Color3.fromRGB(235, 250, 255), Color3.fromRGB(10, 26, 34) },
		desc = "저승 문턱에서 건져 올린 장법. 손끝에 푸른 귀화가 타오르고, 땅 밑에서 백골의 손이 솟아 적을 붙잡는다. 끝에는 저승 문이 열린다.",
		gimmick = "귀화: 기술마다 푸른 귀화와 백골의 손이 나타난다. 초 오의(X)가 있다",
		unlockHint = "찢어진 비급 「귀화비급」 다섯 장을 모아 해독한다 (염제 · 사왕 · 천문장 · 천존이 떨어뜨린다)",
		deflect = 0.28, speed = 1.05, stance = "stance_mugeuk",
		combo = {
			{ id = "gh1", name = "귀조", pose = "blood_claw_r", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 10, 8, 0.3, 6) } },
			{ id = "gh2", name = "음풍장", pose = "void_palm_l", dur = 0.28, lunge = 3, hits = { hit(0.11, 6, 5, 10, 8, 0.3, 6) } },
			{ id = "gh3", name = "귀화선", pose = "circle_palm", dur = 0.42, lunge = 2, hits = { hit(0.14, 5, 8, 7, 7, 0.3, 8, nil, true), hit(0.3, 5, 8, 7, 7, 0.3, 8, nil, true) } },
			{ id = "gh4", name = "백골장", pose = "push_palm", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 6, 20, 22, 0.6, 28) } },
		},
		heavy = { id = "ghH", name = "귀문추", pose = "grav_hammer", dur = 0.6, lunge = 2, hits = { hit(0.28, 8, 8, 26, 28, 0.6, 22, 8, true) } },
		finisher = { id = "ghF", name = "귀화승천", pose = "void_push", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "ghE", name = "귀화탄", desc = "푸른 귀화 셋을 날려 가까운 적 셋을 태운다. 귀화는 한 번 더 타오른다", pose = "push_palm", dur = 0.7, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.2, at = "each", n = 3, range = 26, radius = 5, vfx = "specterFire", col = 1, hit = hit(0, 0, 0, 16, 14, 0.3, 4) },
					{ t = 0.55, at = "each", n = 3, range = 26, radius = 5, vfx = "specterFire", col = 1, hit = hit(0, 0, 0, 12, 10, 0.25, 4) },
				}) },
			R = { id = "ghR", name = "백골수", desc = "땅을 내리치면 앞으로 20칸 백골의 손이 줄지어 솟아 적을 붙잡아 띄우고, 끝에서 귀화가 크게 터진다", pose = "grav_hammer", dur = 1.0, cd = 10, chi = 25,
				mech = seq({
					{ t = 0.3, shape = "line", at = "self", length = 20, width = 6, vfx = "specterHands", col = 2, hit = hit(0, 0, 0, 26, 24, 0.6, 6, 16) },
					{ t = 0.7, shape = "circle", at = "front", dist = 20, radius = 9, vfx = "specterFire", col = 1, big = true, hit = hit(0, 0, 0, 40, 40, 0.7, 24, 12) },
				}) },
			G = { id = "ghG", name = "백귀야행", desc = "발밑에 저승의 원이 그려져 둘레의 적을 끌어당긴다. 귀화가 세 번 적 여섯을 태우고, 마지막에 해골 귀화가 터진다", pose = "point_sky", dur = 2.5, cd = 30, chi = 100, armor = true,
				mech = seq({
					{ t = 0.4, shape = "circle", at = "self", radius = 22, pull = 30, vfx = "specterCircle", col = 1, hit = hit(0, 0, 0, 20, 20, 0.4, 0) },
					{ t = 0.8, at = "each", n = 6, range = 26, radius = 6, vfx = "specterFire", col = 1, hit = hit(0, 0, 0, 26, 24, 0.5, 6, 8) },
					{ t = 1.2, at = "each", n = 6, range = 26, radius = 6, vfx = "specterHands", col = 2, hit = hit(0, 0, 0, 26, 24, 0.5, 6, 10) },
					{ t = 1.6, at = "each", n = 6, range = 26, radius = 6, vfx = "specterFire", col = 1, hit = hit(0, 0, 0, 26, 24, 0.5, 6, 8) },
					{ t = 2.2, shape = "circle", at = "self", radius = 24, vfx = "specterSkull", col = 1, big = true, hit = hit(0, 0, 0, 140, 160, 1.5, 60, 26) },
				}) },
			X = { id = "ghX", name = "귀문개방", desc = "초 오의 (그동안 무적). 등 뒤에 저승의 문이 열리고, 망자의 혼이 강물처럼 쏟아져 나와 적 여덟을 네 번 덮친다. 마지막에 하늘만 한 혼의 낫이 둘레 36칸을 한 바퀴 베어 넘긴다", pose = "ult_star", dur = 3.6, cd = 60, chi = 150, armor = true,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.3, shape = "circle", at = "self", radius = 30, pull = 30, life = 3.0, vfx = "ghostGate", hit = hit(0, 0, 0, 30, 30, 0.5, 0) },
					{ t = 0.9, at = "each", n = 8, range = 34, radius = 7, vfx = "ghostTorrent", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 1.4, at = "each", n = 8, range = 34, radius = 7, vfx = "ghostTorrent", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 1.9, at = "each", n = 8, range = 34, radius = 7, vfx = "ghostTorrent", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 2.4, at = "each", n = 8, range = 34, radius = 7, vfx = "ghostTorrent", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 3.1, shape = "circle", at = "self", radius = 36, vfx = "soulReap", big = true, hit = hit(0, 0, 0, 240, 270, 1.8, 80, 30) },
				} } },
		},
	})
end

-- 3.99.79판 출석 권법: 출석으로만 얻는다 (7일째 칠성보권 [전설], 31일째 광음신권 [태초], 3.99.80판 60일째 진 광음신권 [지존], 100일째 초 광음신권 [초월])
do
	local function seq(steps: { any }): any
		return { kind = "forgeSeq", steps = steps }
	end
	-- 3.99.80판 dmgScale: 맞히는 피해를 한꺼번에 줄인다 (초 광음신권은 틀이 같아 등급만 오르면 권왕보다 셌다)
	local function scaleHits(st: any, k: number)
		local function each(h: any)
			if type(h) == "table" and type(h.dmg) == "number" then
				h.dmg = math.max(1, math.floor(h.dmg * k + 0.5))
			end
		end
		for _, mv in ipairs(st.combo or {}) do
			for _, h in ipairs(mv.hits or {}) do
				each(h)
			end
		end
		for _, mv in ipairs({ st.heavy, st.finisher }) do
			for _, h in ipairs(mv.hits or {}) do
				each(h)
			end
		end
		for _, sk in pairs(st.skills or {}) do
			for _, stp in ipairs(sk.mech and sk.mech.steps or {}) do
				each(stp.hit)
			end
		end
		if st.pulse then
			st.pulse.dmg = math.floor(st.pulse.dmg * k + 0.5)
		end
	end
	local function add(st: any)
		if st.dmgScale then
			scaleHits(st, st.dmgScale)
		end
		st.keepGrade = true
		st.hidden = true
		st.rank = OLD_RANK[st.grade] or 1
		table.insert(Config.Styles, st)
		st.index = #Config.Styles
		Config.STYLE_BY_ID[st.id] = st
	end

	-- 🌟 칠성보권 [전설] · 3.99.81판 진 칠성보권 [신화] · 초 칠성보권 [초월]: 북두칠성 일곱 별을 밟는 걸음 (출석 7 · 21 · 45일째)
	--   단계 (tier) 가 오를수록 별이 많아지고 (G 7 → 14 → 21개), 초는 초 오의 X 북두개천이 붙는다
	local function chil(o: any)
		local t = o.tier
		local p = o.idp
		local E = (function()
			local s = {}
			for k = 0, 6 do
				table.insert(s, { t = 0.08 + k * 0.09, dash = 3.2, shape = "circle", at = "self", radius = 5 + t, vfx = "starStep", hit = hit(0, 0, 0, 6, 6, 0.2, 3) })
			end
			table.insert(s, { t = 0.75, shape = "circle", at = "self", radius = 7 + t * 2, vfx = "starChain", big = t >= 2, hit = hit(0, 0, 0, 14, 14, 0.4, 10, 6) })
			return seq(s)
		end)()
		local R = (function()
			local s = { { t = 0.2, at = "each", n = 7, range = 22 + t * 2, radius = 5, vfx = "starMark", hit = hit(0, 0, 0, 10, 10, 0.3, 0) } }
			for k = 1, t do
				table.insert(s, { t = 0.65 + (k - 1) * 0.3, at = "each", n = 7, range = 22 + t * 2, radius = 6, vfx = "starNova", hit = hit(0, 0, 0, 20, 20, 0.5, 12, 8) })
			end
			return seq(s)
		end)()
		local G = (function()
			local r = 20 + t * 2
			local s = { { t = 0.2, shape = "circle", at = "self", radius = r, pull = 20, life = 1.9, vfx = "dipperSky", hit = hit(0, 0, 0, 10, 10, 0.3, 0) } }
			local n = 7 * t
			for k = 0, n - 1 do
				table.insert(s, { t = 0.55 + k * (1.05 / n), at = "target", range = r + 4, shape = "circle", radius = 7, col = k % 7 + 1, vfx = "starDrop", hit = hit(0, 0, 0, 14, 14, 0.35, 6, 6) })
			end
			table.insert(s, { t = 1.85, shape = "circle", at = "self", radius = r, vfx = "dipperFall", big = true, hit = hit(0, 0, 0, 60, 70, 1.0, 40, 16) })
			return seq(s)
		end)()
		local skills: any = {
			E = o.E or { id = p .. "E", name = "북두칠보", desc = o.dE, pose = "dash_punch", dur = 0.9, cd = 8, chi = 20, mech = E },
			R = o.R or { id = p .. "R", name = "칠성연주", desc = o.dR, pose = "point_sky", dur = 0.6 + t * 0.3, cd = 10, chi = 24, mech = R },
			G = { id = p .. "G", name = o.gName or "북두낙성", desc = o.dG, pose = "ult_star", dur = 2.3, cd = 30, chi = 100, armor = true, mech = G },
		}
		if t >= 3 then
			skills.X = { id = p .. "X", name = "북두개천", desc = o.dX, pose = "ult_star", dur = 3.6, cd = 60, chi = 150, armor = true,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.1, shape = "circle", at = "self", radius = 36, pull = 34, life = 3.1, vfx = "dipperHeaven", hit = hit(0, 0, 0, 30, 30, 0.5, 0) },
					{ t = 0.8, at = "each", n = 8, range = 34, radius = 7, vfx = "starDrop", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 1.3, at = "each", n = 8, range = 34, radius = 7, vfx = "starDrop", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 1.8, at = "each", n = 8, range = 34, radius = 7, vfx = "starDrop", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 2.3, at = "each", n = 8, range = 34, radius = 7, vfx = "starDrop", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 3.1, shape = "circle", at = "self", radius = 36, vfx = "starBeam", big = true, hit = hit(0, 0, 0, 240, 270, 1.8, 80, 30) },
				} } }
		end
		add({
			id = o.id, name = o.name, hanja = o.hanja, icon = o.icon, grade = o.grade, fx = "mist", attend = o.attend, dmgScale = o.scale,
			color = o.color, color2 = o.color2, palette = { o.color, o.color2, Color3.fromRGB(40, 50, 110) },
			desc = o.desc, gimmick = o.gimmick, unlockHint = o.hint,
			deflect = 0.22, speed = ({ 1.12, 1.15, 1.18 })[t], stance = "stance_sunmoon",
			pulse = { every = 7, kind = "starFall", radius = 8 + t, delay = 0.35, name = "낙성", dmg = 22 + (t - 1) * 6, posture = 20, stun = 0.5, kb = 6, up = 0 },
			-- 연타 · 강타 · 띄우기: 단계마다 이름과 몸짓이 다르다 (o.cn = 이름 일곱, o.cp = 몸짓 일곱)
			combo = {
				{ id = p .. "1", name = o.cn[1], pose = o.cp[1], dur = 0.28, lunge = 3, hits = { hit(0.11, 7, 4.5, 8, 8, 0.3, 8) } },
				{ id = p .. "2", name = o.cn[2], pose = o.cp[2], dur = 0.3, lunge = 3, hits = { hit(0.12, 7, 4.5, 8, 8, 0.3, 8) } },
				{ id = p .. "3", name = o.cn[3], pose = o.cp[3], dur = 0.42, lunge = 2, hits = { hit(0.15, 6, 6, 7, 7, 0.3, 8, 8, true), hit(0.28, 6, 6, 8, 8, 0.35, 10, 10, true) } },
				{ id = p .. "4", name = o.cn[4], pose = o.cp[4], dur = 0.5, lunge = 3, hits = { hit(0.24, 9, 7, 13, 16, 0.5, 30, nil, true) } },
			},
			heavy = { id = p .. "H", name = o.cn[5], pose = o.cp[5], dur = 0.6, lunge = 2, hits = { hit(0.28, 13, 5, 22, 26, 0.6, 34) } },
			finisher = { id = p .. "F", name = o.cn[6], pose = o.cp[6], dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
			skills = skills,
		})
	end
	chil({
		tier = 1, idp = "x7", id = "chilseong",
		cn = { "천추", "천선", "천기각", "천권", "옥형추", "요광승천" }, cp = { "palm_r", "moon_palm_l", "crescent_kick", "push_palm", "moon_throw", "crescent_kick" }, name = "칠성보권", hanja = "七星步拳", icon = "🌟", grade = "전설", attend = 7,
		color = Color3.fromRGB(150, 190, 255), color2 = Color3.fromRGB(255, 236, 170),
		desc = "밤하늘 북두칠성의 일곱 별을 차례로 밟아 나가는 보법 권. 한 걸음마다 별이 박히고, 일곱 별이 이어지면 하늘의 국자가 그려진다. 끝에는 그 별들이 하나씩 떨어진다.",
		gimmick = "칠성: 일곱 번 맞힐 때마다 상대 머리 위로 별 하나가 떨어진다. 몸이 가볍고 빠르다",
		hint = "누적 출석 7일째 (이레를 채운 자에게 하늘이 내린다)",
		dE = "별에서 별로 건너뛰듯 일곱 걸음을 내딛는다. 밟은 자리마다 별이 박혀 터지고, 일곱째 걸음에 일곱 별이 한 줄로 이어져 번쩍인다",
		dR = "가까운 적 일곱의 몸에 별이 하나씩 박힌다. 별과 별 사이를 빛의 실이 국자 모양으로 잇고, 이어지는 순간 일곱 별이 한꺼번에 터진다",
		dG = "하늘이 밤으로 바뀌고 머리 위에 커다란 북두칠성이 걸린다. 일곱 별이 하나씩 떨어져 적을 내리찍고, 마지막에 국자 전체가 땅으로 쏟아지며 둘레 22칸이 별빛으로 터진다",
	})
	chil({
		tier = 2, idp = "cv", id = "chilseong2",
		cn = { "성광", "성환", "유성각", "성운장", "북극추", "은하승천" }, cp = { "jab_l", "hook_r", "front_kick", "circle_palm", "grav_hammer", "front_kick" },
		R = { id = "cvR", name = "칠성환", desc = "별 일곱이 몸 둘레를 돈다. 돌던 별이 하나씩 가까운 적에게 날아가 꽂히며 터진다 (일곱 발)", pose = "point_sky", dur = 1.7, cd = 10, chi = 24,
			mech = (function()
				local t = { { t = 0.1, shape = "circle", at = "self", radius = 1, life = 1.6, vfx = "starHalo" } }
				for k = 0, 6 do
					table.insert(t, { t = 0.35 + k * 0.2, at = "target", range = 26, shape = "circle", radius = 5, col = k + 1, vfx = "starShot", hit = hit(0, 0, 0, 12, 12, 0.3, 6, 4) })
				end
				return seq(t)
			end)() }, name = "진 칠성보권", hanja = "眞七星步拳", icon = "💫", grade = "신화", attend = 21,
		color = Color3.fromRGB(130, 170, 255), color2 = Color3.fromRGB(255, 220, 130),
		desc = "세 이레를 밟아 별자리가 둘이 된 칠성보권. 걸음마다 박히는 별이 더 밝고, 북두칠성이 두 번 떨어진다.",
		gimmick = "칠성: 일곱 번 맞힐 때마다 별이 떨어진다 (더 세고 넓다). 금빛 별. R 칠성환: 몸 둘레를 도는 별 일곱을 하나씩 쏜다",
		hint = "누적 출석 21일째 (세 이레를 채운 자에게 별이 한 번 더 내린다)",
		dE = "별에서 별로 일곱 걸음을 내딛는다. 밟은 자리마다 별이 터지고, 일곱째 걸음에 이어진 일곱 별이 크게 번쩍인다",
		dG = "하늘이 밤으로 바뀌고 북두칠성이 걸린다. 별 열넷이 잇달아 떨어져 적을 내리찍고, 마지막에 국자 전체가 쏟아지며 둘레 24칸이 별빛으로 터진다",
	})
	chil({
		tier = 3, idp = "sx", id = "chilseong3",
		cn = { "천강", "지살", "은하각", "개천장", "천랑추", "자미승천" }, cp = { "punch_r", "void_palm_l", "crescent_kick", "push_palm", "grav_hammer", "crescent_kick" },
		E = { id = "sxE", name = "유성낙각", desc = "별처럼 하늘로 뛰어올라 앞으로 16칸을 날아가 내리찍는다. 떨어진 자리가 별빛으로 터지고, 둘레의 적 다섯에게 잔별이 쏟아진다", pose = "dash_punch", dur = 0.9, cd = 8, chi = 20,
			mech = seq({
				{ t = 0.1, dash = 8, shape = "circle", at = "self", radius = 5, vfx = "starStep", hit = hit(0, 0, 0, 8, 8, 0.2, 3) },
				{ t = 0.3, dash = 8, shape = "circle", at = "self", radius = 11, vfx = "meteorKick", big = true, hit = hit(0, 0, 0, 34, 34, 0.7, 20, 10) },
				{ t = 0.55, at = "each", n = 5, range = 20, radius = 5, vfx = "starDrop", hit = hit(0, 0, 0, 10, 10, 0.3, 4, 4) },
			}) },
		R = { id = "sxR", name = "칠성환", desc = "별 일곱이 몸 둘레를 돈다. 돌던 별이 하나씩 가까운 적에게 날아가 꽂히며 크게 터지고, 마지막 별은 둘레 12칸을 터뜨린다", pose = "point_sky", dur = 1.8, cd = 10, chi = 24,
			mech = (function()
				local t = { { t = 0.1, shape = "circle", at = "self", radius = 1, life = 1.6, vfx = "starHalo" } }
				for k = 0, 6 do
					table.insert(t, { t = 0.35 + k * 0.18, at = "target", range = 28, shape = "circle", radius = 6, col = k + 1, vfx = "starShot", hit = hit(0, 0, 0, 12, 12, 0.3, 6, 4) })
				end
				table.insert(t, { t = 1.6, shape = "circle", at = "self", radius = 12, vfx = "starNova", big = true, hit = hit(0, 0, 0, 24, 24, 0.6, 16, 8) })
				return seq(t)
			end)() }, name = "초 칠성보권", hanja = "超七星步拳", icon = "🌠", grade = "초월", attend = 45, scale = 0.76,
		color = Color3.fromRGB(190, 160, 255), color2 = Color3.fromRGB(255, 245, 200),
		desc = "마흔닷새를 밟아 하늘 전체를 걸음판으로 삼는 칠성보권. 북두칠성이 세 번 떨어지고, 초 오의에서는 일곱 별이 한 줄로 서서 하늘을 연다.",
		gimmick = "칠성: 일곱 번 맞힐 때마다 별이 떨어진다 (가장 세고 넓다). 보랏빛 별. E 유성낙각 · R 칠성환 · 초 오의(X) 북두개천",
		hint = "누적 출석 45일째 (마흔닷새를 채운 자에게 하늘이 열린다)",
		dG = "하늘이 밤으로 바뀌고 북두칠성이 걸린다. 별 스물하나가 비처럼 떨어져 적을 내리찍고, 마지막에 국자 전체가 쏟아지며 둘레 26칸이 별빛으로 터진다",
		dX = "초 오의 (그동안 무적). 하늘이 깊은 밤이 되고 북두칠성이 하늘을 가득 채운다. 별이 네 번 비처럼 쏟아져 적 여덟을 내리찍고, 마지막에 일곱 별이 한 줄로 서서 하늘을 가르는 빛기둥이 되어 내리꽂힌다 (둘레 36칸)",
	})

	-- ⏳ 광음신권 [태초]: 흐르는 시간 (광음) 을 주먹에 담는다. 한 달을 하루도 빠짐없이 온 자에게
	add({
		id = "gwangeum", name = "광음신권", hanja = "光陰神拳", icon = "⏳", grade = "태초", fx = "void", attend = 31,
		color = Color3.fromRGB(255, 214, 140), color2 = Color3.fromRGB(235, 250, 255),
		palette = { Color3.fromRGB(255, 214, 140), Color3.fromRGB(235, 250, 255), Color3.fromRGB(20, 40, 50) },
		desc = "흐르는 세월을 주먹에 담는 신권. 주먹이 지나간 자리에 조금 전의 내가 남아 같은 주먹을 한 번 더 지르고, 끝에는 하늘에 커다란 해시계가 떠 천 년을 한순간에 몰아친다.",
		gimmick = "잔상: 다섯 번 맞힐 때마다 조금 전의 내가 나타나 같은 자리를 한 번 더 친다. 기술마다 시곗바늘 · 모래 · 잔상이 나타난다",
		unlockHint = "누적 출석 31일째 (한 달을 채운 자에게 세월이 내린다)",
		deflect = 0.26, speed = 1.08, stance = "stance_mugeuk",
		pulse = { every = 5, kind = "timeEcho", radius = 8, delay = 0.3, name = "잔상", dmg = 28, posture = 24, stun = 0.5, kb = 8, up = 0 },
		combo = {
			{ id = "ge1", name = "초침", pose = "jab_l", dur = 0.3, lunge = 4, hits = { hit(0.12, 6, 5, 18, 15, 0.35, 10) } },
			{ id = "ge2", name = "분침", pose = "punch_r", dur = 0.34, lunge = 3, hits = { hit(0.15, 6, 5, 18, 15, 0.35, 12) } },
			{ id = "ge3", name = "시침선", pose = "circle_palm", dur = 0.46, lunge = 2, hits = { hit(0.24, 0, 8, 20, 24, 0.5, 14, 10, true) } },
			{ id = "ge4", name = "정오권", pose = "push_palm", dur = 0.48, lunge = 6, hits = { hit(0.22, 9, 6, 30, 34, 0.6, 38) } },
		},
		heavy = { id = "geH", name = "자정추", pose = "grav_hammer", dur = 0.72, lunge = 4, hits = { hit(0.36, 6, 9, 50, 76, 1.0, 40, 12, true) } },
		finisher = { id = "geF", name = "여명승천", pose = "push_palm", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "geE", name = "광음여전", desc = "세월은 화살처럼 간다. 주먹 끝에서 빛의 화살이 앞으로 28칸을 꿰뚫고, 그 길을 따라 조금 전의 내 잔상 셋이 늦게 뒤쫓아 가까운 적을 다시 친다", pose = "push_palm", dur = 0.75, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.15, shape = "line", at = "self", length = 28, width = 6, vfx = "timeArrow", hit = hit(0, 0, 0, 30, 30, 0.5, 14) },
					{ t = 0.5, at = "each", n = 3, range = 28, radius = 6, vfx = "timeGhost", hit = hit(0, 0, 0, 30, 32, 0.6, 12, 8) },
				}) },
			R = { id = "geR", name = "역류일순", desc = "시간을 찢고 앞으로 16칸을 내달려 지나는 적을 벤다 (그동안 무적). 발밑에 시계판이 펼쳐지고 바늘이 거꾸로 돌며, 둘레의 적이 끌려와 되감긴 시간에 한 번 더 맞는다", pose = "dash_punch", dur = 1.0, cd = 11, chi = 26,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.1, dash = 16, shape = "circle", at = "self", radius = 7, vfx = "timeDash", hit = hit(0, 0, 0, 30, 30, 0.5, 6) },
					{ t = 0.45, shape = "circle", at = "self", radius = 13, pull = 16, life = 0.5, vfx = "timeDial", hit = hit(0, 0, 0, 16, 18, 0.4, 0) },
					{ t = 0.85, shape = "circle", at = "self", radius = 13, vfx = "timeSnap", hit = hit(0, 0, 0, 40, 44, 0.8, 24, 10) },
				} } },
			G = { id = "geG", name = "천년일순", desc = "하늘에 거대한 해시계가 떠오르고 둘레 26칸의 시간이 멈춘다. 열두 시진의 빛 기둥이 차례로 내리꽂혀 적을 치고, 바늘이 열두 시에 닿는 순간 멈췄던 천 년이 한꺼번에 흘러 터진다", pose = "ult_taiji", dur = 2.6, cd = 32, chi = 100, armor = true,
				mech = (function()
					local t = { { t = 0.25, shape = "circle", at = "self", radius = 26, pull = 30, life = 2.15, vfx = "sunDial", hit = hit(0, 0, 0, 10, 12, 0.3, 0) } }
					for k = 0, 11 do
						table.insert(t, { t = 0.6 + k * 0.1, at = "target", range = 28, shape = "circle", radius = 6, col = k + 1, vfx = "hourPillar", hit = hit(0, 0, 0, 12, 14, 0.3, 4) })
					end
					table.insert(t, { t = 2.2, shape = "circle", at = "self", radius = 26, vfx = "timeRelease", big = true, hit = hit(0, 0, 0, 100, 140, 1.4, 60, 18) })
					return seq(t)
				end)() },
		},
	})

	-- ⌛ 진 광음신권 [지존]: 출석 60일째. 잔상이 더 자주, 더 많이 나온다. 시계판이 둘이 되고 만 년을 몰아친다
	add({
		id = "gwangeum2", name = "진 광음신권", hanja = "眞光陰神拳", icon = "⌛", grade = "지존", fx = "void", attend = 60,
		color = Color3.fromRGB(255, 200, 110), color2 = Color3.fromRGB(240, 252, 255),
		palette = { Color3.fromRGB(255, 200, 110), Color3.fromRGB(240, 252, 255), Color3.fromRGB(16, 34, 44) },
		desc = "세월을 한 번 더 깨친 광음신권. 조금 전의 나에 더해 어제의 나, 지난달의 나까지 불러낸다. 끝에는 하늘과 땅에 해시계가 하나씩 떠 만 년을 한순간에 몰아친다.",
		gimmick = "잔상: 네 번 맞힐 때마다 조금 전의 내가 나타나 같은 자리를 한 번 더 친다. 은빛 시간. R 회귀참: 내달렸다가 되감겨 돌아오며 한 번 더 벤다",
		unlockHint = "누적 출석 60일째 (두 달을 채운 자에게 세월이 한 번 더 내린다)",
		deflect = 0.28, speed = 1.1, stance = "stance_mugeuk",
		pulse = { every = 4, kind = "timeEcho", radius = 9, delay = 0.3, name = "잔상", dmg = 30, posture = 26, stun = 0.5, kb = 8, up = 0 },
		combo = {
			{ id = "gf1", name = "찰나", pose = "jab_l", dur = 0.3, lunge = 4, hits = { hit(0.12, 6, 5, 18, 15, 0.35, 10) } },
			{ id = "gf2", name = "순식", pose = "hook_r", dur = 0.34, lunge = 3, hits = { hit(0.15, 6, 5, 18, 15, 0.35, 12) } },
			{ id = "gf3", name = "탄지각", pose = "front_kick", dur = 0.46, lunge = 2, hits = { hit(0.24, 0, 8, 20, 24, 0.5, 14, 10, true) } },
			{ id = "gf4", name = "수유장", pose = "push_palm", dur = 0.48, lunge = 6, hits = { hit(0.22, 9, 6, 30, 34, 0.6, 38) } },
		},
		heavy = { id = "gfH", name = "삭망추", pose = "grav_hammer", dur = 0.72, lunge = 4, hits = { hit(0.36, 6, 9, 50, 76, 1.0, 40, 12, true) } },
		finisher = { id = "gfF", name = "백야승천", pose = "front_kick", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "gfE", name = "광음여전", desc = "빛의 화살이 앞으로 32칸을 꿰뚫고, 그 길을 따라 지난날의 내 잔상 다섯이 늦게 뒤쫓아 가까운 적을 다시 친다", pose = "push_palm", dur = 0.8, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.15, shape = "line", at = "self", length = 32, width = 6, vfx = "timeArrow", hit = hit(0, 0, 0, 30, 30, 0.5, 14) },
					{ t = 0.5, at = "each", n = 5, range = 30, radius = 6, vfx = "timeGhost", hit = hit(0, 0, 0, 22, 24, 0.5, 10, 6) },
				}) },
			R = { id = "gfR", name = "회귀참", desc = "선 자리에 시간의 닻을 박고 앞으로 14칸을 베며 내달린 뒤, 시간이 되감기듯 닻으로 끌려 돌아오며 같은 길을 한 번 더 벤다 (그동안 무적). 돌아온 자리에서 시계판이 터진다", pose = "dash_punch", dur = 1.2, cd = 11, chi = 26,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.05, shape = "circle", at = "self", radius = 1, life = 1.0, vfx = "timeAnchor" },
					{ t = 0.15, dash = 14, shape = "circle", at = "self", radius = 7, vfx = "timeDash", hit = hit(0, 0, 0, 24, 24, 0.45, 6) },
					{ t = 0.65, dash = -14, shape = "circle", at = "self", radius = 7, vfx = "timeReturn", hit = hit(0, 0, 0, 24, 24, 0.45, 6) },
					{ t = 0.95, shape = "circle", at = "self", radius = 14, vfx = "timeSnap", hit = hit(0, 0, 0, 34, 38, 0.8, 22, 10) },
				} } },
			G = { id = "gfG", name = "만년일순", desc = "하늘과 땅에 해시계가 하나씩 떠오르고 둘레 30칸의 시간이 멈춘다. 열두 시진의 빛 기둥이 두 바퀴 내리꽂히고, 두 바늘이 열두 시에 닿는 순간 멈췄던 만 년이 한꺼번에 흘러 터진다", pose = "ult_taiji", dur = 2.8, cd = 32, chi = 100, armor = true,
				mech = (function()
					local t = { { t = 0.25, shape = "circle", at = "self", radius = 30, pull = 32, life = 2.3, vfx = "sunDial", hit = hit(0, 0, 0, 10, 12, 0.3, 0) } }
					for k = 0, 17 do
						table.insert(t, { t = 0.6 + k * 0.08, at = "target", range = 30, shape = "circle", radius = 6, col = k + 1, vfx = "hourPillar", hit = hit(0, 0, 0, 8, 10, 0.25, 3) })
					end
					table.insert(t, { t = 2.35, shape = "circle", at = "self", radius = 30, vfx = "timeRelease", big = true, hit = hit(0, 0, 0, 100, 140, 1.4, 60, 18) })
					return seq(t)
				end)() },
		},
	})

	-- ⏱ 초 광음신권 [초월]: 출석 100일째. 시간의 끝에 닿은 주먹. 초 오의 종겁귀원 (X)
	add({
		id = "gwangeum3", name = "초 광음신권", hanja = "超光陰神拳", icon = "⏱", grade = "초월", fx = "void", attend = 100, dmgScale = 0.88,
		color = Color3.fromRGB(255, 236, 190), color2 = Color3.fromRGB(190, 230, 255),
		palette = { Color3.fromRGB(255, 236, 190), Color3.fromRGB(190, 230, 255), Color3.fromRGB(10, 20, 36) },
		desc = "백 날을 쌓아 시간의 끝에 닿은 주먹. 지나간 모든 날의 내가 한 자리에 모여 같은 주먹을 지른다. 초 오의에서는 하늘의 시계가 깨지고 시간 자체가 끝난다.",
		gimmick = "잔상: 네 번 맞힐 때마다 조금 전의 내가 나타나 한 번 더 친다. 새벽빛 시간. E 천시전 · R 회귀참 두 번 · 초 오의(X) 종겁귀원",
		unlockHint = "누적 출석 100일째 (백 날을 채운 자에게 시간의 끝이 내린다)",
		deflect = 0.3, speed = 1.12, stance = "stance_mugeuk",
		pulse = { every = 4, kind = "timeEcho", radius = 10, delay = 0.3, name = "잔상", dmg = 34, posture = 28, stun = 0.55, kb = 9, up = 0 },
		combo = {
			{ id = "gq1", name = "일겁권", pose = "punch_r", dur = 0.3, lunge = 4, hits = { hit(0.12, 6, 5, 18, 15, 0.35, 10) } },
			{ id = "gq2", name = "항사장", pose = "void_palm_l", dur = 0.34, lunge = 3, hits = { hit(0.15, 6, 5, 18, 15, 0.35, 12) } },
			{ id = "gq3", name = "아승기각", pose = "crescent_kick", dur = 0.46, lunge = 2, hits = { hit(0.24, 0, 8, 20, 24, 0.5, 14, 10, true) } },
			{ id = "gq4", name = "무량권", pose = "circle_palm", dur = 0.48, lunge = 6, hits = { hit(0.22, 9, 6, 30, 34, 0.6, 38) } },
		},
		heavy = { id = "gqH", name = "윤겁추", pose = "grav_hammer", dur = 0.72, lunge = 4, hits = { hit(0.36, 6, 9, 50, 76, 1.0, 40, 12, true) } },
		finisher = { id = "gqF", name = "개벽승천", pose = "push_palm", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "gqE", name = "천시전", desc = "멈춘 시간 속에 빛의 화살 열둘이 몸 둘레에 떠오른다. 화살이 두 번에 나뉘어 가까운 적 여섯에게 쏟아지고, 마지막 한 발이 앞으로 34칸을 꿰뚫는다", pose = "push_palm", dur = 1.1, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 1, life = 0.85, vfx = "arrowHalo" },
					{ t = 0.5, at = "each", n = 6, range = 32, radius = 5, vfx = "arrowVolley", hit = hit(0, 0, 0, 16, 16, 0.35, 6, 4) },
					{ t = 0.75, at = "each", n = 6, range = 32, radius = 5, vfx = "arrowVolley", hit = hit(0, 0, 0, 16, 16, 0.35, 6, 4) },
					{ t = 0.95, shape = "line", at = "self", length = 34, width = 7, vfx = "timeArrow", hit = hit(0, 0, 0, 28, 28, 0.5, 14) },
				}) },
			R = { id = "gqR", name = "회귀참", desc = "시간의 닻을 박고 앞으로 베며 내달렸다가 닻으로 되감겨 돌아오기를 두 번 한다 (그동안 무적). 오갈 때마다 같은 길을 벤다. 돌아온 자리에서 시계판이 크게 터진다", pose = "dash_punch", dur = 1.6, cd = 11, chi = 26,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.05, shape = "circle", at = "self", radius = 1, life = 1.4, vfx = "timeAnchor" },
					{ t = 0.15, dash = 14, shape = "circle", at = "self", radius = 7, vfx = "timeDash", hit = hit(0, 0, 0, 14, 14, 0.35, 6) },
					{ t = 0.5, dash = -14, shape = "circle", at = "self", radius = 7, vfx = "timeReturn", hit = hit(0, 0, 0, 14, 14, 0.35, 6) },
					{ t = 0.8, dash = 14, shape = "circle", at = "self", radius = 7, vfx = "timeDash", hit = hit(0, 0, 0, 14, 14, 0.35, 6) },
					{ t = 1.1, dash = -14, shape = "circle", at = "self", radius = 7, vfx = "timeReturn", hit = hit(0, 0, 0, 14, 14, 0.35, 6) },
					{ t = 1.4, shape = "circle", at = "self", radius = 16, vfx = "timeSnap", big = true, hit = hit(0, 0, 0, 36, 40, 0.8, 24, 10) },
				} } },
			G = { id = "gqG", name = "억년일순", desc = "하늘과 땅에 해시계가 떠오르고 둘레 32칸의 시간이 멈춘다. 빛 기둥이 두 바퀴 내리꽂히고, 바늘이 열두 시에 닿는 순간 멈췄던 억 년이 한꺼번에 흘러 터진다", pose = "ult_taiji", dur = 2.8, cd = 30, chi = 100, armor = true,
				mech = (function()
					local t = { { t = 0.25, shape = "circle", at = "self", radius = 32, pull = 34, life = 2.3, vfx = "sunDial", hit = hit(0, 0, 0, 10, 12, 0.3, 0) } }
					for k = 0, 17 do
						table.insert(t, { t = 0.6 + k * 0.08, at = "target", range = 32, shape = "circle", radius = 6, col = k + 1, vfx = "hourPillar", hit = hit(0, 0, 0, 8, 10, 0.25, 3) })
					end
					table.insert(t, { t = 2.35, shape = "circle", at = "self", radius = 32, vfx = "timeRelease", big = true, hit = hit(0, 0, 0, 100, 140, 1.4, 60, 18) })
					return seq(t)
				end)() },
			X = { id = "gqX", name = "종겁귀원", desc = "초 오의 (그동안 무적). 세상의 시간이 멈추고 등 뒤에 하늘만 한 시계가 선다. 지나간 백 날의 내가 둘레에서 걸어 나와 적 여덟을 네 번 에워싸 치고, 마지막에 하늘의 시계가 산산이 깨지며 시간 자체가 끝난다 (둘레 40칸)", pose = "ult_star", dur = 3.6, cd = 60, chi = 150, armor = true,
				mech = { kind = "forgeSeq", iframes = true, steps = {
					{ t = 0.1, shape = "circle", at = "self", radius = 40, pull = 36, life = 3.1, vfx = "eonClock", hit = hit(0, 0, 0, 30, 30, 0.5, 0) },
					{ t = 0.8, at = "each", n = 8, range = 36, radius = 7, vfx = "pastLegion", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 1.3, at = "each", n = 8, range = 36, radius = 7, vfx = "pastLegion", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 1.8, at = "each", n = 8, range = 36, radius = 7, vfx = "pastLegion", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 8) },
					{ t = 2.3, at = "each", n = 8, range = 36, radius = 7, vfx = "pastLegion", hit = hit(0, 0, 0, 30, 30, 0.5, 6, 10) },
					{ t = 3.1, shape = "circle", at = "self", radius = 40, vfx = "clockShatter", big = true, hit = hit(0, 0, 0, 240, 270, 1.8, 80, 30) },
				} } },
		},
	})
end

-- 비급: pages = 장 수 (해독 퍼즐의 조각 = 권법 한자 이름의 글자), bosses = 떨어뜨리는 보스, chance = 보스 한 마리에 한 장 확률
Config.MANUSCRIPTS = {
	{ id = "janwol", name = "천잠비급", style = "janwol", pages = 4, chance = 0.18, bosses = { "heukho", "hyeolrang", "bingma" } },
	{ id = "noeun", name = "만독비급", style = "noeun", pages = 4, chance = 0.15, bosses = { "hyeolma", "cheonma", "noeje" } },
	{ id = "gwihwa", name = "귀화비급", style = "gwihwa", pages = 5, chance = 0.12, bosses = { "yeomje", "sawang", "cheonmun", "cheonjon" } },
}
Config.MANUSCRIPT_BY_ID = {}
for _, m in ipairs(Config.MANUSCRIPTS) do
	Config.MANUSCRIPT_BY_ID[m.id] = m
end

-- 3.99.56판 지옥 권법 무간귀왕권 [지존]: 무간지옥 가장 깊은 곳, 생전에 권왕이었던 원혼 (귀왕) 에게서.
--   지상에서는 지존 그대로, 지옥 안에서는 모든 피해 ×1.5 (hellBoost). 쇠사슬로 끌어오고, 땅에서 손이 솟고, 등 뒤에 귀왕의 혼이 선다
do
	local function seq(steps: { any }): any
		return { kind = "forgeSeq", steps = steps }
	end
	local st: any = {
		id = "mugan", name = "무간귀왕권", hanja = "無間鬼王拳", icon = "👻", grade = "지존", fx = "fire",
		color = Color3.fromRGB(200, 40, 60), color2 = Color3.fromRGB(255, 225, 150),
		palette = { Color3.fromRGB(190, 30, 50), Color3.fromRGB(255, 220, 140), Color3.fromRGB(150, 230, 255) },
		desc = "생전에 권왕이었으나 끝없는 싸움 끝에 무간지옥에 떨어진 원혼의 주먹. 저승의 쇠사슬로 끌어오고, 땅 밑의 손들로 붙잡고, 등 뒤에 선 귀왕의 혼이 함께 내리친다.",
		gimmick = "무간: 지옥 안에서는 모든 피해가 1.5배. 지상에서는 지존의 권법 그대로",
		unlockHint = "세 번 환생해 지옥에 든 자만이, 무간지옥 가장 깊은 곳에서 떠도는 귀왕의 원혼을 꺾고 얻는다",
		deflect = 0.26, speed = 1.04, stance = "stance_overlord",
		hidden = true, keepGrade = true, secret = true, rebirthReq = 3, hellBoost = 1.5,
		combo = {
			{ id = "xn1", name = "귀수", pose = "ghost_palm_r", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
			{ id = "xn2", name = "쇄장", pose = "ghost_palm_l", dur = 0.3, lunge = 3, hits = { hit(0.12, 6, 4.5, 12, 10, 0.35, 8) } },
			{ id = "xn3", name = "왕권", pose = "king_jab_r", dur = 0.4, lunge = 2, hits = { hit(0.16, 5, 5.5, 10, 10, 0.4, 10, 10, true), hit(0.28, 5, 5.5, 8, 8, 0.3, 12) } },
			{ id = "xn4", name = "무간타", pose = "king_cannon", dur = 0.5, lunge = 4, hits = { hit(0.24, 8, 5.5, 24, 28, 0.6, 38) } },
		},
		heavy = { id = "xnH", name = "귀왕추", pose = "king_hammer", dur = 0.7, lunge = 2, hits = { hit(0.34, 7, 7.5, 34, 46, 0.85, 46, 10, true) } },
		finisher = { id = "xnF", name = "황천승", pose = "king_uppercut", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "xnE", name = "무간쇄", desc = "저승의 쇠사슬 여섯 줄을 앞으로 던져 걸린 적을 발밑까지 끌어오고, 끌려온 적을 사슬째 움켜쥐어 터뜨린다", pose = "karma_chain", dur = 0.8, cd = 8, chi = 20,
				mech = seq({
					{ t = 0.15, shape = "line", at = "self", length = 28, width = 6, pull = 22, vfx = "mgChain", hit = hit(0, 0, 0, 18, 18, 0.5, 4) },
					{ t = 0.5, shape = "circle", at = "self", radius = 8, vfx = "mgClench", hit = hit(0, 0, 0, 22, 24, 0.6, 24) },
				}) },
			R = { id = "xnR", name = "귀수천망", desc = "가까운 적 다섯의 발밑에서 원혼의 손이 솟아 붙잡는다. 이어서 둘레의 원혼들이 한꺼번에 울부짖어 밀쳐 낸다", pose = "bh_soul", dur = 1.0, cd = 11, chi = 25,
				mech = seq({
					{ t = 0.3, at = "each", n = 5, range = 24, radius = 6, vfx = "mgHands", hit = hit(0, 0, 0, 22, 26, 0.9, 2, 6) },
					{ t = 0.85, shape = "circle", at = "self", radius = 15, vfx = "mgWail", hit = hit(0, 0, 0, 22, 22, 0.5, 30) },
				}) },
			G = { id = "xnG", name = "귀왕강림", desc = "발밑에 저승문이 열리고, 등 뒤로 산만 한 귀왕의 혼이 솟는다. 귀왕이 두 번 손바닥으로 적 여섯을 내리누르고, 마지막에 주먹으로 땅을 부순다", pose = "ult_star", dur = 2.4, cd = 30, chi = 100, armor = true,
				mech = seq({
					{ t = 0.15, shape = "circle", at = "self", radius = 30, life = 2.3, vfx = "mgGate" },
					{ t = 0.4, shape = "circle", at = "self", radius = 1, life = 1.9, vfx = "mgKing" },
					{ t = 0.95, at = "each", n = 6, range = 30, radius = 7, vfx = "mgKingPalm", hit = hit(0, 0, 0, 34, 34, 0.7, 6, 10) },
					{ t = 1.45, at = "each", n = 6, range = 30, radius = 7, vfx = "mgKingPalm", hit = hit(0, 0, 0, 34, 34, 0.7, 6, 10) },
					{ t = 2.05, shape = "circle", at = "self", radius = 22, vfx = "mgKingFist", big = true, hit = hit(0, 0, 0, 120, 140, 1.3, 50, 20) },
				}) },
		},
	}
	st.rank = OLD_RANK[st.grade] or 1
	-- 시련: 귀왕의 원혼이 직접, 보스처럼 세 단계로 (사슬 → 손 → 강림)
	local RED, PALE = Color3.fromRGB(200, 40, 60), Color3.fromRGB(150, 230, 255)
	st.trialIntro = { title = "무간의 시련", text = "나도 한때는 권왕이라 불렸다. 끝없이 싸우다 끝없이 떨어졌지. 여기까지 내려온 너도 다르지 않을 것이다. 내 주먹을 끝까지 받아 내면, 이 끝없는 주먹을 너에게 넘겨주마." }
	st.trialHp = 2
	st.trialBoss = { hp = 5400, posture = 920, scale = 1.8, reach = 1.6, speed = 25, patterns = {
		P("charge", "무간쇄", 1, { length = 56, width = 9, warn = 0.8, cd = 6, times = 2, pose = "w_thrust", hit = hit(0, 0, 0, 28, 50, 0.9, 50) }),
		P("rain", "원혼의 손", 1, { count = 8, radius = 7, spread = 24, warn = 0.95, cd = 7, pose = "w_overhead", fx = "star", color = PALE, hit = hit(0, 0, 0, 24, 40, 0.8, 20) }),
		P("donut", "저승문", 2, { inner = 8, outer = 28, warn = 1.1, cd = 8, pose = "w_sweep", hit = hit(0, 0, 0, 32, 56, 1.0, 45) }),
		P("leap", "귀왕추", 2, { radius = 18, warn = 0.9, cd = 7, pose = "w_overhead", hit = hit(0, 0, 0, 36, 70, 1.1, 45, 20) }),
		P("rain", "업화비", 3, { count = 12, radius = 6, spread = 30, warn = 0.85, cd = 6, pose = "w_overhead", fx = "star", color = RED, hit = hit(0, 0, 0, 22, 38, 0.7, 20) }),
		P("quake", "귀왕강림", 3, { radius = 28, warn = 1.35, cd = 9, pose = "w_overhead", hit = hit(0, 0, 0, 54, 108, 1.4, 60, 24) }),
	} }
	table.insert(Config.Styles, st)
	st.index = #Config.Styles
	Config.STYLE_BY_ID[st.id] = st
	local HY0 = Config.HELL and Config.HELL.y or 8000
	Config.MASTERS.mugan = { name = "귀왕", at = Vector3.new(-165, HY0 + 1.6, 1150), region = "무간지옥 가장 깊은 곳 (지옥)", regionId = "mugan", secret = true,
		quote = "산 자의 발소리를 들은 지 천 년이 넘었구나.", rumor = "무간지옥 가장 깊은 곳, 무너진 왕좌에 생전에 권왕이었던 원혼이 앉아 있다더라" }
	-- 3.99.56판 전생의 업경 (염라전): 비추면 내가 가장 많이 쓰러뜨린 적이 거대해져 나를 심판하러 나온다 (사람마다 다르다)
	Config.KARMA_MIRROR = {
		at = Vector3.new(0, HY0 + 12, -1120), -- 염라전 앞마당 업경대 (궁 단 위, 높이 12)
		cd = 600, -- 한 사람이 다시 비추기까지 (초)
		life = 300, -- 이 안에 못 꺾으면 거울로 돌아간다
		minKills = 30, -- 이만큼은 쓰러뜨린 적이어야 비친다
		scale = 3, -- 원래 몸집의 배
		hpK = 0.8, -- 염라대왕 체력의 배
		gems = 400, shards = 4, mats = 3, scrolls = 2,
	}
end

-- 3.99.68판 극 둘: 극 무형검성 (보이지 않는 검) · 극 불사조권 (검은 불꽃, 죽음과 부활)
--   기술은 forgeSeq (연출 이름 vfx 는 ForgeFx.lua). 극 패시브: 싸우며 극 (100) 을 채우면 25초 동안 화신 (기술 넷이 화신의 것으로 · 연타 ×1.3)
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	-- 기술 피해를 k 배로 (극 등급 안에 맞춘다: 다른 극 권법 합 120 ~ 155)
	local function cutSkills(skills: any, k: number)
		local function walk(t: any)
			if type(t) ~= "table" then
				return
			end
			if type(t.dmg) == "number" then
				t.dmg *= k
			end
			for _, v in pairs(t) do
				if type(v) == "table" then
					walk(v)
				end
			end
		end
		for _, mv in pairs(skills) do
			walk(mv.mech)
		end
	end
	local function addStyle(st: any)
		st.rank = OLD_RANK[st.grade] or 1
		table.insert(Config.Styles, st)
		st.index = #Config.Styles
		Config.STYLE_BY_ID[st.id] = st
	end

	-- 🗡 극 무형검성: 명경권의 끝. 맑은 마음이 칼이 되어, 주먹을 휘두를 때마다 보이지 않는 검기가 공간을 벤다
	Config.GEUK_REQ.geuksword = { base = "myeonggyeong", lv = 20, rebirth = 3 }
	local SW = {
		id = "geuksword", name = "극 무형검성", hanja = "極無形劍聖", icon = "🗡", grade = "극", geuk = true, fx = "wind",
		color = Color3.fromRGB(225, 240, 255), color2 = Color3.fromRGB(120, 200, 255),
		palette = { Color3.fromRGB(235, 245, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 230, 160) },
		hidden = true, secret = true, realmReq = 16, styleReq = "myeonggyeong", trialHp = 14,
		unlockHint = "명경권을 숙련 20까지 쌓고 세 번 환생한 자만이, 세상 서쪽 끝 빈 들에 꽂힌 만 자루 검 사이에서 검성을 만난다",
		desc = "명경권의 끝. 거울처럼 맑아진 마음이 칼이 되었다. 손에는 아무것도 없는데, 휘두를 때마다 보이지 않는 검기가 공간을 가르고 한 박자 늦게 베인 자리가 빛난다. 극에 이르면 하늘에 만 자루 검이 떠 비처럼 내린다.",
		gimmick = "극 패시브 · 만검귀종: 싸우며 극 (100) 을 채우면 25초 동안 머리 위 하늘에 검의 고리가 서고, 0.6초마다 둘레 40칸의 적 넷에게 검이 내리꽂힌다 (막을 수 없다). 기술 넷이 검성의 기술로 바뀌고 연타 ×1.3. 검기: 세 번 맞힐 때마다 그 자리를 보이지 않는 검기가 한 번 더 벤다",
		deflect = 0.3, dodgeChance = 0.12, postureMult = 1.4, speed = 1.25, cdMult = 0.8, stance = "stance_muyeong",
		pulse = { every = 3, kind = "swordQi", radius = 8, delay = 0.2, name = "검기", dmg = 54, posture = 40, stun = 0.4, kb = 6, up = 2 },
		geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.0, dur = 25 },
		geukRain = { every = 0.6, n = 4, range = 40, delay = 0.25, hit = hit(0, 0, 0, 40, 40, 0.4, 4),
			-- 3.99.72판 검역 (영역 전개): 극을 채운 자리에 반지름 45칸의 검역이 8초 펼쳐져, 안의 적을 0.2초마다 벤다 (막을 수 없다 · 걸음 ×0.6)
			domain = { radius = 45, dur = 8, every = 0.2, slow = 0.6, hit = hit(0, 0, 0, 10, 8, 0.12, 0) } },
		combo = {
			{ id = "xg1", name = "무형일섬", pose = "palm_r", dur = 0.26, lunge = 4, hits = { hit(0.1, 7, 5, 26, 18, 0.3, 8) } },
			{ id = "xg2", name = "역섬", pose = "palm_l", dur = 0.26, lunge = 4, hits = { hit(0.1, 7, 5, 26, 18, 0.3, 8) } },
			{ id = "xg3", name = "쌍섬", pose = "back_spin_kick", dur = 0.4, lunge = 2, hits = { hit(0.15, 0, 8, 22, 20, 0.35, 12, nil, true), hit(0.28, 0, 8, 22, 20, 0.35, 12, nil, true) } },
			{ id = "xg4", name = "발검", pose = "push_palm", dur = 0.46, lunge = 6, hits = { hit(0.22, 10, 6, 44, 46, 0.6, 30) } },
		},
		heavy = { id = "xgH", name = "일도양단", pose = "king_hammer", dur = 0.58, lunge = 10, iframes = 0.2, hits = { hit(0.28, 12, 7, 78, 100, 0.9, 50, 8) } },
		finisher = { id = "xgF", name = "승천검", pose = "uppercut", dur = 0.6, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "xgE", name = "무형참", desc = "손날을 그으면 한 박자 뒤 앞으로 34칸이 보이지 않는 검기에 갈라진다. 갈라진 자리에 빛이 번쩍이고, 그 위를 열십자로 한 번 더 벤다", pose = "push_palm", dur = 0.7, cd = 7, chi = 22,
				mech = seq({
					{ t = 0.3, shape = "line", at = "self", length = 34, width = 5, vfx = "swCut", hit = hit(0, 0, 0, 74, 64, 0.6, 10) },
					{ t = 0.55, shape = "line", at = "self", length = 34, width = 9, vfx = "swCross", hit = hit(0, 0, 0, 52, 46, 0.5, 14) },
				}) },
			R = { id = "xgR", name = "검막", desc = "내 둘레에 보이지 않는 검이 휘몰아쳐 검의 장막이 된다 (그동안 무적). 둘레 15칸을 여섯 번 베고, 마지막에 장막이 바깥으로 터진다", pose = "back_spin_kick", dur = 1.1, cd = 10, chi = 25,
				mech = seq({
					{ t = 0.12, shape = "circle", at = "self", radius = 15, vfx = "swStorm", hit = hit(0, 0, 0, 24, 18, 0.3, 2) },
					{ t = 0.27, shape = "circle", at = "self", radius = 15, vfx = "swStorm", hit = hit(0, 0, 0, 24, 18, 0.3, 2) },
					{ t = 0.42, shape = "circle", at = "self", radius = 15, vfx = "swStorm", hit = hit(0, 0, 0, 24, 18, 0.3, 2) },
					{ t = 0.57, shape = "circle", at = "self", radius = 15, vfx = "swStorm", hit = hit(0, 0, 0, 24, 18, 0.3, 2) },
					{ t = 0.72, shape = "circle", at = "self", radius = 15, vfx = "swStorm", hit = hit(0, 0, 0, 24, 18, 0.3, 2) },
					{ t = 0.95, shape = "circle", at = "self", radius = 18, vfx = "swBurst", hit = hit(0, 0, 0, 70, 70, 0.7, 36, 8) },
				}, true) },
			G = { id = "xgG", name = "비검천강", desc = "가까운 적 여섯의 하늘에 빛의 검이 하나씩 맺혀 두 번 내리꽂힌다. 마지막에 내 발밑에 검의 진이 그려지고 둘레 24칸이 한꺼번에 베인다", pose = "ult_star", dur = 2.2, cd = 28, chi = 100, armor = true,
				mech = seq({
					{ t = 0.5, at = "each", n = 6, range = 32, radius = 6, vfx = "swFall", hit = hit(0, 0, 0, 120, 110, 0.8, 6, 6) },
					{ t = 1.0, at = "each", n = 6, range = 32, radius = 6, vfx = "swFall", hit = hit(0, 0, 0, 120, 110, 0.8, 6, 6) },
					{ t = 1.7, shape = "circle", at = "self", radius = 24, vfx = "swArray", big = true, hit = hit(0, 0, 0, 260, 280, 1.4, 50, 16) },
				}) },
			X = { id = "xgX", name = "만검귀종", desc = "초 오의 (그동안 무적). 하늘 가득 만 자루 검이 둥글게 떠오른다. 검이 네 번 비처럼 쏟아져 적 여덟을 꿰뚫고, 마지막에 모든 검이 하나로 모여 하늘만 한 검이 되어 내리꽂힌다 (둘레 50칸)", pose = "ult_star", dur = 3.6, cd = 55, chi = 150, armor = true,
				mech = seq({
					{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.4, vfx = "swSky" },
					{ t = 0.7, at = "each", n = 8, range = 40, radius = 7, vfx = "swRainX", hit = hit(0, 0, 0, 70, 60, 0.6, 4) },
					{ t = 1.2, at = "each", n = 8, range = 40, radius = 7, vfx = "swRainX", hit = hit(0, 0, 0, 70, 60, 0.6, 4) },
					{ t = 1.7, at = "each", n = 8, range = 40, radius = 7, vfx = "swRainX", hit = hit(0, 0, 0, 70, 60, 0.6, 4) },
					{ t = 2.2, at = "each", n = 8, range = 40, radius = 7, vfx = "swRainX", hit = hit(0, 0, 0, 70, 60, 0.6, 4) },
					{ t = 3.1, shape = "circle", at = "self", radius = 50, vfx = "swOne", big = true, hit = hit(0, 0, 0, 440, 480, 2.0, 80, 30) },
				}, true) },
		},
	}
	cutSkills(SW.skills, 0.75)
	-- 3.99.71판: 만검귀종 동안의 기술은 원래 기술의 복사본이 아니라 전혀 다른 기술 넷 (예전엔 피해만 조금 올라 바뀐 줄 몰랐다)
	local function swLine(n: number, gap: number, t0: number, dt: number, h: any): { any }
		local out = {}
		for i = 1, n do
			table.insert(out, { t = t0 + (i - 1) * dt, shape = "circle", at = "front", dist = i * gap, radius = 6, vfx = "swFall", hit = h })
		end
		return out
	end
	local eSteps = swLine(8, 5, 0.12, 0.06, hit(0, 0, 0, 46, 40, 0.5, 6, 4))
	SW.twilight = { name = "만검귀종", color = Color3.fromRGB(235, 245, 255), color2 = Color3.fromRGB(120, 200, 255), dmg = 1.3,
		pulse = { every = 2, kind = "swordQi", radius = 10, delay = 0.18, name = "검기 · 검성", dmg = 66, posture = 50, stun = 0.45, kb = 8, up = 3 },
		skills = {
			E = { id = "gsTE", name = "검우행", desc = "만검귀종의 기술. 앞으로 40칸에 걸쳐 빛의 검 여덟 자루가 차례로 내리꽂히며 길을 낸다", pose = "push_palm", dur = 0.8, cd = 6, chi = 20,
				mech = seq(eSteps) },
			R = { id = "gsTR", name = "검영보", desc = "만검귀종의 기술 (그동안 무적). 검의 그림자가 되어 세 번 앞으로 꺾어 달리며 지나는 자리를 열십자로 벤다", pose = "back_spin_kick", dur = 0.9, cd = 8, chi = 22,
				mech = seq({
					{ t = 0.1, dash = 12, shape = "line", at = "self", length = 14, width = 8, vfx = "swCross", hit = hit(0, 0, 0, 52, 40, 0.5, 8) },
					{ t = 0.35, dash = 12, shape = "line", at = "self", length = 14, width = 8, vfx = "swCross", hit = hit(0, 0, 0, 52, 40, 0.5, 8) },
					{ t = 0.6, dash = 12, shape = "line", at = "self", length = 14, width = 8, vfx = "swCross", hit = hit(0, 0, 0, 52, 40, 0.5, 8) },
					{ t = 0.8, shape = "circle", at = "self", radius = 16, vfx = "swBurst", hit = hit(0, 0, 0, 60, 60, 0.6, 30, 8) },
				}, true) },
			G = { id = "gsTG", name = "만검진", desc = "만검귀종의 기술. 발밑에 검의 진이 그려지며 둘레 28칸의 적을 끌어모으고, 진 안을 보이지 않는 검이 네 번 휘몰아친 뒤 진째 터진다", pose = "ult_star", dur = 2.2, cd = 22, chi = 90, armor = true,
				mech = seq({
					{ t = 0.2, shape = "circle", at = "self", radius = 28, pull = 40, vfx = "swArray", hit = hit(0, 0, 0, 60, 50, 0.5, 0) },
					{ t = 0.7, shape = "circle", at = "self", radius = 20, vfx = "swStorm", hit = hit(0, 0, 0, 40, 30, 0.4, 0) },
					{ t = 0.95, shape = "circle", at = "self", radius = 20, vfx = "swStorm", hit = hit(0, 0, 0, 40, 30, 0.4, 0) },
					{ t = 1.2, shape = "circle", at = "self", radius = 20, vfx = "swStorm", hit = hit(0, 0, 0, 40, 30, 0.4, 0) },
					{ t = 1.45, shape = "circle", at = "self", radius = 20, vfx = "swStorm", hit = hit(0, 0, 0, 40, 30, 0.4, 0) },
					{ t = 1.8, shape = "circle", at = "self", radius = 28, vfx = "swBurst", big = true, hit = hit(0, 0, 0, 230, 240, 1.4, 50, 16) },
				}) },
			X = { id = "gsTX", name = "천검강림", desc = "만검귀종의 초 오의 (그동안 무적). 하늘의 검 고리가 갈라지며 하늘만 한 검 세 자루가 가장 가까운 적 셋에게 차례로 내리꽂히고, 마지막에 둘레 50칸이 검기의 폭풍에 베인다", pose = "ult_star", dur = 3.6, cd = 45, chi = 140, armor = true,
				mech = seq({
					{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.4, vfx = "swSky" },
					{ t = 0.8, at = "each", n = 1, range = 45, radius = 18, vfx = "swOne", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 1.6, at = "each", n = 1, range = 45, radius = 18, vfx = "swOne", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 2.4, at = "each", n = 1, range = 45, radius = 18, vfx = "swOne", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 3.2, shape = "circle", at = "self", radius = 50, vfx = "swBurst", big = true, hit = hit(0, 0, 0, 300, 320, 1.8, 70, 26) },
				}, true) },
		} }
	addStyle(SW)
	Config.MASTERS.geuksword = { name = "무형검성", at = Vector3.new(-4400, 1.6, -1700), region = "세상 서쪽 끝 빈 들 (만검총)", regionId = "swordgrave", secret = true,
		quote = "칼을 찾느냐. 여기 만 자루가 꽂혀 있다만, 그 어느 것도 칼이 아니다.", rumor = "세상 서쪽 끝 아무것도 없는 들판에 녹슨 칼 만 자루가 꽂힌 무덤이 있고, 칼 없이 칼을 쓰는 노인이 산다더라" }

	-- 🔥 극 불사조권: 진 열화신권의 끝. 검은 불꽃으로 타 죽어도 잿더미에서 다시 일어난다
	Config.GEUK_REQ.geukphoenix = { base = "yeolhwa2", lv = 20, rebirth = 3 }
	local PH = {
		id = "geukphoenix", name = "극 불사조권", hanja = "極不死鳥拳", icon = "🐦", grade = "극", geuk = true, fx = "fire",
		color = Color3.fromRGB(40, 20, 30), color2 = Color3.fromRGB(255, 190, 80),
		palette = { Color3.fromRGB(30, 14, 22), Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 235, 170) },
		hidden = true, secret = true, realmReq = 16, styleReq = "yeolhwa2", trialHp = 14,
		unlockHint = "진 열화신권을 숙련 20까지 쌓고 세 번 환생한 자만이, 화염산 남동쪽 끝 잿더미 둥지에서 불사조를 만난다",
		desc = "진 열화신권의 끝. 불이 다 타고 남은 재에서 다시 피어오른 검은 불꽃. 주먹이 닿으면 검은 불이 붙고, 쓰러져도 잿더미에서 더 크게 일어선다. 극에 이르면 하늘을 덮는 불사조가 되어 날아다닌다.",
		gimmick = "열반: 쓰러질 때 한 번 잿더미에서 되살아난다 (체력 50%, 둘레 20칸에 검은 불꽃이 터진다. 120초에 한 번). 극 패시브 · 불사조 화신: 극 (100) 을 채우면 35초 동안 등에 검은 불꽃 날개, 걸음 ×1.4, 지나는 자리에 불길이 남아 둘레를 태우고 기술 넷이 화신의 기술로 바뀐다. 업염: 세 번 맞힐 때마다 그 자리에서 검은 불꽃이 터진다",
		deflect = 0.26, postureMult = 1.3, speed = 1.2, cdMult = 0.8, stance = "stance_fire",
		burn = { dmg = 14, dur = 4, every = 0.5 },
		phoenixRevive = { hp = 0.5, cd = 120, radius = 20, iframes = 1.5, hit = hit(0, 0, 0, 160, 160, 1.2, 50, 16) },
		pulse = { every = 3, kind = "blackFlame", radius = 9, delay = 0.15, name = "업염", dmg = 56, posture = 42, stun = 0.4, kb = 12, up = 4 },
		geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.0, dur = 35 },
		phoenixForm = { walk = 1.4, every = 0.5, radius = 12, hit = hit(0, 0, 0, 30, 20, 0.2, 0) },
		combo = {
			{ id = "gp1", name = "흑염수", pose = "palm_r", dur = 0.28, lunge = 4, hits = { hit(0.11, 6, 5, 26, 18, 0.35, 10) } },
			{ id = "gp2", name = "회염수", pose = "palm_l", dur = 0.28, lunge = 4, hits = { hit(0.11, 6, 5, 26, 18, 0.35, 10) } },
			{ id = "gp3", name = "익격", pose = "knee_strike", dur = 0.42, lunge = 2, hits = { hit(0.16, 5, 6, 22, 20, 0.4, 12, 10, true), hit(0.3, 5, 6, 22, 20, 0.35, 14) } },
			{ id = "gp4", name = "열반권", pose = "tidal_punch", dur = 0.5, lunge = 5, hits = { hit(0.24, 9, 6, 46, 46, 0.6, 36) } },
		},
		heavy = { id = "gpH", name = "재생추", pose = "thunder_hammer", dur = 0.62, lunge = 3, hits = { hit(0.32, 8, 8, 80, 100, 0.9, 52, 12, true) } },
		finisher = { id = "gpF", name = "비상", pose = "uppercut", dur = 0.6, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "gpE", name = "흑염탄", desc = "검은 불꽃의 깃털 다섯이 부채꼴로 날아가 앞으로 30칸을 꿰뚫고, 꽂힌 자리마다 불꽃이 터진다", pose = "push_palm", dur = 0.7, cd = 7, chi = 22,
				mech = seq({
					{ t = 0.15, shape = "cone", at = "self", length = 30, angle = 60, vfx = "phFeathers", hit = hit(0, 0, 0, 70, 60, 0.6, 12) },
					{ t = 0.45, at = "each", n = 5, range = 30, radius = 6, vfx = "phPop", hit = hit(0, 0, 0, 50, 40, 0.5, 8, 6) },
				}) },
			R = { id = "gpR", name = "화익비상", desc = "검은 불꽃 날개를 펴고 세 번 박차 내달린다 (그동안 무적). 박찰 때마다 날개가 둘레를 베고, 마지막에 하늘로 솟았다가 불꽃째 내리꽂힌다", pose = "flame_dash", dur = 1.0, cd = 10, chi = 25,
				mech = seq({
					{ t = 0.1, dash = 10, shape = "circle", at = "self", radius = 9, vfx = "phDash", hit = hit(0, 0, 0, 40, 30, 0.4, 14) },
					{ t = 0.32, dash = 10, shape = "circle", at = "self", radius = 9, vfx = "phDash", hit = hit(0, 0, 0, 40, 30, 0.4, 14) },
					{ t = 0.54, dash = 10, shape = "circle", at = "self", radius = 9, vfx = "phDash", hit = hit(0, 0, 0, 40, 30, 0.4, 14) },
					{ t = 0.85, shape = "circle", at = "self", radius = 15, vfx = "phDive", hit = hit(0, 0, 0, 80, 80, 0.8, 30, 12) },
				}, true) },
			G = { id = "gpG", name = "열반익", desc = "등 뒤로 하늘을 덮는 검은 불꽃 날개를 펼쳐 앞을 크게 휩쓴다. 날개에서 떨어진 불씨가 적 여섯에게 쏟아지고, 마지막에 둘레 24칸이 금빛으로 타오른다", pose = "ult_star", dur = 2.2, cd = 28, chi = 100, armor = true,
				mech = seq({
					{ t = 0.4, shape = "cone", at = "self", length = 34, angle = 160, vfx = "phWings", hit = hit(0, 0, 0, 130, 120, 0.9, 30, 10) },
					{ t = 1.0, at = "each", n = 6, range = 32, radius = 6, vfx = "phPop", hit = hit(0, 0, 0, 90, 80, 0.7, 8, 8) },
					{ t = 1.7, shape = "circle", at = "self", radius = 24, vfx = "phNova", big = true, hit = hit(0, 0, 0, 250, 270, 1.4, 50, 18) },
				}) },
			X = { id = "gpX", name = "불사강림", desc = "초 오의 (그동안 무적). 하늘이 재로 어두워지고 하늘을 덮는 검은 불사조가 내려앉는다. 불사조가 두 번 날개를 쳐 불의 깃털로 적 여덟을 꿰뚫고, 크게 한 바퀴 돌아 내리꽂히며 잿더미에서 금빛으로 다시 태어난다 (둘레 50칸)", pose = "ult_star", dur = 3.6, cd = 55, chi = 150, armor = true,
				mech = seq({
					{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.4, vfx = "phSky" },
					{ t = 0.9, at = "each", n = 8, range = 40, radius = 7, vfx = "phPop", hit = hit(0, 0, 0, 90, 70, 0.6, 6, 6) },
					{ t = 1.5, at = "each", n = 8, range = 40, radius = 7, vfx = "phPop", hit = hit(0, 0, 0, 90, 70, 0.6, 6, 6) },
					{ t = 2.3, shape = "circle", at = "self", radius = 40, pull = 30, vfx = "phCircle", hit = hit(0, 0, 0, 80, 60, 0.6, 0) },
					{ t = 3.1, shape = "circle", at = "self", radius = 50, vfx = "phRebirthX", big = true, hit = hit(0, 0, 0, 440, 480, 2.0, 80, 30) },
				}, true) },
		},
	}
	cutSkills(PH.skills, 0.72) -- 열반 (되살아남) 이 있어 조금 더 낮게
	PH.twilight = { name = "불사조 화신", color = Color3.fromRGB(30, 14, 22), color2 = Color3.fromRGB(255, 190, 80), dmg = 1.3,
		pulse = { every = 2, kind = "blackFlame", radius = 11, delay = 0.12, name = "업염 · 화신", dmg = 68, posture = 50, stun = 0.45, kb = 14, up = 5 },
		skills = {
			E = { id = "gpTE", name = "화조연탄", desc = "불사조 화신의 기술. 검은 불꽃 깃털이 세 번 부채꼴로 쏟아져 앞으로 32칸을 태운다", pose = "push_palm", dur = 0.8, cd = 6, chi = 20,
				mech = seq({
					{ t = 0.1, shape = "cone", at = "self", length = 32, angle = 70, vfx = "phFeathers", hit = hit(0, 0, 0, 40, 30, 0.4, 8) },
					{ t = 0.3, shape = "cone", at = "self", length = 32, angle = 70, vfx = "phFeathers", hit = hit(0, 0, 0, 40, 30, 0.4, 8) },
					{ t = 0.5, shape = "cone", at = "self", length = 32, angle = 70, vfx = "phFeathers", hit = hit(0, 0, 0, 40, 30, 0.4, 12) },
				}) },
			R = { id = "gpTR", name = "불새돌진", desc = "불사조 화신의 기술 (그동안 무적). 날개를 접고 불새가 되어 네 번 내리꽂히듯 내달리고, 마지막에 금빛으로 터진다", pose = "flame_dash", dur = 1.1, cd = 8, chi = 22,
				mech = seq({
					{ t = 0.1, dash = 11, shape = "circle", at = "self", radius = 10, vfx = "phDive", hit = hit(0, 0, 0, 40, 30, 0.4, 12) },
					{ t = 0.32, dash = 11, shape = "circle", at = "self", radius = 10, vfx = "phDive", hit = hit(0, 0, 0, 40, 30, 0.4, 12) },
					{ t = 0.54, dash = 11, shape = "circle", at = "self", radius = 10, vfx = "phDive", hit = hit(0, 0, 0, 40, 30, 0.4, 12) },
					{ t = 0.76, dash = 11, shape = "circle", at = "self", radius = 10, vfx = "phDive", hit = hit(0, 0, 0, 40, 30, 0.4, 12) },
					{ t = 0.98, shape = "circle", at = "self", radius = 18, vfx = "phNova", hit = hit(0, 0, 0, 70, 70, 0.7, 30, 10) },
				}, true) },
			G = { id = "gpTG", name = "겁화륜", desc = "불사조 화신의 기술. 불새가 둘레를 크게 돌아 불의 고리로 둘레 34칸의 적을 끌어모으고, 고리가 세 번 조였다가 겁화로 터진다", pose = "ult_star", dur = 2.2, cd = 22, chi = 90, armor = true,
				mech = seq({
					{ t = 0.2, shape = "circle", at = "self", radius = 34, pull = 40, vfx = "phCircle", hit = hit(0, 0, 0, 60, 50, 0.5, 0) },
					{ t = 0.8, shape = "circle", at = "self", radius = 20, vfx = "blackFlame", hit = hit(0, 0, 0, 50, 40, 0.4, 0) },
					{ t = 1.1, shape = "circle", at = "self", radius = 20, vfx = "blackFlame", hit = hit(0, 0, 0, 50, 40, 0.4, 0) },
					{ t = 1.4, shape = "circle", at = "self", radius = 20, vfx = "blackFlame", hit = hit(0, 0, 0, 50, 40, 0.4, 0) },
					{ t = 1.8, shape = "circle", at = "self", radius = 30, vfx = "phNova", big = true, hit = hit(0, 0, 0, 230, 240, 1.4, 50, 16) },
				}) },
			X = { id = "gpTX", name = "열반재생", desc = "불사조 화신의 초 오의 (그동안 무적). 하늘의 불사조가 세 번 내리꽂히며 적 셋을 차례로 태우고, 마지막에 잿더미에서 금빛 기둥으로 다시 태어나며 둘레 50칸을 태운다", pose = "ult_star", dur = 3.6, cd = 45, chi = 140, armor = true,
				mech = seq({
					{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.4, vfx = "phSky" },
					{ t = 0.8, at = "each", n = 1, range = 45, radius = 18, vfx = "phRebirthX", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 1.6, at = "each", n = 1, range = 45, radius = 18, vfx = "phRebirthX", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 2.4, at = "each", n = 1, range = 45, radius = 18, vfx = "phRebirthX", hit = hit(0, 0, 0, 200, 200, 1.2, 40, 16) },
					{ t = 3.2, shape = "circle", at = "self", radius = 50, vfx = "phNova", big = true, hit = hit(0, 0, 0, 300, 320, 1.8, 70, 26) },
				}, true) },
		} }
	addStyle(PH)
	Config.MASTERS.geukphoenix = { name = "불사조", at = Vector3.new(3250, 1.6, -1400), region = "화염산 남동쪽 끝 (잿더미 둥지)", regionId = "volcano", secret = true,
		quote = "나는 이미 아흔아홉 번 죽었다. 백 번째는 네 주먹으로 오겠느냐.", rumor = "화염산 남동쪽 끝, 꺼지지 않는 잿더미 둥지에 몇 번을 타 죽어도 다시 일어나는 자가 산다더라" }
end

-- 제작소 조리법: 환생 횟수 · 비급 조각 · 천상 재료 · 천정 · 은자 (은자는 지금 경지의 '은자 몫'으로 센다: Config.productCoins)
Config.FORGE = {
	{ style = "samwon", rebirth = 1, shards = 40, gems = 1500, coinShares = 20, mats = { bloodmoon = 12, thunderstone = 10, tidepearl = 12 } },
	{ style = "guryong", rebirth = 3, shards = 150, gems = 4000, coinShares = 40, mats = { thunderstone = 25, stardust = 20, petal = 30, bloodmoon = 20 } },
	{ style = "hondon", hidden = "ink", rebirth = 7, needStyles = { "mugeuk" }, shards = 400, gems = 10000, coinShares = 60, mats = { petal = 40, wine = 10, bloodmoon = 40, thunderstone = 40, tidepearl = 40, stardust = 40 } },
}
-- 3.99.49판 먹물 굴: 혼돈개천권은 마을 단로가 아니라 남서쪽 끝 빈 들판 땅 밑의 먹물 굴에서만 벼린다
--   들어가는 곳은 풀밭에 박힌 손바닥만 한 검은 돌 하나 (가까이 가야 손을 댈 수 있다). 지도에도 나오지 않는다
Config.INK_SHRINE = { entry = Vector3.new(-2400, 0, 4550), hall = Vector3.new(-2400, -120, 4550), radius = 44 }
function Config.forgeSite(r: any): Vector3
	return r.hidden == "ink" and Config.INK_SHRINE.hall or Config.FORGE_AT
end
Config.FORGE_BY_STYLE = {}
for _, r in ipairs(Config.FORGE) do
	Config.FORGE_BY_STYLE[r.style] = r
end
function Config.forgeCoins(r: any, realmIdx: number): number
	return r.coinShares * Config.productCoins(realmIdx)
end
-- 3.99.28판 정련: 벼린 권법을 +1 ~ +10. 단계마다 피해 +3%, 값은 조리법의 일부에서 시작해 단계마다 1.4배
function Config.refineCost(r: any, lv: number): any
	local k = Config.REFINE.part * Config.REFINE.growth ^ lv
	local mats = {}
	for id, n in pairs(r.mats) do
		mats[id] = math.max(1, math.ceil(n * k))
	end
	return { shards = math.max(1, math.ceil(r.shards * k)), gems = math.ceil(r.gems * k / 10) * 10, coinShares = math.max(1, math.ceil(r.coinShares * k)), mats = mats }
end

------------------------------------------------------------------------
-- 3.99.32판 기술 딜레이 손보기: E · R 이 늦게 터지거나 몸이 오래 묶이던 것
--   · 장치가 터지기까지 0.38초 넘게 걸리던 E · R 은 0.38초로 (화천붕 · 천근추 · 낙석추 · 폭염륜 · 풍압 · 천제의 창 등)
--   · 장치가 따로 도는 기술 (장판 · 충격 · 부채꼴 · 줄 · 표적 · 길 · 낙하 · 띄우기) 은 몸이 묶이는 시간을 0.95초까지만
--     (장치는 그대로 이어서 돈다. 몸을 옮기는 기술 · 붙잡기 · 연쇄는 건드리지 않는다)
------------------------------------------------------------------------
do
	local FREE = { zone = true, shock = true, cone = true, line = true, targets = true, trail = true, drop = true, launch = true, flameRing = true, freeze = true, storm = true }
	for _, st in ipairs(Config.Styles) do
		for _, slot in ipairs({ "E", "R" }) do
			local mv = st.skills and st.skills[slot]
			local m = mv and mv.mech
			if m and type(m.delay) == "number" and m.delay > 0.4 and not m.steps then
				m.delay = 0.38
			end
			if mv and m and FREE[m.kind] and mv.dur and mv.dur > 0.95 then
				mv.dur = 0.95
			end
		end
	end
end

-- 3.99.37판 권법 검토: 새로 만든 권법 넷의 기술 피해가 같은 등급보다 높았다 (기술 초당 피해 기준). 같은 등급 가운데 위쪽에 오게 줄인다
--   삼원혼천권 ×0.75 (신화) · 구룡패천권 ×0.72 (권왕) · 혼돈개천권 ×0.67 (신) · 귀화백골장 ×0.65 (윤회). 연타는 그대로
do
	local CUT = { samwon = 0.75, guryong = 0.72, hondon = 0.67, gwihwa = 0.65 }
	local function cut(t: any, k: number)
		if type(t) ~= "table" then
			return
		end
		if type(t.dmg) == "number" then
			t.dmg *= k
		end
		for _, v in pairs(t) do
			if type(v) == "table" then
				cut(v, k)
			end
		end
	end
	for id, k in pairs(CUT) do
		local st = Config.STYLE_BY_ID[id]
		if st then
			for _, mv in pairs(st.skills) do
				cut(mv.mech, k)
			end
		end
	end
end

-- 3.99.32판 후원: 개발자 상품 (productId = 로블록스 사이트에서 만든 번호, 0이면 '준비 중'). 힘은 오르지 않는다. 이름 앞에 💝, 후원 순위
Config.DONATIONS = {
	{ id = "don25", productId = 3748712799, price = 25, icon = "🍵", name = "차 한 잔", give = { donate = 25 } },
	{ id = "don100", productId = 3748712898, price = 100, icon = "🕯", name = "향 한 자루", give = { donate = 100 } },
	{ id = "don500", productId = 3748712964, price = 500, icon = "🏮", name = "등불 하나", give = { donate = 500 } },
	{ id = "don1000", productId = 3748713152, price = 1000, icon = "🏯", name = "전각 기둥 하나", give = { donate = 1000 } },
	{ id = "don5000", productId = 3748713252, price = 5000, icon = "🐉", name = "용의 비늘", give = { donate = 5000 } },
	{ id = "don10001", productId = 3748713370, price = 10001, icon = "🌌", name = "신의 계획", give = { donate = 10001 } },
}
for _, d in ipairs(Config.DONATIONS) do
	Config.PRODUCT_BY_ID[d.id] = d
end

------------------------------------------------------------------------
-- 3.99.41판 혼돈개천권의 신 패시브 (신 삼재권의 신 채우기처럼)
--   · 먹 매듭: 연타 · 강타를 세 번 맞힐 때마다 상대 자리에서 먹이 엉켜 조였다 터진다 (둘레를 끌어당긴다)
--   · 혼돈 채우기: 싸우며 혼돈 (100) 을 채우면 「혼돈화신」 25초. 몸에 먹 줄기가 쉬지 않고 휘감기고, 연타 피해 ×1.3,
--     먹 매듭이 두 번마다 더 크게, 기술 넷이 화신의 기술로 바뀐다 (더 세고 크다)
------------------------------------------------------------------------
do
	local st = Config.STYLE_BY_ID.hondon
	if st then
		st.pulse = { every = 3, kind = "inkKnot", radius = 11, delay = 0.15, name = "먹 매듭", dmg = 56, posture = 46, stun = 0.45, kb = 12, up = 3, pull = 18 }
		st.geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.2, dur = 25 }
		st.inkForm = true -- 3.99.42판: 황혼 (일월극변) 이 아니라 혼돈화신 (세상은 그대로)
		-- 3.99.46판 혼돈옥 (영역): 화신이 되는 순간 먹의 영역이 펼쳐지고, 가장 가까운 적 하나 (40칸 안) 를 그 안으로 끌어와 6초 가둔다 (0.5초마다 친다, 막을 수 없다)
		st.inkPrison = { range = 40, radius = 9, domain = 24, dur = 6, every = 0.5, dmg = 40, posture = 40 } -- 영역 반지름 24 (보이는 것), 묶인 적은 가운데 9칸 안
		local sk = {}
		for slot, mv in pairs(st.skills) do
			local c = deepCopy(mv)
			c.id = string.sub(mv.id, 1, -2) .. "T" .. string.sub(mv.id, -1) -- 끝 글자 (G · X) 는 그대로 남게
			c.name = mv.name .. " · 화신"
			local function up(t: any)
				if type(t) ~= "table" then
					return
				end
				if type(t.dmg) == "number" then
					t.dmg *= 1.15
				end
				if type(t.radius) == "number" and t.radius > 2 then
					t.radius *= 1.15
				end
				for _, v in pairs(t) do
					if type(v) == "table" then
						up(v)
					end
				end
			end
			up(c.mech)
			c.cd = (mv.cd or 10) * 0.8
			sk[slot] = c
		end
		st.twilight = {
			name = "혼돈화신",
			color = Color3.fromRGB(20, 18, 26),
			color2 = Color3.fromRGB(255, 210, 110),
			dmg = 1.3,
			pulse = { every = 2, kind = "inkKnot", radius = 14, delay = 0.12, name = "먹 매듭 · 화신", dmg = 70, posture = 56, stun = 0.5, kb = 14, up = 4, pull = 24 },
			skills = sk,
		}
		st.gimmick = "혼돈 채우기: 싸우며 혼돈 (100) 을 채우면 25초 동안 「혼돈화신」. 몸에 먹 줄기가 휘감기고 연타 피해 ×1.3, 기술 넷이 화신의 기술로 바뀐다 (더 세고 크고 대기가 짧다). 먹 매듭: 세 번 맞힐 때마다 상대 자리에서 먹이 엉켜 조였다 터진다 (화신이면 두 번마다 더 크게). 막기와 흘리기가 가장 단단하고 (균형 ×1.5), 모든 기술 대기 20% 짧음. 초 오의(X)가 있다"
	end
end

------------------------------------------------------------------------
-- 3.99.47판 기술 겹침 손보기: 초 오의가 다른 기술 (R · 오의) 과 같은 장치였던 것을 모두 새 기술로
--   명경권 초 오의 (R 경중분신과 같았다) · 신 삼재권 초 오의 (오의 · E와 같은 붙잡기) · 운류장 오의 (R과 같은 장판)
--   철쇄금나수 오의 (E · R과 같은 붙잡기) · 질풍연권 오의 (E · R과 같은 돌진)
------------------------------------------------------------------------
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	local function setSkill(id: string, slot: string, over: any)
		local st = Config.STYLE_BY_ID[id]
		local mv = st and st.skills[slot]
		if not mv then
			return
		end
		for k, v in pairs(over) do
			mv[k] = v
		end
	end
	setSkill("myeonggyeong", "X", {
		desc = "초 오의 (그동안 무적). 둘레에 하늘까지 닿는 거울 벽이 둥글게 선다. 거울과 거울 사이를 빛이 세 번 튕겨 다니며 적 여덟을 꿰뚫고, 마지막에 거울이 모두 깨지며 조각이 사방으로 쏟아진다",
		pose = "mg_shatter", dur = 3.0,
		mech = seq({
			{ t = 0.3, shape = "circle", at = "self", radius = 28, life = 2.4, vfx = "mirrorDome" },
			{ t = 0.9, at = "each", n = 8, range = 32, radius = 6, vfx = "mirrorBeam", hit = hit(0, 0, 0, 40, 46, 0.5, 6, 6) },
			{ t = 1.3, at = "each", n = 8, range = 32, radius = 6, vfx = "mirrorBeam", hit = hit(0, 0, 0, 40, 46, 0.5, 6, 6) },
			{ t = 1.7, at = "each", n = 8, range = 32, radius = 6, vfx = "mirrorBeam", hit = hit(0, 0, 0, 40, 46, 0.5, 6, 6) },
			{ t = 2.5, shape = "circle", at = "self", radius = 28, vfx = "mirrorShatter", big = true, hit = hit(0, 0, 0, 60, 80, 1.2, 40, 16) },
		}, true),
	})
	setSkill("sinsamjae", "X", {
		name = "삼재귀일", -- 3.99.87판: 신의 모습 초 오의 '천지개벽 · 신' 과 헷갈려 이름을 바꿨다
		desc = "초 오의 (그동안 무적). 하늘 · 땅 · 사람이 차례로 친다. 하늘에서 빛기둥이 적 여섯에게 꽂히고, 땅이 내 둘레로 갈라져 솟구치고, 거대한 신의 주먹이 적 여섯을 내리친다. 마지막에 셋이 하나로 모여 천지가 다시 열린다",
		pose = "sn_get", dur = 3.8,
		mech = seq({
			{ t = 0.6, at = "each", n = 6, range = 34, radius = 10, vfx = "heavenStrike", hit = hit(0, 0, 0, 200, 220, 1.0, 20, 14) },
			{ t = 1.5, shape = "circle", at = "self", radius = 30, vfx = "earthSplit", hit = hit(0, 0, 0, 200, 240, 1.2, 40, 24) },
			{ t = 2.4, at = "each", n = 6, range = 34, radius = 10, vfx = "manFist", hit = hit(0, 0, 0, 260, 300, 1.2, 60, 10) },
			{ t = 3.3, shape = "circle", at = "self", radius = 34, vfx = "sinGenesis", big = true, hit = hit(0, 0, 0, 240, 260, 1.6, 80, 30) },
		}, true),
	})
	setSkill("unryu", "G", {
		desc = "구름이 둘레 22칸에 소용돌이치며 적을 끌어당긴다. 구름 기둥이 세 번 적 여섯의 발밑에서 솟구치고, 마지막에 모든 구름이 한꺼번에 터져 흩어진다",
		mech = seq({
			{ t = 0.2, shape = "circle", at = "self", radius = 22, pull = 20, life = 1.7, vfx = "cloudVortex", hit = hit(0, 0, 0, 12, 12, 0.35, 0) },
			{ t = 0.6, at = "each", n = 6, range = 24, radius = 6, vfx = "cloudPillar", hit = hit(0, 0, 0, 22, 22, 0.4, 6, 12) },
			{ t = 1.0, at = "each", n = 6, range = 24, radius = 6, vfx = "cloudPillar", hit = hit(0, 0, 0, 22, 22, 0.4, 6, 12) },
			{ t = 1.4, at = "each", n = 6, range = 24, radius = 6, vfx = "cloudPillar", hit = hit(0, 0, 0, 22, 22, 0.4, 6, 12) },
			{ t = 1.9, shape = "circle", at = "self", radius = 22, vfx = "cloudBurst", big = true, hit = hit(0, 0, 0, 40, 46, 0.8, 30, 10) },
		}),
	})
	setSkill("cheolsae", "G", {
		desc = "쇠사슬 여섯 줄을 둘레로 던져 적을 한가운데로 끌어온다. 끌려온 적을 사슬로 두 번 휘감아 조이고, 마지막에 사슬째 땅에 내리꽂는다",
		mech = seq({
			{ t = 0.3, shape = "circle", at = "self", radius = 20, pull = 40, vfx = "chainReel", hit = hit(0, 0, 0, 20, 30, 0.6, 0) },
			{ t = 0.9, shape = "circle", at = "self", radius = 10, vfx = "chainSpin", hit = hit(0, 0, 0, 30, 40, 0.6, 4) },
			{ t = 1.4, shape = "circle", at = "self", radius = 10, vfx = "chainSpin", hit = hit(0, 0, 0, 30, 40, 0.6, 4) },
			{ t = 1.9, shape = "circle", at = "self", radius = 14, vfx = "chainSlam", big = true, hit = hit(0, 0, 0, 50, 70, 1.0, 30, 16) },
		}, true),
	})
	setSkill("jilpung", "G", {
		desc = "바람이 되어 사라진다 (무적). 둘레의 적 여섯을 바람의 칼날이 세 번 가로지르고, 마지막에 한가운데서 회오리가 솟아 모두 띄운다",
		mech = seq({
			{ t = 0.15, at = "each", n = 6, range = 30, radius = 5, vfx = "galeSlash", hit = hit(0, 0, 0, 9, 12, 0.4, 4, 6) },
			{ t = 0.45, at = "each", n = 6, range = 30, radius = 5, vfx = "galeSlash", hit = hit(0, 0, 0, 9, 12, 0.4, 4, 6) },
			{ t = 0.75, at = "each", n = 6, range = 30, radius = 5, vfx = "galeSlash", hit = hit(0, 0, 0, 9, 12, 0.4, 4, 6) },
			{ t = 1.15, shape = "circle", at = "self", radius = 14, pull = 16, vfx = "galeTornado", big = true, hit = hit(0, 0, 0, 34, 44, 0.9, 10, 18) },
		}, true),
	})
end

------------------------------------------------------------------------
-- 3.99.86판 화신 기술을 새로: 혼돈화신 · 만검귀종 · 불사조 화신의 기술이 평소 기술을 키우거나 평소 연출을 섞어 써서,
--   모습이 바뀌어도 새로 보이는 것이 없었다. 화신의 기술 넷을 평소와 겹치지 않는 장치 · 연출로 (세기는 예전 화신 기술 그대로)
------------------------------------------------------------------------
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	local NEW: { [string]: any } = {}
	-- 🖌 혼돈화신: 먹비 · 먹의 분신 · 한 획의 글자 · 하늘에서 내려오는 먹의 그물
	NEW.hondon = {
		E = { id = "hdTE", name = "묵우", desc = "혼돈화신의 기술. 하늘에서 먹비가 쏟아져 가까운 적 여섯을 두 번 적시고, 앞의 땅에 먹이 크게 번진다", pose = "void_point", dur = 0.9, cd = 5.6, chi = 20,
			mech = seq({
				{ t = 0.15, at = "each", n = 6, range = 28, radius = 6, vfx = "inkRain", hit = hit(0, 0, 0, 45, 40, 0.4, 6, 4) },
				{ t = 0.45, at = "each", n = 6, range = 28, radius = 6, vfx = "inkRain", hit = hit(0, 0, 0, 45, 40, 0.4, 6, 4) },
				{ t = 0.75, shape = "circle", at = "front", dist = 16, radius = 10, vfx = "inkSplash", hit = hit(0, 0, 0, 40, 40, 0.5, 14, 6) },
			}) },
		R = { id = "hdTR", name = "묵영분신", desc = "혼돈화신의 기술. 몸에서 먹으로 된 분신 셋이 갈라져 나와 가까운 적에게 차례로 덮쳐 든다. 세 번 덮치고 먹물로 흩어진다", pose = "void_sink", dur = 1.0, cd = 7.2, chi = 26,
			mech = seq({
				{ t = 0.1, at = "each", n = 3, range = 26, radius = 6, vfx = "inkClone", hit = hit(0, 0, 0, 48, 48, 0.5, 10, 6) },
				{ t = 0.4, at = "each", n = 3, range = 26, radius = 6, vfx = "inkClone", hit = hit(0, 0, 0, 48, 48, 0.5, 10, 6) },
				{ t = 0.7, at = "each", n = 3, range = 26, radius = 6, vfx = "inkClone", hit = hit(0, 0, 0, 48, 48, 0.5, 14, 10) },
			}) },
		G = { id = "hdTG", name = "일필휘지", desc = "혼돈화신의 기술. 하늘만 한 붓이 둘레 30칸 땅에 한 획으로 커다란 글자를 써 내려가며 적을 끌어모으고, 글자가 다 쓰이는 순간 먹이 금빛으로 터진다", pose = "ult_taiji", dur = 2.2, cd = 22, chi = 100, armor = true,
			mech = seq({
				{ t = 0.2, shape = "circle", at = "self", radius = 30, pull = 30, life = 1.3, vfx = "inkGlyph", hit = hit(0, 0, 0, 60, 60, 0.5, 0) },
				{ t = 1.6, shape = "circle", at = "self", radius = 30, vfx = "inkGlyphBurst", big = true, hit = hit(0, 0, 0, 263, 280, 1.5, 60, 26) },
			}) },
		X = { id = "hdTX", name = "만묵천라", desc = "혼돈화신의 초 오의 (그동안 무적). 하늘에서 글자로 엮인 먹의 그물이 둘레 44칸을 덮는다. 그물에 걸린 적 열에게 봉인의 글자가 두 번 찍혀 터지고, 마지막에 그물이 한 점으로 조여들며 산산이 흩어진다", pose = "ult_star", dur = 3.4, cd = 44, chi = 150, armor = true,
			mech = seq({
				{ t = 0.05, shape = "circle", at = "self", radius = 44, life = 3.0, vfx = "inkNet" },
				{ t = 1.0, at = "each", n = 10, range = 44, radius = 6, vfx = "inkSeal", hit = hit(0, 0, 0, 60, 60, 0.6, 6, 8) },
				{ t = 1.8, at = "each", n = 10, range = 44, radius = 6, vfx = "inkSeal", hit = hit(0, 0, 0, 60, 60, 0.6, 6, 8) },
				{ t = 2.8, shape = "circle", at = "self", radius = 44, vfx = "inkNetBurst", big = true, hit = hit(0, 0, 0, 427, 440, 1.8, 80, 30) },
			}, true) },
	}
	-- 🗡 만검귀종: 검을 버린 검. 지평선을 가르는 한 줄 · 사라졌다 나타나는 걸음 · 검 만 자루가 하나로 · 아무것도 없는 베기
	NEW.geuksword = {
		E = { id = "gsTE", name = "일섬천리", desc = "만검귀종의 기술. 아무것도 보이지 않다가, 한 박자 뒤 앞으로 50칸에 지평선 같은 흰 줄이 그어지고 세상이 그 줄을 따라 어긋나며 갈라진다", pose = "push_palm", dur = 0.8, cd = 6, chi = 20,
			mech = seq({
				{ t = 0.15, shape = "line", at = "self", length = 50, width = 5, vfx = "swHorizon", hit = hit(0, 0, 0, 120, 90, 0.4, 0) },
				{ t = 0.55, shape = "line", at = "self", length = 50, width = 7, vfx = "swHorizonSplit", hit = hit(0, 0, 0, 240, 160, 0.7, 16, 6) },
			}) },
		R = { id = "gsTR", name = "검심보", desc = "만검귀종의 기술 (그동안 무적). 몸이 사라졌다가 가까운 적 넷의 등 뒤에 차례로 나타나 벤다. 세 번 돌고 제자리에서 칼을 거두면 둘레가 한꺼번에 베인다", pose = "back_spin_kick", dur = 1.0, cd = 8, chi = 22,
			mech = seq({
				{ t = 0.1, at = "each", n = 4, range = 30, radius = 6, vfx = "swBlink", hit = hit(0, 0, 0, 54, 40, 0.5, 8) },
				{ t = 0.35, at = "each", n = 4, range = 30, radius = 6, vfx = "swBlink", hit = hit(0, 0, 0, 54, 40, 0.5, 8) },
				{ t = 0.6, at = "each", n = 4, range = 30, radius = 6, vfx = "swBlink", hit = hit(0, 0, 0, 54, 40, 0.5, 8) },
				{ t = 0.85, shape = "circle", at = "self", radius = 14, vfx = "swSheath", hit = hit(0, 0, 0, 54, 60, 0.6, 30, 8) },
			}, true) },
		G = { id = "gsTG", name = "만검귀일", desc = "만검귀종의 기술. 머리 위 검의 고리가 손으로 모여 한 자루의 거대한 검이 된다. 그 검으로 둘레 26칸을 두 바퀴 베어 돌고, 마지막에 앞으로 46칸을 꿰뚫어 찌른다", pose = "ult_star", dur = 2.2, cd = 22, chi = 100, armor = true,
			mech = seq({
				{ t = 0.2, shape = "circle", at = "self", radius = 1, life = 0.6, vfx = "swGather" },
				{ t = 0.85, shape = "circle", at = "self", radius = 26, vfx = "swSpinCut", hit = hit(0, 0, 0, 120, 100, 0.6, 20) },
				{ t = 1.25, shape = "circle", at = "self", radius = 26, vfx = "swSpinCut", hit = hit(0, 0, 0, 120, 100, 0.6, 20) },
				{ t = 1.75, shape = "line", at = "self", length = 46, width = 12, vfx = "swGiantThrust", big = true, hit = hit(0, 0, 0, 210, 220, 1.4, 60, 10) },
			}) },
		X = { id = "gsTX", name = "무검", desc = "만검귀종의 초 오의 (그동안 무적). 검의 고리도, 빛도, 소리도 사라진다. 하얗게 멈춘 세상에서 둘레 50칸의 적 열둘에게 가는 칼금만 두 번 그어지고, 세상이 다시 흐르는 순간 그어진 모든 칼금이 한꺼번에 터진다", pose = "ult_star", dur = 3.6, cd = 45, chi = 150, armor = true,
			mech = seq({
				{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.0, vfx = "swVoid" },
				{ t = 1.0, at = "each", n = 12, range = 50, radius = 5, vfx = "swSilentMark", hit = hit(0, 0, 0, 50, 40, 0.3, 0) },
				{ t = 1.6, at = "each", n = 12, range = 50, radius = 5, vfx = "swSilentMark", hit = hit(0, 0, 0, 50, 40, 0.3, 0) },
				{ t = 3.0, shape = "circle", at = "self", radius = 50, vfx = "swAfterSilence", big = true, hit = hit(0, 0, 0, 800, 600, 1.8, 70, 26) },
			}, true) },
	}
	-- 🐦 불사조 화신: 불새 떼 · 불꽃 회오리 · 해가 되어 떨어지기 · 천 마리 새가 돌아와 알을 깨고 나온다
	NEW.geukphoenix = {
		E = { id = "gpTE", name = "불새떼", desc = "불사조 화신의 기술. 날개깃에서 작은 불새 떼가 쏟아져 나와 나선을 그리며 가까운 적 여섯에게 세 번 덮친다", pose = "push_palm", dur = 0.9, cd = 6, chi = 20,
			mech = seq({
				{ t = 0.15, at = "each", n = 6, range = 30, radius = 5, vfx = "phSwarm", hit = hit(0, 0, 0, 40, 30, 0.4, 6) },
				{ t = 0.4, at = "each", n = 6, range = 30, radius = 5, vfx = "phSwarm", hit = hit(0, 0, 0, 40, 30, 0.4, 6) },
				{ t = 0.65, at = "each", n = 6, range = 30, radius = 5, vfx = "phSwarm", hit = hit(0, 0, 0, 40, 30, 0.4, 10) },
			}) },
		R = { id = "gpTR", name = "화염선회", desc = "불사조 화신의 기술 (그동안 무적). 두 날개로 몸을 감싸고 불꽃 회오리가 되어 네 번 휘돌며 앞으로 나아간다. 마지막에 날개를 활짝 펴며 불꽃을 털어 낸다", pose = "flame_dash", dur = 1.1, cd = 8, chi = 22,
			mech = seq({
				{ t = 0.1, dash = 7, shape = "circle", at = "self", radius = 10, vfx = "phSpin", hit = hit(0, 0, 0, 45, 30, 0.4, 6, 4) },
				{ t = 0.3, dash = 7, shape = "circle", at = "self", radius = 10, vfx = "phSpin", hit = hit(0, 0, 0, 45, 30, 0.4, 6, 4) },
				{ t = 0.5, dash = 7, shape = "circle", at = "self", radius = 10, vfx = "phSpin", hit = hit(0, 0, 0, 45, 30, 0.4, 6, 4) },
				{ t = 0.7, dash = 7, shape = "circle", at = "self", radius = 10, vfx = "phSpin", hit = hit(0, 0, 0, 45, 30, 0.4, 6, 4) },
				{ t = 0.95, shape = "circle", at = "self", radius = 16, vfx = "phWingBurst", hit = hit(0, 0, 0, 50, 60, 0.6, 30, 10) },
			}, true) },
		G = { id = "gpTG", name = "낙일조", desc = "불사조 화신의 기술. 하늘 높이 날아올라 작은 해가 된다. 해가 되어 둘레 30칸에 그대로 떨어져 땅을 녹이고, 녹은 땅에서 재의 물결이 바깥으로 번진다", pose = "ult_star", dur = 2.0, cd = 22, chi = 100, armor = true,
			mech = seq({
				{ t = 0.15, shape = "circle", at = "self", radius = 1, life = 1.1, vfx = "phAscend" },
				{ t = 1.3, shape = "circle", at = "self", radius = 30, vfx = "phSunDive", big = true, hit = hit(0, 0, 0, 340, 300, 1.5, 50, 18) },
				{ t = 1.6, shape = "ring", at = "self", inner = 10, radius = 34, vfx = "phAshWave", hit = hit(0, 0, 0, 100, 80, 0.6, 30, 6) },
			}) },
		X = { id = "gpTX", name = "만조귀소", desc = "불사조 화신의 초 오의 (그동안 무적). 하늘을 가득 메운 불새 천 마리가 사방에서 돌아와 적 여덟에게 네 번 꽂힌다. 마지막에 새들이 모두 내 둘레에 모여 불꽃의 알이 되고, 알이 깨지며 둘레 50칸이 타오른다", pose = "ult_star", dur = 3.6, cd = 45, chi = 150, armor = true,
			mech = seq({
				{ t = 0.05, shape = "circle", at = "self", radius = 50, life = 3.0, vfx = "phFlock" },
				{ t = 0.8, at = "each", n = 8, range = 45, radius = 7, vfx = "phConverge", hit = hit(0, 0, 0, 60, 50, 0.5, 8, 6) },
				{ t = 1.3, at = "each", n = 8, range = 45, radius = 7, vfx = "phConverge", hit = hit(0, 0, 0, 60, 50, 0.5, 8, 6) },
				{ t = 1.8, at = "each", n = 8, range = 45, radius = 7, vfx = "phConverge", hit = hit(0, 0, 0, 60, 50, 0.5, 8, 6) },
				{ t = 2.3, at = "each", n = 8, range = 45, radius = 7, vfx = "phConverge", hit = hit(0, 0, 0, 60, 50, 0.5, 8, 6) },
				{ t = 3.0, shape = "circle", at = "self", radius = 50, vfx = "phHatch", big = true, hit = hit(0, 0, 0, 660, 560, 1.8, 70, 26) },
			}, true) },
	}
	for id, sk in pairs(NEW) do
		local st = Config.STYLE_BY_ID[id]
		if st and st.twilight then
			st.twilight.skills = sk
		end
	end
end

------------------------------------------------------------------------
-- 3.99.87판 신의 모습 기술을 새로: 신 삼재권이 신이 되면 E 는 천하패권 E 와 같은 돌진 연쇄, R 은 초·벽력신권 R 과 같은 벼락 낙하를
--   빌려 썼고 G 는 신만의 그림이 없었다. 금빛 후광 · 하늘의 손가락 · 만다라로 (세기는 그대로). X 천지개벽 · 신은 얻을 때의 그 동작이라 그대로
------------------------------------------------------------------------
do
	local st = Config.STYLE_BY_ID.sinsamjae
	local tw = st and st.twilight
	local sk = tw and (tw.skills or tw)
	if sk then
		sk.E = { id = "snsE", name = "신보", desc = "신의 걸음 (그동안 무적). 몸이 빛이 되어 가까운 적 다섯 앞에 차례로 내려서며 두 번 친다. 내려선 자리마다 금빛 발자국이 남고, 마지막에 머리 뒤의 후광이 둘레로 터진다", pose = "flying_kick", dur = 0.95, cd = 5, chi = 22,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.06, at = "each", n = 5, range = 44, radius = 7, vfx = "godStep", hit = hit(0, 0, 0, 110, 90, 0.6, 20, 10) },
				{ t = 0.4, at = "each", n = 5, range = 44, radius = 7, vfx = "godStep", hit = hit(0, 0, 0, 110, 90, 0.6, 26, 12) },
				{ t = 0.8, shape = "circle", at = "self", radius = 18, vfx = "godHalo", hit = hit(0, 0, 0, 230, 200, 1.0, 50, 18) },
			} } }
		sk.R = { id = "snsR", name = "신벌", desc = "하늘이 열리고 하늘만 한 손가락 하나가 가장 가까운 적을 내리누른다 (그동안 무적). 눌린 자리에서 땅이 열십자로 금빛으로 갈라진다", pose = "point_sky", dur = 1.0, cd = 8, chi = 26,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.4, at = "each", n = 1, range = 40, radius = 13, vfx = "godFinger", hit = hit(0, 0, 0, 180, 170, 1.2, 70, -10) },
				{ t = 0.75, at = "each", n = 1, range = 40, radius = 16, vfx = "godCrossCrack", hit = hit(0, 0, 0, 100, 100, 0.8, 50, 14) },
			} } }
		sk.G = { id = "snsG", name = "신역", desc = "몸이 떠오르며 둘레 30칸에 금빛 만다라가 펼쳐져 천천히 돈다 (그동안 무적). 만다라의 열두 문양이 세 번 빛줄기를 쏘아 안의 적을 꿰뚫고, 마지막에 만다라가 한 점으로 접히며 터진다", pose = "air_spin", dur = 3.0, cd = 24, chi = 100, armor = true,
			mech = { kind = "forgeSeq", iframes = true, steps = {
				{ t = 0.2, shape = "circle", at = "self", radius = 30, pull = 26, life = 2.4, vfx = "godMandala", hit = hit(0, 0, 0, 100, 100, 0.6, 0) },
				{ t = 0.9, at = "each", n = 8, range = 30, radius = 7, vfx = "godSigilBeam", hit = hit(0, 0, 0, 200, 180, 0.8, 20, 10) },
				{ t = 1.4, at = "each", n = 8, range = 30, radius = 7, vfx = "godSigilBeam", hit = hit(0, 0, 0, 200, 180, 0.8, 20, 10) },
				{ t = 1.9, at = "each", n = 8, range = 30, radius = 7, vfx = "godSigilBeam", hit = hit(0, 0, 0, 200, 180, 0.8, 20, 10) },
				{ t = 2.6, shape = "circle", at = "self", radius = 30, vfx = "godMandalaClose", big = true, hit = hit(0, 0, 0, 640, 600, 1.8, 50, 24) },
			} } }
	end
end

------------------------------------------------------------------------
-- 3.100판 🗿 극 거신권: 싸울수록 몸이 커지고, 극을 채우면 산만 한 거신이 된다 (거신화).
--   얻는 법: 세 번 환생한 몸으로 세상 남서쪽 끝 거신의 유적에서 잠든 거신을 깨워 쓰러뜨린다 (3.102.40판: 게임패스는 극 천쇄권으로 옮겨 거신권은 유적에서만)
------------------------------------------------------------------------
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	Config.TITAN = {
		at = Vector3.new(-3600, 0, 3000), -- 거신의 유적 (지도에 나오지 않는다)
		rebirth = 3, -- 깨울 수 있는 환생 수
		cd = 600, -- 한 사람이 다시 깨우기까지 (초)
		life = 360, -- 이 안에 못 꺾으면 다시 잠든다
		gems = 600, shards = 8, mats = 4, scrolls = 3, -- 꺾을 때마다
	}
	local GT: any = {
		id = "geukgiant", name = "극 거신권", hanja = "極巨神拳", icon = "🗿", grade = "극", geuk = true, fx = "gold",
		color = Color3.fromRGB(196, 160, 120), color2 = Color3.fromRGB(255, 160, 60),
		palette = { Color3.fromRGB(196, 160, 120), Color3.fromRGB(255, 160, 60), Color3.fromRGB(170, 205, 255) },
		hidden = true,
		unlockHint = "세 번 환생한 몸으로, 세상 남서쪽 끝 거신의 유적에서 잠든 거신을 깨워 쓰러뜨린다",
		desc = "산을 짊어지고 잠든 거신의 주먹. 싸울수록 몸이 조금씩 커지고, 한 걸음마다 땅이 울린다. 극에 이르면 산만 한 거신이 되어 땅을 들어 올려 뒤집는다.",
		gimmick = "자라기: 맞힐 때마다 몸이 조금씩 커진다 (최대 1.4배, 싸움을 멈추면 돌아온다). 네 번 맞힐 때마다 발밑이 울린다. 극 패시브 · 거신화: 극 (100) 을 채우면 20초 동안 산만 한 거신이 된다 (몸 2.2배 · 받는 피해 ×0.75 · 걸음 조금 느림 · 기술이 모두 바뀐다)",
		deflect = 0.2, postureMult = 1.6, speed = 0.95, stance = "stance_base",
		pulse = { every = 4, kind = "titanQuake", radius = 10, delay = 0.15, name = "거신의 발", dmg = 60, posture = 60, stun = 0.5, kb = 14, up = 6 },
		geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.0, dur = 40 },
		giantForm = { scale = 3, def = 0.75, walk = 0.9 },
		combo = {
			{ id = "tg1", name = "돌주먹", pose = "punch_r_heavy", dur = 0.38, lunge = 3, hits = { hit(0.16, 8, 6, 34, 30, 0.4, 14) } },
			{ id = "tg2", name = "바위 내려치기", pose = "hammer_down", dur = 0.4, lunge = 3, hits = { hit(0.18, 8, 6, 36, 32, 0.45, 16) } },
			{ id = "tg3", name = "땅울림 발", pose = "grav_stomp", dur = 0.5, lunge = 2, hits = { hit(0.26, 0, 10, 50, 50, 0.5, 18, 8, true) } },
			{ id = "tg4", name = "거암권", pose = "king_uppercut", dur = 0.6, lunge = 5, hits = { hit(0.28, 10, 8, 70, 80, 0.8, 40, 10) } },
		},
		heavy = { id = "tgH", name = "산사태", pose = "grav_meteor", dur = 0.75, lunge = 6, hits = { hit(0.4, 12, 10, 96, 130, 1.1, 60, 12, true) } },
		finisher = { id = "tgF", name = "거신승천", pose = "ch_lift", dur = 0.62, lunge = 4, launcher = true, hits = { hit(0.26, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "tgE", name = "거암투", desc = "땅을 움켜쥐어 집채만 한 바위를 뜯어내 앞으로 32칸 던진다. 바위는 지나는 적을 치고 끝에서 터져 파편이 쏟아진다", pose = "ch_throw", dur = 0.8, cd = 7, chi = 20,
				mech = seq({
					{ t = 0.35, shape = "line", at = "self", length = 32, width = 8, vfx = "tgBoulder", hit = hit(0, 0, 0, 60, 70, 0.6, 20) },
					{ t = 0.65, shape = "circle", at = "front", dist = 32, radius = 10, vfx = "tgBoulderBurst", hit = hit(0, 0, 0, 50, 60, 0.6, 24, 8) },
				}) },
			R = { id = "tgR", name = "지각 융기", desc = "땅을 짓밟으면 발밑에서 바위 가시가 고리처럼 세 겹 솟아 바깥으로 번진다 (둘레 20칸)", pose = "grav_stomp", dur = 0.9, cd = 9, chi = 24,
				mech = seq({
					{ t = 0.25, shape = "ring", at = "self", inner = 0, radius = 8, vfx = "tgSpikes", hit = hit(0, 0, 0, 40, 40, 0.5, 6, 14) },
					{ t = 0.45, shape = "ring", at = "self", inner = 6, radius = 14, vfx = "tgSpikes", hit = hit(0, 0, 0, 40, 40, 0.5, 6, 14) },
					{ t = 0.65, shape = "ring", at = "self", inner = 12, radius = 20, vfx = "tgSpikes", hit = hit(0, 0, 0, 50, 50, 0.6, 10, 16) },
				}) },
			G = { id = "tgG", name = "산 내리찍기", desc = "땅에서 산 한 덩이를 뽑아 머리 위로 들어 올렸다가 앞으로 내리찍는다. 땅이 울리며 둘레 26칸에 충격이 번진다", pose = "sa_boulder", dur = 1.9, cd = 28, chi = 100, armor = true,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 1, life = 0.9, vfx = "tgLiftMountain" },
					{ t = 1.2, shape = "circle", at = "front", dist = 14, radius = 18, vfx = "tgMountainSlam", big = true, hit = hit(0, 0, 0, 250, 300, 1.6, 60, 14) },
					{ t = 1.5, shape = "ring", at = "self", inner = 12, radius = 26, vfx = "tgShockRing", hit = hit(0, 0, 0, 75, 80, 0.8, 40, 10) },
				}) },
			X = { id = "tgX", name = "천붕지열", desc = "초 오의 (그동안 무적). 하늘이 무너지며 집채만 한 바위가 비처럼 세 번 쏟아져 적 여덟을 짓누르고, 마지막에 땅을 내리쳐 둘레 40칸의 땅이 갈라지며 솟구친다", pose = "sa_collapse", dur = 3.4, cd = 50, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 40, life = 3.0, vfx = "tgSkyRocks" },
					{ t = 0.9, at = "each", n = 8, range = 40, radius = 8, vfx = "tgRockFall", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 8) },
					{ t = 1.5, at = "each", n = 8, range = 40, radius = 8, vfx = "tgRockFall", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 8) },
					{ t = 2.1, at = "each", n = 8, range = 40, radius = 8, vfx = "tgRockFall", hit = hit(0, 0, 0, 60, 70, 0.6, 10, 8) },
					{ t = 2.8, shape = "circle", at = "self", radius = 40, vfx = "tgEarthSplit", big = true, hit = hit(0, 0, 0, 300, 380, 1.8, 70, 26) },
				}, true) },
		},
	}
	GT.twilight = { name = "거신화", color = Color3.fromRGB(120, 100, 84), color2 = Color3.fromRGB(255, 140, 50), dmg = 1.3,
		pulse = { every = 2, kind = "titanQuake", radius = 14, delay = 0.12, name = "거신의 발 · 거신화", dmg = 72, posture = 70, stun = 0.5, kb = 16, up = 8 },
		skills = {
			E = { id = "tgTE", name = "거신의 손", desc = "거신화의 기술. 바위 손이 가장 가까운 적 셋을 움켜쥐어 들어 올렸다가 땅에 짓이긴다", pose = "ch_lift", dur = 0.9, cd = 6, chi = 20,
				mech = seq({
					{ t = 0.2, at = "each", n = 3, range = 30, radius = 7, vfx = "tgHandGrab", hit = hit(0, 0, 0, 140, 120, 0.8, 0, 30) },
					{ t = 0.6, at = "each", n = 3, range = 30, radius = 8, vfx = "tgHandCrush", hit = hit(0, 0, 0, 140, 140, 1.0, 30, -20) },
				}) },
			R = { id = "tgTR", name = "거신 진각", desc = "거신화의 기술 (그동안 무적). 거신의 발로 땅을 두 번 짓밟는다. 둘레 22칸의 땅이 내려앉으며 적이 튀어 오른다", pose = "grav_stomp", dur = 1.0, cd = 8, chi = 22,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 22, vfx = "tgTitanStomp", hit = hit(0, 0, 0, 110, 120, 0.9, 30, 16) },
					{ t = 0.75, shape = "circle", at = "self", radius = 22, vfx = "tgTitanStomp", big = true, hit = hit(0, 0, 0, 110, 120, 0.9, 40, 20) },
				}, true) },
			G = { id = "tgTG", name = "대지 뒤집기", desc = "거신화의 기술. 둘레 28칸의 땅을 통째로 들어 올려 적을 가운데로 쏟아 모은 뒤, 땅을 뒤집어 내리친다", pose = "sa_boulder", dur = 2.2, cd = 22, chi = 100, armor = true,
				mech = seq({
					{ t = 0.3, shape = "circle", at = "self", radius = 28, pull = 34, life = 1.0, vfx = "tgGroundLift", hit = hit(0, 0, 0, 80, 80, 0.6, 0, 20) },
					{ t = 1.4, shape = "circle", at = "self", radius = 28, vfx = "tgGroundFlip", big = true, hit = hit(0, 0, 0, 370, 380, 1.6, 60, -10) },
				}) },
			X = { id = "tgTX", name = "거신강림", desc = "거신화의 초 오의 (그동안 무적). 등 뒤에 하늘에 닿는 거신의 그림자가 일어선다. 거신이 주먹을 세 번 내리꽂아 적 넷씩을 짓누르고, 마지막에 두 손으로 땅을 내리쳐 둘레 50칸이 무너진다", pose = "sa_collapse", dur = 3.6, cd = 45, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 50, life = 3.0, vfx = "tgColossus" },
					{ t = 0.9, at = "each", n = 4, range = 45, radius = 10, vfx = "tgColossusFist", hit = hit(0, 0, 0, 120, 120, 0.9, 20, 10) },
					{ t = 1.6, at = "each", n = 4, range = 45, radius = 10, vfx = "tgColossusFist", hit = hit(0, 0, 0, 120, 120, 0.9, 20, 10) },
					{ t = 2.3, at = "each", n = 4, range = 45, radius = 10, vfx = "tgColossusFist", hit = hit(0, 0, 0, 120, 120, 0.9, 20, 10) },
					{ t = 3.0, shape = "circle", at = "self", radius = 50, vfx = "tgColossusSlam", big = true, hit = hit(0, 0, 0, 540, 520, 1.8, 80, 30) },
				}, true) },
		} }
	GT.rank = OLD_RANK[GT.grade] or 1
	GT.keepGrade = true
	table.insert(Config.Styles, GT)
	GT.index = #Config.Styles
	Config.STYLE_BY_ID[GT.id] = GT
	-- 3.102.8판: 거신권은 게임 안에서만 얻는다 (로벅스 권법은 극 천쇄권)
	-- 거신의 유적 보스: 염라대왕의 세기를 바탕으로 (지상이라 지옥 배율을 직접 곱한다)
	local Y = Config.Bosses.yeomra
	if Y then
		local T = deepCopy(Y)
		local A = Config.AREA.hell
		T.name = "잠든 거신 · 산을 짊어진 자"
		T.shirt, T.pants = Color3.fromRGB(150, 130, 110), Color3.fromRGB(80, 70, 62)
		T.scale = 6
		T.speed = 14
		T.hp = math.floor(Y.hp * 1.1 * A.hp * (A.bossHp or 1))
		T.dmgScale = (Y.dmgScale or 1) * A.dmg * (A.bossDmg or 1)
		T.respawn = 99999
		T.late = true
		local NAMES = { rain = "낙석", donut = "땅울림 고리", charge = "거신 돌진", quake = "천붕", leap = "거신 낙하" }
		local pats = {}
		for _, pt in ipairs(T.patterns or {}) do
			if pt.kind ~= "summon" then
				pt.name = NAMES[pt.kind] or pt.name
				if pt.kind == "rain" then
					pt.fx = "star"
					pt.color = Color3.fromRGB(170, 140, 110)
				end
				table.insert(pats, pt)
			end
		end
		T.patterns = pats
		Config.Bosses.titan = T
	end
end

------------------------------------------------------------------------
-- 3.101판 🌘 극 멸신권: 신을 끊는 주먹. 보스에게 더 아프고, 다섯 번 맞힐 때마다 상대 위로 흰 금이 그어져 끊긴다.
--   극을 채우면 멸신화 (40초): 몸이 검은 그림자가 되고, 모든 공격을 막을 수 없게 되며 기술이 모두 바뀐다.
--   얻는 법: 다섯 번 환생한 몸으로 세상 북동쪽 끝 낙신대에서 떨어진 신을 깨워 쓰러뜨린다
------------------------------------------------------------------------
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	Config.SLAYER = {
		at = Vector3.new(2600, 0, 4300), -- 낙신대 (지도에 나오지 않는다)
		rebirth = 5,
		cd = 600,
		life = 360,
		gems = 900, shards = 12, mats = 6, scrolls = 4,
	}
	local SL: any = {
		id = "geukslayer", name = "극 멸신권", hanja = "滅神拳", icon = "🌘", grade = "극", geuk = true, fx = "ink",
		color = Color3.fromRGB(236, 232, 224), color2 = Color3.fromRGB(200, 34, 44),
		palette = { Color3.fromRGB(236, 232, 224), Color3.fromRGB(200, 34, 44), Color3.fromRGB(24, 22, 26) },
		hidden = true,
		unlockHint = "다섯 번 환생한 몸으로, 세상 북동쪽 끝 낙신대에서 떨어진 신을 깨워 쓰러뜨린다",
		desc = "하늘에서 떨어진 신을 끊어 낸 주먹. 빛을 베어 지우고, 신이라 불리는 것일수록 더 깊이 끊는다. 극에 이르면 검은 그림자가 되어 무엇으로도 막을 수 없는 주먹을 휘두른다.",
		gimmick = "신살: 보스에게 주는 피해 +20%. 다섯 번 맞힐 때마다 상대 위로 흰 금이 그어져 끊긴다 (단신). 극 패시브 · 멸신화: 극 (100) 을 채우면 40초 동안 검은 그림자가 된다 (모든 공격을 막을 수 없다 · 보스 피해 +30% · 기술이 모두 바뀐다)",
		deflect = 0.25, postureMult = 1.4, speed = 1.05, stance = "stance_base",
		slayer = { boss = 1.2, formBoss = 1.3 },
		pulse = { every = 5, kind = "slayCut", radius = 8, delay = 0.12, name = "단신", dmg = 70, posture = 60, stun = 0.5, kb = 6, up = 4 },
		geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.0, dur = 40 },
		slayForm = { walk = 1.12 },
		combo = {
			{ id = "sl1", name = "단권", pose = "punch_r_heavy", dur = 0.34, lunge = 3, hits = { hit(0.14, 8, 6, 32, 26, 0.35, 12) } },
			{ id = "sl2", name = "멸장", pose = "push_palm", dur = 0.36, lunge = 3, hits = { hit(0.16, 8, 6, 34, 28, 0.4, 14) } },
			{ id = "sl3", name = "역천각", pose = "axe_kick", dur = 0.46, lunge = 3, hits = { hit(0.24, 9, 7, 48, 44, 0.5, 16, 6) } },
			{ id = "sl4", name = "신단권", pose = "one_punch", dur = 0.56, lunge = 6, hits = { hit(0.26, 11, 7, 68, 76, 0.8, 42, 8) } },
		},
		heavy = { id = "slH", name = "추신", pose = "meteor_drop", dur = 0.72, lunge = 6, hits = { hit(0.38, 12, 10, 94, 120, 1.0, 50, 10, true) } },
		finisher = { id = "slF", name = "역천", pose = "uppercut", dur = 0.6, lunge = 4, launcher = true, hits = { hit(0.24, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "slE", name = "단신참", desc = "주먹을 그어 앞으로 30칸 흰 금을 낸다. 금은 지나는 적을 베고, 잠시 뒤 닫히며 한 번 더 끊는다", pose = "ult_sever", dur = 0.8, cd = 7, chi = 20,
				mech = seq({
					{ t = 0.25, shape = "line", at = "self", length = 30, width = 7, vfx = "slaySeam", hit = hit(0, 0, 0, 60, 60, 0.5, 8) },
					{ t = 0.65, shape = "line", at = "self", length = 30, width = 7, vfx = "slaySeamClose", hit = hit(0, 0, 0, 50, 60, 0.6, 4, 6) },
				}) },
			R = { id = "slR", name = "멸광보", desc = "빛을 지우며 앞으로 20칸 꿰뚫고 지나간다 (그동안 무적). 지나간 자리의 적이 늦게 끊기고, 멈춘 자리에서 둘레가 지워진다", pose = "dash_strike", dur = 0.8, cd = 9, chi = 24,
				mech = seq({
					{ t = 0.1, shape = "line", at = "self", length = 20, width = 7, dash = 20, vfx = "slayDash", hit = hit(0, 0, 0, 40, 40, 0.4, 4) },
					{ t = 0.4, shape = "line", at = "front", length = 20, width = 7, dist = -20, vfx = "slayLate", hit = hit(0, 0, 0, 40, 40, 0.4, 6, 6) },
					{ t = 0.55, shape = "circle", at = "self", radius = 12, vfx = "slayErase", hit = hit(0, 0, 0, 50, 50, 0.6, 18, 8) },
				}, true) },
			G = { id = "slG", name = "낙신", desc = "가장 가까운 적을 하늘로 차올려 따라 올라간 뒤, 땅으로 내리꽂는다. 떨어진 자리에서 둘레 24칸이 무너진다", pose = "heaven_split", dur = 1.8, cd = 28, chi = 100, armor = true,
				mech = seq({
					{ t = 0.25, at = "target", range = 26, radius = 7, vfx = "slayLift", hit = hit(0, 0, 0, 60, 60, 1.2, 0, 60) },
					{ t = 1.1, at = "target", range = 40, radius = 16, vfx = "slayDrop", big = true, hit = hit(0, 0, 0, 190, 240, 1.6, 30, -40) },
					{ t = 1.3, shape = "ring", at = "self", inner = 8, radius = 24, vfx = "slayShock", hit = hit(0, 0, 0, 75, 80, 0.8, 36, 8) },
				}) },
			X = { id = "slX", name = "멸신", desc = "초 오의 (그동안 무적). 하늘에 신의 고리가 떠오르면 뛰어올라 꿰뚫는다. 부서진 고리의 조각이 세 번 쏟아져 적 여덟을 베고, 마지막에 둘레 40칸의 빛이 모두 지워진다", pose = "point_sky", dur = 3.4, cd = 50, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 40, life = 3.0, vfx = "slayHalo" },
					{ t = 0.9, at = "each", n = 8, range = 40, radius = 7, vfx = "slayShard", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 1.5, at = "each", n = 8, range = 40, radius = 7, vfx = "slayShard", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 2.1, at = "each", n = 8, range = 40, radius = 7, vfx = "slayShard", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 2.8, shape = "circle", at = "self", radius = 40, vfx = "slayVoid", big = true, hit = hit(0, 0, 0, 300, 380, 1.8, 50, 20) },
				}, true) },
		},
	}
	SL.twilight = { name = "멸신화", color = Color3.fromRGB(24, 22, 26), color2 = Color3.fromRGB(236, 232, 224), dmg = 1.3,
		pulse = { every = 3, kind = "slayCut", radius = 10, delay = 0.1, name = "단신 · 멸신화", dmg = 80, posture = 70, stun = 0.5, kb = 8, up = 6 },
		skills = {
			E = { id = "slTE", name = "무신", desc = "멸신화의 기술. 가장 가까운 적 셋에게 흰 표식을 새기고, 잠시 뒤 표식째로 지운다", pose = "ghost_flash", dur = 0.9, cd = 6, chi = 20,
				mech = seq({
					{ t = 0.15, at = "each", n = 3, range = 32, radius = 6, vfx = "slayMark", hit = hit(0, 0, 0, 100, 100, 0.6, 0, 6) },
					{ t = 0.6, at = "each", n = 3, range = 34, radius = 8, vfx = "slayMarkBurst", hit = hit(0, 0, 0, 180, 160, 1.0, 20, 10) },
				}) },
			R = { id = "slTR", name = "신단일섬", desc = "멸신화의 기술 (그동안 무적). 앞으로 24칸을 두 번 오가며 벤다. 지나간 자리에 흰 금이 남는다", pose = "lightning_dash", dur = 1.0, cd = 8, chi = 22,
				mech = seq({
					{ t = 0.1, shape = "line", at = "self", length = 24, width = 8, dash = 24, vfx = "slayFlash", hit = hit(0, 0, 0, 110, 110, 0.8, 6) },
					{ t = 0.55, shape = "line", at = "self", length = 24, width = 8, dash = -24, vfx = "slayFlash", big = true, hit = hit(0, 0, 0, 110, 120, 0.9, 10, 8) },
				}, true) },
			G = { id = "slTG", name = "천개 가르기", desc = "멸신화의 기술. 하늘부터 땅까지 세로로 갈라 앞쪽 40칸의 적을 금 안으로 빨아들인 뒤, 금을 닫아 짓누른다", pose = "heaven_split", dur = 2.0, cd = 22, chi = 100, armor = true,
				mech = seq({
					{ t = 0.3, shape = "line", at = "self", length = 40, width = 14, pull = 30, life = 1.0, vfx = "slaySkySplit", hit = hit(0, 0, 0, 80, 80, 0.6, 0, 10) },
					{ t = 1.3, shape = "line", at = "self", length = 40, width = 14, vfx = "slaySkyClose", big = true, hit = hit(0, 0, 0, 370, 380, 1.6, 40, 10) },
				}) },
			X = { id = "slTX", name = "신살", desc = "멸신화의 초 오의 (그동안 무적). 세상의 빛이 꺼지고 흰 금만 남는다. 금이 세 번 그어져 적 넷씩을 끊고, 마지막에 둘레 50칸이 한꺼번에 갈라진다", pose = "ult_sever", dur = 3.6, cd = 45, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 50, life = 3.0, vfx = "slayDark" },
					{ t = 0.9, at = "each", n = 4, range = 45, radius = 8, vfx = "slayCutOne", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 1.6, at = "each", n = 4, range = 45, radius = 8, vfx = "slayCutOne", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 2.3, at = "each", n = 4, range = 45, radius = 8, vfx = "slayCutOne", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 3.0, shape = "circle", at = "self", radius = 50, vfx = "slayEnd", big = true, hit = hit(0, 0, 0, 540, 520, 1.8, 60, 24) },
				}, true) },
		} }
	SL.rank = OLD_RANK[SL.grade] or 1
	SL.keepGrade = true
	table.insert(Config.Styles, SL)
	SL.index = #Config.Styles
	Config.STYLE_BY_ID[SL.id] = SL
	-- 낙신대 보스: 거신보다 한 단계 위 (염라대왕 × 지옥 배율 × 1.4)
	local Y = Config.Bosses.yeomra
	if Y then
		local T = deepCopy(Y)
		local A = Config.AREA.hell
		T.name = "떨어진 신 · 이름을 잃은 자"
		T.shirt, T.pants = Color3.fromRGB(232, 226, 214), Color3.fromRGB(40, 36, 40)
		T.scale = 3.4
		T.speed = 22
		T.hp = math.floor(Y.hp * 1.4 * A.hp * (A.bossHp or 1))
		T.dmgScale = (Y.dmgScale or 1) * 1.15 * A.dmg * (A.bossDmg or 1)
		T.respawn = 99999
		T.late = true
		local NAMES = { rain = "빛의 비", donut = "후광", charge = "신의 걸음", quake = "천벌", leap = "강림" }
		local pats = {}
		for _, pt in ipairs(T.patterns or {}) do
			if pt.kind ~= "summon" then
				pt.name = NAMES[pt.kind] or pt.name
				if pt.kind == "rain" then
					pt.color = Color3.fromRGB(255, 244, 210)
				end
				table.insert(pats, pt)
			end
		end
		T.patterns = pats
		Config.Bosses.fallengod = T
	end
end

------------------------------------------------------------------------
-- 3.102.8판 ⛓ 극 천쇄권: 하늘의 고리에서 금 사슬을 꺼내 적을 묶고 끌고 내리치는 주먹 (로벅스 권법 · 게임패스로만 얻는다)
--   네 번 맞힐 때마다 땅에서 사슬이 솟아 상대를 묶는다. 극을 채우면 천쇄화 (40초): 등 뒤에 금 고리가 열려 사슬이 둘레의 적을 쉴 새 없이 꿰어 묶는다
------------------------------------------------------------------------
do
	local function seq(steps: { any }, iframes: boolean?): any
		return { kind = "forgeSeq", iframes = iframes, steps = steps }
	end
	local CH: any = {
		id = "geukchain", name = "극 천쇄권", hanja = "極天鎖拳", icon = "⛓", grade = "극", geuk = true, fx = "gold",
		color = Color3.fromRGB(232, 190, 104), color2 = Color3.fromRGB(110, 112, 124),
		palette = { Color3.fromRGB(232, 190, 104), Color3.fromRGB(110, 112, 124), Color3.fromRGB(30, 26, 22) },
		hidden = true,
		unlockHint = "로벅스 상점의 게임패스로 얻는다",
		desc = "하늘의 고리에서 금 사슬을 꺼내 쓰는 주먹. 사슬은 적을 꿰어 끌어오고, 묶고, 무거운 추로 내리친다. 극에 이르면 등 뒤에 하늘의 고리가 열려 사슬이 스스로 적을 사냥한다.",
		gimmick = "천쇄: 네 번 맞힐 때마다 땅에서 사슬이 솟아 상대를 묶는다 (둘레 9칸 · 잠깐 묶임). 극 패시브 · 천쇄화: 극 (100) 을 채우면 35초 동안 등 뒤에 금 고리가 열려, 둘레 40칸의 적 셋을 1.4초마다 사슬로 꿰어 묶는다 (막을 수 없다 · 묶인 적은 굼뜨다 · 사람은 경직 없이 둔화만 · 기술이 모두 바뀐다)",
		deflect = 0.25, postureMult = 1.4, speed = 1.05, stance = "stance_base",
		pulse = { every = 4, kind = "chainBind", radius = 9, delay = 0.15, name = "천쇄", dmg = 64, posture = 56, stun = 0.6, kb = 0, up = 0 },
		geukGauge = { max = 100, hit = 2, skillHit = 1, hurt = 4, cut = 1.0, dur = 35 },
		chainForm = { walk = 1.12, every = 1.4, n = 3, range = 40, delay = 0.25, slow = 0.45, hit = { dmg = 55, posture = 60, stun = 0.5, kb = 0, up = 0 },
			pvpHit = { dmg = 45, posture = 20, stun = 0, kb = 0, up = 0 } },
		combo = {
			{ id = "kc1", name = "쇄권", pose = "punch_r_heavy", dur = 0.34, lunge = 3, hits = { hit(0.14, 8, 6, 32, 26, 0.35, 12) } },
			{ id = "kc2", name = "쇄장", pose = "push_palm", dur = 0.36, lunge = 3, hits = { hit(0.16, 8, 6, 34, 28, 0.4, 14) } },
			{ id = "kc3", name = "회쇄각", pose = "axe_kick", dur = 0.46, lunge = 3, hits = { hit(0.24, 9, 7, 48, 44, 0.5, 16, 6) } },
			{ id = "kc4", name = "천쇄권", pose = "one_punch", dur = 0.56, lunge = 6, hits = { hit(0.26, 11, 7, 68, 76, 0.8, 42, 8) } },
		},
		heavy = { id = "kcH", name = "낙추", pose = "meteor_drop", dur = 0.72, lunge = 6, hits = { hit(0.38, 12, 10, 92, 120, 1.0, 50, 10, true) } },
		finisher = { id = "kcF", name = "승쇄", pose = "uppercut", dur = 0.6, lunge = 4, launcher = true, hits = { hit(0.24, 6, 5, 11, 24, 0.7, 6, 62) } },
		skills = {
			E = { id = "kcE", name = "쇄창", desc = "금 촉이 달린 사슬을 앞으로 28칸 던져 꿰고, 꿰인 적을 끌어와 발 앞에 내리친다", pose = "push_palm", dur = 0.9, cd = 7, chi = 20,
				mech = seq({
					{ t = 0.2, shape = "line", at = "self", length = 28, width = 6, pull = 24, vfx = "chainShot", hit = hit(0, 0, 0, 60, 60, 0.6, 0) },
					{ t = 0.6, shape = "circle", at = "front", dist = 4, radius = 8, vfx = "chainSlam", hit = hit(0, 0, 0, 60, 60, 0.6, 10, 8) },
				}) },
			R = { id = "kcR", name = "쇄보", desc = "앞으로 22칸 사슬을 걸어 몸을 당겨 날아간다 (그동안 무적). 지나간 자리에 사슬이 휘몰아치고, 멈춘 자리에서 사슬이 사방으로 튄다", pose = "lightning_dash", dur = 0.75, cd = 9, chi = 24,
				mech = seq({
					{ t = 0.1, shape = "line", at = "self", length = 22, width = 7, dash = 22, vfx = "chainDash", hit = hit(0, 0, 0, 50, 50, 0.5, 6) },
					{ t = 0.3, shape = "line", at = "front", length = 22, width = 7, dist = -22, vfx = "chainLate", hit = hit(0, 0, 0, 40, 40, 0.4, 6, 6) },
					{ t = 0.45, shape = "circle", at = "self", radius = 11, vfx = "chainBurst", hit = hit(0, 0, 0, 60, 60, 0.6, 18, 8) },
				}, true) },
			G = { id = "kcG", name = "천쇄진", desc = "둘레 땅에 금 고리 여덟이 열리고 사슬이 솟아 22칸 안의 적을 묶는다. 사슬이 세 번 조여 들고, 마지막에 가운데로 끌어당겨 짓누른다", pose = "thunder_hammer", dur = 1.8, cd = 26, chi = 100, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 22, life = 1.7, vfx = "chainCage" },
					{ t = 0.5, shape = "circle", at = "self", radius = 22, vfx = "chainTighten", hit = hit(0, 0, 0, 70, 70, 0.6, 0, 0) },
					{ t = 0.95, shape = "circle", at = "self", radius = 22, vfx = "chainTighten", hit = hit(0, 0, 0, 70, 70, 0.6, 0, 0) },
					{ t = 1.4, shape = "circle", at = "self", radius = 22, pull = 30, vfx = "chainTighten", big = true, hit = hit(0, 0, 0, 110, 120, 1.0, 10, 10) },
				}) },
			X = { id = "kcX", name = "천라지망", desc = "초 오의 (그동안 무적). 하늘에 금 고리가 줄지어 열린다. 사슬이 세 번 쏟아져 적 여덟을 꿰고, 마지막에 사슬의 그물이 둘레 40칸을 덮어 조인다", pose = "point_sky", dur = 3.4, cd = 50, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 40, life = 3.0, vfx = "chainSky" },
					{ t = 0.9, at = "each", n = 8, range = 40, radius = 7, vfx = "chainStrike", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 1.5, at = "each", n = 8, range = 40, radius = 7, vfx = "chainStrike", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 2.1, at = "each", n = 8, range = 40, radius = 7, vfx = "chainStrike", hit = hit(0, 0, 0, 60, 70, 0.6, 6, 6) },
					{ t = 2.8, shape = "circle", at = "self", radius = 40, vfx = "chainNet", big = true, hit = hit(0, 0, 0, 300, 380, 1.8, 20, 20) },
				}, true) },
		},
	}
	CH.twilight = { name = "천쇄화", color = Color3.fromRGB(30, 26, 22), color2 = Color3.fromRGB(232, 190, 104), dmg = 1.3,
		pulse = { every = 3, kind = "chainBind", radius = 11, delay = 0.12, name = "천쇄 · 천쇄화", dmg = 76, posture = 64, stun = 0.7, kb = 0, up = 0 },
		skills = {
			E = { id = "kcTE", name = "쇄박", desc = "천쇄화의 기술. 가장 가까운 적 넷을 고리의 사슬로 꿰고, 잠시 뒤 사슬째로 땅에 메다꽂는다", pose = "ghost_flash", dur = 0.9, cd = 6, chi = 20,
				mech = seq({
					{ t = 0.15, at = "each", n = 4, range = 32, radius = 6, vfx = "chainStrike", hit = hit(0, 0, 0, 90, 90, 0.6, 0, 6) },
					{ t = 0.6, at = "each", n = 4, range = 34, radius = 8, vfx = "chainSlam", big = true, hit = hit(0, 0, 0, 170, 150, 1.0, 20, -10) },
				}) },
			R = { id = "kcTR", name = "쇄섬", desc = "천쇄화의 기술 (그동안 무적). 사슬을 걸어 앞으로 24칸을 두 번 오가며 꿰뚫는다", pose = "lightning_dash", dur = 1.0, cd = 8, chi = 22,
				mech = seq({
					{ t = 0.1, shape = "line", at = "self", length = 24, width = 8, dash = 24, vfx = "chainDash", hit = hit(0, 0, 0, 110, 110, 0.8, 6) },
					{ t = 0.55, shape = "line", at = "self", length = 24, width = 8, dash = -24, vfx = "chainDash", big = true, hit = hit(0, 0, 0, 110, 120, 0.9, 10, 8) },
				}, true) },
			G = { id = "kcTG", name = "유성추", desc = "천쇄화의 기술. 고리에서 집채만 한 쇠추를 꺼내 사슬로 머리 위에서 돌리다가, 앞쪽 44칸으로 내리친다. 추가 끌린 줄을 따라 땅이 갈라진다", pose = "heaven_split", dur = 1.8, cd = 22, chi = 100, armor = true,
				mech = seq({
					{ t = 0.1, shape = "line", at = "self", length = 44, width = 12, life = 0.9, vfx = "chainHammerCharge" },
					{ t = 1.0, shape = "line", at = "self", length = 44, width = 12, vfx = "chainHammer", big = true, hit = hit(0, 0, 0, 380, 380, 1.6, 40, 10) },
				}) },
			X = { id = "kcTX", name = "구천쇄옥", desc = "천쇄화의 초 오의 (그동안 무적). 하늘에서 아홉 겹 금 고리가 내려와 옥을 짓는다. 사슬이 세 번 쏟아져 적 넷씩을 꿰고, 마지막에 모든 사슬이 한꺼번에 조여 둘레 50칸을 짓누른다", pose = "point_sky", dur = 3.6, cd = 45, chi = 150, armor = true,
				mech = seq({
					{ t = 0.1, shape = "circle", at = "self", radius = 50, life = 3.0, vfx = "chainGod" },
					{ t = 0.9, at = "each", n = 4, range = 45, radius = 8, vfx = "chainStrike", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 1.6, at = "each", n = 4, range = 45, radius = 8, vfx = "chainStrike", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 2.3, at = "each", n = 4, range = 45, radius = 8, vfx = "chainStrike", hit = hit(0, 0, 0, 120, 120, 0.9, 10, 8) },
					{ t = 3.0, shape = "circle", at = "self", radius = 50, vfx = "chainEnd", big = true, hit = hit(0, 0, 0, 540, 520, 1.8, 30, 24) },
				}, true) },
		} }
	CH.rank = OLD_RANK[CH.grade] or 1
	CH.keepGrade = true
	table.insert(Config.Styles, CH)
	CH.index = #Config.Styles
	Config.STYLE_BY_ID[CH.id] = CH
	-- 게임패스 (상점 · 권법): 번호는 로블록스 사이트에서 만든 뒤 넣는다 (0이면 '준비 중')
	local pass = { id = "geukchain", gamepass = 2132638619, price = 3499, icon = "⛓", name = "극 천쇄권", tag = "권법", style = "geukchain",
		lines = { "극 권법 · 네 번 맞힐 때마다 땅에서 사슬이 솟아 상대를 묶는다", "극을 채우면 천쇄화: 등 뒤 금 고리의 사슬이 둘레의 적을 꿰어 묶는다", "로벅스로만 얻는 권법" } }
	table.insert(Config.Premium, pass)
	Config.PREMIUM_BY_ID[pass.id] = pass
end

-- 3.102.35판: 연타 · 강타 피해 손질 (기술은 그대로). 등급 순서 (태초 < 지존 < 윤회 < 초월 < 권왕) 와 어긋나던 것을 맞췄다.
-- 태초 권법의 연타가 윤회 · 초월 · 권왕 대부분보다 셌고, 천룡파천장 줄은 전설인데 상급만큼 약했다 (원거리라 같은 등급보다 조금 약한 정도까지만)
do
	local TUNE = {
		cheonryong = 1.55, cheonryong2 = 1.25, chocheonryong = 1.74, pungsin = 1.1,
		mugan = 1.12, gwangeum2 = 0.93, cheonjong = 0.88, heukyeom = 1.6,
		rinne = 1.25, myeonggyeong = 1.26, gwihwa = 1.22, musangkwon = 1.2, hojeop = 1.18, gongbaek = 1.15, eophwa = 1.13,
		chochwi = 1.42, chomaehwa = 1.41, chohyeolma = 1.31, chosengha = 1.2, chobyeok = 1.18, chochanghae = 1.17, chilseong3 = 1.8,
		taecho = 0.96, ilwol = 0.92, yeonggeop = 0.92,
		cheonha = 1.42, sashin = 1.42, guryong = 1.4,
	}
	local function scale(mv: any, k: number)
		if type(mv) ~= "table" then
			return
		end
		for _, h in ipairs(mv.hits or {}) do
			h.dmg = math.floor(h.dmg * k + 0.5)
		end
		if mv.proj and mv.proj.dmg then
			mv.proj.dmg = math.floor(mv.proj.dmg * k + 0.5)
		end
	end
	for _, st in ipairs(Config.Styles) do
		local k = TUNE[st.id]
		if k then
			for _, mv in ipairs(st.combo or {}) do
				scale(mv, k)
			end
			scale(st.heavy, k)
			scale(st.finisher, k)
		end
	end
end

-- 3.102.49판: 지상 사냥터마다 졸병 무리를 하나씩 더 (무리 하나 옆에 하나). 땅은 넓은데 무리가 3~4곳뿐이라 잡을 적을 찾아 헤맸다.
-- 길 · 다른 무리 · 보스 · 사부 · 마을 (무리 없는 땅) 을 비켜 그 땅 안쪽에 놓는다. 이야기가 가리키는 첫 무리는 그대로
do
	local function onRoad(q: Vector3, m: number): boolean
		for _, road in ipairs(Config.Roads or {}) do
			for i = 1, #road - 1 do
				local a, b = road[i], road[i + 1]
				local ab = b - a
				local len2 = ab:Dot(ab)
				local t = len2 > 0 and math.clamp((q - a):Dot(ab) / len2, 0, 1) or 0
				if (q - (a + ab * t)).Magnitude < m then
					return true
				end
			end
		end
		return false
	end
	local allCamps: { Vector3 } = {}
	for _, r in ipairs(Config.Regions) do
		for _, c in ipairs(r.camps or {}) do
			table.insert(allCamps, c.at)
		end
	end
	local function ok(r: any, q: Vector3): boolean
		local c, sz = r.center, r.size
		if math.abs(q.X - c.X) > sz.X / 2 - 70 or math.abs(q.Z - c.Z) > sz.Z / 2 - 70 then
			return false
		end
		if onRoad(q, 32) then
			return false
		end
		for _, a in ipairs(allCamps) do
			if (Vector3.new(a.X, 0, a.Z) - q).Magnitude < 110 then
				return false
			end
		end
		if r.boss and r.boss.at and (Vector3.new(r.boss.at.X, 0, r.boss.at.Z) - q).Magnitude < 160 then
			return false
		end
		for _, m in pairs(Config.MASTERS) do
			if m.at and m.at.Y < 500 and (Vector3.new(m.at.X, 0, m.at.Z) - q).Magnitude < 90 then
				return false
			end
		end
		for _, o in ipairs(Config.Regions) do
			if o ~= r and o.size and o.size.X > 0 and #(o.camps or {}) == 0 then
				if math.abs(q.X - o.center.X) < o.size.X / 2 + 40 and math.abs(q.Z - o.center.Z) < o.size.Z / 2 + 40 then
					return false
				end
			end
		end
		return true
	end
	for _, r in ipairs(Config.Regions) do
		local base = r.camps or {}
		if r.size and r.size.X > 0 and #base > 0 then
			local extra = {}
			for _, cp in ipairs(base) do
				local at = cp.at
				local toC = Vector3.new(r.center.X - at.X, 0, r.center.Z - at.Z)
				local a0 = toC.Magnitude > 1 and math.atan2(toC.Z, toC.X) or 0
				local found: Vector3? = nil
				for _, rad in ipairs({ 130, 180 }) do
					for k = 0, 7 do
						-- 땅 가운데 쪽부터 좌우로 번갈아
						local step = (k % 2 == 0) and (k / 2) or -((k + 1) / 2)
						local ang = a0 + step * math.rad(45)
						local q = Vector3.new(at.X + math.cos(ang) * rad, 0, at.Z + math.sin(ang) * rad)
						if ok(r, q) then
							found = q
							break
						end
					end
					if found then
						break
					end
				end
				if found then
					table.insert(allCamps, found)
					table.insert(extra, { enemy = cp.enemy, count = math.max(2, cp.count - 1), at = Vector3.new(found.X, at.Y, found.Z), extra = true })
				end
			end
			for _, e in ipairs(extra) do
				table.insert(base, e)
			end
			r.camps = base
		end
	end
end

-- 3.102.48판: 같은 적이 여러 땅에 있으면 이야기가 맨 처음 땅 (훨씬 약한 초반 땅) 을 가리켰고, 거기서 잡아도 세어졌다.
-- 장 이름이 말하는 그 땅을 가리키고, 그 땅 안에서 쓰러뜨린 것만 센다
do
	local ZONE_OF = { ["북명의 칼바람"] = "북명 빙원", ["황사 협곡의 창수"] = "황사 협곡", ["벼랑의 야차"] = "세상 끝 벼랑" }
	local function regionByName(name: string): any
		for _, r in ipairs(Config.Regions) do
			if r.name == name then
				return r
			end
		end
		return nil
	end
	for _, ch in ipairs(Config.Story) do
		local zn = ZONE_OF[ch.title]
		local r = zn and regionByName(zn)
		if r and ch.goal.kind == "kill" then
			for _, c in ipairs(r.camps or {}) do
				if c.enemy == ch.goal.id then
					ch.goal.at = c.at
					break
				end
			end
			ch.goal.zone = zn
			ch.goal.zoneAt = r.center
			ch.goal.zoneR = math.max(r.size.X, r.size.Z) / 2 + 120
		end
	end
end

return Config
