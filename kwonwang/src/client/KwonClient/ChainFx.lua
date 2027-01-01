-- 권왕 3.102.8판 ⛓ 극 천쇄권 연출
--   사슬은 실물로: 검은 무쇠 고리를 하나씩 엇갈려 꿴다 (여섯째마다 금 고리). 빛은 하늘의 금 고리 (문) 와 부딪는 불꽃에만
--   금 고리가 열리고 → 사슬이 뻗어 꿰고 → 묶고 조이고 → 감겨 들어간다
--   ForgeFx 의 연출 표 (VFX) 에 이름을 더하므로 서버의 forgeSeq 가 그대로 부른다
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Fx = require(script.Parent:WaitForChild("Fx"))
local ForgeFx = require(script.Parent:WaitForChild("ForgeFx"))

local ChainFx = {}

local K: any = (ForgeFx :: any).kit
local VFX: any = K.VFX
local piece, tween, fadeOut, ground, shake = K.piece, K.tween, K.fadeOut, K.ground, K.shake
local gEmit, bloom, afterimage, camNear = K.gEmit, K.bloom, K.afterimage, K.camNear
local TEX_SPARK, TEX_SMOKE = K.TEX_SPARK, K.TEX_SMOKE

local V = Vector3.new
local CF = CFrame.new
local IRON = Color3.fromRGB(58, 60, 68)
local GOLD = Color3.fromRGB(228, 184, 98)
local GLOW = Color3.fromRGB(255, 214, 140)
local DEEP = Color3.fromRGB(120, 70, 20)
local DUST = Color3.fromRGB(150, 136, 118)
local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball
local FAR = CF(0, -2000, 0)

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
local function flatUp(dir: Vector3): Vector3
	return math.abs(dir.Unit.Y) > 0.95 and V(0, 0, 1) or V(0, 1, 0)
end
local function ease(k: number): number
	return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
end

------------------------------------------------------------------------
-- 묶음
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
	gr.home = cf
	if gr.spin then
		cf = cf * CFrame.Angles(0, 0, (os.clock() - gr.t0) * gr.spin)
	end
	gr.base = cf
	if gr.sub then
		placeG(gr.sub, gr.home)
	end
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
	if gr.sub then
		fadeG(gr.sub, t)
	end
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
local function tweenG(gr: any, from: CFrame, to: CFrame, t: number)
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local k = math.min(1, (os.clock() - t0) / t)
		if not aliveG(gr) then
			conn:Disconnect()
			return
		end
		placeG(gr, from:Lerp(to, ease(k)))
		if k >= 1 then
			conn:Disconnect()
		end
	end)
end

local function clang(at: Vector3, big: boolean?)
	pcall(Fx.sound, "block", big and 0.9 or 0.55, big and 0.6 or 0.85 + math.random() * 0.2, at)
	if big then
		pcall(Fx.sound, "heavy", 0.8, 0.45, at)
	end
end
local function rattle(at: Vector3)
	pcall(Fx.sound, "deflect", 0.5, 0.7 + math.random() * 0.2, at)
end
local function sparks(at: Vector3, n: number, speed: number?)
	gEmit(at, TEX_SPARK, GLOW, GOLD, n, 0.22, speed or 18, 0.35)
end

------------------------------------------------------------------------
-- 사슬 고리: 긴 쪽 둘 · 짧은 쪽 둘 (네 조각). 이웃한 고리는 90도 엇갈린다
------------------------------------------------------------------------
local function linkShape(s: number): ({ Vector3 }, { CFrame })
	local Ls, Ws, th = s, s * 0.56, s * 0.15
	local sizes = { V(th, th, Ls), V(th, th, Ls), V(Ws, th, th), V(Ws, th, th) }
	local rels = { CF(Ws / 2 - th / 2, 0, 0), CF(-Ws / 2 + th / 2, 0, 0), CF(0, 0, Ls / 2 - th / 2), CF(0, 0, -Ls / 2 + th / 2) }
	return sizes, rels
end
local function makeChain(n: number, s: number, goldEvery: number?): any
	local sizes, rels = linkShape(s)
	local ch = { links = {}, s = s, sp = s * 0.7, rels = rels, n = n }
	local ge = goldEvery or 6
	for i = 1, n do
		local gold = ge > 0 and i % ge == 0
		local lk = {}
		for k = 1, 4 do
			local p = piece(sizes[k], FAR, gold and GOLD or IRON, 0)
			solid(p, gold and Enum.Material.Foil or Enum.Material.Metal)
			p.LocalTransparencyModifier = 1
			lk[k] = p
		end
		ch.links[i] = lk
	end
	return ch
end
local function chainAlive(ch: any): boolean
	local l = ch.links[1]
	return l ~= nil and l[1].Parent ~= nil
end
local function setLink(ch: any, i: number, cf: CFrame, show: boolean)
	local lk = ch.links[i]
	local tw = (i % 2 == 0) and CFrame.Angles(0, 0, math.pi / 2) or CFrame.identity
	for k = 1, 4 do
		local p = lk[k]
		if p.Parent then
			if show then
				p.CFrame = cf * tw * ch.rels[k]
			end
			p.LocalTransparencyModifier = show and 0 or 1
		end
	end
end
-- a 에서 b 까지 곧게 (넘치는 고리는 숨긴다). 마지막 고리 자리를 돌려준다
local function layLine(ch: any, a: Vector3, b: Vector3): CFrame
	local d = b - a
	local L = d.Magnitude
	local dir = L > 0.01 and d.Unit or V(0, -1, 0)
	local show = math.min(ch.n, math.floor(L / ch.sp) + 1)
	local last = CF(a)
	for i = 1, ch.n do
		if i <= show then
			local c = a + dir * math.min(L, ch.sp * (i - 0.5))
			last = CFrame.lookAt(c, c + dir, flatUp(dir))
			setLink(ch, i, last, true)
		else
			setLink(ch, i, last, false)
		end
	end
	return CFrame.lookAt(b, b + dir, flatUp(dir))
end
-- 꺾인 줄 (점 목록) 을 따라
local function layPts(ch: any, pts: { Vector3 })
	local seg = 1
	local acc = 0
	local i = 1
	local want = ch.sp * 0.5
	while i <= ch.n do
		local a, b = pts[seg], pts[seg + 1]
		if not b then
			break
		end
		local L = (b - a).Magnitude
		if want - acc <= L then
			local dir = L > 0.001 and (b - a).Unit or V(0, -1, 0)
			local c = a + dir * (want - acc)
			setLink(ch, i, CFrame.lookAt(c, c + dir, flatUp(dir)), true)
			i += 1
			want += ch.sp
		else
			acc += L
			seg += 1
		end
	end
	for j = i, ch.n do
		setLink(ch, j, FAR, false)
	end
end
local function killChain(ch: any, t: number?)
	for _, lk in ipairs(ch.links) do
		for _, p in ipairs(lk) do
			if p.Parent then
				if t and t > 0 then
					fadeOut(p, t)
				else
					p:Destroy()
				end
			end
		end
	end
end
local function circlePts(c: Vector3, r: number, tilt: number, n: number): { Vector3 }
	local pts = {}
	for i = 0, n do
		local a = i / n * math.pi * 2
		local y = math.sin(a * 1 + tilt) * r * 0.12
		table.insert(pts, c + V(math.cos(a) * r, y, math.sin(a) * r))
	end
	return pts
end

-- 사슬 끝의 금 촉: 마름모 두 장이 엇갈린다
local function tipG(s: number): any
	local gr = newG()
	local L = s * 2.6
	addG(gr, solid(piece(V(s * 0.12, s * 1.1, L), CF(0, 0, -L * 0.3) * CFrame.Angles(math.rad(45), 0, 0), GOLD, 0), Enum.Material.Foil))
	addG(gr, solid(piece(V(s * 1.1, s * 0.12, L), CF(0, 0, -L * 0.3) * CFrame.Angles(0, math.rad(45), 0), GOLD, 0), Enum.Material.Foil))
	addG(gr, solid(piece(V(s * 0.5, s * 0.5, s * 0.5), CF(0, 0, s * 0.3), GOLD, 0, BALL), Enum.Material.Foil))
	freezeG(gr, CF())
	placeG(gr, FAR)
	return gr
end

------------------------------------------------------------------------
-- 사슬을 쏜다: grow 초 동안 뻗고 → hold 초 머물고 → back 초 동안 감겨 들어간다
--   from / to 는 Vector3 이거나 자리를 돌려주는 함수 (움직이는 손 · 적을 따라간다)
------------------------------------------------------------------------
local function posOf(x: any): Vector3
	if type(x) == "function" then
		return x()
	end
	return x
end
local function shoot(from: any, to: any, s: number, grow: number, hold: number, opt: any?): any
	local o = opt or {}
	local a0, b0 = posOf(from), posOf(to)
	local L = (b0 - a0).Magnitude + 6
	-- 긴 사슬은 고리를 굵게 (고리 수를 24 안팎으로: 조각이 너무 많아지지 않게)
	s = math.max(s, L / 24 / 0.7)
	local ch = makeChain(math.clamp(math.ceil(L / (s * 0.7)) + 1, 2, 40), s, o.gold)
	local tip = o.tip ~= false and tipG(s) or nil
	local back = o.back or 0.22
	local t0 = os.clock()
	local hitDone = false
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if t > grow + hold + back or not chainAlive(ch) then
			conn:Disconnect()
			killChain(ch, 0.08)
			if tip then
				fadeG(tip, 0.08)
			end
			if o.done then
				pcall(o.done)
			end
			return
		end
		local a, b = posOf(from), posOf(to)
		local k
		if t < grow then
			k = ease(t / grow)
		elseif t < grow + hold then
			k = 1
			if not hitDone then
				hitDone = true
				if o.glint ~= false then
					ChainFx.glint(ch, 0.22)
				end
				if o.hit then
					pcall(o.hit, b)
				end
			end
		else
			k = 1 - ((t - grow - hold) / back) ^ 2
		end
		local e = a:Lerp(b, k)
		local endCf = layLine(ch, a, e)
		if tip then
			placeG(tip, endCf)
		end
	end)
	return ch
end
ChainFx.shoot = shoot

-- 사슬을 따라 금빛이 한 번 훑고 지나간다 (꿴 순간)
function ChainFx.glint(ch: any, dur: number)
	task.spawn(function()
		local n = ch.n
		local per = math.max(1, math.ceil(n / math.max(1, dur * 60)))
		for i = 1, n do
			local lk = ch.links[i]
			if not lk or not lk[1].Parent then
				break
			end
			if lk[1].LocalTransparencyModifier < 1 then
				for _, q in ipairs(lk) do
					local c0, m0 = q.Color, q.Material
					q.Color = GLOW
					q.Material = Enum.Material.Neon
					task.delay(0.09, function()
						if q.Parent then
							q.Color = c0
							q.Material = m0
						end
					end)
				end
			end
			if i % per == 0 then
				task.wait()
			end
		end
	end)
end

-- 묶는다: 몸 둘레에 사슬이 감겨 조인다 (loops 바퀴)
local function bind(p: Vector3, r: number, s: number, life: number, loops: number?)
	local nl = loops or 2
	for h = 1, nl do
		local ch = makeChain(math.ceil(2 * math.pi * r * 1.25 / (s * 0.7)) + 2, s, 5)
		local y = nl == 1 and 0.3 or (h == 1 and -0.7 or 0.9)
		local tilt = math.random() * 6
		local t0 = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - t0
			if t > life or not chainAlive(ch) then
				conn:Disconnect()
				killChain(ch, 0.15)
				return
			end
			local rr = r * (1.25 - 0.35 * ease(t / 0.18))
			layPts(ch, circlePts(p + V(0, y, 0), rr, tilt + t * (h == 1 and 2 or -2), 14))
		end)
	end
	sparks(p, 8, 10)
	clang(p, false)
end
ChainFx.bind = bind

------------------------------------------------------------------------
-- 하늘의 금 고리 (문): 금테 · 안쪽의 가는 빛 고리 · 깊은 금빛 속. cf 의 앞이 고리가 보는 쪽
------------------------------------------------------------------------
local spinning: { [any]: boolean } = {}
local function rimRing(gr: any, cf: CFrame, R: number, w: number, N: number)
	for i = 1, N do
		local a1, a2 = i / N * math.pi * 2, (i + 1) / N * math.pi * 2
		local q1 = V(math.cos(a1) * R, math.sin(a1) * R, 0)
		local q2 = V(math.cos(a2) * R, math.sin(a2) * R, 0)
		addG(gr, solid(piece(V(w * 1.6, w, (q2 - q1).Magnitude + w * 0.4), cf * CFrame.lookAt((q1 + q2) / 2, q2, Vector3.zAxis), GOLD, 0), Enum.Material.Foil))
	end
end
local function portal(cf: CFrame, R: number, life: number, hollow: boolean?): any
	local gr = newG()
	local w = math.max(0.25, R * 0.09)
	-- 바깥 금테 + 금테에 박힌 글 판 (금판 속에 가는 빛 홈)
	rimRing(gr, cf, R, w, math.clamp(math.floor(R * 3), 12, 26))
	local nt = R >= 2.5 and 8 or (R >= 1.5 and 4 or 0)
	for i = 1, nt do
		local a = i / nt * math.pi * 2
		local pos = V(math.cos(a) * (R + w * 1.3), math.sin(a) * (R + w * 1.3), 0)
		local tcf = cf * CFrame.lookAt(pos, pos * 2, Vector3.zAxis)
		addG(gr, solid(piece(V(w * 3, w * 0.5, w * 1.7), tcf, GOLD, 0), Enum.Material.Foil))
		addG(gr, lit(piece(V(w * 1.9, w * 0.62, w * 0.35), tcf, GLOW, 0)))
	end
	local inner = addG(gr, lit(piece(V(0.05, R * 1.8, R * 1.8), cf * CFrame.Angles(0, math.pi / 2, 0), DEEP, hollow and 1 or 0.35, CYL)))
	if not hollow then
		addG(gr, lit(piece(V(0.06, R * 1.55, R * 1.55), cf * CF(0, 0, -0.03) * CFrame.Angles(0, math.pi / 2, 0), GLOW, 0.6, CYL)))
		addG(gr, lit(piece(V(0.07, R * 1.3, R * 1.3), cf * CF(0, 0, -0.06) * CFrame.Angles(0, math.pi / 2, 0), DEEP, 0.2, CYL)))
	end
	local L = Instance.new("PointLight")
	L.Color = GLOW
	L.Range = math.min(50, R * 4)
	L.Brightness = 2.5
	L.Parent = inner
	table.insert(gr.lights, L)
	-- 속에서 금 티끌이 맴돈다
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARK
	e.Color = ColorSequence.new(GLOW, GOLD)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(R * 0.08, 0.12, 0.5)), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Rate = math.clamp(R * 5, 6, 40)
	e.Speed = NumberRange.new(0.3, 1.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Disc
	e.Enabled = not hollow
	e.Parent = inner
	freezeG(gr, cf)
	gr.spin = 0.5
	gr.t0 = os.clock()
	-- 안쪽 고리: 거꾸로 돈다 (가는 금테 · 바퀴살 여섯 · 가운데 작은 테)
	if R >= 1.5 then
		local sub = newG()
		local w2 = w * 0.55
		rimRing(sub, cf * CF(0, 0, 0.08), R * 0.72, w2, 14)
		rimRing(sub, cf * CF(0, 0, 0.08), R * 0.3, w2, 8)
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			local q1 = V(math.cos(a) * R * 0.3, math.sin(a) * R * 0.3, 0.08)
			local q2 = V(math.cos(a) * R * 0.72, math.sin(a) * R * 0.72, 0.08)
			addG(sub, solid(piece(V(w2, w2, (q2 - q1).Magnitude), cf * CFrame.lookAt((q1 + q2) / 2, q2, Vector3.zAxis), GOLD, 0), Enum.Material.Foil))
		end
		freezeG(sub, cf)
		sub.spin = -1.1
		sub.t0 = os.clock()
		gr.sub = sub
	end
	local all = {}
	for _, p in ipairs(gr.parts) do
		table.insert(all, p)
	end
	if gr.sub then
		for _, p in ipairs(gr.sub.parts) do
			table.insert(all, p)
		end
	end
	for _, p in ipairs(all) do
		local a = p.Transparency
		p.Transparency = 1
		tween(p, 0.25, { Transparency = a })
	end
	if cf.Position.Y > -1000 then
		pcall(Fx.ring, cf.Position, GOLD, 0.5, R * 2.8, 0.35, cf.LookVector)
	end
	gr.R = R
	spinning[gr] = true
	if life > 0 then
		task.delay(life, function()
			if aliveG(gr) then
				fadeG(gr, 0.3)
			end
		end)
	end
	return gr
end
RunService.Heartbeat:Connect(function()
	for gr in pairs(spinning) do
		if aliveG(gr) then
			placeG(gr, gr.home)
		else
			spinning[gr] = nil
		end
	end
end)
local function groundPortal(g: Vector3, R: number, life: number): any
	return portal(CFrame.lookAt(g + V(0, 0.15, 0), g + V(0, 5, 0), V(0, 0, 1)), R, life)
end
local function portalFlash(gr: any)
	if not aliveG(gr) then
		return
	end
	for _, l in ipairs(gr.lights) do
		l.Brightness = 7
		tween(l, 0.3, { Brightness = 2.5 })
	end
end

local function darken(at: Vector3, life: number, k: number)
	if not camNear(at, 130) then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Parent = Lighting
	tween(cc, 0.5, { Brightness = -0.08 * k, Contrast = 0.2 * k, Saturation = -0.3 * k, TintColor = Color3.fromRGB(255, 236, 205) })
	task.delay(math.max(0.5, life - 0.5), function()
		tween(cc, 0.5, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
		Debris:AddItem(cc, 0.55)
	end)
end
local ROCK = Color3.fromRGB(96, 88, 80)
local CRACK = Color3.fromRGB(26, 22, 20)
local function cracks(g: Vector3, r: number, n: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local dir = V(math.cos(a), 0, math.sin(a))
		local len = r * (0.45 + math.random() * 0.5)
		local p = g + dir * (len / 2) + V(0, 0.06, 0)
		local c = solid(piece(V(0.3 + math.random() * 0.35, 0.08, len), CFrame.lookAt(p, p + dir), CRACK, 0), Enum.Material.Slate)
		tween(c, 2.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(c, 2.65)
		local q = p + V(0, 0.04, 0)
		local seam = lit(piece(V(0.1, 0.1, len * 0.9), CFrame.lookAt(q, q + dir), GLOW, 0.15))
		fadeOut(seam, 0.7)
	end
end
local function slabs(g: Vector3, r: number, n: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local dir = V(math.cos(a), 0, math.sin(a))
		local pos = ground(g + dir * r * (0.5 + math.random() * 0.15))
		local sz = V(math.min(6, r * 0.3), 0.8, math.min(4.5, r * 0.22)) * (0.8 + math.random() * 0.4)
		local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(math.rad(22 + math.random() * 18), 0, 0) * CF(0, sz.Y * 0.3, 0)
		local sl = solid(piece(sz, cf * CF(0, -1.5, 0), ROCK:Lerp(CRACK, math.random() * 0.3), 0), Enum.Material.Slate)
		tween(sl, 0.12, { CFrame = cf }, Enum.EasingStyle.Back)
		task.delay(1.4 + math.random() * 0.4, function()
			if sl.Parent then
				tween(sl, 0.6, { CFrame = cf * CF(0, -1.6, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(sl, 0.65)
			end
		end)
	end
end
local function impact(g: Vector3, r: number, big: boolean?)
	cracks(g, math.min(r, 30), big and 10 or 5)
	if big then
		slabs(g, math.min(r, 24), 8)
	end
	pcall(Fx.ring, g + V(0, 0.4, 0), GOLD, 1, r * 2, 0.35)
	pcall(Fx.debris, g, big and 14 or 6, big and 36 or 22)
	gEmit(g + V(0, 1, 0), TEX_SMOKE, DUST, DUST, big and 22 or 8, big and 3 or 1.8, big and 22 or 12, 0.9, 0)
	sparks(g + V(0, 1, 0), big and 30 or 10, big and 30 or 18)
	pcall(Fx.flash, g + V(0, 3, 0), GLOW, r * 3, big and 5 or 2.5, 0.2)
	clang(g, big)
	shake(big and 1.6 or 0.6)
end

------------------------------------------------------------------------
-- 맞힐 때: 금 불꽃 몇 점
------------------------------------------------------------------------
function ChainFx.hit(pos: Vector3, big: boolean)
	sparks(pos, big and 12 or 5, big and 20 or 12)
end

local function rootOf(d: any): BasePart?
	return K.rootOf(d.m)
end
local function rootPos(d: any): Vector3
	local r0 = rootOf(d)
	return r0 and r0.Position or (d.from or d.at)
end
local function lookOf(d: any): Vector3
	return K.lookOf(d)
end
-- 손 자리 (움직이는 몸을 따라간다)
local function handFn(d: any, fwd: number?): () -> Vector3
	local r0 = rootOf(d)
	local p0 = rootPos(d)
	local lk = lookOf(d)
	return function()
		if r0 and r0.Parent then
			return r0.Position + r0.CFrame.LookVector * (fwd or 1.6) + V(0, 0.8, 0)
		end
		return p0 + lk * (fwd or 1.6) + V(0, 0.8, 0)
	end
end

------------------------------------------------------------------------
-- 기본 기술
------------------------------------------------------------------------
-- 천쇄 (네 번째 타격): 상대 둘레 땅에 작은 금 고리 셋이 열리고 사슬이 솟아 묶는다
VFX.chainBind = function(d)
	local at = d.at :: Vector3
	local g = ground(at)
	local delay = d.delay or 0.15
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + math.random()
		local gp = ground(g + V(math.cos(a) * 3.5, 0, math.sin(a) * 3.5))
		groundPortal(gp, 1.1, 0.9)
		shoot(gp + V(0, 0.2, 0), at + V(0, 0.6, 0), 0.6, delay, 0.5, { back = 0.25, tip = false })
	end
	task.delay(delay, function()
		bind(at, 1.6, 0.55, 0.7)
	end)
end
-- 쇄창: 손에서 금 촉 사슬이 뻗어 꿰고 감겨 돌아온다
VFX.chainShot = function(d)
	local look = lookOf(d)
	local L = d.length or 28
	local hand = handFn(d)
	local endP = hand() + look * L
	shoot(hand, endP, 0.9, 0.14, 0.12, {
		back = 0.35,
		hit = function(b: Vector3)
			sparks(b, 14, 22)
			clang(b, false)
		end,
	})
	rattle(hand())
	shake(0.4)
end
-- 끌어온 적을 내리친다 (큰 것: 하늘에서 사슬이 내리꽂혀 메다꽂는다)
VFX.chainSlam = function(d)
	local g = ground(d.at :: Vector3)
	if d.big then
		local top = g + V((math.random() - 0.5) * 6, 28, (math.random() - 0.5) * 6)
		portal(CFrame.lookAt(top, g, V(0, 0, 1)), 2.4, 0.7)
		shoot(top, g + V(0, 0.5, 0), 0.9, 0.1, 0.25, { back = 0.25 })
		task.delay(0.1, function()
			impact(g, d.radius or 8, true)
		end)
	else
		impact(g, d.radius or 8, false)
	end
end
-- 쇄보: 앞에 사슬을 걸고 당겨 날아간다
VFX.chainDash = function(d)
	local at = d.at :: Vector3
	local look = lookOf(d)
	local L = d.length or 22
	local start = d.big and (at + look * L) or (at - look * L)
	local dir = (at - start).Magnitude > 0.1 and (at - start).Unit or look
	local anchor = ground(at + dir * 4) + V(0, 1.5, 0)
	groundPortal(ground(anchor), 1.6, 0.6)
	shoot(start + V(0, 2, 0), anchor, 0.8, 0.06, 0.12, { back = 0.2, hit = function(b: Vector3)
		sparks(b, 12, 20)
	end })
	afterimage(d.m, nil, 0.35, GOLD)
	rattle(at)
	clang(anchor, d.big == true)
	shake(0.5)
end
-- 지나간 길에서 사슬이 채찍처럼 튀어 오른다
VFX.chainLate = function(d)
	local a = d.at :: Vector3
	local look = lookOf(d)
	local L = d.length or 22
	local right = V(-look.Z, 0, look.X)
	for i = 0, 4 do
		task.delay(i * 0.035, function()
			local g = ground(a + look * (L * i / 4))
			local side = (i % 2 == 0) and 1 or -1
			shoot(g + right * side * 2, g + right * -side * 3 + V(0, 5, 0) + look * 2, 0.55, 0.08, 0.08, { back = 0.15, tip = false })
			sparks(g + V(0, 0.5, 0), 5, 10)
		end)
	end
end
-- 멈춘 자리에서 사슬 여덟이 사방으로 튄다
VFX.chainBurst = function(d)
	local c = d.at :: Vector3
	local r = d.radius or 11
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + math.random() * 0.3
		local tip = c + V(math.cos(a) * r, (math.random() - 0.3) * 3, math.sin(a) * r)
		shoot(c + V(0, 1, 0), tip, 0.6, 0.1, 0.1, { back = 0.2 })
	end
	impact(ground(c), r, false)
end

-- 천쇄진: 둘레 땅에 금 고리 여덟이 열리고 사슬이 솟아 머리 위 한 점에 모인다
local cageOf: { [any]: any } = {}
VFX.chainCage = function(d)
	local c = ground(d.at :: Vector3)
	local r = (d.radius or 22) * 0.85
	local life = d.life or 1.7
	local list = {}
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local gp = ground(c + V(math.cos(a) * r, 0, math.sin(a) * r))
		local pg = groundPortal(gp, 2, life)
		table.insert(list, pg)
		task.delay(i * 0.02, function()
			shoot(gp + V(0, 0.3, 0), c + V(math.cos(a) * 2, 9, math.sin(a) * 2), 0.85, 0.22, life - 0.3, { back = 0.25, tip = false })
		end)
		pcall(Fx.debris, gp, 3, 14)
	end
	cageOf[d.m or "?"] = { portals = list, c = c, r = r }
	rattle(c)
	pcall(Fx.sound, "heavy", 0.7, 0.55, c)
	shake(0.6)
	task.delay(life + 0.1, function()
		if cageOf[d.m or "?"] and cageOf[d.m or "?"].portals == list then
			cageOf[d.m or "?"] = nil
		end
	end)
end
-- 사슬이 조인다: 고리가 번쩍이고 둘레의 몇 자리가 묶인다 (마지막: 가운데로 끌어당겨 짓누른다)
VFX.chainTighten = function(d)
	local c = ground(d.at :: Vector3)
	local r = d.radius or 22
	local cg = cageOf[d.m or "?"]
	if cg then
		for _, pg in ipairs(cg.portals) do
			portalFlash(pg)
		end
	end
	for _ = 1, d.big and 6 or 3 do
		local a = math.random() * math.pi * 2
		local rr = r * (0.3 + math.random() * 0.55)
		bind(ground(c + V(math.cos(a) * rr, 0, math.sin(a) * rr)) + V(0, 2, 0), 1.8, 0.7, 0.5, 1)
	end
	pcall(Fx.ring, c + V(0, 0.4, 0), GOLD, r * 2, 2, 0.35)
	rattle(c)
	if d.big then
		task.delay(0.1, function()
			local top = c + V(0, 26, 0)
			portal(CFrame.lookAt(top, c, V(0, 0, 1)), 4, 0.8)
			shoot(top, c + V(0, 0.5, 0), 1.3, 0.1, 0.3, { back = 0.3 })
			task.delay(0.1, function()
				impact(c, r, true)
				bloom(0.8, 0.4)
			end)
		end)
	else
		shake(0.6)
	end
end

-- 천라지망: 하늘에 금 고리가 줄지어 열린다
local skyOf: { [any]: any } = {}
VFX.chainSky = function(d)
	local c = ground(d.at :: Vector3)
	local life = d.life or 3
	local R = math.min(34, (d.radius or 40) * 0.7)
	local H = 40
	local list = {}
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = c + V(math.cos(a) * R, H + math.sin(a * 3) * 3, math.sin(a) * R)
		task.delay(i * 0.04, function()
			table.insert(list, portal(CFrame.lookAt(p, c + V(0, 0, 0), V(0, 1, 0)), 3, life))
		end)
	end
	local mid = portal(CFrame.lookAt(c + V(0, H + 8, 0), c, V(0, 0, 1)), 7, life)
	if not d.noTitle and camNear(c, 160) and K.domainTitle then
		pcall(K.domainTitle, "천라지망", "하늘의 그물은 성기어도 놓치는 것이 없다", 2.2)
	end
	skyOf[d.m or "?"] = { list = list, mid = mid, c = c }
	darken(c, life + 0.3, 1)
	pcall(Fx.ring, c + V(0, 0.4, 0), GOLD, 4, R * 2.6, 0.8)
	rattle(c)
	shake(0.5)
	task.delay(life + 0.1, function()
		local sk = skyOf[d.m or "?"]
		if sk and sk.mid == mid then
			skyOf[d.m or "?"] = nil
		end
	end)
end
-- 적 하나를 꿴다 (하늘의 고리가 있으면 그 고리에서)
VFX.chainStrike = function(d)
	local at = d.at :: Vector3
	local g = ground(at)
	local sk = skyOf[d.m or "?"]
	local top: Vector3
	if sk and #sk.list > 0 then
		local pg = sk.list[math.random(1, #sk.list)]
		if aliveG(pg) then
			top = pg.base.Position
			portalFlash(pg)
		else
			top = g + V(0, 36, 0)
		end
	else
		top = g + V((math.random() - 0.5) * 12, 32, (math.random() - 0.5) * 12)
		portal(CFrame.lookAt(top, g, V(0, 0, 1)), 2, 0.6)
	end
	shoot(top, at + V(0, 0.4, 0), d.big and 1.1 or 0.85, 0.12, 0.35, { back = 0.22, hit = function(b: Vector3)
		bind(b, 1.7, 0.7, 0.45, 1)
		sparks(b, 12, 18)
	end })
end
-- 그물이 내려 덮고 조인다
VFX.chainNet = function(d)
	local c = ground(d.at :: Vector3)
	local r = d.radius or 40
	local sk = skyOf[d.m or "?"]
	local tops = {}
	if sk then
		for _, pg in ipairs(sk.list) do
			if aliveG(pg) then
				table.insert(tops, pg.base.Position)
				portalFlash(pg)
			end
		end
	end
	if #tops == 0 then
		for i = 1, 10 do
			local a = i / 10 * math.pi * 2
			table.insert(tops, c + V(math.cos(a) * r * 0.6, 38, math.sin(a) * r * 0.6))
		end
	end
	-- 고리마다 사슬 둘이 땅으로 내리꽂혀 그물의 살이 된다
	for i, tp in ipairs(tops) do
		local a = i / #tops * math.pi * 2
		local g1 = ground(c + V(math.cos(a) * r * 0.9, 0, math.sin(a) * r * 0.9))
		local g2 = ground(c + V(math.cos(a + 0.35) * r * 0.45, 0, math.sin(a + 0.35) * r * 0.45))
		shoot(tp, (i % 2 == 0) and g1 or g2, 1.2, 0.12, 0.5, { back = 0.3, tip = false })
	end
	-- 땅에 그물 고리 둘이 조여 든다
	task.delay(0.15, function()
		for h = 1, 1 do
			local ls = 2.2
			local ch = makeChain(math.ceil(2 * math.pi * r * 0.6 / (ls * 0.7)) + 2, ls, 4)
			local t0 = os.clock()
			local conn
			conn = RunService.Heartbeat:Connect(function()
				local t = os.clock() - t0
				if t > 0.8 or not chainAlive(ch) then
					conn:Disconnect()
					killChain(ch, 0.2)
					return
				end
				local rr = r * 0.6 * (1 - 0.55 * ease(t / 0.35))
				layPts(ch, circlePts(c + V(0, 1 + h, 0), rr, t * 2, 28))
			end)
		end
		impact(c, r, true)
		pcall(Fx.flash, c + V(0, 8, 0), GLOW, 140, 8, 0.35)
		pcall(Fx.ring, c + V(0, 0.5, 0), GOLD, r * 2.6, 4, 0.5)
		gEmit(c + V(0, 2, 0), TEX_SPARK, GLOW, GOLD, 80, 0.4, 46, 0.7)
		bloom(1.6, 0.7)
		shake(2.2)
	end)
end

------------------------------------------------------------------------
-- 천쇄화
------------------------------------------------------------------------
VFX.chainRise = function(d)
	local c = ground(d.at :: Vector3)
	local r0 = rootOf(d)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local gp = ground(c + V(math.cos(a) * 9, 0, math.sin(a) * 9))
		groundPortal(gp, 1.8, 1.1)
		task.delay(i * 0.03, function()
			shoot(gp + V(0, 0.3, 0), function()
				return (r0 and r0.Parent and r0.Position or c + V(0, 3, 0)) + V(0, 0.5, 0)
			end, 0.7, 0.16, 0.45, { back = 0.3, tip = false })
		end)
	end
	task.delay(0.2, function()
		local p = r0 and r0.Parent and r0.Position or c + V(0, 3, 0)
		bind(p, 2, 0.6, 0.5)
	end)
	task.delay(0.75, function()
		impact(c, 20, true)
		pcall(Fx.flash, c + V(0, 6, 0), GLOW, 110, 7, 0.4)
		bloom(1.2, 0.6)
	end)
	local me = Players.LocalPlayer
	if me and typeof(d.m) == "Instance" and me.Character == d.m then
		darken(c, math.max(2, (d.life or 20) - 0.3), 0.45)
	end
end
-- 천쇄화의 사슬: 등 뒤 금 고리에서 적에게
local worn: { [Model]: any } = {}
VFX.chainFormHit = function(d)
	local at = d.at :: Vector3
	local w = typeof(d.m) == "Instance" and worn[d.m :: Model]
	local from: any
	if w and aliveG(w.ring) then
		local ring = w.ring
		from = function()
			return ring.base.Position
		end
		portalFlash(ring)
	else
		from = rootPos(d) + V(0, 4, 0)
	end
	shoot(from, at + V(0, 0.5, 0), 0.7, 0.2, 0.55, { back = 0.3, hit = function(b: Vector3)
		bind(b, 1.7, 0.6, 0.6)
		groundPortal(ground(b), 2.4, 0.7)
	end })
	rattle(at)
end
-- 유성추: 고리에서 집채만 한 쇠추를 꺼내 머리 위에서 돌린다
local hammerOf: { [any]: any } = {}
local function hammerG(R: number): any
	local gr = newG()
	addG(gr, solid(piece(V(R * 2, R * 2, R * 2), CF(), IRON, 0, BALL), Enum.Material.Metal))
	addG(gr, solid(piece(V(R * 0.22, R * 2.08, R * 2.08), CF() * CFrame.Angles(0, 0, 0), GOLD, 0, CYL), Enum.Material.Foil))
	addG(gr, solid(piece(V(R * 0.22, R * 2.08, R * 2.08), CF() * CFrame.Angles(0, math.pi / 2, 0), GOLD, 0, CYL), Enum.Material.Foil))
	-- 굵은 쇠 가시 여섯 (사방)
	local dirs = { V(1, 0, 0), V(-1, 0, 0), V(0, 1, 0), V(0, -1, 0), V(0, 0, 1), V(0, 0, -1) }
	for _, dv in ipairs(dirs) do
		local p = dv * R * 1.05
		addG(gr, solid(piece(V(R * 0.45, R * 0.45, R * 0.6), CFrame.lookAt(p, p + dv, flatUp(dv)) * CFrame.Angles(0, 0, math.rad(45)), IRON, 0), Enum.Material.Metal))
	end
	-- 사슬 고리 (꼭지)
	addG(gr, solid(piece(V(R * 0.3, R * 0.7, R * 0.7), CF(0, 0, R * 1.05) * CFrame.Angles(0, math.pi / 2, 0), GOLD, 0, CYL), Enum.Material.Foil))
	-- 휘두를 때 뒤로 끌리는 금빛 자취
	local ball = gr.parts[1]
	local a0 = Instance.new("Attachment")
	a0.Position = V(0, R * 0.95, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = V(0, -R * 0.95, 0)
	a1.Parent = ball
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.25
	tr.Color = ColorSequence.new(GLOW, GOLD)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	tr.LightEmission = 0.7
	tr.FaceCamera = true
	tr.Parent = ball
	freezeG(gr, CF())
	return gr
end
VFX.chainHammerCharge = function(d)
	local r0 = rootOf(d)
	local p0 = rootPos(d)
	local life = d.life or 0.9
	local R = 3.2
	local gr = hammerG(R)
	local hand = function()
		local rp = r0 and r0.Parent and r0.Position or p0
		return rp + V(0, 3.5, 0)
	end
	local top = hand() + V(0, 14, 0)
	local pg = portal(CFrame.lookAt(top, top - V(0, 1, 0), V(0, 0, 1)), 4, life + 0.2)
	portalFlash(pg)
	local ch = makeChain(26, 0.9, 5)
	local st: any = { gr = gr, ch = ch, t0 = os.clock(), thrown = false }
	hammerOf[d.m or "?"] = st
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - st.t0
		if st.thrown or t > life + 0.6 or not aliveG(gr) then
			conn:Disconnect()
			if not st.thrown then
				fadeG(gr, 0.3)
				killChain(ch, 0.3)
			end
			return
		end
		local h = hand()
		local ball: Vector3
		if t < 0.3 then
			-- 고리에서 떨어져 손으로
			ball = top:Lerp(h + V(0, 6, 0), ease(t / 0.3))
		else
			local a = (t - 0.3) * (6 + t * 6)
			ball = h + V(math.cos(a) * 9, 5 + math.sin(a * 0.5), math.sin(a) * 9)
		end
		st.ball = ball
		placeG(gr, CFrame.lookAt(ball, h) * CFrame.Angles(t * 3, 0, 0))
		layLine(ch, h, ball)
		if math.random() < 0.15 then
			rattle(ball)
		end
	end)
	shake(0.5)
end
VFX.chainHammer = function(d)
	local key = d.m or "?"
	local st = hammerOf[key]
	hammerOf[key] = nil
	local look = lookOf(d)
	local L = d.length or 44
	local base = (d.from or d.at) :: Vector3
	local endP = ground(base + look * L)
	local r0 = rootOf(d)
	local hand = function()
		return (r0 and r0.Parent and r0.Position or base) + V(0, 3.5, 0)
	end
	local gr = st and st.gr or hammerG(3.2)
	if st then
		st.thrown = true
		killChain(st.ch)
	end
	local ch = makeChain(math.ceil((L + 16) / (1.5 * 0.7)), 1.5, 5)
	local from = st and st.ball or (hand() + V(0, 8, 0))
	local t0 = os.clock()
	local landed = false
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		local k = math.min(1, t / 0.2)
		local arc = math.sin(k * math.pi) * 10
		local ball = from:Lerp(endP + V(0, 3.2, 0), k * k) + V(0, arc, 0)
		if aliveG(gr) then
			placeG(gr, CFrame.lookAt(ball, ball + look) * CFrame.Angles(t * 8, 0, 0))
		end
		if chainAlive(ch) then
			layLine(ch, hand(), ball)
		end
		if k >= 1 and not landed then
			landed = true
			impact(endP, 16, true)
			pcall(Fx.flash, endP + V(0, 4, 0), GLOW, 80, 6, 0.3)
			bloom(1.2, 0.5)
			-- 끌린 줄을 따라 땅이 갈라진다
			for i = 1, 7 do
				task.delay(i * 0.025, function()
					local g = ground(base + look * (L * i / 8))
					pcall(Fx.debris, g, 4, 18)
					gEmit(g + V(0, 0.5, 0), TEX_SMOKE, DUST, DUST, 5, 2, 10, 0.8, 0)
					pcall(Fx.ring, g + V(0, 0.4, 0), GOLD, 1, 7, 0.3)
				end)
			end
			shake(2)
		end
		if t > 0.75 then
			conn:Disconnect()
			fadeG(gr, 0.35)
			killChain(ch, 0.25)
		end
	end)
end
-- 구천쇄옥: 하늘에서 아홉 겹 금 고리가 내려와 탑처럼 쌓이고, 고리를 잇는 사슬이 옥의 창살이 된다
local prisonOf: { [any]: any } = {}
VFX.chainGod = function(d)
	local c = ground(d.at :: Vector3)
	local life = d.life or 3
	VFX.chainSky({ at = d.at, m = d.m, life = life, radius = 50, noTitle = true })
	if camNear(c, 160) and K.domainTitle then
		pcall(K.domainTitle, "구천쇄옥", "아홉 하늘이 내려와 옥이 된다", 2.4)
	end
	darken(c, life + 0.3, 1.2)
	local rings = {}
	for i = 1, 9 do
		local R = 30 - i * 2
		local y = 3 + i * 4.2
		local to = CFrame.lookAt(c + V(0, y, 0), c + V(0, y + 1, 0), V(0, 0, 1))
		task.delay(i * 0.06, function()
			local pg = portal(to + V(0, 50, 0), R, life + 0.2, true)
			tweenG(pg, to + V(0, 50, 0), to, 0.55)
			table.insert(rings, pg)
		end)
	end
	-- 창살: 땅에서 맨 위 고리까지 사슬 열둘
	task.delay(0.8, function()
		for i = 1, 12 do
			local a = i / 12 * math.pi * 2
			local g = ground(c + V(math.cos(a) * 28, 0, math.sin(a) * 28))
			local tp = c + V(math.cos(a) * 12, 3 + 9 * 4.2, math.sin(a) * 12)
			shoot(g + V(0, 0.2, 0), tp, 0.9, 0.25, life - 1.0, { back = 0.2, tip = false })
		end
		rattle(c)
		pcall(Fx.sound, "heavy", 0.9, 0.4, c)
		shake(1)
	end)
	prisonOf[d.m or "?"] = rings
	task.delay(life + 0.3, function()
		if prisonOf[d.m or "?"] == rings then
			prisonOf[d.m or "?"] = nil
		end
	end)
end
VFX.chainEnd = function(d)
	local c = ground(d.at :: Vector3)
	local rings = prisonOf[d.m or "?"]
	if rings then
		-- 고리가 한꺼번에 가운데로 내려앉는다
		for _, pg in ipairs(rings) do
			if aliveG(pg) then
				local b = pg.home or pg.base
				tweenG(pg, b, CFrame.lookAt(c + V(0, 1, 0), c + V(0, 2, 0), V(0, 0, 1)), 0.2)
				task.delay(0.22, function()
					fadeG(pg, 0.3)
				end)
			end
		end
	end
	task.delay(0.15, function()
		VFX.chainNet({ at = d.at, m = d.m, radius = d.radius or 50 })
	end)
end

------------------------------------------------------------------------
-- 천쇄화 동안: 등 뒤에 금 고리가 열려 있고 사슬 넷이 흘러나와 출렁인다
------------------------------------------------------------------------
local function wornBuild(): any
	local w: any = {}
	w.ring = portal(FAR, 2.1, 0)
	w.chains = {}
	for i = 1, 4 do
		w.chains[i] = makeChain(9, 0.55, 4)
		w.tips = w.tips or {}
		w.tips[i] = tipG(0.55)
	end
	w.t0 = os.clock()
	return w
end
local function wornDrop(w: any)
	fadeG(w.ring, 0.4)
	for _, tp in ipairs(w.tips or {}) do
		fadeG(tp, 0.3)
	end
	for _, ch in ipairs(w.chains) do
		killChain(ch, 0.3)
	end
end
RunService.Heartbeat:Connect(function()
	for _, pl in ipairs(Players:GetPlayers()) do
		local m = pl.Character
		if m then
			local on = m:GetAttribute("ChainForm") == true
			if on and not worn[m] then
				worn[m] = wornBuild()
			elseif not on and worn[m] then
				wornDrop(worn[m])
				worn[m] = nil
			end
		end
	end
	local now = os.clock()
	for m, w in pairs(worn) do
		local torso = m.Parent and (m:FindFirstChild("UpperTorso") or m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if not torso then
			wornDrop(w)
			worn[m] = nil
		else
			local t = now - w.t0
			local sc = math.max(1, torso.Size.Y / 1.6)
			-- 고리: 등에서 조금 떨어져, 뒤를 보고 천천히 돈다
			local cf = torso.CFrame * CF(0, 0.9 * sc, 1.9 * sc) * CFrame.Angles(0, math.pi, t * 0.6)
			placeG(w.ring, cf)
			for i, ch in ipairs(w.chains) do
				local a = i / 4 * math.pi * 2 + t * 0.6
				local start = cf * V(math.cos(a) * 1.6, math.sin(a) * 1.6, 0.1)
				local out = (cf.RightVector * math.cos(a) + cf.UpVector * math.sin(a)).Unit
				local back = cf.LookVector -- 고리가 보는 쪽 (등 뒤)
				local pts = { start }
				for j = 1, 6 do
					local u = j / 6
					local sway = math.sin(t * 2.2 + i * 1.7 + u * 3) * 0.7 * u
					table.insert(pts, start + out * u * 2.4 * sc + back * u * 1.2 * sc + V(0, -u * u * 3.6 * sc + sway, 0) + cf.RightVector * sway * 0.5)
				end
				layPts(ch, pts)
				local tp = w.tips and w.tips[i]
				if tp then
					local e1, e0 = pts[#pts], pts[#pts - 1]
					local dv = (e1 - e0).Magnitude > 0.01 and (e1 - e0).Unit or V(0, -1, 0)
					placeG(tp, CFrame.lookAt(e1, e1 + dv, flatUp(dv)))
				end
			end
		end
	end
end)

return ChainFx
