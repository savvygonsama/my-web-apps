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

------------------------------------------------------------------------
-- 기록
------------------------------------------------------------------------
type Profile = {
	level: number, xp: number, points: number, stats: { [string]: number },
	coins: number, rackets: { [string]: boolean }, racket: string, wins: number, losses: number,
	owns: { [string]: boolean },
	-- 러버: 가진 것 · 앞면 · 뒷면 · 앞뒤 색
	rubbers: { [string]: boolean }, front: string, back: string, fc: string, bc: string,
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
		})
	end)
end

local function pushState(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	StateEv:FireClient(player, {
		level = p.level, xp = p.xp, xpNeed = Config.xpNeed(p.level), points = p.points, stats = p.stats,
		coins = p.coins, rackets = p.rackets, racket = p.racket, wins = p.wins, losses = p.losses, owns = p.owns,
		rubbers = p.rubbers, front = p.front, back = p.back, fc = p.fc, bc = p.bc,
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
	local ups = 0
	while p.xp >= Config.xpNeed(p.level) do
		p.xp -= Config.xpNeed(p.level)
		p.level += 1
		p.points += 1
		ups += 1
	end
	if ups > 0 then
		ToastEv:FireClient(player, { text = string.format("⬆ 레벨 %d! 능력 점수 +%d", p.level, ups), big = true })
	end
	pushState(player)
end

------------------------------------------------------------------------
-- 라켓 (오른손에 붙인다. 날 앞면이 손바닥과 나란히: 셰이크핸드)
------------------------------------------------------------------------
local RacketModel = require(ReplicatedStorage:WaitForChild("RacketModel"))
-- 손잡이는 손바닥을 가로질러, 날은 손끝에서 110° 위로 세운다 (팔을 앞으로 들면 날이 몸 앞에 선다)
-- 화면 쪽 (PingClient 의 GRIP) 과 같아야 한다
local RACKET_GRIP = CFrame.new(0, -0.2, -0.05) * CFrame.Angles(math.rad(-70), 0, 0)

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

local HALL_X, HALL_Z, HALL_H = 260, 190, 30
part({ Name = "Floor", Size = Vector3.new(HALL_X, 2, HALL_Z), Position = Vector3.new(0, -1, 0), Color = Color3.fromRGB(190, 140, 92), Material = Enum.Material.WoodPlanks })
-- 벽: 아래는 짙은 남색, 위는 밝은 회색, 높은 창
for _, w in ipairs({ { 0, HALL_Z / 2, HALL_X, 2 }, { 0, -HALL_Z / 2, HALL_X, 2 }, { HALL_X / 2, 0, 2, HALL_Z }, { -HALL_X / 2, 0, 2, HALL_Z } }) do
	part({ Name = "WallLow", Size = Vector3.new(w[3], 9, w[4]), Position = Vector3.new(w[1], 4.5, w[2]), Color = Color3.fromRGB(28, 42, 78), Material = Enum.Material.SmoothPlastic })
	part({ Name = "WallHigh", Size = Vector3.new(w[3], HALL_H - 9, w[4]), Position = Vector3.new(w[1], 9 + (HALL_H - 9) / 2, w[2]), Color = Color3.fromRGB(214, 218, 226), Material = Enum.Material.SmoothPlastic })
	part({ Name = "Stripe", Size = Vector3.new(math.max(w[3], 2.2), 0.6, math.max(w[4], 2.2)), Position = Vector3.new(w[1], 9.3, w[2]), Color = Color3.fromRGB(220, 40, 50), Material = Enum.Material.SmoothPlastic })
end
-- 긴 벽의 창 (하늘빛 유리)
for i = -5, 5 do
	for _, zz in ipairs({ HALL_Z / 2 - 0.6, -HALL_Z / 2 + 0.6 }) do
		part({ Name = "Window", Size = Vector3.new(14, 5, 0.3), Position = Vector3.new(i * 22, 21, zz), Color = Color3.fromRGB(170, 215, 255), Material = Enum.Material.Glass, Transparency = 0.15, Reflectance = 0.2 })
	end
end
-- 현수막
local BANNERS = {
	{ Vector3.new(0, 15, -HALL_Z / 2 + 1.2), Enum.NormalId.Back, "🏓 핑퐁 클럽", Color3.fromRGB(220, 40, 50) },
	{ Vector3.new(0, 15, HALL_Z / 2 - 1.2), Enum.NormalId.Front, "SPIN · SPEED · CONTROL", Color3.fromRGB(30, 70, 160) },
	{ Vector3.new(-HALL_X / 2 + 1.2, 15, 0), Enum.NormalId.Right, "회전을 읽어라", Color3.fromRGB(240, 170, 30) },
	{ Vector3.new(HALL_X / 2 - 1.2, 15, 0), Enum.NormalId.Left, "11점 · 2점 차", Color3.fromRGB(40, 150, 90) },
}
for _, b in ipairs(BANNERS) do
	local along = (b[2] == Enum.NormalId.Back or b[2] == Enum.NormalId.Front)
	local ban = part({ Name = "Banner", Size = along and Vector3.new(56, 8, 0.2) or Vector3.new(0.2, 8, 56), Position = b[1], Color = b[4], Material = Enum.Material.Fabric })
	surfaceText(ban, b[2], b[3], Color3.new(1, 1, 1))
end
-- 천장
part({ Name = "Ceiling", Size = Vector3.new(HALL_X, 1, HALL_Z), Position = Vector3.new(0, HALL_H + 0.5, 0), Color = Color3.fromRGB(70, 74, 82), Material = Enum.Material.Metal })
for i = -6, 6 do
	part({ Name = "Beam", Size = Vector3.new(1.2, 1.6, HALL_Z), Position = Vector3.new(i * 20, HALL_H - 0.8, 0), Color = Color3.fromRGB(90, 96, 106), Material = Enum.Material.Metal })
end
-- 실내 빛
do
	local L = game:GetService("Lighting")
	L.Ambient = Color3.fromRGB(120, 120, 130)
	L.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	L.Brightness = 1
	L.EnvironmentDiffuseScale = 0.5
	L.EnvironmentSpecularScale = 0.4
end
do
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(12, 0.4, 12)
	spawnLoc.Position = Vector3.new(0, 0.2, -78)
	spawnLoc.Color = Color3.fromRGB(240, 200, 90)
	spawnLoc.Material = Enum.Material.SmoothPlastic
	spawnLoc.Duration = 0
	spawnLoc.Parent = world
	-- 입구 안내판
	local board = part({ Name = "Welcome", Size = Vector3.new(16, 4, 0.3), Position = Vector3.new(0, 6, -86), Color = Color3.fromRGB(20, 30, 60) })
	surfaceText(board, Enum.NormalId.Back, "탁구대 끝 노란 동그라미에서 E", Color3.fromRGB(255, 220, 120))
end

------------------------------------------------------------------------
-- 탁구대
------------------------------------------------------------------------
type Seat = { player: Player?, ai: Model?, aiDef: any?, stats: { [string]: number }, lo: any? }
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

local COURT_X, COURT_Z = 20, 30 -- 칸막이로 둘러싼 경기장 (탁구대 둘레)
local scoreboards: { [number]: { TextLabel } } = {}

local function buildTable(origin: Vector3, label: string, color: Color3, id: number)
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
	-- 빨간 경기 바닥
	tp({ Name = "Court", Size = Vector3.new(COURT_X, 0.08, COURT_Z), Position = Vector3.new(0, 0.04, 0), Color = Color3.fromRGB(156, 36, 40), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	-- 탁구대 윗판 · 가장자리 틀 · 흰 줄
	tp({ Name = "Top", Size = Vector3.new(P.W, 0.16, P.L), Position = Vector3.new(0, P.TOP - 0.08, 0), Color = Color3.fromRGB(22, 62, 128), Material = Enum.Material.SmoothPlastic })
	tp({ Name = "Apron", Size = Vector3.new(P.W - 0.1, 0.22, P.L - 0.1), Position = Vector3.new(0, P.TOP - 0.27, 0), Color = Color3.fromRGB(16, 40, 86), Material = Enum.Material.SmoothPlastic })
	tp({ Name = "LineL", Size = Vector3.new(0.1, 0.02, P.L), Position = Vector3.new(-P.W / 2 + 0.05, P.TOP + 0.005, 0), Color = white, CanCollide = false })
	tp({ Name = "LineR", Size = Vector3.new(0.1, 0.02, P.L), Position = Vector3.new(P.W / 2 - 0.05, P.TOP + 0.005, 0), Color = white, CanCollide = false })
	tp({ Name = "LineA", Size = Vector3.new(P.W, 0.02, 0.1), Position = Vector3.new(0, P.TOP + 0.005, -P.L / 2 + 0.05), Color = white, CanCollide = false })
	tp({ Name = "LineB", Size = Vector3.new(P.W, 0.02, 0.1), Position = Vector3.new(0, P.TOP + 0.005, P.L / 2 - 0.05), Color = white, CanCollide = false })
	tp({ Name = "LineMid", Size = Vector3.new(0.05, 0.02, P.L), Position = Vector3.new(0, P.TOP + 0.005, 0), Color = white, CanCollide = false })
	-- 다리: 양쪽 반대마다 접이식 틀 + 바퀴
	for sz = -1, 1, 2 do
		local zc = sz * (P.L / 4)
		for sx = -1, 1, 2 do
			tp({ Name = "Leg", Size = Vector3.new(0.22, P.TOP - 0.4, 0.22), Position = Vector3.new(sx * (P.W / 2 - 0.7), (P.TOP - 0.4) / 2 + 0.12, zc + sz * 1.6), Color = metal, Material = Enum.Material.Metal })
			tp({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.28, 0.28), Position = Vector3.new(sx * (P.W / 2 - 0.7), 0.14, zc + sz * 1.6), Color = Color3.fromRGB(20, 20, 20) })
		end
		tp({ Name = "Cross", Size = Vector3.new(P.W - 1.4, 0.16, 0.16), Position = Vector3.new(0, 0.9, zc + sz * 1.6), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Brace", Size = Vector3.new(0.14, 0.14, 3.4), Position = Vector3.new(-(P.W / 2 - 0.7), P.TOP - 0.5, zc), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Brace", Size = Vector3.new(0.14, 0.14, 3.4), Position = Vector3.new(P.W / 2 - 0.7, P.TOP - 0.5, zc), Color = metal, Material = Enum.Material.Metal })
	end
	-- 네트: 그물 (세로 · 가로 가는 줄) + 흰 띠 + 기둥과 죔쇠
	tp({ Name = "Net", Size = Vector3.new(P.W + 0.9, P.NETH - 0.05, 0.02), Position = Vector3.new(0, P.TOP + (P.NETH - 0.05) / 2, 0), Color = Color3.fromRGB(14, 20, 40), Transparency = 0.55, CanCollide = false, CastShadow = false })
	for i = 0, 30 do
		local x = -(P.W + 0.9) / 2 + (P.W + 0.9) * i / 30
		tp({ Name = "NetV", Size = Vector3.new(0.015, P.NETH - 0.06, 0.025), Position = Vector3.new(x, P.TOP + (P.NETH - 0.06) / 2, 0), Color = Color3.fromRGB(10, 14, 30), CanCollide = false, CastShadow = false })
	end
	for j = 1, 3 do
		tp({ Name = "NetH", Size = Vector3.new(P.W + 0.9, 0.015, 0.025), Position = Vector3.new(0, P.TOP + (P.NETH - 0.05) * j / 4, 0), Color = Color3.fromRGB(10, 14, 30), CanCollide = false, CastShadow = false })
	end
	tp({ Name = "NetTape", Size = Vector3.new(P.W + 0.9, 0.07, 0.05), Position = Vector3.new(0, P.TOP + P.NETH - 0.035, 0), Color = white, CanCollide = false })
	for sx = -1, 1, 2 do
		tp({ Name = "Post", Size = Vector3.new(0.1, P.NETH + 0.08, 0.1), Position = Vector3.new(sx * (P.W / 2 + 0.45), P.TOP + P.NETH / 2, 0), Color = metal, Material = Enum.Material.Metal })
		tp({ Name = "Clamp", Size = Vector3.new(0.5, 0.18, 0.22), Position = Vector3.new(sx * (P.W / 2 + 0.2), P.TOP - 0.05, 0), Color = metal, Material = Enum.Material.Metal })
	end
	-- 칸막이: 파란 판, 흰 글씨
	local function barrier(cx: number, cz: number, alongX: boolean, len: number)
		local n = math.floor(len / 2.4)
		for i = 0, n - 1 do
			local off = -len / 2 + 1.2 + i * (len / n)
			local pos = alongX and Vector3.new(cx + off, 0.42, cz) or Vector3.new(cx, 0.42, cz + off)
			local size = alongX and Vector3.new(len / n - 0.08, 0.84, 0.12) or Vector3.new(0.12, 0.84, len / n - 0.08)
			local b = tp({ Name = "Barrier", Size = size, Position = pos, Color = color, Material = Enum.Material.Fabric, CanCollide = false })
			if i % 2 == 0 then
				local face = alongX and (cz > 0 and Enum.NormalId.Back or Enum.NormalId.Front) or (cx > 0 and Enum.NormalId.Right or Enum.NormalId.Left)
				surfaceText(b, face, "PING PONG", Color3.fromRGB(235, 240, 255), Enum.Font.GothamBold)
			end
		end
	end
	barrier(0, COURT_Z / 2, true, COURT_X)
	barrier(0, -COURT_Z / 2, true, COURT_X)
	barrier(COURT_X / 2, 0, false, COURT_Z)
	barrier(-COURT_X / 2, 0, false, COURT_Z)
	-- 점수판 (옆에 세운 넘김식 판: 양쪽 면에 같은 점수)
	local sbx = P.W / 2 + 4.5
	tp({ Name = "SBLeg", Size = Vector3.new(0.15, 2, 0.15), Position = Vector3.new(sbx, 1, 0), Color = metal, Material = Enum.Material.Metal })
	tp({ Name = "SBFoot", Size = Vector3.new(0.9, 0.1, 0.9), Position = Vector3.new(sbx, 0.05, 0), Color = metal, Material = Enum.Material.Metal })
	local sb = tp({ Name = "Scoreboard", Size = Vector3.new(0.25, 1.5, 3), Position = Vector3.new(sbx, 2.6, 0), Color = Color3.fromRGB(20, 22, 30) })
	local labels = {}
	for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
		local t = surfaceText(sb, face, "0 : 0", Color3.fromRGB(255, 220, 90), Enum.Font.GothamBlack)
		table.insert(labels, t)
	end
	scoreboards[id] = labels
	-- 벤치 · 수건 상자
	tp({ Name = "Bench", Size = Vector3.new(1.2, 0.25, 5), Position = Vector3.new(-(P.W / 2 + 5), 1.2, 0), Color = Color3.fromRGB(200, 160, 110), Material = Enum.Material.Wood })
	for sz = -1, 1, 2 do
		tp({ Name = "BenchLeg", Size = Vector3.new(1, 1.1, 0.15), Position = Vector3.new(-(P.W / 2 + 5), 0.55, sz * 2.2), Color = metal, Material = Enum.Material.Metal })
	end
	tp({ Name = "TowelBox", Size = Vector3.new(0.9, 1.1, 0.9), Position = Vector3.new(COURT_X / 2 - 1.2, 0.55, COURT_Z / 2 - 1.2), Color = Color3.fromRGB(30, 60, 130), Material = Enum.Material.SmoothPlastic })
	-- 천장 조명 두 줄
	for sz = -1, 1, 2 do
		local lamp = tp({ Name = "Lamp", Size = Vector3.new(1.4, 0.3, 9), Position = Vector3.new(sz * 3.5, HALL_H - 2, 0), Color = Color3.fromRGB(255, 252, 240), Material = Enum.Material.Neon, CanCollide = false })
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Range = 34
		sl.Brightness = 2.2
		sl.Angle = 110
		sl.Color = Color3.fromRGB(255, 250, 238)
		sl.Parent = lamp
		tp({ Name = "LampWire", Size = Vector3.new(0.05, 2, 0.05), Position = Vector3.new(sz * 3.5, HALL_H - 1, -4), Color = metal, CanCollide = false })
		tp({ Name = "LampWire", Size = Vector3.new(0.05, 2, 0.05), Position = Vector3.new(sz * 3.5, HALL_H - 1, 4), Color = metal, CanCollide = false })
	end
	-- 이름판 (매달린 표지)
	local sign = tp({ Name = "Sign", Size = Vector3.new(10, 1.8, 0.2), Position = Vector3.new(0, 13, 0), Color = Color3.fromRGB(18, 22, 34), CanCollide = false })
	surfaceText(sign, Enum.NormalId.Front, label, Color3.new(1, 1, 1))
	surfaceText(sign, Enum.NormalId.Back, label, Color3.new(1, 1, 1))
	f.Parent = world
	return f
end

local TABLE_DEFS = {
	{ kind = "ai", ai = 1, pos = Vector3.new(-75, 0, -30) },
	{ kind = "ai", ai = 2, pos = Vector3.new(-25, 0, -30) },
	{ kind = "ai", ai = 3, pos = Vector3.new(25, 0, -30) },
	{ kind = "ai", ai = 2, pos = Vector3.new(75, 0, -30) },
	{ kind = "pvp", pos = Vector3.new(-50, 0, 35) },
	{ kind = "pvp", pos = Vector3.new(0, 0, 35) },
	{ kind = "pvp", pos = Vector3.new(50, 0, 35) },
}

local startMatch, leaveTable -- 아래에서 채운다

for i, d in ipairs(TABLE_DEFS) do
	local aiDef = d.ai and Config.AI[d.ai] or nil
	local label = d.kind == "ai" and ("🤖 컴퓨터 · " .. aiDef.name) or "🏓 사람끼리 대결"
	local color = d.kind == "ai" and Color3.fromRGB(26, 58, 140) or Color3.fromRGB(26, 40, 90)
	local model = buildTable(d.pos, label, color, i)
	local t: Tbl = {
		id = i, origin = d.pos, kind = d.kind, aiDef = aiDef, label = label,
		seats = {}, score = { A = 0, B = 0 }, server = "A", phase = "idle", hitter = "A",
		sim = nil, simT = 0, history = {}, netTouch = false, rally = 0, serveId = nil, gen = 0, startedServe = 0, over = false,
	}
	table.insert(tables, t)
	-- 양 끝 발판: 다가가서 E (휴대폰은 눌러서)
	for _, side in ipairs({ "A", "B" }) do
		local pad = part({ Name = "Pad" .. side, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 3.4, 3.4), CFrame = CFrame.new(d.pos + Vector3.new(0, 0.12, sideSign(side) * (P.L / 2 + 4))) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(255, 214, 90), Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, Parent = model })
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = d.kind == "ai" and "컴퓨터와 치기" or "여기서 치기"
		pr.ObjectText = label
		pr.HoldDuration = 0.2
		pr.MaxActivationDistance = 10
		pr.RequiresLineOfSight = false
		pr.Parent = pad
		pr.Triggered:Connect(function(player)
			startMatch(t, side, player)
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
	MatchEv:FireAllClients(d)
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
	return w - t.origin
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
		local pos = t.origin + Vector3.new(x, 3, sg * (P.L / 2 + back))
		root.CFrame = CFrame.lookAt(pos, Vector3.new(t.origin.X + x, pos.Y, t.origin.Z))
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

------------------------------------------------------------------------
-- 점수
------------------------------------------------------------------------
local aiPlan -- 아래에서 채운다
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
	t.server = serverFor(t)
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

local function point(t: Tbl, winner: string, why: string)
	if t.phase == "dead" or t.phase == "idle" then
		return
	end
	t.phase = "dead"
	t.gen += 1
	t.score[winner] += 1
	local msg = why
	broadcast(t, msg, { pointTo = winner })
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
							readyServe(t)
						end
					end)
				else
					t.phase = "hittable"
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
	local z = math.clamp(math.abs(aim.Z), 0.7, P.L / 2 - 0.3)
	return Vector3.new(math.clamp(aim.X, -P.W / 2 + 0.3, P.W / 2 - 0.3), P.TOP, sg * z)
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

local function swingFx(t: Tbl, side: string, kind: string, ballX: number?)
	local c = charOf((t.seats :: any)[side])
	if not c then
		return
	end
	local hand = kind
	local root = c:FindFirstChild("HumanoidRootPart")
	if ballX and root and root:IsA("BasePart") and (kind == "drive" or kind == "block" or kind == "flick") then
		-- 공이 몸 왼쪽이면 백핸드
		local rel = (ballX - toLocal(t, root.Position).X) * -sideSign(side)
		if rel > 0.4 then
			hand = "back"
		end
	end
	SwingEv:FireAllClients(c, hand)
end

-- side 가 지금 공을 친다
local function doHit(t: Tbl, side: string, shotId: string, aim: Vector3, stAll: { [string]: number }, lo: any?)
	local s = t.sim
	if not s then
		return
	end
	local shot = findShot(shotId)
	local toSide = other(side)
	local p0 = s.p
	local vin, win = s.v, s.w
	-- 공이 몸 왼쪽이면 백핸드 → 뒷면 러버, 아니면 앞면 (화면의 휘두르는 동작과 같은 기준)
	local face = "front"
	local hc = charOf((t.seats :: any)[side])
	local hroot = hc and hc:FindFirstChild("HumanoidRootPart")
	if hroot and hroot:IsA("BasePart") and (p0.X - toLocal(t, hroot.Position).X) * -sideSign(side) > 0.4 then
		face = "back"
	end
	local st = Config.face(stAll, lo, face)
	local target = clampAim(aim, toSide)
	-- 들어온 공이 빠르고 회전이 셀수록, 그리고 능력이 낮을수록 빗나간다
	local vh = Vector3.new(vin.X, 0, vin.Z)
	local dirIn = vh.Magnitude > 0.1 and vh.Unit or Vector3.new(0, 0, sideSign(side))
	local tsIn = win:Dot(UP:Cross(dirIn)) -- + 윗회전 / - 아랫회전
	local sideIn = win.Y
	local hard = vin.Magnitude / 28 + (math.abs(tsIn) + math.abs(sideIn) * 0.6) / 160
	local errR = st.err * shot.err * (0.75 + 0.5 * hard)
	if shot.needHigh and p0.Y < P.TOP + 1.5 then
		errR *= 2.6 -- 낮은 공 스매시
	end
	local r = Config.blade(lo and lo.racket)
	target += randDisc(errR)
	-- 빠르기와 회전
	local speed = shot.speed * st.speedMul
	if shot.useIncoming then
		speed = math.clamp(vh.Magnitude * 0.85, 13, 28) * math.sqrt(st.speedMul)
	end
	local top = shot.top * st.spinMul
	if shot.id == "cut" and r.cutBonus then
		top *= 1.25
	end
	-- 내가 거는 회전 (핌플은 적게) + 롱핌플은 들어온 회전을 그대로 둔다 → 방향이 바뀌니 윗회전이 아랫회전으로
	local w = spinVec(target - p0, top, shot.side * st.spinMul * (math.random() < 0.5 and 1 or -1)) * st.own
	if st.keep > 0 then
		w += win * st.keep
	end
	local v = Ball.shot(p0, target, w, speed, P, shot.lob and 1.6 or 0.15)
	-- 상대 회전을 다 못 이겨 내면: 윗회전 → 뜬다, 아랫회전 → 처진다, 옆회전 → 옆으로 샌다
	local comp = math.clamp((tsIn >= 0 and shot.readTop or shot.readBack) + st.read, 0, 0.97)
	local outDir = Vector3.new(v.X, 0, v.Z)
	outDir = outDir.Magnitude > 0.1 and outDir.Unit or Vector3.new(0, 0, -sideSign(side))
	v += UP * ((tsIn >= 0 and 0.035 or 0.06) * tsIn * (1 - comp)) + UP:Cross(outDir) * (0.035 * sideIn * (1 - comp))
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
		SwingEv:FireAllClients(c, "servehit")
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
	desc.TorsoColor = def.id == "hard" and Color3.fromRGB(180, 30, 40) or (def.id == "normal" and Color3.fromRGB(40, 90, 180) or Color3.fromRGB(60, 150, 80))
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
	m.Name = "컴퓨터 (" .. def.name .. ")"
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = def.walk
		hum.AutoRotate = false -- 늘 상대 쪽을 보고 옆걸음 (stand() 가 방향을 잡아 준다)
		hum.JumpHeight = 0
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	end
	m.Parent = workspace
	attachRacket(m, def.lo)
	local s = AI_STATS[table.find(Config.AI, def) or 2]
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
	local R = other(t.hitter)
	local seat = (t.seats :: any)[R]
	if not seat or not seat.ai or not t.sim then
		return
	end
	local def = seat.aiDef
	local g = t.gen
	local s = Ball.copy(t.sim)
	local bounced = t.phase == "hittable"
	local serving = t.phase == "serve1"
	local tt = 0
	local hitAt, hitP = nil, nil
	local endZ = P.L / 2
	for _ = 1, 1200 do
		local ev, side = Ball.step(s, P)
		tt += Ball.DT
		if ev == "table" then
			if side == R and not bounced then
				bounced = true
			elseif serving and side ~= R and not bounced then
				serving = false -- 서브가 서버 쪽에 먼저 튄 것
			else
				break -- 두 번째: 못 친다
			end
		elseif ev == "floor" or ev == "net" then
			break
		end
		if bounced then
			-- 튀고 나서 내려오기 시작해 알맞은 높이, 또는 끝줄을 넘어가면
			if (s.v.Y < 0 and s.p.Y <= P.TOP + 1.2) or math.abs(s.p.Z) > endZ + 1.2 then
				hitAt, hitP = tt, s.p
				break
			end
		end
	end
	if not hitAt or not hitP then
		return
	end
	local sg = sideSign(R)
	local stand2 = t.origin + Vector3.new(hitP.X - 1.1 * sg, 0, hitP.Z + sg * 1.4)
	local hum = seat.ai:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:MoveTo(stand2)
	end
	local hp = hitP
	task.delay(math.max(0, hitAt - 0.02), function()
		if t.phase ~= "hittable" or other(t.hitter) ~= R or not t.sim or t.gen ~= g then
			return
		end
		local root = seat.ai:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local ballW = t.origin + t.sim.p
		local d = Vector3.new(ballW.X - root.Position.X, 0, ballW.Z - root.Position.Z).Magnitude
		if d > def.reach + 1.0 or math.random() < def.miss then
			SwingEv:FireAllClients(seat.ai, "drive") -- 헛스윙
			return
		end
		-- 기술 고르기
		local vh = Vector3.new(t.sim.v.X, 0, t.sim.v.Z)
		local dirIn = vh.Magnitude > 0.1 and vh.Unit or Vector3.new(0, 0, -sg)
		local tsIn = t.sim.w:Dot(UP:Cross(dirIn))
		local shotId
		if hp.Y > P.TOP + 1.9 and def.id ~= "easy" then
			shotId = "smash"
		elseif tsIn < -50 and math.random() < 0.6 then
			shotId = "cut"
		else
			shotId = def.shots[math.random(1, #def.shots)]
		end
		local tz = -sg * (P.L / 2) * (0.45 + math.random() * 0.45)
		local tx = (math.random() * 2 - 1) * (P.W / 2 - 0.7)
		doHit(t, R, shotId, Vector3.new(tx, P.TOP, tz), seat.stats, seat.lo)
	end)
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
		hum.WalkSpeed = playerStats(player).walk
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
	if t.kind == "ai" and (t.seats.A or t.seats.B) then
		ToastEv:FireClient(player, { text = "이 탁구대는 지금 경기 중이에요" })
		return
	end
	(t.seats :: any)[side] = { player = player, stats = playerStats(player), lo = profiles[player] }
	setWalk(player)
	if t.kind == "ai" then
		makeAI(t, other(side), t.aiDef)
	end
	if t.seats.A and t.seats.B then
		t.score = { A = 0, B = 0 }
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
				hum.WalkSpeed = Config.LOBBY_WALK
				hum.JumpHeight = Config.LOBBY_JUMP
			end
		end
		(t.seats :: any)[side] = nil
	end
	t.phase = "idle"
	t.sim = nil
	t.gen += 1
	t.score = { A = 0, B = 0 }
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
	broadcast(t, "🏆 " .. nameOf(ws) .. " 승리!", { winner = winner })
	for _, pair in ipairs({ { ws, true }, { ls, false } }) do
		local seat, won = pair[1], pair[2]
		if seat and seat.player then
			local pf = profiles[seat.player]
			local xp, coins
			if t.kind == "ai" then
				local d = t.aiDef
				xp = won and d.xp or math.floor(d.xp * Config.LOSE_RATE)
				coins = won and d.coins or math.floor(d.coins * Config.LOSE_RATE)
			else
				xp = won and Config.PVP_REWARD.winXp or Config.PVP_REWARD.loseXp
				coins = won and Config.PVP_REWARD.winCoins or Config.PVP_REWARD.loseCoins
			end
			if pf then
				if won then
					pf.wins += 1
				else
					pf.losses += 1
				end
			end
			ToastEv:FireClient(seat.player, { text = string.format("%s  +%d 경험치 · +%d 코인", won and "🏆 승리!" or "패배…", xp, coins), big = true })
			giveXp(seat.player, xp, coins)
		end
	end
	task.delay(4, function()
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
-- 요청
------------------------------------------------------------------------
local lastHitTry: { [Player]: number } = {}

local function asVec(v: any): Vector3?
	if typeof(v) == "Vector3" and v.X == v.X and v.Z == v.Z then
		return v
	end
	return nil
end

Request.OnServerEvent:Connect(function(player, action, a1, a2)
	local p = profiles[player]
	if not p then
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
		-- 최근 0.45초 동안 공이 팔 닿는 곳에 있었나 (지연을 너그럽게)
		local st = playerStats(player)
		local me = toLocal(t, root.Position)
		local ok = false
		for _, h in ipairs(t.history) do
			local d = Vector3.new(h.p.X - me.X, 0, h.p.Z - me.Z).Magnitude
			if d <= st.reach + 1.2 and h.p.Y < P.TOP + 7 then
				ok = true
				break
			end
		end
		local cur = t.sim.p
		if not ok and Vector3.new(cur.X - me.X, 0, cur.Z - me.Z).Magnitude <= st.reach + 1.2 then
			ok = true
		end
		if not ok then
			return -- 헛스윙 (벌은 없음)
		end
		doHit(t, side, a1, toLocal(t, aimW), st, p)
	elseif action == "serve" then
		local t, side = seatOf(player)
		local aimW = asVec(a2)
		if not t or not side or not aimW or type(a1) ~= "string" then
			return
		end
		doServe(t, side, a1, toLocal(t, aimW), playerStats(player))
	elseif action == "leave" then
		leaveTable(player, "경기를 그만뒀어요")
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
				if p.coins < b.price then
					ToastEv:FireClient(player, { text = "코인이 모자라요" })
					return
				end
				p.coins -= b.price
				p.rackets[b.id] = true
				ToastEv:FireClient(player, { text = "🪵 " .. b.name .. " 샀어요!", big = true })
			end
			p.racket = b.id
		elseif action == "rubber" then
			if type(a1) ~= "string" or Config.rubber(a1).id ~= a1 then
				return
			end
			local r = Config.rubber(a1)
			if not p.rubbers[r.id] then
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
		end
		-- 죽거나 다시 태어나면 경기에서 빠진다
		leaveTable(player, nil)
	end)
	if player.Character and profiles[player] then
		attachRacket(player.Character, profiles[player])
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
						if Vector3.new(lp.X, 0, lp.Z).Magnitude > 32 then
							leaveTable(seat.player, "탁구대에서 멀어져서 경기를 그만뒀어요")
						elseif lp.Z * sideSign(side) < 1 then
							local fix = t.origin + Vector3.new(lp.X, lp.Y, sideSign(side) * 1.2)
							root.CFrame = CFrame.new(fix) * (root.CFrame - root.CFrame.Position)
						end
					end
				end
			end
			if t.phase == "ready" and os.clock() - t.startedServe > 12 then
				local seat = (t.seats :: any)[t.server]
				if seat and seat.player then
					t.startedServe = os.clock()
					doServe(t, t.server, "pendulum", Vector3.new(0, P.TOP, -sideSign(t.server) * P.L / 4), seat.stats)
				end
			end
		end
	end
end)
