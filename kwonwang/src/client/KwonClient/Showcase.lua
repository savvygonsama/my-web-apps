-- 권왕 3.99.94판: 기술 전시관 (테스트 메뉴). 권법을 하나씩 들고 목인 앞에서 E · R · G · X 를 차례로 쓴다.
--   극 · 신 권법은 이어서 극을 채워 화신의 기술도 쓴다. 화면 위의 판: ◀ 이전 · ⏸ 멈춤 · ▶ 다음 · ✕ 끝
--   손으로 누르는 것과 똑같이 기술을 쓰므로 (내 몸의 동작까지) 실제 플레이와 같은 모습을 본다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Showcase = {}

local deps: any = nil
local running = false
local paused = false
local skipDir = 0
local token = 0
local idx = 1
local gui: ScreenGui? = nil
local label: TextLabel? = nil
local sub: TextLabel? = nil

local SLOTS = { "E", "R", "G", "X" }

local function list(): { any }
	local out = {}
	for _, st in ipairs(Config.Styles) do
		if st.skills then
			table.insert(out, st)
		end
	end
	table.sort(out, function(a, b)
		local ga, gb = Config.GRADES[a.grade] or 0, Config.GRADES[b.grade] or 0
		if ga ~= gb then
			return ga < gb
		end
		return (a.index or 0) < (b.index or 0)
	end)
	return out
end

local function say(main: string, small: string?)
	if label then
		label.Text = main
	end
	if sub then
		sub.Text = small or ""
	end
end

-- 기다린다. 멈춤 동안은 시간이 흐르지 않는다. 끝 · 이전 · 다음을 누르면 false
local function wait(sec: number, tk: number): boolean
	local left = sec
	while left > 0 do
		if tk ~= token or not running or skipDir ~= 0 then
			return false
		end
		local dt = task.wait(0.05)
		if not paused then
			left -= dt
		end
	end
	return tk == token and running and skipDir == 0
end

local function build()
	if gui then
		return
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local g = Instance.new("ScreenGui")
	g.Name = "KwonShowcase"
	g.ResetOnSpawn = false
	g.DisplayOrder = 9
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Position = UDim2.new(0.5, 0, 0, 56)
	f.Size = UDim2.new(0, 460, 0, 92)
	f.BackgroundColor3 = Color3.fromRGB(22, 16, 14)
	f.BackgroundTransparency = 0.15
	f.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local sk = Instance.new("UIStroke")
	sk.Color = Color3.fromRGB(190, 150, 90)
	sk.Thickness = 1.5
	sk.Parent = f
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 12, 0, 6)
	l.Size = UDim2.new(1, -24, 0, 28)
	l.Font = Enum.Font.GothamBold
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 210, 120)
	l.Text = ""
	l.Parent = f
	local s2 = l:Clone()
	s2.Position = UDim2.new(0, 12, 0, 34)
	s2.Size = UDim2.new(1, -24, 0, 20)
	s2.Font = Enum.Font.Gotham
	s2.TextColor3 = Color3.fromRGB(250, 240, 225)
	s2.Parent = f
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.new(0, 12, 1, -34)
	row.Size = UDim2.new(1, -24, 0, 28)
	row.Parent = f
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.Padding = UDim.new(0, 8)
	lay.Parent = row
	local function btn(text: string, fn: () -> ())
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(0, 96, 1, 0)
		b.BackgroundColor3 = Color3.fromRGB(64, 44, 34)
		b.TextColor3 = Color3.fromRGB(250, 240, 225)
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.Text = text
		b.Parent = row
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = b
		b.MouseButton1Click:Connect(fn)
		return b
	end
	btn("◀ 이전", function()
		skipDir = -1
	end)
	local pb: TextButton
	pb = btn("⏸ 멈춤", function()
		paused = not paused
		pb.Text = paused and "▶ 계속" or "⏸ 멈춤"
	end)
	btn("▶ 다음", function()
		skipDir = 1
	end)
	btn("✕ 끝", function()
		Showcase.stop()
	end)
	g.Parent = pg
	gui, label, sub = g, l, s2
end

function Showcase.init(d: any)
	deps = d
end

function Showcase.stop()
	running = false
	token += 1
	if gui then
		gui:Destroy()
		gui, label, sub = nil, nil, nil
	end
	if deps then
		deps.request("testChi", "off")
	end
end

function Showcase.start(fromCurrent: boolean?)
	if not deps or running then
		return
	end
	running, paused, skipDir = true, false, 0
	token += 1
	local tk = token
	build()
	local all = list()
	if fromCurrent then
		local cur = deps.myStyle and deps.myStyle()
		for i, st in ipairs(all) do
			if cur and st.id == cur.id then
				idx = i
			end
		end
	end
	idx = math.clamp(idx, 1, #all)
	deps.request("testChi", "on")
	deps.request("testDummy")
	task.spawn(function()
		while running and tk == token do
			local st = all[idx]
			deps.request("testShowStyle", st.id)
			say(string.format("[%d/%d] %s %s · %s", idx, #all, st.icon or "", st.name, st.grade), "권법을 드는 중")
			local ok = wait(1.0, tk)
			local function cast(set: any, prefix: string): boolean
				for _, slot in ipairs(SLOTS) do
					local mv = set and set[slot]
					if mv then
						say(string.format("[%d/%d] %s %s · %s", idx, #all, st.icon or "", st.name, st.grade), string.format("%s%s  %s", prefix, slot, mv.name))
						deps.skill(slot)
						if not wait((mv.dur or 1) + 1.5, tk) then
							return false
						end
					end
				end
				return true
			end
			if ok then
				ok = cast(st.skills, "")
			end
			-- 극 · 신 권법: 극을 채워 화신이 된 뒤 화신의 기술도
			if ok and st.twilight and st.geukGauge then
				say(string.format("[%d/%d] %s %s · %s", idx, #all, st.icon or "", st.name, st.grade), "극을 채워 모습이 바뀌는 중")
				deps.request("testGeuk")
				ok = wait(3.0, tk)
				if ok then
					ok = cast(st.twilight.skills or st.twilight, "화신 · ")
				end
			end
			if not running or tk ~= token then
				break
			end
			local dir = skipDir ~= 0 and skipDir or 1
			skipDir = 0
			idx += dir
			if idx > #all then
				idx = 1
			elseif idx < 1 then
				idx = #all
			end
		end
	end)
end

return Showcase
