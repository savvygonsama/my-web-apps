-- 권왕: 오의 연출 (권법마다 전혀 다른 종류)
--   혈마: 등 뒤로 솟는 거대한 악마의 허상     무영: 적마다 나타나는 그림자 분신
--   천룡: 땅을 뚫고 나와 날아다니는 진짜 용     금강: 내 몸이 금빛 거인이 된다
--   태허: 발밑이 호수가 되는 소용돌이와 물기둥   매화: 세상이 멈춘 듯한 일순의 베기
--   벽력: 몸이 번개가 되어 튀어 다닌다          취권: 불덩이가 되어 튕겨 다닌다
--   무극: 빛깔이 뒤집히고 하늘에 눈이 열린다     삼재: 모았다가 단 한 번의 주먹
--   천제: 하늘의 문과 빛의 검 비                파천: 하늘에 뜬 검은 해가 모두를 빨아올린다
--   풍신: 앞으로 나아가는 거대한 회오리          태초: 세상이 멈춰 별바다가 되고 유리처럼 깨진다
--   일월: 하늘이 밤이 되고 해와 달이 떠서 겹친다 (일식), 검은 해의 빛살이 꿰뚫고 새벽처럼 터진다
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Anim = require(script.Parent:WaitForChild("Anim"))

local Ults = {}
local hooks: any = {}

function Ults.init(h: any)
	hooks = h
end

local folder = Instance.new("Folder")
folder.Name = "KwonUlts"
folder.Parent = workspace

local Energy = require(script.Parent:WaitForChild("Energy"))
local function piece(size: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?, transparency: number?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	if shape then
		p.Shape = shape
	end
	p.Transparency = transparency or 0
	p.Parent = folder
	Energy.apply(p)
	return p
end
local function tween(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
local function fade(p: Instance, after: number, life: number)
	task.delay(after, function()
		if p.Parent then
			tween(p, life, { Transparency = 1 })
		end
	end)
	Debris:AddItem(p, after + life + 0.05)
end
local function rootOf(m: Model?): BasePart?
	local r = m and m:FindFirstChild("HumanoidRootPart")
	return (r and r:IsA("BasePart")) and r or nil
end
local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end
local function styleColors(id: any): (Color3, Color3)
	local s = type(id) == "string" and Config.STYLE_BY_ID[id]
	return s and s.color or Color3.new(1, 1, 1), s and s.color2 or Color3.new(1, 1, 1)
end
local function near(at: Vector3, r: number): boolean
	local me = Players.LocalPlayer.Character
	local root = rootOf(me)
	return root ~= nil and (root.Position - at).Magnitude < r
end
-- 크게 흔들리는 순간: 불티·빛·흙먼지·돌 조각을 흔들림 세기만큼 (모든 오의가 함께 쓴다)
local function boom(at: Vector3, power: number)
	if power >= 1.1 then
		Fx.impact(at, Color3.fromRGB(255, 236, 205), math.clamp(power - 0.3, 0.8, 2.6))
	else
		Fx.burst("spark", at, Color3.fromRGB(255, 236, 205), 8, 1)
	end
end
-- 화면 빛깔을 잠깐 바꾼다 (흑백, 뒤집힘, 어둠)
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "KwonUltGrade"
grade.Parent = Lighting
local function colorGrade(sat: number, contrast: number, bright: number, tintColor: Color3, hold: number)
	grade.Saturation = sat
	grade.Contrast = contrast
	grade.Brightness = bright
	grade.TintColor = tintColor
	task.delay(hold, function()
		tween(grade, 0.4, { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	end)
end

------------------------------------------------------------------------
-- 허상 몸 (관절이 있어 몸동작을 그대로 쓴다)
------------------------------------------------------------------------
local RIG = {
	{ "LowerTorso", Vector3.new(2, 0.4, 1), Vector3.new(0, -0.8, 0), "HumanoidRootPart", "Root", Vector3.new(0, -0.8, 0) },
	{ "UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 0.2, 0), "LowerTorso", "Waist", Vector3.new(0, -0.6, 0) },
	{ "Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), "UpperTorso", "Neck", Vector3.new(0, 1.0, 0) },
	{ "RightUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(1.5, 0.4, 0), "UpperTorso", "RightShoulder", Vector3.new(1.5, 0.8, 0) },
	{ "RightLowerArm", Vector3.new(1, 0.95, 1), Vector3.new(1.5, -0.675, 0), "RightUpperArm", "RightElbow", Vector3.new(1.5, -0.2, 0) },
	{ "RightHand", Vector3.new(1, 0.3, 1), Vector3.new(1.5, -1.3, 0), "RightLowerArm", "RightWrist", Vector3.new(1.5, -1.15, 0) },
	{ "LeftUpperArm", Vector3.new(1, 1.2, 1), Vector3.new(-1.5, 0.4, 0), "UpperTorso", "LeftShoulder", Vector3.new(-1.5, 0.8, 0) },
	{ "LeftLowerArm", Vector3.new(1, 0.95, 1), Vector3.new(-1.5, -0.675, 0), "LeftUpperArm", "LeftElbow", Vector3.new(-1.5, -0.2, 0) },
	{ "LeftHand", Vector3.new(1, 0.3, 1), Vector3.new(-1.5, -1.3, 0), "LeftLowerArm", "LeftWrist", Vector3.new(-1.5, -1.15, 0) },
	{ "RightUpperLeg", Vector3.new(1, 1.1, 1), Vector3.new(0.5, -1.55, 0), "LowerTorso", "RightHip", Vector3.new(0.5, -1.0, 0) },
	{ "RightLowerLeg", Vector3.new(1, 0.7, 1), Vector3.new(0.5, -2.45, 0), "RightUpperLeg", "RightKnee", Vector3.new(0.5, -2.1, 0) },
	{ "RightFoot", Vector3.new(1, 0.2, 1.1), Vector3.new(0.5, -2.9, -0.05), "RightLowerLeg", "RightAnkle", Vector3.new(0.5, -2.8, 0) },
	{ "LeftUpperLeg", Vector3.new(1, 1.1, 1), Vector3.new(-0.5, -1.55, 0), "LowerTorso", "LeftHip", Vector3.new(-0.5, -1.0, 0) },
	{ "LeftLowerLeg", Vector3.new(1, 0.7, 1), Vector3.new(-0.5, -2.45, 0), "LeftUpperLeg", "LeftKnee", Vector3.new(-0.5, -2.1, 0) },
	{ "LeftFoot", Vector3.new(1, 0.2, 1.1), Vector3.new(-0.5, -2.9, -0.05), "LeftLowerLeg", "LeftAnkle", Vector3.new(-0.5, -2.8, 0) },
}

-- 허상 하나: s배 크기, 빛깔과 재질, 붙은 장식(뿔·날개·눈 ...)은 add로
local function spirit(s: number, color: Color3, material: Enum.Material, trans: number, styleId: string, cf: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "KwonSpirit"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * s
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.Parent = model
	model.PrimaryPart = root
	local parts: { [string]: BasePart } = { HumanoidRootPart = root }
	for _, r in ipairs(RIG) do
		local name, size, center, parentName, jointName, joint = r[1], r[2], r[3], r[4], r[5], r[6]
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.CFrame = CFrame.new(center * s)
		p.Color = color
		p.Material = material
		p.Transparency = trans
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		if name == "Head" then
			p.Shape = Enum.PartType.Ball
		end
		p.Parent = model
		parts[name] = p
		local parent = parts[parentName]
		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = parent
		m.Part1 = p
		local j = joint * s
		m.C0 = CFrame.new(j - parent.Position)
		m.C1 = CFrame.new(j - center * s)
		m.Parent = p
	end
	model:SetAttribute("Style", styleId)
	model:SetAttribute("Master", true) -- 가만히 있어도 딴짓하지 않게
	model:PivotTo(cf)
	model.Parent = folder
	return model
end
-- 허상에 장식 붙이기 (몸 부위에 용접)
local function attach(model: Model, partName: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, trans: number?): Part?
	local base = model:FindFirstChild(partName)
	if not base or not base:IsA("BasePart") then
		return nil
	end
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Neon
	if shape then
		p.Shape = shape
	end
	p.Transparency = trans or 0
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.CFrame = base.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end
local function vanish(model: Model, after: number, life: number)
	task.delay(after, function()
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				tween(d, life, { Transparency = 1 })
			end
		end
	end)
	Debris:AddItem(model, after + life + 0.1)
end
local function rise(model: Model, from: CFrame, to: CFrame, time: number)
	local root = model.PrimaryPart
	if not root then
		return
	end
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - start) / time, 0, 1)
		k = 1 - (1 - k) ^ 3
		if model.Parent then
			model:PivotTo(from:Lerp(to, k))
		end
		if k >= 1 or not model.Parent then
			conn:Disconnect()
		end
	end)
end

------------------------------------------------------------------------
-- 혈마의 허상: 뿔, 날개, 빛나는 눈, 손톱. 등 뒤에서 솟아 적을 찢는다
------------------------------------------------------------------------
local demons: { [Model]: Model } = {}
local function demonSummon(caster: Model, dur: number, styleId: string, scale: number?)
	local r = rootOf(caster)
	if not r then
		return
	end
	local look = flat(r.CFrame.LookVector)
	local s = 4.4 * (scale or 1)
	local base = r.Position - look * 8
	local to = CFrame.lookAt(base + Vector3.new(0, 2.6 * s - 2.5, 0), base + Vector3.new(0, 2.6 * s - 2.5, 0) + look)
	local from = to - Vector3.new(0, 3 * s, 0)
	local d = spirit(s, (styleColors(styleId)):Lerp(Color3.new(0, 0, 0), 0.5), Enum.Material.Neon, 0.35, styleId, from)
	local red, gold = Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 220, 90)
	for _, x in ipairs({ -1, 1 }) do
		-- 휘어진 뿔 두 마디
		attach(d, "Head", Vector3.new(0.5, 1.6, 0.5) * s * 0.5, CFrame.new(x * 0.35 * s, 0.55 * s, 0) * CFrame.Angles(0, 0, x * math.rad(-35)), Color3.fromRGB(30, 0, 0), Enum.Material.SmoothPlastic)
		attach(d, "Head", Vector3.new(0.35, 1.2, 0.35) * s * 0.5, CFrame.new(x * 0.62 * s, 1.0 * s, 0.1 * s) * CFrame.Angles(math.rad(20), 0, x * math.rad(-5)), Color3.fromRGB(30, 0, 0), Enum.Material.SmoothPlastic)
		-- 빛나는 눈
		attach(d, "Head", Vector3.new(0.22, 0.1, 0.05) * s, CFrame.new(x * 0.2 * s, 0.08 * s, -0.55 * s), gold, Enum.Material.Neon)
		-- 박쥐 날개 (세 겹)
		for k = 0, 2 do
			attach(d, "UpperTorso", Vector3.new(0.1, 1.6 - k * 0.3, 3.2 - k * 0.6) * s, CFrame.new(x * (1.3 + k * 0.9) * s, (0.6 - k * 0.35) * s, 0.7 * s) * CFrame.Angles(math.rad(10), x * math.rad(70 - k * 8), x * math.rad(-20 - k * 10)), Color3.fromRGB(60, 0, 5), Enum.Material.Neon, nil, 0.3)
		end
	end
	for _, side in ipairs({ "RightHand", "LeftHand" }) do
		for k = -1, 1 do
			attach(d, side, Vector3.new(0.15, 1.1, 0.15) * s, CFrame.new(k * 0.3 * s, -0.55 * s, -0.2 * s) * CFrame.Angles(math.rad(-20), 0, 0), red, Enum.Material.Neon)
		end
	end
	local core = attach(d, "UpperTorso", Vector3.new(0.6, 0.6, 0.6) * s, CFrame.new(0, 0.2 * s, -0.45 * s), red, Enum.Material.Neon, Enum.PartType.Ball)
	if core then
		local l = Instance.new("PointLight")
		l.Color = red
		l.Range = 40
		l.Brightness = 4
		l.Parent = core
	end
	rise(d, from, to, 0.6)
	Fx.ring(base - Vector3.new(0, 2.4, 0), red, 4, 46, 0.7)
	Fx.text(base + Vector3.new(0, 3 * s, 0), "혈마 강림", red, 44, 1.2)
	task.delay(0.65, function()
		Anim.play(d, "blood_spread", 0.8)
	end)
	demons[caster] = d
	-- 솟은 뒤에는 주인의 등 뒤를 따라다닌다
	local following = false
	task.delay(0.65, function()
		following = true
	end)
	local followConn: RBXScriptConnection
	followConn = RunService.RenderStepped:Connect(function(dt)
		local rr = rootOf(caster)
		if not d.Parent or not rr or demons[caster] ~= d then
			followConn:Disconnect()
			return
		end
		if not following then
			return
		end
		local cur = d:GetPivot()
		local want = rr.Position - flat(rr.CFrame.LookVector) * 8 + Vector3.new(0, 2.6 * s - 2.5, 0)
		d:PivotTo(cur.Rotation + cur.Position:Lerp(want, math.clamp(dt * 5, 0, 1)))
	end)
	task.delay(dur, function()
		if demons[caster] == d then
			demons[caster] = nil
		end
		Anim.play(d, "ult_blood", 0.8)
		local now = d:GetPivot()
		rise(d, now, now - Vector3.new(0, 3 * s, 0), 0.8)
	end)
	vanish(d, dur + 0.3, 0.5)
	if hooks.shake and near(base, 80) then
		hooks.shake(1.4)
		boom(base, 1.4)
	end
end
local function demonStrike(caster: Model, data: any)
	local d = demons[caster]
	local spots = data.at or {}
	local red = Color3.fromRGB(255, 40, 40)
	if d and d.PrimaryPart and spots[1] then
		local p = d.PrimaryPart.Position
		d:PivotTo(CFrame.lookAt(p, Vector3.new(spots[1].X, p.Y, spots[1].Z)))
		Anim.play(d, data.last and "blood_spread" or (data.idx % 2 == 1 and "blood_claw_r" or "blood_claw_l"), 0.55)
	end
	for _, at in ipairs(spots) do
		local g = at - Vector3.new(0, 2.4, 0)
		if data.last then
			-- 포효: 핏빛 충격파가 둘레를 쓸어 낸다
			for k = 0, 3 do
				task.delay(k * 0.07, function()
					Fx.ring(g + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and red or Color3.fromRGB(80, 0, 0), 4, (data.radius or 20) * 2.4, 0.6)
				end)
			end
			if hooks.flash and near(at, 70) then
				hooks.flash(Color3.fromRGB(255, 30, 30), 0.35)
			end
		else
			-- 거대한 손톱 세 줄이 하늘에서 비스듬히 그어진다
			for i = -1, 1 do
				local bar = piece(Vector3.new(0.9, 0.9, 30), i == 0 and Color3.fromRGB(255, 160, 160) or red, Enum.Material.Neon, nil, 0)
				local top = at + Vector3.new(i * 2, 18, -6)
				bar.CFrame = CFrame.lookAt(top, at + Vector3.new(i * 2, -3, 6))
				tween(bar, 0.35, { Size = Vector3.new(0.1, 0.1, 34), Transparency = 1 })
				Debris:AddItem(bar, 0.4)
			end
			Fx.ring(g + Vector3.new(0, 0.3, 0), red, 2, (data.radius or 8) * 2.2, 0.4)
			Fx.spark(at, red, 2.4, 12)
		end
	end
	if hooks.shake and spots[1] and near(spots[1], 70) then
		hooks.shake(data.last and 1.6 or 0.9)
		boom(spots[1], data.last and 1.6 or 0.9)
	end
end

------------------------------------------------------------------------
-- 진룡: 마디마디 이어진 용이 땅에서 솟아 날아다닌다
------------------------------------------------------------------------
local dragons: { [Model]: any } = {}
local function dragonSummon(caster: Model, dur: number, styleId: string, scale: number?)
	local r = rootOf(caster)
	if not r then
		return
	end
	local c, c2 = styleColors(styleId)
	local look = flat(r.CFrame.LookVector)
	local right = Vector3.new(-look.Z, 0, look.X)
	local base = r.Position - Vector3.new(0, 2.5, 0)
	local segs = {}
	local N = 26
	for i = 1, N do
		local sz = 5.5 * (scale or 1) * (1 - i / N * 0.75)
		local seg = piece(Vector3.new(sz, sz, sz), c:Lerp(c2, (i % 4) / 4), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
		seg.Position = base - Vector3.new(0, 20, 0)
		table.insert(segs, seg)
		-- 등지느러미
		if i % 3 == 0 and i < N - 3 then
			local fin = piece(Vector3.new(0.4, sz * 0.9, sz * 0.6), c2, Enum.Material.Neon, nil, 0.2)
			fin.Position = seg.Position
			table.insert(segs, fin)
			fin:SetAttribute("FinOf", i)
		end
	end
	local head = piece(Vector3.new(6, 5, 9), c, Enum.Material.Neon, nil, 0)
	local jaw = piece(Vector3.new(5, 1.4, 7), c2, Enum.Material.Neon, nil, 0)
	local horns = { piece(Vector3.new(0.8, 0.8, 7), Color3.fromRGB(255, 230, 150), Enum.Material.Neon), piece(Vector3.new(0.8, 0.8, 7), Color3.fromRGB(255, 230, 150), Enum.Material.Neon) }
	local eyes = { piece(Vector3.new(1, 1, 1), Color3.fromRGB(255, 255, 200), Enum.Material.Neon, Enum.PartType.Ball), piece(Vector3.new(1, 1, 1), Color3.fromRGB(255, 255, 200), Enum.Material.Neon, Enum.PartType.Ball) }
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 50
	light.Brightness = 3
	light.Parent = head
	local d: any = {
		fast = false,
		open = false,
		target = base + right * 14 + Vector3.new(0, 26, 0),
		pos = base - Vector3.new(0, 10, 0),
		trail = {},
		lookAt = base + look * 20,
	}
	dragons[caster] = d
	-- 땅을 뚫고 솟는 순간
	Fx.ring(base + right * 10, c, 4, 30, 0.6)
	Fx.dust(base + right * 10, 6)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock() - start
		-- 머리가 목표를 향해 굽이치며 날아간다
		local wob = Vector3.new(math.sin(t * 3) * 3, math.cos(t * 4) * 2, 0)
		d.pos = d.pos:Lerp(d.target + wob, math.min(1, dt * (d.fast and 14 or 4)))
		table.insert(d.trail, 1, d.pos)
		if #d.trail > N * 4 then
			table.remove(d.trail)
		end
		local face = d.lookAt - d.pos
		local hcf = CFrame.lookAt(d.pos, d.pos + (face.Magnitude > 0.1 and face or Vector3.new(0, 0, -1)))
		head.CFrame = hcf
		jaw.CFrame = hcf * CFrame.new(0, -2.6, -1) * CFrame.Angles(math.rad(d.open and 25 or 8), 0, 0)
		horns[1].CFrame = hcf * CFrame.new(1.8, 2.6, 3) * CFrame.Angles(math.rad(30), math.rad(15), 0)
		horns[2].CFrame = hcf * CFrame.new(-1.8, 2.6, 3) * CFrame.Angles(math.rad(30), math.rad(-15), 0)
		eyes[1].CFrame = hcf * CFrame.new(1.6, 1, -3)
		eyes[2].CFrame = hcf * CFrame.new(-1.6, 1, -3)
		local k = 0
		for _, seg in ipairs(segs) do
			local fin = seg:GetAttribute("FinOf")
			if fin then
				local p = d.trail[math.min(#d.trail, fin * 4)] or d.pos
				seg.CFrame = CFrame.new(p + Vector3.new(0, seg.Size.Y * 0.6, 0))
			else
				k += 1
				seg.Position = d.trail[math.min(#d.trail, k * 4)] or d.pos
			end
		end
		if t > dur + 0.8 then
			conn:Disconnect()
			for _, p in ipairs(segs) do
				tween(p, 0.3, { Transparency = 1 })
				Debris:AddItem(p, 0.35)
			end
			for _, p in ipairs({ head, jaw, horns[1], horns[2], eyes[1], eyes[2] }) do
				tween(p, 0.3, { Transparency = 1 })
				Debris:AddItem(p, 0.35)
			end
		end
	end)
	task.delay(dur, function()
		-- 하늘로 솟아 사라진다
		d.fast = false
		d.target = d.pos + Vector3.new(0, 80, 0)
		d.lookAt = d.target + Vector3.new(0, 10, 0)
	end)
	Fx.text(base + Vector3.new(0, 14, 0), "진룡 강림", c, 44, 1.2)
end
local function dragonStrike(caster: Model, data: any)
	local d = dragons[caster]
	local c, c2 = styleColors(data.style)
	local at = (data.at or {})[1]
	if not d or not at then
		return
	end
	if data.last then
		-- 용의 숨: 앞으로 불기둥을 뿜는다
		local r = rootOf(caster)
		local from = r and r.Position + Vector3.new(0, 18, 0) or at + Vector3.new(0, 18, 0)
		d.target = from
		d.lookAt = at
		d.open = true
		for k = 0, 14 do
			task.delay(k * 0.03, function()
				local ball = piece(Vector3.new(3, 3, 3), k % 2 == 0 and c2 or Color3.fromRGB(255, 240, 200), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
				ball.Position = d.pos
				tween(ball, 0.35, { Position = at + Vector3.new(math.random(-4, 4), math.random(-1, 3), math.random(-4, 4)), Size = Vector3.new(9, 9, 9), Transparency = 1 })
				Debris:AddItem(ball, 0.4)
			end)
		end
		task.delay(0.35, function()
			Fx.ring(at - Vector3.new(0, 2.2, 0), c, 4, (data.radius or 16) * 2.4, 0.6)
			Fx.dust(at - Vector3.new(0, 2.4, 0), 6)
			d.open = false
		end)
	else
		-- 하늘로 솟았다가 적에게 내리꽂힌다
		d.fast = true
		d.target = at
		d.lookAt = at - Vector3.new(0, 10, 0)
		task.delay(0.18, function()
			Fx.ring(at - Vector3.new(0, 2.2, 0), c, 3, (data.radius or 9) * 2.4, 0.45)
			Fx.spark(at, c2, 2.4, 14)
			Fx.dust(at - Vector3.new(0, 2.4, 0), 5)
			Fx.sound("heavy", 0.9, 0.7, at)
			d.fast = false
			d.target = at + Vector3.new(math.random(-14, 14), 24, math.random(-14, 14))
			d.lookAt = d.target + Vector3.new(0, 6, 0)
		end)
	end
	if hooks.shake and near(at, 70) then
		hooks.shake(1.1)
		boom(at, 1.1)
	end
end

------------------------------------------------------------------------
-- 무영 분신: 적마다 등 뒤에 검은 그림자가 나타나 세 번 찬다
------------------------------------------------------------------------
local function clones(data: any)
	local shadow = Color3.fromRGB(25, 15, 40)
	local c = styleColors(data.style)
	local kicks = { "side_kick", "tornado_kick", "shadow_heel" }
	for i, m in ipairs(data.targets or {}) do
		task.delay((data.delay or 0.4) + (i - 1) * (data.every or 0.08), function()
			local tr = rootOf(m)
			if not tr then
				return
			end
			local a = i * 2.3
			local at = tr.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * 4
			local cl = spirit(1, shadow, Enum.Material.Neon, 0.15, "muyeong", CFrame.lookAt(at, Vector3.new(tr.Position.X, at.Y, tr.Position.Z)))
			for _, x in ipairs({ -1, 1 }) do
				attach(cl, "Head", Vector3.new(0.25, 0.1, 0.05), CFrame.new(x * 0.2, 0.1, -0.6), Color3.fromRGB(190, 120, 255), Enum.Material.Neon)
			end
			Fx.ring(at - Vector3.new(0, 2.4, 0), c, 1, 8, 0.3)
			Fx.afterimage(cl, c, 0.3)
			for k = 0, 2 do
				task.delay(k * 0.25, function()
					if cl.Parent then
						Anim.play(cl, kicks[k + 1], 0.3)
						Fx.swing("muyeong", cl, k == 2)
					end
				end)
			end
			task.delay(0.8, function()
				for _ = 1, 5 do
					local smoke = piece(Vector3.new(2, 2, 2), shadow, Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0.3)
					smoke.Position = at + Vector3.new(math.random(-1, 1), math.random(0, 2), math.random(-1, 1))
					tween(smoke, 0.5, { Size = Vector3.new(5, 5, 5), Transparency = 1 })
					Debris:AddItem(smoke, 0.55)
				end
			end)
			vanish(cl, 0.8, 0.25)
		end)
	end
end

------------------------------------------------------------------------
-- 금강 법신: 내 몸에 금빛이 덮이고 커진다 (Giant 속성을 따라)
------------------------------------------------------------------------
local giants: { [Model]: Instance } = {}
function Ults.watchGiant(m: Model)
	local on = m:GetAttribute("Giant") == true
	local hl = giants[m]
	if on and not hl then
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(255, 200, 70)
		h.FillTransparency = 0.35
		h.OutlineColor = Color3.fromRGB(255, 250, 200)
		h.OutlineTransparency = 0
		h.Parent = m
		giants[m] = h
		local r = rootOf(m)
		if r then
			local halo = piece(Vector3.new(0.4, 14, 14), Color3.fromRGB(255, 210, 90), Enum.Material.Neon, Enum.PartType.Cylinder, 0.35)
			local start = os.clock()
			local conn: RBXScriptConnection
			conn = RunService.RenderStepped:Connect(function()
				local rr = rootOf(m)
				if not rr or not giants[m] then
					conn:Disconnect()
					halo:Destroy()
					return
				end
				local look = flat(rr.CFrame.LookVector)
				halo.CFrame = CFrame.lookAt(rr.Position + Vector3.new(0, 7, 0) - look * 3, rr.Position + Vector3.new(0, 7, 0) - look * 4) * CFrame.Angles(0, math.rad(90), (os.clock() - start))
			end)
		end
	elseif not on and hl then
		giants[m] = nil
		hl:Destroy()
	end
end
-- 번개·일순 베기 동안 몸이 보이지 않는다
function Ults.watchVanish(m: Model)
	local on = m:GetAttribute("Vanish") == true
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			d.LocalTransparencyModifier = on and 1 or 0
		end
	end
end

------------------------------------------------------------------------
-- 종류별 연출
------------------------------------------------------------------------
local H: { [string]: (any) -> () } = {}

function H.avatar(data: any)
	if data.look == "demon" then
		demonSummon(data.m, data.dur, data.style, data.scale)
	elseif data.look == "dragon" then
		dragonSummon(data.m, data.dur, data.style, data.scale)
	end
end
function H.avatarStrike(data: any)
	if data.look == "demon" then
		demonStrike(data.m, data)
	elseif data.look == "dragon" then
		dragonStrike(data.m, data)
	end
end
H.clones = clones

function H.stomp(data: any)
	local g = data.at - Vector3.new(0, 2.4, 0)
	local gold = Color3.fromRGB(255, 205, 80)
	Fx.ring(g + Vector3.new(0, 0.3, 0), gold, 4, (data.radius or 16) * 2.6, 0.6)
	Fx.ring(g + Vector3.new(0, 0.5, 0), Color3.new(1, 1, 1), 3, (data.radius or 16) * 1.6, 0.5)
	Fx.dust(g, 9)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		local rock = piece(Vector3.new(2, 2, 2), Color3.fromRGB(120, 100, 80), Enum.Material.Slate, nil, 0)
		rock.Position = g
		tween(rock, 0.6, { Position = g + Vector3.new(math.cos(a) * 14, 8, math.sin(a) * 14), Transparency = 1 })
		Debris:AddItem(rock, 0.65)
	end
	Fx.text(data.at + Vector3.new(0, 10, 0), "금강 법신", gold, 44, 1.2)
	if hooks.shake and near(data.at, 80) then
		hooks.shake(1.8)
		boom(data.at, 1.8)
	end
end
function H.aftershock(data: any)
	Fx.ring(data.at - Vector3.new(0, 2.2, 0), Color3.fromRGB(255, 205, 80), 2, 18, 0.35)
	Fx.dust(data.at - Vector3.new(0, 2.4, 0), 3)
end

function H.lake(data: any)
	local at, r, dur = data.at, data.radius, data.dur
	local c, c2 = styleColors(data.style)
	local g = Vector3.new(at.X, at.Y - 2.3, at.Z)
	local water = piece(Vector3.new(0.4, 4, 4), Color3.fromRGB(70, 150, 220), Enum.Material.Glass, Enum.PartType.Cylinder, 0.35)
	water.CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90))
	tween(water, 0.5, { Size = Vector3.new(0.4, r * 2, r * 2) })
	fade(water, dur + 0.4, 0.5)
	-- 가운데로 빨려드는 물살
	local bits = {}
	for i = 1, 40 do
		local b = piece(Vector3.new(1.4, 0.4, 3), i % 2 == 0 and c2 or Color3.fromRGB(200, 240, 255), Enum.Material.Glass, nil, 0.2)
		table.insert(bits, b)
	end
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		for i, b in ipairs(bits) do
			local k = (i / #bits + t * 0.4) % 1
			local rr = r * (1 - k)
			local a = i * 1.7 + t * 4 + k * 6
			local p = g + Vector3.new(math.cos(a) * rr, 0.3 - k * 1.5, math.sin(a) * rr)
			b.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		end
		if t > dur then
			conn:Disconnect()
			for _, b in ipairs(bits) do
				tween(b, 0.3, { Transparency = 1 })
				Debris:AddItem(b, 0.35)
			end
		end
	end)
	for k = 0, math.floor(dur / 0.5) do
		task.delay(k * 0.5, function()
			Fx.ring(g + Vector3.new(0, 0.4, 0), c2, r * 2, 2, 0.5)
		end)
	end
	Fx.text(at + Vector3.new(0, 6, 0), "만류귀해", c, 40, 1.2)
end
function H.geyser(data: any)
	local at, r = data.at, data.radius or 12
	local c, c2 = styleColors(data.style)
	local g = at - Vector3.new(0, 2.4, 0)
	local col = piece(Vector3.new(4, r * 1.6, r * 1.6), Color3.fromRGB(150, 210, 255), Enum.Material.Glass, Enum.PartType.Cylinder, 0.25)
	col.CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90))
	tween(col, 0.3, { Size = Vector3.new(90, r * 1.6, r * 1.6), CFrame = CFrame.new(g + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
	fade(col, 0.6, 0.6)
	for _ = 1, 40 do
		local drop = piece(Vector3.new(1.2, 1.2, 1.2), math.random() < 0.5 and c2 or Color3.new(1, 1, 1), Enum.Material.Glass, Enum.PartType.Ball, 0.1)
		drop.Position = g + Vector3.new(0, math.random(10, 70), 0)
		local a = math.random() * math.pi * 2
		tween(drop, 0.9, { Position = g + Vector3.new(math.cos(a) * math.random(10, 30), math.random(0, 20), math.sin(a) * math.random(10, 30)), Transparency = 1 })
		Debris:AddItem(drop, 0.95)
	end
	Fx.ring(g + Vector3.new(0, 0.4, 0), c, 4, r * 4, 0.6)
	if hooks.shake and near(at, 80) then
		hooks.shake(1.6)
		boom(at, 1.6)
	end
end

-- 매화 일순천참
local flashLines: { Part } = {}
function H.flashStart(data: any)
	local r = rootOf(data.m)
	if r and near(r.Position, 90) then
		colorGrade(-1, 0.35, 0.05, Color3.fromRGB(255, 225, 235), data.dur)
	end
	if r then
		Fx.text(r.Position + Vector3.new(0, 6, 0), "일순천참", Color3.fromRGB(255, 150, 200), 44, 1)
	end
end
function H.flashCut(data: any)
	local c, c2 = styleColors(data.style)
	local from, to = data.from, data.to
	if (to - from).Magnitude < 0.5 then
		return
	end
	local line = piece(Vector3.new(0.25, 0.25, (to - from).Magnitude), Color3.new(1, 1, 1), Enum.Material.Neon, nil, 0)
	line.CFrame = CFrame.lookAt((from + to) / 2, to)
	table.insert(flashLines, line)
	local glow = piece(Vector3.new(0.9, 0.9, (to - from).Magnitude), c, Enum.Material.Neon, nil, 0.6)
	glow.CFrame = line.CFrame
	table.insert(flashLines, glow)
	Fx.sound("swing", 0.5, 1.6, to)
	local _ = c2
end
function H.flashBurst(data: any)
	local c, c2 = styleColors(data.style)
	for _, l in ipairs(flashLines) do
		tween(l, 0.35, { Size = Vector3.new(2.5, 2.5, l.Size.Z), Transparency = 1 })
		Debris:AddItem(l, 0.4)
	end
	flashLines = {}
	for _, m in ipairs(data.targets or {}) do
		local tr = rootOf(m)
		if tr then
			-- 한꺼번에 베인 자리: X자와 꽃잎
			for _, sgn in ipairs({ 1, -1 }) do
				local bar = piece(Vector3.new(0.4, 0.4, 14), Color3.new(1, 1, 1), Enum.Material.Neon, nil, 0)
				bar.CFrame = CFrame.new(tr.Position) * CFrame.Angles(0, math.rad(45 * sgn), math.rad(30 * sgn))
				tween(bar, 0.4, { Size = Vector3.new(0.05, 0.05, 20), Transparency = 1 })
				Debris:AddItem(bar, 0.45)
			end
			Fx.bloom(tr.Position - Vector3.new(0, 1.5, 0), 7)
			Fx.spark(tr.Position, c2, 2, 10)
		end
	end
	local p = data.points and data.points[#data.points]
	if p and hooks.flash and near(p, 90) then
		hooks.flash(Color3.fromRGB(255, 220, 235), 0.4)
	end
	if p and hooks.shake and near(p, 90) then
		hooks.shake(1.3)
		boom(p, 1.3)
	end
	local _ = c
end

-- 벽력 뇌신화
function H.boltStart(data: any)
	local r = rootOf(data.m)
	if r and near(r.Position, 100) then
		colorGrade(-0.3, 0.25, -0.15, Color3.fromRGB(170, 185, 255), data.dur)
	end
	if r then
		Fx.text(r.Position + Vector3.new(0, 6, 0), "뇌신화", Color3.fromRGB(255, 240, 140), 44, 1)
		local cloud = piece(Vector3.new(4, 80, 80), Color3.fromRGB(35, 35, 55), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.35)
		cloud.CFrame = CFrame.new(r.Position + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90))
		fade(cloud, data.dur, 0.5)
	end
end
function H.boltJump(data: any)
	local c, c2 = styleColors(data.style)
	Fx.lightning(data.from + Vector3.new(0, 1, 0), data.to + Vector3.new(0, 1, 0), c2, 1.4)
	Fx.lightning(data.from + Vector3.new(0, 1, 0), data.to + Vector3.new(0, 1, 0), c, 0.6)
	local g = data.at - Vector3.new(0, 2.4, 0)
	Fx.lightning(g + Vector3.new(math.random(-5, 5), 70, math.random(-5, 5)), g, Color3.new(1, 1, 1), 1.6)
	Fx.ring(g + Vector3.new(0, 0.3, 0), c, 2, 16, 0.35)
	Fx.sound("heavy", 0.6, 1.4, data.at)
	if hooks.shake and near(data.at, 60) then
		hooks.shake(0.7)
		boom(data.at, 0.7)
	end
end

-- 취권 불덩이
function H.fireball(data: any)
	local m = data.m
	local ball = piece(Vector3.new(7, 7, 7), Color3.fromRGB(255, 120, 30), Enum.Material.Neon, Enum.PartType.Ball, 0.3)
	local core = piece(Vector3.new(4, 4, 4), Color3.fromRGB(255, 230, 140), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
	local fire = Instance.new("Fire")
	fire.Size = 10
	fire.Heat = 15
	fire.Parent = ball
	local start = os.clock()
	local last = nil :: Vector3?
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local r = rootOf(m)
		local t = os.clock() - start
		if not r or t > data.dur then
			conn:Disconnect()
			tween(ball, 0.3, { Transparency = 1, Size = Vector3.new(12, 12, 12) })
			tween(core, 0.3, { Transparency = 1 })
			Debris:AddItem(ball, 0.35)
			Debris:AddItem(core, 0.35)
			return
		end
		ball.CFrame = CFrame.new(r.Position) * CFrame.Angles(t * 12, t * 7, 0)
		core.Position = r.Position
		-- 굴러간 자리에 불길
		if not last or (r.Position - last).Magnitude > 3 then
			last = r.Position
			local fl = piece(Vector3.new(2.5, 2.5, 2.5), Color3.fromRGB(255, 150, 50), Enum.Material.Neon, Enum.PartType.Ball, 0.2)
			fl.Position = r.Position - Vector3.new(0, 2, 0)
			tween(fl, 0.5, { Size = Vector3.new(0.4, 0.4, 0.4), Position = fl.Position + Vector3.new(0, 3, 0), Transparency = 1 })
			Debris:AddItem(fl, 0.55)
		end
	end)
	local r = rootOf(m)
	if r then
		Fx.text(r.Position + Vector3.new(0, 6, 0), "취선굴렁쇠", Color3.fromRGB(255, 170, 70), 40, 1)
	end
end
function H.burst(data: any)
	local at, r = data.at, data.radius or 7
	local g = at - Vector3.new(0, 2, 0)
	local big = data.big == true
	for _ = 1, big and 22 or 10 do
		local b = piece(Vector3.new(2, 2, 2), math.random() < 0.5 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(255, 220, 120), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
		b.Position = g + Vector3.new(0, 1, 0)
		local a = math.random() * math.pi * 2
		tween(b, 0.45, { Position = g + Vector3.new(math.cos(a) * r, math.random(1, big and 10 or 5), math.sin(a) * r), Size = Vector3.new(5, 5, 5), Transparency = 1 })
		Debris:AddItem(b, 0.5)
	end
	Fx.ring(g + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 40), 2, r * 2.6, 0.45)
	Fx.sound("heavy", big and 1 or 0.6, 0.8, at)
	if hooks.shake and near(at, 60) then
		hooks.shake(big and 1.4 or 0.6)
		boom(at, big and 1.4 or 0.6)
	end
end

-- 무극: 빛깔이 뒤집히고 하늘의 눈이 열리고 하늘의 손이 지운다
function H.freeze(data: any)
	Fx.mech(data)
	local at = data.at
	if near(at, 120) then
		colorGrade(-1, 0.6, 0, Color3.fromRGB(200, 205, 230), data.dur * 0.8)
	end
	local eyeC = at + Vector3.new(0, 70, 0)
	local white = piece(Vector3.new(6, 40, 80), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
	white.CFrame = CFrame.new(eyeC) * CFrame.Angles(0, 0, 0)
	white.Size = Vector3.new(6, 2, 80)
	tween(white, 0.4, { Size = Vector3.new(6, 36, 80) })
	local iris = piece(Vector3.new(7, 26, 26), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0)
	iris.Position = eyeC
	iris.Size = Vector3.new(7, 1, 26)
	tween(iris, 0.4, { Size = Vector3.new(7, 26, 26) })
	fade(white, data.dur * 0.8, 0.4)
	fade(iris, data.dur * 0.8, 0.4)
	-- 하늘의 손 (다섯 손가락이 내려온다)
	local palm = piece(Vector3.new(30, 4, 26), Color3.fromRGB(20, 20, 25), Enum.Material.SmoothPlastic, nil, 0.15)
	palm.CFrame = CFrame.new(at + Vector3.new(0, 55, 0))
	local fingers = {}
	for i = -2, 2 do
		local fg = piece(Vector3.new(4.5, 3, 16), Color3.fromRGB(20, 20, 25), Enum.Material.SmoothPlastic, nil, 0.15)
		fg.CFrame = palm.CFrame * CFrame.new(i * 5.5, 0, -20)
		table.insert(fingers, fg)
	end
	task.delay(data.dur * 0.55, function()
		tween(palm, 0.18, { CFrame = CFrame.new(at + Vector3.new(0, -1, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for i, fg in ipairs(fingers) do
			tween(fg, 0.18, { CFrame = CFrame.new(at + Vector3.new(0, -1, 0)) * CFrame.new((i - 3) * 5.5, 0, -20) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		task.delay(0.2, function()
			Fx.ring(at - Vector3.new(0, 2, 0), Color3.new(1, 1, 1), 4, 70, 0.6)
			if hooks.shake and near(at, 100) then
				hooks.shake(2)
				boom(at, 2)
			end
		end)
	end)
	fade(palm, data.dur * 0.55 + 0.5, 0.4)
	for _, fg in ipairs(fingers) do
		fade(fg, data.dur * 0.55 + 0.5, 0.4)
	end
end

-- 삼재 천지인 일권
function H.charge(data: any)
	local m, time = data.m, data.time or 1
	local c, c2 = styleColors(data.style)
	local hand = m and m:FindFirstChild("RightHand")
	local r = rootOf(m)
	if not r then
		return
	end
	local orb = piece(Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.Neon, Enum.PartType.Ball, 0.2)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local h = (hand and hand:IsA("BasePart")) and hand.Position or r.Position
		orb.Position = h
		orb.Size = Vector3.new(1, 1, 1) * (1 + t / time * 3.5)
		if t > time then
			conn:Disconnect()
			orb:Destroy()
		end
	end)
	-- 둘레의 바람과 빛이 주먹으로 빨려 든다
	for k = 0, 24 do
		task.delay(k * time / 25, function()
			local rr = rootOf(m)
			if not rr then
				return
			end
			local a = math.random() * math.pi * 2
			local from = rr.Position + Vector3.new(math.cos(a) * 24, math.random(-2, 10), math.sin(a) * 24)
			local mote = piece(Vector3.new(0.4, 0.4, 4), k % 2 == 0 and c or c2, Enum.Material.Neon, nil, 0.1)
			mote.CFrame = CFrame.lookAt(from, rr.Position)
			tween(mote, 0.3, { CFrame = CFrame.lookAt(rr.Position, rr.Position + (rr.Position - from)), Size = Vector3.new(0.1, 0.1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(mote, 0.32)
		end)
	end
	for k = 0, 3 do
		task.delay(k * time / 4, function()
			Fx.ring(r.Position - Vector3.new(0, 2.4, 0), c, 30 - k * 6, 3, 0.35)
		end)
	end
	Fx.text(r.Position + Vector3.new(0, 6, 0), "천지인 일권", c, 44, 1.2)
end
function H.onepunch(data: any)
	local from, dir, range = data.from, data.dir, data.range or 44
	local c, c2 = styleColors(data.style)
	-- 하얗게 번쩍, 공기가 원뿔로 찢겨 나간다
	if near(from, 100) then
		if hooks.flash then
			hooks.flash(Color3.new(1, 1, 1), 0.6)
		end
		if hooks.shake then
			hooks.shake(2.4)
		end
	end
	for k = 1, 9 do
		task.delay(k * 0.025, function()
			local p = from + dir * (k * range / 9)
			Fx.ring(p, k % 2 == 0 and c2 or Color3.new(1, 1, 1), 2 + k, 6 + k * 3.2, 0.45, dir)
		end)
	end
	local cone = piece(Vector3.new(range * 0.6, range * 0.6, range), Color3.new(1, 1, 1), Enum.Material.Neon, nil, 0.5)
	cone.CFrame = CFrame.lookAt(from + dir * range / 2, from + dir * range)
	cone.Size = Vector3.new(2, 2, range)
	tween(cone, 0.25, { Size = Vector3.new(range * 0.55, range * 0.35, range), Transparency = 1 })
	Debris:AddItem(cone, 0.3)
	-- 땅이 갈라진다
	for k = 0, 10 do
		task.delay(k * 0.02, function()
			local p = from - Vector3.new(0, 2.4, 0) + dir * (4 + k * range / 11)
			local crack = piece(Vector3.new(1.2, 0.3, range / 11 + 1), Color3.fromRGB(40, 30, 25), Enum.Material.Slate, nil, 0)
			crack.CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, math.rad(math.random(-15, 15)), 0)
			fade(crack, 1.5, 0.6)
			local glow = piece(Vector3.new(0.5, 0.4, range / 11), c, Enum.Material.Neon, nil, 0.2)
			glow.CFrame = crack.CFrame * CFrame.new(0, 0.1, 0)
			fade(glow, 0.8, 0.6)
		end)
	end
	Fx.dust(from - Vector3.new(0, 2.4, 0) + dir * 6, 8)
	Fx.sound("heavy", 1, 0.4, from)
end

-- 천제 하늘의 문과 빛의 검
function H.skygate(data: any)
	local r = rootOf(data.m)
	if not r then
		return
	end
	local c, c2 = styleColors(data.style)
	local center = r.Position + Vector3.new(0, 55, 0)
	local ring = piece(Vector3.new(1.5, 60, 60), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.35)
	ring.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
	local inner = piece(Vector3.new(1.6, 50, 50), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, Enum.PartType.Cylinder, 0.6)
	inner.CFrame = ring.CFrame
	fade(ring, data.dur, 0.5)
	fade(inner, data.dur, 0.5)
	-- 문에서 아래를 겨눈 검들
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * 24, -3, math.sin(a) * 24)
		local blade = piece(Vector3.new(0.6, 9, 1.4), k % 2 == 0 and c2 or c, Enum.Material.Neon, nil, 0.2)
		blade.CFrame = CFrame.new(p)
		fade(blade, data.dur * 0.8, 0.4)
	end
	if near(r.Position, 100) then
		colorGrade(0.2, 0.15, 0.08, Color3.fromRGB(255, 245, 215), data.dur)
	end
	Fx.text(r.Position + Vector3.new(0, 7, 0), "만검천벌", c, 44, 1.2)
end
function H.sword(data: any)
	local at = data.at
	local c, c2 = styleColors(data.style)
	local big = data.big == true
	local s = big and 5 or 1
	local g = at - Vector3.new(0, 2.4, 0)
	local blade = piece(Vector3.new(0.8, 12, 2.2) * s, Color3.fromRGB(255, 252, 235), Enum.Material.Neon, nil, 0)
	local guard = piece(Vector3.new(0.9, 0.8, 6) * s, c, Enum.Material.Neon, nil, 0)
	local hilt = piece(Vector3.new(0.7, 3, 0.7) * s, c2, Enum.Material.Neon, nil, 0)
	local top = g + Vector3.new(0, 70 * (big and 1.6 or 1), 0)
	local function place(y: number)
		blade.CFrame = CFrame.new(g + Vector3.new(0, y + 6 * s, 0))
		guard.CFrame = CFrame.new(g + Vector3.new(0, y + 12.4 * s, 0))
		hilt.CFrame = CFrame.new(g + Vector3.new(0, y + 14.2 * s, 0))
	end
	place(top.Y - g.Y)
	local start = os.clock()
	local fall = big and 0.35 or 0.22
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - start) / fall, 0, 1)
		place((top.Y - g.Y) * (1 - k * k) - 3 * s * k)
		if k >= 1 then
			conn:Disconnect()
		end
	end)
	task.delay(fall, function()
		Fx.ring(g + Vector3.new(0, 0.3, 0), c, 2, (data.radius or 6) * 2.4, 0.45)
		Fx.spark(g + Vector3.new(0, 2, 0), Color3.new(1, 1, 1), 2 * s, 10)
		Fx.sound("heavy", big and 1 or 0.5, big and 0.5 or 1.3, at)
		if big then
			-- 거대한 검이 꽂힌 뒤 빛으로 터진다
			task.delay(0.35, function()
				local beam = piece(Vector3.new(160, 22, 22), Color3.fromRGB(255, 250, 225), Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
				beam.CFrame = CFrame.new(g + Vector3.new(0, 80, 0)) * CFrame.Angles(0, 0, math.rad(90))
				tween(beam, 0.6, { Size = Vector3.new(160, 2, 2), Transparency = 1 })
				Debris:AddItem(beam, 0.65)
				for k = 0, 3 do
					task.delay(k * 0.07, function()
						Fx.ring(g + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 4, (data.radius or 16) * 3.2, 0.6)
					end)
				end
				if hooks.flash and near(at, 100) then
					hooks.flash(Color3.fromRGB(255, 245, 210), 0.45)
				end
				if hooks.shake and near(at, 100) then
					hooks.shake(2)
					boom(at, 2)
				end
			end)
		end
	end)
	for _, p in ipairs({ blade, guard, hilt }) do
		fade(p, fall + (big and 0.5 or 0.35), 0.3)
	end
end

-- 파천 흑일강림: 하늘이 찢기고 검은 해가 뜬다. 빛 고리가 돌고 둘레의 빛이 빨려 들어간다
function H.blackhole(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local sky = at + Vector3.new(0, data.height or 16, 0)
	local r = data.radius or 30
	local delay, dur = data.delay or 0.6, data.dur or 2.6
	local ground = at - Vector3.new(0, 2.4, 0)
	-- 하늘이 찢어진다: 보랏빛 금이 여러 갈래로
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		local d = Vector3.new(math.cos(a), math.sin(a * 2) * 0.4, math.sin(a))
		local tear = piece(Vector3.new(0.4, 0.4, 0.1), k % 2 == 0 and c or c2, Enum.Material.Neon, nil, 0)
		tear.CFrame = CFrame.lookAt(sky, sky + d)
		tween(tear, delay * 0.8, { Size = Vector3.new(0.5, 0.5, 18), CFrame = CFrame.lookAt(sky + d * 9, sky + d * 18) })
		fade(tear, delay, 0.3)
	end
	colorGrade(-0.5, 0.25, -0.18, Color3.fromRGB(205, 185, 255), delay + dur)
	-- 바닥: 무게에 짓눌린 검은 원과 갈라진 금
	local floor = piece(Vector3.new(0.2, 2, 2), Color3.fromRGB(15, 5, 25), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.25)
	floor.CFrame = CFrame.new(ground + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(floor, 0.5, { Size = Vector3.new(0.2, r * 2, r * 2) })
	local edge = piece(Vector3.new(0.25, 2, 2), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.4)
	edge.CFrame = floor.CFrame
	tween(edge, 0.5, { Size = Vector3.new(0.25, r * 2 + 1.5, r * 2 + 1.5) })
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2 + math.random() * 0.3
		local len = r * (0.6 + math.random() * 0.4)
		local crack = piece(Vector3.new(0.6, 0.15, 0.1), c, Enum.Material.Neon, nil, 0.1)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		crack.CFrame = CFrame.lookAt(ground + Vector3.new(0, 0.3, 0), ground + Vector3.new(0, 0.3, 0) + d)
		tween(crack, 0.4, { Size = Vector3.new(0.6, 0.15, len), CFrame = CFrame.lookAt(ground + Vector3.new(0, 0.3, 0) + d * len / 2, ground + Vector3.new(0, 0.3, 0) + d * len) })
		fade(crack, delay + dur, 0.4)
	end
	fade(floor, delay + dur, 0.4)
	fade(edge, delay + dur, 0.4)
	-- 검은 해, 빛을 휘게 하는 유리 껍질, 두 겹의 빛 고리
	local core = piece(Vector3.new(0.5, 0.5, 0.5), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0)
	core.Position = sky
	local lens = piece(Vector3.new(0.6, 0.6, 0.6), c, Enum.Material.Glass, Enum.PartType.Ball, 0.55)
	lens.Position = sky
	local corona = piece(Vector3.new(0.6, 0.6, 0.6), c2, Enum.Material.Neon, Enum.PartType.Ball, 0.75)
	corona.Position = sky
	local size = math.clamp(r * 0.38, 7, 14)
	tween(core, delay, { Size = Vector3.new(size, size, size) }, Enum.EasingStyle.Back)
	tween(lens, delay, { Size = Vector3.new(size * 1.7, size * 1.7, size * 1.7) })
	tween(corona, delay, { Size = Vector3.new(size * 1.25, size * 1.25, size * 1.25) })
	local disks = {}
	for i = 1, 3 do
		local d = piece(Vector3.new(0.3, 0.5, 0.5), i == 2 and c2 or c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.25 + i * 0.12)
		table.insert(disks, d)
		tween(d, delay, { Size = Vector3.new(0.3, size * (1.8 + i * 0.6), size * (1.8 + i * 0.6)) })
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 60
	light.Brightness = 5
	light.Parent = corona
	local start = os.clock()
	local lastSpawn = 0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		for i, d in ipairs(disks) do
			d.CFrame = CFrame.new(sky) * CFrame.Angles(math.rad(70 + i * 8), t * (2 + i), math.rad(90 + i * 12)) * CFrame.Angles(t * (3 - i * 0.6), 0, 0)
		end
		local pulse = 1 + math.sin(t * 9) * 0.04
		corona.Size = Vector3.new(size, size, size) * 1.25 * pulse
		-- 둘레의 빛 조각이 빨려 들어간다
		if t > delay * 0.5 and t - lastSpawn > 0.04 and t < delay + dur then
			lastSpawn = t
			for _ = 1, 2 do
				local dir = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
				dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 1, 0)
				local from = sky + dir * (r * 0.8)
				local shard = piece(Vector3.new(0.3, 0.3, 2.4), math.random() < 0.5 and c or c2, Enum.Material.Neon, nil, 0.1)
				shard.CFrame = CFrame.lookAt(from, sky)
				tween(shard, 0.45, { CFrame = CFrame.lookAt(sky, sky + dir), Size = Vector3.new(0.1, 0.1, 0.6), Transparency = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(shard, 0.5)
			end
		end
		if t >= delay + dur then
			conn:Disconnect()
			-- 안으로 무너진다 (터지는 빛은 blackholeBurst)
			for _, p in ipairs({ core, lens, corona, table.unpack(disks) }) do
				tween(p, 0.15, { Size = Vector3.new(0.1, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(p, 0.2)
			end
		end
	end)
	Fx.text(sky + Vector3.new(0, size + 4, 0), "흑일강림", c2, 46, 1.4)
	Fx.sound("heavy", 1, 0.3, sky)
	if hooks.shake and near(at, 90) then
		hooks.shake(1.2)
		boom(at, 1.2)
	end
end
function H.blackholeBurst(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local r = data.radius or 30
	local flash = piece(Vector3.new(2, 2, 2), Color3.fromRGB(255, 250, 240), Enum.Material.Neon, Enum.PartType.Ball, 0)
	flash.Position = at
	tween(flash, 0.35, { Size = Vector3.new(r * 2.6, r * 2.6, r * 2.6), Transparency = 1 })
	Debris:AddItem(flash, 0.4)
	local shell = piece(Vector3.new(2, 2, 2), c, Enum.Material.ForceField, Enum.PartType.Ball, 0)
	shell.Position = at
	tween(shell, 0.6, { Size = Vector3.new(r * 3.2, r * 3.2, r * 3.2), Transparency = 1 })
	Debris:AddItem(shell, 0.65)
	for k = 0, 2 do
		task.delay(k * 0.06, function()
			Fx.ring(at, k % 2 == 0 and c or c2, 4, r * 3, 0.6)
			Fx.ring(at, c2, 4, r * 2.4, 0.6, Vector3.new(0, 1, 0):Cross(Vector3.new(1, 0, 0)))
		end)
	end
	local beam = piece(Vector3.new(200, 6, 6), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
	beam.CFrame = CFrame.new(at + Vector3.new(0, 90, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(beam, 0.5, { Size = Vector3.new(200, 0.2, 0.2), Transparency = 1 })
	Debris:AddItem(beam, 0.55)
	Fx.spark(at, c2, 3, 26)
	if hooks.flash and near(at, 100) then
		hooks.flash(Color3.fromRGB(240, 225, 255), 0.45)
	end
	if hooks.shake and near(at, 110) then
		hooks.shake(2.6)
		boom(at, 2.6)
	end
	Fx.sound("heavy", 1, 0.25, at)
end

-- 태초 천지개벽: 세상이 멈추고 별바다가 된다 → 금이 간다 → 유리처럼 깨진다
function H.genesis(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local R = math.min(data.radius or 60, 70)
	local dur = data.dur or 2.6
	local crackAt, breakAt = data.crackAt or 1.6, data.breakAt or 2.5
	local ground = at - Vector3.new(0, 2.4, 0)
	local parts: { BasePart } = {}
	-- 1) 세상이 멈춘다: 빛깔이 빠지고 바닥이 별을 비추는 검푸른 거울이 된다
	colorGrade(-0.85, 0.3, -0.3, Color3.fromRGB(180, 195, 255), breakAt)
	local mirror = piece(Vector3.new(0.2, 2, 2), Color3.fromRGB(10, 14, 40), Enum.Material.Glass, Enum.PartType.Cylinder, 0.15)
	mirror.CFrame = CFrame.new(ground + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(mirror, 0.5, { Size = Vector3.new(0.2, R * 2, R * 2) })
	table.insert(parts, mirror)
	-- 하늘의 별과 은하 (반구 위에 흩뿌린다)
	for i = 1, 90 do
		local a = math.random() * math.pi * 2
		local e = math.random() * 1.3 + 0.15
		local d = R * (0.75 + math.random() * 0.25)
		local p = at + Vector3.new(math.cos(a) * math.cos(e) * d, math.sin(e) * d * 0.7, math.sin(a) * math.cos(e) * d)
		local s = math.random() < 0.12 and 1.1 or 0.45
		local star = piece(Vector3.new(s, s, s), i % 7 == 0 and c2 or Color3.fromRGB(255, 252, 240), Enum.Material.Neon, Enum.PartType.Ball, 1)
		star.Position = p
		tween(star, 0.3 + math.random() * 0.4, { Transparency = 0.05 })
		table.insert(parts, star)
		-- 거울 바닥에 비친 별
		if i % 2 == 0 then
			local refl = piece(Vector3.new(0.3, 0.3, 0.3), star.Color, Enum.Material.Neon, Enum.PartType.Ball, 1)
			refl.Position = Vector3.new(p.X, ground.Y + 0.35, p.Z) + Vector3.new(0, 0, 0)
			tween(refl, 0.6, { Transparency = 0.3 })
			table.insert(parts, refl)
		end
	end
	for g = 0, 1 do
		local gc = at + Vector3.new((g == 0 and -1 or 1) * R * 0.4, R * 0.55, -R * 0.2)
		for k = 0, 23 do
			local a = k * 0.55
			local rr = 2 + k * 0.6
			local dot = piece(Vector3.new(0.7, 0.7, 0.7), g == 0 and c2 or c, Enum.Material.Neon, Enum.PartType.Ball, 1)
			dot.Position = gc + Vector3.new(math.cos(a) * rr, math.sin(a) * rr * 0.35, math.sin(a) * rr)
			tween(dot, 0.6, { Transparency = 0.15 })
			table.insert(parts, dot)
		end
	end
	-- 멈춘 적은 빛의 결정에 갇힌다
	for _, m in ipairs(data.targets or {}) do
		local tr = rootOf(m)
		if tr then
			local shell = piece(Vector3.new(1, 1, 1), c2, Enum.Material.Glass, Enum.PartType.Ball, 0.5)
			shell.Position = tr.Position
			tween(shell, 0.25, { Size = Vector3.new(7, 9, 7) })
			table.insert(parts, shell)
		end
	end
	-- 하늘에 떠오르는 내 별자리 (거대한 빛의 몸)
	local caster = data.m
	local cr = rootOf(caster)
	if cr then
		local look = flat(cr.CFrame.LookVector)
		local s = 6
		local base = cr.Position - look * 14 + Vector3.new(0, 2.6 * s - 2.5, 0)
		local cf = CFrame.lookAt(base, base + look)
		local ghost = spirit(s, c2, Enum.Material.ForceField, 0.2, data.style, cf - Vector3.new(0, 6, 0))
		rise(ghost, cf - Vector3.new(0, 6, 0), cf, 0.6)
		Anim.play(ghost, "ult_origin", breakAt + 0.3)
		vanish(ghost, breakAt + 0.3, 0.4)
	end
	Fx.text(at + Vector3.new(0, 12, 0), "천지개벽", Color3.fromRGB(255, 250, 230), 54, 1.6)
	Fx.sound("heavy", 0.8, 0.2, at)
	-- 2) 금이 간다: 하늘과 땅에 흰 금이 번진다
	task.delay(crackAt, function()
		for k = 0, 17 do
			local a = k / 18 * math.pi * 2 + math.random() * 0.25
			local d = Vector3.new(math.cos(a), (k % 3 - 1) * 0.35, math.sin(a)).Unit
			local from = at + Vector3.new(0, 4, 0) + d * 3
			local len = R * (0.5 + math.random() * 0.5)
			local crack = piece(Vector3.new(0.35, 0.35, 0.1), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, nil, 0)
			crack.CFrame = CFrame.lookAt(from, from + d)
			tween(crack, 0.35, { Size = Vector3.new(0.35, 0.35, len), CFrame = CFrame.lookAt(from + d * len / 2, from + d * len) })
			table.insert(parts, crack)
			-- 갈래
			local d2 = (d + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.8).Unit
			local mid = from + d * len * 0.5
			local twig = piece(Vector3.new(0.25, 0.25, 0.1), Color3.fromRGB(220, 235, 255), Enum.Material.Neon, nil, 0)
			twig.CFrame = CFrame.lookAt(mid, mid + d2)
			tween(twig, 0.3, { Size = Vector3.new(0.25, 0.25, len * 0.4), CFrame = CFrame.lookAt(mid + d2 * len * 0.2, mid + d2 * len * 0.4) })
			table.insert(parts, twig)
		end
		Fx.sound("hit", 1, 0.5, at)
		if hooks.shake and near(at, 90) then
			hooks.shake(0.6)
			boom(at, 0.6)
		end
	end)
	-- 3) 깨진다: 조각이 사방으로 흩어지고 흰 빛이 세상을 덮는다
	task.delay(breakAt, function()
		-- 별바다와 금은 그 자리에서 빛을 잃는다 (날아가는 것은 아래의 유리 조각)
		-- 수백 개를 하나씩 트윈하지 않고 몇 걸음에 걸쳐 한꺼번에 흐려 지운다
		local from: { number } = {}
		for i, p in ipairs(parts) do
			from[i] = p.Transparency
		end
		for step = 1, 4 do
			task.delay(step * 0.08, function()
				for i, p in ipairs(parts) do
					if p.Parent then
						if step == 4 then
							p:Destroy()
						else
							p.Transparency = from[i] + (1 - from[i]) * step / 4
						end
					end
				end
			end)
		end
		for _ = 1, 50 do
			local a = math.random() * math.pi * 2
			local e = math.random() * 1.2
			local d = Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))
			local p0 = at + d * (R * (0.3 + math.random() * 0.6))
			local shard = piece(Vector3.new(math.random() * 3 + 1, 0.15, math.random() * 4 + 1.5), math.random() < 0.5 and Color3.fromRGB(230, 240, 255) or c2, Enum.Material.Glass, nil, 0.2)
			shard.CFrame = CFrame.new(p0) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			tween(shard, 0.8, { CFrame = CFrame.new(p0 + d * 30 + Vector3.new(0, -10, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6), Transparency = 1 })
			Debris:AddItem(shard, 0.85)
		end
		local nova = piece(Vector3.new(4, 4, 4), Color3.fromRGB(255, 255, 250), Enum.Material.Neon, Enum.PartType.Ball, 0)
		nova.Position = at
		tween(nova, 0.4, { Size = Vector3.new(R * 2.4, R * 2.4, R * 2.4), Transparency = 1 })
		Debris:AddItem(nova, 0.45)
		for k = 0, 3 do
			task.delay(k * 0.07, function()
				Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c2 or Color3.fromRGB(255, 255, 255), 6, R * 2.6, 0.7)
			end)
		end
		if hooks.flash and near(at, 120) then
			hooks.flash(Color3.fromRGB(255, 255, 255), 0.6)
		end
		if hooks.shake and near(at, 120) then
			hooks.shake(3)
			boom(at, 3)
		end
		Fx.sound("heavy", 1, 0.2, at)
	end)
	local _ = dur
end

-- 일월동천: 밤이 내리고 → 해와 달이 뜨고 → 달빛이 벤다 → 해와 달이 겹쳐 일식 → 검은 해의 빛살 → 새벽의 폭발
local nightCount = 0
local exposureBase = 0
local function eclipseTop(at: Vector3): Vector3
	return at + Vector3.new(0, 48, 0)
end
-- 여러 조각을 몇 걸음에 걸쳐 한꺼번에 흐려 지운다 (조각마다 트윈을 걸지 않는다)
local function fadeAll(list: { BasePart }, steps: number, every: number)
	local from: { number } = {}
	for i, p in ipairs(list) do
		from[i] = p.Transparency
	end
	for step = 1, steps do
		task.delay(step * every, function()
			for i, p in ipairs(list) do
				if p.Parent then
					if step == steps then
						p:Destroy()
					else
						p.Transparency = from[i] + (1 - from[i]) * step / steps
					end
				end
			end
		end)
	end
end
-- 일식은 해와 달을 함께 띄우니, 밤에도 해의 금빛과 달의 은빛 그대로
local function sunMoonColors(id: any): (Color3, Color3)
	local s = type(id) == "string" and Config.STYLE_BY_ID[id]
	if s and s.dayTheme then
		return s.dayTheme.color, s.dayTheme.color2
	end
	return styleColors(id)
end
function H.eclipse(data: any)
	local c, c2 = sunMoonColors(data.style)
	local at: Vector3 = data.at
	local R = math.min(data.radius or 60, 70)
	local slashFrom, slashEvery, slashes = data.slashFrom or 0.6, data.slashEvery or 0.24, data.slashes or 5
	local eclipseAt, finalAt = data.eclipseAt or 2.0, data.finalAt or 3.2
	local ground = at - Vector3.new(0, 2.4, 0)
	local top = eclipseTop(at)
	local caster = rootOf(data.m)
	local look = caster and flat(caster.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local right = Vector3.new(-look.Z, 0, look.X)
	local parts: { BasePart } = {}
	local function keep(p: BasePart): BasePart
		table.insert(parts, p)
		return p
	end
	local close = near(at, 170)
	-- 1) 밤이 내린다: 빛이 꺼지고 푸른 밤빛, 하늘에 별
	if close then
		colorGrade(-0.3, 0.25, -0.1, Color3.fromRGB(155, 170, 255), finalAt)
		if nightCount == 0 then
			pcall(function()
				exposureBase = Lighting.ExposureCompensation
			end)
		end
		nightCount += 1
		pcall(tween, Lighting, 0.6, { ExposureCompensation = exposureBase - 1.3 })
	end
	for i = 1, 36 do
		local a = math.random() * math.pi * 2
		local e = 0.35 + math.random() * 1.0
		local d = R * (0.8 + math.random() * 0.3)
		local star = keep(piece(Vector3.new(0.5, 0.5, 0.5) * (i % 6 == 0 and 2 or 1), i % 5 == 0 and c2 or Color3.fromRGB(255, 252, 240), Enum.Material.Neon, Enum.PartType.Ball, 1))
		star.Position = at + Vector3.new(math.cos(a) * math.cos(e) * d, 20 + math.sin(e) * d * 0.6, math.sin(a) * math.cos(e) * d)
		tween(star, 0.4 + math.random() * 0.5, { Transparency = 0.1 })
	end
	Fx.text(at + Vector3.new(0, 12, 0), "일월동천", Color3.fromRGB(255, 235, 190), 54, 1.6)
	Fx.sound("heavy", 0.7, 0.3, at)
	-- 2) 해와 달이 떠오른다 (해는 오른쪽, 달은 왼쪽)
	local sunAt = top + right * R * 0.42 - Vector3.new(0, 4, 0)
	local moonAt = top - right * R * 0.42 - Vector3.new(0, 4, 0)
	local sun = keep(piece(Vector3.new(15, 15, 15), c, Enum.Material.Neon, Enum.PartType.Ball, 0))
	sun.Position = ground + right * R * 0.8 + Vector3.new(0, 2, 0)
	local sunGlow = keep(piece(Vector3.new(22, 22, 22), Color3.fromRGB(255, 215, 130), Enum.Material.ForceField, Enum.PartType.Ball, 0.25))
	sunGlow.Position = sun.Position
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 60
	light.Brightness = 6
	light.Shadows = false
	light.Parent = sun
	local moon = keep(piece(Vector3.new(13, 13, 13), c2, Enum.Material.Neon, Enum.PartType.Ball, 0))
	moon.Position = ground - right * R * 0.8 + Vector3.new(0, 2, 0)
	local moonShade = keep(piece(Vector3.new(12.4, 12.4, 12.4), Color3.fromRGB(14, 16, 34), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0))
	moonShade.Position = moon.Position
	tween(sun, 1.0, { Position = sunAt }, Enum.EasingStyle.Sine)
	tween(sunGlow, 1.0, { Position = sunAt }, Enum.EasingStyle.Sine)
	tween(moon, 1.0, { Position = moonAt }, Enum.EasingStyle.Sine)
	tween(moonShade, 1.0, { Position = moonAt - right * 3.6 + look * 1.5 }, Enum.EasingStyle.Sine)
	-- 해의 빛살: 해 둘레를 천천히 돈다 (일식 때는 검은 해 둘레로)
	local rays: { BasePart } = {}
	local rayDirs: { Vector3 } = {}
	for k = 1, 22 do
		local a = math.random() * math.pi * 2
		local e = (math.random() - 0.5) * 2.4
		local d = Vector3.new(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)).Unit
		local ray = keep(piece(Vector3.new(0.5, 0.5, k % 3 == 0 and 22 or 13), k % 4 == 0 and Color3.fromRGB(255, 250, 225) or c, Enum.Material.Neon, nil, 0.25))
		table.insert(rays, ray)
		table.insert(rayDirs, d)
	end
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t > finalAt or not sun.Parent then
			conn:Disconnect()
			return
		end
		local spin = CFrame.Angles(0, t * 0.7, 0)
		local eclipsed = t >= eclipseAt
		local reach = eclipsed and 1.6 or 1
		for i, ray in ipairs(rays) do
			local d = spin:VectorToWorldSpace(rayDirs[i])
			local len = ray.Size.Z * reach
			local p = sun.Position + d * (9 + len / 2)
			ray.CFrame = CFrame.lookAt(p, p + d)
		end
	end)
	-- 3) 달빛이 둘레를 벤다: 은빛 초승달이 하늘의 달에서 내려와 땅을 가로지른다
	for i = 0, slashes - 1 do
		task.delay(slashFrom + i * slashEvery, function()
			local a = math.random() * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local cf = CFrame.lookAt(ground + Vector3.new(0, 3, 0) - dir * R * 0.7, ground + Vector3.new(0, 3, 0))
			local to = CFrame.lookAt(ground + Vector3.new(0, 3, 0) + dir * R * 0.7, ground + Vector3.new(0, 3, 0) + dir * R * 1.4)
			local rr = R * 0.32
			for k = 0, 8 do
				local b = math.rad(-80 + k * 20)
				local w = 1 - math.abs(k - 4) / 4
				local lp = CFrame.new(math.sin(b) * rr, 0, -math.cos(b) * rr) * CFrame.Angles(0, -b, 0)
				local seg = piece(Vector3.new(rr * 0.24, 0.35, 0.4 + w * 1.6), k % 4 == 0 and Color3.fromRGB(255, 255, 255) or c2, Enum.Material.Neon, nil, 0.05)
				seg.CFrame = cf * lp
				tween(seg, slashEvery * 1.6, { CFrame = to * lp }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(slashEvery * 1.2, function()
					if seg.Parent then
						tween(seg, 0.2, { Transparency = 1 })
					end
				end)
				Debris:AddItem(seg, slashEvery * 1.2 + 0.25)
			end
			-- 달에서 땅으로 내리긋는 은빛 줄기
			local from = moon.Position
			local land = ground + Vector3.new(0, 3, 0) - dir * R * 0.7
			local beam = piece(Vector3.new(0.6, 0.6, (land - from).Magnitude), c2, Enum.Material.Neon, nil, 0.2)
			beam.CFrame = CFrame.lookAt((from + land) / 2, land)
			tween(beam, 0.25, { Size = Vector3.new(0.05, 0.05, beam.Size.Z), Transparency = 1 })
			Debris:AddItem(beam, 0.3)
			Fx.sound("swing", 0.6, 1.4, at)
			Fx.burst("glitter", ground + Vector3.new(0, 2, 0), c2, 10, 1.2)
			if hooks.shake and close then
				hooks.shake(0.25)
			end
		end)
	end
	-- 4) 일식: 해와 달이 머리 위에서 겹친다. 달이 검게 물들고 해는 그 뒤에서 불꽃 테가 된다
	task.delay(eclipseAt - 0.45, function()
		tween(sun, 0.45, { Position = top, Size = Vector3.new(19, 19, 19) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(sunGlow, 0.45, { Position = top, Size = Vector3.new(30, 30, 30) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local front = top - look * 7 -- 시전자 쪽에서 보아 해 앞에 달
		tween(moon, 0.45, { Position = front, Size = Vector3.new(17.5, 17.5, 17.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(moonShade, 0.45, { Position = front - look * 0.6, Size = Vector3.new(17.2, 17.2, 17.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	task.delay(eclipseAt, function()
		if not sun.Parent then
			return
		end
		moon.Color = Color3.fromRGB(8, 6, 12)
		moon.Material = Enum.Material.SmoothPlastic
		light.Brightness = 10
		light.Range = 90
		local corona = keep(piece(Vector3.new(1.2, 24, 24), Color3.fromRGB(255, 240, 200), Enum.Material.Neon, Enum.PartType.Cylinder, 0.15))
		corona.CFrame = CFrame.lookAt(top - look * 7.5, top - look * 20) * CFrame.Angles(0, math.rad(90), 0)
		tween(corona, 0.3, { Size = Vector3.new(1.2, 30, 30) }, Enum.EasingStyle.Back)
		local bead = keep(piece(Vector3.new(3, 3, 3), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, Enum.PartType.Ball, 0))
		bead.Position = top - look * 7.8 + right * 8.6 + Vector3.new(0, 1.5, 0)
		tween(bead, 0.5, { Size = Vector3.new(5, 5, 5) })
		if close then
			colorGrade(-0.6, 0.45, -0.18, Color3.fromRGB(255, 215, 170), finalAt - eclipseAt)
		end
		if hooks.flash and close then
			hooks.flash(Color3.fromRGB(255, 220, 150), 0.25)
		end
		Fx.ring(ground + Vector3.new(0, 0.5, 0), c, 4, R * 2.2, 0.6)
		Fx.sound("heavy", 1, 0.4, at)
		if hooks.shake and close then
			hooks.shake(1.2)
		end
	end)
	-- 5) 새벽: 일식이 터지고 빛이 돌아온다
	task.delay(finalAt, function()
		local nova = piece(Vector3.new(10, 10, 10), Color3.fromRGB(255, 245, 215), Enum.Material.Neon, Enum.PartType.Ball, 0)
		nova.Position = top
		tween(nova, 0.5, { Size = Vector3.new(R * 2.2, R * 2.2, R * 2.2), Transparency = 1 })
		Debris:AddItem(nova, 0.55)
		local dome = piece(Vector3.new(6, 6, 6), c, Enum.Material.ForceField, Enum.PartType.Ball, 0)
		dome.Position = ground
		tween(dome, 0.6, { Size = Vector3.new(R * 2.4, R * 1.2, R * 2.4), Transparency = 1 })
		Debris:AddItem(dome, 0.65)
		for k = 0, 4 do
			task.delay(k * 0.08, function()
				Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 6, R * 2.8, 0.8)
			end)
		end
		Fx.burst("ember", top, c, 40, 2.2)
		Fx.burst("glitter", ground + Vector3.new(0, 3, 0), c2, 40, 2.2)
		Fx.flash(ground + Vector3.new(0, 6, 0), Color3.fromRGB(255, 230, 180), 60, 8, 0.9)
		fadeAll(parts, 4, 0.08)
		if close then
			-- 동이 트는 빛: 잠깐 따뜻하게 밝았다가 원래대로
			pcall(tween, Lighting, 0.25, { ExposureCompensation = exposureBase + 0.6 })
			colorGrade(0.15, 0.1, 0.12, Color3.fromRGB(255, 225, 190), 0.5)
			task.delay(0.35, function()
				nightCount = math.max(0, nightCount - 1)
				if nightCount == 0 then
					pcall(tween, Lighting, 1.2, { ExposureCompensation = exposureBase })
				end
			end)
		end
		if hooks.flash and near(at, 130) then
			hooks.flash(Color3.fromRGB(255, 250, 235), 0.7)
		end
		if hooks.shake and near(at, 130) then
			hooks.shake(3)
			boom(at, 3)
		end
		Fx.sound("heavy", 1, 0.2, at)
	end)
end

-- 일월동천의 빛살: 검은 해에서 적마다 금빛 빛기둥이 내리꽂힌다
function H.eclipseBeams(data: any)
	local c, c2 = sunMoonColors(data.style)
	local top = eclipseTop(data.at)
	for i, spot in ipairs(data.spots or {}) do
		task.delay((i - 1) * 0.03, function()
			local d = (spot - top).Magnitude
			local beam = piece(Vector3.new(2.6, 2.6, d), Color3.fromRGB(255, 225, 150), Enum.Material.Neon, nil, 0.05)
			beam.CFrame = CFrame.lookAt((top + spot) / 2, spot)
			tween(beam, 0.35, { Size = Vector3.new(0.2, 0.2, d), Transparency = 1 })
			Debris:AddItem(beam, 0.4)
			local core = piece(Vector3.new(0.9, 0.9, d), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, nil, 0)
			core.CFrame = beam.CFrame
			tween(core, 0.25, { Size = Vector3.new(0.1, 0.1, d), Transparency = 1 })
			Debris:AddItem(core, 0.3)
			Fx.ring(spot - Vector3.new(0, 2.3, 0), i % 2 == 0 and c2 or c, 1, 12, 0.35)
			Fx.burst("spark", spot, c, 10, 1.2)
		end)
	end
	Fx.flash(top, c, 60, 6, 0.4)
	Fx.sound("hit", 1, 0.7, data.at)
	if hooks.shake and near(data.at, 100) then
		hooks.shake(1.4)
		boom(data.at, 1.4)
	end
end

-- 창해일소: 하늘을 가리는 해일. 물의 벽(기둥 열둘)이 일어서서 앞으로 밀려가고 꼭대기엔 하얀 물마루가 부서진다
function H.tsunami(data: any)
	local c, c2 = styleColors(data.style)
	local from: Vector3 = data.from
	local dir: Vector3 = data.dir
	local W = data.width or 50
	local speed, dur, delay = data.speed or 34, data.dur or 1.8, data.delay or 0.5
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local ground = from - Vector3.new(0, 2.4, 0)
	local cols = 12
	local H0 = 18
	local body: { BasePart } = {}
	local crest: { BasePart } = {}
	for i = 0, cols - 1 do
		local u = (i + 0.5) / cols - 0.5
		local w = piece(Vector3.new(W / cols + 1.2, 1, 8), c:Lerp(Color3.fromRGB(10, 40, 90), 0.25), Enum.Material.Glass, nil, 0.2)
		local cr = piece(Vector3.new(W / cols + 1.4, 2.4, 5), c2, Enum.Material.SmoothPlastic, nil, 0.1)
		table.insert(body, w)
		table.insert(crest, cr)
		local _ = u
	end
	-- 바다가 등 뒤에서 일어선다: 시전자 뒤로 물이 솟구치는 연출
	Fx.burst("glitter", from + Vector3.new(0, 4, 0), c2, 30, 2)
	Fx.sound("heavy", 0.6, 0.6, from)
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		local moving = math.max(0, t - delay)
		if t > delay + dur then
			conn:Disconnect()
			for k, p in ipairs(body) do
				tween(p, 0.3, { Transparency = 1 })
				tween(crest[k], 0.3, { Transparency = 1 })
				Debris:AddItem(p, 0.35)
				Debris:AddItem(crest[k], 0.35)
			end
			return
		end
		local rise = math.min(1, t / math.max(0.1, delay))
		local h = H0 * (0.25 + 0.75 * rise)
		local front = ground + dir * (speed * moving)
		for i, p in ipairs(body) do
			local u = (i - 0.5) / cols - 0.5
			-- 가운데가 조금 앞서고 높다 (휘어진 물마루)
			local bow = (1 - (u * 2) ^ 2)
			local hh = h * (0.8 + 0.25 * bow) + math.sin(t * 9 + i) * 0.6
			local at = front + right * (u * W) + dir * (bow * 3)
			p.Size = Vector3.new(W / cols + 1.2, hh, 8)
			p.CFrame = CFrame.lookAt(at + Vector3.new(0, hh / 2, 0), at + Vector3.new(0, hh / 2, 0) + dir) * CFrame.Angles(math.rad(-8), 0, 0)
			local cr = crest[i]
			cr.CFrame = CFrame.lookAt(at + Vector3.new(0, hh + 0.6, 0) + dir * 2.4, at + Vector3.new(0, hh + 0.6, 0) + dir * 6) * CFrame.Angles(math.rad(-35), 0, 0)
		end
		if moving > 0 and math.random() < 0.35 then
			local u = math.random() - 0.5
			Fx.burst("glitter", front + right * (u * W) + Vector3.new(0, h, 0) + dir * 3, c2, 6, 1.4)
		end
	end)
	task.delay(delay, function()
		if hooks.shake and near(from, 120) then
			hooks.shake(1.2)
		end
		Fx.sound("heavy", 0.9, 0.5, from)
	end)
end

-- 해일이 부서진다: 큰 물보라 반구, 고리 셋, 남은 소용돌이가 1초 돈다
function H.tsunamiCrash(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local r = data.radius or 22
	local ground = at - Vector3.new(0, 2.4, 0)
	local dome = piece(Vector3.new(6, 6, 6), c2, Enum.Material.Glass, Enum.PartType.Ball, 0.2)
	dome.Position = ground
	tween(dome, 0.45, { Size = Vector3.new(r * 2.4, r * 1.3, r * 2.4), Transparency = 1 })
	Debris:AddItem(dome, 0.5)
	for k = 0, 2 do
		task.delay(k * 0.07, function()
			Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 4, r * (2.4 + k * 0.4), 0.6)
		end)
	end
	-- 소용돌이: 바닥의 둥근 물과 도는 물줄기
	local pool = piece(Vector3.new(0.3, r * 1.6, r * 1.6), c, Enum.Material.Glass, Enum.PartType.Cylinder, 0.3)
	pool.CFrame = CFrame.new(ground + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	fade(pool, 1.0, 0.4)
	local arms: { BasePart } = {}
	for k = 0, 5 do
		local arm = piece(Vector3.new(0.6, 0.5, r * 0.8), k % 2 == 0 and c2 or c, Enum.Material.Glass, nil, 0.2)
		table.insert(arms, arm)
	end
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t > 1.3 then
			conn:Disconnect()
			for _, a in ipairs(arms) do
				a:Destroy()
			end
			return
		end
		for k, a in ipairs(arms) do
			local ang = k / #arms * math.pi * 2 + t * 5
			local rr = r * 0.45 * (1 - t / 1.6)
			local p = ground + Vector3.new(math.cos(ang) * rr, 0.6, math.sin(ang) * rr)
			a.CFrame = CFrame.lookAt(p, p + Vector3.new(-math.sin(ang), 0, math.cos(ang)))
			a.Transparency = 0.2 + 0.8 * (t / 1.3)
		end
	end)
	Fx.burst("glitter", at, c2, 40, 2.2)
	Fx.flash(at, c, 50, 5, 0.5)
	Fx.sound("heavy", 1, 0.4, at)
	if hooks.shake and near(at, 110) then
		hooks.shake(2.2)
		boom(at, 2.2)
	end
end

-- 역행보: 지나온 길을 따라 시간이 거꾸로 감긴다 (푸른 빛줄기와 되감기는 잔상 셋)
function H.rewind(data: any)
	local c, c2 = styleColors(data.style)
	local from: Vector3, to: Vector3 = data.from, data.to
	local d = (to - from).Magnitude
	if d < 0.5 then
		return
	end
	local line = piece(Vector3.new(1.2, 1.2, d), c, Enum.Material.Neon, nil, 0.2)
	line.CFrame = CFrame.lookAt((from + to) / 2, to)
	tween(line, 0.35, { Size = Vector3.new(0.1, 0.1, d), Transparency = 1 })
	Debris:AddItem(line, 0.4)
	for k = 1, 3 do
		local p = from:Lerp(to, k / 4)
		local ghost = piece(Vector3.new(2, 5, 1), k % 2 == 0 and c2 or c, Enum.Material.ForceField, nil, 0.2)
		ghost.CFrame = CFrame.lookAt(p, p + (to - from))
		tween(ghost, 0.4, { Transparency = 1, Size = Vector3.new(0.5, 5, 0.5) })
		Debris:AddItem(ghost, 0.45)
	end
	for _, at in ipairs({ from, to }) do
		Fx.ring(at - Vector3.new(0, 2.3, 0), c2, 1, 10, 0.35)
	end
	Fx.burst("glitter", to, c2, 14, 1.2)
	Fx.sound("swing", 0.6, 0.6, to)
end

-- 만겁귀환: 하늘에 거대한 시계가 열린다. 열두 눈금, 거꾸로 도는 두 바늘, 종이 울릴 때마다 눈금이 하나씩 켜지고 자정에 깨진다
function H.clock(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local delay, bells, every = data.delay or 0.6, data.bells or 12, data.every or 0.17
	local caster = rootOf(data.m)
	local look = caster and flat(caster.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local center = at + Vector3.new(0, 34, 0) - look * 6
	local face = CFrame.lookAt(center, center - look) -- 시전자 쪽을 바라보는 시계판
	local R = 22
	local close = near(at, 160)
	local parts: { BasePart } = {}
	local function keep(p: BasePart): BasePart
		table.insert(parts, p)
		return p
	end
	if close then
		colorGrade(-0.55, 0.3, -0.05, Color3.fromRGB(190, 215, 255), delay + bells * every + 0.3)
	end
	-- 시계판: 둥근 테 (마흔여덟 조각), 안쪽의 옅은 판
	local disc = keep(piece(Vector3.new(0.6, 1, 1), Color3.fromRGB(20, 30, 50), Enum.Material.Glass, Enum.PartType.Cylinder, 0.35))
	disc.CFrame = face * CFrame.Angles(0, math.rad(90), 0)
	tween(disc, 0.4, { Size = Vector3.new(0.6, R * 2, R * 2) }, Enum.EasingStyle.Back)
	for k = 0, 47 do
		local a = k / 48 * math.pi * 2
		local seg = keep(piece(Vector3.new(0.8, R * 2 * math.pi / 48 * 1.05, 0.8), c, Enum.Material.Neon, nil, 1))
		seg.CFrame = face * CFrame.new(math.cos(a) * R, math.sin(a) * R, 0) * CFrame.Angles(0, 0, a)
		task.delay(k * 0.006, function()
			if seg.Parent then
				tween(seg, 0.2, { Transparency = 0.05 })
			end
		end)
	end
	-- 열두 눈금 (종이 울릴 때마다 하나씩 금빛으로 켜진다)
	local marks: { BasePart } = {}
	for k = 0, 11 do
		local a = math.pi / 2 - k / 12 * math.pi * 2
		local m = keep(piece(Vector3.new(1.2, k % 3 == 0 and 4.5 or 3, 0.8), c, Enum.Material.Neon, nil, 0.2))
		m.CFrame = face * CFrame.new(math.cos(a) * (R - 3), math.sin(a) * (R - 3), 0) * CFrame.Angles(0, 0, a - math.pi / 2)
		table.insert(marks, m)
	end
	-- 두 바늘: 거꾸로 빠르게 돈다
	local hourH = keep(piece(Vector3.new(1.6, R * 0.55, 0.8), c2, Enum.Material.Neon, nil, 0))
	local minH = keep(piece(Vector3.new(1, R * 0.85, 0.8), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, nil, 0))
	local hub = keep(piece(Vector3.new(3, 3, 3), c2, Enum.Material.Neon, Enum.PartType.Ball, 0))
	hub.CFrame = face
	local start = os.clock()
	local total = delay + bells * every + 0.25
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - start
		if t > total or not hourH.Parent then
			conn:Disconnect()
			return
		end
		local spin = t < delay and -t * 8 or -(delay * 8) - (t - delay) * 2.2
		hourH.CFrame = face * CFrame.Angles(0, 0, spin * 0.25) * CFrame.new(0, R * 0.27, -0.6)
		minH.CFrame = face * CFrame.Angles(0, 0, spin) * CFrame.new(0, R * 0.42, -0.8)
	end)
	Fx.text(at + Vector3.new(0, 12, 0), "만겁귀환", c2, 54, 1.6)
	-- 종: 눈금이 하나씩 켜지고 시계판에서 땅으로 빛이 울린다
	for i = 1, bells do
		task.delay(delay + (i - 1) * every, function()
			local m = marks[((i - 1) % 12) + 1]
			if m and m.Parent then
				m.Color = c2
				m.Size = m.Size * 1.3
			end
			Fx.ring(at - Vector3.new(0, 2.2, 0), i % 2 == 0 and c or c2, 4, (data.radius or 55) * 1.6, 0.3)
			Fx.sound("ping", 0.5, 0.8 + i * 0.03, at)
			if hooks.shake and close then
				hooks.shake(0.25)
			end
		end)
	end
	-- 자정: 시계가 깨지며 둘레에 빛이 쏟아진다
	task.delay(total, function()
		fadeAll(parts, 4, 0.06)
		local nova = piece(Vector3.new(6, 6, 6), Color3.fromRGB(235, 245, 255), Enum.Material.Neon, Enum.PartType.Ball, 0)
		nova.Position = center
		tween(nova, 0.45, { Size = Vector3.new(R * 4, R * 4, R * 4), Transparency = 1 })
		Debris:AddItem(nova, 0.5)
		for k = 0, 2 do
			task.delay(k * 0.07, function()
				Fx.ring(at - Vector3.new(0, 2.2 - k, 0), k % 2 == 0 and c or c2, 6, (data.radius or 55) * 2.4, 0.7)
			end)
		end
		Fx.burst("glitter", at, c2, 40, 2.2)
		if hooks.flash and close then
			hooks.flash(Color3.fromRGB(230, 240, 255), 0.6)
		end
		if hooks.shake and close then
			hooks.shake(3)
			boom(at, 3)
		end
		Fx.sound("heavy", 1, 0.3, at)
	end)
end

-- 열화천멸: 시전자에게서 적마다 용암 고랑이 땅을 가르며 뻗고 적 발밑에서 불기둥이 솟는다. 마지막에 내 자리에서 화산이 터진다
function H.eruption(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local ground = at - Vector3.new(0, 2.3, 0)
	local delay, stagger, finalAt = data.delay or 0.6, data.stagger or 0.08, data.finalAt or 1.7
	local LAVA = Color3.fromRGB(255, 110, 30)
	local close = near(at, 140)
	if close then
		colorGrade(0.1, 0.25, -0.05, Color3.fromRGB(255, 200, 170), finalAt + 0.3)
	end
	local cracks: { BasePart } = {}
	for i, spot in ipairs(data.spots or {}) do
		local g = Vector3.new(spot.X, ground.Y, spot.Z)
		local d = (g - ground).Magnitude
		if d > 1 then
			local crack = piece(Vector3.new(0.8, 0.25, 0.1), LAVA, Enum.Material.Neon, nil, 0)
			crack.CFrame = CFrame.lookAt(ground + Vector3.new(0, 0.15, 0), g + Vector3.new(0, 0.15, 0))
			tween(crack, delay * 0.8, { Size = Vector3.new(0.8, 0.25, d), CFrame = CFrame.lookAt((ground + g) / 2 + Vector3.new(0, 0.15, 0), g + Vector3.new(0, 0.15, 0)) })
			table.insert(cracks, crack)
		end
		task.delay(delay + (i - 1) * stagger, function()
			local col = piece(Vector3.new(30, 7, 7), LAVA, Enum.Material.Neon, Enum.PartType.Cylinder, 0.1)
			col.CFrame = CFrame.new(g + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90))
			tween(col, 0.45, { Size = Vector3.new(34, 0.6, 0.6), Transparency = 1 })
			Debris:AddItem(col, 0.5)
			local core = piece(Vector3.new(30, 3, 3), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0)
			core.CFrame = col.CFrame
			tween(core, 0.3, { Size = Vector3.new(34, 0.2, 0.2), Transparency = 1 })
			Debris:AddItem(core, 0.35)
			Fx.ring(g + Vector3.new(0, 0.3, 0), c, 2, 16, 0.4)
			Fx.burst("ember", g + Vector3.new(0, 2, 0), c, 16, 1.4)
			Fx.debris(g, 5, 12, Color3.fromRGB(60, 45, 40))
		end)
	end
	-- 화산: 발밑이 붉게 끓다가 크게 터진다
	local pool = piece(Vector3.new(0.3, 2, 2), LAVA, Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
	pool.CFrame = CFrame.new(ground + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(pool, finalAt, { Size = Vector3.new(0.3, (data.finalRadius or 18) * 2, (data.finalRadius or 18) * 2) })
	Fx.text(at + Vector3.new(0, 10, 0), "열화천멸", Color3.fromRGB(255, 200, 120), 50, 1.4)
	task.delay(finalAt, function()
		local r = data.finalRadius or 18
		local blast = piece(Vector3.new(60, r * 0.8, r * 0.8), LAVA, Enum.Material.Neon, Enum.PartType.Cylinder, 0)
		blast.CFrame = CFrame.new(ground + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(blast, 0.6, { Size = Vector3.new(70, r * 2.2, r * 2.2), Transparency = 1 })
		Debris:AddItem(blast, 0.65)
		local dome = piece(Vector3.new(4, 4, 4), c2, Enum.Material.Neon, Enum.PartType.Ball, 0)
		dome.Position = ground
		tween(dome, 0.4, { Size = Vector3.new(r * 2.6, r * 1.6, r * 2.6), Transparency = 1, Color = LAVA })
		Debris:AddItem(dome, 0.45)
		for k = 0, 2 do
			task.delay(k * 0.07, function()
				Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 4, r * (2.6 + k * 0.5), 0.6)
			end)
		end
		Fx.burst("ember", at, c, 50, 2.4)
		Fx.burst("smoke", at, Color3.fromRGB(70, 55, 50), 16, 2.2)
		Fx.debris(ground, 12, 26, Color3.fromRGB(60, 45, 40))
		Fx.flash(at, LAVA, 60, 8, 0.8)
		fade(pool, 0.2, 0.5)
		for _, cr in ipairs(cracks) do
			fade(cr, 0, 0.5)
		end
		if hooks.flash and close then
			hooks.flash(Color3.fromRGB(255, 200, 140), 0.5)
		end
		if hooks.shake and close then
			hooks.shake(3)
			boom(at, 3)
		end
		Fx.sound("heavy", 1, 0.35, at)
	end)
end

-- 성하 성하강림: 하늘이 짙푸르게 어두워지고 머리 위에 세 팔 은하가 돌며 열린다.
-- 별이 나선 순서대로 하나씩 떨어져 땅에 꽂히고 마지막에 은하의 심장이 내려와 터진다
function H.galaxy(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local ground = at - Vector3.new(0, 2.4, 0)
	local R = data.radius or 32
	local delay, stagger, finalAt = data.delay or 0.8, data.stagger or 0.09, data.finalAt or 3.3
	local close = near(at, 160)
	if close then
		colorGrade(0.2, 0.3, -0.18, Color3.fromRGB(150, 165, 255), finalAt + 0.2)
	end
	local sky = at + Vector3.new(0, 42, 0)
	local arms: { BasePart } = {}
	local armInfo: { { a: number, r: number } } = {}
	for arm = 0, 2 do
		for k = 1, 16 do
			local t = k / 16
			local size = 2.6 - t * 1.6
			local p = piece(Vector3.new(size, size, size), c:Lerp(c2, t), Enum.Material.Neon, Enum.PartType.Ball, 0.1 + t * 0.4)
			p.Position = sky
			table.insert(arms, p)
			table.insert(armInfo, { a = arm * math.pi * 2 / 3 + t * 2.6, r = 3 + t * R * 0.9 })
		end
	end
	local core = piece(Vector3.new(2, 2, 2), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, Enum.PartType.Ball, 0)
	core.Position = sky
	tween(core, delay, { Size = Vector3.new(9, 9, 9) })
	local halo = piece(Vector3.new(0.3, 2, 2), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0.5)
	halo.CFrame = CFrame.new(sky) * CFrame.Angles(0, 0, math.rad(90))
	tween(halo, delay, { Size = Vector3.new(0.3, R * 2.2, R * 2.2) })
	Fx.text(at + Vector3.new(0, 12, 0), "성하강림", c2, 56, 1.6)
	Fx.sound("heavy", 1, 0.45, at)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		-- 심장이 터지는 순간 멈춘다 (그 뒤로는 조각이 사라진다)
		if t >= finalAt or not halo.Parent then
			conn:Disconnect()
			return
		end
		local open = math.clamp(t / delay, 0, 1)
		for i, p in ipairs(arms) do
			local info = armInfo[i]
			local a = info.a + t * 0.9
			local r = info.r * open
			p.Position = sky + Vector3.new(math.cos(a) * r, math.sin(a * 2 + t) * 1.2, math.sin(a) * r)
		end
		halo.CFrame = CFrame.new(sky) * CFrame.Angles(0, t * 0.6, math.rad(90))
	end)
	-- 별이 하나씩 떨어진다
	for i, p in ipairs(data.points or {}) do
		task.delay(delay + (i - 1) * stagger, function()
			local g = Vector3.new(p.X, ground.Y, p.Z)
			local from = sky + Vector3.new((math.random() - 0.5) * 16, 0, (math.random() - 0.5) * 16)
			local star = piece(Vector3.new(1.6, 1.6, 1.6), c2, Enum.Material.Neon, Enum.PartType.Ball, 0)
			star.Position = from
			tween(star, 0.18, { Position = g + Vector3.new(0, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.18, function()
				star:Destroy()
				Fx.ring(g + Vector3.new(0, 0.3, 0), i % 2 == 0 and c or c2, 1, 14, 0.35)
				Fx.burst("glitter", g + Vector3.new(0, 1, 0), c2, 8, 1)
				if i % 3 == 0 and hooks.shake and close then
					hooks.shake(0.5)
				end
			end)
			local trail = piece(Vector3.new(0.4, 0.4, 0.4), c, Enum.Material.Neon, nil, 0.2)
			local mid = (from + g) / 2
			trail.CFrame = CFrame.lookAt(mid, g)
			tween(trail, 0.18, { Size = Vector3.new(0.6, 0.6, (from - g).Magnitude) })
			fade(trail, 0.18, 0.2)
		end)
	end
	-- 은하의 심장이 내려와 터진다
	task.delay(finalAt - 0.35, function()
		tween(core, 0.35, { Position = ground + Vector3.new(0, 2, 0), Size = Vector3.new(5, 5, 5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end)
	task.delay(finalAt, function()
		core:Destroy()
		for _, p in ipairs(arms) do
			tween(p, 0.3, { Transparency = 1, Position = p.Position + Vector3.new(0, 10, 0) })
			Debris:AddItem(p, 0.35)
		end
		fade(halo, 0, 0.3)
		local fr = data.finalRadius or 20
		local nova = piece(Vector3.new(4, 4, 4), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, Enum.PartType.Ball, 0)
		nova.Position = ground
		tween(nova, 0.45, { Size = Vector3.new(fr * 2.6, fr * 2.6, fr * 2.6), Transparency = 1, Color = c2 })
		Debris:AddItem(nova, 0.5)
		for k = 0, 2 do
			task.delay(k * 0.07, function()
				Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c2 or c, 4, fr * (2.4 + k * 0.5), 0.6)
			end)
		end
		Fx.burst("glitter", at, c2, 60, 2.4)
		Fx.flash(at, c2, 80, 9, 0.8)
		if hooks.flash and close then
			hooks.flash(Color3.fromRGB(255, 250, 230), 0.45)
		end
		if hooks.shake and close then
			hooks.shake(3.2)
			boom(at, 3.2)
		end
		Fx.sound("heavy", 1, 0.3, at)
	end)
end

-- 아공 아공간: 그 자리에 바깥과 끊긴 공간이 열린다 (10초). 검보랏빛 막, 바닥의 빛 격자, 도는 세 고리,
-- 떠다니는 유리 조각. 째깍일 때마다 공간이 베이고 끝에 막이 오그라들며 터진다
function H.subspace(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local ground = at - Vector3.new(0, 2.4, 0)
	local R = data.radius or 30
	local dur, every, delay = data.dur or 10, data.every or 0.4, data.delay or 0.6
	local close = near(at, R + 40)
	local parts: { BasePart } = {}
	local function keep(p: BasePart): BasePart
		table.insert(parts, p)
		return p
	end
	-- 막: 바깥 유리 + 안쪽 일렁이는 막
	local shell = keep(piece(Vector3.new(2, 2, 2), Color3.fromRGB(25, 10, 50), Enum.Material.Glass, Enum.PartType.Ball, 0.5))
	shell.Position = ground
	tween(shell, delay, { Size = Vector3.new(R * 2, R * 2, R * 2) }, Enum.EasingStyle.Back)
	local film = keep(piece(Vector3.new(2, 2, 2), c2, Enum.Material.ForceField, Enum.PartType.Ball, 0))
	film.Position = ground
	tween(film, delay, { Size = Vector3.new(R * 1.96, R * 1.96, R * 1.96) }, Enum.EasingStyle.Back)
	-- 바닥: 어두운 원판, 빛 격자 (방사선 여덟과 동심원 셋)
	local floor = keep(piece(Vector3.new(0.3, R * 2, R * 2), Color3.fromRGB(15, 5, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.15))
	floor.CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	for k = 0, 7 do
		local line = keep(piece(Vector3.new(0.25, 0.1, R * 2), c2, Enum.Material.Neon, nil, 0.2))
		line.CFrame = CFrame.new(ground + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, k * math.pi / 8, 0)
	end
	for k = 1, 3 do
		local ring = keep(piece(Vector3.new(0.2, R * 2 * k / 3.2, R * 2 * k / 3.2), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.55))
		ring.CFrame = CFrame.new(ground + Vector3.new(0, 0.2 + k * 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	-- 도는 세 고리 (서로 다른 축)
	local rings: { { BasePart } } = {}
	for r = 1, 3 do
		local list = {}
		for k = 1, 18 do
			table.insert(list, keep(piece(Vector3.new(0.6, 0.6, 2.4), r == 2 and c2 or c, Enum.Material.Neon, nil, 0.1)))
		end
		table.insert(rings, list)
	end
	-- 떠다니는 유리 조각
	local cubes: { { p: BasePart, a: number, r: number, h: number, s: number } } = {}
	for k = 1, 16 do
		local size = 0.8 + math.random() * 2.2
		local p = keep(piece(Vector3.new(size, size, size), k % 2 == 0 and c or c2, Enum.Material.Glass, nil, 0.25))
		table.insert(cubes, { p = p, a = math.random() * math.pi * 2, r = R * (0.3 + math.random() * 0.6), h = 2 + math.random() * R * 0.6, s = (math.random() < 0.5 and -1 or 1) * (0.3 + math.random() * 0.5) })
	end
	if close then
		colorGrade(-0.55, 0.25, -0.05, Color3.fromRGB(205, 195, 255), dur)
		if hooks.flash then
			hooks.flash(c2, 0.3)
		end
	end
	Fx.text(at + Vector3.new(0, 12, 0), "아공간", c2, 56, 1.6)
	Fx.sound("heavy", 1, 0.4, at)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local center = ground + Vector3.new(0, R * 0.45, 0)
		for r, list in ipairs(rings) do
			local axis = r == 1 and CFrame.Angles(t * 0.8, 0, 0) or (r == 2 and CFrame.Angles(0, 0, t * 0.6 + 1) or CFrame.Angles(t * 0.5, t * 0.7, 0))
			local rr = R * (0.55 + r * 0.12)
			for k, p in ipairs(list) do
				local a = k / #list * math.pi * 2 + t * (r % 2 == 0 and -0.9 or 0.9)
				local pos = (CFrame.new(center) * axis * CFrame.new(math.cos(a) * rr, 0, math.sin(a) * rr))
				p.CFrame = CFrame.lookAt(pos.Position, (CFrame.new(center) * axis * CFrame.new(math.cos(a + 0.1) * rr, 0, math.sin(a + 0.1) * rr)).Position)
			end
		end
		for _, cb in ipairs(cubes) do
			local a = cb.a + t * cb.s
			cb.p.CFrame = CFrame.new(ground + Vector3.new(math.cos(a) * cb.r, cb.h + math.sin(t * 1.3 + cb.a) * 1.5, math.sin(a) * cb.r)) * CFrame.Angles(t * cb.s, t, 0)
		end
		if t > dur then
			conn:Disconnect()
		end
	end)
	-- 째깍일 때마다: 공간을 가르는 빛줄기 (가끔 거울 조각이 깨진다)
	local n = math.floor((dur - delay) / every)
	for i = 0, n - 1 do
		task.delay(delay + i * every, function()
			local a = math.random() * math.pi * 2
			local d = Vector3.new(math.cos(a), (math.random() - 0.5) * 0.6, math.sin(a)).Unit
			local mid = ground + Vector3.new((math.random() - 0.5) * R * 0.8, 2 + math.random() * R * 0.4, (math.random() - 0.5) * R * 0.8)
			local slash = piece(Vector3.new(0.35, 0.35, 0.35), i % 3 == 0 and c or c2, Enum.Material.Neon, nil, 0)
			slash.CFrame = CFrame.lookAt(mid, mid + d)
			tween(slash, 0.08, { Size = Vector3.new(0.5, 0.12, R * 1.6) })
			fade(slash, 0.08, 0.18)
			Fx.burst("spark", mid, c2, 6, 1)
			if i % 4 == 0 then
				for _ = 1, 5 do
					local sh = piece(Vector3.new(0.6, 1.4, 0.1), c2, Enum.Material.Glass, nil, 0.2)
					sh.CFrame = CFrame.new(mid) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
					tween(sh, 0.35, { CFrame = sh.CFrame * CFrame.new(0, 0, -4 - math.random() * 4), Transparency = 1 })
					Debris:AddItem(sh, 0.4)
				end
				if hooks.shake and close then
					hooks.shake(0.6)
				end
			end
		end)
	end
	-- 닫힘: 막이 한 점으로 오그라들었다가 터진다
	task.delay(dur, function()
		tween(shell, 0.3, { Size = Vector3.new(1, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(film, 0.3, { Size = Vector3.new(1, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.3, function()
			for _, p in ipairs(parts) do
				if p.Parent then
					tween(p, 0.2, { Transparency = 1 })
					Debris:AddItem(p, 0.25)
				end
			end
			for k = 0, 2 do
				task.delay(k * 0.07, function()
					Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 4, R * (2.2 + k * 0.4), 0.55)
				end)
			end
			Fx.burst("spark", at, c2, 50, 2.2)
			Fx.flash(at, c2, 70, 8, 0.7)
			if hooks.flash and close then
				hooks.flash(Color3.fromRGB(230, 255, 250), 0.4)
			end
			if hooks.shake and close then
				hooks.shake(3)
				boom(at, 3)
			end
			Fx.sound("heavy", 1, 0.3, at)
		end)
	end)
end

-- 무쌍 천하무쌍: 빛의 울타리가 솟아 둘레를 가두고 한가운데에서 여덟 번 몰아친 뒤 하늘로 쳐올린다
function H.arena(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local ground = at - Vector3.new(0, 2.3, 0)
	local r = data.radius or 26
	local delay, every, strikes, finalAt = data.delay or 0.5, data.every or 0.15, data.strikes or 8, data.finalAt or 1.9
	local close = near(at, 140)
	if close then
		colorGrade(-0.4, 0.3, -0.05, Color3.fromRGB(255, 225, 225), finalAt + 0.2)
	end
	-- 울타리: 둘레에 솟는 빛의 판과 바닥의 붉은 테
	local fence: { BasePart } = {}
	local n = 28
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = ground + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local panel = piece(Vector3.new(2 * math.pi * r / n, 0.2, 0.3), k % 2 == 0 and c or c2, Enum.Material.Neon, nil, 0.45)
		panel.CFrame = CFrame.lookAt(p, Vector3.new(ground.X, p.Y, ground.Z)) * CFrame.Angles(0, math.rad(90), 0)
		task.delay(k * 0.008, function()
			if panel.Parent then
				tween(panel, 0.25, { Size = Vector3.new(2 * math.pi * r / n, 14, 0.3), CFrame = panel.CFrame * CFrame.new(0, 7, 0) })
			end
		end)
		table.insert(fence, panel)
	end
	local rim = piece(Vector3.new(0.3, r * 2, r * 2), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.5)
	rim.CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	table.insert(fence, rim)
	Fx.text(at + Vector3.new(0, 10, 0), "천하무쌍", c2, 50, 1.4)
	-- 몰아치기: 한가운데에서 엇갈리는 베기
	for i = 0, strikes - 1 do
		task.delay(delay + i * every, function()
			local a = math.random() * math.pi * 2
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local mid = ground + Vector3.new(0, 3 + math.random() * 3, 0)
			local slash = piece(Vector3.new(0.4, 0.4, 0.4), i % 2 == 0 and c2 or c, Enum.Material.Neon, nil, 0)
			slash.CFrame = CFrame.lookAt(mid - d * 12, mid + d * 12) * CFrame.Angles(0, 0, math.random() * math.pi)
			slash.Position = mid
			tween(slash, 0.1, { Size = Vector3.new(0.5, 0.15, 28) })
			fade(slash, 0.1, 0.15)
			Fx.ring(mid, c, 2, 14, 0.2, d)
			Fx.burst("spark", mid, c2, 8, 1.2)
			if hooks.shake and close and i % 2 == 0 then
				hooks.shake(0.8)
			end
			Fx.sound("hit", 0.6, 1.1 + math.random() * 0.2, mid)
		end)
	end
	-- 마지막 한 주먹: 하늘로 솟는 붉은 기둥, 울타리가 산산이 흩어진다
	task.delay(finalAt, function()
		local col = piece(Vector3.new(90, 10, 10), c, Enum.Material.Neon, Enum.PartType.Cylinder, 0.05)
		col.CFrame = CFrame.new(ground + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(col, 0.5, { Size = Vector3.new(100, 0.5, 0.5), Transparency = 1 })
		Debris:AddItem(col, 0.55)
		local core = piece(Vector3.new(90, 4, 4), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0)
		core.CFrame = col.CFrame
		tween(core, 0.35, { Size = Vector3.new(100, 0.2, 0.2), Transparency = 1 })
		Debris:AddItem(core, 0.4)
		for k = 0, 2 do
			task.delay(k * 0.06, function()
				Fx.ring(ground + Vector3.new(0, 0.5 + k, 0), k % 2 == 0 and c or c2, 4, r * (2 + k * 0.4), 0.5)
			end)
		end
		for _, panel in ipairs(fence) do
			tween(panel, 0.35, { Transparency = 1, CFrame = panel.CFrame * CFrame.new(0, 6, 0) })
			Debris:AddItem(panel, 0.4)
		end
		Fx.burst("spark", at, c2, 40, 2)
		Fx.flash(at, c, 60, 8, 0.6)
		if hooks.flash and close then
			hooks.flash(Color3.fromRGB(255, 235, 235), 0.35)
		end
		if hooks.shake and close then
			hooks.shake(2.6)
			boom(at, 2.6)
		end
		Fx.sound("heavy", 1, 0.5, at)
	end)
	Debris:AddItem(rim, finalAt + 0.5)
end

-- 파천 중압 / 태초 창세 / 일월: 정해진 수만큼 맞히면 상대 자리에서 터진다
local pulseFlip = false
function H.pulse(data: any)
	local c, c2 = styleColors(data.style)
	local at: Vector3 = data.at
	local r = data.radius or 12
	local delay = data.delay or 0.3
	if data.fx == "time" then
		-- 영겁 정지: 상대 둘레가 푸른 유리 구슬에 갇혀 시간이 멎었다가 깨진다
		local bubble = piece(Vector3.new(1, 1, 1), c, Enum.Material.Glass, Enum.PartType.Ball, 0.55)
		bubble.Position = at
		tween(bubble, delay, { Size = Vector3.new(r * 1.6, r * 1.6, r * 1.6) }, Enum.EasingStyle.Back)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local tick = piece(Vector3.new(0.3, 1.4, 0.3), k % 3 == 0 and c2 or c, Enum.Material.Neon, nil, 0.1)
			tick.CFrame = CFrame.new(at - Vector3.new(0, 2.2, 0) + Vector3.new(math.cos(a) * r * 0.75, 0.7, math.sin(a) * r * 0.75))
			fade(tick, 1.3, 0.3)
		end
		task.delay(1.4, function()
			if bubble.Parent then
				tween(bubble, 0.2, { Size = bubble.Size * 1.3, Transparency = 1 })
				Debris:AddItem(bubble, 0.25)
			end
			Fx.burst("glitter", at, c2, 14, 1.4)
		end)
		Fx.text(at + Vector3.new(0, 5, 0), "◷", c2, 34, 0.8)
	elseif data.fx == "tide" then
		-- 창해 파도: 상대 자리에서 물기둥이 솟아 부서지며 둘레를 쓸어 낸다
		local g = at - Vector3.new(0, 2.4, 0)
		local col = piece(Vector3.new(2, r * 0.9, r * 0.9), c, Enum.Material.Glass, Enum.PartType.Cylinder, 0.2)
		col.CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90))
		tween(col, delay, { Size = Vector3.new(18, r * 0.9, r * 0.9), CFrame = CFrame.new(g + Vector3.new(0, 9, 0)) * CFrame.Angles(0, 0, math.rad(90)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(delay, function()
			tween(col, 0.3, { Size = Vector3.new(4, r * 2.2, r * 2.2), CFrame = CFrame.new(g + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 })
			Debris:AddItem(col, 0.35)
			Fx.ring(g + Vector3.new(0, 0.4, 0), c2, 2, r * 2.4, 0.4)
			Fx.burst("glitter", at, c2, 16, 1.4)
		end)
	elseif data.fx == "eclipse" then
		-- 일월: 해와 달이 번갈아 (해는 떨어져 터지고 달은 가로질러 벤다)
		pulseFlip = not pulseFlip
		if pulseFlip then
			local sun = piece(Vector3.new(3, 3, 3), c, Enum.Material.Neon, Enum.PartType.Ball, 0)
			sun.Position = at + Vector3.new(0, 26, 0)
			tween(sun, delay, { Position = at }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(sun, delay + 0.05)
			task.delay(delay, function()
				local nova = piece(Vector3.new(2, 2, 2), Color3.fromRGB(255, 235, 170), Enum.Material.Neon, Enum.PartType.Ball, 0)
				nova.Position = at
				tween(nova, 0.3, { Size = Vector3.new(r * 1.6, r * 1.6, r * 1.6), Transparency = 1 })
				Debris:AddItem(nova, 0.35)
				Fx.ring(at - Vector3.new(0, 2.3, 0), c, 2, r * 2.2, 0.4)
				Fx.burst("ember", at, c, 14, 1.2)
				Fx.flash(at, c, 26, 4, 0.35)
			end)
			Fx.text(at + Vector3.new(0, 5, 0), "☀", c, 34, 0.8)
		else
			local dir = Vector3.new(math.cos(math.random() * 6.28), 0, math.sin(math.random() * 6.28))
			local cf = CFrame.lookAt(at, at + dir)
			for k = 0, 8 do
				local a = math.rad(-75 + k * 18.75)
				local w = 1 - math.abs(k - 4) / 4
				local seg = piece(Vector3.new(r * 0.24, 0.25, 0.3 + w * 1.1), c2, Enum.Material.Neon, nil, 0.05)
				local lp = Vector3.new(math.sin(a) * r * 0.8, 0, -math.cos(a) * r * 0.8)
				seg.CFrame = cf * CFrame.new(0, 0, r * 0.9) * CFrame.new(lp) * CFrame.Angles(0, -a, 0)
				task.delay(delay * 0.5, function()
					tween(seg, delay * 0.6, { CFrame = cf * CFrame.new(0, 0, -r * 0.9) * CFrame.new(lp) * CFrame.Angles(0, -a, 0), Transparency = 1 })
				end)
				Debris:AddItem(seg, delay * 1.2 + 0.05)
			end
			task.delay(delay, function()
				Fx.ring(at - Vector3.new(0, 2.3, 0), c2, 2, r * 2, 0.35)
				Fx.burst("glitter", at, c2, 14, 1.2)
			end)
			Fx.text(at + Vector3.new(0, 5, 0), "☾", c2, 34, 0.8)
		end
	elseif data.fx == "gravity" then
		-- 중력 우물: 검은 구가 맺히며 둘레의 고리가 안으로 조여든다
		local well = piece(Vector3.new(0.5, 0.5, 0.5), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0)
		well.Position = at
		tween(well, delay, { Size = Vector3.new(4, 4, 4) }, Enum.EasingStyle.Back)
		for k = 0, 2 do
			task.delay(k * delay / 3, function()
				Fx.ring(at - Vector3.new(0, 2, 0), k % 2 == 0 and c or c2, r * 2, 1, delay)
			end)
		end
		task.delay(delay, function()
			tween(well, 0.15, { Size = Vector3.new(0.1, 0.1, 0.1) })
			Debris:AddItem(well, 0.2)
			Fx.ring(at - Vector3.new(0, 2.3, 0), c, 2, r * 2.4, 0.4)
			Fx.spark(at, c, 2, 12)
			local crater = piece(Vector3.new(0.2, r * 1.6, r * 1.6), Color3.fromRGB(20, 10, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.3)
			crater.CFrame = CFrame.new(at - Vector3.new(0, 2.35, 0)) * CFrame.Angles(0, 0, math.rad(90))
			fade(crater, 0.6, 0.4)
			if hooks.shake and near(at, 50) then
				hooks.shake(0.7)
				boom(at, 0.7)
			end
		end)
		Fx.text(at + Vector3.new(0, 5, 0), "중압", c2, 30, 0.8)
	else
		-- 창세 결정: 바닥에서 빛의 결정이 꽃처럼 피어 터진다
		local shards = {}
		for k = 0, 6 do
			local a = k / 7 * math.pi * 2
			local d = k == 0 and Vector3.zero or Vector3.new(math.cos(a), 0, math.sin(a))
			local base = at - Vector3.new(0, 2.4, 0) + d * 2.5
			local h = k == 0 and 9 or 6
			local s = piece(Vector3.new(1.4, 0.3, 1.4), k % 2 == 0 and c2 or Color3.fromRGB(255, 252, 240), Enum.Material.Glass, nil, 0.1)
			s.CFrame = CFrame.new(base) * CFrame.Angles(d.Z * 0.5, a, -d.X * 0.5) * CFrame.Angles(0, math.rad(45), 0)
			tween(s, delay * 0.7, { Size = Vector3.new(1.4, h, 1.4), CFrame = s.CFrame * CFrame.new(0, h / 2, 0) })
			table.insert(shards, s)
		end
		task.delay(delay, function()
			for _, s in ipairs(shards) do
				tween(s, 0.25, { Size = s.Size * 1.6, Transparency = 1 })
				Debris:AddItem(s, 0.3)
			end
			Fx.spark(at, c2, 2.4, 18)
			Fx.ring(at - Vector3.new(0, 2.3, 0), c2, 2, r * 2.2, 0.35)
		end)
	end
end

-- 파천·태초 기술의 다른 빛깔: 중력의 우물·낙하, 빛의 결정 기둥
function Ults.variant(data: any): boolean
	local c, c2 = styleColors(data.style)
	if data.fx == "gravity" and data.kind == "zone" then
		local at: Vector3 = data.at
		local r = data.radius or 12
		local dur = data.dur or 1.2
		local ground = at - Vector3.new(0, 2.4, 0)
		local pit = piece(Vector3.new(0.2, 2, 2), Color3.fromRGB(15, 5, 25), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.2)
		pit.CFrame = CFrame.new(ground + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(pit, 0.25, { Size = Vector3.new(0.2, r * 2, r * 2) })
		local core = piece(Vector3.new(0.5, 0.5, 0.5), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, Enum.PartType.Ball, 0)
		core.Position = ground + Vector3.new(0, 3, 0)
		tween(core, 0.3, { Size = Vector3.new(3.5, 3.5, 3.5) })
		local start = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - start
			if t > dur then
				conn:Disconnect()
				return
			end
			if math.random() < 0.5 then
				local a = math.random() * math.pi * 2
				local from = ground + Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r)
				local streak = piece(Vector3.new(0.3, 0.3, 2), math.random() < 0.5 and c or c2, Enum.Material.Neon, nil, 0.1)
				streak.CFrame = CFrame.lookAt(from, core.Position)
				tween(streak, 0.35, { CFrame = CFrame.lookAt(core.Position, core.Position + (core.Position - from)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(streak, 0.4)
			end
		end)
		for k = 0, math.floor(dur / 0.3) do
			task.delay(k * 0.3, function()
				Fx.ring(ground + Vector3.new(0, 0.4, 0), k % 2 == 0 and c or c2, r * 2, 2, 0.3)
			end)
		end
		fade(pit, dur, 0.3)
		fade(core, dur, 0.2)
		return true
	elseif data.fx == "gravity" and data.kind == "drop" then
		local at: Vector3 = data.at
		local r = data.radius or 13
		local ground = at - Vector3.new(0, 2.4, 0)
		local crater = piece(Vector3.new(0.2, r * 2, r * 2), Color3.fromRGB(20, 10, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.15)
		crater.CFrame = CFrame.new(ground + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		fade(crater, 1.2, 0.5)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local slab = piece(Vector3.new(r * 0.4, 1, 3), Color3.fromRGB(90, 80, 95), Enum.Material.Slate, nil, 0)
			slab.CFrame = CFrame.lookAt(ground + d * r * 0.85, ground + d * r * 2) * CFrame.Angles(math.rad(35), 0, 0)
			fade(slab, 1.0, 0.4)
		end
		Fx.ring(ground + Vector3.new(0, 0.5, 0), c, 2, r * 2.6, 0.45)
		Fx.ring(ground + Vector3.new(0, 1, 0), c2, 2, r * 2, 0.35)
		Fx.spark(at, c, 2.4, 16)
		Fx.sound("heavy", 1, 0.45, at)
		if hooks.shake and near(at, 70) then
			hooks.shake(1.6)
			boom(at, 1.6)
		end
		return true
	elseif data.fx == "time" and data.kind == "zone" then
		-- 정지된 시간: 바닥에 시계판, 도는 바늘, 째깍일 때마다 눈금이 번쩍
		local at: Vector3 = data.at
		local r = data.radius or 13
		local dur = data.dur or 2
		local g = at - Vector3.new(0, 2.3, 0)
		local plate = piece(Vector3.new(0.2, r * 2, r * 2), Color3.fromRGB(20, 30, 50), Enum.Material.Glass, Enum.PartType.Cylinder, 0.3)
		plate.CFrame = CFrame.new(g + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
		fade(plate, dur, 0.3)
		local ticks: { BasePart } = {}
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local tk = piece(Vector3.new(0.5, 0.3, k % 3 == 0 and 3 or 1.8), k % 3 == 0 and c2 or c, Enum.Material.Neon, nil, 0.1)
			local p = g + Vector3.new(math.cos(a) * r * 0.85, 0.3, math.sin(a) * r * 0.85)
			tk.CFrame = CFrame.lookAt(p, g + Vector3.new(0, 0.3, 0))
			fade(tk, dur, 0.3)
			table.insert(ticks, tk)
		end
		local handP = piece(Vector3.new(0.6, 0.3, r * 0.8), c2, Enum.Material.Neon, nil, 0)
		local dome = piece(Vector3.new(r * 2, r * 1.2, r * 2), c, Enum.Material.ForceField, Enum.PartType.Ball, 0.4)
		dome.Position = g
		fade(dome, dur, 0.3)
		local start = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.Heartbeat:Connect(function()
			local t = os.clock() - start
			if t > dur then
				conn:Disconnect()
				tween(handP, 0.2, { Transparency = 1 })
				Debris:AddItem(handP, 0.25)
				return
			end
			local a = t * 3
			local tip = Vector3.new(math.cos(a), 0, math.sin(a))
			handP.CFrame = CFrame.lookAt(g + Vector3.new(0, 0.5, 0) + tip * r * 0.4, g + Vector3.new(0, 0.5, 0) + tip * r)
		end)
		return true
	elseif data.fx == "tide" and data.kind == "pillar" then
		-- 해일벽: 물의 벽이 솟았다가 앞으로 무너진다
		local at: Vector3 = data.at
		local r = data.radius or 6
		local dir: Vector3 = data.dir or Vector3.new(0, 0, -1)
		local g = at - Vector3.new(0, 2.4, 0)
		local cf = CFrame.lookAt(g, g + dir)
		local wall = piece(Vector3.new(r * 2.4, 1, 3), c:Lerp(Color3.fromRGB(10, 40, 90), 0.2), Enum.Material.Glass, nil, 0.2)
		wall.CFrame = cf * CFrame.new(0, 0.5, 0)
		tween(wall, 0.15, { Size = Vector3.new(r * 2.4, 14, 3), CFrame = cf * CFrame.new(0, 7, 0) })
		local foam = piece(Vector3.new(r * 2.6, 1.4, 3.4), c2, Enum.Material.SmoothPlastic, nil, 0.1)
		foam.CFrame = cf * CFrame.new(0, 1, 0)
		tween(foam, 0.15, { CFrame = cf * CFrame.new(0, 14.5, 0) })
		task.delay(0.18, function()
			tween(wall, 0.3, { CFrame = cf * CFrame.new(0, 3, -6) * CFrame.Angles(math.rad(-70), 0, 0), Transparency = 1 })
			tween(foam, 0.3, { CFrame = cf * CFrame.new(0, 2, -12), Transparency = 1 })
			Fx.burst("glitter", at, c2, 10, 1.2)
		end)
		Debris:AddItem(wall, 0.55)
		Debris:AddItem(foam, 0.55)
		Fx.ring(g + Vector3.new(0, 0.4, 0), c2, 1, r * 2.2, 0.35)
		return true
	elseif data.fx == "sun" and data.kind == "strike" then
		-- 대일강림: 작은 해가 하늘에서 떨어져 불기둥이 되어 터진다
		-- (2.7.6판: 밤에는 월광낙하. 은빛 달이 떨어져 차가운 달빛 기둥이 되고 땅에는 그을음 대신 서리가 남는다)
		local st = type(data.style) == "string" and Config.STYLE_BY_ID[data.style]
		local night = st and st.night == true
		local at: Vector3 = data.at
		local r = data.radius or 8
		local ground = at - Vector3.new(0, 2.4, 0)
		local sun = piece(Vector3.new(5, 5, 5), c, Enum.Material.Neon, Enum.PartType.Ball, 0)
		sun.Position = ground + Vector3.new(0, 60, 0)
		local halo = piece(Vector3.new(8, 8, 8), night and Color3.fromRGB(205, 220, 255) or Color3.fromRGB(255, 220, 140), Enum.Material.ForceField, Enum.PartType.Ball, 0.2)
		halo.Position = sun.Position
		tween(sun, 0.18, { Position = ground + Vector3.new(0, 2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(halo, 0.18, { Position = ground + Vector3.new(0, 2, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(sun, 0.2)
		Debris:AddItem(halo, 0.2)
		task.delay(0.18, function()
			local pillar = piece(Vector3.new(40, r * 1.3, r * 1.3), night and Color3.fromRGB(150, 170, 255) or Color3.fromRGB(255, 160, 50), Enum.Material.Neon, Enum.PartType.Cylinder, 0.1)
			pillar.CFrame = CFrame.new(ground + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90))
			tween(pillar, 0.5, { Size = Vector3.new(46, 0.5, 0.5), Transparency = 1 })
			Debris:AddItem(pillar, 0.55)
			local core = piece(Vector3.new(40, r * 0.5, r * 0.5), night and Color3.fromRGB(235, 240, 255) or Color3.fromRGB(255, 245, 210), Enum.Material.Neon, Enum.PartType.Cylinder, 0)
			core.CFrame = pillar.CFrame
			tween(core, 0.35, { Size = Vector3.new(46, 0.2, 0.2), Transparency = 1 })
			Debris:AddItem(core, 0.4)
			local scorch = piece(Vector3.new(0.2, r * 2, r * 2), night and Color3.fromRGB(200, 222, 245) or Color3.fromRGB(60, 25, 10), night and Enum.Material.Ice or Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0.2)
			scorch.CFrame = CFrame.new(ground + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
			fade(scorch, 0.9, 0.5)
			Fx.ring(ground + Vector3.new(0, 0.5, 0), c, 2, r * 2.6, 0.45)
			Fx.burst(night and "glitter" or "ember", at, night and c2 or c, 20, 1.4)
			Fx.burst("smoke", at, night and Color3.fromRGB(150, 160, 200) or Color3.fromRGB(110, 80, 60), 6, 1.2)
			Fx.flash(at, c, 34, 5, 0.4)
			Fx.sound("heavy", 0.7, 0.9, at)
			if hooks.shake and near(at, 60) then
				hooks.shake(0.7)
				boom(at, 0.7)
			end
		end)
		return true
	elseif data.fx == "prism" and data.kind == "strike" then
		-- 창세주: 빛의 결정 기둥이 솟는다
		local at: Vector3 = data.at
		local r = data.radius or 7
		local ground = at - Vector3.new(0, 2.4, 0)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			local d = k == 0 and Vector3.zero or Vector3.new(math.cos(a), 0, math.sin(a))
			local h = k == 0 and 16 or 9
			local col = piece(Vector3.new(2.2, 0.3, 2.2), k == 0 and Color3.fromRGB(255, 252, 240) or c2, Enum.Material.Glass, nil, 0.05)
			col.CFrame = CFrame.new(ground + d * r * 0.45) * CFrame.Angles(d.Z * 0.35, 0, -d.X * 0.35) * CFrame.Angles(0, math.rad(45), 0)
			tween(col, 0.12, { Size = Vector3.new(2.2, h, 2.2), CFrame = col.CFrame * CFrame.new(0, h / 2, 0) })
			fade(col, 0.45, 0.35)
		end
		local beam = piece(Vector3.new(60, 1.5, 1.5), Color3.fromRGB(255, 250, 235), Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
		beam.CFrame = CFrame.new(ground + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(beam, 0.4, { Size = Vector3.new(60, 0.1, 0.1), Transparency = 1 })
		Debris:AddItem(beam, 0.45)
		Fx.ring(ground + Vector3.new(0, 0.4, 0), c2, 1, r * 2.2, 0.35)
		Fx.spark(at, c, 2, 10)
		return true
	end
	return false
end

-- 풍신 회오리
function H.tornado(data: any)
	local c, c2 = styleColors(data.style)
	local from, dir, speed, dur, r = data.from, data.dir, data.speed, data.dur, data.radius or 13
	local rings = {}
	for i = 1, 12 do
		local sz = r * (0.35 + i * 0.14)
		local ring = piece(Vector3.new(1.2, sz * 2, sz * 2), i % 2 == 0 and c or c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0.55)
		table.insert(rings, ring)
	end
	local debris = {}
	for i = 1, 16 do
		local d = piece(Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(130, 120, 100), Enum.Material.Slate, nil, 0)
		table.insert(debris, d)
		local _ = i
	end
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local base = from - Vector3.new(0, 2.4, 0) + dir * (speed * math.min(t, dur))
		for i, ring in ipairs(rings) do
			local y = i * 4.5
			local sway = Vector3.new(math.sin(t * 3 + i * 0.5), 0, math.cos(t * 2.5 + i * 0.5)) * (i * 0.4)
			ring.CFrame = CFrame.new(base + Vector3.new(0, y, 0) + sway) * CFrame.Angles(0, t * 8 + i, math.rad(90))
		end
		for i, d in ipairs(debris) do
			local a = t * 6 + i * 0.8
			local h = (i * 3.7 + t * 12) % 50
			local rr = r * (0.4 + h / 50)
			d.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * rr, h, math.sin(a) * rr)) * CFrame.Angles(a, a, 0)
		end
		if t > dur then
			conn:Disconnect()
			for _, p in ipairs(rings) do
				tween(p, 0.4, { Transparency = 1, Size = p.Size * 1.6 })
				Debris:AddItem(p, 0.45)
			end
			for _, p in ipairs(debris) do
				tween(p, 0.4, { Transparency = 1 })
				Debris:AddItem(p, 0.45)
			end
		end
	end)
	Fx.text(from + Vector3.new(0, 8, 0), "풍신강림", c, 44, 1.2)
	if hooks.shake and near(from, 80) then
		hooks.shake(0.8)
		boom(from, 0.8)
	end
end

-- 빛의 창 (천제의 창) / 하늘의 검 (천검강림·천위)
function Ults.spear(at: Vector3, dir: Vector3, styleId: any)
	local c, c2 = styleColors(styleId)
	local p = at + Vector3.new(0, 1.5, 0)
	local spear = piece(Vector3.new(0.6, 0.6, 11), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, nil, 0)
	local tip = piece(Vector3.new(1.4, 1.4, 2.6), c, Enum.Material.Neon, nil, 0)
	local d = flat(dir)
	spear.CFrame = CFrame.lookAt(p - d * 12, p)
	tip.CFrame = spear.CFrame * CFrame.new(0, 0, -6)
	tween(spear, 0.1, { CFrame = CFrame.lookAt(p, p + d) })
	tween(tip, 0.1, { CFrame = CFrame.lookAt(p, p + d) * CFrame.new(0, 0, -6) })
	fade(spear, 0.25, 0.25)
	fade(tip, 0.25, 0.25)
	Fx.ring(p, c2, 1, 7, 0.3, d)
end

function Ults.handles(kind: string): boolean
	return H[kind] ~= nil
end
function Ults.run(data: any)
	local f = H[data.kind]
	if f then
		f(data)
	end
end
-- 오의를 쓰는 순간: 몸에서 빛기둥이 솟고 빛이 모인다 (진짜 연출은 서버가 알려 준다)
function Ults.intro(styleId: any, model: Model)
	local r = rootOf(model)
	if not r then
		return
	end
	local c, c2 = styleColors(styleId)
	local col = piece(Vector3.new(60, 3, 3), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0.3)
	col.CFrame = CFrame.new(r.Position + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	tween(col, 0.5, { Size = Vector3.new(60, 0.3, 0.3), Transparency = 1 })
	Debris:AddItem(col, 0.55)
	Fx.ring(r.Position - Vector3.new(0, 2.4, 0), c, 14, 2, 0.4)
	-- 오의의 진: 발밑에 크게 펼쳐져 돈다
	Fx.sigil(r.Position - Vector3.new(0, 2.6, 0), 15, c, c2, 1.2)
	local st = type(styleId) == "string" and Config.STYLE_BY_ID[styleId]
	if st and st.awakenOf then
		-- 각성 권법의 오의: 진이 두 겹 (안쪽은 거꾸로), 머리 위에 거대한 眞, 하늘까지 닿는 빛기둥, 몸을 감는 번개
		Fx.sigil(r.Position - Vector3.new(0, 2.5, 0), 24, c2, c, 1.6)
		local anchor = piece(Vector3.new(0.2, 0.2, 0.2), c, Enum.Material.Neon, nil, 1)
		anchor.Position = r.Position + Vector3.new(0, 9, 0)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 260, 0, 260)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.MaxDistance = 260
		bb.Parent = anchor
		local glyph = Instance.new("TextLabel")
		glyph.Size = UDim2.fromScale(1, 1)
		glyph.BackgroundTransparency = 1
		glyph.Font = Enum.Font.GothamBlack
		glyph.TextScaled = true
		glyph.Text = "진"
		glyph.TextColor3 = c2
		glyph.TextStrokeTransparency = 0.2
		glyph.TextStrokeColor3 = c
		glyph.Parent = bb
		tween(anchor, 1.2, { Position = r.Position + Vector3.new(0, 15, 0) })
		task.delay(0.7, function()
			if glyph.Parent then
				tween(glyph, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
			end
		end)
		Debris:AddItem(anchor, 1.3)
		local sky = piece(Vector3.new(200, 5, 5), c2, Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
		sky.CFrame = CFrame.new(r.Position + Vector3.new(0, 100, 0)) * CFrame.Angles(0, 0, math.rad(90))
		tween(sky, 0.8, { Size = Vector3.new(200, 0.3, 0.3), Transparency = 1 })
		Debris:AddItem(sky, 0.85)
		for k = 0, 5 do
			task.delay(k * 0.08, function()
				local a = k / 6 * math.pi * 2
				local from = r.Position + Vector3.new(math.cos(a) * 6, 10, math.sin(a) * 6)
				Fx.lightning(from, r.Position + Vector3.new(math.cos(a + 1) * 2, -1, math.sin(a + 1) * 2), c2, 0.35)
			end)
		end
		Fx.burst("ember", r.Position, c, 30, 1.8)
		if hooks.flash and near(r.Position, 80) then
			hooks.flash(c2, 0.25)
		end
	end
	Fx.afterimage(model, c, 0.4)
	-- 오의를 여는 순간: 빛 가루가 회오리치듯 솟고 둘레가 크게 밝아지며 불씨가 흩날린다
	Fx.burst("glitter", r.Position, c2, 40, 1.4)
	Fx.burst("ember", r.Position, c, 18, 1.2)
	Fx.flash(r.Position, c, 40, 5, 0.8)
	local aura = piece(Vector3.new(5, 7, 5), c, Enum.Material.ForceField, Enum.PartType.Ball, 0)
	aura.CFrame = r.CFrame
	tween(aura, 0.6, { Size = Vector3.new(12, 15, 12), Transparency = 1 })
	Debris:AddItem(aura, 0.65)
end

return Ults
