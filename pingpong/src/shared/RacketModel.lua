-- 라켓 모양: 손에 붙일 때와 상점 미리보기에서 같이 쓴다
-- 기준: 손잡이 가운데가 원점, 손잡이는 +Y 로, 날 앞면 (빨간 고무) 은 +Z 를 본다
-- 날은 타원 (납작한 공 모양 메시) 을 겹겹이: 테두리 테이프 · 겹판 줄 · 나무 · 스펀지 · 고무 · 로고
local RacketModel = {}

RacketModel.SCALE = 1.3 -- 경기 화면에서 잘 보이게 실제 비율보다 크게
RacketModel.HEAD_W = 1.2
RacketModel.HEAD_H = 1.3
RacketModel.HANDLE_L = 0.95
RacketModel.HEAD_Y = RacketModel.HANDLE_L / 2 + 0.12 + RacketModel.HEAD_H / 2 * 0.93

local SPONGE = Color3.fromRGB(250, 205, 120)

function RacketModel.build(r: any, anchored: boolean?): Model
	local m = Instance.new("Model")
	m.Name = "Racket"
	local W, H, HL, HY = RacketModel.HEAD_W, RacketModel.HEAD_H, RacketModel.HANDLE_L, RacketModel.HEAD_Y
	local glow = r.glow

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
		q.Size = size
		q.CFrame = cf
		q.Color = color
		q.Material = mat
		if shape == "oval" then
			-- 크기에 꼭 맞는 타원체 (납작하게 하면 타원 판)
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = q
		elseif shape == "round" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Cylinder
			mesh.Parent = q
		end
		q.Parent = m
		return q
	end

	-- 손잡이 ---------------------------------------------------------
	local handle = mk("Handle", Vector3.new(0.28, HL, 0.2), CFrame.new(), r.handle, Enum.Material.Wood)
	local parts: { BasePart } = {}
	local function add(q: BasePart)
		table.insert(parts, q)
	end
	-- 옆면 겹판 줄 (나무를 여러 겹 붙인 손잡이)
	for sx = -1, 1, 2 do
		add(mk("HandlePly", Vector3.new(0.012, HL * 0.96, 0.05), CFrame.new(sx * 0.141, 0, 0), r.ply, Enum.Material.Wood))
		add(mk("HandlePly2", Vector3.new(0.012, HL * 0.96, 0.025), CFrame.new(sx * 0.141, 0, 0.065), r.accent, Enum.Material.SmoothPlastic))
	end
	-- 앞뒤 무늬판 (손잡이에 박힌 로고 자리)
	for sz = -1, 1, 2 do
		add(mk("Inlay", Vector3.new(0.17, HL * 0.42, 0.012), CFrame.new(0, -HL * 0.08, sz * 0.101), r.accent, glow and Enum.Material.Neon or Enum.Material.SmoothPlastic))
		add(mk("InlayLine", Vector3.new(0.2, 0.025, 0.014), CFrame.new(0, HL * 0.17, sz * 0.101), r.ply, Enum.Material.SmoothPlastic))
	end
	if r.grip == "flare" then
		-- 끝으로 갈수록 넓어지는 손잡이
		add(mk("Flare1", Vector3.new(0.31, 0.1, 0.215), CFrame.new(0, -HL / 2 + 0.17, 0), r.handle, Enum.Material.Wood))
		add(mk("Flare2", Vector3.new(0.34, 0.1, 0.225), CFrame.new(0, -HL / 2 + 0.09, 0), r.handle, Enum.Material.Wood))
		add(mk("Flare3", Vector3.new(0.37, 0.06, 0.235), CFrame.new(0, -HL / 2 + 0.025, 0), r.accent, Enum.Material.SmoothPlastic))
	elseif r.grip == "anatomic" then
		-- 손바닥에 맞게 가운데가 볼록
		add(mk("Belly", Vector3.new(0.33, HL * 0.45, 0.2), CFrame.new(0, -HL * 0.05, 0), r.handle, Enum.Material.Wood, "oval"))
		add(mk("Cap", Vector3.new(0.3, 0.05, 0.215), CFrame.new(0, -HL / 2 + 0.02, 0), r.accent, Enum.Material.SmoothPlastic))
	else
		add(mk("Cap", Vector3.new(0.3, 0.05, 0.215), CFrame.new(0, -HL / 2 + 0.02, 0), r.accent, Enum.Material.SmoothPlastic))
	end
	-- 손잡이 → 날로 넓어지는 어깨
	add(mk("Throat", Vector3.new(0.3, 0.14, 0.18), CFrame.new(0, HL / 2 + 0.05, 0), r.handle, Enum.Material.Wood))
	add(mk("Shoulder", Vector3.new(0.7, 0.36, 0.17), CFrame.new(0, HL / 2 + 0.15, 0), r.wood, Enum.Material.Wood, "oval"))

	-- 날 -------------------------------------------------------------
	local headCF = CFrame.new(0, HY, 0)
	local tapeMat = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	add(mk("Tape", Vector3.new(W + 0.06, H + 0.06, 0.05), headCF, r.tape, tapeMat, "oval"))
	add(mk("Ply", Vector3.new(W + 0.015, H + 0.015, 0.085), headCF, r.ply, Enum.Material.Wood, "oval"))
	local blade = mk("Blade", Vector3.new(W, H, 0.11), headCF, r.wood, Enum.Material.Wood, "oval")
	add(blade)
	-- 스펀지 (옆에서 보면 고무와 나무 사이에 노란 줄)
	add(mk("SpongeF", Vector3.new(W - 0.025, H - 0.025, 0.06), headCF * CFrame.new(0, 0, 0.03), SPONGE, Enum.Material.SmoothPlastic, "oval"))
	add(mk("SpongeB", Vector3.new(W - 0.025, H - 0.025, 0.06), headCF * CFrame.new(0, 0, -0.03), SPONGE, Enum.Material.SmoothPlastic, "oval"))
	-- 고무
	local front = mk("Front", Vector3.new(W - 0.045, H - 0.045, 0.07), headCF * CFrame.new(0, 0, 0.04), r.front, Enum.Material.SmoothPlastic, "oval")
	front.Reflectance = 0.04
	add(front)
	local back = mk("Back", Vector3.new(W - 0.045, H - 0.045, 0.07), headCF * CFrame.new(0, 0, -0.04), r.back, Enum.Material.SmoothPlastic, "oval")
	back.Reflectance = 0.04
	add(back)
	-- 고무 로고 (아래쪽, 고무 곡면 위에 살짝 띄워서)
	local function logo(sz: number)
		local y = -H * 0.31
		local b = (H - 0.045) / 2
		local zc = 0.04 + 0.035 * math.sqrt(math.max(0, 1 - (y / b) ^ 2)) + 0.006
		local plate = mk("Logo", Vector3.new(W * 0.55, 0.16, 0.002), headCF * CFrame.new(0, y, sz * zc), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		plate.Transparency = 1
		local sg = Instance.new("SurfaceGui")
		sg.Face = sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 400
		sg.LightInfluence = 0.4
		sg.Parent = plate
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Text = r.logo or ""
		t.TextColor3 = r.logoColor or Color3.new(1, 1, 1)
		t.Parent = sg
		add(plate)
	end
	logo(1)
	logo(-1)
	-- 앞면 위쪽 작은 상표 띠
	add(mk("Stamp", Vector3.new(0.22, 0.04, 0.003), headCF * CFrame.new(0, H * 0.36, 0.04 + 0.035 * 0.58 + 0.005), r.logoColor or Color3.new(1, 1, 1), Enum.Material.SmoothPlastic))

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
	trail.Color = ColorSequence.new(glow or Color3.fromRGB(255, 255, 255))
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
		sp.Color = ColorSequence.new(glow, Color3.new(1, 1, 1))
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
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = q
			w.Parent = q
		end
	end
	m.PrimaryPart = handle
	m:ScaleTo(RacketModel.SCALE)
	return m
end

return RacketModel
