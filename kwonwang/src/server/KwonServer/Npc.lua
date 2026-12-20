-- 권왕: 무기를 든 적과 보스 (서버가 움직인다)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Combat = require(script.Parent:WaitForChild("Combat"))

local Npc = {}

type Enemy = {
	f: any,
	def: any,
	kind: string, -- "enemy" / "boss"
	typeId: string,
	home: Vector3,
	target: any?,
	nextAttack: number,
	guardUntil: number,
	strafe: number,
	phase2: boolean,
	seq: number,
	region: string,
	engaged: { [Player]: boolean },
	level: number,
	attackingUntil: number,
	nextPattern: number?,
}

Npc.list = {} :: { Enemy }
local folder: Folder
local Push: RemoteEvent
local SKIN = Color3.fromRGB(234, 184, 146)
-- 적의 살빛 (여러 가지)
local SKIN_TONES = { Color3.fromRGB(226, 172, 132), Color3.fromRGB(205, 150, 110), Color3.fromRGB(184, 128, 92), Color3.fromRGB(160, 110, 78), Color3.fromRGB(236, 190, 155) }

function Npc.init(push: RemoteEvent)
	Push = push
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = workspace
end

------------------------------------------------------------------------
-- 몸과 무기
------------------------------------------------------------------------
local function weaponPart(name: string, size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Parent = parent
	return p
end

-- 손에 무기를 붙인다. 날은 손의 앞(-Z)으로 뻗는다
local function attachWeapon(model: Model, kind: string)
	local w = Config.Weapons[kind]
	if not w then
		return
	end
	local function onHand(handName: string)
		local hand = model:FindFirstChild(handName)
		if not hand or not hand:IsA("BasePart") then
			return
		end
		local L = w.length
		local wf = Instance.new("Model")
		wf.Name = "Weapon"
		wf.Parent = model
		local grip = weaponPart("Grip", Vector3.new(0.35, 0.35, kind == "spear" and L or 1.1), w.handle, Enum.Material.Wood, wf)
		local blade: Part
		if kind == "spear" then
			blade = weaponPart("Blade", Vector3.new(0.25, 0.6, 1.4), w.color, Enum.Material.Metal, wf)
		elseif kind == "club" then
			blade = weaponPart("Blade", Vector3.new(0.75, 0.75, L), w.color, Enum.Material.Wood, wf)
		elseif kind == "staff" then
			blade = weaponPart("Blade", Vector3.new(0.4, 0.4, L), w.color, Enum.Material.Wood, wf)
		else
			blade = weaponPart("Blade", Vector3.new(0.12, kind == "greatsword" and 0.9 or 0.45, L), w.color, Enum.Material.Metal, wf)
		end
		local guard = weaponPart("Guard", Vector3.new(0.3, 0.9, 0.2), Color3.fromRGB(160, 130, 60), Enum.Material.Metal, wf)
		local base = hand.CFrame * CFrame.new(0, -0.25, 0)
		if kind == "spear" then
			grip.CFrame = base
			blade.CFrame = base * CFrame.new(0, 0, -L / 2 - 0.6)
			guard.CFrame = base * CFrame.new(0, 0, -L / 2 + 0.1)
		else
			grip.CFrame = base * CFrame.new(0, 0, 0.3)
			guard.CFrame = base * CFrame.new(0, 0, -0.3)
			blade.CFrame = base * CFrame.new(0, 0, -0.3 - L / 2)
		end
		for _, p in ipairs({ grip, blade, guard }) do
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = p
			weld.Parent = p
		end
	end
	onHand("RightHand")
	if kind == "dual" then
		onHand("LeftHand")
	end
end

-- 몸을 직접 짠다 (R15 관절 이름 그대로). 로블록스 기본 몸 만들기가 안 될 때 쓴다
-- 관절 자리 J를 기준으로 C0·C1을 맞춘다. 발바닥이 HumanoidRootPart 중심에서 3칸 아래
local RIG: { { any } } = {
	-- 이름, 크기, 중심, 부모, 관절 이름, 관절 자리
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

local HEAD_K = 0.92
local function manualRig(colors: { head: Color3, torso: Color3, arms: Color3, legs: Color3 }, s: number, build: any?): Model
	local model = Instance.new("Model")
	-- 3.31.6판: 직접 짠 몸도 기본 몸과 같은 체격으로 (예전엔 모든 곳을 같은 배율로 키워, 큰 적이 거대한 네모 덩어리가 됐다):
	-- 키는 그대로 키우고 폭은 덜 (키의 0.7제곱), 머리는 0.85제곱, 적마다 build(키 · 품 · 머리)를 따른다
	local bd = build or {}
	local wide = (s > 1 and s ^ 0.7 or s) * (bd.w or 1)
	local tall = s * (bd.h or 1)
	-- 3.53판: 머리가 커 보였다. 머리는 몸통 폭과 같은 비율로만 키우고 (키 큰 몸이라고 머리가 더 커지지 않게), 전체를 0.92배로
	local headS = wide / (bd.w or 1) * (bd.head or 1) * HEAD_K
	local V = Vector3.new(wide, tall, wide)
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * V
	root.Transparency = 1
	root.CanCollide = false
	root.Parent = model
	model.PrimaryPart = root
	local parts: { [string]: BasePart } = { HumanoidRootPart = root }
	for _, r in ipairs(RIG) do
		local name, size, center, parentName, jointName, joint = r[1], r[2], r[3], r[4], r[5], r[6]
		local p = Instance.new("Part")
		p.Name = name
		local isHead = name == "Head"
		local sz: Vector3 = isHead and (size * headS) or Vector3.new(size.X * V.X, size.Y * V.Y, size.Z * V.Z)
		local jv: Vector3 = Vector3.new(joint.X * V.X, joint.Y * V.Y, joint.Z * V.Z)
		local cen: Vector3 = Vector3.new(center.X * V.X, center.Y * V.Y, center.Z * V.Z)
		if isHead then
			cen = Vector3.new(0, jv.Y + sz.Y / 2, 0)
		end
		p.Size = sz
		p.CFrame = CFrame.new(cen)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = name == "UpperTorso" or name == "LowerTorso" or name == "Head"
		p.Material = Enum.Material.SmoothPlastic
		if name == "Head" then
			p.Color = colors.head
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = Vector3.new(1, 1, 1) -- 3.53판: 1.25배 그물이 머리 조각보다 커서 얼굴 · 머리 장식이 머리 속에 묻히고 머리가 커 보였다
			mesh.Parent = p
			local face = Instance.new("Decal")
			face.Name = "face"
			face.Texture = "rbxasset://textures/face.png"
			face.Face = Enum.NormalId.Front
			face.Parent = p
		elseif string.find(name, "Torso") then
			p.Color = colors.torso
		elseif string.find(name, "Arm") or string.find(name, "Hand") then
			p.Color = colors.arms
		else
			p.Color = colors.legs
		end
		p.Parent = model
		parts[name] = p
		local parent = parts[parentName]
		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = parent
		m.Part1 = p
		m.C0 = CFrame.new(jv - parent.Position)
		m.C1 = CFrame.new(jv - cen)
		m.Parent = p
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2 * tall
	hum.AutomaticScalingEnabled = false
	hum.Parent = model
	return model
end

-- 사람 몸 하나 (로블록스 기본 몸, 안 되면 직접 짠 몸)
-- build = { h = 키, w = 품, head = 머리 } 배율 (적마다 체격이 다르다. 머리를 조금 작게 해 어른 몸으로)
local function body(colors: { head: Color3, torso: Color3, arms: Color3, legs: Color3 }, s: number, build: any?, direct: boolean?): Model
	local bd = build or {}
	-- 3.31.7판: 보스는 늘 직접 짠 몸으로 (기본 몸을 크게 키우면 팔·몸통이 굵은 상자 덩어리로 보였다. 직접 짠 몸은 체격을 정확히 정한다)
	if direct then
		return manualRig(colors, s, bd)
	end
	local ok, model = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = colors.head
		desc.LeftArmColor = colors.arms
		desc.RightArmColor = colors.arms
		desc.TorsoColor = colors.torso
		desc.LeftLegColor = colors.legs
		desc.RightLegColor = colors.legs
		-- 3.20.3판: 큰 몸 (보스는 키가 3~5배) 은 폭을 키만큼 키우면 팔·몸통이 거대한 네모 덩어리가 된다. 키는 그대로 키우고
		-- 폭·깊이는 덜 키워 (키의 0.7제곱) 키 큰 거인 체형으로, 머리도 조금 덜 키운다
		local wide = s > 1 and s ^ 0.7 or s
		local headS = (s > 1 and s ^ 0.7 or s) * HEAD_K
		desc.HeightScale = s * (bd.h or 1)
		desc.WidthScale = wide * (bd.w or 1)
		desc.DepthScale = wide * (bd.w or 1)
		desc.HeadScale = headS * (bd.head or 1)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if ok and typeof(model) == "Instance" and model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") and model:FindFirstChild("LowerTorso") then
		-- 기본 걷기 스크립트는 쓰지 않는다 (몸동작은 화면이 그린다)
		local animate = model:FindFirstChild("Animate")
		if animate then
			animate:Destroy()
		end
		return model
	end
	if not ok then
		warn("[권왕] 기본 몸 만들기 실패, 직접 짠 몸을 씁니다:", model)
	end
	return manualRig(colors, s, bd)
end
Npc.body = body

local dressEnemy: (Model, string, any, boolean) -> ()
local lookOf: (string, boolean) -> any

local function buildRig(def: any, label: string, isBoss: boolean, typeId: string?): Model
	local s = def.scale or 1
	local look = lookOf(typeId or "", isBoss)
	local skin = look.skin or SKIN_TONES[math.random(#SKIN_TONES)]
	local model = body({ head = skin, torso = def.shirt, arms = look.bareArms == false and def.shirt or skin, legs = def.pants }, s, look.build or { head = 0.9 }, true) -- 3.33.3판: 모든 적이 직접 짠 몸 (기본 몸은 크기를 바꾸면 관절이 어긋나고 체격이 들쭉날쭉했다)
	model.Name = label
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.BreakJointsOnDeath = false
		hum.MaxHealth = 1e9
		hum.Health = 1e9
		hum.WalkSpeed = def.speed
		-- 3.36.2판: 적은 맞아 날아가도 넘어져 굴러다니지 않는다. 휴머노이드의 넘어짐 · 래그돌 · 앉기 상태를 끈다
		-- (켜져 있으면 띄우기 · 밀어내기 · 돌진에 맞은 적이 옆으로 쓰러져 바닥을 구르며 서로 겹쳐 덩어리처럼 보였다)
		for _, st in ipairs({ Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.PlatformStanding }) do
			pcall(function()
				hum:SetStateEnabled(st, false)
			end)
		end
		hum.RequiresNeck = false
	end
	-- 적마다 다른 차림 (머리쓰개, 얼굴, 옷). 실패해도 몸은 그대로 쓴다
	if not def.dummy then
		local ok, err = pcall(dressEnemy, model, typeId or "", def, isBoss)
		if not ok then
			warn("[권왕] 적 차림 오류:", typeId, err)
		end
	end
	attachWeapon(model, def.weapon)
	model:SetAttribute("NPC", true)
	model:SetAttribute("Boss", isBoss)
	model:SetAttribute("Label", label)
	model:SetAttribute("Scale", def.scale or 1)
	model:SetAttribute("Weapon", def.weapon)
	if def.dummy then
		model:SetAttribute("Dummy", true)
	end
	-- 3.19.6판 권법 시험장: 흘리기 사범 (피해 없는 공격) · 데미지 챌린지 목인
	if def.practice then
		model:SetAttribute("Practice", true)
	end
	if def.challenge then
		model:SetAttribute("Challenge", true)
	end
	return model
end

------------------------------------------------------------------------
-- 나타나기
------------------------------------------------------------------------
-- 3.25판: 보스가 서는 자리들 (보통 적을 이 둘레에서 비켜 놓는다)
Npc.bossHomes = {} :: { Vector3 }
function Npc.spawn(typeId: string, isBoss: boolean, at: Vector3, region: string): Enemy?
	local def = isBoss and Config.Bosses[typeId] or Config.Enemies[typeId]
	if not def then
		return nil
	end
	local model = buildRig(def, def.name, isBoss, typeId)
	-- 3.23.3판: 같은 진영의 적끼리 뭉치지 않게 (이름표가 겹쳤다). 몇 번 뽑아 가장 한가한 자리에 놓는다
	local pos = at + Vector3.new(math.random(-8, 8), 4 * (def.scale or 1), math.random(-8, 8))
	do
		local bestGap = -1
		for _ = 1, 24 do
			local cand = at + Vector3.new(math.random(-20, 20), 4 * (def.scale or 1), math.random(-20, 20))
			local gap = 1e9
			for _, e in ipairs(Npc.list) do
				local rp = e.f.root.Position
				if (rp.Y - cand.Y) < 60 and (rp.Y - cand.Y) > -60 then
					local dd = Vector3.new(rp.X - cand.X, 0, rp.Z - cand.Z).Magnitude
					if dd < gap then
						gap = dd
					end
				end
			end
			if gap > bestGap then
				bestGap = gap
				pos = cand
			end
			if gap >= 13 then
				break
			end
		end
	end
	-- 3.31.2판: 보스는 마당 한가운데에 선다 (예전엔 둘레 16칸 안 아무 데나 섰다)
	if isBoss then
		pos = at + Vector3.new(0, 4 * (def.scale or 1), 0)
	end
	-- 3.25판: 보스 마당 둘레 (clear 칸) 안쪽에는 보통 적을 두지 않는다: 보스는 따로 서 있게
	if not isBoss then
		local Z = Config.BOSS_ZONE
		for _, bh in ipairs(Npc.bossHomes) do
			local dx, dz = pos.X - bh.X, pos.Z - bh.Z
			local d = math.sqrt(dx * dx + dz * dz)
			-- 3.102판: 마당마다 크기가 다르다 (뒤 보스일수록 넓다)
			Config.bossArenas()
			local clear = Config.BossClearR[Config.arenaKey(bh)] or Z.clear
			if math.abs(pos.Y - bh.Y) < 120 and d < clear then
				local ux, uz = 1, 0
				if d > 1 then
					ux, uz = dx / d, dz / d
				else
					local a = math.random() * math.pi * 2
					ux, uz = math.cos(a), math.sin(a)
				end
				local want = clear + math.random(0, 30)
				pos = Vector3.new(bh.X + ux * want, pos.Y, bh.Z + uz * want)
			end
		end
	end
	model:PivotTo(CFrame.new(pos))
	model.Parent = folder
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	-- 마을에서 멀수록 단계가 높다: 체력·균형·피해·보상이 함께 오른다
	local lv = Config.enemyLevel(at)
	model:SetAttribute("Level", lv)
	-- mult: 허공 균열 같은 후반 땅의 적은 체력·피해가 겹으로 세다
	-- 3.37판: 세상 끝 땅은 그 땅의 겹 배율을 더 곱한다 (Config.regionMultAt. 보상 rewardMult도 함께 오른다)
	local mult = (def.mult or 1) * ((def.dummy or region == "trial" or region == "simma") and 1 or Config.regionMultAt(at))
	local f = Combat.register(model, {
		npc = def,
		name = def.name,
		-- 체력은 넉넉하게 (보스는 조금 덜 곱한다: 이미 크다), 피해는 후반일수록 덜 오른다
		hp = def.dummy and def.hp or math.floor(def.hp * (isBoss and Config.ENEMY_BOSS_HP or Config.ENEMY_HP) * (1 + Config.ENEMY_HP_LEVEL * (lv - 1)) * mult),
		postureMax = math.floor(def.posture * (1 + 0.1 * (lv - 1)) * math.sqrt(mult)),
		walk = def.speed * (isBoss and Config.BOSS_SPEED or 1),
		style = def.style or "",
		dmgMult = Config.ENEMY_DMG * (1 + Config.ENEMY_DMG_LEVEL * (lv - 1)) * mult ^ Config.ENEMY_DMG_MULT_POW * (isBoss and (def.late and Config.LATE_BOSS_DMG or Config.BOSS_DMG) or 1) * (def.dmgScale or 1),
	})
	-- 3.24.3판: 내 공격 ↓ 체력 ↑ 조정을 따라 적 체력은 낮추고 적 피해는 올린다 (전투력은 그대로)
	if not def.dummy then
		local cp0 = Config.enemyPower(f.dmgMult * Config.enemyMoveFactor(def, isBoss), f.maxHp, isBoss)
		local fd, fh = Config.enemyShift(cp0)
		f.maxHp = math.max(1, math.floor(f.maxHp * fd))
		f.hp = f.maxHp
		f.dmgMult *= fh
	end
	;(f :: any).rewardMult = (1 + 0.25 * (lv - 1)) * math.sqrt(mult)
	-- 3.84판 권법 인플레이션: 그 땅 적의 경지에 맞춰 체력 · 피해를 키운다 (시험 · 심마 · 시험장 · 허수아비는 빼고)
	if not def.dummy and region ~= "trial" and region ~= "simma" and region ~= "test" then
		local cp1 = Config.enemyPower(f.dmgMult * Config.enemyMoveFactor(def, isBoss), f.maxHp, isBoss)
		local er = Config.enemyRealm(cp1)
		local inf = Config.INFLATION[er]
		if inf then
			f.maxHp = math.max(1, math.floor(f.maxHp * inf[1]))
			f.hp = f.maxHp
			f.dmgMult *= inf[2]
		end
		-- 3.87판: 이승 · 천상 · 지옥의 세기 차이, 후반 보스 체력
		local A = Config.AREA
		local area = Config.inHell(at) and A.hell or ((Config.SKY and at.Y > Config.SKY.y - 300) and A.sky or nil)
		if area then
			f.maxHp = math.max(1, math.floor(f.maxHp * area.hp * (isBoss and area.bossHp or 1)))
			f.dmgMult *= area.dmg * (isBoss and area.bossDmg or 1)
		end
		if isBoss then
			f.maxHp = math.max(1, math.floor(f.maxHp * Config.bossHpMult(er)))
			-- 3.99판: 이야기 순서에 맞춘 보스마다의 손질 (그 장에 이르는 플레이어에게 고르게 어렵게)
			local bt = Config.BOSS_TUNE and Config.BOSS_TUNE[typeId]
			if bt then
				f.maxHp = math.max(1, math.floor(f.maxHp * bt[1]))
				f.dmgMult *= bt[2]
			end
		end
		f.hp = f.maxHp
		-- 체력이 늘어 오래 걸리는 만큼 은자도 (하늘 ×1.25 · 지옥 ×1.6, 지옥 보스는 더, 후반 보스는 체력 배율의 제곱근)
		;(f :: any).areaCoin = (area and area.hp * (isBoss and (area.bossHp or 1) or 1) or 1) * (isBoss and math.sqrt(Config.bossHpMult(er)) or 1)
	end
	-- 3.77판 사냥터 보정 (Config.ZONE_TUNE): 졸병의 체력 · 피해, 은자
	local tune = (not def.dummy and region ~= "trial" and region ~= "simma" and region ~= "test" and region ~= "summon") and Config.tuneAt(at) or nil
	if tune then
		if not isBoss then
			f.maxHp = math.max(1, math.floor(f.maxHp * (tune.hp or 1)))
			f.hp = f.maxHp
			f.dmgMult *= tune.dmg or 1
		end
		;(f :: any).coinTune = isBoss and (tune.bossCoin or 1) or (tune.coin or 1)
	end
	-- 3.102.24판: 졸병 보상 손질 (Config.MOB_REWARD)
	if not isBoss and not def.dummy then
		local mr = Config.mobRewardAt(at)
		if mr then
			(f :: any).coinTune = ((f :: any).coinTune or 1) * mr[1]
			;(f :: any).xpTune = mr[2]
		end
	end
	if isBoss and Config.BOSS_COIN and Config.BOSS_COIN[typeId] then
		(f :: any).coinTune = ((f :: any).coinTune or 1) * Config.BOSS_COIN[typeId]
	end
	-- 초반 적은 흘리기 판정이 좁다 (막아도 잘 흘리지 못한다)
	if not isBoss and not def.elite and not def.duel and lv <= 4 then
		(f :: any).deflectMul = 0.45
	end
	;(f :: any).typeId = typeId
	model:SetAttribute("TypeId", typeId)
	local cp = Config.enemyPower(f.dmgMult * Config.enemyMoveFactor(def, isBoss), f.maxHp, isBoss)
	;(f :: any).power = cp
	model:SetAttribute("Power", cp)
	-- 3.99.67판: 모든 보스 체력을 조금 줄인다 (전투력 숫자 · 권장 전투력은 그대로, 싸움만 짧게. 천층탑 보스도 이 체력에서 층 세기를 맞춘다)
	if isBoss and not def.dummy then
		f.maxHp = math.max(1, math.floor(f.maxHp * Config.BOSS_HP_FINAL))
		f.hp = f.maxHp
	end
	-- 2.7.2판: 어느 땅의 적인지 (권장 전투력 표와 같은 이름). 후반 보스의 처치 몫을 그 땅 졸병에 견준다
	local skyIsl = region == "sky" and Config.skyIslandAt(at) or nil
	;(f :: any).regionKey = skyIsl and ("sky_" .. skyIsl.id) or region
	local e: Enemy = {
		f = f,
		def = def,
		kind = isBoss and "boss" or "enemy",
		typeId = typeId,
		-- 3.31.2판: 집은 이 적이 선 자리 (진영 한가운데가 아니다). 싸운 뒤 모두 한가운데 한 점으로 돌아와 한 덩어리로 뭉치던 것을 고친다
		home = Vector3.new(pos.X, at.Y, pos.Z),
		target = nil,
		nextAttack = os.clock() + 1,
		guardUntil = 0,
		strafe = math.random() < 0.5 and 1 or -1,
		phase2 = false,
		seq = 0,
		region = region,
		engaged = {},
		level = lv,
		attackingUntil = 0,
	}
	;(e :: any).camp = at -- 진영의 가운데 (다시 나타날 때 이 둘레에서 새로 자리를 잡는다)
	table.insert(Npc.list, e)
	return e
end

-- 지역마다 적과 보스를 놓는다
function Npc.populate()
	-- 보스 자리를 먼저 모은다
	for _, region in ipairs(Config.Regions) do
		if region.boss then
			table.insert(Npc.bossHomes, region.boss.at)
		end
	end
	for _, isl in ipairs(Config.SKY.islands) do
		if isl.boss then
			table.insert(Npc.bossHomes, isl.boss.at)
		end
	end
	for _, z in ipairs(Config.HELL.zones or {}) do
		if z.boss then
			table.insert(Npc.bossHomes, z.boss.at)
		end
	end
	for _, region in ipairs(Config.Regions) do
		for _, camp in ipairs(region.camps or {}) do
			for _ = 1, camp.count do
				local ok, err = pcall(Npc.spawn, camp.enemy, false, camp.at, region.id)
				if not ok then
					warn("[권왕] 적 만들기 오류:", camp.enemy, err)
				end
			end
		end
		if region.boss then
			local ok, err = pcall(Npc.spawn, region.boss.id, true, region.boss.at, region.id)
			if not ok then
				warn("[권왕] 보스 만들기 오류:", region.boss.id, err)
			end
		end
	end
	-- 천상계의 섬들
	for _, isl in ipairs(Config.SKY.islands) do
		for _, camp in ipairs(isl.camps or {}) do
			for _ = 1, camp.count do
				local ok, err = pcall(Npc.spawn, camp.enemy, false, camp.at, "sky")
				if not ok then
					warn("[권왕] 천상계 적 만들기 오류:", camp.enemy, err)
				end
			end
		end
		if isl.boss then
			local ok, err = pcall(Npc.spawn, isl.boss.id, true, isl.boss.at, "sky")
			if not ok then
				warn("[권왕] 천상계 보스 만들기 오류:", isl.boss.id, err)
			end
		end
	end
	-- 3.22판 지옥의 구역들
	for _, z in ipairs(Config.HELL.zones or {}) do
		for _, camp in ipairs(z.camps or {}) do
			for _ = 1, camp.count do
				local ok, err = pcall(Npc.spawn, camp.enemy, false, camp.at, "sky")
				if not ok then
					warn("[권왕] 지옥 적 만들기 오류:", camp.enemy, err)
				end
			end
		end
		if z.boss then
			local ok, err = pcall(Npc.spawn, z.boss.id, true, z.boss.at, "sky")
			if not ok then
				warn("[권왕] 지옥 보스 만들기 오류:", z.boss.id, err)
			end
		end
	end
	pcall(Npc.publishPower)
end

-- 1.5판: 지역마다 권장 전투력 (그 땅 적들의 가운데 전투력보다 조금 높게). 보스는 따로. 화면의 지도와 지역 알림이 쓴다
function Npc.publishPower()
	local groups: { [string]: { number } } = {}
	local bosses: { [string]: number } = {}
	for _, e in ipairs(Npc.list) do
		local key = e.region
		if key == "sky" then
			local isl = Config.skyIslandAt(e.f.root.Position)
			key = isl and ("sky_" .. isl.id) or "sky"
		end
		if key ~= "trial" and key ~= "test" and key ~= "summon" and key ~= "simma" and key ~= "wilds" then
			local pw = (e.f :: any).power or 0
			if e.kind == "boss" then
				bosses[key] = math.max(bosses[key] or 0, pw)
			else
				groups[key] = groups[key] or {}
				table.insert(groups[key], pw)
			end
		end
	end
	local folder = ReplicatedStorage:FindFirstChild("KwonRegionPower") or Instance.new("Folder")
	folder.Name = "KwonRegionPower"
	for key, list in pairs(groups) do
		table.sort(list)
		local mid = list[math.max(1, math.ceil(#list / 2))]
		folder:SetAttribute(key, math.floor(mid * 1.15))
	end
	for key, pw in pairs(bosses) do
		folder:SetAttribute(key .. "_boss", math.floor(pw))
	end
	folder.Parent = ReplicatedStorage
end

------------------------------------------------------------------------
-- 일곱 사부 (싸우지 않는다. 가까이 가서 T를 누르면 권법을 배운다)
------------------------------------------------------------------------
local function masterTag(head: BasePart, name: string, style: any, secret: boolean?)
	local g = Instance.new("BillboardGui")
	g.Name = "MasterTag"
	g.Size = UDim2.new(0, 320, 0, 74)
	g.StudsOffset = Vector3.new(0, 3.2, 0)
	-- 3.85판: 사부는 가까이 가야 이름이 보인다 (멀리서 · 벽 너머로 보이지 않게). 숨은 사부는 더 가까이. 장로는 그대로
	g.AlwaysOnTop = style.elder == true
	g.LightInfluence = 0
	g.MaxDistance = style.elder and 160 or (secret and 22 or 40)
	-- 장로는 이름 한 줄만 (말 걸기는 가까이 가면 뜨는 T 안내로)
	local lines = style.elder and { { name, Color3.fromRGB(255, 225, 150), 0.52 } } or { { "사부 · " .. name, Color3.fromRGB(255, 225, 150), 0.52 }, { style.icon .. " " .. style.name .. "  (T)", style.color, 0.48 } }
	for i, line in ipairs(lines) do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, i == 1 and 0 or 0.52)
		l.Size = UDim2.fromScale(1, line[3])
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = line[2]
		l.TextStrokeTransparency = 0.2
		l.Text = line[1]
		l.Parent = g
	end
	g.Parent = head
end

-- 사부 차림: 몸 부위에 붙는 장식 (기본 몸이든 직접 짠 몸이든 부위 이름은 같다)
local function wear(model: Model, partName: string, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part?
	local base = model:FindFirstChild(partName)
	if not base or not base:IsA("BasePart") then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Fabric
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CFrame = base.CFrame * offset
	p.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0 = base
	w.Part1 = p
	w.Parent = p
	return p
end

local GOLD = Color3.fromRGB(235, 190, 80)
local WHITE_HAIR = Color3.fromRGB(240, 240, 235)

-- 2.7판: 적과 보스의 차림은 Dress.lua로 옮겨 처음부터 다시 짰다
local Dress = require(script.Parent:WaitForChild("Dress"))
lookOf = Dress.lookOf
dressEnemy = Dress.enemy

local function dressMaster(model: Model, style: any)
	local robe = style.color:Lerp(Color3.new(0, 0, 0), 0.35)
	local trim = style.color2
	local head = model:FindFirstChild("Head") :: BasePart?
	local hs = head and head.Size or Vector3.new(1.2, 1.2, 1.2)
	-- 공통: 앞뒤로 갈라진 긴 도포, 금빛 어깨받이, 허리띠 끈, 등 망토
	for _, z in ipairs({ -1, 1 }) do
		wear(model, "LowerTorso", "RobePanel", Vector3.new(2.1, 2.4, 0.18), CFrame.new(0, -1.35, z * 0.55), robe)
		wear(model, "LowerTorso", "RobeTrim", Vector3.new(2.15, 0.25, 0.22), CFrame.new(0, -2.5, z * 0.55), trim, Enum.Material.SmoothPlastic)
	end
	for _, x in ipairs({ -1, 1 }) do
		wear(model, "UpperTorso", "Pauldron", Vector3.new(1.25, 0.45, 1.35), CFrame.new(x * 1.15, 0.72, 0) * CFrame.Angles(0, 0, -x * math.rad(15)), GOLD, Enum.Material.Metal)
		wear(model, "LowerTorso", "SashTail", Vector3.new(0.3, 1.6, 0.1), CFrame.new(x * 0.35, -0.9, 0.62) * CFrame.Angles(math.rad(8), 0, x * math.rad(6)), trim)
	end
	wear(model, "UpperTorso", "Cape", Vector3.new(2.1, 3.6, 0.14), CFrame.new(0, -0.9, 0.62) * CFrame.Angles(math.rad(10), 0, 0), style.color)
	wear(model, "UpperTorso", "Collar", Vector3.new(1.4, 0.35, 1.15), CFrame.new(0, 0.85, -0.05), trim, Enum.Material.SmoothPlastic)

	local id = style.id
	local function beard(color: Color3)
		wear(model, "Head", "Beard", Vector3.new(hs.X * 0.55, hs.Y * 1.1, 0.35), CFrame.new(0, -hs.Y * 0.62, -hs.Z * 0.42), color)
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "Mustache", Vector3.new(hs.X * 0.35, 0.12, 0.12), CFrame.new(x * hs.X * 0.2, -hs.Y * 0.12, -hs.Z * 0.52) * CFrame.Angles(0, 0, x * math.rad(-25)), color)
		end
	end
	if id == "taeheo" then
		-- 물빛 도인: 흰 수염과 상투
		beard(WHITE_HAIR)
		wear(model, "Head", "Topknot", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, hs.Y * 0.62, 0.05), WHITE_HAIR, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		wear(model, "Head", "Hairband", Vector3.new(hs.X * 1.03, 0.16, hs.Z * 1.03), CFrame.new(0, hs.Y * 0.4, 0), trim, Enum.Material.Neon)
	elseif id == "geumgang" then
		-- 금강 대사: 염주와 비스듬한 가사
		for k = 0, 13 do
			local a = k / 14 * math.pi * 2
			wear(model, "UpperTorso", "Bead", Vector3.new(0.32, 0.32, 0.32), CFrame.new(math.cos(a) * 0.62, 0.62 - math.abs(math.sin(a)) * 0.15, math.sin(a) * 0.55), Color3.fromRGB(110, 60, 30), Enum.Material.Wood, Enum.PartType.Ball)
		end
		wear(model, "UpperTorso", "Kasaya", Vector3.new(0.55, 2.6, 1.12), CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(35)), Color3.fromRGB(190, 50, 35))
		wear(model, "Head", "Urna", Vector3.new(0.15, 0.15, 0.1), CFrame.new(0, hs.Y * 0.22, -hs.Z * 0.5), GOLD, Enum.Material.Neon)
	elseif id == "maehwa" then
		-- 매화 선자: 긴 머리, 꽃 비녀, 넓은 소매
		wear(model, "Head", "LongHair", Vector3.new(hs.X * 1.05, hs.Y * 2.2, 0.35), CFrame.new(0, -hs.Y * 0.55, hs.Z * 0.5), Color3.fromRGB(25, 20, 25))
		wear(model, "Head", "HairTop", Vector3.new(hs.X * 1.08, hs.Y * 0.4, hs.Z * 1.08), CFrame.new(0, hs.Y * 0.4, 0.05), Color3.fromRGB(25, 20, 25))
		wear(model, "Head", "Hairpin", Vector3.new(0.5, 0.5, 0.5), CFrame.new(hs.X * 0.45, hs.Y * 0.5, 0.2), style.color, Enum.Material.Neon, Enum.PartType.Ball)
		for _, side in ipairs({ "Right", "Left" }) do
			wear(model, side .. "LowerArm", "Sleeve", Vector3.new(1.45, 1.1, 1.45), CFrame.new(0, -0.2, 0), trim)
		end
	elseif id == "cheonryong" then
		-- 용천 노조: 용뿔 관과 흰 수염
		beard(WHITE_HAIR)
		wear(model, "Head", "Crown", Vector3.new(hs.X * 0.9, 0.3, hs.Z * 0.6), CFrame.new(0, hs.Y * 0.55, 0), GOLD, Enum.Material.Metal)
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "DragonHorn", Vector3.new(0.22, 1.3, 0.22), CFrame.new(x * hs.X * 0.35, hs.Y * 0.95, 0.15) * CFrame.Angles(math.rad(-25), 0, -x * math.rad(25)), GOLD, Enum.Material.Metal)
		end
		wear(model, "Head", "CrownGem", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, hs.Y * 0.6, -hs.Z * 0.32), style.color, Enum.Material.Neon, Enum.PartType.Ball)
	elseif id == "muyeong" then
		-- 무영객: 두건, 복면, 보랏빛 눈
		wear(model, "Head", "Hood", Vector3.new(hs.X * 1.12, hs.Y * 1.12, hs.Z * 1.0), CFrame.new(0, hs.Y * 0.06, hs.Z * 0.1), Color3.fromRGB(20, 18, 26))
		wear(model, "Head", "Mask", Vector3.new(hs.X * 0.9, hs.Y * 0.42, 0.12), CFrame.new(0, -hs.Y * 0.22, -hs.Z * 0.5), Color3.fromRGB(15, 12, 20))
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "ShadowEye", Vector3.new(0.22, 0.09, 0.05), CFrame.new(x * hs.X * 0.18, hs.Y * 0.08, -hs.Z * 0.52), Color3.fromRGB(190, 120, 255), Enum.Material.Neon)
		end
	elseif id == "byeokryeok" then
		-- 뇌정진군: 곤두선 머리, 번개 팔찌
		for k = -2, 2 do
			wear(model, "Head", "SpikeHair", Vector3.new(0.22, 0.8, 0.22), CFrame.new(k * hs.X * 0.18, hs.Y * 0.78, 0.1) * CFrame.Angles(math.rad(-15), 0, k * math.rad(-12)), Color3.fromRGB(255, 245, 200), Enum.Material.Neon)
		end
		wear(model, "Head", "Headband", Vector3.new(hs.X * 1.04, 0.16, hs.Z * 1.04), CFrame.new(0, hs.Y * 0.4, 0), style.color, Enum.Material.Neon)
		for _, side in ipairs({ "Right", "Left" }) do
			wear(model, side .. "LowerArm", "Bracer", Vector3.new(1.12, 0.5, 1.12), CFrame.new(0, -0.2, 0), style.color, Enum.Material.Neon)
			local hand = model:FindFirstChild(side .. "Hand")
			if hand and hand:IsA("BasePart") then
				local e = Instance.new("ParticleEmitter")
				e.Rate = 8
				e.Color = ColorSequence.new(Color3.fromRGB(255, 250, 180))
				e.LightEmission = 1
				e.Size = NumberSequence.new(0.25, 0)
				e.Lifetime = NumberRange.new(0.15, 0.3)
				e.Speed = NumberRange.new(4, 8)
				e.SpreadAngle = Vector2.new(180, 180)
				e.Parent = hand
			end
		end
	elseif id == "taecho" then
		-- 시원자: 얼굴 없는 흰 가면, 등 뒤의 빛의 고리 (해무리), 손목의 빛 띠
		wear(model, "Head", "BlankMask", Vector3.new(hs.X * 0.9, hs.Y * 0.8, 0.15), CFrame.new(0, 0, -hs.Z * 0.52), Color3.fromRGB(250, 250, 245), Enum.Material.SmoothPlastic)
		wear(model, "Head", "MaskLine", Vector3.new(hs.X * 0.5, 0.06, 0.05), CFrame.new(0, hs.Y * 0.05, -hs.Z * 0.6), style.color2, Enum.Material.Neon)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			wear(model, "Head", "HaloRay", Vector3.new(0.15, 0.15, 0.9), CFrame.new(math.cos(a) * hs.X * 1.1, math.sin(a) * hs.Y * 1.1, hs.Z * 0.9) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, a), k % 3 == 0 and style.color2 or style.color, Enum.Material.Neon)
		end
		for _, side in ipairs({ "RightLowerArm", "LeftLowerArm" }) do
			wear(model, side, "LightBand", Vector3.new(1.05, 0.2, 1.05), CFrame.new(0, -0.3, 0), style.color2, Enum.Material.Neon)
		end
		local torso = model:FindFirstChild("UpperTorso")
		if torso and torso:IsA("BasePart") then
			local e = Instance.new("ParticleEmitter")
			e.Rate = 14
			e.Color = ColorSequence.new(style.color, style.color2)
			e.LightEmission = 1
			e.Size = NumberSequence.new(0.3, 0)
			e.Lifetime = NumberRange.new(1.5, 2.5)
			e.Speed = NumberRange.new(0.5, 1.5)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Parent = torso
		end
	elseif id == "yeolhwa" then
		-- 염백: 불꽃 갈기 같은 붉은 머리띠, 어깨에서 타오르는 불, 팔목의 용암 띠
		wear(model, "Head", "FlameBand", Vector3.new(hs.X * 1.05, 0.26, hs.Z * 1.05), CFrame.new(0, hs.Y * 0.4, 0), style.color, Enum.Material.Neon)
		for _, side in ipairs({ "RightLowerArm", "LeftLowerArm" }) do
			wear(model, side, "LavaBand", Vector3.new(1.05, 0.3, 1.05), CFrame.new(0, -0.3, 0), style.color2, Enum.Material.Neon)
		end
		for _, x in ipairs({ -1, 1 }) do
			local pad = wear(model, "UpperTorso", "FlamePad", Vector3.new(1, 0.4, 1), CFrame.new(x * 1.1, 1, 0), Color3.fromRGB(60, 40, 35), Enum.Material.Basalt)
			if pad then
				local fire = Instance.new("Fire")
				fire.Size = 2.5
				fire.Heat = 6
				fire.Parent = pad
			end
		end
	elseif id == "yeonggeop" then
		-- 영겁노인: 등 뒤의 해시계 고리 (열두 눈금), 목에 건 모래시계, 은빛 수염
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			wear(model, "UpperTorso", "DialMark", Vector3.new(0.2, k % 3 == 0 and 0.9 or 0.5, 0.2), CFrame.new(math.cos(a) * 2.6, 1.3 + math.sin(a) * 2.6, 1.1) * CFrame.Angles(0, 0, a - math.pi / 2), k % 3 == 0 and style.color2 or style.color, Enum.Material.Neon)
		end
		wear(model, "UpperTorso", "DialHand", Vector3.new(0.2, 2.2, 0.2), CFrame.new(0, 2.2, 1.15), style.color2, Enum.Material.Neon)
		wear(model, "UpperTorso", "Hourglass", Vector3.new(0.6, 0.9, 0.6), CFrame.new(0, 0.2, -0.65), style.color2, Enum.Material.Glass)
		wear(model, "Head", "SilverBeard", Vector3.new(hs.X * 0.5, hs.Y * 1.4, 0.3), CFrame.new(0, -hs.Y * 0.9, -hs.Z * 0.45), Color3.fromRGB(225, 230, 240))
	elseif id == "changhae" then
		-- 창해옹: 파도빛 머리띠, 어깨에 걸친 조개 장식, 손목의 물빛 띠
		wear(model, "Head", "WaveBand", Vector3.new(hs.X * 1.04, 0.24, hs.Z * 1.04), CFrame.new(0, hs.Y * 0.4, 0), style.color2, Enum.Material.Neon)
		wear(model, "UpperTorso", "ShellPad", Vector3.new(1.4, 0.5, 1.2), CFrame.new(1.1, 0.95, 0) * CFrame.Angles(0, 0, math.rad(-20)), Color3.fromRGB(250, 235, 225), Enum.Material.SmoothPlastic)
		wear(model, "UpperTorso", "ShellPad2", Vector3.new(1.4, 0.5, 1.2), CFrame.new(-1.1, 0.95, 0) * CFrame.Angles(0, 0, math.rad(20)), Color3.fromRGB(250, 235, 225), Enum.Material.SmoothPlastic)
		for _, side in ipairs({ "RightLowerArm", "LeftLowerArm" }) do
			wear(model, side, "TideBand", Vector3.new(1.05, 0.25, 1.05), CFrame.new(0, -0.3, 0), style.color, Enum.Material.Neon)
		end
	elseif id == "ilwol" then
		-- 권존: 등 뒤에 금빛 해 바퀴, 왼 어깨 위에 은빛 초승달, 금과 은으로 반씩 물든 띠
		local sun = wear(model, "UpperTorso", "SunDisc", Vector3.new(0.2, 4.2, 4.2), CFrame.new(0, 1.4, 1.1) * CFrame.Angles(0, math.rad(90), 0), style.color, Enum.Material.Neon, Enum.PartType.Cylinder)
		if sun then
			sun.Transparency = 0.15
		end
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			wear(model, "UpperTorso", "SunRay", Vector3.new(0.18, 0.18, 1.3), CFrame.new(math.cos(a) * 2.75, 1.4 + math.sin(a) * 2.75, 1.15) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, a) * CFrame.Angles(0, math.rad(90), 0), style.color, Enum.Material.Neon)
		end
		for k = 0, 6 do
			local a = math.rad(-70 + k * 23)
			wear(model, "LeftUpperArm", "MoonArc", Vector3.new(0.25, 0.25, 0.7), CFrame.new(math.cos(a) * 1.1, 1.6 + math.sin(a) * 1.1, 0) * CFrame.Angles(0, 0, a), style.color2, Enum.Material.Neon)
		end
		wear(model, "LowerTorso", "SunSash", Vector3.new(1.05, 0.3, 1.05), CFrame.new(0.5, 0.1, 0), style.color, Enum.Material.Neon)
		wear(model, "LowerTorso", "MoonSash", Vector3.new(1.05, 0.3, 1.05), CFrame.new(-0.5, 0.1, 0), style.color2, Enum.Material.Neon)
		for _, side in ipairs({ "RightHand", "LeftHand" }) do
			local hand = model:FindFirstChild(side)
			if hand and hand:IsA("BasePart") then
				local e = Instance.new("ParticleEmitter")
				e.Rate = 12
				e.Color = ColorSequence.new(side == "RightHand" and style.color or style.color2)
				e.LightEmission = 1
				e.Size = NumberSequence.new(0.35, 0)
				e.Lifetime = NumberRange.new(0.4, 0.8)
				e.Speed = NumberRange.new(1, 3)
				e.SpreadAngle = Vector2.new(180, 180)
				e.Parent = hand
			end
		end
	elseif id == "gaecheon" then
		-- 무명 노인: 땅에 끌리는 흰 수염, 별을 박은 관, 둘레를 도는 별빛
		beard(WHITE_HAIR)
		wear(model, "Head", "LongBeard", Vector3.new(hs.X * 0.5, hs.Y * 2.4, 0.3), CFrame.new(0, -hs.Y * 1.5, -hs.Z * 0.45), WHITE_HAIR)
		wear(model, "Head", "StarCrown", Vector3.new(hs.X * 1.05, 0.25, hs.Z * 1.05), CFrame.new(0, hs.Y * 0.55, 0), Color3.fromRGB(230, 235, 255), Enum.Material.Neon)
		for k = 0, 4 do
			local a = k / 5 * math.pi * 2
			wear(model, "Head", "CrownStar", Vector3.new(0.3, 0.3, 0.3), CFrame.new(math.cos(a) * hs.X * 0.5, hs.Y * 0.75, math.sin(a) * hs.Z * 0.5), style.color2, Enum.Material.Neon, Enum.PartType.Ball)
		end
		local headPart = model:FindFirstChild("Head")
		if headPart and headPart:IsA("BasePart") then
			local e = Instance.new("ParticleEmitter")
			e.Rate = 10
			e.Color = ColorSequence.new(style.color, style.color2)
			e.LightEmission = 1
			e.Size = NumberSequence.new(0.35, 0)
			e.Lifetime = NumberRange.new(1, 2)
			e.Speed = NumberRange.new(1, 3)
			e.SpreadAngle = Vector2.new(180, 180)
			e.Parent = headPart
		end
	elseif id == "pungsin" then
		-- 풍백: 바람에 날리는 긴 띠 두 줄과 깃털 머리 장식
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "UpperTorso", "WindScarf", Vector3.new(0.4, 0.15, 5), CFrame.new(x * 0.6, 0.7, 2.6) * CFrame.Angles(math.rad(-15), x * math.rad(12), 0), style.color2)
			wear(model, "Head", "Feather", Vector3.new(0.15, 1.6, 0.5), CFrame.new(x * hs.X * 0.4, hs.Y * 0.8, 0.2) * CFrame.Angles(0, 0, x * math.rad(-20)), style.color, Enum.Material.Neon)
		end
		wear(model, "Head", "WindBand", Vector3.new(hs.X * 1.04, 0.16, hs.Z * 1.04), CFrame.new(0, hs.Y * 0.4, 0), style.color, Enum.Material.Neon)
	elseif id == "chwi" then
		-- 취선옹: 넓은 삿갓, 허리의 술 호리병, 붉은 뺨
		beard(Color3.fromRGB(170, 170, 165))
		wear(model, "Head", "StrawHat", Vector3.new(0.25, 3.4, 3.4), CFrame.new(0, hs.Y * 0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(205, 175, 110), Enum.Material.Fabric, Enum.PartType.Cylinder)
		wear(model, "Head", "HatTop", Vector3.new(1.2, 0.8, 1.2), CFrame.new(0, hs.Y * 0.85, 0), Color3.fromRGB(190, 160, 95), Enum.Material.Fabric, Enum.PartType.Ball)
		wear(model, "LowerTorso", "GourdLow", Vector3.new(0.9, 0.9, 0.9), CFrame.new(1.25, -0.4, 0.2), Color3.fromRGB(200, 120, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		wear(model, "LowerTorso", "GourdTop", Vector3.new(0.6, 0.6, 0.6), CFrame.new(1.25, 0.25, 0.2), Color3.fromRGB(200, 120, 40), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "Cheek", Vector3.new(0.25, 0.14, 0.05), CFrame.new(x * hs.X * 0.28, -hs.Y * 0.05, -hs.Z * 0.51), Color3.fromRGB(240, 110, 110), Enum.Material.SmoothPlastic)
		end
	elseif id == "chochanghae" then
		-- 고경선: 바닷바람에 센 흰 수염과 상투, 진주 목걸이, 손에 쥔 고래 뼈 지팡이 (끝에 진주)
		beard(WHITE_HAIR)
		wear(model, "Head", "Topknot", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, hs.Y * 0.62, 0.05), WHITE_HAIR, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		for k = 0, 10 do
			local a2 = (k / 10 - 0.5) * math.pi * 0.8
			wear(model, "UpperTorso", "Pearl", Vector3.new(0.22, 0.22, 0.22), CFrame.new(math.sin(a2) * 0.6, 0.66 - math.cos(a2) * 0.25, -0.53), Color3.fromRGB(240, 244, 250), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
		wear(model, "RightHand", "BoneStaff", Vector3.new(0.35, 6.8, 0.35), CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(4)), Color3.fromRGB(222, 214, 196), Enum.Material.Limestone)
		wear(model, "RightHand", "BoneStaffHook", Vector3.new(0.3, 1.4, 0.3), CFrame.new(0.4, 4.7, 0) * CFrame.Angles(0, 0, math.rad(-40)), Color3.fromRGB(222, 214, 196), Enum.Material.Limestone)
		wear(model, "RightHand", "StaffPearl", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0.9, 5.2, 0), Color3.fromRGB(200, 240, 255), Enum.Material.Glass, Enum.PartType.Ball)
	elseif id == "geukspeed" then
		-- 질주귀: 창백한 얼굴에 푸른 눈, 어깨에서 길게 뒤로 끌리는 금빛 목도리, 등 뒤로 번득이는 속도선 날개, 발목의 빛 고리
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "SpeedEye", Vector3.new(0.2, 0.08, 0.05), CFrame.new(x * hs.X * 0.2, hs.Y * 0.06, -hs.Z * 0.54), Color3.fromRGB(120, 225, 255), Enum.Material.Neon)
		end
		wear(model, "UpperTorso", "SpeedScarf", Vector3.new(1.4, 0.35, 1.2), CFrame.new(0, 0.62, 0), Color3.fromRGB(255, 215, 110), Enum.Material.Neon)
		wear(model, "UpperTorso", "SpeedScarfTail", Vector3.new(0.5, 0.12, 4.2), CFrame.new(0.3, 0.5, 2.4) * CFrame.Angles(math.rad(-8), 0, math.rad(6)), Color3.fromRGB(255, 215, 110), Enum.Material.Neon)
		for k = -2, 2 do
			wear(model, "UpperTorso", "SpeedBlade", Vector3.new(0.1, 0.1, 3.2 - math.abs(k) * 0.5), CFrame.new(k * 0.35, 0.4 - math.abs(k) * 0.12, 2.0) * CFrame.Angles(0, math.rad(k * 7), 0), Color3.fromRGB(180, 240, 255), Enum.Material.Neon)
		end
		for _, side in ipairs({ "RightFoot", "LeftFoot" }) do
			wear(model, side, "SpeedAnklet", Vector3.new(0.9, 0.12, 0.9), CFrame.new(0, 0.3, 0), Color3.fromRGB(120, 225, 255), Enum.Material.Neon)
		end
	elseif id == "geuknull" then
		-- 격자지기: 공백권 사부와 같은 지워진 얼굴이지만 하얗게 뒤집혔다. 검은 점 둘, 등 뒤의 흰 격자 틀, 붉은 잡음 줄
		wear(model, "Head", "VoidMask", Vector3.new(hs.X * 1.08, hs.Y * 1.08, hs.Z * 1.08), CFrame.new(0, 0, 0), Color3.fromRGB(240, 240, 245), Enum.Material.SmoothPlastic)
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "Head", "VoidEye", Vector3.new(0.14, 0.14, 0.05), CFrame.new(x * hs.X * 0.18, hs.Y * 0.08, -hs.Z * 0.56), Color3.fromRGB(12, 12, 16), Enum.Material.SmoothPlastic)
		end
		for k = -1, 1 do
			wear(model, "UpperTorso", "GridBarV", Vector3.new(0.08, 3.2, 0.08), CFrame.new(k * 1.1, 0.6, 0.9), Color3.fromRGB(245, 245, 250), Enum.Material.Neon)
			wear(model, "UpperTorso", "GridBarH", Vector3.new(3.2, 0.08, 0.08), CFrame.new(0, 0.6 + k * 1.1, 0.9), Color3.fromRGB(245, 245, 250), Enum.Material.Neon)
		end
		wear(model, "UpperTorso", "GlitchLine", Vector3.new(2.2, 0.12, 1.2), CFrame.new(0.2, 0.1, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color3.fromRGB(230, 40, 60), Enum.Material.Neon)
	elseif id == "gongbaek" then
		-- 3.16.3판 이름 없는 자: 빛나는 것 없이 수수하다. 잿빛 두건을 깊게 눌러써서 얼굴이 그늘에 잠겼고 낡은 목도리와 해진 겉옷
		local HOOD = Color3.fromRGB(70, 69, 68)
		wear(model, "Head", "Hood", Vector3.new(hs.X * 1.18, hs.Y * 1.12, hs.Z * 1.2), CFrame.new(0, hs.Y * 0.08, hs.Z * 0.06), HOOD, Enum.Material.Fabric)
		wear(model, "Head", "HoodBrim", Vector3.new(hs.X * 1.2, hs.Y * 0.22, hs.Z * 0.35), CFrame.new(0, hs.Y * 0.42, -hs.Z * 0.5) * CFrame.Angles(math.rad(-12), 0, 0), HOOD, Enum.Material.Fabric)
		wear(model, "Head", "FaceShade", Vector3.new(hs.X * 0.9, hs.Y * 0.62, 0.05), CFrame.new(0, hs.Y * 0.12, -hs.Z * 0.55), Color3.fromRGB(26, 25, 25), Enum.Material.SmoothPlastic)
		wear(model, "UpperTorso", "Scarf", Vector3.new(2.3, 0.55, 1.35), CFrame.new(0, 0.85, 0), Color3.fromRGB(96, 92, 86), Enum.Material.Fabric)
		wear(model, "UpperTorso", "ScarfTail", Vector3.new(0.5, 1.4, 0.15), CFrame.new(0.5, 0.2, -0.62) * CFrame.Angles(0, 0, math.rad(6)), Color3.fromRGB(96, 92, 86), Enum.Material.Fabric)
		for _, z in ipairs({ -1, 1 }) do
			wear(model, "LowerTorso", "TornCoat", Vector3.new(2.1, 2.2, 0.15), CFrame.new(0, -1.25, z * 0.56), Color3.fromRGB(74, 73, 70), Enum.Material.Fabric)
		end
	elseif id == "hojeop" then
		-- 몽선: 흰 수염의 졸린 노인, 남색 잠꼬깔 (끝에 별 방울), 등 뒤의 창백한 초승달, 손에 든 작은 달 등불
		beard(WHITE_HAIR)
		local NIGHT = Color3.fromRGB(46, 50, 120)
		local MOONC = Color3.fromRGB(255, 236, 180)
		wear(model, "Head", "NightCap", Vector3.new(hs.X * 1.05, hs.Y * 0.45, hs.Z * 1.05), CFrame.new(0, hs.Y * 0.55, 0), NIGHT, Enum.Material.Fabric)
		wear(model, "Head", "NightCapTip", Vector3.new(hs.X * 0.6, hs.Y * 0.7, hs.Z * 0.6), CFrame.new(hs.X * 0.25, hs.Y * 0.95, 0.1) * CFrame.Angles(0, 0, math.rad(-35)), NIGHT, Enum.Material.Fabric)
		wear(model, "Head", "NightCapStar", Vector3.new(0.4, 0.4, 0.4), CFrame.new(hs.X * 0.6, hs.Y * 1.05, 0.15), MOONC, Enum.Material.Neon, Enum.PartType.Ball)
		for k = 0, 5 do
			local a = math.rad(-75 + k * 30)
			wear(model, "UpperTorso", "DreamMoon", Vector3.new(0.35, 0.75 - math.abs(k - 2.5) * 0.08, 0.15), CFrame.new(math.sin(a) * 1.3, 1.1 + math.cos(a) * 1.3 - 0.9, 0.9) * CFrame.Angles(0, 0, -a), MOONC, Enum.Material.Neon)
		end
		wear(model, "LeftHand", "MoonLamp", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, -0.6, 0), MOONC, Enum.Material.Neon, Enum.PartType.Ball)
		wear(model, "LeftHand", "MoonLampCap", Vector3.new(0.75, 0.15, 0.75), CFrame.new(0, -0.2, 0), NIGHT, Enum.Material.Metal)
	elseif id == "chosengha" then
		-- 천성선: 흰 수염, 별을 수놓은 남색 높은 관, 어깨의 금빛 별 둘, 손에 쥔 별 지팡이
		beard(WHITE_HAIR)
		wear(model, "Head", "StarCrown", Vector3.new(hs.X * 0.8, hs.Y * 0.9, hs.Z * 0.8), CFrame.new(0, hs.Y * 0.85, 0), Color3.fromRGB(40, 40, 120), Enum.Material.Fabric)
		wear(model, "Head", "CrownStar", Vector3.new(0.45, 0.45, 0.45), CFrame.new(0, hs.Y * 1.35, 0), style.color2, Enum.Material.Neon, Enum.PartType.Ball)
		for _, x in ipairs({ -1, 1 }) do
			wear(model, "UpperTorso", "ShoulderStar", Vector3.new(0.35, 0.35, 0.35), CFrame.new(x * 0.9, 0.85, -0.2), style.color2, Enum.Material.Neon, Enum.PartType.Ball)
		end
		wear(model, "RightHand", "StarStaff", Vector3.new(0.3, 6.6, 0.3), CFrame.new(0, 1.2, 0), Color3.fromRGB(46, 36, 70), Enum.Material.Wood)
		wear(model, "RightHand", "StarStaffRing", Vector3.new(0.2, 1.6, 1.6), CFrame.new(0, 4.7, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(214, 176, 92), Enum.Material.Metal, Enum.PartType.Cylinder)
		wear(model, "RightHand", "StarStaffGem", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 4.7, 0), style.color2, Enum.Material.Neon, Enum.PartType.Ball)
	end
end

-- 청운 장로: 이야기를 들려주는 노인 (마을)
function Npc.spawnElder(onTalk: (Player) -> ())
	local mf = workspace:FindFirstChild("Masters") or Instance.new("Folder")
	mf.Name = "Masters"
	mf.Parent = workspace
	local robe = Color3.fromRGB(120, 95, 70)
	local model = body({ head = SKIN, torso = robe, arms = Color3.fromRGB(150, 125, 95), legs = Color3.fromRGB(80, 65, 50) }, 1.05)
	model.Name = "Elder"
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = 0
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	local hs = head and head.Size or Vector3.new(1.2, 1.2, 1.2)
	wear(model, "Head", "Beard", Vector3.new(hs.X * 0.55, hs.Y * 1.2, 0.35), CFrame.new(0, -hs.Y * 0.65, -hs.Z * 0.42), Color3.fromRGB(240, 240, 235))
	wear(model, "Head", "Topknot", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, hs.Y * 0.62, 0.05), Color3.fromRGB(235, 235, 230), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	for _, z in ipairs({ -1, 1 }) do
		wear(model, "LowerTorso", "RobePanel", Vector3.new(2.1, 2.4, 0.18), CFrame.new(0, -1.35, z * 0.55), robe)
	end
	wear(model, "RightHand", "Staff", Vector3.new(0.3, 6.5, 0.3), CFrame.new(0, 1.2, 0), Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local up = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local at = Config.ELDER_AT
	model:PivotTo(CFrame.lookAt(at + Vector3.new(0, up, 0), at + Vector3.new(0, up, 10)))
	root.Anchored = true
	model:SetAttribute("NPC", true)
	model:SetAttribute("Master", true)
	model:SetAttribute("Label", "청운 장로")
	if head then
		masterTag(head, "청운 장로", { icon = "📜", name = "이야기 (T)", color = Color3.fromRGB(255, 225, 150), elder = true })
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Elder"
	pp.ActionText = "이야기"
	pp.ObjectText = "청운 장로"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.T
	pp.Parent = root
	pp.Triggered:Connect(onTalk)
	model.Parent = mf
end

-- 3.99.3판: 천상 · 지옥 줄기의 이야기를 들려주는 사람 (천궁 선관 · 나루의 뱃사공)
function Npc.spawnLineGiver(line: string, onTalk: (Player) -> ())
	local info = Config.STORY_LINE_INFO and Config.STORY_LINE_INFO[line]
	if not info or not info.at then
		return
	end
	local mf = workspace:FindFirstChild("Masters") or Instance.new("Folder")
	mf.Name = "Masters"
	mf.Parent = workspace
	local sky = line == "sky"
	local robe = sky and Color3.fromRGB(226, 232, 244) or Color3.fromRGB(46, 40, 44)
	local trim = sky and Color3.fromRGB(110, 150, 210) or Color3.fromRGB(150, 60, 40)
	local model = body({ head = SKIN, torso = robe, arms = robe:Lerp(trim, 0.25), legs = robe:Lerp(Color3.new(0, 0, 0), 0.35) }, 1.05)
	model.Name = sky and "SkyElder" or "HellElder"
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = 0
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	local hs = head and head.Size or Vector3.new(1.2, 1.2, 1.2)
	for _, z in ipairs({ -1, 1 }) do
		wear(model, "LowerTorso", "RobePanel", Vector3.new(2.1, 2.4, 0.18), CFrame.new(0, -1.35, z * 0.55), robe)
	end
	wear(model, "UpperTorso", "Sash", Vector3.new(2.15, 0.3, 1.1), CFrame.new(0, -0.55, 0), trim)
	if sky then
		-- 선관: 높은 관과 흰 불자
		wear(model, "Head", "Crown", Vector3.new(0.7, 0.9, 0.7), CFrame.new(0, hs.Y * 0.75, 0), Color3.fromRGB(40, 44, 60))
		wear(model, "RightHand", "Whisk", Vector3.new(0.2, 2.6, 0.2), CFrame.new(0, 0.4, 0), Color3.fromRGB(160, 120, 70), Enum.Material.Wood)
		wear(model, "RightHand", "WhiskHair", Vector3.new(0.5, 1.8, 0.5), CFrame.new(0, -1.6, 0), Color3.fromRGB(250, 250, 250), Enum.Material.Fabric)
	else
		-- 뱃사공: 넓은 삿갓과 긴 삿대
		wear(model, "Head", "Hat", Vector3.new(0.3, 3.2, 3.2), CFrame.new(0, hs.Y * 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(120, 100, 60), Enum.Material.Fabric, Enum.PartType.Cylinder)
		wear(model, "RightHand", "Pole", Vector3.new(0.3, 9, 0.3), CFrame.new(0, 2.4, 0), Color3.fromRGB(60, 44, 34), Enum.Material.Wood)
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local up = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local at = info.at
	model:PivotTo(CFrame.lookAt(at + Vector3.new(0, up, 0), at + Vector3.new(0, up, -10)))
	root.Anchored = true
	model:SetAttribute("NPC", true)
	model:SetAttribute("Master", true)
	model:SetAttribute("Label", info.who)
	if head then
		masterTag(head, info.who, { icon = info.icon, name = "이야기 (T)", color = sky and Color3.fromRGB(200, 225, 255) or Color3.fromRGB(255, 170, 130), elder = true })
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Elder"
	pp.ActionText = "이야기"
	pp.ObjectText = info.who
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.T
	pp.Parent = root
	pp.Triggered:Connect(onTalk)
	model.Parent = mf
end

-- 3.99.30판 문하생: 사람마다 제자 하나가 문하생 마당의 자리에 서서 권법 자세로 수련한다 (그 사람이 들어와 있는 동안)
local discipleModels: { [Player]: Model } = {}
local discipleSpots: { [number]: Player } = {}
function Npc.spawnDisciple(owner: Player, d: any)
	Npc.despawnDisciple(owner)
	local D = Config.DISCIPLE
	local df = workspace:FindFirstChild("Disciples") or Instance.new("Folder")
	df.Name = "Disciples"
	df.Parent = workspace
	local slot = 1
	while discipleSpots[slot] do
		slot += 1
	end
	discipleSpots[slot] = owner
	local robe = D.robes[d.robe or 1] or D.robes[1]
	local trim = robe:Lerp(Color3.new(1, 1, 1), 0.45)
	local model = body({ head = SKIN, torso = robe, arms = robe:Lerp(trim, 0.2), legs = robe:Lerp(Color3.new(0, 0, 0), 0.35) }, 0.9)
	model.Name = "Disciple_" .. owner.UserId
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = 0
	end
	wear(model, "UpperTorso", "Sash", Vector3.new(2.1, 0.28, 1.08), CFrame.new(0, -0.55, 0), trim)
	wear(model, "Head", "Band", Vector3.new(1.25, 0.22, 1.25), CFrame.new(0, 0.25, 0), trim)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local up = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	-- 자리: 두 줄로 넷씩 (마당 가운데를 본다)
	local col, row = (slot - 1) % 4, math.floor((slot - 1) / 4) % 3
	local at = D.yard + Vector3.new(-9 + col * 6, 0.6, -4 + row * 6)
	model:PivotTo(CFrame.lookAt(at + Vector3.new(0, up, 0), at + Vector3.new(0, up, -10)))
	root.Anchored = true
	model:SetAttribute("NPC", true)
	model:SetAttribute("Style", d.style or "samjae")
	model:SetAttribute("Owner", owner.UserId)
	local head = model:FindFirstChild("Head") :: BasePart?
	if head then
		local g = Instance.new("BillboardGui")
		g.Name = "DiscipleTag"
		g.Size = UDim2.new(0, 260, 0, 52)
		g.StudsOffset = Vector3.new(0, 2.6, 0)
		g.LightInfluence = 0
		g.MaxDistance = 50
		local l = Instance.new("TextLabel")
		l.Name = "Label"
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(235, 225, 200)
		l.TextStrokeTransparency = 0.3
		l.Parent = g
		g.Parent = head
	end
	model.Parent = df
	discipleModels[owner] = model
	Npc.labelDisciple(owner, d)
	return model
end
-- 3.99.61판 동행: 제자 몸을 마당에서 풀어 주인을 따라다니게 (서버의 동행 고리가 걸음 · 공격을 맡는다)
function Npc.discipleModelOf(owner: Player): Model?
	return discipleModels[owner]
end
function Npc.releaseDisciple(owner: Player, at: Vector3): Model?
	local model = discipleModels[owner]
	if not model then
		return nil
	end
	for k, v in pairs(discipleSpots) do
		if v == owner then
			discipleSpots[k] = nil
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum then
		model:PivotTo(CFrame.new(at + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)))
		root.Anchored = false
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
		hum.WalkSpeed = 26
	end
	model:SetAttribute("Companion", true)
	return model
end
function Npc.labelDisciple(owner: Player, d: any)
	local model = discipleModels[owner]
	local head = model and model:FindFirstChild("Head")
	local g = head and head:FindFirstChild("DiscipleTag")
	local l = g and g:FindFirstChild("Label")
	if l and l:IsA("TextLabel") then
		local realm = Config.Realms[math.clamp(d.lv or 1, 1, #Config.Realms)]
		l.Text = string.format("%s의 제자 %s · %s", owner.DisplayName, d.name or "", realm and realm.name or "")
	end
	if model then
		model:SetAttribute("Style", d.style or "samjae")
	end
end
function Npc.despawnDisciple(owner: Player)
	local m = discipleModels[owner]
	if m then
		m:Destroy()
		discipleModels[owner] = nil
	end
	for k, v in pairs(discipleSpots) do
		if v == owner then
			discipleSpots[k] = nil
		end
	end
end

function Npc.spawnMasters(onTrigger: (Player, string) -> ())
	local mf = Instance.new("Folder")
	mf.Name = "Masters"
	mf.Parent = workspace
	for _, style in ipairs(Config.Styles) do
		local info = Config.MASTERS[style.id]
		if info then
			local ok, err = pcall(function()
				local s = 1.2
				-- 3.16.3판: plain 사부는 수수한 잿빛 옷 (멀리서 눈에 띄지 않게)
				local cols = info.plain and { head = SKIN, torso = Color3.fromRGB(78, 78, 80), arms = Color3.fromRGB(88, 87, 86), legs = Color3.fromRGB(58, 57, 56) }
					or { head = SKIN, torso = style.color:Lerp(Color3.new(1, 1, 1), 0.1), arms = style.color:Lerp(Color3.new(1, 1, 1), 0.25), legs = style.color:Lerp(Color3.new(0, 0, 0), 0.55) }
				local model = body(cols, s)
				model.Name = "Master_" .. style.id
				local hum = model:FindFirstChildOfClass("Humanoid")
				local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
				if hum then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					hum.WalkSpeed = 0
					hum.JumpPower = 0
				end
				-- 허리띠 (권법의 둘째 빛깔)
				local lower = model:FindFirstChild("LowerTorso")
				if lower and lower:IsA("BasePart") then
					local sash = Instance.new("Part")
					sash.Name = "Sash"
					sash.Size = Vector3.new(lower.Size.X * 1.08, 0.35, lower.Size.Z * 1.15)
					sash.Color = info.plain and Color3.fromRGB(64, 62, 60) or style.color2
					sash.Material = Enum.Material.Fabric
					sash.CanCollide = false
					sash.CanQuery = false
					sash.Massless = true
					sash.CFrame = lower.CFrame * CFrame.new(0, 0.1, 0)
					sash.Parent = model
					local weld = Instance.new("WeldConstraint")
					weld.Part0 = lower
					weld.Part1 = sash
					weld.Parent = sash
				end
				pcall(dressMaster, model, style)
				local up = (hum and hum.HipHeight or 2 * s) + root.Size.Y / 2
				local at = info.at
				local face = Vector3.new(0, at.Y, 0) - at
				face = Vector3.new(face.X, 0, face.Z)
				local pos = at + Vector3.new(0, up, 0)
				local base = CFrame.lookAt(pos, pos + (face.Magnitude > 1 and face.Unit or Vector3.new(0, 0, 1)))
				if info.lean then
					-- 오른쪽 바위에 기대어 선다 (발을 축으로 몸을 오른쪽으로 기울인다)
					base = base * CFrame.new(0, -up, 0) * CFrame.Angles(0, 0, -math.rad(info.lean)) * CFrame.new(0, up, 0)
				end
				model:PivotTo(base)
				root.Anchored = true
				model:SetAttribute("NPC", true)
				model:SetAttribute("Master", true)
				model:SetAttribute("Awaken", info.plain and 0 or 2)
				model:SetAttribute("Quote", info.quote)
				-- 발밑의 빛나는 진 (plain 사부는 없다)
				for i, r in ipairs(info.plain and {} or { 5, 3.2 }) do
					local sig = Instance.new("Part")
					sig.Name = "MasterSigil"
					sig.Anchored = true
					sig.CanCollide = false
					sig.CanQuery = false
					sig.Shape = Enum.PartType.Cylinder
					sig.Size = Vector3.new(0.1, r * 2, r * 2)
					sig.CFrame = CFrame.new(at + Vector3.new(0, 0.08 + i * 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
					sig.Color = i == 1 and style.color or style.color2
					sig.Material = Enum.Material.Neon
					sig.Transparency = i == 1 and 0.55 or 0.7
					sig.Parent = mf
				end
				-- plain 사부는 권법 자세·기운 구슬·시범·장신구 없이 그냥 서 있다 (Style을 달지 않는다)
				if info.plain then
					model:SetAttribute("Plain", true)
				else
					model:SetAttribute("Style", style.id)
				end
				model:SetAttribute("Label", info.name)
				local head = model:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					masterTag(head, info.name, style, info.secret == true)
					local tag = head:FindFirstChild("MasterTag")
					if info.plain and tag and tag:IsA("BillboardGui") then
						-- 가까이 가야 이름표가 보인다
						tag.MaxDistance = 22
						tag.AlwaysOnTop = false
					end
				end
				local pp = Instance.new("ProximityPrompt")
				pp.Name = "Master"
				pp.ActionText = "권법 배우기"
				pp.ObjectText = info.name
				pp.HoldDuration = 0
				pp.MaxActivationDistance = 16
				pp.RequiresLineOfSight = false
				pp.KeyboardKeyCode = Enum.KeyCode.T
				pp.Parent = root
				pp.Triggered:Connect(function(player: Player)
					onTrigger(player, style.id)
				end)
				model.Parent = mf
			end)
			if not ok then
				warn("[권왕] 사부 만들기 오류:", style.id, err)
			end
		end
	end
end

-- 싸움 없이 치운다 (시험이 끝났을 때)
function Npc.despawn(f: any)
	for i, e in ipairs(Npc.list) do
		if e.f == f then
			table.remove(Npc.list, i)
			for player in pairs(e.engaged) do
				Push:FireClient(player, "boss", nil)
			end
			break
		end
	end
	Combat.unregister(f.model)
	f.model:Destroy()
end

-- 쓰러진 사람: 보스와 맞붙은 기록을 지우고 체력 막대를 걷는다
function Npc.forget(player: Player)
	for _, e in ipairs(Npc.list) do
		e.engaged[player] = nil
		if e.target and e.target.player == player then
			e.target = nil
		end
	end
	Push:FireClient(player, "boss", nil)
end

function Npc.find(model: Model): Enemy?
	for _, e in ipairs(Npc.list) do
		if e.f.model == model then
			return e
		end
	end
	return nil
end

-- 쓰러진 적: 잠시 뒤 치우고 정해진 시간 뒤 다시 나타난다
function Npc.onDeath(f: any)
	for i, e in ipairs(Npc.list) do
		if e.f == f then
			table.remove(Npc.list, i)
			for player in pairs(e.engaged) do
				Push:FireClient(player, "boss", nil)
			end
			task.delay(2.5, function()
				Combat.unregister(f.model)
				f.model:Destroy()
			end)
			local wait = e.kind == "boss" and (e.def.respawn or 120) or (Config.EARLY_ENEMIES[e.typeId] and Config.ENEMY_RESPAWN_EARLY) or Config.ENEMY_RESPAWN
			if e.region == "simma" or e.region == "trial" or e.region == "summon" or e.region == "test" then
				return -- 심마는 다시 나타나지 않는다
			end
			task.delay(wait, function()
				local ok, err = pcall(Npc.spawn, e.typeId, e.kind == "boss", (e :: any).camp or e.home, e.region)
				if not ok then
					warn("[권왕] 적 다시 만들기 오류:", e.typeId, err)
				end
			end)
			return
		end
	end
end

------------------------------------------------------------------------
-- 생각하기 (0.1초마다)
------------------------------------------------------------------------
-- 2.1판: 높이가 크게 다르면 (지상과 천상) 아주 먼 것으로 친다. 천상의 적이 바로 아래 땅의 사람을 쫓지 않게
local function flatDist(a: Vector3, b: Vector3): number
	if math.abs(a.Y - b.Y) > 600 then
		return math.huge
	end
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function inSafe(pos: Vector3): boolean
	return Config.inSafe(pos)
end

local function faceTo(e: Enemy, pos: Vector3)
	local root = e.f.root
	local p = root.Position
	local dir = Vector3.new(pos.X - p.X, 0, pos.Z - p.Z)
	if dir.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(p, p + dir)
	end
end

local function nearestPlayer(e: Enemy, radius: number): any?
	local best, bestD = nil, radius
	local pos = e.f.root.Position
	-- 겨루기 상대 (관문 수호자·흘리기 사범)는 안전한 곳 안의 사람과도 겨룬다
	local anywhere = e.def.duel == true
	for _, player in ipairs(Players:GetPlayers()) do
		local pf = Combat.fighterOfPlayer(player)
		if pf and not pf.dead and (anywhere or not inSafe(pf.root.Position)) then
			local d = flatDist(pf.root.Position, pos)
			if d < bestD then
				best, bestD = pf, d
			end
		end
	end
	return best
end

local function attack(e: Enemy, move: any)
	local f = e.f
	local tgt = e.target
	if not tgt then
		return
	end
	e.seq += 1
	local speed = ((e.phase2 and e.def.phase2 and e.def.phase2.speed) or 1) * (e.def.atkSpeed or 1)
	faceTo(e, tgt.root.Position)
	local act = Combat.begin(f, move, move.id, e.seq, { enemy = true, speed = speed, align = move.windup / speed })
	f.hum:MoveTo(f.root.Position)
	-- 2.1판: 흘리기 시험의 사부는 주먹이 닿기 직전을 머리 위의 F로 알려 준다
	if (f :: any).deflectCue and tgt.player and move.hits[1] then
		Push:FireClient(tgt.player, "deflectCue", { m = f.model, t = move.hits[1].t / speed })
	end
	-- 순간이동 (보스): 멈칫이 끝나기 직전 상대 등 뒤로
	if move.teleport then
		task.delay(math.max(0, move.windup / speed - 0.12), function()
			if f.act == act and not f.dead and not tgt.dead then
				local behind = tgt.root.Position - Combat.look(tgt) * 4
				f.root.CFrame = CFrame.lookAt(behind, Vector3.new(tgt.root.Position.X, behind.Y, tgt.root.Position.Z))
				Push:FireAllClients("blink", f.model, behind)
			end
		end)
	end
	-- 앞으로 내딛기
	if move.lunge then
		task.delay(math.max(0, move.windup / speed - 0.08), function()
			if f.act == act and not f.dead then
				if e.target then
					faceTo(e, e.target.root.Position)
				end
				f.root.AssemblyLinearVelocity = Combat.look(f) * (move.lunge / 0.22) + Vector3.new(0, 2, 0)
			end
		end)
	end
	for i, h in ipairs(move.hits) do
		task.delay(h.t / speed, function()
			if f.act ~= act or f.dead then
				return
			end
			f.lastSwingAt = os.clock()
			-- 큰 보스는 팔이 길다
			local hh = h
			if e.def.reach then
				hh = table.clone(h)
				hh.range *= e.def.reach
				hh.radius *= e.def.reach
			end
			for _, victim in ipairs(Combat.query(f, hh)) do
				Combat.applyHit(f, victim, hh, { move = move, act = act, unblockable = move.unblockable, slotKey = i })
			end
		end)
	end
	local recover = (0.55 + math.random() * 0.7) / speed
	if e.kind == "boss" then
		recover *= 0.7
	end
	e.nextAttack = os.clock() + act.dur + recover
	e.attackingUntil = os.clock() + act.dur + 0.25
end

------------------------------------------------------------------------
-- 보스 패턴: 바닥에 붉은 표시가 먼저 뜨고 잠시 뒤 터진다 (대시로 피하거나 표시 밖으로)
--   quake  보스 둘레가 울린다            leap   표적 자리로 뛰어올라 내려찍는다
--   charge 표적 쪽으로 한 줄 돌진         rain   표적 둘레 여러 곳에 벼락·얼음·피
--   donut  보스에서 떨어진 고리가 터진다 (보스 품으로 파고들면 안전)
--   summon 부하를 부른다
------------------------------------------------------------------------
local BOSS_RED = Color3.fromRGB(255, 60, 40)
local function playersNear(f: any, center: Vector3, r0: number, r1: number): { any }
	local out = {}
	for _, o in pairs(Combat.fighters) do
		if Combat.hostile(f, o) and not o.dead then
			local d = Vector3.new(o.root.Position.X - center.X, 0, o.root.Position.Z - center.Z).Magnitude
			if d >= r0 and d <= r1 then
				table.insert(out, o)
			end
		end
	end
	return out
end

local function bossHit(e: Enemy, victims: { any }, h: any, name: string)
	for _, o in ipairs(victims) do
		Combat.applyHit(e.f, o, h, { move = { name = name }, unblockable = true })
	end
end

local function telegraph(at: Vector3, radius: number, time: number, color: Color3?)
	Push:FireAllClients("skillfx", { kind = "bossTele", at = at, radius = radius, time = time, color = color or BOSS_RED })
end
-- 3.45판: 한 줄 (선분) 위의 사람
local function playersOnSeg(f: any, a: Vector3, b: Vector3, width: number): { any }
	local out = {}
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local L2 = ab:Dot(ab)
	for _, o in pairs(Combat.fighters) do
		if Combat.hostile(f, o) and not o.dead then
			local ap = Vector3.new(o.root.Position.X - a.X, 0, o.root.Position.Z - a.Z)
			local t = L2 > 0 and math.clamp(ap:Dot(ab) / L2, 0, 1) or 0
			if (ap - ab * t).Magnitude <= width / 2 + 1 then
				table.insert(out, o)
			end
		end
	end
	return out
end
local function flatDir(a: number): Vector3
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function runPattern(e: Enemy, tgt: any, pat: any, phase: number)
	local f = e.f
	local sp = 1 + 0.15 * (phase - 1) -- 단계가 오를수록 빨라진다
	local warn = (pat.warn or 1.0) / sp
	local h = pat.hit
	local kind = pat.kind
	-- 몸짓 (멈칫하며 기를 모은다)
	local act = Combat.begin(f, { id = "bp_" .. kind, name = pat.name, pose = pat.pose or "w_overhead", dur = warn + 0.5, hits = {} }, "pat", e.seq + 1, { enemy = true })
	e.seq += 1
	f.hum:MoveTo(f.root.Position)
	faceTo(e, tgt.root.Position)
	Push:FireAllClients("bossCall", { m = f.model, name = pat.name })
	local bigR = pat.radius or pat.outer or (pat.length and pat.length * 0.4) or 20
	if kind ~= "summon" then
		Push:FireAllClients("skillfx", { kind = "bossStart", m = f.model, radius = bigR, time = warn, color = pat.color or BOSS_RED })
	end
	local function later(sec: number, fn: () -> ())
		task.delay(sec, function()
			if not f.dead and f.root.Parent then
				fn()
			end
		end)
	end
	if kind == "quake" then
		local at = f.root.Position
		telegraph(at, pat.radius, warn)
		later(warn, function()
			Push:FireAllClients("skillfx", { kind = "wave", at = at, radius = pat.radius, color = BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = pat.radius, pkind = "quake", color = pat.color or BOSS_RED })
			bossHit(e, playersNear(f, at, 0, pat.radius), h, pat.name)
		end)
	elseif kind == "leap" then
		local at = tgt.root.Position
		telegraph(at, pat.radius, warn)
		later(warn * 0.55, function()
			-- 뛰어오른다 (보이게 높이)
			f.root.AssemblyLinearVelocity = Vector3.new(0, 70, 0)
		end)
		later(warn, function()
			f.root.CFrame = CFrame.new(at + Vector3.new(0, 4 * (e.def.scale or 1), 0)) * (f.root.CFrame - f.root.Position)
			Push:FireAllClients("skillfx", { kind = "drop", at = at, radius = pat.radius, color = BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = pat.radius, pkind = "leap", color = pat.color or BOSS_RED })
			bossHit(e, playersNear(f, at, 0, pat.radius), h, pat.name)
		end)
	elseif kind == "charge" then
		local from = f.root.Position
		local dir = Vector3.new(tgt.root.Position.X - from.X, 0, tgt.root.Position.Z - from.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
		local len = pat.length or 40
		local times = pat.times or 1
		for k = 0, times - 1 do
			later(k * (warn + 0.35), function()
				local start = f.root.Position
				if k > 0 and e.target then
					local d2 = Vector3.new(e.target.root.Position.X - start.X, 0, e.target.root.Position.Z - start.Z)
					dir = d2.Magnitude > 0.1 and d2.Unit or dir
				end
				Push:FireAllClients("skillfx", { kind = "bossLineTele", from = start, to = start + dir * len, width = pat.width or 8, time = warn, color = BOSS_RED })
				later(warn, function()
					local p0 = f.root.Position
					f.root.CFrame = CFrame.lookAt(p0, p0 + dir)
					f.root.AssemblyLinearVelocity = dir * (len / 0.35)
					Push:FireAllClients("afterimage", f.model)
					Push:FireAllClients("skillfx", { kind = "bossDash", from = p0, to = p0 + dir * len, width = pat.width or 8, color = pat.color or BOSS_RED })
					local hitSet = {}
					for s = 1, 5 do
						later(s * 0.07, function()
							for _, o in ipairs(playersNear(f, f.root.Position, 0, (pat.width or 8) * 0.6 + 2)) do
								if not hitSet[o] then
									hitSet[o] = true
									bossHit(e, { o }, h, pat.name)
								end
							end
						end)
					end
				end)
			end)
		end
	elseif kind == "rain" then
		local n = (pat.count or 5) + (phase - 1) * 2
		for i = 1, n do
			local base = tgt.root.Position
			local a = math.random() * math.pi * 2
			local at = i == 1 and base or base + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(4, pat.spread or 18)
			later((i - 1) * 0.12, function()
				telegraph(at, pat.radius, warn, pat.color)
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = pat.radius, fx = pat.fx or "lightning", color = pat.color or BOSS_RED })
					Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = pat.radius, pkind = "rain", color = pat.color or BOSS_RED })
					bossHit(e, playersNear(f, at, 0, pat.radius), h, pat.name)
				end)
			end)
		end
	elseif kind == "donut" then
		local at = f.root.Position
		Push:FireAllClients("skillfx", { kind = "bossDonut", at = at, inner = pat.inner, outer = pat.outer, time = warn, color = BOSS_RED })
		later(warn, function()
			Push:FireAllClients("skillfx", { kind = "wave", at = at, radius = pat.outer, color = BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = pat.outer, pkind = "quake", color = pat.color or BOSS_RED })
			bossHit(e, playersNear(f, at, pat.inner, pat.outer), h, pat.name)
		end)
	-- 3.45판 새 패턴 아홉 -------------------------------------------------
	elseif kind == "cross" then
		-- 십자 참격: 보스에서 네 갈래 (3단계는 여덟 갈래) 줄이 뻗어 터지고, 2단계부터 45도 돌려 한 번 더
		local at = f.root.Position
		local L, W = pat.length or 46, pat.width or 8
		local waves = phase >= 2 and 2 or 1
		for wv = 0, waves - 1 do
			later(wv * (warn * 0.8 + 0.25), function()
				local base = f.root.Position
				local arms = phase >= 3 and 8 or 4
				local off = wv * math.pi / 4 + math.random() * 0.3
				local segs = {}
				for k = 0, arms - 1 do
					local d = flatDir(off + k / arms * math.pi * 2)
					table.insert(segs, base + d * L)
					Push:FireAllClients("skillfx", { kind = "bossLineTele", from = base, to = base + d * L, width = W, time = warn, color = pat.color or BOSS_RED })
				end
				later(warn, function()
					local hitSet = {}
					for _, to in ipairs(segs) do
						Push:FireAllClients("skillfx", { kind = "bossBeam", from = base, to = to, width = W, color = pat.color or BOSS_RED })
						for _, o in ipairs(playersOnSeg(f, base, to, W)) do
							if not hitSet[o] then
								hitSet[o] = true
								bossHit(e, { o }, h, pat.name)
							end
						end
					end
				end)
			end)
		end
		local _ = at
	elseif kind == "spiral" then
		-- 나선: 보스에서 바깥으로 소용돌이치며 차례로 터진다 (멈추지 말고 돌아 나가라)
		local base = f.root.Position
		local n = (pat.count or 14) + (phase - 1) * 4
		local turns = pat.turns or 1.6
		local R = pat.spread or 36
		local a0 = math.random() * math.pi * 2
		for i = 1, n do
			local u = i / n
			local at = base + flatDir(a0 + u * turns * math.pi * 2) * (6 + u * R)
			later((i - 1) * 0.09, function()
				telegraph(at, pat.radius or 6, warn, pat.color)
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = pat.radius or 6, fx = pat.fx or "lightning", color = pat.color or BOSS_RED })
					bossHit(e, playersNear(f, at, 0, pat.radius or 6), h, pat.name)
				end)
			end)
		end
	elseif kind == "rings" then
		-- 파문: 보스에서 고리 셋이 차례로 바깥으로 퍼진다 (고리 사이 틈으로 피하거나 안으로 파고들기)
		local at = f.root.Position
		local w = pat.ringWidth or 7
		local n = (pat.count or 3) + (phase >= 3 and 1 or 0)
		for k = 0, n - 1 do
			local r0 = 6 + k * (w + 6)
			later(k * 0.45, function()
				Push:FireAllClients("skillfx", { kind = "bossDonut", at = at, inner = r0, outer = r0 + w, time = warn, color = pat.color or BOSS_RED })
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "wave", at = at, radius = r0 + w, color = pat.color or BOSS_RED })
					bossHit(e, playersNear(f, at, r0, r0 + w), h, pat.name)
				end)
			end)
		end
	elseif kind == "chase" then
		-- 추격의 낙인: 표적의 발밑에 연달아 낙인이 찍혀 쫓아온다 (계속 움직여라)
		local n = (pat.count or 6) + (phase - 1) * 2
		for i = 1, n do
			later((i - 1) * (pat.every or 0.32), function()
				if tgt.dead or not tgt.root.Parent then
					return
				end
				local at = tgt.root.Position
				telegraph(at, pat.radius or 7, warn * 0.75, pat.color)
				later(warn * 0.75, function()
					Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = pat.radius or 7, fx = pat.fx or "lightning", color = pat.color or BOSS_RED })
					bossHit(e, playersNear(f, at, 0, pat.radius or 7), h, pat.name)
				end)
			end)
		end
	elseif kind == "safezone" then
		-- 단 하나의 피난처: 둘레 전부가 터진다. 초록 원 (피난처) 안만 안전하다 (단계가 오를수록 피난처가 줄고 좁다)
		local at = f.root.Position
		local R = pat.radius or 40
		local nSafe = math.max(1, (pat.safe or 3) - (phase - 1))
		local safeR = math.max(5, (pat.safeRadius or 8) - (phase - 1))
		local safes = {}
		local a0 = math.random() * math.pi * 2
		for k = 1, nSafe do
			local sp2 = at + flatDir(a0 + k / nSafe * math.pi * 2) * (R * (0.45 + math.random() * 0.3))
			table.insert(safes, sp2)
			Push:FireAllClients("skillfx", { kind = "safeMark", at = sp2, radius = safeR, time = warn * 1.4 })
		end
		telegraph(at, R, warn * 1.4, pat.color)
		later(warn * 1.4, function()
			Push:FireAllClients("skillfx", { kind = "wave", at = at, radius = R, color = pat.color or BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = R, pkind = "quake", color = pat.color or BOSS_RED })
			local victims = {}
			for _, o in ipairs(playersNear(f, at, 0, R)) do
				local safe = false
				for _, sp2 in ipairs(safes) do
					if Vector3.new(o.root.Position.X - sp2.X, 0, o.root.Position.Z - sp2.Z).Magnitude <= safeR + 1 then
						safe = true
					end
				end
				if not safe then
					table.insert(victims, o)
				end
			end
			bossHit(e, victims, h, pat.name)
		end)
	elseif kind == "beam" then
		-- 휩쓰는 광선: 보스 앞에서 시작한 긴 빛줄기가 부채꼴로 휩쓴다 (줄이 지나가는 쪽 반대로, 또는 보스 뒤로)
		local base = f.root.Position
		local L, W = pat.length or 50, pat.width or 7
		local d0 = Vector3.new(tgt.root.Position.X - base.X, 0, tgt.root.Position.Z - base.Z)
		local a0 = math.atan2(d0.Z, d0.X)
		local sweep = math.rad(pat.sweep or 150) * (math.random() < 0.5 and 1 or -1)
		local steps = pat.steps or 9
		a0 -= sweep / 2
		Push:FireAllClients("skillfx", { kind = "bossLineTele", from = base, to = base + flatDir(a0) * L, width = W, time = warn, color = pat.color or BOSS_RED })
		for k = 0, steps do
			later(warn + k * 0.12, function()
				local d = flatDir(a0 + sweep * k / steps)
				local p0 = f.root.Position
				Push:FireAllClients("skillfx", { kind = "bossBeam", from = p0, to = p0 + d * L, width = W, color = pat.color or BOSS_RED })
				bossHit(e, playersOnSeg(f, p0, p0 + d * L, W), h, pat.name)
			end)
		end
	elseif kind == "meteor" then
		-- 거대 운석: 표적 자리에 아주 큰 원. 오래 기다렸다가 크게 터진다 (원 밖으로 멀리)
		local at = tgt.root.Position
		local R = pat.radius or 22
		telegraph(at, R, warn * 1.7, pat.color)
		Push:FireAllClients("skillfx", { kind = "mark", at = at, radius = R * 0.35, time = warn * 1.7, color = pat.color or BOSS_RED })
		later(warn * 1.7, function()
			Push:FireAllClients("skillfx", { kind = "drop", at = at, radius = R, color = pat.color or BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = at, radius = R, pkind = "leap", color = pat.color or BOSS_RED })
			bossHit(e, playersNear(f, at, 0, R), h, pat.name)
		end)
	elseif kind == "grid" then
		-- 격자 폭발: 보스 둘레가 바둑판처럼 나뉘어 한 칸 건너 한 칸씩, 두 번 엇갈려 터진다 (방금 터진 칸으로 옮겨라)
		local base = f.root.Position
		local cell = pat.cell or 10
		local n = pat.size or 3
		for wv = 0, 1 do
			later(wv * (warn + 0.2), function()
				for gx = -n, n do
					for gz = -n, n do
						if (gx + gz + wv) % 2 == 0 then
							local at = base + Vector3.new(gx * cell, 0, gz * cell)
							telegraph(at, cell * 0.55, warn, pat.color)
							later(warn, function()
								Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = cell * 0.55, fx = pat.fx or "lightning", color = pat.color or BOSS_RED, small = true })
								bossHit(e, playersNear(f, at, 0, cell * 0.55), h, pat.name)
							end)
						end
					end
				end
			end)
		end
	elseif kind == "blink" then
		-- 그림자 습격: 보스가 사라졌다가 표적 등 뒤에 나타나 베고, 2단계부터 한 번 더
		local times = 1 + (phase >= 2 and 1 or 0)
		for k = 0, times - 1 do
			later(k * (warn + 0.3), function()
				if tgt.dead or not tgt.root.Parent then
					return
				end
				local tp = tgt.root.Position
				local back = -Vector3.new(tgt.root.CFrame.LookVector.X, 0, tgt.root.CFrame.LookVector.Z)
				back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
				local at = tp + back * 5
				telegraph(tp, pat.radius or 9, warn * 0.7, pat.color)
				later(warn * 0.7, function()
					Push:FireAllClients("afterimage", f.model)
					f.root.CFrame = CFrame.lookAt(at + Vector3.new(0, 2 * (e.def.scale or 1), 0), Vector3.new(tp.X, at.Y + 2 * (e.def.scale or 1), tp.Z))
					Push:FireAllClients("skillfx", { kind = "bossImpact", at = tp, radius = pat.radius or 9, pkind = "rain", color = pat.color or BOSS_RED })
					bossHit(e, playersNear(f, tp, 0, pat.radius or 9), h, pat.name)
				end)
			end)
		end
	-- 3.46판 새 패턴 여덟 ------------------------------------------------
	elseif kind == "orbit" then
		-- 회전 칼날: 보스 둘레를 빛의 칼날이 돌며 지나가는 사람을 벤다 (고리 바깥이나 보스 품으로)
		local n = (pat.count or 3) + (phase - 1)
		local R, dur = pat.orbit or 12, pat.dur or 3.2
		local spd = (pat.speed or 2.2) * (math.random() < 0.5 and 1 or -1)
		local a0 = math.random() * math.pi * 2
		local at0 = f.root.Position
		Push:FireAllClients("skillfx", { kind = "bossDonut", at = at0, inner = R - 3, outer = R + 3, time = warn, color = pat.color or BOSS_RED })
		later(warn, function()
			Push:FireAllClients("skillfx", { kind = "bossOrbit", m = f.model, radius = R, n = n, speed = spd, dur = dur, a0 = a0, size = pat.blade or 4, color = pat.color or BOSS_RED })
			local hitAt: { [any]: number } = {}
			local t0 = os.clock()
			for k = 0, math.floor(dur / 0.1) do
				later(k * 0.1, function()
					local c = f.root.Position
					local t = os.clock() - t0
					for b = 0, n - 1 do
						local bp = c + flatDir(a0 + spd * t + b / n * math.pi * 2) * R
						for _, o in ipairs(playersNear(f, bp, 0, (pat.blade or 4) * 0.6 + 1.5)) do
							if not hitAt[o] or os.clock() - hitAt[o] > 0.6 then
								hitAt[o] = os.clock()
								bossHit(e, { o }, h, pat.name)
							end
						end
					end
				end)
			end
		end)
	elseif kind == "lanes" then
		-- 줄 폭격: 둘레를 가로지르는 띠가 한 줄 건너 한 줄씩, 두 번 엇갈려 터진다 (방금 터진 줄로 옮겨라)
		local c = f.root.Position
		local d0 = Vector3.new(tgt.root.Position.X - c.X, 0, tgt.root.Position.Z - c.Z)
		local fwd = d0.Magnitude > 0.1 and d0.Unit or Vector3.new(0, 0, -1)
		local side = Vector3.new(-fwd.Z, 0, fwd.X)
		local W, L, n = pat.width or 7, pat.length or 60, pat.count or 7
		for wv = 0, 1 do
			later(wv * (warn + 0.25), function()
				local hitSet = {}
				for k = 0, n - 1 do
					if (k + wv) % 2 == 0 then
						local mid = c + fwd * ((k - (n - 1) / 2) * W)
						local a, b = mid - side * L / 2, mid + side * L / 2
						Push:FireAllClients("skillfx", { kind = "bossLineTele", from = a, to = b, width = W, time = warn, color = pat.color or BOSS_RED })
						later(warn, function()
							Push:FireAllClients("skillfx", { kind = "bossBeam", from = a, to = b, width = W, color = pat.color or BOSS_RED })
							for _, o in ipairs(playersOnSeg(f, a, b, W)) do
								if not hitSet[o] then
									hitSet[o] = true
									bossHit(e, { o }, h, pat.name)
								end
							end
						end)
					end
				end
			end)
		end
	elseif kind == "half" then
		-- 반쪽 베기: 보스 왼쪽 또는 오른쪽 절반이 통째로 터진다 (2단계부터 반대쪽도 이어서)
		local c = f.root.Position
		local d0 = Vector3.new(tgt.root.Position.X - c.X, 0, tgt.root.Position.Z - c.Z)
		local fwd = d0.Magnitude > 0.1 and d0.Unit or Vector3.new(0, 0, -1)
		local side = Vector3.new(-fwd.Z, 0, fwd.X) * (math.random() < 0.5 and 1 or -1)
		local R = pat.radius or 34
		local times = phase >= 2 and 2 or 1
		for k = 0, times - 1 do
			later(k * (warn + 0.3), function()
				local sd = k == 0 and side or -side
				local cc = f.root.Position
				local a, b = cc + sd * 1.5, cc + sd * R
				Push:FireAllClients("skillfx", { kind = "bossLineTele", from = a, to = b, width = R * 2, time = warn, color = pat.color or BOSS_RED })
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "bossImpact", at = cc + sd * R * 0.5, radius = R * 0.6, pkind = "quake", color = pat.color or BOSS_RED })
					bossHit(e, playersOnSeg(f, a, b, R * 2), h, pat.name)
				end)
			end)
		end
	elseif kind == "shockline" then
		-- 지면 균열: 보스에서 표적 쪽으로 땅이 갈라지며 터짐이 달려간다 (옆으로 비켜라). 3단계는 세 갈래
		local c = f.root.Position
		local d0 = Vector3.new(tgt.root.Position.X - c.X, 0, tgt.root.Position.Z - c.Z)
		local a0 = math.atan2(d0.Z, d0.X)
		local lines = phase >= 3 and 3 or 1
		local L, step = pat.length or 48, 4.5
		for ln = 0, lines - 1 do
			local a = a0 + (ln - (lines - 1) / 2) * math.rad(28)
			local dir = flatDir(a)
			Push:FireAllClients("skillfx", { kind = "bossLineTele", from = c, to = c + dir * L, width = pat.width or 6, time = warn, color = pat.color or BOSS_RED })
			for k = 1, math.floor(L / step) do
				later(warn + k * 0.05, function()
					local at = c + dir * (k * step)
					Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = (pat.width or 6) * 0.6, fx = pat.fx or "lightning", color = pat.color or BOSS_RED, small = true })
					bossHit(e, playersNear(f, at, 0, (pat.width or 6) * 0.6), h, pat.name)
				end)
			end
		end
	elseif kind == "pull" then
		-- 흡인: 보스가 둘레를 빨아들였다가 품 안을 터뜨린다 (대시로 바깥으로 버텨라)
		local c = f.root.Position
		local R, inner = pat.range or 34, pat.radius or 11
		telegraph(c, inner, warn + (pat.dur or 1.6), pat.color)
		Push:FireAllClients("skillfx", { kind = "bossDonut", at = c, inner = inner, outer = R, time = warn, color = Color3.fromRGB(150, 120, 255) })
		for k = 0, math.floor((pat.dur or 1.6) / 0.2) do
			later(warn + k * 0.2, function()
				for _, o in ipairs(playersNear(f, f.root.Position, inner * 0.6, R)) do
					if o.player then
						local d = f.root.Position - o.root.Position
						d = Vector3.new(d.X, 0, d.Z)
						Push:FireClient(o.player, "knock", d.Unit * (pat.force or 16), 0)
					end
				end
			end)
		end
		later(warn + (pat.dur or 1.6), function()
			local cc = f.root.Position
			Push:FireAllClients("skillfx", { kind = "wave", at = cc, radius = inner, color = pat.color or BOSS_RED })
			Push:FireAllClients("skillfx", { kind = "bossImpact", at = cc, radius = inner, pkind = "quake", color = pat.color or BOSS_RED })
			bossHit(e, playersNear(f, cc, 0, inner), h, pat.name)
		end)
	elseif kind == "shower" then
		-- 유성우: 보스 둘레 넓게 작은 원이 비처럼 흩뿌려진다 (빈자리를 찾아라)
		local c = f.root.Position
		local n = (pat.count or 13) + (phase - 1) * 3
		local R = pat.spread or 30
		for i = 1, n do
			local at = c + flatDir(math.random() * math.pi * 2) * (math.sqrt(math.random()) * R)
			later((i - 1) * 0.06, function()
				telegraph(at, pat.radius or 4.5, warn, pat.color)
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "strike", at = at, radius = pat.radius or 4.5, fx = pat.fx or "lightning", color = pat.color or BOSS_RED, small = true })
					bossHit(e, playersNear(f, at, 0, pat.radius or 4.5), h, pat.name)
				end)
			end)
		end
	elseif kind == "fan" then
		-- 세 번 부채 베기: 앞쪽 부채꼴을 왼쪽 · 오른쪽 · 가운데 차례로 벤다 (표시를 보고 빈 쪽으로)
		local L, ang = pat.length or 26, pat.angle or 70
		local order = math.random() < 0.5 and { -1, 1, 0 } or { 1, -1, 0 }
		for k, sgn in ipairs(order) do
			later((k - 1) * (warn * 0.7 + 0.15), function()
				local c = f.root.Position
				local d0 = e.target and Vector3.new(e.target.root.Position.X - c.X, 0, e.target.root.Position.Z - c.Z) or Combat.look(f)
				local ac = math.atan2(d0.Z, d0.X) + sgn * math.rad(ang * 0.75)
				for r = -2, 2 do
					local d = flatDir(ac + math.rad(ang / 2) * r / 2)
					Push:FireAllClients("skillfx", { kind = "bossLineTele", from = c, to = c + d * L, width = 3.5, time = warn * 0.7, color = pat.color or BOSS_RED })
				end
				later(warn * 0.7, function()
					local cc = f.root.Position
					Push:FireAllClients("skillfx", { kind = "bossBeam", from = cc, to = cc + flatDir(ac) * L, width = 6, color = pat.color or BOSS_RED })
					local cosA = math.cos(math.rad(ang / 2))
					local victims = {}
					for _, o in ipairs(playersNear(f, cc, 0, L)) do
						local to = Vector3.new(o.root.Position.X - cc.X, 0, o.root.Position.Z - cc.Z)
						if to.Magnitude < 3 or flatDir(ac):Dot(to.Unit) >= cosA then
							table.insert(victims, o)
						end
					end
					bossHit(e, victims, h, pat.name)
				end)
			end)
		end
	elseif kind == "crisscross" then
		-- 분신 교차 돌진: 표적을 꿰뚫는 줄이 여러 방향에서 차례로 그어지고 보스의 분신이 그 줄로 돌진한다
		local n = (pat.count or 3) + (phase >= 3 and 1 or 0)
		local L, W = pat.length or 50, pat.width or 6
		local a0 = math.random() * math.pi * 2
		for k = 0, n - 1 do
			later(k * 0.35, function()
				if tgt.dead or not tgt.root.Parent then
					return
				end
				local mid = tgt.root.Position
				local d = flatDir(a0 + k * math.pi / n + (math.random() - 0.5) * 0.3)
				local a, b = mid - d * L / 2, mid + d * L / 2
				Push:FireAllClients("skillfx", { kind = "bossLineTele", from = a, to = b, width = W, time = warn, color = pat.color or BOSS_RED })
				later(warn, function()
					Push:FireAllClients("skillfx", { kind = "bossDash", from = a, to = b, width = W, color = pat.color or BOSS_RED })
					bossHit(e, playersOnSeg(f, a, b, W), h, pat.name)
				end)
			end)
		end
	elseif kind == "summon" then
		local alive = 0
		for _, o in ipairs(Npc.list) do
			if (o :: any).summoner == e and not o.f.dead then
				alive += 1
			end
		end
		for i = 1, math.max(0, math.min(pat.count or 3, (pat.max or 6) - alive)) do
			local a = i / 3 * math.pi * 2
			local at = f.root.Position + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10)
			Push:FireAllClients("skillfx", { kind = "mark", at = at, radius = 4, time = warn, color = BOSS_RED })
			later(warn, function()
				local m = Npc.spawn(pat.enemy, false, at, "summon")
				if m then
					(m :: any).summoner = e
					m.target = tgt
				end
			end)
		end
	end
	local cd = (pat.cd or 7) / sp
	e.nextPattern = os.clock() + warn + cd
	e.nextAttack = os.clock() + warn + 0.8
	e.attackingUntil = os.clock() + warn + 0.5
	local _ = act
end

-- 보스 단계: 체력 2/3, 1/3에서 다음 단계로 (빨라지고 패턴이 늘어난다)
local function bossPhase(e: Enemy): number
	local f = e.f
	local r = f.hp / math.max(1, f.maxHp)
	local ph = r > 0.66 and 1 or (r > 0.33 and 2 or 3)
	local old = (e :: any).phase or 1
	if ph > old then
		(e :: any).phase = ph
		f.model:SetAttribute("BossPhase", ph)
		f.walk = e.def.speed * Config.BOSS_SPEED * (1 + Config.BOSS_PHASE_SPEED * (ph - 1))
		Push:FireAllClients("bossPhase", f.model, e.def.name, ph)
		-- 단계가 바뀌면 곧바로 큰 패턴
		e.nextPattern = os.clock() + 0.6
	end
	return ph
end

local function think(e: Enemy, t: number)
	local f = e.f
	if f.dead or not f.root.Parent then
		return
	end
	local pos = f.root.Position
	-- 수련 목인: 맞은 피해만 센다. 3초 동안 안 맞으면 다시 가득
	if (e.def :: any).dummy then
		local ea = e :: any
		ea.hits = ea.hits or {}
		local lost = (ea.lastHp or f.maxHp) - f.hp
		if lost > 0 then
			table.insert(ea.hits, { t = t, d = lost })
			ea.best = math.max(ea.best or 0, lost)
			ea.lastHitAt = t
		end
		while ea.hits[1] and t - ea.hits[1].t > 5 do
			table.remove(ea.hits, 1)
		end
		local sum = 0
		for _, h in ipairs(ea.hits) do
			sum += h.d
		end
		local span = #ea.hits > 0 and math.max(1, t - ea.hits[1].t) or 1
		f.model:SetAttribute("Dps", math.floor(sum / span + 0.5))
		f.model:SetAttribute("Best", math.floor((ea.best or 0) + 0.5))
		if t - (ea.lastHitAt or 0) > 3 and f.hp < f.maxHp then
			f.hp = f.maxHp
			ea.best = 0
			Combat.sync(f)
		end
		ea.lastHp = f.hp
		-- 밀려나도 1초 뒤 제자리로
		ea.spot = ea.spot or pos
		if flatDist(pos, ea.spot) > 4 and t - (ea.lastHitAt or 0) > 1 then
			f.model:PivotTo(CFrame.new(ea.spot) * f.root.CFrame.Rotation)
		end
		f.hum:MoveTo(f.root.Position)
		return
	end
	-- 버티기에 들어가면 곧바로 되받아친다
	if (f :: any).retaliate then
		(f :: any).retaliate = nil
		e.nextAttack = math.min(e.nextAttack, t)
	end
	-- 2.1판: 천상의 섬에서 떨어져 땅까지 내려온 적 (또는 그 반대)은 곧바로 제자리로 돌아간다
	if math.abs(pos.Y - e.home.Y) > 600 then
		e.target = nil
		f.root.AssemblyLinearVelocity = Vector3.zero
		f.model:PivotTo(CFrame.new(e.home + Vector3.new(0, 3, 0)) * f.root.CFrame.Rotation)
		return
	end
	-- 근처에 사람이 없으면 쉰다
	local anyone = false
	for _, player in ipairs(Players:GetPlayers()) do
		local pf = Combat.fighterOfPlayer(player)
		if pf and flatDist(pf.root.Position, pos) < (e.kind == "boss" and Config.BOSS_CHASE + 30 or Config.ENEMY_ACTIVE_RANGE) then
			anyone = true
			break
		end
	end
	if not anyone then
		e.target = nil
		return
	end
	-- 너무 멀리 끌려 나오면 집으로 (보스는 훨씬 멀리까지 쫓아온다)
	if flatDist(pos, e.home) > (e.kind == "boss" and Config.BOSS_LEASH or 150) then
		e.target = nil
	end
	if Combat.stunned(f) then
		f.hum:MoveTo(pos)
		return
	end
	if f.guarding and t > e.guardUntil then
		f.guarding = false
		f.model:SetAttribute("Guard", false)
	end
	-- 보스 단계 (세 단계)
	local phase = 1
	if e.kind == "boss" then
		phase = bossPhase(e)
		e.phase2 = phase >= 2
	end
	if Combat.busy(f) then
		if e.target and not (f.act and f.act.move.lunge) then
			faceTo(e, e.target.root.Position)
		end
		return
	end
	-- 상대 고르기
	local tgt = e.target
	-- 사부의 분신은 시험을 청한 사람하고만 겨룬다 (사부의 자리 안에서도)
	local owner = (f :: any).trialOwner
	if owner then
		tgt = Combat.fighterOfPlayer(owner)
	end
	if tgt and (tgt.dead or not tgt.root.Parent or (inSafe(tgt.root.Position) and not e.def.duel) or flatDist(tgt.root.Position, pos) > (e.kind == "boss" and math.max(e.def.aggro * 1.6, Config.BOSS_CHASE) or e.def.aggro * 1.6)) then
		tgt = nil
	end
	if not tgt and not owner then
		tgt = nearestPlayer(e, e.def.aggro)
	end
	-- 처음 상대를 잡으면 둘레의 동료도 함께 덤빈다
	if tgt and not e.target then
		for _, o in ipairs(Npc.list) do
			if o ~= e and not o.target and not o.f.dead and flatDist(o.f.root.Position, pos) < 45 then
				o.target = tgt
			end
		end
	end
	e.target = tgt
	if not tgt then
		if flatDist(pos, e.home) > 10 then
			f.hum:MoveTo(e.home)
		end
		return
	end
	-- 보스: 싸우는 사람 화면에 체력 막대. 멀어지거나 쓰러진 사람의 막대는 걷는다 (다시 맞붙으면 다시 뜬다)
	if e.kind == "boss" then
		for p in pairs(e.engaged) do
			local pf = Combat.fighterOfPlayer(p)
			if not pf or pf.dead or flatDist(pf.root.Position, pos) > 170 then
				e.engaged[p] = nil
				Push:FireClient(p, "boss", nil)
			end
		end
	end
	if e.kind == "boss" and tgt.player and not e.engaged[tgt.player] then
		e.engaged[tgt.player] = true
		Push:FireClient(tgt.player, "boss", f.model)
		-- 3.25.1판: 센 상대를 만나면 힘을 끌어올리던 규칙은 없앴다 (보스는 제 세기 그대로)
	end
	local d = flatDist(tgt.root.Position, pos)
	-- 보스 패턴 (단계마다 쓸 수 있는 것이 늘어난다)
	if e.kind == "boss" and e.def.patterns then
		local ea = e :: any
		if not ea.nextPattern then
			ea.nextPattern = t + 3
		end
		if t >= ea.nextPattern and d < 50 then
			local pool = {}
			for _, pat in ipairs(e.def.patterns) do
				if (pat.phase or 1) <= phase then
					table.insert(pool, pat)
				end
			end
			if #pool > 0 then
				runPattern(e, tgt, pool[math.random(1, #pool)], phase)
				return
			end
		end
	end
	-- 상대가 막 치기 시작하면 가끔 막는다 (보스는 더 자주)
	local tact = tgt.act
	if tact and t - tact.start < 0.18 and d < 11 and not f.guarding and not (tact :: any).perfect then
		-- 마구 누르는 연타는 읽혀서 막히고 흘려진다. 박자를 맞춘 일격(連)은 읽지 못한다
		local sloppy = (tgt :: any).sloppy or 0
		-- 초반 적 (단계 4 이하, 정예 아님)은 덜 막는다
		local early = e.kind ~= "boss" and not e.def.elite and not e.def.duel and e.level <= 4
		-- 3.82판: 너무 자주 막아 잘 안 쓰러졌다. 보스 0.4 → 0.25, 보통 0.22 → 0.1, 초반 0.1 → 0.05, 마구 누를 때 더하는 몫도 절반
		local chance = (e.kind == "boss" and 0.25 or (early and 0.05 or 0.1)) + math.min(early and 0.1 or 0.25, sloppy * (early and 0.03 or 0.05))
		if math.random() < chance then
			f.guarding = true
			f.guardStart = t
			e.guardUntil = t + 0.55
			f.model:SetAttribute("Guard", true)
			faceTo(e, tgt.root.Position)
			f.hum:MoveTo(pos)
			return
		end
	end
	if f.guarding then
		faceTo(e, tgt.root.Position)
		return
	end
	-- 공격 사이엔 자주 막기 자세를 잡는다: 마구 치면 막히고 막 잡은 막기엔 흘려진다
	-- (상대가 칠 때를 기다려 흘리고 파고들거나, 균형을 깨거나, 뒤를 잡아야 한다)
	local earlyIdle = e.kind ~= "boss" and not e.def.elite and not e.def.duel and e.level <= 4
	-- 3.82판: 공격 사이 막기 자세도 덜 (보스 0.22 → 0.12, 정예 0.18 → 0.09, 보통 0.12 → 0.06), 짧게
	if d < 8 and t < e.nextAttack and math.random() < (e.kind == "boss" and 0.12 or (e.def.elite and 0.09 or (earlyIdle and 0.03 or 0.06))) then
		f.guarding = true
		f.guardStart = t
		e.guardUntil = t + 0.45 + math.random() * 0.45
		f.model:SetAttribute("Guard", true)
		faceTo(e, tgt.root.Position)
		f.hum:MoveTo(pos)
		return
	end
	-- 한 사람을 한꺼번에 치는 적은 둘까지: 나머지는 둘레를 돌며 차례를 기다린다 (보스와 분신은 예외)
	local waiting = false
	if e.kind ~= "boss" and not e.def.duel then
		local busy = 0
		for _, o in ipairs(Npc.list) do
			if o ~= e and o.target == tgt and not o.f.dead and (o.attackingUntil > t or o.kind == "boss") and flatDist(o.f.root.Position, tgt.root.Position) < 20 then
				busy += 1
			end
		end
		-- 3.83판: 처음 삶의 일류까지는 졸병이 한 번에 하나씩
		local tq = tgt :: any
		local cap = (tgt.player and (tq.rebirth or 0) == 0 and (tq.realmIdx or 99) <= Config.EARLY_SHIELD.soloUpto) and 1 or Config.MAX_ATTACKERS
		waiting = busy >= cap
	end
	if waiting and t >= e.nextAttack then
		e.nextAttack = t + 0.3 + math.random() * 0.5
	end
	-- 칠 수 있으면 친다
	if t >= e.nextAttack then
		local weak = e.kind ~= "boss" and not e.def.elite and not e.def.duel and e.level <= Config.NO_RED_LEVEL
		local moves = {}
		for _, m in ipairs(e.def.moves) do
			-- 약한 적은 붉은 공격(막을 수 없는 공격)을 쓰지 않는다
			if d <= m.range * (e.def.reach or 1) + 1 and not (weak and m.unblockable) then
				table.insert(moves, m)
			end
		end
		if e.phase2 and e.def.phase2 and e.def.phase2.extra and d <= e.def.phase2.extra.range + 1 then
			table.insert(moves, e.def.phase2.extra)
		end
		if #moves > 0 then
			attack(e, moves[math.random(1, #moves)])
			return
		end
	end
	-- 거리 맞추기: 멀면 다가가고 가까우면 옆으로 돈다
	local keep = (e.def.keep or 5) + (waiting and 5 or 0)
	local to = tgt.root.Position - pos
	local flatTo = Vector3.new(to.X, 0, to.Z)
	local dir = flatTo.Magnitude > 0.1 and flatTo.Unit or Vector3.new(0, 0, 1)
	-- 동료끼리 겹치지 않게 서로 밀어낸다 (한 덩어리로 뭉치지 않고 둘레로 퍼진다)
	local apart = Vector3.zero
	for _, o in ipairs(Npc.list) do
		if o ~= e and not o.f.dead and o.f.root.Parent then
			local off = pos - o.f.root.Position
			local od = Vector3.new(off.X, 0, off.Z).Magnitude
			if od < 6 and od > 0.05 then
				apart += Vector3.new(off.X, 0, off.Z).Unit * (6 - od)
			end
		end
	end
	if d > keep + 2 then
		f.hum:MoveTo(tgt.root.Position - dir * keep + apart)
	elseif d < keep - 2 then
		f.hum:MoveTo(pos - dir * 4 + apart)
	else
		if math.random() < 0.05 then
			e.strafe = -e.strafe
		end
		local side = Vector3.new(-dir.Z, 0, dir.X) * e.strafe
		f.hum:MoveTo(pos + side * 5 + apart)
		faceTo(e, tgt.root.Position)
	end
end

function Npc.start()
	-- 3.31.4판: 한가해진 적이 한 곳에 몰려 있으면 흩어 놓는다 (무슨 까닭이든 뭉친 채로 두지 않는다).
	-- 2초마다 6칸 칸에 둘 이상 겹친 적을 골라, 가장 가까운 동료의 반대쪽으로 열 칸쯤 옮긴 자리를 새 집으로 삼는다 (진영에서 45칸 안에서만)
	task.spawn(function()
		while true do
			task.wait(2)
			local cells: { [string]: { any } } = {}
			for _, e in ipairs(Npc.list) do
				if e.kind == "enemy" and not e.target and not e.f.dead and not (e.def :: any).dummy and e.f.root.Parent then
					local p = e.f.root.Position
					local key = string.format("%d,%d,%d", math.floor(p.X / 6), math.floor(p.Z / 6), math.floor(p.Y / 60))
					local c = cells[key]
					if not c then
						c = {}
						cells[key] = c
					end
					table.insert(c, e)
				end
			end
			for _, group in pairs(cells) do
				if #group >= 2 then
					for i = 2, #group do
						local e = group[i]
						local first = group[1]
						local p = e.f.root.Position
						local off = Vector3.new(p.X - first.f.root.Position.X, 0, p.Z - first.f.root.Position.Z)
						local dir = off.Magnitude > 0.5 and off.Unit or Vector3.new(math.cos(i * 2.4), 0, math.sin(i * 2.4))
						local nh = Vector3.new(p.X, e.home.Y, p.Z) + dir * 10
						local camp = (e :: any).camp or e.home
						if Vector3.new(nh.X - camp.X, 0, nh.Z - camp.Z).Magnitude <= 45 then
							e.home = nh
							e.f.hum:MoveTo(nh)
						end
					end
				end
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local t = os.clock()
			for _, e in ipairs(Npc.list) do
				local ok, err = pcall(think, e, t)
				if not ok then
					warn("[권왕] 적 생각 오류:", err)
				end
			end
		end
	end)
end

return Npc
