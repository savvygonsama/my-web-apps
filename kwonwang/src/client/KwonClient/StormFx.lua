-- 권왕 3.102.8판 ⚡ 극 천뢰권 연출
--   빛은 벼락에만 쓴다 (갈래 치며 꺾이는 줄기 · 두 번 깜빡이고 사라진다 · 떨어진 자리는 그을린다)
--   먹구름과 천둥 북은 실물처럼 (구름: 무광의 짙은 덩어리 · 속에서 번쩍인다 / 북: 나무 몸통 · 가죽 · 금테 · 징)
--   ForgeFx 의 연출 표 (VFX) 에 이름을 더하므로 서버의 forgeSeq 가 그대로 부른다
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Fx = require(script.Parent:WaitForChild("Fx"))
local ForgeFx = require(script.Parent:WaitForChild("ForgeFx"))

local StormFx = {}

local K: any = (ForgeFx :: any).kit
local VFX: any = K.VFX
local piece, tween, fadeOut, ground, shake = K.piece, K.tween, K.fadeOut, K.ground, K.shake
local gEmit, bloom, afterimage, camNear = K.gEmit, K.bloom, K.afterimage, K.camNear
local TEX_SPARK, TEX_SMOKE = K.TEX_SPARK, K.TEX_SMOKE

local V = Vector3.new
local CF = CFrame.new
local CORE = Color3.fromRGB(238, 244, 255)
local GLOW = Color3.fromRGB(138, 158, 255)
local CLOUD = Color3.fromRGB(46, 50, 64)
local CLOUD2 = Color3.fromRGB(92, 96, 114)
local WOOD = Color3.fromRGB(98, 34, 26)
local WOOD2 = Color3.fromRGB(70, 24, 20)
local GOLD = Color3.fromRGB(214, 172, 92)
local HIDE = Color3.fromRGB(228, 214, 186)
local SOOT = Color3.fromRGB(18, 18, 22)
local BALL = Enum.PartType.Ball
local CYL = Enum.PartType.Cylinder

-- 빛 조각은 Neon 그대로 (Energy 가 굵은 빛을 ForceField 와 반짝이 가루로 바꾸는 것을 되돌린다)
local function lit(p: BasePart): BasePart
	p.Material = Enum.Material.Neon
	local e = p:FindFirstChild("EnergyDust")
	if e then
		e:Destroy()
	end
	return p
end
local function solid(p: BasePart, mat: Enum.Material): BasePart
	p.Material = mat
	local e = p:FindFirstChild("EnergyDust")
	if e then
		e:Destroy()
	end
	return p
end

------------------------------------------------------------------------
-- 묶음: 여러 조각을 한 틀로 옮긴다
------------------------------------------------------------------------
local function newG(): any
	return { parts = {}, rel = {}, lights = {} }
end
local function addG(gr: any, p: BasePart): BasePart
	table.insert(gr.parts, p)
	return p
end
local function freezeG(gr: any, base: CFrame)
	gr.base = base
	for i, p in ipairs(gr.parts) do
		gr.rel[i] = base:ToObjectSpace(p.CFrame)
	end
end
local function placeG(gr: any, cf: CFrame)
	gr.base = cf
	for i, p in ipairs(gr.parts) do
		if p.Parent and gr.rel[i] then
			p.CFrame = cf * gr.rel[i]
		end
	end
end
local function aliveG(gr: any): boolean
	return gr ~= nil and gr.parts[1] ~= nil and gr.parts[1].Parent ~= nil
end
local function fadeG(gr: any, t: number)
	for _, p in ipairs(gr.parts) do
		if p.Parent then
			fadeOut(p, t)
		end
	end
	for _, l in ipairs(gr.lights) do
		if l.Parent then
			tween(l, t, { Brightness = 0 })
		end
	end
end
local function tweenG(gr: any, from: CFrame, to: CFrame, t: number, style: Enum.EasingStyle?)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = math.min(1, (os.clock() - t0) / t)
		local e = style == Enum.EasingStyle.Back and (1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2) or (1 - (1 - k) ^ 3)
		if not aliveG(gr) then
			conn:Disconnect()
			return
		end
		placeG(gr, from:Lerp(to, e))
		if k >= 1 then
			conn:Disconnect()
		end
	end)
end

------------------------------------------------------------------------
-- 벼락: 꺾이는 마디 + 잔가지. 흰 심과 푸른 빛 껍질 두 겹
------------------------------------------------------------------------
local function bolt(a: Vector3, b: Vector3, w: number, opt: any?): { Vector3 }?
	local o = opt or {}
	local L = (b - a).Magnitude
	if L < 0.5 then
		return nil
	end
	local n = math.clamp(math.floor(L / 4.5), 3, 18)
	local dir = (b - a).Unit
	local r1 = dir:Cross(math.abs(dir.Y) > 0.9 and V(1, 0, 0) or V(0, 1, 0)).Unit
	local r2 = dir:Cross(r1).Unit
	local jag = o.jag or math.min(L * 0.07, 4)
	local pts = { a }
	for i = 1, n - 1 do
		local t = i / n
		local off = (r1 * (math.random() - 0.5) + r2 * (math.random() - 0.5)) * 2 * jag * math.sqrt(math.sin(t * math.pi))
		table.insert(pts, a:Lerp(b, t) + off)
	end
	table.insert(pts, b)
	local parts = {}
	local col = o.color or GLOW
	local function seg(p1: Vector3, p2: Vector3, ww: number)
		local d = (p2 - p1).Magnitude
		if d < 0.05 then
			return
		end
		local cf = CFrame.lookAt((p1 + p2) / 2, p2)
		table.insert(parts, lit(piece(V(ww * 0.34, ww * 0.34, d + ww * 0.3), cf, CORE, 0)))
		table.insert(parts, lit(piece(V(ww, ww, d + ww * 0.6), cf, col, 0.74)))
	end
	for i = 1, #pts - 1 do
		seg(pts[i], pts[i + 1], w)
		if i > 1 and i < #pts - 1 and math.random() < (o.branch or 0.35) then
			local bd = ((pts[i + 1] - pts[i]).Unit + (r1 * (math.random() - 0.5) + r2 * (math.random() - 0.5)) * 1.8).Unit
			local bl = L / n * (0.8 + math.random() * 1.4)
			local q2 = pts[i] + bd * bl * 0.5 + r1 * (math.random() - 0.5) * jag
			local q3 = q2 + bd * bl * 0.5 + r2 * (math.random() - 0.5) * jag
			seg(pts[i], q2, w * 0.5)
			seg(q2, q3, w * 0.3)
		end
	end
	local life = o.life or 0.3
	for _, p in ipairs(parts) do
		Debris:AddItem(p, life + 0.6)
	end
	-- 켜짐 → 한 번 꺼짐 → 다시 켜짐 → 가늘어지며 사라짐
	task.spawn(function()
		task.wait(0.045)
		for _, p in ipairs(parts) do
			p.LocalTransparencyModifier = 1
		end
		task.wait(0.035)
		for _, p in ipairs(parts) do
			p.LocalTransparencyModifier = 0
		end
		task.wait(life * 0.4)
		for _, p in ipairs(parts) do
			if p.Parent then
				fadeOut(p, life * 0.6, V(p.Size.X * 0.15, p.Size.Y * 0.15, p.Size.Z))
			end
		end
	end)
	return pts
end
StormFx.bolt = bolt

-- 그을린 자리: 검은 자국이 천천히 지워지고, 가운데 잔불이 잠깐 남는다
local function scorch(g: Vector3, r: number)
	local cf = CF(g + V(0, 0.05, 0)) * CFrame.Angles(0, math.random() * 6, math.rad(90))
	local s = solid(piece(V(0.05, r * 2, r * 2), cf, SOOT, 0.3, CYL), Enum.Material.SmoothPlastic)
	tween(s, 3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(s, 3.05)
	local e = lit(piece(V(0.06, r * 0.9, r * 0.9), cf * CF(0.02, 0, 0), GLOW, 0.35, CYL))
	fadeOut(e, 0.7, V(0.06, r * 0.3, r * 0.3))
end

local function thunder(at: Vector3, big: boolean?)
	pcall(Fx.sound, "heavy", big and 1 or 0.6, big and 0.32 or 0.45, at)
	pcall(Fx.sound, "shatter", big and 0.5 or 0.3, 1.7, at)
end

-- 하늘에서 한 줄기가 땅에 꽂힌다
local function strike(g: Vector3, h: number, w: number, big: boolean?, top: Vector3?)
	local from = top or (g + V((math.random() - 0.5) * h * 0.3, h, (math.random() - 0.5) * h * 0.3))
	bolt(from, g + V(0, 0.2, 0), w, { jag = math.min(h * 0.06, 5), branch = 0.45, life = big and 0.5 or 0.3 })
	if big then
		task.delay(0.06, function()
			bolt(from + V(1.5, 0, -1), g, w * 0.55, { jag = math.min(h * 0.07, 6), branch = 0.3, life = 0.35 })
		end)
	end
	scorch(g, w * (big and 6 or 4))
	pcall(Fx.flash, g + V(0, 3, 0), GLOW, math.min(80, h * 1.2), big and 7 or 3.5, 0.22)
	gEmit(g + V(0, 0.4, 0), TEX_SPARK, CORE, GLOW, big and 36 or 12, 0.3, big and 34 or 20, 0.45)
	pcall(Fx.ring, g + V(0, 0.3, 0), GLOW, 1, w * (big and 22 or 12), 0.3)
	if big then
		pcall(Fx.debris, g, 8, 26)
	end
	thunder(g, big)
end
StormFx.strike = strike

------------------------------------------------------------------------
-- 먹구름: 무광의 짙은 덩어리 여럿 (위는 밝게 · 아래는 짙게). 속의 빛이 번쩍이며 안쪽을 비춘다
------------------------------------------------------------------------
local function cloud(c: Vector3, R: number, n: number?): any
	local gr = newG()
	local count = n or math.clamp(math.floor(8 + R * 0.9), 8, 30)
	for i = 1, count do
		local a = i / count * math.pi * 2 + math.random() * 0.8
		local rr = math.sqrt(math.random()) * R
		local s = R * (0.4 + math.random() * 0.35) * (1 - rr / R * 0.45)
		local up = (math.random() - 0.35) * R * 0.22
		local off = V(math.cos(a) * rr, up, math.sin(a) * rr)
		local k = math.clamp(0.5 + up / (R * 0.3), 0, 1)
		addG(gr, solid(piece(V(s, s, s), CF(c + off), CLOUD:Lerp(CLOUD2, k * 0.8 + math.random() * 0.2), 0.1, BALL), Enum.Material.SmoothPlastic))
	end
	local core = addG(gr, piece(V(0.2, 0.2, 0.2), CF(c), CORE, 1))
	local L = Instance.new("PointLight")
	L.Color = GLOW
	L.Range = math.min(60, R * 3)
	L.Brightness = 0
	L.Shadows = false
	L.Parent = core
	table.insert(gr.lights, L)
	gr.light = L
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SMOKE
	e.Color = ColorSequence.new(CLOUD2, CLOUD)
	e.LightEmission = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, R * 0.5), NumberSequenceKeypoint.new(1, R * 0.9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.6, 2.6)
	e.Rate = math.clamp(R * 0.8, 3, 14)
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 30)
	e.RotSpeed = NumberRange.new(-15, 15)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = core
	gr.smoke = e
	gr.R = R
	freezeG(gr, CF(c))
	return gr
end
local function cloudFlash(gr: any, k: number?)
	if not aliveG(gr) or not gr.light then
		return
	end
	gr.light.Brightness = 6 * (k or 1)
	tween(gr.light, 0.25, { Brightness = 0 })
	-- 안쪽의 덩어리 하나가 빛을 받아 밝아졌다 돌아온다
	local p = gr.parts[math.random(1, math.max(1, #gr.parts - 1))]
	if p and p.Parent then
		local c0 = p.Color
		p.Color = c0:Lerp(GLOW, 0.55)
		tween(p, 0.3, { Color = c0 })
	end
end
local function cloudIn(gr: any, t: number)
	for _, p in ipairs(gr.parts) do
		if p.Transparency < 1 then
			local s = p.Size
			local a = p.Transparency
			p.Size = s * 0.3
			p.Transparency = 1
			tween(p, t * (0.6 + math.random() * 0.4), { Size = s, Transparency = a })
		end
	end
end
local function cloudOut(gr: any, t: number)
	if gr.smoke then
		gr.smoke.Enabled = false
	end
	for _, p in ipairs(gr.parts) do
		if p.Parent then
			tween(p, t, { Transparency = 1, Size = p.Size * 1.3 })
			Debris:AddItem(p, t + 0.05)
		end
	end
end
-- 구름 속에서 가는 번개가 구름 안을 긋는다
local function cloudCrackle(gr: any)
	if not aliveG(gr) then
		return
	end
	local c = gr.base.Position
	local R = gr.R or 6
	local a = math.random() * math.pi * 2
	local p1 = c + V(math.cos(a) * R * 0.7, -R * 0.1, math.sin(a) * R * 0.7)
	local p2 = c + V(math.cos(a + 2) * R * 0.6, -R * 0.15, math.sin(a + 2) * R * 0.6)
	bolt(p1, p2, math.max(0.12, R * 0.025), { jag = R * 0.12, branch = 0.2, life = 0.18 })
	cloudFlash(gr, 0.7)
end

------------------------------------------------------------------------
-- 천둥 북: 붉은 옻칠 나무 몸통 (가운데가 불룩) · 앞뒤 가죽 · 금테 · 금 징 여덟
--   cf 의 앞 (LookVector) 이 북의 앞 가죽이 보는 쪽
------------------------------------------------------------------------
local function drum(cf: CFrame, r: number, lite: boolean?): any
	local gr = newG()
	local ax = cf * CFrame.Angles(0, math.pi / 2, 0) -- 원통의 축 (X) 을 앞쪽으로
	local depth = r * 1.15
	addG(gr, solid(piece(V(depth, r * 2, r * 2), ax, WOOD, 0, CYL), Enum.Material.Wood))
	addG(gr, solid(piece(V(depth * 0.55, r * 2.16, r * 2.16), ax, WOOD2, 0, CYL), Enum.Material.Wood))
	local head = addG(gr, solid(piece(V(0.08, r * 1.86, r * 1.86), ax * CF(depth / 2 + 0.03, 0, 0), HIDE, 0, CYL), Enum.Material.Fabric))
	addG(gr, solid(piece(V(0.14, r * 2.08, r * 2.08), ax * CF(depth / 2 - 0.05, 0, 0), GOLD, 0, CYL), Enum.Material.Foil))
	if not lite then
		addG(gr, solid(piece(V(0.08, r * 1.86, r * 1.86), ax * CF(-depth / 2 - 0.03, 0, 0), HIDE, 0, CYL), Enum.Material.Fabric))
		addG(gr, solid(piece(V(0.14, r * 2.08, r * 2.08), ax * CF(-depth / 2 + 0.05, 0, 0), GOLD, 0, CYL), Enum.Material.Foil))
		for i = 1, 8 do
			local a = i / 8 * math.pi * 2
			local pos = ax * CF(depth / 2 - 0.1, math.cos(a) * r * 1.0, math.sin(a) * r * 1.0)
			addG(gr, solid(piece(V(r * 0.16, r * 0.16, r * 0.16), pos, GOLD, 0, BALL), Enum.Material.Foil))
		end
		-- 가죽 가운데 먹으로 그린 둥근 무늬 (세 갈래가 아닌 소용돌이 고리 하나)
		addG(gr, solid(piece(V(0.04, r * 0.9, r * 0.9), ax * CF(depth / 2 + 0.08, 0, 0), WOOD2, 0.15, CYL), Enum.Material.SmoothPlastic))
		addG(gr, solid(piece(V(0.05, r * 0.6, r * 0.6), ax * CF(depth / 2 + 0.1, 0, 0), HIDE, 0, CYL), Enum.Material.Fabric))
	end
	gr.head = head
	freezeG(gr, cf)
	return gr
end
-- 북이 울린다: 가죽이 번쩍이고 북이 잠깐 앞으로 튀었다 돌아온다, 앞으로 빛 고리
local function beat(gr: any, k: number?)
	if not aliveG(gr) then
		return
	end
	local h = gr.head :: BasePart
	if h and h.Parent then
		local c0 = h.Color
		h.Color = CORE
		lit(h)
		task.delay(0.12, function()
			if h.Parent then
				solid(h, Enum.Material.Fabric)
				h.Color = c0
			end
		end)
	end
	local base = gr.base
	local punch = base * CF(0, 0, -0.5 * (k or 1))
	placeG(gr, punch)
	task.delay(0.07, function()
		if aliveG(gr) and gr.base == punch then
			placeG(gr, base)
		end
	end)
	local front = base.Position + base.LookVector * 1.2
	pcall(Fx.ring, front, GLOW, 1, 8 * (k or 1), 0.3, base.LookVector)
end

------------------------------------------------------------------------
-- 맞힐 때: 맞은 자리에서 가는 전기가 튄다
------------------------------------------------------------------------
function StormFx.hit(pos: Vector3, big: boolean)
	local n = big and 3 or 1
	for _ = 1, n do
		local a = pos + V((math.random() - 0.5) * 4, (math.random() - 0.5) * 3, (math.random() - 0.5) * 4)
		local b = pos + V((math.random() - 0.5) * 4, (math.random() - 0.5) * 3, (math.random() - 0.5) * 4)
		bolt(a, b, big and 0.22 or 0.14, { jag = 0.7, branch = 0.2, life = 0.14 })
	end
	gEmit(pos, TEX_SPARK, CORE, GLOW, big and 12 or 5, 0.22, big and 18 or 10, 0.3)
end

local function rootPos(d: any): Vector3
	local r0 = K.rootOf(d.m)
	return r0 and r0.Position or (d.from or d.at)
end
local function lookOf(d: any): Vector3
	return K.lookOf(d)
end

------------------------------------------------------------------------
-- 기본 기술
------------------------------------------------------------------------
-- 뇌전 (네 번째 타격): 상대 머리 위로 작은 먹구름이 몰려들었다가 벼락
VFX.stormBolt = function(d)
	local at = d.at :: Vector3
	local g = ground(at)
	local cg = cloud(g + V(0, 24, 0), 5, 9)
	cloudIn(cg, 0.1)
	task.delay(d.delay or 0.12, function()
		cloudFlash(cg, 1.2)
		strike(g, 24, 0.5, false, g + V(0, 22, 0))
		task.delay(0.5, function()
			cloudOut(cg, 0.6)
		end)
	end)
end
-- 뇌격장: 손바닥에서 앞으로 굵은 줄기 둘이 엇갈려 뻗는다
VFX.stormLine = function(d)
	local a = (d.from or d.at) :: Vector3
	local look = lookOf(d)
	local L = d.length or 28
	local p0 = a + look * 2 + V(0, 0.8, 0)
	local p1 = a + look * L + V(0, 0.8, 0)
	bolt(p0, p1, 0.75, { jag = 1.4, branch = 0.55, life = 0.38 })
	task.delay(0.05, function()
		bolt(p0, p1, 0.45, { jag = 2.2, branch = 0.4, life = 0.3 })
	end)
	for i = 1, math.floor(L / 7) do
		task.delay(i * 0.02, function()
			scorch(ground(a + look * (i * 7)), 1.6)
		end)
	end
	pcall(Fx.flash, p0, GLOW, 30, 4, 0.2)
	pcall(Fx.flash, p1, GLOW, 24, 3, 0.25)
	gEmit(p1, TEX_SPARK, CORE, GLOW, 18, 0.3, 24, 0.4)
	thunder(p0, false)
	shake(0.5)
end
-- 번개가 옮아간다: 시전자 가슴에서 그 적에게
VFX.stormChain = function(d)
	local at = (d.at :: Vector3) + V(0, 1.2, 0)
	local from = rootPos(d) + V(0, 1, 0)
	bolt(from, at, 0.38, { jag = 1.6, branch = 0.3, life = 0.26 })
	StormFx.hit(at, true)
	pcall(Fx.flash, at, GLOW, 16, 2.5, 0.18)
end
-- 섬뢰보: 몸이 벼락이 되어 지나간 자리에 줄기가 남는다
VFX.stormDash = function(d)
	local at = (d.at :: Vector3)
	local look = lookOf(d)
	local L = d.length or 22
	local back = d.big and (at + look * L) or (at - look * L)
	bolt(back + V(0, 2, 0), at + V(0, 2, 0), d.big and 1.1 or 0.9, { jag = 1.2, branch = 0.5, life = 0.4 })
	afterimage(d.m, nil, 0.35, GLOW)
	pcall(Fx.flash, at + V(0, 2, 0), GLOW, 30, 4, 0.22)
	gEmit(at + V(0, 2, 0), TEX_SPARK, CORE, GLOW, 20, 0.28, 26, 0.35)
	thunder(at, d.big == true)
	shake(0.6)
end
-- 지나간 길을 따라 늦게 번개가 튄다
VFX.stormLate = function(d)
	local a = d.at :: Vector3
	local look = lookOf(d)
	local L = d.length or 22
	for i = 0, 4 do
		task.delay(i * 0.03, function()
			local p = a + look * (L * i / 4)
			local g = ground(p)
			bolt(g + V((math.random() - 0.5) * 3, 6, (math.random() - 0.5) * 3), g, 0.3, { jag = 1, branch = 0.3, life = 0.2 })
			scorch(g, 1.3)
		end)
	end
end
-- 멈춘 자리에서 둘레로 번개가 사방으로 뻗는다
VFX.stormBurst = function(d)
	local c = (d.at :: Vector3)
	local g = ground(c)
	local r = d.radius or 11
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + math.random() * 0.3
		local tip = ground(g + V(math.cos(a) * r, 0, math.sin(a) * r))
		bolt(g + V(0, 2.2, 0), tip + V(0, 0.2, 0), 0.4, { jag = 1.3, branch = 0.35, life = 0.3 })
	end
	scorch(g, r * 0.5)
	pcall(Fx.flash, g + V(0, 3, 0), GLOW, r * 4, 5, 0.25)
	pcall(Fx.ring, g + V(0, 0.4, 0), GLOW, 2, r * 2.2, 0.35)
	gEmit(g + V(0, 2, 0), TEX_SPARK, CORE, GLOW, 30, 0.3, 30, 0.4)
	bloom(0.6, 0.3)
	thunder(g, true)
	shake(0.9)
end

-- 뇌고: 둘레에 천둥 북 여덟이 땅에서 솟는다 (가죽이 가운데를 본다)
local drumsOf: { [any]: { any } } = {}
VFX.stormDrums = function(d)
	local c = ground(d.at :: Vector3)
	local r = (d.radius or 22) * 0.82
	local life = d.life or 1.7
	local list = {}
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local pos = c + V(math.cos(a) * r, 3.2, math.sin(a) * r)
		local cf = CFrame.lookAt(pos, V(c.X, pos.Y, c.Z))
		local gr = drum(cf, 1.9)
		local from = cf * CF(0, -6.5, 0)
		placeG(gr, from)
		task.delay(i * 0.025, function()
			tweenG(gr, from, cf, 0.3, Enum.EasingStyle.Back)
		end)
		pcall(Fx.debris, ground(pos), 4, 16)
		table.insert(list, gr)
	end
	local key = d.m or "?"
	drumsOf[key] = list
	pcall(Fx.sound, "heavy", 0.8, 0.5, c)
	shake(0.6)
	task.delay(life, function()
		for _, gr in ipairs(list) do
			if aliveG(gr) then
				local b = gr.base
				tweenG(gr, b, b * CF(0, -6, 0), 0.4)
				fadeG(gr, 0.45)
			end
		end
		if drumsOf[key] == list then
			drumsOf[key] = nil
		end
	end)
end
-- 북이 한 번 울린다: 북 여덟이 함께 번쩍 · 둘레에 벼락
VFX.stormBeat = function(d)
	local c = ground(d.at :: Vector3)
	local r = d.radius or 22
	local list = drumsOf[d.m or "?"]
	if list then
		for _, gr in ipairs(list) do
			beat(gr, d.big and 1.6 or 1)
			if d.big and aliveG(gr) then
				bolt(gr.base.Position + V(0, 1, 0), c + V(0, 2, 0), 0.35, { jag = 1.6, branch = 0.3, life = 0.3 })
			end
		end
	end
	local n = d.big and 9 or 5
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local rr = r * (0.3 + math.random() * 0.6)
		local g = ground(c + V(math.cos(a) * rr, 0, math.sin(a) * rr))
		task.delay(i * 0.025, function()
			strike(g, 30, d.big and 0.6 or 0.45, false)
		end)
	end
	pcall(Fx.ring, c + V(0, 0.4, 0), GLOW, 3, r * 2.1, 0.4)
	if d.big then
		strike(c, 50, 1.4, true)
		bloom(1, 0.5)
		shake(1.6)
	else
		shake(0.8)
	end
end

-- 천뢰: 머리 위 하늘에 먹구름이 소용돌이친다 (가까운 화면은 어두워진다)
local skyOf: { [any]: any } = {}
local function darken(at: Vector3, life: number, k: number)
	if not camNear(at, 130) then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "KwonStormSky"
	cc.Parent = Lighting
	tween(cc, 0.5, { Brightness = -0.12 * k, Contrast = 0.18 * k, Saturation = -0.35 * k, TintColor = Color3.fromRGB(205, 212, 240) })
	task.delay(math.max(0.5, life - 0.5), function()
		tween(cc, 0.5, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
		Debris:AddItem(cc, 0.55)
	end)
end
VFX.stormSky = function(d)
	local c = ground(d.at :: Vector3)
	local life = d.life or 3
	local R = math.min(40, (d.radius or 40) * 0.75)
	local top = c + V(0, 58, 0)
	-- 바깥 고리 구름 (소용돌이) + 가운데 짙은 구름
	local ring = newG()
	for i = 1, 22 do
		local a = i / 22 * math.pi * 2
		local rr = R * (0.75 + math.random() * 0.3)
		local s = R * (0.28 + math.random() * 0.15)
		local up = (math.random() - 0.5) * 4
		addG(ring, solid(piece(V(s, s, s), CF(top + V(math.cos(a) * rr, up, math.sin(a) * rr)), CLOUD:Lerp(CLOUD2, math.random() * 0.7), 0.1, BALL), Enum.Material.SmoothPlastic))
	end
	freezeG(ring, CF(top))
	cloudIn(ring, 0.6)
	local mid = cloud(top + V(0, 3, 0), R * 0.55)
	cloudIn(mid, 0.5)
	skyOf[d.m or "?"] = mid
	darken(c, life + 0.3, 1)
	pcall(Fx.ring, c + V(0, 0.4, 0), CLOUD2, 4, R * 2.4, 0.8)
	gEmit(c + V(0, 1, 0), TEX_SMOKE, CLOUD2, CLOUD, 20, 3, 18, 1.2, 0)
	local t0 = os.clock()
	local nextC = 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > life or not aliveG(ring) then
			conn:Disconnect()
			cloudOut(ring, 0.6)
			cloudOut(mid, 0.6)
			if skyOf[d.m or "?"] == mid then
				skyOf[d.m or "?"] = nil
			end
			return
		end
		placeG(ring, CF(top) * CFrame.Angles(0, t * 0.9, 0))
		placeG(mid, CF(top + V(0, 3, 0)) * CFrame.Angles(0, -t * 0.5, 0))
		if t >= nextC then
			nextC = t + 0.12 + math.random() * 0.25
			cloudCrackle(mid)
			if math.random() < 0.5 then
				local a = math.random() * math.pi * 2
				local p1 = top + V(math.cos(a) * R * 0.8, 0, math.sin(a) * R * 0.8)
				bolt(p1, top + V(math.cos(a + 0.8) * R * 0.4, -2, math.sin(a + 0.8) * R * 0.4), 0.3, { jag = 3, branch = 0.3, life = 0.2 })
			end
		end
	end)
	pcall(Fx.sound, "heavy", 0.7, 0.3, c)
	shake(0.5)
end
-- 적 하나에게 하늘의 벼락 (먹구름이 있으면 그 구름에서)
VFX.stormStrike = function(d)
	local g = ground(d.at :: Vector3)
	local sky = skyOf[d.m or "?"]
	local top: Vector3? = nil
	if sky and aliveG(sky) then
		local c = sky.base.Position
		top = c + V((math.random() - 0.5) * 10, -4, (math.random() - 0.5) * 10)
		cloudFlash(sky, 1.2)
	end
	strike(g, 56, d.big and 1 or 0.7, d.big == true, top)
	local list = drumsOf[d.m or "?"]
	if list and #list > 0 then
		beat(list[math.random(1, #list)], 1.2)
	end
end
-- 천뢰의 끝: 하늘을 가르는 벼락 기둥 + 둘레로 쏟아지는 벼락
VFX.stormJudge = function(d)
	local c = ground(d.at :: Vector3)
	local r = d.radius or 40
	local top = c + V(0, 120, 0)
	-- 굵은 기둥 셋이 겹쳐 떨어진다
	bolt(top, c, 3.4, { jag = 5, branch = 0.6, life = 0.7 })
	task.delay(0.05, function()
		bolt(top + V(3, 0, 2), c, 2, { jag = 7, branch = 0.5, life = 0.6 })
	end)
	task.delay(0.1, function()
		bolt(top + V(-2, 0, -3), c, 1.4, { jag = 8, branch = 0.5, life = 0.5 })
	end)
	-- 기둥 빛 (잠깐 남는 원통)
	local col = lit(piece(V(120, 6, 6), CF(c + V(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)), CORE, 0.1, CYL))
	local halo = lit(piece(V(120, 16, 16), CF(c + V(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90)), GLOW, 0.7, CYL))
	fadeOut(col, 0.5, V(120, 0.5, 0.5))
	fadeOut(halo, 0.6, V(120, 26, 26))
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2 + math.random() * 0.3
		local rr = r * (0.35 + math.random() * 0.6)
		task.delay(0.08 + i * 0.02, function()
			strike(ground(c + V(math.cos(a) * rr, 0, math.sin(a) * rr)), 70, 0.8, false)
		end)
	end
	scorch(c, r * 0.35)
	pcall(Fx.flash, c + V(0, 8, 0), CORE, 160, 10, 0.4)
	pcall(Fx.ring, c + V(0, 0.5, 0), GLOW, 6, r * 2.6, 0.7)
	pcall(Fx.ring, c + V(0, 0.5, 0), CORE, 3, r * 1.6, 0.5)
	pcall(Fx.debris, c, 22, 44)
	gEmit(c + V(0, 2, 0), TEX_SPARK, CORE, GLOW, 90, 0.5, 50, 0.8)
	gEmit(c + V(0, 2, 0), TEX_SMOKE, CLOUD2, CLOUD, 30, 5, 26, 1.6, 0)
	if camNear(c, 120) then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Brightness = 0.5
		cc.Contrast = 0.4
		cc.Saturation = -0.6
		cc.Parent = Lighting
		tween(cc, 0.5, { Brightness = 0, Contrast = 0, Saturation = 0 })
		Debris:AddItem(cc, 0.55)
	end
	bloom(2, 0.8)
	thunder(c, true)
	shake(2.4)
end

------------------------------------------------------------------------
-- 뇌신화
------------------------------------------------------------------------
-- 깨어나는 순간: 하늘에서 몸으로 벼락이 떨어진다
VFX.stormRise = function(d)
	local c = ground(d.at :: Vector3)
	bolt(c + V(0, 90, 0), c + V(0, 2, 0), 2.2, { jag = 5, branch = 0.6, life = 0.6 })
	task.delay(0.08, function()
		bolt(c + V(4, 80, -3), c + V(0, 2, 0), 1.2, { jag = 6, branch = 0.5, life = 0.5 })
	end)
	scorch(c, 8)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		task.delay(0.1 + i * 0.03, function()
			local tip = ground(c + V(math.cos(a) * (d.radius or 20), 0, math.sin(a) * (d.radius or 20)))
			bolt(c + V(0, 1, 0), tip, 0.5, { jag = 2, branch = 0.4, life = 0.35 })
		end)
	end
	pcall(Fx.flash, c + V(0, 6, 0), CORE, 120, 8, 0.4)
	pcall(Fx.ring, c + V(0, 0.4, 0), GLOW, 4, 60, 0.6)
	pcall(Fx.debris, c, 14, 34)
	gEmit(c + V(0, 2, 0), TEX_SPARK, CORE, GLOW, 60, 0.4, 40, 0.6)
	bloom(1.6, 0.7)
	thunder(c, true)
	shake(1.6)
	local m = d.m
	local me = Players.LocalPlayer
	if me and typeof(m) == "Instance" and me.Character == m then
		darken(c, math.max(2, (d.life or 20) - 0.3), 0.55)
	end
end
-- 뇌신화의 벼락: 머리 위 먹구름에서 적에게
local worn: { [Model]: any } = {}
VFX.stormFormBolt = function(d)
	local g = ground(d.at :: Vector3)
	local w = typeof(d.m) == "Instance" and worn[d.m :: Model]
	local top: Vector3
	if w and aliveG(w.cloud) then
		top = w.cloud.base.Position + V(0, -2, 0)
		cloudFlash(w.cloud, 1.3)
	else
		top = rootPos(d) + V(0, 16, 0)
	end
	strike(g, 30, 0.6, false, top)
end
-- 뇌창: 하늘에서 벼락을 잡아 거대한 창으로 벼린다
local spearOf: { [any]: any } = {}
local function spearG(len: number): any
	local gr = newG()
	addG(gr, lit(piece(V(0.35, 0.35, len), CF(0, 0, 0), CORE, 0)))
	addG(gr, lit(piece(V(1.1, 1.1, len + 0.6), CF(0, 0, 0), GLOW, 0.7)))
	-- 날: 앞 끝의 마름모 두 장 (세로 · 가로)
	addG(gr, lit(piece(V(0.25, 2.2, 3.6), CF(0, 0, -len / 2 - 1.4) * CFrame.Angles(math.rad(45), 0, 0), CORE, 0)))
	addG(gr, lit(piece(V(2.2, 0.25, 3.6), CF(0, 0, -len / 2 - 1.4) * CFrame.Angles(0, math.rad(45), 0), CORE, 0)))
	addG(gr, lit(piece(V(3, 3, 5), CF(0, 0, -len / 2 - 1.2), GLOW, 0.75, BALL)))
	-- 자루 끝의 금고리
	addG(gr, solid(piece(V(0.3, 1.2, 1.2), CF(0, 0, len / 2) * CFrame.Angles(0, math.rad(90), 0), GOLD, 0, CYL), Enum.Material.Foil))
	freezeG(gr, CF())
	return gr
end
VFX.stormSpearCharge = function(d)
	local r0 = K.rootOf(d.m)
	local pos = r0 and r0.Position or (d.at :: Vector3)
	local look = lookOf(d)
	local life = d.life or 0.9
	local len = 16
	local gr = spearG(len)
	local function hold(): CFrame
		local rp = r0 and r0.Parent and r0.Position or pos
		local lk = r0 and r0.Parent and V(r0.CFrame.LookVector.X, 0, r0.CFrame.LookVector.Z) or look
		lk = lk.Magnitude > 0.01 and lk.Unit or look
		local at = rp + V(0, 7.5, 0) - lk * 2
		return CFrame.lookAt(at, at + lk)
	end
	placeG(gr, hold())
	for _, p in ipairs(gr.parts) do
		local a = p.Transparency
		p.Transparency = 1
		tween(p, 0.3, { Transparency = a })
	end
	spearOf[d.m or "?"] = gr
	local h0 = hold().Position
	bolt(h0 + V(0, 70, 0), h0, 1.4, { jag = 4, branch = 0.5, life = 0.45 })
	pcall(Fx.flash, h0, CORE, 60, 6, 0.3)
	thunder(h0, true)
	local t0 = os.clock()
	local nextC = 0
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > life + 0.3 or not aliveG(gr) or spearOf[d.m or "?"] ~= gr then
			conn:Disconnect()
			return
		end
		local cf = hold()
		placeG(gr, cf * CFrame.Angles(0, 0, t * 6))
		if t >= nextC then
			nextC = t + 0.07
			local a = cf * CF((math.random() - 0.5) * 3, (math.random() - 0.5) * 3, (math.random() - 0.5) * len)
			bolt(cf.Position + cf.LookVector * ((math.random() - 0.5) * len), a.Position, 0.15, { jag = 0.8, branch = 0, life = 0.12 })
		end
	end)
	shake(0.6)
end
VFX.stormSpear = function(d)
	local key = d.m or "?"
	local gr = spearOf[key]
	spearOf[key] = nil
	local from = rootPos(d) + V(0, 7.5, 0)
	local look = lookOf(d)
	local L = d.length or 44
	local endP = ground((d.from or d.at) + look * L)
	if gr and aliveG(gr) then
		local a = gr.base
		local b = CFrame.lookAt(endP + V(0, 1, 0) - look * 6, endP + V(0, 1, 0))
		tweenG(gr, a, b, 0.14)
		task.delay(0.16, function()
			fadeG(gr, 0.35)
		end)
	end
	bolt(from, endP + V(0, 1, 0), 1.6, { jag = 2, branch = 0.5, life = 0.45 })
	-- 창이 지난 줄을 따라 땅이 터진다
	for i = 1, 8 do
		task.delay(0.12 + i * 0.03, function()
			local p = ground((d.from or d.at) + look * (L * i / 8))
			strike(p, 22, 0.55, i == 8)
		end)
	end
	task.delay(0.15, function()
		pcall(Fx.flash, endP + V(0, 4, 0), CORE, 90, 8, 0.35)
		pcall(Fx.ring, endP + V(0, 0.4, 0), GLOW, 4, 40, 0.5)
		pcall(Fx.debris, endP, 16, 38)
		bloom(1.4, 0.6)
		shake(1.8)
	end)
end
-- 뇌신강림: 하늘이 열리고 천둥 북의 고리가 내려온다
VFX.stormGod = function(d)
	local c = ground(d.at :: Vector3)
	local life = d.life or 3
	local R = 26
	VFX.stormSky({ at = d.at, m = d.m, life = life, radius = 50 })
	darken(c, life + 0.3, 1.2)
	local list = {}
	local ringG = newG()
	local H = 26
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		local pos = c + V(math.cos(a) * R, H, math.sin(a) * R)
		local cf = CFrame.lookAt(pos, V(c.X, pos.Y, c.Z))
		local gr = drum(cf, 2.4)
		table.insert(list, gr)
		-- 북을 잇는 금고리 한 마디
		local a2 = (i + 1) / 12 * math.pi * 2
		local q1 = c + V(math.cos(a) * (R + 2.6), H, math.sin(a) * (R + 2.6))
		local q2 = c + V(math.cos(a2) * (R + 2.6), H, math.sin(a2) * (R + 2.6))
		addG(ringG, solid(piece(V(0.5, 0.5, (q2 - q1).Magnitude + 0.3), CFrame.lookAt((q1 + q2) / 2, q2), GOLD, 0, nil), Enum.Material.Foil))
	end
	freezeG(ringG, CF(c + V(0, H, 0)))
	-- 하늘에서 내려온다
	local all = { ringG }
	for _, gr in ipairs(list) do
		table.insert(all, gr)
	end
	for _, gr in ipairs(all) do
		local to = gr.base
		gr.home = to
		local from = to + V(0, 60, 0)
		placeG(gr, from)
		tweenG(gr, from, to, 0.7)
	end
	drumsOf[d.m or "?"] = list
	local pivot = c + V(0, H, 0)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > life or not aliveG(ringG) then
			conn:Disconnect()
			return
		end
		if t > 0.75 then
			-- 고리가 천천히 돈다
			local rot = CF(pivot) * CFrame.Angles(0, (t - 0.75) * 0.35, 0) * CF(-pivot)
			for _, gr in ipairs(all) do
				placeG(gr, rot * gr.home)
			end
		end
	end)
	pcall(Fx.sound, "heavy", 1, 0.3, c)
	shake(1)
	task.delay(life + 0.2, function()
		for _, gr in ipairs(all) do
			if aliveG(gr) then
				local b = gr.base
				tweenG(gr, b, b + V(0, 40, 0), 0.6)
				fadeG(gr, 0.6)
			end
		end
		if drumsOf[d.m or "?"] == list then
			drumsOf[d.m or "?"] = nil
		end
	end)
end
-- 뇌신강림의 끝: 북 열둘이 한꺼번에 울리고 하늘의 벼락이 모두 떨어진다
VFX.stormEnd = function(d)
	local c = ground(d.at :: Vector3)
	local list = drumsOf[d.m or "?"]
	if list then
		for _, gr in ipairs(list) do
			beat(gr, 2)
			if aliveG(gr) then
				local p = gr.base.Position
				bolt(p, ground(p + (c - p) * 0.4), 0.7, { jag = 2.5, branch = 0.4, life = 0.4 })
			end
		end
	end
	VFX.stormJudge({ at = d.at, m = d.m, radius = d.radius or 50 })
end

------------------------------------------------------------------------
-- 뇌신화 동안: 머리 위 먹구름 · 등 뒤에 반달 모양으로 늘어선 작은 북 여섯 · 몸에 이따금 전기가 튄다
------------------------------------------------------------------------
local function wornBuild(): any
	local w: any = {}
	w.cloud = cloud(V(0, -500, 0), 6, 14)
	w.ring = newG()
	w.drums = {}
	-- 등 뒤의 반달 고리 (위쪽 반원): 북 여섯이 고리에 달려 있다
	local R = 4.2
	for i = 0, 5 do
		local a = math.rad(-75 + i * 30)
		local pos = V(math.sin(a) * R, math.cos(a) * R, 0)
		local cf = CF(pos) * CFrame.Angles(0, math.pi, 0) -- 가죽이 뒤를 본다
		local gr = drum(cf, 0.75, true)
		gr.home = cf
		table.insert(w.drums, gr)
	end
	for i = 0, 13 do
		local a1 = math.rad(-90 + i * (180 / 14))
		local a2 = math.rad(-90 + (i + 1) * (180 / 14))
		local q1 = V(math.sin(a1) * R, math.cos(a1) * R, 0.2)
		local q2 = V(math.sin(a2) * R, math.cos(a2) * R, 0.2)
		addG(w.ring, solid(piece(V(0.22, 0.22, (q2 - q1).Magnitude + 0.1), CFrame.lookAt((q1 + q2) / 2, q2), GOLD, 0, nil), Enum.Material.Foil))
	end
	freezeG(w.ring, CF())
	w.t0 = os.clock()
	w.nextC = 0
	w.nextB = 0
	return w
end
local function wornDrop(w: any)
	cloudOut(w.cloud, 0.6)
	fadeG(w.ring, 0.4)
	for _, gr in ipairs(w.drums) do
		fadeG(gr, 0.4)
	end
end
RunService.Heartbeat:Connect(function()
	for _, pl in ipairs(Players:GetPlayers()) do
		local m = pl.Character
		if m then
			local on = m:GetAttribute("StormForm") == true
			if on and not worn[m] then
				worn[m] = wornBuild()
				cloudIn(worn[m].cloud, 0.6)
			elseif not on and worn[m] then
				wornDrop(worn[m])
				worn[m] = nil
			end
		end
	end
	local now = os.clock()
	for m, w in pairs(worn) do
		local torso = m.Parent and (m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) :: BasePart?
		local head = m.Parent and m:FindFirstChild("Head") :: BasePart?
		if not torso or not head then
			wornDrop(w)
			worn[m] = nil
		else
			local t = now - w.t0
			local sc = math.max(1, head.Size.Y / 1.2)
			-- 구름: 머리 위에서 부드럽게 따라온다
			local want = head.Position + V(0, 11 * sc, 0)
			local cur = w.cloud.base.Position
			if cur.Y < -400 then
				cur = want
			end
			local np = cur:Lerp(want, 0.12)
			placeG(w.cloud, CF(np) * CFrame.Angles(0, t * 0.3, 0))
			-- 등 뒤 북 고리: 등에서 조금 떨어져 숨쉬듯 오르내린다
			local back = torso.CFrame * CF(0, 1.4 * sc + math.sin(t * 2) * 0.15, 1.6 * sc)
			placeG(w.ring, back)
			for _, gr in ipairs(w.drums) do
				placeG(gr, back * gr.home)
			end
			if now >= w.nextC then
				w.nextC = now + 0.35 + math.random() * 0.7
				cloudCrackle(w.cloud)
				-- 몸에 짧은 전기
				local a = torso.Position + V((math.random() - 0.5) * 2.4, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2.4) * sc
				local b = torso.Position + V((math.random() - 0.5) * 2.4, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2.4) * sc
				bolt(a, b, 0.1 * sc, { jag = 0.5, branch = 0, life = 0.1 })
			end
			if now >= w.nextB then
				w.nextB = now + 1.4
				-- 등 뒤의 북이 차례로 하나씩 울린다
				local i = (math.floor(t / 1.4) % #w.drums) + 1
				local gr = w.drums[i]
				if aliveG(gr) and gr.head then
					local h = gr.head :: BasePart
					lit(h)
					local c0 = HIDE
					h.Color = CORE
					task.delay(0.12, function()
						if h.Parent then
							solid(h, Enum.Material.Fabric)
							h.Color = c0
						end
					end)
				end
			end
		end
	end
end)

return StormFx
