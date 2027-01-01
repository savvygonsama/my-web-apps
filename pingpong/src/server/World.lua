--!strict
-- 탁구장 밖 동네 (오픈 월드 1단계): 탁구장 앞 골목길 한 블록
--   World.build(부모 폴더, 기준점) → 동네 Model.   World.doors(탁구장 Model) → 가까이 가면 유리문이 옆으로 열린다
-- 분위기: 해 질 녘의 낡은 동네. 2 ~ 4층 상가 · 셔터 내린 가게 · 전봇대와 전깃줄 · 가로등 · 네온 간판 조금
--   좌표는 탁구장 기준 (Config.CLUB). 탁구장 정문은 z = z1 쪽, 길은 그 앞으로 지나간다
--   글씨는 전부 영어 (한글은 손글씨 · 간판 글꼴이 안 된다). 가게 이름은 다 지어낸 것
--   브랜드 매장 9곳 (Config.Brands): 걸어 들어갈 수 있다. 벽에 그 브랜드 라켓 · 러버 · 신발이 전부 진열 (이름표 · 가격)
--   문 앞에서 "들어가기" → 그 브랜드 물건만 파는 상점이 열린다. 서버는 매장 근처에서만 팔아 준다
--   계산대 뒤에 점원 (PingServer 가 ClerkSpot 자리에 세운다)
--   길 오른쪽 끝은 작은 공원 (야외 탁구대 · 벤치 · 나무)
local RS = game:GetService("ReplicatedStorage")
local Config = require(RS:WaitForChild("Config"))
local RacketModel = require(RS:WaitForChild("RacketModel"))
local ShoeModel = require(RS:WaitForChild("ShoeModel"))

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
	local XE = 330 -- 동네 좌우 끝 (보이지 않는 벽)
	local SW1 = Z1 + 25 -- 탁구장 쪽 인도 끝 (= 연석)
	local ROAD = 26
	local SW2 = SW1 + ROAD -- 건너편 인도 시작
	local FRONT = SW2 + 12 -- 건너편 건물 앞면

	-- 땅 (모든 것 아래)
	p({ Name = "Ground", Size = Vector3.new(XE * 2 + 20, 1, 420), Position = Vector3.new(cx, -1.1, Z1 - 20), Color = W(70, 68, 64), Material = Enum.Material.Ground })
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
	-- 오른쪽 끝은 강변 (RIVERSIDE, 아래에서 짓는다) 으로 이어진다
	p({ Name = "Edge", Size = Vector3.new(1, 60, FRONT - Z1 + 44), Position = Vector3.new(cx - XE, 30, (Z1 - 42 + FRONT + 2) / 2), Transparency = 1, CanCollide = true, CastShadow = false })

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
		pr.MaxActivationDistance = 16
		pr.RequiresLineOfSight = false
		pr.Parent = door
	end
	local function comma(n: number): string
		local t = tostring(math.floor(n))
		while true do
			local k
			t, k = string.gsub(t, "^(-?%d+)(%d%d%d)", "%1,%2")
			if k == 0 then
				return t
			end
		end
	end
	-- 3D 모형 (라켓 · 신발) 을 동네에 놓는다
	local function place(model: any, cf: CFrame)
		model:PivotTo(CFrame.new(origin) * cf)
		model.Parent = m
	end
	-- 이름표: 흰 카드 + 왼쪽 등급 색 띠 + 이름 · 가격
	local function priceTag(it: any, cx0: number, y: number, z: number, wd: number, rot: CFrame)
		local tag = p({ Name = "PriceTag", Size = Vector3.new(wd, 0.44, 0.05), CFrame = CFrame.new(cx0, y, z) * rot, Color = W(238, 236, 228), CanCollide = false, CastShadow = false })
		local tier = Config.Tiers[it.tier or 1] or Config.Tiers[1]
		p({ Name = "TierBar", Size = Vector3.new(0.1, 0.44, 0.06), CFrame = CFrame.new(cx0, y, z) * rot * CFrame.new(-wd / 2 + 0.05, 0, 0), Color = tier.color, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		local t = write(tag, Enum.NormalId.Back, it.name .. "\n" .. (it.price > 0 and ("💰 " .. comma(it.price)) or "기본 장비"), W(30, 30, 34), Enum.Font.GothamBold)
		t.Size = UDim2.fromScale(0.86, 0.9)
		t.Position = UDim2.fromScale(0.1, 0.05)
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	-- 브랜드 매장 1층: 걸어 들어가는 진열장. 뒷벽 위 줄 = 라켓 (걸어 놓음), 아래 선반 = 러버 포장 · 신발
	local function brandStore(bid: string, x: number, w: number, zFront: number, face: number, GF: number, D: number)
		local b = Config.Brands[bid]
		local bc = b.c
		local faceN = face > 0 and Enum.NormalId.Back or Enum.NormalId.Front
		local rot = CFrame.Angles(0, face > 0 and 0 or math.pi, 0)
		local function zi(d: number): number
			return zFront - face * d
		end
		local sw = w - 2.4
		local wall = bc:Lerp(W(18, 18, 20), 0.8)
		-- 바닥 · 깔개 · 옆벽 · 뒷벽 · 천장 불
		p({ Name = "StoreFloor", Size = Vector3.new(w, 0.2, D), Position = Vector3.new(x, -0.05, zi(D / 2)), Color = (bid == "moku" or bid == "dongne") and W(120, 88, 60) or W(46, 46, 48),
			Material = (bid == "moku" or bid == "dongne") and Enum.Material.WoodPlanks or Enum.Material.Marble })
		p({ Name = "Rug", Size = Vector3.new(sw * 0.5, 0.04, D * 0.45), Position = Vector3.new(x, 0.07, zi(D * 0.45)), Color = bc:Lerp(W(20, 20, 20), 0.35), Material = Enum.Material.Fabric, CanCollide = false })
		for sx = -1, 1, 2 do
			p({ Name = "StoreWall", Size = Vector3.new(0.6, GF, D), Position = Vector3.new(x + sx * (w / 2 - 0.3), GF / 2, zi(D / 2)), Color = W(226, 222, 214), Material = Enum.Material.SmoothPlastic })
		end
		p({ Name = "StoreBack", Size = Vector3.new(w - 1.2, GF, 0.3), Position = Vector3.new(x, GF / 2, zi(D - 0.15)), Color = wall, Material = bid == "moku" and Enum.Material.Wood or Enum.Material.SmoothPlastic })
		p({ Name = "BackStripe", Size = Vector3.new(w - 1.2, 0.14, 0.1), Position = Vector3.new(x, GF - 0.5, zi(D - 0.34)), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		for _, dz in ipairs({ 0.18, 0.5, 0.82 }) do
			local strip = p({ Name = "CeilLight", Size = Vector3.new(sw - 2, 0.12, 0.5), Position = Vector3.new(x, GF - 0.06, zi(D * dz)), Color = W(255, 248, 236), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
			light(strip, Enum.NormalId.Bottom, 18, 1.7, W(255, 244, 226), 130)
		end
		-- 앞: 브랜드 기둥 · 유리 두 장 (가운데는 문, 열려 있다) · 문틀 · 네온 띠 · OPEN 판
		for sx = -1, 1, 2 do
			p({ Name = "BrandPillar", Size = Vector3.new(0.8, GF + 0.4, 0.6), Position = Vector3.new(x + sx * (w / 2 - 0.4), (GF + 0.4) / 2, zFront + face * 0.3), Color = bc:Lerp(W(20, 20, 20), 0.35), Material = Enum.Material.SmoothPlastic })
		end
		local DW = 5
		local gw = w - 1.6
		local pane = (gw - DW) / 2
		for sx = -1, 1, 2 do
			local gl = p({ Name = "ShopGlass", Size = Vector3.new(pane, GF, 0.2), Position = Vector3.new(x + sx * (DW / 2 + pane / 2), GF / 2, zFront + face * 0.1), Color = W(200, 220, 228), Material = Enum.Material.Glass, Transparency = 0.78, CastShadow = false })
			p({ Name = "DoorPost", Size = Vector3.new(0.25, GF, 0.3), Position = Vector3.new(x + sx * DW / 2, GF / 2, zFront + face * 0.1), Color = W(34, 34, 36), Material = Enum.Material.Metal })
			if sx < 0 then
				light(gl, faceN, 18, 1.2, bc:Lerp(W(255, 255, 255), 0.6), 120)
			end
		end
		p({ Name = "DoorHead", Size = Vector3.new(gw, 0.3, 0.3), Position = Vector3.new(x, GF - 0.15, zFront + face * 0.1), Color = W(34, 34, 36), Material = Enum.Material.Metal })
		local open = p({ Name = "OpenSign", Size = Vector3.new(1.8, 0.7, 0.06), Position = Vector3.new(x - DW / 2 - 1.6, 5.4, zi(0.3)), Color = W(14, 14, 16), CanCollide = false, CastShadow = false })
		write(open, faceN, "OPEN", bc, Enum.Font.GothamBlack, { neon = true, fade = 0 })
		p({ Name = "BrandBand", Size = Vector3.new(w - 0.4, 0.3, 0.5), Position = Vector3.new(x, GF + 0.15, zFront + face * 0.3), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		-- 간판 (브랜드 글꼴 · 색 네온) + OFFICIAL STORE + 세로 깃발
		local sign = p({ Name = "ShopSign", Size = Vector3.new(math.min(w - 2, 22), 2.4, 0.4), Position = Vector3.new(x, GF + 2.1, zFront + face * 0.35), Color = W(16, 16, 18), Material = Enum.Material.Metal })
		write(sign, faceN, b.name, bc, (Enum.Font :: any)[b.font] or PRINT, { neon = true, fade = 0 })
		local tagP = p({ Name = "BrandTag", Size = Vector3.new(math.min(w - 2, 22) * 0.6, 0.6, 0.2), Position = Vector3.new(x, GF + 0.62, zFront + face * 0.55), Color = W(16, 16, 18), Material = Enum.Material.Metal, CanCollide = false })
		write(tagP, faceN, "OFFICIAL STORE", W(220, 216, 206), PRINT)
		local flag = p({ Name = "BrandFlag", Size = Vector3.new(0.1, 7, 2.4), Position = Vector3.new(x + w / 2 - 1.2, GF + 6.2, zFront + face * 1.6), Color = bc:Lerp(W(20, 20, 20), 0.2), Material = Enum.Material.Fabric, CanCollide = false })
		p({ Name = "FlagArm", Size = Vector3.new(0.15, 0.15, 3), Position = Vector3.new(x + w / 2 - 1.2, GF + 9.8, zFront + face * 1.5), Color = W(60, 60, 62), Material = Enum.Material.Metal, CanCollide = false })
		for _, fc in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
			local t = write(flag, fc, b.name, W(250, 250, 246), PRINT)
			t.Rotation = 90
			t.Size = UDim2.fromScale(3, 0.32)
			t.Position = UDim2.fromScale(-1, 0.34)
		end
		-- 계산대 (오른쪽 벽 앞) + 금전등록기
		local kx = x + w / 2 - 3.6
		-- 점원 자리 (계산대 뒤, 가게 안쪽을 본다): 서버가 여기에 점원을 세운다
		local spot = p({ Name = "ClerkSpot", Size = Vector3.new(1, 0.2, 1), Position = Vector3.new(x + w / 2 - 1.55, 0.1, zi(D * 0.4)), Transparency = 1, CanCollide = false, CastShadow = false })
		spot.CanQuery = false
		spot.CanTouch = false
		spot:SetAttribute("Clerk", bid)
		p({ Name = "Counter", Size = Vector3.new(2.2, 2.8, 4.2), Position = Vector3.new(kx, 1.4, zi(D * 0.4)), Color = W(28, 28, 30), Material = Enum.Material.SmoothPlastic })
		p({ Name = "CounterTop", Size = Vector3.new(2.4, 0.16, 4.4), Position = Vector3.new(kx, 2.88, zi(D * 0.4)), Color = bc:Lerp(W(240, 240, 240), 0.3), Material = Enum.Material.SmoothPlastic })
		p({ Name = "Register", Size = Vector3.new(1.1, 0.8, 1), Position = Vector3.new(kx, 3.36, zi(D * 0.4 + 0.8)), Color = W(50, 50, 54), Material = Enum.Material.Metal })

		-- 진열: 이 브랜드 물건 전부 (등급 · 값 순)
		local function mine(list: { any }, cat: string): { any }
			local out = {}
			for _, it in ipairs(list) do
				if Config.brandIdOf(cat, it.id) == bid then
					table.insert(out, it)
				end
			end
			table.sort(out, function(p1, p2)
				if (p1.tier or 0) ~= (p2.tier or 0) then
					return (p1.tier or 0) < (p2.tier or 0)
				end
				return p1.price < p2.price
			end)
			return out
		end
		local blades = mine(Config.Blades, "blade")
		local low: { { any } } = {}
		for _, it in ipairs(mine(Config.Rubbers, "rubber")) do
			table.insert(low, { "rubber", it })
		end
		for _, it in ipairs(mine(Config.Shoes, "shoe")) do
			table.insert(low, { "shoe", it })
		end
		local top: { { any } } = {}
		for _, it in ipairs(blades) do
			table.insert(top, { "blade", it })
		end
		if #top == 0 and #low > 4 then -- 라켓이 없는 매장: 러버 · 신발을 위아래 두 선반에 나눈다
			local half = math.floor(#low / 2)
			for _ = 1, half do
				table.insert(top, table.remove(low, #low) :: any)
			end
		end
		local CELL = { blade = 2.5, rubber = 1.9, shoe = 3 }
		local usable = w - 6.4 -- 계산대 자리 빼고
		local function row(items: { { any } }, yBase: number, hang: boolean)
			if #items == 0 then
				return
			end
			local hasShoe = false
			for _, e in ipairs(items) do
				hasShoe = hasShoe or e[1] == "shoe"
			end
			local sd = hasShoe and 2.9 or 1.5 -- 선반 깊이 (신발은 깊게)
			local tz = zi(D - 0.3 - sd - 0.03) -- 선반 앞 모서리 (이름표 자리)
			if not hang then -- 선반 판
				p({ Name = "Shelf", Size = Vector3.new(usable + 0.6, 0.15, sd), Position = Vector3.new(x - 2.2, yBase - 0.08, zi(D - 0.3 - sd / 2)), Color = bc:Lerp(W(240, 240, 240), 0.55), Material = Enum.Material.SmoothPlastic, CastShadow = false })
				-- 선반 앞 모서리 아래 얇은 빛 줄 (브랜드 색)
				p({ Name = "ShelfLED", Size = Vector3.new(usable + 0.4, 0.04, 0.05), Position = Vector3.new(x - 2.2, yBase - 0.18, zi(D - 0.3 - sd + 0.06)), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
			end
			local total = 0
			for _, e in ipairs(items) do
				total += CELL[e[1]]
			end
			local k = math.min(1.7, usable / total) -- 물건이 적으면 벽 가득 넓게 벌린다
			local cur = x - 2.2 - total * k / 2
			for _, e in ipairs(items) do
				local kind, it = e[1], e[2]
				local cw = CELL[kind] * k
				local ix = cur + cw / 2
				cur += cw
				if kind == "blade" then
					-- 벽에 건 라켓 (러버 없이 날만: 나뭇결 · 인쇄가 보인다) + 받침
					place(RacketModel.build({ racket = it.id }, true, true), CFrame.new(ix, yBase + 0.7, zi(D - 0.65)) * rot)
					p({ Name = "Holder", Size = Vector3.new(0.5, 0.12, 0.6), Position = Vector3.new(ix, yBase - 0.02, zi(D - 0.6)), Color = W(200, 200, 204), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
					priceTag(it, ix, yBase - 0.42, zi(D - 0.33), math.min(2.3, cw - 0.1), rot)
				elseif kind == "rubber" then
					-- 러버 포장 상자 (벽에 살짝 기대 섬) + 뒤로 삐져나온 러버 한 장
					local cf = CFrame.new(ix, yBase + 0.82, zi(D - 0.95)) * rot * CFrame.Angles(math.rad(-8), 0, 0)
					p({ Name = "RubberSheet", Size = Vector3.new(1.3, 1.55, 0.04), CFrame = cf * CFrame.new(0.12, 0.05, -0.1) * CFrame.Angles(0, 0, math.rad(-6)), Color = (it.tier or 1) % 2 == 0 and W(200, 30, 40) or W(24, 24, 26), Material = Enum.Material.Rubber, CanCollide = false, CastShadow = false })
					local box = p({ Name = "RubberPack", Size = Vector3.new(1.3, 1.6, 0.14), CFrame = cf, Color = W(20, 20, 24), CanCollide = false, CastShadow = false })
					local sg = Instance.new("SurfaceGui")
					sg.Face = Enum.NormalId.Back
					sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
					sg.CanvasSize = Vector2.new(130, 160)
					sg.LightInfluence = 0.6
					sg.Parent = box
					RacketModel.paintPack(sg, it.id, 130, 160)
					priceTag(it, ix, yBase - 0.42, tz, math.min(1.8, cw - 0.1), rot)
				else
					-- 신발 한 켤레 (앞코가 길 쪽)
					for sx = -1, 1, 2 do
						place(ShoeModel.build(it.id, 1, 1.4, true), CFrame.new(ix + sx * 0.62, yBase, zi(D - 1.75)) * rot * CFrame.Angles(0, math.pi + sx * math.rad(14), 0))
					end
					priceTag(it, ix, yBase - 0.42, tz, math.min(2.4, cw - 0.1), rot)
				end
			end
		end
		row(top, #blades > 0 and 3.75 or 4.05, #blades > 0)
		row(low, 1.3, false)

		-- ── 매장 꾸미기 ──
		-- 뒷벽 진열을 비추는 천장 레일 조명 (기울어진 작은 등 · 아래로 빛)
		local rz = zi(D - 3.2)
		p({ Name = "TrackRail", Size = Vector3.new(usable, 0.1, 0.14), Position = Vector3.new(x - 2.2, GF - 0.25, rz), Color = W(30, 30, 32), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
		local nSpot = math.max(3, math.floor(usable / 5))
		for i = 1, nSpot do
			local sx2 = x - 2.2 - usable / 2 + (i - 0.5) * usable / nSpot
			local can = p({ Name = "TrackSpot", Size = Vector3.new(0.32, 0.5, 0.32), CFrame = CFrame.new(sx2, GF - 0.55, rz) * CFrame.Angles(math.rad(face * 38), 0, 0), Color = W(26, 26, 28), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
			local sl = Instance.new("SpotLight")
			sl.Face = Enum.NormalId.Bottom
			sl.Angle = 50
			sl.Range = 15
			sl.Brightness = 1.6
			sl.Color = W(255, 240, 220)
			sl.Parent = can
		end
		-- 가운데 진열대: 이 브랜드 최고급 날 하나를 유리 상자 안에 세워 둔다 + 위에 펜던트 등 두 개
		local ix0, iz0 = x - 3, zi(D * 0.46)
		local IW = 4.6
		local plinthC = bc:Lerp(W(20, 20, 22), 0.75)
		p({ Name = "Plinth", Size = Vector3.new(IW, 1.1, 2), Position = Vector3.new(ix0, 0.55, iz0), Color = plinthC, Material = Enum.Material.SmoothPlastic })
		p({ Name = "PlinthTop", Size = Vector3.new(IW + 0.1, 0.08, 2.1), Position = Vector3.new(ix0, 1.14, iz0), Color = bc:Lerp(W(245, 245, 245), 0.7), Material = Enum.Material.Marble })
		p({ Name = "PlinthLED", Size = Vector3.new(IW - 0.2, 0.05, 0.05), Position = Vector3.new(ix0, 0.1, zi(D * 0.46 - 1.02)), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		local best = blades[#blades]
		if best then
			local caseX = ix0 - IW / 2 + 1.05
			p({ Name = "Vitrine", Size = Vector3.new(1.7, 3.5, 1.6), Position = Vector3.new(caseX, 1.18 + 1.75, iz0), Color = W(210, 230, 236), Material = Enum.Material.Glass, Transparency = 0.82, CastShadow = false })
			p({ Name = "VitrineCap", Size = Vector3.new(1.8, 0.12, 1.7), Position = Vector3.new(caseX, 1.18 + 3.56, iz0), Color = W(30, 30, 32), Material = Enum.Material.Metal })
			local hl = RacketModel.HANDLE_L * RacketModel.SCALE
			place(RacketModel.build({ racket = best.id }, true, true), CFrame.new(caseX, 1.2 + hl / 2 + 0.12, iz0) * rot * CFrame.Angles(0, math.rad(25), 0))
			local glowP = p({ Name = "VitrineGlow", Size = Vector3.new(1.2, 0.04, 1.2), Position = Vector3.new(caseX, 1.2, iz0), Color = bc, Material = Enum.Material.Neon, Transparency = 0.5, CanCollide = false, CastShadow = false })
			local pl = Instance.new("PointLight")
			pl.Range = 6
			pl.Brightness = 1.2
			pl.Color = bc:Lerp(W(255, 255, 255), 0.5)
			pl.Parent = glowP
			priceTag(best, caseX, 1.45, zi(D * 0.46 - 0.82), 1.7, rot)
			local badge = p({ Name = "FeaturedSign", Size = Vector3.new(1.6, 0.4, 0.05), Position = Vector3.new(caseX, 3.9, zi(D * 0.46 - 0.82)), Color = W(14, 14, 16), CanCollide = false, CastShadow = false })
			write(badge, faceN, "BEST", bc, Enum.Font.GothamBlack, { neon = true, fade = 0 })
		end
		-- 진열대 나머지: 러버 포장 세 장 (눕혀 펼침) + 공 한 통
		local rubs = mine(Config.Rubbers, "rubber")
		for i = 1, math.min(3, #rubs) do
			local it = rubs[#rubs - i + 1]
			local bx = ix0 - IW / 2 + 2.3 + (i - 1) * 0.85
			local box = p({ Name = "RubberPack", Size = Vector3.new(0.75, 0.92, 0.08), CFrame = CFrame.new(bx, 1.26, iz0 + face * 0.05 * i) * rot * CFrame.Angles(math.rad(-72), 0, math.rad((i - 2) * 9)), Color = W(20, 20, 24), CanCollide = false, CastShadow = false })
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Back
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(130, 160)
			sg.LightInfluence = 0.6
			sg.Parent = box
			RacketModel.paintPack(sg, it.id, 130, 160)
		end
		p({ Name = "BallTube", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.42, 0.42), CFrame = CFrame.new(ix0 + IW / 2 - 0.45, 1.63, iz0) * CFrame.Angles(0, 0, math.rad(90)), Color = bc:Lerp(W(255, 255, 255), 0.4), Material = Enum.Material.Glass, Transparency = 0.35, CastShadow = false })
		for k = 0, 2 do
			p({ Name = "Ball", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), Position = Vector3.new(ix0 + IW / 2 - 0.45, 1.36 + k * 0.29, iz0), Color = W(250, 248, 240), CanCollide = false, CastShadow = false })
		end
		for _, px in ipairs({ ix0 + 0.2, ix0 + 1.7 }) do
			p({ Name = "PendantCord", Size = Vector3.new(0.04, 1.6, 0.04), Position = Vector3.new(px, GF - 0.8, iz0), Color = W(20, 20, 20), CanCollide = false, CastShadow = false })
			p({ Name = "PendantShade", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.9, 0.9), Position = Vector3.new(px, GF - 1.9, iz0), Color = bc:Lerp(W(30, 30, 30), 0.3), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
			local bulb = p({ Name = "PendantBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.4, 0.4), Position = Vector3.new(px, GF - 2.25, iz0), Color = W(255, 236, 200), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
			local pl = Instance.new("PointLight")
			pl.Range = 11
			pl.Brightness = 1.1
			pl.Color = W(255, 226, 180)
			pl.Parent = bulb
		end
		-- 왼쪽 벽: 큰 브랜드 포스터 (브랜드 글꼴 · 한 줄 소개) + 거울 · 신어 보는 의자
		local lx = x - w / 2 + 0.6
		local poster = p({ Name = "BrandPoster", Size = Vector3.new(0.06, 3.6, 5), Position = Vector3.new(lx + 0.03, 4.3, zi(D * 0.4)), Color = bc:Lerp(W(16, 16, 18), 0.82), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
		write(poster, Enum.NormalId.Right, b.name, bc, (Enum.Font :: any)[b.font] or PRINT, { neon = true, fade = 0 })
		local posterSub = p({ Name = "PosterSub", Size = Vector3.new(0.07, 0.5, 4.4), Position = Vector3.new(lx + 0.04, 2.85, zi(D * 0.4)), Color = W(0, 0, 0), Transparency = 1, CanCollide = false, CastShadow = false })
		write(posterSub, Enum.NormalId.Right, b.tag, W(226, 222, 212), PRINT)
		p({ Name = "PosterFrame", Size = Vector3.new(0.05, 3.8, 5.2), Position = Vector3.new(lx + 0.01, 4.3, zi(D * 0.4)), Color = W(24, 24, 26), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
		p({ Name = "Mirror", Size = Vector3.new(0.08, 4, 1.7), Position = Vector3.new(lx + 0.04, 2.6, zi(2.8)), Color = W(200, 214, 220), Material = Enum.Material.Glass, Reflectance = 0.55, Transparency = 0.05, CastShadow = false })
		p({ Name = "MirrorFrame", Size = Vector3.new(0.06, 4.2, 1.9), Position = Vector3.new(lx + 0.01, 2.6, zi(2.8)), Color = W(24, 24, 26), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
		p({ Name = "TryBench", Size = Vector3.new(1.3, 0.55, 2.6), Position = Vector3.new(lx + 1.1, 0.75, zi(4.6)), Color = bc:Lerp(W(40, 40, 40), 0.45), Material = Enum.Material.Fabric })
		for k = -1, 1, 2 do
			p({ Name = "BenchLeg", Size = Vector3.new(1.1, 0.5, 0.12), Position = Vector3.new(lx + 1.1, 0.25, zi(4.6 + k * 1.1)), Color = W(26, 26, 28), Material = Enum.Material.Metal })
		end
		-- 왼쪽 벽 안쪽 절반: 러버 벽 (이 브랜드 러버 포장을 고리에 두 줄로 건다)
		do
			local wallRubs = mine(Config.Rubbers, "rubber")
			local zA, zB = D * 0.62, D - 1.3
			local perRow = math.max(1, math.floor((zB - zA) / 1.6))
			local rot2 = CFrame.Angles(0, math.rad(90), 0) -- 앞면이 +x (가게 안쪽)
			local wx = x - w / 2 + 0.6
			if #wallRubs > 0 then
				p({ Name = "RubberWall", Size = Vector3.new(0.1, 5.8, zB - zA + 1), Position = Vector3.new(wx + 0.05, 3.6, zi((zA + zB) / 2)), Color = bc:Lerp(W(20, 20, 22), 0.72), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
				p({ Name = "RubberWallLED", Size = Vector3.new(0.06, 0.06, zB - zA + 0.8), Position = Vector3.new(wx + 0.12, 6.45, zi((zA + zB) / 2)), Color = bc, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
				local head = p({ Name = "RubberWallHead", Size = Vector3.new(0.08, 0.7, 4), Position = Vector3.new(wx + 0.12, 7.1, zi((zA + zB) / 2)), Color = W(0, 0, 0), Transparency = 1, CanCollide = false, CastShadow = false })
				write(head, Enum.NormalId.Right, "RUBBER", W(236, 232, 222), PRINT)
			end
			for i, it in ipairs(wallRubs) do
				if i > perRow * 2 then
					break
				end
				local rowI = (i - 1) // perRow
				local col = (i - 1) % perRow
				local dz = zA + 0.8 + col * ((zB - zA - 1.6) / math.max(1, perRow - 1))
				local y = rowI == 0 and 4.9 or 2.5
				p({ Name = "Peg", Size = Vector3.new(0.5, 0.05, 0.05), Position = Vector3.new(wx + 0.3, y + 0.85, zi(dz)), Color = W(200, 200, 204), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
				local box = p({ Name = "RubberPack", Size = Vector3.new(1.3, 1.6, 0.14), CFrame = CFrame.new(wx + 0.3, y, zi(dz)) * rot2, Color = W(20, 20, 24), CanCollide = false, CastShadow = false })
				local sg = Instance.new("SurfaceGui")
				sg.Face = Enum.NormalId.Back
				sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				sg.CanvasSize = Vector2.new(130, 160)
				sg.LightInfluence = 0.6
				sg.Parent = box
				RacketModel.paintPack(sg, it.id, 130, 160)
				priceTag(it, wx + 0.38, y - 1.05, zi(dz), 1.4, rot2)
			end
		end
		-- 계산대 뒤 오른쪽 벽: 뒤에서 빛나는 브랜드 판
		local rwx = x + w / 2 - 0.6
		local lb = p({ Name = "LogoBox", Size = Vector3.new(0.14, 2.2, 6), Position = Vector3.new(rwx - 0.07, 6, zi(D * 0.4)), Color = W(14, 14, 16), Material = Enum.Material.SmoothPlastic, CanCollide = false, CastShadow = false })
		write(lb, Enum.NormalId.Left, b.name, bc, (Enum.Font :: any)[b.font] or PRINT, { neon = true, fade = 0 })
		p({ Name = "LogoHalo", Size = Vector3.new(0.06, 2.6, 6.4), Position = Vector3.new(rwx - 0.02, 6, zi(D * 0.4)), Color = bc, Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false, CastShadow = false })
		-- 화분 (앞 오른쪽 구석) · 들어오는 곳 깔개
		local pX, pZ = x + w / 2 - 1.3, zi(1.3)
		p({ Name = "Pot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.1, 1, 1), CFrame = CFrame.new(pX, 0.55, pZ) * CFrame.Angles(0, 0, math.rad(90)), Color = W(232, 228, 220), Material = Enum.Material.SmoothPlastic })
		for k = 0, 4 do
			local a = k * 1.26
			p({ Name = "Leaf", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 1.2, 0.9), Position = Vector3.new(pX + math.cos(a) * 0.32, 1.65 + (k % 2) * 0.45, pZ + math.sin(a) * 0.32), Color = k % 2 == 0 and W(58, 110, 60) or W(78, 132, 70), Material = Enum.Material.Grass, CanCollide = false, CastShadow = false })
		end
		p({ Name = "EntryMat", Size = Vector3.new(4.4, 0.04, 1.6), Position = Vector3.new(x, 0.07, zi(1.1)), Color = W(26, 26, 28), Material = Enum.Material.Fabric, CanCollide = false })
		p({ Name = "EntryMatStripe", Size = Vector3.new(4.4, 0.045, 0.18), Position = Vector3.new(x, 0.07, zi(1.7)), Color = bc, Material = Enum.Material.Fabric, CanCollide = false })
		-- 가게 전체를 고르게 밝히는 불 하나 (어두운 구석 없게)
		local fill = p({ Name = "StoreFill", Size = Vector3.new(0.2, 0.2, 0.2), Position = Vector3.new(x, GF - 1, zi(D * 0.5)), Transparency = 1, CanCollide = false, CastShadow = false })
		local fl = Instance.new("PointLight")
		fl.Range = 30
		fl.Brightness = 0.9
		fl.Color = W(255, 246, 232)
		fl.Shadows = false
		fl.Parent = fill
		brandDoor(bid, x, zFront, face)
	end
	local function building(xa: number, xb: number, zFront: number, depth: number, height: number, face: number, col: Color3, shop: Shop)
		local w = xb - xa
		local x = (xa + xb) / 2
		local zc = zFront - face * depth / 2
		local bodyMat = height > 26 and Enum.Material.Concrete or Enum.Material.Brick
		local GF, D = 10, 20 -- 브랜드 매장: 1층 높이 · 안쪽 깊이 (걸어 들어간다. 넓고 높게)
		if shop.kind == "brand" then
			p({ Name = "Building", Size = Vector3.new(w, height - GF, depth), Position = Vector3.new(x, GF + (height - GF) / 2, zc), Color = col, Material = bodyMat })
			p({ Name = "Building", Size = Vector3.new(w, GF, depth - D), Position = Vector3.new(x, GF / 2, zc - face * D / 2), Color = col, Material = bodyMat })
		else
			p({ Name = "Building", Size = Vector3.new(w, height, depth), Position = Vector3.new(x, height / 2, zc), Color = col, Material = bodyMat })
		end
		-- 처마 띠 · 옥상 난간
		p({ Name = "Cornice", Size = Vector3.new(w + 0.4, 0.6, 0.8), Position = Vector3.new(x, height - 0.3, zFront + face * 0.3), Color = col:Lerp(W(30, 30, 30), 0.25), Material = Enum.Material.Concrete })
		local zf = zFront + face * 0.12
		-- 위층 창문
		local cols = math.max(1, math.floor((w - 4) / 6))
		local gap = (w - cols * 3) / (cols + 1)
		local wy0 = shop.kind == "brand" and 14 or 10 -- 브랜드 매장은 1층이 높고 간판이 커서 창을 위로
		for fl = 1, math.floor((height - wy0) / 8) do
			local y = wy0 + (fl - 1) * 8 + 2.5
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
			brandStore(shop.brand, x, w, zFront, face, GF, D)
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

	-- 탁구장 쪽 줄 (탁구장 양옆, 정문 앞면 z = z1 에 맞춘다). 오른쪽 끝은 공원
	local near = {
		{ X1, X1 + 24, 26, W(150, 136, 118), { kind = "shop", name = "CORNER MART 24", col = CYAN, neon = true } },
		{ X1 + 24, X1 + 78, 34, W(132, 128, 122), { kind = "brand", brand = "hopstep" } },
		{ X1 + 78, X1 + 128, 22, W(124, 92, 78), { kind = "brand", brand = "backcourt" } },
		{ X1 + 128, X1 + 144, 28, W(138, 130, 120), { kind = "shutter" } },
		{ X1 + 144, X1 + 200, 38, W(96, 98, 102), { kind = "brand", brand = "pingpro" } },
		{ X1 + 200, X1 + 222, 24, W(150, 126, 104), { kind = "shop", name = "LAUNDRY 24", col = CYAN, neon = true } },
		{ X0 - 22, X0, 30, W(120, 112, 104), { kind = "shop", name = "NOODLE BAR", col = WARM, neon = true, font = MARKER } },
		{ X0 - 72, X0 - 22, 22, W(140, 106, 86), { kind = "brand", brand = "dongne" } },
		{ X0 - 124, X0 - 72, 28, W(110, 108, 106), { kind = "brand", brand = "glitch" } },
		{ X0 - 150, X0 - 124, 24, W(146, 120, 100), { kind = "shop", name = "CAFE MOON", col = WARM, neon = true, font = HAND } },
		{ X0 - 171, X0 - 150, 30, W(122, 118, 112), { kind = "shutter", name = "for rent" } }, -- 왼쪽 5 스터드는 뒷골목 입구
		{ X0 - 210, X0 - 176, 26, W(136, 128, 118), { kind = "shop", name = "PHARMACY", col = W(120, 255, 150), neon = true } },
		{ -XE - 1, X0 - 210, 34, W(116, 110, 104), { kind = "shop", name = "FLOWERS", col = PINK, neon = true, font = HAND } },
	}
	for _, b in ipairs(near) do
		local e = b :: { any }
		building(e[1], e[2], Z1, 60, e[3], 1, e[4], e[5])
	end
	-- 건너편 줄
	local across = {
		{ -XE - 1, -290, 30, W(120, 116, 110), { kind = "shutter" } },
		{ -290, -262, 26, W(150, 128, 104), { kind = "shop", name = "BAKERY", col = WARM, neon = true, font = HAND } },
		{ -262, -208, 30, W(126, 120, 112), { kind = "brand", brand = "surge" } },
		{ -208, -190, 22, W(150, 120, 96), { kind = "shutter", name = "back in 10 min" } },
		{ -190, -150, 40, W(112, 112, 116), { kind = "shop", name = "KARAOKE", col = PINK, neon = true, font = MARKER } },
		{ -150, -96, 26, W(140, 128, 110), { kind = "brand", brand = "mochi" } },
		{ -96, -66, 24, W(130, 124, 118), { kind = "shop", name = "ARCADE", col = W(200, 120, 255), neon = true } },
		{ -66, -32, 22, W(146, 118, 98), { kind = "shop", name = "BOOKS", col = W(236, 232, 220) } },
		{ -32, 12, 34, W(118, 98, 84), { kind = "shop", name = "PC ROOM", col = CYAN, neon = true } },
		{ 12, 60, 22, W(134, 132, 128), { kind = "brand", brand = "moku" } },
		{ 60, 112, 44, W(104, 102, 100), { kind = "brand", brand = "kairo" } },
		-- 112 ~ 226: 두 번째 탁구장 SPIN LAB (아래 따로 짓는다)
		{ 226, 266, 24, W(140, 112, 92), { kind = "shop", name = "BURGER JOINT", col = W(255, 170, 60), neon = true, font = MARKER } },
		{ 266, XE + 1, 36, W(112, 108, 104), { kind = "shop", name = "GYM 52", col = W(255, 80, 80), neon = true } },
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
		local bx, bz = cx + 246, SW2 + 6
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
	car(cx + 206, SW2 - 4, W(190, 190, 184), -90)
	car(cx - 150, SW1 + 4, W(60, 80, 120), 90)
	car(cx - 270, SW2 - 4, W(220, 200, 90), -90)
	-- ── 달리는 차 (손님 화면이 움직인다: 서버는 만들어만 둔다) · 걷는 사람 길 ──
	do
		local traffic = Instance.new("Folder")
		traffic.Name = "Traffic"
		traffic.Parent = m
		local cols = { W(180, 40, 44), W(236, 236, 232), W(30, 34, 40), W(60, 110, 170), W(230, 190, 60), W(90, 140, 100) }
		for i = 1, 6 do
			local dir = i % 2 == 0 and 1 or -1
			local laneZ = mid - dir * 3 -- 오른쪽 통행 · 주차된 차와 안 겹치게 가운데 쪽
			local before = {}
			for _, c in ipairs(m:GetChildren()) do
				before[c] = true
			end
			car(0, laneZ, cols[i], dir > 0 and -90 or 90)
			local cm = Instance.new("Model")
			cm.Name = "MovingCar"
			for _, c in ipairs(m:GetChildren()) do
				if not before[c] and c:IsA("BasePart") then
					c.CanCollide = false
					c.CanQuery = false
					c.CanTouch = false
					c.Parent = cm
				end
			end
			cm.WorldPivot = CFrame.new(origin + Vector3.new(0, 0, laneZ)) * CFrame.Angles(0, math.rad(dir > 0 and -90 or 90), 0)
			pcall(function() -- 조금 작게 (주차된 차와 안 겹치게)
				cm:ScaleTo(0.85)
			end)
			cm:SetAttribute("Dir", dir)
			cm:SetAttribute("Speed", rnd:NextNumber(26, 36))
			cm:SetAttribute("Start", -XE + (i - 1) * (2 * XE / 6) + rnd:NextNumber(-20, 20))
			cm:SetAttribute("Span", XE + 12)
			cm:SetAttribute("SpanR", 585 - cx) -- 오른쪽은 강변 막다른 길 앞까지
			cm:SetAttribute("CX", origin.X + cx) -- Start · Span 은 이 x 기준
			cm.Parent = traffic
		end
		-- 걷는 길: 양쪽 인도 가운데쯤 (가로등 · 나무 · 정류장 · 가게 문 피함)
		for _, ln in ipairs({ { Z1 + 15, -1 }, { SW2 + 9.5, 1 } }) do
			local lane = p({ Name = "WalkLane", Size = Vector3.new(2 * XE - 50, 0.2, 1), Position = Vector3.new(cx, 0.05, ln[1]), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
			lane:SetAttribute("ShopSide", ln[2]) -- 가게가 있는 쪽 (z 방향)
		end
	end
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
	for _, x in ipairs({ cx - 270, cx - 156, cx - 78, cx - 42, cx + 104, cx + 234, cx + 300 }) do -- 건너편 화분 나무 (매장 앞은 비운다)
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

	-- ── 두 번째 탁구장 SPIN LAB: 동네 탁구장과 반대로 깔끔한 프로 아카데미 ──
	--   검은 외벽 + 세로 LED 날개, 1층은 통유리 (가운데 문은 열려 있다), 안은 흰 벽 · 검은 천장 · 빨간 경기장 바닥
	--   탁구대 3개는 Config.Tables (club = "lab") 로 서버가 놓는다: 로봇 · 사람끼리 · 에이스 "진" 도전
	do
		local LB = Config.LAB
		local xa, xb, za, zb = LB.x0, LB.x1, LB.z0, LB.z1
		local lw, lcx, ld, lcz = xb - xa, (xa + xb) / 2, zb - za, (za + zb) / 2
		local HH = Config.HALL_H
		local TOP = 26 -- 건물 높이
		local ACID = W(212, 255, 64)
		local BLACK = W(20, 20, 23)
		local WHITE = W(236, 236, 232)
		local GLASS_H = 12
		-- 바닥 · 경기장 바닥 (탁구대 자리마다 빨간 스포츠 바닥 + 흰 테두리)
		p({ Name = "LabFloor", Size = Vector3.new(lw, 0.3, ld), Position = Vector3.new(lcx, -0.1, lcz), Color = W(34, 36, 40), Material = Enum.Material.SmoothPlastic, Reflectance = 0.05 })
		for _, d in ipairs(Config.Tables) do
			if (d :: any).club == "lab" then
				local rel = d.pos - origin
				p({ Name = "CourtFloor", Size = Vector3.new(Config.COURT_X - 1, 0.06, Config.COURT_Z - 1), Position = Vector3.new(rel.X, 0.07, rel.Z), Color = W(150, 42, 46), Material = Enum.Material.Rubber, CanCollide = false })
				for _, e in ipairs({ { 0, Config.COURT_Z / 2 - 0.9, Config.COURT_X - 2, 0.2 }, { 0, -Config.COURT_Z / 2 + 0.9, Config.COURT_X - 2, 0.2 }, { Config.COURT_X / 2 - 0.9, 0, 0.2, Config.COURT_Z - 2 }, { -Config.COURT_X / 2 + 0.9, 0, 0.2, Config.COURT_Z - 2 } }) do
					p({ Name = "CourtLine", Size = Vector3.new(e[3], 0.02, e[4]), Position = Vector3.new(rel.X + e[1], 0.11, rel.Z + e[2]), Color = W(240, 240, 236), CanCollide = false, CastShadow = false })
				end
			end
		end
		-- 뒷벽 · 옆벽 (안쪽은 흰 벽 + 형광 띠), 천장 위로는 꽉 찬 몸통
		p({ Name = "LabWall", Size = Vector3.new(lw, HH, 1), Position = Vector3.new(lcx, HH / 2, zb - 0.5), Color = WHITE, Material = Enum.Material.SmoothPlastic })
		for sx = -1, 1, 2 do
			p({ Name = "LabWall", Size = Vector3.new(1, HH, ld), Position = Vector3.new(sx < 0 and xa + 0.5 or xb - 0.5, HH / 2, lcz), Color = WHITE, Material = Enum.Material.SmoothPlastic })
			p({ Name = "LabStripe", Size = Vector3.new(0.1, 0.25, ld - 14), Position = Vector3.new(sx < 0 and xa + 1.05 or xb - 1.05, 9, lcz + 6), Color = ACID, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		end
		p({ Name = "LabStripe", Size = Vector3.new(lw - 2, 0.25, 0.1), Position = Vector3.new(lcx, 9, zb - 1.05), Color = ACID, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		p({ Name = "LabWallLow", Size = Vector3.new(lw - 2, 3, 0.2), Position = Vector3.new(lcx, 1.5, zb - 1.1), Color = BLACK, Material = Enum.Material.SmoothPlastic })
		p({ Name = "LabBody", Size = Vector3.new(lw, TOP - HH, ld), Position = Vector3.new(lcx, HH + (TOP - HH) / 2, lcz), Color = BLACK, Material = Enum.Material.SmoothPlastic })
		-- 앞: 통유리 (가운데 탁구대 앞에 넓은 문) + 유리 위 검은 판 + 세로 LED 날개
		local DW = 10
		local doorX = lcx -- 가운데 탁구대 앞
		for _, seg in ipairs({ { xa + 1, doorX - DW / 2 }, { doorX + DW / 2, xb - 1 } }) do
			local s0, s1 = seg[1], seg[2]
			p({ Name = "LabGlass", Size = Vector3.new(s1 - s0, GLASS_H, 0.3), Position = Vector3.new((s0 + s1) / 2, GLASS_H / 2, za + 0.15), Color = W(190, 214, 224), Material = Enum.Material.Glass, Transparency = 0.62, CastShadow = false })
			for mx = s0, s1 + 0.01, 6 do
				p({ Name = "Mullion", Size = Vector3.new(0.25, GLASS_H, 0.4), Position = Vector3.new(math.min(mx, s1), GLASS_H / 2, za + 0.15), Color = BLACK, Material = Enum.Material.Metal })
			end
		end
		p({ Name = "LabFront", Size = Vector3.new(lw, HH - GLASS_H, 1), Position = Vector3.new(lcx, GLASS_H + (HH - GLASS_H) / 2, za + 0.5), Color = BLACK, Material = Enum.Material.SmoothPlastic })
		for sx = -1, 1, 2 do
			p({ Name = "LabCorner", Size = Vector3.new(1.2, TOP, 1.4), Position = Vector3.new(sx < 0 and xa + 0.6 or xb - 0.6, TOP / 2, za + 0.2), Color = BLACK, Material = Enum.Material.Metal })
		end
		for fx = xa + 10, xb - 9, 12 do
			p({ Name = "LedFin", Size = Vector3.new(0.4, TOP - GLASS_H - 4, 1.2), Position = Vector3.new(fx, GLASS_H + 2 + (TOP - GLASS_H - 4) / 2, za - 0.6), Color = W(30, 30, 34), Material = Enum.Material.Metal })
			p({ Name = "LedLine", Size = Vector3.new(0.12, TOP - GLASS_H - 4, 0.12), Position = Vector3.new(fx, GLASS_H + 2 + (TOP - GLASS_H - 4) / 2, za - 1.25), Color = WHITE, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		end
		-- 간판: 큰 흰 네온 "SPIN LAB" + 형광 한 줄 + 문 위 차양
		local sign = p({ Name = "LabSign", Size = Vector3.new(44, 6, 0.6), Position = Vector3.new(lcx, 19.5, za - 1.4), Color = BLACK, Material = Enum.Material.Metal })
		write(sign, Enum.NormalId.Front, "SPIN LAB", W(250, 250, 246), Enum.Font.Michroma, { neon = true, fade = 0 })
		local sub = p({ Name = "LabSub", Size = Vector3.new(30, 1.4, 0.3), Position = Vector3.new(lcx, 15.4, za - 1.3), Color = BLACK, Material = Enum.Material.Metal, CanCollide = false })
		write(sub, Enum.NormalId.Front, "TABLE TENNIS ACADEMY  |  OPEN LATE", ACID, PRINT, { neon = true, fade = 0 })
		p({ Name = "LabCanopy", Size = Vector3.new(DW + 6, 0.5, 5), Position = Vector3.new(doorX, GLASS_H + 0.6, za - 2.4), Color = BLACK, Material = Enum.Material.Metal })
		local cl = p({ Name = "CanopyLight", Size = Vector3.new(DW + 4, 0.1, 0.3), Position = Vector3.new(doorX, GLASS_H + 0.32, za - 4.6), Color = WHITE, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		light(cl, Enum.NormalId.Bottom, 22, 1.6, W(240, 246, 255), 130)
		-- 로비 (앞 13 스터드): 안내 데스크 · 트로피 장 · 에이스 포스터 · 벤치 · 천장 LED 줄
		local lobbyZ = za + 6.5
		p({ Name = "Desk", Size = Vector3.new(12, 3.4, 2.4), Position = Vector3.new(doorX - 22, 1.7, lobbyZ), Color = WHITE, Material = Enum.Material.SmoothPlastic })
		p({ Name = "DeskTop", Size = Vector3.new(12.4, 0.2, 2.8), Position = Vector3.new(doorX - 22, 3.5, lobbyZ), Color = BLACK, Material = Enum.Material.SmoothPlastic })
		local dl = p({ Name = "DeskLogo", Size = Vector3.new(8, 1.2, 0.05), Position = Vector3.new(doorX - 22, 2, lobbyZ - 1.23), Color = WHITE, CanCollide = false, CastShadow = false })
		write(dl, Enum.NormalId.Front, "SPIN LAB", BLACK, Enum.Font.Michroma)
		-- 안내 직원 자리 (데스크 뒤, 문 쪽을 본다)
		local cs = p({ Name = "ClerkSpot", Size = Vector3.new(1, 0.2, 1), Position = Vector3.new(doorX - 22, 0.1, lobbyZ + 2.6), Transparency = 1, CanCollide = false, CastShadow = false })
		cs.CanQuery = false
		cs.CanTouch = false
		cs:SetAttribute("Clerk", "spinlab")
		cs:SetAttribute("Look", Vector3.new(0, 0, -1))
		p({ Name = "DeskLine", Size = Vector3.new(12, 0.12, 0.06), Position = Vector3.new(doorX - 22, 0.4, lobbyZ - 1.24), Color = ACID, Material = Enum.Material.Neon, CanCollide = false })
		-- 트로피 장 (왼쪽 벽 앞)
		local tx0 = xa + 4
		p({ Name = "TrophyCase", Size = Vector3.new(3, 8, 10), Position = Vector3.new(tx0, 4, lobbyZ), Color = BLACK, Material = Enum.Material.SmoothPlastic })
		for row = 0, 2 do
			p({ Name = "TrophyShelf", Size = Vector3.new(2.6, 0.12, 9.4), Position = Vector3.new(tx0 + 0.3, 2.2 + row * 2, lobbyZ), Color = WHITE, Material = Enum.Material.Glass, Transparency = 0.3, CanCollide = false })
			for k = -2, 2 do
				local gold = W(232, 190, 70)
				p({ Name = "TrophyBase", Size = Vector3.new(0.6, 0.3, 0.6), Position = Vector3.new(tx0 + 0.6, 2.43 + row * 2, lobbyZ + k * 1.8), Color = BLACK, CanCollide = false, CastShadow = false })
				p({ Name = "TrophyCup", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8) * (1 - row * 0.12), Position = Vector3.new(tx0 + 0.6, 3.0 + row * 2, lobbyZ + k * 1.8), Color = gold, Material = Enum.Material.Foil, CanCollide = false, CastShadow = false })
			end
		end
		-- 에이스 포스터 (오른쪽 로비 벽)
		local poster = p({ Name = "AcePoster", Size = Vector3.new(0.2, 8, 6), Position = Vector3.new(xb - 1.1, 6, lobbyZ), Color = BLACK, CanCollide = false })
		local pt = write(poster, Enum.NormalId.Left, "ACE\nJIN\nBEAT HIM IF YOU CAN", ACID, Enum.Font.Michroma, { neon = true, fade = 0 })
		pt.Size = UDim2.fromScale(0.9, 0.9)
		pt.Position = UDim2.fromScale(0.05, 0.05)
		for k = 0, 1 do
			p({ Name = "LobbyBench", Size = Vector3.new(7, 1.4, 1.8), Position = Vector3.new(doorX + 18 + k * 10, 0.7, lobbyZ + 2), Color = W(60, 62, 68), Material = Enum.Material.Fabric })
		end
		for _, zz in ipairs({ za + 3.5, za + 9.5 }) do
			local led = p({ Name = "LobbyLED", Size = Vector3.new(lw - 6, 0.12, 0.4), Position = Vector3.new(lcx, HH - 0.07, zz), Color = WHITE, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
			light(led, Enum.NormalId.Bottom, 18, 1.4, W(244, 248, 255), 140)
		end
		-- 문 바닥 매트
		local mat = p({ Name = "LabMat", Size = Vector3.new(DW - 2, 0.05, 4), Position = Vector3.new(doorX, 0.08, za + 2.2), Color = BLACK, Material = Enum.Material.Fabric, CanCollide = false })
		local mt = write(mat, Enum.NormalId.Top, "WELCOME", ACID, PRINT)
		mt.Rotation = 180
	end

	-- ── 뒷골목 + 비밀 상점 BACKDOOR ──
	--   PHARMACY 와 "for rent" 사이 좁은 골목 (폭 5, 입구는 쓰레기통이 반쯤 막음, 위에 검은 고양이)
	--   골목 끝 건물 뒤 작은 마당, 왼쪽으로 꺾어 들어가야 보이는 문 (길에서는 안 보인다). 불은 문 위 깜빡이는 작은 "B." 하나
	do
		local ax0, ax1 = X0 - 176, X0 - 171 -- 골목 폭
		local zIn = Z1 - 60 -- 건물 뒷면
		local cz0 = zIn - 13 -- 마당 안쪽 끝
		local sx0, sx1 = ax0 - 31, ax0 - 19 -- 가게 방 (x)
		local DIRT = W(52, 50, 48)
		local BRICK = W(92, 70, 60)
		-- 골목 바닥 · 물웅덩이 · 마당 바닥 · 마당 담
		p({ Name = "AlleyFloor", Size = Vector3.new(ax1 - ax0, 0.2, Z1 - zIn + 1), Position = Vector3.new((ax0 + ax1) / 2, -0.1, (Z1 + zIn) / 2), Color = DIRT, Material = Enum.Material.Concrete })
		p({ Name = "Puddle", Size = Vector3.new(2.6, 0.02, 4), Position = Vector3.new(ax0 + 2.4, 0.01, zIn + 22), Color = W(30, 34, 40), Material = Enum.Material.Glass, Reflectance = 0.3, CanCollide = false })
		p({ Name = "YardFloor", Size = Vector3.new(ax1 - sx0, 0.2, zIn - cz0), Position = Vector3.new((sx0 + ax1) / 2, -0.1, (zIn + cz0) / 2), Color = DIRT, Material = Enum.Material.Concrete })
		p({ Name = "YardWall", Size = Vector3.new(ax1 - sx0 + 1, 14, 1), Position = Vector3.new((sx0 + ax1) / 2, 7, cz0 - 0.5), Color = BRICK, Material = Enum.Material.Brick })
		p({ Name = "YardWall", Size = Vector3.new(1, 14, zIn - cz0), Position = Vector3.new(ax1 + 0.5, 7, (zIn + cz0) / 2), Color = BRICK, Material = Enum.Material.Brick })
		p({ Name = "YardWall", Size = Vector3.new(1, 14, zIn - cz0), Position = Vector3.new(sx0 - 0.5, 7, (zIn + cz0) / 2), Color = BRICK, Material = Enum.Material.Brick })
		-- 입구: 쓰레기통 (한쪽만 막는다) + 고양이 + 박스 · 낙서
		p({ Name = "Dumpster", Size = Vector3.new(2, 3.4, 5), Position = Vector3.new(ax0 + 1, 1.7, Z1 - 4), Color = W(40, 70, 50), Material = Enum.Material.CorrodedMetal })
		p({ Name = "DumpsterLid", Size = Vector3.new(2.2, 0.2, 5.2), Position = Vector3.new(ax0 + 1, 3.5, Z1 - 4), Color = W(30, 30, 32), Material = Enum.Material.Plastic })
		local catC = W(18, 18, 20)
		p({ Name = "CatBody", Shape = Enum.PartType.Ball, Size = Vector3.new(0.9, 0.8, 1.1), Position = Vector3.new(ax0 + 1, 3.95, Z1 - 3), Color = catC, Material = Enum.Material.Fabric, CanCollide = false })
		p({ Name = "CatHead", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new(ax0 + 1, 4.55, Z1 - 2.5), Color = catC, Material = Enum.Material.Fabric, CanCollide = false })
		for k = -1, 1, 2 do
			p({ Name = "CatEar", Size = Vector3.new(0.14, 0.24, 0.14), CFrame = CFrame.new(ax0 + 1 + k * 0.17, 4.9, Z1 - 2.5) * CFrame.Angles(0, 0, math.rad(-k * 15)), Color = catC, CanCollide = false })
			p({ Name = "CatEye", Size = Vector3.new(0.09, 0.07, 0.03), Position = Vector3.new(ax0 + 1 + k * 0.12, 4.6, Z1 - 2.21), Color = W(150, 255, 120), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		end
		p({ Name = "CatTail", Size = Vector3.new(0.12, 0.12, 1.1), CFrame = CFrame.new(ax0 + 1.1, 3.8, Z1 - 4) * CFrame.Angles(math.rad(-50), 0, 0), Color = catC, CanCollide = false })
		for i = 0, 2 do
			p({ Name = "Box", Size = Vector3.new(1.8, 1.4, 1.8), CFrame = CFrame.new(ax0 + 1.1, 0.7 + (i == 2 and 1.4 or 0), Z1 - 9 - (i % 2) * 1.9) * CFrame.Angles(0, math.rad(i * 11), 0), Color = W(150, 120, 84), Material = Enum.Material.Cardboard })
		end
		local graf = p({ Name = "Graffiti", Size = Vector3.new(0.05, 1.4, 3.2), Position = Vector3.new(ax1 - 0.03, 3, zIn + 30), Color = W(0, 0, 0), Transparency = 1, CanCollide = false })
		write(graf, Enum.NormalId.Left, "knock knock  <-", W(176, 36, 48), MARKER)
		-- 가게 방 (마당 왼쪽): 앞벽에 문 하나, 쇠창살 작은 창
		local sz0, sz1 = cz0, zIn
		local RH = 9
		local doorZ = sz1 - 3
		local FRONT_C = BRICK:Lerp(W(30, 30, 30), 0.3)
		p({ Name = "ShopRoof", Size = Vector3.new(sx1 - sx0 + 1, 0.6, sz1 - sz0), Position = Vector3.new((sx0 + sx1) / 2, RH + 0.3, (sz0 + sz1) / 2), Color = W(40, 36, 34), Material = Enum.Material.CorrodedMetal })
		for _, seg in ipairs({ { sz0, doorZ - 1.8 }, { doorZ + 1.8, sz1 } }) do
			p({ Name = "ShopFront", Size = Vector3.new(0.8, RH, seg[2] - seg[1]), Position = Vector3.new(sx1 + 0.4, RH / 2, (seg[1] + seg[2]) / 2), Color = FRONT_C, Material = Enum.Material.Brick })
		end
		p({ Name = "DoorHead", Size = Vector3.new(0.8, RH - 7, 3.6), Position = Vector3.new(sx1 + 0.4, 7 + (RH - 7) / 2, doorZ), Color = FRONT_C, Material = Enum.Material.Brick })
		p({ Name = "DoorFrame", Size = Vector3.new(0.9, 0.3, 3.8), Position = Vector3.new(sx1 + 0.4, 7, doorZ), Color = W(26, 24, 24), Material = Enum.Material.Metal })
		p({ Name = "Peephole", Size = Vector3.new(0.9, 0.6, 1.6), Position = Vector3.new(sx1 + 0.4, 4.6, sz0 + 4), Color = W(20, 10, 10), Material = Enum.Material.Neon, Transparency = 0.2 })
		for k = -1, 1 do
			p({ Name = "Bar", Size = Vector3.new(0.12, 0.7, 0.12), Position = Vector3.new(sx1 + 0.9, 4.6, sz0 + 4 + k * 0.5), Color = W(60, 60, 60), Material = Enum.Material.Metal, CanCollide = false })
		end
		local bSign = p({ Name = "SecretSign", Size = Vector3.new(0.2, 1.2, 1.2), Position = Vector3.new(sx1 + 0.95, 7.9, doorZ), Color = W(14, 12, 12), Material = Enum.Material.Metal, CanCollide = false })
		local bText = write(bSign, Enum.NormalId.Right, "B.", W(220, 40, 50), Enum.Font.SpecialElite, { neon = true, fade = 0 })
		local glow = Instance.new("PointLight")
		glow.Range = 10
		glow.Brightness = 0.9
		glow.Color = W(255, 60, 60)
		glow.Parent = bSign
		task.spawn(function() -- 깜빡깜빡 (낡은 간판)
			local rr = Random.new(7)
			while bSign.Parent do
				task.wait(rr:NextNumber(0.6, 3.2))
				for _ = 1, rr:NextInteger(1, 3) do
					bText.TextTransparency = 0.85
					glow.Enabled = false
					task.wait(rr:NextNumber(0.04, 0.12))
					bText.TextTransparency = 0
					glow.Enabled = true
					task.wait(rr:NextNumber(0.04, 0.1))
				end
			end
		end)
		-- 안: 빨간 전구 하나 · 뒷벽 라켓 · 아래 선반 러버 · 나무 상자 계산대 + 신발 · 점원
		p({ Name = "ShopFloorIn", Size = Vector3.new(sx1 - sx0, 0.22, sz1 - sz0), Position = Vector3.new((sx0 + sx1) / 2, -0.08, (sz0 + sz1) / 2), Color = W(46, 40, 38), Material = Enum.Material.WoodPlanks })
		p({ Name = "BackBoard", Size = Vector3.new(0.2, RH - 1, sz1 - sz0 - 1), Position = Vector3.new(sx0 + 0.1, RH / 2, (sz0 + sz1) / 2), Color = W(40, 24, 26), Material = Enum.Material.Wood })
		local bulb = p({ Name = "RedBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new((sx0 + sx1) / 2, RH - 1, (sz0 + sz1) / 2), Color = W(255, 90, 80), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		p({ Name = "BulbWire", Size = Vector3.new(0.05, 0.8, 0.05), Position = Vector3.new((sx0 + sx1) / 2, RH - 0.3, (sz0 + sz1) / 2), Color = W(20, 20, 20), CanCollide = false })
		local rl = Instance.new("PointLight")
		rl.Range = 16
		rl.Brightness = 1.4
		rl.Color = W(255, 110, 96)
		rl.Shadows = true
		rl.Parent = bulb
		local rot = CFrame.Angles(0, math.rad(90), 0) -- 물건 앞면이 +x (문 쪽)
		local wallX = sx0 + 0.2
		local function mine(list: { any }, cat: string): { any }
			local out = {}
			for _, it in ipairs(list) do
				if Config.brandIdOf(cat, it.id) == "backdoor" then
					table.insert(out, it)
				end
			end
			return out
		end
		local zs = { sz0 + 5.4, sz0 + 7.6, sz0 + 9.8 }
		for i, it in ipairs(mine(Config.Blades, "blade")) do
			local z = zs[i] or (sz0 + 5.4 + (i - 1) * 2.2)
			place(RacketModel.build({ racket = it.id }, true, true), CFrame.new(wallX + 0.45, 4.45, z) * rot)
			p({ Name = "Holder", Size = Vector3.new(0.6, 0.12, 0.5), Position = Vector3.new(wallX + 0.4, 3.73, z), Color = W(120, 110, 100), Material = Enum.Material.Metal, CanCollide = false, CastShadow = false })
			priceTag(it, wallX + 0.13, 3.33, z, 2, rot)
		end
		p({ Name = "Shelf", Size = Vector3.new(1.5, 0.15, 7.4), Position = Vector3.new(wallX + 0.75, 1.22, sz0 + 7.6), Color = W(70, 50, 40), Material = Enum.Material.Wood, CastShadow = false })
		for i, it in ipairs(mine(Config.Rubbers, "rubber")) do
			local z = zs[i] or (sz0 + 5.4 + (i - 1) * 2.2)
			local cf = CFrame.new(wallX + 0.75, 2.12, z) * rot * CFrame.Angles(math.rad(-8), 0, 0)
			local box = p({ Name = "RubberPack", Size = Vector3.new(1.3, 1.6, 0.14), CFrame = cf, Color = W(20, 20, 24), CanCollide = false, CastShadow = false })
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Back
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(130, 160)
			sg.LightInfluence = 0.6
			sg.Parent = box
			RacketModel.paintPack(sg, it.id, 130, 160)
			priceTag(it, wallX + 1.55, 0.88, z, 1.8, rot)
		end
		-- 나무 상자 계산대 (점원 앞) + 그 위 신발
		local kx, kz = sx0 + 4.2, sz0 + 2.4
		p({ Name = "Crate", Size = Vector3.new(2, 2.6, 3.6), Position = Vector3.new(kx, 1.3, kz), Color = W(110, 80, 52), Material = Enum.Material.WoodPlanks })
		for _, it in ipairs(mine(Config.Shoes, "shoe")) do
			for s2 = -1, 1, 2 do
				place(ShoeModel.build(it.id, 1, 1.4, true), CFrame.new(kx, 2.6, kz + s2 * 0.6) * CFrame.Angles(0, math.rad(-90), 0))
			end
			priceTag(it, kx + 1.03, 2.1, kz, 2.2, rot)
		end
		local spot = p({ Name = "ClerkSpot", Size = Vector3.new(1, 0.2, 1), Position = Vector3.new(sx0 + 1.9, 0.1, kz), Transparency = 1, CanCollide = false, CastShadow = false })
		spot.CanQuery = false
		spot.CanTouch = false
		spot:SetAttribute("Clerk", "backdoor")
		spot:SetAttribute("Look", Vector3.new(1, 0, 0))
		-- 문 앞 "두드리기" (= 매장 들어가기)
		local door = p({ Name = "BrandDoor", Size = Vector3.new(2, 7, 3.4), Position = Vector3.new(sx1 + 1.5, 3.5, doorZ), Transparency = 1, CanCollide = false, CastShadow = false })
		door.CanQuery = false
		door.CanTouch = false
		door:SetAttribute("BrandStore", "backdoor")
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = "똑똑 두드리기"
		pr.ObjectText = "???"
		pr.HoldDuration = 0.6
		pr.MaxActivationDistance = 12
		pr.RequiresLineOfSight = false
		pr.Parent = door
	end

	-- ── 공원 (탁구장 쪽 오른쪽 끝): 잔디 · 낮은 울타리 · 야외 콘크리트 탁구대 · 벤치 · 나무 · 뒤 담 ──
	do
		local pa, pb = X1 + 222, XE
		local pw, pcx = pb - pa, (pa + pb) / 2
		local pz0, pz1 = Z1 - 40, Z1 -- 공원 깊이
		p({ Name = "Grass", Size = Vector3.new(pw, 0.3, pz1 - pz0), Position = Vector3.new(pcx, -0.1, (pz0 + pz1) / 2), Color = W(70, 96, 58), Material = Enum.Material.Grass })
		p({ Name = "ParkPath", Size = Vector3.new(6, 0.32, pz1 - pz0), Position = Vector3.new(pcx - pw / 4, -0.08, (pz0 + pz1) / 2), Color = W(150, 140, 124), Material = Enum.Material.Pebble })
		p({ Name = "ParkWall", Size = Vector3.new(pw, 9, 1), Position = Vector3.new(pcx, 4.5, pz0), Color = W(120, 112, 100), Material = Enum.Material.Brick })
		p({ Name = "ParkWall", Size = Vector3.new(1, 9, pz1 - pz0), Position = Vector3.new(pa + 0.5, 4.5, (pz0 + pz1) / 2), Color = W(120, 112, 100), Material = Enum.Material.Brick })
		-- 길 쪽 낮은 울타리 (길 쪽 입구 자리는 비운다)
		for _, seg in ipairs({ { pa, pcx - pw / 4 - 3 }, { pcx - pw / 4 + 3, pb } }) do
			local s0, s1 = seg[1], seg[2]
			p({ Name = "Fence", Size = Vector3.new(s1 - s0, 0.2, 0.2), Position = Vector3.new((s0 + s1) / 2, 2.2, pz1 - 0.3), Color = W(40, 60, 46), Material = Enum.Material.Metal })
			p({ Name = "Fence", Size = Vector3.new(s1 - s0, 0.2, 0.2), Position = Vector3.new((s0 + s1) / 2, 1.1, pz1 - 0.3), Color = W(40, 60, 46), Material = Enum.Material.Metal })
			for fx = s0 + 1, s1 - 0.5, 3 do
				p({ Name = "FencePost", Size = Vector3.new(0.22, 2.6, 0.22), Position = Vector3.new(fx, 1.3, pz1 - 0.3), Color = W(40, 60, 46), Material = Enum.Material.Metal })
			end
		end
		local ps = p({ Name = "ParkSign", Size = Vector3.new(9, 1.6, 0.3), Position = Vector3.new(pcx - pw / 4, 6.4, pz1 - 0.3), Color = W(34, 60, 44), Material = Enum.Material.Wood })
		write(ps, Enum.NormalId.Back, "52 STREET PARK", W(240, 232, 206), PRINT)
		for sx = -1, 1, 2 do
			p({ Name = "SignPost", Size = Vector3.new(0.3, 7, 0.3), Position = Vector3.new(pcx - pw / 4 + sx * 4.2, 3.5, pz1 - 0.3), Color = W(60, 50, 40), Material = Enum.Material.Wood })
		end
		-- 야외 탁구대 (콘크리트 다리 · 초록 상판 · 쇠 그물)
		local tx, tz = pcx + 6, (pz0 + pz1) / 2
		p({ Name = "ParkTable", Size = Vector3.new(5, 0.3, 9), Position = Vector3.new(tx, 2.6, tz), Color = W(40, 96, 70), Material = Enum.Material.Concrete })
		for _, lz in ipairs({ -2.6, 2.6 }) do
			p({ Name = "ParkTableLeg", Size = Vector3.new(3.4, 2.45, 0.8), Position = Vector3.new(tx, 1.22, tz + lz), Color = W(150, 148, 140), Material = Enum.Material.Concrete })
		end
		p({ Name = "ParkTableLine", Size = Vector3.new(0.08, 0.02, 9), Position = Vector3.new(tx, 2.76, tz), Color = W(230, 230, 224), CanCollide = false })
		p({ Name = "ParkNet", Size = Vector3.new(5.4, 0.55, 0.12), Position = Vector3.new(tx, 3.03, tz), Color = W(70, 72, 76), Material = Enum.Material.DiamondPlate })
		p({ Name = "NoClimb", Size = Vector3.new(5.4, 14, 9.4), Position = Vector3.new(tx, 7, tz), Transparency = 1, CanCollide = true, CanQuery = false, CanTouch = false, CastShadow = false })
		-- 벤치 · 나무 · 공원등
		for i, bzz in ipairs({ pz0 + 8, pz0 + 26 }) do
			local bx2 = pb - 8
			p({ Name = "Bench", Size = Vector3.new(1.4, 0.3, 6), Position = Vector3.new(bx2, 1.6, bzz), Color = W(150, 110, 70), Material = Enum.Material.Wood })
			p({ Name = "BenchBack", Size = Vector3.new(0.3, 1.4, 6), Position = Vector3.new(bx2 + 0.6, 2.4, bzz), Color = W(150, 110, 70), Material = Enum.Material.Wood })
			p({ Name = "BenchLeg", Size = Vector3.new(1.2, 1.5, 5.4), Position = Vector3.new(bx2, 0.75, bzz), Color = W(50, 50, 52), Material = Enum.Material.Metal, Transparency = i > 5 and 1 or 0 })
		end
		for _, t in ipairs({ { pa + 8, pz0 + 6 }, { pa + 12, pz0 + 30 }, { pb - 14, pz0 + 17 }, { pcx + 18, pz0 + 5 }, { pcx - 2, pz0 + 34 } }) do
			p({ Name = "Trunk", Size = Vector3.new(0.9, 9, 0.9), Position = Vector3.new(t[1], 4.5, t[2]), Color = W(88, 66, 48), Material = Enum.Material.Wood })
			p({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(8, 7, 8), Position = Vector3.new(t[1], 10.5, t[2]), Color = W(70, 104, 58), Material = Enum.Material.Grass, CanCollide = false })
			p({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(5.5, 5, 5.5), Position = Vector3.new(t[1] + 1.2, 13, t[2] - 0.8), Color = W(86, 120, 66), Material = Enum.Material.Grass, CanCollide = false })
		end
		local pl = p({ Name = "ParkLamp", Size = Vector3.new(0.3, 9, 0.3), Position = Vector3.new(tx - 6, 4.5, tz), Color = W(50, 54, 52), Material = Enum.Material.Metal })
		local _ = pl
		local globe = p({ Name = "LampBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(1.3, 1.3, 1.3), Position = Vector3.new(tx - 6, 9.4, tz), Color = W(255, 220, 160), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
		local pt = Instance.new("PointLight")
		pt.Range = 26
		pt.Brightness = 1.6
		pt.Color = W(255, 214, 150)
		pt.Parent = globe
	end


	-- ── 강변 (RIVERSIDE): 공원 오른쪽으로 길이 이어진다. 야외 탁구 코트 3면 · 관중석 · 푸드트럭 · 강변 데크 · 강 · 건너편 도시 ──
	do
		local XR = 600 -- 새 끝
		local rx0, rcx = XE, (XE + XR) / 2
		local rw = XR - XE
		local wood, woodDark = W(150, 112, 78), W(96, 70, 50)
		-- 땅 · 길 · 인도 이어 붙이기
		p({ Name = "Ground", Size = Vector3.new(rw + 10, 1, 310), Position = Vector3.new(rcx + 5, -1.1, 17), Color = W(70, 68, 64), Material = Enum.Material.Ground })
		p({ Name = "Road", Size = Vector3.new(rw, 0.35, ROAD), Position = Vector3.new(rcx, -0.43, SW1 + ROAD / 2), Color = W(54, 54, 58), Material = Enum.Material.Asphalt })
		for x = rx0 + 8, XR - 14, 12 do
			p({ Name = "LaneDash", Size = Vector3.new(6, 0.02, 0.35), Position = Vector3.new(x, -0.25, mid), Color = W(214, 180, 60), CanCollide = false, Transparency = 0.15 })
		end
		for sz = -1, 1, 2 do
			p({ Name = "EdgeLine", Size = Vector3.new(rw, 0.02, 0.3), Position = Vector3.new(rcx, -0.25, mid + sz * (ROAD / 2 - 1.2)), Color = W(220, 220, 214), CanCollide = false, Transparency = 0.3 })
			p({ Name = "Curb", Size = Vector3.new(rw, 0.62, 0.6), Position = Vector3.new(rcx, -0.3, sz < 0 and SW1 - 0.3 or SW2 + 0.3), Color = W(176, 174, 168), Material = Enum.Material.Concrete })
		end
		p({ Name = "Sidewalk", Size = Vector3.new(rw, 0.6, 24), Position = Vector3.new(rcx, -0.3, Z1 + 13), Color = W(150, 150, 146), Material = Enum.Material.Concrete })
		-- 길 끝: 막다른 길 가드레일 · 줄무늬 판
		for i = 0, 5 do
			p({ Name = "Barrier", Size = Vector3.new(0.6, 1.4, ROAD / 6 - 0.3), Position = Vector3.new(XR - 3, 0.6, SW1 + 2.1 + i * (ROAD / 6)), Color = i % 2 == 0 and W(230, 90, 40) or W(240, 240, 236), Material = Enum.Material.SmoothPlastic })
		end
		local endSign = p({ Name = "RoadEnd", Size = Vector3.new(0.3, 2.2, 7), Position = Vector3.new(XR - 3.2, 3.4, mid), Color = W(30, 30, 34) })
		write(endSign, Enum.NormalId.Left, "DEAD END", W(255, 220, 120), PRINT)
		p({ Name = "Edge", Size = Vector3.new(1, 60, 150), Position = Vector3.new(XR, 30, 100), Transparency = 1, CanCollide = true, CastShadow = false })

		-- 광장 (탁구장 쪽): 바닥 타일 · 뒤 옹벽 · 왼쪽 벽
		local pz0, pz1 = Z1 - 68, Z1 + 1
		p({ Name = "Plaza", Size = Vector3.new(rw, 0.3, pz1 - pz0), Position = Vector3.new(rcx, -0.12, (pz0 + pz1) / 2), Color = W(128, 122, 114), Material = Enum.Material.Slate })
		for x = rx0 + 10, XR - 10, 10 do
			p({ Name = "PlazaSeam", Size = Vector3.new(0.12, 0.02, pz1 - pz0), Position = Vector3.new(x, 0.04, (pz0 + pz1) / 2), Color = W(100, 96, 90), CanCollide = false })
		end
		local wall = p({ Name = "RiverWall", Size = Vector3.new(rw, 12, 1.6), Position = Vector3.new(rcx, 6, pz0 - 0.8), Color = W(118, 112, 104), Material = Enum.Material.Concrete })
		local _ = wall
		p({ Name = "RiverWall", Size = Vector3.new(1.6, 12, Z1 - 40 - pz0), Position = Vector3.new(rx0, 6, (pz0 + Z1 - 40) / 2), Color = W(118, 112, 104), Material = Enum.Material.Concrete })
		-- 옹벽 벽화: 큰 글씨 + 색 띠 (스프레이 느낌)
		local mural = p({ Name = "Mural", Size = Vector3.new(120, 9, 0.1), Position = Vector3.new(440, 6.2, pz0 + 0.05), Color = W(0, 0, 0), Transparency = 1, CanCollide = false })
		write(mural, Enum.NormalId.Back, "STREET PING", W(255, 214, 90), MARKER, { rot = -3 })
		for i, c in ipairs({ W(255, 80, 120), W(70, 225, 255), W(150, 255, 110) }) do
			p({ Name = "MuralStripe", Size = Vector3.new(150, 0.7, 0.06), Position = Vector3.new(440, 1.6 + i * 0.85, pz0 + 0.04), Color = c, CanCollide = false })
		end
		local tag = p({ Name = "MuralTag", Size = Vector3.new(26, 4, 0.1), Position = Vector3.new(545, 7.5, pz0 + 0.05), Color = W(0, 0, 0), Transparency = 1, CanCollide = false })
		write(tag, Enum.NormalId.Back, "since 1998", W(240, 240, 236), HAND, { rot = 4 })

		-- 코트 3면 (탁구대는 서버가 놓는다: x 390 / 440 / 490, z 70). 바닥 칠 · 흰 테두리 · 낮은 펜스 · 조명탑
		for _, tx in ipairs({ 390, 440, 490 }) do
			local tz = 70
			p({ Name = "CourtFloor", Size = Vector3.new(30, 0.05, 54), Position = Vector3.new(tx, 0.05, tz), Color = W(42, 92, 120), Material = Enum.Material.SmoothPlastic, CanCollide = false })
			for sx = -1, 1, 2 do
				p({ Name = "CourtLine", Size = Vector3.new(0.3, 0.02, 54), Position = Vector3.new(tx + sx * 14.8, 0.09, tz), Color = W(236, 236, 230), CanCollide = false })
				p({ Name = "CourtLine", Size = Vector3.new(30, 0.02, 0.3), Position = Vector3.new(tx, 0.09, tz + sx * 26.8), Color = W(236, 236, 230), CanCollide = false })
			end
			-- 코트 옆 낮은 펜스 (앞뒤는 비워서 물러날 자리)
			for sx = -1, 1, 2 do
				p({ Name = "CourtFence", Size = Vector3.new(0.12, 2.4, 30), Position = Vector3.new(tx + sx * 15.6, 1.2, tz), Color = W(40, 46, 50), Material = Enum.Material.DiamondPlate, Transparency = 0.55, CanCollide = false })
				p({ Name = "CourtFenceTop", Size = Vector3.new(0.25, 0.25, 30), Position = Vector3.new(tx + sx * 15.6, 2.45, tz), Color = W(30, 34, 36), Material = Enum.Material.Metal })
			end
			-- 조명탑 2개 (코트를 비춘다)
			for sz = -1, 1, 2 do
				-- 기둥 + 위 가로대 + 어두운 등 몸통 (빛나는 건 아랫면 판만: 멀리서 하얀 막대가 떠 보이지 않게)
				local lx, lz = tx + 15.6, tz + sz * 20
				p({ Name = "LightPole", Size = Vector3.new(0.7, 16, 0.7), Position = Vector3.new(lx, 8, lz), Color = W(60, 64, 66), Material = Enum.Material.Metal })
				p({ Name = "LightArm", Size = Vector3.new(3.4, 0.35, 0.35), Position = Vector3.new(lx - 1.4, 15.8, lz), Color = W(60, 64, 66), Material = Enum.Material.Metal })
				p({ Name = "FloodBody", Size = Vector3.new(2.2, 0.8, 1.3), Position = Vector3.new(lx - 2.6, 15.3, lz), Color = W(44, 46, 50), Material = Enum.Material.Metal })
				local head = p({ Name = "FloodHead", Size = Vector3.new(1.9, 0.08, 1.05), Position = Vector3.new(lx - 2.6, 14.88, lz), Color = W(255, 248, 232), Material = Enum.Material.Neon, CanCollide = false })
				local sl = Instance.new("SpotLight")
				sl.Face = Enum.NormalId.Bottom
				sl.Angle = 75
				sl.Range = 34
				sl.Brightness = 2.2
				sl.Color = W(255, 244, 220)
				sl.Shadows = true
				sl.Parent = head
			end
		end
		-- 관중석 (옹벽 앞, 코트를 본다)
		for row = 0, 3 do
			p({ Name = "Bleacher", Size = Vector3.new(130, 0.8 + row * 0.9, 2.6), Position = Vector3.new(440, (0.8 + row * 0.9) / 2, pz0 + 3 + (3 - row) * 2.6), Color = row % 2 == 0 and W(196, 70, 60) or W(220, 214, 200), Material = Enum.Material.SmoothPlastic })
		end
		-- 전구 줄: 기둥 6개 사이에 처진 줄 (줄 · 기둥이 보이게)
		do
			local spans = { 372, 405, 438, 471, 504, 537 }
			local zS, topY = 99, 11.6
			for _, px in ipairs(spans) do
				p({ Name = "StringPole", Size = Vector3.new(0.45, topY + 0.4, 0.45), Position = Vector3.new(px, (topY + 0.4) / 2, zS), Color = W(46, 46, 48), Material = Enum.Material.Wood })
			end
			for k = 1, #spans - 1 do
				local x0, x1 = spans[k], spans[k + 1]
				local seg = 8
				local prev = Vector3.new(x0, topY, zS)
				for j = 1, seg do
					local tt = j / seg
					local cur = Vector3.new(x0 + (x1 - x0) * tt, topY - math.sin(tt * math.pi) * 1.6, zS)
					local mid2 = (prev + cur) / 2
					p({ Name = "StringWire", Size = Vector3.new(0.09, 0.09, (cur - prev).Magnitude), CFrame = CFrame.lookAt(mid2, cur), Color = W(24, 24, 24), CanCollide = false, CastShadow = false })
					if j < seg then
						local bulb = p({ Name = "StringBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(0.42, 0.42, 0.42), Position = cur - Vector3.new(0, 0.3, 0), Color = (j + k) % 3 == 0 and W(255, 200, 120) or W(255, 236, 190), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
						if j == 4 then
							local pl = Instance.new("PointLight")
							pl.Range = 12
							pl.Brightness = 0.9
							pl.Color = W(255, 214, 160)
							pl.Parent = bulb
						end
					end
					prev = cur
				end
			end
		end
		-- 입구 아치
		for sx = -1, 1, 2 do
			p({ Name = "ArchPost", Size = Vector3.new(1, 10, 1), Position = Vector3.new(352 + sx * 7, 5, 101), Color = W(40, 44, 46), Material = Enum.Material.Metal })
		end
		local arch = p({ Name = "ArchSign", Size = Vector3.new(15.6, 2.4, 0.6), Position = Vector3.new(352, 10.6, 101), Color = W(24, 26, 28), Material = Enum.Material.Metal })
		write(arch, Enum.NormalId.Back, "RIVERSIDE COURTS", W(120, 230, 255), PRINT, { neon = true })
		write(arch, Enum.NormalId.Front, "RIVERSIDE COURTS", W(120, 230, 255), PRINT, { neon = true })
		-- 푸드트럭 2대
		for i, ft in ipairs({ { x = 548, name = "TAKO TRUCK", c = W(255, 140, 60) }, { x = 576, name = "ICE & SODA", c = W(90, 200, 255) } }) do
			local fx, tzc = ft.x, 84
			local col = ft.c
			p({ Name = "TruckBody", Size = Vector3.new(9, 7, 16), Position = Vector3.new(fx, 4.2, tzc), Color = col, Material = Enum.Material.SmoothPlastic })
			p({ Name = "TruckCab", Size = Vector3.new(8.6, 4.6, 4), Position = Vector3.new(fx, 3, tzc - 9.8), Color = col:Lerp(W(255, 255, 255), 0.2), Material = Enum.Material.SmoothPlastic })
			p({ Name = "TruckWindow", Size = Vector3.new(0.1, 3, 9), Position = Vector3.new(fx - 4.55, 4.6, tzc + 1), Color = W(30, 34, 40), Material = Enum.Material.Glass, Transparency = 0.2 })
			local awn = p({ Name = "TruckAwning", Size = Vector3.new(3, 0.2, 10), CFrame = CFrame.new(fx - 5.8, 6.8, tzc + 1) * CFrame.Angles(0, 0, math.rad(-12)), Color = W(240, 240, 236), Material = Enum.Material.Fabric })
			local _2 = awn
			local sign = p({ Name = "TruckSign", Size = Vector3.new(0.1, 1.6, 10), Position = Vector3.new(fx - 4.56, 7.1, tzc + 1), Color = W(20, 20, 22) })
			write(sign, Enum.NormalId.Left, ft.name, col:Lerp(W(255, 255, 255), 0.35), MARKER, { neon = true })
			for _, wz in ipairs({ -7, 6 }) do
				p({ Name = "TruckWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 2.2, 2.2), CFrame = CFrame.new(fx - 4.2, 1.1, tzc + wz) * CFrame.Angles(0, 0, 0), Color = W(24, 24, 26) })
				p({ Name = "TruckWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 2.2, 2.2), CFrame = CFrame.new(fx + 4.2, 1.1, tzc + wz), Color = W(24, 24, 26) })
			end
			local glow = p({ Name = "TruckGlow", Size = Vector3.new(0.2, 0.2, 9), Position = Vector3.new(fx - 4.7, 6.2, tzc + 1), Color = W(255, 230, 170), Material = Enum.Material.Neon, CanCollide = false })
			light(glow, Enum.NormalId.Bottom, 14, 1.4, W(255, 220, 170))
			-- 테이블 · 의자
			for k = 0, 1 do
				local tx2, tz2 = fx - 12, tzc - 4 + k * 9
				p({ Name = "CafeTable", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(tx2, 2.4, tz2) * CFrame.Angles(0, 0, math.rad(90)), Color = W(240, 240, 236) })
				p({ Name = "CafeLeg", Size = Vector3.new(0.25, 2.3, 0.25), Position = Vector3.new(tx2, 1.15, tz2), Color = W(40, 40, 44), Material = Enum.Material.Metal })
				local _3 = i
			end
		end
		-- 화분 나무 (인도 쪽)
		for x = rx0 + 20, XR - 20, 34 do
			p({ Name = "Planter", Size = Vector3.new(4, 1.4, 4), Position = Vector3.new(x, 0.7, Z1 + 20), Color = W(90, 86, 80), Material = Enum.Material.Concrete })
			p({ Name = "Trunk", Size = Vector3.new(0.8, 8, 0.8), Position = Vector3.new(x, 5, Z1 + 20), Color = W(88, 66, 48), Material = Enum.Material.Wood })
			p({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(7, 6, 7), Position = Vector3.new(x, 10, Z1 + 20), Color = W(76, 110, 60), Material = Enum.Material.Grass, CanCollide = false })
			p({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(4.8, 4.4, 4.8), Position = Vector3.new(x + 1, 12.4, Z1 + 19.4), Color = W(92, 128, 70), Material = Enum.Material.Grass, CanCollide = false })
		end
		-- 사람이 걷는 길 (서버가 걷는 사람을 놓는다)
		local lane = p({ Name = "WalkLane", Size = Vector3.new(rw - 30, 0.2, 1), Position = Vector3.new(rcx, 0.05, Z1 + 15), Transparency = 1, CanCollide = false, CanQuery = false })
		lane:SetAttribute("ShopSide", -1)

		-- 건너편: 강변 나무 데크 + 난간 + 전구 · 가로등
		local bz0, bz1 = SW2 + 0.6, FRONT + 6
		p({ Name = "Boardwalk", Size = Vector3.new(rw + 1, 0.5, bz1 - bz0), Position = Vector3.new(rcx + 0.5, -0.25, (bz0 + bz1) / 2), Color = wood, Material = Enum.Material.WoodPlanks })
		p({ Name = "Rail", Size = Vector3.new(rw, 0.3, 0.3), Position = Vector3.new(rcx, 3.4, bz1 - 0.3), Color = woodDark, Material = Enum.Material.Wood })
		p({ Name = "Rail", Size = Vector3.new(rw, 0.15, 0.15), Position = Vector3.new(rcx, 1.9, bz1 - 0.3), Color = W(60, 64, 66), Material = Enum.Material.Metal })
		for x = rx0 + 2, XR - 2, 4 do
			p({ Name = "RailPost", Size = Vector3.new(0.3, 3.6, 0.3), Position = Vector3.new(x, 1.6, bz1 - 0.3), Color = woodDark, Material = Enum.Material.Wood })
		end
		p({ Name = "RiverEdge", Size = Vector3.new(rw, 40, 1), Position = Vector3.new(rcx, 20, bz1 + 0.6), Transparency = 1, CanCollide = true, CastShadow = false })
		for x = rx0 + 14, XR - 10, 30 do
			p({ Name = "LampPole", Size = Vector3.new(0.35, 10, 0.35), Position = Vector3.new(x, 5, bz1 - 1.4), Color = W(40, 44, 42), Material = Enum.Material.Metal })
			local gl = p({ Name = "LampBulb", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), Position = Vector3.new(x, 10.3, bz1 - 1.4), Color = W(255, 220, 160), Material = Enum.Material.Neon, CanCollide = false })
			local pl = Instance.new("PointLight")
			pl.Range = 22
			pl.Brightness = 1.3
			pl.Color = W(255, 210, 150)
			pl.Parent = gl
		end
		for x = rx0 + 20, XR - 20, 40 do
			p({ Name = "Bench", Size = Vector3.new(6, 0.3, 1.4), Position = Vector3.new(x, 1.6, bz1 - 2.6), Color = wood, Material = Enum.Material.Wood })
			p({ Name = "BenchBack", Size = Vector3.new(6, 1.4, 0.3), Position = Vector3.new(x, 2.4, bz1 - 2), Color = wood, Material = Enum.Material.Wood })
			p({ Name = "BenchLeg", Size = Vector3.new(5.4, 1.5, 1.2), Position = Vector3.new(x, 0.75, bz1 - 2.6), Color = W(50, 50, 52), Material = Enum.Material.Metal })
		end

		-- 강: 진짜 물 (지형). 아래 강바닥 판은 물이 안 보이는 곳에서도 강처럼 보이게
		local rz0, rz1 = bz1 + 1, bz1 + 86
		p({ Name = "RiverBed", Size = Vector3.new(rw + 140, 1, rz1 - rz0 + 4), Position = Vector3.new(rcx + 40, -8, (rz0 + rz1) / 2), Color = W(40, 62, 78), Material = Enum.Material.SmoothPlastic, CanCollide = false })
		p({ Name = "Embankment", Size = Vector3.new(rw + 1, 7.5, 1.2), Position = Vector3.new(rcx + 0.5, -4.2, bz1 + 0.4), Color = W(110, 106, 98), Material = Enum.Material.Cobblestone })
		pcall(function()
			local terrain = workspace.Terrain
			terrain:FillBlock(CFrame.new(origin + Vector3.new(rcx + 40, -4.6, (rz0 + rz1) / 2)), Vector3.new(rw + 140, 6.4, rz1 - rz0), Enum.Material.Water)
			terrain.WaterColor = W(46, 84, 100)
			terrain.WaterReflectance = 0.6
			terrain.WaterTransparency = 0.35
			terrain.WaterWaveSize = 0.12
			terrain.WaterWaveSpeed = 8
		end)
		-- 건너편 강둑: 풀 · 나무 줄
		p({ Name = "FarBank", Size = Vector3.new(rw + 140, 2, 60), Position = Vector3.new(rcx + 40, -0.6, rz1 + 30), Color = W(64, 88, 56), Material = Enum.Material.Grass })
		for i = 0, 22 do
			local x = rx0 - 20 + i * 14 + rnd:NextNumber(-3, 3)
			local z = rz1 + 8 + rnd:NextNumber(0, 10)
			local hgt = rnd:NextNumber(8, 13)
			p({ Name = "Trunk", Size = Vector3.new(0.9, hgt, 0.9), Position = Vector3.new(x, hgt / 2, z), Color = W(80, 60, 44), Material = Enum.Material.Wood })
			p({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 8, 9), Position = Vector3.new(x, hgt + 2.4, z), Color = W(58 + i % 3 * 8, 92 + i % 4 * 6, 52), Material = Enum.Material.Grass, CanCollide = false })
		end
		-- 멀리 도시 (창문 불빛 줄)
		for i = 0, 15 do
			local bw, bh = rnd:NextNumber(18, 34), rnd:NextNumber(40, 110)
			local x = rx0 - 30 + i * 24
			local z = rz1 + 70 + rnd:NextNumber(0, 30)
			local tower = p({ Name = "Skyline", Size = Vector3.new(bw, bh, 20), Position = Vector3.new(x, bh / 2, z), Color = W(48 + i % 3 * 6, 52 + i % 2 * 6, 64), Material = Enum.Material.Concrete, CastShadow = false })
			local _4 = tower
			for fy = 6, bh - 4, 7 do
				if rnd:NextNumber() < 0.7 then
					p({ Name = "SkyWin", Size = Vector3.new(bw * rnd:NextNumber(0.3, 0.85), 0.9, 0.1), Position = Vector3.new(x + rnd:NextNumber(-2, 2), fy, z - 10.05), Color = rnd:NextNumber() < 0.8 and W(255, 214, 150) or W(170, 220, 255), Material = Enum.Material.Neon, CanCollide = false, CastShadow = false })
				end
			end
			if i % 5 == 2 then
				p({ Name = "SkyBlink", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, bh + 1, z), Color = W(255, 60, 60), Material = Enum.Material.Neon, CanCollide = false })
			end
		end
		-- 아치 다리 (강을 건넌다, 보기만)
		local bx = XR - 30
		p({ Name = "BridgeDeck", Size = Vector3.new(14, 1.4, rz1 - rz0 + 10), Position = Vector3.new(bx, 9, (rz0 + rz1) / 2), Color = W(70, 74, 80), Material = Enum.Material.Concrete })
		for k = 0, 16 do
			local a = k / 16
			local z = rz0 - 2 + a * (rz1 - rz0 + 4)
			local y = 9.7 + math.sin(a * math.pi) * 16
			for sx = -1, 1, 2 do
				p({ Name = "BridgeArch", Size = Vector3.new(0.9, 1.2, (rz1 - rz0 + 4) / 16 + 0.6), CFrame = CFrame.new(bx + sx * 6.6, y, z) * CFrame.Angles(-math.cos(a * math.pi) * 0.9, 0, 0), Color = W(220, 90, 60), Material = Enum.Material.Metal })
				if k % 2 == 0 and k > 0 and k < 16 then
					p({ Name = "BridgeCable", Size = Vector3.new(0.12, y - 9.7, 0.12), Position = Vector3.new(bx + sx * 6.6, (y + 9.7) / 2, z), Color = W(200, 200, 204), Material = Enum.Material.Metal, CanCollide = false })
				end
			end
			if k % 4 == 0 then
				local lb = p({ Name = "BridgeLight", Shape = Enum.PartType.Ball, Size = Vector3.new(0.6, 0.6, 0.6), Position = Vector3.new(bx, 10.2, z), Color = W(255, 230, 170), Material = Enum.Material.Neon, CanCollide = false })
				local _5 = lb
			end
		end
		for _, pz in ipairs({ rz0 + 18, rz1 - 18 }) do
			p({ Name = "BridgePier", Size = Vector3.new(8, 20, 4), Position = Vector3.new(bx, -1.5, pz), Color = W(120, 116, 108), Material = Enum.Material.Concrete })
		end
	end

	-- ── 디테일: 바닥 (보도블록 줄눈 · 빗물받이 · 물웅덩이 · 덧씌운 아스팔트) · 길가 물건 · 건물 겉 · 비둘기 · 낙엽 ──
	--   지나다니는 데 걸리지 않게 거의 다 부딪히지 않는다 (벤치 · 자판기만 부딪힘)
	do
		local DECO = { CanCollide = false, CanQuery = false, CanTouch = false }
		local function d(props: { [string]: any }): BasePart
			for k, v in pairs(DECO) do
				if props[k] == nil then
					props[k] = v
				end
			end
			return p(props)
		end
		-- 이미 무언가 서 있는 곳 (가로등 · 전봇대 · 탁구장 앞 · 공원) 은 피한다
		local taken: { { number } } = {}
		for x = -XE + 15, XE - 10, 34 do
			table.insert(taken, { x, SW1 - 1.5 })
			table.insert(taken, { x + 17, SW2 + 1.5 })
		end
		for x = -XE + 6, XE - 6, 40 do
			table.insert(taken, { x, SW1 - 3.2 })
		end
		for _, x in ipairs({ cx - 270, cx - 156, cx - 78, cx - 42, cx + 104, cx + 234, cx + 300 }) do
			table.insert(taken, { x, SW2 + 3 })
		end
		table.insert(taken, { cx + 246, SW2 + 6 }) -- 버스 정류장
		local function free(x: number, z: number, r: number): boolean
			if z < SW1 and (math.abs(x - cx) < X1 - cx + 12 or x > X1 + 220) then
				return false -- 탁구장 앞 · 공원
			end
			for _, t in ipairs(taken) do
				if math.abs(t[1] - x) < r + 2 and math.abs(t[2] - z) < r + 2 then
					return false
				end
			end
			return true
		end
		local function take(x: number, z: number)
			table.insert(taken, { x, z })
		end
		-- 길가 물건을 놓을 x 를 찾는다 (가까운 빈 곳)
		local function spot(x: number, z: number, r: number): number?
			for k = 0, 12 do
				for _, sgn in ipairs({ 1, -1 }) do
					local xx = x + sgn * k * 2
					if free(xx, z, r) then
						take(xx, z)
						return xx
					end
				end
			end
			return nil
		end

		-- 1) 보도블록 줄눈 · 연석 쪽 빗물받이
		for x = -XE + 3, XE - 3, 6 do
			if not (math.abs(x - cx) < X1 - cx + 10) and x < X1 + 222 then
				d({ Name = "PaveSeam", Size = Vector3.new(0.1, 0.02, SW1 - Z1 - 1), Position = Vector3.new(x, 0.006, (Z1 + SW1) / 2), Color = W(120, 120, 116), Transparency = 0.35, CastShadow = false })
			end
			d({ Name = "PaveSeam", Size = Vector3.new(0.1, 0.02, FRONT - SW2 - 1), Position = Vector3.new(x + 3, 0.006, (SW2 + FRONT) / 2), Color = W(116, 114, 110), Transparency = 0.35, CastShadow = false })
		end
		for _, zz in ipairs({ Z1 + 6, Z1 + 19 }) do
			for sx = -1, 1, 2 do
				local a, b = sx < 0 and -XE or X1 + 10, sx < 0 and X0 - 10 or X1 + 222
				d({ Name = "PaveSeam", Size = Vector3.new(b - a, 0.02, 0.1), Position = Vector3.new((a + b) / 2, 0.006, zz), Color = W(120, 120, 116), Transparency = 0.35, CastShadow = false })
			end
		end
		d({ Name = "PaveSeam", Size = Vector3.new(XE * 2, 0.02, 0.1), Position = Vector3.new(cx, 0.006, SW2 + 6), Color = W(116, 114, 110), Transparency = 0.35, CastShadow = false })
		for x = -XE + 20, XE - 20, 30 do
			for _, zz in ipairs({ SW1 + 0.8, SW2 - 0.8 }) do
				d({ Name = "Drain", Size = Vector3.new(2.6, 0.03, 1), Position = Vector3.new(x, -0.24, zz), Color = W(34, 34, 36), Material = Enum.Material.DiamondPlate, CastShadow = false })
			end
		end
		-- 2) 찻길: 덧씌운 자국 · 기름 얼룩 · 횡단보도 앞 정지선 · 물웅덩이 (하늘을 비춘다)
		for _ = 1, 10 do
			local x = rnd:NextNumber(-XE + 20, XE - 20)
			if math.abs(x - cx) > 14 then
				d({ Name = "RoadPatch", Size = Vector3.new(rnd:NextNumber(5, 12), 0.02, rnd:NextNumber(3, 7)), Position = Vector3.new(x, -0.245, mid + rnd:NextNumber(-8, 8)), Color = W(44, 44, 47), Material = Enum.Material.Asphalt, CastShadow = false })
			end
		end
		for _ = 1, 14 do
			local x = rnd:NextNumber(-XE + 20, XE - 20)
			if math.abs(x - cx) > 12 then
				d({ Name = "OilStain", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.02, rnd:NextNumber(1.2, 2.6), rnd:NextNumber(1.2, 2.6)), CFrame = CFrame.new(x, -0.243, mid + rnd:NextNumber(-9, 9)) * CFrame.Angles(0, 0, math.rad(90)),
					Color = W(26, 26, 30), Transparency = 0.45, CastShadow = false })
			end
		end
		for sz = -1, 1, 2 do
			d({ Name = "StopLine", Size = Vector3.new(0.6, 0.02, ROAD / 2 - 1.5), Position = Vector3.new(cx + sz * 11.5, -0.244, mid + sz * (ROAD / 4)), Color = W(226, 224, 216), Transparency = 0.15, CastShadow = false })
		end
		for _, pd in ipairs({ { cx - 96, SW1 + 2.2 }, { cx + 140, SW2 - 2.4 }, { cx - 210, SW2 - 2 }, { cx + 86, Z1 + 21 }, { cx - 180, Z1 + 20 }, { cx + 18, mid + 6 } }) do
			d({ Name = "Puddle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.02, rnd:NextNumber(2.5, 4.5), rnd:NextNumber(3.5, 6)), CFrame = CFrame.new(pd[1], pd[2] > SW1 and pd[2] < SW2 and -0.235 or 0.012, pd[2]) * CFrame.Angles(0, 0, math.rad(90)),
				Color = W(70, 78, 92), Material = Enum.Material.Glass, Reflectance = 0.35, Transparency = 0.25, CastShadow = false })
		end

		-- 3) 길가 물건
		local function hydrant(x: number, z: number)
			d({ Name = "Hydrant", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 0.9, 0.9), CFrame = CFrame.new(x, 1, z) * CFrame.Angles(0, 0, math.rad(90)), Color = W(180, 40, 36), Material = Enum.Material.Metal })
			d({ Name = "HydrantCap", Shape = Enum.PartType.Ball, Size = Vector3.new(0.95, 0.7, 0.95), Position = Vector3.new(x, 2.05, z), Color = W(200, 170, 40), Material = Enum.Material.Metal })
			for sx = -1, 1, 2 do
				d({ Name = "HydrantNozzle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 0.4, 0.4), CFrame = CFrame.new(x + sx * 0.55, 1.35, z), Color = W(180, 40, 36), Material = Enum.Material.Metal })
			end
		end
		local function bin(x: number, z: number)
			d({ Name = "Bin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 1.5, 1.5), CFrame = CFrame.new(x, 1.3, z) * CFrame.Angles(0, 0, math.rad(90)), Color = W(46, 74, 60), Material = Enum.Material.Metal })
			d({ Name = "BinLid", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 1.65, 1.65), CFrame = CFrame.new(x, 2.7, z) * CFrame.Angles(0, 0, math.rad(90)), Color = W(36, 58, 48), Material = Enum.Material.Metal })
			d({ Name = "BinBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.56, 1.56), CFrame = CFrame.new(x, 2, z) * CFrame.Angles(0, 0, math.rad(90)), Color = W(200, 180, 90), Material = Enum.Material.Metal })
		end
		local function bike(x: number, z: number, col: Color3, yaw: number)
			local b = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
			for k = -1, 1, 2 do
				d({ Name = "BikeWheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 2.2, 2.2), CFrame = b * CFrame.new(0, 1.1, k * 1.5), Color = W(24, 24, 26), Material = Enum.Material.Rubber })
				d({ Name = "BikeHub", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 0.9, 0.9), CFrame = b * CFrame.new(0, 1.1, k * 1.5), Color = W(170, 170, 172), Material = Enum.Material.Metal, Transparency = 0.5 })
			end
			d({ Name = "BikeFrame", Size = Vector3.new(0.14, 0.14, 2.2), CFrame = b * CFrame.new(0, 1.9, 0) * CFrame.Angles(math.rad(-8), 0, 0), Color = col, Material = Enum.Material.Metal })
			d({ Name = "BikeFrame", Size = Vector3.new(0.14, 1.3, 0.14), CFrame = b * CFrame.new(0, 1.5, 0.3) * CFrame.Angles(math.rad(-20), 0, 0), Color = col, Material = Enum.Material.Metal })
			d({ Name = "BikeSeat", Size = Vector3.new(0.4, 0.15, 0.8), CFrame = b * CFrame.new(0, 2.3, 0.55), Color = W(30, 28, 26), Material = Enum.Material.Leather })
			d({ Name = "BikeBar", Size = Vector3.new(1.4, 0.12, 0.12), CFrame = b * CFrame.new(0, 2.4, -1.3), Color = W(40, 40, 42), Material = Enum.Material.Metal })
			d({ Name = "BikeFork", Size = Vector3.new(0.12, 1.4, 0.12), CFrame = b * CFrame.new(0, 1.75, -1.4), Color = col, Material = Enum.Material.Metal })
		end
		local function rack(x: number, z: number)
			for k = -1, 1 do
				d({ Name = "BikeRack", Size = Vector3.new(0.18, 2.2, 0.18), Position = Vector3.new(x + k * 2.2, 1.1, z - 0.6), Color = W(150, 150, 152), Material = Enum.Material.Metal })
				d({ Name = "BikeRack", Size = Vector3.new(0.18, 2.2, 0.18), Position = Vector3.new(x + k * 2.2, 1.1, z + 0.6), Color = W(150, 150, 152), Material = Enum.Material.Metal })
				d({ Name = "BikeRack", Size = Vector3.new(0.18, 0.18, 1.38), Position = Vector3.new(x + k * 2.2, 2.2, z), Color = W(150, 150, 152), Material = Enum.Material.Metal })
			end
			local bcols = { W(60, 120, 170), W(200, 80, 60), W(230, 220, 200), W(40, 44, 50) }
			bike(x - 1.1, z, bcols[rnd:NextInteger(1, 4)], 0)
			if rnd:NextNumber() < 0.7 then
				bike(x + 1.1, z, bcols[rnd:NextInteger(1, 4)], 180)
			end
		end
		local function postbox(x: number, z: number, yaw: number)
			local b = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0)
			d({ Name = "PostBox", Size = Vector3.new(1.6, 3.2, 1.4), CFrame = b * CFrame.new(0, 1.6, 0), Color = W(190, 40, 40), Material = Enum.Material.Metal, CanCollide = true })
			d({ Name = "PostTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.4, 1.4), CFrame = b * CFrame.new(0, 3.2, 0), Color = W(170, 34, 34), Material = Enum.Material.Metal })
			d({ Name = "PostSlot", Size = Vector3.new(1, 0.14, 0.05), CFrame = b * CFrame.new(0, 2.5, -0.72), Color = W(20, 20, 22) })
			local pl = d({ Name = "PostPlate", Size = Vector3.new(1.2, 0.5, 0.05), CFrame = b * CFrame.new(0, 1.9, -0.72), Color = W(236, 230, 210) })
			write(pl, Enum.NormalId.Front, "POST", W(170, 34, 34), PRINT)
		end
		local function vending(x: number, z: number, face: number, col: Color3, label: string)
			local b = CFrame.new(x, 0, z) * CFrame.Angles(0, face > 0 and math.pi or 0, 0)
			d({ Name = "Vending", Size = Vector3.new(3.2, 6.4, 2.4), CFrame = b * CFrame.new(0, 3.2, 0), Color = col, Material = Enum.Material.SmoothPlastic, CanCollide = true })
			local win = d({ Name = "VendingWindow", Size = Vector3.new(2.4, 3.2, 0.1), CFrame = b * CFrame.new(-0.2, 4, -1.22), Color = W(230, 240, 255), Material = Enum.Material.Neon, Transparency = 0.25, CastShadow = false })
			light(win, Enum.NormalId.Front, 10, 0.9, W(220, 235, 255), 120)
			for r = 0, 2 do
				for c = 0, 3 do
					local cans = { W(200, 40, 40), W(40, 120, 200), W(240, 200, 60), W(60, 170, 90) }
					d({ Name = "Can", Size = Vector3.new(0.32, 0.6, 0.06), CFrame = b * CFrame.new(-1.05 + c * 0.55, 3.0 + r * 0.95, -1.28), Color = cans[(r + c) % 4 + 1], CastShadow = false })
				end
			end
			d({ Name = "VendingSlot", Size = Vector3.new(2.2, 0.7, 0.1), CFrame = b * CFrame.new(-0.2, 1.1, -1.22), Color = W(20, 20, 22) })
			local top = d({ Name = "VendingTop", Size = Vector3.new(3.2, 0.8, 0.08), CFrame = b * CFrame.new(0, 6, -1.24), Color = col:Lerp(W(255, 255, 255), 0.2) })
			write(top, Enum.NormalId.Front, label, W(255, 255, 255), PRINT)
		end
		local function bench(x: number, z: number, face: number)
			local b = CFrame.new(x, 0, z) * CFrame.Angles(0, face > 0 and math.pi or 0, 0)
			d({ Name = "Bench", Size = Vector3.new(6, 0.3, 1.5), CFrame = b * CFrame.new(0, 1.6, 0), Color = W(150, 110, 70), Material = Enum.Material.Wood, CanCollide = true })
			d({ Name = "BenchBack", Size = Vector3.new(6, 1.2, 0.25), CFrame = b * CFrame.new(0, 2.5, 0.7) * CFrame.Angles(math.rad(-10), 0, 0), Color = W(150, 110, 70), Material = Enum.Material.Wood })
			for sx = -1, 1, 2 do
				d({ Name = "BenchLeg", Size = Vector3.new(0.25, 1.5, 1.4), CFrame = b * CFrame.new(sx * 2.6, 0.75, 0), Color = W(46, 46, 50), Material = Enum.Material.Metal })
			end
		end
		local function streetTree(x: number, z: number)
			d({ Name = "TreeGrate", Size = Vector3.new(3.4, 0.04, 3.4), Position = Vector3.new(x, 0.02, z), Color = W(40, 40, 42), Material = Enum.Material.DiamondPlate, CastShadow = false })
			d({ Name = "TreeSoil", Size = Vector3.new(2.6, 0.05, 2.6), Position = Vector3.new(x, 0.03, z), Color = W(70, 56, 44), Material = Enum.Material.Ground, CastShadow = false })
			d({ Name = "Trunk", Size = Vector3.new(0.6, 8, 0.6), Position = Vector3.new(x, 4, z), Color = W(88, 66, 48), Material = Enum.Material.Wood })
			d({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(6, 5, 6), Position = Vector3.new(x, 10, z), Color = W(96, 112, 58), Material = Enum.Material.Grass })
			d({ Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(4, 3.6, 4), Position = Vector3.new(x + 1, 12, z - 0.6), Color = W(150, 120, 50), Material = Enum.Material.Grass }) -- 가을 기운
		end
		-- 탁구장 쪽 인도 (연석 쪽 띠)
		local nz = SW1 - 2.4
		for _, x in ipairs({ -300, -246, -170, -104, 100, 150, 214, 262 }) do
			local xx = spot(cx + x, nz, 1.5)
			if xx then
				bin(xx, nz)
			end
		end
		for _, x in ipairs({ -280, -196, -128, 118, 232 }) do
			local xx = spot(cx + x, nz, 1.2)
			if xx then
				hydrant(xx, nz)
			end
		end
		for _, x in ipairs({ -226, 176 }) do
			local xx = spot(cx + x, nz, 4)
			if xx then
				rack(xx, nz)
			end
		end
		for _, x in ipairs({ -316, -260, -214, -146, -90, 84, 132, 196, 248 }) do
			local xx = spot(cx + x, SW1 - 5.5, 2.5)
			if xx then
				streetTree(xx, SW1 - 5.5)
			end
		end
		do
			local xx = spot(cx + 160, nz, 1.2)
			if xx then
				postbox(xx, nz, 0)
			end
		end
		-- 자판기: 셔터 내린 가게 · 빨래방 앞 (가게 벽에 붙여)
		vending(X1 + 130.5, Z1 + 1.4, 1, W(200, 40, 50), "COLD DRINKS")
		vending(X1 + 134, Z1 + 1.4, 1, W(40, 90, 170), "ICE TEA")
		vending(X1 + 216, Z1 + 1.4, 1, W(230, 230, 226), "COFFEE")
		-- 건너편 인도
		local az = SW2 + 2.6
		for _, x in ipairs({ -310, -236, -160, -60, 30, 82, 260, 300 }) do
			local xx = spot(cx + x, az, 1.5)
			if xx then
				bin(xx, az)
			end
		end
		for _, x in ipairs({ -250, -120, 46, 284 }) do
			local xx = spot(cx + x, az, 1.2)
			if xx then
				hydrant(xx, az)
			end
		end
		for _, x in ipairs({ -284, -138, -20, 70, 270 }) do
			local xx = spot(cx + x, az, 3.5)
			if xx then
				bench(xx, az, -1)
			end
		end
		do
			local xx = spot(cx - 100, az, 4)
			if xx then
				rack(xx, az)
			end
			xx = spot(cx + 8, az, 1.2)
			if xx then
				postbox(xx, az, 180)
			end
		end
		-- 횡단보도: 볼라드 · 길 이름 · 건널목 표지
		for _, zz in ipairs({ SW1 - 0.9, SW2 + 0.9 }) do
			for _, ox in ipairs({ -10.5, -7.5, 7.5, 10.5 }) do
				d({ Name = "Bollard", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.4, 0.7, 0.7), CFrame = CFrame.new(cx + ox, 1.2, zz) * CFrame.Angles(0, 0, math.rad(90)), Color = W(70, 72, 74), Material = Enum.Material.Metal })
				d({ Name = "BollardBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 0.74, 0.74), CFrame = CFrame.new(cx + ox, 2, zz) * CFrame.Angles(0, 0, math.rad(90)), Color = W(230, 200, 60), Material = Enum.Material.Neon, Transparency = 0.2, CastShadow = false })
			end
		end
		local function signPost(x: number, z: number, text: string, col: Color3, w: number, hgt: number, yaw: number, txtCol: Color3?)
			d({ Name = "SignPole", Size = Vector3.new(0.22, hgt, 0.22), Position = Vector3.new(x, hgt / 2, z), Color = W(110, 112, 114), Material = Enum.Material.Metal })
			local sg = d({ Name = "StreetSign", Size = Vector3.new(w, 1.1, 0.12), CFrame = CFrame.new(x, hgt - 0.6, z) * CFrame.Angles(0, math.rad(yaw), 0), Color = col, Material = Enum.Material.Metal })
			write(sg, Enum.NormalId.Front, text, txtCol or W(255, 255, 255), PRINT)
			write(sg, Enum.NormalId.Back, text, txtCol or W(255, 255, 255), PRINT)
		end
		signPost(cx - 13, SW1 - 1.2, "52nd ST", W(30, 100, 60), 4.6, 10, 0)
		signPost(cx + 13, SW2 + 1.2, "52nd ST", W(30, 100, 60), 4.6, 10, 0)
		do -- 건널목 표지 (노란 마름모)
			for _, sp in ipairs({ { cx - 30, SW1 - 1.2, 0 }, { cx + 30, SW2 + 1.2, 180 } }) do
				d({ Name = "SignPole", Size = Vector3.new(0.22, 8, 0.22), Position = Vector3.new(sp[1], 4, sp[2]), Color = W(110, 112, 114), Material = Enum.Material.Metal })
				local dm = d({ Name = "CrossingSign", Size = Vector3.new(2, 2, 0.1), CFrame = CFrame.new(sp[1], 8, sp[2] + (sp[3] == 0 and 0.15 or -0.15)) * CFrame.Angles(0, math.rad(sp[3]), math.rad(45)), Color = W(240, 200, 40), Material = Enum.Material.Metal })
				write(dm, Enum.NormalId.Back, "SLOW", W(30, 30, 30), PRINT, { rot = -45 })
			end
		end
		-- 가로등 기둥 깃발 (번갈아 두 색)
		local bi = 0
		for x = -XE + 15, XE - 10, 34 do
			for _, lz in ipairs({ { x, SW1 - 1.5, 1 }, { x + 17, SW2 + 1.5, -1 } }) do
				if math.abs(lz[1] - cx) > 10 then
					bi += 1
					local col = bi % 2 == 0 and W(170, 60, 50) or W(40, 80, 120)
					d({ Name = "BannerArm", Size = Vector3.new(0.12, 0.12, 2), Position = Vector3.new(lz[1], 11, lz[2] - lz[3] * 1), Color = W(70, 74, 72), Material = Enum.Material.Metal })
					local bn = d({ Name = "Banner", Size = Vector3.new(0.06, 3.6, 1.7), Position = Vector3.new(lz[1], 9.1, lz[2] - lz[3] * 1.05), Color = col, Material = Enum.Material.Fabric, CastShadow = false })
					write(bn, Enum.NormalId.Left, bi % 2 == 0 and "PING\nWEEK" or "52\nST", W(250, 244, 230), PRINT)
					write(bn, Enum.NormalId.Right, bi % 2 == 0 and "PING\nWEEK" or "52\nST", W(250, 244, 230), PRINT)
				end
			end
		end

		-- 4) 건물 겉: 빗물 홈통 · 계량기 상자 · 위성 안테나
		local function facade(xa: number, xb: number, zFront: number, h: number, face: number)
			local zz = zFront + face * 0.45
			d({ Name = "DrainPipe", Size = Vector3.new(0.5, h, 0.5), Position = Vector3.new(xa + 0.6, h / 2, zz), Color = W(120, 122, 118), Material = Enum.Material.Metal })
			d({ Name = "Gutter", Size = Vector3.new(xb - xa, 0.4, 0.5), Position = Vector3.new((xa + xb) / 2, h - 0.9, zFront + face * 0.75), Color = W(110, 112, 108), Material = Enum.Material.Metal })
			if rnd:NextNumber() < 0.5 then
				d({ Name = "MeterBox", Size = Vector3.new(1.4, 1.8, 0.5), Position = Vector3.new(xb - 1.6, 4.4, zFront + face * 0.35), Color = W(170, 168, 158), Material = Enum.Material.Metal })
				for k = 0, 2 do
					d({ Name = "Cable", Size = Vector3.new(0.08, 3.4, 0.08), Position = Vector3.new(xb - 2 + k * 0.4, 7, zFront + face * 0.2), Color = W(24, 24, 26), CastShadow = false })
				end
			end
			if rnd:NextNumber() < 0.45 then
				local dx = xa + (xb - xa) * rnd:NextNumber(0.55, 0.85)
				d({ Name = "Dish", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.4, 2.4), CFrame = CFrame.new(dx, h + 1.6, zFront - face * 2) * CFrame.Angles(0, math.rad(face > 0 and -60 or 120), math.rad(-25)), Color = W(220, 220, 216), Material = Enum.Material.Metal })
				d({ Name = "DishArm", Size = Vector3.new(0.2, 1.6, 0.2), Position = Vector3.new(dx, h + 0.8, zFront - face * 2), Color = W(80, 80, 82), Material = Enum.Material.Metal })
			end
		end
		for _, b in ipairs(near) do
			local e = b :: { any }
			facade(e[1], e[2], Z1, e[3], 1)
		end
		for _, b in ipairs(across) do
			local e = b :: { any }
			facade(e[1], e[2], FRONT, e[3], -1)
		end

		-- 5) 비둘기 (인도 · 전깃줄) · 낙엽
		local function pigeon(pos: Vector3, yaw: number)
			local b = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
			d({ Name = "Pigeon", Shape = Enum.PartType.Ball, Size = Vector3.new(0.55, 0.5, 0.8), CFrame = b * CFrame.new(0, 0.3, 0), Color = W(120, 124, 136), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			d({ Name = "PigeonHead", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = b * CFrame.new(0, 0.6, -0.35), Color = W(90, 110, 104), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			d({ Name = "PigeonBeak", Size = Vector3.new(0.06, 0.06, 0.14), CFrame = b * CFrame.new(0, 0.58, -0.52), Color = W(230, 160, 120), CastShadow = false })
		end
		for _, g in ipairs({ { cx - 120, Z1 + 20 }, { cx + 110, SW2 + 6 }, { cx - 240, SW2 + 5 } }) do
			for _ = 1, 4 do
				pigeon(Vector3.new(g[1] + rnd:NextNumber(-2.5, 2.5), 0, g[2] + rnd:NextNumber(-1.5, 1.5)), rnd:NextNumber(0, math.pi * 2))
			end
		end
		for i = 1, #poles - 1, 3 do
			local a, b2 = poles[i], poles[i + 1]
			for k = 1, 3 do
				local t2 = 0.3 + k * 0.08
				local pos = a:Lerp(b2, t2) - Vector3.new(0, 1.2 * (t2 < 0.5 and 2 * t2 or 2 * (1 - t2)) + 0.05, 0) -- 전깃줄은 가운데가 1.2 처진 두 토막
				pigeon(pos, math.rad(90))
			end
		end
		local leafCols = { W(190, 120, 50), W(170, 80, 40), W(210, 160, 70), W(140, 110, 50) }
		for _, c in ipairs({ { cx - 270, SW2 + 3 }, { cx - 156, SW2 + 3 }, { cx + 104, SW2 + 3 }, { cx + 234, SW2 + 3 }, { cx - 214, SW1 - 5.5 }, { cx + 132, SW1 - 5.5 }, { cx + 248, SW1 - 5.5 } }) do
			for _ = 1, 9 do
				d({ Name = "Leaf", Size = Vector3.new(0.5, 0.02, 0.35), CFrame = CFrame.new(c[1] + rnd:NextNumber(-5, 5), 0.02, c[2] + rnd:NextNumber(-4, 4)) * CFrame.Angles(0, rnd:NextNumber(0, math.pi), 0),
					Color = leafCols[rnd:NextInteger(1, 4)], CastShadow = false })
			end
		end
	end

	-- 해 질 녘: 하늘은 노을, 가로등 · 간판 불이 켜져 있다 (실내는 천장이 막아 그대로)
	local L = game:GetService("Lighting")
	L.ClockTime = 17.3 -- 노을빛은 그대로, 너무 어둡지 않게
	L.GeographicLatitude = 37
	-- 재질이 하늘 · 주변을 비추게 (유리 · 매끈한 바닥 · 차가 진짜처럼) + 노을 햇살
	L.EnvironmentDiffuseScale = 1
	L.EnvironmentSpecularScale = 1
	if not L:FindFirstChild("TownSunRays") then
		local sr = Instance.new("SunRaysEffect")
		sr.Name = "TownSunRays"
		sr.Intensity = 0.05
		sr.Spread = 0.55
		sr.Parent = L
	end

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
