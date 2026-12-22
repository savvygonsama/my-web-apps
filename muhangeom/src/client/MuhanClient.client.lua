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
-- 베기 동작: 서버가 "누가 몇 번째 베기" 만 알려 주고, 몸은 각자 화면에서 관절을 돌려 그린다
-- 세 번 이어 베기: 1 사선 내려베기 → 2 가로 되베기 → 3 두 손 내려찍기
--   sh/ls = 오른팔/왼팔 어깨 (x 앞으로 들기, z 바깥으로 벌리기), waist = 허리 (x 숙이기, y 왼쪽으로 틀기)
--   roll/pitch = 손목 (칼을 눕히거나 숙이기)
type Pose = { sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number }
type Key = { t: number, ease: string, pose: Pose }
local function P(sh: { number }, ls: { number }, waist: { number }, roll: number, pitch: number): Pose
	return { sh = sh, ls = ls, waist = waist, roll = roll, pitch = pitch }
end
local REST_POSE = P({ 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 }, 0, 0)
local SWING_TIME = 0.38
local COMBOS: { { Key } } = {
	{ -- 1 사선 내려베기: 오른쪽 위에서 왼쪽 아래로
		{ t = 0.30, ease = "windup", pose = P({ 165, 0, 35 }, { 40, 0, -20 }, { -4, -28, 0 }, 0, 0) },
		{ t = 0.46, ease = "strike", pose = P({ 35, 0, -45 }, { 20, 0, -10 }, { 10, 30, 0 }, 0, 30) },
		{ t = 0.62, ease = "follow", pose = P({ 22, 0, -55 }, { 15, 0, -8 }, { 12, 36, 0 }, 0, 35) },
		{ t = 1.00, ease = "recover", pose = REST_POSE },
	},
	{ -- 2 가로 되베기: 왼쪽에서 오른쪽으로 칼을 눕혀 쓸기
		{ t = 0.30, ease = "windup", pose = P({ 95, 0, -75 }, { 30, 0, 30 }, { 0, 40, 0 }, 90, 0) },
		{ t = 0.46, ease = "strike", pose = P({ 95, 0, 70 }, { 25, 0, -20 }, { 6, -38, 0 }, 90, 0) },
		{ t = 0.62, ease = "follow", pose = P({ 90, 0, 85 }, { 20, 0, -25 }, { 6, -45, 0 }, 80, 0) },
		{ t = 1.00, ease = "recover", pose = REST_POSE },
	},
	{ -- 3 두 손 내려찍기: 크게 들었다가 숙이며 내려친다
		{ t = 0.36, ease = "windup", pose = P({ 175, 0, 5 }, { 165, 0, -10 }, { -10, 0, 0 }, 0, 0) },
		{ t = 0.52, ease = "strike", pose = P({ 55, 0, 0 }, { 50, 0, -15 }, { 18, 0, 0 }, 0, 25) },
		{ t = 0.68, ease = "follow", pose = P({ 45, 0, 0 }, { 42, 0, -15 }, { 22, 0, 0 }, 0, 30) },
		{ t = 1.00, ease = "recover", pose = REST_POSE },
	},
}
local function ease(kind: string, a: number): number
	if kind == "windup" then
		return 0.5 - math.cos(a * math.pi) / 2 -- 천천히 들었다가 멈칫
	elseif kind == "strike" then
		return 1 - (1 - a) ^ 4 -- 확 나갔다가 끝에서 버틴다
	elseif kind == "follow" then
		return 1 - (1 - a) ^ 2
	end
	return a * a * (3 - 2 * a) -- recover
end
local function lerpPose(a: Pose, b: Pose, f: number): Pose
	local function v(x: { number }, y: { number }): { number }
		return { x[1] + (y[1] - x[1]) * f, x[2] + (y[2] - x[2]) * f, x[3] + (y[3] - x[3]) * f }
	end
	return P(v(a.sh, b.sh), v(a.ls, b.ls), v(a.waist, b.waist), a.roll + (b.roll - a.roll) * f, a.pitch + (b.pitch - a.pitch) * f)
end

type Rig = { char: Model, rs: Motor6D?, lsm: Motor6D?, waist: Motor6D?, base: { [Motor6D]: CFrame }, start: number, combo: number, from: Pose, cur: Pose }
local rigs: { [Model]: Rig } = {}
local WEAPON_BASE = CFrame.new(0, -0.2, 0)
local WEAPON_REST = CFrame.Angles(math.rad(-80), 0, 0) -- 서버의 REST 와 같아야 한다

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
		return nil -- R15 만 몸 동작 (R6 는 칼만 따라간다)
	end
	local nr: Rig = { char = char, rs = rs, lsm = motor("LeftUpperArm", "LeftShoulder"), waist = motor("UpperTorso", "Waist"), base = {}, start = -1, combo = 1, from = REST_POSE, cur = REST_POSE }
	for _, m in ipairs({ nr.rs, nr.lsm, nr.waist }) do
		if m then
			nr.base[m] = m.C0
		end
	end
	rigs[char] = nr
	return nr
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
	local wpn = r.char:FindFirstChild("MuhanWeapon")
	local grip = wpn and wpn:FindFirstChild("Grip")
	local weld = grip and grip:FindFirstChild("GripWeld")
	if weld and weld:IsA("Weld") then
		weld.C0 = WEAPON_BASE * CFrame.Angles(0, rad(pose.roll), 0) * CFrame.Angles(rad(pose.pitch), 0, 0) * WEAPON_REST
	end
	r.cur = pose
end

-- 검기: 베는 방향을 따라 그려지는 빛의 호 (단계가 오를수록 두껍고 길다)
local function slashArc(char: Model, combo: number, tier: number)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local form = Config.Forms[tier] or Config.Forms[1]
	local col = form.glow or form.blade
	local reach = Config.reach(Config.Forms[tier] and Config.Forms[tier].at or 0)
	-- 호가 놓이는 면: 1 사선 · 2 가로 · 3 세로, 그리고 쓸어 가는 방향
	local tilt = ({ -40, 0, 90 })[combo] or 0
	local from, to = 80, -80
	if combo == 2 then
		from, to = -80, 80
	end
	local plane = root.CFrame * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(tilt))
	local n = 7 + tier
	local r = reach * 0.6
	local thick = 0.15 + tier * 0.05
	for i = 0, n - 1 do
		local f = i / (n - 1)
		task.delay(SWING_TIME * 0.16 * f + SWING_TIME * 0.3, function()
			local ang = math.rad(from + (to - from) * f)
			local segLen = r * math.rad(math.abs(to - from)) / n * 1.3
			-- 가운데가 두껍고 양 끝이 가는 초승달
			local w = thick * (0.35 + 0.65 * math.sin(f * math.pi))
			local seg = new("Part", {
				Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Material = Enum.Material.Neon, Color = col,
				Size = Vector3.new(segLen, w * 4, w),
				Transparency = tier >= 5 and 0.1 or 0.35,
				CFrame = plane * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -r),
				Parent = workspace,
			})
			local out = plane * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -r - reach * 0.35)
			TweenService:Create(seg, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = out, Transparency = 1, Size = Vector3.new(segLen * 1.4, w * 0.5, w * 0.3) }):Play()
			task.delay(0.3, function()
				seg:Destroy()
			end)
		end)
	end
end

local function playSwing(char: Model, combo: number, tier: number)
	local r = rigOf(char)
	if r then
		r.from = r.cur -- 앞 동작이 덜 끝났으면 그 자리에서 바로 이어 간다
		r.start = os.clock()
		r.combo = combo
	end
	slashArc(char, combo, tier)
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for char, r in pairs(rigs) do
		if not char.Parent then
			rigs[char] = nil
		elseif r.start >= 0 then
			local a = (now - r.start) / SWING_TIME
			if a >= 1 then
				applyPose(r, REST_POSE)
				r.start = -1
			else
				local keys = COMBOS[r.combo]
				local prevT, prevPose = 0, r.from
				for _, k in ipairs(keys) do
					if a <= k.t then
						applyPose(r, lerpPose(prevPose, k.pose, ease(k.ease, (a - prevT) / (k.t - prevT))))
						break
					end
					prevT, prevPose = k.t, k.pose
				end
			end
		end
	end
end)

local SwingEv = remotes:WaitForChild("Swing") :: RemoteEvent
SwingEv.OnClientEvent:Connect(function(who: Player, combo: number, tier: number)
	if who == player then
		return -- 내 동작은 누르는 순간 이미 그렸다
	end
	local char = who.Character
	if char then
		playSwing(char, combo, tier)
	end
end)

-- 내 화면: 맞히면 살짝 흔들린다
local shakeUntil, shakePower = 0, 0
RunService:BindToRenderStep("MuhanShake", Enum.RenderPriority.Camera.Value + 1, function()
	local left = shakeUntil - os.clock()
	if left > 0 then
		local cam = workspace.CurrentCamera
		local m = shakePower * left / 0.12
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * m), math.rad((math.random() - 0.5) * m), 0)
	end
end)
local function shake(power: number)
	shakeUntil = os.clock() + 0.12
	shakePower = power
end

local holding = false
local lastSent = 0
local myCombo, myLast = 0, 0
local function trySwing()
	local now = os.clock()
	if now - lastSent >= Config.SWING_CD then
		lastSent = now
		Request:FireServer("swing")
		myCombo = (now - myLast < 1.0) and (myCombo % 3 + 1) or 1
		myLast = now
		local char = player.Character
		if char then
			playSwing(char, myCombo, Config.formIndex(state.best))
		end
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
	task.wait(0.1) -- 칼이 실제로 닿는 순간에 맞춰 보여 준다
	if #hits > 0 then
		local anyBroke = false
		for _, h in ipairs(hits) do
			anyBroke = anyBroke or h.broke
		end
		shake(anyBroke and 1.6 or 0.7)
	end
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
