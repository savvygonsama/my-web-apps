-- 권왕 자동 점검 (스튜디오 없이 lune 으로 돈다)
-- 쓰는 법: kwonwang 폴더에서  lune run tests/selftest.luau
-- 숫자 · 규칙만 본다. 화면 · 손맛 · 데이터 저장소 · 게임패스는 직접 봐야 한다
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local ROOT = process.args[1] or "."
local env = setmetatable({}, {
	__index = function(_, k)
		if k == "game" then
			return {
				GetService = function()
					return setmetatable({}, { __index = function() return function() end end })
				end,
			}
		end
		return (roblox :: any)[k] or (getfenv(0) :: any)[k]
	end,
})
env.script = {}
for _, n in ipairs({ "Vector3", "Vector2", "Color3", "CFrame", "UDim", "UDim2", "Enum", "NumberSequence", "ColorSequence", "NumberRange", "Instance", "BrickColor", "ColorSequenceKeypoint", "NumberSequenceKeypoint" }) do
	env[n] = (roblox :: any)[n]
end
env.task = task
env.tick = os.clock
env.typeof = typeof
env.warn = function() end
local C = luau.load(fs.readFile(ROOT .. "/src/shared/Config.lua"), { debugName = "Config", environment = env })()
local SERVER = fs.readFile(ROOT .. "/src/server/KwonServer/init.server.lua")

local fails, passes = 0, 0
local function check(name: string, problems: { string })
	if #problems == 0 then
		passes += 1
		print("✅ " .. name)
	else
		fails += 1
		print("❌ " .. name .. " (" .. #problems .. ")")
		for i = 1, math.min(#problems, 12) do
			print("   - " .. problems[i])
		end
		if #problems > 12 then
			print("   ... " .. (#problems - 12) .. "개 더")
		end
	end
end

-- 1. 이야기 기록 옮기기: 서버의 9판 이상 옮기기와 같은 규칙으로, 예전 판의 모든 자리를 옮겨 본다
do
	local probs = {}
	local maxV = C.STORY_V
	for v = 9, maxV - 1 do
		local old = C["STORY_LINE_TITLES_V" .. v]
		if not old then
			table.insert(probs, ("STORY_LINE_TITLES_V%d 이 없다"):format(v))
			continue
		end
		if not SERVER:find("storyVer == " .. v, 1, true) then
			table.insert(probs, ("서버가 storyVer == %d 을 옮기지 않는다"):format(v))
		end
		for _, k in ipairs(C.STORY_LINE_ORDER) do
			local list, oldT = C.StoryLines[k], old[k]
			if not oldT then
				continue
			end
			local prevNew = 0
			for i = 1, #oldT do
				local title = oldT[i]
				local found = nil
				for j, ch in ipairs(list) do
					if ch.title == title then
						found = j
						break
					end
				end
				if not found then
					table.insert(probs, ("%d판 %s %d번 '%s' 가 새 이야기에 없다"):format(v, k, i, title))
				elseif found < prevNew then
					table.insert(probs, ("%d판 %s %d번 '%s' 가 뒤로 밀린다 (%d → %d)"):format(v, k, i, title, prevNew, found))
				else
					prevNew = found
				end
			end
		end
	end
	if not SERVER:find("storyVer = Config.STORY_V", 1, true) then
		table.insert(probs, "새 기록에 storyVer 를 넣지 않는다")
	end
	check("이야기 기록 옮기기 (9판 ~ " .. (maxV - 1) .. "판 → " .. maxV .. "판)", probs)
end

-- 2. 이야기 장의 목표 · 보상
do
	local probs = {}
	local KINDS = { talk = true, done = true }
	for kind in SERVER:gmatch('k == "([a-z]+)"') do
		KINDS[kind] = true
	end
	for k, list in pairs(C.StoryLines) do
		local titles = {}
		for i, ch in ipairs(list) do
			local where = ("%s %d '%s'"):format(k, i, ch.title)
			local g = ch.goal
			if titles[ch.title] then
				table.insert(probs, where .. ": 같은 이름의 장이 또 있다 (기록 옮기기가 꼬인다)")
			end
			titles[ch.title] = true
			if not g or not KINDS[g.kind] then
				table.insert(probs, where .. ": 서버가 모르는 목표 " .. tostring(g and g.kind))
			elseif g.kind == "learn" and type(g.id) == "string" and not C.STYLE_BY_ID[g.id] then
				table.insert(probs, where .. ": 없는 권법 " .. g.id)
			elseif g.kind == "boss" and not C.Bosses[g.boss or g.id] then
				table.insert(probs, where .. ": 없는 보스 " .. tostring(g.boss or g.id))
			elseif g.kind == "kill" and (g.id or g.enemy) and not C.Enemies[g.id or g.enemy] then
				table.insert(probs, where .. ": 없는 졸병 " .. tostring(g.id or g.enemy))
			elseif g.kind == "grade" and not table.find(C.GRADE_ORDER, g.grade) then
				table.insert(probs, where .. ": 없는 등급 " .. tostring(g.grade))
			end
			if g and g.kind == "bosses" then
				for _, b in ipairs(g.ids or {}) do
					if not C.Bosses[b] then
						table.insert(probs, where .. ": 없는 보스 " .. b)
					end
				end
			end
			local r = ch.reward or {}
			if (r.coins or 0) < 0 or (r.stats or 0) < 0 or r.coins ~= r.coins or r.stats ~= r.stats then
				table.insert(probs, where .. ": 보상이 음수이거나 NaN")
			end
		end
	end
	check("이야기 장 목표 · 보상", probs)
end

-- 3. 보스 장 능력치 ≥ 바로 앞 졸병 장
do
	local probs = {}
	for k, list in pairs(C.StoryLines) do
		local prev, prevT = 0, ""
		for i, ch in ipairs(list) do
			local r, kind = ch.reward or {}, ch.goal and ch.goal.kind
			if (r.stats or 0) > 0 then
				if (kind == "boss" or kind == "bosses" or kind == "raid") and r.stats < prev then
					table.insert(probs, ("%s %d '%s' %d < 앞 졸병 장 '%s' %d"):format(k, i, ch.title, r.stats, prevT, prev))
				elseif kind == "kill" then
					prev, prevT = r.stats, ch.title
				end
			end
		end
	end
	check("보스 장 능력치가 앞 졸병 장보다 적지 않다", probs)
end

-- 4. 사부 시련 (MINIQUEST)
do
	local probs = {}
	for qid, q in pairs(C.MINIQUEST or {}) do
		if not C.STYLE_BY_ID[qid] then
			table.insert(probs, "시련 " .. qid .. ": 없는 권법")
		end
		for i, st in ipairs(q.steps or {}) do
			local where = ("%s %d"):format(qid, i)
			if st.kind == "boss" and not C.Bosses[st.boss] then
				table.insert(probs, where .. ": 없는 보스 " .. tostring(st.boss))
			elseif st.kind == "kill" and not C.Enemies[st.enemy] then
				table.insert(probs, where .. ": 없는 졸병 " .. tostring(st.enemy))
			elseif st.kind == "offer" and not ((st.coins or 0) > 0) then
				table.insert(probs, where .. ": 바칠 은자가 없다")
			end
		end
	end
	check("사부 시련 목표", probs)
end

-- 5. 권법 · 사부 · 기술
do
	local probs = {}
	local skillIds = {}
	for _, st in ipairs(C.Styles) do
		if not table.find(C.GRADE_ORDER, st.grade) then
			table.insert(probs, st.id .. ": 없는 등급 " .. tostring(st.grade))
		end
		if C.STYLE_BY_ID[st.id] ~= st then
			table.insert(probs, st.id .. ": STYLE_BY_ID 에 없다")
		end
		if not st.combo or #st.combo == 0 then
			table.insert(probs, st.id .. ": 연타가 없다")
		end
		local moves = {}
		for _, mv in ipairs(st.combo or {}) do
			table.insert(moves, mv)
		end
		table.insert(moves, st.heavy)
		for _, mv in ipairs(moves) do
			if type(mv) == "table" and mv.id then
				if skillIds[mv.id] and skillIds[mv.id] ~= st.id then
					table.insert(probs, ("동작 id %s 가 %s · %s 에 겹친다"):format(mv.id, skillIds[mv.id], st.id))
				end
				skillIds[mv.id] = st.id
			end
		end
		for _, grp in ipairs({ st.skills or {}, (st.twilight or {}).skills or {} }) do
			for key, sk in pairs(grp) do
				if type(sk) ~= "table" then
					continue
				end
				if sk.id then
					if skillIds[sk.id] and skillIds[sk.id] ~= st.id then
						table.insert(probs, ("기술 id %s 가 %s · %s 에 겹친다"):format(sk.id, skillIds[sk.id], st.id))
					end
					skillIds[sk.id] = st.id
				end
				if type(sk.cd) == "number" and sk.cd <= 0 then
					table.insert(probs, ("%s %s: 재사용 대기 %s"):format(st.id, tostring(key), tostring(sk.cd)))
				end
				local steps = type(sk.mech) == "table" and sk.mech.steps
				for _, step in ipairs(type(steps) == "table" and steps or {}) do
					local d = type(step) == "table" and type(step.hit) == "table" and step.hit.dmg
					if d and (d ~= d or d < 0) then
						table.insert(probs, ("%s %s: 피해 %s"):format(st.id, tostring(key), tostring(d)))
					end
				end
			end
		end
	end
	for id in pairs(C.MASTERS) do
		if not C.STYLE_BY_ID[id] then
			table.insert(probs, "사부 " .. id .. ": 없는 권법")
		end
	end
	check("권법 · 사부 · 기술 데이터", probs)
end

-- 6. 은자 잣대 · 보스
do
	local probs = {}
	local prev = 0
	for r = 1, #C.Realms do
		local s = C.coinScale(r)
		if s < prev then
			table.insert(probs, ("coinScale(%d) %.1f < 앞 경지 %.1f"):format(r, s, prev))
		end
		prev = s
	end
	if C.realmCap(C.REBIRTH.max) > #C.Realms then
		table.insert(probs, "마지막 환생의 경지 끝이 경지 수보다 크다")
	end
	for id, b in pairs(C.Bosses) do
		if not ((b.hp or 0) > 0) then
			table.insert(probs, "보스 " .. id .. ": 체력 " .. tostring(b.hp))
		end
	end
	for id, m in pairs(C.BOSS_COIN or {}) do
		if not C.Bosses[id] then
			table.insert(probs, "BOSS_COIN " .. id .. ": 없는 보스")
		end
	end
	for id in pairs(C.BOSS_XP or {}) do
		if not C.Bosses[id] then
			table.insert(probs, "BOSS_XP " .. id .. ": 없는 보스")
		end
	end
	check("은자 잣대 · 보스 표", probs)
end

-- 7. 코드가 부르는 Config 값이 모두 있는가
do
	local probs = {}
	local seen = {}
	local function scan(dir: string)
		for _, name in ipairs(fs.readDir(dir)) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				scan(path)
			elseif name:match("%.lua$") or name:match("%.luau$") then
				local src = fs.readFile(path)
				for key in src:gmatch("Config%.([%a_][%w_]*)") do
					if not seen[key] then
						seen[key] = true
						if C[key] == nil then
							table.insert(probs, ("Config.%s (%s)"):format(key, path:gsub("^.*/src/", "src/")))
						end
					end
				end
			end
		end
	end
	scan(ROOT .. "/src")
	check("코드가 부르는 Config 값", probs)
end

-- 7-1. '말 걸기' 장: 이미 받은 채로 시작해도 말을 걸면 끝나야 한다 (3.102.36판 1장 멈춤)
do
	local probs = {}
	local body = SERVER:match("function Story%.talkLine.-\nend\n") or ""
	local hasTalk = false
	for _, list in pairs(C.StoryLines) do
		for _, ch in ipairs(list) do
			if ch.goal and ch.goal.kind == "talk" then
				hasTalk = true
			end
		end
	end
	if hasTalk and not body:find('goal.kind == "talk"', 1, true) then
		table.insert(probs, "Story.talkLine 이 받은 '말 걸기' 장을 마치지 않는다 (새 사람이 1장에서 멈춘다)")
	end
	check("말 걸기 장 진행", probs)
end

-- 7-2. 이야기 한 장의 능력치가 그 경지 문턱 간격의 절반을 넘지 않는가 (넘으면 장 몇 개로 경지가 훌쩍 오른다)
do
	local probs = {}
	local realm = 1
	for i, ch in ipairs(C.StoryLines.ground) do
		local g = ch.goal
		if g and g.kind == "realm" and type(g.n) == "number" then
			realm = g.n
		end
		local cur, nxt = C.Realms[realm], C.Realms[realm + 1]
		local st = ch.reward and ch.reward.stats or 0
		if cur and nxt and nxt.need and cur.need and st > (nxt.need - cur.need) * 0.5 then
			table.insert(probs, ("%d '%s' 능력치 %d > %s → %s 간격 %d 의 절반"):format(i, ch.title, st, cur.name, nxt.name, nxt.need - cur.need))
		end
	end
	check("이야기 능력치가 경지 간격에 맞다", probs)
end

-- 7-3. 천층탑 · 악몽의 탑 졸병 · 보스 이름
do
	local probs = {}
	for _, band in ipairs((C.TOWER and C.TOWER.bands) or {}) do
		for _, id in ipairs(band[2] or {}) do
			if not C.Enemies[id] then
				table.insert(probs, ("천층탑 %d층~: 없는 졸병 %s"):format(band[1], id))
			end
		end
	end
	for _, id in ipairs((C.TOWER and C.TOWER.bosses) or {}) do
		if not C.Bosses[id] then
			table.insert(probs, "천층탑: 없는 보스 " .. id)
		end
	end
	check("천층탑 졸병 · 보스", probs)
end

-- 7-4. 이야기가 멈출 수 있는 곳 (끝낼 수 없는 장)
do
	local probs = {}
	-- (1) 목표 종류마다 Story.done 이 판정하고, 횟수로 세는 종류는 서버 어딘가에서 Story.event 로 센다
	local doneBody = SERVER:match("function Story%.done.-\nend\n") or ""
	local handled = { talk = true, done = true }
	for kind in doneBody:gmatch('k == "([a-z]+)"') do
		handled[kind] = true
	end
	local fired = {}
	for kind in SERVER:gmatch('Story%.event%([%w_%.]+, "([a-z]+)"') do
		fired[kind] = true
	end
	local PROG = { kill = true, train = true, trial = true, boss = true, hit = true, heavy = true, skill = true }
	-- (2) 그 장에 이를 때의 환생 수로 오를 수 있는 경지보다 높은 경지를 요구하면 영영 못 넘는다
	for k, list in pairs(C.StoryLines) do
		local rebirth = 0
		for i, ch in ipairs(list) do
			local g = ch.goal
			local where = ("%s %d '%s'"):format(k, i, ch.title)
			if g then
				if not handled[g.kind] then
					table.insert(probs, where .. ": Story.done 이 '" .. tostring(g.kind) .. "' 를 판정하지 않는다")
				end
				if PROG[g.kind] and not fired[g.kind] then
					table.insert(probs, where .. ": '" .. g.kind .. "' 를 세는 Story.event 가 없다")
				end
				if g.kind == "rebirth" and type(g.n) == "number" then
					if g.n > rebirth + 1 then
						table.insert(probs, ("%s: 환생 %d 인데 앞 장까지 환생 %d"):format(where, g.n, rebirth))
					end
					rebirth = math.max(rebirth, g.n)
				elseif g.kind == "realm" and type(g.n) == "number" and g.n > C.realmCap(rebirth) then
					table.insert(probs, ("%s: 경지 %d 를 요구하는데 환생 %d 로는 %d 까지만 오른다"):format(where, g.n, rebirth, C.realmCap(rebirth)))
				elseif g.kind == "samsara" and type(g.n) == "number" and g.n > rebirth then
					table.insert(probs, ("%s: 윤회의 시련 %d 인데 환생 %d"):format(where, g.n, rebirth))
				elseif g.kind == "grade" then
					local ok = 0
					for _, st in ipairs(C.Styles) do
						if C.gradeIndex(st.grade) >= C.gradeIndex(g.grade) and not st.tester then
							ok += 1
						end
					end
					if ok < (g.n or 1) then
						table.insert(probs, where .. ": " .. tostring(g.grade) .. " 이상 권법이 모자라다")
					end
				end
			end
		end
	end
	check("이야기가 멈출 곳 (끝낼 수 없는 장)", probs)
end

-- 7-5. 사부 부탁 (MINIQUEST) 단계 종류를 서버가 모두 처리하는가 (모르는 단계면 부탁이 거기서 멈춘다)
do
	local probs = {}
	local MQ = fs.readFile(ROOT .. "/src/server/KwonServer/MiniQuest.lua")
	local handled = {}
	for kind in MQ:gmatch('kind == "([a-z]+)"') do
		handled[kind] = true
	end
	for qid, q in pairs(C.MINIQUEST or {}) do
		for i, st in ipairs(q.steps or {}) do
			if not handled[st.kind] then
				table.insert(probs, ("%s %d: MiniQuest 가 모르는 단계 '%s'"):format(qid, i, tostring(st.kind)))
			end
		end
	end
	check("사부 부탁 단계 처리", probs)
end

-- 7-6. 로벅스: '게임패스로 얻는다' 고 적힌 권법은 실제 게임패스가 있는가 + 번호가 0 인 상품 (경고)
do
	local probs = {}
	local passStyle = {}
	for _, it in ipairs(C.Premium or {}) do
		if it.style then
			passStyle[it.style] = it
		end
	end
	for _, st in ipairs(C.Styles) do
		if type(st.unlockHint) == "string" and st.unlockHint:find("게임패스") and not passStyle[st.id] then
			table.insert(probs, st.name .. ": 얻는 법에 게임패스라 적혔는데 그 게임패스가 없다")
		end
	end
	check("권법 얻는 법의 게임패스", probs)
	local zero = {}
	for _, it in ipairs(C.Premium or {}) do
		if (it.gamepass or 0) == 0 then
			table.insert(zero, "게임패스 " .. it.name .. " (R$ " .. tostring(it.price) .. ")")
		end
	end
	for _, list in ipairs({ C.PRODUCTS or {}, C.DONATIONS or {} }) do
		for _, it in ipairs(list) do
			if (it.productId or 0) == 0 then
				table.insert(zero, "개발자 상품 " .. it.name .. " (R$ " .. tostring(it.price) .. ")")
			end
		end
	end
	print((#zero == 0 and "✅ " or "⚠ ") .. "로벅스 상품 번호" .. (#zero > 0 and (" · 아직 0 (준비 중으로 보인다) " .. #zero .. "개") or ""))
	for _, z in ipairs(zero) do
		print("   - " .. z)
	end
end

-- 8. 동작 (포즈) · 자세 · 무기: 없는 이름이면 그 동작이 아무 움직임 없이 지나간다
local Poses = luau.load(fs.readFile(ROOT .. "/src/shared/Poses.lua"), { debugName = "Poses", environment = env })()
do
	local probs = {}
	local function pose(where: string, name: any)
		if type(name) == "string" and not Poses.anims[name] then
			table.insert(probs, ("%s: 없는 동작 '%s'"):format(where, name))
		end
	end
	local function moveList(where: string, list: any)
		for key, mv in pairs(list or {}) do
			if type(mv) == "table" then
				pose(where .. " " .. tostring(mv.id or key), mv.pose)
			end
		end
	end
	for _, st in ipairs(C.Styles) do
		moveList(st.id .. " 연타", st.combo)
		if st.heavy then
			pose(st.id .. " 강타", st.heavy.pose)
		end
		moveList(st.id .. " 기술", st.skills)
		if st.twilight then
			moveList(st.id .. " 황혼 기술", st.twilight.skills)
			moveList(st.id .. " 황혼 연타", st.twilight.combo)
		end
		if st.stance and not Poses.stances[st.stance] then
			table.insert(probs, ("%s: 없는 자세 '%s'"):format(st.id, st.stance))
		end
	end
	for _, tbl in ipairs({ C.Enemies, C.Bosses }) do
		for id, e in pairs(tbl) do
			moveList("적 " .. id, e.moves)
			if e.weapon and e.weapon ~= "none" and not C.Weapons[e.weapon] then
				table.insert(probs, ("적 %s: 없는 무기 '%s'"):format(id, tostring(e.weapon)))
			end
		end
	end
	check("동작 · 자세 · 무기 이름", probs)
end

-- 9. 몹 · 보스 수치
do
	local probs = {}
	local function bad(x: any): boolean
		return type(x) ~= "number" or x ~= x or x < 0
	end
	for _, pair in ipairs({ { "적", C.Enemies }, { "보스", C.Bosses } }) do
		for id, e in pairs(pair[2]) do
			local where = pair[1] .. " " .. id
			if id:find("dummy") then
				continue -- 시험장 목인: 움직이지 않고 치지 않는다
			end
			if not ((e.hp or 0) > 0) then
				table.insert(probs, where .. ": 체력 " .. tostring(e.hp))
			end
			if not ((e.speed or 1) > 0) then
				table.insert(probs, where .. ": 빠르기 " .. tostring(e.speed))
			end
			if type(e.moves) ~= "table" or #e.moves == 0 then
				table.insert(probs, where .. ": 공격이 없다")
			end
			for i, mv in ipairs(e.moves or {}) do
				if (mv.windup or 0) > (mv.dur or math.huge) then
					table.insert(probs, ("%s %s: 준비 %.2f 가 동작 %.2f 보다 길다"):format(where, tostring(mv.id or i), mv.windup, mv.dur))
				end
				for _, h in ipairs(mv.hits or {}) do
					if bad(h.dmg) then
						table.insert(probs, ("%s %s: 피해 %s"):format(where, tostring(mv.id or i), tostring(h.dmg)))
					end
				end
			end
			if bad(e.coins or 0) or bad(e.xp or 0) then
				table.insert(probs, where .. ": 보상 이상")
			end
		end
	end
	check("몹 · 보스 수치", probs)
end

-- 10. 맵 배치: 졸병 무리 · 사부 · 보스가 제 땅 안에 있고, 땅끼리 크게 겹치지 않는가
do
	local probs = {}
	local function inside(r: any, at: Vector3, pad: number): boolean
		local c, sz = r.center, r.size
		return math.abs(at.X - c.X) <= sz.X / 2 + pad and math.abs(at.Z - c.Z) <= sz.Z / 2 + pad
	end
	for _, r in ipairs(C.Regions) do
		for i, cp in ipairs(r.camps or {}) do
			if not C.Enemies[cp.enemy] then
				table.insert(probs, ("%s 무리 %d: 없는 졸병 %s"):format(r.name, i, tostring(cp.enemy)))
			elseif cp.at and r.size and r.size.X > 0 and not inside(r, cp.at, 20) then
				table.insert(probs, ("%s 무리 %d (%s): 땅 밖 (%d, %d)"):format(r.name, i, cp.enemy, cp.at.X, cp.at.Z))
			end
		end
		if r.master and not C.STYLE_BY_ID[r.master] then
			table.insert(probs, r.name .. ": 없는 권법의 사부 " .. tostring(r.master))
		end
		if r.boss and r.boss.id and not C.Bosses[r.boss.id] then
			table.insert(probs, r.name .. ": 없는 보스 " .. tostring(r.boss.id))
		end
	end
	for i = 1, #C.Regions do
		for j = i + 1, #C.Regions do
			local a, b = C.Regions[i], C.Regions[j]
			if a.center and b.center and a.size and b.size then
				local ox = math.min(a.center.X + a.size.X / 2, b.center.X + b.size.X / 2) - math.max(a.center.X - a.size.X / 2, b.center.X - b.size.X / 2)
				local oz = math.min(a.center.Z + a.size.Z / 2, b.center.Z + b.size.Z / 2) - math.max(a.center.Z - a.size.Z / 2, b.center.Z - b.size.Z / 2)
				if ox > 40 and oz > 40 then
					table.insert(probs, ("땅 겹침: %s · %s (%d × %d)"):format(a.name, b.name, ox, oz))
				end
			end
		end
	end
	check("맵 배치", probs)
end

-- 11. 권법 연타 세기: 같은 등급 가운데값에서 크게 벗어난 권법 (경고만, 실패로 세지 않는다)
do
	local byGrade = {}
	local rows = {}
	for _, st in ipairs(C.Styles) do
		local dmg, dur = 0, 0
		for _, mv in ipairs(st.combo or {}) do
			for _, h in ipairs(mv.hits or {}) do
				dmg += h.dmg or 0
			end
			if mv.proj then
				dmg += mv.proj.dmg or 0
			end
			dur += mv.dur or 0
		end
		if dur > 0 and not st.tester then
			local dps = dmg / dur * (st.comboMult or 1)
			byGrade[st.grade] = byGrade[st.grade] or {}
			table.insert(byGrade[st.grade], dps)
			table.insert(rows, { st = st, dps = dps })
		end
	end
	local med = {}
	for g, list in pairs(byGrade) do
		table.sort(list)
		med[g] = list[math.ceil(#list / 2)]
	end
	local warn = {}
	for _, r in ipairs(rows) do
		local m = med[r.st.grade]
		if m and m > 0 and #byGrade[r.st.grade] >= 3 and (r.dps < m * 0.6 or r.dps > m * 1.6) then
			table.insert(warn, ("%s (%s): 연타 %.0f/초, 등급 가운데값 %.0f"):format(r.st.name, r.st.grade, r.dps, m))
		end
	end
	print((#warn == 0 and "✅ " or "⚠ ") .. "권법 연타 세기 (등급 가운데값 ±60%)" .. (#warn > 0 and (" · 살펴볼 것 " .. #warn) or ""))
	for _, w in ipairs(warn) do
		print("   - " .. w)
	end
end

print(("\n통과 %d · 실패 %d  (판 %s)"):format(passes, fails, tostring(C.VERSION)))
if fails > 0 then
	process.exit(1)
end
