-- 권왕: 화면 (체력·균형·내공 막대, 기술 칸, 창, 수련 놀이, 알림)
local UIB: any = {} -- 한 번만 부르는 큰 함수들 (맨 위 지역 변수 한도 200개 때문에 표에 담는다)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local UI = {}
UI.productRows = {} :: { any } -- 3.40판 개발자 상품 줄
UI.passArts = nil :: any -- 3.42판 상점 미리보기 (init.client가 넣는다)
UI.showcase = nil :: any -- 3.99.94판 기술 전시관 (init.client가 넣는다)
-- 3.42판 상점의 권법 게임패스 미리보기: 내 몸을 본뜬 모형에 그 권법 · 강화 단계의 꾸밈을 입혀 천천히 돌린다
UIB.showcases = {} :: { any }
function UIB.renderShowcase(sc: any, lv: number)
	sc.lv = lv
	for k, b in ipairs(sc.btns) do
		b.BackgroundColor3 = (({ 0, 5, 10, 15 })[k] == lv) and sc.sdef.color2:Lerp(Color3.new(0, 0, 0), 0.35) or Color3.fromRGB(40, 34, 50)
	end
	if sc.model then
		sc.model:Destroy()
		sc.model = nil
	end
	local char = game:GetService("Players").LocalPlayer.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		sc.note.Text = "캐릭터가 나오면 보여요"
		return
	end
	sc.note.Text = ""
	local was = char.Archivable
	char.Archivable = true
	local ok, m = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not m then
		return
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	m:PivotTo(CFrame.new())
	if UI.passArts then
		UI.passArts.preview(m, sc.sdef.id, lv)
	end
	m.Parent = sc.vp
	sc.model = m
	sc.base = m:GetPivot()
	sc.char = char
end
function UIB.styleShowcase(card: Frame, sdef: any, left: number)
	local vp = Instance.new("ViewportFrame")
	vp.Position = UDim2.new(0, 14, 0, 12)
	vp.Size = UDim2.new(0, left - 28, 0, 270)
	vp.BackgroundColor3 = Color3.fromRGB(14, 10, 22)
	vp.Ambient = Color3.fromRGB(160, 160, 180)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.5, -1, -0.7)
	vp.Parent = card
	local cr = Instance.new("UICorner")
	cr.CornerRadius = UDim.new(0, 12)
	cr.Parent = vp
	local st = Instance.new("UIStroke")
	st.Color = sdef.color2
	st.Thickness = 1.5
	st.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, 11.5), Vector3.new(0, 0.2, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	local note = Instance.new("TextLabel")
	note.BackgroundTransparency = 1
	note.Size = UDim2.fromScale(1, 1)
	note.Text = "캐릭터가 나오면 보여요"
	note.TextColor3 = Color3.fromRGB(200, 190, 210)
	note.Font = Enum.Font.GothamBold
	note.TextSize = 14
	note.Parent = vp
	local sc: any = { vp = vp, note = note, sdef = sdef, btns = {}, lv = 15 }
	local w = math.floor((left - 28 - 12) / 4)
	-- 3.100판: 강화가 없는 권법 (극 거신권) 은 강화 단추를 두지 않는다
	for k, lv in ipairs(sdef.enh and { 0, 5, 10, 15 } or {}) do
		local b = Instance.new("TextButton")
		b.Position = UDim2.new(0, 14 + (k - 1) * (w + 4), 0, 290)
		b.Size = UDim2.new(0, w, 0, 38)
		b.Text = "+" .. lv
		b.Font = Enum.Font.GothamBlack
		b.TextSize = 16
		b.TextColor3 = Color3.new(1, 1, 1)
		b.BackgroundColor3 = Color3.fromRGB(40, 34, 50)
		b.AutoButtonColor = true
		b.Parent = card
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = b
		b.MouseButton1Click:Connect(function()
			UIB.renderShowcase(sc, lv)
		end)
		table.insert(sc.btns, b)
	end
	-- 오른쪽 아래: 기술 · 강화 세기 · 장치
	local sk = {}
	for _, slot in ipairs({ "E", "R", "G", "X" }) do
		local m = sdef.skills and sdef.skills[slot]
		if m then
			table.insert(sk, string.format("<b>%s</b> %s: %s", slot, m.name, m.desc))
		end
	end
	local info = Instance.new("TextLabel")
	info.BackgroundTransparency = 1
	info.Position = UDim2.new(0, left, 0, 150)
	info.Size = UDim2.new(1, -left - 14, 0, 182)
	info.RichText = true
	info.TextWrapped = true
	info.TextXAlignment = Enum.TextXAlignment.Left
	info.TextYAlignment = Enum.TextYAlignment.Top
	info.Font = Enum.Font.Gotham
	info.TextSize = 13
	info.TextColor3 = Color3.fromRGB(230, 220, 205)
	if sdef.enh then
		info.Text = string.format('<font color="#FFD25A"><b>🔺 강화 +0 ×%.2f → +%d ×%.2f</b></font>  %s\n', Config.enhMult(sdef, 0), Config.ENH.max, Config.enhMult(sdef, Config.ENH.max), sdef.gimmick or "") .. table.concat(sk, "\n")
	else
		info.Text = string.format('<font color="#FFD25A"><b>%s 등급</b></font>  %s\n', sdef.grade or "", sdef.gimmick or "") .. table.concat(sk, "\n")
	end
	info.Parent = card
	table.insert(UIB.showcases, sc)
	-- 천천히 돈다 (상점이 보일 때만)
	game:GetService("RunService").RenderStepped:Connect(function()
		if not sc.model or not card.Parent then
			return
		end
		-- 상점 창 · 탭이 실제로 보일 때만 (조상 가운데 하나라도 감춰져 있으면 돌리지 않는다)
		local x: Instance? = vp
		while x and not x:IsA("ScreenGui") do
			if x:IsA("GuiObject") and not x.Visible then
				return
			end
			x = x.Parent
		end
		if x and (x :: ScreenGui).Enabled then
			sc.model:PivotTo(sc.base * CFrame.Angles(0, os.clock() * 0.7, 0))
		end
	end)
end
function UIB.refreshShowcase()
	local char = game:GetService("Players").LocalPlayer.Character
	for _, sc in ipairs(UIB.showcases) do
		if not sc.model or sc.char ~= char then
			UIB.renderShowcase(sc, sc.lv)
		end
	end
end

local player = Players.LocalPlayer
local Request: RemoteEvent

local C = {
	bg = Color3.fromRGB(22, 16, 14),
	panel = Color3.fromRGB(40, 28, 24),
	panel2 = Color3.fromRGB(64, 44, 34),
	line = Color3.fromRGB(190, 150, 90),
	gold = Color3.fromRGB(255, 210, 120),
	text = Color3.fromRGB(250, 240, 225),
	dim = Color3.fromRGB(200, 185, 165),
	red = Color3.fromRGB(220, 60, 50),
	hp = Color3.fromRGB(215, 50, 45),
	posture = Color3.fromRGB(255, 180, 60),
	chi = Color3.fromRGB(80, 170, 255),
	green = Color3.fromRGB(90, 200, 120),
}
UI.C = C
-- 3.11.2판: 대기실 미리보기 인형에 장신구를 입히는 함수 (init.client가 Sakura.preview를 넣는다)
UI.previewGear = (nil :: any)
UI.setLowGfx = (nil :: any) -- 3.18판: 가벼운 그래픽 켜고 끄기 (init에서 넣는다)
UI.isLowGfx = (nil :: any)

local function new(class: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end
local function corner(r: number?): UICorner
	return new("UICorner", { CornerRadius = UDim.new(0, r or 10) })
end
local function stroke(color: Color3?, t: number?): UIStroke
	return new("UIStroke", { Color = color or C.line, Thickness = t or 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function text(props: { [string]: any }): TextLabel
	local base = { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = C.text, TextSize = 16, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left }
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end
local function button(props: { [string]: any }, onClick: () -> ()): TextButton
	local base = { BackgroundColor3 = C.panel2, Font = Enum.Font.GothamBlack, TextColor3 = C.text, TextSize = 16, AutoButtonColor = true, Text = "" }
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = new("TextButton", base, { corner(8) })
	b.Activated:Connect(onClick)
	return b
end
UI.new, UI.corner, UI.stroke, UI.text, UI.button = new, corner, stroke, text, button

local gui: ScreenGui
local uiScale = 1
local windowScale = 1
-- (바깥 지역 변수가 200개 한도에 가까워 기기·터치 단추·메뉴 것은 한 표에) device: "pc" | "phone" | "tablet"
local V: any = { device = "pc", padScale = 1, mapScale = 1, hooks = {}, padBtns = {}, trainPad = nil, menuFrame = nil, menuToggle = nil, menuOpen = true }
-- 3.2.9판: 기기마다 다른 크기와 배치. 터치 기기는 화면 짧은 쪽이 600 미만이면 휴대폰, 아니면 태블릿 (아이패드)
function UIB.isTouch(): boolean
	return UserInputService.TouchEnabled and not (UserInputService.KeyboardEnabled and UserInputService.MouseEnabled)
end
function UI.device(): string
	return V.device
end

-- 화면 크기에 맞춘 확대. 게임 시작 직후엔 화면 크기가 1×1로 잡힐 때가 있어
-- (그때 재면 창이 안 보일 만큼 작아진다) 크기가 바뀔 때마다 다시 재고 너무 작으면 무시한다
local scales: { { s: UIScale, kind: string } } = {}
local function scaleFor(kind: string): number
	if kind == "window" then
		return windowScale
	elseif kind == "map" then
		return V.mapScale
	elseif kind == "pad" then
		return V.padScale
	end
	return uiScale
end
local function scaled(parent: Instance, kind: string?): UIScale
	local k = kind or "ui"
	local sc = Instance.new("UIScale")
	sc.Scale = scaleFor(k)
	sc.Parent = parent
	table.insert(scales, { s = sc, kind = k })
	return sc
end
local function measure()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if vp.X < 320 or vp.Y < 240 then
		vp = Vector2.new(1280, 720) -- 아직 화면이 안 잡혔다
	end
	V.device = UIB.isTouch() and (math.min(vp.X, vp.Y) < 600 and "phone" or "tablet") or "pc"
	if V.device == "phone" then
		-- 휴대폰: 글자·막대는 작게, 누르는 단추는 손가락 크기 (약 48pt)
		uiScale = math.clamp(vp.Y / 560, 0.6, 0.9)
		V.padScale = math.clamp(vp.Y / 430, 0.8, 1.05)
		windowScale = math.clamp(vp.Y / 580, 0.55, 0.9)
	elseif V.device == "tablet" then
		uiScale = math.clamp(vp.Y / 740, 0.9, 1.35)
		V.padScale = uiScale
		windowScale = math.clamp(math.min(uiScale, vp.Y * 0.9 / 600, vp.X * 0.95 / 900), 0.6, 1.4)
	else
		uiScale = math.clamp(vp.Y / 720, 0.75, 1.7)
		V.padScale = uiScale
		windowScale = math.clamp(math.min(uiScale, vp.Y * 0.9 / 600, vp.X * 0.95 / 900), 0.5, 1.7)
	end
	-- 큰 지도 (760)도 화면 높이를 넘지 않게
	V.mapScale = math.min(uiScale * 0.9, windowScale, vp.Y * 0.94 / 760)
	for _, e in ipairs(scales) do
		if e.s.Parent then
			e.s.Scale = scaleFor(e.kind)
		end
	end
	for _, f in ipairs(V.hooks) do
		f(vp)
	end
end

------------------------------------------------------------------------
-- 알림과 큰 글자
------------------------------------------------------------------------
local toastBox: Frame
-- 3.99.58판: 글자만 떠 있던 알림을 어두운 알약 모양 칸 위에 (살짝 떠오르며 나타나고 스르르 사라진다)
local toastSeq = 0
function UI.toast(msg: string)
	if not toastBox then
		return
	end
	toastSeq += 1
	local pill = new("Frame", { LayoutOrder = toastSeq, Size = UDim2.new(0, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(16, 11, 10), BackgroundTransparency = 1, Parent = toastBox }, {
		corner(17),
		new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
	})
	local edge = new("UIStroke", { Color = C.gold, Thickness = 1, Transparency = 1, Parent = pill })
	local l = text({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = msg, TextSize = 19, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.7, TextTransparency = 1, Parent = pill })
	local inT = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(pill, inT, { BackgroundTransparency = 0.3 }):Play()
	TweenService:Create(edge, inT, { Transparency = 0.75 }):Play()
	TweenService:Create(l, inT, { TextTransparency = 0 }):Play()
	task.delay(3, function()
		if not pill.Parent then
			return
		end
		local outT = TweenInfo.new(0.4)
		TweenService:Create(pill, outT, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(edge, outT, { Transparency = 1 }):Play()
		TweenService:Create(l, outT, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.45, function()
			pill:Destroy()
		end)
	end)
	local pills = {}
	for _, k in ipairs(toastBox:GetChildren()) do
		if k:IsA("Frame") then
			table.insert(pills, k)
		end
	end
	for i = 1, #pills - 6 do
		pills[i]:Destroy()
	end
end

-- 알림 띠는 겹치지 않게 칸마다 아래로 쌓는다 (칸이 다 차면 가장 오래된 것을 치우고 그 칸을 쓴다)
local bannerSlots: { { frame: Frame, born: number }? } = {}
local BANNER_SLOTS = 3
function UI.banner(title: string, sub: string?, color: Color3?)
	local slot = 0
	for i = 1, BANNER_SLOTS do
		if not bannerSlots[i] then
			slot = i
			break
		end
	end
	if slot == 0 then
		slot = 1
		for i = 2, BANNER_SLOTS do
			local a, b = bannerSlots[i], bannerSlots[slot]
			if a and b and a.born < b.born then
				slot = i
			end
		end
		local old = bannerSlots[slot]
		if old then
			old.frame:Destroy()
		end
	end
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.2, (slot - 1) * 128 * uiScale), Size = UDim2.new(0, 760, 0, 110), BackgroundTransparency = 1, ZIndex = 20, Parent = gui })
	bannerSlots[slot] = { frame = f, born = os.clock() }
	-- 3.99.58판: 크게 튀어 오르던 것을 가라앉혔다 (살짝 커졌다 제자리로, 글자는 스며 나오고 아래에 가는 빛줄 하나)
	local sc = new("UIScale", { Scale = uiScale * 1.08, Parent = f })
	local c0 = color or C.gold
	local t = text({ Size = UDim2.new(1, 0, 0, 60), Text = title, TextSize = 44, Font = Enum.Font.GothamBlack, TextColor3 = c0, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.35, TextTransparency = 1, Parent = f })
	local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 62), Size = UDim2.new(0, 0, 0, 1), BackgroundColor3 = c0, BorderSizePixel = 0, Parent = f })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = line })
	local s = text({ Position = UDim2.new(0, 0, 0, 68), Size = UDim2.new(1, 0, 0, 32), Text = sub or "", TextSize = 20, Font = Enum.Font.GothamMedium, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.6, TextTransparency = 1, Parent = f })
	local inT = TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(sc, inT, { Scale = uiScale }):Play()
	TweenService:Create(t, inT, { TextTransparency = 0 }):Play()
	TweenService:Create(s, inT, { TextTransparency = 0.05 }):Play()
	TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.new(0.6, 0, 0, 1) }):Play()
	task.delay(2.2, function()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(line, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		task.delay(0.45, function()
			local cur = bannerSlots[slot]
			if cur and cur.frame == f then
				bannerSlots[slot] = nil
			end
			f:Destroy()
		end)
	end)
end

-- 화면 번쩍임
local flash: Frame
function UI.flash(color: Color3, strength: number)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 1 - math.clamp(strength, 0, 0.7)
	TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
end

-- 오의: 위아래 검은 띠와 기술 이름
local bars: { Frame } = {}
-- 오의 화면 연출 (3.99.54판 다시): 화면 전체 색 번쩍임 · 두꺼운 테두리 · 집중선을 걷어 냈다.
--   한순간 어둡게 가라앉았다가, 권법 빛깔의 가는 빛줄기 하나가 화면을 가로로 베고 지나간다
function UI.ultFrame(color: Color3, color2: Color3)
	local layer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 35, Active = false, Parent = gui })
	local dip = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 35, Parent = layer })
	TweenService:Create(dip, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	-- 가로 빛줄기: 가운데가 밝고 양끝이 사라진다. 왼쪽에서 오른쪽으로 빠르게 그어진다
	local slash = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(-0.1, 0.5), Size = UDim2.new(0, 0, 0, 2), Rotation = -3, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 36, Parent = layer })
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, color2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.1), NumberSequenceKeypoint.new(0.65, 0.1), NumberSequenceKeypoint.new(1, 1) }), Parent = slash })
	TweenService:Create(slash, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.new(1.2, 0, 0, 2) }):Play()
	task.delay(0.22, function()
		TweenService:Create(slash, TweenInfo.new(0.35), { Size = UDim2.new(1.2, 0, 0, 0), BackgroundTransparency = 1 }):Play()
	end)
	task.delay(0.65, function()
		layer:Destroy()
	end)
end

-- 3.99.54판 오의 이름: 튀어 오르는 굵은 배너 대신, 화면 아래쪽 3분의 1에 영화 자막처럼.
--   작은 글자 ('오의' · '초 오의') 위에 큰 붓글씨체 이름이 옆으로 살짝 밀려 들어오고, 그 아래 가는 빛줄 하나
function UI.ultTitle(label: string, name: string, color: Color3, dur: number)
	for _, b in ipairs(bars) do
		TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(1, 0, 0.07, 0) }):Play()
	end
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromScale(0.6, 0.16), BackgroundTransparency = 1, ZIndex = 37, Parent = gui })
	local small = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 0.22), Font = Enum.Font.GothamMedium, TextScaled = true, Text = label,
		TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.45), TextTransparency = 1, ZIndex = 37, Parent = holder })
	local big = new("TextLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -40, 0.24, 0), Size = UDim2.fromScale(1, 0.62), Font = Enum.Font.Antique, TextScaled = true, Text = name,
		TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = 1, TextTransparency = 1, ZIndex = 37, Parent = holder })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), color:Lerp(Color3.new(1, 1, 1), 0.35)), Parent = big })
	local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.new(0, 0, 0, 1), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 37, Parent = holder })
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Parent = line })
	local ease = TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	TweenService:Create(small, ease, { TextTransparency = 0.1 }):Play()
	TweenService:Create(big, ease, { Position = UDim2.new(0.5, 0, 0.24, 0), TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
	TweenService:Create(line, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = UDim2.new(0.7, 0, 0, 1) }):Play()
	local hold = math.max(1.2, math.min(dur, 2.4))
	task.delay(hold, function()
		local out = TweenInfo.new(0.4)
		TweenService:Create(small, out, { TextTransparency = 1 }):Play()
		TweenService:Create(big, out, { Position = UDim2.new(0.5, 30, 0.24, 0), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(line, out, { BackgroundTransparency = 1 }):Play()
		for _, b in ipairs(bars) do
			TweenService:Create(b, TweenInfo.new(0.35), { Size = UDim2.new(1, 0, 0, 0) }):Play()
		end
		task.delay(0.45, function()
			holder:Destroy()
		end)
	end)
end

-- 3.27.2판 신 등급: 금빛 · 흰빛 · 하늘빛이 흘러가는 빛 띠 (글자·테두리·줄에 입힌다)
UI.godSeq = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 205, 90)),
	ColorSequenceKeypoint.new(0.35, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(0.65, Color3.fromRGB(160, 215, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 205, 90)),
})
function UI.shimmer(inst: Instance, period: number?)
	local g = Instance.new("UIGradient")
	g.Color = UI.godSeq
	g.Offset = Vector2.new(-1, 0)
	g.Parent = inst
	TweenService:Create(g, TweenInfo.new(period or 2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, false), { Offset = Vector2.new(1, 0) }):Play()
end
-- 글자마다 빛깔이 다른 글 (RichText): 금 → 흰 → 하늘 → 금
function UI.godText(str: string): string
	local out = {}
	local chars = {}
	for _, cp in utf8.codes(str) do
		table.insert(chars, utf8.char(cp))
	end
	local n = #chars
	for i, ch in ipairs(chars) do
		local u = (i - 1) / math.max(1, n - 1)
		local c = UI.godSeq.Keypoints[1].Value
		for k = 1, #UI.godSeq.Keypoints - 1 do
			local a, b = UI.godSeq.Keypoints[k], UI.godSeq.Keypoints[k + 1]
			if u >= a.Time and u <= b.Time then
				c = a.Value:Lerp(b.Value, (u - a.Time) / math.max(1e-4, b.Time - a.Time))
			end
		end
		table.insert(out, string.format('<font color="#%02X%02X%02X">%s</font>', math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255), ch))
	end
	return table.concat(out)
end

function UI.cinematic(name: string, color: Color3, dur: number)
	for _, b in ipairs(bars) do
		TweenService:Create(b, TweenInfo.new(0.2), { Size = UDim2.new(1, 0, 0.1, 0) }):Play()
	end
	UI.banner("오의 · " .. name, nil, color)
	task.delay(dur, function()
		for _, b in ipairs(bars) do
			TweenService:Create(b, TweenInfo.new(0.3), { Size = UDim2.new(1, 0, 0, 0) }):Play()
		end
	end)
end

------------------------------------------------------------------------
-- 내 막대 (아래 가운데)
------------------------------------------------------------------------
local HUD: any = {}

-- 위가 밝고 아래가 어두운 빛 (막대·칸에 입힌다)
local function sheen(parent: Instance, top: number?, bottom: number?)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(Color3.new(1, 1, 1), 0), Color3.fromRGB(150, 150, 150)), Transparency = NumberSequence.new(top or 0, bottom or 0), Parent = parent })
end
UI.sheen = sheen
local meterTrails: { [Frame]: Frame } = {}
local function meter(parent: Instance, pos: UDim2, size: UDim2, color: Color3, label: string): (Frame, TextLabel)
	local back = new("Frame", { Position = pos, Size = size, BackgroundColor3 = Color3.fromRGB(16, 11, 10), BackgroundTransparency = 0.1, Parent = parent }, { corner(6), stroke(Color3.fromRGB(150, 115, 70), 1.4) })
	-- 깎인 만큼 잠깐 남는 흰 띠 (맞은 양이 보인다)
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 240, 220), BackgroundTransparency = 0.25, Parent = back }, { corner(6) })
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, ZIndex = 2, Parent = back }, { corner(6) })
	sheen(fill)
	meterTrails[fill] = trail
	local l = text({ Size = UDim2.fromScale(1, 1), Text = label, TextSize = 16, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, ZIndex = 3, Parent = back })
	return fill, l
end
-- 흰 띠가 천천히 따라 내려온다
local function trailTo(fill: Frame, r: number)
	fill.Size = UDim2.fromScale(r, 1)
	local trail = meterTrails[fill]
	if trail then
		local cur = trail.Size.X.Scale
		trail.Size = UDim2.fromScale(r > cur and r or cur + (r - cur) * 0.06, 1)
	end
end

function UIB.buildHud()
	local hud = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 660, 0, 176), BackgroundTransparency = 1, Parent = gui })
	scaled(hud)
	HUD.root = hud
	-- 막대 뒤의 어두운 판과 금빛 테
	local plate = new("Frame", { Position = UDim2.new(0, -14, 0, 48), Size = UDim2.new(1, 28, 0, 76), BackgroundColor3 = Color3.fromRGB(14, 10, 9), BackgroundTransparency = 0.35, ZIndex = 0, Parent = hud }, { corner(12), stroke(Color3.fromRGB(150, 115, 70), 1) })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.2, 0.6), Parent = plate })
	HUD.style = text({ Size = UDim2.new(1, 0, 0, 28), TextSize = 22, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, Parent = hud })
	HUD.stacks = text({ Position = UDim2.new(0, 0, 0, 27), Size = UDim2.new(1, 0, 0, 22), TextSize = 18, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, Parent = hud })
	-- 균형: 가운데에서 양옆으로 차오른다 (꽉 차면 파훼)
	local pBack = new("Frame", { Position = UDim2.new(0.15, 0, 0, 54), Size = UDim2.new(0.7, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(20, 14, 12), BackgroundTransparency = 0.3, Parent = hud }, { corner(5) })
	HUD.posture = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.posture, Parent = pBack }, { corner(5) })
	HUD.hp, HUD.hpText = meter(hud, UDim2.new(0, 0, 0, 72), UDim2.new(1, 0, 0, 26), C.hp, "")
	HUD.chi, HUD.chiText = meter(hud, UDim2.new(0.15, 0, 0, 102), UDim2.new(0.7, 0, 0, 16), C.chi, "")
	-- 기술 칸
	local row = new("Frame", { Position = UDim2.new(0, 0, 0, 124), Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Parent = hud }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6) }),
	})
	HUD.row = row
	HUD.slots = {}
	for _, s in ipairs({ { "M1", "클릭" }, { "H", "Z 강타" }, { "E", "E" }, { "R", "R" }, { "G", "G 오의" }, { "X", "X 초 오의" }, { "Q", "Q 대시" }, { "F", "F 막기" }, { "P", "H 약" } }) do
		local cell = new("Frame", { Size = UDim2.new(0, 76, 1, 0), BackgroundColor3 = C.panel, BackgroundTransparency = 0.1, Parent = row }, { corner(8) })
		local st = stroke(C.line, 1.2)
		st.Parent = cell
		sheen(cell, 0, 0)
		-- 위의 빛깔 띠 (쓰는 권법의 빛)
		local stripe = new("Frame", { Size = UDim2.new(1, -8, 0, 3), Position = UDim2.new(0, 4, 0, 2), BackgroundColor3 = C.gold, BorderSizePixel = 0, ZIndex = 3, Parent = cell }, { corner(2) })
		local name = text({ Size = UDim2.new(1, -4, 0.62, 0), Position = UDim2.new(0, 2, 0, 2), TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = cell })
		name.TextWrapped = false
		name.TextScaled = true
		new("UITextSizeConstraint", { MaxTextSize = 14, MinTextSize = 8, Parent = name })
		local key = text({ Position = UDim2.new(0, 0, 0.6, 0), Size = UDim2.new(1, 0, 0.4, 0), Text = s[2], TextSize = 12, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, Parent = cell })
		local cd = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, ZIndex = 4, Parent = cell }, { corner(8) })
		local _ = key
		HUD.slots[s[1]] = { cell = cell, name = name, cd = cd, stripe = stripe, stroke = st }
	end
end

-- 매 순간 내 막대
function UI.bars(hp: number, maxHp: number, posture: number, postureMax: number, chi: number, chiMax: number?)
	if not HUD.hp then
		return
	end
	trailTo(HUD.hp, math.clamp(hp / math.max(1, maxHp), 0, 1))
	HUD.hpText.Text = string.format("❤ %d / %d", math.floor(hp), maxHp)
	local pr = math.clamp(posture / math.max(1, postureMax), 0, 1)
	HUD.posture.Size = UDim2.fromScale(pr, 1)
	HUD.posture.BackgroundColor3 = pr > 0.75 and C.red or C.posture
	local cm = chiMax or Config.CHI_MAX
	HUD.chi.Size = UDim2.fromScale(math.clamp(chi / cm, 0, 1), 1)
	HUD.chiText.Text = string.format("🌀 내공 %d / %d", math.floor(chi), cm)
end

-- 기술 칸 (이름, 잠김, 대기 시간 비율)
function UI.slots(info: { [string]: { name: string, locked: boolean?, cd: number? } })
	if not HUD.slots then
		return
	end
	-- 3.2.9판: 터치 단추에도 잠김·대기를 보인다 (기술 칸은 터치 기기에서 숨긴다)
	for key, pb in pairs(V.padBtns) do
		local i = info[key]
		if key == "X" then
			pb.b.Visible = i ~= nil
		end
		if i then
			local cdr = math.clamp(i.cd or 0, 0, 1)
			local ready = not i.locked and cdr <= 0
			pb.b.Text = i.locked and "🔒" or pb.label
			pb.b.BackgroundTransparency = ready and 0.15 or 0.62
			pb.b.TextTransparency = ready and 0 or 0.35
			pb.st.Color = (ready and HUD.styleColor) or Color3.fromRGB(255, 255, 255)
			pb.st.Transparency = ready and 0 or 0.6
		end
	end
	for key, s in pairs(HUD.slots) do
		local i = info[key]
		-- 초 오의 칸은 초월 권법일 때만
		if key == "X" then
			s.cell.Visible = i ~= nil
		end
		if i then
			s.name.Text = (i.locked and "🔒 " or "") .. i.name
			s.name.TextColor3 = i.locked and C.dim or C.text
			local cdr = math.clamp(i.cd or 0, 0, 1)
			s.cd.Size = UDim2.fromScale(1, cdr)
			-- 쓸 수 있는 기술은 테가 권법 빛으로 빛난다
			if s.stripe and HUD.styleColor then
				s.stripe.BackgroundColor3 = HUD.styleColor
				s.stroke.Color = (cdr <= 0 and not i.locked and (key == "E" or key == "R" or key == "G" or key == "X")) and HUD.styleColor or C.line
				s.stroke.Thickness = (cdr <= 0 and not i.locked and (key == "G" or key == "X")) and (key == "X" and 3.5 or 2.5) or 1.2
			end
		end
	end
end

function UI.styleLine(t: string, color: Color3, stacks: string)
	if HUD.style then
		HUD.style.Text = t
		HUD.style.TextColor3 = color
		HUD.styleColor = color
		HUD.stacks.Text = stacks
	end
end

------------------------------------------------------------------------
-- 보스 막대 (위 가운데)
------------------------------------------------------------------------
local bossFrame: Frame
local bossFill: Frame
local bossPosture: Frame
local bossName: TextLabel
local bossSub: TextLabel
local bossHpText: TextLabel
local bossModel: Model? = nil
function UI.setBoss(model: Model?)
	bossModel = model
	bossFrame.Visible = model ~= nil
	if model then
		local label = model:GetAttribute("Label")
		bossName.Text = "👹 " .. (type(label) == "string" and label or "보스")
		UI.bossPhase(tonumber(model:GetAttribute("BossPhase")) or 1)
		-- 힘을 끌어올리면 막대의 전투력도 바뀐다
		model:GetAttributeChangedSignal("Power"):Connect(function()
			if bossModel == model then
				UI.bossPhase(tonumber(model:GetAttribute("BossPhase")) or 1)
			end
		end)
	end
end
function UI.bossPhase(ph: number)
	if bossSub and bossModel then
		local lv = bossModel:GetAttribute("Level")
		local power = bossModel:GetAttribute("Power")
		bossSub.Text = string.format("Lv.%s  ·  %d단계 / 3  ·  ⚔ 전투력 %s", tostring(lv or "?"), ph, Config.formatNumber(tonumber(power) or 0))
		bossSub.TextColor3 = ph >= 3 and Color3.fromRGB(255, 90, 70) or (ph == 2 and Color3.fromRGB(255, 170, 90) or C.dim)
	end
end

------------------------------------------------------------------------
-- 적 머리 위 이름표 (이름, 체력, 균형)
------------------------------------------------------------------------
-- 3.23.3판: 이름표가 서로 겹치면 (몹이 뭉쳐 있을 때) 가까운 것부터 두고 겹치는 먼 것은 한 칸씩 위로 올린다
local enemyTags: { { bb: BillboardGui, head: BasePart } } = {}
local tagLoop = false
function UIB.startTagLoop()
	if tagLoop then
		return
	end
	tagLoop = true
	task.spawn(function()
		while true do
			task.wait(0.1)
			local cam = workspace.CurrentCamera
			if cam and #enemyTags > 0 then
				local list: { { bb: BillboardGui, x: number, y: number, d: number } } = {}
				for i = #enemyTags, 1, -1 do
					local t = enemyTags[i]
					if not t.bb.Parent or not t.head.Parent then
						table.remove(enemyTags, i)
					else
						local v, on = cam:WorldToViewportPoint(t.head.Position + Vector3.new(0, 3.2, 0))
						if on then
							table.insert(list, { bb = t.bb, x = v.X, y = v.Y, d = v.Z })
						elseif t.bb.SizeOffset.Y ~= 0 then
							t.bb.SizeOffset = Vector2.zero
						end
					end
				end
				table.sort(list, function(a, b)
					return a.d < b.d
				end)
				local placed: { { number } } = {}
				for _, t in ipairs(list) do
					local w = t.bb.Size.X.Offset * 0.8
					local h = 70
					local shift = 0
					for _ = 1, 4 do
						local yy = t.y - shift * h
						local hit = false
						for _, q in ipairs(placed) do
							if math.abs(t.x - q[1]) < (w + q[3]) / 2 and math.abs(yy - q[2]) < h then
								hit = true
								break
							end
						end
						if not hit then
							break
						end
						shift += 1
					end
					if t.bb.SizeOffset.Y ~= -shift then
						t.bb.SizeOffset = Vector2.new(0, -shift)
					end
					table.insert(placed, { t.x, t.y - shift * h, w })
				end
			end
		end
	end)
end
function UI.enemyTag(model: Model)
	local head = model:WaitForChild("Head", 5)
	if not head or not head:IsA("BasePart") or head:FindFirstChild("EnemyTag") then
		return
	end
	local isBoss = model:GetAttribute("Boss") == true
	local w = isBoss and 300 or 230
	local bb = new("BillboardGui", { Name = "EnemyTag", Size = UDim2.new(0, w, 0, 76), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = isBoss and 200 or 130, Parent = head })
	table.insert(enemyTags, { bb = bb, head = head })
	UIB.startTagLoop()
	-- 3.24판: 어두운 지옥에서 형체가 뭉개지지 않게, 지옥의 주인에게는 밝은 윤곽선을 두른다
	if isBoss and Config.inHell(head.Position) and not model:FindFirstChild("KwonOutline") then
		local hl = Instance.new("Highlight")
		hl.Name = "KwonOutline"
		hl.FillTransparency = 1
		hl.OutlineColor = Color3.fromRGB(255, 120, 90)
		hl.OutlineTransparency = 0.25
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = model
		hl.Parent = model
	end
	local label = model:GetAttribute("Label")
	local lv = model:GetAttribute("Level")
	local lvText = type(lv) == "number" and string.format("Lv.%d ", lv) or ""
	local name = text({ Size = UDim2.new(1, 0, 0, 26), Text = (isBoss and "👹 " or "⚔ ") .. lvText .. (type(label) == "string" and label or "적"), TextSize = isBoss and 23 or 20, Font = Enum.Font.GothamBlack, TextColor3 = isBoss and C.gold or (type(lv) == "number" and lv >= 7 and Color3.fromRGB(255, 110, 90) or Color3.fromRGB(255, 200, 190)), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.1, Parent = bb })
	local _ = name
	local back = new("Frame", { Position = UDim2.new(0, 0, 0, 29), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(20, 10, 10), Parent = bb }, { corner(4), stroke(Color3.fromRGB(0, 0, 0), 1) })
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.hp, Parent = back }, { corner(4) })
	local pback = new("Frame", { Position = UDim2.new(0.15, 0, 0, 45), Size = UDim2.new(0.7, 0, 0, 7), BackgroundColor3 = Color3.fromRGB(20, 10, 10), BackgroundTransparency = 0.3, Parent = bb }, { corner(3) })
	local pfill = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.posture, Parent = pback }, { corner(3) })
	-- 전투력 견주기: 차이가 크면 그 적의 공격은 나에게 통하지 않는다
	local powerLabel = text({ Position = UDim2.new(0, 0, 0, 55), Size = UDim2.new(1, 0, 0, 20), TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, Parent = bb })
	local function refreshPower()
		-- 3.19.6판 반격 코너의 흘리기 사범
		if model:GetAttribute("Practice") == true then
			powerLabel.Text = "🛡 흘리기 연습 · 피해 없음 · 흘린 횟수 " .. Config.formatNumber(tonumber(model:GetAttribute("Parries")) or 0)
			powerLabel.TextColor3 = Color3.fromRGB(170, 210, 255)
			return
		end
		if model:GetAttribute("Dummy") == true then
			local dps = tonumber(model:GetAttribute("Dps")) or 0
			local best = tonumber(model:GetAttribute("Best")) or 0
			powerLabel.Text = "🎯 초당 피해 " .. Config.formatNumber(dps) .. " · 가장 센 한 방 " .. Config.formatNumber(best)
			powerLabel.TextColor3 = Color3.fromRGB(255, 225, 150)
			return
		end
		local ep = model:GetAttribute("Power")
		local char = player.Character
		local mp = char and char:GetAttribute("Power")
		if type(ep) ~= "number" then
			powerLabel.Text = ""
			return
		end
		local tagText, col = "", Color3.fromRGB(230, 220, 200)
		if type(mp) == "number" then
			local r = mp / math.max(1, ep)
			local G = Config.POWER_GAP
			if r >= G.immune and model:GetAttribute("Boss") ~= true then
				tagText, col = " · 호신강기 (통하지 않음)", Color3.fromRGB(150, 150, 150)
			elseif r >= G.steady then
				tagText, col = " · 한참 약함", Color3.fromRGB(170, 200, 170)
			elseif r >= G.soft then
				tagText, col = " · 약함", Color3.fromRGB(180, 230, 180)
			elseif r >= 0.8 then
				tagText, col = " · 비슷", Color3.fromRGB(255, 230, 160)
			elseif r >= 0.5 then
				tagText, col = " · 강함", Color3.fromRGB(255, 150, 100)
			else
				tagText, col = " · 아주 강함", Color3.fromRGB(255, 80, 70)
			end
		end
		powerLabel.Text = "⚔ 전투력 " .. Config.formatNumber(ep) .. tagText
		powerLabel.TextColor3 = col
	end
	refreshPower()
	model:GetAttributeChangedSignal("Power"):Connect(refreshPower)
	model:GetAttributeChangedSignal("Dps"):Connect(refreshPower)
	model:GetAttributeChangedSignal("Parries"):Connect(refreshPower)
	-- 내 전투력이 바뀌면 다시 견준다 (적이 사라지면 그만)
	task.spawn(function()
		while true do
			task.wait(2)
			if not model.Parent or not bb.Parent then
				break
			end
			if not pcall(refreshPower) then
				break
			end
		end
	end)
	local function refresh()
		local hp = model:GetAttribute("Hp")
		local mx = model:GetAttribute("MaxHp")
		local po = model:GetAttribute("Posture")
		local pm = model:GetAttribute("PostureMax")
		if type(hp) == "number" and type(mx) == "number" then
			fill.Size = UDim2.fromScale(math.clamp(hp / math.max(1, mx), 0, 1), 1)
		end
		if type(po) == "number" and type(pm) == "number" then
			local r = math.clamp(po / math.max(1, pm), 0, 1)
			pfill.Size = UDim2.fromScale(r, 1)
			pfill.BackgroundColor3 = r > 0.75 and C.red or C.posture
		end
		bb.Enabled = model:GetAttribute("Dead") ~= true
	end
	refresh()
	model:GetAttributeChangedSignal("Hp"):Connect(refresh)
	model:GetAttributeChangedSignal("Posture"):Connect(refresh)
	model:GetAttributeChangedSignal("Dead"):Connect(refresh)
end

------------------------------------------------------------------------
-- 창
------------------------------------------------------------------------
local window: Frame
local windowTitle: TextLabel
local pages: { [string]: Frame } = {}
local refreshers: { [string]: (boolean?) -> () } = {}
local current = ""
local state: any = nil
local TITLES = { styles = "🥋 권법", stats = "📊 능력치와 경지", shop = "🧪 만물상", help = "📜 도움말", test = "🧪 테스트", manuals = "📜 심법 (내공 수련서)", skyshop = "💠 천상 상점", forge = "⚒ 권법 제작소", disciple = "🧑‍🎓 문하생", manuscripts = "📜 무공 비급", donate = "💝 후원", ach = "🏆 업적과 칭호", dex = "📖 도감" }

local function makePage(name: string): Frame
	local f = new("Frame", { Position = UDim2.new(0, 16, 0, 56), Size = UDim2.new(1, -32, 1, -68), BackgroundTransparency = 1, Visible = false, Parent = window })
	pages[name] = f
	return f
end

local function scroller(parent: Instance, size: UDim2, pos: UDim2?): ScrollingFrame
	return new("ScrollingFrame", { Position = pos or UDim2.new(), Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = C.line, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = parent })
end

local pageOpt: any = nil
function UI.openPage(name: string, opt: any?)
	-- 3.99.98판: 싸우는 중에는 만물상 창을 열지 못한다 (사는 것은 서버가 이미 막는다)
	if name == "shop" then
		local ch = Players.LocalPlayer.Character
		if ch and ch:GetAttribute("InCombat") == true then
			UI.toast("⚔ 싸우는 중에는 만물상을 열 수 없어요")
			return
		end
	end
	pageOpt = opt
	if window.Visible and current == name and not opt then
		window.Visible = false
		return
	end
	current = name
	for n, f in pairs(pages) do
		f.Visible = n == name
	end
	windowTitle.Text = TITLES[name] or name
	window.Visible = true
	local r = refreshers[name]
	if r then
		r(true)
	end
end

function UI.closeShopIfOpen()
	if window.Visible and current == "shop" then
		window.Visible = false
		UI.toast("⚔ 싸움이 시작되어 만물상을 닫았어요")
	end
end
function UI.closeWindow()
	window.Visible = false
end

function UI.windowOpen(): boolean
	return window.Visible
end

-- 내 몸이 지금 어디 있나
local function myPos(): Vector3?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return (root and root:IsA("BasePart")) and root.Position or nil
end

-- 여기서 그곳까지 방향 (북 = -Z)과 거리
local DIRS = { "북", "북동", "동", "남동", "남", "남서", "서", "북서" }
local function bearing(from: Vector3, to: Vector3): (string, number)
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local ang = math.deg(math.atan2(d.X, -d.Z)) % 360
	return DIRS[math.floor((ang + 22.5) / 45) % 8 + 1], d.Magnitude
end
UI.bearing = bearing

local function nearMaster(id: string): boolean
	local m = Config.MASTERS[id]
	local pos = myPos()
	if not m or not pos then
		return false
	end
	return Vector3.new(pos.X - m.at.X, 0, pos.Z - m.at.Z).Magnitude <= Config.MASTER_RANGE
end

function UIB.buildStyles()
	local page = makePage("styles")
	local list = scroller(page, UDim2.new(0.4, -8, 1, 0))
	-- 3.19판: 등급 순으로 (상급 → 전설 → 신화 → 태초 → 지존 → 윤회 → 초월 → 권왕 → 극), 등급마다 머리글
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local detail = new("Frame", { Position = UDim2.new(0.4, 4, 0, 0), Size = UDim2.new(0.6, -4, 1, 0), BackgroundColor3 = C.panel, Parent = page }, { corner(12), stroke(C.line, 1.5) })
	local dTitle = text({ Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -28, 0, 36), TextSize = 28, Font = Enum.Font.GothamBlack, Parent = detail })
	local dHanja = text({ Position = UDim2.new(0, 14, 0, 44), Size = UDim2.new(1, -28, 0, 22), TextSize = 17, TextColor3 = C.dim, Parent = detail })
	local dMaster = text({ Position = UDim2.new(0, 14, 0, 68), Size = UDim2.new(1, -28, 0, 24), TextSize = 17, TextColor3 = C.gold, RichText = true, Parent = detail })
	local bodyScroll = scroller(detail, UDim2.new(1, -20, 1, -170), UDim2.new(0, 14, 0, 96))
	-- 3.99.31판: 무공 비급 창 (찢어진 비급을 모아 해독한다)
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.new(0, 104, 0, 32), Text = "📜 비급", TextSize = 16, BackgroundColor3 = Color3.fromRGB(120, 90, 50), Parent = detail }, function()
		UI.openPage("manuscripts")
	end)
	local dBody = text({ Size = UDim2.new(1, -12, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 17, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = bodyScroll })
	local selected = Config.Styles[1].id
	local action = "learn"
	local dBtn = button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(0.62, -20, 0, 56), TextSize = 21, BackgroundColor3 = C.red, Parent = detail }, function()
		if action == "learn" then
			Request:FireServer("learn", selected)
		elseif action == "break" then
			Request:FireServer("breakthrough", selected)
		elseif action == "enhance" then
			Request:FireServer("enhance", selected)
		elseif action == "passShop" then
			window.Visible = false
			UI.openPage("shop", { tab = "premium" })
		elseif action == "awaken" then
			Request:FireServer("awaken", selected)
			window.Visible = false
		elseif action == "guide" then
			UI.setGuide(selected)
			window.Visible = false
		end
	end)
	local guideBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.new(0.38, -14, 0, 56), Text = "📍 길 안내", TextSize = 20, BackgroundColor3 = C.panel2, Parent = detail }, function()
		if state and state.found and state.found[selected] then
			UI.setGuide(selected)
			window.Visible = false
		end
	end)
	local cards: { [string]: TextButton } = {}
	local function show(id: string)
		selected = id
		local s = Config.STYLE_BY_ID[id]
		local owned = state and table.find(state.styles, id) ~= nil
		local found = state and state.found and state.found[id]
		local passed = state and state.trials and state.trials[id]
		local ups = (state and state.gradeUp and state.gradeUp[id]) or 0
		local gradeNow = Config.styleGrade(s, ups)
		local gradeColor = Config.GRADE_COLOR[gradeNow] or C.dim
		local gradeTag = string.format('<font color="#%02X%02X%02X">[%s%s]</font>', math.floor(gradeColor.R * 255), math.floor(gradeColor.G * 255), math.floor(gradeColor.B * 255), gradeNow, ups > 0 and string.rep("⬆", ups) or "")
		if gradeNow == "신" then
			gradeTag = "<b>" .. UI.godText("신 등급") .. "</b>"
		end
		for sid, card in pairs(cards) do
			local st = card:FindFirstChildOfClass("UIStroke")
			if st then
				st.Thickness = sid == id and 3 or 1
			end
		end
		guideBtn.Visible = found == true and not owned
		-- 숨은 권법은 얻기 전엔 이름도 모른다
		-- 3.99.4판: 숨은 사부는 권법 쪽 (secret) 이나 사부 쪽 (MASTERS[id].secret) 어느 한쪽에만 적혀 있다. 사부를 찾았으면 창이 열린다
		local hasMaster = s.secret or Config.MASTERS[id] ~= nil
		if s.hidden and not owned and not (hasMaster and found) then
			dTitle.Text = "❓ 숨겨진 권법"
			dTitle.TextColor3 = C.dim
			dHanja.Text = "???"
			dMaster.Text = gradeTag .. "  전해지는 이야기만 남아 있다"
			dBody.Text = "🔒 " .. (s.unlockHint or "") .. (s.forge and "\n\n사부에게 배우는 권법이 아니다. 재료를 모아 직접 벼린다." or hasMaster and "\n\n지도에 나오지 않는 숨은 사부가 있다." or "\n\n이 권법은 사부에게 배울 수 없다. 강호를 누비며 길을 찾아라.")
			dBtn.Text = "🔒 조건을 채워야 익힌다"
			dBtn.BackgroundColor3 = C.panel
			action = "none"
			return
		end
		dTitle.Text = s.icon .. " " .. s.name
		dTitle.TextColor3 = s.color
		local tg = dTitle:FindFirstChildOfClass("UIGradient")
		if s.grade == "신" then
			dTitle.TextColor3 = Color3.new(1, 1, 1)
			if not tg then
				UI.shimmer(dTitle, 1.8)
			end
		elseif tg then
			tg:Destroy()
		end
		dHanja.Text = "[" .. s.grade .. "]"
		local master = Config.MASTERS[id]
		local pos = myPos()
		if master and not found and not owned then
			dMaster.Text = gradeTag .. '  <font color="#C8B8A0">❓ 사부의 행방을 모른다 · 소문: ' .. (master.rumor or "") .. "</font>"
		elseif master then
			local where = ""
			if pos then
				local dir, dist = bearing(pos, master.at)
				where = dist <= Config.MASTER_RANGE and "  ·  <b>바로 곁</b>" or string.format("  ·  %s쪽 %d칸", dir, math.floor(dist))
			end
			dMaster.Text = string.format("%s  📍 사부 %s · %s%s", gradeTag, master.name, master.region, where)
		else
			dMaster.Text = gradeTag .. (s.starter and "  청운 장로에게 받은 기본 권법" or "")
		end
		local lines = { s.desc, "", "<b>고유 장치</b>  " .. s.gimmick, "", "<b>연타 (클릭)</b>" }
		local names = {}
		for _, m in ipairs(s.combo) do
			table.insert(names, m.name)
		end
		table.insert(lines, table.concat(names, " → "))
		table.insert(lines, "<b>Z 강타</b>  " .. s.heavy.name)
		local m = state and state.mastery and state.mastery[id]
		local lv = m and m.lv or 0
		for _, slot in ipairs({ "E", "R", "G", "X" }) do
			local sk = s.skills[slot]
			if sk then
				local need = Config.SKILL_UNLOCK[slot]
				local lockTxt = lv >= need and "" or string.format(' <font color="#AA9988">(숙련 %d)</font>', need)
				local label = slot == "G" and "오의 G" or (slot == "X" and '<font color="#FF9AC8">초 오의 X</font>' or slot)
				table.insert(lines, string.format("<b>%s %s</b>%s  %s", label, sk.name, lockTxt, sk.desc))
			end
		end
		-- 3.1판: 극 권법의 황혼 (일월극변) 동안 바뀌는 기술
		if s.twilight then
			table.insert(lines, "")
			local fname, fdesc = Config.geukForm(s)
			table.insert(lines, string.format('<font color="#FF9A5A"><b>%s</b></font>  %s. 연타·강타 ×%.1f', fname, fdesc, s.twilight.dmg or 1))
			if s.twilight.heavy then
				table.insert(lines, string.format('<font color="#FF9A5A"><b>Z 강타</b></font>  %s', s.twilight.heavy.name))
			end
			for _, slot in ipairs({ "E", "R", "G", "X" }) do
				local sk = s.twilight.skills[slot]
				if sk then
					table.insert(lines, string.format('<font color="#FF9A5A"><b>%s %s</b></font>  %s', slot == "G" and "오의 G" or (slot == "X" and "초 오의 X" or slot), sk.name, sk.desc))
				end
			end
		end
		-- 각성
		local A1, A2 = Config.AWAKEN[1], Config.AWAKEN[2]
		local function tag(need: number): string
			return lv >= need and ' <font color="#FFD25A">(열림)</font>' or string.format(' <font color="#AA9988">(숙련 %d)</font>', need)
		end
		table.insert(lines, "")
		table.insert(lines, string.format("<b>%s %s</b>%s  기술(Z·E·R·G) 피해 ×%.2f, 대기 -%d%%, 연타 다섯 번째 <b>%s</b> (상대를 하늘로 띄운다)", A1.mark, A1.name, tag(A1.lv), A1.dmg, math.floor((1 - A1.cd) * 100 + 0.5), s.finisher and s.finisher.name or ""))
		table.insert(lines, string.format("<b>%s %s</b>%s  모든 기술 ×%.2f, 대기 -%d%%, 그림자 메아리가 기술을 한 번 더 (절반 위력), 몸에 각성의 기운", A2.mark, A2.name, tag(A2.lv), A2.dmg, math.floor((1 - A2.cd) * 100 + 0.5)))
		if m then
			table.insert(lines, "")
			table.insert(lines, string.format("숙련도 %d / %d  (%d / %d)", m.lv, Config.MASTERY_MAX, math.floor(m.xp), m.need))
		end
		if master and not passed and not owned then
			table.insert(lines, "")
			local kind, need = Config.trialNeed(s.id)
			local K = Config.TRIAL_KINDS[kind]
			if K then
				table.insert(lines, string.format('<font color="#FFB070"><b>사부의 시험 · %s %s</b>  %s</font>', K.icon, K.title, string.format(K.ask, need)))
			else
				table.insert(lines, '<font color="#FFB070"><b>사부의 시험</b>  사부와 겨뤄 이겨야 제자로 받아 준다. 마구 휘두르면 막히고 되받아친다.</font>')
			end
		end
		if s.realmReq then
			table.insert(lines, "")
			table.insert(lines, string.format('<font color="#FFE8A0"><b>경지 제한</b>  %s에 올라야 사부가 시험을 허락한다</font>', Config.Realms[s.realmReq].name))
		end
		local req = s.styleReq and Config.STYLE_BY_ID[s.styleReq]
		if req then
			table.insert(lines, string.format('<font color="#FFE8A0"><b>먼저 익힐 권법</b>  %s</font>', req.name))
		end
		-- 2.5판: 초월 권법의 조건 (숙련 20 둘 + 천상 재료)
		local TR = Config.TRANSCEND_REQ[id]
		if TR and not owned then
			local function lvOf(sid: string): number
				local mm = state and state.mastery and state.mastery[sid]
				return (mm and table.find(state.styles or {}, sid)) and mm.lv or 0
			end
			local function mark(ok: boolean): string
				return ok and '<font color="#9CFF9C">✔</font>' or '<font color="#FF8A8A">✘</font>'
			end
			local base = Config.STYLE_BY_ID[TR.base]
			table.insert(lines, "")
			table.insert(lines, '<font color="#FFB6E6"><b>초월의 조건</b></font>')
			table.insert(lines, string.format("%s %s 숙련 %d (지금 %d)", mark(lvOf(TR.base) >= TR.lv), base and base.name or TR.base, TR.lv, lvOf(TR.base)))
			if TR.awakened == "any" then
				local best = 0
				for _, sd in ipairs(Config.Styles) do
					if sd.awakenOf then
						best = math.max(best, lvOf(sd.id))
					end
				end
				table.insert(lines, string.format("%s 각성 권법(진) 하나를 숙련 %d (가장 높은 것 %d)", mark(best >= TR.lv), TR.lv, best))
			elseif TR.awakened then
				local a = Config.STYLE_BY_ID[TR.awakened]
				table.insert(lines, string.format("%s %s 숙련 %d (지금 %d)", mark(lvOf(TR.awakened) >= TR.lv), a and a.name or TR.awakened, TR.lv, lvOf(TR.awakened)))
			end
			local mats = state and state.mats or {}
			for _, stage in ipairs({ { "시련을 청할 때", TR.challenge }, { "배울 때", TR.learn } }) do
				local parts = {}
				local all = true
				for mid, n in pairs(stage[2]) do
					local M = Config.SKY_MAT_BY_ID[mid]
					local have = mats[mid] or 0
					all = all and have >= n
					table.insert(parts, string.format("%s %s %d/%d", M.icon, M.name, have, n))
				end
				table.insert(lines, string.format("%s %s: %s", mark(all), stage[1], table.concat(parts, " · ")))
			end
			for mid in pairs(TR.learn) do
				local M = Config.SKY_MAT_BY_ID[mid]
				table.insert(lines, string.format('<font color="#C8B8A0">%s 얻는 곳: %s (천상계에서만)</font>', M.icon, M.how))
			end
		end
		-- 3.7판 사부의 부탁 (높은 권법은 시험 전에)
		local MQ = Config.MINIQUEST and Config.MINIQUEST[id]
		if MQ and not owned then
			local cur = (state and state.mq and state.mq[id]) or 0
			local got = (state and state.mqn and state.mqn[id]) or 0
			table.insert(lines, "")
			table.insert(lines, string.format('<font color="#B8E0FF"><b>📜 사부의 부탁 ‘%s’</b></font>', MQ.title))
			if cur == 0 then
				table.insert(lines, '<font color="#C8C8C8">사부를 찾아 말을 걸면 시험 전에 부탁을 한다</font>')
			end
			for i, stp in ipairs(MQ.steps) do
				local mark = (cur > i) and '<font color="#9CFF9C">✔</font>' or (cur == i and '<font color="#FFD27A">▶</font>' or '<font color="#8A8A8A">·</font>')
				local extra = ""
				if cur == i then
					local total = stp.kind == "find" and #stp.items or (stp.kind == "order" and #stp.stones or ((stp.kind == "kill" or stp.kind == "boss" or stp.kind == "drop") and (stp.n or 1) or 0))
					if total > 0 then
						extra = string.format(" (%d/%d)", got, total)
					end
				end
				table.insert(lines, string.format("%s %s%s%s", mark, (cur >= i) and stp.text or "???", extra, (cur >= i and stp.night) and " 🌙" or ((cur >= i and stp.day) and " ☀" or "")))
			end
		end
		-- 3.41판 게임패스 권법: 깨달음 대신 강화
		local enhLv = (s.enh and state and state.enh and state.enh[id]) or 0
		if s.enh then
			table.insert(lines, "")
			local E = Config.ENH
			if not owned then
				table.insert(lines, string.format('<font color="#FFD25A"><b>💎 게임패스 권법</b>  상점에서 얻는다 · 강화 +0 ×%.2f → +%d ×%.2f</font>', Config.enhMult(s, 0), E.max, Config.enhMult(s, E.max)))
			elseif enhLv < E.max then
				table.insert(lines, string.format("<b>🔺 강화 +%d → +%d</b>  🧩 비급 조각 %d (가진 것 %d) · 💰 %s → 등급 배율 ×%.2f → ×%.2f", enhLv, enhLv + 1, E.shards[enhLv + 1], state and state.shards or 0, Config.formatNumber(E.coins(enhLv + 1)), Config.enhMult(s, enhLv), Config.enhMult(s, enhLv + 1)))
				table.insert(lines, '<font color="#C8B9A5">🧩 비급 조각은 보스가 떨어뜨린다 (지옥 보스가 가장 잘). 실패는 없다</font>')
			else
				table.insert(lines, string.format("<b>🔺 강화 +%d (끝)</b>  등급 배율 ×%.2f", E.max, Config.enhMult(s, E.max)))
			end
		end
		-- 승급 (깨달음)
		if owned and not s.enh then
			local step = Config.BREAKTHROUGH[ups + 1]
			table.insert(lines, "")
			if step then
				table.insert(lines, string.format("<b>⬆ 권법 승급 (%s)</b>  숙련 %d · %s 이상 · 💰 %s → 피해 ×%.2f → ×%.2f", step.name, Config.MASTERY_FULL, Config.Realms[step.realm].name, Config.formatNumber(step.coins), Config.gradeDmg(s, ups), Config.gradeDmg(s, ups + 1)))
			else
				table.insert(lines, string.format("<b>⬆ 권법 승급</b>  모든 깨달음을 얻었다 [%s]", gradeNow))
			end
		end
		-- 각성 권법이 있는 권법: 각성 조건
		for _, sd in ipairs(Config.Styles) do
			if sd.awakenOf == id and owned then
				local A = Config.AWAKEN_STYLE
				table.insert(lines, "")
				table.insert(lines, string.format('<font color="#FF8A9A"><b>🔥 각성: %s</b>  숙련 %d · 깨달음 %d번 · %s 이상%s · 💰 %s → 각성 시련 (각성선인 곁에서)</font>', sd.name, Config.MASTERY_FULL, #Config.BREAKTHROUGH, Config.Realms[A.realm].name, sd.rebirthReq and string.format(" · ♻ 환생 %d번", sd.rebirthReq) or "", Config.formatNumber(A.coins)))
			end
		end
		dBody.Text = table.concat(lines, "\n")
		local cost = state and state.learnCost or 0
		local canBreak = owned and not s.enh and Config.BREAKTHROUGH[ups + 1] ~= nil and lv >= Config.MASTERY_FULL
		local canEnh = owned and s.enh ~= nil and enhLv < Config.ENH.max
		-- 각성 (진 권법): 깨달음을 모두 얻은 원래 권법에서
		local v2 = nil
		for _, sd in ipairs(Config.Styles) do
			if sd.awakenOf == id then
				v2 = sd
			end
		end
		local canAwaken = owned and v2 ~= nil and not (state and table.find(state.styles, v2.id)) and ups >= #Config.BREAKTHROUGH and lv >= Config.MASTERY_FULL
		if canAwaken and v2 then
			local A = Config.AWAKEN_STYLE
			dBtn.Text = string.format("🔥 각성 시련 → %s  💰 %s", v2.name, Config.formatNumber(A.coins))
			dBtn.BackgroundColor3 = (state and state.coins >= A.coins and state.realm >= A.realm) and Color3.fromRGB(200, 40, 60) or C.panel
			action = "awaken"
		elseif s.awakenOf and not owned then
			dBtn.Text = "🔥 원래 권법에서 각성한다"
			dBtn.BackgroundColor3 = C.panel
			action = "none"
		elseif s.enh and not owned then
			dBtn.Text = "💎 상점에서 게임패스로 얻기"
			dBtn.BackgroundColor3 = Color3.fromRGB(150, 110, 40)
			action = "passShop"
		elseif canEnh and state and state.style == id then
			local needS, needC = Config.ENH.shards[enhLv + 1], Config.ENH.coins(enhLv + 1)
			dBtn.Text = string.format("🔺 강화 +%d  🧩 %d · 💰 %s", enhLv + 1, needS, Config.formatNumber(needC))
			dBtn.BackgroundColor3 = ((state.shards or 0) >= needS and state.coins >= needC) and Color3.fromRGB(170, 60, 220) or C.panel
			action = "enhance"
		elseif canBreak then
			local step = Config.BREAKTHROUGH[ups + 1]
			dBtn.Text = string.format("⬆ 승급  💰 %s", Config.formatNumber(step.coins))
			dBtn.BackgroundColor3 = (state and state.coins >= step.coins and state.realm >= step.realm) and Color3.fromRGB(200, 150, 40) or C.panel
			action = "break"
		elseif state and state.style == id then
			dBtn.Text = "✔ 쓰는 중"
			dBtn.BackgroundColor3 = C.green
			action = "none"
		elseif owned then
			dBtn.Text = "이 권법으로 바꾸기"
			dBtn.BackgroundColor3 = C.panel2
			action = "learn"
		elseif not master then
			dBtn.Text = "청운 장로에게 받는다"
			dBtn.BackgroundColor3 = C.panel
			action = "none"
		elseif not found then
			dBtn.Text = "❓ 먼저 사부를 찾아라"
			dBtn.BackgroundColor3 = C.panel
			action = "none"
		elseif not passed then
			local near = nearMaster(id)
			dBtn.Text = near and "⚔ 시험 받기" or "사부에게 가서 시험 받기"
			dBtn.BackgroundColor3 = near and C.red or Color3.fromRGB(150, 110, 50)
			action = near and "learn" or "guide"
		elseif nearMaster(id) then
			dBtn.Text = string.format("배우기  💰 %s", Config.formatNumber(cost))
			dBtn.BackgroundColor3 = (state and state.coins >= cost) and C.red or C.panel
			action = "learn"
		else
			dBtn.Text = string.format("사부에게 가기 (💰 %s)", Config.formatNumber(cost))
			dBtn.BackgroundColor3 = Color3.fromRGB(150, 110, 50)
			action = "guide"
		end
	end
	local headed: { [string]: boolean } = {}
	for i, s in ipairs(Config.Styles) do
		local gi = Config.gradeIndex(s.grade)
		if not headed[s.grade] then
			headed[s.grade] = true
			local gc = Config.GRADE_COLOR[s.grade] or C.dim
			local god = s.grade == "신"
			local head = new("Frame", { Size = UDim2.new(1, -10, 0, god and 40 or 26), BackgroundTransparency = 1, LayoutOrder = gi * 1000, Parent = list })
			local rule = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, god and 4 or 2), BackgroundColor3 = god and Color3.new(1, 1, 1) or gc, BackgroundTransparency = god and 0.1 or 0.5, BorderSizePixel = 0, Parent = head })
			local tag = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, god and 230 or 120, 1, 0), Text = god and "신" or ("◆ " .. s.grade .. " ◆"), TextSize = god and 22 or 16, Font = Enum.Font.GothamBlack, TextColor3 = god and Color3.new(1, 1, 1) or gc, TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0, BackgroundColor3 = C.bg, Parent = head })
			if god then
				UI.shimmer(rule, 2.4)
				UI.shimmer(tag, 1.8)
				new("UIStroke", { Color = Color3.fromRGB(255, 214, 110), Thickness = 1.6, Parent = tag })
			end
		end
		local card = button({ Size = UDim2.new(1, -10, 0, 64), BackgroundColor3 = C.panel2, Text = "", LayoutOrder = gi * 1000 + i, Parent = list }, function()
			show(s.id)
		end)
		local godCard = s.grade == "신"
		local cardStroke = new("UIStroke", { Color = s.color, Thickness = godCard and 2.6 or 1, Parent = card })
		if godCard then
			card.BackgroundColor3 = Color3.fromRGB(58, 48, 26)
			UI.shimmer(cardStroke, 2.2)
			TweenService:Create(cardStroke, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 4.4 }):Play()
			local wm = text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 90, 1, 0), Text = "신", TextSize = 56, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 226, 140), TextTransparency = 0.7, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
			UI.shimmer(wm, 2.6)
		end
		text({ Name = "Title", Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 0, 30), Text = s.hidden and "❓ 숨겨진 권법" or (s.icon .. " " .. s.name), TextSize = 20, Font = Enum.Font.GothamBlack, TextColor3 = s.hidden and C.dim or s.color, Parent = card })
		local sub = text({ Name = "Sub", Position = UDim2.new(0, 10, 0, 34), Size = UDim2.new(1, -20, 0, 24), TextSize = 15, TextColor3 = C.dim, Parent = card })
		sub.Text = s.hidden and "???" or ("[" .. s.grade .. "]")
		cards[s.id] = card
	end
	refreshers.styles = function(reset: boolean?)
		for id, card in pairs(cards) do
			local sub = card:FindFirstChild("Sub") :: TextLabel?
			if sub and state then
				local m = state.mastery and state.mastery[id]
				local s = Config.STYLE_BY_ID[id]
				local owned = table.find(state.styles, id) ~= nil
				local title = card:FindFirstChild("Title") :: TextLabel?
				local found = state.found and state.found[id]
				local ups = (state.gradeUp and state.gradeUp[id]) or 0
				if s.hidden and not owned and not ((s.secret or Config.MASTERS[s.id] ~= nil) and found) then
					sub.Text = "[" .. s.grade .. "]  ???"
					if title then
						title.Text = "❓ 숨겨진 권법"
						title.TextColor3 = C.dim
					end
				else
					local mark = owned and "" or ((state.trials and state.trials[id]) and "  · 시험 통과" or ((state.found and state.found[id]) and "  · 사부 찾음" or (Config.MASTERS[id] and "  · ❓" or "")))
					sub.Text = "[" .. Config.styleGrade(s, ups) .. string.rep("⬆", ups) .. "]" .. (m and string.format("  ·  숙련 %d", m.lv) or "") .. mark .. (state.style == id and "  ✔" or "")
					if title then
						title.Text = s.icon .. " " .. s.name
						title.TextColor3 = s.color
					end
				end
				sub.TextColor3 = Config.GRADE_COLOR[Config.styleGrade(s, ups)] or C.dim
			end
		end
		if reset then
			selected = pageOpt and pageOpt.style or (state and state.style ~= "" and state.style) or selected
		end
		show(selected)
	end
end

function UIB.buildStats()
	local page = makePage("stats")
	local info = text({ Size = UDim2.new(1, 0, 1, 0), TextSize = 18, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = page })
	-- 경지의 관문: 능력치가 닿으면 열린다 (수호자를 꺾어야 경지가 오른다)
	local gateBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.new(0, 300, 0, 58), Text = "⛩ 관문 도전", TextSize = 20, BackgroundColor3 = Color3.fromRGB(170, 120, 40), Visible = false, ZIndex = 3, Parent = page }, function()
		Request:FireServer("gate")
		window.Visible = false
	end)
	-- 1.9판 환생: 열린 끝 경지에 오르면 보인다. 두 번 눌러야 한다 (실수로 누르지 않게)
	local rebirthArmed = 0
	local rebirthBtn: TextButton
	-- 3.1판: 환생은 천상 윤회대 제단에서 (이 단추는 윤회대로 데려다 준다)
	rebirthBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 68), Size = UDim2.new(0, 300, 0, 58), Text = "☸ 윤회대로 가기", TextSize = 20, BackgroundColor3 = Color3.fromRGB(170, 60, 140), Visible = false, ZIndex = 3, Parent = page }, function()
		Request:FireServer("rebirth")
		window.Visible = false
	end)
	-- 2.9판: 윤회의 시련 (전생의 그림자) · 환생 특전
	local samsaraBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 132), Size = UDim2.new(0, 300, 0, 58), Text = "☯ 윤회의 시련", TextSize = 20, BackgroundColor3 = Color3.fromRGB(80, 40, 120), Visible = false, ZIndex = 3, Parent = page }, function()
		Request:FireServer("samsara")
		window.Visible = false
	end)
	local perkPanel = Instance.new("Frame")
	perkPanel.Size = UDim2.new(1, 0, 1, 0)
	perkPanel.BackgroundColor3 = Color3.fromRGB(22, 16, 30)
	perkPanel.BackgroundTransparency = 0.04
	perkPanel.Visible = false
	perkPanel.ZIndex = 6
	perkPanel.Parent = page
	local perkHead = text({ Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -340, 0, 60), TextSize = 18, RichText = true, ZIndex = 7, Parent = perkPanel })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.new(0, 150, 0, 48), Text = "↩ 모두 되돌리기", TextSize = 16, BackgroundColor3 = Color3.fromRGB(110, 60, 60), ZIndex = 7, Parent = perkPanel }, function()
		Request:FireServer("perkReset")
	end)
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -166, 0, 6), Size = UDim2.new(0, 150, 0, 48), Text = "닫기", TextSize = 16, ZIndex = 7, Parent = perkPanel }, function()
		perkPanel.Visible = false
	end)
	local perkRows: { [string]: TextLabel } = {}
	local perkBtns: { [string]: TextButton } = {}
	for i, pk in ipairs(Config.PERKS) do
		local y = 74 + (i - 1) * 62
		perkRows[pk.id] = text({ Position = UDim2.new(0, 10, 0, y), Size = UDim2.new(1, -150, 0, 56), TextSize = 17, RichText = true, ZIndex = 7, Parent = perkPanel })
		perkBtns[pk.id] = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, y + 4), Size = UDim2.new(0, 120, 0, 48), Text = "+ 1단계", TextSize = 17, BackgroundColor3 = Color3.fromRGB(150, 60, 130), ZIndex = 7, Parent = perkPanel }, function()
			Request:FireServer("perk", pk.id)
		end)
	end
	local perkBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 196), Size = UDim2.new(0, 300, 0, 50), Text = "♻ 환생 특전", TextSize = 18, BackgroundColor3 = Color3.fromRGB(120, 50, 110), Visible = false, ZIndex = 3, Parent = page }, function()
		perkPanel.Visible = true
	end)
	refreshers.stats = function()
		if not state then
			return
		end
		do
			local rb0 = state.rebirth or 0
			local used = 0
			for _, lv in pairs(state.perks or {}) do
				used += lv
			end
			local total = Config.perkPoints(rb0, state.samsara or 0)
			perkBtn.Visible = rb0 > 0
			perkBtn.Text = string.format("♻ 환생 특전 (남은 공덕 %d)", total - used)
			if rb0 == 0 then
				perkPanel.Visible = false
			end
			perkHead.Text = string.format("<b>♻ 환생 특전</b>  공덕 <b>%d</b> / %d 남음\n<font color=\"#BBAACC\">환생 한 번에 공덕 %d · 윤회의 시련 하나에 공덕 1. 특전마다 %d단계. 되돌리면 공덕이 모두 돌아온다</font>", total - used, total, Config.PERK_PER_REBIRTH, Config.PERK_MAX)
			for _, pk in ipairs(Config.PERKS) do
				local lv = (state.perks and state.perks[pk.id]) or 0
				perkRows[pk.id].Text = string.format("%s <b>%s</b>  %s%s   %s +%d%%%s", pk.icon, pk.name, string.rep("●", lv), string.rep("○", Config.PERK_MAX - lv), pk.desc, math.floor(pk.per * lv * 100 + 0.5),
					lv < Config.PERK_MAX and string.format(' <font color="#BBAACC">(다음 +%d%%)</font>', math.floor(pk.per * (lv + 1) * 100 + 0.5)) or "")
				perkBtns[pk.id].Visible = lv < Config.PERK_MAX and used < total
			end
			samsaraBtn.Visible = state.samsaraNext ~= nil
			if state.samsaraNext then
				samsaraBtn.Text = string.format("☯ 윤회의 시련 %d (%s의 그림자)", state.samsaraNext, Config.REBIRTH.names[state.samsaraNext] or "")
			end
		end
		local rb = state.rebirth or 0
		local cap = state.realmCap or 16
		local gqNext = Config.REBIRTH.geopReq and Config.REBIRTH.geopReq[rb + 1]
		local canRebirth = rb < Config.REBIRTH.max and state.realm >= cap and (not gqNext or (state.geopBest or 0) >= gqNext)
		rebirthBtn.Visible = canRebirth
		if canRebirth and os.clock() - rebirthArmed > 4 then
			rebirthBtn.Text = string.format("☸ 윤회대로 가기 (%s · %d번째 환생)", Config.REBIRTH.names[rb + 1] or "환생", rb + 1)
		end
		gateBtn.Visible = state.gateNext ~= nil
		if state.gateNext then
			local r = Config.Realms[state.gateNext]
			gateBtn.Text = "⛩ " .. (r and r.name or "") .. "의 관문 도전"
		end
		local lines = {}
		local idx = state.realm
		local realm = Config.Realms[idx]
		local nextRealm = Config.Realms[idx + 1]
		local locked = nextRealm and (nextRealm.rebirth or 0) > rb
		table.insert(lines, string.format("<b>경지: %s%s</b>  (능력치 합 %s%s)", rb > 0 and ((Config.REBIRTH.names[rb] or "") .. " · ") or "", realm.name, Config.formatNumber(state.total),
			nextRealm and string.format(" / 다음 %s는 %s%s", nextRealm.name, Config.formatNumber(nextRealm.need), locked and ' <font color="#FF9AD8">(환생해야 열림)</font>' or "") or ""))
		table.insert(lines, string.format("경지 배율 ×%.2f (사경까지 경지마다 ×1.22, 그 위로는 ×1.38씩 겹으로, 수련 효과 +%d%%, 생사경부터는 그 경지 적 한 마리에 견줘 크게) · 경지는 스무 단계 (천외천 너머 넷은 환생해야 열린다)", Config.realmPower(idx), math.floor(Config.TRAIN_REALM_BONUS * 100)))
		if rb > 0 then
			table.insert(lines, string.format('<font color="#FF9AD8">♻ 환생 %d번: 체력 ×%.2f · 주는 피해 ×%.2f · 얻는 능력치 ×%.1f · %s까지 열림</font>', rb, Config.rebirthPower(rb), Config.rebirthDmg(rb), Config.rebirthGain(rb), Config.Realms[cap].name))
		end
		if canRebirth then
			table.insert(lines, string.format('<font color="#FF9AD8"><b>♻ 환생할 수 있다!</b> 천상 윤회대의 제단에서 T를 길게 누른다. 능력치를 내려놓고 %s에서 다시 시작한다 (권법·숙련·심법·은자·관문은 그대로). 체력 ×%.2f · 주는 피해 ×%.2f, 얻는 능력치 ×%.1f, %s의 경지가 열린다</font>', Config.Realms[(Config.REBIRTH.startRealm and Config.REBIRTH.startRealm[rb + 1]) or 1].name, Config.rebirthPower(rb + 1), Config.rebirthDmg(rb + 1), Config.rebirthGain(rb + 1), (Config.Realms[Config.realmCap(rb + 1)] or realm).name))
		elseif rb < Config.REBIRTH.max then
			table.insert(lines, string.format("♻ 환생: %s에 오르면 할 수 있다 (지금 %d / %d번)", Config.Realms[cap].name, rb, Config.REBIRTH.max))
			local gq = Config.REBIRTH.geopReq and Config.REBIRTH.geopReq[rb + 1]
			if gq then
				table.insert(lines, string.format('<font color="#FFD66E">☸ %s은(는) 천겁의 길 %d겁을 넘어야 한다 (지금 %d겁)</font>', Config.REBIRTH.names[rb + 1] or "", gq, state.geopBest or 0))
			end
		end
		if rb > 0 then
			local sa = state.samsara or 0
			local parts = {}
			for _, pk in ipairs(Config.PERKS) do
				local lv = (state.perks and state.perks[pk.id]) or 0
				if lv > 0 then
					table.insert(parts, string.format("%s%s +%d%%", pk.icon, pk.name, math.floor(pk.per * lv * 100 + 0.5)))
				end
			end
			table.insert(lines, string.format('<font color="#C9A0FF">☯ 윤회의 시련 %d / %d%s · 특전: %s</font>', sa, Config.REBIRTH.max,
				sa < rb and (state.samsaraNext and " (지금 도전할 수 있다)" or string.format(" (이번 삶에서 %s에 오르면 다음 시련)", Config.Realms[Config.SAMSARA.realm].name)) or (sa < Config.REBIRTH.max and " (환생하면 다음 시련)" or ""),
				#parts > 0 and table.concat(parts, " · ") or "아직 없음"))
		end
		if Config.GATE.enabled then
			table.insert(lines, string.format("⛩ %s부터는 능력치가 닿아도 <b>관문 수호자</b>를 꺾어야 경지가 오른다%s", Config.Realms[Config.GATE.from].name, state.gateNext and string.format(' <font color="#FFD25A">(지금 %s의 관문이 열려 있다 · 넘기 전에는 능력치가 더 오르지 않는다)</font>', Config.Realms[state.gateNext].name) or ""))
		end
		table.insert(lines, "")
		for _, s in ipairs(Config.Stats) do
			local v = state.stats[s.id] or 0
			table.insert(lines, string.format("%s <b>%s %s</b>: %s ×%.2f", s.icon, s.name, Config.formatNumber(v), s.desc, Config.statMult(v)))
		end
		table.insert(lines, "")
		table.insert(lines, "<b>수련하는 곳</b>")
		for _, t in pairs(Config.Training) do
			local stat = nil
			for _, s in ipairs(Config.Stats) do
				if s.id == t.stat then
					stat = s
				end
			end
			local need = t.realm and t.realm > 1 and string.format(' <font color="#FFD25A">[%s부터]</font>', Config.Realms[t.realm].name) or ""
			table.insert(lines, string.format("%s %s%s → %s  (%s)", t.icon, t.name, need, t.fight and "모든 능력치" or ((stat and stat.icon or "") .. " " .. (stat and stat.name or "")), t.desc))
		end
		table.insert(lines, "")
		table.insert(lines, string.format("💰 은자 %s   ⚔ 쓰러뜨린 적 %d   ⚔ 배틀 처치 %d   🧪 금창약 %d", Config.formatNumber(state.coins), state.kills, state.pvpWins, state.potions))
		if state.elixirLeft > 0 then
			table.insert(lines, string.format("💊 소환단: %d초 남음 (수련 2배)", state.elixirLeft))
		end
		info.Text = table.concat(lines, "\n")
	end
end

------------------------------------------------------------------------
-- 1.9판: 업적과 칭호
------------------------------------------------------------------------
function UIB.buildAch()
	-- 3.13판: 갈래 칸 (전체 · 전투 · 경지 · 권법 · 도전 · 강호 · 비무), 등급 딱지, 칭호 미리보기 (등급 빛깔), 갈래마다 이룬 수
	local page = makePage("ach")
	local head = text({ Size = UDim2.new(1, -330, 0, 52), TextSize = 17, RichText = true, Parent = page })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.new(0, 150, 0, 44), Text = "칭호 떼기", TextSize = 16, Parent = page }, function()
		Request:FireServer("title", "")
	end)
	local tabRow = new("Frame", { Position = UDim2.new(0, 0, 0, 56), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = page }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local cats = { { id = "all", name = "전체", icon = "📋" } }
	for _, c in ipairs(Config.ACH_CATS) do
		table.insert(cats, c)
	end
	local filter = "all"
	local tabBtns: { [string]: TextButton } = {}
	local list = scroller(page, UDim2.new(1, 0, 1, -100), UDim2.new(0, 0, 0, 98))
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local rows: { [string]: any } = {}
	-- 갈래 안에서는 등급 순 (낮은 것부터), 같은 등급이면 목표 순
	local order = table.clone(Config.ACHIEVEMENTS)
	table.sort(order, function(a, b)
		if a.cat ~= b.cat then
			local ia, ib = 0, 0
			for i, c in ipairs(Config.ACH_CATS) do
				if c.id == a.cat then
					ia = i
				end
				if c.id == b.cat then
					ib = i
				end
			end
			return ia < ib
		end
		if a.tier ~= b.tier then
			return a.tier < b.tier
		end
		return a.index < b.index
	end)
	for i, a in ipairs(order) do
		local T = Config.ACH_TIERS[a.tier or 1]
		local card = new("Frame", { Size = UDim2.new(1, -12, 0, 70), BackgroundColor3 = C.panel, LayoutOrder = i, Parent = list }, { corner(10) })
		local st = stroke(C.line, 1.5)
		st.Parent = card
		-- 등급 띠 (왼쪽)
		new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = T.color, BorderSizePixel = 0, Parent = card })
		text({ Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(0, 50, 1, 0), Text = a.icon, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
		local badge = new("Frame", { Position = UDim2.new(0, 64, 0, 8), Size = UDim2.new(0, 44, 0, 20), BackgroundColor3 = T.color, Parent = card }, { corner(10) })
		text({ Size = UDim2.fromScale(1, 1), TextSize = 12, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(20, 14, 12), Text = T.name, Parent = badge })
		local name = text({ Position = UDim2.new(0, 114, 0, 6), Size = UDim2.new(1, -310, 0, 24), Text = a.name, TextSize = 19, Font = Enum.Font.GothamBlack, RichText = true, Parent = card })
		local rewards = {}
		if a.coins then
			table.insert(rewards, "💰 " .. Config.formatNumber(a.coins))
		end
		if a.gems then
			table.insert(rewards, "💠 " .. Config.formatNumber(a.gems))
		end
		if a.scrolls then
			table.insert(rewards, "📜 " .. a.scrolls)
		end
		local mt = a.mount and Config.MOUNT_BY_ID[a.mount]
		if mt then
			table.insert(rewards, mt.icon .. " 전용 탈것 ‘" .. mt.name .. "’")
		end
		local au = a.aura and Config.ACH_AURA_BY_ID[a.aura]
		if au then
			table.insert(rewards, "✨ 오라 ‘" .. au.name .. "’")
		end
		local sub = text({ Position = UDim2.new(0, 64, 0, 32), Size = UDim2.new(1, -260, 0, 18), Text = a.desc .. "   ·   " .. table.concat(rewards, "  "), TextSize = 14, TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = card })
		-- 칭호 미리보기: 등급 빛깔 (전설·신화는 흐르는 빛깔)
		local tp: TextLabel? = nil
		if a.title then
			local t = text({ Position = UDim2.new(0, 64, 0, 50), Size = UDim2.new(1, -260, 0, 18), Text = "칭호 ‘" .. a.title .. "’", TextSize = 14, Font = Enum.Font.GothamBlack, TextColor3 = (a.tier or 1) >= 3 and Color3.new(1, 1, 1) or T.color, Parent = card })
			if (a.tier or 1) >= 3 then
				local cols = (a.tier == 5) and { Color3.fromRGB(255, 90, 110), Color3.fromRGB(255, 200, 80), Color3.fromRGB(140, 255, 160), Color3.fromRGB(110, 200, 255), Color3.fromRGB(200, 120, 255) }
					or (a.tier == 4 and { Color3.fromRGB(255, 196, 70), Color3.fromRGB(255, 250, 220), Color3.fromRGB(255, 196, 70) } or { Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 150, 255) })
				local kps = {}
				for k, c in ipairs(cols) do
					table.insert(kps, ColorSequenceKeypoint.new((k - 1) / (#cols - 1), c))
				end
				new("UIGradient", { Color = ColorSequence.new(kps), Parent = t })
			end
			tp = t
		end
		local bar = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 170, 0, 30), BackgroundColor3 = Color3.fromRGB(25, 18, 16), Parent = card }, { corner(8) })
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.green, Parent = bar }, { corner(8) })
		local label = text({ Size = UDim2.fromScale(1, 1), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 2, Parent = bar })
		local equip = button({ Size = UDim2.fromScale(1, 1), Text = "", BackgroundTransparency = 1, ZIndex = 3, Visible = false, Parent = bar }, function()
			Request:FireServer("title", a.id)
		end)
		rows[a.id] = { card = card, stroke = st, name = name, sub = sub, fill = fill, label = label, equip = equip, tp = tp, cat = a.cat }
	end
	local function applyFilter()
		for _, r in pairs(rows) do
			r.card.Visible = filter == "all" or r.cat == filter
		end
		for cid, b in pairs(tabBtns) do
			b.BackgroundColor3 = cid == filter and Color3.fromRGB(150, 110, 40) or C.panel2
		end
	end
	for i, c in ipairs(cats) do
		tabBtns[c.id] = button({ LayoutOrder = i, Size = UDim2.new(0, 108, 1, 0), Text = c.icon .. " " .. c.name, TextSize = 14, Parent = tabRow }, function()
			filter = c.id
			applyFilter()
		end)
	end
	applyFilter()
	refreshers.ach = function()
		if not state then
			return
		end
		local done, total = 0, #Config.ACHIEVEMENTS
		local catDone: { [string]: number } = {}
		local catAll: { [string]: number } = {}
		local ach = state.ach or {}
		local prog = state.achProg or {}
		for _, a in ipairs(Config.ACHIEVEMENTS) do
			local r = rows[a.id]
			local ok = ach[a.id] == true
			catAll[a.cat] = (catAll[a.cat] or 0) + 1
			if ok then
				done += 1
				catDone[a.cat] = (catDone[a.cat] or 0) + 1
			end
			local v = prog[a.id] or 0
			local T = Config.ACH_TIERS[a.tier or 1]
			r.fill.Size = UDim2.fromScale(ok and 1 or math.clamp(v / a.n, 0, 1), 1)
			r.fill.BackgroundColor3 = ok and T.color or C.green
			r.stroke.Color = ok and T.color or C.line
			r.stroke.Thickness = ok and ((a.tier or 1) >= 4 and 2.5 or 1.8) or 1.2
			r.card.BackgroundColor3 = ok and Color3.fromRGB(56, 40, 26) or C.panel
			r.name.TextColor3 = ok and T.color or C.text
			local wearing = state.title == a.id
			if ok and a.title then
				r.label.Text = wearing and "✔ 달고 있음" or "칭호 달기"
				r.fill.BackgroundColor3 = wearing and C.green or T.color
				r.equip.Visible = not wearing
			else
				r.label.Text = ok and "✔ 이룸" or string.format("%s / %s", Config.formatNumber(v), Config.formatNumber(a.n))
				r.equip.Visible = false
			end
		end
		for _, c in ipairs(cats) do
			local b = tabBtns[c.id]
			if c.id == "all" then
				b.Text = string.format("📋 전체 %d/%d", done, total)
			else
				b.Text = string.format("%s %s %d/%d", c.icon, c.name, catDone[c.id] or 0, catAll[c.id] or 0)
			end
		end
		local t = state.title and Config.ACH_BY_ID[state.title]
		local tierTxt = t and Config.ACH_TIERS[t.tier or 1] or nil
		head.Text = string.format("<b>이룬 업적 %d / %d</b>\n칭호: %s", done, total, t and string.format('<font color="#%02X%02X%02X">‘%s’ [%s]</font>', math.floor(tierTxt.color.R * 255), math.floor(tierTxt.color.G * 255), math.floor(tierTxt.color.B * 255), t.title, tierTxt.name) or "없음 · 칭호가 붙은 업적을 이루면 단다 (등급이 높을수록 화려하다)")
	end
end

------------------------------------------------------------------------
-- 3.20판 도감: 권법 · 적 · 보스 · 사부. 갈래 칸, 채운 수와 다음 보상 막대, 칸마다 카드 (못 본 것은 ??? 와 만나는 곳)
------------------------------------------------------------------------
function UIB.buildDex()
	local page = makePage("dex")
	local head = text({ Size = UDim2.new(1, -8, 0, 26), TextSize = 17, Font = Enum.Font.GothamBlack, RichText = true, Parent = page })
	local tabRow = new("Frame", { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Parent = page }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- 다음 보상 막대 (25 · 50 · 75 · 100% 눈금)
	local barBack = new("Frame", { Position = UDim2.new(0, 0, 0, 74), Size = UDim2.new(1, -8, 0, 22), BackgroundColor3 = Color3.fromRGB(25, 18, 16), Parent = page }, { corner(8) })
	local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.gold, Parent = barBack }, { corner(8) })
	for i, M in ipairs(Config.DEX_MILESTONES) do
		if i < #Config.DEX_MILESTONES then
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(M.at, 0, 0, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Color3.fromRGB(255, 240, 200), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 2, Parent = barBack })
		end
	end
	local barText = text({ Size = UDim2.fromScale(1, 1), TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3, TextStrokeTransparency = 0.3, Parent = barBack })
	local list = scroller(page, UDim2.new(1, 0, 1, -106), UDim2.new(0, 0, 0, 104))
	new("UIGridLayout", { CellSize = UDim2.new(0.2, -8, 0, 118), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), Parent = list })
	local cat = "styles"
	local tabBtns: { [string]: TextButton } = {}
	local cards: { [string]: { any } } = {}
	local CAT_ICON = { enemies = "⚔", bosses = "👑", masters = "🧙" }
	for _, c in ipairs(Config.DEX_CATS) do
		cards[c.id] = {}
		for i, e in ipairs(Config.DEX[c.id]) do
			local card = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = C.panel, LayoutOrder = i, Visible = false, Parent = list }, { corner(10) })
			local st = stroke(C.line, 1.2)
			st.Parent = card
			local stripe = new("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = C.line, BorderSizePixel = 0, Parent = card })
			local icon = text({ Position = UDim2.new(0, 0, 0, 8), Size = UDim2.new(1, 0, 0, 34), TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
			local name = text({ Position = UDim2.new(0, 6, 0, 44), Size = UDim2.new(1, -12, 0, 22), TextSize = 15, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = card })
			local sub = text({ Position = UDim2.new(0, 6, 0, 66), Size = UDim2.new(1, -12, 0, 30), TextSize = 12, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, Parent = card })
			local stars = text({ Position = UDim2.new(0, 6, 1, -22), Size = UDim2.new(1, -12, 0, 18), TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, RichText = true, Parent = card })
			table.insert(cards[c.id], { e = e, card = card, st = st, stripe = stripe, icon = icon, name = name, sub = sub, stars = stars })
		end
	end
	local function ownedSet(): { [string]: boolean }
		local set = {}
		for _, id in ipairs(state and state.styles or {}) do
			set[id] = true
		end
		return set
	end
	local function has(c: string, id: string, owned: { [string]: boolean }): (boolean, number)
		if c == "styles" then
			return owned[id] == true, 0
		elseif c == "enemies" then
			local n = (state and state.dex or {})[id] or 0
			return n > 0, n
		elseif c == "bosses" then
			local n = (state and state.bosses or {})[id] or 0
			return n > 0, n
		end
		return (state and state.found or {})[id] == true, 0
	end
	local function starText(c: string, n: number): string
		local S = Config.DEX_STARS[c]
		if not S then
			return ""
		end
		local k = 0
		for _, need in ipairs(S) do
			if n >= need then
				k += 1
			end
		end
		local nextNeed = S[k + 1]
		return string.rep("⭐", k) .. '<font transparency="0.78">' .. string.rep("⭐", #S - k) .. "</font>" .. (nextNeed and string.format("  %s/%s", Config.formatNumber(n), Config.formatNumber(nextNeed)) or "  완성")
	end
	local function render()
		local owned = ownedSet()
		local rw = state and state.dexRw or {}
		local allHave, allTotal = 0, 0
		for _, c in ipairs(Config.DEX_CATS) do
			local have = 0
			for _, r in ipairs(cards[c.id]) do
				local ok, n = has(c.id, r.e.id, owned)
				if ok then
					have += 1
				end
				r.card.Visible = c.id == cat
				if c.id == cat then
					local e = r.e
					local accent = C.gold
					if c.id == "styles" then
						accent = Config.GRADE_COLOR[e.grade] or C.gold
						r.icon.Text = ok and (e.icon or "🥋") or "❔"
						r.name.Text = ok and e.name or "？？？"
						r.sub.Text = e.grade .. (ok and "" or (e.secret and " · 숨은 권법" or " · 아직 못 익힘"))
						r.stars.Text = ok and "✔ 익힘" or ""
					elseif c.id == "masters" then
						accent = Color3.fromRGB(170, 220, 255)
						r.icon.Text = ok and CAT_ICON.masters or "❔"
						r.name.Text = ok and e.name or "？？？"
						r.sub.Text = ok and (e.where .. "\n" .. e.style) or (e.secret and "숨은 사부 · 어딘가에" or e.where)
						r.stars.Text = ok and "✔ 찾음" or ""
					else
						accent = c.id == "bosses" and Color3.fromRGB(255, 110, 90) or (e.elite and Color3.fromRGB(255, 200, 90) or Color3.fromRGB(200, 190, 175))
						r.icon.Text = ok and CAT_ICON[c.id] or "❔"
						r.name.Text = ok and e.name or "？？？"
						r.sub.Text = e.where
						r.stars.Text = ok and starText(c.id, n) or ""
						r.stars.TextColor3 = Color3.fromRGB(255, 215, 110)
					end
					r.stripe.BackgroundColor3 = ok and accent or C.line
					r.st.Color = ok and accent or C.line
					r.card.BackgroundColor3 = ok and Color3.fromRGB(48, 38, 30) or Color3.fromRGB(26, 22, 22)
					r.name.TextColor3 = ok and accent:Lerp(Color3.new(1, 1, 1), 0.35) or C.dim
					r.icon.TextTransparency = ok and 0 or 0.4
				end
			end
			local total = #cards[c.id]
			allHave += have
			allTotal += total
			local b = tabBtns[c.id]
			if b then
				b.Text = string.format("%s %s %d/%d", c.icon, c.name, have, total)
				b.BackgroundColor3 = c.id == cat and Color3.fromRGB(150, 110, 40) or C.panel2
			end
			if c.id == cat then
				barFill.Size = UDim2.fromScale(total > 0 and have / total or 0, 1)
				local nextM, nextI = nil, 0
				for i, M in ipairs(Config.DEX_MILESTONES) do
					if not rw[c.id .. "_" .. i] then
						nextM, nextI = M, i
						break
					end
				end
				if nextM then
					local need = math.ceil(total * nextM.at)
					local parts = { "💰 " .. Config.formatNumber(nextM.coins or 0) }
					if nextM.scrolls then
						table.insert(parts, "📜 " .. nextM.scrolls)
					end
					if nextM.gems then
						table.insert(parts, "💠 " .. Config.formatNumber(nextM.gems))
					end
					barText.Text = string.format("%d / %d  ·  다음 보상 %d%% (%d칸): %s", have, total, math.floor(nextM.at * 100), need, table.concat(parts, " "))
				else
					barText.Text = string.format("%d / %d  ·  ✔ 이 도감의 보상을 모두 받았어요", have, total)
				end
				local _ = nextI
			end
		end
		head.Text = string.format("📖 도감  <font color=\"#FFD27A\">%d / %d</font>  <font size=\"13\" color=\"#BBB2A6\">· 못 본 칸도 어디서 만나는지 보여요 · 적·보스는 쓰러뜨린 수로 별 셋</font>", allHave, allTotal)
	end
	for i, c in ipairs(Config.DEX_CATS) do
		tabBtns[c.id] = button({ LayoutOrder = i, Size = UDim2.new(0, 132, 1, 0), Text = c.icon .. " " .. c.name, TextSize = 14, Parent = tabRow }, function()
			cat = c.id
			render()
			list.CanvasPosition = Vector2.zero
		end)
	end
	refreshers.dex = function()
		render()
	end
end

-- 3.17.4판 만물상: 탭 (물건 · 심법 · 탈것 · 꾸미기 · 로벅스). 3.19.8판: 처치 연출 탭은 없앴다
local shopTabFrames: { [string]: Frame } = {}
local SHOP_TABS = { { "goods", "🧪 물건" }, { "manuals", "📜 심법" }, { "mount", "🐎 탈것" }, { "look", "🎨 꾸미기" }, { "premium", "💎 로벅스" } }
local shopTabBtns: { [string]: TextButton } = {}
local function setShopTab(id: string)
	if not shopTabFrames[id] then
		return
	end
	for tid, f in pairs(shopTabFrames) do
		f.Visible = tid == id
	end
	for tid, b in pairs(shopTabBtns) do
		local on = tid == id
		b.BackgroundColor3 = on and Color3.fromRGB(150, 100, 40) or C.panel2
		b.TextColor3 = on and Color3.new(1, 1, 1) or C.dim
	end
end
UI.setShopTab = setShopTab
function UIB.buildShop()
	local page = makePage("shop")
	local head = text({ Size = UDim2.new(1, -140, 0, 26), TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = C.gold, Parent = page })
	-- 3.99.32판 후원 창
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 120, 0, 28), Text = "💝 후원", TextSize = 15, BackgroundColor3 = Color3.fromRGB(200, 70, 110), Parent = page }, function()
		UI.openPage("donate")
	end)
	local tabRow = new("Frame", { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Parent = page }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, t in ipairs(SHOP_TABS) do
		local id = t[1]
		shopTabBtns[id] = button({ Size = UDim2.new(1 / #SHOP_TABS, -6, 1, 0), Text = t[2], TextSize = 15, LayoutOrder = i, BackgroundColor3 = C.panel2, Parent = tabRow }, function()
			setShopTab(id)
			local r = refreshers.shop
			if r then
				r()
			end
		end)
		local f = new("Frame", { Position = UDim2.new(0, 0, 0, 78), Size = UDim2.new(1, 0, 1, -80), BackgroundTransparency = 1, Visible = false, Parent = page })
		shopTabFrames[id] = f
	end
	local function listIn(tab: string): ScrollingFrame
		local l = scroller(shopTabFrames[tab], UDim2.fromScale(1, 1))
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = l })
		return l
	end
	local function header(parent: Instance, t: string, order: number, col: Color3?)
		text({ Size = UDim2.new(1, -12, 0, 26), Text = t, TextSize = 18, Font = Enum.Font.GothamBlack, TextColor3 = col or C.gold, LayoutOrder = order, Parent = parent })
	end

	-- 🧪 물건 (은자)
	local goods = listIn("goods")
	local labels = {}
	for k, item in ipairs(Config.Shop) do
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 70), BackgroundColor3 = C.panel2, LayoutOrder = k, Parent = goods }, { corner(10), stroke(C.line, 1) })
		text({ Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -200, 0, 28), Text = item.icon .. " " .. item.name, TextSize = 20, Font = Enum.Font.GothamBlack, Parent = row })
		text({ Position = UDim2.new(0, 14, 0, 36), Size = UDim2.new(1, -200, 0, 26), Text = item.desc, TextSize = 14, TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = row })
		labels[item.id] = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 160, 0, 46), Text = "💰 " .. Config.formatNumber(item.cost), TextSize = 18, BackgroundColor3 = C.red, Parent = row }, function()
			Request:FireServer("buy", item.id)
		end)
	end

	-- 🐎 탈것: 얻는 길마다 묶는다 (V로 타고 내린다)
	local mounts = listIn("mount")
	local mountBtns: { [string]: TextButton } = {}
	local groups = {
		{ "💰 은자로 산다  ·  V로 타기·내리기", function(m: any) return not m.premium and not m.gemsOnly and not m.achOnly end },
		{ "💠 천정으로 (천궁 천상 상점)", function(m: any) return m.gemsOnly end },
		{ "🏆 신화 업적 보상", function(m: any) return m.achOnly end },
		{ "💎 로벅스", function(m: any) return m.premium ~= nil end },
	}
	local order = 0
	for _, g in ipairs(groups) do
		local any = false
		for _, m in ipairs(Config.MOUNTS) do
			if g[2](m) then
				any = true
			end
		end
		if any then
			order += 1
			header(mounts, g[1], order)
			for _, m in ipairs(Config.MOUNTS) do
				if g[2](m) then
					order += 1
					local row = new("Frame", { Size = UDim2.new(1, -12, 0, 64), BackgroundColor3 = m.mythic and Color3.fromRGB(52, 20, 26) or C.panel2, LayoutOrder = order, Parent = mounts }, { corner(10), stroke(m.mythic and Color3.fromRGB(255, 200, 90) or C.line, 1) })
					text({ Position = UDim2.new(0, 14, 0, 4), Size = UDim2.new(1, -200, 0, 28), Text = string.format("%s %s  ·  빠르기 ×%.2f", m.icon, m.name, m.speed), TextSize = 19, Font = Enum.Font.GothamBlack, Parent = row })
					text({ Position = UDim2.new(0, 14, 0, 34), Size = UDim2.new(1, -200, 0, 24), Text = m.desc, TextSize = 14, TextColor3 = C.dim, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = row })
					mountBtns[m.id] = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 160, 0, 44), Text = "", TextSize = 17, Parent = row }, function()
						local owned = state and ((state.mounts and state.mounts[m.id]) or (m.premium and state.premium and state.premium[m.premium]))
						Request:FireServer(owned and "mountSelect" or "mountBuy", m.id)
					end)
				end
			end
		end
	end

	-- 🎨 꾸미기: 지금 끼운 것을 한눈에, 바로 바꾸기
	local look = listIn("look")
	local lookRows: { [string]: { value: TextLabel, btn: TextButton, btn2: TextButton? } } = {}
	local function lookRow(id: string, ord: number, icon: string, title: string, btnText: string, onBtn: () -> (), btn2Text: string?, onBtn2: (() -> ())?)
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 72), BackgroundColor3 = C.panel2, LayoutOrder = ord, Parent = look }, { corner(10), stroke(C.line, 1) })
		text({ Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -360, 0, 26), Text = icon .. " " .. title, TextSize = 18, Font = Enum.Font.GothamBlack, Parent = row })
		local value = text({ Position = UDim2.new(0, 14, 0, 36), Size = UDim2.new(1, -360, 0, 28), Text = "", TextSize = 16, TextColor3 = C.gold, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Parent = row })
		local btn = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 160, 0, 44), Text = btnText, TextSize = 16, BackgroundColor3 = Color3.fromRGB(70, 90, 140), Parent = row }, onBtn)
		local btn2: TextButton? = nil
		if btn2Text and onBtn2 then
			btn2 = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -180, 0.5, 0), Size = UDim2.new(0, 150, 0, 44), Text = btn2Text, TextSize = 15, BackgroundColor3 = C.panel, Parent = row }, onBtn2)
		end
		lookRows[id] = { value = value, btn = btn, btn2 = btn2 }
	end
	header(look, "🎨 지금 꾸민 것", 0)
	lookRow("title", 1, "🏷", "머리 위 칭호", "🏆 칭호 고르기", function()
		UI.openPage("ach")
	end, "칭호 떼기", function()
		Request:FireServer("title", "")
	end)
	lookRow("mount", 2, "🐎", "탈것", "🐎 탈것 고르기", function()
		setShopTab("mount")
		refreshers.shop()
	end)
	-- 3.19.9판 업적 오라: 가진 것 (이룬 신화 업적) 을 차례로 바꿔 두른다
	lookRow("achaura", 3, "✨", "업적 오라 (신화 업적의 무협 기운)", "✨ 다음 오라", function()
		local owned = {}
		for _, au in ipairs(Config.ACH_AURAS) do
			if state and Config.auraOwned(au, state.ach, state.premium) then
				table.insert(owned, au.id)
			end
		end
		if #owned == 0 then
			UI.toast("✨ 신화 업적을 이루면 그 업적의 오라를 얻어요 (🏆 업적에서 🔴 신화 업적 보기)")
			return
		end
		local cur = state and state.achAura
		local nextId = owned[1]
		for i, id in ipairs(owned) do
			if id == cur then
				nextId = owned[i % #owned + 1]
			end
		end
		Request:FireServer("achAura", nextId)
	end, "오라 끄기", function()
		Request:FireServer("achAura", "")
	end)
	lookRow("tint", 4, "🌌", "천상 빛깔 (시그니처 장신구)", "켜기·끄기", function()
		Request:FireServer("skyTintToggle")
	end)
	lookRow("aura", 5, "💫", "천상 오라", "천궁 천상 상점", function()
		UI.toast("💫 천상 오라는 천궁 (천상계)의 천상 상점에서 천정으로 산다")
	end)

	-- 💎 로벅스 상품: 금빛 카드 (큰 그림, 이름표, 좋은 점 세 줄, 값)
	local prem = listIn("premium")
	local premiumBtns: { [string]: TextButton } = {}
	local autoBtns: { [string]: { toggle: TextButton, stat: TextButton } } = {}
	for i, it in ipairs(Config.Premium) do
		-- 3.42판: 권법 게임패스는 맨 위에 크게 (실제 모습 미리보기 · 강화 단계 · 기술)
		local sdef = it.style and Config.STYLE_BY_ID[it.style]
		local L = sdef and 262 or 138
		local card = new("Frame", { Size = UDim2.new(1, -12, 0, sdef and 340 or 150), BackgroundColor3 = it.best and Color3.fromRGB(50, 26, 80) or (it.toggle and Color3.fromRGB(20, 50, 70) or Color3.fromRGB(70, 24, 14)), LayoutOrder = sdef and (i - 100) or i, Parent = prem }, { corner(14), stroke(sdef and sdef.color2 or Color3.fromRGB(255, 200, 90), 2) })
		new("UIGradient", { Rotation = 20, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 120, 90)), Parent = card })
		if sdef then
			UIB.styleShowcase(card, sdef, L)
		else
			local badge = new("Frame", { Position = UDim2.new(0, 14, 0.5, -55), Size = UDim2.new(0, 110, 0, 110), BackgroundColor3 = Color3.fromRGB(30, 20, 10), Parent = card }, { corner(16), stroke(Color3.fromRGB(255, 220, 120), 2) })
			new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(120, 70, 20)), Transparency = NumberSequence.new(0.55, 0.85), Parent = badge })
			text({ Size = UDim2.fromScale(1, 1), Text = it.icon, TextSize = 64, TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
		end
		text({ Position = UDim2.new(0, L, 0, 10), Size = UDim2.new(1, -L - 192, 0, 32), Text = it.name, TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 225, 140), Parent = card })
		local chip = new("Frame", { Position = UDim2.new(0, L, 0, 44), Size = UDim2.new(0, 70, 0, 22), BackgroundColor3 = it.best and Color3.fromRGB(150, 90, 230) or (it.toggle and Color3.fromRGB(40, 140, 200) or Color3.fromRGB(200, 70, 40)), Parent = card }, { corner(11) })
		text({ Size = UDim2.fromScale(1, 1), Text = it.tag, TextSize = 13, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, Parent = chip })
		text({ Position = UDim2.new(0, L, 0, 72), Size = UDim2.new(1, -L - 192, 0, 72), Text = "⭐ " .. table.concat(it.lines, "\n⭐ "), TextSize = 14, TextColor3 = Color3.fromRGB(240, 225, 200), TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		premiumBtns[it.id] = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 20), Size = UDim2.new(0, 170, 0, 52), Text = "R$ " .. tostring(it.price) .. "  구매", TextSize = 20, BackgroundColor3 = Color3.fromRGB(40, 170, 80), Parent = card }, function()
			Request:FireServer("premiumBuy", it.id)
		end)
		if it.toggle then
			local tg = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 80), Size = UDim2.new(0, 82, 0, 40), Text = "켜기", TextSize = 16, BackgroundColor3 = C.panel2, Visible = false, Parent = card }, function()
				Request:FireServer("autoToggle")
			end)
			local sb = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -102, 0, 80), Size = UDim2.new(0, 82, 0, 40), Text = "골고루", TextSize = 15, BackgroundColor3 = C.panel2, Visible = false, Parent = card }, function()
				Request:FireServer("autoStat")
			end)
			autoBtns[it.id] = { toggle = tg, stat = sb }
		end
	end
	-- 3.40판 개발자 상품 (여러 번 살 수 있다)
	header(prem, "🛒 여러 번 살 수 있는 상품", 100)
	for i, it in ipairs(Config.PRODUCTS) do
		local card = new("Frame", { Size = UDim2.new(1, -12, 0, 84), BackgroundColor3 = Color3.fromRGB(46, 36, 20), LayoutOrder = 100 + i, Parent = prem }, { corner(12), stroke(Color3.fromRGB(220, 180, 90), 1.5) })
		text({ Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 64, 1, 0), Text = it.icon, TextSize = 40, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
		text({ Position = UDim2.new(0, 84, 0, 8), Size = UDim2.new(1, -290, 0, 28), Text = it.name .. (it.tag and ("  <font color=\"#7CFF8A\">" .. it.tag .. "</font>") or ""), RichText = true, TextSize = 21, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 225, 140), Parent = card })
		local line = text({ Position = UDim2.new(0, 84, 0, 40), Size = UDim2.new(1, -290, 0, 36), Text = "", TextSize = 14, TextColor3 = Color3.fromRGB(240, 225, 200), TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		local b = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0, 170, 0, 48), Text = "", TextSize = 19, BackgroundColor3 = Color3.fromRGB(40, 170, 80), Parent = card }, function()
			Request:FireServer("productBuy", it.id)
		end)
		table.insert(UI.productRows, { it = it, line = line, btn = b })
	end

	setShopTab("goods")
	refreshers.shop = function(first: boolean?)
		-- 다른 곳에서 특정 탭으로 열 때 (UI.openPage("shop", { tab = "mount" }))
		if first and pageOpt and pageOpt.tab then
			setShopTab(pageOpt.tab)
		end
		head.Text = string.format("💰 은자 %s   ·   💠 천정 %s", Config.formatNumber(state and state.coins or 0), Config.formatNumber(state and state.skyGems or 0))
		for _, m in ipairs(Config.MOUNTS) do
			local b = mountBtns[m.id]
			if b then
				local owned = state and ((state.mounts and state.mounts[m.id]) or (m.premium and state.premium and state.premium[m.premium]))
				local sel = state and state.mountSel == m.id
				local price = m.premium and ("R$ " .. tostring(Config.PREMIUM_BY_ID[m.premium].price)) or (m.achOnly and "🔒 업적 보상" or (m.gemsOnly and "💠 천궁에서" or ("💰 " .. Config.formatNumber(m.cost))))
				b.Text = sel and "✅ 고름" or (owned and "고르기" or price)
				b.BackgroundColor3 = sel and Color3.fromRGB(60, 120, 70) or (owned and Color3.fromRGB(70, 90, 140) or ((state and state.coins >= m.cost and not m.gemsOnly and not m.achOnly and not m.premium) and C.red or C.panel))
			end
		end
		for _, item in ipairs(Config.Shop) do
			local cost = Config.shopCost(item, state and state.realm or 1)
			local soldOut = false
			if item.id == "pill" then
				-- 3.95판: 경지마다 다섯 알, 살수록 비싸진다
				local n = state and state.pillN or 0
				cost = Config.pillCost(state and state.realm or 1, n)
				soldOut = n >= Config.PILL.max
			end
			local can = state and state.coins >= cost and not soldOut
			labels[item.id].Text = soldOut and "다음 경지에" or ("💰 " .. Config.formatNumber(cost) .. (item.id == "pill" and string.format(" (%d/%d)", state and state.pillN or 0, Config.PILL.max) or ""))
			labels[item.id].BackgroundColor3 = can and C.red or C.panel
		end
		local owned = state and state.premium or {}
		for id, b in pairs(premiumBtns) do
			local has = owned[id] == true
			-- 3.37판: 게임패스 번호가 아직 없으면 (gamepass = 0) 사지 못하니 '준비 중'으로
			local ready = (Config.PREMIUM_BY_ID[id].gamepass or 0) > 0
			b.Text = has and "✅ 가지고 있음" or (ready and ("R$ " .. tostring(Config.PREMIUM_BY_ID[id].price) .. "  구매") or "🔒 준비 중")
			b.BackgroundColor3 = has and Color3.fromRGB(60, 70, 60) or (ready and Color3.fromRGB(40, 170, 80) or Color3.fromRGB(80, 80, 90))
			b.AutoButtonColor = not has and ready
		end
		-- 3.42판 권법 미리보기 (처음 열 때 · 몸이 바뀌었을 때)
		UIB.refreshShowcase()
		-- 3.40판 상품 줄
		for _, row in ipairs(UI.productRows) do
			local ready = row.it.productId > 0
			row.line.Text = Config.productLine(row.it, state and state.realm or 1)
			row.btn.Text = ready and ("R$ " .. tostring(row.it.price) .. "  구매") or "🔒 준비 중"
			row.btn.BackgroundColor3 = ready and Color3.fromRGB(40, 170, 80) or Color3.fromRGB(80, 80, 90)
			row.btn.AutoButtonColor = ready
		end
		local statLabel = { all = "골고루", str = "💪 근골", vit = "❤ 체력", agi = "🍃 경공", chi = "🌀 내공" }
		for id, ab in pairs(autoBtns) do
			local has = owned[id] == true
			local on = state and state.autoOn == true
			ab.toggle.Visible = has
			ab.stat.Visible = false -- 자동 수련은 지금 하는 수련을 대신 누른다 (능력치 고르기 없음)
			ab.toggle.Text = on and "🟢 켜짐" or "⚪ 꺼짐"
			ab.toggle.BackgroundColor3 = on and Color3.fromRGB(40, 140, 70) or C.panel2
			ab.stat.Text = statLabel[state and state.autoStat or "all"] or "골고루"
		end
		-- 꾸미기 요약
		if state then
			local t = state.title and Config.ACH_BY_ID[state.title]
			lookRows.title.value.Text = (t and t.title) and ("‘" .. t.title .. "’") or "없음"
			local mt = state.mountSel and Config.MOUNT_BY_ID[state.mountSel]
			lookRows.mount.value.Text = mt and (mt.icon .. " " .. mt.name) or "없음"
			local au = state.achAura and Config.ACH_AURA_BY_ID[state.achAura]
			local nAura = 0
			for _, a2 in ipairs(Config.ACH_AURAS) do
				if Config.auraOwned(a2, state.ach, state.premium) then
					nAura += 1
				end
			end
			lookRows.achaura.value.Text = (au and (au.icon .. " " .. au.name .. " · " .. au.desc) or "없음") .. string.format("  (가짐 %d/%d)", nAura, #Config.ACH_AURAS)
			local ab2 = lookRows.achaura.btn2
			if ab2 then
				ab2.Visible = au ~= nil
			end
			local anyTint = false
			for _ in pairs(state.skyTint or {}) do
				anyTint = true
			end
			lookRows.tint.value.Text = not anyTint and "없음 (천궁 천상 상점에서 권법마다 산다)" or (state.skyTintOff and "꺼짐" or "켜짐")
			lookRows.tint.btn.Visible = anyTint
			lookRows.aura.value.Text = state.skyAura and "가짐 (늘 켜져 있다)" or "없음"
			lookRows.aura.btn.Visible = not state.skyAura
			local tb2 = lookRows.title.btn2
			if tb2 then
				tb2.Visible = t ~= nil
			end
		end
		local mr = refreshers.manuals
		if mr then
			mr()
		end
	end
end

------------------------------------------------------------------------
-- 심법 (내공 수련서): 뽑기, 세 칸에 끼우기
------------------------------------------------------------------------
local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
end
local function manualLine(id: string, r: number): string
	local m = Config.MANUAL_BY_ID[id]
	local R = Config.MANUAL_RARITY[r]
	if not m or not R then
		return ""
	end
	return string.format('%s <font color="%s"><b>[%s] %s</b></font>  %s %.1f%%', m.icon, hex(R.color), R.name, m.name, m.desc, Config.manualValue(id, r) * 100)
end
local manualAuto = false
local manualAutoBtn: TextButton? = nil
local manualAutoTotal: { number } = {}
local function canDraw10(): boolean
	if not state then
		return false
	end
	local sc = state.scrolls or 0
	return sc >= 10 or (state.coins or 0) >= (10 - sc) * Config.manualCoins(state.realm or 1)
end
function UI.setManualAuto(on: boolean)
	if on and not canDraw10() then
		UI.toast("자동 뽑기: 두루마리나 은자가 모자라요")
		on = false
	end
	if on == manualAuto then
		return
	end
	manualAuto = on
	local b = manualAutoBtn
	if b then
		b.Text = on and "🔁 자동: 켜짐" or "🔁 자동: 꺼짐"
		b.BackgroundColor3 = on and Color3.fromRGB(60, 140, 80) or C.panel2
	end
	if not on then
		-- 끝날 때 모아서 한 줄로
		local parts = {}
		for i = #Config.MANUAL_RARITY, 1, -1 do
			local c = manualAutoTotal[i] or 0
			if c > 0 then
				table.insert(parts, Config.MANUAL_RARITY[i].name .. " " .. c)
			end
		end
		if #parts > 0 then
			UI.toast("🔁 자동 뽑기 끝: " .. table.concat(parts, " · "))
		end
		manualAutoTotal = {}
		return
	end
	task.spawn(function()
		while manualAuto do
			if not canDraw10() then
				UI.setManualAuto(false)
				break
			end
			Request:FireServer("manualDraw", 10, true)
			task.wait(1.1)
		end
	end)
end
-- 자동 뽑기 한 번(10번)의 결과: 좋은 것이 나오면 크게, 아니면 짧게
function UI.manualAutoResult(data: any)
	if data.stop then
		UI.setManualAuto(false)
		return
	end
	for i, c in ipairs(data.counts or {}) do
		manualAutoTotal[i] = (manualAutoTotal[i] or 0) + c
	end
	local best = data.best or 1
	local R = Config.MANUAL_RARITY[best]
	if R and best >= 4 then
		UI.toast(string.format("🔁 자동 뽑기: [%s] 등장! (새로 얻거나 오른 심법 %d)", R.name, data.ups or 0))
	end
end
function UIB.buildManuals()
	-- 3.17.4판: 따로 창 대신 만물상의 심법 탭에
	local page = shopTabFrames.manuals
	if not page then
		return
	end
	local D = Config.MANUAL_DRAW
	local head = text({ Size = UDim2.new(1, -440, 0, 52), TextSize = 16, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, TextScaled = true, Parent = page })
	new("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 9, Parent = head })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -292, 0, 0), Size = UDim2.new(0, 136, 0, 48), Text = "📜 1번 뽑기", TextSize = 17, BackgroundColor3 = Color3.fromRGB(150, 100, 40) }, function()
		Request:FireServer("manualDraw", 1)
	end).Parent = page
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -148, 0, 0), Size = UDim2.new(0, 136, 0, 48), Text = "📜 10번 뽑기", TextSize = 17, BackgroundColor3 = Color3.fromRGB(190, 120, 30) }, function()
		Request:FireServer("manualDraw", 10)
	end).Parent = page
	-- 2.6판: 자동 뽑기 (켜 두면 두루마리·은자가 남는 동안 10번씩 연출 없이 뽑는다)
	local autoBtn: TextButton
	autoBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 136, 0, 48), Text = "🔁 자동: 꺼짐", TextSize = 17, BackgroundColor3 = C.panel2 }, function()
		UI.setManualAuto(not manualAuto)
	end)
	autoBtn.Parent = page
	manualAutoBtn = autoBtn
	-- 끼운 세 칸
	local slotRow = new("Frame", { Position = UDim2.new(0, 0, 0, 58), Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1, Parent = page })
	new("UIGridLayout", { CellSize = UDim2.new(1 / (D.slots + 1), -8, 1, 0), CellPadding = UDim2.new(0, 8, 0, 0), Parent = slotRow })
	local slots = {}
	-- 3.38판: 넷째 칸 (게임패스). 없으면 잠긴 칸으로 보인다
	for i = 1, D.slots + 1 do
		local card = new("Frame", { BackgroundColor3 = C.panel2, Parent = slotRow }, { corner(10), stroke(C.line, 1.5) })
		local l = text({ Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 1, -8), TextSize = 15, RichText = true, Text = "", Parent = card })
		local b = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -6), Size = UDim2.new(0, 60, 0, 26), Text = "빼기", TextSize = 13, BackgroundColor3 = C.panel, Parent = card }, function()
			local id = state and state.equip and state.equip[i]
			if id then
				Request:FireServer("manualUnequip", id)
			end
		end)
		slots[i] = { card = card, label = l, btn = b }
	end
	local list = scroller(page, UDim2.new(1, 0, 1, -172), UDim2.new(0, 0, 0, 142))
	new("UIListLayout", { Padding = UDim.new(0, 6), Parent = list })
	local rows = {}
	for _, m in ipairs(Config.MANUALS) do
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 44), BackgroundColor3 = C.panel, Parent = list }, { corner(8), stroke(C.line, 1) })
		local l = text({ Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -250, 1, 0), TextSize = 15, RichText = true, Parent = row })
		local b = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 100, 0, 32), Text = "끼우기", TextSize = 14, Parent = row }, function()
			if not state or not state.manuals or not state.manuals[m.id] then
				return
			end
			Request:FireServer(table.find(state.equip or {}, m.id) and "manualUnequip" or "manualEquip", m.id)
		end)
		-- 3.12판: 천정으로 등급을 한 칸 확정으로 올린다
		local up = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -116, 0.5, 0), Size = UDim2.new(0, 112, 0, 32), Text = "💠 올리기", TextSize = 13, BackgroundColor3 = Color3.fromRGB(50, 100, 170), Parent = row }, function()
			if state and state.manuals and state.manuals[m.id] then
				Request:FireServer("manualRefine", m.id)
			end
		end)
		rows[m.id] = { label = l, btn = b, up = up }
	end
	local rates = {}
	for _, R in ipairs(Config.MANUAL_RARITY) do
		table.insert(rates, string.format('<font color="%s">%s %g%%</font>', hex(R.color), R.name, R.rate * 100))
	end
	text({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 22), TextSize = 13, RichText = true, TextColor3 = C.dim, Text = "확률: " .. table.concat(rates, " · ") .. string.format("  ·  %d번 안에 전설 이상이 한 번은 나온다", D.pity), Parent = page })
	refreshers.manuals = function()
		if not state then
			return
		end
		head.Text = string.format("📜 두루마리 <b>%d</b>개 · <font color=\"#96E6FF\">💠 천정 %s (💠 올리기: 고른 심법을 확정으로 한 등급 위로)</font>\n<font color=\"#FFD25A\">전설 보장까지 %d번</font>  <font color=\"#C8B9A5\">(두루마리가 없으면 한 번에 💰 %s)</font>", state.scrolls or 0, Config.formatNumber(state.skyGems or 0), math.max(1, D.pity - (state.pity or 0)), Config.formatNumber(Config.manualCoins(state.realm or 1)))
		local equip = state.equip or {}
		for i, sl in ipairs(slots) do
			local id = equip[i]
			local r = id and state.manuals and state.manuals[id]
			local locked = i > Config.manualSlots(state.premium and state.premium.slot4 == true)
			if locked then
				sl.label.Text = string.format('<b>%d칸</b>\n<font color="#FFD25A">🔒 📜 심법 넷째 칸 게임패스</font>', i)
				sl.btn.Visible = false
			else
				sl.label.Text = (id and r) and (string.format("<b>%d칸</b>\n", i) .. manualLine(id, r)) or string.format('<b>%d칸</b>\n<font color="#9A8C7A">비어 있음 (아래에서 끼우기)</font>', i)
				sl.btn.Visible = id ~= nil
			end
		end
		for _, m in ipairs(Config.MANUALS) do
			local row = rows[m.id]
			local r = state.manuals and state.manuals[m.id]
			if r then
				row.label.Text = manualLine(m.id, r)
				local on = table.find(equip, m.id) ~= nil
				row.btn.Visible = true
				row.btn.Text = on and "✅ 빼기" or "끼우기"
				row.btn.BackgroundColor3 = on and Color3.fromRGB(60, 120, 70) or C.panel2
				local cost = Config.SKY_REFINE[r]
				row.up.Visible = true
				row.up.Text = cost and ("💠 " .. cost .. " ▲") or "천상 (끝)"
				row.up.BackgroundColor3 = (cost and (state.skyGems or 0) >= cost) and Color3.fromRGB(50, 100, 170) or C.panel
			else
				row.label.Text = string.format('<font color="#8A7C6A">%s %s · %s (아직 없음)</font>', m.icon, m.name, m.desc)
				row.btn.Visible = false
				row.up.Visible = false
			end
		end
	end
end

-- 뽑기 결과: 연출 (두루마리가 터지고 카드가 뒤집힌다) 뒤에 심법 창으로
local Gacha: any = nil
function UI.manualReveal(results: { any })
	Gacha = Gacha or require(script.Parent:WaitForChild("Gacha"))
	window.Visible = false
	Gacha.play(results, function()
		UI.openPage("shop", { tab = "manuals" })
	end)
end

------------------------------------------------------------------------
-- 3.99.32판 후원: 힘은 오르지 않는다. 이름 앞에 💝, 후원 순위에 이름이 오른다
------------------------------------------------------------------------
local donorLabel: TextLabel? = nil
function UI.setDonors(list: any)
	if not donorLabel then
		return
	end
	local lines = {}
	for i, row in ipairs(type(list) == "table" and list or {}) do
		table.insert(lines, string.format("%d. %s  ·  R$ %s", i, tostring(row.name), Config.formatNumber(tonumber(row.amount) or 0)))
	end
	donorLabel.Text = #lines > 0 and table.concat(lines, "\n") or "아직 후원한 사람이 없다. 첫 이름이 되어 주세요"
end
function UIB.buildDonate()
	local page = makePage("donate")
	text({ Size = UDim2.new(1, 0, 0, 48), TextSize = 16, TextColor3 = Color3.fromRGB(255, 220, 200), TextYAlignment = Enum.TextYAlignment.Top, Text = "권왕을 아껴 주셔서 고맙습니다. 후원은 게임을 계속 만드는 데 쓰입니다. 힘은 오르지 않고, 이름 앞에 💝가 붙고 후원 순위에 이름이 오릅니다", Parent = page })
	local left = scroller(page, UDim2.new(0.55, -6, 1, -56), UDim2.new(0, 0, 0, 54))
	new("UIListLayout", { Padding = UDim.new(0, 8), Parent = left })
	for _, d in ipairs(Config.DONATIONS) do
		local card = new("Frame", { Size = UDim2.new(1, -12, 0, 64), BackgroundColor3 = Color3.fromRGB(56, 30, 40), Parent = left }, { corner(10), stroke(Color3.fromRGB(255, 150, 180), 1.2) })
		text({ Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 48, 1, 0), Text = d.icon, TextSize = 32, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
		text({ Position = UDim2.new(0, 66, 0, 0), Size = UDim2.new(1, -230, 1, 0), Text = d.name, TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 225, 235), Parent = card })
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 150, 0, 44), Text = d.productId > 0 and ("💝 R$ " .. d.price) or "준비 중", TextSize = 18, BackgroundColor3 = d.productId > 0 and Color3.fromRGB(220, 80, 120) or C.panel, Parent = card }, function()
			Request:FireServer("productBuy", d.id)
		end)
	end
	local right = new("Frame", { Position = UDim2.new(0.55, 6, 0, 54), Size = UDim2.new(0.45, -6, 1, -56), BackgroundColor3 = Color3.fromRGB(40, 24, 30), Parent = page }, { corner(10), stroke(Color3.fromRGB(255, 150, 180), 1.2) })
	text({ Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(1, -24, 0, 28), Text = "💝 후원 순위", TextSize = 21, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 200, 220), Parent = right })
	local mine = text({ Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 22), TextSize = 15, TextColor3 = C.dim, Parent = right })
	donorLabel = text({ Position = UDim2.new(0, 12, 0, 66), Size = UDim2.new(1, -24, 1, -74), TextSize = 16, TextYAlignment = Enum.TextYAlignment.Top, Text = "불러오는 중...", Parent = right })
	refreshers.donate = function(fresh: boolean?)
		mine.Text = string.format("내 후원: R$ %s", Config.formatNumber((state and state.donated) or 0))
		if fresh then
			Request:FireServer("donors")
		end
	end
end

------------------------------------------------------------------------
-- 3.99.31판 무공 비급: 모은 장 · 해독 퍼즐 (조각 = 권법 한자 이름의 글자. 두 조각을 차례로 누르면 자리를 바꾸고, 고른 조각을 한 번 더 누르면 돌린다)
------------------------------------------------------------------------
function UIB.buildManuscripts()
	local page = makePage("manuscripts")
	text({ Size = UDim2.new(1, 0, 0, 28), TextSize = 15, TextColor3 = C.dim, Text = "보스가 떨어뜨린 찢어진 비급을 모두 모으면 해독할 수 있다. 조각 둘을 차례로 누르면 자리가 바뀌고, 고른 조각을 한 번 더 누르면 돈다", Parent = page })
	local list = scroller(page, UDim2.new(1, 0, 1, -36), UDim2.new(0, 0, 0, 34))
	new("UIListLayout", { Padding = UDim.new(0, 10), Parent = list })
	local rows: { any } = {}
	local function chars(str: string): { string }
		local t = {}
		for _, cp in utf8.codes(str) do
			table.insert(t, utf8.char(cp))
		end
		return t
	end
	for _, M in ipairs(Config.MANUSCRIPTS) do
		local st = Config.STYLE_BY_ID[M.style]
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 200), BackgroundColor3 = Color3.fromRGB(38, 32, 26), Parent = list }, { corner(10), stroke(Color3.fromRGB(200, 170, 120), 1.2) })
		local title = text({ Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -28, 0, 28), TextSize = 21, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(240, 220, 170), Parent = row })
		local sub = text({ Position = UDim2.new(0, 14, 0, 38), Size = UDim2.new(1, -28, 0, 36), TextSize = 14, TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top, Parent = row })
		local board = new("Frame", { Position = UDim2.new(0, 14, 0, 80), Size = UDim2.new(1, -200, 0, 104), BackgroundTransparency = 1, Parent = row })
		local glyphs = chars(st.hanja or st.name)
		local n = math.min(M.pages, #glyphs)
		local order, rot = {}, {}
		local selected: number? = nil
		local tiles: { TextButton } = {}
		local solveBtn
		local function solved(): boolean
			for i = 1, n do
				if order[i] ~= i or rot[i] % 4 ~= 0 then
					return false
				end
			end
			return true
		end
		local function draw()
			for i, b in ipairs(tiles) do
				b.Text = glyphs[order[i]] or "?"
				b.Rotation = (rot[i] % 4) * 90
				b.BackgroundColor3 = selected == i and Color3.fromRGB(200, 150, 60) or Color3.fromRGB(230, 215, 180)
			end
			if solveBtn then
				solveBtn.Visible = solved()
			end
		end
		for i = 1, n do
			order[i], rot[i] = i, 0
			local b = button({ Position = UDim2.new(0, (i - 1) * 96, 0, 4), Size = UDim2.new(0, 88, 0, 88), TextSize = 48, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(40, 25, 15), BackgroundColor3 = Color3.fromRGB(230, 215, 180), Parent = board }, function()
				if selected == nil then
					selected = i
				elseif selected == i then
					rot[i] += 1
					selected = nil
				else
					order[i], order[selected] = order[selected], order[i]
					rot[i], rot[selected] = rot[selected], rot[i]
					selected = nil
				end
				draw()
			end)
			tiles[i] = b
		end
		-- 섞기: 자리를 뒤섞고 몇 개는 돌려 놓는다
		local function shuffle()
			for i = n, 2, -1 do
				local j = math.random(i)
				order[i], order[j] = order[j], order[i]
			end
			for i = 1, n do
				rot[i] = math.random(0, 3)
			end
			if solved() then
				rot[1] = 1
			end
			selected = nil
			draw()
		end
		shuffle()
		solveBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.new(0, 170, 0, 50), Text = "📜 해독 완료", TextSize = 18, BackgroundColor3 = Color3.fromRGB(70, 150, 90), Visible = false, Parent = row }, function()
			if solved() then
				Request:FireServer("decode", M.id)
			end
		end)
		local status = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 84), Size = UDim2.new(0, 170, 0, 60), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, RichText = true, Parent = row })
		table.insert(rows, { M = M, st = st, title = title, sub = sub, board = board, status = status, solveBtn = solveBtn, shuffle = shuffle, n = n })
	end
	refreshers.manuscripts = function(fresh: boolean?)
		local s = state or {}
		for _, it in ipairs(rows) do
			local M, st = it.M, it.st
			local have = (s.pages and s.pages[M.id]) or 0
			local got = 0
			local marks = {}
			for i = 1, M.pages do
				local on = bit32.band(have, bit32.lshift(1, i - 1)) ~= 0
				got += on and 1 or 0
				table.insert(marks, on and "■" or "□")
			end
			local owned = s.styles and table.find(s.styles, M.style) ~= nil
			local full = got >= M.pages
			local names = {}
			for _, b in ipairs(M.bosses) do
				local bd = Config.Bosses[b]
				table.insert(names, bd and (string.split(bd.name, " · ")[1]) or b)
			end
			it.title.Text = string.format("📜 %s  %s", M.name, table.concat(marks, ""))
			it.sub.Text = owned and string.format("해독함 · %s %s을(를) 익혔다", st.icon, st.name) or ((full and "다 모았다! 조각을 바르게 맞추면 숨은 권법이 열린다" or "떨어뜨리는 보스: " .. table.concat(names, " · ")))
			it.board.Visible = full and not owned
			it.status.Text = owned and '<font color="#8CE68C">✔ 해독</font>' or string.format("%d / %d장", got, M.pages)
			if not (full and not owned) then
				it.solveBtn.Visible = false
			elseif fresh then
				it.shuffle()
			end
		end
	end
end

------------------------------------------------------------------------
-- 3.99.30판 문하생: 제자 들이기 · 일 맡기기 · 가져온 것 받기 (문하생 마당 게시판에서 열린다)
------------------------------------------------------------------------
function UIB.buildDisciple()
	local page = makePage("disciple")
	local D = Config.DISCIPLE
	local title = text({ Size = UDim2.new(1, 0, 0, 34), TextSize = 24, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 220, 150), Parent = page })
	local info = text({ Position = UDim2.new(0, 0, 0, 38), Size = UDim2.new(1, 0, 0, 48), TextSize = 16, TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top, RichText = true, Parent = page })
	local jobs: { [string]: TextButton } = {}
	local JOBS = {
		{ "train", "🥋 수련", "제자 경지가 빨리 오른다" },
		{ "gather", "🌿 채집", "천상 재료 · 비급 조각" },
		{ "errand", "📦 심부름", "은자" },
		{ "hell", "🔥 지옥 원정", "셋 다 많이 · 다칠 수 있다" },
	}
	for i, j in ipairs(JOBS) do
		local b = button({ Position = UDim2.new((i - 1) / 4, 4, 0, 96), Size = UDim2.new(1 / 4, -8, 0, 70), Text = j[2] .. "\n" .. j[3], TextSize = 16, BackgroundColor3 = C.panel, Parent = page }, function()
			Request:FireServer("disciple", "job", j[1])
		end)
		jobs[j[1]] = b
	end
	local pending = text({ Position = UDim2.new(0, 0, 0, 176), Size = UDim2.new(1, 0, 0, 52), TextSize = 16, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = page })
	local claim = button({ Position = UDim2.new(0, 4, 0, 236), Size = UDim2.new(0.5, -8, 0, 56), Text = "🎁 가져온 것 받기", TextSize = 19, BackgroundColor3 = Color3.fromRGB(200, 140, 50), Parent = page }, function()
		Request:FireServer("disciple", "claim")
	end)
	local hire = button({ Position = UDim2.new(0.5, 4, 0, 236), Size = UDim2.new(0.5, -8, 0, 56), Text = "🧑‍🎓 제자 들이기", TextSize = 19, BackgroundColor3 = Color3.fromRGB(70, 130, 90), Parent = page }, function()
		Request:FireServer("disciple", "hire")
	end)
	local nameBtn = button({ Position = UDim2.new(0, 4, 0, 300), Size = UDim2.new(1 / 3, -8, 0, 44), Text = "✏ 이름 바꾸기", TextSize = 15, Parent = page }, function()
		Request:FireServer("disciple", "name")
	end)
	local robeBtn = button({ Position = UDim2.new(1 / 3, 4, 0, 300), Size = UDim2.new(1 / 3, -8, 0, 44), Text = "👘 옷 빛깔", TextSize = 15, Parent = page }, function()
		Request:FireServer("disciple", "robe")
	end)
	local styleBtn = button({ Position = UDim2.new(2 / 3, 4, 0, 300), Size = UDim2.new(1 / 3, -8, 0, 44), Text = "🥋 지금 내 권법 가르치기", TextSize = 15, Parent = page }, function()
		if state and state.style then
			Request:FireServer("disciple", "style", state.style)
		end
	end)
	-- 3.99.61판 동행: 데리고 다니기 / 마당으로
	local followBtn = button({ Position = UDim2.new(0, 4, 0, 352), Size = UDim2.new(1, -8, 0, 50), Text = "🚶 데리고 다니기 (곁의 적과 함께 싸운다)", TextSize = 17, BackgroundColor3 = Color3.fromRGB(70, 110, 160), Parent = page }, function()
		Request:FireServer("disciple", "follow")
	end)
	-- 3.99.99판 문하생 명부: 다음 제자로 바꿔 든다 (환생 2번 · 5번에 자리가 하나씩 는다)
	local nextBtn = button({ Position = UDim2.new(0, 4, 0, 410), Size = UDim2.new(1, -8, 0, 44), Text = "▶ 다음 제자로", TextSize = 16, Parent = page }, function()
		Request:FireServer("disciple", "next")
	end)
	refreshers.disciple = function()
		local s = state or {}
		local d = s.disciple
		local count, slots = d and d.count or 0, d and d.slots or 1
		nextBtn.Visible = d ~= nil and count > 1
		followBtn.Visible = d ~= nil
		if d then
			followBtn.Text = d.follow and "🏠 마당으로 돌려보내기" or "🚶 데리고 다니기 (곁의 적과 함께 싸운다)"
			followBtn.BackgroundColor3 = d.follow and Color3.fromRGB(120, 90, 60) or Color3.fromRGB(70, 110, 160)
		end
		hire.Visible = d == nil or count < slots
		hire.Text = d == nil and "🧑‍🎓 제자 들이기" or string.format("🧑‍🎓 제자 한 명 더 (%d/%d)", count, slots)
		claim.Visible = d ~= nil
		-- 가져온 것 받기 · 한 명 더 들이기가 함께 보이면 반씩 (하나만이면 그 자리 그대로)
		nameBtn.Visible, robeBtn.Visible, styleBtn.Visible = d ~= nil, d ~= nil, d ~= nil
		for _, b in pairs(jobs) do
			b.Visible = d ~= nil
		end
		if not d then
			title.Text = "🧑‍🎓 아직 제자가 없다"
			info.Text = string.format("제자를 들이면 내가 없을 때도 맡긴 일을 한다 (열두 시간까지 쌓인다). 들이는 값: 은자 %s", Config.formatNumber(D.hireShares * Config.productCoins(s.realm or 1)))
			pending.Text = ""
			return
		end
		local realm = Config.Realms[math.clamp(d.lv, 1, #Config.Realms)]
		local st = Config.STYLE_BY_ID[d.style or ""]
		title.Text = string.format("🧑‍🎓 %s · %s  (제자 %d/%d)", d.name, realm and realm.name or "", count, slots)
		info.Text = string.format("경지 %d/%d · 수련 %d/%d · 익힌 권법 %s", d.lv, D.maxLv, d.xp, d.need, st and (st.icon .. " " .. st.name) or "")
		for id, b in pairs(jobs) do
			b.BackgroundColor3 = d.job == id and Color3.fromRGB(200, 140, 50) or C.panel
		end
		local y = Config.discipleYield(d, d.away or 0)
		local parts = { string.format("수련 +%d", math.floor(y.xp)) }
		if y.mats >= 1 then
			table.insert(parts, string.format("천상 재료 약 %d", math.floor(y.mats)))
		end
		if y.shards >= 1 then
			table.insert(parts, string.format("🧩 약 %d", math.floor(y.shards)))
		end
		if y.shares > 0 then
			table.insert(parts, "💰 " .. Config.formatNumber(math.floor(y.shares * Config.productCoins(s.realm or 1))))
		end
		local h = math.floor(math.min(d.away or 0, D.capSec) / 3600)
		local m = math.floor(math.min(d.away or 0, D.capSec) % 3600 / 60)
		pending.Text = string.format('<font color="#FFD27A">쌓인 것 (%d시간 %d분%s)</font>\n%s', h, m, (d.away or 0) >= D.capSec and ", 가득" or "", table.concat(parts, "  ·  "))
		-- 3.99.56판: 지옥에서 다쳐 쉬는 중이면 그것부터
		if (d.rest or 0) > 0 then
			pending.Text = string.format('<font color="#FF8C78">🩹 지옥에서 다쳐 쉬는 중 (%d시간 %d분 남음)</font>', math.floor(d.rest / 3600), math.floor(d.rest % 3600 / 60))
		elseif d.job == "hell" then
			pending.Text ..= string.format('\n<font color="#FF8C78">🔥 한 시간마다 %d%% 확률로 다친다 (다치면 그때까지 것만, %d시간 쉰다)</font>', math.floor(D.hell.injury * 100 + 0.5), math.floor(D.hell.rest / 3600))
		end
	end
end

------------------------------------------------------------------------
-- 3.99.23판 권법 제작소: 재료를 녹여 새 권법을 벼린다 (마을 남서쪽 단로에서 열린다)
------------------------------------------------------------------------
function UIB.buildForge()
	local page = makePage("forge")
	local head = text({ Size = UDim2.new(1, 0, 0, 30), TextSize = 16, TextColor3 = C.dim, RichText = true, Parent = page })
	local list = scroller(page, UDim2.new(1, 0, 1, -40), UDim2.new(0, 0, 0, 38))
	new("UIListLayout", { Padding = UDim.new(0, 10), Parent = list })
	local rows: { any } = {}
	local SLOT_NAME = { E = "E", R = "R", G = "오의", X = "초 오의" }
	local function hex(c: Color3): string
		return string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
	end
	for _, r in ipairs(Config.FORGE) do
		local st = Config.STYLE_BY_ID[r.style]
		local gc = Config.GRADE_COLOR[st.grade] or C.gold
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 176), BackgroundColor3 = Color3.fromRGB(34, 26, 22), Parent = list }, { corner(10), stroke(gc, 1.5) })
		local title = text({ Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -200, 0, 30), TextSize = 22, Font = Enum.Font.GothamBlack, RichText = true, TextColor3 = st.color, Parent = row })
		local gradeTag = st.grade == "신" and ("<b>" .. UI.godText("신 등급") .. "</b>") or string.format('<font color="%s">[%s]</font>', hex(gc), st.grade)
		title.Text = st.icon .. " " .. st.name .. "  " .. gradeTag
		local skills = {}
		for _, k in ipairs({ "E", "R", "G", "X" }) do
			local mv = st.skills[k]
			if mv then
				table.insert(skills, SLOT_NAME[k] .. " " .. mv.name)
			end
		end
		text({ Position = UDim2.new(0, 14, 0, 40), Size = UDim2.new(1, -200, 0, 20), TextSize = 15, TextColor3 = Color3.fromRGB(255, 220, 160), Text = table.concat(skills, "  ·  "), Parent = row })
		text({ Position = UDim2.new(0, 14, 0, 62), Size = UDim2.new(1, -200, 0, 44), TextSize = 14, TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top, Text = st.desc, Parent = row })
		local need = text({ Position = UDim2.new(0, 14, 0, 110), Size = UDim2.new(1, -200, 0, 58), TextSize = 14, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = row })
		local btn = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 168, 0, 54), Text = "⚒ 벼리기", TextSize = 19, BackgroundColor3 = C.panel, Parent = row }, function()
			local s0 = state or {}
			local have = s0.styles and table.find(s0.styles, r.style) ~= nil
			Request:FireServer(have and "refine" or "forge", r.style)
		end)
		table.insert(rows, { r = r, st = st, need = need, btn = btn })
	end
	refreshers.forge = function()
		local s = state or {}
		local realm = s.realm or 1
		head.Text = "🔥 세 사부의 기술을 한 몸에 녹인 권법. 재료와 은자는 벼리는 순간 녹아 사라진다"
		for _, it in ipairs(rows) do
			local r, st = it.r, it.st
			local owned = s.styles and table.find(s.styles, st.id) ~= nil
			local lv = (s.refine and s.refine[st.id]) or 0
			local parts = {}
			local ok = true
			-- 3.99.28판: 익힌 뒤에는 정련 값을 보인다
			local cost = owned and Config.refineCost(r, lv) or nil
			local function req(label: string, have: number, want: number, fmt: boolean?)
				local good = have >= want
				ok = ok and good
				local h = fmt and Config.formatNumber(have) or tostring(have)
				local w = fmt and Config.formatNumber(want) or tostring(want)
				table.insert(parts, string.format('<font color="%s">%s %s/%s</font>', good and "#8CE68C" or "#FF8C78", label, h, w))
			end
			if cost then
				if lv >= Config.REFINE.max then
					table.insert(parts, string.format('<font color="#FFD27A">🔨 정련 +%d · 피해 +%d%% (끝)</font>', lv, math.floor(lv * Config.REFINE.dmg * 100 + 0.5)))
				else
					table.insert(parts, string.format('<font color="#FFD27A">🔨 정련 +%d → +%d · 피해 +%d%%</font>', lv, lv + 1, math.floor((lv + 1) * Config.REFINE.dmg * 100 + 0.5)))
					req("🧩 비급 조각", s.shards or 0, cost.shards)
					req("💠 천정", s.skyGems or 0, cost.gems, true)
					for _, M in ipairs(Config.SKY_MATS) do
						local n = cost.mats[M.id]
						if n then
							req(M.icon .. " " .. M.name, (s.mats and s.mats[M.id]) or 0, n)
						end
					end
					req("💰 은자", s.coins or 0, cost.coinShares * Config.productCoins(realm), true)
				end
				it.need.Text = table.concat(parts, "   ")
				it.btn.Text = lv >= Config.REFINE.max and "✔ +" .. lv or string.format("🔨 정련 +%d", lv + 1)
				it.btn.BackgroundColor3 = lv >= Config.REFINE.max and Color3.fromRGB(50, 110, 70) or (ok and Color3.fromRGB(200, 110, 40) or C.panel)
				continue
			end
			req("♻ 환생", s.rebirth or 0, r.rebirth)
			for _, sid in ipairs(r.needStyles or {}) do
				local ns = Config.STYLE_BY_ID[sid]
				local have = s.styles and table.find(s.styles, sid) ~= nil
				ok = ok and have
				table.insert(parts, string.format('<font color="%s">%s %s</font>', have and "#8CE68C" or "#FF8C78", ns and ns.icon or "🥋", ns and ns.name or sid))
			end
			req("🧩 비급 조각", s.shards or 0, r.shards)
			req("💠 천정", s.skyGems or 0, r.gems, true)
			for _, M in ipairs(Config.SKY_MATS) do
				local n = r.mats[M.id]
				if n then
					req(M.icon .. " " .. M.name, (s.mats and s.mats[M.id]) or 0, n)
				end
			end
			req("💰 은자", s.coins or 0, Config.forgeCoins(r, realm), true)
			if r.hidden == "ink" then
				table.insert(parts, '<font color="#B9A8FF">🖌 이 단로에서는 벼려지지 않는다. 먹물이 땅 밑으로 스며드는 곳을 찾아라</font>')
			end
			it.need.Text = table.concat(parts, "   ")
			if owned then
				it.btn.Text = "✔ 익힘"
				it.btn.BackgroundColor3 = Color3.fromRGB(50, 110, 70)
			else
				it.btn.Text = "⚒ 벼리기"
				it.btn.BackgroundColor3 = ok and Color3.fromRGB(200, 110, 40) or C.panel
			end
		end
	end
end

------------------------------------------------------------------------
-- 천상 상점: 천궁에서만 열린다 (천정으로 산다)
------------------------------------------------------------------------
function UIB.buildSkyShop()
	local page = makePage("skyshop")
	local head = text({ Size = UDim2.new(1, -190, 0, 30), TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(150, 230, 255), Parent = page })
	-- 3.12판: 천상 빛깔 켜기·끄기
	local tintBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 0), Size = UDim2.new(0, 180, 0, 32), Text = "🌌 빛깔: 켜짐", TextSize = 14, BackgroundColor3 = Color3.fromRGB(60, 90, 150), Parent = page }, function()
		Request:FireServer("skyTintToggle")
	end)
	local list = scroller(page, UDim2.new(1, 0, 1, -40), UDim2.new(0, 0, 0, 38))
	new("UIListLayout", { Padding = UDim.new(0, 8), Parent = list })
	local btns: { [string]: TextButton } = {}
	for _, it in ipairs(Config.SKY_SHOP) do
		local row = new("Frame", { Size = UDim2.new(1, -12, 0, 70), BackgroundColor3 = Color3.fromRGB(30, 36, 60), Parent = list }, { corner(10), stroke(Color3.fromRGB(150, 230, 255), 1) })
		text({ Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -200, 0, 28), Text = it.icon .. " " .. it.name, TextSize = 20, Font = Enum.Font.GothamBlack, Parent = row })
		text({ Position = UDim2.new(0, 14, 0, 36), Size = UDim2.new(1, -200, 0, 26), Text = it.desc, TextSize = 14, TextColor3 = C.dim, Parent = row })
		btns[it.id] = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 160, 0, 46), Text = "💠 " .. it.cost, TextSize = 18, BackgroundColor3 = Color3.fromRGB(60, 120, 200), Parent = row }, function()
			Request:FireServer("skyBuy", it.id)
		end)
	end
	refreshers.skyshop = function()
		local g = state and state.skyGems or 0
		local matsTxt = {}
		for _, M in ipairs(Config.SKY_MATS) do
			table.insert(matsTxt, M.icon .. " " .. tostring((state and state.mats and state.mats[M.id]) or 0))
		end
		head.Text = string.format("💠 천정 %s  ·  천상계의 적·보스·운석 수호수가 떨어뜨린다%s  ·  초월 재료 %s", Config.formatNumber(g), (state and (state.skyBuffLeft or 0) > 0) and string.format("  ·  ✨ 영약 %d초", state.skyBuffLeft) or "", table.concat(matsTxt, " "))
		local cur = state and Config.STYLE_BY_ID[state.style or ""]
		local tinted = state and state.skyTint and state.style and state.skyTint[state.style]
		for _, it in ipairs(Config.SKY_SHOP) do
			local owned = (it.id == "cloudmount" and state and state.mounts and state.mounts.cloud)
				or (it.id == "skyaura" and state and state.skyAura)
				or (it.id == "skytint" and tinted)
			local btn = btns[it.id]
			if owned then
				btn.Text = it.id == "skytint" and "✔ 이 권법은 완료" or "✔ 가짐"
				btn.BackgroundColor3 = Color3.fromRGB(50, 110, 70)
			elseif it.id == "skytint" and not Config.hasGear(cur) then
				btn.Text = "장신구 권법만"
				btn.BackgroundColor3 = C.panel
			else
				btn.Text = "💠 " .. it.cost
				btn.BackgroundColor3 = g >= it.cost and Color3.fromRGB(60, 120, 200) or C.panel
			end
		end
		local anyTint = false
		for _ in pairs(state and state.skyTint or {}) do
			anyTint = true
		end
		tintBtn.Visible = anyTint
		tintBtn.Text = (state and state.skyTintOff) and "🌌 빛깔: 꺼짐" or "🌌 빛깔: 켜짐"
	end
end

------------------------------------------------------------------------
-- 천층탑: 지금 층과 나가기
------------------------------------------------------------------------
local towerFrame: Frame? = nil
local towerLabel: TextLabel? = nil
UI.towerActive = false
function UI.setTower(data: any?)
	UI.towerActive = data ~= nil
	if not towerFrame then
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 132), Size = UDim2.new(0, 420, 0, 46), BackgroundColor3 = Color3.fromRGB(20, 14, 10), BackgroundTransparency = 0.2, Visible = false, Parent = gui }, { corner(10), stroke(C.gold, 1.5) })
		scaled(f)
		towerLabel = text({ Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -120, 1, 0), TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, Parent = f })
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 96, 0, 32), Text = "🚪 나가기", TextSize = 15, BackgroundColor3 = C.red, Parent = f }, function()
			Request:FireServer("towerLeave")
		end)
		towerFrame = f
	end
	local f = towerFrame :: Frame
	f.Visible = data ~= nil
	if data and towerLabel then
		if data.geop then
			towerLabel.Text = string.format("☸ 천겁 %d겁%s  ·  최고 %d겁", data.floor or 1, (data.affix or 0) > 0 and string.format("  ·  겁화 %d겹", data.affix) or "", data.best or 0)
		elseif data.nightmare then
			towerLabel.Text = string.format("😈 악몽 %d층%s  ·  이번 주 %d층%s", data.floor or 1, data.boss and " 👹" or "", data.best or 0, data.curse and ("  ·  " .. data.curse) or "")
		else
			towerLabel.Text = string.format("🗼 천층탑 %d층%s  ·  최고 %d층", data.floor or 1, data.boss and " 👹" or "", data.best or 0)
		end
	end
end

-- 1.7판 구름 미궁 진행 (가운데 위): 몇 번째 방 · 방 이름 · 나가기
local mazeFrame: Frame? = nil
local mazeLabel: TextLabel? = nil
function UI.setMaze(data: any?)
	UI.mazeActive = data ~= nil
	if not mazeFrame then
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 132), Size = UDim2.new(0, 480, 0, 46), BackgroundColor3 = Color3.fromRGB(14, 18, 30), BackgroundTransparency = 0.2, Visible = false, Parent = gui }, { corner(10), stroke(Color3.fromRGB(190, 225, 255), 1.5) })
		scaled(f)
		mazeLabel = text({ Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -120, 1, 0), TextSize = 18, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(205, 230, 255), Parent = f })
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 96, 0, 32), Text = "🚪 나가기", TextSize = 15, BackgroundColor3 = C.red, Parent = f }, function()
			Request:FireServer("mazeLeave")
		end)
		mazeFrame = f
	end
	local f = mazeFrame :: Frame
	f.Visible = data ~= nil
	if data and mazeLabel then
		local icon = ({ wave = "⚔", trap = "⚡", elite = "🛡", treasure = "🎁", boss = "👹" })[data.kind] or "🌀"
		mazeLabel.Text = string.format("🌀 구름 미궁 %d / %d  ·  %s %s%s", data.room or 1, data.total or 7, icon, tostring(data.name or ""), data.cleared and "  ✓ 다음 방으로" or "")
	end
end

-- 1.7판 천상 레이드 현황 (오른쪽 위): 보스 체력, 남은 시간, 내 기여와 순위, 상위 셋
local raidFrame: Frame? = nil
local raidTitle: TextLabel? = nil
local raidBar: Frame? = nil
local raidInfo: TextLabel? = nil
local raidTop: TextLabel? = nil
function UI.setRaid(data: any?)
	if not raidFrame then
		local f = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 420), Size = UDim2.new(0, 300, 0, 132), BackgroundColor3 = Color3.fromRGB(24, 10, 30), BackgroundTransparency = 0.15, Visible = false, Parent = gui }, { corner(10), stroke(Color3.fromRGB(200, 110, 255), 1.6) })
		scaled(f)
		raidTitle = text({ Position = UDim2.new(0, 10, 0, 4), Size = UDim2.new(1, -20, 0, 24), TextSize = 18, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(230, 180, 255), Parent = f })
		local back = new("Frame", { Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 0, 14), BackgroundColor3 = Color3.fromRGB(30, 15, 35), Parent = f }, { corner(5) })
		raidBar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(190, 70, 255), Parent = back }, { corner(5) })
		raidInfo = text({ Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(1, -20, 0, 22), TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = C.text, Parent = f })
		raidTop = text({ Position = UDim2.new(0, 10, 0, 74), Size = UDim2.new(1, -20, 0, 54), TextSize = 14, TextColor3 = C.dim, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Parent = f })
		raidFrame = f
	end
	local f = raidFrame :: Frame
	f.Visible = data ~= nil
	if not data then
		return
	end
	local frac = math.clamp((data.hp or 0) / math.max(1, data.maxHp or 1), 0, 1)
	;(raidTitle :: TextLabel).Text = "⚔ 레이드 · " .. tostring(data.name or "")
	;(raidBar :: Frame).Size = UDim2.fromScale(frac, 1)
	local left = math.max(0, math.floor(data.left or 0))
	;(raidInfo :: TextLabel).Text = string.format("체력 %d%%  ·  남은 %d:%02d  ·  내 기여 %.1f%%%s", math.floor(frac * 100 + 0.5), left // 60, left % 60, (data.mine or 0) * 100, (data.rank or 0) > 0 and string.format(" (%d위)", data.rank) or "")
	local lines = {}
	for i, t in ipairs(data.top or {}) do
		table.insert(lines, string.format("%d. %s  %.1f%%", i, tostring(t.name), (t.share or 0) * 100))
	end
	;(raidTop :: TextLabel).Text = #lines > 0 and table.concat(lines, "\n") or "아직 아무도 치지 않았다"
end

-- 사부의 시험 진행 (흘리기 3/6 · 남은 시간)
local trialFrame: Frame? = nil
local trialLabel: TextLabel? = nil
local trialBar: Frame? = nil
local trialData: any = nil
local trialEnd = 0
function UI.setTrial(data: any?)
	trialData = data
	if not trialFrame then
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 132), Size = UDim2.new(0, 460, 0, 54), BackgroundColor3 = Color3.fromRGB(20, 14, 10), BackgroundTransparency = 0.2, Visible = false, Parent = gui }, { corner(10), stroke(C.gold, 1.5) })
		scaled(f)
		trialLabel = text({ Position = UDim2.new(0, 14, 0, 2), Size = UDim2.new(1, -28, 0, 32), TextSize = 18, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, Parent = f })
		local track = new("Frame", { Position = UDim2.new(0, 14, 1, -16), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = Color3.fromRGB(60, 50, 40), Parent = f }, { corner(4) })
		trialBar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.gold, Parent = track }, { corner(4) })
		trialFrame = f
		RunService.Heartbeat:Connect(function()
			local d = trialData
			if d and trialLabel then
				local left = math.max(0, trialEnd - os.clock())
				local prog = d.kind == "survive" and string.format("%d / %d초", d.done or 0, d.need or 0) or string.format("%d / %d", d.done or 0, d.need or 0)
				trialLabel.Text = string.format("%s  ·  %s  ·  %s  ·  ⏱ %d초", d.title or "", d.goal or "", prog, math.ceil(left))
			end
		end)
	end
	local f = trialFrame :: Frame
	f.Visible = data ~= nil
	if data then
		trialEnd = os.clock() + (data.left or 0)
		if trialBar then
			TweenService:Create(trialBar, TweenInfo.new(0.2), { Size = UDim2.fromScale(math.clamp((data.done or 0) / math.max(1, data.need or 1), 0, 1), 1) }):Play()
		end
	end
end

-- 3.2.7판: 도움말을 갈래로 나눴다 (위의 단추로 고른다). 지상과 천상은 따로, 땅·사부·경지 목록은 Config에서 읽어 늘 맞게
local HELP: any = {}
HELP.TABS = {
	{ id = "controls", label = "🎮 조작" },
	{ id = "fight", label = "⚔ 싸움" },
	{ id = "grow", label = "📈 강해지기" },
	{ id = "train", label = "🧘 수련" },
	{ id = "styles", label = "🥋 권법·사부" },
	{ id = "ground", label = "🏔 지상" },
	{ id = "sky", label = "☁ 천상계" },
	{ id = "late", label = "♻ 환생·후반" },
	{ id = "etc", label = "💰 상점·기타" },
}
function HELP.helpRec(id: string): string
	local f = ReplicatedStorage:FindFirstChild("KwonRegionPower")
	local a = f and f:GetAttribute(id)
	local b = f and f:GetAttribute(id .. "_boss")
	local parts = {}
	if type(a) == "number" then
		table.insert(parts, "권장 " .. Config.formatNumber(a))
	end
	if type(b) == "number" then
		table.insert(parts, "보스 " .. Config.formatNumber(b))
	end
	return #parts > 0 and ("  <font color=\"#FFD27A\">(" .. table.concat(parts, " · ") .. ")</font>") or ""
end
-- 땅 목록은 권장 전투력이 낮은 땅부터 (아직 모르면 원래 차례대로 뒤에)
function HELP.helpRecNum(id: string): number
	local f = ReplicatedStorage:FindFirstChild("KwonRegionPower")
	local a = f and f:GetAttribute(id)
	return type(a) == "number" and a or math.huge
end
function HELP.helpSorted(list: { any }, key: (any) -> string): { any }
	local out = {}
	for i, x in ipairs(list) do
		table.insert(out, { x = x, i = i, rec = HELP.helpRecNum(key(x)) })
	end
	table.sort(out, function(p, q)
		if p.rec ~= q.rec then
			return p.rec < q.rec
		end
		return p.i < q.i
	end)
	local res = {}
	for _, o in ipairs(out) do
		table.insert(res, o.x)
	end
	return res
end
function HELP.helpBossName(id: string?): string?
	local b = id and Config.Bosses[id]
	return b and b.name or nil
end
function HELP.helpText(tab: string): { string }
	-- 3.17.5판: 수련 안내 (예전엔 따로 창)
	if tab == "train" and HELP.trainLines then
		return HELP.trainLines()
	end
	local L: { string } = {}
	local function add(s: string)
		table.insert(L, s)
	end
	if tab == "controls" then
		add("<b>🎮 조작</b>")
		add("• 클릭: 연타 (네 번까지 이어진다) · Z: 강타 (강한 한 방, 천룡장은 누르고 있다 놓기)")
		add(string.format("• E: 기술 · R: 기술 (숙련 %d) · G: 오의 (숙련 %d, 내공 가득) · X: 초 오의 (초월·환생 권법)", Config.SKILL_UNLOCK.R, Config.SKILL_UNLOCK.G))
		add("• F: 막기. <b>맞기 직전에 누르면 흘리기</b>: 피해 없이 흘려 내고 상대가 휘청인다")
		add("• Q: 대시 (잠깐 무적) · 공중에서 Space: 두 번 뛰기 · C (또는 Ctrl): 달리기")
		add("• T (가까이): 사부·수련·상점·문 · H: 금창약 · Tab: 능력치 · M: 지도")
		add("• 휴대폰·태블릿: 오른쪽 아래 둥근 단추. 가운데 👊 공격, 안쪽 고리 💥 강타 · 💨 대시 · 🛡 막기, 바깥 고리 E · R · G · X")
		add("  단추가 흐리면 아직 쓸 수 없다 (대기 중이거나 🔒 잠김). 수련할 때는 가운데에 지금! 단추가 뜬다")
		add("")
		add("• 왼쪽 위 ☰ 단추로 메뉴를 펴고 접는다: 권법·지도·능력치·업적·만물상 (물건·심법·탈것·꾸미기·로벅스)·도움말 (수련 안내도 여기)")
		add("• 오른쪽 아래 구석의 작은 글자는 게임 판 번호다 (업데이트가 들어왔는지 볼 때)")
		add("• 메뉴의 🌿 그래픽 단추: 가볍게로 바꾸면 작은 풀·꽃·덤불을 내 화면에서 걷어 덜 끊긴다 (휴대폰은 처음부터 가볍게)")
	elseif tab == "fight" then
		add("<b>⚔ 연타는 박자</b>")
		add("• 앞 동작이 끝나 갈 즈음 눌러야 이어진다. 딱 맞으면 <b>정타</b> (피해 +15%, 세 번 이으면 연속 정타 +30%)")
		add("• 너무 일찍 마구 누르면 <b>흐트러진다</b>: 연타가 끊기고 적이 읽어서 막고 흘린다")
		add("• 숙련 6 각성: 연타 마무리가 상대를 하늘로 띄운다 → 두 번 뛰고 공중에서 클릭 = 공중 연격")
		add("")
		add("<b>몸놀림</b>")
		add("• 대시 바로 뒤 클릭: <b>돌진 일격</b> · 공중에서 클릭: <b>낙하격</b>")
		add("• 흘리기 바로 뒤 클릭: <b>반격</b> (크게 아프고 균형을 많이 깎는다)")
		add("• 맞기 직전에 대시로 피하면 <b>간파</b>: 상대가 굳고 곧바로 클릭하면 반격")
		add("")
		add("<b>합을 겨루는 법</b>")
		add("• 🟧 균형 막대: 막을 때마다 차오른다. 꽉 차면 <b>파훼</b>: 무릎이 꺾여 큰 피해를 받는다")
		add("• 적의 무기가 반짝이면 곧 휘두른다: 흘릴 때다")
		add("• <b>붉게 빛나는 공격</b>은 막을 수 없다. 대시로 피해라")
		add("• 서로 같은 순간에 치면 <b>격돌</b>: 주먹이 부딪혀 둘 다 튕겨 난다")
		add("")
		add("<b>전투력</b>")
		add("• 머리 위 숫자. 체력·피해·기술 세기를 함께 센다. 내 전투력은 능력치 창에 있다")
		add(string.format("• 내가 상대보다 %.1f배 넘게 세면 덜 아프고, %.1f배 넘으면 휘청이지 않고, %d배 넘으면 호신강기에 튕겨 나간다 (졸병만, 보스는 튕겨 내지 못한다)", Config.POWER_GAP.soft, Config.POWER_GAP.steady, Config.POWER_GAP.immune))
		add("• 지도의 권장 전투력: 빨강 위험 · 주황 버거움 · 초록 알맞음 · 회색 여유")
	elseif tab == "grow" then
		add("<b>📈 능력치는 싸움과 수련으로</b>")
		add("• 적을 쓰러뜨리면 그 적의 전투력만큼 네 능력치가 고루 오른다. <b>내 수준의 땅</b>에서 잡을 때 가장 알차다")
		add(string.format("• 보스는 %d배, 정예는 %.1f배. 나보다 훨씬 센 적도 내 경지 몫의 %.1f배까지만", Config.KILL_GAIN.boss, Config.KILL_GAIN.elite, Config.KILL_GAIN.overCap))
		add(string.format("• 수련: 박자를 맞추면 두 배. 이류부터 바위의 🔥 강화 수련 (%d배). 경지마다 새 수련이 열린다 (도움말 → 🧘 수련)", Config.HARD_TRAIN.mult))
		add("")
		add("<b>경지</b> (능력치 합으로 오른다. 오를 때마다 피해·체력이 크게 오른다)")
		local names = {}
		for i, r in ipairs(Config.Realms) do
			if not r.rebirth then
				table.insert(names, string.format("%s %s", r.name, i == 1 and "" or Config.formatNumber(r.need)))
			end
		end
		add("• " .. table.concat(names, " → "))
		add("• 천외천 너머 (환생해야 하나씩 열린다): 혼원경 → 무량경 → 태허경 → 권왕")
		add("")
		add("<b>숙련 · 각성 · 깨달음</b>")
		add(string.format("• 그 권법으로 맞힐수록 숙련이 오른다. 숙련 %d에 R, %d에 오의(G), 6에 각성 (기술이 세지고 연타 마무리가 띄운다)", Config.SKILL_UNLOCK.R, Config.SKILL_UNLOCK.G))
		local bt = {}
		for _, s in ipairs(Config.BREAKTHROUGH) do
			table.insert(bt, string.format("%s (%s부터 · 💰 %s)", s.name, Config.Realms[s.realm].name, Config.formatNumber(s.coins)))
		end
		add(string.format("• 숙련 %d인 권법은 깨달음으로 피해가 오른다 (상급·전설은 두 번 모두, 신화는 한 번만, 태초 이상은 오르지 않는다): %s", Config.MASTERY_FULL, table.concat(bt, " · ")))
		add("")
		add("<b>권법 등급</b>")
		add("• 다섯 등급: 상급 → 전설 → 신화 → 태초 → 윤회 (지존은 새 권법을 위해 비워 둔 자리)")
		add("• 권법이 변한 모습은 등급과 따로다: 진 (각성) · 초 · 극")
		add("• 상급·전설 권법은 초 신권까지, 신화 이상 권법은 초와 극까지 변할 수 있다")
		add("")
		add("<b>🎯 권법 시험장</b>")
		add("• 청운 마을 (천상 문 맞은편) 이나 천궁 (서쪽 큰길 옆) 의 🎯 권법 시험장 문으로 간다. 하늘에 떠 있는 큰 돌 마당에 작은 목인 다섯과 큰 목인 셋이 서 있다. 목인 머리 위에 초당 피해와 가장 센 한 대가 보인다. 사람끼리는 싸우지 않는다. 남쪽 붉은 문으로 들어왔던 문 앞에 돌아온다")
		add("• 서쪽 🛡 반격 코너: 흘리기 사범 셋이 천천히 박자 맞춰 친다. 맞아도 피해·경직·균형이 없다. 칠 때 막기를 막 잡으면 흘리기, 흘려 균형을 다 깎으면 무너져 반격할 틈. 붉은 공격은 피하기")
		add("• 동쪽 🎯 데미지 챌린지: 기둥에서 시작하면 3초 세고 20초 동안 챌린지 목인에게 준 피해를 모두 센다. 내 최고 기록은 저장되고 이 서버 기록판에 다섯 명까지")
		add("")
		add("<b>심법 · 천층탑</b>")
		add("• 적과 보스가 떨어뜨리는 심법 두루마리를 펼치면 심법이 나온다. 세 칸에 끼우면 권법 전체를 받쳐 준다 (메뉴 → 만물상 → 📜 심법)")
		add("• 마을 안 천층탑: 층마다 세기가 정해져 있고 열 층마다 보스. 처음 넘는 보스 층엔 두루마리와 큰 몫")
		add("")
		add("<b>이야기</b>")
		add("• 화면 왼쪽의 이야기 목표를 따라가면 게임 전체를 차례로 배운다. 청운 장로에게 말을 걸면 다음 장을 받는다")
	elseif tab == "styles" then
		add("<b>🥋 권법 얻기</b>")
		add("• 처음엔 삼재권. 다른 권법은 <b>그 사부를 찾아가</b> T로 시험을 청하고 넘으면 은자를 내고 배운다")
		local cost = {}
		for i = 2, 5 do
			table.insert(cost, Config.formatNumber(Config.LEARN_COST[i]))
		end
		add("• 배우는 값 (둘째부터): 💰 " .. table.concat(cost, " → ") .. " → …")
		add("• 시험은 사부마다 다르다: 흘리기 · 버티기 · 제자 연무")
		add("• 사부를 한 번 찾으면 지도에 나오고 하늘로 빛기둥이 솟는다. 그 뒤엔 권법 창의 📍 길 안내로 길잡이를 띄울 수 있다")
		add("")
		add("<b>지상의 사부</b>")
		-- 3.85판: 찾은 사부만 자리를 적는다 (찾지 못한 사부는 몇 명 남았는지만)
		local unknown = 0
		for _, r in ipairs(Config.Regions) do
			local st = r.master and Config.STYLE_BY_ID[r.master]
			if st then
				local found = state and ((state.found and state.found[r.master]) or (state.styles and table.find(state.styles, r.master) ~= nil))
				if found then
					add(string.format("• %s %s: %s의 %s", st.icon or "", st.name, r.name, r.masterName or "사부"))
				else
					unknown += 1
				end
			end
		end
		if unknown > 0 then
			add(string.format("• ❓ 아직 찾지 못한 사부 %d명. 마을 사람들의 소문과 권법 창의 실마리를 따라가라", unknown))
		end
		add("")
		add("<b>숨은 권법</b>")
		add("• 지도에 없는 사부와 특별한 조건으로 얻는 권법이 많다. 권법 창에서 잠긴 권법을 누르면 실마리가 나온다")
		add("• 각성 권법(진): 원래 권법을 숙련 끝까지 올리고 두 번 깨달은 뒤 각성의 시련을 넘는다")
		add("• 초월 권법(초): 원래 권법과 그 진 권법을 숙련 20까지 + 천상 재료 → 숨은 초월의 사부")
		add("• 높은 권법의 사부는 시험 전에 <b>부탁</b>을 한다. 다음 일은 앞의 일을 끝내야 보인다 (보스 · 밤이나 낮에만 가는 곳 · 은자 바치기). 극 · 권왕 권법의 부탁은 아주 길다")
	elseif tab == "ground" then
		add("<b>🏔 지상 강호</b> (마을에서 멀수록 세다. 권장 전투력이 낮은 땅부터)")
		add("• 청운 마을 (안전): 청운 장로 · 사부 안내판 · 만물상 · 배틀그라운드 문 · 수련터 · 천층탑 · 천상 문")
		add("• 상급 수련장 (안전, 마을 북동): 금종조·천근추·주천 운기·허공답보 수련")
		add("• 🏮 주막 (강호 곳곳 열 곳, 지도에 등): 탁자에서 T를 누르면 쉬고 그 주막이 깨어날 곳이 된다 (쓰러지면 거기서 일어난다). 마을 객잔에서 쉬면 다시 마을로")
		for _, r in ipairs(HELP.helpSorted(Config.Regions, function(r)
			return r.id
		end)) do
			if not r.safe and (r.camps or r.boss) and r.id ~= "wilds" then
				local bn = r.boss and HELP.helpBossName(r.boss.id)
				add(string.format("• <b>%s</b>%s%s", r.name, bn and (": 보스 " .. bn) or "", HELP.helpRec(r.id)))
			end
		end
		add("• 사부 가는 길목 (강호 들판): 창병 · 곤봉 산적 · 쌍도 자객. 아주 먼 곳엔 흑영 자객 · 철갑 무사")
		add("")
		add("• 비급 조각 다섯이 강호 곳곳에 숨어 있다 (지도에 없다)")
		add(string.format("• 낮과 밤이 돈다 (낮 10분 · 밤 2분). 일월신권은 낮과 밤에 따라 세기가 바뀐다"))
	elseif tab == "sky" then
		local sr = Config.Realms[Config.SKY.realm]
		add("<b>☁ 천상계</b>")
		add(string.format("• %s에 오르면 마을 안 <b>천상 문</b>이 열린다. 지도는 하늘에 오르면 천상 지도로 바뀐다", sr and sr.name or "천인합일"))
		add("• 천궁 (안전): 천상 객잔 · 천정 상점 · 운류자 (운류장) · 구름 미궁 문 🌀 · 천공 투기장 문 ⚔")
		add("• 천정 💠: 천상의 적과 보스가 떨어뜨린다. 천정 상점에서 두루마리·영약·천정단·탈것을 산다")
		add("")
		add("<b>섬</b> (권장 전투력이 낮은 섬부터)")
		for _, isl in ipairs(HELP.helpSorted(Config.SKY.islands, function(isl)
			return "sky_" .. isl.id
		end)) do
			if not isl.safe and (isl.camps or isl.boss) then
				local bn = isl.boss and HELP.helpBossName(isl.boss.id)
				add(string.format("• <b>%s</b>%s%s", isl.name, bn and (": 보스 " .. bn) or "", HELP.helpRec("sky_" .. isl.id)))
			end
		end
		add("")
		add("<b>천상 재료</b> (초월 권법에 든다. 한 번에 많아야 둘)")
		for _, m in ipairs(Config.SKY_MATS) do
			add(string.format("• %s %s: %s", m.icon, m.name, m.how))
		end
		add("")
		add("• 구름 미궁: 방을 넘어 미궁의 주인을 꺾는다. 들어간 사람의 세기에 맞춰 적이 선다")
		add("• 천공 투기장: 여럿이 함께 하늘의 재앙 천겁을 쓰러뜨린다")
	elseif tab == "late" then
		add("<b>♻ 환생</b>")
		add(string.format("• 천외천에 오르면 천상 윤회대의 제단에서 환생한다 (모두 %d번). 경지는 낮아지지만 (첫 환생은 절정, 여섯째는 천인합일부터) 얻는 능력치가 커진다", Config.REBIRTH.max))
		add("• 권법·숙련·깨달음·심법·탈것·은자는 그대로 남는다. 환생할 때마다 천외천 너머 경지가 하나씩 열린다")
		add("• 환생 한 번에 공덕 둘. 능력치 창 → ♻ 환생 특전에서 특전을 산다 (언제든 되돌려 다시 고를 수 있다)")
		add("")
		add("<b>☯ 윤회의 시련</b>")
		add(string.format("• n번째 환생 뒤 %s에 다시 오르면 n번째 시련이 열린다. 전생의 그림자를 꺾으면 공덕 하나와 환생 권법 하나", Config.Realms[Config.SAMSARA.realm].name))
		add("• 환생 권법: 윤회권 → 업화권 → 무상권 → 권왕신권 (모두 초 오의 X가 있다)")
		add("")
		add("<b>끝까지</b>")
		add("• 초월 권법(초) · 극 일월신권 (일월신권 숙련 20, 세 번 환생) · 마지막 경지 권왕")
		add("• 업적과 칭호 (메뉴 → 업적): 이룬 만큼 은자와 칭호가 붙는다")
	elseif tab == "etc" then
		add("<b>💰 은자로 사는 것</b>")
		add("• 만물상 (마을): 금창약 (H) · 소환단 (수련 2배) · 대환단 (능력치)")
		local mounts = {}
		for _, m in ipairs(Config.MOUNTS) do
			table.insert(mounts, string.format("%s %s%s", m.icon, m.name, m.premium and " (💎)" or (m.achOnly and " (🏆 신화 업적 전용)" or m.gemsOnly and " (💠 천정 전용 · 천궁 상점)" or (m.cost > 0 and (" 💰" .. Config.formatNumber(m.cost)) or " (처음부터)"))))
		end
		add("• 탈것: " .. table.concat(mounts, " · "))
		add("")
		add("<b>💎 게임패스</b> (로벅스. 한 번 사면 영구)")
		for _, g in ipairs(Config.Premium) do
			add(string.format("• %s %s: R$ %d", g.icon, g.name, g.price))
		end
		add("")
		add("<b>⚔ 들판 PvP</b>")
		add("• 마을·사당·사부의 자리 같은 안전한 곳 밖에서는 사람끼리도 싸운다")
		add("• 처음엔 끌 수 없다 (🔒). 사람에게 한 번 쓰러지면 메뉴의 ⚔ PvP 단추로 끄고 켤 수 있다 (싸우는 중에는 못 바꾸고 한 번 바꾸면 잠시 기다린다)")
		add("")
		add("<b>⚔ 배틀그라운드</b> (모두 같은 힘으로 겨루는 곳)")
		add("• 마을의 배틀그라운드 문 (예전 비무대 자리)이나 메뉴 → ⚔ 배틀그라운드로 간다. 돌아올 때는 메뉴 → 🏠 메인 월드로")
		add(string.format("• 모두 체력 %d, 공격력도 같다. 메인 월드에서 익힌 권법만 쓴다 (기술은 모두 열려 있다). 좋은 권법이 아주 조금 세다", Config.BATTLE.hp))
		add("• 처음엔 대기실 (싸움이 없다): 남쪽 권법 전시장에서 쓸 권법의 발판을 밟으면 그 권법으로 싸움터에 들어간다. 투표대에서 다음 맵을 고르고 수련 목인으로 시험해 본다. 쓰러지면 대기실로 돌아온다")
		add(string.format("• 한 대는 %d까지, 1초에 받는 피해는 %d까지: 쓰러지기까지 적어도 %d초. 들어가거나 일어나면 %d초 보호. 오래 묶이면 잠깐 버틴다", Config.BATTLE.hitCap, Config.BATTLE.secCap, math.floor(Config.BATTLE.hp / Config.BATTLE.secCap), Config.BATTLE.shield))
		local mapNames = {}
		for _, m in ipairs(Config.BATTLE.maps) do
			table.insert(mapNames, m.name)
		end
		add(string.format("• 맵은 %d분마다 바뀐다: %s. 한 판에 가장 많이 쓰러뜨린 사람이 이긴다", Config.BATTLE.mapTime // 60, table.concat(mapNames, " → ")))
		add(string.format("• 쓰러뜨릴 때마다 은자 (경지가 높을수록 더), 판을 이기면 더. 메인 월드로 돌아오면 받는다. 모두 %d명을 쓰러뜨리면 무쌍신권", Config.PVP_STYLE.wins))
		add("")
		add("<b>그 밖에</b>")
		add("• 하늘에서 별똥별이 떨어지면 가 보라 (천상)")
	end
	return L
end

function UIB.buildHelp()
	local page = makePage("help")
	-- 갈래 단추 (두 줄에 다섯씩)
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, Parent = page })
	new("UIGridLayout", { CellSize = UDim2.new(0.2, -6, 0, 34), CellPadding = UDim2.new(0, 6, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = bar })
	local scroll = scroller(page, UDim2.new(1, 0, 1, -86), UDim2.new(0, 0, 0, 86))
	local body = text({
		Size = UDim2.new(1, -14, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 17,
		RichText = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = scroll,
	})
	-- 조작 갈래에만: 처음 조작법 안내를 다시 본다
	local again = button({ Size = UDim2.new(0, 220, 0, 40), Text = "🎮 조작법 다시 보기", TextSize = 16, BackgroundColor3 = Color3.fromRGB(170, 120, 40), Parent = scroll }, function()
		window.Visible = false
		local Cutscene = require(script.Parent:WaitForChild("Cutscene")) :: any
		Cutscene.controls(nil)
	end)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })
	body.LayoutOrder = 1
	again.LayoutOrder = 2
	local tabBtns: { [string]: TextButton } = {}
	local function show(id: string)
		for tid, b in pairs(tabBtns) do
			b.BackgroundColor3 = tid == id and Color3.fromRGB(170, 120, 40) or C.panel2
		end
		body.Text = table.concat(HELP.helpText(id), "\n")
		again.Visible = id == "controls"
		scroll.CanvasPosition = Vector2.zero
	end
	for i, t in ipairs(HELP.TABS) do
		tabBtns[t.id] = button({ Text = t.label, TextSize = 15, LayoutOrder = i, Parent = bar }, function()
			show(t.id)
		end)
	end
	show("controls")
	-- 열 때마다 권장 전투력을 새로 읽도록, 보이게 될 때 지금 갈래를 다시 그린다
	local cur = "controls"
	for _, t in ipairs(HELP.TABS) do
		tabBtns[t.id].Activated:Connect(function()
			cur = t.id
		end)
	end
	page:GetPropertyChangedSignal("Visible"):Connect(function()
		if page.Visible then
			show(cur)
		end
	end)
end

-- 수련마다 하는 법 (수련 창 아래와 도움말의 수련 갈래에 나온다)
local TRAIN_GUIDE: { [string]: string } = {
	rock = "① 금빛 고리가 줄어든다  ② 고리가 가운데 흰 원에 겹칠 때 Space  ③ 딱 맞으면 완벽 (두 배)",
	waterfall = "① 파란 원이 커졌다 작아졌다 한다  ② 가장 커졌을 때 Space  ③ 숨 쉬듯 천천히",
	bamboo = "① 화살표를 따라 빛나는 고리로 달린다  ② 고리를 지나면 저절로 오른다  ③ C (또는 Ctrl)로 달리면 빠르다",
	dummy = "① 나무팔이 들어오며 원이 밝아진다  ② 가장 밝게 번쩍일 때 Space  ③ 실전의 흘리기 박자와 같다",
	mabo = "① 흰 바늘을 초록 칸 안에 붙잡는다  ② 누르면 오른쪽, 놓으면 왼쪽  ③ 짧게 톡톡 누르는 게 요령",
	ironpalm = "① 쇠모래가 번쩍일 때 Space  ② 바위 들기보다 조금 빠르다  ③ 근골이 크게 오른다",
	breathing = "① 기가 몸을 돌며 커진다  ② 가장 커졌을 때 Space  ③ 내공과 체력이 함께 오른다",
	simma = "마음속 마귀와 싸운다. 마구 치지 말고 F로 흘린 뒤 받아치자",
}

-- 수련 안내: 무엇을, 어디서, 어떻게 (3.17.5판: 도움말의 🧘 수련 갈래)
function HELP.trainLines(): { string }
	local statName = {}
	for _, s in ipairs(Config.Stats) do
		statName[s.id] = s.icon .. " " .. s.name
	end
	local lines = {
		"<b>🧘 수련 안내</b>",
		"",
		"• 수련터에 가서 T를 누르면 시작한다. 움직이면 끝난다",
		"• 박자가 맞으면 <b>좋음</b>, 딱 맞으면 <b>완벽</b> (두 배). 놓쳐도 잃는 것은 없다",
		"• 기력 같은 것은 없다. 얼마든지 수련할 수 있다",
		string.format("• 이류부터 <b>🔥 강화 수련</b> (바위에서): 박자가 빠르지만 오르는 능력치가 %d배", Config.HARD_TRAIN.mult),
		"• 경지가 오를수록 한 번에 오르는 능력치가 커진다",
		"",
	}
	local order = { "rock", "dummy", "waterfall", "mabo", "ironpalm", "breathing", "simma" }
	for _, id in ipairs(order) do
		local t = Config.Training[id]
		if t then
			local gains = {}
			if t.gains then
				for sid, n in pairs(t.gains) do
					table.insert(gains, string.format("%s +%d", statName[sid] or sid, n))
				end
			else
				table.insert(gains, statName[t.stat] or t.stat)
			end
			local realm = t.realm and Config.Realms[t.realm]
			table.insert(lines, string.format("<b>%s %s</b>  ·  %s%s", t.icon, t.name, table.concat(gains, ", "), realm and string.format("  ·  %s부터", realm.name) or ""))
			table.insert(lines, "   " .. (TRAIN_GUIDE[id] or t.desc))
			table.insert(lines, "")
		end
	end
	return lines
end

function UIB.buildTest()
	-- 3.9판: 갈래별로 다시 정리 (판마다 쌓이던 버튼을 걷어 냈다). 사부·보스·적·권법은 Config에서 저절로 만든다
	local page = makePage("test")
	local list = scroller(page, UDim2.fromScale(1, 1))
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	local order = 0
	local function section(title: string, items: { any }, cols: number?)
		local n = cols or 3
		order += 1
		text({ Size = UDim2.new(1, -12, 0, 26), Text = title, TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, LayoutOrder = order, Parent = list })
		order += 1
		local rows = math.ceil(#items / n)
		local grid = new("Frame", { Size = UDim2.new(1, -12, 0, rows * 50), BackgroundTransparency = 1, LayoutOrder = order, Parent = list })
		new("UIGridLayout", { CellSize = UDim2.new(1 / n, -8, 0, 42), CellPadding = UDim2.new(0, 8, 0, 8), Parent = grid })
		for _, item in ipairs(items) do
			local b = button({ Text = item[1], TextSize = 15, BackgroundColor3 = item.color or C.panel2 }, function()
				if item.client then
					item.client()
				else
					Request:FireServer(item[2], item[3])
				end
				if item.close then
					window.Visible = false
				end
			end)
			b.Parent = grid
		end
	end
	section("⚡ 빠른 도구", {
		{ "💰 은자 +1만", "testCoins", 10000 }, { "💰 은자 +100만", "testCoins", 1000000 }, { "📊 능력치 +5000", "testStats", 5000 },
		{ "⭐ 지금 권법 숙련 최대", "testMastery" }, { "⬆ 지금 권법 승급 최대", "testBreak" }, { "🌀 내공 무한·쿨 없음", "testChi" },
		{ "❤ 회복", "testHeal" }, { "📜 두루마리 +100", "testScrolls", 100 }, { "🎒 천상 재료 +50씩", "testMats" },
		{ "💠 천정 +1000", "testGems" }, { "⚔ PvP 끄기 열기", "testPvpUnlock" }, { "↺ 처음으로", "testReset", color = C.red },
	})
	section("🎯 시험·전투", {
		{ "🎯 권법 시험장 (오가기)", "testRoom", close = true }, { "🪵 앞에 목인 세우기", "testDummy" }, { "🔍 가까운 적 몸 점검", "testRigCheck" }, { "🧹 부른 적 치우기 (목인은 그대로)", "testClear" },
		{ "🎬 컷씬 다시 보기", "testSeen" }, { "🗼 탑: 다음 보스 층", "testTower" }, { "🗼 탑: 이 층 쓸기", "testTower", "clear" },
	})
	-- 3.17판: 업적 테스트
	section("🏆 업적 테스트", {
		{ "🏆 다음 업적 하나 이루기", "testAchNext" }, { "🏆 업적 모두 이루기", "testAchAll" }, { "🗑 업적 지우기", "testAchReset", color = C.red },
		{ "⚪ 일반 하나", "testAchTier", 1 }, { "🔵 희귀 하나", "testAchTier", 2 }, { "🟣 영웅 하나", "testAchTier", 3 },
		{ "📖 도감: 적·보스 하나씩 채우기", "testDex", 1 }, { "📖 도감: 모두 채우기 (별 셋)", "testDex", "all" }, { "📖 도감 지우기", "testDex", "reset", color = C.red },
		{ "✨ 업적 오라 다음 (업적 없이 보기)", "testAchAura" }, { "✨ 업적 오라 끄기", "testAchAura", "off" },
		{ "🟡 전설 하나", "testAchTier", 4 }, { "🔴 신화 하나 (탈것·오라)", "testAchTier", 5 }, { "🏆 업적 창 열기", "", client = function()
			UI.openPage("ach")
		end },
	})
	-- 3.99.94판 기술 전시관: 권법 79개의 기술을 목인 앞에서 차례로 쓴다 (화면 위의 판으로 이전 · 멈춤 · 다음 · 끝)
	section("🎬 기술 전시관", {
		{ "🎬 처음부터 (상급 → 신)", "", close = true, client = function()
			if UI.showcase then
				UI.showcase.start(false)
			end
		end },
		{ "🎬 지금 든 권법부터", "", close = true, client = function()
			if UI.showcase then
				UI.showcase.start(true)
			end
		end },
		{ "⏹ 전시관 끝", "", client = function()
			if UI.showcase then
				UI.showcase.stop()
			end
		end },
	})
	section("📜 이야기·사부", {
		{ "📜 이야기 다음 장", "testStory" }, { "📜 사부의 부탁 한 단계", "testQuestSkip" }, { "⚔ 사부 시험 모두 통과", "testTrial" },
		{ "🧭 다음 사부에게", "testTp", close = true }, { "🔥 각성선인에게", "testAwakenTp", close = true }, { "🌫 세상 끝 벼랑으로", "testEdgeTp", close = true }, { "🕳 지옥 입구로", "testHell", close = true }, { "📖 비급 조각 +1", "testSecret", "fragment" },
	})
	section("♻ 환생·극", {
		{ "♻ 환생 조건 채우기", "testRebirthReady" }, { "☸ 바로 환생 (의식)", "testRebirthRite" }, { "♻ 공덕 모두 채우기", "testPerkPoints" },
		{ "☯ 윤회의 시련 준비", "testSamsaraReady" }, { "☯ 윤회의 시련 도전", "samsara" }, { "🌇 극 가득 채우기", "testGeuk" }, { "🌠 극 광속권 바로 익히기", "testStyle", "geukspeed" }, { "🔥 지옥 황천 나루로", "testHellWorld", close = true }, { "🌅 신 삼재권 얻는 컷씬", "testSinRite", close = true }, { "🌑 신의 동굴로", "testSinCave", close = true }, { "🗿 거신의 유적으로", "testTitanTp", close = true }, { "🌘 낙신대로", "testSlayerTp", close = true }, { "🌘 극 멸신권 바로 익히기", "testStyle", "geukslayer" },
		{ "♻ 환생 +1", "testRebirthPlus" }, { "♻ 환생 8번으로", "testRebirthMax" },
		{ "♻ 환생 기록 지우기", "testRebirthReset", color = C.red },
	})
	section("🌍 이동·이벤트", {
		{ "☁ 천상계로", "testSky", close = true }, { "☸ 윤회대로", "rebirth", close = true }, { "🌀 구름 미궁 바로", "testMaze", true },
		{ "⚔ 천겁 레이드 지금", "testRaid", true }, { "☄ 운석 지금", "testMeteor" },
	})
	section("🕐 시간", {
		{ "⏸ 멈춤·흐름", "testTime", "freeze" }, { "🌅 6시", "testTime", 6 }, { "☀ 12시", "testTime", 12 }, { "🌇 18시", "testTime", 18 },
		{ "🌙 0시", "testTime", 0 }, { "⏩ +3시간", "testTime", "+3" },
	}, 3)
	section("💎 상품 (테스트로 켜기)", {
		{ "💎 두 배 수련", "testPremium", "train2x" }, { "🤖 자동 수련", "testPremium", "autoTrain" }, { "⚙ 고급 자동 수련", "testPremium", "autoTrain2" }, { "💰 은자 두 배", "testPremium", "coin2x" },
		{ "🐉 청룡 탈것", "testPremium", "dragon" }, { "🦊 구미호권", "testPremium", "gumiho" }, { "🗡 흑염마검장", "testPremium", "heukyeom" }, { "⛓ 극 천쇄권", "testPremium", "geukchain" },
		{ "📜 심법 넷째 칸", "testPremium", "slot4" },
	})
	-- 3.41판 게임패스 권법 강화 (지금 든 권법)
	section("🔺 게임패스 권법 강화", {
		{ "+0", "testEnh", 0 }, { "+5 (모습)", "testEnh", 5 }, { "+10 (모습)", "testEnh", 10 }, { "+15 (끝)", "testEnh", 15 }, { "🧩 비급 조각 +100", "testShards" },
	})
	do
		local items: { any } = {}
		for i, R in ipairs(Config.MANUAL_RARITY) do
			table.insert(items, { string.format("📜 모두 [%s]", R.name), "testManualRarity", i, color = R.color:Lerp(Color3.new(0, 0, 0), 0.55) })
		end
		section("📜 심법 등급", items, 4)
	end
	-- 수련 자리로 바로 (종류마다 첫 자리)
	local trainItems = {}
	for _, id in ipairs({ "rock", "dummy", "waterfall", "mabo", "ironpalm", "breathing", "simma", "geumjong", "cheongeun", "jucheon", "heogong", "cheonsang" }) do
		local t = Config.Training[id]
		if t then
			table.insert(trainItems, { t.icon .. " " .. t.name, "testTrainTp", id, close = true })
		end
	end
	section("🏋 수련 자리로", trainItems, 4)
	-- 권법: 등급 차례로 (바로 익혀 숙련 최대)
	local styleItems = {}
	local sorted = table.clone(Config.Styles)
	table.sort(sorted, function(a, b)
		local ga, gb = Config.gradeIndex(a.grade), Config.gradeIndex(b.grade)
		if ga ~= gb then
			return ga < gb
		end
		return a.name < b.name
	end)
	for _, st in ipairs(sorted) do
		table.insert(styleItems, { st.icon .. " " .. st.name, "testStyle", st.id, color = st.color:Lerp(Color3.new(0, 0, 0), 0.55) })
	end
	section("🥋 권법 바로 쓰기 (등급 차례)", styleItems, 4)
	-- 숨은 사부에게 (지도에 안 나오는 사부)
	local masterItems = {}
	for id, m in pairs(Config.MASTERS) do
		local st = Config.STYLE_BY_ID[id]
		if m.secret and st then
			table.insert(masterItems, { st.icon .. " " .. m.name .. " · " .. st.name, "testSecretMaster", id, close = true })
		end
	end
	table.sort(masterItems, function(a, b)
		return a[1] < b[1]
	end)
	section("🧭 숨은 사부에게", masterItems, 3)
	-- 보스와 적 부르기
	local bossItems = {}
	for id, def in pairs(Config.Bosses) do
		if id ~= "cheongeop" then
			table.insert(bossItems, { "👹 " .. (string.match(def.name, "^[^·]+") or def.name), "testBoss", id })
		end
	end
	table.sort(bossItems, function(a, b)
		return a[1] < b[1]
	end)
	section("👹 보스 부르기", bossItems, 4)
	local enemyItems = {}
	for id, def in pairs(Config.Enemies) do
		if not def.dummy and id ~= "simma" then
			table.insert(enemyItems, { def.name, "testEnemy", id })
		end
	end
	table.sort(enemyItems, function(a, b)
		return a[1] < b[1]
	end)
	section("🗡 적 부르기", enemyItems, 4)
	-- 모든 권법 얻는 법 (테스트 창에만 적는다)
	order += 1
	text({ Size = UDim2.new(1, -12, 0, 26), Text = "📖 모든 권법 얻는 법", TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, LayoutOrder = order, Parent = list })
	local how = {}
	local HIDDEN_HOW: { [string]: string } = {
		mugeuk = "강호 곳곳의 비급 조각 다섯을 모두 줍는다 (지도에 안 나온다). 자리: ",
		hyeolma = "북동쪽 끝 혈교 본산의 보스 '혈마'를 쓰러뜨리면 바로 얻는다",
		pacheon = "북서쪽 끝 허공 균열의 보스 '천마'를 쓰러뜨리면 바로 얻는다",
		musang = "배틀그라운드에서 모두 백 명을 쓰러뜨리면 메인 월드로 돌아올 때 얻는다 (배틀 처치는 능력치 창과 순위표에 나온다)",
		rinne = "한 번 환생하고 다시 생사경에 올라 첫 번째 윤회의 시련을 넘으면 얻는다 (능력치 창 → ☯ 윤회의 시련)",
		eophwa = "두 번 환생하고 두 번째 윤회의 시련을 넘으면 얻는다",
		musangkwon = "세 번 환생하고 세 번째 윤회의 시련을 넘으면 얻는다",
		kwonwangsin = "네 번 환생하고 마지막 윤회의 시련을 넘으면 얻는다",
		sinsamjae = "환생 5번 + 극 권법 셋 (극 일월 · 극 공백 · 극 광속)을 모두 얻고 세상 북서쪽 맨 끝 (지옥 입구의 정반대)의 사람 모양 돌에게 💰 9,990,000 은자를 바친다 → 땅 밑 어두운 동굴의 대좌 셋에 극 권법을 하나씩 장착해 기운을 보내면 컷씬과 함께 얻는다",
		geukspeed = "진 풍신각 숙련 20 + 세 번 환생한 몸으로 지옥 황천 나루의 질주귀를 찾아가 속도의 시련을 넘는다",
		geukilwol = "일월신권 숙련 20 + 세 번 환생한 몸으로 천상 윤회대의 황혼권존을 찾아가 극의 시련을 넘는다",
	}
	for _, st in ipairs(Config.Styles) do
		local m = Config.MASTERS[st.id]
		local line: string
		if st.starter then
			line = "처음부터 가지고 시작한다 (청운 장로에게 받는다)"
		elseif st.awakenOf then
			local base = Config.STYLE_BY_ID[st.awakenOf]
			local A = Config.AWAKEN_STYLE
			line = string.format("각성 권법: %s 숙련 %d + 깨달음(승급) %d번 + %s 경지%s + 💰 %s → 상급 수련장의 각성선인 곁에서 권법 창의 '🔥 각성 시련' → 각성한 그림자(체력 %d배)를 넘으면 바로 얻는다",
				base and base.name or st.awakenOf, Config.MASTERY_FULL, #Config.BREAKTHROUGH, Config.Realms[A.realm].name, st.rebirthReq and string.format(" + ♻ 환생 %d번", st.rebirthReq) or "", Config.formatNumber(A.coins), A.trialHp)
		elseif HIDDEN_HOW[st.id] then
			line = HIDDEN_HOW[st.id]
			if st.id == "mugeuk" then
				local spots = {}
				for _, fr in ipairs(Config.Fragments) do
					table.insert(spots, fr.hint)
				end
				line ..= table.concat(spots, " · ")
			end
		elseif m then
			local need = {}
			if st.realmReq then
				table.insert(need, Config.Realms[st.realmReq].name .. " 경지")
			end
			if st.styleReq then
				local rq = Config.STYLE_BY_ID[st.styleReq]
				table.insert(need, (rq and rq.name or st.styleReq) .. "을(를) 익힌 뒤")
			end
			local tk = Config.TRIAL_KINDS[(Config.trialNeed(st.id))]
			line = string.format("%s%s의 %s에게 가서 T → %s을 넘고 → 은자를 바쳐 배운다%s%s",
				#need > 0 and ("[" .. table.concat(need, ", ") .. "] ") or "", m.region, m.name, tk and (tk.icon .. " " .. tk.title) or "시험",
				m.secret and " (숨은 사부: 지도에 안 나온다)" or "", st.trialHp and " · 마지막 시험 (1.5배)" or "")
		else
			line = st.unlockHint or "?"
		end
		table.insert(how, string.format("<b>%s %s</b> [%s]\n   %s", st.icon, st.name, st.grade, line))
	end
	order += 1
	text({ Size = UDim2.new(1, -14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 16, RichText = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = order, Parent = list, Text = table.concat(how, "\n") })
end

------------------------------------------------------------------------
-- 수련 놀이
------------------------------------------------------------------------
local trainFrame: Frame
local trainTitle: TextLabel
local trainHint: TextLabel
local trainGuide: TextLabel
local trainArea: Frame
local trainConn: RBXScriptConnection? = nil
local trainPress: (() -> ())? = nil

function UI.trainPress()
	if trainPress then
		trainPress()
	end
end

function UI.trainStop()
	if trainConn then
		trainConn:Disconnect()
		trainConn = nil
	end
	trainPress = nil
	trainFrame.Visible = false
	if V.trainPad then
		V.trainPad.Visible = false
	end
	for _, c in ipairs(trainArea:GetChildren()) do
		c:Destroy()
	end
end

-- 박자 놀이: getPhase()가 0~1, 1이 '지금!' 순간
function UIB.rhythm(onGrade: (string) -> (), hard: boolean?, basePeriod: number?)
	local circle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 60, 0, 60), BackgroundColor3 = C.gold, BackgroundTransparency = 0.2, Parent = trainArea }, { corner(999) })
	local target = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 70, 0, 70), BackgroundTransparency = 1, Parent = trainArea }, { corner(999), stroke(Color3.new(1, 1, 1), 3) })
	local _ = target
	local start = os.clock()
	local H = Config.HARD_TRAIN
	local J = Config.TRAIN_JUDGE
	local period = (basePeriod or J.period) * (hard and H.period / J.period or 1)
	return circle, function(): number
		local p = ((os.clock() - start) % period) / period
		return p
	end, function()
		local p = ((os.clock() - start) % period) / period
		-- 고리가 하얀 원에 겹칠 때 (p ≈ 1 또는 0)
		local off = math.min(p, 1 - p)
		local grade = off < (hard and H.perfect or J.perfect) and "perfect" or (off < (hard and H.good or J.good) and "good" or "miss")
		onGrade(grade)
	end
end

function UI.trainStart(kind: string, rings: { Vector3 }?, send: (string, number?) -> (), hard: boolean?)
	UI.trainStop()
	local info = Config.Training[kind]
	trainFrame.Visible = true
	if V.trainPad then
		V.trainPad.Visible = true
	end
	trainTitle.Text = (hard and "🔥 강화 수련 · " or info.icon .. " ") .. info.name
	trainTitle.TextColor3 = hard and Color3.fromRGB(255, 120, 70) or C.gold
	trainHint.Text = info.desc .. (UserInputService.TouchEnabled and "  (화면 버튼)" or "  (Space 또는 클릭, 움직이면 끝)")
	local guide = TRAIN_GUIDE[kind] or info.desc
	if V.device ~= "pc" then
		-- 터치 기기: Space 대신 가운데 '지금!' 단추
		guide = string.gsub(guide, "Space", "지금! 단추")
	end
	trainGuide.Text = "📘 " .. guide
	-- 상급 수련은 앞의 수련과 같은 판정 화면을 쓴다
	kind = info.ui or kind
	if kind == "bamboo" then
		-- 다음 고리를 화살표로
		local arrow = text({ Size = UDim2.fromScale(1, 1), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.fromRGB(190, 255, 150), Parent = trainArea })
		local idx = 1
		local list = rings or {}
		trainConn = RunService.RenderStepped:Connect(function()
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local pos = list[idx]
			if not root or not root:IsA("BasePart") or not pos then
				return
			end
			local d = (root.Position - pos).Magnitude
			arrow.Text = string.format("🎋 고리 %d / %d  ·  %d칸", idx, #list, math.floor(d))
			if d < Config.TRAIN_JUDGE.ring then
				send("ring", idx)
				idx = idx % #list + 1
			end
		end)
		return
	end
	if kind == "mabo" then
		-- 마보 참장: 기울어지는 몸을 가운데(초록)에 붙잡아 둔다. 누르면 오른쪽, 가만두면 바람에 밀려 왼쪽
		local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 300, 0, 26), BackgroundColor3 = Color3.fromRGB(60, 40, 35), Parent = trainArea }, { corner(8) })
		local zoneW = hard and Config.TRAIN_JUDGE.maboHard or Config.TRAIN_JUDGE.mabo
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(zoneW, 1), BackgroundColor3 = C.green, BackgroundTransparency = 0.25, Parent = bar }, { corner(8) })
		local needle = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 8, 1, 14), BackgroundColor3 = Color3.new(1, 1, 1), Parent = bar }, { corner(4) })
		local x, v, acc = 0.5, 0, 0
		trainPress = function()
			v += 0.55
		end
		trainConn = RunService.RenderStepped:Connect(function(dt: number)
			local t = os.clock()
			local gust = math.sin(t * 1.3) * 0.2 + math.sin(t * 2.9) * 0.12 * (hard and 1.6 or 1)
			v = v * (1 - dt * 2.2) + (-0.45 + gust) * dt * 2
			x = math.clamp(x + v * dt, 0, 1)
			needle.Position = UDim2.fromScale(x, 0.5)
			acc += dt
			if acc >= 1.2 then
				acc = 0
				local d = math.abs(x - 0.5)
				send(d < zoneW * 0.2 and "perfect" or (d < zoneW / 2 and "good" or "miss"))
			end
		end)
		return
	end
	local circle, phase, press = UIB.rhythm(function(grade)
		send(grade)
	end, hard, info.period)
	trainPress = press
	trainConn = RunService.RenderStepped:Connect(function()
		local p = phase()
		if kind == "waterfall" or kind == "breathing" then
			-- 숨: 커졌다 작아졌다, 가장 클 때가 '지금'
			local s = 20 + 50 * (0.5 - 0.5 * math.cos(p * math.pi * 2 + math.pi))
			circle.Size = UDim2.new(0, s, 0, s)
			circle.BackgroundColor3 = C.chi
		elseif kind == "dummy" or kind == "ironpalm" then
			-- 나무팔이 들어온다: 끝에서 번쩍
			local s = 70
			circle.Size = UDim2.new(0, s, 0, s)
			circle.BackgroundTransparency = 1 - p ^ 4
			circle.BackgroundColor3 = kind == "ironpalm" and Color3.fromRGB(255, 110, 40) or Color3.fromRGB(230, 160, 90)
		else
			-- 바위: 큰 고리가 줄어든다
			local s = 70 + 160 * (1 - p)
			circle.Size = UDim2.new(0, s, 0, s)
			circle.BackgroundColor3 = C.gold
			circle.BackgroundTransparency = 0.6
		end
	end)
end

function UI.trainResult(data: any)
	if not trainFrame.Visible then
		return
	end
	local stat = nil
	for _, s in ipairs(Config.Stats) do
		if s.id == data.stat then
			stat = s
		end
	end
	local word = data.grade == "perfect" and "완벽!" or (data.grade == "good" and "좋음" or (data.grade == "ring" and "통과!" or "놓침"))
	local color = data.grade == "perfect" and C.gold or (data.gain > 0 and C.text or C.red)
	local l = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.15), Size = UDim2.new(1, 0, 0, 30), Text = data.gain > 0 and string.format("%s  %s +%d", word, stat and (stat.icon .. " " .. stat.name) or "", data.gain) or word, TextSize = 22, Font = Enum.Font.GothamBlack, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, Parent = trainArea })
	TweenService:Create(l, TweenInfo.new(0.7), { Position = UDim2.fromScale(0.5, -0.1), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.75, function()
		l:Destroy()
	end)
end

------------------------------------------------------------------------
-- 쓰러졌을 때
------------------------------------------------------------------------
local koFrame: Frame
local koText: TextLabel
function UI.ko(on: boolean, secs: number?)
	koFrame.Visible = on
	if on then
		local left = secs or Config.RESPAWN_TIME
		task.spawn(function()
			while koFrame.Visible and left > 0 do
				koText.Text = string.format("쓰러졌다…  %d초 뒤 마을에서 다시 일어난다", math.ceil(left))
				task.wait(0.25)
				left -= 0.25
			end
		end)
	end
end

------------------------------------------------------------------------
-- 상태 받기
------------------------------------------------------------------------
local topInfo: TextLabel
local companionChip: TextButton? = nil
function UI.setState(s: any)
	state = s
	-- 3.99.62판: 제자를 데리고 다니는 동안은 어디서나 돌려보낼 수 있게 (오른쪽 위, 지도 아래)
	pcall(function()
		local follow = s.disciple and s.disciple.follow and not Config.BATTLE_MODE
		if follow and not companionChip then
			companionChip = button({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.new(0, 170, 0, 38), Text = "🏠 제자 돌려보내기", TextSize = 15, BackgroundColor3 = Color3.fromRGB(120, 90, 60), ZIndex = 6, Parent = gui }, function()
				Request:FireServer("disciple", "follow")
			end)
		end
		if companionChip then
			local touch = V.device ~= "pc"
			companionChip.Position = touch and UDim2.new(1, -6, 0, 262) or UDim2.new(1, -16, 0, 420) -- 작은 지도 (터치 52 + 200, PC 160 + 250) 바로 아래
			companionChip.Visible = follow == true
		end
	end)
	local realm = Config.Realms[s.realm]
	if Config.BATTLE_MODE then
		local st = Config.STYLE_BY_ID[s.style or ""]
		-- 3.60판: 위 왼쪽은 지금 권법만 짧게
		topInfo.Text = st and (st.icon .. " " .. st.name) or ""
		topInfo.TextColor3 = Color3.fromRGB(236, 239, 245)
	elseif V.device == "phone" then
		-- 휴대폰: 경지·전투력·은자만 (능력치는 능력치 창에)
		topInfo.Text = string.format("[%s] ⚔ %s  💰 %s", realm.name, Config.formatNumber(s.power or 0), Config.formatNumber(s.coins))
	else
		topInfo.Text = string.format("[%s] ⚔ 전투력 %s   💰 %s   🧪 %d   💪%s ❤%s 🍃%s 🌀%s", realm.name, Config.formatNumber(s.power or 0), Config.formatNumber(s.coins), s.potions, Config.formatNumber(s.stats.str), Config.formatNumber(s.stats.vit), Config.formatNumber(s.stats.agi), Config.formatNumber(s.stats.chi))
	end
	if s.gateNext then
		topInfo.Text ..= "   ⛩ 관문 열림"
	end
	if s.autoOn and s.premium and (s.premium.autoTrain or s.premium.autoTrain2) then
		topInfo.Text ..= s.premium.autoTrain2 and "   ⚙ 고급 자동 수련" or "   🤖 자동 수련"
	end
	if not Config.BATTLE_MODE then
		topInfo.TextColor3 = realm.color
	end
	local menu = gui:FindFirstChild("Menu", true)
	local testBtn = menu and menu:FindFirstChild("TestButton")
	if testBtn then
		testBtn.Visible = s.tester == true
	end
	-- 들판 PvP: 켜짐(붉은) / 꺼짐(푸른). 사람에게 쓰러지기 전에는 끌 수 없다 (자물쇠)
	local pvpBtn = menu and menu:FindFirstChild("PvpButton")
	if pvpBtn and pvpBtn:IsA("TextButton") then
		pvpBtn.Text = s.pvpOff and "🕊 PvP 꺼짐" or ((s.pvpUnlocked and "⚔" or "🔒") .. " PvP 켜짐")
		pvpBtn.BackgroundColor3 = s.pvpOff and Color3.fromRGB(50, 90, 140) or Color3.fromRGB(140, 40, 35)
	end
	if window.Visible and refreshers[current] then
		refreshers[current]()
	end
	if UI.refreshWorld then
		UI.refreshWorld(s)
	end
end

------------------------------------------------------------------------
-- 지도 (오른쪽 위, M으로 크게)와 길잡이
------------------------------------------------------------------------
local mapFrame: Frame
local mapScaleObj: UIScale? = nil -- 3.86판: 지도가 화면 밖으로 잘리지 않게 placeMap 이 크기를 맞춘다
local mapInner: Frame
local mapMe: TextLabel
local mapGuide: Frame
local mapDots: { Frame } = {}
local mapBig = false
-- 3.99.53판: 작은 지도 숨기기 (퀘스트 칸처럼 X로 숨기고 🗺 단추로 다시). nil 이면 기기대로 (휴대폰은 숨김)
local mapHiddenPref: boolean? = nil
local placeMapRef: () -> () = function() end
local mapHideBtn: GuiObject? = nil
local mapChip: GuiObject? = nil
local guideStyle: string? = nil
local guidePart: Part? = nil
local guideLabel: TextLabel? = nil
local masterMarks: { [string]: { stroke: UIStroke, icon: TextLabel, color: Color3, glyph: string } } = {}
local beacons: { [string]: Part } = {}
local storyMark: Frame? = nil

-- 1.5판: 지역마다 권장 전투력 (서버가 적들의 전투력으로 정해 ReplicatedStorage.KwonRegionPower에 적어 둔다)
local function regionPower(id: string): (number?, number?)
	local f = game:GetService("ReplicatedStorage"):FindFirstChild("KwonRegionPower")
	if not f then
		return nil, nil
	end
	local a, b = f:GetAttribute(id), f:GetAttribute(id .. "_boss")
	return (type(a) == "number" and a or nil), (type(b) == "number" and b or nil)
end
UI.regionPower = regionPower
-- 권장 전투력과 내 전투력을 견준 한 줄 (위험·알맞음·여유)
local function powerAdvice(rec: number): string
	local mine = state and state.power or 0
	if mine <= 0 then
		return string.format("⚔ 권장 전투력 %s", Config.formatNumber(rec))
	end
	local r = mine / rec
	local tag = r < 0.6 and "⚠ 위험" or (r < 1 and "조금 버거움" or (r < 2.5 and "알맞음" or "여유"))
	return string.format("⚔ 권장 %s (내 %s · %s)", Config.formatNumber(rec), Config.formatNumber(mine), tag)
end
-- 1.9.1판: 지도 글자 정돈. 지역 이름과 권장 전투력은 한 덩어리 (지역 가운데)로 묶고,
-- 글자끼리 겹치면 덜 중요한 것부터 감춘다. 작은 지도는 나를 따라 움직이고 (가까운 곳을 크게), 큰 지도는 온 세상을 다 보여 준다 (휠·끌기로 확대·이동)
local regionTags: { [string]: { label: TextLabel, name: string, hi: UIStroke? } } = {}
-- 3.82판: 내 전투력에 알맞은 사냥터를 지도에서 강조 (테두리 · ★ 추천)
local function addHi(shape: GuiObject, round: boolean): UIStroke
	local ov = new("Frame", { Name = "FitHi", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = shape.ZIndex + 1, Parent = shape })
	if round then
		new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ov })
	end
	local st = new("UIStroke", { Color = Color3.fromRGB(255, 215, 90), Thickness = 3, Enabled = false, Parent = ov })
	TweenService:Create(st, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.6 }):Play()
	return st
end
local mapCanvas: Frame
local skyCanvas: Frame? = nil
local mapSky = false -- 2.7.1판: 지금 보이는 지도가 천상 지도인가
local mapHell = false -- 3.22판: 천상 지도 자리에 지옥 지도를 보이는가
local skyObjs: { GuiObject } = {}
local hellObjs: { GuiObject } = {}
local hellTexts: { any } = {}
type MapText = { label: TextLabel, prio: number, small: number, big: number, base: UDim2? }
local mapTexts: { MapText } = {}
local skyTexts: { MapText } = {}
-- 지금 보이는 지도 판과 그 위의 글자들
local function activeCanvas(): Frame
	return (mapSky and skyCanvas) or mapCanvas
end
-- 지도 위 권장 전투력: 내 전투력에 견주어 빨강(위험)·주황(버거움)·초록(알맞음)·회색(여유)
local function refreshRec()
	local mine = state and state.power or 0
	-- 알맞은 곳 (내가 권장의 1 ~ 2.5배) 가운데 가장 버거운 셋이 '★ 추천' (얻는 몫이 가장 크다)
	local fits = {}
	for id in pairs(regionTags) do
		local rec = regionPower(id)
		if rec and mine > 0 then
			local r = mine / rec
			if r >= 1 and r < 2.5 then
				table.insert(fits, { id = id, r = r })
			end
		end
	end
	table.sort(fits, function(x, y)
		return x.r < y.r
	end)
	local best: { [string]: boolean } = {}
	for i = 1, math.min(3, #fits) do
		best[fits[i].id] = true
	end
	for id, tg in pairs(regionTags) do
		if tg.hi then
			tg.hi.Enabled = best[id] == true
		end
	end
	for id, tg in pairs(regionTags) do
		local rec, boss = regionPower(id)
		local l = tg.label
		if not rec then
			l.Text = tg.name
		elseif best[id] then
			local line = string.format('<font color="#FFD75A"><b>★ 추천</b>  ⚔%s</font>', Config.formatNumber(rec))
			if boss and mapBig then
				line ..= string.format('  <font color="#FF9A9A">👹%s</font>', Config.formatNumber(boss))
			end
			l.Text = '<font color="#FFE9A8"><b>' .. tg.name .. "</b></font>\n" .. line
		else
			local r = mine > 0 and mine / rec or 1
			local col = r < 0.6 and "#FF6A5F" or (r < 1 and "#FFBE5A" or (r < 2.5 and "#96F082" or "#CDCDCD"))
			local line = string.format('<font color="%s">⚔%s</font>', col, Config.formatNumber(rec))
			if boss and mapBig then
				line ..= string.format('  <font color="#FF9A9A">👹%s</font>', Config.formatNumber(boss))
			end
			l.Text = tg.name .. "\n" .. line
		end
	end
end

-- 2.7.1판: 천상 전용 지도. 천상계에 오르면 지도가 저절로 천상 지도로 바뀌고 큰 지도의 ☁ 단추로 땅과 하늘을 골라 볼 수도 있다
local SKY_MAP_C = Vector3.new(0, 0, -180) -- 천상 지도의 가운데 (섬들이 남북으로 길게 늘어서 있다)
local SKY_MAP_H = 1700 -- 천상 지도 한 변의 절반
local function mapFrameOf(sky: boolean): (Vector3, number)
	if sky then
		return SKY_MAP_C, SKY_MAP_H
	end
	return Vector3.zero, Config.WORLD_HALF
end
local function isSkyPos(p: Vector3): boolean
	return Config.SKY ~= nil and p.Y > Config.SKY.y - 300
end
local function mapUV(p: Vector3, sky: boolean?): UDim2
	local c, H = mapFrameOf(if sky == nil then mapSky else sky)
	return UDim2.fromScale(math.clamp((p.X - c.X + H) / (2 * H), 0, 1), math.clamp((p.Z - c.Z + H) / (2 * H), 0, 1))
end

local MAP_SMALL = 250
local MAP_BIG = 760
-- 3.99.34판: 큰 지도는 화면을 거의 다 채우는 직사각형 (세상은 네모 그대로, 남는 자리는 바다). placeMap 이 정한다
local bigW, bigH = MAP_BIG, MAP_BIG
local SMALL_SPAN = 1800 -- 작은 지도 한 변에 보이는 넓이 (칸). 2.2판: 1300 → 870. 3.99.35판: 870 → 1800 (훨씬 넓은 땅이 한눈에)
local bigZoom = 1
local bigCenter = Vector3.zero
local function viewZoom(): number
	local _, H = mapFrameOf(mapSky)
	return mapBig and bigZoom or (2 * H) / SMALL_SPAN
end
-- 지도 판을 옮긴다: 작은 지도는 내가 가운데, 큰 지도는 고른 가운데 (세상 밖이 보이지 않게 묶는다)
-- 지도 판 안쪽 크기 (UIScale을 곱하기 전 값)
local function mapInnerSize(): Vector2
	if mapBig then
		return Vector2.new(bigW - 12, bigH - 12)
	end
	return Vector2.new(MAP_SMALL - 12, MAP_SMALL - 12)
end
-- 세상 네모 한 변의 길이 (안쪽의 짧은 변 × 확대)
local function canvasSide(): number
	local inner = mapInnerSize()
	return math.min(inner.X, inner.Y) * viewZoom()
end
local function applyView(pos: Vector3?)
	if not mapCanvas then
		return
	end
	local C0, H = mapFrameOf(mapSky)
	local canvas = activeCanvas()
	local inner = mapInnerSize()
	local side = canvasSide()
	local c = mapBig and bigCenter or (pos or C0)
	local u, v = (c.X - C0.X + H) / (2 * H), (c.Z - C0.Z + H) / (2 * H)
	if mapBig then
		-- 세상이 판보다 작으면 가운데, 크면 끝을 넘어 비지 않게
		local hu, hv = inner.X / 2 / side, inner.Y / 2 / side
		u = hu >= 0.5 and 0.5 or math.clamp(u, hu, 1 - hu)
		v = hv >= 0.5 and 0.5 or math.clamp(v, hv, 1 - hv)
		bigCenter = Vector3.new(u * 2 * H - H + C0.X, 0, v * 2 * H - H + C0.Z)
	end
	canvas.Size = UDim2.fromOffset(side, side)
	canvas.Position = UDim2.fromOffset(inner.X / 2 - u * side, inner.Y / 2 - v * side)
end
-- 겹치는 글자 비켜 놓기 (중요한 것부터 자리를 잡는다). 2.1판: 감추지 않는다. 위아래로 비켜서라도 다 보인다
local function declutter()
	if not mapInner then
		return
	end
	-- 지도 판의 크기 (UIScale을 곱하기 전 값: 글자 크기도 같은 단위라 그대로 견준다)
	local inner = mapInnerSize()
	local cs = canvasSide()
	local canvas = activeCanvas()
	local ox = canvas.Position.X.Offset
	local oy = canvas.Position.Y.Offset
	local placed: { { number } } = {}
	for _, t in ipairs(mapSky and (mapHell and hellTexts or skyTexts) or mapTexts) do
		local l = t.label
		local size = mapBig and t.big or t.small
		t.base = t.base or UDim2.fromScale(l.Position.X.Scale, l.Position.Y.Scale)
		local base = t.base :: UDim2
		local px = ox + base.X.Scale * cs
		local py = oy + base.Y.Scale * cs
		local plain = string.gsub(l.Text, "<[^>]+>", "")
		local lines = string.split(plain, "\n")
		local wide = 0
		for _, ln in ipairs(lines) do
			wide = math.max(wide, utf8.len(ln) or #ln)
		end
		local w = wide * size * 0.62 + 4
		local h = #lines * size * 1.15
		local x0, x1 = px - w / 2, px + w / 2
		local inView = wide > 0 and x1 > 0 and py + h / 2 > 0 and x0 < inner.X and py - h / 2 < inner.Y
		-- 빈 자리를 찾아 위아래로 조금씩 비킨다 (끝내 못 찾으면 제자리에 겹쳐서라도 보인다)
		local dy = 0
		if inView then
			for _, k in ipairs({ 0, 1, -1, 2, -2, 3, -3 }) do
				local y0, y1 = py - h / 2 + k * h, py + h / 2 + k * h
				local free = true
				for _, r in ipairs(placed) do
					if x0 < r[3] and x1 > r[1] and y0 < r[4] and y1 > r[2] then
						free = false
						break
					end
				end
				if free then
					dy = k * h
					break
				end
			end
			table.insert(placed, { x0, py - h / 2 + dy, x1, py + h / 2 + dy })
		end
		l.Position = UDim2.new(base.X.Scale, 0, base.Y.Scale, dy)
		l.Visible = wide > 0
	end
end
local zoomBtns: { GuiObject } = {}
local function placeMap()
	-- 3.86판: 화면에 다 들어가게 (큰 지도는 가로 · 세로 모두, 작은 지도는 오른쪽 위에서 아래 막대 위까지)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if mapScaleObj then
		local sc = V.mapScale or 1
		if mapBig then
			-- 3.99.34판: 화면을 거의 다 채운다 (가로로 긴 화면이면 가로로 긴 지도)
			sc = math.max(0.3, math.min(sc, (vp.Y - 60) / 480))
			bigW = math.floor((vp.X - 24) / sc)
			bigH = math.floor((vp.Y - 60) / sc)
		else
			sc = math.min(sc, (vp.X * 0.45) / MAP_SMALL, (vp.Y - 160 - 200) / MAP_SMALL)
		end
		mapScaleObj.Scale = math.max(0.3, sc)
	end
	if mapBig then
		mapFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		mapFrame.Position = UDim2.fromScale(0.5, 0.5)
		mapFrame.Size = UDim2.new(0, bigW, 0, bigH)
	else
		mapFrame.AnchorPoint = Vector2.new(1, 0)
		-- 3.99.53판: 터치 기기는 오른쪽 맨 위 구석에 조금 작게 (터치 단추 · 퀘스트 칸과 멀리)
		local touch = V.device ~= "pc"
		mapFrame.Position = touch and UDim2.new(1, -6, 0, 52) or UDim2.new(1, -16, 0, 160)
		mapFrame.Size = UDim2.new(0, MAP_SMALL, 0, MAP_SMALL)
		if touch and mapScaleObj then
			mapScaleObj.Scale = math.max(0.3, mapScaleObj.Scale * 0.8)
		end
	end
	-- 휴대폰은 처음엔 작은 지도를 숨긴다 (🗺 단추로 꺼낼 수 있다). 어느 기기든 X로 숨길 수 있다
	local hidden = mapHiddenPref
	if hidden == nil then
		hidden = V.device == "phone"
	end
	mapFrame.Visible = (mapBig or not hidden) and not Config.BATTLE_MODE
	if mapHideBtn then
		mapHideBtn.Visible = not mapBig
	end
	if mapChip then
		mapChip.Visible = hidden and not mapBig and not Config.BATTLE_MODE
		mapChip.Position = V.device ~= "pc" and UDim2.new(1, -6, 0, 52) or UDim2.new(1, -16, 0, 160)
	end
	-- 3.99.74판: 휴대폰은 큰 지도의 땅 이름 글자를 키우고, 단추도 손가락 크기로
	local phoneK = V.device == "phone" and 1.35 or 1
	for _, list in ipairs({ mapTexts, skyTexts, hellTexts }) do
		for _, t in ipairs(list) do
			t.label.TextSize = mapBig and math.floor(t.big * phoneK) or t.small
		end
	end
	for i, b in ipairs(zoomBtns) do
		b.Visible = mapBig
		if V.device ~= "pc" and b:IsA("TextButton") and b.Text ~= "X" then
			b.Size = UDim2.new(0, 56, 0, 56)
			b.Position = UDim2.new(1, -10, 0, 10 + (i - 1) * 62)
		end
	end
	refreshRec()
	applyView(myPos())
	task.defer(declutter)
end
placeMapRef = placeMap
-- 3.86판: 화면 크기가 바뀌면 (measure 가 크기를 다시 정한 뒤) 지도도 다시 맞춘다
table.insert(V.hooks, function()
	if mapFrame then
		pcall(placeMap)
	end
end)

-- 길잡이·이야기 표시는 그 자리가 지금 보이는 지도 (땅 또는 하늘) 위에 있을 때만
local guideAt: Vector3? = nil
local storyMarkAt: Vector3? = nil
local function showMark(mark: GuiObject?, at: Vector3?)
	if not mark then
		return
	end
	local g = mark :: GuiObject
	g.Visible = at ~= nil and isSkyPos(at) == mapSky
	if at then
		g.Position = mapUV(at)
	end
end
local skyBtn: TextButton? = nil
local skyTitle: TextLabel? = nil
local inSkyNow = false
local inHellNow = false
-- 3.22판: 천상 지도 판에서 천상 섬들과 지옥 구역들 중 하나만 보인다
function UIB.setMapLayer(hell: boolean)
	mapHell = hell
	for _, o in ipairs(skyObjs) do
		o.Visible = not hell
	end
	for _, o in ipairs(hellObjs) do
		o.Visible = hell
	end
	for _, t in ipairs(skyTexts) do
		if hell then
			t.label.Visible = false
		end
	end
	for _, t in ipairs(hellTexts) do
		if not hell then
			t.label.Visible = false
		end
	end
	if skyCanvas then
		skyCanvas.BackgroundColor3 = hell and Color3.fromRGB(46, 22, 26) or Color3.fromRGB(196, 214, 238)
	end
	if skyTitle then
		skyTitle.Text = hell and "🔥 지옥" or "☁ 천상계"
	end
end
-- 지도를 땅 또는 하늘로 바꾼다 (나·적 점·길잡이를 그 판으로 옮긴다)
local function setMapWorld(sky: boolean)
	local sc = skyCanvas
	if sky == mapSky or not sc then
		return
	end
	mapSky = sky
	mapCanvas.Visible = not sky
	sc.Visible = sky
	local cv = activeCanvas()
	for _, d in ipairs(mapDots) do
		d.Parent = cv
	end
	mapMe.Parent = cv
	mapGuide.Parent = cv
	if storyMark then
		storyMark.Parent = cv
	end
	mapInner.BackgroundColor3 = sky and (mapHell and Color3.fromRGB(90, 40, 44) or Color3.fromRGB(150, 185, 225)) or Color3.fromRGB(70, 95, 120)
	if skyBtn then
		skyBtn.Text = sky and "⛰" or "☁"
	end
	if skyTitle then
		skyTitle.Visible = sky
	end
	bigZoom = 1
	bigCenter = (mapFrameOf(sky))
	showMark(mapGuide, guideAt)
	showMark(storyMark, storyMarkAt)
	placeMap()
end

-- 3.18판: 가벼운 그래픽 단추
function UI.refreshGfxButton()
	local b = V.gfxButton
	if b and UI.isLowGfx then
		b.Text = UI.isLowGfx() and "⚡ 그래픽: 가볍게" or "🌿 그래픽: 보통"
	end
end
function UI.toggleLowGfx()
	if not UI.setLowGfx or not UI.isLowGfx then
		return
	end
	local on = not UI.isLowGfx()
	UI.setLowGfx(on)
	UI.refreshGfxButton()
	UI.toast(on and "⚡ 가벼운 그래픽: 작은 풀·꽃·덤불을 내 화면에서 걷었어요 (끊길 때 좋아요)" or "🌿 보통 그래픽으로 돌아왔어요")
end

function UI.toggleMap()
	if Config.BATTLE_MODE then
		return -- 배틀그라운드에는 지도가 없다 (맵이 좁다)
	end
	mapBig = not mapBig
	if mapBig then
		-- 큰 지도는 온 세상부터. 3.99.74판: 터치 기기는 내 둘레를 확대해서 연다 (온 세상은 휴대폰 화면에서 너무 작았다)
		if V.device ~= "pc" and myPos() then
			bigZoom = 2.6
			bigCenter = myPos() or Vector3.zero
		else
			bigZoom = 1
			bigCenter = (mapFrameOf(mapSky))
		end
		placeMap()
	elseif mapSky ~= inSkyNow then
		-- 작은 지도는 늘 내가 서 있는 세상
		setMapWorld(inSkyNow)
	else
		placeMap()
	end
end

local function zoomBy(k: number)
	bigZoom = math.clamp(bigZoom * k, 1, 6)
	applyView(nil)
	declutter()
end

-- 3.22판 지옥 지도 층: 천상 지도 판 위에 얹어 두었다가 지옥에 있을 때만 보인다
function UIB.buildHellLayer(cv: Frame)
	local H = Config.HELL
	if not H or not H.zones then
		return
	end
	local before = #cv:GetChildren()
	local list = cv:GetChildren()
	local function label(at: Vector3, t: string, small: number, big: number, color: Color3, z: number, prio: number): TextLabel
		local l = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(at, true), Size = UDim2.new(0, 10, 0, 10), AutomaticSize = Enum.AutomaticSize.XY, Text = t, TextSize = small, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.15, TextWrapped = false, RichText = true, ZIndex = z, Visible = false, Parent = cv })
		table.insert(hellTexts, { label = l, prio = prio, small = small, big = big })
		return l
	end
	local mapH = 1700
	-- 동굴 바닥 (붉은 어둠)
	local floor = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(Vector3.zero, true), Size = UDim2.fromScale(2 * H.radius / (2 * mapH), 2 * H.radius / (2 * mapH)), BackgroundColor3 = Color3.fromRGB(70, 36, 40), BorderSizePixel = 0, ZIndex = 5, Visible = false, Parent = cv }, { corner(9999), stroke(Color3.fromRGB(255, 110, 60), 2) })
	table.insert(hellObjs, floor)
	for _, z in ipairs(H.zones) do
		local d = 2 * z.radius / (2 * mapH)
		local disc = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(z.at, true), Size = UDim2.fromScale(d, d), BackgroundColor3 = z.ground:Lerp(Color3.fromRGB(255, 90, 50), 0.18), BorderSizePixel = 0, ZIndex = 7, Visible = false, Parent = cv }, { corner(9999), stroke(Color3.fromRGB(255, 180, 120), 2) })
		table.insert(hellObjs, disc)
		if z.boss then
			label(z.boss.at, "👹", 13, 16, C.red, 9, 3)
		end
		local tag = label(z.at + Vector3.new(0, 0, z.safe and z.radius * 0.72 or 0), z.name, 11, 13, Color3.new(1, 1, 1), 9, z.safe and 2.5 or 2)
		if not z.safe then
			regionTags["sky_" .. z.id] = { label = tag, name = z.name, hi = addHi(disc, true) }
		end
	end
	label(H.zones[1].at + Vector3.new(-120, 0, 70), "⬆", 12, 15, Color3.new(1, 1, 1), 8, 1.5)
	local _ = before
	local _l = list
end

-- 천상 지도: 구름 바다 위의 섬과 다리, 섬 이름과 권장 전투력, 보스, 천궁의 문과 가게, 천상의 사부
function UIB.buildSkyMap()
	local SKY = Config.SKY
	if not SKY then
		return
	end
	local cv = new("Frame", { Name = "SkyCanvas", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(196, 214, 238), BorderSizePixel = 0, Visible = false, ZIndex = 5, Parent = mapInner })
	skyCanvas = cv
	local H = SKY_MAP_H
	local function label(at: Vector3, t: string, small: number, big: number, color: Color3, z: number, prio: number): TextLabel
		local l = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(at, true), Size = UDim2.new(0, 10, 0, 10), AutomaticSize = Enum.AutomaticSize.XY, Text = t, TextSize = small, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.15, TextWrapped = false, RichText = true, ZIndex = z, Parent = cv })
		table.insert(skyTexts, { label = l, prio = prio, small = small, big = big })
		return l
	end
	-- 흘러가는 구름 바다 (옅은 흰 구름 덩이)
	for i = 1, 18 do
		local a = i * 2.39996
		local rr = 0.12 + 0.36 * ((i * 0.618) % 1)
		local w = 0.1 + 0.08 * ((i * 0.37) % 1)
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.cos(a) * rr, 0.5 + math.sin(a) * rr), Size = UDim2.fromScale(w, w * 0.55), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 5, Parent = cv }, { corner(99) })
	end
	-- 다리 (숨은 다리는 그리지 않는다)
	for _, br in ipairs(SKY.bridges) do
		local a, b = SKY.islands[br[1]], SKY.islands[br[2]]
		if a and b and not br.hidden and not a.hidden and not b.hidden then
			local d = b.at - a.at
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV((a.at + b.at) / 2, true), Size = UDim2.new(Vector3.new(d.X, 0, d.Z).Magnitude / (2 * H), 0, 0, 4), Rotation = math.deg(math.atan2(d.Z, d.X)), BackgroundColor3 = Color3.fromRGB(240, 228, 196), BorderSizePixel = 0, ZIndex = 6, Parent = cv }, { stroke(Color3.fromRGB(150, 130, 95), 1) })
		end
	end
	-- 섬
	for _, isl in ipairs(SKY.islands) do
		if not isl.hidden then
			local d = 2 * isl.radius / (2 * H)
			local islF = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(isl.at, true), Size = UDim2.fromScale(d, d), BackgroundColor3 = isl.ground, BorderSizePixel = 0, ZIndex = 7, Parent = cv }, { corner(9999), stroke(Color3.new(1, 1, 1), 2) })
			if isl.boss then
				label(isl.boss.at, "👹", 13, 16, C.red, 9, 3)
			elseif isl.raid then
				label(isl.at, "⚔", 14, 17, C.red, 9, 3)
			end
			local tagAt = isl.at + Vector3.new(0, 0, isl.safe and isl.radius * 0.72 or 0)
			local tag = label(tagAt, isl.name, 11, 13, Color3.new(1, 1, 1), 9, isl.safe and 2.5 or 2)
			if not isl.safe then
				regionTags["sky_" .. isl.id] = { label = tag, name = isl.name, hi = addHi(islF, true) }
			end
		end
	end
	-- 천궁 안의 문과 가게 (작은 지도에선 표시만, 이름은 덜 중요)
	local town = SKY.islands[1].at
	for _, it in ipairs({
		{ Vector3.new(-100, 0, 100), "⬇", "땅으로" },
		{ Vector3.new(100, 0, -100), "🏮", "객잔" },
		{ Vector3.new(100, 0, 100), "💎", "천상 상점" },
		{ Vector3.new(72, 0, 34), "🗼", "천층탑" },
		{ Vector3.new(72, 0, -34), "🌀", "구름 미궁" },
		{ Vector3.new(-78, 0, 30), "⚔", "투기장 문" },
	}) do
		label(town + it[1], it[2], 12, 15, Color3.new(1, 1, 1), 8, 1.5)
		label(town + it[1] + Vector3.new(0, 0, 34), it[3], 9, 11, Color3.fromRGB(70, 60, 45), 8, 1)
	end
	-- 천상의 사부 (숨은 사부는 지도에 없다). 찾기 전엔 물음표만
	for id, m in pairs(Config.MASTERS) do
		local style = Config.STYLE_BY_ID[id]
		if style and not m.secret and isSkyPos(m.at) and not masterMarks[id] then
			local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(m.at, true), Size = UDim2.new(0, 22, 0, 22), BackgroundTransparency = 1, ZIndex = 8, Parent = cv }, { corner(99) })
			local st = new("UIStroke", { Color = style.color, Thickness = 2, Enabled = false, Parent = ring })
			local icon = label(m.at, "❓", 14, 17, Color3.fromRGB(90, 80, 70), 9, 3)
			masterMarks[id] = { stroke = st, icon = icon, color = style.color, glyph = style.icon }
		end
	end
	table.sort(skyTexts, function(x, y)
		return x.prio > y.prio
	end)
	for _, ch in ipairs(cv:GetChildren()) do
		if ch:IsA("GuiObject") and not ch:IsA("TextLabel") then
			table.insert(skyObjs, ch)
		end
	end
	UIB.buildHellLayer(cv)
	table.sort(hellTexts, function(x, y)
		return x.prio > y.prio
	end)
	skyTitle = text({ Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(0, 160, 0, 20), Text = "☁ 천상계", TextSize = 15, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.1, Visible = false, ZIndex = 12, Parent = mapFrame })
	refreshRec()
end

function UIB.buildMap()
	mapFrame = new("Frame", { Name = "Map", BackgroundColor3 = Color3.fromRGB(40, 50, 35), BackgroundTransparency = 0.1, ZIndex = 5, Parent = gui }, { corner(12), stroke(C.line, 2) })
	mapScaleObj = scaled(mapFrame, "map")
	mapInner = new("Frame", { Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = Color3.fromRGB(70, 95, 120), ClipsDescendants = true, ZIndex = 5, Parent = mapFrame }, { corner(8) })
	-- 모든 것을 얹는 판 (작은 지도에서는 크게 키워 나를 따라 옮긴다)
	mapCanvas = new("Frame", { Name = "Canvas", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(95, 125, 75), BorderSizePixel = 0, ZIndex = 5, Parent = mapInner })
	local canvas = mapCanvas
	local H = Config.WORLD_HALF
	local function rect(center: Vector3, size: Vector3, color: Color3, z: number): Frame
		return new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(center), Size = UDim2.fromScale(size.X / (2 * H), size.Z / (2 * H)), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Parent = canvas })
	end
	local function label(at: Vector3, t: string, small: number, big: number, color: Color3, z: number, prio: number): TextLabel
		local l = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV(at), Size = UDim2.new(0, 10, 0, 10), AutomaticSize = Enum.AutomaticSize.XY, Text = t, TextSize = small, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.15, TextWrapped = false, RichText = true, ZIndex = z, Parent = canvas })
		table.insert(mapTexts, { label = l, prio = prio, small = small, big = big })
		return l
	end
	-- 길
	for _, road in ipairs(Config.Roads) do
		for i = 1, #road - 1 do
			local a, b = road[i], road[i + 1]
			local d = b - a
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = mapUV((a + b) / 2), Size = UDim2.new(d.Magnitude / (2 * H), 0, 0, 3), Rotation = math.deg(math.atan2(d.Z, d.X)), BackgroundColor3 = Color3.fromRGB(190, 165, 120), BorderSizePixel = 0, ZIndex = 6, Parent = canvas })
		end
	end
	-- 지역과 사부: 표시(사부·보스)는 늘 보이고 이름과 권장 전투력은 한 덩어리
	for _, r in ipairs(Config.Regions) do
		if not r.noGround then
			local f = rect(r.center, r.size, r.ground, 6)
			f.BackgroundTransparency = 0.15
			local style = r.master and Config.STYLE_BY_ID[r.master]
			local tagAt = r.center
			if style then
				-- 사부 자리는 찾기 전엔 물음표만
				local st = new("UIStroke", { Color = style.color, Thickness = 2, Enabled = false, Parent = f })
				local icon = label(r.masterAt, "❓", 14, 17, Color3.fromRGB(220, 210, 190), 9, 3)
				masterMarks[r.master] = { stroke = st, icon = icon, color = style.color, glyph = style.icon }
				tagAt = r.masterAt + Vector3.new(0, 0, 95)
			elseif r.boss then
				label(r.boss.at, "👹", 13, 16, C.red, 9, 3)
			end
			local tag = label(tagAt, r.name, 11, 12, Color3.new(1, 1, 1), 9, r.id == "village" and 2.5 or 2)
			regionTags[r.id] = { label = tag, name = r.name, hi = (not r.safe) and addHi(f, false) or nil }
		end
	end
	-- 큰 볼거리 (표시는 조금 덜 중요, 이름은 가장 덜 중요)
	for _, lm in ipairs(Config.Landmarks) do
		label(lm.at, lm.icon, 13, 15, Color3.new(1, 1, 1), 8, 1.5)
		label(lm.at + Vector3.new(0, 0, 80), lm.name, 10, 11, Color3.fromRGB(230, 225, 210), 8, 1)
	end
	-- 3.16.4판: 주막 (깨어날 곳을 정하는 곳)
	for _, j in ipairs(Config.JUMAK or {}) do
		if not j.village then
			label(j.at, "🏮", 11, 13, Color3.new(1, 1, 1), 8, 1.4)
		end
	end
	table.sort(mapTexts, function(x, y)
		return x.prio > y.prio
	end)
	refreshRec()
	task.spawn(function()
		local f = game:GetService("ReplicatedStorage"):WaitForChild("KwonRegionPower", 60)
		if f then
			refreshRec()
			f.AttributeChanged:Connect(function()
				refreshRec()
				declutter()
			end)
		end
	end)
	-- 적 점 (가까운 것만)
	for i = 1, 50 do
		mapDots[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 5, 0, 5), BackgroundColor3 = Color3.fromRGB(255, 60, 50), BorderSizePixel = 0, Visible = false, ZIndex = 10, Parent = canvas }, { corner(99) })
	end
	mapGuide = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 20, 0, 20), BackgroundTransparency = 1, Visible = false, ZIndex = 11, Parent = canvas }, { corner(99), stroke(Color3.fromRGB(255, 240, 120), 3) })
	storyMark = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 14, 0, 14), Rotation = 45, BackgroundColor3 = Color3.fromRGB(255, 170, 60), BorderSizePixel = 0, Visible = false, ZIndex = 11, Parent = canvas }, { stroke(Color3.new(0, 0, 0), 1.5) })
	mapMe = text({ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 20, 0, 20), Text = "▲", TextSize = 18, TextColor3 = Color3.fromRGB(255, 255, 255), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0, TextWrapped = false, ZIndex = 12, Parent = canvas })
	text({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -6), Size = UDim2.new(0, 220, 0, 18), Text = UIB.isTouch() and "두 손가락 · ＋－: 확대 · 끌기: 이동 · X: 닫기" or "M: 지도 크게 · 휠: 확대", TextSize = 13, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.2, ZIndex = 12, Parent = mapFrame })
	-- 큰 지도: 확대·축소·내 자리 단추, 휠과 끌기
	for i, spec in ipairs({ { "＋", 1.4 }, { "－", 1 / 1.4 }, { "◎", 0 } }) do
		local b = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10 + (i - 1) * 46), Size = UDim2.new(0, 40, 0, 40), Text = spec[1], TextSize = 22, BackgroundColor3 = C.panel2, ZIndex = 13, Visible = false, Parent = mapFrame }, function()
			if spec[2] == 0 then
				bigZoom = math.max(bigZoom, 3)
				bigCenter = myPos() or Vector3.zero
				applyView(nil)
				declutter()
			else
				zoomBy(spec[2])
			end
		end)
		table.insert(zoomBtns, b)
	end
	-- 땅 ↔ 하늘 지도 바꾸기
	skyBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10 + 3 * 46), Size = UDim2.new(0, 40, 0, 40), Text = "☁", TextSize = 22, BackgroundColor3 = C.panel2, ZIndex = 13, Visible = false, Parent = mapFrame }, function()
		setMapWorld(not mapSky)
	end)
	table.insert(zoomBtns, (skyBtn :: any) :: GuiObject)
	-- 3.71판: 큰 지도 닫기 (휴대폰은 M 키가 없어 닫을 길이 없었다). 왼쪽 위, 손가락 크기
	local closeBtn = button({ AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(0, 48, 0, 48), Text = "X", TextSize = 26, BackgroundColor3 = Color3.fromRGB(170, 50, 45), ZIndex = 14, Visible = false, Parent = mapFrame }, function()
		if mapBig then
			UI.toggleMap()
		end
	end)
	table.insert(zoomBtns, closeBtn)
	-- 3.99.53판: 작은 지도 숨기기 X (오른쪽 위) 와 다시 꺼내는 🗺 단추
	mapHideBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.new(0, 30, 0, 30), Text = "X", TextSize = 16, BackgroundColor3 = C.panel2, ZIndex = 14, Parent = mapFrame }, function()
		mapHiddenPref = true
		pcall(placeMapRef)
	end)
	mapChip = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 160), Size = UDim2.new(0, 96, 0, 40), Text = "🗺 지도", TextSize = 16, BackgroundColor3 = C.bg, ZIndex = 6, Visible = false, Parent = gui }, function()
		mapHiddenPref = false
		pcall(placeMapRef)
	end)
	local dragging = false
	local dragLast = Vector3.zero
	-- (입력 연결이 실패해도 지도는 그대로 쓰이게)
	pcall(function()
		mapInner.InputBegan:Connect(function(input: InputObject)
			if mapBig and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = true
				dragLast = input.Position
			elseif not mapBig and input.UserInputType == Enum.UserInputType.Touch then
				-- 태블릿: 작은 지도를 누르면 크게
				UI.toggleMap()
			end
		end)
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
		-- 3.99.74판: 두 손가락으로 벌리고 오므려 확대 · 축소 (큰 지도)
		local lastPinch = 1
		UserInputService.TouchPinch:Connect(function(_touches, scale: number, _vel, state: Enum.UserInputState)
			if not mapBig then
				return
			end
			if state == Enum.UserInputState.Begin then
				lastPinch = scale
				dragging = false
				return
			end
			local k = scale / math.max(0.01, lastPinch)
			lastPinch = scale
			if math.abs(k - 1) > 0.01 then
				bigZoom = math.clamp(bigZoom * k, 1, 6)
				applyView(nil)
				declutter()
			end
		end)
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if not mapBig then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				zoomBy(input.Position.Z > 0 and 1.25 or 0.8)
			elseif dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - dragLast
				dragLast = input.Position
				local cs = math.max(1, activeCanvas().AbsoluteSize.X)
				local _, VH = mapFrameOf(mapSky)
				bigCenter -= Vector3.new(d.X / cs * 2 * VH, 0, d.Y / cs * 2 * VH)
				applyView(nil)
				declutter()
			end
		end)
	end)
	UIB.buildSkyMap()
	placeMap()
end

-- 길잡이: 화면에 사부 자리를 띄운다 (가까이 가면 꺼진다)
function UI.setGuide(styleId: string?)
	if guidePart then
		guidePart:Destroy()
	end
	guidePart = nil
	guideLabel = nil
	guideStyle = nil
	guideAt = nil
	if mapGuide then
		mapGuide.Visible = false
	end
	UIB.navGuide = nil
	local m = styleId and Config.MASTERS[styleId]
	local style = styleId and Config.STYLE_BY_ID[styleId]
	if not m or not style then
		UIB.nav()
		return
	end
	guideStyle = styleId
	local p = Instance.new("Part")
	p.Name = "KwonGuide"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = m.at + Vector3.new(0, 12, 0)
	p.Parent = workspace
	local bb = new("BillboardGui", { Size = UDim2.new(0, 300, 0, 76), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 100000, Parent = p })
	guideLabel = text({ Size = UDim2.fromScale(1, 1), TextSize = 24, Font = Enum.Font.GothamBlack, TextColor3 = style.color, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0, Parent = bb })
	guidePart = p
	guideAt = m.at
	UIB.navGuide = { at = m.at, color = style.color }
	UIB.nav()
	showMark(mapGuide, m.at)
	UI.toast(string.format("📍 %s · %s에게 가세요 (하늘로 솟은 빛기둥)", m.region, m.name))
end

------------------------------------------------------------------------
-- 이야기: 지금 할 일 (왼쪽), 대화 창 (아래), 목표 표시, 사부 빛기둥, 땅마다 공기
------------------------------------------------------------------------
local storyBox: Frame
local storyTitle: TextLabel
local storyGoal: TextLabel
local storyPart: Part? = nil
local storyLabel: TextLabel? = nil
local storyAt: Vector3? = nil
local storyAcceptBtn: TextButton? = nil
local dialogLine: string? = nil -- 3.99.3판: 받기를 누르면 이 줄기의 이야기를 받는다
local trackerBox: Frame? = nil -- 3.99.3판: 천상 · 지옥 줄기와 사부의 부탁 (이야기 칸 아래)
local trackerChip: TextButton? = nil
local trackerHidden: { [string]: boolean } = {}
local storyChip: TextButton? = nil
local storyHidden = false
local lastStoryState: any = nil

local function countKeys(t: any): number
	local n = 0
	if type(t) == "table" then
		for _ in pairs(t) do
			n += 1
		end
	end
	return n
end

local function nameOf(id: string?): string
	if not id then
		return ""
	end
	local e = Config.Enemies[id] or Config.Bosses[id]
	return e and e.name or id
end

-- 목표 자리: 정해진 곳이 없으면 (시험·배우기) 가장 가까운 알맞은 사부
-- 3.102.44판 길잡이 선: 사부 길잡이를 켰으면 그쪽, 아니면 이야기 목표
function UIB.nav()
	UIB.Nav = UIB.Nav or require(script.Parent:WaitForChild("NavTrail"))
	local g = UIB.navGuide
	if UIB.navOff then
		UIB.Nav.set(nil)
	elseif g then
		UIB.Nav.set(g.at, g.color)
	elseif UIB.navStory then
		UIB.Nav.set(UIB.navStory, Color3.fromRGB(255, 190, 90))
	else
		UIB.Nav.set(nil)
	end
end

function UIB.goalTarget(s: any, g: any): Vector3?
	if g.kind == "talk" then
		return Config.ELDER_AT
	end
	-- 3.102.38판 사부 찾기: 아직 찾지 않은 (숨지 않은) 사부 가운데 가장 가까운 곳 (하늘 위 사부는 빼고)
	if g.kind == "found" then
		local pos = myPos() or Vector3.zero
		local best, bestD = nil, math.huge
		for id, m in pairs(Config.MASTERS) do
			if not m.secret and m.at and m.at.Y < 500 and not (s.found and s.found[id]) then
				local d = (m.at - pos).Magnitude
				if d < bestD then
					best, bestD = m.at, d
				end
			end
		end
		if best then
			return best
		end
	end
	if g.at then
		return g.at
	end
	-- 3.49판 보스 여럿: 아직 쓰러뜨리지 않은 보스 가운데 가장 가까운 곳
	if g.kind == "bosses" then
		local pos = myPos() or Vector3.zero
		local best, bestD = nil, math.huge
		for _, id in ipairs(g.ids or {}) do
			local at = Config.BOSS_AT[id]
			if at and not (s.bosses and (s.bosses[id] or 0) > 0) then
				local d = (at - pos).Magnitude
				if d < bestD then
					best, bestD = at, d
				end
			end
		end
		return best
	end
	-- 3.102.27판: 그 등급 이상을 가르치는 가장 가까운 사부 (숨은 사부는 찾은 뒤에만)
	if g.kind == "grade" then
		local pos = myPos() or Vector3.zero
		local want = Config.gradeIndex(g.grade or "전설")
		local best, bestD = nil, math.huge
		for id, m in pairs(Config.MASTERS) do
			local st = Config.STYLE_BY_ID[id]
			if st and (not m.secret or (s.found and s.found[id])) and Config.gradeIndex(st.grade) >= want and not table.find(s.styles or {}, id) then
				local d = (m.at - pos).Magnitude
				if d < bestD then
					best, bestD = m.at, d
				end
			end
		end
		return best
	end
	if g.kind == "trial" or g.kind == "learn" then
		local pos = myPos() or Vector3.zero
		local best, bestD = nil, math.huge
		for id, m in pairs(Config.MASTERS) do
			local ok = s.found and s.found[id] and not table.find(s.styles, id)
			if g.kind == "trial" then
				ok = ok and not (s.trials and s.trials[id])
			else
				ok = ok and s.trials and s.trials[id]
			end
			local d = (m.at - pos).Magnitude
			if ok and d < bestD then
				best, bestD = m.at, d
			end
		end
		return best
	end
	return nil
end

function UIB.goalText(s: any, g: any): string
	local k = g.kind
	local prog = s.prog or 0
	if k == "talk" then
		return V.device ~= "pc" and "청운 장로에게 말 걸기 (단추 누르기)" or "청운 장로에게 말 걸기 (T)"
	elseif k == "kill" then
		if g.zone then
			return string.format("%s에서 %s 쓰러뜨리기  %d / %d", g.zone, nameOf(g.id), prog, g.n or 1)
		end
		return string.format("%s 쓰러뜨리기  %d / %d", nameOf(g.id), prog, g.n or 1)
	elseif k == "train" then
		return string.format("수련터에서 수련하기  %d / %d", prog, g.n or 1)
	-- 3.9판 튜토리얼
	elseif k == "hit" then
		return string.format(V.device ~= "pc" and "목인 치기 (👊 단추)  %d / %d" or "목인 치기 (클릭 · 👊)  %d / %d", prog, g.n or 1)
	elseif k == "heavy" then
		return string.format(V.device ~= "pc" and "강타 맞히기 (💥 단추)  %d / %d" or "강타 맞히기 (오른쪽 클릭 · 💥)  %d / %d", prog, g.n or 1)
	elseif k == "skill" then
		return string.format(V.device ~= "pc" and "기술 쓰기 (E 단추)  %d / %d" or "기술 쓰기 (E)  %d / %d", prog, g.n or 1)
	elseif k == "found" then
		return string.format("소문을 따라 사부 찾기  %d / %d", countKeys(s.found), g.n or 1)
	elseif k == "bosses" then
		local names = {}
		for _, id in ipairs(g.ids or {}) do
			local b = Config.Bosses[id]
			local nm = b and (string.split(b.name, " · ")[1]) or id
			table.insert(names, (s.bosses and (s.bosses[id] or 0) > 0) and ("✔" .. nm) or nm)
		end
		return string.format("보스 쓰러뜨리기 (%s)  %d / %d", table.concat(names, " · "), prog, #(g.ids or {}))
	elseif k == "geuk" then
		return string.format("극 권법 익히기 (숨은 사부)  %d / %d", prog, g.n or 1)
	-- 3.102.27판
	elseif k == "grade" then
		return string.format("%s 등급 이상 권법 익히기 (메뉴 → 권법에서 얻는 법)  %d / %d", g.grade or "전설", prog, g.n or 1)
	elseif k == "trial" then
		return "사부 곁에서 T · 사부의 시험 통과하기"
	elseif k == "learn" then
		local want = g.id and Config.STYLE_BY_ID[g.id]
		if want then
			return want.icon .. " " .. want.name .. " 익히기 (숨은 사부)"
		end
		return string.format("사부에게 권법 배우기  %d / %d", #s.styles, g.n or 1)
	elseif k == "realm" then
		local r = Config.Realms[g.n]
		return string.format("%s의 경지에 오르기 (지금 %s)", r and r.name or "", Config.Realms[s.realm].name)
	elseif k == "boss" then
		return nameOf(g.id) .. " 쓰러뜨리기"
	elseif k == "fragment" then
		return string.format("비급 조각 찾기  %d / %d (지도에 없다)", countKeys(s.fragments), g.n or 1)
	-- 2.7.7판: 게임 전체를 이끄는 목표들
	elseif k == "sky" then
		return "천상 문으로 천상계에 오르기 (마을 안)"
	elseif k == "manual" then
		return string.format("심법 두루마리 펼쳐 심법 얻기  %d / %d (메뉴 → 심법)", countKeys(s.manuals), g.n or 1)
	elseif k == "tower" then
		return string.format("천층탑 %d층 넘기 (최고 %d층)", g.n or 1, s.towerBest or 0)
	elseif k == "mastery" then
		local st = Config.STYLE_BY_ID[s.style or ""]
		local lv = st and s.mastery and s.mastery[st.id] and s.mastery[st.id].lv or 0
		return string.format("%s 숙련 %d 만들기 (지금 %d)", st and st.name or "지금 권법", g.n or 1, lv)
	elseif k == "enlight" then
		return string.format("숙련 %d인 권법 하나 깨닫기 (메뉴 → 권법 → 깨달음)", Config.MASTERY_FULL)
	elseif k == "maze" then
		return "구름 미궁 끝까지 넘기 (천궁 광장 🌀 문)"
	elseif k == "raid" then
		return "천공 투기장에서 천겁 쓰러뜨리기 (천궁 광장 ⚔ 문)"
	elseif k == "rebirth" then
		return string.format("환생하기  %d / %d (천외천에서, 메뉴 → 환생)", s.rebirth or 0, g.n or 1)
	elseif k == "perk" then
		local used = 0
		for _, lv in pairs(s.perks or {}) do
			used += lv
		end
		return string.format("환생 특전 사기  %d / %d (능력치 창 → ♻ 환생 특전)", used, g.n or 1)
	elseif k == "samsara" then
		return string.format("윤회의 시련 넘기  %d / %d (이번 삶에서 %s에 오른 뒤 능력치 창 → ☯)", s.samsara or 0, g.n or 1, Config.Realms[Config.SAMSARA.realm].name)
	elseif k == "awaken" then
		return "진 권법 하나 익히기 (상급 권법에서 깨는 것은 지금, 전설 이상은 환생 뒤)"
	elseif k == "transcend" then
		return "초월 권법(초) 하나 익히기 (숨은 초월의 사부)"
	end
	return "강호를 마음껏 누비기"
end

local function clearStoryPart()
	if storyPart then
		storyPart:Destroy()
	end
	storyPart = nil
	storyLabel = nil
end

-- 3.99.3판: 퀘스트 목록 (천상 · 지옥 줄기, 진행 중인 사부의 부탁). 칸마다 X 로 숨기고, 숨긴 것은 아래 단추로 다시 띄운다
local function refreshTracker(s: any)
	local box = trackerBox
	if not box then
		return
	end
	for _, c in ipairs(box:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if Config.BATTLE_MODE or not s then
		box.Visible = false
		if trackerChip then
			trackerChip.Visible = false
		end
		return
	end
	local entries = {}
	for _, ln in ipairs({ "sky", "hell" }) do
		local L = s.lines and s.lines[ln]
		local list = Config.StoryLines and Config.StoryLines[ln]
		local info = Config.STORY_LINE_INFO and Config.STORY_LINE_INFO[ln]
		if L and list and info then
			local ch = list[L.story or 1]
			if ch and ch.goal.kind ~= "done" then
				if L.accepted then
					local proxy = setmetatable({ prog = L.prog or 0 }, { __index = s })
					table.insert(entries, { key = ln, title = string.format("%s %s %d장 · %s", info.icon, ln == "sky" and "천상" or "지옥", L.story or 1, ch.title), goal = "▶ " .. UIB.goalText(proxy, ch.goal), color = ln == "sky" and Color3.fromRGB(190, 220, 255) or Color3.fromRGB(255, 160, 120) })
				else
					table.insert(entries, { key = ln, title = string.format("%s %s · 새 이야기", info.icon, ln == "sky" and "천상" or "지옥"), goal = string.format("%s에게 말을 걸어 받으세요", info.who), color = Color3.fromRGB(200, 200, 200) })
				end
			end
		end
	end
	-- 사부의 부탁: 시작했고 아직 그 권법을 익히지 않은 것
	local owned = {}
	for _, id in ipairs(s.styles or {}) do
		owned[id] = true
	end
	for id, cur in pairs(s.mq or {}) do
		local MQ = Config.MINIQUEST and Config.MINIQUEST[id]
		if MQ and type(cur) == "number" and cur > 0 and not owned[id] then
			local stp = MQ.steps[cur]
			local goal
			if stp then
				local got = (s.mqn and s.mqn[id]) or 0
				local total = stp.kind == "find" and #(stp.items or {}) or (stp.kind == "order" and #(stp.stones or {}) or ((stp.kind == "kill" or stp.kind == "boss" or stp.kind == "drop") and (stp.n or 1) or 0))
				goal = "▶ " .. stp.text .. (total > 0 and string.format(" (%d/%d)", got, total) or "") .. (stp.night and " 🌙" or (stp.day and " ☀" or ""))
			else
				goal = "▶ 사부에게 돌아가 시험을 청하라"
			end
			local m = Config.MASTERS[id]
			table.insert(entries, { key = "mq:" .. id, title = string.format("🎴 %s의 부탁 · %s (%d/%d)", m and m.name or "사부", MQ.title, math.min(cur, #MQ.steps), #MQ.steps), goal = goal, color = Color3.fromRGB(184, 224, 255) })
		end
	end
	table.sort(entries, function(a, b)
		return a.key < b.key
	end)
	local shown, hidden = 0, 0
	for _, e in ipairs(entries) do
		if trackerHidden[e.key] then
			hidden += 1
		else
			shown += 1
			local row = new("Frame", { Name = e.key, Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.bg, BackgroundTransparency = 0.35, LayoutOrder = shown, Parent = box }, { corner(8), stroke(e.color, 1) })
			text({ Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -44, 0, 20), TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = e.color, TextTruncate = Enum.TextTruncate.AtEnd, Text = e.title, Parent = row })
			text({ Position = UDim2.new(0, 8, 0, 25), Size = UDim2.new(1, -16, 0, 38), TextSize = 14, TextColor3 = C.text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Text = e.goal, Parent = row })
			local key = e.key
			button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.new(0, 22, 0, 20), Text = "X", TextSize = 13, BackgroundColor3 = C.panel2, Parent = row }, function()
				trackerHidden[key] = true
				refreshTracker(s)
			end)
		end
	end
	box.Visible = shown > 0
	if trackerChip then
		trackerChip.Visible = hidden > 0
		trackerChip.Text = string.format("📋 숨긴 퀘스트 %d", hidden)
	end
end
UIB.refreshTracker = refreshTracker

local function refreshStory(s: any)
	pcall(refreshTracker, s)
	local ch = Config.Story[s.story or 1]
	if not storyBox or not ch then
		return
	end
	if Config.BATTLE_MODE then
		-- 배틀그라운드에는 이야기가 없다
		storyBox.Visible = false
		if storyChip then
			storyChip.Visible = false
		end
		clearStoryPart()
		return
	end
	lastStoryState = s
	-- 3.30판: 받지 않은 이야기는 화면에 아무것도 띄우지 않는다 (장로에게 가서 받는다). 받은 뒤에만 목표 칸이 보인다
	local accepted = s.accepted ~= false and ch.goal.kind ~= "done"
	-- 3.102.46판: 받지 않은 장이 있으면 '받으세요' 칸을 띄우고 길잡이가 장로에게 이끈다 (다음 장은 저절로 받으니 처음이나 예전 기록에서만 나온다)
	local waiting = not accepted and ch.goal.kind ~= "done"
	UIB.navOff = s.seen ~= nil and s.seen["nav_off"] == true
	if UIB.navBtn then
		UIB.navBtn.Text = UIB.navOff and "🧭 꺼짐" or "🧭 켜짐"
		UIB.navBtn.BackgroundColor3 = UIB.navOff and C.panel2 or Color3.fromRGB(150, 105, 40)
	end
	storyBox.Visible = (accepted or waiting) and not storyHidden
	if storyChip then
		storyChip.Visible = (accepted or waiting) and storyHidden
	end
	if storyAcceptBtn then
		storyAcceptBtn.Visible = waiting
	end
	storyGoal.Size = waiting and UDim2.new(1, -150, 0, 48) or UDim2.new(1, -20, 0, 48)
	if not accepted then
		clearStoryPart()
		storyAt = nil
		if waiting then
			storyTitle.Text = string.format("📜 새 이야기 · %s", ch.title)
			storyGoal.Text = "▶ 청운 장로에게 가서 받으세요 (또는 📜 받기)"
			UIB.navStory = (not storyHidden) and Config.ELDER_AT or nil
		else
			UIB.navStory = nil
		end
		UIB.nav()
		return
	end
	if accepted then
		storyTitle.Text = string.format("📜 %d장 · %s", s.story or 1, ch.title)
		storyGoal.Text = "▶ " .. UIB.goalText(s, ch.goal)
	else
		storyTitle.Text = string.format("📜 새 이야기 · %s", ch.title)
		storyGoal.Text = "▶ 받으면 목표가 표시돼요"
	end
	-- 장로에게 말 걸기는 장로 이름표가 있으니 따로 띄우지 않는다
	-- 3.102.44판 길잡이 선은 장로에게 말 걸기도 이끈다
	UIB.navStory = (accepted and not storyHidden) and UIB.goalTarget(s, ch.goal) or nil
	UIB.nav()
	local at = (accepted and not storyHidden and ch.goal.kind ~= "talk") and UIB.goalTarget(s, ch.goal) or nil
	if at ~= storyAt then
		storyAt = at
		clearStoryPart()
		if at then
			local p = Instance.new("Part")
			p.Name = "KwonStoryMark"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.Size = Vector3.new(1, 1, 1)
			p.Position = at + Vector3.new(0, 14, 0)
			p.Parent = workspace
			local bb = new("BillboardGui", { Size = UDim2.new(0, 260, 0, 64), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 100000, Parent = p })
			storyLabel = text({ Size = UDim2.fromScale(1, 1), TextSize = 20, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 190, 90), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0, Parent = bb })
			storyPart = p
		end
	end
	storyMarkAt = at
	showMark(storyMark, at)
end

function UIB.storyTick(pos: Vector3)
	if storyAt and storyLabel and storyPart then
		local dir, dist = bearing(pos, storyAt)
		storyLabel.Text = string.format("📜 목표\n%s쪽 · %d칸", dir, math.floor(dist))
		storyLabel.Visible = dist > 18
	end
end

-- 찾은 사부만 지도에 나오고 하늘로 빛기둥이 솟는다
function UIB.refreshFound(s: any)
	for id, mk in pairs(masterMarks) do
		local found = (s.found and s.found[id]) or table.find(s.styles, id) ~= nil
		mk.stroke.Enabled = found
		-- 3.85판: 찾기 전엔 지도에 아무것도 없다 (예전엔 ❓ 가 사부 자리를 알려 주었다)
		mk.icon.Text = found and mk.glyph or ""
		mk.icon.TextColor3 = found and mk.color or Color3.fromRGB(220, 210, 190)
		local m = Config.MASTERS[id]
		if found and m and not beacons[id] then
			local b = Instance.new("Part")
			b.Name = "KwonBeacon"
			b.Anchored = true
			b.CanCollide = false
			b.CanQuery = false
			b.CanTouch = false
			b.CastShadow = false
			b.Shape = Enum.PartType.Cylinder
			b.Material = Enum.Material.Neon
			b.Color = mk.color
			b.Transparency = 0.55
			b.Size = Vector3.new(400, 5, 5)
			b.CFrame = CFrame.new(m.at + Vector3.new(0, 210, 0)) * CFrame.Angles(0, 0, math.rad(90))
			b.Parent = workspace
			beacons[id] = b
		end
	end
end

function UI.setStoryHidden(on: boolean)
	storyHidden = on
	if lastStoryState then
		refreshStory(lastStoryState)
	end
end

function UI.refreshWorld(s: any)
	UIB.refreshFound(s)
	refreshRec()
	refreshStory(s)
end

-- 대화 창: 글자가 한 자씩 흘러나온다
local dialogFrame: Frame
local dialogWho: TextLabel
local dialogTitle: TextLabel
local dialogText: TextLabel
local dialogAct: TextButton
local dialogTrial: string? = nil
local dialogAccept = false
local dialogMq: string? = nil
local dialogSeq = 0
function UI.dialog(data: any)
	if not dialogFrame then
		return
	end
	dialogSeq += 1
	local seq = dialogSeq
	dialogWho.Text = data.who or ""
	dialogTitle.Text = data.title or ""
	dialogText.Text = data.text or ""
	dialogTrial = data.trial
	dialogAccept = data.accept == true
	dialogLine = data.line
	dialogMq = type(data.mq) == "string" and data.mq or nil
	dialogAct.Visible = dialogTrial ~= nil or dialogAccept or dialogMq ~= nil
	dialogAct.Text = dialogMq and "📜 부탁 받기" or (dialogAccept and "📜 받기" or "⚔ 시험 받기")
	dialogAct.BackgroundColor3 = (dialogAccept or dialogMq) and Color3.fromRGB(190, 130, 50) or C.red
	dialogFrame.Visible = true
	local n = utf8.len(dialogText.Text) or 0
	pcall(function()
		dialogText.MaxVisibleGraphemes = 0
	end)
	task.spawn(function()
		for i = 1, n, 2 do
			if seq ~= dialogSeq then
				return
			end
			pcall(function()
				dialogText.MaxVisibleGraphemes = i
			end)
			task.wait(0.02)
		end
		pcall(function()
			dialogText.MaxVisibleGraphemes = -1
		end)
	end)
	task.delay(40, function()
		if seq == dialogSeq then
			dialogFrame.Visible = false
		end
	end)
end

function UI.dialogOpen(): boolean
	return dialogFrame ~= nil and dialogFrame.Visible
end

function UIB.buildStory(topLeft: Frame)
	storyBox = new("Frame", { Name = "Story", Position = UDim2.new(0, 0, 0, 424), Size = UDim2.new(0, 400, 0, 88), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, Parent = topLeft }, { corner(10), stroke(Color3.fromRGB(255, 190, 90), 1.5) })
	storyTitle = text({ Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -130, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 19, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 200, 110), Parent = storyBox })
	-- 3.99.2판: 목표가 두 줄이 되면 잘렸다 (영어는 특히). 칸 안에 맞춰 글자를 줄인다 (16 → 11까지)
	-- 3.99.13판: 두 줄이 들어가게 (36칸이면 두 줄째에서 글자가 11까지 작아졌다)
	-- 3.99.14판: 크기를 맞추는 TextScaled 를 끄고 16으로 고정 (칸에 맞추느라 글자가 아주 작아졌다)
	storyGoal = text({ Position = UDim2.new(0, 10, 0, 34), Size = UDim2.new(1, -20, 0, 48), TextSize = 16, TextColor3 = C.text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = storyBox })
	-- 아직 받지 않은 이야기: 눌러서 받는다
	storyAcceptBtn = button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0, 50), Size = UDim2.new(0, 90, 0, 30), Text = "📜 받기", TextSize = 16, BackgroundColor3 = Color3.fromRGB(190, 130, 50), Visible = false, Parent = storyBox }, function()
		Request:FireServer("storyAccept")
	end)
	-- 이야기 칸 숨기기 / 다시 보기
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.new(0, 26, 0, 26), Text = "X", TextSize = 15, BackgroundColor3 = C.panel2, Parent = storyBox }, function()
		UI.setStoryHidden(true)
	end)
	-- 3.102.46판 길잡이 선 (발밑 화살 · 빛기둥 · 가장자리 화살표) 끄기 / 켜기
	UIB.navBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -38, 0, 6), Size = UDim2.new(0, 78, 0, 26), Text = "🧭 켜짐", TextSize = 13, BackgroundColor3 = Color3.fromRGB(150, 105, 40), Parent = storyBox }, function()
		Request:FireServer("navToggle")
	end)
	storyChip = button({ Position = UDim2.new(0, 0, 0, 386), Size = UDim2.new(0, 120, 0, 34), Text = "📜 이야기 보기", TextSize = 15, BackgroundColor3 = C.bg, Visible = false, Parent = topLeft }, function()
		UI.setStoryHidden(false)
	end)
	-- 3.99.3판: 퀘스트 목록 (이야기 칸 아래)
	trackerBox = new("Frame", { Name = "QuestTracker", Position = UDim2.new(0, 0, 0, 518), Size = UDim2.new(0, 400, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = topLeft })
	do
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 4)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = trackerBox
	end
	trackerChip = button({ Position = UDim2.new(0, 126, 0, 386), Size = UDim2.new(0, 150, 0, 34), Text = "📋 숨긴 퀘스트", TextSize = 14, BackgroundColor3 = C.bg, Visible = false, Parent = topLeft }, function()
		table.clear(trackerHidden)
		if lastStoryState then
			refreshTracker(lastStoryState)
		end
	end)
	-- 대화 창
	dialogFrame = new("Frame", { Name = "Dialog", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.new(0, 820, 0, 200), BackgroundColor3 = C.bg, BackgroundTransparency = 0.08, Visible = false, ZIndex = 20, Parent = gui }, { corner(14), stroke(C.line, 2.5) })
	scaled(dialogFrame)
	dialogWho = text({ Position = UDim2.new(0, 20, 0, 10), Size = UDim2.new(0.5, 0, 0, 28), TextSize = 22, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, ZIndex = 21, Parent = dialogFrame })
	dialogTitle = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 12), Size = UDim2.new(0.5, -20, 0, 24), TextSize = 17, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 21, Parent = dialogFrame })
	dialogText = text({ Position = UDim2.new(0, 20, 0, 46), Size = UDim2.new(1, -40, 0, 92), TextSize = 19, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 21, Parent = dialogFrame })
	button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12), Size = UDim2.new(0, 140, 0, 42), Text = "알겠다", TextSize = 18, BackgroundColor3 = C.panel2, ZIndex = 21, Parent = dialogFrame }, function()
		dialogSeq += 1
		dialogFrame.Visible = false
	end)
	dialogAct = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -168, 1, -12), Size = UDim2.new(0, 180, 0, 42), Text = "⚔ 시험 받기", TextSize = 18, BackgroundColor3 = C.red, ZIndex = 21, Visible = false, Parent = dialogFrame }, function()
		if dialogMq then
			Request:FireServer("mqAccept", dialogMq)
		elseif dialogAccept then
			Request:FireServer("storyAccept", dialogLine)
		elseif dialogTrial then
			Request:FireServer("learn", dialogTrial)
		end
		dialogSeq += 1
		dialogFrame.Visible = false
	end)
end

-- 땅마다 공기가 다르다 (안개 색과 짙기). 들어서면 이름과 적 수준을 알린다
local AMBIENT = {
	default = { d = 0.24, h = 1.1, c = Color3.fromRGB(240, 215, 190) },
	snow = { d = 0.4, h = 2, c = Color3.fromRGB(225, 235, 255) },
	swamp = { d = 0.5, h = 2.6, c = Color3.fromRGB(140, 170, 110) },
	badlands = { d = 0.32, h = 1.9, c = Color3.fromRGB(255, 185, 130) },
	coast = { d = 0.3, h = 1.6, c = Color3.fromRGB(200, 225, 245) },
	cult = { d = 0.45, h = 2.3, c = Color3.fromRGB(160, 45, 55) },
	rift = { d = 0.5, h = 2.4, c = Color3.fromRGB(110, 70, 190) },
	volcano = { d = 0.48, h = 2.6, c = Color3.fromRGB(200, 90, 50) },
	desert = { d = 0.34, h = 2.2, c = Color3.fromRGB(240, 200, 140) },
	sky = { d = 0.3, h = 1.2, c = Color3.fromRGB(235, 242, 255) },
	maple = { d = 0.28, h = 1.5, c = Color3.fromRGB(255, 200, 150) },
	stone = { d = 0.45, h = 2.2, c = Color3.fromRGB(225, 228, 230) },
	mushroom = { d = 0.45, h = 2.4, c = Color3.fromRGB(170, 130, 210) },
	tea = { d = 0.42, h = 1.8, c = Color3.fromRGB(225, 240, 225) },
}
local regionNow = ""
local function regionAt(pos: Vector3): any
	local best = nil
	for _, r in ipairs(Config.Regions) do
		if not r.noGround and math.abs(pos.X - r.center.X) <= r.size.X / 2 and math.abs(pos.Z - r.center.Z) <= r.size.Z / 2 then
			-- 작은 땅 (사부 자리 등) 을 먼저
			if not best or r.size.X * r.size.Z < best.size.X * best.size.Z then
				best = r
			end
		end
	end
	return best
end
UI.regionAt = regionAt
-- 천상계: 섬 이름, 맑고 밝은 하늘빛, 발아래 구름 바다 (이 화면에서만 만든다. 땅에서는 보이지 않는다)
local skySea: Folder? = nil
local SKY_AMBIENT = { d = 0.16, h = 0.35, c = Color3.fromRGB(225, 238, 255) }
function UIB.skyTick(pos: Vector3)
	local isl = Config.skyIslandAt(pos)
	local id = isl and ("sky_" .. isl.id) or "sky"
	if id ~= regionNow then
		regionNow = id
		if isl then
			local rec = regionPower("sky_" .. isl.id)
			UI.toast(string.format("📍 천상계 · %s%s%s", isl.name, isl.safe and "  · 안전한 곳" or string.format("  · 적 수준 %d", Config.enemyLevel(Vector3.new(pos.X, Config.SKY.y, pos.Z))), (rec and not isl.safe) and ("  · " .. powerAdvice(rec)) or ""))
		end
	end
	local atmo = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density += (SKY_AMBIENT.d - atmo.Density) * 0.08
		atmo.Haze += (SKY_AMBIENT.h - atmo.Haze) * 0.08
		atmo.Color = atmo.Color:Lerp(SKY_AMBIENT.c, 0.08)
	end
	if not skySea then
		local f = Instance.new("Folder")
		f.Name = "KwonSkySea"
		for x = -1, 1 do
			for z = -1, 1 do
				local p = Instance.new("Part")
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Size = Vector3.new(2000, 4, 2000)
				p.Position = Vector3.new(x * 2000, Config.SKY.y - 75, z * 2000)
				p.Color = Color3.fromRGB(250, 250, 255)
				p.Material = Enum.Material.SmoothPlastic
				p.Transparency = 0.12
				p.Parent = f
			end
		end
		f.Parent = workspace
		skySea = f
	end
end
-- 3.22판 지옥: 어둡고 붉은 빛깔, 짙은 연기 (이 화면에서만 입힌다. 서버의 낮밤과 겹치지 않게 색보정과 노출로)
local hellCC: ColorCorrectionEffect? = nil
local hellExposure: number? = nil
function UIB.hellTick(pos: Vector3)
	local z = Config.hellZoneAt(pos)
	local id = z and ("sky_" .. z.id) or "hell"
	if id ~= regionNow then
		regionNow = id
		if z then
			local rec = regionPower("sky_" .. z.id)
			UI.toast(string.format("📍 지옥 · %s%s%s", z.name, z.safe and "  · 안전한 곳" or string.format("  · 적 수준 %d", Config.enemyLevel(pos)), (rec and not z.safe) and ("  · " .. powerAdvice(rec)) or ""))
		end
	end
	local L = game:GetService("Lighting")
	if not hellCC then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "KwonHellTint"
		cc.TintColor = Color3.fromRGB(255, 160, 140)
		cc.Saturation = -0.1
		cc.Contrast = 0.08
		cc.Brightness = 0.02
		cc.Parent = L
		hellCC = cc
		hellExposure = L.ExposureCompensation
	end
	L.ExposureCompensation += (-0.35 - L.ExposureCompensation) * 0.1
	-- 내 몸 둘레의 은은한 빛 (어둠 속에서 모델과 적이 형체를 잃지 않게)
	local rootP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if rootP and rootP:IsA("BasePart") and not rootP:FindFirstChild("KwonHellLight") then
		local l = Instance.new("PointLight")
		l.Name = "KwonHellLight"
		l.Color = Color3.fromRGB(255, 225, 205)
		l.Range = 48
		l.Brightness = 1.1
		l.Parent = rootP
	end
	local atmo = L:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density += (0.46 - atmo.Density) * 0.08
		atmo.Haze += (2.6 - atmo.Haze) * 0.08
		atmo.Color = atmo.Color:Lerp(Color3.fromRGB(150, 48, 40), 0.08)
	end
end
function UIB.hellLeave()
	local rp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hl = rp and rp:FindFirstChild("KwonHellLight")
	if hl then
		hl:Destroy()
	end
	if hellCC then
		hellCC:Destroy()
		hellCC = nil
		local L = game:GetService("Lighting")
		L.ExposureCompensation = hellExposure or 0
		hellExposure = nil
	end
end
function UIB.ambientTick(pos: Vector3)
	if Config.inHell(pos) then
		UIB.hellTick(pos)
		return
	end
	UIB.hellLeave()
	if pos.Y > Config.SKY.y - 300 then
		UIB.skyTick(pos)
		return
	end
	if skySea then
		skySea:Destroy()
		skySea = nil
	end
	-- 하늘의 천층탑 시련장에서는 땅의 이름을 알리지 않는다
	if pos.Y > 1000 then
		return
	end
	local r = regionAt(pos)
	local id = r and r.id or "wild"
	if id ~= regionNow then
		regionNow = id
		if r then
			local lv = Config.enemyLevel(pos)
			local rec = regionPower(r.id)
			UI.toast(string.format("📍 %s%s%s", r.name, r.safe and "  · 안전한 곳" or string.format("  · 적 수준 %d", lv), (rec and not r.safe) and ("  · " .. powerAdvice(rec)) or ""))
		end
	end
	local a = AMBIENT[r and r.ambient or "default"] or AMBIENT.default
	local atmo = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density += (a.d - atmo.Density) * 0.08
		atmo.Haze += (a.h - atmo.Haze) * 0.08
		atmo.Color = atmo.Color:Lerp(a.c, 0.08)
	end
end

local mapAcc = 0
function UIB.updateMap(dt: number)
	local pos = myPos()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if pos and Config.inHell(pos) ~= inHellNow then
		inHellNow = Config.inHell(pos)
		if skyCanvas then
			UIB.setMapLayer(inHellNow)
			if mapSky then
				placeMap()
			end
		end
	end
	if pos and isSkyPos(pos) ~= inSkyNow then
		-- 천상계에 오르내리면 지도도 따라 바뀐다
		inSkyNow = isSkyPos(pos)
		setMapWorld(inSkyNow)
	end
	mapMe.Visible = inSkyNow == mapSky
	if pos and root and root:IsA("BasePart") then
		mapMe.Position = mapUV(pos)
		if not mapBig then
			applyView(pos)
		end
		local look = root.CFrame.LookVector
		mapMe.Rotation = math.deg(math.atan2(look.X, -look.Z))
	end
	-- 길잡이 글자와 도착
	if guideStyle and guideLabel and pos then
		local m = Config.MASTERS[guideStyle]
		local dir, dist = bearing(pos, m.at)
		guideLabel.Text = string.format("📍 %s\n%s쪽 · %d칸", m.name, dir, math.floor(dist))
		if dist < Config.MASTER_RANGE - 4 then
			UI.toast("🥋 " .. m.name .. " 곁에 왔어요. T를 눌러 권법을 배우세요")
			UI.setGuide(nil)
		end
	end
	if pos then
		UIB.storyTick(pos)
	end
	if UIB.Nav then
		UIB.Nav.tick(pos, dt)
	end
	mapAcc += dt
	if mapAcc < 0.25 then
		return
	end
	mapAcc = 0
	if pos then
		UIB.ambientTick(pos)
	end
	declutter()
	local n = 0
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies and pos then
		local range = mapBig and 900 or 700
		for _, e in ipairs(enemies:GetChildren()) do
			local r = e:FindFirstChild("HumanoidRootPart")
			if n < #mapDots and r and r:IsA("BasePart") and e:GetAttribute("Dead") ~= true and (r.Position - pos).Magnitude < range and isSkyPos(r.Position) == mapSky then
				n += 1
				local d = mapDots[n]
				d.Position = mapUV(r.Position)
				-- 3.82판: 내 전투력에 견준 빛깔 (알맞음 초록 · 버거움 주황 · 위험 빨강 · 약함 회색). 알맞은 적은 크게
				local ep = tonumber(e:GetAttribute("Power")) or 0
				local mine = state and state.power or 0
				local ratio = (ep > 0 and mine > 0) and mine / ep or 1
				local boss = e:GetAttribute("Boss") == true
				local fit = ratio >= 1 and ratio < 2.5
				d.BackgroundColor3 = ratio < 0.6 and Color3.fromRGB(255, 50, 45) or (ratio < 1 and Color3.fromRGB(255, 165, 50) or (fit and Color3.fromRGB(110, 255, 120) or Color3.fromRGB(150, 150, 150)))
				local px = boss and 10 or (fit and 8 or (ratio >= 2.5 and 4 or 6))
				d.Size = UDim2.new(0, px, 0, px)
				d.Visible = true
			end
		end
	end
	for i = n + 1, #mapDots do
		mapDots[i].Visible = false
	end
	-- 권법 창이 열려 있으면 사부까지 거리도 새로
	if window.Visible and current == "styles" and refreshers.styles then
		refreshers.styles(false)
	end
end

------------------------------------------------------------------------
-- 바람 줄 (빠르게 달리거나 대시할 때 화면 가장자리로 흐르는 선)
------------------------------------------------------------------------
local speedLines: { { f: Frame, a: number, d: number } } = {}
local speedAmt = 0
function UI.setSpeed(amount: number)
	speedAmt += (amount - speedAmt) * 0.25
	if #speedLines == 0 or not gui then
		return
	end
	local t = os.clock()
	for i, l in ipairs(speedLines) do
		local k = ((t * 2.2 + l.d) % 1)
		local r = 0.42 + k * 0.25
		l.f.Position = UDim2.fromScale(0.5 + math.cos(l.a) * r, 0.5 + math.sin(l.a) * r * 1.1)
		l.f.Rotation = math.deg(l.a)
		l.f.BackgroundTransparency = 1 - speedAmt * 0.55 * (1 - k)
		l.f.Visible = speedAmt > 0.02
		local _ = i
	end
end
function UIB.buildSpeedLines()
	for i = 1, 22 do
		local a = (i / 22) * math.pi * 2 + math.random() * 0.2
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 160, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = gui })
		table.insert(speedLines, { f = f, a = a, d = math.random() })
	end
end

------------------------------------------------------------------------
-- 휴대폰 버튼
------------------------------------------------------------------------
-- 3.2.9판: 터치 단추를 큰 공격 단추 둘레의 두 고리로 정리했다 (안쪽: 강타·대시·막기, 바깥: E·R·G·X).
-- 약·탈것은 고리 위 오른쪽 끝에 작게, 수련 단추는 수련할 때만 공격 단추 자리에 크게
function UI.mobile(actions: { [string]: any })
	if not UserInputService.TouchEnabled then
		return
	end
	-- 3.11.3판: 로블록스 기본 점프 단추가 이 묶음과 같은 자리 (오른쪽 아래)에 있어 겹쳤다.
	-- 기본 점프 단추는 숨기고 점프를 이 묶음 안에 넣는다. 공격 단추를 가운데로 두 겹 부채꼴로 고르게 벌려 놓는다
	local pad = new("Frame", { Name = "TouchPad", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -12), Size = UDim2.new(0, 260, 0, 260), BackgroundTransparency = 1, Parent = gui })
	scaled(pad, "pad")
	local function round(key: string?, label: string, cx: number, cy: number, size: number, color: Color3, down: () -> (), up: (() -> ())?, textSize: number?): TextButton
		local st = stroke(Color3.new(1, 1, 1), 2)
		st.Transparency = 0.25
		local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, cx, 0, cy), Size = UDim2.new(0, size, 0, size), BackgroundColor3 = color, BackgroundTransparency = 0.15, AutoButtonColor = true, Text = label, TextSize = textSize or math.floor(size * 0.36), Font = Enum.Font.GothamBlack, TextColor3 = C.text, TextStrokeTransparency = 0.5, Parent = pad }, { corner(999), st })
		b.MouseButton1Down:Connect(down)
		if up then
			b.MouseButton1Up:Connect(up)
			b.MouseLeave:Connect(up)
		end
		if key then
			V.padBtns[key] = { b = b, st = st, label = label, color = color }
		end
		return b
	end
	local dark = Color3.fromRGB(42, 32, 28)
	local CX, CY = 190, 190
	local function at(r: number, deg: number): (number, number)
		local a = math.rad(deg)
		return CX + r * math.cos(a), CY + r * math.sin(a)
	end
	round(nil, "👊", CX, CY, 100, Color3.fromRGB(190, 55, 45), actions.attack, nil, 40)
	-- 안쪽 부채꼴: 점프 (바로 왼쪽, 엄지가 가장 쉽게 닿는 곳) · 강타 · 대시 · 막기
	local jx, jy = at(114, 180)
	round(nil, "⤒", jx, jy, 64, Color3.fromRGB(60, 110, 170), actions.jump, nil, 30)
	local hx, hy = at(114, 210)
	round(nil, "💥", hx, hy, 58, dark, actions.heavyDown, actions.heavyUp)
	local dx, dy = at(114, 240)
	round(nil, "💨", dx, dy, 58, dark, actions.dash)
	local gx, gy = at(114, 270)
	round(nil, "🛡", gx, gy, 58, dark, actions.guardDown, actions.guardUp)
	-- 바깥 부채꼴: 기술
	local ex, ey = at(182, 190)
	round("E", "E", ex, ey, 56, Color3.fromRGB(70, 52, 40), actions.E)
	local rx, ry = at(182, 215)
	round("R", "R", rx, ry, 56, Color3.fromRGB(70, 52, 40), actions.R)
	local g2x, g2y = at(182, 240)
	round("G", "G", g2x, g2y, 56, Color3.fromRGB(170, 125, 45), actions.G)
	if actions.X then
		local xx, xy = at(182, 265)
		local x = round("X", "X", xx, xy, 54, Color3.fromRGB(190, 80, 140), actions.X)
		x.Visible = false
	end
	-- 작은 단추 (오른쪽 끝, 위)
	if not Config.BATTLE_MODE then
		-- 배틀그라운드에서는 금창약·탈것을 쓰지 않는다
		round(nil, "🧪", 236, -10, 44, Color3.fromRGB(46, 120, 80), actions.potion)
		round(nil, "🐎", 236, -60, 44, dark, actions.mount)
	end
	-- 로블록스 기본 점프 단추 숨기기: 우리 묶음 (점프 단추 포함)이 보일 때만 끈다.
	-- 3.14.1판: 묶음이 숨겨진 때도 기본 점프 단추를 꺼 둬서 점프를 아예 못 했다
	local jumpBtn: GuiObject? = nil
	local function syncJump()
		local jb = jumpBtn
		if jb and pad.Visible and jb.Visible then
			jb.Visible = false
		end
	end
	task.spawn(function()
		local tg = player:WaitForChild("PlayerGui"):WaitForChild("TouchGui", 30)
		local frame = tg and tg:WaitForChild("TouchControlFrame", 10)
		local jb = frame and frame:WaitForChild("JumpButton", 10)
		if jb and jb:IsA("GuiObject") then
			jumpBtn = jb
			syncJump()
			jb:GetPropertyChangedSignal("Visible"):Connect(syncJump)
		end
	end)
	-- 터치 화면이 달린 컴퓨터: 마우스·자판을 쓰면 단추 묶음을 감추고 화면을 만지면 다시 보인다
	local function touchMode(): boolean
		local lt = UserInputService:GetLastInputType()
		if lt == Enum.UserInputType.Touch then
			return true
		end
		if lt == Enum.UserInputType.Keyboard or lt == Enum.UserInputType.MouseButton1 or lt == Enum.UserInputType.MouseButton2 or lt == Enum.UserInputType.MouseMovement or lt == Enum.UserInputType.MouseWheel then
			return false
		end
		return not UserInputService.KeyboardEnabled
	end
	pad.Visible = touchMode()
	UserInputService.LastInputTypeChanged:Connect(function()
		pad.Visible = touchMode()
		local jb = jumpBtn
		if jb and not pad.Visible then
			-- 묶음을 감출 때는 기본 점프 단추를 돌려준다 (로블록스가 알아서 보이고 감춘다)
			jb.Visible = true
		end
		syncJump()
	end)
	-- 수련: 할 때만 공격 단추 자리에
	V.trainPad = round(nil, "지금!", CX, CY, 108, C.chi, actions.train, nil, 28)
	;(V.trainPad :: TextButton).ZIndex = 3
	;(V.trainPad :: TextButton).BackgroundTransparency = 0
	;(V.trainPad :: TextButton).Visible = false
end

------------------------------------------------------------------------
-- 3.3판 배틀그라운드: 위 가운데 (맵 이름·남은 시간), 오른쪽 위 순위 (이번 판 쓰러뜨린 수)
------------------------------------------------------------------------
-- (화면 파일의 바깥 지역 변수가 200개 한도에 닿아, 배틀 화면 것은 한 표에 모은다)
local BH: any = { rows = {}, votes = {}, myVote = 0 }
-- 3.60판 배틀그라운드 화면 (다시): 대기실 창은 없앴다 (마당의 실물 화면으로). 싸움 화면은 납작하고 깔끔하게
--   위 가운데: 맵 이름 · 남은 시간 알약, 오른쪽 위: 이번 판 순위 카드 (내 줄은 빛나는 띠), 내 처치 / 쓰러짐은 순위 카드 아래 한 줄
local BG_INK = Color3.fromRGB(14, 15, 20)
local BG_LINE = Color3.fromRGB(58, 62, 74)
local BG_TEXT = Color3.fromRGB(236, 239, 245)
local BG_DIM = Color3.fromRGB(150, 156, 170)
local BG_ACCENT = Color3.fromRGB(255, 92, 70)
local BG_GOLD = Color3.fromRGB(255, 208, 110)
function UIB.buildBattleHud()
	local function flat(props: { [string]: any }, kids: { Instance }?): Frame
		props.BackgroundColor3 = props.BackgroundColor3 or BG_INK
		props.BackgroundTransparency = props.BackgroundTransparency or 0.18
		props.BorderSizePixel = 0
		return new("Frame", props, kids)
	end
	-- 위 가운데 알약: [ 맵 이름 | 3:42 ]
	local top = flat({ Name = "BattleTop", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0, 330, 0, 46), Parent = gui }, { corner(23), new("UIStroke", { Color = BG_LINE, Thickness = 1 }) })
	scaled(top)
	BH.map = text({ Position = UDim2.new(0, 22, 0, 0), Size = UDim2.new(1, -130, 1, 0), TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = BG_TEXT, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Text = "", Parent = top })
	local chip = flat({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0, 96, 0, 34), BackgroundColor3 = Color3.fromRGB(34, 36, 46), BackgroundTransparency = 0, Parent = top }, { corner(17) })
	BH.time = text({ Size = UDim2.fromScale(1, 1), TextSize = 20, Font = Enum.Font.GothamBlack, TextColor3 = BG_GOLD, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Parent = chip })
	BH.timeChip = chip
	BH.top = top
	-- 오른쪽 위 순위 카드
	local card = flat({ Name = "BattleBoard", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 66), Size = UDim2.new(0, 250, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = gui }, {
		corner(12), new("UIStroke", { Color = BG_LINE, Thickness = 1 }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }),
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	scaled(card)
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 0, Parent = card })
	text({ Size = UDim2.new(0.6, 0, 1, 0), TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = BG_DIM, Text = "이번 판", Parent = head })
	text({ Position = UDim2.new(0.6, 0, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = BG_DIM, TextXAlignment = Enum.TextXAlignment.Right, Text = "K / D", Parent = head })
	for i = 1, 6 do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 1, LayoutOrder = i, Visible = false, Parent = card }, { corner(6) })
		local bar = new("Frame", { Size = UDim2.new(0, 3, 1, -8), Position = UDim2.new(0, 0, 0, 4), BackgroundColor3 = BG_ACCENT, BorderSizePixel = 0, Visible = false, Parent = row }, { corner(2) })
		local rank = text({ Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(0, 22, 1, 0), TextSize = 14, Font = Enum.Font.GothamBlack, TextColor3 = BG_DIM, Text = "", Parent = row })
		local nm = text({ Position = UDim2.new(0, 32, 0, 0), Size = UDim2.new(1, -96, 1, 0), TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = BG_TEXT, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, Text = "", Parent = row })
		local kd = text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 60, 1, 0), TextSize = 15, Font = Enum.Font.GothamBold, TextColor3 = BG_TEXT, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = row })
		table.insert(BH.rows, { row = row, bar = bar, rank = rank, nm = nm, kd = kd })
	end
	-- 내 기록 한 줄 (카드 아래)
	local me = flat({ Name = "BattleMe", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(34, 36, 46), BackgroundTransparency = 0, LayoutOrder = 10, Parent = card }, { corner(8) })
	BH.me = text({ Size = UDim2.fromScale(1, 1), TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = BG_GOLD, TextXAlignment = Enum.TextXAlignment.Center, Text = "", Parent = me })
	BH.board = card
end

-- 3.60판: 오른쪽 처치 소식 (작은 알약이 쌓였다가 4초 뒤 사라진다. 큰 알림 창은 쓰지 않는다)
function UI.battleFeed(msg: string, accent: Color3?, mine: boolean?)
	if not BH.feed then
		BH.feed = new("Frame", { Name = "BattleFeed", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 330), Size = UDim2.new(0, 300, 0, 200), BackgroundTransparency = 1, Parent = gui }, {
			new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }),
		})
		scaled(BH.feed)
		BH.feedN = 0
	end
	BH.feedN += 1
	local pill = new("Frame", { Size = UDim2.new(0, 0, 0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = mine and Color3.fromRGB(46, 40, 30) or BG_INK, BackgroundTransparency = 0.15, BorderSizePixel = 0, LayoutOrder = BH.feedN, Parent = BH.feed }, {
		corner(14), new("UIStroke", { Color = accent or BG_LINE, Thickness = 1 }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
	})
	local t = text({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = mine and BG_GOLD or BG_TEXT, TextWrapped = false, Text = msg, Parent = pill })
	local kids = BH.feed:GetChildren()
	local count = 0
	for _, k in ipairs(kids) do
		if k:IsA("Frame") then
			count += 1
		end
	end
	if count > 5 then
		local oldest, on = nil, math.huge
		for _, k in ipairs(kids) do
			if k:IsA("Frame") and k.LayoutOrder < on then
				oldest, on = k, k.LayoutOrder
			end
		end
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(4, function()
		if pill.Parent then
			TweenService:Create(pill, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.delay(0.45, function()
				pill:Destroy()
			end)
		end
	end)
end

function UI.battleState(data: any, myId: number)
	local bm, bt = BH.map, BH.time
	if not BH.top or not bm or not bt then
		return
	end
	local ch = player.Character
	local here = ch and ch:GetAttribute("InArena") == true
	bm.Text = (here and "" or "대기실 · 다음 ") .. tostring(data.map or "")
	local left = math.max(0, math.floor(data.left or 0))
	bt.Text = string.format("%d:%02d", left // 60, left % 60)
	local warn = left <= Config.BATTLE.warnAt
	bt.TextColor3 = warn and Color3.new(1, 1, 1) or BG_GOLD
	if BH.timeChip then
		BH.timeChip.BackgroundColor3 = warn and BG_ACCENT or Color3.fromRGB(34, 36, 46)
	end
	local list = data.list or {}
	local mine = nil
	local mineRank = 0
	for i, e in ipairs(list) do
		if e.id == myId then
			mine = e
			mineRank = i
		end
	end
	for i, r in ipairs(BH.rows) do
		local e = list[i]
		if i == 6 and mine and mineRank > 5 then
			e = mine
		elseif i == 6 then
			e = nil
		end
		r.row.Visible = e ~= nil
		if e then
			local isMe = e.id == myId
			r.rank.Text = tostring((i == 6) and mineRank or i)
			r.rank.TextColor3 = (i == 1 and BG_GOLD) or BG_DIM
			r.nm.Text = e.name
			r.kd.Text = string.format("%d / %d", e.k, e.d)
			r.bar.Visible = isMe
			r.row.BackgroundTransparency = isMe and 0.92 or 1
			r.nm.TextColor3 = isMe and BG_GOLD or BG_TEXT
		end
	end
	if BH.me then
		if mine then
			local streak = (mine.streak or 0) >= 2 and string.format("  ·  %d연속", mine.streak) or ""
			BH.me.Text = string.format("나  %d / %d%s  ·  누적 %d", mine.k, mine.d, streak, mine.total or 0)
		else
			BH.me.Text = here and "" or "전시장 발판을 밟으면 입장"
		end
	end
end

------------------------------------------------------------------------
-- 만들기
------------------------------------------------------------------------
function UI.init(req: RemoteEvent)
	Request = req
	gui = new("ScreenGui", { Name = "KwonUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = player:WaitForChild("PlayerGui") })
	-- 화면이 클수록 크게 (1080p에서 1.5배). 창은 화면을 넘지 않게. 화면 크기가 바뀌면 다시 잰다
	measure()
	local camConn: RBXScriptConnection? = nil
	local function watchCam()
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		local cam = workspace.CurrentCamera
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(measure)
		end
		measure()
	end
	watchCam()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCam)
	-- 혹시 신호를 놓쳐도 처음 몇 초는 몇 번 더 잰다
	task.spawn(function()
		for _ = 1, 10 do
			task.wait(0.5)
			measure()
		end
	end)
	flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 40, Active = false, Parent = gui })
	for _, top in ipairs({ true, false }) do
		table.insert(bars, new("Frame", { AnchorPoint = Vector2.new(0, top and 0 or 1), Position = UDim2.fromScale(0, top and 0 or 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 30, Parent = gui }))
	end
	toastBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.new(0, 760, 0, 230), BackgroundTransparency = 1, Parent = gui }, { new("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Top, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	scaled(toastBox)
	UIB.buildHud()
	-- 위 왼쪽: 경지·은자·능력치, 메뉴
	local topLeft = new("Frame", { Name = "TopLeft", Position = UDim2.new(0, 16, 0, 60), Size = UDim2.new(0, 820, 0, 500), BackgroundTransparency = 1, Parent = gui }) :: Frame
	scaled(topLeft)
	topInfo = text({ Position = UDim2.new(0, 44, 0, 0), Size = UDim2.new(1, -44, 0, 34), TextSize = 20, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.3, Parent = topLeft })
	-- 3.2.9판: 메뉴는 ☰ 단추로 접고 편다 (PC는 처음부터 펴 있고 터치 기기는 접혀 있다가 하나를 고르면 다시 접힌다)
	local menu = new("Frame", { Name = "Menu", Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(0, 144, 0, 424), BackgroundTransparency = 1, ZIndex = 5, Parent = topLeft }, { new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
	V.menuFrame = menu
	V.menuToggle = button({ Size = UDim2.new(0, 38, 0, 34), Text = "", BackgroundColor3 = C.bg, BackgroundTransparency = 0.15, Parent = topLeft }, function()
		V.menuOpen = not V.menuOpen
		menu.Visible = V.menuOpen
	end)
	new("UIStroke", { Color = C.line, Thickness = 1, Parent = V.menuToggle })
	-- 세 줄 (글꼴에 없는 기기도 있어 직접 그린다)
	for i = 0, 2 do
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, (i - 1) * 7), Size = UDim2.new(0, 18, 0, 3), BackgroundColor3 = C.gold, BorderSizePixel = 0, Parent = V.menuToggle }, { corner(2) })
	end
	-- 3.3판: 들판 PvP 단추 대신 배틀그라운드. 배틀그라운드 안에서는 권법·능력치·도움말과 돌아가기만
	local menuItems = Config.BATTLE_MODE and { { "styles", "🥋 권법" }, { "stats", "📊 능력치" }, { "help", "📜 도움말" }, { "back", "🏠 메인 월드로" }, { "test", "🧪 테스트" } }
		or { { "styles", "🥋 권법" }, { "map", UIB.isTouch() and "🗺 지도" or "🗺 지도 (M)" }, { "stats", "📊 능력치" }, { "ach", "🏆 업적" }, { "dex", "📖 도감" }, { "shop", "🧪 만물상" }, { "help", "📜 도움말" }, { "pvp", "⚔ PvP 켜짐" }, { "battle", "⚔ 배틀그라운드" }, { "gfx", "🌿 그래픽: 보통" }, { "test", "🧪 테스트" } }
	for _, item in ipairs(menuItems) do
		local b = button({ Size = UDim2.new(1, 0, 0, 32), Text = item[2], TextSize = 16, BackgroundTransparency = 0.08, ZIndex = 5, Parent = menu }, function()
			if V.device ~= "pc" then
				V.menuOpen = false
				menu.Visible = false
			end
			if item[1] == "pvp" then
				Request:FireServer("pvpToggle")
			elseif item[1] == "testroom" then
				Request:FireServer("testRoom")
			elseif item[1] == "battle" then
				Request:FireServer("battleGo")
			elseif item[1] == "back" then
				Request:FireServer("battleBack")
			elseif item[1] == "lobby" then
				Request:FireServer("battleLobby")
			elseif item[1] == "tower" then
				Request:FireServer("towerTp")
			elseif item[1] == "map" then
				UI.toggleMap()
			elseif item[1] == "gfx" then
				UI.toggleLowGfx()
			elseif item[1] == "lang" then
				pcall(function()
					local Lang = require(script.Parent:WaitForChild("Lang"))
					Lang.set(not Lang.en)
				end)
			else
				UI.openPage(item[1])
			end
		end)
		new("UIStroke", { Color = C.line, Thickness = 1, Parent = b })
		if item[1] == "test" then
			b.Name = "TestButton"
			b.Visible = false
		elseif item[1] == "pvp" then
			b.Name = "PvpButton"
			b.BackgroundColor3 = Color3.fromRGB(140, 40, 35)
		elseif item[1] == "battle" or item[1] == "back" then
			b.Name = "BattleButton"
			b.BackgroundColor3 = Color3.fromRGB(140, 40, 35)
		elseif item[1] == "gfx" then
			b.Name = "GfxButton"
			V.gfxButton = b
		elseif item[1] == "lang" then
			-- 3.53판: 언어 단추 (이 단추 글자는 번역하지 않는다)
			b.Name = "LangButton"
			b:SetAttribute("NoTranslate", true)
			pcall(function()
				local Lang = require(script.Parent:WaitForChild("Lang"))
				local function label()
					b.Text = Lang.en and "🌐 한국어" or "🌐 English"
				end
				label()
				Lang.onChange(label)
			end)
		end
	end
	UIB.buildStory(topLeft)
	-- 보스 막대
	-- 보스 막대: 어두운 판, 금빛 테, 이름·단계·전투력, 체력 (흰 띠가 따라온다), 단계 눈금, 균형
	bossFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.new(0, 760, 0, 92), BackgroundColor3 = Color3.fromRGB(14, 8, 8), BackgroundTransparency = 0.25, Visible = false, Parent = gui }, { corner(12), stroke(Color3.fromRGB(190, 60, 40), 2) })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.1, 0.5), Parent = bossFrame })
	scaled(bossFrame)
	bossName = text({ Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 28), TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 205, 120), TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.1, Parent = bossFrame })
	bossSub = text({ Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 18), TextSize = 15, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, Parent = bossFrame })
	local bb = new("Frame", { Position = UDim2.new(0, 16, 0, 52), Size = UDim2.new(1, -32, 0, 20), BackgroundColor3 = Color3.fromRGB(25, 10, 10), Parent = bossFrame }, { corner(6), stroke(Color3.fromRGB(150, 115, 70), 1.5) })
	local bossTrail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 235, 200), BackgroundTransparency = 0.2, Parent = bb }, { corner(6) })
	bossFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(200, 30, 30), ZIndex = 2, Parent = bb }, { corner(6) })
	sheen(bossFill)
	meterTrails[bossFill] = bossTrail
	-- 단계 눈금 (2/3, 1/3)
	for _, x in ipairs({ 0.66, 0.33 }) do
		new("Frame", { Position = UDim2.new(x, -1, 0, -3), Size = UDim2.new(0, 3, 1, 6), BackgroundColor3 = Color3.fromRGB(255, 220, 140), BorderSizePixel = 0, ZIndex = 4, Parent = bb })
	end
	bossHpText = text({ Size = UDim2.fromScale(1, 1), TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, ZIndex = 5, Parent = bb })
	local pb = new("Frame", { Position = UDim2.new(0.25, 0, 0, 77), Size = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = Color3.fromRGB(20, 10, 10), Parent = bossFrame }, { corner(4) })
	bossPosture = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.posture, Parent = pb }, { corner(4) })
	RunService.RenderStepped:Connect(function()
		local m = bossModel
		-- 보스가 쓰러졌거나, 내가 쓰러졌거나, 멀리 떨어지면 막대를 걷는다
		if m and m.Parent then
			local me = Players.LocalPlayer.Character
			local mr = me and me:FindFirstChild("HumanoidRootPart")
			local br = m:FindFirstChild("HumanoidRootPart")
			if m:GetAttribute("Dead") == true or (me and me:GetAttribute("Dead") == true) or (mr and br and mr:IsA("BasePart") and br:IsA("BasePart") and (mr.Position - br.Position).Magnitude > 170) then
				UI.setBoss(nil)
				return
			end
		end
		if m and m.Parent then
			local hp, mx = m:GetAttribute("Hp"), m:GetAttribute("MaxHp")
			local po, pm = m:GetAttribute("Posture"), m:GetAttribute("PostureMax")
			if type(hp) == "number" and type(mx) == "number" then
				trailTo(bossFill, math.clamp(hp / math.max(1, mx), 0, 1))
				bossHpText.Text = string.format("%s / %s", Config.formatNumber(math.max(0, math.floor(hp))), Config.formatNumber(mx))
			end
			if type(po) == "number" and type(pm) == "number" then
				bossPosture.Size = UDim2.fromScale(math.clamp(po / math.max(1, pm), 0, 1), 1)
			end
		elseif m then
			UI.setBoss(nil)
		end
	end)
	-- 창
	window = new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 900, 0, 600), BackgroundColor3 = C.bg, BackgroundTransparency = 0.04, Visible = false, ZIndex = 10, Parent = gui }, { corner(16), stroke(C.line, 2.5) })
	scaled(window, "window")
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 160, 150)), Parent = window })
	windowTitle = text({ Position = UDim2.new(0, 18, 0, 10), Size = UDim2.new(1, -80, 0, 36), TextSize = 28, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, Parent = window })
	new("Frame", { Position = UDim2.new(0, 18, 0, 48), Size = UDim2.new(1, -36, 0, 2), BackgroundColor3 = C.line, BorderSizePixel = 0, Parent = window }, { new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) }) }) })
	button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.new(0, 48, 0, 40), Text = "X", TextSize = 22, BackgroundColor3 = C.red, Parent = window }, function()
		window.Visible = false
	end)
	UIB.buildStyles()
	UIB.buildStats()
	UIB.buildAch()
	UIB.buildDex()
	UIB.buildShop()
	UIB.buildManuals()
	UIB.buildSkyShop()
	UIB.buildForge()
	UIB.buildDisciple()
	UIB.buildManuscripts()
	UIB.buildDonate()
	UIB.buildHelp()
	UIB.buildTest()
	UIB.buildMap()
	UIB.buildSpeedLines()
	RunService.RenderStepped:Connect(function(dt: number)
		local ok, err = pcall(UIB.updateMap, dt)
		if not ok then
			warn("[권왕] 지도 오류:", err)
		end
	end)
	-- 수련 놀이 칸
	trainFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.45, 0), Size = UDim2.new(0, 400, 0, 400), BackgroundColor3 = C.bg, BackgroundTransparency = 0.25, Visible = false, Parent = gui }, { corner(16), stroke(C.line, 2) })
	scaled(trainFrame)
	trainTitle = text({ Position = UDim2.new(0, 0, 0, 8), Size = UDim2.new(1, 0, 0, 30), TextSize = 22, Font = Enum.Font.GothamBlack, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center, Parent = trainFrame })
	trainHint = text({ Position = UDim2.new(0, 12, 0, 40), Size = UDim2.new(1, -24, 0, 40), TextSize = 14, TextColor3 = C.dim, TextXAlignment = Enum.TextXAlignment.Center, Parent = trainFrame })
	trainArea = new("Frame", { Position = UDim2.new(0, 0, 0, 84), Size = UDim2.new(1, 0, 1, -200), BackgroundTransparency = 1, ClipsDescendants = true, Parent = trainFrame })
	-- 하는 법 (세 걸음)
	trainGuide = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -52), Size = UDim2.new(1, -24, 0, 62), TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromRGB(255, 230, 170), TextXAlignment = Enum.TextXAlignment.Center, BackgroundColor3 = C.panel2, BackgroundTransparency = 0.4, Parent = trainFrame })
	button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(0, 160, 0, 36), Text = "그만하기", TextSize = 16, BackgroundColor3 = C.panel2, Parent = trainFrame }, function()
		Request:FireServer("trainStop")
	end)
	-- 쓰러짐
	koFrame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(30, 0, 0), BackgroundTransparency = 0.55, Visible = false, ZIndex = 35, Parent = gui })
	koText = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 60), TextSize = 30, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.2, ZIndex = 36, Parent = koFrame })
	if Config.BATTLE_MODE then
		UIB.buildBattleHud()
	end
	-- 3.2.9판: 기기마다 배치 (화면 크기가 바뀔 때마다 다시)
	local lastDevice = ""
	local function layoutForDevice(vp: Vector2)
		local touch = V.device ~= "pc"
		local phone = V.device == "phone"
		-- 아래 막대: 터치 기기는 기술 칸을 숨기고 (터치 단추가 대신 보인다) 좁게
		if HUD.root then
			HUD.row.Visible = not touch
			HUD.root.Size = touch and UDim2.new(0, 440, 0, 124) or UDim2.new(0, 660, 0, 176)
			if touch then
				-- 터치 단추 (오른쪽 아래)와 겹치지 않게: 막대의 오른쪽 끝이 단추 고리 왼쪽에서 멈춘다
				local padLeft = vp.X - 16 - 250 * V.padScale - 10
				local half = 440 * uiScale / 2
				local cx = math.max(half + 8, math.min(vp.X / 2, padLeft - half))
				HUD.root.Position = UDim2.new(0, cx, 1, -8)
			else
				HUD.root.Position = UDim2.new(0.5, 0, 1, -14)
			end
		end
		-- 메뉴: 기기가 바뀔 때만 접힘을 다시 정한다
		if V.device ~= lastDevice then
			lastDevice = V.device
			V.menuOpen = not touch
			if V.menuFrame then
				V.menuFrame.Visible = V.menuOpen
			end
		end
		-- 이야기 칸: 메뉴가 접히는 터치 기기는 윗줄 바로 아래
		if storyBox then
			-- PC는 메뉴 오른쪽 (아래 막대와 겹치지 않게)
			storyBox.Position = touch and UDim2.new(0, 0, 0, 40) or UDim2.new(0, 154, 0, 40)
			-- 3.99.13판: 목표가 두 줄 들어가게 74 → 88
			storyBox.Size = phone and UDim2.new(0, 340, 0, 88) or UDim2.new(0, 400, 0, 88)
		end
		if storyChip then
			storyChip.Position = touch and UDim2.new(0, 44, 0, 40) or UDim2.new(0, 154, 0, 40)
		end
		-- 3.99.13판: 퀘스트 목록은 이야기 칸 바로 아래 (같은 너비), 숨긴 퀘스트 단추는 이야기 보기 단추 옆
		if trackerBox then
			trackerBox.Position = touch and UDim2.new(0, 0, 0, 134) or UDim2.new(0, 154, 0, 134)
			trackerBox.Size = phone and UDim2.new(0, 340, 0, 0) or UDim2.new(0, 400, 0, 0)
		end
		if trackerChip then
			trackerChip.Position = touch and UDim2.new(0, 170, 0, 40) or UDim2.new(0, 280, 0, 40)
		end
		-- 3.99.53판: 터치 기기는 대화 창을 화면 가운데에 (아래쪽은 터치 단추가 덮어 '받기'가 눌리지 않았다)
		if dialogFrame then
			dialogFrame.AnchorPoint = touch and Vector2.new(0.5, 0.5) or Vector2.new(0.5, 1)
			dialogFrame.Position = touch and UDim2.new(0.5, 0, 0.42, 0) or UDim2.new(0.5, 0, 1, -150)
		end
		-- 배틀그라운드 순위: 휴대폰은 맨 위 오른쪽 (터치 단추 고리 위)
		if BH.board then
			BH.board.Position = phone and UDim2.new(1, -10, 0, 8) or UDim2.new(1, -16, 0, 66)
		end
		-- 보스 막대: 휴대폰은 맨 위에 좁게
		bossFrame.Size = phone and UDim2.new(0, 600, 0, 92) or UDim2.new(0, 760, 0, 92)
		bossFrame.Position = phone and UDim2.new(0.5, 0, 0, 4) or UDim2.new(0.5, 0, 0, 34)
		-- 창: 휴대폰은 화면을 거의 다 쓴다 (글자가 너무 작아지지 않게)
		if phone then
			window.Size = UDim2.new(0, math.min(1000, vp.X / windowScale - 24), 0, vp.Y / windowScale - 14)
		else
			window.Size = UDim2.new(0, 900, 0, 600)
		end
		-- 대화 창은 터치 단추를 덜 가리게 조금 왼쪽·아래로
		dialogFrame.Size = phone and UDim2.new(0, 640, 0, 180) or UDim2.new(0, 820, 0, 200)
		dialogFrame.Position = phone and UDim2.new(0.5, -110, 1, -100) or (touch and UDim2.new(0.5, -80, 1, -150) or UDim2.new(0.5, 0, 1, -150))
		if mapFrame then
			placeMap()
		end
	end
	table.insert(V.hooks, layoutForDevice)
	measure()
end

function UI.gui(): ScreenGui
	return gui
end

return UI
