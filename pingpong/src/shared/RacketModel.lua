-- 라켓 모양: 손에 붙일 때와 상점 미리보기에서 같이 쓴다
-- 기준: 손잡이 가운데가 원점, 손잡이는 +Y 로, 앞면 러버는 +Z 를 본다
-- 날 (나무 · 겹판 · 테두리) + 앞뒤 러버 (스펀지 · 고무 · 돌기 · 로고) + 손잡이 (겹판 줄 · 금속 로고판 · 끝 마감)
local Config = require(script.Parent:WaitForChild("Config"))

local RacketModel = {}

RacketModel.SCALE = 1.3 -- 경기 화면에서 잘 보이게 실제 비율보다 크게
RacketModel.HEAD_W = 1.2
RacketModel.HEAD_H = 1.3
RacketModel.HANDLE_L = 0.95
RacketModel.HEAD_Y = RacketModel.HANDLE_L / 2 + 0.12 + RacketModel.HEAD_H / 2 * 0.93

local SPONGE = Color3.fromRGB(250, 205, 120)
local WHITE = Color3.new(1, 1, 1)
local INK_DARK = Color3.fromRGB(30, 30, 30)

-- lo: 기록 그대로 ({ racket, front, back, fc, bc }) 또는 Config.loadout 결과
function RacketModel.build(lo: any, anchored: boolean?): Model
	local L = (lo and lo.blade) and lo or Config.loadout(lo)
	local b = L.blade
	local m = Instance.new("Model")
	m.Name = "Racket"
	local hk = b.head or 1
	local W, H, HL = RacketModel.HEAD_W * hk, RacketModel.HEAD_H * hk, RacketModel.HANDLE_L
	local HY = HL / 2 + 0.12 + H / 2 * 0.93
	local glow = b.glow
	local metal = b.metal or WHITE

	local parts: { BasePart } = {}
	local function mk(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: string?): BasePart
		local q = Instance.new("Part")
		q.Name = name
		q.Anchored = anchored == true
		q.CanCollide = false
		q.CanQuery = false
		q.CanTouch = false
		q.Massless = true
		q.CastShadow = false
		q.TopSurface = Enum.SurfaceType.Smooth
		q.BottomSurface = Enum.SurfaceType.Smooth
		if shape == "pin" then
			q.Shape = Enum.PartType.Cylinder
		end
		q.Size = size
		q.CFrame = cf
		q.Color = color
		q.Material = mat
		if shape == "oval" then
			-- 크기에 꼭 맞는 타원체 (납작하게 하면 타원 판)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = q
		end
		q.Parent = m
		table.insert(parts, q)
		return q
	end
	local function text(p: BasePart, face: Enum.NormalId, s: string, color: Color3)
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 500
		sg.LightInfluence = 0.5
		sg.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Text = s
		t.TextColor3 = color
		t.Parent = sg
	end

	-- 손잡이 ---------------------------------------------------------
	local handle = mk("Handle", Vector3.new(0.28, HL, 0.2), CFrame.new(), b.handle, Enum.Material.Wood)
	-- 옆면: 날의 겹판이 손잡이까지 이어진 줄무늬 (5줄, 카본 날은 가운데 줄이 반짝)
	for sx = -1, 1, 2 do
		for i = -2, 2 do
			local col = i % 2 == 0 and b.ply or b.wood
			mk("HandlePly", Vector3.new(0.012, HL * 0.97, 0.026), CFrame.new(sx * 0.141, 0, i * 0.036), col, (b.carbon and i == 0) and Enum.Material.Foil or Enum.Material.Wood)
		end
	end
	-- 앞뒤: 무늬 띠 + 금속 로고판 (날 이름)
	for sz = -1, 1, 2 do
		local faceId = sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		mk("Inlay", Vector3.new(0.2, HL * 0.62, 0.01), CFrame.new(0, -HL * 0.06, sz * 0.101), b.accent, glow and Enum.Material.Neon or Enum.Material.SmoothPlastic)
		local plate = mk("Plate", Vector3.new(0.16, HL * 0.34, 0.012), CFrame.new(0, -HL * 0.02, sz * 0.106), metal, Enum.Material.Foil)
		plate.Reflectance = 0.25
		text(plate, faceId, b.logo or "", INK_DARK)
		mk("PlateRim", Vector3.new(0.18, 0.02, 0.014), CFrame.new(0, HL * 0.16, sz * 0.105), metal, Enum.Material.Foil)
		mk("PlateRim", Vector3.new(0.18, 0.02, 0.014), CFrame.new(0, -HL * 0.2, sz * 0.105), metal, Enum.Material.Foil)
	end
	if b.grip == "flare" then
		-- 끝으로 갈수록 넓어지는 손잡이
		mk("Flare1", Vector3.new(0.31, 0.1, 0.212), CFrame.new(0, -HL / 2 + 0.17, 0), b.handle, Enum.Material.Wood)
		mk("Flare2", Vector3.new(0.34, 0.1, 0.222), CFrame.new(0, -HL / 2 + 0.09, 0), b.handle, Enum.Material.Wood)
		mk("Cap", Vector3.new(0.37, 0.05, 0.232), CFrame.new(0, -HL / 2 + 0.02, 0), b.accent, Enum.Material.SmoothPlastic)
	elseif b.grip == "anatomic" then
		-- 손바닥에 맞게 가운데가 볼록
		mk("Belly", Vector3.new(0.33, HL * 0.45, 0.2), CFrame.new(0, -HL * 0.05, 0), b.handle, Enum.Material.Wood, "oval")
		mk("Cap", Vector3.new(0.3, 0.05, 0.215), CFrame.new(0, -HL / 2 + 0.02, 0), b.accent, Enum.Material.SmoothPlastic)
	else
		mk("Cap", Vector3.new(0.3, 0.05, 0.215), CFrame.new(0, -HL / 2 + 0.02, 0), b.accent, Enum.Material.SmoothPlastic)
	end
	mk("CapRing", Vector3.new(0.3, 0.012, 0.216), CFrame.new(0, -HL / 2 + 0.055, 0), metal, Enum.Material.Foil)
	-- 손잡이 → 날로 넓어지는 어깨
	mk("Throat", Vector3.new(0.3, 0.14, 0.18), CFrame.new(0, HL / 2 + 0.05, 0), b.handle, Enum.Material.Wood)
	mk("Shoulder", Vector3.new(0.7 * hk, 0.36, 0.1), CFrame.new(0, HL / 2 + 0.15, 0), b.wood, Enum.Material.Wood, "oval")

	-- 날: 테두리 테이프 (가장자리에 반짝이는 줄) · 겹판 · 나무 ---------
	local headCF = CFrame.new(0, HY, 0)
	mk("Tape", Vector3.new(W + 0.06, H + 0.06, 0.05), headCF, b.tape, glow and Enum.Material.Neon or Enum.Material.SmoothPlastic, "oval")
	local shine = mk("TapeShine", Vector3.new(W + 0.064, H + 0.064, 0.012), headCF, WHITE:Lerp(b.tape, 0.55), Enum.Material.SmoothPlastic, "oval")
	shine.Reflectance = 0.3
	mk("Ply", Vector3.new(W + 0.015, H + 0.015, 0.085), headCF, b.ply, b.carbon and Enum.Material.Foil or Enum.Material.Wood, "oval")
	local blade = mk("Blade", Vector3.new(W, H, 0.11), headCF, b.wood, b.mat == "Metal" and Enum.Material.Metal or Enum.Material.Wood, "oval")

	-- 러버 한 면 (sz = 1 앞 / -1 뒤): 스펀지 (옆에서 노란 줄) · 고무 · 돌기 · 로고
	local function rubber(r: any, color: Color3, sz: number)
		local kind = r.kind
		local faceId = sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		local spongeT = kind == "long" and 0.025 or (kind == "short" and 0.045 or 0.06)
		mk("Sponge", Vector3.new(W - 0.025, H - 0.025, spongeT), headCF * CFrame.new(0, 0, sz * spongeT / 2), SPONGE, Enum.Material.SmoothPlastic, "oval")
		-- 겉 재질: 사포는 까끌, 안티는 무광 천 같은, 나머지는 매끈 (점착은 번들번들)
		local mat = kind == "sand" and Enum.Material.Sand or (kind == "anti" and Enum.Material.Fabric or Enum.Material.SmoothPlastic)
		local top = mk(sz > 0 and "Front" or "Back", Vector3.new(W - 0.045, H - 0.045, 0.07), headCF * CFrame.new(0, 0, sz * 0.04), color, mat, "oval")
		top.Reflectance = r.gloss or 0.03
		if r.sparkle then
			local sp = Instance.new("ParticleEmitter")
			sp.Color = ColorSequence.new(r.sparkle, WHITE)
			sp.LightEmission = 1
			sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.08), NumberSequenceKeypoint.new(1, 0) })
			sp.Lifetime = NumberRange.new(0.3, 0.6)
			sp.Rate = 10
			sp.Speed = NumberRange.new(0, 0.2)
			sp.Shape = Enum.ParticleEmitterShape.Box
			sp.Parent = top
			local rim = mk("SparkleRim", Vector3.new(W - 0.03, H - 0.03, 0.02), headCF * CFrame.new(0, 0, sz * 0.055), r.sparkle, Enum.Material.Neon, "oval")
			rim.Transparency = 0.4
		end
		local a, bb = (W - 0.045) / 2, (H - 0.045) / 2
		local function surfZ(x: number, y: number): number
			return 0.04 + 0.035 * math.sqrt(math.max(0, 1 - (x / a) ^ 2 - (y / bb) ^ 2))
		end
		-- 돌기: 숏핌플은 짧고 굵게, 롱핌플은 길고 가늘게. 벌집처럼 엇갈려 심는다
		if kind == "short" or kind == "long" then
			local d = kind == "short" and 0.085 or 0.055
			local h = kind == "short" and 0.035 or 0.085
			local gap = kind == "short" and 0.14 or 0.125
			local pipCol = color:Lerp(WHITE, 0.06)
			local row = 0
			local y = -bb + gap * 0.6
			while y < bb - gap * 0.4 do
				local x = -a + gap * 0.5 + (row % 2) * gap / 2
				while x < a - gap * 0.3 do
					if (x / a) ^ 2 + (y / bb) ^ 2 < 0.86 then
						local z = surfZ(x, y) + h / 2 - 0.008
						mk("Pip", Vector3.new(h, d, d), headCF * CFrame.new(x, y, sz * z) * CFrame.Angles(0, math.rad(90), 0), pipCol, Enum.Material.SmoothPlastic, "pin")
					end
					x += gap
				end
				y += gap * 0.87
				row += 1
			end
		end
		-- 러버 이름 (아래쪽) · 종류 글씨 · 위쪽 금속 상표 띠
		local ink = (color.R + color.G + color.B > 2.2) and INK_DARK or WHITE
		local lift = kind == "long" and 0.085 or (kind == "short" and 0.035 or 0)
		local ly = -H * 0.33
		local logo = mk("RubberLogo", Vector3.new(W * 0.56, 0.15, 0.002), headCF * CFrame.new(0, ly, sz * (surfZ(0, ly) + 0.006 + lift)), WHITE, Enum.Material.SmoothPlastic)
		logo.Transparency = 1
		text(logo, faceId, r.logo or "", ink)
		local ty = ly - 0.11
		local tag = mk("KindTag", Vector3.new(W * 0.3, 0.07, 0.002), headCF * CFrame.new(0, ty, sz * (surfZ(0, ty) + 0.006 + lift)), WHITE, Enum.Material.SmoothPlastic)
		tag.Transparency = 1
		text(tag, faceId, string.upper(kind), ink)
		if lift == 0 then
			mk("Stamp", Vector3.new(0.24, 0.035, 0.003), headCF * CFrame.new(0, H * 0.37, sz * (surfZ(0, H * 0.37) + 0.004)), metal, Enum.Material.Foil)
		end
	end
	rubber(L.front, L.fc, 1)
	rubber(L.back, L.bc, -1)

	-- 빛 · 휘두를 때 꼬리 ---------------------------------------------
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailTop"
	a0.Position = Vector3.new(0, H / 2 - 0.05, 0)
	a0.Parent = blade
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailBottom"
	a1.Position = Vector3.new(0, -H / 4, 0)
	a1.Parent = blade
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.14
	trail.MinLength = 0.05
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(glow or WHITE)
	trail.Transparency = NumberSequence.new(glow and 0.2 or 0.7, 1)
	trail.LightEmission = glow and 1 or 0.3
	trail.Parent = blade
	if glow then
		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 7
		light.Brightness = 1.6
		light.Parent = blade
		local sp = Instance.new("ParticleEmitter")
		sp.Color = ColorSequence.new(glow, WHITE)
		sp.LightEmission = 1
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.12), NumberSequenceKeypoint.new(1, 0) })
		sp.Lifetime = NumberRange.new(0.4, 0.8)
		sp.Rate = 12
		sp.Speed = NumberRange.new(0.1, 0.5)
		sp.SpreadAngle = Vector2.new(180, 180)
		sp.Shape = Enum.ParticleEmitterShape.Box
		sp.Parent = blade
	end

	-- 손잡이에 다 붙인다
	if not anchored then
		for _, q in ipairs(parts) do
			if q ~= handle then
				local w = Instance.new("WeldConstraint")
				w.Part0 = handle
				w.Part1 = q
				w.Parent = q
			end
		end
	end
	m.PrimaryPart = handle
	m:ScaleTo(RacketModel.SCALE)
	return m
end

return RacketModel
