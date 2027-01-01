-- 권왕: 싸움 판정 (서버). 사람과 적을 똑같이 '무인'으로 다룬다
-- 사람의 맞힘은 화면이 먼저 알려 주고(바로 반응하게), 서버가 거리·시간을 확인해 정한다
-- 적의 맞힘은 서버가 직접 정한다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Combat = {}

export type Act = {
	move: any,
	slot: any,
	seq: number,
	start: number,
	dur: number,
	speed: number,
	done: { [string]: boolean }, -- "맞힘번호:대상" 한 번씩만
	swung: { [number]: boolean },
	charge: number,
	bloom: boolean,
	enemy: boolean,
}

export type Fighter = {
	model: Model,
	root: BasePart,
	hum: Humanoid,
	player: Player?,
	npc: any?, -- 적이면 적 정보
	name: string,
	hp: number,
	maxHp: number,
	posture: number,
	postureMax: number,
	chi: number,
	style: string,
	act: Act?,
	stunUntil: number,
	brokenUntil: number,
	iframeUntil: number,
	guarding: boolean,
	guardStart: number,
	counterUntil: number,
	buffs: { [string]: number },
	lastHurtAt: number,
	lastSwingAt: number,
	cds: { [string]: number },
	stacks: { flow: number, petal: number, petalAt: number, charge: number },
	dead: boolean,
	combatUntil: number,
	dmgMult: number,
	skillMult: number,
	walk: number,
	lastAttacker: Fighter?,
	dashAt: number,
	dashUsed: number,
}

Combat.fighters = {} :: { [Model]: Fighter }
Combat.projectiles = {} :: { any }
local Push: RemoteEvent
local hooks: { [string]: any } = {}
-- 불타는 상대 (열화신권 연소)
local burning: { [any]: boolean } = {}

function Combat.init(push: RemoteEvent, h: { [string]: any })
	Push = push
	hooks = h
end

local function now(): number
	return os.clock()
end

-- 강호의 낮 (6시~18시): 일월신권이 해의 힘을 쓴다
local Lighting = game:GetService("Lighting")
local function isDay(): boolean
	local h = Lighting.ClockTime
	return h >= 6 and h < 18
end
Combat.isDay = isDay

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 1e-4 then
		return Vector3.new(0, 0, -1)
	end
	return f.Unit
end

function Combat.look(f: Fighter): Vector3
	return flat(f.root.CFrame.LookVector)
end

function Combat.styleOf(f: Fighter): any
	return Config.STYLE_BY_ID[f.style]
end

-- 비무대 위인지
function Combat.onRing(pos: Vector3): boolean
	local R = Config.RING
	return math.abs(pos.X - R.center.X) <= R.size / 2 and math.abs(pos.Z - R.center.Z) <= R.size / 2 and pos.Y > R.height - 1
end

-- 탈것: 타기 (탄 사람을 들어 올리고 빨라진다) / 내리기
function Combat.mount(f: Fighter, id: string)
	local m = Config.MOUNT_BY_ID[id]
	if not m or not f.hum then
		return
	end
	local fa = f :: any
	if not fa.mountMult then
		fa.baseHip = f.hum.HipHeight
	end
	fa.mountMult = m.speed
	f.hum.HipHeight = (fa.baseHip or f.hum.HipHeight) + (Config.MOUNT_HIP[m.kind] or 2)
	f.model:SetAttribute("Mount", id)
end
function Combat.dismount(f: Fighter)
	local fa = f :: any
	if not fa.mountMult then
		return
	end
	fa.mountMult = nil
	if f.hum and fa.baseHip then
		f.hum.HipHeight = fa.baseHip
	end
	f.model:SetAttribute("Mount", nil)
end

-- 서로 때릴 수 있는 사이인지
function Combat.hostile(a: Fighter, b: Fighter): boolean
	if a == b or a.dead or b.dead then
		return false
	end
	if a.player and b.player then
		-- 3.4.1판: 메인 월드의 들판 PvP를 되살린다. 안전한 곳 밖에서는 사람끼리도 싸운다 (PvP를 끈 사람은 빼고 끄려면 사람에게 한 번 쓰러져야)
		if not Config.BATTLE_MODE then
			if Config.inSafe(a.root.Position) or Config.inSafe(b.root.Position) then
				return false
			end
			return a.model:GetAttribute("PvpOff") ~= true and b.model:GetAttribute("PvpOff") ~= true
		end
		-- 3.3.1판: 둘 다 싸움터에 있어야 (대기실에서는 싸우지 않는다)
		if a.model:GetAttribute("InArena") ~= true or b.model:GetAttribute("InArena") ~= true then
			return false
		end
		local t = now()
		return t >= ((a :: any).battleShield or 0) and t >= ((b :: any).battleShield or 0)
	end
	if not a.player and not b.player then
		return false
	end
	return true
end

function Combat.register(model: Model, info: any): Fighter
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local f: Fighter = {
		model = model,
		root = root,
		hum = hum,
		player = info.player,
		npc = info.npc,
		name = info.name or model.Name,
		hp = info.hp,
		maxHp = info.hp,
		posture = 0,
		postureMax = info.postureMax or Config.POSTURE_MAX,
		chi = 0,
		style = info.style or "",
		act = nil,
		stunUntil = 0,
		brokenUntil = 0,
		iframeUntil = 0,
		guarding = false,
		guardStart = 0,
		counterUntil = 0,
		buffs = {},
		lastHurtAt = 0,
		lastSwingAt = -10,
		cds = {},
		stacks = { flow = 0, petal = 0, petalAt = 0, charge = 0 },
		dead = false,
		combatUntil = 0,
		dmgMult = info.dmgMult or 1,
		skillMult = info.skillMult or 1,
		walk = info.walk or Config.WALK_SPEED,
		lastAttacker = nil,
		dashAt = 0,
		dashUsed = 0,
	}
	Combat.fighters[model] = f
	Combat.sync(f)
	return f
end

function Combat.unregister(model: Model)
	Combat.fighters[model] = nil
end

-- 화면이 읽는 값 (모델 속성)
function Combat.sync(f: Fighter)
	local m = f.model
	m:SetAttribute("Hp", math.max(0, math.floor(f.hp + 0.5)))
	m:SetAttribute("MaxHp", f.maxHp)
	m:SetAttribute("Posture", math.floor(f.posture + 0.5))
	m:SetAttribute("PostureMax", f.postureMax)
	m:SetAttribute("Chi", math.floor(f.chi))
	m:SetAttribute("Style", f.style)
	m:SetAttribute("Guard", f.guarding)
	m:SetAttribute("Flow", f.stacks.flow)
	m:SetAttribute("Petal", f.stacks.petal)
	m:SetAttribute("Charge", f.stacks.charge)
	m:SetAttribute("Dead", f.dead)
end

function Combat.stunned(f: Fighter): boolean
	return now() < f.stunUntil or f.dead
end

-- 2.7.7판: 사람이 기술(E·R·G·X)을 쓰는 동안은 맞아도 끊기지 않는다 (피해는 받는다).
-- 전엔 기술을 쓰다 맞거나 격돌이 나면 동작이 끊겨, 내공만 쓰고 장풍·맞힘이 사라지곤 했다
local SKILL_SLOT = { E = true, R = true, G = true, X = true }
local function castingSkill(f: Fighter): boolean
	local act = f.act
	return f.player ~= nil and act ~= nil and SKILL_SLOT[act.slot] == true and now() < act.start + act.dur
end
Combat.castingSkill = castingSkill

-- 지금 무엇에도 밀리지 않는지 (기술의 armor, 철포삼, 금강체, 사람이 쓰는 기술)
local function armored(f: Fighter): boolean
	local t = now()
	if castingSkill(f) then
		return true
	end
	if (f.buffs.ironshirt or 0) > t or (f.buffs.giant or 0) > t then
		return true
	end
	local act = f.act
	if act and t < act.start + act.dur then
		if act.move.armor then
			return true
		end
		local style = Combat.styleOf(f)
		if style and style.armorWhileAttacking and not act.enemy then
			return true
		end
	end
	return false
end

-- 받는 피해 배율
local function defense(f: Fighter): number
	local t = now()
	local m = 1
	if (f.buffs.ironshirt or 0) > t then
		m *= 0.5
	end
	if (f.buffs.giant or 0) > t then
		m *= 0.5
	end
	-- 3.100판 극 거신권 · 거신화: 받는 피해 ×0.75
	if ((f :: any).giantFormUntil or 0) > os.clock() then
		local gs = Combat.styleOf(f)
		m *= (gs and gs.giantForm and gs.giantForm.def) or 0.75
	end
	-- 3.84판 만물상 철갑환
	if ((f :: any).shopDefUntil or 0) > os.clock() then
		m *= Config.SHOP_BUFF.def
	end
	local style = Combat.styleOf(f)
	local act = f.act
	if style and style.armorWhileAttacking and act and t < act.start + act.dur then
		m *= style.armorWhileAttacking
	end
	-- 진 금강불괴: 늘 덜 아프다
	if style and style.hurtTaken then
		m *= style.hurtTaken
	end
	-- 심법: 금강호체공
	m *= 1 - ((f :: any).mDef or 0)
	return m
end

local function interrupt(f: Fighter)
	if f.act and not castingSkill(f) then
		f.act = nil
		Push:FireAllClients("interrupt", f.model)
	end
end

-- 안전 지대 (마을, 사부의 자리)
local function inSafe(pos: Vector3): boolean
	return Config.inSafe(pos)
end

local function knock(f: Fighter, vel: Vector3, stun: number)
	if f.player then
		Push:FireClient(f.player, "knock", vel, stun)
	elseif f.root and f.root.Parent and not f.root.Anchored then
		f.root.AssemblyLinearVelocity = vel
	end
end

-- 흘리기: 친 쪽은 헛힘에 앞으로 지나쳐 옆으로 흘러가고 흘린 쪽은 반대로 살짝 비켜선다
local function redirect(tgt: Fighter, att: Fighter): number
	local right = tgt.root.CFrame.RightVector
	local rel = att.root.Position - tgt.root.Position
	local side = right:Dot(rel) >= 0 and 1 or -1
	local attLook = att.root.CFrame.LookVector
	knock(att, Vector3.new(attLook.X, 0, attLook.Z) * 18 + Vector3.new(right.X, 0, right.Z) * side * 16, 0)
	knock(tgt, -Vector3.new(right.X, 0, right.Z) * side * 7, 0)
	return side
end

function Combat.stun(f: Fighter, dur: number)
	f.stunUntil = math.max(f.stunUntil, now() + dur)
	interrupt(f)
	f.guarding = false
end

local function addChi(f: Fighter, amount: number)
	if f.player then
		f.chi = math.clamp(f.chi + amount, 0, (f :: any).chiMax or Config.CHI_MAX)
	end
end

local function addPosture(f: Fighter, amount: number): boolean
	-- 사람은 균형이 쉽게 무너지지 않는다 (사자후 같은 막기 깨기는 그대로)
	if f.player and amount < f.postureMax then
		amount *= Config.PLAYER_POSTURE_TAKEN
	end
	f.posture += amount
	f.lastHurtAt = now()
	if f.posture >= f.postureMax then
		-- 파훼
		f.posture = f.postureMax
		f.brokenUntil = now() + Config.BREAK_STUN
		Combat.stun(f, Config.BREAK_STUN)
		Push:FireAllClients("broken", f.model, Config.BREAK_STUN)
		return true
	end
	return false
end

-- 막기를 깨부순다 (사자후): 균형을 가득 채워 파훼
function Combat.breakGuard(f: Fighter)
	if f.dead then
		return
	end
	f.guarding = false
	addPosture(f, f.postureMax)
end

function Combat.kill(f: Fighter, by: Fighter?)
	if f.dead then
		return
	end
	-- 수련 목인은 쓰러지지 않는다 (다시 가득 찬다)
	-- 시험의 사부 (흘리기·버티기)도 쓰러지지 않는다
	if f.npc and ((f.npc :: any).dummy or (f :: any).trialImmortal) then
		f.hp = f.maxHp
		Combat.sync(f)
		return
	end
	-- 3.99.68판 극 불사조권 · 열반: 쓰러지는 순간 한 번 잿더미에서 되살아난다 (cd 초에 한 번, 배틀그라운드 제외)
	do
		local pst = f.player and Combat.styleOf(f)
		local RV = pst and (pst :: any).phoenixRevive
		local fa = f :: any
		if RV and not Config.BATTLE_MODE and now() >= (fa.phoenixReadyAt or 0) then
			fa.phoenixReadyAt = now() + RV.cd
			f.hp = math.max(1, f.maxHp * RV.hp)
			f.iframeUntil = math.max(f.iframeUntil, now() + RV.iframes)
			f.act = nil
			Combat.sync(f)
			local at = f.root.Position
			Push:FireAllClients("skillfx", { kind = "forgeStep", vfx = "phRebirth", m = f.model, at = at, radius = RV.radius, style = pst.id })
			task.delay(0.35, function()
				if f.dead then
					return
				end
				for _, o in pairs(Combat.fighters) do
					if o ~= f and not o.dead and Combat.hostile(f, o) and (o.root.Position - at).Magnitude <= RV.radius then
						Combat.applyHit(f, o, RV.hit, { chain = true, isSkill = true, unblockable = true, move = { name = "열반" } })
					end
				end
			end)
			return
		end
	end
	Combat.dismount(f)
	f.dead = true
	f.hp = 0
	f.act = nil
	f.guarding = false
	Combat.sync(f)
	Push:FireAllClients("ko", f.model, by and by.model or nil)
	-- 무쌍신권: 쓰러뜨릴 때마다 숨이 돌아온다
	local bStyle = by and Combat.styleOf(by)
	if by and bStyle and bStyle.killHeal and by.player and not by.dead then
		by.hp = math.min(by.maxHp, by.hp + by.maxHp * bStyle.killHeal)
		by.chi = math.min((by :: any).chiMax or Config.CHI_MAX, by.chi + 20)
		Combat.sync(by)
	end
	-- 2.0판 진 열화 업화: 불타던 적이 쓰러지면 그 자리에서 터져 둘레를 태운다
	local fb = f :: any
	local burner = fb.burnBy
	if burner and (fb.burnUntil or 0) > now() and not burner.dead then
		local bs = Combat.styleOf(burner)
		local bb = bs and bs.burnBurst
		if bb then
			local at = f.root.Position
			Push:FireAllClients("skillfx", { kind = "ignite", at = at, radius = bb.radius, style = burner.style })
			task.defer(function()
				for _, other in pairs(Combat.fighters) do
					if other ~= f and Combat.hostile(burner, other) and not other.dead and (other.root.Position - at).Magnitude <= bb.radius then
						Combat.applyHit(burner, other, { dmg = bb.dmg, posture = bb.posture, stun = 0.5, kb = 26, up = 10 }, { chain = true, isSkill = true, move = { name = "업화 폭렬" } })
					end
				end
			end)
		end
	end
	if hooks.onKill then
		hooks.onKill(f, by)
	end
end

-- 3.3판 배틀그라운드: 사람이 받는 피해를 눌러 담고 (기술 크기의 거듭제곱), 한 대·1초 상한을 둔다
-- 3.99.55판 천공 투기장 레이드: 누구나 함께 잡을 수 있게
--   · 사람이 레이드 보스를 칠 때: 내 공격 배율 (전투력) 을 로그로 눌러 센 사람과 약한 사람의 피해 차이를 줄인다
--     (배율 m 대신 1 + ln(1 + m). 배율 1 → 1.7, 100 → 5.6, 100만 → 14.8) · 경지 차이로 깎이던 피해도 빼고 본다
--   · 레이드 보스가 사람을 칠 때: 그 사람 최대 체력의 몇 % 로 친다 (약한 사람도 몇 대는 버티고, 센 사람도 맞으면 아프다)
local function raidShape(att: Fighter, tgt: Fighter, d: number, hit: any, isSkill: boolean?, gapMul: number): number
	local R = Config.RAID
	if (tgt :: any).raid and att.player then
		local m = math.max(1, att.dmgMult or 1) * ((isSkill and att.skillMult) or 1)
		return d / (m * math.max(0.05, gapMul)) * (1 + math.log(1 + m)) * R.logK
	end
	if (att :: any).raid and tgt.player and tgt.maxHp > 0 then
		return tgt.maxHp * math.clamp((hit.dmg or 0) / R.hitRef, R.hitMin, R.hitMax)
	end
	return d
end
local function battleShape(att: Fighter, tgt: Fighter, d: number, move: any?): number
	if not Config.BATTLE_MODE or not tgt.player or d <= 0 then
		return d
	end
	local B = Config.BATTLE
	-- 그 권법의 연타 한 대를 ref로 (권법마다 기본 피해 크기가 다르다)
	local ast = Combat.styleOf(att)
	local n = d * B.ref / Config.battleScale(ast)
	-- 3.90판: 권법끼리 맞추는 배율 (잘게 많이 치는 권법은 낮게, 크게 드물게 치는 권법은 높게)
	-- 한 대 상한을 먼저 걸고 배율을 곱한다 (크게 치는 권법이 상한에 잘려 손해 보지 않게). 배율이 1을 넘어도 한 대는 hitCap × 1.3 까지
	local v = math.min(B.dmgK * n ^ B.dmgPow, B.hitCap) * Config.battleBalance(ast)
	v = math.min(v, B.hitCap * 1.3)
	local t = now()
	local ft = tgt :: any
	if t - (ft.bWinAt or 0) >= 1 then
		ft.bWinAt = t
		ft.bWinSum = 0
	end
	v = math.max(0, math.min(v, B.secCap - (ft.bWinSum or 0)))
	-- 3.89판: 오의 · 초 오의 한 번이 한 사람에게 넣는 피해는 체력의 ultCap 비율까지 (한 번 쓰고 끝나지 않게)
	local mid = move and type(move.id) == "string" and move.id or ""
	local tail = string.match(mid, "([GX])%d*$") -- ykG2 처럼 둘째 오의도
	local capFrac = tail and B.ultCap and B.ultCap[tail]
	if capFrac then
		ft.bUlt = ft.bUlt or {}
		local u = ft.bUlt[att]
		if not u or u.id ~= mid or t - u.at > 6 then
			u = { id = mid, at = t, sum = 0 }
			ft.bUlt[att] = u
		end
		v = math.max(0, math.min(v, capFrac * B.hp - u.sum))
		u.sum += v
	end
	ft.bWinSum = (ft.bWinSum or 0) + v
	return v
end
Combat.battleShape = battleShape

-- 피해 숫자 (공격자 쪽 배율)
local function damageOf(att: Fighter, hit: any, move: any, isSkill: boolean, act: Act?): number
	local d = hit.dmg * att.dmgMult
	-- 금강 법신: 거인이 된 동안 모든 주먹이 1.6배
	if (att.buffs.giant or 0) > now() then
		d *= 1.6
	end
	if isSkill then
		d *= att.skillMult
	end
	-- 3.99.56판 무간귀왕권: 지옥 안에서는 모든 피해 ×hellBoost
	local hb = Combat.styleOf(att)
	if hb and hb.hellBoost and Config.inHell(att.root.Position) then
		d *= hb.hellBoost
	end
	-- 3.84판 만물상 폭혈단
	if ((att :: any).shopDmgUntil or 0) > os.clock() then
		d *= Config.SHOP_BUFF.dmg
	end
	-- 1.9판 초·혈마 피의 계약: 체력이 깎일수록 더 깊이 벤다
	local pact = Combat.styleOf(att)
	if pact and pact.bloodPact and att.maxHp > 0 then
		d *= 1 + pact.bloodPact * (1 - math.clamp(att.hp / att.maxHp, 0, 1))
	end
	if act and act.charge > 0 and move.chargeMult then
		local style = Combat.styleOf(att)
		local k = math.clamp(act.charge / (style and style.charge or 1.5), 0, 1)
		d *= 1 + (move.chargeMult - 1) * k
	end
	return d
end

-- 1.9판 진 금강불괴: 맞은 횟수가 쌓이면 몸에서 진동이 터져 둘레를 날린다
local function hurtPulse(tgt: Fighter, style: any)
	local hp = style and style.hurtPulse
	if not hp or tgt.dead then
		return
	end
	local ft = tgt :: any
	ft.hurtN = (ft.hurtN or 0) + 1
	tgt.model:SetAttribute("HurtN", ft.hurtN)
	if ft.hurtN < hp.every then
		return
	end
	ft.hurtN = 0
	tgt.model:SetAttribute("HurtN", 0)
	local at = tgt.root.Position
	Push:FireAllClients("skillfx", { kind = "vajraQuake", m = tgt.model, at = at, radius = hp.radius, style = tgt.style })
	task.defer(function()
		for _, other in pairs(Combat.fighters) do
			if Combat.hostile(tgt, other) and not other.dead and (other.root.Position - at).Magnitude <= hp.radius then
				Combat.applyHit(tgt, other, { dmg = hp.dmg, posture = hp.posture, stun = hp.stun, kb = hp.kb, up = hp.up }, { chain = true, isSkill = true, move = { name = hp.name } })
			end
		end
	end)
end

------------------------------------------------------------------------
-- 한 번 맞히기. kind를 돌려준다: hit / block / deflect / guardbreak / clash / dodge / counter / miss
-- opt = { move, act, isSkill, unblockable, slotKey, chain }
------------------------------------------------------------------------
function Combat.applyHit(att: Fighter, tgt: Fighter, hit: any, opt: any): string
	-- 배틀그라운드: 일어난 뒤의 보호는 먼저 때리면 풀린다
	if Config.BATTLE_MODE and att.player and ((att :: any).battleShield or 0) > 0 then
		(att :: any).battleShield = 0
		att.model:SetAttribute("BattleShield", nil)
	end
	if not Combat.hostile(att, tgt) then
		return "miss"
	end
	-- 3.101판 극 멸신권 · 멸신화: 모든 공격을 막을 수 없다
	if ((att :: any).slayFormUntil or 0) > os.clock() and not (opt or {}).unblockable then
		opt = table.clone(opt or {})
		opt.unblockable = true
	end
	local t = now()
	if t < tgt.iframeUntil then
		-- 見切り: 맞기 직전에 대시로 피했다 → 상대가 잠깐 굳고 곧바로 클릭하면 반격
		local fa = tgt :: any
		if tgt.player and t - tgt.dashAt < 0.4 and t - (fa.pdodgeAt or 0) > 0.6 then
			fa.pdodgeAt = t
			fa.deflectAt = t
			att.stunUntil = math.max(att.stunUntil, t + 0.45)
			interrupt(att)
			Push:FireAllClients("pdodge", { m = tgt.model, a = att.model })
		else
			Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "dodge", pos = tgt.root.Position })
		end
		return "dodge"
	end
	local move = opt.move or {}
	local toAtt = flat(att.root.Position - tgt.root.Position)
	local facing = Combat.look(tgt):Dot(toAtt)
	local pos = tgt.root.Position:Lerp(att.root.Position, 0.35) + Vector3.new(0, 1, 0)
	att.combatUntil = t + Config.COMBAT_TAG
	tgt.combatUntil = t + Config.COMBAT_TAG
	tgt.lastAttacker = att

	-- 전투력 차이: 훨씬 약한 적의 공격은 덜 아프거나, 끄떡없거나, 호신강기에 튕겨 나간다 (붉은 공격도)
	local gapMul, steady = 1, false
	-- 3.19.6판 흘리기 사범의 공격: 호신강기로 튕기지 않는다 (흘리기 연습이 되게)
	local practice = att.npc and att.model:GetAttribute("Practice") == true
	if att.npc and tgt.player and not practice then
		local pa, pt = (att :: any).power or 100, (tgt :: any).power or 100
		local immune
		gapMul, steady, immune = Config.powerGap(pt / math.max(1, pa), att.model:GetAttribute("Boss") == true)
		if immune then
			att.stunUntil = math.max(att.stunUntil, t + 0.45)
			interrupt(att)
			knock(att, toAtt * 22 + Vector3.new(0, 8, 0), 0.45)
			Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "aura", pos = pos })
			return "immune"
		end
	end

	-- 격돌: 상대도 같은 순간 나를 향해 휘둘렀다
	if not opt.chain and not opt.proj and math.abs(tgt.lastSwingAt - t) <= Config.CLASH_WINDOW and facing > 0.5 and tgt.act and not move.aoe and not castingSkill(att) and not castingSkill(tgt) then
		-- 둘 다 서로 반대쪽으로 튕겨 난다
		knock(att, toAtt * 18 + Vector3.new(0, 6, 0), 0.3)
		knock(tgt, -toAtt * 18 + Vector3.new(0, 6, 0), 0.3)
		addPosture(att, 10)
		addPosture(tgt, 10)
		interrupt(att)
		interrupt(tgt)
		att.stunUntil = math.max(att.stunUntil, t + 0.3)
		tgt.stunUntil = math.max(tgt.stunUntil, t + 0.3)
		Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "clash", pos = pos })
		return "clash"
	end

	-- 만류귀종: 잠깐 모든 공격을 저절로 흘려 되받아친다 (막을 수 없는 공격도)
	local ta = tgt :: any
	if t < (ta.reflectUntil or 0) and not opt.chain then
		att.stunUntil = math.max(att.stunUntil, t + 0.6)
		interrupt(att)
		local side = redirect(tgt, att)
		Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "deflect", pos = pos, counter = true, side = side })
		local rh = ta.reflectHit
		if rh then
			task.defer(function()
				if not tgt.dead and not att.dead then
					Combat.applyHit(tgt, att, rh, { move = { name = "되흘림" }, isSkill = true, chain = true })
				end
			end)
		end
		return "counter"
	end

	local tStyle = Combat.styleOf(tgt)
	-- 취권: 비틀거려 저절로 피한다
	if tStyle and tStyle.dodgeChance and not opt.unblockable then
		local chance = 0
		if (tgt.buffs.sway or 0) > t then
			chance = 0.6
		elseif tgt.act or tgt.root.AssemblyLinearVelocity.Magnitude > 4 then
			chance = tStyle.dodgeChance
		end
		if chance > 0 and math.random() < chance then
			Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "dodge", pos = pos, drunk = true })
			if (tgt.buffs.sway or 0) > t then
				-- 취보 중엔 피하면서 되받아친다
				task.defer(function()
					Combat.applyHit(tgt, att, { dmg = 6, posture = 10, stun = 0.4, kb = 10 }, { chain = true })
				end)
			end
			return "dodge"
		end
	end

	-- 태허 유수회선: 받아넘기고 되받아친다
	if t < tgt.counterUntil and not opt.unblockable and facing > -0.2 then
		tgt.counterUntil = 0
		addPosture(att, (hit.posture or 10) * Config.DEFLECT_POSTURE)
		att.stunUntil = math.max(att.stunUntil, t + Config.DEFLECT_STAGGER)
		interrupt(att)
		tgt.stacks.flow = math.min(3, tgt.stacks.flow + 1)
		local side = redirect(tgt, att)
		Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "deflect", pos = pos, counter = true, side = side })
		;(tgt :: any).deflectAt = now()
		local style = Combat.styleOf(tgt)
		-- 3.19판: 받아칠 자세를 연 기술 (E·G 어느 것이든)의 되받아치기. 없으면 예전처럼 E의 것
		local cm = (tgt :: any).counterMove
		local ch = (cm and cm.counterHit) or (style and style.skills.E.counterHit)
		;(tgt :: any).counterMove = nil
		if ch then
			Push:FireAllClients("act", { m = tgt.model, style = tgt.style, pose = ch.pose, dur = 0.5, seq = -1 })
			-- 상대 앞으로 미끄러져 (tp) 친다
			-- 너무 먼 상대 (장풍을 쏜 상대)에게는 되받아치지 않는다 (흘리기와 역류만)
			local close = att.root.Parent ~= nil and (att.root.Position - tgt.root.Position).Magnitude <= 30
			if ch.tp and close then
				local dir = flat(tgt.root.Position - att.root.Position)
				local at = att.root.Position + dir * 3.2
				local cf = CFrame.lookAt(at, Vector3.new(att.root.Position.X, at.Y, att.root.Position.Z))
				if tgt.player and tgt.player.Character then
					tgt.player.Character:PivotTo(cf)
				else
					tgt.root.CFrame = cf
				end
				Push:FireAllClients("skillfx", { kind = "counterFlash", m = tgt.model, t = att.model, style = tgt.style })
			end
			for k = 0, (close and (ch.strikes or 1) or 0) - 1 do
				task.delay(0.12 + k * 0.14, function()
					if not tgt.dead and not att.dead then
						Combat.applyHit(tgt, att, ch.hit, { move = { name = "되받아치기" }, isSkill = true, chain = true })
					end
				end)
			end
			-- 역류가 둘레로 터진다
			if ch.burst then
				task.delay(0.12 + (ch.strikes or 1) * 0.14, function()
					if tgt.dead then
						return
					end
					local at = tgt.root.Position
					Push:FireAllClients("skillfx", { kind = "counterBurst", at = at, radius = ch.burstRadius or 14, style = tgt.style })
					for _, other in pairs(Combat.fighters) do
						if Combat.hostile(tgt, other) and not other.dead and (other.root.Position - at).Magnitude <= (ch.burstRadius or 14) then
							Combat.applyHit(tgt, other, ch.burst, { move = { name = "역류" }, isSkill = true, chain = true })
						end
					end
				end)
			end
		end
		Combat.sync(tgt)
		return "counter"
	end

	local postureDmg = (hit.posture or 0)
	local aStyle0 = Combat.styleOf(att)
	if aStyle0 and aStyle0.postureMult then
		postureDmg *= aStyle0.postureMult
	end
	-- 막기·흘리기 (앞에서 온 것만, 막을 수 없는 공격은 안 된다)
	if tgt.guarding and facing > 0.2 and not opt.unblockable and not opt.chain then
		local window = (tStyle and tStyle.deflect or Config.DEFLECT_WINDOW) * ((tgt :: any).deflectMul or 1) + 0.06 -- 0.06 = 통신 늦음 여유
		-- 3.82판: 적의 흘리기는 짧게 (막 잡은 막기에 흘려지는 일이 너무 잦았다). 통신 여유도 사람만
		if tgt.npc then
			window = (tStyle and tStyle.deflect or Config.DEFLECT_WINDOW) * ((tgt :: any).deflectMul or 1) * (Config.ENEMY_DEFLECT_MUL or 1)
		end
		if t - tgt.guardStart <= window then
			-- 흘리기 성공
			local broke = addPosture(att, postureDmg * Config.DEFLECT_POSTURE + 6)
			if not broke then
				att.stunUntil = math.max(att.stunUntil, t + Config.DEFLECT_STAGGER)
				interrupt(att)
			end
			tgt.posture = math.max(0, tgt.posture - 6)
			addChi(tgt, Config.CHI_ON_DEFLECT)
			if tStyle and tStyle.id == "taeheo" then
				tgt.stacks.flow = math.min(3, tgt.stacks.flow + 1)
			end
			Combat.sync(tgt)
			Combat.sync(att)
			local side = redirect(tgt, att)
			Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = "deflect", pos = pos, side = side })
			;(tgt :: any).deflectAt = now()
			-- 1.9판 진 태허: 흘려 낸 힘이 물결이 되어 둘레로 터진다
			local dw = tStyle and tStyle.deflectWave
			if dw and t - ((tgt :: any).waveAt or 0) > 0.35 then
				(tgt :: any).waveAt = t
				local at = tgt.root.Position
				Push:FireAllClients("skillfx", { kind = "flowWave", m = tgt.model, at = at, radius = dw.radius, style = tgt.style })
				task.defer(function()
					for _, other in pairs(Combat.fighters) do
						if Combat.hostile(tgt, other) and not other.dead and (other.root.Position - at).Magnitude <= dw.radius then
							Combat.applyHit(tgt, other, { dmg = dw.dmg, posture = dw.posture, stun = dw.stun, kb = dw.kb, up = dw.up }, { chain = true, isSkill = true, move = { name = "역류" } })
						end
					end
				end)
			end
			-- 3.19판 역류반격권: 흘려 내면 저절로 되받아친다
			local dc = tStyle and tStyle.deflectCounter
			-- 가까이 들어온 상대에게만 (멀리서 쏜 장풍은 흘리기만)
			if dc and not opt.proj and (att.root.Position - tgt.root.Position).Magnitude <= 12 then
				Push:FireAllClients("act", { m = tgt.model, style = tgt.style, pose = dc.pose, dur = 0.45, seq = -1 })
				task.delay(0.1, function()
					if not tgt.dead and not att.dead then
						Combat.applyHit(tgt, att, dc.hit, { move = { name = "역류" }, chain = true })
					end
				end)
			end
			if hooks.onDeflect then
				hooks.onDeflect(tgt, att)
			end
			return "deflect"
		end
		-- 그냥 막기 (만취한 권법은 막지 못하고 그대로 맞는다)
	end
	-- 3.19.6판 흘리기 사범 (반격 코너): 흘리기 말고는 아무 일도 없다. 막으면 막힌 것만, 맞으면 "맞음"만 보인다 (피해·경직·균형·밀림 없음)
	if practice then
		local blocked = tgt.guarding and facing > 0.2 and not opt.unblockable and not opt.chain
		Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = blocked and "block" or "practice", pos = pos, dmg = 0, red = opt.unblockable == true })
		return blocked and "block" or "practice"
	end
	if tgt.guarding and facing > 0.2 and not opt.unblockable and not opt.chain and not (tStyle and tStyle.noBlock) then
		local d = damageOf(att, hit, move, opt.isSkill, opt.act) * Config.BLOCK_DAMAGE * (tStyle and tStyle.weakBlock or 1) * defense(tgt) * gapMul
		d = battleShape(att, tgt, d, move)
		if (att :: any).raid or (tgt :: any).raid then
			d = raidShape(att, tgt, d / Config.BLOCK_DAMAGE, hit, opt.isSkill, gapMul) * Config.BLOCK_DAMAGE
		end
		tgt.hp -= d
		tgt.lastHurtAt = now() -- 3.102.46판: 체력이 깎이면 회복을 멈춘다 (예전엔 균형 피해 때만 기록돼, 버티는 보스는 맞으면서 찼다)
		local broke = (not steady) and addPosture(tgt, postureDmg * Config.BLOCK_POSTURE)
		if not steady then
			knock(tgt, -toAtt * math.min(20, (hit.kb or 0) * 0.4 + 4), 0)
		end
		if tgt.maxHp > 0 then
			addChi(tgt, math.min(Config.CHI_HURT.max, Config.CHI_HURT.full * d / tgt.maxHp))
		end
		Combat.sync(tgt)
		Push:FireAllClients("hit", { a = att.model, t = tgt.model, kind = broke and "guardbreak" or "block", pos = pos, dmg = d })
		if tgt.hp <= 0 then
			Combat.kill(tgt, att)
		else
			hurtPulse(tgt, tStyle)
		end
		return broke and "guardbreak" or "block"
	end

	-- 맞았다
	local d = damageOf(att, hit, move, opt.isSkill, opt.act) * defense(tgt) * gapMul
	-- 3.101판 극 멸신권 · 신살: 보스에게 더 아프다 (멸신화 동안 더)
	local slSt = Combat.styleOf(att)
	if slSt and slSt.slayer and tgt.model:GetAttribute("Boss") == true then
		d *= (((att :: any).slayFormUntil or 0) > os.clock()) and slSt.slayer.formBoss or slSt.slayer.boss
	end
	local crit = false
	local aStyle = Combat.styleOf(att)
	if aStyle and aStyle.backstab and facing < -0.3 then
		d *= aStyle.backstab
		crit = true
	end
	-- 일월: 낮에는 해의 주먹 (주는 피해 증가), 밤에는 달의 몸 (받는 피해 감소)
	if aStyle and aStyle.sunMoon and isDay() then
		d *= aStyle.sunMoon.day
	end
	if tStyle and tStyle.sunMoon and not isDay() then
		d *= tStyle.sunMoon.night
	end
	-- 무쌍신권: 사람을 상대로 더 세다
	if aStyle and aStyle.pvpDmg and tgt.player and att.player then
		d *= aStyle.pvpDmg
	end
	if opt.teleport then
		crit = true
	end
	-- 카운터: 적이 휘두르려고 멈칫한 사이에 먼저 꽂으면 1.5배, 그 공격이 끊긴다
	local counterHit = false
	if tgt.npc and tgt.act and tgt.act.move and t < tgt.act.start + (tgt.act.move.windup or 0) then
		d *= 1.5
		crit = true
		counterHit = true
		interrupt(tgt)
	end
	local wasBroken = t < tgt.brokenUntil
	if wasBroken then
		d *= Config.BROKEN_MULT
		tgt.brokenUntil = 0
		tgt.posture = 0
		crit = true
	end
	d = battleShape(att, tgt, d, move)
	-- 3.83판 초반 보호: 처음 삶의 낮은 경지는 졸병 피해를 덜 받는다
	if att.npc and tgt.player and att.model:GetAttribute("Boss") ~= true then
		d *= Config.earlyShield((tgt :: any).realmIdx, (tgt :: any).rebirth)
	end
	-- 3.98판: 보스 한 방은 내 최대 체력의 BOSS_HIT_CAP 까지 (천상 · 지옥 보스가 한 방에 쓰러뜨리면서 잡는 데 1분이 넘게 걸렸다)
	if att.npc and tgt.player and att.model:GetAttribute("Boss") == true and tgt.maxHp > 0 then
		d = math.min(d, tgt.maxHp * Config.BOSS_HIT_CAP)
	end
	if (att :: any).raid or (tgt :: any).raid then
		d = raidShape(att, tgt, d, hit, opt.isSkill, gapMul)
	end
	tgt.hp -= d
	tgt.lastHurtAt = now() -- 3.102.46판: 위와 같다
	if tgt.player then
		Combat.dismount(tgt)
	end
	-- 흡혈 (혈마신수)
	-- 한 대에도, 1초에도 되찾는 양에 한도가 있다
	local function steal(amount: number, secCap: number)
		local a = att :: any
		if t - (a.stealAt or 0) >= 1 then
			a.stealAt = t
			a.stealSum = 0
		end
		local room = math.max(0, att.maxHp * secCap - (a.stealSum or 0))
		local heal = math.min(amount, att.maxHp * Config.LIFESTEAL_HIT_CAP, room)
		a.stealSum = (a.stealSum or 0) + heal
		att.hp = math.min(att.maxHp, att.hp + heal)
	end
	if aStyle and aStyle.lifesteal and att.player and not att.dead then
		steal(d * aStyle.lifesteal * ((att.buffs.frenzy or 0) > t and Config.LIFESTEAL_FRENZY or 1), aStyle.id == "hyeolma2" and 0.05 or Config.LIFESTEAL_SEC_CAP)
		att.model:SetAttribute("Hp", math.floor(att.hp + 0.5))
	end
	-- 심법: 혈기공 (모든 권법에서 조금씩)
	local mSteal = (att :: any).mSteal or 0
	if mSteal > 0 and att.player and not att.dead then
		steal(d * mSteal, Config.LIFESTEAL_SEC_CAP)
		att.model:SetAttribute("Hp", math.floor(att.hp + 0.5))
	end
	if not steady then
		addPosture(tgt, postureDmg * 0.4)
	end
	local heavy = not steady and ((hit.kb or 0) >= 20 or (hit.stun or 0) >= 0.6 or wasBroken)
	if not armored(tgt) and not steady then
		local stun = hit.stun or 0.3
		local fa = tgt :: any
		if tgt.npc or (Config.BATTLE_MODE and tgt.player) then
			-- 적은 경직이 짧고, 2.5초 안에 너무 오래 묶이면 잠깐 버티며 곧바로 되받아친다 (무한 경직 방지)
			-- 3.3판: 배틀그라운드의 사람도 같다 (누구도 끝까지 묶여 맞지 않게)
			stun *= 0.6
			if t - (fa.poiseAt or 0) > 2.5 then
				fa.poiseAt = t
				fa.poiseSum = 0
			end
			fa.poiseSum = (fa.poiseSum or 0) + stun
			if fa.poiseSum > 1.2 and t >= (fa.poiseUntil or 0) then
				fa.poiseSum = 0
				fa.poiseUntil = t + 1.5
				fa.retaliate = true
				tgt.model:SetAttribute("Poise", true)
				Push:FireAllClients("poise", tgt.model)
				task.delay(1.5, function()
					if tgt.model.Parent then
						tgt.model:SetAttribute("Poise", nil)
					end
				end)
			end
			if t < (fa.poiseUntil or 0) and not heavy and not wasBroken then
				stun = 0
			end
		end
		if stun > 0 then
			if (hit.up or 0) >= 25 then
				tgt.model:SetAttribute("LaunchedAt", t)
			end
			Combat.stun(tgt, stun)
			local dir = flat(tgt.root.Position - att.root.Position)
			local kb = (hit.kb or 0) * (wasBroken and 1.5 or 1) * (aStyle and aStyle.kbMult or 1)
			knock(tgt, dir * kb + Vector3.new(0, (hit.up or 0) + (kb > 25 and 12 or 0), 0), stun)
		end
	end
	-- 3.86판: 내공은 기본 위력 · 체력 비율로 (피해 숫자가 커지는 후반에 한 대로 가득 차지 않게)
	do
		local CH = Config.CHI_HIT
		local mid = type(move.id) == "string" and move.id or ""
		local tail = string.match(mid, "([GX])%d*$")
		if not (opt.isSkill and tail ~= nil) then
			local gain = math.clamp((hit.dmg or 0) * CH.per, Config.CHI_HIT_MIN, CH.max) * (opt.isSkill and CH.skill or 1) * (Config.BATTLE_MODE and Config.BATTLE.chiHit or 1)
			addChi(att, gain)
		end
		if tgt.maxHp > 0 then
			addChi(tgt, math.min(Config.CHI_HURT.max, Config.CHI_HURT.full * d / tgt.maxHp))
		end
	end

	-- 공격한 쪽 권법 장치: 꽃잎, 전하
	local chain = false
	local star = false
	local pulse: any = nil
	if aStyle and not opt.chain then
		if aStyle.starEvery then
			-- 개천: 다섯 번 맞힐 때마다 별이 떨어진다
			local fa = att :: any
			fa.starN = (fa.starN or 0) + 1
			if fa.starN >= aStyle.starEvery then
				fa.starN = 0
				star = true
			end
		end
		-- 3.1판: 극 권법의 황혼 동안은 황혼의 연타 장치
		local aPulse = aStyle.twilight and ((att :: any).twilightUntil or 0) > t and aStyle.twilight.pulse or aStyle.pulse
		if aPulse then
			-- 파천 중압·태초 창세: 정해진 수만큼 맞히면 상대 자리에서 터진다
			local fa = att :: any
			fa.pulseN = (fa.pulseN or 0) + 1
			-- 3.4판: chance가 있으면 그 사이에도 가끔 (every번째는 반드시)
			if fa.pulseN >= aPulse.every or (aPulse.chance and math.random() < aPulse.chance) then
				fa.pulseN = 0
				pulse = aPulse
			end
			att.model:SetAttribute("Pulse", fa.pulseN)
		end
		if aStyle.id == "maehwa" or aStyle.petals then
			att.stacks.petal = math.min(aStyle.petalMax or 20, att.stacks.petal + 1)
			att.stacks.petalAt = t
		elseif aStyle.chargeEvery then
			att.stacks.charge += 1
			if att.stacks.charge >= aStyle.chargeEvery then
				att.stacks.charge = 0
				chain = true
			end
		end
	end
	Combat.sync(att)
	Combat.sync(tgt)
	Push:FireAllClients("hit", {
		a = opt.byModel or att.model, -- 3.99.61판: 제자 (동행) 가 친 것은 제자 몸이 친 것으로 보인다 (내 몸이 멈칫하지 않게)
		t = tgt.model,
		kind = "hit",
		pos = pos,
		dmg = d,
		heavy = heavy,
		crit = crit,
		style = opt.byStyle or att.style,
		skill = opt.isSkill == true,
		strike = move.strike == true,
		pose = move.pose,
		broken = wasBroken,
		counter = counterHit,
		steady = steady,
	})
	if hooks.onHit then
		opt.hitDef = hit
		hooks.onHit(att, tgt, d, opt)
	end
	-- 열화 연소: 맞은 적에게 불이 붙는다 (계속 타며 피해)
	if aStyle and aStyle.burn and not opt.chain and tgt.hp > 0 then
		local b = aStyle.burn
		local fb = tgt :: any
		fb.burnUntil = t + b.dur
		fb.burnBy = att
		fb.burnDmg = b.dmg
		fb.burnEvery = b.every
		fb.burnNext = fb.burnNext and math.min(fb.burnNext, t + b.every) or t + b.every
		if not burning[tgt] then
			burning[tgt] = true
			tgt.model:SetAttribute("Burning", true)
		end
	end
	-- 폭염: 불타는 적에게 강타를 꽂으면 터져 둘레까지 태운다
	if move.ignite and not opt.chain and ((tgt :: any).burnUntil or 0) > t then
		local at = tgt.root.Position
		local ig = move.ignite
		Push:FireAllClients("skillfx", { kind = "ignite", at = at, radius = ig.radius, style = att.style })
		for _, other in pairs(Combat.fighters) do
			if Combat.hostile(att, other) and not other.dead and (other.root.Position - at).Magnitude <= ig.radius then
				Combat.applyHit(att, other, { dmg = ig.dmg, posture = ig.posture or 20, stun = 0.6, kb = 30, up = 10 }, { chain = true, isSkill = true, move = { name = "폭염" } })
			end
		end
	end
	if tgt.hp <= 0 then
		Combat.kill(tgt, att)
	else
		hurtPulse(tgt, tStyle)
	end
	-- 1.9판 진 무영: 그림자가 한 박자 뒤 같은 자리를 한 번 더 찬다 (연타·강타만)
	if aStyle and aStyle.shadowEcho and not opt.chain and not opt.isSkill and not opt.proj and not tgt.dead then
		local k = aStyle.shadowEcho
		task.delay(0.16, function()
			if att.dead or tgt.dead or not tgt.root.Parent then
				return
			end
			Push:FireAllClients("skillfx", { kind = "shadowEcho", a = att.model, t = tgt.model, pose = move.pose, style = att.style })
			Combat.applyHit(att, tgt, { dmg = (hit.dmg or 0) * k, posture = (hit.posture or 0) * k, stun = 0.2, kb = (hit.kb or 0) * 0.5, up = hit.up }, { chain = true, move = { name = "영각" } })
		end)
	end
	-- 벽력: 연쇄 번개
	if chain then
		local victims = {}
		for _, other in pairs(Combat.fighters) do
			if other ~= tgt and Combat.hostile(att, other) and (other.root.Position - tgt.root.Position).Magnitude <= (aStyle and aStyle.chainRange or 16) then
				table.insert(victims, other)
			end
		end
		Push:FireAllClients("chain", { from = tgt.model, to = (function()
			local list = {}
			for _, v in ipairs(victims) do
				table.insert(list, v.model)
			end
			return list
		end)() })
		for _, v in ipairs(victims) do
			Combat.applyHit(att, v, { dmg = aStyle and aStyle.chainDmg or 9, posture = 12, stun = 1.0, kb = 4 }, { chain = true, move = { strike = true } })
		end
		if not tgt.dead then
			Combat.stun(tgt, 1.0)
		end
	end
	-- 금강 법신: 거인의 주먹은 맞은 자리 둘레까지 울린다
	if (att.buffs.giant or 0) > t and not opt.chain then
		local at = tgt.root.Position
		Push:FireAllClients("skillfx", { kind = "aftershock", at = at, style = att.style })
		for _, other in pairs(Combat.fighters) do
			if other ~= tgt and Combat.hostile(att, other) and not other.dead and (other.root.Position - at).Magnitude <= 9 then
				Combat.applyHit(att, other, { dmg = (hit.dmg or 0) * 0.5, posture = (hit.posture or 0) * 0.5, stun = 0.4, kb = 20 }, { chain = true, isSkill = true, move = { name = "여진" } })
			end
		end
	end
	if pulse then
		local at = tgt.root.Position
		Push:FireAllClients("skillfx", { kind = "pulse", fx = pulse.kind, at = at, radius = pulse.radius, delay = pulse.delay, style = att.style, m = att.model })
		task.delay(pulse.delay, function()
			if att.dead then
				return
			end
			for _, other in pairs(Combat.fighters) do
				if Combat.hostile(att, other) and not other.dead and (other.root.Position - at).Magnitude <= pulse.radius then
					if pulse.pull and not other.player and not other.root.Anchored then
						local d = at - other.root.Position
						other.root.AssemblyLinearVelocity = Vector3.new(d.X, 0, d.Z) * (pulse.pull / math.max(4, d.Magnitude)) + Vector3.new(0, -20, 0)
					end
					Combat.applyHit(att, other, { dmg = pulse.dmg, posture = pulse.posture, stun = pulse.stun, kb = pulse.kb, up = pulse.up }, { chain = true, isSkill = true, move = { name = pulse.name } })
				end
			end
		end)
	end
	if star then
		local at = tgt.root.Position
		Push:FireAllClients("star", { at = at, style = att.style })
		task.delay(0.35, function()
			if att.dead then
				return
			end
			for _, other in pairs(Combat.fighters) do
				if Combat.hostile(att, other) and not other.dead and (other.root.Position - at).Magnitude <= 14 then
					Combat.applyHit(att, other, { dmg = 22, posture = 25, stun = 0.6, kb = 18, up = 8 }, { chain = true, isSkill = true, move = { name = "낙성" } })
				end
			end
		end)
	end
	return "hit"
end

------------------------------------------------------------------------
-- 기술 시작 (사람과 적 공통). 화면들에게 동작을 알린다
------------------------------------------------------------------------
function Combat.begin(f: Fighter, move: any, slot: any, seq: number, opt: any?): Act
	local o = opt or {}
	local speed = o.speed or 1
	local act: Act = {
		move = move,
		slot = slot,
		seq = seq,
		start = now(),
		dur = move.dur / speed,
		speed = speed,
		done = {},
		swung = {},
		charge = o.charge or 0,
		bloom = o.bloom == true,
		enemy = o.enemy == true,
	}
	f.act = act
	f.guarding = false
	if move.iframes then
		f.iframeUntil = math.max(f.iframeUntil, now() + move.iframes)
	end
	Push:FireAllClients("act", {
		m = f.model,
		style = f.style,
		slot = slot,
		pose = move.pose,
		dur = act.dur,
		align = o.align,
		seq = seq,
		id = move.id,
		charge = act.charge,
		bloom = act.bloom,
		unblockable = move.unblockable,
		windup = move.windup and move.windup / speed or nil,
	})
	return act
end

-- 기술이 끝났는지
function Combat.busy(f: Fighter): boolean
	local act = f.act
	return act ~= nil and now() < act.start + act.dur
end

-- 3.99.6판: 큰 몸 (보스 Scale) 은 그만큼 닿는 거리와 높이 차를 넉넉히 (천상 · 지옥 보스를 두 배로 키웠다)
local function bodyPad(f: Fighter): (number, number)
	local sc = tonumber(f.model:GetAttribute("Scale")) or 1
	if sc <= 1.5 then
		return 0, 0
	end
	return (sc - 1.5) * 1.1, (sc - 1.5) * 2.6
end
Combat.bodyPad = bodyPad

-- 앞쪽 상자 안의 상대들 (서버 판정용)
function Combat.query(att: Fighter, hit: any, from: Vector3?): { Fighter }
	local origin = from or att.root.Position
	local look = Combat.look(att)
	local center = hit.aoe and origin or origin + look * (hit.range * 0.55)
	local list = {}
	for _, f in pairs(Combat.fighters) do
		if Combat.hostile(att, f) then
			local dist = Vector3.new(f.root.Position.X - center.X, 0, f.root.Position.Z - center.Z).Magnitude
			local reach = hit.aoe and hit.radius or (hit.range * 0.55 + hit.radius)
			local padR, padY = bodyPad(f)
			-- 3.99.53판: 치는 쪽도 크면 몸 중심이 높다 (큰 보스의 평타가 높이 차이로 빗나가던 것)
			local _, attY = bodyPad(att)
			if dist <= reach + 1.5 + padR and math.abs(f.root.Position.Y - origin.Y) < 9 + padY + attY then
				table.insert(list, f)
			end
		end
	end
	return list
end

-- 화면이 알려 준 맞힘이 믿을 만한지 (거리)
function Combat.plausible(att: Fighter, tgt: Fighter, hit: any): boolean
	local d = Vector3.new(tgt.root.Position.X - att.root.Position.X, 0, tgt.root.Position.Z - att.root.Position.Z).Magnitude
	local reach = hit.aoe and hit.radius or (hit.range + hit.radius)
	local padR, padY = bodyPad(tgt)
	local _, attY = bodyPad(att)
	return d <= reach + Config.HIT_TOLERANCE + 3 + padR and math.abs(tgt.root.Position.Y - att.root.Position.Y) < 14 + padY + attY
end

------------------------------------------------------------------------
-- 장풍
------------------------------------------------------------------------
function Combat.fire(owner: Fighter, proj: any, scale: number, opt: any)
	local look = Combat.look(owner)
	local pos = owner.root.Position + look * 2.5 + Vector3.new(0, 0.8, 0)
	local p = {
		owner = owner,
		pos = pos,
		dir = look,
		speed = proj.speed,
		life = proj.life,
		radius = proj.radius * scale,
		hit = { dmg = proj.dmg * scale, posture = proj.posture * scale, stun = proj.stun, kb = proj.kb * math.sqrt(scale), range = 0, radius = proj.radius * scale },
		pierce = proj.pierce == true,
		hitSet = {},
		opt = opt,
	}
	table.insert(Combat.projectiles, p)
	Push:FireAllClients("proj", { m = owner.model, pos = pos, dir = look, speed = proj.speed, life = proj.life, size = (proj.size or 3) * scale, style = owner.style })
end

function Combat.stepProjectiles(dt: number)
	for i = #Combat.projectiles, 1, -1 do
		local p = Combat.projectiles[i]
		p.life -= dt
		local step = p.dir * p.speed * dt
		local from = p.pos
		p.pos += step
		local stop = p.life <= 0 or p.owner.dead
		if not stop then
			for _, f in pairs(Combat.fighters) do
				if not p.hitSet[f] and Combat.hostile(p.owner, f) then
					-- 지나온 선분과 거리
					local v = f.root.Position - from
					local seg = step.Magnitude > 0 and step.Unit or p.dir
					local along = math.clamp(v:Dot(seg), 0, step.Magnitude)
					local closest = from + seg * along
					local dist = Vector3.new(f.root.Position.X - closest.X, 0, f.root.Position.Z - closest.Z).Magnitude
					local padR, padY = bodyPad(f)
					if dist <= p.radius + 1.5 + padR and math.abs(f.root.Position.Y - closest.Y) < 6 + padY then
						p.hitSet[f] = true
						Combat.applyHit(p.owner, f, p.hit, { move = p.opt.move, isSkill = p.opt.isSkill, proj = true })
						if not p.pierce then
							stop = true
							break
						end
					end
				end
			end
		end
		if stop then
			table.remove(Combat.projectiles, i)
		end
	end
end

------------------------------------------------------------------------
-- 매 순간: 균형·내공 회복, 걷는 속도 (기절·막기)
------------------------------------------------------------------------
function Combat.tick(dt: number)
	local t = now()
	for _, f in pairs(Combat.fighters) do
		-- 3.99.98판: 싸우는 중인지 화면에 알린다 (만물상 창을 싸우는 중에 열지 못하게). 바뀔 때만 쓴다
		if f.player then
			local inC = (f.combatUntil or 0) > t
			if f.model:GetAttribute("InCombat") ~= inC then
				f.model:SetAttribute("InCombat", inC)
			end
		end
		if not f.dead then
			local changed = false
			if f.posture > 0 and t - f.lastHurtAt > Config.POSTURE_REGEN_DELAY and t > f.brokenUntil then
				f.posture = math.max(0, f.posture - Config.POSTURE_REGEN * dt)
				changed = true
			end
			-- 자연 회복 (맞은 지 오래면 체력이 조금씩 찬다. 적은 싸움을 멈추고 8초 뒤부터)
			if not f.dead and f.hp < f.maxHp then
				local delay = f.npc and 8 or Config.REGEN_DELAY
				-- 3.102.50판: 사람은 전투 중 (때리기만 해도) 에는 차지 않는다
				if t - f.lastHurtAt > delay and t > f.stunUntil and (f.npc or t > (f.combatUntil or 0)) then
					-- 3.102.46판: 보스는 천천히 찬다 (초당 4% → 2%: 잠깐 물러섰다 오면 다 차 있었다)
					local rate = f.npc and (f.model:GetAttribute("Boss") == true and 0.02 or 0.04) or (inSafe(f.root.Position) and Config.REGEN_SAFE_RATE or Config.REGEN_RATE)
					f.hp = math.min(f.maxHp, f.hp + f.maxHp * rate * dt)
					f.model:SetAttribute("Hp", math.floor(f.hp + 0.5))
				end
			end
			-- 꽃잎은 때리지 않아도 한동안 남아 있다가 (다 모이면 더 오래) 한 잎씩 진다
			if f.stacks.petal > 0 then
				local ps = Config.STYLE_BY_ID[f.style]
				local full = f.stacks.petal >= ((ps and ps.petalMax) or 20)
				if t - f.stacks.petalAt > (full and Config.PETAL_KEEP_FULL or Config.PETAL_KEEP) then
					f.stacks.petal -= 1
					f.stacks.petalAt = t - (full and Config.PETAL_KEEP_FULL or Config.PETAL_KEEP) + 1 / Config.PETAL_DRAIN
					f.model:SetAttribute("Petal", f.stacks.petal)
				end
			end
			local cmax = (f :: any).chiMax or Config.CHI_MAX
			if f.player and f.chi < cmax and f.model:GetAttribute("TestInf") == true then
				f.chi = cmax
				changed = true
			elseif f.player and f.chi < cmax then
				f.chi = math.min(cmax, f.chi + Config.CHI_REGEN * dt * (f.skillMult or 1) * math.sqrt(cmax / Config.CHI_MAX) * (1 + ((f :: any).mChi or 0)) * (Config.BATTLE_MODE and Config.BATTLE.chiRegen or 1))
				changed = true
			end
			if f.act and t > f.act.start + f.act.dur then
				f.act = nil
			end
			local speed = f.walk
			if t < f.stunUntil then
				speed = 0
			elseif f.guarding then
				speed = f.walk * 0.4
			elseif t < ((f :: any).slowUntil or 0) then
				-- 술비에 젖어 굼뜨다
				speed = f.walk * ((f :: any).slowMul or 0.5)
			elseif f.act and not f.npc then
				speed = f.walk * 0.35
			elseif (f :: any).mountMult then
				speed = f.walk * (f :: any).mountMult
			elseif (f :: any).sprint then
				speed = f.walk * 1.45
			end
			-- 3.22판 극 광속권: 가속 단계·초가속이 걸음을 빠르게 (굼뜬 때는 그대로)
			if (f :: any).hasteMul and t >= ((f :: any).slowUntil or 0) and t >= f.stunUntil and not f.guarding then
				speed *= (f :: any).hasteMul
			end
			if f.hum and math.abs(f.hum.WalkSpeed - speed) > 0.1 then
				f.hum.WalkSpeed = speed
			end
			if changed then
				-- 자주 바뀌는 값은 반올림해서 보낸다 (속성은 바뀔 때만 전달된다)
				f.model:SetAttribute("Posture", math.floor(f.posture + 0.5))
				f.model:SetAttribute("Chi", math.floor(f.chi))
			end
		end
	end
	Combat.stepProjectiles(dt)
end

function Combat.fighterOfPlayer(player: Player): Fighter?
	local char = player.Character
	return char and Combat.fighters[char] or nil
end

local _ = Players
-- 연소: 불타는 상대는 정해진 간격마다 피해를 입는다
task.spawn(function()
	while true do
		task.wait(0.1)
		local t = now()
		for f in pairs(burning) do
			local fb = f :: any
			if f.dead or not f.model.Parent or t > (fb.burnUntil or 0) then
				burning[f] = nil
				if f.model.Parent then
					f.model:SetAttribute("Burning", nil)
				end
			elseif t >= (fb.burnNext or 0) then
				fb.burnNext = t + (fb.burnEvery or 0.5)
				local by = fb.burnBy
				if by and not by.dead then
					Combat.applyHit(by, f, { dmg = fb.burnDmg or 5, posture = 2, stun = 0, kb = 0 }, { chain = true, isSkill = true, unblockable = true, move = { name = "연소" } })
				end
			end
		end
	end
end)

return Combat
