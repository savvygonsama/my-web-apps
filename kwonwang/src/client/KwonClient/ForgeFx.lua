-- 권왕 3.99.23판: 권법 제작소 권법 셋의 기술 연출 (서버 장치 forgeSeq → skillfx "forgeStart" · "forgeStep")
--   삼원혼천권: 불줄기 · 물보라 · 물기둥 · 벼락 · 셋이 모여 터지는 김의 폭풍
--   구룡패천권: 금빛 발톱 · 용의 아가리 · 헤엄치는 금룡 · 똬리 · 내리꽂는 용 · 용왕관
--   혼돈개천권: 혼돈의 구슬 · 무너짐 · 별 모양 금 · 찢어진 공간 · 유리처럼 깨지는 공간 · 검은 구멍 · 새 하늘
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Fx = require(script.Parent:WaitForChild("Fx"))

local ForgeFx = {}
local opts: any = {}

local folder = Instance.new("Folder")
folder.Name = "KwonForgeFx"
folder.Parent = workspace

local V = Vector3.new
local CF = CFrame.new
local WHITE = Color3.new(1, 1, 1)

local Energy = require(script.Parent:WaitForChild("Energy"))
local function piece(size: Vector3, cf: CFrame, color: Color3, alpha: number?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = alpha or 0
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	Energy.apply(p)
	return p
end
-- 3.102.5판: 돌은 돌답게. piece 는 빛 (Neon) 으로 만들어져 Energy 가 반짝이 먼지를 붙이는데, 바위에 붙으면 싸구려 마법처럼 보였다
local function stone(p: BasePart, mat: Enum.Material)
	p.Material = mat
	local e = p:FindFirstChild("EnergyDust")
	if e then
		e:Destroy()
	end
end
local function tween(p: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
end
local function fadeOut(p: BasePart, t: number, grow: Vector3?)
	local goal: { [string]: any } = { Transparency = 1 }
	if grow then
		goal.Size = grow
	end
	tween(p, t, goal)
	Debris:AddItem(p, t + 0.05)
end
local function ground(at: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { folder }
	local r = workspace:Raycast(at + V(0, 8, 0), V(0, -40, 0), rp)
	return r and r.Position or at - V(0, 2.5, 0)
end
-- 그 자리 발밑 땅의 높이 (사람 · 연출은 빼고 아래로 길게 쏜다. 못 찾으면 몸 높이로 어림)
local groundCache: { [Model]: { number } } = {}
local function groundY(at: Vector3, ignore: Instance?): number
	local key = ignore :: any
	local c = key and groundCache[key]
	local now = os.clock()
	if c and now - c[2] < 0.1 and math.abs(c[3] - at.X) + math.abs(c[4] - at.Z) < 2 then
		return c[1]
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local list = { folder }
	if ignore then
		table.insert(list, ignore)
	end
	local chars = workspace:FindFirstChild("Enemies")
	if chars then
		table.insert(list, chars)
	end
	for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
		if pl.Character then
			table.insert(list, pl.Character)
		end
	end
	rp.FilterDescendantsInstances = list
	local r = workspace:Raycast(at + V(0, 4, 0), V(0, -120, 0), rp)
	local y = r and r.Position.Y or (at.Y - 3)
	if key then
		groundCache[key] = { y, now, at.X, at.Z }
	end
	return y
end
local function disc(at: Vector3, r: number, color: Color3, alpha: number, life: number, toR: number?)
	local p = piece(V(0.3, r * 2, r * 2), CF(at) * CFrame.Angles(0, 0, math.rad(90)), color, alpha, Enum.PartType.Cylinder)
	fadeOut(p, life, toR and V(0.1, toR * 2, toR * 2) or nil)
	return p
end
local function shake(n: number)
	if opts.shake then
		pcall(opts.shake, n)
	end
end

-- 빛깔: 그 권법의 palette[col] (없으면 권법 빛깔)
local function colorsOf(data: any): (Color3, Color3, { Color3 })
	local st = Config.STYLE_BY_ID[data.style or ""]
	local pal = (st and st.palette) or { st and st.color or WHITE, st and st.color2 or WHITE, WHITE }
	local c = pal[data.col or 1] or pal[1]
	return c, (st and st.color2) or WHITE, pal
end

------------------------------------------------------------------------
-- 삼원혼천권
------------------------------------------------------------------------
local VFX: { [string]: (any, Color3, Color3, { Color3 }) -> () } = {}

VFX.fireLine = function(d, c)
	local from, dir = d.from :: Vector3, d.dir :: Vector3
	local len = d.length or 24
	local n = 8
	for i = 1, n do
		task.delay(i * 0.025, function()
			local at = from + dir * (len * i / n)
			local g = ground(at)
			local b = piece(V(3, 3, 3), CF(g + V(0, 1.5, 0)), c, 0.1, Enum.PartType.Ball)
			fadeOut(b, 0.45, V(6, 9, 6))
			Fx.burst("spark", g + V(0, 1, 0), c, 4, 1)
		end)
	end
	Fx.flash(from + dir * len * 0.5, c, 24, 2, 0.3)
end
VFX.fireBurst = function(d, c)
	local g = ground(d.at)
	disc(g + V(0, 0.3, 0), 2, c, 0.1, 0.45, d.radius or 10)
	local b = piece(V(4, 4, 4), CF(g + V(0, 2, 0)), c, 0.05, Enum.PartType.Ball)
	fadeOut(b, 0.4, V((d.radius or 10) * 1.6, 6, (d.radius or 10) * 1.6))
	Fx.burst("spark", g + V(0, 2, 0), c, 18, 1.4)
	shake(0.3)
end
VFX.firePillar = function(d, c)
	local g = ground(d.at)
	disc(g + V(0, 0.3, 0), 1, c, 0.2, 0.5, d.radius or 6)
	local p = piece(V(3, 1, 3), CF(g + V(0, 0.5, 0)), c, 0.05, Enum.PartType.Cylinder)
	p.CFrame = CF(g + V(0, 9, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Size = V(1, 4, 4)
	tween(p, 0.18, { Size = V(18, 5, 5) })
	task.delay(0.2, function()
		fadeOut(p, 0.4, V(22, 1, 1))
	end)
	Fx.burst("spark", g + V(0, 6, 0), Color3.fromRGB(255, 200, 90), 10, 1.2)
end
VFX.waterBurst = function(d, c)
	local g = ground(d.at)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local drop = piece(V(1.2, 1.2, 1.2), CF(g + V(0, 1, 0)), c, 0.1, Enum.PartType.Ball)
		tween(drop, 0.45, { Position = g + V(math.cos(a) * (d.radius or 8), 5, math.sin(a) * (d.radius or 8)), Transparency = 1 })
		Debris:AddItem(drop, 0.5)
	end
	disc(g + V(0, 0.4, 0), 2, c, 0.2, 0.5, d.radius or 8)
	Fx.ring(g + V(0, 0.5, 0), c, 2, (d.radius or 8) * 2, 0.45)
end
VFX.waterRing = function(d, c)
	local g = ground(d.at)
	local r = d.radius or 18
	local ring = piece(V(2.5, (d.inner or 6) * 2, (d.inner or 6) * 2), CF(g + V(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, 0.25, Enum.PartType.Cylinder)
	tween(ring, 0.45, { Size = V(4, r * 2, r * 2), Transparency = 1 })
	Debris:AddItem(ring, 0.5)
	Fx.ring(g + V(0, 0.6, 0), WHITE, r * 1.2, r * 2, 0.4)
end
VFX.waterSpout = function(d, c)
	local g = ground(d.at)
	local col = piece(V(2, 3, 3), CF(g + V(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, 0.2, Enum.PartType.Cylinder)
	tween(col, 0.2, { Size = V(16, 4.5, 4.5), CFrame = CF(g + V(0, 8, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	task.delay(0.22, function()
		fadeOut(col, 0.35, V(18, 1, 1))
		Fx.burst("glitter", g + V(0, 15, 0), WHITE, 10, 1.2)
	end)
end
VFX.thunder = function(d, c)
	local g = ground(d.at)
	Fx.lightning(g + V((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g + V(0, 0.5, 0), c, 0.5)
	disc(g + V(0, 0.3, 0), 1, WHITE, 0, 0.3, (d.radius or 6))
	shake(0.25)
end
VFX.triad = function(d, _c, _c2, pal)
	local g = ground(d.at)
	local r = d.radius or 20
	-- 세 기운이 둘레를 돌며 안으로 모였다가 김으로 터진다
	for k = 0, 2 do
		local col = pal[k + 1] or WHITE
		local orb = piece(V(3, 3, 3), CF(g + V(math.cos(k * 2.09) * r, 4, math.sin(k * 2.09) * r)), col, 0, Enum.PartType.Ball)
		tween(orb, 0.3, { Position = g + V(0, 5, 0), Size = V(1.5, 1.5, 1.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(orb, 0.32)
	end
	task.delay(0.3, function()
		local core = piece(V(4, 4, 4), CF(g + V(0, 5, 0)), WHITE, 0, Enum.PartType.Ball)
		fadeOut(core, 0.6, V(r * 2, r * 1.2, r * 2))
		for k = 0, 2 do
			Fx.ring(g + V(0, 1 + k, 0), pal[k + 1] or WHITE, 4, r * 2.4, 0.5 + k * 0.1)
		end
		Fx.burst("dust", g + V(0, 2, 0), Color3.fromRGB(235, 235, 240), 24, 2)
		Fx.flash(g + V(0, 5, 0), WHITE, r * 2, 4, 0.4)
		shake(1)
	end)
end

------------------------------------------------------------------------
-- 구룡패천권
------------------------------------------------------------------------
VFX.claw = function(d, c)
	local from, dir = d.from :: Vector3, d.dir :: Vector3
	local right = V(-dir.Z, 0, dir.X)
	local len = d.length or 11
	for k = -1, 1 do
		local a = from + dir * 2 + right * (k * 1.6 - len * 0.35) + V(0, 2 + k * 0.4, 0)
		local b = from + dir * len + right * (k * 1.6 + len * 0.35) + V(0, 1 - k * 0.4, 0)
		local mid = (a + b) / 2
		local s = piece(V(0.35, 0.35, 0.5), CFrame.lookAt(mid, b), c, 0)
		tween(s, 0.08, { Size = V(0.4, 0.4, (b - a).Magnitude) })
		task.delay(0.1, function()
			fadeOut(s, 0.25, V(0.05, 0.05, (b - a).Magnitude))
		end)
	end
	Fx.burst("spark", from + dir * len * 0.6 + V(0, 2, 0), c, 8, 1)
end
VFX.jaw = function(d, c, c2)
	local at = d.at + V(0, 2.5, 0)
	local dir = d.dir :: Vector3
	-- 위아래 턱이 벌어졌다 닫힌다
	for _, s in ipairs({ 1, -1 }) do
		local jaw = piece(V(6, 0.8, 4), CFrame.lookAt(at - dir * 3, at + dir) * CF(0, s * 3, 0) * CFrame.Angles(s * 0.6, 0, 0), c, 0.1)
		tween(jaw, 0.14, { CFrame = CFrame.lookAt(at - dir * 3, at + dir) * CF(0, s * 0.4, -2) })
		task.delay(0.16, function()
			fadeOut(jaw, 0.25)
		end)
	end
	task.delay(0.14, function()
		Fx.blast(at, c, c2, 0.9)
		shake(0.4)
	end)
end
local function serpentPath(from: Vector3, to: Vector3, n: number, c: Color3, c2: Color3, dur: number)
	local dir = (to - from)
	local right = V(-dir.Unit.Z, 0, dir.Unit.X)
	for i = 0, n - 1 do
		task.delay(i * dur / n, function()
			local k = i / (n - 1)
			local at = from + dir * k + right * math.sin(k * math.pi * 3) * 2.5 + V(0, 3 + math.sin(k * math.pi * 2) * 1.2, 0)
			local sz = i == n - 1 and 4.5 or (3.4 - k * 1.2)
			local seg = piece(V(sz, sz, sz), CF(at), i % 3 == 0 and c2 or c, 0.05, Enum.PartType.Ball)
			fadeOut(seg, 0.5, V(sz * 0.4, sz * 0.4, sz * 0.4))
		end)
	end
end
VFX.serpent = function(d, c, c2)
	local from, dir = d.from :: Vector3, d.dir :: Vector3
	local len = d.length or 40
	serpentPath(from + dir * 2, from + dir * len, 16, c, c2, 0.35)
	Fx.flash(from + dir * len * 0.5, c, 30, 2.5, 0.35)
end
VFX.coil = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 12
	for i = 0, 13 do
		task.delay(i * 0.02, function()
			local a = i / 14 * math.pi * 2
			local seg = piece(V(2.4, 2.4, 2.4), CF(g + V(math.cos(a) * r * 0.6, 1.5 + i * 0.25, math.sin(a) * r * 0.6)), i % 3 == 0 and c2 or c, 0.05, Enum.PartType.Ball)
			fadeOut(seg, 0.45)
		end)
	end
	task.delay(0.3, function()
		Fx.blast(g + V(0, 3, 0), c, c2, 1.2)
		shake(0.5)
	end)
end
VFX.dragonDive = function(d, c, c2)
	local g = ground(d.at)
	local sky = g + V((math.random() - 0.5) * 30, 50, (math.random() - 0.5) * 30)
	serpentPath(sky, g, 10, c, c2, 0.18)
	task.delay(0.18, function()
		disc(g + V(0, 0.3, 0), 1.5, c, 0.1, 0.35, d.radius or 7)
		Fx.burst("spark", g + V(0, 1, 0), c, 10, 1.1)
		shake(0.2)
	end)
end
VFX.crown = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 20
	local spikes = 10
	for k = 0, spikes - 1 do
		local a = k / spikes * math.pi * 2
		local at = g + V(math.cos(a) * r * 0.75, 0, math.sin(a) * r * 0.75)
		local sp = piece(V(2.2, 1, 2.2), CF(at), k % 2 == 0 and c or c2, 0, Enum.PartType.Block)
		sp.Material = Enum.Material.Metal
		tween(sp, 0.25, { Size = V(2.2, 14, 2.2), CFrame = CF(at + V(0, 7, 0)) * CFrame.Angles(0, a, 0) })
		task.delay(0.45, function()
			tween(sp, 0.18, { CFrame = CFrame.lookAt(at + V(0, 7, 0), g) * CFrame.Angles(math.rad(-60), 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.2, function()
				fadeOut(sp, 0.3)
			end)
		end)
	end
	task.delay(0.65, function()
		Fx.blast(g + V(0, 2, 0), c, c2, 1.8)
		Fx.ring(g + V(0, 0.5, 0), c, 4, r * 2.4, 0.6)
		Fx.debris(g, 10, 24, c)
		Fx.flash(g + V(0, 6, 0), c, r * 2, 4, 0.4)
		shake(1.2)
	end)
end

------------------------------------------------------------------------
-- 혼돈개천권
------------------------------------------------------------------------
VFX.voidOrb = function(d, c)
	local at = d.at + V(0, 3, 0)
	local r = d.radius or 10
	local orb = piece(V(1, 1, 1), CF(at), Color3.fromRGB(14, 6, 26), 0, Enum.PartType.Ball)
	orb.Material = Enum.Material.Glass
	local rim = piece(V(1.4, 1.4, 1.4), CF(at), c, 0.4, Enum.PartType.Ball)
	tween(orb, 0.3, { Size = V(6, 6, 6) })
	tween(rim, 0.3, { Size = V(7.4, 7.4, 7.4) })
	-- 둘레에서 빛 조각이 빨려 든다
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local m = piece(V(0.6, 0.6, 0.6), CF(at + V(math.cos(a) * r, (math.random() - 0.5) * 4, math.sin(a) * r)), c, 0)
		tween(m, 0.35, { Position = at, Size = V(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(m, 0.4)
	end
	task.delay(0.42, function()
		fadeOut(orb, 0.2, V(0.5, 0.5, 0.5))
		fadeOut(rim, 0.2, V(0.5, 0.5, 0.5))
	end)
end
VFX.implode = function(d, c, c2)
	local at = d.at + V(0, 3, 0)
	local shell = piece(V(14, 14, 14), CF(at), c, 0.5, Enum.PartType.Ball)
	tween(shell, 0.18, { Size = V(1, 1, 1), Transparency = 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.2, function()
		shell:Destroy()
		local burst = piece(V(2, 2, 2), CF(at), c2, 0, Enum.PartType.Ball)
		fadeOut(burst, 0.45, V(22, 22, 22))
		Fx.ring(at, c, 2, 26, 0.45)
		Fx.flash(at, c2, 30, 5, 0.3)
		shake(0.6)
	end)
end
VFX.starCrack = function(d, c)
	local g = ground(d.at) + V(0, 0.25, 0)
	local r = d.radius or 10
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + math.random() * 0.2
		local tip = g + V(math.cos(a) * r * 1.3, 0, math.sin(a) * r * 1.3)
		local line = piece(V(0.5, 0.2, 0.5), CFrame.lookAt(g, tip), c, 0)
		tween(line, 0.15, { Size = V(0.5, 0.2, r * 2.6) })
		task.delay(0.6, function()
			fadeOut(line, 0.4)
		end)
	end
	local glow = disc(g, r * 0.3, c, 0.3, 0.6, r)
	glow.Material = Enum.Material.Neon
	shake(0.4)
end
VFX.rift = function(d, c, c2)
	local from, dir = d.from :: Vector3, d.dir :: Vector3
	local len = d.length or 30
	local mid = from + dir * len / 2 + V(0, 3, 0)
	local slit = piece(V(0.2, 7, 1), CFrame.lookAt(mid, mid + dir), WHITE, 0)
	tween(slit, 0.1, { Size = V(0.4, 7, len) })
	local dark = piece(V(0.1, 6, len * 0.9), CFrame.lookAt(mid, mid + dir), Color3.fromRGB(10, 4, 20), 0.1)
	tween(dark, 0.25, { Size = V(3, 6, len * 0.9) })
	task.delay(0.3, function()
		fadeOut(slit, 0.3, V(0.05, 7, len))
		fadeOut(dark, 0.3, V(0.05, 6, len * 0.9))
		Fx.burst("glitter", mid, c2, 14, 1.4)
	end)
	Fx.flash(mid, c, 26, 3, 0.3)
end
VFX.shatter = function(d, c, c2)
	local at = d.at + V(0, 2.5, 0)
	local r = d.radius or 7
	-- 유리 상자가 둘러쌌다가 조각나 흩어진다
	local box = piece(V(r * 1.4, r * 1.2, r * 1.4), CF(at), c2, 0.75)
	box.Material = Enum.Material.Glass
	task.delay(0.15, function()
		box:Destroy()
		for _ = 1, 12 do
			local shard = piece(V(0.3, math.random() * 1.6 + 0.6, math.random() * 1.2 + 0.4), CF(at) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), math.random() < 0.5 and c or c2, 0.1)
			local fly = V(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit * (r + math.random() * 6)
			tween(shard, 0.5, { Position = at + fly, Transparency = 1 })
			Debris:AddItem(shard, 0.55)
		end
		Fx.flash(at, c, 18, 3, 0.2)
	end)
end
VFX.blackhole = function(d, c)
	local at = d.at + V(0, 9, 0)
	local r = d.radius or 26
	local hole = piece(V(1, 1, 1), CF(at), Color3.fromRGB(6, 2, 12), 0, Enum.PartType.Ball)
	hole.Material = Enum.Material.Glass
	tween(hole, 0.4, { Size = V(9, 9, 9) })
	local disk = piece(V(0.2, 2, 2), CF(at) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0.3, 0, 0), c, 0.3, Enum.PartType.Cylinder)
	tween(disk, 0.4, { Size = V(0.2, 22, 22) })
	disc(ground(d.at) + V(0, 0.3, 0), r, Color3.fromRGB(20, 8, 40), 0.5, 1.8)
	task.delay(1.6, function()
		fadeOut(hole, 0.3, V(1, 1, 1))
		fadeOut(disk, 0.3)
	end)
	shake(0.5)
end
VFX.voidPulse = function(d, c)
	local g = ground(d.at)
	local r = d.radius or 24
	local ring = piece(V(1.2, r * 2, r * 2), CF(g + V(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, 0.3, Enum.PartType.Cylinder)
	tween(ring, 0.35, { Size = V(0.4, 2, 2), Transparency = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(ring, 0.4)
	shake(0.3)
end
VFX.genesis = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 28
	local core = piece(V(2, 2, 2), CF(g + V(0, 6, 0)), WHITE, 0, Enum.PartType.Ball)
	fadeOut(core, 0.8, V(r * 2.2, r * 2.2, r * 2.2))
	local pillar = piece(V(400, 6, 6), CF(g + V(0, 200, 0)) * CFrame.Angles(0, 0, math.rad(90)), c2, 0.1, Enum.PartType.Cylinder)
	fadeOut(pillar, 0.9, V(400, 30, 30))
	for k = 0, 2 do
		Fx.ring(g + V(0, 0.5 + k * 2, 0), k == 1 and c2 or c, 4, r * (2.2 + k * 0.4), 0.6 + k * 0.15)
	end
	Fx.debris(g, 12, 30, c)
	Fx.flash(g + V(0, 8, 0), WHITE, r * 2.5, 6, 0.6)
	shake(1.5)
end

------------------------------------------------------------------------
-- 혼돈개천권 (무극신권의 끝): 음양 구슬 · 먹의 천마 · 먹 튀김 · 태극
------------------------------------------------------------------------
local INK = Color3.fromRGB(16, 16, 20)
local PAPER = Color3.fromRGB(248, 248, 252)
local INKGOLD = Color3.fromRGB(255, 210, 110)

VFX.yinyang = function(d)
	local at = d.at + V(0, 3, 0)
	local from = (d.from :: Vector3) + V(0, 3, 0)
	local orbs = {}
	for k = 0, 1 do
		local o = piece(V(2.4, 2.4, 2.4), CF(from), k == 0 and INK or PAPER, 0, Enum.PartType.Ball)
		if k == 0 then
			o.Material = Enum.Material.Glass
		end
		table.insert(orbs, o)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - t0) / 0.42, 0, 1)
		local c = from:Lerp(at, t)
		local r = 3 * (1 - t) + 0.4
		for k, o in ipairs(orbs) do
			local a = t * math.pi * 5 + k * math.pi
			o.CFrame = CF(c + V(math.cos(a) * r, math.sin(a * 0.5) * 0.6, math.sin(a) * r))
		end
		if t >= 1 then
			conn:Disconnect()
			for _, o in ipairs(orbs) do
				fadeOut(o, 0.2, V(0.4, 0.4, 0.4))
			end
		end
	end)
	-- 둘레에서 먹 방울이 빨려 든다
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local m = piece(V(0.7, 0.7, 0.7), CF(at + V(math.cos(a) * (d.radius or 10), (math.random() - 0.5) * 3, math.sin(a) * (d.radius or 10))), k % 2 == 0 and INK or PAPER, 0, Enum.PartType.Ball)
		tween(m, 0.45, { Position = at, Size = V(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(m, 0.5)
	end
end

-- 먹의 천마: 탄 사람 아래 (big = 하늘만 한 말이 머리 위 뒤에서 함께 내달린다)
local function ell(size: Vector3, color: Color3, mat: Enum.Material?, alpha: number?): Part
	local p = piece(size, CF(), color, alpha or 0)
	p.Material = mat or Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
VFX.inkHorse = function(d)
	local model = d.m
	local root = typeof(model) == "Instance" and model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local big = d.big == true
	local k = big and 3.2 or 1.15
	local life = d.life or 1.2
	local parts: { { any } } = {}
	local function add(p: Part, off: CFrame, swing: number?)
		table.insert(parts, { p, off, swing or 0 })
		return p
	end
	-- 몸 · 목 · 머리 (먹), 갈기와 꼬리 (흰 빛), 금빛 눈, 다리 넷 (앞뒤로 젓는다)
	add(ell(V(2.6, 2.6, 6) * k, INK), CF(0, 0, 0))
	add(ell(V(1.5, 3, 1.6) * k, INK), CF(0, 1.6, -2.6) * CFrame.Angles(math.rad(-30), 0, 0))
	add(ell(V(1.2, 1.3, 2.6) * k, INK), CF(0, 2.9, -3.7) * CFrame.Angles(math.rad(25), 0, 0))
	for _, sx in ipairs({ -1, 1 }) do
		add(piece(V(0.3, 0.3, 0.3) * k, CF(), INKGOLD, 0, Enum.PartType.Ball), CF(sx * 0.55, 3.2, -4.0))
		add(ell(V(0.25, 0.8, 0.4) * k, INK), CF(sx * 0.35, 3.8, -3.2))
	end
	for j = 0, 5 do
		add(ell(V(0.25, 1.4, 0.7) * k, PAPER, Enum.Material.Neon, 0.1), CF(0, 2.6 - j * 0.35, -2.8 + j * 0.45) * CFrame.Angles(math.rad(-50), 0, 0))
	end
	for j = 0, 3 do
		add(ell(V(0.35, 0.35, 1.6) * k, PAPER, Enum.Material.Neon, 0.15), CF(0, 0.6 - j * 0.45, 3.4 + j * 0.9) * CFrame.Angles(math.rad(-25 - j * 10), 0, 0))
	end
	local legs = {}
	for _, lg in ipairs({ { -0.8, -2.1, 0 }, { 0.8, -2.1, math.pi }, { -0.8, 2.1, math.pi }, { 0.8, 2.1, 0 } }) do
		local p = ell(V(0.6, 3.2, 0.6) * k, INK)
		table.insert(legs, { p, CF(lg[1], -1.6, lg[2]), lg[3] })
		local hoof = piece(V(0.7, 0.4, 0.7) * k, CF(), INKGOLD, 0)
		hoof.Material = Enum.Material.Neon
		table.insert(legs, { hoof, CF(lg[1], -3.15, lg[2]), lg[3], true })
	end
	-- 몸에서 먹이 연기처럼 흩어진다
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(INK)
	smoke.Size = NumberSequence.new(2.2 * k, 4 * k)
	smoke.Transparency = NumberSequence.new(0.35, 1)
	smoke.Lifetime = NumberRange.new(0.6, 1)
	smoke.Rate = big and 60 or 30
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(60, 60)
	smoke.Parent = parts[1][1]
	local glit = Instance.new("ParticleEmitter")
	glit.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glit.Color = ColorSequence.new(INKGOLD)
	glit.LightEmission = 1
	glit.Size = NumberSequence.new(0.4 * k, 0)
	glit.Lifetime = NumberRange.new(0.5, 0.9)
	glit.Rate = 20
	glit.Speed = NumberRange.new(2, 5)
	glit.SpreadAngle = Vector2.new(180, 180)
	glit.Parent = parts[1][1]
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if not root.Parent or t > life then
			conn:Disconnect()
			for _, q in ipairs(parts) do
				fadeOut(q[1], 0.35)
			end
			for _, q in ipairs(legs) do
				fadeOut(q[1], 0.35)
			end
			Fx.burst("dust", root.Position, INK, 16, 1.4 * k / 1.15)
			return
		end
		local look = root.CFrame.LookVector
		local flat = V(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 0, -1)
		local base = big and (root.Position + V(0, 11, 0) - flat * 4) or (root.Position + V(0, -0.7, 0))
		local bob = math.sin(t * 16) * 0.25 * k
		local body = CFrame.lookAt(base, base + flat) * CF(0, bob, 0) * CFrame.Angles(math.sin(t * 16) * 0.06, 0, 0)
		local scale = k
		for _, q in ipairs(parts) do
			local off = q[2]
			q[1].CFrame = body * CF(off.Position * scale) * off.Rotation
		end
		for _, q in ipairs(legs) do
			local off = q[2]
			local sw = math.sin(t * 16 + q[3]) * 0.7
			local hip = body * CF(off.X * scale, -0.9 * scale, off.Z * scale) * CFrame.Angles(sw, 0, 0)
			if q[4] then
				q[1].CFrame = hip * CF(0, -2.25 * scale, 0)
			else
				q[1].CFrame = hip * CF(0, -0.7 * scale, 0)
			end
		end
	end)
	Fx.flash(root.Position, PAPER, 20, 2, 0.3)
end
VFX.inkSplash = function(d)
	local g = ground(d.at)
	local r = d.radius or 7
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2 + math.random() * 0.4
		local blot = ell(V(1.2, 0.6, 1.2) * (0.6 + math.random() * 0.8), INK, Enum.Material.SmoothPlastic, 0)
		blot.CFrame = CF(g + V(0, 1, 0))
		tween(blot, 0.35, { CFrame = CF(g + V(math.cos(a) * r, 0.3, math.sin(a) * r)), Size = V(2.4, 0.2, 2.4) })
		task.delay(0.6, function()
			fadeOut(blot, 0.5)
		end)
	end
	local stain = disc(g + V(0, 0.2, 0), r * 0.4, INK, 0.2, 0.9, r)
	stain.Material = Enum.Material.SmoothPlastic
	Fx.burst("spark", g + V(0, 1, 0), INKGOLD, 6, 1)
end
VFX.inkStomp = function(d)
	local g = ground(d.at)
	local r = d.radius or 13
	local wave = piece(V(1.6, 4, 4), CF(g + V(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), INK, 0.1, Enum.PartType.Cylinder)
	wave.Material = Enum.Material.SmoothPlastic
	tween(wave, 0.4, { Size = V(0.3, r * 2.2, r * 2.2), Transparency = 1 })
	Debris:AddItem(wave, 0.45)
	Fx.ring(g + V(0, 0.6, 0), INKGOLD, 3, r * 2, 0.45)
	Fx.debris(g, 6, 18, INK)
	Fx.flash(g + V(0, 3, 0), INKGOLD, 24, 3, 0.3)
	shake(0.7)
end
-- 땅에 그려지는 태극 (흑백 반원 둘 + 작은 눈 둘). 돌다가 사라진다
VFX.taiji = function(d)
	local g = ground(d.at) + V(0, 0.25, 0)
	local r = d.radius or 26
	local life = d.life or 1.8
	local plate = disc(g, r, PAPER, 0.15, life + 0.4)
	plate.Material = Enum.Material.SmoothPlastic
	-- 흑과 백의 큰 원 둘이 서로를 쫓으며 돌고, 그 안에 반대 빛깔의 눈이 박힌다
	local blackBig = piece(V(0.3, r, r), CF(), INK, 0.05, Enum.PartType.Cylinder)
	local whiteDot = piece(V(0.32, r * 0.25, r * 0.25), CF(), PAPER, 0, Enum.PartType.Cylinder)
	local blackDot = piece(V(0.32, r * 0.25, r * 0.25), CF(), INK, 0, Enum.PartType.Cylinder)
	local whiteBig = piece(V(0.31, r, r), CF(), PAPER, 0.05, Enum.PartType.Cylinder)
	local rim = piece(V(0.35, r * 2.05, r * 2.05), CF(g - V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), INKGOLD, 0.3, Enum.PartType.Cylinder)
	local halves = { blackBig, whiteBig, whiteDot, blackDot }
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life then
			conn:Disconnect()
			for _, p in ipairs(halves) do
				fadeOut(p, 0.4)
			end
			fadeOut(rim, 0.4)
			return
		end
		local a = t * 2.4
		local ax, az = math.cos(a) * r * 0.5, math.sin(a) * r * 0.5
		local lay = CFrame.Angles(0, 0, math.rad(90))
		blackBig.CFrame = CF(g + V(ax, 0.06, az)) * lay
		whiteBig.CFrame = CF(g + V(-ax, 0.07, -az)) * lay
		whiteDot.CFrame = CF(g + V(ax, 0.1, az)) * lay
		blackDot.CFrame = CF(g + V(-ax, 0.11, -az)) * lay
	end)
	if opts.shake then
		shake(0.4)
	end
end

------------------------------------------------------------------------
-- 3.99.31판 비급 권법: 잔월검장 (초승달) · 뇌운비보 (먹구름 · 벼락 지붕) · 귀화백골장 (귀화 · 백골의 손 · 저승 원)
------------------------------------------------------------------------
-- 초승달 칼날: 반쯤 겹친 두 원판 대신 휘어진 빛 조각 일곱으로 활을 그린다
local function crescentAt(cf: CFrame, r: number, c: Color3, life: number)
	for k = -3, 3 do
		local a = k * 0.32
		local seg = piece(V(0.45, 0.25, r * 0.38), cf * CFrame.Angles(0, a, 0) * CF(0, 0, -r) * CFrame.Angles(0, math.pi / 2, 0), c, math.abs(k) * 0.08)
		fadeOut(seg, life, V(0.1, 0.1, r * 0.38))
	end
end
VFX.crescent = function(d, c)
	local from, dir = d.from :: Vector3, d.dir :: Vector3
	local len = d.length or 8
	local n = d.length and 6 or 1
	for i = 1, n do
		task.delay(i * 0.03, function()
			local at = from + dir * (d.length and (len * i / n) or 2) + V(0, 2.4, 0)
			crescentAt(CFrame.lookAt(at, at + dir) * CF(0, 0, 2.5), 2.6, c, 0.35)
		end)
	end
	Fx.burst("glitter", from + dir * len * 0.5 + V(0, 2, 0), c, 8, 1)
end
VFX.moonRing = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 13
	local ring = piece(V(0.4, 2, 2), CF(g + V(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, 0.1, Enum.PartType.Cylinder)
	tween(ring, 0.4, { Size = V(0.2, r * 2, r * 2), Transparency = 1 })
	Debris:AddItem(ring, 0.45)
	if d.big then
		local moon = piece(V(1, 1, 1), CF(g + V(0, 8, 0)), WHITE, 0.1, Enum.PartType.Ball)
		tween(moon, 0.35, { Size = V(r, r, r) })
		task.delay(0.35, function()
			fadeOut(moon, 0.35, V(r * 1.6, r * 1.6, r * 1.6))
			Fx.flash(g + V(0, 8, 0), c, r * 2, 4, 0.3)
			shake(0.8)
		end)
	end
	Fx.ring(g + V(0, 0.5, 0), c2, 2, r * 2, 0.4)
end
VFX.moonFall = function(d, c)
	local g = ground(d.at)
	local sky = g + V(0, 30, 0)
	local cf0 = CFrame.lookAt(sky, g) * CFrame.Angles(0, 0, math.random() * 6)
	local holder = piece(V(0.1, 0.1, 0.1), cf0, c, 1)
	crescentAt(cf0, 3, c, 0.5)
	tween(holder, 0.2, { CFrame = CF(g) })
	Debris:AddItem(holder, 0.25)
	task.delay(0.2, function()
		crescentAt(CF(g + V(0, 2, 0)) * CFrame.Angles(math.rad(90), 0, math.random() * 6), 3.4, c, 0.4)
		disc(g + V(0, 0.3, 0), 1, c, 0.2, 0.35, d.radius or 6)
	end)
end
VFX.cloudPuff = function(d, c)
	local g = ground(d.at)
	local r = d.radius or 10
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local puff = piece(V(3, 2.2, 3), CF(g + V(math.cos(a) * 2, 1.5, math.sin(a) * 2)), Color3.fromRGB(70, 74, 90), 0.2, Enum.PartType.Ball)
		puff.Material = Enum.Material.SmoothPlastic
		tween(puff, 0.5, { Position = g + V(math.cos(a) * r, 2.5, math.sin(a) * r), Size = V(6, 4, 6), Transparency = 1 })
		Debris:AddItem(puff, 0.55)
	end
	Fx.flash(g + V(0, 3, 0), c, r * 2, 2.5, 0.25)
end
VFX.cloudSea = function(d, c)
	local g = ground(d.at)
	local r = d.radius or 24
	local sea = piece(V(3, r * 2, r * 2), CF(g + V(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(50, 52, 66), 0.25, Enum.PartType.Cylinder)
	sea.Material = Enum.Material.SmoothPlastic
	tween(sea, 0.4, { Size = V(6, r * 2.2, r * 2.2) })
	task.delay(1.8, function()
		fadeOut(sea, 0.5)
	end)
	for _ = 1, 6 do
		task.delay(math.random() * 1.4, function()
			Fx.flash(g + V((math.random() - 0.5) * r, 20, (math.random() - 0.5) * r), c, 30, 2, 0.15)
		end)
	end
end
VFX.thunderDome = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 22
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		Fx.lightning(g + V(0, 28, 0), g + V(math.cos(a) * r, 0.5, math.sin(a) * r), k % 2 == 0 and c or c2, 0.5)
	end
	local dome = piece(V(r, r, r), CF(g), c, 0.4, Enum.PartType.Ball)
	fadeOut(dome, 0.5, V(r * 2.2, r * 2.2, r * 2.2))
	Fx.flash(g + V(0, 6, 0), WHITE, r * 2.5, 5, 0.4)
	shake(1.2)
end
local function ghostFlame(at: Vector3, c: Color3, size: number, life: number)
	local core = piece(V(size, size * 1.5, size), CF(at), c, 0.1, Enum.PartType.Ball)
	local fire = Instance.new("Fire")
	fire.Color = c
	fire.SecondaryColor = Color3.fromRGB(20, 60, 40)
	fire.Size = size * 2
	fire.Heat = 8
	fire.Parent = core
	tween(core, life, { Position = at + V(0, size * 1.5, 0), Transparency = 1, Size = V(size * 0.4, size, size * 0.4) })
	Debris:AddItem(core, life + 0.3)
end
VFX.ghostFire = function(d, c)
	local at = ground(d.at) + V(0, 1.5, 0)
	local from = (d.from :: Vector3) + V(0, 3, 0)
	local orb = piece(V(1.4, 1.4, 1.4), CF(from), c, 0.1, Enum.PartType.Ball)
	tween(orb, 0.18, { Position = at })
	Debris:AddItem(orb, 0.2)
	task.delay(0.18, function()
		ghostFlame(at, c, d.big and 4 or 2.4, 0.6)
		disc(at - V(0, 1.2, 0), 1, c, 0.3, 0.4, d.radius or 5)
		if d.big then
			Fx.flash(at, c, 26, 3, 0.3)
			shake(0.5)
		end
	end)
end
local function boneHand(at: Vector3, c: Color3)
	local arm = piece(V(0.8, 0.4, 0.8), CF(at - V(0, 0.5, 0)), c, 0)
	arm.Material = Enum.Material.SmoothPlastic
	tween(arm, 0.15, { Size = V(0.8, 4, 0.8), CFrame = CF(at + V(0, 1.6, 0)) })
	for f = -2, 2 do
		local finger = piece(V(0.22, 0.2, 0.22), CF(at - V(0, 0.5, 0)), c, 0)
		finger.Material = Enum.Material.SmoothPlastic
		tween(finger, 0.18, { Size = V(0.22, 1.4, 0.22), CFrame = CF(at + V(f * 0.3, 4.1, 0)) * CFrame.Angles(0, 0, f * 0.25) })
		task.delay(0.5, function()
			fadeOut(finger, 0.3)
		end)
	end
	task.delay(0.5, function()
		fadeOut(arm, 0.3)
	end)
end
VFX.boneHands = function(d, c, c2)
	local bone = c2
	if d.length then
		local from, dir = d.from :: Vector3, d.dir :: Vector3
		for i = 1, 7 do
			task.delay(i * 0.04, function()
				local g = ground(from + dir * (d.length * i / 7))
				boneHand(g + V((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2), bone)
			end)
		end
	else
		local g = ground(d.at)
		for k = 0, 2 do
			local a = k / 3 * math.pi * 2
			boneHand(g + V(math.cos(a) * 1.6, 0, math.sin(a) * 1.6), bone)
		end
		ghostFlame(g + V(0, 1, 0), c, 1.6, 0.5)
	end
end
VFX.ghostCircle = function(d, c)
	local g = ground(d.at) + V(0, 0.25, 0)
	local r = d.radius or 22
	local ring = piece(V(0.3, r * 2, r * 2), CF(g) * CFrame.Angles(0, 0, math.rad(90)), c, 0.55, Enum.PartType.Cylinder)
	local inner = piece(V(0.32, r * 1.6, r * 1.6), CF(g + V(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(10, 20, 15), 0.3, Enum.PartType.Cylinder)
	inner.Material = Enum.Material.SmoothPlastic
	task.delay(1.6, function()
		fadeOut(ring, 0.4)
		fadeOut(inner, 0.4)
	end)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		ghostFlame(g + V(math.cos(a) * r * 0.9, 1, math.sin(a) * r * 0.9), c, 1.8, 1.4)
	end
end
VFX.skullBurst = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 24
	local skull = piece(V(4, 4, 4), CF(g + V(0, 8, 0)), c2, 0.1, Enum.PartType.Ball)
	skull.Material = Enum.Material.SmoothPlastic
	for _, sx in ipairs({ -1, 1 }) do
		local eye = piece(V(0.9, 0.9, 0.9), CF(g + V(sx * 0.9, 8.4, -1.8)), c, 0, Enum.PartType.Ball)
		Debris:AddItem(eye, 0.6)
	end
	tween(skull, 0.4, { Size = V(8, 8, 8) })
	task.delay(0.45, function()
		fadeOut(skull, 0.3, V(r, r, r))
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			ghostFlame(g + V(math.cos(a) * r * 0.7, 1, math.sin(a) * r * 0.7), c, 2.4, 0.8)
		end
		Fx.ring(g + V(0, 0.5, 0), c, 4, r * 2.2, 0.5)
		Fx.flash(g + V(0, 6, 0), c, r * 2.2, 5, 0.4)
		shake(1.2)
	end)
end

------------------------------------------------------------------------
-- 3.99.38판 혼돈개천권 (새로): 먹 줄기 엔진. 덩어리 대신, 보이지 않는 붓끝이 쉬지 않고 휘돌며 꼬리 (Trail) 로 먹 획을 남긴다
--   획이 계속 겹치고 엉키며 형체 (말 · 용 · 소용돌이) 를 그렸다 지운다
------------------------------------------------------------------------
local INK2 = Color3.fromRGB(10, 10, 14)
local INKEDGE = Color3.fromRGB(70, 60, 90)
local BRUSH_GOLD = Color3.fromRGB(255, 205, 110)
type Brush = { p: BasePart, tr: Trail, a0: Attachment, a1: Attachment }
-- 붓끝 하나: 보이지 않는 조각 + 두 점 사이의 꼬리 (먹 획)
local function brush(width: number, life: number, color: Color3, glow: boolean?): Brush
	local p = piece(V(0.1, 0.1, 0.1), CF(), WHITE, 1)
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, width / 2, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -width / 2, 0)
	a1.Parent = p
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = life
	tr.MinLength = 0.02
	tr.FaceCamera = true
	tr.Color = glow and ColorSequence.new(color, BRUSH_GOLD) or ColorSequence.new(color, INKEDGE)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, glow and 0.1 or 0), NumberSequenceKeypoint.new(0.6, glow and 0.5 or 0.25), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.75), NumberSequenceKeypoint.new(1, 0.1) })
	tr.LightEmission = glow and 0.8 or 0
	tr.LightInfluence = glow and 0 or 0.4
	tr.Parent = p
	return { p = p, tr = tr, a0 = a0, a1 = a1 }
end
local function dropBrush(b: Brush, after: number)
	b.tr.Enabled = false
	Debris:AddItem(b.p, after + 0.1)
end
-- 붓끝을 따라 떨어지는 먹물 방울 (내려앉으며 번진다)
local function inkDrips(parent: BasePart, rate: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(INK2, INKEDGE)
	e.LightInfluence = 0.3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Rate = rate
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = V(0, -6, 0)
	e.Drag = 2
	e.Parent = parent
	return e
end
-- 먹 소용돌이: n개의 붓끝이 center() 둘레를 저마다 다른 빠르기로 휘돈다 (반지름 r(t), 높이 h)
--   opt.converge = 끝으로 갈수록 가운데로 모인다 · opt.rise = 위로 솟는다 · opt.gold = 금빛 획 몇 개
local function inkSwirl(center: () -> Vector3, n: number, r: number, h: number, life: number, opt: any?)
	local o = opt or {}
	local list = {}
	for i = 1, n do
		local gold = o.gold and i % 5 == 0
		local white = not gold and i % 7 == 3
		local b = brush((o.width or 0.7) * (white and 0.35 or 1) * (0.6 + math.random() * 0.8), o.trail or 0.55, gold and BRUSH_GOLD or (white and PAPER or INK2), gold or white)
		table.insert(list, { b = b, f1 = 1.2 + math.random() * 2.4, f2 = 1.5 + math.random() * 3, f3 = 0.9 + math.random() * 2.2, p1 = math.random() * 6.3, p2 = math.random() * 6.3, p3 = math.random() * 6.3, rk = 0.55 + math.random() * 0.6 })
	end
	local drip = o.drips and piece(V(0.1, 0.1, 0.1), CF(center()), WHITE, 1) or nil
	if drip then
		inkDrips(drip, o.drips, 1.6)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local c = center()
		if t > life then
			conn:Disconnect()
			for _, s in ipairs(list) do
				dropBrush(s.b, o.trail or 0.55)
			end
			if drip then
				Debris:AddItem(drip, 0.05)
			end
			return
		end
		local k = t / life
		local rr = r * (o.converge and (1 - 0.85 * k * k) or 1) * (o.grow and math.min(1, t / 0.25) or 1)
		for _, s in ipairs(list) do
			local a = t * s.f1 * (o.speed or 1) + s.p1
			local x = math.cos(a) * rr * s.rk + math.sin(t * s.f3 * 0.6 + s.p3) * rr * 0.12
			local z = math.sin(a) * rr * s.rk + math.cos(t * s.f2 * 0.6 + s.p2) * rr * 0.12
			local y = math.sin(t * s.f2 * 0.7 + s.p2) * h * 0.5 + (o.rise and k * o.rise or 0)
			s.b.p.CFrame = CF(c + V(x, y, z)) * CFrame.Angles(0, a, 0)
		end
		if drip then
			drip.CFrame = CF(c)
		end
	end)
end
-- 먹 획 한 줄기가 from 에서 to 로 휘몰아 날아간다 (뱀처럼 굽이치며)
local function inkStroke(from: Vector3, to: Vector3, time: number, width: number, wave: number, gold: boolean?)
	-- 3.99.42판: 붓질처럼 (지그재그 대신 한 번 크게 휘는 곡선, 처음엔 빠르고 끝에서 느려지며 가늘어진다)
	local b = brush(width, 0.6, gold and BRUSH_GOLD or INK2, gold)
	local dir = to - from
	local side = dir.Magnitude > 0.01 and dir.Unit:Cross(V(0, 1, 0)) or V(1, 0, 0)
	if side.Magnitude < 0.01 then
		side = V(1, 0, 0)
	end
	local ctrl = from:Lerp(to, 0.45) + side.Unit * (math.random() - 0.5) * 2 * wave + V(0, wave * (0.3 + math.random() * 0.5), 0)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / time)
		local e = 1 - (1 - k) * (1 - k)
		local p = from:Lerp(ctrl, e):Lerp(ctrl:Lerp(to, e), e)
		b.p.CFrame = CF(p) * CFrame.Angles(0, math.atan2(dir.X, dir.Z), 0)
		b.a0.Position = V(0, width / 2 * (1 - k * 0.6), 0)
		b.a1.Position = V(0, -width / 2 * (1 - k * 0.6), 0)
		if k >= 1 then
			conn:Disconnect()
			dropBrush(b, 0.6)
		end
	end)
end
-- 먹 터짐: 획이 사방으로 튀고 먹물이 번진다
local function inkBurst(at: Vector3, r: number, big: boolean?)
	local n = big and 24 or 12
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.3
		local to = at + V(math.cos(a) * r, (math.random() - 0.2) * r * 0.5, math.sin(a) * r)
		inkStroke(at, to, 0.22 + math.random() * 0.12, big and 1.8 or 1.0, r * 0.25, i % 6 == 0)
	end
	-- 번진 먹: 크기가 다른 먹 자국 여럿이 겹쳐 고르지 않게 번진다 (조금 오래 남는다)
	local g0 = ground(at)
	for i = 1, (big and 7 or 4) do
		local off = i == 1 and V(0, 0, 0) or V((math.random() - 0.5) * r * 1.2, 0, (math.random() - 0.5) * r * 1.2)
		local rr = (i == 1 and r * 0.8 or r * (0.15 + math.random() * 0.3))
		local blot = piece(V(0.2, 1, 1), CF(g0 + off + V(0, 0.12 + i * 0.005, 0)) * CFrame.Angles(0, 0, math.rad(90)), INK2, 0.1, Enum.PartType.Cylinder)
		blot.Material = Enum.Material.SmoothPlastic
		tween(blot, 0.2 + math.random() * 0.15, { Size = V(0.2, rr * 2, rr * 2 * (0.7 + math.random() * 0.5)) })
		task.delay(1.6 + math.random(), function()
			fadeOut(blot, 0.8)
		end)
	end
	pcall(Fx.sound, "splash", big and 0.8 or 0.45, big and 0.6 or 0.9, at)
	local holder = piece(V(0.1, 0.1, 0.1), CF(at), WHITE, 1)
	local e = inkDrips(holder, 0, big and 3 or 2)
	e.Speed = NumberRange.new(r * 0.6, r * 1.2)
	e:Emit(big and 30 or 14)
	Debris:AddItem(holder, 1.4)
	if big then
		Fx.flash(at, BRUSH_GOLD, r * 2, 3, 0.3)
	end
end

-- E 묵사박: 먹 줄기 다발이 앞으로 휘몰아쳐 감기고, 감긴 자리에서 다시 엉켰다 터진다
VFX.inkLash = function(d)
	local from = (d.from :: Vector3) + V(0, 2.5, 0)
	local dir = d.dir :: Vector3
	local len = d.length or 26
	for i = 1, 11 do
		local side = V(-dir.Z, 0, dir.X) * ((i - 6) * 0.9)
		inkStroke(from + side * 0.3, from + dir * (len + 4) + side + V(0, (math.random() - 0.5) * 4, 0), 0.22 + i * 0.012, 1.5, 3.5, i == 6 or i == 3)
	end
	Fx.flash(from + dir * len * 0.5, BRUSH_GOLD, 26, 1.5, 0.2)
end
VFX.inkBind = function(d)
	local at = d.at + V(0, 2, 0)
	inkSwirl(function()
		return at
	end, 12, (d.radius or 6) * 1.4, 5, 0.55, { converge = true, width = 1.0, trail = 0.4, gold = true })
	task.delay(0.5, function()
		inkBurst(at, (d.radius or 6) * 1.7, d.big)
	end)
end
-- 3.99.42판 빔 뼈대: 꼬리 (Trail) 는 빨리 달리면 뒤로 번져 형체가 사라졌다. 몸에 붙은 형체는 빔 (Beam) 으로 그린다
--   뼈마다 빔 셋, 굽은 정도 (CurveSize) 가 쉬지 않고 출렁여 먹 획이 엉키듯 흐른다. 빔은 그 순간의 자리에만 그려져 번지지 않는다
local worldAnchor: BasePart? = nil
local function anchorPart(): BasePart
	if not worldAnchor or not worldAnchor.Parent then
		local p = Instance.new("Part")
		p.Name = "BeamAnchor"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = V(0.1, 0.1, 0.1)
		p.CFrame = CFrame.identity
		p.Parent = folder
		worldAnchor = p
	end
	return worldAnchor :: BasePart
end
type BeamSeg = { a0: Attachment, a1: Attachment, beam: Beam, w0: number, w1: number, f: number, ph: number, amp: number }
local function beamSeg(c1: Color3, c2: Color3, w0: number, w1: number, glow: boolean, amp: number): BeamSeg
	local ap = anchorPart()
	local a0 = Instance.new("Attachment")
	a0.Parent = ap
	local a1 = Instance.new("Attachment")
	a1.Parent = ap
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Color = ColorSequence.new(c1, c2)
	b.Width0 = w0
	b.Width1 = w1
	b.Segments = 14
	b.FaceCamera = true
	b.LightEmission = glow and 1 or 0
	b.LightInfluence = glow and 0 or 0.35
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.15) })
	b.Parent = ap
	return { a0 = a0, a1 = a1, beam = b, w0 = w0, w1 = w1, f = 3 + math.random() * 5, ph = math.random() * 6.3, amp = amp }
end
local function killBeam(b: BeamSeg, fade: number)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / fade)
		b.beam.Transparency = NumberSequence.new(k)
		b.beam.Width0 = b.w0 * (1 - k * 0.6)
		b.beam.Width1 = b.w1 * (1 - k * 0.6)
		if k >= 1 then
			conn:Disconnect()
			b.beam:Destroy()
			b.a0:Destroy()
			b.a1:Destroy()
		end
	end)
end
-- 뼈대 짐승을 빔으로 그린다. place(t) → 몸 CFrame (nil 이면 끝), legs = 다리 뼈 번호 (박자에 맞춰 젓는다)
-- opt: per (뼈마다 빔 수), w (굵기), gold (금빛 빔 뼈 번호들), form (처음에 사방에서 모여든다 · 그 자리), amp (출렁임)
local function beamBeast(bones: { { Vector3 } }, place: (number) -> CFrame?, life: number, k: number, c1: Color3, c2: Color3, opt: any?): () -> ()
	local o = opt or {}
	local segs = {}
	for si in ipairs(bones) do
		for j = 1, o.per or 3 do
			local gold = o.gold and table.find(o.gold, si) ~= nil and j == 1
			local w = (o.w or 0.55) * k * (0.6 + math.random() * 0.7)
			local b = beamSeg(gold and (o.goldColor or BRUSH_GOLD) or c1, gold and WHITE or c2, w, w * (0.3 + math.random() * 0.5), gold or o.glow == true, (o.amp or 0.9) * k)
			table.insert(segs, { b = b, si = si, j = j, jit = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.35 })
		end
	end
	local t0 = os.clock()
	local done = false
	local conn
	local function finish()
		if done then
			return
		end
		done = true
		conn:Disconnect()
		for _, sg in ipairs(segs) do
			killBeam(sg.b, 0.35)
		end
	end
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local body = place(t)
		if not body or t > life then
			finish()
			return
		end
		for _, sg in ipairs(segs) do
			local bone = bones[sg.si]
			local a, b = bone[1], bone[2]
			if o.legs and table.find(o.legs, sg.si) then
				local sw = math.sin(t * (o.gallop or 16) + sg.si * 1.7) * 1.1
				b = b + V(0, math.max(0, math.sin(t * (o.gallop or 16) + sg.si)) * 0.6, sw)
			end
			local wob = V(math.sin(t * 9 + sg.j * 2 + sg.si), math.cos(t * 7 + sg.j * 3), 0) * 0.18
			local pa = body * ((a + sg.jit + wob) * k)
			local pb = body * ((b - sg.jit + wob) * k)
			if o.form and t < o.form then
				sg.fa = sg.fa or (body.Position + V((math.random() - 0.5) * 140, 30 + math.random() * 40, (math.random() - 0.5) * 140))
				sg.fb = sg.fb or (sg.fa + V((math.random() - 0.5) * 20, (math.random() - 0.5) * 20, (math.random() - 0.5) * 20))
				local q = t / o.form
				q = q * q * (3 - 2 * q)
				pa = sg.fa:Lerp(pa, q)
				pb = sg.fb:Lerp(pb, q)
			end
			sg.b.a0.Position = pa
			sg.b.a1.Position = pb
			sg.b.beam.CurveSize0 = math.sin(t * sg.b.f + sg.b.ph) * sg.b.amp
			sg.b.beam.CurveSize1 = math.cos(t * sg.b.f * 0.8 + sg.b.ph) * sg.b.amp
		end
	end)
	return finish
end

-- R 묵마천행: 먹 줄기가 쉬지 않고 말의 뼈대를 따라 긁고 엉키며 말을 그린다 (탄 사람 밑에서 함께 달린다)
local HORSE: { { Vector3 } } = {
	{ V(0, 0, 2.4), V(0, 0.3, -2.4) }, -- 등
	{ V(0, -0.9, 2), V(0, -0.8, -2) }, -- 배
	{ V(0, 0.3, -2.4), V(0, 2.2, -3.4) }, -- 목
	{ V(0, 2.2, -3.4), V(0, 1.4, -5) }, -- 머리
	{ V(0, 2.6, -3.1), V(0, 0.6, -2.0) }, -- 갈기
	{ V(0, 0.2, 2.4), V(0, -1.2, 4.4) }, -- 꼬리
	{ V(-0.8, -0.6, -1.9), V(-0.8, -3.3, -2.3) }, -- 앞다리
	{ V(0.8, -0.6, -1.9), V(0.8, -3.3, -1.5) },
	{ V(-0.8, -0.6, 1.9), V(-0.8, -3.3, 1.5) }, -- 뒷다리
	{ V(0.8, -0.6, 1.9), V(0.8, -3.3, 2.3) },
}
VFX.inkSteed = function(d)
	local model = d.m
	local root = typeof(model) == "Instance" and model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local big = d.big == true
	local k = big and 6.5 or 1.8 -- 3.99.52판: 5 → 6.5 (산만 한 천마)
	local life = d.life or 1.3
	local rootP = root :: BasePart
	local function bodyAt(t: number): CFrame?
		if not rootP.Parent then
			return nil
		end
		local look = rootP.CFrame.LookVector
		local flat = V(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 0, -1)
		-- 3.99.45판: 말은 늘 발밑 땅을 딛는다 (예전엔 몸 높이로 어림해 땅 아래로 꺼졌다). 다리 끝 = 몸 아래 3.3 × k
		local base
		local gy = groundY(rootP.Position, model)
		if big and not d.ride then
			base = rootP.Position + V(0, 18, 0) - flat * 8
		else
			base = V(rootP.Position.X, gy + 3.25 * k, rootP.Position.Z) + (d.ride and flat * 0.8 * k or V(0, 0, 0))
		end
		return CFrame.lookAt(base, base + flat) * CF(0, math.sin(t * 16) * 0.2 * k, 0)
	end
	-- 먹 획 빔 (뼈마다 셋, 갈기 · 머리는 금빛 하나)
	beamBeast(HORSE, bodyAt, life, k, INK2, INKEDGE, { per = 5, w = 0.7, gold = { 4, 5 }, legs = { 7, 8, 9, 10 }, form = d.form and 0.6 or nil, amp = 1.6 })
	-- 3.99.46판: 몸통을 가로지르며 엉킨 먹 획 열여덟 (뼈대 아무 두 점을 잇는 줄이 쉬지 않고 휘청인다)
	local tangle: { { Vector3 } } = {}
	for _ = 1, 18 do
		local b1, b2 = HORSE[math.random(1, 6)], HORSE[math.random(1, #HORSE)]
		table.insert(tangle, { b1[1]:Lerp(b1[2], math.random()), b2[1]:Lerp(b2[2], math.random()) })
	end
	beamBeast(tangle, bodyAt, life, k, INK2, INKEDGE, { per = 1, w = 0.45, gold = { 3, 11 }, form = d.form and 0.6 or nil, amp = 2.4 })
	-- 몸 둘레를 휘도는 먹 줄기 (꼬리는 짧게: 달려도 번지지 않게)
	inkSwirl(function()
		local b = bodyAt(os.clock())
		return b and b.Position or rootP.Position
	end, big and 14 or 8, 2.6 * k, 1.5 * k, life, { width = 0.5 * k, trail = 0.12, speed = 2.6, gold = true })
	local holder = piece(V(0.1, 0.1, 0.1), CF(rootP.Position), WHITE, 1)
	inkDrips(holder, big and 60 or 26, big and 4 or 1.8)
	local eyes = {}
	for _, sx in ipairs({ -1, 1 }) do
		table.insert(eyes, { piece(V(0.35, 0.25, 0.35) * k, CF(), BRUSH_GOLD, 0, Enum.PartType.Ball), sx })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local body = bodyAt(t)
		if not body or t > life then
			conn:Disconnect()
			Debris:AddItem(holder, 0.05)
			for _, e in ipairs(eyes) do
				fadeOut(e[1], 0.3)
			end
			inkBurst(rootP.Position - V(0, 1.5, 0), big and 22 or 11, big)
			return
		end
		holder.CFrame = body
		for _, e in ipairs(eyes) do
			e[1].CFrame = body * CF(V(e[2] * 0.45, 2.0, -4.3) * k)
		end
	end)
	Fx.flash(rootP.Position, BRUSH_GOLD, 18, 1.5, 0.3)
end
VFX.inkHoof = function(d)
	local g = ground(d.at)
	inkBurst(g + V(0, 0.5, 0), (d.radius or 6) * 1.5, false)
	shake(0.35)
end
VFX.inkRear = function(d)
	local g = ground(d.at)
	inkSwirl(function()
		return g + V(0, 1.5, 0)
	end, 16, (d.radius or 12) * 0.6, 4, 0.35, { width = 1.4, trail = 0.35, grow = true, gold = true })
	task.delay(0.3, function()
		inkBurst(g + V(0, 1, 0), (d.radius or 12) * 1.4, true)
		Fx.ring(g + V(0, 0.5, 0), BRUSH_GOLD, 3, (d.radius or 12) * 2.8, 0.5)
		shake(0.7)
	end)
end
-- G 혼돈묵해: 발밑에서 먹이 엉키며 바다처럼 번지고, 먹 촉수가 세 번 솟아 감아 들인다. 끝에 모든 먹이 한 점으로 모였다 터진다
VFX.inkSea = function(d)
	local g = ground(d.at) + V(0, 0.3, 0)
	local r = d.radius or 24
	local life = d.life or 2
	-- 바닥에 번지는 먹 (낮게 깔린 소용돌이)
	inkSwirl(function()
		return g
	end, 36, r * 1.05, 1.4, life, { width = 2.4, trail = 1.2, grow = true, speed = 0.7, drips = 40, gold = true })
	local stain = piece(V(0.2, 2, 2), CF(g) * CFrame.Angles(0, 0, math.rad(90)), INK2, 0.35, Enum.PartType.Cylinder)
	stain.Material = Enum.Material.SmoothPlastic
	tween(stain, 0.5, { Size = V(0.2, r * 2.4, r * 2.4) })
	task.delay(life, function()
		fadeOut(stain, 0.5)
	end)
end
VFX.inkTendrils = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + math.random() * 0.4
		local base = g + V(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85)
		-- 바깥에서 솟아 가운데로 휘어 들어오는 먹 촉수
		inkStroke(base, base + V(0, 16 + math.random() * 6, 0), 0.18, 2.2, 2.5, i % 4 == 0)
		task.delay(0.18, function()
			inkStroke(base + V(0, 19, 0), g + V(0, 2, 0), 0.25, 2, 5, false)
		end)
	end
	shake(0.35)
end
VFX.inkCore = function(d)
	local g = ground(d.at)
	local r = d.radius or 28
	local at = g + V(0, 4, 0)
	inkSwirl(function()
		return at
	end, 40, r * 1.0, 12, 0.5, { converge = true, width = 2.2, trail = 0.5, gold = true, speed = 1.8 })
	task.delay(0.42, function()
		inkBurst(at, r * 1.3, true)
		inkBurst(at + V(0, 5, 0), r * 0.8, true)
		Fx.ring(g + V(0, 0.5, 0), BRUSH_GOLD, 4, r * 2.8, 0.6)
		Fx.ring(g + V(0, 6, 0), PAPER, 4, r * 2.2, 0.5)
		Fx.flash(at, WHITE, r * 2.5, 5, 0.35)
		-- 3.99.52판: 터진 자리에서 먹 기둥이 하늘까지 꼬여 오른다
		inkSwirl(function()
			return g + V(0, 2, 0)
		end, 22, 6, 6, 1.1, { width = 2.6, trail = 0.9, speed = 2.2, rise = 80, gold = true })
		shake(1.6)
	end)
end
-- X 천지미분: 하늘을 휘감는 먹의 용 (줄기 수십 개가 한 몸으로 엉켜 굽이친다) 이 적에게 내리꽂힌다
VFX.inkDragonDive = function(d)
	local g = ground(d.at)
	local sky = g + V((math.random() - 0.5) * 80, 110, (math.random() - 0.5) * 80)
	for i = 1, 14 do
		inkStroke(sky + V((math.random() - 0.5) * 7, (math.random() - 0.5) * 7, (math.random() - 0.5) * 7), g + V(0, 1, 0), 0.24 + i * 0.01, i % 5 == 0 and 3.4 or 2.4, 14, i == 5 or i == 2 or i == 11)
	end
	task.delay(0.3, function()
		inkBurst(g + V(0, 1, 0), (d.radius or 8) * 1.8, true)
		-- 내리꽂힌 자리에 금빛으로 갈라진 땅 (번개처럼 꺾이며 뻗는다)
		for j = 1, 5 do
			local a = j / 5 * math.pi * 2 + math.random() * 0.5
			local p0 = g + V(0, 0.3, 0)
			for _ = 1, 3 do
				local p1 = p0 + V(math.cos(a) * 4, 0, math.sin(a) * 4)
				a += (math.random() - 0.5) * 1.2
				local seg = piece(V(0.35, 0.12, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), BRUSH_GOLD, 0)
				seg.Material = Enum.Material.Neon
				task.delay(0.9, function()
					fadeOut(seg, 0.5)
				end)
				p0 = p1
			end
		end
		shake(0.5)
	end)
end
VFX.inkHeaven = function(d)
	local g = ground(d.at)
	local r = d.radius or 40
	inkSwirl(function()
		return g + V(0, 14, 0)
	end, 48, r * 1.15, 34, d.life or 2.2, { width = 3.2, trail = 1.4, speed = 0.55, gold = true, drips = 60 })
	-- 3.99.52판: 하늘을 덮는 먹구름 (높이 70 에서 넓게 휘도는 두꺼운 획) 과 그 아래로 내리는 먹비
	inkSwirl(function()
		return g + V(0, 72, 0)
	end, 40, r * 2.2, 8, d.life or 2.2, { width = 6, trail = 2, speed = 0.3, drips = 120 })
	local rain = piece(V(r * 3, 1, r * 3), CF(g + V(0, 70, 0)), WHITE, 1)
	local e = inkDrips(rain, 0, 2.4)
	e.Rate = 120
	e.Speed = NumberRange.new(40, 60)
	e.EmissionDirection = Enum.NormalId.Bottom
	task.delay(d.life or 2.2, function()
		e.Enabled = false
		Debris:AddItem(rain, 2)
	end)
end

------------------------------------------------------------------------
function ForgeFx.init(o: any)
	opts = o or {}
end

------------------------------------------------------------------------
-- 3.99.41판 빛 줄기 도구 (먹 줄기 엔진을 빛깔마다): 붓끝 · 휘몰아치는 획 · 소용돌이 · 뱀 · 짐승 뼈대
------------------------------------------------------------------------
local calligraphy: (Vector3, string, number) -> ()
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"
local TEX_SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function gBrush(width: number, life: number, c1: Color3, c2: Color3, glow: boolean): Brush
	local b = brush(width, life, c1, glow)
	b.tr.Color = ColorSequence.new(c1, c2)
	if glow then
		b.tr.LightEmission = 1
		b.tr.LightInfluence = 0
	end
	return b
end
local function gStroke(from: Vector3, to: Vector3, time: number, width: number, wave: number, c1: Color3, c2: Color3, glow: boolean?, life: number?)
	local b = gBrush(width, life or 0.45, c1, c2, glow ~= false)
	local dir = to - from
	local side = dir.Magnitude > 0.01 and dir.Unit:Cross(V(0, 1, 0)) or V(1, 0, 0)
	if side.Magnitude < 0.01 then
		side = V(1, 0, 0)
	end
	side = side.Unit
	local ph = math.random() * 6.3
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / time)
		local p = from:Lerp(to, k) + side * math.sin(k * math.pi * 2.5 + ph) * wave * (1 - k * 0.6) + V(0, math.sin(k * math.pi) * wave * 0.5, 0)
		b.p.CFrame = CF(p) * CFrame.Angles(k * 6, ph, 0)
		if k >= 1 then
			conn:Disconnect()
			dropBrush(b, life or 0.45)
		end
	end)
end
local function gEmit(at: Vector3, tex: string, c1: Color3, c2: Color3, n: number, size: number, speed: number, life: number, light: number?, accel: Vector3?)
	local holder = piece(V(0.1, 0.1, 0.1), CF(at), WHITE, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = tex
	e.Color = ColorSequence.new(c1, c2)
	e.LightEmission = light or 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(life * 0.6, life)
	e.Rate = 0
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = accel or V(0, 2, 0)
	e.Drag = 1.5
	e.Parent = holder
	e:Emit(n)
	Debris:AddItem(holder, life + 0.2)
end
local function gSwirl(center: () -> Vector3, n: number, r: number, h: number, life: number, c1: Color3, c2: Color3, opt: any?)
	local o = opt or {}
	local list = {}
	for i = 1, n do
		local alt = o.c3 and i % 4 == 0
		local b = gBrush((o.width or 0.6) * (0.6 + math.random() * 0.8), o.trail or 0.5, alt and o.c3 or c1, c2, o.glow ~= false)
		table.insert(list, { b = b, f1 = 1.2 + math.random() * 2.4, f2 = 1.5 + math.random() * 3, f3 = 0.9 + math.random() * 2.2, p1 = math.random() * 6.3, p2 = math.random() * 6.3, p3 = math.random() * 6.3, rk = 0.55 + math.random() * 0.6 })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local c = center()
		if t > life then
			conn:Disconnect()
			for _, sx in ipairs(list) do
				dropBrush(sx.b, o.trail or 0.5)
			end
			return
		end
		local k = t / life
		local rr = r * (o.converge and (1 - 0.85 * k * k) or 1) * (o.grow and math.min(1, t / 0.25) or 1) * (o.expand and (0.2 + k) or 1)
		for _, sx in ipairs(list) do
			local a = t * sx.f1 * (o.speed or 1) + sx.p1
			local x = math.cos(a) * rr * sx.rk + math.sin(t * sx.f3 + sx.p3) * rr * 0.2
			local z = math.sin(a) * rr * sx.rk + math.cos(t * sx.f2 + sx.p2) * rr * 0.2
			local y = (o.flat and 0.3 or math.sin(t * sx.f2 + sx.p2) * h * 0.5) + (o.rise and k * o.rise or 0)
			sx.b.p.CFrame = CF(c + V(x, y, z)) * CFrame.Angles(t * sx.f3, a, 0)
		end
	end)
end
-- 뱀 / 용: 머리가 path(u) 를 따라가고 몸 줄기 n개가 조금씩 늦게 따라간다 (굽이친다)
local function gSerpent(path: (number) -> Vector3, time: number, n: number, width: number, c1: Color3, c2: Color3, lag: number?)
	local list = {}
	for i = 1, n do
		table.insert(list, { b = gBrush(width * (1 - (i - 1) / n * 0.6), 0.35, i == 1 and c2 or c1, c2, true), d = (i - 1) * (lag or 0.035), o = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * width })
	end
	local t0 = os.clock()
	local total = time + n * (lag or 0.035)
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > total then
			conn:Disconnect()
			for _, sx in ipairs(list) do
				dropBrush(sx.b, 0.35)
			end
			return
		end
		for i, sx in ipairs(list) do
			local u = math.clamp((t - sx.d) / time, 0, 1)
			local w = math.sin(t * 14 + i * 0.7) * width * 0.4
			sx.b.p.CFrame = CF(path(u) + sx.o + V(w, w * 0.5, 0)) * CFrame.Angles(t * 5, i, 0)
		end
	end)
end
-- 빛 줄기 짐승: 뼈대 (선분들) 를 따라 줄기가 쉬지 않고 긁어 짐승을 그린다. place() 가 몸의 자리 (CFrame) 를 준다
local function gBeast(bones: { { Vector3 } }, place: (number) -> CFrame?, life: number, k: number, c1: Color3, c2: Color3, per: number?, legSwing: { number }?)
	-- 3.99.42판: 빔으로 (달려도 번지지 않는다)
	beamBeast(bones, place, life, k, c1, c2, { per = per or 3, legs = legSwing, glow = true, w = 0.45, amp = 0.6, gallop = 18 })
end
local function gClaw(at: Vector3, dir: Vector3, size: number, c1: Color3, c2: Color3, n: number?)
	local right = V(-dir.Z, 0, dir.X)
	local m = n or 4
	for i = 1, m do
		local off = right * ((i - (m + 1) / 2) * size * 0.28)
		local from = at + off + V(0, size * 0.7, 0) - dir * size * 0.4
		local to = at + off * 1.3 + V(0, -size * 0.2, 0) + dir * size * 0.6
		gStroke(from, to, 0.12, size * 0.16, size * 0.08, c1, c2, true, 0.35)
	end
end

------------------------------------------------------------------------
-- 🕸 천잠사수: 하늘누에의 실 (가늘고 빛나는 흰 금빛 실)
------------------------------------------------------------------------
local SILK, SILK2, SILK3 = Color3.fromRGB(235, 242, 255), Color3.fromRGB(255, 225, 160), Color3.fromRGB(150, 170, 220)
VFX.silkShot = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local dir = d.dir :: Vector3
	local len = d.length or 24
	local right = V(-dir.Z, 0, dir.X)
	for i = 1, 6 do
		local to = from + dir * len + right * ((i - 3.5) * 1.8) + V(0, (math.random() - 0.5) * 3, 0)
		gStroke(from, to, 0.16 + i * 0.01, 0.18, 0.6, SILK, SILK2, true, 0.6)
	end
	gEmit(from + dir * len * 0.5, TEX_SPARK, SILK, SILK2, 14, 0.5, 6, 0.6)
end
VFX.silkBind = function(d)
	local at = d.at + V(0, 2.5, 0)
	gSwirl(function()
		return at
	end, 10, (d.radius or 5) * 0.9, 4, 0.4, SILK, SILK2, { width = 0.18, trail = 0.5, converge = true, speed = 2 })
	task.delay(0.38, function()
		-- 당겨 끊어지는 실: 사방으로 튀는 가는 획
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			gStroke(at, at + V(math.cos(a) * 7, (math.random() - 0.5) * 4, math.sin(a) * 7), 0.12, 0.2, 0.3, SILK, SILK2, true, 0.4)
		end
		gEmit(at, TEX_SPARK, SILK2, SILK, 16, 0.6, 10, 0.5)
		pcall(Fx.sound, "swing", 0.6, 1.4, at)
	end)
end
-- 거미줄: 가운데에서 바깥으로 뻗는 실 열둘 + 둘레를 감는 고리 셋
local function web(g: Vector3, r: number, life: number, tilt: number?)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		gStroke(g, g + V(math.cos(a) * r, tilt and math.sin(a) * tilt or 0, math.sin(a) * r), 0.16, 0.16, 0.2, SILK, SILK2, true, life)
	end
	for ring = 1, 3 do
		local rr = r * ring / 3.4
		local b = gBrush(0.14, life, SILK, SILK2, true)
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local k = math.min(1, (os.clock() - t0) / 0.3)
			local a = k * math.pi * 2
			b.p.CFrame = CF(g + V(math.cos(a) * rr, tilt and math.sin(a) * tilt * ring / 3.4 or 0, math.sin(a) * rr))
			if k >= 1 then
				conn:Disconnect()
				dropBrush(b, life)
			end
		end)
	end
end
VFX.silkWeb = function(d)
	local g = ground(d.at) + V(0, 0.4, 0)
	web(g, d.radius or 13, d.life or 0.6)
end
VFX.silkSnap = function(d)
	local g = ground(d.at) + V(0, 1, 0)
	local r = d.radius or 14
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		gStroke(g + V(math.cos(a) * r, 0, math.sin(a) * r), g + V(0, 2, 0), 0.14, 0.2, 0.4, SILK, SILK2, true, 0.35)
	end
	task.delay(0.15, function()
		gEmit(g + V(0, 2, 0), TEX_SPARK, SILK2, SILK, 30, 0.7, 14, 0.6)
		Fx.flash(g + V(0, 2, 0), SILK2, r * 2, 2, 0.2)
		shake(0.4)
	end)
end
VFX.silkDome = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local life = d.life or 1.5
	-- 땅에서 하늘로 솟는 실 기둥 열여섯, 꼭대기에서 엮이는 그물 지붕
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local base = g + V(math.cos(a) * r, 0, math.sin(a) * r)
		gStroke(base, g + V(0, r * 0.9, 0), 0.3, 0.2, 1.5, SILK, SILK2, true, life)
	end
	task.delay(0.3, function()
		web(g + V(0, r * 0.9, 0), r * 0.7, life - 0.3, 3)
	end)
	gSwirl(function()
		return g + V(0, r * 0.5, 0)
	end, 10, r * 0.9, r * 0.6, life, SILK, SILK2, { width = 0.15, trail = 0.9, speed = 0.5 })
end
VFX.silkCut = function(d)
	local at = d.at + V(0, 2.5, 0)
	local a = math.random() * math.pi
	local dir = V(math.cos(a), 0, math.sin(a))
	gStroke(at - dir * 12 + V(0, 3, 0), at + dir * 12 - V(0, 2, 0), 0.1, 0.25, 0.2, SILK, SILK2, true, 0.35)
	gStroke(at + dir:Cross(V(0, 1, 0)) * 12 + V(0, 2, 0), at - dir:Cross(V(0, 1, 0)) * 12, 0.1, 0.25, 0.2, SILK2, SILK, true, 0.35)
	gEmit(at, TEX_SPARK, SILK, SILK2, 10, 0.5, 8, 0.4)
end
VFX.silkCollapse = function(d)
	local g = ground(d.at) + V(0, 3, 0)
	local r = d.radius or 18
	gSwirl(function()
		return g
	end, 24, r * 1.2, r * 0.8, 0.45, SILK, SILK2, { width = 0.25, trail = 0.4, converge = true, speed = 2.2, c3 = SILK3 })
	task.delay(0.42, function()
		for i = 1, 20 do
			local a = i / 20 * math.pi * 2
			gStroke(g, g + V(math.cos(a) * r * 1.4, (math.random() - 0.3) * r * 0.6, math.sin(a) * r * 1.4), 0.18, 0.3, 0.6, SILK, SILK2, true, 0.5)
		end
		gEmit(g, TEX_SPARK, SILK2, SILK, 50, 0.9, 20, 0.8)
		Fx.ring(ground(d.at) + V(0, 0.5, 0), SILK2, 3, r * 2.4, 0.5)
		Fx.flash(g, SILK, r * 2.4, 4, 0.3)
		shake(1)
	end)
end

------------------------------------------------------------------------
-- 🐍 만독천수: 독사 (빛나는 초록 · 보라 줄기) · 독안개 (입자) · 독꽃
------------------------------------------------------------------------
local VENOM, VENOM2, VENOMD = Color3.fromRGB(150, 255, 90), Color3.fromRGB(180, 90, 255), Color3.fromRGB(30, 20, 40)
local function venomFog(at: Vector3, r: number, life: number, n: number)
	gEmit(at, TEX_SMOKE, VENOM:Lerp(VENOMD, 0.3), VENOM2:Lerp(VENOMD, 0.5), n, r * 0.7, r * 0.5, life, 0.25, V(0, 1, 0))
end
VFX.venomSnake = function(d)
	local from = (d.from :: Vector3) + V(0, 2.2, 0)
	local dir = d.dir :: Vector3
	local len = d.length or 24
	local right = V(-dir.Z, 0, dir.X)
	for s = -1, 1 do
		local ph = s * 1.3
		gSerpent(function(u)
			return from + dir * len * u + right * (math.sin(u * math.pi * 4 + ph) * 2.2 + s * 1.5) + V(0, math.sin(u * math.pi) * 1.5, 0)
		end, 0.32, 8, 0.9, s == 0 and VENOM2 or VENOM, VENOM:Lerp(WHITE, 0.4), 0.025)
	end
end
VFX.venomBurst = function(d)
	local at = d.at + V(0, 2, 0)
	venomFog(at, d.radius or 8, 1.4, 30)
	gEmit(at, TEX_SPARK, VENOM, VENOM2, 24, 0.7, 14, 0.6)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		gStroke(at, at + V(math.cos(a) * 8, math.random() * 4, math.sin(a) * 8), 0.18, 0.6, 1, VENOM, VENOM2, true, 0.4)
	end
	pcall(Fx.sound, "splash", 0.6, 0.7, at)
	shake(0.35)
end
VFX.venomMist = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	local r = d.radius or 12
	local life = d.life or 1.3
	venomFog(g, r, life + 0.6, 50)
	gSwirl(function()
		return g
	end, 12, r * 0.85, 2, life, VENOM, VENOM2, { width = 0.7, trail = 0.7, speed = 1.3, c3 = VENOM2 })
end
VFX.venomPulse = function(d)
	local g = ground(d.at) + V(0, 1.5, 0)
	local r = d.radius or 12
	gSwirl(function()
		return g
	end, 14, r, 1, 0.35, VENOM, VENOM2, { width = 0.8, trail = 0.35, converge = true, speed = 2.4 })
	venomFog(g, r * 0.7, 0.9, 16)
end
VFX.venomSea = function(d)
	local g = ground(d.at) + V(0, 0.5, 0)
	local r = d.radius or 24
	local life = d.life or 1.9
	local pool = piece(V(0.2, 2, 2), CF(g - V(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), VENOMD, 0.25, Enum.PartType.Cylinder)
	pool.Material = Enum.Material.SmoothPlastic
	tween(pool, 0.4, { Size = V(0.2, r * 2, r * 2) })
	task.delay(life, function()
		fadeOut(pool, 0.5)
	end)
	gSwirl(function()
		return g
	end, 26, r * 0.95, 0.6, life, VENOM, VENOM2, { width = 1.2, trail = 1, grow = true, speed = 0.7, flat = true, c3 = VENOM2 })
	for _ = 1, 4 do
		task.delay(math.random() * life * 0.8, function()
			venomFog(g + V((math.random() - 0.5) * r, 1, (math.random() - 0.5) * r), r * 0.4, 1, 10)
		end)
	end
end
VFX.venomFang = function(d)
	local g = ground(d.at)
	local base = g + V((math.random() - 0.5) * 10, -1, (math.random() - 0.5) * 10)
	local top = g + V(0, 9, 0)
	gSerpent(function(u)
		if u < 0.6 then
			return base:Lerp(top, u / 0.6)
		end
		return top:Lerp(g + V(0, 1.5, 0), (u - 0.6) / 0.4)
	end, 0.3, 7, 1, VENOM, VENOM2, 0.02)
	task.delay(0.3, function()
		gEmit(g + V(0, 1.5, 0), TEX_SPARK, VENOM, VENOM2, 12, 0.6, 9, 0.4)
		venomFog(g + V(0, 1.5, 0), 4, 0.8, 8)
	end)
end
VFX.venomBloom = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	-- 땅에서 솟는 독꽃: 꽃잎 열둘 (휘어 오르는 줄기) 이 벌어졌다가 가운데에서 터진다
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local tip = g + V(math.cos(a) * r * 0.8, r * 0.6, math.sin(a) * r * 0.8)
		gSerpent(function(u)
			local mid = g + V(math.cos(a) * r * 0.25, r * 0.5, math.sin(a) * r * 0.25)
			if u < 0.5 then
				return g:Lerp(mid, u * 2)
			end
			return mid:Lerp(tip, (u - 0.5) * 2)
		end, 0.4, 5, 1.6, i % 2 == 0 and VENOM2 or VENOM, VENOM:Lerp(WHITE, 0.5), 0.03)
	end
	task.delay(0.5, function()
		venomFog(g + V(0, 4, 0), r, 1.6, 60)
		gEmit(g + V(0, 4, 0), TEX_SPARK, VENOM, VENOM2, 60, 1, 26, 0.9)
		Fx.ring(g + V(0, 0.5, 0), VENOM, 3, r * 2.4, 0.5)
		Fx.flash(g + V(0, 5, 0), VENOM, r * 2.4, 4, 0.35)
		pcall(Fx.sound, "splash", 0.9, 0.5, g)
		shake(1.1)
	end)
end
VFX.venomCloud = function(d)
	local at = d.at + V(0, 1.5, 0)
	venomFog(at, d.radius or 9, 1.1, 22)
	gSwirl(function()
		return at
	end, 8, (d.radius or 9) * 0.8, 1.5, 0.35, VENOM, VENOM2, { width = 0.6, trail = 0.3, converge = true, speed = 2 })
end

------------------------------------------------------------------------
-- 👻 귀화백골장: 푸른 귀화 (빛 줄기 + 불 입자) · 망자의 손 (빛으로 그린 손가락) · 해골
------------------------------------------------------------------------
local GHOST, GHOST2, GHOSTD = Color3.fromRGB(120, 230, 255), Color3.fromRGB(235, 250, 255), Color3.fromRGB(10, 26, 34)
local function specterFlame(at: Vector3, size: number, life: number)
	gEmit(at, TEX_FIRE, GHOST, GHOST2, math.floor(10 + size * 4), size, size * 1.6, life, 1, V(0, size * 3, 0))
end
VFX.specterFire = function(d)
	local at = ground(d.at) + V(0, 2, 0)
	local from = (d.from :: Vector3) + V(0, 3.5, 0)
	-- 귀화가 휘어 날아든다 (꼬리를 끄는 혼)
	gSerpent(function(u)
		local mid = from:Lerp(at, 0.5) + V(0, 6, 0)
		local a = from:Lerp(mid, u)
		local b = mid:Lerp(at, u)
		return a:Lerp(b, u)
	end, 0.22, 6, d.big and 1.6 or 0.9, GHOST, GHOST2, 0.02)
	task.delay(0.22, function()
		specterFlame(at, d.big and 3.5 or 2, 0.7)
		gSwirl(function()
			return at
		end, 6, d.big and 5 or 3, 3, 0.5, GHOST, GHOST2, { width = 0.4, trail = 0.4, rise = 4 })
		if d.big then
			Fx.flash(at, GHOST, 26, 3, 0.3)
			shake(0.5)
		end
	end)
end
local function specterHand(at: Vector3)
	-- 손가락 다섯이 땅에서 솟아 움켜쥔다
	for f = -2, 2 do
		local base = at + V(f * 0.55, -0.5, 0)
		local tip = at + V(f * 0.3, 4.2 - math.abs(f) * 0.4, -0.4)
		gStroke(base, tip, 0.14, 0.32, 0.25, GHOST2, GHOST, true, 0.45)
		task.delay(0.15, function()
			gStroke(tip, at + V(f * 0.15, 2.4, -1.4), 0.12, 0.28, 0.1, GHOST2, GHOST, true, 0.35)
		end)
	end
end
VFX.specterHands = function(d)
	if d.length then
		local from, dir = d.from :: Vector3, d.dir :: Vector3
		for i = 1, 6 do
			task.delay(i * 0.04, function()
				specterHand(ground(from + dir * (d.length * i / 6)) + V((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2))
			end)
		end
	else
		local g = ground(d.at)
		specterHand(g + V(-1, 0, 0))
		specterHand(g + V(1, 0, 0.5))
		specterFlame(g + V(0, 1, 0), 1.6, 0.5)
	end
end
VFX.specterCircle = function(d)
	local g = ground(d.at) + V(0, 0.4, 0)
	local r = d.radius or 22
	local disk = piece(V(0.2, r * 2, r * 2), CF(g - V(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), GHOSTD, 0.3, Enum.PartType.Cylinder)
	disk.Material = Enum.Material.SmoothPlastic
	task.delay(1.6, function()
		fadeOut(disk, 0.4)
	end)
	-- 둘레를 도는 혼 줄기와 바깥의 귀화 여덟
	gSwirl(function()
		return g
	end, 18, r * 0.95, 1, 1.8, GHOST, GHOST2, { width = 0.6, trail = 0.8, flat = true, speed = 0.9 })
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		specterFlame(g + V(math.cos(a) * r * 0.9, 1, math.sin(a) * r * 0.9), 2, 1.4)
	end
end
-- 빛 줄기로 그린 해골 (둥근 머리 · 눈구멍 둘 · 턱) 이 떠올랐다가 터진다
VFX.specterSkull = function(d)
	local g = ground(d.at)
	local r = d.radius or 24
	local c = g + V(0, 9, 0)
	local s = r * 0.32
	local head: { { Vector3 } } = {}
	for i = 0, 11 do
		local a1, a2 = i / 12 * math.pi * 2, (i + 1) / 12 * math.pi * 2
		table.insert(head, { V(math.cos(a1) * s, math.sin(a1) * s * 0.9 + s * 0.3, 0), V(math.cos(a2) * s, math.sin(a2) * s * 0.9 + s * 0.3, 0) })
	end
	table.insert(head, { V(-s * 0.55, s * 0.3, 0), V(-s * 0.2, s * 0.1, 0) })
	table.insert(head, { V(s * 0.55, s * 0.3, 0), V(s * 0.2, s * 0.1, 0) })
	table.insert(head, { V(-s * 0.5, -s * 0.55, 0), V(s * 0.5, -s * 0.55, 0) })
	local cam = workspace.CurrentCamera
	gBeast(head, function(t)
		local look = cam and (cam.CFrame.Position - c) or V(0, 0, 1)
		return t < 0.5 and CFrame.lookAt(c, c + V(look.X, 0, look.Z)) or nil
	end, 0.5, 1, GHOST2, GHOST, 2)
	specterFlame(c + V(-s * 0.4, s * 0.2, 0), 2, 0.6)
	specterFlame(c + V(s * 0.4, s * 0.2, 0), 2, 0.6)
	task.delay(0.5, function()
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			specterFlame(g + V(math.cos(a) * r * 0.7, 1, math.sin(a) * r * 0.7), 2.4, 0.8)
			gStroke(c, g + V(math.cos(a) * r, 0.5, math.sin(a) * r), 0.22, 0.8, 2, GHOST, GHOST2, true, 0.4)
		end
		Fx.ring(g + V(0, 0.5, 0), GHOST, 4, r * 2.2, 0.5)
		Fx.flash(c, GHOST, r * 2.2, 5, 0.4)
		shake(1.2)
	end)
end

------------------------------------------------------------------------
-- 혼돈개천권 먹 매듭 (패시브) · 혼돈화신 (몸을 휘감는 먹)
------------------------------------------------------------------------
VFX.inkKnot = function(d)
	local at = d.at + V(0, 2, 0)
	inkSwirl(function()
		return at
	end, 10, (d.radius or 11) * 0.7, 3, 0.3, { converge = true, width = 1.1, trail = 0.3, gold = true, speed = 2.4 })
	task.delay(0.28, function()
		inkBurst(at, (d.radius or 11) * 0.8, false)
	end)
end
local auraOn: { [Model]: boolean } = {}
local function inkAvatar(model: Model)
	if auraOn[model] then
		return
	end
	auraOn[model] = true
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		auraOn[model] = nil
		return
	end
	local function alive(): boolean
		return model.Parent ~= nil and model:GetAttribute("Twilight") == true and model:GetAttribute("Style") == "hondon"
	end
	-- 화신이 되는 순간: 사방의 먹이 0.3초 만에 몸으로 감겨 들고 하늘에 「化身」
	inkSwirl(function()
		return root.Position
	end, 24, 14, 6, 0.35, { converge = true, width = 1.1, trail = 0.3, gold = true, speed = 3.5 })
	task.delay(0.33, function()
		inkBurst(root.Position, 9, true)
	end)
	calligraphy(root.Position + V(0, 30, 0), "化身", 1.8)
	task.spawn(function()
		task.wait(0.3)
		while alive() do
			-- 몸을 빠르게 휘감아 오르는 먹 줄기 (아래에서 위로 감기며 돈다)
			inkSwirl(function()
				return root.Position - V(0, 2.5, 0)
			end, 14, 2.3, 1, 0.55, { width = 0.55, trail = 0.3, gold = true, speed = 3.6, rise = 5.5 })
			task.wait(0.45)
		end
		auraOn[model] = nil
	end)
end
function ForgeFx.watchAvatar(model: Model)
	local function check()
		if model:GetAttribute("Twilight") == true and model:GetAttribute("Style") == "hondon" then
			inkAvatar(model)
		end
		if model:GetAttribute("Twilight") == true and model:GetAttribute("Style") == "geukphoenix" then
			local fn = (ForgeFx :: any).phoenixAvatar
			if fn then
				pcall(fn, model)
			end
		end
	end
	model:GetAttributeChangedSignal("Twilight"):Connect(check)
	check()
	-- 3.99.72판 평소의 기운 (권법을 바꾸면 따라 바뀐다)
	local function idle()
		local fn = (ForgeFx :: any).idleAura
		if fn then
			pcall(fn, model)
		end
	end
	model:GetAttributeChangedSignal("Style"):Connect(idle)
	idle()
end

------------------------------------------------------------------------
-- 사신천왕권 (다시): 빛 줄기로 그린 네 신수. 백호 (E) · 주작 둘 (R) · 청룡 (G) · 넷이 함께 (X) · 사신진 (패시브)
------------------------------------------------------------------------
local TIGER, TIGER2 = Color3.fromRGB(245, 248, 255), Color3.fromRGB(150, 200, 255)
local BIRD, BIRD2 = Color3.fromRGB(255, 110, 50), Color3.fromRGB(255, 225, 120)
local AZURE, AZURE2 = Color3.fromRGB(80, 170, 255), Color3.fromRGB(200, 245, 255)
local TURTLE, TURTLE2 = Color3.fromRGB(70, 60, 110), Color3.fromRGB(150, 255, 210)
local TIGER_BONES: { { Vector3 } } = {
	{ V(0, 0, 2.6), V(0, 0.2, -2.4) }, { V(0, -0.6, 2.2), V(0, -0.5, -2.2) },
	{ V(0, 0.2, -2.4), V(0, 0.9, -3.4) }, { V(-0.6, 1.0, -3.3), V(0.6, 1.0, -3.3) }, { V(0, 0.9, -3.4), V(0, 0.2, -4.4) },
	{ V(0, 0.2, 2.6), V(0, 1.6, 4.6) },
	{ V(-0.7, -0.4, -2), V(-0.7, -2.6, -2.4) }, { V(0.7, -0.4, -2), V(0.7, -2.6, -1.6) },
	{ V(-0.7, -0.4, 2), V(-0.7, -2.6, 1.6) }, { V(0.7, -0.4, 2), V(0.7, -2.6, 2.4) },
}
local function sashinLightDash(d)
	local pts = d.pts
	if not pts or #pts < 2 then
		return
	end
	local a, b = pts[1], pts[#pts]
	local dir = (b - a)
	dir = V(dir.X, 0, dir.Z).Magnitude > 0.1 and V(dir.X, 0, dir.Z).Unit or V(0, 0, -1)
	local T0 = (d.cut or 0) + (d.charge or 0.25)
	local run = 0.35
	gBeast(TIGER_BONES, function(t)
		local u = math.clamp((t - T0) / run, 0, 1)
		if t > T0 + run + 0.25 then
			return nil
		end
		local p = a:Lerp(b, u) + V(0, 1.2, 0)
		return CFrame.lookAt(p, p + dir) * CF(0, math.abs(math.sin(t * 14)) * 0.6, 0)
	end, T0 + run + 0.3, 1.5, TIGER, TIGER2, 3, { 7, 8, 9, 10 })
	task.delay(T0, function()
		local n = 6
		for i = 1, n do
			task.delay(i * run / n, function()
				gClaw(a:Lerp(b, i / n) + V(0, 1, 0), dir, 4.5, TIGER, TIGER2, 4)
			end)
		end
	end)
end
local function phoenix(path: (number) -> Vector3, time: number, side: number)
	-- 몸 줄기 (불꽃 꼬리) + 날개 획 (날갯짓)
	gSerpent(path, time, 7, 1.2, BIRD, BIRD2, 0.03)
	local t0 = os.clock()
	local wings = { gBrush(0.9, 0.35, BIRD, BIRD2, true), gBrush(0.9, 0.35, BIRD, BIRD2, true) }
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local u = math.min(1, t / time)
		local p = path(u)
		local p2 = path(math.min(1, u + 0.02))
		local fwd = (p2 - p).Magnitude > 0.01 and (p2 - p).Unit or V(0, 0, -1)
		local right = fwd:Cross(V(0, 1, 0))
		local flap = math.sin(t * 22) * 2.4
		for wi, w in ipairs(wings) do
			local sx = wi == 1 and 1 or -1
			w.p.CFrame = CF(p + right * sx * 3.6 + V(0, flap, 0) - fwd * 1.2)
		end
		if u >= 1 then
			conn:Disconnect()
			for _, w in ipairs(wings) do
				dropBrush(w, 0.35)
			end
		end
	end)
end
local function sashinTwinDiscs(d)
	local from, dir = d.from, d.dir
	if not from or not dir then
		return
	end
	dir = V(dir.X, 0, dir.Z).Magnitude > 0.01 and V(dir.X, 0, dir.Z).Unit or V(0, 0, -1)
	local right = V(-dir.Z, 0, dir.X)
	local dist, swing, time = d.dist or 30, d.swing or 9, math.max(0.2, d.time or 0.6)
	for _, sx in ipairs({ 1, -1 }) do
		phoenix(function(u)
			return from + V(0, 3, 0) + dir * dist * u + right * sx * math.sin(u * math.pi) * swing
		end, time, sx)
	end
	task.delay(time, function()
		local at = from + dir * dist + V(0, 2, 0)
		gEmit(at, TEX_FIRE, BIRD, BIRD2, 40, 3, 18, 0.7, 1, V(0, 6, 0))
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			gStroke(at, at + V(math.cos(a) * 10, math.random() * 5, math.sin(a) * 10), 0.2, 1, 1.5, BIRD, BIRD2, true, 0.4)
		end
		shake(0.5)
	end)
end
local function sashinOnepunch(d)
	local r = d.m and d.m:FindFirstChild("HumanoidRootPart")
	local from = d.from or (r and r.Position)
	if not from then
		return
	end
	local dir = d.dir or (r and r.CFrame.LookVector) or V(0, 0, -1)
	dir = V(dir.X, 0, dir.Z).Magnitude > 0.01 and V(dir.X, 0, dir.Z).Unit or V(0, 0, -1)
	local range = d.range or 54
	local delay = d.delay or 1
	-- 모으는 동안: 몸 둘레를 감아 오르는 푸른 용 줄기
	gSwirl(function()
		return from + V(0, 1, 0)
	end, 12, 4, 3, delay, AZURE, AZURE2, { width = 0.9, trail = 0.5, rise = 6, speed = 1.8 })
	task.delay(delay, function()
		-- 지르는 순간: 거대한 청룡이 앞으로 솟구쳐 휩쓴다 (줄기 서른 개가 한 몸)
		local right = V(-dir.Z, 0, dir.X)
		gSerpent(function(u)
			return from + V(0, 3, 0) + dir * range * u + right * math.sin(u * math.pi * 3) * 5 + V(0, math.sin(u * math.pi) * 9, 0)
		end, 0.55, 30, 3.2, AZURE, AZURE2, 0.012)
		for i = 1, 3 do
			gSerpent(function(u)
				return from + V(0, 3, 0) + dir * range * u + right * (math.sin(u * math.pi * 3 + i) * 7) + V(0, math.sin(u * math.pi) * (6 + i * 2), 0)
			end, 0.6, 8, 1.2, AZURE2, WHITE, 0.02)
		end
		task.delay(0.5, function()
			local at = from + dir * range + V(0, 3, 0)
			gEmit(at, TEX_SPARK, AZURE, AZURE2, 60, 1.2, 24, 0.8)
			Fx.flash(at, AZURE, 40, 4, 0.35)
		end)
		shake(1)
	end)
end
local GOD = { { TIGER, TIGER2 }, { BIRD, BIRD2 }, { AZURE, AZURE2 }, { TURTLE, TURTLE2 } }
local function sashinStorm(d)
	local r = d.m and d.m:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local dur = d.dur or 2.4
	local c = r.Position
	-- 네 신수의 빛 줄기 고리가 하늘을 돌며 차례로 내리꽂힌다
	for q = 1, 4 do
		local col = GOD[q]
		gSwirl(function()
			return c + V(0, 22 + q * 3, 0)
		end, 10, 14 + q * 3, 4, dur, col[1], col[2], { width = 1.4, trail = 0.6, speed = 0.8 + q * 0.15 })
	end
	local n = math.floor(dur / 0.3)
	for i = 1, n do
		task.delay(0.3 + i * 0.3, function()
			local col = GOD[(i - 1) % 4 + 1]
			local a = math.random() * math.pi * 2
			local at = ground(c + V(math.cos(a) * math.random() * 26, 0, math.sin(a) * math.random() * 26))
			gSerpent(function(u)
				return (c + V(0, 26, 0)):Lerp(at + V(0, 1, 0), u)
			end, 0.22, 8, 1.8, col[1], col[2], 0.015)
			task.delay(0.22, function()
				gEmit(at + V(0, 1, 0), TEX_SPARK, col[1], col[2], 16, 0.8, 12, 0.5)
			end)
		end)
	end
	task.delay(dur, function()
		-- 마지막: 현무의 등껍질 (육각 줄기) 이 하늘에서 내려와 짓누른다
		local g = ground(c)
		for i = 0, 5 do
			local a1, a2 = i / 6 * math.pi * 2, (i + 1) / 6 * math.pi * 2
			gStroke(g + V(math.cos(a1) * 30, 30, math.sin(a1) * 30), g + V(math.cos(a2) * 30, 0.5, math.sin(a2) * 30), 0.3, 2.5, 1, TURTLE2, TURTLE, true, 0.6)
		end
		Fx.ring(g + V(0, 0.5, 0), TURTLE2, 4, 66, 0.6)
		Fx.flash(g + V(0, 6, 0), WHITE, 70, 5, 0.4)
		shake(1.4)
	end)
end
local function sashinPulse(d)
	local at = d.at + V(0, 1.5, 0)
	for q = 1, 4 do
		local a = q / 4 * math.pi * 2
		gStroke(at + V(math.cos(a) * 12, 6, math.sin(a) * 12), at, 0.18, 1, 2, GOD[q][1], GOD[q][2], true, 0.4)
	end
	task.delay(0.18, function()
		gEmit(at, TEX_SPARK, WHITE, AZURE2, 24, 0.8, 14, 0.5)
	end)
end
local SASHIN = { lightDash = sashinLightDash, twinDiscs = sashinTwinDiscs, onepunch = sashinOnepunch, stormcloud = sashinStorm, pulse = sashinPulse }
function ForgeFx.sashin(data: any): boolean
	local fn = SASHIN[data.kind]
	if not fn then
		return false
	end
	local ok, err = pcall(fn, data)
	if not ok then
		warn("[권왕] 사신천왕권 연출 오류:", data.kind, err)
	end
	return true
end
-- 연출을 이 모듈이 그리는 패시브 (pulse fx 이름)
local OWN_PULSE = { inkKnot = true, venomCloud = true, swordQi = true, blackFlame = true, starFall = true, timeEcho = true, titanQuake = true, slayCut = true, chainBind = true }

-- 3.99.38판 손맛: 혼돈개천권은 맞힐 때마다 먹이 튄다 (강타 · 기술은 크게)
function ForgeFx.hit(styleId: string, pos: Vector3, heavy: boolean, skill: boolean)
	local big = heavy or skill
	if styleId == "janwol" then
		-- 실이 채찍처럼 휘감긴다
		for _ = 1, big and 4 or 2 do
			local a = math.random() * math.pi * 2
			gStroke(pos + V(math.cos(a) * 5, 2, math.sin(a) * 5), pos, 0.1, 0.16, 0.6, SILK, SILK2, true, 0.35)
		end
		gEmit(pos, TEX_SPARK, SILK, SILK2, big and 12 or 5, 0.4, 7, 0.35)
		return
	elseif styleId == "noeun" then
		gEmit(pos, TEX_SMOKE, VENOM:Lerp(VENOMD, 0.3), VENOM2:Lerp(VENOMD, 0.5), big and 10 or 4, big and 3 or 1.8, 3, 0.8, 0.25)
		gEmit(pos, TEX_SPARK, VENOM, VENOM2, big and 10 or 5, 0.4, 7, 0.35)
		return
	elseif styleId == "gwihwa" then
		gEmit(pos, TEX_FIRE, GHOST, GHOST2, big and 16 or 7, big and 1.6 or 1, 5, 0.5, 1, V(0, 6, 0))
		return
	elseif styleId == "sashin" then
		local col = GOD[math.random(4)]
		gEmit(pos, TEX_SPARK, col[1], col[2], big and 14 or 6, 0.5, 9, 0.4)
		if big then
			gClaw(pos, V(math.random() - 0.5, 0, math.random() - 0.5).Unit, 3.5, col[1], col[2], 3)
		end
		return
	end
	if styleId == "geukslayer" then
		(ForgeFx :: any).slayCrack(pos, big)
		return
	end
	if styleId == "hondon" then
		local n = (heavy or skill) and 6 or 3
		for _ = 1, n do
			local a = math.random() * math.pi * 2
			inkStroke(pos, pos + V(math.cos(a) * 5, (math.random() - 0.3) * 3, math.sin(a) * 5), 0.14, (heavy or skill) and 0.8 or 0.5, 1, false)
		end
		if heavy or skill then
			inkBurst(pos, 5, false)
		end
	end
end

-- 3.99.39판: 혼돈개천권 오의 · 초 오의가 가까이서 터지면 세상의 빛깔이 빠지고 화면 가장자리에 먹이 번진다
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local function inkScreen(dur: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "KwonInkWorld"
	cc.Saturation = 0
	cc.Contrast = 0
	cc.Parent = Lighting
	tween(cc, 0.35, { Saturation = -0.95, Contrast = 0.35, TintColor = Color3.fromRGB(235, 228, 215) })
	task.delay(dur, function()
		tween(cc, 0.6, { Saturation = 0, Contrast = 0, TintColor = WHITE })
		Debris:AddItem(cc, 0.7)
	end)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "KwonInkVignette"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 5
	sg.Parent = pg
	-- 네 가장자리에서 먹이 안으로 번진다 (가운데로 갈수록 옅다)
	for i, spec in ipairs({ { UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0.22, 0), 90 }, { UDim2.new(0, 0, 0.78, 0), UDim2.new(1, 0, 0.22, 0), -90 }, { UDim2.new(0, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), 0 }, { UDim2.new(0.84, 0, 0, 0), UDim2.new(0.16, 0, 1, 0), 180 } }) do
		local f = Instance.new("Frame")
		f.Position = spec[1]
		f.Size = spec[2]
		f.BackgroundColor3 = INK2
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 1
		local gr = Instance.new("UIGradient")
		gr.Rotation = spec[3]
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		gr.Parent = f
		f.Parent = sg
		tween(f, 0.3 + i * 0.05, { BackgroundTransparency = 0.15 })
	end
	task.delay(dur, function()
		for _, f in ipairs(sg:GetChildren()) do
			if f:IsA("Frame") then
				tween(f, 0.5, { BackgroundTransparency = 1 })
			end
		end
		Debris:AddItem(sg, 0.6)
	end)
end
-- 하늘에 크게 쓰이는 붓글씨 (초 오의)
calligraphy = function(at: Vector3, text: string, life: number)
	local anchor = piece(V(0.1, 0.1, 0.1), CF(at), WHITE, 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(52, 26)
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.MaxDistance = 400
	bb.Parent = anchor
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.Antique
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = INK2
	l.TextStrokeColor3 = BRUSH_GOLD
	l.TextStrokeTransparency = 0.2
	l.TextTransparency = 1
	l.Parent = bb
	tween(l, 0.5, { TextTransparency = 0 })
	task.delay(life, function()
		tween(l, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		Debris:AddItem(anchor, 0.6)
	end)
end

------------------------------------------------------------------------
-- 3.99.46판 혼돈옥 (영역): 화신을 가운데로 먹의 영역이 반구로 펼쳐진다 (경선 같은 먹 획이 하늘을 덮고 출렁인다)
--   고른 적은 영역 안에서 먹 사슬에 묶인다. 영역 안의 내 화면은 먹그림이 되고 이름이 크게 뜬다
------------------------------------------------------------------------
local function domainTitle(text: string, sub: string, life: number)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local sg = Instance.new("ScreenGui")
	sg.Name = "KwonDomainTitle"
	sg.IgnoreGuiInset = true
	sg.DisplayOrder = 6
	sg.Parent = pg
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.42)
	l.Size = UDim2.fromScale(0.8, 0.16)
	l.Font = Enum.Font.Antique
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = WHITE
	l.TextStrokeColor3 = INK2
	l.TextStrokeTransparency = 0
	l.TextTransparency = 1
	l.Parent = sg
	local l2 = l:Clone()
	l2.Position = UDim2.fromScale(0.5, 0.54)
	l2.Size = UDim2.fromScale(0.6, 0.06)
	l2.Font = Enum.Font.GothamBlack
	l2.Text = sub
	l2.TextColor3 = BRUSH_GOLD
	l2.Parent = sg
	tween(l, 0.25, { TextTransparency = 0 })
	tween(l2, 0.4, { TextTransparency = 0 })
	task.delay(life, function()
		tween(l, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween(l2, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		Debris:AddItem(sg, 0.6)
	end)
end
VFX.inkPrison = function(d)
	local caster = d.m
	local target = d.t
	local center = ground(d.at)
	local R = d.radius or 24
	local life = d.life or 6
	-- 바닥: 먹이 둥글게 번지는 영역
	local floor = piece(V(0.3, 2, 2), CF(center + V(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), INK2, 0.08, Enum.PartType.Cylinder)
	floor.Material = Enum.Material.SmoothPlastic
	tween(floor, 0.5, { Size = V(0.3, R * 2, R * 2) })
	local rim = piece(V(0.35, 2, 2), CF(center + V(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRUSH_GOLD, 0.2, Enum.PartType.Cylinder)
	tween(rim, 0.5, { Size = V(0.35, R * 2 + 1.2, R * 2 + 1.2) })
	task.delay(life, function()
		fadeOut(floor, 0.6)
		fadeOut(rim, 0.6)
	end)
	-- 하늘: 경선 열여섯 (땅의 한 점에서 꼭대기를 지나 맞은편으로 휘는 먹 획) 이 출렁이며 반구를 덮는다
	local dome: { { Vector3 } } = {}
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local p0 = V(math.cos(a) * R, 0, math.sin(a) * R)
		table.insert(dome, { p0, V(0, R * 0.85, 0) })
	end
	for i = 1, 10 do
		local a1, a2 = math.random() * math.pi * 2, math.random() * math.pi * 2
		table.insert(dome, { V(math.cos(a1) * R * 0.9, R * 0.3, math.sin(a1) * R * 0.9), V(math.cos(a2) * R * 0.9, R * 0.5, math.sin(a2) * R * 0.9) })
	end
	-- 영역이 펼쳐진다: 처음 0.45초 동안 하늘 사방의 먹 획이 날아와 반구를 짠다
	beamBeast(dome, function(t)
		return CF(center) * CFrame.Angles(0, t * 0.6, 0)
	end, life, 1, INK2, INKEDGE, { per = 2, w = 1.6, gold = { 1, 5, 9, 13 }, amp = 7, form = 0.45 })
	-- 영역 벽을 도는 먹 줄기
	inkSwirl(function()
		return center + V(0, R * 0.35, 0)
	end, 30, R, R * 0.6, life, { width = 1.4, trail = 0.8, speed = 0.8, gold = true, drips = 30 })
	-- 갇힌 적: 땅의 여섯 점에서 뻗은 먹 사슬이 몸을 묶는다
	local troot = typeof(target) == "Instance" and target:FindFirstChild("HumanoidRootPart")
	if troot and troot:IsA("BasePart") then
		local chains: { { Vector3 } } = {}
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			table.insert(chains, { V(math.cos(a) * 7, -3, math.sin(a) * 7), V(0, 0.5, 0) })
		end
		local tr = troot :: BasePart
		beamBeast(chains, function()
			return tr.Parent and CF(tr.Position) or nil
		end, life, 1, INK2, INKEDGE, { per = 2, w = 0.5, gold = { 2, 5 }, amp = 1.2 })
		inkSwirl(function()
			return tr.Position
		end, 12, 3, 4, life, { width = 0.6, trail = 0.4, speed = 2.5, gold = true })
	end
	-- 영역 안의 내 화면
	local cam = workspace.CurrentCamera
	local me = Players.LocalPlayer.Character
	if cam and ((cam.CFrame.Position - center).Magnitude < R + 10 or me == caster or me == target) then
		inkScreen(life)
		domainTitle("混沌獄", "혼돈옥 · 먹의 영역", 1.8)
		shake(0.8)
	end
	Fx.flash(center + V(0, 6, 0), BRUSH_GOLD, R * 2, 4, 0.4)
	pcall(Fx.sound, "splash", 1, 0.45, center)
end

-- 천지미분 끝 (오의와 다르게): 하늘에서 먹의 회오리 → 하늘만 한 붓의 두 획
VFX.inkFunnel = function(d)
	local g = ground(d.at)
	local r = d.radius or 40
	local life = d.life or 0.7
	-- 위로 갈수록 넓어지는 깔때기: 높이마다 고리 소용돌이
	for lvl = 0, 4 do
		local h = lvl * 9
		inkSwirl(function()
			return g + V(0, h, 0)
		end, 10, 4 + lvl * r * 0.18, 2, life, { width = 1.6, trail = 0.5, speed = 3 - lvl * 0.3, converge = lvl == 0, gold = lvl % 2 == 0 })
	end
	shake(0.6)
end
VFX.inkCleave = function(d)
	local g = ground(d.at) + V(0, 3, 0)
	local r = d.radius or 46
	local look = d.dir or V(0, 0, -1)
	local right = V(-look.Z, 0, look.X)
	-- 첫 획: 왼쪽 위에서 오른쪽 아래로, 둘째 획: 오른쪽 위에서 왼쪽 아래로 (굵은 붓, 금빛 테)
	local strokes = { { g - right * r + V(0, r * 0.5, 0) - look * r * 0.3, g + right * r - V(0, 1, 0) + look * r * 0.3 }, { g + right * r + V(0, r * 0.5, 0) - look * r * 0.3, g - right * r - V(0, 1, 0) + look * r * 0.3 } }
	for si, st in ipairs(strokes) do
		task.delay((si - 1) * 0.28, function()
			for j = 1, 7 do
				local off = V(0, (j - 4) * 0.8, 0)
				inkStroke(st[1] + off, st[2] + off, 0.2, j == 4 and 4 or 2.6, 3, j == 4)
			end
			shake(0.9)
		end)
	end
	task.delay(0.65, function()
		inkBurst(g, r * 0.8, true)
		inkBurst(g + right * r * 0.5, r * 0.4, true)
		inkBurst(g - right * r * 0.5, r * 0.4, true)
		Fx.ring(ground(d.at) + V(0, 0.5, 0), BRUSH_GOLD, 4, r * 2.2, 0.6)
		Fx.flash(g, WHITE, r * 2.5, 6, 0.4)
		calligraphy(g + V(0, 34, 0), "天地未分", 1.8)
		-- 3.99.52판: 두 획이 지나간 땅이 금빛으로 갈라지고, 갈라진 금을 따라 먹 기둥이 하늘로 솟는다
		local floor0 = ground(d.at) + V(0, 0.25, 0)
		for _, st in ipairs(strokes) do
			local a0 = V(st[1].X, floor0.Y, st[1].Z)
			local a1 = V(st[2].X, floor0.Y, st[2].Z)
			local seam = piece(V(1.4, 0.2, (a1 - a0).Magnitude), CFrame.lookAt((a0 + a1) / 2, a1), BRUSH_GOLD, 0)
			seam.Material = Enum.Material.Neon
			local glow = Instance.new("PointLight")
			glow.Color = BRUSH_GOLD
			glow.Range = 40
			glow.Brightness = 3
			glow.Parent = seam
			task.delay(1.8, function()
				fadeOut(seam, 0.6)
			end)
			for j = 0, 8 do
				task.delay(j * 0.05, function()
					local p = a0:Lerp(a1, j / 8)
					inkStroke(p, p + V((math.random() - 0.5) * 6, 40 + math.random() * 30, (math.random() - 0.5) * 6), 0.3, 3, 4, j % 3 == 0)
				end)
			end
		end
		inkScreen(1.2)
		shake(2)
	end)
end

-- 구룡멸세 (오의 구룡천강과 다르게): 하늘을 두 바퀴 휘감는 황금 용왕 → 금빛 숨 → 하늘까지 닿는 불기둥
local GOLDD, GOLDD2, GOLDFIRE = Color3.fromRGB(255, 205, 80), Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 110, 40)
VFX.goldDragonCircle = function(d)
	local c = ground(d.at)
	local R = d.radius or 30
	local life = d.life or 2.4
	gSerpent(function(u)
		local a = u * math.pi * 4
		return c + V(math.cos(a) * R, 16 + math.sin(u * math.pi * 6) * 4, math.sin(a) * R)
	end, life, 42, 5, GOLDD, GOLDD2, 0.012)
	for i = 1, 3 do
		gSerpent(function(u)
			local a = u * math.pi * 4 + i * 0.3
			return c + V(math.cos(a) * (R + i * 2), 18 + i, math.sin(a) * (R + i * 2))
		end, life, 10, 1.4, GOLDFIRE, GOLDD, 0.02)
	end
	shake(0.5)
end
VFX.dragonBreath = function(d)
	local g = ground(d.at)
	local from = g + V((math.random() - 0.5) * 20, 18, (math.random() - 0.5) * 20)
	for i = 1, 6 do
		gStroke(from, g + V((math.random() - 0.5) * 4, 0.5, (math.random() - 0.5) * 4), 0.18 + i * 0.02, 1.6, 1.5, GOLDFIRE, GOLDD, true, 0.4)
	end
	task.delay(0.2, function()
		gEmit(g + V(0, 1, 0), TEX_FIRE, GOLDD, GOLDFIRE, 30, 3, 10, 0.7, 1, V(0, 8, 0))
		shake(0.25)
	end)
end
VFX.dragonPillar = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	-- 용이 한가운데로 내리꽂힌다
	gSerpent(function(u)
		return (g + V(0, 60, 0)):Lerp(g + V(0, 1, 0), u)
	end, 0.3, 30, 6, GOLDD, GOLDD2, 0.01)
	task.delay(0.3, function()
		-- 하늘까지 닿는 금빛 불기둥 (빔 기둥 + 불 입자 + 둘레 고리)
		local col: { { Vector3 } } = {}
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			table.insert(col, { V(math.cos(a) * 5, 0, math.sin(a) * 5), V(math.cos(a + 1) * 3, 160, math.sin(a + 1) * 3) })
		end
		beamBeast(col, function(t)
			return t < 1.4 and CF(g) * CFrame.Angles(0, t * 2.5, 0) or nil
		end, 1.4, 1, GOLDD, GOLDFIRE, { per = 1, w = 4, glow = true, amp = 3 })
		gEmit(g + V(0, 4, 0), TEX_FIRE, GOLDD, GOLDFIRE, 80, 6, 30, 1.2, 1, V(0, 30, 0))
		Fx.ring(g + V(0, 0.5, 0), GOLDD, 4, r * 2.4, 0.6)
		Fx.ring(g + V(0, 8, 0), GOLDFIRE, 4, r * 1.8, 0.5)
		Fx.flash(g + V(0, 10, 0), GOLDD, r * 2.6, 6, 0.45)
		shake(1.5)
	end)
end

-- 귀문개방 (오의 백귀야행과 다르게): 등 뒤의 저승 문 → 혼의 강 → 하늘만 한 혼의 낫
VFX.ghostGate = function(d)
	local caster = d.m
	local root = typeof(caster) == "Instance" and caster:FindFirstChild("HumanoidRootPart")
	local look = d.dir or V(0, 0, -1)
	local base = (root and root:IsA("BasePart")) and (root :: BasePart).Position or d.at
	local g = ground(base) - look * 10
	local life = d.life or 3
	-- 문: 두 기둥 + 아치 (혼빛 빔) 와 그 안의 소용돌이
	local right = V(-look.Z, 0, look.X)
	local frame: { { Vector3 } } = {
		{ right * -7, right * -7 + V(0, 20, 0) }, { right * 7, right * 7 + V(0, 20, 0) },
		{ right * -7 + V(0, 20, 0), V(0, 25, 0) }, { right * 7 + V(0, 20, 0), V(0, 25, 0) },
	}
	beamBeast(frame, function(t)
		return t < life and CF(g) or nil
	end, life, 1, GHOST2, GHOST, { per = 3, w = 1.2, glow = true, amp = 0.8 })
	gSwirl(function()
		return g + V(0, 11, 0)
	end, 20, 6, 8, life, GHOST, GHOST2, { width = 0.8, trail = 0.6, speed = 2 })
	specterFlame(g + V(0, 2, 0), 4, life)
end
VFX.ghostTorrent = function(d)
	local caster = d.m
	local root = typeof(caster) == "Instance" and caster:FindFirstChild("HumanoidRootPart")
	local look = d.dir or V(0, 0, -1)
	local gate = ((root and root:IsA("BasePart")) and (root :: BasePart).Position or d.from) - look * 10 + V(0, 11, 0)
	local at = d.at + V(0, 2, 0)
	for i = 1, 3 do
		gSerpent(function(u)
			local mid = gate:Lerp(at, 0.5) + V((math.random() - 0.5) * 6, 10, (math.random() - 0.5) * 6)
			return gate:Lerp(mid, u):Lerp(mid:Lerp(at, u), u)
		end, 0.3 + i * 0.04, 6, 1, GHOST, GHOST2, 0.02)
	end
	task.delay(0.35, function()
		specterFlame(at, 2.2, 0.6)
	end)
end
VFX.soulReap = function(d)
	local g = ground(d.at)
	local r = d.radius or 36
	local look = d.dir or V(0, 0, -1)
	-- 하늘만 한 혼의 낫: 자루 + 휜 날이 한 바퀴 돌며 벤다 (빔으로 그린 낫, 지나간 자리에 혼빛 획)
	local blade: { { Vector3 } } = {}
	for i = 0, 7 do
		local a1, a2 = i / 8 * 1.6, (i + 1) / 8 * 1.6
		table.insert(blade, { V(math.sin(a1) * r * 0.5, 10 + math.cos(a1) * 4, -r + math.cos(a1) * r * 0.25), V(math.sin(a2) * r * 0.5, 10 + math.cos(a2) * 4, -r + math.cos(a2) * r * 0.25) })
	end
	table.insert(blade, { V(0, 8, 0), V(0, 12, -r) })
	local yaw0 = math.atan2(-look.X, -look.Z)
	beamBeast(blade, function(t)
		if t > 0.75 then
			return nil
		end
		local k = t / 0.75
		return CF(g) * CFrame.Angles(0, yaw0 + k * math.pi * 2, 0)
	end, 0.75, 1, GHOST2, GHOST, { per = 2, w = 2.2, glow = true, amp = 0.6 })
	for i = 1, 16 do
		task.delay(i * 0.045, function()
			local a = yaw0 + i / 16 * math.pi * 2
			local p = g + V(-math.sin(a) * r, 2, -math.cos(a) * r)
			specterFlame(p, 2.2, 0.6)
		end)
	end
	task.delay(0.75, function()
		Fx.ring(g + V(0, 0.5, 0), GHOST, 4, r * 2.2, 0.5)
		Fx.flash(g + V(0, 6, 0), GHOST, r * 2.2, 5, 0.4)
		shake(1.3)
	end)
	shake(0.6)
end

------------------------------------------------------------------------
-- 3.99.47판 겹치던 기술 다섯을 새로: 명경권 · 신 삼재권 초 오의, 운류장 · 철쇄금나수 · 질풍연권 오의
------------------------------------------------------------------------
-- 명경권 천경파쇄: 하늘까지 닿는 거울 벽 → 거울 사이를 튕기는 빛 → 깨지는 거울
VFX.mirrorDome = function(d, c, c2)
	local g = ground(d.at)
	local R = d.radius or 28
	local life = d.life or 2.4
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local at = g + V(math.cos(a) * R, 0, math.sin(a) * R)
		local p0 = piece(V(10, 0.5, 0.6), CFrame.lookAt(at, g) * CF(0, 0.25, 0), WHITE, 0.15)
		p0.Material = Enum.Material.Glass
		p0.Reflectance = 0.9
		tween(p0, 0.35, { Size = V(10, 26, 0.6), CFrame = CFrame.lookAt(at + V(0, 13, 0), g + V(0, 13, 0)) })
		local edge = piece(V(10.4, 0.3, 0.7), CFrame.lookAt(at + V(0, 26, 0), g + V(0, 26, 0)), c2, 0.1)
		task.delay(life, function()
			p0:Destroy()
			fadeOut(edge, 0.2)
		end)
	end
	gSwirl(function()
		return g + V(0, 12, 0)
	end, 14, R * 0.9, 20, life, c, c2, { width = 0.3, trail = 0.6, speed = 0.8 })
	shake(0.5)
end
VFX.mirrorBeam = function(d, c, c2)
	local g = ground(d.from or d.at)
	local at = d.at + V(0, 2, 0)
	-- 거울 셋을 튕겨 날아드는 빛줄기
	local pts = {}
	for i = 1, 3 do
		local a = math.random() * math.pi * 2
		table.insert(pts, g + V(math.cos(a) * 26, 6 + math.random() * 16, math.sin(a) * 26))
	end
	table.insert(pts, at)
	for i = 1, #pts - 1 do
		task.delay((i - 1) * 0.06, function()
			gStroke(pts[i], pts[i + 1], 0.06, 0.6, 0.1, c2, c, true, 0.3)
		end)
	end
	task.delay(0.2, function()
		gEmit(at, TEX_SPARK, c2, c, 14, 0.6, 10, 0.4)
	end)
end
VFX.mirrorShatter = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 28
	for _ = 1, 40 do
		local a = math.random() * math.pi * 2
		local h = math.random() * 24
		local from = g + V(math.cos(a) * r, h, math.sin(a) * r)
		local shard = piece(V(math.random() * 2 + 0.6, math.random() * 3 + 1, 0.15), CF(from) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), WHITE, 0.1)
		shard.Material = Enum.Material.Glass
		shard.Reflectance = 0.8
		tween(shard, 0.7, { Position = g + V(math.cos(a) * r * 0.3, 1, math.sin(a) * r * 0.3) + V((math.random() - 0.5) * 10, 0, (math.random() - 0.5) * 10), Transparency = 1 })
		Debris:AddItem(shard, 0.75)
	end
	gEmit(g + V(0, 6, 0), TEX_SPARK, c2, c, 60, 1, 24, 0.8)
	Fx.ring(g + V(0, 0.5, 0), c2, 4, r * 2.2, 0.5)
	Fx.flash(g + V(0, 8, 0), WHITE, r * 2.4, 6, 0.35)
	pcall(Fx.sound, "shatter", 1, 0.8, g)
	shake(1.2)
end
-- 신 삼재권 천지개벽: 하늘 (빛기둥) → 땅 (갈라져 솟는 땅) → 사람 (거대한 신의 주먹) → 셋이 하나로
VFX.heavenStrike = function(d, c, c2)
	local g = ground(d.at)
	local col: { { Vector3 } } = {}
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		table.insert(col, { V(math.cos(a) * 3, 0, math.sin(a) * 3), V(math.cos(a) * 1.5, 120, math.sin(a) * 1.5) })
	end
	beamBeast(col, function(t)
		return t < 0.5 and CF(g) or nil
	end, 0.5, 1, WHITE, c, { per = 1, w = 2.6, glow = true, amp = 0.4 })
	gEmit(g + V(0, 2, 0), TEX_SPARK, WHITE, c, 30, 1, 14, 0.6)
	Fx.ring(g + V(0, 0.5, 0), c, 2, 20, 0.4)
	shake(0.35)
end
VFX.earthSplit = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 30
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + math.random() * 0.3
		local dir = V(math.cos(a), 0, math.sin(a))
		gStroke(g + dir * 2 + V(0, 0.3, 0), g + dir * r + V(0, 0.3, 0), 0.25, 1.2, 0.5, c, c2, true, 0.9)
		for j = 1, 4 do
			task.delay(0.05 * j, function()
				local at = g + dir * (r * j / 5)
				local rock = piece(V(3, 1, 3), CF(at) * CFrame.Angles(0, math.random() * 6, 0), Color3.fromRGB(110, 96, 84), 0)
				rock.Material = Enum.Material.Slate
				tween(rock, 0.18, { Size = V(3, 6 + math.random() * 4, 3), CFrame = CF(at + V(0, 3, 0)) * CFrame.Angles(math.random() * 0.4, math.random() * 6, math.random() * 0.4) })
				task.delay(0.9, function()
					fadeOut(rock, 0.4)
				end)
			end)
		end
	end
	Fx.debris(g, 14, 30, Color3.fromRGB(110, 96, 84))
	shake(1)
end
VFX.manFist = function(d, c, c2)
	local g = ground(d.at)
	local top = g + V(0, 40, 0)
	-- 빛 줄기로 그린 거대한 주먹 (손가락 넷 + 엄지) 이 위에서 내리꽂힌다
	local fist: { { Vector3 } } = {}
	for f = -1.5, 1.5, 1 do
		table.insert(fist, { V(f * 2, 0, 0), V(f * 2, -3, -2) })
	end
	table.insert(fist, { V(-3.5, -1, 1), V(-2, -3, -1) })
	table.insert(fist, { V(-4, 0, 3), V(4, 0, 3) })
	table.insert(fist, { V(0, 0, 3), V(0, 16, 6) })
	beamBeast(fist, function(t)
		if t > 0.32 then
			return nil
		end
		local k = t / 0.3
		return CF(top:Lerp(g + V(0, 4, 0), math.min(1, k * k)))
	end, 0.32, 1.6, c2, c, { per = 2, w = 1.8, glow = true, amp = 0.3 })
	task.delay(0.3, function()
		gEmit(g + V(0, 2, 0), TEX_SPARK, c, c2, 30, 1.2, 18, 0.6)
		Fx.ring(g + V(0, 0.5, 0), c2, 3, 24, 0.4)
		Fx.debris(g, 6, 20)
		shake(0.6)
	end)
end
VFX.sinGenesis = function(d, c, c2)
	local g = ground(d.at)
	local r = d.radius or 34
	gSwirl(function()
		return g + V(0, 6, 0)
	end, 30, r, 10, 0.5, c, c2, { width = 1.6, trail = 0.5, converge = true, speed = 2.4, c3 = WHITE })
	task.delay(0.48, function()
		for i = 1, 3 do
			Fx.ring(g + V(0, 0.5 + i * 3, 0), i == 2 and WHITE or c, 4, r * (1.8 + i * 0.3), 0.5 + i * 0.1)
		end
		gEmit(g + V(0, 6, 0), TEX_SPARK, WHITE, c, 80, 1.4, 34, 1)
		Fx.flash(g + V(0, 10, 0), WHITE, r * 2.6, 7, 0.5)
		shake(1.6)
	end)
end
-- 운류장 만리운해: 구름 소용돌이 → 구름 기둥 → 구름이 한꺼번에 터진다
local function cloudPuffs(at: Vector3, n: number, size: number, spread: number)
	gEmit(at, TEX_SMOKE, WHITE, Color3.fromRGB(220, 230, 245), n, size, spread, 1.2, 0.3, V(0, 1, 0))
end
VFX.cloudVortex = function(d, c, c2)
	local g = ground(d.at) + V(0, 1, 0)
	local r = d.radius or 22
	local life = d.life or 1.7
	gSwirl(function()
		return g
	end, 22, r, 2, life, WHITE, c, { width = 1.6, trail = 0.9, speed = 1, flat = true })
	for i = 1, 6 do
		task.delay(i * life / 7, function()
			local a = math.random() * math.pi * 2
			cloudPuffs(g + V(math.cos(a) * r * 0.7, 1, math.sin(a) * r * 0.7), 6, 4, 3)
		end)
	end
end
VFX.cloudPillar = function(d, c, c2)
	local g = ground(d.at)
	gSerpent(function(u)
		return g + V(math.sin(u * 8) * 1.5, u * 16, math.cos(u * 8) * 1.5)
	end, 0.3, 10, 2.4, WHITE, c, 0.02)
	cloudPuffs(g + V(0, 2, 0), 10, 5, 6)
end
VFX.cloudBurst = function(d, c, c2)
	local g = ground(d.at) + V(0, 3, 0)
	local r = d.radius or 22
	cloudPuffs(g, 40, 7, r * 1.2)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		gStroke(g, g + V(math.cos(a) * r, math.random() * 6, math.sin(a) * r), 0.25, 1.6, 2, WHITE, c, true, 0.6)
	end
	Fx.ring(ground(d.at) + V(0, 0.5, 0), WHITE, 3, r * 2.2, 0.5)
	shake(0.8)
end
-- 철쇄금나수 천근쇄: 쇠사슬 (빔 고리) 이 날아가 끌어오고 → 휘감아 조이고 → 내리꽂는다
local IRON2, IRONGLOW = Color3.fromRGB(150, 150, 160), Color3.fromRGB(255, 190, 110)
VFX.chainReel = function(d, c, c2)
	local g = ground(d.at) + V(0, 2.5, 0)
	local r = d.radius or 20
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local far = g + V(math.cos(a) * r, 0, math.sin(a) * r)
		-- 던져 나갔다가 끌려온다
		gStroke(g, far, 0.15, 0.5, 0.4, IRON2, IRONGLOW, true, 0.35)
		task.delay(0.18, function()
			gStroke(far, g, 0.25, 0.5, 0.6, IRON2, IRONGLOW, true, 0.35)
		end)
	end
	pcall(Fx.sound, "block", 0.8, 0.7, g)
end
VFX.chainSpin = function(d, c, c2)
	local g = ground(d.at) + V(0, 2.5, 0)
	gSwirl(function()
		return g
	end, 10, (d.radius or 10) * 0.8, 3, 0.45, IRON2, IRONGLOW, { width = 0.5, trail = 0.3, speed = 4, converge = true })
	gEmit(g, TEX_SPARK, IRONGLOW, WHITE, 10, 0.4, 10, 0.3)
end
VFX.chainSlam = function(d, c, c2)
	local g = ground(d.at)
	gStroke(g + V(0, 22, 0), g + V(0, 0.5, 0), 0.15, 1.2, 0.3, IRON2, IRONGLOW, true, 0.4)
	task.delay(0.15, function()
		Fx.ring(g + V(0, 0.5, 0), IRONGLOW, 3, (d.radius or 14) * 2.2, 0.45)
		Fx.debris(g, 10, 24)
		gEmit(g + V(0, 1, 0), TEX_SPARK, IRONGLOW, WHITE, 30, 0.8, 18, 0.5)
		shake(1)
	end)
end
-- 질풍연권 질풍만영: 바람의 칼날이 가로지르고 → 회오리
VFX.galeSlash = function(d, c, c2)
	local at = d.at + V(0, 2.5, 0)
	local a = math.random() * math.pi * 2
	local dir = V(math.cos(a), (math.random() - 0.5) * 0.4, math.sin(a))
	gStroke(at - dir * 10, at + dir * 10, 0.08, 0.6, 0.6, WHITE, c, true, 0.3)
	gStroke(at - dir * 8 + V(0, 1, 0), at + dir * 8 + V(0, 1, 0), 0.1, 0.3, 0.8, c, c2, true, 0.3)
	gEmit(at, TEX_SPARK, WHITE, c, 6, 0.4, 8, 0.3)
end
VFX.galeTornado = function(d, c, c2)
	local g = ground(d.at)
	gSwirl(function()
		return g
	end, 22, (d.radius or 14) * 0.6, 4, 0.8, WHITE, c, { width = 0.9, trail = 0.5, speed = 3.5, rise = 16, c3 = c2 })
	cloudPuffs(g + V(0, 2, 0), 16, 3, 8)
	Fx.ring(g + V(0, 0.5, 0), c, 2, (d.radius or 14) * 2, 0.4)
	shake(0.7)
end

------------------------------------------------------------------------
-- 3.99.56판 무간귀왕권 (지옥 권법): 저승의 쇠사슬, 땅 밑에서 솟는 원혼의 손, 등 뒤에 서는 귀왕의 혼
--   빛깔: 핏빛 사슬 · 창백한 원혼 (하늘빛 흰빛) · 귀왕의 금빛 테
------------------------------------------------------------------------
local MG_RED, MG_PALE, MG_GOLD, MG_DARK = Color3.fromRGB(200, 40, 60), Color3.fromRGB(170, 235, 255), Color3.fromRGB(255, 220, 140), Color3.fromRGB(40, 10, 20)
-- 사슬 한 줄: 고리 조각을 늘어놓고 뒤에서부터 끌려 들어오며 사라진다
local function mgChainLine(from: Vector3, to: Vector3, life: number)
	local dir = to - from
	local L = dir.Magnitude
	if L < 0.5 then
		return
	end
	local n = math.floor(L / 1.3)
	for i = 0, n do
		local p0 = from + dir * (i / n)
		local link = piece(V(0.35, 0.9, 0.5), CFrame.lookAt(p0, to) * CFrame.Angles(0, 0, (i % 2) * math.pi / 2), MG_DARK, 0)
		link.Material = Enum.Material.Metal
		link.Color = (i % 4 == 0) and MG_RED or Color3.fromRGB(60, 52, 58)
		task.delay(life * (1 - i / n) * 0.8, function()
			fadeOut(link, 0.15)
		end)
	end
	gStroke(from, to, 0.08, 0.35, 0.3, MG_RED, MG_GOLD, true, 0.25)
end
VFX.mgChain = function(d)
	local from = (d.from or d.at) + V(0, 2.5, 0)
	local dir = d.dir or V(0, 0, -1)
	local len = d.length or 28
	local right = V(-dir.Z, 0, dir.X)
	for i = -2, 3 do
		local tip = from + dir * len + right * (i - 0.5) * 2.6 + V(0, (math.random() - 0.5) * 2, 0)
		task.delay(math.abs(i) * 0.02, function()
			mgChainLine(from, tip, 0.45)
		end)
	end
	gEmit(from + dir * len, TEX_SPARK, MG_RED, MG_GOLD, 14, 0.5, 10, 0.4)
	pcall(Fx.sound, "block", 0.9, 0.6, from)
end
VFX.mgClench = function(d)
	local g = ground(d.at) + V(0, 2.5, 0)
	local r = d.radius or 8
	-- 사슬이 둘레에서 가운데로 조여들고 핏빛으로 터진다
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		mgChainLine(g + V(math.cos(a) * r * 1.4, 0.5, math.sin(a) * r * 1.4), g, 0.25)
	end
	task.delay(0.12, function()
		gEmit(g, TEX_SPARK, MG_RED, MG_DARK, 30, 0.9, 16, 0.5)
		Fx.ring(g - V(0, 2, 0), MG_RED, 2, r * 2.4, 0.35)
		shake(0.45)
	end)
end
-- 원혼의 손: 땅이 검게 갈라지고, 창백한 손가락 다섯이 솟아 움켜쥔다
local function mgHand(g: Vector3, s: number, life: number)
	local crack = piece(V(0.2, 1, 1), CF(g + V(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), MG_DARK, 0.1, Enum.PartType.Cylinder)
	tween(crack, 0.15, { Size = V(0.2, 5 * s, 5 * s) })
	local fingers: { { Vector3 } } = {}
	for f = 0, 4 do
		local a = f / 5 * math.pi * 1.6 - 0.8
		local base = V(math.cos(a) * 1.1, 0, math.sin(a) * 1.1)
		table.insert(fingers, { base, base * 1.4 + V(0, 3.2, 0) })
		table.insert(fingers, { base * 1.4 + V(0, 3.2, 0), base * 0.5 + V(0, 4.6, 0) })
	end
	table.insert(fingers, { V(0, -2, 0), V(0, 0.5, 0) })
	beamBeast(fingers, function(t)
		if t > life then
			return nil
		end
		local rise = math.min(1, t / 0.18)
		return CF(g + V(0, -4 * s * (1 - rise), 0)) * CFrame.Angles(0, t * 0.6, 0)
	end, life, s, MG_PALE, MG_RED, { per = 2, w = 0.5, glow = true, amp = 0.5 })
	task.delay(life, function()
		fadeOut(crack, 0.4)
	end)
end
VFX.mgHands = function(d)
	local g = ground(d.at)
	mgHand(g, 1.3, 0.9)
	gEmit(g + V(0, 2, 0), TEX_SMOKE, MG_PALE, MG_DARK, 10, 2.5, 4, 0.9, 0.2, V(0, 4, 0))
	pcall(Fx.sound, "splash", 0.5, 0.5, g)
end
VFX.mgWail = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	local r = d.radius or 15
	-- 둘레를 도는 원혼들이 한 번에 바깥으로 울부짖는다
	gSwirl(function()
		return g
	end, 18, r * 0.5, 4, 0.35, MG_PALE, MG_RED, { width = 0.9, trail = 0.4, speed = 3 })
	task.delay(0.3, function()
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			gStroke(g, g + V(math.cos(a) * r, math.random() * 3, math.sin(a) * r), 0.2, 1.2, 1.5, MG_PALE, MG_RED, true, 0.4)
		end
		Fx.ring(g - V(0, 1.5, 0), MG_PALE, 3, r * 2.2, 0.4)
		shake(0.6)
	end)
end
-- G 귀왕강림: 저승문 → 귀왕의 혼 → 손바닥 둘 → 주먹
VFX.mgGate = function(d)
	local g = ground(d.at) + V(0, 0.15, 0)
	local r = d.radius or 30
	local life = d.life or 2.2
	local disc = piece(V(0.2, 1, 1), CF(g) * CFrame.Angles(0, 0, math.rad(90)), MG_DARK, 0.15, Enum.PartType.Cylinder)
	disc.Material = Enum.Material.SmoothPlastic
	tween(disc, 0.35, { Size = V(0.2, r * 1.6, r * 1.6) })
	local rim = piece(V(0.25, 1, 1), CF(g + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), MG_RED, 0.2, Enum.PartType.Cylinder)
	rim.Material = Enum.Material.Neon
	tween(rim, 0.35, { Size = V(0.25, r * 1.7, r * 1.7) })
	-- 문 가장자리를 도는 금빛 글자 띠 대신 금빛 획 고리
	gSwirl(function()
		return g + V(0, 0.6, 0)
	end, 16, r * 0.82, 0.6, life, MG_GOLD, MG_RED, { width = 0.5, trail = 0.8, speed = 0.6, flat = true })
	gEmit(g + V(0, 1, 0), TEX_SMOKE, MG_DARK, MG_RED, 30, 4, 6, 1.4, 0, V(0, 3, 0))
	task.delay(life, function()
		fadeOut(disc, 0.4)
		fadeOut(rim, 0.4)
	end)
	shake(0.4)
end
-- 귀왕의 혼: 빛 줄기로 그린 거대한 상반신 (머리 · 왕관 · 어깨 · 두 팔) 이 등 뒤 땅에서 솟는다
local MG_KING: { { Vector3 } } = {
	{ V(0, 0, 0), V(0, 7, 0) }, -- 몸통
	{ V(-4, 7, 0), V(4, 7, 0) }, -- 어깨
	{ V(0, 7, 0), V(0, 9, 0) }, -- 목
	{ V(-1.4, 9, 0), V(1.4, 9, 0) },
	{ V(-1.4, 9, 0), V(-1.2, 11.6, 0) },
	{ V(1.4, 9, 0), V(1.2, 11.6, 0) },
	{ V(-1.2, 11.6, 0), V(1.2, 11.6, 0) },
	{ V(-1.3, 11.6, 0), V(-1.6, 13, 0) }, -- 왕관
	{ V(0, 11.6, 0), V(0, 13.4, 0) },
	{ V(1.3, 11.6, 0), V(1.6, 13, 0) },
	{ V(-4, 7, 0), V(-6, 3.5, -2) }, -- 팔
	{ V(-6, 3.5, -2), V(-5, 1, -5) },
	{ V(4, 7, 0), V(6, 3.5, -2) },
	{ V(6, 3.5, -2), V(5, 1, -5) },
	{ V(-2.5, 0, 0), V(2.5, 0, 0) },
}
VFX.mgKing = function(d)
	local model = d.m
	local root = typeof(model) == "Instance" and model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local rootP = root :: BasePart
	local life = d.life or 1.9
	local k = 3.2
	local function place(t: number): CFrame?
		if not rootP.Parent or t > life then
			return nil
		end
		local look = rootP.CFrame.LookVector
		local flat = V(look.X, 0, look.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 0, -1)
		local g = ground(rootP.Position)
		local rise = math.min(1, t / 0.35)
		local base = g - flat * 10 + V(0, -14 * (1 - rise), 0)
		return CFrame.lookAt(base, base + flat) * CF(0, math.sin(t * 3) * 0.4, 0)
	end
	beamBeast(MG_KING, place, life, k, MG_PALE, MG_RED, { per = 3, w = 0.7, gold = { 7, 8, 9, 10 }, glow = true, amp = 1.2 })
	local cf0 = place(0.4)
	if cf0 then
		gEmit(cf0.Position + V(0, 20, 0), TEX_SMOKE, MG_PALE, MG_DARK, 30, 6, 6, 1.6, 0.4, V(0, 2, 0))
		Fx.flash(cf0.Position + V(0, 20, 0), MG_PALE, 40, 3, 0.4)
	end
	pcall(Fx.sound, "splash", 1, 0.3, rootP.Position)
	shake(0.7)
end
VFX.mgKingPalm = function(d)
	local g = ground(d.at)
	local top = g + V(0, 34, 0)
	-- 위에서 내리누르는 거대한 손바닥 (창백한 빛 다섯 손가락)
	local palm: { { Vector3 } } = {}
	for f = -2, 2 do
		table.insert(palm, { V(f * 1.1, 0, 0), V(f * 1.25, 0, -3.4 + math.abs(f) * 0.5) })
	end
	table.insert(palm, { V(-2.6, 0, 1.6), V(2.6, 0, 1.6) })
	table.insert(palm, { V(0, 0, 1.6), V(0, 6, 4) })
	beamBeast(palm, function(t)
		if t > 0.3 then
			return nil
		end
		local q = math.min(1, t / 0.24)
		return CF(top:Lerp(g + V(0, 1.5, 0), q * q))
	end, 0.3, 1.8, MG_PALE, MG_RED, { per = 2, w = 0.8, glow = true, amp = 0.3 })
	task.delay(0.24, function()
		gEmit(g + V(0, 1, 0), TEX_SMOKE, MG_PALE, MG_DARK, 16, 3, 10, 0.7)
		Fx.ring(g + V(0, 0.4, 0), MG_PALE, 2, (d.radius or 7) * 2.6, 0.35)
		Fx.debris(g, 5, 14)
		shake(0.4)
	end)
end
VFX.mgKingFist = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local top = g + V(0, 50, 0)
	local fist: { { Vector3 } } = {}
	for f = -1.5, 1.5, 1 do
		table.insert(fist, { V(f * 2.2, 0, 0), V(f * 2.2, -3, -2.2) })
	end
	table.insert(fist, { V(-4.4, 0, 3), V(4.4, 0, 3) })
	table.insert(fist, { V(0, 0, 3), V(0, 18, 7) })
	table.insert(fist, { V(-3.6, 18, 7), V(3.6, 18, 7) })
	beamBeast(fist, function(t)
		if t > 0.34 then
			return nil
		end
		local q = math.min(1, t / 0.3)
		return CF(top:Lerp(g + V(0, 4, 0), q * q))
	end, 0.34, 2, MG_PALE, MG_GOLD, { per = 3, w = 1, glow = true, amp = 0.4 })
	task.delay(0.3, function()
		-- 땅이 핏빛으로 갈라지고 저승의 연기가 솟는다
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2 + math.random() * 0.3
			local dir = V(math.cos(a), 0, math.sin(a))
			gStroke(g + dir * 2 + V(0, 0.3, 0), g + dir * r + V(0, 0.3, 0), 0.18, 1, 0.6, MG_RED, MG_GOLD, true, 0.9)
		end
		gEmit(g + V(0, 2, 0), TEX_SMOKE, MG_DARK, MG_RED, 50, 6, 26, 1.4, 0, V(0, 6, 0))
		gEmit(g + V(0, 3, 0), TEX_SPARK, MG_PALE, MG_GOLD, 50, 1.2, 30, 0.8)
		Fx.ring(g + V(0, 0.5, 0), MG_RED, 4, r * 2.4, 0.5)
		Fx.ring(g + V(0, 3, 0), MG_PALE, 3, r * 1.8, 0.45)
		Fx.flash(g + V(0, 8, 0), MG_PALE, r * 2.4, 6, 0.4)
		Fx.debris(g, 14, 30)
		shake(1.5)
	end)
end

------------------------------------------------------------------------
-- 3.99.72판 큰 장면 도구: 화면 번짐 (Bloom), 뼈대를 따라 타오르는 불의 몸 (입자로 채운다: 선만 그리면 막대기처럼 보였다)
------------------------------------------------------------------------
local function bloom(intensity: number, dur: number)
	local b = Instance.new("BloomEffect")
	b.Intensity = 0
	b.Size = 40
	b.Threshold = 0.75
	b.Parent = Lighting
	tween(b, 0.08, { Intensity = intensity })
	task.delay(0.08, function()
		tween(b, dur, { Intensity = 0 })
		Debris:AddItem(b, dur + 0.1)
	end)
end
local function fireBody(bones: { { Vector3 } }, place: (number) -> CFrame?, life: number, k: number, c1: Color3, c2: Color3, rate: number?, size: number?)
	local holders = {}
	for _, b in ipairs(bones) do
		for j = 0, 1 do
			local h = piece(V(0.1, 0.1, 0.1), CF(), WHITE, 1)
			local e = Instance.new("ParticleEmitter")
			e.Texture = TEX_FIRE
			e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c2), ColorSequenceKeypoint.new(0.4, c1), ColorSequenceKeypoint.new(1, c1) })
			e.LightEmission = 0.7
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, (size or 1.4) * k), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.35, 0.6)
			e.Rate = rate or 40
			e.Speed = NumberRange.new(0.5 * k, 1.5 * k)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Acceleration = V(0, 2 * k, 0)
			e.Parent = h
			table.insert(holders, { h = h, e = e, a = b[1], b = b[2], u = (j + 0.5) / 2 })
		end
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local body = place(t)
		if not body or t > life then
			conn:Disconnect()
			for _, it in ipairs(holders) do
				it.e.Enabled = false
				Debris:AddItem(it.h, 0.8)
			end
			return
		end
		for _, it in ipairs(holders) do
			it.h.CFrame = body * CF(it.a:Lerp(it.b, it.u) * k)
		end
	end)
end

------------------------------------------------------------------------
-- 3.99.68판 극 무형검성: 보이지 않는 검기 (한 박자 늦게 빛나는 베인 자리) · 빛의 검 · 만 자루 검의 하늘
------------------------------------------------------------------------
local SW_W, SW_B, SW_G = Color3.fromRGB(240, 248, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 226, 150)
-- 빛의 검 한 자루 (칼날은 -Y 로, 칼끝이 cf 에서 len 아래). 돌려주는 것은 모든 조각과 움직일 기준 조각
-- 3.102.7판: 빛 막대 대신 진짜 검 (강철 칼날 · 가운데 홈 · 뾰족한 끝 · 금빛 코등이 · 가죽 감은 손잡이 · 자루 끝 구슬). 날 가장자리에만 푸른 검기가 가늘게 돈다
local SW_STEEL, SW_DARK, SW_GRIP = Color3.fromRGB(206, 214, 226), Color3.fromRGB(120, 128, 142), Color3.fromRGB(40, 44, 56)
local function lightSword(cf: CFrame, len: number, k: number?): ({ BasePart }, BasePart)
	local s = k or 1
	local parts = {}
	local bl = len * 0.9
	local w = 0.62 * s
	local blade = piece(V(0.12 * s, bl, w), cf * CF(0, -bl / 2, 0), SW_STEEL, 0)
	stone(blade, Enum.Material.Metal)
	table.insert(parts, blade)
	local tip = piece(V(0.12 * s, w * 0.72, w * 0.72), cf * CF(0, -bl, 0) * CFrame.Angles(math.pi / 4, 0, 0), SW_STEEL, 0)
	stone(tip, Enum.Material.Metal)
	table.insert(parts, tip)
	local fuller = piece(V(0.13 * s, bl * 0.72, w * 0.16), cf * CF(0, -bl * 0.4, 0), SW_DARK, 0)
	stone(fuller, Enum.Material.Metal)
	table.insert(parts, fuller)
	for _, sz in ipairs({ -1, 1 }) do
		local e = piece(V(0.05 * s, bl * 0.98, 0.06 * s), cf * CF(0, -bl / 2, sz * w * 0.5), SW_B, 0.3)
		table.insert(parts, e)
	end
	local guard = piece(V(0.4 * s, 0.36 * s, 2.6 * s), cf * CF(0, 0.18 * s, 0), SW_G, 0)
	stone(guard, Enum.Material.Foil)
	table.insert(parts, guard)
	for _, sz in ipairs({ -1, 1 }) do
		local b = piece(V(0.5 * s, 0.5 * s, 0.5 * s), cf * CF(0, 0.18 * s, sz * 1.35 * s), SW_G, 0, Enum.PartType.Ball)
		stone(b, Enum.Material.Foil)
		table.insert(parts, b)
	end
	local grip = piece(V(0.3 * s, 1.7 * s, 0.3 * s), cf * CF(0, 1.23 * s, 0), SW_GRIP, 0)
	stone(grip, Enum.Material.Fabric)
	table.insert(parts, grip)
	for _, y in ipairs({ 0.62, 1.84 }) do
		local band = piece(V(0.36 * s, 0.12 * s, 0.36 * s), cf * CF(0, y * s, 0), SW_G, 0)
		stone(band, Enum.Material.Foil)
		table.insert(parts, band)
	end
	local pommel = piece(V(0.58 * s, 0.58 * s, 0.58 * s), cf * CF(0, 2.35 * s, 0), SW_G, 0, Enum.PartType.Ball)
	stone(pommel, Enum.Material.Foil)
	table.insert(parts, pommel)
	return parts, blade
end
local function moveParts(parts: { BasePart }, from: CFrame, to: CFrame, t: number, style: Enum.EasingStyle?)
	for _, pt in ipairs(parts) do
		local rel = from:ToObjectSpace(pt.CFrame)
		tween(pt, t, { CFrame = to * rel }, style or Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
end
local function fadeParts(parts: { BasePart }, t: number)
	for _, pt in ipairs(parts) do
		fadeOut(pt, t)
	end
end
-- 보이지 않는 검기: 칼날 같은 가는 빛줄이 한순간 그어지고 사라진다 (얇게 · 빠르게)
local function qiSlash(a: Vector3, b: Vector3, w: number, life: number?)
	local L = (b - a).Magnitude
	if L < 0.2 then
		return
	end
	local core = piece(V(w * 0.25, w * 0.25, L), CFrame.lookAt((a + b) / 2, b), SW_W, 0)
	core.Material = Enum.Material.Neon
	local halo = piece(V(w, w * 0.12, L * 1.02), CFrame.lookAt((a + b) / 2, b), SW_B, 0.55)
	halo.Material = Enum.Material.Neon
	tween(core, life or 0.22, { Size = V(0.02, 0.02, L * 1.08), Transparency = 1 })
	tween(halo, (life or 0.22) * 1.3, { Size = V(w * 2.2, 0.02, L * 1.1), Transparency = 1 })
	Debris:AddItem(core, (life or 0.22) + 0.05)
	Debris:AddItem(halo, (life or 0.22) * 1.3 + 0.05)
end
VFX.swCut = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local dir = d.dir or V(0, 0, -1)
	local len = d.length or 34
	qiSlash(from + dir * 2, from + dir * len, 2.4, 0.3)
	-- 지나간 자리에 잘린 공기 조각이 반짝인다
	for i = 1, 10 do
		local p = from + dir * (len * i / 10)
		gEmit(p, TEX_SPARK, SW_W, SW_B, 2, 0.35, 4, 0.35)
	end
	pcall(Fx.sound, "slash", 0.8, 1.3, from)
end
VFX.swCross = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local dir = d.dir or V(0, 0, -1)
	local len = d.length or 34
	local right = V(-dir.Z, 0, dir.X)
	for i = 0, 3 do
		local c = from + dir * (len * (0.25 + i * 0.22))
		task.delay(i * 0.04, function()
			qiSlash(c - right * 5 + V(0, 3, 0), c + right * 5 - V(0, 3, 0), 1.6, 0.25)
			qiSlash(c + right * 5 + V(0, 3, 0), c - right * 5 - V(0, 3, 0), 1.6, 0.25)
			gEmit(c, TEX_SPARK, SW_W, SW_G, 6, 0.5, 10, 0.35)
		end)
	end
	shake(0.35)
end
VFX.swStorm = function(d)
	local g = ground(d.at) + V(0, 2.8, 0)
	local r = d.radius or 15
	for _ = 1, 5 do
		local a1 = math.random() * math.pi * 2
		local a2 = a1 + math.pi * (0.6 + math.random() * 0.8)
		local h1, h2 = (math.random() - 0.5) * 4, (math.random() - 0.5) * 4
		qiSlash(g + V(math.cos(a1) * r, h1, math.sin(a1) * r), g + V(math.cos(a2) * r, h2, math.sin(a2) * r), 1.2, 0.18)
	end
	gEmit(g, TEX_SPARK, SW_W, SW_B, 6, 0.4, 14, 0.3)
end
VFX.swBurst = function(d)
	local g = ground(d.at) + V(0, 2.5, 0)
	local r = d.radius or 18
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local dir = V(math.cos(a), 0, math.sin(a))
		qiSlash(g + dir * 2, g + dir * r + V(0, (math.random() - 0.5) * 3, 0), 1.4, 0.3)
	end
	Fx.ring(g - V(0, 2, 0), SW_B, 3, r * 2.2, 0.4)
	Fx.flash(g, SW_W, r * 2, 4, 0.25)
	shake(0.7)
end
-- 하늘에서 빛의 검 한 자루가 맺혀 내리꽂힌다
local function swordDrop(at: Vector3, len: number, k: number, height: number, delay: number, fall: number)
	local g = ground(at)
	local top = CF(g + V(0, height + len, 0))
	local parts = lightSword(top, len, k)
	for _, pt in ipairs(parts) do
		local t0 = pt.Transparency
		pt.Transparency = 1
		tween(pt, delay * 0.8, { Transparency = t0 })
	end
	gEmit(g + V(0, height + len * 0.5, 0), TEX_SPARK, SW_W, SW_B, 8, 0.5, 6, 0.5)
	-- 3.99.72판: 떨어지는 칼날 뒤로 빛 꼬리, 꽂히는 자리에 하늘로 솟는 빛기둥
	local blade = parts[1]
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, len * 0.45, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -len * 0.45, 0)
	a1.Parent = blade
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.25
	tr.LightEmission = 1
	tr.Color = ColorSequence.new(SW_W, SW_B)
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.FaceCamera = true
	tr.Parent = blade
	task.delay(delay, function()
		local hit = CF(g + V(0, len * 0.82, 0))
		moveParts(parts, top, hit, fall, Enum.EasingStyle.Quart)
		task.delay(fall, function()
			local pillar = piece(V(len * 4, 0.6 * k, 0.6 * k), CF(g + V(0, len * 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), SW_W, 0.1, Enum.PartType.Cylinder)
			tween(pillar, 0.35, { Size = V(len * 4, 0.05, 0.05), Transparency = 1 })
			Debris:AddItem(pillar, 0.4)
			Fx.ring(g + V(0, 0.4, 0), SW_B, 1.5, len * 0.9, 0.3)
			gEmit(g + V(0, 1, 0), TEX_SPARK, SW_W, SW_G, 14, 0.6, 14, 0.45)
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + math.random()
				qiSlash(g + V(0, 0.3, 0), g + V(math.cos(a) * len * 0.5, 0.3, math.sin(a) * len * 0.5), 0.8, 0.5)
			end
			task.delay(0.45, function()
				fadeParts(parts, 0.3)
			end)
		end)
	end)
end
VFX.swFall = function(d)
	swordDrop(d.at, 9, 1.4, 24, 0.22, 0.14)
	task.delay(0.36, function()
		shake(0.3)
	end)
end
VFX.swArray = function(d)
	local g = ground(d.at)
	local r = d.radius or 24
	-- 땅에 그려지는 검의 진: 바깥 고리 · 안 고리 · 여덟 갈래 선, 둘레에 꽂히는 검 열둘
	for _, rr in ipairs({ r, r * 0.6 }) do
		local ring = piece(V(0.2, rr * 2, rr * 2), CF(g + V(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), SW_B, 0.4, Enum.PartType.Cylinder)
		ring.Material = Enum.Material.Neon
		local inner = piece(V(0.25, rr * 2 - 1.2, rr * 2 - 1.2), CF(g + V(0, 0.17, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(16, 20, 30), 0.15, Enum.PartType.Cylinder)
		task.delay(0.7, function()
			fadeOut(ring, 0.4)
			fadeOut(inner, 0.4)
		end)
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		qiSlash(g + V(0, 0.3, 0), g + V(math.cos(a) * r, 0.3, math.sin(a) * r), 0.6, 0.8)
	end
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		task.delay(i * 0.015, function()
			swordDrop(g + V(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85), 6, 1, 10, 0.12, 0.1)
		end)
	end
	task.delay(0.45, function()
		Fx.flash(g + V(0, 4, 0), SW_W, r * 2.5, 6, 0.35)
		Fx.ring(g + V(0, 0.5, 0), SW_W, 4, r * 2.4, 0.5)
		shake(1.1)
	end)
end
-- 초 오의 만검귀종: 하늘에 만 자루 검의 고리 (세 겹, 서로 거꾸로 돈다)
local swSkyCenter: { [any]: Vector3 } = {}
VFX.swSky = function(d)
	local g = ground(d.at)
	local life = d.life or 3.4
	local key = d.m
	local center = g + V(0, 44, 0)
	swSkyCenter[key or 1] = center
	local rings = {}
	for ring = 1, 3 do
		local n = 10 + ring * 6
		local R = 10 + ring * 9
		for i = 1, n do
			local parts, _ = lightSword(CF(center), 5 + ring, 0.9)
			table.insert(rings, { parts = parts, ring = ring, a0 = i / n * math.pi * 2, R = R, y = (ring - 2) * 4 })
			for _, pt in ipairs(parts) do
				local t0 = pt.Transparency
				pt.Transparency = 1
				tween(pt, 0.4 + ring * 0.1, { Transparency = t0 })
			end
		end
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.4, { Brightness = -0.12, Contrast = 0.25, TintColor = Color3.fromRGB(215, 228, 255) })
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life then
			conn:Disconnect()
			for _, it in ipairs(rings) do
				fadeParts(it.parts, 0.3)
			end
			tween(cc, 0.5, { Brightness = 0, Contrast = 0, TintColor = WHITE })
			Debris:AddItem(cc, 0.6)
			return
		end
		for _, it in ipairs(rings) do
			local a = it.a0 + t * (it.ring % 2 == 0 and -0.6 or 0.45)
			local pos = center + V(math.cos(a) * it.R, it.y + math.sin(t * 2 + it.a0) * 0.6, math.sin(a) * it.R)
			-- 칼끝은 아래 (가운데 쪽으로 조금 기운다)
			local cf = CFrame.lookAt(pos, pos + V(0, -1, 0), V(math.cos(a), 0, math.sin(a))) * CFrame.Angles(math.rad(90), 0, 0)
			local base = it.parts[6].CFrame -- 코등이 (3.102.7판 검 조각 순서)
			for _, pt in ipairs(it.parts) do
				local rel = base:ToObjectSpace(pt.CFrame)
				pt.CFrame = cf * CF(0, 0.15, 0) * rel
			end
		end
	end)
	Fx.flash(center, SW_W, 60, 3, 0.4)
	bloom(1, 0.8)
	pcall(Fx.sound, "slash", 1, 0.6, g)
	shake(0.6)
end
VFX.swRainX = function(d)
	local g = ground(d.at)
	local sky = swSkyCenter[d.m or 1] or (g + V(0, 44, 0))
	-- 하늘의 고리에서 빛줄을 그으며 검 한 자루가 날아와 꽂힌다
	local from = sky + V((math.random() - 0.5) * 30, 0, (math.random() - 0.5) * 30)
	gStroke(from, g + V(0, 2, 0), 0.12, 0.6, 0.2, SW_W, SW_B, true, 0.3)
	task.delay(0.1, function()
		swordDrop(g, 8, 1.2, 0.5, 0.02, 0.04)
		shake(0.25)
	end)
end
VFX.swOne = function(d)
	local g = ground(d.at)
	local r = d.radius or 50
	-- 하늘의 모든 검이 하나로 모여 하늘만 한 검 한 자루가 된다
	local len = 70
	local top = CF(g + V(0, 120 + len, 0))
	local parts = lightSword(top, len, 6)
	for _, pt in ipairs(parts) do
		local t0 = pt.Transparency
		pt.Transparency = 1
		tween(pt, 0.25, { Transparency = t0 })
	end
	gSwirl(function()
		return g + V(0, 120, 0)
	end, 40, 34, 6, 0.3, SW_W, SW_B, { width = 1.2, trail = 0.4, converge = true, speed = 3 })
	task.delay(0.25, function()
		moveParts(parts, top, CF(g + V(0, len * 0.75, 0)), 0.2, Enum.EasingStyle.Quart)
	end)
	task.delay(0.45, function()
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			qiSlash(g + V(0, 0.5, 0), g + V(math.cos(a) * r, 0.5, math.sin(a) * r), 2, 0.9)
		end
		Fx.ring(g + V(0, 0.5, 0), SW_W, 6, r * 2.4, 0.6)
		Fx.ring(g + V(0, 6, 0), SW_B, 4, r * 1.8, 0.5)
		Fx.flash(g + V(0, 10, 0), SW_W, r * 3, 9, 0.5)
		bloom(1.6, 0.8)
		gEmit(g + V(0, 4, 0), TEX_SPARK, SW_W, SW_G, 90, 1.4, 40, 1)
		Fx.debris(g, 18, 40)
		shake(2)
		task.delay(0.7, function()
			fadeParts(parts, 0.5)
		end)
	end)
end
-- 검기 (패시브): 그 자리를 열십자로 한 번 더 벤다
VFX.swordQi = function(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local r = (d.radius or 8) * 0.8
	task.delay(d.delay or 0.15, function()
		local a = math.random() * math.pi
		local u = V(math.cos(a), 0, math.sin(a))
		qiSlash(at - u * r + V(0, 2, 0), at + u * r - V(0, 2, 0), 1.4, 0.22)
		qiSlash(at + V(-u.Z, 0, u.X) * r + V(0, 2, 0), at - V(-u.Z, 0, u.X) * r - V(0, 2, 0), 1.4, 0.22)
		gEmit(at, TEX_SPARK, SW_W, SW_B, 5, 0.4, 8, 0.3)
	end)
end
-- 만검귀종 (극 패시브): 머리 위에 검 열둘의 고리가 돈다. 검비는 그 고리에서 떨어진다
VFX.swHalo = function(d)
	local model = d.m
	local root = typeof(model) == "Instance" and model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local rootP = root :: BasePart
	local life = d.life or 26
	local swords = {}
	for i = 1, 12 do
		local parts = lightSword(rootP.CFrame, 3.4, 0.6)
		table.insert(swords, { parts = parts, a0 = i / 12 * math.pi * 2 })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life or not rootP.Parent or model:GetAttribute("Twilight") ~= true and t > 2 then
			conn:Disconnect()
			for _, it in ipairs(swords) do
				fadeParts(it.parts, 0.3)
			end
			return
		end
		local c = rootP.Position + V(0, 7, 0)
		for _, it in ipairs(swords) do
			local a = it.a0 + t * 0.9
			local pos = c + V(math.cos(a) * 5.5, math.sin(t * 3 + it.a0) * 0.3, math.sin(a) * 5.5)
			local cf = CFrame.lookAt(pos, pos + V(0, -1, 0), V(math.cos(a), 0, math.sin(a))) * CFrame.Angles(math.rad(90), 0, 0)
			local base = it.parts[6].CFrame -- 코등이 (3.102.7판 검 조각 순서)
			for _, pt in ipairs(it.parts) do
				local rel = base:ToObjectSpace(pt.CFrame)
				pt.CFrame = cf * CF(0, 0.15, 0) * rel
			end
		end
	end)
	Fx.flash(rootP.Position + V(0, 6, 0), SW_W, 30, 4, 0.4)
end
VFX.swRainOne = function(d)
	local g = ground(d.at)
	local from = (d.from or d.at) + V(0, 7, 0)
	gStroke(from, g + V(0, 1.5, 0), 0.1, 0.4, 0.1, SW_W, SW_B, true, 0.25)
	task.delay(0.1, function()
		swordDrop(g, 5, 0.9, 0.3, 0.01, 0.03)
	end)
end

------------------------------------------------------------------------
-- 3.99.68판 극 불사조권: 검은 불꽃과 금빛 재생. 불꽃은 검붉게 타고 끝이 금빛, 재는 잿빛으로 날린다
------------------------------------------------------------------------
local PH_K, PH_R, PH_G, PH_ASH = Color3.fromRGB(26, 10, 18), Color3.fromRGB(220, 60, 30), Color3.fromRGB(255, 205, 110), Color3.fromRGB(110, 100, 104)
-- 3.102.7판: 깃털 한 장 (깃대 · 검붉은 깃 · 안쪽 붉은 결 · 금빛 깃끝). cf 의 Z 가 깃 길이, Y 가 깃의 얇은 쪽
local function featherParts(cf: CFrame, L: number, wd: number, colA: Color3, colB: Color3): { BasePart }
	local out = {}
	local vane = piece(V(wd, 0.12, L), cf * CF(0, 0, L * 0.5), colA, 0, Enum.PartType.Ball)
	stone(vane, Enum.Material.Fabric)
	table.insert(out, vane)
	local inner = piece(V(wd * 0.55, 0.14, L * 0.8), cf * CF(wd * 0.12, 0.01, L * 0.45), colB, 0, Enum.PartType.Ball)
	stone(inner, Enum.Material.Fabric)
	table.insert(out, inner)
	local quill = piece(V(0.08, 0.16, L * 0.95), cf * CF(0, 0.02, L * 0.47), PH_G, 0)
	stone(quill, Enum.Material.Foil)
	table.insert(out, quill)
	local tipG = piece(V(wd * 0.7, 0.16, L * 0.18), cf * CF(0, 0.02, L * 0.9), PH_G, 0.15, Enum.PartType.Ball)
	table.insert(out, tipG)
	return out
end
local function blackFire(at: Vector3, n: number, size: number, speed: number, life: number?)
	gEmit(at, TEX_FIRE, PH_K, PH_R, n, size, speed, life or 0.8, 0, V(0, speed * 0.8, 0))
	gEmit(at, TEX_FIRE, PH_R, PH_G, math.floor(n * 0.6), size * 0.7, speed * 0.8, (life or 0.8) * 0.8, 0.6, V(0, speed, 0))
end
-- 불사조 (빛 줄기로 그린 새): 몸 · 목 · 머리 · 부리 · 두 날개 (세 마디씩) · 꼬리깃 다섯
local PHOENIX: { { Vector3 } } = {
	{ V(0, 0, 2), V(0, 0.4, -2) }, { V(0, 0.4, -2), V(0, 1.6, -3.4) }, { V(0, 1.6, -3.4), V(0, 1.5, -4.6) }, { V(0, 1.5, -4.6), V(0, 1.2, -5.4) },
	{ V(-0.8, 0.4, -0.5), V(-4, 1.4, 0) }, { V(-4, 1.4, 0), V(-8, 2.6, 1) }, { V(-8, 2.6, 1), V(-11, 2.2, 2.6) },
	{ V(0.8, 0.4, -0.5), V(4, 1.4, 0) }, { V(4, 1.4, 0), V(8, 2.6, 1) }, { V(8, 2.6, 1), V(11, 2.2, 2.6) },
	{ V(-4, 1.2, 0.2), V(-6, 0, 2) }, { V(4, 1.2, 0.2), V(6, 0, 2) },
	{ V(0, 0, 2), V(-1.4, -0.6, 6.4) }, { V(0, 0, 2), V(0, -0.4, 7.6) }, { V(0, 0, 2), V(1.4, -0.6, 6.4) }, { V(0, 0, 2), V(-2.6, -0.2, 5.4) }, { V(0, 0, 2), V(2.6, -0.2, 5.4) },
}
local PH_WING = { 5, 6, 7, 8, 9, 10, 11, 12 }
VFX.blackFlame = function(d)
	local at = d.at + V(0, 2, 0)
	task.delay(d.delay or 0.12, function()
		blackFire(at, 14, 2.4, 10, 0.6)
		Fx.ring(at - V(0, 1.6, 0), PH_R, 1.5, (d.radius or 9) * 2, 0.35)
	end)
end
VFX.phFeathers = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local dir = d.dir or V(0, 0, -1)
	local len = d.length or 30
	-- 3.102.7판: 진짜 깃털 다섯 장이 칼날처럼 날아가 박히고 불붙는다 (가는 검은 꼬리만 남긴다)
	for i = -2, 2 do
		local a = math.rad(i * 12)
		local dd = V(dir.X * math.cos(a) - dir.Z * math.sin(a), 0, dir.X * math.sin(a) + dir.Z * math.cos(a))
		local to = from + dd * len + V(0, (math.random() - 0.5) * 3, 0)
		gStroke(from, to, 0.06, 0.5, 0.6, PH_K, PH_R, true, 0.35)
		local fp = featherParts(CF(), 3.4, 1.1, PH_K, PH_R)
		local rel = {}
		for k, q in ipairs(fp) do
			rel[k] = q.CFrame
		end
		local t0 = os.clock()
		local T = 0.22
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local k = math.min(1, (os.clock() - t0) / T)
			local pos = from:Lerp(to, k)
			local base = CFrame.lookAt(pos, pos + dd) * CFrame.Angles(0, math.pi, k * 9)
			for qi, q in ipairs(fp) do
				if q.Parent then
					q.CFrame = base * rel[qi]
				end
			end
			if k >= 1 then
				conn:Disconnect()
				blackFire(to, 6, 1.6, 6, 0.5)
				for _, q in ipairs(fp) do
					tween(q, 0.5, { Color = PH_ASH, Transparency = 1 })
					Debris:AddItem(q, 0.55)
				end
			end
		end)
	end
	pcall(Fx.sound, "fire", 0.8, 0.9, from)
end
VFX.phPop = function(d)
	local g = ground(d.at) + V(0, 1, 0)
	-- 위에서 검은 깃털 한 줄기가 꽂히고 불꽃이 터진다
	gStroke(g + V((math.random() - 0.5) * 10, 26, (math.random() - 0.5) * 10), g, 0.14, 1.1, 0.8, PH_K, PH_G, true, 0.35)
	task.delay(0.14, function()
		blackFire(g, 16, 2.8, 12, 0.7)
		Fx.ring(g, PH_G, 1.5, (d.radius or 7) * 2.4, 0.35)
		shake(0.25)
	end)
end
-- 양옆으로 펼쳐지는 불꽃 날개 (빛 획 몇 줄기)
-- 3.102.7판 날개: 빛 줄 대신 진짜 깃털 날개 (뼈대 세 마디 · 첫째 깃 · 둘째 깃 · 덮깃). 뿌리부터 끝으로 펼쳐지고, 끝나면 깃이 타들어 가며 재로 흩어진다
local function flameWings(c: CFrame, span: number, life: number)
	local sc = span / 22
	for _, sx in ipairs({ -1, 1 }) do
		local j0 = c * CF(sx * 0.8, 1.6, 0.6)
		local j1 = c * CF(sx * span * 0.35, 1.6 + span * 0.2, 1.0)
		local j2 = c * CF(sx * span * 0.68, 1.6 + span * 0.32, 1.3)
		local j3 = c * CF(sx * span, 1.6 + span * 0.36, 2.2)
		local joints = { j0.Position, j1.Position, j2.Position, j3.Position }
		local all: { BasePart } = {}
		for i = 1, 3 do
			local a, b = joints[i], joints[i + 1]
			local bone = piece(V(0.6 * sc + 0.3, 0.6 * sc + 0.3, (b - a).Magnitude + 0.4), CFrame.lookAt((a + b) / 2, b), PH_K, 0)
			stone(bone, Enum.Material.Fabric)
			table.insert(all, bone)
		end
		local back = c.LookVector * -1
		local down = -c.UpVector
		local outv = c.RightVector * sx
		-- 줄마다: 깃 수 · 길이 · 바깥으로 기우는 정도 · 빛깔
		local rows = {
			{ n = 9, L = span * 0.55, wd = 1.5 * sc + 0.5, tilt = 0.55, ca = PH_K, cb = PH_R, from = 2, lift = 0 },
			{ n = 8, L = span * 0.36, wd = 1.3 * sc + 0.45, tilt = 0.25, ca = PH_K:Lerp(PH_R, 0.35), cb = PH_R, from = 1, lift = 0.15 },
			{ n = 7, L = span * 0.2, wd = 1.1 * sc + 0.4, tilt = 0.1, ca = PH_R:Lerp(PH_K, 0.3), cb = PH_G, from = 1, lift = 0.3 },
		}
		for ri, row in ipairs(rows) do
			for k = 1, row.n do
				local u = (k - 1) / (row.n - 1)
				local seg = row.from == 2 and (2 + u) or (1 + u * 2)
				local si = math.min(3, math.floor(seg))
				local f = seg - si
				local at = joints[si]:Lerp(joints[si + 1], f) + c.UpVector * row.lift
				local dir = (back * 0.55 + down * (0.75 - u * 0.3) + outv * (row.tilt * (0.3 + u))).Unit
				local boneDir = (joints[si + 1] - joints[si]).Unit
				local nrm = boneDir:Cross(dir)
				nrm = nrm.Magnitude > 0.01 and nrm.Unit or c.UpVector
				local cf = CFrame.fromMatrix(at, nrm:Cross(dir).Unit, nrm, -dir)
				local L = row.L * (row.from == 2 and (0.75 + u * 0.5) or (0.9 + math.sin(u * math.pi) * 0.2))
				local fp = featherParts(cf, L, row.wd, row.ca, row.cb)
				for _, q in ipairs(fp) do
					local t0 = q.Transparency
					q.Transparency = 1
					task.delay((ri - 1) * 0.04 + u * 0.12, function()
						if q.Parent then
							tween(q, 0.12, { Transparency = t0 })
						end
					end)
					table.insert(all, q)
				end
			end
		end
		-- 깃 끝을 따라 검붉은 불
		gEmit(j3.Position, TEX_FIRE, PH_K, PH_R, 8, 1.6 * sc + 0.6, 4, life, 0.4, V(0, 4, 0))
		gEmit(j2.Position, TEX_FIRE, PH_R, PH_G, 6, 1.2 * sc + 0.5, 3, life, 0.6, V(0, 4, 0))
		task.delay(life * 0.55, function()
			for _, q in ipairs(all) do
				if q.Parent then
					tween(q, life * 0.45, { Color = PH_ASH:Lerp(PH_K, 0.5), Transparency = 1, CFrame = q.CFrame - V(0, 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end
			gEmit(j2.Position, TEX_SMOKE, PH_ASH, PH_K, 6, 2 * sc + 0.6, 2, life, 0, V(0, 2, 0))
		end)
		for _, q in ipairs(all) do
			Debris:AddItem(q, life + 0.1)
		end
	end
end
VFX.phDash = function(d)
	local at = d.at + V(0, 1.5, 0)
	local from = (d.from or d.at) + V(0, 1.5, 0)
	local dir = d.dir or V(0, 0, -1)
	gStroke(from - dir * 6, at, 0.12, 2.4, 0.5, PH_K, PH_R, true, 0.5)
	flameWings(CFrame.lookAt(at, at + dir), 9, 0.35)
	blackFire(at, 10, 2.2, 8, 0.5)
end
VFX.phDive = function(d)
	local g = ground(d.at)
	local r = d.radius or 15
	gStroke(g + V(0, 30, 0), g + V(0, 1, 0), 0.16, 3, 0.4, PH_K, PH_G, true, 0.4)
	task.delay(0.15, function()
		blackFire(g + V(0, 1, 0), 30, 4, 18, 0.9)
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			gStroke(g + V(0, 0.6, 0), g + V(math.cos(a) * r, 0.6, math.sin(a) * r), 0.2, 1.4, 1, PH_R, PH_G, true, 0.6)
		end
		Fx.ring(g + V(0, 0.5, 0), PH_G, 3, r * 2.2, 0.45)
		shake(0.8)
	end)
end
VFX.phWings = function(d)
	local from = (d.from :: Vector3) + V(0, 3, 0)
	local dir = d.dir or V(0, 0, -1)
	local len = d.length or 34
	-- 등 뒤에서 하늘을 덮는 날개가 펼쳐졌다가 앞을 크게 휩쓴다
	flameWings(CFrame.lookAt(from, from + dir), 22, 0.8)
	task.delay(0.25, function()
		for i = -6, 6 do
			local a = math.rad(i * 13)
			local dd = V(dir.X * math.cos(a) - dir.Z * math.sin(a), 0, dir.X * math.sin(a) + dir.Z * math.cos(a))
			gStroke(from + dd * 3, from + dd * len + V(0, -2, 0), 0.22, 2.2, 2, i % 3 == 0 and PH_G or PH_K, PH_R, true, 0.6)
		end
		blackFire(from + dir * len * 0.5, 40, 4, 16, 0.9)
		shake(0.9)
	end)
end
VFX.phNova = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	local r = d.radius or 24
	gSwirl(function()
		return g
	end, 26, r * 0.7, 4, 0.45, PH_K, PH_R, { width = 1.4, trail = 0.5, converge = true, speed = 2.6, c3 = PH_G })
	task.delay(0.42, function()
		blackFire(g, 60, 5, 26, 1)
		Fx.ring(g - V(0, 1.5, 0), PH_G, 4, r * 2.4, 0.5)
		Fx.ring(g + V(0, 3, 0), PH_R, 3, r * 1.9, 0.45)
		Fx.flash(g, PH_G, r * 2.4, 6, 0.4)
		shake(1.3)
	end)
end
-- 초 오의 불사강림: 하늘이 재로 어두워지고 검은 불사조가 하늘을 돈다 (life 동안)
local phSkyBird: { [any]: { t0: number, c: Vector3 } } = {}
VFX.phSky = function(d)
	local g = ground(d.at)
	local life = d.life or 3.4
	local c = g + V(0, 34, 0)
	phSkyBird[d.m or 1] = { t0 = os.clock(), c = c }
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.5, { Brightness = -0.18, Contrast = 0.3, Saturation = -0.3, TintColor = Color3.fromRGB(255, 200, 170) })
	-- 내리는 재
	local ash = piece(V(120, 1, 120), CF(g + V(0, 60, 0)), WHITE, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SMOKE
	e.Color = ColorSequence.new(PH_ASH)
	e.Size = NumberSequence.new(0.6, 0.2)
	e.Lifetime = NumberRange.new(3, 5)
	e.Rate = 80
	e.Speed = NumberRange.new(3, 6)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Transparency = NumberSequence.new(0.3, 1)
	e.Parent = ash
	-- 하늘을 도는 검은 불사조 (날개는 불꽃으로 흔들린다)
	local bird = 4.2
	beamBeast(PHOENIX, function(t)
		if t > life - 0.4 then
			return nil
		end
		local a = t * 1.6
		local pos = c + V(math.cos(a) * 30, math.sin(t * 2) * 3, math.sin(a) * 30)
		local tang = V(-math.sin(a), 0, math.cos(a))
		return CFrame.lookAt(pos, pos + tang) * CFrame.Angles(0, 0, math.rad(-25))
	end, life, bird, PH_K, PH_R, { per = 3, w = 0.8, gold = { 1, 4, 7, 10 }, goldColor = PH_G, glow = true, amp = 1.4, legs = PH_WING, gallop = 7 })
	-- 3.99.72판: 뼈대를 불꽃 입자로 채운다 (선만 있던 새가 타오르는 새가 된다)
	fireBody(PHOENIX, function(t)
		if t > life - 0.4 then
			return nil
		end
		local a = t * 1.6
		local pos = c + V(math.cos(a) * 30, math.sin(t * 2) * 3, math.sin(a) * 30)
		local tang = V(-math.sin(a), 0, math.cos(a))
		return CFrame.lookAt(pos, pos + tang) * CFrame.Angles(0, 0, math.rad(-25))
	end, life, bird, PH_K, PH_G, 55, 1.6)
	bloom(0.8, life)
	task.delay(life, function()
		tween(cc, 0.6, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = WHITE })
		Debris:AddItem(cc, 0.7)
		e.Enabled = false
		Debris:AddItem(ash, 5)
	end)
	pcall(Fx.sound, "fire", 1, 0.5, g)
	shake(0.6)
end
VFX.phCircle = function(d)
	local g = ground(d.at) + V(0, 3, 0)
	local r = d.radius or 40
	-- 불사조가 크게 한 바퀴 돌며 불의 고리를 남긴다 (가운데로 끌려든다)
	gSerpent(function(u)
		local a = u * math.pi * 2.2
		return g + V(math.cos(a) * r * (1 - u * 0.3), 6 - u * 4, math.sin(a) * r * (1 - u * 0.3))
	end, 0.6, 24, 3.4, PH_K, PH_G, 0.015)
	task.delay(0.5, function()
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			blackFire(g + V(math.cos(a) * r * 0.7, -2, math.sin(a) * r * 0.7), 6, 2.4, 10, 0.7)
		end
	end)
end
VFX.phRebirthX = function(d)
	local g = ground(d.at)
	local r = d.radius or 50
	local top = g + V(0, 60, 0)
	-- 불사조가 하늘에서 내리꽂힌다 → 검은 불꽃이 터지고 잿더미 위로 금빛 기둥이 솟는다 (다시 태어난다)
	beamBeast(PHOENIX, function(t)
		if t > 0.35 then
			return nil
		end
		local q = math.min(1, t / 0.32)
		local pos = top:Lerp(g + V(0, 4, 0), q * q)
		return CFrame.lookAt(pos, pos + V(0, -1, -0.3)) -- 머리 (-Z) 가 아래로: 내리꽂힌다
	end, 0.35, 5, PH_K, PH_G, { per = 3, w = 0.9, glow = true, amp = 0.8 })
	fireBody(PHOENIX, function(t)
		if t > 0.35 then
			return nil
		end
		local q = math.min(1, t / 0.32)
		local pos = top:Lerp(g + V(0, 4, 0), q * q)
		return CFrame.lookAt(pos, pos + V(0, -1, -0.3))
	end, 0.35, 5, PH_K, PH_G, 80, 1.8)
	task.delay(0.33, function()
		bloom(1.8, 0.9)
		blackFire(g + V(0, 2, 0), 90, 7, 34, 1.2)
		for i = 1, 20 do
			local a = i / 20 * math.pi * 2
			gStroke(g + V(0, 1, 0), g + V(math.cos(a) * r, 1 + math.random() * 4, math.sin(a) * r), 0.22, 2, 2, PH_K, PH_R, true, 0.8)
		end
		Fx.ring(g + V(0, 0.5, 0), PH_R, 5, r * 2.4, 0.6)
		Fx.flash(g + V(0, 8, 0), PH_R, r * 2.6, 7, 0.4)
		Fx.debris(g, 16, 40)
		shake(1.8)
	end)
	task.delay(0.85, function()
		local pillar = piece(V(4, 1, 4), CF(g + V(0, 0.5, 0)), PH_G, 0.1, Enum.PartType.Cylinder)
		pillar.Material = Enum.Material.Neon
		pillar.CFrame = CF(g + V(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(pillar, 0.3, { Size = V(120, 9, 9), CFrame = CF(g + V(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		task.delay(0.5, function()
			fadeOut(pillar, 0.6)
		end)
		gEmit(g + V(0, 6, 0), TEX_SPARK, PH_G, WHITE, 80, 1.3, 30, 1.2)
		Fx.flash(g + V(0, 20, 0), PH_G, r * 3, 9, 0.5)
		flameWings(CF(g + V(0, 6, 0)), 30, 1)
		shake(1.2)
	end)
end
VFX.phWake = function(d)
	local g = ground(d.at) + V(0, 0.6, 0)
	blackFire(g, 8, 2.4, 5, 0.8)
end
-- 열반 (되살아남): 쓰러진 자리로 재가 빨려 들며 몸을 감싸고, 금빛으로 터지며 날개가 펼쳐진다
VFX.phRebirth = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	local r = d.radius or 20
	gSwirl(function()
		return g
	end, 30, r * 0.6, 6, 0.4, PH_ASH, PH_K, { width = 1.2, trail = 0.5, converge = true, speed = 3 })
	task.delay(0.35, function()
		blackFire(g, 50, 5, 22, 1)
		gEmit(g + V(0, 3, 0), TEX_SPARK, PH_G, WHITE, 60, 1.2, 26, 1)
		Fx.ring(g - V(0, 1.5, 0), PH_G, 4, r * 2.4, 0.5)
		Fx.flash(g, PH_G, r * 3, 8, 0.5)
		flameWings(CF(g), 14, 0.9)
		local model = d.m
		if typeof(model) == "Instance" and model:IsA("Model") then
			pcall(Fx.text, g + V(0, 6, 0), "열반", PH_G, 40, 1.2)
		end
		shake(1.2)
	end)
end
-- 불사조 화신 (극 패시브): 등에 검은 불꽃 날개가 붙어 쉬지 않고 탄다
local phoenixOn: { [Model]: boolean } = {}
local function phoenixAvatar(model: Model)
	if phoenixOn[model] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local rootP = root :: BasePart
	phoenixOn[model] = true
	local wing: { { Vector3 } } = {
		{ V(-0.6, 1.2, 0.6), V(-3, 3, 1.4) }, { V(-3, 3, 1.4), V(-6, 4.4, 2) }, { V(-6, 4.4, 2), V(-8, 3.6, 3) }, { V(-3, 2.6, 1.4), V(-5, 0.6, 2.4) },
		{ V(0.6, 1.2, 0.6), V(3, 3, 1.4) }, { V(3, 3, 1.4), V(6, 4.4, 2) }, { V(6, 4.4, 2), V(8, 3.6, 3) }, { V(3, 2.6, 1.4), V(5, 0.6, 2.4) },
	}
	beamBeast(wing, function(t)
		if not rootP.Parent or model:GetAttribute("Twilight") ~= true then
			return nil
		end
		return rootP.CFrame * CFrame.Angles(0, 0, math.sin(t * 4) * 0.04)
	end, 60, 1, PH_K, PH_R, { per = 2, w = 0.7, gold = { 3, 7 }, goldColor = PH_G, glow = true, amp = 1.2 })
	fireBody(wing, function(t)
		if not rootP.Parent or model:GetAttribute("Twilight") ~= true then
			return nil
		end
		return rootP.CFrame * CFrame.Angles(0, 0, math.sin(t * 4) * 0.04)
	end, 60, 1, PH_K, PH_G, 30, 1.2)
	local holder = piece(V(0.1, 0.1, 0.1), rootP.CFrame, WHITE, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_FIRE
	e.Color = ColorSequence.new(PH_K, PH_R)
	e.Size = NumberSequence.new(1.6, 0.2)
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e.Rate = 40
	e.Speed = NumberRange.new(2, 4)
	e.LightEmission = 0.4
	e.Parent = holder
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not rootP.Parent or model:GetAttribute("Twilight") ~= true then
			conn:Disconnect()
			phoenixOn[model] = nil
			e.Enabled = false
			Debris:AddItem(holder, 1)
			return
		end
		holder.CFrame = rootP.CFrame * CF(0, 1, 1)
	end)
end
ForgeFx.phoenixAvatar = phoenixAvatar

------------------------------------------------------------------------
-- 3.99.72판 검역 (극 무형검성 · 만검귀종의 영역 전개): 세상이 흑백으로 얼어붙고 이름이 찍힌 뒤, 둘레에 검의 벽이 솟고
--   하늘에 검 고리가 돌며, 영역 안 모든 곳을 보이지 않는 검기가 쉴 새 없이 긋는다. 땅엔 베인 금이 쌓이고, 끝나면 검이 모두 산산이 흩어진다
------------------------------------------------------------------------
VFX.swDomain = function(d)
	local g = ground(d.at)
	local R = d.radius or 45
	local cut = d.cut or 1
	local life = d.life or 9
	local cam = workspace.CurrentCamera
	local near = cam and (cam.CFrame.Position - g).Magnitude < R * 3
	-- 1) 펼쳐지는 순간: 흑백 · 강한 대비, 가운데 이름
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	if near then
		tween(cc, 0.25, { Saturation = -1, Contrast = 0.6, Brightness = -0.05, TintColor = Color3.fromRGB(220, 232, 255) })
		pcall(domainTitle, "만검귀종", "검역 전개", math.max(1.6, cut + 0.8))
	end
	bloom(2.2, 1)
	shake(1.4)
	-- 바닥: 검의 진 (세 겹 고리 · 여덟 갈래) 이 퍼지며 그려진다
	local floor = piece(V(0.2, 1, 1), CF(g + V(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(14, 16, 24), 0.2, Enum.PartType.Cylinder)
	floor.Material = Enum.Material.SmoothPlastic
	tween(floor, cut, { Size = V(0.2, R * 2, R * 2) })
	local rings = {}
	for i, rr in ipairs({ R, R * 0.7, R * 0.4 }) do
		local ring = piece(V(0.25, 1, 1), CF(g + V(0, 0.15 + i * 0.01, 0)) * CFrame.Angles(0, 0, math.rad(90)), SW_B, 0.35, Enum.PartType.Cylinder)
		tween(ring, cut * (0.6 + i * 0.15), { Size = V(0.25, rr * 2, rr * 2) })
		local hole = piece(V(0.27, 1, 1), CF(g + V(0, 0.16 + i * 0.01, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(14, 16, 24), 0.2, Enum.PartType.Cylinder)
		tween(hole, cut * (0.6 + i * 0.15), { Size = V(0.27, rr * 2 - 1.4, rr * 2 - 1.4) })
		table.insert(rings, ring)
		table.insert(rings, hole)
	end
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		task.delay(cut * 0.4, function()
			qiSlash(g + V(0, 0.3, 0), g + V(math.cos(a) * R, 0.3, math.sin(a) * R), 0.7, life - cut * 0.4)
		end)
	end
	-- 2) 둘레에 솟는 검의 벽 (큰 칼 마흔이 칼끝을 하늘로, 안쪽으로 기울어)
	local wall = {}
	task.delay(cut * 0.5, function()
		for i = 1, 40 do
			local a = i / 40 * math.pi * 2
			local at = g + V(math.cos(a) * R, 0, math.sin(a) * R)
			local len = 14 + (i % 3) * 4
			local cf = CFrame.lookAt(at, g) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.Angles(math.rad(180), 0, 0)
			local parts = lightSword(cf * CF(0, -0.5, 0), len, 2.2) -- 뒤집어 칼끝이 하늘로, 날밑이 땅에
			for _, pt in ipairs(parts) do
				local t0 = pt.Transparency
				local goal = pt.CFrame
				pt.CFrame = goal * CF(0, len, 0) -- 땅 밑에서 솟아오른다 (뒤집힌 틀이라 +Y 가 아래)
				pt.Transparency = 1
				tween(pt, 0.35 + (i % 5) * 0.04, { CFrame = goal, Transparency = t0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end
			table.insert(wall, parts)
		end
		shake(0.8)
	end)
	-- 3) 하늘의 검 고리 (기존 만검귀종 하늘을 그대로 쓴다)
	VFX.swSky({ at = d.at, life = life, m = d.m }, SW_W, SW_B, {})
	-- 4) 검기의 폭풍: 영역 안 어디서나 쉴 새 없이 (가끔 영역을 가로지르는 큰 검기)
	task.delay(cut, function()
		local t0 = os.clock()
		local nextBig = 0
		local cracks = 0
		while os.clock() - t0 < life - cut do
			for _ = 1, 7 do
				local p0 = g + V((math.random() - 0.5) * R * 1.6, 1 + math.random() * 12, (math.random() - 0.5) * R * 1.6)
				local dir = V(math.random() - 0.5, (math.random() - 0.5) * 0.8, math.random() - 0.5).Unit
				local L = 6 + math.random() * 10
				qiSlash(p0 - dir * L, p0 + dir * L, 0.9 + math.random() * 0.8, 0.12 + math.random() * 0.1)
			end
			gEmit(g + V((math.random() - 0.5) * R, 2, (math.random() - 0.5) * R), TEX_SPARK, SW_W, SW_B, 4, 0.5, 10, 0.3)
			if os.clock() >= nextBig then
				nextBig = os.clock() + 0.45
				local a = math.random() * math.pi * 2
				local u = V(math.cos(a), 0, math.sin(a))
				qiSlash(g - u * R + V(0, 3 + math.random() * 6, 0), g + u * R + V(0, 3 + math.random() * 6, 0), 3.2, 0.3)
				shake(0.25)
			end
			-- 땅에 남는 베인 금
			if cracks < 60 then
				cracks += 1
				local c0 = g + V((math.random() - 0.5) * R * 1.4, 0.25, (math.random() - 0.5) * R * 1.4)
				local a = math.random() * math.pi
				local u = V(math.cos(a), 0, math.sin(a)) * (3 + math.random() * 6)
				local crack = piece(V(0.25, 0.05, u.Magnitude * 2), CFrame.lookAt(c0, c0 + u), SW_W, 0.2)
				task.delay(life - cut - (os.clock() - t0), function()
					fadeOut(crack, 0.5)
				end)
			end
			task.wait(0.06)
		end
		-- 5) 끝: 벽의 검이 모두 산산이 흩어지고 세상의 빛깔이 돌아온다
		for _, parts in ipairs(wall) do
			for _, pt in ipairs(parts) do
				tween(pt, 0.4, { CFrame = pt.CFrame * CF(0, 6 + math.random() * 10, (math.random() - 0.5) * 20) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1 })
				Debris:AddItem(pt, 0.45)
			end
		end
		gEmit(g + V(0, 6, 0), TEX_SPARK, SW_W, SW_B, 120, 1.2, 50, 1)
		Fx.flash(g + V(0, 8, 0), SW_W, R * 3, 8, 0.4)
		bloom(1.6, 0.8)
		shake(1.2)
		for _, rp in ipairs(rings) do
			fadeOut(rp, 0.6)
		end
		fadeOut(floor, 0.6)
		tween(cc, 0.6, { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = WHITE })
		Debris:AddItem(cc, 0.7)
	end)
end

-- 3.99.72판 연타 · 강타가 맞을 때의 이 권법만의 타격
local function geukHitFx(styleId: string, pos: Vector3, big: boolean): boolean
	if styleId == "geuksword" then
		-- 맞은 자리를 보이지 않는 검기가 두세 줄 가로지르고, 한 박자 뒤 빛난다
		for i = 1, big and 3 or 2 do
			local a = math.random() * math.pi
			local u = V(math.cos(a), (math.random() - 0.5) * 0.9, math.sin(a)).Unit
			local L = big and 7 or 5
			task.delay((i - 1) * 0.03, function()
				qiSlash(pos - u * L, pos + u * L, big and 1.6 or 1.1, 0.2)
			end)
		end
		gEmit(pos, TEX_SPARK, SW_W, SW_B, big and 14 or 6, 0.5, 12, 0.35)
		if big then
			Fx.ring(pos, SW_B, 1, 10, 0.25)
			bloom(0.5, 0.25)
		end
		return true
	elseif styleId == "geukphoenix" then
		blackFire(pos, big and 18 or 8, big and 2.6 or 1.6, big and 12 or 7, 0.5)
		gEmit(pos, TEX_SPARK, PH_G, WHITE, big and 12 or 5, 0.5, 10, 0.4)
		if big then
			for i = 1, 4 do
				local a = i / 4 * math.pi * 2 + math.random()
				gStroke(pos, pos + V(math.cos(a) * 6, 2 + math.random() * 3, math.sin(a) * 6), 0.12, 0.9, 0.6, PH_K, PH_G, true, 0.3)
			end
			bloom(0.5, 0.25)
		end
		return true
	end
	return false
end
ForgeFx.geukHitFx = geukHitFx

-- 3.99.72판 평소의 기운: 극 무형검성은 등 뒤에 빛의 검 셋이 부채처럼 떠 있고, 극 불사조권은 두 주먹에서 검은 불꽃이 타오른다
local idleOn: { [Model]: string } = {}
local function idleAura(model: Model)
	local sid = model:GetAttribute("Style")
	if sid ~= "geuksword" and sid ~= "geukphoenix" then
		return
	end
	if idleOn[model] == sid then
		return
	end
	idleOn[model] = sid
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		idleOn[model] = nil
		return
	end
	local rootP = root :: BasePart
	local stuff: { any } = {}
	local swords = {}
	if sid == "geuksword" then
		for i = 1, 3 do
			local parts = lightSword(rootP.CFrame, 3.6, 0.7)
			for _, pt in ipairs(parts) do
				pt.Transparency = math.max(pt.Transparency, 0.25)
			end
			table.insert(swords, { parts = parts, i = i })
		end
	else
		for _, hand in ipairs({ "RightHand", "LeftHand" }) do
			local hp = model:FindFirstChild(hand)
			if hp and hp:IsA("BasePart") then
				local e = Instance.new("ParticleEmitter")
				e.Name = "KwonPhoenixHand"
				e.Texture = TEX_FIRE
				e.Color = ColorSequence.new(PH_K, PH_R)
				e.LightEmission = 0.5
				e.Size = NumberSequence.new(0.9, 0)
				e.Lifetime = NumberRange.new(0.3, 0.5)
				e.Rate = 30
				e.Speed = NumberRange.new(1, 2)
				e.Acceleration = V(0, 4, 0)
				e.Parent = hp
				table.insert(stuff, e)
			end
		end
	end
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = model:GetAttribute("Style")
		if not rootP.Parent or now ~= sid or model:GetAttribute("Dead") == true then
			conn:Disconnect()
			idleOn[model] = nil
			for _, it in ipairs(swords) do
				fadeParts(it.parts, 0.2)
			end
			for _, e in ipairs(stuff) do
				e:Destroy()
			end
			return
		end
		local t = os.clock()
		for _, it in ipairs(swords) do
			local off = (it.i - 2) * 0.55
			local cf = rootP.CFrame * CF(off * 3.2, 2.6 + math.abs(off) * -0.8 + math.sin(t * 2 + it.i) * 0.2, 2.2) * CFrame.Angles(0, 0, -off) * CFrame.Angles(math.rad(180), 0, 0)
			local base = it.parts[6].CFrame -- 코등이 (3.102.7판 검 조각 순서)
			for _, pt in ipairs(it.parts) do
				local rel = base:ToObjectSpace(pt.CFrame)
				pt.CFrame = cf * CF(0, 0.15, 0) * rel
			end
		end
	end)
end
------------------------------------------------------------------------
-- 3.99.92판 새 기술들을 덜 싸 보이게: 꽉 찬 네온 덩어리 (공 · 원통 · 막대) 가 장난감처럼 보였다.
--   epiece: 두께 0.5칸 이상이면 일렁이는 기운 재질 (ForceField) 로, 4칸 넘게 크면 그 모양대로 빛가루가 피어오른다 (가는 선은 네온 그대로)
--   flashL: 화면에 색을 덮는 것에 더해 둘레를 실제로 밝히는 빛이 확 켜졌다 사그라진다
------------------------------------------------------------------------
local function epiece(size: Vector3, cf: CFrame, color: Color3, alpha: number?, shape: Enum.PartType?): Part
	-- 3.99.94판: piece 가 Energy.apply 를 거치게 되어 (게임 전체 연출 파일 공통) 여기서는 그대로 넘긴다
	return piece(size, cf, color, alpha, shape)
end
local function flashL(at: Vector3, color: Color3, size: number, strength: number?, dur: number?)
	pcall(Fx.flash, at, color, size, strength or 2, dur or 0.3)
	-- 빛은 Fx.flash 하나로 (3.24.1판에 번쩍임을 줄였다). 대신 기운 껍질이 확 퍼졌다 사라진다
	local r = math.clamp(size * 0.3, 3, 24)
	local shell = piece(V(r * 0.3, r * 0.3, r * 0.3), CF(at), color:Lerp(WHITE, 0.3), 0.2, Enum.PartType.Ball)
	shell.Material = Enum.Material.ForceField
	tween(shell, 0.25, { Size = V(r, r, r), Transparency = 1 })
	Debris:AddItem(shell, 0.3)
end

------------------------------------------------------------------------
-- 3.99.79판 출석 권법 연출
--   🌟 칠성보권: 별 (빛 공 + 십자 빛살) · 별을 잇는 빛의 실 · 하늘에 걸리는 북두칠성 · 떨어지는 별
--   ⏳ 광음신권: 시계판 (눈금 열둘 · 거꾸로 도는 바늘) · 금모래 · 조금 전의 나 (잔상) · 시간이 멈춘 화면
------------------------------------------------------------------------
local STAR, STAR2, STARD = Color3.fromRGB(160, 200, 255), Color3.fromRGB(255, 236, 170), Color3.fromRGB(40, 50, 110)
-- 3.99.82판 단계마다 빛깔: 칠성 푸른 별 · 진 금빛 별 · 초 보랏빛 별
local STAR_PAL: { [string]: { Color3 } } = {
	chilseong2 = { Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 248, 215) },
	chilseong3 = { Color3.fromRGB(185, 140, 255), Color3.fromRGB(245, 230, 255) },
}
local function starPal(d: any): (Color3, Color3)
	local pl = STAR_PAL[d.style or ""]
	if pl then
		return pl[1], pl[2]
	end
	return STAR, STAR2
end
local function star(at: Vector3, size: number, life: number, c: Color3?)
	local col = c or STAR2
	local core = epiece(V(size, size, size), CF(at), WHITE, 0, Enum.PartType.Ball)
	fadeOut(core, life, V(size * 0.3, size * 0.3, size * 0.3))
	local halo = epiece(V(size * 2.4, size * 2.4, size * 2.4), CF(at), col, 0.55, Enum.PartType.Ball)
	fadeOut(halo, life * 0.8, V(size * 3.4, size * 3.4, size * 3.4))
	-- 십자 빛살 (세 축): 반짝 커졌다 가늘어진다
	for i = 1, 3 do
		local sz = i == 1 and V(size * 5, size * 0.12, size * 0.12) or (i == 2 and V(size * 0.12, size * 5, size * 0.12) or V(size * 0.12, size * 0.12, size * 5))
		local ray = epiece(sz * 0.4, CF(at) * CFrame.Angles(0, math.rad(45), 0), col, 0.1)
		tween(ray, life * 0.25, { Size = sz })
		task.delay(life * 0.25, function()
			fadeOut(ray, life * 0.75, sz * V(0.6, 0.6, 0.6))
		end)
	end
	gEmit(at, TEX_SPARK, WHITE, col, math.floor(size * 4), size * 0.4, size * 3, life * 0.8)
end
-- 북두칠성 일곱 별의 자리 (국자: 넷은 그릇, 셋은 자루). 단위 길이 1
local DIPPER = { { 1.15, -0.05 }, { 1.25, -0.95 }, { 0.15, -1.0 }, { 0, 0 }, { -0.95, 0.25 }, { -1.85, 0.5 }, { -2.8, 0.25 } }
local function dipperPoints(center: Vector3, look: Vector3, scale: number): { Vector3 }
	local right = V(-look.Z, 0, look.X)
	local out = {}
	for _, p in ipairs(DIPPER) do
		table.insert(out, center + right * (p[1] + 0.8) * scale + look * p[2] * scale)
	end
	return out
end
local function flatLook(d: any): Vector3
	local dir = typeof(d.dir) == "Vector3" and V(d.dir.X, 0, d.dir.Z) or V(0, 0, -1)
	return dir.Magnitude > 0.01 and dir.Unit or V(0, 0, -1)
end
-- 칠성 (패시브): 머리 위에서 별이 비스듬히 떨어진다
VFX.starFall = function(d)
	local STAR, STAR2 = starPal(d)
	local at = (d.at :: Vector3) + V(0, 2, 0)
	local from = at + V((math.random() - 0.5) * 16, 34, (math.random() - 0.5) * 16)
	local b = epiece(V(1.6, 1.6, 1.6), CF(from), WHITE, 0, Enum.PartType.Ball)
	local tr = gBrush(0.9, 0.35, STAR2, STAR, true)
	local t0 = os.clock()
	local dur = d.delay or 0.35
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / dur)
		local p = from:Lerp(at, k * k)
		b.CFrame = CF(p)
		tr.p.CFrame = CF(p)
		if k >= 1 then
			conn:Disconnect()
			b:Destroy()
			dropBrush(tr, 0.35)
			star(at, 2.2, 0.5, STAR2)
			Fx.ring(ground(at) + V(0, 0.3, 0), STAR, 2, (d.radius or 8) * 2, 0.4)
		end
	end)
end
VFX.starStep = function(d)
	local STAR, STAR2 = starPal(d)
	local g = ground(d.at) + V(0, 0.4, 0)
	star(g + V(0, 1.2, 0), 1.4, 0.9, STAR2)
	disc(g, 1, STAR, 0.3, 0.5, d.radius or 5)
	pcall(Fx.sound, "ping", 0.25, 1.6 + math.random() * 0.4, g)
end
-- 일곱째 걸음: 밟아 온 별 일곱이 한 줄로 이어져 번쩍인다
VFX.starChain = function(d)
	local STAR, STAR2 = starPal(d)
	local look = flatLook(d)
	local base = ground(d.at) + V(0, 1.6, 0)
	local pts = {}
	for k = 0, 6 do
		table.insert(pts, base - look * (k * 3.2))
	end
	for i = 1, 6 do
		task.delay(i * 0.03, function()
			gStroke(pts[i], pts[i + 1], 0.06, 0.25, 0.1, STAR2, STAR, true, 0.5)
		end)
	end
	task.delay(0.22, function()
		for _, p in ipairs(pts) do
			star(p, 1.8, 0.5, STAR2)
		end
		flashL(base, STAR2, 26, 2, 0.25)
		shake(0.35)
	end)
end
VFX.starMark = function(d)
	local STAR, STAR2 = starPal(d)
	local at = d.at + V(0, 5.5, 0)
	star(at, 1.3, 0.55, STAR2)
	local caster = d.m and d.m:FindFirstChild("HumanoidRootPart")
	if caster and caster:IsA("BasePart") then
		gStroke(caster.Position + V(0, 2.5, 0), at, 0.12, 0.14, 0.4, STAR, STAR2, true, 0.5)
	end
end
VFX.starNova = function(d)
	local STAR, STAR2 = starPal(d)
	local at = d.at + V(0, 3, 0)
	star(at, 2.6, 0.6, STAR2)
	Fx.ring(ground(d.at) + V(0, 0.3, 0), STAR2, 2, (d.radius or 6) * 2.2, 0.4)
	gEmit(at, TEX_SPARK, STAR2, STAR, 18, 0.6, 14, 0.5)
	shake(0.25)
end
-- 북두낙성: 하늘이 밤이 되고 머리 위에 북두칠성이 걸린다
local function nightSky(dur: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.3, { Brightness = -0.18, TintColor = Color3.fromRGB(170, 185, 255), Saturation = -0.2 })
	task.delay(dur, function()
		tween(cc, 0.5, { Brightness = 0, TintColor = WHITE, Saturation = 0 })
		Debris:AddItem(cc, 0.6)
	end)
end
VFX.dipperSky = function(d)
	local STAR, STAR2 = starPal(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local life = d.life or 1.9
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - g).Magnitude < 140 then
		nightSky(life)
		if d.vfx == "dipperHeaven" then
			domainTitle("북두개천", "일곱 별이 하늘을 연다", 2)
		else
			domainTitle("북두낙성", "일곱 별이 떨어진다", 1.4)
		end
	end
	disc(g + V(0, 0.3, 0), r, STARD, 0.45, life)
	local pts = dipperPoints(g + V(0, 30, 0), flatLook(d), r * 0.42)
	for i, p in ipairs(pts) do
		task.delay(i * 0.06, function()
			star(p, 2.6, life - i * 0.06, STAR2)
			if i > 1 then
				gStroke(pts[i - 1], p, 0.1, 0.35, 0.05, STAR, STAR2, true, life - i * 0.06)
			end
		end)
	end
	-- 하늘 둘레에 잔별
	gSwirl(function()
		return g + V(0, 24, 0)
	end, 14, r * 1.1, 8, life, STAR, STAR2, { width = 0.2, trail = 0.6, speed = 0.3 })
	pcall(Fx.sound, "ping", 0.6, 0.6, g)
end
VFX.starDrop = function(d)
	local STAR, STAR2 = starPal(d)
	local at = d.at + V(0, 2, 0)
	local from = at + V(0, 30, 0) + flatLook(d) * -6
	gStroke(from, at, 0.12, 1.1, 0.05, WHITE, STAR2, true, 0.4)
	task.delay(0.12, function()
		star(at, 2.2, 0.45, STAR2)
		Fx.ring(ground(d.at) + V(0, 0.3, 0), STAR, 2, (d.radius or 7) * 2, 0.35)
		Fx.debris(ground(d.at), 4, 10)
		pcall(Fx.sound, "heavy", 0.35, 1.3, at)
		shake(0.3)
	end)
end
VFX.dipperFall = function(d)
	local STAR, STAR2 = starPal(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local pts = dipperPoints(g + V(0, 30, 0), flatLook(d), r * 0.42)
	for i, p in ipairs(pts) do
		local to = g + (V(p.X, g.Y, p.Z) - g) * 0.5 + V(0, 1, 0)
		gStroke(p, to, 0.18, 1.4, 0.1, WHITE, STAR2, true, 0.5)
		task.delay(0.18, function()
			star(to, 3, 0.6, STAR2)
		end)
		if i == 4 then
			task.delay(0.2, function()
				bloom(1.2, 0.5)
				flashL(g + V(0, 4, 0), STAR2, r * 2.6, 6, 0.35)
				Fx.ring(g + V(0, 0.4, 0), STAR2, 4, r * 2.4, 0.5)
				Fx.ring(g + V(0, 0.4, 0), STAR, 3, r * 1.6, 0.6)
				gEmit(g + V(0, 3, 0), TEX_SPARK, STAR2, STAR, 60, 1, 26, 0.9)
				Fx.debris(g, 12, 24)
				pcall(Fx.sound, "shatter", 0.6, 0.8, g)
				shake(1.1)
			end)
		end
	end
end

local TIME, TIME2, TIMED = Color3.fromRGB(255, 214, 140), Color3.fromRGB(235, 250, 255), Color3.fromRGB(20, 40, 50)
-- 3.99.82판 단계마다 빛깔: 광음 금빛 · 진 은빛 · 초 새벽빛 (분홍 노을 · 연금)
local TIME_PAL: { [string]: { Color3 } } = {
	gwangeum2 = { Color3.fromRGB(195, 225, 255), Color3.fromRGB(255, 255, 255) },
	gwangeum3 = { Color3.fromRGB(255, 160, 150), Color3.fromRGB(255, 236, 190) },
}
local function timePal(d: any): (Color3, Color3)
	local pl = TIME_PAL[d.style or ""]
	if pl then
		return pl[1], pl[2]
	end
	return TIME, TIME2
end
-- 조금 전의 나: 몸 부위를 빛으로 떠서 그 자리에 남긴다 (조금 밀려나며 흐려진다)
local function afterimage(model: Instance?, shift: CFrame?, life: number, c: Color3?, push: Vector3?)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local n = 0
	for _, bp in ipairs(model:GetDescendants()) do
		if bp:IsA("BasePart") and bp.Name ~= "HumanoidRootPart" and bp.Transparency < 0.9 and bp.Size.Magnitude < 12 then
			n += 1
			if n > 18 then
				break
			end
			local cf = shift and (shift * bp.CFrame) or bp.CFrame
			local g = epiece(bp.Size, cf, c or TIME, 0.45)
			g.Material = Enum.Material.ForceField
			local goal: { [string]: any } = { Transparency = 1 }
			if push then
				goal.CFrame = cf + push
			end
			tween(g, life, goal, Enum.EasingStyle.Sine)
			Debris:AddItem(g, life + 0.05)
		end
	end
end
local function sand(at: Vector3, n: number, spread: number, life: number, c1: Color3, c2: Color3)
	gEmit(at, TEX_SPARK, c1, c1:Lerp(TIMED, 0.4), n, 0.25, spread, life, 0.6, V(0, -12, 0))
end
-- 시계판: 둘레 고리 · 눈금 열둘 · 거꾸로 (또는 바로) 도는 두 바늘
local function clockFace(g: Vector3, r: number, life: number, reverse: boolean, tilt: CFrame?, c1: Color3, c2: Color3)
	local base = CF(g) * (tilt or CFrame.new())
	local face = epiece(V(0.3, r * 2, r * 2), base * CFrame.Angles(0, 0, math.rad(90)), TIMED, 0.5, Enum.PartType.Cylinder)
	face.Material = Enum.Material.Glass
	Debris:AddItem(face, life + 0.3)
	task.delay(life, function()
		fadeOut(face, 0.25)
	end)
	local rim = epiece(V(0.4, r * 2.04, r * 2.04), base * CFrame.Angles(0, 0, math.rad(90)) * CF(0.1, 0, 0), c1, 0.2, Enum.PartType.Cylinder)
	Debris:AddItem(rim, life + 0.3)
	task.delay(life, function()
		fadeOut(rim, 0.25)
	end)
	local parts = {}
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local big = i % 3 == 0
		local tick = epiece(V(big and 0.9 or 0.5, 0.3, r * (big and 0.22 or 0.14)), base * CF(math.sin(a) * r * 0.86, 0.3, math.cos(a) * r * 0.86) * CFrame.Angles(0, a, 0), c2, 0.05)
		table.insert(parts, tick)
	end
	local hour = epiece(V(0.8, 0.35, r * 0.55), base, c1, 0)
	local minute = epiece(V(0.5, 0.35, r * 0.85), base, c2, 0)
	table.insert(parts, hour)
	table.insert(parts, minute)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life or not hour.Parent then
			conn:Disconnect()
			for _, p in ipairs(parts) do
				fadeOut(p, 0.25)
			end
			return
		end
		local sgn = reverse and -1 or 1
		local am, ah = sgn * t * 9, sgn * t * 1.2
		minute.CFrame = base * CFrame.Angles(0, am, 0) * CF(0, 0.4, -r * 0.42)
		hour.CFrame = base * CFrame.Angles(0, ah, 0) * CF(0, 0.45, -r * 0.27)
	end)
end
-- 잔상 (패시브): 조금 전의 내가 나타나 한 번 더 친다
VFX.timeEcho = function(d)
	local TIME, TIME2 = timePal(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local m = d.m
	if typeof(m) == "Instance" and m:IsA("Model") then
		local r0 = m:FindFirstChild("HumanoidRootPart")
		if r0 and r0:IsA("BasePart") then
			afterimage(m, nil, 0.45, TIME, (at - r0.Position) * V(0.5, 0, 0.5))
		end
	end
	task.delay(d.delay or 0.3, function()
		gEmit(at, TEX_SPARK, TIME2, TIME, 12, 0.5, 10, 0.4)
		Fx.ring(at - V(0, 2, 0), TIME, 1.5, (d.radius or 8) * 1.6, 0.3)
	end)
end
VFX.timeArrow = function(d)
	local TIME, TIME2 = timePal(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local dir = d.dir :: Vector3
	local len = d.length or 28
	gStroke(from, from + dir * len, 0.12, 0.9, 0.05, TIME2, TIME, true, 0.6)
	gStroke(from + V(0, 0.6, 0), from + dir * len + V(0, 0.6, 0), 0.16, 0.3, 0.2, TIME, TIME2, true, 0.5)
	-- 화살 끝: 금빛 촉
	local tip = epiece(V(1.4, 1.4, 4), CF(from + dir * 2, from + dir * 3), TIME2, 0)
	tween(tip, 0.14, { CFrame = CF(from + dir * len, from + dir * (len + 1)) }, Enum.EasingStyle.Linear)
	task.delay(0.14, function()
		fadeOut(tip, 0.2, V(3, 3, 8))
		flashL(from + dir * len, TIME, 16, 2, 0.2)
		sand(from + dir * len, 14, 6, 0.8, TIME, TIME2)
	end)
	afterimage(d.m, nil, 0.5, TIME2, -dir * 3)
	pcall(Fx.sound, "swing", 0.6, 1.3, from)
end
VFX.timeGhost = function(d)
	local TIME, TIME2 = timePal(d)
	local m = d.m
	local at = d.at :: Vector3
	if typeof(m) == "Instance" and m:IsA("Model") then
		local r0 = m:FindFirstChild("HumanoidRootPart")
		if r0 and r0:IsA("BasePart") then
			local to = V(at.X, r0.Position.Y, at.Z)
			local away = (r0.Position - to)
			away = away.Magnitude > 0.1 and V(away.X, 0, away.Z).Unit or V(0, 0, 1)
			local spot = to + away * 3.5
			-- 자리 옮긴 잔상: 상대 앞에 서서 반 걸음 들어가며 흐려진다
			afterimage(m, CF(spot, to) * r0.CFrame:Inverse(), 0.45, TIME, -away * 2.5)
		end
	end
	task.delay(0.12, function()
		gEmit(at + V(0, 2.5, 0), TEX_SPARK, TIME2, TIME, 14, 0.5, 10, 0.4)
		flashL(at + V(0, 2.5, 0), TIME, 10, 1.5, 0.15)
	end)
end
VFX.timeDash = function(d)
	local TIME, TIME2 = timePal(d)
	afterimage(d.m, nil, 0.6, TIME2)
	local g = ground(d.at) + V(0, 0.4, 0)
	disc(g, 1, TIME, 0.4, 0.4, d.radius or 7)
	sand(g + V(0, 2, 0), 16, 8, 0.8, TIME, TIME2)
end
VFX.timeDial = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at) + V(0, 0.35, 0)
	clockFace(g, d.radius or 13, d.life or 0.5, true, nil, TIME, TIME2)
	pcall(Fx.sound, "deflect", 0.5, 0.6, g)
end
VFX.timeSnap = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at) + V(0, 1, 0)
	local r = d.radius or 13
	Fx.ring(g, TIME2, 3, r * 2.4, 0.4)
	flashL(g + V(0, 2, 0), TIME, r * 2, 3, 0.25)
	sand(g + V(0, 4, 0), 40, 18, 1, TIME, TIME2)
	-- 되감기: 둘레에서 가운데로 빨려드는 바늘 열둘
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		gStroke(g + V(math.cos(a) * r, 2, math.sin(a) * r), g + V(0, 2, 0), 0.12, 0.3, 0.2, TIME2, TIME, true, 0.35)
	end
	shake(0.6)
end
-- 천년일순: 하늘에 해시계가 뜨고 시간이 멈춘다 (화면 빛이 빠진다)
local function timeStop(dur: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.15, { Saturation = -0.85, Contrast = 0.15, TintColor = Color3.fromRGB(235, 225, 205) })
	task.delay(dur, function()
		tween(cc, 0.35, { Saturation = 0, Contrast = 0, TintColor = WHITE })
		Debris:AddItem(cc, 0.4)
	end)
end
VFX.sunDial = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at)
	local r = d.radius or 26
	local life = d.life or 2.1
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - g).Magnitude < 150 then
		timeStop(life)
		if d.style == "gwangeum3" then
			domainTitle("억년일순", "억 년이 한순간에", 1.6)
		elseif d.style == "gwangeum2" then
			domainTitle("만년일순", "만 년이 한순간에", 1.6)
		else
			domainTitle("천년일순", "천 년이 한순간에", 1.6)
		end
	end
	-- 땅의 시계판 (거꾸로) + 하늘의 해시계 (바로, 기울어져 걸린다)
	clockFace(g + V(0, 0.35, 0), r, life, true, nil, TIME, TIME2)
	clockFace(g + V(0, 34, 0), r * 0.8, life, false, CFrame.Angles(math.rad(70), 0, 0), TIME, TIME2)
	-- 공중에 멈춘 금모래
	gSwirl(function()
		return g + V(0, 8, 0)
	end, 16, r * 0.9, 10, life, TIME, TIME2, { width = 0.25, trail = 0.8, speed = 0.15 })
	pcall(Fx.sound, "deflect", 0.8, 0.4, g)
end
VFX.hourPillar = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at)
	local col = (d.col or 1) % 3 == 0 and TIME2 or TIME
	local p = epiece(V(2.2, 60, 2.2), CF(g + V(0, 30, 0)), col, 0.15, Enum.PartType.Cylinder)
	p.CFrame = CF(g + V(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Size = V(60, 0.3, 0.3)
	tween(p, 0.08, { Size = V(60, 2.4, 2.4) })
	task.delay(0.1, function()
		fadeOut(p, 0.3, V(60, 0.2, 0.2))
	end)
	disc(g + V(0, 0.3, 0), 1, col, 0.2, 0.35, d.radius or 6)
	sand(g + V(0, 2, 0), 10, 6, 0.6, TIME, TIME2)
	pcall(Fx.sound, "ping", 0.25, 0.9 + (d.col or 1) * 0.06, g)
end
VFX.timeRelease = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at)
	local r = d.radius or 26
	bloom(1.6, 0.7)
	flashL(g + V(0, 6, 0), TIME2, r * 3, 8, 0.4)
	Fx.ring(g + V(0, 0.4, 0), TIME2, 5, r * 2.6, 0.6)
	Fx.ring(g + V(0, 0.4, 0), TIME, 4, r * 1.8, 0.7)
	Fx.ring(g + V(0, 10, 0), TIME, 2, r * 2.2, 0.5)
	-- 흘러 버린 천 년: 시곗바늘 스물넷이 사방으로 튀고 금모래가 폭풍처럼 쏟아진다
	for i = 1, 24 do
		local a = i / 24 * math.pi * 2
		gStroke(g + V(0, 3, 0), g + V(math.cos(a) * r * 1.3, math.random() * 10, math.sin(a) * r * 1.3), 0.2, 0.5, 0.3, TIME2, TIME, true, 0.6)
	end
	gEmit(g + V(0, 4, 0), TEX_SPARK, TIME, TIME2, 70, 1.1, 30, 1.1, 0.8, V(0, -8, 0))
	afterimage(d.m, nil, 0.8, TIME2)
	Fx.debris(g, 14, 30)
	pcall(Fx.sound, "shatter", 0.8, 0.6, g)
	shake(1.5)
end
-- 종겁귀원 (초 광음신권 X): 세상의 빛이 빠지고, 등 뒤에 하늘만 한 시계가 선다
VFX.eonClock = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at)
	local r = d.radius or 40
	local life = d.life or 3.1
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - g).Magnitude < 180 then
		timeStop(life)
		domainTitle("종겁귀원", "시간이 끝나는 곳", 2.2)
		bloom(0.8, 0.6)
	end
	local look = flatLook(d)
	-- 등 뒤에 곧게 선 하늘 시계 (바늘이 미친 듯 거꾸로 돈다)
	local back = g - look * (r * 0.6) + V(0, r * 0.75, 0)
	clockFace(back, r * 0.7, life, true, CFrame.lookAt(V(), look).Rotation * CFrame.Angles(math.rad(90), 0, 0), TIME, TIME2)
	clockFace(g + V(0, 0.35, 0), r, life, false, nil, TIME, TIME2)
	-- 멈춘 금모래가 하늘 가득 떠 있다
	gSwirl(function()
		return g + V(0, 12, 0)
	end, 22, r, 16, life, TIME, TIME2, { width = 0.25, trail = 1, speed = 0.08 })
	gSwirl(function()
		return back
	end, 12, r * 0.75, 4, life, TIME2, TIME, { width = 0.35, trail = 0.6, speed = -1.2, flat = true })
	pcall(Fx.sound, "deflect", 1, 0.3, g)
	shake(0.8)
end
-- 지나간 날의 나: 적 둘레에 잔상 여섯이 서서 한꺼번에 파고든다
VFX.pastLegion = function(d)
	local TIME, TIME2 = timePal(d)
	local m = d.m
	local at = d.at :: Vector3
	if typeof(m) == "Instance" and m:IsA("Model") then
		local r0 = m:FindFirstChild("HumanoidRootPart")
		if r0 and r0:IsA("BasePart") then
			local base = math.random() * math.pi * 2
			for i = 1, 6 do
				local a = base + i / 6 * math.pi * 2
				local spot = V(at.X + math.cos(a) * 5, r0.Position.Y, at.Z + math.sin(a) * 5)
				local to = V(at.X, r0.Position.Y, at.Z)
				afterimage(m, CF(spot, to) * r0.CFrame:Inverse(), 0.4, i % 2 == 0 and TIME2 or TIME, (to - spot) * 0.6)
			end
		end
	end
	task.delay(0.18, function()
		star(at + V(0, 2.5, 0), 1.6, 0.35, TIME)
		gEmit(at + V(0, 2.5, 0), TEX_SPARK, TIME2, TIME, 16, 0.5, 12, 0.4)
		Fx.ring(ground(at) + V(0, 0.3, 0), TIME, 2, 12, 0.3)
		shake(0.3)
	end)
end
-- 하늘의 시계가 산산이 깨진다: 유리 조각이 쏟아지고 멈췄던 모든 시간이 한꺼번에 터진다
VFX.clockShatter = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at)
	local r = d.radius or 40
	local look = flatLook(d)
	local back = g - look * (r * 0.6) + V(0, r * 0.75, 0)
	for i = 1, 26 do
		local sz = V(1 + math.random() * 3, 0.3, 1 + math.random() * 3)
		local p = epiece(sz, CF(back + V((math.random() - 0.5) * r, (math.random() - 0.5) * r * 0.6, (math.random() - 0.5) * 4)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), i % 3 == 0 and TIME or TIME2, 0.2)
		p.Material = Enum.Material.Glass
		local fall = V((math.random() - 0.5) * r * 1.2, -r * 0.8 - math.random() * 10, (math.random() - 0.5) * r * 1.2)
		tween(p, 0.9, { CFrame = p.CFrame * CFrame.Angles(math.random() * 4, math.random() * 4, 0) + fall, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, 1)
	end
	pcall(Fx.sound, "shatter", 1, 0.7, back)
	flashL(back, TIME2, r * 2, 6, 0.3)
	task.delay(0.12, function()
		VFX.timeRelease(d, TIME, TIME2, {})
		Fx.ring(g + V(0, 0.4, 0), TIME2, 6, r * 3, 0.8)
		bloom(2, 0.9)
		shake(2)
	end)
end
-- 3.99.82판 진 · 초 새 기술 연출
local function rootOf(m: any): BasePart?
	if typeof(m) == "Instance" and m:IsA("Model") then
		local r0 = m:FindFirstChild("HumanoidRootPart")
		if r0 and r0:IsA("BasePart") then
			return r0
		end
	end
	return nil
end
-- 칠성환: 별 일곱이 몸 둘레를 돌다가 하나씩 빠져나간다 (쏠 때마다 하나 줄어든다)
VFX.starHalo = function(d)
	local STAR, STAR2 = starPal(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local life = d.life or 1.6
	local balls = {}
	for i = 1, 7 do
		local b = epiece(V(1.3, 1.3, 1.3), CF(r0.Position), WHITE, 0, Enum.PartType.Ball)
		local h = epiece(V(2.6, 2.6, 2.6), CF(r0.Position), STAR2, 0.55, Enum.PartType.Ball)
		local tr = gBrush(0.5, 0.25, STAR2, STAR, true)
		balls[i] = { b = b, h = h, tr = tr, gone = false }
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local alive = r0.Parent ~= nil
		for i, o in ipairs(balls) do
			-- 0.25초부터 0.2초마다 하나씩 쏘아 보낸다 (서버의 starShot 과 박자를 맞춘다)
			local leave = 0.25 + (i - 1) * 0.2
			if not o.gone and (t > leave or t > life or not alive) then
				o.gone = true
				fadeOut(o.b, 0.12)
				fadeOut(o.h, 0.12)
				dropBrush(o.tr, 0.25)
			elseif not o.gone then
				local a = t * 5 + i / 7 * math.pi * 2
				local p = r0.Position + V(math.cos(a) * 4.5, 2.5 + math.sin(t * 6 + i) * 0.6, math.sin(a) * 4.5)
				o.b.CFrame = CF(p)
				o.h.CFrame = CF(p)
				o.tr.p.CFrame = CF(p)
			end
		end
		if t > life + 0.1 then
			conn:Disconnect()
		end
	end)
	pcall(Fx.sound, "ping", 0.4, 1.2, r0.Position)
end
VFX.starShot = function(d)
	local STAR, STAR2 = starPal(d)
	local r0 = rootOf(d.m)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local from = r0 and (r0.Position + V((math.random() - 0.5) * 6, 3, (math.random() - 0.5) * 6)) or (at + V(0, 10, 0))
	gStroke(from, at, 0.1, 0.5, 0.6, STAR2, STAR, true, 0.35)
	task.delay(0.1, function()
		star(at, 1.8, 0.4, STAR2)
		Fx.ring(ground(d.at) + V(0, 0.3, 0), STAR, 1.5, (d.radius or 5) * 2, 0.3)
		pcall(Fx.sound, "ping", 0.3, 1.5 + math.random() * 0.4, at)
	end)
end
-- 유성낙각: 떨어진 자리에 큰 별이 터지고 땅이 갈라진다
VFX.meteorKick = function(d)
	local STAR, STAR2 = starPal(d)
	local g = ground(d.at)
	local r = d.radius or 11
	local r0 = rootOf(d.m)
	if r0 then
		gStroke(r0.Position + V(-3, 22, 0), g + V(0, 1, 0), 0.1, 1.6, 0.05, WHITE, STAR2, true, 0.45)
	end
	star(g + V(0, 2, 0), 3.6, 0.6, STAR2)
	disc(g + V(0, 0.3, 0), 2, STAR, 0.2, 0.5, r)
	Fx.ring(g + V(0, 0.4, 0), STAR2, 3, r * 2.2, 0.45)
	gEmit(g + V(0, 2, 0), TEX_SPARK, STAR2, STAR, 34, 0.8, 20, 0.7)
	Fx.debris(g, 10, 20)
	bloom(0.6, 0.4)
	pcall(Fx.sound, "heavy", 0.7, 0.9, g)
	shake(0.9)
end
-- 회귀참: 선 자리에 시간의 닻 (멈춘 잔상 + 작은 시계판) 을 남긴다
VFX.timeAnchor = function(d)
	local TIME, TIME2 = timePal(d)
	local g = ground(d.at) + V(0, 0.35, 0)
	local life = d.life or 1
	afterimage(d.m, nil, life, TIME2)
	clockFace(g, 5, life, true, nil, TIME, TIME2)
	local pin = epiece(V(0.6, 8, 0.6), CF(g + V(0, 4, 0)), TIME, 0.1)
	Debris:AddItem(pin, life + 0.3)
	task.delay(life, function()
		fadeOut(pin, 0.25)
	end)
	pcall(Fx.sound, "deflect", 0.5, 1.4, g)
end
-- 닻으로 되감겨 돌아온다: 지나온 길에 거꾸로 흐르는 빛줄기와 금모래
VFX.timeReturn = function(d)
	local TIME, TIME2 = timePal(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local dir = flatLook(d)
	local from = at + dir * 14
	gStroke(from, at, 0.12, 0.8, 0.1, TIME2, TIME, true, 0.5)
	gStroke(from + V(0, 1.2, 0), at + V(0, 1.2, 0), 0.15, 0.3, 0.3, TIME, TIME2, true, 0.4)
	for k = 1, 4 do
		afterimage(d.m, CF(dir * (k * 3.2)), 0.3 + k * 0.05, TIME)
	end
	sand(at, 16, 8, 0.7, TIME, TIME2)
	pcall(Fx.sound, "swing", 0.6, 0.7, at)
end
-- 천시전: 멈춘 시간 속에 빛의 화살 열둘이 몸 둘레에 떠서 바깥을 겨눈다
VFX.arrowHalo = function(d)
	local TIME, TIME2 = timePal(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local life = d.life or 0.85
	local c = r0.Position + V(0, 3, 0)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local p = c + V(math.cos(a) * 5, math.sin(i * 1.7) * 1.2, math.sin(a) * 5)
		local out = p + V(math.cos(a), 0, math.sin(a))
		local ar = epiece(V(0.35, 0.35, 3.2), CF(p, out), i % 2 == 0 and TIME2 or TIME, 0.05)
		ar.Size = V(0.1, 0.1, 0.4)
		tween(ar, 0.2, { Size = V(0.35, 0.35, 3.2) })
		Debris:AddItem(ar, life + 0.2)
		task.delay(life, function()
			fadeOut(ar, 0.15)
		end)
	end
	clockFace(ground(c) + V(0, 0.35, 0), 7, life, false, nil, TIME, TIME2)
	pcall(Fx.sound, "deflect", 0.6, 1.1, c)
end
VFX.arrowVolley = function(d)
	local TIME, TIME2 = timePal(d)
	local r0 = rootOf(d.m)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local from = r0 and (r0.Position + V((math.random() - 0.5) * 8, 3 + math.random() * 2, (math.random() - 0.5) * 8)) or (at + V(0, 10, 0))
	local ar = epiece(V(0.35, 0.35, 3.2), CF(from, at), TIME2, 0)
	tween(ar, 0.1, { CFrame = CF(at, at + (at - from)) }, Enum.EasingStyle.Linear)
	task.delay(0.1, function()
		fadeOut(ar, 0.15, V(0.8, 0.8, 5))
		gEmit(at, TEX_SPARK, TIME2, TIME, 10, 0.4, 9, 0.35)
		sand(at, 8, 5, 0.5, TIME, TIME2)
	end)
	gStroke(from, at, 0.1, 0.2, 0.05, TIME, TIME2, true, 0.25)
end
------------------------------------------------------------------------
-- 3.99.84판 후반 권법 새 기술 연출 (예전엔 사신천왕권 · 천하패권 · 흑염마검장이 같은 장치를 빛깔만 바꿔 썼다)
------------------------------------------------------------------------
local function lookOf(d: any): Vector3
	local dir = typeof(d.dir) == "Vector3" and V(d.dir.X, 0, d.dir.Z) or V(0, 0, -1)
	return dir.Magnitude > 0.01 and dir.Unit or V(0, 0, -1)
end
-- 🐯 사신천왕권 ---------------------------------------------------------
VFX.ssTigerLeap = function(d)
	local g = ground(d.at)
	local look = lookOf(d)
	gClaw(g + V(0, 1.5, 0), look, 6, TIGER, TIGER2, 4)
	afterimage(d.m, nil, 0.35, TIGER2)
	gEmit(g + V(0, 1, 0), TEX_SPARK, TIGER, TIGER2, 10, 0.4, 8, 0.4)
	pcall(Fx.sound, "swing", 0.5, 1.2, g)
end
VFX.ssTigerMaul = function(d)
	local g = ground(d.at)
	local look = lookOf(d)
	-- 앞발 둘이 엇갈려 내리친다
	gClaw(g + V(0, 3, 0) - V(-look.Z, 0, look.X) * 2, look, 10, TIGER, TIGER2, 4)
	task.delay(0.08, function()
		gClaw(g + V(0, 3, 0) + V(-look.Z, 0, look.X) * 2, look, 10, TIGER2, TIGER, 4)
		Fx.ring(g + V(0, 0.3, 0), TIGER2, 2, 18, 0.35)
		Fx.debris(g, 6, 12)
		shake(0.45)
	end)
end
VFX.ssBirdWings = function(d)
	local r0 = rootOf(d.m)
	local c = r0 and r0.Position or (d.at :: Vector3)
	local look = lookOf(d)
	local right = V(-look.Z, 0, look.X)
	-- 등 뒤로 펼쳐지는 불 날개: 깃 열넷이 부채꼴로 쫙 펴진다
	for side = -1, 1, 2 do
		for i = 1, 7 do
			local a = math.rad(10 + i * 14)
			local tip = c - look * 2 + right * side * math.cos(a) * 12 + V(0, 2 + math.sin(a) * 9, 0)
			task.delay(i * 0.015, function()
				gStroke(c - look * 1.5 + V(0, 2.5, 0), tip, 0.12, 0.8 - i * 0.05, 0.6, BIRD2, BIRD, true, 0.5)
			end)
		end
	end
	gEmit(c + V(0, 3, 0), TEX_FIRE, BIRD2, BIRD, 30, 2, 12, 0.6, 1, V(0, 6, 0))
	Fx.ring(ground(c) + V(0, 0.3, 0), BIRD, 2, (d.radius or 13) * 2, 0.4)
	pcall(Fx.sound, "splash", 0.4, 1.6, c)
end
VFX.ssBirdDive = function(d)
	local at = (d.at :: Vector3) + V(0, 2, 0)
	local from = at + V((math.random() - 0.5) * 14, 18, (math.random() - 0.5) * 14)
	gSerpent(function(u)
		return from:Lerp(at, u) + V(0, math.sin(u * math.pi) * 3, 0)
	end, 0.18, 6, 0.9, BIRD, BIRD2, 0.02)
	task.delay(0.2, function()
		gEmit(at, TEX_FIRE, BIRD2, BIRD, 16, 1.4, 10, 0.5, 1, V(0, 6, 0))
		flashL(at, BIRD, 10, 2, 0.15)
	end)
end
VFX.ssBirdBurst = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		gStroke(g, g + V(math.cos(a) * 10, 2 + math.random() * 4, math.sin(a) * 10), 0.14, 0.5, 0.4, BIRD2, BIRD, true, 0.4)
	end
	gEmit(g, TEX_FIRE, BIRD2, BIRD, 30, 2.2, 16, 0.7, 1, V(0, 8, 0))
	flashL(g, BIRD2, 22, 3, 0.25)
	shake(0.4)
end
-- 청룡: 머리가 길을 따라가고 몸이 늦게 따라온다
local function azure(path: (number) -> Vector3, time: number, width: number)
	gSerpent(path, time, 16, width, AZURE, AZURE2, 0.03)
end
VFX.ssDragonRise = function(d)
	local g = ground(d.at)
	disc(g + V(0, 0.3, 0), 2, AZURE, 0.2, 0.4, d.radius or 9)
	Fx.debris(g, 8, 14)
	azure(function(u)
		local a = u * math.pi * 3
		return g + V(math.cos(a) * 3, u * 28, math.sin(a) * 3)
	end, 0.5, 1.4)
	pcall(Fx.sound, "splash", 0.6, 0.7, g)
	shake(0.4)
end
VFX.ssDragonCoil = function(d)
	local g = ground(d.at)
	local r = d.radius or 18
	azure(function(u)
		local a = u * math.pi * 2
		return g + V(math.cos(a) * r * 0.8, 4 + math.sin(u * math.pi) * 6, math.sin(a) * r * 0.8)
	end, 0.55, 1.6)
	gSwirl(function()
		return g + V(0, 3, 0)
	end, 10, r * 0.8, 3, 0.55, AZURE, AZURE2, { width = 0.4, trail = 0.4, converge = true, speed = 2 })
end
VFX.ssDragonDive = function(d)
	local from = (d.from :: Vector3)
	local look = lookOf(d)
	local len = d.length or 34
	local start = from - look * 4 + V(0, 26, 0)
	azure(function(u)
		local p = start:Lerp(from + look * len, u)
		return V(p.X, start.Y + (from.Y + 2 - start.Y) * math.min(1, u * 1.8), p.Z) + V(-look.Z, 0, look.X) * math.sin(u * math.pi * 2) * 2.5
	end, 0.4, 2.4)
	task.delay(0.3, function()
		local g = ground(from + look * len * 0.6)
		bloom(0.8, 0.5)
		flashL(g + V(0, 4, 0), AZURE2, 40, 4, 0.3)
		for k = 1, 6 do
			Fx.ring(ground(from + look * (len * k / 6)) + V(0, 0.4, 0), AZURE, 2, 14, 0.4)
		end
		Fx.debris(g, 12, 24)
		shake(1)
	end)
end
VFX.ssGodTiger = function(d)
	local at = d.at :: Vector3
	local dir = V(math.random() - 0.5, 0, math.random() - 0.5)
	dir = dir.Magnitude > 0.01 and dir.Unit or V(1, 0, 0)
	gClaw(at + V(0, 3, 0), dir, 9, TIGER, TIGER2, 4)
	afterimage(d.m, CF(at - (rootOf(d.m) or { Position = at } :: any).Position), 0.3, TIGER2)
	shake(0.2)
end
VFX.ssGodBird = function(d)
	VFX.ssBirdDive(d, WHITE, WHITE, {})
end
VFX.ssGodDragon = function(d)
	VFX.ssDragonCoil(d, WHITE, WHITE, {})
	task.delay(0.25, function()
		VFX.ssDragonCoil(d, WHITE, WHITE, {})
	end)
end
VFX.ssGodTurtle = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	-- 하늘에서 내려오는 현무의 등껍질: 육각 무늬 판 일곱이 한꺼번에 내려앉는다
	local shell = {}
	for i = 0, 6 do
		local off = i == 0 and V() or V(math.cos(i / 6 * math.pi * 2) * r * 0.45, 0, math.sin(i / 6 * math.pi * 2) * r * 0.45)
		local hx = epiece(V(1.2, r * 0.46, r * 0.46), CF(g + off + V(0, 60, 0)) * CFrame.Angles(0, i * 0.5, math.rad(90)), i == 0 and TURTLE2 or TURTLE, 0.15, Enum.PartType.Cylinder)
		hx.Material = Enum.Material.Slate
		table.insert(shell, hx)
		tween(hx, 0.35, { CFrame = CF(g + off + V(0, 1.2, 0)) * CFrame.Angles(0, i * 0.5, math.rad(90)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	task.delay(0.36, function()
		for _, hx in ipairs(shell) do
			fadeOut(hx, 0.6)
		end
		bloom(1.4, 0.6)
		flashL(g + V(0, 4, 0), TURTLE2, r * 2.6, 6, 0.35)
		Fx.ring(g + V(0, 0.4, 0), TURTLE2, 5, r * 2.4, 0.6)
		Fx.ring(g + V(0, 0.4, 0), TIGER2, 3, r * 1.6, 0.6)
		Fx.debris(g, 18, 34)
		pcall(Fx.sound, "heavy", 1, 0.5, g)
		shake(1.8)
	end)
end
-- 👑 천하패권 -----------------------------------------------------------
local CH, CH2, EARTH = Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 245, 200), Color3.fromRGB(110, 85, 60)
VFX.chStomp = function(d)
	local g = ground(d.at)
	Fx.ring(g + V(0, 0.3, 0), CH, 3, (d.radius or 10) * 2.2, 0.35)
	Fx.debris(g, 8, 14)
	gEmit(g + V(0, 1, 0), TEX_SMOKE, EARTH, EARTH:Lerp(CH2, 0.3), 14, 3, 8, 0.8, 0)
	pcall(Fx.sound, "heavy", 0.7, 0.7, g)
	shake(0.5)
end
VFX.chCrack = function(d)
	local from = d.from :: Vector3
	local look = lookOf(d)
	local len = d.length or 20
	local right = V(-look.Z, 0, look.X)
	local prev = ground(from)
	for k = 1, 8 do
		local p = ground(from + look * (len * k / 8) + right * ((math.random() - 0.5) * 3))
		task.delay(k * 0.025, function()
			local mid = (prev + p) / 2
			local seg = epiece(V(1.2, 0.4, (p - prev).Magnitude + 0.5), CF(mid + V(0, 0.2, 0), p + V(0, 0.2, 0)), CH, 0)
			fadeOut(seg, 0.9)
			gEmit(p + V(0, 1, 0), TEX_SMOKE, EARTH, EARTH, 4, 2, 5, 0.6, 0)
			prev = p
		end)
	end
	Fx.debris(ground(from + look * len), 8, 14)
	shake(0.55)
end
VFX.chPillars = function(d)
	local g = ground(d.at)
	for i = 0, 6 do
		local off = i == 0 and V() or V(math.cos(i) * 7, 0, math.sin(i) * 7)
		local h = i == 0 and 18 or 9 + math.random() * 6
		local rock = epiece(V(4, h, 4), CF(g + off - V(0, h / 2, 0)) * CFrame.Angles(0, math.random() * 3, (math.random() - 0.5) * 0.4), EARTH, 0)
		rock.Material = Enum.Material.Rock
		tween(rock, 0.15, { CFrame = rock.CFrame + V(0, h, 0) }, Enum.EasingStyle.Back)
		task.delay(0.9, function()
			tween(rock, 0.4, { CFrame = rock.CFrame - V(0, h, 0), Transparency = 1 })
			Debris:AddItem(rock, 0.45)
		end)
	end
	flashL(g + V(0, 6, 0), CH, 30, 3, 0.25)
	Fx.debris(g, 14, 28)
	bloom(0.6, 0.4)
	shake(1)
end
VFX.chAura = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	disc(g + V(0, 0.3, 0), r, CH, 0.75, d.life or 1)
	gSwirl(function()
		return g + V(0, 2, 0)
	end, 18, r, 3, d.life or 1, CH, CH2, { width = 0.5, trail = 0.5, converge = true, speed = 1.4, flat = true })
	-- 무릎 꿇리는 패기: 땅이 안으로 눌린다
	Fx.ring(g + V(0, 0.3, 0), CH2, 4, r * 2, 0.8)
	shake(0.6)
end
VFX.chLift = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2
		local p = g + V(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6)
		gStroke(p, p + V(0, 22, 0), 0.15, 0.6, 0.3, CH2, CH, true, 0.4)
	end
	gEmit(g + V(0, 2, 0), TEX_SMOKE, EARTH, CH, 30, 4, 20, 0.9, 0.2, V(0, 18, 0))
	shake(0.7)
end
VFX.chSkyFist = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	-- 하늘에서 내려오는 금빛 주먹: 큰 덩이 (주먹) 와 손목 기둥
	local fist = epiece(V(r * 0.9, r * 0.7, r * 0.9), CF(g + V(0, 90, 0)), CH, 0.05, Enum.PartType.Ball)
	local wrist = epiece(V(r * 0.5, 80, r * 0.5), CF(g + V(0, 140, 0)), CH2, 0.3, Enum.PartType.Block)
	fist.Material = Enum.Material.Neon
	tween(fist, 0.3, { CFrame = CF(g + V(0, r * 0.3, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(wrist, 0.3, { CFrame = CF(g + V(0, r * 0.3 + 45, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.3, function()
		fadeOut(fist, 0.5, V(r * 1.4, r * 0.4, r * 1.4))
		fadeOut(wrist, 0.4)
		bloom(1.8, 0.7)
		flashL(g + V(0, 6, 0), CH2, r * 3, 8, 0.4)
		Fx.ring(g + V(0, 0.4, 0), CH, 6, r * 2.6, 0.7)
		Fx.debris(g, 20, 36)
		pcall(Fx.sound, "heavy", 1, 0.4, g)
		shake(2)
	end)
end
VFX.chQuake = function(d)
	local g = ground(d.at)
	local r = d.radius or 34
	for k = 1, 3 do
		task.delay(k * 0.1, function()
			Fx.ring(g + V(0, 0.4, 0), EARTH:Lerp(CH, 0.4), 3, r * (0.8 + k * 0.4), 0.5)
			Fx.debris(g + V(math.random(-10, 10), 0, math.random(-10, 10)), 6, 18)
		end)
	end
	shake(0.8)
end
-- 🗡 흑염마검장 -----------------------------------------------------------
local HY, HY2, HYD = Color3.fromRGB(196, 70, 255), Color3.fromRGB(255, 160, 240), Color3.fromRGB(20, 8, 28)
local function blackFlame(at: Vector3, n: number, size: number, life: number)
	gEmit(at, TEX_FIRE, HYD, HY, n, size, size * 3, life, 0.3, V(0, 8, 0))
	gEmit(at, TEX_FIRE, HY, HY2, math.ceil(n / 2), size * 0.6, size * 2, life * 0.7, 1, V(0, 6, 0))
end
local function bladePiece(len: number, cf: CFrame, alpha: number?): Part
	local b = epiece(V(len * 0.12, 0.25, len), cf, HYD, alpha or 0)
	b.Material = Enum.Material.Glass
	local edge = epiece(V(len * 0.02, 0.3, len), cf * CF(len * 0.06, 0, 0), HY, 0)
	edge.Parent = b
	return b
end
VFX.hyDraw = function(d)
	local to = (d.at :: Vector3) + V(0, 2.5, 0)
	local look = lookOf(d)
	local from = to - look * 18
	gStroke(from, to, 0.06, 0.25, 0, HY2, HY, true, 0.5)
	afterimage(d.m, CF(-look * 9), 0.3, HY)
	pcall(Fx.sound, "deflect", 0.6, 0.8, to)
end
VFX.hyLateCuts = function(d)
	local c = ground(d.at) + V(0, 2.5, 0)
	local look = lookOf(d)
	local right = V(-look.Z, 0, look.X)
	for i = 1, 3 do
		task.delay(i * 0.07, function()
			local tilt = (i - 2) * 0.6
			local a = c - look * 9 + right * (3 * tilt) + V(0, 3, 0)
			local b = c + look * 9 - right * (3 * tilt) - V(0, 2, 0)
			gStroke(a, b, 0.05, 0.4, 0, HY2, HY, true, 0.5)
			blackFlame((a + b) / 2, 12, 1.4, 0.6)
		end)
	end
	task.delay(0.25, function()
		flashL(c, HY, 20, 2, 0.2)
		shake(0.4)
	end)
end
VFX.hyOrbit = function(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local life = d.life or 0.8
	local blades = { bladePiece(5, CF(r0.Position)), bladePiece(5, CF(r0.Position)) }
	local trails = { gBrush(0.4, 0.25, HY, HY2, true), gBrush(0.4, 0.25, HY, HY2, true) }
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life or not r0.Parent then
			conn:Disconnect()
			for i = 1, 2 do
				fadeOut(blades[i], 0.15)
				dropBrush(trails[i], 0.25)
			end
			return
		end
		local rr = 4 + t / life * 10
		for i = 1, 2 do
			local a = t * 14 + i * math.pi
			local p = r0.Position + V(math.cos(a) * rr, 1.5, math.sin(a) * rr)
			blades[i].CFrame = CF(p, p + V(-math.sin(a), 0, math.cos(a))) * CFrame.Angles(0, math.rad(90), 0)
			trails[i].p.CFrame = CF(p)
		end
	end)
	pcall(Fx.sound, "swing", 0.6, 0.8, r0.Position)
end
VFX.hySwordPlant = function(d)
	local g = ground(d.at)
	local b = bladePiece(9, CF(g + V(0, 30, 0)) * CFrame.Angles(math.rad(90), 0, 0))
	tween(b, 0.12, { CFrame = CF(g + V(0, 3, 0)) * CFrame.Angles(math.rad(90), 0, 0) }, Enum.EasingStyle.Linear)
	task.delay(0.12, function()
		blackFlame(g + V(0, 2, 0), 24, 2, 0.9)
		Fx.ring(g + V(0, 0.3, 0), HY, 2, 18, 0.4)
		Fx.debris(g, 6, 12)
		shake(0.5)
		task.delay(0.5, function()
			fadeOut(b, 0.3)
		end)
	end)
end
VFX.hyGiantForm = function(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local look = lookOf(d)
	local base = r0.Position - look * 6 + V(0, 18, 0)
	local b = bladePiece(30, CF(base, base + V(0, 1, 0)) * CFrame.Angles(math.rad(-90), 0, 0), 1)
	tween(b, 0.6, { Transparency = 0 })
	Debris:AddItem(b, (d.life or 0.9) + 0.1)
	gSwirl(function()
		return base
	end, 14, 10, 14, d.life or 0.9, HY, HY2, { width = 0.5, trail = 0.5, converge = true, speed = 1.5 })
	gEmit(base, TEX_FIRE, HYD, HY, 30, 4, 6, 0.9, 0.3, V(0, 4, 0))
end
VFX.hyGiantSlash = function(d)
	local from = d.from :: Vector3
	local look = lookOf(d)
	local len = d.length or 40
	local b = bladePiece(34, CF(from + V(0, 30, 0), from + V(0, 31, 0) + look) * CFrame.Angles(math.rad(-80), 0, 0))
	tween(b, 0.15, { CFrame = CF(from + look * (len * 0.5) + V(0, 2, 0), from + look * len + V(0, 2, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.15, function()
		fadeOut(b, 0.4)
		bloom(1, 0.5)
		for k = 1, 10 do
			local p = ground(from + look * (len * k / 10))
			task.delay(k * 0.02, function()
				local seg = epiece(V(1.6, 0.4, len / 10 + 0.6), CF(p + V(0, 0.2, 0), p + V(0, 0.2, 0) + look), HY, 0)
				fadeOut(seg, 1.2)
			end)
		end
		flashL(from + look * len * 0.5, HY, 40, 4, 0.3)
		pcall(Fx.sound, "shatter", 0.7, 0.6, from)
		shake(1.2)
	end)
end
VFX.hyRiftFlames = function(d)
	local from = d.from :: Vector3
	local look = lookOf(d)
	local len = d.length or 40
	for k = 1, 8 do
		task.delay(k * 0.05, function()
			local p = ground(from + look * (len * k / 8))
			local col = epiece(V(3, 16, 3), CF(p + V(0, 8, 0)), HYD, 0.2, Enum.PartType.Block)
			fadeOut(col, 0.5, V(1, 22, 1))
			blackFlame(p + V(0, 3, 0), 14, 2, 0.8)
		end)
	end
end
VFX.hyCircle = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	local life = d.life or 2.4
	disc(g + V(0, 0.3, 0), r, HYD, 0.35, life)
	-- 땅에서 솟는 마검 여섯
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local p = g + V(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85)
		local b = bladePiece(10, CF(p - V(0, 6, 0)) * CFrame.Angles(math.rad(90), 0, 0))
		tween(b, 0.25, { CFrame = CF(p + V(0, 4, 0)) * CFrame.Angles(math.rad(90), 0, 0) }, Enum.EasingStyle.Back)
		Debris:AddItem(b, life + 0.3)
		task.delay(life, function()
			fadeOut(b, 0.25)
		end)
		blackFlame(p + V(0, 1, 0), 10, 1.6, 0.8)
	end
	shake(0.6)
end
VFX.hyFlameRing = function(d)
	local g = ground(d.at)
	local r = d.radius or 12
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		blackFlame(g + V(math.cos(a) * r * 0.9, 1, math.sin(a) * r * 0.9), 6, 1.8, 0.6)
	end
	Fx.ring(g + V(0, 0.4, 0), HY, 3, r * 2.1, 0.45)
	shake(0.4)
end
VFX.hyDemonSword = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	local b = bladePiece(60, CF(g + V(0, 120, 0)) * CFrame.Angles(math.rad(90), 0, 0))
	tween(b, 0.3, { CFrame = CF(g + V(0, 26, 0)) * CFrame.Angles(math.rad(90), 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.3, function()
		bloom(2, 0.8)
		flashL(g + V(0, 6, 0), HY2, r * 3, 8, 0.4)
		Fx.ring(g + V(0, 0.4, 0), HY, 6, r * 2.6, 0.7)
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			local p = g + V(math.cos(a) * r * 0.7, 0, math.sin(a) * r * 0.7)
			local col = epiece(V(3, 30, 3), CF(p + V(0, 15, 0)), HYD, 0.15)
			fadeOut(col, 0.8, V(1, 40, 1))
			blackFlame(p + V(0, 2, 0), 16, 2.4, 1)
		end
		Fx.debris(g, 18, 34)
		pcall(Fx.sound, "shatter", 1, 0.5, g)
		shake(2)
		task.delay(0.8, function()
			fadeOut(b, 0.5)
		end)
	end)
end
-- ✨ 신 삼재권 (삼재천진) ---------------------------------------------------
local SJ = { Color3.fromRGB(190, 225, 255), Color3.fromRGB(255, 200, 120), Color3.fromRGB(255, 245, 220) } -- 하늘 · 땅 · 사람
local triadPts: { [any]: { Vector3 } } = {}
VFX.snTriad = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local life = d.life or 1.6
	local look = lookOf(d)
	local pts = {}
	for i = 1, 3 do
		local a = math.atan2(look.Z, look.X) + (i - 1) / 3 * math.pi * 2
		local p = g + V(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85)
		pts[i] = p + V(0, 12, 0)
		local pil = epiece(V(3, 24, 3), CF(p - V(0, 12, 0)), SJ[i], 0.1, Enum.PartType.Cylinder)
		pil.CFrame = CF(p - V(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		pil.Size = V(24, 3, 3)
		tween(pil, 0.25, { CFrame = CF(p + V(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, Enum.EasingStyle.Back)
		Debris:AddItem(pil, life + 0.4)
		task.delay(life, function()
			fadeOut(pil, 0.3)
		end)
		gStroke(p + V(0, 0.4, 0), g + V(math.cos(a + math.pi * 2 / 3) * r * 0.85, 0.4, math.sin(a + math.pi * 2 / 3) * r * 0.85), 0.2, 0.4, 0, SJ[i], WHITE, true, life)
	end
	if d.m then
		triadPts[d.m] = pts
	end
	Fx.debris(g, 10, 20)
	shake(0.6)
end
VFX.snBeam = function(d)
	local col = SJ[d.col or 1] or SJ[1]
	local pts = d.m and triadPts[d.m]
	local from = pts and pts[d.col or 1] or ((d.at :: Vector3) + V(0, 20, 0))
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	gStroke(from, at, 0.08, 0.9, 0, WHITE, col, true, 0.35)
	task.delay(0.08, function()
		gEmit(at, TEX_SPARK, WHITE, col, 14, 0.6, 12, 0.4)
		flashL(at, col, 10, 2, 0.15)
	end)
end
VFX.snUnity = function(d)
	local g = ground(d.at)
	local r = d.radius or 22
	local pts = d.m and triadPts[d.m]
	local mid = g + V(0, 8, 0)
	if pts then
		for i, p in ipairs(pts) do
			gStroke(p, mid, 0.12, 1.2, 0, WHITE, SJ[i], true, 0.4)
		end
		triadPts[d.m] = nil
	end
	task.delay(0.12, function()
		bloom(1.4, 0.6)
		flashL(mid, WHITE, r * 3, 6, 0.35)
		for i = 1, 3 do
			Fx.ring(g + V(0, 0.4 + i, 0), SJ[i], 4, r * (1.6 + i * 0.4), 0.6)
		end
		Fx.debris(g, 16, 30)
		shake(1.4)
	end)
end
-- 🐉 초 천룡파천장 (천룡파천) ------------------------------------------------
local CR, CR2 = Color3.fromRGB(255, 210, 80), Color3.fromRGB(120, 255, 220)
VFX.crSkyTear = function(d)
	local r0 = rootOf(d.m)
	local c = (r0 and r0.Position or (d.at :: Vector3)) - lookOf(d) * 10 + V(0, 50, 0)
	-- 하늘이 찢어지는 금: 지그재그 금빛 줄 여럿
	for i = 1, 6 do
		local a = c + V((math.random() - 0.5) * 30, (math.random() - 0.5) * 10, (math.random() - 0.5) * 6)
		gStroke(c, a, 0.15, 0.6, 2, CR, WHITE, true, 0.9)
	end
	gEmit(c, TEX_SMOKE, Color3.fromRGB(200, 200, 210), Color3.fromRGB(120, 120, 130), 30, 8, 10, 1.2, 0)
	-- 금에서 내민 천룡의 머리 (큰 빛 덩이 + 두 눈)
	local head = epiece(V(10, 8, 14), CF(c), CR, 0.2, Enum.PartType.Ball)
	tween(head, 0.6, { CFrame = CF(c - V(0, 6, 0)) }, Enum.EasingStyle.Sine)
	Debris:AddItem(head, (d.life or 0.9) + 0.1)
	for s = -1, 1, 2 do
		local eye = epiece(V(1.4, 1.4, 1.4), CF(c + V(s * 2.5, 1.5, -6)), CR2, 0, Enum.PartType.Ball)
		tween(eye, 0.6, { CFrame = CF(c + V(s * 2.5, -4.5, -6)) }, Enum.EasingStyle.Sine)
		Debris:AddItem(eye, (d.life or 0.9) + 0.1)
	end
	pcall(Fx.sound, "heavy", 0.8, 0.4, c)
	shake(0.6)
end
VFX.crDragonDive = function(d)
	local from = d.from :: Vector3
	local look = lookOf(d)
	local len = d.length or 40
	local start = from - look * 10 + V(0, 44, 0)
	gSerpent(function(u)
		local p = start:Lerp(from + look * len + V(0, 2, 0), u)
		return p + V(-look.Z, 0, look.X) * math.sin(u * math.pi * 3) * 4
	end, 0.45, 22, 3.2, CR, CR2, 0.03)
	task.delay(0.35, function()
		bloom(1, 0.5)
		for k = 1, 8 do
			Fx.ring(ground(from + look * (len * k / 8)) + V(0, 0.4, 0), CR, 2, 16, 0.4)
		end
		flashL(from + look * len * 0.6, CR2, 46, 4, 0.3)
		shake(1.2)
	end)
end
VFX.crScaleBurst = function(d)
	local g = ground(d.at) + V(0, 2, 0)
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		local sc = epiece(V(1.6, 0.3, 2.2), CF(g, g + V(math.cos(a), 0.3, math.sin(a))), i % 2 == 0 and CR or CR2, 0)
		tween(sc, 0.45, { CFrame = sc.CFrame + V(math.cos(a) * 16, 4 + math.random() * 6, math.sin(a) * 16), Transparency = 1 })
		Debris:AddItem(sc, 0.5)
	end
	Fx.ring(ground(d.at) + V(0, 0.4, 0), CR, 3, (d.radius or 14) * 2.2, 0.5)
	Fx.debris(ground(d.at), 12, 22)
	shake(0.8)
end
-- 🐲 진 천룡파천장 G 진룡파지: 금룡의 앞발이 땅을 움켜쥐어 들어 올렸다가 짓뭉갠다
local JL, JL2 = Color3.fromRGB(255, 195, 60), Color3.fromRGB(255, 248, 215)
VFX.jlClawGrip = function(d)
	local g = ground(d.at)
	local r = d.radius or 18
	-- 하늘에서 내려온 발톱 다섯이 둘레 땅에 박혔다가 가운데로 긁어 모은다
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local tip = g + V(math.cos(a) * r, 0.5, math.sin(a) * r)
		gStroke(tip + V(0, 30, 0), tip, 0.12, 1.4, 0.2, JL2, JL, true, 0.5)
		task.delay(0.15, function()
			gStroke(tip, g + V(math.cos(a) * r * 0.3, 0.5, math.sin(a) * r * 0.3), 0.3, 1.2, 0.4, JL, JL2, true, 0.6)
			Fx.debris(tip, 4, 8)
		end)
	end
	pcall(Fx.sound, "heavy", 0.6, 0.6, g)
	shake(0.5)
end
VFX.jlEarthLift = function(d)
	local g = ground(d.at)
	local r = d.radius or 18
	local slab = epiece(V(r * 1.6, 3, r * 1.6), CF(g - V(0, 1.5, 0)), Color3.fromRGB(120, 95, 70), 0, Enum.PartType.Cylinder)
	slab.CFrame = CF(g - V(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	slab.Size = V(3, r * 1.6, r * 1.6)
	slab.Material = Enum.Material.Rock
	tween(slab, 0.25, { CFrame = CF(g + V(0, 8, 0)) * CFrame.Angles(0.15, 0, math.rad(90)) }, Enum.EasingStyle.Back)
	Debris:AddItem(slab, 1.2)
	task.delay(0.45, function()
		tween(slab, 0.15, { CFrame = CF(g - V(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.6 })
		task.delay(0.3, function()
			fadeOut(slab, 0.3)
		end)
	end)
	gEmit(g + V(0, 2, 0), TEX_SMOKE, Color3.fromRGB(140, 115, 90), JL, 26, 4, 14, 0.9, 0.1, V(0, 10, 0))
	Fx.debris(g, 12, 22)
	shake(0.7)
end
VFX.jlPawSlam = function(d)
	local g = ground(d.at)
	local r = d.radius or 18
	local paw = epiece(V(r * 1.2, r * 0.6, r * 1.2), CF(g + V(0, 70, 0)), JL, 0.1, Enum.PartType.Ball)
	tween(paw, 0.25, { CFrame = CF(g + V(0, r * 0.25, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i = 1, 4 do
		local a = (i - 2.5) * 0.45
		local claw = epiece(V(1.4, 1.4, r * 0.5), CF(g + V(0, 70, 0)), JL2, 0)
		tween(claw, 0.25, { CFrame = CF(g + V(math.sin(a) * r * 0.55, 1, math.cos(a) * r * 0.55), g + V(math.sin(a) * r * 2, 0, math.cos(a) * r * 2)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(claw, 0.9)
		task.delay(0.6, function()
			fadeOut(claw, 0.25)
		end)
	end
	task.delay(0.25, function()
		fadeOut(paw, 0.4, V(r * 1.6, r * 0.3, r * 1.6))
		bloom(1.2, 0.6)
		flashL(g + V(0, 4, 0), JL2, r * 3, 6, 0.35)
		Fx.ring(g + V(0, 0.4, 0), JL, 5, r * 2.6, 0.6)
		Fx.debris(g, 18, 30)
		pcall(Fx.sound, "heavy", 1, 0.45, g)
		shake(1.5)
	end)
end
VFX.jlBreath = function(d)
	local from = (d.from :: Vector3) + V(0, 3, 0)
	local look = lookOf(d)
	local len = d.length or 30
	for k = 1, 7 do
		task.delay(k * 0.03, function()
			local p = from + look * (len * k / 7)
			gEmit(p, TEX_FIRE, JL2, JL, 12, 3 + k * 0.4, 8, 0.6, 1, look * 10)
		end)
	end
	gStroke(from, from + look * len, 0.2, 2.4, 0.6, JL2, JL, true, 0.5)
	flashL(from + look * len * 0.5, JL, 30, 3, 0.25)
	shake(0.6)
end
------------------------------------------------------------------------
-- 3.99.86판 화신 기술 연출 (평소 기술의 연출은 쓰지 않는다)
------------------------------------------------------------------------
local function camNear(at: Vector3, r: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - at).Magnitude < r
end
-- 🖌 혼돈화신 -----------------------------------------------------------
VFX.inkRain = function(d)
	local at = d.at :: Vector3
	for i = 1, 7 do
		local x, z = (math.random() - 0.5) * 6, (math.random() - 0.5) * 6
		task.delay(i * 0.03, function()
			local top = at + V(x, 26, z)
			local drop = epiece(V(0.4, 3.5, 0.4), CF(top), INK2, 0.05)
			tween(drop, 0.16, { CFrame = CF(ground(at + V(x, 0, z)) + V(0, 1, 0)) }, Enum.EasingStyle.Linear)
			task.delay(0.16, function()
				fadeOut(drop, 0.1)
				disc(ground(at + V(x, 0, z)) + V(0, 0.2, 0), 0.6, INK2, 0.1, 0.7, 2.4)
			end)
		end)
	end
	task.delay(0.22, function()
		gEmit(at + V(0, 2, 0), TEX_SMOKE, INK2, INKEDGE, 8, 1.6, 4, 0.6, 0)
	end)
end
VFX.inkSplash = function(d)
	local g = ground(d.at) + V(0, 0.3, 0)
	local r = d.radius or 10
	disc(g, 1, INK2, 0.05, 1.2, r)
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		inkStroke(g + V(0, 0.5, 0), g + V(math.cos(a) * r * 1.2, 0.5, math.sin(a) * r * 1.2), 0.12, 0.7, 0.6, i % 4 == 0)
	end
	pcall(Fx.sound, "splash", 0.6, 0.6, g)
	shake(0.35)
end
VFX.inkClone = function(d)
	local r0 = rootOf(d.m)
	local at = d.at :: Vector3
	if r0 then
		local to = V(at.X, r0.Position.Y, at.Z)
		local start = r0.Position + V((math.random() - 0.5) * 6, 0, (math.random() - 0.5) * 6)
		afterimage(d.m, CF(start, to) * r0.CFrame:Inverse(), 0.3, INK2, (to - start) * 0.9)
		inkStroke(start + V(0, 2.5, 0), at + V(0, 2.5, 0), 0.14, 0.6, 1.2, false)
	end
	task.delay(0.15, function()
		gEmit(at + V(0, 2.5, 0), TEX_SMOKE, INK2, INKEDGE, 14, 2, 8, 0.6, 0)
		gEmit(at + V(0, 2.5, 0), TEX_SPARK, INKGOLD, INKGOLD, 6, 0.4, 8, 0.3)
	end)
end
-- 땅에 한 획으로 쓰는 큰 글자: 원을 그리고 가운데로 힘 있게 긋는 다섯 획
local GLYPH = { { V(-0.8, 0, -0.7), V(0.8, 0, -0.7) }, { V(0, 0, -0.95), V(0, 0, 0.95) }, { V(-0.7, 0, 0.1), V(0.7, 0, 0.1) }, { V(-0.6, 0, 0.75), V(0.2, 0, 0.35) }, { V(0.1, 0, 0.35), V(0.75, 0, 0.8) } }
VFX.inkGlyph = function(d)
	local g = ground(d.at) + V(0, 0.5, 0)
	local r = d.radius or 30
	local life = d.life or 1.3
	disc(g - V(0, 0.2, 0), r, Color3.fromRGB(235, 228, 210), 0.6, life + 0.3)
	-- 하늘의 붓: 획마다 붓끝이 하늘에서 내려와 긋는다
	for i, s in ipairs(GLYPH) do
		task.delay((i - 1) * life / #GLYPH, function()
			local a, b = g + s[1] * r * 0.8, g + s[2] * r * 0.8
			inkStroke(a + V(0, 30, 0), a, 0.06, 1.2, 0.3, false)
			task.delay(0.06, function()
				inkStroke(a, b, life / #GLYPH * 0.9, 3.2, 1.5, i == #GLYPH)
			end)
			pcall(Fx.sound, "swing", 0.5, 0.5, a)
		end)
	end
	shake(0.4)
end
VFX.inkGlyphBurst = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	bloom(1.2, 0.6)
	flashL(g + V(0, 4, 0), INKGOLD, r * 2.6, 6, 0.35)
	for i, s in ipairs(GLYPH) do
		local a, b = g + s[1] * r * 0.8, g + s[2] * r * 0.8
		for k = 0, 4 do
			local p = a:Lerp(b, k / 4)
			gEmit(p + V(0, 1, 0), TEX_SMOKE, INK2, INKGOLD, 6, 2.4, 12, 0.7, 0.3, V(0, 10, 0))
		end
		gStroke(a + V(0, 1, 0), b + V(0, 1, 0), 0.08, 1.4, 0, INKGOLD, WHITE, true, 0.4)
		local _ = i
	end
	Fx.ring(g + V(0, 0.5, 0), INKGOLD, 5, r * 2.4, 0.6)
	Fx.debris(g, 14, 26)
	shake(1.4)
end
VFX.inkNet = function(d)
	local g = ground(d.at)
	local r = d.radius or 44
	local life = d.life or 3
	if camNear(g, 170) then
		domainTitle("萬墨天羅", "만묵천라 · 먹의 그물", 2)
	end
	inkScreen(math.min(life, 3))
	-- 하늘에서 천천히 내려앉는 그물: 가로 · 세로 먹줄 일곱씩 + 교차점마다 작은 글자
	local top = g + V(0, 40, 0)
	for i = -3, 3 do
		local off = i / 3 * r * 0.85
		task.delay(0.05 * (i + 3), function()
			inkStroke(top + V(-r * 0.85, 0, off), top + V(r * 0.85, 0, off), 0.3, 0.8, 2, false)
			inkStroke(top + V(off, 0, -r * 0.85), top + V(off, 0, r * 0.85), 0.3, 0.8, 2, false)
		end)
	end
	task.delay(0.5, function()
		calligraphy(top + V(0, 6, 0), "封", life - 0.6)
	end)
	gSwirl(function()
		return g + V(0, 20, 0)
	end, 16, r * 0.9, 20, life, INK2, INKEDGE, { width = 0.6, trail = 0.8, speed = 0.3, glow = false })
	shake(0.6)
end
VFX.inkSeal = function(d)
	local at = (d.at :: Vector3) + V(0, 3, 0)
	-- 봉인의 글자: 먹 동그라미에 금빛 가로획 · 세로획
	local ring = epiece(V(0.3, 7, 7), CF(at) * CFrame.Angles(0, 0, math.rad(90)), INK2, 0.1, Enum.PartType.Cylinder)
	fadeOut(ring, 0.5, V(0.1, 10, 10))
	gStroke(at + V(-2.5, 1.5, 0), at + V(2.5, 1.5, 0), 0.08, 0.5, 0.1, INKGOLD, WHITE, true, 0.35)
	gStroke(at + V(0, 3, 0), at + V(0, -2.5, 0), 0.1, 0.5, 0.1, INKGOLD, WHITE, true, 0.35)
	task.delay(0.15, function()
		gEmit(at, TEX_SMOKE, INK2, INKGOLD, 14, 2, 10, 0.6, 0.3)
		flashL(at, INKGOLD, 12, 2, 0.15)
	end)
end
VFX.inkNetBurst = function(d)
	local g = ground(d.at)
	local r = d.radius or 44
	-- 그물이 한 점으로 조였다가 산산이 흩어진다
	gSwirl(function()
		return g + V(0, 10, 0)
	end, 24, r, 12, 0.35, INK2, INKGOLD, { width = 0.8, trail = 0.4, converge = true, speed = 3, glow = false })
	task.delay(0.35, function()
		bloom(1.6, 0.7)
		flashL(g + V(0, 8, 0), INKGOLD, r * 2.8, 8, 0.4)
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			inkStroke(g + V(0, 8, 0), g + V(math.cos(a) * r, 2 + math.random() * 12, math.sin(a) * r), 0.2, 1.4, 2, i % 3 == 0)
		end
		Fx.ring(g + V(0, 0.5, 0), INK2, 6, r * 2.4, 0.7)
		Fx.debris(g, 18, 34)
		pcall(Fx.sound, "splash", 1, 0.4, g)
		shake(1.8)
	end)
end
-- 🗡 만검귀종 -----------------------------------------------------------
VFX.swHorizon = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local look = lookOf(d)
	local len = d.length or 50
	-- 아무것도 없다가, 아주 가는 흰 줄 하나
	local line = epiece(V(0.05, 0.05, len), CFrame.lookAt(from + look * len / 2, from + look * len), WHITE, 0)
	tween(line, 0.12, { Size = V(0.12, 0.12, len) })
	Debris:AddItem(line, 0.6)
	task.delay(0.4, function()
		fadeOut(line, 0.1)
	end)
end
VFX.swHorizonSplit = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local look = lookOf(d)
	local len = d.length or 50
	local right = V(-look.Z, 0, look.X)
	-- 세상이 줄을 따라 어긋난다: 위아래 두 장의 빛판이 반대로 밀리며 사라진다
	for s = -1, 1, 2 do
		local plate = epiece(V(len, 6, 0.1), CFrame.lookAt(from + look * len / 2 + V(0, s * 3, 0), from + look * len / 2 + V(0, s * 3, 0) + right) , SW_B, 0.6)
		tween(plate, 0.35, { CFrame = plate.CFrame + look * (s * 4), Transparency = 1 })
		Debris:AddItem(plate, 0.4)
	end
	qiSlash(from, from + look * len, 2.2, 0.35)
	for k = 1, 8 do
		gEmit(from + look * (len * k / 8), TEX_SPARK, SW_W, SW_B, 6, 0.4, 10, 0.35)
	end
	flashL(from + look * len * 0.5, SW_W, 40, 3, 0.2)
	pcall(Fx.sound, "deflect", 0.8, 0.6, from)
	shake(0.8)
end
VFX.swBlink = function(d)
	local r0 = rootOf(d.m)
	local at = d.at :: Vector3
	if r0 then
		local to = V(at.X, r0.Position.Y, at.Z)
		local away = r0.Position - to
		away = away.Magnitude > 0.1 and V(away.X, 0, away.Z).Unit or V(0, 0, 1)
		local spot = to - away * 3.5 -- 적의 등 뒤
		afterimage(d.m, CF(spot, to) * r0.CFrame:Inverse(), 0.25, SW_W)
	end
	qiSlash(at + V(-3, 4.5, 0), at + V(3, 0.5, 0), 1.2, 0.2)
	gEmit(at + V(0, 2.5, 0), TEX_SPARK, SW_W, SW_B, 8, 0.4, 10, 0.3)
end
VFX.swSheath = function(d)
	local g = ground(d.at) + V(0, 2.5, 0)
	local r = d.radius or 14
	-- 칼을 거두는 소리와 함께 둘레에 칼금 여덟이 한꺼번에
	pcall(Fx.sound, "deflect", 1, 1.3, g)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local p = g + V(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6)
		local t = V(-math.sin(a), 0, math.cos(a))
		qiSlash(p - t * 4 + V(0, 1.5, 0), p + t * 4 - V(0, 1, 0), 1.4, 0.25)
	end
	Fx.ring(g - V(0, 2, 0), SW_B, 2, r * 2.2, 0.35)
	shake(0.5)
end
VFX.swGather = function(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local hand = r0.Position + V(0, 3, 0)
	-- 머리 위 고리의 검 열둘이 손으로 빨려 든다
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local p = r0.Position + V(math.cos(a) * 6, 9, math.sin(a) * 6)
		local parts, _ = lightSword(CF(p) * CFrame.Angles(math.pi, 0, 0), 4, 0.6)
		moveParts(parts, CF(p) * CFrame.Angles(math.pi, 0, 0), CF(hand) * CFrame.Angles(math.pi, 0, 0), 0.4)
		task.delay(0.4, function()
			fadeParts(parts, 0.1)
		end)
	end
	task.delay(0.45, function()
		flashL(hand, SW_W, 18, 3, 0.2)
		pcall(Fx.sound, "deflect", 0.8, 0.5, hand)
	end)
end
VFX.swSpinCut = function(d)
	local r0 = rootOf(d.m)
	local c = (r0 and r0.Position or (d.at :: Vector3))
	local r = d.radius or 26
	-- 손의 거대한 검이 몸 둘레를 한 바퀴 돈다
	local parts, _ = lightSword(CF(c), r * 0.9, 2.2)
	-- 3.102.7판: 검이 여러 조각이라 조각마다 손잡이 기준 자리를 지킨다
	local rels = {}
	for i, pt in ipairs(parts) do
		rels[i] = CF(c):ToObjectSpace(pt.CFrame)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / 0.28)
		local a = k * math.pi * 2
		local cf = CF(c + V(0, 2.5, 0)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(90))
		for i, pt in ipairs(parts) do
			pt.CFrame = cf * rels[i]
		end
		if k >= 1 then
			conn:Disconnect()
			fadeParts(parts, 0.15)
		end
	end)
	Fx.ring(ground(c) + V(0, 0.4, 0), SW_W, 2.5, r * 2.1, 0.35)
	pcall(Fx.sound, "swing", 0.9, 0.6, c)
	shake(0.6)
end
VFX.swGiantThrust = function(d)
	local from = (d.from :: Vector3) + V(0, 2.5, 0)
	local look = lookOf(d)
	local len = d.length or 46
	local base = CFrame.lookAt(from, from + look) * CFrame.Angles(math.rad(-90), 0, 0)
	local parts, _ = lightSword(base, 14, 2.6)
	moveParts(parts, base, base + look * len, 0.15)
	task.delay(0.15, function()
		fadeParts(parts, 0.3)
		qiSlash(from, from + look * len, 4, 0.4)
		bloom(1, 0.5)
		flashL(from + look * len, SW_W, 30, 4, 0.3)
		Fx.ring(ground(from + look * len) + V(0, 0.4, 0), SW_B, 3, 24, 0.4)
		shake(1.2)
	end)
end
-- 무검: 세상이 하얗게 멈춘다 (빛 · 소리 없음)
local function whiteOut(dur: number)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.12, { Saturation = -1, Brightness = 0.25, Contrast = -0.3 })
	task.delay(dur, function()
		tween(cc, 0.08, { Saturation = 0, Brightness = 0, Contrast = 0 })
		Debris:AddItem(cc, 0.2)
	end)
end
VFX.swVoid = function(d)
	local g = ground(d.at)
	local life = d.life or 3
	if camNear(g, 180) then
		whiteOut(life - 0.05)
		domainTitle("無劍", "무검 · 칼이 없다", 2)
	end
	-- 머리 위 검의 고리가 흩어져 사라진다
	local r0 = rootOf(d.m)
	if r0 then
		for i = 1, 12 do
			local a = i / 12 * math.pi * 2
			gEmit(r0.Position + V(math.cos(a) * 6, 9, math.sin(a) * 6), TEX_SPARK, SW_W, SW_W, 4, 0.4, 3, 0.8)
		end
	end
end
VFX.swSilentMark = function(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local a = math.random() * math.pi
	local u = V(math.cos(a), (math.random() - 0.5) * 0.8, math.sin(a))
	-- 소리 없이 그어지는 가는 칼금 (터지지 않고 남는다)
	local cut = epiece(V(0.06, 0.06, 7), CFrame.lookAt(at, at + u), Color3.fromRGB(40, 40, 50), 0)
	Debris:AddItem(cut, 2.2)
	task.delay(2, function()
		fadeOut(cut, 0.15)
	end)
end
VFX.swAfterSilence = function(d)
	local g = ground(d.at)
	local r = d.radius or 50
	-- 세상이 다시 흐르는 순간: 둘레의 모든 칼금이 한꺼번에 터진다
	bloom(2.4, 0.9)
	flashL(g + V(0, 6, 0), SW_W, r * 3, 10, 0.45)
	for i = 1, 30 do
		local p = g + V((math.random() - 0.5) * r * 1.6, 2 + math.random() * 6, (math.random() - 0.5) * r * 1.6)
		local a = math.random() * math.pi
		local u = V(math.cos(a), (math.random() - 0.5), math.sin(a))
		task.delay(math.random() * 0.12, function()
			qiSlash(p - u * 6, p + u * 6, 1.6, 0.3)
		end)
	end
	Fx.ring(g + V(0, 0.4, 0), SW_W, 6, r * 2.4, 0.7)
	Fx.debris(g, 16, 30)
	pcall(Fx.sound, "shatter", 1, 0.7, g)
	shake(2)
end
-- 🐦 불사조 화신 ---------------------------------------------------------
-- 작은 불새: 가벼운 불꽃 줄기 (머리) + 두 날개 줄기. fireBody 는 새 하나에 입자 서른넷이라 떼로 쓰기엔 무겁다
local function miniBird(path: (number) -> Vector3, time: number, k: number)
	gSerpent(path, time, 6, 0.5 + k, PH_R, PH_G, 0.025)
	local wing = math.max(1.5, k * 6)
	gSerpent(function(u)
		local p = path(u)
		local q = path(math.min(1, u + 0.05))
		local dir = (q - p).Magnitude > 0.01 and (q - p).Unit or V(0, 0, -1)
		local right = dir:Cross(V(0, 1, 0))
		right = right.Magnitude > 0.01 and right.Unit or V(1, 0, 0)
		return p + right * wing * math.abs(math.sin(u * 18)) + V(0, wing * 0.4, 0)
	end, time, 3, 0.3 + k * 0.5, PH_G, PH_R, 0.02)
end
VFX.phSwarm = function(d)
	local r0 = rootOf(d.m)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local from = r0 and (r0.Position + V(0, 3, 0)) or (at + V(0, 10, 0))
	local side = math.random() < 0.5 and -1 or 1
	miniBird(function(u)
		local p = from:Lerp(at, u)
		local dir = (at - from)
		local right = dir.Magnitude > 0.01 and dir.Unit:Cross(V(0, 1, 0)) or V(1, 0, 0)
		return p + right * side * math.sin(u * math.pi) * 5 + V(0, math.sin(u * math.pi) * 3, 0)
	end, 0.22, 0.18)
	task.delay(0.22, function()
		blackFire(at, 8, 1.6, 6, 0.5)
	end)
end
VFX.phSpin = function(d)
	local g = ground(d.at)
	local r = d.radius or 10
	-- 날개로 감싼 불꽃 회오리
	gSwirl(function()
		return g + V(0, 3, 0)
	end, 14, r * 0.7, 6, 0.3, PH_R, PH_G, { width = 0.7, trail = 0.3, speed = 4, rise = 6 })
	blackFire(g + V(0, 2, 0), 10, 2, 10, 0.5)
end
VFX.phWingBurst = function(d)
	local r0 = rootOf(d.m)
	local c = (r0 and r0.Position or (d.at :: Vector3)) + V(0, 3, 0)
	local look = lookOf(d)
	local right = V(-look.Z, 0, look.X)
	for s = -1, 1, 2 do
		for i = 1, 6 do
			local a = math.rad(5 + i * 15)
			gStroke(c, c + right * s * math.cos(a) * 14 + V(0, math.sin(a) * 10, 0), 0.1, 0.9 - i * 0.08, 0.5, PH_G, PH_R, true, 0.45)
		end
	end
	blackFire(c, 24, 2.6, 16, 0.7)
	Fx.ring(ground(c) + V(0, 0.4, 0), PH_R, 3, (d.radius or 16) * 2, 0.4)
	shake(0.6)
end
VFX.phAscend = function(d)
	local r0 = rootOf(d.m)
	if not r0 then
		return
	end
	local life = d.life or 1.1
	local c = r0.Position
	-- 불새가 하늘로 솟아 작은 해가 된다
	miniBird(function(u)
		return c + V(math.sin(u * 8) * 3, u * 60, math.cos(u * 8) * 3)
	end, life * 0.5, 0.6)
	task.delay(life * 0.5, function()
		local sun = epiece(V(2, 2, 2), CF(c + V(0, 60, 0)), PH_G, 0, Enum.PartType.Ball)
		tween(sun, life * 0.5, { Size = V(16, 16, 16) })
		Debris:AddItem(sun, life * 0.5 + 0.4)
		task.delay(life * 0.5, function()
			tween(sun, 0.2, { CFrame = CF(ground(c) + V(0, 4, 0)), Size = V(24, 24, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		gEmit(c + V(0, 60, 0), TEX_FIRE, PH_G, PH_R, 30, 6, 8, life * 0.5, 1, V(0, 0, 0))
	end)
end
VFX.phSunDive = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	bloom(1.8, 0.8)
	flashL(g + V(0, 6, 0), PH_G, r * 3, 8, 0.4)
	-- 녹아내린 땅: 붉게 빛나는 원판이 천천히 식는다
	local melt = disc(g + V(0, 0.3, 0), r * 0.9, PH_R, 0.05, 1.6, r)
	melt.Material = Enum.Material.Neon
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		blackFire(g + V(math.cos(a) * r * 0.6, 1, math.sin(a) * r * 0.6), 10, 2.6, 14, 0.9)
	end
	Fx.ring(g + V(0, 0.5, 0), PH_G, 5, r * 2.4, 0.6)
	Fx.debris(g, 16, 30)
	pcall(Fx.sound, "heavy", 1, 0.5, g)
	shake(1.8)
end
VFX.phAshWave = function(d)
	local g = ground(d.at)
	local r = d.radius or 34
	for k = 1, 3 do
		task.delay(k * 0.08, function()
			Fx.ring(g + V(0, 0.6, 0), PH_ASH, 3, r * (1.2 + k * 0.4), 0.6)
		end)
	end
	gEmit(g + V(0, 1, 0), TEX_SMOKE, PH_ASH, PH_K, 40, 4, 24, 1.2, 0, V(0, 2, 0))
	shake(0.6)
end
VFX.phFlock = function(d)
	local g = ground(d.at)
	local life = d.life or 3
	if camNear(g, 180) then
		domainTitle("萬鳥歸巢", "만조귀소 · 천 마리 새가 돌아온다", 2)
	end
	-- 하늘을 가득 메운 불새 떼: 둘레 높이 천천히 도는 불티 고리 셋
	for k = 1, 3 do
		gSwirl(function()
			return g + V(0, 22 + k * 8, 0)
		end, 18, 20 + k * 8, 4, life, PH_R, PH_G, { width = 0.5, trail = 0.6, speed = 0.4 + k * 0.15 })
	end
	gEmit(g + V(0, 30, 0), TEX_FIRE, PH_K, PH_R, 40, 6, 4, life, 0.3, V(0, 0, 0))
	shake(0.5)
end
VFX.phConverge = function(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local a = math.random() * math.pi * 2
	local from = at + V(math.cos(a) * 30, 24 + math.random() * 10, math.sin(a) * 30)
	miniBird(function(u)
		return from:Lerp(at, u * u)
	end, 0.3, 0.35)
	task.delay(0.3, function()
		blackFire(at, 12, 2, 10, 0.5)
		flashL(at, PH_G, 12, 2, 0.15)
	end)
end
VFX.phHatch = function(d)
	local g = ground(d.at)
	local r = d.radius or 50
	local r0 = rootOf(d.m)
	local c = (r0 and r0.Position or g) + V(0, 3, 0)
	-- 새들이 모여 이룬 불꽃의 알: 커지며 금이 가다가 깨진다
	local egg = epiece(V(10, 14, 10), CF(c), PH_R, 0.2, Enum.PartType.Ball)
	egg.Material = Enum.Material.Neon
	tween(egg, 0.3, { Size = V(16, 22, 16) })
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		task.delay(i * 0.04, function()
			gStroke(c + V(0, 10, 0), c + V(math.cos(a) * 8, -2, math.sin(a) * 8), 0.08, 0.3, 0.6, PH_G, WHITE, true, 0.3)
		end)
	end
	task.delay(0.32, function()
		fadeOut(egg, 0.2, V(30, 40, 30))
		bloom(2.4, 0.9)
		flashL(c, PH_G, r * 3, 10, 0.45)
		Fx.ring(g + V(0, 0.5, 0), PH_G, 6, r * 2.4, 0.7)
		Fx.ring(g + V(0, 0.5, 0), PH_R, 4, r * 1.6, 0.8)
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			miniBird(function(u)
				return c + V(math.cos(a) * u * 40, u * 20, math.sin(a) * u * 40)
			end, 0.5, 0.5)
		end
		blackFire(c, 40, 4, 24, 1)
		Fx.debris(g, 18, 34)
		pcall(Fx.sound, "shatter", 1, 0.6, g)
		shake(2)
	end)
end
------------------------------------------------------------------------
-- 3.99.87판 신의 모습 (신 삼재권) 기술 연출: 금빛 후광 · 하늘의 손가락 · 만다라
------------------------------------------------------------------------
local GD, GD2, GDW = Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 244, 210), Color3.fromRGB(190, 225, 255)
local function haloRing(at: Vector3, r: number, life: number, look: Vector3?)
	local cf = look and CFrame.lookAt(at, at + look) or (CF(at) * CFrame.Angles(0, 0, math.rad(90)))
	local ring = epiece(V(0.2, r * 2, r * 2), cf * (look and CFrame.Angles(0, math.rad(90), 0) or CFrame.new()), GD, 0.3, Enum.PartType.Cylinder)
	local hole = epiece(V(0.25, r * 1.7, r * 1.7), ring.CFrame, GD2, 0.85, Enum.PartType.Cylinder)
	fadeOut(ring, life, V(0.05, r * 2.6, r * 2.6))
	fadeOut(hole, life, V(0.05, r * 2.2, r * 2.2))
end
VFX.godStep = function(d)
	local r0 = rootOf(d.m)
	local at = d.at :: Vector3
	local g = ground(at)
	if r0 then
		local to = V(at.X, r0.Position.Y, at.Z)
		local away = (r0.Position - to)
		away = away.Magnitude > 0.1 and V(away.X, 0, away.Z).Unit or V(0, 0, 1)
		afterimage(d.m, CF(to + away * 3, to) * r0.CFrame:Inverse(), 0.3, GD2)
	end
	-- 하늘에서 내려온 빛 한 줄기와 금빛 발자국
	gStroke(at + V(0, 30, 0), at + V(0, 2, 0), 0.06, 0.8, 0, WHITE, GD, true, 0.3)
	disc(g + V(0, 0.2, 0), 1, GD, 0.2, 0.9, 3.5)
	gEmit(at + V(0, 2.5, 0), TEX_SPARK, GD2, GD, 10, 0.5, 10, 0.4)
	pcall(Fx.sound, "ping", 0.3, 1.8, at)
end
VFX.godHalo = function(d)
	local r0 = rootOf(d.m)
	local c = r0 and r0.Position or (d.at :: Vector3)
	local r = d.radius or 18
	-- 머리 뒤의 후광이 커지며 둘레로 퍼진다
	haloRing(c + V(0, 4, 0) - lookOf(d) * 1.2, 3, 0.5, lookOf(d))
	task.delay(0.12, function()
		haloRing(ground(c) + V(0, 0.4, 0), r, 0.55)
		flashL(c + V(0, 3, 0), GD2, r * 2.4, 4, 0.3)
		gEmit(c + V(0, 3, 0), TEX_SPARK, WHITE, GD, 30, 0.7, 20, 0.6)
		shake(0.7)
	end)
end
VFX.godFinger = function(d)
	local at = d.at :: Vector3
	local g = ground(at)
	local r = d.radius or 13
	-- 하늘이 둥글게 열리고, 그 사이로 거대한 손가락 하나가 내려온다
	local sky = g + V(0, 70, 0)
	haloRing(sky, 14, 1.0)
	local finger = epiece(V(r * 0.9, 60, r * 0.9), CF(sky + V(0, 30, 0)), GD2, 0.1, Enum.PartType.Block)
	finger.Material = Enum.Material.Neon
	local tip = epiece(V(r * 0.9, r * 0.9, r * 0.9), CF(sky), GD2, 0.1, Enum.PartType.Ball)
	tween(finger, 0.25, { CFrame = CF(g + V(0, 30 + r * 0.45, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(tip, 0.25, { CFrame = CF(g + V(0, r * 0.45, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.25, function()
		bloom(1.2, 0.5)
		flashL(g + V(0, 4, 0), GD2, r * 3, 5, 0.3)
		Fx.ring(g + V(0, 0.4, 0), GD, 4, r * 2.4, 0.5)
		Fx.debris(g, 14, 24)
		pcall(Fx.sound, "heavy", 1, 0.5, g)
		shake(1.3)
		task.delay(0.25, function()
			tween(finger, 0.4, { CFrame = finger.CFrame + V(0, 70, 0), Transparency = 1 })
			tween(tip, 0.4, { CFrame = tip.CFrame + V(0, 70, 0), Transparency = 1 })
			Debris:AddItem(finger, 0.45)
			Debris:AddItem(tip, 0.45)
		end)
	end)
end
VFX.godCrossCrack = function(d)
	local g = ground(d.at)
	local r = d.radius or 16
	for i = 0, 3 do
		local dir = V(math.cos(i * math.pi / 2), 0, math.sin(i * math.pi / 2))
		local prev = g
		for k = 1, 6 do
			local p = ground(g + dir * (r * 1.6 * k / 6) + V(-dir.Z, 0, dir.X) * ((math.random() - 0.5) * 2))
			local a = prev
			task.delay(k * 0.03, function()
				local seg = epiece(V(1, 0.4, (p - a).Magnitude + 0.4), CF((a + p) / 2 + V(0, 0.25, 0), p + V(0, 0.25, 0)), GD, 0)
				fadeOut(seg, 1)
				gEmit(p + V(0, 1, 0), TEX_SPARK, GD2, GD, 4, 0.4, 8, 0.4)
			end)
			prev = p
		end
	end
	shake(0.6)
end
-- 만다라: 둘레의 두 겹 고리 · 열두 문양 · 가운데 연꽃 (천천히 돈다)
local mandalaOf: { [any]: { center: Vector3, r: number, t0: number } } = {}
VFX.godMandala = function(d)
	local g = ground(d.at) + V(0, 0.4, 0)
	local r = d.radius or 30
	local life = d.life or 2.4
	if d.m then
		mandalaOf[d.m] = { center = g, r = r, t0 = os.clock() }
	end
	local parts = {}
	local function add(p: BasePart)
		table.insert(parts, p)
		Debris:AddItem(p, life + 0.4)
	end
	add(epiece(V(0.2, r * 2, r * 2), CF(g) * CFrame.Angles(0, 0, math.rad(90)), GD, 0.55, Enum.PartType.Cylinder))
	add(epiece(V(0.25, r * 1.86, r * 1.86), CF(g + V(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 30, 20), 0.75, Enum.PartType.Cylinder))
	add(epiece(V(0.3, r * 1.2, r * 1.2), CF(g + V(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), GDW, 0.6, Enum.PartType.Cylinder))
	local sig = {}
	for i = 1, 12 do
		local p = epiece(V(2.4, 0.3, 2.4), CF(g), GD2, 0.1)
		p.Material = Enum.Material.Neon
		add(p)
		table.insert(sig, p)
	end
	local petals = {}
	for i = 1, 8 do
		local p = epiece(V(1.2, 0.3, r * 0.35), CF(g), GD, 0.2)
		add(p)
		table.insert(petals, p)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life then
			conn:Disconnect()
			for _, p in ipairs(parts) do
				fadeOut(p, 0.3)
			end
			return
		end
		for i, p in ipairs(sig) do
			local a = i / 12 * math.pi * 2 + t * 0.6
			p.CFrame = CF(g + V(math.cos(a) * r * 0.93, 0.3, math.sin(a) * r * 0.93)) * CFrame.Angles(0, -a + math.pi / 4, 0)
		end
		for i, p in ipairs(petals) do
			local a = i / 8 * math.pi * 2 - t * 0.9
			p.CFrame = CF(g + V(math.cos(a) * r * 0.2, 0.35, math.sin(a) * r * 0.2), g + V(math.cos(a) * r, 0.35, math.sin(a) * r))
		end
	end)
	pcall(Fx.sound, "ping", 0.8, 0.5, g)
	shake(0.6)
end
VFX.godSigilBeam = function(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local M = d.m and mandalaOf[d.m]
	local from
	if M then
		local a = math.random() * math.pi * 2
		from = M.center + V(math.cos(a) * M.r * 0.93, 1, math.sin(a) * M.r * 0.93)
	else
		from = at + V(0, 20, 0)
	end
	gStroke(from, at, 0.08, 0.9, 0, WHITE, GD, true, 0.3)
	task.delay(0.08, function()
		gEmit(at, TEX_SPARK, GD2, GD, 12, 0.5, 12, 0.35)
		flashL(at, GD, 10, 2, 0.15)
	end)
end
VFX.godMandalaClose = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	if d.m then
		mandalaOf[d.m] = nil
	end
	-- 만다라가 한 점으로 접힌다: 둘레에서 가운데로 빛줄기 열둘
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		gStroke(g + V(math.cos(a) * r, 1, math.sin(a) * r), g + V(0, 4, 0), 0.15, 1, 0.3, GD2, GD, true, 0.35)
	end
	task.delay(0.16, function()
		bloom(2, 0.8)
		flashL(g + V(0, 6, 0), GD2, r * 3, 8, 0.4)
		haloRing(g + V(0, 0.5, 0), r * 1.2, 0.7)
		Fx.ring(g + V(0, 0.5, 0), GDW, 4, r * 2, 0.6)
		gStroke(g + V(0, 2, 0), g + V(0, 80, 0), 0.12, 3, 0, WHITE, GD, true, 0.6)
		Fx.debris(g, 18, 32)
		pcall(Fx.sound, "shatter", 1, 0.6, g)
		shake(1.8)
	end)
end
------------------------------------------------------------------------
-- 3.99.93판 후반 권법 새 기술: 천종신권 G · 명경권 G · 초·천룡파천장 E · R · X
------------------------------------------------------------------------
-- 🔔 천종만향: 하늘에서 거대한 금종이 내려와 나를 덮고 열 번 울린다
local BELL, BELL2 = Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 245, 205)
local bellOf: { [any]: { BasePart } } = {}
VFX.bellDescend = function(d)
	local r0 = rootOf(d.m)
	local g = ground(d.at)
	local c = r0 and V(r0.Position.X, g.Y, r0.Position.Z) or g
	local life = d.life or 2
	-- 종: 둥근 머리 · 몸통 · 넓은 입 (기운 재질이라 안이 비쳐 보인다)
	local parts = {
		epiece(V(9, 6, 9), CF(c + V(0, 60 + 13, 0)), BELL, 0.45, Enum.PartType.Ball),
		epiece(V(10, 8, 10), CF(c + V(0, 60 + 8, 0)) * CFrame.Angles(0, 0, math.rad(90)), BELL, 0.5, Enum.PartType.Cylinder),
		epiece(V(1.2, 14, 14), CF(c + V(0, 60 + 3.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), BELL2, 0.35, Enum.PartType.Cylinder),
	}
	parts[2].Size = V(8, 10, 10)
	for _, p in ipairs(parts) do
		tween(p, 0.3, { CFrame = p.CFrame - V(0, 60, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, life + 0.5)
		task.delay(life, function()
			tween(p, 0.4, { CFrame = p.CFrame + V(0, 40, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
	if d.m then
		bellOf[d.m] = parts
	end
	task.delay(0.3, function()
		flashL(c + V(0, 6, 0), BELL2, 30, 4, 0.3)
		Fx.ring(c + V(0, 0.4, 0), BELL, 4, 40, 0.5)
		Fx.debris(c, 10, 18)
		pcall(Fx.sound, "heavy", 1, 0.5, c)
		shake(1)
	end)
end
VFX.bellToll = function(d)
	local g = ground(d.at)
	local r = d.radius or 24
	local parts = d.m and bellOf[d.m]
	-- 종이 살짝 흔들리고, 소리의 물결이 세 겹으로 퍼진다
	if parts then
		local sway = (math.random() < 0.5 and -1 or 1) * math.rad(4)
		for _, p in ipairs(parts) do
			local base = p.CFrame
			tween(p, 0.06, { CFrame = base * CFrame.Angles(sway, 0, 0) })
			task.delay(0.07, function()
				tween(p, 0.12, { CFrame = base })
			end)
		end
	end
	for k = 1, 3 do
		task.delay((k - 1) * 0.05, function()
			Fx.ring(g + V(0, 1 + k * 1.5, 0), k == 1 and BELL2 or BELL, 1.6, r * (1.2 + k * 0.35), 0.45)
		end)
	end
	pcall(Fx.sound, "ping", 0.5, 0.45, g)
	if d.big then
		flashL(g + V(0, 6, 0), BELL2, r * 2.6, 6, 0.4)
		bloom(1.2, 0.6)
		Fx.debris(g, 14, 26)
		shake(1.4)
		if d.m then
			bellOf[d.m] = nil
		end
	else
		shake(0.3)
	end
end
-- 🪞 만경회랑: 둘레에 거울 열 장이 솟고 빛이 거울 사이를 꺾여 튄다
local MIR, MIR2 = Color3.fromRGB(200, 230, 255), Color3.fromRGB(255, 255, 255)
local mirrorsOf: { [any]: { Vector3 } } = {}
VFX.mirrorRing = function(d)
	local r0 = rootOf(d.m)
	local g = ground(d.at)
	local c = r0 and V(r0.Position.X, g.Y, r0.Position.Z) or g
	local life = d.life or 1.4
	local pts = {}
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = c + V(math.cos(a) * 14, 0, math.sin(a) * 14)
		table.insert(pts, p + V(0, 4, 0))
		local m = epiece(V(4, 7, 0.3), CFrame.lookAt(p - V(0, 4, 0), c - V(0, 4, 0)), MIR, 0.35)
		m.Material = Enum.Material.Glass
		m.Reflectance = 0.6
		tween(m, 0.25, { CFrame = CFrame.lookAt(p + V(0, 3.5, 0), c + V(0, 3.5, 0)) }, Enum.EasingStyle.Back)
		Debris:AddItem(m, life + 0.4)
		task.delay(life, function()
			fadeOut(m, 0.2)
		end)
		local edge = epiece(V(4.2, 0.15, 0.35), CFrame.lookAt(p + V(0, 7, 0), c + V(0, 7, 0)), MIR2, 0.1)
		Debris:AddItem(edge, life + 0.4)
		task.delay(life, function()
			fadeOut(edge, 0.2)
		end)
	end
	if d.m then
		mirrorsOf[d.m] = pts
	end
	pcall(Fx.sound, "shatter", 0.3, 1.6, c)
end
VFX.mirrorBounce = function(d)
	local at = (d.at :: Vector3) + V(0, 2.5, 0)
	local pts = d.m and mirrorsOf[d.m]
	if pts then
		-- 거울 셋을 거쳐 꺾여 들어간다
		local a = pts[math.random(#pts)]
		local b = pts[math.random(#pts)]
		gStroke(a, b, 0.05, 0.35, 0, MIR2, MIR, true, 0.25)
		task.delay(0.05, function()
			gStroke(b, at, 0.05, 0.4, 0, MIR2, MIR, true, 0.25)
		end)
	end
	task.delay(0.1, function()
		gEmit(at, TEX_SPARK, MIR2, MIR, 10, 0.5, 10, 0.3)
	end)
end
VFX.mirrorShards = function(d)
	local g = ground(d.at)
	local pts = d.m and mirrorsOf[d.m]
	if d.m then
		mirrorsOf[d.m] = nil
	end
	for _, p in ipairs(pts or {}) do
		for _ = 1, 4 do
			local sh = piece(V(0.8 + math.random(), 1 + math.random(), 0.1), CF(p) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), MIR, 0.2)
			sh.Material = Enum.Material.Glass
			sh.Reflectance = 0.6
			local out = (p - g) * V(1, 0, 1)
			out = out.Magnitude > 0.1 and out.Unit or V(1, 0, 0)
			tween(sh, 0.5, { CFrame = sh.CFrame + out * (8 + math.random() * 8) + V(0, math.random() * 4 - 3, 0), Transparency = 1 })
			Debris:AddItem(sh, 0.55)
		end
	end
	flashL(g + V(0, 4, 0), MIR2, 34, 4, 0.3)
	Fx.ring(g + V(0, 0.4, 0), MIR, 3, 34, 0.4)
	pcall(Fx.sound, "shatter", 0.9, 1, g)
	shake(0.8)
end
-- 🐉 초·천룡파천장 ------------------------------------------------------
local GDR, GDR2 = Color3.fromRGB(255, 205, 70), Color3.fromRGB(255, 250, 220)
VFX.goldSerpent = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local look = lookOf(d)
	local len = d.length or 30
	local right = V(-look.Z, 0, look.X)
	gSerpent(function(u)
		return from + look * len * u + right * math.sin(u * math.pi * 3) * 2.5 + V(0, math.sin(u * math.pi * 2) * 1, 0)
	end, 0.3, 14, 1.4, GDR, GDR2, 0.025)
	pcall(Fx.sound, "swing", 0.6, 0.8, from)
end
VFX.goldSerpentBack = function(d)
	local from = (d.from :: Vector3) + V(0, 2.6, 0)
	local look = lookOf(d)
	local len = d.length or 30
	local right = V(-look.Z, 0, look.X)
	-- 끝에서 몸을 틀어 같은 길로 되돌아온다
	gSerpent(function(u)
		local k = 1 - u
		return from + look * len * k - right * math.sin(k * math.pi * 3) * 2.5 + V(0, 1.5, 0)
	end, 0.3, 14, 1.4, GDR, GDR2, 0.025)
	task.delay(0.3, function()
		flashL(from, GDR2, 16, 2, 0.2)
	end)
end
VFX.dragonWingRise = function(d)
	local r0 = rootOf(d.m)
	local c = (r0 and r0.Position or (d.at :: Vector3)) + V(0, 3, 0)
	local look = lookOf(d)
	local right = V(-look.Z, 0, look.X)
	-- 등 뒤로 금빛 용 날개 (뼈대 다섯 줄씩)
	for s = -1, 1, 2 do
		for i = 1, 5 do
			local a = math.rad(15 + i * 16)
			local tip = c - look * 1.5 + right * s * math.cos(a) * 11 + V(0, math.sin(a) * 9, 0)
			gStroke(c - look, tip, 0.1, 0.5, 0.2, GDR2, GDR, true, 0.5)
		end
	end
	gEmit(c, TEX_SPARK, GDR2, GDR, 24, 0.7, 16, 0.6, 1, V(0, 14, 0))
	Fx.ring(ground(c) + V(0, 0.4, 0), GDR, 3, (d.radius or 14) * 2.2, 0.4)
	pcall(Fx.sound, "swing", 0.8, 0.6, c)
	shake(0.6)
end
VFX.dragonWingFall = function(d)
	local g = ground(d.at)
	local r = d.radius or 14
	gSwirl(function()
		return g + V(0, 3, 0)
	end, 10, r, 4, 0.3, GDR, GDR2, { width = 0.5, trail = 0.3, converge = true, speed = 3 })
	flashL(g + V(0, 3, 0), GDR2, r * 2.4, 3, 0.25)
	Fx.debris(g, 10, 18)
	shake(0.8)
end
-- 용린천개: 하늘이 금빛 비늘로 덮이고, 비늘이 칼날처럼 쏟아진 뒤 여의주로 모여 터진다
local function scale(at: Vector3, look: Vector3?, k: number?): Part
	local s = k or 1
	local p = epiece(V(1.6 * s, 0.25 * s, 2.2 * s), look and CFrame.lookAt(at, at + look) or CF(at), GDR, 0.1)
	return p
end
VFX.scaleDome = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	local life = d.life or 3
	if camNear(g, 170) then
		domainTitle("龍鱗天蓋", "용린천개 · 비늘의 하늘", 2)
	end
	-- 비늘 마흔 장이 둘레 하늘에 반구로 걸려 천천히 돈다
	local list = {}
	for i = 1, 40 do
		local a = i * 2.4
		local h = (i % 5) / 5
		local p = scale(g, nil, 2.2)
		Debris:AddItem(p, life + 0.4)
		table.insert(list, { p = p, a = a, h = h })
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life then
			conn:Disconnect()
			for _, it in ipairs(list) do
				fadeOut(it.p, 0.2)
			end
			return
		end
		for _, it in ipairs(list) do
			local a = it.a + t * 0.4
			local rr = r * (0.55 + it.h * 0.4)
			local pos = g + V(math.cos(a) * rr, 18 + (1 - it.h) * 12, math.sin(a) * rr)
			it.p.CFrame = CFrame.lookAt(pos, g + V(0, 6, 0))
		end
	end)
	flashL(g + V(0, 24, 0), GDR2, 40, 3, 0.4)
	shake(0.6)
end
VFX.scaleRain = function(d)
	local at = (d.at :: Vector3) + V(0, 2, 0)
	for k = 1, 3 do
		local from = at + V((math.random() - 0.5) * 12, 26 + k * 3, (math.random() - 0.5) * 12)
		task.delay(k * 0.04, function()
			local p = scale(from, at - from, 1.6)
			tween(p, 0.14, { CFrame = CFrame.lookAt(at, at + (at - from)) }, Enum.EasingStyle.Linear)
			gStroke(from, at, 0.14, 0.25, 0, GDR2, GDR, true, 0.25)
			task.delay(0.14, function()
				fadeOut(p, 0.15)
				gEmit(at, TEX_SPARK, GDR2, GDR, 6, 0.4, 8, 0.3)
			end)
		end)
	end
	shake(0.2)
end
VFX.pearlBurst = function(d)
	local g = ground(d.at)
	local r = d.radius or 30
	local c = g + V(0, 12, 0)
	-- 여의주: 비늘이 모두 모여 이룬 금빛 구슬이 커졌다가 터진다
	gSwirl(function()
		return c
	end, 24, r, 14, 0.35, GDR, GDR2, { width = 0.6, trail = 0.4, converge = true, speed = 3 })
	local pearl = epiece(V(2, 2, 2), CF(c), GDR2, 0.1, Enum.PartType.Ball)
	tween(pearl, 0.35, { Size = V(9, 9, 9) })
	task.delay(0.36, function()
		fadeOut(pearl, 0.2, V(20, 20, 20))
		bloom(2, 0.8)
		flashL(c, GDR2, r * 3, 8, 0.45)
		Fx.ring(g + V(0, 0.5, 0), GDR, 6, r * 2.4, 0.7)
		for i = 1, 20 do
			local a = i / 20 * math.pi * 2
			local p = scale(c, V(math.cos(a), 0.2, math.sin(a)), 1.8)
			tween(p, 0.5, { CFrame = p.CFrame + V(math.cos(a), 0.1, math.sin(a)) * r, Transparency = 1 })
			Debris:AddItem(p, 0.55)
		end
		Fx.debris(g, 18, 32)
		pcall(Fx.sound, "shatter", 1, 0.6, g)
		shake(2)
	end)
end
------------------------------------------------------------------------
-- 3.101.4판 연출 도구 (큰 기술 전용): 위아래 검은 띠 · 카메라 시야 펀치 · 하늘 어둡게. 가까이 있는 사람 화면에만
------------------------------------------------------------------------
local CINE: any = {}
do
	local barsUntil = 0
	function CINE.bars(at: Vector3, life: number)
		if not camNear(at, 120) then
			return
		end
		local me = Players.LocalPlayer
		local pg = me and me:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return
		end
		local untilT = os.clock() + life
		if untilT <= barsUntil then
			return
		end
		barsUntil = untilT
		local old = pg:FindFirstChild("KwonCineBars")
		if old then
			old:Destroy()
		end
		local g = Instance.new("ScreenGui")
		g.Name = "KwonCineBars"
		g.IgnoreGuiInset = true
		g.DisplayOrder = 5
		g.ResetOnSpawn = false
		local bars = {}
		for i, y in ipairs({ 0, 1 }) do
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.new(0, 0, 0)
			f.AnchorPoint = Vector2.new(0, y)
			f.Size = UDim2.new(1, 0, 0.11, 0)
			f.Position = UDim2.new(0, 0, y, (i == 1) and -80 or 80)
			f.Parent = g
			bars[i] = { f, y }
		end
		g.Parent = pg
		for _, b in ipairs(bars) do
			tween(b[1], 0.25, { Position = UDim2.new(0, 0, b[2], 0) }, Enum.EasingStyle.Quint)
		end
		task.delay(life - 0.3, function()
			for i, b in ipairs(bars) do
				tween(b[1], 0.3, { Position = UDim2.new(0, 0, b[2], (i == 1) and -80 or 80) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			Debris:AddItem(g, 0.35)
		end)
	end
	local kicking = false
	function CINE.fov(at: Vector3, kick: number, dur: number?)
		local cam = workspace.CurrentCamera
		-- 3.102.3판: 컷씬 (카메라를 직접 잡은 동안) 에는 건드리지 않는다 (끝나고 시야각이 어긋난 채 남던 것)
		if not cam or kicking or not camNear(at, 100) or cam.CameraType == Enum.CameraType.Scriptable then
			return
		end
		kicking = true
		local base = cam.FieldOfView
		local d = dur or 0.4
		tween(cam, 0.06, { FieldOfView = math.min(110, base + kick) }, Enum.EasingStyle.Quad)
		task.delay(0.06, function()
			if cam.CameraType == Enum.CameraType.Scriptable then
				-- 그 사이 컷씬이 시작됐다: 컷씬이 끝나면 (커진 시야각을 되돌려 놓으므로) 원래 시야각으로
				task.spawn(function()
					local t0 = os.clock()
					while cam.CameraType == Enum.CameraType.Scriptable and os.clock() - t0 < 20 do
						task.wait(0.2)
					end
					task.wait(0.1)
					if math.abs(cam.FieldOfView - (base + kick)) < 1.5 or cam.FieldOfView > base + 0.5 and cam.FieldOfView <= math.min(110, base + kick) + 0.5 then
						cam.FieldOfView = base
					end
					kicking = false
				end)
				return
			end
			tween(cam, d, { FieldOfView = base }, Enum.EasingStyle.Quint)
			task.delay(d, function()
				kicking = false
			end)
		end)
	end
	function CINE.sky(at: Vector3, life: number, tint: Color3, sat: number?)
		if not camNear(at, 150) then
			return
		end
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "KwonCineSky"
		cc.Parent = Lighting
		tween(cc, 0.5, { TintColor = tint, Brightness = -0.12, Saturation = sat or -0.2, Contrast = 0.15 })
		task.delay(math.max(0.5, life - 0.5), function()
			tween(cc, 0.5, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Saturation = 0, Contrast = 0 })
			Debris:AddItem(cc, 0.55)
		end)
	end
end
------------------------------------------------------------------------
-- 3.100판 🗿 극 거신권 연출: 바위 · 용암의 금 · 흙먼지. 거신화는 하늘에 닿는 거신의 그림자
------------------------------------------------------------------------
;(function()
	local TG_ROCK, TG_DARK, TG_LAVA, TG_DUST = Color3.fromRGB(150, 132, 112), Color3.fromRGB(90, 78, 68), Color3.fromRGB(255, 150, 50), Color3.fromRGB(170, 150, 125)
	-- 3.101.3판: 바위는 둥근 덩어리 (네모 블록은 장난감처럼 보였다). 흙먼지는 두 겹 (빠른 먼지 + 느리게 피어오르는 큰 먼지)
	local function rock(size: number, cf: CFrame): Part
		local p = piece(V(size * (0.9 + math.random() * 0.4), size * (0.7 + math.random() * 0.3), size * (0.8 + math.random() * 0.4)), cf * CFrame.Angles(math.random() * 6, math.random() * 6, 0), TG_ROCK:Lerp(TG_DARK, math.random() * 0.6), 0, Enum.PartType.Ball)
		stone(p, Enum.Material.Rock)
		return p
	end
	local function dust(at: Vector3, n: number, size: number, life: number)
		gEmit(at, TEX_SMOKE, TG_DUST, TG_DARK, n, size, size * 3, life, 0, V(0, 2, 0))
		gEmit(at, TEX_SMOKE, TG_DUST:Lerp(TG_DARK, 0.3), TG_DARK:Lerp(Color3.new(0, 0, 0), 0.4), math.ceil(n * 0.4), size * 2, size * 1.2, life * 1.8, 0, V(0, 1.2, 0))
	end
	local function lavaCracks(g: Vector3, r: number, n: number, life: number)
		for i = 1, n do
			local a = i / n * math.pi * 2 + math.random() * 0.4
			local prev = g
			for k = 1, 4 do
				local p = ground(g + V(math.cos(a), 0, math.sin(a)) * (r * k / 4) + V((math.random() - 0.5) * 2, 0, (math.random() - 0.5) * 2))
				local w = (1.2 - k * 0.2) * (0.7 + math.random() * 0.5)
				local seg = piece(V(w, 0.3, (p - prev).Magnitude + 0.4), CF((prev + p) / 2 + V(0, 0.2, 0), p + V(0, 0.2, 0)), TG_LAVA, 0)
				-- 금은 바로 꺼지지 않고 식어 간다 (주황 → 검붉음 → 사라짐)
				tween(seg, life * 0.6, { Color = Color3.fromRGB(150, 40, 20) })
				task.delay(life * 0.6, function()
					fadeOut(seg, life * 0.9)
				end)
				if k == 4 and math.random() < 0.5 then
					gEmit(p, TEX_SPARK, TG_LAVA, Color3.fromRGB(255, 80, 30), 3, 0.35, 3, life, 1, V(0, 4, 0))
				end
				prev = p
			end
		end
	end
	-- 거신의 발 (패시브): 발밑이 울린다
	VFX.titanQuake = function(d)
		local g = ground(d.at)
		task.delay(d.delay or 0.15, function()
			Fx.ring(g + V(0, 0.4, 0), TG_DUST, 3, (d.radius or 10) * 2.2, 0.4)
			dust(g + V(0, 1, 0), 10, 2.2, 0.8)
			Fx.debris(g, 6, 12)
			shake(0.3)
		end)
	end
	VFX.tgBoulder = function(d)
		local from = (d.from :: Vector3) + V(0, 4, 0)
		local look = lookOf(d)
		local len = d.length or 32
		local b = rock(6, CF(from))
		local t0 = os.clock()
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local k = math.min(1, (os.clock() - t0) / 0.3)
			b.CFrame = CF(from + look * len * k + V(0, math.sin(k * math.pi) * 6, 0)) * CFrame.Angles(k * 8, k * 3, 0)
			if k >= 1 then
				conn:Disconnect()
				b:Destroy()
			end
		end)
		dust(from, 8, 2, 0.6)
	end
	VFX.tgBoulderBurst = function(d)
		local g = ground(d.at)
		for _ = 1, 10 do
			local r = rock(1 + math.random() * 1.6, CF(g + V(0, 3, 0)))
			local out = V(math.random() - 0.5, 0, math.random() - 0.5)
			out = out.Magnitude > 0.01 and out.Unit or V(1, 0, 0)
			tween(r, 0.6, { CFrame = r.CFrame + out * (8 + math.random() * 8) + V(0, -2, 0), Transparency = 1 })
			Debris:AddItem(r, 0.65)
		end
		dust(g + V(0, 2, 0), 18, 3, 1)
		flashL(g + V(0, 3, 0), TG_LAVA, 20, 2, 0.2)
		shake(0.6)
	end
	VFX.tgSpikes = function(d)
		local g = ground(d.at)
		local r = d.radius or 10
		local inner = d.inner or 0
		local n = math.max(8, math.floor(r * 1.2))
		for i = 1, n do
			local a = i / n * math.pi * 2
			local rr = (inner + r) / 2
			local p = g + V(math.cos(a) * rr, 0, math.sin(a) * rr)
			local h = 4 + math.random() * 4
			local sp = piece(V(2, h, 2), CF(p - V(0, h / 2, 0)) * CFrame.Angles((math.random() - 0.5) * 0.5, 0, (math.random() - 0.5) * 0.5), TG_ROCK:Lerp(TG_DARK, math.random() * 0.5), 0)
			stone(sp, Enum.Material.Slate)
			tween(sp, 0.12, { CFrame = sp.CFrame + V(0, h, 0) }, Enum.EasingStyle.Back)
			task.delay(0.7, function()
				tween(sp, 0.3, { CFrame = sp.CFrame - V(0, h, 0), Transparency = 1 })
				Debris:AddItem(sp, 0.35)
			end)
		end
		dust(g + V(0, 1, 0), 12, 2.4, 0.8)
		shake(0.4)
	end
	local liftOf: { [any]: Part } = {}
	VFX.tgLiftMountain = function(d)
		local r0 = rootOf(d.m)
		if not r0 then
			return
		end
		local g = ground(r0.Position)
		-- 땅에서 산 한 덩이가 뽑혀 머리 위로 오른다
		local m = piece(V(16, 12, 14), CF(g - V(0, 6, 0)), TG_ROCK, 0, Enum.PartType.Ball)
		stone(m, Enum.Material.Slate)
		local cap = piece(V(10, 4, 9), CF(g - V(0, 1, 0)), Color3.fromRGB(90, 120, 70), 0, Enum.PartType.Ball)
		stone(cap, Enum.Material.Grass)
		tween(m, 0.6, { CFrame = CF(r0.Position + V(0, 14, 0)) }, Enum.EasingStyle.Quad)
		tween(cap, 0.6, { CFrame = CF(r0.Position + V(0, 20, 0)) }, Enum.EasingStyle.Quad)
		Debris:AddItem(m, 2)
		Debris:AddItem(cap, 2)
		if d.m then
			liftOf[d.m] = m
			task.delay(0.95, function()
				fadeOut(cap, 0.2)
			end)
		end
		lavaCracks(g, 8, 6, 1.2)
		dust(g + V(0, 1, 0), 20, 3, 1)
		shake(0.6)
	end
	VFX.tgMountainSlam = function(d)
		local g = ground(d.at)
		local r = d.radius or 18
		local m = d.m and liftOf[d.m]
		if m then
			liftOf[d.m] = nil
			tween(m, 0.15, { CFrame = CF(g + V(0, 4, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.15, function()
				fadeOut(m, 0.4, V(24, 4, 20))
			end)
		end
		task.delay(0.15, function()
			bloom(1, 0.5)
			flashL(g + V(0, 4, 0), TG_LAVA, r * 2.6, 5, 0.35)
			lavaCracks(g, r * 1.2, 9, 1.6)
			Fx.ring(g + V(0, 0.4, 0), TG_DUST, 5, r * 2.4, 0.6)
			dust(g + V(0, 2, 0), 40, 4, 1.4)
			Fx.debris(g, 18, 32)
			pcall(Fx.sound, "heavy", 1, 0.45, g)
			shake(1.6)
		end)
	end
	VFX.tgShockRing = function(d)
		local g = ground(d.at)
		Fx.ring(g + V(0, 0.5, 0), TG_DUST, 4, (d.radius or 26) * 2.2, 0.5)
		dust(g + V(0, 1, 0), 16, 3, 1)
	end
	VFX.tgSkyRocks = function(d)
		local g = ground(d.at)
		if camNear(g, 170) then
			domainTitle("天崩地裂", "천붕지열 · 하늘이 무너진다", 2)
		end
		-- 하늘에 금이 가고 바위 그림자가 떠오른다
		for _ = 1, 10 do
			local at = g + V((math.random() - 0.5) * 70, 50 + math.random() * 20, (math.random() - 0.5) * 70)
			local r = rock(4 + math.random() * 4, CF(at))
			tween(r, d.life or 3, { CFrame = r.CFrame * CFrame.Angles(1, 1, 0) - V(0, 6, 0) })
			Debris:AddItem(r, (d.life or 3) + 0.1)
			task.delay(d.life or 3, function()
				fadeOut(r, 0.1)
			end)
		end
		gEmit(g + V(0, 50, 0), TEX_SMOKE, TG_DUST, TG_DARK, 30, 10, 6, d.life or 3, 0, V(0, -1, 0))
		shake(0.6)
	end
	VFX.tgRockFall = function(d)
		local at = d.at :: Vector3
		local g = ground(at)
		local from = at + V((math.random() - 0.5) * 16, 46, (math.random() - 0.5) * 16)
		local r = rock(5 + math.random() * 2, CF(from))
		tween(r, 0.25, { CFrame = CF(g + V(0, 2, 0)) * CFrame.Angles(2, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.25, function()
			fadeOut(r, 0.4, V(9, 3, 9))
			lavaCracks(g, 6, 5, 0.9)
			dust(g + V(0, 2, 0), 14, 3, 0.9)
			Fx.debris(g, 8, 16)
			pcall(Fx.sound, "heavy", 0.6, 0.6, g)
			shake(0.5)
		end)
	end
	VFX.tgEarthSplit = function(d)
		local g = ground(d.at)
		local r = d.radius or 40
		bloom(1.8, 0.8)
		flashL(g + V(0, 6, 0), TG_LAVA, r * 3, 8, 0.45)
		lavaCracks(g, r, 14, 2.2)
		for i = 1, 12 do
			local a = i / 12 * math.pi * 2
			local p = g + V(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6)
			local h = 10 + math.random() * 8
			local slab = piece(V(6, h, 8), CF(p - V(0, h / 2, 0)) * CFrame.Angles(0, a, (math.random() - 0.5) * 0.6), TG_ROCK, 0)
			stone(slab, Enum.Material.Slate)
			tween(slab, 0.15, { CFrame = slab.CFrame + V(0, h * 0.9, 0) }, Enum.EasingStyle.Back)
			task.delay(1.0, function()
				tween(slab, 0.4, { CFrame = slab.CFrame - V(0, h, 0), Transparency = 1 })
				Debris:AddItem(slab, 0.45)
			end)
		end
		Fx.ring(g + V(0, 0.5, 0), TG_DUST, 6, r * 2.4, 0.7)
		dust(g + V(0, 2, 0), 60, 5, 1.6)
		Fx.debris(g, 20, 36)
		pcall(Fx.sound, "heavy", 1, 0.35, g)
		shake(2)
	end
	-- 거신화: 몸이 커지는 순간 (돌가루가 휘감기고 땅이 갈라진다)
	VFX.tgRise = function(d)
		local g = ground(d.at)
		gSwirl(function()
			return g + V(0, 6, 0)
		end, 18, d.radius or 20, 12, 1.0, TG_DUST, TG_LAVA, { width = 0.8, trail = 0.5, speed = 2, rise = 14 })
		lavaCracks(g, (d.radius or 20) * 0.8, 10, 1.6)
		dust(g + V(0, 2, 0), 40, 5, 1.4)
		flashL(g + V(0, 6, 0), TG_LAVA, 50, 5, 0.4)
		pcall(Fx.sound, "heavy", 1, 0.3, g)
		shake(1.4)
		-- 3.102.4판 웅장하게: 둘레에서 돌기둥이 솟았다 무너지고, 다 자라는 순간 (1.4초) 큰 땅울림 · 하늘이 붉게 가라앉는다
		local R = d.radius or 20
		for k = 1, 10 do
			local a = k / 10 * math.pi * 2
			local p = g + V(math.cos(a) * R * 1.1, 0, math.sin(a) * R * 1.1)
			local h = 10 + math.random() * 10
			local w = 3 + math.random() * 2
			local col = piece(V(w, h, w), CF(p - V(0, h * 0.6, 0)) * CFrame.Angles(math.random() * 0.3 - 0.15, a, math.random() * 0.3 - 0.15), TG_ROCK:Lerp(TG_DARK, math.random() * 0.5), 0)
			stone(col, Enum.Material.Rock)
			task.delay(k * 0.06, function()
				tween(col, 0.3, { CFrame = col.CFrame + V(0, h * 0.75, 0) }, Enum.EasingStyle.Back)
				dust(p + V(0, 1, 0), 6, 2.5, 0.9)
			end)
			task.delay(1.4 + k * 0.03, function()
				tween(col, 0.5, { CFrame = col.CFrame - V(0, h, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(col, 0.55)
			end)
		end
		task.delay(1.4, function()
			Fx.ring(g + V(0, 0.5, 0), TG_DUST, 4, R * 3.2, 0.8)
			Fx.ring(g + V(0, 0.8, 0), TG_LAVA, 4, R * 2.4, 0.6)
			lavaCracks(g, R * 1.3, 14, 2.4)
			dust(g + V(0, 2, 0), 60, 7, 2)
			flashL(g + V(0, 10, 0), TG_LAVA, 70, 6, 0.6)
			pcall(Fx.sound, "heavy", 1.5, 0.22, g)
			pcall(Fx.breakSound, "rock", 1.2, 0.5, g)
			shake(2.2)
			CINE.sky(g, 2.4, Color3.fromRGB(255, 214, 180), -0.15)
		end)
	end
	--------------------------------------------------------------------
	-- 3.102.4판 거신화 동안: 걸음마다 땅이 울린다 (먼지 고리 · 금 · 둔한 쿵), 몸에서 흙과 돌가루가 흘러내리고,
	-- 몸 안쪽이 용암처럼 달아오른다. 내가 거신이면 카메라가 뒤로 물러나 크기가 느껴지게
	--------------------------------------------------------------------
	local giantRay = RaycastParams.new()
	giantRay.FilterType = Enum.RaycastFilterType.Exclude
	local giants: { [Model]: any } = {}
	local function giantOn(m: Model)
		local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r then
			return
		end
		local st: any = { last = r.Position, walked = 0, foot = 1 }
		local L = Instance.new("PointLight")
		L.Color = TG_LAVA
		L.Range = 0
		L.Brightness = 2
		L.Parent = r
		tween(L, 1.4, { Range = 26 })
		st.light = L
		local hold = Instance.new("Attachment")
		hold.Position = V(0, 1, 0)
		hold.Parent = r
		local e = Instance.new("ParticleEmitter")
		e.Texture = TEX_SMOKE
		e.Color = ColorSequence.new(TG_DUST, TG_DARK)
		e.Size = NumberSequence.new(1.5, 4)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(1.4, 2.2)
		e.Rate = 14
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = V(0, -9, 0)
		e.Parent = hold
		local e2 = Instance.new("ParticleEmitter")
		e2.Texture = TEX_SPARK
		e2.Color = ColorSequence.new(TG_LAVA)
		e2.LightEmission = 1
		e2.Size = NumberSequence.new(0.35, 0)
		e2.Lifetime = NumberRange.new(0.8, 1.4)
		e2.Rate = 10
		e2.Speed = NumberRange.new(2, 5)
		e2.SpreadAngle = Vector2.new(180, 180)
		e2.Acceleration = V(0, 3, 0)
		e2.Parent = hold
		st.hold = hold
		local me = Players.LocalPlayer
		if me and me.Character == m then
			st.mine = true
			st.minZoom = me.CameraMinZoomDistance
			me.CameraMinZoomDistance = math.max(st.minZoom, 26)
		end
		giants[m] = st
	end
	local function giantOff(m: Model)
		local st = giants[m]
		if not st then
			return
		end
		giants[m] = nil
		if st.light and st.light.Parent then
			tween(st.light, 0.8, { Range = 0 })
			Debris:AddItem(st.light, 0.85)
		end
		if st.hold then
			for _, e in ipairs(st.hold:GetChildren()) do
				if e:IsA("ParticleEmitter") then
					e.Rate = 0
				end
			end
			Debris:AddItem(st.hold, 2.5)
		end
		local me = Players.LocalPlayer
		if st.mine and me then
			me.CameraMinZoomDistance = st.minZoom or 0.5
		end
	end
	local function stomp(m: Model, r: BasePart, side: number)
		local sc = 3
		pcall(function()
			sc = m:GetScale()
		end)
		local fp = r.Position + r.CFrame.RightVector * side * 0.6 * sc
		giantRay.FilterDescendantsInstances = { m, folder }
		local hit = workspace:Raycast(fp, V(0, -6 * sc, 0), giantRay)
		if not hit then
			return
		end
		local g = hit.Position
		Fx.ring(g + V(0, 0.3, 0), TG_DUST, 2, 9 * sc, 0.55)
		dust(g + V(0, 1, 0), 10, 1.6 * sc, 1.1)
		lavaCracks(g, 2.4 * sc, 4, 1.2)
		pcall(Fx.sound, "heavy", 0.9, 0.3 + math.random() * 0.05, g)
		local cam = workspace.CurrentCamera
		local dist = cam and (cam.CFrame.Position - g).Magnitude or 999
		if dist < 140 then
			shake(0.55 * (1 - dist / 140) + 0.1)
		end
	end
	RunService.Heartbeat:Connect(function()
		for _, pl in ipairs(Players:GetPlayers()) do
			local m = pl.Character
			if m then
				local on = m:GetAttribute("GiantForm") == true
				if on and not giants[m] then
					giantOn(m)
				elseif not on and giants[m] then
					giantOff(m)
				end
			end
		end
		for m, st in pairs(giants) do
			local r = m.Parent and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not r then
				giantOff(m)
			else
				local p = r.Position
				local dv = V(p.X - st.last.X, 0, p.Z - st.last.Z).Magnitude
				st.last = p
				if dv < 4 then
					st.walked += dv
				end
				local sc = 3
				pcall(function()
					sc = m:GetScale()
				end)
				if st.walked > 3.2 * sc then
					st.walked = 0
					st.foot = -st.foot
					stomp(m, r, st.foot)
				end
			end
		end
	end)
	local function handAt(at: Vector3, size: number, life: number): { BasePart }
		local parts = {}
		local palm = piece(V(size, size * 0.4, size * 1.1), CF(at), TG_ROCK, 0)
		stone(palm, Enum.Material.Slate)
		table.insert(parts, palm)
		for i = -2, 1 do
			local fg = piece(V(size * 0.22, size * 0.22, size * 0.7), CF(at + V(i * size * 0.24 + size * 0.12, size * 0.3, -size * 0.7)), TG_DARK, 0)
			stone(fg, Enum.Material.Slate)
			table.insert(parts, fg)
		end
		for _, p in ipairs(parts) do
			Debris:AddItem(p, life + 0.3)
		end
		return parts
	end
	VFX.tgHandGrab = function(d)
		local at = d.at :: Vector3
		local g = ground(at)
		-- 땅에서 바위 손이 솟아 움켜쥔다
		local parts = handAt(g - V(0, 4, 0), 7, 0.9)
		for _, p in ipairs(parts) do
			tween(p, 0.2, { CFrame = p.CFrame + V(0, 9, 0) }, Enum.EasingStyle.Back)
		end
		task.delay(0.7, function()
			for _, p in ipairs(parts) do
				fadeOut(p, 0.2)
			end
		end)
		dust(g + V(0, 1, 0), 10, 2.4, 0.7)
		shake(0.4)
	end
	VFX.tgHandCrush = function(d)
		local g = ground(d.at)
		lavaCracks(g, 8, 6, 1)
		Fx.ring(g + V(0, 0.4, 0), TG_DUST, 3, 22, 0.4)
		dust(g + V(0, 2, 0), 18, 3, 1)
		Fx.debris(g, 10, 18)
		shake(0.7)
	end
	VFX.tgTitanStomp = function(d)
		local g = ground(d.at)
		local r = d.radius or 22
		flashL(g + V(0, 3, 0), TG_LAVA, r * 2, 3, 0.3)
		lavaCracks(g, r, 10, 1.2)
		Fx.ring(g + V(0, 0.4, 0), TG_DUST, 5, r * 2.3, 0.5)
		dust(g + V(0, 1, 0), 30, 4, 1.2)
		Fx.debris(g, 14, 26)
		pcall(Fx.sound, "heavy", 1, 0.4, g)
		shake(d.big and 1.6 or 1.1)
	end
	local groundOf: { [any]: Part } = {}
	VFX.tgGroundLift = function(d)
		local g = ground(d.at)
		local r = d.radius or 28
		-- 땅 한 덩이가 통째로 들린다 (위에 흙 · 풀)
		local slab = piece(V(3, r * 1.6, r * 1.6), CF(g - V(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), TG_DARK, 0, Enum.PartType.Cylinder)
		stone(slab, Enum.Material.Slate)
		local top = piece(V(0.6, r * 1.62, r * 1.62), CF(g) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(96, 120, 70), 0, Enum.PartType.Cylinder)
		stone(top, Enum.Material.Grass)
		tween(slab, 0.5, { CFrame = CF(g + V(0, 10, 0)) * CFrame.Angles(0.15, 0, math.rad(90)) }, Enum.EasingStyle.Quad)
		tween(top, 0.5, { CFrame = CF(g + V(0, 11.8, 0)) * CFrame.Angles(0.15, 0, math.rad(90)) }, Enum.EasingStyle.Quad)
		Debris:AddItem(slab, 2.4)
		Debris:AddItem(top, 2.4)
		if d.m then
			groundOf[d.m] = slab
			task.delay(1.0, function()
				fadeOut(top, 0.2)
			end)
		end
		lavaCracks(g, r, 12, 1.4)
		dust(g + V(0, 2, 0), 40, 5, 1.2)
		shake(1)
	end
	VFX.tgGroundFlip = function(d)
		local g = ground(d.at)
		local r = d.radius or 28
		local slab = d.m and groundOf[d.m]
		if slab then
			groundOf[d.m] = nil
			tween(slab, 0.2, { CFrame = CF(g + V(0, 1, 0)) * CFrame.Angles(math.pi, 0, math.rad(90)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.2, function()
				fadeOut(slab, 0.4)
			end)
		end
		task.delay(0.2, function()
			bloom(1.4, 0.6)
			flashL(g + V(0, 4, 0), TG_LAVA, r * 3, 6, 0.4)
			Fx.ring(g + V(0, 0.5, 0), TG_DUST, 6, r * 2.5, 0.6)
			dust(g + V(0, 2, 0), 50, 5, 1.4)
			Fx.debris(g, 20, 34)
			pcall(Fx.sound, "heavy", 1, 0.35, g)
			shake(1.8)
		end)
	end
	-- 거신강림: 등 뒤에 하늘에 닿는 거신의 그림자 (바위 몸 · 용암의 금 · 빛나는 눈)
	local colossusOf: { [any]: { BasePart } } = {}
	VFX.tgColossus = function(d)
		local r0 = rootOf(d.m)
		local g = ground(d.at)
		local life = d.life or 3
		if camNear(g, 180) then
			domainTitle("巨神降臨", "거신강림", 2)
		end
		local look = lookOf(d)
		local base = (r0 and ground(r0.Position) or g) - look * 26
		local cf = CFrame.lookAt(base, base + look)
		local parts = {}
		local function add(size: Vector3, off: CFrame, col: Color3, shape: Enum.PartType?)
			local p = piece(size, cf * off - V(0, 60, 0), col, 0.25, shape)
			p.Material = Enum.Material.ForceField
			tween(p, 0.6, { CFrame = cf * off }, Enum.EasingStyle.Quad)
			Debris:AddItem(p, life + 0.5)
			table.insert(parts, p)
			return p
		end
		add(V(22, 30, 14), CF(0, 34, 0), TG_ROCK)
		add(V(14, 14, 14), CF(0, 56, 0), TG_ROCK, Enum.PartType.Ball)
		for s = -1, 1, 2 do
			add(V(8, 26, 8), CF(s * 16, 34, -2) * CFrame.Angles(0, 0, s * 0.25), TG_DARK)
			add(V(9, 22, 9), CF(s * 7, 10, 0), TG_DARK)
			add(V(2, 2, 2), CF(s * 2.6, 57, -6.6), TG_LAVA, Enum.PartType.Ball)
		end
		if d.m then
			colossusOf[d.m] = parts
		end
		task.delay(life, function()
			for _, p in ipairs(parts) do
				fadeOut(p, 0.4)
			end
		end)
		dust(base + V(0, 2, 0), 50, 6, 1.6)
		bloom(0.8, 0.6)
		shake(1)
	end
	VFX.tgColossusFist = function(d)
		local at = d.at :: Vector3
		local g = ground(at)
		local from = at + V(0, 70, 0)
		local fist = piece(V(10, 10, 12), CF(from), TG_ROCK, 0.1)
		stone(fist, Enum.Material.Slate)
		tween(fist, 0.22, { CFrame = CF(g + V(0, 4, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.22, function()
			fadeOut(fist, 0.4, V(14, 4, 16))
			lavaCracks(g, 10, 7, 1)
			Fx.ring(g + V(0, 0.4, 0), TG_DUST, 4, 26, 0.45)
			dust(g + V(0, 2, 0), 20, 4, 1)
			Fx.debris(g, 12, 22)
			pcall(Fx.sound, "heavy", 0.8, 0.5, g)
			shake(0.9)
		end)
	end
	VFX.tgColossusSlam = function(d)
		local g = ground(d.at)
		local r = d.radius or 50
		if d.m then
			colossusOf[d.m] = nil
		end
		bloom(2.2, 0.9)
		flashL(g + V(0, 6, 0), TG_LAVA, r * 3, 10, 0.5)
		lavaCracks(g, r, 18, 2.4)
		for k = 1, 3 do
			task.delay(k * 0.08, function()
				Fx.ring(g + V(0, 0.5 + k, 0), k == 2 and TG_LAVA or TG_DUST, 6, r * (1.4 + k * 0.4), 0.7)
			end)
		end
		dust(g + V(0, 2, 0), 70, 6, 1.8)
		Fx.debris(g, 24, 40)
		pcall(Fx.sound, "heavy", 1, 0.3, g)
		shake(2.2)
	end
	--------------------------------------------------------------------
	-- 3.102.5판 거신권 기술 새로: 진짜 산 · 집채만 한 바위 · 돌기둥 · 바위 손 · 바위 거신
	--   바위는 여러 덩이를 비틀어 겹친 "모난 바위" 로 짓고, 여럿을 한 덩어리 (무리) 로 함께 움직인다
	--------------------------------------------------------------------
	;(function()
		local ROCKS = { Color3.fromRGB(128, 116, 104), Color3.fromRGB(106, 96, 88), Color3.fromRGB(146, 134, 118), Color3.fromRGB(86, 78, 72) }
		local DIRT, DIRT2 = Color3.fromRGB(104, 80, 58), Color3.fromRGB(74, 57, 42)
		local GRASS, PINE = Color3.fromRGB(92, 120, 66), Color3.fromRGB(52, 82, 50)
		local SNOW = Color3.fromRGB(236, 240, 246)
		local WOOD = Color3.fromRGB(88, 64, 44)
		local function rc(): Color3
			return ROCKS[math.random(#ROCKS)]
		end
		local function jit(): CFrame
			return CFrame.Angles((math.random() - 0.5) * 0.9, math.random() * 6.28, (math.random() - 0.5) * 0.9)
		end
		local function newG(): any
			return { parts = {}, offs = {}, cf = CF() }
		end
		local function addP(gr: any, p: BasePart, off: CFrame)
			table.insert(gr.parts, p)
			table.insert(gr.offs, off)
			p.CFrame = gr.cf * off
		end
		local function blk(gr: any, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?): BasePart
			local p = piece(size, CF(), color, 0)
			stone(p, mat or Enum.Material.Rock)
			addP(gr, p, off)
			return p
		end
		local function ball(gr: any, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?): BasePart
			local p = piece(size, CF(), color, 0, Enum.PartType.Ball)
			stone(p, mat or Enum.Material.Rock)
			addP(gr, p, off)
			return p
		end
		-- 모난 바위 한 덩이: 비튼 돌 셋을 겹친다
		local function chunk(gr: any, s: number, off: CFrame, color: Color3?)
			local c = color or rc()
			for k = 1, 3 do
				local sz = V(s * (0.7 + math.random() * 0.5), s * (0.6 + math.random() * 0.5), s * (0.7 + math.random() * 0.5))
				blk(gr, sz, off * CF((math.random() - 0.5) * s * 0.3, (math.random() - 0.5) * s * 0.2, (math.random() - 0.5) * s * 0.3) * jit(), c:Lerp(ROCKS[4], math.random() * 0.3), k == 2 and Enum.Material.Slate or Enum.Material.Rock)
			end
		end
		local function setG(gr: any, cf: CFrame)
			gr.cf = cf
			for i, p in ipairs(gr.parts) do
				p.CFrame = cf * gr.offs[i]
			end
		end
		local function alive(gr: any): boolean
			return gr.parts[1] ~= nil and gr.parts[1].Parent ~= nil
		end
		local function moveG(gr: any, to: CFrame, time: number, ease: (number) -> number, done: (() -> ())?)
			local from = gr.cf
			local t0 = os.clock()
			-- 3.102.11판: 새 움직임이 오면 앞의 움직임은 멈춘다 (들던 움직임이 내리치는 움직임을 덮어 산이 머리 위에 남던 것)
			gr.mv = (gr.mv or 0) + 1
			local tok = gr.mv
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not alive(gr) or gr.mv ~= tok then
					conn:Disconnect()
					return
				end
				local k = math.min(1, (os.clock() - t0) / time)
				setG(gr, from:Lerp(to, ease(k)))
				if k >= 1 then
					conn:Disconnect()
					if done then
						done()
					end
				end
			end)
		end
		local function eOut(k: number): number
			return 1 - (1 - k) ^ 3
		end
		local function eIn(k: number): number
			return k * k * k
		end
		local function eIO(k: number): number
			return k * k * (3 - 2 * k)
		end
		local function expire(gr: any, t: number)
			for _, p in ipairs(gr.parts) do
				Debris:AddItem(p, t)
			end
		end
		-- 무너진다: 조각이 하나씩 굴러 떨어지며 가라앉는다
		local function crumble(gr: any, life: number)
			local c = gr.cf.Position
			for _, p in ipairs(gr.parts) do
				if p.Parent then
					task.delay(math.random() * 0.3, function()
						if p.Parent then
							local out = p.Position - c
							out = V(out.X, 0, out.Z)
							out = out.Magnitude > 0.1 and out.Unit or V(0, 0, 0)
							tween(p, life, { CFrame = (p.CFrame * CFrame.Angles(math.random() * 2, math.random() * 2, 0)) + out * (3 + math.random() * 6) - V(0, 6 + math.random() * 12, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
							Debris:AddItem(p, life + 0.05)
						end
					end)
				end
			end
		end
		local function crumbs(p: BasePart, rate: number)
			local e = Instance.new("ParticleEmitter")
			e.Texture = TEX_SMOKE
			e.Color = ColorSequence.new(DIRT, DIRT2)
			e.Size = NumberSequence.new(1.2, 3.4)
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(1, 1.7)
			e.Rate = rate
			e.Speed = NumberRange.new(0, 1)
			e.Acceleration = V(0, -24, 0)
			e.Shape = Enum.ParticleEmitterShape.Box
			e.Parent = p
		end
		local function boom(g: Vector3, r: number, power: number)
			bloom(0.6 + power * 0.5, 0.5)
			flashL(g + V(0, 5, 0), TG_LAVA, r * 2.6, 4 + power * 2, 0.4)
			lavaCracks(g, r * 1.2, math.floor(8 + r * 0.25), 1.8)
			Fx.ring(g + V(0, 0.4, 0), TG_DUST, 5, r * 2.6, 0.7)
			dust(g + V(0, 2, 0), math.floor(30 + r * 1.2), 3 + r * 0.12, 1.6)
			Fx.debris(g, math.floor(12 + r * 0.4), 20 + r)
			pcall(Fx.sound, "heavy", 1, 0.32 + math.random() * 0.06, g)
			pcall(Fx.breakSound, "rock", 1, 0.5, g)
			shake(0.6 + power * 0.7)
		end

		------------------------------------------------------------------
		-- 산: 층층이 쌓인 바위 · 꼭대기로 모이는 능선 · 눈 덮인 봉우리 · 비탈의 소나무 · 뽑혀 나온 흙뿌리
		------------------------------------------------------------------
		local function mountain(s: number): any
			local gr = newG()
			local H, B = 30 * s, 19 * s
			for i = 0, 5 do
				local r = B * (1 - i / 6.3)
				local y = i * H / 6.4
				local n = 9 - i
				for k = 1, n do
					local a = k / n * math.pi * 2 + i * 0.5
					local cs = r * 0.75
					chunk(gr, cs, CF(math.cos(a) * r * 0.55, y + cs * 0.3, math.sin(a) * r * 0.55))
				end
				chunk(gr, r * 1.05, CF(0, y + r * 0.35, 0))
			end
			for k = 1, 5 do
				local a = k / 5 * math.pi * 2 + 0.4
				local p = V(math.cos(a) * B * 0.38, H * 0.4, math.sin(a) * B * 0.38)
				blk(gr, V(4 * s, H * 0.8, 7 * s), CFrame.lookAt(p, V(0, p.Y, 0)) * CFrame.Angles(-0.5, 0, 0), rc(), Enum.Material.Slate)
			end
			blk(gr, V(6 * s, 11 * s, 6 * s), CF(0, H - 2 * s, 0) * CFrame.Angles(0.2, 0.8, 0.15), rc(), Enum.Material.Slate)
			blk(gr, V(3.5 * s, 7 * s, 3.5 * s), CF(1.5 * s, H + 1.5 * s, -0.5 * s) * CFrame.Angles(-0.25, 0.3, 0.2), rc(), Enum.Material.Slate)
			ball(gr, V(9 * s, 3.6 * s, 9 * s), CF(0, H + 0.5 * s, 0), SNOW, Enum.Material.Snow)
			for k = 1, 6 do
				local a = k / 6 * math.pi * 2
				ball(gr, V(6 * s, 2.4 * s, 4.5 * s), CF(math.cos(a) * 4.5 * s, H - 3.5 * s, math.sin(a) * 4.5 * s) * CFrame.Angles(0, -a, 0.35), SNOW, Enum.Material.Snow)
			end
			for k = 1, 10 do
				local a = k / 10 * math.pi * 2 + 0.2
				local i = (k % 2) + 1
				local r = B * (1 - i / 6.3) * 0.95
				local p = V(math.cos(a) * r, i * H / 6.4 + r * 0.45, math.sin(a) * r)
				blk(gr, V(0.7 * s, 3 * s, 0.7 * s), CF(p + V(0, 1.5 * s, 0)), WOOD, Enum.Material.Wood)
				ball(gr, V(3 * s, 4.6 * s, 3 * s), CF(p + V(0, 4.4 * s, 0)), PINE:Lerp(GRASS, math.random() * 0.5), Enum.Material.Grass)
				ball(gr, V(2 * s, 3 * s, 2 * s), CF(p + V(0, 6.8 * s, 0)), PINE, Enum.Material.Grass)
			end
			for i = 1, 3 do
				local r = B * (0.95 - i * 0.22)
				local n = 7 - i
				for k = 1, n do
					local a = k / n * math.pi * 2 + i
					local sz = r * 0.8
					ball(gr, V(sz, 4 * s, sz), CF(math.cos(a) * r * 0.5, -i * 3 * s, math.sin(a) * r * 0.5), DIRT:Lerp(DIRT2, math.random()), Enum.Material.Ground)
				end
				ball(gr, V(r * 1.2, 4.5 * s, r * 1.2), CF(0, -i * 3 * s, 0), DIRT2, Enum.Material.Ground)
			end
			for k = 1, 10 do
				local a = k / 10 * math.pi * 2
				blk(gr, V(0.5 * s, 7 * s, 0.5 * s), CF(math.cos(a) * B * 0.45, -6 * s, math.sin(a) * B * 0.45) * CFrame.Angles(0.4 * math.cos(a), 0, 0.4 * math.sin(a)), WOOD, Enum.Material.Wood)
			end
			local seam = piece(V(0.8, B * 1.9, B * 1.9), CF(), TG_LAVA, 0.3, Enum.PartType.Cylinder)
			addP(gr, seam, CF(0, -0.6 * s, 0) * CFrame.Angles(0, 0, math.rad(90)))
			local L = Instance.new("PointLight")
			L.Color = TG_LAVA
			L.Range = 40
			L.Brightness = 2
			L.Parent = seam
			gr.H, gr.B, gr.seam = H, B, seam
			return gr
		end
		local lifted: { [any]: any } = {}
		local function scaleOf(m: any): number
			local sc = 1
			pcall(function()
				sc = m:GetScale()
			end)
			return math.clamp(sc, 1, 3)
		end
		VFX.tgLiftMountain = function(d)
			local r0 = rootOf(d.m)
			if not r0 then
				return
			end
			local look = lookOf(d)
			local s = scaleOf(d.m)
			local gr = mountain(s)
			expire(gr, 6)
			local front = ground(r0.Position + look * 24 * s)
			local yaw = CFrame.lookAt(V(), look)
			setG(gr, CF(front - V(0, gr.H + 8 * s, 0)) * yaw)
			crumbs(gr.seam, 50)
			lavaCracks(front, 16 * s, 12, 1.8)
			dust(front + V(0, 2, 0), 60, 5 * s, 1.8)
			Fx.ring(front + V(0, 0.4, 0), TG_DUST, 6, 46 * s, 0.8)
			pcall(Fx.breakSound, "rock", 1.3, 0.4, front)
			pcall(Fx.sound, "heavy", 1, 0.25, front)
			shake(1.1)
			moveG(gr, CF(front + V(0, 12 * s, 0)) * yaw * CFrame.Angles(0.05, 0, -0.04), 0.5, eOut, function()
				local p0 = r0.Parent and r0.Position or front
				moveG(gr, CF(p0 + V(0, 17 * s, 0)) * yaw * CFrame.Angles(0.08, 0, 0.05), 0.35, eIO, function()
					-- 내리칠 때까지 머리 위에 든 채로 따라온다 (조금 흔들리며)
					gr.mv = (gr.mv or 0) + 1
					local tok = gr.mv
					local t0 = os.clock()
					local conn
					conn = RunService.RenderStepped:Connect(function()
						if not alive(gr) or gr.mv ~= tok then
							conn:Disconnect()
							return
						end
						local t = os.clock() - t0
						local p1 = r0.Parent and r0.Position or p0
						setG(gr, CF(p1 + V(0, 17 * s + math.sin(t * 5) * 0.4 * s, 0)) * yaw * CFrame.Angles(0.08 + math.sin(t * 3) * 0.02, 0, 0.05))
					end)
				end)
			end)
			if d.m then
				lifted[d.m] = gr
			end
		end
		VFX.tgMountainSlam = function(d)
			local g = ground(d.at)
			local gr = d.m and lifted[d.m]
			if not gr or not alive(gr) then
				task.delay(0.15, function()
					boom(g, d.radius or 18, 2)
				end)
				return
			end
			lifted[d.m] = nil
			local yaw = gr.cf - gr.cf.Position
			moveG(gr, CF(g - V(0, gr.H * 0.2, 0)) * yaw * CFrame.Angles(-0.1, 0, 0.06), 0.15, eIn, function()
				gr.seam.Transparency = 1
				boom(g, gr.B * 1.3, 2.4)
				task.delay(1.2, function()
					crumble(gr, 1)
					dust(g + V(0, 4, 0), 50, 6, 1.8)
					pcall(Fx.breakSound, "rock", 1.1, 0.45, g)
					shake(0.6)
				end)
			end)
		end

		------------------------------------------------------------------
		-- 집채만 한 바위: 땅에서 뜯겨 나와 구르며 날아간다 (밑에 흙이 매달린 채)
		------------------------------------------------------------------
		local function boulderG(s: number): any
			local gr = newG()
			chunk(gr, 5 * s, CF())
			chunk(gr, 4 * s, CF(2.2 * s, 1.4 * s, 0.4 * s))
			chunk(gr, 3.8 * s, CF(-2.2 * s, 0.9 * s, 1 * s))
			chunk(gr, 3.2 * s, CF(0.3 * s, -1.4 * s, -1.6 * s))
			ball(gr, V(3.4 * s, 1.2 * s, 3 * s), CF(0.6 * s, 3 * s, 0) * CFrame.Angles(0.3, 0, 0.2), GRASS, Enum.Material.Grass)
			ball(gr, V(4.4 * s, 2.2 * s, 4.4 * s), CF(0, -2.8 * s, 0), DIRT, Enum.Material.Ground)
			return gr
		end
		VFX.tgBoulder = function(d)
			local from = d.from :: Vector3
			local look = lookOf(d)
			local len = d.length or 32
			local gr = boulderG(1.35)
			expire(gr, 1)
			local g0 = ground(from + look * 3)
			setG(gr, CF(g0 - V(0, 3, 0)))
			lavaCracks(g0, 5, 6, 1)
			dust(g0 + V(0, 1, 0), 18, 3, 1)
			pcall(Fx.breakSound, "rock", 0.9, 0.6, g0)
			local start = g0 + V(0, 5, 0)
			local T = 0.32
			local t0 = os.clock()
			local nextDust = 0
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not alive(gr) then
					conn:Disconnect()
					return
				end
				local k = math.min(1, (os.clock() - t0) / T)
				local pos = start + look * (len - 3) * k + V(0, math.sin(k * math.pi) * 7, 0)
				setG(gr, CFrame.lookAt(pos, pos + look) * CFrame.Angles(-k * 7, 0, 0))
				if k > nextDust then
					nextDust += 0.25
					gEmit(pos, TEX_SMOKE, DIRT, DIRT2, 4, 2.4, 2, 0.8, 0, V(0, -6, 0))
				end
				if k >= 1 then
					conn:Disconnect()
					for _, p in ipairs(gr.parts) do
						p:Destroy()
					end
				end
			end)
		end
		local function flingChunks(g: Vector3, n: number, power: number, size: number)
			for _ = 1, n do
				local gr = newG()
				chunk(gr, size * (0.5 + math.random() * 0.7), CF())
				expire(gr, 1.4)
				setG(gr, CF(g + V(0, 2, 0)))
				local a = math.random() * math.pi * 2
				local dir = V(math.cos(a), 0, math.sin(a))
				local dist = power * (0.5 + math.random() * 0.6)
				local up = power * (0.3 + math.random() * 0.4)
				local T = 0.7 + math.random() * 0.3
				local t0 = os.clock()
				local spin = V(math.random() * 8, math.random() * 8, 0)
				local conn
				conn = RunService.RenderStepped:Connect(function()
					if not alive(gr) then
						conn:Disconnect()
						return
					end
					local k = math.min(1, (os.clock() - t0) / T)
					setG(gr, CF(g + V(0, 2, 0) + dir * dist * k + V(0, up * 4 * k * (1 - k) - 2 * k, 0)) * CFrame.Angles(spin.X * k, spin.Y * k, 0))
					if k >= 1 then
						conn:Disconnect()
						gEmit(gr.cf.Position, TEX_SMOKE, TG_DUST, TG_DARK, 3, 1.6, 2, 0.7, 0)
						for _, p in ipairs(gr.parts) do
							fadeOut(p, 0.4)
						end
					end
				end)
			end
		end
		VFX.tgBoulderBurst = function(d)
			local g = ground(d.at)
			flingChunks(g, 12, 16, 2.6)
			dust(g + V(0, 2, 0), 30, 4, 1.2)
			flashL(g + V(0, 3, 0), TG_LAVA, 26, 3, 0.25)
			lavaCracks(g, 8, 7, 1.2)
			pcall(Fx.breakSound, "rock", 1, 0.55, g)
			shake(0.8)
		end

		------------------------------------------------------------------
		-- 돌기둥: 비틀린 마디가 좁아지며 뾰족하게 (현무암 기둥 같은)
		------------------------------------------------------------------
		local function spire(p: Vector3, h: number, w: number, lean: CFrame, life: number, rise: number?)
			local parts = {}
			local segs = 3
			for i = 0, segs - 1 do
				local ww = w * (1 - i * 0.27)
				local hh = h / segs * 1.2
				local q = piece(V(ww, hh, ww), CF(), rc(), 0)
				stone(q, Enum.Material.Slate)
				q.CFrame = CF(p) * lean * CF(0, hh * 0.5 + i * h / segs, 0) * CFrame.Angles(0, i * 0.7 + math.random(), 0)
				table.insert(parts, q)
			end
			local tip = piece(V(w * 0.32, h * 0.28, w * 0.32), CF(), rc(), 0)
			stone(tip, Enum.Material.Slate)
			tip.CFrame = CF(p) * lean * CF(0, h * 1.08, 0) * CFrame.Angles(0, 0.78, 0)
			table.insert(parts, tip)
			local up = (CF(p) * lean).UpVector * (h * 1.15)
			for _, q in ipairs(parts) do
				local fin = q.CFrame
				q.CFrame = fin - up
				tween(q, rise or 0.14, { CFrame = fin }, Enum.EasingStyle.Back)
				task.delay(life, function()
					if q.Parent then
						tween(q, 0.35, { CFrame = fin - up }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
						Debris:AddItem(q, 0.4)
					end
				end)
			end
			gEmit(p + V(0, 0.5, 0), TEX_SMOKE, TG_DUST, TG_DARK, 3, w * 0.8, 2, 0.8, 0)
		end
		VFX.tgSpikes = function(d)
			local g = ground(d.at)
			local r = d.radius or 10
			local inner = d.inner or 0
			local n = math.max(9, math.floor(r * 1.3))
			for i = 1, n do
				local a = i / n * math.pi * 2 + math.random() * 0.2
				local rr = (inner + r) / 2 + (math.random() - 0.5) * 2
				local p = ground(g + V(math.cos(a) * rr, 0, math.sin(a) * rr))
				local out = V(math.cos(a), 0, math.sin(a))
				local lean = CFrame.lookAt(V(), out) * CFrame.Angles(-(0.15 + math.random() * 0.35), 0, 0)
				lean = lean - lean.Position
				spire(p, 5 + math.random() * 5, 2.2 + math.random() * 1.2, lean, 0.8)
			end
			lavaCracks(g, r, 6, 0.9)
			Fx.ring(g + V(0, 0.4, 0), TG_DUST, inner * 2 + 2, r * 2.3, 0.4)
			pcall(Fx.breakSound, "rock", 0.8, 0.6, g)
			shake(0.45)
		end

		------------------------------------------------------------------
		-- 하늘의 바위 (천붕지열): 떠오른 바위 무리 · 불꼬리를 단 낙석
		------------------------------------------------------------------
		VFX.tgSkyRocks = function(d)
			local g = ground(d.at)
			local life = d.life or 3
			if camNear(g, 170) then
				domainTitle("天崩地裂", "천붕지열 · 하늘이 무너진다", 2)
			end
			for _ = 1, 7 do
				local gr = boulderG(0.9 + math.random() * 0.8)
				expire(gr, life + 0.6)
				local at = g + V((math.random() - 0.5) * 80, 55 + math.random() * 25, (math.random() - 0.5) * 80)
				setG(gr, CF(at + V(0, 30, 0)) * jit())
				moveG(gr, CF(at) * jit(), life, eOut, function()
					crumble(gr, 0.5)
				end)
			end
			gEmit(g + V(0, 55, 0), TEX_SMOKE, TG_DUST, TG_DARK, 40, 14, 6, life, 0, V(0, -1, 0))
			pcall(Fx.sound, "heavy", 1, 0.22, g)
			shake(0.7)
		end
		VFX.tgRockFall = function(d)
			local at = d.at :: Vector3
			local g = ground(at)
			local gr = boulderG(1.1 + math.random() * 0.3)
			expire(gr, 1.5)
			local from = at + V((math.random() - 0.5) * 20, 55, (math.random() - 0.5) * 20)
			setG(gr, CF(from) * jit())
			local core = gr.parts[1]
			local e = Instance.new("ParticleEmitter")
			e.Texture = TEX_SMOKE
			e.Color = ColorSequence.new(TG_LAVA, TG_DARK)
			e.LightEmission = 0.4
			e.Size = NumberSequence.new(3, 6)
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(0.4, 0.7)
			e.Rate = 80
			e.Speed = NumberRange.new(0, 0)
			e.Parent = core
			moveG(gr, CF(g + V(0, 2, 0)) * jit(), 0.25, eIn, function()
				e.Enabled = false
				boom(g, 8, 0.8)
				flingChunks(g, 5, 10, 1.6)
				crumble(gr, 0.6)
			end)
		end
		VFX.tgEarthSplit = function(d)
			local g = ground(d.at)
			local r = d.radius or 40
			for ring = 1, 2 do
				local n = ring == 1 and 10 or 16
				for i = 1, n do
					local a = i / n * math.pi * 2 + ring * 0.3
					local rr = r * (ring == 1 and 0.35 or 0.65)
					local p = ground(g + V(math.cos(a) * rr, 0, math.sin(a) * rr))
					local out = V(math.cos(a), 0, math.sin(a))
					local lean = CFrame.lookAt(V(), out) * CFrame.Angles(-(0.25 + math.random() * 0.3), 0, 0)
					lean = lean - lean.Position
					task.delay(ring * 0.08, function()
						spire(p, 12 + math.random() * 10 - ring * 2, 4.5 + math.random() * 2, lean, 1.1, 0.2)
					end)
				end
			end
			boom(g, r, 3)
			flingChunks(g, 14, 30, 3)
		end

		------------------------------------------------------------------
		-- 바위 손 (거신의 손): 땅에서 솟아 굽은 손가락으로 움켜쥐고, 짓이길 때 땅속으로 내리꽂힌다
		------------------------------------------------------------------
		local function handG(s: number): any
			local gr = newG()
			chunk(gr, 4.2 * s, CF(0, -4 * s, 0))
			chunk(gr, 3.6 * s, CF(0, -8 * s, 0))
			blk(gr, V(6 * s, 4.6 * s, 3 * s), CF(0, 0, 0), rc(), Enum.Material.Slate)
			for i = 1, 4 do
				local x = (i - 2.5) * 1.5 * s
				local cf = CF(x, 2.2 * s, 0)
				for seg = 1, 3 do
					local len = (2.6 - seg * 0.4) * s
					cf = cf * CFrame.Angles(0.42, 0, 0)
					blk(gr, V(1.3 * s, len, 1.4 * s), cf * CF(0, len / 2, 0), rc(), Enum.Material.Slate)
					cf = cf * CF(0, len, 0)
				end
			end
			local th = CF(3.3 * s, 0.2 * s, 0) * CFrame.Angles(0.3, 0, -0.6)
			blk(gr, V(1.5 * s, 2.6 * s, 1.5 * s), th * CF(0, 1.3 * s, 0), rc(), Enum.Material.Slate)
			blk(gr, V(1.3 * s, 2 * s, 1.3 * s), th * CF(0, 2.6 * s, 0) * CFrame.Angles(0.5, 0, 0.4) * CF(0, 1 * s, 0), rc(), Enum.Material.Slate)
			for k = 1, 5 do
				local q = piece(V(0.3, 1.2 * s, 0.3), CF(), TG_LAVA, 0.1)
				addP(gr, q, CF((math.random() - 0.5) * 4 * s, (math.random() - 0.5) * 3 * s, -1.55 * s) * CFrame.Angles(0, 0, (math.random() - 0.5) * 1.5))
			end
			return gr
		end
		local hands: { any } = {}
		VFX.tgHandGrab = function(d)
			local at = d.at :: Vector3
			local g = ground(at)
			local gr = handG(1.5)
			expire(gr, 1.6)
			local cam = workspace.CurrentCamera
			local face = cam and V(cam.CFrame.Position.X - g.X, 0, cam.CFrame.Position.Z - g.Z) or V(0, 0, 1)
			face = face.Magnitude > 0.1 and face.Unit or V(0, 0, 1)
			local yaw = CFrame.lookAt(V(), -face)
			setG(gr, CF(g - V(0, 12, 0)) * yaw)
			moveG(gr, CF(g + V(0, 4.5, 0)) * yaw, 0.22, eOut)
			table.insert(hands, { gr = gr, at = g, t = os.clock() })
			lavaCracks(g, 5, 6, 1)
			dust(g + V(0, 1, 0), 16, 2.6, 0.9)
			pcall(Fx.breakSound, "rock", 0.8, 0.7, g)
			shake(0.4)
		end
		VFX.tgHandCrush = function(d)
			local g = ground(d.at)
			local best, bi = nil, 0
			for i, h in ipairs(hands) do
				if os.clock() - h.t < 2 and (h.at - g).Magnitude < 14 and alive(h.gr) then
					best, bi = h, i
					break
				end
			end
			if best then
				table.remove(hands, bi)
				local gr = best.gr
				local yaw = gr.cf - gr.cf.Position
				moveG(gr, CF(g + V(0, 9, 0)) * yaw, 0.12, eOut, function()
					moveG(gr, CF(g - V(0, 3, 0)) * yaw * CFrame.Angles(0.5, 0, 0), 0.12, eIn, function()
						boom(g, 7, 0.7)
						crumble(gr, 0.6)
					end)
				end)
			else
				boom(g, 7, 0.7)
			end
			for i = #hands, 1, -1 do
				if os.clock() - hands[i].t > 2 then
					table.remove(hands, i)
				end
			end
		end

		------------------------------------------------------------------
		-- 거신 진각: 발자국 모양으로 땅이 꺼지고 둘레 바위가 튀어 오른다
		------------------------------------------------------------------
		VFX.tgTitanStomp = function(d)
			local g = ground(d.at)
			local r = d.radius or 22
			for i = 1, 14 do
				local a = i / 14 * math.pi * 2 + math.random() * 0.3
				local rr = r * (0.55 + math.random() * 0.35)
				local p = ground(g + V(math.cos(a) * rr, 0, math.sin(a) * rr))
				local out = V(math.cos(a), 0, math.sin(a))
				local lean = CFrame.lookAt(V(), out) * CFrame.Angles(-(0.6 + math.random() * 0.4), 0, 0)
				lean = lean - lean.Position
				spire(p, 3 + math.random() * 3, 3 + math.random() * 1.5, lean, 0.55, 0.1)
			end
			boom(g, r, d.big and 1.8 or 1.2)
			flingChunks(g, d.big and 10 or 6, r * 0.8, 2)
		end

		------------------------------------------------------------------
		-- 대지 뒤집기: 풀 · 나무 · 바위가 얹힌 땅 한 판이 통째로 들려 뒤집힌다 (밑은 흙과 뿌리)
		------------------------------------------------------------------
		local function landG(r: number): any
			local gr = newG()
			local top = piece(V(1.2, r * 1.8, r * 1.8), CF(), GRASS, 0, Enum.PartType.Cylinder)
			stone(top, Enum.Material.Grass)
			addP(gr, top, CF(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)))
			local n = math.floor(r * 0.7)
			for k = 1, n do
				local a = k / n * math.pi * 2
				chunk(gr, r * 0.22, CF(math.cos(a) * r * 0.88, -r * 0.06, math.sin(a) * r * 0.88))
			end
			for i = 1, 3 do
				local rr = r * (0.85 - i * 0.22)
				ball(gr, V(rr * 2, r * 0.18, rr * 2), CF(0, -i * r * 0.1, 0), DIRT:Lerp(DIRT2, i / 3), Enum.Material.Ground)
			end
			for k = 1, 12 do
				local a = k / 12 * math.pi * 2
				blk(gr, V(0.5, r * 0.3, 0.5), CF(math.cos(a) * r * 0.4, -r * 0.35, math.sin(a) * r * 0.4) * CFrame.Angles(0.5 * math.cos(a), 0, 0.5 * math.sin(a)), WOOD, Enum.Material.Wood)
			end
			for k = 1, 6 do
				local a = math.random() * math.pi * 2
				local rr = r * (0.2 + math.random() * 0.55)
				local p = V(math.cos(a) * rr, 0.6, math.sin(a) * rr)
				if k <= 3 then
					blk(gr, V(0.8, 4, 0.8), CF(p + V(0, 2, 0)), WOOD, Enum.Material.Wood)
					ball(gr, V(3.4, 5, 3.4), CF(p + V(0, 5.5, 0)), PINE:Lerp(GRASS, math.random() * 0.5), Enum.Material.Grass)
				else
					chunk(gr, 2.6, CF(p + V(0, 1, 0)))
				end
			end
			return gr
		end
		local lands: { [any]: any } = {}
		VFX.tgGroundLift = function(d)
			local g = ground(d.at)
			local r = d.radius or 28
			local gr = landG(r)
			expire(gr, 3.5)
			setG(gr, CF(g - V(0, 0.4, 0)))
			moveG(gr, CF(g + V(0, 12, 0)) * CFrame.Angles(0.12, 0.3, -0.08), 0.6, eOut)
			local core = gr.parts[1]
			crumbs(core, 60)
			if d.m then
				lands[d.m] = gr
			end
			lavaCracks(g, r, 14, 1.6)
			dust(g + V(0, 2, 0), 50, 5, 1.4)
			Fx.ring(g + V(0, 0.5, 0), TG_DUST, r * 1.6, r * 2.4, 0.6)
			pcall(Fx.breakSound, "rock", 1.2, 0.4, g)
			shake(1.1)
		end
		VFX.tgGroundFlip = function(d)
			local g = ground(d.at)
			local r = d.radius or 28
			local gr = d.m and lands[d.m]
			if gr and alive(gr) then
				lands[d.m] = nil
				moveG(gr, CF(g + V(0, 22, 0)) * CFrame.Angles(math.pi * 0.55, 0.3, 0), 0.1, eOut, function()
					moveG(gr, CF(g + V(0, 2, 0)) * CFrame.Angles(math.pi, 0.3, 0), 0.12, eIn, function()
						boom(g, r, 2.4)
						flingChunks(g, 12, r, 2.6)
						task.delay(0.6, function()
							crumble(gr, 0.8)
						end)
					end)
				end)
			else
				task.delay(0.2, function()
					boom(g, r, 2.4)
				end)
			end
		end

		------------------------------------------------------------------
		-- 거신강림: 등 뒤의 땅에서 바위 거신이 몸을 일으킨다 (갈라진 몸 사이로 용암 빛 · 타는 눈)
		------------------------------------------------------------------
		local function colossusG(): any
			local gr = newG()
			for sx = -1, 1, 2 do
				chunk(gr, 9, CF(sx * 7, 4, 0))
				chunk(gr, 8, CF(sx * 7, 12, 0))
				chunk(gr, 9, CF(sx * 7.5, 20, 0))
			end
			chunk(gr, 16, CF(0, 27, 0))
			for k = 0, 2 do
				chunk(gr, 15 - k, CF(-5, 33 + k * 6, 0))
				chunk(gr, 15 - k, CF(5, 33 + k * 6, 0))
			end
			chunk(gr, 12, CF(0, 47, -1))
			for sx = -1, 1, 2 do
				chunk(gr, 11, CF(sx * 15, 47, 0))
				chunk(gr, 8, CF(sx * 18, 39, 0))
				chunk(gr, 7.5, CF(sx * 19, 31, -1))
				chunk(gr, 9.5, CF(sx * 19.5, 23, -2))
			end
			chunk(gr, 8, CF(0, 57, -1))
			chunk(gr, 5, CF(0, 61, 0))
			for sx = -1, 1, 2 do
				local eye = piece(V(1.6, 1, 1), CF(), TG_LAVA, 0, Enum.PartType.Ball)
				addP(gr, eye, CF(sx * 1.8, 57.5, -5))
				local L = Instance.new("PointLight")
				L.Color = TG_LAVA
				L.Range = 14
				L.Brightness = 3
				L.Parent = eye
			end
			local seams = {
				{ V(0.5, 16, 0.5), CF(0, 38, -7.2) * CFrame.Angles(0, 0, 0.15) },
				{ V(0.5, 10, 0.5), CF(-3, 33, -7.2) * CFrame.Angles(0, 0, -0.6) },
				{ V(0.5, 9, 0.5), CF(3.5, 42, -7.2) * CFrame.Angles(0, 0, 0.7) },
				{ V(0.4, 8, 0.4), CF(0, 27, -7.4) * CFrame.Angles(0, 0, 1.3) },
			}
			for _, sm in ipairs(seams) do
				local q = piece(sm[1], CF(), TG_LAVA, 0)
				addP(gr, q, sm[2])
			end
			local heart = piece(V(4, 4, 1), CF(), TG_LAVA, 0.2, Enum.PartType.Ball)
			addP(gr, heart, CF(0, 40, -6.8))
			local L = Instance.new("PointLight")
			L.Color = TG_LAVA
			L.Range = 50
			L.Brightness = 3
			L.Parent = heart
			return gr
		end
		local colossi: { [any]: any } = {}
		VFX.tgColossus = function(d)
			local r0 = rootOf(d.m)
			local g = ground(d.at)
			local life = d.life or 3
			if camNear(g, 180) then
				domainTitle("巨神降臨", "거신강림", 2)
			end
			local look = lookOf(d)
			local base = ground((r0 and r0.Position or g) - look * 26)
			local yaw = CFrame.lookAt(V(), look)
			local gr = colossusG()
			expire(gr, life + 2)
			setG(gr, CF(base - V(0, 66, 0)) * yaw)
			moveG(gr, CF(base - V(0, 2, 0)) * yaw, 0.9, eOut)
			crumbs(gr.parts[1], 40)
			if d.m then
				colossi[d.m] = gr
			end
			lavaCracks(base, 26, 16, 2.4)
			dust(base + V(0, 2, 0), 80, 7, 2.2)
			Fx.ring(base + V(0, 0.5, 0), TG_DUST, 10, 90, 1)
			pcall(Fx.sound, "heavy", 1.2, 0.2, base)
			pcall(Fx.breakSound, "rock", 1.3, 0.35, base)
			bloom(0.8, 0.6)
			shake(1.3)
			task.delay(life + 0.3, function()
				if colossi[d.m] == gr then
					colossi[d.m] = nil
				end
				if alive(gr) then
					crumble(gr, 1.2)
				end
			end)
		end
		local function fistG(s: number): any
			local gr = newG()
			for i = 1, 4 do
				chunk(gr, 3 * s, CF((i - 2.5) * 2.6 * s, -3 * s, -1.5 * s))
			end
			chunk(gr, 7 * s, CF(0, 0, 0))
			chunk(gr, 3.2 * s, CF(4.5 * s, -0.5 * s, -1 * s))
			for k = 1, 4 do
				chunk(gr, (6 - k * 0.4) * s, CF(0, 4 * s + k * 5 * s, 0))
			end
			for k = 1, 4 do
				local q = piece(V(0.4, 4 * s, 0.4), CF(), TG_LAVA, 0)
				addP(gr, q, CF((math.random() - 0.5) * 5 * s, 2 * s + k * 4 * s, -3.4 * s) * CFrame.Angles(0, 0, (math.random() - 0.5) * 1.4))
			end
			return gr
		end
		VFX.tgColossusFist = function(d)
			local at = d.at :: Vector3
			local g = ground(at)
			local gr = fistG(1.4)
			expire(gr, 2.2)
			local from = at + V(0, 70, 0)
			setG(gr, CF(from) * CFrame.Angles(0.15, math.random() * 6, 0))
			local yaw = gr.cf - gr.cf.Position
			moveG(gr, CF(g + V(0, 4, 0)) * yaw, 0.22, eIn, function()
				boom(g, 10, 1)
				flingChunks(g, 6, 12, 1.8)
				task.delay(0.35, function()
					if alive(gr) then
						moveG(gr, CF(g + V(0, 60, 0)) * yaw, 0.45, eIn, function()
							for _, p in ipairs(gr.parts) do
								p:Destroy()
							end
						end)
					end
				end)
			end)
		end
		VFX.tgColossusSlam = function(d)
			local g = ground(d.at)
			local r = d.radius or 50
			local gr = d.m and colossi[d.m]
			if gr and alive(gr) then
				colossi[d.m] = nil
				moveG(gr, gr.cf * CFrame.Angles(-0.35, 0, 0) - V(0, 8, 0), 0.2, eIn, function()
					task.delay(0.4, function()
						crumble(gr, 1.4)
					end)
				end)
			end
			boom(g, r, 3.2)
			flingChunks(g, 18, r * 0.7, 3.2)
			for k = 1, 3 do
				task.delay(k * 0.08, function()
					Fx.ring(g + V(0, 0.5 + k, 0), k == 2 and TG_LAVA or TG_DUST, 6, r * (1.4 + k * 0.4), 0.7)
				end)
			end
		end
	end)()
	-- 3.101.3판 무게: 큰 한 방마다 공통으로 덧그리는 층
	--   패인 자리 (검게 그을려 오래 남는다) · 사방으로 굴러가는 흙먼지 벽 · 포물선으로 날아가 떨어지는 바위 · 주황 빛 · 떠오르는 불티
	local function rollDust(g: Vector3, r: number, life: number)
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2 + math.random() * 0.3
			local dir = V(math.cos(a), 0, math.sin(a))
			local h = piece(V(0.1, 0.1, 0.1), CF(g + V(0, 1.5, 0)), WHITE, 1)
			local e = Instance.new("ParticleEmitter")
			e.Texture = TEX_SMOKE
			e.Color = ColorSequence.new(TG_DUST, TG_DARK)
			e.LightEmission = 0
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, r * 0.12), NumberSequenceKeypoint.new(1, r * 0.3) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime = NumberRange.new(life * 0.6, life)
			e.Rate = 30
			e.Speed = NumberRange.new(1, 3)
			e.SpreadAngle = Vector2.new(40, 40)
			e.Acceleration = V(0, 1.5, 0)
			e.Drag = 2
			e.Parent = h
			tween(h, 0.7, { CFrame = CF(g + dir * r * 1.1 + V(0, 1.5, 0)) }, Enum.EasingStyle.Quad)
			task.delay(0.7, function()
				e.Enabled = false
			end)
			Debris:AddItem(h, life + 0.9)
		end
	end
	local function flingRocks(g: Vector3, r: number, n: number)
		for _ = 1, n do
			local a = math.random() * math.pi * 2
			local dir = V(math.cos(a), 0, math.sin(a))
			local from = g + V(0, 2, 0)
			local to = ground(g + dir * r * (0.6 + math.random() * 0.8))
			local up = 10 + math.random() * r * 0.5
			local b = rock(1.2 + math.random() * 2.2, CF(from))
			local spin = V(math.random() * 8, math.random() * 8, 0)
			local T = 0.6 + math.random() * 0.4
			local t0 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local k = math.min(1, (os.clock() - t0) / T)
				b.CFrame = CF(from:Lerp(to, k) + V(0, math.sin(k * math.pi) * up, 0)) * CFrame.Angles(spin.X * k, spin.Y * k, 0)
				if k >= 1 then
					conn:Disconnect()
					gEmit(to + V(0, 0.5, 0), TEX_SMOKE, TG_DUST, TG_DARK, 4, 1.4, 3, 0.6, 0)
					task.delay(1.5, function()
						if b.Parent then
							fadeOut(b, 0.6)
						end
					end)
				end
			end)
			Debris:AddItem(b, T + 2.3)
		end
	end
	local function heavy(g: Vector3, r: number)
		local crater = piece(V(0.3, r * 1.4, r * 1.4), CF(g + V(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 30, 26), 0.15, Enum.PartType.Cylinder)
		stone(crater, Enum.Material.Basalt)
		task.delay(2.5, function()
			fadeOut(crater, 1.5)
		end)
		local glow = piece(V(0.1, 0.1, 0.1), CF(g + V(0, 3, 0)), WHITE, 1)
		local L = Instance.new("PointLight")
		L.Color = TG_LAVA
		L.Range = math.min(60, r * 2.2)
		L.Brightness = 5
		L.Parent = glow
		tween(L, 1.2, { Brightness = 0 })
		Debris:AddItem(glow, 1.3)
		rollDust(g, r, 1.8)
		flingRocks(g, r, math.clamp(math.floor(r * 0.4), 5, 14))
		gEmit(g + V(0, 1, 0), TEX_SPARK, TG_LAVA, Color3.fromRGB(255, 90, 30), math.clamp(math.floor(r), 8, 40), 0.4, 8, 2.2, 1, V(0, 5, 0))
	end
	-- 큰 한 방 (이름 → 맞는 순간까지 늦춤 · 반지름 배율)
	local HEAVY = {
		tgBoulderBurst = { 0, 1 }, tgMountainSlam = { 0.15, 1 }, tgRockFall = { 0.25, 0.7 }, tgEarthSplit = { 0, 0.8 },
		tgHandCrush = { 0, 1 }, tgTitanStomp = { 0, 0.9 }, tgGroundFlip = { 0.2, 0.9 }, tgColossusFist = { 0.22, 1 },
		tgColossusSlam = { 0, 0.8 }, tgRise = { 0, 1 },
	}
	for name, cfg in pairs(HEAVY) do
		local f0 = VFX[name]
		if f0 then
			VFX[name] = function(d, a, b, c)
				f0(d, a, b, c)
				local g = ground(d.at)
				task.delay(cfg[1], function()
					heavy(g, (d.radius or 14) * cfg[2])
				end)
			end
		end
	end
	-- 3.101.4판 영화 같은 순간: 큰 기술에 띠 · 시야 펀치 · 먼지빛 하늘. 거신강림은 땅의 바위가 날아올라 거신을 짓는다
	local CIN = {
		tgSkyRocks = function(d, g) CINE.bars(g, 3.1); CINE.sky(g, 3.2, Color3.fromRGB(255, 214, 170), -0.3) end,
		tgEarthSplit = function(d, g) CINE.fov(g, 14, 0.6) end,
		tgMountainSlam = function(d, g) task.delay(0.15, function() CINE.fov(g, 9, 0.45) end) end,
		tgLiftMountain = function(d, g) CINE.bars(g, 1.6) end,
		tgGroundFlip = function(d, g) task.delay(0.2, function() CINE.fov(g, 11, 0.5) end) end,
		tgColossusSlam = function(d, g) CINE.fov(g, 16, 0.7) end,
		tgRise = function(d, g) CINE.bars(g, 1.4); CINE.fov(g, 10, 0.6) end,
		tgColossus = function(d, g)
			CINE.bars(g, 3.4)
			CINE.sky(g, 3.4, Color3.fromRGB(255, 200, 150), -0.35)
			-- 땅 둘레의 바위 서른이 솟아 등 뒤 거신의 몸으로 날아가 박힌다
			local r0 = rootOf(d.m)
			local look = lookOf(d)
			local base = (r0 and ground(r0.Position) or g) - look * 26
			for i = 1, 30 do
				task.delay(i * 0.012, function()
					local a = math.random() * math.pi * 2
					local from = ground(base + V(math.cos(a), 0, math.sin(a)) * (16 + math.random() * 30))
					local to = base + V((math.random() - 0.5) * 22, 8 + math.random() * 52, (math.random() - 0.5) * 12)
					local b = rock(2 + math.random() * 3, CF(from))
					gEmit(from + V(0, 0.5, 0), TEX_SMOKE, TG_DUST, TG_DARK, 3, 1.6, 3, 0.7, 0)
					local T = 0.45 + math.random() * 0.25
					local t0 = os.clock()
					local conn
					conn = RunService.RenderStepped:Connect(function()
						local k = math.min(1, (os.clock() - t0) / T)
						local e = 1 - (1 - k) ^ 3
						b.CFrame = CF(from:Lerp(to, e) + V(0, math.sin(k * math.pi) * 10, 0)) * CFrame.Angles(k * 5, k * 3, 0)
						if k >= 1 then
							conn:Disconnect()
							task.delay((d.life or 3) - T, function()
								if b.Parent then
									fadeOut(b, 0.4)
								end
							end)
						end
					end)
					Debris:AddItem(b, (d.life or 3) + 1)
				end)
			end
		end,
	}
	for name, add in pairs(CIN) do
		local f0 = VFX[name]
		if f0 then
			VFX[name] = function(d, a, b, c)
				f0(d, a, b, c)
				pcall(add, d, ground(d.at))
			end
		end
	end
end)()
------------------------------------------------------------------------
-- 3.101판 🌘 극 멸신권 연출: 흰 금 (빛을 벤 자리) · 그 속의 가는 붉은 선 · 검은 지움. 화려한 색은 쓰지 않는다
------------------------------------------------------------------------
;(function()
	local SL_W, SL_R, SL_K = Color3.fromRGB(246, 242, 234), Color3.fromRGB(200, 34, 44), Color3.fromRGB(18, 16, 20)
	-- 3.102.12판: 연출이 너무 빨리 사라지고 작았다. 멸신권 연출 전체를 더 오래 (×1.7) · 더 크게 (×1.35)
	local SL_T, SL_S = 1.7, 1.35
	-- 흰 금 한 줄: 넓게 번쩍였다가 가늘어지며 사라진다. 가운데에 붉은 실선이 조금 더 남는다
	local function seam(a: Vector3, b: Vector3, w: number, life: number?)
		w = w * SL_S
		local L = (b - a).Magnitude
		if L < 0.2 then
			return
		end
		local lf = (life or 0.35) * SL_T
		local cf = CFrame.lookAt((a + b) / 2, b)
		local core = piece(V(w, 0.25, L), cf, SL_W, 0)
		local red = piece(V(0.12, 0.3, L * 0.96), cf, SL_R, 0)
		tween(core, lf, { Size = V(0.04, 0.04, L * 1.04), Transparency = 1 }, Enum.EasingStyle.Quint)
		-- 3.101.3판: 붉은 실선은 오래 남아 천천히 식는다 (베인 자리가 눈에 남게)
		tween(red, lf * 3, { Size = V(0.04, 0.04, L), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(core, lf + 0.05)
		Debris:AddItem(red, lf * 3 + 0.05)
	end
	-- 3.101.1판: 멸신권의 바탕 그림은 "깨진 세상" 이다. 주먹이 닿은 자리에서 공간이 유리처럼 금 가고,
	--   금 간 조각이 떨어져 나가면 그 뒤에 검은 틈이 드러났다가 닫힌다 (예전의 검은 공 대신)
	-- 한 판 위에 금을 낸다: 가운데서 갈래 n 개가 뻗고, 갈래마다 꺾이며 잔가지를 친다. 고리 금이 갈래를 잇는다
	local function cracks(c: Vector3, right: Vector3, up: Vector3, r: number, n: number, life: number, w: number?)
		r, life = r * SL_S, life * SL_T
		local ww = w or 0.5
		local tips = {}
		for i = 1, n do
			local a = i / n * math.pi * 2 + (math.random() - 0.5) * 0.5
			local prev = c
			local seg = 3
			for k = 1, seg do
				local rr = r * k / seg * (0.85 + math.random() * 0.3)
				local aa = a + (math.random() - 0.5) * 0.35
				local p = c + (right * math.cos(aa) + up * math.sin(aa)) * rr
				seam(prev, p, ww * (1.4 - k * 0.3), life)
				if k == 2 and math.random() < 0.6 then
					local ab = aa + (math.random() < 0.5 and 0.6 or -0.6)
					seam(p, p + (right * math.cos(ab) + up * math.sin(ab)) * r * 0.3, ww * 0.6, life * 0.8)
				end
				prev = p
			end
			tips[i] = c + (right * math.cos(a) + up * math.sin(a)) * r * 0.5
		end
		for i = 1, n do
			seam(tips[i], tips[i % n + 1], ww * 0.5, life * 0.7)
		end
	end
	-- 금 간 판이 깨져 나간다: 흰 조각이 튀고, 뒤에서 검은 틈이 열렸다 닫힌다
	local function shatter(c: Vector3, normal: Vector3, r: number, life: number)
		r, life = r * SL_S, life * SL_T
		local n = normal.Magnitude > 0.01 and normal.Unit or V(0, 1, 0)
		local right = math.abs(n.Y) > 0.9 and V(1, 0, 0) or n:Cross(V(0, 1, 0)).Unit
		local up = right:Cross(n).Unit
		cracks(c, right, up, r, 7, life * 0.5, math.max(0.5, r * 0.06))
		task.delay(life * 0.25, function()
			-- 검은 틈: 판과 같은 쪽을 보는 얇은 원판 (빛을 받지 않는 검정)
			local hole = piece(V(0.15, r * 0.2, r * 0.2), CFrame.fromMatrix(c, n, up), SL_K, 0, Enum.PartType.Cylinder)
			hole.Material = Enum.Material.SmoothPlastic
			hole.CFrame = CFrame.fromMatrix(c, n, up, n:Cross(up))
			tween(hole, life * 0.25, { Size = V(0.15, r * 1.3, r * 1.3) }, Enum.EasingStyle.Quint)
			task.delay(life * 0.45, function()
				tween(hole, life * 0.3, { Size = V(0.1, 0.1, 0.1), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
			Debris:AddItem(hole, life + 0.1)
			-- 조각: 얇은 흰 쐐기가 판 밖으로 튀어 돌며 떨어진다
			for _ = 1, math.clamp(math.floor(r * 0.8), 6, 22) do
				local a = math.random() * math.pi * 2
				local d = (right * math.cos(a) + up * math.sin(a))
				local at = c + d * r * (0.2 + math.random() * 0.5)
				local sz = 0.6 + math.random() * r * 0.08
				local sh = piece(V(sz, 0.08, sz * 1.8), CFrame.lookAt(at, at + d) * CFrame.Angles(0, 0, math.random() * 3), SL_W, 0)
				sh.Material = Enum.Material.Glass
				local fly = d * (r * 0.4 + math.random() * r * 0.6) + n * (math.random() * 6) - V(0, 6 + math.random() * 8, 0)
				tween(sh, life * 0.7, { CFrame = sh.CFrame * CFrame.Angles(math.random() * 6, math.random() * 6, 0) + fly, Transparency = 1 }, Enum.EasingStyle.Quad)
				Debris:AddItem(sh, life * 0.7 + 0.05)
			end
			pcall(Fx.sound, "slash", 0.7, 1.6, c)
		end)
	end
	-- 예전 이름은 남긴다 (모든 지움이 이제 깨짐으로 그려진다): 카메라 쪽을 보는 판
	local function erase(at: Vector3, r: number, life: number)
		r, life = r * SL_S, life * SL_T
		local cam = workspace.CurrentCamera
		local n = cam and (cam.CFrame.Position - at) or V(0, 0, 1)
		shatter(at, n, r * 0.6, math.max(0.6, life))
	end
	-- 땅이 깨진다: 땅을 판으로
	local function shatterGround(g: Vector3, r: number, life: number)
		r, life = r * SL_S, life * SL_T
		shatter(g + V(0, 0.3, 0), V(0, 1, 0), r, life)
	end
	-- 맞힐 때: 맞은 자리의 공간에 작은 금이 간다 (강타 · 기술은 깨져 나간다)
	(ForgeFx :: any).slayCrack = function(pos: Vector3, big: boolean)
		local cam = workspace.CurrentCamera
		local n = cam and (cam.CFrame.Position - pos) or V(0, 0, 1)
		if big then
			shatter(pos, n, 3.2, 0.5)
		else
			local nn = n.Unit
			local right = math.abs(nn.Y) > 0.9 and V(1, 0, 0) or nn:Cross(V(0, 1, 0)).Unit
			cracks(pos, right, right:Cross(nn).Unit, 2.2, 5, 0.22, 0.25)
		end
	end
	-- 재: 흰 재와 붉은 불티가 천천히 떠오르고, 검은 연기가 한 줄기 피어오른다
	local function ash(at: Vector3, n: number, size: number, life: number)
		size, life = size * SL_S, life * SL_T
		gEmit(at, TEX_SPARK, SL_W, SL_R, n, size, 6, life * 2.2, 0.6, V(0, 1.2, 0))
		gEmit(at, TEX_SMOKE, Color3.fromRGB(30, 28, 32), Color3.fromRGB(8, 8, 10), math.ceil(n * 0.4), size * 5, 2, life * 2.5, 0, V(0, 2.5, 0))
	end
	-- 단신 (패시브): 상대 위로 세로 흰 금이 그어진다
	VFX.slayCut = function(d)
		local at = d.at :: Vector3
		task.delay(d.delay or 0.1, function()
			local tilt = (math.random() - 0.5) * 0.8
			local off = V(math.cos(tilt), 0, math.sin(tilt)) * 0
			seam(at + V(0, 9, 0) + off, at - V(0, 2, 0), 1.4, 0.3)
			local cam = workspace.CurrentCamera
			local nn = cam and (cam.CFrame.Position - at).Unit or V(0, 0, 1)
			local rt = math.abs(nn.Y) > 0.9 and V(1, 0, 0) or nn:Cross(V(0, 1, 0)).Unit
			cracks(at + V(0, 4, 0), rt, rt:Cross(nn).Unit, 3, 6, 0.35, 0.3)
			ash(at + V(0, 2, 0), 8, 0.4, 0.4)
			pcall(Fx.sound, "slash", 0.7, 0.7, at)
			shake(0.25)
		end)
	end
	VFX.slaySeam = function(d)
		local from = (d.from :: Vector3) + V(0, 2.4, 0)
		local dir = lookOf(d)
		local len = d.length or 30
		shatter(from + dir * 3, dir, 3.5, 0.5)
		seam(from + dir * 2, from + dir * len, 3, 0.6)
		local right = V(-dir.Z, 0, dir.X)
		for i = 1, 4 do
			local c = from + dir * (len * i / 5)
			task.delay(i * 0.03, function()
				cracks(c, right, V(0, 1, 0), 3 + math.random() * 1.5, 5, 0.45, 0.35)
			end)
		end
		pcall(Fx.sound, "slash", 0.9, 0.9, from)
	end
	VFX.slaySeamClose = function(d)
		local from = (d.from :: Vector3) + V(0, 2.4, 0)
		local dir = lookOf(d)
		local len = d.length or 30
		-- 벌어졌던 금이 양쪽에서 닫힌다
		local right = V(-dir.Z, 0, dir.X)
		for s = -1, 1, 2 do
			local a, b = from + dir * 2 + right * s * 3, from + dir * len + right * s * 3
			local p = piece(V(0.6, 3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), SL_K, 0.2)
			stone(p, Enum.Material.SmoothPlastic)
			tween(p, 0.12, { CFrame = CFrame.lookAt((a + b) / 2 - right * s * 3, b - right * s * 3) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			task.delay(0.12, function()
				fadeOut(p, 0.2)
			end)
		end
		task.delay(0.12, function()
			seam(from + dir * 2, from + dir * len, 1.6, 0.3)
			shatter(from + dir * len, dir, 5, 0.6)
			shake(0.4)
		end)
	end
	VFX.slayDash = function(d)
		local from = (d.from :: Vector3) + V(0, 2.4, 0)
		local dir = lookOf(d)
		afterimage(d.m, nil, 0.4, SL_K)
		seam(from - dir * 20, from, 1.2, 0.25)
		pcall(Fx.sound, "slash", 0.8, 1.2, from)
	end
	VFX.slayLate = function(d)
		local at = (d.at :: Vector3) + V(0, 2.4, 0)
		local dir = lookOf(d)
		seam(at, at + dir * (d.length or 20), 2.4, 0.45)
		ash(at + dir * 10, 10, 0.4, 0.5)
	end
	VFX.slayErase = function(d)
		local g = ground(d.at)
		shatterGround(g, (d.radius or 12) * 0.9, 0.8)
		erase(g + V(0, 3, 0), (d.radius or 12) * 1.2, 0.6)
		Fx.ring(g + V(0, 0.4, 0), SL_W, 2, (d.radius or 12) * 2.2, 0.35)
		shake(0.5)
	end
	local liftedBy: { [any]: Vector3 } = {}
	VFX.slayLift = function(d)
		local g = ground(d.at)
		-- 차올린 자리에서 흰 금이 하늘로 솟는다
		seam(g, g + V(0, 40, 0), 2, 0.5)
		ash(g + V(0, 2, 0), 12, 0.4, 0.6)
		if d.m then
			liftedBy[d.m] = g
		end
		afterimage(d.m, nil, 0.5, SL_K)
		shake(0.4)
	end
	VFX.slayDrop = function(d)
		local g = ground(d.at)
		local r = d.radius or 16
		if d.m then
			liftedBy[d.m] = nil
		end
		-- 위에서 내리꽂힌다: 세로 금 → 검은 지움 → 흰 고리
		seam(g + V(0, 50, 0), g, 3, 0.35)
		task.delay(0.08, function()
			bloom(1, 0.45)
			shatterGround(g, r * 1.3, 1.1)
			flashL(g + V(0, 3, 0), SL_W, r * 2.4, 4, 0.3)
			Fx.ring(g + V(0, 0.4, 0), SL_W, 4, r * 2.6, 0.5)
			Fx.debris(g, 14, 26)
			pcall(Fx.sound, "heavy", 1, 0.5, g)
			shake(1.4)
		end)
	end
	VFX.slayShock = function(d)
		local g = ground(d.at)
		Fx.ring(g + V(0, 0.5, 0), SL_R, 2, (d.radius or 24) * 2.2, 0.45)
	end
	-- 멸신: 하늘에 신의 고리가 떠오르고, 꿰뚫리면 부서져 조각이 쏟아진다
	local haloOf: { [any]: { BasePart } } = {}
	VFX.slayHalo = function(d)
		local g = ground(d.at)
		local life = d.life or 3
		if camNear(g, 170) then
			domainTitle("滅神", "멸신 · 신을 끊는다", 2)
		end
		local c = g + V(0, 46, 0)
		local parts = {}
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			local p = piece(V(7, 1.6, 2.4), CF(c + V(math.cos(a) * 26, 0, math.sin(a) * 26)) * CFrame.Angles(0, -a + math.pi / 2, 0), Color3.fromRGB(255, 240, 200), 1)
			tween(p, 0.6, { Transparency = 0.1 })
			Debris:AddItem(p, life + 0.6)
			table.insert(parts, p)
		end
		if d.m then
			haloOf[d.m] = parts
		end
		-- 뛰어올라 꿰뚫는다 (가운데로 흰 금이 솟는다)
		task.delay(0.6, function()
			seam(g + V(0, 2, 0), c + V(0, 4, 0), 2.6, 0.5)
			afterimage(d.m, nil, 0.5, SL_K)
			for _, p in ipairs(parts) do
				local out = (p.Position - c)
				out = out.Magnitude > 0.1 and out.Unit or V(1, 0, 0)
				p.Color = SL_W
				tween(p, life - 0.6, { CFrame = p.CFrame + out * 8 - V(0, 30, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			bloom(0.8, 0.4)
			pcall(Fx.sound, "slash", 1, 0.6, c)
			shake(0.8)
		end)
	end
	VFX.slayShard = function(d)
		local at = d.at :: Vector3
		local g = ground(at)
		local from = at + V((math.random() - 0.5) * 12, 44, (math.random() - 0.5) * 12)
		local sh = piece(V(1.2, 1.2, 8), CFrame.lookAt(from, g), SL_W, 0)
		stone(sh, Enum.Material.Glass)
		tween(sh, 0.2, { CFrame = CFrame.lookAt(g + (from - g).Unit * 3, g) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.2, function()
			fadeOut(sh, 0.3)
			seam(g + V(-3, 0.4, -3), g + V(3, 0.4, 3), 1.2, 0.3)
			seam(g + V(3, 0.4, -3), g + V(-3, 0.4, 3), 1.2, 0.3)
			ash(g + V(0, 1, 0), 8, 0.4, 0.5)
			shake(0.35)
		end)
	end
	VFX.slayVoid = function(d)
		local g = ground(d.at)
		local r = d.radius or 40
		if d.m then
			haloOf[d.m] = nil
		end
		bloom(1.6, 0.8)
		shatterGround(g, r * 0.9, 1.4)
		erase(g + V(0, 8, 0), r * 0.7, 1.0)
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2 + math.random() * 0.3
			local dir = V(math.cos(a), 0, math.sin(a))
			task.delay(i * 0.02, function()
				seam(g + V(0, 0.5, 0), g + dir * r + V(0, 0.5, 0), 1.6, 0.6)
			end)
		end
		Fx.ring(g + V(0, 0.5, 0), SL_W, 5, r * 2.4, 0.7)
		Fx.debris(g, 18, 34)
		pcall(Fx.sound, "heavy", 1, 0.35, g)
		shake(2)
	end
	-- 멸신화: 몸이 검은 그림자가 된다 (흰 윤곽). 내 화면만 세상의 색이 빠진다
	VFX.slayRise = function(d)
		local g = ground(d.at)
		local life = d.life or 20
		local m = d.m
		if typeof(m) == "Instance" and m:IsA("Model") then
			local h = Instance.new("Highlight")
			h.Name = "SlayForm"
			h.FillColor = SL_K
			h.OutlineColor = SL_W
			h.FillTransparency = 1
			h.OutlineTransparency = 1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = m
			tween(h, 0.5, { FillTransparency = 0.12, OutlineTransparency = 0 })
			task.delay(math.max(0.5, life - 0.6), function()
				if h.Parent then
					tween(h, 0.5, { FillTransparency = 1, OutlineTransparency = 1 })
					Debris:AddItem(h, 0.55)
				end
			end)
			-- 움직이는 동안 검은 잔상이 뒤에 남는다
			if life > 5 then
				task.spawn(function()
					local t0 = os.clock()
					while os.clock() - t0 < life - 0.5 and m.Parent do
						local r0 = m:FindFirstChild("HumanoidRootPart") :: BasePart?
						if r0 and r0.AssemblyLinearVelocity.Magnitude > 8 then
							afterimage(m, nil, 0.35, SL_K)
						end
						task.wait(0.18)
					end
				end)
			end
			local me = Players.LocalPlayer
			if me and me.Character == m and life > 5 then
				local cc = Instance.new("ColorCorrectionEffect")
				cc.Name = "KwonSlayForm"
				cc.Parent = Lighting
				tween(cc, 0.6, { Saturation = -0.85, Contrast = 0.12 })
				task.delay(life - 0.6, function()
					tween(cc, 0.6, { Saturation = 0, Contrast = 0 })
					Debris:AddItem(cc, 0.65)
				end)
			end
		end
		seam(g + V(0, 0.5, 0), g + V(0, 60, 0), 3, 0.7)
		shatterGround(g, (d.radius or 20), 1.2)
		erase(g + V(0, 5, 0), (d.radius or 20), 0.8)
		ash(g + V(0, 2, 0), 24, 0.5, 1)
		bloom(1, 0.5)
		pcall(Fx.sound, "heavy", 0.8, 0.4, g)
		shake(1.2)
	end
	VFX.slayMark = function(d)
		local at = d.at :: Vector3
		-- 상대 가슴께에 흰 십자 표식이 새겨진다
		local c = at + V(0, 2, 0)
		local cam = workspace.CurrentCamera
		local right = cam and cam.CFrame.RightVector or V(1, 0, 0)
		seam(c - right * 2.5 + V(0, 2.5, 0), c + right * 2.5 - V(0, 2.5, 0), 0.8, 0.5)
		seam(c + right * 2.5 + V(0, 2.5, 0), c - right * 2.5 - V(0, 2.5, 0), 0.8, 0.5)
		afterimage(d.m, nil, 0.3, SL_K)
	end
	VFX.slayMarkBurst = function(d)
		local at = (d.at :: Vector3) + V(0, 2, 0)
		erase(at, (d.radius or 8) * 1.3, 0.5)
		seam(at + V(0, 8, 0), at - V(0, 4, 0), 1.8, 0.3)
		ash(at, 10, 0.4, 0.5)
		pcall(Fx.sound, "slash", 0.8, 0.8, at)
		shake(0.5)
	end
	VFX.slayFlash = function(d)
		local from = (d.from :: Vector3) + V(0, 2.4, 0)
		local dir = lookOf(d)
		afterimage(d.m, nil, 0.35, SL_K)
		seam(from, from + dir * (d.length or 24), d.big and 3 or 2, 0.5)
		pcall(Fx.sound, "slash", 1, 1.1, from)
		shake(d.big and 0.6 or 0.35)
	end
	VFX.slaySkySplit = function(d)
		local from = d.from :: Vector3
		local dir = lookOf(d)
		local len = d.length or 40
		-- 앞쪽 하늘부터 땅까지 세로로 갈라진 벽: 안은 검고 가장자리는 희다
		local mid = ground(from + dir * (len / 2))
		local h = 70
		local cf = CFrame.lookAt(mid + V(0, h / 2, 0), mid + V(0, h / 2, 0) + dir)
		local voidP = piece(V(0.2, h, len), cf, SL_K, 0)
		voidP.Material = Enum.Material.SmoothPlastic
		local e1 = piece(V(0.4, h, len), cf, SL_W, 0)
		tween(voidP, 0.25, { Size = V(6, h, len) }, Enum.EasingStyle.Quint)
		tween(e1, 0.25, { Size = V(7, h, len), Transparency = 0.6 }, Enum.EasingStyle.Quint)
		Debris:AddItem(voidP, 1.4)
		Debris:AddItem(e1, 1.4)
		task.delay(d.life or 1, function()
			tween(voidP, 0.12, { Size = V(0.05, h, len) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			fadeOut(e1, 0.15)
			task.delay(0.12, function()
				fadeOut(voidP, 0.1)
			end)
		end)
		bloom(0.8, 0.5)
		pcall(Fx.sound, "slash", 1, 0.5, mid)
		shake(0.8)
	end
	VFX.slaySkyClose = function(d)
		local from = d.from :: Vector3
		local dir = lookOf(d)
		local len = d.length or 40
		local mid = ground(from + dir * (len / 2))
		seam(mid + V(0, 70, 0) + dir * 0, mid, 3, 0.4)
		seam(from + dir * 2 + V(0, 0.5, 0), from + dir * len + V(0, 0.5, 0), 3, 0.6)
		local rt = V(-dir.Z, 0, dir.X)
		for k = 0, 2 do
			shatter(mid + V(0, 10 + k * 18, 0) + dir * ((k - 1) * len * 0.3), rt, 9, 0.9)
		end
		shatterGround(mid, 20, 1)
		Fx.ring(mid + V(0, 0.5, 0), SL_W, 4, 50, 0.5)
		Fx.debris(mid, 16, 30)
		pcall(Fx.sound, "heavy", 1, 0.4, mid)
		shake(1.6)
	end
	-- 신살: 둘레의 빛이 꺼지고 (검은 돔) 흰 금만 남는다
	local darkOf: { [any]: BasePart } = {}
	VFX.slayDark = function(d)
		local g = ground(d.at)
		local r = d.radius or 50
		local life = d.life or 3
		if camNear(g, 180) then
			domainTitle("神殺", "신살", 2)
		end
		local dome = piece(V(1, 1, 1), CF(g), SL_K, 1, Enum.PartType.Ball)
		dome.Material = Enum.Material.SmoothPlastic
		tween(dome, 0.5, { Size = V(r * 2, r * 1.2, r * 2), Transparency = 0.25 }, Enum.EasingStyle.Quint)
		Debris:AddItem(dome, life + 0.6)
		if d.m then
			darkOf[d.m] = dome
		end
		task.delay(life, function()
			fadeOut(dome, 0.4)
		end)
		bloom(0.6, 0.5)
		shake(0.8)
	end
	VFX.slayCutOne = function(d)
		local at = (d.at :: Vector3) + V(0, 2, 0)
		local a = math.random() * math.pi
		local dir = V(math.cos(a), (math.random() - 0.5) * 1.2, math.sin(a))
		dir = dir.Unit
		seam(at - dir * 14, at + dir * 14, 2, 0.5)
		ash(at, 8, 0.4, 0.5)
		pcall(Fx.sound, "slash", 0.9, 0.9, at)
		shake(0.5)
	end
	VFX.slayEnd = function(d)
		local g = ground(d.at)
		local r = d.radius or 50
		local dome = d.m and darkOf[d.m]
		if d.m then
			darkOf[d.m] = nil
		end
		if dome then
			-- 검은 돔이 유리처럼 한꺼번에 깨진다
			tween(dome, 0.15, { Transparency = 1 })
			for i = 1, 5 do
				local a = i / 5 * math.pi * 2
				local out = V(math.cos(a), 0.6, math.sin(a)).Unit
				shatter(g + out * r * 0.8, out, 12, 1.2)
			end
		end
		shatterGround(g, r * 0.8, 1.5)
		bloom(2.2, 0.9)
		flashL(g + V(0, 6, 0), SL_W, r * 3, 10, 0.5)
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			local dir = V(math.cos(a), 0, math.sin(a))
			seam(g + V(0, 0.5, 0), g + dir * r + V(0, math.random() * 20, 0), 2.4, 0.8)
		end
		for k = 1, 3 do
			task.delay(k * 0.08, function()
				Fx.ring(g + V(0, 0.5 + k, 0), k == 2 and SL_R or SL_W, 5, r * (1.4 + k * 0.4), 0.7)
			end)
		end
		Fx.debris(g, 24, 40)
		pcall(Fx.sound, "heavy", 1, 0.3, g)
		shake(2.2)
	end
	--------------------------------------------------------------------
	-- 3.102.6판 멸신권 기술 새로: 손에 잡히는 것들로 (거신권처럼)
	--   부서진 신의 고리 (대리석 판 · 바랜 금 테 · 가시 빛살, 군데군데 이가 빠진) · 얼굴 없는 대리석 신상 (베이면 벤 자리를 따라 미끄러져 갈라진다)
	--   뼈빛 초승달 칼날 · 하늘 틈에서 떨어지는 신전 조각
	--------------------------------------------------------------------
	;(function()
		local MARBLE = { Color3.fromRGB(236, 232, 224), Color3.fromRGB(222, 216, 206), Color3.fromRGB(242, 238, 232), Color3.fromRGB(208, 202, 192) }
		local GOLD = Color3.fromRGB(196, 168, 112)
		local function mc(): Color3
			return MARBLE[math.random(#MARBLE)]
		end
		local function newG(): any
			return { parts = {}, offs = {}, cf = CF() }
		end
		local function addP(gr: any, p: BasePart, off: CFrame)
			table.insert(gr.parts, p)
			table.insert(gr.offs, off)
			p.CFrame = gr.cf * off
		end
		local function blk(gr: any, size: Vector3, off: CFrame, color: Color3?, mat: Enum.Material?): BasePart
			local p = piece(size, CF(), color or mc(), 0)
			stone(p, mat or Enum.Material.Marble)
			addP(gr, p, off)
			return p
		end
		local function ball(gr: any, size: Vector3, off: CFrame, color: Color3?, mat: Enum.Material?): BasePart
			local p = piece(size, CF(), color or mc(), 0, Enum.PartType.Ball)
			stone(p, mat or Enum.Material.Marble)
			addP(gr, p, off)
			return p
		end
		local function glow(gr: any, size: Vector3, off: CFrame, color: Color3, alpha: number): BasePart
			local p = piece(size, CF(), color, alpha)
			if p.Material == Enum.Material.ForceField then
				p.Material = Enum.Material.Neon
			end
			local e = p:FindFirstChild("EnergyDust")
			if e then
				e:Destroy()
			end
			addP(gr, p, off)
			return p
		end
		local function setG(gr: any, cf: CFrame)
			gr.cf = cf
			for i, p in ipairs(gr.parts) do
				p.CFrame = cf * gr.offs[i]
			end
		end
		local function alive(gr: any): boolean
			return gr.parts[1] ~= nil and gr.parts[1].Parent ~= nil
		end
		local function moveG(gr: any, to: CFrame, time: number, ease: (number) -> number, done: (() -> ())?)
			local from = gr.cf
			local t0 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not alive(gr) or gr.frozen then
					conn:Disconnect()
					return
				end
				local k = math.min(1, (os.clock() - t0) / time)
				setG(gr, from:Lerp(to, ease(k)))
				if k >= 1 then
					conn:Disconnect()
					if done then
						done()
					end
				end
			end)
		end
		local function eOut(k: number): number
			return 1 - (1 - k) ^ 3
		end
		local function eIn(k: number): number
			return k * k * k
		end
		local function expire(gr: any, t: number)
			t = t * SL_T
			for _, p in ipairs(gr.parts) do
				Debris:AddItem(p, t)
			end
		end
		-- 산산이: 조각마다 바깥으로 튀며 돌아 떨어지고 사라진다
		local function burst(gr: any, power: number, life: number)
			life = life * SL_T
			gr.frozen = true
			local c = gr.cf.Position
			for _, p in ipairs(gr.parts) do
				if p.Parent then
					local out = p.Position - c
					out = out.Magnitude > 0.1 and out.Unit or V(0, 1, 0)
					local fly = out * power * (0.5 + math.random() * 0.8) - V(0, power * (0.6 + math.random() * 0.8), 0)
					tween(p, life, { CFrame = (p.CFrame * CFrame.Angles(math.random() * 4, math.random() * 4, 0)) + fly, Transparency = 1 }, Enum.EasingStyle.Quad)
					Debris:AddItem(p, life + 0.05)
				end
			end
		end
		-- 무너짐: 조각이 차례로 미끄러져 가라앉는다
		local function collapse(gr: any, life: number)
			life = life * SL_T
			gr.frozen = true
			local c = gr.cf.Position
			for _, p in ipairs(gr.parts) do
				if p.Parent then
					local h = math.max(0, p.Position.Y - c.Y)
					task.delay(math.random() * 0.25 + (1 - math.min(1, h / 80)) * 0.15, function()
						if p.Parent then
							local out = p.Position - c
							out = V(out.X, 0, out.Z)
							out = out.Magnitude > 0.1 and out.Unit or V(0, 0, 0)
							tween(p, life, { CFrame = (p.CFrame * CFrame.Angles(math.random() * 1.5, math.random() * 1.5, 0)) + out * (2 + math.random() * 5) - V(0, h * 0.7 + 6, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
							Debris:AddItem(p, life + 0.05)
						end
					end)
				end
			end
		end
		-- 벤다: 평면 (origin, n) 한쪽의 조각이 벤 결을 따라 미끄러진다. 벤 자리에 흰 금 · 붉은 실
		local function slice(gr: any, origin: Vector3, n: Vector3, along: Vector3, dist: number, span: number)
			gr.frozen = true
			for _, p in ipairs(gr.parts) do
				if p.Parent and (p.Position - origin):Dot(n) > 0 then
					tween(p, 0.4, { CFrame = p.CFrame + along * dist + n * dist * 0.25 }, Enum.EasingStyle.Quint)
				end
			end
			for _, q in ipairs(gr.reds or {}) do
				if q.Parent then
					tween(q, 0.15, { Transparency = 0 })
				end
			end
			local t = n:Cross(along)
			t = t.Magnitude > 0.01 and t.Unit or V(1, 0, 0)
			seam(origin - t * span, origin + t * span, 2.6, 0.5)
			erase(origin, span * 0.5, 0.7)
			bloom(0.7, 0.35)
			pcall(Fx.sound, "slash", 1, 0.55, origin)
			shake(0.7)
		end

		------------------------------------------------------------------
		-- 신의 고리: XY 판 위 (Z 를 본다). 대리석 판 고리 · 안쪽 바랜 금 테 · 바깥 가시 빛살 · 이 빠진 곳 둘
		------------------------------------------------------------------
		local function haloG(R: number, t: number): any
			R = R * SL_S
			local gr = newG()
			local n = math.clamp(math.floor(R * 4), 14, 44)
			local gap1, gap2 = math.random(n), math.random(n)
			for k = 1, n do
				if k ~= gap1 and k ~= gap1 % n + 1 and k ~= gap2 then
					local a = k / n * math.pi * 2
					local pos = V(math.cos(a) * R, math.sin(a) * R, 0)
					blk(gr, V(2 * math.pi * R / n * 0.9, t * 1.7, t), CF(pos) * CFrame.Angles(0, 0, a + math.pi / 2) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.08))
				end
			end
			local ni = math.max(10, math.floor(n * 0.8))
			for k = 1, ni do
				local a = k / ni * math.pi * 2
				local pos = V(math.cos(a) * R * 0.8, math.sin(a) * R * 0.8, 0)
				blk(gr, V(2 * math.pi * R * 0.8 / ni * 0.95, t * 0.5, t * 0.6), CF(pos) * CFrame.Angles(0, 0, a + math.pi / 2), GOLD, Enum.Material.Foil)
			end
			for k = 1, 12 do
				local a = k / 12 * math.pi * 2 + math.pi / 12
				local L = R * ((k % 2 == 0) and 0.5 or 0.3)
				local pos = V(math.cos(a), math.sin(a), 0) * (R * 1.06 + L / 2)
				blk(gr, V(t * 0.5, L, t * 0.45), CF(pos) * CFrame.Angles(0, 0, a - math.pi / 2), (k % 2 == 0) and mc() or GOLD, (k % 2 == 0) and Enum.Material.Marble or Enum.Material.Foil)
			end
			gr.reds = {}
			for _ = 1, 3 do
				local a = math.random() * math.pi * 2
				local q = glow(gr, V(t * 0.25, t * 1.8, t * 1.05), CF(math.cos(a) * R, math.sin(a) * R, 0) * CFrame.Angles(0, 0, a), SL_R, 0)
				table.insert(gr.reds, q)
			end
			return gr
		end

		------------------------------------------------------------------
		-- 얼굴 없는 대리석 신상: 긴 옷 · 모은 두 손 · 고개 숙인 머리 · 머리 뒤 고리. 앞이 -Z
		------------------------------------------------------------------
		local function godG(s: number, bust: boolean): any
			s = s * SL_S
			local gr = newG()
			local y0 = bust and -18 * s or 0
			if not bust then
				for i = 0, 2 do
					blk(gr, V((13 - i * 1.6) * s, 6.4 * s, (8.5 - i * 1.2) * s), CF(0, (3.2 + i * 6) * s, 0) * CFrame.Angles(0, (math.random() - 0.5) * 0.08, 0))
				end
				for k = 1, 7 do
					local a = math.pi * (0.15 + k / 8 * 0.7)
					blk(gr, V(1.3 * s, 18 * s, 1.3 * s), CF(math.cos(a) * 5.8 * s, 9 * s, -math.sin(a) * 3.8 * s) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.06))
				end
			end
			blk(gr, V(9 * s, 10 * s, 6 * s), CF(0, y0 + 24 * s, 0))
			blk(gr, V(10 * s, 3 * s, 6.4 * s), CF(0, y0 + 19.5 * s, 0))
			blk(gr, V(13.5 * s, 3 * s, 6.6 * s), CF(0, y0 + 29.6 * s, 0))
			for sx = -1, 1, 2 do
				ball(gr, V(4.2 * s, 4 * s, 4.6 * s), CF(sx * 6.6 * s, y0 + 29.4 * s, 0))
				local sh = V(sx * 7 * s, y0 + 28 * s, 0)
				local el = V(sx * 6.4 * s, y0 + 21.5 * s, -1.2 * s)
				local hd = V(sx * 0.8 * s, y0 + 25.5 * s, -4.4 * s)
				blk(gr, V(2.8 * s, 2.8 * s, (sh - el).Magnitude + 1 * s), CFrame.lookAt((sh + el) / 2, el))
				blk(gr, V(2.5 * s, 2.5 * s, (el - hd).Magnitude + 0.8 * s), CFrame.lookAt((el + hd) / 2, hd))
				blk(gr, V(1.5 * s, 4 * s, 2.6 * s), CF(hd + V(-sx * 0.15 * s, 1 * s, -0.3 * s)) * CFrame.Angles(0.15, 0, sx * 0.12))
				-- 흘러내린 소매
				blk(gr, V(3.6 * s, 7 * s, 3.4 * s), CF(sx * 7.2 * s, y0 + 21 * s, 0.6 * s) * CFrame.Angles(0, 0, sx * 0.12))
			end
			blk(gr, V(2.6 * s, 2.6 * s, 2.6 * s), CF(0, y0 + 32 * s, 0))
			ball(gr, V(5.8 * s, 7 * s, 6 * s), CF(0, y0 + 35.6 * s, 0.5 * s) * CFrame.Angles(0.18, 0, 0), MARBLE[4])
			ball(gr, V(4.8 * s, 6 * s, 5 * s), CF(0, y0 + 35.4 * s, -0.4 * s) * CFrame.Angles(0.18, 0, 0), MARBLE[3])
			-- 머리 뒤의 고리
			local halo = haloG(6.2 * s, 0.7 * s)
			for i, p in ipairs(halo.parts) do
				addP(gr, p, CF(0, y0 + 36 * s, 3.8 * s) * halo.offs[i])
			end
			-- 몸의 붉은 금 (처음엔 안 보이고 베일 때 드러난다)
			gr.reds = {}
			for k = 1, 7 do
				local q = glow(gr, V(0.3 * s, (5 + math.random() * 6) * s, 0.3 * s), CF((math.random() - 0.5) * 7 * s, y0 + (16 + math.random() * 18) * s, -3.3 * s) * CFrame.Angles(0, 0, (math.random() - 0.5) * 1.6), SL_R, 1)
				table.insert(gr.reds, q)
			end
			for _, q in ipairs(halo.reds) do
				table.insert(gr.reds, q)
			end
			gr.H = (y0 + 42 * s)
			return gr
		end

		------------------------------------------------------------------
		-- 뼈빛 초승달 칼날: 가로로 쓸고 지나가며 흰 금을 남긴다
		------------------------------------------------------------------
		local function crescent(c: Vector3, look: Vector3, R: number, sweep: number, life: number, tilt: number?)
			R, life = R * SL_S, life * SL_T
			local n = 18
			local base = CFrame.lookAt(c, c + look) * CFrame.Angles(0, 0, tilt or 0)
			for k = 0, n - 1 do
				task.delay(k / n * sweep, function()
					local a = math.rad(-70 + k / (n - 1) * 140)
					local w = math.sin((k + 0.5) / n * math.pi)
					local pos = base * CF(math.sin(a) * R, 0, -math.cos(a) * R)
					local cf = CFrame.lookAt(pos.Position, base.Position) * CFrame.Angles(0, math.pi / 2, 0)
					local q = piece(V(2 * math.pi * R / 50 * 1.3, 0.3 + w * 1.4, 0.5 + w * 2.2), cf, SL_W, 0)
					stone(q, Enum.Material.Marble)
					local r = piece(V(2 * math.pi * R / 50 * 1.3, 0.2, 0.25), cf * CF(0, 0, 0.6 + w * 1.1), SL_R, 0)
					tween(q, life, { Transparency = 1, Size = V(q.Size.X, 0.05, q.Size.Z * 0.4) }, Enum.EasingStyle.Quad)
					tween(r, life * 1.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Debris:AddItem(q, life + 0.05)
					Debris:AddItem(r, life * 1.6 + 0.05)
				end)
			end
			pcall(Fx.sound, "slash", 1, 0.9, c)
		end
		local function marbleRain(at: Vector3, n: number, spread: number, h: number)
			for _ = 1, n do
				local gr = newG()
				local kind = math.random(3)
				if kind == 1 then
					local q = piece(V(3, 4, 4), CF(), mc(), 0, Enum.PartType.Cylinder)
					stone(q, Enum.Material.Marble)
					addP(gr, q, CF())
					blk(gr, V(0.4, 4.2, 0.4), CF(0, 0, -2))
				elseif kind == 2 then
					blk(gr, V(5, 1.6, 5))
					blk(gr, V(4, 1.2, 4), CF(0, 1.2, 0))
				else
					blk(gr, V(4, 0.6, 1.6), CF(), GOLD, Enum.Material.Foil)
					blk(gr, V(3, 0.7, 1.8), CF(2.4, 0, 0) * CFrame.Angles(0, 0, 0.3))
				end
				expire(gr, 2.6)
				local p = at + V((math.random() - 0.5) * spread, h + math.random() * 20, (math.random() - 0.5) * spread)
				local g = ground(V(p.X, at.Y, p.Z))
				setG(gr, CF(p) * CFrame.Angles(math.random() * 6, math.random() * 6, 0))
				local delay = math.random() * 0.5
				task.delay(delay, function()
					moveG(gr, CF(g + V(0, 1, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), 0.45 + math.random() * 0.2, eIn, function()
						ash(g + V(0, 1, 0), 4, 0.4, 0.5)
						burst(gr, 6, 0.6)
					end)
				end)
			end
		end

		-- E 단신참: 초승달 칼날로 앞 30칸을 가른다
		local seam0 = VFX.slaySeam
		VFX.slaySeam = function(d)
			seam0(d)
			local from = (d.from :: Vector3) + V(0, 2.4, 0)
			local look = lookOf(d)
			crescent(from + look * 6, look, 9, 0.1, 0.45, (math.random() - 0.5) * 0.5)
		end
		-- R 신단일섬: 지나는 길에 칼날 두 장
		local flash0 = VFX.slayFlash
		VFX.slayFlash = function(d)
			flash0(d)
			local from = (d.from :: Vector3) + V(0, 2.4, 0)
			local look = lookOf(d)
			local len = d.length or 24
			crescent(from + look * len * 0.5, look, len * 0.45, 0.12, 0.5, d.big and 0.5 or -0.5)
		end
		-- G 낙신: 띄운 상대 위로 부서진 고리가 내려앉고, 내리꽂힐 때 함께 땅에 박혀 깨진다
		local liftHalo: { [any]: any } = {}
		local lift0 = VFX.slayLift
		VFX.slayLift = function(d)
			lift0(d)
			local g = ground(d.at)
			local gr = haloG(5.5, 0.7)
			expire(gr, 3)
			local top = g + V(0, 22, 0)
			setG(gr, CF(top + V(0, 30, 0)) * CFrame.Angles(math.pi / 2, 0, 0))
			moveG(gr, CF(top) * CFrame.Angles(math.pi / 2, 0, 0), 0.4, eOut, function()
				local t0 = os.clock()
				local conn
				conn = RunService.RenderStepped:Connect(function()
					if not alive(gr) or gr.frozen or gr.dropping then
						conn:Disconnect()
						return
					end
					setG(gr, CF(top) * CFrame.Angles(math.pi / 2, 0, (os.clock() - t0) * 0.6))
				end)
			end)
			if d.m then
				liftHalo[d.m] = gr
			end
		end
		local drop0 = VFX.slayDrop
		VFX.slayDrop = function(d)
			drop0(d)
			local g = ground(d.at)
			local gr = d.m and liftHalo[d.m]
			if gr and alive(gr) then
				liftHalo[d.m] = nil
				gr.dropping = true
				moveG(gr, CF(g + V(0, 1, 0)) * CFrame.Angles(math.pi / 2, 0, 0.4), 0.08, eIn, function()
					burst(gr, 14, 0.8)
				end)
			end
		end
		-- X 멸신: 얼굴 없는 신상이 땅에서 솟고, 세 번 베여 미끄러져 갈라지고, 마지막에 무너진다
		local gods: { [any]: any } = {}
		VFX.slayHalo = function(d)
			local g = ground(d.at)
			local life = d.life or 3
			if camNear(g, 170) then
				domainTitle("滅神", "멸신 · 신을 끊는다", 2)
			end
			local look = lookOf(d)
			local base = ground(g + look * 34)
			local gr = godG(1.5, false)
			expire(gr, life + 3)
			local face = CFrame.lookAt(base, base - look)
			setG(gr, face - V(0, gr.H + 4, 0))
			moveG(gr, face, 0.8, eOut)
			gr.center = base + V(0, gr.H * 0.5, 0)
			gr.look = look
			gr.waves = 0
			if d.m then
				gods[d.m] = gr
			end
			shatterGround(base, 26, 1.4)
			ash(base + V(0, 2, 0), 30, 0.6, 1.4)
			pcall(Fx.sound, "heavy", 1, 0.25, base)
			shake(1)
		end
		local shard0 = VFX.slayShard
		VFX.slayShard = function(d)
			shard0(d)
			local gr = d.m and gods[d.m]
			if gr and alive(gr) and os.clock() - (gr.lastCut or 0) > 0.35 then
				gr.lastCut = os.clock()
				gr.waves += 1
				local w = gr.waves
				local look = gr.look :: Vector3
				local side = V(-look.Z, 0, look.X)
				local h = gr.H * (0.75 - w * 0.17)
				local origin = (gr.center :: Vector3) - V(0, gr.H * 0.5, 0) + V(0, h, 0)
				local tilt = (w % 2 == 0) and 0.45 or -0.45
				local n = (V(0, 1, 0) * math.cos(tilt) + side * math.sin(tilt)).Unit
				local along = n:Cross(look).Unit * ((w % 2 == 0) and 1 or -1)
				slice(gr, origin, n, along, 2.2 + w * 0.6, 18)
			end
		end
		local void0 = VFX.slayVoid
		VFX.slayVoid = function(d)
			void0(d)
			local gr = d.m and gods[d.m]
			if gr and alive(gr) then
				gods[d.m] = nil
				collapse(gr, 1.2)
				ash((gr.center :: Vector3), 40, 0.8, 1.5)
				pcall(Fx.breakSound, "rock", 1.2, 0.6, gr.center)
			end
		end
		-- 무신: 상대 머리 위에 작은 부서진 고리가 돈다. 지울 때 고리가 끊겨 흩어진다
		local marks: { any } = {}
		local mark0 = VFX.slayMark
		VFX.slayMark = function(d)
			mark0(d)
			local at = d.at :: Vector3
			local gr = haloG(2.4, 0.32)
			expire(gr, 2)
			local top = at + V(0, 6.5, 0)
			setG(gr, CF(top + V(0, 3, 0)) * CFrame.Angles(math.pi / 2, 0, 0))
			local t0 = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				if not alive(gr) or gr.frozen then
					conn:Disconnect()
					return
				end
				local k = math.min(1, (os.clock() - t0) / 0.25)
				setG(gr, CF(top + V(0, 3 * (1 - eOut(k)), 0)) * CFrame.Angles(math.pi / 2 + 0.25, 0, (os.clock() - t0) * 2))
			end)
			table.insert(marks, { gr = gr, at = at, t = os.clock() })
		end
		local burst0 = VFX.slayMarkBurst
		VFX.slayMarkBurst = function(d)
			burst0(d)
			local at = d.at :: Vector3
			for i, mk in ipairs(marks) do
				if os.clock() - mk.t < 2 and V(mk.at.X - at.X, 0, mk.at.Z - at.Z).Magnitude < 14 and alive(mk.gr) then
					table.remove(marks, i)
					burst(mk.gr, 8, 0.6)
					break
				end
			end
			for i = #marks, 1, -1 do
				if os.clock() - marks[i].t > 2 then
					table.remove(marks, i)
				end
			end
		end
		-- 천개 가르기: 갈라진 하늘 틈에서 신전의 조각 (기둥 마디 · 머리돌 · 금 장식) 이 쏟아진다
		local split0 = VFX.slaySkySplit
		VFX.slaySkySplit = function(d)
			split0(d)
			local from = d.from :: Vector3
			local look = lookOf(d)
			local mid = ground(from + look * ((d.length or 40) / 2))
			marbleRain(mid, 10, 16, 50)
		end
		local close0 = VFX.slaySkyClose
		VFX.slaySkyClose = function(d)
			close0(d)
			local from = d.from :: Vector3
			local look = lookOf(d)
			local mid = ground(from + look * ((d.length or 40) / 2))
			marbleRain(mid, 8, 30, 30)
		end
		-- 신살: 어둠 속에서 하늘에 닿는 신의 상반신이 내려다보고, 세 번 베여 갈라지고, 끝에 산산이 부서진다
		local busts: { [any]: any } = {}
		local dark0 = VFX.slayDark
		VFX.slayDark = function(d)
			dark0(d)
			local g = ground(d.at)
			local look = lookOf(d)
			local base = g + look * 46 + V(0, 6, 0)
			local gr = godG(2.4, true)
			expire(gr, (d.life or 3) + 3)
			local face = CFrame.lookAt(base, base - look) * CFrame.Angles(-0.25, 0, 0)
			setG(gr, face + V(0, 120, 0))
			moveG(gr, face, 1, eOut)
			gr.center = base + V(0, gr.H * 0.5, 0)
			gr.look = look
			gr.waves = 0
			if d.m then
				busts[d.m] = gr
			end
		end
		local cut0 = VFX.slayCutOne
		VFX.slayCutOne = function(d)
			cut0(d)
			local gr = d.m and busts[d.m]
			if gr and alive(gr) and os.clock() - (gr.lastCut or 0) > 0.35 then
				gr.lastCut = os.clock()
				gr.waves += 1
				local w = gr.waves
				local look = gr.look :: Vector3
				local side = V(-look.Z, 0, look.X)
				local tilt = ({ 0.9, -0.7, 0.1 })[math.min(3, w)]
				local n = (V(0, 1, 0) * math.cos(tilt) + side * math.sin(tilt)).Unit
				local along = n:Cross(look).Unit * ((w % 2 == 0) and 1 or -1)
				slice(gr, (gr.center :: Vector3) + V(0, (2 - w) * 6, 0), n, along, 3 + w, 40)
			end
		end
		local end0 = VFX.slayEnd
		VFX.slayEnd = function(d)
			end0(d)
			local gr = d.m and busts[d.m]
			if gr and alive(gr) then
				busts[d.m] = nil
				burst(gr, 40, 1.6)
				marbleRain(ground(d.at), 12, 60, 40)
			end
		end

		------------------------------------------------------------------
		-- 멸신화 동안: 머리 뒤에 검게 그을린 부서진 고리가 떠서 천천히 돈다 (붉은 금이 숨쉬듯 밝아졌다 어두워진다)
		------------------------------------------------------------------
		local worn: { [Model]: any } = {}
		RunService.Heartbeat:Connect(function()
			for _, pl in ipairs(Players:GetPlayers()) do
				local m = pl.Character
				if m then
					local on = m:GetAttribute("SlayForm") == true
					if on and not worn[m] then
						local gr = haloG(2.3 / SL_S, 0.3)
						for _, p in ipairs(gr.parts) do
							if p.Material ~= Enum.Material.Neon then
								p.Color = p.Color:Lerp(Color3.fromRGB(20, 18, 22), 0.82)
							end
						end
						gr.t0 = os.clock()
						worn[m] = gr
					elseif not on and worn[m] then
						burst(worn[m], 6, 0.6)
						worn[m] = nil
					end
				end
			end
			for m, gr in pairs(worn) do
				local head = m.Parent and m:FindFirstChild("Head") :: BasePart?
				if not head or not alive(gr) then
					if alive(gr) then
						burst(gr, 6, 0.5)
					end
					worn[m] = nil
				else
					local t = os.clock() - gr.t0
					setG(gr, head.CFrame * CF(0, 0.6 * head.Size.Y, 1.3 * head.Size.Z) * CFrame.Angles(0, 0, t * 0.5))
					local pulse = 0.5 + 0.5 * math.sin(t * 3)
					for _, q in ipairs(gr.reds) do
						q.Transparency = 0.6 - pulse * 0.6
					end
				end
			end
		end)
	end)()
	-- 3.101.3판 무게: 큰 한 방마다 공통으로 덧그리는 층
	--   한순간 세상이 멎는다 (대비가 확 올랐다 풀린다) · 흰 빛 · 바닥에 퍼지는 붉은 실 고리 · 검은 연기 기둥 · 흰 재
	local function heavy(g: Vector3, r: number)
		r = r * SL_S
		if camNear(g, 90) then
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Contrast = 0.6
			cc.Saturation = -0.6
			cc.Brightness = 0.08
			cc.Parent = Lighting
			tween(cc, 0.35, { Contrast = 0, Saturation = 0, Brightness = 0 })
			Debris:AddItem(cc, 0.4)
		end
		local glow = piece(V(0.1, 0.1, 0.1), CF(g + V(0, 3, 0)), WHITE, 1)
		local L = Instance.new("PointLight")
		L.Color = SL_W
		L.Range = math.min(60, r * 2.2)
		L.Brightness = 6
		L.Parent = glow
		tween(L, 0.6, { Brightness = 0 })
		Debris:AddItem(glow, 0.7)
		local ring = piece(V(0.2, 1, 1), CF(g + V(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), SL_R, 0.1, Enum.PartType.Cylinder)
		local inner = piece(V(0.25, 0.9, 0.9), CF(g + V(0, 0.26, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(12, 10, 14), 0, Enum.PartType.Cylinder)
		inner.Material = Enum.Material.SmoothPlastic
		tween(ring, 0.5, { Size = V(0.2, r * 2.4, r * 2.4), Transparency = 1 }, Enum.EasingStyle.Quint)
		tween(inner, 0.5, { Size = V(0.25, r * 2.34, r * 2.34), Transparency = 1 }, Enum.EasingStyle.Quint)
		Debris:AddItem(ring, 0.55)
		Debris:AddItem(inner, 0.55)
		gEmit(g + V(0, 2, 0), TEX_SMOKE, Color3.fromRGB(26, 24, 28), Color3.fromRGB(6, 6, 8), math.clamp(math.floor(r * 0.8), 6, 30), r * 0.25, 4, 2.4, 0, V(0, 6, 0))
		gEmit(g + V(0, 2, 0), TEX_SPARK, SL_W, SL_R, math.clamp(math.floor(r), 8, 36), 0.35, 10, 2.6, 0.7, V(0, 1.5, 0))
	end
	local HEAVY = {
		slaySeamClose = { 0.12, 8, "front" }, slayErase = { 0, 1 }, slayDrop = { 0.08, 1 }, slayVoid = { 0, 0.8 },
		slayMarkBurst = { 0, 1 }, slaySkyClose = { 0, 24 }, slayEnd = { 0, 0.8 }, slayRise = { 0, 1 },
	}
	for name, cfg in pairs(HEAVY) do
		local f0 = VFX[name]
		if f0 then
			VFX[name] = function(d, a, b, c)
				f0(d, a, b, c)
				local at = d.at :: Vector3
				local r
				if cfg[3] == "front" then
					-- 금이 닫힌 끝자리
					at = (d.from :: Vector3) + lookOf(d) * (d.length or 30)
					r = cfg[2]
				elseif cfg[2] > 2 then
					r = cfg[2]
				else
					r = (d.radius or 12) * cfg[2]
				end
				local g = ground(at)
				task.delay(cfg[1], function()
					heavy(g, r)
				end)
			end
		end
	end
	-- 3.101.4판 영화 같은 순간: 큰 기술에 띠 · 시야 펀치 · 색 빠진 하늘. 신살은 하늘을 가로지르는 거대한 금이 갈라진다
	local function skyRift(g: Vector3, life: number)
		life = life * SL_T
		local cam = workspace.CurrentCamera
		local right = cam and V(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z) or V(1, 0, 0)
		right = right.Magnitude > 0.01 and right.Unit or V(1, 0, 0)
		local pts = {}
		for i = 0, 6 do
			local u = i / 6 - 0.5
			table.insert(pts, g + right * u * 320 + V(0, 90 + (math.random() - 0.5) * 30, 0))
		end
		for i = 1, #pts - 1 do
			task.delay(i * 0.04, function()
				seam(pts[i], pts[i + 1], 7, life)
				local mid = (pts[i] + pts[i + 1]) / 2
				local up = V(0, 1, 0)
				local tdir = (pts[i + 1] - pts[i]).Unit
				for _ = 1, 2 do
					local s = math.random() < 0.5 and 1 or -1
					local tip = mid + tdir * (math.random() - 0.5) * 30 + up * s * (12 + math.random() * 20)
					seam(mid, tip, 2.5, life * 0.8)
				end
			end)
		end
	end
	local CIN = {
		slayHalo = function(d, g) CINE.bars(g, 3.1); CINE.sky(g, 3.2, Color3.fromRGB(220, 226, 240), -0.85) end,
		slayVoid = function(d, g) CINE.fov(g, 14, 0.6) end,
		slayDrop = function(d, g) task.delay(0.08, function() CINE.fov(g, 9, 0.45) end) end,
		slayLift = function(d, g) CINE.bars(g, 1.4) end,
		slaySkySplit = function(d, g) CINE.bars(g, 1.6); CINE.fov(g, 6, 0.4) end,
		slaySkyClose = function(d, g) CINE.fov(g, 12, 0.5) end,
		slayEnd = function(d, g) CINE.fov(g, 16, 0.7) end,
		slayRise = function(d, g) CINE.bars(g, 1.4); CINE.fov(g, 10, 0.6) end,
		slayDark = function(d, g)
			CINE.bars(g, 3.4)
			CINE.sky(g, 3.4, Color3.fromRGB(230, 230, 235), -1)
			if camNear(g, 200) then
				task.delay(0.3, function()
					skyRift(g, 2.6)
				end)
			end
		end,
	}
	for name, add in pairs(CIN) do
		local f0 = VFX[name]
		if f0 then
			VFX[name] = function(d, a, b, c)
				f0(d, a, b, c)
				pcall(add, d, ground(d.at))
			end
		end
	end
end)()
-- 맞힐 때: 별가루 / 금모래
-- 북두개천 (초 칠성보권 X): 북두낙성의 하늘을 더 크고 길게, 둘레에 잔별 고리를 하나 더
VFX.dipperHeaven = function(d)
	VFX.dipperSky(d, STAR, STAR2, {})
	local g = ground(d.at)
	local r = d.radius or 36
	gSwirl(function()
		return g + V(0, 40, 0)
	end, 20, r * 1.3, 12, d.life or 3.1, STAR2, STAR, { width = 0.25, trail = 0.9, speed = 0.2 })
	bloom(0.7, 0.6)
	shake(0.6)
end
-- 일곱 별이 하늘에서 한 줄로 서고, 그 줄이 그대로 빛기둥이 되어 내리꽂힌다
VFX.starBeam = function(d)
	local g = ground(d.at)
	local r = d.radius or 36
	local top = g + V(0, 70, 0)
	for i = 1, 7 do
		local p = top - V(0, (i - 1) * 9, 0)
		task.delay(i * 0.04, function()
			star(p, 3.2, 0.6)
		end)
	end
	task.delay(0.32, function()
		local beam = epiece(V(70, 2, 2), CF(g + V(0, 35, 0)) * CFrame.Angles(0, 0, math.rad(90)), WHITE, 0, Enum.PartType.Cylinder)
		tween(beam, 0.1, { Size = V(70, 14, 14) })
		local glow = epiece(V(70, 22, 22), CF(g + V(0, 35, 0)) * CFrame.Angles(0, 0, math.rad(90)), STAR2, 0.6, Enum.PartType.Cylinder)
		task.delay(0.12, function()
			fadeOut(beam, 0.5, V(70, 1, 1))
			fadeOut(glow, 0.6, V(70, 30, 30))
		end)
		bloom(2, 0.8)
		flashL(g + V(0, 6, 0), STAR2, r * 3, 8, 0.4)
		Fx.ring(g + V(0, 0.4, 0), STAR2, 6, r * 2.6, 0.7)
		Fx.ring(g + V(0, 0.4, 0), STAR, 4, r * 1.8, 0.8)
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2
			star(g + V(math.cos(a) * r * 0.7, 2, math.sin(a) * r * 0.7), 2.2, 0.6)
		end
		gEmit(g + V(0, 4, 0), TEX_SPARK, STAR2, STAR, 80, 1.2, 34, 1.1)
		Fx.debris(g, 16, 34)
		pcall(Fx.sound, "shatter", 1, 0.9, g)
		shake(2)
	end)
end
local function attendHit(styleId: string, pos: Vector3, big: boolean)
	if string.sub(styleId, 1, 9) == "chilseong" then
		local c1, c2 = starPal({ style = styleId })
		if big then
			star(pos + V(0, 1, 0), 1.2, 0.35, c2)
		end
		gEmit(pos, TEX_SPARK, c2, c1, big and 10 or 4, 0.35, 8, 0.35)
	else
		local c1, c2 = timePal({ style = styleId })
		sand(pos, big and 12 or 5, big and 8 or 5, 0.5, c1, c2)
		gEmit(pos, TEX_SPARK, c2, c1, big and 8 or 3, 0.35, 7, 0.3)
	end
end
ForgeFx.attendHit = attendHit

ForgeFx.idleAura = idleAura
-- 3.102.8판: 다른 연출 파일 (ChainFx) 이 같은 연출 표와 도구를 쓴다
ForgeFx.kit = {
	VFX = VFX, folder = folder, piece = piece, stone = stone, tween = tween, fadeOut = fadeOut, ground = ground, shake = shake,
	gEmit = gEmit, bloom = bloom, flashL = flashL, afterimage = afterimage, rootOf = rootOf, lookOf = lookOf, camNear = camNear,
	TEX_SPARK = TEX_SPARK, TEX_SMOKE = TEX_SMOKE, TEX_FIRE = TEX_FIRE, domainTitle = domainTitle,
}

function ForgeFx.handles(data: any): boolean
	return data.kind == "forgeStart" or data.kind == "forgeStep" or (data.kind == "pulse" and OWN_PULSE[data.fx or ""] == true)
end

function ForgeFx.run(data: any)
	if data.kind == "pulse" then
		local fn = VFX[data.fx or ""]
		if fn and typeof(data.at) == "Vector3" then
			pcall(fn, data, WHITE, WHITE, {})
		end
		return
	end
	if data.kind == "forgeStart" and data.style == "hondon" and (data.mid == "hdG" or data.mid == "hdX") and typeof(data.m) == "Instance" then
		local r0 = data.m:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if r0 and r0:IsA("BasePart") and cam and (cam.CFrame.Position - r0.Position).Magnitude < 120 then
			inkScreen(math.min(data.dur or 2, 3.4))
			shake(0.6)
		end
		if r0 and r0:IsA("BasePart") and data.mid == "hdX" then
			calligraphy(r0.Position + V(0, 55, 0), "混沌", 3.2)
			-- 3.99.52판: 화면 가운데 이름, 등 뒤 하늘에 붓으로 긋는 커다란 원 (끝이 닿지 않는 일원상)
			if cam and (cam.CFrame.Position - r0.Position).Magnitude < 160 then
				domainTitle("천지미분", "하늘과 땅이 나뉘기 전", 2.2)
			end
			local look = r0.CFrame.LookVector
			local flatL = V(look.X, 0, look.Z)
			flatL = flatL.Magnitude > 0.01 and flatL.Unit or V(0, 0, -1)
			local right = V(-flatL.Z, 0, flatL.X)
			local c0 = r0.Position - flatL * 40 + V(0, 52, 0)
			local R0, N = 38, 30
			for i = 0, N - 3 do
				task.delay(i * 0.025, function()
					local a1, a2 = i / N * math.pi * 2 + 1.9, (i + 1) / N * math.pi * 2 + 1.9
					local p1 = c0 + right * math.cos(a1) * R0 + V(0, math.sin(a1) * R0, 0)
					local p2 = c0 + right * math.cos(a2) * R0 + V(0, math.sin(a2) * R0, 0)
					inkStroke(p1, p2, 0.08, 5 - i / N * 3, 0.5, i % 7 == 0)
				end)
			end
			pcall(Fx.sound, "splash", 1, 0.35, r0.Position)
		end
	end
	if data.kind == "forgeStart" then
		local st = Config.STYLE_BY_ID[data.style or ""]
		if st and typeof(data.m) == "Instance" and data.m:IsA("Model") then
			pcall(Fx.skillAura, data.m, st.color, st.color2, math.min(data.dur or 1, 3), (data.dur or 0) > 1.5)
		end
		return
	end
	local fn = VFX[data.vfx or ""]
	if not fn or typeof(data.at) ~= "Vector3" then
		return
	end
	local c, c2, pal = colorsOf(data)
	local ok, err = pcall(fn, data, c, c2, pal)
	if not ok then
		warn("[권왕] 제작소 권법 연출 오류:", data.vfx, err)
	end
end

return ForgeFx
