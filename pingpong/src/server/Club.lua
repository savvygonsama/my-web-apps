--!strict
-- 동네 탁구장 건물 (껍데기 · 소품 · 간판). 탁구대는 PingServer 가 따로 놓는다
-- 오픈 월드로 키울 때: Config.CLUB_ORIGIN 만 바꾸면 건물 · 탁구대 · 시작 자리가 같이 옮겨진다
--   Club.build(부모 폴더, 기준점) → 건물 Model
-- 분위기: 낮은 천장 · 형광등 · 아래는 초록 페인트, 위는 누런 벽 · 낡은 마루
--   벽엔 손으로 쓴 안내문, 대회 현수막, 시계, 트로피 선반. 입구엔 카운터 · 소파 · 정수기 · 자판기 · 신발장
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local Club = {}

local W = Color3.fromRGB
local PAPER = W(242, 236, 218)
local INK = W(52, 52, 58)
local HAND = Enum.Font.PatrickHand -- 손글씨 (그래서 건물 안 글씨는 영어: 한글은 손글씨 글꼴이 안 된다)
local MARKER = Enum.Font.PermanentMarker -- 매직으로 칠한 간판
local PRINT = Enum.Font.Oswald -- 인쇄된 현수막 · 바깥 간판

function Club.build(parent: Instance, origin: Vector3): Model
	local C = Config.CLUB
	local X0, X1, Z0, Z1, H = C.x0, C.x1, C.z0, C.z1, C.h
	local m = Instance.new("Model")
	m.Name = "Club"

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
	-- 판에 글씨 (기울이기 · 바래기)
	local function write(part: BasePart, face: Enum.NormalId, text: string, color: Color3, font: Enum.Font?, opts: { [string]: any }?)
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 50
		sg.LightInfluence = 1
		sg.Parent = part
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.9, 0.86)
		t.Position = UDim2.fromScale(0.05, 0.07)
		t.Font = font or HAND
		t.TextScaled = true
		t.TextWrapped = true
		t.Text = text
		t.TextColor3 = color
		t.TextTransparency = (opts and opts.fade) or 0.08
		t.Rotation = (opts and opts.rot) or 0
		t.TextXAlignment = (opts and opts.left) and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		t.Parent = sg
		return t
	end
	-- 벽에 붙은 종이 한 장 (살짝 비뚤게)
	local function paper(pos: Vector3, facing: Vector3, w: number, h: number, text: string, rot: number, col: Color3?)
		local cf = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, 0, math.rad(rot))
		local q = p({ Name = "Paper", Size = Vector3.new(w, h, 0.03), CFrame = cf, Color = col or PAPER, CanCollide = false })
		write(q, Enum.NormalId.Front, text, INK, HAND, { left = true })
		-- 테이프 두 조각
		for sx = -1, 1, 2 do
			p({ Name = "Tape", Size = Vector3.new(0.5, 0.18, 0.035), CFrame = cf * CFrame.new(sx * (w / 2 - 0.15), h / 2 - 0.05, -0.005) * CFrame.Angles(0, 0, math.rad(sx * 30)), Color = W(230, 222, 190), Transparency = 0.25, CanCollide = false })
		end
		return q
	end

	local cx, cz = (X0 + X1) / 2, (Z0 + Z1) / 2
	local SX, SZ = X1 - X0, Z1 - Z0

	-- ── 바닥: 낡은 마루 + 군데군데 닳은 자국 ──
	p({ Name = "Floor", Size = Vector3.new(SX, 1, SZ), Position = Vector3.new(cx, -0.5, cz), Color = W(138, 98, 64), Material = Enum.Material.WoodPlanks })
	local rnd = Random.new(7)
	for _ = 1, 14 do
		p({ Name = "Worn", Size = Vector3.new(rnd:NextNumber(3, 9), 0.02, rnd:NextNumber(2, 6)), Position = Vector3.new(rnd:NextNumber(X0 + 4, X1 - 4), 0.01, rnd:NextNumber(Z0 + 4, Z1 - 4)), Color = W(160, 122, 84), Material = Enum.Material.Wood, Transparency = 0.55, CanCollide = false, CastShadow = false })
	end

	-- ── 벽: 아래 1.2m 초록 페인트 · 위는 누렇게 바랜 미장 · 사이에 짙은 띠 ──
	local LOW = 4.2
	local function wall(a: Vector3, b: Vector3, face: Vector3)
		-- a → b 를 따라 세운다. face = 안쪽 방향
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, mid + face)
		p({ Name = "WallLow", Size = Vector3.new(len, LOW, 1), CFrame = cf * CFrame.new(0, LOW / 2, 0.5), Color = W(62, 104, 80), Material = Enum.Material.Plastic })
		p({ Name = "WallBand", Size = Vector3.new(len, 0.25, 1.06), CFrame = cf * CFrame.new(0, LOW, 0.5), Color = W(38, 64, 50) })
		p({ Name = "WallHigh", Size = Vector3.new(len, H - LOW, 1), CFrame = cf * CFrame.new(0, LOW + (H - LOW) / 2, 0.5), Color = W(214, 202, 172), Material = Enum.Material.Plaster })
	end
	wall(Vector3.new(X0, 0, Z0), Vector3.new(X1, 0, Z0), Vector3.new(0, 0, 1)) -- 안쪽 벽
	wall(Vector3.new(X0, 0, Z0), Vector3.new(X0, 0, Z1), Vector3.new(1, 0, 0))
	wall(Vector3.new(X1, 0, Z0), Vector3.new(X1, 0, Z1), Vector3.new(-1, 0, 0))
	-- 앞벽: 가운데 유리문 자리를 비운다
	local DOOR = 7
	wall(Vector3.new(X0, 0, Z1), Vector3.new(cx - DOOR / 2, 0, Z1), Vector3.new(0, 0, -1))
	wall(Vector3.new(cx + DOOR / 2, 0, Z1), Vector3.new(X1, 0, Z1), Vector3.new(0, 0, -1))
	p({ Name = "Lintel", Size = Vector3.new(DOOR, H - 8, 1), Position = Vector3.new(cx, 8 + (H - 8) / 2, Z1 + 0.5), Color = W(214, 202, 172), Material = Enum.Material.Plaster })
	-- 유리문 두 짝 (닫혀 있다) + 손잡이 + "영업중" 종이
	for sx = -1, 1, 2 do
		p({ Name = "DoorFrame", Size = Vector3.new(DOOR / 2, 8, 0.3), Position = Vector3.new(cx + sx * DOOR / 4, 4, Z1 + 0.5), Color = W(170, 172, 176), Material = Enum.Material.Metal })
		p({ Name = "DoorGlass", Size = Vector3.new(DOOR / 2 - 0.5, 7.4, 0.32), Position = Vector3.new(cx + sx * DOOR / 4, 4.05, Z1 + 0.5), Color = W(150, 190, 200), Material = Enum.Material.Glass, Transparency = 0.55 })
		p({ Name = "DoorHandle", Size = Vector3.new(0.12, 1.6, 0.5), Position = Vector3.new(cx + sx * 0.4, 4, Z1 + 0.2), Color = W(200, 200, 205), Material = Enum.Material.Metal })
	end
	paper(Vector3.new(cx - 1.8, 5.2, Z1 + 0.3), Vector3.new(0, 0, -1), 1.6, 1.1, "OPEN\ntill 11 pm", -3)
	-- 얼룩 (벽 위쪽 누런 자국)
	for _ = 1, 10 do
		local onX = rnd:NextNumber() < 0.5
		local s = rnd:NextNumber(2, 5)
		local pos = onX and Vector3.new(rnd:NextNumber() < 0.5 and X0 + 1.02 or X1 - 1.02, rnd:NextNumber(LOW + 2, H - 2), rnd:NextNumber(Z0 + 5, Z1 - 5))
			or Vector3.new(rnd:NextNumber(X0 + 5, X1 - 5), rnd:NextNumber(LOW + 2, H - 2), Z0 + 1.02)
		p({ Name = "Stain", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.02, s, s * 0.8), CFrame = CFrame.new(pos) * (onX and CFrame.identity or CFrame.Angles(0, math.rad(90), 0)), Color = W(176, 152, 108), Transparency = 0.6, CanCollide = false, CastShadow = false })
	end

	-- ── 옆벽 창문: 하얀 틀 + 반쯤 내린 블라인드 ──
	for z = Z0 + 14, Z1 - 14, 20 do
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx < 0 and X0 + 1 or X1 - 1
			p({ Name = "WindowFrame", Size = Vector3.new(0.3, 4.4, 8.4), Position = Vector3.new(x + sx * 0.05, 9.6, z), Color = W(232, 232, 226) })
			p({ Name = "WindowGlass", Size = Vector3.new(0.32, 4, 8), Position = Vector3.new(x + sx * 0.05, 9.6, z), Color = W(190, 220, 235), Material = Enum.Material.Glass, Transparency = 0.2 })
			for k = 0, 5 do
				p({ Name = "Blind", Size = Vector3.new(0.05, 0.28, 8), CFrame = CFrame.new(x - sx * 0.25, 11.6 - k * 0.34, z) * CFrame.Angles(0, 0, math.rad(sx * 35)), Color = W(226, 218, 196), CanCollide = false, CastShadow = false })
			end
		end
	end

	-- ── 천장: 낮은 텍스 판 + 줄눈 + 물 샌 자국 + 배관 ──
	p({ Name = "Ceiling", Size = Vector3.new(SX, 1, SZ), Position = Vector3.new(cx, H + 0.5, cz), Color = W(214, 210, 196), Material = Enum.Material.Plaster })
	for x = X0 + 6, X1 - 6, 6 do
		p({ Name = "Grid", Size = Vector3.new(0.12, 0.06, SZ), Position = Vector3.new(x, H - 0.03, cz), Color = W(160, 158, 150), CanCollide = false, CastShadow = false })
	end
	for z = Z0 + 6, Z1 - 6, 6 do
		p({ Name = "Grid", Size = Vector3.new(SX, 0.06, 0.12), Position = Vector3.new(cx, H - 0.03, z), Color = W(160, 158, 150), CanCollide = false, CastShadow = false })
	end
	for _ = 1, 7 do
		local s = rnd:NextNumber(2, 4.5)
		p({ Name = "Leak", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.02, s, s), CFrame = CFrame.new(rnd:NextNumber(X0 + 6, X1 - 6), H - 0.07, rnd:NextNumber(Z0 + 6, Z1 - 6)) * CFrame.Angles(0, 0, math.rad(90)), Color = W(186, 160, 112), Transparency = 0.45, CanCollide = false, CastShadow = false })
	end
	for _, x in ipairs({ X0 + 3, X1 - 3 }) do
		p({ Name = "Pipe", Shape = Enum.PartType.Cylinder, Size = Vector3.new(SZ - 2, 0.6, 0.6), CFrame = CFrame.new(x, H - 0.8, cz) * CFrame.Angles(0, math.rad(90), 0), Color = W(150, 150, 146), Material = Enum.Material.Metal, CanCollide = false })
	end

	-- ── 입구 쪽 형광등 (탁구대마다 달린 등은 PingServer 가 단다) ──
	for _, x in ipairs({ cx - 22, cx + 22 }) do
		local lamp = p({ Name = "Tube", Size = Vector3.new(0.35, 0.2, 8), Position = Vector3.new(x, H - 0.4, Z1 - 12), Color = W(236, 246, 240), Material = Enum.Material.Neon, CanCollide = false })
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Bottom
		sl.Range = 22
		sl.Brightness = 1.4
		sl.Angle = 120
		sl.Color = W(232, 244, 236)
		sl.Parent = lamp
	end

	-- ── 안쪽 벽: 손으로 칠한 간판 · 대회 현수막 · 시계 · 트로피 선반 ──
	local back = Z0 + 1.05
	local sign = p({ Name = "ClubSign", Size = Vector3.new(26, 3.6, 0.25), CFrame = CFrame.new(cx, H - 3.4, back + 0.1) * CFrame.Angles(0, 0, math.rad(0.6)), Color = W(236, 226, 196), Material = Enum.Material.Wood })
	write(sign, Enum.NormalId.Back, C.name, W(168, 40, 36), MARKER, { fade = 0.12 })
	local ban = p({ Name = "Banner", Size = Vector3.new(30, 2.6, 0.06), CFrame = CFrame.new(cx, 8.2, back + 0.05) * CFrame.Angles(0, 0, math.rad(-0.8)), Color = W(238, 238, 232), Material = Enum.Material.Fabric, CanCollide = false })
	write(ban, Enum.NormalId.Back, "7th District Cup  -  Table Tennis Open", W(30, 60, 130), PRINT, { fade = 0.25 })
	-- 시계
	local clock = p({ Name = "Clock", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2.2, 2.2), CFrame = CFrame.new(cx + 18, H - 3.6, back + 0.15) * CFrame.Angles(0, math.rad(90), 0), Color = W(244, 244, 240) })
	clock.Name = "Clock"
	for i, ang in ipairs({ 60, 200 }) do
		local len = i == 1 and 0.55 or 0.8
		p({ Name = "Hand", Size = Vector3.new(0.08, len, 0.05), CFrame = CFrame.new(cx + 18, H - 3.6, back + 0.32) * CFrame.Angles(0, 0, math.rad(-ang)) * CFrame.new(0, len / 2, 0), Color = W(30, 30, 30), CanCollide = false })
	end
	-- 트로피 선반 (왼쪽)
	for k = 0, 1 do
		local y = 5.2 + k * 1.9
		p({ Name = "Shelf", Size = Vector3.new(8, 0.18, 1.1), Position = Vector3.new(cx - 26, y, back + 0.55), Color = W(120, 84, 52), Material = Enum.Material.Wood })
		for i = 0, 4 do
			local th = 0.8 + ((i + k) % 3) * 0.25
			local tx = cx - 29 + i * 1.5
			p({ Name = "TrophyBase", Size = Vector3.new(0.5, 0.25, 0.5), Position = Vector3.new(tx, y + 0.21, back + 0.55), Color = W(70, 50, 36), Material = Enum.Material.Wood })
			p({ Name = "Trophy", Shape = Enum.PartType.Cylinder, Size = Vector3.new(th, 0.32, 0.32), CFrame = CFrame.new(tx, y + 0.33 + th / 2, back + 0.55) * CFrame.Angles(0, 0, math.rad(90)), Color = (i + k) % 3 == 0 and W(200, 200, 205) or W(212, 172, 72), Material = Enum.Material.Foil })
		end
	end
	-- 오른쪽: 규칙 · 회비 안내 종이
	paper(Vector3.new(cx + 26, 7.4, back + 0.06), Vector3.new(0, 0, 1), 3, 3.6, "HOUSE RULES\n- games to 11\n- 10-10? win by 2\n- 2 serves each", 2)
	paper(Vector3.new(cx + 30, 6.8, back + 0.06), Vector3.new(0, 0, 1), 2.6, 3, "Monthly fee\nadults 50,000\nstudents 30,000\n(ask at desk)", -3)

	-- ── 옆벽: 안내문 몇 장 ──
	paper(Vector3.new(X0 + 1.06, 6.6, cz - 20), Vector3.new(1, 0, 0), 2.6, 2.2, "INDOOR SHOES\nONLY!!", -2)
	paper(Vector3.new(X0 + 1.06, 6.4, cz + 30), Vector3.new(1, 0, 0), 2.8, 2.4, "put your balls\nback in the basket\n- the boss", 3)
	paper(Vector3.new(X1 - 1.06, 6.8, cz - 10), Vector3.new(-1, 0, 0), 2.8, 2.2, "robot broken?\ntell the desk.\ndon't kick it", -1.5)
	paper(Vector3.new(X1 - 1.06, 6.3, cz + 34), Vector3.new(-1, 0, 0), 2.6, 2, "Weekend league\nsign up at desk", 2.5, W(250, 238, 160))

	-- ── 입구 (앞쪽) 소품 ──
	local front = Z1 - 1
	-- 카운터 (오른쪽)
	local cX = cx + 16
	p({ Name = "Counter", Size = Vector3.new(12, 3.4, 2.6), Position = Vector3.new(cX, 1.7, front - 7), Color = W(112, 78, 50), Material = Enum.Material.Wood })
	p({ Name = "CounterTop", Size = Vector3.new(12.4, 0.2, 3), Position = Vector3.new(cX, 3.5, front - 7), Color = W(196, 178, 146), Material = Enum.Material.Wood })
	p({ Name = "Monitor", Size = Vector3.new(1.6, 1.3, 1.2), Position = Vector3.new(cX + 3, 4.25, front - 6.6), Color = W(196, 190, 176) })
	p({ Name = "BallBox", Size = Vector3.new(1.6, 0.8, 1), Position = Vector3.new(cX - 3, 4, front - 7), Color = W(230, 120, 40), Material = Enum.Material.Cardboard })
	local cs = paper(Vector3.new(cX, 2.3, front - 8.32), Vector3.new(0, 0, -1), 3, 1.2, "DESK", 0)
	cs.Name = "CounterSign"
	-- 소파 (왼쪽, 벽에 붙여서 안쪽을 본다)
	local sX = cx - 20
	local leather = W(74, 46, 36)
	p({ Name = "SofaSeat", Size = Vector3.new(8, 1.5, 3), Position = Vector3.new(sX, 1.05, front - 2), Color = leather, Material = Enum.Material.Leather })
	p({ Name = "SofaBack", Size = Vector3.new(8, 3, 0.9), Position = Vector3.new(sX, 2.4, front - 0.6), Color = leather, Material = Enum.Material.Leather })
	for sx = -1, 1, 2 do
		p({ Name = "SofaArm", Size = Vector3.new(0.8, 2.2, 3), Position = Vector3.new(sX + sx * 4.2, 1.6, front - 2), Color = leather, Material = Enum.Material.Leather })
	end
	p({ Name = "SofaTape", Size = Vector3.new(1.2, 0.04, 0.8), CFrame = CFrame.new(sX + 1.6, 1.82, front - 2.3) * CFrame.Angles(0, math.rad(20), 0), Color = W(170, 170, 160), CanCollide = false })
	-- 정수기
	p({ Name = "WaterBody", Size = Vector3.new(1.6, 3.6, 1.6), Position = Vector3.new(sX - 7, 1.8, front - 1.2), Color = W(232, 232, 228) })
	p({ Name = "WaterBottle", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.8, 1.3, 1.3), CFrame = CFrame.new(sX - 7, 4.5, front - 1.2) * CFrame.Angles(0, 0, math.rad(90)), Color = W(120, 180, 230), Material = Enum.Material.Glass, Transparency = 0.35 })
	-- 신발장 (문 왼쪽)
	p({ Name = "ShoeRack", Size = Vector3.new(5, 3, 1.4), Position = Vector3.new(cx - 7, 1.5, front - 0.8), Color = W(150, 116, 80), Material = Enum.Material.Wood })
	for i = 0, 3 do
		p({ Name = "RackShoe", Size = Vector3.new(0.7, 0.4, 1), Position = Vector3.new(cx - 8.8 + i * 1.2, 3.2, front - 0.9), Color = ({ W(240, 240, 240), W(40, 40, 50), W(200, 60, 60), W(60, 90, 160) })[i + 1] })
	end
	-- 자판기 (오른쪽 구석)
	local vX = X1 - 4
	p({ Name = "Vending", Size = Vector3.new(4, 7, 2.6), Position = Vector3.new(vX, 3.5, front - 1.5), Color = W(176, 46, 44) })
	local vg = p({ Name = "VendingGlass", Size = Vector3.new(2.6, 4, 0.1), Position = Vector3.new(vX - 0.4, 4.4, front - 2.83), Color = W(220, 236, 230), Material = Enum.Material.Neon, Transparency = 0.35 })
	write(vg, Enum.NormalId.Front, "DRINKS", W(40, 40, 40), PRINT, { fade = 0.3 })
	-- 선풍기 (옆벽 쪽)
	for _, fx in ipairs({ X0 + 4, X1 - 9 }) do
		local fz = Z1 - 14
		p({ Name = "FanPole", Size = Vector3.new(0.25, 4, 0.25), Position = Vector3.new(fx, 2, fz), Color = W(220, 220, 214) })
		p({ Name = "FanBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.6, 1.6), CFrame = CFrame.new(fx, 0.1, fz) * CFrame.Angles(0, 0, math.rad(90)), Color = W(220, 220, 214) })
		p({ Name = "FanHead", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 2, 2), CFrame = CFrame.new(fx, 4.4, fz) * CFrame.Angles(0, math.rad(fx < cx and 0 or 180), 0), Color = W(150, 200, 220), Transparency = 0.3 })
	end
	-- 벽 따라 플라스틱 의자 몇 개
	for _, z in ipairs({ cz - 30, cz + 8, cz + 40 }) do
		for _, x in ipairs({ X0 + 2.2, X1 - 2.2 }) do
			p({ Name = "StoolSeat", Size = Vector3.new(1.4, 0.2, 1.4), Position = Vector3.new(x, 1.6, z), Color = W(40, 110, 170) })
			p({ Name = "StoolLeg", Size = Vector3.new(1.1, 1.5, 1.1), Position = Vector3.new(x, 0.75, z), Color = W(40, 110, 170), Transparency = 0.15 })
		end
	end

	-- ── 바깥: 문 위 간판 + 앞 인도 (나중에 동네를 붙일 자리) ──
	local out = p({ Name = "OutsideSign", Size = Vector3.new(22, 3, 0.8), Position = Vector3.new(cx, 10, Z1 + 1.5), Color = W(240, 240, 236) })
	write(out, Enum.NormalId.Back, C.name, W(26, 70, 150), PRINT, { fade = 0 })
	p({ Name = "Sidewalk", Size = Vector3.new(SX + 20, 0.6, 24), Position = Vector3.new(cx, -0.3, Z1 + 13), Color = W(150, 150, 146), Material = Enum.Material.Concrete })

	-- ── 실내 빛: 조금 누렇고 어둑하게 ──
	local L = game:GetService("Lighting")
	L.Ambient = W(104, 100, 92)
	L.OutdoorAmbient = W(128, 126, 120)
	L.Brightness = 1
	L.EnvironmentDiffuseScale = 0.4
	L.EnvironmentSpecularScale = 0.2

	m.Parent = parent
	return m
end

return Club
