-- 권왕(拳王): 맨손의 강호: 서버
-- 기록, 캐릭터, 기술 확인, 수련, 상점, 권법 배우기
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local World = require(script:WaitForChild("World"))
local Combat = require(script:WaitForChild("Combat"))
local Npc = require(script:WaitForChild("Npc"))
local Skills = require(script:WaitForChild("Skills"))
local Battle = require(script:WaitForChild("Battle"))
local MiniQuest = require(script:WaitForChild("MiniQuest"))
-- 3.3판: 배틀그라운드 장소인가 (battleground.project.json으로 만든 파일에만 ReplicatedStorage.KwonBattle이 있다)
local BATTLE = Config.BATTLE_MODE

-- 3.99.95판: 모두 처음부터 (새 게임). 예전 기록은 지우지 않고 "Kwonwang_v1" 에 그대로 남는다 (되돌리려면 이 이름을 v1 로)
local DATASTORE_NAME = "Kwonwang_v2"
local SAVE_INTERVAL = 90

------------------------------------------------------------------------
-- 통신
------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "KwonRemotes"
local Request = Instance.new("RemoteEvent")
Request.Name = "Request"
Request.Parent = remotes
local Push = Instance.new("RemoteEvent")
Push.Name = "Push"
Push.Parent = remotes
remotes.Parent = ReplicatedStorage

------------------------------------------------------------------------
-- 기록
------------------------------------------------------------------------
type Profile = {
	coins: number,
	stats: { [string]: number },
	styles: { [string]: boolean },
	style: string, -- "" = 아직 안 골랐다
	mastery: { [string]: { lv: number, xp: number } },
	potions: number,
	elixirUntil: number,
	pillRealm: number, -- 3.95판 대환단: 이 경지에서
	pillN: number, -- 몇 알 샀나
	kills: number,
	bosses: { [string]: number },
	dex: { [string]: number }, -- 3.20판 도감: 적 종류마다 쓰러뜨린 수
	dexRw: { [string]: boolean }, -- 3.20판 도감: 받은 보상 ("enemies_2" = 적 도감 50%)
	pvpWins: number,
	found: { [string]: boolean }, -- 찾아낸 사부
	trials: { [string]: boolean }, -- 넘은 사부의 시험
	story: number, -- 이야기 몇째 장
	prog: number, -- 그 장의 진행
	fragments: { [string]: boolean }, -- 주운 비급 조각
	accepted: number,
	autoOn: boolean?, -- 자동 수련 켜짐 (게임패스)
	autoStat: string?, -- 자동 수련으로 올릴 능력치 ("all" = 골고루)
	gradeUp: { [string]: number }, -- 권법 승급 (깨달음) 횟수
	gates: { [string]: boolean }, -- 넘은 경지의 관문 (경지 번호)
	manuals: { [string]: number }, -- 가진 심법 (등급 번호)
	equip: { string }, -- 끼운 심법 (세 칸)
	scrolls: number, -- 심법 두루마리
	pity: number, -- 전설 이상이 안 나온 뽑기 수
	towerBest: number, -- 천층탑 최고 층
	dmgBest20: number?, -- 데미지 챌린지 (20초) 최고 기록. 3.19.7판: 10초 → 20초로 바뀌어 이름을 바꿨다 (10초 기록은 견줄 수 없어 새로 센다)
	seen: { [string]: boolean }, -- 본 장면 (컷씬). 3.6판: 찾은 숨은 것도 (egg_...)
	swordPulls: number?, -- 3.6판: 세상 끝 바위의 검을 당긴 횟수
	mq: { [string]: number }, -- 3.7판 사부의 부탁: 지금 단계
	mqn: { [string]: number }, -- 3.7판 사부의 부탁: 그 단계에서 해낸 수
	mqv: number?, -- 3.74판: 부탁 기록의 판 (부탁이 길어지기 전에 다 끝낸 사람은 끝난 그대로)
	pvpUnlocked: boolean?, -- 3.4.1판: 사람에게 쓰러진 뒤에만 PvP를 끌 수 있다
	enh: { [string]: number }?, -- 3.41판 게임패스 권법의 강화 단계 (0 ~ 15)
	donated: number?, -- 3.99.32판 후원한 로벅스 합
	pages: { [string]: number }?, -- 3.99.31판 찢어진 비급: 가진 장 (비트)
	disciple: any?, -- 3.99.30판 문하생 { name, robe, style, lv, xp, job, since }
	discBench: { any }?, -- 3.99.99판 문하생 명부 (데리고 있지 않은 제자들)
	geopBest: number?, -- 3.99.43판 천겁의 길 최고 겁
	nmBest: number?, -- 3.99.29판 악몽의 탑 최고 층
	nmWeek: number?, -- 악몽의 탑: 이번 주 기록의 주 번호
	nmWeekBest: number?, -- 악몽의 탑: 그 주의 최고 층
	refine: { [string]: number }?, -- 3.99.28판 제작소 권법 정련 단계 (0 ~ 10)
	attDay: number?, -- 3.99.27판 출석: 마지막으로 받은 날 (한국 시각 날짜 번호)
	attStreak: number?, -- 3.99.27판 출석: 이어서 들어온 날 수
	attTotal: number?, -- 3.99.80판 출석 100일: 받은 날 수 (빠져도 끊기지 않는다)
	lastSeen: number?, -- 3.99.26판: 마지막으로 저장한 때 (os.time, 자리를 비운 동안의 수련)
	shards: number?, -- 3.41판 비급 조각 (강화 재료, 보스가 떨어뜨린다)
	receipts: { string }?, -- 3.40판: 이미 준 개발자 상품 영수증 (최근 50개. 같은 구매를 두 번 주지 않게)
	pvpRule: number?, -- 3.4.1판: 2 = 사람에게 쓰러져야 끌 수 있는 규칙 (예전 규칙으로 열린 것은 다시 잠근다)
	pvpOff: boolean?, -- 들판 PvP 끔
	mounts: { [string]: boolean }, -- 가진 탈것
	mountSel: string, -- 고른 탈것
	skyGems: number, -- 천정 (천상계 화폐)
	mats: { [string]: number }, -- 2.5판: 천상 재료 (초월 권법)
	skyBuffUntil: number, -- 천상 영약 (주는 피해 +15%)
	skyTint: { [string]: boolean }, -- 3.12판: 천상 빛깔을 입힌 권법 (장신구)
	skyTintOff: boolean?, -- 3.12판: 천상 빛깔을 잠시 끔
	skyAura: boolean?, -- 3.12판: 천상 오라
	spawnAt: string?, -- 3.16.4판: 깨어날 주막 (없으면 청운 마을)
	achAura: string?, -- 3.19.9판: 고른 업적 오라 (무협 기운). 가진 것은 이룬 신화 업적에서 바로 센다
	kfRefund: number?, -- 3.19.8판: 없앤 처치 연출을 돌려준 천정 (알림을 띄우고 지운다)
	rebirth: number, -- 환생 횟수 (1.9판)
	perks: { [string]: number }, -- 2.9판: 산 환생 특전 (단계)
	samsara: number, -- 2.9판: 넘은 윤회의 시련 수
	ach: { [string]: boolean }, -- 이룬 업적
	title: string?, -- 단 칭호 (업적 id)
	counts: { [string]: number }, -- 업적용 횟수 (raid 레이드 승리, maze 미궁 완주)
	storyVer: number, -- 2.7.7판: 이야기 장 번호의 판 (없음 = 2.7.6판까지)
	lines: { [string]: any }, -- 3.99.3판: 천상 · 지옥 줄기의 이야기 { story, prog, accepted }
	statVer: number, -- 능력치 숫자의 판 (없음 = 1.9판까지, 2 = 2.0판, 3 = 2.1판, 4 = 2.2판: 다시 1.9판 숫자)
}

local function defaultProfile(): Profile
	return {
		coins = 0,
		stats = { str = 0, vit = 0, agi = 0, chi = 0 },
		styles = {},
		style = "",
		mastery = {},
		potions = 2,
		elixirUntil = 0,
		pillRealm = 0,
		pillN = 0,
		kills = 0,
		bosses = {},
		pvpWins = 0,
		found = {},
		trials = {},
		story = 1,
		prog = 0,
		fragments = {},
		accepted = 1,
		gradeUp = {},
		mq = {},
		mqn = {},
		mqv = 4,
		gates = {},
		manuals = {},
		equip = {},
		scrolls = 0,
		pity = 0,
		towerBest = 0,
		dex = {},
		dexRw = {},
		seen = {},
		mounts = { horse = true },
		mountSel = "horse",
		receipts = {},
		enh = {},
		shards = 0,
		skyGems = 0,
		mats = {},
		skyBuffUntil = 0,
		skyTint = {},
		rebirth = 0,
		perks = {},
		samsara = 0,
		ach = {},
		counts = {},
		statVer = 4,
		storyVer = Config.STORY_V,
		lines = {},
	}
end

local function sanitize(data: any): Profile
	local p = defaultProfile()
	if type(data) ~= "table" then
		return p
	end
	local function num(v: any, hi: number): number
		if type(v) ~= "number" or v ~= v then
			return 0
		end
		return math.clamp(v, 0, hi)
	end
	p.coins = math.floor(num(data.coins, 1e12))
	if type(data.stats) == "table" then
		-- 예전 판의 기록은 숫자의 크기가 다르다: 같은 세기의 지금 숫자로 바꾼다 (경지는 그대로)
		-- (2.0판 = 아주 작은 숫자, 2.1판 = 작은 숫자. 1.9판까지와 2.2판은 같은 숫자)
		local ver = data.statVer
		for _, s in ipairs(Config.Stats) do
			local v = num(data.stats[s.id], 1e13)
			if ver == 2 or ver == 3 then
				p.stats[s.id] = Config.statFromVer(ver, v)
			else
				p.stats[s.id] = math.floor(v)
			end
		end
	end
	if type(data.styles) == "table" then
		for id, v in pairs(data.styles) do
			if type(id) == "string" and Config.STYLE_BY_ID[id] and v == true then
				p.styles[id] = true
			end
		end
	end
	if type(data.style) == "string" and p.styles[data.style] then
		p.style = data.style
	end
	if type(data.mastery) == "table" then
		for id, m in pairs(data.mastery) do
			if type(id) == "string" and Config.STYLE_BY_ID[id] and type(m) == "table" then
				p.mastery[id] = { lv = math.clamp(math.floor(num(m.lv, Config.MASTERY_MAX)), 1, Config.MASTERY_MAX), xp = num(m.xp, 1e9) }
			end
		end
	end
	p.potions = math.floor(num(data.potions, 5))
	p.elixirUntil = num(data.elixirUntil, 1e11)
	p.pillRealm = math.floor(num(data.pillRealm, 100))
	p.pillN = math.floor(num(data.pillN, 100))
	p.kills = math.floor(num(data.kills, 1e9))
	if type(data.bosses) == "table" then
		for id, n in pairs(data.bosses) do
			if type(id) == "string" and Config.Bosses[id] then
				p.bosses[id] = math.floor(num(n, 1e9))
			end
		end
	end
	p.pvpWins = math.floor(num(data.pvpWins, 1e9))
	-- 3.20판 도감
	p.dex = {}
	if type(data.dex) == "table" then
		for id, n in pairs(data.dex) do
			if type(id) == "string" and Config.DEX_ENEMY[id] then
				p.dex[id] = math.floor(num(n, 1e9))
			end
		end
	end
	p.dexRw = {}
	if type(data.dexRw) == "table" then
		for k, v in pairs(data.dexRw) do
			if type(k) == "string" and v == true and #k < 20 then
				p.dexRw[k] = true
			end
		end
	end
	local function flags(src: any, valid: (string) -> boolean): { [string]: boolean }
		local out = {}
		if type(src) == "table" then
			for k, v in pairs(src) do
				if type(k) == "string" and v == true and valid(k) then
					out[k] = true
				end
			end
		end
		return out
	end
	p.found = flags(data.found, function(k)
		return Config.MASTERS[k] ~= nil
	end)
	p.trials = flags(data.trials, function(k)
		return Config.MASTERS[k] ~= nil
	end)
	if type(data.manuals) == "table" then
		for id, r in pairs(data.manuals) do
			if type(id) == "string" and Config.MANUAL_BY_ID[id] and type(r) == "number" then
				p.manuals[id] = math.clamp(math.floor(r), 1, #Config.MANUAL_RARITY)
			elseif id == "hyeolgi" and type(r) == "number" then
				-- 2.1판: 혈기공이 빠졌다. 가졌던 사람은 등급만큼 두루마리로 돌려받는다
				p.scrolls = (p.scrolls or 0) + math.clamp(math.floor(r), 1, #Config.MANUAL_RARITY) * 3
			end
		end
	end
	if type(data.equip) == "table" then
		for _, id in ipairs(data.equip) do
			-- 3.38판: 넷째 칸 게임패스는 들어온 뒤에 확인되므로, 불러올 때는 넷까지 남겨 둔다 (효과는 가진 칸만큼만 센다)
			if type(id) == "string" and p.manuals[id] and not table.find(p.equip, id) and #p.equip < Config.manualSlots(true) then
				table.insert(p.equip, id)
			end
		end
	end
	p.scrolls = math.floor(num(data.scrolls, 1e6)) + (p.scrolls or 0)
	p.pity = math.floor(num(data.pity, Config.MANUAL_DRAW.pity))
	p.towerBest = math.floor(num(data.towerBest, 100000))
	p.dmgBest20 = math.floor(num(data.dmgBest20, 1e15))
	p.seen = flags(data.seen, function(k)
		return #k < 40
	end)
	-- 3.4.1판: 예전 (아무에게나 한 번 쓰러지면 열림) 규칙으로 열린 PvP 끄기는 다시 잠근다
	p.pvpUnlocked = (data.pvpRule == 2 and data.pvpUnlocked == true) or nil
	-- 3.41판 게임패스 권법 강화 · 비급 조각
	p.enh = {}
	if type(data.enh) == "table" then
		for id, v in pairs(data.enh) do
			local sd = type(id) == "string" and Config.STYLE_BY_ID[id]
			if sd and sd.enh and type(v) == "number" then
				(p.enh :: any)[id] = math.clamp(math.floor(v), 0, Config.ENH.max)
			end
		end
	end
	p.shards = math.floor(num(data.shards, 1e6))
	p.lastSeen = math.floor(num(data.lastSeen, 1e11))
	p.attDay = math.floor(num(data.attDay, 1e7))
	p.nmBest = math.floor(num(data.nmBest, 1e5))
	p.geopBest = math.floor(num(data.geopBest, 1e5))
	p.donated = math.floor(num(data.donated, 1e9))
	p.pages = {}
	if type(data.pages) == "table" then
		for id, v in pairs(data.pages) do
			if type(id) == "string" and Config.MANUSCRIPT_BY_ID[id] and type(v) == "number" then
				(p.pages :: any)[id] = math.clamp(math.floor(v), 0, 255)
			end
		end
	end
	local function readDisciple(d: any): any
		local D = Config.DISCIPLE
		return {
			name = type(d.name) == "string" and table.find(D.names, d.name) and d.name or D.names[1],
			robe = math.clamp(math.floor(num(d.robe, #D.robes)), 1, #D.robes),
			style = (type(d.style) == "string" and Config.STYLE_BY_ID[d.style]) and d.style or "samjae",
			lv = math.clamp(math.floor(num(d.lv, D.maxLv)), 1, D.maxLv),
			xp = num(d.xp, 1e9),
			job = (d.job == "gather" or d.job == "errand" or d.job == "hell") and d.job or "train",
			since = math.floor(num(d.since, 1e11)),
			restUntil = math.floor(num(d.restUntil, 1e11)),
			frac = num(d.frac, 10),
		}
	end
	if type(data.disciple) == "table" then
		p.disciple = readDisciple(data.disciple)
	end
	-- 3.99.99판 문하생 명부 (지금 데리고 있지 않은 제자들). 자리 수를 넘는 것은 버리지 않고 남겨 둔다
	p.discBench = {}
	if type(data.discBench) == "table" then
		for i, d in ipairs(data.discBench) do
			if type(d) == "table" and i <= 4 then
				table.insert(p.discBench, readDisciple(d))
			end
		end
	end
	p.nmWeek = math.floor(num(data.nmWeek, 1e7))
	p.nmWeekBest = math.floor(num(data.nmWeekBest, 1e5))
	p.refine = {}
	if type(data.refine) == "table" then
		for id, v in pairs(data.refine) do
			local sd = type(id) == "string" and Config.STYLE_BY_ID[id]
			if sd and sd.forge and type(v) == "number" then
				(p.refine :: any)[id] = math.clamp(math.floor(v), 0, Config.REFINE.max)
			end
		end
	end
	p.attStreak = math.floor(num(data.attStreak, 1e6))
	p.attTotal = math.floor(num(data.attTotal, 100))
	-- 3.40판 개발자 상품 영수증
	p.receipts = {}
	if type(data.receipts) == "table" then
		for _, r in ipairs(data.receipts) do
			if type(r) == "string" and #r < 64 and #(p.receipts :: { string }) < 50 then
				table.insert(p.receipts :: { string }, r)
			end
		end
	end
	p.pvpRule = 2
	p.mounts = flags(data.mounts, function(k)
		return Config.MOUNT_BY_ID[k] ~= nil
	end)
	p.mounts.horse = true
	p.skyGems = math.floor(num(data.skyGems, 1e9))
	if type(data.mats) == "table" then
		for id, n in pairs(data.mats) do
			if type(id) == "string" and Config.SKY_MAT_BY_ID[id] and type(n) == "number" then
				p.mats[id] = math.floor(num(n, 1e6))
			end
		end
	end
	p.skyBuffUntil = num(data.skyBuffUntil, 4e9)
	if type(data.skyTint) == "table" then
		for id, on in pairs(data.skyTint) do
			if type(id) == "string" and Config.STYLE_BY_ID[id] and on == true then
				p.skyTint[id] = true
			end
		end
	end
	p.skyTintOff = data.skyTintOff == true or nil
	p.skyAura = data.skyAura == true or nil
	do
		local au = type(data.achAura) == "string" and Config.ACH_AURA_BY_ID[data.achAura]
		-- 증표 오라는 게임패스 확인이 들어온 뒤라 일단 남겨 둔다 (두르는 것은 refreshFighter가 가진 것만)
		p.achAura = (au and (au.pass or p.ach[au.ach])) and au.id or nil
	end
	-- 3.19.8판: 처치 연출을 없앴다. 천정으로 산 연출은 산 값만큼 천정으로 돌려준다 (저장하면 killFx 칸이 사라지니 한 번만 돌려준다)
	if type(data.killFx) == "table" then
		local back = 0
		for id, on in pairs(data.killFx) do
			local cost = type(id) == "string" and Config.KILL_FX_REFUND[id]
			if cost and on == true then
				back += cost
			end
		end
		if back > 0 then
			p.skyGems += back
			p.kfRefund = back
		end
	end
	p.spawnAt = (type(data.spawnAt) == "string" and Config.JUMAK_BY_ID[data.spawnAt] and not Config.JUMAK_BY_ID[data.spawnAt].village) and data.spawnAt or nil
	p.swordPulls = math.floor(num(data.swordPulls, 100000))
	for _, key in ipairs({ "mq", "mqn" }) do
		local src = (data :: any)[key]
		if type(src) == "table" then
			for sid, v in pairs(src) do
				if type(sid) == "string" and Config.MINIQUEST and Config.MINIQUEST[sid] and type(v) == "number" then
					(p :: any)[key][sid] = math.floor(num(v, 100))
				end
			end
		end
	end
	-- 3.74판: 부탁이 길어졌다. 예전 부탁을 이미 다 들어준 사람은 늘어난 단계를 하지 않아도 된다
	if (tonumber(data.mqv) or 1) < 2 then
		for sid, q in pairs(Config.MINIQUEST or {}) do
			if q.old and (p.mq[sid] or 0) > q.old then
				p.mq[sid] = #q.steps + 1
			end
		end
	end
	-- 3.99.5판: 부탁이 다시 길어졌다. 예전 단계를 다 들어준 사람은 끝난 그대로
	if (tonumber(data.mqv) or 1) < 3 then
		for sid, q in pairs(Config.MINIQUEST or {}) do
			if q.v2len and (p.mq[sid] or 0) > q.v2len then
				p.mq[sid] = #q.steps + 1
			end
		end
	end
	-- 3.99.8판: 부탁이 3 ~ 5단계로 줄었다. 진행 중이던 단계가 넘치면 마지막 단계 (돌아가기 · 바치기) 로
	if (tonumber(data.mqv) or 1) < 4 then
		for sid, q in pairs(Config.MINIQUEST or {}) do
			local cur = p.mq[sid] or 0
			if cur > #q.steps then
				p.mq[sid] = #q.steps + ((cur > (q.v2len or #q.steps)) and 1 or 0)
				p.mqn[sid] = 0
			end
		end
	end
	p.mqv = 4
	-- 3.99.9판: 허무경 너머 ★ 의 가장 높은 별 (다시 들어와도 알림을 되풀이하지 않게)
	;(p :: any).starBest = math.floor(num(data.starBest, 1e6))
	-- 3.38.2판: 금룡이 빠졌다. 없어진 탈것은 기록에서 지우고 골라 둔 것이 없어졌으면 말로
	for id in pairs(p.mounts) do
		if not Config.MOUNT_BY_ID[id] then
			p.mounts[id] = nil
		end
	end
	p.mountSel = (type(data.mountSel) == "string" and p.mounts[data.mountSel] and Config.MOUNT_BY_ID[data.mountSel]) and data.mountSel or "horse"
	p.pvpOff = (p.pvpUnlocked and data.pvpOff == true) or nil
	p.gates = flags(data.gates, function(k)
		local i = tonumber(k)
		return i ~= nil and Config.Realms[i] ~= nil
	end)
	p.fragments = flags(data.fragments, function(k)
		local i = tonumber(k)
		return i ~= nil and Config.Fragments[i] ~= nil
	end)
	if type(data.gradeUp) == "table" then
		for id, v in pairs(data.gradeUp) do
			if type(id) == "string" and Config.STYLE_BY_ID[id] and type(v) == "number" then
				p.gradeUp[id] = math.clamp(math.floor(v), 0, #Config.BREAKTHROUGH)
			end
		end
	end
	-- 3.99.3판: 이야기 세 줄기 (지상은 p.story · p.prog · p.accepted 그대로, 천상 · 지옥은 p.lines)
	p.lines = {}
	if type(data.lines) == "table" then
		for _, k in ipairs({ "sky", "hell" }) do
			local d = data.lines[k]
			local list = Config.StoryLines[k]
			if type(d) == "table" and list then
				p.lines[k] = {
					story = math.clamp(math.floor(num(d.story, #list)), 1, #list),
					prog = math.floor(num(d.prog, 1e6)),
					accepted = math.clamp(math.floor(num(d.accepted, #list)), 0, #list),
				}
			end
		end
	end
	p.story = math.clamp(math.floor(num(data.story, #Config.Story)), 1, #Config.Story)
	p.prog = math.floor(num(data.prog, 1e6))
	-- 받은 이야기 (예전 기록은 지금 장을 받은 것으로 친다)
	p.accepted = type(data.accepted) == "number" and math.clamp(math.floor(num(data.accepted, #Config.Story)), 0, #Config.Story) or p.story
	-- 2.7.7판: 장이 끼어들어 번호가 바뀌었다. 예전 기록은 그 장의 이름으로 새 번호를 찾는다
	-- 3.99.3판: 8판까지는 한 줄 (STORY_ALL) 의 번호. 그 자리까지 지나온 장을 줄기마다 나눠 이어 준다
	if (tonumber(data.storyVer) or 0) < 9 and type(data.story) == "number" then
		local all = Config.STORY_ALL
		local oldN = math.floor(data.story)
		local allIdx: number? = nil
		do
			-- 2.9판: 2판 기록은 2판 장 이름으로 (권왕 한 장은 환생의 첫 장으로)
			-- 3.2.6판: 3판 기록은 3판 장 이름으로
			local titles = data.storyVer == 8 and Config.STORY_TITLES_V8 or data.storyVer == 7 and Config.STORY_TITLES_V7 or data.storyVer == 6 and Config.STORY_TITLES_V6 or data.storyVer == 5 and Config.STORY_TITLES_V5 or data.storyVer == 4 and Config.STORY_TITLES_V4 or data.storyVer == 3 and Config.STORY_TITLES_V3 or data.storyVer == 2 and Config.STORY_TITLES_V2 or Config.STORY_OLD_TITLES
			local title = titles[math.clamp(oldN, 1, #titles)]
			if data.storyVer == 2 then
				title = Config.STORY_REMAP_V2[title] or title
			end
			title = Config.STORY_REMAP_V3[title] or title
			if data.storyVer == 5 then
				title = Config.STORY_REMAP_V5[title] or title
			end
			for i, ch in ipairs(all) do
				if ch.title == title then
					allIdx = i
					break
				end
			end
		end
		if allIdx then
			local cur = all[allIdx]
			local wasAccepted = data.accepted == nil or math.floor(tonumber(data.accepted) or -1) == oldN
			for _, k in ipairs(Config.STORY_LINE_ORDER) do
				local list = Config.StoryLines[k]
				local n = 1
				for i, ch in ipairs(list) do
					if (ch.allIdx or math.huge) < allIdx then
						n = i + 1
					end
				end
				n = math.min(n, #list)
				local isCur = cur.line == k and list[n] == cur
				local L = { story = n, prog = isCur and math.floor(num(data.prog, 1e6)) or 0, accepted = (isCur and wasAccepted) and n or 0 }
				if k == "ground" then
					p.story, p.prog, p.accepted = L.story, L.prog, L.accepted
				else
					p.lines[k] = L
				end
			end
		end
	end
	-- 3.99.4판: 9판 기록 (줄기별 번호) 은 줄기마다 장 이름으로 새 번호를 찾는다
	if data.storyVer == 9 or data.storyVer == 10 or data.storyVer == 11 or data.storyVer == 12 or data.storyVer == 13 or data.storyVer == 14 then
		for _, k in ipairs(Config.STORY_LINE_ORDER) do
			local L = k == "ground" and p or p.lines[k]
			local oldT = (data.storyVer == 9 and Config.STORY_LINE_TITLES_V9 or data.storyVer == 10 and Config.STORY_LINE_TITLES_V10 or data.storyVer == 11 and Config.STORY_LINE_TITLES_V11 or data.storyVer == 12 and Config.STORY_LINE_TITLES_V12 or data.storyVer == 13 and Config.STORY_LINE_TITLES_V13 or Config.STORY_LINE_TITLES_V14)[k]
			local list = Config.StoryLines[k]
			if L and oldT and list then
				local wasAcc = L.accepted == L.story
				local title = oldT[math.clamp(L.story, 1, #oldT)]
				for i, ch in ipairs(list) do
					if ch.title == title then
						L.story = i
						L.accepted = wasAcc and i or 0
						break
					end
				end
			end
		end
	end
	p.storyVer = Config.STORY_V
	p.autoOn = data.autoOn == true or nil
	p.rebirth = math.floor(num(data.rebirth, Config.REBIRTH.max))
	p.samsara = math.min(p.rebirth, math.floor(num(data.samsara, Config.REBIRTH.max)))
	-- 3.0판: 넘은 시련의 환생 권법 (2.9판에 넘은 기록에도 준다)
	for i = 1, p.samsara do
		local sid = Config.REBIRTH_STYLES[i]
		if sid then
			p.styles[sid] = true
		end
	end
	if type(data.perks) == "table" then
		local left = Config.perkPoints(p.rebirth, p.samsara)
		for _, pk in ipairs(Config.PERKS) do
			local lv = math.min(math.floor(num(data.perks[pk.id], Config.PERK_MAX)), left)
			if lv > 0 then
				p.perks[pk.id] = lv
				left -= lv
			end
		end
	end
	p.ach = flags(data.ach, function(k)
		return Config.ACH_BY_ID[k] ~= nil
	end)
	if type(data.title) == "string" and p.ach[data.title] and Config.ACH_BY_ID[data.title].title then
		p.title = data.title
	end
	if type(data.counts) == "table" then
		for _, k in ipairs({ "raid", "maze" }) do
			p.counts[k] = math.floor(num(data.counts[k], 1e9))
		end
	end
	p.autoStat = (data.autoStat == "all" or (type(data.autoStat) == "string" and Config.AUTO_TRAIN.kinds[data.autoStat] ~= nil)) and data.autoStat or nil
	return p
end

type State = {
	canSave: boolean,
	loadedAt: number?, -- 기록을 연 때 (os.time)
	savedAt: number?, -- 마지막으로 저장한 때 (os.clock)
	dirty: boolean,
	tester: boolean,
	reqWindow: number,
	reqCount: number,
	training: any?,
	trainAt: number,
	ringIdx: number,
	potionAt: number,
	charConn: RBXScriptConnection?,
	tpIdx: number?,
	simmaAt: number?,
	owned: { [string]: boolean }?,
	autoAt: number?,
	autoIdx: number?,
}

local profiles: { [Player]: Profile } = {}
local states: { [Player]: State } = {}

local store: DataStore? = nil
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok then
		store = ds
	end
end

-- 3.18판 세션 표시: 서버를 옮겨 다닐 때 (다시 들어오기 · 배틀그라운드 다녀오기) 앞 서버가 아직 저장 중이면
-- 새 서버가 옛 기록을 읽어 진행이 사라질 수 있다. 그래서 기록에 "어느 서버가 열고 있는지"를 적어 두고,
-- 다른 서버가 연 채 (LOCK_SEC 안)면 그 서버가 마지막 저장을 끝낼 때까지 잠깐 기다린다
local LOCK_SEC = 180
local JOB = game.JobId ~= "" and game.JobId or "studio"
local function loadProfile(player: Player): (Profile, boolean)
	local ds = store
	if not ds then
		return defaultProfile(), false
	end
	local key = "p_" .. player.UserId
	if BATTLE then
		-- 배틀그라운드는 메인 기록을 읽기만 한다 (세션 표시를 건드리지 않는다)
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return ds:GetAsync(key)
			end)
			if ok then
				return sanitize(result), true
			end
			task.wait(attempt)
		end
		return defaultProfile(), false
	end
	for attempt = 1, 12 do
		local busy = false
		local ok, result = pcall(function()
			return ds:UpdateAsync(key, function(old: any)
				if type(old) == "table" and old._open and old._job ~= JOB and os.time() - (tonumber(old._t) or 0) < LOCK_SEC and attempt < 12 then
					busy = true
					return nil -- 바꾸지 않는다 (앞 서버가 아직 열고 있다)
				end
				if type(old) ~= "table" then
					return nil -- 새 사람: 첫 저장 때 만든다
				end
				old._job, old._open, old._t = JOB, true, os.time()
				return old
			end)
		end)
		if not player.Parent then
			return defaultProfile(), false
		end
		if ok and not busy then
			return sanitize(result), true
		elseif ok and busy then
			if attempt == 1 then
				Push:FireClient(player, "toast", "📜 앞 서버의 기록 저장을 기다리는 중... (잠시만요)")
			end
			task.wait(2.5) -- 앞 서버의 마지막 저장을 기다린다 (최대 약 30초, 그 뒤에는 그냥 연다)
		else
			task.wait(math.min(attempt, 4))
		end
	end
	return defaultProfile(), false
end

-- 저장: 세 번까지 다시 시도한다 (실패하면 다음 자동 저장 때 또 시도). final = 나갈 때 (세션 표시를 푼다)
local saving = 0
local function saveProfile(player: Player, final: boolean?)
	local p, st = profiles[player], states[player]
	local ds = store
	if not p or not st or not st.canSave or not ds then
		return
	end
	saving += 1
	local out = table.clone(p) :: any
	out._job, out._open, out._t = JOB, not final, os.time()
	out.lastSeen = os.time()
	p.lastSeen = out.lastSeen
	for attempt = 1, 3 do
		local ok = pcall(function()
			ds:UpdateAsync("p_" .. player.UserId, function(old: any)
				-- 다른 서버가 이 사람을 새로 열었다면 (내가 늦게 저장하는 옛 서버) 덮어쓰지 않는다
				if type(old) == "table" and old._open and old._job ~= JOB and (tonumber(old._t) or 0) > (st.loadedAt or 0) then
					return nil
				end
				return out
			end)
		end)
		if ok then
			st.dirty = false
			st.savedAt = os.clock()
			break
		end
		task.wait(attempt)
	end
	saving -= 1
end

local function isTester(player: Player): boolean
	if not Config.TEST_MODE then
		return false
	end
	if RunService:IsStudio() then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

------------------------------------------------------------------------
-- 계산
------------------------------------------------------------------------
local Calc = {}

function Calc.total(p: Profile): number
	local t = 0
	for _, s in ipairs(Config.Stats) do
		t += p.stats[s.id] or 0
	end
	return t
end

-- 지금 경지: 능력치로 닿은 경지라도, 특급부터는 그 경지의 관문을 넘어야 오른다
function Calc.realm(p: Profile): (number, any)
	local idx = Config.realmOf(Calc.total(p), Config.realmCap(p.rebirth or 0))
	-- 3.2.5판: 관문이 꺼져 있으면 능력치로 닿은 경지 그대로
	for i = Config.GATE.from, Config.GATE.enabled and idx or 0 do
		if not (p.gates and p.gates[tostring(i)]) then
			idx = i - 1
			break
		end
	end
	return idx, Config.Realms[idx]
end
-- 능력치는 닿았는데 관문을 아직 못 넘은 경지 (없으면 nil)
function Calc.gateNext(p: Profile): number?
	local reach = Config.realmOf(Calc.total(p), Config.realmCap(p.rebirth or 0))
	local now = Calc.realm(p)
	if reach > now then
		return now + 1
	end
	return nil
end

-- 3.0판: 능력치를 더한다. 관문에 막혀 있으면 (능력치는 다음 경지에 닿았는데 관문을 못 넘었으면) 더 오르지 않는다
-- 오르기 전 합이 이미 문턱을 넘어 있던 예전 기록은 그 자리에서 멈춘다 (깎지는 않는다). 실제로 오른 양을 돌려준다
local function addStat(p: Profile, id: string, amount: number): number
	local before = Calc.total(p)
	p.stats[id] += amount
	local nxt = Calc.gateNext(p)
	if nxt then
		local over = Calc.total(p) - math.max(before, Config.Realms[nxt].need)
		if over > 0 then
			p.stats[id] -= math.min(amount, over)
		end
	end
	return Calc.total(p) - before
end

-- 3.99.9판: 허무경 너머 ★ (환생을 모두 마치고 마지막 경지에 오른 뒤의 별)
function Calc.stars(p: Profile): number
	if (p.rebirth or 0) < (Config.STAR.fromRebirth or 6) then
		return 0
	end
	-- 3.99.57판: 별은 지금 열린 끝 경지 너머 (육환 허무경 · 칠환 적멸경 · 팔환 열반경)
	local cap = Config.realmCap(p.rebirth or 0)
	local idx = Calc.realm(p)
	if idx < cap then
		return 0
	end
	local need = Config.Realms[cap].need
	local t = Calc.total(p)
	if need <= 0 or t < need * Config.STAR.growth then
		return 0
	end
	return math.floor(math.log(t / need) / math.log(Config.STAR.growth) + 1e-9)
end
-- 2.9판: 지금 도전할 수 있는 윤회의 시련 (없으면 nil). n번째 환생 뒤 생사경에 오르면 n번째가 열린다
function Calc.samsaraNext(p: Profile): number?
	local n = (p.samsara or 0) + 1
	if n <= (p.rebirth or 0) and Calc.realm(p) >= Config.SAMSARA.realm then
		return n
	end
	return nil
end
-- 산 특전 단계의 합
function Calc.perkUsed(p: Profile): number
	local n = 0
	for _, lv in pairs(p.perks or {}) do
		n += lv
	end
	return n
end
-- 3.38판: 이 기록의 주인이 그 게임패스를 가졌나 (기록만 받는 곳에서 쓴다)
local function profileOwns(p: Profile, pass: string): boolean
	for player, pp in pairs(profiles) do
		if pp == p then
			local st = states[player]
			local owned = st and (st :: any).owned
			return owned ~= nil and owned[pass] == true
		end
	end
	return false
end
function Calc.perk(p: Profile, id: string): number
	return Config.perkMult(p.perks, id)
end

-- 끼운 심법의 효과 합 { hp, dmg, def, steal, speed, chi, cd, ult }
function Calc.manualBonus(p: Profile): { [string]: number }
	local b = { hp = 0, dmg = 0, def = 0, steal = 0, speed = 0, chi = 0, cd = 0, ult = 0 }
	local cap = Config.manualSlots(profileOwns(p, "slot4"))
	for i, id in ipairs(p.equip or {}) do
		if i > cap then
			break
		end
		local m = Config.MANUAL_BY_ID[id]
		local r = p.manuals and p.manuals[id]
		if m and r then
			b[m.stat] += Config.manualValue(id, r)
		end
	end
	b.def = math.min(b.def, 0.5)
	b.cd = math.min(b.cd, 0.4)
	return b
end

function Calc.mastery(p: Profile, styleId: string): { lv: number, xp: number }
	local m = p.mastery[styleId]
	if not m then
		m = { lv = 1, xp = 0 }
		p.mastery[styleId] = m
	end
	return m
end

function Calc.unlocked(p: Profile, slot: string): boolean
	if p.style == "" then
		return false
	end
	local need = Config.SKILL_UNLOCK[slot]
	if not need then
		return true
	end
	return Calc.mastery(p, p.style).lv >= need
end

------------------------------------------------------------------------
-- 상태 보내기와 이름표
------------------------------------------------------------------------
-- 테스트 스위치: 내공 무한·쿨 없음 (사람마다, 저장하지 않는다)
local TEST_INF: { [Player]: boolean? } = {}
-- 로벅스 상품 (아래에서 채운다)
local Premium: any
-- 게임패스 배율 한곳에 (두 배 수련 · 두 배 처치)
local PassMult = {}
function PassMult.train(player: Player): number
	return Premium.owns(player, "train2x") and 2 or 1
end
function PassMult.kill(player: Player): number
	return Premium.owns(player, "kill2x") and Config.PASS.killMult or 1
end

local function toast(player: Player, text: string)
	Push:FireClient(player, "toast", text)
end

------------------------------------------------------------------------
-- 3.19.6판 권법 시험장: 데미지 챌린지 (3초 세고 20초 동안 챌린지 목인에게 준 피해를 모두 센다) · 반격 코너 (흘린 횟수)
------------------------------------------------------------------------
local DmgCh = { runs = {} :: { [Player]: any }, board = {} :: { [Player]: number }, label = nil :: TextLabel?, parries = {} :: { [Player]: number } }
function DmgCh.refresh()
	local lab = DmgCh.label
	if not lab then
		return
	end
	local list = {}
	for pl, v in pairs(DmgCh.board) do
		if pl.Parent then
			table.insert(list, { pl.DisplayName, v })
		end
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local lines = { "🏆 이 서버 데미지 챌린지 (20초)" }
	for i = 1, math.min(5, #list) do
		table.insert(lines, string.format("%d. %s  %s", i, list[i][1], Config.formatNumber(list[i][2])))
	end
	if #list == 0 then
		table.insert(lines, "아직 기록이 없어요")
	end
	lab.Text = table.concat(lines, "\n")
end
function DmgCh.start(player: Player)
	if BATTLE then
		return
	end
	local p = profiles[player]
	if not p then
		return
	end
	if DmgCh.runs[player] then
		toast(player, "🎯 이미 챌린지 중이에요")
		return
	end
	local C = Config.DMG_CHALLENGE
	local t0 = os.clock() + C.countdown
	local run = { at = t0, ends = t0 + C.dur, total = 0, hits = 0, maxHit = 0, pushAt = 0 }
	DmgCh.runs[player] = run
	Push:FireClient(player, "dmgChallenge", { phase = "count", countdown = C.countdown, dur = C.dur, best = p.dmgBest20 or 0 })
	task.delay(C.countdown + C.dur + 0.15, function()
		if DmgCh.runs[player] ~= run then
			return
		end
		DmgCh.runs[player] = nil
		if not player.Parent then
			return
		end
		local pp = profiles[player]
		local total = math.floor(run.total)
		local newBest = false
		if pp and total > (pp.dmgBest20 or 0) then
			pp.dmgBest20 = total
			newBest = true
		end
		DmgCh.board[player] = math.max(DmgCh.board[player] or 0, total)
		Push:FireClient(player, "dmgChallenge", { phase = "done", total = total, hits = run.hits, maxHit = math.floor(run.maxHit), dps = math.floor(total / C.dur), best = pp and pp.dmgBest20 or total, newBest = newBest })
		DmgCh.refresh()
	end)
end
-- 맞힐 때마다 (Combat 의 onHit): 챌린지 목인에게 준 피해만 센다
function DmgCh.onHit(att: any, tgt: any, dmg: number)
	if not att.player or not tgt.model or tgt.model:GetAttribute("Challenge") ~= true then
		return
	end
	local run = DmgCh.runs[att.player]
	local t = os.clock()
	if not run or t < run.at or t > run.ends then
		return
	end
	run.total += dmg
	run.hits += 1
	run.maxHit = math.max(run.maxHit, dmg)
	if t - run.pushAt > 0.12 then
		run.pushAt = t
		Push:FireClient(att.player, "dmgChallenge", { phase = "tick", total = math.floor(run.total), hits = run.hits })
	end
end
-- 흘리기 사범의 공격을 흘렸다
function DmgCh.onParry(tgt: any, att: any)
	if not tgt.player or not att.npc or att.model:GetAttribute("Practice") ~= true then
		return
	end
	local n = (DmgCh.parries[tgt.player] or 0) + 1
	DmgCh.parries[tgt.player] = n
	att.model:SetAttribute("Parries", (tonumber(att.model:GetAttribute("Parries")) or 0) + 1)
	if n % 10 == 0 then
		toast(tgt.player, string.format("🛡 흘리기 %d번! 흘린 뒤 바로 치면 반격이 들어가요", n))
	end
end
Players.PlayerRemoving:Connect(function(pl: Player)
	DmgCh.runs[pl] = nil
	DmgCh.parries[pl] = nil
	if DmgCh.board[pl] then
		DmgCh.board[pl] = nil
		DmgCh.refresh()
	end
end)

-- 장소 이동 실패 (예: 773) 까닭을 화면에 보이고 한 번만 다시 해 본다 (일시 오류일 때)
local tpRetried: { [Player]: boolean? } = {}
game:GetService("TeleportService").TeleportInitFailed:Connect(function(player: Player, result: Enum.TeleportResult, err: string)
	local t = Battle.lastTry[player]
	if result == Enum.TeleportResult.Failure and t and not tpRetried[player] then
		tpRetried[player] = true
		task.delay(2, function()
			if player.Parent then
				Battle.teleport(player, t.toBattle)
			end
		end)
		return
	end
	tpRetried[player] = nil
	warn("[권왕] 장소 이동 실패", player.Name, result, err, t and t.id)
	toast(player, Battle.failText(player, result, err))
end)

-- 컷씬: 그 장면을 처음 맞을 때만 (보았다고 적어 둔다). data = { at = 비출 자리, m = 비출 모델 }
local function cutscene(player: Player, id: string, data: any?): boolean
	local p, st = profiles[player], states[player]
	if BATTLE or not p or not st or p.seen[id] or not Config.CUTSCENES[id] then
		return false
	end
	p.seen[id] = true
	st.dirty = true
	local d = data or {}
	d.id = id
	Push:FireClient(player, "cutscene", d)
	return true
end

------------------------------------------------------------------------
-- 1.9판: 업적. 조건을 채우면 저절로 이루어지고 보상이 들어온다 (상태를 보낼 때마다 살핀다)
------------------------------------------------------------------------
local Ach = {}
local function keyCount(t: { [any]: any }?): number
	local n = 0
	for _ in pairs(t or {}) do
		n += 1
	end
	return n
end
------------------------------------------------------------------------
-- 3.20판 도감: 갈래마다 가진 수, 25 · 50 · 75 · 100% 보상, 처음 만난 적 알림
------------------------------------------------------------------------
local Dex = {}
function Dex.has(p: Profile, cat: string, id: string): boolean
	if cat == "styles" then
		return p.styles[id] == true
	elseif cat == "enemies" then
		return (p.dex[id] or 0) > 0
	elseif cat == "bosses" then
		return (p.bosses[id] or 0) > 0
	elseif cat == "masters" then
		return p.found[id] == true
	end
	return false
end
function Dex.count(p: Profile, cat: string): (number, number)
	local n = 0
	for _, e in ipairs(Config.DEX[cat]) do
		if Dex.has(p, cat, e.id) then
			n += 1
		end
	end
	return n, #Config.DEX[cat]
end
function Dex.value(p: Profile, kind: string): number
	if kind == "dexEnemy" then
		return (Dex.count(p, "enemies"))
	elseif kind == "dexBoss" then
		return (Dex.count(p, "bosses"))
	end
	-- 별 셋을 채운 적·보스 수
	local n = 0
	local SE, SB = Config.DEX_STARS.enemies, Config.DEX_STARS.bosses
	for _, e in ipairs(Config.DEX.enemies) do
		if (p.dex[e.id] or 0) >= SE[#SE] then
			n += 1
		end
	end
	for _, e in ipairs(Config.DEX.bosses) do
		if (p.bosses[e.id] or 0) >= SB[#SB] then
			n += 1
		end
	end
	return n
end
function Dex.check(player: Player, p: Profile)
	p.dexRw = p.dexRw or {}
	for _, cat in ipairs(Config.DEX_CATS) do
		local have, total = Dex.count(p, cat.id)
		for i, M in ipairs(Config.DEX_MILESTONES) do
			local key = cat.id .. "_" .. i
			if not p.dexRw[key] and total > 0 and have >= math.ceil(total * M.at) then
				p.dexRw[key] = true
				p.coins += M.coins or 0
				p.scrolls += M.scrolls or 0
				p.skyGems += M.gems or 0
				local got = { "💰 " .. Config.formatNumber(M.coins or 0) }
				if M.scrolls then
					table.insert(got, "📜 " .. M.scrolls)
				end
				if M.gems then
					table.insert(got, "💠 " .. Config.formatNumber(M.gems))
				end
				Push:FireClient(player, "dexReward", { cat = cat.id, name = cat.name, icon = cat.icon, pct = math.floor(M.at * 100), got = table.concat(got, "  ") })
				local st = states[player]
				if st then
					st.dirty = true
				end
			end
		end
	end
end
-- 쓰러뜨릴 때: 적 종류의 수를 세고 처음 만난 적·보스와 별이 오를 때 알린다
function Dex.onKill(player: Player, p: Profile, rawId: string?, isBoss: boolean)
	if type(rawId) ~= "string" then
		return
	end
	local typeId = rawId :: string
	local cat, n, entry
	if isBoss then
		for _, e in ipairs(Config.DEX.bosses) do
			if e.id == typeId then
				entry = e
			end
		end
		cat, n = "bosses", p.bosses[typeId] or 0
	else
		entry = Config.DEX_ENEMY[typeId]
		if not entry then
			return
		end
		p.dex = p.dex or {}
		p.dex[typeId] = (p.dex[typeId] or 0) + 1
		cat, n = "enemies", p.dex[typeId]
	end
	if not entry then
		return
	end
	local stars = Config.DEX_STARS[cat]
	for k, need in ipairs(stars) do
		if n == need then
			local have, total = Dex.count(p, cat)
			if k == 1 then
				Push:FireClient(player, "dexNew", { cat = cat, name = entry.name, have = have, total = total })
			else
				toast(player, string.format("📖 도감 · %s %s (%s 쓰러뜨림)", entry.name, string.rep("⭐", k), Config.formatNumber(need)))
			end
		end
	end
end

function Ach.value(p: Profile, a: any): number
	local k = a.kind
	if k == "kills" then
		return p.kills
	elseif k == "bossSum" then
		local n = 0
		for _, v in pairs(p.bosses) do
			n += v
		end
		return n
	elseif k == "boss" then
		return p.bosses[a.arg] or 0
	elseif k == "realm" then
		return (Calc.realm(p))
	elseif k == "rebirth" then
		return p.rebirth
	elseif k == "styles" then
		return keyCount(p.styles)
	elseif k == "transcend" then
		local n = 0
		for id in pairs(p.styles) do
			local sd = Config.STYLE_BY_ID[id]
			if sd and sd.transcend then
				n += 1
			end
		end
		return n
	elseif k == "mastery" then
		local n = 0
		for id, m in pairs(p.mastery) do
			if p.styles[id] and m.lv >= Config.MASTERY_FULL then
				n += 1
			end
		end
		return n
	elseif k == "tower" then
		return p.towerBest
	elseif k == "pvp" then
		return p.pvpWins
	elseif k == "raid" or k == "maze" then
		return p.counts[k] or 0
	elseif k == "masters" then
		return keyCount(p.found)
	elseif k == "dexEnemy" or k == "dexBoss" or k == "dexStars" then
		return Dex.value(p, k)
	elseif k == "mounts" then
		return keyCount(p.mounts)
	elseif k == "manuals" then
		return keyCount(p.manuals)
	-- 3.13판
	elseif k == "samsara" then
		return p.samsara or 0
	elseif k == "stars" then
		return Calc.stars(p)
	elseif k == "story" then
		return p.story or 0
	elseif k == "rebirthStyles" or k == "gear" then
		local n = 0
		for id in pairs(p.styles) do
			local sd = Config.STYLE_BY_ID[id]
			if sd and ((k == "rebirthStyles" and sd.rebirthStyle) or (k == "gear" and Config.hasGear(sd))) then
				n += 1
			end
		end
		return n
	elseif k == "tint" then
		return keyCount(p.skyTint or {})
	elseif k == "aura" then
		return p.skyAura and 1 or 0
	elseif k == "manualTop" then
		local best = 0
		for _, r in pairs(p.manuals) do
			best = math.max(best, r)
		end
		return best
	elseif k == "seen" then
		return p.seen[a.arg] and 1 or 0
	elseif k == "eggs" then
		local n = 0
		for _, key in ipairs({ "egg_cairnAll", "egg_cat", "egg_ducks", "egg_sword" }) do
			if p.seen[key] then
				n += 1
			end
		end
		return n
	end
	return 0
end
-- 새로 이룬 업적에 보상을 주고 알린다 (상태는 부른 쪽이 보낸다)
function Ach.check(player: Player, p: Profile)
	if BATTLE then
		return -- 배틀그라운드에서는 업적을 세지 않는다 (기록을 저장하지 않으니)
	end
	for _, a in ipairs(Config.ACHIEVEMENTS) do
		-- 3.14판: 이미 이룬 신화 업적의 전용 탈것도 받는다 (이 판 전에 이룬 사람)
		if p.ach[a.id] and a.mount and not p.mounts[a.mount] then
			p.mounts[a.mount] = true
			local st0 = states[player]
			if st0 then
				st0.dirty = true
			end
		end
		if not p.ach[a.id] and Ach.value(p, a) >= a.n then
			p.ach[a.id] = true
			p.coins += a.coins or 0
			p.skyGems += a.gems or 0
			p.scrolls += a.scrolls or 0
			if a.mount then
				p.mounts[a.mount] = true
			end
			-- 3.19.9판: 신화 업적의 오라. 두른 것이 없으면 바로 두른다
			if a.aura and not p.achAura then
				p.achAura = a.aura
				local fa = Combat.fighterOfPlayer(player)
				if fa then
					fa.model:SetAttribute("AchAura", a.aura)
				end
			end
			local st = states[player]
			if st then
				st.dirty = true
			end
			Push:FireClient(player, "ach", { id = a.id })
		end
	end
end
function Ach.progress(p: Profile): { [string]: number }
	local out = {}
	for _, a in ipairs(Config.ACHIEVEMENTS) do
		out[a.id] = math.min(a.n, Ach.value(p, a))
	end
	return out
end

-- 3.99.3판: pushState 가 줄기 상태를 읽어서 위로 올린다
local Story: any = {}

local function pushState(player: Player)
	local p, st = profiles[player], states[player]
	if not p or not st then
		return
	end
	Ach.check(player, p)
	Dex.check(player, p)
	if p.kfRefund then
		toast(player, string.format("💥 처치 연출이 없어져, 산 값 💠 천정 %s을(를) 돌려드렸어요", Config.formatNumber(p.kfRefund)))
		p.kfRefund = nil
		st.dirty = true
	end
	local idx, realm = Calc.realm(p)
	local mastery = {}
	for id in pairs(p.styles) do
		local m = Calc.mastery(p, id)
		mastery[id] = { lv = m.lv, xp = m.xp, need = Config.masteryNeed(m.lv) }
	end
	local owned = {}
	for id in pairs(p.styles) do
		table.insert(owned, id)
	end
	Push:FireClient(player, "state", {
		coins = p.coins,
		stats = p.stats,
		total = Calc.total(p),
		realm = idx,
		realmName = realm.name .. ((Calc.stars(p) > 0) and (" ★" .. Calc.stars(p)) or ""),
		stars = Calc.stars(p),
		pillN = (p.pillRealm == idx) and p.pillN or 0, -- 3.95판: 이 경지에서 산 대환단
		styles = owned,
		style = p.style,
		mastery = mastery,
		potions = p.potions,
		elixirLeft = math.max(0, p.elixirUntil - os.time()),
		kills = p.kills,
		bosses = p.bosses,
		dex = p.dex,
		dexRw = p.dexRw,
		pvpWins = p.pvpWins,
		learnCost = Config.LEARN_COST[math.min(#owned + 1, #Config.LEARN_COST)],
		training = st.training and st.training.kind or nil,
		tester = st.tester,
		canSave = st.canSave,
		found = p.found,
		trials = p.trials,
		story = p.story,
		prog = p.prog,
		fragments = p.fragments,
		accepted = p.accepted == p.story,
		-- 3.99.3판: 천상 · 지옥 줄기
		lines = (function()
			local out = {}
			for _, ln in ipairs({ "sky", "hell" }) do
				if Story.lineOpen(p, ln) then
					local L = Story.lineState(p, ln)
					out[ln] = { story = L.story, prog = L.prog, accepted = L.accepted == L.story }
				end
			end
			return out
		end)(),
		premium = st.owned or {},
		gateNext = Calc.gateNext(p),
		manuals = p.manuals,
		equip = p.equip,
		enh = p.enh,
		shards = p.shards or 0,
		refine = p.refine or {},
		geopBest = p.geopBest or 0,
		donated = p.donated or 0,
		pages = p.pages or {},
		disciple = p.disciple and {
			count = 1 + #(p.discBench or {}),
			slots = Config.discipleSlots(p.rebirth or 0),
			name = p.disciple.name,
			lv = p.disciple.lv,
			xp = math.floor(p.disciple.xp),
			need = Config.discipleNeed(p.disciple.lv),
			job = p.disciple.job,
			style = p.disciple.style,
			follow = (states[player] and (states[player] :: any).companion) and true or nil,
			away = os.time() - p.disciple.since,
			rest = math.max(0, (p.disciple.restUntil or 0) - os.time()),
		} or nil,
		scrolls = p.scrolls,
		pity = p.pity,
		towerBest = p.towerBest,
		dmgBest = p.dmgBest20 or 0,
		manualCd = Calc.manualBonus(p).cd,
		seen = p.seen,
		pvpUnlocked = p.pvpUnlocked == true,
		pvpOff = p.pvpOff == true,
		mq = p.mq,
		mqn = p.mqn,
		mounts = p.mounts,
		mountSel = p.mountSel,
		skyGems = p.skyGems,
		mats = p.mats,
		skyBuffLeft = math.max(0, p.skyBuffUntil - os.time()),
		skyTint = p.skyTint,
		skyTintOff = p.skyTintOff == true,
		skyAura = p.skyAura == true,
		spawnAt = p.spawnAt or "village",
		achAura = p.achAura,
		autoOn = p.autoOn == true,
		autoStat = p.autoStat or "all",
		gradeUp = p.gradeUp,
		rebirth = p.rebirth,
		perks = p.perks,
		samsara = p.samsara,
		samsaraNext = Calc.samsaraNext(p),
		realmCap = Config.realmCap(p.rebirth),
		ach = p.ach,
		achProg = Ach.progress(p),
		title = p.title,
		power = (function()
			local f = Combat.fighterOfPlayer(player)
			return f and (f :: any).power or 0
		end)(),
	})
end

local function updateTag(player: Player)
	local p = profiles[player]
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not p or not head then
		return
	end
	local _, realm = Calc.realm(p)
	local style = Config.STYLE_BY_ID[p.style]
	local gui = head:FindFirstChild("KwonTag") :: BillboardGui?
	if not gui then
		local g = Instance.new("BillboardGui")
		g.Name = "KwonTag"
		g.Size = UDim2.new(0, 300, 0, 60)
		g.StudsOffset = Vector3.new(0, 2.6, 0)
		-- 칭호 (업적): 이름 위에 작게
		local tl = Instance.new("TextLabel")
		tl.Name = "Title"
		tl.BackgroundTransparency = 1
		tl.Position = UDim2.fromScale(0, -0.42)
		tl.Size = UDim2.fromScale(1, 0.4)
		tl.Font = Enum.Font.GothamBlack
		tl.TextScaled = true
		tl.TextStrokeTransparency = 0.2
		tl.Text = ""
		tl.Parent = g
		g.AlwaysOnTop = true
		g.LightInfluence = 0
		g.MaxDistance = 120
		local top = Instance.new("TextLabel")
		top.Name = "Top"
		top.BackgroundTransparency = 1
		top.Size = UDim2.fromScale(1, 0.55)
		top.Font = Enum.Font.GothamBlack
		top.TextScaled = true
		top.TextStrokeTransparency = 0.3
		top.Parent = g
		local bottom = Instance.new("TextLabel")
		bottom.Name = "Bottom"
		bottom.BackgroundTransparency = 1
		bottom.Position = UDim2.fromScale(0, 0.55)
		bottom.Size = UDim2.fromScale(1, 0.45)
		bottom.Font = Enum.Font.GothamBold
		bottom.TextScaled = true
		bottom.TextStrokeTransparency = 0.3
		bottom.Parent = g
		g.Parent = head
		gui = g
	end
	local g = gui :: BillboardGui
	local top = g:FindFirstChild("Top") :: TextLabel
	local bottom = g:FindFirstChild("Bottom") :: TextLabel
	local rbName = p.rebirth > 0 and Config.REBIRTH.names[p.rebirth] or nil
	-- 3.37판 VIP 게임패스: 이름 앞에 금빛 왕관
	-- 3.37판 VIP 게임패스: 이름 앞에 금빛 왕관
	top.Text = string.format("%s%s[%s%s] %s", (p.donated or 0) > 0 and "💝 " or "", Premium.owns(player, "vip") and "👑 " or "", rbName and (rbName .. " · ") or "", realm.name, player.DisplayName)
	top.TextColor3 = realm.color
	local tl = g:FindFirstChild("Title") :: TextLabel?
	local ta = p.title and Config.ACH_BY_ID[p.title]
	if tl then
		-- 3.13판: 칭호는 화면이 등급에 따라 화려하게 따로 그린다 (TitleId 속성)
		tl.Text = ""
	end
	char:SetAttribute("TitleId", (ta and ta.title) and ta.id or nil)
	bottom.Text = style and (style.icon .. " " .. style.name) or "권법 없음"
	bottom.TextColor3 = style and style.color or Color3.fromRGB(200, 200, 200)
	char:SetAttribute("Realm", realm.name)
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local rv = ls:FindFirstChild("경지")
		if rv and rv:IsA("StringValue") then
			rv.Value = realm.name
		end
		local cv = ls:FindFirstChild("은자")
		if cv and cv:IsA("StringValue") then
			cv.Value = Config.formatNumber(p.coins)
		end
	end
end

-- 능력치·권법·숙련이 바뀌면 무인 수치를 다시 맞춘다
-- 보상 계산용 내 전투력: 후반 공격력 배율은 빼고 센다 (1.8판에 공격력이 오른 만큼 보상이 부풀지 않게)
local function rewardPower(player: Player): number
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	local pw = ((f :: any) and (f :: any).power) or 100
	if p then
		-- 2.4.1판: 피해 쪽 배율(후반 공격력·환생 피해·환생 경지의 피해 배율)을 빼고 경지 표의 전투력과 같은 잣대로
		local idx = Calc.realm(p)
		pw /= math.sqrt(Config.lateAtk(idx) * Config.rebirthDmg(p.rebirth) * Config.rebirthPower(p.rebirth) * Config.realmDmg(idx) / Config.realmPower(idx))
		-- 2.9판: 환생 특전의 체력·피해도 빼고 센다
		pw /= math.sqrt(Calc.perk(p, "hp") * Calc.perk(p, "dmg"))
		-- 2.8판: 체력의 경지 배율이 완만해진 만큼 되돌려 (처치 몫의 잣대는 그대로)
		pw *= math.sqrt(Config.realmPower(idx) / Config.realmHp(idx))
	end
	return pw
end
-- 3.2.2판: 처치 몫의 잣대 (내 수준 적 한 마리가 주는 능력치). 내 전투력과 내 경지의 기준 적 가운데 작은 쪽으로 센다.
-- 처치 몫 표가 가파라 (전투력 1.5배에 능력치 3~5배) 권법 등급·숙련·심법으로 전투력이 경지보다 높으면 한 마리 몫이 몇 배로 불어,
-- 센 권법을 든 후반에는 경지 하나를 스무 마리 남짓에 넘었다. 센 사람은 더 빨리 쓰러뜨려 앞서 가되, 한 마리 몫은 그 경지만큼
local function shareGain(player: Player): number
	local mine = Config.killGain(rewardPower(player))
	local p = profiles[player]
	if not p then
		return mine
	end
	return math.min(mine, Config.killGain(Config.realmRefPower((Calc.realm(p)))))
end
-- 능력치를 얻는 배율 (환생할수록 많이)
local function gainMult(p: Profile): number
	-- 3.99.75판 초반 성장: 첫 삶의 낮은 경지는 능력치를 더 (특급까지 ×2, 초절정까지 ×1.5)
	local early = 1
	if (p.rebirth or 0) == 0 then
		local idx = Calc.realm(p)
		for _, e in ipairs(Config.EARLY_GAIN or {}) do
			if idx <= e[1] then
				early = e[2]
				break
			end
		end
	end
	return Config.rebirthGain(p.rebirth or 0) * Calc.perk(p, "gain") * early * Config.lateGain((Calc.realm(p)))
end

local function refreshFighter(player: Player)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f then
		return
	end
	local idx = Calc.realm(p)
	local m = p.style ~= "" and Calc.mastery(p, p.style).lv or 1
	f.style = p.style
	-- 3.83판: 초반 보호 (Combat · Npc 가 본다)
	;(f :: any).realmIdx = idx
	;(f :: any).rebirth = p.rebirth or 0
	-- 경지 배율: 경지가 오를 때마다 피해·체력이 크게 오른다
	local styleDef = Config.STYLE_BY_ID[p.style]
	-- 3.41판: 게임패스 권법은 깨달음 대신 강화 단계로 센다
	local upArg = (styleDef and styleDef.enh) and ((p.enh :: any)[p.style] or 0) or ((styleDef and styleDef.forge) and ((p.refine or {})[p.style] or 0)) or p.gradeUp[p.style]
	local grade = styleDef and Config.gradeDmg(styleDef, upArg) or 1
	local gradeHp = styleDef and Config.gradeHp(styleDef, upArg) or 1
	f.model:SetAttribute("Enh", (styleDef and styleDef.enh) and upArg or nil)
	local mb = Calc.manualBonus(p)
	local rb = Config.rebirthPower(p.rebirth)
	local starK = Calc.stars(p) -- 3.99.9판 허무경 너머 ★
	f.dmgMult = (1 + Config.STAR.dmg * starK) * Config.statMult(p.stats.str) * Config.masteryDmg(m) * Config.realmDmg(idx) * grade * (1 + mb.dmg) * (p.skyBuffUntil > os.time() and 1.15 or 1) * Config.lateAtk(idx) * Config.rebirthDmg(p.rebirth) * Calc.perk(p, "dmg")
	f.skillMult = math.sqrt(Config.statMult(p.stats.chi))
	local fm = f :: any
	fm.mDef, fm.mSteal, fm.mChi, fm.mCd, fm.mUlt = mb.def, mb.steal, mb.chi, mb.cd, mb.ult
	local oldMax = f.maxHp
	f.maxHp = math.floor(Config.maxHp(p.stats.vit) * Config.realmHp(idx) * gradeHp * (1 + mb.hp) * rb * Calc.perk(p, "hp") * (1 + Config.STAR.hp * starK))
	-- 3.23.8판: 체력 쪽으로 옮긴다 (전투력은 그대로: 공격 ÷S, 체력 ×S)
	do
		local S = Config.PLAYER_HP_SHIFT
		f.dmgMult /= S
		f.maxHp = math.floor(f.maxHp * S)
	end
	f.model:SetAttribute("Rebirth", p.rebirth > 0 and p.rebirth or nil)
	f.model:SetAttribute("Awk", (m >= Config.AWAKEN[1].lv) or nil) -- 각성 (기술이 바뀐다)
	-- 3.12판 천상 빛깔 (지금 권법의 장신구) · 천상 오라
	f.model:SetAttribute("SkyTint", (p.skyTint[p.style] and not p.skyTintOff) or nil)
	f.model:SetAttribute("SkyAura", p.skyAura or nil)
	-- 3.19.9판 업적 오라 (이룬 업적의 것만)
	local achAu = p.achAura and Config.ACH_AURA_BY_ID[p.achAura]
	local stF = states[player]
	f.model:SetAttribute("AchAura", Config.auraOwned(achAu, p.ach, stF and (stF :: any).owned) and achAu.id or nil)
	-- 환생한 무인: 발밑에서 환생 빛깔의 기운이 피어오른다 (횟수만큼 짙게)
	local rootPart = f.model:FindFirstChild("HumanoidRootPart")
	local aura = rootPart and rootPart:FindFirstChild("RebirthAura")
	if rootPart and p.rebirth > 0 then
		local col = Config.REBIRTH.colors[p.rebirth] or Color3.new(1, 1, 1)
		if not aura then
			local at = Instance.new("Attachment")
			at.Name = "RebirthAura"
			at.Position = Vector3.new(0, -2.6, 0)
			local rise = Instance.new("ParticleEmitter")
			rise.Name = "Rise"
			rise.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			rise.LightEmission = 1
			rise.Lifetime = NumberRange.new(0.8, 1.4)
			rise.Speed = NumberRange.new(4, 8)
			rise.SpreadAngle = Vector2.new(12, 12)
			rise.Acceleration = Vector3.new(0, 3, 0)
			rise.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
			rise.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			rise.Shape = Enum.ParticleEmitterShape.Disc
			rise.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			rise.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
			rise.Parent = at
			local ring = Instance.new("ParticleEmitter")
			ring.Name = "Ring"
			ring.Texture = "rbxasset://textures/particles/smoke_main.dds"
			ring.LightEmission = 0.8
			ring.Lifetime = NumberRange.new(1, 1.6)
			ring.Speed = NumberRange.new(0.5, 1)
			ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) })
			ring.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
			ring.Shape = Enum.ParticleEmitterShape.Disc
			ring.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			ring.Parent = at
			at.Parent = rootPart
			aura = at
		end
		local au = aura :: Attachment
		for _, e in ipairs(au:GetChildren()) do
			if e:IsA("ParticleEmitter") then
				e.Color = ColorSequence.new(col, Color3.new(1, 1, 1):Lerp(col, 0.4))
				e.Rate = (e.Name == "Rise" and 6 or 3) * p.rebirth
			end
		end
	elseif aura then
		aura:Destroy()
	end
	-- 3.3판 배틀그라운드: 모두 체력 200, 공격력은 권법 등급만 아주 조금 (능력치·경지·숙련·심법·특전은 보지 않는다)
	if BATTLE then
		local gi = styleDef and Config.gradeRank(styleDef, p.gradeUp[p.style]) or 1
		-- 3.41판: 게임패스 권법은 배틀그라운드에서 전설 권법과 같은 세기
		if styleDef and styleDef.enh then
			gi = Config.STYLE_BY_ID.gumiho.rank or gi
		end
		f.dmgMult = 1 + Config.BATTLE.gradeStep * (gi - 1)
		f.skillMult = 1
		fm.mDef, fm.mSteal, fm.mChi, fm.mCd, fm.mUlt = 0, 0, 0, 0, 0
		f.maxHp = Config.BATTLE.hp
	end
	if oldMax > 0 then
		f.hp = math.min(f.maxHp, f.hp * f.maxHp / oldMax)
	end
	f.walk = Config.walkSpeed(p.stats.agi) * (styleDef and Config.gradeWalk(styleDef, p.gradeUp[p.style]) or 1) * (1 + mb.speed) * Calc.perk(p, "spd")
	local cm = Config.chiMax(p.stats.chi, idx)
	-- 3.91판: 초 오의 (140 · 150) 가 있는 권법은 그릇이 적어도 그만큼 (게임패스 권법을 낮은 경지에 얻거나 환생한 뒤 초 오의를 못 쓰던 것)
	local xs = styleDef and styleDef.skills and styleDef.skills.X
	if xs and type(xs.chi) == "number" then
		cm = math.max(cm, xs.chi)
	end
	if BATTLE then
		f.walk = Config.BATTLE.walk
		cm = Config.BATTLE.chiMax
	end
	;(f :: any).chiMax = cm
	f.model:SetAttribute("ChiMax", cm)
	-- 3.84판: 각성 (치는 순간 곱한다) 도 전투력에 넣는다 (적 쪽은 권법 인플레이션만큼 키웠다. 지도의 추천 · 적 빛깔이 맞게)
	local awk = Config.awakenTier(m)
	local af = awk >= 2 and Config.AWAKEN[2].dmg or (awk == 1 and 1.08 or 1)
	local cp = Config.playerPower(f.dmgMult * af, f.maxHp)
	;(f :: any).power = cp
	-- 3.84판 만물상 소모품 (폭혈단 · 철갑환) 은 몸이 바뀌어도 남는다
	local stb = states[player] :: any
	if stb then
		local fa = f :: any
		fa.shopDmgUntil = stb.shopDmgUntil
		fa.shopDefUntil = stb.shopDefUntil
	end
	f.model:SetAttribute("Power", cp)
	f.model:SetAttribute("Awaken", Config.awakenTier(m))
	Combat.sync(f)
	updateTag(player)
end


------------------------------------------------------------------------
-- 쓰러짐과 보상
------------------------------------------------------------------------
local function respawnPlayer(player: Player)
	local f = Combat.fighterOfPlayer(player)
	if not f then
		return
	end
	f.dead = false
	f.hp = f.maxHp
	f.posture = 0
	f.stunUntil = 0
	f.brokenUntil = 0
	f.act = nil
	f.iframeUntil = os.clock() + 2
	Combat.sync(f)
	local char = player.Character
	local st = states[player]
	if char and BATTLE then
		-- 배틀그라운드: 지금 맵에서 다른 사람과 가장 먼 자리, 잠깐 보호
		char:PivotTo(Battle.spawnCF(player))
		Battle.shield(f)
		f.chi = Config.BATTLE.chiStart
	elseif char then
		-- 지옥에서 쓰러졌으면 황천 나루에서, 천상계에서 쓰러졌으면 천궁에서 일어난다
		if st and (st :: any).diedInHell then
			char:PivotTo(CFrame.new(Config.HELL.zones[1].at + Vector3.new(0, 5, 70)))
		elseif st and (st :: any).diedInSky then
			char:PivotTo(CFrame.new(Config.SKY.islands[1].at + Vector3.new(0, 5, 30)))
		else
			-- 3.16.4판: 마지막으로 쉰 주막 앞에서 일어난다
			local p = profiles[player]
			local J = p and p.spawnAt and Config.JUMAK_BY_ID[p.spawnAt]
			char:PivotTo(J and Config.jumakSpawn(J) or CFrame.new(Config.SPAWN))
		end
	end
	if st then
		(st :: any).diedInSky = nil
	end
	Push:FireClient(player, "respawn")
end

local function addMastery(player: Player, p: Profile, amount: number)
	if p.style == "" then
		return
	end
	local m = Calc.mastery(p, p.style)
	if m.lv >= Config.MASTERY_MAX then
		return
	end
	m.xp += amount * Calc.perk(p, "mastery")
	local leveled = false
	while m.lv < Config.MASTERY_MAX and m.xp >= Config.masteryNeed(m.lv) do
		m.xp -= Config.masteryNeed(m.lv)
		m.lv += 1
		leveled = true
	end
	if leveled then
		local style = Config.STYLE_BY_ID[p.style]
		-- 이 숙련에 열리는 기술 (초 오의 X는 초월·환생·극 권법에 있다)
		local opened = {}
		for _, slot in ipairs({ "E", "R", "G", "X" }) do
			local sk = style and style.skills[slot]
			if Config.SKILL_UNLOCK[slot] == m.lv and sk then
				table.insert(opened, sk.name .. " (" .. slot .. ")")
			end
		end
		local unlocked = #opened > 0 and table.concat(opened, " · ") or nil
		local awaken = nil
		for tier, a in ipairs(Config.AWAKEN) do
			if a.lv == m.lv then
				awaken = tier
			end
		end
		Push:FireClient(player, "mastery", { style = p.style, lv = m.lv, unlocked = unlocked, awaken = awaken })
		refreshFighter(player)
		pushState(player)
	end
	states[player].dirty = true
end

------------------------------------------------------------------------
-- 강호 이야기 (차례로 이어지는 장)
------------------------------------------------------------------------

local function countKeys(t: { [any]: any }): number
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

-- 권법을 준다 (이야기·숨은 권법)
local function grantStyle(player: Player, id: string, banner: boolean?)
	local p = profiles[player]
	if not p or p.styles[id] then
		return
	end
	p.styles[id] = true
	Calc.mastery(p, id)
	if banner then
		Push:FireClient(player, "learned", { style = id, hidden = Config.STYLE_BY_ID[id].hidden == true })
	end
	local st = states[player]
	if st then
		st.dirty = true
	end
end

function Story.done(p: Profile, g: any, L: any?): boolean
	local LS = L or p
	local k = g.kind
	if k == "kill" or k == "train" or k == "trial" or k == "boss" or k == "hit" or k == "heavy" or k == "skill" then
		return LS.prog >= (g.n or 1)
	elseif k == "found" then
		return countKeys(p.found) >= g.n
	elseif k == "learn" then
		if g.id then
			return p.styles[g.id] == true
		end
		return countKeys(p.styles) >= g.n
	elseif k == "realm" then
		return Calc.realm(p) >= g.n
	elseif k == "fragment" then
		return countKeys(p.fragments) >= g.n
	-- 2.7.7판: 게임 전체를 이끄는 목표들
	elseif k == "sky" then
		return LS.prog >= 1
	elseif k == "manual" then
		return countKeys(p.manuals) >= (g.n or 1)
	elseif k == "tower" then
		return p.towerBest >= (g.n or 1)
	elseif k == "mastery" then
		return p.style ~= "" and Calc.mastery(p, p.style).lv >= (g.n or 1)
	-- 3.2.6판: 깨달음 (어느 권법이든 승급한 횟수)
	elseif k == "enlight" then
		local best = 0
		for _, v in pairs(p.gradeUp) do
			best = math.max(best, v)
		end
		return best >= (g.n or 1)
	elseif k == "maze" or k == "raid" then
		return (p.counts[k] or 0) >= (g.n or 1)
	elseif k == "rebirth" then
		return (p.rebirth or 0) >= (g.n or 1)
	-- 2.9판: 환생 특전 · 윤회의 시련
	elseif k == "perk" then
		return Calc.perkUsed(p) >= (g.n or 1)
	elseif k == "samsara" then
		return (p.samsara or 0) >= (g.n or 1)
	-- 3.49판: 보스 여럿 (예전에 쓰러뜨린 것도 친다) · 극 권법 수
	elseif k == "bosses" then
		local n = 0
		for _, id in ipairs(g.ids or {}) do
			if (p.bosses[id] or 0) > 0 then
				n += 1
			end
		end
		LS.prog = n
		return n >= #(g.ids or {})
	elseif k == "geuk" then
		local n = 0
		for id in pairs(p.styles) do
			local st = Config.STYLE_BY_ID[id]
			if st and st.geuk then
				n += 1
			end
		end
		LS.prog = n
		return n >= (g.n or 1)
	-- 3.102.27판: 그 등급 이상의 권법을 n개 익히기
	elseif k == "grade" then
		local want = Config.gradeIndex(g.grade or "전설")
		local n = 0
		for id in pairs(p.styles) do
			local st = Config.STYLE_BY_ID[id]
			if st and Config.gradeIndex(st.grade) >= want then
				n += 1
			end
		end
		LS.prog = n
		return n >= (g.n or 1)
	elseif k == "awaken" or k == "transcend" then
		local n = 0
		for id in pairs(p.styles) do
			local st = Config.STYLE_BY_ID[id]
			if st and ((k == "awaken" and st.awakenOf) or (k == "transcend" and st.transcend)) then
				n += 1
			end
		end
		return n >= (g.n or 1)
	end
	return false
end

-- 3.99.3판: 줄기 (ground 지상 · sky 천상 · hell 지옥). 지상은 p 의 칸, 나머지는 p.lines
local function lineState(p: Profile, line: string): (any, { any })
	if line == "ground" then
		return p, Config.Story
	end
	p.lines = p.lines or {}
	local L = p.lines[line]
	if not L then
		L = { story = 1, prog = 0, accepted = 0 }
		p.lines[line] = L
	end
	return L, Config.StoryLines[line]
end
Story.lineState = lineState
-- 천상 · 지옥 줄기는 그곳에 처음 발을 디딘 뒤에 열린다 (예전 기록으로 이미 지나온 줄기는 열려 있다)
local function lineOpen(p: Profile, line: string): boolean
	if line == "ground" then
		return true
	end
	local L = p.lines and p.lines[line]
	if L and (L.story > 1 or L.accepted > 0) then
		return true
	end
	return p.seen[line .. "_line"] == true
end
Story.lineOpen = lineOpen

local function giveReward(player: Player, p: Profile, ch: any)
	local r = ch.reward or {}
	p.coins += r.coins or 0
	p.scrolls += r.scrolls or 0
	for _, stat in ipairs(Config.Stats) do
		addStat(p, stat.id, r.stats or 0)
	end
	if (r.scrolls or 0) > 0 then
		toast(player, string.format("📜 심법 두루마리 +%d", r.scrolls))
	end
end

function Story.advance(player: Player, line: string?)
	if BATTLE then
		return -- 배틀그라운드에는 이야기가 없다
	end
	local ln = line or "ground"
	local p = profiles[player]
	if not p then
		return
	end
	local L, list = lineState(p, ln)
	local ch = list[L.story]
	if not ch or ch.goal.kind == "done" then
		return
	end
	giveReward(player, p, ch)
	L.story = math.min(#list, L.story + 1)
	L.prog = 0
	-- 3.99.3판: 이미 이룬 경지 장은 받지 않아도 바로 넘긴다 (사냥하다 보면 경지가 먼저 올라 '절정에 올라라' 가 이미 화경일 때 나왔다)
	local skipped = {}
	while ln == "ground" do
		local nx = list[L.story]
		if not nx or nx.goal.kind ~= "realm" or not Story.done(p, nx.goal, L) then
			break
		end
		giveReward(player, p, nx)
		table.insert(skipped, nx.title)
		L.story = math.min(#list, L.story + 1)
	end
	if #skipped > 0 then
		toast(player, string.format("📜 이미 이룬 장: %s", table.concat(skipped, " · ")))
	end
	-- 3.102.46판: 다음 장은 저절로 받는다 (창은 띄우지 않는다: 싸우는 중에 겹치지 않게). 목표 칸과 길잡이가 바로 다음 목표를 가리킨다
	-- (3.30판부터는 그 줄기의 사람에게 다시 가서 받아야 했다)
	local nxt = list[L.story]
	local r = ch.reward or {}
	local nextText = nil
	if nxt and nxt.goal.kind ~= "done" then
		L.accepted = L.story
		nextText = string.format("%d장 · %s (이어서 받았어요)", L.story, nxt.title)
	end
	Push:FireClient(player, "storyDone", { title = ch.title, coins = r.coins, stats = r.stats, line = ln, next = nextText })
	states[player].dirty = true
	refreshFighter(player)
	pushState(player)
	-- 다음 장의 목표를 이미 이뤘으면 (숙련 · 사부 찾기 ...) 곧바로 넘긴다 (한 박자 뒤에: 알림이 겹치지 않게)
	if nextText then
		task.delay(1.5, function()
			if player.Parent and profiles[player] then
				Story.check(player)
			end
		end)
	end
end

-- 무슨 일이 일어났다 (적을 쓰러뜨림, 수련, 시험 통과 ...): 받은 줄기마다 센다
function Story.event(player: Player, kind: string, id: string?, amount: number?, pos: Vector3?)
	if BATTLE then
		return -- 배틀그라운드에는 이야기가 없다
	end
	local p = profiles[player]
	if not p then
		return
	end
	for _, ln in ipairs(Config.STORY_LINE_ORDER) do
		if lineOpen(p, ln) then
			local L, list = lineState(p, ln)
			local ch = list[L.story]
			-- 아직 받지 않은 이야기는 세지 않는다
			if ch and L.accepted == L.story and ch.goal.kind ~= "done" then
				local g = ch.goal
				-- 3.102.48판: 땅이 정해진 처치 장은 그 땅 안에서 쓰러뜨린 것만 센다
				local inZone = not (g.zoneAt and pos) or Vector3.new(pos.X - g.zoneAt.X, 0, pos.Z - g.zoneAt.Z).Magnitude <= (g.zoneR or 600)
				if g.kind == kind and (g.id == nil or g.id == id) and inZone then
					L.prog += amount or 1
					Push:FireClient(player, "storyProg", { prog = L.prog, line = ln })
				end
				if Story.done(p, g, L) then
					Story.advance(player, ln)
				end
			end
		end
	end
end

-- 경지·권법 수처럼 저절로 이뤄지는 목표를 다시 본다
function Story.check(player: Player)
	Story.event(player, "check")
	-- 3.99.9판: 허무경 너머 ★ 가 늘었나
	local sp = profiles[player]
	if sp and not BATTLE then
		local sk = Calc.stars(sp)
		if sk > ((sp :: any).starBest or 0) then
			(sp :: any).starBest = sk
			states[player].dirty = true
			Push:FireAllClients("realm", { name = player.DisplayName, realm = Config.Realms[Config.realmCap(sp.rebirth or 0)].name .. " ★" .. sk })
			toast(player, string.format("⭐ %s 너머 별 %d · 피해 · 체력 +%d%%", Config.Realms[Config.realmCap(sp.rebirth or 0)].name, sk, math.floor(Config.STAR.dmg * sk * 100 + 0.5)))
			refreshFighter(player)
			pushState(player)
		end
	end
end

-- 3.27판 신 삼재권: 극 권법 셋을 얻은 몸으로 청운 장로를 찾으면 마지막 가르침(컷씬)을 받는다
local Sin = {}
function Sin.missing(p: Profile): { string }
	local out = {}
	for _, id in ipairs(Config.SIN_NEED) do
		if not p.styles[id] then
			local sd = Config.STYLE_BY_ID[id]
			table.insert(out, sd and sd.name or id)
		end
	end
	return out
end
-- 컷씬: 팔을 몸 둘레로 여섯 번 휘두르고 → 무릎을 들어 땅을 찍는다 (6.1초) → 땅이 깨진다. 찍는 순간 권법을 얻는다
Sin.STOMP = 6.1
Sin.TOTAL = 8.6
function Sin.rite(player: Player, forced: boolean?, onDone: (() -> ())?)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or f.dead or not f.root.Parent then
		return
	end
	local now = os.clock()
	if ((p :: any).sinBusy or 0) > now then
		return
	end
	if p.styles.sinsamjae and not forced then
		return
	end
	;(p :: any).sinBusy = now + Sin.TOTAL + 0.5
	f.iframeUntil = math.max(f.iframeUntil, now + Sin.TOTAL + 0.5)
	f.hum:MoveTo(f.root.Position)
	f.root.AssemblyLinearVelocity = Vector3.zero
	f.root.Anchored = true
	local sd = Config.STYLE_BY_ID.sinsamjae
	Push:FireAllClients("sinRite", { m = f.model, at = f.root.Position, name = player.DisplayName, stomp = Sin.STOMP, total = Sin.TOTAL, who = player })
	task.delay(Sin.STOMP, function()
		if profiles[player] == p and not p.styles.sinsamjae then
			p.styles.sinsamjae = true
			Calc.mastery(p, "sinsamjae")
			local st = states[player]
			if st then
				st.dirty = true
			end
		end
	end)
	task.delay(Sin.TOTAL, function()
		if f.root.Parent then
			f.root.Anchored = false
		end
		if profiles[player] == p and player.Parent then
			Push:FireClient(player, "learned", { style = "sinsamjae", hidden = true })
			pushState(player)
		end
		if onDone then
			onDone()
		end
	end)
	local _ = sd
end

-- 청운 장로와 이야기
function Story.talk(player: Player)
	if BATTLE then
		return -- 배틀그라운드에는 이야기가 없다
	end
	local p = profiles[player]
	if p and not p.styles.sinsamjae then
		local miss = Sin.missing(p)
		if #miss < #Config.SIN_NEED and not Config.Story[p.story] then
			local S = Config.SINROAD
			Push:FireClient(player, "dialog", { who = "청운 장로", title = "극 너머", text = string.format("극 하나쯤 이루었다고 우쭐하지 말게. 극 권법 셋 (극 일월 · 극 공백 · 극 광속)을 모두 이루고 환생을 %d번 거친 몸이면... 세상 북서쪽 맨 끝, 지옥 입구의 정반대 자리에 사람 모양 돌이 하나 서 있네. 그 앞에 💰 %s 은자를 바치면 길이 열린다더군. %s", S.rebirth, Config.formatNumber(S.cost), #miss > 0 and ("아직 " .. table.concat(miss, ", ") .. "이(가) 남았구먼.") or "자네는 이미 다 갖췄구먼.") })
			return
		end
	end
	if p then
		Story.talkLine(player, "ground")
	end
end

-- 3.99.3판: 줄기의 사람과 이야기 (지상 청운 장로 · 천상 천궁 선관 · 지옥 나루의 뱃사공)
function Story.talkLine(player: Player, ln: string)
	local p = profiles[player]
	if not p or not Config.StoryLines[ln] then
		return
	end
	local who = Config.STORY_LINE_INFO[ln].who
	local L, list = lineState(p, ln)
	-- 3.102.39판: 받은 장의 목표를 이미 이뤘으면 말을 거는 순간 넘긴다
	if L.accepted == L.story and list[L.story] and list[L.story].goal.kind ~= "talk" and list[L.story].goal.kind ~= "done" and Story.done(p, list[L.story].goal, L) then
		Story.advance(player, ln)
		L, list = lineState(p, ln)
	end
	local ch = list[L.story]
	if not ch then
		return
	end
	if ln ~= "ground" and not p.seen[ln .. "_line"] then
		p.seen[ln .. "_line"] = true
		states[player].dirty = true
	end
	if ch.goal.kind == "done" then
		Push:FireClient(player, "dialog", { who = who, title = ch.title, text = ch.text })
		return
	end
	-- 3.30판: 이야기는 선택해 받아야 한다 (받기 / 나중에). 받은 뒤에만 목표가 보이고 세어진다
	if L.accepted ~= L.story then
		Push:FireClient(player, "dialog", { who = Config.STORY_LINE_INFO[ln].icon .. " " .. who .. " · " .. tostring(L.story) .. "장", title = ch.title, text = ch.text, accept = true, line = ln })
	else
		Push:FireClient(player, "dialog", { who = who, title = ch.title, text = ch.text })
		-- 3.102.36판: 이미 받은 '말 걸기' 장 (새로 시작하면 1장 '강호의 문'이 받은 채로 시작한다) 은 말을 거는 순간 마친다.
		-- 3.30판에 받기를 만들며 이 처리가 빠져, 새 사람은 1장에서 영영 넘어가지 못했다
		if ch.goal.kind == "talk" then
			Story.advance(player, ln)
			-- 장로 앞이니 다음 장을 바로 내민다 (첫 말을 읽을 틈을 두고)
			task.delay(4, function()
				local p2 = profiles[player]
				if p2 and player.Parent then
					local L2, list2 = lineState(p2, ln)
					if L2.accepted ~= L2.story then
						Story.talkLine(player, ln)
					elseif list2[L2.story] and list2[L2.story].goal.kind ~= "done" then
						-- 3.102.46판: 다음 장은 이미 저절로 받았다. 장로 앞이니 그 장의 말만 들려준다
						local c2 = list2[L2.story]
						Push:FireClient(player, "dialog", { who = who .. " · " .. tostring(L2.story) .. "장", title = c2.title, text = c2.text })
					end
				end
			end)
			return
		end
	end
	pushState(player)
end

-- 이야기 받기: 이때부터 목표가 보이고 세어진다
function Story.accept(player: Player, line: string?)
	if BATTLE then
		return -- 배틀그라운드에는 이야기가 없다
	end
	local ln = (type(line) == "string" and Config.StoryLines[line]) and line or "ground"
	local p = profiles[player]
	if not p then
		return
	end
	local L, list = lineState(p, ln)
	if L.accepted == L.story then
		return
	end
	L.accepted = L.story
	states[player].dirty = true
	pushState(player)
	local ch = list[L.story]
	if ch and ch.goal.kind == "talk" then
		-- 듣는 것이 목표인 이야기는 받는 순간 마친 것 (다음 이야기는 다시 받아야 한다)
		Story.advance(player, ln)
		return
	end
	Story.check(player)
end

------------------------------------------------------------------------
-- 사부의 시험: 사부가 기운으로 빚은 분신과 겨룬다
------------------------------------------------------------------------
-- 관문과 수련 (아래에서 채운다: 위의 처치·쓰러짐에서도 부른다)
local Gate: any
local Rebirth: any
local Geuk: any = {}
local Train: any
local Tower: any
local Donate: any
local Maze: any = {}
local Raid: any = {}
-- 2.5판: 초월 권법의 조건 (원래 권법 숙련 20 · 각성 권법 숙련 20 · 천상 재료). stage = "challenge" (시련) / "learn" (배우기)
local function matList(need: { [string]: number }): string
	local out = {}
	for id, n in pairs(need) do
		local M = Config.SKY_MAT_BY_ID[id]
		table.insert(out, (M and (M.icon .. " " .. M.name) or id) .. " " .. n)
	end
	return table.concat(out, " · ")
end
-- 3.1판: 극 권법의 조건 (환생 횟수 + 원래 권법 숙련)
local function geukCheck(p: Profile, styleId: string): (boolean, string)
	local R = Config.GEUK_REQ[styleId]
	if not R then
		return true, ""
	end
	if (p.rebirth or 0) < R.rebirth then
		return false, string.format("세 번 환생한 몸이어야 해요 (지금 %d번)", p.rebirth or 0)
	end
	local base = Config.STYLE_BY_ID[R.base]
	if not p.styles[R.base] or Calc.mastery(p, R.base).lv < R.lv then
		return false, string.format("%s 숙련 %d이 필요해요 (지금 %d)", base and base.name or R.base, R.lv, p.styles[R.base] and Calc.mastery(p, R.base).lv or 0)
	end
	return true, ""
end
local function transcendCheck(p: Profile, styleId: string, stage: string): (boolean, string)
	local R = Config.TRANSCEND_REQ[styleId]
	if not R then
		return true, ""
	end
	local base = Config.STYLE_BY_ID[R.base]
	if not p.styles[R.base] or Calc.mastery(p, R.base).lv < R.lv then
		return false, string.format("%s 숙련 %d이 필요해요 (지금 %d)", base and base.name or R.base, R.lv, p.styles[R.base] and Calc.mastery(p, R.base).lv or 0)
	end
	if R.awakened == "any" then
		local okA = false
		for _, sd in ipairs(Config.Styles) do
			if sd.awakenOf and p.styles[sd.id] and Calc.mastery(p, sd.id).lv >= R.lv then
				okA = true
			end
		end
		if not okA then
			return false, string.format("각성 권법(진) 하나를 숙련 %d까지 올려야 해요", R.lv)
		end
	elseif R.awakened then
		local a = Config.STYLE_BY_ID[R.awakened]
		if not p.styles[R.awakened] or Calc.mastery(p, R.awakened).lv < R.lv then
			return false, string.format("%s 숙련 %d이 필요해요", a and a.name or R.awakened, R.lv)
		end
	end
	local need = stage == "learn" and R.learn or R.challenge
	for id, n in pairs(need) do
		if (p.mats[id] or 0) < n then
			local M = Config.SKY_MAT_BY_ID[id]
			return false, string.format("%s %s이(가) %d개 필요해요 (지금 %d) · %s", M.icon, M.name, n, p.mats[id] or 0, M.how)
		end
	end
	return true, ""
end
local function spendMats(p: Profile, need: { [string]: number })
	for id, n in pairs(need) do
		p.mats[id] = math.max(0, (p.mats[id] or 0) - n)
	end
end

-- 3.7판 사부의 부탁
MiniQuest.init({
	profiles = profiles,
	states = states,
	toast = toast,
	pushState = pushState,
	dialog = function(player: Player, d: any)
		Push:FireClient(player, "dialog", d)
	end,
	isDay = function(): boolean
		return Combat.isDay()
	end,
	rootOf = function(player: Player): BasePart?
		local f = Combat.fighterOfPlayer(player)
		return f and f.root or nil
	end,
	fx = function(player: Player, kind: string, at: Vector3)
		Push:FireClient(player, "skillfx", { kind = kind, at = at })
	end,
	-- 3.99.6판: 봉인 제단에서 숨은 보스를 깨운다 (깨운 사람마다 하나. 5분 안에 못 쓰러뜨리면 다시 잠든다)
	summon = function(player: Player, sid: string, step: any)
		local st = states[player] :: any
		if not st then
			return
		end
		st.mqBoss = st.mqBoss or {}
		local cur = st.mqBoss[sid]
		if cur and not cur.dead and cur.model and cur.model.Parent then
			toast(player, "👁 이미 깨어나 있다. 쓰러뜨려라")
			return
		end
		local ok, e = pcall(Npc.spawn, step.boss, true, step.at, "summon")
		if not ok or not e then
			warn("[권왕] 숨은 보스 깨우기 오류:", e)
			return
		end
		local ef = (e :: any).f
		ef.mqSummoner = player
		ef.model:SetAttribute("Label", "👁 " .. ef.name)
		Combat.sync(ef)
		st.mqBoss[sid] = ef
		Push:FireClient(player, "skillfx", { kind = "mqLight", at = step.at })
		Push:FireClient(player, "dialog", { who = "🔮 봉인 제단", title = "", text = string.format("조각이 제단에 스며들자 땅이 갈라진다. 잠들어 있던 것이 눈을 뜬다. · %s", ef.name) })
		task.delay(300, function()
			if not ef.dead and ef.model and ef.model.Parent then
				pcall(Npc.despawn, ef)
				if player.Parent then
					toast(player, "👁 깨어난 것이 다시 잠들었다. 제단에서 다시 깨울 수 있다")
				end
			end
		end)
	end,
})
local Trial = {}
local activeTrial: { [Player]: any } = {}
local activeGate: { [Player]: any } = {} -- 3.84판: 경지의 관문 (Gate) 이 쓴다. 귀환부가 먼저 보므로 여기서

local function trialDef(style: any, master: any): any
	local moves = {}
	local list = table.clone(style.combo)
	table.insert(list, style.heavy)
	for _, m in ipairs(list) do
		if m.hits and #m.hits > 0 then
			local shift = 0.35
			local hits = {}
			for _, h in ipairs(m.hits) do
				local c = table.clone(h)
				c.t = h.t + shift
				c.dmg = h.dmg * 1.4
				table.insert(hits, c)
			end
			table.insert(moves, { id = m.id .. "T", name = m.name, pose = m.pose, windup = m.hits[1].t + shift, dur = m.dur + shift, range = (m.hits[1].range or 5) + 1, lunge = m.lunge, hits = hits })
		end
	end
	return {
		name = master.name .. "의 분신", hp = 420, posture = 220, speed = 19, aggro = 90, keep = 4, scale = 1.15, elite = true, duel = true,
		shirt = style.color, pants = style.color:Lerp(Color3.new(0, 0, 0), 0.5), style = style.id, coins = 0, xp = 80, moves = moves,
	}
end

-- 시험에 나오는 상대 하나: 시험을 청한 사람과 비슷한 힘으로 맞춘다 (센 사람에게도 시험이 시험이도록)
local function trialFoe(player: Player, f: any, style: any, master: any, variant: string, at: Vector3, powerK: number, hpMul: number?, edit: ((any) -> ())?): any
	local key = "trial_" .. style.id .. "_" .. variant
	local def = trialDef(style, master)
	if edit then
		edit(def)
	end
	Config.Enemies[key] = def
	local e = Npc.spawn(key, false, at, "trial")
	if not e then
		return nil
	end
	local ef = e.f :: any
	ef.trialOwner = player
	ef.trialStyle = style.id
	local want = ((f :: any).power or 100) * powerK
	local k = want / math.max(1, ef.power or 100)
	if k > 1 then
		ef.maxHp = math.floor(ef.maxHp * k)
		ef.hp = ef.maxHp
		ef.dmgMult *= k
		ef.power = math.floor(want)
		ef.model:SetAttribute("Power", ef.power)
	end
	if hpMul then
		ef.maxHp = math.max(1, math.floor(ef.maxHp * hpMul))
		ef.hp = ef.maxHp
	end
	Combat.sync(ef)
	e.target = f
	ef.model:SetAttribute("Style", style.id)
	return ef
end

local function trialProgress(player: Player)
	local T = activeTrial[player]
	if not T or T.kind == "duel" then
		return
	end
	local K = Config.TRIAL_KINDS[T.kind]
	Push:FireClient(player, "trialProg", { title = K.icon .. " " .. K.title, goal = K.goal, done = T.count, need = T.need, left = math.max(0, T.deadline - os.clock()), kind = T.kind })
end

local function trialWin(player: Player)
	local T = activeTrial[player]
	if T then
		Trial.ended(player, true)
	end
end

-- 제자 연무: 둘 → 셋 → 수제자 하나
local function trialWave(player: Player, T: any)
	local f = Combat.fighterOfPlayer(player)
	if activeTrial[player] ~= T or not f or f.dead then
		return
	end
	T.wave += 1
	T.count = T.wave - 1
	local style, master = Config.STYLE_BY_ID[T.style], T.master
	local waves = { { n = 2, k = 0.6, hp = 0.7 }, { n = 3, k = 0.65, hp = 0.7 }, { n = 1, k = 0.95, hp = 2.2, chief = true } }
	if Config.trialEasy(T.style) then
		-- 3.17.6판 초반 권법: 제자 둘 → 수제자 (약하게)
		waves = { { n = 2, k = 0.45, hp = 0.55 }, { n = 1, k = 0.7, hp = 1.4, chief = true } }
	end
	local W = waves[T.wave]
	if not W then
		T.count = T.need
		trialWin(player)
		return
	end
	for i = 1, W.n do
		local a = (i / W.n) * math.pi * 2 + T.wave
		local at = T.at + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10)
		local ef = trialFoe(player, f, style, master, W.chief and "chief" or "disciple", at, W.k, W.hp, function(def)
			def.name = W.chief and (master.name .. "의 수제자") or (master.name .. "의 제자")
			def.scale = W.chief and 1.2 or 1.0
			def.pants = Color3.fromRGB(40, 36, 34)
		end)
		if ef then
			if Config.trialEasy(T.style) then
				ef.dmgMult *= Config.EASY_TRIAL.hit
			end
			table.insert(T.foes, ef)
		end
	end
	toast(player, W.chief and "👤 수제자가 나선다!" or string.format("👥 제자들이 몰려온다 (%d / %d)", T.wave, #waves))
	trialProgress(player)
end

function Trial.start(player: Player, styleId: string)
	local style = Config.STYLE_BY_ID[styleId]
	local f = Combat.fighterOfPlayer(player)
	-- 각성 시련은 사부 없이 어디서나: 각성한 내 그림자가 앞에 나타난다
	local master = Config.MASTERS[styleId]
	if not master and style and style.awakenOf and f then
		master = { name = "각성한 그림자", at = f.root.Position + Combat.look(f) * 12 }
	end
	if not style or not master or not f or f.dead then
		return
	end
	if activeTrial[player] then
		toast(player, "이미 시험 중이에요")
		return
	end
	if Tower.active(player) then
		toast(player, "천층탑 안에서는 시험을 청할 수 없어요")
		return
	end
	-- 2.5판: 초월의 시련은 숙련과 천상 재료가 있어야 청할 수 있다 (재료는 시련을 청할 때 바친다)
	local pz = profiles[player]
	local TR = Config.TRANSCEND_REQ[styleId]
	if pz and TR and not pz.styles[styleId] then
		local ok, msg = transcendCheck(pz, styleId, "challenge")
		if not ok then
			toast(player, "🔒 " .. msg)
			return
		end
		spendMats(pz, TR.challenge)
		toast(player, "🙏 재료를 바쳤어요: " .. matList(TR.challenge))
	end
	if pz and Config.GEUK_REQ[styleId] and not pz.styles[styleId] then
		local ok, msg = geukCheck(pz, styleId)
		if not ok then
			toast(player, "🔒 " .. msg)
			return
		end
	end
	local spawnAt = master.at + (f.root.Position - master.at).Unit * 6
	local kind, need = Config.trialNeed(styleId)
	if style.trialBoss or style.awakenOf then
		kind = "duel"
	end
	if kind ~= "duel" then
		-- 사부마다 다른 시험
		local K = Config.TRIAL_KINDS[kind]
		local T = { kind = kind, style = styleId, foes = {}, count = 0, need = need, wave = 0, master = master, at = spawnAt, deadline = os.clock() + (kind == "survive" and need or K.time * (style.trialHp and 1.5 or 1)) }
		activeTrial[player] = T
		-- 3.17.6판 초반 권법: 사부·제자가 약하고 덜 아프다
		local easy = Config.trialEasy(styleId)
		local EZ = Config.EASY_TRIAL
		local function immortalMaster(speed: number, dmgK: number): any
			if easy then
				dmgK *= EZ.hit
			end
			local ef = trialFoe(player, f, style, master, "master", spawnAt, style.secret and 1.0 or (easy and 0.85 * EZ.power or 0.85), nil, function(def)
				def.name = master.name
				def.speed = speed
				def.aggro = 140
			end)
			if ef then
				ef.trialImmortal = true
				ef.dmgMult *= dmgK
				table.insert(T.foes, ef)
			end
			return ef
		end
		if kind == "deflect" then
			local ef = immortalMaster(17, 0.55)
			if ef then
				ef.deflectCue = true
			end
		elseif kind == "survive" then
			immortalMaster(19, 0.8)
			for i = 1, 2 do
				local at = spawnAt + Vector3.new(i == 1 and -8 or 8, 0, 0)
				local ef = trialFoe(player, f, style, master, "disciple", at, easy and 0.6 * EZ.power or 0.6, 0.6, function(def)
					def.name = master.name .. "의 제자"
					def.pants = Color3.fromRGB(40, 36, 34)
				end)
				if ef then
					if easy then
						ef.dmgMult *= EZ.hit
					end
					table.insert(T.foes, ef)
				end
			end
		elseif kind == "disciples" then
			trialWave(player, T)
		end
		Push:FireClient(player, "dialog", { who = master.name, title = K.icon .. " " .. K.title, text = string.format(K.ask, need) })
		Push:FireClient(player, "trial", { m = T.foes[1] and T.foes[1].model, name = master.name, style = styleId, kind = kind, title = K.title })
		trialProgress(player)
		-- 시간이 다 되면: 버티기는 통과, 나머지는 실패
		task.delay(T.deadline - os.clock(), function()
			if activeTrial[player] == T then
				local pf = Combat.fighterOfPlayer(player)
				if kind == "survive" and pf and not pf.dead then
					T.count = T.need
					trialWin(player)
				else
					Trial.ended(player, false)
					toast(player, "⌛ 시험 시간이 다 됐어요. 다시 청하세요")
				end
			end
		end)
		if kind == "survive" then
			task.spawn(function()
				while activeTrial[player] == T do
					T.count = math.min(T.need, math.floor(T.need - (T.deadline - os.clock())))
					trialProgress(player)
					task.wait(1)
				end
			end)
		end
		return
	end
	-- 분신·그림자·권존과의 겨루기 (각성 시련, 일월 시련)
	local key = "trial_" .. styleId
	local e
	if style.trialBoss then
		-- 보스 시험 (권존): 사부 본인이 보스처럼 패턴을 쓰며 세 단계로 싸운다
		local def = trialDef(style, master)
		for k2, v in pairs(style.trialBoss) do
			def[k2] = v
		end
		def.name = master.name
		def.respawn = 99999
		Config.Bosses[key] = def
		e = Npc.spawn(key, true, spawnAt, "trial")
	else
		Config.Enemies[key] = trialDef(style, master)
		e = Npc.spawn(key, false, spawnAt, "trial")
	end
	if not e then
		return
	end
	local ef = e.f :: any
	ef.trialOwner = player
	ef.trialStyle = styleId
	-- 분신은 시험을 청한 사람과 비슷한 힘으로 (센 사람에게도 시험이 시험이도록)
	local want = ((f :: any).power or 100) * (style.secret and 1.15 or 0.85)
	local k = want / math.max(1, ef.power or 100)
	if k > 1 then
		ef.maxHp = math.floor(ef.maxHp * k)
		ef.hp = ef.maxHp
		ef.dmgMult *= k
		ef.power = math.floor(want)
		ef.model:SetAttribute("Power", ef.power)
		Combat.sync(ef)
	end
	-- 궁극의 권법 시험은 분신이 훨씬 질기다 (한두 번의 오의로 끝나지 않게)
	local hpMul = style.trialHp or (style.awakenOf and Config.AWAKEN_STYLE.trialHp)
	if hpMul then
		ef.maxHp = math.floor(ef.maxHp * hpMul)
		ef.hp = ef.maxHp
		Combat.sync(ef)
	end
	e.target = f
	ef.model:SetAttribute("Style", styleId)
	local T = { kind = "duel", style = styleId, foes = { ef }, count = 0, need = 1, wave = 0, master = master, at = spawnAt, deadline = os.clock() + (hpMul and 300 or 150) }
	activeTrial[player] = T
	if style.trialBoss and style.trialIntro then
		-- 그 밖의 보스 시련 (초월의 시련 등): 사부의 한마디만
		Push:FireClient(player, "dialog", { who = master.name, title = style.trialIntro.title, text = style.trialIntro.text })
	elseif style.trialBoss then
		-- 일월의 시련: 한낮에 시작해, 2단계에서 밤이 되고, 3단계에서 동이 튼다
		World.setClock(12)
		Push:FireClient(player, "dialog", { who = master.name, title = "일월의 시련", text = "분신 따위는 없다. 내가 직접 상대하마. 해가 지고 달이 뜨고 다시 해가 뜰 때까지 서 있다면 이 두 손을 넘겨주지." })
		task.spawn(function()
			local seen = 1
			while activeTrial[player] == T and not ef.dead do
				local ph = tonumber(ef.model:GetAttribute("BossPhase")) or 1
				if ph ~= seen then
					seen = ph
					World.setClock(ph == 2 and 0 or 5.6)
					toast(player, ph == 2 and "🌙 해가 졌다. 달의 시간이다" or "🌅 동이 튼다. 마지막 시간이다")
				end
				task.wait(0.3)
			end
		end)
	else
		Push:FireClient(player, "dialog", { who = "각성 시련", title = style.name, text = "네 권법을 그대로 쓰는 그림자가 앞을 막는다. 이 그림자를 넘으면 권법이 한 단계 올라선다." })
	end
	Push:FireClient(player, "trial", { m = ef.model, name = master.name, style = styleId, kind = "duel" })
	-- 너무 오래 끌면 사부가 거둔다
	task.delay(hpMul and 300 or 150, function()
		if activeTrial[player] == T then
			Trial.ended(player, false)
			toast(player, "⌛ 시험 시간이 다 됐어요. 다시 청하세요")
		end
	end)
end

-- 시험의 상대가 쓰러졌다
function Trial.killed(player: Player, foe: any)
	local T = activeTrial[player]
	if not T then
		return
	end
	if T.kind == "duel" then
		Trial.ended(player, true)
	elseif T.kind == "disciples" then
		for _, ef in ipairs(T.foes) do
			if not ef.dead then
				return
			end
		end
		task.delay(1.2, function()
			trialWave(player, T)
		end)
	end
end

-- 흘리기 시험의 셈
function Trial.onDeflect(tgt: any, att: any)
	local player = tgt.player
	local T = player and activeTrial[player]
	if T and T.kind == "deflect" and att.trialOwner == player then
		T.count += 1
		trialProgress(player)
		if T.count >= T.need then
			trialWin(player)
		end
	end
end

function Trial.ended(player: Player, won: boolean)
	local T = activeTrial[player]
	if not T then
		return
	end
	activeTrial[player] = nil
	-- 남은 상대를 거둔다
	for _, ef in ipairs(T.foes) do
		if not ef.dead then
			Npc.despawn(ef)
		end
	end
	Push:FireClient(player, "trialProg", nil)
	local p = profiles[player]
	if won and p then
		local id = T.style
		local style = Config.STYLE_BY_ID[id]
		if style.awakenOf then
			-- 각성 시련을 넘었다: 은자를 내고 진 권법을 바로 얻는다
			p.coins = math.max(0, p.coins - Config.AWAKEN_STYLE.coins)
			grantStyle(player, id, true)
			p.style = id
			refreshFighter(player)
			toast(player, string.format("🔥 각성! %s을(를) 얻었어요", style.name))
			states[player].dirty = true
			pushState(player)
			return
		end
		p.trials[id] = true
		local m = Config.MASTERS[id]
		Push:FireClient(player, "trialWin", { style = id, master = m and m.name or "" })
		toast(player, string.format("🥋 시험 통과! 이제 %s을(를) 배울 수 있어요 (사부 곁에서 T)", style.name))
		states[player].dirty = true
		Story.event(player, "trial")
		pushState(player)
	end
end

-- 3.99.58판 성능: 전투 연출 알림 (기술 연출 · 맞힘 · 동작 시작 등) 은 그 자리 근처의 사람에게만 보낸다.
--   예전엔 맵 어디서 적 하나가 주먹을 휘둘러도 서버의 모든 사람에게 갔다 (사람이 많을수록 통신이 무거워졌다)
--   자리를 알 수 없는 알림이나 목록에 없는 알림은 예전처럼 모두에게
local NEAR_KINDS = { skillfx = true, hit = true, act = true, afterimage = true, blink = true, pdodge = true, proj = true, chain = true, interrupt = true, poise = true, broken = true, star = true }
local NEAR_R = 450
local function posOfArg(v: any): Vector3?
	local tv = typeof(v)
	if tv == "Vector3" then
		return v
	elseif tv == "Instance" then
		if v:IsA("Model") then
			local r = v:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				return r.Position
			end
			local pp = v.PrimaryPart
			return pp and pp.Position or nil
		elseif v:IsA("BasePart") then
			return v.Position
		end
	elseif tv == "table" then
		for _, k in ipairs({ "at", "pos", "from" }) do
			if typeof(v[k]) == "Vector3" then
				return v[k]
			end
		end
		for _, k in ipairs({ "m", "a", "t" }) do
			if typeof(v[k]) == "Instance" then
				local q = posOfArg(v[k])
				if q then
					return q
				end
			end
		end
	end
	return nil
end
local PushNear: any = {
	FireClient = function(_self: any, player: Player, ...: any)
		Push:FireClient(player, ...)
	end,
	FireAllClients = function(_self: any, kind: any, ...: any)
		if not NEAR_KINDS[kind] then
			Push:FireAllClients(kind, ...)
			return
		end
		local at: Vector3? = nil
		for i = 1, select("#", ...) do
			at = posOfArg((select(i, ...)))
			if at then
				break
			end
		end
		if not at then
			Push:FireAllClients(kind, ...)
			return
		end
		for _, pl in ipairs(Players:GetPlayers()) do
			local ch = pl.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			-- 몸이 없거나 (막 들어온 사람) 가까운 사람에게만
			if not r or not r:IsA("BasePart") or (r.Position - at).Magnitude <= NEAR_R then
				Push:FireClient(pl, kind, ...)
			end
		end
	end,
}
Skills.init(PushNear)
Combat.init(PushNear, {
	onKill = function(f: any, by: any)
		if f.npc then
			Npc.onDeath(f)
			if f.towerOwner then
				Tower.killed(f.towerOwner, f)
			end
			if f.mazeOwner then
				Maze.killed(f.mazeOwner, f)
			end
			if f.raid then
				Raid.killed(f)
			end
			-- 3.100 · 3.101판 거신 · 떨어진 신: 깨운 사람이 보상을 받는다 (다른 사람이 막타를 쳐도 · 3.102.2판 고침: 전에는 보상이 없고 6분 동안 다시 못 깨웠다)
			if f.slayerOwner then
				local SK = (_G :: any).KwonSlayer
				if SK then
					SK.killed(f.slayerOwner, f)
				end
			end
			if f.titanOwner then
				local TK = (_G :: any).KwonTitan
				if TK then
					TK.killed(f.titanOwner, f)
				end
			end
			local killer = by and by.player
			local p = killer and profiles[killer]
			if killer and p then
				local isBoss = f.model:GetAttribute("Boss") == true
				-- 이야기·시험
				if f.trialOwner == killer then
					Trial.killed(killer, f)
				end
				if f.gateOwner == killer then
					Gate.ended(killer, true)
				end
				-- 천층탑의 보스는 이야기·권법·보스 기록에 들지 않는다
				local isBossKill = f.model:GetAttribute("Boss") == true and not f.towerOwner
				if isBossKill then
					for id, def in pairs(Config.Bosses) do
						if def == f.npc then
							Story.event(killer, "boss", id)
							-- 혈마를 꺾으면 그 손이 넘어온다
							if id == "hyeolma" then
								grantStyle(killer, "hyeolma", true)
							elseif id == "cheonma" then
								-- 천마를 꺾은 자가 하늘을 삼킨 힘을 거꾸로 쥔다
								grantStyle(killer, "pacheon", true)
							end
						end
					end
				elseif f.typeId then
					Story.event(killer, "kill", f.typeId, nil, f.root and f.root.Position or nil)
				end
				-- 3.99.56판 업경의 업
				if f.karmaOwner == killer then
					local KK = (_G :: any).KwonKarma
					if KK then
						KK.killed(killer, f)
					end
				end
				-- 심마를 이긴 주인: 모든 능력치가 크게 오른다
				if f.simmaOwner == killer then
					-- (1.5판: 심마도 싸움이라 적을 쓰러뜨린 만큼 크게. 내 전투력의 적 세 마리 몫)
					local gain = math.floor(math.max(Config.Training.simma.reward, shareGain(killer) * 3 / 4) * PassMult.train(killer) * gainMult(p))
					for _, st in ipairs(Config.Stats) do
						addStat(p, st.id, gain)
					end
					Push:FireClient(killer, "simmaWin", { gain = gain })
					refreshFighter(killer)
					Story.check(killer)
				end
				-- 3.37판 게임패스: 행운의 부적 (두루마리·천상 재료·천정) · VIP (은자 +25%, 숙련 두 배)
				local PS = Config.PASS
				local lucky = Premium.owns(killer, "luck")
				local vip = Premium.owns(killer, "vip")
				local fortune = ((states[killer] :: any).shopCoinUntil or 0) > os.clock() and Config.SHOP_BUFF.coin or 1
				local coins = math.floor(f.npc.coins * (f.rewardMult or 1) * ((f :: any).coinTune or 1) * ((f :: any).areaCoin or 1) * fortune * Calc.perk(p, "coin") * (Premium.owns(killer, "coin2x") and 2 or 1) * (vip and PS.vipCoins or 1))
				local xp = math.floor(f.npc.xp * (f.rewardMult or 1) * ((isBoss and Config.BOSS_XP[(f :: any).typeId or ""]) or 1) * ((f :: any).xpTune or 1))
				p.coins += coins
				-- 천상계의 적은 천정을 떨어뜨린다
				local gems = 0
				if f.root.Position.Y > Config.SKY.y - 300 then
					local G = Config.SKY_GEMS
					gems = f.meteor and G.meteor or (isBoss and Config.skyBossGems((f :: any).typeId) or (f.npc.elite and G.elite or G.enemy))
					if lucky then
						gems = math.floor(gems * PS.luckGems)
					end
					if Premium.owns(killer, "gems2x") then
						gems *= 2
					end
					p.skyGems += gems
					-- 2.5판: 천상 재료 (초월 권법). 섬마다·밤에만·보스만, 얻는 길이 다르다
					local got = {}
					local isl = Config.skyIslandAt(f.root.Position)
					for _, M in ipairs(Config.SKY_MATS) do
						local n = 0
						if M.island then
							if isl and isl.id == M.island then
								n = isBoss and M.boss or (math.random() < M.chance * (lucky and PS.luckMat or 1) and 1 or 0)
							end
						elseif M.night then
							if not Combat.isDay() then
								n = isBoss and M.boss or (math.random() < M.chance * (lucky and PS.luckMat or 1) and 1 or 0)
							end
						elseif M.bossOnly and isBoss then
							n = (M.bossBonus and M.bossBonus[(f :: any).typeId]) or M.bossOnly
						end
						-- 2.7.7판: 한 번에 떨어지는 재료는 많아야 둘 (보스도)
						n = math.min(n, Config.MAT_DROP_MAX)
						if n > 0 then
							p.mats[M.id] = (p.mats[M.id] or 0) + n
							table.insert(got, M.icon .. " " .. M.name .. " +" .. n)
						end
					end
					if #got > 0 then
						toast(killer, table.concat(got, " · "))
					end
				end
				p.kills += 1
				-- 3.41.1판 비급 조각: 정예 졸병도 가끔 (천층탑 · 시험 · 관문 · 심마 · 레이드는 빼고)
				if not isBossKill and f.npc.elite and not f.towerOwner and not f.trialOwner and not f.gateOwner and not f.simmaOwner and not f.raid and math.random() < Config.ENH.drop.elite then
					p.shards = (p.shards or 0) + 1
					toast(killer, "🧩 비급 조각 +1 (게임패스 권법 강화 재료)")
				end
				MiniQuest.onKill(killer, (f :: any).typeId)
				if isBossKill then
					for id, def in pairs(Config.Bosses) do
						if def == f.npc then
							p.bosses[id] = (p.bosses[id] or 0) + 1
							MiniQuest.onBoss(killer, id)
							-- 3.99.6판: 숨은 보스는 깨운 사람도 친다 (다른 사람이 마지막 한 대를 쳤어도)
							local sm = (f :: any).mqSummoner
							if sm and sm ~= killer and sm.Parent and profiles[sm] then
								MiniQuest.onBoss(sm, id)
							end
						end
					end
					-- 보스는 가끔 심법 두루마리를 떨어뜨린다
					if math.random() < (lucky and PS.luckScroll or PS.scrollBase) then
						p.scrolls += 1
						toast(killer, "📜 심법 두루마리를 얻었어요!")
					end
					-- 3.99.31판 찢어진 비급 한 장 (아직 없는 장만, 해독한 비급은 더 안 떨어진다)
					do
						local tid = (f :: any).typeId
						for _, M in ipairs(Config.MANUSCRIPTS) do
							if table.find(M.bosses, tid) and not p.styles[M.style] and math.random() < M.chance then
								p.pages = p.pages or {}
								local have = (p.pages :: any)[M.id] or 0
								local missing = {}
								for i = 1, M.pages do
									if bit32.band(have, bit32.lshift(1, i - 1)) == 0 then
										table.insert(missing, i)
									end
								end
								if #missing > 0 then
									local pick = missing[math.random(#missing)]
									have = bit32.bor(have, bit32.lshift(1, pick - 1));
									(p.pages :: any)[M.id] = have
									local n = 0
									for i = 1, M.pages do
										if bit32.band(have, bit32.lshift(1, i - 1)) ~= 0 then
											n += 1
										end
									end
									toast(killer, string.format("📜 찢어진 비급 「%s」 한 장 (%d/%d)%s", M.name, n, M.pages, n >= M.pages and " · 다 모았다! 권법 창의 📜 비급에서 해독" or ""))
								end
							end
						end
					end
					-- 3.41판 비급 조각 (게임패스 권법 강화 재료): 지옥 > 후반 > 보통 보스
					do
						local D = Config.ENH.drop
						local inHell = Config.inHell(f.root.Position)
						local chance = inHell and D.hell or (((f.npc :: any).late) and D.late or D.boss)
						if math.random() < chance then
							local n = 1 + ((inHell and math.random() < D.extra) and 1 or 0)
							p.shards = (p.shards or 0) + n
							toast(killer, string.format("🧩 비급 조각 +%d (게임패스 권법 강화 재료)", n))
						end
					end
				end
				-- 3.20판 도감 (보스 수를 센 뒤에)
				Dex.onKill(killer, p, (f :: any).typeId, isBossKill)
				-- 3.99.76판: 처치 숙련은 경험치가 클수록 덜 늘게 (후반 적의 경험치가 수만이라 한 마리에 숙련이 몇 단계씩 올랐다)
				addMastery(killer, p, math.min(xp, 20 + 2 * math.sqrt(math.max(0, xp))) * (vip and PS.vipMastery or 1))
				-- 1.5판: 쓰러뜨린 적의 전투력만큼 능력치가 오른다 (네 능력치에 고루). 시험·관문·심마의 상대는 빼고
				local statGain = 0
				-- 2.7.6판: 천층탑의 적도 능력치를 준다 (시련 표시가 붙어 있어 지금까지 하나도 오르지 않았다. 몫은 KILL_GAIN.tower)
				if (not f.trialOwner or f.towerOwner) and not f.gateOwner and not f.simmaOwner and not f.raid and not (f.npc :: any).dummy then
					local KG = Config.KILL_GAIN
					-- 2.0판: 얻는 양은 쓰러뜨린 적의 전투력으로만 정해진다
					-- 2.7.4판: 나보다 훨씬 센 적은 처치 몫이 가파르게 늘어 (전투력 1.5배에 능력치 3.4배) 몇 마리면 경지가 올랐다. 내 수준 적의 OVER_CAP배까지만
					local kgBase = math.min(Config.killGain((f :: any).basePower or f.power or 100), shareGain(killer) * KG.overCap)
					local g = kgBase * (isBoss and KG.boss or (f.npc.elite and KG.elite or 1)) * (f.towerOwner and KG.tower or 1) * gainMult(p)
					-- 2.7.2판: 후반 보스는 전투력이 표 끝을 넘어 한 마리에 수억씩 올랐다. 그 땅 졸병 LATE_BOSS_KILLS마리 몫까지만
					-- 3.99판: 모든 보스로 넓힌다 (절정 ~ 현경 무렵엔 흑호 · 혈랑을 돌아가며 잡는 게 졸병보다 능력치가 2 ~ 3배 빨랐다).
					-- 보스 한 마리 = 그 땅 졸병 BOSS_STAT_MOBS 마리 몫까지 (후반 보스는 LATE_BOSS_KILLS). 보스는 은자 · 두루마리, 능력치는 졸병
					if isBoss and not f.towerOwner then
						local rp = ReplicatedStorage:FindFirstChild("KwonRegionPower")
						local key = (f :: any).regionKey
						local rec = rp and key and rp:GetAttribute(key)
						local base = type(rec) == "number" and rec / 1.15 or ((f :: any).basePower or f.power or 100) / 10
						local mobs = (f.npc :: any).late and Config.LATE_BOSS_KILLS or Config.BOSS_STAT_MOBS
						g = math.min(g, Config.killGain(base) * mobs * gainMult(p))
					end
					-- 게임패스 두 배·세 배 처치 · 권왕의 증표 (보스 상한을 맞춘 뒤에 곱한다)
					g *= PassMult.kill(killer) * Config.KILL_STAT_MULT * Config.lateKill((Calc.realm(p)))
					local each = math.max(1, math.floor(g / #Config.Stats))
					statGain = 0
					for _, sd in ipairs(Config.Stats) do
						statGain += addStat(p, sd.id, each)
					end
					refreshFighter(killer)
					Story.check(killer)
				end
				states[killer].dirty = true
				Push:FireClient(killer, "reward", { coins = coins, xp = xp, name = f.name, boss = isBoss, gems = gems, stats = statGain })
				updateTag(killer)
				pushState(killer)
			end
		elseif f.player then
			local player = f.player
			Trial.ended(player, false)
			Gate.ended(player, false)
			Tower.ended(player, "dead")
			Maze.ended(player, "dead")
			if states[player] then
				(states[player] :: any).diedInSky = f.root.Position.Y > Config.SKY.y - 300
				;(states[player] :: any).diedInHell = Config.inHell(f.root.Position)
			end
			-- 쓰러지면 보스 체력 막대를 걷는다 (다시 맞붙으면 다시 뜬다)
			Npc.forget(player)
			-- 3.3판 배틀그라운드: 점수를 세고 잠시 뒤 지금 맵에서 일어난다 (메인 월드에는 사람끼리 싸움이 없다)
			if BATTLE then
				Battle.onDeath(player, by and by.player or nil)
				return
			end
			-- 3.4.1판 들판 PvP: 사람에게 쓰러져야만 PvP를 끌 수 있게 된다
			local killer = by and by.player
			if killer and killer ~= player then
				toast(killer, "⚔ " .. player.DisplayName .. "을(를) 쓰러뜨렸다")
				toast(player, "⚔ " .. killer.DisplayName .. "에게 쓰러졌다")
				local dp = profiles[player]
				if dp and not dp.pvpUnlocked then
					dp.pvpUnlocked = true
					states[player].dirty = true
					Push:FireClient(player, "dialog", { who = "⚔ 들판 PvP", title = "PvP를 끌 수 있게 됐다",
						text = "마을과 사당 같은 안전한 곳 밖에서는 사람끼리도 싸운다. 사람에게 한 번 쓰러졌으니 이제 원하면 PvP를 끌 수 있다. (메뉴의 ⚔ PvP 단추)" })
					pushState(player)
				end
			end
			local winner = nil -- 3.2판까지 비무대 승리 (이제 메인 월드에서는 없다)
			if winner and profiles[winner] then
				local wp = profiles[winner]
				wp.pvpWins += 1
				states[winner].dirty = true
				Push:FireAllClients("duel", { winner = winner.DisplayName, loser = player.DisplayName, ring = Combat.onRing(f.root.Position) })
				-- 비무 백 승: 무쌍신권
				local PS = Config.PVP_STYLE
				if wp.pvpWins >= PS.wins and not wp.styles[PS.style] then
					grantStyle(winner, PS.style, false)
					local wf = Combat.fighterOfPlayer(winner)
					cutscene(winner, "pvp100", { m = wf and wf.model })
					toast(winner, "⚔ 비무 " .. PS.wins .. "승! " .. Config.STYLE_BY_ID[PS.style].name .. "을(를) 얻었어요")
					Push:FireAllClients("realm", { name = winner.DisplayName, realm = Config.STYLE_BY_ID[PS.style].name })
				end
				pushState(winner)
			end
			task.delay(Config.RESPAWN_TIME, function()
				if player.Parent then
					respawnPlayer(player)
				end
			end)
		end
	end,
	onHit = function(att: any, _tgt: any, dmg: number, opt: any)
		DmgCh.onHit(att, _tgt, dmg)
		if _tgt.raid and att.player then
			Raid.onHit(att.player, _tgt, dmg)
		end
		Geuk.onHit(att, _tgt, opt)
		-- 3.9판 튜토리얼: 때리기 · 강타 · 기술
		if att.player and not opt.chain then
			local mv = opt.move
			local mid = mv and type(mv.id) == "string" and mv.id or ""
			local tail = string.sub(mid, -1)
			if not opt.isSkill then
				Story.event(att.player, "hit")
			end
			if tail == "H" and not opt.isSkill then
				Story.event(att.player, "heavy")
			end
		end
		if att.player and not opt.chain then
			local p = profiles[att.player]
			if p then
				-- 3.99.76판: 맞힘 숙련은 피해 크기가 아니라 상대 체력의 몇 할을 깎았는지로 (후반엔 피해가 수억이라 한 대에 숙련이 몇 단계씩 올랐다)
				addMastery(att.player, p, 1 + math.min(4, dmg / math.max(1, _tgt.maxHp or 1) * 20))
			end
		end
	end,
	onDeflect = function(tgt: any, att: any)
		Trial.onDeflect(tgt, att)
		DmgCh.onParry(tgt, att)
		if tgt.player then
			local p = profiles[tgt.player]
			if p then
				addMastery(tgt.player, p, 3)
			end
		end
	end,
})

------------------------------------------------------------------------
-- 맵과 적
------------------------------------------------------------------------
-- 맵을 먼저 짓고 요청·사부·적은 아래에서 차례로 (적 만들기가 늦거나 틀려도 나머지는 돈다)
pcall(World.setupLighting)
local okWorld, builtWorld = pcall(BATTLE and Battle.build or World.build)
if not okWorld then
	warn("[권왕] 맵 만들기 오류:", builtWorld)
end
local W: any = okWorld and builtWorld or { train = {}, rings = {} }
Npc.init(PushNear)

task.spawn(function()
	local dt = 0.05
	while true do
		task.wait(dt)
		local ok, err = pcall(Combat.tick, dt)
		if not ok then
			warn("[권왕] 싸움 틱 오류:", err)
		end
	end
end)

------------------------------------------------------------------------
-- 기술 쓰기 (화면이 먼저 움직이고 알려 준다)
------------------------------------------------------------------------
local Actions = {}

local function nearestHostile(f: any, range: number): any?
	local best, bestD = nil, range
	for _, other in pairs(Combat.fighters) do
		if Combat.hostile(f, other) then
			local d = (other.root.Position - f.root.Position).Magnitude
			if d < bestD then
				best, bestD = other, d
			end
		end
	end
	return best
end

-- 완전 각성: 그림자 메아리가 같은 기술을 한 번 더 (절반 위력)
local function echoAct(f: any, move: any, slot: any, speed: number, dmgScale: number)
	local A = Config.AWAKEN[2]
	task.delay(A.echoDelay, function()
		if f.dead or not f.model.Parent then
			return
		end
		Push:FireAllClients("echo", { m = f.model, style = f.style, slot = slot, pose = move.pose, dur = move.dur / speed })
		for _, h in ipairs(move.hits or {}) do
			task.delay(h.t / speed, function()
				if f.dead then
					return
				end
				local eh = table.clone(h)
				eh.dmg *= A.echo * dmgScale
				eh.posture *= A.echo
				for _, victim in ipairs(Combat.query(f, eh)) do
					Combat.applyHit(f, victim, eh, { move = move, isSkill = true, chain = true })
				end
			end)
		end
		if move.proj then
			task.delay(move.dur / speed * 0.42, function()
				if not f.dead then
					Combat.fire(f, move.proj, 0.6, { move = move, isSkill = true })
				end
			end)
		end
	end)
end

function Actions.act(player: Player, slotArg: any, seqArg: any, chargeArg: any, perfectArg: any)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or p.style == "" then
		return
	end
	Combat.dismount(f)
	local style = Config.STYLE_BY_ID[p.style]
	local slot: any = slotArg
	if type(slot) == "number" then
		slot = math.floor(slot)
		if slot < 1 or slot > #style.combo then
			return
		end
	elseif slot ~= "H" and slot ~= "E" and slot ~= "R" and slot ~= "G" and slot ~= "X" and slot ~= "F" and not Config.ACTION_MOVES[slot] then
		return
	end
	local seq = math.floor(tonumber(seqArg) or 0)
	-- 3.1판: 극 권법의 황혼 (일월극변) 동안이면 기술이 바뀐다
	local twilight = (((f :: any).twilightUntil or 0) > os.clock()) and style.twilight ~= nil
	local awk = p.style ~= "" and Calc.mastery(p, p.style).lv >= Config.AWAKEN[1].lv
	local move = Config.move(p.style, slot, twilight, awk)
	if not move then
		return
	end
	local t = os.clock()
	if f.dead or Combat.stunned(f) then
		return
	end
	-- 몸놀림 기술은 그 순간에만: 대시 직후, 공중, 흘리기 직후
	local fa = f :: any
	if slot == "D" and t - (f.dashAt or 0) > Config.ACTION_WINDOW.D + 0.15 then
		return
	elseif slot == "A" then
		if not f.hum or f.hum.FloorMaterial ~= Enum.Material.Air or t - (fa.airAtkAt or 0) < 0.8 then
			return
		end
		fa.airAtkAt = t
	elseif slot == "C" then
		if t - (fa.deflectAt or 0) > Config.ACTION_WINDOW.C + 0.15 then
			return
		end
		fa.deflectAt = 0
	elseif slot == "J" then
		-- 공중 연격: 공중에서, 1.5초 안에 세 번까지
		if not f.hum or f.hum.FloorMaterial ~= Enum.Material.Air then
			return
		end
		if t - (fa.airJAt or 0) > 1.5 then
			fa.airJCount = 0
		end
		if (fa.airJCount or 0) >= 3 then
			return
		end
		fa.airJCount = (fa.airJCount or 0) + 1
		fa.airJAt = t
	end
	-- 각성 단계 (숙련 6 / 10)
	local tier = Config.awakenTier(Calc.mastery(p, p.style).lv)
	if slot == "F" and (tier < 1 or fa.lastSlot ~= #style.combo or t - (fa.lastSlotAt or 0) > 1.6) then
		return
	end
	-- 앞 기술이 거의 끝났을 때만 다음 기술 (연타는 70%부터 이어진다)
	local act = f.act
	-- 3.99.11판: 기술 (E · R · 강타 · 오의) 은 연타 동작을 SKILL_CANCEL 만큼 지나면 끊고 나간다 (예전엔 85%까지 기다렸다).
	-- 화면과 서버의 시계 차이 (인터넷 지연) 만큼 ACT_SLACK 일찍 와도 받아 준다 (예전엔 조용히 버려져 헛손질처럼 보였다)
	if act and slot ~= "C" then
		local fromCombo = type(act.slot) == "number" or act.slot == "F"
		local ratio = type(slot) == "number" and 0.7 or (fromCombo and Config.SKILL_CANCEL or 0.85)
		if t < act.start + act.dur * ratio - Config.ACT_SLACK then
			return
		end
	end
	-- 강타(Z)는 연달아 못 쓴다 (정권 지르기 무한 연타 막기)
	if slot == "H" then
		if t < (f.cds.H or 0) - 0.1 and TEST_INF[player] ~= true then
			return
		end
		f.cds.H = t + Config.HEAVY_CD
	end
	if slot == "G" or slot == "X" then
		local run = Tower.active(player)
		if run and run.nm and run.curse and run.curse.noUlt then
			toast(player, "🤐 침묵의 저주: 이번 주 악몽의 탑에서는 오의를 쓸 수 없어요")
			return
		end
	end
	if slot == "E" or slot == "R" or slot == "G" or slot == "X" then
		if not Calc.unlocked(p, slot) then
			toast(player, string.format("🔒 %s: 숙련도 %d에 열려요", move.name, Config.SKILL_UNLOCK[slot]))
			return
		end
		-- 테스트: 내공 무한·쿨 없음이 켜져 있으면 둘 다 건너뛴다
		local inf = TEST_INF[player] == true
		if t < (f.cds[slot] or 0) and not inf then
			return
		end
		local cost = inf and 0 or (move.chi or 0)
		if f.chi < cost then
			toast(player, string.format("내공이 부족해요 (🌀 %d 필요)", cost))
			return
		end
		f.chi -= cost
		f.cds[slot] = inf and 0 or t + (move.cd or 0) * (tier > 0 and Config.AWAKEN[tier].cd or 1) * (style.cdMult or 1) * (1 - ((f :: any).mCd or 0))
	end
	local speed = Config.actSpeed(style, p.gradeUp[p.style], (f.buffs.frenzy or 0) > t)
	local charge = 0
	if slot == "H" and style.charge then
		charge = math.clamp(tonumber(chargeArg) or 0, 0, style.charge)
	end
	local bloom = false
	local dmgScale = 1
	if slot == "H" then
		if (style.id == "maehwa" or style.petals) and f.stacks.petal >= (style.petalMax or 20) then
			bloom = true
			f.stacks.petal = 0
		elseif style.id == "taeheo" and f.stacks.flow > 0 then
			dmgScale = 1 + (move.stackDmg or 0.5) * f.stacks.flow
			f.stacks.flow = 0
		end
	end
	-- 무영 그림자 걸음: 가장 가까운 적의 등 뒤로
	local teleported = false
	if move.teleport then
		local tgt = nearestHostile(f, move.teleport)
		if not tgt then
			toast(player, "가까이에 상대가 없어요")
			f.chi += move.chi or 0
			f.cds[slot] = 0
			return
		end
		local behind = tgt.root.Position - Combat.look(tgt) * 3.5
		local char = player.Character
		if char then
			char:PivotTo(CFrame.lookAt(behind + Vector3.new(0, 0.5, 0), Vector3.new(tgt.root.Position.X, behind.Y + 0.5, tgt.root.Position.Z)))
		end
		teleported = true
		Push:FireAllClients("blink", f.model, behind)
	end
	-- 박자: 앞 연타가 끝나 갈 즈음 정확히 이었는가 (화면이 알려 준 것을 서버가 넉넉히 다시 본다)
	local perfect = false
	local prev = fa.lastAct
	if perfectArg == true and (type(slot) == "number" and slot > 1 or slot == "F") and prev then
		local frac = (t - prev.start) / math.max(0.05, prev.dur)
		perfect = frac >= 0.45 and frac <= 1.0 + 0.45 / math.max(0.05, prev.dur)
	end
	if type(slot) == "number" or slot == "F" then
		if perfect then
			fa.perfectChain = (fa.perfectChain or 0) + 1
			fa.sloppy = math.max(0, (fa.sloppy or 0) - 2)
			dmgScale *= Config.RHYTHM.bonus * (fa.perfectChain >= Config.RHYTHM.chain and Config.RHYTHM.chainBonus or 1)
		else
			if slot ~= 1 then
				fa.perfectChain = 0
			end
			fa.sloppy = math.min(6, (fa.sloppy or 0) + 1)
		end
	end
	-- 각성: 기술이 세진다 (완전 각성이면 연타까지 모두)
	if tier >= 2 or (tier == 1 and type(slot) == "string") then
		dmgScale *= Config.AWAKEN[tier].dmg
	end
	-- 황혼: 연타·강타·마무리도 세진다
	if twilight and (type(slot) == "number" or slot == "H" or slot == "F") then
		dmgScale *= style.twilight.dmg or 1
	end
	local first = move.hits and move.hits[1]
	local newAct = Combat.begin(f, move, slot, seq, { speed = speed, charge = charge, bloom = bloom, align = first and first.t / speed or nil })
	;(newAct :: any).dmgScale = dmgScale
	;(newAct :: any).perfect = perfect
	fa.lastSlot = slot
	fa.lastSlotAt = t
	fa.lastAct = newAct
	if tier >= 2 and (slot == "E" or slot == "R" or slot == "H" or slot == "F" or slot == "G") then
		echoAct(f, move, slot, speed, dmgScale)
	end
	;(newAct :: any).teleport = teleported
	-- 3.9판 튜토리얼: 기술을 썼다
	if slot == "E" or slot == "R" or slot == "G" or slot == "X" then
		Story.event(player, "skill")
	end
	-- 권법마다 다른 기술 장치
	if move.mech then
		Skills.run(f, move, { scale = dmgScale, speed = speed })
	end
	if move.buff then
		f.buffs[move.buff.kind] = t + move.buff.dur
		f.model:SetAttribute("Buff", move.buff.kind)
		task.delay(move.buff.dur, function()
			if f.model:GetAttribute("Buff") == move.buff.kind and os.clock() >= (f.buffs[move.buff.kind] or 0) then
				f.model:SetAttribute("Buff", nil)
			end
		end)
	end
	if move.counter then
		f.counterUntil = t + move.counter
		;(f :: any).counterMove = move
		-- 3.19판 역천반격: 아무도 치지 않으면 자세가 풀릴 때 역류만 터진다
		local fb = move.counterHit and move.counterHit.fallback
		if fb then
			local token = f.counterUntil
			task.delay(move.counter, function()
				if f.counterUntil == token and not f.dead and f.model.Parent then
					f.counterUntil = 0
					;(f :: any).counterMove = nil
					local at = f.root.Position
					local r = move.counterHit.burstRadius or 14
					Push:FireAllClients("skillfx", { kind = "counterBurst", at = at, radius = r, style = style.id })
					for _, o in pairs(Combat.fighters) do
						if Combat.hostile(f, o) and not o.dead and (o.root.Position - at).Magnitude <= r then
							Combat.applyHit(f, o, fb, { move = move, isSkill = true, chain = true })
						end
					end
				end
			end)
		end
	end
	-- 장풍: 손을 내뻗는 순간 서버가 날린다
	if move.proj then
		local scale = 1
		if charge > 0 and move.chargeMult then
			scale = 1 + (move.chargeMult - 1) * charge / style.charge
		end
		task.delay(move.dur / speed * 0.42, function()
			if f.act == newAct and not f.dead then
				f.lastSwingAt = os.clock()
				Combat.fire(f, move.proj, scale, { move = move, isSkill = type(slot) == "string" and slot ~= "H" })
			end
		end)
	end
	Combat.sync(f)
end

-- 화면이 알려 준 맞힘
function Actions.hit(player: Player, seqArg: any, idxArg: any, targets: any)
	local f = Combat.fighterOfPlayer(player)
	if not f or f.dead then
		return
	end
	local act = f.act
	local seq = math.floor(tonumber(seqArg) or -99)
	local idx = math.floor(tonumber(idxArg) or 0)
	if not act or act.seq ~= seq then
		return
	end
	local move = act.move
	local h = move.hits and move.hits[idx]
	if not h then
		return
	end
	-- 시간 확인 (통신이 늦은 만큼 넉넉히)
	local t = os.clock()
	local due = act.start + h.t / act.speed
	if t < due - 0.3 or t > due + 0.7 then
		return
	end
	if not act.swung[idx] then
		act.swung[idx] = true
		f.lastSwingAt = t
	end
	local scale = (act :: any).dmgScale or 1
	local hit = h
	if scale ~= 1 then
		hit = table.clone(h)
		hit.dmg *= scale
		hit.posture *= scale
	end
	local isSkill = type(act.slot) == "string" and act.slot ~= "H"
	if type(targets) == "table" then
		local n = 0
		for _, m in ipairs(targets) do
			n += 1
			if n > 12 then
				break
			end
			local tgt = Combat.fighters[m :: Model] -- 등록된 무인만 (아무 값이나 오면 nil)
			if tgt then
				local key = idx .. ":" .. tostring(m)
				if not act.done[key] and Combat.plausible(f, tgt, h) then
					act.done[key] = true
					Combat.applyHit(f, tgt, hit, { move = move, act = act, isSkill = isSkill, teleport = (act :: any).teleport })
				end
			end
		end
	end
	-- 매화 만개: 첫 맞힘에 둘레로 꽃잎이 터진다
	if idx == 1 and act.bloom and not (act :: any).bloomDone then
		(act :: any).bloomDone = true
		local b = move.bloom
		Push:FireAllClients("bloom", f.model, b.radius)
		for _, victim in ipairs(Combat.query(f, { range = 0, radius = b.radius, aoe = true })) do
			Combat.applyHit(f, victim, { dmg = b.dmg, posture = b.posture, stun = 0.8, kb = 30, aoe = true }, { move = move, act = act, isSkill = true, chain = true })
		end
	end
end

function Actions.guard(player: Player, on: any)
	local f = Combat.fighterOfPlayer(player)
	if not f or f.dead then
		return
	end
	local want = on == true
	if want then
		Combat.dismount(f)
	end
	if want and (Combat.stunned(f) or Combat.busy(f)) then
		return
	end
	if want and not f.guarding then
		f.guardStart = os.clock()
	end
	f.guarding = want
	f.model:SetAttribute("Guard", want)
end

function Actions.dash(player: Player, kindArg: any)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or f.dead or Combat.stunned(f) then
		return
	end
	Combat.dismount(f)
	local style = Config.STYLE_BY_ID[p.style]
	local cd = style and style.dashCd or Config.DASH_CD
	local charges = style and style.dashCharges or 1
	local t = os.clock()
	if t - f.dashAt > cd then
		f.dashUsed = 0
	end
	if f.dashUsed >= charges then
		return
	end
	f.dashUsed += 1
	f.dashAt = t
	f.iframeUntil = math.max(f.iframeUntil, t + Config.DASH_IFRAMES)
	f.guarding = false
	f.act = nil
	local kind = (kindArg == "back" or kindArg == "left" or kindArg == "right") and kindArg or "front"
	Push:FireAllClients("dash", f.model, kind)
end

function Actions.potion(player: Player)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	if p.potions <= 0 then
		toast(player, "금창약이 없어요 (마을 만물상)")
		return
	end
	if os.clock() - st.potionAt < 4 then
		return
	end
	st.potionAt = os.clock()
	p.potions -= 1
	f.hp = math.min(f.maxHp, f.hp + f.maxHp * Config.POTION_HEAL)
	Combat.sync(f)
	st.dirty = true
	Push:FireAllClients("heal", f.model)
	pushState(player)
end

-- 3.99.23판 권법 제작소: 재료를 녹여 새 권법을 벼린다
function Actions.forge(player: Player, id: any)
	local p = profiles[player]
	local r = type(id) == "string" and Config.FORGE_BY_STYLE[id]
	local style = r and Config.STYLE_BY_ID[r.style]
	if not p or not r or not style then
		return
	end
	if p.styles[style.id] then
		toast(player, string.format("⚒ %s은(는) 이미 익혔어요", style.name))
		return
	end
	local f0 = Combat.fighterOfPlayer(player)
	local pos = f0 and f0.root.Position
	local site = Config.forgeSite(r)
	if not pos or (pos - site).Magnitude > 40 then
		if r.hidden == "ink" then
			toast(player, string.format("🖌 %s은(는) 이 단로에서 벼려지지 않는다. 먹물이 땅 밑으로 스며드는 곳을 찾아라", style.name))
		else
			toast(player, "⚒ 청운 마을 남서쪽 권법 제작소의 단로 앞에서만 벼릴 수 있어요")
		end
		return
	end
	if (p.rebirth or 0) < r.rebirth then
		toast(player, string.format("⚒ %s은(는) 환생 %d번을 넘긴 몸이어야 벼릴 수 있어요 (지금 %d번)", style.name, r.rebirth, p.rebirth or 0))
		return
	end
	for _, sid in ipairs(r.needStyles or {}) do
		if not p.styles[sid] then
			local ns = Config.STYLE_BY_ID[sid]
			toast(player, string.format("⚒ %s은(는) %s을(를) 익힌 몸이어야 벼릴 수 있어요", style.name, ns and ns.name or sid))
			return
		end
	end
	local idx = Calc.realm(p)
	local coins = Config.forgeCoins(r, idx)
	local miss = {}
	if (p.shards or 0) < r.shards then
		table.insert(miss, string.format("🧩 비급 조각 %d/%d", p.shards or 0, r.shards))
	end
	if (p.skyGems or 0) < r.gems then
		table.insert(miss, string.format("💠 천정 %s/%s", Config.formatNumber(p.skyGems or 0), Config.formatNumber(r.gems)))
	end
	for _, M in ipairs(Config.SKY_MATS) do
		local need = r.mats[M.id]
		if need and (p.mats[M.id] or 0) < need then
			table.insert(miss, string.format("%s %s %d/%d", M.icon, M.name, p.mats[M.id] or 0, need))
		end
	end
	if p.coins < coins then
		table.insert(miss, string.format("💰 은자 %s/%s", Config.formatNumber(p.coins), Config.formatNumber(coins)))
	end
	if #miss > 0 then
		toast(player, string.format("⚒ 재료가 모자라요: %s", table.concat(miss, " · ")))
		return
	end
	p.shards = (p.shards or 0) - r.shards
	p.skyGems -= r.gems
	for mid, n in pairs(r.mats) do
		p.mats[mid] = (p.mats[mid] or 0) - n
	end
	p.coins -= coins
	grantStyle(player, style.id, true)
	Push:FireClient(player, "forged", { style = style.id, at = Config.forgeSite(r) })
	pushState(player)
end

-- 3.99.28판 제작소 정련: 벼린 권법에 재료를 더 녹여 한 단계씩 (피해 +3%, 열 단계까지)
function Actions.refine(player: Player, id: any)
	local p = profiles[player]
	local r = type(id) == "string" and Config.FORGE_BY_STYLE[id]
	local style = r and Config.STYLE_BY_ID[r.style]
	if not p or not r or not style or not p.styles[style.id] then
		return
	end
	local f0 = Combat.fighterOfPlayer(player)
	local pos = f0 and f0.root.Position
	local site = Config.forgeSite(r)
	if not pos or (pos - site).Magnitude > 40 then
		if r.hidden == "ink" then
			toast(player, string.format("🖌 %s은(는) 이 단로에서 벼려지지 않는다. 먹물이 땅 밑으로 스며드는 곳을 찾아라", style.name))
		else
			toast(player, "⚒ 청운 마을 남서쪽 권법 제작소의 단로 앞에서만 벼릴 수 있어요")
		end
		return
	end
	p.refine = p.refine or {}
	local lv = (p.refine :: any)[style.id] or 0
	if lv >= Config.REFINE.max then
		toast(player, string.format("⚒ %s은(는) 더 정련할 수 없어요 (+%d)", style.name, Config.REFINE.max))
		return
	end
	local cost = Config.refineCost(r, lv)
	local idx = Calc.realm(p)
	local coins = cost.coinShares * Config.productCoins(idx)
	local miss = {}
	if (p.shards or 0) < cost.shards then
		table.insert(miss, string.format("🧩 비급 조각 %d/%d", p.shards or 0, cost.shards))
	end
	if (p.skyGems or 0) < cost.gems then
		table.insert(miss, string.format("💠 천정 %s/%s", Config.formatNumber(p.skyGems or 0), Config.formatNumber(cost.gems)))
	end
	for _, M in ipairs(Config.SKY_MATS) do
		local need = cost.mats[M.id]
		if need and (p.mats[M.id] or 0) < need then
			table.insert(miss, string.format("%s %s %d/%d", M.icon, M.name, p.mats[M.id] or 0, need))
		end
	end
	if p.coins < coins then
		table.insert(miss, string.format("💰 은자 %s/%s", Config.formatNumber(p.coins), Config.formatNumber(coins)))
	end
	if #miss > 0 then
		toast(player, string.format("⚒ 재료가 모자라요: %s", table.concat(miss, " · ")))
		return
	end
	p.shards = (p.shards or 0) - cost.shards
	p.skyGems -= cost.gems
	for mid, n in pairs(cost.mats) do
		p.mats[mid] = (p.mats[mid] or 0) - n
	end
	p.coins -= coins
	;(p.refine :: any)[style.id] = lv + 1
	local st = states[player]
	if st then
		st.dirty = true
	end
	refreshFighter(player)
	Push:FireClient(player, "forged", { style = style.id, at = Config.forgeSite(r) })
	toast(player, string.format("🔨 %s %s +%d · 피해 +%d%%", style.icon, style.name, lv + 1, math.floor((lv + 1) * Config.REFINE.dmg * 100 + 0.5)))
	pushState(player)
end

-- 3.99.30판 문하생: 맡긴 일이 쌓은 것을 받는다 (경지가 오르면 이름표도 바꾼다)
function Actions.discipleClaim(player: Player, quiet: boolean?)
	local p = profiles[player]
	local d = p and p.disciple
	if not p or not d then
		return
	end
	local D = Config.DISCIPLE
	local now = os.time()
	-- 3.99.56판: 다쳐서 쉬는 동안은 일하지 않는다 (쉼이 끝난 뒤부터 센다)
	local from = math.max(d.since or now, d.restUntil or 0)
	if (d.restUntil or 0) > now then
		d.since = now
		if not quiet then
			local left = d.restUntil - now
			toast(player, string.format("🩹 %s은(는) 지옥에서 다쳐 쉬는 중이에요 (%d시간 %d분 남음)", d.name, math.floor(left / 3600), math.floor(left % 3600 / 60)))
		end
		return
	end
	local secs = now - math.min(from, now)
	d.since = now
	-- 지옥 원정: 한 시간마다 다칠 수 있다. 다치면 그때까지 것만 가져오고 쉰다
	local hurt = false
	if d.job == "hell" then
		local hours = math.floor(math.min(secs, D.capSec) / 3600)
		for hIdx = 1, hours do
			if math.random() < D.hell.injury then
				secs = math.max(60, (hIdx - 0.5) * 3600)
				hurt = true
				break
			end
		end
	end
	if secs < 60 then
		if not quiet then
			toast(player, string.format("🧑‍🎓 %s: 아직 가져온 것이 없어요", d.name))
		end
		return
	end
	local y = Config.discipleYield(d, secs)
	local got = {}
	d.xp += y.xp
	local ups = 0
	while d.lv < D.maxLv and d.xp >= Config.discipleNeed(d.lv) do
		d.xp -= Config.discipleNeed(d.lv)
		d.lv += 1
		ups += 1
	end
	if d.lv >= D.maxLv then
		d.xp = math.min(d.xp, Config.discipleNeed(d.lv))
	end
	-- 재료는 소수를 모아 둔다 (frac)
	local matsF = y.mats + (d.frac or 0)
	local nMats = math.floor(matsF)
	d.frac = matsF - nMats
	if nMats > 0 then
		local tally = {}
		for _ = 1, nMats do
			local M = Config.SKY_MATS[math.random(#Config.SKY_MATS)]
			p.mats[M.id] = (p.mats[M.id] or 0) + 1
			tally[M.id] = (tally[M.id] or 0) + 1
		end
		for _, M in ipairs(Config.SKY_MATS) do
			if tally[M.id] then
				table.insert(got, M.icon .. " " .. tally[M.id])
			end
		end
	end
	local nShards = math.floor(y.shards + math.random())
	if y.shards > 0 and nShards > 0 then
		p.shards = (p.shards or 0) + nShards
		table.insert(got, "🧩 " .. nShards)
	end
	if y.shares > 0 then
		local c = math.floor(y.shares * Config.productCoins((Calc.realm(p))))
		p.coins += c
		table.insert(got, "💰 " .. Config.formatNumber(c))
	end
	local st = states[player]
	if st then
		st.dirty = true
	end
	Npc.labelDisciple(player, d)
	local h, m = math.floor(math.min(secs, D.capSec) / 3600), math.floor(math.min(secs, D.capSec) % 3600 / 60)
	local when = h > 0 and string.format("%d시간 %d분", h, m) or string.format("%d분", m)
	local msg = string.format("🧑‍🎓 %s이(가) %s 동안 일했어요", d.name, when)
	if #got > 0 then
		msg ..= " · " .. table.concat(got, "  ")
	end
	if ups > 0 then
		msg ..= string.format(" · 경지가 올라 %s!", Config.Realms[d.lv].name)
	end
	if hurt then
		d.restUntil = now + D.hell.rest
		msg ..= string.format(" · 🩹 지옥에서 다쳐 %d시간 쉬어야 해요", math.floor(D.hell.rest / 3600))
	end
	toast(player, msg)
	pushState(player)
end

function Actions.disciple(player: Player, what: any, arg: any)
	local p = profiles[player]
	if not p or BATTLE then
		return
	end
	local D = Config.DISCIPLE
	if what == "hire" then
		p.discBench = p.discBench or {}
		local slots = Config.discipleSlots(p.rebirth or 0)
		if p.disciple and 1 + #p.discBench >= slots then
			local nextR = nil
			for _, r in ipairs(D.slotRebirth) do
				if (p.rebirth or 0) < r then
					nextR = r
					break
				end
			end
			toast(player, nextR and string.format("🧑‍🎓 제자 자리가 꽉 찼어요 (환생 %d번에 한 자리 더)", nextR) or "🧑‍🎓 제자 자리가 꽉 찼어요")
			return
		end
		local cost = D.hireShares * Config.productCoins((Calc.realm(p)))
		if p.coins < cost then
			toast(player, string.format("💰 제자를 들이려면 은자 %s가 필요해요", Config.formatNumber(cost)))
			return
		end
		p.coins -= cost
		-- 3.99.99판: 이미 제자가 있으면 지금 제자는 명부로 (데리고 다니던 중이면 마당으로 먼저)
		if p.disciple then
			local stc = states[player] :: any
			if stc and stc.companion then
				stc.companion = nil
			end
			table.insert(p.discBench, p.disciple)
		end
		p.disciple = { name = D.names[math.random(#D.names)], robe = math.random(#D.robes), style = D.styles[math.random(#D.styles)], lv = 1, xp = 0, job = "train", since = os.time(), frac = 0 }
		Npc.spawnDisciple(player, p.disciple)
		toast(player, string.format("🧑‍🎓 %s을(를) 제자로 들였어요! 문하생 마당에서 일을 맡기세요", p.disciple.name))
	elseif not p.disciple then
		return
	elseif what == "claim" then
		Actions.discipleClaim(player)
		return
	elseif what == "next" then
		-- 3.99.99판: 명부의 다음 제자를 데리고 있는다 (맡긴 일 · 쌓인 몫은 제자마다 그대로)
		p.discBench = p.discBench or {}
		if #p.discBench == 0 then
			toast(player, "🧑‍🎓 명부에 다른 제자가 없어요")
			return
		end
		local stc = states[player] :: any
		if stc and stc.companion then
			stc.companion = nil
		end
		table.insert(p.discBench, p.disciple)
		p.disciple = table.remove(p.discBench, 1)
		Npc.spawnDisciple(player, p.disciple)
		toast(player, string.format("🧑‍🎓 %s을(를) 데리고 있어요 (제자 %d명)", p.disciple.name, 1 + #p.discBench))
	elseif what == "job" and (arg == "train" or arg == "gather" or arg == "errand" or arg == "hell") then
		if arg == "hell" then
			local H = D.hell
			if (p.rebirth or 0) < H.rebirth then
				toast(player, string.format("🔥 지옥 원정은 내가 환생을 %d번 한 몸이어야 보낼 수 있어요", H.rebirth))
				return
			end
			if p.disciple.lv < H.minLv then
				toast(player, string.format("🔥 지옥 원정은 제자의 경지가 %d단계 이상이어야 해요 (지금 %d)", H.minLv, p.disciple.lv))
				return
			end
		end
		if p.disciple.job ~= arg then
			Actions.discipleClaim(player, true)
			p.disciple.job = arg
		end
	elseif what == "name" then
		local old = p.disciple.name
		repeat
			p.disciple.name = D.names[math.random(#D.names)]
		until p.disciple.name ~= old
		Npc.labelDisciple(player, p.disciple)
	elseif what == "style" and type(arg) == "string" and p.styles[arg] then
		p.disciple.style = arg
		Npc.labelDisciple(player, p.disciple)
	elseif what == "robe" then
		p.disciple.robe = p.disciple.robe % #D.robes + 1
		Npc.spawnDisciple(player, p.disciple)
		local stc = states[player] :: any
		if stc and stc.companion then
			stc.companion = nil
			toast(player, "🧑‍🎓 옷을 갈아입느라 마당으로 돌아갔어요")
		end
	elseif what == "follow" then
		-- 3.99.61판 동행: 데리고 다니기 / 마당으로 돌려보내기
		local stc = states[player] :: any
		local f0 = Combat.fighterOfPlayer(player)
		if not stc or not f0 then
			return
		end
		if stc.companion then
			stc.companion = nil
			Npc.spawnDisciple(player, p.disciple)
			toast(player, string.format("🏠 %s이(가) 문하생 마당으로 돌아갔어요", p.disciple.name))
		else
			local m = Npc.releaseDisciple(player, f0.root.Position - Combat.look(f0) * 4)
			if not m then
				return
			end
			stc.companion = { model = m, nextAtk = 0, combo = 0 }
			toast(player, string.format("🚶 %s이(가) 따라나섭니다. 곁의 적과 함께 싸워요", p.disciple.name))
		end
	else
		return
	end
	local st = states[player]
	if st then
		st.dirty = true
	end
	pushState(player)
end

-- 권법 배우기 (처음 하나는 공짜) / 바꾸기
function Actions.learn(player: Player, id: any)
	local p, st = profiles[player], states[player]
	local style = type(id) == "string" and Config.STYLE_BY_ID[id]
	if not p or not st or not style then
		return
	end
	if not p.styles[style.id] then
		local count = 0
		for _ in pairs(p.styles) do
			count += 1
		end
		-- 기본 권법은 장로에게, 숨은 권법은 조건을 채워야, 사부의 권법은 사부를 찾아 시험을 넘어야
		if style.starter then
			toast(player, "삼재권은 청운 장로에게 받아요")
			return
		elseif style.hidden and not Config.MASTERS[style.id] then
			toast(player, "🔒 " .. (style.unlockHint or "숨겨진 권법"))
			return
		end
		local master = Config.MASTERS[style.id]
		if not master then
			return
		end
		if style.realmReq and Calc.realm(p) < style.realmReq then
			toast(player, string.format("🔒 %s은(는) %s의 경지에 올라야 익힐 수 있어요", style.name, Config.Realms[style.realmReq].name))
			return
		end
		local req = style.styleReq and Config.STYLE_BY_ID[style.styleReq]
		if req and not p.styles[req.id] then
			toast(player, string.format("🔒 %s은(는) %s을(를) 먼저 익혀야 배울 수 있어요", style.name, req.name))
			return
		end
		if not p.found[style.id] then
			toast(player, "❓ 아직 이 권법의 사부를 찾지 못했어요. 소문: " .. (master.rumor or ""))
			return
		end
		local f0 = Combat.fighterOfPlayer(player)
		local pos = f0 and f0.root.Position
		local d = pos and Vector3.new(pos.X - master.at.X, 0, pos.Z - master.at.Z).Magnitude or math.huge
		if d > Config.MASTER_RANGE then
			toast(player, string.format("📍 %s을(를) 배우려면 %s의 %s에게 가야 해요", style.name, master.region, master.name))
			Push:FireClient(player, "guide", { style = style.id })
			return
		end
		if style.rebirthReq and (p.rebirth or 0) < style.rebirthReq then
			toast(player, string.format("🔒 %s은(는) 환생을 %d번 한 몸이라야 배울 수 있어요", style.name, style.rebirthReq))
			return
		end
		if not p.trials[style.id] and not MiniQuest.done(p, style.id) then
			toast(player, "📜 먼저 사부의 부탁을 들어주세요 · " .. MiniQuest.line(p, style.id))
			return
		end
		if not p.trials[style.id] then
			Trial.start(player, style.id)
			return
		end
		local cost = Config.LEARN_COST[math.min(count + 1, #Config.LEARN_COST)]
		if p.coins < cost then
			toast(player, string.format("은자가 부족해요 (💰 %s 필요)", Config.formatNumber(cost)))
			return
		end
		-- 2.5판: 초월 권법은 배울 때도 천상 재료가 든다
		if Config.GEUK_REQ[style.id] then
			local ok, msg = geukCheck(p, style.id)
			if not ok then
				toast(player, "🔒 " .. msg)
				return
			end
		end
		local TRq = Config.TRANSCEND_REQ[style.id]
		if TRq then
			local ok, msg = transcendCheck(p, style.id, "learn")
			if not ok then
				toast(player, "🔒 " .. msg)
				return
			end
			spendMats(p, TRq.learn)
		end
		p.coins -= cost
		p.styles[style.id] = true
		Calc.mastery(p, style.id)
		Push:FireClient(player, "learned", { style = style.id, first = count == 0 })
		Story.check(player)
		-- 3.102.27판: 더 센 권법이 남아 있다고 알려 준다 (익힌 것 가운데 가장 높은 등급보다 위인 권법 수)
		do
			local best = 0
			for id in pairs(p.styles) do
				local s2 = Config.STYLE_BY_ID[id]
				if s2 then
					best = math.max(best, Config.gradeIndex(s2.grade))
				end
			end
			local left, higher = 0, 0
			for _, s2 in ipairs(Config.Styles) do
				if not p.styles[s2.id] and not s2.tester then
					left += 1
					if Config.gradeIndex(s2.grade) > best then
						higher += 1
					end
				end
			end
			if higher > 0 then
				task.delay(3, function()
					if player.Parent then
						toast(player, string.format("💡 강호에는 지금보다 높은 등급의 권법이 %d개 더 있다 (익히지 않은 권법 %d개 · 메뉴 → 권법에서 얻는 법을 본다)", higher, left))
					end
				end)
			end
		end
	end
	local f = Combat.fighterOfPlayer(player)
	if f and f.combatUntil > os.clock() and p.style ~= "" and p.style ~= style.id and not st.tester then
		toast(player, "싸우는 중에는 권법을 바꿀 수 없어요")
		return
	end
	p.style = style.id
	if f then
		f.stacks = { flow = 0, petal = 0, petalAt = 0, charge = 0 }
		f.buffs = {}
		f.cds = {}
	end
	st.dirty = true
	refreshFighter(player)
	pushState(player)
end

function Actions.buy(player: Player, id: any)
	local p, st = profiles[player], states[player]
	local item = type(id) == "string" and Config.SHOP_BY_ID[id]
	if not p or not st or not item then
		return
	end
	-- 3.99.3판: 싸우는 중에는 만물상을 쓸 수 없다 (싸움 한가운데서 내공단 · 폭혈단 · 금창약을 끝없이 사 먹었다)
	do
		local fc = Combat.fighterOfPlayer(player)
		if fc and fc.combatUntil > os.clock() then
			toast(player, string.format("⚔ 싸우는 중에는 만물상을 쓸 수 없어요 (마지막으로 맞거나 때린 뒤 %d초)", math.ceil(fc.combatUntil - os.clock())))
			return
		end
	end
	-- 3.84판 귀환부: 싸우는 중 · 탑 · 미궁 · 시련 중에는 못 쓴다 (값을 받기 전에 본다)
	if item.id == "recall" then
		local f0 = Combat.fighterOfPlayer(player)
		if not f0 or f0.dead or f0.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 귀환부를 쓸 수 없어요")
			return
		end
		if Tower.active(player) or Maze.active(player) or activeGate[player] or activeTrial[player] then
			toast(player, "지금은 귀환부를 쓸 수 없어요")
			return
		end
	end
	if item.id == "potion" and p.potions >= (Premium.owns(player, "bag") and item.max * 2 or item.max) then
		toast(player, string.format("금창약은 %d개까지 들 수 있어요", Premium.owns(player, "bag") and item.max * 2 or item.max))
		return
	end
	-- 3.96판: 효과가 이미 가득이면 값을 받지 않는다 (예전엔 한 시간을 채운 뒤에도 은자만 빠졌다)
	do
		local SB = Config.SHOP_BUFF
		local sa = st :: any
		if item.id == "elixir" and p.elixirUntil - os.time() > SB.elixirMax - 300 then
			toast(player, "💊 소환단은 만물상에서 한 시간까지만 쌓여요")
			return
		end
		if item.buff then
			local key = item.buff == "dmg" and "shopDmgUntil" or (item.buff == "def" and "shopDefUntil" or "shopCoinUntil")
			if (sa[key] or 0) - os.clock() > SB.max - SB.dur then
				toast(player, string.format("%s %s은(는) 이미 한 시간 가까이 남았어요", item.icon, item.name))
				return
			end
		end
		if item.id == "chiPill" then
			local left = (sa.chiPillAt or -1e9) + SB.chiCd - os.clock()
			if left > 0 then
				toast(player, string.format("🌀 내공단은 %d초 뒤에 다시 먹을 수 있어요", math.ceil(left)))
				return
			end
			local f1 = Combat.fighterOfPlayer(player)
			if f1 and f1.chi >= ((f1 :: any).chiMax or Config.CHI_MAX) then
				toast(player, "🌀 내공이 이미 가득해요")
				return
			end
		end
	end
	local cost = Config.shopCost(item, (Calc.realm(p)))
	-- 3.95판 대환단: 경지마다 PILL.max 알까지, 살수록 비싸진다 (모아 둔 은자로 몇 초 만에 능력치가 두 배가 되던 것)
	if item.id == "pill" then
		local r = (Calc.realm(p))
		if p.pillRealm ~= r then
			p.pillRealm, p.pillN = r, 0
		end
		if p.pillN >= Config.PILL.max then
			toast(player, string.format("🔮 대환단은 경지마다 %d알까지예요. 다음 경지에 오르면 다시 살 수 있어요", Config.PILL.max))
			return
		end
		cost = Config.pillCost(r, p.pillN)
	end
	if p.coins < cost then
		toast(player, string.format("은자가 부족해요 (💰 %s 필요)", Config.formatNumber(cost)))
		return
	end
	p.coins -= cost
	if item.id == "potion" then
		p.potions += 1
	elseif item.id == "elixir" then
		p.elixirUntil = math.max(os.time(), p.elixirUntil) + 300
	elseif item.id == "pill" then
		p.pillN += 1
		local n = Config.pillStats((Calc.realm(p)))
		for _, s in ipairs(Config.Stats) do
			p.stats[s.id] += n
		end
		toast(player, string.format("🔮 모든 능력치 +%s (이 경지에서 %d/%d알)", Config.formatNumber(n), p.pillN, Config.PILL.max))
		refreshFighter(player)
	elseif item.id == "chiPill" then
		(st :: any).chiPillAt = os.clock()
		local f0 = Combat.fighterOfPlayer(player)
		if f0 then
			f0.chi = (f0 :: any).chiMax or Config.CHI_MAX
			Combat.sync(f0)
		end
	elseif item.buff then
		-- 폭혈단 · 철갑환 · 복전부: 10분씩 늘어난다 (최대 1시간)
		local B = Config.SHOP_BUFF
		local key = item.buff == "dmg" and "shopDmgUntil" or (item.buff == "def" and "shopDefUntil" or "shopCoinUntil")
		local sa = st :: any
		local now0 = os.clock()
		sa[key] = math.min(now0 + B.max, math.max(now0, sa[key] or 0) + B.dur)
		local f0 = Combat.fighterOfPlayer(player)
		if f0 then
			(f0 :: any)[key] = sa[key]
		end
		toast(player, string.format("%s %s · 남은 시간 %d분", item.icon, item.name, math.ceil((sa[key] - now0) / 60)))
	elseif item.id == "recall" then
		local char = player.Character
		local J = p.spawnAt and Config.JUMAK_BY_ID[p.spawnAt]
		if char then
			char:PivotTo(J and Config.jumakSpawn(J) or CFrame.new(Config.SPAWN))
		end
	end
	st.dirty = true
	toast(player, item.icon .. " " .. item.name .. "을(를) 샀어요")
	pushState(player)
end

------------------------------------------------------------------------
-- 수련
------------------------------------------------------------------------
------------------------------------------------------------------------
-- 경지의 관문: 특급부터는 능력치가 닿아도 관문 수호자를 꺾어야 그 경지에 오른다
------------------------------------------------------------------------
Gate = {}
-- (activeGate 는 위에서 미리 만든다: 만물상 귀환부가 본다)

------------------------------------------------------------------------
-- 1.9판: 환생. 열린 끝 경지에 오르면, 능력치를 모두 내려놓고 삼류로 다시 태어난다
------------------------------------------------------------------------
Rebirth = {}
-- 3.1판: 환생은 천상 윤회대의 제단에서. 빛기둥이 내려오고 몸이 떠올라 빛으로 흩어졌다가 다시 태어난다
local riteBusy: { [Player]: boolean } = {}
function Rebirth.check(player: Player): boolean
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or f.dead then
		return false
	end
	local RB = Config.REBIRTH
	if p.rebirth >= RB.max then
		toast(player, string.format("♻ 이미 %d번 환생했어요 (더는 환생할 수 없어요)", Config.REBIRTH.max))
		return false
	end
	local gq = RB.geopReq and RB.geopReq[p.rebirth + 1]
	if gq and (p.geopBest or 0) < gq then
		toast(player, string.format("♻ %s은(는) 천겁의 길 %d겁을 넘어야 할 수 있어요 (지금 %d겁)", RB.names[p.rebirth + 1] or "환생", gq, p.geopBest or 0))
		return false
	end
	local cap = Config.realmCap(p.rebirth)
	if (Calc.realm(p)) < cap then
		toast(player, string.format("♻ %s의 경지에 올라야 환생할 수 있어요", Config.Realms[cap].name))
		return false
	end
	if Tower.active(player) or Maze.active(player) or activeGate[player] then
		toast(player, "지금은 환생할 수 없어요 (탑·미궁·관문 밖에서)")
		return false
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 환생할 수 없어요")
		return false
	end
	return true
end
function Rebirth.rite(player: Player)
	if riteBusy[player] or not Rebirth.check(player) then
		return
	end
	local f = Combat.fighterOfPlayer(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not f or not char or not root or not root:IsA("BasePart") then
		return
	end
	riteBusy[player] = true
	Train.stop(player)
	local at = Config.SKY_BY_ID.rinnedae.at + Vector3.new(0, 3.6 + 3, 0)
	local face = Vector3.new(-1, 0, 0)
	char:PivotTo(CFrame.lookAt(at, at + face))
	root.Anchored = true
	f.iframeUntil = math.max(f.iframeUntil, os.clock() + 4)
	local p = profiles[player]
	Push:FireAllClients("rebirthRite", { m = char, at = at, n = (p and p.rebirth or 0) + 1, dur = 3.4 })
	-- 몸이 천천히 떠오른다 (1.6초), 빛으로 흩어졌다가 (0.8초), 제단 위로 다시 내려선다
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 1.6 and char.Parent do
			local u = (os.clock() - t0) / 1.6
			char:PivotTo(CFrame.lookAt(at + Vector3.new(0, 7 * u * u, 0), at + Vector3.new(0, 7 * u * u, 0) + face))
			task.wait()
		end
		if char.Parent then
			char:SetAttribute("Vanish", true)
		end
		task.wait(0.8)
		if char.Parent then
			char:PivotTo(CFrame.lookAt(at, at + face))
			char:SetAttribute("Vanish", nil)
		end
		task.wait(0.2)
		if root.Parent then
			root.Anchored = false
		end
		riteBusy[player] = nil
		if player.Parent then
			Rebirth.go(player)
		end
	end)
end
function Rebirth.go(player: Player)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	local RB = Config.REBIRTH
	if p.rebirth >= RB.max then
		toast(player, string.format("♻ 이미 %d번 환생했어요 (더는 환생할 수 없어요)", Config.REBIRTH.max))
		return
	end
	local gq = RB.geopReq and RB.geopReq[p.rebirth + 1]
	if gq and (p.geopBest or 0) < gq then
		toast(player, string.format("♻ %s은(는) 천겁의 길 %d겁을 넘어야 할 수 있어요 (지금 %d겁)", RB.names[p.rebirth + 1] or "환생", gq, p.geopBest or 0))
		return
	end
	local cap = Config.realmCap(p.rebirth)
	if (Calc.realm(p)) < cap then
		toast(player, string.format("♻ %s의 경지에 올라야 환생할 수 있어요", Config.Realms[cap].name))
		return
	end
	if Tower.active(player) or Maze.active(player) or activeGate[player] then
		toast(player, "지금은 환생할 수 없어요 (탑·미궁·관문 밖에서)")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 환생할 수 없어요")
		return
	end
	Train.stop(player)
	p.rebirth += 1
	-- 3.99.18판: 삼류가 아니라 RB.startRealm 의 경지에서 다시 시작 (그 경지에 막 오른 만큼의 능력치를 넷에 고루)
	local startIdx = math.clamp((RB.startRealm and RB.startRealm[p.rebirth]) or 1, 1, Config.realmCap(p.rebirth))
	local startNeed = Config.Realms[startIdx].need
	for _, sd in ipairs(Config.Stats) do
		p.stats[sd.id] = math.ceil(startNeed / #Config.Stats)
	end
	p.coins += RB.coins * p.rebirth
	st.dirty = true
	refreshFighter(player)
	f.hp = f.maxHp
	Combat.sync(f)
	local newRealm = Config.Realms[Config.realmCap(p.rebirth)]
	Push:FireAllClients("rebirth", { m = f.model, n = p.rebirth, name = player.DisplayName, me = false })
	Push:FireClient(player, "rebirthDone", { n = p.rebirth, name = RB.names[p.rebirth], realm = newRealm.name, start = Config.Realms[startIdx].name, coins = RB.coins * p.rebirth,
		power = math.floor((Config.rebirthPower(p.rebirth) - 1) * 100 + 0.5), gain = math.floor((Config.rebirthGain(p.rebirth) - 1) * 100 + 0.5),
		perks = Config.PERK_PER_REBIRTH, points = Config.perkPoints(p.rebirth, p.samsara) - Calc.perkUsed(p) })
	Story.check(player)
	pushState(player)
end

-- 2.9판: 환생 특전 한 단계 사기 (공덕 하나)
function Rebirth.perk(player: Player, id: string)
	local p, st = profiles[player], states[player]
	local pk = Config.PERK_BY_ID[id]
	if not p or not st or not pk then
		return
	end
	local lv = p.perks[id] or 0
	if lv >= Config.PERK_MAX then
		toast(player, pk.icon .. " " .. pk.name .. "은(는) 이미 끝 단계예요")
		return
	end
	if Calc.perkUsed(p) >= Config.perkPoints(p.rebirth, p.samsara) then
		toast(player, "♻ 공덕이 모자라요 (환생하거나 윤회의 시련을 넘으면 쌓여요)")
		return
	end
	p.perks[id] = lv + 1
	st.dirty = true
	refreshFighter(player)
	toast(player, string.format("%s %s %d단계 · %s +%d%%", pk.icon, pk.name, lv + 1, pk.desc, math.floor(pk.per * (lv + 1) * 100 + 0.5)))
	Story.check(player)
	pushState(player)
end

-- 산 특전을 모두 되돌린다 (공덕은 돌아온다)
function Rebirth.perkReset(player: Player)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st then
		return
	end
	if f and f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 특전을 되돌릴 수 없어요")
		return
	end
	p.perks = {}
	st.dirty = true
	refreshFighter(player)
	toast(player, "♻ 특전을 모두 되돌렸어요 (공덕 " .. Config.perkPoints(p.rebirth, p.samsara) .. ")")
	pushState(player)
end

-- 2.9판: 윤회의 시련. 관문처럼 그 자리에 전생의 그림자가 선다 (관문과 같은 칸을 써서, 둘을 함께 할 수는 없다)
function Rebirth.samsara(player: Player)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	local SA = Config.SAMSARA
	local n = Calc.samsaraNext(p)
	if not n then
		if (p.samsara or 0) >= Config.REBIRTH.max then
			toast(player, "☯ 윤회의 시련을 모두 넘었어요")
		elseif p.samsara >= p.rebirth then
			toast(player, "☯ 환생해야 다음 윤회의 시련이 열려요")
		else
			toast(player, string.format("☯ 이번 삶에서 %s에 올라야 시련이 열려요", Config.Realms[SA.realm].name))
		end
		return
	end
	if activeGate[player] then
		toast(player, "이미 시련 중이에요")
		return
	end
	if Tower.active(player) or Maze.active(player) then
		toast(player, "천층탑·미궁 안에서는 시련을 열 수 없어요")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 시련을 열 수 없어요")
		return
	end
	local t = os.clock()
	if t - ((st :: any).samsaraAt or -999) < SA.cooldown then
		toast(player, string.format("☯ 숨을 고르세요 (%d초)", math.ceil(SA.cooldown - (t - (st :: any).samsaraAt))))
		return
	end
	;(st :: any).samsaraAt = t
	Train.stop(player)
	local at = f.root.Position + Combat.look(f) * 16
	local e = Npc.spawn("samsara", false, at, "trial")
	if not e then
		return
	end
	local ef = e.f :: any
	ef.gateOwner = player
	ef.samsaraN = n
	ef.trialOwner = player
	ef.name = Config.REBIRTH.names[n] .. "의 그림자"
	ef.model:SetAttribute("Label", ef.name)
	ef.model:SetAttribute("Samsara", n)
	-- 그림자는 지난 삶의 빛깔로 물든다
	local col = Config.REBIRTH.colors[n] or Color3.new(1, 1, 1)
	for _, d in ipairs(ef.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.Color = d.Color:Lerp(Color3.new(0.08, 0.04, 0.12), 0.55):Lerp(col, 0.25)
			if d.Transparency < 1 then
				d.Transparency = math.max(d.Transparency, 0.15)
			end
		end
	end
	local want = ((f :: any).power or 100) * SA.power[n]
	local k = want / math.max(1, ef.power or 100)
	ef.maxHp = math.floor(ef.maxHp * k * SA.hp[n])
	ef.dmgMult *= k
	ef.power = math.floor(want)
	ef.model:SetAttribute("Power", ef.power)
	ef.hp = ef.maxHp
	Combat.sync(ef)
	e.target = f
	activeGate[player] = ef
	Push:FireClient(player, "dialog", { who = "☯ " .. ef.name, title = "윤회의 시련 " .. n, text = SA.lines[n] })
	Push:FireClient(player, "boss", ef.model)
	Push:FireClient(player, "samsaraStart", { n = n, m = ef.model })
	task.delay(SA.time, function()
		if activeGate[player] == ef and not ef.dead then
			activeGate[player] = nil
			Npc.despawn(ef)
			Push:FireClient(player, "boss", nil)
			toast(player, "⌛ 그림자가 물러났어요. 다시 도전하세요")
		end
	end)
end

-- 윤회의 시련을 넘었다: 공덕 하나와 천정·두루마리·은자
function Rebirth.samsaraWon(player: Player, n: number)
	local p, st = profiles[player], states[player]
	if not p or not st or n ~= (p.samsara or 0) + 1 then
		return
	end
	local SA = Config.SAMSARA
	p.samsara = n
	-- 3.0판: 그림자가 n번째 환생 권법을 남기고 간다
	local sid = Config.REBIRTH_STYLES[n]
	local gotStyle = sid ~= nil and not p.styles[sid] and Config.STYLE_BY_ID[sid] ~= nil
	if gotStyle then
		p.styles[sid] = true
	end
	p.skyGems += SA.gems[n]
	p.scrolls += SA.scrolls[n]
	p.coins += SA.coins[n]
	st.dirty = true
	Push:FireAllClients("realm", { name = player.DisplayName, realm = "윤회의 시련 " .. n })
	Push:FireClient(player, "samsaraWon", { n = n, gems = SA.gems[n], scrolls = SA.scrolls[n], coins = SA.coins[n], points = Config.perkPoints(p.rebirth, p.samsara) - Calc.perkUsed(p), style = gotStyle and sid or nil })
	if gotStyle then
		task.delay(2.5, function()
			if player.Parent then
				Push:FireClient(player, "learned", { style = sid, hidden = true })
			end
		end)
	end
	refreshFighter(player)
	Story.check(player)
	pushState(player)
end

------------------------------------------------------------------------
-- 3.1판 극 패시브 (일월극변): 맞히고 맞으며 극을 채우면 서버 전체에 컷씬이 흐르고,
-- 세상이 황혼에 멈추고 그동안 그 사람의 기술이 모두 황혼의 기술로 바뀐다
------------------------------------------------------------------------
local function geukStyle(f: any): any
	local st = Combat.styleOf(f)
	return (st and st.geukGauge) and st or nil
end
-- 3.22판 극 광속권 · 가속: 맞힐수록 걸음이 빨라지고 (단계마다 +5%), 3초 안 맞히면 풀리고 맞으면 반으로 줄어든다
local Haste = {}
function Haste.refresh(f: any)
	local st = Combat.styleOf(f)
	local n = f.hasteN or 0
	local mul = 1
	if st and st.haste then
		mul = 1 + st.haste.move * n
	end
	if f.hasteTwilight and st and st.geukHaste then
		mul *= st.geukHaste.walk
	end
	f.hasteMul = mul > 1.001 and mul or nil
	f.model:SetAttribute("Haste", n)
end
function Haste.add(f: any, st: any)
	local H = st.haste
	local now = os.clock()
	if now - (f.hasteAt or 0) > H.decay then
		f.hasteN = 0
	end
	f.hasteAt = now
	local n = math.min(H.max, (f.hasteN or 0) + 1)
	if n ~= f.hasteN then
		f.hasteN = n
		Haste.refresh(f)
	end
end
function Haste.hurt(f: any)
	if (f.hasteN or 0) > 0 then
		f.hasteN = math.floor(f.hasteN / 2)
		f.hasteAt = os.clock()
		Haste.refresh(f)
	end
end
-- 오래 안 맞히면 풀린다
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, f in pairs(Combat.fighters) do
			if (f.hasteN or 0) > 0 and os.clock() - (f.hasteAt or 0) > 3 then
				f.hasteN = 0
				Haste.refresh(f)
			end
		end
	end
end)
-- 3.100판 극 거신권 · 자라기: 맞힐 때마다 몸이 조금씩 커진다 (n 단계 × 4%, 최대 10단계 = 1.4배). 4초 안 맞히면 두 단계씩 줄어든다.
--   거신화 동안은 거신화 크기 (3배). 크기는 몸 (Model:ScaleTo) 으로 바꾸고, 두 단계마다만 고친다 (자주 바꾸면 관절이 흔들린다)
local Giant = {}
function Giant.size(f: any): number
	if (f.giantFormUntil or 0) > os.clock() then
		local st = Combat.styleOf(f)
		return (st and st.giantForm and st.giantForm.scale) or 3
	end
	return 1 + 0.04 * (f.giantN or 0)
end
function Giant.apply(f: any)
	local want = Giant.size(f)
	-- 3.102.2판: 금강 법신으로 커진 동안은 건드리지 않는다. 다른 기술이 몸 크기를 바꿨을 수 있으니 실제 크기로 견준다
	if f.buffs and (f.buffs.giant or 0) > os.clock() then
		return
	end
	local okS, cur = pcall(function()
		return f.model:GetScale()
	end)
	if okS and type(cur) == "number" then
		f.giantCur = cur
	end
	if math.abs((f.giantCur or 1) - want) < 0.01 or not f.model.Parent or f.dead or f.giantGrowing then
		return
	end
	f.giantCur = want
	pcall(function()
		f.model:ScaleTo(want)
	end)
end
-- 3.102.4판 거신화: 한 번에 커지지 않고 1.4초에 걸쳐 천천히 솟는다 (끝날 때도 천천히 줄어든다)
function Giant.grow(f: any, time: number)
	local want = Giant.size(f)
	if f.buffs and (f.buffs.giant or 0) > os.clock() then
		return
	end
	local okS, from = pcall(function()
		return f.model:GetScale()
	end)
	from = (okS and type(from) == "number") and from or 1
	local tok = {}
	f.giantGrowing = tok
	local n = math.max(1, math.floor(time / 0.07))
	for i = 1, n do
		if f.giantGrowing ~= tok or f.dead or not f.model.Parent then
			return
		end
		local u = i / n
		local e = u * u * (3 - 2 * u)
		pcall(function()
			f.model:ScaleTo(from + (want - from) * e)
		end)
		task.wait(0.07)
	end
	if f.giantGrowing == tok then
		f.giantGrowing = nil
		f.giantCur = want
	end
end
function Giant.hit(att: any)
	local st = Combat.styleOf(att)
	if not st or not st.giantForm or not att.player then
		return
	end
	att.giantLast = os.clock()
	local n = math.min(10, (att.giantN or 0) + 1)
	att.giantN = n
	if n % 2 == 0 then
		Giant.apply(att)
	end
end
task.spawn(function()
	while true do
		task.wait(1)
		local now = os.clock()
		for _, f in pairs(Combat.fighters) do
			local fa = f :: any
			if fa.player and ((fa.giantN or 0) > 0 or (fa.giantCur and fa.giantCur ~= 1)) then
				local st = Combat.styleOf(f)
				if not st or not st.giantForm then
					fa.giantN = 0
					fa.giantFormUntil = 0
					Giant.apply(fa)
				elseif (fa.giantFormUntil or 0) <= now and now - (fa.giantLast or 0) > 4 and (fa.giantN or 0) > 0 then
					fa.giantN = math.max(0, fa.giantN - 2)
					Giant.apply(fa)
				elseif (fa.giantFormUntil or 0) <= now then
					Giant.apply(fa)
				end
			end
		end
	end
end)
function Geuk.trigger(f: any, st: any)
	local G = st.geukGauge
	local now = os.clock()
	f.geuk = 0
	f.model:SetAttribute("Geuk", 0)
	f.twilightUntil = now + G.cut + G.dur
	f.iframeUntil = math.max(f.iframeUntil, now + G.cut)
	f.model:SetAttribute("Twilight", true)
	local token = f.twilightUntil
	task.delay(G.cut + G.dur, function()
		if f.twilightUntil == token and f.model.Parent then
			f.model:SetAttribute("Twilight", nil)
		end
	end)
	local name = f.player and f.player.DisplayName or f.name
	-- 3.99.68판 극 무형검성 · 만검귀종: 머리 위 하늘에 검의 고리가 서고, every 초마다 둘레의 적 n 에게 검이 내리꽂힌다 (막을 수 없다)
	local RN = st.geukRain
	if RN then
		Push:FireAllClients("geukCustom", { m = f.model, name = name, style = st.id })
		Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "swHalo", m = f.model, at = f.root.Position, life = G.cut + G.dur, style = st.id })
		-- 3.99.72판 검역: 선 자리에 영역이 펼쳐져 안의 모든 적을 쉴 새 없이 벤다
		local DM = RN.domain
		if DM then
			local center = f.root.Position
			Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "swDomain", m = f.model, at = center, radius = DM.radius, life = G.cut + DM.dur, cut = G.cut, name = name, style = st.id })
			task.spawn(function()
				task.wait(G.cut)
				local tEnd = os.clock() + DM.dur
				while os.clock() < tEnd and f.twilightUntil == token and f.model.Parent and not f.dead do
					for _, o in pairs(Combat.fighters) do
						if o ~= f and not o.dead and Combat.hostile(f, o) and o.root.Parent then
							local d = o.root.Position - center
							if Vector3.new(d.X, 0, d.Z).Magnitude <= DM.radius and math.abs(d.Y) < 40 then
								o.slowUntil = os.clock() + 0.5
								o.slowMul = DM.slow
								Combat.applyHit(f, o, DM.hit, { chain = true, isSkill = true, unblockable = true, move = { name = "검역" } })
							end
						end
					end
					task.wait(DM.every)
				end
			end)
		end
		task.spawn(function()
			task.wait(G.cut)
			while f.twilightUntil == token and os.clock() < token and f.model.Parent and not f.dead do
				local at = f.root.Position
				local list = {}
				for _, o in pairs(Combat.fighters) do
					if o ~= f and not o.dead and Combat.hostile(f, o) and o.root.Parent then
						local d = (o.root.Position - at).Magnitude
						if d <= RN.range then
							table.insert(list, { o = o, d = d })
						end
					end
				end
				table.sort(list, function(a, b)
					return a.d < b.d
				end)
				for i = 1, math.min(RN.n, #list) do
					local o = list[i].o
					Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "swRainOne", m = f.model, at = o.root.Position, from = at, style = st.id })
					task.delay(RN.delay, function()
						if not o.dead and not f.dead and o.root.Parent then
							Combat.applyHit(f, o, RN.hit, { chain = true, isSkill = true, unblockable = true, move = { name = "만검귀종" } })
						end
					end)
				end
				task.wait(RN.every)
			end
		end)
		return
	end
	-- 3.99.68판 극 불사조권 · 불사조 화신: 걸음이 빨라지고 지나는 자리에 검은 불길이 남아 둘레를 태운다 (몸의 날개는 화면이 Twilight 표시를 보고 그린다)
	-- 3.100판 극 거신권 · 거신화: 몸이 산만 해진다 (받는 피해 ×0.75 · 걸음 조금 느림), 발밑이 울리며 둘레를 친다
	local GFm = st.giantForm
	if GFm then
		Push:FireAllClients("geukCustom", { m = f.model, name = name, style = st.id })
		Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "tgRise", m = f.model, at = f.root.Position, radius = 20, style = st.id })
		f.giantFormUntil = token
		f.hasteMul = GFm.walk
		f.model:SetAttribute("GiantForm", true)
		task.spawn(Giant.grow, f, 1.4)
		task.delay(G.cut + G.dur + 0.05, function()
			if f.giantFormUntil == token then
				f.giantFormUntil = 0
				if f.hasteMul == GFm.walk then
					f.hasteMul = nil
				end
				if f.model.Parent then
					f.model:SetAttribute("GiantForm", nil)
				end
				task.spawn(Giant.grow, f, 0.9)
			end
		end)
		return
	end
	-- 3.102.8판 극 천쇄권 · 천쇄화: 등 뒤에 금 고리가 열려 every 초마다 둘레의 적 n 을 사슬로 꿰어 묶는다 (막을 수 없다 · 묶인 적은 굼뜨다)
	local CHm = st.chainForm
	if CHm then
		Push:FireAllClients("geukCustom", { m = f.model, name = name, style = st.id })
		Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "chainRise", m = f.model, at = f.root.Position, radius = 20, life = G.cut + G.dur, style = st.id })
		f.chainFormUntil = token
		f.hasteMul = CHm.walk
		f.model:SetAttribute("ChainForm", true)
		task.spawn(function()
			task.wait(G.cut)
			while f.twilightUntil == token and os.clock() < token and f.model.Parent and not f.dead do
				local at = f.root.Position
				local list = {}
				for _, o in pairs(Combat.fighters) do
					if o ~= f and not o.dead and Combat.hostile(f, o) and o.root.Parent then
						local dd = (o.root.Position - at).Magnitude
						if dd <= CHm.range then
							table.insert(list, { o = o, d = dd })
						end
					end
				end
				table.sort(list, function(a, b)
					return a.d < b.d
				end)
				for i = 1, math.min(CHm.n, #list) do
					local o = list[i].o
					Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "chainFormHit", m = f.model, at = o.root.Position, from = at, style = st.id })
					task.delay(CHm.delay, function()
						if not o.dead and not f.dead and o.root.Parent then
							-- 3.102.18판: 사람에게는 경직 없이 둔화만 짧게 (1.4초마다 막을 수 없는 경직이 들어가 PvP 에서 계속 묶였다)
							local pl = o.player ~= nil
							o.slowUntil = os.clock() + (pl and 0.6 or 1.0)
							o.slowMul = pl and 0.7 or CHm.slow
							Combat.applyHit(f, o, pl and CHm.pvpHit or CHm.hit, { chain = true, isSkill = true, unblockable = true, move = { name = "천쇄화" } })
						end
					end)
				end
				task.wait(CHm.every)
			end
		end)
		task.delay(G.cut + G.dur + 0.05, function()
			if f.chainFormUntil == token then
				f.chainFormUntil = 0
				if f.hasteMul == CHm.walk then
					f.hasteMul = nil
				end
				if f.model.Parent then
					f.model:SetAttribute("ChainForm", nil)
				end
			end
		end)
		return
	end
	-- 3.101판 극 멸신권 · 멸신화: 검은 그림자가 된다 (모든 공격을 막을 수 없다 · 보스 피해 더 · 걸음 조금 빠름)
	local SFm = st.slayForm
	if SFm then
		Push:FireAllClients("geukCustom", { m = f.model, name = name, style = st.id })
		Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "slayRise", m = f.model, at = f.root.Position, radius = 20, life = G.cut + G.dur, style = st.id })
		f.slayFormUntil = token
		f.hasteMul = SFm.walk
		f.model:SetAttribute("SlayForm", true)
		task.delay(G.cut + G.dur + 0.05, function()
			if f.slayFormUntil == token then
				f.slayFormUntil = 0
				if f.hasteMul == SFm.walk then
					f.hasteMul = nil
				end
				if f.model.Parent then
					f.model:SetAttribute("SlayForm", nil)
				end
			end
		end)
		return
	end
	local PF = st.phoenixForm
	if PF then
		Push:FireAllClients("geukCustom", { m = f.model, name = name, style = st.id })
		Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "phRebirth", m = f.model, at = f.root.Position, radius = 14, style = st.id })
		f.hasteMul = PF.walk
		task.spawn(function()
			task.wait(G.cut)
			local i = 0
			while f.twilightUntil == token and os.clock() < token and f.model.Parent and not f.dead do
				i += 1
				local at = f.root.Position
				if i % 2 == 1 then
					Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "phWake", m = f.model, at = at, radius = PF.radius, style = st.id })
				end
				for _, o in pairs(Combat.fighters) do
					if o ~= f and not o.dead and Combat.hostile(f, o) and (o.root.Position - at).Magnitude <= PF.radius then
						Combat.applyHit(f, o, PF.hit, { chain = true, isSkill = true, move = { name = "불사조 화신" } })
					end
				end
				task.wait(PF.every)
			end
			if f.hasteMul == PF.walk then
				f.hasteMul = nil
			end
		end)
		return
	end
	local D = st.geukDomain
	if D then
		-- 3.16판 극 공백권 · 격자 전개: 선 자리에서 흰 3차원 격자가 한 점에서 천천히 펼쳐져 머문다 (세상은 그대로)
		local at = f.root.Position - Vector3.new(0, 3, 0)
		-- 3.17.2판: 격자 공간 기술이 이 공간을 쓴다 (공간 안의 적 어디든)
		f.domainAt = at
		f.domainR = D.radius * 0.85
		f.domainTop = D.top
		Push:FireAllClients("geukDomain", { m = f.model, name = name, style = st.id, at = at, cut = G.cut, dur = G.dur, radius = D.radius, top = D.top, step = D.step, levels = D.levels, unfold = D.unfold })
		task.spawn(function()
			local t0 = now + G.cut
			local nextTick = t0
			-- 3.17.3판 고침: 끝 시각이 지나면 멈춘다 (예전엔 끝 시각이 그대로면 영원히 돌아 공간이 끝나도 계속 베었다)
			while f.twilightUntil == token and os.clock() < token and f.model.Parent and not f.dead do
				local tn = os.clock()
				if tn >= t0 then
					local u = math.clamp((tn - t0) / D.unfold, 0, 1)
					local s = 1 - (1 - u) ^ 3
					local R, top = D.radius * 0.85 * s, D.top * s
					local doTick = tn >= nextTick
					if doTick then
						nextTick = tn + D.every
					end
					for _, o in pairs(Combat.fighters) do
						if o ~= f and not o.dead and Combat.hostile(f, o) then
							local d = o.root.Position - at
							if Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -8 and d.Y <= top + 4 then
								o.slowUntil = tn + 0.6
								o.slowMul = D.slow
								if doTick then
									Combat.applyHit(f, o, D.tick, { move = { name = "격자" }, unblockable = true })
								end
							end
						end
					end
				end
				task.wait(0.25)
			end
			-- 끝난 공간의 자리는 잊는다 (새 공간이 이미 펼쳐졌으면 그대로)
			if f.twilightUntil == token or (f.twilightUntil or 0) <= os.clock() then
				f.domainAt = nil
			end
			-- 3.16.2판: 쓰러지면 격자 공간도 바로 끝난다 (화면의 격자는 Twilight가 꺼지는 걸 보고 접힌다)
			if f.twilightUntil == token and f.dead then
				f.twilightUntil = os.clock()
				if f.model.Parent then
					f.model:SetAttribute("Twilight", nil)
				end
			end
		end)
		return
	end
	local HS = st.geukHaste
	if HS then
		-- 3.22판 극 광속권 · 초가속: 둘레의 적이 굼떠지고 내 걸음이 빨라지며 모든 타격이 잔상으로 한 번 더 친다
		f.hasteTwilight = true
		Haste.refresh(f)
		Push:FireAllClients("geukHaste", { m = f.model, name = name, style = st.id, cut = G.cut, dur = G.dur })
		task.spawn(function()
			local t0 = now + G.cut
			while f.twilightUntil == token and os.clock() < token and f.model.Parent and not f.dead do
				if os.clock() >= t0 then
					local at = f.root.Position
					for _, o in pairs(Combat.fighters) do
						if o ~= f and not o.dead and Combat.hostile(f, o) and (o.root.Position - at).Magnitude <= HS.radius then
							o.slowUntil = os.clock() + 0.6
							o.slowMul = HS.slow
						end
					end
				end
				task.wait(HS.every)
			end
			if f.twilightUntil == token or f.dead then
				f.hasteTwilight = nil
				Haste.refresh(f)
			end
			if f.twilightUntil == token and f.dead then
				f.twilightUntil = os.clock()
				if f.model.Parent then
					f.model:SetAttribute("Twilight", nil)
				end
			end
		end)
		return
	end
	-- 3.99.42판 혼돈개천권 · 혼돈화신: 세상은 그대로 (일월극변의 황혼 · 컷씬을 띄우지 않는다). 몸의 먹은 화면이 Twilight 표시를 보고 그린다
	if st.inkForm then
		-- 3.99.46판 혼돈화신 · 혼돈옥: 가장 가까운 적 하나를 먹이 일그러뜨린 공간에 가둔다 (그 자리에 묶여 계속 맞는다)
		local P = st.inkPrison
		if P then
			local best, bd = nil, P.range
			for _, o in pairs(Combat.fighters) do
				if o ~= f and Combat.hostile(f, o) and not o.dead and o.root and o.root.Parent then
					local d = (o.root.Position - f.root.Position).Magnitude
					if d < bd then
						best, bd = o, d
					end
				end
			end
			if best then
				local tgt = best
				-- 영역이 화신을 가운데로 펼쳐지고, 고른 적은 영역 안 (화신 앞 8칸) 으로 끌려와 묶인다
				local origin = f.root.Position
				local fwd = Vector3.new(tgt.root.Position.X - origin.X, 0, tgt.root.Position.Z - origin.Z)
				fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
				local center = origin + fwd * 8
				if not tgt.root.Anchored then
					tgt.root.CFrame = CFrame.lookAt(center + Vector3.new(0, 1, 0), origin + Vector3.new(0, 1, 0))
					tgt.root.AssemblyLinearVelocity = Vector3.zero
				end
				Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "inkPrison", m = f.model, t = tgt.model, at = origin, from = center, dir = fwd, radius = P.domain, life = P.dur, style = "hondon" })
				task.spawn(function()
					local n = math.floor(P.dur / P.every)
					for _ = 1, n do
						if f.dead or tgt.dead or not tgt.root.Parent or not f.root.Parent then
							break
						end
						-- 일그러진 공간 밖으로는 못 나간다 (가운데로 끌려온다)
						local d = tgt.root.Position - center
						if Vector3.new(d.X, 0, d.Z).Magnitude > P.radius * 0.5 and not tgt.root.Anchored then
							tgt.root.CFrame = CFrame.new(center + Vector3.new(0, 1, 0)) * tgt.root.CFrame.Rotation
							tgt.root.AssemblyLinearVelocity = Vector3.zero
						end
						Combat.stun(tgt, P.every + 0.1)
						Combat.applyHit(f, tgt, { dmg = P.dmg, posture = P.posture, stun = 0.2, kb = 0 }, { chain = true, isSkill = true, unblockable = true, move = { name = "혼돈옥" } })
						task.wait(P.every)
					end
				end)
			end
		end
		return
	end
	local GF = st.godForm
	if GF then
		-- 3.31판 신 삼재권 · 신의 모습: 영역은 없다. 쓰러질 때까지 몸이 떠올라 날아다닌다 (걸음 빨라짐), 기술이 모두 바뀐다
		local base = f.hum and f.hum.HipHeight or 2
		f.hasteMul = GF.walk
		if f.hum then
			f.hum.HipHeight = base + GF.lift
		end
		f.model:SetAttribute("Float", true)
		Push:FireAllClients("sinForm", { m = f.model, name = name, cut = G.cut })
		task.spawn(function()
			while f.twilightUntil == token and not f.dead and f.model.Parent do
				task.wait(0.4)
			end
			f.hasteMul = nil
			if f.hum and f.hum.Parent then
				f.hum.HipHeight = base
			end
			if f.twilightUntil == token then
				f.twilightUntil = os.clock()
			end
			if f.model.Parent then
				f.model:SetAttribute("Twilight", nil)
				f.model:SetAttribute("Float", nil)
			end
		end)
		return
	end
	-- 3.99.83판: 일월극변은 쓴 사람 화면에만 (예전엔 서버 전체에 컷씬이 돌고 하늘이 황혼으로 바뀌었다.
	--   사부 · 문하생 · 겨루기 상대 같은 NPC 가 극 일월신권을 써도 모두의 화면에 떠서 '황혼' 이 자꾸 나왔다). 기술이 바뀌는 건 그대로
	if f.player and f.player.Parent then
		Push:FireClient(f.player, "geukTwilight", { m = f.model, name = name, style = st.id, cut = G.cut, dur = G.dur })
	end
end
function Geuk.add(f: any, amount: number)
	local st = geukStyle(f)
	if not st or f.dead or (f.twilightUntil or 0) > os.clock() then
		return
	end
	f.geuk = math.min(st.geukGauge.max, (f.geuk or 0) + amount)
	f.model:SetAttribute("Geuk", math.floor(f.geuk))
	if f.geuk >= st.geukGauge.max then
		Geuk.trigger(f, st)
	end
end
function Geuk.onHit(att: any, tgt: any, opt: any)
	if not (opt and opt.echo) then
		Giant.hit(att)
	end
	do
		local hs = Combat.styleOf(att)
		if hs and hs.haste then
			Haste.add(att, hs)
			-- 초가속: 모든 타격이 0.2초 뒤 잔상으로 절반만큼 한 번 더 친다 (잔상의 타격은 다시 잔상을 만들지 않는다)
			if att.hasteTwilight and hs.geukHaste and not (opt and opt.echo) and not tgt.dead then
				local E = hs.geukHaste
				local def = opt and opt.hitDef
				if def and (def.dmg or 0) > 0 then
					local echoHit = { dmg = def.dmg * E.echo, posture = 0, stun = 0, kb = 0 }
					task.delay(E.echoDelay, function()
						if not att.dead and not tgt.dead and att.root.Parent and tgt.root.Parent then
							Combat.applyHit(att, tgt, echoHit, { move = { name = "잔상" }, chain = true, echo = true, unblockable = true })
						end
					end)
				end
			end
		end
		local ts = tgt.player and Combat.styleOf(tgt)
		if ts and ts.haste then
			Haste.hurt(tgt)
		end
	end
	if att.player then
		local st = geukStyle(att)
		if st then
			Geuk.add(att, (opt and opt.isSkill) and st.geukGauge.skillHit or st.geukGauge.hit)
		end
	end
	if tgt.player then
		local st = geukStyle(tgt)
		if st then
			Geuk.add(tgt, st.geukGauge.hurt)
		end
	end
end

-- 관문이 막 열렸으면 한 번 알려 준다
function Gate.notify(player: Player, p: Profile, st: State)
	local nxt = Calc.gateNext(p)
	if nxt and (st :: any).gateNotified ~= nxt then
		(st :: any).gateNotified = nxt
		Push:FireClient(player, "dialog", { who = "⛩ 경지의 관문", title = Config.Realms[nxt].name .. "의 관문이 열렸다",
			text = "몸은 이미 다음 경지에 닿았다. 남은 건 관문 수호자다. 꺾어라. 관문을 넘기 전에는 능력치가 더 오르지 않는다. (능력치 창의 '⛩ 관문 도전')" })
		pushState(player)
	end
end

function Gate.start(player: Player)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	local nxt = Calc.gateNext(p)
	if not nxt then
		toast(player, "아직 열린 관문이 없어요 (능력치가 다음 경지에 닿아야 해요)")
		return
	end
	if activeGate[player] then
		toast(player, "이미 관문 시련 중이에요")
		return
	end
	if Tower.active(player) then
		toast(player, "천층탑 안에서는 관문에 도전할 수 없어요")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 관문에 도전할 수 없어요")
		return
	end
	local t = os.clock()
	if t - ((st :: any).gateAt or -999) < Config.GATE.cooldown then
		toast(player, string.format("⛩ 숨을 고르세요 (%d초)", math.ceil(Config.GATE.cooldown - (t - (st :: any).gateAt))))
		return
	end
	;(st :: any).gateAt = t
	Train.stop(player)
	local at = f.root.Position + Combat.look(f) * 14
	local e = Npc.spawn("gatekeeper", false, at, "trial")
	if not e then
		return
	end
	local ef = e.f :: any
	ef.gateOwner = player
	ef.gateIdx = nxt
	ef.trialOwner = player
	ef.name = Config.Realms[nxt].name .. "의 관문 수호자"
	ef.model:SetAttribute("Label", ef.name)
	-- 수호자는 도전자와 비슷한 힘, 체력은 넉넉히 (경지가 높을수록 더)
	-- 3.2.4판: 처음부터 더 센 수호자도 도전자에 맞춰 낮추고 초반 관문은 체력·피해를 덜어 준다
	local want = ((f :: any).power or 100) * Config.GATE.power
	local k = want / math.max(1, ef.power or 100)
	local easeHp, easeDmg = Config.gateEase(nxt)
	ef.maxHp = math.floor(ef.maxHp * k * easeHp * (Config.GATE.hp + Config.GATE.hpPerRealm * (nxt - Config.GATE.from)))
	ef.dmgMult *= k * easeDmg
	ef.power = math.floor(want * math.sqrt(easeDmg))
	ef.model:SetAttribute("Power", ef.power)
	ef.hp = ef.maxHp
	Combat.sync(ef)
	e.target = f
	activeGate[player] = ef
	if not cutscene(player, "gate_first", { m = ef.model }) then
		Push:FireClient(player, "dialog", { who = "⛩ " .. ef.name, title = Config.Realms[nxt].name .. "의 관문", text = "이 경지에 오를 자격이 있는지 보이라." })
	end
	Push:FireClient(player, "boss", ef.model)
	task.delay(Config.GATE.time, function()
		if activeGate[player] == ef and not ef.dead then
			activeGate[player] = nil
			Npc.despawn(ef)
			toast(player, "⌛ 관문이 닫혔어요. 다시 도전하세요")
		end
	end)
end

-- 이겼으면 관문을 넘고 경지가 오른다. 졌거나 그만두면 수호자가 물러난다
function Gate.ended(player: Player, won: boolean)
	local ef = activeGate[player]
	if not ef then
		return
	end
	activeGate[player] = nil
	local p = profiles[player]
	Push:FireClient(player, "boss", nil)
	if ef.samsaraN then
		if won then
			Rebirth.samsaraWon(player, ef.samsaraN)
		elseif not ef.dead then
			Npc.despawn(ef)
		end
		return
	end
	if won and p then
		p.gates[tostring(ef.gateIdx)] = true
		local _, realm = Calc.realm(p)
		Push:FireAllClients("realm", { name = player.DisplayName, realm = realm.name })
		toast(player, "⛩ 관문을 넘었다! 경지 " .. realm.name)
		states[player].dirty = true
		refreshFighter(player)
		Story.check(player)
		local st = states[player]
		if st then
			(st :: any).gateNotified = nil
			Gate.notify(player, p, st)
		end
		pushState(player)
	elseif not ef.dead then
		Npc.despawn(ef)
	end
end

------------------------------------------------------------------------
-- 천층탑: 하늘의 시련장에서 한 층씩. 층의 적을 모두 꺾으면 다음 층 (열 층마다 보스)
-- 쓰러지거나 떨어지거나 나가면 끝. 최고 기록을 넘을 때 다섯 층마다 두루마리
------------------------------------------------------------------------
Tower = {}
local towerSlots: { [number]: Player } = {}
local activeTower: { [Player]: any } = {}

function Tower.start(player: Player, back: Vector3?, mode: any?)
	local nightmare = mode == true or mode == "nightmare"
	local geop = mode == "geop"
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	if activeTower[player] then
		return
	end
	if geop and (p.rebirth or 0) < Config.GEOP.minRebirth then
		toast(player, string.format("☸ 천겁의 길은 %s을(를) 마친 자만 걸을 수 있어요", Config.REBIRTH.names[Config.GEOP.minRebirth]))
		return
	end
	if nightmare and p.towerBest < Config.NIGHTMARE.minTower then
		toast(player, string.format("😈 악몽의 탑은 천층탑 %d층을 넘긴 자만 들어갈 수 있어요 (지금 최고 %d층)", Config.NIGHTMARE.minTower, p.towerBest))
		return
	end
	if activeTrial[player] or activeGate[player] or Maze.active(player) then
		toast(player, "다른 시련 중에는 탑에 오를 수 없어요")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 탑에 오를 수 없어요")
		return
	end
	local slot
	for i = 1, Config.TOWER.slots do
		if not towerSlots[i] then
			slot = i
			break
		end
	end
	if not slot then
		toast(player, "🗼 탑이 붐벼요. 잠시 뒤에 다시 오세요")
		return
	end
	local ok, center = pcall(World.towerArena, slot)
	if not ok then
		warn("[권왕] 천층탑 시련장 오류:", center)
		return
	end
	towerSlots[slot] = player
	Train.stop(player)
	Combat.dismount(f)
	local run: any = { slot = slot, center = center, floor = 0, alive = {}, token = 0, back = back }
	if geop then
		run.geop = true
		local E = Config.geopEnter()
		run.back = run.back or (E + Vector3.new(-14, 4, 0))
	end
	if nightmare then
		run.nm = true
		run.week = Config.nightmareWeek()
		run.curse = Config.nightmareCurse(run.week)
		if p.nmWeek ~= run.week then
			p.nmWeek, p.nmWeekBest = run.week, 0
		end
	end
	activeTower[player] = run
	local char = player.Character
	if char then
		local at = center + Vector3.new(0, 4, Config.TOWER.radius * 0.35) -- 3.99.65판: 넓어져서 0.6 → 0.35 (적까지 너무 멀었다)
		char:PivotTo(CFrame.lookAt(at, Vector3.new(center.X, at.Y, center.Z)))
	end
	f.hp = f.maxHp
	f.chi = (f :: any).chiMax or Config.CHI_MAX
	Combat.sync(f)
	cutscene(player, "tower_first", { at = center })
	Tower.next(player, run)
	-- 단에서 떨어지면 끝. 적이 떨어지면 쓰러뜨린 것으로 친다 (층이 끝나지 않는 일이 없게)
	task.spawn(function()
		while activeTower[player] == run do
			task.wait(0.4)
			local ff = Combat.fighterOfPlayer(player)
			if activeTower[player] == run and ff and not ff.dead and ff.root.Position.Y < center.Y - 30 then
				Tower.ended(player, "fall")
			elseif activeTower[player] == run then
				for ef in pairs(run.alive) do
					if not ef.dead and (not ef.root.Parent or ef.root.Position.Y < center.Y - 30) then
						Combat.kill(ef, ff)
					end
				end
			end
		end
	end)
end

-- 다음 층: 잠깐 숨을 고른 뒤 적이 나타난다
function Tower.next(player: Player, run: any)
	local p = profiles[player]
	if not p then
		return
	end
	local T = Config.TOWER
	run.floor += 1
	run.token += 1
	local floor, token = run.floor, run.token
	local isBoss = floor % T.bossEvery == 0
	-- 3.99.10판: 열 층마다 무대가 바뀌고, 층마다 갈래가 있다 (졸병 떼 · 정예 하나 · 보스)
	local okT, themeName = pcall(World.towerTheme, run.slot, floor)
	local inTen = ((floor - 1) % 10) + 1
	local kind = isBoss and "boss" or (T.swarm and table.find(T.swarm.at, inTen) and "swarm") or (T.elite and table.find(T.elite.at, inTen) and "elite") or "normal"
	local NM = Config.NIGHTMARE
	local GP = Config.GEOP
	if run.nm then
		isBoss = floor % NM.bossEvery == 0
		kind = isBoss and "boss" or kind
	end
	if run.geop then
		isBoss = true
		kind = "boss"
	end
	local affixN = run.geop and math.floor(floor / GP.affixEvery) or 0
	Push:FireClient(player, "tower", { geop = run.geop, affix = affixN, floor = floor, best = run.geop and (p.geopBest or 0) or (run.nm and (p.nmWeekBest or 0) or p.towerBest), boss = isBoss, theme = okT and themeName or nil, kind = kind, nightmare = run.nm, curse = run.curse and (run.curse.icon .. " " .. run.curse.name) or nil, curseDesc = run.curse and run.curse.desc or nil })
	task.delay(floor == 1 and 4 or 2.5, function()
		local f = Combat.fighterOfPlayer(player)
		if activeTower[player] ~= run or run.token ~= token or not f or f.dead then
			return
		end
		local list = {}
		if run.geop then
			-- 천겁: 보스뿐 (스무 겁마다 하나 더), 열 겁마다 호위 둘
			local pool = {}
			for id, def in pairs(Config.Bosses) do
				if not def.hiddenBoss and not def.dummy then
					table.insert(pool, id)
				end
			end
			table.sort(pool)
			local rng = Random.new(floor * 7919)
			for _ = 1, 1 + math.floor(floor / GP.extraBossEvery) do
				table.insert(list, { pool[rng:NextInteger(1, #pool)], true })
			end
			local top = T.bands[#T.bands][2]
			for _ = 1, math.floor(floor / GP.guardsEvery) * 2 do
				table.insert(list, { top[rng:NextInteger(1, #top)], false, 0.8 })
			end
		elseif isBoss then
			local every = run.nm and NM.bossEvery or T.bossEvery
			local id = T.bosses[(math.floor(floor / every) - 1) % #T.bosses + 1]
			table.insert(list, { id, true })
		else
			local pool = T.bands[1][2]
			local nextPool = nil
			for bi, b in ipairs(T.bands) do
				if floor >= b[1] then
					pool = b[2]
					nextPool = T.bands[bi + 1] and T.bands[bi + 1][2] or b[2]
				end
			end
			if kind == "swarm" then
				for _ = 1, T.swarm.n do
					table.insert(list, { pool[math.random(#pool)], false, T.swarm.power })
				end
			elseif kind == "elite" then
				local ep = nextPool or pool
				table.insert(list, { ep[math.random(#ep)], false, T.elite.power, T.elite.hp, true })
			else
				for _ = 1, math.min(5, 2 + math.floor(floor / 8)) do
					table.insert(list, { pool[math.random(#pool)], false })
				end
			end
		end
		-- 악몽의 탑: 적 하나 더, 떼의 저주면 두 배
		if run.nm then
			local cu = run.curse or {}
			local band = list[1] and list[1][1]
			if not isBoss and band then
				for _ = 1, NM.extra do
					table.insert(list, { list[math.random(#list)][1], false, list[1][3], list[1][4], list[1][5] })
				end
			end
			if cu.count and not isBoss then
				local n0 = #list
				for i = 1, n0 * (cu.count - 1) do
					local src = list[(i - 1) % n0 + 1]
					table.insert(list, { src[1], false, src[3], src[4], src[5] })
				end
			end
		end
		-- 층의 세기는 정해져 있다 (누가 오르든 같다)
		local want = run.geop and (Config.realmRefPower(#Config.Realms) * GP.startPower * GP.growth ^ (floor - 1)) or (run.nm and (NM.powerStart * NM.powerGrowth ^ (floor - 1)) or (T.powerStart * T.powerGrowth ^ (floor - 1)))
		for i, item in ipairs(list) do
			local a = i / #list * math.pi * 2
			local at = run.center + Vector3.new(math.cos(a), 0, math.sin(a)) * (T.radius * (item[2] and 0.12 or 0.3))
			local e = Npc.spawn(item[1], item[2], at, "trial")
			if e then
				local ef = e.f :: any
				ef.towerOwner = player
				ef.trialOwner = player
				local cu = run.nm and run.curse or {}
				local w = want * (item[2] and T.bossPower or 1) * (item[3] or 1) * ((not item[2] and cu.power) or 1)
				local k = w / math.max(1, ef.power or 100)
				ef.maxHp = math.max(1, math.floor(ef.maxHp * k * (item[2] and 2.5 or 1) * (item[4] or 1) * (run.nm and NM.hp or 1) * (cu.hp or 1)))
				if cu.dmg then
					ef.dmgMult *= cu.dmg
				end
				if cu.walk and ef.walk then
					ef.walk *= cu.walk
				end
				-- 천겁: 보스는 겁마다 더 질기고, 다섯 겁마다 겁화가 쌓인다
				if run.geop then
					local hpK = (item[2] and (1 + GP.hpPerFloor * (floor - 1)) or 1) * GP.affixHp ^ affixN
					ef.maxHp = math.max(1, math.floor(ef.maxHp * hpK))
					ef.dmgMult *= GP.affixDmg ^ affixN
					if ef.walk then
						ef.walk *= 1 + GP.affixWalk * affixN
					end
				end
				ef.hp = ef.maxHp
				ef.dmgMult *= k
				ef.power = math.floor(w)
				ef.rewardMult = 0.3
				ef.model:SetAttribute("Power", ef.power)
				if run.geop then
					ef.model:SetAttribute("Label", string.format("☸ %d겁 · %s", floor, ef.name))
				else
					ef.model:SetAttribute("Label", string.format(item[5] and "%s%d층 · 정예 %s" or "%s%d층 · %s", run.nm and "😈 " or "", floor, ef.name))
				end
				Combat.sync(ef)
				e.target = f
				run.alive[ef] = true
			end
		end
	end)
end

function Tower.killed(player: Player, ef: any)
	local run = activeTower[player]
	if not run or not run.alive[ef] then
		return
	end
	run.alive[ef] = nil
	if next(run.alive) then
		return
	end
	local p, st = profiles[player], states[player]
	if not p or not st then
		return
	end
	local T = Config.TOWER
	local floor = run.floor
	if run.geop then
		-- 천겁의 길: 처음 넘는 겁마다 천정 · 비급 조각, 다섯 겁마다 두루마리
		local GP = Config.GEOP
		local coins = math.floor(T.coins * floor * 3 * T.coinGrowth ^ math.max(0, floor - 20)) * (Premium.owns(player, "coin2x") and 2 or 1)
		p.coins += coins
		local gems, scrolls, shards = 0, 0, 0
		if floor > (p.geopBest or 0) then
			p.geopBest = floor
			gems = floor * GP.gemsPerFloor * (Premium.owns(player, "gems2x") and 2 or 1)
			shards = math.ceil(floor / GP.shardsPer)
			scrolls = floor % GP.scrollEvery == 0 and math.max(1, math.floor(floor / 5)) or 0
			p.skyGems += gems
			p.shards = (p.shards or 0) + shards
			p.scrolls += scrolls
			local RB = Config.REBIRTH
			for n, need in pairs(RB.geopReq or {}) do
				if floor == need then
					toast(player, string.format("☸ 천겁의 길 %d겁! 이제 %s을(를) 할 수 있다", need, RB.names[n]))
				end
			end
		end
		st.dirty = true
		Push:FireClient(player, "towerClear", { floor = floor, coins = coins, scrolls = scrolls, best = p.geopBest, gems = gems, stats = 0, shards = shards, geop = true })
		pushState(player)
		Tower.next(player, run)
		return
	end
	if run.nm then
		-- 악몽의 탑: 기록은 따로, 이번 주에 다섯 층마다 처음 넘으면 천정 · 두루마리
		local NM = Config.NIGHTMARE
		local coins = math.floor(T.coins * floor * NM.coinMult * T.coinGrowth ^ math.max(0, floor - 30)) * (Premium.owns(player, "coin2x") and 2 or 1)
		p.coins += coins
		local gems, scrolls = 0, 0
		if p.nmWeek ~= run.week then
			p.nmWeek, p.nmWeekBest = run.week, 0
		end
		if floor > (p.nmWeekBest or 0) then
			p.nmWeekBest = floor
			if floor % NM.milestone == 0 then
				gems = floor * NM.gemsPerFloor * (Premium.owns(player, "gems2x") and 2 or 1)
				scrolls = math.max(1, math.floor(floor / 10))
				p.skyGems += gems
				p.scrolls += scrolls
			end
		end
		if floor > (p.nmBest or 0) then
			p.nmBest = floor
		end
		st.dirty = true
		Push:FireClient(player, "towerClear", { floor = floor, coins = coins, scrolls = scrolls, best = p.nmWeekBest, gems = gems, stats = 0, nightmare = true })
		pushState(player)
		Tower.next(player, run)
		return
	end
	-- 2.7.6판: 높은 층은 은자도 가파르게 (50층 3천 · 100층 약 4만 · 120층 약 11만 · 150층 약 45만)
	local coins = math.floor(math.floor(T.coins * floor * T.coinGrowth ^ math.max(0, floor - 50)) * (Premium.owns(player, "coin2x") and 2 or 1))
	p.coins += coins
	local scrolls, gems, stats = 0, 0, 0
	if floor > p.towerBest then
		p.towerBest = floor
		if floor % T.scrollEvery == 0 then
			scrolls += 1
		end
		if floor % T.bossEvery == 0 then
			scrolls += 2
			-- 2.7.6판: 보스 층을 처음 넘으면 그 층 적 몇 마리 몫의 능력치와 천정 (높은 층일수록 많다. 내 수준 적의 2배까지)
			local want = T.powerStart * T.powerGrowth ^ (floor - 1)
			local g = math.min(Config.killGain(want), shareGain(player) * Config.KILL_GAIN.overCap) * T.bestStats * gainMult(p)
			local each = math.max(1, math.floor(g / #Config.Stats))
			for _, sd in ipairs(Config.Stats) do
				addStat(p, sd.id, each)
			end
			stats = each * #Config.Stats
			gems = math.floor(T.bestGems + floor * T.bestGemsPerFloor) * (Premium.owns(player, "gems2x") and 2 or 1)
			p.skyGems += gems
			refreshFighter(player)
		end
		p.scrolls += scrolls
	end
	st.dirty = true
	Push:FireClient(player, "towerClear", { floor = floor, coins = coins, scrolls = scrolls, best = p.towerBest, gems = gems, stats = stats })
	Story.check(player)
	pushState(player)
	Tower.next(player, run)
end

-- reason: "dead" / "fall" / "leave" / "left"
function Tower.ended(player: Player, reason: string)
	local run = activeTower[player]
	if not run then
		return
	end
	activeTower[player] = nil
	run.token += 1
	towerSlots[run.slot] = nil
	for ef in pairs(run.alive) do
		if not ef.dead then
			Npc.despawn(ef)
		end
	end
	run.alive = {}
	if reason == "left" then
		return
	end
	Push:FireClient(player, "tower", nil)
	Push:FireClient(player, "boss", nil)
	local p = profiles[player]
	if p and run.geop then
		toast(player, string.format("☸ 천겁의 길 %d겁까지 걸었어요 (최고 %d겁)", math.max(0, run.floor - 1), p.geopBest or 0))
	elseif p and run.nm then
		toast(player, string.format("😈 악몽의 탑 %d층까지 올랐어요 (이번 주 최고 %d층 · 모든 때 최고 %d층)", math.max(0, run.floor - 1), p.nmWeekBest or 0, p.nmBest or 0))
	elseif p then
		toast(player, string.format("🗼 천층탑 %d층까지 올랐어요 (최고 %d층)", math.max(0, run.floor - 1), p.towerBest))
	end
	if reason ~= "dead" then
		local char = player.Character
		if char then
			-- 들어온 문으로 돌아간다 (천궁의 탑 문으로 들어왔으면 천궁으로)
			local E0 = run.nm and Config.NIGHTMARE.enter or Config.TOWER.enter
			local at = run.back or (E0 + Vector3.new(0, 4, 0) + Vector3.new(-E0.X, 0, -E0.Z).Unit * 22)
			char:PivotTo(CFrame.new(at))
		end
	end
end

function Tower.active(player: Player): any
	return activeTower[player]
end

-- 1.7판: 어디서든 천층탑 입구로 (싸우는 중·시련 중에는 안 된다)
function Tower.teleport(player: Player)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or f.dead then
		return
	end
	if activeTrial[player] or activeGate[player] or activeTower[player] or Maze.active(player) then
		toast(player, "시련 중에는 이동할 수 없어요")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 이동할 수 없어요")
		return
	end
	Train.stop(player)
	Combat.dismount(f)
	local char = player.Character
	if char then
		local E = Config.TOWER.enter
		local at = E + Vector3.new(0, 4, 0) + Vector3.new(-E.X, 0, -E.Z).Unit * 22
		char:PivotTo(CFrame.lookAt(at, Vector3.new(E.X, at.Y, E.Z)))
		Push:FireAllClients("blink", char, at)
	end
	toast(player, "🗼 천층탑 입구로 왔어요 (탑 문 앞에서 T)")
end

------------------------------------------------------------------------
-- 1.7판 구름 미궁: 혼자 들어가는 일곱 방. 방의 적을 다 쓰러뜨리면 다음 다리의 구름 문이 걷힌다
------------------------------------------------------------------------
local activeMaze: { [Player]: any } = {}
local mazeSlots: { [number]: Player } = {}
local mazeRewardAt: { [Player]: number } = {}
local mazeChestHooked: { [number]: boolean } = {}

function Maze.active(player: Player): any
	return activeMaze[player]
end

local function mazePush(player: Player, run: any)
	local M = Config.MAZE
	local room = M.rooms[run.room]
	Push:FireClient(player, "maze", { room = run.room, total = #M.rooms, name = room and room.name or "", kind = room and room.kind or "", cleared = run.cleared })
end

-- 방 하나를 연다: 적이 나타나거나 (함정 방은 함정도), 보물방은 상자가 기다린다
function Maze.room(player: Player, run: any, i: number)
	local M = Config.MAZE
	local room = M.rooms[i]
	local f = Combat.fighterOfPlayer(player)
	if not room or not f or activeMaze[player] ~= run then
		return
	end
	run.room = i
	run.cleared = false
	run.token += 1
	local token = run.token
	run.alive = {}
	mazePush(player, run)
	local c = run.rooms.centers[i]
	if room.kind == "treasure" then
		run.chestOpen = false
		return
	end
	task.delay(1.6, function()
		if activeMaze[player] ~= run or run.token ~= token then
			return
		end
		local list = {}
		if room.kind == "boss" then
			table.insert(list, { room.boss, true })
		else
			for k = 1, room.count or 3 do
				table.insert(list, { room.enemies[(k - 1) % #room.enemies + 1], false })
			end
		end
		local pf = Combat.fighterOfPlayer(player)
		local mine = (pf and (pf :: any).power) or 100
		for k, item in ipairs(list) do
			local a = k / #list * math.pi * 2
			local at = c + Vector3.new(math.cos(a), 0, math.sin(a)) * (item[2] and 0 or M.roomRadius * 0.45)
			local e = Npc.spawn(item[1], item[2], at, "trial")
			if e then
				local ef = e.f :: any
				ef.mazeOwner = player
				ef.trialOwner = player
				local want = mine * M.power * (item[2] and M.bossPower or (room.power or 1))
				local kk = want / math.max(1, ef.power or 100)
				ef.maxHp = math.max(1, math.floor(ef.maxHp * kk * (item[2] and M.bossHp or 1)))
				ef.hp = ef.maxHp
				ef.dmgMult *= kk
				ef.power = math.floor(want)
				ef.rewardMult = 0.3
				ef.model:SetAttribute("Power", ef.power)
				ef.model:SetAttribute("Label", string.format("🌀 %s · %s", room.name, ef.name))
				Combat.sync(ef)
				e.target = pf
				run.alive[ef] = true
			end
		end
		-- 함정 방: 적이 남아 있는 동안 바닥에 원이 차오르고 다 차면 벼락 (서리) 이 떨어진다
		if room.trap then
			local T = M.trap
			task.spawn(function()
				while activeMaze[player] == run and run.token == token and next(run.alive) do
					local me = Combat.fighterOfPlayer(player)
					if not me or me.dead then
						break
					end
					local spots = { Vector3.new(me.root.Position.X, c.Y + 2.4, me.root.Position.Z) }
					for _ = 1, T.count do
						local a, r = math.random() * math.pi * 2, math.random() * M.roomRadius * 0.85
						table.insert(spots, c + Vector3.new(math.cos(a) * r, 2.4, math.sin(a) * r))
					end
					local color = room.color
					for _, at in ipairs(spots) do
						Push:FireClient(player, "skillfx", { kind = "telegraph", at = at, radius = T.radius, time = T.warn, color = color })
					end
					task.wait(T.warn)
					if activeMaze[player] ~= run or run.token ~= token then
						break
					end
					for _, at in ipairs(spots) do
						Push:FireClient(player, "skillfx", { kind = "strike", at = at, radius = T.radius, color = color, fx = room.trap == "ice" and "ice" or nil })
					end
					local now = Combat.fighterOfPlayer(player)
					if now and not now.dead and os.clock() > now.iframeUntil then
						for _, at in ipairs(spots) do
							if Vector3.new(now.root.Position.X - at.X, 0, now.root.Position.Z - at.Z).Magnitude <= T.radius then
								now.hp -= now.maxHp * T.dmg
								Combat.sync(now)
								Push:FireClient(player, "toast", room.trap == "ice" and "❄ 서리 창에 맞았다!" or "⚡ 벼락에 맞았다!")
								if now.hp <= 0 then
									Combat.kill(now, nil)
								end
								break
							end
						end
					end
					task.wait(T.every - T.warn)
				end
			end)
		end
	end)
end

-- 방을 넘었다: 다음 다리의 구름 문을 걷는다. 마지막 방이면 다 넘은 것
function Maze.cleared(player: Player, run: any)
	local M = Config.MAZE
	run.cleared = true
	local gate = run.rooms.gates[run.room]
	if gate then
		World.mazeGate(gate, false)
	end
	if run.room >= #M.rooms then
		Maze.finish(player, run)
		return
	end
	mazePush(player, run)
	Push:FireClient(player, "mazeClear", { room = run.room, name = M.rooms[run.room].name })
end

function Maze.killed(player: Player, ef: any)
	local run = activeMaze[player]
	if not run or not run.alive[ef] then
		return
	end
	run.alive[ef] = nil
	-- 미궁의 적: 보통 처치 몫의 절반만큼 능력치
	local p = profiles[player]
	if p then
		local g = math.min(Config.killGain(ef.power or 100), shareGain(player) * Config.KILL_GAIN.overCap) * Config.MAZE.killGain * (ef.model:GetAttribute("Boss") == true and Config.KILL_GAIN.boss or 1) * gainMult(p) * PassMult.kill(player)
		local each = math.max(1, math.floor(g / #Config.Stats))
		for _, sd in ipairs(Config.Stats) do
			addStat(p, sd.id, each)
		end
		states[player].dirty = true
		refreshFighter(player)
	end
	if not next(run.alive) and not run.cleared then
		Maze.cleared(player, run)
	end
end

function Maze.finish(player: Player, run: any)
	local p, st = profiles[player], states[player]
	local M = Config.MAZE
	if p and st then
		local ready = os.clock() >= (mazeRewardAt[player] or 0)
		p.counts.maze = (p.counts.maze or 0) + 1
		task.defer(Story.check, player)
		local data = { first = ready, gems = 0, coins = 0, scrolls = 0, stats = 0 }
		if ready then
			mazeRewardAt[player] = os.clock() + M.cooldown
			local R = M.reward
			local each = math.max(1, math.floor(shareGain(player) * R.statKills * gainMult(p) / #Config.Stats))
			for _, sd in ipairs(Config.Stats) do
				addStat(p, sd.id, each)
			end
			p.skyGems += R.gems
			p.coins += R.coins
			p.scrolls += R.scrolls
			data.gems, data.coins, data.scrolls, data.stats = R.gems, R.coins, R.scrolls, each * #Config.Stats
			refreshFighter(player)
			Story.check(player)
		else
			data.wait = math.ceil((mazeRewardAt[player] - os.clock()) / 60)
		end
		st.dirty = true
		Push:FireClient(player, "mazeDone", data)
		pushState(player)
	end
	task.delay(4, function()
		if activeMaze[player] == run then
			Maze.ended(player, "done")
		end
	end)
end

-- reason: "done" / "dead" / "fall" / "leave" / "left"
function Maze.ended(player: Player, reason: string)
	local run = activeMaze[player]
	if not run then
		return
	end
	activeMaze[player] = nil
	run.token += 1
	mazeSlots[run.slot] = nil
	for ef in pairs(run.alive) do
		if not ef.dead then
			Npc.despawn(ef)
		end
	end
	run.alive = {}
	if reason == "left" then
		return
	end
	Push:FireClient(player, "maze", nil)
	Push:FireClient(player, "boss", nil)
	if reason ~= "done" then
		toast(player, string.format("🌀 구름 미궁 %d번째 방에서 멈췄어요", run.room))
	end
	if reason ~= "dead" then
		local char = player.Character
		if char and run.back then
			char:PivotTo(CFrame.new(run.back))
		end
	end
end

function Maze.start(player: Player, back: Vector3?, force: boolean?)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	local M = Config.MAZE
	if not p or not st or not f or f.dead or activeMaze[player] then
		return
	end
	if not force and Calc.realm(p) < Config.SKY.realm then
		toast(player, string.format("🌀 구름 미궁은 %s의 경지부터 들어갈 수 있어요", Config.Realms[Config.SKY.realm].name))
		return
	end
	if activeTrial[player] or activeGate[player] or activeTower[player] then
		toast(player, "다른 시련 중에는 들어갈 수 없어요")
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 들어갈 수 없어요")
		return
	end
	local slot
	for i = 1, M.slots do
		if not mazeSlots[i] then
			slot = i
			break
		end
	end
	if not slot then
		toast(player, "🌀 미궁이 붐벼요. 잠시 뒤에 다시 오세요")
		return
	end
	local ok, rooms = pcall(World.mazeRooms, slot)
	if not ok then
		warn("[권왕] 구름 미궁 만들기 오류:", rooms)
		return
	end
	mazeSlots[slot] = player
	for _, g in pairs(rooms.gates) do
		World.mazeGate(g, true)
	end
	-- 보물 상자 (방마다 한 번, 주인만)
	if rooms.chest and not mazeChestHooked[slot] then
		mazeChestHooked[slot] = true
		rooms.chest.Triggered:Connect(function(who: Player)
			local r = activeMaze[who]
			local pp = profiles[who]
			if not r or r.slot ~= slot or not pp or r.chestOpen or M.rooms[r.room].kind ~= "treasure" then
				return
			end
			r.chestOpen = true
			pp.skyGems += M.chest.gems
			pp.coins += M.chest.coins
			states[who].dirty = true
			toast(who, string.format("🎁 보물 상자: 💎 %d  💰 %s", M.chest.gems, Config.formatNumber(M.chest.coins)))
			pushState(who)
			Maze.cleared(who, r)
		end)
	end
	Train.stop(player)
	Combat.dismount(f)
	local run = { slot = slot, rooms = rooms, room = 0, alive = {}, token = 0, cleared = false, back = back or (Config.SKY.islands[1].at + Vector3.new(0, 5, 30)) }
	activeMaze[player] = run
	local c1 = rooms.centers[1]
	local char = player.Character
	if char then
		local at = c1 + Vector3.new(0, 4, -Config.MAZE.roomRadius * 0.6)
		char:PivotTo(CFrame.lookAt(at, Vector3.new(c1.X, at.Y, c1.Z + 100)))
	end
	f.hp = f.maxHp
	f.chi = (f :: any).chiMax or Config.CHI_MAX
	Combat.sync(f)
	Maze.room(player, run, 1)
	-- 걸어서 다음 방에 들어서면 그 방이 열린다. 떨어지면 끝, 적이 떨어지면 쓰러뜨린 것으로
	task.spawn(function()
		local base = rooms.centers[1]
		while activeMaze[player] == run do
			task.wait(0.4)
			local ff = Combat.fighterOfPlayer(player)
			if activeMaze[player] ~= run then
				break
			end
			if ff and not ff.dead and ff.root.Position.Y < base.Y - 30 then
				Maze.ended(player, "fall")
				break
			end
			for ef in pairs(run.alive) do
				if not ef.dead and (not ef.root.Parent or ef.root.Position.Y < base.Y - 30) then
					Combat.kill(ef, ff)
				end
			end
			local nextC = rooms.centers[run.room + 1]
			if ff and run.cleared and nextC and Vector3.new(ff.root.Position.X - nextC.X, 0, ff.root.Position.Z - nextC.Z).Magnitude < Config.MAZE.roomRadius - 6 then
				Maze.room(player, run, run.room + 1)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 심법 뽑기: 두루마리를 먼저 쓰고 없으면 은자. 같은 심법이 더 높은 등급으로 나오면 바뀐다
------------------------------------------------------------------------
local Manual = {}

local function rollRarity(p: Profile): number
	local D = Config.MANUAL_DRAW
	if p.pity + 1 >= D.pity then
		local r = math.random()
		return r < 0.02 and 6 or (r < 0.12 and 5 or 4)
	end
	local r, acc = math.random(), 0
	for i, R in ipairs(Config.MANUAL_RARITY) do
		acc += R.rate
		if r < acc then
			return i
		end
	end
	return 1
end

-- 2.6판: quiet = 자동 뽑기 (연출 없이 요약만)
function Manual.draw(player: Player, nArg: any, quiet: any)
	local p, st = profiles[player], states[player]
	if not p or not st then
		return
	end
	local D = Config.MANUAL_DRAW
	local n = tonumber(nArg) == 10 and 10 or 1
	local useScroll = math.min(p.scrolls, n)
	local each = Config.manualCoins((Calc.realm(p)))
	local coinCost = (n - useScroll) * each
	if p.coins < coinCost then
		toast(player, string.format("은자가 부족해요 (두루마리가 없으면 한 번에 💰 %s)", Config.formatNumber(each)))
		if quiet then
			Push:FireClient(player, "manualAuto", { stop = true })
		end
		return
	end
	p.scrolls -= useScroll
	p.coins -= coinCost
	local results = {}
	for _ = 1, n do
		local r = rollRarity(p)
		p.pity = r >= 4 and 0 or p.pity + 1
		local m = Config.MANUALS[math.random(#Config.MANUALS)]
		local had = p.manuals[m.id]
		local res: any = { id = m.id, r = r }
		if had and had >= r then
			res.refund = D.refund * r
			p.coins += res.refund
		else
			res.up = had ~= nil
			p.manuals[m.id] = r
			-- 빈 칸이 있으면 바로 끼운다
			if not table.find(p.equip, m.id) and #p.equip < Config.manualSlots(Premium.owns(player, "slot4")) then
				table.insert(p.equip, m.id)
			end
		end
		table.insert(results, res)
	end
	st.dirty = true
	refreshFighter(player)
	if quiet == true then
		local counts, best, ups = {}, 1, 0
		for i = 1, #Config.MANUAL_RARITY do
			counts[i] = 0
		end
		for _, res in ipairs(results) do
			counts[res.r] += 1
			best = math.max(best, res.r)
			if not res.refund then
				ups += 1
			end
		end
		Push:FireClient(player, "manualAuto", { counts = counts, best = best, ups = ups, n = n })
	else
		Push:FireClient(player, "manualDraw", results)
	end
	pushState(player)
end

function Manual.equip(player: Player, id: any, on: boolean)
	local p, st = profiles[player], states[player]
	if not p or not st or type(id) ~= "string" or not p.manuals[id] then
		return
	end
	local i = table.find(p.equip, id)
	if on and not i then
		if #p.equip >= Config.manualSlots(Premium.owns(player, "slot4")) then
			toast(player, Premium.owns(player, "slot4") and "심법 칸이 가득 찼어요. 하나를 빼고 끼우세요" or "심법 칸이 가득 찼어요. 하나를 빼고 끼우세요 (📜 넷째 칸 게임패스로 한 칸 더)")
			return
		end
		table.insert(p.equip, id)
	elseif not on and i then
		table.remove(p.equip, i)
	end
	st.dirty = true
	refreshFighter(player)
	pushState(player)
end

Train = {}

function Train.start(player: Player, info: any, hard: boolean?)
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not st or not f or f.dead then
		return
	end
	Combat.dismount(f)
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 수련할 수 없어요")
		return
	end
	local kindInfo = Config.Training[info.kind]
	local realmIdx = Calc.realm(p)
	if kindInfo and kindInfo.realm and realmIdx < kindInfo.realm then
		toast(player, string.format("%s %s은(는) 경지 %s부터 할 수 있어요", kindInfo.icon, kindInfo.name, Config.Realms[kindInfo.realm].name))
		return
	end
	-- 심마 대련: 마음속의 마귀를 불러내 싸운다 (이기면 모든 능력치)
	if kindInfo and kindInfo.fight then
		local t = os.clock()
		if t - (st.simmaAt or 0) < 60 then
			toast(player, string.format("👁 심마가 아직 가라앉지 않았어요 (%d초)", math.ceil(60 - (t - st.simmaAt))))
			return
		end
		st.simmaAt = t
		local e = Npc.spawn("simma", false, info.pos + Vector3.new(0, 0, -14), "simma")
		if e then
			(e.f :: any).simmaOwner = player
			e.target = f
			Push:FireAllClients("simma", e.f.model)
			toast(player, "👁 심마가 형체를 얻었다! 이기면 모든 능력치가 크게 오른다")
		end
		return
	end
	if hard and realmIdx < Config.HARD_TRAIN.realm then
		toast(player, string.format("🔥 강화 수련은 경지 %s부터 할 수 있어요", Config.Realms[Config.HARD_TRAIN.realm].name))
		return
	end
	st.training = { kind = info.kind, index = info.index, pos = info.pos, hard = hard == true }
	st.ringIdx = 1
	if info.kind ~= "bamboo" then
		local char = player.Character
		local at = info.pos + Vector3.new(0, 3.5, info.kind == "waterfall" and 0 or 5)
		if char then
			char:PivotTo(CFrame.lookAt(at, Vector3.new(info.pos.X, at.Y, info.pos.Z) + (info.kind == "waterfall" and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 0))))
		end
		f.walk = 0
	end
	Push:FireClient(player, "train", { kind = info.kind, rings = info.kind == "bamboo" and W.rings or nil, hard = hard == true })
	Push:FireAllClients("trainPose", f.model, info.kind)
	pushState(player)
end

function Train.stop(player: Player)
	local st = states[player]
	local f = Combat.fighterOfPlayer(player)
	if not st or not st.training then
		return
	end
	st.training = nil
	if f then
		Push:FireAllClients("trainPose", f.model, nil)
	end
	refreshFighter(player)
	Push:FireClient(player, "train", nil)
	pushState(player)
end

-- grade: "perfect" / "good" / "miss", 경공은 ring 번호
function Train.hit(player: Player, grade: any, ringArg: any)
	local p, st = profiles[player], states[player]
	if not p or not st or not st.training then
		return
	end
	local t = os.clock()
	if t - st.trainAt < Config.TRAIN_COOLDOWN then
		return
	end
	local kind = st.training.kind
	local info = Config.Training[kind]
	local gain = 0
	if kind == "bamboo" then
		local idx = math.floor(tonumber(ringArg) or 0)
		local pos = W.rings[idx]
		local f = Combat.fighterOfPlayer(player)
		if not pos or not f or idx ~= st.ringIdx or (f.root.Position - pos).Magnitude > 12 then
			return
		end
		st.ringIdx = idx % #W.rings + 1
		gain = info.base * 2
	else
		if grade == "perfect" then
			gain = info.base * 2
		elseif grade == "good" then
			gain = info.base
		else
			gain = 0
		end
	end
	st.trainAt = t
	if gain <= 0 then
		Push:FireClient(player, "trained", { stat = info.stat, gain = 0, grade = grade })
		return
	end
	-- 경지가 오를수록, 소환단을 먹었으면 더 많이
	local idx = Calc.realm(p)
	local mult = Config.trainMult(idx) * (p.elixirUntil > os.time() and 2 or 1) * (st.training.hard and Config.HARD_TRAIN.mult or 1) * PassMult.train(player) * gainMult(p) * Calc.perk(p, "train")
	local amount = math.max(1, math.floor(gain * mult + 0.5))
	local beforeIdx = idx
	if info.gains then
		-- 여러 능력치가 함께 오르는 수련
		local got = 0
		for stat, k in pairs(info.gains) do
			local d = addStat(p, stat, math.max(1, math.floor(gain * k * mult + 0.5)))
			if stat == info.stat then
				got = d
			end
		end
		amount = got
	else
		amount = addStat(p, info.stat, amount)
	end
	if amount <= 0 and Calc.gateNext(p) then
		toast(player, "⛩ 관문을 넘어야 능력치가 더 올라요 (능력치 창 → 관문 도전)")
	end
	st.dirty = true
	local afterIdx, realm = Calc.realm(p)
	Push:FireClient(player, "trained", { stat = info.stat, gain = amount, grade = grade, total = p.stats[info.stat], ring = st.ringIdx })
	if afterIdx > beforeIdx then
		Push:FireAllClients("realm", { name = player.DisplayName, realm = realm.name })
	end
	Gate.notify(player, p, st)
	Story.event(player, "train")
	refreshFighter(player)
	if st.training and kind ~= "bamboo" then
		local f = Combat.fighterOfPlayer(player)
		if f then
			f.walk = 0
		end
	end
	pushState(player)
end

-- 수련 자리를 벗어나면 끝 (경공은 숲을 벗어나면)
task.spawn(function()
	while true do
		task.wait(0.5)
		for player, st in pairs(states) do
			local tr = st.training
			local f = Combat.fighterOfPlayer(player)
			if tr and f then
				local limit = tr.kind == "bamboo" and 140 or 12
				if (Vector3.new(f.root.Position.X, 0, f.root.Position.Z) - Vector3.new(tr.pos.X, 0, tr.pos.Z)).Magnitude > limit or f.combatUntil > os.clock() then
					Train.stop(player)
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- 시험용 (테스트 계정)
------------------------------------------------------------------------
local function testAction(player: Player, p: Profile, action: string, arg: any)
	local f = Combat.fighterOfPlayer(player)
	if action == "testCoins" then
		p.coins += math.clamp(tonumber(arg) or 1000, 0, 1e9)
	elseif action == "testStats" then
		for _, s in ipairs(Config.Stats) do
			p.stats[s.id] += math.clamp(tonumber(arg) or 100, 0, 1e11)
		end
		-- 테스트: 닿은 경지까지 관문도 모두 넘긴다
		for i = Config.GATE.from, Config.realmOf(Calc.total(p), Config.realmCap(p.rebirth)) do
			p.gates[tostring(i)] = true
		end
	elseif action == "testAwakenTp" then
		if f then
			f.root.CFrame = CFrame.new(Config.AWAKEN_MASTER.at + Vector3.new(0, 4, 18))
			toast(player, "🔥 " .. Config.AWAKEN_MASTER.name .. " (상급 수련장)")
		end
	elseif action == "testRebirthReady" then
		-- 테스트: 지금 열린 끝 경지까지 능력치를 채우고 관문도 넘긴다 (바로 환생할 수 있게)
		local cap = Config.realmCap(p.rebirth)
		local each = math.ceil(Config.Realms[cap].need / #Config.Stats) + 1
		for _, s in ipairs(Config.Stats) do
			p.stats[s.id] = math.max(p.stats[s.id], each)
		end
		for i = Config.GATE.from, cap do
			p.gates[tostring(i)] = true
		end
		-- 3.99.50판: 일곱째 · 여덟째 환생에 필요한 천겁의 길도 채운다
		local gq = Config.REBIRTH.geopReq and Config.REBIRTH.geopReq[p.rebirth + 1]
		if gq then
			p.geopBest = math.max(p.geopBest or 0, gq)
		end
		toast(player, "♻ 환생 준비 완료 (" .. Config.Realms[cap].name .. ")")
	elseif action == "testRebirthPlus" or action == "testRebirthMax" then
		-- 3.99.50판 테스트: 환생 횟수를 바로 올린다 (+1 또는 끝인 8번까지). 천겁의 길 기록도 맞춘다
		local RB = Config.REBIRTH
		p.rebirth = action == "testRebirthMax" and RB.max or math.min(RB.max, (p.rebirth or 0) + 1)
		for n, need in pairs(RB.geopReq or {}) do
			if p.rebirth >= n then
				p.geopBest = math.max(p.geopBest or 0, need)
			end
		end
		refreshFighter(player)
		toast(player, string.format("♻ 환생 %d번 (끝 %d번)", p.rebirth, RB.max))
	elseif action == "testSamsaraReady" then
		-- 테스트: 환생이 없으면 한 번 환생한 것으로, 능력치를 윤회의 시련 경지까지 채운다
		if p.rebirth <= p.samsara and p.rebirth < Config.REBIRTH.max then
			p.rebirth += 1
		end
		local need = Config.SAMSARA.realm
		local each = math.ceil(Config.Realms[need].need / #Config.Stats) + 1
		for _, s in ipairs(Config.Stats) do
			p.stats[s.id] = math.max(p.stats[s.id], each)
		end
		for i = Config.GATE.from, need do
			p.gates[tostring(i)] = true
		end
		refreshFighter(player)
		toast(player, "☯ 윤회의 시련 준비 완료 (환생 " .. p.rebirth .. " · 넘은 시련 " .. p.samsara .. ")")
	elseif action == "testPerkPoints" then
		-- 테스트: 넘은 시련 수를 환생 수만큼 채운다 (공덕이 모두 쌓인다)
		p.rebirth = Config.REBIRTH.max
		p.samsara = Config.REBIRTH.max
		toast(player, "♻ 공덕 " .. Config.perkPoints(p.rebirth, p.samsara))
	elseif action == "testRebirthReset" then
		p.rebirth = 0
		p.perks = {}
		p.samsara = 0
		p.ach = {}
		p.title = nil
		toast(player, "♻ 환생·업적 기록을 지웠어요")
	elseif action == "testGateReset" then
		p.gates = {}
		toast(player, "⛩ 관문 기록을 지웠어요")
	elseif action == "testMats" then
		-- 테스트: 천상 재료를 넉넉히
		for _, M in ipairs(Config.SKY_MATS) do
			p.mats[M.id] = (p.mats[M.id] or 0) + 50
		end
		toast(player, "🧪 천상 재료 +50씩")
	elseif action == "testMastery" then
		if p.style ~= "" then
			local m = Calc.mastery(p, p.style)
			m.lv = Config.MASTERY_MAX
			m.xp = 0
		end
	elseif action == "testChi" then
		-- 켜고 끄는 스위치: 켜 두면 내공이 늘 가득, 기술 쿨이 없다
		if arg == "on" then
			TEST_INF[player] = true
		elseif arg == "off" then
			TEST_INF[player] = nil
		else
			TEST_INF[player] = not TEST_INF[player] or nil
		end
		if f then
			f.chi = (f :: any).chiMax or Config.CHI_MAX
			f.cds = {}
			f.model:SetAttribute("TestInf", TEST_INF[player] == true)
		end
		toast(player, TEST_INF[player] and "🌀 내공 무한·쿨 없음: 켜짐" or "🌀 내공 무한·쿨 없음: 꺼짐")
	elseif action == "testHeal" then
		if f then
			f.hp = f.maxHp
			f.posture = 0
		end
	elseif action == "testBoss" then
		if f then
			Npc.spawn(type(arg) == "string" and Config.Bosses[arg] and arg or "heukho", true, f.root.Position + Combat.look(f) * 30, "test")
		end
	elseif action == "testEnh" then
		-- 3.41판 테스트: 지금 권법 (게임패스 권법) 의 강화 단계를 바로 정한다
		local sd = Config.STYLE_BY_ID[p.style]
		if sd and sd.enh then
			local enhT: any = p.enh
			enhT[sd.id] = math.clamp(math.floor(tonumber(arg) or 0), 0, Config.ENH.max)
			refreshFighter(player)
			toast(player, string.format("🧪 %s +%d (테스트)", sd.name, (p.enh :: any)[sd.id]))
		else
			toast(player, "게임패스 권법 (구미호권 · 흑염마검장) 을 든 채로 쓰세요")
		end
	elseif action == "testShards" then
		p.shards = (p.shards or 0) + 100
		toast(player, "🧩 비급 조각 +100 (테스트)")
	elseif action == "testPremium" then
		-- 테스트: 로벅스 상품을 써 보기 (진짜 구매 아님)
		if type(arg) == "string" and Config.PREMIUM_BY_ID[arg] then
			Premium.grant(player, arg)
			toast(player, "💎 테스트로 켰어요: " .. Config.PREMIUM_BY_ID[arg].name)
		end
	elseif action == "testRigCheck" then
		-- 3.33.1판 몸 점검: 가장 가까운 적의 몸 구조를 검사해 출력창에 자세히 적고 화면에 요약한다
		-- (관절 Part0·Part1 · C0·C1 정합 · 같은 이름 부위 중복 · PrimaryPart · 용접 · 겹친 모델)
		if f then
			local best: any, bd = nil, 1e9
			for _, e in ipairs(Npc.list) do
				local d = (e.f.root.Position - f.root.Position).Magnitude
				if d < bd and e.f.root.Parent then
					best, bd = e, d
				end
			end
			if not best then
				toast(player, "🔍 가까운 적이 없어요")
			else
				local m: Model = best.f.model
				local names: { [string]: number } = {}
				local joints, bad, welds, missing = 0, 0, 0, 0
				local report = { string.format("[몸 점검] %s (%s) 몸집 %s 거리 %.0f", best.def.name, tostring(best.typeId), tostring(best.def.scale or 1), bd) }
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") and d.Parent == m then
						names[d.Name] = (names[d.Name] or 0) + 1
					elseif d:IsA("WeldConstraint") then
						welds += 1
					elseif d:IsA("Motor6D") then
						joints += 1
						local p0, p1 = d.Part0, d.Part1
						if not p0 or not p1 then
							missing += 1
							table.insert(report, "  관절 끊김: " .. d.Name)
						else
							local want = p0.CFrame * d.C0 * d.Transform * d.C1:Inverse()
							local err = (want.Position - p1.Position).Magnitude
							if err > 0.2 then
								bad += 1
								table.insert(report, string.format("  어긋난 관절 %s: %.2f칸 (%s → %s)", d.Name, err, p0.Name, p1.Name))
							end
						end
					end
				end
				local dups = {}
				for n, c in pairs(names) do
					if c > 1 then
						table.insert(dups, n .. "×" .. c)
					end
				end
				local nested = 0
				for _, d in ipairs(m:GetChildren()) do
					if d:IsA("Model") and d.Name ~= "Weapon" then
						nested += 1
						table.insert(report, "  안에 든 모델: " .. d.Name)
					end
				end
				table.insert(report, string.format("  관절 %d (어긋남 %d · 끊김 %d) · 용접 %d · 겹친 이름 %s · PrimaryPart %s · 안의 모델 %d", joints, bad, missing, welds, #dups > 0 and table.concat(dups, ",") or "없음", m.PrimaryPart and m.PrimaryPart.Name or "없음", nested))
				print(table.concat(report, "\n"))
				toast(player, string.format("🔍 %s: 관절 %d · 어긋남 %d · 끊김 %d · 겹친 이름 %d (출력창에 자세히)", best.def.name, joints, bad, missing, #dups))
				-- 3.33.2판: 출력창을 안 열어도 화면에서 바로 읽을 수 있게 대화창으로도 보여 준다 (어긋난 관절 이름과 칸 수 · 몸에 든 부위 · 크기)
				local show = {}
				for i = 1, math.min(#report, 5) do
					table.insert(show, report[i])
				end
				local hum = m:FindFirstChildOfClass("Humanoid")
				table.insert(show, string.format("HipHeight %.2f · 뿌리 높이 %.2f", hum and hum.HipHeight or -1, best.f.root.Position.Y))
				Push:FireClient(player, "dialog", { who = "🔍 몸 점검", title = tostring(best.typeId), text = table.concat(show, "\n") })
			end
		end
	elseif action == "testDummy" then
		if f then
			-- 3.27.7판: 앞에 목인 셋을 땅 위에 나란히 세운다 (예전엔 한 개, 허공이면 떨어졌다)
			local look = Combat.look(f)
			local right = Vector3.new(-look.Z, 0, look.X)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { f.model }
			local made = 0
			for _, off in ipairs({ -8, 0, 8 }) do
				local at = f.root.Position + look * 12 + right * off
				local hit = workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), rp)
				if hit then
					at = hit.Position
				else
					at = Vector3.new(at.X, f.root.Position.Y - 3, at.Z)
				end
				local ok, e = pcall(Npc.spawn, "dummy", false, at + Vector3.new(0, 3, 0), "test")
				if ok and e then
					made += 1
				end
			end
			toast(player, made > 0 and ("🪵 목인 " .. made .. "개를 세웠어요") or "목인을 세우지 못했어요")
		end
	elseif action == "testClear" then
		-- 테스트로 부른 적·목인을 모두 치운다
		for i = #Npc.list, 1, -1 do
			local e = Npc.list[i]
			-- 3.27.8판: 목인은 치우지 않는다 (적만 치운다)
			if e.region == "test" and not (e.def :: any).dummy then
				Npc.despawn(e.f)
			end
		end
		-- 진행 중인 시험·각성 시련도 거둔다
		Trial.ended(player, false)
		Gate.ended(player, false)
		Tower.ended(player, "leave")
	elseif action == "testScrolls" then
		local add = tonumber(arg) == 100 and 100 or 10
		p.scrolls += add
		toast(player, "📜 두루마리 +" .. add)
	elseif action == "testManualRarity" then
		-- 2.6판: 모든 심법을 한 등급으로 (다른 등급 체험)
		local r = math.clamp(math.floor(tonumber(arg) or 1), 1, #Config.MANUAL_RARITY)
		for _, m in ipairs(Config.MANUALS) do
			p.manuals[m.id] = r
		end
		for _, m in ipairs(Config.MANUALS) do
			if #p.equip >= Config.manualSlots(Premium.owns(player, "slot4")) then
				break
			end
			if not table.find(p.equip, m.id) then
				table.insert(p.equip, m.id)
			end
		end
		refreshFighter(player)
		toast(player, string.format("📜 모든 심법이 [%s] 등급으로", Config.MANUAL_RARITY[r].name))
	elseif action == "testPvp" then
		-- 비무 승리를 백 승 바로 앞까지 (한 번 더 이기면 무쌍신권)
		p.pvpWins = math.max(p.pvpWins, Config.PVP_STYLE.wins - 1)
		toast(player, string.format("⚔ 비무 %d승 (한 번 더 이기면 무쌍신권)", p.pvpWins))
	elseif action == "testTower" then
		-- 천층탑: 지금 층의 적을 걷고 다음 보스 층 바로 앞으로
		local run = Tower.active(player)
		if run and arg == "clear" then
			-- 지금 층의 적을 모두 쓰러뜨린다 (층 돌파 확인)
			for ef in pairs(run.alive) do
				if not ef.dead then
					Combat.kill(ef, f)
				end
			end
		elseif run then
			for ef in pairs(run.alive) do
				if not ef.dead then
					Npc.despawn(ef)
				end
			end
			run.alive = {}
			run.floor = math.max(run.floor, (math.floor(run.floor / Config.TOWER.bossEvery) + 1) * Config.TOWER.bossEvery - 1)
			Tower.next(player, run)
		else
			toast(player, "천층탑 안에서 쓰세요")
		end
	elseif action == "testQuestSkip" then
		MiniQuest.skip(player)
	elseif action == "testPvpUnlock" then
		p.pvpUnlocked = true
		toast(player, "⚔ PvP 끄기를 열었어요")
	elseif action == "testGems" then
		p.skyGems += 1000
		toast(player, "💠 천정 +1000")
	elseif action == "testMeteor" then
		_G.KwonMeteorNow = true
	elseif action == "testMaze" then
		Maze.start(player, nil, true)
	elseif action == "testMazeSkip" then
		-- (시험용) 지금 미궁 방의 적을 모두 쓰러뜨린다
		local run = Maze.active(player)
		if run and f then
			for ef in pairs(run.alive) do
				if not ef.dead then
					Combat.kill(ef, f)
				end
			end
		end
	elseif action == "testRaidKill" then
		-- (시험용) 지금 레이드 보스를 내 몫 절반으로 쓰러뜨린다
		local c = Raid.cur
		if c and f then
			c.dmg[player] = (c.dmg[player] or 0) + c.f.maxHp * 0.5
			Combat.kill(c.f, f)
		end
	elseif action == "testRaid" then
		_G.KwonRaidNow = true
		toast(player, "⚔ 곧 천겁이 내려와요 (천상계에 있어야 해요)")
	elseif action == "testSky" then
		-- 천상계로 바로 (경지와 상관없이)
		if f then
			Combat.dismount(f)
			f.root.CFrame = CFrame.new(Config.SKY.islands[1].at + Vector3.new(0, 5, 30))
			toast(player, "☁ 천상계 · 천궁")
		end
	elseif action == "testSeen" then
		p.seen = {}
		toast(player, "🎬 컷씬 기록을 지웠어요")
	elseif action == "testTime" then
		if arg == "freeze" then
			toast(player, World.toggleClockFreeze() and "⏸ 시간이 멈췄어요" or "▶ 시간이 다시 흘러요")
		elseif arg == "+3" then
			World.setClock(World.clockHour() + 3)
		else
			World.setClock(tonumber(arg) or 12)
		end
	elseif action == "testEnemy" then
		if f then
			local id = type(arg) == "string" and Config.Enemies[arg] and arg or "bandit"
			Npc.spawn(id, false, f.root.Position + Combat.look(f) * 18, "test")
		end
	elseif action == "testDie" then
		if f then
			Combat.kill(f, nil)
		end
	elseif action == "testStory" then
		Story.advance(player)
		Story.accept(player) -- 테스트는 바로 받는다
	elseif action == "testTrial" then
		if activeTrial[player] then
			Trial.ended(player, true)
		end
		for id in pairs(Config.MASTERS) do
			p.found[id] = true
			p.trials[id] = true
		end
	elseif action == "testTp" then
		-- 다음 사부에게 순간이동
		if f then
			local st = states[player]
			st.tpIdx = ((st.tpIdx or 0) :: number) % #Config.Styles + 1
			local m = Config.MASTERS[Config.Styles[st.tpIdx].id]
			if m then
				f.root.CFrame = CFrame.new(m.at + Vector3.new(0, 4, 12))
				toast(player, "🌀 " .. m.region .. " · " .. m.name)
			end
		end
	elseif action == "testHell" then
		-- 3.21판: 지옥 입구 테스트: 환생 3으로 맞추고 지상 희미한 풀 곁으로 (은자도 채워 준다)
		if f then
			local H = Config.HELL
			p.rebirth = math.max(p.rebirth or 0, H.rebirth)
			p.coins = math.max(p.coins, H.cost)
			f.root.CFrame = CFrame.new(H.grass + Vector3.new(0, 6, -22))
			toast(player, "🕳 남동쪽 세상 끝 · 희미한 풀을 밟아 보세요 (환생 3 이상)")
		end
	elseif action == "testHellWorld" then
		-- 3.22판: 지옥 황천 나루로 바로 (환생 3으로 맞춘다)
		if f then
			p.rebirth = math.max(p.rebirth or 0, Config.HELL.rebirth)
			f.root.CFrame = CFrame.new(Config.HELL.zones[1].at + Vector3.new(0, 5, 70))
			toast(player, "🔥 지옥 · 황천 나루")
		end
	elseif action == "testEdgeTp" then
		-- 3.15판: 세상 끝 벼랑 위 (무너지는 돌길 앞)
		if f then
			local E = Config.EGGS.edge
			f.root.CFrame = CFrame.new(E.cliff + Vector3.new(0, 44, 60))
			toast(player, "🌫 세상 끝 벼랑 · 앞의 무너지는 돌길을 건너 숨은 정원으로")
		end
	elseif action == "testSinCave" then
		-- 신의 동굴로 (은자·환생 조건 없이)
		if W.sin and f then
			p.seen["sin_paid"] = true
			f.root.CFrame = CFrame.lookAt(Config.SINROAD.room + Vector3.new(0, 5, 52), Config.SINROAD.room + Vector3.new(0, 5, 0))
			for _, id in ipairs(Config.SIN_NEED) do
				p.seen["sin_off_" .. id] = nil
			end
			for i = 1, 3 do
				p.seen["sin_slot" .. i] = nil
			end
			W.sin.reset()
			toast(player, "🌑 신의 동굴 (극 권법 셋을 얻고 하나씩 장착해 대좌에 기운을 보내세요)")
		end
	elseif action == "testSinRite" then
		-- 신 삼재권 얻는 컷씬 보기 (이미 얻었어도 다시 본다)
		Sin.rite(player, true)
	elseif action == "testStyle" then
		-- 권법 테스트: 어떤 권법이든 (숨은 것도) 바로 익혀 숙련 최대로 쓴다
		local sd = type(arg) == "string" and Config.STYLE_BY_ID[arg]
		if sd then
			p.styles[sd.id] = true
			p.style = sd.id
			local m = Calc.mastery(p, sd.id)
			m.lv = Config.MASTERY_MAX
			m.xp = 0
			if f then
				f.chi = (f :: any).chiMax or Config.CHI_MAX
			end
			Push:FireClient(player, "learned", { style = sd.id, hidden = sd.hidden == true })
		end
	elseif action == "testSlayerTp" then
		-- 3.101판: 낙신대로 (단 앞)
		if f and Config.SLAYER then
			f.root.CFrame = CFrame.new(Config.SLAYER.at + Vector3.new(0, 5, 90))
		end
	elseif action == "testTitanTp" then
		-- 3.100판: 거신의 유적으로 (발 쪽 계단 앞)
		if f and Config.TITAN then
			f.root.CFrame = CFrame.new(Config.TITAN.at + Vector3.new(0, 5, 100))
			toast(player, "🗿 거신의 유적")
		end
	elseif action == "testShowStyle" then
		-- 3.99.94판 기술 전시관: 권법을 조용히 바꿔 든다 (배우는 연출 없이). 내공 무한 · 쿨 없음도 켠다
		local sd = type(arg) == "string" and Config.STYLE_BY_ID[arg]
		if sd then
			p.styles[sd.id] = true
			p.style = sd.id
			local m = Calc.mastery(p, sd.id)
			m.lv = Config.MASTERY_MAX
			m.xp = 0
			TEST_INF[player] = true
			if f then
				f.chi = (f :: any).chiMax or Config.CHI_MAX
				f.cds = {}
				f.model:SetAttribute("TestInf", true)
			end
		end
	elseif action == "testTrainTp" then
		-- 수련 자리로 순간이동
		if f and type(arg) == "string" then
			for _, spot in ipairs(Config.TrainingSpots) do
				if spot.kind == arg then
					f.root.CFrame = CFrame.lookAt(spot.at + Vector3.new(0, 5, 7), spot.at + Vector3.new(0, 5, 0))
					local t = Config.Training[arg]
					toast(player, "🌀 " .. (t and (t.icon .. " " .. t.name) or arg))
					break
				end
			end
		end
	elseif action == "testSecretMaster" then
		-- 숨은 사부 곁으로
		if f then
			local m = Config.MASTERS[type(arg) == "string" and arg or "gaecheon"] or Config.MASTERS.gaecheon
			f.root.CFrame = CFrame.new(m.at + Vector3.new(0, 4, 10))
			toast(player, "🧭 " .. m.name .. " (" .. m.region .. ")")
		end
	elseif action == "testBreak" then
		if p.style ~= "" then
			p.gradeUp[p.style] = #Config.BREAKTHROUGH
		end
	elseif action == "testSecret" then
		-- 시크릿 테스트: 숨은 권법을 진짜 길로 얻어 본다
		if arg == "fragment" then
			for i = 1, #Config.Fragments do
				if not p.fragments[tostring(i)] then
					p.fragments[tostring(i)] = true
					local n = countKeys(p.fragments)
					Push:FireClient(player, "fragment", { n = n, total = #Config.Fragments })
					if n >= #Config.Fragments then
						grantStyle(player, "mugeuk", true)
					end
					Story.event(player, "fragment")
					break
				end
			end
		elseif arg == "fragmentTp" then
			for i, fr in ipairs(Config.Fragments) do
				if not p.fragments[tostring(i)] and f then
					f.root.CFrame = CFrame.new(fr.at + Vector3.new(0, 4, 8))
					toast(player, "📖 비급 조각: " .. (fr.hint or ""))
					break
				end
			end
		elseif arg == "mugeuk" then
			for i = 1, #Config.Fragments do
				p.fragments[tostring(i)] = true
			end
			Push:FireClient(player, "fragment", { n = #Config.Fragments, total = #Config.Fragments })
			grantStyle(player, "mugeuk", true)
		elseif arg == "hyeolma" then
			grantStyle(player, "hyeolma", true)
		elseif arg == "pacheon" then
			grantStyle(player, "pacheon", true)
		elseif arg == "lock" then
			-- 숨은 권법을 다시 잠근다 (처음부터 다시 얻어 보기)
			p.styles.mugeuk = nil :: any
			p.styles.hyeolma = nil :: any
			p.styles.gaecheon = nil :: any
			p.styles.pacheon = nil :: any
			p.styles.taecho = nil :: any
			p.styles.ilwol = nil :: any
			p.styles.yeonggeop = nil :: any
			p.trials.yeonggeop = nil :: any
			p.styles.musang = nil :: any
			p.styles.agong = nil :: any
			p.styles.seongha = nil :: any
			p.trials.seongha = nil :: any
			p.trials.agong = nil :: any
			p.styles.hyeolma2 = nil :: any
			p.styles.cheonryong2 = nil :: any
			p.styles.byeokryeok2 = nil :: any
			p.trials.taecho = nil :: any
			p.trials.gaecheon = nil :: any
			p.trials.ilwol = nil :: any
			p.fragments = {}
			if p.style == "mugeuk" or p.style == "hyeolma" or p.style == "gaecheon" or p.style == "pacheon" or p.style == "taecho" or p.style == "ilwol" or p.style == "yeonggeop" or (Config.STYLE_BY_ID[p.style] and Config.STYLE_BY_ID[p.style].awakenOf) then
				p.style = "samjae"
			end
		end
	elseif action == "testAchNext" or action == "testAchAll" or action == "testAchTier" then
		-- 3.17판 업적 테스트: 아직 못 이룬 업적을 다음 하나 / 모두 / 그 등급의 다음 하나 이룬다 (보상·칭호·탈것·처치 연출까지 그대로)
		local want = action == "testAchTier" and (tonumber(arg) or 5) or nil
		local n = 0
		for _, a in ipairs(Config.ACHIEVEMENTS) do
			if not p.ach[a.id] and (not want or (a.tier or 1) == want) then
				p.ach[a.id] = true
				p.coins += a.coins or 0
				p.skyGems += a.gems or 0
				p.scrolls += a.scrolls or 0
				if a.mount then
					p.mounts[a.mount] = true
				end
				n += 1
				if action ~= "testAchAll" then
					Push:FireClient(player, "ach", { id = a.id })
					break
				end
			end
		end
		toast(player, n == 0 and "🏆 이룰 업적이 더 없어요 (업적 지우기로 처음부터)" or (action == "testAchAll" and string.format("🏆 업적 %d개를 한꺼번에 이뤘어요", n) or "🏆 업적 하나를 이뤘어요"))
	elseif action == "testDex" then
		-- 3.20판 도감 테스트: 하나씩 · 모두 (별 셋까지) · 지우기
		p.dex = p.dex or {}
		if arg == "reset" then
			p.dex = {}
			p.dexRw = {}
			toast(player, "📖 적 도감을 지웠어요 (보스·권법·사부는 기록 그대로라 그 칸은 남아요)")
		elseif arg == "all" then
			for _, e in ipairs(Config.DEX.enemies) do
				p.dex[e.id] = math.max(p.dex[e.id] or 0, Config.DEX_STARS.enemies[#Config.DEX_STARS.enemies])
			end
			for _, e in ipairs(Config.DEX.bosses) do
				p.bosses[e.id] = math.max(p.bosses[e.id] or 0, Config.DEX_STARS.bosses[#Config.DEX_STARS.bosses])
			end
			toast(player, "📖 적·보스 도감을 별 셋까지 모두 채웠어요")
		else
			for _, e in ipairs(Config.DEX.enemies) do
				if (p.dex[e.id] or 0) == 0 then
					Dex.onKill(player, p, e.id, false)
					break
				end
			end
			for _, e in ipairs(Config.DEX.bosses) do
				if (p.bosses[e.id] or 0) == 0 then
					p.bosses[e.id] = 1
					Dex.onKill(player, p, e.id, true)
					break
				end
			end
		end
	elseif action == "testAchAura" then
		-- 3.19.9판 업적 오라 테스트: 업적 없이 아홉을 차례로 둘러 본다 (저장하지 않는다)
		local f2 = Combat.fighterOfPlayer(player)
		if not f2 then
			return
		end
		if arg == "off" then
			f2.model:SetAttribute("AchAura", nil)
			toast(player, "✨ 업적 오라를 껐어요 (테스트)")
			return
		end
		local cur = f2.model:GetAttribute("AchAura")
		local idx = 0
		for i, au in ipairs(Config.ACH_AURAS) do
			if au.id == cur then
				idx = i
			end
		end
		local au = Config.ACH_AURAS[idx % #Config.ACH_AURAS + 1]
		f2.model:SetAttribute("AchAura", au.id)
		toast(player, string.format("✨ [%d/%d] %s %s · %s", idx % #Config.ACH_AURAS + 1, #Config.ACH_AURAS, au.icon, au.name, au.desc))
	elseif action == "testAchReset" then
		p.ach = {}
		p.title = nil
		toast(player, "🏆 업적 기록을 지웠어요 (이미 조건을 채운 업적은 바로 다시 이뤄진다)")
	elseif action == "testReset" then
		profiles[player] = defaultProfile()
	else
		return
	end
	refreshFighter(player)
	if f then
		Combat.sync(f)
	end
	updateTag(player)
	pushState(player)
	Story.check(player)
end

------------------------------------------------------------------------
-- 요청 받기
------------------------------------------------------------------------
-- 3.9판 권법 시험장 오가기 (들어가 있으면 돌아온다)
local function toggleTestRoom(player: Player)
	local TR = Config.TEST_ROOM
	local f = Combat.fighterOfPlayer(player)
	local char = player.Character
	if BATTLE or not TR or not f or not char then
		return
	end
	local pos = f.root.Position
	local inside = math.abs(pos.X - TR.at.X) <= TR.half and math.abs(pos.Z - TR.at.Z) <= TR.half and math.abs(pos.Y - TR.at.Y) < 120
	local sst = states[player] :: any
	if inside then
		local back = sst.roomBack or CFrame.new(Config.SPAWN)
		sst.roomBack = nil
		char:PivotTo(back)
		toast(player, "🏯 들어왔던 문으로 돌아왔어요")
	else
		if f.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 갈 수 없어요")
			return
		end
		sst.roomBack = char:GetPivot()
		char:PivotTo(CFrame.lookAt(TR.at + Vector3.new(0, 4, TR.half - 50), TR.at + Vector3.new(0, 4, 0)))
		toast(player, "🎯 권법 시험장 · 사람끼리는 싸우지 않아요 · 서쪽 🛡 반격 코너 (피해 없이 흘리기 연습) · 동쪽 🎯 데미지 챌린지 (20초)")
	end
end
Request.OnServerEvent:Connect(function(player: Player, action: any, a1: any, a2: any, a3: any)
	local p, st = profiles[player], states[player]
	if not p or not st or type(action) ~= "string" then
		return
	end
	local t = os.clock()
	if t - st.reqWindow > 1 then
		st.reqWindow = t
		st.reqCount = 0
	end
	st.reqCount += 1
	if st.reqCount > 60 then
		return
	end
	if st.training and (action == "act" or action == "dash") then
		Train.stop(player)
	end
	if action == "act" then
		Actions.act(player, a1, a2, a3)
	elseif action == "hit" then
		Actions.hit(player, a1, a2, a3)
	elseif action == "guard" then
		Actions.guard(player, a1)
	elseif action == "dash" then
		Actions.dash(player, a1)
	elseif action == "emote" then
		local f = Combat.fighterOfPlayer(player)
		-- 3.102.33판: 감정 표현은 1초에 한 번 (모두에게 보내므로, 연타하면 다른 사람 화면이 효과로 덮였다)
		if f and not f.dead and not Combat.busy(f) and type(a1) == "string" and #a1 < 20 and t - ((st :: any).emoteAt or 0) >= 1 then
			(st :: any).emoteAt = t
			Push:FireAllClients("emote", f.model, a1)
		end
	elseif action == "sprint" then
		local f = Combat.fighterOfPlayer(player)
		if f then
			(f :: any).sprint = a1 == true
			f.model:SetAttribute("Sprint", a1 == true or nil)
		end
	elseif action == "djump" then
		local f = Combat.fighterOfPlayer(player)
		if f and t - ((st :: any).djumpAt or 0) >= 0.25 then
			(st :: any).djumpAt = t
			Push:FireAllClients("djump", f.model)
		end
	elseif action == "potion" then
		if BATTLE then
			toast(player, "⚔ 배틀그라운드에서는 금창약을 쓸 수 없어요")
			return
		end
		local run = activeTower[player]
		if run and run.nm and run.curse and run.curse.noPotion then
			toast(player, "🏜 갈증의 저주: 이번 주 악몽의 탑에서는 금창약을 쓸 수 없어요")
			return
		end
		Actions.potion(player)
	elseif BATTLE and (action == "battleEnter" or action == "battleLobby" or action == "battleVote") then
		-- 3.3.1판: 배틀그라운드 대기실. 3.11판: 대기실 창에서 고른 권법으로 들어간다
		if action == "battleEnter" and type(a1) == "string" then
			local bp = profiles[player]
			if bp and bp.styles[a1] and bp.style ~= a1 and not Battle.inArena(player) then
				-- 3.73판: 대기실은 싸움이 없다. 싸움터에서 쓰러져 막 나온 사람도 바로 권법을 바꿔 들어가게
				local bf = Combat.fighterOfPlayer(player)
				if bf then
					bf.combatUntil = 0
				end
				Actions.learn(player, a1)
				if bp.style ~= a1 then
					return -- 바꾸지 못했으면 들어가지 않는다 (까닭은 learn이 알린다)
				end
			end
		end
		local msg = Battle.request(player, action, a1)
		if msg then
			toast(player, msg)
		end
	elseif action == "battleGo" or action == "battleBack" then
		-- 3.3판: 메인 월드 ↔ 배틀그라운드
		local f = Combat.fighterOfPlayer(player)
		if f and f.combatUntil > os.clock() and action == "battleGo" then
			toast(player, "싸우는 중에는 떠날 수 없어요")
			return
		end
		toast(player, action == "battleGo" and "⚔ 배틀그라운드로 가는 중..." or "🏠 메인 월드로 가는 중...")
		saveProfile(player)
		task.spawn(function()
			local ok, why = Battle.teleport(player, action == "battleGo")
			if not ok then
				toast(player, "⚠ " .. tostring(why))
			end
		end)
	elseif action == "learn" then
		Actions.learn(player, a1)
	elseif action == "buy" then
		Actions.buy(player, a1)
	elseif action == "trainHit" then
		Train.hit(player, a1, a2)
	elseif action == "trainStop" then
		Train.stop(player)
	elseif action == "hello" then
		pushState(player)
		if st.tester then
			toast(player, "🧪 테스트 계정이에요. 기록은 저장하지 않아요")
		elseif not st.canSave then
			toast(player, "저장이 꺼져 있어요. 이번 기록은 저장되지 않아요")
		end
		-- 이야기 첫 장이면 장로를 찾아가라고 (배틀그라운드는 대기실 안내)
		if BATTLE then
			-- 3.60판: 화면 창 대신 마당의 실물 화면 (투표대 · 전광판 · 무기 걸이 · 입장 문). 짧은 알림만
			toast(player, "⚔ 대기실 · 남쪽 문 밖 권법 전시장에서 원하는 권법의 발판을 밟으면 입장 · 투표대에서 다음 맵")
		elseif p.story == 1 and not cutscene(player, "intro", { at = Config.ELDER_AT }) then
			Push:FireClient(player, "dialog", { who = "강호", title = "권왕: 맨손의 강호", text = "맨손 하나로 강호를 꺾어라. 먼저 마을의 청운 장로를 찾아가 말을 걸어 보자. (노란 길잡이를 따라가서 T)" })
		end
	elseif action == "talkElder" then
		Story.talk(player)
	elseif action == "mqAccept" then
		MiniQuest.accept(player, tostring(a1 or ""))
	elseif action == "storyAccept" then
		Story.accept(player, type(a1) == "string" and a1 or nil)
	elseif action == "navToggle" then
		-- 3.102.46판 길잡이 선 끄기 / 켜기 (기록에 남는다)
		p.seen["nav_off"] = (not p.seen["nav_off"]) or nil
		states[player].dirty = true
		pushState(player)
	elseif action == "premiumBuy" then
		Premium.prompt(player, tostring(a1))
	elseif action == "productBuy" then
		-- 3.40판 개발자 상품 (은자 · 소환단 · 두루마리)
		Premium.promptProduct(player, tostring(a1))
	elseif action == "autoToggle" then
		-- 자동 수련 켜기·끄기 (게임패스가 있어야)
		if not (Premium.owns(player, "autoTrain") or Premium.owns(player, "autoTrain2")) then
			toast(player, "🤖 자동 수련 게임패스가 있어야 해요 (만물상)")
			return
		end
		p.autoOn = not p.autoOn or nil
		st.dirty = true
		toast(player, p.autoOn and "🤖 자동 수련을 켰어요" or "🤖 자동 수련을 껐어요")
		pushState(player)
	elseif action == "autoStat" then
		-- 자동 수련으로 올릴 능력치 차례로 바꾸기: 골고루 → 근골 → 체력 → 경공 → 내공
		local order = { "all", "str", "vit", "agi", "chi" }
		local i = table.find(order, p.autoStat or "all") or 1
		p.autoStat = order[i % #order + 1]
		st.dirty = true
		pushState(player)
	elseif action == "gate" then
		Gate.start(player)
	elseif action == "rebirth" then
		-- 3.1판: 환생은 윤회대 제단에서. 능력치 창 단추는 윤회대로 데려다 준다
		if Rebirth.check(player) then
			Train.stop(player)
			local char = player.Character
			if char then
				local at = Config.SKY_BY_ID.rinnedae.at + Vector3.new(26, 5, 0)
				char:PivotTo(CFrame.lookAt(at, Config.SKY_BY_ID.rinnedae.at + Vector3.new(0, 5, 0)))
			end
			toast(player, "☸ 윤회대에 왔어요. 가운데 제단에서 T를 길게 누르면 환생해요")
		end
	elseif action == "testGeuk" then
		-- 테스트: 극을 가득 채운다 (극 권법을 쓰는 중이면 바로 일월극변)
		local fz = Combat.fighterOfPlayer(player)
		if fz then
			Geuk.add(fz, 1000)
		end
	elseif action == "testRebirthRite" then
		Rebirth.rite(player)
	elseif action == "perk" then
		Rebirth.perk(player, tostring(a1 or ""))
	elseif action == "perkReset" then
		Rebirth.perkReset(player)
	elseif action == "samsara" then
		Rebirth.samsara(player)
	elseif action == "achAura" then
		-- 3.19.9판 업적 오라 고르기 (빈 글이면 끈다)
		local id = tostring(a1 or "")
		if id == "" then
			p.achAura = nil
			toast(player, "✨ 업적 오라를 껐어요")
		else
			local au = Config.ACH_AURA_BY_ID[id]
			if not au or not Config.auraOwned(au, p.ach, (st :: any).owned) then
				return
			end
			p.achAura = id
			toast(player, string.format("✨ %s %s을(를) 둘렀어요", au.icon, au.name))
		end
		st.dirty = true
		refreshFighter(player)
		pushState(player)
	elseif action == "title" then
		-- 칭호 달기 (이룬 업적 중 칭호가 있는 것), 빈 글이면 뗀다
		local id = tostring(a1 or "")
		if id == "" then
			p.title = nil
		elseif p.ach[id] and Config.ACH_BY_ID[id] and Config.ACH_BY_ID[id].title then
			p.title = id
		else
			return
		end
		st.dirty = true
		updateTag(player)
		pushState(player)
	elseif action == "mount" then
		-- 탈것 타기·내리기
		local f = Combat.fighterOfPlayer(player)
		if not f or f.dead then
			return
		end
		if f.model:GetAttribute("Mount") then
			Combat.dismount(f)
			return
		end
		if f.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 탈 수 없어요")
			return
		end
		if st.training or Tower.active(player) then
			toast(player, "지금은 탈 수 없어요")
			return
		end
		-- 게임패스가 없어진 로벅스 탈것은 갈색 말로
		local sel = Config.MOUNT_BY_ID[p.mountSel]
		if sel and sel.premium and not Premium.owns(player, sel.premium) then
			p.mountSel = "horse"
		end
		Combat.mount(f, p.mountSel)
	elseif action == "mountBuy" or action == "mountSelect" then
		local m = type(a1) == "string" and Config.MOUNT_BY_ID[a1]
		if not m then
			return
		end
		-- 로벅스 탈것: 게임패스가 있어야 고를 수 있다
		if m.premium then
			if not Premium.owns(player, m.premium) then
				Premium.prompt(player, m.premium)
				return
			end
		elseif not p.mounts[m.id] then
			if action ~= "mountBuy" then
				return
			end
			if m.gemsOnly then
				toast(player, "☁ " .. m.name .. "은(는) 천정으로만 얻어요 (천궁의 천상 상점)")
				return
			end
			if m.achOnly then
				toast(player, "🏆 " .. m.name .. "은(는) 신화 업적을 이루면 얻어요")
				return
			end
			if p.coins < m.cost then
				toast(player, string.format("은자가 부족해요 (💰 %s 필요)", Config.formatNumber(m.cost)))
				return
			end
			p.coins -= m.cost
			p.mounts[m.id] = true
			toast(player, m.icon .. " " .. m.name .. "을(를) 얻었어요! (V로 타기)")
		end
		p.mountSel = m.id
		st.dirty = true
		local f = Combat.fighterOfPlayer(player)
		if f and f.model:GetAttribute("Mount") then
			Combat.mount(f, m.id)
		end
		pushState(player)
	elseif action == "donors" then
		task.spawn(function()
			Push:FireClient(player, "donors", Donate.top())
		end)
	elseif action == "decode" then
		-- 3.99.31판 비급 해독: 장을 다 모았으면 (퍼즐은 화면에서) 그 권법을 얻는다
		local M = type(a1) == "string" and Config.MANUSCRIPT_BY_ID[a1]
		if not M or p.styles[M.style] then
			return
		end
		local have = (p.pages or {} :: any)[M.id] or 0
		if have ~= bit32.lshift(1, M.pages) - 1 then
			toast(player, "📜 아직 비급의 장이 모자라요")
			return
		end
		grantStyle(player, M.style, true)
		pushState(player)
	elseif action == "disciple" then
		Actions.disciple(player, a1, a2)
	elseif action == "forge" then
		Actions.forge(player, a1)
	elseif action == "refine" then
		Actions.refine(player, a1)
	elseif action == "skyBuy" then
		-- 천상 상점 (천정으로)
		local it = type(a1) == "string" and Config.SKY_SHOP_BY_ID[a1]
		if not it then
			return
		end
		if it.id == "cloudmount" and p.mounts.cloud then
			toast(player, "☁ 이미 날개구름이 있어요")
			return
		end
		local cur = Config.STYLE_BY_ID[p.style]
		if it.id == "skytint" then
			if not Config.hasGear(cur) then
				toast(player, "🌌 지금 쓰는 권법에는 시그니처 장신구가 없어요 (장신구가 있는 권법을 쓰고 사세요)")
				return
			elseif p.skyTint[p.style] then
				toast(player, "🌌 " .. cur.name .. "의 장신구는 이미 천상 빛깔이에요")
				return
			end
		elseif it.id == "skyaura" and p.skyAura then
			toast(player, "💫 이미 천상 오라가 있어요")
			return
		end
		if p.skyGems < it.cost then
			toast(player, string.format("💠 천정이 부족해요 (%d 필요)", it.cost))
			return
		end
		p.skyGems -= it.cost
		if it.id == "skyscroll" then
			p.scrolls += 1
		elseif it.id == "skyscroll10" then
			p.scrolls += 10
		elseif it.id == "skyelixir" then
			p.skyBuffUntil = math.max(os.time(), p.skyBuffUntil) + 600
			task.delay(601, function()
				if player.Parent then
					refreshFighter(player)
					pushState(player)
				end
			end)
		elseif it.id == "skytint" then
			p.skyTint[p.style] = true
			p.skyTintOff = nil
		elseif it.id == "skyaura" then
			p.skyAura = true
		elseif it.id == "cloudmount" then
			p.mounts.cloud = true
			p.mountSel = "cloud"
		elseif it.id == "wine" then
			p.mats.wine = (p.mats.wine or 0) + 1
		end
		st.dirty = true
		refreshFighter(player)
		updateTag(player)
		toast(player, it.icon .. " " .. it.name .. "을(를) 샀어요")
		pushState(player)
	elseif action == "pvpToggle" then
		-- 3.4.1판: 들판 PvP 켜기·끄기 (사람에게 쓰러진 뒤부터, 싸우는 중에는 못 바꾼다)
		if BATTLE then
			return
		end
		local f = Combat.fighterOfPlayer(player)
		local tNow = os.clock()
		if not p.pvpUnlocked then
			toast(player, "🔒 사람에게 한 번 쓰러져야 PvP를 끌 수 있어요")
			return
		end
		if f and f.combatUntil > tNow then
			toast(player, "싸우는 중에는 PvP를 바꿀 수 없어요")
			return
		end
		local pst = states[player] :: any
		if tNow - (pst.pvpAt or -999) < Config.PVP.toggleCooldown then
			toast(player, string.format("⚔ %d초 뒤에 다시 바꿀 수 있어요", math.ceil(Config.PVP.toggleCooldown - (tNow - pst.pvpAt))))
			return
		end
		pst.pvpAt = tNow
		p.pvpOff = not p.pvpOff or nil
		pst.dirty = true
		if f then
			f.model:SetAttribute("PvpOff", p.pvpOff == true)
		end
		toast(player, p.pvpOff and "🕊 들판 PvP를 껐어요" or "⚔ 들판 PvP를 켰어요")
		pushState(player)
	elseif action == "towerLeave" then
		Tower.ended(player, "leave")
	elseif action == "testRoom" then
		toggleTestRoom(player)
	elseif action == "towerTp" then
		Tower.teleport(player)
	elseif action == "mazeLeave" then
		Maze.ended(player, "leave")
	elseif action == "manualDraw" then
		Manual.draw(player, a1, a2 == true)
		Story.check(player)
	elseif action == "manualEquip" then
		Manual.equip(player, a1, true)
	elseif action == "manualUnequip" then
		Manual.equip(player, a1, false)
	elseif action == "manualRefine" then
		-- 3.12판 심법 확정 강화: 천정으로 등급을 한 칸 올린다
		local m = type(a1) == "string" and Config.MANUAL_BY_ID[a1]
		local r = m and p.manuals[a1]
		if not m or not r then
			return
		end
		local cost = Config.SKY_REFINE[r]
		if not cost then
			toast(player, "💠 이미 가장 높은 등급 (천상)이에요")
			return
		end
		if p.skyGems < cost then
			toast(player, string.format("💠 천정이 부족해요 (%d 필요)", cost))
			return
		end
		p.skyGems -= cost
		p.manuals[a1] = r + 1
		st.dirty = true
		refreshFighter(player)
		local R2 = Config.MANUAL_RARITY[r + 1]
		toast(player, string.format("💠 %s %s → %s", m.icon, m.name, R2.name))
		pushState(player)
	elseif action == "skyTintToggle" then
		p.skyTintOff = not p.skyTintOff or nil
		st.dirty = true
		refreshFighter(player)
		toast(player, p.skyTintOff and "🌌 천상 빛깔을 껐어요" or "🌌 천상 빛깔을 켰어요")
		pushState(player)
	elseif action == "seen" then
		-- 화면에서 본 것 (조작 안내, 보스와 처음 맞붙는 컷씬)
		if type(a1) == "string" and not p.seen[a1] and (a1 == "controls" or (string.sub(a1, 1, 5) == "boss_" and Config.CUTSCENES[a1] ~= nil)) then
			p.seen[a1] = true
			st.dirty = true
			-- 컷씬을 보는 동안은 맞지 않는다
			local f = Combat.fighterOfPlayer(player)
			if f and a1 ~= "controls" then
				f.iframeUntil = math.max(f.iframeUntil, os.clock() + 5)
			end
		end
	elseif action == "awaken" then
		-- 각성 (진 권법): 원래 권법 숙련 최대 + 깨달음 모두 + 경지 + 은자 → 각성 시련
		local base = type(a1) == "string" and Config.STYLE_BY_ID[a1]
		local v2 = nil
		for _, sd in ipairs(Config.Styles) do
			if base and sd.awakenOf == base.id then
				v2 = sd
			end
		end
		if not base or not v2 or not p.styles[base.id] or p.styles[v2.id] then
			return
		end
		local A = Config.AWAKEN_STYLE
		local f0 = Combat.fighterOfPlayer(player)
		local AM = Config.AWAKEN_MASTER
		local far = AM and f0 and Vector3.new(f0.root.Position.X - AM.at.X, 0, f0.root.Position.Z - AM.at.Z).Magnitude > AM.range
		if far and not st.tester then
			toast(player, string.format("🔥 각성은 상급 수련장의 %s 곁에서만 할 수 있어요", AM.name))
		elseif Calc.mastery(p, base.id).lv < Config.MASTERY_FULL then
			toast(player, string.format("각성하려면 %s 숙련 %d이 필요해요", base.name, Config.MASTERY_FULL))
		elseif (p.gradeUp[base.id] or 0) < #Config.BREAKTHROUGH then
			toast(player, "각성하려면 먼저 깨달음(승급)을 모두 얻어야 해요")
		elseif Calc.realm(p) < A.realm then
			toast(player, string.format("각성은 %s의 경지부터예요", Config.Realms[A.realm].name))
		elseif (v2.rebirthReq or 0) > p.rebirth then
			toast(player, string.format("%s은(는) 환생을 %d번 한 몸이라야 깨어나요", v2.name, v2.rebirthReq))
		elseif p.coins < A.coins then
			toast(player, string.format("은자가 부족해요 (💰 %s 필요)", Config.formatNumber(A.coins)))
		elseif f0 and f0.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 각성할 수 없어요")
		else
			Trial.start(player, v2.id)
		end
	elseif action == "enhance" then
		-- 3.41판 게임패스 권법 강화: 비급 조각과 은자. 실패는 없다
		local sd = type(a1) == "string" and Config.STYLE_BY_ID[a1]
		if not sd or not sd.enh or not p.styles[sd.id] then
			return
		end
		local lv = (p.enh :: any)[sd.id] or 0
		if lv >= Config.ENH.max then
			toast(player, string.format("%s은(는) 이미 +%d (끝)이에요", sd.name, Config.ENH.max))
			return
		end
		local needS, needC = Config.ENH.shards[lv + 1], Config.ENH.coins(lv + 1)
		if (p.shards or 0) < needS then
			toast(player, string.format("🧩 비급 조각이 모자라요 (%d / %d) · 보스를 쓰러뜨리면 떨어진다 (지옥 보스가 가장 잘)", p.shards or 0, needS))
			return
		elseif p.coins < needC then
			toast(player, string.format("💰 은자가 모자라요 (%s 필요)", Config.formatNumber(needC)))
			return
		end
		p.shards = (p.shards or 0) - needS
		p.coins -= needC
		local enhT: any = p.enh
		enhT[sd.id] = lv + 1
		st.dirty = true
		refreshFighter(player)
		Push:FireClient(player, "enhanced", { style = sd.id, lv = lv + 1, mult = Config.enhMult(sd, lv + 1) })
		toast(player, string.format("%s %s +%d! 등급 배율 ×%.2f", sd.icon, sd.name, lv + 1, Config.enhMult(sd, lv + 1)))
		pushState(player)
	elseif action == "breakthrough" then
		-- 권법 승급 (깨달음): 숙련 10, 경지, 은자
		local sd = type(a1) == "string" and Config.STYLE_BY_ID[a1]
		if not sd or not p.styles[sd.id] then
			return
		end
		if sd.enh then
			toast(player, "💎 이 권법은 깨달음 대신 강화로 세진다 (권법 창의 강화)")
			return
		end
		if sd.forge then
			toast(player, "⚒ 제작소 권법은 깨달음 대신 제작소의 정련으로 세진다")
			return
		end
		local ups = p.gradeUp[sd.id] or 0
		local step = Config.BREAKTHROUGH[ups + 1]
		if not step then
			toast(player, "더 오를 깨달음이 없어요")
			return
		elseif Calc.mastery(p, sd.id).lv < Config.MASTERY_FULL then
			toast(player, string.format("승급하려면 %s 숙련 %d이 필요해요", sd.name, Config.MASTERY_FULL))
			return
		elseif Calc.realm(p) < step.realm then
			toast(player, string.format("%s은(는) %s의 경지부터예요", step.name, Config.Realms[step.realm].name))
			return
		elseif p.coins < step.coins then
			toast(player, string.format("은자가 부족해요 (💰 %s 필요)", Config.formatNumber(step.coins)))
			return
		end
		p.coins -= step.coins
		p.gradeUp[sd.id] = ups + 1
		st.dirty = true
		Push:FireClient(player, "breakthrough", { style = sd.id, grade = Config.styleGrade(sd, ups + 1), mult = Config.gradeDmg(sd, ups + 1), step = step.name })
		refreshFighter(player)
		Story.check(player)
		pushState(player)
	elseif string.sub(action, 1, 4) == "test" and st.tester then
		testAction(player, p, action, a1)
	end
end)

-- 월드의 T 누르기
-- 2.0판 각성선인: 권법 창을 열어 각성할 권법을 고르게 한다
if W.awaken then
	W.awaken.Triggered:Connect(function(player: Player)
		local AM = Config.AWAKEN_MASTER
		Push:FireClient(player, "dialog", { who = "🔥 " .. AM.name, title = "‘" .. AM.quote .. "’", text = "깨달음을 모두 얻고 숙련을 끝까지 올린 권법이 있다면, 권법 창에서 '🔥 각성 시련'을 골라라. 각성한 네 그림자를 넘으면 그 권법이 다시 태어난다." })
		Push:FireClient(player, "open", { page = "styles" })
	end)
end
if W.disciple then
	W.disciple.Triggered:Connect(function(player: Player)
		Push:FireClient(player, "open", { page = "disciple" })
	end)
end
if W.forge then
	W.forge.Triggered:Connect(function(player: Player)
		Push:FireClient(player, "open", { page = "forge" })
	end)
end
-- 3.99.49판 먹물 굴: 검은 돌에 손을 대면 땅 밑으로, 굴의 먹물 기둥을 만지면 다시 땅 위로
if W.inkIn then
	W.inkIn.Triggered:Connect(function(player: Player)
		local char = player.Character
		if char then
			char:PivotTo(CFrame.new(Config.INK_SHRINE.hall + Vector3.new(0, 4, 30), Config.INK_SHRINE.hall + Vector3.new(0, 4, 0)))
			toast(player, "🖌 손끝에서 먹물이 번지더니, 땅이 꺼지듯 아래로 빨려 들어갔다")
		end
	end)
end
if W.inkOut then
	W.inkOut.Triggered:Connect(function(player: Player)
		local char = player.Character
		if char then
			char:PivotTo(CFrame.new(Config.INK_SHRINE.entry + Vector3.new(0, 4, 6)))
		end
	end)
end
if W.inkForge then
	W.inkForge.Triggered:Connect(function(player: Player)
		Push:FireClient(player, "open", { page = "forge" })
	end)
end
if W.shop then
	W.shop.Triggered:Connect(function(player: Player)
		Push:FireClient(player, "open", { page = "shop" })
	end)
end
-- 객잔: 쉬면 체력과 내공이 가득 찬다 (공짜)
if W.tower then
	W.tower.Triggered:Connect(function(player: Player)
		Tower.start(player)
	end)
end
if W.geop then
	W.geop.Triggered:Connect(function(player: Player)
		Tower.start(player, nil, "geop")
	end)
end
if W.nightmare then
	W.nightmare.Triggered:Connect(function(player: Player)
		Tower.start(player, nil, true)
	end)
end
-- 천궁의 미궁 문: 미궁에 들어가고 끝나면 문 앞으로 돌아온다
if W.mazeGate then
	W.mazeGate.Triggered:Connect(function(player: Player)
		local gate = W.mazeGate.Parent
		local back = (gate and gate:IsA("BasePart")) and (gate.Position + Vector3.new(0, 3, 0) + Vector3.new(-gate.Position.X, 0, -gate.Position.Z).Unit * 8) or nil
		Maze.start(player, back)
	end)
end
-- 천궁의 탑 문: 바로 탑에 오르고 끝나면 천궁으로 돌아온다
if W.towerGate then
	W.towerGate.Triggered:Connect(function(player: Player)
		local gate = W.towerGate.Parent
		local back = (gate and gate:IsA("BasePart")) and (gate.Position + Vector3.new(0, 3, 0) + Vector3.new(-gate.Position.X, 0, -gate.Position.Z).Unit * 8) or nil
		Tower.start(player, back)
	end)
end

-- 천상계 오르내리기
local function toSky(player: Player)
	local p = profiles[player]
	local f = Combat.fighterOfPlayer(player)
	if not p or not f or f.dead then
		return
	end
	if Calc.realm(p) < Config.SKY.realm then
		toast(player, string.format("☁ 천상계는 %s의 경지부터 오를 수 있어요", Config.Realms[Config.SKY.realm].name))
		return
	end
	if f.combatUntil > os.clock() then
		toast(player, "싸우는 중에는 오를 수 없어요")
		return
	end
	Train.stop(player)
	Combat.dismount(f)
	local char = player.Character
	if char then
		local at = Config.SKY.islands[1].at + Vector3.new(0, 5, 30)
		char:PivotTo(CFrame.lookAt(at, at + Vector3.new(0, 0, -1)))
	end
	if not cutscene(player, "sky_first", { at = Config.SKY.islands[1].at }) then
		toast(player, "☁ 천상계 · 천궁")
	end
end
if W.skyUp then
	W.skyUp.Triggered:Connect(toSky)
end
if W.skyDown then
	W.skyDown.Triggered:Connect(function(player: Player)
		local char = player.Character
		local f = Combat.fighterOfPlayer(player)
		if char and f and not f.dead then
			Combat.dismount(f)
			char:PivotTo(CFrame.new(Config.SKY.portal + Vector3.new(10, 5, 10)))
			toast(player, "⬇ 강호로 내려왔어요")
		end
	end)
end

-- 천상계에서 떨어지면: 사람은 천궁으로 되돌리고 적은 쓰러뜨린 것으로 친다 (땅으로 떨어지지 않게)
task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	local Y = Config.SKY.y
	while true do
		task.wait(0.5)
		for player in pairs(profiles) do
			local f = Combat.fighterOfPlayer(player)
			if f and not f.dead then
				local y = f.root.Position.Y
				if y < Y - 60 and y > Y - 1600 then
					f.root.AssemblyLinearVelocity = Vector3.zero
					f.root.CFrame = CFrame.new(Config.SKY.islands[1].at + Vector3.new(0, 5, 30))
					toast(player, "☁ 구름 아래로 떨어져 천궁으로 돌아왔어요")
				end
			end
		end
		-- 지옥 바닥 아래로 떨어지면 황천 나루로
		local HYc = Config.HELL.y
		for player in pairs(profiles) do
			local f = Combat.fighterOfPlayer(player)
			if f and not f.dead then
				local y = f.root.Position.Y
				if y < HYc - 60 and y > HYc - 1600 then
					f.root.AssemblyLinearVelocity = Vector3.zero
					f.root.CFrame = CFrame.new(Config.HELL.zones[1].at + Vector3.new(0, 5, 70))
					toast(player, "🔥 어둠 속으로 떨어져 황천 나루로 돌아왔어요")
				end
			end
		end
		local fallen = {}
		for _, e in ipairs(Npc.list) do
			local ef = e.f
			if e.region == "sky" and not ef.dead and ef.root.Parent and ef.root.Position.Y < Y - 60 and ef.root.Position.Y > Y - 1600 then
				table.insert(fallen, ef)
			end
		end
		for _, ef in ipairs(fallen) do
			Combat.kill(ef, nil)
		end
	end
end)

-- 3.16.4판: 세상 끝 벼랑 너머 바다 (무너지는 돌길 아래)에 떨어지면 벼랑 위 돌길 시작점으로 돌아간다. 예전엔 바다 밑 땅에 그냥 내려앉았다
task.spawn(function()
	local E = Config.EGGS and Config.EGGS.edge
	if BATTLE or not E then
		return
	end
	local seaZ = E.cliff.Z + 88
	while true do
		task.wait(0.25)
		for player in pairs(profiles) do
			local f = Combat.fighterOfPlayer(player)
			if f and not f.dead and f.root.Parent then
				local p = f.root.Position
				if p.Z > seaZ and math.abs(p.X) < 1600 and p.Y < 6 then
					-- 벼랑 위 돌길 시작점으로 되돌린다
					f.root.AssemblyLinearVelocity = Vector3.zero
					local back = Vector3.new(0, 44, E.cliff.Z + 72)
					local ch = player.Character
					if ch then
						ch:PivotTo(CFrame.lookAt(back, back + Vector3.new(0, 0, 1)))
					end
					toast(player, "🌊 바다에 빠졌다가 벼랑 위로 기어올라왔다 · 돌길은 다시 처음부터")
				end
			end
		end
	end
end)

-- 강호 순위표: 1분마다. 저장소(정렬 저장소)가 되면 모든 서버의 기록, 안 되면 이 서버 사람만
local Board = {}
local boardStores: { [string]: any } = {}
local nameCache: { [number]: string } = {}
local boardSent: { [string]: number } = {} -- 같은 값은 다시 보내지 않는다
local BOARD_VALUE = {
	realm = function(p: Profile): number
		return math.floor(Calc.total(p))
	end,
	pvp = function(p: Profile): number
		return p.pvpWins
	end,
	tower = function(p: Profile): number
		return p.towerBest
	end,
	-- 3.99.29판 악몽의 탑 이번 주 순위 (주마다 새 순위표)
	nightmare = function(p: Profile): number
		return (p.nmWeek == Config.nightmareWeek()) and (p.nmWeekBest or 0) or 0
	end,
}

function Board.store(key: string): any
	if boardStores[key] == nil then
		local ok, ds = pcall(function()
			return DataStoreService:GetOrderedDataStore("Kwonwang2_lb_" .. key) -- 3.99.95판: 순위표도 새로 (예전은 Kwonwang_lb_)
		end)
		boardStores[key] = ok and ds or false
	end
	return boardStores[key] or nil
end

function Board.name(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local pl = Players:GetPlayerByUserId(userId)
	if pl then
		nameCache[userId] = pl.DisplayName
		return pl.DisplayName
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = ok and name or ("#" .. userId)
	return nameCache[userId]
end

function Board.update()
	local boards = W.boards
	if not boards then
		return
	end
	-- 3.99.29판: 악몽의 탑 순위판은 탑 앞에 따로 선다 (이번 주 저주를 함께 적는다)
	if W.nightmareBoard and not boards.nightmare then
		boards.nightmare = W.nightmareBoard
	end
	local nb = boards.nightmare
	local sub = nb and nb:FindFirstChild("Sub")
	if sub and sub:IsA("TextLabel") then
		local cu = Config.nightmareCurse()
		sub.Text = string.format("이번 주: %s %s · %s", cu.icon, cu.name, cu.desc)
	end
	for key, valueOf in pairs(BOARD_VALUE) do
		local gui = boards[key]
		if gui then
			local rows: { { string } } = {}
			local ds = Board.store(key == "nightmare" and ("nightmare_w" .. Config.nightmareWeek()) or key)
			local okStore = false
			if ds then
				for player, p in pairs(profiles) do
					local st = states[player]
					local v = valueOf(p)
					local sentKey = key .. player.UserId
					if st and st.canSave and not st.tester and boardSent[sentKey] ~= v and not (key == "nightmare" and v <= 0) then
						local ok = pcall(function()
							ds:SetAsync(tostring(player.UserId), v)
						end)
						if ok then
							boardSent[sentKey] = v
						end
					end
				end
				local ok, page = pcall(function()
					return ds:GetSortedAsync(false, 10):GetCurrentPage()
				end)
				if ok and type(page) == "table" and #page > 0 then
					okStore = true
					for _, entry in ipairs(page) do
						table.insert(rows, { Board.name(tonumber(entry.key) or 0), Config.formatNumber(entry.value) })
					end
				end
			end
			if not okStore then
				local list = {}
				for player, p in pairs(profiles) do
					local v = valueOf(p)
					if v > 0 or key ~= "nightmare" then
						table.insert(list, { player.DisplayName, v })
					end
				end
				table.sort(list, function(a, b)
					return a[2] > b[2]
				end)
				for i = 1, math.min(10, #list) do
					table.insert(rows, { list[i][1], Config.formatNumber(list[i][2]) })
				end
			end
			for r = 1, 10 do
				local label = gui:FindFirstChild("Row" .. r)
				if label and label:IsA("TextLabel") then
					local row = rows[r]
					label.Text = row and string.format("%d. %s  ·  %s", r, row[1], row[2]) or ""
				end
			end
		end
	end
end

task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	task.wait(8)
	while true do
		local ok, err = pcall(Board.update)
		if not ok then
			warn("[권왕] 순위표 오류:", err)
		end
		task.wait(60)
	end
end)
-- 천상 상점·객잔
if W.skyShop then
	W.skyShop.Triggered:Connect(function(player: Player)
		Push:FireClient(player, "open", { page = "skyshop" })
	end)
end
-- 3.1판: 윤회대의 환생 제단
if W.rinneAltar then
	W.rinneAltar.Triggered:Connect(function(player: Player)
		Rebirth.rite(player)
	end)
end
if W.skyInn then
	W.skyInn.Triggered:Connect(function(player: Player)
		local f = Combat.fighterOfPlayer(player)
		if f and not f.dead then
			f.hp = f.maxHp
			f.posture = 0
			f.chi = (f :: any).chiMax or Config.CHI_MAX
			Combat.sync(f)
		end
		toast(player, "🛏 구름 이불에서 쉬었다. 체력과 내공이 가득 찼다")
	end)
end

-- 운석 낙하: 천상계에 사람이 있으면 몇 분마다, 천궁이 아닌 섬 어딘가에 운석이 떨어지고 운석 수호수가 나타난다
task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	local M = Config.METEOR
	local nextAt = os.clock() + M.first
	while true do
		task.wait(1)
		local skyPlayers = {}
		for player in pairs(profiles) do
			local f = Combat.fighterOfPlayer(player)
			if f and f.root.Position.Y > Config.SKY.y - 300 and not Config.inHell(f.root.Position) then
				table.insert(skyPlayers, player)
			end
		end
		if (os.clock() >= nextAt or _G.KwonMeteorNow) and #skyPlayers > 0 then
			_G.KwonMeteorNow = nil
			nextAt = os.clock() + M.every
			local choices = {}
			for _, isl in ipairs(Config.SKY.islands) do
				if not isl.safe and not isl.hidden and not isl.raid then
					table.insert(choices, isl)
				end
			end
			local isl = choices[math.random(#choices)]
			local a, r = math.random() * math.pi * 2, isl.radius * 0.5 * math.random()
			local at = isl.at + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			for _, player in ipairs(skyPlayers) do
				Push:FireClient(player, "meteor", { at = at, warn = M.warn, island = isl.name })
			end
			task.delay(M.warn, function()
				local ok, e = pcall(Npc.spawn, "meteorguard", false, at, "summon")
				if ok and e then
					local ef = e.f :: any
					ef.meteor = true
					ef.model:SetAttribute("Label", "☄ 운석 수호수")
					task.delay(M.life, function()
						if not ef.dead and ef.model.Parent then
							Npc.despawn(ef)
						end
					end)
				end
			end)
		end
	end
end)

------------------------------------------------------------------------
-- 1.7판 천상 레이드: 천공 투기장에 정해진 때마다 천겁이 내려온다
-- 그때 천상계에 있는 사람 수만큼 체력이 늘고 체력의 1% 이상 친 사람은 친 만큼 나눠 받는다
------------------------------------------------------------------------
Raid.cur = nil :: any
local function playersInSky(): { Player }
	local out = {}
	for player in pairs(profiles) do
		local f = Combat.fighterOfPlayer(player)
		if f and f.root.Position.Y > Config.SKY.y - 300 and not Config.inHell(f.root.Position) then
			table.insert(out, player)
		end
	end
	return out
end
-- 천상계에 오를 수 있는 사람 모두에게 알린다
local function raidTell(kind: string, data: any)
	for player, p in pairs(profiles) do
		if Calc.realm(p) >= Config.SKY.realm then
			Push:FireClient(player, kind, data)
		end
	end
end
-- 3.99.55판: 한 사람 몫의 레이드 보스 체력 (로그 피해와 같은 눈금: baseDps × (1 + ln(1 + 배율)) × hpSecs)
local function raidBudget(player: Player): number
	local R = Config.RAID
	local pf = Combat.fighterOfPlayer(player)
	local m = math.max(1, (pf and pf.dmgMult) or 1)
	return R.baseDps * (1 + math.log(1 + m)) * R.logK * R.hpSecs
end
function Raid.onHit(player: Player, f: any, dmg: number)
	local c = Raid.cur
	if c and c.f == f then
		c.dmg[player] = (c.dmg[player] or 0) + dmg
		-- 늦게 와서 처음 친 사람만큼 체력이 는다 (남은 체력 비율은 그대로가 아니라, 그 사람 몫을 더한다)
		if not c.counted[player] then
			c.counted[player] = true
			local add = raidBudget(player)
			f.maxHp += add
			f.hp += add
			Combat.sync(f)
		end
	end
end
local function raidRanking(c: any): { { player: Player, dmg: number } }
	local list = {}
	for player, d in pairs(c.dmg) do
		table.insert(list, { player = player, dmg = d })
	end
	table.sort(list, function(a, b)
		return a.dmg > b.dmg
	end)
	return list
end
function Raid.spawn()
	local R = Config.RAID
	local isl = Config.SKY_BY_ID[R.island]
	if Raid.cur or not isl then
		return
	end
	local n = math.max(1, #playersInSky())
	local ok, e = pcall(Npc.spawn, R.boss, true, isl.at + Vector3.new(0, 0, 10), "summon")
	if not ok or not e then
		warn("[권왕] 레이드 보스 만들기 오류:", e)
		return
	end
	local ef = e.f :: any
	ef.raid = true
	-- 3.99.55판: 체력은 그때 천상계에 있는 사람마다 한 사람 몫을 더한 것 (로그 피해와 같은 눈금. 센 사람이 혼자 녹이지 못한다)
	local counted = {}
	local hp = 0
	for _, pl in ipairs(playersInSky()) do
		counted[pl] = true
		hp += raidBudget(pl)
	end
	ef.maxHp = math.max(1, math.floor(hp))
	ef.hp = ef.maxHp
	ef.model:SetAttribute("Label", "⚔ 레이드 · " .. ef.name)
	ef.model:SetAttribute("Raid", true)
	Combat.sync(ef)
	local c = { f = ef, dmg = {}, endsAt = os.clock() + R.life, n = n, counted = counted }
	Raid.cur = c
	raidTell("raidAlert", { stage = "on", name = ef.name, n = n, life = R.life })
	-- 남은 시간 안에 못 쓰러뜨리면 하늘로 돌아간다
	task.delay(R.life, function()
		if Raid.cur == c and not ef.dead then
			Raid.cur = nil
			Npc.despawn(ef)
			raidTell("raidAlert", { stage = "fail", name = ef.name })
			for _, player in ipairs(playersInSky()) do
				Push:FireClient(player, "raid", nil)
			end
		end
	end)
	-- 투기장 둘레 사람에게 1초마다 형편을 알린다 (체력·남은 시간·내 기여·순위)
	task.spawn(function()
		while Raid.cur == c and not ef.dead do
			local rank = raidRanking(c)
			local top = {}
			for i = 1, math.min(3, #rank) do
				top[i] = { name = rank[i].player.DisplayName, share = rank[i].dmg / ef.maxHp }
			end
			for _, player in ipairs(playersInSky()) do
				local pf = Combat.fighterOfPlayer(player)
				if pf and Vector3.new(pf.root.Position.X - isl.at.X, 0, pf.root.Position.Z - isl.at.Z).Magnitude < isl.radius + 60 then
					local myRank = 0
					for i, r in ipairs(rank) do
						if r.player == player then
							myRank = i
						end
					end
					Push:FireClient(player, "raid", { name = ef.name, hp = ef.hp, maxHp = ef.maxHp, left = c.endsAt - os.clock(), mine = (c.dmg[player] or 0) / ef.maxHp, rank = myRank, top = top })
				else
					Push:FireClient(player, "raid", nil)
				end
			end
			task.wait(1)
		end
	end)
end
function Raid.killed(f: any)
	local c = Raid.cur
	if not c or c.f ~= f then
		return
	end
	Raid.cur = nil
	local R = Config.RAID
	local rank = raidRanking(c)
	local names = {}
	for i = 1, math.min(3, #rank) do
		table.insert(names, string.format("%d. %s %d%%", i, rank[i].player.DisplayName, math.floor(rank[i].dmg / f.maxHp * 100 + 0.5)))
	end
	raidTell("raidAlert", { stage = "win", name = f.name, top = names })
	for i, r in ipairs(rank) do
		local player = r.player
		local p, st = profiles[player], states[player]
		local share = math.clamp(r.dmg / f.maxHp, 0, 1)
		if p and st and share >= R.minShare then
			local k = 0.4 + share
			local gems = math.floor(R.gems * k)
			local coins = math.floor(R.coins * k)
			local scrolls = R.scrolls + (i == 1 and 1 or 0)
			p.skyGems += gems
			p.coins += coins
			p.scrolls += scrolls
			-- 능력치는 내 전투력의 적을 statKills 마리 쓰러뜨린 몫 × (0.3 + 기여) (보스가 아주 세도 터무니없이 커지지 않게)
			local each = math.max(1, math.floor(shareGain(player) * R.statKills * (0.3 + share) * gainMult(p) / #Config.Stats))
			p.counts.raid = (p.counts.raid or 0) + 1
			task.defer(Story.check, player)
			for _, sd in ipairs(Config.Stats) do
				addStat(p, sd.id, each)
			end
			st.dirty = true
			refreshFighter(player)
			Story.check(player)
			Push:FireClient(player, "raidReward", { rank = i, share = share, gems = gems, coins = coins, scrolls = scrolls, stats = each * #Config.Stats })
			pushState(player)
		end
	end
	for _, player in ipairs(playersInSky()) do
		Push:FireClient(player, "raid", nil)
	end
end
-- 때가 되면 알리고 잠시 뒤 내려온다 (천상계에 아무도 없으면 미룬다)
task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	local R = Config.RAID
	local nextAt = os.clock() + R.first
	while true do
		task.wait(1)
		if not Raid.cur and (os.clock() >= nextAt or _G.KwonRaidNow) and #playersInSky() > 0 then
			local now = _G.KwonRaidNow
			_G.KwonRaidNow = nil
			nextAt = os.clock() + R.every
			local warnFor = now and 3 or R.warn
			raidTell("raidAlert", { stage = "warn", name = (Config.Bosses[R.boss] or {}).name, warn = warnFor })
			task.wait(warnFor)
			Raid.spawn()
		end
	end
end)
-- 천궁의 투기장 문: 투기장 가장자리로 (싸우는 중에는 안 된다)
-- 3.99.56판 전생의 업경 (염라전): 비추면 내가 가장 많이 쓰러뜨린 적이 거대해져 심판하러 나온다
local Karma = {}
local karmaActive: { [Player]: any } = {}
function Karma.reflect(player: Player)
	local KM = Config.KARMA_MIRROR
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not KM or not p or not st or not f or f.dead then
		return
	end
	if karmaActive[player] then
		toast(player, "🪞 업경에서 나온 업이 아직 너를 노리고 있다")
		return
	end
	local t = os.clock()
	if t - ((st :: any).karmaAt or -9999) < KM.cd then
		toast(player, string.format("🪞 업경이 아직 흐리다 (%d초)", math.ceil(KM.cd - (t - (st :: any).karmaAt))))
		return
	end
	-- 가장 많이 쓰러뜨린 적 (도감에 센 것)
	local best, bestN = nil, 0
	for id, n in pairs(p.dex or {}) do
		if Config.Enemies[id] and n > bestN then
			best, bestN = id, n
		end
	end
	if not best or bestN < KM.minKills then
		toast(player, string.format("🪞 거울에 아무것도 비치지 않는다. 아직 쌓인 업이 얕다 (한 종류의 적을 %d번 이상 쓰러뜨려야)", KM.minKills))
		return
	end
	local base = Config.Enemies[best]
	local judge = Config.Bosses.yeomra
	local key = "karma_" .. best
	if not Config.Bosses[key] then
		local def = table.clone(base)
		def.name = "업경 · " .. (base.name or best) .. "의 업"
		def.scale = (base.scale or 1) * KM.scale
		def.hp = judge.hp * KM.hpK
		def.posture = judge.posture
		def.mult = judge.mult
		def.speed = math.max(14, (base.speed or 16) * 0.9)
		def.reach = 1.8
		def.patterns = judge.patterns
		def.coins = judge.coins
		def.xp = judge.xp
		def.respawn = 99999
		def.late = true
		def.elite = nil
		Config.Bosses[key] = def
	end
	local at = KM.at + Vector3.new(0, 3, 22)
	local ok, e = pcall(Npc.spawn, key, true, at, "summon")
	if not ok or not e then
		warn("[권왕] 업경 보스 오류:", e)
		return
	end
	;(st :: any).karmaAt = t
	local ef = e.f :: any
	ef.karmaOwner = player
	ef.model:SetAttribute("Label", "🪞 " .. ef.name)
	e.target = f
	karmaActive[player] = ef
	Push:FireClient(player, "dialog", { who = "🪞 전생의 업경", title = string.format("%s · %s번", base.name or best, bestN), text = string.format("거울 속에서 네가 쓰러뜨린 %s %s마리의 업이 하나로 엉긴다. 그 무게만큼 커진 업이 너를 심판하러 걸어 나온다.", base.name or best, Config.formatNumber(bestN)) })
	Push:FireAllClients("karmaRise", { m = ef.model, at = at })
	task.delay(KM.life, function()
		if karmaActive[player] == ef then
			karmaActive[player] = nil
			if not ef.dead then
				Npc.despawn(ef)
				if player.Parent then
					toast(player, "🪞 업이 거울 속으로 돌아갔다")
				end
			end
		end
	end)
end
function Karma.killed(player: Player, f: any)
	local KM = Config.KARMA_MIRROR
	local p, st = profiles[player], states[player]
	if karmaActive[player] == f then
		karmaActive[player] = nil
	end
	if not p or not st then
		return
	end
	local got = {}
	local gems = KM.gems * (Premium.owns(player, "gems2x") and 2 or 1)
	p.skyGems += gems
	table.insert(got, "💠 " .. gems)
	p.shards = (p.shards or 0) + KM.shards
	table.insert(got, "🧩 " .. KM.shards)
	p.scrolls += KM.scrolls
	table.insert(got, "📜 " .. KM.scrolls)
	for _ = 1, KM.mats do
		local M = Config.SKY_MATS[math.random(#Config.SKY_MATS)]
		p.mats[M.id] = (p.mats[M.id] or 0) + 1
		table.insert(got, M.icon)
	end
	st.dirty = true
	toast(player, "🪞 업을 끊었다! " .. table.concat(got, " · "))
	pushState(player)
end
-- 3.99.61판 제자 동행: 주인을 따라다니다 주인 곁의 적을 가르친 권법의 연타로 친다.
--   피해는 주인의 힘 × (0.25 + 경지 × 0.03) 몫 (경지 16이면 주인 연타 한 대의 약 70%), 처치와 보상은 주인 몫. 적은 제자를 노리지 않는다
--   제자는 칠 때마다 수련이 쌓여 경지가 오른다
do
	local CP = { tick = 0.2, leash = 70, fight = 34, reach = 6.5, every = 0.85, xp = 0.35, share = 0.25 }
	-- 3.99.64판: 제자는 어느 권법 · 어느 경지든 내 연타의 25% 를 친다 (내 지금 권법의 연타 한 바퀴: 피해 합 ÷ 걸리는 시간)
	local comboRate: { [string]: number } = {}
	local function rawComboDps(styleId: string): number
		local r = comboRate[styleId]
		if r then
			return r
		end
		local st = Config.STYLE_BY_ID[styleId]
		local dmg, dur = 0, 0
		for _, mv in ipairs((st and st.combo) or {}) do
			dur += mv.dur or 0.3
			for _, h in ipairs(mv.hits or {}) do
				dmg += h.dmg or 0
			end
		end
		r = dur > 0 and dmg / dur or 30
		comboRate[styleId] = r
		return r
	end
	local function discipleLevelUp(player: Player, d: any)
		local D = Config.DISCIPLE
		local ups = 0
		while d.lv < D.maxLv and d.xp >= Config.discipleNeed(d.lv) do
			d.xp -= Config.discipleNeed(d.lv)
			d.lv += 1
			ups += 1
		end
		if ups > 0 then
			Npc.labelDisciple(player, d)
			toast(player, string.format("🧑‍🎓 %s이(가) 함께 싸우며 %s에 올랐어요", d.name, Config.Realms[d.lv].name))
			pushState(player)
		end
	end
	task.spawn(function()
		while true do
			task.wait(CP.tick)
			for player, st0 in pairs(states) do
				local st = st0 :: any
				local c = st.companion
				local p = profiles[player]
				if c and p and p.disciple then
					local ok, err = pcall(function()
						local m = c.model
						local f = Combat.fighterOfPlayer(player)
						local root = m and m.Parent and m:FindFirstChild("HumanoidRootPart")
						local hum = m and m:FindFirstChildOfClass("Humanoid")
						if not root or not hum then
							st.companion = nil
							return
						end
						if not f or f.dead then
							hum:MoveTo(root.Position)
							return
						end
						local me = f.root.Position
						local rp = root.Position
						-- 너무 멀어지면 (순간이동 · 다른 세계) 곁으로
						if (rp - me).Magnitude > CP.leash then
							m:PivotTo(CFrame.new(me - Combat.look(f) * 4 + Vector3.new(0, 1, 0)))
							return
						end
						-- 주인 곁의 적 가운데 제자에게 가장 가까운 것
						local best, bestD = nil, math.huge
						for _, e in ipairs(Npc.list) do
							local ef = e.f
							-- 혼자 넘어야 하는 싸움 (시험 · 업경 · 탑 · 관문 · 심마 · 미궁) 의 적은 치지 않는다
							local efa = ef :: any
							if ef and not ef.dead and ef.root.Parent and Combat.hostile(f, ef) and not efa.trialOwner and not efa.karmaOwner and not efa.titanOwner and not efa.slayerOwner and not efa.towerOwner and not efa.gateOwner and not efa.simmaOwner and not efa.mazeOwner then
								local ep = ef.root.Position
								if (ep - me).Magnitude <= CP.fight then
									local dd = (ep - rp).Magnitude
									if dd < bestD then
										best, bestD = ef, dd
									end
								end
							end
						end
						if best then
							local ep = best.root.Position
							local flat = Vector3.new(ep.X - rp.X, 0, ep.Z - rp.Z)
							local reach = CP.reach + Combat.bodyPad(best)
							if bestD > reach then
								hum:MoveTo(ep - (flat.Magnitude > 0.1 and flat.Unit or Vector3.zero) * (reach - 1.5))
							else
								hum:MoveTo(rp)
								if flat.Magnitude > 0.1 then
									root.CFrame = CFrame.lookAt(rp, rp + flat)
								end
								local t = os.clock()
								if t >= c.nextAtk then
									c.nextAtk = t + CP.every
									local d = p.disciple
									local style = Config.STYLE_BY_ID[d.style or ""] or Config.STYLE_BY_ID.samjae
									local combo = style and style.combo or {}
									c.combo = c.combo % math.max(1, #combo) + 1
									local mv = combo[c.combo]
									Push:FireAllClients("act", { m = m, pose = mv and mv.pose or "palm_r", dur = 0.38, seq = -2 })
									-- 한 대 = 내 연타 초당 피해 × 25% × 치는 간격 (내 힘 · 권법 배율은 applyHit 이 곱한다)
									local per = rawComboDps(p.style) * CP.share * CP.every
									task.delay(0.14, function()
										if best.dead or not best.root.Parent or f.dead then
											return
										end
										Combat.applyHit(f, best, { dmg = per, posture = per * 0.5, stun = 0.1, kb = 2, range = reach, radius = 5 }, { chain = true, byModel = m, byStyle = d.style, move = { name = (mv and mv.name) or "제자의 주먹", pose = mv and mv.pose } })
									end)
									d.xp = (d.xp or 0) + CP.xp
									discipleLevelUp(player, d)
								end
							end
						else
							-- 주인 오른쪽 뒤를 따라간다
							local look = Combat.look(f)
							local right = Vector3.new(-look.Z, 0, look.X)
							local spot = me - look * 4 + right * 3
							if (rp - spot).Magnitude > 4 then
								hum:MoveTo(spot)
							end
						end
					end)
					if not ok then
						warn("[권왕] 제자 동행 오류:", err)
					end
				end
			end
		end
	end)
end
(_G :: any).KwonKarma = Karma
-- 3.100판 거신의 유적: 세 번 환생한 사람이 깨우면 잠든 거신이 일어난다. 꺾으면 극 거신권 (처음 한 번) 과 보상
local Titan = {}
local titanActive: { [Player]: any } = {}
function Titan.wake(player: Player)
	local TT = Config.TITAN
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not TT or not p or not st or not f or f.dead or not Config.Bosses.titan then
		return
	end
	if (p.rebirth or 0) < TT.rebirth then
		toast(player, string.format("🗿 거신은 미동도 없다. 환생을 %d번 한 몸이어야 깨울 수 있다 (지금 %d번)", TT.rebirth, p.rebirth or 0))
		return
	end
	if titanActive[player] then
		toast(player, "🗿 깨어난 거신이 아직 너를 노리고 있다")
		return
	end
	local t = os.clock()
	if t - ((st :: any).titanAt or -9999) < TT.cd then
		toast(player, string.format("🗿 거신이 다시 깊이 잠들었다 (%d초 뒤에 깨울 수 있다)", math.ceil(TT.cd - (t - (st :: any).titanAt))))
		return
	end
	local at = TT.at + Vector3.new(0, 4, -64) -- 누운 거신의 머리 앞 빈 땅
	local ok, e = pcall(Npc.spawn, "titan", true, at, "summon")
	if not ok or not e then
		warn("[권왕] 거신 보스 오류:", e)
		return
	end
	;(st :: any).titanAt = t
	local ef = e.f :: any
	ef.titanOwner = player
	ef.model:SetAttribute("Label", "🗿 " .. ef.name)
	e.target = f
	titanActive[player] = ef
	Push:FireClient(player, "dialog", { who = "🗿 거신의 유적", title = "잠든 거신", text = "누워 있던 돌산이 움직인다. 천 년 동안 산을 짊어지고 잠들어 있던 거신이 눈을 뜬다. 그 주먹을 꺾는 자만이 거신의 힘을 잇는다." })
	Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "tgRise", m = ef.model, at = at, radius = 40, style = "geukgiant" })
	task.delay(TT.life, function()
		if titanActive[player] == ef then
			titanActive[player] = nil
			if not ef.dead then
				Npc.despawn(ef)
				if player.Parent then
					toast(player, "🗿 거신이 다시 잠들었다")
				end
			end
		end
	end)
end
function Titan.killed(player: Player, f: any)
	local TT = Config.TITAN
	local p, st = profiles[player], states[player]
	if titanActive[player] == f then
		titanActive[player] = nil
	end
	if not p or not st then
		return
	end
	local got = {}
	local gems = TT.gems * (Premium.owns(player, "gems2x") and 2 or 1)
	p.skyGems += gems
	table.insert(got, "💠 " .. gems)
	p.shards = (p.shards or 0) + TT.shards
	table.insert(got, "🧩 " .. TT.shards)
	p.scrolls += TT.scrolls
	table.insert(got, "📜 " .. TT.scrolls)
	for _ = 1, TT.mats do
		local M = Config.SKY_MATS[math.random(#Config.SKY_MATS)]
		p.mats[M.id] = (p.mats[M.id] or 0) + 1
		table.insert(got, M.icon)
	end
	st.dirty = true
	if not p.styles.geukgiant then
		grantStyle(player, "geukgiant", true)
		toast(player, string.format("🗿 거신의 힘을 이었다! 극 거신권을 익혔다 · %s", table.concat(got, " · ")))
	else
		toast(player, string.format("🗿 거신을 꺾었다! %s", table.concat(got, " · ")))
	end
	pushState(player)
end
(_G :: any).KwonTitan = Titan
if W.titanAltar then
	W.titanAltar.Triggered:Connect(function(player: Player)
		Titan.wake(player)
	end)
end
Players.PlayerRemoving:Connect(function(player: Player)
	local ef = titanActive[player]
	titanActive[player] = nil
	if ef and not ef.dead then
		pcall(Npc.despawn, ef)
	end
end)
-- 3.101판 낙신대: 다섯 번 환생한 사람이 깨우면 떨어진 신이 일어난다. 꺾으면 극 멸신권 (처음 한 번) 과 보상
local Slayer = {}
local slayerActive: { [Player]: any } = {}
function Slayer.wake(player: Player)
	local SC = Config.SLAYER
	local p, st = profiles[player], states[player]
	local f = Combat.fighterOfPlayer(player)
	if not SC or not p or not st or not f or f.dead or not Config.Bosses.fallengod then
		return
	end
	if (p.rebirth or 0) < SC.rebirth then
		toast(player, string.format("🌘 떨어진 신은 눈을 뜨지 않는다. 환생을 %d번 한 몸이어야 깨울 수 있다 (지금 %d번)", SC.rebirth, p.rebirth or 0))
		return
	end
	if slayerActive[player] then
		toast(player, "🌘 깨어난 신이 아직 너를 내려다보고 있다")
		return
	end
	local t = os.clock()
	if t - ((st :: any).slayerAt or -9999) < SC.cd then
		toast(player, string.format("🌘 신이 다시 잠들었다 (%d초 뒤에 깨울 수 있다)", math.ceil(SC.cd - (t - (st :: any).slayerAt))))
		return
	end
	local at = SC.at + Vector3.new(0, 4, -30)
	local ok, e = pcall(Npc.spawn, "fallengod", true, at, "summon")
	if not ok or not e then
		warn("[권왕] 떨어진 신 보스 오류:", e)
		return
	end
	;(st :: any).slayerAt = t
	local ef = e.f :: any
	ef.slayerOwner = player
	ef.model:SetAttribute("Label", "🌘 " .. ef.name)
	e.target = f
	slayerActive[player] = ef
	Push:FireClient(player, "dialog", { who = "🌘 낙신대", title = "떨어진 신", text = "금 간 후광 아래 무릎 꿇고 있던 것이 고개를 든다. 하늘에서 쫓겨나 이름마저 잃은 신. 그 빛을 끊어 내는 자만이 신을 죽이는 주먹을 얻는다." })
	Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "slayRise", m = ef.model, at = at, radius = 30, life = 2, style = "geukslayer" })
	task.delay(SC.life, function()
		if slayerActive[player] == ef then
			slayerActive[player] = nil
			if not ef.dead then
				Npc.despawn(ef)
				if player.Parent then
					toast(player, "🌘 떨어진 신이 다시 무릎을 꿇었다")
				end
			end
		end
	end)
end
function Slayer.killed(player: Player, f: any)
	local SC = Config.SLAYER
	local p, st = profiles[player], states[player]
	if slayerActive[player] == f then
		slayerActive[player] = nil
	end
	if not p or not st then
		return
	end
	local got = {}
	local gems = SC.gems * (Premium.owns(player, "gems2x") and 2 or 1)
	p.skyGems += gems
	table.insert(got, "💠 " .. gems)
	p.shards = (p.shards or 0) + SC.shards
	table.insert(got, "🧩 " .. SC.shards)
	p.scrolls += SC.scrolls
	table.insert(got, "📜 " .. SC.scrolls)
	for _ = 1, SC.mats do
		local M = Config.SKY_MATS[math.random(#Config.SKY_MATS)]
		p.mats[M.id] = (p.mats[M.id] or 0) + 1
		table.insert(got, M.icon)
	end
	st.dirty = true
	if not p.styles.geukslayer then
		grantStyle(player, "geukslayer", true)
		toast(player, string.format("🌘 신을 끊었다! 극 멸신권을 익혔다 · %s", table.concat(got, " · ")))
	else
		toast(player, string.format("🌘 떨어진 신을 꺾었다! %s", table.concat(got, " · ")))
	end
	pushState(player)
end
(_G :: any).KwonSlayer = Slayer
if W.slayerAltar then
	W.slayerAltar.Triggered:Connect(function(player: Player)
		Slayer.wake(player)
	end)
end
Players.PlayerRemoving:Connect(function(player: Player)
	local ef = slayerActive[player]
	slayerActive[player] = nil
	if ef and not ef.dead then
		pcall(Npc.despawn, ef)
	end
end)
if W.karmaMirror then
	W.karmaMirror.Triggered:Connect(function(player: Player)
		Karma.reflect(player)
	end)
end
Players.PlayerRemoving:Connect(function(player: Player)
	local ef = karmaActive[player]
	karmaActive[player] = nil
	if ef and not ef.dead then
		pcall(Npc.despawn, ef)
	end
end)
if W.raidGate then
	W.raidGate.Triggered:Connect(function(player: Player)
		local f = Combat.fighterOfPlayer(player)
		local isl = Config.SKY_BY_ID[Config.RAID.island]
		if not f or f.dead or not isl then
			return
		end
		if f.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 이동할 수 없어요")
			return
		end
		Combat.dismount(f)
		local char = player.Character
		if char then
			local d = Vector3.new(Config.SKY.islands[1].at.X - isl.at.X, 0, Config.SKY.islands[1].at.Z - isl.at.Z).Unit
			local at = isl.at + d * (isl.radius * 0.6) + Vector3.new(0, 5, 0)
			char:PivotTo(CFrame.lookAt(at, Vector3.new(isl.at.X, at.Y, isl.at.Z)))
		end
		toast(player, Raid.cur and "⚔ 천공 투기장 · 천겁과 싸우는 중!" or "⚔ 천공 투기장 · 천겁이 내려오면 알려 드려요")
	end)
end

-- 3.3판: 마을의 배틀그라운드 문
if W.battle then
	W.battle.Triggered:Connect(function(player: Player)
		local f = Combat.fighterOfPlayer(player)
		if f and f.combatUntil > os.clock() then
			toast(player, "싸우는 중에는 떠날 수 없어요")
			return
		end
		toast(player, "⚔ 배틀그라운드로 가는 중...")
		saveProfile(player)
		task.spawn(function()
			local ok, why = Battle.teleport(player, true)
			if not ok then
				toast(player, "⚠ " .. tostring(why))
			end
		end)
	end)
end
-- 3.58판 마을 · 천궁의 권법 시험장 문
for _, key in ipairs({ "testRoomGateLand", "testRoomGateSky" }) do
	local gate = (W :: any)[key]
	if gate then
		gate.Triggered:Connect(function(player: Player)
			toggleTestRoom(player)
		end)
	end
end
-- 3.9판 권법 시험장의 돌아가는 문
if W.testExit then
	W.testExit.Triggered:Connect(function(player: Player)
		toggleTestRoom(player)
	end)
end
-- 3.19.6판 데미지 챌린지 기둥
if W.challengeStart then
	W.challengeStart.Triggered:Connect(function(player: Player)
		DmgCh.start(player)
	end)
	DmgCh.label = W.challengeBoard
	DmgCh.refresh()
end
-- 3.7판 사부의 부탁: 들판에 놓인 것 (찾기·차례), 1초마다 가야 할 곳 확인
if W.mq then
	for _, it in ipairs(W.mq) do
		it.prompt.Triggered:Connect(function(player: Player)
			if not BATTLE then
				MiniQuest.touch(player, it.sid, it.step, it.idx)
			end
		end)
	end
end
-- 3.87판: 지옥에서 떨어지면 (구역 판 밖으로 밀려나면 8000칸을 땅까지 떨어졌다) 가장 가까운 지옥 구역으로 끌어올린다
local function hellCatch(pl: Player)
	local H = Config.HELL
	local f = Combat.fighterOfPlayer(pl)
	local st = states[pl] :: any
	if not H or not H.y or not H.zones or not f or f.dead or not st then
		return
	end
	local pos = f.root.Position
	if pos.Y > H.y - 300 then
		st.inHellAt = os.clock()
		return
	end
	-- 3.91판: 실제로 떨어지는 중일 때만 (지옥에서 천상계 · 다른 곳으로 옮겨 간 직후엔 끌어올리지 않는다)
	if os.clock() - (st.inHellAt or -99) < 15 and pos.Y < H.y - 40 and pos.Y > H.y - 6000 and f.root.AssemblyLinearVelocity.Y < -25 then
		local best, bd = nil, math.huge
		for _, z in ipairs(H.zones) do
			local d = Vector3.new(pos.X - z.at.X, 0, pos.Z - z.at.Z).Magnitude
			if d < bd then
				best, bd = z, d
			end
		end
		local char = pl.Character
		if best and char then
			char:PivotTo(CFrame.new(best.at + Vector3.new(0, 6, 0)))
			f.root.AssemblyLinearVelocity = Vector3.zero
			st.inHellAt = os.clock()
			toast(pl, "🔥 지옥의 열풍이 떨어지던 몸을 다시 끌어올렸다")
		end
	end
end
if not BATTLE then
	task.spawn(function()
		while true do
			task.wait(0.4)
			for _, pl in ipairs(Players:GetPlayers()) do
				pcall(hellCatch, pl)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in ipairs(Players:GetPlayers()) do
				pcall(MiniQuest.tick, pl)
			end
		end
	end)
end
-- 3.6판 숨은 것들: 돌탑 일곱, 낮잠 자는 고양이, 뽑히지 않는 검, 소원 우물, 오리 가족
if W.eggs then
	local E = Config.EGGS
	local eggAt: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(pl: Player)
		eggAt[pl] = nil
	end)
	local function pick(list: { string }): string
		return list[math.random(1, #list)]
	end
	local CAT = { "고양이가 그르릉거린다", "고양이가 한쪽 눈만 뜨고 너를 본다", "고양이가 기지개를 켜고 다시 잠든다", "고양이가 꼬리로 네 손을 툭 친다", "고양이가 하품을 한다" }
	local SWORD = { "꿈쩍도 않는다", "손바닥만 얼얼하다", "바위가 웃는 것 같다", "검이 너를 시험하는 것 같다", "조금도 움직이지 않는다" }
	local WELL = { "물소리만 들린다", "은자가 바닥에 닿는 소리가 오래 들린다", "우물 속에서 누군가 고맙다고 한 것 같다", "물 위에 네 얼굴이 비친다. 조금 지쳐 보인다", "아무 일도 일어나지 않았다. 아마도" }
	local DUCK = { "꽥!", "꽥꽥!", "새끼 오리들이 줄지어 꽥", "어미 오리가 너를 노려본다", "꽥? 꽥!" }
	for id, pp in pairs(W.eggs) do
		pp.Triggered:Connect(function(player: Player)
			local p, est = profiles[player], states[player]
			if not p or not est or BATTLE then
				return
			end
			local now = os.clock()
			if now - (eggAt[player] or -99) < 0.9 then
				return
			end
			eggAt[player] = now
			local cairnNo = tonumber(string.match(id, "^cairn(%d+)$"))
			if cairnNo then
				local key = "egg_cairn" .. cairnNo
				if p.seen[key] then
					toast(player, "🪨 이미 돌을 올린 돌탑이에요")
					return
				end
				p.seen[key] = true
				p.coins += E.cairnEach.coins
				local n = 0
				for i = 1, #Config.CAIRNS do
					if p.seen["egg_cairn" .. i] then
						n += 1
					end
				end
				toast(player, string.format("🪨 돌탑에 돌 하나를 올렸다 (%d/%d) · 💰 %s", n, #Config.CAIRNS, Config.formatNumber(E.cairnEach.coins)))
				if n >= #Config.CAIRNS and not p.seen.egg_cairnAll then
					p.seen.egg_cairnAll = true
					p.coins += E.cairnAll.coins
					p.scrolls += E.cairnAll.scrolls
					Push:FireClient(player, "dialog", { who = "🪨 일곱 돌탑", title = "길이 답했다",
						text = string.format("강호 곳곳의 돌탑 일곱에 모두 돌을 올렸다. 마지막 돌탑 밑에 누군가 묻어 둔 꾸러미가 있다. 💰 %s 은자와 심법 두루마리 %d개를 얻었다.\n\n...그런데 바람 소리 사이로 무언가 지직거린다. 세상의 남동쪽 맨 끝, 지도에 그려지지 않은 곳에서.", Config.formatNumber(E.cairnAll.coins), E.cairnAll.scrolls) })
				end
			elseif id == "cat" then
				if not p.seen.egg_cat then
					p.seen.egg_cat = true
					p.potions += E.cat.potions
					toast(player, string.format("🐈 고양이가 깔고 자던 금창약 %d병을 내주었다", E.cat.potions))
				else
					toast(player, "🐈 " .. pick(CAT))
				end
			elseif id == "sword" then
				if p.seen.egg_sword then
					toast(player, "🗡 뽑았던 검을 도로 꽂아 두었다. 다음 사람을 위해")
					return
				end
				p.swordPulls = (p.swordPulls or 0) + 1
				local n = p.swordPulls :: number
				if n >= E.sword.pulls then
					p.seen.egg_sword = true
					p.coins += E.sword.coins
					Push:FireClient(player, "dialog", { who = "🗡 바위에 박힌 검", title = "검이 빠졌다",
						text = string.format("백 번째 당기자 검이 스르륵 빠졌다. 칼자루에 칼끝으로 새긴 글이 있다. '백 번을 당긴 이에게 남긴다.' 검은 녹슬었지만, 칼자루 속에서 💰 %s 은자가 쏟아졌다.", Config.formatNumber(E.sword.coins)) })
				elseif n % 10 == 0 then
					toast(player, string.format("🗡 검이 아주 조금 움직인 것 같다 (%d/%d)", n, E.sword.pulls))
				else
					toast(player, "🗡 " .. pick(SWORD))
				end
			elseif id == "well" then
				if p.coins < E.well.cost then
					toast(player, "💰 던질 은자가 모자라요")
					return
				end
				p.coins -= E.well.cost
				local r = math.random()
				if r < 0.02 then
					p.coins += E.well.jackpot
					toast(player, string.format("🪙 우물이 반짝였다! 💰 %s 은자가 솟아올랐다", Config.formatNumber(E.well.jackpot)))
				elseif r < 0.27 then
					p.skyBuffUntil = math.max(p.skyBuffUntil, os.time()) + 300
					toast(player, "🪙 소원이 닿았다. 5분 동안 주는 피해 +15%")
					refreshFighter(player)
				else
					toast(player, "🪙 " .. pick(WELL))
				end
			elseif id == "edge" then
				-- 3.15판 세상 끝 너머 숨은 정원의 상자 (처음 한 번)
				if p.seen.egg_edge then
					toast(player, "🌫 상자는 비어 있다. 바람만 머문다")
					return
				end
				local EE = E.edge
				p.seen.egg_edge = true
				p.coins += EE.coins
				p.skyGems += EE.gems
				p.scrolls += EE.scrolls
				Push:FireClient(player, "dialog", { who = "🌫 망각의 정원", title = "세상의 끝, 그 너머",
					text = string.format("무너지는 돌길을 건너 아무도 오지 않는 정원에 닿았다. 낡은 상자 속에 쪽지가 있다. '여기까지 온 이에게 남긴다.' 💰 %s 은자 · 💠 천정 %d · 📜 두루마리 %d개를 얻었다.", Config.formatNumber(EE.coins), EE.gems, EE.scrolls) })
			elseif id == "ducks" then
				if not p.seen.egg_ducks then
					p.seen.egg_ducks = true
					p.scrolls += E.ducks.scrolls
					toast(player, "🦆 꽥! 어미 오리가 심법 두루마리 하나를 물어다 주었다")
				else
					toast(player, "🦆 " .. pick(DUCK))
				end
			end
			est.dirty = true
			pushState(player)
		end)
	end
end
-- 3.21판 지옥 입구: 환생 3 이후 희미한 풀 → 저승 방. 사신에게 은자 → 원혼 셋 달래기 → 사슬이 풀리고 큰 포탈이 붉은 오라를 뿜는다
if W.hell or W.hellGrass then
	local H = Config.HELL
	local HW: any = W.hell
	local lastFall: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(pl: Player)
		lastFall[pl] = nil
	end)
	local function wispCount(p: any): number
		local n = 0
		for i = 1, H.wisps do
			if p.seen["hell_wisp" .. i] then
				n += 1
			end
		end
		return n
	end
	-- 희미한 풀: 밟는 순간을 0.25초마다 위치로 확인한다 (Touched는 안 닿는 때가 있다)
	local hintAt: { [Player]: number } = {}
	task.spawn(function()
		local G = H.grass
		while true do
			task.wait(0.25)
			for player, p in pairs(profiles) do
				local ch = player.Character
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") and not BATTLE then
					local d = hrp.Position - G
					if math.abs(d.X) < 8 and math.abs(d.Z) < 8 and d.Y > -6 and d.Y < 12 then
						local now = os.clock()
						if (p.rebirth or 0) >= H.rebirth then
							if now - (lastFall[player] or -99) >= 4 then
								lastFall[player] = now
								local fighter = Combat.fighterOfPlayer(player)
								if fighter and not fighter.dead then
									Train.stop(player)
									Combat.dismount(fighter)
								end
								local model = ch :: Model
								-- 풀이 꺼지며 화면이 어두워지고 암전 사이에 저승 방 높은 곳으로 옮겨져 바닥까지 떨어진다
								Push:FireClient(player, "hellFall", { from = hrp.Position })
								toast(player, "🕳 희미한 풀이 꺼지며 발밑이 사라졌다")
								task.delay(0.55, function()
									if model.Parent and player.Parent then
										model:PivotTo(CFrame.new(H.room + Vector3.new(0, 66, 34)))
										local root2 = model:FindFirstChild("HumanoidRootPart")
										if root2 and root2:IsA("BasePart") then
											root2.AssemblyLinearVelocity = Vector3.new(0, -30, 0)
										end
									end
								end)
								if not p.seen.hell_fell then
									p.seen.hell_fell = true
									-- 3.99.97판: 처음 떨어졌을 때 바닥에 닿은 뒤 지옥 한 바퀴 (첫 입장 비행에서는 뺐다)
									task.delay(2.6, function()
										if player.Parent then
											Push:FireClient(player, "tour", { kind = "hell" })
										end
									end)
									local est = states[player]
									if est then
										est.dirty = true
									end
									Push:FireClient(player, "dialog", { who = "🕳 땅 밑", title = "떨어졌다",
										text = "세상의 끝자락, 아무도 밟지 않던 풀이었다. 어둠 속으로 한참을 떨어져 차가운 돌바닥에 닿았다. 붉은 빛이 번지는 큰 문과, 검은 갓을 쓴 그림자가 보인다." })
								end
							end
						elseif now - (hintAt[player] or -99) > 30 then
							hintAt[player] = now
							toast(player, "🌿 이 풀만 유난히 서늘하다... (세 번 환생한 몸이라면 무언가 느낄지도)")
						end
					end
				end
			end
		end
	end)
	if HW then
		HW.reaper.Triggered:Connect(function(player: Player)
			local p, est = profiles[player], states[player]
			if not p or not est then
				return
			end
			local who = "💀 사신"
			if p.seen.hell_open then
				Push:FireClient(player, "dialog", { who = who, title = "열린 문",
					text = "...사슬은 이미 끊어졌다. 복도 끝, 문이 숨을 쉬는 소리가 들리느냐. 가거라. 저 너머는 이승과 다르다. 몸조심해라." })
			elseif not p.seen.hell_paid then
				if p.coins < H.cost then
					Push:FireClient(player, "dialog", { who = who, title = "산 자의 냄새가 난다",
						text = string.format("...산 사람이 여기까지 왔군. 복도 끝 문을 열고 싶으냐. 삯은 💰 %s 은자다. 지금 가진 것으로는 모자라다. 채워서 오너라. 나는 여기서 기다리고 있으마.", Config.formatNumber(H.cost)) })
					return
				end
				p.coins -= H.cost
				p.seen.hell_paid = true
				Push:FireClient(player, "dialog", { who = who, title = "삯을 받았다",
					text = string.format("💰 %s 은자. ...좋다. 삯은 받았다. 복도 끝 문은 사슬 셋으로 잠겨 있다. 이 방을 떠도는 원혼 셋이 그 사슬을 쥐고 놓지 않는다. 가서 달래라. 달래지 못하면 문도 열리지 않는다. (원혼 %d)", Config.formatNumber(H.cost), H.wisps) })
			elseif wispCount(p) < H.wisps then
				Push:FireClient(player, "dialog", { who = who, title = "아직이다",
					text = string.format("...아직이냐. 원혼은 방 가장자리를 떠돈다. 푸른 불을 따라가라. 울음소리가 들릴 것이다. 달랜 혼 %d / %d.", wispCount(p), H.wisps) })
			else
				p.seen.hell_open = true
				HW.flare(18)
				Push:FireClient(player, "dialog", { who = who, title = "사슬이 끊어졌다",
					text = "......혼들이 가벼워졌구나. 들리느냐. 복도 끝에서 사슬이 끊어지는 소리가. 문 너머에서 뜨거운 바람이 올라온다.\n\n복도를 걸어가 문 앞에 서라." })
			end
			est.dirty = true
			pushState(player)
		end)
		for i, pp in ipairs(HW.wisps) do
			pp.Triggered:Connect(function(player: Player)
				local p, est = profiles[player], states[player]
				if not p or not est then
					return
				end
				local key = "hell_wisp" .. i
				if not p.seen.hell_paid then
					toast(player, "💙 원혼이 너를 힐끗 보고 멀어진다. 먼저 사신과 이야기하자")
				elseif p.seen[key] then
					toast(player, "💙 이미 달랜 혼이다. 편안히 흔들린다")
				else
					p.seen[key] = true
					est.dirty = true
					toast(player, string.format("💙 원혼을 달랬다 (%d/%d)", wispCount(p), H.wisps))
				end
			end)
		end
		HW.portal.Triggered:Connect(function(player: Player)
			local p = profiles[player]
			if not p then
				return
			end
			if not p.seen.hell_open then
				toast(player, "⛓ 사슬이 문을 휘감고 있다. 꿈쩍도 않는다")
				return
			end
			local f = Combat.fighterOfPlayer(player)
			if not f or f.dead then
				return
			end
			if f.combatUntil > os.clock() then
				toast(player, "싸우는 중에는 지옥문을 건널 수 없어요")
				return
			end
			HW.flare(10)
			Push:FireClient(player, "dialog", { who = "🔥 지옥문", title = "붉은 숨",
				text = "문이 열린다. 뜨거운 붉은 기운이 얼굴을 때린다. 사슬이 풀린 문턱 너머로, 끝이 보이지 않는 어둠과 불빛이 펼쳐져 있다.\n\n사신이 뒤에서 중얼거린다. \"...돌아올 수 있을 때 돌아와라.\"" })
			task.delay(1.4, function()
				local ch = player.Character
				local f2 = Combat.fighterOfPlayer(player)
				if ch and f2 and not f2.dead then
					Train.stop(player)
					Combat.dismount(f2)
					ch:PivotTo(CFrame.lookAt(Vector3.new(0, H.y + 5, 70), Vector3.new(0, H.y + 5, 0)))
					toast(player, "🔥 지옥 · 황천 나루")
				end
			end)
		end)
		if W.hellBack then
			W.hellBack.Triggered:Connect(function(player: Player)
				local ch = player.Character
				local f = Combat.fighterOfPlayer(player)
				if ch and f and not f.dead then
					if f.combatUntil > os.clock() then
						toast(player, "싸우는 중에는 문을 건널 수 없어요")
						return
					end
					Combat.dismount(f)
					ch:PivotTo(CFrame.new(H.room + Vector3.new(0, 5, -26)))
					toast(player, "⬆ 저승 방으로 돌아왔어요")
				end
			end)
		end
		HW.exit.Triggered:Connect(function(player: Player)
			local ch = player.Character
			if ch then
				ch:PivotTo(CFrame.new(H.grass + Vector3.new(0, 6, -18)))
				lastFall[player] = os.clock() + 6
				toast(player, "🌿 이승으로 올라왔다")
			end
		end)
	end
end
if W.inn then
	W.inn.Triggered:Connect(function(player: Player)
		local p = profiles[player]
		if not p then
			return
		end
		local f = Combat.fighterOfPlayer(player)
		if f and not f.dead then
			f.hp = f.maxHp
			f.posture = 0
			f.chi = (f :: any).chiMax or Config.CHI_MAX
			Combat.sync(f)
		end
		-- 3.16.4판: 마을 객잔도 깨어날 곳이 된다
		local was = p.spawnAt
		p.spawnAt = nil
		local est = states[player]
		if est then
			est.dirty = true
		end
		toast(player, was and "🛏 푹 쉬었다. 체력과 내공이 가득 찼다 · 이제 쓰러지면 청운 마을에서 깨어난다" or "🛏 푹 쉬었다. 체력과 내공이 가득 찼다")
		pushState(player)
	end)
end
-- 3.16.4판: 강호 곳곳의 주막. 쉬면 체력·내공이 차고 그 주막이 깨어날 곳이 된다
for _, jp in ipairs(W.jumak or {}) do
	jp.prompt.Triggered:Connect(function(player: Player)
		local p = profiles[player]
		local J = Config.JUMAK_BY_ID[jp.id]
		if not p or not J then
			return
		end
		local f = Combat.fighterOfPlayer(player)
		if f and not f.dead then
			f.hp = f.maxHp
			f.posture = 0
			f.chi = (f :: any).chiMax or Config.CHI_MAX
			Combat.sync(f)
		end
		local was = p.spawnAt
		p.spawnAt = J.id
		local est = states[player]
		if est then
			est.dirty = true
		end
		toast(player, was == J.id and ("🏮 " .. J.name .. "에서 푹 쉬었다. 체력과 내공이 가득 찼다") or ("🏮 " .. J.name .. "에서 쉬었다 · 이제 쓰러지면 여기서 깨어난다"))
		pushState(player)
	end)
end
-- 비급 조각 줍기 (다섯을 모으면 무극신권)
for i, frag in ipairs(W.fragments or {}) do
	frag.Triggered:Connect(function(player: Player)
		local p = profiles[player]
		if not p or p.fragments[tostring(i)] then
			return
		end
		p.fragments[tostring(i)] = true
		local n = countKeys(p.fragments)
		Push:FireClient(player, "fragment", { n = n, total = #Config.Fragments })
		if n >= #Config.Fragments then
			grantStyle(player, "mugeuk", true)
		end
		states[player].dirty = true
		Story.event(player, "fragment")
		pushState(player)
	end)
end
for _, info in ipairs(W.train or {}) do
	info.prompt.Triggered:Connect(function(player: Player)
		Train.start(player, info)
	end)
	if info.hard then
		info.hard.Triggered:Connect(function(player: Player)
			Train.start(player, info, true)
		end)
	end
end

------------------------------------------------------------------------
-- 들어오고 나가기
------------------------------------------------------------------------
------------------------------------------------------------------------
-- 로벅스 상품 (게임패스)
------------------------------------------------------------------------
Premium = {}
local Marketplace: any = nil
pcall(function()
	Marketplace = game:GetService("MarketplaceService")
end)

function Premium.owns(player: Player, id: string): boolean
	local st = states[player]
	return st ~= nil and st.owned ~= nil and st.owned[id] == true
end

function Premium.grant(player: Player, id: string)
	local st = states[player]
	if not st then
		return
	end
	st.owned = st.owned or {}
	st.owned[id] = true
	-- 자동 수련을 처음 얻으면 바로 켠다
	local p = profiles[player]
	if p and (id == "autoTrain" or id == "autoTrain2") and p.autoOn == nil then
		p.autoOn = true
	end
	-- 3.41판 게임패스 권법: 패스가 있으면 그 권법을 익힌다. 방금 샀으면 바로 든다
	local pdef = Config.PREMIUM_BY_ID[id]
	if p and pdef and pdef.style and Config.STYLE_BY_ID[pdef.style] then
		local had = p.styles[pdef.style] == true
		grantStyle(player, pdef.style, not had)
		if (states[player] :: any).premiumLoaded and not had then
			p.style = pdef.style
			local psd = Config.STYLE_BY_ID[pdef.style]
			toast(player, string.format(psd.enh and "%s %s을(를) 익혔어요! 권법 창에서 강화할 수 있어요" or "%s %s을(를) 익혔어요!", psd.icon, psd.name))
			refreshFighter(player)
			updateTag(player)
		end
	end
	-- VIP: 머리 위 왕관을 바로 단다
	if id == "vip" then
		updateTag(player)
	end
	-- 3.38판 심법 넷째 칸: 바로 효과를 다시 센다
	if id == "slot4" then
		refreshFighter(player)
	end
	-- 청룡을 사면 바로 고른다
	if p and id == "dragon" and (states[player] :: any).premiumLoaded then
		p.mountSel = "dragon"
		toast(player, "🐉 청룡을 얻었어요! V로 타기")
	end
	pushState(player)
end

-- 들어올 때 가진 게임패스를 확인한다
function Premium.load(player: Player)
	if not Marketplace then
		local st0 = states[player]
		if st0 then
			(st0 :: any).premiumLoaded = true
		end
		return
	end
	-- 3.70판: 게임을 만든 계정은 로블록스가 모든 게임패스의 주인으로 친다 (사지 않아도 청룡 · 자동 수련이 켜졌다).
	-- 만든 사람 · 스튜디오는 들어올 때 저절로 켜지 않는다 (테스트 창의 💎 상품으로 켜 본다)
	local creator = RunService:IsStudio() or (game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId)
	if creator and not Config.CREATOR_GETS_PASSES then
		local st0 = states[player]
		if st0 then
			(st0 :: any).premiumLoaded = true
		end
		return
	end
	for _, it in ipairs(Config.Premium) do
		if it.gamepass > 0 then
			local ok, has = pcall(function()
				return Marketplace:UserOwnsGamePassAsync(player.UserId, it.gamepass)
			end)
			if ok and has then
				Premium.grant(player, it.id)
			end
		end
	end
	-- 3.40판: 여기까지는 들어올 때의 확인 (이 뒤에 얻는 것은 방금 산 것)
	local st = states[player]
	if st then
		(st :: any).premiumLoaded = true
	end
end

function Premium.prompt(player: Player, id: string)
	local it = Config.PREMIUM_BY_ID[id]
	if not it then
		return
	end
	if Premium.owns(player, id) then
		toast(player, "이미 가지고 있어요")
		return
	end
	if it.gamepass <= 0 or not Marketplace then
		toast(player, "아직 판매 준비 중이에요 (이 서버의 판에는 게임패스 번호가 없어요)")
		return
	end
	pcall(function()
		Marketplace:PromptGamePassPurchase(player, it.gamepass)
	end)
end

-- 3.40판 개발자 상품: 영수증을 기록에 남기고 저장된 뒤에야 '받았다'고 알린다 (같은 구매를 두 번 주지 않는다)
function Premium.promptProduct(player: Player, id: string)
	local it = Config.PRODUCT_BY_ID[id]
	if not it then
		return
	end
	if it.productId <= 0 or not Marketplace then
		toast(player, "아직 판매 준비 중이에요")
		return
	end
	pcall(function()
		Marketplace:PromptProductPurchase(player, it.productId)
	end)
end
-- 3.99.32판 후원 순위 (열 명, 1분마다 새로)
Donate = { cache = nil :: any, at = 0 }
function Donate.top(): { any }
	if Donate.cache and os.clock() - Donate.at < 60 then
		return Donate.cache
	end
	local rows = {}
	local ds = Board.store("donate")
	if ds then
		local ok, page = pcall(function()
			return ds:GetSortedAsync(false, 10):GetCurrentPage()
		end)
		if ok and type(page) == "table" then
			for _, e in ipairs(page) do
				if (tonumber(e.value) or 0) > 0 then
					table.insert(rows, { name = Board.name(tonumber(e.key) or 0), amount = e.value })
				end
			end
		end
	end
	Donate.cache, Donate.at = rows, os.clock()
	return rows
end
local Product = {}
function Product.give(player: Player, p: Profile, it: any)
	local g = it.give
	if g.donate then
		-- 3.99.32판 후원: 힘은 주지 않는다. 고맙다는 말 · 이름 앞 💝 · 후원 순위
		p.donated = (p.donated or 0) + g.donate
		Push:FireAllClients("toast", string.format("💝 %s님이 %s (R$ %d) 을(를) 후원했어요! 고맙습니다", player.DisplayName, it.name, it.price))
		task.spawn(function()
			local ds = Board.store("donate")
			if ds then
				pcall(function()
					ds:SetAsync(tostring(player.UserId), p.donated)
				end)
			end
		end)
		Donate.cache = nil
	elseif g.coins then
		local n = Config.productCoins((Calc.realm(p))) * g.coins
		p.coins += n
		toast(player, string.format("💰 은자 %s을(를) 받았어요", Config.formatNumber(n)))
	elseif g.elixir then
		p.elixirUntil = math.max(os.time(), p.elixirUntil) + g.elixir
		toast(player, "🧪 소환단 한 시간! 수련이 두 배")
	elseif g.scrolls then
		p.scrolls += g.scrolls
		toast(player, string.format("📜 심법 두루마리 %d장을 받았어요", g.scrolls))
	end
	updateTag(player)
	pushState(player)
end
if Marketplace then
	pcall(function()
		Marketplace.ProcessReceipt = function(info: any)
			local player = Players:GetPlayerByUserId(info.PlayerId)
			local p, st = player and profiles[player], player and states[player]
			if not player or not p or not st or not st.canSave then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			local key = tostring(info.PurchaseId)
			local list = p.receipts :: { string }
			if table.find(list, key) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			local it: any = nil
			for _, x in ipairs(Config.PRODUCTS) do
				if x.productId > 0 and x.productId == info.ProductId then
					it = x
				end
			end
			for _, x in ipairs(Config.DONATIONS) do
				if x.productId > 0 and x.productId == info.ProductId then
					it = x
				end
			end
			if not it then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			Product.give(player, p, it)
			table.insert(list, key)
			while #list > 50 do
				table.remove(list, 1)
			end
			st.dirty = true
			saveProfile(player)
			-- 저장이 안 됐으면 다음에 다시 묻는다 (영수증이 이미 기록에 있어 두 번 주지 않는다)
			if st.dirty then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end)
end

if Marketplace then
	pcall(function()
		Marketplace.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
			if not bought then
				return
			end
			for _, it in ipairs(Config.Premium) do
				if it.gamepass == passId then
					Premium.grant(player, it.id)
					toast(player, "💎 " .. it.name .. "을(를) 얻었어요! 고마워요")
					Push:FireClient(player, "premium", { id = it.id })
				end
			end
		end)
	end)
end

-- 자동 수련: 수련 화면 안에서만. 박자가 돌아올 때마다 대신 눌러 준다 (보통 '좋음', 고급 '완벽').
-- 사람이 박자를 맞춰 누르는 것보다 빠르지 않다 (손이 편해질 뿐, 더 세지지 않는다)
task.spawn(function()
	while true do
		task.wait(0.2)
		local now = os.clock()
		for player, st in pairs(states) do
			local p = profiles[player]
			local tr = st.training
			if p and p.autoOn and tr and tr.kind ~= "simma" then
				local adv = Premium.owns(player, "autoTrain2")
				if adv or Premium.owns(player, "autoTrain") then
					local info = Config.Training[tr.kind]
					local period = (info and info.period) or Config.TRAIN_JUDGE.period
					if tr.hard then
						period = Config.HARD_TRAIN.period
					end
					if now >= ((st.autoAt or 0) :: number) then
						st.autoAt = now + period
						Train.hit(player, adv and "perfect" or "good", nil)
					end
				end
			end
		end
	end
end)

local function setupCharacter(player: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root or not hum:IsA("Humanoid") then
		return
	end
	hum.BreakJointsOnDeath = false
	hum.MaxHealth = 1e9
	hum.Health = 1e9
	hum.JumpPower = 55
	hum.UseJumpPower = true
	local p = profiles[player]
	if not p then
		return
	end
	local f = Combat.register(char, { player = player, name = player.DisplayName, hp = Config.maxHp(p.stats.vit), style = p.style })
	if TEST_INF[player] then
		char:SetAttribute("TestInf", true)
	end
	char:SetAttribute("PvpOff", p.pvpOff == true)
	f.iframeUntil = os.clock() + 2
	refreshFighter(player)
	if BATTLE then
		f.hp = f.maxHp
		Battle.onCharacter(player, char)
		task.defer(function()
			if char.Parent then
				char:PivotTo(Battle.spawnCF(player))
				Battle.shield(f)
				Combat.sync(f)
			end
		end)
	end
	char.AncestryChanged:Connect(function()
		if not char.Parent then
			Combat.unregister(char)
		end
	end)
	local st = states[player]
	if st then
		st.training = nil
	end
	-- 3.16.4판: 들어올 때도 마지막으로 쉰 주막 앞에서
	local J = not BATTLE and p.spawnAt and Config.JUMAK_BY_ID[p.spawnAt]
	if J then
		task.defer(function()
			if char.Parent then
				char:PivotTo(Config.jumakSpawn(J))
			end
		end)
	end
end

local function onPlayerAdded(player: Player)
	local st: State = { canSave = false, dirty = false, tester = false, reqWindow = 0, reqCount = 0, training = nil, trainAt = 0, ringIdx = 1, potionAt = 0 }
	states[player] = st
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local realmValue = Instance.new("StringValue")
	realmValue.Name = "경지"
	realmValue.Value = "삼류"
	realmValue.Parent = ls
	local coinValue = Instance.new("StringValue")
	coinValue.Name = "은자"
	coinValue.Value = "0"
	coinValue.Parent = ls
	ls.Parent = player
	local profile, ok
	if isTester(player) then
		profile, ok = defaultProfile(), false
		st.tester = true
	else
		profile, ok = loadProfile(player)
		st.loadedAt = os.time()
		st.savedAt = os.clock()
	end
	if not player.Parent then
		return
	end
	-- 누구나 삼재권 하나는 몸에 지니고 시작한다
	if not profile.styles.samjae then
		profile.styles.samjae = true
	end
	if profile.style == "" then
		profile.style = "samjae"
	end
	if BATTLE then
		-- 배틀그라운드: 메인 월드 기록은 읽기만 (여기서는 절대 저장하지 않는다). 익힌 권법은 모두 숙련 끝까지 연 것으로
		ok = false
		for id in pairs(profile.styles) do
			local m = Calc.mastery(profile, id)
			m.lv = math.max(m.lv, 20)
		end
		Battle.join(player)
	end
	profiles[player] = profile
	st.canSave = ok
	-- 3.99.26판 자리를 비운 동안의 수련: 몸이 스스로 조금씩 수련한다 (10분 이상, 여덟 시간까지)
	if not BATTLE and ok then
		local O = Config.OFFLINE
		local last = profile.lastSeen or 0
		local away = last > 0 and (os.time() - last) or 0
		profile.lastSeen = os.time()
		if away >= O.minSec then
			local secs = math.min(away, O.maxSec)
			local idx = Calc.realm(profile)
			local total = O.perSec * O.rate * secs * Config.trainMult(idx) * gainMult(profile)
			local cur, nxt = Config.Realms[idx], Config.Realms[idx + 1]
			local gap = nxt and (nxt.need - cur.need) or cur.need * 0.1
			total = math.min(total, gap * O.gapCap)
			local each = math.floor(total / 4)
			if each > 0 then
				local got = 0
				for _, sid in ipairs({ "str", "vit", "agi", "chi" }) do
					got += addStat(profile, sid, each)
				end
				if got > 0 then
					st.dirty = true
					local h, m = math.floor(secs / 3600), math.floor(secs % 3600 / 60)
					local when = h > 0 and string.format("%d시간 %d분", h, m) or string.format("%d분", m)
					task.delay(4, function()
						if player.Parent then
							toast(player, string.format("🧘 자리를 비운 %s 동안 몸이 스스로 수련했다 · 능력치 +%s", when, Config.formatNumber(got)))
						end
					end)
				end
			end
		end
	end
	-- 3.99.30판 문하생: 들어와 있는 동안 문하생 마당에 선다
	if not BATTLE and ok and profile.disciple then
		task.spawn(function()
			pcall(Npc.spawnDisciple, player, profile.disciple)
		end)
	end
	-- 3.99.27판 출석: 하루에 한 번 (한국 시각 자정에 바뀐다). 이어서 들어올수록 크고 일곱째 날이 가장 크다. 하루라도 빠지면 첫날부터
	-- 3.99.96판: 테스트 계정 (Studio) 에도 돈다 (저장하지 않는 임시 기록이라 들어올 때마다 1일째). 예전엔 저장이 될 때만 돌아 Studio 에서 한 번도 안 떴다
	if not BATTLE and (ok or st.tester) then
		local A = Config.ATTEND
		local today = math.floor((os.time() + A.tz) / 86400)
		local lastDay = profile.attDay or 0
		-- 3.99.80판: 들어온 날 수만큼 쌓인다 (빠져도 끊기지 않는다). 100일을 채우면 끝
		local fresh = today > lastDay and (profile.attTotal or 0) < A.total
		if not fresh then
			task.delay(7, function()
				if player.Parent then
					Push:FireClient(player, "attend", { day = profile.attTotal or 0, total = A.total, fresh = false, coinUnit = Config.productCoins((Calc.realm(profile))) })
				end
			end)
		end
		if fresh then
			local streak = (lastDay == today - 1) and ((profile.attStreak or 0) + 1) or 1
			profile.attTotal = (profile.attTotal or 0) + 1
			profile.attDay, profile.attStreak = today, streak
			local day = profile.attTotal
			local rw = A.days[day]
			local idx = Calc.realm(profile)
			local got = {}
			if rw.coins then
				local c = rw.coins * Config.productCoins(idx)
				profile.coins += c
				table.insert(got, "💰 " .. Config.formatNumber(c))
			end
			if rw.shards then
				profile.shards = (profile.shards or 0) + rw.shards
				table.insert(got, "🧩 " .. rw.shards)
			end
			if rw.scrolls then
				profile.scrolls += rw.scrolls
				table.insert(got, "📜 " .. rw.scrolls)
			end
			if rw.gems then
				profile.skyGems += rw.gems
				table.insert(got, "💠 " .. Config.formatNumber(rw.gems))
			end
			-- 3.99.79판 출석 권법: 7일째 칠성보권 · 31일째 광음신권 (이미 익혔으면 비급 조각으로)
			local gotStyle = nil
			if rw.style and Config.STYLE_BY_ID[rw.style] then
				if profile.styles[rw.style] then
					profile.shards = (profile.shards or 0) + (rw.alt or 0)
					table.insert(got, "🧩 " .. (rw.alt or 0))
				else
					gotStyle = rw.style
					local sd = Config.STYLE_BY_ID[rw.style]
					table.insert(got, sd.icon .. " " .. sd.name)
				end
			end
			-- 3.99.78판: 천상 재료 (아무거나 n 개)
			if rw.mats then
				local tally = {}
				for _ = 1, rw.mats do
					local M = Config.SKY_MATS[math.random(#Config.SKY_MATS)]
					profile.mats[M.id] = (profile.mats[M.id] or 0) + 1
					tally[M.id] = (tally[M.id] or 0) + 1
				end
				for _, M in ipairs(Config.SKY_MATS) do
					if tally[M.id] then
						table.insert(got, M.icon .. " " .. tally[M.id])
					end
				end
			end
			st.dirty = true
			task.delay(7, function()
				if player.Parent then
					toast(player, string.format("📅 출석 %d일째 · %s", day, table.concat(got, "  ")))
					Push:FireClient(player, "attend", { day = day, total = A.total, fresh = true, style = gotStyle, coinUnit = Config.productCoins(idx) })
					if gotStyle then
						task.delay(2.5, function()
							if player.Parent then
								grantStyle(player, gotStyle, true)
							end
						end)
					end
				end
			end)
		end
	end
	if not BATTLE and ok then
		-- 배틀그라운드에서 쌓은 기록을 받는다: 쓰러뜨린 수 (무쌍신권), 은자
		task.spawn(function()
			local kills, coins = Battle.claim(player)
			local p = profiles[player]
			if not p then
				return
			end
			if kills > p.pvpWins then
				p.pvpWins = kills
				st.dirty = true
			end
			if coins > 0 then
				p.coins += coins
				st.dirty = true
				toast(player, string.format("⚔ 배틀그라운드 몫 💰 %s 은자를 받았어요", Config.formatNumber(coins)))
			end
			local PS = Config.PVP_STYLE
			if p.pvpWins >= PS.wins and not p.styles[PS.style] then
				grantStyle(player, PS.style, false)
				toast(player, "⚔ 배틀그라운드에서 " .. PS.wins .. "명을 쓰러뜨렸다! " .. Config.STYLE_BY_ID[PS.style].name .. "을(를) 얻었어요")
			end
			pushState(player)
		end)
	end
	player.CharacterAdded:Connect(function(char)
		setupCharacter(player, char)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
	pushState(player)
	task.spawn(Premium.load, player)
	-- 3.102.39판: 들어오자마자 이미 이룬 이야기 목표를 넘긴다 (기록을 옮겨 이미 숙련 5인데 '숙련 3 만들기' 에 멈춰 있었다. 싸워야만 다시 셌다)
	task.delay(5, function()
		if player.Parent and profiles[player] then
			Story.check(player)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	if BATTLE then
		Battle.leave(player)
	end
	Tower.ended(player, "left")
	Maze.ended(player, "left")
	pcall(Npc.despawnDisciple, player)
	-- 시험 중에 나가면 시험의 상대를 거둔다 (쓰러지지 않는 사부가 남지 않게)
	pcall(Trial.ended, player, false)
	-- 관문·윤회의 시련 중에 나가면 수호자를 거둔다 (주인 없는 보스가 남지 않게)
	pcall(Gate.ended, player, false)
	saveProfile(player, true)
	profiles[player] = nil
	states[player] = nil
	TEST_INF[player] = nil
	riteBusy[player] = nil
	mazeRewardAt[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
Players.PlayerRemoving:Connect(function(pl: Player)
	tpRetried[pl] = nil
	Battle.lastTry[pl] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

task.spawn(function()
	while true do
		task.wait(SAVE_INTERVAL)
		for player, st in pairs(states) do
			-- 바뀐 게 있거나, 오래 저장하지 않았으면 (세션 표시가 낡지 않게) 저장
			if st.dirty or os.clock() - (st.savedAt or 0) > LOCK_SEC * 0.6 then
				task.spawn(saveProfile, player)
			end
		end
	end
end)

-- 서버가 닫힐 때: 모두 저장하고 저장이 끝날 때까지 (최대 25초) 기다린다
game:BindToClose(function()
	if BATTLE then
		Battle.saveAll()
	end
	for player in pairs(profiles) do
		task.spawn(saveProfile, player, true)
	end
	local t0 = os.clock()
	task.wait(0.5)
	while saving > 0 and os.clock() - t0 < 25 do
		task.wait(0.25)
	end
end)

------------------------------------------------------------------------
-- 사부와 적 (몸 만들기는 시간이 걸릴 수 있어 맨 나중에, 따로)
------------------------------------------------------------------------
task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	local ok, err = pcall(Npc.spawnMasters, function(player: Player, styleId: string)
		local p = profiles[player]
		if not p then
			return
		end
		if not p.found[styleId] then
			p.found[styleId] = true
			Story.event(player, "found")
		end
		local m = Config.MASTERS[styleId]
		local sdef = Config.STYLE_BY_ID[styleId]
		if sdef and sdef.realmReq and not p.styles[styleId] and Calc.realm(p) < sdef.realmReq then
			Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = string.format("...아직 이르다. %s에 이르거든 다시 오너라.", Config.Realms[sdef.realmReq].name) })
			return
		end
		local req = sdef and sdef.styleReq and Config.STYLE_BY_ID[sdef.styleReq]
		if req and not sdef.geuk and not p.styles[styleId] and not p.styles[req.id] then
			Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = (styleId == "ilwol" or styleId == "yeonggeop") and string.format("...해와 달을 쥐려면 먼저 세상의 처음을 알아야 한다. %s을(를) 익히고 다시 오너라.", req.name) or string.format("...아직 그릇이 작다. %s을(를) 익히고 다시 오너라.", req.name) })
			return
		end
		if not p.styles[styleId] and Config.GEUK_REQ[styleId] then
			local ok, msg = geukCheck(p, styleId)
			if not ok then
				Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = "...극은 한 번의 삶으로는 닿지 않는다. " .. msg .. "." })
				return
			end
		end
		if not p.styles[styleId] and not p.trials[styleId] and Config.TRANSCEND_REQ[styleId] then
			local ok, msg = transcendCheck(p, styleId, "challenge")
			if not ok then
				Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = "...초월은 아무에게나 열리지 않는다. " .. msg .. ". 시련을 청하려면 " .. matList(Config.TRANSCEND_REQ[styleId].challenge) .. ", 배우려면 " .. matList(Config.TRANSCEND_REQ[styleId].learn) .. "을(를) 가져오너라." })
				return
			end
		end
		-- 3.7판: 두 번 환생해야 만나 주는 사부 (몽유권)
		if sdef and sdef.rebirthReq and not p.styles[styleId] and (p.rebirth or 0) < sdef.rebirthReq then
			Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = styleId == "hojeop" and string.format("...깊은 잠에 든 노인은 깨지 않는다. 환생을 %d번 거친 혼이라야 이 꿈에 들어설 수 있을 듯하다.", sdef.rebirthReq) or string.format("...한 번의 삶으로는 모자라다. 환생을 %d번 거친 몸이라야 내 앞에 설 수 있다.", sdef.rebirthReq) })
			return
		end
		-- 3.7판 사부의 부탁: 다 들어주어야 시험을 낸다
		if not p.styles[styleId] and not p.trials[styleId] and MiniQuest.has(styleId) and not MiniQuest.done(p, styleId) then
			MiniQuest.talk(player, styleId)
			return
		end
		if not p.styles[styleId] and not p.trials[styleId] then
			-- 아직 시험을 안 넘었다: 사부가 시험을 낸다
			Push:FireClient(player, "dialog", { who = m.name, title = "‘" .. m.quote .. "’", text = (function()
				local kind, need = Config.trialNeed(styleId)
				local K = Config.TRIAL_KINDS[kind]
				local what = K and (K.icon .. " " .. K.title .. ": " .. string.format(K.ask, need)) or "먼저 내 분신을 꺾어라."
				return "제자가 되고 싶다면 시험을 넘어라. " .. what .. " 준비가 되면 다시 말을 걸어라. (다시 T를 누르면 시험이 시작된다)"
			end)(), trial = styleId })
			local st = states[player]
			if st and (st :: any).trialAsk == styleId then
				(st :: any).trialAsk = nil
				Trial.start(player, styleId)
			elseif st then
				(st :: any).trialAsk = styleId
			end
			return
		end
		Push:FireClient(player, "open", { page = "styles", style = styleId, master = true })
	end)
	if not ok then
		warn("[권왕] 사부 만들기 오류:", err)
	end
	-- 3.99.3판: 천상 · 지옥 줄기의 사람
	for _, ln in ipairs({ "sky", "hell" }) do
		local okL, errL = pcall(Npc.spawnLineGiver, ln, function(player: Player)
			Story.talkLine(player, ln)
		end)
		if not okL then
			warn("[권왕] 이야기 사람 오류", ln, errL)
		end
	end
	ok, err = pcall(Npc.spawnElder, function(player: Player)
		Story.talk(player)
	end)
	if not ok then
		warn("[권왕] 장로 만들기 오류:", err)
	end
	ok, err = pcall(Npc.populate)
	if not ok then
		warn("[권왕] 적 만들기 오류:", err)
	end
	Npc.start()
end)

-- 사부를 찾았는가 (사부가 사는 지역에 한 번 들어가면 찾은 것, 숨은 사부는 가까이 가야)
local masterRegion: { [string]: any } = {}
for _, r in ipairs(Config.Regions) do
	if r.master then
		masterRegion[r.master] = r
	end
end
local function visited(pos: Vector3, id: string, m: any): boolean
	if m.secret then
		return (pos - m.at).Magnitude < 50
	end
	local r = masterRegion[id]
	if r and math.abs(pos.X - r.center.X) <= r.size.X / 2 and math.abs(pos.Z - r.center.Z) <= r.size.Z / 2 and pos.Y < Config.SKY.y - 200 then
		return true
	end
	-- 2.7.3판: 한 번 다녀간 곳은 물음표가 사라진다. 천상의 사부는 그 섬에 들어가기만 해도, 그 밖의 사부는 그 근처(120칸)만 지나가도 찾은 것
	local isl = m.regionId and m.at.Y > Config.SKY.y - 300 and Config.skyIslandAt(pos)
	if isl and isl.id == m.regionId then
		return true
	end
	return (pos - m.at).Magnitude < 120
end
task.spawn(function()
	if BATTLE then
		return -- 배틀그라운드에는 없다
	end
	while true do
		task.wait(1)
		for player, p in pairs(profiles) do
			local f = Combat.fighterOfPlayer(player)
			if f and not f.dead then
				-- 2.7.7판: 이야기 '천상의 문' (하늘에 올랐는가)
				-- 3.99.3판: 천상 · 지옥에 처음 발을 디디면 그 줄기의 이야기가 열린다
				local pos0 = f.root.Position
				local lnNew = (Config.inHell(pos0) and "hell") or ((pos0.Y > Config.SKY.y - 300) and "sky") or nil
				if lnNew and not p.seen[lnNew .. "_line"] then
					p.seen[lnNew .. "_line"] = true
					states[player].dirty = true
					local info = Config.STORY_LINE_INFO[lnNew]
					toast(player, string.format("%s %s이(가) 이야기를 들려줄 사람을 기다린다 (%s)", info.icon, lnNew == "sky" and "천궁" or "황천 나루", info.who))
					pushState(player)
				end
				if f.root.Position.Y > Config.SKY.y - 300 then
					local ch = Config.Story[p.story]
					if ch and ch.goal.kind == "sky" then
						Story.event(player, "sky")
					end
				end
				for id, m in pairs(Config.MASTERS) do
					if not p.found[id] and visited(f.root.Position, id, m) then
						p.found[id] = true
						states[player].dirty = true
						Push:FireClient(player, "found", { style = id, master = m.name, region = m.region })
						Story.event(player, "found")
						pushState(player)
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- 3.29판 신의 동굴: 북서쪽 끝의 사람 모양 돌 (환생 다섯 번 + 은자) → 땅 밑 어두운 동굴 → 대좌 셋에 극 권법을 하나씩 장착해 기운을 보낸다 → 컷씬
------------------------------------------------------------------------
if W.sin and not BATTLE then
	local S = Config.SINROAD
	local SW = W.sin
	local function fadeTo(player: Player, pos: CFrame)
		local ch = player.Character
		if not ch then
			return
		end
		Push:FireClient(player, "hellFall", {})
		task.delay(0.55, function()
			if ch.Parent and player.Parent then
				ch:PivotTo(pos)
				local r2 = ch:FindFirstChild("HumanoidRootPart")
				if r2 and r2:IsA("BasePart") then
					r2.AssemblyLinearVelocity = Vector3.zero
					r2.Anchored = false
				end
			end
		end)
	end
	local function clearOffers(p: any)
		for _, id in ipairs(Config.SIN_NEED) do
			p.seen["sin_off_" .. id] = nil
		end
		for i = 1, 3 do
			p.seen["sin_slot" .. i] = nil
		end
	end
	local function toCave(player: Player)
		local p = profiles[player]
		if p then
			clearOffers(p)
		end
		SW.reset()
		local fighter = Combat.fighterOfPlayer(player)
		if fighter and not fighter.dead then
			Train.stop(player)
			Combat.dismount(fighter)
		end
		fadeTo(player, CFrame.lookAt(S.room + Vector3.new(0, 5, 52), S.room + Vector3.new(0, 5, 0)))
	end
	local function toSurface(player: Player)
		fadeTo(player, CFrame.lookAt(S.statue + Vector3.new(0, 5, 18), S.statue + Vector3.new(0, 5, 0)))
	end
	local function inCave(player: Player): boolean
		local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return r ~= nil and r:IsA("BasePart") and (r.Position - S.room).Magnitude < 130
	end
	local who = "🗿 사람 모양 돌"
	SW.statue.Triggered:Connect(function(player: Player)
		local p, est = profiles[player], states[player]
		if not p or not est then
			return
		end
		if p.styles.sinsamjae then
			Push:FireClient(player, "dialog", { who = who, title = "이미 이룬 자", text = "...돌은 말이 없다. 이 돌이 너에게 더 줄 것은 없다." })
			return
		end
		if (p.rebirth or 0) < S.rebirth then
			Push:FireClient(player, "dialog", { who = who, title = "아직 이르다", text = string.format("...돌은 말이 없다. 다만 손바닥을 대면 차가운 울림이 전해진다. 이 길은 환생을 %d번 거친 혼에게만 열린다 (지금 %d번).", S.rebirth, p.rebirth or 0) })
			return
		end
		local miss = Sin.missing(p)
		if #miss > 0 then
			Push:FireClient(player, "dialog", { who = who, title = "기운이 모자라다", text = "...돌 속에서 셋의 빈자리가 느껴진다. 극 권법 셋 (극 일월 · 극 공백 · 극 광속)을 모두 익히고 오너라. 아직 " .. table.concat(miss, ", ") .. "." })
			return
		end
		if not p.seen.sin_paid then
			if p.coins < S.cost then
				Push:FireClient(player, "dialog", { who = who, title = "바칠 것이 모자라다", text = string.format("...돌 앞에 은자를 바쳐야 길이 열린다. 💰 %s 은자. 지금 가진 것으로는 닿지 않는다.", Config.formatNumber(S.cost)) })
				return
			end
			p.coins -= S.cost
			p.seen.sin_paid = true
			Push:FireClient(player, "dialog", { who = who, title = "길이 열린다", text = string.format("💰 %s 은자를 바쳤다. 돌이 낮게 울리며 발밑이 꺼진다. 어두운 동굴 속 제단에서, 극 권법을 하나씩 장착해 세 대좌에 기운을 보내라.", Config.formatNumber(S.cost)) })
		else
			toast(player, "🗿 돌이 다시 길을 연다")
		end
		est.dirty = true
		pushState(player)
		task.delay(0.8, function()
			toCave(player)
		end)
	end)
	SW.exit.Triggered:Connect(function(player: Player)
		if inCave(player) then
			toSurface(player)
		end
	end)
	for i, pr in ipairs(SW.pads) do
		pr.Triggered:Connect(function(player: Player)
			local p, est = profiles[player], states[player]
			if not p or not est or not inCave(player) then
				return
			end
			if p.styles.sinsamjae then
				toast(player, "이미 신 삼재권을 익혔어요")
				return
			end
			local cur = p.style
			local sd = type(cur) == "string" and Config.STYLE_BY_ID[cur] or nil
			if not sd or not table.find(Config.SIN_NEED, sd.id) then
				toast(player, "🌑 극 권법 (극 일월 · 극 공백 · 극 광속) 하나를 장착하고 오세요" .. (sd and (" · 지금: " .. sd.name) or ""))
				return
			end
			if p.seen["sin_off_" .. sd.id] then
				toast(player, "🌑 " .. sd.name .. "의 기운은 이미 보냈어요. 다른 극 권법을 장착하세요")
				return
			end
			if p.seen["sin_slot" .. i] then
				toast(player, "🌑 이 대좌에는 이미 기운이 들어 있어요")
				return
			end
			p.seen["sin_off_" .. sd.id] = true
			p.seen["sin_slot" .. i] = true
			local n = 0
			for k = 1, 3 do
				if p.seen["sin_slot" .. k] then
					n += 1
				end
			end
			SW.light(i, sd.color)
			SW.coreLevel(n)
			local ch = player.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			Push:FireAllClients("sinOffer", { from = hrp and hrp.Position or SW.sockets[i].Position, at = SW.sockets[i].Position, core = SW.core.Position, color = sd.color, n = n })
			toast(player, string.format("🌠 %s의 기운을 보냈다 (%d / 3)", sd.name, n))
			if n >= 3 then
				-- 셋이 모이면: 핵이 터질 듯 빛나고 제단 앞에서 컷씬이 시작된다
				task.delay(2.2, function()
					if not inCave(player) or p.styles.sinsamjae then
						return
					end
					local ch2 = player.Character
					if ch2 then
						ch2:PivotTo(CFrame.lookAt(S.room + Vector3.new(0, 4, 16), S.room + Vector3.new(0, 4, 0)))
					end
					task.delay(0.3, function()
						Sin.rite(player, true, function()
							clearOffers(p)
							SW.reset()
							if inCave(player) then
								toSurface(player)
							end
						end)
					end)
				end)
			end
		end)
	end
end

------------------------------------------------------------------------
-- 3.9판 목인 세우기: 마을 입구의 튜토리얼 목인 셋, 권법 시험장의 작은 목인 다섯 · 큰 목인 셋 (자리를 정확히 맞춘다)
------------------------------------------------------------------------
if not BATTLE then
	-- 3.20.2판: 목인 관리자. 목인이 사라지거나 (지워짐 · 허공으로 떨어짐) 쓰러지면 5초 안에 제자리에 다시 세운다
	-- (예전엔 서버가 시작할 때 한 번만 세워서, 무슨 까닭으로든 없어지면 영영 안 보였다)
	task.spawn(function()
		task.wait(3)
		local spots: { { typeId: string, at: Vector3, region: string, e: any } } = {}
		local function add(typeId: string, at: Vector3, region: string)
			table.insert(spots, { typeId = typeId, at = at, region = region, e = nil })
		end
		for _, x in ipairs({ -12, 0, 12 }) do
			add("dummy", Vector3.new(x, 0, -48 - (x == 0 and 3 or 0)), "tutorial")
		end
		local TR = Config.TEST_ROOM
		if TR then
			for k = -2, 2 do
				add("dummy", TR.at + Vector3.new(k * 22, 0, -40), "testroom")
			end
			for k = -1, 1 do
				add("bigdummy", TR.at + Vector3.new(k * 50, 0, -110), "testroom")
			end
			local TC = Config.TEST_CORNERS
			if TC then
				for k = -1, 1 do
					add("practice", TR.at + TC.parry + Vector3.new(k * 18, 0, 0), "testroom")
				end
				add("cdummy", TR.at + TC.challenge + Vector3.new(0, 0, -14), "testroom")
			end
		end
		local function stand(sp: any)
			local ok, e = pcall(Npc.spawn, sp.typeId, false, sp.at, sp.region)
			if not ok then
				warn("[권왕] 목인 세우기 오류:", sp.typeId, e)
				return
			end
			if e and e.f and e.f.model then
				local def = Config.Enemies[sp.typeId]
				local h = 3 * (def and def.scale or 1)
				local face = Vector3.new(sp.at.X, sp.at.Y, sp.at.Z + 10)
				pcall(function()
					e.f.model:PivotTo(CFrame.lookAt(sp.at + Vector3.new(0, h, 0), face + Vector3.new(0, h, 0)))
				end)
				e.home = sp.at
				e.spot = sp.at + Vector3.new(0, h, 0)
				sp.e = e
			end
		end
		while true do
			for _, sp in ipairs(spots) do
				-- 3.27.10판: 한 자리에서 오류가 나도 관리자가 멈추지 않게 (멈추면 목인이 영영 안 돌아왔다)
				local ok, err = pcall(function()
					local e = sp.e
					local f = e and e.f
					local gone = not f or f.dead or not f.model.Parent or not f.root.Parent or f.root.Position.Y < sp.at.Y - 15 or (f.root.Position - sp.at).Magnitude > 120
					if gone then
						if f then
							pcall(Npc.despawn, f)
							for i = #Npc.list, 1, -1 do
								if Npc.list[i] == e then
									table.remove(Npc.list, i)
								end
							end
						end
						sp.e = nil
						stand(sp)
					end
				end)
				if not ok then
					warn("[권왕] 목인 관리 오류:", sp.typeId, err)
					sp.e = nil
				end
			end
			task.wait(2)
		end
	end)
end

------------------------------------------------------------------------
-- 3.3판 배틀그라운드: 맵을 돌리고 떨어진 사람을 쓰러뜨리고 판 상태를 알린다
------------------------------------------------------------------------
if BATTLE then
	-- 대기실의 싸움터 문과 연습용 목인
	local L = Battle.lobby
	if L then
		L.gate.Triggered:Connect(function(player: Player)
			local msg = Battle.request(player, "battleEnter", nil)
			if msg then
				toast(player, msg)
			end
		end)
		-- 3.60판 투표대 · 권법 고르는 자리
		for i, v in ipairs(L.vote or {}) do
			v.prompt.Triggered:Connect(function(player: Player)
				local msg = Battle.request(player, "battleVote", i)
				if msg then
					toast(player, msg)
				end
			end)
		end
		if L.stylePrompt then
			L.stylePrompt.Triggered:Connect(function(player: Player)
				Push:FireClient(player, "openPage", "styles")
			end)
		end
		task.spawn(function()
			for _, at in ipairs(L.dummies) do
				pcall(Npc.spawn, "dummy", false, at, "test")
			end
		end)
	end
	Battle.start({
		push = Push,
		respawn = respawnPlayer,
		fighter = Combat.fighterOfPlayer,
		kill = function(f: any)
			local la = f.lastAttacker
			local by = (la and la.player and f.combatUntil > os.clock()) and la or nil
			Combat.kill(f, by)
		end,
		realmOf = function(player: Player): number
			local p = profiles[player]
			return p and (Calc.realm(p)) or 1
		end,
	})
end
