-- 권왕 3.26판: 보스 패턴의 웅장함. 패턴이 시작될 때 보스가 기를 모아 땅이 울리고 (모이는 고리와 빛기둥),
-- 터질 때 겹겹의 충격파 · 빛기둥 · 갈라지는 땅 · 튀는 돌 · 화면 흔들림이 크게 인다. 기존 바닥 경고 표시 위에 더 얹는다
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent:WaitForChild("Fx"))

local BossFx = {}

local folder = Instance.new("Folder")
folder.Name = "KwonBossFx"
folder.Parent = workspace

local opts: any = {}
function BossFx.init(o: any)
	opts = o or {}
end

local function tween(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(inst, TweenInfo.new(math.max(0.01, time), style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
end
local function near(pos: Vector3, d: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude < d
end
local function distTo(pos: Vector3): number
	local cam = workspace.CurrentCamera
	return cam and (cam.CFrame.Position - pos).Magnitude or 1e9
end
local Energy = require(script.Parent:WaitForChild("Energy"))
local function part(size: Vector3, color: Color3, material: Enum.Material?, alpha: number?, shape: string?): BasePart
	local q = Instance.new("Part")
	if shape == "ball" then
		q.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		q.Shape = Enum.PartType.Cylinder
	end
	q.Anchored = true
	q.CanCollide = false
	q.CanQuery = false
	q.CanTouch = false
	q.CastShadow = false
	q.Size = size
	q.Color = color
	q.Material = material or Enum.Material.Neon
	q.Transparency = alpha or 0
	q.Parent = folder
	Energy.apply(q)
	return q
end
local function fadeOut(p: BasePart, time: number, goal: { [string]: any }?)
	local g = goal or {}
	g.Transparency = 1
	tween(p, time, g)
	task.delay(time + 0.05, function()
		p:Destroy()
	end)
end
-- 3.102.1판: 진짜 바닥을 찾는다 (뛰어오른 사람 · 경사 · 섬 위에서 장판이 공중에 뜨지 않게)
local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Exclude
local function ground(at: Vector3): Vector3
	local ex: { Instance } = { folder }
	for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
		if pl.Character then
			table.insert(ex, pl.Character)
		end
	end
	local origin = at + Vector3.new(0, 4, 0)
	for _ = 1, 8 do
		groundRay.FilterDescendantsInstances = ex
		local hit = workspace:Raycast(origin, Vector3.new(0, -70, 0), groundRay)
		if not hit then
			break
		end
		local q = hit.Instance
		local m = q:FindFirstAncestorOfClass("Model")
		if q:IsA("Terrain") then
			return Vector3.new(at.X, hit.Position.Y + 0.05, at.Z)
		elseif m and m:FindFirstChildOfClass("Humanoid") then
			table.insert(ex, m)
		elseif q:IsA("BasePart") and q.CanCollide and q.Transparency < 0.9 and math.max(q.Size.X, q.Size.Z) >= 6 and hit.Normal.Y > 0.6 then
			return Vector3.new(at.X, hit.Position.Y + 0.05, at.Z)
		else
			table.insert(ex, q)
		end
	end
	return Vector3.new(at.X, at.Y - 2.6, at.Z)
end
local function rootOf(m: any): BasePart?
	local r = typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart")
	return (r and r:IsA("BasePart")) and r or nil
end
local function shakeBy(at: Vector3, power: number)
	local d = distTo(at)
	if opts.shake and d < 320 then
		opts.shake(math.min(2.4, power * (1 - d / 360)))
	end
end

local H: { [string]: (any) -> () } = {}
local WHITE = Color3.new(1, 1, 1)

-- 패턴이 시작될 때: 보스 둘레로 큰 고리가 모여들고 빛기둥이 솟아 기를 모은다
function H.bossStart(d: any)
	local r = rootOf(d.m)
	if not r or not near(r.Position, 420) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
	local R = math.clamp(d.radius or 20, 10, 80)
	local t = math.max(0.3, d.time or 1)
	local g = ground(r.Position)
	-- 모여드는 고리 둘 (바깥에서 보스에게로)
	Fx.ring(g, color, R * 2.2, 3, t)
	task.delay(t * 0.25, function()
		Fx.ring(g, Color3.new(1, 1, 1), R * 1.6, 2, t * 0.7)
	end)
	-- 보스 곁에서 솟는 가는 빛기둥 (기가 모일수록 굵어진다)
	local pillar = part(Vector3.new(60, 1, 1), color, Enum.Material.Neon, 0.35, "cyl")
	pillar.CFrame = CFrame.new(g + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(pillar, t, { Size = Vector3.new(80, 4 + R * 0.12, 4 + R * 0.12), Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(t + 0.05, function()
		pillar:Destroy()
	end)
	Fx.flash(r.Position + Vector3.new(0, 4, 0), color, 40, 2, t)
	Fx.breakSound("whoosh", 0.8, 0.55, r.Position)
	-- 땅이 낮게 울린다
	task.delay(t * 0.6, function()
		shakeBy(r.Position, 0.35)
	end)
end

-- 패턴이 터질 때
function H.bossImpact(d: any)
	local at: Vector3 = d.at
	if not near(at, 450) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
	local R = math.clamp(d.radius or 20, 6, 90)
	local g = ground(at)
	local kind = d.pkind or "quake"
	-- 겹겹의 충격파
	Fx.ring(g, Color3.new(1, 1, 1), 3, R * 2.4, 0.55)
	task.delay(0.07, function()
		Fx.ring(g, color, 3, R * 2.0, 0.65)
	end)
	task.delay(0.16, function()
		Fx.ring(g, color, 3, R * 1.4, 0.7)
	end)
	-- 솟는 빛기둥: 터진 자리에서 하늘로
	local col = part(Vector3.new(120, 6, 6), Color3.new(1, 1, 1), Enum.Material.Neon, 0.1, "cyl")
	col.CFrame = CFrame.new(g + Vector3.new(0, 55, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(col, 0.5, { Size = Vector3.new(120, 2, 2) })
	fadeOut(col, 0.55)
	local halo = part(Vector3.new(120, R * 0.5, R * 0.5), color, Enum.Material.Neon, 0.55, "cyl")
	halo.CFrame = col.CFrame
	fadeOut(halo, 0.7, { Size = Vector3.new(120, R * 0.9, R * 0.9) })
	-- 둥근 충격 돔
	local dome = part(Vector3.new(2, 2, 2), color, Enum.Material.Neon, 0.55, "ball")
	dome.Position = g
	fadeOut(dome, 0.55, { Size = Vector3.new(R * 1.7, R * 0.9, R * 1.7) })
	-- 갈라지는 땅: 바깥으로 뻗는 균열
	local n = kind == "rain" and 4 or 10
	for k = 1, n do
		local a = k / n * math.pi * 2 + math.random() * 0.3
		local len = R * (0.6 + math.random() * 0.5)
		local crack = part(Vector3.new(len, 0.15, 1.3), Color3.fromRGB(255, 130, 60):Lerp(color, 0.5), Enum.Material.Neon, 0.2)
		crack.CFrame = CFrame.new(g + Vector3.new(math.cos(a) * len * 0.5, 0.2, math.sin(a) * len * 0.5)) * CFrame.Angles(0, -a, 0)
		task.delay(0.9, function()
			fadeOut(crack, 0.9)
		end)
	end
	Fx.debris(at, math.floor(10 + R * 0.5), R * 0.8)
	Fx.burst("spark", at, color, 16, 2.2)
	-- 3.47판: 그을린 땅 (천천히 식는다) · 하늘로 튀는 불티 고리
	local scorch = part(Vector3.new(0.2, R * 1.7, R * 1.7), Color3.fromRGB(30, 18, 16), Enum.Material.Slate, 0.25, "cyl")
	scorch.CFrame = CFrame.new(g + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local glow = part(Vector3.new(0.22, R * 1.3, R * 1.3), color, Enum.Material.Neon, 0.35, "cyl")
	glow.CFrame = scorch.CFrame * CFrame.new(0.02, 0, 0)
	task.delay(0.4, function()
		fadeOut(glow, 1.4)
		fadeOut(scorch, 2.2)
	end)
	for k = 1, 10 do
		local a = k / 10 * math.pi * 2
		local ember = part(Vector3.new(0.6, 0.6, 0.6), color:Lerp(WHITE, 0.3), Enum.Material.Neon, 0, "ball")
		ember.Position = g + Vector3.new(math.cos(a) * R * 0.3, 1, math.sin(a) * R * 0.3)
		fadeOut(ember, 0.7, { Position = ember.Position + Vector3.new(math.cos(a) * R * 0.5, 10 + math.random() * 8, math.sin(a) * R * 0.5), Size = Vector3.new(0.15, 0.15, 0.15) })
	end
	Fx.flash(at + Vector3.new(0, 4, 0), color, 55, 2.4, 0.4)
	Fx.breakSound("boom", 1, 0.6, at)
	shakeBy(at, 0.7 + R / 35)
end

-- 돌진할 때: 지나간 길에 먼지의 파도
function H.bossDash(d: any)
	local a: Vector3, b: Vector3 = d.from, d.to
	if not near(a, 400) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = dir.Magnitude
	if len < 1 then
		return
	end
	dir = dir.Unit
	for k = 0, math.floor(len / 8) do
		task.delay(k * 0.035, function()
			local p = a + dir * (k * 8)
			Fx.ring(ground(p), Color3.new(1, 1, 1), 2, (d.width or 10) * 1.6, 0.4)
			Fx.debris(p, 4, 6)
		end)
	end
	local streak = part(Vector3.new(len, 1.2, 1.2), color, Enum.Material.Neon, 0.3, "cyl")
	streak.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 2, 0), b + Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.rad(90), 0)
	streak.Size = Vector3.new(len, d.width or 10, d.width or 10)
	streak.Transparency = 0.7
	fadeOut(streak, 0.45)
	Fx.breakSound("whoosh", 1, 0.5, a)
	shakeBy(a, 0.9)
end

------------------------------------------------------------------------
-- 3.47판 보스 전용 경고 표시: 테두리 (빛 조각을 이어 또렷한 고리) · 가운데서 차오르는 바닥 · 도는 문양 · 터지기 직전 하얗게 번쩍
------------------------------------------------------------------------
local function flatDisc(at: Vector3, r: number, color: Color3, alpha: number, lift: number): BasePart
	local d = part(Vector3.new(0.2, r * 2, r * 2), color, Enum.Material.Neon, alpha, "cyl")
	d.CFrame = CFrame.new(at + Vector3.new(0, lift, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return d
end
local function rimRing(g: Vector3, r: number, color: Color3, lift: number): { BasePart }
	local n = math.clamp(math.floor(r * 1.4), 14, 48)
	local out = {}
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = g + Vector3.new(math.cos(a) * r, lift, math.sin(a) * r)
		local seg = part(Vector3.new(2 * math.pi * r / n + 0.15, 0.25, math.clamp(r * 0.06, 0.35, 1.2)), color, Enum.Material.Neon, 0.15, nil)
		seg.CFrame = CFrame.lookAt(p, Vector3.new(g.X, p.Y, g.Z))
		table.insert(out, seg)
	end
	return out
end
local function finish(list: { BasePart }, time: number)
	task.delay(time, function()
		for _, p in ipairs(list) do
			if p.Parent then
				p.Color = WHITE
				fadeOut(p, 0.18)
			end
		end
	end)
end
H.bossTele = function(d)
	local at, r, time = d.at, math.max(1, d.radius or 6), math.max(0.15, d.time or 1)
	if not near(at, 320) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
	local g = ground(at)
	local all: { BasePart } = {}
	local base = flatDisc(g, r, color, 0.86, 0.12)
	table.insert(all, base)
	for _, sgm in ipairs(rimRing(g, r, color, 0.2)) do
		table.insert(all, sgm)
	end
	local fill = flatDisc(g, 0.4, color, 0.55, 0.16)
	tween(fill, time, { Size = Vector3.new(0.2, r * 2, r * 2) }, Enum.EasingStyle.Linear)
	table.insert(all, fill)
	-- 도는 문양 (큰 원만): 안쪽 고리 위로 마름모 여섯이 천천히 돈다
	if r >= 7 then
		local tiles = {}
		for k = 1, 6 do
			local t = part(Vector3.new(r * 0.12, 0.22, r * 0.12), color:Lerp(WHITE, 0.35), Enum.Material.Neon, 0.25, nil)
			table.insert(tiles, t)
			table.insert(all, t)
		end
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > time or not tiles[1].Parent then
				conn:Disconnect()
				return
			end
			for k, tl in ipairs(tiles) do
				local a = k / 6 * math.pi * 2 + t * 1.6
				tl.CFrame = CFrame.new(g + Vector3.new(math.cos(a) * r * 0.72, 0.24, math.sin(a) * r * 0.72)) * CFrame.Angles(0, -a + math.rad(45), 0)
			end
		end)
	end
	-- 큰 원: 한가운데 희미한 경고 빛기둥
	if r >= 14 then
		local col = part(Vector3.new(30, r * 0.25, r * 0.25), color, Enum.Material.Neon, 0.88, "cyl")
		col.CFrame = CFrame.new(g + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(col, time, { Transparency = 0.7 })
		table.insert(all, col)
	end
	finish(all, time)
end
H.bossLineTele = function(d)
	local from, to, w, time = d.from, d.to, d.width or 8, math.max(0.15, d.time or 1)
	if not near(from, 320) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
	local a, b = ground(from), ground(to)
	local len = (b - a).Magnitude
	if len < 0.5 then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.15, 0), b + Vector3.new(0, 0.15, 0))
	local all: { BasePart } = {}
	local base = part(Vector3.new(w, 0.2, len), color, Enum.Material.Neon, 0.86, nil)
	base.CFrame = cf
	table.insert(all, base)
	for sx = -1, 1, 2 do
		local edge = part(Vector3.new(math.clamp(w * 0.08, 0.3, 1), 0.25, len), color, Enum.Material.Neon, 0.1, nil)
		edge.CFrame = cf * CFrame.new(sx * w / 2, 0.05, 0)
		table.insert(all, edge)
	end
	local fill = part(Vector3.new(w, 0.22, 0.3), color, Enum.Material.Neon, 0.55, nil)
	fill.CFrame = cf * CFrame.new(0, 0.03, len / 2)
	tween(fill, time, { Size = Vector3.new(w, 0.22, len), CFrame = cf * CFrame.new(0, 0.03, 0) }, Enum.EasingStyle.Linear)
	table.insert(all, fill)
	-- 쏠리는 화살표 (갈 쪽으로 흐른다)
	local n = math.clamp(math.floor(len / 10), 1, 6)
	for k = 0, n - 1 do
		local chev = part(Vector3.new(w * 0.5, 0.24, w * 0.18), color:Lerp(WHITE, 0.4), Enum.Material.Neon, 0.35, nil)
		local z0 = len / 2 - (k / n) * len
		chev.CFrame = cf * CFrame.new(0, 0.06, z0)
		tween(chev, time, { CFrame = cf * CFrame.new(0, 0.06, z0 - len / n) }, Enum.EasingStyle.Linear)
		table.insert(all, chev)
	end
	finish(all, time)
end
H.bossDonut = function(d)
	local at, r0, r1, time = d.at, d.inner or 6, d.outer or 20, math.max(0.15, d.time or 1)
	if not near(at, 320) then
		return
	end
	local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
	local g = ground(at)
	local all: { BasePart } = {}
	table.insert(all, flatDisc(g, r1, color, 0.8, 0.12))
	local safe = flatDisc(g, r0, Color3.fromRGB(110, 255, 150), 0.6, 0.18)
	table.insert(all, safe)
	for _, sgm in ipairs(rimRing(g, r1, color, 0.2)) do
		table.insert(all, sgm)
	end
	for _, sgm in ipairs(rimRing(g, r0, Color3.fromRGB(150, 255, 180), 0.22)) do
		table.insert(all, sgm)
	end
	local fill = flatDisc(g, r1, color, 0.95, 0.15)
	tween(fill, time, { Transparency = 0.6 }, Enum.EasingStyle.Linear)
	table.insert(all, fill)
	if r0 >= 5 then
		Fx.text(g + Vector3.new(0, 4, 0), "안으로!", Color3.fromRGB(150, 255, 170), 28, time)
	end
	finish(all, time)
end

-- 3.45판 피난처 (safezone): 초록 원이 숨 쉬듯 빛나고 '여기로!'
H.safeMark = function(d)
	local g = ground(d.at)
	local r, time = d.radius or 8, d.time or 1.5
	local disc = part(Vector3.new(0.3, r * 2, r * 2), Color3.fromRGB(110, 255, 150), Enum.Material.Neon, 0.55, "cyl")
	disc.CFrame = CFrame.new(g + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local col = part(Vector3.new(14, r * 0.5, r * 0.5), Color3.fromRGB(150, 255, 180), Enum.Material.Neon, 0.75, "cyl")
	col.CFrame = CFrame.new(g + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(disc, time, { Transparency = 0.3 })
	task.delay(time, function()
		fadeOut(disc, 0.3)
		fadeOut(col, 0.3)
	end)
	Fx.text(g + Vector3.new(0, 5, 0), "여기로!", Color3.fromRGB(150, 255, 170), 30, time)
end
-- 3.45판 빛줄기 (cross · beam): 땅에서 솟는 얇은 빛의 벽이 줄을 따라 번쩍인다
H.bossBeam = function(d)
	local a, b = ground(d.from), ground(d.to)
	local len = (b - a).Magnitude
	if len < 0.5 or not near(a, 260) then
		return
	end
	local w = d.width or 7
	local color = d.color or Color3.fromRGB(255, 60, 40)
	local wall = part(Vector3.new(w * 0.5, 7, len), color, Enum.Material.Neon, 0.25, nil)
	wall.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 3.5, 0), b + Vector3.new(0, 3.5, 0))
	local core = part(Vector3.new(w * 0.15, 9, len), Color3.new(1, 1, 1), Enum.Material.Neon, 0.1, nil)
	core.CFrame = wall.CFrame
	fadeOut(wall, 0.35, { Size = Vector3.new(0.2, 12, len) })
	fadeOut(core, 0.25, { Size = Vector3.new(0.1, 14, len) })
	Fx.ring(a + Vector3.new(0, 0.3, 0), color, 2, w * 2, 0.3)
end

-- 3.46판 회전 칼날 (orbit): 보스 둘레를 빛의 칼날이 돈다
H.bossOrbit = function(d)
	local m = d.m
	local r0 = rootOf(m)
	if not r0 or not near(r0.Position, 260) then
		return
	end
	local color = d.color or Color3.fromRGB(255, 60, 40)
	local blades = {}
	for _ = 1, d.n or 3 do
		local b = part(Vector3.new(0.6, 2.2, d.size or 4), color, Enum.Material.Neon, 0.1, nil)
		local core = part(Vector3.new(0.3, 2.6, (d.size or 4) * 0.6), Color3.new(1, 1, 1), Enum.Material.Neon, 0, nil)
		table.insert(blades, { b, core })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local r = rootOf(m)
		if t > (d.dur or 3) or not r then
			conn:Disconnect()
			for _, bl in ipairs(blades) do
				fadeOut(bl[1], 0.2)
				fadeOut(bl[2], 0.2)
			end
			return
		end
		local c = ground(r.Position) + Vector3.new(0, 1.4, 0)
		for i, bl in ipairs(blades) do
			local a = (d.a0 or 0) + (d.speed or 2) * t + (i - 1) / #blades * math.pi * 2
			local p = c + Vector3.new(math.cos(a), 0, math.sin(a)) * (d.radius or 12)
			local cf = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, 0, t * 12)
			bl[1].CFrame = cf
			bl[2].CFrame = cf
		end
	end)
end

------------------------------------------------------------------------
-- 3.102판 보스 패턴 고급스럽게: 형광 덩어리 대신 "의식의 원"
--   경고: 어둡게 가라앉는 바닥 (위험한 땅) · 가늘고 또렷한 이중 테두리 · 눈금 · 천천히 도는 안쪽 문양 고리 · 끝나기 직전 테두리가 조여들며 하얗게
--   터짐: 짧고 흰 섬광 → 얇은 충격파 두 겹 → 굴러가는 연기 · 불티 · 식어 가는 금 · 그을린 자리 (큰 빛기둥 · 형광 돔은 뺐다)
------------------------------------------------------------------------
do
	local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local GOLD = Color3.fromRGB(255, 226, 170)
	local function emit(at: Vector3, tex: string, c1: Color3, c2: Color3, n: number, s0: number, s1: number, speed: number, life: number, light: number, accel: Vector3, spread: number?)
		local h = part(Vector3.new(0.1, 0.1, 0.1), WHITE, Enum.Material.SmoothPlastic, 1)
		h.Position = at
		local e = Instance.new("ParticleEmitter")
		e.Texture = tex
		e.Color = ColorSequence.new(c1, c2)
		e.LightEmission = light
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s0), NumberSequenceKeypoint.new(1, s1) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(life * 0.6, life)
		e.Rate = 0
		e.Speed = NumberRange.new(speed * 0.4, speed)
		e.SpreadAngle = Vector2.new(spread or 180, spread or 180)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-40, 40)
		e.Acceleration = accel
		e.Drag = 2.2
		e.Parent = h
		e:Emit(n)
		task.delay(life + 0.2, function()
			h:Destroy()
		end)
	end
	local function lightAt(at: Vector3, color: Color3, range: number, bright: number, time: number)
		local h = part(Vector3.new(0.1, 0.1, 0.1), WHITE, Enum.Material.SmoothPlastic, 1)
		h.Position = at
		local L = Instance.new("PointLight")
		L.Color = color
		L.Range = math.min(60, range)
		L.Brightness = bright
		L.Parent = h
		tween(L, time, { Brightness = 0 })
		task.delay(time + 0.05, function()
			h:Destroy()
		end)
	end
	local function shadowDisc(g: Vector3, r: number, color: Color3, lift: number): BasePart
		local d = part(Vector3.new(0.18, r * 2, r * 2), color:Lerp(Color3.new(0, 0, 0), 0.72), Enum.Material.SmoothPlastic, 1, "cyl")
		d.CFrame = CFrame.new(g + Vector3.new(0, lift, 0)) * CFrame.Angles(0, 0, math.rad(90))
		return d
	end
	-- 가는 고리 (조각을 잇는다): 두께 w
	local function thinRing(g: Vector3, r: number, color: Color3, lift: number, w: number, alpha: number): { BasePart }
		local n = math.clamp(math.floor(r * 1.6), 16, 64)
		local out = {}
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2
			local p = g + Vector3.new(math.cos(a) * r, lift, math.sin(a) * r)
			local seg = part(Vector3.new(2 * math.pi * r / n + 0.08, 0.12, w), color, Enum.Material.Neon, alpha, nil)
			seg.CFrame = CFrame.lookAt(p, Vector3.new(g.X, p.Y, g.Z))
			table.insert(out, seg)
		end
		return out
	end
	local function add(all: { BasePart }, list: { BasePart })
		for _, q in ipairs(list) do
			table.insert(all, q)
		end
	end
	-- 끝: 테두리가 조금 조여들며 하얗게 번쩍하고 사라진다
	local function close(all: { BasePart }, rims: { BasePart }, g: Vector3, time: number)
		task.delay(math.max(0, time - 0.12), function()
			for _, q in ipairs(rims) do
				if q.Parent then
					q.Color = WHITE
					local p = q.Position
					local toC = Vector3.new(g.X - p.X, 0, g.Z - p.Z)
					tween(q, 0.12, { Position = p + toC * 0.06 })
				end
			end
		end)
		task.delay(time, function()
			for _, q in ipairs(all) do
				if q.Parent then
					fadeOut(q, 0.2)
				end
			end
		end)
	end
	-- 도는 문양 고리: 짧은 호 여섯이 천천히 돈다 (+ 눈금)
	local function runeRing(all: { BasePart }, g: Vector3, r: number, color: Color3, time: number, dir: number)
		local arcs = {}
		local n = 6
		for k = 1, n do
			local q = part(Vector3.new(r * 0.42, 0.1, math.clamp(r * 0.025, 0.2, 0.6)), color:Lerp(GOLD, 0.35), Enum.Material.Neon, 0.35, nil)
			table.insert(arcs, q)
			table.insert(all, q)
		end
		local ticks = {}
		local nt = r >= 14 and 24 or 12
		for k = 1, nt do
			local q = part(Vector3.new(0.18, 0.1, math.clamp(r * 0.07, 0.6, 2.6)), color:Lerp(GOLD, 0.2), Enum.Material.Neon, 0.3, nil)
			table.insert(ticks, q)
			table.insert(all, q)
		end
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > time or not arcs[1].Parent then
				conn:Disconnect()
				return
			end
			for k, q in ipairs(arcs) do
				local a = k / n * math.pi * 2 + t * 0.7 * dir
				local p = g + Vector3.new(math.cos(a) * r * 0.62, 0.2, math.sin(a) * r * 0.62)
				q.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0)
			end
			for k, q in ipairs(ticks) do
				local a = k / nt * math.pi * 2 - t * 0.25 * dir
				local p = g + Vector3.new(math.cos(a) * r * 0.9, 0.2, math.sin(a) * r * 0.9)
				q.CFrame = CFrame.lookAt(p, Vector3.new(g.X, p.Y, g.Z))
			end
		end)
	end
	H.bossTele = function(d)
		local at, r, time = d.at, math.max(1, d.radius or 6), math.max(0.15, d.time or 1)
		if not near(at, 320) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
		local g = ground(at)
		local all: { BasePart } = {}
		local shade = shadowDisc(g, r, color, 0.1)
		tween(shade, math.min(0.3, time), { Transparency = 0.5 })
		table.insert(all, shade)
		-- 가운데서 차오르는 엷은 빛 (다 차면 떨어진다)
		local fill = part(Vector3.new(0.14, 0.6, 0.6), color, Enum.Material.Neon, 0.78, "cyl")
		fill.CFrame = CFrame.new(g + Vector3.new(0, 0.14, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(fill, time, { Size = Vector3.new(0.14, r * 2, r * 2), Transparency = 0.6 }, Enum.EasingStyle.Linear)
		table.insert(all, fill)
		local rims = thinRing(g, r, color:Lerp(WHITE, 0.25), 0.22, math.clamp(r * 0.03, 0.22, 0.7), 0)
		add(all, rims)
		add(all, thinRing(g, r + math.clamp(r * 0.06, 0.5, 2), color, 0.2, 0.15, 0.45))
		if r >= 7 then
			runeRing(all, g, r, color, time, (math.floor(at.X) % 2 == 0) and 1 or -1)
		end
		close(all, rims, g, time)
	end
	H.bossLineTele = function(d)
		local from, to, w, time = d.from, d.to, d.width or 8, math.max(0.15, d.time or 1)
		if not near(from, 320) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
		local a, b = ground(from), ground(to)
		local len = (b - a).Magnitude
		if len < 0.5 then
			return
		end
		local cf = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.12, 0), b + Vector3.new(0, 0.12, 0))
		local all: { BasePart } = {}
		local shade = part(Vector3.new(w, 0.16, len), color:Lerp(Color3.new(0, 0, 0), 0.72), Enum.Material.SmoothPlastic, 1, nil)
		shade.CFrame = cf
		tween(shade, math.min(0.3, time), { Transparency = 0.5 })
		table.insert(all, shade)
		local rims = {}
		for sx = -1, 1, 2 do
			local edge = part(Vector3.new(math.clamp(w * 0.04, 0.2, 0.6), 0.14, len), color:Lerp(WHITE, 0.25), Enum.Material.Neon, 0, nil)
			edge.CFrame = cf * CFrame.new(sx * w / 2, 0.06, 0)
			table.insert(all, edge)
			table.insert(rims, edge)
		end
		-- 끝 선 (가로)
		local cap = part(Vector3.new(w, 0.14, 0.25), color:Lerp(WHITE, 0.25), Enum.Material.Neon, 0, nil)
		cap.CFrame = cf * CFrame.new(0, 0.06, -len / 2)
		table.insert(all, cap)
		table.insert(rims, cap)
		local fill = part(Vector3.new(w * 0.9, 0.15, 0.3), color, Enum.Material.Neon, 0.78, nil)
		fill.CFrame = cf * CFrame.new(0, 0.04, len / 2)
		tween(fill, time, { Size = Vector3.new(w * 0.9, 0.15, len), CFrame = cf * CFrame.new(0, 0.04, 0), Transparency = 0.6 }, Enum.EasingStyle.Linear)
		table.insert(all, fill)
		-- 가는 V 표식이 갈 쪽으로 흐른다
		local n = math.clamp(math.floor(len / 9), 1, 8)
		for k = 0, n - 1 do
			local z0 = len / 2 - (k / n) * len
			for sx = -1, 1, 2 do
				local arm = part(Vector3.new(0.22, 0.14, w * 0.34), GOLD, Enum.Material.Neon, 0.25, nil)
				local base = cf * CFrame.new(sx * w * 0.12, 0.08, z0) * CFrame.Angles(0, sx * math.rad(-40), 0)
				arm.CFrame = base
				tween(arm, time, { CFrame = base * CFrame.new(0, 0, 0) + (cf.LookVector * (len / n)) }, Enum.EasingStyle.Linear)
				table.insert(all, arm)
			end
		end
		close(all, rims, (a + b) / 2, time)
	end
	H.bossDonut = function(d)
		local at, r0, r1, time = d.at, d.inner or 6, d.outer or 20, math.max(0.15, d.time or 1)
		if not near(at, 320) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 60, 40)
		local g = ground(at)
		local all: { BasePart } = {}
		-- 고리 모양 그늘: 바깥 원을 어둡게, 안쪽 안전한 원은 맑게 (흰 가는 테두리)
		local shade = shadowDisc(g, r1, color, 0.1)
		tween(shade, math.min(0.3, time), { Transparency = 0.5 })
		table.insert(all, shade)
		local safe = part(Vector3.new(0.2, r0 * 2, r0 * 2), Color3.fromRGB(30, 34, 32), Enum.Material.SmoothPlastic, 0.4, "cyl")
		safe.CFrame = CFrame.new(g + Vector3.new(0, 0.13, 0)) * CFrame.Angles(0, 0, math.rad(90))
		table.insert(all, safe)
		local rims = thinRing(g, r1, color:Lerp(WHITE, 0.25), 0.22, math.clamp(r1 * 0.025, 0.25, 0.7), 0)
		add(all, rims)
		add(all, thinRing(g, r0, Color3.fromRGB(200, 255, 220), 0.24, 0.3, 0.1))
		local fill = part(Vector3.new(0.14, r1 * 2, r1 * 2), color, Enum.Material.Neon, 0.95, "cyl")
		fill.CFrame = CFrame.new(g + Vector3.new(0, 0.11, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(fill, time, { Transparency = 0.72 }, Enum.EasingStyle.Linear)
		table.insert(all, fill)
		if r0 < r1 * 0.55 then
			runeRing(all, g, r1, color, time, 1)
		end
		if r0 >= 5 then
			Fx.text(g + Vector3.new(0, 4, 0), "안으로!", Color3.fromRGB(190, 255, 210), 26, time)
		end
		close(all, rims, g, time)
	end
	-- 기를 모은다: 둘레의 빛 알갱이가 보스에게 빨려 들고, 발밑에 가는 고리가 조여든다. 빛이 서서히 밝아진다
	H.bossStart = function(d)
		local r = rootOf(d.m)
		if not r or not near(r.Position, 420) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
		local R = math.clamp(d.radius or 20, 10, 80)
		local t = math.max(0.3, d.time or 1)
		local g = ground(r.Position)
		Fx.ring(g + Vector3.new(0, 0.3, 0), color:Lerp(WHITE, 0.3), R * 1.8, 4, t)
		for k = 1, 18 do
			local a = k / 18 * math.pi * 2
			local from = g + Vector3.new(math.cos(a) * R * 0.9, 1 + (k % 3) * 2.5, math.sin(a) * R * 0.9)
			local mote = part(Vector3.new(0.5, 0.5, 2.2), k % 3 == 0 and GOLD or color, Enum.Material.Neon, 0.1, nil)
			mote.CFrame = CFrame.lookAt(from, r.Position)
			local delay = (k % 6) / 6 * t * 0.5
			task.delay(delay, function()
				if mote.Parent then
					tween(mote, t * 0.5, { CFrame = CFrame.lookAt(r.Position + Vector3.new(0, 2, 0), r.Position + Vector3.new(0, 2, 0) + (r.Position - from).Unit), Size = Vector3.new(0.15, 0.15, 3.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					task.delay(t * 0.5, function()
						if mote.Parent then
							mote:Destroy()
						end
					end)
				end
			end)
		end
		emit(g + Vector3.new(0, 1, 0), TEX_SMOKE, color:Lerp(Color3.new(0, 0, 0), 0.6), Color3.fromRGB(20, 16, 18), 10, R * 0.08, R * 0.16, 3, t, 0, Vector3.new(0, 2, 0))
		local h = part(Vector3.new(0.1, 0.1, 0.1), WHITE, Enum.Material.SmoothPlastic, 1)
		h.Position = r.Position
		local L = Instance.new("PointLight")
		L.Color = color
		L.Range = 0
		L.Brightness = 3
		L.Parent = h
		tween(L, t, { Range = math.min(60, R * 1.4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(t + 0.1, function()
			h:Destroy()
		end)
		Fx.breakSound("whoosh", 0.7, 0.5, r.Position)
		task.delay(t * 0.6, function()
			shakeBy(r.Position, 0.3)
		end)
	end
	-- 터짐
	H.bossImpact = function(d)
		local at: Vector3 = d.at
		if not near(at, 450) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
		local R = math.clamp(d.radius or 20, 6, 90)
		local g = ground(at)
		local kind = d.pkind or "quake"
		-- 짧은 흰 섬광 (반구)
		local flashB = part(Vector3.new(R * 0.6, R * 0.6, R * 0.6), WHITE, Enum.Material.Neon, 0.2, "ball")
		flashB.Position = g
		fadeOut(flashB, 0.12, { Size = Vector3.new(R * 1.3, R * 0.5, R * 1.3) })
		lightAt(g + Vector3.new(0, 4, 0), color:Lerp(WHITE, 0.4), R * 2, 6, 0.5)
		-- 얇은 충격파 두 겹 (흰 → 빛깔)
		Fx.ring(g + Vector3.new(0, 0.3, 0), WHITE, 2, R * 2.3, 0.4)
		task.delay(0.06, function()
			Fx.ring(g + Vector3.new(0, 0.5, 0), color, 2, R * 2.0, 0.6)
		end)
		-- 굴러가는 연기 (낮게 깔려 사방으로) · 위로 솟는 짙은 연기
		emit(g + Vector3.new(0, 1, 0), TEX_SMOKE, Color3.fromRGB(70, 60, 58), Color3.fromRGB(25, 20, 20), math.floor(14 + R * 0.4), R * 0.1, R * 0.28, R * 0.7, 1.4, 0, Vector3.new(0, 0.5, 0), 80)
		emit(g + Vector3.new(0, 2, 0), TEX_SMOKE, color:Lerp(Color3.new(0, 0, 0), 0.5), Color3.fromRGB(20, 16, 16), math.floor(6 + R * 0.15), R * 0.12, R * 0.3, 6, 2, 0, Vector3.new(0, 5, 0), 30)
		-- 불티: 빛깔 → 금빛, 천천히 떠올라 사라진다
		emit(g + Vector3.new(0, 1.5, 0), TEX_SPARK, color:Lerp(WHITE, 0.3), GOLD, math.floor(16 + R * 0.6), 0.5, 0.05, R * 0.6, 1.6, 1, Vector3.new(0, 4, 0))
		-- 갈라지는 땅: 가는 금이 빛나다 식는다 (빛깔 → 검붉음)
		local n = kind == "rain" and 4 or 9
		for k = 1, n do
			local a = k / n * math.pi * 2 + math.random() * 0.3
			local len = R * (0.5 + math.random() * 0.5)
			local crack = part(Vector3.new(len, 0.12, math.clamp(R * 0.03, 0.25, 0.8)), color:Lerp(WHITE, 0.2), Enum.Material.Neon, 0.05)
			crack.CFrame = CFrame.new(g + Vector3.new(math.cos(a) * len * 0.5, 0.18, math.sin(a) * len * 0.5)) * CFrame.Angles(0, -a, 0)
			tween(crack, 1.2, { Color = Color3.fromRGB(90, 24, 18) })
			task.delay(1.2, function()
				fadeOut(crack, 1)
			end)
		end
		Fx.debris(at, math.floor(8 + R * 0.35), R * 0.7)
		-- 그을린 자리
		local scorch = part(Vector3.new(0.16, R * 1.5, R * 1.5), Color3.fromRGB(24, 18, 18), Enum.Material.SmoothPlastic, 0.3, "cyl")
		scorch.CFrame = CFrame.new(g + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		task.delay(0.6, function()
			fadeOut(scorch, 2.4)
		end)
		Fx.breakSound("boom", 1, 0.6, at)
		shakeBy(at, 0.6 + R / 40)
	end
	-- 돌진: 지나간 길에 낮게 깔리는 연기와 가는 흰 궤적
	H.bossDash = function(d)
		local a: Vector3, b: Vector3 = d.from, d.to
		if not near(a, 400) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
		local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local len = dir.Magnitude
		if len < 1 then
			return
		end
		dir = dir.Unit
		local w = d.width or 10
		for k = 0, math.floor(len / 8) do
			task.delay(k * 0.03, function()
				local p = ground(a + dir * (k * 8))
				emit(p + Vector3.new(0, 1, 0), TEX_SMOKE, Color3.fromRGB(90, 80, 76), Color3.fromRGB(30, 26, 26), 5, w * 0.15, w * 0.35, w * 0.6, 1, 0, Vector3.new(0, 1, 0), 70)
			end)
		end
		for sx = -1, 1, 2 do
			local line = part(Vector3.new(0.25, 0.25, len), WHITE, Enum.Material.Neon, 0, nil)
			line.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 2, 0), b + Vector3.new(0, 2, 0)) * CFrame.new(sx * w * 0.35, 0, 0)
			fadeOut(line, 0.35, { Size = Vector3.new(0.05, 0.05, len) })
		end
		local core = part(Vector3.new(w * 0.5, w * 0.5, len), color, Enum.Material.Neon, 0.75, "cyl")
		core.CFrame = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 2.5, 0), b + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, math.rad(90), 0)
		core.Size = Vector3.new(len, w * 0.5, w * 0.5)
		fadeOut(core, 0.3, { Size = Vector3.new(len, 0.2, 0.2) })
		Fx.breakSound("whoosh", 1, 0.5, a)
		shakeBy(a, 0.8)
	end
	-- 빛줄기: 땅에서 솟는 얇은 칼날 벽 (흰 심 · 빛깔 테) + 양옆으로 갈라지는 연기
	H.bossBeam = function(d)
		local a, b = ground(d.from), ground(d.to)
		local len = (b - a).Magnitude
		if len < 0.5 or not near(a, 260) then
			return
		end
		local w = d.width or 7
		local color = d.color or Color3.fromRGB(255, 60, 40)
		local cf = CFrame.lookAt((a + b) / 2 + Vector3.new(0, 4, 0), b + Vector3.new(0, 4, 0))
		local wall = part(Vector3.new(w * 0.3, 8, len), color, Enum.Material.Neon, 0.45, nil)
		wall.CFrame = cf
		local core = part(Vector3.new(0.3, 10, len), WHITE, Enum.Material.Neon, 0, nil)
		core.CFrame = cf
		fadeOut(wall, 0.3, { Size = Vector3.new(0.1, 14, len) })
		fadeOut(core, 0.2, { Size = Vector3.new(0.05, 16, len) })
		for k = 0, math.floor(len / 10) do
			emit(a + (b - a).Unit * (k * 10) + Vector3.new(0, 1, 0), TEX_SMOKE, Color3.fromRGB(80, 70, 70), Color3.fromRGB(26, 22, 22), 3, w * 0.2, w * 0.4, w * 0.8, 0.9, 0, Vector3.new(0, 1.5, 0), 60)
		end
		lightAt((a + b) / 2 + Vector3.new(0, 4, 0), color, len * 0.6, 4, 0.35)
	end
	--------------------------------------------------------------------
	-- 3.102.1판 더 화려하게: 위 연출 위에 한 겹씩 더 얹는다
	--   경고: 테두리에서 빛 알갱이가 피어오른다 · 터짐: 솟는 돌가시 고리 · 가는 빛기둥 · 불꽃 분수 · 금빛 두 번째 파동 · 빛 껍질
	--------------------------------------------------------------------
	local function motes(g: Vector3, r: number, color: Color3, time: number)
		local n = math.clamp(math.floor(time / 0.06), 4, 36)
		for k = 1, n do
			task.delay((k - 1) / n * time, function()
				local a = math.random() * math.pi * 2
				local rr = r * (0.75 + math.random() * 0.25)
				local p = g + Vector3.new(math.cos(a) * rr, 0.3, math.sin(a) * rr)
				local m = part(Vector3.new(0.45, 0.45, 0.45), (k % 3 == 0) and GOLD or color:Lerp(WHITE, 0.3), Enum.Material.Neon, 0.1)
				m.CFrame = CFrame.new(p) * CFrame.Angles(math.random() * 3, math.random() * 3, 0)
				fadeOut(m, 0.7 + math.random() * 0.4, { Position = p + Vector3.new(0, 4 + math.random() * 5, 0), Size = Vector3.new(0.1, 0.1, 0.1) })
			end)
		end
	end
	local function spikes(g: Vector3, R: number, color: Color3)
		local n = math.clamp(math.floor(R / 2.2), 8, 26)
		for k = 1, n do
			local a = k / n * math.pi * 2 + math.random() * 0.2
			local rr = R * (0.55 + math.random() * 0.4)
			local w = math.clamp(R * 0.08, 1.4, 5) * (0.7 + math.random() * 0.6)
			local h = w * (2.2 + math.random() * 1.4)
			local p = g + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			local cf = CFrame.lookAt(p, p + out) * CFrame.Angles(math.rad(-(18 + math.random() * 22)), 0, 0)
			local rock = part(Vector3.new(w, h, w), Color3.fromRGB(46, 38, 42), Enum.Material.Slate, 0)
			rock.CFrame = cf * CFrame.new(0, -h * 0.6, 0)
			local tip = part(Vector3.new(w * 0.5, h * 0.25, w * 0.5), color:Lerp(WHITE, 0.2), Enum.Material.Neon, 0.1)
			tip.CFrame = cf * CFrame.new(0, -h * 0.6 + h * 0.4, 0)
			local delay = (rr / R) * 0.12
			task.delay(delay, function()
				tween(rock, 0.14, { CFrame = cf * CFrame.new(0, h * 0.2, 0) }, Enum.EasingStyle.Back)
				tween(tip, 0.14, { CFrame = cf * CFrame.new(0, h * 0.6, 0) }, Enum.EasingStyle.Back)
				tween(tip, 1.1, { Color = Color3.fromRGB(80, 22, 18) })
			end)
			task.delay(delay + 1.3 + math.random() * 0.4, function()
				if rock.Parent then
					tween(rock, 0.5, { CFrame = cf * CFrame.new(0, -h, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					fadeOut(tip, 0.3)
					task.delay(0.55, function()
						rock:Destroy()
					end)
				end
			end)
		end
	end
	local function pillar(g: Vector3, R: number, color: Color3)
		local h = math.clamp(R * 2.6, 30, 160)
		local w = math.clamp(R * 0.14, 1.2, 7)
		local col = part(Vector3.new(h, w, w), color, Enum.Material.Neon, 0.15, "cyl")
		col.CFrame = CFrame.new(g + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		fadeOut(col, 0.45, { Size = Vector3.new(h * 1.1, 0.2, 0.2) })
		local core = part(Vector3.new(h, w * 0.35, w * 0.35), WHITE, Enum.Material.Neon, 0, "cyl")
		core.CFrame = col.CFrame
		fadeOut(core, 0.3, { Size = Vector3.new(h * 1.15, 0.05, 0.05) })
	end
	local function shell(g: Vector3, R: number, color: Color3)
		local b = part(Vector3.new(R * 0.4, R * 0.4, R * 0.4), color:Lerp(WHITE, 0.4), Enum.Material.ForceField, 0.1, "ball")
		b.Position = g
		fadeOut(b, 0.5, { Size = Vector3.new(R * 2.2, R * 1.2, R * 2.2) })
	end

	local baseTele = H.bossTele
	H.bossTele = function(d)
		baseTele(d)
		local r = math.max(1, d.radius or 6)
		if r >= 5 and near(d.at, 260) then
			motes(ground(d.at), r, d.color or Color3.fromRGB(255, 60, 40), math.max(0.15, d.time or 1))
		end
	end
	local baseDonut = H.bossDonut
	H.bossDonut = function(d)
		baseDonut(d)
		if near(d.at, 260) then
			motes(ground(d.at), d.outer or 20, d.color or Color3.fromRGB(255, 60, 40), math.max(0.15, d.time or 1))
		end
	end
	local baseImpact = H.bossImpact
	H.bossImpact = function(d)
		baseImpact(d)
		local at: Vector3 = d.at
		if not near(at, 320) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
		local R = math.clamp(d.radius or 20, 6, 90)
		local g = ground(at)
		local kind = d.pkind or "quake"
		if kind == "rain" then
			-- 위에서 꽂히는 한 줄기
			local h = 70
			local streak = part(Vector3.new(h, 1.2, 1.2), color:Lerp(WHITE, 0.4), Enum.Material.Neon, 0, "cyl")
			streak.CFrame = CFrame.new(g + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			fadeOut(streak, 0.25, { Size = Vector3.new(h, 0.1, 0.1) })
			shell(g, R, color)
			emit(g + Vector3.new(0, 1, 0), TEX_SPARK, WHITE, color, math.floor(10 + R), 0.4, 0.05, R * 1.4, 0.8, 1, Vector3.new(0, -30, 0), 40)
			return
		end
		pillar(g, R, color)
		shell(g, R, color)
		spikes(g, R, color)
		emit(g + Vector3.new(0, 1, 0), TEX_SPARK, WHITE, color:Lerp(GOLD, 0.5), math.floor(20 + R), 0.6, 0.05, R * 1.6, 1.4, 1, Vector3.new(0, -35, 0), 30)
		task.delay(0.18, function()
			Fx.ring(g + Vector3.new(0, 0.6, 0), GOLD, R * 0.5, R * 2.6, 0.7)
		end)
	end
	local baseStart = H.bossStart
	H.bossStart = function(d)
		baseStart(d)
		local r = rootOf(d.m)
		if not r or not near(r.Position, 320) then
			return
		end
		local color: Color3 = d.color or Color3.fromRGB(255, 70, 50)
		local R = math.clamp(d.radius or 20, 10, 80)
		local t = math.max(0.3, d.time or 1)
		local g = ground(r.Position)
		for k = 0, 2 do
			task.delay(k * t / 3, function()
				Fx.ring(g + Vector3.new(0, 0.4 + k * 0.1, 0), k == 1 and GOLD or color, R * 1.4, R * 0.2, t / 2)
			end)
		end
		emit(r.Position, TEX_SPARK, color:Lerp(WHITE, 0.3), GOLD, 24, 0.5, 0.05, 6, t, 1, Vector3.new(0, 10, 0), 180)
		task.delay(t, function()
			pillar(g, R * 0.6, color)
		end)
	end
	local baseBeam = H.bossBeam
	H.bossBeam = function(d)
		baseBeam(d)
		local a, b = ground(d.from), ground(d.to)
		local len = (b - a).Magnitude
		if len < 0.5 or not near(a, 260) then
			return
		end
		local color = d.color or Color3.fromRGB(255, 60, 40)
		for k = 0, math.floor(len / 12) do
			emit(a + (b - a).Unit * (k * 12) + Vector3.new(0, 1, 0), TEX_SPARK, WHITE, color, 6, 0.4, 0.05, 14, 0.8, 1, Vector3.new(0, -25, 0), 50)
		end
	end
	local baseLine = H.bossLineTele
	H.bossLineTele = function(d)
		baseLine(d)
		local a, b = ground(d.from), ground(d.to)
		local len = (b - a).Magnitude
		if len < 4 or not near(a, 260) then
			return
		end
		local time = math.max(0.15, d.time or 1)
		local w = d.width or 8
		local color = d.color or Color3.fromRGB(255, 60, 40)
		local dir = (b - a).Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local n = math.clamp(math.floor(len / 3), 4, 30)
		for k = 1, n do
			task.delay((k - 1) / n * time, function()
				local p = a + dir * (math.random() * len) + side * ((math.random() < 0.5) and -w / 2 or w / 2) + Vector3.new(0, 0.3, 0)
				local m = part(Vector3.new(0.4, 0.4, 0.4), (k % 3 == 0) and GOLD or color:Lerp(WHITE, 0.3), Enum.Material.Neon, 0.1)
				m.Position = p
				fadeOut(m, 0.8, { Position = p + Vector3.new(0, 5, 0), Size = Vector3.new(0.1, 0.1, 0.1) })
			end)
		end
	end
end

function BossFx.handles(data: any): boolean
	return H[data.kind] ~= nil
end
function BossFx.run(data: any)
	local fn = H[data.kind]
	if fn then
		fn(data)
	end
end

local _ = RunService
return BossFx
