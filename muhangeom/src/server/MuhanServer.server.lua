-- 무한검 서버: 저장 · 땅과 부술 것 · 휘두르기 · 무기 · 환생 · 로벅스
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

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
local Request = remote("Request") -- 사람 → 서버 (swing · rebirth · auto · buy)
local StateEv = remote("State") -- 서버 → 사람 (내 기록)
local HitEv = remote("Hit") -- 서버 → 사람 (때린 것 · 얻은 힘)
local ToastEv = remote("Toast") -- 서버 → 사람 (알림)

------------------------------------------------------------------------
-- 기록
------------------------------------------------------------------------
type Profile = { power: number, rebirths: number, best: number, auto: boolean, owns: { [string]: boolean } }
local profiles: { [Player]: Profile } = {}
local loaded: { [Player]: boolean } = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("Muhangeom_v1")
end)

local function num(v: any, cap: number): number
	local n = tonumber(v)
	if not n or n ~= n then
		return 0
	end
	return math.clamp(n, 0, cap)
end

local function load(player: Player): Profile
	local p: Profile = { power = 0, rebirths = 0, best = 0, auto = false, owns = {} }
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync("u" .. player.UserId)
		end)
		if ok and type(data) == "table" then
			p.power = num(data.power, 1e300)
			p.rebirths = math.floor(num(data.rebirths, 1e6))
			p.best = num(data.best, 1e300)
			p.auto = data.auto == true
			p.best = math.max(p.best, p.power)
		end
		loaded[player] = ok
	end
	return p
end

local function save(player: Player)
	local p = profiles[player]
	if not p or not store or not loaded[player] then
		return
	end
	pcall(function()
		(store :: DataStore):SetAsync("u" .. player.UserId, { power = p.power, rebirths = p.rebirths, best = p.best, auto = p.auto })
	end)
end

local function multOf(p: Profile): number
	return Config.rebirthMult(p.rebirths) * (p.owns.power2x and 2 or 1)
end

local function autoAllowed(p: Profile): boolean
	return p.owns.auto == true or p.rebirths >= Config.AUTO_FREE_REBIRTH
end

local function pushState(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	StateEv:FireClient(player, {
		power = p.power,
		rebirths = p.rebirths,
		best = p.best,
		mult = multOf(p),
		auto = p.auto and autoAllowed(p),
		autoAllowed = autoAllowed(p),
		owns = p.owns,
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		local pw = ls:FindFirstChild("힘") :: StringValue?
		if pw then
			pw.Value = Config.fmt(p.power)
		end
		local rb = ls:FindFirstChild("환생") :: IntValue?
		if rb then
			rb.Value = p.rebirths
		end
	end
end

------------------------------------------------------------------------
-- 땅 만들기 (X 축으로 줄지어)
------------------------------------------------------------------------
local mapFolder = Instance.new("Folder")
mapFolder.Name = "World"
mapFolder.Parent = workspace
local thingFolder = Instance.new("Folder")
thingFolder.Name = "Things"
thingFolder.Parent = workspace

local function part(props: { [string]: any }): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(p :: any)[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

type ZoneInfo = { idx: number, def: any, center: Vector3, half: number }
local zones: { ZoneInfo } = {}
do
	local x = 0
	for i, z in ipairs(Config.Zones) do
		if i > 1 then
			x += Config.Zones[i - 1].size / 2 + Config.ZONE_GAP + z.size / 2
		end
		local c = Vector3.new(x, 0, 0)
		table.insert(zones, { idx = i, def = z, center = c, half = z.size / 2 })
		part({ Name = "Ground_" .. z.id, Size = Vector3.new(z.size, 8, z.size), Position = c - Vector3.new(0, 4, 0), Color = z.ground, Material = z.dark and Enum.Material.Slate or Enum.Material.Grass, Parent = mapFolder })
		-- 땅 이름 팻말
		local sign = part({ Name = "Sign_" .. z.id, Size = Vector3.new(1, 1, 1), Position = c + Vector3.new(-z.size / 2 + 20, 18, 0), Transparency = 1, CanCollide = false, Parent = mapFolder })
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 300, 0, 60)
		bb.MaxDistance = 400
		bb.Parent = sign
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Font = Enum.Font.GothamBlack
		tl.TextScaled = true
		tl.TextColor3 = Color3.new(1, 1, 1)
		tl.TextStrokeTransparency = 0.3
		tl.Text = z.name
		tl.Parent = bb
		if i > 1 then
			-- 앞 땅과 잇는 다리와 문
			local prev = zones[i - 1]
			local x0 = prev.center.X + prev.half
			local x1 = c.X - z.size / 2
			part({ Name = "Bridge_" .. z.id, Size = Vector3.new(x1 - x0, 6, 30), Position = Vector3.new((x0 + x1) / 2, -3, 0), Color = Color3.fromRGB(150, 120, 90), Material = Enum.Material.WoodPlanks, Parent = mapFolder })
			local gate = part({ Name = "Gate", Size = Vector3.new(2, 40, 30), Position = Vector3.new(x0 + 6, 20, 0), Color = Color3.fromRGB(255, 200, 80), Material = Enum.Material.ForceField, Transparency = 0.3, Parent = mapFolder })
			gate:SetAttribute("Need", z.need)
			gate:SetAttribute("ZoneName", z.name)
		end
	end
	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Anchored = true
	spawnLoc.Size = Vector3.new(12, 1, 12)
	spawnLoc.Position = zones[1].center + Vector3.new(-zones[1].half + 25, 0.5, 0)
	spawnLoc.Color = Color3.fromRGB(255, 220, 120)
	spawnLoc.Material = Enum.Material.Neon
	spawnLoc.Transparency = 0.4
	spawnLoc.Duration = 0
	spawnLoc.Parent = mapFolder
end
local SPAWN_AT = zones[1].center + Vector3.new(-zones[1].half + 25, 4, 0)

local function zoneAt(pos: Vector3): ZoneInfo?
	for _, z in ipairs(zones) do
		if math.abs(pos.X - z.center.X) <= z.half and math.abs(pos.Z - z.center.Z) <= z.half then
			return z
		end
	end
	return nil
end

------------------------------------------------------------------------
-- 부술 것
------------------------------------------------------------------------
type Thing = { model: Model, hp: number, max: number, def: any, zone: ZoneInfo, center: Vector3, radius: number, alive: boolean }
local things: { Thing } = {}
local rng = Random.new(20261222)

local function build(def: any, at: Vector3): (Model, Vector3, number)
	local s = def.size
	local m = Instance.new("Model")
	m.Name = def.name
	local c = def.color
	local h = s
	local function add(props: { [string]: any }): BasePart
		props.Parent = m
		props.Color = props.Color or c
		return part(props)
	end
	local sh = def.shape
	if sh == "grass" then
		for k = -1, 1 do
			add({ Size = Vector3.new(0.3 * s, s, 0.3 * s), CFrame = CFrame.new(at + Vector3.new(k * 0.3 * s, s / 2, 0)) * CFrame.Angles(0, 0, math.rad(k * 15)), Material = Enum.Material.Grass, CanCollide = false })
		end
	elseif sh == "rock" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), Position = at + Vector3.new(0, s * 0.35, 0), Material = Enum.Material.Slate })
		h = s * 0.85
	elseif sh == "crate" then
		add({ Size = Vector3.new(s, s, s), Position = at + Vector3.new(0, s / 2, 0), Material = Enum.Material.WoodPlanks })
	elseif sh == "bush" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.8, s), Position = at + Vector3.new(0, s * 0.35, 0), Material = Enum.Material.Grass })
	elseif sh == "tree" then
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(s * 0.7, s * 0.18, s * 0.18), CFrame = CFrame.new(at + Vector3.new(0, s * 0.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(100, 70, 45), Material = Enum.Material.Wood })
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s * 0.75, s * 0.75, s * 0.75), Position = at + Vector3.new(0, s * 0.85, 0), Material = Enum.Material.Grass })
		h = s * 1.2
	elseif sh == "house" then
		add({ Size = Vector3.new(s, s * 0.55, s * 0.8), Position = at + Vector3.new(0, s * 0.275, 0), Material = Enum.Material.Plaster })
		local roof = Color3.fromRGB(110, 70, 50)
		add({ Size = Vector3.new(s * 1.05, s * 0.3, s * 0.42), CFrame = CFrame.new(at + Vector3.new(0, s * 0.7, s * 0.2)), Color = roof, Material = Enum.Material.Slate })
		add({ Size = Vector3.new(s * 1.05, s * 0.3, s * 0.42), CFrame = CFrame.new(at + Vector3.new(0, s * 0.7, -s * 0.2)), Color = roof, Material = Enum.Material.Slate })
		h = s * 0.85
	elseif sh == "tower" then
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(s * 1.3, s * 0.45, s * 0.45), CFrame = CFrame.new(at + Vector3.new(0, s * 0.65, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Brick })
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s * 0.55, s * 0.55, s * 0.55), Position = at + Vector3.new(0, s * 1.35, 0), Color = Color3.fromRGB(150, 60, 50), Material = Enum.Material.Slate })
		h = s * 1.6
	elseif sh == "wall" then
		add({ Size = Vector3.new(s, s * 0.5, s * 0.2), Position = at + Vector3.new(0, s * 0.25, 0), Material = Enum.Material.Brick })
		h = s * 0.5
	elseif sh == "peak" then
		for k = 0, 2 do
			local w = s * (1 - k * 0.3)
			add({ Size = Vector3.new(w, s * 0.34, w), CFrame = CFrame.new(at + Vector3.new(0, s * (0.17 + k * 0.33), 0)) * CFrame.Angles(0, math.rad(k * 30), 0), Color = k == 2 and Color3.fromRGB(240, 245, 255) or c, Material = Enum.Material.Rock })
		end
	elseif sh == "cloud" then
		for k = -1, 1 do
			add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s * 0.6, s * 0.45, s * 0.6), Position = at + Vector3.new(k * s * 0.35, s * 0.3, 0), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
		h = s * 0.6
	elseif sh == "planet" or sh == "star" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), Position = at + Vector3.new(0, s * 0.5, 0), Material = sh == "star" and Enum.Material.Neon or Enum.Material.SmoothPlastic })
	elseif sh == "hole" then
		add({ Shape = Enum.PartType.Ball, Size = Vector3.new(s * 0.7, s * 0.7, s * 0.7), Position = at + Vector3.new(0, s * 0.5, 0), Material = Enum.Material.SmoothPlastic })
		add({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(s * 0.04, s * 1.2, s * 1.2), CFrame = CFrame.new(at + Vector3.new(0, s * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(80)), Color = Color3.fromRGB(190, 120, 255), Material = Enum.Material.Neon, CanCollide = false })
	else
		add({ Size = Vector3.new(s, s, s), Position = at + Vector3.new(0, s / 2, 0) })
	end
	local center = at + Vector3.new(0, h / 2, 0)
	return m, center, math.max(s, h) * 0.55
end

local function randomSpot(z: ZoneInfo, def: any): Vector3
	local margin = math.max(16, def.size)
	for _ = 1, 30 do
		local x = z.center.X + rng:NextNumber(-z.half + margin, z.half - margin)
		local zz = z.center.Z + rng:NextNumber(-z.half + margin, z.half - margin)
		local at = Vector3.new(x, 0, zz)
		-- 들어오는 길목 (서쪽 가장자리 가운데) 은 비운다
		local okSpot = not (math.abs(zz) < 20 + def.size / 2 and x < z.center.X - z.half + 60 + def.size)
		if okSpot then
			for _, t in ipairs(things) do
				if t.alive and t.zone == z and (t.center - at).Magnitude < t.radius + def.size * 0.6 + 4 then
					okSpot = false
					break
				end
			end
		end
		if okSpot then
			return at
		end
	end
	return Vector3.new(z.center.X + rng:NextNumber(-z.half / 2, z.half / 2), 0, z.center.Z + rng:NextNumber(-z.half / 2, z.half / 2))
end

local function placeThing(t: Thing)
	local at = randomSpot(t.zone, t.def)
	local m, center, radius = build(t.def, at)
	m:SetAttribute("HP", t.max)
	m:SetAttribute("MaxHP", t.max)
	m.Parent = thingFolder
	t.model = m
	t.center = center
	t.radius = radius
	t.hp = t.max
	t.alive = true
end

for _, z in ipairs(zones) do
	for _, def in ipairs(z.def.things) do
		for _ = 1, def.n do
			local t: Thing = { model = nil :: any, hp = def.hp, max = def.hp, def = def, zone = z, center = Vector3.zero, radius = 1, alive = false }
			table.insert(things, t)
			placeThing(t)
		end
	end
end

------------------------------------------------------------------------
-- 무기 (손에 붙인다. 힘이 오르면 다시 만든다)
------------------------------------------------------------------------
local weapons: { [Player]: { model: Model, weld: Weld, len: number, form: number, swinging: boolean } } = {}
local REST = CFrame.Angles(math.rad(-50), 0, 0)

local function makeWeapon(player: Player)
	local p = profiles[player]
	local char = player.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if not p or not hand or not hand:IsA("BasePart") then
		return
	end
	local old = weapons[player]
	if old then
		old.model:Destroy()
	end
	local formIdx = Config.formIndex(p.best)
	local form = Config.Forms[formIdx]
	local L = Config.bladeLength(p.best)
	local w = 0.32 * form.width
	local m = Instance.new("Model")
	m.Name = "MuhanWeapon"
	local function wpart(props: { [string]: any }): BasePart
		local q = Instance.new("Part")
		q.Anchored = false
		q.CanCollide = false
		q.CanQuery = false
		q.CanTouch = false
		q.Massless = true
		q.CastShadow = false
		q.TopSurface = Enum.SurfaceType.Smooth
		q.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in pairs(props) do
			(q :: any)[k] = v
		end
		q.Parent = m
		return q
	end
	-- 손잡이 (원점) → 위 (+Y) 로 날
	local gripLen = 1.2
	local grip = wpart({ Name = "Grip", Size = Vector3.new(w * 0.45, gripLen, w * 0.45), Color = Color3.fromRGB(60, 40, 30), Material = Enum.Material.Fabric })
	local function attach(q: BasePart, off: CFrame)
		q.CFrame = grip.CFrame * off
		local wd = Instance.new("WeldConstraint")
		wd.Part0 = grip
		wd.Part1 = q
		wd.Parent = q
	end
	-- 단계 (1 ~ 11) 가 오를수록 하나씩 더 붙는다: 코등이 → 홈 → 빛 → 불티 → 번개 → 얼음 결정 → 고리 → 이중 날 → 별가루 → 무한의 붉은 날
	local tier = formIdx
	local glow = form.glow or form.blade
	local function neon(props: { [string]: any }): BasePart
		props.Material = Enum.Material.Neon
		return wpart(props)
	end
	if form.guard then
		local gcol = tier >= 8 and Color3.fromRGB(30, 30, 40) or Color3.fromRGB(200, 170, 80)
		local guard = wpart({ Name = "Guard", Size = Vector3.new(w * (tier >= 4 and 3.2 or 2.4), w * 0.35, w * 0.6), Color = gcol, Material = Enum.Material.Metal })
		attach(guard, CFrame.new(0, gripLen / 2, 0))
		if tier >= 4 then
			-- 코등이 양 끝이 위로 휜다
			for sgn = -1, 1, 2 do
				local tip = wpart({ Name = "GuardTip", Size = Vector3.new(w * 0.3, w * 0.9, w * 0.4), Color = gcol, Material = Enum.Material.Metal })
				attach(tip, CFrame.new(sgn * w * 1.55, gripLen / 2 + w * 0.35, 0) * CFrame.Angles(0, 0, math.rad(-sgn * 25)))
			end
			local gem = neon({ Name = "Gem", Shape = Enum.PartType.Ball, Size = Vector3.new(w * 0.55, w * 0.55, w * 0.55), Color = glow })
			attach(gem, CFrame.new(0, gripLen / 2, -w * 0.28))
		end
		local pommel = wpart({ Name = "Pommel", Shape = Enum.PartType.Ball, Size = Vector3.new(w * 0.7, w * 0.7, w * 0.7), Color = gcol, Material = Enum.Material.Metal })
		attach(pommel, CFrame.new(0, -gripLen / 2, 0))
	end
	-- 날: 몸통 + 뾰족한 끝 (쐐기 두 개)
	local bodyLen = L * 0.86
	local blade = wpart({ Name = "Blade", Size = Vector3.new(w, bodyLen, w * 0.22), Color = form.blade, Material = form.mat, Reflectance = tier >= 3 and tier < 5 and 0.25 or 0 })
	attach(blade, CFrame.new(0, gripLen / 2 + bodyLen / 2, 0))
	if tier >= 2 then
		local tipLen = L - bodyLen
		for sgn = -1, 1, 2 do
			local tip = Instance.new("WedgePart")
			tip.Anchored = false
			tip.CanCollide = false
			tip.CanQuery = false
			tip.CanTouch = false
			tip.Massless = true
			tip.CastShadow = false
			tip.Size = Vector3.new(w * 0.22, tipLen, w / 2)
			tip.Color = form.blade
			tip.Material = form.mat
			tip.Parent = m
			attach(tip, CFrame.new(sgn * w / 4, gripLen / 2 + bodyLen + tipLen / 2, 0) * CFrame.Angles(0, math.rad(sgn * 90), 0))
		end
	end
	if tier >= 3 then
		-- 날 가운데 홈 (빛나는 줄)
		local fuller = neon({ Name = "Fuller", Size = Vector3.new(w * 0.14, bodyLen * 0.8, w * 0.26), Color = tier >= 5 and glow or Color3.fromRGB(230, 235, 245), Transparency = tier >= 5 and 0 or 0.4 })
		attach(fuller, CFrame.new(0, gripLen / 2 + bodyLen * 0.45, 0))
	end
	if tier >= 9 then
		-- 이중 날: 빛나는 심 위에 반투명 겉날
		local outer = wpart({ Name = "Outer", Size = Vector3.new(w * 1.35, bodyLen * 1.02, w * 0.12), Color = glow, Material = Enum.Material.Glass, Transparency = 0.55 })
		attach(outer, CFrame.new(0, gripLen / 2 + bodyLen / 2, 0))
	end
	if tier >= 11 then
		-- 무한검: 검은 날 양쪽에 붉은 날끝
		for sgn = -1, 1, 2 do
			local edge = neon({ Name = "Edge", Size = Vector3.new(w * 0.1, bodyLen, w * 0.24), Color = Color3.fromRGB(255, 40, 70) })
			attach(edge, CFrame.new(sgn * w * 0.5, gripLen / 2 + bodyLen / 2, 0))
		end
	end
	if tier >= 8 then
		-- 날 밑동을 감싸는 빛 고리
		for k = 0, 1 do
			local ring = neon({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, w * (2.2 + k * 0.6), w * (2.2 + k * 0.6)), Color = glow, Transparency = 0.35 + k * 0.2 })
			attach(ring, CFrame.new(0, gripLen / 2 + 0.5 + k * L * 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)))
		end
	end
	if tier >= 7 then
		-- 얼음 결정 (날을 따라 박힌 조각)
		for k = 1, 3 do
			local cr = wpart({ Name = "Crystal", Size = Vector3.new(w * 0.35, w * 0.9, w * 0.35), Color = Color3.fromRGB(200, 245, 255), Material = Enum.Material.Glass, Transparency = 0.2 })
			local sgn = k % 2 == 0 and 1 or -1
			attach(cr, CFrame.new(sgn * w * 0.6, gripLen / 2 + bodyLen * (0.2 + k * 0.22), 0) * CFrame.Angles(0, 0, math.rad(sgn * -35)))
		end
	end
	-- 휘두를 때 남는 빛 자국: 단계마다 길고 진하게
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, -bodyLen * 0.3, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, L - bodyLen / 2, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.12 + tier * 0.03
	trail.Color = tier >= 10 and ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(0.5, glow), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 80, 255)) }) or ColorSequence.new(glow)
	trail.Transparency = NumberSequence.new(tier >= 5 and 0.05 or 0.35, 1)
	trail.LightEmission = form.glow and 1 or 0.3
	trail.FaceCamera = true
	trail.Parent = blade
	local function emitter(props: { [string]: any })
		local e = Instance.new("ParticleEmitter")
		e.LightEmission = 1
		e.LockedToPart = false
		for k, v in pairs(props) do
			(e :: any)[k] = v
		end
		e.Parent = blade
	end
	if form.glow then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 8 + tier
		light.Brightness = 1 + tier * 0.25
		light.Parent = blade
		-- 은은한 빛 가루 (모든 빛나는 검)
		emitter({ Color = ColorSequence.new(glow), Size = NumberSequence.new(0.35, 0), Lifetime = NumberRange.new(0.4, 0.8), Rate = 10 + tier * 3, Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180) })
	end
	if tier == 5 or tier == 8 then
		-- 불꽃: 위로 타오르는 불티
		emitter({ Color = ColorSequence.new(Color3.fromRGB(255, 200, 60), glow), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(0.3, 0.6), Rate = 40, Speed = NumberRange.new(2, 4), Acceleration = Vector3.new(0, 8, 0), SpreadAngle = Vector2.new(20, 20) })
	end
	if tier == 6 or tier >= 10 then
		-- 번개: 짧게 튀는 전기 불꽃
		emitter({ Color = ColorSequence.new(Color3.fromRGB(230, 245, 255)), Size = NumberSequence.new(0.18, 0), Lifetime = NumberRange.new(0.06, 0.14), Rate = 60, Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180), Squash = NumberSequence.new(-2) })
	end
	if tier == 7 then
		-- 냉기: 아래로 가라앉는 서리
		emitter({ Color = ColorSequence.new(Color3.fromRGB(220, 250, 255)), Size = NumberSequence.new(0.5, 0.1), Transparency = NumberSequence.new(0.3, 1), Lifetime = NumberRange.new(0.8, 1.4), Rate = 18, Speed = NumberRange.new(0.2, 0.8), Acceleration = Vector3.new(0, -3, 0) })
	end
	if tier >= 9 then
		-- 별가루: 천천히 맴도는 반짝이
		emitter({ Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), glow), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.4), NumberSequenceKeypoint.new(1, 0) }), Lifetime = NumberRange.new(1, 2), Rate = 14, Speed = NumberRange.new(0.5, 1.5), RotSpeed = NumberRange.new(-180, 180), SpreadAngle = Vector2.new(180, 180) })
	end
	if tier >= 11 then
		-- 무한검: 검은 연기 + 붉은 빛
		emitter({ Color = ColorSequence.new(Color3.fromRGB(20, 0, 10)), LightEmission = 0, Size = NumberSequence.new(0.8, 1.6), Transparency = NumberSequence.new(0.4, 1), Lifetime = NumberRange.new(0.8, 1.2), Rate = 16, Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, 2, 0) })
	end
	m.PrimaryPart = grip
	m.Parent = char
	grip.CFrame = hand.CFrame
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = grip
	weld.C0 = CFrame.new(0, -0.2, 0) * REST
	weld.C1 = CFrame.new(0, -gripLen / 2 + 0.3, 0)
	weld.Parent = grip
	weapons[player] = { model = m, weld = weld, len = L, form = formIdx, swinging = false }
end

local function refreshWeapon(player: Player)
	local p = profiles[player]
	local wpn = weapons[player]
	if not p then
		return
	end
	local formIdx = Config.formIndex(p.best)
	if not wpn or not wpn.model.Parent or wpn.form ~= formIdx then
		local before = wpn and wpn.form or formIdx
		makeWeapon(player)
		if wpn and formIdx > before then
			ToastEv:FireClient(player, { text = "⚔ 새 검: " .. Config.Forms[formIdx].name .. "!", big = true })
		end
	end
end

-- 휘두르는 모습 (서버에서 손목을 돌려 모두에게 보인다)
local function swingAnim(player: Player)
	local wpn = weapons[player]
	if not wpn or wpn.swinging or not wpn.weld.Parent then
		return
	end
	wpn.swinging = true
	local base = CFrame.new(0, -0.2, 0)
	local up = TweenService:Create(wpn.weld, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { C0 = base * CFrame.Angles(math.rad(40), 0, 0) })
	local down = TweenService:Create(wpn.weld, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { C0 = base * CFrame.Angles(math.rad(-140), 0, 0) })
	local back = TweenService:Create(wpn.weld, TweenInfo.new(0.15, Enum.EasingStyle.Sine), { C0 = base * REST })
	up:Play()
	up.Completed:Wait()
	down:Play()
	down.Completed:Wait()
	back:Play()
	back.Completed:Wait()
	wpn.swinging = false
end

------------------------------------------------------------------------
-- 휘두르기
------------------------------------------------------------------------
local lastSwing: { [Player]: number } = {}

local function swing(player: Player, isAuto: boolean?)
	local p = profiles[player]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not p or not root or not root:IsA("BasePart") or not hum or hum.Health <= 0 then
		return
	end
	local now = os.clock()
	local cd = isAuto and Config.AUTO_CD or Config.SWING_CD
	if now - (lastSwing[player] or 0) < cd - 0.05 then
		return
	end
	lastSwing[player] = now
	task.spawn(swingAnim, player)
	local reach = Config.reach(p.best)
	local pos = root.Position
	local look = root.CFrame.LookVector
	local cands = {}
	for _, t in ipairs(things) do
		if t.alive and t.zone.def.need <= p.power then
			local to = t.center - pos
			local flat = Vector3.new(to.X, 0, to.Z)
			local d = flat.Magnitude - t.radius
			if d <= reach and math.abs(to.Y) <= reach + t.radius then
				local facing = flat.Magnitude > 0.01 and flat.Unit:Dot(look) or 1
				if facing > -0.1 or d < 3 then
					table.insert(cands, { t = t, d = d })
				end
			end
		end
	end
	if #cands == 0 then
		return
	end
	table.sort(cands, function(a, b)
		return a.d < b.d
	end)
	local dmg = Config.damage(p.power)
	local mult = multOf(p)
	local gained = 0
	local hits = {}
	for i = 1, math.min(#cands, Config.cleave(p.best)) do
		local t = cands[i].t
		local dealt = math.min(t.hp, dmg)
		t.hp -= dealt
		local g = dealt * mult
		gained += g
		local broke = t.hp <= 0
		table.insert(hits, { model = t.model, pos = t.center, gain = g, hp = math.max(0, t.hp), max = t.max, broke = broke, size = t.def.size })
		if broke then
			t.alive = false
			local m = t.model
			task.delay(0.05, function()
				m:Destroy()
			end)
			task.delay(Config.RESPAWN, function()
				placeThing(t)
			end)
		else
			t.model:SetAttribute("HP", t.hp)
		end
	end
	local before = p.power
	p.power += gained
	p.best = math.max(p.best, p.power)
	HitEv:FireClient(player, hits)
	-- 새 땅이 열렸나
	for _, z in ipairs(zones) do
		if z.def.need > before and z.def.need <= p.power then
			ToastEv:FireClient(player, { text = "🔓 " .. z.def.name .. " 이(가) 열렸어요!", big = true })
		end
	end
	refreshWeapon(player)
	pushState(player)
end

------------------------------------------------------------------------
-- 환생
------------------------------------------------------------------------
local function rebirth(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	local need = Config.rebirthNeed(p.rebirths)
	if p.power < need then
		ToastEv:FireClient(player, { text = "환생하려면 힘 " .. Config.fmt(need) .. " 이(가) 필요해요" })
		return
	end
	p.rebirths += 1
	p.power = 0
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.CFrame = CFrame.new(SPAWN_AT)
	end
	makeWeapon(player)
	ToastEv:FireClient(player, { text = string.format("✨ %d번째 환생! 얻는 힘 ×%s", p.rebirths, tostring(Config.rebirthMult(p.rebirths))), big = true })
	if p.rebirths == Config.AUTO_FREE_REBIRTH and not p.owns.auto then
		ToastEv:FireClient(player, { text = "🤖 자동 휘두르기가 열렸어요!", big = true })
	end
	pushState(player)
	save(player)
end

------------------------------------------------------------------------
-- 로벅스
------------------------------------------------------------------------
local function checkPasses(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	for _, ps in ipairs(Config.Passes) do
		if ps.gamepass > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, ps.gamepass)
			end)
			if ok and owns then
				p.owns[ps.id] = true
			end
		end
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if not bought then
		return
	end
	local p = profiles[player]
	if not p then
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
-- 요청
------------------------------------------------------------------------
Request.OnServerEvent:Connect(function(player, action, arg)
	local p = profiles[player]
	if not p then
		return
	end
	if action == "swing" then
		swing(player, false)
	elseif action == "rebirth" then
		rebirth(player)
	elseif action == "auto" then
		if autoAllowed(p) then
			p.auto = not p.auto
		else
			p.auto = false
			ToastEv:FireClient(player, { text = string.format("자동 휘두르기는 상점 또는 환생 %d번에 열려요", Config.AUTO_FREE_REBIRTH) })
		end
		pushState(player)
	elseif action == "buy" then
		for _, ps in ipairs(Config.Passes) do
			if ps.id == arg then
				if ps.gamepass > 0 then
					MarketplaceService:PromptGamePassPurchase(player, ps.gamepass)
				else
					ToastEv:FireClient(player, { text = "🔒 아직 준비 중이에요" })
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- 들고 나기
------------------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player
	local pw = Instance.new("StringValue")
	pw.Name = "힘"
	pw.Value = "0"
	pw.Parent = ls
	local rb = Instance.new("IntValue")
	rb.Name = "환생"
	rb.Parent = ls
	profiles[player] = load(player)
	checkPasses(player)
	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		makeWeapon(player)
		pushState(player)
	end)
	if player.Character then
		makeWeapon(player)
	end
	pushState(player)
end)

Players.PlayerRemoving:Connect(function(player)
	save(player)
	profiles[player] = nil
	loaded[player] = nil
	weapons[player] = nil
	lastSwing[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		save(player)
	end
end)

-- 자동 저장 · 자동 휘두르기 · 못 들어갈 땅에 있으면 돌려보내기
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			save(player)
		end
	end
end)

local autoAcc = 0
local guardAcc = 0
RunService.Heartbeat:Connect(function(dt)
	autoAcc += dt
	guardAcc += dt
	if autoAcc >= Config.AUTO_CD then
		autoAcc = 0
		for player, p in pairs(profiles) do
			if p.auto and autoAllowed(p) then
				task.spawn(swing, player, true)
			end
		end
	end
	if guardAcc >= 1 then
		guardAcc = 0
		for player, p in pairs(profiles) do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local z = zoneAt(root.Position)
				if z and z.def.need > p.power then
					root.CFrame = CFrame.new(SPAWN_AT)
					ToastEv:FireClient(player, { text = "🔒 " .. z.def.name .. " 은(는) 힘 " .. Config.fmt(z.def.need) .. " 부터예요" })
				elseif root.Position.Y < -60 then
					root.CFrame = CFrame.new(SPAWN_AT)
				end
			end
		end
	end
end)
