-- 탁구 서버: 저장 · 체육관과 탁구대 · 경기 규칙 · 치기 판정 · 서브 · 컴퓨터 상대 · 능력 · 라켓
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Ball = require(ReplicatedStorage:WaitForChild("Ball"))
local P = Config.Phys

local function now(): number
	return workspace:GetServerTimeNow()
end

------------------------------------------------------------------------
-- 통신
------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local function remote(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local Request = remote("Request") -- 사람 → 서버
local StateEv = remote("State") -- 서버 → 사람: 내 기록
local MatchEv = remote("Match") -- 서버 → 모두: 탁구대 상태 (점수 · 누가 서브 · 무슨 일)
local LaunchEv = remote("Launch") -- 서버 → 모두: 공이 새로 날아간다 (출발 상태)
local SwingEv = remote("Swing") -- 서버 → 모두: 누가 어떤 동작
local ToastEv = remote("Toast") -- 서버 → 사람: 알림
local OpenEv = remote("Open") -- 서버 → 사람: 창 열기 (기술 · 스토리)

------------------------------------------------------------------------
-- 기록
------------------------------------------------------------------------
type Profile = {
	level: number, xp: number, points: number, stats: { [string]: number },
	coins: number, rackets: { [string]: boolean }, racket: string, wins: number, losses: number,
	owns: { [string]: boolean },
	-- 러버: 가진 것 · 앞면 · 뒷면 · 앞뒤 색
	rubbers: { [string]: boolean }, front: string, back: string, fc: string, bc: string,
	skills: { [string]: boolean }, story: number, -- 배운 기술 · 깬 스토리 장 수
	shoes: { [string]: boolean }, shoe: string, -- 가진 탁구화 · 신은 것
	tut: number, -- 튜토리얼: 끝낸 단계 수 (99 = 끝 · 건너뜀)
	dDay: string, dWin: number, dRally: number, dPerf: number, dGot: { [string]: boolean }, -- 오늘의 미션 (날짜 · 진행 · 받은 것)
	npc: { [string]: boolean }, -- 탁구 배틀: 이긴 고수
	slots: { fh: { string }, bh: { string }, sp: { string } }, rank: { [string]: number }, sp: number, -- 기술 슬롯 (포핸드 3 · 백핸드 3)
}
local profiles: { [Player]: Profile } = {}
local loaded: { [Player]: boolean } = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("Pingpong_v1")
end)

local function num(v: any, lo: number, hi: number): number
	local n = tonumber(v)
	if not n or n ~= n then
		return lo
	end
	return math.clamp(math.floor(n), lo, hi)
end

local function newProfile(): Profile
	local st = {}
	for _, s in ipairs(Config.Stats) do
		st[s.id] = 0
	end
	return {
		level = 1, xp = 0, points = 0, stats = st, coins = 0, rackets = { basic = true }, racket = "basic", wins = 0, losses = 0, owns = {},
		rubbers = { flat = true }, front = "flat", back = "flat", fc = "red", bc = "black",
		skills = table.clone(Config.START_SKILLS), story = 0,
		shoes = { sneaker = true }, shoe = "sneaker", tut = 0,
		dDay = "", dWin = 0, dRally = 0, dPerf = 0, dGot = {}, npc = {}, slots = Config.cleanSlots(nil), rank = { drive = 1, block = 1, bdrive = 1, bshort = 1 }, sp = 0,
	}
end

local function load(player: Player): Profile
	local p = newProfile()
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync("u" .. player.UserId)
		end)
		loaded[player] = ok
		if ok and type(data) == "table" then
			p.level = num(data.level, 1, 9999)
			p.xp = num(data.xp, 0, 1e9)
			p.points = num(data.points, 0, 9999)
			p.coins = num(data.coins, 0, 1e12)
			p.wins = num(data.wins, 0, 1e9)
			p.losses = num(data.losses, 0, 1e9)
			if type(data.stats) == "table" then
				for _, s in ipairs(Config.Stats) do
					p.stats[s.id] = num(data.stats[s.id], 0, Config.STAT_MAX)
				end
			end
			if type(data.rackets) == "table" then
				for _, r in ipairs(Config.Rackets) do
					if data.rackets[r.id] == true then
						p.rackets[r.id] = true
					end
				end
			end
			if type(data.racket) == "string" and p.rackets[data.racket] then
				p.racket = data.racket
			end
			if type(data.skills) == "table" then
				for _, l in ipairs(Config.Lessons) do
					if data.skills[l.id] == true then
						p.skills[l.id] = true
					end
				end
				-- 새로 생긴 기본 기술 (기본 서브 등) 은 예전 기록에도 준다
				for id in pairs(Config.START_SKILLS) do
					p.skills[id] = true
				end
			elseif type(data.rackets) == "table" then
				-- 예전 기록 (기술을 배우기 전 버전): 다 쓰던 사람이니 기술은 모두 준다
				for _, l in ipairs(Config.Lessons) do
					p.skills[l.id] = true
				end
			end
			p.story = num(data.story, 0, #Config.Story)
			if type(data.npc) == "table" then
				for _, c in ipairs(Config.Challengers) do
					p.npc[c.id] = data.npc[c.id] == true
				end
			end
			p.slots = Config.cleanSlots(data.slots)
			-- 기술 등급 · 기술 포인트. 예전 기록엔 없다: 배운 치기 기술은 1등급, 지금까지 오른 레벨만큼 포인트를 주고 배운 값은 뺀다
			p.rank = {}
			if type(data.rank) == "table" then
				for _, d in ipairs(Config.Shots) do
					local r = num(data.rank[d.id], 0, Config.RANK_MAX)
					if r > 0 then
						p.rank[d.id] = r
					end
				end
				p.sp = num(data.sp, 0, 99999)
				-- 없앤 기술에 쓴 SP 돌려주기
				for id, tier in pairs(Config.REMOVED_TIER) do
					local r = num(data.rank[id], 0, Config.RANK_MAX)
					for k = 1, r do
						p.sp += tier + k - 1
					end
				end
			else
				local earned, spent = 0, 0
				for lv = 2, p.level do
					earned += Config.spForLevel(lv)
				end
				for _, d in ipairs(Config.Shots) do
					if p.skills[d.id] then
						p.rank[d.id] = 1
						if not Config.START_SKILLS[d.id] then
							spent += Config.skillCost(d, 1)
						end
					end
				end
				p.sp = math.max(0, earned - spent)
			end
			for id in pairs(Config.START_SKILLS) do
				if Config.shotDef(id) and not p.rank[id] then
					p.rank[id] = 1
				end
			end
			for _, d in ipairs(Config.Shots) do
				p.skills[d.id] = (p.rank[d.id] or 0) >= 1 or nil
			end
			if type(data.dDay) == "string" then
				p.dDay = data.dDay
				p.dWin = num(data.dWin, 0, 9999)
				p.dRally = num(data.dRally, 0, 9999)
				p.dPerf = num(data.dPerf, 0, 9999)
				if type(data.dGot) == "table" then
					for _, ms in ipairs(Config.Missions) do
						p.dGot[ms.id] = data.dGot[ms.id] == true
					end
				end
			end
			-- 튜토리얼 기록이 없는 예전 사람: 이미 쳐 본 사람이면 끝난 걸로
			if data.tut ~= nil then
				p.tut = num(data.tut, 0, 99)
			elseif p.level > 1 or p.wins + p.losses > 0 then
				p.tut = 99
			end
			if type(data.shoes) == "table" then
				for _, x in ipairs(Config.Shoes) do
					if data.shoes[x.id] == true then
						p.shoes[x.id] = true
					end
				end
				if type(data.shoe) == "string" and p.shoes[data.shoe] then
					p.shoe = data.shoe
				end
			end
			if type(data.rubbers) == "table" then
				for _, r in ipairs(Config.Rubbers) do
					if data.rubbers[r.id] == true then
						p.rubbers[r.id] = true
					end
				end
				for _, k in ipairs({ "front", "back" }) do
					if type(data[k]) == "string" and p.rubbers[data[k]] then
						(p :: any)[k] = data[k]
					end
				end
				for _, k in ipairs({ "fc", "bc" }) do
					if type(data[k]) == "string" and Config.rubberColor(data[k]).id == data[k] then
						(p :: any)[k] = data[k]
					end
				end
				if p.fc == p.bc then
					p.fc, p.bc = "red", "black"
				end
			else
				-- 예전 기록 (라켓 통째로 샀던 때): 산 라켓에 붙어 있던 러버를 그대로 준다
				local gift = { carbon = { "tension" }, spinner = { "tacky" }, thunder = { "hitension" }, phoenix = { "hitension", "tackypro" } }
				for bid, list in pairs(gift) do
					if p.rackets[bid] then
						for _, rid in ipairs(list) do
							p.rubbers[rid] = true
						end
					end
				end
				local g = gift[p.racket]
				if g then
					p.front = g[#g]
				end
			end
		end
	end
	return p
end

local function save(player: Player)
	local p = profiles[player]
	if not p or not store or not loaded[player] then
		return
	end
	pcall(function()
		(store :: DataStore):SetAsync("u" .. player.UserId, {
			level = p.level, xp = p.xp, points = p.points, stats = p.stats, coins = p.coins,
			rackets = p.rackets, racket = p.racket, wins = p.wins, losses = p.losses,
			rubbers = p.rubbers, front = p.front, back = p.back, fc = p.fc, bc = p.bc,
			skills = p.skills, story = p.story, shoes = p.shoes, shoe = p.shoe, tut = p.tut,
			dDay = p.dDay, dWin = p.dWin, dRally = p.dRally, dPerf = p.dPerf, dGot = p.dGot, npc = p.npc, slots = p.slots, rank = p.rank, sp = p.sp,
		})
	end)
end

-- 관리자 (테스트용): Studio 에선 누구나, 라이브에선 게임 만든 사람 (그룹 게임이면 그룹 주인) · Config.ADMINS
local adminCache: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local adminSpeed: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local function isAdmin(player: Player): boolean
	local c = adminCache[player]
	if c ~= nil then
		return c
	end
	local ok = RunService:IsStudio() or table.find(Config.ADMINS, player.UserId) ~= nil
	if not ok and game.CreatorType == Enum.CreatorType.User then
		ok = player.UserId == game.CreatorId
	elseif not ok and game.CreatorType == Enum.CreatorType.Group then
		local s0, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		ok = s0 and rank == 255
	end
	adminCache[player] = ok
	return ok
end
local function adminMul(player: Player): number
	return adminSpeed[player] or 1
end

-- 오늘의 미션: 날짜가 바뀌면 새로
local function daily(p: Profile)
	local d = os.date("!%Y%m%d")
	if p.dDay ~= d then
		p.dDay, p.dWin, p.dRally, p.dPerf, p.dGot = d, 0, 0, 0, {}
	end
end
local function pushState(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	daily(p)
	StateEv:FireClient(player, {
		level = p.level, xp = p.xp, xpNeed = Config.xpNeed(p.level), points = p.points, stats = p.stats,
		coins = p.coins, rackets = p.rackets, racket = p.racket, wins = p.wins, losses = p.losses, owns = p.owns,
		rubbers = p.rubbers, front = p.front, back = p.back, fc = p.fc, bc = p.bc,
		skills = p.skills, story = p.story, shoes = p.shoes, shoe = p.shoe, tut = p.tut,
		dDay = p.dDay, dWin = p.dWin, dRally = p.dRally, dPerf = p.dPerf, dGot = p.dGot, npc = p.npc, slots = p.slots, rank = p.rank, sp = p.sp,
		admin = isAdmin(player), adminSpeed = adminMul(player),
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local lv = ls:FindFirstChild("레벨") :: IntValue?
		if lv then
			lv.Value = p.level
		end
		local w = ls:FindFirstChild("승리") :: IntValue?
		if w then
			w.Value = p.wins
		end
	end
end

-- 미션 진행: win · perfect 는 더하고, rally 는 오늘 최고 기록. 다 채우면 바로 코인
local function mission(player: Player, id: string, v: number)
	local p = profiles[player]
	if not p then
		return
	end
	daily(p)
	if id == "win" then
		p.dWin += v
	elseif id == "perfect" then
		p.dPerf += v
	elseif id == "rally" then
		if v <= p.dRally then
			return
		end
		p.dRally = v
	end
	local prog = { win = p.dWin, rally = p.dRally, perfect = p.dPerf }
	for _, ms in ipairs(Config.Missions) do
		if not p.dGot[ms.id] and (prog[ms.id] or 0) >= ms.need then
			p.dGot[ms.id] = true
			p.coins += ms.coins
			ToastEv:FireClient(player, { text = "오늘의 미션 완료: " .. ms.name .. "  +" .. ms.coins .. " 코인", big = true })
		end
	end
	pushState(player)
end
local function giveXp(player: Player, xp: number, coins: number)
	local p = profiles[player]
	if not p then
		return
	end
	if p.owns.xp2x then
		xp *= 2
	end
	if p.owns.coins2x then
		coins *= 2
	end
	p.xp += xp
	p.coins += coins
	local ups, spUp = 0, 0
	while p.xp >= Config.xpNeed(p.level) do
		p.xp -= Config.xpNeed(p.level)
		p.level += 1
		p.points += 1
		local g = Config.spForLevel(p.level)
		p.sp += g
		spUp += g
		ups += 1
	end
	if ups > 0 then
		ToastEv:FireClient(player, { text = string.format("⬆ 레벨 %d! 능력 점수 +%d, 기술 포인트 +%d", p.level, ups, spUp), big = true })
	end
	pushState(player)
end

------------------------------------------------------------------------
-- 라켓 (오른손에 붙인다. 날 앞면이 손바닥과 나란히: 셰이크핸드)
------------------------------------------------------------------------
local RacketModel = require(ReplicatedStorage:WaitForChild("RacketModel"))
RacketModel.preload()
local ShoeModel = require(ReplicatedStorage:WaitForChild("ShoeModel"))
ShoeModel.preload()
-- 손잡이는 손바닥을 가로질러, 날은 손끝에서 110° 위로 세운다 (팔을 앞으로 들면 날이 몸 앞에 선다)
-- 화면 쪽 (PingClient 의 GRIP) 과 같아야 한다
-- 악수 그립: 라켓은 팔뚝을 따라 손가락 쪽으로 뻗고 엄지 쪽으로 25° 들린다. 면은 손바닥 (포핸드) / 손등 (백핸드) 을 본다
local RACKET_GRIP = CFrame.new(0, -0.2, -0.05) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, math.sin(math.rad(25)), -math.cos(math.rad(25))), Vector3.new(0, -math.cos(math.rad(25)), -math.sin(math.rad(25))))

local function attachRacket(char: Model, lo: any)
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	if not hand or not hand:IsA("BasePart") then
		return
	end
	local old = char:FindFirstChild("Racket")
	if old then
		old:Destroy()
	end
	local m = RacketModel.build(lo, false)
	local handle = m.PrimaryPart :: BasePart
	m:PivotTo(hand.CFrame * RACKET_GRIP)
	local weld = Instance.new("Weld")
	weld.Name = "RacketWeld"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = RACKET_GRIP
	weld.C1 = CFrame.new(0, -0.12 * RacketModel.SCALE, 0) -- 손잡이 가운데보다 조금 아래를 쥔다
	weld.Parent = handle
	m.Parent = char
end

-- 탁구화 신기기 (양발)
local function attachShoes(char: Model, shoeId: string?)
	local old = char:FindFirstChild("Shoes")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Shoes"
	for _, pair in ipairs({ { "LeftFoot", "Left Leg" }, { "RightFoot", "Right Leg" } }) do
		local foot = char:FindFirstChild(pair[1])
		local r6 = false
		if not foot then
			foot = char:FindFirstChild(pair[2])
			r6 = true
		end
		if foot and foot:IsA("BasePart") then
			ShoeModel.wear(shoeId, foot, r6).Parent = folder
		end
	end
	folder.Parent = char
end

------------------------------------------------------------------------
-- 탁구장: 나무 바닥 · 칸마다 빨간 경기 바닥과 파란 칸막이 · 천장 조명 · 벽 현수막
------------------------------------------------------------------------
local world = Instance.new("Folder")
world.Name = "Gym"
world.Parent = workspace

local function part(props: { [string]: any }): BasePart
	local q = Instance.new("Part")
	q.Anchored = true
	q.TopSurface = Enum.SurfaceType.Smooth
	q.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(q :: any)[k] = v
		end
	end
	q.Parent = props.Parent or world
	return q
end

local function surfaceText(p: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?, bg: Color3?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0.6
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "T"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Font = font or Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color
	t.Parent = sg
	return t
end

local HALL_H = Config.HALL_H
-- 건물은 따로 (server/Club.lua): 동네 탁구장. 오픈 월드에선 Config.CLUB_ORIGIN 만 옮긴다
local clubModel = require(script.Parent:WaitForChild("Club")).build(world, Config.CLUB_ORIGIN)
-- 탁구장 밖 동네 (오픈 월드 1단계: 앞 골목길) + 가까이 가면 열리는 유리문
-- 브랜드 매장 문 자리 (PING PRO 말고는 자기 매장 앞에서만 판다)
local brandDoors: { [string]: Vector3 } = {}
do
	local World = require(script.Parent:WaitForChild("World"))
	local town = World.build(world, Config.CLUB_ORIGIN)
	World.doors(clubModel, Config.CLUB_ORIGIN)
	for _, d in ipairs(town:GetDescendants()) do
		local bid = d:IsA("BasePart") and d:GetAttribute("BrandStore")
		if type(bid) == "string" then
			brandDoors[bid] = d.Position
		end
	end
	-- ── 매장 점원: 계산대 뒤에 서서, 손님이 오면 쳐다보고 손 흔들며 인사, 가끔 한마디 ──
	local TS = game:GetService("TweenService")
	-- info = 브랜드 (Config.Brands) 또는 SPIN LAB 안내 (Config.LAB.clerk). store = 그 매장 화면을 여는 브랜드 (없으면 말만)
	local function clerk(bid: string, b: any, spotPos: Vector3, look: Vector3, store: string?)
		local role = b.role or "점원"
		local desc = Instance.new("HumanoidDescription")
		local tones = { Color3.fromRGB(234, 192, 160), Color3.fromRGB(214, 170, 136), Color3.fromRGB(176, 124, 90), Color3.fromRGB(240, 204, 176) }
		local skin = tones[(#bid % #tones) + 1]
		desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
		desc.TorsoColor = b.c
		desc.LeftLegColor, desc.RightLegColor = Color3.fromRGB(34, 34, 40), Color3.fromRGB(34, 34, 40)
		local ok, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not rig then
			return
		end
		local m = rig :: Model
		m.Name = b.name .. " " .. role
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local head = m:FindFirstChild("Head") :: BasePart?
		local torso = m:FindFirstChild("UpperTorso") :: BasePart?
		if not hum or not root or not head or not torso then
			m:Destroy()
			return
		end
		local anim = m:FindFirstChild("Animate")
		if anim then
			anim:Destroy()
		end
		hum.DisplayName = b.name .. " " .. role
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 30
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		root.Anchored = true
		local home = CFrame.lookAt(spotPos, spotPos + look)
		local standY = hum.HipHeight + root.Size.Y / 2
		local function at(look: Vector3): CFrame
			local p0 = spotPos + Vector3.new(0, standY, 0)
			local flat = Vector3.new(look.X, p0.Y, look.Z)
			if (flat - p0).Magnitude < 0.1 then
				return home + Vector3.new(0, standY, 0)
			end
			return CFrame.lookAt(p0, flat)
		end
		root.CFrame = home + Vector3.new(0, standY, 0)
		-- 브랜드 모자 + 앞치마 (몸에 붙인다)
		local function stick(name: string, size: Vector3, cf: CFrame, col: Color3, to: BasePart, shape: Enum.PartType?): BasePart
			local q = Instance.new("Part")
			q.Name = name
			q.Size = size
			if shape then
				q.Shape = shape
			end
			q.Color = col
			q.Material = Enum.Material.Fabric
			q.CanCollide, q.CanQuery, q.CanTouch, q.Massless = false, false, false, true
			q.CFrame = to.CFrame * cf
			local wc = Instance.new("WeldConstraint")
			wc.Part0, wc.Part1 = to, q
			wc.Parent = q
			q.Parent = m
			return q
		end
		local dark = b.c:Lerp(Color3.new(0, 0, 0), 0.55)
		stick("Cap", Vector3.new(0.5, 1.25, 1.25), CFrame.new(0, head.Size.Y * 0.38, 0) * CFrame.Angles(0, 0, math.rad(90)), b.c, head, Enum.PartType.Cylinder)
		stick("CapBrim", Vector3.new(1.1, 0.08, 0.6), CFrame.new(0, head.Size.Y * 0.2, -0.75), dark, head)
		local apron = stick("Apron", Vector3.new(torso.Size.X * 0.8, torso.Size.Y * 1.5, 0.06), CFrame.new(0, -torso.Size.Y * 0.3, -torso.Size.Z / 2 - 0.04), dark, torso)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 60
		sg.Parent = apron
		local tl = Instance.new("TextLabel")
		tl.BackgroundTransparency = 1
		tl.Size = UDim2.fromScale(0.9, 0.22)
		tl.Position = UDim2.fromScale(0.05, 0.12)
		tl.TextScaled = true
		tl.Font = (Enum.Font :: any)[b.font] or Enum.Font.Oswald
		tl.Text = b.name
		tl.TextColor3 = b.c:Lerp(Color3.new(1, 1, 1), 0.4)
		tl.Parent = sg
		-- 말풍선
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 250, 0, 58)
		bb.StudsOffset = Vector3.new(0, 3.1, 0)
		bb.MaxDistance = 40
		bb.Enabled = false
		bb.Parent = head
		local bub = Instance.new("TextLabel")
		bub.Size = UDim2.fromScale(1, 1)
		bub.BackgroundColor3 = Color3.fromRGB(250, 250, 246)
		bub.TextColor3 = Color3.fromRGB(24, 24, 28)
		bub.Font = Enum.Font.GothamBold
		bub.TextSize = 15
		bub.TextWrapped = true
		bub.Parent = bb
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 10)
		cr.Parent = bub
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 5, 1, -12)
		bar.Position = UDim2.new(0, 6, 0, 6)
		bar.BackgroundColor3 = b.c
		bar.BorderSizePixel = 0
		bar.Parent = bub
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 16)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = bub
		local sayN = 0
		local function say(text: string, dur: number)
			sayN += 1
			local n = sayN
			bub.Text = text
			bb.Enabled = true
			task.delay(dur, function()
				if n == sayN then
					bb.Enabled = false
				end
			end)
		end
		-- 손 흔들기 (오른팔을 들어 좌우로)
		local rArm = m:FindFirstChild("RightUpperArm")
		local sh = rArm and rArm:FindFirstChild("RightShoulder") :: Motor6D?
		local c0 = sh and sh.C0
		local waving = false
		local function wave()
			if not sh or not c0 or waving then
				return
			end
			waving = true
			task.spawn(function()
				local up = c0 * CFrame.Angles(math.rad(165), 0, 0)
				TS:Create(sh, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { C0 = up }):Play()
				task.wait(0.24)
				for i = 1, 4 do
					TS:Create(sh, TweenInfo.new(0.18, Enum.EasingStyle.Sine), { C0 = up * CFrame.Angles(0, 0, math.rad(i % 2 == 0 and 22 or -22)) }):Play()
					task.wait(0.19)
				end
				TS:Create(sh, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { C0 = c0 }):Play()
				task.wait(0.3)
				waving = false
			end)
		end
		-- 점원한테도 "구경하기" (문 앞과 같은 매장 화면이 열린다). 안내 직원은 "말 걸기"
		if store then
			root:SetAttribute("BrandStore", store)
		end
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = store and "구경하기" or "말 걸기"
		pr.ObjectText = b.name .. " " .. role
		pr.HoldDuration = 0
		pr.MaxActivationDistance = 9
		pr.RequiresLineOfSight = false
		pr.Parent = root
		pr.Triggered:Connect(function()
			say(b.lines[math.random(1, #b.lines)], 3.5)
		end)
		m.Parent = workspace
		-- 가만히 있을 때도 숨 쉬고 몸을 살짝 움직인다 (로블록스 기본 서 있기 동작) + 가끔 두리번
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = hum
		local function loadAnim(id: string): AnimationTrack?
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. id
			local okA, tr = pcall(function()
				return animator:LoadAnimation(a)
			end)
			return okA and tr or nil
		end
		local idle = loadAnim("507766666")
		local look2 = loadAnim("507766951")
		if idle then
			idle.Looped = true
			idle:Play(0.4)
		end
		-- 가까이 온 손님 보기 · 처음 오면 인사 · 가끔 한마디
		local greeted: { [Player]: number } = {}
		local facing: Player? = nil
		local nextLine = 0
		task.spawn(function()
			while m.Parent do
				task.wait(0.35)
				local best: Player?, bestD, bestPos = nil, 15, Vector3.zero
				for _, pl in ipairs(Players:GetPlayers()) do
					local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if r and r:IsA("BasePart") then
						local d = (r.Position - spotPos).Magnitude
						if d < bestD then
							best, bestD, bestPos = pl, d, r.Position
						end
					end
				end
				local now = os.clock()
				if best then
					TS:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { CFrame = at(bestPos) }):Play()
					if not greeted[best] or now - greeted[best] > 40 then
						greeted[best] = now
						say(b.hi, 4)
						wave()
						nextLine = now + 9
					elseif now > nextLine then
						say(b.lines[math.random(1, #b.lines)], 3.5)
						nextLine = now + math.random(9, 14)
					end
				elseif facing then
					TS:Create(root, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { CFrame = home + Vector3.new(0, standY, 0) }):Play()
				elseif now > nextLine then
					-- 손님이 없을 땐: 가끔 고개 돌려 둘러보거나 몸을 살짝 튼다
					nextLine = now + math.random(6, 11)
					if look2 and math.random() < 0.5 then
						look2:Play(0.3)
					else
						local yaw = math.rad(math.random(-28, 28))
						TS:Create(root, TweenInfo.new(0.9, Enum.EasingStyle.Sine), { CFrame = (home + Vector3.new(0, standY, 0)) * CFrame.Angles(0, yaw, 0) }):Play()
					end
				end
				facing = best
			end
		end)
	end
	-- ── 걷는 동네 사람들: 서버는 몸만 만들어 두고, 걷기는 손님 화면이 (부드럽게) 움직인다 ──
	do
		local walkers = Instance.new("Folder")
		walkers.Name = "Walkers"
		walkers.Parent = workspace
		local lanes = {}
		for _, d in ipairs(town:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "WalkLane" then
				table.insert(lanes, d)
			end
		end
		local rr = Random.new(77)
		local tones = { Color3.fromRGB(234, 192, 160), Color3.fromRGB(214, 170, 136), Color3.fromRGB(176, 124, 90), Color3.fromRGB(240, 204, 176), Color3.fromRGB(120, 84, 60) }
		local tops = { Color3.fromRGB(230, 230, 226), Color3.fromRGB(30, 30, 34), Color3.fromRGB(180, 50, 50), Color3.fromRGB(60, 90, 150), Color3.fromRGB(212, 255, 64),
			Color3.fromRGB(240, 170, 60), Color3.fromRGB(120, 120, 124), Color3.fromRGB(70, 120, 80), Color3.fromRGB(200, 120, 170) }
		local legs = { Color3.fromRGB(34, 34, 40), Color3.fromRGB(50, 70, 110), Color3.fromRGB(150, 140, 120), Color3.fromRGB(70, 70, 74) }
		for i = 1, #lanes * 5 do
			local lane = lanes[(i % #lanes) + 1]
			local desc = Instance.new("HumanoidDescription")
			local skin = tones[rr:NextInteger(1, #tones)]
			desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
			desc.TorsoColor = tops[rr:NextInteger(1, #tops)]
			local lc = legs[rr:NextInteger(1, #legs)]
			desc.LeftLegColor, desc.RightLegColor = lc, lc
			desc.HeightScale = rr:NextNumber(0.92, 1.06)
			desc.WidthScale = rr:NextNumber(0.9, 1.05)
			local ok, rig = pcall(function()
				return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			end)
			if ok and rig then
				local wm = rig :: Model
				wm.Name = "Walker"
				local hum = wm:FindFirstChildOfClass("Humanoid")
				local root = wm:FindFirstChild("HumanoidRootPart") :: BasePart?
				local anim = wm:FindFirstChild("Animate")
				if anim then
					anim:Destroy()
				end
				if hum and root then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
					if not hum:FindFirstChildOfClass("Animator") then
						Instance.new("Animator").Parent = hum
					end
					for _, q in ipairs(wm:GetDescendants()) do
						if q:IsA("BasePart") then
							q.CanCollide = false
							q.CanQuery = false
							q.CanTouch = false
						end
					end
					root.Anchored = true
					local half = lane.Size.X / 2
					local x = lane.Position.X + rr:NextNumber(-half, half)
					root.CFrame = CFrame.new(x, lane.Position.Y + hum.HipHeight + root.Size.Y / 2, lane.Position.Z + rr:NextNumber(-1.5, 1.5))
					wm:SetAttribute("Lane", lane.Position)
					wm:SetAttribute("Half", half)
					wm:SetAttribute("ShopSide", lane:GetAttribute("ShopSide") or 1)
					wm:SetAttribute("Seed", i)
					wm.Parent = walkers
				else
					wm:Destroy()
				end
			end
		end
	end
	for _, d in ipairs(town:GetDescendants()) do
		local cb = d:IsA("BasePart") and d:GetAttribute("Clerk")
		if type(cb) == "string" then
			local lk = d:GetAttribute("Look")
			local look = typeof(lk) == "Vector3" and lk or -Vector3.xAxis
			if Config.Brands[cb] then
				task.spawn(clerk, cb, Config.Brands[cb], d.Position, look, cb)
			elseif cb == "spinlab" then
				task.spawn(clerk, cb, Config.LAB.clerk, d.Position, look, nil)
			end
		end
	end
end
-- 이 물건을 지금 이 자리에서 살 수 있나 (못 사면 이유를 알려 준다)
local function storeOk(player: Player, cat: string, id: string): boolean
	local bid = Config.brandIdOf(cat, id)
	if not bid or not brandDoors[bid] then
		return true
	end
	local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") and (r.Position - brandDoors[bid]).Magnitude < 42 then
		return true
	end
	ToastEv:FireClient(player, { text = Config.Brands[bid].name .. " 매장에서만 팔아요. 상점에서 '길 안내' 를 눌러 보세요" })
	return false
end
do
	-- 시작 자리: 입구 안쪽의 낡은 발판
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(7, 0.2, 4.5)
	spawnLoc.Position = Config.SPAWN
	spawnLoc.Color = Color3.fromRGB(78, 86, 74)
	spawnLoc.Material = Enum.Material.Fabric
	spawnLoc.Duration = 0
	local dec = spawnLoc:FindFirstChildOfClass("Decal")
	if dec then
		dec:Destroy()
	end
	spawnLoc.Parent = world
end

------------------------------------------------------------------------
-- 탁구대
------------------------------------------------------------------------
type Seat = { player: Player?, ai: Model?, aiDef: any?, stats: { [string]: number }, lo: any?, machine: boolean? }
type Tbl = {
	id: number, origin: Vector3, kind: string, aiDef: any?, label: string,
	seats: { A: Seat?, B: Seat? }, score: { A: number, B: number }, server: string, phase: string,
	hitter: string, sim: Ball.State?, simT: number, history: { { t: number, p: Vector3 } }, netTouch: boolean,
	rally: number, serveId: string?, gen: number, startedServe: number, over: boolean,
}
local tables: { Tbl } = {}

local function other(side: string): string
	return side == "A" and "B" or "A"
end
local function sideSign(side: string): number
	return side == "A" and -1 or 1
end

local COURT_X, COURT_Z = Config.COURT_X, Config.COURT_Z -- 칸막이로 둘러싼 경기장
-- 보이는 탁구대 크기 (물리 칸 × 보이는 배율)
local TW, TL, TT, TN = P.W * Config.VIS_XZ, P.L * Config.VIS_XZ, P.TOP * Config.VIS_Y, P.NETH * Config.VIS_Y
local scoreboards: { [number]: { TextLabel } } = {}

local function buildTable(origin: Vector3, label: string, color: Color3, id: number, kind: string)
	local f = Instance.new("Model")
	f.Name = "Table_" .. id
	local function tp(props: { [string]: any }): BasePart
		props.Parent = f
		local q = part(props)
		q.Position = origin + q.Position
		return q
	end
	local white = Color3.fromRGB(245, 245, 245)
	local metal = Color3.fromRGB(46, 48, 54)
	-- 바닥 매트 없음: 동네 탁구장처럼 마루 위에 탁구대만 놓는다
	if kind == "story" then
		-- 스토리 경기장: 금빛 테두리 · 조명탑 · 관중석
		for sx = -1, 1, 2 do
			tp({ Name = "Stand", Size = Vector3.new(6, 2, COURT_Z - 6), Position = Vector3.new(sx * (COURT_X / 2 + 3.5), 1, 0), Color = Color3.fromRGB(50, 54, 70), Material = Enum.Material.Concrete })
			tp({ Name = "Stand", Size = Vector3.new(4, 2, COURT_Z - 6), Position = Vector3.new(sx * (COURT_X / 2 + 4.5), 3, 0), Color = Color3.fromRGB(60, 64, 82), Material = Enum.Material.Concrete })
			for i = -4, 4 do
				local fan = tp({ Name = "Fan", Size = Vector3.new(1, 1.6, 1), Position = Vector3.new(sx * (COURT_X / 2 + 2.8), 2.8, i * 4.5), Color = Color3.fromHSV(((i + 5) * 0.13) % 1, 0.6, 0.9), Material = Enum.Material.SmoothPlastic })
				fan.Shape = Enum.PartType.Ball
				fan.Size = Vector3.new(1.2, 1.2, 1.2)
			end
			for sz = -1, 1, 2 do
				tp({ Name = "LightTower", Size = Vector3.new(0.6, 16, 0.6), Position = Vector3.new(sx * (COURT_X / 2 - 1), 8, sz * (COURT_Z / 2 - 1)), Color = Color3.fromRGB(40, 40, 46), Material = Enum.Material.Metal })
				local head = tp({ Name = "LightHead", Size = Vector3.new(2, 1.2, 2), Position = Vector3.new(sx * (COURT_X / 2 - 1), 16.5, sz * (COURT_Z / 2 - 1)), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon })
				local sl = Instance.new("SpotLight")
				sl.Face = Enum.NormalId.Bottom
				sl.Range = 40
				sl.Angle = 50
				sl.Brightness = 3
				sl.Color = Color3.fromRGB(255, 240, 210)
				sl.Parent = head
			end
		end
		for _, e in ipairs({ { 0, COURT_Z / 2 - 0.3, COURT_X, 0.3 }, { 0, -COURT_Z / 2 + 0.3, COURT_X, 0.3 }, { COURT_X / 2 - 0.3, 0, 0.3, COURT_Z }, { -COURT_X / 2 + 0.3, 0, 0.3, COURT_Z } }) do
			tp({ Name = "GoldEdge", Size = Vector3.new(e[3], 0.1, e[4]), Position = Vector3.new(e[1], 0.1, e[2]), Color = Color3.fromRGB(255, 200, 70), Material = Enum.Material.Neon, CanCollide = false })
		end
	elseif kind == "robot" then
		-- 탁구 로봇: B 쪽 끝 탁구대 위에 물려 둔다 (연습할 때만 보인다)
		local rf = Instance.new("Folder")
		rf.Name = "Robot"
		rf.Parent = f
		local function rp(props: { [string]: any }): BasePart
			local q = tp(props)
			q.CanCollide = false
			q.CastShadow = false
			q:SetAttribute("T", q.Transparency)
			q.Transparency = 1
			q.Parent = rf
			return q
		end
		local z = TL / 2 + 0.15
		local dark = Color3.fromRGB(34, 38, 48)
		rp({ Name = "Clamp", Size = Vector3.new(1.3, 0.45, 0.7), Position = Vector3.new(0, TT - 0.12, z + 0.15), Color = dark, Material = Enum.Material.Metal })
		rp({ Name = "Stem", Size = Vector3.new(0.22, 0.6, 0.22), Position = Vector3.new(0, TT + 0.35, z + 0.25), Color = metal, Material = Enum.Material.Metal })
		rp({ Name = "Head", Size = Vector3.new(0.9, 0.6, 0.9), Position = Vector3.new(0, TT + 0.75, z), Color = Color3.fromRGB(235, 70, 60), Material = Enum.Material.SmoothPlastic })
		rp({ Name = "Face", Size = Vector3.new(0.7, 0.4, 0.05), Position = Vector3.new(0, TT + 0.78, z - 0.46), Color = Color3.fromRGB(15, 18, 24), Material = Enum.Material.SmoothPlastic })
		for sx = -1, 1, 2 do
			rp({ Name = "Eye", Shape = Enum.PartType.Ball, Size = Vector3.new(0.13, 0.13, 0.13), Position = Vector3.new(sx * 0.17, TT + 0.83, z - 0.49), Color = Color3.fromRGB(110, 255, 190), Material = Enum.Material.Neon })
		end
		local nozzle = rp({ Name = "Nozzle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.26, 0.26), Position = Vector3.new(0, TT + 0.64, z - 0.53), Color = Color3.fromRGB(20, 20, 24), Material = Enum.Material.Metal })
		nozzle.CFrame = nozzle.CFrame * CFrame.Angles(0, math.rad(90), 0)
		rp({ Name = "Neck", Size = Vector3.new(0.3, 0.5, 0.3), Position = Vector3.new(0, TT + 1.25, z + 0.35), Color = metal, Material = Enum.Material.Metal })
		rp({ Name = "Hopper", Size = Vector3.new(1.6, 0.9, 1.3), Position = Vector3.new(0, TT + 1.9, z + 0.55), Color = Color3.fromRGB(235, 240, 250), Material = Enum.Material.Glass, Transparency = 0.45 })
		for i = 1, 9 do
			rp({ Name = "HopperBall", Shape = Enum.PartType.Ball, Size = Vector3.new(0.36, 0.36, 0.36), Position = Vector3.new(((i - 1) % 3 - 1) * 0.42, TT + 1.62 + math.floor((i - 1) / 3) * 0.22, z + 0.55 + ((i % 2) - 0.5) * 0.5), Color = (i % 3 == 0) and Color3.fromRGB(250, 250, 250) or Color3.fromRGB(255, 150, 40) })
		end
		local sign = rp({ Name = "RobotSign", Size = Vector3.new(3.2, 0.7, 0.1), Position = Vector3.new(0, TT + 2.75, z + 0.55), Color = Color3.fromRGB(20, 30, 40) })
		surfaceText(sign, Enum.NormalId.Front, "🤖 탁구 로봇", Color3.fromRGB(120, 255, 170))
		for _, g in ipairs(sign:GetChildren()) do
			if g:IsA("SurfaceGui") then
				g.Enabled = false
			end
		end
	elseif kind == "train" then
		-- 공 기계 (B 쪽 끝)
		local mz = TL / 2 + 1.6
		tp({ Name = "MachineBase", Size = Vector3.new(1.6, TT - 0.2, 1.4), Position = Vector3.new(0, (TT - 0.2) / 2, mz), Color = Color3.fromRGB(40, 44, 54), Material = Enum.Material.Metal })
		tp({ Name = "Hopper", Size = Vector3.new(1.8, 1.2, 1.6), Position = Vector3.new(0, TT + 0.4, mz + 0.2), Color = Color3.fromRGB(240, 240, 245), Material = Enum.Material.Glass, Transparency = 0.4 })
		for i = 1, 8 do
			local bb = tp({ Name = "MachineBall", Size = Vector3.new(0.5, 0.5, 0.5), Position = Vector3.new((i % 3 - 1) * 0.5, TT + 0.2 + math.floor(i / 3) * 0.3, mz + 0.2 + (i % 2) * 0.3 - 0.15), Color = Color3.fromRGB(255, 150, 40), CanCollide = false })
			bb.Shape = Enum.PartType.Ball
		end
		tp({ Name = "Nozzle", Size = Vector3.new(0.5, 0.5, 1.2), Position = Vector3.new(0, TT + 0.1, mz - 0.9), Color = Color3.fromRGB(230, 60, 60), Material = Enum.Material.SmoothPlastic })
		local nz = tp({ Name = "MachineSign", Size = Vector3.new(4, 1, 0.2), Position = Vector3.new(0, TT + 1.6, mz + 0.2), Color = Color3.fromRGB(20, 30, 40) })
		surfaceText(nz, Enum.NormalId.Front, "🤖 공 기계", Color3.fromRGB(120, 255, 170))
	end
	-- 탁구대 위로 못 올라가게: 보이지 않는 높은 상자 (탁구대 크기 그대로, 카메라 · 마우스는 통과)
	tp({ Name = "NoClimb", Size = Vector3.new(TW + 0.3, 14, TL + 0.3), Position = Vector3.new(0, 7, 0), Transparency = 1, CanCollide = true, CanQuery = false, CanTouch = false, CastShadow = false })
	-- 탁구대 윗판 · 가장자리 틀 · 흰 줄
	tp({ Name = "Top", Size = Vector3.new(TW, 0.16, TL), Position = Vector3.new(0, TT - 0.08, 0), Color = Color3.fromRGB(22, 62, 128), Material = Enum.Material.SmoothPlastic, Reflectance = 0.1 }) -- 윗판은 살짝 반들반들
	tp({ Name = "Apron", Size = Vector3.new(TW - 0.1, 0.22, TL - 0.1), Position = Vector3.new(0, TT - 0.27, 0), Color = Color3.fromRGB(16, 40, 86), Material = Enum.Material.SmoothPlastic })
	tp({ Name = "LineL", Size = Vector3.new(0.1, 0.02, TL), Position = Vector3.new(-TW / 2 + 0.05, TT + 0.005, 0), Color = white, CanCollide = false })
	tp({ Name = "LineR", Size = Vector3.new(0.1, 0.02, TL), Position = Vector3.new(TW / 2 - 0.05, TT + 0.005, 0), Color = white, CanCollide = false })
	tp({ Name = "LineA", Size = Vector3.new(TW, 0.02, 0.1), Position = Vector3.new(0, TT + 0.005, -TL / 2 + 0.05), Color = white, CanCollide = false })
	tp({ Name = "LineB", Size = Vector3.new(TW, 0.02, 0.1), Position = Vector3.new(0, TT + 0.005, TL / 2 - 0.05), Color = white, CanCollide = false })
	tp({ Name = "LineMid", Size = Vector3.new(0.05, 0.02, TL), Position = Vector3.new(0, TT + 0.005, 0), Color = white, CanCollide = false })
	-- 다리: 양쪽 반대마다 접이식 틀 + 바퀴
	for sz = -1, 1, 2 do
		local zc = sz * (TL / 4)
		for sx = -1, 1, 2 do
			tp({ Name = "Leg", Size = Vector3.new(0.22, TT - 0.4, 0.22), Position = Vector3.new(sx * (TW / 2 - 0.7), (TT - 0.4) / 2 + 0.12, zc + sz * 1.6), Color = metal, Material = Enum.Material.Metal })
			tp({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.28, 0.28), Position = Vector3.new(sx * (TW / 2 - 0.7), 0.14, zc + sz * 1.6), Color = Color3.fromRGB(20, 20, 20) })
		end
		tp({ Name = "Cross", Size = Vector3.new(TW - 1.4, 0.16, 0.16), Position = Vector3.new(0, 0.9, zc + sz * 1.6), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Brace", Size = Vector3.new(0.14, 0.14, 3.4), Position = Vector3.new(-(TW / 2 - 0.7), TT - 0.5, zc), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Brace", Size = Vector3.new(0.14, 0.14, 3.4), Position = Vector3.new(TW / 2 - 0.7, TT - 0.5, zc), Color = metal, Material = Enum.Material.Metal })
	end
	-- 네트: 그물 (세로 · 가로 가는 줄) + 흰 띠 + 기둥과 죔쇠
	tp({ Name = "Net", Size = Vector3.new(TW + 0.9, TN - 0.05, 0.02), Position = Vector3.new(0, TT + (TN - 0.05) / 2, 0), Color = Color3.fromRGB(14, 20, 40), Transparency = 0.55, CanCollide = false, CastShadow = false })
	for i = 0, 30 do
		local x = -(TW + 0.9) / 2 + (TW + 0.9) * i / 30
		tp({ Name = "NetV", Size = Vector3.new(0.015, TN - 0.06, 0.025), Position = Vector3.new(x, TT + (TN - 0.06) / 2, 0), Color = Color3.fromRGB(10, 14, 30), CanCollide = false, CastShadow = false })
	end
	for j = 1, 3 do
		tp({ Name = "NetH", Size = Vector3.new(TW + 0.9, 0.015, 0.025), Position = Vector3.new(0, TT + (TN - 0.05) * j / 4, 0), Color = Color3.fromRGB(10, 14, 30), CanCollide = false, CastShadow = false })
	end
	tp({ Name = "NetTape", Size = Vector3.new(TW + 0.9, 0.07, 0.05), Position = Vector3.new(0, TT + TN - 0.035, 0), Color = white, CanCollide = false })
	for sx = -1, 1, 2 do
		tp({ Name = "Post", Size = Vector3.new(0.1, TN + 0.08, 0.1), Position = Vector3.new(sx * (TW / 2 + 0.45), TT + TN / 2, 0), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Clamp", Size = Vector3.new(0.5, 0.18, 0.22), Position = Vector3.new(sx * (TW / 2 + 0.2), TT - 0.05, 0), Color = metal, Material = Enum.Material.Metal })
	end
	-- 칸막이: 파란 판, 흰 글씨
	local function barrier(cx: number, cz: number, alongX: boolean, len: number)
		local n = math.floor(len / 2.4)
		for i = 0, n - 1 do
			local off = -len / 2 + 1.2 + i * (len / n)
			local pos = alongX and Vector3.new(cx + off, 0.42, cz) or Vector3.new(cx, 0.42, cz + off)
			local size = alongX and Vector3.new(len / n - 0.08, 0.84, 0.12) or Vector3.new(0.12, 0.84, len / n - 0.08)
			local b = tp({ Name = "Barrier", Size = size, Position = pos, Color = color, Material = Enum.Material.Fabric, CanCollide = false })
			if i % 4 == 1 then
				local face = alongX and (cz > 0 and Enum.NormalId.Back or Enum.NormalId.Front) or (cx > 0 and Enum.NormalId.Right or Enum.NormalId.Left)
				local t = surfaceText(b, face, "PING PRO", Color3.fromRGB(225, 225, 215), Enum.Font.Oswald)
				t.TextTransparency = 0.45
				t.Size = UDim2.fromScale(0.6, 0.6)
				t.Position = UDim2.fromScale(0.2, 0.2)
			end
		end
	end
	barrier(0, COURT_Z / 2, true, COURT_X)
	barrier(0, -COURT_Z / 2, true, COURT_X)
	barrier(COURT_X / 2, 0, false, COURT_Z)
	barrier(-COURT_X / 2, 0, false, COURT_Z)
	-- 점수판 (옆에 세운 넘김식 판: 양쪽 면에 같은 점수)
	local sbx = TW / 2 + 4.5
	tp({ Name = "SBLeg", Size = Vector3.new(0.15, 2, 0.15), Position = Vector3.new(sbx, 1, 0), Color = metal, Material = Enum.Material.Metal })
	tp({ Name = "SBFoot", Size = Vector3.new(0.9, 0.1, 0.9), Position = Vector3.new(sbx, 0.05, 0), Color = metal, Material = Enum.Material.Metal })
	local sb = tp({ Name = "Scoreboard", Size = Vector3.new(0.25, 1.5, 3), Position = Vector3.new(sbx, 2.6, 0), Color = Color3.fromRGB(236, 234, 226) })
	local labels = {}
	for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
		local t = surfaceText(sb, face, "0 : 0", Color3.fromRGB(28, 28, 32), Enum.Font.Oswald)
		table.insert(labels, t)
	end
	scoreboards[id] = labels
	-- 벤치 · 수건 상자
	tp({ Name = "Bench", Size = Vector3.new(1.2, 0.25, 5), Position = Vector3.new(-(TW / 2 + 5), 1.2, 0), Color = Color3.fromRGB(200, 160, 110), Material = Enum.Material.Wood })
	for sz = -1, 1, 2 do
		tp({ Name = "BenchLeg", Size = Vector3.new(1, 1.1, 0.15), Position = Vector3.new(-(TW / 2 + 5), 0.55, sz * 2.2), Color = metal, Material = Enum.Material.Metal })
	end
	tp({ Name = "TowelBox", Size = Vector3.new(0.9, 1.1, 0.9), Position = Vector3.new(COURT_X / 2 - 1.2, 0.55, COURT_Z / 2 - 1.2), Color = Color3.fromRGB(30, 60, 130), Material = Enum.Material.SmoothPlastic })
	-- 천장에 매다는 것 (형광등 · 이름판) 은 실내 탁구대만. 강변 야외 코트는 천장이 없어 공중에 떠 보인다
	if kind ~= "street" then
		-- 천장 조명 두 줄
		for sz = -1, 1, 2 do
			-- 형광등: 하얀 갓 + 아래 관 (하나는 살짝 누렇게 바랬다)
			tp({ Name = "LampHousing", Size = Vector3.new(1.2, 0.25, 10), Position = Vector3.new(sz * 5, HALL_H - 1.85, 0), Color = Color3.fromRGB(226, 226, 220), CanCollide = false })
			local lamp = tp({ Name = "Lamp", Size = Vector3.new(0.35, 0.18, 9.4), Position = Vector3.new(sz * 5, HALL_H - 2.05, 0), Color = sz > 0 and Color3.fromRGB(236, 246, 240) or Color3.fromRGB(246, 240, 218), Material = Enum.Material.Neon, CanCollide = false })
			local sl = Instance.new("SurfaceLight")
			sl.Face = Enum.NormalId.Bottom
			sl.Range = 38
			sl.Brightness = 3.4
			sl.Angle = 130 -- 대 사이 바닥까지 넉넉히 비춘다
			sl.Shadows = true
			sl.Color = Color3.fromRGB(255, 250, 238)
			sl.Parent = lamp
			tp({ Name = "LampWire", Size = Vector3.new(0.05, 2, 0.05), Position = Vector3.new(sz * 5, HALL_H - 1, -6), Color = metal, CanCollide = false })
			tp({ Name = "LampWire", Size = Vector3.new(0.05, 2, 0.05), Position = Vector3.new(sz * 5, HALL_H - 1, 6), Color = metal, CanCollide = false })
		end
		-- 이름판 (매달린 표지)
		-- 매달린 판: 하얀 판에 손으로 쓴 글씨 (살짝 비뚤게)
		local plain = ({ robot = "Robot", pvp = "Free Play", train = "Lessons", story = "Match", ai = "Practice" } :: any)[kind] or label
		local sign = tp({ Name = "Sign", Size = Vector3.new(6, 1.4, 0.12), Position = Vector3.new(0, HALL_H - 4.5, 0), Color = Color3.fromRGB(238, 234, 222), CanCollide = false })
		sign.CFrame = sign.CFrame * CFrame.Angles(0, 0, math.rad((id % 3 - 1) * 1.5))
		for _, fc in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local t = surfaceText(sign, fc, plain .. " #" .. id, Color3.fromRGB(46, 46, 52), Enum.Font.PermanentMarker)
			t.TextTransparency = 0.08
		end
		for sx = -1, 1, 2 do
			tp({ Name = "SignWire", Size = Vector3.new(0.04, 3.8, 0.04), Position = Vector3.new(sx * 2.6, HALL_H - 1.9, 0), Color = metal, CanCollide = false })
		end
	end
	f.Parent = world
	return f
end

local TABLE_DEFS = Config.Tables

local startMatch, leaveTable -- 아래에서 채운다

local KIND_LABEL = { pvp = "🏓 사람끼리 대결", train = "🎓 기술 연습대", story = "📖 스토리 경기장", robot = "🤖 탁구 로봇", street = "⚔ RIVERSIDE COURT" }
local KIND_COLOR = { street = Color3.fromRGB(30, 70, 58), ai = Color3.fromRGB(44, 62, 96), robot = Color3.fromRGB(44, 62, 96), pvp = Color3.fromRGB(70, 48, 52), train = Color3.fromRGB(44, 80, 62), story = Color3.fromRGB(96, 76, 40) } -- 바랜 천 칸막이
for i, d in ipairs(TABLE_DEFS) do
	local aiDef = d.ai and Config.AI[d.ai] or nil
	local label = d.kind == "ai" and (aiDef.title and ("👑 " .. aiDef.title .. ", " .. aiDef.name .. " 에게 도전") or ("🤖 컴퓨터, " .. aiDef.name)) or KIND_LABEL[d.kind]
	local model = buildTable(d.pos, label, d.club == "lab" and Color3.fromRGB(26, 26, 30) or KIND_COLOR[d.kind], i, d.kind)
	local t: Tbl = {
		id = i, origin = d.pos, kind = d.kind, aiDef = aiDef, label = label,
		seats = {}, score = { A = 0, B = 0 }, server = "A", phase = "idle", hitter = "A",
		sim = nil, simT = 0, history = {}, netTouch = false, rally = 0, serveId = nil, gen = 0, startedServe = 0, over = false,
	}
	table.insert(tables, t);
	(t :: any).prompts = {};
	(t :: any).robotF = model:FindFirstChild("Robot")
	-- 끝의 노란 동그라미: 다가가서 E (휴대폰은 눌러서). 연습대 · 스토리는 A 쪽 하나만
	for _, side in ipairs(d.kind == "street" and {} or ((d.kind == "train" or d.kind == "story" or d.kind == "robot") and { "A" } or { "A", "B" })) do
		local pad = part({ Name = "Pad" .. side, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.4, 3.4), CFrame = CFrame.new(Config.toWorld(d.pos, Vector3.new(0, 0, sideSign(side) * (P.L / 2 + 3.2))) + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 214, 90), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Parent = model })
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = d.kind == "robot" and "로봇 메뉴" or d.kind == "ai" and (aiDef and aiDef.title and "에이스에게 도전" or "컴퓨터와 치기") or (d.kind == "pvp" and "여기서 치기" or (d.kind == "train" and "기술 배우기" or "스토리 보기"))
		pr.ObjectText = label
		pr.HoldDuration = 0.2
		pr.MaxActivationDistance = 10
		pr.RequiresLineOfSight = false
		pr.Parent = pad;
		(t :: any).prompts[side] = { pr = pr, pad = pad }
		pr.Triggered:Connect(function(player)
			if d.kind == "train" then
				OpenEv:FireClient(player, "skills")
			elseif d.kind == "story" then
				OpenEv:FireClient(player, "story")
			elseif d.kind == "robot" then
				if t.phase ~= "idle" or t.seats.A or t.seats.B then
					ToastEv:FireClient(player, { text = "이 로봇은 지금 다른 사람이 쓰는 중이에요" })
				else
					OpenEv:FireClient(player, "robot", t.id)
				end
			else
				startMatch(t, side, player)
			end
		end)
	end
end

local function seatOf(player: Player): (Tbl?, string?)
	for _, t in ipairs(tables) do
		for _, side in ipairs({ "A", "B" }) do
			local s = (t.seats :: any)[side]
			if s and s.player == player then
				return t, side
			end
		end
	end
	return nil, nil
end

local function charOf(seat: Seat?): Model?
	if not seat then
		return nil
	end
	if seat.ai then
		return seat.ai
	end
	return seat.player and seat.player.Character or nil
end

local function nameOf(seat: Seat?): string
	if not seat then
		return "(빈 자리)"
	end
	if seat.ai then
		return seat.ai.Name
	end
	if seat.machine then
		return "🤖 공 기계"
	end
	return seat.player and seat.player.DisplayName or "?"
end

local function broadcast(t: Tbl, msg: string?, extra: { [string]: any }?)
	local a, b = t.seats.A, t.seats.B
	local d = {
		id = t.id, phase = t.phase, score = t.score, server = t.server,
		nameA = nameOf(a), nameB = nameOf(b),
		userA = a and a.player and a.player.UserId or 0, userB = b and b.player and b.player.UserId or 0,
		aiA = a and a.ai or nil, aiB = b and b.ai or nil,
		msg = msg,
	}
	if extra then
		for k, v in pairs(extra) do
			d[k] = v
		end
	end
	local tt = t :: any
	if tt.drill then
		d.drill = { id = tt.drill.id, done = tt.drill.done, need = tt.drill.need, practice = tt.drill.practice, tries = tt.drill.tries, total = tt.drill.total }
	end
	if tt.story then
		d.story = tt.story
	end
	MatchEv:FireAllClients(d)
	-- 경기 중엔 E 표시와 노란 동그라미를 숨긴다
	for side, pp in pairs(tt.prompts or {}) do
		local free = t.phase == "idle" or (t.kind == "pvp" and (t.seats :: any)[side] == nil)
		pp.pr.Enabled = free
		pp.pad.Transparency = free and 0.35 or 1
	end
	local sb = scoreboards[t.id]
	if sb then
		local txt = t.phase == "idle" and "– : –" or string.format("%d : %d", t.score.A, t.score.B)
		for _, l in ipairs(sb) do
			l.Text = txt
		end
	end
end

-- 탁구대 기준 좌표 ↔ 세계 좌표
local function toLocal(t: Tbl, w: Vector3): Vector3
	return Config.toLocal(t.origin, w)
end

local function launch(t: Tbl, s: Ball.State, kind: string)
	t.sim = Ball.copy(s)
	t.simT = now();
	(t :: any).launchT = t.simT
	t.history = { { t = t.simT, p = s.p } }
	LaunchEv:FireAllClients(t.id, { p = s.p, v = s.v, w = s.w, t0 = t.simT, kind = kind })
end

local function stand(t: Tbl, side: string, x: number, back: number)
	local c = charOf((t.seats :: any)[side])
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local sg = sideSign(side)
		local pos = Config.toWorld(t.origin, Vector3.new(x, 0, sg * (P.L / 2 + back))) + Vector3.new(0, 3, 0)
		root.CFrame = CFrame.lookAt(pos, pos - Vector3.new(0, 0, sg))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

------------------------------------------------------------------------
-- 점수
------------------------------------------------------------------------
local aiPlan -- 아래에서 채운다
local npcB: any = {} -- 탁구 배틀 (맨 아래에서 채운다): onClear(t), onEnd(t, player, won)
local aiServe

local function serverFor(t: Tbl): string
	local total = t.score.A + t.score.B
	local first = t.server -- 경기 첫 서버는 startMatch 에서 정해 firstServer 에 둔다
	first = (t :: any).firstServer or first
	local turns
	if t.score.A >= Config.POINTS_TO_WIN - 1 and t.score.B >= Config.POINTS_TO_WIN - 1 then
		-- 듀스: 한 점마다
		turns = math.floor((Config.POINTS_TO_WIN - 1) * 2 / Config.SERVES_EACH) + (total - (Config.POINTS_TO_WIN - 1) * 2)
	else
		turns = math.floor(total / Config.SERVES_EACH)
	end
	return turns % 2 == 0 and first or other(first)
end

local finishMatch

local function readyServe(t: Tbl)
	t.phase = "ready"
	t.server = (t :: any).drill and "A" or serverFor(t)
	t.sim = nil
	t.gen += 1
	t.startedServe = os.clock()
	-- 서버는 자기 쪽 끝줄 뒤로, 받는 쪽은 조금 뒤에
	stand(t, t.server, 0.8 * -sideSign(t.server), 1.2)
	stand(t, other(t.server), 0, 2.5)
	local serverSeat = (t.seats :: any)[t.server]
	broadcast(t, nil)
	if serverSeat and serverSeat.ai then
		aiServe(t, t.server, t.gen)
	end
end

local nextDrill, finishLesson -- 아래 (기술 연습) 에서 채운다

local function point(t: Tbl, winner: string, why: string)
	if t.phase == "dead" or t.phase == "idle" then
		return
	end
	-- 이번 점의 랠리 길이 → 사람 선수의 "랠리" 미션
	local rallyN = (t :: any).rallyN or 0
	;(t :: any).rallyN = 0
	if rallyN > 0 then
		for _, sd in ipairs({ "A", "B" }) do
			local seat = (t.seats :: any)[sd]
			if seat and seat.player then
				task.defer(mission, seat.player, "rally", rallyN)
			end
		end
	end
	local dr = (t :: any).drill
	if dr then
		-- 기술 연습: 점수 대신 성공 수
		t.phase = "dead"
		t.gen += 1
		local served = dr.served == true
		dr.served = false
		if served then
			-- 서브는 이미 들어갔다 (성공). 로봇이 받아 준 공을 내가 넘겼으면 한마디 더
			dr.done += 1
			if dr.practice then
				dr.tries += 1
				dr.streak += 1
			end
			local extra = (winner == "A" and t.hitter == "A") and " 💥 3구도 성공!" or ""
			local cnt = dr.practice and string.format("  (%d / %d)", dr.tries, dr.total) or string.format(" %d / %d", dr.done, dr.need)
			broadcast(t, "✅ 서브 성공!" .. extra .. cnt, { pointTo = "A" })
		elseif winner == "A" and t.hitter ~= "A" then
			-- 내가 치기 전에 기계 공이 빗나갔다: 세지 않고 다시
			broadcast(t, "🤖 기계 공이 빗나갔어요. 다시")
		else
			local ok = winner == "A"
			if ok then
				dr.done += 1
			end
			if dr.practice then
				dr.tries += 1
				dr.streak = ok and dr.streak + 1 or 0
				local streakTxt = (ok and dr.streak >= 3) and string.format(" 🔥%d연속", dr.streak) or ""
				broadcast(t, (ok and "✅ 성공!" or ("❌ " .. why)) .. streakTxt .. string.format("  (%d / %d)", dr.tries, dr.total), { pointTo = ok and "A" or "B" })
			else
				broadcast(t, ok and string.format("✅ 성공! %d / %d", dr.done, dr.need) or ("❌ " .. why .. ". 다시!"), { pointTo = ok and "A" or "B" })
			end
		end
		local g = t.gen
		if (dr.practice and dr.tries >= dr.total) or (not dr.practice and dr.done >= dr.need) then
			task.delay(1.2, function()
				if t.gen == g then
					finishLesson(t)
				end
			end)
		else
			task.delay(1.3, function()
				if t.gen == g and (t :: any).drill then
					nextDrill(t)
				end
			end)
		end
		return
	end
	t.phase = "dead"
	t.gen += 1
	t.score[winner] += 1
	local msg = why
	broadcast(t, msg, { pointTo = winner })
	if t.kind == "street" and npcB.crowdCheer then
		task.spawn(npcB.crowdCheer, 3) -- 강변 관중이 점수마다 들썩
	end
	local a, b = t.score.A, t.score.B
	local win = Config.POINTS_TO_WIN
	if (a >= win or b >= win) and math.abs(a - b) >= 2 then
		task.delay(1.4, function()
			finishMatch(t, a > b and "A" or "B")
		end)
		return
	end
	local g = t.gen
	task.delay(1.6, function()
		if t.gen == g and t.phase == "dead" then
			readyServe(t)
		end
	end)
end

------------------------------------------------------------------------
-- 규칙: 공이 어디에 닿았나
--   serve1 (서브, 내 쪽에 먼저) → serve2 (상대 쪽에) → hittable (받을 차례)
--   toB (랠리, 상대 쪽에 떨어져야) → hittable
------------------------------------------------------------------------
-- 서브 연습: 서브가 제대로 들어가면 (성공으로 치고) 로봇이 받아 넘겨 준다 → 3구 공격 연습
local robotReturn: (t: Tbl) -> ()
local function onEvent(t: Tbl, kind: string, side: string?)
	local H, R = t.hitter, other(t.hitter)
	local ph = t.phase
	if kind == "cord" then
		t.netTouch = true
		return
	end
	if kind == "net" then
		t.netTouch = true
		return -- 떨어지는 곳에서 결정
	end
	if kind == "table" then
		if ph == "serve1" then
			if side == H then
				t.phase = "serve2"
			else
				point(t, R, "서브 실수: 내 쪽에 먼저 튀어야 해요")
			end
		elseif ph == "serve2" then
			if side == R then
				if t.netTouch then
					-- 네트 맞고 들어간 서브: 다시
					t.phase = "dead"
					t.gen += 1
					broadcast(t, "렛! 네트 맞은 서브는 다시")
					local g = t.gen
					task.delay(1.4, function()
						if t.gen == g then
							if (t :: any).drill then
								nextDrill(t)
							else
								readyServe(t)
							end
						end
					end)
				else
					t.phase = "hittable"
					robotReturn(t)
				end
			else
				point(t, R, "서브 실수: 네트를 못 넘었어요")
			end
		elseif ph == "toB" then
			if side == R then
				t.phase = "hittable"
			else
				point(t, R, t.netTouch and "네트!" or "내 쪽에 떨어졌어요")
			end
		elseif ph == "hittable" then
			-- 받을 사람이 못 받고 두 번째로 튀었다
			point(t, H, side == R and "두 번 튀었어요" or "넘어오지 못했어요")
		end
	elseif kind == "floor" then
		if ph == "serve1" or ph == "serve2" then
			point(t, R, "서브 실수: 밖으로")
		elseif ph == "toB" then
			point(t, R, t.netTouch and "네트!" or "아웃!")
		elseif ph == "hittable" then
			point(t, H, "못 받았어요")
		end
	end
end

local FLY = { serve1 = true, serve2 = true, toB = true, hittable = true }

RunService.Heartbeat:Connect(function()
	local tn = now()
	for _, t in ipairs(tables) do
		local s = t.sim
		if s and FLY[t.phase] then
			local steps = 0
			while t.simT + Ball.DT <= tn and steps < 400 and FLY[t.phase] do
				local ev, side = Ball.step(s, P)
				t.simT += Ball.DT
				steps += 1
				if ev then
					onEvent(t, ev, side)
				end
			end
			table.insert(t.history, { t = t.simT, p = s.p })
			while #t.history > 0 and t.history[1].t < tn - 0.45 do
				table.remove(t.history, 1)
			end
			-- 안전장치: 공이 8초 넘게 날고 있으면 정리
			if FLY[t.phase] and tn - (t :: any).launchT > 8 then
				point(t, t.phase == "hittable" and t.hitter or other(t.hitter), "아웃!")
			end
		end
	end
end)

------------------------------------------------------------------------
-- 치기와 서브 (사람 · 컴퓨터 같이 쓴다)
------------------------------------------------------------------------
local UP = Vector3.new(0, 1, 0)
local function spinVec(dir: Vector3, top: number, side: number): Vector3
	local h = Vector3.new(dir.X, 0, dir.Z)
	if h.Magnitude < 1e-3 then
		h = Vector3.new(0, 0, 1)
	end
	return UP:Cross(h.Unit) * top + UP * side
end

local function randDisc(r: number): Vector3
	local a = math.random() * math.pi * 2
	local d = math.sqrt(math.random()) * r
	return Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
end

-- 노린 곳을 상대 반쪽 안으로
local function clampAim(aim: Vector3, toSide: string): Vector3
	local sg = sideSign(toSide)
	-- 끝줄 · 옆줄에서 조금 안쪽까지만 (빗나감 · 회전에 밀려도 대 안에 떨어질 여유)
	local z = math.clamp(math.abs(aim.Z), 0.7, P.L / 2 - 0.9)
	return Vector3.new(math.clamp(aim.X, -P.W / 2 + 0.55, P.W / 2 - 0.55), P.TOP, sg * z)
end

local function findShot(id: string): any
	for _, s in ipairs(Config.Shots) do
		if s.id == id then
			return s
		end
	end
	return Config.Shots[1]
end
local function findServe(id: string): any
	for _, s in ipairs(Config.Serves) do
		if s.id == id then
			return s
		end
	end
	return Config.Serves[1]
end

-- 휘두르는 동작: 기술의 동작. 사람이 친 포핸드 · 백핸드 기술은 그대로, 스페셜과 AI 는 공이 몸 왼쪽이면 백핸드 동작
local function swingFx(t: Tbl, side: string, kind: string, ballX: number?)
	local seat = (t.seats :: any)[side]
	local c = charOf(seat)
	if not c then
		return
	end
	local d = Config.shotDef(kind)
	local hand = d and d.anim or kind
	local root = c:FindFirstChild("HumanoidRootPart")
	local free = not (seat and seat.player) or (d ~= nil and d.cat == "sp")
	if d and d.banim and free and ballX and root and root:IsA("BasePart") then
		local rel = (ballX - toLocal(t, root.Position).X) * -sideSign(side)
		if rel > 0.4 then
			hand = d.banim
		end
	end
	SwingEv:FireAllClients(c, hand)
end

-- side 가 지금 공을 친다
-- 타이밍 판정 (사람만): 빗나감 · 빠르기 · 회전 배율
local QUALITY = {
	perfect = { err = 0.3, speed = 1.1, spin = 1.15 },
	good = { err = 0.75, speed = 1, spin = 1 },
	ok = { err = 1.3, speed = 0.9, spin = 0.85 },
}
local function doHit(t: Tbl, side: string, shotId: string, aim: Vector3, stAll: { [string]: number }, lo: any?, quality: string?, power: number?)
	local qm = QUALITY[quality or ""] or QUALITY.good
	local s = t.sim
	if not s then
		return
	end
	-- 랠리 세기: 주고받을수록 보너스 (10 · 20 · 30 · 50번째)
	local rn = ((t :: any).rallyN or 0) + 1
	;(t :: any).rallyN = rn
	local bonus = Config.RALLY_BONUS[rn]
	if bonus then
		for _, sd in ipairs({ "A", "B" }) do
			local seat = (t.seats :: any)[sd]
			local pf = seat and seat.player and profiles[seat.player]
			if pf then
				pf.coins += bonus
				ToastEv:FireClient(seat.player, { text = string.format("랠리 %d!  +%d 코인", rn, bonus) })
				pushState(seat.player)
			end
		end
	end
	local dr = (t :: any).drill
	if dr and not dr.practice and Config.lesson(dr.id).kind == "shot" then
		shotId = dr.id -- 연습 중엔 그 기술로
	end
	local shot = findShot(shotId)
	local toSide = other(side)
	local p0 = s.p
	local vin, win = s.v, s.w
	-- 공이 몸 왼쪽이면 백핸드 → 뒷면 러버, 아니면 앞면 (화면의 휘두르는 동작과 같은 기준)
	local face = "front"
	local hseat = (t.seats :: any)[side]
	local hc = charOf(hseat)
	local hroot = hc and hc:FindFirstChild("HumanoidRootPart")
	if hseat and hseat.player and shot.cat == "fh" then
		face = "front"
	elseif hseat and hseat.player and shot.cat == "bh" then
		face = "back"
	elseif hroot and hroot:IsA("BasePart") and (p0.X - toLocal(t, hroot.Position).X) * -sideSign(side) > 0.4 then
		face = "back"
	end
	-- 기술 등급 (사람만. AI · 공 기계는 1등급)
	local rkSpeed, rkSpin, rkErr = Config.rankMul((lo and lo.rank and lo.rank[shot.id]) or 1)
	local st = Config.face(stAll, lo, face)
	local target = clampAim(aim, toSide)
	-- 들어온 공이 빠르고 회전이 셀수록, 그리고 능력이 낮을수록 빗나간다
	local vh = Vector3.new(vin.X, 0, vin.Z)
	local dirIn = vh.Magnitude > 0.1 and vh.Unit or Vector3.new(0, 0, sideSign(side))
	local tsIn = win:Dot(UP:Cross(dirIn)) -- + 윗회전 / - 아랫회전
	local sideIn = win.Y
	local hard = vin.Magnitude / 28 + (math.abs(tsIn) + math.abs(sideIn) * 0.6) / 160
	local errR = st.err * shot.err * rkErr * (0.75 + 0.5 * hard)
	if shot.needHigh and p0.Y < P.TOP + 1.5 then
		errR *= 2.6 -- 낮은 공 스매시
	end
	errR *= qm.err
	-- 노룩 샷을 받는 쪽: 방향을 못 읽어 더 빗나간다
	if (t :: any).fooled == side then
		errR *= 1.6
	end
	;(t :: any).fooled = shot.deceive and toSide or nil
	if shot.needLow and p0.Y > P.TOP + 0.5 then
		errR *= 2.4 -- 높은 공 다리 사이 샷
	end
	-- 멀리 뒤에서 · 아주 낮은 공을 치면 조금 더 빗나간다 (그래도 넘길 수는 있다: 높이 띄워 보낸다)
	local depth = math.max(0, math.abs(p0.Z) - P.L / 2)
	errR *= 1 + math.clamp(depth - 5, 0, 10) * 0.06 -- 보통 받는 자리 (끝에서 2~5칸 뒤) 는 벌 없음
	if p0.Y < P.TOP - 1 then
		errR *= 1.2
	end
	-- 사람이 모은 힘: 약하게 = 정확, 꽉 채움 = 강타 (빗나가기 쉬움). PERFECT 면 강타도 덜 빗나간다
	if power then
		errR *= (0.65 + 0.95 * power * power) * (quality == "perfect" and 0.7 or 1)
	end
	local r = Config.blade(lo and lo.racket)
	target += randDisc(errR)
	-- 빠르기와 회전
	local speed = shot.speed * st.speedMul
	-- 랠리가 길어질수록 공이 빨라진다 (긴장감): 한 번 칠 때마다 +1.8%, 최대 +22%
	speed *= 1 + math.min(0.22, 0.018 * t.rally)
	speed *= qm.speed
	if power then
		speed *= 0.8 + 0.42 * power
	end
	if shot.useIncoming then
		speed = math.clamp(vh.Magnitude * 0.85, 13, 28) * math.sqrt(st.speedMul)
	elseif shot.counter then
		speed = math.clamp(vh.Magnitude * 1.05, 18, 34) * math.sqrt(st.speedMul) * (power and (0.85 + 0.25 * power) or 1)
	end
	speed *= rkSpeed
	local top = shot.top * st.spinMul * qm.spin * rkSpin * (power and (0.9 + 0.2 * power) or 1)
	if shot.id == "cut" and r.cutBonus then
		top *= 1.25
	end
	-- 내가 거는 회전 (핌플은 적게) + 롱핌플은 들어온 회전을 그대로 둔다 → 방향이 바뀌니 윗회전이 아랫회전으로
	local w = spinVec(target - p0, top, shot.side * st.spinMul * (math.random() < 0.5 and 1 or -1)) * st.own
	if st.keep > 0 then
		w += win * st.keep
	end
	local v: Vector3? = nil
	if shot.around and math.abs(p0.X) > P.W / 2 + 0.9 then
		-- 어라운드 더 네트: 네트 기둥 바깥으로 낮게, 옆회전으로 대 안쪽으로 휘어 들어간다
		local sx = p0.X > 0 and 1 or -1
		local dz = target.Z - p0.Z
		local tg = Vector3.new(sx * (P.W / 2 - 0.7), target.Y, target.Z)
		local wa = spinVec(tg - p0, top, 0) * st.own + UP * (-sx * (dz > 0 and 1 or -1) * shot.side * st.spinMul)
		local dist = Vector3.new(tg.X - p0.X, 0, tg.Z - p0.Z).Magnitude
		for _, k in ipairs({ 1, 1.15, 1.3, 1.5 }) do
			local vt = Ball.flyTo(p0, tg, wa, math.max(0.25, dist / speed) * k, P)
			local fs: Ball.State = { p = p0, v = vt, w = wa }
			for _ = 1, 600 do
				local z0 = fs.p.Z
				Ball.fly(fs, P)
				if (z0 < 0) ~= (fs.p.Z < 0) then
					if math.abs(fs.p.X) > P.W / 2 + 0.6 and fs.p.Y > P.TOP - 0.2 then
						v, w, target = vt, wa, tg
					end
					break
				end
			end
			if v then
				break
			end
		end
	end
	if not v then
		v = Ball.shot(p0, target, w, speed, P, shot.lob and 1.6 or (shot.arc or 0.15))
	end
	assert(v)
	-- 상대 회전을 다 못 이겨 내면: 윗회전 → 뜬다, 아랫회전 → 처진다, 옆회전 → 옆으로 샌다
	local comp = math.clamp((tsIn >= 0 and shot.readTop or shot.readBack) + st.read, 0, 0.97)
	--   타이밍이 좋을수록 회전을 잘 눌러 친다: PERFECT 는 안 밀리고, GOOD 은 반만
	local miss = (1 - comp) * (quality == "perfect" and 0 or (quality == "ok" and 1 or 0.5))
	local outDir = Vector3.new(v.X, 0, v.Z)
	outDir = outDir.Magnitude > 0.1 and outDir.Unit or Vector3.new(0, 0, -sideSign(side))
	v += UP * ((tsIn >= 0 and 0.035 or 0.06) * tsIn * miss) + UP:Cross(outDir) * (0.035 * sideIn * miss)
	t.hitter = side
	t.phase = "toB"
	t.netTouch = false
	t.rally += 1
	t.gen += 1
	swingFx(t, side, shot.id, p0.X)
	launch(t, { p = p0, v = v, w = w }, shot.id)
	aiPlan(t)
end

-- side 가 서브: 공을 띄우고, 떨어질 때 친다
local function doServe(t: Tbl, side: string, serveId: string, aim: Vector3, st: { [string]: number })
	if t.phase ~= "ready" or t.server ~= side then
		return
	end
	local dr = (t :: any).drill
	if dr and not dr.practice and Config.lesson(dr.id).kind == "serve" then
		serveId = dr.id
	end
	local sv = findServe(serveId)
	local sg = sideSign(side)
	local c = charOf((t.seats :: any)[side])
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local x = 0
	if root and root:IsA("BasePart") then
		x = math.clamp(toLocal(t, root.Position).X - 0.9 * sg, -P.W / 2 + 0.2, P.W / 2 - 0.2)
	end
	t.phase = "toss"
	t.gen += 1
	t.serveId = sv.id
	local g = t.gen
	local tossP = Vector3.new(x, P.TOP + 0.5, sg * (P.L / 2 + 0.35))
	local tossV = Vector3.new(0, sv.toss, 0)
	-- 떨어지며 대 윗면 + 0.8 높이에 올 때 친다
	local ts: Ball.State = { p = tossP, v = tossV, w = Vector3.zero }
	local tHit = 0
	for _ = 1, 2000 do
		Ball.fly(ts, P)
		tHit += Ball.DT
		if ts.v.Y < 0 and ts.p.Y <= P.TOP + 0.8 then
			break
		end
	end
	local strikeP = ts.p
	SwingEv:FireAllClients(c, "toss", tHit)
	launch(t, { p = tossP, v = tossV, w = Vector3.zero }, "toss")
	broadcast(t, nil, { serveName = sv.name })
	-- 노린 곳 (깊이는 서브 종류가 정한 범위 안으로)
	local tsign = -sg
	local depth = math.clamp(math.abs(aim.Z) / (P.L / 2), sv.depth[1], sv.depth[2])
	local target = Vector3.new(math.clamp(aim.X, -P.W / 2 + 0.4, P.W / 2 - 0.4), P.TOP, tsign * depth * P.L / 2)
	target += randDisc(st.serveErr)
	local w = spinVec(target - strikeP, sv.top * st.serveSpin, sv.side * st.serveSpin)
	local started = os.clock()
	task.spawn(function()
		local count = 0
		local v = Ball.serve(strikeP, target, w, sv.speed * math.sqrt(st.speedMul), P, function()
			count += 1
			if count % 2 == 0 then
				task.wait()
			end
		end)
		local left = tHit - (os.clock() - started)
		if left > 0.12 then
			task.wait(left - 0.12)
		end
		if t.gen ~= g then
			return
		end
		-- 펜듈럼 계열은 시계추 동작, 나머지는 앞으로 밀어 치는 동작
		SwingEv:FireAllClients(c, sv.anim or ((sv.id == "pendulum" or sv.id == "reverse" or sv.id == "hightoss") and "servehit" or "servebasic"))
		local left2 = tHit - (os.clock() - started)
		if left2 > 0 then
			task.wait(left2)
		end
		if t.gen ~= g then
			return
		end
		t.hitter = side
		t.phase = "serve1"
		t.netTouch = false
		t.rally = 0
		launch(t, { p = strikeP, v = v, w = w }, sv.id)
		aiPlan(t)
	end)
end

------------------------------------------------------------------------
-- 컴퓨터 상대
------------------------------------------------------------------------
local AI_STATS = { 2, 8, 15 }

local function makeAI(t: Tbl, side: string, def: any): Model
	local desc = Instance.new("HumanoidDescription")
	local tones = { Color3.fromRGB(234, 192, 160), Color3.fromRGB(200, 150, 110), Color3.fromRGB(150, 100, 70) }
	local skin = tones[math.random(1, #tones)]
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = def.shirt or def.id == "hard" and Color3.fromRGB(180, 30, 40) or (def.id == "normal" and Color3.fromRGB(40, 90, 180) or Color3.fromRGB(60, 150, 80))
	desc.LeftLegColor = Color3.fromRGB(30, 30, 40)
	desc.RightLegColor = Color3.fromRGB(30, 30, 40)
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	local m: Model
	if ok and rig then
		m = rig
	else
		-- 만들기 실패 시 간단한 몸
		m = Instance.new("Model")
		local rootP = Instance.new("Part")
		rootP.Name = "HumanoidRootPart"
		rootP.Size = Vector3.new(2, 2, 1)
		rootP.Parent = m
		local hum = Instance.new("Humanoid")
		hum.Parent = m
		m.PrimaryPart = rootP
	end
	m.Name = (def.id == "story" or def.id == "ace" or def.id == "npc") and def.name or ("컴퓨터 (" .. def.name .. ")")
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = def.walk * Config.VIS_XZ * Config.WALK_SCALE -- 탁구대가 커진 만큼 · 전체 배율
		hum.AutoRotate = false -- 늘 상대 쪽을 보고 옆걸음 (stand() 가 방향을 잡아 준다)
		hum.JumpHeight = 0
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	m.Parent = workspace
	attachRacket(m, def.lo)
	attachShoes(m, def.lo and def.lo.shoe or "sneaker")
	local s = def.statLv or AI_STATS[table.find(Config.AI, def) or 2]
	local st = {}
	for _, sd in ipairs(Config.Stats) do
		st[sd.id] = s
	end
	local seat: Seat = { ai = m, aiDef = def, stats = Config.player(st, def.lo), lo = def.lo }
	seat.stats.err = def.err
	seat.stats.reach = def.reach;
	(t.seats :: any)[side] = seat
	return m
end

-- 공이 컴퓨터 쪽으로 오면: 칠 자리와 때를 미리 계산해서 가 있다가 친다
aiPlan = function(t: Tbl)
	-- 컴퓨터도 사람과 같은 규칙으로 친다:
	--   ① 공 길을 미리 보고, 제때 걸어갈 수 있는 자리 중 PERFECT 가 나는 곳 (없으면 GOOD, 없으면 가장 뒤) 을 고른다
	--      세게 온 공은 앞자리에 못 가니 저절로 뒤로 물러나 받는다
	--   ② 힘을 모은다 (성격 · 상황: 높은 공은 강타 → 스매시, 멀리서 낮은 공은 약하게 → 로브)
	--   ③ 떼는 때가 실력만큼 어긋난다. 그때 진짜 공 · 몸 위치로 판정 (닿는 거리 · PERFECT/GOOD/OK 는 사람과 같은 함수)
	--   ④ 안 닿으면 헛스윙, 공이 아직 오면 다시 휘두른다
	local R = other(t.hitter)
	local seat = (t.seats :: any)[R]
	if not seat or not seat.ai or not t.sim then
		return
	end
	local def = seat.aiDef
	local g = t.gen
	-- 같은 공을 다시 볼 때 앞 계획은 버린다
	local pn = ((t :: any).aiPlanN or 0) + 1
	;(t :: any).aiPlanN = pn
	local sg = sideSign(R)
	local hum = seat.ai:FindFirstChildOfClass("Humanoid")
	local aroot = seat.ai:FindFirstChild("HumanoidRootPart")
	if not hum or not aroot or not aroot:IsA("BasePart") then
		return
	end
	local skill = math.clamp(1 - (def.err or 0.5), 0, 0.85) -- 0 (서툼) ~ 0.85 (고수)
	local react = 0.32 - skill * 0.2 -- 공을 보고 움직이기 시작하기까지
	local speed = math.max(4, hum.WalkSpeed)
	-- 서툴수록 서는 자리가 어긋난다 (사람도 딱 맞게 서기 어렵다) → 공이 몸에서 멀어 GOOD · OK 가 잦다
	local offX = (math.random() * 2 - 1) * (1 - skill) * 1.3
	local offZ = (math.random() * 2 - 1) * (1 - skill) * 1.1
	local function standFor(hp: Vector3): Vector3
		-- 오른손잡이: 공 오른쪽 옆에 선다 (팔 닿는 거리의 절반쯤)
		return Config.toWorld(t.origin, Vector3.new(hp.X - 1.1 * sg + offX, 0, hp.Z + sg * 1.4 + offZ))
	end
	local function reachable(hp: Vector3, tt: number): boolean
		local st = standFor(hp)
		local far = Vector3.new(st.X - aroot.Position.X, 0, st.Z - aroot.Position.Z).Magnitude
		local sp = speed * (far > 7 and 1.35 or 1) -- 멀면 대시
		return far / sp <= tt - react
	end
	-- ① 공 길 훑기
	local s = Ball.copy(t.sim)
	local bounced = t.phase == "hittable"
	local serving = t.phase == "serve1"
	local tt = 0
	local best: { t: number, p: Vector3, q: string }? = nil
	local winStart: number? = nil
	local lastOk: { t: number, p: Vector3 }? = nil
	local deepest: { t: number, p: Vector3 }? = nil
	for _ = 1, 1500 do
		local ev, side = Ball.step(s, P)
		tt += Ball.DT
		if ev == "table" then
			if side == R and not bounced then
				bounced = true
			elseif serving and side ~= R and not bounced then
				serving = false
			else
				break
			end
		elseif ev == "floor" or ev == "net" then
			break
		end
		if bounced and s.p.Y <= P.TOP + 7 and s.p.Y >= P.R + 0.12 then
			deepest = { t = tt, p = s.p }
			local q = Config.hitQuality(s.p, s.v, 0.45)
			if reachable(s.p, tt) then
				lastOk = { t = tt, p = s.p }
				if q == "perfect" then
					winStart = winStart or tt
					-- PERFECT 구간 안쪽으로 조금 들어간 때 (어긋나도 구간 안에 남게)
					if tt >= (winStart :: number) + 0.08 and (not best or best.q ~= "perfect") then
						best = { t = tt, p = s.p, q = q }
					end
				elseif q == "good" and not best then
					best = { t = tt + 0.04, p = s.p, q = q }
				end
			end
		end
	end
	local pick = best or lastOk or deepest
	if not pick then
		return
	end
	local hitAt, hp = pick.t, pick.p
	-- 걸어가기 (멀면 대시)
	local stand2 = standFor(hp)
	hum:MoveTo(stand2)
	local far = Vector3.new(stand2.X - aroot.Position.X, 0, stand2.Z - aroot.Position.Z).Magnitude
	if far > 7 and far / speed > hitAt * 0.55 then
		task.delay(math.min(0.15, hitAt * 0.2), function()
			if t.gen ~= g or (t :: any).aiPlanN ~= pn or not seat.ai.Parent then
				return
			end
			SwingEv:FireAllClients(seat.ai, "dash")
			local base = hum.WalkSpeed
			hum.WalkSpeed = base * 2.2
			task.delay(0.32, function()
				if hum.Parent then
					hum.WalkSpeed = base
				end
			end)
		end)
	end
	-- ② 힘: 성격 (실력이 좋을수록 세게) + 상황
	local has = {}
	for _, id in ipairs(def.shots or {}) do
		has[id] = true
	end
	local power = math.clamp(0.3 + skill * 0.45 + (math.random() - 0.5) * 0.35, 0.1, 1)
	local high = hp.Y > P.TOP + 2.4
	local deepLow = math.abs(hp.Z) > P.L / 2 + 3.5 and hp.Y < P.TOP
	if high and (has.smash or def.id ~= "easy") then
		power = 0.88 + math.random() * 0.12
	elseif deepLow then
		power = has.lob and 0.2 or math.min(power, 0.4)
	elseif pick ~= best then
		power = math.min(power, 0.35) -- 겨우 닿는 공은 안전하게
	end
	-- ③ 떼는 때: 실력만큼 어긋난다
	local jitter = (math.random() * 2 - 1) * (0.03 + (1 - skill) * 0.09)
	local tries = 0
	local function swing()
		if t.phase ~= "hittable" or other(t.hitter) ~= R or not t.sim or t.gen ~= g or (t :: any).aiPlanN ~= pn then
			return
		end
		local root = seat.ai:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local rl = toLocal(t, root.Position)
		local can, dn = Config.canHit(t.sim.p, rl, def.reach, 0.7)
		if not can or (tries == 0 and math.random() < (def.miss or 0) * 0.6) then
			-- ④ 헛스윙. 공이 아직 날아오면 한 번 더 (사람이 다시 휘두르듯)
			SwingEv:FireAllClients(seat.ai, "drive")
			tries += 1
			if tries <= 2 then
				task.delay(0.34, swing)
			end
			return
		end
		local q = Config.hitQuality(t.sim.p, t.sim.v, dn)
		-- 기술 고르기 (사람과 같은 저절로 규칙 + 들어온 회전 읽기)
		local vh = Vector3.new(t.sim.v.X, 0, t.sim.v.Z)
		local dirIn = vh.Magnitude > 0.1 and vh.Unit or Vector3.new(0, 0, -sg)
		local tsIn = t.sim.w:Dot(UP:Cross(dirIn))
		local cp = t.sim.p
		local shotId
		if cp.Y > P.TOP + 2.4 and power >= 0.85 and (has.smash or def.id ~= "easy") then
			shotId = "smash"
		elseif math.abs(cp.Z) > P.L / 2 + 3.5 and cp.Y < P.TOP and power < 0.35 and has.lob then
			shotId = "lob"
		elseif tsIn < -50 and math.random() < 0.6 then
			shotId = "cut"
		else
			for _ = 1, 4 do -- 스매시는 높은 공에서만 (사람처럼)
				shotId = def.shots[math.random(1, #def.shots)]
				if shotId ~= "smash" then
					break
				end
			end
		end
		-- 노리기: 세게 칠수록 구석 깊이, 약하면 가운데 쪽
		local edge = 0.35 + power * 0.5
		local tz = -sg * (P.L / 2) * math.clamp(0.4 + math.random() * 0.25 + power * 0.25, 0.3, 0.92)
		local tx = (math.random() * 2 - 1) * (P.W / 2 - 0.6) * edge
		doHit(t, R, shotId, Vector3.new(tx, P.TOP, tz), seat.stats, seat.lo, q, power)
	end
	task.delay(math.max(0, hitAt + jitter), swing)
end

aiServe = function(t: Tbl, side: string, g: number)
	local seat = (t.seats :: any)[side]
	task.delay(1.3, function()
		if t.gen ~= g or t.phase ~= "ready" or not seat or not seat.ai then
			return
		end
		local sv = Config.Serves[math.random(1, #Config.Serves)]
		if seat.aiDef.id == "easy" then
			sv = Config.Serves[math.random(1, 2)]
		end
		if seat.aiDef.serves then
			sv = findServe(seat.aiDef.serves[math.random(1, #seat.aiDef.serves)])
		end
		local sg = sideSign(side)
		local depth = sv.depth[1] + math.random() * (sv.depth[2] - sv.depth[1])
		local aim = Vector3.new((math.random() * 2 - 1) * 2, P.TOP, -sg * depth * P.L / 2)
		doServe(t, side, sv.id, aim, seat.stats)
	end)
end

------------------------------------------------------------------------
-- 경기 시작 · 끝 · 나가기
------------------------------------------------------------------------
local function playerStats(player: Player): { [string]: number }
	local p = profiles[player]
	if not p then
		return Config.player({}, nil)
	end
	return Config.player(p.stats, p)
end

local function setWalk(player: Player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = playerStats(player).walk * Config.VIS_XZ * adminMul(player) -- 탁구대가 커진 만큼 (관리자 속도 배율)
		hum.JumpHeight = 0 -- 경기 중엔 점프 없음 (스페이스는 서브)
	end
end

startMatch = function(t: Tbl, side: string, player: Player)
	if seatOf(player) then
		ToastEv:FireClient(player, { text = "이미 경기 중이에요" })
		return
	end
	if (t.seats :: any)[side] then
		ToastEv:FireClient(player, { text = "그 자리는 차 있어요" })
		return
	end
	if (t.kind == "ai" or t.kind == "robot") and (t.seats.A or t.seats.B) then
		ToastEv:FireClient(player, { text = "이 탁구대는 지금 경기 중이에요" })
		return
	end
	(t.seats :: any)[side] = { player = player, stats = playerStats(player), lo = profiles[player] }
	setWalk(player)
	if (t.kind == "ai" or t.kind == "robot") and t.aiDef then
		makeAI(t, other(side), t.aiDef)
	end
	if t.seats.A and t.seats.B then
		t.score = { A = 0, B = 0 }
		;(t :: any).sig = { A = 0, B = 0 }
		t.over = false;
		(t :: any).firstServer = math.random() < 0.5 and "A" or "B"
		t.server = (t :: any).firstServer
		t.phase = "starting"
		t.gen += 1
		stand(t, "A", 0, 2.5)
		stand(t, "B", 0, 2.5)
		broadcast(t, "경기 시작! 11점 내기")
		local g = t.gen
		task.delay(2, function()
			if t.gen == g then
				readyServe(t)
			end
		end)
	else
		t.phase = "waiting"
		broadcast(t, "상대를 기다리는 중…")
		ToastEv:FireClient(player, { text = "건너편 발판에 상대가 서면 시작해요" })
	end
end

-- 탁구 로봇 보이기 / 숨기기
local function setRobot(t: Tbl, on: boolean)
	local rf = (t :: any).robotF
	if not rf then
		return
	end
	for _, q in ipairs(rf:GetDescendants()) do
		if q:IsA("BasePart") then
			q.Transparency = on and (q:GetAttribute("T") or 0) or 1
		elseif q:IsA("SurfaceGui") then
			q.Enabled = on
		end
	end
end

local function clearTable(t: Tbl)
	for _, side in ipairs({ "A", "B" }) do
		local s = (t.seats :: any)[side]
		if s and s.ai then
			s.ai:Destroy()
		end
		if s and s.player then
			local c = s.player.Character
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = Config.LOBBY_WALK * adminMul(s.player)
				hum.JumpHeight = Config.LOBBY_JUMP
			end
		end
		(t.seats :: any)[side] = nil
	end
	t.phase = "idle"
	t.sim = nil
	t.gen += 1
	t.score = { A = 0, B = 0 };
	(t :: any).drill = nil;
	(t :: any).story = nil
	if npcB.onClear then
		npcB.onClear(t)
	end
	if t.kind == "story" or t.kind == "robot" or t.kind == "street" then
		t.aiDef = nil
	end
	setRobot(t, false)
	broadcast(t, nil)
end

finishMatch = function(t: Tbl, winner: string)
	if t.over then
		return
	end
	t.over = true
	t.phase = "over"
	t.gen += 1
	local loser = other(winner)
	local ws, ls = (t.seats :: any)[winner], (t.seats :: any)[loser]
	local storyIdx = (t :: any).story
	broadcast(t, "🏆 " .. nameOf(ws) .. " 승리!", { winner = winner, outro = storyIdx and (winner == "A" and "win" or "lose") or nil })
	for _, pair in ipairs({ { ws, true }, { ls, false } }) do
		local seat, won = pair[1], pair[2]
		if seat and seat.player then
			local pf = profiles[seat.player]
			local xp, coins
			if t.kind == "ai" or t.kind == "story" or t.kind == "robot" or t.kind == "street" then
				local d = t.aiDef
				xp = won and d.xp or math.floor(d.xp * Config.LOSE_RATE)
				coins = won and d.coins or math.floor(d.coins * Config.LOSE_RATE)
			else
				xp = won and Config.PVP_REWARD.winXp or Config.PVP_REWARD.loseXp
				coins = won and Config.PVP_REWARD.winCoins or Config.PVP_REWARD.loseCoins
			end
			xp = math.floor(xp * Config.XP_MUL)
			coins = math.floor(coins * Config.COIN_MUL)
			if won then
				task.defer(mission, seat.player, "win", 1)
			end
			if pf then
				if won then
					pf.wins += 1
				else
					pf.losses += 1
				end
				-- 스토리: 처음 깬 장이면 다음 장이 열리고 선물
				if storyIdx and won and storyIdx == pf.story + 1 then
					pf.story = storyIdx
					local ch = Config.Story[storyIdx]
					local gift = ch.gift
					if gift and gift.rubber then
						pf.rubbers[gift.rubber] = true
					end
					if gift and gift.blade then
						pf.rackets[gift.blade] = true
					end
					local giftName = gift and (gift.rubber and Config.rubber(gift.rubber).name or (gift.blade and Config.blade(gift.blade).name)) or nil
					task.delay(2.5, function()
						ToastEv:FireClient(seat.player, { text = "📖 " .. ch.title .. " 클리어!" .. (giftName and ("  🎁 " .. giftName) or "") .. (storyIdx < #Config.Story and " , 다음 장이 열렸어요" or " , 스토리 완결!"), big = true })
					end)
				end
			end
			ToastEv:FireClient(seat.player, { text = string.format("%s  +%d 경험치, +%d 코인", won and "🏆 승리!" or "패배…", xp, coins), big = true })
			giveXp(seat.player, xp, coins)
			if npcB.onEnd then
				npcB.onEnd(t, seat.player, won)
			end
		end
	end
	task.delay(storyIdx and 7 or 4, function()
		clearTable(t)
	end)
end

leaveTable = function(player: Player, why: string?)
	local t, side = seatOf(player)
	if not t or not side then
		return
	end
	local opp = (t.seats :: any)[other(side)]
	if t.kind == "pvp" and opp and opp.player and (t.phase ~= "waiting" and t.phase ~= "over") then
		-- 사람끼리 경기 중에 나가면 상대 승리
		finishMatch(t, other(side))
		return
	end
	if why then
		ToastEv:FireClient(player, { text = why })
	end
	clearTable(t)
end

------------------------------------------------------------------------
-- 기술 연습 (연습대 · 공 기계)
------------------------------------------------------------------------
local function skillName(id: string): string
	for _, d in ipairs(Config.Shots) do
		if d.id == id then
			return d.icon .. " " .. d.name
		end
	end
	for _, d in ipairs(Config.Serves) do
		if d.id == id then
			return d.icon .. " " .. d.name
		end
	end
	return id
end

-- 로봇 입 자리 (물리 좌표): buildTable 의 Nozzle 과 같은 곳
local ROBOT_MOUTH = Vector3.new(0, (TT + 0.64) / Config.VIS_Y, (TL / 2 + 0.15 - 0.62) / Config.VIS_XZ)

-- 공 기계가 내 쪽으로 공을 하나 준다
local function feedBall(t: Tbl)
	local dr = (t :: any).drill
	local f
	local speedMul = 1
	if dr.practice then
		-- 로봇 랠리: 여러 공을 섞어 주고, 연속으로 넘길수록 빨라진다
		local pool = { "topspin", "topspin", "mixed", "backspin", "fast", "shortback" }
		f = Config.Feeds[pool[math.random(1, #pool)]]
		speedMul = 1 + math.min(0.22, 0.03 * dr.streak)
	else
		local L = Config.lesson(dr.id)
		f = Config.Feeds[L.feed or "topspin"]
	end
	-- 로봇 입 (Nozzle) 에서 나온다: 탁구대 끝 바로 위
	local p0 = ROBOT_MOUTH
	local depth = math.clamp(f.depth + (math.random() - 0.5) * 0.15, 0.12, 0.92)
	local target = Vector3.new((math.random() * 2 - 1) * (P.W / 2 - 1.2), P.TOP, -depth * P.L / 2)
	local top = f.top
	if f.mix and math.random() < 0.5 then
		top = -top * 0.8
	end
	local w = spinVec(target - p0, top, 0)
	local v = Ball.feed(p0, target, w, f.speed * speedMul, P, f.margin)
	t.hitter = "B"
	t.phase = "toB"
	t.netTouch = false
	t.rally += 1
	t.gen += 1
	launch(t, { p = p0, v = v, w = w }, "feed")
end

-- 로봇 서브: 여러 서브를 골고루 (서브 받기 연습)
local function robotServe(t: Tbl, g: number)
	local sv = Config.Serves[math.random(1, #Config.Serves)]
	local p0 = Vector3.new((math.random() * 2 - 1) * 0.5, P.TOP + 0.8, P.L / 2 + 0.35)
	local depth = sv.depth[1] + math.random() * (sv.depth[2] - sv.depth[1])
	local target = Vector3.new((math.random() * 2 - 1) * (P.W / 2 - 0.8), P.TOP, -depth * P.L / 2)
	local w = spinVec(target - p0, sv.top, sv.side)
	broadcast(t, "🤖 " .. sv.icon .. " " .. sv.name .. "!")
	task.spawn(function()
		local count = 0
		local v = Ball.serve(p0, target, w, sv.speed, P, function()
			count += 1
			if count % 2 == 0 then
				task.wait()
			end
		end)
		if t.gen ~= g or not (t :: any).drill then
			return
		end
		t.hitter = "B"
		t.phase = "serve1"
		t.netTouch = false
		t.rally = 0
		launch(t, { p = p0, v = v, w = w }, sv.id)
	end)
end

robotReturn = function(t: Tbl)
	local dr = (t :: any).drill
	if not dr or t.hitter ~= "A" then
		return
	end
	if not (dr.id == "p_serve" or (not dr.practice and Config.lesson(dr.id).kind == "serve")) then
		return
	end
	dr.served = true
	if not t.sim then
		return
	end
	-- 튀고 나서 내려오기 시작할 때 받아 친다 (컴퓨터 상대와 같은 때)
	local s = Ball.copy(t.sim)
	local tt, hitAt = 0, nil
	for _ = 1, 1200 do
		local ev = Ball.step(s, P)
		tt += Ball.DT
		if ev then
			break
		end
		if (s.v.Y < 0 and s.p.Y <= P.TOP + 1.2) or math.abs(s.p.Z) > P.L / 2 + 1.2 then
			hitAt = tt
			break
		end
	end
	if not hitAt then
		return
	end
	local g = t.gen
	task.delay(hitAt, function()
		if t.gen ~= g or t.phase ~= "hittable" or not t.sim or not (t :: any).drill then
			return
		end
		local p0 = t.sim.p
		local f = Config.Feeds.topspin
		local target = Vector3.new((math.random() * 2 - 1) * (P.W / 2 - 1.2), P.TOP, -(0.45 + math.random() * 0.3) * P.L / 2)
		local w = spinVec(target - p0, f.top, 0)
		local v = Ball.feed(p0, target, w, f.speed, P, f.margin)
		t.hitter = "B"
		t.phase = "toB"
		t.netTouch = false
		t.rally += 1
		t.gen += 1
		launch(t, { p = p0, v = v, w = w }, "feed")
	end)
end

nextDrill = function(t: Tbl)
	local dr = (t :: any).drill
	if not dr then
		return
	end
	if dr.id == "p_return" then
		-- 로봇이 서브를 넣는다
		t.phase = "ready"
		t.server = "B"
		t.sim = nil
		t.gen += 1
		stand(t, "A", 0, 2.5)
		broadcast(t, nil)
		local g = t.gen
		task.delay(1.1, function()
			if t.gen == g and (t :: any).drill then
				robotServe(t, g)
			end
		end)
	elseif dr.id == "p_serve" or (not dr.practice and Config.lesson(dr.id).kind == "serve") then
		readyServe(t)
	else
		t.phase = "ready" -- 잠깐 숨 고르기 (기계가 공을 넣는 중)
		t.server = "B"
		t.gen += 1
		broadcast(t, nil)
		local g = t.gen
		task.delay(0.6, function()
			if t.gen == g and (t :: any).drill then
				feedBall(t)
			end
		end)
	end
end

finishLesson = function(t: Tbl)
	local dr = (t :: any).drill
	local seat = t.seats.A
	local player = seat and seat.player
	if dr and dr.practice and player and profiles[player] then
		-- 로봇 연습 끝: 성공한 만큼 조금씩 보상
		local pr = Config.practice(dr.id)
		local rate = dr.done / math.max(1, dr.total)
		local grade = rate >= 0.9 and "🏆 완벽해요!" or (rate >= 0.7 and "👍 잘했어요!" or (rate >= 0.4 and "🙂 괜찮아요" or "💪 다시 해 봐요"))
		ToastEv:FireClient(player, { text = string.format("%s %s: %d개 중 %d개 성공  %s", pr.icon, pr.name, dr.total, dr.done, grade), big = true })
		giveXp(player, math.floor(2 * dr.done * Config.XP_MUL), dr.done * Config.COIN_MUL)
		pushState(player)
		save(player)
	elseif dr and player and profiles[player] then
		local p = profiles[player]
		if not p.skills[dr.id] then
			p.skills[dr.id] = true
			ToastEv:FireClient(player, { text = "🎓 " .. skillName(dr.id) .. " 배웠어요! 이제 경기에서 쓸 수 있어요", big = true })
			giveXp(player, 30, 0)
		else
			ToastEv:FireClient(player, { text = "🎓 연습 끝! 잘했어요", big = true })
			giveXp(player, 8, 0)
		end
		pushState(player)
		save(player)
	end
	clearTable(t)
end

local function startLesson(player: Player, id: string)
	local L = Config.lesson(id)
	local p = profiles[player]
	if not L or not p then
		return
	end
	if p.level < L.level then
		ToastEv:FireClient(player, { text = string.format("레벨 %d 부터 배울 수 있어요", L.level) })
		return
	end
	if not p.skills[id] then
		ToastEv:FireClient(player, { text = "🎓 기술 포인트로 먼저 배워야 연습할 수 있어요" })
		return
	end
	if not p.skills[id] and p.coins < L.price then
		ToastEv:FireClient(player, { text = "코인이 모자라요" })
		return
	end
	local t: Tbl? = nil
	for _, x in ipairs(tables) do
		if x.kind == "train" and x.phase == "idle" and not x.seats.A then
			t = x
			break
		end
	end
	if not t then
		ToastEv:FireClient(player, { text = "연습대가 다 찼어요. 잠깐 뒤에 다시" })
		return
	end
	local tb = t :: Tbl
	if seatOf(player) then
		leaveTable(player, nil)
	end
	tb.seats.A = { player = player, stats = playerStats(player), lo = p }
	tb.seats.B = { machine = true, stats = Config.player({}, nil) }
	setWalk(player);
	(tb :: any).drill = { id = id, need = L.need, done = 0 }
	tb.score = { A = 0, B = 0 }
	tb.over = false
	tb.gen += 1
	tb.phase = "starting"
	stand(tb, "A", 0, 2.5)
	broadcast(tb, "🎓 " .. skillName(id) .. " 연습! " .. L.need .. "번 성공해 봐요")
	local g = tb.gen
	task.delay(2.4, function()
		if tb.gen == g then
			nextDrill(tb)
		end
	end)
end

-- 탁구 로봇 메뉴에서 고른 것 시작
local function startRobot(player: Player, tableId: number, mode: string)
	local t = tables[tableId]
	local p = profiles[player]
	if not t or not p or t.kind ~= "robot" then
		return
	end
	if t.phase ~= "idle" or t.seats.A or t.seats.B then
		ToastEv:FireClient(player, { text = "이 로봇은 지금 다른 사람이 쓰는 중이에요" })
		return
	end
	if seatOf(player) then
		leaveTable(player, nil)
	end
	local lv = ({ easy = 1, normal = 2, hard = 3 })[mode]
	if lv then
		t.aiDef = Config.AI[lv]
		startMatch(t, "A", player)
		return
	end
	local pr = Config.practice(mode)
	if not pr then
		return
	end
	t.seats.A = { player = player, stats = playerStats(player), lo = p }
	t.seats.B = { machine = true, stats = Config.player({}, nil) }
	setWalk(player);
	(t :: any).drill = { id = mode, practice = true, need = pr.total, done = 0, tries = 0, total = pr.total, streak = 0 }
	t.score = { A = 0, B = 0 }
	t.over = false
	t.gen += 1
	t.phase = "starting"
	setRobot(t, true)
	stand(t, "A", 0, 2.5)
	broadcast(t, pr.icon .. " " .. pr.name .. "! " .. pr.total .. "번")
	local g = t.gen
	task.delay(2.2, function()
		if t.gen == g then
			nextDrill(t)
		end
	end)
end

------------------------------------------------------------------------
-- 스토리
------------------------------------------------------------------------
local function startAfterIntro(t: Tbl)
	if t.phase ~= "intro" then
		return
	end
	t.phase = "starting"
	t.gen += 1
	broadcast(t, "경기 시작! 11점 내기")
	local g = t.gen
	task.delay(1.6, function()
		if t.gen == g then
			readyServe(t)
		end
	end)
end

local function startStory(player: Player, idx: number)
	local p = profiles[player]
	local ch = Config.Story[idx]
	if not p or not ch then
		return
	end
	if idx > p.story + 1 then
		ToastEv:FireClient(player, { text = "앞 장을 먼저 깨야 해요" })
		return
	end
	local t: Tbl? = nil
	for _, x in ipairs(tables) do
		-- 스토리 부스는 없앴다: 빈 탁구 로봇 대에서 바로 경기 (왼쪽 위 📖 스토리 버튼으로)
		if (x.kind == "story" or x.kind == "robot") and x.phase == "idle" and not x.seats.A and not (x :: any).drill then
			t = x
			break
		end
	end
	if not t then
		ToastEv:FireClient(player, { text = "빈 탁구대가 없어요. 잠깐 뒤에 다시" })
		return
	end
	local tb = t :: Tbl
	if seatOf(player) then
		leaveTable(player, nil)
	end
	local def = {
		id = "story", name = ch.name, walk = ch.walk, reach = ch.reach, err = ch.err, miss = ch.miss, shots = ch.shots, serves = ch.serves,
		lo = ch.lo, xp = ch.xp, coins = ch.coins, statLv = ch.statLv, shirt = ch.shirt,
	}
	tb.aiDef = def;
	(tb :: any).story = idx
	tb.seats.A = { player = player, stats = playerStats(player), lo = p }
	setWalk(player)
	makeAI(tb, "B", def)
	tb.score = { A = 0, B = 0 }
	tb.over = false;
	(tb :: any).firstServer = "A"
	tb.server = "A"
	tb.gen += 1
	tb.phase = "intro"
	stand(tb, "A", 0, 2.5)
	stand(tb, "B", 0, 2.5)
	broadcast(tb, nil, { intro = true })
	local g = tb.gen
	task.delay(#ch.intro * 3.2 + 1, function()
		if tb.gen == g then
			startAfterIntro(tb)
		end
	end)
end

------------------------------------------------------------------------
-- 탁구 배틀: 동네 곳곳의 고수 (Config.Challengers). 말을 걸면 강변 코트에서 11점 한 판
--   처음 이기면 보너스. 배틀 중에는 그 사람이 제자리에서 사라졌다가 (코트에 가 있다) 끝나면 돌아온다
--   + 강변 관중 · 푸드트럭 직원 (구경꾼 NPC)
------------------------------------------------------------------------
task.spawn(function()
	local ORIGIN = Config.CLUB_ORIGIN
	local TweenService = game:GetService("TweenService")
	-- 몸짓: 로블록스 기본 감정 표현 (누구나 쓸 수 있는 공용 동작). 손 흔들기 · 환호 · 가리키기 · 웃기
	local EMOTE: { [string]: string } = { wave = "507770239", cheer = "507770677", point = "507770453", laugh = "507770818", idle = "507766666" }
	local tracks: { [Instance]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
	local function emote(hum: Humanoid?, name: string, speed: number?, looped: boolean?)
		if not hum or not hum:IsDescendantOf(workspace) then
			return
		end
		local an = hum:FindFirstChildOfClass("Animator")
		if not an then
			an = Instance.new("Animator")
			an.Parent = hum
		end
		local per = tracks[an :: Animator]
		if not per then
			per = {}
			tracks[an :: Animator] = per
		end
		local tr = per[name]
		if not tr then
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. EMOTE[name]
			local ok, t = pcall(function()
				return (an :: Animator):LoadAnimation(a)
			end)
			if not ok or not t then
				return
			end
			tr = t
			t.Priority = name == "idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Action
			per[name] = t
		end
		local t = tr :: AnimationTrack
		t.Looped = looped == true
		t:Play(0.2, 1, speed or 1)
	end
	type Npc = { model: Model, root: BasePart, spot: Vector3, home: CFrame, busy: boolean, say: (string, number) -> (), lastHi: number, hum: Humanoid }
	local npcs: { [string]: Npc } = {}
	local folder = Instance.new("Folder")
	folder.Name = "Challengers"
	folder.Parent = workspace

	npcB.onClear = function(t: Tbl)
		local id = (t :: any).npc
		if not id then
			return
		end
		;(t :: any).npc = nil
		local n = npcs[id]
		if n then
			n.busy = false
			n.model.Parent = folder
			-- 자리에서 빠졌다 돌아오면 돌던 동작이 끊겨 있다 → 다시 숨 쉬기
			local per = tracks[n.hum:FindFirstChildOfClass("Animator") :: any]
			if per then
				table.clear(per)
			end
			emote(n.hum, "idle", 1, true)
		end
	end
	npcB.onEnd = function(t: Tbl, player: Player, won: boolean)
		local id = (t :: any).npc
		local c = id and Config.challenger(id)
		local pf = profiles[player]
		if not c or not pf then
			return
		end
		task.delay(1.4, function()
			ToastEv:FireClient(player, { text = "💬 " .. c.name .. ": " .. (won and c.win or c.lose) })
		end)
		-- 코트의 상대 몸: 졌으면 (사람이 이김) 박수 대신 손 흔들기, 이겼으면 환호
		local seat = (t.seats :: any).B or (t.seats :: any).A
		for _, sd in ipairs({ "A", "B" }) do
			local st = (t.seats :: any)[sd]
			if st and st.ai then
				seat = st
			end
		end
		if seat and seat.ai then
			emote(seat.ai:FindFirstChildOfClass("Humanoid"), won and "wave" or "cheer")
		end
		-- 관중도 들썩
		task.spawn(function()
			npcB.crowdCheer(8)
		end)
		if won and not pf.npc[c.id] then
			pf.npc[c.id] = true
			pf.coins += c.bonus
			local n = 0
			for _, cc in ipairs(Config.Challengers) do
				if pf.npc[cc.id] then
					n += 1
				end
			end
			task.delay(3.4, function()
				ToastEv:FireClient(player, { text = string.format("⚔ %s 첫 승리! 보너스 +%d 코인  (고수 %d / %d)", c.name, c.bonus, n, #Config.Challengers), big = true })
				pushState(player)
			end)
		end
	end

	local function freeCourt(from: Vector3): Tbl?
		local best, bd = nil, math.huge
		for _, x in ipairs(tables) do
			if x.kind == "street" and x.phase == "idle" and not x.seats.A and not x.seats.B then
				local d = (x.origin - from).Magnitude
				if d < bd then
					best, bd = x, d
				end
			end
		end
		return best
	end

	local function startBattle(player: Player, c: any)
		local pf = profiles[player]
		local n = npcs[c.id]
		if not pf or not n or not player.Parent then
			return
		end
		if n.busy then
			ToastEv:FireClient(player, { text = c.name .. " 은 (는) 지금 다른 사람과 치는 중이에요" })
			return
		end
		local t = freeCourt(n.spot)
		if not t then
			ToastEv:FireClient(player, { text = "강변 코트가 다 찼어요. 잠깐 뒤에 다시" })
			return
		end
		local tb = t :: Tbl
		if seatOf(player) then
			leaveTable(player, nil)
		end
		local def = {
			id = "npc", name = c.name, walk = c.walk, reach = c.reach, err = c.err, miss = c.miss, shots = c.shots, serves = c.serves,
			lo = c.lo, xp = c.xp, coins = c.coins, statLv = c.statLv, shirt = c.shirt,
		}
		tb.aiDef = def
		;(tb :: any).npc = c.id
		n.busy = true
		n.model.Parent = nil
		tb.seats.A = { player = player, stats = playerStats(player), lo = pf }
		setWalk(player)
		makeAI(tb, "B", def)
		tb.score = { A = 0, B = 0 }
		tb.over = false
		;(tb :: any).firstServer = "A"
		tb.server = "A"
		tb.gen += 1
		tb.phase = "starting"
		stand(tb, "A", 0, 2.5)
		stand(tb, "B", 0, 2.5)
		broadcast(tb, "⚔ " .. c.name .. " 와 (과) 배틀! 11점 내기")
		local g = tb.gen
		task.delay(2, function()
			if tb.gen == g then
				readyServe(tb)
			end
		end)
	end

	-- 사람 몸 만들기 (고정, 부딪히지 않음, 가만히 숨 쉬는 동작)
	local tones = { Color3.fromRGB(234, 192, 160), Color3.fromRGB(214, 170, 136), Color3.fromRGB(176, 124, 90), Color3.fromRGB(240, 204, 176), Color3.fromRGB(120, 84, 60) }
	local rr = Random.new(91)
	local function rig(top: Color3, leg: Color3, name: string): (Model?, Humanoid?, BasePart?)
		local desc = Instance.new("HumanoidDescription")
		local skin = tones[rr:NextInteger(1, #tones)]
		desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = skin, skin, skin
		desc.TorsoColor = top
		desc.LeftLegColor, desc.RightLegColor = leg, leg
		desc.HeightScale = rr:NextNumber(0.94, 1.05)
		local ok, r = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
		if not ok or not r then
			return nil, nil, nil
		end
		local m = r :: Model
		m.Name = name
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local an = m:FindFirstChild("Animate")
		if an then
			an:Destroy()
		end
		if not hum or not root then
			m:Destroy()
			return nil, nil, nil
		end
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		for _, q in ipairs(m:GetDescendants()) do
			if q:IsA("BasePart") then
				q.CanCollide = false
			end
		end
		root.Anchored = true
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = hum
		-- 숨 쉬기 (가만히 있는 동작): 세상에 놓인 뒤에야 동작을 불러올 수 있다
		local spd = rr:NextNumber(0.85, 1.1)
		task.spawn(function()
			for _ = 1, 40 do
				if hum:IsDescendantOf(workspace) then
					emote(hum, "idle", spd, true)
					return
				end
				task.wait(0.25)
			end
		end)
		return m, hum, root
	end
	local function place(hum: Humanoid, root: BasePart, at: Vector3, yaw: number): CFrame
		local cf = CFrame.new(at + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(yaw), 0)
		root.CFrame = cf
		return cf
	end
	local function bubble(head: BasePart, col: Color3): (string, number) -> ()
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 260, 0, 54)
		bb.StudsOffset = Vector3.new(0, 4.6, 0)
		bb.MaxDistance = 45
		bb.Enabled = false
		bb.Parent = head
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundColor3 = Color3.fromRGB(250, 250, 246)
		tl.TextColor3 = Color3.fromRGB(24, 24, 28)
		tl.Font = Enum.Font.GothamBold
		tl.TextSize = 15
		tl.TextWrapped = true
		tl.Parent = bb
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 10)
		cr.Parent = tl
		local st = Instance.new("UIStroke")
		st.Color = col
		st.Thickness = 2
		st.Parent = tl
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = tl
		local n = 0
		return function(text: string, dur: number)
			n += 1
			local my = n
			tl.Text = text
			bb.Enabled = true
			task.delay(dur, function()
				if my == n then
					bb.Enabled = false
				end
			end)
		end
	end

	-- 고수들
	for _, c in ipairs(Config.Challengers) do
		local m, hum, root = rig(c.shirt, Color3.fromRGB(30, 30, 36), c.name)
		local head = m and m:FindFirstChild("Head") :: BasePart?
		if m and hum and root and head then
			local spot = ORIGIN + c.spot
			local home = place(hum, root, spot, c.face)
			pcall(attachRacket, m, c.lo)
			-- 머리 위 이름표: 이름 · 별명 · 별
			local tag = Instance.new("BillboardGui")
			tag.Size = UDim2.new(0, 240, 0, 52)
			tag.StudsOffset = Vector3.new(0, 3, 0)
			tag.MaxDistance = 70
			tag.Parent = head
			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Size = UDim2.new(1, 0, 0, 26)
			nm.Font = Enum.Font.GothamBlack
			nm.TextSize = 22
			nm.TextColor3 = Color3.new(1, 1, 1)
			nm.TextStrokeTransparency = 0.4
			nm.Text = c.name .. "  " .. string.rep("★", c.stars)
			nm.Parent = tag
			local tt = Instance.new("TextLabel")
			tt.BackgroundTransparency = 1
			tt.Position = UDim2.new(0, 0, 0, 26)
			tt.Size = UDim2.new(1, 0, 0, 20)
			tt.Font = Enum.Font.GothamBold
			tt.TextSize = 14
			tt.TextColor3 = Color3.fromRGB(255, 214, 110)
			tt.TextStrokeTransparency = 0.5
			tt.Text = c.title
			tt.Parent = tag
			local say = bubble(head, c.shirt)
			local pr = Instance.new("ProximityPrompt")
			pr.ActionText = "탁구 배틀"
			pr.ObjectText = c.name .. "  " .. string.rep("★", c.stars) .. "  (처음 이기면 +" .. c.bonus .. ")"
			pr.HoldDuration = 0.3
			pr.MaxActivationDistance = 10
			pr.RequiresLineOfSight = false
			pr.Parent = root
			pr.Triggered:Connect(function(player)
				local n = npcs[c.id]
				if not n or n.busy then
					return
				end
				if seatOf(player) then
					ToastEv:FireClient(player, { text = "경기를 먼저 끝내고 와요" })
					return
				end
				say(c.hi, 2.2)
				emote(hum, "point")
				task.delay(1.4, function()
					startBattle(player, c)
				end)
			end)
			m.Parent = folder
			npcs[c.id] = { model = m, root = root, spot = spot, home = home, busy = false, say = say, lastHi = 0, hum = hum }
		end
	end

	-- 구경꾼: 강변 관중석 · 푸드트럭 앞
	local crowd = Instance.new("Folder")
	crowd.Name = "Crowd"
	crowd.Parent = workspace
	local tops = { Color3.fromRGB(230, 230, 226), Color3.fromRGB(30, 30, 34), Color3.fromRGB(180, 50, 50), Color3.fromRGB(60, 90, 150), Color3.fromRGB(240, 170, 60), Color3.fromRGB(70, 120, 80), Color3.fromRGB(200, 120, 170) }
	local legs = { Color3.fromRGB(34, 34, 40), Color3.fromRGB(50, 70, 110), Color3.fromRGB(150, 140, 120) }
	local pz0 = Config.CLUB.z1 - 68
	local spots = {}
	for i = 1, 12 do
		local row = rr:NextInteger(1, 3)
		local h = 0.8 + row * 0.9
		table.insert(spots, { at = Vector3.new(rr:NextNumber(380, 500), h, pz0 + 3 + (3 - row) * 2.6), yaw = 0 })
		local _ = i
	end
	table.insert(spots, { at = Vector3.new(541, 0, 86), yaw = -90 })
	table.insert(spots, { at = Vector3.new(569, 0, 84), yaw = -90 })
	local fans: { Humanoid } = {}
	for _, sp in ipairs(spots) do
		local m, hum, root = rig(tops[rr:NextInteger(1, #tops)], legs[rr:NextInteger(1, #legs)], "Spectator")
		if m and hum and root then
			place(hum, root, ORIGIN + sp.at, sp.yaw + rr:NextNumber(-20, 20))
			m.Parent = crowd
			if sp.at.Y > 0.5 then
				table.insert(fans, hum) -- 관중석 사람만 (푸드트럭 직원은 빼고)
			end
		end
	end
	-- 관중 환호: n 명이 조금씩 어긋나게 (한꺼번에 똑같이 움직이면 어색하다)
	npcB.crowdCheer = function(n: number)
		for i = 1, math.min(n, #fans) do
			local h = fans[rr:NextInteger(1, #fans)]
			task.delay(rr:NextNumber(0, 0.6), function()
				emote(h, rr:NextNumber() < 0.75 and "cheer" or "wave", rr:NextNumber(0.9, 1.15))
			end)
			local _ = i
		end
	end
	-- 강변 코트에서 경기가 있으면 자주, 없으면 가끔 누군가 손짓 · 환호 · 웃음
	task.spawn(function()
		while true do
			local busy = false
			for _, t in ipairs(tables) do
				if t.kind == "street" and t.phase ~= "idle" then
					busy = true
				end
			end
			task.wait(busy and rr:NextNumber(1.2, 2.6) or rr:NextNumber(3, 6))
			if #fans > 0 then
				local h = fans[rr:NextInteger(1, #fans)]
				local pick = rr:NextNumber()
				emote(h, busy and (pick < 0.6 and "cheer" or "point") or (pick < 0.5 and "wave" or (pick < 0.8 and "laugh" or "point")))
			end
		end
	end)

	-- 고수: 사람이 가까이 오면 그쪽을 보고 인사 (한동안 한 번)
	while true do
		task.wait(0.5)
		for id, n in pairs(npcs) do
			if not n.busy then
				local near: BasePart? = nil
				local nd = 16
				for _, pl in ipairs(Players:GetPlayers()) do
					local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
					if r and r:IsA("BasePart") then
						local d = (r.Position - n.root.Position).Magnitude
						if d < nd then
							near, nd = r, d
						end
					end
				end
				local goal = n.home
				if near then
					local p0 = n.root.Position
					goal = CFrame.lookAt(p0, Vector3.new(near.Position.X, p0.Y, near.Position.Z))
					if os.clock() - n.lastHi > 25 then
						n.lastHi = os.clock()
						local c = Config.challenger(id)
						if c then
							n.say(c.hi, 3)
							task.delay(0.45, function()
								emote(n.hum, "wave")
							end)
						end
					end
				end
				TweenService:Create(n.root, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { CFrame = goal }):Play()
			end
		end
	end
end)

------------------------------------------------------------------------
-- 요청
------------------------------------------------------------------------
local lastHitTry: { [Player]: number } = {}

local function asVec(v: any): Vector3?
	if typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z then
		return v
	end
	return nil
end

local lastDashFx: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
Request.OnServerEvent:Connect(function(player, action, a1, a2, a3, a4)
	local p = profiles[player]
	if not p then
		return
	end
	if action == "tut" then
		-- 튜토리얼 단계 (앞으로만). 공 치기 단계 (3) 를 처음 넘기면 800 코인
		local n = num(a1, 0, 99)
		if n > p.tut then
			if p.tut < 3 and n >= 3 and n < 99 then
				p.coins += 800
			end
			p.tut = n
			pushState(player)
		end
		return
	end
	if action == "hit" then
		local t, side = seatOf(player)
		local aimW = asVec(a2)
		if not t or not side or not aimW or type(a1) ~= "string" then
			return
		end
		local nowC = os.clock()
		if nowC - (lastHitTry[player] or 0) < 0.22 then
			return
		end
		lastHitTry[player] = nowC
		if t.phase ~= "hittable" or other(t.hitter) ~= side or not t.sim then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		-- 최근 0.45초 동안 공이 팔 닿는 곳에 있었나 (지연을 너그럽게). 핸드 스위치는 더 멀리 닿는다
		local st = playerStats(player)
		local hdef = Config.shotDef(a1)
		local extra = (hdef and hdef.reach and (p.rank[a1] or 0) >= 1) and hdef.reach or 0
		local me = toLocal(t, root.Position)
		local ok = false
		for _, h in ipairs(t.history) do
			local d = Vector3.new(h.p.X - me.X, 0, h.p.Z - me.Z).Magnitude
			local lean = (math.abs(h.p.Z) < P.L / 2 and math.abs(h.p.Z) < math.abs(me.Z)) and 1 or 0 -- 짧은 공은 숙여서
			if d <= st.reach + 1.2 + lean + extra and h.p.Y < P.TOP + 7 then
				ok = true
				break
			end
		end
		local cur = t.sim.p
		if not ok and Vector3.new(cur.X - me.X, 0, cur.Z - me.Z).Magnitude <= st.reach + 1.2 + extra then
			ok = true
		end
		if not ok then
			return -- 헛스윙 (벌은 없음)
		end
		local hd = Config.shotDef(a1)
		local shotId = (hd and (p.rank[a1] or 0) >= 1) and a1 or Config.BASIC_SHOT[hd and hd.cat or "fh"] -- 안 찍은 기술은 그 쪽 기본 기술로
		local pw = (type(a4) == "number" and a4 == a4) and math.clamp(a4, 0, 1) or 0.5
		local q = (a3 == "perfect" or a3 == "ok") and a3 or "good"
		-- 시그니처: 기세가 꽉 차야 한 번. 모자라면 기본 기술로
		local sig = (t :: any).sig
		if not sig then
			sig = { A = 0, B = 0 }
			;(t :: any).sig = sig
		end
		local sd = Config.shotDef(shotId)
		local fired = false
		if sd and sd.sig then
			if sig[side] < Config.SIG_NEED then
				shotId = "drive" -- 모자라면 기본 기술로 (그래도 기세는 찬다)
			else
				sig[side] = 0
				fired = true
			end
		end
		if not fired then
			sig[side] = math.min(Config.SIG_NEED, sig[side] + (q == "perfect" and 1 or (q == "good" and 0.5 or 0)))
		end
		doHit(t, side, shotId, toLocal(t, aimW), st, p, q, pw)
		if a3 == "perfect" then
			mission(player, "perfect", 1)
		end
	elseif action == "serve" then
		local t, side = seatOf(player)
		local aimW = asVec(a2)
		if not t or not side or not aimW or type(a1) ~= "string" then
			return
		end
		doServe(t, side, p.skills[a1] and a1 or "basic", toLocal(t, aimW), playerStats(player))
	elseif action == "dash" then
		-- 다른 사람 화면에도 대시 동작이 보이게 (너무 잦으면 무시)
		local nowC = os.clock()
		if nowC - (lastDashFx[player] or 0) < 0.3 then
			return
		end
		lastDashFx[player] = nowC
		local c = player.Character
		if c then
			SwingEv:FireAllClients(c, "dash")
		end
	elseif action == "admin" then
		-- 관리자 (테스트용) 기능. 서버가 다시 확인한다
		if not isAdmin(player) or type(a1) ~= "string" then
			return
		end
		local msg = ""
		if a1 == "coins" then
			p.coins += 100000
			msg = "돈 +100,000"
		elseif a1 == "level" then
			for _ = 1, 5 do
				p.level += 1
				p.points += 1
				p.sp += Config.spForLevel(p.level)
			end
			p.xp = 0
			msg = "레벨 +5 (능력 점수 +5)"
		elseif a1 == "stats" then
			for _, sd in ipairs(Config.Stats) do
				p.stats[sd.id] = Config.STAT_MAX
			end
			msg = "능력 전부 최대"
		elseif a1 == "skills" then
			for _, L in ipairs(Config.Lessons) do
				p.skills[L.id] = true
			end
			for _, d in ipairs(Config.Shots) do
				p.skills[d.id] = true
				p.rank[d.id] = Config.RANK_MAX
			end
			msg = "기술 전부 배움 (치기 기술은 3등급)"
		elseif a1 == "gear" then
			for _, b in ipairs(Config.Blades) do
				p.rackets[b.id] = true
			end
			for _, r in ipairs(Config.Rubbers) do
				p.rubbers[r.id] = true
			end
			for _, x in ipairs(Config.Shoes) do
				p.shoes[x.id] = true
			end
			msg = "장비 전부 열림"
		elseif a1 == "passes" then
			for _, ps in ipairs(Config.Passes) do
				p.owns[ps.id] = true
			end
			msg = "게임 패스 효과 전부 켬 (테스트용, 실제 구매 아님)"
		elseif a1 == "speed" then
			local m = tonumber(a2) or 1
			adminSpeed[player] = math.clamp(m, 0.5, 4)
			local t0 = seatOf(player)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if t0 then
				setWalk(player)
			elseif hum then
				hum.WalkSpeed = Config.LOBBY_WALK * adminMul(player)
			end
			msg = string.format("이동 속도 x%g", adminMul(player))
		elseif a1 == "win" then
			local t0, side = seatOf(player)
			if t0 and side and not (t0 :: any).drill and t0.phase ~= "idle" and t0.phase ~= "over" then
				t0.score[side] = Config.POINTS_TO_WIN
				finishMatch(t0, side)
				msg = "이번 경기 이김 처리"
			else
				msg = "경기 중이 아니에요"
			end
		elseif a1 == "reset" then
			profiles[player] = newProfile()
			p = profiles[player]
			local ch = player.Character
			if ch then
				attachRacket(ch, p)
				attachShoes(ch, p.shoe)
			end
			msg = "기록 처음으로 (저장됨)"
		else
			return
		end
		local t1 = seatOf(player)
		if t1 then
			local seat = (t1.seats :: any)[select(2, seatOf(player))]
			if seat then
				seat.stats = playerStats(player)
			end
		end
		ToastEv:FireClient(player, { text = "[관리자] " .. msg })
		pushState(player)
		save(player)
	elseif action == "leave" then
		leaveTable(player, "경기를 그만뒀어요")
	elseif action == "skillup" then
		-- 서브 배우기 (SP, 한 번)
		local svCost = type(a1) == "string" and Config.serveCost(a1) or nil
		if svCost then
			local L = Config.lesson(a1) :: any
			if p.skills[a1] then
				ToastEv:FireClient(player, { text = "이미 배운 서브예요" })
			elseif p.level < L.level then
				ToastEv:FireClient(player, { text = string.format("레벨 %d 부터 배울 수 있어요", L.level) })
			elseif p.sp < svCost then
				ToastEv:FireClient(player, { text = string.format("기술 포인트가 모자라요 (%d 필요)", svCost) })
			else
				p.sp -= svCost
				p.skills[a1] = true
				ToastEv:FireClient(player, { text = "🎓 " .. skillName(a1) .. " 배웠어요! 서브 때 골라 쓰세요", big = true })
				pushState(player)
				save(player)
			end
			return
		end
		-- 기술 찍기 · 등급 올리기 (SP)
		local d = Config.shotDef(a1)
		if not d then
			return
		end
		local r = p.rank[d.id] or 0
		if r >= Config.RANK_MAX then
			ToastEv:FireClient(player, { text = "이미 최고 등급이에요" })
			return
		end
		local cost, lv = Config.skillCost(d, r + 1), Config.skillLv(d, r + 1)
		if p.level < lv then
			ToastEv:FireClient(player, { text = string.format("레벨 %d 부터 찍을 수 있어요", lv) })
			return
		end
		if d.req and (p.rank[d.req[1]] or 0) < d.req[2] then
			local rd = Config.shotDef(d.req[1])
			ToastEv:FireClient(player, { text = string.format("먼저 %s 를 %d등급까지 찍어요", rd and rd.name or d.req[1], d.req[2]) })
			return
		end
		if p.sp < cost then
			ToastEv:FireClient(player, { text = string.format("기술 포인트가 모자라요 (%d 필요)", cost) })
			return
		end
		p.sp -= cost
		p.rank[d.id] = r + 1
		p.skills[d.id] = true
		ToastEv:FireClient(player, { text = r == 0 and ("🎓 " .. d.icon .. " " .. d.name .. " 배웠어요! 슬롯에 넣어 쓰세요") or string.format("🎓 %s %s %d등급!", d.icon, d.name, r + 1), big = true })
		pushState(player)
		save(player)
	elseif action == "slots" then
		-- 기술 슬롯 바꾸기: 경기 중엔 안 된다 (한 판이 끝나야)
		if seatOf(player) then
			ToastEv:FireClient(player, { text = "경기가 끝나면 바꿀 수 있어요" })
			return
		end
		local sd = (a1 == "fh" or a1 == "bh" or a1 == "sp") and a1 or nil
		local i = num(a2, 1, 3)
		local d = Config.shotDef(a3)
		if not sd or not d or d.cat ~= sd or (p.rank[a3] or 0) < 1 then
			return
		end
		local arr = (p.slots :: any)[sd]
		local was = table.find(arr, a3)
		if was and was ~= i then
			arr[was] = arr[i] -- 같은 쪽에 이미 있으면 자리를 바꾼다
		end
		arr[i] = a3
		pushState(player)
	elseif action == "stat" then
		if type(a1) ~= "string" or p.points <= 0 then
			return
		end
		for _, s in ipairs(Config.Stats) do
			if s.id == a1 and (p.stats[s.id] or 0) < Config.STAT_MAX then
				p.stats[s.id] += 1
				p.points -= 1
				local t, side = seatOf(player)
				if t and side then
					(t.seats :: any)[side].stats = playerStats(player)
				end
				setWalk(player)
				pushState(player)
			end
		end
	elseif action == "blade" or action == "rubber" or action == "color" then
		-- 날 사기/들기 · 러버 사기/붙이기 (a2 = "front"/"back") · 러버 색 (a1 = 면, a2 = 색)
		local face = (action == "color" and a1 or a2)
		if action ~= "blade" and face ~= "front" and face ~= "back" then
			return
		end
		if action == "blade" then
			if type(a1) ~= "string" or Config.blade(a1).id ~= a1 then
				return
			end
			local b = Config.blade(a1)
			if not p.rackets[b.id] then
				if not storeOk(player, "blade", b.id) then
					return
				end
				if p.coins < b.price then
					ToastEv:FireClient(player, { text = "코인이 모자라요" })
					return
				end
				p.coins -= b.price
				p.rackets[b.id] = true
				ToastEv:FireClient(player, { text = "🌲 " .. b.name .. " 샀어요!", big = true })
			end
			p.racket = b.id
		elseif action == "rubber" then
			if type(a1) ~= "string" or Config.rubber(a1).id ~= a1 then
				return
			end
			local r = Config.rubber(a1)
			if not p.rubbers[r.id] then
				if not storeOk(player, "rubber", r.id) then
					return
				end
				if p.coins < r.price then
					ToastEv:FireClient(player, { text = "코인이 모자라요" })
					return
				end
				p.coins -= r.price
				p.rubbers[r.id] = true
				ToastEv:FireClient(player, { text = "🟥 " .. r.name .. " 샀어요! (앞뒤 어디든 붙일 수 있어요)", big = true })
			end
			(p :: any)[face] = r.id
		else
			if type(a2) ~= "string" or Config.rubberColor(a2).id ~= a2 then
				return
			end
			local otherC = face == "front" and p.bc or p.fc
			if otherC == a2 then
				ToastEv:FireClient(player, { text = "앞뒤 러버 색은 달라야 해요" })
				return
			end
			(p :: any)[face == "front" and "fc" or "bc"] = a2
		end
		if player.Character then
			attachRacket(player.Character, p)
		end
		local t, side = seatOf(player)
		if t and side then
			(t.seats :: any)[side].stats = playerStats(player)
		end
		pushState(player)
		save(player)
	elseif action == "shoe" then
		-- 탁구화 사기 / 신기
		if type(a1) ~= "string" or Config.shoe(a1).id ~= a1 then
			return
		end
		local sh = Config.shoe(a1)
		if not p.shoes[sh.id] then
			if not storeOk(player, "shoe", sh.id) then
				return
			end
			if p.coins < sh.price then
				ToastEv:FireClient(player, { text = "코인이 모자라요" })
				return
			end
			p.coins -= sh.price
			p.shoes[sh.id] = true
			ToastEv:FireClient(player, { text = "👟 " .. sh.name .. " 샀어요!", big = true })
		end
		p.shoe = sh.id
		if player.Character then
			attachShoes(player.Character, p.shoe)
		end
		local t, side = seatOf(player)
		if t and side then
			(t.seats :: any)[side].stats = playerStats(player)
			setWalk(player)
		end
		pushState(player)
		save(player)
	elseif action == "robot" then
		local id = tonumber(a1)
		if id and id % 1 == 0 and type(a2) == "string" then
			startRobot(player, id, a2)
		end
	elseif action == "lesson" then
		if type(a1) == "string" then
			startLesson(player, a1)
		end
	elseif action == "story" then
		local idx = tonumber(a1)
		if idx and idx % 1 == 0 then
			startStory(player, idx)
		end
	elseif action == "skip" then
		local t = seatOf(player)
		if t and t.phase == "intro" then
			startAfterIntro(t)
		end
	elseif action == "pass" then
		for _, ps in ipairs(Config.Passes) do
			if ps.id == a1 then
				if ps.gamepass > 0 then
					MarketplaceService:PromptGamePassPurchase(player, ps.gamepass)
				else
					ToastEv:FireClient(player, { text = "🔒 아직 준비 중이에요" })
				end
			end
		end
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	local p = profiles[player]
	if not bought or not p then
		return
	end
	for _, ps in ipairs(Config.Passes) do
		if ps.gamepass == passId then
			p.owns[ps.id] = true
			ToastEv:FireClient(player, { text = "💎 " .. ps.name .. " 고마워요!", big = true })
		end
	end
	pushState(player)
end)

------------------------------------------------------------------------
-- 들고 나기 · 감시
------------------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player
	local lv = Instance.new("IntValue")
	lv.Name = "레벨"
	lv.Value = 1
	lv.Parent = ls
	local w = Instance.new("IntValue")
	w.Name = "승리"
	w.Parent = ls
	profiles[player] = load(player)
	for _, ps in ipairs(Config.Passes) do
		if ps.gamepass > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, ps.gamepass)
			end)
			if ok and owns then
				profiles[player].owns[ps.id] = true
			end
		end
	end
	player.CharacterAdded:Connect(function(c)
		task.wait(0.3)
		local p = profiles[player]
		if p then
			attachRacket(c, p)
			attachShoes(c, p.shoe)
		end
		-- 죽거나 다시 태어나면 경기에서 빠진다
		leaveTable(player, nil)
	end)
	-- 아바타 모습이 다 불러와지면 손 · 발이 새 것으로 바뀐다 → 라켓 · 신발을 다시 붙인다
	player.CharacterAppearanceLoaded:Connect(function(c)
		local p = profiles[player]
		if p then
			attachRacket(c, p)
			attachShoes(c, p.shoe)
		end
	end)
	if player.Character and profiles[player] then
		attachRacket(player.Character, profiles[player])
		attachShoes(player.Character, profiles[player].shoe)
	end
	pushState(player)
	-- 이미 진행 중인 탁구대 상태를 알려 준다
	for _, t in ipairs(tables) do
		if t.phase ~= "idle" then
			MatchEv:FireClient(player, { id = t.id, phase = t.phase, score = t.score, server = t.server, nameA = nameOf(t.seats.A), nameB = nameOf(t.seats.B), userA = 0, userB = 0 })
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	leaveTable(player, nil)
	save(player)
	profiles[player] = nil
	loaded[player] = nil
	lastHitTry[player] = nil
end)

-- 라켓 · 신발 지킴이: 붙어 있던 손 · 발이 바뀌거나 사라져 떨어져 나간 장비 (떠다니는 파편) 는 지우고 다시 붙인다
local function gearLoose(char: Model, root: BasePart): boolean
	local rk = char:FindFirstChild("Racket")
	local handle = rk and rk:IsA("Model") and rk.PrimaryPart
	if not handle then
		return true
	end
	local wl = handle:FindFirstChild("RacketWeld")
	local p0 = wl and wl:IsA("Weld") and wl.Part0
	if not p0 or not p0:IsDescendantOf(char) or (handle.Position - root.Position).Magnitude > 12 then
		return true
	end
	local shoes = char:FindFirstChild("Shoes")
	if not shoes then
		return true
	end
	for _, m in ipairs(shoes:GetChildren()) do
		local sole = m:IsA("Model") and m.PrimaryPart
		local wc = sole and sole:FindFirstChildOfClass("WeldConstraint")
		local f = wc and wc.Part0
		if not sole or not f or not f:IsDescendantOf(char) or (sole.Position - root.Position).Magnitude > 12 then
			return true
		end
	end
	return false
end
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in ipairs(Players:GetPlayers()) do
			local c, p = player.Character, profiles[player]
			local root = c and c:FindFirstChild("HumanoidRootPart")
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if c and p and root and root:IsA("BasePart") and hum and hum.Health > 0 and gearLoose(c, root) then
				attachRacket(c, p)
				attachShoes(c, p.shoe)
			end
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		save(player)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			save(player)
		end
	end
end)

-- 0.3초마다: 서브 안 하고 오래 있으면 자동 서브, 탁구대에서 너무 멀어지면 나가기, 건너편으로 못 넘어가게
task.spawn(function()
	while true do
		task.wait(0.3)
		for _, t in ipairs(tables) do
			for _, side in ipairs({ "A", "B" }) do
				local seat = (t.seats :: any)[side]
				if seat and seat.player then
					local c = seat.player.Character
					local root = c and c:FindFirstChild("HumanoidRootPart")
					if root and root:IsA("BasePart") then
						local lp = toLocal(t, root.Position)
						if Vector3.new(lp.X, 0, lp.Z).Magnitude > 24 then
							leaveTable(seat.player, "탁구대에서 멀어져서 경기를 그만뒀어요")
						elseif lp.Z * sideSign(side) < 1 then
							local fix = Config.toWorld(t.origin, Vector3.new(lp.X, 0, sideSign(side) * 1.2))
							fix = Vector3.new(fix.X, root.Position.Y, fix.Z)
							root.CFrame = CFrame.new(fix) * (root.CFrame - root.CFrame.Position)
						end
					end
				end
			end
			if t.phase == "ready" and os.clock() - t.startedServe > 12 then
				local seat = (t.seats :: any)[t.server]
				if seat and seat.player then
					t.startedServe = os.clock()
					doServe(t, t.server, "basic", Vector3.new(0, P.TOP, -sideSign(t.server) * P.L / 4), seat.stats)
				end
			end
		end
	end
end)
