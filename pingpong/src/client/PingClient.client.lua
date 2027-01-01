-- 탁구 화면: 공 그리기 · 카메라 · 노리기 (누른 곳으로 친다) · 기술/서브 고르기 · 몸 동작 · 능력 · 라켓
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Ball = require(ReplicatedStorage:WaitForChild("Ball"))
local RacketModel = require(ReplicatedStorage:WaitForChild("RacketModel"))
RacketModel.preload()
local ShoeModel = require(ReplicatedStorage:WaitForChild("ShoeModel"))
ShoeModel.preload()
local P = Config.Phys
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = remotes:WaitForChild("Request") :: RemoteEvent
local StateEv = remotes:WaitForChild("State") :: RemoteEvent
local MatchEv = remotes:WaitForChild("Match") :: RemoteEvent
local LaunchEv = remotes:WaitForChild("Launch") :: RemoteEvent
local SwingEv = remotes:WaitForChild("Swing") :: RemoteEvent
local ToastEv = remotes:WaitForChild("Toast") :: RemoteEvent
local OpenEv = remotes:WaitForChild("Open") :: RemoteEvent

local player = Players.LocalPlayer
local me: any = { level = 1, xp = 0, xpNeed = 100, points = 0, stats = {}, coins = 0, rackets = { basic = true }, racket = "basic", wins = 0, losses = 0, owns = {}, rubbers = { flat = true }, front = "flat", back = "flat", fc = "red", bc = "black", skills = { drive = true, block = true, basic = true }, story = 0, shoes = { sneaker = true }, shoe = "sneaker" }

local function now(): number
	return workspace:GetServerTimeNow()
end

-- 탁구대 위치 (Config.Tables 순서 = 서버와 같다)
local TABLE_POS: { Vector3 } = {}
for i, d in ipairs(Config.Tables) do
	TABLE_POS[i] = d.pos
end
-- 탁구대 기준 (물리 칸) → 세계 (보이는 크기)
local function W(o: Vector3, p: Vector3): Vector3
	return Config.toWorld(o, p)
end
local function sideSign(side: string): number
	return side == "A" and -1 or 1
end

------------------------------------------------------------------------
-- 화면 도구
------------------------------------------------------------------------
local GOLD = Color3.fromRGB(255, 214, 110)
local DARK = Color3.fromRGB(18, 22, 32)
local function new(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	o.Parent = props.Parent
	return o
end
local function corner(r: number): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end
local function stroke(c: Color3, t: number): UIStroke
	return new("UIStroke", { Color = c, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function label(props: { [string]: any }): TextLabel
	local base = { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.6, TextSize = 16 }
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end
local function button(props: { [string]: any }, onClick: () -> ()): TextButton
	local base = { BackgroundColor3 = DARK, BackgroundTransparency = 0.12, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextSize = 15, AutoButtonColor = true }
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = new("TextButton", base, { corner(10), stroke(Color3.fromRGB(255, 255, 255), 1) })
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 0.7
	end
	-- 누르면 살짝 눌렸다 튀어 오른다 (손맛)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local down = TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local up = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, down, { Scale = 0.94 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(sc, up, { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		if sc.Scale < 1 then
			TweenService:Create(sc, up, { Scale = 1 }):Play()
		end
	end)
	b.Activated:Connect(onClick)
	return b
end

local gui = new("ScreenGui", { Name = "Ping", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

------------------------------------------------------------------------
-- 화면 꾸미기 (한 곳에서 전체): 길거리 포스터 느낌
--   거의 검은 판 · 모서리 각지게 · 굵은 검은 테두리 · 강조는 형광 연두 하나 · 좁고 굵은 포스터 글꼴 · 이모지 없음
--   모든 글자 · 판이 화면에 붙는 순간 여기서 바꾼다 (나중에 글자 · 색이 바뀌어도 다시)
------------------------------------------------------------------------
do
	local UI_INK = Color3.fromRGB(17, 17, 17)
	local BONE = Color3.fromRGB(238, 234, 222)
	local ACID = Color3.fromRGB(212, 255, 64)
	-- 제목 · 숫자: 굵은 기울임 (스포츠 중계 · 운동화 광고 느낌). 본문: 로블록스 기본 UI 글꼴 (Builder Sans)
	local POSTER = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
	local POSTER_MED = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
	local function near(a: Color3, b: Color3, d: number): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < d
	end
	local function lum(c: Color3): number
		return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	end
	-- 색 바꾸기 (두 번 해도 같다)
	local function mapBg(c: Color3): Color3
		if near(c, UI_INK, 0.02) or near(c, ACID, 0.02) or near(c, BONE, 0.02) then
			return c
		end
		local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		if lum(c) < 0.24 and mx - mn < 0.16 then
			return UI_INK -- 어두운 회색 · 남색 판은 다 먹색
		end
		if near(c, Color3.fromRGB(255, 214, 110), 0.2) then
			return ACID
		end
		if mx - mn > 0.25 then
			return c:Lerp(UI_INK, 0.3) -- 쨍한 버튼 색은 한 톤 죽인다
		end
		return c
	end
	local function mapText(c: Color3): Color3
		if near(c, Color3.fromRGB(255, 214, 110), 0.2) then
			return ACID
		end
		if lum(c) > 0.92 then
			return BONE
		end
		return c
	end
	-- 이모지 빼기: 자리를 차지하는 몇 개만 글자로 바꾸고 나머지는 지운다
	local EMOJI_SWAP = { ["➕"] = "+", ["➖"] = "-", ["❓"] = "?", ["🔺"] = "+", ["🔻"] = "-", ["💰"] = "$", ["⭐"] = "XP" }
	-- 글자 전체가 이모지 하나뿐인 칸 (아이콘 자리)
	local WHOLE_SWAP = { ["🔒"] = "X", ["💎"] = "PASS" }
	local function cleanText(t: string): string
		if t == "" then
			return t
		end
		local trimmed = t:gsub("^%s+", ""):gsub("%s+$", "")
		if WHOLE_SWAP[trimmed] then
			return WHOLE_SWAP[trimmed]
		end
		local out = {}
		for _, cp in utf8.codes(t) do
			local ch = utf8.char(cp)
			local swap = EMOJI_SWAP[ch]
			if swap then
				table.insert(out, swap)
			elseif (cp >= 0x1F000 and cp <= 0x1FAFF) or (cp >= 0x2600 and cp <= 0x27BF) or (cp >= 0x2B00 and cp <= 0x2BFF)
				or (cp >= 0x2190 and cp <= 0x21FF) or (cp >= 0x2300 and cp <= 0x23FF) or (cp >= 0x25A0 and cp <= 0x25FF)
				or cp == 0xFE0F or cp == 0x200D or cp == 0x20E3 then
				-- 지움
			else
				table.insert(out, ch)
			end
		end
		local r = table.concat(out)
		r = r:gsub("^[%s]+", ""):gsub("[%s]+$", ""):gsub("  +", " "):gsub("\n ", "\n"):gsub(" \n", "\n")
		return r
	end
	local function hasPanelBehind(o: Instance): boolean
		local q = o.Parent
		while q and q ~= gui do
			if q:IsA("GuiObject") and q.BackgroundTransparency < 0.5 then
				return true
			end
			q = q.Parent
		end
		return false
	end
	local function themeText(o: any)
		local tt = cleanText(o.Text)
		if tt ~= o.Text then
			o.Text = tt
		end
	end
	local function theme(o: Instance)
		if o:GetAttribute("Themed") then
			return
		end
		o:SetAttribute("Themed", true)
		if o:IsA("GuiObject") then
			if o.BackgroundTransparency < 1 then
				local orig = o.BackgroundColor3
				o.BackgroundColor3 = mapBg(orig)
				if near(orig, DARK, 0.03) and o.BackgroundTransparency < 0.4 then
					o.BackgroundTransparency = 0.04 -- 반투명 대신 꽉 찬 판
				end
				o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
					local m = mapBg(o.BackgroundColor3)
					if m ~= o.BackgroundColor3 then
						o.BackgroundColor3 = m
					end
				end)
			end
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				local tx = o :: any
				local big = tx.TextSize >= 20 or tx.Font == Enum.Font.GothamBlack
				tx.FontFace = big and POSTER or POSTER_MED
				if not tx.TextScaled then
					tx.TextSize = math.floor(tx.TextSize * (big and 0.95 or 1.06) + 0.5) -- 제목 글꼴은 넓어 살짝 줄이고, 본문은 살짝 키운다
				end
				tx.TextColor3 = mapText(tx.TextColor3)
				if hasPanelBehind(o) then
					tx.TextStrokeTransparency = 1 -- 판 위 글자는 테두리 없이 깔끔하게
				elseif tx.TextStrokeTransparency < 1 then
					tx.TextStrokeColor3 = UI_INK
					tx.TextStrokeTransparency = 0 -- 화면 위에 바로 뜨는 글자는 진한 검은 테두리
				end
				themeText(tx)
				tx:GetPropertyChangedSignal("Text"):Connect(function()
					themeText(tx)
				end)
				tx:GetPropertyChangedSignal("TextColor3"):Connect(function()
					local m = mapText(tx.TextColor3)
					if m ~= tx.TextColor3 then
						tx.TextColor3 = m
					end
				end)
			end
		elseif o:IsA("UICorner") then
			if o.CornerRadius.Scale < 0.5 then
				o.CornerRadius = UDim.new(0, 2) -- 각지게 (동그란 버튼은 그대로)
			end
		elseif o:IsA("UIStroke") then
			if o.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
				local par = o.Parent
				local onDark = par and par:IsA("GuiObject") and lum(par.BackgroundColor3) < 0.25
				o.Color = onDark and Color3.fromRGB(70, 70, 66) or UI_INK
				if near(o.Color, GOLD, 0.2) then
					o.Color = ACID
				end
				o.Thickness = math.max(2, o.Thickness)
				o.Transparency = 0
			end
		elseif o:IsA("UIGradient") then
			-- 색 그라데이션은 빼고 단색으로 (흰 판 위에 칠한 것이면 그 끝 색을 판 색으로). 투명도만 바꾸는 것 (빛 번짐) 은 그대로
			local ks = o.Color.Keypoints
			local colored = false
			for _, kp in ipairs(ks) do
				if lum(kp.Value) < 0.98 then
					colored = true
				end
			end
			if colored then
				o.Enabled = false
				local par = o.Parent
				if par and par:IsA("GuiObject") then
					par.BackgroundColor3 = mapBg(ks[#ks].Value)
				end
			end
		end
	end
	gui.DescendantAdded:Connect(function(o)
		-- 속성은 붙기 전에 다 들어가 있지만, 같은 프레임에 이어서 바꾸는 것까지 받도록 한 박자 뒤에
		task.defer(theme, o)
	end)
end

-- 알림
-- 알림: 먹색 띠 + 왼쪽 형광 막대. 위에서 살짝 내려오며 나타나고 흐려지며 사라진다
local toastBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.24, 0), Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = Color3.fromRGB(17, 17, 17), BackgroundTransparency = 1, ZIndex = 40, Parent = gui }, { corner(4) })
new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), Parent = toastBox })
local toastBar = new("Frame", { Position = UDim2.new(0, -22, 0, -10), Size = UDim2.new(0, 5, 1, 20), BackgroundColor3 = Color3.fromRGB(212, 255, 64), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 41, Parent = toastBox })
local toastLbl = label({ Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY, TextWrapped = true, Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = Color3.fromRGB(240, 240, 236), TextTransparency = 1, ZIndex = 41, Parent = toastBox })
new("UISizeConstraint", { MaxSize = Vector2.new(560, 160), Parent = toastLbl })
local toastSeq = 0
local function toast(text: string, big: boolean?)
	toastSeq += 1
	local seq = toastSeq
	toastLbl.Text = text
	toastLbl.TextSize = big and 26 or 20
	toastLbl.TextTransparency = 0
	toastBox.BackgroundTransparency = 0.06
	toastBar.BackgroundTransparency = 0
	toastBox.Position = UDim2.new(0.5, 0, 0.215, 0)
	TweenService:Create(toastBox, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0.24, 0) }):Play()
	task.delay(big and 2.8 or 1.9, function()
		if seq == toastSeq then
			local fade = TweenInfo.new(0.4)
			TweenService:Create(toastLbl, fade, { TextTransparency = 1 }):Play()
			TweenService:Create(toastBox, fade, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(toastBar, fade, { BackgroundTransparency = 1 }):Play()
		end
	end)
end
ToastEv.OnClientEvent:Connect(function(d)
	toast(d.text, d.big)
end)

------------------------------------------------------------------------
-- 왼쪽 위: 내 정보 · 버튼
------------------------------------------------------------------------
local info = new("Frame", { Position = UDim2.new(0, 12, 0, 56), Size = UDim2.new(0, 230, 0, 62), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, Parent = gui }, { corner(12) })
local infoTop = label({ Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 18, Font = Enum.Font.GothamBlack, Text = "Lv 1", Parent = info })
local xpBg = new("Frame", { Position = UDim2.new(0, 12, 0, 36), Size = UDim2.new(1, -24, 0, 14), BackgroundColor3 = Color3.fromRGB(50, 55, 70), Parent = info }, { corner(7) })
local xpFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(212, 255, 64), Parent = xpBg }, { corner(7) })
local xpLbl = label({ Size = UDim2.fromScale(1, 1), TextSize = 11, Text = "", Parent = xpBg })

local menu = new("Frame", { Position = UDim2.new(0, 12, 0, 126), Size = UDim2.new(0, 230, 0, 40), BackgroundTransparency = 1, Parent = gui })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = menu })

-- 가운데 창 (능력 · 라켓)
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 460, 0, 420), BackgroundColor3 = DARK, BackgroundTransparency = 0.05, Visible = false, Parent = gui }, { corner(16), stroke(GOLD, 2) })
local panelTitle = label({ Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -70, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = GOLD, Text = "", Parent = panel })
button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 36, 0, 32), Text = "X", Parent = panel }, function()
	panel.Visible = false
end)
local body = new("ScrollingFrame", { Position = UDim2.new(0, 12, 0, 50), Size = UDim2.new(1, -24, 1, -62), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = panel })
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
local layoutN = 0
body.ChildAdded:Connect(function(c) -- 만든 순서대로 쌓는다
	if c:IsA("GuiObject") then
		layoutN += 1
		c.LayoutOrder = layoutN
	end
end)
local panelMode = ""

local function clearBody()
	for _, c in ipairs(body:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end

local function renderStats()
	clearBody()
	panelTitle.Text = string.format("📊 선수 능력  (남은 점수 %d)", me.points)
	local eff = Config.player(me.stats, me)
	for _, s in ipairs(Config.Stats) do
		local v = me.stats[s.id] or 0
		local row = new("Frame", { Size = UDim2.new(1, -8, 0, 58), BackgroundColor3 = Color3.fromRGB(34, 40, 56), Parent = body }, { corner(10) })
		label({ Position = UDim2.new(0, 12, 0, 4), Size = UDim2.new(1, -90, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17, Font = Enum.Font.GothamBlack, Text = string.format("%s %s  %d/%d", s.icon, s.name, v, Config.STAT_MAX), Parent = row })
		label({ Position = UDim2.new(0, 12, 0, 30), Size = UDim2.new(1, -90, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 13, TextColor3 = Color3.fromRGB(190, 200, 220), Text = s.desc, Parent = row })
		local bar = new("Frame", { Position = UDim2.new(0, 12, 1, -6), Size = UDim2.new(1, -100, 0, 3), BackgroundColor3 = Color3.fromRGB(60, 65, 80), BorderSizePixel = 0, Parent = row })
		new("Frame", { Size = UDim2.new(v / Config.STAT_MAX, 0, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = bar })
		local can = me.points > 0 and v < Config.STAT_MAX
		local b = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 60, 0, 38), Text = "+1", TextSize = 18, BackgroundColor3 = can and Color3.fromRGB(60, 140, 80) or Color3.fromRGB(60, 60, 70), Parent = row }, function()
			if can then
				Request:FireServer("stat", s.id)
			end
		end)
		b.AutoButtonColor = can
	end
	label({ Size = UDim2.new(1, -8, 0, 64), TextWrapped = true, TextSize = 13, TextColor3 = Color3.fromRGB(200, 210, 230), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Text = string.format("지금 (라켓 포함): 공 빠르기 ×%.2f, 회전 ×%.2f, 빗나감 %.2f칸\n걷기 %.1f, 팔 닿는 거리 %.1f칸, 서브 회전 ×%.2f", eff.speedMul, eff.spinMul, eff.err, eff.walk, eff.reach, eff.serveSpin), Parent = body })
end

-- 상점 라켓 미리보기들: 매 프레임 천천히 돌린다 (face 가 있으면 그 면을 보여 주며 살짝 흔든다)
type Preview = { model: Model, cam: Camera, phase: number, face: string?, manual: boolean? }
local previews: { Preview } = {}
RunService.RenderStepped:Connect(function()
	local tc = os.clock()
	local k = RacketModel.SCALE
	for i = #previews, 1, -1 do
		local pv = previews[i]
		if not pv.model.Parent or not pv.model.Parent.Parent then
			table.remove(previews, i)
		elseif not pv.manual then
			local a
			if pv.face then
				a = (pv.face == "back" and math.pi or 0) + math.sin(tc * 0.9 + pv.phase) * 0.6
			else
				a = tc * 0.9 + pv.phase
			end
			pv.model:PivotTo(CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, math.rad(-12)))
			pv.cam.CFrame = CFrame.lookAt(Vector3.new(0, RacketModel.HEAD_Y * 0.55 * k, 5.4 * k), Vector3.new(0, RacketModel.HEAD_Y * 0.55 * k, 0))
		end
	end
end)

local function preview(parent: Instance, lo: any, pos: UDim2, size: number, face: string?, bare: boolean?): ViewportFrame
	local vp = new("ViewportFrame", { Position = pos, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = Color3.fromRGB(22, 26, 38), Ambient = Color3.fromRGB(108, 106, 112), LightColor = Color3.fromRGB(255, 250, 242), LightDirection = Vector3.new(-0.4, -0.6, -1), Parent = parent }, { corner(8) })
	local model = RacketModel.build(lo, true, bare)
	model.Parent = vp
	local vcam = Instance.new("Camera")
	vcam.FieldOfView = 30
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	table.insert(previews, { model = model, cam = vcam, phase = #previews * 0.9, face = face })
	return vp
end

-- 지금 라켓에서 하나만 바꾼 한 벌
local function myLo(change: { [string]: any }?): { [string]: any }
	local lo = { racket = me.racket, front = me.front or "flat", back = me.back or "flat", fc = me.fc or "red", bc = me.bc or "black" }
	for k2, v in pairs(change or {}) do
		lo[k2] = v
	end
	return lo
end

local function signed(n: number): string
	return (n >= 0 and "+" or "") .. tostring(n)
end

-- 기술 이름 · 아이콘 (치기 · 서브 다)
local function skillDef(id: string): any
	for _, d in ipairs(Config.Shots) do
		if d.id == id then
			return d
		end
	end
	for _, d in ipairs(Config.Serves) do
		if d.id == id then
			return d
		end
	end
	return { icon = "?", name = id, desc = "" }
end
local function knows(id: string): boolean
	return me.skills ~= nil and me.skills[id] == true
end
-- 기술 슬롯 상태: 고른 칸 (1 · 2 · 3) · 지금 쪽 (fh / bh) · 경기 중인지 · 편집 중인 칸
local SL: any = { slot = 1, side = "fh", btns = {}, edit = { "fh", 1 }, playing = false, tab = "fh" }
function SL.slots(sd: string): { string }
	local v = me.slots and me.slots[sd]
	return type(v) == "table" and v or Config.SLOTS_DEFAULT[sd]
end
function SL.def(id: string): any
	return Config.shotDef(id) or Config.Shots[1]
end
function SL.rank(id: string): number
	return (me.rank and me.rank[id]) or 0
end
SL.sig = 0 -- 시그니처 기세 (서버와 같은 규칙: PERFECT +1, GOOD +0.5)
-- 고른 칸이 핸드 스위치처럼 더 멀리 닿는 시그니처면 (기세가 찼을 때만) 그만큼
function SL.reachBonus(): number
	if SL.slot > 3 and SL.sig >= Config.SIG_NEED then
		local d = Config.shotDef(SL.slots("sp")[SL.slot - 3])
		if d and d.reach and SL.rank(d.id) > 0 then
			return d.reach
		end
	end
	return 0
end

-- 🎓 기술: 슬롯 (포핸드 · 백핸드 · 스페셜 3칸씩) + 기술 트리 (SP 로 찍고 등급 올리기) + 서브 배우기
local function renderSkills()
	clearBody()
	local sp = me.sp or 0
	panelTitle.Text = string.format("🎓 기술  (SP %d  ·  💰 %d)", sp, me.coins)
	local SUB = Color3.fromRGB(200, 210, 230)
	local CATCOL = { fh = Color3.fromRGB(200, 110, 40), bh = Color3.fromRGB(60, 110, 200), sp = Color3.fromRGB(150, 80, 200) }
	-- 🎒 슬롯: 칸을 누르고 → 아래에서 그 쪽 기술을 누르면 그 칸에 들어간다
	label({ Size = UDim2.new(1, -8, 0, 24), TextSize = 16, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "🎒 기술 슬롯", Parent = body })
	label({ Size = UDim2.new(1, -8, 0, 34), TextWrapped = true, TextSize = 13, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
		Text = SL.playing and "⛔ 경기 중엔 바꿀 수 없어요. 한 판이 끝나면 바꿔요" or "포핸드, 백핸드는 공 위치로 저절로 정해지고 1, 2, 3 으로 쳐요. 시그니처는 4, 5, 6. 누르고 있다가 떼면 그 칸 기술로 나가요. 시그니처는 기세 (PERFECT +1, GOOD +0.5) 가 3 차야 한 번 쓸 수 있어요", Parent = body })
	local slotBox = new("Frame", { Size = UDim2.new(1, -8, 0, 166), BackgroundColor3 = Color3.fromRGB(30, 34, 48), Parent = body }, { corner(10) })
	for r, c in ipairs(Config.SHOT_CATS) do
		local sd = c.id
		local y = 8 + (r - 1) * 52
		label({ Position = UDim2.new(0, 10, 0, y), Size = UDim2.new(0, 64, 0, 44), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Font = Enum.Font.GothamBlack, TextColor3 = CATCOL[sd]:Lerp(Color3.new(1, 1, 1), 0.45), Text = c.name, Parent = slotBox })
		for i = 1, 3 do
			local d = SL.def(SL.slots(sd)[i])
			local on = SL.edit[1] == sd and SL.edit[2] == i
			local has = SL.rank(d.id) > 0
			button({ Position = UDim2.new(0, 78 + (i - 1) * 112, 0, y), Size = UDim2.new(0, 106, 0, 44), TextSize = 12, TextWrapped = true,
				Text = string.format("[%d]  %s %s", sd == "sp" and i + 3 or i, has and d.icon or "🔒", d.name), TextTransparency = has and 0 or 0.4,
				BackgroundColor3 = on and Color3.fromRGB(200, 140, 30) or DARK, Parent = slotBox }, function()
				SL.edit = { sd, i }
				SL.tab = sd
				renderSkills()
			end)
		end
	end
	-- 🌳 기술 트리
	label({ Size = UDim2.new(1, -8, 0, 24), TextSize = 16, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "🌳 기술 트리", Parent = body })
	label({ Size = UDim2.new(1, -8, 0, 34), TextWrapped = true, TextSize = 13, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("레벨이 오를 때마다 기술 포인트 1 (5 레벨마다 1 더). 기술은 3등급까지, 등급이 오를수록 빠르고 회전이 세고 덜 빗나가요.  남은 SP: %d", sp), Parent = body })
	local tabs = new("Frame", { Size = UDim2.new(1, -8, 0, 34), BackgroundTransparency = 1, Parent = body })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })
	for _, c in ipairs(Config.SHOT_CATS) do
		button({ Size = UDim2.new(1 / 3, -4, 1, 0), TextSize = 14, Font = Enum.Font.GothamBlack, Text = c.name,
			BackgroundColor3 = SL.tab == c.id and CATCOL[c.id] or DARK, Parent = tabs }, function()
			SL.tab = c.id
			renderSkills()
		end)
	end
	for _, d in ipairs(Config.Shots) do
		if d.cat == SL.tab then
			local r = SL.rank(d.id)
			local nextLv = r < Config.RANK_MAX and Config.skillLv(d, r + 1) or 0
			local cost = r < Config.RANK_MAX and Config.skillCost(d, r + 1) or 0
			local reqOk = not d.req or SL.rank(d.req[1]) >= d.req[2]
			local lvOk = me.level >= nextLv
			local rw = new("Frame", { Size = UDim2.new(1, -8, 0, 98), BackgroundColor3 = r > 0 and Color3.fromRGB(30, 46, 44) or Color3.fromRGB(32, 36, 50), Parent = body },
				{ corner(10), stroke(r > 0 and CATCOL[d.cat]:Lerp(Color3.new(1, 1, 1), 0.3) or Color3.fromRGB(70, 78, 100), r > 0 and 2 or 1) })
			label({ Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(0, 44, 0, 44), TextSize = 30, Text = d.icon, TextTransparency = r > 0 and 0 or 0.5, Parent = rw })
			-- 등급 점
			local pips = ""
			for k = 1, Config.RANK_MAX do
				pips ..= k <= r and "●" or "○"
			end
			label({ Position = UDim2.new(0, 6, 0, 56), Size = UDim2.new(0, 52, 0, 18), TextSize = 13, TextColor3 = GOLD, Text = pips, Parent = rw })
			label({ Position = UDim2.new(0, 10, 0, 76), Size = UDim2.new(0, 44, 0, 16), TextSize = 11, TextColor3 = SUB, Text = string.rep("★", d.tier), Parent = rw })
			label({ Position = UDim2.new(0, 64, 0, 6), Size = UDim2.new(1, -176, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17, Font = Enum.Font.GothamBlack, Text = d.name, Parent = rw })
			local need = {}
			if r < Config.RANK_MAX then
				table.insert(need, (lvOk and "✅" or "⛔") .. " Lv " .. nextLv)
				if d.req and r == 0 then
					local rd = SL.def(d.req[1])
					table.insert(need, (reqOk and "✅ " or "⛔ ") .. rd.name .. " " .. d.req[2] .. "등급")
				end
			end
			label({ Position = UDim2.new(0, 64, 0, 28), Size = UDim2.new(1, -176, 0, 50), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 12, TextColor3 = SUB,
				Text = d.desc, Parent = rw })
			label({ Position = UDim2.new(0, 64, 1, -22), Size = UDim2.new(1, -176, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = Color3.fromRGB(240, 210, 140),
				Text = table.concat(need, "   "), Parent = rw })
			local txt, col
			if r >= Config.RANK_MAX then
				txt, col = "MAX", Color3.fromRGB(70, 70, 80)
			else
				local can = lvOk and reqOk and sp >= cost
				txt = string.format("%s\nSP %d", r == 0 and "찍기" or "강화", cost)
				col = can and Color3.fromRGB(60, 150, 80) or Color3.fromRGB(70, 60, 64)
			end
			button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 96, 0, 46), Text = txt, TextSize = 14, BackgroundColor3 = col, Parent = rw }, function()
				if r < Config.RANK_MAX then
					Request:FireServer("skillup", d.id)
				end
			end)
			-- 슬롯에 넣기 (경기 밖) · 연습대 (연습이 있는 기술)
			if r > 0 then
				button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.new(0, 46, 0, 28), Text = "넣기", TextSize = 12, BackgroundColor3 = Color3.fromRGB(150, 110, 30), Parent = rw }, function()
					if SL.playing then
						toast("경기가 끝나면 바꿀 수 있어요")
						return
					end
					local sd, i = SL.edit[1], SL.edit[2]
					if sd ~= d.cat then
						sd, i = d.cat, 1
					end
					Request:FireServer("slots", sd, i, d.id)
				end)
				if Config.lesson(d.id) then
					button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -60, 1, -8), Size = UDim2.new(0, 46, 0, 28), Text = "연습", TextSize = 12, BackgroundColor3 = Color3.fromRGB(60, 120, 180), Parent = rw }, function()
						Request:FireServer("lesson", d.id)
						panel.Visible = false
					end)
				end
			end
		end
	end
	label({ Size = UDim2.new(1, -8, 0, 36), TextWrapped = true, TextSize = 13, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("서브도 기술 포인트로 배워요. 한 번 배우면 끝, 연습대에서 연습할 수 있어요.  남은 SP: %d", sp), Parent = body })
	for _, kind in ipairs({ "serve" }) do
		label({ Size = UDim2.new(1, -8, 0, 24), TextSize = 16, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left, Text = "🌀 서브 기술", Parent = body })
		for _, L in ipairs(Config.Lessons) do
			if L.kind == kind then
				local d = skillDef(L.id)
				local has = knows(L.id)
				local canLv = me.level >= L.level
				local rw = new("Frame", { Size = UDim2.new(1, -8, 0, 92), BackgroundColor3 = has and Color3.fromRGB(30, 52, 44) or Color3.fromRGB(34, 40, 56), Parent = body }, { corner(10), stroke(has and Color3.fromRGB(90, 220, 140) or Color3.fromRGB(70, 78, 100), 1) })
				label({ Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(0, 44, 0, 44), TextSize = 30, Text = canLv and d.icon or "🔒", Parent = rw })
				label({ Position = UDim2.new(0, 62, 0, 6), Size = UDim2.new(1, -170, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 17, Font = Enum.Font.GothamBlack, Text = d.name .. (has and "  ✅" or ""), Parent = rw })
				label({ Position = UDim2.new(0, 62, 0, 28), Size = UDim2.new(1, -170, 0, 60), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 12, TextColor3 = Color3.fromRGB(190, 200, 220),
					Text = (d.desc or "") .. "\n💡 " .. table.concat(L.tips, ", "), Parent = rw })
				local txt, col
				local svCost = Config.serveCost(L.id) or 0
				if not canLv then
					txt, col = "Lv " .. L.level, Color3.fromRGB(60, 60, 70)
				elseif has then
					txt, col = "연습하기", Color3.fromRGB(60, 120, 180)
				else
					txt, col = "배우기\nSP " .. svCost, sp >= svCost and Color3.fromRGB(60, 140, 80) or Color3.fromRGB(70, 60, 64)
				end
				button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 92, 0, 50), Text = txt, TextSize = 14, BackgroundColor3 = col, Parent = rw }, function()
					if not canLv then
						toast(string.format("레벨 %d 부터 배울 수 있어요", L.level))
					elseif has then
						Request:FireServer("lesson", L.id)
						panel.Visible = false
					else
						Request:FireServer("skillup", L.id)
					end
				end)
			end
		end
	end
end

-- 📖 스토리
local function renderStory()
	clearBody()
	local cleared = me.story or 0
	panelTitle.Text = string.format("📖 스토리  (%d / %d)", cleared, #Config.Story)
	label({ Size = UDim2.new(1, -8, 0, 36), TextWrapped = true, TextSize = 13, TextColor3 = Color3.fromRGB(200, 210, 230), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "동네 탁구장에서 시작해 전설의 고수까지. 이기면 다음 장이 열리고, 처음 깨면 선물도 있어요.", Parent = body })
	for i, ch in ipairs(Config.Story) do
		local open = i <= cleared + 1
		local done = i <= cleared
		local rw = new("Frame", { Size = UDim2.new(1, -8, 0, 84), BackgroundColor3 = open and Color3.fromRGB(36, 32, 54) or Color3.fromRGB(28, 28, 34), Parent = body }, { corner(12), stroke(done and Color3.fromRGB(90, 220, 140) or (open and GOLD or Color3.fromRGB(60, 60, 70)), open and 2 or 1) })
		if open then
			new("UIGradient", { Color = ColorSequence.new(ch.shirt:Lerp(Color3.fromRGB(20, 20, 30), 0.55), Color3.fromRGB(30, 28, 44)), Parent = rw })
		end
		-- 상대 얼굴 동그라미 (셔츠 색)
		local face = new("Frame", { Position = UDim2.new(0, 10, 0.5, -30), Size = UDim2.new(0, 60, 0, 60), BackgroundColor3 = open and ch.shirt or Color3.fromRGB(50, 50, 58), Parent = rw }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.fromRGB(255, 255, 255), 2) })
		label({ Size = UDim2.fromScale(1, 1), TextSize = 26, Font = Enum.Font.GothamBlack, Text = open and string.sub(ch.name, 1, 3) or "?", Parent = face })
		label({ Position = UDim2.new(0, 80, 0, 6), Size = UDim2.new(1, -190, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = GOLD, Text = ch.title, Parent = rw })
		label({ Position = UDim2.new(0, 80, 0, 24), Size = UDim2.new(1, -190, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 19, Font = Enum.Font.GothamBlack, Text = open and ch.name or "???", Parent = rw })
		local bl = Config.blade(ch.lo.racket)
		local gift = ch.gift and (ch.gift.rubber and Config.rubber(ch.gift.rubber).name or (ch.gift.blade and Config.blade(ch.gift.blade).name)) or nil
		label({ Position = UDim2.new(0, 80, 0, 50), Size = UDim2.new(1, -190, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 12, TextColor3 = Color3.fromRGB(190, 200, 220),
			Text = open and string.format("라켓 %s, 💰 %d, ⭐ %d%s", bl.name, ch.coins, ch.xp, gift and ("  🎁 " .. gift) or "") or "앞 장을 깨면 열려요", Parent = rw })
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 92, 0, 46), Text = not open and "🔒" or (done and "다시 도전" or "⚔ 도전"), TextSize = 15,
			BackgroundColor3 = not open and Color3.fromRGB(60, 60, 70) or (done and Color3.fromRGB(60, 120, 180) or Color3.fromRGB(200, 80, 50)), Parent = rw }, function()
			if open then
				Request:FireServer("story", i)
				panel.Visible = false
			end
		end)
	end
end

-- 👟 탁구화: 한 켤레 미리보기 (천천히 돈다)
type ShoePv = { model: Model, cam: Camera, phase: number, manual: boolean? }
local shoePvs: { ShoePv } = {}
RunService.RenderStepped:Connect(function()
	local tc = os.clock()
	for i = #shoePvs, 1, -1 do
		local pv = shoePvs[i]
		if not pv.model.Parent or not pv.model.Parent.Parent then
			table.remove(shoePvs, i)
		elseif not pv.manual then
			pv.model:PivotTo(CFrame.Angles(0, tc * 0.8 + pv.phase, 0))
		end
	end
end)
local function shoePreview(parent: Instance, id: string, pos: UDim2, size: number): ViewportFrame
	local vp = new("ViewportFrame", { Position = pos, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = Color3.fromRGB(22, 26, 38), Ambient = Color3.fromRGB(108, 106, 112), LightColor = Color3.fromRGB(255, 250, 242), LightDirection = Vector3.new(-0.4, -0.8, -0.6), Parent = parent }, { corner(8) })
	local pair = Instance.new("Model")
	for sx = -1, 1, 2 do
		local one = ShoeModel.build(id, 0.8, 1.1, true)
		one:PivotTo(CFrame.new(sx * 0.55, 0, sx * 0.12))
		one.Parent = pair
	end
	pair.WorldPivot = CFrame.new()
	pair.Parent = vp
	local vcam = Instance.new("Camera")
	vcam.FieldOfView = 32
	vcam.CFrame = CFrame.lookAt(Vector3.new(0, 1.9, 3.5), Vector3.new(0, 0.35, 0))
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	table.insert(shoePvs, { model = pair, cam = vcam, phase = #shoePvs * 0.8 })
	return vp
end
-- 🔍 크게 보기: 상점 물건을 화면 가득 띄워 손가락 · 마우스로 돌려 보고 확대한다
local openInspect: (string, (Instance, UDim2, number) -> ViewportFrame?) -> ()
do
	local insp = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 14, 20), BackgroundTransparency = 0.05, Visible = false, ZIndex = 40, Parent = gui })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(46, 52, 70), Color3.fromRGB(12, 14, 20)), Parent = insp })
	local title = label({ Position = UDim2.new(0, 20, 0, 14), Size = UDim2.new(1, -90, 0, 36), Font = Enum.Font.GothamBlack, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 41, Parent = insp })
	label({ Position = UDim2.new(0, 20, 0, 48), Size = UDim2.new(1, -40, 0, 20), Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(180, 190, 210),
		Text = touch and "한 손가락으로 끌어 돌리고, 두 손가락으로 벌려 확대" or "끌어서 돌리고, 휠로 확대, 축소", ZIndex = 41, Parent = insp })
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), Size = UDim2.fromScale(0.9, 0.72), BackgroundTransparency = 1, ZIndex = 41, Parent = insp })
	new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = holder })
	local vp: ViewportFrame? = nil
	local model: Model? = nil
	local cam: Camera? = nil
	local target = Vector3.zero
	local baseDir = Vector3.new(0, 0, 1)
	local baseDist = 5
	local yaw, pitch, zoom = 0.5, 0.15, 1
	local dragging = false
	local lastPos = Vector2.zero
	local lastTouch = 0 -- 마지막으로 손댄 때 (가만히 두면 천천히 돈다)
	local function apply()
		if not model or not cam then
			return
		end
		model:PivotTo(CFrame.new(target) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(-target))
		cam.CFrame = CFrame.lookAt(target + baseDir * (baseDist / zoom), target)
	end
	local function close()
		insp.Visible = false
		if vp then
			vp:Destroy()
		end
		vp, model, cam = nil, nil, nil
	end
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.new(0, 46, 0, 46), Text = "X", TextSize = 22, ZIndex = 42, Parent = insp }, close)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(0, 0, 0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, ZIndex = 42, Parent = insp })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = bar })
	for _, bt in ipairs({ { "앞", 0, 0.1 }, { "옆", math.pi / 2, 0.1 }, { "뒤", math.pi, 0.1 }, { "위", 0, 1.2 } }) do
		button({ Size = UDim2.new(0, 64, 1, 0), Text = bt[1], ZIndex = 43, Parent = bar }, function()
			yaw, pitch = bt[2], bt[3]
			lastTouch = os.clock()
			apply()
		end)
	end
	button({ Size = UDim2.new(0, 52, 1, 0), Text = "➕", ZIndex = 43, Parent = bar }, function()
		zoom = math.clamp(zoom * 1.25, 0.6, 4)
		apply()
	end)
	button({ Size = UDim2.new(0, 52, 1, 0), Text = "➖", ZIndex = 43, Parent = bar }, function()
		zoom = math.clamp(zoom / 1.25, 0.6, 4)
		apply()
	end)
	-- 끌어 돌리기 · 휠 · 두 손가락 확대
	local grab = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 44, Parent = holder })
	grab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			lastPos = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	grab.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(zoom * (input.Position.Z > 0 and 1.12 or 1 / 1.12), 0.6, 4)
			apply()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not insp.Visible or not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local p = Vector2.new(input.Position.X, input.Position.Y)
			local d = p - lastPos
			lastPos = p
			lastTouch = os.clock()
			yaw += d.X * 0.012
			pitch = math.clamp(pitch + d.Y * 0.008, -1.3, 1.3)
			apply()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		if insp.Visible and model and not dragging and os.clock() - lastTouch > 2.5 then
			yaw += dt * 0.55
			apply()
		end
	end)
	UserInputService.TouchPinch:Connect(function(_, scale, _, state)
		if insp.Visible and state == Enum.UserInputState.Change then
			zoom = math.clamp(zoom * (1 + (scale - 1) * 0.08), 0.6, 4)
			apply()
		end
	end)
	openInspect = function(name: string, show: (Instance, UDim2, number) -> ViewportFrame?)
		close()
		title.Text = "🔍 " .. name
		insp.Visible = true
		task.defer(function()
			local size = math.max(200, math.floor(holder.AbsoluteSize.X))
			local v = show(holder, UDim2.new(0, 0, 0, 0), size)
			if not v then
				return
			end
			v.Size = UDim2.fromScale(1, 1)
			v.BackgroundTransparency = 1
			v.ZIndex = 41
			vp = v
			model = v:FindFirstChildOfClass("Model")
			cam = v.CurrentCamera
			-- 자동으로 도는 미리보기 목록에서 빼고 내가 돌린다
			local isRacket = false
			for _, pv in ipairs(previews) do
				if pv.model == model then
					pv.manual = true
					isRacket = true
				end
			end
			for _, pv in ipairs(shoePvs) do
				if pv.model == model then
					pv.manual = true
				end
			end
			if model and cam then
				model:PivotTo(CFrame.new())
				local cf, sz = model:GetBoundingBox()
				target = cf.Position
				local camPos = cam.CFrame.Position
				if isRacket or (camPos - target).Magnitude < 0.5 then
					camPos = target + Vector3.new(0, 0, 1)
				end
				baseDir = (camPos - target).Unit
				-- 어느 쪽으로 돌려도 화면 안에 다 들어오게: 모형을 감싸는 공이 화면에 꼭 맞는 거리 (+ 여유)
				local r = sz.Magnitude / 2
				baseDist = r / math.sin(math.rad(cam.FieldOfView / 2)) * 1.08
				yaw, pitch, zoom = 0.6, 0.14, 1
				lastTouch = 0
				apply()
			end
		end)
	end
end

local shop: Frame
local renderShop: () -> () = function() end
local openShop: (string, string?) -> ()

-- 길 안내 줄: 내 발밑에서 목표 발밑까지 바닥을 따라 (공중에 떠 보이지 않게). 끝나면 줄을 지우면 따라 지워진다
local function floorLine(root: BasePart, target: BasePart, col: Color3): (Attachment, Attachment, Beam)
	local terrain = workspace.Terrain
	local a0 = Instance.new("Attachment")
	a0.Parent = terrain
	local a1 = Instance.new("Attachment")
	a1.Parent = terrain
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = 0.9, 0.5
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightEmission = 0.6
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(col)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.15, 0.35), NumberSequenceKeypoint.new(1, 0.35) })
	beam.Parent = terrain
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not a0.Parent or not beam.Parent or not target.Parent or not root.Parent then
			conn:Disconnect()
			if beam.Parent then
				beam:Destroy()
			end
			return
		end
		local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		local down = (hum and hum.HipHeight or 2) + root.Size.Y / 2 - 0.15
		local foot = root.Position - Vector3.new(0, down, 0)
		a0.WorldPosition = foot
		a1.WorldPosition = Vector3.new(target.Position.X, foot.Y, target.Position.Z)
	end)
	return a0, a1, beam
end

do
	------------------------------------------------------------------------
	-- 🛒 PING PRO SHOP: 왼쪽 분류 · 가운데 상품 카드 · 오른쪽 자세히 보기
	--   (용품 매장처럼: 어두운 진열장 · 등급 띠 · 능력 막대 · 지금 쓰는 것과 비교)
	------------------------------------------------------------------------
	local INK = Color3.fromRGB(14, 16, 24)
	local CARD_TOP, CARD_BOT = Color3.fromRGB(38, 42, 60), Color3.fromRGB(20, 22, 33)
	local MUTED = Color3.fromRGB(150, 160, 185)
	local UPC, DOWNC = Color3.fromRGB(110, 230, 140), Color3.fromRGB(255, 110, 110)

	local function comma(n: number): string
		local str = tostring(math.floor(n))
		local rev = (string.gsub(string.reverse(str), "(%d%d%d)", "%1,"))
		local out = string.reverse(rev)
		if string.sub(out, 1, 1) == "," then
			out = string.sub(out, 2)
		end
		return out
	end
	local function pill(parent: Instance, text: string, col: Color3, pos: UDim2, anchor: Vector2?): TextLabel
		local l = label({ AnchorPoint = anchor or Vector2.zero, Position = pos, Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = col,
			TextSize = 11, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), Text = text, Parent = parent })
		corner(10).Parent = l
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = l })
		return l
	end
	local function gradient(parent: Instance, a: Color3, b: Color3, rot: number?)
		new("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot or 90, Parent = parent })
	end
	-- 능력 막대 한 줄: 값 (0~1) · 비교 값 (지금 쓰는 것, 흐리게)
	local function statBar(parent: Instance, y: number, w: number, name: string, v: number, txt: string, cmp: number?, col: Color3, big: boolean?)
		local h = big and 8 or 5
		label({ Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(0, big and 70 or 46, 0, big and 18 or 14), TextXAlignment = Enum.TextXAlignment.Left, TextSize = big and 13 or 11, TextColor3 = MUTED, Text = name, Parent = parent })
		local bg = new("Frame", { Position = UDim2.new(0, big and 74 or 48, 0, y + (big and 5 or 4)), Size = UDim2.new(1, -(big and 74 or 48) - (big and 70 or 34), 0, h), BackgroundColor3 = Color3.fromRGB(46, 50, 66), BorderSizePixel = 0, Parent = parent }, { corner(h // 2) })
		if cmp then
			new("Frame", { Size = UDim2.new(math.clamp(cmp, 0, 1), 0, 1, 0), BackgroundColor3 = Color3.fromRGB(120, 126, 150), BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = bg }, { corner(h // 2) })
		end
		local fill = new("Frame", { Size = UDim2.new(math.clamp(v, 0.02, 1), 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = bg }, { corner(h // 2) })
		gradient(fill, col:Lerp(Color3.new(1, 1, 1), 0.25), col, 0)
		local tcol = Color3.fromRGB(220, 226, 240)
		if cmp and math.abs(v - cmp) > 0.001 then
			tcol = v > cmp and UPC or DOWNC
			txt ..= v > cmp and " 🔺" or " 🔻"
		end
		label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.new(0, big and 66 or 32, 0, big and 18 or 14), TextXAlignment = Enum.TextXAlignment.Right, TextSize = big and 13 or 11, Font = Enum.Font.GothamBold, TextColor3 = tcol, Text = txt, Parent = parent })
	end

	-- 상품 한 개를 같은 꼴로
	type Item = { id: string, name: string, tier: number, price: number, robux: boolean?, owned: boolean, using: string?, kind: string, desc: string,
		stats: { { n: string, v: number, t: string } }, cmp: { number }?, show: (Instance, UDim2, number) -> ViewportFrame?, hot: boolean?,
		pack: ((Instance, UDim2, number) -> Frame)? }
	local function rate3(v: number): number
		return (v + 3) / 13
	end
	local function itemsOf(cat: string): { Item }
		local out: { Item } = {}
		if cat == "blade" then
			local cur = Config.blade(me.racket)
			for _, b in ipairs(Config.Blades) do
				table.insert(out, { id = b.id, name = b.name, tier = b.tier, price = b.price, owned = me.rackets[b.id] == true, using = me.racket == b.id and "사용 중" or nil,
					kind = (b.carbon and "카본, " or "") .. (b.cutBonus and "수비형, " or "") .. ((b.control >= 4 and "컨트롤") or (b.speed >= 5 and "공격") or "올라운드"),
					desc = string.format("%s, 약 %dg\n날은 빠르기와 컨트롤을 정해요 (회전은 러버)", b.layers, b.weight) .. (b.cutBonus and "\n커트 회전 +25%, 넓은 날" or ""),
					stats = { { n = "스피드", v = rate3(b.speed), t = signed(b.speed) }, { n = "컨트롤", v = rate3(b.control), t = signed(b.control) }, { n = "무게", v = math.clamp((b.weight - 74) / 20, 0, 1), t = b.weight .. "g" } },
					cmp = { rate3(cur.speed), rate3(cur.control), math.clamp((cur.weight - 74) / 20, 0, 1) }, hot = b.tier >= 5,
					show = function(parent, pos, size)
						-- 날은 러버 없이 나무 그대로 진열
						return preview(parent, myLo({ racket = b.id }), pos, size, nil, true)
					end })
			end
		elseif cat == "rubber" then
			local cur = Config.rubber(me.front)
			for _, r in ipairs(Config.Rubbers) do
				local k = Config.RubberKinds[r.kind]
				local where = (me.front == r.id and me.back == r.id) and "앞·뒤" or (me.front == r.id and "앞면") or (me.back == r.id and "뒷면") or nil
				table.insert(out, { id = r.id, name = r.name, tier = r.tier, price = r.price, owned = me.rubbers and me.rubbers[r.id] == true, using = where, kind = k.name,
					desc = k.desc .. (r.serve and "\n서브 회전 ↑" or "") .. (r.sparkle and "\n✨ 반짝이는 러버" or ""),
					stats = { { n = "스피드", v = rate3(r.speed), t = signed(r.speed) }, { n = "회전", v = rate3(r.spin), t = signed(r.spin) }, { n = "컨트롤", v = rate3(r.control), t = signed(r.control) } },
					cmp = { rate3(cur.speed), rate3(cur.spin), rate3(cur.control) }, hot = r.tier >= 5,
					show = function(parent, pos, size)
						return preview(parent, myLo({ front = r.id }), pos, size, "front")
					end,
					-- 진열은 포장 상자 사진 (크게 보기는 라켓에 붙인 3D)
					pack = function(parent, pos, size)
						return RacketModel.packCard(parent, r.id, me.fc or "red", pos, size)
					end })
			end
		elseif cat == "shoe" then
			local function rates(x: any): { number }
				local dist, cd = Config.dash(x.id)
				return { (x.walk + 1.5) / 5.5, (dist - 5.2) / 5, 1 - (cd - 0.4) / 1.1 }
			end
			local cr = rates(Config.shoe(me.shoe))
			for _, x in ipairs(Config.Shoes) do
				local dist, cd = Config.dash(x.id)
				local r = rates(x)
				table.insert(out, { id = x.id, name = x.name, tier = x.tier, price = x.price, owned = me.shoes and me.shoes[x.id] == true, using = (me.shoe or "sneaker") == x.id and "신는 중" or nil,
					kind = x.style == "high" and "하이컷" or (x.style == "slipper" and "슬리퍼" or "로우컷"),
					desc = x.desc .. (x.flame and "\n🔥 대시하면 불꽃" or "") .. (x.wings and "\n🕊 발목 날개" or "") .. (x.glow and "\n✨ 빛나는 밑창" or ""),
					stats = { { n = "걷기", v = r[1], t = signed(x.walk) }, { n = "도약", v = r[2], t = string.format("%.1f", dist) }, { n = "재충전", v = r[3], t = string.format("%.2fs", cd) } },
					cmp = cr, hot = x.tier >= 5,
					show = function(parent, pos, size)
						return shoePreview(parent, x.id, pos, size)
					end })
			end
		elseif cat == "color" then
			for _, c in ipairs(Config.RubberColors) do
				local where = (me.fc == c.id and "앞면") or (me.bc == c.id and "뒷면") or nil
				table.insert(out, { id = c.id, name = c.name, tier = 2, price = 0, owned = true, using = where, kind = "러버 색", desc = "앞뒤 색은 달라야 해요 (상대가 어느 면으로 쳤는지 보이게)", stats = {},
					show = function(parent, pos, size)
						return preview(parent, myLo({ fc = c.id, bc = c.id == (me.bc or "black") and (me.fc or "red") or (me.bc or "black") }), pos, size, "front")
					end })
			end
		else
			for _, ps in ipairs(Config.Passes) do
				table.insert(out, { id = ps.id, name = ps.name, tier = 5, price = ps.price, robux = true, owned = me.owns ~= nil and me.owns[ps.id] == true, kind = "게임 패스", desc = ps.desc, stats = {},
					show = function(parent, pos, size)
						local f = new("ViewportFrame", { Position = pos, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1, Parent = parent })
						label({ Size = UDim2.fromScale(1, 1), TextSize = size * 0.5, Text = "💎", Parent = f })
						return f
					end })
			end
		end
		return out
	end

	local shopCat = "blade"
	local shopBrand: string? = nil -- 브랜드 매장 안이면 그 브랜드 (nil = PING PRO 공식 상점)
	local shopTier = 0
	local shopSort = "tier"
	local shopSel: { [string]: string } = {}
	local confirmId: string? = nil
	local confirmGen = 0

	shop = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false, ZIndex = 30, Parent = gui })
	local win = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.95, 0.88), BackgroundColor3 = Color3.new(1, 1, 1), Parent = shop }, { corner(18), stroke(Color3.fromRGB(120, 96, 40), 1) })
	new("UISizeConstraint", { MaxSize = Vector2.new(1080, 660), Parent = win })
	gradient(win, Color3.fromRGB(26, 28, 42), INK, 90)
	-- 머리: 가게 이름 · 코인 · 닫기
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Parent = win })
	local logo = label({ Position = UDim2.new(0, 22, 0, 8), Size = UDim2.new(0, 320, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextSize = 26, Text = "PING PRO SHOP", Parent = head })
	gradient(logo, Color3.fromRGB(255, 236, 170), Color3.fromRGB(230, 150, 40), 90)
	local subLbl = label({ Position = UDim2.new(0, 22, 0, 38), Size = UDim2.new(0, 520, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = MUTED, Text = "탁구 용품 전문관. 블레이드, 러버, 탁구화", Parent = head })
	local coinPill = label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0.5, 0), Size = UDim2.new(0, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(40, 36, 22),
		TextSize = 17, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "💰 0", Parent = head })
	corner(17).Parent = coinPill
	stroke(Color3.fromRGB(150, 120, 40), 1).Parent = coinPill
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = coinPill })
	button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0, 40, 0, 40), Text = "X", TextSize = 18, Parent = head }, function()
		shop.Visible = false
	end)
	local headLine = new("Frame", { Position = UDim2.new(0, 16, 0, 62), Size = UDim2.new(1, -32, 0, 2), BackgroundColor3 = Color3.fromRGB(70, 60, 36), BorderSizePixel = 0, Parent = win })
	-- 왼쪽 분류
	local side = new("Frame", { Position = UDim2.new(0, 12, 0, 74), Size = UDim2.new(0, 140, 1, -86), BackgroundTransparency = 1, Parent = win })
	new("UIListLayout", { Padding = UDim.new(0, 6), Parent = side })
	-- 가운데: 등급 고르기 + 카드
	local mid = new("Frame", { Position = UDim2.new(0, 160, 0, 74), Size = UDim2.new(1, -480, 1, -86), BackgroundTransparency = 1, Parent = win })
	local chips = new("ScrollingFrame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = mid })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chips })
	local grid = new("ScrollingFrame", { Position = UDim2.new(0, 0, 0, 38), Size = UDim2.new(1, 0, 1, -38), BackgroundTransparency = 1, ScrollBarThickness = 5, ScrollBarImageColor3 = Color3.fromRGB(120, 110, 80), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = mid })
	local gridLay = new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 238), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), Parent = grid })
	-- 오른쪽: 자세히
	local detail = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 74), Size = UDim2.new(0, 304, 1, -86), BackgroundColor3 = Color3.new(1, 1, 1), Parent = win }, { corner(14), stroke(Color3.fromRGB(60, 64, 84), 1) })
	gradient(detail, Color3.fromRGB(32, 36, 52), Color3.fromRGB(18, 20, 30), 90)

	local CATS = { { "blade", "🌲", "블레이드" }, { "rubber", "🟥", "러버" }, { "shoe", "👟", "탁구화" }, { "color", "🎨", "러버 색" }, { "pass", "💎", "패스" } }

	-- 이 물건은 다른 브랜드 매장에서만 파나 (그 브랜드 이름표, 아니면 nil)
	local function storeOf(it: Item): string?
		if shopCat ~= "blade" and shopCat ~= "rubber" and shopCat ~= "shoe" then
			return nil
		end
		if it.owned or it.price <= 0 then
			return nil
		end
		local bid = Config.brandIdOf(shopCat, it.id)
		if not bid or bid == "pingpro" or bid == shopBrand then
			return nil
		end
		return bid
	end
	-- 길 안내: 내 몸에서 매장 문까지 브랜드 색 빛줄 + 매장 위 표시. 도착하면 사라진다
	local guideParts: { Instance } = {}
	local guideGen = 0
	local function clearGuide()
		for _, g in ipairs(guideParts) do
			g:Destroy()
		end
		table.clear(guideParts)
	end
	local function guideTo(bid: string)
		local door: BasePart? = nil
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("BrandStore") == bid then
				door = d
				break
			end
		end
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local b = Config.Brands[bid]
		if not door or not root or not b then
			toast("매장을 못 찾았어요")
			return
		end
		clearGuide()
		guideGen += 1
		local g = guideGen
		local a0, a1, beam = floorLine(root :: BasePart, door, b.c)
		table.insert(guideParts, a0)
		table.insert(guideParts, a1)
		table.insert(guideParts, beam)
		shop.Visible = false
		toast(b.name .. " 매장으로 가요. 바닥의 빛나는 줄을 따라가세요")
		task.spawn(function()
			local t0 = os.clock()
			while guideGen == g and os.clock() - t0 < 90 do
				task.wait(0.3)
				if not root.Parent or not door.Parent then
					break
				end
				if ((root :: BasePart).Position - door.Position).Magnitude < 13 then
					toast("도착! 문 앞에서 '들어가기'")
					break
				end
			end
			if guideGen == g then
				clearGuide()
			end
		end)
	end

	local function doBuy(it: Item, face: string?)
		if shopCat == "pass" then
			Request:FireServer("pass", it.id)
			return
		end
		if shopCat == "color" then
			Request:FireServer("color", face, it.id)
			return
		end
		if not it.owned and it.price > 0 then
			if me.coins < it.price then
				toast("💰 " .. comma(it.price - me.coins) .. " 더 모아야 해요")
				return
			end
			local key = it.id .. (face or "")
			if confirmId ~= key then
				-- 비싼 물건 잘못 누르지 않게: 한 번 더 눌러야 산다
				confirmId = key
				confirmGen += 1
				local g = confirmGen
				task.delay(3, function()
					if confirmGen == g then
						confirmId = nil
						renderShop()
					end
				end)
				renderShop()
				return
			end
		end
		confirmId = nil
		if shopCat == "blade" then
			Request:FireServer("blade", it.id)
		elseif shopCat == "rubber" then
			Request:FireServer("rubber", it.id, face)
		elseif shopCat == "shoe" then
			Request:FireServer("shoe", it.id)
		end
	end

	local function actionBtn(parent: Instance, y: number, it: Item, face: string?, label0: string)
		local key = it.id .. (face or "")
		local txt, col
		local inUse = (shopCat == "blade" or shopCat == "shoe") and it.using ~= nil
		if shopCat == "rubber" or shopCat == "color" then
			inUse = (face == "front" and (shopCat == "rubber" and me.front or me.fc) == it.id) or (face == "back" and (shopCat == "rubber" and me.back or me.bc) == it.id)
		end
		local sb = (not inUse) and storeOf(it) or nil
		if inUse then
			txt, col = "✅ " .. label0 .. " 사용 중", Color3.fromRGB(56, 60, 76)
		elseif sb then
			txt, col = Config.Brands[sb].name .. " 매장에서 팔아요, 길 안내", Config.Brands[sb].c:Lerp(Color3.new(0, 0, 0), 0.55)
		elseif it.robux then
			txt, col = it.owned and "보유 중" or ("R$ " .. it.price .. " 구매"), it.owned and Color3.fromRGB(56, 60, 76) or Color3.fromRGB(0, 150, 90)
		elseif it.owned or it.price == 0 then
			txt, col = label0, Color3.fromRGB(50, 110, 200)
		elseif me.coins < it.price then
			txt, col = "💰 " .. comma(it.price - me.coins) .. " 부족", Color3.fromRGB(90, 56, 60)
		elseif confirmId == key then
			txt, col = "한 번 더 눌러 구매 ✅", Color3.fromRGB(220, 120, 30)
		else
			txt, col = "💰 " .. comma(it.price) .. "  구매, " .. label0, Color3.fromRGB(40, 150, 80)
		end
		local b = button({ Position = UDim2.new(0, 14, 1, y), Size = UDim2.new(1, -28, 0, 42), Text = txt, TextSize = 15, BackgroundColor3 = col, Parent = parent }, function()
			if sb then
				guideTo(sb)
				return
			end
			if not inUse and not (it.robux and it.owned) then
				doBuy(it, face)
			end
		end)
		b.AutoButtonColor = not inUse
		if confirmId == key then
			stroke(GOLD, 2).Parent = b
		end
	end

	local function renderDetail(it: Item?)
		for _, c in ipairs(detail:GetChildren()) do
			if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIGradient") then
				c:Destroy()
			end
		end
		if not it then
			return
		end
		local tr = Config.Tiers[it.tier]
		local dw = detail.AbsoluteSize.X > 0 and detail.AbsoluteSize.X or 300
		local dh = detail.AbsoluteSize.Y > 0 and detail.AbsoluteSize.Y or 560
		local ps = math.floor(math.max(80, math.min(dw - 60, 210, dh - 350))) -- 화면이 낮으면 진열대를 줄인다
		-- 진열대: 등급 색 빛 + 받침
		local halo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.new(0, ps, 0, ps), BackgroundColor3 = tr.color, BackgroundTransparency = 0.82, Parent = detail }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90, Parent = halo })
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16 + ps - 10), Size = UDim2.new(0, ps * 0.7, 0, 8), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Parent = detail }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local vp: GuiObject? = nil
		if it.pack then
			vp = it.pack(detail, UDim2.new(0.5, -ps / 2, 0, 16), ps)
		else
			vp = it.show(detail, UDim2.new(0.5, -ps / 2, 0, 16), ps)
		end
		if vp then
			vp.BackgroundTransparency = 1
			-- 누르면 크게 보기
			local itemShow, itemName = it.show, it.name
			local zb = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.new(0, ps, 0, ps), BackgroundTransparency = 1, Text = "", Parent = detail })
			zb.Activated:Connect(function()
				openInspect(itemName, itemShow)
			end)
			label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, ps / 2, 0, 16 + ps), Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(20, 24, 34),
				Font = Enum.Font.GothamBold, TextSize = 12, Text = " 🔍 크게 보기 ", Parent = detail })
		end
		local y = 24 + ps
		pill(detail, "• " .. tr.name, tr.color:Lerp(Color3.new(0, 0, 0), 0.25), UDim2.new(0, 14, 0, y))
		if it.using then
			pill(detail, it.using, Color3.fromRGB(170, 120, 20), UDim2.new(1, -14, 0, y), Vector2.new(1, 0))
		elseif it.owned and not it.robux then
			pill(detail, "보유", Color3.fromRGB(40, 130, 80), UDim2.new(1, -14, 0, y), Vector2.new(1, 0))
		end
		y += 26
		label({ Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -28, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 22, Font = Enum.Font.GothamBlack, Text = it.name, TextScaled = true, Parent = detail })
		y += 28
		local brD = Config.brandOf(shopCat, it.id)
		label({ Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -28, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = brD and brD.c or tr.color, Font = Enum.Font.GothamBold,
			Text = brD and (brD.name .. "  |  " .. it.kind) or it.kind, Parent = detail })
		y += 20
		local d = label({ Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -28, 0, 34), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 12, TextColor3 = MUTED,
			Text = brD and (it.desc .. "\n" .. brD.name .. ": " .. brD.tag) or it.desc, Parent = detail })
		d.Size = UDim2.new(1, -28, 0, 46)
		y += 50
		if #it.stats > 0 then
			local box = new("Frame", { Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -28, 0, 3 * 24), BackgroundTransparency = 1, Parent = detail })
			for i, st in ipairs(it.stats) do
				statBar(box, (i - 1) * 24, 0, st.n, st.v, st.t, it.cmp and it.cmp[i] or nil, tr.color, true)
			end
			y += 3 * 24 + 2
			label({ Position = UDim2.new(0, 14, 0, y), Size = UDim2.new(1, -28, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 11, TextColor3 = Color3.fromRGB(110, 118, 140), Text = "흐린 막대 = 지금 쓰는 것  ▲ 더 좋음 ▼ 더 나쁨", Parent = detail })
		end
		-- 버튼 (아래에 붙여서)
		if storeOf(it) then
			actionBtn(detail, -54, it, nil, "")
		elseif shopCat == "rubber" or shopCat == "color" then
			actionBtn(detail, -102, it, "front", "앞면 (포핸드)")
			actionBtn(detail, -54, it, "back", "뒷면 (백핸드)")
		else
			actionBtn(detail, -54, it, nil, shopCat == "shoe" and "신기" or (shopCat == "pass" and "구매" or "장착"))
		end
	end

	local function makeCard(it: Item, order: number)
		local tr = Config.Tiers[it.tier]
		local sel = shopSel[shopCat] == it.id
		local card = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = order, ClipsDescendants = true, Parent = grid }, { corner(12) })
		gradient(card, sel and CARD_TOP:Lerp(tr.color, 0.18) or CARD_TOP, CARD_BOT, 90)
		local st = stroke(sel and GOLD or tr.color:Lerp(INK, 0.55), sel and 2 or 1)
		st.Parent = card
		new("Frame", { Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 0, 3), BackgroundColor3 = tr.color, BorderSizePixel = 0, Parent = card })
		-- 진열 빛 + 미리보기
		local halo = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0, 112, 0, 112), BackgroundColor3 = tr.color, BackgroundTransparency = 0.86, Parent = card }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		local _ = halo
		if it.pack then
			it.pack(card, UDim2.new(0.5, -60, 0, 10), 120)
		else
			local vp = it.show(card, UDim2.new(0.5, -60, 0, 10), 120)
			if vp then
				vp.BackgroundTransparency = 1
			end
		end
		pill(card, "• " .. tr.name, tr.color:Lerp(Color3.new(0, 0, 0), 0.3), UDim2.new(0, 8, 0, 8))
		if it.using then
			pill(card, it.using, Color3.fromRGB(170, 120, 20), UDim2.new(1, -8, 0, 8), Vector2.new(1, 0))
		elseif it.owned and not it.robux and it.price > 0 then
			pill(card, "보유", Color3.fromRGB(40, 130, 80), UDim2.new(1, -8, 0, 8), Vector2.new(1, 0))
		elseif it.hot then
			pill(card, "HOT", Color3.fromRGB(210, 50, 70), UDim2.new(1, -8, 0, 8), Vector2.new(1, 0))
		elseif it.price == 0 and not it.robux then
			pill(card, "기본", Color3.fromRGB(70, 76, 96), UDim2.new(1, -8, 0, 8), Vector2.new(1, 0))
		end
		label({ Position = UDim2.new(0, 10, 0, 132), Size = UDim2.new(1, -20, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Font = Enum.Font.GothamBlack, Text = it.name, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local brC = Config.brandOf(shopCat, it.id)
		label({ Position = UDim2.new(0, 10, 0, 152), Size = UDim2.new(1, -20, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 11, TextColor3 = brC and brC.c or tr.color,
			Text = brC and (brC.name .. "  " .. it.kind) or it.kind, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local box = new("Frame", { Position = UDim2.new(0, 10, 0, 170), Size = UDim2.new(1, -20, 0, 42), BackgroundTransparency = 1, Parent = card })
		for i, s0 in ipairs(it.stats) do
			statBar(box, (i - 1) * 14, 0, s0.n, s0.v, s0.t, nil, tr.color, false)
		end
		local priceTxt
		if it.robux then
			priceTxt = it.owned and "보유 중" or ("R$ " .. it.price)
		elseif it.owned or it.price == 0 then
			priceTxt = it.using and "✅ 사용 중" or "보유함"
		else
			priceTxt = "💰 " .. comma(it.price)
			local sbC = storeOf(it)
			if sbC then
				priceTxt ..= "  |  " .. Config.Brands[sbC].name .. " 매장"
			end
		end
		label({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -6), Size = UDim2.new(1, -20, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Font = Enum.Font.GothamBlack,
			TextColor3 = (it.owned or it.price == 0) and MUTED or (me.coins >= it.price and GOLD or Color3.fromRGB(200, 120, 110)), Text = priceTxt, Parent = card })
		card.MouseEnter:Connect(function()
			if shopSel[shopCat] ~= it.id then
				st.Color = tr.color
			end
		end)
		card.MouseLeave:Connect(function()
			if shopSel[shopCat] ~= it.id then
				st.Color = tr.color:Lerp(INK, 0.55)
			end
		end)
		card.MouseButton1Click:Connect(function()
			shopSel[shopCat] = it.id
			confirmId = nil
			renderShop()
		end)
	end

	renderShop = function()
		table.clear(previews)
		table.clear(shoePvs)
		coinPill.Text = "💰 " .. comma(me.coins)
		-- 화면이 좁으면 카드 2줄 · 자세히 칸 좁게
		local ww = win.AbsoluteSize.X
		local dW = ww < 820 and 236 or 304
		detail.Size = UDim2.new(0, dW, 1, -86)
		local sideW = ww < 820 and 104 or 140
		-- 머리: 브랜드 매장이면 그 브랜드 이름 · 글꼴 · 색
		if shopBrand then
			local bd = Config.Brands[shopBrand]
			logo.Text = bd.name
			logo.TextColor3 = bd.c
			logo.FontFace = Font.fromEnum((Enum.Font :: any)[bd.font] or Enum.Font.Oswald)
			subLbl.Text = bd.tag .. "  |  OFFICIAL STORE"
			headLine.BackgroundColor3 = bd.c
		else
			logo.Text = "MY GEAR"
			logo.TextColor3 = Color3.fromRGB(238, 234, 222)
			logo.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
			subLbl.Text = "내 장비 바꿔 끼기, 새 장비는 바깥 동네 브랜드 매장에서만 팔아요"
			headLine.BackgroundColor3 = Color3.fromRGB(70, 70, 66)
		end
		-- 브랜드 매장: 그 브랜드 물건이 있는 분류만
		local cats = CATS
		if shopBrand then
			cats = {}
			for _, c in ipairs(CATS) do
				if c[1] == "blade" or c[1] == "rubber" or c[1] == "shoe" then
					for _, it in ipairs(itemsOf(c[1])) do
						if Config.brandIdOf(c[1], it.id) == shopBrand then
							table.insert(cats, c)
							break
						end
					end
				end
			end
			local okCat = false
			for _, c in ipairs(cats) do
				okCat = okCat or c[1] == shopCat
			end
			if not okCat and cats[1] then
				shopCat = cats[1][1]
			end
		end
		side.Size = UDim2.new(0, sideW, 1, -86)
		mid.Position = UDim2.new(0, sideW + 20, 0, 74)
		mid.Size = UDim2.new(1, -(sideW + 20) - dW - 24, 1, -86)
		local midW = mid.AbsoluteSize.X
		local cols = midW > 560 and 3 or (midW > 330 and 2 or 1)
		gridLay.CellSize = UDim2.new(1 / cols, -8, 0, 238)
		-- 분류
		for _, c in ipairs(side:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, cat in ipairs(cats) do
			local on = shopCat == cat[1]
			local b = button({ Size = UDim2.new(1, 0, 0, 46), Text = "", BackgroundColor3 = on and Color3.fromRGB(52, 46, 28) or Color3.fromRGB(26, 29, 42), LayoutOrder = i, Parent = side }, function()
				shopCat = cat[1]
				shopTier = 0
				confirmId = nil
				renderShop()
			end)
			if on then
				new("Frame", { Position = UDim2.new(0, 0, 0.2, 0), Size = UDim2.new(0, 4, 0.6, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = b }, { corner(2) })
				stroke(Color3.fromRGB(150, 120, 40), 1).Parent = b
			end
			label({ Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 26, 1, 0), TextSize = 20, Text = cat[2], Parent = b })
			label({ Position = UDim2.new(0, 42, 0, 0), Size = UDim2.new(1, -46, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, Font = Enum.Font.GothamBlack, TextColor3 = on and GOLD or Color3.fromRGB(210, 215, 230), Text = cat[3], TextScaled = sideW < 120, Parent = b })
		end
		-- 등급 · 정렬 칩
		for _, c in ipairs(chips:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local tiered = shopCat == "blade" or shopCat == "rubber" or shopCat == "shoe"
		chips.Visible = tiered
		grid.Position = UDim2.new(0, 0, 0, tiered and 38 or 0)
		grid.Size = UDim2.new(1, 0, 1, tiered and -38 or 0)
		if tiered then
			local function chip(order: number, text: string, on: boolean, col: Color3, fn: () -> ())
				local b = button({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = text, TextSize = 12, BackgroundColor3 = on and col:Lerp(Color3.new(0, 0, 0), 0.35) or Color3.fromRGB(28, 31, 44), LayoutOrder = order, Parent = chips }, fn)
				new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = b })
				stroke(on and col or Color3.fromRGB(60, 64, 84), 1).Parent = b
			end
			chip(0, "전체", shopTier == 0, GOLD, function()
				shopTier = 0
				renderShop()
			end)
			for t, tr in ipairs(Config.Tiers) do
				chip(t, "• " .. tr.name, shopTier == t, tr.color, function()
					shopTier = shopTier == t and 0 or t
					renderShop()
				end)
			end
			chip(99, shopSort == "tier" and "등급순" or "가격순", true, Color3.fromRGB(110, 120, 150), function()
				shopSort = shopSort == "tier" and "price" or "tier"
				renderShop()
			end)
		end
		-- 카드
		for _, c in ipairs(grid:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list = itemsOf(shopCat)
		local shown: { Item } = {}
		for _, it in ipairs(list) do
			local ib = Config.brandIdOf(shopCat, it.id)
			-- 비밀 상점 물건은 그 상점 안에서만 보인다 (이미 산 건 어디서나)
			local hidden = ib ~= nil and (Config.Brands :: any)[ib].secret == true and ib ~= shopBrand and not it.owned
			-- 메뉴에서 여는 장비 화면 = 내 장비만 (사는 건 바깥 브랜드 매장에서)
			if not shopBrand and (shopCat == "blade" or shopCat == "rubber" or shopCat == "shoe") and not it.owned then
				hidden = true
			end
			if (shopTier == 0 or it.tier == shopTier) and (not shopBrand or ib == shopBrand) and not hidden then
				table.insert(shown, it)
			end
		end
		table.sort(shown, function(a, b)
			if shopSort == "price" then
				return a.price < b.price
			end
			if a.tier ~= b.tier then
				return a.tier < b.tier
			end
			return a.price < b.price
		end)
		local selItem: Item? = nil
		if not shopBrand and (shopCat == "blade" or shopCat == "rubber" or shopCat == "shoe") then
			-- 맨 끝 카드: 새 장비 사러 가기 (가장 가까운 매장 길 안내)
			local buy = new("TextButton", { Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromRGB(24, 24, 22), LayoutOrder = 99999, Parent = grid }, { corner(12) })
			local st = stroke(Color3.fromRGB(212, 255, 64), 2)
			st.Parent = buy
			label({ Position = UDim2.new(0, 0, 0.18, 0), Size = UDim2.new(1, 0, 0, 56), TextSize = 46, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(212, 255, 64), Text = "+", Parent = buy })
			label({ Position = UDim2.new(0, 10, 0.46, 0), Size = UDim2.new(1, -20, 0, 24), TextSize = 17, Font = Enum.Font.GothamBlack, Text = "새 장비 사러 가기", Parent = buy })
			label({ Position = UDim2.new(0, 14, 0.58, 0), Size = UDim2.new(1, -28, 0, 44), TextSize = 12, TextWrapped = true, TextColor3 = Color3.fromRGB(190, 190, 184),
				Text = "장비는 바깥 동네 브랜드 매장에서만 팔아요. 누르면 가장 가까운 매장까지 길을 알려 줘요", Parent = buy })
			buy.Activated:Connect(function()
				local c = player.Character
				local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
				local best, bd = nil, math.huge
				for _, d in ipairs(workspace:GetDescendants()) do
					local id = d:GetAttribute("BrandStore")
					if d:IsA("BasePart") and type(id) == "string" and Config.Brands[id] and not (Config.Brands :: any)[id].secret then
						local dist = root and (d.Position - root.Position).Magnitude or 0
						if dist < bd then
							best, bd = id, dist
						end
					end
				end
				if best then
					guideTo(best)
				else
					toast("매장을 못 찾았어요")
				end
			end)
		end
		for i, it in ipairs(shown) do
			makeCard(it, i)
			if shopSel[shopCat] == it.id then
				selItem = it
			end
		end
		if not selItem then
			-- 고른 게 없으면 지금 쓰는 것 (없으면 첫 번째)
			for _, it in ipairs(list) do
				if it.using then
					selItem = it
					break
				end
			end
			selItem = selItem or shown[1]
			if selItem then
				shopSel[shopCat] = selItem.id
			end
		end
		renderDetail(selItem)
	end

	openShop = function(cat: string, brand: string?)
		shopCat = cat
		shopBrand = brand
		if brand and Config.Brands[brand] then
			toast(Config.Brands[brand].name .. ": " .. Config.Brands[brand].hi)
		end
		shopTier = 0
		confirmId = nil
		shop.Visible = true
		panel.Visible = false
		task.defer(renderShop) -- 크기가 정해진 뒤에
	end
	-- 바깥 동네 브랜드 매장 문 앞에서 "들어가기"
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
		local par = prompt.Parent
		local bid = par and par:GetAttribute("BrandStore")
		if type(bid) == "string" and Config.Brands[bid] then
			guideGen += 1
			clearGuide()
			openShop("blade", bid)
		end
	end)
	win:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if shop.Visible then
			renderShop()
		end
	end)
	-- 화면 ZIndex 는 전체 기준 (Global): 상점 안 모든 것을 어두운 막 (30) 위로 올린다. 나중에 생기는 카드도
	local function lift(o: Instance)
		if o:IsA("GuiObject") and not o:GetAttribute("Lifted") then
			o:SetAttribute("Lifted", true)
			o.ZIndex += 30
		end
	end
	for _, d in ipairs(shop:GetDescendants()) do
		lift(d)
	end
	shop.DescendantAdded:Connect(lift)
end

local function renderPanel()
	if panelMode == "stats" then
		renderStats()
	elseif panelMode == "skills" then
		renderSkills()
	elseif panelMode == "story" then
		renderStory()
	end
end
local function openPanel(mode: string, force: boolean?)
	if panel.Visible and panelMode == mode and not force then
		panel.Visible = false
		return
	end
	shop.Visible = false
	panelMode = mode
	panel.Visible = true
	renderPanel()
end
------------------------------------------------------------------------
-- 탁구 로봇 메뉴: 경기 (쉬움 · 보통 · 어려움) · 연습 (서브 · 서브 받기 · 로봇 랠리)
------------------------------------------------------------------------
local openRobot: (number) -> ()
local robotMenu: Frame
do
	robotMenu = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.94, 0, 0.86, 0), BackgroundColor3 = Color3.fromRGB(14, 18, 28), BackgroundTransparency = 0.04, Visible = false, ZIndex = 20, Parent = gui },
		{ corner(18), stroke(Color3.fromRGB(110, 255, 190), 2) })
	new("UISizeConstraint", { MaxSize = Vector2.new(620, 470), Parent = robotMenu })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(40, 60, 80), Color3.fromRGB(14, 18, 28)), Parent = robotMenu })
	local tableId = 0
	label({ Position = UDim2.new(0, 20, 0, 12), Size = UDim2.new(1, -80, 0, 40), Font = Enum.Font.GothamBlack, TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(120, 255, 180), Text = "🤖 탁구 로봇", ZIndex = 21, Parent = robotMenu })
	label({ Position = UDim2.new(0, 22, 0, 50), Size = UDim2.new(1, -44, 0, 20), Font = Enum.Font.Gotham, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(190, 200, 215), Text = "무엇을 할까요? 경기도 연습도 여기서", ZIndex = 21, Parent = robotMenu })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.new(0, 40, 0, 40), Text = "X", TextSize = 20, ZIndex = 21, Parent = robotMenu }, function()
		robotMenu.Visible = false
	end)
	local function pick(mode: string)
		robotMenu.Visible = false
		Request:FireServer("robot", tableId, mode)
	end
	local function section(y: number, text: string)
		label({ Position = UDim2.new(0, 22, 0, y), Size = UDim2.new(1, -44, 0, 24), Font = Enum.Font.GothamBlack, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, Text = text, ZIndex = 21, Parent = robotMenu })
	end
	local function row(y: number, h: number): Frame
		local f = new("Frame", { Position = UDim2.new(0, 18, 0, y), Size = UDim2.new(1, -36, 0, h), BackgroundTransparency = 1, ZIndex = 21, Parent = robotMenu })
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = f })
		return f
	end
	section(80, "⚔ 로봇과 경기  (" .. Config.POINTS_TO_WIN .. "점 내기)")
	local r1 = row(108, 96)
	local levels = { { "easy", "🟢", Color3.fromRGB(40, 120, 70) }, { "normal", "🟡", Color3.fromRGB(150, 120, 30) }, { "hard", "🔴", Color3.fromRGB(150, 40, 45) } }
	for i, lv in ipairs(levels) do
		local def = Config.AI[i]
		button({ Size = UDim2.new(1 / 3, -7, 1, 0), BackgroundColor3 = lv[3], BackgroundTransparency = 0.05, TextSize = 18, ZIndex = 22, Parent = r1,
			Text = string.format("%s %s\n💰 %d, ⭐ %d", lv[2], def.name, def.coins, def.xp) }, function()
			pick(lv[1])
		end)
	end
	section(218, "🎯 연습  (점수 없이 성공 수만)")
	local r2 = row(246, 150)
	for _, pr in ipairs(Config.Practice) do
		local b = button({ Size = UDim2.new(1 / 3, -7, 1, 0), BackgroundColor3 = Color3.fromRGB(28, 50, 70), BackgroundTransparency = 0.05, Text = "", ZIndex = 22, Parent = r2 }, function()
			pick(pr.id)
		end)
		label({ Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 34), TextSize = 28, Text = pr.icon, ZIndex = 23, Parent = b })
		label({ Position = UDim2.new(0, 8, 0, 44), Size = UDim2.new(1, -16, 0, 22), Font = Enum.Font.GothamBlack, TextSize = 16, Text = pr.name, ZIndex = 23, Parent = b })
		label({ Position = UDim2.new(0, 8, 0, 68), Size = UDim2.new(1, -16, 1, -74), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(190, 205, 220), Text = pr.desc, ZIndex = 23, Parent = b })
	end
	label({ Position = UDim2.new(0, 22, 1, -40), Size = UDim2.new(1, -44, 0, 24), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.fromRGB(150, 165, 185), Text = "연습 중에 그만두려면 위의 '나가기'", ZIndex = 21, Parent = robotMenu })
	openRobot = function(id: number)
		tableId = id
		panel.Visible = false
		shop.Visible = false
		robotMenu.Visible = true
	end
end
OpenEv.OnClientEvent:Connect(function(mode, arg)
	if mode == "robot" then
		openRobot(tonumber(arg) or 0)
		return
	end
	robotMenu.Visible = false
	openPanel(mode, true)
end)
local statsBtn = button({ Size = UDim2.new(0, 111, 1, 0), Text = "📊 선수", Parent = menu }, function()
	openPanel("stats")
end)
button({ Size = UDim2.new(0, 111, 1, 0), Text = "🏓 라켓", Parent = menu }, function()
	openShop("blade")
end)
local menu2 = new("Frame", { Position = UDim2.new(0, 12, 0, 172), Size = UDim2.new(0, 230, 0, 40), BackgroundTransparency = 1, Parent = gui })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = menu2 })
SL.skillBtn = button({ Size = UDim2.new(0, 111, 1, 0), Text = "🎓 기술", BackgroundColor3 = Color3.fromRGB(30, 100, 70), Parent = menu2 }, function()
	openPanel("skills")
end)
button({ Size = UDim2.new(0, 111, 1, 0), Text = "📖 스토리", BackgroundColor3 = Color3.fromRGB(130, 90, 20), Parent = menu2 }, function()
	openPanel("story")
end)
local menu3 = new("Frame", { Position = UDim2.new(0, 12, 0, 218), Size = UDim2.new(0, 230, 0, 40), BackgroundTransparency = 1, Parent = gui })
button({ Size = UDim2.new(1, 0, 1, 0), Text = "🛒 상점, 👟 탁구화", BackgroundColor3 = Color3.fromRGB(60, 70, 150), Parent = menu3 }, function()
	openShop("shoe")
end)

-- 관리자 (테스트용) 창: 관리자에게만 버튼이 보인다 (Studio 에선 늘). F2 로도 연다. 서버가 다시 확인한다
local adminBtn: TextButton
do
	local menu4 = new("Frame", { Position = UDim2.new(0, 12, 0, 266), Size = UDim2.new(0, 230, 0, 34), BackgroundTransparency = 1, Parent = gui })
	local win = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 380, 0, 400), BackgroundColor3 = DARK, Visible = false, ZIndex = 60, Parent = gui }, { corner(4), stroke(GOLD, 2) })
	label({ Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -70, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = GOLD, Text = "관리자, 테스트", ZIndex = 61, Parent = win })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 36, 0, 32), Text = "X", ZIndex = 61, Parent = win }, function()
		win.Visible = false
	end)
	label({ Position = UDim2.new(0, 16, 0, 42), Size = UDim2.new(1, -32, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = Color3.fromRGB(150, 150, 140), Text = "테스트용. 누르면 바로 저장돼요", ZIndex = 61, Parent = win })
	local grid = new("Frame", { Position = UDim2.new(0, 16, 0, 68), Size = UDim2.new(1, -32, 1, -84), BackgroundTransparency = 1, ZIndex = 61, Parent = win })
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 44), CellPadding = UDim2.new(0, 10, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	local cmds = {
		{ "돈 +100,000", "coins" }, { "레벨 +5", "level" },
		{ "능력 전부 최대", "stats" }, { "기술 전부 배우기", "skills" },
		{ "장비 전부 열기", "gear" }, { "패스 효과 켜기", "passes" },
		{ "속도 x1", "speed", 1 }, { "속도 x2", "speed", 2 },
		{ "속도 x3", "speed", 3 }, { "이번 경기 이기기", "win" },
	}
	for i, c in ipairs(cmds) do
		local b = button({ Text = c[1], TextSize = 15, LayoutOrder = i, ZIndex = 62, Parent = grid }, function()
			Request:FireServer("admin", c[2], c[3])
		end)
		local _ = b
	end
	-- 기록 지우기는 두 번 눌러야
	local armed = 0
	local resetB: TextButton
	resetB = button({ Text = "기록 처음으로", TextSize = 15, LayoutOrder = 99, ZIndex = 62, BackgroundColor3 = Color3.fromRGB(120, 40, 40), Parent = grid }, function()
		if os.clock() - armed < 3 then
			armed = 0
			resetB.Text = "기록 처음으로"
			Request:FireServer("admin", "reset")
		else
			armed = os.clock()
			resetB.Text = "한 번 더 누르면 지워요"
			task.delay(3, function()
				if armed ~= 0 and os.clock() - armed >= 3 then
					resetB.Text = "기록 처음으로"
				end
			end)
		end
	end)
	adminBtn = button({ Size = UDim2.new(1, 0, 1, 0), Text = "관리자 (F2)", TextSize = 14, Visible = false, BackgroundColor3 = Color3.fromRGB(70, 70, 64), Parent = menu4 }, function()
		win.Visible = not win.Visible
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.F2 then
			return
		end
		if adminBtn.Visible then
			win.Visible = not win.Visible
		end
	end)
end

local rebuildBarRef: (() -> ())? = nil
local selShot = "drive"
local selServe = "basic"
local function refreshMe()
	infoTop.Text = string.format("🏓 Lv %d   💰 %d   🏆 %d", me.level, me.coins, me.wins)
	xpFill.Size = UDim2.new(math.clamp(me.xp / math.max(1, me.xpNeed), 0, 1), 0, 1, 0)
	xpLbl.Text = string.format("경험치 %d / %d", me.xp, me.xpNeed)
	statsBtn.Text = me.points > 0 and string.format("📊 선수 (+%d)", me.points) or "📊 선수"
	statsBtn.BackgroundColor3 = me.points > 0 and Color3.fromRGB(150, 110, 30) or DARK
	if SL.skillBtn then
		SL.skillBtn.Text = (me.sp or 0) > 0 and string.format("🎓 기술 (SP %d)", me.sp) or "🎓 기술"
		SL.skillBtn.BackgroundColor3 = (me.sp or 0) > 0 and Color3.fromRGB(150, 110, 30) or Color3.fromRGB(30, 100, 70)
	end
	adminBtn.Visible = me.admin == true
	if panel.Visible then
		renderPanel()
	end
	if shop.Visible then
		renderShop()
	end
end
StateEv.OnClientEvent:Connect(function(s)
	me = s
	if not knows(selShot) then
		selShot = "drive"
	end
	if not knows(selServe) then
		selServe = "basic"
	end
	refreshMe()
	if rebuildBarRef then
		rebuildBarRef()
	end
end)
refreshMe()

------------------------------------------------------------------------
-- 경기 화면: 점수판 · 기술 막대 · 나가기
------------------------------------------------------------------------
local board = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 50), Size = UDim2.new(0, 420, 0, 64), BackgroundColor3 = DARK, BackgroundTransparency = 0.2, Visible = false, Parent = gui }, { corner(14), stroke(GOLD, 2) })
local nameL = label({ Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(0.4, -12, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = board })
local nameR = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.new(0.4, -12, 0, 22), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 15, Text = "", TextTruncate = Enum.TextTruncate.AtEnd, Parent = board })
local scoreLbl = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.new(0, 160, 0, 58), Font = Enum.Font.GothamBlack, TextSize = 40, TextColor3 = GOLD, Text = "0 : 0", Parent = board })
local serveDotL = label({ Position = UDim2.new(0, 12, 0, 30), Size = UDim2.new(0, 140, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, TextColor3 = Color3.fromRGB(150, 230, 255), Text = "", Parent = board })
local serveDotR = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 30), Size = UDim2.new(0, 140, 0, 24), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 14, TextColor3 = Color3.fromRGB(150, 230, 255), Text = "", Parent = board })
local msgLbl = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.3, 0), Size = UDim2.new(0, 640, 0, 40), Font = Enum.Font.GothamBlack, TextSize = 30, TextStrokeTransparency = 0.2, Text = "", Parent = gui })
-- 들어오는 공의 회전: 점수판 바로 아래 작게
local spinLbl = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.new(0, 420, 0, 26), Font = Enum.Font.GothamBlack, TextSize = 18, TextStrokeTransparency = 0.3, Text = "", Parent = gui })
-- 지금 할 일 한 줄 (기술 막대 바로 위, 어두운 띠)
local hintBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -128), Size = UDim2.new(0, 10, 0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(10, 12, 20), BackgroundTransparency = 0.35, Visible = false, Parent = gui }, { corner(17), new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }) })
local hintLbl = label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 17, Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(235, 240, 255), Text = "", Parent = hintBox })
-- 내 서브 차례: 가운데 크게
local servePrompt = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.62, 0), Size = UDim2.new(0, 520, 0, 44), Font = Enum.Font.GothamBlack, TextSize = 30, TextColor3 = Color3.fromRGB(255, 230, 120), TextStrokeTransparency = 0.1, Visible = false,
	Text = touch and "🏓 빨간 버튼으로 서브!" or "🏓 스페이스로 서브!", Parent = gui })
local leaveBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 56), Size = UDim2.new(0, 96, 0, 38), Text = "🚪 나가기", Visible = false, Parent = gui }, function()
	Request:FireServer("leave")
end)
local assistBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 100), Size = UDim2.new(0, 146, 0, 34), Text = "🦶 자동 이동: 꺼짐", TextSize = 13, BackgroundColor3 = DARK, Visible = false, Parent = gui }, function() end)
local lobbyHint = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(0, 620, 0, 24), TextSize = 16, TextColor3 = Color3.fromRGB(240, 240, 240), Text = "탁구대 끝 노란 동그라미에서 E. 🤖 컴퓨터, 🏓 사람, 🎓 기술 연습 (왼쪽), 📖 스토리 (오른쪽)", Parent = gui })

local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 680, 0, 100), BackgroundTransparency = 1, Visible = false, Parent = gui })
local barTitle = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -100), Size = UDim2.new(0, 300, 0, 20), TextSize = 13, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "", Visible = false, Parent = gui })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = bar })
local descLbl = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -168), Size = UDim2.new(0, 600, 0, 20), TextSize = 13, TextColor3 = Color3.fromRGB(200, 210, 230), Text = "", Visible = false, Parent = gui })

local barMode = "" -- "shot" / "serve"
local barBtns: { [string]: TextButton } = {}

local function buildBar(mode: string)
	if barMode == mode then
		return
	end
	barMode = mode
	for _, c in ipairs(bar:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	barBtns = {}
	table.clear(SL.btns)
	if mode == "shot" then
		-- 받기: 그 쪽 슬롯 3칸 (1 · 2 · 3) + 스페셜 3칸 (4 · 5 · 6). 누르고 있다가 떼면 그 칸 기술로 친다 (화면 버튼도 같다)
		for i = 1, 6 do
			local b = button({ Size = UDim2.new(0, touch and 92 or 104, 0, touch and 74 or 66), TextSize = 13, TextWrapped = true, Text = "", Parent = bar }, function() end)
			b.MouseButton1Down:Connect(function()
				SL.slot = i
				if SL.press then
					SL.press(i)
				end
			end)
			b.MouseButton1Up:Connect(function()
				if SL.release then
					SL.release(i)
				end
			end)
			SL.btns[i] = b
		end
		return
	end
	local list = mode == "serve" and Config.Serves or Config.Shots
	local w = #list > 6 and (touch and 74 or 88) or (touch and 96 or 104) -- 서브가 많으면 칸을 좁게
	for _, d in ipairs(list) do
		local ok = knows(d.id)
		local b = button({ Size = UDim2.new(0, w, 0, touch and 70 or 64), TextSize = 13, TextWrapped = true, Text = ok and string.format("%s\n%s\n[%s]", d.icon, d.name, d.key) or string.format("🔒\n%s\n[%s]", d.name, d.key),
			TextTransparency = ok and 0 or 0.45, Parent = bar }, function()
			if not ok then
				toast("🎓 '기술' 에서 배우면 쓸 수 있어요")
			elseif mode == "serve" then
				selServe = d.id
			else
				selShot = d.id
			end
		end)
		barBtns[d.id] = b
	end
end
-- 기술을 새로 배우면 막대를 다시 만든다
rebuildBarRef = function()
	local m = barMode
	barMode = ""
	if m ~= "" then
		buildBar(m)
	end
end

local function paintBar()
	if barMode == "shot" then
		local sd = SL.sideFor and SL.sideFor() or "fh"
		local arr = SL.slots(sd)
		local spArr = SL.slots("sp")
		local ready = SL.sig >= Config.SIG_NEED
		barTitle.Text = string.format("%s  1, 2, 3   ·   시그니처  4, 5, 6  %s", sd == "fh" and "포핸드" or "백핸드", ready and "✨ 기세 MAX!" or string.format("(기세 %g / %d)", SL.sig, Config.SIG_NEED))
		for i, b in ipairs(SL.btns) do
			local d = SL.def(i <= 3 and arr[i] or spArr[i - 3])
			local on = i == SL.slot
			local ok = knows(d.id)
			b.Text = string.format("%s\n%s\n[%d]", ok and d.icon or "🔒", d.name, i)
			b.TextTransparency = (ok and (i <= 3 or ready)) and 0 or 0.45
			b.BackgroundColor3 = on and Color3.fromRGB(200, 140, 30) or (i > 3 and (ready and Color3.fromRGB(130, 60, 180) or Color3.fromRGB(46, 30, 58)) or (sd == "fh" and DARK or Color3.fromRGB(34, 40, 70)))
		end
		return
	end
	local sel = barMode == "serve" and selServe or selShot
	local list = barMode == "serve" and Config.Serves or Config.Shots
	for _, d in ipairs(list) do
		local b = barBtns[d.id]
		if b then
			local on = d.id == sel
			b.BackgroundColor3 = on and Color3.fromRGB(200, 140, 30) or (knows(d.id) and DARK or Color3.fromRGB(30, 30, 36))
			b.Size = UDim2.new(0, b.Size.X.Offset, 0, on and (touch and 80 or 74) or (touch and 70 or 64))
			if on then
				barTitle.Text = (barMode == "serve" and "서브: " or "칠 기술: ") .. d.name
			end
		end
	end
end

------------------------------------------------------------------------
-- 탁구대 상태
------------------------------------------------------------------------
type TState = { id: number, phase: string, score: any, server: string, nameA: string, nameB: string, userA: number, userB: number, aiA: Model?, aiB: Model?, msg: string?, drill: any?, story: number?, intro: boolean?, outro: string? }

------------------------------------------------------------------------
-- 대사 화면 (스토리): 위아래 검은 띠 · 이름표 · 한 글자씩
------------------------------------------------------------------------
local dlgSkip: TextButton
local dialogueActive: () -> boolean
local playDialogue: (lines: { any }, chIdx: number, title: string?, onDone: ((boolean) -> ())?) -> ()
local closeDialogue: () -> ()
do
	local dlg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 20, Parent = gui })
	local barTop = new("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 20, Parent = dlg })
	local barBot = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 20, Parent = dlg })
	local dlgBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0, 720, 0, 118), BackgroundColor3 = Color3.fromRGB(14, 16, 26), BackgroundTransparency = 0.08, ZIndex = 21, Parent = dlg }, { corner(14), stroke(GOLD, 2) })
	new("UISizeConstraint", { MaxSize = Vector2.new(math.huge, math.huge), Parent = dlgBox })
	local dlgName = label({ Position = UDim2.new(0, 18, 0, -16), Size = UDim2.new(0, 10, 0, 32), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(200, 80, 50), TextSize = 18, Font = Enum.Font.GothamBlack, Text = "", ZIndex = 22, Parent = dlgBox })
	corner(8).Parent = dlgName
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = dlgName })
	local dlgText = label({ Position = UDim2.new(0, 22, 0, 26), Size = UDim2.new(1, -44, 1, -40), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 21, Font = Enum.Font.GothamBold, Text = "", ZIndex = 22, Parent = dlgBox })
	local dlgTitle = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(0, 600, 0, 40), TextSize = 30, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextStrokeTransparency = 0.2, Text = "", ZIndex = 22, Parent = dlg })
	local dlgSeq = 0
	local dlgAdvance: BindableEvent = Instance.new("BindableEvent")
	local _dlgNext = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.new(0, 96, 0, 30), Text = "다음", TextSize = 14, ZIndex = 23, Parent = dlgBox }, function()
		dlgAdvance:Fire()
	end)
	dlgSkip = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 14), Size = UDim2.new(0, 110, 0, 34), Text = "건너뛰기", TextSize = 14, ZIndex = 23, Parent = dlg }, function()
		dlgAdvance:Fire("skip")
	end)
	dialogueActive = function(): boolean
		return dlg.Visible
	end
	-- lines = { { who, text } }, chIdx = 스토리 장 번호. onDone(skipped)
	playDialogue = function(lines: { any }, chIdx: number, title: string?, onDone: ((boolean) -> ())?)
		dlgSeq += 1
		local seq = dlgSeq
		local ch = Config.Story[chIdx]
		dlg.Visible = true
		dlgTitle.Text = title or ""
		dlgSkip.Visible = onDone ~= nil
		TweenService:Create(barTop, TweenInfo.new(0.4), { Size = UDim2.new(1, 0, 0.11, 0) }):Play()
		TweenService:Create(barBot, TweenInfo.new(0.4), { Size = UDim2.new(1, 0, 0.11, 0) }):Play()
		task.spawn(function()
			local skipped = false
			for _, ln in ipairs(lines) do
				if seq ~= dlgSeq or skipped then
					break
				end
				local who, text = ln[1], ln[2]
				if who == "them" then
					dlgName.Text, dlgName.BackgroundColor3 = ch.name, ch.shirt:Lerp(Color3.new(0, 0, 0), 0.25)
				elseif who == "coach" then
					dlgName.Text, dlgName.BackgroundColor3 = "🧓 관장님", Color3.fromRGB(70, 110, 70)
				else
					dlgName.Text, dlgName.BackgroundColor3 = "🙂 " .. player.DisplayName, Color3.fromRGB(40, 90, 170)
				end
				-- 한 글자씩
				local n = utf8.len(text) or #text
				local done = false
				local conn = dlgAdvance.Event:Connect(function(arg)
					if arg == "skip" then
						skipped = true
					end
					done = true
				end)
				for i = 1, n do
					if done or seq ~= dlgSeq then
						break
					end
					local cut = utf8.offset(text, i + 1)
					dlgText.Text = string.sub(text, 1, (cut or (#text + 1)) - 1)
					task.wait(0.028)
				end
				dlgText.Text = text
				-- 다 쓴 뒤: 누르거나 잠깐 기다리면 다음
				if not done then
					done = false
					local t0 = os.clock()
					while not done and seq == dlgSeq and os.clock() - t0 < math.max(1.6, n * 0.06) do
						task.wait()
					end
				end
				conn:Disconnect()
			end
			if seq ~= dlgSeq then
				return
			end
			TweenService:Create(barTop, TweenInfo.new(0.3), { Size = UDim2.new(1, 0, 0, 0) }):Play()
			TweenService:Create(barBot, TweenInfo.new(0.3), { Size = UDim2.new(1, 0, 0, 0) }):Play()
			task.wait(0.3)
			if seq == dlgSeq then
				dlg.Visible = false
				dlgText.Text = ""
				if onDone then
					onDone(skipped)
				end
			end
		end)
	end
	closeDialogue = function()
		dlgSeq += 1
		dlg.Visible = false
	end
end

------------------------------------------------------------------------
-- 처음 하는 사람용: 치는 법 카드
------------------------------------------------------------------------
local howto = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(0, 520, 0, 384), BackgroundColor3 = Color3.fromRGB(16, 20, 32), BackgroundTransparency = 0.04, Visible = false, ZIndex = 15, Parent = gui }, { corner(18), stroke(GOLD, 2) })
label({ Position = UDim2.new(0, 0, 0, 14), Size = UDim2.new(1, 0, 0, 32), TextSize = 24, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "🏓 이렇게 쳐요", ZIndex = 16, Parent = howto })
local howList = new("Frame", { Position = UDim2.new(0, 22, 0, 58), Size = UDim2.new(1, -44, 0, 264), BackgroundTransparency = 1, ZIndex = 16, Parent = howto })
new("UIListLayout", { Padding = UDim.new(0, 8), Parent = howList })
for i, st in ipairs({
	{ "🏓", touch and "직접 움직여 공을 발밑 원 안에 두고, 🏓 버튼을 누르고 있다가 떼면 쳐요" or "WASD 로 직접 움직여 공을 발밑 원 안에 두고, 클릭 (스페이스, F) 을 누르고 있다가 떼면 쳐요", "공은 마우스가 가리키는 곳으로. 오래 누를수록 세게 (강타는 빗나가기 쉬움). 공이 꼭대기 근처에서 몸 가까이 있을 때 떼면 PERFECT" },
	{ "🟢", "공이 오면 바닥에 초록 동그라미가 떠요. 거기 서 있어야 팔이 닿아요", touch and "💨 대시 버튼으로 확 달려가요, 가만히 있으면 자동으로 걸어가요" or "Shift (또는 Q) = 💨 대시, 가만히 있으면 자동으로 걸어가요" },
	{ "🎯", touch and "치는 순간 조이스틱 방향으로 보내요" or "치는 순간 누른 방향으로 보내요", "앞(W) 깊게, 뒤(S) 짧게, 옆(A/D) 구석, 안 누르면 가운데 (파란 동그라미)" },
	{ "🔥", touch and "받을 땐 아래 칸 버튼을 누르고 있다가 떼기" or "받을 땐 1, 2, 3 (포핸드 / 백핸드) · 4, 5, 6 (시그니처) 을 누르고 있다가 떼기", "포핸드, 백핸드는 저절로. 시그니처는 기세가 3 차면 한 번. 기술은 🎓 기술 트리에서 SP 로 찍어요" },
	{ "🌀", touch and "내 서브: 서브 고르고 빨간 버튼" or "내 서브: 1 ~ 9, 0 으로 고르고 스페이스", "공 꼬리 색 = 회전, 위에 뜨는 글자로 회전을 읽어요" },
}) do
	local r = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Color3.fromRGB(30, 36, 54), ZIndex = 16, Parent = howList }, { corner(10) })
	label({ Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(0, 40, 1, 0), TextSize = 24, Text = st[1], ZIndex = 17, Parent = r })
	label({ Position = UDim2.new(0, 54, 0, 4), Size = UDim2.new(1, -60, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Font = Enum.Font.GothamBlack, Text = i .. ". " .. st[2], TextScaled = true, ZIndex = 17, Parent = r })
	label({ Position = UDim2.new(0, 54, 0, 25), Size = UDim2.new(1, -60, 0, 17), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, TextColor3 = Color3.fromRGB(180, 190, 215), Text = st[3], TextScaled = true, ZIndex = 17, Parent = r })
end
button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 180, 0, 42), Text = "알겠어요!", TextSize = 18, BackgroundColor3 = Color3.fromRGB(60, 140, 80), ZIndex = 17, Parent = howto }, function()
	howto.Visible = false
end)
local howtoShown = false
local helpBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -114, 0, 56), Size = UDim2.new(0, 44, 0, 38), Text = "❓", Visible = false, Parent = gui }, function()
	howto.Visible = not howto.Visible
end)
local tstate: { [number]: TState } = {}
local myId: number? = nil
local mySide: string? = nil

------------------------------------------------------------------------
-- 공
------------------------------------------------------------------------
type BallR = { part: BasePart, trail: Trail, sim: Ball.State?, simT: number, kind: string, hideAt: number, bounceFx: boolean, bouncedMine: boolean, launchN: number, toMe: boolean }
local balls: { [number]: BallR } = {}
local ballFolder = new("Folder", { Name = "PingBalls", Parent = workspace })

-- 소리 (로블록스 기본 소리)
local Debris = game:GetService("Debris")
local SOUNDS = {
	hit = { id = "rbxasset://sounds/clickfast.wav", speed = 1.15, vol = 0.9 },
	bounce = { id = "rbxasset://sounds/clickfast.wav", speed = 1.7, vol = 0.45 },
	win = { id = "rbxasset://sounds/victory.wav", speed = 1, vol = 0.5 },
	dash = { id = "rbxasset://sounds/swoosh.wav", speed = 1.25, vol = 0.6 },
	swing = { id = "rbxasset://sounds/swoosh.wav", speed = 1.7, vol = 0.45 },
	smack = { id = "rbxasset://sounds/clickfast.wav", speed = 0.72, vol = 1.3 }, -- 세게 칠 때 겹치는 낮은 소리
}
local function playAt(parent: Instance, kind: string)
	local d = SOUNDS[kind]
	if not d then
		return
	end
	local snd = Instance.new("Sound")
	snd.SoundId = d.id
	snd.PlaybackSpeed = d.speed * (0.95 + math.random() * 0.1)
	snd.Volume = d.vol
	snd.RollOffMaxDistance = 140
	snd.Parent = parent
	snd:Play()
	Debris:AddItem(snd, 3)
end

local function ballOf(id: number): BallR
	local b = balls[id]
	if b then
		return b
	end
	local prt = new("Part", { Name = "Ball" .. id, Shape = Enum.PartType.Ball, Size = Vector3.new(Config.BALL_SIZE, Config.BALL_SIZE, Config.BALL_SIZE), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
		Color = Color3.fromRGB(255, 255, 255), Material = Enum.Material.SmoothPlastic, Transparency = 1, Parent = ballFolder })
	local a0 = new("Attachment", { Position = Vector3.new(0, 0.12, 0), Parent = prt })
	local a1 = new("Attachment", { Position = Vector3.new(0, -0.12, 0), Parent = prt })
	local tr = new("Trail", { Attachment0 = a0, Attachment1 = a1, Lifetime = 0.22, FaceCamera = true, LightEmission = 0.6, Transparency = NumberSequence.new(0.2, 1), Enabled = false, Parent = prt })
	b = { part = prt, trail = tr, sim = nil, simT = 0, kind = "", hideAt = 0, bounceFx = true, bouncedMine = false, launchN = 0, toMe = false }
	balls[id] = b
	return b
end

-- 회전을 읽어 말로 / 색으로
local UP = Vector3.new(0, 1, 0)
local function spinOf(s: Ball.State): (number, number)
	local vh = Vector3.new(s.v.X, 0, s.v.Z)
	if vh.Magnitude < 0.1 then
		return 0, s.w.Y
	end
	return s.w:Dot(UP:Cross(vh.Unit)), s.w.Y
end
local function spinColor(ts: number, sd: number): Color3
	if math.abs(sd) > 60 and math.abs(sd) > math.abs(ts) then
		return Color3.fromRGB(190, 110, 255)
	elseif ts > 40 then
		return Color3.fromRGB(255, 110, 50)
	elseif ts < -40 then
		return Color3.fromRGB(70, 170, 255)
	end
	return Color3.fromRGB(240, 240, 240)
end
local function spinText(ts: number, sd: number): string
	local parts = {}
	if ts > 90 then
		table.insert(parts, "🔺 강한 윗회전")
	elseif ts > 40 then
		table.insert(parts, "🔺 윗회전")
	elseif ts < -90 then
		table.insert(parts, "🔻 강한 아랫회전")
	elseif ts < -40 then
		table.insert(parts, "🔻 아랫회전")
	end
	if math.abs(sd) > 60 then
		table.insert(parts, "옆회전")
	end
	if #parts == 0 then
		return "회전 적음"
	end
	return table.concat(parts, ", ")
end

local function bounceRing(at: Vector3, col: Color3)
	local r = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.03, 0.4, 0.4),
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = Enum.Material.Neon, Transparency = 0.2, Parent = ballFolder })
	TweenService:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.03, 2, 2), Transparency = 1 }):Play()
	task.delay(0.4, function()
		r:Destroy()
	end)
end

-- 타격감 효과: 불꽃 · 먼지 · 충격파 · 화면 번쩍 · 점수 튀기 (로블록스 기본 입자 그림만 쓴다)
local FX: { hit: (Vector3, Vector3, number) -> (), puff: (Vector3, number, number) -> (), flash: (number) -> (), pop: (GuiObject) -> () } = {} :: any
do
	local holder = new("Part", { Name = "FxHolder", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2), Parent = ballFolder })
	local aHit = new("Attachment", { Parent = holder })
	local spark = new("ParticleEmitter", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Enabled = false, Rate = 0, Lifetime = NumberRange.new(0.12, 0.28), Speed = NumberRange.new(14, 30),
		SpreadAngle = Vector2.new(55, 55), Drag = 7, LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0) }), Transparency = NumberSequence.new(0.05, 1),
		Color = ColorSequence.new(Color3.fromRGB(255, 250, 225), Color3.fromRGB(255, 170, 70)), Parent = aHit })
	local aPuff = new("Attachment", { Parent = holder })
	local puff = new("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Enabled = false, Rate = 0, Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(1.5, 4),
		SpreadAngle = Vector2.new(80, 80), Drag = 5, LightEmission = 0, LightInfluence = 0.8, EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
		Size = NumberSequence.new(0.25, 1.2), Transparency = NumberSequence.new(0.55, 1), Color = ColorSequence.new(Color3.fromRGB(235, 228, 214)), Parent = aPuff })
	-- 공을 친 자리: 치는 방향으로 불꽃, 세게 치면 충격파 고리
	FX.hit = function(at: Vector3, dir: Vector3, power: number)
		aHit.WorldCFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
		spark.Speed = NumberRange.new(10 + power * 10, 22 + power * 22)
		spark:Emit(math.floor(6 + power * 18))
		if power > 0.55 then
			local ring = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 0.6, 0.6),
				CFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(255, 226, 170), Material = Enum.Material.Neon, Transparency = 0.15, Parent = ballFolder })
			local big = 1.5 + power * 3.5
			TweenService:Create(ring, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.02, big, big), Transparency = 1 }):Play()
			Debris:AddItem(ring, 0.3)
		end
	end
	-- 바닥 · 탁구대 먼지 (튀기 · 착지)
	FX.puff = function(at: Vector3, n: number, size: number)
		aPuff.WorldCFrame = CFrame.new(at)
		puff.Size = NumberSequence.new(0.25 * size, 1.2 * size)
		puff:Emit(n)
	end
	-- 화면 번쩍 (내가 세게 · 정확히 쳤을 때만, 아주 짧게)
	local flash = Instance.new("Frame")
	flash:SetAttribute("Themed", true)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.ZIndex = 50
	flash.Active = false
	flash.Parent = gui
	FX.flash = function(strength: number)
		flash.BackgroundTransparency = 1 - strength
		TweenService:Create(flash, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	end
	-- 창이 열릴 때: 살짝 작게 시작해 툭 커지며 자리 잡는다. 상점은 뒤를 어둡게
	local function popIn(f: GuiObject)
		local sc = f:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = f })
		sc.Scale = 0.93
		TweenService:Create(sc, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			popIn(panel)
		end
	end)
	shop:GetPropertyChangedSignal("Visible"):Connect(function()
		if shop.Visible then
			local w = shop:FindFirstChildWhichIsA("Frame")
			if w then
				popIn(w)
			end
			shop.BackgroundTransparency = 1
			TweenService:Create(shop, TweenInfo.new(0.2), { BackgroundTransparency = 0.6 }):Play()
		end
	end)
	-- 숫자가 바뀌면 톡 튀어나왔다 돌아온다
	FX.pop = function(o: GuiObject)
		local sc = o:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = o })
		sc.Scale = 1.35
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- 받을 차례일 때: 떨어질 곳과 칠 자리 표시
local landMark = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 0.9, 0.9),
	Color = Color3.fromRGB(255, 230, 90), Material = Enum.Material.Neon, Transparency = 1, Parent = ballFolder })
local footMark = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 3.6, 3.6),
	Color = Color3.fromRGB(120, 255, 160), Material = Enum.Material.Neon, Transparency = 1, Parent = ballFolder })
local hitReady = false
local footGoal: Vector3? = nil -- 공을 받을 자리 (자동 이동 목표)
local footGoalN = 0

local function predict(id: number, side: string, s0: Ball.State)
	local o = TABLE_POS[id]
	local s = Ball.copy(s0)
	local bounced, serving = false, false
	local land, hit = nil, nil
	-- 서브면 서버 쪽 첫 바운드는 넘긴다
	if s0.p.Z * sideSign(side) < 0 then
		serving = true
	end
	for _ = 1, 900 do
		local ev, sd = Ball.step(s, P)
		if ev == "table" then
			if sd == side and not bounced then
				bounced = true
				land = s.p
			elseif serving and sd ~= side and not bounced then
				serving = false
			else
				break
			end
		elseif ev == "floor" or ev == "net" then
			break
		end
		if bounced and ((s.v.Y < 0 and s.p.Y <= P.TOP + 1.2) or math.abs(s.p.Z) > P.L / 2 + 1.2) then
			hit = s.p
			break
		end
	end
	if land then
		landMark.CFrame = CFrame.new(W(o, land - Vector3.new(0, P.R, 0)) + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90))
		landMark.Transparency = 0.25
	else
		landMark.Transparency = 1
	end
	if hit then
		local sg = sideSign(side)
		-- 오른손잡이: 공 오른쪽 옆으로 서면 포핸드
		local stand = W(o, Vector3.new(hit.X - 1.1 * sg, 0, hit.Z + sg * 1.3)) + Vector3.new(0, 0.06, 0)
		footGoal, footGoalN = stand, balls[id] and balls[id].launchN or 0
		footMark.CFrame = CFrame.new(stand) * CFrame.Angles(0, 0, math.rad(90))
		footMark.Transparency = 0.55
	else
		footMark.Transparency = 1
	end
end

------------------------------------------------------------------------
-- 긴장감: 랠리 숫자 · 불붙는 공 · 매치 포인트 · 듀스 · 득점/실점 번쩍 · 화면 흔들림
------------------------------------------------------------------------
local camFx = { shake = 0 }
local tensionOnLaunch: (number, string) -> ()
local tensionOnMatch: (any) -> ()
do
	local rallyN = 0
	local lastScore: { id: number, A: number, B: number }? = nil
	local streak = { side = "", n = 0 }
	local rallyLbl = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.new(0, 220, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 26, TextStrokeTransparency = 0.2, Text = "", Parent = gui })
	local rallyScale = new("UIScale", { Parent = rallyLbl })
	-- 가운데 큰 글씨 (튀어나왔다 사라진다)
	local banner = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(0, 700, 0, 70), Font = Enum.Font.GothamBlack, TextSize = 52, TextStrokeTransparency = 0, Text = "", TextTransparency = 1, TextStrokeColor3 = Color3.new(0, 0, 0), ZIndex = 12, Parent = gui })
	local bannerScale = new("UIScale", { Parent = banner })
	local bannerSeq = 0
	local function showBanner(text: string, col: Color3, hold: number?)
		bannerSeq += 1
		local seq = bannerSeq
		banner.Text = text
		banner.TextColor3 = col
		banner.TextTransparency = 0
		banner.TextStrokeTransparency = 0
		bannerScale.Scale = 1.8
		TweenService:Create(bannerScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(hold or 1.1, function()
			if seq == bannerSeq then
				TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end
	-- 화면 가장자리 빛 (빨강 = 위기 · 초록 = 득점)
	local vig = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = gui })
	local edges: { Frame } = {}
	for i, e in ipairs({ { UDim2.new(1, 0, 0.18, 0), UDim2.fromScale(0, 0), 90 }, { UDim2.new(1, 0, 0.18, 0), UDim2.fromScale(0, 0.82), -90 }, { UDim2.new(0.14, 0, 1, 0), UDim2.fromScale(0, 0), 0 }, { UDim2.new(0.14, 0, 1, 0), UDim2.fromScale(0.86, 0), 180 } }) do
		local f = new("Frame", { Size = e[1], Position = e[2], BackgroundColor3 = Color3.new(1, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = vig })
		new("UIGradient", { Rotation = e[3], Transparency = NumberSequence.new(0, 1), Parent = f })
		edges[i] = f
	end
	local vigPulse = false
	local function flashEdges(col: Color3, strength: number, time: number)
		for _, f in ipairs(edges) do
			f.BackgroundColor3 = col
			f.BackgroundTransparency = 1 - strength
			TweenService:Create(f, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		end
	end
	-- 매치 포인트 동안 빨간 가장자리가 심장 뛰듯
	task.spawn(function()
		while true do
			task.wait(0.9)
			if vigPulse then
				flashEdges(Color3.fromRGB(255, 40, 40), 0.45, 0.8)
			end
		end
	end)
	local function beep(pitch: number)
		local snd = Instance.new("Sound")
		snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		snd.PlaybackSpeed = pitch
		snd.Volume = 0.5
		snd.Parent = gui
		snd:Play()
		Debris:AddItem(snd, 2)
	end

	tensionOnLaunch = function(id: number, kind: string)
		if id ~= myId or kind == "toss" then
			return
		end
		rallyN += 1
		local b = balls[id]
		-- 랠리가 길수록 공 꼬리가 뜨거워진다
		if b and rallyN >= 8 then
			local hot = rallyN >= 14 and Color3.fromRGB(255, 60, 40) or Color3.fromRGB(255, 150, 40)
			b.trail.Color = ColorSequence.new(Color3.fromRGB(255, 240, 160), hot)
			b.trail.Lifetime = rallyN >= 14 and 0.4 or 0.3
		elseif b then
			b.trail.Lifetime = 0.22
		end
		if rallyN >= 3 then
			rallyLbl.Text = "🔥 랠리 " .. rallyN
			rallyLbl.TextColor3 = rallyN >= 14 and Color3.fromRGB(255, 80, 60) or (rallyN >= 8 and Color3.fromRGB(255, 160, 50) or Color3.fromRGB(255, 230, 140))
			rallyScale.Scale = 1.35
			TweenService:Create(rallyScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		if rallyN == 6 or rallyN == 10 or rallyN == 15 or rallyN == 20 or rallyN == 30 then
			showBanner(rallyN >= 15 and ("🔥🔥 랠리 " .. rallyN .. "! 🔥🔥") or ("🔥 랠리 " .. rallyN .. "!"), Color3.fromRGB(255, 170, 60), 0.8)
			beep(1 + rallyN * 0.02)
		end
		if rallyN >= 10 then
			camFx.shake = math.max(camFx.shake, 0.12)
		end
	end

	tensionOnMatch = function(d: any)
		if d.id ~= myId or not mySide then
			return
		end
		local mine = mySide :: string
		local opp = mine == "A" and "B" or "A"
		-- 누가 점수를 땄는지: 지난 점수와 비교
		local sc = d.score or { A = 0, B = 0 }
		local pointTo: string? = nil
		if lastScore and lastScore.id == d.id then
			if (sc.A or 0) > lastScore.A then
				pointTo = "A"
			elseif (sc.B or 0) > lastScore.B then
				pointTo = "B"
			end
		end
		lastScore = { id = d.id, A = sc.A or 0, B = sc.B or 0 }
		if d.phase == "ready" or d.phase == "idle" or d.phase == "starting" then
			rallyN = 0
			rallyLbl.Text = ""
		end
		if d.phase == "over" then
			vigPulse = false
		end
		if d.phase == "idle" then
			vigPulse = false
			streak.side, streak.n = "", 0
			lastScore = nil
			return
		end
		if d.drill then
			vigPulse = false
			if pointTo then
				flashEdges(pointTo == mine and Color3.fromRGB(60, 255, 120) or Color3.fromRGB(255, 60, 60), 0.5, 0.6)
			end
			return
		end
		-- 점수가 났다
		if pointTo then
			local won = pointTo == mine
			if streak.side == pointTo then
				streak.n += 1
			else
				streak.side, streak.n = pointTo, 1
			end
			flashEdges(won and Color3.fromRGB(60, 255, 120) or Color3.fromRGB(255, 50, 50), won and 0.55 or 0.7, 0.7)
			if not won then
				camFx.shake = 0.5
			end
			local txt = won and "득점!" or "실점…"
			if streak.n >= 3 then
				txt = won and ("🔥 " .. streak.n .. "연속 득점!") or ("상대 " .. streak.n .. "연속 득점…")
			end
			showBanner(txt, won and Color3.fromRGB(110, 255, 150) or Color3.fromRGB(255, 110, 110), 0.9)
		end
		-- 다음 서브 전: 매치 포인트 · 듀스
		if d.phase == "ready" and d.score then
			local a, b = d.score[mine] or 0, d.score[opp] or 0
			vigPulse = false
			if a >= 10 and b >= 10 and a == b then
				task.delay(0.9, function()
					showBanner("⚡ 듀스! ⚡", Color3.fromRGB(255, 230, 90), 1.4)
					beep(1.2)
				end)
			elseif a >= 10 and a > b then
				task.delay(0.9, function()
					showBanner("🏆 내 매치 포인트!", GOLD, 1.4)
					beep(1.5)
				end)
			elseif b >= 10 and b > a then
				vigPulse = true
				task.delay(0.9, function()
					showBanner("⚠ 상대 매치 포인트!", Color3.fromRGB(255, 90, 90), 1.4)
					beep(0.8)
				end)
			end
		end
	end
end

LaunchEv.OnClientEvent:Connect(function(id: number, d)
	local b = ballOf(id)
	b.sim = { p = d.p, v = d.v, w = d.w }
	b.simT = d.t0
	b.kind = d.kind
	b.hideAt = 0
	b.bouncedMine = false
	b.launchN += 1
	b.toMe = id == myId and mySide ~= nil and d.kind ~= "toss" and ((d.v.Z > 0) == (mySide == "B"))
	if d.kind ~= "toss" then
		-- 치는 소리 · 번쩍
		b.part.Position = W(TABLE_POS[id], d.p)
		playAt(b.part, "hit")
		local fl = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.5, 0.5),
			Position = W(TABLE_POS[id], d.p), Color = Color3.fromRGB(255, 250, 220), Material = Enum.Material.Neon, Transparency = 0.1, Parent = ballFolder })
		TweenService:Create(fl, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(2.2, 2.2, 2.2), Transparency = 1 }):Play()
		Debris:AddItem(fl, 0.3)
		-- 세기에 따라 불꽃 · 충격파 · 묵직한 소리 · 굵은 꼬리
		local wv = Vector3.new(d.v.X * Config.VIS_XZ, d.v.Y * Config.VIS_Y, d.v.Z * Config.VIS_XZ)
		local pw = math.clamp((d.v.Magnitude - 9) / 24, 0, 1)
		FX.hit(W(TABLE_POS[id], d.p), wv.Magnitude > 0.01 and wv.Unit or Vector3.yAxis, pw)
		if pw > 0.7 then
			playAt(b.part, "smack")
		end
		b.trail.WidthScale = NumberSequence.new(1 + pw * 0.9, 0)
	end
	b.part.Transparency = 0
	b.trail.Enabled = d.kind ~= "toss"
	local ts, sd = spinOf(b.sim)
	b.trail.Color = ColorSequence.new(spinColor(ts, sd))
	landMark.Transparency = 1
	footMark.Transparency = 1
	if id == myId and mySide and d.kind ~= "toss" then
		-- 상대가 친 공이면: 회전 알려 주고 떨어질 곳 표시
		local toMe = (d.v.Z > 0) == (mySide == "B")
		if toMe then
			spinLbl.Text = spinText(ts, sd)
			spinLbl.TextColor3 = spinColor(ts, sd)
			predict(id, mySide, b.sim)
		else
			spinLbl.Text = ""
		end
	end
	tensionOnLaunch(id, d.kind)
end)

------------------------------------------------------------------------
-- 몸 동작 (R15 관절을 직접 돌린다. 서버는 누가 무슨 동작인지만 알린다)
--   sh/ls = 오른팔/왼팔 어깨 (x 앞으로 들기, z 바깥으로), waist = 허리 (x 숙이기, y 왼쪽으로 틀기), roll/pitch = 손목
------------------------------------------------------------------------
type Pose = { sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number, hip: number, step: number, el: number, rstep: number, hop: number, wide: number, lel: number? }
type Key = { t: number, ease: string, pose: Pose }
-- hip = 골반째 몸 돌리기 (도, + 왼쪽) · step = 왼발 내딛기 (0 ~ 1, 크면 깊게 런지)
local function Po(sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number, hip: number?, step: number?): Pose
	return { sh = sh, ls = ls, waist = waist, roll = roll, pitch = pitch, hip = hip or 0, step = step or 0, el = 55, rstep = 0, hop = 0, wide = 0 }
end
-- 팔꿈치 · 오른발 · 몸 띄우기 · 발 벌리기를 더한다
--   el = 오른 팔꿈치 굽힘 (도) · rstep = 오른발 앞으로 (+) / 뒤로 (-) · hop = 몸 높이 (스터드, + 뜀 / - 낮춤) · wide = 발 더 벌리기 (0 ~ 1)
local function E(p: Pose, el: number, rstep: number?, hop: number?, wide: number?): Pose
	p.el, p.rstep, p.hop, p.wide = el, rstep or 0, hop or 0, wide or 0
	return p
end
local REST = E(Po({ 12, 35, 1 }, { 34, 0, -16 }, { 20, 0, 0 }, 85, 2, 0, 0), 110, 0, 0, 0) -- 준비 자세: 숙이고 팔꿈치를 굽혀 라켓을 몸 앞에, 면은 앞을 본다
-- 기술마다 다른 몸 · 발 · 팔: 뒤로 빼기 → 내딛으며 휘두르기 → 끝까지 마무리 → 준비 자세
--   팔 · 손목 각도는 손 · 팔꿈치 · 라켓 면이 실제 자세의 자리에 오도록 계산했다 (악수 그립 기준)
local ANIMS: { [string]: { dur: number, keys: { Key } } } = {
	-- 포핸드 드라이브: 허리를 오른쪽으로 감아 라켓을 무릎 옆까지 내렸다가 → 몸 오른쪽 앞에서 면을 덮어 맞히고 → 팔꿈치를 접으며 이마 앞까지
	drive = { dur = 0.5, keys = {
		{ t = 0.26, ease = "windup", pose = E(Po({ -6, 15, 21 }, { 62, 0, 18 }, { 24, -32, 0 }, 48, 24, -22, 0.15), 15, -0.25, 0, 0.2) },
		{ t = 0.42, ease = "strike", pose = E(Po({ 83, -24, 34 }, { 30, 0, -30 }, { 8, 22, 0 }, -62, 40, 14, 0.85), 33, 0, 0.04, 0.2) },
		{ t = 0.62, ease = "follow", pose = E(Po({ 70, 11, 23 }, { 22, 0, -12 }, { 4, 45, 0 }, -77, 15, 28, 0.8), 64, 0, 0, 0.2) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 백핸드: 팔꿈치를 앞에 두고 라켓을 배 앞으로 접었다가 → 팔뚝을 펴며 몸 앞에서 → 오른쪽 위로 뻗어 끝
	back = { dur = 0.45, keys = {
		{ t = 0.25, ease = "windup", pose = E(Po({ 23, 35, 7 }, { 42, 0, 22 }, { 16, 22, 0 }, 47, -5, 12, 0.1), 80, 0.15, -0.03, 0.35) },
		{ t = 0.44, ease = "strike", pose = E(Po({ 46, 35, -36 }, { 30, 0, -8 }, { 6, -14, 0 }, 45, -11, -8, 0.25), 91, 0.35, 0.02, 0.3) },
		{ t = 0.62, ease = "follow", pose = E(Po({ 67, 24, -38 }, { 26, 0, -14 }, { 4, -26, 0 }, 50, 17, -14, 0.25), 89, 0.3, 0, 0.3) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 스매시: 팔꿈치를 들고 라켓을 머리 뒤로 → 앞 높은 곳에서 덮어 내리꽂고 → 왼쪽 아래로 끝
	smash = { dur = 0.55, keys = {
		{ t = 0.34, ease = "windup", pose = E(Po({ 115, 5, 39 }, { 120, 0, -35 }, { -10, -30, 0 }, 15, 22, -24, 0), 61, -0.5, 0.08, 0.1) },
		{ t = 0.48, ease = "strike", pose = E(Po({ 127, 9, 32 }, { 30, 0, -15 }, { 22, 26, 0 }, -73, 31, 18, 1), 23, 0, 0.22, 0.1) },
		{ t = 0.66, ease = "follow", pose = E(Po({ 48, 22, 11 }, { 20, 0, -10 }, { 28, 36, 0 }, -29, -20, 24, 0.95), 38, 0, 0, 0.1) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 포핸드 커트: 면을 하늘로 열고 앞으로 밀며 공 밑을 깎는다
	cut = { dur = 0.5, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 22, 35, -2 }, { 35, 0, -15 }, { 14, -14, 0 }, 85, 40, -10, 0), 130, 0.45, 0, 0.15) },
		{ t = 0.48, ease = "strike", pose = E(Po({ 60, 4, 2 }, { 26, 0, -12 }, { 24, 10, 0 }, 85, 25, 8, 0), 58, 0.75, -0.04, 0.15) },
		{ t = 0.64, ease = "follow", pose = E(Po({ 75, -2, 3 }, { 26, 0, -12 }, { 25, 13, 0 }, 85, 20, 10, 0), 36, 0.7, -0.04, 0.15) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 백핸드 커트: 배 앞에서 면을 열고 앞 아래로 밀어 깎는다
	bcut = { dur = 0.5, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 36, 35, -5 }, { 38, 0, 20 }, { 14, 16, 0 }, -23, -20, 8, 0.1), 104, 0.35, 0, 0.25) },
		{ t = 0.48, ease = "strike", pose = E(Po({ 54, 35, -28 }, { 28, 0, -8 }, { 24, -6, 0 }, -47, -31, -4, 0.1), 86, 0.75, -0.04, 0.25) },
		{ t = 0.64, ease = "follow", pose = E(Po({ 57, 35, -30 }, { 28, 0, -10 }, { 25, -10, 0 }, -51, -30, -6, 0.1), 82, 0.7, -0.04, 0.25) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 포핸드 블록: 라켓을 세워 면을 앞으로, 짧게 대 준다
	block = { dur = 0.36, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 19, 35, 5 }, { 30, 0, -12 }, { 14, -6, 0 }, -85, 12, -4, 0), 116, 0.1, -0.03, 0.35) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 47, 17, 6 }, { 30, 0, -12 }, { 14, 8, 0 }, -85, 17, 5, 0), 75, 0.1, -0.03, 0.35) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 백핸드 블록: 몸 앞에서 라켓을 눕혀 짧게 대 준다
	bblock = { dur = 0.36, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 41, 35, -21 }, { 32, 0, 10 }, { 14, 8, 0 }, 38, -13, 5, 0), 97, 0.1, -0.03, 0.35) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 56, 35, -38 }, { 30, 0, -8 }, { 14, -4, 0 }, 36, -15, -3, 0), 93, 0.1, -0.03, 0.35) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 포핸드 플릭: 탁구대 위로 손을 넣고 손목을 젖혔다가 앞 위로 튕긴다
	flick = { dur = 0.4, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 51, 15, -21 }, { 28, 0, -10 }, { 26, -8, 0 }, -15, 40, -5, 0), 89, 1, -0.1, 0) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 72, 7, 10 }, { 28, 0, -10 }, { 16, 12, 0 }, -8, -4, 6, 0), 50, 1, -0.06, 0) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 백핸드 플릭: 손목을 배 쪽으로 감았다가 앞 위로 튕긴다
	bflick = { dur = 0.4, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ 43, 35, -2 }, { 30, 0, 12 }, { 26, 14, 0 }, 48, 0, 6, 0), 81, 1, -0.1, 0.1) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 69, 29, -27 }, { 28, 0, -10 }, { 16, -10, 0 }, 19, 21, -5, 0), 90, 1, -0.06, 0.1) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 로브: 뒤로 물러나 라켓을 무릎 밑까지 내렸다가 열린 면으로 크게 퍼 올린다
	lob = { dur = 0.55, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ -7, 5, 21 }, { 30, 0, -20 }, { 6, -28, 0 }, 60, 26, -18, -0.5), 15, -0.6, 0.04, 0.1) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 67, -27, 26 }, { 45, 0, -20 }, { -10, 10, 0 }, 3, 40, 8, -0.3), 37, -0.4, 0.1, 0.1) },
		{ t = 0.66, ease = "follow", pose = E(Po({ 88, 11, 15 }, { 45, 0, -20 }, { -14, 18, 0 }, 0, 6, 14, -0.2), 68, -0.3, 0.04, 0.1) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 서브 토스: 왼손을 들어 공을 띄우고 라켓은 오른쪽 뒤로 내려 둔다
	toss = { dur = 0.6, keys = {
		{ t = 0.3, ease = "windup", pose = E(Po({ -17, -15, 18 }, { 150, 0, -5 }, { 6, -30, 0 }, 49, -19, -10, 0.1), 54, 0, 0.03, 0.45) },
		{ t = 1, ease = "hold", pose = E(Po({ 4, -27, 18 }, { 125, 0, -5 }, { 10, -40, 0 }, 31, -25, -18, 0.15), 58, 0, 0, 0.45) },
	} },
	-- 기본 서브: 면을 살짝 열고 앞으로 밀어 친다
	servebasic = { dur = 0.4, keys = {
		{ t = 0.35, ease = "strike", pose = E(Po({ 32, 14, 0 }, { 50, 0, -10 }, { 12, 10, 0 }, 85, 26, 5, 0.3), 82, 0, 0, 0.45) },
		{ t = 0.55, ease = "follow", pose = E(Po({ 48, 4, -4 }, { 35, 0, -10 }, { 10, 15, 0 }, 85, 26, 8, 0.3), 62, 0, 0, 0.45) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 펜듈럼: 팔꿈치를 들고 라켓 끝을 아래로, 몸 오른쪽에서 안쪽으로 쓸어 친다
	servehit = { dur = 0.45, keys = {
		{ t = 0.35, ease = "strike", pose = E(Po({ 12, 1, 58 }, { 60, 0, -10 }, { 18, 26, 0 }, 56, 23, 15, 0.5), 70, -0.3, -0.08, 0.4) },
		{ t = 0.55, ease = "follow", pose = E(Po({ 12, 16, 49 }, { 40, 0, -10 }, { 14, 32, 0 }, 62, 40, 20, 0.4), 74, -0.3, -0.05, 0.4) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 대시: 낮게 웅크렸다가 몸을 던지듯 뛰고 착지에서 눌렀다 일어난다. 라켓은 몸 앞에 붙여 둔다
	dash = { dur = 0.5, keys = {
		{ t = 0.12, ease = "windup", pose = E(Po({ 2, 9, 4 }, { 10, 0, -20 }, { 28, 0, 0 }, 41, -10, 0, 0), 96, 0, -0.18, 0.6) },
		{ t = 0.5, ease = "strike", pose = E(Po({ 8, -11, 6 }, { -35, 0, -55 }, { 22, 0, 0 }, 27, -13, 0, 0), 82, 0, 0.08, 1) },
		{ t = 0.72, ease = "follow", pose = E(Po({ 5, 5, 3 }, { 20, 0, -30 }, { 26, 0, 0 }, 17, -9, 0, 0), 96, 0, -0.2, 0.7) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	-- 공이 오면 미리 뒤로 빼고 기다린다 (치는 순간 여기서 바로 휘두른다)
	prepF = { dur = 0.28, keys = {
		{ t = 1, ease = "windup", pose = E(Po({ -9, 14, 22 }, { 58, 0, 16 }, { 22, -28, 0 }, 52, 25, -20, 0.15), 15, -0.2, 0, 0.25) },
	} },
	prepB = { dur = 0.28, keys = {
		{ t = 1, ease = "windup", pose = E(Po({ 23, 35, 3 }, { 40, 0, 20 }, { 14, 18, 0 }, 48, -4, 10, 0.15), 85, 0.1, 0, 0.3) },
	} },
}
-- 치는 순간 발을 세게 디디는 기술 (운동화 삐익)
local SQUEAK_SHOT = { drive = true, smash = true, cut = true, flick = true, lob = true, bcut = true, bflick = true, jsmash = true, switch = true, behind = true, tweener = true, dive = true, turn360 = true, servesquat = true }
local HOLD = { toss = true, prepF = true, prepB = true }
-- 시그니처 동작: 점프 스매시 = 스매시를 크게 뛰어서, 핸드 스위치 = 포핸드 드라이브를 왼팔로 (좌우를 뒤집는다)
do
	local function copyPose(p: Pose): Pose
		return { sh = table.clone(p.sh), ls = table.clone(p.ls), waist = table.clone(p.waist), roll = p.roll, pitch = p.pitch, hip = p.hip, step = p.step, el = p.el, rstep = p.rstep, hop = p.hop, wide = p.wide }
	end
	local js: { Key } = {}
	for _, k in ipairs(ANIMS.smash.keys) do
		local q = REST
		if k.pose ~= REST then
			q = copyPose(k.pose)
			q.hop += k.ease == "strike" and 0.9 or (k.ease == "windup" and 0.35 or 0.1)
		end
		table.insert(js, { t = k.t, ease = k.ease, pose = q })
	end
	ANIMS.jsmash = { dur = 0.62, keys = js }
	local sw: { Key } = {}
	for _, k in ipairs(ANIMS.drive.keys) do
		local q = REST
		if k.pose ~= REST then
			local o = k.pose
			q = copyPose(o)
			q.ls = { o.sh[1], -o.sh[2], -o.sh[3] }
			q.sh = { 25, 0, 12 } -- 빈 오른손은 몸 옆에
			q.waist = { o.waist[1], -o.waist[2], -o.waist[3] }
			q.hip = -o.hip
			q.step, q.rstep = math.max(0, o.rstep), o.step
			q.el = 35
			q.lel = o.el
			q.roll, q.pitch = o.roll, o.pitch
		end
		table.insert(sw, { t = k.t, ease = k.ease, pose = q })
	end
	ANIMS.switch = { dur = 0.55, keys = sw }
	-- 노룩 · 360 턴: 포핸드 드라이브 동작 그대로 (고개 돌리기 · 한 바퀴 돌기는 playAnim 이 더한다)
	local function cloneAnim(src: string, dur: number, edit: ((Key) -> ())?): { dur: number, keys: { Key } }
		local out: { Key } = {}
		for _, k in ipairs(ANIMS[src].keys) do
			local nk = { t = k.t, ease = k.ease, pose = k.pose == REST and REST or copyPose(k.pose) }
			if edit and nk.pose ~= REST then
				edit(nk)
			end
			table.insert(out, nk)
		end
		return { dur = dur, keys = out }
	end
	ANIMS.nolook = cloneAnim("drive", 0.5)
	ANIMS.turn360 = cloneAnim("drive", 0.75)
	-- 다이빙 리턴: 크게 내딛으며 몸을 날려 낮게 깔리고, 천천히 일어난다
	ANIMS.dive = cloneAnim("drive", 0.95, function(k: Key)
		local q = k.pose
		if k.ease == "strike" or k.ease == "follow" then
			q.step, q.hop, q.wide = 1.4, -0.7, 0.7
			q.waist[1] += 30
			q.sh[1] += 12
			q.el = math.max(10, q.el - 20)
		end
	end)
	-- 스쿼트 서브: 시계추 서브를 치는 순간 확 주저앉으며
	ANIMS.servesquat = cloneAnim("servehit", 0.55, function(k: Key)
		if k.ease == "strike" or k.ease == "follow" then
			k.pose.hop = -0.65
			k.pose.wide = 0.6
			k.pose.waist[1] += 15
		end
	end)
	-- 비하인드 백: 오른 어깨를 뒤로 틀고 손을 허리 뒤로 감아, 등 뒤에서 친다 (IK 로 풀었다)
	ANIMS.behind = { dur = 0.62, keys = {
		{ t = 0, ease = "out", pose = REST },
		{ t = 0.36, ease = "windup", pose = E(Po({ 0, -4, 15 }, { 40, 0, 25 }, { 12, -10, 0 }, 24, 21, -12, 0), 77, 0.1, 0, 0.3) },
		{ t = 0.52, ease = "strike", pose = E(Po({ -36, 16, 1 }, { 45, 0, 30 }, { 14, -34, 0 }, -17, -23, -24, 0), 15, 0.2, -0.04, 0.3) },
		{ t = 0.72, ease = "follow", pose = E(Po({ -36, -22, 2 }, { 40, 0, 25 }, { 10, -40, 0 }, 18, 31, -28, 0), 14, 0.15, 0, 0.3) },
		{ t = 1, ease = "recover", pose = REST },
	} }
	-- 다리 사이 샷: 허리를 깊이 숙이고 라켓을 다리 사이로 앞에서 뒤로 쳐 올린다 (IK 로 풀었다)
	ANIMS.tweener = { dur = 0.66, keys = {
		{ t = 0, ease = "out", pose = REST },
		{ t = 0.36, ease = "windup", pose = E(Po({ 36, 35, 2 }, { 30, 0, 25 }, { 48, 0, 0 }, 49, 20, 0, 0), 62, 0, -0.4, 0.9) },
		{ t = 0.52, ease = "strike", pose = E(Po({ 33, 35, -11 }, { 25, 0, 25 }, { 62, 0, 0 }, 60, 33, 0, 0), 36, 0, -0.55, 1) },
		{ t = 0.72, ease = "follow", pose = E(Po({ -17, 35, -9 }, { 20, 0, 15 }, { 40, 0, 0 }, 65, 35, 0, 0), 46, 0, -0.3, 0.6) },
		{ t = 1, ease = "recover", pose = REST },
	} }
end
-- 맞는 순간 멈칫하는 시간 (초): 셀수록 길게
local HITSTOP: { [string]: number } = { drive = 0.045, smash = 0.07, back = 0.035, cut = 0.03, flick = 0.03, lob = 0.03, servehit = 0.03, jsmash = 0.09, switch = 0.05, behind = 0.05, tweener = 0.05, dive = 0.05, nolook = 0.045, turn360 = 0.08 }
local function ease(kind: string, a: number): number
	if kind == "windup" then
		return 0.5 - math.cos(a * math.pi) / 2
	elseif kind == "strike" then
		return 1 - (1 - a) ^ 4
	elseif kind == "follow" then
		return 1 - (1 - a) ^ 2
	elseif kind == "hold" then
		return a
	end
	return a * a * (3 - 2 * a)
end
local function lerpPose(a: Pose, b: Pose, f: number): Pose
	local function v(x: { number }, y: { number }): { number }
		return { x[1] + (y[1] - x[1]) * f, x[2] + (y[2] - x[2]) * f, x[3] + (y[3] - x[3]) * f }
	end
	local function n(x: number, y: number): number
		return x + (y - x) * f
	end
	local q = E(Po(v(a.sh, b.sh), v(a.ls, b.ls), v(a.waist, b.waist), n(a.roll, b.roll), n(a.pitch, b.pitch), n(a.hip, b.hip), n(a.step, b.step)), n(a.el, b.el), n(a.rstep, b.rstep), n(a.hop, b.hop), n(a.wide, b.wide))
	if a.lel or b.lel then
		q.lel = n(a.lel or 65, b.lel or 65)
	end
	return q
end

-- 관절: 예전 Motor6D 와 새 관절 (AnimationConstraint, 로블록스 "아바타 관절 업그레이드") 둘 다
--   Motor6D 는 C0 를, AnimationConstraint 는 Attachment0 의 CFrame 을 돌린다 (같은 뜻)
type Joint = Instance
local function jointBase(j: Joint): CFrame?
	if j:IsA("Motor6D") then
		return j.C0
	end
	local a0 = (j :: any).Attachment0
	return (a0 and a0:IsA("Attachment")) and a0.CFrame or nil
end
-- base 관절 자리에서 부모 기준으로 돌린다 (R15 은 base 가 안 돌아가 있어 base * cf 와 같고, R6 처럼 돌아간 관절도 맞게)
local function jcf(base: CFrame, cf: CFrame): CFrame
	return CFrame.new(base.Position) * cf * base.Rotation
end
local function jset(j: Joint?, cf: CFrame)
	if not j then
		return
	end
	if j:IsA("Motor6D") then
		j.C0 = cf
	else
		local a0 = (j :: any).Attachment0
		if a0 and a0:IsA("Attachment") then
			a0.CFrame = cf
		end
	end
end
type Rig = {
	char: Model, rs: Joint?, lsm: Joint?, waist: Joint?, rh: Joint?, lh: Joint?, rkn: Joint?, lkn: Joint?, root: Joint?,
	rel: Joint?, lel: Joint?, rank: Joint?, lank: Joint?, neck: Joint?, lookY: number, lookP: number, tid: number?,
	ph: number, vl: Vector2, mv: number, air: number, lastLat: number, sqT: number,
	base: { [Joint]: CFrame }, start: number, anim: string, dur: number, from: Pose, cur: Pose, active: boolean,
	inMatch: boolean, isAI: boolean, stance: number, stride: number,
	prepN: number, whoosh: number, trail: Trail?, trailOn: boolean,
	leanF: number, leanS: number, land: number, hp: number,
	sp: { [string]: { number } }, dt: number, hs: number, -- 관절 용수철 (값 · 속도) · 이번 프레임 시간 · 멈칫한 동작
	split: number?, splitN: number?, -- 스플릿 스텝 (1 → 0) · 마지막으로 반응한 공
	spinT0: number?, spinDur: number?, noLook: number?, -- 360 턴 (시작 · 걸리는 시간) · 노룩 (고개 돌리는 끝 시각)
}
local rigs: { [Model]: Rig } = {}
local warnedRig: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- 라켓 쥐는 자리 · 방향 (서버의 RACKET_GRIP 과 같아야 한다)
-- 악수 그립: 라켓은 팔뚝을 따라 뻗고 엄지 쪽으로 25° 들린다. 라켓 +Z (앞면 러버 = 포핸드) 가 손바닥 쪽
local GRIP = CFrame.new(0, -0.2, -0.05) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, math.sin(math.rad(25)), -math.cos(math.rad(25))), Vector3.new(0, -math.cos(math.rad(25)), -math.sin(math.rad(25))))
-- 왼손으로 쥘 때 (핸드 스위치): 오른손 쥐기를 좌우로 뒤집은 것
local GRIP_L = (function()
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = GRIP:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end)()

local function rigOf(char: Model): Rig?
	local r = rigs[char]
	if r and r.char.Parent then
		return r
	end
	local function motor(partName: string, name: string): Joint?
		local prt = char:FindFirstChild(partName)
		if not prt then
			return nil
		end
		for _, c in ipairs(prt:GetChildren()) do
			if c.Name == name and (c:IsA("Motor6D") or c.ClassName == "AnimationConstraint") then
				return c
			end
		end
		return nil
	end
	local rs = motor("RightUpperArm", "RightShoulder")
	if not rs then
		-- R6 몸: 팔 · 목만 움직인다 (무릎이 없어 다리 · 허리는 그대로)
		local r6 = motor("Torso", "Right Shoulder")
		if not r6 then
			if not warnedRig[char] then
				warnedRig[char] = true
				warn("[탁구] 몸 관절을 못 찾아 동작을 못 그려요:", char.Name)
			end
			return nil
		end
		local nr6: Rig = {
			char = char, rs = r6, lsm = motor("Torso", "Left Shoulder"), waist = nil, rh = nil, lh = nil, rkn = nil, lkn = nil, root = nil,
			rel = nil, lel = nil, rank = nil, lank = nil, ph = 0, vl = Vector2.zero, mv = 0, air = 0, lastLat = 0, sqT = 0,
			neck = motor("Torso", "Neck"), lookY = 0, lookP = 0, tid = nil,
			base = {}, start = 0, anim = "", dur = 0.4, from = REST, cur = REST, active = false,
			inMatch = false, isAI = Players:GetPlayerFromCharacter(char) == nil, stance = 0, stride = 0,
			prepN = -1, whoosh = 0, trail = nil, trailOn = false, leanF = 0, leanS = 0, land = 0, hp = 0, sp = {}, dt = 0, hs = 0,
		}
		for _, m in ipairs({ nr6.rs, nr6.lsm, nr6.neck }) do
			if m then
				local b0 = jointBase(m)
				if b0 then
					nr6.base[m] = b0
				end
			end
		end
		rigs[char] = nr6
		return nr6
	end
	local nr: Rig = {
		char = char, rs = rs, lsm = motor("LeftUpperArm", "LeftShoulder"), waist = motor("UpperTorso", "Waist"),
		rh = motor("RightUpperLeg", "RightHip"), lh = motor("LeftUpperLeg", "LeftHip"),
		rkn = motor("RightLowerLeg", "RightKnee"), lkn = motor("LeftLowerLeg", "LeftKnee"), root = motor("LowerTorso", "Root"),
		rel = motor("RightLowerArm", "RightElbow"), lel = motor("LeftLowerArm", "LeftElbow"), rank = motor("RightFoot", "RightAnkle"), lank = motor("LeftFoot", "LeftAnkle"),
		ph = 0, vl = Vector2.zero, mv = 0, air = 0, lastLat = 0, sqT = 0,
		neck = motor("Head", "Neck"), lookY = 0, lookP = 0, tid = nil,
		base = {}, start = 0, anim = "", dur = 0.4, from = REST, cur = REST, active = false,
		inMatch = false, isAI = Players:GetPlayerFromCharacter(char) == nil, stance = 0, stride = 0,
		prepN = -1, whoosh = 0, trail = nil, trailOn = false, leanF = 0, leanS = 0, land = 0, hp = 0, sp = {}, dt = 0, hs = 0,
	}
	for _, m in ipairs({ nr.rs, nr.lsm, nr.waist, nr.rh, nr.lh, nr.rkn, nr.lkn, nr.root, nr.rel, nr.lel, nr.rank, nr.lank, nr.neck }) do
		if m then
			local b0 = jointBase(m)
			if b0 then
				nr.base[m] = b0
			end
		end
	end
	rigs[char] = nr
	return nr
end

-- 다리 · 발놀림 (스텝)
--   준비 자세: 발을 넓게 벌리고 무릎을 굽혀 앞꿈치로 가볍게 통통 튄다
--   옆으로 움직이면 발을 엇갈리지 않고 벌렸다 모았다 하는 사이드 스텝 (한 걸음마다 살짝 뜬다)
--   앞뒤로는 짧은 잔발, 대시 (도약) 중엔 두 무릎을 접는다
--   치는 동작의 왼발 내딛기 (step) · 오른발 넣기 (rstep) · 뜀 (hop) · 발 벌리기 (wide) 를 위에 더한다
local STANCE_HIP, STANCE_KNEE, STANCE_DROP, STANCE_WIDE = 24, -42, 0.2, 22
local STEP_LEN = 3 -- 한 걸음 거리 (스터드). 짧으면 발이 파닥거린다
-- 용수철: 관절이 목표 각도를 살짝 지나쳤다 돌아온다 (휘두른 뒤 출렁 · 왼팔 · 허리가 한 박자 늦게 따라온다)
--   k = 세기 (클수록 빨리 따라감) · z = 덜 출렁임 (1 이면 안 지나침)
local function spring(r: Rig, key: string, target: number, k: number, z: number): number
	local s = r.sp[key]
	if not s then
		s = { target, 0 }
		r.sp[key] = s
	end
	local dt = r.dt
	if dt <= 0 then
		return s[1]
	end
	local n = math.ceil(dt / (1 / 240))
	local h = dt / n
	local c = 2 * z * math.sqrt(k)
	for _ = 1, n do
		s[2] += (k * (target - s[1]) - c * s[2]) * h
		s[1] += s[2] * h
	end
	return s[1]
end

local function applyLegs(r: Rig, lat: number, fwd: number, nowC: number)
	local rad = math.rad
	local k = r.stance
	local function set(m: Joint?, cf: CFrame)
		if m and r.base[m] then
			jset(m, jcf(r.base[m], cf))
		end
	end
	local p = r.cur
	-- 골반 돌기 · 내딛기 · 뜀은 용수철로 (기술이 바뀔 때 다리가 툭 튀지 않게)
	local pHip = spring(r, "hip", p.hip, 320, 0.7)
	-- 360 턴: 휘두르기 전반에 제자리 한 바퀴 (끝나면 360 = 0 이라 되감지 않는다)
	if r.spinT0 then
		local f = (nowC - r.spinT0) / (r.spinDur or 0.4)
		if f >= 1 then
			r.spinT0 = nil
		else
			pHip -= 360 * (f * f * (3 - 2 * f))
		end
	end
	local pHop = spring(r, "hop", p.hop, 260, 0.62)
	local st, rst = spring(r, "step", p.step, 300, 0.7) * k, spring(r, "rstep", p.rstep, 300, 0.7) * k
	-- 기술로 뛰어오르면 (점프 스매시) 공중에서처럼 무릎을 접는다
	local mv, air = r.mv * k, math.max(r.air, math.clamp(pHop / 0.6, 0, 1)) * k
	local spd = math.max(0.001, math.sqrt(lat * lat + fwd * fwd))
	local ls, fs = math.abs(lat) / spd, math.abs(fwd) / spd
	-- 기본: 굽힌 무릎 · 어깨보다 조금 더 벌린 발
	local rF, lF = STANCE_HIP * k, STANCE_HIP * k
	local rK, lK = STANCE_KNEE * k, STANCE_KNEE * k
	local rA, lA = (STANCE_WIDE + p.wide * 12) * k, (STANCE_WIDE + p.wide * 12) * k
	-- 발걸음: 움직인 거리만큼 박자가 간다 (r.ph, 반 바퀴 = 한 걸음). 가만히 있으면 발은 바닥에 그대로
	--   sw > 0 이면 오른발이, sw < 0 이면 왼발이 떠서 옮겨진다
	local sw = math.sin(r.ph)
	local up = math.abs(sw)
	local lead = lat >= 0 and 1 or -1 -- 1 = 오른쪽으로
	-- 옆으로 (셔플): 가는 쪽 발이 먼저 벌어져 나가고, 뒷발이 따라 붙는다. 발을 들 땐 무릎을 살짝 접는다
	local side = mv * ls * (1 - air)
	local leadOut = math.max(0, sw * lead) -- 가는 쪽 발이 나가는 중
	local trailIn = math.max(0, -sw * lead) -- 뒷발이 따라오는 중
	if lead > 0 then
		rA += side * leadOut * 13
		lA -= side * trailIn * 7
		rK -= side * leadOut * 16
		lK -= side * trailIn * 14
	else
		lA += side * leadOut * 13
		rA -= side * trailIn * 7
		lK -= side * leadOut * 16
		rK -= side * trailIn * 14
	end
	-- 앞뒤: 걷듯이 번갈아 (뜬 발은 무릎을 접어 앞으로)
	local fw = mv * fs * (1 - air) * (fwd >= 0 and 1 or -1)
	rF += fw * sw * 20
	lF -= fw * sw * 20
	rK -= mv * fs * math.max(0, sw) * 22
	lK -= mv * fs * math.max(0, -sw) * 22
	-- 스플릿 스텝: 상대가 치는 순간 살짝 떴다 내려앉으며 무릎을 굽힌다 (r.split: 1 → 0)
	local spl = r.split or 0
	local splUp = math.sin(math.clamp(1 - spl, 0, 1) * math.pi) * (spl > 0 and 1 or 0)
	rK += splUp * 12 * k
	lK += splUp * 12 * k
	rA += splUp * 4 * k
	lA += splUp * 4 * k
	-- 치는 동작: 왼발 내딛기 / 오른발 넣기
	lF += st * 40
	lK -= math.max(0, st) * 22
	rF -= st * 18
	rK += math.max(0, st) * 14
	rF += rst * 40
	rK -= math.max(0, rst) * 22
	lF -= rst * 15
	lK += math.max(0, rst) * 10
	-- 몸을 낮추면 (hop < 0) 무릎을 더 굽혀 발이 바닥에 남게
	local crouch = math.max(0, -pHop * k)
	rF += crouch * 60
	lF += crouch * 60
	rK -= crouch * 110
	lK -= crouch * 110
	-- 도약 중: 무릎을 접고 가는 쪽 다리를 뻗는다
	rF += air * 30
	lF += air * 30
	rK -= air * 50
	lK -= air * 50
	-- 도약: 가는 쪽 다리를 크게 뻗고 (스플릿) 뒷다리는 접는다
	if lead > 0 then
		rA += air * 30
		rK += air * 30
		lK -= air * 25
	else
		lA += air * 30
		lK += air * 30
		rK -= air * 25
	end
	-- 착지: 무릎으로 받아 낮게 눌렀다가 튀어 오른다
	local land = r.land * k
	rF += land * 35
	lF += land * 35
	rK -= land * 65
	lK -= land * 65
	set(r.rh, CFrame.Angles(rad(rF), 0, rad(rA)))
	set(r.lh, CFrame.Angles(rad(lF), 0, rad(-lA)))
	set(r.rkn, CFrame.Angles(rad(rK), 0, 0))
	set(r.lkn, CFrame.Angles(rad(lK), 0, 0))
	-- 발바닥은 바닥에 평평하게
	local toe = splUp * 10 * k
	set(r.rank, CFrame.Angles(rad(-(rF + rK) * 0.85 * (1 - air) - toe), 0, rad(-rA)))
	set(r.lank, CFrame.Angles(rad(-(lF + lK) * 0.85 * (1 - air) - toe), 0, rad(lA)))
	-- 몸 높이: 낮게 + 앞꿈치로 통통 (멈춰 있을 때) + 스텝마다 살짝 뜀 + 기술의 뜀 · 낮춤
	-- 걸음마다 아주 살짝 내려앉고, 가만히 있을 땐 숨 쉬듯 천천히
	local breathe = (1 - mv) * k * 0.025 * math.sin(nowC * 2.1)
	local y = -STANCE_DROP * k - math.max(0, st) * 0.16 - math.max(0, rst) * 0.14 - up * mv * 0.07 * k + splUp * 0.16 * k + breathe + pHop * k - land * 0.3
	-- 가는 쪽으로 몸을 기울인다 (빠를수록 · 떠 있을 때 더). 멈춰 있을 땐 좌우로 체중을 살짝 옮긴다
	local sway = (1 - r.mv) * k * 1.2 * math.sin(nowC * 0.9) -- 천천히 체중 옮기기
	set(r.root, CFrame.new(0, y, 0) * CFrame.Angles(0, rad(pHip * k), 0) * CFrame.Angles(rad(-r.leanF * k), 0, rad(-(r.leanS + sway) * k)))
end

local function applyPose(r: Rig, pose: Pose)
	local rad = math.rad
	-- 걸을 때만 팔이 걸음에 맞춰 살짝 흔들린다 (휘두르는 중엔 라켓 팔은 그대로). 떠 있으면 왼팔을 벌려 균형
	local pump = r.inMatch and r.mv * r.stance * 0.6 or 0
	local swingOn = r.active and not HOLD[r.anim]
	local sn = math.sin(r.ph)
	local airA = r.air * r.stance
	-- 숨쉬기: 가만히 준비하고 있을 때 가슴 · 어깨가 천천히 오르내린다
	local breath = r.inMatch and not swingOn and math.sin(os.clock() * 2.3) * (1 - r.mv) * r.stance or 0
	local rsX = pose.sh[1] + (swingOn and 0 or pump * 8 * sn)
	local lsX = pose.ls[1] + pump * 10 * sn - airA * 30 + breath * 2
	local lsZ = pose.ls[3] - airA * 45
	-- 몸통이 먼저 돌고 → 팔이 따라오고 → 손목이 마지막에 채찍처럼 (용수철 세기를 다르게)
	local wX = spring(r, "wx", pose.waist[1] + breath * 1.5, 260, 0.62)
	local wY = spring(r, "wy", pose.waist[2], 300, 0.5)
	local rX = spring(r, "rx", rsX, 700, 0.6)
	local rZ = spring(r, "rz", pose.sh[3], 700, 0.6)
	local lX = spring(r, "lx", lsX, 160, 0.42)
	local lZ = spring(r, "lz", lsZ, 160, 0.42)
	local elR = spring(r, "el", pose.el * r.stance, 650, 0.55)
	local rY = spring(r, "ry", pose.sh[2], 600, 0.6)
	local lY = spring(r, "ly", pose.ls[2], 300, 0.55)
	local wZ = spring(r, "wz", pose.waist[3], 260, 0.62)
	if r.rs and r.base[r.rs] then
		jset(r.rs, jcf(r.base[r.rs], CFrame.Angles(rad(rX), rad(rY), rad(rZ))))
	end
	if r.lsm and r.base[r.lsm] then
		jset(r.lsm, jcf(r.base[r.lsm], CFrame.Angles(rad(lX), rad(lY), rad(lZ))))
	end
	if r.waist and r.base[r.waist] then
		jset(r.waist, jcf(r.base[r.waist], CFrame.Angles(-rad(wX), rad(wY), rad(wZ))))
	end
	-- 팔꿈치: 오른팔은 기술마다, 왼팔은 균형 잡게 굽혀 둔다
	if r.rel and r.base[r.rel] then
		jset(r.rel, jcf(r.base[r.rel], CFrame.Angles(rad(elR), 0, 0)))
	end
	if r.lel and r.base[r.lel] then
		local elL = spring(r, "lel", (pose.lel or 65) * r.stance, 400, 0.55)
		jset(r.lel, jcf(r.base[r.lel], CFrame.Angles(rad(elL), 0, 0)))
	end
	local rk = r.char:FindFirstChild("Racket")
	local handle = rk and rk:FindFirstChild("Handle")
	local weld = handle and handle:FindFirstChild("RacketWeld")
	if weld and weld:IsA("Weld") then
		local roll = spring(r, "roll", pose.roll, 520, 0.38)
		local pitch = spring(r, "pitch", pose.pitch, 520, 0.38)
		local left = weld.Part0 ~= nil and weld.Part0.Name == "LeftHand"
		weld.C0 = (left and GRIP_L or GRIP) * CFrame.Angles(0, rad(left and -roll or roll), 0) * CFrame.Angles(rad(pitch), 0, 0)
	end
	r.dt = 0 -- 한 프레임에 두 번 불려도 용수철은 한 번만 움직인다
	r.cur = pose
end

local function playAnim(char: Model, kind: string, dur: number?)
	local a = ANIMS[kind]
	local r = rigOf(char)
	if not a or not r then
		return
	end
	r.from = r.cur
	r.start = os.clock()
	r.anim = kind
	r.dur = dur or a.dur
	r.active = true
	if kind == "turn360" then
		r.spinT0, r.spinDur = os.clock(), r.dur * 0.55
	elseif kind == "nolook" then
		r.noLook = os.clock() + r.dur + 0.15
	end
	if kind == "switch" then
		-- 핸드 스위치: 라켓을 잠깐 왼손으로
		local rk = char:FindFirstChild("Racket")
		local hd = rk and rk:FindFirstChild("Handle")
		local wd = hd and hd:FindFirstChild("RacketWeld")
		local lh, rh = char:FindFirstChild("LeftHand"), char:FindFirstChild("RightHand")
		if wd and wd:IsA("Weld") and lh and lh:IsA("BasePart") and rh and rh:IsA("BasePart") then
			wd.Part0 = lh
			task.delay(r.dur + 0.08, function()
				if wd.Parent and rh.Parent then
					wd.Part0 = rh
				end
			end)
		end
	end
end

-- 경기 중인 몸들 표시 (매 프레임 아래에서)
local function markMatchRigs()
	for _, r in pairs(rigs) do
		r.inMatch = false
	end
	for _, t in pairs(tstate) do
		if t.phase ~= "idle" then
			-- 빈 자리 (nil) 가 끼면 ipairs 가 거기서 멈춘다 → 하나씩 넣는다
			local list: { Model } = {}
			for _, a in ipairs({ "aiA", "aiB" }) do
				local m = (t :: any)[a]
				if typeof(m) == "Instance" and m:IsA("Model") then
					table.insert(list, m)
				end
			end
			for _, uid in ipairs({ t.userA or 0, t.userB or 0 }) do
				if uid and uid ~= 0 then
					local pl = Players:GetPlayerByUserId(uid)
					if pl and pl.Character then
						table.insert(list, pl.Character)
					end
				end
			end
			for _, m in ipairs(list) do
				if m and m.Parent then
					local r = rigOf(m)
					if r then
						r.inMatch = true
						r.tid = t.id
					end
				end
			end
		end
	end
end


-- 운동화 삐익 (체육관 바닥). 올린 소리가 없으면 발소리를 높여 대신
local function squeak(r: Rig, pitch: number)
	local nowC = os.clock()
	if nowC - r.sqT < 0.28 then
		return
	end
	r.sqT = nowC
	local foot = r.char:FindFirstChild("RightFoot") or r.char:FindFirstChild("HumanoidRootPart")
	if not foot then
		return
	end
	local id = RacketModel.img("squeak")
	local snd = Instance.new("Sound")
	snd.SoundId = id or "rbxasset://sounds/action_footsteps_plastic.mp3"
	snd.PlaybackSpeed = (id and 1 or 2.4) * pitch * (0.9 + math.random() * 0.22)
	snd.Volume = id and 0.4 or 0.35
	snd.RollOffMaxDistance = 90
	snd.Parent = foot
	snd:Play()
	Debris:AddItem(snd, 2)
end

-- 경기 중엔 로블록스 기본 걷기 · 서 있기 동작을 끄고 (관절 Transform 을 0 으로) 위의 몸 동작 · 발놀림만 보인다
RunService.Stepped:Connect(function()
	for _, r in pairs(rigs) do
		if r.stance > 0.02 and r.char.Parent then
			for m in pairs(r.base) do
				(m :: any).Transform = CFrame.identity
			end
		end
	end
end)

-- 라켓 꼬리: 휘두를 때만 진하고 길게
local function setSwingTrail(r: Rig, on: boolean)
	if r.trailOn == on then
		return
	end
	r.trailOn = on
	if not r.trail or not r.trail.Parent then
		local rk = r.char:FindFirstChild("Racket")
		local tr = rk and rk:FindFirstChildWhichIsA("Trail", true)
		r.trail = tr
		if tr then
			tr:SetAttribute("BaseT", tr.Transparency.Keypoints[1].Value)
		end
	end
	local tr = r.trail
	if tr then
		local base = tr:GetAttribute("BaseT") or 0.7
		tr.Transparency = NumberSequence.new(on and 0.05 or base, 1)
		tr.Lifetime = on and 0.24 or 0.14
		tr.WidthScale = NumberSequence.new(1, on and 0.3 or 1)
	end
end

-- 공이 다가오면 받을 사람 (나 · 상대 · 컴퓨터) 이 미리 라켓을 뒤로 뺀다
local function charOfUser(uid: number?): Model?
	if not uid or uid == 0 then
		return nil
	end
	local pl = Players:GetPlayerByUserId(uid)
	return pl and pl.Character or nil
end
local function updatePreps()
	for id, t in pairs(tstate) do
		local b = balls[id]
		if t.phase ~= "idle" and b and b.sim and b.kind ~= "toss" and b.hideAt == 0 then
			local sim = b.sim :: Ball.State
			local toSide = sim.v.Z > 0 and "B" or "A"
			local ch = toSide == "A" and (t.aiA or charOfUser(t.userA)) or (t.aiB or charOfUser(t.userB))
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local r = ch and rigOf(ch)
			if r and root and root:IsA("BasePart") and r.prepN ~= b.launchN and not (r.active and not HOLD[r.anim]) then
				local rl = Config.toLocal(TABLE_POS[id], root.Position)
				local dd = Vector3.new(sim.p.X - rl.X, 0, sim.p.Z - rl.Z).Magnitude
				if dd < 5.5 and sim.p.Z * sideSign(toSide) > -1 then
					r.prepN = b.launchN
					local rel = (sim.p.X - rl.X) * -sideSign(toSide)
					playAnim(ch :: Model, rel > 0.4 and "prepB" or "prepF")
				end
			end
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	local nowC = os.clock()
	markMatchRigs()
	updatePreps()
	for char, r in pairs(rigs) do
		if not char.Parent then
			rigs[char] = nil
			continue
		end
		-- 준비 자세로 들어가고 나오기
		r.stance += ((r.inMatch and 1 or 0) - r.stance) * math.clamp(dt * 6, 0, 1)
		r.dt = math.min(dt, 0.05)
		-- 발놀림: 몸 기준 옆 (lat) · 앞 (fwd) 빠르기로 스텝 박자를 센다
		local rootPart = char:FindFirstChild("HumanoidRootPart")
		local lat, fwd = 0, 0
		if rootPart and rootPart:IsA("BasePart") then
			local vel = rootPart.AssemblyLinearVelocity
			local lv = rootPart.CFrame:VectorToObjectSpace(vel)
			r.vl += (Vector2.new(lv.X, -lv.Z) - r.vl) * math.clamp(dt * 14, 0, 1)
			lat, fwd = r.vl.X, r.vl.Y
			local hum = char:FindFirstChildOfClass("Humanoid")
			local inAir = (hum ~= nil and hum.FloorMaterial == Enum.Material.Air and math.abs(vel.Y) > 2) or math.abs(vel.Y) > 9
			local wasAir = r.air > 0.5
			r.air += ((inAir and 1 or 0) - r.air) * math.clamp(dt * 16, 0, 1)
			local spd = r.vl.Magnitude
			r.mv += (math.clamp((spd - 0.6) / 3, 0, 1) - r.mv) * math.clamp(dt * 10, 0, 1)
			r.ph += dt * math.min(spd / STEP_LEN, 4.2) * math.pi -- 한 걸음 = 반 바퀴, 1초에 4걸음 남짓까지
			r.hp += dt * (12.5 + 6 * r.mv) -- 통통 박자: 가만히 약 2번/초, 움직이면 약 3번/초
			-- 기울기: 빠르기에 비례 (옆 최대 16도, 앞뒤 10도). 떠 있으면 더 (대시)
			local airB = 1 + r.air * 0.5
			local tS = math.clamp(lat * 0.6, -7, 7) * airB
			local tF = math.clamp(fwd * 0.45, -5, 5) * airB
			local fL = math.clamp(dt * 10, 0, 1)
			r.leanS += (tS - r.leanS) * fL
			r.leanF += (tF - r.leanF) * fL
			-- 착지 눌림: 내려설 때 1 로 튀었다가 빠르게 풀린다
			if wasAir and r.air < 0.5 then
				r.land = 1
				if rootPart and rootPart:IsA("BasePart") then
					FX.puff(rootPart.Position - Vector3.new(0, 2.8, 0), 4, 1.1) -- 착지 먼지
				end
			end
			r.land = math.max(0, r.land - dt * 5)
			-- 상대가 쳐서 공이 나한테 오기 시작하면 스플릿 스텝 한 번
			local bt = r.inMatch and r.tid and balls[r.tid]
			if bt and bt.sim and bt.kind ~= "toss" and bt.launchN ~= r.splitN and TABLE_POS[r.tid] then
				local rl = Config.toLocal(TABLE_POS[r.tid], rootPart.Position)
				if bt.sim.v.Z * rl.Z > 0 then
					r.splitN = bt.launchN
					r.split = 1
				end
			end
			r.split = math.max(0, (r.split or 0) - dt / 0.32)
			if r.inMatch then
				-- 삐익: 옆으로 가다 멈추거나 방향을 바꿀 때 · 도약하고 내려설 때
				if math.abs(lat) > 3 then
					if r.lastLat ~= 0 and lat * r.lastLat < 0 then
						squeak(r, 1.05)
					end
					r.lastLat = lat
				elseif math.abs(lat) < 0.8 and math.abs(r.lastLat) > 5 then
					squeak(r, 0.95)
					r.lastLat = 0
				end
				if wasAir and r.air < 0.5 then
					squeak(r, 0.9)
				end
			end
		end
		applyLegs(r, lat, fwd, nowC)
		-- 얼굴이 공을 따라간다 (공이 없으면 앞을 본다)
		if r.neck and r.base[r.neck] then
			local gy, gp = 0, 0
			local b = r.inMatch and r.tid and balls[r.tid]
			local head = char:FindFirstChild("Head")
			local ut = char:FindFirstChild("UpperTorso")
			if b and b.part and b.part.Transparency < 1 and head and head:IsA("BasePart") and ut and ut:IsA("BasePart") then
				local d = ut.CFrame:VectorToObjectSpace(b.part.Position - head.Position)
				local hz = math.sqrt(d.X * d.X + d.Z * d.Z)
				if hz > 0.05 then
					gy = math.clamp(math.atan2(-d.X, -d.Z), math.rad(-75), math.rad(75))
					gp = math.clamp(math.atan2(d.Y, hz), math.rad(-55), math.rad(40))
				end
			end
			if r.noLook and os.clock() < r.noLook then
				gy, gp = math.rad(70), math.rad(8) -- 노룩: 고개를 딴 데로
			end
			local f = math.clamp(dt * 14, 0, 1)
			r.lookY += (gy - r.lookY) * f
			r.lookP += (gp - r.lookP) * f
			jset(r.neck, jcf(r.base[r.neck], CFrame.fromEulerAnglesYXZ(r.lookP * r.stance, r.lookY * r.stance, 0)))
		end
		local restPose = r.inMatch and REST or Po({ 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, 0, 0)
		if r.active then
			local a = (nowC - r.start) / r.dur
			local keys = ANIMS[r.anim].keys
			if a >= 1 then
				applyPose(r, keys[#keys].pose)
				-- 토스 · 미리 빼기는 치는 동작이 올 때까지 그대로 (미리 빼기는 1.4초까지만)
				r.active = HOLD[r.anim] == true and not (r.anim ~= "toss" and nowC - r.start > 1.4)
				if not r.active then
					applyPose(r, restPose)
				end
			else
				-- 휘두르는 동안: 라켓 꼬리를 진하게 + 휙 소리 (치는 구간에 들어설 때 한 번)
				if not HOLD[r.anim] then
					local strikeT, hitT = 0, 1
					for _, k in ipairs(keys) do
						if k.ease == "strike" then
							hitT = k.t
							break
						end
						strikeT = k.t
					end
					-- 맞는 순간 (휘두르기 끝) 아주 잠깐 멈칫 (타격감). 시작 시각을 미뤄 그 자세에 머문다
					if a >= hitT and r.hs ~= r.start and r.whoosh == r.start then
						r.start += HITSTOP[r.anim] or 0
						r.whoosh = r.start
						r.hs = r.start
					end
					setSwingTrail(r, a > strikeT * 0.8 and a < 0.75)
					if a >= strikeT and r.whoosh ~= r.start then
						r.whoosh = r.start
						local rk = r.char:FindFirstChild("Racket")
						local h = rk and rk:FindFirstChild("Handle")
						if h then
							playAt(h, "swing")
						end
						if SQUEAK_SHOT[r.anim] then
							squeak(r, 1)
						end
					end
				end
				local prevT, prevPose = 0, r.from
				for _, k in ipairs(keys) do
					if k.t <= 0 then
						continue -- 첫 키 (t = 0) 대신 지금 자세에서 이어 간다 (갑자기 튀지 않게)
					end
					if a <= k.t then
						applyPose(r, lerpPose(prevPose, k.pose, ease(k.ease, (a - prevT) / (k.t - prevT))))
						break
					end
					prevT, prevPose = k.t, k.pose
				end
			end
		else
			setSwingTrail(r, false)
			applyPose(r, lerpPose(r.cur, restPose, math.clamp(dt * 8, 0, 1)))
			if not r.inMatch and r.stance < 0.02 then
				-- 경기 밖: 원래 관절로 돌려놓고 놓아준다
				for m, cf in pairs(r.base) do
					jset(m, cf)
				end
				local rk = char:FindFirstChild("Racket")
				local hd = rk and rk:FindFirstChild("Handle")
				local wd = hd and hd:FindFirstChild("RacketWeld")
				if wd and wd:IsA("Weld") then
					wd.C0 = GRIP
				end
				rigs[char] = nil
			end
		end
	end
end)

SwingEv.OnClientEvent:Connect(function(char: Model, kind: string, dur: number?)
	if not char then
		return
	end
	-- 내 랠리 동작은 누르는 순간 이미 그렸다 (서브 토스 · 서브 치기는 서버 박자에 맞춘다)
	if char == player.Character and kind ~= "toss" and kind ~= "servehit" and kind ~= "servebasic" then
		return
	end
	playAnim(char, kind, kind == "toss" and dur or nil)
end)

------------------------------------------------------------------------
-- 경기 상태 받기
------------------------------------------------------------------------
local function myRoot(): BasePart?
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return (r and r:IsA("BasePart")) and r or nil
end

MatchEv.OnClientEvent:Connect(function(d)
	tstate[d.id] = d
	task.defer(function()
		local was = SL.playing
		SL.playing = myId ~= nil
		if SL.playing and not was then
			SL.sig = 0
		end
		if was ~= SL.playing and panel.Visible and panelMode == "skills" then
			renderPanel()
		end
	end)
	task.defer(tensionOnMatch, d) -- 내 자리 (myId) 가 정해진 뒤에
	local uid = player.UserId
	if d.userA == uid then
		myId, mySide = d.id, "A"
	elseif d.userB == uid then
		myId, mySide = d.id, "B"
	elseif myId == d.id then
		myId, mySide = nil, nil
	end
	if d.phase ~= "idle" then
		ballOf(d.id) -- 첫 서브 때도 손에 공이 보이게
	end
	local b = balls[d.id]
	if b and (d.phase == "dead" or d.phase == "over" or d.phase == "idle") then
		b.hideAt = os.clock() + (d.phase == "idle" and 0 or 1.4)
	end
	if d.phase ~= "toB" and d.phase ~= "hittable" then
		landMark.Transparency = 1
		footMark.Transparency = 1
	end
	if d.id == myId then
		if d.msg then
			msgLbl.Text = d.msg
			msgLbl.TextColor3 = d.pointTo and (d.pointTo == mySide and Color3.fromRGB(130, 255, 150) or Color3.fromRGB(255, 120, 120)) or GOLD
			local seq = toastSeq + 1000
			msgLbl:SetAttribute("Seq", seq)
			task.delay(2, function()
				if msgLbl:GetAttribute("Seq") == seq then
					msgLbl.Text = ""
				end
			end)
		end
		if d.phase == "ready" then
			spinLbl.Text = ""
		end
		if d.intro and d.story and Config.Story[d.story] then
			local ch = Config.Story[d.story]
			playDialogue(ch.intro, d.story, ch.title, function()
				Request:FireServer("skip")
				if not howtoShown then
					howtoShown = true
					howto.Visible = true
				end
			end)
		elseif d.outro and d.story and Config.Story[d.story] then
			local ch = Config.Story[d.story]
			local ln = d.outro == "win" and ch.win or ch.lose
			task.delay(1.2, function()
				playDialogue({ ln }, d.story :: number, d.outro == "win" and "🏆 승리!" or "패배…", nil)
			end)
		end
		if d.phase ~= "idle" and d.phase ~= "intro" and not howtoShown and not d.drill and not d.story then
			howtoShown = true
			howto.Visible = true
		end
	end
end)

------------------------------------------------------------------------
-- 아바타로 치기: 공 쪽으로 걸어가면 팔 닿을 때 저절로 친다
--   보낼 곳 = 치는 순간 누르고 있는 방향 (앞 W 깊게 · 뒤 S 짧게 · 옆 A/D 그쪽 구석 · 안 누르면 가운데)
------------------------------------------------------------------------
local aimMark = new("Part", { Name = "AimMark", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 1.6, 1.6), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
	Color = Color3.fromRGB(90, 220, 255), Material = Enum.Material.Neon, Transparency = 1, Parent = workspace })

-- 움직이는 방향 → (옆 -1..1, 앞뒤 -1..1). 오른쪽 · 앞 (상대 쪽) 이 +
-- 손으로 누른 방향 (자동 이동은 빼고): 로블록스 기본 조작 모듈에서 읽는다
local controls: any = nil
task.spawn(function()
	local ok, pm = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	if ok and pm then
		controls = pm:GetControls()
	end
end)
local function rawMove(): Vector3
	if controls then
		local ok, v = pcall(function()
			return controls:GetMoveVector()
		end)
		if ok and typeof(v) == "Vector3" then
			return v
		end
	end
	return Vector3.zero
end
-- (옆 -1..1, 앞뒤 -1..1). 오른쪽 · 앞 (상대 쪽) 이 +. 카메라가 늘 상대 쪽을 보니 누른 그대로
local function moveIntent(): (number, number)
	local mv = rawMove()
	return mv.X, -mv.Z
end

-- 상대 쪽 탁구대 위의 노릴 곳 (세계 좌표)
local function aimPoint(): Vector3?
	if not myId or not mySide then
		return nil
	end
	local o = TABLE_POS[myId]
	local sg = sideSign(mySide)
	-- 마우스: 가리키는 곳 그대로 (상대 쪽 탁구대 안으로만)
	if UserInputService.MouseEnabled and not touch then
		local cam = workspace.CurrentCamera
		local m = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		local planeY = W(o, Vector3.new(0, P.TOP, 0)).Y
		if ray.Direction.Y < -0.01 then
			local hitW = ray.Origin + ray.Direction * ((planeY - ray.Origin.Y) / ray.Direction.Y)
			local l = Config.toLocal(o, hitW)
			local x = math.clamp(l.X, -P.W / 2 + 0.35, P.W / 2 - 0.35)
			local z = math.clamp(l.Z * -sg, 0.8, P.L / 2 - 0.3)
			return W(o, Vector3.new(x, P.TOP, -sg * z))
		end
	end
	local rx, fz = moveIntent()
	local lat = math.abs(rx) > 0.35 and (rx > 0 and 1 or -1) or 0
	local depth = fz > 0.35 and 0.42 or (fz < -0.35 and 0.15 or 0.29)
	-- 내 오른쪽 = 세계 X 로 sg 쪽
	return W(o, Vector3.new(lat * sg * P.W * 0.32, P.TOP, -sg * P.L * depth))
end

local lastAct = 0
local function swingAt(kindShot: string, quality: string?, power: number?)
	if not myId or not mySide then
		return
	end
	local aim = aimPoint()
	if not aim then
		return
	end
	local c = player.Character
	local kind = kindShot
	local b = balls[myId]
	local root = myRoot()
	local o = TABLE_POS[myId]
	if c then
		-- 기술의 동작. 스페셜 · 연습대에선 공이 몸 왼쪽이면 백핸드 동작
		local def = Config.shotDef(kind)
		local anim = def and def.anim or kind
		local free = def ~= nil and (def.cat == "sp" or (tstate[myId] ~= nil and tstate[myId].drill ~= nil))
		if def and def.banim and free and b and b.sim and root then
			local rel = (b.sim.p.X - Config.toLocal(o, root.Position).X) * -sideSign(mySide)
			if rel > 0.4 then
				anim = def.banim
			end
		end
		playAnim(c, anim)
		if kind == "smash" then
			camFx.shake = math.max(camFx.shake, 0.35)
			FX.flash(0.16)
		elseif quality == "perfect" then
			FX.flash(0.09)
		end
		-- 칠 때 화면이 살짝 당겨졌다 돌아온다 (타격감)
		local cam = workspace.CurrentCamera
		local kick = (kind == "smash" or (power or 0) >= 0.85) and 7 or (quality == "perfect" and 5 or 3)
		TweenService:Create(cam, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 70 - kick }):Play()
		task.delay(0.07, function()
			TweenService:Create(cam, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
		end)
	end
	Request:FireServer("hit", kindShot, aim, quality, power or 0.5)
	local fxa: any = FX
	fxa.hits = (fxa.hits or 0) + 1
end

local function serveNow()
	if not myId or not mySide then
		return
	end
	local t = tstate[myId]
	if not t or t.phase ~= "ready" or t.server ~= mySide then
		return
	end
	local nowC = os.clock()
	if nowC - lastAct < 0.5 then
		return
	end
	lastAct = nowC
	local aim = aimPoint()
	if aim then
		Request:FireServer("serve", selServe, aim)
	end
end

------------------------------------------------------------------------
-- 액션 치기: 내가 직접 움직여 공을 팔 닿는 곳 (발밑 원) 에 두고,
--   누르고 있으면 힘이 모이고 (머리 위 막대), 떼는 순간 휘두른다. 공은 마우스가 가리키는 곳으로 간다
--   공이 꼭대기 근처 + 몸 가까이 = PERFECT, 팔 끝 = GOOD, 아슬아슬 = OK. 너무 일찍 떼면 잠깐 기다렸다 친다
--   약하게 = 느리지만 정확, 꽉 채움 = 강타 (빠르지만 빗나가기 쉬움)
------------------------------------------------------------------------
local autoDashN = 0 -- 저절로 대시한 공 번호
local AUTO_DASH_DIST = 6 -- 이보다 멀면 (스터드) 저절로 대시
local H: any = {} -- 치기 상태 (지역 변수 수 제한 때문에 한 표에)
H.CHARGE_FULL = 0.6 -- 이만큼 누르면 힘이 꽉 찬다 (초)
H.SWING_CD = 0.32 -- 휘두르고 다음 휘두르기까지
H.charge = { on = false, t0 = 0 }
H.swingReady = 0
H.queued = nil
H.bounceN = -1 -- 내 쪽에 튄 공 번호
local combo = 0
-- 판정 글자
local judgeLbl = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.62), Size = UDim2.new(0, 600, 0, 60), Font = Enum.Font.GothamBlack, TextSize = 44, TextStrokeTransparency = 0, Text = "", TextTransparency = 1, ZIndex = 11, Parent = gui })
H.judgeScale = new("UIScale", { Parent = judgeLbl })
H.judgeSeq = 0
local function showJudge(text: string, col: Color3)
	H.judgeSeq += 1
	local seq = H.judgeSeq
	judgeLbl.Text = text
	judgeLbl.TextColor3 = col
	judgeLbl.TextTransparency = 0
	judgeLbl.TextStrokeTransparency = 0
	H.judgeScale.Scale = 1.6
	TweenService:Create(H.judgeScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.7, function()
		if seq == H.judgeSeq then
			TweenService:Create(judgeLbl, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end
local function judgeBeep(pitch: number)
	local snd = Instance.new("Sound")
	snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	snd.PlaybackSpeed = pitch
	snd.Volume = 0.45
	snd.Parent = gui
	snd:Play()
	Debris:AddItem(snd, 2)
end
-- 발밑 원: 팔 닿는 곳. 공이 들어오면 노랗게, 딱 좋은 자리면 금색
H.reachDisc = new("Part", { Name = "ReachDisc", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 4, 4), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
	Material = Enum.Material.Neon, Color = Color3.new(1, 1, 1), Transparency = 1, Parent = workspace })
-- 머리 위 힘 막대
H.powerBB = new("BillboardGui", { Name = "PowerBar", Size = UDim2.fromOffset(130, 30), StudsOffset = Vector3.new(0, 3.6, 0), AlwaysOnTop = true, LightInfluence = 0, Enabled = false, ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
H.powerBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = Color3.fromRGB(20, 20, 24), BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = H.powerBB },
	{ new("UICorner", { CornerRadius = UDim.new(1, 0) }), new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.5, Thickness = 1 }) })
H.powerFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(120, 255, 150), BorderSizePixel = 0, Parent = H.powerBack }, { new("UICorner", { CornerRadius = UDim.new(1, 0) }) })
H.powerTxt = label({ Size = UDim2.new(1, 0, 0, 16), TextSize = 13, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, Text = "", Parent = H.powerBB })
function H.chargeNow(): number
	return H.charge.on and math.clamp((os.clock() - H.charge.t0) / H.CHARGE_FULL, 0, 1) or 0
end

-- 지금 공을 칠 수 있나: (칠 수 있음, 내 쪽에 튀었나, 판정)
function H.contact(): (boolean, boolean, string?)
	local b = myId and balls[myId]
	local root = myRoot()
	if not b or not b.sim or not b.toMe or b.kind == "toss" or not mySide or not root then
		return false, false, nil
	end
	local s = b.sim :: Ball.State
	local t = tstate[myId]
	local bounced = H.bounceN == b.launchN or (t ~= nil and t.phase == "hittable")
	local rl = Config.toLocal(TABLE_POS[myId], root.Position)
	local reach = Config.player(me.stats or {}, me).reach + SL.reachBonus()
	local can, dn = Config.canHit(s.p, rl, reach, 0.7) -- 짧은 공은 숙여서 1칸 더 (Config)
	if not bounced or not can then
		return false, bounced, nil
	end
	return true, true, Config.hitQuality(s.p, s.v, dn)
end

function H.doSwing(power: number, q: string)
	if q == "perfect" then
		combo += 1
		local big = power >= 0.85
		showJudge((big and "강타! " or "") .. (combo >= 2 and string.format("PERFECT ×%d", combo) or "PERFECT!"), GOLD)
		judgeBeep(1.5 + math.min(combo, 6) * 0.06)
		camFx.shake = math.max(camFx.shake, (big and 0.25 or 0.12) + math.min(combo, 5) * 0.03)
	elseif q == "good" then
		combo = 0
		showJudge(power >= 0.85 and "강타! GOOD" or "GOOD", Color3.fromRGB(120, 255, 150))
		judgeBeep(1.15)
	else
		combo = 0
		showJudge("OK", Color3.new(1, 1, 1))
	end
	-- 칠 기술: 1 · 2 · 3 = 공 위치로 정해진 쪽 (포핸드 / 백핸드) 슬롯, 4 · 5 · 6 = 스페셜 슬롯 (연습대에선 배우는 기술)
	local shotId = selShot
	local tsd = myId and tstate[myId]
	if not (tsd and tsd.drill) then
		local side = SL.sideFor()
		if SL.slot > 3 then
			shotId = SL.slots("sp")[SL.slot - 3] or Config.BASIC_SHOT[side]
		else
			shotId = SL.slots(side)[SL.slot] or Config.BASIC_SHOT[side]
		end
		if not knows(shotId) then
			shotId = Config.BASIC_SHOT[side]
		end
		local d = Config.shotDef(shotId)
		if d and d.sig then
			if SL.sig < Config.SIG_NEED then
				toast(string.format("기세가 모자라요 (%g / %d). PERFECT, GOOD 으로 채워요", SL.sig, Config.SIG_NEED))
				shotId = Config.BASIC_SHOT[side]
				SL.sig = math.min(Config.SIG_NEED, SL.sig + (q == "perfect" and 1 or (q == "good" and 0.5 or 0)))
			else
				SL.sig = 0
				showJudge(d.icon .. " " .. d.name .. "!", Color3.fromRGB(210, 150, 255))
				camFx.shake = math.max(camFx.shake, 0.3)
				FX.flash(0.14)
			end
		else
			SL.sig = math.min(Config.SIG_NEED, SL.sig + (q == "perfect" and 1 or (q == "good" and 0.5 or 0)))
		end
	end
	if shotId == "dive" then
		-- 다이빙 리턴: 몸을 날렸으니 1초쯤 느리게 일어난다
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.WalkSpeed > 0 then
			local was = hum.WalkSpeed
			local slow = was * 0.3
			hum.WalkSpeed = slow
			task.delay(1.1, function()
				if hum.Parent and hum.WalkSpeed == slow then
					hum.WalkSpeed = was
				end
			end)
		end
	end
	swingAt(shotId, q, power)
end

-- 떼는 순간: 칠 수 있으면 바로, 아직 안 튀었으면 잠깐 기다렸다 (0.25초), 아니면 헛스윙
function H.releaseSwing(power: number)
	local nowC = os.clock()
	if nowC < H.swingReady then
		return
	end
	local b = myId and balls[myId]
	if not b or not b.toMe or b.kind == "toss" then
		return
	end
	local ok, bounced, q = H.contact()
	if ok and q then
		H.swingReady = nowC + H.SWING_CD
		H.doSwing(power, q)
		return
	end
	-- 아직 안 닿는다: 잠깐 기다렸다가 닿으면 친다 (못 닿으면 헛스윙)
	H.queued = { power = power, untilT = nowC + 0.25, n = b.launchN, early = not bounced }
end

-- 치기 누름: 이번 공에 쓰였으면 true (서브 누름으로 넘기지 않는다)
-- src: 누른 것 (키 · 마우스 · 그 손가락 · 버튼). 같은 것을 뗄 때만 휘두른다 (조이스틱 손을 떼도 안 휘두르게)
local function pressHit(src: any?): boolean
	local b = myId and balls[myId]
	if not b or not b.sim or not b.toMe or b.kind == "toss" or not mySide then
		return false
	end
	if not H.charge.on then
		H.charge.on = true
		H.charge.t0 = os.clock()
		H.charge.src = src or "key"
	end
	return true
end
local function releaseHit(src: any?)
	if not H.charge.on or (src ~= nil and src ~= H.charge.src) then
		return
	end
	local pw = H.chargeNow()
	H.charge.on = false
	H.releaseSwing(pw)
end
-- 포핸드 · 백핸드: 오는 공이 몸 오른쪽이면 포핸드, 왼쪽이면 백핸드 (오른손잡이). 경계에서 깜빡이지 않게 여유를 둔다
function SL.sideFor(): string
	local b = myId and balls[myId]
	local root = myRoot()
	if b and b.sim and b.toMe and root and mySide then
		local rel = (b.sim.p.X - Config.toLocal(TABLE_POS[myId], root.Position).X) * -sideSign(mySide)
		if SL.side == "bh" then
			SL.side = rel > 0.15 and "bh" or "fh"
		else
			SL.side = rel > 0.55 and "bh" or "fh"
		end
	end
	return SL.side
end
SL.press = function(i: number)
	pressHit("slot" .. i)
end
SL.release = function(i: number)
	releaseHit("slot" .. i)
end

-- 매 프레임: 발밑 원 · 힘 막대 · 기다리던 휘두르기
local function updateTiming()
	local b = myId and balls[myId]
	local root = myRoot()
	local active = b ~= nil and b.sim ~= nil and b.toMe and b.kind ~= "toss" and mySide ~= nil and root ~= nil
	if not active or not b or not root then
		H.reachDisc.Transparency = 1
		H.powerBB.Enabled = false
		H.queued = nil
		if H.charge.on and not (b and b.toMe) then
			H.charge.on = false
		end
		return
	end
	local s = b.sim :: Ball.State
	if H.bounceN ~= b.launchN and s.p.Z * sideSign(mySide :: string) > 0 and s.v.Y > 0 and s.p.Y < P.TOP + 1.6 then
		H.bounceN = b.launchN -- 내 쪽 탁구대에 막 튀었다
	end
	local ok, _, q = H.contact()
	-- 기다리던 휘두르기
	local qd = H.queued
	if qd then
		if qd.n ~= b.launchN or os.clock() > qd.untilT then
			H.queued = nil
			if qd.n == b.launchN then
				H.swingReady = os.clock() + H.SWING_CD
				combo = 0
				showJudge(qd.early and "너무 일찍!" or "헛스윙, 공이 안 닿아요", Color3.fromRGB(255, 100, 100))
				if player.Character then
					playAnim(player.Character, "drive")
				end
			end
		elseif ok and q then
			H.queued = nil
			H.swingReady = os.clock() + H.SWING_CD
			H.doSwing(qd.power, q == "perfect" and "good" or q) -- 미리 뗀 건 PERFECT 까지는 아니다
		end
	end
	-- 발밑 원
	local reach = Config.player(me.stats or {}, me).reach * Config.VIS_XZ
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local footY = root.Position.Y - (hum and hum.HipHeight or 2) - root.Size.Y / 2 + 0.06
	H.reachDisc.Size = Vector3.new(0.04, reach * 2, reach * 2)
	H.reachDisc.CFrame = CFrame.new(root.Position.X, footY, root.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
	H.reachDisc.Color = (ok and q == "perfect") and GOLD or (ok and Color3.fromRGB(255, 240, 80) or Color3.new(1, 1, 1))
	H.reachDisc.Transparency = ok and 0.72 or 0.88
	-- 힘 막대
	H.powerBB.Adornee = root
	H.powerBB.Enabled = H.charge.on
	if H.charge.on then
		local pw = H.chargeNow()
		H.powerFill.Size = UDim2.fromScale(pw, 1)
		H.powerFill.BackgroundColor3 = pw >= 0.85 and Color3.fromRGB(255, 90, 70) or (pw >= 0.4 and GOLD or Color3.fromRGB(120, 255, 150))
		H.powerTxt.Text = pw >= 0.85 and "강타" or (pw >= 0.4 and "보통" or "정확하게")
		H.powerTxt.TextColor3 = H.powerFill.BackgroundColor3
	end
end

-- 자동 이동 (도우미, 기본 꺼짐): 손을 놓고 있으면 공 받을 자리 (초록 동그라미) 로 걸어간다
local autoMove = false
local assistGoal: Vector3? = nil
assistBtn.MouseButton1Click:Connect(function()
	autoMove = not autoMove
	assistBtn.Text = autoMove and "🦶 자동 이동: 켜짐" or "🦶 자동 이동: 꺼짐"
	assistBtn.BackgroundColor3 = autoMove and Color3.fromRGB(40, 110, 70) or DARK
end)
------------------------------------------------------------------------
-- 대시: Shift / Q (패드 B · 휴대폰 💨) — 누른 방향으로 짧게 확 달린다.
--   경기 중 방향을 안 누르면 초록 동그라미 (공 받을 자리) 쪽으로
------------------------------------------------------------------------
-- 대시 = 순간 도약: 걷기 빠르기는 건드리지 않고, 몸을 짧게 확 밀어 살짝 띄운다
local DASH_TIME, DASH_CD = Config.DASH_TIME, Config.DASH_CD
local lastDash = -10
local dashUntil = 0
local function dashFx(root: BasePart, dir: Vector3)
	playAt(root, "dash")
	local sh = Config.shoe(me.shoe)
	local streakCol = sh.glow or Color3.fromRGB(200, 235, 255)
	-- 신발 효과: 로켓 불꽃 · 반짝이 크게
	local c = player.Character
	local shoes = c and c:FindFirstChild("Shoes")
	if shoes then
		for _, d in ipairs(shoes:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d:Emit(d.Name == "Flame" and 30 or 12)
			end
		end
	end
	-- 뒤로 흩어지는 바람 줄기
	for i = 1, 5 do
		local off = Vector3.new((math.random() - 0.5) * 1.6, (math.random() - 0.2) * 2.2, (math.random() - 0.5) * 1.6)
		local at = root.Position + off - dir * 0.6
		local streak = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.08, 0.08, 1.6 + math.random()),
			CFrame = CFrame.lookAt(at, at + dir), Color = streakCol, Material = Enum.Material.Neon, Transparency = 0.25, Parent = ballFolder })
		TweenService:Create(streak, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = streak.CFrame - dir * (2.5 + i * 0.4), Transparency = 1, Size = Vector3.new(0.02, 0.02, 2.6) }):Play()
		Debris:AddItem(streak, 0.4)
	end
	-- 발밑 바람 고리
	local ring = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 1.2, 1.2),
		CFrame = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Neon, Transparency = 0.3, Parent = ballFolder })
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.04, 5, 5), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.4)
	-- 화면이 살짝 넓어졌다 돌아온다
	local cam = workspace.CurrentCamera
	TweenService:Create(cam, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = 80 }):Play()
	task.delay(0.12, function()
		TweenService:Create(cam, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { FieldOfView = 70 }):Play()
	end)
end
local function dashNow(toward: Vector3?)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = myRoot()
	if not hum or not root or hum.Health <= 0 or hum.WalkSpeed <= 0 then
		return
	end
	local nowC = os.clock()
	local dist, cd = Config.dash(me.shoe)
	DASH_CD = cd
	if nowC - lastDash < DASH_CD or nowC < dashUntil then
		return
	end
	local dir = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
	if toward then
		dir = Vector3.new(toward.X - root.Position.X, 0, toward.Z - root.Position.Z)
	end
	local goal = assistGoal
	if dir.Magnitude < 0.1 and goal then
		local d = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
		if d.Magnitude > 0.6 then
			dir = d
		end
	end
	if dir.Magnitude < 0.1 then
		local lv = root.CFrame.LookVector
		dir = Vector3.new(lv.X, 0, lv.Z)
	end
	if dir.Magnitude < 0.1 then
		return
	end
	-- 목표 (초록 동그라미) 쪽이면 지나치지 않게
	if toward then
		local m = Vector3.new(toward.X - root.Position.X, 0, toward.Z - root.Position.Z).Magnitude
		dist = math.clamp(m - 0.8, 2, dist)
	end
	dir = dir.Unit
	local r0 = rigOf(c :: Model)
	lastDash = nowC
	dashUntil = nowC + DASH_TIME
	local v = dir * (dist / DASH_TIME)
	-- 옆 · 앞뒤 속도만 붙잡고 (위아래는 놓아 둔다: 살짝 떴다가 떨어진다)
	local att = root:FindFirstChild("DashAtt")
	if not att then
		att = new("Attachment", { Name = "DashAtt", Parent = root })
	end
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att :: Attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(v.X, v.Z)
	lv.MaxForce = math.huge
	lv.Parent = root
	root.AssemblyLinearVelocity = Vector3.new(v.X, Config.DASH_HOP, v.Z)
	task.delay(DASH_TIME, function()
		lv:Destroy()
		-- 착지: 남은 속도를 거의 죽여 미끄러지지 않게
		if root.Parent then
			local cv = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(cv.X * 0.25, math.min(cv.Y, 0), cv.Z * 0.25)
		end
	end)
	dashFx(root, dir)
	if not (r0 and r0.active and not HOLD[r0.anim]) then
		playAnim(c :: Model, "dash")
	end
	Request:FireServer("dash")
end

RunService:BindToRenderStep("PingAssist", Enum.RenderPriority.Input.Value + 1, function()
	if os.clock() < dashUntil then
		return -- 도약 중에는 자동 이동이 끼어들지 않는다
	end
	local goal = assistGoal
	if not goal or not autoMove then
		return
	end
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = myRoot()
	if not hum or not root or rawMove().Magnitude > 0.1 then
		return
	end
	local d = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z)
	if d.Magnitude > 0.6 then
		hum:Move(d.Unit * math.clamp(d.Magnitude / 2, 0.35, 1), false)
	end
end)

local hitBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -150), Size = UDim2.new(0, 130, 0, 130), Text = "🏓\n누르고 떼기", TextSize = 20, BackgroundColor3 = Color3.fromRGB(40, 150, 80), Visible = false, Parent = gui }, function() end)
hitBtn.MouseButton1Down:Connect(function()
	pressHit("btn")
end)
hitBtn.MouseButton1Up:Connect(function()
	releaseHit("btn")
end)
hitBtn.MouseLeave:Connect(function()
	releaseHit("btn")
end)
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hitBtn })
local serveBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -150), Size = UDim2.new(0, 120, 0, 120), Text = "🏓\n서브", TextSize = 22, BackgroundColor3 = Color3.fromRGB(200, 50, 60), Visible = false, Parent = gui }, function()
	serveNow()
end)
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = serveBtn })
-- 대시 버튼 (휴대폰은 늘 보이고, 컴퓨터는 경기 중에만 작게)
local dashBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = touch and UDim2.new(1, -150, 1, -150) or UDim2.new(1, -24, 1, -24), Size = touch and UDim2.new(0, 96, 0, 96) or UDim2.new(0, 74, 0, 74),
	Text = touch and "💨\n대시" or "💨\nShift", TextSize = touch and 18 or 14, BackgroundColor3 = Color3.fromRGB(40, 120, 190), Visible = touch, Parent = gui }, function()
	dashNow()
end)
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dashBtn })
local dashCd = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = dashBtn })
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dashCd })
RunService.RenderStepped:Connect(function()
	local left = math.clamp(1 - (os.clock() - lastDash) / DASH_CD, 0, 1)
	dashCd.Size = UDim2.fromScale(1, left)
end)

-- 내 몸을 반투명하게 (라켓은 그대로) · 경기 밖이면 되돌린다
local seeThrough = false
local function setSeeThrough(on: boolean)
	local c = player.Character
	if not c then
		return
	end
	if not on and not seeThrough then
		return
	end
	seeThrough = on
	local rk = c:FindFirstChild("Racket")
	for _, q in ipairs(c:GetDescendants()) do
		if q:IsA("BasePart") and not (rk and q:IsDescendantOf(rk)) then
			q.LocalTransparencyModifier = on and 0.18 or 0
		elseif q:IsA("Decal") then
			q.LocalTransparencyModifier = on and 0.18 or 0
		end
	end
end

-- 경기 중엔 몸이 늘 상대 쪽을 본다 (옆으로 · 뒤로 스텝)
local faceLocked = false
local function faceTable(on: boolean)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = myRoot()
	if not hum or not root then
		return
	end
	if on and mySide then
		hum.AutoRotate = false
		faceLocked = true
		local look = Vector3.new(0, 0, -sideSign(mySide))
		if root.CFrame.LookVector:Dot(look) < 0.999 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
		end
	elseif faceLocked then
		hum.AutoRotate = true
		faceLocked = false
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	-- 스페이스는 원래 점프 (게임이 먼저 가져가서 processed 로 온다): 글자 치는 중만 아니면 서브
	if (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.ButtonR2) and not UserInputService:GetFocusedTextBox() then
		if not pressHit(input.KeyCode) then
			serveNow()
		end
		return
	end
	-- 치기: F · 마우스 클릭 · 화면 누르기 (버튼 위가 아닐 때)
	if not processed and (input.KeyCode == Enum.KeyCode.F or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		if pressHit(input.UserInputType == Enum.UserInputType.Touch and input or (input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType or input.KeyCode)) then
			return
		end
	end
	-- 대시 (Shift 는 게임이 먼저 가져갈 수 있어서 processed 전에)
	if (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB) and not UserInputService:GetFocusedTextBox() then
		dashNow()
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local names = { One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0" }
		local key = names[input.KeyCode.Name]
		if key and barMode ~= "serve" and (tonumber(key) :: number) >= 1 and (tonumber(key) :: number) <= 6 then
			-- 받기: 1 · 2 · 3 = 그 쪽 칸, 4 · 5 · 6 = 스페셜. 누르고 있다가 떼기
			local n = tonumber(key) :: number
			SL.slot = n
			if SL.press then
				SL.press(n)
			end
			return
		end
		if key then
			local list = barMode == "serve" and Config.Serves or Config.Shots
			for _, d in ipairs(list) do
				if d.key == key and not knows(d.id) then
					toast("🔒 " .. d.name .. ". '기술' 에서 배우면 쓸 수 있어요")
				elseif d.key == key then
					if barMode == "serve" then
						selServe = d.id
					else
						selShot = d.id
					end
				end
			end
		end
	end
end)

------------------------------------------------------------------------
-- 떼면 휘두른다 (스페이스 · F · 클릭 · 화면 · 패드)
UserInputService.InputEnded:Connect(function(input)
	local k = input.KeyCode
	local slotKey = ({ One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6 } :: any)[k.Name]
	if slotKey and SL.release then
		SL.release(slotKey)
	end
	if k == Enum.KeyCode.Space or k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonA or k == Enum.KeyCode.ButtonR2 then
		releaseHit(k)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		releaseHit(Enum.UserInputType.MouseButton1)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		releaseHit(input)
	end
end)

------------------------------------------------------------------------
-- 매 프레임: 공 · 카메라 · 화면
------------------------------------------------------------------------
local camWas = false
RunService.RenderStepped:Connect(function(dt)
	local tn = now()
	local nowC = os.clock()
	-- 공들
	for id, b in pairs(balls) do
		local t = tstate[id]
		local o = TABLE_POS[id]
		if b.hideAt > 0 and nowC >= b.hideAt then
			b.part.Transparency = 1
			b.trail.Enabled = false
			b.sim = nil
			b.hideAt = 0
		end
		if t and t.phase == "ready" then
			-- 서버 손에 들려 있다
			local seat = t.server == "A" and (t.aiA or (t.userA ~= 0 and Players:GetPlayerByUserId(t.userA))) or (t.aiB or (t.userB ~= 0 and Players:GetPlayerByUserId(t.userB)))
			local c = seat and (typeof(seat) == "Instance" and seat:IsA("Player") and (seat :: Player).Character or seat)
			local hand = c and (c :: Model):FindFirstChild("LeftHand")
			if hand and hand:IsA("BasePart") then
				b.part.Position = hand.Position + Vector3.new(0, 0.35, 0)
				b.part.Transparency = 0
				b.trail.Enabled = false
			end
		elseif b.sim then
			local s = b.sim
			local steps = 0
			if tn - b.simT > 4 then
				b.simT = tn -- 너무 밀렸으면 (막 들어왔을 때) 건너뛴다
			end
			while b.simT + Ball.DT <= tn and steps < 240 do
				local ev, side = Ball.step(s, P)
				b.simT += Ball.DT
				steps += 1
				if ev == "table" and id == myId and side == mySide and b.kind ~= "toss" then
					-- 내 서브는 내 쪽에 먼저 튄다: 나에게 오는 공이 내 쪽에 튄 것만
					b.bouncedMine = b.toMe
				end
				if ev == "table" or ev == "floor" or ev == "cord" then
					local bAt = W(o, s.p - Vector3.new(0, P.R, 0)) + Vector3.new(0, 0.03, 0)
					bounceRing(bAt, ev == "cord" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(255, 255, 255))
					FX.puff(bAt, ev == "floor" and 5 or 2, ev == "floor" and 1 or 0.5)
					playAt(b.part, "bounce")
				end
			end
			-- 남은 짧은 시간만큼 앞으로 그려서 부드럽게
			local frac = math.clamp(tn - b.simT, 0, Ball.DT)
			b.part.Position = W(o, s.p + s.v * frac)
		end
	end
	-- 내 경기
	local t = myId and tstate[myId] or nil
	local inMatch = t ~= nil and t.phase ~= "idle"
	board.Visible = inMatch and not dialogueActive()
	leaveBtn.Visible = inMatch
	lobbyHint.Visible = not inMatch
	menu.Visible = not inMatch
	menu2.Visible = not inMatch
	menu3.Visible = not inMatch
	info.Visible = true
	local root = myRoot()
	if inMatch and t and mySide then
		local mine = mySide
		local opp = mine == "A" and "B" or "A"
		nameL.Text = (mine == "A" and t.nameA or t.nameB) .. " (나)"
		nameR.Text = opp == "A" and t.nameA or t.nameB
		local scTxt = string.format("%d : %d", t.score[mine] or 0, t.score[opp] or 0)
		if scoreLbl.Text ~= scTxt then
			scoreLbl.Text = scTxt
			FX.pop(scoreLbl)
		end
		serveDotL.Text = t.server == mine and "🏓 내 서브" or ""
		serveDotR.Text = t.server == opp and "🏓 상대 서브" or ""
		local serving = t.phase == "ready" and t.server == mine
		local rally = t.phase == "toB" or t.phase == "hittable" or t.phase == "serve2" or t.phase == "serve1"
		local talking = dialogueActive() or t.phase == "intro"
		local dr = t.drill
		if dr and dr.practice then
			-- 로봇 연습: 점수판 = 성공 / 해 본 수
			local pr = Config.practice(dr.id)
			nameR.Text = "🤖 탁구 로봇"
			scoreLbl.Text = string.format("%d / %d", dr.done, dr.total)
			serveDotL.Text = pr and (pr.icon .. " " .. pr.name .. string.format("  %d번째", math.min(dr.total, (dr.tries or 0) + 1))) or ""
			serveDotR.Text = "✅ 성공 수"
		elseif dr then
			-- 기술 연습: 점수판 = 성공 수
			nameR.Text = "🤖 공 기계"
			scoreLbl.Text = string.format("%d / %d", dr.done, dr.need)
			serveDotL.Text = "🎓 " .. skillDef(dr.id).name
			serveDotR.Text = ""
			local L = Config.lesson(dr.id)
			if L and L.kind == "shot" then
				selShot = dr.id
			elseif L then
				selServe = dr.id
			end
		end
		-- 서브할 때는 서브 고르기만, 칠 때 (상대 서브 받기 포함) 는 치는 기술만. 다른 글자 · 버튼은 숨긴다
		local receiving = (t.phase == "ready" or t.phase == "toss") and t.server ~= mine and (not dr or dr.id == "p_return")
		local playing = serving or rally or receiving
		bar.Visible = not talking and playing
		buildBar(serving and "serve" or "shot")
		paintBar()
		barTitle.Visible = bar.Visible
		descLbl.Visible = false
		servePrompt.Visible = serving and not talking
		spinLbl.Visible = false -- 회전은 공 꼬리 색으로
		if talking or playing then
			hintLbl.Text = ""
		elseif t.phase == "waiting" then
			hintLbl.Text = "⏳ 건너편 노란 동그라미에 상대가 서면 시작해요"
		elseif serving then
			hintLbl.Text = touch and "서브 고르고 → 조이스틱으로 노릴 곳 (파란 동그라미)" or "1~5 서브 고르기, 마우스로 노릴 곳 가리키고 스페이스"
		elseif dr and (t.phase == "ready" or t.phase == "starting") then
			hintLbl.Text = "🤖 공 기계가 공을 줘요. 초록 동그라미로 가서 누르고 있다가 떼기!"
		elseif t.phase == "ready" or t.phase == "toss" then
			hintLbl.Text = "👀 상대 서브. 공이 오면 초록 동그라미로 가서 누르고 있다가 떼기"
		elseif rally then
			local b0 = balls[myId]
			if b0 and b0.toMe then
				hintLbl.Text = ""
			else
				hintLbl.Text = ""
			end
		else
			hintLbl.Text = ""
		end
		hintBox.Visible = hintLbl.Text ~= ""
		helpBtn.Visible = not talking and not playing
		assistBtn.Visible = not talking and not playing
		-- 자동 이동 목표: 공이 나한테 올 때만 초록 동그라미
		local bm = balls[myId]
		if rally and bm and bm.toMe and footGoal and footGoalN == bm.launchN and footMark.Transparency < 1 then
			assistGoal = footGoal
			-- 공이 멀리 오면 저절로 대시 (공 하나에 한 번)
			local fg = footGoal :: Vector3
			if autoMove and root and autoDashN ~= bm.launchN and Vector3.new(fg.X - root.Position.X, 0, fg.Z - root.Position.Z).Magnitude > AUTO_DASH_DIST then
				autoDashN = bm.launchN
				dashNow(fg)
			end
		else
			-- 공이 안 올 때는 저절로 움직이지 않는다 (가운데로 끌려가지 않게. 서 있을 자리는 내 마음대로)
			assistGoal = nil
		end
		serveBtn.Visible = serving
		local bHit = balls[myId]
		hitBtn.Visible = touch and not serving and bHit ~= nil and bHit.toMe and bHit.kind ~= "toss"
		dashBtn.Visible = touch and not talking and not serving
		updateTiming()
		setSeeThrough(true)
		faceTable(t.phase ~= "over")
		-- 노리는 곳 표시 (상대 쪽 탁구대 위 파란 동그라미)
		local ap = aimPoint()
		local showAim = ap ~= nil and (serving or t.phase == "toB" or t.phase == "hittable" or t.phase == "serve2")
		if ap and showAim then
			aimMark.CFrame = CFrame.new(ap + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90))
			aimMark.Transparency = 0.35
		else
			aimMark.Transparency = 1
		end
		-- 공이 팔 닿는 곳에 있으면 반짝
		local b = balls[myId]
		hitReady = false
		if b and b.sim and root and (t.phase == "hittable" or t.phase == "toB" or t.phase == "serve2") then
			local rl = Config.toLocal(TABLE_POS[myId], root.Position)
			local d = Vector3.new(b.sim.p.X - rl.X, 0, b.sim.p.Z - rl.Z).Magnitude
			local reach = Config.player(me.stats or {}, me).reach
			hitReady = d <= reach and (b.sim.p.Z * sideSign(mine) > 0)
		end
		if b then
			b.part.Color = hitReady and Color3.fromRGB(255, 240, 80) or Color3.fromRGB(255, 255, 255)
			b.part.Material = hitReady and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
		-- 카메라: 내 등 뒤 · 왼쪽 어깨 너머에서 탁구대와 상대를 본다 (내 몸 동작이 보이게, 너무 높지 않게)
		--   내가 옆으로 가면 따라가고, 뒤로 물러나면 같이 물러나며 조금 높아진다
		local cam = workspace.CurrentCamera
		local o = TABLE_POS[myId]
		local sg = sideSign(mine)
		local TLw, TTw = P.L * Config.VIS_XZ, P.TOP * Config.VIS_Y
		local rx = root and (root.Position.X - o.X) or 0
		local rz = root and (root.Position.Z - o.Z) * sg or TLw / 2 + 2
		H.camX = (H.camX or rx) + (rx - (H.camX or rx)) * math.clamp(dt * 5, 0, 1)
		local px = math.clamp(H.camX * 0.7, -9, 9)
		local back = math.clamp(rz - TLw / 2 - 2, 0, 30)
		local standZ = math.max(rz, TLw / 2 + 1.5)
		local camPos = o + Vector3.new(px - sg * 1.6, TTw + 6.2 + back * 0.22, sg * (standZ + 9.5 + back * 0.15))
		local look = o + Vector3.new(px * 0.35, TTw + 0.6, -sg * TLw * 0.18)
		if cam.FieldOfView > 75 or cam.FieldOfView < 60 then
			cam.FieldOfView = 70
		end
		local goal = CFrame.lookAt(camPos, look)
		if not camWas then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = goal
			camWas = true
		else
			cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(dt * 6, 0, 1))
		end
		-- 흔들림 (실점 · 긴 랠리 · 스매시)
		if camFx.shake > 0.01 then
			local k = camFx.shake
			cam.CFrame *= CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * k * 0.03)
			camFx.shake *= math.exp(-dt * 7)
		end
	else
		bar.Visible = false
		barTitle.Visible = false
		descLbl.Visible = false
		hintLbl.Text = ""
		hintBox.Visible = false
		servePrompt.Visible = false
		helpBtn.Visible = false
		assistBtn.Visible = false
		howto.Visible = false
		assistGoal = nil
		if dialogueActive() and dlgSkip.Visible then
			closeDialogue() -- 이야기 도중에 나갔다
		end
		spinLbl.Text = ""
		serveBtn.Visible = false
		dashBtn.Visible = touch
		aimMark.Transparency = 1
		setSeeThrough(false)
		faceTable(false)
		if camWas then
			local cam = workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Custom
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
			camWas = false
			H.camX = nil
			if H.townZoom then
				H.townZoom()
			end
		end
	end
end)

------------------------------------------------------------------------
-- 튜토리얼 (처음 온 사람만): 왼쪽 카드 한 장 + 갈 곳까지 빛나는 줄
--   1 걸어 보기 → 2 로봇 탁구대 앉기 → 3 공 5번 치기 (보상 800 코인) → 4 PING PRO 매장에서 장비 사기 → 5 동네 구경
--   어느 단계든 "건너뛰기". 진행은 서버 기록 (me.tut: 끝낸 단계 수, 99 = 끝)
------------------------------------------------------------------------
task.spawn(function() -- 함수 안: 위쪽 지역 변수 칸 (200) 을 쓰지 않는다
	local ACID = Color3.fromRGB(212, 255, 64)
	local STEPS = {
		{ t = "걸어 보기", b = touch and "왼쪽 조이스틱으로 걸어요. 여기선 평소에 빨리 걸어요" or "W A S D 로 걸어요. 여기선 평소에 빨리 걸어요" },
		{ t = "로봇 탁구대로", b = "빛나는 줄을 따라가서 로봇 탁구대에 앉아요 (E / 누르기)" },
		{ t = "공 5번 치기", b = touch and "공을 발밑 원 안에 두고 🏓 버튼 누르고 있다가 떼기! 다 치면 800 코인" or "공을 발밑 원 안에 두고 클릭 누르고 있다가 떼기 (마우스로 노리기)! 다 치면 800 코인" },
		{ t = "첫 장비 사기", b = "받은 코인으로 PING PRO 매장에서 장비를 사요. 메뉴의 장비 화면엔 산 것만 보여요" },
		{ t = "동네 구경", b = "길 건너 SPIN LAB 에이스 '진' 에게 도전하거나 다른 브랜드 매장도 둘러봐요. 뒷골목엔 소문이 하나 있대요" },
	}
	local card = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0), Size = UDim2.new(0, 300, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(17, 17, 17), BackgroundTransparency = 0.04, Visible = false, ZIndex = 12, Parent = gui }, { corner(4) })
	new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), Parent = card })
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	new("Frame", { Position = UDim2.new(0, -16, 0, -12), Size = UDim2.new(0, 5, 1, 24), BackgroundColor3 = ACID, BorderSizePixel = 0, ZIndex = 13, Parent = card })
	local stepLbl = label({ Size = UDim2.new(1, 0, 0, 16), TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = ACID, Text = "", LayoutOrder = 1, ZIndex = 13, Parent = card })
	local titleLbl = label({ Size = UDim2.new(1, 0, 0, 28), TextSize = 24, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "", LayoutOrder = 2, ZIndex = 13, Parent = card })
	local bodyLbl = label({ Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(220, 218, 210), Text = "", LayoutOrder = 3, ZIndex = 13, Parent = card })
	local barBg = new("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.fromRGB(50, 50, 48), BorderSizePixel = 0, LayoutOrder = 4, ZIndex = 13, Parent = card })
	local barFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACID, BorderSizePixel = 0, ZIndex = 14, Parent = barBg })
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 5, ZIndex = 13, Parent = card })
	local done = 99 -- 끝낸 단계 수 (서버 값이 오기 전엔 숨김)
	local started = false
	local function save(n: number)
		done = n
		Request:FireServer("tut", n)
	end
	local skipBtn = button({ Position = UDim2.new(0, 0, 0, 2), Size = UDim2.new(0, 96, 0, 30), Text = "건너뛰기", TextSize = 13, BackgroundColor3 = Color3.fromRGB(40, 40, 38), ZIndex = 14, Parent = row }, function()
		save(99)
		toast("튜토리얼을 건너뛰었어요")
	end)
	local nextBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.new(0, 110, 0, 30), Text = "끝내기", TextSize = 14, BackgroundColor3 = ACID, TextColor3 = Color3.fromRGB(17, 17, 17), Visible = false, ZIndex = 14, Parent = row }, function()
		save(99)
		toast("튜토리얼 끝! 이제 마음껏 쳐요", true)
	end)
	local _ = skipBtn
	-- 빛나는 줄 (내 몸 → 목표)
	local guide: { Instance } = {}
	local guideFor: Instance? = nil
	local function clear()
		for _, g in ipairs(guide) do
			g:Destroy()
		end
		table.clear(guide)
		guideFor = nil
	end
	local function point(target: BasePart?, tag: string)
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not target or not root then
			clear()
			return
		end
		if guideFor == target and guide[1] and (guide[1] :: any).Parent == root then
			return
		end
		clear()
		guideFor = target
		local a0, a1, beam = floorLine(root :: BasePart, target, ACID)
		local _ = tag
		guide = { a0, a1, beam }
	end
	-- 목표 찾기: 이름표 (ProximityPrompt 글자) 로 가장 가까운 탁구대 · 매장 문
	local function nearestPrompt(text: string): BasePart?
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		local best, bd = nil, math.huge
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d.ActionText == text and d.Parent and d.Parent:IsA("BasePart") then
				local pp = d.Parent :: BasePart
				local dist = root and (pp.Position - root.Position).Magnitude or 0
				if dist < bd then
					best, bd = pp, dist
				end
			end
		end
		return best
	end
	local function storeDoor(bid: string): BasePart?
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d:GetAttribute("BrandStore") == bid then
				return d
			end
		end
		return nil
	end
	local function gearCount(): number
		local n = 0
		for _, t in ipairs({ me.rackets or {}, me.rubbers or {}, me.shoes or {} }) do
			for _ in pairs(t) do
				n += 1
			end
		end
		return n
	end
	local startPos: Vector3? = nil
	local hits0 = 0
	local gear0 = 0
	local lastStep = -1
	local scan = 0
	RunService.Heartbeat:Connect(function(dt)
		if not started then
			if type(me.tut) ~= "number" then
				return -- 서버 기록이 아직 안 왔다
			end
			started = true
			done = me.tut
		end
		if done >= #STEPS + 1 or done >= 99 then
			if card.Visible then
				card.Visible = false
				clear()
			end
			return
		end
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local step = done + 1
		if step ~= lastStep then
			lastStep = step
			local s = STEPS[step]
			stepLbl.Text = string.format("TUTORIAL  %d / %d", step, #STEPS)
			titleLbl.Text = s.t
			bodyLbl.Text = s.b
			barFill.Size = UDim2.new((step - 1) / #STEPS, 0, 1, 0)
			nextBtn.Visible = step == #STEPS
			startPos = root.Position
			hits0 = (FX :: any).hits or 0
			gear0 = gearCount()
			clear()
			card.Visible = true
			FX.pop(card)
		end
		card.Visible = not shop.Visible
		scan -= dt
		local look = scan <= 0
		if look then
			scan = 1
		end
		if step == 1 then
			if startPos and (root.Position - startPos).Magnitude > 14 then
				save(1)
			end
		elseif step == 2 then
			if myId then
				save(2)
			elseif look then
				point(nearestPrompt("로봇 메뉴"), "로봇 탁구대")
			end
		elseif step == 3 then
			local n = ((FX :: any).hits or 0) - hits0
			bodyLbl.Text = STEPS[3].b .. string.format("   (%d / 5)", math.min(n, 5))
			if n >= 5 then
				save(3)
				toast("잘했어요! 800 코인 받았어요", true)
			elseif not myId and look then
				point(nearestPrompt("로봇 메뉴"), "로봇 탁구대")
			elseif myId then
				clear()
			end
		elseif step == 4 then
			if gearCount() > gear0 then
				save(4)
				toast("첫 장비! 메뉴의 장비 화면에서 언제든 바꿔 낄 수 있어요", true)
			elseif look and not shop.Visible then
				point(storeDoor("pingpro"), "PING PRO 매장")
			end
		elseif step == 5 then
			if look then
				point(nearestPrompt("에이스에게 도전"), "SPIN LAB 에이스")
			end
		end
	end)
end)

------------------------------------------------------------------------
-- 살아 있는 동네: 걷는 사람들 · 달리는 차 (서버는 만들어만 두고 여기서 부드럽게 움직인다)
--   사람: 인도를 따라 걷다가 가끔 가게 쪽을 보고 멈춤 · 방향 바꾸기 (로블록스 기본 걷기 · 서 있기 동작)
--   차: 찻길 양쪽으로 계속 지나간다. 앞에 사람이 있으면 서서 기다린다
------------------------------------------------------------------------
task.spawn(function()
	local IDLE, WALK = "rbxassetid://507766666", "rbxassetid://913402848"
	type W = { m: Model, root: BasePart, lane: Vector3, half: number, side: number, x: number, z: number, dir: number, spd: number,
		wait: number, nextStop: number, walk: AnimationTrack?, idle: AnimationTrack?, yaw: number, y: number, rng: Random, hi: AnimationTrack?, hiT: number }
	local ws: { W } = {}
	local function track(hum: Humanoid, id: string): AnimationTrack?
		local an = hum:FindFirstChildOfClass("Animator")
		if not an then
			return nil
		end
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, t = pcall(function()
			return an:LoadAnimation(a)
		end)
		return ok and t or nil
	end
	local function add(m: Instance)
		if not m:IsA("Model") then
			return
		end
		local root = m:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		local hum = m:FindFirstChildOfClass("Humanoid")
		local lane = m:GetAttribute("Lane")
		if not root or not hum or typeof(lane) ~= "Vector3" then
			return
		end
		local rng = Random.new((tonumber(m:GetAttribute("Seed")) or 1) * 31 + 7)
		local w: W = { m = m, root = root, lane = lane, half = m:GetAttribute("Half") or 100, side = m:GetAttribute("ShopSide") or 1,
			x = root.Position.X, z = root.Position.Z, dir = rng:NextNumber() < 0.5 and -1 or 1, spd = rng:NextNumber(5.5, 8),
			wait = 0, nextStop = rng:NextNumber(20, 60), walk = track(hum, WALK), idle = track(hum, IDLE), yaw = 0, y = root.Position.Y, rng = rng,
			hi = track(hum, "rbxassetid://507770239"), hiT = -99 }
		if w.hi then
			w.hi.Priority = Enum.AnimationPriority.Action
			w.hi.Looped = false
		end
		w.yaw = w.dir > 0 and -math.pi / 2 or math.pi / 2
		if w.walk then
			w.walk.Looped = true
			w.walk:Play(0.2)
			w.walk:AdjustSpeed(w.spd / 9)
		end
		if w.idle then
			w.idle.Looped = true
		end
		table.insert(ws, w)
	end
	local folder = workspace:WaitForChild("Walkers", 30)
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			task.spawn(add, m)
		end
		folder.ChildAdded:Connect(function(m)
			task.spawn(add, m)
		end)
	end
	local cars: { { m: Model, base: CFrame, dir: number, spd: number, top: number, x: number, span: number, cx: number } } = {}
	task.spawn(function()
		local tf: Instance? = nil
		for _ = 1, 60 do
			tf = workspace:FindFirstChild("Traffic", true)
			if tf then
				break
			end
			task.wait(0.5)
		end
		if not tf then
			return
		end
		task.wait(1)
		for _, cm in ipairs(tf:GetChildren()) do
			if cm:IsA("Model") then
				local piv = cm:GetPivot()
				table.insert(cars, { m = cm, base = piv, dir = cm:GetAttribute("Dir") or 1, spd = 0, top = cm:GetAttribute("Speed") or 30,
					x = cm:GetAttribute("Start") or 0, span = cm:GetAttribute("Span") or 340, spanR = cm:GetAttribute("SpanR") or cm:GetAttribute("Span") or 340, cx = cm:GetAttribute("CX") or 0 })
			end
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		-- 사람
		for _, w in ipairs(ws) do
			if not w.m.Parent then
				continue
			end
			if w.wait > 0 then
				w.wait -= dt
				if w.wait <= 0 then
					if w.rng:NextNumber() < 0.3 then
						w.dir = -w.dir
					end
					if w.idle then
						w.idle:Stop(0.3)
					end
					if w.walk then
						w.walk:Play(0.3)
						w.walk:AdjustSpeed(w.spd / 9)
					end
				end
			else
				w.x += w.dir * w.spd * dt
				w.nextStop -= w.spd * dt
				local lo, hi = w.lane.X - w.half, w.lane.X + w.half
				if w.x < lo or w.x > hi then
					w.x = math.clamp(w.x, lo, hi)
					w.dir = -w.dir
				end
				if w.nextStop <= 0 then
					-- 멈춰서 가게 쪽을 잠깐 본다
					w.nextStop = w.rng:NextNumber(30, 80)
					w.wait = w.rng:NextNumber(2.5, 6)
					if w.walk then
						w.walk:Stop(0.3)
					end
					if w.idle then
						w.idle:Play(0.3)
					end
				end
			end
			local want = w.wait > 0 and (w.side > 0 and math.pi or 0) or (w.dir > 0 and -math.pi / 2 or math.pi / 2)
			local d = (want - w.yaw + math.pi) % (2 * math.pi) - math.pi
			w.yaw += d * math.clamp(dt * 6, 0, 1)
			w.root.CFrame = CFrame.new(w.x, w.y, w.z) * CFrame.Angles(0, w.yaw, 0)
			-- 내 옆을 지나가면 가끔 손을 흔든다 (사람마다 한동안 한 번)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if w.hi and me and me:IsA("BasePart") and os.clock() - w.hiT > 45 then
				local dx, dz = me.Position.X - w.x, me.Position.Z - w.z
				if dx * dx + dz * dz < 64 then
					w.hiT = os.clock()
					if w.rng:NextNumber() < 0.55 then
						w.hi:Play(0.2)
					end
				end
			end
		end
		-- 차: 앞 16 스터드 안 찻길에 사람이 있으면 선다
		if #cars > 0 then
			local people: { Vector3 } = {}
			for _, pl in ipairs(Players:GetPlayers()) do
				local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") then
					table.insert(people, r.Position)
				end
			end
			for _, c in ipairs(cars) do
				if not c.m.Parent then
					continue
				end
				local wx = c.cx + c.x
				local lz = c.base.Position.Z
				local block = false
				for _, pp in ipairs(people) do
					local ahead = (pp.X - wx) * c.dir
					if ahead > 2 and ahead < 18 and math.abs(pp.Z - lz) < 5 then
						block = true
					end
				end
				local target = block and 0 or c.top
				c.spd += (target - c.spd) * math.clamp(dt * (block and 3.5 or 0.8), 0, 1)
				c.x += c.dir * c.spd * dt
				if c.x > c.spanR then
					c.x = -c.span
				elseif c.x < -c.span then
					c.x = c.spanR
				end
				c.m:PivotTo(CFrame.new(wx - c.base.Position.X, 0, 0) * c.base)
			end
		end
	end)
end)

------------------------------------------------------------------------
-- 동네 · 탁구장 안 글자 (간판 · 이름표 · 말풍선 · 점수판) 도 화면과 같은 글꼴로
--   기본 글꼴 (Gotham · Oswald · Arial · SourceSans) 만 바꾼다. 브랜드 고유 글꼴 (손글씨 · 네온 등) 은 그대로
------------------------------------------------------------------------
task.spawn(function()
	local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
	local BODY = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
	local heavyF = { [Enum.Font.GothamBlack] = true, [Enum.Font.Oswald] = true, [Enum.Font.ArialBold] = true, [Enum.Font.SourceSansBold] = true }
	local bodyF = { [Enum.Font.GothamBold] = true, [Enum.Font.Gotham] = true, [Enum.Font.GothamMedium] = true, [Enum.Font.Arial] = true, [Enum.Font.SourceSans] = true,
		[Enum.Font.SourceSansSemibold] = true, [Enum.Font.Legacy] = true }
	local function fix(o: Instance)
		if not (o:IsA("TextLabel") or o:IsA("TextButton")) then
			return
		end
		local t = o :: any
		local ok, f = pcall(function()
			return t.Font
		end)
		if not ok then
			return
		end
		if heavyF[f] then
			t.FontFace = HEAVY
		elseif bodyF[f] then
			-- 큰 글자 (TextScaled 간판) 는 굵게, 작은 글자 (이름표 · 말풍선) 는 본문 글꼴
			t.FontFace = (t.TextScaled and f == Enum.Font.GothamBold) and HEAVY or BODY
		end
	end
	local n = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		fix(d)
		n += 1
		if n % 3000 == 0 then
			task.wait()
		end
	end
	workspace.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			task.defer(fix, d)
		end
	end)
end)

------------------------------------------------------------------------
-- 오늘의 미션 카드 (왼쪽 버튼 아래). 경기 중엔 숨긴다
------------------------------------------------------------------------
task.spawn(function()
	local MUTED = Color3.fromRGB(170, 172, 182)
	local card = new("Frame", { Position = UDim2.new(0, 12, 0, 322), Size = UDim2.new(0, 236, 0, 104), BackgroundColor3 = DARK, BackgroundTransparency = 0.18, Parent = gui }, {
		new("UICorner", { CornerRadius = UDim.new(0, 10) }),
		new("UIStroke", { Color = GOLD, Transparency = 0.7, Thickness = 1 }),
	})
	label({ Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(1, -24, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, Text = "TODAY", Parent = card })
	local resetL = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.new(0, 120, 0, 16), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 11, TextColor3 = MUTED, Text = "", Parent = card })
	local rows = {}
	for i, ms in ipairs(Config.Missions) do
		local y = 30 + (i - 1) * 24
		local nm = label({ Position = UDim2.new(0, 12, 0, y), Size = UDim2.new(1, -90, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 12, Text = ms.name, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
		local val = label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, y), Size = UDim2.new(0, 76, 0, 14), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 12, TextColor3 = MUTED, Text = "", Parent = card })
		local bar = new("Frame", { Position = UDim2.new(0, 12, 0, y + 16), Size = UDim2.new(1, -24, 0, 3), BackgroundColor3 = Color3.fromRGB(60, 60, 66), BorderSizePixel = 0, Parent = card })
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = bar })
		rows[ms.id] = { nm = nm, val = val, fill = fill, ms = ms }
	end
	local function render()
		local m: any = me
		if not m then
			return
		end
		local today = os.date("!%Y%m%d")
		local fresh = m.dDay == today
		local prog = { win = fresh and m.dWin or 0, rally = fresh and m.dRally or 0, perfect = fresh and m.dPerf or 0 }
		local got = fresh and m.dGot or {}
		for id, r in pairs(rows) do
			local v = math.min(prog[id] or 0, r.ms.need)
			local done = got[id] == true
			r.val.Text = done and "완료" or string.format("%d/%d  💰%d", v, r.ms.need, r.ms.coins)
			r.val.TextColor3 = done and GOLD or MUTED
			r.nm.TextTransparency = done and 0.5 or 0
			r.fill.Size = UDim2.fromScale(v / r.ms.need, 1)
		end
	end
	StateEv.OnClientEvent:Connect(function()
		task.defer(render)
	end)
	render()
	while true do
		card.Visible = not board.Visible
		local t = os.time()
		local left = 86400 - t % 86400
		resetL.Text = string.format("새 미션까지 %d:%02d", left // 3600, (left % 3600) // 60)
		task.wait(1)
	end
end)

------------------------------------------------------------------------
-- 창이 열릴 때: 툭 튀어나오듯 (작게 → 살짝 크게 → 제자리). 화면 가운데 큰 창들 모두
------------------------------------------------------------------------
task.spawn(function()
	local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local openTI = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local function hook(f: Instance)
		if hooked[f] or not (f:IsA("Frame") or f:IsA("ScrollingFrame")) then
			return
		end
		hooked[f] = true
		local g = f :: GuiObject
		g:GetPropertyChangedSignal("Visible"):Connect(function()
			if not g.Visible then
				return
			end
			-- 크기: 화면 비율로 계산 (숨겨져 있던 창은 AbsoluteSize 가 아직 0 일 수 있다)
			local scr = gui.AbsoluteSize
			local w = math.max(g.AbsoluteSize.X, g.Size.X.Scale * scr.X + g.Size.X.Offset)
			local h = math.max(g.AbsoluteSize.Y, g.Size.Y.Scale * scr.Y + g.Size.Y.Offset)
			if w < 240 or h < 160 then
				return -- 작은 표시 (점수판 · 힌트) 는 그대로
			end
			local sc = g:FindFirstChild("OpenPop") :: UIScale?
			if not sc then
				if g:FindFirstChildOfClass("UIScale") then
					return -- 이미 크기 동작이 있는 창
				end
				local n = Instance.new("UIScale")
				n.Name = "OpenPop"
				n.Parent = g
				sc = n
			end
			local u = sc :: UIScale
			u.Scale = 0.9
			TweenService:Create(u, openTI, { Scale = 1 }):Play()
		end)
	end
	for _, c in ipairs(gui:GetChildren()) do
		hook(c)
	end
	gui.ChildAdded:Connect(hook)
end)

------------------------------------------------------------------------
-- 동네 카메라: 처음 들어올 때 · 경기가 끝나고 돌아올 때 적당히 떨어진 거리에서 시작
--   (가게 · 골목처럼 좁은 곳에선 벽이 비쳐 보여 카메라가 몸에 달라붙지 않는다: 프로젝트 설정 Invisicam)
------------------------------------------------------------------------
H.townZoom = function()
	task.spawn(function()
		local was = player.CameraMinZoomDistance
		player.CameraMinZoomDistance = 16
		task.wait(0.12)
		player.CameraMinZoomDistance = math.min(was, 6)
	end)
end
task.spawn(function()
	if not player.Character then
		player.CharacterAdded:Wait()
	end
	task.wait(0.5)
	H.townZoom()
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		H.townZoom()
	end)
end)

------------------------------------------------------------------------
-- 날아다니는 물체 찾기 (임시 점검용): 사람 · 공이 아닌데 빠르게 움직이는 부품 위에
--   빨간 글씨로 그 이름 (어디에 들어 있는지) 을 띄운다. 스크린샷으로 이름을 알려 주면 바로 고칠 수 있다
------------------------------------------------------------------------
task.spawn(function()
	task.wait(3)
	local last: { [BasePart]: Vector3 } = {}
	local tagged: { [BasePart]: boolean } = {}
	local nTag = 0
	local function skip(p: BasePart): boolean
		if p:IsDescendantOf(ballFolder) or p:FindFirstAncestor("Traffic") then
			return true -- 공 · 효과 · 길 위를 달리는 차는 원래 움직인다
		end
		local m = p:FindFirstAncestorOfClass("Model")
		while m do
			if m:FindFirstChildOfClass("Humanoid") then
				-- 사람 몸은 원래 움직인다. 다만 몸에서 멀리 떨어진 부품 (떨어져 나간 라켓 · 신발) 은 잡는다
				local root = m:FindFirstChild("HumanoidRootPart")
				return not (root and root:IsA("BasePart") and (p.Position - root.Position).Magnitude > 12)
			end
			m = m:FindFirstAncestorOfClass("Model")
		end
		return false
	end
	local function tag(p: BasePart, why: string)
		if tagged[p] or nTag >= 25 then
			return
		end
		tagged[p] = true
		nTag += 1
		local path = p.Name
		local q = p.Parent
		for _ = 1, 3 do
			if not q or q == workspace then
				break
			end
			path = q.Name .. "/" .. path
			q = q.Parent
		end
		local bb = new("BillboardGui", { Size = UDim2.fromOffset(260, 40), AlwaysOnTop = true, LightInfluence = 0, Adornee = p, Parent = player:WaitForChild("PlayerGui") })
		label({ Size = UDim2.fromScale(1, 1), Text = "⚠ " .. path .. "\n" .. why, TextColor3 = Color3.fromRGB(255, 70, 70), TextStrokeTransparency = 0, TextSize = 14, Font = Enum.Font.GothamBold, Parent = bb })
		warn("[날아다니는 물체]", p:GetFullName(), why, p.Position, p.Size, p.Anchored)
		task.delay(120, function()
			bb:Destroy()
			tagged[p] = nil
			nTag -= 1
		end)
	end
	while true do
		task.wait(0.5)
		local seen = 0
		local now: { [BasePart]: Vector3 } = {}
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				local pos = d.Position
				local pv = last[d]
				now[d] = pos
				if pv and not tagged[d] then
					local moved = (pos - pv).Magnitude
					local fast = not d.Anchored and d.AssemblyLinearVelocity.Magnitude > 25
					if (moved > 3 or fast) and not skip(d) then
						tag(d, string.format("%.0f칸 움직임%s", moved, d.Anchored and "" or " · 안 고정"))
					end
				end
				seen += 1
				if seen % 3000 == 0 then
					task.wait()
				end
			end
		end
		last = now -- 없어진 부품은 저절로 빠진다
	end
end)

------------------------------------------------------------------------
-- 🔍 이게 뭐야? (임시 점검용): 버튼을 켜고 떠다니는 물체를 누르면, 누른 곳에 가까운 물체 이름을 화면에 띄운다
--   (클릭이 안 닿는 장식도 찾는다: 화면에서 누른 방향과 가장 가까운 부품을 직접 고른다)
------------------------------------------------------------------------
do
	local on = false
	local whatInfo = label({ AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 12, 0, 150), Size = UDim2.new(0, 520, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, BackgroundTransparency = 0.15, BackgroundColor3 = Color3.fromRGB(20, 20, 26), TextColor3 = Color3.fromRGB(255, 235, 120),
		Visible = false, ZIndex = 60, Parent = gui })
	local btn: TextButton
	btn = button({ AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 12, 0, 104), Size = UDim2.new(0, 130, 0, 38), TextSize = 14, Text = "🔍 이게 뭐야?", ZIndex = 60, Parent = gui }, function()
		on = not on
		btn.Text = on and "🔍 눌러 보세요 (끄기)" or "🔍 이게 뭐야?"
		whatInfo.Visible = on
		whatInfo.Text = on and "  떠다니는 물체를 눌러 보세요. 이름이 여기 뜨면 스크린샷 보내 주세요" or ""
	end)
	local function pathOf(d: Instance): string
		local s = d.Name
		local q = d.Parent
		for _ = 1, 4 do
			if not q or q == workspace or q == game then
				break
			end
			s = q.Name .. " / " .. s
			q = q.Parent
		end
		return s
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if not on or processed then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local cam = workspace.CurrentCamera
		local ray = cam:ViewportPointToRay(input.Position.X, input.Position.Y)
		local o, dir = ray.Origin, ray.Direction.Unit
		local best: { { d: BasePart, s: number, t: number } } = {}
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and not d:IsA("Terrain") and d.Transparency < 0.95 then
				local rel = d.Position - o
				local t = rel:Dot(dir)
				if t > 0.5 and t < 250 then
					local perp = (rel - dir * t).Magnitude
					local half = math.min(d.Size.Magnitude / 2, 6)
					local s = math.max(0, perp - half) / t -- 누른 방향에서 벗어난 정도 (작을수록 가깝다)
					if s < 0.03 then
						table.insert(best, { d = d, s = s + t * 0.0004, t = t })
					end
				end
			end
			n += 1
			if n % 4000 == 0 then
				task.wait()
			end
		end
		table.sort(best, function(a, b)
			return a.s < b.s
		end)
		local lines = { "  누른 곳 근처 물체 (가까운 순):" }
		for i = 1, math.min(4, #best) do
			local d = best[i].d
			local v = d.Anchored and "고정" or string.format("안 고정, 속도 %.0f", d.AssemblyLinearVelocity.Magnitude)
			table.insert(lines, string.format("  %d. %s  [%s, %.1f×%.1f×%.1f, %s, %.0f칸 앞]", i, pathOf(d), d.ClassName, d.Size.X, d.Size.Y, d.Size.Z, v, best[i].t))
			warn("[이게 뭐야]", d:GetFullName(), d.ClassName, d.Size, d.Anchored, d.Position)
		end
		if #best == 0 then
			table.insert(lines, "  아무것도 못 찾았어요. 부품이 아닐 수도 있어요 (효과 · 글자)")
		end
		whatInfo.Text = table.concat(lines, "\n")
	end)
end
