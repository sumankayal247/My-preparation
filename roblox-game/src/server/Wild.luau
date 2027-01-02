-- Everything that fights: cursed beasts in every area, their bosses, hidden chests and the
-- timed events. Health is kept as a share, and each player's hits count by how their power
-- compares with the stage they are on, so beginners and veterans can hunt side by side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Attacks = require(Shared.Attacks)
local Bosses = require(script.Parent.Bosses)
local Build = require(Shared.Build)
local Combat = require(Shared.Combat)
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Rules = require(Shared.Rules)
local Nature = require(Shared.Nature)
local World = require(Shared.World)
local Zones = require(Shared.Zones)

local Wild = { foes = {}, event = nil, chests = {}, coins = {} }
local FLAT = Vector3.new(1, 0, 1)
local EGG = { Meadow = "Meadow", Blossom = "Meadow", Marsh = "Meadow", Frost = "Cave", Hollow = "Cave", Canyon = "Cave", Ember = "Tower", Moor = "Tower" }
local TALL = 9 -- nobody fights from higher above a foe than this, plus its size
local ctx -- what Main lends us: sessions, rootOf, hidden, tell, fight, reward, quest, hatch, act, sync
local people = {} -- { player, s, root, humanoid, at } for everyone who can fight this step

-- places -----------------------------------------------------------------

-- an open, dry, fairly level spot in an area, away from nests, bosses, camps and the lair.
-- With a middle it stays within reach of that; test(x, z) may refuse a spot
local function openSpot(zone, room, middle, reach, test)
	local camp = Zones.Camps[zone]
	for _ = 1, 500 do
		local x, z
		if middle then
			local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * reach
			x, z = middle.X + math.cos(a) * r, middle.Z + math.sin(a) * r
		else
			x, z = camp.x + math.random(-330, 330), camp.z + math.random(-300, 300)
		end
		local p = Vector3.new(x, 0, z)
		local height = Zones.height(x, z)
		local good = z < -66 and Zones.at(x, z) == zone and Zones.shore(x, z) < -18 and height >= 0 and (p - World.Lair).Magnitude > 44 and not Zones.campAt(x, z, 48)
		good = good and math.abs(Zones.height(x + 6, z) - height) < 2.6 and math.abs(Zones.height(x - 6, z) - height) < 2.6 and math.abs(Zones.height(x, z + 6) - height) < 2.6 and math.abs(Zones.height(x, z - 6) - height) < 2.6
		good = good and Nature.clear(x, z, room * 0.3) and (not test or test(x, z))
		for _, nest in World.Nests do
			good = good and (nest.position * FLAT - p).Magnitude > 28
		end
		for _, other in Journey.Zones do
			good = good and (other.arena - p).Magnitude > 24
		end
		for _, pond in Zones.Ponds do
			good = good and (Vector3.new(pond.x, 0, pond.z) - p).Magnitude > pond.r + 5
		end
		if good then
			local spot = Vector3.new(x, Zones.height(x, z), z)
			local free = true
			for _, item in workspace:GetPartBoundsInBox(CFrame.new(spot + Vector3.new(0, room / 2 + 1, 0)), Vector3.new(room, room, room)) do
				free = free and not item.CanCollide
			end
			if free then
				return spot
			end
		end
	end
	return middle or Journey.Zones[zone].arena + Vector3.new(0, 0, 24)
end

-- foes -------------------------------------------------------------------

local function addFoe(info)
	local foe = info
	foe.health, foe.hurt, foe.yaw, foe.nextHit, foe.lastHurt, foe.moves, foe.guard = 1, {}, math.random() * 6, 0, 0, 0, 1
	foe.at = foe.home
	foe.goal = foe.home
	local marker = Build.part(workspace, Vector3.one, CFrame.new(foe.home), Color3.new(), { transparency = 1, solid = false, shadow = false, name = "Foe" })
	marker:SetAttribute("Beast", foe.beast)
	marker:SetAttribute("Scale", foe.scale)
	marker:SetAttribute("Title", foe.title)
	marker:SetAttribute("Boss", foe.boss == true)
	marker:SetAttribute("Zone", foe.zone)
	marker:SetAttribute("Health", 1)
	marker:SetAttribute("Act", 0)
	marker:SetAttribute("Guard", 1)
	marker:AddTag("Foe")
	foe.marker = marker
	table.insert(Wild.foes, foe)
	return foe
end

-- the stage a player fights this foe at
local function stageFor(foe, data)
	return foe.invader and data.stage or Journey.stageIn(data.stage, foe.zone)
end

local function near(position, distance)
	local list = {}
	for _, person in people do
		if (person.at - position * FLAT).Magnitude < distance then
			table.insert(list, person)
		end
	end
	return list
end

local function show(position, ...)
	for _, person in near(position, 130) do
		ctx.fight(person.player, ...)
	end
end

local wearGuard
local function hurtPlayer(person, foe, amount)
	local s, now = person.s, os.clock()
	if not s.ready or person.humanoid.Health <= 0 or now < (s.safe or 0) then
		return
	end
	if now < (s.dodging or 0) then
		-- slipped away at the last moment: every hit is critical for a while
		if now >= (s.focus or 0) - 3 then
			s.focus = now + 4
			s.specialReady = math.max((s.specialReady or 0) - 3, now)
			ctx.fight(person.player, "perfect", s.specialReady - now)
			wearGuard(foe, Combat.Guard.dodge, now)
		end
		return
	end
	s.combo = (s.combo or 0) // 2
	ctx.fight(person.player, "hurt", foe.at, s.combo)
	local edge = Journey.edge(Journey.power(s.data, Config), stageFor(foe, s.data))
	s.hurtAt = os.clock()
	local harm = math.clamp(amount / edge, amount * 0.4, amount * 2.2)
	if s.data.level < 3 and s.data.stage == 1 and person.humanoid.Health - harm < 1 then
		-- beginners are never knocked out: their beast steps in
		person.humanoid.Health = 1
		s.safe = now + 4
		ctx.tell(person.player, "Your beast saved you! Step back and heal.", "caught")
		return
	end
	person.humanoid:TakeDamage(harm)
	if person.humanoid.Health <= 0 then
		ctx.tell(person.player, `{foe.title} knocked you out. Train, or hunt more to level up!`, "caught")
	end
end

local function fell(foe)
	foe.dead = os.clock()
	foe.health, foe.guard = 0, 1
	foe.broken, foe.ticks, foe.stunned, foe.slowed, foe.statusEnds, foe.dash, foe.busy = nil, nil, nil, nil, nil, nil, nil
	for name, value in { Status = false, Broken = false, Angry = false, Guard = 1 } do
		foe.marker:SetAttribute(name, value or nil)
	end
	foe.marker:SetAttribute("Health", 0)
	show(foe.at, "down", foe.at, foe.scale, foe.boss == true)
	local event = Wild.event
	for player, share in foe.hurt do
		local s = ctx.sessions[player]
		if not s or not s.ready or share < (foe.boss and 0.05 or 0.15) then
			continue
		end
		local stage = stageFor(foe, s.data)
		local worth = Journey.Worth[foe.invader and "titan" or foe.boss and "boss" or foe.alpha and "alpha" or "wild"]
		if Wild.night then
			worth *= 1.5
		end
		if event and event.name == "BloodMoon" then
			worth *= 2
		end
		local base = Rules.base(s.data, Config)
		ctx.reward(player, Journey.prize(stage, base) * worth, Journey.xp(stage) * worth, foe.at)
		local strong = foe.boss or foe.alpha
		if math.random() < Combat.GearChance[foe.invader and "titan" or foe.boss and "boss" or foe.alpha and "alpha" or "wild"] then
			ctx.gear(player, stage, Combat.GearOdds[strong and "boss" or "wild"])
		end
		if foe.invader then
			Wild.joined(player, 1)
			ctx.quest(player, "boss")
			if share >= Journey.EGG_SHARE and math.random() < Journey.EggChance.titan then
				ctx.hatch(player, "Boss")
			end
		elseif foe.boss then
			ctx.quest(player, "boss")
			-- winning ground takes a fair part in the fight, not one bite
			local won = share >= 0.2 and Journey.conquer(s.data, foe.zone)
			if won then
				ctx.reward(player, Journey.coins(stage) * Journey.Worth.firstWin, Journey.xp(stage) * 10, foe.at)
				ctx.fight(player, "stage", foe.title, s.data.stage)
				for tier, info in Config.Tiers do
					if info.from == s.data.stage then
						ctx.tell(player, `{tier} beasts have woken up. They can now hatch for you!`, "upgrade")
					end
				end
				for _, egg in Config.Eggs do
					if egg.from > 1 and egg.from == s.data.stage then
						ctx.tell(player, `{egg.name}s are open to you now!`, "upgrade")
					end
				end
			end
			if won or (share >= Journey.EGG_SHARE and math.random() < Journey.EggChance.boss) then
				ctx.hatch(player, won and Journey.bossEgg(stage) or "Boss")
			end
		else
			ctx.quest(player, "hunt")
			ctx.bounty(player)
			if Journey.hunted(s.data, foe.zone) and s.data.hunts == Journey.hunts(s.data.stage) then
				ctx.tell(player, `{Journey.Zones[foe.zone].boss} is ready for you. Find the burning circle!`, "roar")
			end
			if event and event.name == "BloodMoon" then
				Wild.joined(player, 3)
			end
			if math.random() < Journey.EggChance.wild then
				ctx.tell(player, "It was guarding an egg!", "grab")
				ctx.hatch(player, EGG[foe.zone])
			end
		end
		ctx.sync(player)
	end
	foe.hurt = {}
end

-- hitting ----------------------------------------------------------------

local function setStatus(foe, kind, now, person, beast)
	local info = Combat.Status[kind]
	if not info.seconds then
		return
	end
	foe.marker:SetAttribute("Status", kind)
	foe.statusEnds = now + info.seconds * (foe.boss and kind == "stun" and 0 or 1)
	if kind == "stun" and not foe.boss then
		foe.stunned = now + info.seconds
	elseif kind == "slow" then
		foe.slowed = now + info.seconds
	elseif info.bites then
		foe.ticks = { person = person, beast = beast, left = math.floor(info.seconds), every = 1, next = now + 1, bites = info.bites / math.floor(info.seconds) }
	end
end

function wearGuard(foe, amount, now)
	if not foe.boss or foe.dead or now < (foe.broken or 0) then
		return
	end
	foe.guard = math.max(foe.guard - amount, 0)
	if foe.guard == 0 then
		foe.broken = now + Combat.BREAK_SECONDS
		foe.dash, foe.busy, foe.nextHit = nil, nil, foe.broken + 1
		foe.marker:SetAttribute("Broken", true)
		show(foe.at, "broken", foe.marker)
	end
	foe.marker:SetAttribute("Guard", foe.guard)
end

-- every hit from a player's side lands here. bites is its strength; kind is bite, special, tick, swing (their own weapon)
-- or help (from a second or third beast). beast is who strikes, the leader unless told otherwise
local function land(person, foe, bites, kind, now, beast)
	local s = person.s
	local data = s.data
	beast = beast or data.equipped
	local lead = kind == "bite" or kind == "special" or kind == "swing" -- helpers and poison build no combos
	local mine = Combat.Moves[beast].element
	local match = kind == "swing" and 1 or Combat.matchup(mine, Combat.Moves[foe.beast].element)
	local crit = lead and (now < (s.focus or 0) or math.random() < 0.1)
	if lead then
		s.combo = now < (s.comboEnds or 0) and s.combo + 1 or 1
		s.comboEnds = now + Combat.COMBO_TIME
	end
	local times = bites * match * (crit and 2 or 1) * Combat.comboBonus(s.combo or 0) * (now < (foe.broken or 0) and 2 or 1)
	local power = Journey.power(data, Config) * Journey.beastPower(data, beast, Config) / Journey.beastPower(data, data.equipped, Config)
	local hits = foe.invader and Journey.BOSS_HITS * 2.5 or foe.boss and Journey.BOSS_HITS or Journey.HITS * (foe.alpha and 3 or 1)
	local share = math.min(Journey.edge(power, stageFor(foe, data)) / hits * times, foe.health)
	foe.health -= share
	foe.hurt[person.player] = (foe.hurt[person.player] or 0) + share
	foe.lastHurt = now
	s.fighting = now
	ctx.fight(person.player, "hit", foe.marker, Journey.short(power * times * (0.94 + math.random() * 0.12)), crit, kind, match, s.combo or 0, beast)
	if foe.health <= 1e-6 then
		fell(foe)
		return
	end
	foe.marker:SetAttribute("Health", foe.health)
	if lead then
		wearGuard(foe, (kind == "bite" or kind == "swing") and Combat.Guard[kind] or mine == "Storm" and Combat.Guard.storm or Combat.Guard.special, now)
	end
end

local function nearestFoe(position, reach, height)
	local best, nearest
	for _, foe in Wild.foes do
		if not foe.dead and height < foe.at.Y + (foe.boss and Attacks.TALL or TALL + foe.scale * 2) then -- no hitting a boss from where it can't hit back
			local distance = (foe.at * FLAT - position).Magnitude - foe.scale * 1.6
			if distance < reach and (not nearest or distance < nearest) then
				best, nearest = foe, distance
			end
		end
	end
	return best
end

-- each player's beast bites the nearest foe by itself; a power makes one bite four times as strong
local function bite(person, now)
	local s = person.s
	if now < (s.nextBite or 0) then
		return
	end
	local best = nearestFoe(person.at, Config.BiteRange, person.root.Position.Y)
	if not best then
		return
	end
	s.nextBite = now + Config.BiteEvery
	local strength = s.special and 4 or 1
	s.special = nil
	ctx.act(person.player)
	land(person, best, strength, "bite", now)
	local team = Rules.team(s.data, Rules.slots(s.packs), Config)
	for i, share in Config.Helpers do
		if team[i + 1] then
			task.delay(0.22 * i, function()
				if s.ready and ctx.sessions[person.player] == s and not best.dead and not best.gone and s.data.creatures[team[i + 1]] then
					land(person, best, share, "help", os.clock(), team[i + 1])
				end
			end)
		end
	end
end

local function personOf(player)
	local s = ctx.sessions[player]
	local root, humanoid = ctx.rootOf(player)
	return s and s.ready and root and { player = player, s = s, root = root, humanoid = humanoid, at = root.Position * FLAT } or nil
end

-- the player's own button: their beast's special move at the nearest foe
function Wild.special(player)
	local person, now = personOf(player), os.clock()
	if not person or person.s.data.step < 3 or person.s.carrying or now < (person.s.specialReady or 0) then
		return
	end
	local s = person.s
	local target = nearestFoe(person.at, Combat.SPECIAL_REACH, person.root.Position.Y)
	if not target then
		return
	end
	local wait = Combat.cooldown(s.data)
	s.specialReady = now + wait
	s.nextBite = now + 0.9
	ctx.fight(player, "cooldown", wait)
	local beast, level = s.data.equipped, s.data.level
	show(target.at, "special", player.UserId, beast, target.at, Combat.rank(level))
	task.delay(Combat.SPECIAL_AT, function()
		if not s.ready or ctx.sessions[player] ~= s or person.humanoid.Health <= 0 then
			return
		end
		local when = os.clock()
		local status = Combat.Elements[Combat.Moves[beast].element].status
		local center = target.at
		local struck = false
		for _, foe in table.clone(Wild.foes) do
			if not foe.dead and ((foe.at - center) * FLAT).Magnitude < Combat.SPECIAL_RADIUS + foe.scale then
				-- the one aimed at takes it all, the others most of it
				land(person, foe, Combat.specialHits(level) * (foe == target and 1 or 0.7), "special", when, beast)
				struck = true
				if not foe.dead then
					setStatus(foe, status, when, person, beast)
				end
			end
		end
		if struck and status == "drain" then
			person.humanoid.Health = math.min(person.humanoid.Health + person.humanoid.MaxHealth * Combat.Status.drain.heal, person.humanoid.MaxHealth)
		end
	end)
end

-- the player's own weapon, at the nearest foe in reach. Everyone near sees the swing, hit or not
function Wild.swing(player)
	local person, now = personOf(player), os.clock()
	if not person or person.s.data.step < 3 or person.s.carrying or now < (person.s.swingReady or 0) then
		return
	end
	local weapon = person.s.data.weapon
	local kind = Combat.Kinds[Combat.Weapons[weapon].kind]
	person.s.swingReady = now + kind.every * 0.9 -- a little slack for an uneven connection
	player:SetAttribute("Swing", (player:GetAttribute("Swing") or 0) + 1)
	local foe = nearestFoe(person.at, kind.reach + 3, person.root.Position.Y)
	if foe then
		land(person, foe, Combat.swing(weapon), "swing", now)
	end
end

function Wild.dodge(player)
	local person, now = personOf(player), os.clock()
	if not person or person.s.carrying or now < (person.s.dodgeReady or 0) then
		return
	end
	person.s.dodgeReady = now + Combat.DODGE_COOLDOWN
	person.s.dodging = now + Combat.DODGE_TIME
end

local function face(foe, spot)
	local d = (spot - foe.at) * FLAT
	if d.Magnitude > 0.1 then
		foe.yaw = math.atan2(-d.X, -d.Z)
	end
end

local function walk(foe, spot, speed, dt)
	local d = (spot - foe.at) * FLAT
	if d.Magnitude < 0.3 then
		return
	end
	face(foe, spot)
	local to = foe.at + d.Unit * math.min(speed * dt, d.Magnitude)
	if Zones.height(to.X, to.Z) < -0.3 or to.Z > World.Border - 6 then
		foe.goal = foe.home
		return -- they don't swim, and can't enter town
	end
	foe.at = Vector3.new(to.X, math.max(Zones.height(to.X, to.Z), 0), to.Z)
end

-- bosses -----------------------------------------------------------------

local live = {} -- shapes on their way, see shared/Attacks
local plans = {} -- { at, foe, move, run }: what a boss does later in the same move
local GAP = 1.3 -- a breath between two moves

local function busted(foe, now) -- fallen, gone or on its knees: whatever it had begun comes to nothing
	return foe.dead or foe.gone or now < (foe.broken or 0)
end

-- a spot a boss may move to: near home, on dry ground, out of town
local function within(foe, x, z)
	local off = Vector3.new(x, 0, z) - foe.home * FLAT
	if off.Magnitude > 34 then
		off = off.Unit * 34
	end
	x, z = foe.home.X + off.X, foe.home.Z + off.Z
	if Zones.height(x, z) < -0.3 or z > World.Border - 6 then
		x, z = foe.at.X, foe.at.Z
	end
	return Vector3.new(x, math.max(Zones.height(x, z), 0), z)
end

local function bossMove(foe, target, now)
	local angry = foe.health < 0.4
	if angry and not foe.angry then
		foe.marker:SetAttribute("Angry", true)
		show(foe.at, "angry", foe.marker)
	end
	foe.angry = angry
	local moves = Bosses[foe.invader and "Titan" or foe.zone]
	foe.moves += 1
	local move = moves[(foe.moves - 1) % #moves + 1]
	local hurt = {} -- one move can't hurt the same person twice at once
	local b = { foe = foe, target = target, angry = angry }
	local batch
	function b.aim()
		local d = b.target.at - foe.at * FLAT
		return d.Magnitude > 0.5 and math.atan2(d.X, d.Z) or foe.yaw + math.pi
	end
	function b.hit(a)
		a.x, a.z = a.x or foe.at.X, a.z or foe.at.Z
		a.began, a.past, a.foe, a.hurt = os.clock(), 0, foe, hurt
		table.insert(live, a)
		table.insert(batch, a)
	end
	function b.later(seconds, run)
		table.insert(plans, { at = os.clock() + seconds, foe = foe, run = run, send = b.send })
	end
	function b.dash(x, z, from, to, high)
		foe.dash = { goal = within(foe, x, z), from = os.clock() + from, to = os.clock() + to }
		face(foe, foe.dash.goal)
		if high then
			show(foe.at, "leap", foe.marker, from, to - from, high)
		elseif to < 0.1 then
			show(foe.at, "blink", foe.at, foe.dash.goal, foe.scale)
		end
	end
	-- everything begun together travels to the phones in one message
	function b.send(run)
		batch = {}
		b.target = { at = target.root.Parent and target.root.Position * FLAT or b.target.at } -- where they are by now
		run(b)
		if #batch > 0 then
			local list = {}
			for i, a in batch do
				local copy = table.clone(a)
				copy.began, copy.past, copy.foe, copy.hurt = nil, nil, nil, nil
				list[i] = copy
			end
			show(foe.at, "strike", foe.marker, list)
		end
	end
	local busy = 0
	foe.marker:SetAttribute("Move", move[1])
	foe.marker:SetAttribute("Act", foe.moves)
	b.send(function()
		busy = move[2](b)
	end)
	foe.busy = now + busy
	foe.nextHit = now + busy + (angry and GAP * 0.6 or GAP)
end

local function stepAttacks(now)
	for i = #plans, 1, -1 do
		local plan = plans[i]
		if busted(plan.foe, now) then
			table.remove(plans, i)
		elseif now >= plan.at then
			table.remove(plans, i)
			plan.send(plan.run)
		end
	end
	for i = #live, 1, -1 do
		local a = live[i]
		local past = now - a.began
		if busted(a.foe, now) or a.past > Attacks.ends(a) then
			live[i] = live[#live]
			live[#live] = nil
			continue
		end
		if past > a.delay then
			for _, person in people do
				local spot = person.root.Parent and person.root.Position
				if spot and now >= (a.hurt[person.player] or 0) and not person.camp and Attacks.struck(a, a.past, past, spot.X, spot.Z, spot.Y - math.max(Zones.height(spot.X, spot.Z), 0)) then
					a.hurt[person.player] = now + 0.7
					hurtPlayer(person, a.foe, a.damage)
				end
			end
		end
		a.past = past
	end
end

local function stepFoe(foe, now, dt)
	if now < (foe.sleeps or 0) then
		return
	end
	if foe.dead then
		if not foe.invader and now - foe.dead > (foe.boss and Config.BossRespawn or Config.WildRespawn) then
			foe.dead = nil
			foe.health, foe.angry = 1, false
			if not foe.boss then -- now and then an alpha comes back instead
				foe.alpha = math.random() < Journey.ALPHA
				foe.marker:SetAttribute("Scale", foe.scale * (foe.alpha and 1.6 or 1))
				foe.marker:SetAttribute("Title", (foe.alpha and "Alpha " or "") .. foe.title)
			end
			foe.at, foe.goal = foe.home, foe.home
			foe.marker.CFrame = CFrame.new(foe.at)
			foe.marker:SetAttribute("Health", 1)
		end
		return
	end
	if foe.ticks and now >= foe.ticks.next then
		local ticks = foe.ticks
		ticks.left -= 1
		ticks.next = now + ticks.every
		if ticks.left <= 0 then
			foe.ticks = nil
		end
		if ctx.sessions[ticks.person.player] == ticks.person.s and ticks.person.s.ready then
			land(ticks.person, foe, ticks.bites, "tick", now, ticks.beast)
			if foe.dead then
				return
			end
		end
	end
	if foe.statusEnds and now > foe.statusEnds then
		foe.statusEnds = nil
		foe.marker:SetAttribute("Status", nil)
	end
	if foe.broken then
		if now < foe.broken then
			return -- on its knees
		end
		foe.broken, foe.guard = nil, 1
		foe.marker:SetAttribute("Broken", nil)
		foe.marker:SetAttribute("Guard", 1)
	end
	if now < (foe.stunned or 0) then
		return
	end
	if foe.dash then
		local dash = foe.dash
		if now >= dash.to then
			foe.at, foe.dash = dash.goal, nil
		elseif now >= dash.from then
			foe.at = foe.at:Lerp(dash.goal, math.min(dt / (dash.to - now + dt), 1))
		end
	end
	local slow = now < (foe.slowed or 0) and 0.4 or 1
	local target, best
	local watching = false
	local leash = foe.boss and 30 or 42
	for _, person in people do
		local distance = (person.at - foe.at * FLAT).Magnitude
		watching = watching or distance < 150
		local sight = foe.hurt[person.player] and 45 or foe.boss and 22 or Wild.night and 23 or 17
		if distance < sight and (person.at - foe.home * FLAT).Magnitude < leash + 8 and person.root.Position.Y < foe.at.Y + 14 and not ctx.hidden(person.s) and not person.camp then
			if not best or distance < best then
				target, best = person, distance
			end
		end
	end
	if foe.health < 1 and now - foe.lastHurt > (foe.boss and 30 or 9) then -- time to come back after a knock-out
		foe.health, foe.hurt, foe.guard, foe.angry = 1, {}, 1, false
		foe.marker:SetAttribute("Health", 1)
		foe.marker:SetAttribute("Guard", 1)
		foe.marker:SetAttribute("Angry", nil)
	end
	if not watching then
		-- nobody to see it, nothing to send: most of the wild sleeps, and looks up twice a second
		foe.sleeps = not foe.ticks and foe.health == 1 and now + 0.4 + math.random() * 0.2 or nil
		return
	end
	local reach = 3.5 + foe.scale * 1.7
	if target then
		if now < (foe.busy or 0) then
			-- it stands its ground until its move is over
		elseif best > reach then
			if (foe.at - foe.home).Magnitude < leash or (target.at - foe.home * FLAT).Magnitude < (foe.at - foe.home).Magnitude then
				walk(foe, target.at, (foe.boss and 8 or Wild.night and 13 or 11) * slow, dt)
			end
		else
			face(foe, target.at)
		end
		if now >= foe.nextHit then
			if foe.boss then
				bossMove(foe, target, now)
			elseif best <= reach + 1 then
				foe.nextHit = now + 1.7 / slow ^ 0.5
				foe.moves += 1
				foe.marker:SetAttribute("Act", foe.moves)
				task.delay(0.42, function()
					if not foe.dead and os.clock() >= (foe.stunned or 0) and (target.root.Position * FLAT - foe.at * FLAT).Magnitude < reach + 3 then
						hurtPlayer(target, foe, (foe.alpha and 14 or 7) * (Wild.night and 1.3 or 1))
					end
				end)
			end
		end
	else
		if ((foe.goal - foe.at) * FLAT).Magnitude < 1.5 and now > (foe.rest or 0) then
			foe.rest = now + 3 + math.random() * 5
			local a, r = math.random() * 6.28, math.random() * (foe.boss and 6 or 12)
			foe.goal = foe.home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		end
		walk(foe, foe.goal, 4, dt)
	end
	local cf = CFrame.new(foe.at) * CFrame.Angles(0, foe.yaw, 0)
	if cf ~= foe.marker.CFrame then
		foe.marker.CFrame = cf
	end
end

-- chests -----------------------------------------------------------------

local function placeChest(zone, number)
	local spot = openSpot(zone, 4)
	local chest = Build.chest(CFrame.new(spot) * CFrame.Angles(0, math.random() * 6, 0), workspace)
	chest:AddTag("Chest")
	Wild.chests[zone .. number] = chest
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by client/Prompts
	prompt.ActionText = "Open"
	prompt.ObjectText = "Hidden chest"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = chest.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local s = ctx.sessions[player]
		local root = ctx.rootOf(player)
		if not s or not s.ready or not root or not chest.Parent or (root.Position - spot).Magnitude > 16 then
			return
		end
		chest:Destroy()
		local stage = Journey.stageIn(s.data.stage, zone)
		ctx.reward(player, Journey.coins(stage) * 10, Journey.xp(stage) * 6, spot)
		ctx.weapon(player)
		ctx.quest(player, "chest")
		ctx.sync(player)
		task.delay(math.random(45, 90), placeChest, zone, number)
	end)
end

-- events -----------------------------------------------------------------

Wild.night = nil
Wild.Events = {
	{ name = "CoinRain", title = "Coin Rain", note = "Grab coins around the plaza and the meadow!" },
	{ name = "BloodMoon", title = "Blood Moon", note = "Wild beasts give double coins and XP!" },
	{ name = "Invasion", title = "Titan Invasion", note = "A titan is in the meadow. Fight it together!" },
	{ name = "LuckyEggs", title = "Lucky Eggs", note = "Special forms are 5 times as likely!" },
}

-- counts toward "join an event" once a player has done enough
function Wild.joined(player, need)
	local event, s = Wild.event, ctx.sessions[player]
	if event and s then
		event.points[player] = (event.points[player] or 0) + 1
		if event.points[player] == need then
			ctx.quest(player, "event")
			ctx.sync(player)
		end
	end
end

local function dropCoin()
	local x, z = math.random(-60, 60), math.random(-125, 34)
	local spot = Vector3.new(x, math.max(Zones.height(x, z), 0) + 2, z)
	local coin = Build.disc(workspace, 0.4, 2.6, CFrame.new(spot) * CFrame.Angles(math.pi / 2, 0, 0), Color3.fromRGB(255, 205, 60), { material = "Metal", solid = false, shadow = false, name = "Coin" })
	coin:AddTag("Coin")
	Wild.coins[coin] = spot
end

function Wild.begin(index)
	local info = Wild.Events[index]
	Wild.event = { name = info.name, points = {}, ends = os.clock() + Config.EventLength }
	ReplicatedStorage:SetAttribute("EventEnds", workspace:GetServerTimeNow() + Config.EventLength)
	ReplicatedStorage:SetAttribute("Event", info.name)
	ReplicatedStorage:SetAttribute("EventTitle", info.title)
	for player, s in ctx.sessions do
		if s.ready then
			ctx.fight(player, "event", info.title, info.note)
		end
	end
	if info.name == "CoinRain" then
		for _ = 1, 45 do
			dropCoin()
		end
	elseif info.name == "Invasion" then
		local beast = ({ "Magmaw", "Infernyx", "Dreadlich", "Obsidior", "Ragnaroth", "Solarion" })[math.random(6)]
		addFoe({ beast = beast, scale = 4.2, title = "Titan " .. beast, boss = true, invader = true, zone = "Meadow", home = World.Titan })
	end
end

function Wild.finish()
	Wild.event = nil
	ReplicatedStorage:SetAttribute("Event", nil)
	for coin in Wild.coins do
		coin:Destroy()
	end
	table.clear(Wild.coins)
	for i = #Wild.foes, 1, -1 do
		local foe = Wild.foes[i]
		if foe.invader then
			foe.gone = true
			foe.marker:Destroy()
			table.remove(Wild.foes, i)
		end
	end
end

-- running ----------------------------------------------------------------

function Wild.step(dt)
	local now = os.clock()
	local night = Journey.isNight(workspace:GetServerTimeNow())
	if night ~= Wild.night then
		local first = Wild.night == nil
		Wild.night = night
		for player, s in ctx.sessions do
			if s.ready and not first then
				ctx.tell(player, night and "Night falls. Wild beasts are fiercer and pay 50% more!" or "The sun is up. The wild calms down.", night and "roar" or nil)
			end
		end
	end
	table.clear(people)
	for player, s in ctx.sessions do
		local root, humanoid = ctx.rootOf(player)
		if s.ready and root and s.data.step >= 3 then
			table.insert(people, { player = player, s = s, root = root, humanoid = humanoid, at = root.Position * FLAT, camp = Zones.campAt(root.Position.X, root.Position.Z) })
		end
	end
	for _, person in people do
		if person.root.Position.Y - math.max(Zones.height(person.at.X, person.at.Z), 0) < 24 then
			bite(person, now)
		end
		for coin, spot in Wild.coins do
			if (spot * FLAT - person.at).Magnitude < 4.5 then
				Wild.coins[coin] = nil
				coin:Destroy()
				ctx.reward(person.player, math.ceil(Journey.coins(person.s.data.stage) * 0.6), 0, spot)
				Wild.joined(person.player, 5)
				dropCoin()
			end
		end
	end
	for _, foe in Wild.foes do
		stepFoe(foe, now, dt)
	end
	stepAttacks(now)
end

function Wild.start(context)
	ctx = context
	for _, name in Journey.Order do
		local zone = Journey.Zones[name]
		-- packs all over the area; the first two of the first area wait right outside town
		local middles = name == "Meadow" and { Vector3.new(-62, 0, -150), Vector3.new(128, 0, -165) } or {}
		local gentle = name == "Meadow" or name == "Blossom" -- beginners meet them one at a time
		for pack = 1, Config.Packs do
			local middle = middles[pack] or openSpot(name, 8, nil, nil, function(x, z)
				local road = Zones.road(x, z)
				for _, other in middles do
					if (other - Vector3.new(x, 0, z)).Magnitude < 74 then
						return false
					end
				end
				return road > 16 and road < 170
			end)
			middles[pack] = middle * FLAT
			for i = 1, Config.PackSize do
				local beast = zone.wild[(pack + i) % #zone.wild + 1]
				local home = openSpot(name, 6, middle * FLAT, gentle and 48 or 30, function(x, z)
					for _, other in Wild.foes do
						if (other.home * FLAT - Vector3.new(x, 0, z)).Magnitude < (gentle and 24 or 15) then
							return false
						end
					end
					return true
				end)
				addFoe({ beast = beast, scale = math.max(Config.Creatures[beast].scale, Config.WildSize) * (1.15 + (pack + i) % 4 * 0.08), title = "Cursed " .. beast, zone = name, home = home })
			end
		end
		addFoe({ beast = zone.beast, scale = 2.7, title = zone.boss, boss = true, zone = name, home = zone.arena })
		for number = 1, Config.Chests do
			placeChest(name, number)
		end
	end
	task.spawn(function()
		local index = 0
		while true do
			ReplicatedStorage:SetAttribute("EventNext", workspace:GetServerTimeNow() + Config.EventGap)
			task.wait(Config.EventGap)
			index = index % #Wild.Events + 1
			Wild.begin(index)
			task.wait(Config.EventLength)
			Wild.finish()
		end
	end)
end

return Wild
