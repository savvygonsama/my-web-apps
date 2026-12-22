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

------------------------------------------------------------------------
-- 인쇄 그래픽 (SurfaceGui): 나뭇결 · 날 인쇄 · 손잡이 무늬 · 러버 포장
------------------------------------------------------------------------
local PPS = 220 -- 1 스터드에 몇 픽셀로 그릴까

-- 올린 3D 모델 (Assets 번호가 있으면 미리 받아 두고 복사해서 쓴다)
local Assets = require(script.Parent:WaitForChild("Assets")) :: any
local TEMPL: { [string]: MeshPart } = {}
local HANDLE_FIT = { flare = Vector2.new(1.34, 1.12), straight = Vector2.new(1.02, 1), anatomic = Vector2.new(1.16, 1) }
local function img(key: string): string?
	local id = Assets[key]
	return (type(id) == "number" and id > 0) and ("rbxassetid://" .. id) or nil
end
RacketModel.img = img
local preloading = false
function RacketModel.preload()
	if preloading then
		return
	end
	preloading = true
	local AssetService = game:GetService("AssetService")
	for _, key in ipairs({ "head", "handleFlare", "handleStraight", "handleAnatomic" }) do
		local uri = img(key)
		if uri then
			task.spawn(function()
				local ok, mp = pcall(function()
					return AssetService:CreateMeshPartAsync(uri :: any, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
				end)
				if ok and mp then
					TEMPL[key] = mp
				else
					warn("[탁구] 3D 모델을 못 불러왔어요:", key, mp)
				end
			end)
		end
	end
end
-- 면 하나에 그림을 한 장 꽉 차게 (Color3 로 물들인다)
local function paint(part: BasePart, face: Enum.NormalId, id: string, tint: Color3, w: number, h: number): Texture
	local t = Instance.new("Texture")
	t.Texture = id
	t.Face = face
	t.Color3 = tint
	t.StudsPerTileU = w
	t.StudsPerTileV = h
	t.Parent = part
	return t
end
local function rng(seed: string): () -> number
	local h = 7
	for i = 1, #seed do
		h = (h * 31 + string.byte(seed, i)) % 2147483647
	end
	return function(): number
		h = (h * 1103515245 + 12345) % 2147483648
		return h / 2147483648
	end
end
local function shade(c: Color3, k: number): Color3
	return k >= 0 and c:Lerp(Color3.new(1, 1, 1), k) or c:Lerp(Color3.new(0, 0, 0), -k)
end
-- 캔버스 크기를 고정해 둔다 (라켓을 나중에 키워도 그림이 같이 커진다)
local function surface(part: BasePart, face: Enum.NormalId, cw: number, ch: number): SurfaceGui
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(cw, ch)
	sg.LightInfluence = 0.6
	sg.Parent = part
	return sg
end
local function fr(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, transp: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color
	f.BackgroundTransparency = transp or 0
	f.Parent = parent
	return f
end
local function round(f: GuiObject, r: UDim?)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(1, 0)
	c.Parent = f
end
local function grad(f: GuiObject, cs: ColorSequence?, ts: NumberSequence?, rot: number?)
	local g = Instance.new("UIGradient")
	if cs then
		g.Color = cs
	end
	if ts then
		g.Transparency = ts
	end
	g.Rotation = rot or 0
	g.Parent = f
end
local function tx(parent: Instance, x: number, y: number, w: number, h: number, s: string, color: Color3, heavy: boolean?, align: Enum.TextXAlignment?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.TextScaled = true
	t.Text = s
	t.TextColor3 = color
	t.TextXAlignment = align or Enum.TextXAlignment.Center
	t.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", heavy and Enum.FontWeight.Heavy or Enum.FontWeight.Bold, heavy and Enum.FontStyle.Italic or Enum.FontStyle.Normal)
	t.Parent = parent
	return t
end
local function NK(t: number, v: number): NumberSequenceKeypoint
	return NumberSequenceKeypoint.new(t, v)
end
-- 나뭇결: 색 줄 (넓게) + 가는 결 줄 두 겹 + 은은한 빛. 둥근 모서리 = 날 모양 (세로로 긴 원)
local function woodGrain(parent: Instance, wood: Color3, cw: number, ch: number, seed: string): Frame
	local r = rng(seed)
	local root = fr(parent, 0, 0, cw, ch, Color3.new(1, 1, 1))
	round(root)
	local kps = {}
	for i = 0, 17 do
		table.insert(kps, ColorSequenceKeypoint.new(i / 17, shade(wood, (r() - 0.5) * 0.18)))
	end
	grad(root, ColorSequence.new(kps), nil, 80 + r() * 6)
	for _ = 1, 2 do
		local f = fr(root, 0, 0, cw, ch, shade(wood, -0.38))
		round(f)
		local tk = { NK(0, 1) }
		local x = 0.02 + r() * 0.05
		while #tk <= 16 do
			local w = 0.003 + r() * 0.008
			if x + 2 * w > 0.97 then
				break
			end
			table.insert(tk, NK(x, 1))
			table.insert(tk, NK(x + w, 0.62 + r() * 0.3))
			table.insert(tk, NK(x + 2 * w, 1))
			x += 2 * w + 0.03 + r() * 0.1
		end
		table.insert(tk, NK(1, 1))
		grad(f, nil, NumberSequence.new(tk), 79 + r() * 8)
	end
	local sheen = fr(root, 0, 0, cw, ch, Color3.new(1, 1, 1))
	round(sheen)
	grad(sheen, nil, NumberSequence.new({ NK(0, 0.7), NK(0.45, 1), NK(1, 1) }), 35)
	return root
end

-- lo: 기록 그대로 ({ racket, front, back, fc, bc }) 또는 Config.loadout 결과
-- bare = true 면 러버 없이 날만 (상점 진열용: 나뭇결 · 인쇄가 보인다)
function RacketModel.build(lo: any, anchored: boolean?, bare: boolean?): Model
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
	-- 올린 3D 모델 복사 (없으면 nil → 기본 부품)
	local function mesh(key: string, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): BasePart?
		local t = TEMPL[key]
		if not t then
			return nil
		end
		local q = t:Clone()
		q.Name = name
		q.Anchored = anchored == true
		q.CanCollide = false
		q.CanQuery = false
		q.CanTouch = false
		q.Massless = true
		q.CastShadow = false
		q.Size = size
		q.CFrame = cf
		q.Color = color
		q.Material = mat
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
	mk("Shoulder", Vector3.new(0.5 * hk, 0.3, 0.075), CFrame.new(0, HL / 2 + 0.15, 0), b.wood, Enum.Material.Wood, "oval")
	-- 올린 손잡이 모델이 있으면: 매끈한 손잡이 하나로 (기본 부품은 숨긴다. Handle 은 손에 붙이는 데 쓰니 남긴다)
	local grip = b.grip == "flare" and "flare" or (b.grip == "anatomic" and "anatomic" or "straight")
	local fit = HANDLE_FIT[grip]
	local hm = mesh(grip == "flare" and "handleFlare" or (grip == "anatomic" and "handleAnatomic" or "handleStraight"), "HandleMesh",
		Vector3.new(HW * fit.X, HL, (HT - 0.004) * fit.Y), CFrame.new(), b.handle, Enum.Material.SmoothPlastic)
	if hm then
		for _, q in ipairs(parts) do
			local nm = q.Name
			if nm == "Handle" or nm == "HandleCore" or nm == "HandleEdge" or nm == "Flare" or nm == "FlareBase" or nm == "Belly" or nm == "Cap" then
				q.Transparency = 1
			end
		end
		local wood = img("wood")
		if wood then
			for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
				paint(hm, f, wood, b.handle, (f == Enum.NormalId.Left or f == Enum.NormalId.Right) and HT or HW, HL)
			end
		end
	end

	-- 날 · 러버: 진짜 라켓처럼 납작한 판을 겹친다 (둥근 원판 두 개를 위아래로 겹쳐 살짝 세로로 긴 모양)
	--   나무 날 (가운데 겹판 줄) → 옆 테두리 테이프 → 앞뒤 스펀지 → 고무 판 (날을 끝까지 덮는다)
	local headCF = CFrame.new(0, HY, 0)
	local off = math.max(0, (H - W) / 2)
	local function disc(name: string, extra: number, thick: number, z: number, color: Color3, mat: Enum.Material): BasePart
		local hmesh = mesh("head", name, Vector3.new(W + extra, H + extra, thick), CFrame.new(0, HY, z), color, mat)
		if hmesh then
			return hmesh
		end
		local d = W + extra
		local first: BasePart? = nil
		for i, oy in ipairs(off > 0.004 and { off, -off } or { 0 }) do
			-- 두 번째 원판은 살짝 얇게: 겉면이 같은 높이에 겹치면 화면에서 일렁거린다 (z-fighting)
			local th = i == 1 and thick or thick - math.min(0.004, thick * 0.35)
			local q = mk(name, Vector3.new(th, d, d), CFrame.new(0, HY + oy, z) * CFrame.Angles(0, math.rad(90), 0), color, mat, "pin")
			first = first or q
		end
		return first :: BasePart
	end
	local BT = 0.075 -- 날 두께 (실제 비율에 가깝게 얇게)
	local blade = disc("Blade", 0, BT, 0, b.wood, b.mat == "Metal" and Enum.Material.Metal or Enum.Material.Wood)
	local woodImg = img("wood")
	if woodImg and b.mat ~= "Metal" then
		blade.Material = Enum.Material.SmoothPlastic
		for _, f in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			paint(blade, f, woodImg, b.wood, blade.Size.X, blade.Size.Y)
		end
	end
	-- 옆에서 보이는 겹판 줄 (카본은 검게 반짝)
	for _, z in ipairs({ -0.02, 0, 0.02 }) do
		disc("Ply", 0.004, z == 0 and 0.012 or 0.008, z, z == 0 and b.ply or b.ply:Lerp(b.wood, 0.5), (b.carbon and z == 0) and Enum.Material.Foil or Enum.Material.Wood)
	end
	local smooth = TEMPL.head == nil -- 올린 날 모델이 없으면: 원판 두 개 겹친 테두리가 울퉁불퉁 → 매끈한 타원 판을 덧댄다
	disc("Tape", smooth and 0.014 or 0.028, BT + 0.03, 0, b.tape, Enum.Material.SmoothPlastic)
	if smooth then
		-- 옆 테이프: 날 둘레를 감싸는 매끈한 타원 (앞에서 보면 테두리가 깔끔한 계란형)
		--   가운데가 볼록한 렌즈 모양이라 두께는 고무 · 나무 겉면보다 얇게 (가운데가 뚫고 나오지 않게)
		mk("TapeRim", Vector3.new(W + 0.036, H + 0.036, bare and BT - 0.004 or BT + 0.02), headCF, b.tape, Enum.Material.SmoothPlastic, "oval")
	end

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
		if smooth then
			-- 고무 겉면: 날 모양 그대로 매끈한 타원 한 장 (테두리 울퉁불퉁 가림)
			local cap = mk(sz > 0 and "FrontCap" or "BackCap", Vector3.new(W + 0.018, H + 0.018, 0.008), headCF * CFrame.new(0, 0, sz * (zt + 0.002)), color, mat, "oval")
			cap.Reflectance = top.Reflectance
		end
		local rubImg = img("rubber")
		if rubImg and kind ~= "sand" then
			top.Material = Enum.Material.SmoothPlastic
			paint(top, faceId, rubImg, color, top.Size.X, top.Size.Y)
		end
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
		local logo = mk("RubberLogo", Vector3.new(W * 0.5, 0.11, 0.002), headCF * CFrame.new(0, ly, sz * (zt + 0.008 + lift)), WHITE, Enum.Material.SmoothPlastic)
		logo.Transparency = 1
		text(logo, faceId, r.logo or "", ink)
		local tag = mk("KindTag", Vector3.new(W * 0.26, 0.05, 0.002), headCF * CFrame.new(0, ly - 0.085, sz * (zt + 0.008 + lift)), WHITE, Enum.Material.SmoothPlastic)
		tag.Transparency = 1
		text(tag, faceId, string.upper(kind), ink)
	end
	if bare then
		-- 날 앞뒤 나뭇결 + 앞면 인쇄 (브랜드 이름 · 모델 로고 · 성능 눈금 · 구조)
		for _, sz in ipairs({ 1, -1 }) do
			local face = mk("WoodFace", Vector3.new(W, H, 0.002), CFrame.new(0, HY, sz * (BT / 2 + 0.002)), WHITE, Enum.Material.SmoothPlastic)
			face.Transparency = 1
			local cw, ch = math.floor(W * PPS), math.floor(H * PPS)
			local sg = surface(face, sz > 0 and Enum.NormalId.Back or Enum.NormalId.Front, cw, ch)
			local root = woodGrain(sg, b.wood, cw, ch, b.id .. sz)
			if woodImg then
				for _, c in ipairs(root:GetChildren()) do
					if c:IsA("Frame") then
						c:Destroy()
					end
				end
				root.BackgroundTransparency = 1
				local g = root:FindFirstChildOfClass("UIGradient")
				if g then
					g:Destroy()
				end
			end
			if sz > 0 then
				-- 인쇄 색: 진한 손잡이 색 (밝은 손잡이면 진한 강조색). 작은 글씨는 먹색
				local hl = b.handle.R * 0.3 + b.handle.G * 0.59 + b.handle.B * 0.11
				local ink = hl < 0.4 and b.handle or shade(b.accent, -0.6)
				local inkS = Color3.fromRGB(40, 40, 46)
				-- 상표: 링 + 글자
				local ring = fr(root, cw * 0.14, ch * 0.1, cw * 0.12, cw * 0.12, WHITE, 1)
				round(ring)
				local st = Instance.new("UIStroke")
				st.Color = ink
				st.Thickness = 5
				st.Parent = ring
				local bn = b.brandName or "PING PRO"
				tx(ring, 0, 0, cw * 0.12, cw * 0.12, string.sub(bn, 1, 1), ink, true)
				tx(root, cw * 0.06, ch * 0.1 + cw * 0.13, cw * 0.28, ch * 0.045, bn, inkS, false)
				-- 모델 로고 (크게, 비스듬히)
				local lg = tx(root, cw * 0.36, ch * 0.2, cw * 0.56, ch * 0.11, b.logo or "", ink, true)
				lg.Rotation = -14
				-- 성능 눈금: SPEED · CONTROL (점 위치 = 수치)
				for i, row in ipairs({ { "SPEED", b.speed }, { "CONTROL", b.control } }) do
					local y = ch * (0.4 + i * 0.075)
					tx(root, cw * 0.5, y - ch * 0.018, cw * 0.17, ch * 0.03, row[1], inkS, false, Enum.TextXAlignment.Right)
					fr(root, cw * 0.69, y, cw * 0.22, 2, inkS, 0.2)
					local dot = fr(root, cw * 0.69 + cw * 0.22 * math.clamp((row[2] + 3) / 13, 0, 1) - 6, y - 5, 12, 12, ink)
					round(dot)
				end
				tx(root, cw * 0.2, ch * 0.83, cw * 0.6, ch * 0.04, b.layers or "", inkS, false)
			end
		end
	else
		rubber(L.front, L.fc, 1)
		rubber(L.back, L.bc, -1)
	end
	-- 손잡이 무늬: 비스듬한 두 색 띠 + 가는 금속 줄 (손잡이 앞뒤)
	local core = mk("HandleArt", Vector3.new((HW - 2 * RR) * 0.96, HL * 0.97, HT + 0.006), CFrame.new(0, 0, 0), WHITE, Enum.Material.SmoothPlastic)
	core.Transparency = 1
	do
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local cw, ch = math.floor(core.Size.X * PPS), math.floor(core.Size.Y * PPS)
			local sg = surface(core, face, cw, ch)
			local root = fr(sg, 0, 0, cw, ch, b.handle, img("wood") and 1 or 0)
			root.ClipsDescendants = true
			grad(root, ColorSequence.new(shade(b.handle, 0.12), shade(b.handle, -0.2)), nil, 90)
			local band = fr(root, -cw, ch * 0.5, cw * 3, ch * 0.34, b.accent)
			band.Rotation = -32
			grad(band, ColorSequence.new(shade(b.accent, 0.15), shade(b.accent, -0.25)), nil, 90)
			local pin = fr(root, -cw, ch * 0.47, cw * 3, 3, metal)
			pin.Rotation = -32
		end
	end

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

-- 러버 포장 (상점 진열): 브랜드 상자 + 뒤에 비스듬히 러버 한 장
local PALETTE = {
	inverted = { Color3.fromRGB(10, 16, 40), Color3.fromRGB(34, 70, 160), Color3.fromRGB(90, 210, 255) },
	tacky = { Color3.fromRGB(28, 6, 12), Color3.fromRGB(140, 14, 36), Color3.fromRGB(255, 110, 70) },
	short = { Color3.fromRGB(6, 30, 32), Color3.fromRGB(12, 110, 110), Color3.fromRGB(110, 255, 225) },
	long = { Color3.fromRGB(22, 10, 40), Color3.fromRGB(86, 34, 140), Color3.fromRGB(210, 150, 255) },
	anti = { Color3.fromRGB(26, 26, 30), Color3.fromRGB(96, 96, 104), Color3.fromRGB(230, 230, 236) },
	sand = { Color3.fromRGB(64, 50, 32), Color3.fromRGB(160, 128, 86), Color3.fromRGB(255, 232, 175) },
}
local KIND_EN = { inverted = "INVERTED", tacky = "TACKY", short = "SHORT PIPS", long = "LONG PIPS", anti = "ANTI-SPIN", sand = "SANDPAPER" }
function RacketModel.hardness(r: any): number
	return math.clamp(42 + r.speed * 1.4 - (r.kind == "tacky" and 0 or 2) + (r.tier or 1) * 0.5, 35, 55)
end
-- 포장 앞면 그림 (상점 2D 카드 · 3D 상자 둘 다 이걸로). parent 안에 cw × ch 로 그린다
local ART_KEY = { inverted = "packBlue", sand = "packBlue", tacky = "packRed", short = "packGreen", long = "packGreen", anti = "packGreen" }
function RacketModel.paintPack(parent: Instance, rubberId: string, cw: number, ch: number): Frame
	local r = Config.rubber(rubberId)
	local pal = PALETTE[r.kind] or PALETTE.inverted
	local accent = (r.tier or 1) >= 6 and Color3.fromRGB(255, 214, 90) or ((r.tier or 1) == 5 and pal[3]:Lerp(Color3.fromRGB(255, 214, 90), 0.4) or pal[3])
	local root = fr(parent, 0, 0, cw, ch, Color3.new(1, 1, 1))
	root.ClipsDescendants = true
	grad(root, ColorSequence.new(pal[2], pal[1]), nil, 125)
	local rr = rng(r.id)
	local art = img(ART_KEY[r.kind] or "packBlue")
	if art then
		-- 올린 그림: 러버마다 다른 곳을 잘라 쓴다 (같은 그림이어도 상자마다 무늬가 다르다)
		local il = Instance.new("ImageLabel")
		il.BackgroundTransparency = 1
		il.Size = UDim2.fromScale(1, 1)
		il.Image = art
		il.ScaleType = Enum.ScaleType.Crop
		local w = math.floor(560 + rr() * 200)
		il.ImageRectSize = Vector2.new(w, math.floor(w * ch / cw))
		il.ImageRectOffset = Vector2.new(math.floor(rr() * (1024 - w)), math.floor(rr() * math.max(0, 1024 - w * ch / cw)))
		il.Parent = root
		-- 글자가 잘 보이게 위아래를 어둡게
		local shadeTop = fr(root, 0, 0, cw, ch, Color3.new(0, 0, 0))
		grad(shadeTop, nil, NumberSequence.new({ NK(0, 0.25), NK(0.3, 1), NK(0.75, 1), NK(1, 0.2) }), 90)
	end

	-- 무늬: 종류마다 다르게 (그림이 없을 때)
	if art then
		-- 그림이 대신한다
	elseif r.kind == "inverted" or r.kind == "sand" then
		-- 비스듬히 뻗는 빛줄기
		for i = 1, 7 do
			local hgt = ch * (0.015 + rr() * 0.05)
			local f = fr(root, -cw * 0.3, ch * (0.28 + i * 0.065), cw * 1.6, hgt, i % 3 == 0 and Color3.new(1, 1, 1) or accent)
			f.Rotation = -24
			grad(f, nil, NumberSequence.new({ NK(0, 1), NK(0.35, 0.15 + rr() * 0.3), NK(0.75, 0.6), NK(1, 1) }), 0)
		end
	elseif r.kind == "tacky" then
		-- 소용돌이: 점점 작아지며 도는 둥근 네모
		for i = 0, 8 do
			local sz = cw * (0.92 - i * 0.085)
			local f = fr(root, cw / 2 - sz / 2, ch * 0.55 - sz / 2, sz, sz, accent, 1)
			f.Rotation = i * 11
			round(f, UDim.new(0.22, 0))
			local st = Instance.new("UIStroke")
			st.Color = i % 2 == 0 and accent or Color3.new(1, 1, 1)
			st.Thickness = 4 + (8 - i) * 0.6
			st.Transparency = 0.15 + (8 - i) * 0.07
			st.Parent = f
		end
	elseif r.kind == "short" or r.kind == "long" then
		-- 돌기 무늬: 가운데가 진한 점 격자
		local n = r.kind == "short" and 7 or 9
		local gap = cw * 0.86 / n
		for yi = 0, n do
			for xi = 0, n - 1 do
				local px = cw * 0.07 + gap * (xi + 0.5 + (yi % 2) * 0.5)
				local py = ch * 0.3 + gap * yi * 0.86
				local d = math.sqrt(((px - cw / 2) / cw) ^ 2 + ((py - ch * 0.55) / ch) ^ 2)
				if px < cw * 0.95 then
					local ds = gap * (r.kind == "short" and 0.55 or 0.32)
					local dot = fr(root, px - ds / 2, py - ds / 2, ds, ds, accent, math.clamp(d * 2.2, 0.05, 0.9))
					round(dot)
				end
			end
		end
	else
		-- 안티: 가로 띠
		for i = 1, 5 do
			local f = fr(root, 0, ch * (0.3 + i * 0.09), cw, ch * 0.035, accent, 0.3 + i * 0.1)
			local _ = f
		end
	end
	-- 글자: 큰 이름 (흰색 → 강조색) · 종류 · 경도 · 한글 이름 · 상표
	local title = tx(root, cw * 0.07, ch * 0.05, cw * 0.86, ch * 0.13, r.logo or "", Color3.new(1, 1, 1), true, Enum.TextXAlignment.Left)
	grad(title, ColorSequence.new(Color3.new(1, 1, 1), accent), nil, 0)
	local tag = fr(root, cw * 0.07, ch * 0.195, cw * 0.5, ch * 0.045, accent, 0.1)
	round(tag, UDim.new(0, 6))
	tx(tag, 6, 2, cw * 0.5 - 12, ch * 0.045 - 4, KIND_EN[r.kind] or "", pal[1], false, Enum.TextXAlignment.Left)
	tx(root, cw * 0.6, ch * 0.195, cw * 0.33, ch * 0.045, string.format("%.1f°", RacketModel.hardness(r)), Color3.new(1, 1, 1), true, Enum.TextXAlignment.Right)
	local bottom = fr(root, 0, ch * 0.84, cw, ch * 0.16, pal[1], 0.25)
	local _ = bottom
	tx(root, cw * 0.07, ch * 0.865, cw * 0.55, ch * 0.06, r.name or "", Color3.new(1, 1, 1), false, Enum.TextXAlignment.Left)
	local ring = fr(root, cw * 0.66, ch * 0.87, ch * 0.075, ch * 0.075, accent, 1)
	round(ring)
	local st = Instance.new("UIStroke")
	st.Color = accent
	st.Thickness = 4
	st.Parent = ring
	local bn = r.brandName or "PING PRO"
	tx(ring, 0, 0, ch * 0.075, ch * 0.075, string.sub(bn, 1, 1), accent, true)
	tx(root, cw * 0.66 + ch * 0.085, ch * 0.88, cw * 0.3, ch * 0.05, bn, Color3.new(1, 1, 1), true, Enum.TextXAlignment.Left)
	-- 등급 띠 (왼쪽 가장자리)
	fr(root, 0, 0, 8, ch, (Config.Tiers[r.tier or 1] or Config.Tiers[1]).color)
	return root
end

-- 상점 진열용 2D 상품 사진: 비스듬히 선 포장 상자 + 뒤에 삐져나온 러버 한 장 + 바닥 그림자
function RacketModel.packCard(parent: Instance, rubberId: string, colorId: string?, pos: UDim2, size: number): Frame
	local sheetCol = Config.rubberColor(colorId or "red").c
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1
	holder.Position = pos
	holder.Size = UDim2.fromOffset(size, size)
	holder.Parent = parent
	local bw, bh = size * 0.62, size * 0.76
	-- 바닥 그림자
	local sh = fr(holder, size * 0.16, size * 0.86, size * 0.72, size * 0.08, Color3.new(0, 0, 0), 0.55)
	round(sh)
	grad(sh, nil, NumberSequence.new({ NK(0, 1), NK(0.5, 0.2), NK(1, 1) }), 0)
	-- 뒤 러버 한 장 (상자보다 살짝 크고 비스듬히)
	local sheet = fr(holder, size * 0.12, size * 0.13, bw * 1.02, bh * 0.98, sheetCol)
	sheet.Rotation = -7
	round(sheet, UDim.new(0, 3))
	grad(sheet, ColorSequence.new(shade(sheetCol, 0.12), shade(sheetCol, -0.3)), nil, 60)
	local rubImg = img("rubber")
	if rubImg then
		local il = Instance.new("ImageLabel")
		il.BackgroundTransparency = 1
		il.Size = UDim2.fromScale(1, 1)
		il.Image = rubImg
		il.ImageColor3 = sheetCol
		il.ImageTransparency = 0.35
		il.Parent = sheet
	end
	-- 상자
	local box = fr(holder, size * 0.27, size * 0.07, bw, bh, Color3.new(0, 0, 0), 1)
	box.Rotation = 4
	box.ClipsDescendants = true
	RacketModel.paintPack(box, rubberId, bw, bh)
	-- 비닐 반사 (위에서 비스듬히)
	local gl = fr(box, 0, 0, bw, bh, Color3.new(1, 1, 1))
	grad(gl, nil, NumberSequence.new({ NK(0, 0.72), NK(0.32, 1), NK(0.6, 1), NK(0.62, 0.88), NK(0.66, 1), NK(1, 1) }), 30)
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.new(0, 0, 0)
	edge.Transparency = 0.6
	edge.Thickness = 1
	edge.Parent = box
	return holder
end

return RacketModel
