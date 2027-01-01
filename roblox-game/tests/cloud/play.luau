-- with bots
-- Run with SECONDS_ALLOWED=290. A stand-in person plays the real server from a new save for four minutes and keeps a diary.
-- PROFILE: special and dodge are the chance of using each in time; react is seconds to notice
-- danger; idle is the share of time spent doing nothing; eggs is how often they go for an egg.
local PROFILE = { special = 0.6, dodge = 0.5, react = 0.5, idle = 0.1, eggs = 0.3, minutes = 4 }
local Shared = game.ReplicatedStorage.Shared
local Journey, Config, World, Combat = require(Shared.Journey), require(Shared.Config), require(Shared.World), require(Shared.Combat)
local Wild = game_.Wild
local me = bot(1, "Tester")
join(me)
local s = game_.sessions[me]
local started, seen, deaths, hits, dodges, specials = os.clock(), #sent, 0, 0, 0, 0
local up = Vector3.new(0, 3, 0)
local function clock() local t = os.clock() - started return string.format("%d:%02d", t // 60, t % 60) end
local function say(text) print(clock() .. "  " .. text) end
local threats = {}
local pets, lastHits = 0, 0
local function listen()
	while seen < #sent do
		seen += 1
		local m = sent[seen]
		if m[1] == "Notice" then say("message: " .. tostring(m[3]))
		elseif m[1] == "Hatched" then say(`HATCHED {m[3]} ({Config.Creatures[m[3]].tier}), form {m[7]}`)
			if Journey.beastPower(s.data, m[3], Config) > Journey.beastPower(s.data, s.data.equipped, Config) then task.wait(0.15) remotes.Equip.OnServerEvent:Fire(me, m[3]) say("equips " .. m[3]) end
		elseif m[1] == "Fight" then
			local k = m[3]
			if k == "hurt" then hits += 1 elseif k == "perfect" then dodges += 1
			elseif k == "level" then say("LEVEL " .. m[4]) task.wait(0.12) remotes.Skill.OnServerEvent:Fire(me, "learn", ({ "might", "vigor", "swift", "fortune" })[math.random(4)])
			elseif k == "gear" then say(`gear: {Combat.Tiers[m[5]]} {m[4]} {m[6] and "worn" or "sold"}`)
			elseif k == "weapon" then say("weapon: " .. m[4])
			elseif k == "stage" then say(`STAGE {m[5]} opened`)
			elseif k == "broken" then say("boss guard broken")
			elseif k == "danger" or k == "line" or k == "wave" then table.insert(threats, { at = os.clock(), k = k, m = m }) end
		end
	end
end
local function step(goal, speed, stop)
	local dt = task.wait()
	listen()
	if me.Character.Humanoid.Health <= 0 then
		deaths += 1 say("KNOCKED OUT, waits to come back")
		repeat task.wait(0.1) until me.Character.Humanoid.Health > 0 and s.ready
		listen() task.wait(1)
		return false
	end
	local offset = (goal - at(me)) * Vector3.new(1, 0, 1)
	if offset.Magnitude > (stop or 1) then
		local p = at(me) + offset.Unit * math.min(offset.Magnitude, speed * dt)
		warp(me, Vector3.new(p.X, math.max(require(Shared.Zones).height(p.X, p.Z), 0) + 3, p.Z))
	end
	return true, offset.Magnitude
end
local function go(goal, stop)
	local ok, left
	repeat ok, left = step(goal, 16, stop) until not ok or left <= (stop or 1) + 0.5
	return ok
end
local function takeEgg()
	local nest
	for _, n in World.Nests do if n.kind == "Meadow" and eggNear(n.position) and (not nest or (n.position - at(me)).Magnitude < (nest.position - at(me)).Magnitude) then nest = n end end
	if not nest then return end
	say("goes for an egg")
	if not go(nest.position, 5) then return end
	local grab = eggNear(nest.position)
	if grab then task.wait(0.8) grab(me) end
	go(game_.plots[s.plot].center, 2) task.wait(0.4) listen()
end
local function fight(boss)
	local _, zone = Journey.place(s.data.stage)
	local best
	for _, foe in Wild.foes do
		if foe.zone == zone and not foe.dead and not foe.invader and (foe.boss == true) == boss and (not best or (foe.at - at(me)).Magnitude < (best.at - at(me)).Magnitude) then best = foe end
	end
	if not best then task.wait(1) listen() return end
	if boss then say("challenges " .. best.title) end
	local t0, side = nil, math.random() * 6
	while not best.dead and os.clock() - started < PROFILE.minutes * 60 do
		local goal = best.at + Vector3.new(math.cos(side), 0, math.sin(side)) * (4 + best.scale * 2)
		local ok, left = step(goal, 16, 2)
		if not ok then return end
		if left < 14 then t0 = t0 or os.clock() if math.random() < 0.5 then remotes.Skill.OnServerEvent:Fire(me, "swing") end end
		if t0 and os.clock() > (s.specialReady or 0) and math.random() < PROFILE.special * 0.05 then remotes.Skill.OnServerEvent:Fire(me, "special") specials += 1 end
		for i = #threats, 1, -1 do
			local th = threats[i]
			local lands = th.k == "danger" and th.m[6] or th.k == "line" and th.m[8] or th.m[6] + 0.3
			if os.clock() - th.at > math.max(PROFILE.react, lands - 0.2) then
				table.remove(threats, i)
				if PROFILE.react < lands and math.random() < PROFILE.dodge then remotes.Skill.OnServerEvent:Fire(me, "dodge") side += 1 end
			end
		end
	end
	if best.dead then say(string.format("%s falls after %.0f s", best.title, os.clock() - (t0 or os.clock()))) end
end
say("arrives at home, step " .. s.data.step)
takeEgg()
if s.data.step == 3 then task.wait(2) remotes.UsePower.OnServerEvent:Fire(me) say("uses the power") end
while os.clock() - started < PROFILE.minutes * 60 do
	if math.random() < PROFILE.idle then say("stands around") for _ = 1, 40 do if not step(at(me), 0) then break end task.wait(0.1) end end
	while s.data.coins >= Journey.trainCost(s.data.train) do local had = s.data.train task.wait(0.15) remotes.Train.OnServerEvent:Fire(me) if s.data.train == had then break end say("trains to " .. s.data.train) end
	if s.data.step < 4 or math.random() < PROFILE.eggs * 0.3 then takeEgg() if s.data.step == 3 then remotes.UsePower.OnServerEvent:Fire(me) say("uses the power") end
	else fight(s.data.hunts >= Journey.hunts(s.data.stage)) end
end
local d = s.data
say(`END stage {d.stage}, level {d.level}, coins {math.floor(d.coins)}, training {d.train}, using {d.equipped}, power {Journey.short(Journey.power(d, Config))} (advised {Journey.short(Journey.advised(d.stage))})`)
say(`{deaths} knock-outs, {hits} hits taken, {dodges} perfect dodges, {specials} specials`)
return 0
