-- 탁구화 모양: 발에 신길 때와 상점 미리보기에서 같이 쓴다
-- 기준: 원점 = 발바닥 가운데, 앞코는 -Z (로블록스 앞), 위는 +Y
-- 둥근 조각 (타원체) 을 겹쳐 깎아 만든다:
--   바깥 밑창 (생고무, 앞코를 감싸 올라감) · 중창 (흰 쿠션 + 색 줄) · 앞코 · 발등 · 뒤축 · 발목 테두리
--   혀 · 끈 구멍 줄 · 끈 5줄 · 옆 덧댐 · 앞코 숨구멍 · 뒤꿈치 보강 · 당김 고리
--   높은 등급: 빛 줄 · 반짝이 · 로켓 분사구 · 작은 날개
local Config = require(script.Parent:WaitForChild("Config"))

local Assets = require(script.Parent:WaitForChild("Assets"))

local ShoeModel = {}

-- 올린 3D 모델 (assets/shoe_*.obj) 의 기준 크기 (assets/make_shoes.py 가 출력한 값)
local SOLE_MESH, SOLE_MESH_CZ = Vector3.new(1.004, 1, 1.6875), -0.0188
local UPPER_MESH, UPPER_MESH_CZ = Vector3.new(0.9036, 1, 1.6688), -0.0169
local UPPER_LOW_Y, UPPER_HIGH_Y = 0.4521, 0.7628
local TEMPL: { [string]: MeshPart } = {}
local preloading = false
-- 신발 모델을 미리 불러 둔다 (Assets 에 번호가 있을 때만)
function ShoeModel.preload()
	if preloading then
		return
	end
	preloading = true
	local AssetService = game:GetService("AssetService")
	for _, key in ipairs({ "shoeSole", "shoeLow", "shoeHigh" }) do
		local id = (Assets :: any)[key]
		if type(id) == "number" and id > 0 then
			task.spawn(function()
				local ok, mp = pcall(function()
					return AssetService:CreateMeshPartAsync(("rbxassetid://" .. id) :: any, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
				end)
				if ok and mp then
					TEMPL[key] = mp
				else
					warn("[탁구] 신발 3D 모델을 못 불러왔어요:", key, mp)
				end
			end)
		end
	end
end

local WHITE = Color3.new(1, 1, 1)
local LINING = Color3.fromRGB(28, 30, 36)

-- fx = 발 너비, fz = 발 길이 (스터드). anchored = 미리보기
function ShoeModel.build(shoeId: string?, fx: number, fz: number, anchored: boolean?): Model
	local sh = Config.shoe(shoeId)
	local m = Instance.new("Model")
	m.Name = "Shoe"
	-- 진짜 운동화 비율: 발 블록보다 길고 좁게 (발 블록은 신발을 신으면 숨긴다)
	local W = fx * 0.9 -- 다리 (발목) 가 신발 옆으로 삐져나오지 않을 만큼
	local L = fz * 1.7
	local zc = -fz * 0.12 -- 발끝 쪽으로 길게
	local SOLE = math.max(0.05, fz * 0.065) -- 바깥 밑창 두께
	local MID = math.max(0.06, fz * 0.085) -- 중창 두께
	local ys = SOLE + MID -- 중창 윗면
	local H = math.max(0.28, fz * 0.48) -- 뒤축 높이
	local parts: { BasePart } = {}
	local function add(class: string, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = Instance.new(class) :: BasePart
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Anchored = true
		p.Parent = m
		table.insert(parts, p)
		return p
	end
	-- 타원체 (크기 그대로 둥글게)
	local function ell(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = add("Part", name, size, cf, color, mat)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		return p
	end
	local function cyl(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart
		local p = add("Part", name, size, cf, color, mat)
		;(p :: Part).Shape = Enum.PartType.Cylinder
		p.Size = size
		return p
	end
	local soleCol = sh.sole
	local midCol = sh.mid or sh.sole:Lerp(WHITE, 0.75)
	local up = sh.upper
	local acc = sh.accent

	-- 납작한 판 (위에서 보면 앞뒤가 둥근 길쭉한 모양): 가운데 네모 + 앞뒤 세운 원기둥
	local function stad(name: string, w: number, l: number, h: number, y: number, z: number, color: Color3, mat: Enum.Material?): BasePart
		local core = add("Part", name, Vector3.new(w, h, math.max(0.01, l - w)), CFrame.new(0, y, z), color, mat)
		for sz = -1, 1, 2 do
			cyl(name .. "End", Vector3.new(h, w, w), CFrame.new(0, y, z + sz * (l - w) / 2) * CFrame.Angles(0, 0, math.rad(90)), color, mat)
		end
		return core
	end

	-- 진짜 운동화 모양을 앞뒤로 얇게 썰어 쌓는다 (u: 0 = 앞코 · 1 = 뒤꿈치)
	--   위에서 본 모양: 앞코는 둥글게 좁고, 발가락 쪽이 가장 넓고, 뒤꿈치는 좁다
	--   옆에서 본 모양: 앞코는 낮고 발목 쪽으로 올라간다. 윗모서리는 비스듬히 깎는다 (둥근 덩어리 대신)
	-- 매끈한 곡선 (Catmull-Rom): 표 점마다 멈칫하지 않게 (assets/make_shoes.py 와 같은 식)
	local function lerpT(t: { { number } }, u: number): number
		local n = #t
		local function slope(k: number): number
			if k <= 1 then
				return (t[2][2] - t[1][2]) / (t[2][1] - t[1][1])
			elseif k >= n then
				return (t[n][2] - t[n - 1][2]) / (t[n][1] - t[n - 1][1])
			end
			return (t[k + 1][2] - t[k - 1][2]) / (t[k + 1][1] - t[k - 1][1])
		end
		for i = 2, n do
			if u <= t[i][1] then
				local a0, a1 = t[i - 1], t[i]
				local h = a1[1] - a0[1]
				local f = (u - a0[1]) / h
				local m0, m1 = slope(i - 1) * h, slope(i) * h
				local f2, f3 = f * f, f * f * f
				return (2 * f3 - 3 * f2 + 1) * a0[2] + (f3 - 2 * f2 + f) * m0 + (-2 * f3 + 3 * f2) * a1[2] + (f3 - f2) * m1
			end
		end
		return t[n][2]
	end
	local OUTLINE = { { 0, 0.5 }, { 0.08, 0.82 }, { 0.25, 1 }, { 0.45, 0.93 }, { 0.65, 0.8 }, { 0.85, 0.76 }, { 0.97, 0.66 }, { 1, 0.5 } }
	local high = sh.style == "high"
	local PROFILE = high and { { 0, 0.16 }, { 0.12, 0.3 }, { 0.3, 0.48 }, { 0.5, 0.7 }, { 0.62, 1.25 }, { 0.72, 1.55 }, { 0.92, 1.55 }, { 1, 1.4 } }
		or { { 0, 0.16 }, { 0.12, 0.3 }, { 0.3, 0.48 }, { 0.5, 0.66 }, { 0.62, 0.86 }, { 0.72, 0.94 }, { 0.9, 0.9 }, { 1, 0.82 } }
	local N = 18
	local LC = L * (1.5 / 1.7) -- 끝 둥근 부분을 뺀 길이 (assets/make_shoes.py 의 L)
	local dz = LC / N
	local zOf = function(u: number): number
		return zc - LC / 2 + u * LC
	end
	-- 올린 3D 모델이 있으면 매끈한 모델로 (없으면 아래처럼 얇게 썬 조각들)
	local mSole = TEMPL.shoeSole
	local mUpper = TEMPL[high and "shoeHigh" or "shoeLow"]
	local msx, msz, msy = W / 1.0, LC / 1.5, H / 0.48
	local function meshPart(t: MeshPart, name: string, size: Vector3, cf: CFrame, color: Color3): BasePart
		local q = t:Clone()
		q.Name = name
		q.Size = size
		q.CFrame = cf
		q.Color = color
		q.Material = Enum.Material.SmoothPlastic
		q.CanCollide = false
		q.CanQuery = false
		q.CanTouch = false
		q.Massless = true
		q.CastShadow = false
		q.Anchored = true
		q.Parent = m
		table.insert(parts, q)
		return q
	end
	local widthAt = function(u: number): number
		return W * lerpT(OUTLINE, u)
	end
	local topAt = function(u: number): number
		return ys + H * lerpT(PROFILE, u)
	end
	local soleQ: BasePart? = nil
	if mSole then
		local SZ = Vector3.new(SOLE_MESH.X * msx, 1, SOLE_MESH.Z * msz)
		local z0 = zc + SOLE_MESH_CZ * msz
		soleQ = meshPart(mSole, "Sole", Vector3.new(SZ.X, SOLE, SZ.Z), CFrame.new(0, SOLE / 2, z0), soleCol)
		meshPart(mSole, "Tread", Vector3.new(SZ.X + 0.008, SOLE * 0.25, SZ.Z + 0.008), CFrame.new(0, SOLE * 0.3, z0), soleCol:Lerp(Color3.new(0, 0, 0), 0.35))
		if sh.style ~= "slipper" then
			meshPart(mSole, "Mid", Vector3.new(SZ.X * 0.98, MID, SZ.Z * 0.985), CFrame.new(0, SOLE + MID / 2, z0), midCol)
			meshPart(mSole, "MidLine", Vector3.new(SZ.X * 0.98 + 0.01, MID * 0.14, SZ.Z * 0.985 + 0.01), CFrame.new(0, SOLE + MID * 0.3, z0), acc)
		end
	else
		-- 판 몇 개로 매끈하게: 납작한 밑창 + 흰 중창 + 색 줄 (앞뒤 끝은 둥글게)
		soleQ = stad("Sole", W, L, SOLE, SOLE / 2, zc, soleCol)
		stad("Tread", W + 0.008, L + 0.008, SOLE * 0.25, SOLE * 0.3, zc, soleCol:Lerp(Color3.new(0, 0, 0), 0.35))
		if sh.style ~= "slipper" then
			stad("Mid", W * 0.97, L * 0.985, MID, SOLE + MID / 2, zc, midCol)
			stad("MidLine", W * 0.97 + 0.01, L * 0.985 + 0.01, MID * 0.14, SOLE + MID * 0.3, zc, acc)
		end
	end
	local sole = soleQ :: BasePart

	if sh.style == "slipper" then
		-- 슬리퍼: 발판 + 발등 띠
		stad("Footbed", W * 0.9, L * 0.95, MID * 0.8, SOLE + MID * 0.4, zc, midCol)
		ell("Strap", Vector3.new(W * 0.98, H * 0.8, L * 0.26), CFrame.new(0, SOLE + MID * 0.8, zc - L * 0.12), up)
		ell("StrapStripe", Vector3.new(W * 0.995, H * 0.82, L * 0.07), CFrame.new(0, SOLE + MID * 0.8, zc - L * 0.12), acc)
	else
		if mUpper then
			-- ── 갑피: 조각마다 곧은 옆벽 + 좁은 윗판 + 양쪽 비스듬한 모서리 ──
			local toeCol = up:Lerp(acc, 0.5)
			if mUpper then
				meshPart(mUpper, "Upper", Vector3.new(UPPER_MESH.X * msx, (high and UPPER_HIGH_Y or UPPER_LOW_Y) * msy, UPPER_MESH.Z * msz), CFrame.new(0, ys + (high and UPPER_HIGH_Y or UPPER_LOW_Y) * msy / 2, zc + UPPER_MESH_CZ * msz), up)
			end
			for i = 0, N - 1 do
				local u = (i + 0.5) / N
				local z = zOf(u)
				local uw = widthAt(u) * 0.9
				local top = topAt(u)
				local hT = top - ys
				local h1 = ys + hT * 0.62 -- 옆벽 위
				local tw = uw * 0.56 -- 윗판 너비
				local col = (u < 0.15 and toeCol) or (u > 0.82 and acc) or up
				local wallTop = u > 0.82 and ys + hT * 0.45 or h1
				-- 윗면은 앞뒤 기울기를 따라 눕힌다 (계단 대신 매끈하게)
				local du = 0.5 / N
				local slope = (topAt(math.min(1, u + du)) - topAt(math.max(0, u - du))) / (2 * du * L)
				local tilt = CFrame.Angles(math.atan(slope), 0, 0)
				local len = dz * 1.08 * math.sqrt(1 + slope * slope)
				local hk = math.abs(slope) * dz * 0.31
				if not mUpper then
					add("Part", "Wall", Vector3.new(uw, h1 - ys + hk, dz * 1.04), CFrame.new(0, (ys + h1 + hk) / 2, z), up)
				end
				if u > 0.82 then
					-- 뒤꿈치 보강 (색 띠를 벽 아래쪽에 덧씌운다)
					add("Part", "HeelCounter", Vector3.new(uw + 0.012, wallTop - ys, dz * 1.04), CFrame.new(0, (ys + wallTop) / 2, z), acc)
				end
				if not mUpper then
					local mid = CFrame.new(0, (h1 + top) / 2, z) * tilt
					add("Part", "Roof", Vector3.new(tw, top - h1, len), mid, col)
					local cw = (uw - tw) / 2
					for k = -1, 1, 2 do
						add("WedgePart", "Bevel", Vector3.new(len, top - h1, cw), mid * CFrame.new(k * (tw / 2 + cw / 2), 0, 0) * CFrame.Angles(0, math.rad(-k * 90), 0), col)
					end
				end
				if u < 0.15 and not mUpper then
					add("Part", "ToeCap", Vector3.new(uw + 0.01, (h1 - ys) * 0.8, dz * 1.04), CFrame.new(0, ys + (h1 - ys) * 0.4, z), toeCol)
				end
				-- 옆 줄무늬: 뒤로 갈수록 올라간다
				if mUpper and u > 0.25 and u < 0.8 then -- 조각 신발에선 줄이 끊겨 보여서 뺀다
					local f = (u - 0.25) / 0.55
					local yy = ys + (h1 - ys) * (0.3 + f * 0.5)
					for sx = -1, 1, 2 do
						add("Part", "Stripe", Vector3.new(0.012, H * 0.08, dz * 1.12), CFrame.new(sx * (uw / 2 + 0.004), yy, z) * CFrame.Angles(math.rad(-22), 0, 0), acc)
					end
				end
			end
			-- 앞코 끝을 둥글게 (반쯤 묻은 납작한 타원체)
			if not mUpper then
				ell("ToeRound", Vector3.new(widthAt(0.04) * 0.9, (topAt(0.04) - ys) * 1.9, L * 0.09), CFrame.new(0, ys, zOf(0.02)), toeCol)
			end
			-- 혀 (윗판 위 가운데, 끈 아래)
			local tz0, tz1 = 0.26, 0.6
			for i = 0, 5 do
				local u = tz0 + (tz1 - tz0) * (i + 0.5) / 6
				local len = (tz1 - tz0) * L / 6
				add("Part", "Tongue", Vector3.new(widthAt(u) * 0.9 * 0.42, 0.02, len * 1.05), CFrame.new(0, topAt(u) + 0.01, zOf(u)), up:Lerp(WHITE, 0.2))
			end
			-- 끈 5줄 + 끈 구멍
			for k = 0, 4 do
				local u = 0.29 + k * 0.065
				local tw = widthAt(u) * 0.9 * 0.56
				add("Part", "Lace", Vector3.new(tw * 0.95, 0.024, 0.04), CFrame.new(0, topAt(u) + 0.028, zOf(u)), sh.lace or WHITE)
				for sx = -1, 1, 2 do
					cyl("Eyelet", Vector3.new(0.02, 0.045, 0.045), CFrame.new(sx * tw * 0.5, topAt(u) + 0.006, zOf(u)) * CFrame.Angles(0, 0, math.rad(90)), LINING)
				end
			end
			-- 발목 구멍 (어두운 안감) + 푹신한 테두리 + 당김 고리
			local cu = high and 0.8 or 0.79
			local cTop = topAt(cu)
			local cw = widthAt(cu) * 0.9 * 0.56
			ell("CollarPad", Vector3.new(cw * 1.25, 0.05, L * 0.27), CFrame.new(0, cTop + 0.005, zOf(cu)), acc:Lerp(up, 0.5))
			ell("Opening", Vector3.new(cw * 1.0, 0.06, L * 0.22), CFrame.new(0, cTop + 0.012, zOf(cu)), LINING)
			add("Part", "HeelTab", Vector3.new(cw * 0.3, H * 0.2, 0.03), CFrame.new(0, topAt(1) + H * 0.06, zOf(0.985)) * CFrame.Angles(math.rad(10), 0, 0), acc)
			if high then
				for sx = -1, 1, 2 do
					cyl("AnklePatch", Vector3.new(0.02, H * 0.26, H * 0.26), CFrame.new(sx * (widthAt(0.8) * 0.45 + 0.008), ys + H * 0.85, zOf(0.8)), acc)
				end
			end
		else
			-- ── 갑피 (모델 번호가 없을 때): 큰 매끈한 덩어리 몇 개 ──
			--   낮고 둥근 앞코 · 발등은 발목 쪽으로 올라가는 비탈 · 발목 쪽 덩어리 · 둥근 뒤꿈치
			local toeCol = up:Lerp(acc, 0.5)
			local UW = W * 0.88
			local zT, zH = zc - L / 2, zc + L / 2
			local toeH = H * 0.34
			local cH = high and H * 1.5 or H * 0.92 -- 발목 테두리 높이
			local zV0 = zT + L * 0.2 -- 비탈 시작
			local zV1 = zc + L * 0.1 -- 비탈 끝 (발목 구멍 앞)
			local Lv = zV1 - zV0
			local zB1 = zH - UW / 2 -- 뒤꿈치 둥근 부분 가운데
			local toeLen = L * 0.22
			-- 앞코: 반쯤 묻은 납작한 타원체 + 그 앞쪽 덧댐
			ell("Toe", Vector3.new(UW, toeH * 2, toeLen * 2), CFrame.new(0, ys, zT + L * 0.02 + toeLen), up)
			ell("ToeCap", Vector3.new(UW * 1.01, toeH * 1.35, toeLen * 1.5), CFrame.new(0, ys, zT + L * 0.02 + toeLen * 0.75), toeCol)
			-- 발등: 아래 네모 + 위 비탈 (뒤로 갈수록 높다)
			add("Part", "Vamp", Vector3.new(UW, toeH, Lv), CFrame.new(0, ys + toeH / 2, (zV0 + zV1) / 2), up)
			add("WedgePart", "VampSlope", Vector3.new(UW, cH - toeH, Lv), CFrame.new(0, ys + toeH + (cH - toeH) / 2, (zV0 + zV1) / 2), up)
			-- 발목 쪽 덩어리 + 둥근 뒤꿈치 (세운 원기둥)
			add("Part", "Quarter", Vector3.new(UW, cH, zB1 - zV1 + 0.01), CFrame.new(0, ys + cH / 2, (zV1 + zB1) / 2), up)
			cyl("Heel", Vector3.new(cH, UW, UW), CFrame.new(0, ys + cH / 2, zB1) * CFrame.Angles(0, 0, math.rad(90)), up)
			-- 뒤꿈치 보강 (아래쪽 색 띠)
			local hcH = cH * (high and 0.4 or 0.55)
			cyl("HeelCounter", Vector3.new(hcH, UW + 0.02, UW + 0.02), CFrame.new(0, ys + hcH / 2, zB1) * CFrame.Angles(0, 0, math.rad(90)), acc)
			-- 옆 줄무늬: 한 줄로 길게, 뒤로 갈수록 올라간다
			for k = -1, 1, 2 do
				add("Part", "Stripe", Vector3.new(0.014, H * 0.09, L * 0.42), CFrame.new(k * (UW / 2 + 0.007), ys + H * 0.27, zc + L * 0.02) * CFrame.Angles(math.rad(-12), 0, 0), acc)
				add("Part", "Stripe2", Vector3.new(0.014, H * 0.04, L * 0.36), CFrame.new(k * (UW / 2 + 0.007), ys + H * 0.15, zc + L * 0.04) * CFrame.Angles(math.rad(-12), 0, 0), acc:Lerp(WHITE, 0.45))
			end
			-- 비탈 위: 혀 · 끈 5줄 · 끈 구멍 (비탈 기울기를 따라 눕힌다)
			local ang = math.atan((cH - toeH) / Lv)
			local tilt = CFrame.Angles(-ang, 0, 0)
			local function onSlope(f: number, lift: number): CFrame
				local z = zV0 + Lv * f
				return CFrame.new(0, ys + toeH + (cH - toeH) * f + lift, z) * tilt
			end
			add("Part", "Tongue", Vector3.new(UW * 0.42, 0.025, Lv * 0.8 / math.cos(ang)), onSlope(0.55, 0.012), up:Lerp(WHITE, 0.2))
			for k = 0, 4 do
				local f = 0.3 + k * 0.14
				add("Part", "Lace", Vector3.new(UW * 0.5, 0.026, 0.04), onSlope(f, 0.035), sh.lace or WHITE)
				for sx = -1, 1, 2 do
					cyl("Eyelet", Vector3.new(0.02, 0.045, 0.045), onSlope(f, 0.008) * CFrame.new(sx * UW * 0.27, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), LINING)
				end
			end
			-- 발목 구멍 (어두운 안감) + 푹신한 테두리 + 당김 고리
			local cz = (zV1 + zH) / 2
			local cl = zH - zV1
			ell("CollarPad", Vector3.new(UW * 0.9, 0.06, cl * 0.95), CFrame.new(0, ys + cH + 0.004, cz), acc:Lerp(up, 0.5))
			ell("Opening", Vector3.new(UW * 0.66, 0.07, cl * 0.72), CFrame.new(0, ys + cH + 0.01, cz + cl * 0.03), LINING)
			add("Part", "HeelTab", Vector3.new(UW * 0.22, H * 0.22, 0.03), CFrame.new(0, ys + cH + H * 0.04, zH - 0.01) * CFrame.Angles(math.rad(10), 0, 0), acc)
			if high then
				for sx = -1, 1, 2 do
					cyl("AnklePatch", Vector3.new(0.02, H * 0.3, H * 0.3), CFrame.new(sx * (UW / 2 + 0.008), ys + cH * 0.7, cz), acc)
				end
			end
		end
	end

	-- 빛나는 신발: 중창 둘레 빛 줄 + 작은 불빛 + 반짝이
	if sh.glow then
		ell("GlowLine", Vector3.new(W * 1.0, MID * 0.22, L * 0.94), CFrame.new(0, SOLE + MID * 0.25, zc + L * 0.02), sh.glow, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = sh.glow
		light.Range = 4
		light.Brightness = 0.8
		light.Parent = sole
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Sparkle"
		pe.Color = ColorSequence.new(sh.glow)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.2, 1)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 4
		pe.Speed = NumberRange.new(0.4, 1)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = sole
	end
	-- 로켓: 뒤꿈치 분사구 + 불꽃 (대시 때 크게)
	if sh.flame then
		local noz = cyl("Nozzle", Vector3.new(L * 0.12, H * 0.34, H * 0.34), CFrame.new(0, ys + H * 0.15, zc + L * 0.52) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(70, 72, 80), Enum.Material.Metal)
		cyl("NozzleRim", Vector3.new(0.03, H * 0.38, H * 0.38), CFrame.new(0, ys + H * 0.15, zc + L * 0.58) * CFrame.Angles(0, math.rad(90), 0), sh.glow or acc, Enum.Material.Neon)
		local att = Instance.new("Attachment")
		att.Name = "FlameAt"
		att.Position = Vector3.new(-L * 0.07, 0, 0) -- 원기둥 축 끝 (뒤쪽)
		att.Parent = noz
		local fire = Instance.new("ParticleEmitter")
		fire.Name = "Flame"
		fire.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120), Color3.fromRGB(255, 80, 20))
		fire.LightEmission = 1
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) })
		fire.Transparency = NumberSequence.new(0.1, 1)
		fire.Lifetime = NumberRange.new(0.12, 0.25)
		fire.Rate = 18
		fire.Speed = NumberRange.new(2, 4)
		fire.EmissionDirection = Enum.NormalId.Left
		fire.SpreadAngle = Vector2.new(12, 12)
		fire.Parent = att
	end
	-- 날개: 발목 양옆에 깃털 세 장씩 (뒤로 펼침)
	if sh.wings then
		local wy = sh.style == "high" and ys + H * 1.3 or ys + H * 0.75
		for sx = -1, 1, 2 do
			for i = 1, 3 do
				local len = H * (1.25 - i * 0.22)
				local cf = CFrame.new(sx * (W * 0.47), wy, zc + L * 0.22)
					* CFrame.Angles(0, sx * math.rad(-25), 0)
					* CFrame.Angles(math.rad(-35 - i * 22), 0, 0)
					* CFrame.new(0, len / 2, 0)
				ell("Feather", Vector3.new(0.04, len, H * 0.3), cf, WHITE:Lerp(sh.accent, 0.18 * (i - 1)))
			end
			ell("WingRoot", Vector3.new(0.12, 0.12, 0.12), CFrame.new(sx * (W * 0.47), wy, zc + L * 0.22), sh.glow or acc, Enum.Material.Neon)
		end
	end

	m.PrimaryPart = sole
	sole.PivotOffset = sole.CFrame:Inverse() -- 모델 기준점 = 발바닥 가운데 (원점)
	if not anchored then
		for _, p in ipairs(parts) do
			p.Anchored = false
			if p ~= sole then
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = sole
				wc.Part1 = p
				wc.Parent = p
			end
		end
	end
	return m
end

-- 신발 한 짝을 발에 신긴다 (기준 = 발바닥 가운데)
function ShoeModel.wear(shoeId: string?, foot: BasePart, isR6: boolean): Model
	local fx, fz = foot.Size.X, foot.Size.Z
	-- R15: 네모난 발 블록은 숨기고 신발만 보인다 (진짜 신발처럼 길고 좁게)
	-- R6: 다리 끝이 발이라 숨길 수 없으니 다리를 덮게 넓게
	if not isR6 then
		foot.Transparency = 1
	end
	local m = ShoeModel.build(shoeId, isR6 and fx * 1.3 or fx, isR6 and fz * 0.8 or fz, false)
	m:PivotTo(foot.CFrame * CFrame.new(0, -foot.Size.Y / 2 - 0.02, 0))
	local w = Instance.new("WeldConstraint")
	w.Part0 = foot
	w.Part1 = m.PrimaryPart
	w.Parent = m.PrimaryPart
	return m
end

return ShoeModel
