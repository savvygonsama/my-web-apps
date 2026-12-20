-- 3.102.44판 길잡이 선: 지금 목표 (이야기 · 사부 길잡이) 까지
--   · 발밑에서 목표 쪽으로 흐르는 빛 화살 (땅을 따라 깔린다)
--   · 목표 자리에 하늘로 솟는 빛기둥과 바닥 고리
--   · 목표가 화면 밖이면 화면 가장자리에 방향 화살표와 거리
local Players = game:GetService("Players")
local player = Players.LocalPlayer

local NavTrail = {}

local COUNT = 12 -- 화살 수
local GAP = 6 -- 화살 사이 칸
local START = 5 -- 내 몸에서 첫 화살까지
local SPEED = 9 -- 화살이 흐르는 빠르기 (칸 / 초)
local NEAR = 14 -- 이만큼 가까우면 화살은 접는다
local MAX_DY = 120 -- 높이 차가 이보다 크면 (하늘 · 지옥) 땅 화살은 접고 기둥과 가장자리 화살표만

local target: Vector3? = nil
local color = Color3.fromRGB(255, 190, 90)
local folder: Folder? = nil
local chevrons: { { a: BasePart, b: BasePart } } = {}
local pillar: BasePart? = nil
local ring: BasePart? = nil
local _edgeGui: ScreenGui? = nil
local edgeArrow: TextLabel? = nil
local edgeDist: TextLabel? = nil
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false

local function bar(parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Size = Vector3.new(0.45, 0.12, 1.5)
	p.Parent = parent
	return p
end

local function build()
	if folder and folder.Parent then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "KwonNavTrail"
	f.Parent = workspace
	folder = f
	chevrons = {}
	for _ = 1, COUNT do
		table.insert(chevrons, { a = bar(f), b = bar(f) })
	end
	local pl = Instance.new("Part")
	pl.Name = "Pillar"
	pl.Anchored = true
	pl.CanCollide = false
	pl.CanQuery = false
	pl.CanTouch = false
	pl.CastShadow = false
	pl.Shape = Enum.PartType.Cylinder
	pl.Material = Enum.Material.Neon
	pl.Size = Vector3.new(140, 2.4, 2.4)
	pl.Parent = f
	pillar = pl
	local rg = Instance.new("Part")
	rg.Name = "Ring"
	rg.Anchored = true
	rg.CanCollide = false
	rg.CanQuery = false
	rg.CanTouch = false
	rg.CastShadow = false
	rg.Shape = Enum.PartType.Cylinder
	rg.Material = Enum.Material.Neon
	rg.Size = Vector3.new(0.15, 9, 9)
	rg.Parent = f
	ring = rg

	local gui = Instance.new("ScreenGui")
	gui.Name = "KwonNavEdge"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")
	_edgeGui = gui
	local arrow = Instance.new("TextLabel")
	arrow.AnchorPoint = Vector2.new(0.5, 0.5)
	arrow.Size = UDim2.fromOffset(44, 44)
	arrow.BackgroundTransparency = 1
	arrow.Font = Enum.Font.GothamBlack
	arrow.Text = "▲"
	arrow.TextSize = 38
	arrow.TextStrokeTransparency = 0
	arrow.Visible = false
	arrow.Parent = gui
	edgeArrow = arrow
	local dl = Instance.new("TextLabel")
	dl.AnchorPoint = Vector2.new(0.5, 0.5)
	dl.Size = UDim2.fromOffset(90, 20)
	dl.BackgroundTransparency = 1
	dl.Font = Enum.Font.GothamBold
	dl.TextSize = 15
	dl.TextColor3 = Color3.new(1, 1, 1)
	dl.TextStrokeTransparency = 0.2
	dl.Visible = false
	dl.Parent = gui
	edgeDist = dl
end

local function hideAll()
	for _, c in ipairs(chevrons) do
		c.a.Transparency = 1
		c.b.Transparency = 1
	end
	if pillar then
		pillar.Transparency = 1
	end
	if ring then
		ring.Transparency = 1
	end
	if edgeArrow then
		edgeArrow.Visible = false
	end
	if edgeDist then
		edgeDist.Visible = false
	end
end

-- 목표를 바꾼다 (nil 이면 모두 숨긴다)
function NavTrail.set(at: Vector3?, c: Color3?)
	target = at
	if c then
		color = c
	end
	if not at then
		hideAll()
		return
	end
	build()
	for _, ch in ipairs(chevrons) do
		ch.a.Color = color
		ch.b.Color = color
	end
	if pillar then
		pillar.Color = color
	end
	if ring then
		ring.Color = color
	end
end

-- 땅 높이 (못 찾으면 기준 높이 그대로)
local function ground(x: number, z: number, y: number): number
	local hit = workspace:Raycast(Vector3.new(x, y + 12, z), Vector3.new(0, -40, 0), params)
	return hit and hit.Position.Y or (y - 2.9)
end

local clock = 0
function NavTrail.tick(pos: Vector3?, dt: number)
	local at = target
	if not at or not pos or not folder then
		return
	end
	local me = pos :: Vector3
	clock += dt
	local char = player.Character
	params.FilterDescendantsInstances = char and { char, folder } or { folder }
	local flat = Vector3.new(at.X - me.X, 0, at.Z - me.Z)
	local dist = flat.Magnitude
	local dy = math.abs(at.Y - me.Y)

	-- 빛기둥 · 바닥 고리 (깜빡이듯 숨쉰다)
	local breathe = 0.5 + 0.5 * math.sin(clock * 3)
	local near = dist < 10 and dy < 12
	if pillar then
		pillar.CFrame = CFrame.new(at + Vector3.new(0, 70, 0)) * CFrame.Angles(0, 0, math.rad(90))
		pillar.Transparency = near and 1 or (0.45 + 0.2 * breathe)
	end
	if ring then
		local s = 7 + 3 * breathe
		ring.Size = Vector3.new(0.15, s, s)
		ring.CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = near and 1 or (0.35 + 0.3 * breathe)
	end

	-- 발밑 화살
	local showTrail = dist > NEAR and dy < MAX_DY
	local dir = dist > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local len = math.min(dist - 6, START + GAP * COUNT)
	local off = (clock * SPEED) % GAP
	for i, ch in ipairs(chevrons) do
		local d = START + (i - 1) * GAP + off
		if not showTrail or d > len then
			ch.a.Transparency = 1
			ch.b.Transparency = 1
		else
			local p = me + dir * d
			local y = ground(p.X, p.Z, me.Y) + 0.15
			local tip = Vector3.new(p.X, y, p.Z)
			-- V 모양: 끝이 목표 쪽을 가리킨다
			local back = -dir * 1.0
			local la = tip + back + side * 1.0
			local lb = tip + back - side * 1.0
			ch.a.CFrame = CFrame.lookAt((tip + la) / 2, tip)
			ch.b.CFrame = CFrame.lookAt((tip + lb) / 2, tip)
			-- 처음과 끝은 흐리게
			local f = d / len
			local tr = 0.15 + 0.7 * math.max(0, (f - 0.6) / 0.4) + 0.6 * math.max(0, 1 - (d - START) / GAP)
			tr = math.clamp(tr, 0.15, 1)
			ch.a.Transparency = tr
			ch.b.Transparency = tr
		end
	end

	-- 화면 가장자리 화살표 (목표가 화면 밖일 때)
	local cam = workspace.CurrentCamera
	local arrow, dl = edgeArrow, edgeDist
	if cam and arrow and dl then
		local vp = cam.ViewportSize
		local sp, onScreen = cam:WorldToViewportPoint(at + Vector3.new(0, 6, 0))
		local inside = onScreen and sp.X > 0 and sp.X < vp.X and sp.Y > 0 and sp.Y < vp.Y
		if inside or near then
			arrow.Visible = false
			dl.Visible = false
		else
			local cx, cy = vp.X / 2, vp.Y / 2
			local vx, vy = sp.X - cx, sp.Y - cy
			if sp.Z < 0 then
				vx, vy = -vx, -vy
			end
			if math.abs(vx) < 1 and math.abs(vy) < 1 then
				vy = 1
			end
			local margin = 46
			local sx = (cx - margin) / math.max(math.abs(vx), 1e-3)
			local sy = (cy - margin) / math.max(math.abs(vy), 1e-3)
			local k = math.min(sx, sy)
			local ex, ey = cx + vx * k, cy + vy * k
			arrow.Position = UDim2.fromOffset(ex, ey)
			arrow.Rotation = math.deg(math.atan2(vx, -vy))
			arrow.TextColor3 = color
			arrow.TextTransparency = 0.1 * breathe
			arrow.Visible = true
			dl.Position = UDim2.fromOffset(ex - vx * 30 / math.max(math.sqrt(vx * vx + vy * vy), 1), ey - vy * 30 / math.max(math.sqrt(vx * vx + vy * vy), 1))
			dl.Text = string.format("%d칸", math.floor((at - me).Magnitude))
			dl.Visible = true
		end
	end
end

return NavTrail
