-- 라켓 모양: 손에 붙일 때와 상점 미리보기에서 같이 쓴다
-- 기준: 손잡이 가운데가 원점, 손잡이는 +Y 로, 앞면 러버는 +Z 를 본다
-- 날 (나무 · 겹판 · 테두리) + 앞뒤 러버 (스펀지 · 고무 · 돌기 · 로고) + 손잡이 (겹판 줄 · 금속 로고판 · 끝 마감)
local Config = require(script.Parent:WaitForChild("Config"))

local RacketModel = {}

RacketModel.SCALE = 1.3 -- 경기 화면에서 잘 보이게 실제 비율보다 크게
RacketModel.HEAD_W = 1.26
RacketModel.HEAD_H = 1.34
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
	-- 둥근 모서리 손잡이: 가운데 판 두 장을 엇갈려 겹치고 네 모서리에 둥근 기둥
	local HW, HT, RR = 0.27, 0.2, 0.045
	local handle = mk("Handle", Vector3.new(HW, HL, HT - 2 * RR), CFrame.new(), b.handle, Enum.Material.Wood)
	mk("HandleCore", Vector3.new(HW - 2 * RR, HL, HT), CFrame.new(), b.handle, Enum.Material.Wood)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			mk("HandleEdge", Vector3.new(HL, 2 * RR, 2 * RR), CFrame.new(sx * (HW / 2 - RR), 0, sz * (HT / 2 - RR)) * CFrame.Angles(0, 0, math.rad(90)), b.handle, Enum.Material.Wood, "pin")
		end
		-- 옆면: 날의 겹판이 손잡이까지 이어진 줄무늬 (카본 날은 가운데 줄이 반짝)
		for i = -1, 1 do
			mk("HandlePly", Vector3.new(0.006, HL * 0.97, 0.02), CFrame.new(sx * (HW / 2 + 0.002), 0, i * 0.035), i == 0 and b.ply or b.ply:Lerp(b.handle, 0.5), (b.carbon and i == 0) and Enum.Material.Foil or Enum.Material.Wood)
		end
	end
	-- 앞뒤: 작은 타원 엠블럼 (날 이름)
	for sz = -1, 1, 2 do
		local faceId = sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		mk("BadgeRim", Vector3.new(0.19, HL * 0.4, 0.016), CFrame.new(0, -HL * 0.02, sz * (HT / 2 + 0.001)), metal, Enum.Material.SmoothPlastic, "oval")
		local plate = mk("Badge", Vector3.new(0.165, HL * 0.36, 0.02), CFrame.new(0, -HL * 0.02, sz * (HT / 2 + 0.002)), b.accent, Enum.Material.SmoothPlastic, "oval")
		local lt = mk("BadgeText", Vector3.new(0.14, HL * 0.3, 0.002), CFrame.new(0, -HL * 0.02, sz * (HT / 2 + 0.013)), WHITE, Enum.Material.SmoothPlastic)
		lt.Transparency = 1
		text(lt, faceId, b.logo or "", metal)
		local _ = plate
	end
	-- 끝 모양: 끝이 넓은 (flare) · 가운데 볼록 (anatomic) · 곧은 (straight)
	if b.grip == "flare" then
		mk("Flare", Vector3.new(HW + 0.08, 0.34, HT + 0.016), CFrame.new(0, -HL / 2 + 0.2, 0), b.handle, Enum.Material.Wood, "oval")
		mk("FlareBase", Vector3.new(HW + 0.06, 0.06, HT), CFrame.new(0, -HL / 2 + 0.03, 0), b.handle, Enum.Material.Wood)
	elseif b.grip == "anatomic" then
		mk("Belly", Vector3.new(HW + 0.06, HL * 0.5, HT + 0.02), CFrame.new(0, -HL * 0.08, 0), b.handle, Enum.Material.Wood, "oval")
	end
	mk("Cap", Vector3.new(HW + (b.grip == "flare" and 0.06 or 0), 0.03, HT - 0.02), CFrame.new(0, -HL / 2 + 0.01, 0), b.accent, Enum.Material.SmoothPlastic)
	-- 손잡이 → 날로 넓어지는 어깨
	mk("Throat", Vector3.new(0.3, 0.14, 0.18), CFrame.new(0, HL / 2 + 0.05, 0), b.handle, Enum.Material.Wood)
	mk("Shoulder", Vector3.new(0.66 * hk, 0.34, 0.075), CFrame.new(0, HL / 2 + 0.15, 0), b.wood, Enum.Material.Wood, "oval")

	-- 날 · 러버: 진짜 라켓처럼 납작한 판을 겹친다 (둥근 원판 두 개를 위아래로 겹쳐 살짝 세로로 긴 모양)
	--   나무 날 (가운데 겹판 줄) → 옆 테두리 테이프 → 앞뒤 스펀지 → 고무 판 (날을 끝까지 덮는다)
	local headCF = CFrame.new(0, HY, 0)
	local off = math.max(0, (H - W) / 2)
	local function disc(name: string, extra: number, thick: number, z: number, color: Color3, mat: Enum.Material): BasePart
		local d = W + extra
		local first: BasePart? = nil
		for _, oy in ipairs(off > 0.004 and { off, -off } or { 0 }) do
			local q = mk(name, Vector3.new(thick, d, d), CFrame.new(0, HY + oy, z) * CFrame.Angles(0, math.rad(90), 0), color, mat, "pin")
			first = first or q
		end
		return first :: BasePart
	end
	local BT = 0.075 -- 날 두께 (실제 비율에 가깝게 얇게)
	local blade = disc("Blade", 0, BT, 0, b.wood, b.mat == "Metal" and Enum.Material.Metal or Enum.Material.Wood)
	-- 옆에서 보이는 겹판 줄 (카본은 검게 반짝)
	for _, z in ipairs({ -0.02, 0, 0.02 }) do
		disc("Ply", 0.004, z == 0 and 0.012 or 0.008, z, z == 0 and b.ply or b.ply:Lerp(b.wood, 0.5), (b.carbon and z == 0) and Enum.Material.Foil or Enum.Material.Wood)
	end
	disc("Tape", 0.028, BT + 0.03, 0, b.tape, Enum.Material.SmoothPlastic)

	-- 러버 한 면 (sz = 1 앞 / -1 뒤)
	local function rubber(r: any, color: Color3, sz: number)
		local kind = r.kind
		local faceId = sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		local spongeT = kind == "long" and 0.01 or ((kind == "short" or kind == "anti") and 0.02 or (kind == "sand" and 0.003 or 0.026))
		disc("Sponge", 0.002, spongeT, sz * (BT / 2 + spongeT / 2), SPONGE, Enum.Material.SmoothPlastic)
		-- 겉 재질: 사포는 까끌, 안티는 무광, 점착은 번들번들
		local mat = kind == "sand" and Enum.Material.Sand or (kind == "anti" and Enum.Material.Fabric or Enum.Material.SmoothPlastic)
		local sheetT = 0.013
		local zt = BT / 2 + spongeT + sheetT -- 고무 윗면
		local top = disc(sz > 0 and "Front" or "Back", 0.002, sheetT, sz * (zt - sheetT / 2), color, mat)
		top.Reflectance = math.min(0.12, r.gloss or 0.03)
		-- 돌기: 숏핌플은 짧고 굵게, 롱핌플은 길고 가늘게. 벌집처럼 엇갈려 심는다
		if kind == "short" or kind == "long" then
			local d = kind == "short" and 0.07 or 0.045
			local h = kind == "short" and 0.03 or 0.075
			local gap = kind == "short" and 0.12 or 0.11
			local pipCol = color:Lerp(WHITE, 0.05)
			local R = W / 2 * 0.94
			local row = 0
			local y = -H / 2 + gap * 0.6
			while y < H / 2 - gap * 0.4 do
				local x = -W / 2 + gap * 0.5 + (row % 2) * gap / 2
				while x < W / 2 - gap * 0.3 do
					local inside = (x * x + (y - off) ^ 2 < R * R) or (x * x + (y + off) ^ 2 < R * R)
					if inside then
						mk("Pip", Vector3.new(h, d, d), headCF * CFrame.new(x, y, sz * (zt + h / 2 - 0.004)) * CFrame.Angles(0, math.rad(90), 0), pipCol, Enum.Material.SmoothPlastic, "pin")
					end
					x += gap
				end
				y += gap * 0.87
				row += 1
			end
		end
		-- 상표: 진짜 러버처럼 손잡이 쪽 아래에 작게 인쇄
		local ink = (color.R + color.G + color.B > 2.2) and INK_DARK or WHITE
		local lift = kind == "long" and 0.075 or (kind == "short" and 0.03 or 0)
		local ly = -H / 2 + 0.2
		local logo = mk("RubberLogo", Vector3.new(W * 0.5, 0.11, 0.002), headCF * CFrame.new(0, ly, sz * (zt + 0.003 + lift)), WHITE, Enum.Material.SmoothPlastic)
		logo.Transparency = 1
		text(logo, faceId, r.logo or "", ink)
		local tag = mk("KindTag", Vector3.new(W * 0.26, 0.05, 0.002), headCF * CFrame.new(0, ly - 0.085, sz * (zt + 0.003 + lift)), WHITE, Enum.Material.SmoothPlastic)
		tag.Transparency = 1
		text(tag, faceId, string.upper(kind), ink)
	end
	rubber(L.front, L.fc, 1)
	rubber(L.back, L.bc, -1)

	-- 휘두를 때 꼬리 (은은하게) -------------------------------------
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
	trail.Color = ColorSequence.new(WHITE)
	trail.Transparency = NumberSequence.new(0.7, 1)
	trail.LightEmission = 0.3
	trail.Parent = blade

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
