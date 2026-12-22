-- 탁구 화면: 공 그리기 · 카메라 · 노리기 (누른 곳으로 친다) · 기술/서브 고르기 · 몸 동작 · 능력 · 라켓
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Ball = require(ReplicatedStorage:WaitForChild("Ball"))
local RacketModel = require(ReplicatedStorage:WaitForChild("RacketModel"))
local P = Config.Phys
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = remotes:WaitForChild("Request") :: RemoteEvent
local StateEv = remotes:WaitForChild("State") :: RemoteEvent
local MatchEv = remotes:WaitForChild("Match") :: RemoteEvent
local LaunchEv = remotes:WaitForChild("Launch") :: RemoteEvent
local SwingEv = remotes:WaitForChild("Swing") :: RemoteEvent
local ToastEv = remotes:WaitForChild("Toast") :: RemoteEvent

local player = Players.LocalPlayer
local me: any = { level = 1, xp = 0, xpNeed = 100, points = 0, stats = {}, coins = 0, rackets = { basic = true }, racket = "basic", wins = 0, losses = 0, owns = {}, rubbers = { flat = true }, front = "flat", back = "flat", fc = "red", bc = "black" }

local function now(): number
	return workspace:GetServerTimeNow()
end

-- 탁구대 위치 (서버의 TABLE_DEFS 와 같은 순서)
local TABLE_POS = {
	Vector3.new(-75, 0, -30), Vector3.new(-25, 0, -30), Vector3.new(25, 0, -30), Vector3.new(75, 0, -30),
	Vector3.new(-50, 0, 35), Vector3.new(0, 0, 35), Vector3.new(50, 0, 35),
}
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
	b.Activated:Connect(onClick)
	return b
end

local gui = new("ScreenGui", { Name = "Ping", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- 알림
local toastLbl = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.26, 0), Size = UDim2.new(0, 640, 0, 44), Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = GOLD, TextStrokeTransparency = 0, TextTransparency = 1, Parent = gui })
local toastSeq = 0
local function toast(text: string, big: boolean?)
	toastSeq += 1
	local seq = toastSeq
	toastLbl.Text = text
	toastLbl.TextSize = big and 30 or 22
	toastLbl.TextTransparency = 0
	toastLbl.TextStrokeTransparency = 0
	task.delay(big and 2.8 or 1.8, function()
		if seq == toastSeq then
			TweenService:Create(toastLbl, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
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
local xpFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(110, 200, 255), Parent = xpBg }, { corner(7) })
local xpLbl = label({ Size = UDim2.fromScale(1, 1), TextSize = 11, Text = "", Parent = xpBg })

local menu = new("Frame", { Position = UDim2.new(0, 12, 0, 126), Size = UDim2.new(0, 230, 0, 40), BackgroundTransparency = 1, Parent = gui })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = menu })

-- 가운데 창 (능력 · 라켓)
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 460, 0, 420), BackgroundColor3 = DARK, BackgroundTransparency = 0.05, Visible = false, Parent = gui }, { corner(16), stroke(GOLD, 2) })
local panelTitle = label({ Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -70, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = GOLD, Text = "", Parent = panel })
button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 36, 0, 32), Text = "✕", Parent = panel }, function()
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
		Text = string.format("지금 (라켓 포함): 공 빠르기 ×%.2f · 회전 ×%.2f · 빗나감 %.2f칸\n걷기 %.1f · 팔 닿는 거리 %.1f칸 · 서브 회전 ×%.2f", eff.speedMul, eff.spinMul, eff.err, eff.walk, eff.reach, eff.serveSpin), Parent = body })
end

-- 상점 라켓 미리보기들: 매 프레임 천천히 돌린다 (face 가 있으면 그 면을 보여 주며 살짝 흔든다)
type Preview = { model: Model, cam: Camera, phase: number, face: string? }
local previews: { Preview } = {}
RunService.RenderStepped:Connect(function()
	local tc = os.clock()
	local k = RacketModel.SCALE
	for i = #previews, 1, -1 do
		local pv = previews[i]
		if not pv.model.Parent or not pv.model.Parent.Parent then
			table.remove(previews, i)
		else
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

local function preview(parent: Instance, lo: any, pos: UDim2, size: number, face: string?)
	local vp = new("ViewportFrame", { Position = pos, Size = UDim2.new(0, size, 0, size), BackgroundColor3 = Color3.fromRGB(22, 26, 38), Ambient = Color3.fromRGB(150, 150, 160), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.4, -0.6, -1), Parent = parent }, { corner(8) })
	local model = RacketModel.build(lo, true)
	model.Parent = vp
	local vcam = Instance.new("Camera")
	vcam.FieldOfView = 30
	vcam.Parent = vp
	vp.CurrentCamera = vcam
	table.insert(previews, { model = model, cam = vcam, phase = #previews * 0.9, face = face })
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

local rackTab = "blade"
local function renderRackets()
	clearBody()
	table.clear(previews)
	panelTitle.Text = string.format("🏓 라켓  (🪙 %d)", me.coins)
	local lo = myLo()
	local L = Config.loadout(lo)
	-- 지금 라켓: 크게 돌려 보기 + 앞뒤 수치
	local card = new("Frame", { Size = UDim2.new(1, -8, 0, 150), BackgroundColor3 = Color3.fromRGB(28, 34, 50), Parent = body }, { corner(12), stroke(GOLD, 2) })
	preview(card, lo, UDim2.new(0, 6, 0, 6), 138)
	local st = Config.player(me.stats or {}, lo)
	local fF, fB = Config.face(st, lo, "front"), Config.face(st, lo, "back")
	local function colName(id: string?): string
		return Config.rubberColor(id).name
	end
	label({ Position = UDim2.new(0, 152, 0, 8), Size = UDim2.new(1, -160, 0, 136), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 13, RichText = true, TextColor3 = Color3.fromRGB(215, 222, 240),
		Text = string.format("<b>🪵 %s</b>\n앞면 (포핸드): <b>%s</b> · %s\n뒷면 (백핸드): <b>%s</b> · %s\n\n포핸드  빠르기 ×%.2f · 회전 ×%.2f%s\n백핸드  빠르기 ×%.2f · 회전 ×%.2f%s",
			L.blade.name, L.front.name, colName(lo.fc), L.back.name, colName(lo.bc),
			fF.speedMul, fF.spinMul * fF.own, fF.keep > 0 and " · 회전 되돌림" or "",
			fB.speedMul, fB.spinMul * fB.own, fB.keep > 0 and " · 회전 되돌림" or ""),
		Parent = card })
	-- 탭
	local tabs = new("Frame", { Size = UDim2.new(1, -8, 0, 36), BackgroundTransparency = 1, Parent = body })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), Parent = tabs })
	for _, tb in ipairs({ { "blade", "🪵 날" }, { "front", "🟥 앞면 러버" }, { "back", "⬛ 뒷면 러버" }, { "color", "🎨 색" } }) do
		button({ Size = UDim2.new(0.25, -5, 1, 0), Text = tb[2], TextSize = 13, BackgroundColor3 = rackTab == tb[1] and Color3.fromRGB(150, 110, 30) or Color3.fromRGB(45, 52, 70), Parent = tabs }, function()
			rackTab = tb[1]
			renderRackets()
		end)
	end
	local function row(h: number, on: boolean): Frame
		return new("Frame", { Size = UDim2.new(1, -8, 0, h), BackgroundColor3 = Color3.fromRGB(34, 40, 56), Parent = body }, { corner(10), on and stroke(GOLD, 2) or nil })
	end
	local function buyBtn(parent: Instance, using: boolean, owned: boolean, price: number, onUse: string, fire: () -> ())
		local txt, col
		if using then
			txt, col = "쓰는 중", Color3.fromRGB(60, 60, 70)
		elseif owned then
			txt, col = onUse, Color3.fromRGB(60, 120, 180)
		else
			txt, col = "🪙 " .. price, me.coins >= price and Color3.fromRGB(60, 140, 80) or Color3.fromRGB(90, 60, 60)
		end
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 86, 0, 40), Text = txt, TextSize = 15, BackgroundColor3 = col, Parent = parent }, function()
			if not using then
				fire()
			end
		end)
	end
	local GREY = Color3.fromRGB(190, 200, 220)
	if rackTab == "blade" then
		for _, b in ipairs(Config.Blades) do
			local using = me.racket == b.id
			local rw = row(96, using)
			preview(rw, myLo({ racket = b.id }), UDim2.new(0, 6, 0, 4), 88)
			label({ Position = UDim2.new(0, 104, 0, 8), Size = UDim2.new(1, -200, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 16, Font = Enum.Font.GothamBlack, Text = b.name .. (b.glow and " ✨" or ""), TextScaled = true, Parent = rw })
			label({ Position = UDim2.new(0, 104, 0, 36), Size = UDim2.new(1, -200, 0, 52), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 13, TextColor3 = GREY,
				Text = string.format("스피드 %s · 회전 %s · 컨트롤 %s%s%s", signed(b.speed), signed(b.spin), signed(b.control), b.carbon and "\n카본 섬유 층" or "", b.cutBonus and "\n커트 회전 +25% · 넓은 날" or ""), Parent = rw })
			buyBtn(rw, using, me.rackets[b.id] == true, b.price, "들기", function()
				Request:FireServer("blade", b.id)
			end)
		end
	elseif rackTab == "front" or rackTab == "back" then
		local face = rackTab
		label({ Size = UDim2.new(1, -8, 0, 20), TextSize = 13, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left,
			Text = face == "front" and "앞면 = 포핸드 · 서브에 쓰여요. 한 번 산 러버는 앞뒤 어디든 붙일 수 있어요" or "뒷면 = 백핸드에 쓰여요 (공이 몸 왼쪽일 때)", Parent = body })
		for _, r in ipairs(Config.Rubbers) do
			local using = (me[face] or "flat") == r.id
			local rw = row(104, using)
			preview(rw, myLo({ [face] = r.id }), UDim2.new(0, 6, 0, 8), 88, face)
			local kind = Config.RubberKinds[r.kind]
			label({ Position = UDim2.new(0, 104, 0, 6), Size = UDim2.new(1, -200, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 16, Font = Enum.Font.GothamBlack, Text = r.name .. "  [" .. kind.name .. "]", TextScaled = true, Parent = rw })
			label({ Position = UDim2.new(0, 104, 0, 30), Size = UDim2.new(1, -200, 0, 70), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextSize = 12, TextColor3 = GREY,
				Text = string.format("스피드 %s · 회전 %s · 컨트롤 %s%s\n%s", signed(r.speed), signed(r.spin), signed(r.control), r.serve and " · 서브 회전 ↑" or "", kind.desc), Parent = rw })
			buyBtn(rw, using, me.rubbers and me.rubbers[r.id] == true, r.price, "붙이기", function()
				Request:FireServer("rubber", r.id, face)
			end)
		end
	else
		for _, face in ipairs({ "front", "back" }) do
			local mine = face == "front" and (me.fc or "red") or (me.bc or "black")
			local otherC = face == "front" and (me.bc or "black") or (me.fc or "red")
			label({ Size = UDim2.new(1, -8, 0, 22), TextSize = 15, Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = face == "front" and "앞면 러버 색" or "뒷면 러버 색", Parent = body })
			local chips = new("Frame", { Size = UDim2.new(1, -8, 0, 54), BackgroundTransparency = 1, Parent = body })
			new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = chips })
			for _, c in ipairs(Config.RubberColors) do
				local taken = c.id == otherC
				local chip = button({ Size = UDim2.new(0, 54, 0, 54), Text = taken and "✕" or (c.id == mine and "✓" or ""), TextSize = 20, BackgroundColor3 = c.c, AutoButtonColor = not taken, Parent = chips }, function()
					if not taken and c.id ~= mine then
						Request:FireServer("color", face, c.id)
					end
				end)
				new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = chip })
				if c.id == mine then
					stroke(GOLD, 3).Parent = chip
				end
			end
		end
		label({ Size = UDim2.new(1, -8, 0, 20), TextSize = 12, TextColor3 = GREY, TextXAlignment = Enum.TextXAlignment.Left, Text = "앞뒤 색은 달라야 해요 (상대가 어느 면으로 쳤는지 보이게)", Parent = body })
	end
	for _, ps in ipairs(Config.Passes) do
		local prow = new("Frame", { Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = Color3.fromRGB(50, 36, 74), Parent = body }, { corner(10) })
		label({ Position = UDim2.new(0, 14, 0, 0), Size = UDim2.new(1, -130, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Text = "💎 " .. ps.name .. " — " .. ps.desc, TextWrapped = true, Parent = prow })
		local has = me.owns and me.owns[ps.id]
		button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, 92, 0, 36), Text = has and "있음" or ("R$ " .. ps.price), TextSize = 14, BackgroundColor3 = Color3.fromRGB(110, 70, 170), Parent = row }, function()
			if not has then
				Request:FireServer("pass", ps.id)
			end
		end)
	end
end

local function openPanel(mode: string)
	if panel.Visible and panelMode == mode then
		panel.Visible = false
		return
	end
	panelMode = mode
	panel.Visible = true
	if mode == "stats" then
		renderStats()
	else
		renderRackets()
	end
end
local statsBtn = button({ Size = UDim2.new(0, 111, 1, 0), Text = "📊 선수", Parent = menu }, function()
	openPanel("stats")
end)
button({ Size = UDim2.new(0, 111, 1, 0), Text = "🏓 라켓", Parent = menu }, function()
	openPanel("rackets")
end)

local function refreshMe()
	infoTop.Text = string.format("🏓 Lv %d   🪙 %d   🏆 %d", me.level, me.coins, me.wins)
	xpFill.Size = UDim2.new(math.clamp(me.xp / math.max(1, me.xpNeed), 0, 1), 0, 1, 0)
	xpLbl.Text = string.format("경험치 %d / %d", me.xp, me.xpNeed)
	statsBtn.Text = me.points > 0 and string.format("📊 선수 (+%d)", me.points) or "📊 선수"
	statsBtn.BackgroundColor3 = me.points > 0 and Color3.fromRGB(150, 110, 30) or DARK
	if panel.Visible then
		if panelMode == "stats" then
			renderStats()
		else
			renderRackets()
		end
	end
end
StateEv.OnClientEvent:Connect(function(s)
	me = s
	refreshMe()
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
local msgLbl = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.new(0, 600, 0, 34), Font = Enum.Font.GothamBlack, TextSize = 26, TextStrokeTransparency = 0.2, Text = "", Parent = gui })
local spinLbl = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -150), Size = UDim2.new(0, 500, 0, 26), Font = Enum.Font.GothamBlack, TextSize = 20, TextStrokeTransparency = 0.3, Text = "", Parent = gui })
local hintLbl = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -122), Size = UDim2.new(0, 560, 0, 22), TextSize = 14, TextColor3 = Color3.fromRGB(220, 225, 240), Text = "", Parent = gui })
local leaveBtn = button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 56), Size = UDim2.new(0, 96, 0, 38), Text = "🚪 나가기", Visible = false, Parent = gui }, function()
	Request:FireServer("leave")
end)
local lobbyHint = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(0, 620, 0, 24), TextSize = 16, TextColor3 = Color3.fromRGB(240, 240, 240), Text = "탁구대 끝의 노란 동그라미에서 E (휴대폰은 누르기) — 🤖 컴퓨터와 치거나 🏓 사람과 붙어요", Parent = gui })

local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(0, 680, 0, 100), BackgroundTransparency = 1, Visible = false, Parent = gui })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), Parent = bar })
local descLbl = label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -178), Size = UDim2.new(0, 600, 0, 20), TextSize = 13, TextColor3 = Color3.fromRGB(200, 210, 230), Text = "", Parent = gui })

local selShot = "drive"
local selServe = "pendulum"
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
	local list = mode == "serve" and Config.Serves or Config.Shots
	local w = touch and 96 or 104
	for _, d in ipairs(list) do
		local b = button({ Size = UDim2.new(0, w, 0, touch and 70 or 64), TextSize = 13, TextWrapped = true, Text = string.format("%s\n%s\n[%s]", d.icon, d.name, d.key), Parent = bar }, function()
			if mode == "serve" then
				selServe = d.id
			else
				selShot = d.id
			end
		end)
		barBtns[d.id] = b
	end
end

local function paintBar()
	local sel = barMode == "serve" and selServe or selShot
	local list = barMode == "serve" and Config.Serves or Config.Shots
	for _, d in ipairs(list) do
		local b = barBtns[d.id]
		if b then
			local on = d.id == sel
			b.BackgroundColor3 = on and Color3.fromRGB(200, 140, 30) or DARK
			b.Size = UDim2.new(0, b.Size.X.Offset, 0, on and (touch and 80 or 74) or (touch and 70 or 64))
			if on then
				descLbl.Text = d.name .. " — " .. d.desc
			end
		end
	end
end

------------------------------------------------------------------------
-- 탁구대 상태
------------------------------------------------------------------------
type TState = { id: number, phase: string, score: any, server: string, nameA: string, nameB: string, userA: number, userB: number, aiA: Model?, aiB: Model?, msg: string? }
local tstate: { [number]: TState } = {}
local myId: number? = nil
local mySide: string? = nil

------------------------------------------------------------------------
-- 공
------------------------------------------------------------------------
type BallR = { part: BasePart, trail: Trail, sim: Ball.State?, simT: number, kind: string, hideAt: number, bounceFx: boolean, bouncedMine: boolean, launchN: number, toMe: boolean }
local balls: { [number]: BallR } = {}
local ballFolder = new("Folder", { Name = "PingBalls", Parent = workspace })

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
		table.insert(parts, "↪ 옆회전")
	end
	if #parts == 0 then
		return "회전 적음"
	end
	return table.concat(parts, " · ")
end

local function bounceRing(at: Vector3, col: Color3)
	local r = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.03, 0.4, 0.4),
		CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = col, Material = Enum.Material.Neon, Transparency = 0.2, Parent = ballFolder })
	TweenService:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.03, 1.4, 1.4), Transparency = 1 }):Play()
	task.delay(0.4, function()
		r:Destroy()
	end)
end

-- 받을 차례일 때: 떨어질 곳과 칠 자리 표시
local landMark = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 0.9, 0.9),
	Color = Color3.fromRGB(255, 230, 90), Material = Enum.Material.Neon, Transparency = 1, Parent = ballFolder })
local footMark = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 3, 3),
	Color = Color3.fromRGB(120, 255, 160), Material = Enum.Material.Neon, Transparency = 1, Parent = ballFolder })
local hitReady = false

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
		landMark.CFrame = CFrame.new(o + land + Vector3.new(0, -P.R + 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90))
		landMark.Transparency = 0.25
	else
		landMark.Transparency = 1
	end
	if hit then
		local sg = sideSign(side)
		-- 오른손잡이: 공 오른쪽 옆으로 서면 포핸드
		local stand = o + Vector3.new(hit.X - 1.1 * sg, 0.06, hit.Z + sg * 1.3)
		footMark.CFrame = CFrame.new(stand) * CFrame.Angles(0, 0, math.rad(90))
		footMark.Transparency = 0.55
	else
		footMark.Transparency = 1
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
end)

------------------------------------------------------------------------
-- 몸 동작 (R15 관절을 직접 돌린다. 서버는 누가 무슨 동작인지만 알린다)
--   sh/ls = 오른팔/왼팔 어깨 (x 앞으로 들기, z 바깥으로), waist = 허리 (x 숙이기, y 왼쪽으로 틀기), roll/pitch = 손목
------------------------------------------------------------------------
type Pose = { sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number }
type Key = { t: number, ease: string, pose: Pose }
local function Po(sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number): Pose
	return { sh = sh, ls = ls, waist = waist, roll = roll, pitch = pitch }
end
local REST = Po({ 38, 0, 16 }, { 28, 0, -12 }, { 10, 0, 0 }, 0, 0) -- 준비 자세: 숙이고 라켓을 몸 앞 오른쪽에 세운다
local ANIMS: { [string]: { dur: number, keys: { Key } } } = {
	drive = { dur = 0.4, keys = { -- 포핸드 드라이브: 허리를 틀어 낮게 → 위로 감아 올린다
		{ t = 0.28, ease = "windup", pose = Po({ 15, 0, 55 }, { 40, 0, -25 }, { 12, -40, 0 }, -25, 15) },
		{ t = 0.45, ease = "strike", pose = Po({ 115, 0, -25 }, { 30, 0, -15 }, { 4, 30, 0 }, 0, -20) },
		{ t = 0.62, ease = "follow", pose = Po({ 150, 0, -45 }, { 25, 0, -10 }, { 0, 42, 0 }, 10, -30) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	back = { dur = 0.38, keys = { -- 백핸드: 몸 앞으로 당겼다가 밀어 낸다
		{ t = 0.28, ease = "windup", pose = Po({ 55, 0, -65 }, { 30, 0, 20 }, { 8, 30, 0 }, 70, 0) },
		{ t = 0.46, ease = "strike", pose = Po({ 95, 0, 30 }, { 25, 0, 0 }, { 4, -15, 0 }, 40, -15) },
		{ t = 0.62, ease = "follow", pose = Po({ 110, 0, 45 }, { 20, 0, -5 }, { 2, -20, 0 }, 30, -20) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	smash = { dur = 0.42, keys = { -- 스매시: 높이 들었다가 내리꽂는다
		{ t = 0.3, ease = "windup", pose = Po({ 170, 0, 40 }, { 90, 0, -30 }, { -8, -35, 0 }, -10, 0) },
		{ t = 0.46, ease = "strike", pose = Po({ 60, 0, -30 }, { 30, 0, -15 }, { 20, 30, 0 }, 0, 25) },
		{ t = 0.62, ease = "follow", pose = Po({ 35, 0, -45 }, { 25, 0, -10 }, { 22, 38, 0 }, 0, 30) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	cut = { dur = 0.4, keys = { -- 커트: 위에서 아래로 공 밑을 깎는다
		{ t = 0.3, ease = "windup", pose = Po({ 110, 0, 20 }, { 30, 0, -15 }, { 4, -15, 0 }, 0, -45) },
		{ t = 0.48, ease = "strike", pose = Po({ 55, 0, -10 }, { 25, 0, -10 }, { 14, 12, 0 }, 0, 35) },
		{ t = 0.64, ease = "follow", pose = Po({ 45, 0, -20 }, { 25, 0, -10 }, { 16, 18, 0 }, 0, 40) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	block = { dur = 0.3, keys = { -- 블록: 짧게 대 준다
		{ t = 0.3, ease = "windup", pose = Po({ 65, 0, 10 }, { 25, 0, -10 }, { 8, -5, 0 }, 0, 10) },
		{ t = 0.5, ease = "strike", pose = Po({ 85, 0, -5 }, { 25, 0, -10 }, { 8, 5, 0 }, 0, 0) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	flick = { dur = 0.34, keys = { -- 플릭: 손목으로 튕긴다
		{ t = 0.3, ease = "windup", pose = Po({ 70, 0, -25 }, { 25, 0, -10 }, { 14, 10, 0 }, 70, 20) },
		{ t = 0.5, ease = "strike", pose = Po({ 100, 0, 20 }, { 25, 0, -10 }, { 8, -10, 0 }, -10, -25) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	lob = { dur = 0.46, keys = { -- 로브: 아래에서 크게 퍼 올린다
		{ t = 0.3, ease = "windup", pose = Po({ 5, 0, 35 }, { 30, 0, -20 }, { 0, -25, 0 }, 0, 30) },
		{ t = 0.5, ease = "strike", pose = Po({ 150, 0, 0 }, { 40, 0, -20 }, { -12, 10, 0 }, 0, -40) },
		{ t = 0.66, ease = "follow", pose = Po({ 175, 0, -10 }, { 40, 0, -20 }, { -14, 15, 0 }, 0, -40) },
		{ t = 1, ease = "recover", pose = REST },
	} },
	toss = { dur = 0.6, keys = { -- 서브 토스: 왼손으로 띄우고 라켓을 뒤로
		{ t = 0.3, ease = "windup", pose = Po({ 35, 0, 55 }, { 150, 0, -5 }, { 4, -35, 0 }, -20, 0) },
		{ t = 1, ease = "hold", pose = Po({ 45, 0, 60 }, { 120, 0, -5 }, { 6, -40, 0 }, -30, 0) },
	} },
	servehit = { dur = 0.38, keys = { -- 펜듈럼: 시계추처럼 몸 밖에서 안으로 쓸어 친다
		{ t = 0.35, ease = "strike", pose = Po({ 80, 0, -40 }, { 60, 0, -10 }, { 10, 25, 0 }, -45, 10) },
		{ t = 0.55, ease = "follow", pose = Po({ 90, 0, -55 }, { 40, 0, -10 }, { 8, 30, 0 }, -50, 5) },
		{ t = 1, ease = "recover", pose = REST },
	} },
}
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
	return Po(v(a.sh, b.sh), v(a.ls, b.ls), v(a.waist, b.waist), a.roll + (b.roll - a.roll) * f, a.pitch + (b.pitch - a.pitch) * f)
end

type Rig = {
	char: Model, rs: Motor6D?, lsm: Motor6D?, waist: Motor6D?, rh: Motor6D?, lh: Motor6D?, rkn: Motor6D?, lkn: Motor6D?, root: Motor6D?,
	base: { [Motor6D]: CFrame }, start: number, anim: string, dur: number, from: Pose, cur: Pose, active: boolean,
	inMatch: boolean, isAI: boolean, stance: number, stride: number,
}
local rigs: { [Model]: Rig } = {}
-- 라켓 쥐는 자리 · 방향 (서버의 RACKET_GRIP 과 같아야 한다)
local GRIP = CFrame.new(0, -0.2, -0.05) * CFrame.Angles(math.rad(-70), 0, 0)

local function rigOf(char: Model): Rig?
	local r = rigs[char]
	if r and r.char.Parent then
		return r
	end
	local function motor(partName: string, name: string): Motor6D?
		local prt = char:FindFirstChild(partName)
		local m = prt and prt:FindFirstChild(name)
		return (m and m:IsA("Motor6D")) and m or nil
	end
	local rs = motor("RightUpperArm", "RightShoulder")
	if not rs then
		return nil
	end
	local nr: Rig = {
		char = char, rs = rs, lsm = motor("LeftUpperArm", "LeftShoulder"), waist = motor("UpperTorso", "Waist"),
		rh = motor("RightUpperLeg", "RightHip"), lh = motor("LeftUpperLeg", "LeftHip"),
		rkn = motor("RightLowerLeg", "RightKnee"), lkn = motor("LeftLowerLeg", "LeftKnee"), root = motor("LowerTorso", "Root"),
		base = {}, start = 0, anim = "", dur = 0.4, from = REST, cur = REST, active = false,
		inMatch = false, isAI = Players:GetPlayerFromCharacter(char) == nil, stance = 0, stride = 0,
	}
	for _, m in ipairs({ nr.rs, nr.lsm, nr.waist, nr.rh, nr.lh, nr.rkn, nr.lkn, nr.root }) do
		if m then
			nr.base[m] = m.C0
		end
	end
	rigs[char] = nr
	return nr
end

-- 준비 자세: 무릎을 굽히고 허리를 낮춘다 (stance 0 → 1 로 부드럽게). 컴퓨터는 움직일 때 다리를 번갈아 내딛는다
local STANCE_HIP, STANCE_KNEE, STANCE_DROP = 24, -42, 0.2
local function applyLegs(r: Rig)
	local rad = math.rad
	local k = r.stance
	local sw = r.stride
	local function set(m: Motor6D?, cf: CFrame)
		if m and r.base[m] then
			m.C0 = r.base[m] * cf
		end
	end
	set(r.rh, CFrame.Angles(rad(STANCE_HIP * k + sw * 28), 0, 0))
	set(r.lh, CFrame.Angles(rad(STANCE_HIP * k - sw * 28), 0, 0))
	set(r.rkn, CFrame.Angles(rad(STANCE_KNEE * k - math.max(0, -sw) * 25), 0, 0))
	set(r.lkn, CFrame.Angles(rad(STANCE_KNEE * k - math.max(0, sw) * 25), 0, 0))
	set(r.root, CFrame.new(0, -STANCE_DROP * k, 0))
end

local function applyPose(r: Rig, pose: Pose)
	local rad = math.rad
	if r.rs then
		r.rs.C0 = r.base[r.rs] * CFrame.Angles(rad(pose.sh[1]), rad(pose.sh[2]), rad(pose.sh[3]))
	end
	if r.lsm then
		r.lsm.C0 = r.base[r.lsm] * CFrame.Angles(rad(pose.ls[1]), rad(pose.ls[2]), rad(pose.ls[3]))
	end
	if r.waist then
		r.waist.C0 = r.base[r.waist] * CFrame.Angles(-rad(pose.waist[1]), rad(pose.waist[2]), rad(pose.waist[3]))
	end
	local rk = r.char:FindFirstChild("Racket")
	local handle = rk and rk:FindFirstChild("Handle")
	local weld = handle and handle:FindFirstChild("RacketWeld")
	if weld and weld:IsA("Weld") then
		weld.C0 = GRIP * CFrame.Angles(0, rad(pose.roll), 0) * CFrame.Angles(rad(pose.pitch), 0, 0)
	end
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
end

-- 경기 중인 몸들 표시 (매 프레임 아래에서)
local function markMatchRigs()
	for _, r in pairs(rigs) do
		r.inMatch = false
	end
	for _, t in pairs(tstate) do
		if t.phase ~= "idle" then
			local list = { t.aiA, t.aiB }
			for _, uid in ipairs({ t.userA, t.userB }) do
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
					end
				end
			end
		end
	end
end


RunService.RenderStepped:Connect(function(dt)
	local nowC = os.clock()
	markMatchRigs()
	for char, r in pairs(rigs) do
		if not char.Parent then
			rigs[char] = nil
			continue
		end
		-- 준비 자세로 들어가고 나오기
		r.stance += ((r.inMatch and 1 or 0) - r.stance) * math.clamp(dt * 6, 0, 1)
		-- 컴퓨터 다리: 몸이 움직이는 빠르기만큼 번갈아 내딛기 (사람은 원래 걷는 동작이 있다)
		if r.isAI then
			local rootPart = char:FindFirstChild("HumanoidRootPart")
			local v = (rootPart and rootPart:IsA("BasePart")) and Vector3.new(rootPart.AssemblyLinearVelocity.X, 0, rootPart.AssemblyLinearVelocity.Z).Magnitude or 0
			local goal = v > 1 and math.sin(nowC * (6 + v * 0.6)) * math.clamp(v / 10, 0.3, 1) or 0
			r.stride += (goal - r.stride) * math.clamp(dt * 12, 0, 1)
		end
		applyLegs(r)
		local restPose = r.inMatch and REST or Po({ 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, 0, 0)
		if r.active then
			local a = (nowC - r.start) / r.dur
			local keys = ANIMS[r.anim].keys
			if a >= 1 then
				applyPose(r, keys[#keys].pose)
				r.active = r.anim == "toss" -- 토스는 치는 동작이 올 때까지 그대로
				if not r.active then
					applyPose(r, restPose)
				end
			else
				local prevT, prevPose = 0, r.from
				for _, k in ipairs(keys) do
					if a <= k.t then
						applyPose(r, lerpPose(prevPose, k.pose, ease(k.ease, (a - prevT) / (k.t - prevT))))
						break
					end
					prevT, prevPose = k.t, k.pose
				end
			end
		else
			applyPose(r, lerpPose(r.cur, restPose, math.clamp(dt * 8, 0, 1)))
			if not r.inMatch and r.stance < 0.02 then
				-- 경기 밖: 원래 관절로 돌려놓고 놓아준다
				for m, cf in pairs(r.base) do
					m.C0 = cf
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
	if char == player.Character and kind ~= "toss" and kind ~= "servehit" then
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
	end
end)

------------------------------------------------------------------------
-- 아바타로 치기: 공 쪽으로 걸어가면 팔 닿을 때 저절로 친다
--   보낼 곳 = 치는 순간 누르고 있는 방향 (앞 W 깊게 · 뒤 S 짧게 · 옆 A/D 그쪽 구석 · 안 누르면 가운데)
------------------------------------------------------------------------
local aimMark = new("Part", { Name = "AimMark", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 1.6, 1.6), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
	Color = Color3.fromRGB(90, 220, 255), Material = Enum.Material.Neon, Transparency = 1, Parent = workspace })

-- 움직이는 방향 → (옆 -1..1, 앞뒤 -1..1). 오른쪽 · 앞 (상대 쪽) 이 +
local function moveIntent(): (number, number)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not hum or not mySide then
		return 0, 0
	end
	local md = hum.MoveDirection
	local sg = sideSign(mySide)
	local fwd = md.Z * -sg -- 상대 쪽이 앞
	local right = md.X * sg
	return right, fwd
end

-- 상대 쪽 탁구대 위의 노릴 곳 (세계 좌표)
local function aimPoint(): Vector3?
	if not myId or not mySide then
		return nil
	end
	local o = TABLE_POS[myId]
	local sg = sideSign(mySide)
	local rx, fz = moveIntent()
	local lat = math.abs(rx) > 0.35 and (rx > 0 and 1 or -1) or 0
	local depth = fz > 0.35 and 0.42 or (fz < -0.35 and 0.15 or 0.29)
	-- 내 오른쪽 = 세계 X 로 sg 쪽
	return o + Vector3.new(lat * sg * P.W * 0.32, P.TOP, -sg * P.L * depth)
end

local lastAct = 0
local function swingAt(kindShot: string)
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
		if (kind == "drive" or kind == "block" or kind == "flick") and b and b.sim and root then
			local rel = ((o + b.sim.p).X - root.Position.X) * -sideSign(mySide)
			if rel > 0.4 then
				kind = "back"
			end
		end
		playAnim(c, kind)
	end
	Request:FireServer("hit", kindShot, aim)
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

-- 매 프레임: 공이 내 쪽에 한 번 튀었고, 팔 닿는 곳이면 친다 (공마다 한 번)
local autoSentFor = 0
local function autoHit()
	if not myId or not mySide then
		return
	end
	local t = tstate[myId]
	local b = balls[myId]
	local root = myRoot()
	if not t or not b or not b.sim or not root or b.kind == "toss" or not b.bouncedMine or b.launchN == autoSentFor then
		return
	end
	local o = TABLE_POS[myId]
	local s = b.sim
	local bw = o + s.p
	local sg = sideSign(mySide)
	local reach = Config.player(me.stats or {}, me).reach
	local function flat(p: Vector3): number
		return Vector3.new(p.X - root.Position.X, 0, p.Z - root.Position.Z).Magnitude
	end
	local d = flat(bw)
	if d > reach * 0.92 or s.p.Y < P.TOP - 0.6 then
		return
	end
	-- 가장 좋은 때: 꼭대기를 지나 내려올 때, 아니면 곧 팔 밖으로 나가거나 몸을 지나칠 때
	local soon = o + s.p + s.v * 0.08
	local passing = (s.p.Z - (root.Position.Z - o.Z)) * sg > -0.6
	if s.v.Y < 1.2 or flat(soon) > reach * 0.92 or passing or s.p.Y < P.TOP + 0.25 then
		autoSentFor = b.launchN
		swingAt(selShot)
	end
end

local serveBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -150), Size = UDim2.new(0, 120, 0, 120), Text = "🏓\n서브", TextSize = 22, BackgroundColor3 = Color3.fromRGB(200, 50, 60), Visible = false, Parent = gui }, function()
	serveNow()
end)
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = serveBtn })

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
			q.LocalTransparencyModifier = on and 0.6 or 0
		elseif q:IsA("Decal") then
			q.LocalTransparencyModifier = on and 0.6 or 0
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
	if (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) and not UserInputService:GetFocusedTextBox() then
		serveNow()
		return
	end
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local names = { One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6" }
		local key = names[input.KeyCode.Name]
		if key then
			local list = barMode == "serve" and Config.Serves or Config.Shots
			for _, d in ipairs(list) do
				if d.key == key then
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
					bounceRing(o + s.p - Vector3.new(0, P.R - 0.02, 0), ev == "cord" and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(255, 255, 255))
				end
			end
			-- 남은 짧은 시간만큼 앞으로 그려서 부드럽게
			local frac = math.clamp(tn - b.simT, 0, Ball.DT)
			b.part.Position = o + s.p + s.v * frac
		end
	end
	-- 내 경기
	local t = myId and tstate[myId] or nil
	local inMatch = t ~= nil and t.phase ~= "idle"
	board.Visible = inMatch
	leaveBtn.Visible = inMatch
	lobbyHint.Visible = not inMatch
	menu.Visible = not inMatch
	info.Visible = true
	local root = myRoot()
	if inMatch and t and mySide then
		local mine = mySide
		local opp = mine == "A" and "B" or "A"
		nameL.Text = (mine == "A" and t.nameA or t.nameB) .. " (나)"
		nameR.Text = opp == "A" and t.nameA or t.nameB
		scoreLbl.Text = string.format("%d : %d", t.score[mine] or 0, t.score[opp] or 0)
		serveDotL.Text = t.server == mine and "🏓 내 서브" or ""
		serveDotR.Text = t.server == opp and "🏓 상대 서브" or ""
		local serving = t.phase == "ready" and t.server == mine
		bar.Visible = t.phase ~= "waiting" and t.phase ~= "over"
		buildBar(serving and "serve" or "shot")
		paintBar()
		descLbl.Visible = bar.Visible
		if t.phase == "waiting" then
			hintLbl.Text = "건너편 발판에 상대가 서면 시작해요"
		elseif serving then
			hintLbl.Text = "서브 고르고 (1~5) → 방향키로 노리고 스페이스 (W 길게 · S 짧게 · A/D 구석)"
		elseif t.phase == "ready" or t.phase == "toss" then
			hintLbl.Text = "상대 서브 — 초록 동그라미로 가면 저절로 받아쳐요"
		else
			hintLbl.Text = "공 쪽으로 가면 저절로 쳐요 · 치는 순간 누른 방향으로 보내요 (기술 1~6)"
		end
		serveBtn.Visible = serving
		autoHit()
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
			local o = TABLE_POS[myId]
			local bw = o + b.sim.p
			local d = Vector3.new(bw.X - root.Position.X, 0, bw.Z - root.Position.Z).Magnitude
			local reach = Config.player(me.stats or {}, me).reach
			hitReady = d <= reach and (b.sim.p.Z * sideSign(mine) > 0)
		end
		if b then
			b.part.Color = hitReady and Color3.fromRGB(255, 240, 80) or Color3.fromRGB(255, 255, 255)
			b.part.Material = hitReady and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
		-- 카메라: 내 쪽 끝 뒤 높은 곳에서 탁구대 전체를 내려다본다 (내 몸은 반투명)
		local cam = workspace.CurrentCamera
		local o = TABLE_POS[myId]
		local sg = sideSign(mine)
		local px = root and math.clamp((root.Position.X - o.X) * 0.45, -4, 4) or 0
		local camPos = o + Vector3.new(px, P.TOP + 10.5, sg * (P.L / 2 + 13))
		local look = o + Vector3.new(px * 0.25, P.TOP - 1, -sg * 0.5)
		local goal = CFrame.lookAt(camPos, look)
		if not camWas then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = goal
			camWas = true
		else
			cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(dt * 6, 0, 1))
		end
	else
		bar.Visible = false
		descLbl.Visible = false
		hintLbl.Text = ""
		spinLbl.Text = ""
		serveBtn.Visible = false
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
		end
	end
end)
