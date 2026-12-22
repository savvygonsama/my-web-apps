-- 무한검 화면: 힘 · 무기 · 환생 · 상점 · 휘두르기 입력 · 얻은 힘 숫자 · 땅마다 하늘
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Request = remotes:WaitForChild("Request") :: RemoteEvent
local StateEv = remotes:WaitForChild("State") :: RemoteEvent
local HitEv = remotes:WaitForChild("Hit") :: RemoteEvent
local ToastEv = remotes:WaitForChild("Toast") :: RemoteEvent

local player = Players.LocalPlayer
local state: any = { power = 0, rebirths = 0, best = 0, mult = 1, auto = false, autoAllowed = false, owns = {} }

------------------------------------------------------------------------
-- 화면 도구
------------------------------------------------------------------------
local GOLD = Color3.fromRGB(255, 210, 110)
local DARK = Color3.fromRGB(20, 20, 28)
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
	local base = { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5, TextSize = 18 }
	for k, v in pairs(props) do
		base[k] = v
	end
	return new("TextLabel", base)
end
local function button(props: { [string]: any }, onClick: () -> ()): TextButton
	local base = { BackgroundColor3 = DARK, BackgroundTransparency = 0.15, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextSize = 17, AutoButtonColor = true }
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = new("TextButton", base, { corner(10), stroke(GOLD, 1.5) })
	b.Activated:Connect(onClick)
	return b
end

local gui = new("ScreenGui", { Name = "Muhan", ResetOnSpawn = false, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") })

-- 위 가운데: 힘 · 무기
local top = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 44), Size = UDim2.new(0, 380, 0, 108), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, Parent = gui }, { corner(14), stroke(GOLD, 2) })
local powerLbl = label({ Position = UDim2.new(0, 0, 0, 6), Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.GothamBlack, TextSize = 34, TextColor3 = GOLD, Text = "⚔ 0", Parent = top })
local weaponLbl = label({ Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 0, 22), TextSize = 17, Text = "나무 막대기", Parent = top })
local barBg = new("Frame", { Position = UDim2.new(0, 16, 0, 76), Size = UDim2.new(1, -32, 0, 16), BackgroundColor3 = Color3.fromRGB(50, 50, 60), Parent = top }, { corner(8) })
local barFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = GOLD, Parent = barBg }, { corner(8) })
local barLbl = label({ Size = UDim2.fromScale(1, 1), TextSize = 12, Text = "", Parent = barBg })
local multLbl = label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 154), Size = UDim2.new(0, 380, 0, 20), TextSize = 14, TextColor3 = Color3.fromRGB(220, 220, 230), Text = "", Parent = gui })

-- 오른쪽: 환생 · 자동 · 상점
local side = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 190, 0, 220), BackgroundTransparency = 1, Parent = gui })
new("UIListLayout", { Padding = UDim.new(0, 8), Parent = side })
local rebirthBtn = button({ Size = UDim2.new(1, 0, 0, 64), Text = "✨ 환생", TextWrapped = true, Parent = side }, function()
	Request:FireServer("rebirth")
end)
local autoBtn = button({ Size = UDim2.new(1, 0, 0, 44), Text = "🤖 자동: 꺼짐", Parent = side }, function()
	Request:FireServer("auto")
end)
local shopBtns = {}
for _, ps in ipairs(Config.Passes) do
	shopBtns[ps.id] = button({ Size = UDim2.new(1, 0, 0, 44), TextSize = 14, Text = string.format("💎 %s  R$ %d", ps.name, ps.price), BackgroundColor3 = Color3.fromRGB(60, 40, 90), Parent = side }, function()
		Request:FireServer("buy", ps.id)
	end)
end

-- 알림
local toastLbl = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.32, 0), Size = UDim2.new(0, 600, 0, 50), Font = Enum.Font.GothamBlack, TextSize = 30, TextColor3 = GOLD, TextStrokeTransparency = 0, TextTransparency = 1, TextStrokeColor3 = Color3.new(0, 0, 0), Parent = gui })
local toastSeq = 0
local function toast(text: string, big: boolean?)
	toastSeq += 1
	local seq = toastSeq
	toastLbl.Text = text
	toastLbl.TextSize = big and 34 or 22
	toastLbl.TextTransparency = 0
	toastLbl.TextStrokeTransparency = 0
	task.delay(big and 2.6 or 1.8, function()
		if seq == toastSeq then
			TweenService:Create(toastLbl, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end
ToastEv.OnClientEvent:Connect(function(d)
	toast(d.text, d.big)
end)

-- 휴대폰: 큰 휘두르기 단추
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local swingBtn: TextButton? = nil
if touch then
	swingBtn = button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -110), Size = UDim2.new(0, 110, 0, 110), Text = "⚔", TextSize = 50, Parent = gui }, function() end)
	local c = (swingBtn :: TextButton):FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(1, 0)
	end
else
	label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(0, 500, 0, 22), TextSize = 15, TextColor3 = Color3.fromRGB(230, 230, 230), Text = "클릭 (누르고 있으면 계속) 으로 휘두르기", Parent = gui })
end

------------------------------------------------------------------------
-- 내 기록이 바뀌면
------------------------------------------------------------------------
local function refreshGates()
	local world = workspace:FindFirstChild("World")
	if not world then
		return
	end
	for _, g in ipairs(world:GetChildren()) do
		if g.Name == "Gate" and g:IsA("BasePart") then
			local need = g:GetAttribute("Need") or 0
			local open = state.power >= need
			g.CanCollide = not open
			g.Transparency = open and 0.92 or 0.3
			local bb = g:FindFirstChild("GateLabel") :: BillboardGui?
			if not bb then
				bb = new("BillboardGui", { Name = "GateLabel", Size = UDim2.new(0, 260, 0, 70), StudsOffset = Vector3.new(0, 6, 0), MaxDistance = 300, Parent = g })
				label({ Name = "T", Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextScaled = true, TextStrokeTransparency = 0.2, Parent = bb })
			end
			local t = (bb :: BillboardGui):FindFirstChild("T") :: TextLabel
			t.Text = open and ("✅ " .. tostring(g:GetAttribute("ZoneName"))) or ("🔒 " .. tostring(g:GetAttribute("ZoneName")) .. "\n힘 " .. Config.fmt(need))
			t.TextColor3 = open and Color3.fromRGB(150, 255, 150) or GOLD
		end
	end
end

local function refresh()
	local p = state.power
	powerLbl.Text = "⚔ " .. Config.fmt(p)
	local best = math.max(state.best or 0, p)
	local fi = Config.formIndex(best)
	local form = Config.Forms[fi]
	weaponLbl.Text = string.format("%s · 한 번에 %s · 검기 %d칸", form.name, Config.fmt(Config.damage(p)), math.floor(Config.reach(best)))
	local nextForm = Config.Forms[fi + 1]
	if nextForm then
		local a, b = math.log10(form.at + 1), math.log10(nextForm.at + 1)
		local f = math.clamp((math.log10(best + 1) - a) / math.max(0.001, b - a), 0, 1)
		barFill.Size = UDim2.new(f, 0, 1, 0)
		barLbl.Text = "다음 검: " .. nextForm.name .. " (최고 힘 " .. Config.fmt(nextForm.at) .. ")"
	else
		barFill.Size = UDim2.new(1, 0, 1, 0)
		barLbl.Text = "마지막 검"
	end
	multLbl.Text = string.format("얻는 힘 ×%s · 환생 %d번", tostring(state.mult), state.rebirths)
	local need = Config.rebirthNeed(state.rebirths)
	local can = p >= need
	rebirthBtn.Text = string.format("✨ 환생 (힘 %s)\n→ 얻는 힘 ×%s", Config.fmt(need), tostring(Config.rebirthMult(state.rebirths + 1)))
	rebirthBtn.BackgroundColor3 = can and Color3.fromRGB(150, 100, 20) or DARK
	autoBtn.Text = state.autoAllowed and (state.auto and "🤖 자동: 켜짐" or "🤖 자동: 꺼짐") or ("🤖 자동 (환생 " .. Config.AUTO_FREE_REBIRTH .. "번 · 상점)")
	autoBtn.BackgroundColor3 = state.auto and Color3.fromRGB(40, 110, 60) or DARK
	for _, ps in ipairs(Config.Passes) do
		local b = shopBtns[ps.id]
		if b then
			b.Visible = not (state.owns and state.owns[ps.id])
		end
	end
	refreshGates()
end

StateEv.OnClientEvent:Connect(function(s)
	state = s
	refresh()
end)
refresh()

------------------------------------------------------------------------
-- 휘두르기 입력 (누르고 있으면 계속)
------------------------------------------------------------------------
-- 검기: 앞으로 뻗는 초승달 빛 (단계가 오를수록 길고 화려하게)
local function slashWave()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local tier = Config.formIndex(state.best)
	local form = Config.Forms[tier]
	local col = form.glow or form.blade
	local reach = Config.reach(state.best)
	local n = 5 + tier
	local base = root.CFrame * CFrame.new(0, 0.5, 0)
	local parts = {}
	for i = 0, n - 1 do
		local a = math.rad(-70 + 140 * i / (n - 1))
		local r = reach * 0.6
		local seg = new("Part", {
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			Material = Enum.Material.Neon, Color = col,
			Size = Vector3.new(0.25 + tier * 0.04, 0.6 + tier * 0.12, r * 0.25),
			Transparency = tier >= 5 and 0.15 or 0.45,
			CFrame = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r) * CFrame.Angles(0, math.rad(90), 0),
			Parent = workspace,
		})
		table.insert(parts, seg)
		local goal = base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -reach) * CFrame.Angles(0, math.rad(90), 0)
		TweenService:Create(seg, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal, Transparency = 1 }):Play()
	end
	task.delay(0.25, function()
		for _, q in ipairs(parts) do
			q:Destroy()
		end
	end)
end

local holding = false
local lastSent = 0
local function trySwing()
	local now = os.clock()
	if now - lastSent >= Config.SWING_CD then
		lastSent = now
		Request:FireServer("swing")
		slashWave()
	end
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
		trySwing()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = false
	end
end)
if swingBtn then
	swingBtn.MouseButton1Down:Connect(function()
		holding = true
		trySwing()
	end)
	swingBtn.MouseButton1Up:Connect(function()
		holding = false
	end)
	swingBtn.MouseLeave:Connect(function()
		holding = false
	end)
end
RunService.RenderStepped:Connect(function()
	if holding then
		trySwing()
	end
end)

------------------------------------------------------------------------
-- 맞힌 것: 얻은 힘 숫자 · 체력 막대 · 부서지는 조각
------------------------------------------------------------------------
local bars: { [Instance]: { gui: BillboardGui, fill: Frame, seq: number } } = {}
local function popNumber(pos: Vector3, gain: number, size: number)
	local a = new("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1), Position = pos + Vector3.new(0, size * 0.6 + 2, 0), Parent = workspace })
	local bb = new("BillboardGui", { Size = UDim2.new(0, 160, 0, 44), AlwaysOnTop = true, Parent = a })
	local t = label({ Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBlack, TextSize = 26, TextColor3 = GOLD, TextStrokeTransparency = 0, Text = "+" .. Config.fmt(gain), Parent = bb })
	TweenService:Create(bb, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 4 + size * 0.2, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.85, function()
		a:Destroy()
	end)
end
local function burst(pos: Vector3, size: number)
	for _ = 1, 6 do
		local s = math.max(0.4, size * 0.18)
		local q = new("Part", { Anchored = false, CanCollide = false, CanQuery = false, CanTouch = false, Size = Vector3.new(s, s, s), Position = pos + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * size, Color = Color3.fromRGB(230, 200, 140), Material = Enum.Material.SmoothPlastic, Parent = workspace })
		q.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), math.random(20, 40), math.random(-20, 20)) * math.max(1, size / 8) ^ 0.5
		TweenService:Create(q, TweenInfo.new(0.7), { Transparency = 1 }):Play()
		task.delay(0.75, function()
			q:Destroy()
		end)
	end
end
local function showBar(model: Instance, hp: number, max: number, size: number)
	local b = bars[model]
	if not b and model.Parent then
		local prim = model:FindFirstChildWhichIsA("BasePart")
		if not prim then
			return
		end
		local g = new("BillboardGui", { Size = UDim2.new(0, 120, 0, 12), StudsOffsetWorldSpace = Vector3.new(0, size * 0.9 + 2, 0), AlwaysOnTop = true, MaxDistance = 2000, Adornee = prim, Parent = gui })
		local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(40, 40, 40), Parent = g }, { corner(6) })
		local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(120, 230, 120), Parent = bg }, { corner(6) })
		b = { gui = g, fill = fill, seq = 0 }
		bars[model] = b
	end
	if not b then
		return
	end
	b.seq += 1
	local seq = b.seq
	b.fill.Size = UDim2.new(math.clamp(hp / max, 0, 1), 0, 1, 0)
	task.delay(3, function()
		local cur = bars[model]
		if cur and cur.seq == seq then
			cur.gui:Destroy()
			bars[model] = nil
		end
	end)
end
HitEv.OnClientEvent:Connect(function(hits)
	for _, h in ipairs(hits) do
		popNumber(h.pos, h.gain, h.size)
		if h.broke then
			burst(h.pos, h.size)
			local b = h.model and bars[h.model]
			if b then
				b.gui:Destroy()
				bars[h.model] = nil
			end
		elseif h.model then
			showBar(h.model, h.hp, h.max, h.size)
		end
	end
end)

------------------------------------------------------------------------
-- 땅마다 하늘 빛 (우주는 밤)
------------------------------------------------------------------------
local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or new("Atmosphere", { Density = 0.25, Parent = Lighting })
local zoneCenters = {}
do
	local x = 0
	for i, z in ipairs(Config.Zones) do
		if i > 1 then
			x += Config.Zones[i - 1].size / 2 + Config.ZONE_GAP + z.size / 2
		end
		zoneCenters[i] = x
	end
end
local curZone = 0
task.spawn(function()
	while true do
		task.wait(0.5)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local best, bd = 1, math.huge
			for i, cx in ipairs(zoneCenters) do
				local d = math.abs(root.Position.X - cx)
				if d < bd then
					best, bd = i, d
				end
			end
			if best ~= curZone then
				curZone = best
				local z = Config.Zones[best]
				TweenService:Create(Lighting, TweenInfo.new(1.5), { ClockTime = z.dark and 0 or 14.5, OutdoorAmbient = z.dark and Color3.fromRGB(90, 90, 120) or Color3.fromRGB(128, 128, 128) }):Play()
				TweenService:Create(atmo, TweenInfo.new(1.5), { Color = z.sky, Decay = z.sky, Density = z.dark and 0.1 or 0.25 }):Play()
				toast("📍 " .. z.name)
			end
		end
	end
end)
