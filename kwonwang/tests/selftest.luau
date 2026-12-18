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

print(("\n통과 %d · 실패 %d  (판 %s)"):format(passes, fails, tostring(C.VERSION)))
if fails > 0 then
	process.exit(1)
end
