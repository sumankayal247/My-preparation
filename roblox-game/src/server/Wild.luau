-- Everything that fights: cursed beasts in every area, their bosses, hidden chests and the
-- timed events. Health is kept as a share, and each player's hits count by how their power
-- compares with the stage they are on, so beginners and veterans can hunt side by side.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local World = require(Shared.World)
local Zones = require(Shared.Zones)

local Wild = { foes = {}, event = nil, chests = {}, coins = {} }
local FLAT = Vector3.new(1, 0, 1)
local EGG = { Meadow = "Meadow", Blossom = "Meadow", Marsh = "Meadow", Frost = "Cave", Hollow = "Cave", Canyon = "Cave", Ember = "Tower", Moor = "Tower" }
local ctx -- what Main lends us: sessions, rootOf, hidden, tell, fight, reward, quest, hatch, act, sync
local people = {} -- { player, s, root, humanoid, at } for everyone who can fight this step

-- places -----------------------------------------------------------------

-- an open, dry spot in an area, away from nests, bosses and the lair
local function openSpot(zone, room)
	for _ = 1, 400 do
		local x, z = math.random(-164, 164), math.random(-352, -60)
		local p = Vector3.new(x, 0, z)
		local good = Zones.at(x, z) == zone and Zones.height(x, z) >= 0 and (p - World.Lair).Magnitude > 44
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
	return Journey.Zones[zone].arena + Vector3.new(0, 0, 22)
end

-- foes -------------------------------------------------------------------

local function addFoe(info)
	local foe = info
	foe.health, foe.hurt, foe.yaw, foe.nextHit, foe.lastHurt, foe.moves = 1, {}, math.random() * 6, 0, 0, 0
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

local function hurtPlayer(person, foe, amount)
	local s = person.s
	if not s.ready or person.humanoid.Health <= 0 then
		return
	end
	local edge = Journey.edge(Journey.power(s.data, Config), stageFor(foe, s.data))
	s.hurtAt = os.clock()
	person.humanoid:TakeDamage(math.clamp(amount / edge, amount * 0.3, amount * 2.2))
	if person.humanoid.Health <= 0 then
		ctx.tell(person.player, `{foe.title} knocked you out. Train, or hunt more to level up!`, "caught")
	end
end

local function fell(foe)
	foe.dead = os.clock()
	foe.health = 0
	foe.marker:SetAttribute("Health", 0)
	show(foe.at, "down", foe.at, foe.scale, foe.boss == true)
	local event = Wild.event
	for player, share in foe.hurt do
		local s = ctx.sessions[player]
		if not s or not s.ready or share < (foe.boss and 0.05 or 0.15) then
			continue
		end
		local stage = stageFor(foe, s.data)
		local worth = foe.invader and 30 or foe.boss and 15 or foe.alpha and 5 or 1
		if Wild.night then
			worth *= 1.5
		end
		if event and event.name == "BloodMoon" then
			worth *= 2
		end
		ctx.reward(player, Journey.coins(stage) * worth, Journey.xp(stage) * worth, foe.at)
		if foe.invader then
			Wild.joined(player, 1)
			ctx.quest(player, "boss")
			if math.random() < 0.35 then
				ctx.hatch(player, "Boss")
			end
		elseif foe.boss then
			ctx.quest(player, "boss")
			-- winning ground takes a fair part in the fight, not one bite
			local won = share >= 0.2 and Journey.conquer(s.data, foe.zone)
			if won then
				ctx.reward(player, Journey.coins(stage) * 20, Journey.xp(stage) * 10, foe.at)
				ctx.fight(player, "stage", foe.title, s.data.stage)
			end
			if won or math.random() < 0.12 then
				ctx.hatch(player, "Boss")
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
			if math.random() < 0.01 then
				ctx.tell(player, "It was guarding an egg!", "grab")
				ctx.hatch(player, EGG[foe.zone])
			end
		end
		ctx.sync(player)
	end
	foe.hurt = {}
end

-- each player's beast bites the nearest foe by itself; a power makes one bite four times as strong
local function bite(person, now)
	local s = person.s
	if now < (s.nextBite or 0) then
		return
	end
	local best, nearest
	for _, foe in Wild.foes do
		if not foe.dead then
			local distance = (foe.at * FLAT - person.at).Magnitude - foe.scale * 1.6
			if distance < Config.BiteRange and (not nearest or distance < nearest) then
				best, nearest = foe, distance
			end
		end
	end
	if not best then
		return
	end
	s.nextBite = now + Config.BiteEvery
	s.fighting = now
	local power = Journey.power(s.data, Config)
	local times = (s.special and 4 or 1) * (math.random() < 0.1 and 2 or 1)
	s.special = nil
	local hits = best.invader and Journey.BOSS_HITS * 2.5 or best.boss and Journey.BOSS_HITS or Journey.HITS * (best.alpha and 3 or 1)
	local share = math.min(Journey.edge(power, stageFor(best, s.data)) / hits * times, best.health)
	best.health -= share
	best.hurt[person.player] = (best.hurt[person.player] or 0) + share
	best.lastHurt = now
	ctx.act(person.player)
	ctx.fight(person.player, "hit", best.marker, Journey.short(power * times * (0.92 + math.random() * 0.16)), times > 1)
	if best.health <= 1e-6 then
		fell(best)
	else
		best.marker:SetAttribute("Health", best.health)
	end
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

-- a marked circle that strikes a moment later: seen by everyone near, and possible to dodge
local function strike(foe, spot, radius, delay, damage)
	spot = Vector3.new(spot.X, math.max(Zones.height(spot.X, spot.Z), 0), spot.Z)
	show(spot, "danger", spot, radius, delay)
	task.delay(delay, function()
		if foe.dead or foe.gone then
			return
		end
		for _, person in near(spot, radius) do
			if person.root.Parent and person.root.Position.Y < spot.Y + 9 then
				hurtPlayer(person, foe, damage)
			end
		end
	end)
end

local function bossMove(foe, target, now)
	local angry = foe.health < 0.4
	foe.nextHit = now + (angry and 1.9 or 2.8)
	foe.moves += 1
	foe.marker:SetAttribute("Act", foe.moves)
	local kind = foe.moves % 3
	if kind == 1 then
		strike(foe, target.at, 8, 1.1, 26)
	elseif kind == 2 then
		strike(foe, foe.at, 9 + foe.scale * 2, 1.4, 32)
	else
		local turn = math.random() * 6
		strike(foe, target.at, 5.5, 1, 20)
		for i = 1, angry and 5 or 3 do
			local a = turn + i / (angry and 5 or 3) * math.pi * 2
			strike(foe, target.at + Vector3.new(math.cos(a), 0, math.sin(a)) * 11, 5.5, 1 + i * 0.12, 20)
		end
	end
end

local function stepFoe(foe, now, dt)
	if foe.dead then
		if not foe.invader and now - foe.dead > (foe.boss and Config.BossRespawn or Config.WildRespawn) then
			foe.dead = nil
			foe.health = 1
			if not foe.boss then -- now and then an alpha comes back instead
				foe.alpha = math.random() < 0.1
				foe.marker:SetAttribute("Scale", foe.scale * (foe.alpha and 1.6 or 1))
				foe.marker:SetAttribute("Title", (foe.alpha and "Alpha " or "") .. foe.title)
			end
			foe.at, foe.goal = foe.home, foe.home
			foe.marker.CFrame = CFrame.new(foe.at)
			foe.marker:SetAttribute("Health", 1)
		end
		return
	end
	local target, best
	local watching = false
	local leash = foe.boss and 30 or 42
	for _, person in people do
		local distance = (person.at - foe.at * FLAT).Magnitude
		watching = watching or distance < 130
		local sight = foe.hurt[person.player] and 45 or foe.boss and 22 or Wild.night and 23 or 17
		if distance < sight and (person.at - foe.home * FLAT).Magnitude < leash + 8 and person.root.Position.Y < foe.at.Y + 14 and not ctx.hidden(person.s) then
			if not best or distance < best then
				target, best = person, distance
			end
		end
	end
	if foe.health < 1 and now - foe.lastHurt > 9 then
		foe.health, foe.hurt = 1, {}
		foe.marker:SetAttribute("Health", 1)
	end
	if not watching then
		return -- nobody to see it, nothing to send
	end
	local reach = 3.5 + foe.scale * 1.7
	if target then
		if best > reach then
			if (foe.at - foe.home).Magnitude < leash or (target.at - foe.home * FLAT).Magnitude < (foe.at - foe.home).Magnitude then
				walk(foe, target.at, foe.boss and 8 or Wild.night and 13 or 11, dt)
			end
		else
			face(foe, target.at)
		end
		if now >= foe.nextHit then
			if foe.boss then
				bossMove(foe, target, now)
			elseif best <= reach + 1 then
				foe.nextHit = now + 1.7
				foe.moves += 1
				foe.marker:SetAttribute("Act", foe.moves)
				task.delay(0.42, function()
					if not foe.dead and (target.root.Position * FLAT - foe.at * FLAT).Magnitude < reach + 3 then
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

local function placeChest(zone)
	local spot = openSpot(zone, 4)
	local chest = Build.chest(CFrame.new(spot) * CFrame.Angles(0, math.random() * 6, 0), workspace)
	chest:AddTag("Chest")
	Wild.chests[zone] = chest
	local prompt = Instance.new("ProximityPrompt")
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
		ctx.tell(player, "You found a hidden chest!", "upgrade")
		ctx.quest(player, "chest")
		ctx.sync(player)
		task.delay(math.random(45, 90), placeChest, zone)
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
		local beast = ({ "Magmaw", "Infernyx", "Dreadlich" })[math.random(3)]
		addFoe({ beast = beast, scale = 4.2, title = "Titan " .. beast, boss = true, invader = true, zone = "Meadow", home = Vector3.new(0, 0, -100) })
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
			table.insert(people, { player = player, s = s, root = root, humanoid = humanoid, at = root.Position * FLAT })
		end
	end
	for _, person in people do
		if person.root.Position.Y < 24 then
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
end

function Wild.start(context)
	ctx = context
	for _, name in Journey.Order do
		local zone = Journey.Zones[name]
		for i = 1, Config.WildPerZone do
			local beast = zone.wild[(i - 1) % #zone.wild + 1]
			addFoe({ beast = beast, scale = Config.Creatures[beast].scale * (1.15 + i * 0.07), title = "Cursed " .. beast, zone = name, home = openSpot(name, 6) })
		end
		addFoe({ beast = zone.beast, scale = 2.7, title = zone.boss, boss = true, zone = name, home = zone.arena })
		placeChest(name)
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
