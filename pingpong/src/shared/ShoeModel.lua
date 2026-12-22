-- 탁구화 모양: 발에 신길 때와 상점 미리보기에서 같이 쓴다
-- 기준: 원점 = 발바닥 가운데, 앞코는 -Z (로블록스 앞), 위는 +Y
-- 둥근 조각 (타원체) 을 겹쳐 깎아 만든다:
--   바깥 밑창 (생고무, 앞코를 감싸 올라감) · 중창 (흰 쿠션 + 색 줄) · 앞코 · 발등 · 뒤축 · 발목 테두리
--   혀 · 끈 구멍 줄 · 끈 5줄 · 옆 덧댐 · 앞코 숨구멍 · 뒤꿈치 보강 · 당김 고리
--   높은 등급: 빛 줄 · 반짝이 · 로켓 분사구 · 작은 날개
local Config = require(script.Parent:WaitForChild("Config"))

local ShoeModel = {}

local WHITE = Color3.new(1, 1, 1)
local LINING = Color3.fromRGB(28, 30, 36)

-- fx = 발 너비, fz = 발 길이 (스터드). anchored = 미리보기
function ShoeModel.build(shoeId: string?, fx: number, fz: number, anchored: boolean?): Model
	local sh = Config.shoe(shoeId)
	local m = Instance.new("Model")
	m.Name = "Shoe"
	local W = fx * 1.1
	local L = fz * 1.32
	local zc = -fz * 0.06 -- 발끝 쪽으로 조금 길게
	local SOLE = math.max(0.05, fz * 0.065) -- 바깥 밑창 두께
	local MID = math.max(0.06, fz * 0.085) -- 중창 두께
	local ys = SOLE + MID -- 중창 윗면
	local H = math.max(0.28, fz * 0.4) -- 뒤축 높이
	local parts: { BasePart } = {}
	local function add(class: string, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = Instance.new(class) :: BasePart
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Anchored = true
		p.Parent = m
		table.insert(parts, p)
		return p
	end
	-- 타원체 (크기 그대로 둥글게)
	local function ell(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = add("Part", name, size, cf, color, mat)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local function cyl(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = add("Part", name, size, cf, color, mat)
		;(p :: Part).Shape = Enum.PartType.Cylinder
		p.Size = size
		return p
	end
	-- 타원체 (가운데 c, 반지름 r) 옆 겉면 x (높이 y, 앞뒤 z 에서)
	local function sideX(c: Vector3, r: Vector3, y: number, z: number): number
		local k = 1 - ((y - c.Y) / r.Y) ^ 2 - ((z - c.Z) / r.Z) ^ 2
		return r.X * math.sqrt(math.max(0, k))
	end
	-- 타원체 (가운데 c, 반지름 r) 위쪽 겉면 높이
	local function surfY(c: Vector3, r: Vector3, x: number, z: number): number
		local k = 1 - (x / r.X) ^ 2 - ((z - c.Z) / r.Z) ^ 2
		return c.Y + r.Y * math.sqrt(math.max(0, k))
	end

	local soleCol = sh.sole
	local midCol = sh.mid or sh.sole:Lerp(WHITE, 0.75)
	local up = sh.upper
	local acc = sh.accent

	-- ── 바깥 밑창: 앞 · 가운데 · 뒤꿈치 세 덩이 (둥근 테두리) ──
	local sole = ell("Sole", Vector3.new(W, SOLE * 2, L * 0.62), CFrame.new(0, SOLE, zc - L * 0.19), soleCol, Enum.Material.SmoothPlastic)
	add("Part", "SoleMid", Vector3.new(W * 0.74, SOLE, L * 0.46), CFrame.new(0, SOLE / 2, zc + L * 0.02), soleCol)
	ell("SoleHeel", Vector3.new(W * 0.88, SOLE * 2, L * 0.46), CFrame.new(0, SOLE, zc + L * 0.26), soleCol)
	-- 바닥 미끄럼 방지 홈 (옆에서 살짝 보이는 진한 줄)
	ell("Tread", Vector3.new(W * 1.005, SOLE * 0.5, L * 0.55), CFrame.new(0, SOLE * 0.45, zc - L * 0.18), soleCol:Lerp(Color3.new(0, 0, 0), 0.35))

	if sh.style == "slipper" then
		-- 슬리퍼: 발판 + 발등 띠
		ell("Footbed", Vector3.new(W * 0.96, MID * 2, L * 0.92), CFrame.new(0, SOLE + MID * 0.4, zc), midCol)
		-- 발등을 덮는 둥근 띠 (앞뒤 테두리 줄)
		ell("Strap", Vector3.new(W * 1.0, H * 1.5, L * 0.32), CFrame.new(0, ys - H * 0.35, zc - L * 0.1), up)
		ell("StrapStripe", Vector3.new(W * 1.015, H * 1.53, L * 0.08), CFrame.new(0, ys - H * 0.35, zc - L * 0.1), acc)
		ell("StrapTag", Vector3.new(W * 0.3, 0.03, L * 0.1), CFrame.new(0, ys + H * 0.4, zc - L * 0.1), acc, Enum.Material.Foil)
	else
		-- 생고무가 앞코를 감싸 올라간다 (탁구화의 특징)
		ell("ToeWrap", Vector3.new(W * 0.84, H * 0.6, L * 0.2), CFrame.new(0, SOLE + H * 0.16, zc - L * 0.42), soleCol)

		-- ── 중창: 흰 쿠션 (뒤꿈치가 조금 두껍다) + 색 줄 ──
		ell("Mid", Vector3.new(W * 0.98, MID * 2, L * 0.6), CFrame.new(0, SOLE + MID * 0.5, zc - L * 0.17), midCol)
		add("Part", "MidCenter", Vector3.new(W * 0.8, MID, L * 0.44), CFrame.new(0, SOLE + MID * 0.5, zc + L * 0.03), midCol)
		ell("MidHeel", Vector3.new(W * 0.9, MID * 2.6, L * 0.46), CFrame.new(0, SOLE + MID * 0.55, zc + L * 0.25), midCol)
		ell("MidLine", Vector3.new(W * 0.995, MID * 0.32, L * 0.93), CFrame.new(0, SOLE + MID * 0.25, zc + L * 0.02), acc)

		-- ── 갑피 (윗부분) ──
		-- 발등 (앞쪽 큰 덩이)
		local vC, vR = Vector3.new(0, ys + 0.02, zc - L * 0.12), Vector3.new(W * 0.46, H * 0.62, L * 0.36)
		ell("Vamp", vR * 2, CFrame.new(vC), up)
		-- 앞코 (낮고 둥글게)
		ell("ToeBox", Vector3.new(W * 0.86, H * 0.78, L * 0.36), CFrame.new(0, ys + H * 0.04, zc - L * 0.31), up)
		ell("ToeCap", Vector3.new(W * 0.8, H * 0.5, L * 0.22), CFrame.new(0, ys + H * 0.02, zc - L * 0.4), up:Lerp(acc, 0.35))
		-- 뒤축 (높은 덩이)
		local qC, qR = Vector3.new(0, ys + H * 0.12, zc + L * 0.19), Vector3.new(W * 0.45, H * 0.88, L * 0.28)
		ell("Quarter", qR * 2, CFrame.new(qC), up)

		-- 앞코 숨구멍 (작은 점 2줄)
		for row = 0, 1 do
			for i = -2, 2 do
				local x = i * W * 0.1
				local z = zc - L * (0.27 - row * 0.06)
				local y = surfY(vC, vR, x, z)
				if y > ys + 0.03 then
					ell("Vent", Vector3.new(0.045, 0.02, 0.045), CFrame.new(x, y + 0.005, z), LINING)
				end
			end
		end

		-- 옆 덧댐 (양쪽, 뒤로 갈수록 올라가는 렌즈 모양) + 얇은 두 번째 줄
		-- 겉면에 붙인다: 그 자리 옆 겉면 x 를 재서 살짝 바깥에
		local function onSide(y: number, z: number): number
			return math.max(sideX(vC, vR, y, z), sideX(qC, qR, y, z)) + 0.008
		end
		for sx = -1, 1, 2 do
			-- 덧댐: 두꺼운 타원체를 겉면에 반쯤 묻어 겉으로 나온 부분만 보이게 (뒤로 갈수록 올라감)
			local oy, oz = ys + H * 0.3, zc + L * 0.0
			ell("Overlay", Vector3.new(0.11, H * 0.36, L * 0.46), CFrame.new(sx * (onSide(oy, oz) - 0.045), oy, oz) * CFrame.Angles(math.rad(-13), 0, 0), acc)
			local o2y, o2z = ys + H * 0.08, zc - L * 0.04
			ell("Overlay2", Vector3.new(0.09, H * 0.12, L * 0.6), CFrame.new(sx * (onSide(o2y, o2z) - 0.035), o2y, o2z), acc:Lerp(WHITE, 0.45))
			-- 작은 동그란 마크 (뒤축 옆)
			local by, bz = ys + H * 0.42, zc + L * 0.24
			cyl("Badge", Vector3.new(0.025, H * 0.2, H * 0.2), CFrame.new(sx * onSide(by, bz), by, bz), acc:Lerp(WHITE, 0.25), Enum.Material.Foil)
		end

		-- 끈 구멍 줄 (양쪽) + 끈 5줄: 발등 겉면을 따라 올라간다
		local z0, z1 = zc - L * 0.25, zc + L * 0.02
		for sx = -1, 1, 2 do
			for k = 0, 4 do
				local z = z0 + (z1 - z0) * k / 4
				local x = sx * W * 0.17
				local y = math.max(surfY(vC, vR, x, z), surfY(qC, qR, x, z))
				ell("Eyelet", Vector3.new(0.06, 0.03, 0.06), CFrame.new(x, y + 0.012, z), acc:Lerp(Color3.new(0, 0, 0), 0.2))
			end
		end
		-- 혀 (끈 아래 가운데, 위로 솟음)
		local tz = zc - L * 0.06
		local ty = surfY(vC, vR, 0, tz)
		ell("Tongue", Vector3.new(W * 0.36, H * 0.3, L * 0.42), CFrame.new(0, ty - H * 0.04, tz) * CFrame.Angles(math.rad(-14), 0, 0), up:Lerp(WHITE, 0.25))
		ell("TongueTop", Vector3.new(W * 0.3, H * 0.2, L * 0.12), CFrame.new(0, ty + H * 0.16, zc + L * 0.06) * CFrame.Angles(math.rad(-30), 0, 0), up:Lerp(WHITE, 0.25))
		ell("TongueTag", Vector3.new(W * 0.16, 0.03, L * 0.07), CFrame.new(0, ty + H * 0.1, zc + L * 0.03) * CFrame.Angles(math.rad(-24), 0, 0), acc, Enum.Material.Foil)
		for k = 0, 4 do
			local z = z0 + (z1 - z0) * k / 4
			local y = math.max(surfY(vC, vR, W * 0.17, z), surfY(qC, qR, W * 0.17, z)) + 0.03
			cyl("Lace", Vector3.new(W * 0.4, 0.035, 0.035), CFrame.new(0, y, z), sh.lace or WHITE)
		end

		-- 발목 테두리: 푹신한 링 + 안쪽 (어두운 안감 = 신는 구멍)
		local cy = sh.style == "high" and ys + H * 1.55 or ys + H * 0.96
		if sh.style == "high" then
			-- 발목까지 올라오는 목
			ell("Ankle", Vector3.new(W * 0.8, H * 1.45, L * 0.34), CFrame.new(0, ys + H * 0.9, zc + L * 0.21), up)
			for sx = -1, 1, 2 do
				ell("AnklePatch", Vector3.new(0.03, H * 0.36, L * 0.18), CFrame.new(sx * (W * 0.41), ys + H * 1.0, zc + L * 0.21), acc)
			end
		end
		-- 발목 테두리는 앞이 조금 낮게 기운다
		ell("CollarPad", Vector3.new(W * 0.74, H * 0.24, L * 0.34), CFrame.new(0, cy - H * 0.06, zc + L * 0.2) * CFrame.Angles(math.rad(10), 0, 0), acc:Lerp(up, 0.45))
		ell("Opening", Vector3.new(W * 0.52, H * 0.1, L * 0.24), CFrame.new(0, cy + H * 0.01, zc + L * 0.19) * CFrame.Angles(math.rad(10), 0, 0), LINING)

		-- 뒤꿈치 보강 컵 + 당김 고리
		ell("HeelCounter", Vector3.new(W * 0.93, H * 1.0, L * 0.22), CFrame.new(0, ys + H * 0.18, zc + L * 0.39), acc)
		add("Part", "HeelTab", Vector3.new(W * 0.16, H * 0.32, 0.045), CFrame.new(0, cy + H * 0.06, zc + L * 0.34) * CFrame.Angles(math.rad(14), 0, 0), acc)
	end

	-- 빛나는 신발: 중창 둘레 빛 줄 + 작은 불빛 + 반짝이
	if sh.glow then
		ell("GlowLine", Vector3.new(W * 1.0, MID * 0.22, L * 0.94), CFrame.new(0, SOLE + MID * 0.25, zc + L * 0.02), sh.glow, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = sh.glow
		light.Range = 4
		light.Brightness = 0.8
		light.Parent = sole
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Sparkle"
		pe.Color = ColorSequence.new(sh.glow)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.2, 1)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 4
		pe.Speed = NumberRange.new(0.4, 1)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = sole
	end
	-- 로켓: 뒤꿈치 분사구 + 불꽃 (대시 때 크게)
	if sh.flame then
		local noz = cyl("Nozzle", Vector3.new(L * 0.12, H * 0.34, H * 0.34), CFrame.new(0, ys + H * 0.15, zc + L * 0.52) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(70, 72, 80), Enum.Material.Metal)
		cyl("NozzleRim", Vector3.new(0.03, H * 0.38, H * 0.38), CFrame.new(0, ys + H * 0.15, zc + L * 0.58) * CFrame.Angles(0, math.rad(90), 0), sh.glow or acc, Enum.Material.Neon)
		local att = Instance.new("Attachment")
		att.Name = "FlameAt"
		att.Position = Vector3.new(-L * 0.07, 0, 0) -- 원기둥 축 끝 (뒤쪽)
		att.Parent = noz
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Flame"
		fire.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 80, 20))
		fire.LightEmission = 1
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
		fire.Transparency = NumberSequence.new(0.1, 1)
		fire.Lifetime = NumberRange.new(0.12, 0.25)
		fire.Rate = 18
		fire.Speed = NumberRange.new(2, 4)
		fire.EmissionDirection = Enum.NormalId.Left
		fire.SpreadAngle = Vector2.new(12, 12)
		fire.Parent = att
	end
	-- 날개: 발목 양옆에 깃털 세 장씩 (뒤로 펼침)
	if sh.wings then
		local wy = sh.style == "high" and ys + H * 1.3 or ys + H * 0.75
		for sx = -1, 1, 2 do
			for i = 1, 3 do
				local len = H * (1.25 - i * 0.22)
				local cf = CFrame.new(sx * (W * 0.47), wy, zc + L * 0.22)
					* CFrame.Angles(0, sx * math.rad(-25), 0)
					* CFrame.Angles(math.rad(-35 - i * 22), 0, 0)
					* CFrame.new(0, len / 2, 0)
				ell("Feather", Vector3.new(0.04, len, H * 0.3), cf, WHITE:Lerp(sh.accent, 0.18 * (i - 1)))
			end
			ell("WingRoot", Vector3.new(0.12, 0.12, 0.12), CFrame.new(sx * (W * 0.47), wy, zc + L * 0.22), sh.glow or acc, Enum.Material.Neon)
		end
	end

	m.PrimaryPart = sole
	sole.PivotOffset = sole.CFrame:Inverse() -- 모델 기준점 = 발바닥 가운데 (원점)
	if not anchored then
		for _, p in ipairs(parts) do
			p.Anchored = false
			if p ~= sole then
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = sole
				wc.Part1 = p
				wc.Parent = p
			end
		end
	end
	return m
end

-- 신발 한 짝을 발에 신긴다 (기준 = 발바닥 가운데)
function ShoeModel.wear(shoeId: string?, foot: BasePart, isR6: boolean): Model
	local fx, fz = foot.Size.X, foot.Size.Z
	local m = ShoeModel.build(shoeId, fx, isR6 and fz * 0.95 or fz, false)
	m:PivotTo(foot.CFrame * CFrame.new(0, -foot.Size.Y / 2 - 0.02, 0))
	local w = Instance.new("WeldConstraint")
	w.Part0 = foot
	w.Part1 = m.PrimaryPart
	w.Parent = m.PrimaryPart
	return m
end

return ShoeModel
