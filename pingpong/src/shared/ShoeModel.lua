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
	-- 타원체 (가운데 c, 반지름 r) 위쪽 겉면 높이
	local function surfY(c: Vector3, r: Vector3, x: number, z: number): number
		local k = 1 - (x / r.X) ^ 2 - ((z - c.Z) / r.Z) ^ 2
		return c.Y + r.Y * math.sqrt(math.max(0, k))
	end

	local soleCol = sh.sole
	local midCol = sh.mid or sh.sole:Lerp(WHITE, 0.75)
	local up = sh.upper
	local acc = sh.accent

	-- 납작한 판 (위에서 보면 앞뒤가 둥근 길쭉한 모양): 가운데 네모 + 앞뒤 세운 원기둥
	local function stad(name: string, w: number, l: number, h: number, y: number, z: number, color: Color3, mat: Enum.Material?): BasePart
		local core = add("Part", name, Vector3.new(w, h, math.max(0.01, l - w)), CFrame.new(0, y, z), color, mat)
		for sz = -1, 1, 2 do
			cyl(name .. "End", Vector3.new(h, w, w), CFrame.new(0, y, z + sz * (l - w) / 2) * CFrame.Angles(0, 0, math.rad(90)), color, mat)
		end
		return core
	end

	-- ── 밑창: 바닥이 납작하고 옆이 곧다 ──
	local sole = stad("Sole", W, L, SOLE, SOLE / 2, zc, soleCol)
	stad("Tread", W * 1.006, L * 1.004, SOLE * 0.28, SOLE * 0.32, zc, soleCol:Lerp(Color3.new(0, 0, 0), 0.35))

	if sh.style == "slipper" then
		-- 슬리퍼: 발판 + 발등 띠
		stad("Footbed", W * 0.96, L * 0.97, MID * 0.8, SOLE + MID * 0.4, zc, midCol)
		ell("Strap", Vector3.new(W * 1.0, H * 1.5, L * 0.32), CFrame.new(0, ys - H * 0.35, zc - L * 0.1), up)
		ell("StrapStripe", Vector3.new(W * 1.015, H * 1.53, L * 0.08), CFrame.new(0, ys - H * 0.35, zc - L * 0.1), acc)
	else
		-- ── 중창: 흰 쿠션 + 가는 색 줄 ──
		stad("Mid", W * 0.97, L * 0.985, MID, SOLE + MID / 2, zc, midCol)
		stad("MidLine", W * 0.976, L * 0.99, MID * 0.16, SOLE + MID * 0.3, zc, acc)

		-- ── 갑피: 아래는 곧은 옆벽, 위는 둥근 지붕 (앞코는 낮고 발목 쪽이 높다) ──
		local UW, UL = W * 0.9, L * 0.9
		local uz = zc + L * 0.01
		local hw = H * 0.42
		stad("Wall", UW, UL, hw, ys + hw / 2, uz, up)
		local toeC, toeR = Vector3.new(0, ys + H * 0.16, zc - L * 0.24), Vector3.new(UW / 2, H * 0.3, L * 0.21)
		ell("ToeBox", toeR * 2, CFrame.new(toeC), up)
		local vC, vR = Vector3.new(0, ys + H * 0.28, zc - L * 0.02), Vector3.new(UW / 2, H * 0.5, L * 0.28)
		ell("Vamp", vR * 2, CFrame.new(vC), up)
		local qC, qR = Vector3.new(0, ys + H * 0.3, zc + L * 0.2), Vector3.new(UW / 2, H * 0.64, L * 0.25)
		ell("Quarter", qR * 2, CFrame.new(qC), up)
		-- 앞코 덧댐 (진한 띠) · 뒤꿈치 컵
		ell("ToeCap", Vector3.new(UW * 1.02, H * 0.36, L * 0.2), CFrame.new(0, ys + H * 0.08, zc - L * 0.33), up:Lerp(acc, 0.5))
		cyl("HeelCounter", Vector3.new(hw * 1.15, UW * 1.03, UW * 1.03), CFrame.new(0, ys + hw * 0.55, uz + (UL - UW) / 2) * CFrame.Angles(0, 0, math.rad(90)), acc)
		-- 옆 줄무늬 두 개 (뒤로 갈수록 올라간다)
		for sx = -1, 1, 2 do
			for i, yy in ipairs({ 0.2, 0.31 }) do
				add("Part", "Stripe", Vector3.new(0.014, H * (i == 1 and 0.08 or 0.045), L * 0.4), CFrame.new(sx * (UW / 2 + 0.005), ys + H * yy, zc - L * 0.02) * CFrame.Angles(math.rad(-16), 0, 0), i == 1 and acc or acc:Lerp(WHITE, 0.45))
			end
		end
		-- 혀 · 끈 구멍 · 끈 4줄 (발등 겉면을 따라)
		local function topY(z: number, x: number): number
			return math.max(surfY(vC, vR, x, z), surfY(toeC, toeR, x, z), surfY(qC, qR, x, z))
		end
		local z0, z1 = zc - L * 0.2, zc + L * 0.06
		ell("Tongue", Vector3.new(UW * 0.42, H * 0.16, L * 0.36), CFrame.new(0, topY(zc - L * 0.05, 0) + 0.01, zc - L * 0.05) * CFrame.Angles(math.rad(-12), 0, 0), up:Lerp(WHITE, 0.2))
		for k = 0, 3 do
			local z = z0 + (z1 - z0) * k / 3
			for sx = -1, 1, 2 do
				local x = sx * UW * 0.2
				cyl("Eyelet", Vector3.new(0.02, 0.05, 0.05), CFrame.new(x, topY(z, x) + 0.008, z) * CFrame.Angles(0, 0, math.rad(90)), LINING)
			end
			add("Part", "Lace", Vector3.new(UW * 0.42, 0.025, 0.045), CFrame.new(0, topY(z, UW * 0.2) + 0.03, z), sh.lace or WHITE)
		end
		-- 발목: 높은 신발은 목이 올라온다. 신는 구멍 (어두운 안감) + 푹신한 테두리 + 당김 고리
		-- 신는 구멍은 그 높이의 갑피 단면에 꼭 맞게 (모자 챙처럼 튀어나오지 않게)
		local cC, cR = qC, qR
		if sh.style == "high" then
			cC, cR = Vector3.new(0, ys + H * 0.85, zc + L * 0.21), Vector3.new(UW * 0.43, H * 0.65, L * 0.16)
			ell("Ankle", cR * 2, CFrame.new(cC), up)
			for sx = -1, 1, 2 do
				cyl("AnklePatch", Vector3.new(0.02, H * 0.28, H * 0.28), CFrame.new(sx * (UW * 0.4), ys + H * 0.95, zc + L * 0.21), acc)
			end
		end
		local cy = cC.Y + cR.Y * 0.84
		local k = math.sqrt(1 - 0.84 ^ 2)
		ell("CollarPad", Vector3.new(cR.X * 2 * k * 1.06, H * 0.12, cR.Z * 2 * k * 1.06), CFrame.new(0, cy, cC.Z), acc:Lerp(up, 0.5))
		ell("Opening", Vector3.new(cR.X * 2 * k * 0.8, H * 0.05, cR.Z * 2 * k * 0.8), CFrame.new(0, cy + H * 0.045, cC.Z), LINING)
		add("Part", "HeelTab", Vector3.new(UW * 0.14, H * 0.22, 0.035), CFrame.new(0, cy + H * 0.02, cC.Z + cR.Z * k * 1.02) * CFrame.Angles(math.rad(12), 0, 0), acc)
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
