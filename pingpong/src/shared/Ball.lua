-- 탁구공 물리 (서버와 화면이 똑같이 계산한다: 같은 출발 상태 → 같은 궤적)
-- 좌표는 탁구대 기준: 대 가운데 바닥이 원점, 대 윗면 높이 TOP, 길이 방향 Z (A 는 -Z 쪽, B 는 +Z 쪽)
-- 중력 · 공기 저항 · 회전에 따른 휨 (마그누스) · 대에 튈 때 회전이 속도를 바꾸는 것 · 네트 · 바닥
local Ball = {}

Ball.DT = 1 / 240

export type State = { p: Vector3, v: Vector3, w: Vector3 }
export type Phys = {
	L: number, W: number, TOP: number, NETH: number, R: number,
	G: number, K_D: number, K_M: number, E_TABLE: number, MU: number, SPIN_DECAY: number, E_FLOOR: number,
}

function Ball.copy(s: State): State
	return { p = s.p, v = s.v, w = s.w }
end

-- 날아가는 동안의 가속도
local function accel(v: Vector3, w: Vector3, C: Phys): Vector3
	return Vector3.new(0, -C.G, 0) - v * (C.K_D * v.Magnitude) + w:Cross(v) * C.K_M
end

-- 대 · 네트 · 바닥 없이 한 칸 (궤적 맞추기용)
function Ball.fly(s: State, C: Phys)
	local dt = Ball.DT
	local v = s.v + accel(s.v, s.w, C) * dt
	s.p += v * dt
	s.v = v
	s.w *= (1 - C.SPIN_DECAY * dt)
end

-- 표면에 튈 때: 미끄러지는 만큼 마찰이 속도와 회전을 서로 바꾼다
local function bounce(s: State, e: number, mu: number, R: number)
	local v, w = s.v, s.w
	local r = Vector3.new(0, -R, 0)
	local vyNew = -e * v.Y
	local u = v + w:Cross(r)
	local ut = Vector3.new(u.X, 0, u.Z)
	local dv = Vector3.zero
	local m = ut.Magnitude
	if m > 1e-6 then
		local jn = (1 + e) * math.abs(v.Y)
		local jt = math.min(mu * jn, m * 0.4) -- 0.4: 속이 빈 공이 구르기 시작하는 한계
		dv = -ut.Unit * jt
	end
	s.v = Vector3.new(v.X + dv.X, vyNew, v.Z + dv.Z)
	s.w = w + r:Cross(dv) * (1.5 / (R * R))
end

-- 한 칸. 부딪힌 것이 있으면 "table" (side "A"/"B") · "net" (걸림) · "cord" (네트 맞고 넘어감) · "floor"
function Ball.step(s: State, C: Phys): (string?, string?)
	local dt = Ball.DT
	local p0 = s.p
	local v = s.v + accel(s.v, s.w, C) * dt
	local p = p0 + v * dt
	s.v = v
	s.w *= (1 - C.SPIN_DECAY * dt)
	local ev, side = nil, nil
	-- 네트 (Z = 0 을 지날 때)
	if (p0.Z < 0) ~= (p.Z < 0) and math.abs(p.X) <= C.W / 2 + 0.5 then
		local top = C.TOP + C.NETH
		if p.Y - C.R < top and p.Y > C.TOP - 0.2 then
			local dir = p0.Z < 0 and 1 or -1
			if p.Y > top - C.R * 0.6 then
				-- 네트 맞고 넘어감 (힘이 빠지고 살짝 튄다)
				s.v = Vector3.new(v.X * 0.6, math.abs(v.Y) * 0.4 + 1.2, v.Z * 0.45)
				ev = "cord"
			else
				-- 네트에 걸림: 친 쪽으로 툭 떨어진다
				s.v = Vector3.new(v.X * 0.2, math.min(v.Y, 0) * 0.3, -dir * 0.8)
				p = Vector3.new(p.X, p.Y, -dir * 0.03)
				s.w *= 0.3
				ev = "net"
			end
		end
	end
	-- 대 윗면
	if not ev and s.v.Y < 0 and p.Y - C.R <= C.TOP and p0.Y - C.R >= C.TOP - 0.05 and math.abs(p.X) <= C.W / 2 and math.abs(p.Z) <= C.L / 2 then
		p = Vector3.new(p.X, C.TOP + C.R, p.Z)
		bounce(s, C.E_TABLE, C.MU, C.R)
		ev, side = "table", (p.Z < 0 and "A" or "B")
	end
	-- 바닥
	if not ev and s.v.Y < 0 and p.Y - C.R <= 0 then
		p = Vector3.new(p.X, C.R, p.Z)
		bounce(s, C.E_FLOOR, 0.4, C.R)
		ev = "floor"
	end
	s.p = p
	return ev, side
end

-- 출발 상태에서 t 초 뒤 (부딪힘 포함)
function Ball.advance(s: State, t: number, C: Phys)
	local n = math.floor(t / Ball.DT + 0.5)
	for _ = 1, n do
		Ball.step(s, C)
	end
end

-- 대 윗면 높이로 내려올 때까지 (대 · 네트 무시) 날려서 떨어지는 곳
local function landing(p0: Vector3, v: Vector3, w: Vector3, C: Phys): (Vector3?, number)
	local s: State = { p = p0, v = v, w = w }
	local t = 0
	for _ = 1, 2400 do
		Ball.fly(s, C)
		t += Ball.DT
		if s.v.Y < 0 and s.p.Y <= C.TOP + C.R then
			return s.p, t
		end
	end
	return nil, t
end

-- p0 에서 target (대 위 한 점) 에 T 초 쯤 걸려 떨어지는 처음 속도 (회전 w 포함)
function Ball.flyTo(p0: Vector3, target: Vector3, w: Vector3, T: number, C: Phys): Vector3
	local d = Vector3.new(target.X - p0.X, 0, target.Z - p0.Z)
	local v = d / T + Vector3.new(0, (C.TOP + C.R - p0.Y) / T + 0.5 * C.G * T, 0)
	for _ = 1, 10 do
		local land, t = landing(p0, v, w, C)
		if not land then
			break
		end
		local err = Vector3.new(target.X - land.X, 0, target.Z - land.Z)
		if err.Magnitude < 0.02 then
			break
		end
		v += err / math.max(0.15, t)
	end
	return v
end

-- 네트를 넘나 (대 · 네트 무시하고 날렸을 때 Z = 0 에서 높이)
function Ball.netClear(p0: Vector3, v: Vector3, w: Vector3, C: Phys): number
	local s: State = { p = p0, v = v, w = w }
	local side = p0.Z < 0
	for _ = 1, 2400 do
		Ball.fly(s, C)
		if (s.p.Z < 0) ~= side then
			return s.p.Y - (C.TOP + C.NETH + C.R)
		end
		if s.p.Y < 0 then
			break
		end
	end
	return -99
end

-- 랠리 공: target 에 떨어지게, 수평 속도 speed 쯤으로. 네트에 걸리면 조금씩 높게
function Ball.shot(p0: Vector3, target: Vector3, w: Vector3, speed: number, C: Phys, margin: number?): Vector3
	local dist = Vector3.new(target.X - p0.X, 0, target.Z - p0.Z).Magnitude
	local T = math.max(0.2, dist / speed)
	local v = Ball.flyTo(p0, target, w, T, C)
	for _ = 1, 10 do
		if Ball.netClear(p0, v, w, C) >= (margin or 0.15) then
			break
		end
		T *= 1.12
		v = Ball.flyTo(p0, target, w, T, C)
	end
	return v
end

-- 공 로봇이 주는 공: 진짜 로봇처럼 네트 위를 낮게 (margin ~ margin+0.3) 지나 target 에 떨어진다
--   느린 공도 달처럼 높이 뜨지 않게, 너무 높으면 비행 시간을 줄여 낮춘다
function Ball.feed(p0: Vector3, target: Vector3, w: Vector3, speed: number, C: Phys, margin: number): Vector3
	local dist = Vector3.new(target.X - p0.X, 0, target.Z - p0.Z).Magnitude
	local hi = math.max(0.2, dist / speed)
	local v = Ball.flyTo(p0, target, w, hi, C)
	local want = margin + 0.3
	if Ball.netClear(p0, v, w, C) <= want + 0.15 then
		return Ball.shot(p0, target, w, speed, C, margin)
	end
	local lo = 0.15
	for _ = 1, 18 do
		local mid = (lo + hi) / 2
		local vm = Ball.flyTo(p0, target, w, mid, C)
		if Ball.netClear(p0, vm, w, C) > want then
			hi, v = mid, vm
		else
			lo = mid
		end
	end
	return v
end

-- 처음부터 끝까지 (부딪힘 포함) 날려서 일어나는 일 목록 { kind, side, p, t }
function Ball.trace(s0: State, C: Phys, maxT: number, maxEvents: number?): { any }
	local s = Ball.copy(s0)
	local out = {}
	local t = 0
	while t < maxT do
		local ev, side = Ball.step(s, C)
		t += Ball.DT
		if ev then
			table.insert(out, { kind = ev, side = side, p = s.p, t = t })
			if #out >= (maxEvents or 4) or ev == "floor" then
				break
			end
		end
	end
	return out
end

-- 서브: 내 쪽에 한 번 튀고 target2 (상대 쪽) 에 떨어지게
-- 첫 바운드 깊이 × 빠르기를 성기게 훑어 가장 가까운 것을 고른 뒤, 옆 위치와 빠르기를 다듬는다
local function serveTry(p0: Vector3, p1: Vector3, T1: number, w: Vector3, C: Phys): (Vector3, Vector3?)
	local v = Ball.flyTo(p0, p1, w, T1, C)
	local evs = Ball.trace({ p = p0, v = v, w = w }, C, 4, 2)
	local e1, e2 = evs[1], evs[2]
	if e1 and e1.kind == "table" and e2 and e2.kind == "table" and e2.side ~= e1.side then
		return v, e2.p
	end
	return v, nil
end
function Ball.serve(p0: Vector3, target2: Vector3, w: Vector3, speed: number, C: Phys, pause: (() -> ())?): Vector3
	local sgn = p0.Z < 0 and -1 or 1
	local x1 = math.clamp(p0.X + (target2.X - p0.X) * 0.35, -C.W / 2 + 0.3, C.W / 2 - 0.3)
	local function score(land: Vector3?): number
		if not land then
			return math.huge
		end
		return Vector3.new(target2.X - land.X, 0, target2.Z - land.Z).Magnitude
	end
	-- 1) 첫 바운드 깊이 × 걸리는 시간 훑기 (서브 고유 빠르기에 가까운 것을 조금 더 쳐준다)
	local best, bestErr, bestFd, bestT = nil, math.huge, 0.5, 0.3
	local prefT = math.abs(p0.Z) / speed
	for _, fd in ipairs({ 0.25, 0.45, 0.65, 0.8 }) do
		for i = 0, 9 do
			local T1 = 0.04 * (20 ^ (i / 9)) -- 0.04 ~ 0.8 초
			local p1 = Vector3.new(x1, C.TOP, sgn * C.L / 2 * fd)
			local v, land = serveTry(p0, p1, T1, w, C)
			local e = score(land)
			local pen = 0.15 * math.abs(math.log(math.max(0.01, (T1 + 0.3) / (prefT * (1 - fd) + 0.3))))
			if e + pen < bestErr then
				best, bestErr, bestFd, bestT = v, e + pen, fd, T1
			end
		end
		if pause then
			pause() -- 서버가 한 프레임에 다 하지 않게 나눠서
		end
	end
	-- 2) 다듬기: 옆으로 빗나간 만큼 첫 바운드를 옮기고, 깊이가 모자라면 빠르게 · 넘치면 느리게
	local p1 = Vector3.new(x1, C.TOP, sgn * C.L / 2 * bestFd)
	local T1 = bestT
	local curErr = math.huge
	local step = 0.12
	for _ = 1, 12 do
		local v, land = serveTry(p0, p1, T1, w, C)
		local e = score(land)
		if e < curErr then
			curErr, best = e, v
		end
		if e < 0.12 then
			break
		end
		if land then
			p1 = Vector3.new(math.clamp(p1.X + (target2.X - land.X) * 0.8, -C.W / 2 + 0.3, C.W / 2 - 0.3), C.TOP, p1.Z)
			local short = math.abs(land.Z) < math.abs(target2.Z)
			T1 *= short and (1 - step) or (1 + step)
			step *= 0.7
		else
			T1 *= 1 + step * (math.random() < 0.5 and -1 or 1)
		end
		if pause then
			pause()
		end
	end
	return best or Ball.flyTo(p0, p1, w, T1, C)
end

return Ball
