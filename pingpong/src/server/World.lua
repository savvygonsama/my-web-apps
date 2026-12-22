--!strict
-- 탁구장 밖 동네 (오픈 월드 1단계): 탁구장 앞 골목길 한 블록
--   World.build(부모 폴더, 기준점) → 동네 Model.   World.doors(탁구장 Model) → 가까이 가면 유리문이 옆으로 열린다
-- 분위기: 해 질 녘의 낡은 동네. 2 ~ 4층 상가 · 셔터 내린 가게 · 전봇대와 전깃줄 · 가로등 · 네온 간판 조금
--   좌표는 탁구장 기준 (Config.CLUB). 탁구장 정문은 z = z1 쪽, 길은 그 앞으로 지나간다
--   글씨는 전부 영어 (한글은 손글씨 · 간판 글꼴이 안 된다). 가게 이름은 다 지어낸 것
--   브랜드 매장 8곳 (Config.Brands): 문 앞에서 "들어가기" → 그 브랜드 물건만 파는 상점이 열린다. 서버는 매장 앞에서만 팔아 준다
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local World = {}

local W = Color3.fromRGB
local PRINT = Enum.Font.Oswald
local MARKER = Enum.Font.PermanentMarker
local HAND = Enum.Font.PatrickHand
local PINK, CYAN, WARM = W(255, 64, 170), W(70, 225, 255), W(255, 196, 120)

function World.build(parent: Instance, origin: Vector3): Model
	local C = Config.CLUB
	local X0, X1, Z1 = C.x0, C.x1, C.z1
	local cx = (X0 + X1) / 2
	local m = Instance.new("Model")
	m.Name = "Town"
	local rnd = Random.new(52)

	local function p(props: { [string]: any }): BasePart
		local q = Instance.new(props.Class or "Part") :: BasePart
		q.Anchored = true
		q.TopSurface = Enum.SurfaceType.Smooth
		q.BottomSurface = Enum.SurfaceType.Smooth
		q.Material = Enum.Material.SmoothPlastic
		for k, v in pairs(props) do
			if k ~= "Class" and k ~= "Position" and k ~= "CFrame" then
				(q :: any)[k] = v
			end
		end
		if props.CFrame then
			q.CFrame = CFrame.new(origin) * props.CFrame
		else
			q.CFrame = CFrame.new(origin + (props.Position or Vector3.zero))
		end
		q.Parent = m
		return q
	end
	local function write(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font, opts: { [string]: any }?)
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 1
		sg.Parent = part
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.9, 0.8)
		t.Position = UDim2.fromScale(0.05, 0.1)
		t.Font = font
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = color
		t.TextTransparency = (opts and opts.fade) or 0.05
		t.Rotation = (opts and opts.rot) or 0
		if opts and opts.neon then
			sg.LightInfluence = 0
			sg.Brightness = 2.5
		end
		t.Parent = sg
		return t
	end
	local function light(part: BasePart, face: Enum.NormalId, range: number, bright: number, col: Color3, angle: number?)
		local sl = Instance.new("SurfaceLight")
		sl.Face = face
		sl.Range = range
		sl.Brightness = bright
		sl.Angle = angle or 90
		sl.Color = col
		sl.Shadows = false
		sl.Parent = part
	end

	-- ── 큰 틀: 길 양쪽 끝 · 건너편 건물 줄 ──
	local XE = 170 -- 동네 좌우 끝 (보이지 않는 벽)
	local SW1 = Z1 + 25 -- 탁구장 쪽 인도 끝 (= 연석)
	local ROAD = 26
	local SW2 = SW1 + ROAD -- 건너편 인도 시작
	local FRONT = SW2 + 12 -- 건너편 건물 앞면

	-- 땅 (모든 것 아래)
	p({ Name = "Ground", Size = Vector3.new(XE * 2 + 20, 1, 340), Position = Vector3.new(cx, -1.1, Z1 - 60), Color = W(70, 68, 64), Material = Enum.Material.Ground })
	-- 탁구장 쪽 인도 (탁구장 바로 앞은 Club 이 깔았다: x0-10 ~ x1+10) → 양옆으로 늘린다
	for sx = -1, 1, 2 do
		local a, b = sx < 0 and -XE or X1 + 10, sx < 0 and X0 - 10 or XE
		p({ Name = "Sidewalk", Size = Vector3.new(b - a, 0.6, 24), Position = Vector3.new((a + b) / 2, -0.3, Z1 + 13), Color = W(150, 150, 146), Material = Enum.Material.Concrete })
	end
	p({ Name = "Curb", Size = Vector3.new(XE * 2, 0.62, 0.6), Position = Vector3.new(cx, -0.3, SW1 - 0.3), Color = W(176, 174, 168), Material = Enum.Material.Concrete })
	-- 찻길 (연석보다 조금 낮게)
	p({ Name = "Road", Size = Vector3.new(XE * 2, 0.35, ROAD), Position = Vector3.new(cx, -0.43, SW1 + ROAD / 2), Color = W(54, 54, 58), Material = Enum.Material.Asphalt })
	local mid = SW1 + ROAD / 2
	for x = -XE + 4, XE - 4, 12 do
		p({ Name = "LaneDash", Size = Vector3.new(6, 0.02, 0.35), Position = Vector3.new(x, -0.25, mid), Color = W(214, 180, 60), CanCollide = false, Transparency = 0.15 })
	end
	for sz = -1, 1, 2 do
		p({ Name = "EdgeLine", Size = Vector3.new(XE * 2, 0.02, 0.3), Position = Vector3.new(cx, -0.25, mid + sz * (ROAD / 2 - 1.2)), Color = W(220, 220, 214), CanCollide = false, Transparency = 0.3 })
	end
	-- 탁구장 문 앞 횡단보도
	for x = cx - 9, cx + 9, 3 do
		p({ Name = "Crosswalk", Size = Vector3.new(1.7, 0.02, ROAD - 3), Position = Vector3.new(x, -0.245, mid), Color = W(226, 224, 216), CanCollide = false, Transparency = 0.12 })
	end
	p({ Name = "Manhole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 3, 3), CFrame = CFrame.new(cx + 30, -0.24, mid - 5) * CFrame.Angles(0, 0, math.rad(90)), Color = W(40, 40, 42), Material = Enum.Material.DiamondPlate, CanCollide = false })
	-- 건너편 인도 + 연석
	p({ Name = "Sidewalk", Size = Vector3.new(XE * 2, 0.6, FRONT - SW2), Position = Vector3.new(cx, -0.3, (SW2 + FRONT) / 2), Color = W(144, 142, 138), Material = Enum.Material.Concrete })
	p({ Name = "Curb", Size = Vector3.new(XE * 2, 0.62, 0.6), Position = Vector3.new(cx, -0.3, SW2 + 0.3), Color = W(176, 174, 168), Material = Enum.Material.Concrete })
	-- 끝: 보이지 않는 벽 (길 양끝)
	for sx = -1, 1, 2 do
		p({ Name = "Edge", Size = Vector3.new(1, 60, FRONT - Z1 + 4), Position = Vector3.new(sx * XE, 30, (Z1 + FRONT) / 2), Transparency = 1, CanCollide = true, CastShadow = false })
	end

	-- ── 탁구장 겉모습: 낡은 벽돌 앞면 (문 자리 · 간판은 비운다) ──
	local DOOR, H = 7, C.h
	local brick = W(118, 74, 60)
	local fz = Z1 + 0.15
	for sx = -1, 1, 2 do
		local a, b = sx < 0 and X0 or cx + DOOR / 2, sx < 0 and cx - DOOR / 2 or X1
		p({ Name = "ClubFacade", Size = Vector3.new(b - a, H + 2, 0.3), Position = Vector3.new((a + b) / 2, (H + 2) / 2, fz), Color = brick, Material = Enum.Material.Brick })
	end
	p({ Name = "ClubFacade", Size = Vector3.new(DOOR, H + 2 - 8, 0.3), Position = Vector3.new(cx, 8 + (H + 2 - 8) / 2, fz), Color = brick, Material = Enum.Material.Brick })
	p({ Name = "Parapet", Size = Vector3.new(X1 - X0 + 1, 0.6, 1.2), Position = Vector3.new(cx, H + 2.3, Z1 - 0.2), Color = W(96, 92, 86), Material = Enum.Material.Concrete })
	-- 문 위 차양 (줄무늬 천)
	p({ Name = "Awning", Size = Vector3.new(DOOR + 3, 0.2, 3), CFrame = CFrame.new(cx, 8.6, Z1 + 1.6) * CFrame.Angles(math.rad(18), 0, 0), Color = W(40, 70, 64), Material = Enum.Material.Fabric })
	-- 셔터 상자 · 에어컨 실외기 · 가스 계량기
	p({ Name = "ACUnit", Size = Vector3.new(3, 2.4, 1.2), Position = Vector3.new(cx - 18, 1.2, Z1 + 0.9), Color = W(206, 204, 196), Material = Enum.Material.Metal })
	p({ Name = "ACGrill", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.8, 1.8), CFrame = CFrame.new(cx - 18.4, 1.2, Z1 + 1.53) * CFrame.Angles(0, math.rad(90), 0), Color = W(60, 60, 62), Material = Enum.Material.DiamondPlate })
	p({ Name = "Meter", Size = Vector3.new(1, 1.4, 0.6), Position = Vector3.new(cx + 12, 4, Z1 + 0.6), Color = W(180, 176, 160), Material = Enum.Material.Metal })

	-- ── 건물 하나: 몸통 · 층마다 창 (몇 개는 불이 켜짐) · 1층 가게 · 옥상 물탱크 ──
	--   face = 길 쪽 (z 방향 +1 이면 탁구장 쪽 줄, -1 이면 건너편 줄)
	type Shop = { kind: string, name: string?, col: Color3?, neon: boolean?, font: Enum.Font?, brand: string? }
	-- 브랜드 매장 문 앞: 보이지 않는 판 + "들어가기" (손님 화면에서 그 브랜드 상점이 열린다)
	local function brandDoor(brandId: string, x: number, zFront: number, face: number)
		local b = Config.Brands[brandId]
		local door = p({ Name = "BrandDoor", Size = Vector3.new(6, 7, 2), Position = Vector3.new(x, 3.5, zFront + face * 1.4), Transparency = 1, CanCollide = false, CastShadow = false })
		door.CanQuery = false
		door.CanTouch = false
		door:SetAttribute("BrandStore", brandId)
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "들어가기"
		pr.ObjectText = b.name
		pr.HoldDuration = 0
		pr.MaxActivationDistance = 12
		pr.RequiresLineOfSight = false
		pr.Parent = door
	end
	local function building(xa: number, xb: number, zFront: number, depth: number, height: number, face: number, col: Color3, shop: Shop)
		local w = xb - xa
		local x = (xa + xb) / 2
		local zc = zFront - face * depth / 2
		p({ Name = "Building", Size = Vector3.new(w, height, depth), Position = Vector3.new(x, height / 2, zc), Color = col, Material = height > 26 and Enum.Material.Concrete or Enum.Material.Brick })
		-- 처마 띠 · 옥상 난간
		p({ Name = "Cornice", Size = Vector3.new(w + 0.4, 0.6, 0.8), Position = Vector3.new(x, height - 0.3, zFront + face * 0.3), Color = col:Lerp(W(30, 30, 30), 0.25), Material = Enum.Material.Concrete })
		local zf = zFront + face * 0.12
		-- 위층 창문
		local cols = math.max(1, math.floor((w - 4) / 6))
		local gap = (w - cols * 3) / (cols + 1)
		for fl = 1, math.floor((height - 10) / 8) do
			local y = 10 + (fl - 1) * 8 + 2.5
			for i = 1, cols do
				local wx = xa + gap * i + 3 * (i - 0.5)
				local lit = rnd:NextNumber() < 0.32
				local win = p({ Name = lit and "WinLit" or "Window", Size = Vector3.new(3, 3.6, 0.2), Position = Vector3.new(wx, y, zf), Color = lit and W(255, 206, 140) or W(42, 48, 56),
					Material = lit and Enum.Material.Neon or Enum.Material.Glass, Transparency = lit and 0.35 or 0.1, CanCollide = false, CastShadow = false })
				local _ = win
				p({ Name = "Sill", Size = Vector3.new(3.4, 0.25, 0.5), Position = Vector3.new(wx, y - 1.95, zFront + face * 0.25), Color = W(150, 146, 138), Material = Enum.Material.Concrete, CanCollide = false })
				if rnd:NextNumber() < 0.18 then -- 창 밑 에어컨
					p({ Name = "ACUnit", Size = Vector3.new(2.2, 1.6, 1.2), Position = Vector3.new(wx, y - 3, zFront + face * 0.6), Color = W(200, 198, 190), Material = Enum.Material.Metal, CanCollide = false })
				end
			end
		end
		-- 옥상: 물탱크 · 안테나
		if rnd:NextNumber() < 0.7 then
			local tx = x + rnd:NextNumber(-w / 4, w / 4)
			p({ Name = "TankLeg", Size = Vector3.new(3, 2, 3), Position = Vector3.new(tx, height + 1, zc), Color = W(90, 90, 92), Material = Enum.Material.Metal })
			p({ Name = "WaterTank", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, 4, 4), CFrame = CFrame.new(tx, height + 4, zc) * CFrame.Angles(0, 0, math.rad(90)), Color = W(70, 110, 150), Material = Enum.Material.Plastic })
		end
		p({ Name = "Antenna", Size = Vector3.new(0.15, 5, 0.15), Position = Vector3.new(x - w / 3, height + 2.5, zc), Color = W(60, 60, 62), Material = Enum.Material.Metal, CanCollide = false })
		-- 1층 가게
		local sw = math.min(w - 3, 20)
		if shop.kind == "brand" and shop.brand then
			-- 브랜드 매장: 브랜드 색 기둥 · 환한 진열창 · 진열대 · 세로 깃발 · 네온 간판 + 한 줄 소개
			local b = Config.Brands[shop.brand]
			local bc = b.c
			local glass = p({ Name = "ShopGlass", Size = Vector3.new(sw, 6, 0.2), Position = Vector3.new(x, 3.5, zf), Color = W(255, 240, 220), Material = Enum.Material.Neon, Transparency = 0.6, CanCollide = true, CastShadow = false })
			light(glass, face > 0 and Enum.NormalId.Back or Enum.NormalId.Front, 20, 1.8, bc:Lerp(W(255, 255, 255), 0.6), 120)
			for sx = -1, 1, 2 do
				p({ Name = "BrandPillar", Size = Vector3.new(0.8, 7.4, 0.6), Position = Vector3.new(x + sx * (sw / 2 + 0.4), 3.7, zFront + face * 0.3), Color = bc:Lerp(W(20, 20, 20), 0.35), Material = Enum.Material.SmoothPlastic })
			end
			p({ Name = "BrandBand", Size = Vector3.new(sw + 1.6, 0.35, 0.5), Position = Vector3.new(x, 7.2, zFront + face * 0.3), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
			-- 진열대 (창 안쪽): 받침 + 브랜드 색 상자 셋
			for k = -1, 1 do
				p({ Name = "Display", Size = Vector3.new(2.2, 1.6 + (k + 1) * 0.5, 1.6), Position = Vector3.new(x + k * (sw / 4), 0.8 + (k + 1) * 0.25, zFront - face * 1.2), Color = W(30, 30, 32), Material = Enum.Material.SmoothPlastic })
				p({ Name = "DisplayBox", Size = Vector3.new(1.4, 1.2, 1), Position = Vector3.new(x + k * (sw / 4), 2.2 + (k + 1) * 0.5, zFront - face * 1.2), Color = k == 0 and bc or bc:Lerp(W(240, 240, 240), 0.5), Material = Enum.Material.SmoothPlastic })
			end
			-- 세로 깃발 (가게 옆 기둥에 매달림)
			local flag = p({ Name = "BrandFlag", Size = Vector3.new(0.1, 7, 2.4), Position = Vector3.new(x + sw / 2 + 2.2, 12, zFront + face * 1.6), Color = bc:Lerp(W(20, 20, 20), 0.2), Material = Enum.Material.Fabric, CanCollide = false })
			p({ Name = "FlagArm", Size = Vector3.new(0.15, 0.15, 3), Position = Vector3.new(x + sw / 2 + 2.2, 15.6, zFront + face * 1.5), Color = W(60, 60, 62), Material = Enum.Material.Metal, CanCollide = false })
			for _, fc in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
				local t = write(flag, fc, b.name, W(250, 250, 246), PRINT)
				t.Rotation = 90
				t.Size = UDim2.fromScale(3, 0.32)
				t.Position = UDim2.fromScale(-1, 0.34)
			end
			-- 간판 (브랜드 글꼴 · 색 네온) + 아래 한 줄 소개
			local sign = p({ Name = "ShopSign", Size = Vector3.new(math.min(w - 2, 20), 2.8, 0.4), Position = Vector3.new(x, 9, zFront + face * 0.35), Color = W(16, 16, 18), Material = Enum.Material.Metal })
			local fnt = (Enum.Font :: any)[b.font] or PRINT
			write(sign, face > 0 and Enum.NormalId.Back or Enum.NormalId.Front, b.name, bc, fnt, { neon = true, fade = 0 })
			local tagP = p({ Name = "BrandTag", Size = Vector3.new(math.min(w - 2, 20), 0.8, 0.2), Position = Vector3.new(x, 7.75, zFront + face * 0.55), Color = W(16, 16, 18), Material = Enum.Material.Metal, CanCollide = false })
			write(tagP, face > 0 and Enum.NormalId.Back or Enum.NormalId.Front, "OFFICIAL STORE", W(220, 216, 206), PRINT)
			brandDoor(shop.brand, x, zFront, face)
		elseif shop.kind == "shutter" then
			-- 셔터 내린 가게 (낡은 철판 + 손글씨 종이)
			p({ Name = "Shutter", Size = Vector3.new(sw, 7, 0.25), Position = Vector3.new(x, 3.5, zf), Color = W(140, 140, 136), Material = Enum.Material.CorrodedMetal })
			for k = 0, 13 do
				p({ Name = "Rib", Size = Vector3.new(sw, 0.08, 0.1), Position = Vector3.new(x, 0.4 + k * 0.5, zFront + face * 0.28), Color = W(110, 110, 106), Material = Enum.Material.Metal, CanCollide = false })
			end
			p({ Name = "ShutterBox", Size = Vector3.new(sw + 0.6, 1, 1), Position = Vector3.new(x, 7.5, zFront + face * 0.5), Color = W(90, 90, 88), Material = Enum.Material.Metal })
			if shop.name then
				local note = p({ Name = "Note", Size = Vector3.new(3, 2, 0.05), CFrame = CFrame.new(x + 3, 4.2, zFront + face * 0.32) * CFrame.Angles(0, face > 0 and 0 or math.pi, math.rad(rnd:NextNumber(-4, 4))), Color = W(242, 236, 218), CanCollide = false })
				write(note, Enum.NormalId.Back, shop.name, W(40, 40, 46), HAND)
			end
		else
			-- 불 켜진 가게: 유리창 + 안쪽 빛 + 간판
			local glass = p({ Name = "ShopGlass", Size = Vector3.new(sw, 6, 0.2), Position = Vector3.new(x, 3.5, zf), Color = W(255, 230, 190), Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = true, CastShadow = false })
			light(glass, face > 0 and Enum.NormalId.Back or Enum.NormalId.Front, 18, 1.4, W(255, 226, 180), 120)
			p({ Name = "ShopFrame", Size = Vector3.new(sw + 0.4, 0.4, 0.4), Position = Vector3.new(x, 6.7, zFront + face * 0.2), Color = W(40, 40, 42), Material = Enum.Material.Metal })
			p({ Name = "ShopDoorBar", Size = Vector3.new(0.3, 6, 0.35), Position = Vector3.new(x + sw / 4, 3.5, zFront + face * 0.2), Color = W(40, 40, 42), Material = Enum.Material.Metal, CanCollide = false })
		end
		if shop.kind == "shop" and shop.name then
			local sign = p({ Name = "ShopSign", Size = Vector3.new(math.min(w - 2, 18), 2.4, 0.4), Position = Vector3.new(x, 8.6, zFront + face * 0.35), Color = W(22, 22, 26), Material = Enum.Material.Metal })
			write(sign, face > 0 and Enum.NormalId.Back or Enum.NormalId.Front, shop.name, shop.col or WARM, shop.font or PRINT, { neon = shop.neon == true, fade = 0 })
		end
	end

	-- 탁구장 쪽 줄 (탁구장 양옆, 정문 앞면 z = z1 에 맞춘다)
	building(X1, X1 + 34, Z1, 60, 26, 1, W(150, 136, 118), { kind = "shop", name = "CORNER MART 24", col = CYAN, neon = true })
	building(X1 + 34, X1 + 64, Z1, 60, 34, 1, W(132, 128, 122), { kind = "brand", brand = "hopstep" })
	building(X1 + 64, XE + 1, Z1, 60, 22, 1, W(124, 92, 78), { kind = "brand", brand = "backcourt" })
	building(X0 - 30, X0, Z1, 60, 30, 1, W(120, 112, 104), { kind = "shop", name = "NOODLE BAR", col = WARM, neon = true, font = MARKER })
	building(X0 - 62, X0 - 30, Z1, 60, 22, 1, W(140, 106, 86), { kind = "brand", brand = "dongne" })
	building(-XE - 1, X0 - 62, Z1, 60, 28, 1, W(110, 108, 106), { kind = "brand", brand = "glitch" })
	-- 건너편 줄
	local across = {
		{ -XE - 1, -122, 30, W(126, 120, 112), { kind = "brand", brand = "surge" } },
		{ -122, -90, 22, W(150, 120, 96), { kind = "shutter", name = "back in 10 min" } },
		{ -90, -52, 40, W(112, 112, 116), { kind = "shop", name = "KARAOKE", col = PINK, neon = true, font = MARKER } },
		{ -52, -18, 26, W(140, 128, 110), { kind = "brand", brand = "mochi" } },
		{ -18, 18, 34, W(118, 98, 84), { kind = "shop", name = "PC ROOM", col = CYAN, neon = true } },
		{ 18, 52, 22, W(134, 132, 128), { kind = "brand", brand = "moku" } },
		{ 52, 92, 44, W(104, 102, 100), { kind = "brand", brand = "kairo" } },
		{ 92, 128, 26, W(146, 118, 98), { kind = "shop", name = "BOOKS", col = W(236, 232, 220) } },
		{ 128, XE + 1, 32, W(120, 116, 110), { kind = "shutter" } },
	}
	for _, b in ipairs(across) do
		local e = b :: { any }
		building(e[1], e[2], FRONT, 40, e[3], -1, e[4], e[5])
	end

	-- ── 가로등 (해 질 녘이라 켜져 있다) ──
	local function streetLamp(x: number, z: number, dir: number)
		p({ Name = "LampPole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(14, 0.5, 0.5), CFrame = CFrame.new(x, 7, z) * CFrame.Angles(0, 0, math.rad(90)), Color = W(70, 74, 72), Material = Enum.Material.Metal })
		p({ Name = "LampArm", Size = Vector3.new(0.3, 0.3, 4), Position = Vector3.new(x, 13.8, z + dir * 2), Color = W(70, 74, 72), Material = Enum.Material.Metal, CanCollide = false })
		p({ Name = "LampHead", Size = Vector3.new(1.4, 0.5, 2.2), Position = Vector3.new(x, 13.6, z + dir * 3.8), Color = W(60, 62, 60), Material = Enum.Material.Metal, CanCollide = false })
		local bulb = p({ Name = "LampBulb", Size = Vector3.new(1.1, 0.12, 1.8), Position = Vector3.new(x, 13.3, z + dir * 3.8), Color = W(255, 214, 150), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		light(bulb, Enum.NormalId.Bottom, 28, 1.6, W(255, 206, 140), 110)
	end
	for x = -XE + 15, XE - 10, 34 do
		if math.abs(x - cx) > 10 then
			streetLamp(x, SW1 - 1.5, 1)
		end
		streetLamp(x + 17, SW2 + 1.5, -1)
	end

	-- ── 전봇대 + 전깃줄 (탁구장 쪽 인도) ──
	local poles: { Vector3 } = {}
	for x = -XE + 6, XE - 6, 40 do
		local pz = SW1 - 3.2
		p({ Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(22, 0.9, 0.9), CFrame = CFrame.new(x, 11, pz) * CFrame.Angles(0, 0, math.rad(90)), Color = W(150, 146, 136), Material = Enum.Material.Concrete })
		p({ Name = "CrossArm", Size = Vector3.new(0.4, 0.4, 5), Position = Vector3.new(x, 20.5, pz), Color = W(70, 66, 60), Material = Enum.Material.Wood, CanCollide = false })
		p({ Name = "Transformer", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.2, 1.6, 1.6), CFrame = CFrame.new(x + 1, 17, pz) * CFrame.Angles(0, 0, math.rad(90)), Color = W(120, 124, 120), Material = Enum.Material.Metal, CanCollide = false })
		-- 붙인 전단지
		local fl = p({ Name = "Flyer", Size = Vector3.new(1.2, 1.6, 0.04), Position = Vector3.new(x, 5, pz - 0.47), Color = W(244, 238, 222), CanCollide = false })
		write(fl, Enum.NormalId.Back, "LOST CAT\n555-0199", W(40, 40, 46), HAND)
		table.insert(poles, Vector3.new(x, 20.5, pz))
	end
	for i = 1, #poles - 1 do
		local a, b = poles[i], poles[i + 1]
		for k = -1, 1 do
			local pa, pb = a + Vector3.new(0, 0, k * 2), b + Vector3.new(0, 0, k * 2)
			local midP = (pa + pb) / 2 - Vector3.new(0, 1.2, 0) -- 살짝 처진다: 두 토막으로
			for _, seg in ipairs({ { pa, midP }, { midP, pb } }) do
				local s0, s1 = seg[1], seg[2]
				p({ Name = "Wire", Size = Vector3.new(0.07, 0.07, (s1 - s0).Magnitude), CFrame = CFrame.lookAt((s0 + s1) / 2, s1), Color = W(24, 24, 26), CanCollide = false, CastShadow = false })
			end
		end
	end

	-- ── 소품: 버스 정류장 · 주차된 차 · 스쿠터 · 쓰레기봉투 · 화분 나무 · 고깔 ──
	do -- 버스 정류장 (건너편)
		local bx, bz = cx + 110, SW2 + 6
		p({ Name = "ShelterRoof", Size = Vector3.new(10, 0.3, 4), Position = Vector3.new(bx, 8, bz), Color = W(60, 64, 66), Material = Enum.Material.Metal })
		p({ Name = "ShelterBack", Size = Vector3.new(10, 6, 0.15), Position = Vector3.new(bx, 4.2, bz + 1.8), Color = W(180, 200, 205), Material = Enum.Material.Glass, Transparency = 0.6 })
		for sx = -1, 1, 2 do
			p({ Name = "ShelterPost", Size = Vector3.new(0.3, 8, 0.3), Position = Vector3.new(bx + sx * 4.8, 4, bz + 1.8), Color = W(60, 64, 66), Material = Enum.Material.Metal })
		end
		p({ Name = "Bench", Size = Vector3.new(7, 0.3, 1.4), Position = Vector3.new(bx, 1.6, bz + 1), Color = W(150, 110, 70), Material = Enum.Material.Wood })
		local sign = p({ Name = "BusSign", Size = Vector3.new(2.2, 1.4, 0.2), Position = Vector3.new(bx - 6.5, 9, bz - 1.5), Color = W(30, 90, 160), Material = Enum.Material.Metal })
		write(sign, Enum.NormalId.Front, "BUS 52", W(255, 255, 255), PRINT)
		p({ Name = "BusPole", Size = Vector3.new(0.2, 9, 0.2), Position = Vector3.new(bx - 6.5, 4.5, bz - 1.5), Color = W(90, 90, 92), Material = Enum.Material.Metal })
	end
	local function car(x: number, z: number, col: Color3, yaw: number)
		local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
		p({ Name = "CarBody", Size = Vector3.new(6.4, 1.8, 12), CFrame = base * CFrame.new(0, 1.7, 0), Color = col, Material = Enum.Material.Metal })
		p({ Name = "CarCabin", Size = Vector3.new(5.6, 1.7, 6.4), CFrame = base * CFrame.new(0, 3.45, -0.4), Color = W(36, 42, 48), Material = Enum.Material.Glass, Transparency = 0.15 })
		p({ Name = "CarRoof", Size = Vector3.new(5.4, 0.2, 5.4), CFrame = base * CFrame.new(0, 4.35, -0.6), Color = col, Material = Enum.Material.Metal })
		for _, w in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			p({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 2, 2), CFrame = base * CFrame.new(w[1] * 3, 1, w[2] * 3.8), Color = W(26, 26, 28), Material = Enum.Material.Rubber })
		end
		for sx = -1, 1, 2 do
			p({ Name = "TailLight", Size = Vector3.new(1, 0.4, 0.1), CFrame = base * CFrame.new(sx * 2.4, 2.1, 6.02), Color = W(200, 40, 40), Material = Enum.Material.Neon, CanCollide = false })
			p({ Name = "HeadLight", Size = Vector3.new(1, 0.4, 0.1), CFrame = base * CFrame.new(sx * 2.4, 2.1, -6.02), Color = W(240, 236, 210), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		end
	end
	car(cx - 42, SW1 + 4, W(150, 60, 54), 90)
	car(cx + 140, SW2 - 4, W(190, 190, 184), -90)
	do -- 탁구장 앞 스쿠터
		local sx, sz = cx + 13, Z1 + 6
		p({ Name = "ScooterBody", Size = Vector3.new(1.2, 1.6, 4), Position = Vector3.new(sx, 1.6, sz), Color = W(90, 150, 140), Material = Enum.Material.SmoothPlastic })
		p({ Name = "ScooterSeat", Size = Vector3.new(1.1, 0.4, 1.8), Position = Vector3.new(sx, 2.6, sz + 0.6), Color = W(30, 28, 26), Material = Enum.Material.Leather })
		p({ Name = "ScooterBar", Size = Vector3.new(2, 0.2, 0.2), Position = Vector3.new(sx, 3.6, sz - 1.8), Color = W(40, 40, 42), Material = Enum.Material.Metal })
		for k = -1, 1, 2 do
			p({ Name = "ScooterWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.4, 1.4), CFrame = CFrame.new(sx, 0.7, sz + k * 1.6), Color = W(26, 26, 28), Material = Enum.Material.Rubber })
		end
	end
	for i = 1, 5 do -- 쓰레기봉투 (편의점 옆)
		p({ Name = "TrashBag", Shape = Enum.PartType.Ball, Size = Vector3.new(2.2, 2.2, 2.2) * rnd:NextNumber(0.8, 1.1), Position = Vector3.new(X1 + 2 + i * 1.6, 0.9, Z1 + 1.8 + (i % 2) * 1.2), Color = W(28, 28, 30), Material = Enum.Material.Plastic })
	end
	for _, x in ipairs({ cx - 106, cx - 70, cx + 2, cx + 150 }) do -- 건너편 화분 나무 (매장 앞은 비운다)
		p({ Name = "Planter", Size = Vector3.new(3.6, 1.6, 3.6), Position = Vector3.new(x, 0.8, SW2 + 3), Color = W(120, 118, 112), Material = Enum.Material.Concrete })
		p({ Name = "Trunk", Size = Vector3.new(0.7, 7, 0.7), Position = Vector3.new(x, 5, SW2 + 3), Color = W(88, 66, 48), Material = Enum.Material.Wood })
		p({ Name = "Leaves", Size = Vector3.new(5, 3.6, 5), Position = Vector3.new(x, 9.5, SW2 + 3), Color = W(76, 110, 62), Material = Enum.Material.Grass, CanCollide = false })
		p({ Name = "Leaves", Size = Vector3.new(3.4, 2.6, 3.4), Position = Vector3.new(x + 0.4, 12, SW2 + 3.2), Color = W(90, 124, 70), Material = Enum.Material.Grass, CanCollide = false })
	end
	for i = 0, 1 do -- 고깔 (맨홀 옆)
		local x = cx + 27 + i * 2.5
		p({ Name = "Cone", Size = Vector3.new(1.2, 0.2, 1.2), Position = Vector3.new(x, -0.15, mid - 5), Color = W(230, 110, 30), Material = Enum.Material.Plastic })
		p({ Name = "Cone", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 0.7, 0.7), CFrame = CFrame.new(x, 0.75, mid - 5) * CFrame.Angles(0, 0, math.rad(90)), Color = W(240, 120, 36), Material = Enum.Material.Plastic })
	end

	-- 해 질 녘: 하늘은 노을, 가로등 · 간판 불이 켜져 있다 (실내는 천장이 막아 그대로)
	local L = game:GetService("Lighting")
	L.ClockTime = 17.9
	L.GeographicLatitude = 37

	m.Parent = parent
	return m
end

-- 탁구장 유리문: 누가 가까이 오면 양옆으로 열리고, 멀어지면 닫힌다 (문은 부딪히지 않는다)
function World.doors(club: Model, origin: Vector3)
	local Players = game:GetService("Players")
	local TweenService = game:GetService("TweenService")
	local C = Config.CLUB
	local cx = (C.x0 + C.x1) / 2
	local center = origin + Vector3.new(cx, 4, C.z1)
	local groups: { { parts: { BasePart }, home: { CFrame }, dx: number } } = {}
	for sx = -1, 1, 2 do
		local g = { parts = {} :: { BasePart }, home = {} :: { CFrame }, dx = sx * 3.2 }
		for _, d in ipairs(club:GetDescendants()) do
			if d:IsA("BasePart") then
				local rel = d.Position - origin
				local inX = sx < 0 and (rel.X > cx - 3.6 and rel.X < cx) or (rel.X >= cx and rel.X < cx + 3.6)
				if inX and rel.Y < 8.5 and rel.Z > C.z1 - 1.2 and rel.Z < C.z1 and d.Name ~= "Lintel" then
					d.CanCollide = false
					table.insert(g.parts, d)
					table.insert(g.home, d.CFrame)
				end
			end
		end
		table.insert(groups, g)
	end
	local open = false
	task.spawn(function()
		while true do
			task.wait(0.15)
			local near = false
			for _, pl in ipairs(Players:GetPlayers()) do
				local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") and (r.Position - center).Magnitude < 11 then
					near = true
					break
				end
			end
			if near ~= open then
				open = near
				for _, g in ipairs(groups) do
					for i, prt in ipairs(g.parts) do
						local goal = open and (g.home[i] + Vector3.new(g.dx, 0, 0)) or g.home[i]
						TweenService:Create(prt, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal }):Play()
					end
				end
			end
		end
	end)
end

return World
