-- with bots
-- Hunts, bosses, stages, events, shop and daily gifts, on the real server code.
local Shared = game.ReplicatedStorage.Shared
local Journey, Config, World = require(Shared.Journey), require(Shared.Config), require(Shared.World)
local Wild = game_.Wild
local a, b = bot(1, "Ana"), bot(2, "Ben")
join(a)
join(b)
local sa, sb = game_.sessions[a], game_.sessions[b]
local function foeIn(zone, boss)
	for _, foe in Wild.foes do
		if foe.zone == zone and (foe.boss == true) == boss and not foe.dead and not foe.invader then return foe end
	end
end
local function wait(limit, test)
	local t = os.clock()
	while not test() and os.clock() - t < limit do task.wait(0.05) end
	return test()
end
local up = Vector3.new(0, 3, 0)

do -- camps: finding, healing, delivering, travelling
	local Zones = require(Shared.Zones)
	local camp = Zones.Camps.Frost
	local spot = Vector3.new(camp.x + 8, 3, camp.z)
	local skill = remotes.Skill.OnServerEvent
	local near = function(p) return ((at(a) - p) * Vector3.new(1, 0, 1)).Magnitude < 20 end
	sa.data.step, sa.data.stage = 4, 4 -- caves open at stage 4
	skill:Fire(a, "travel", "Frost") task.wait(0.2)
	check("no travel to a camp never visited", not near(spot))
	warp(a, spot) a.Character.Humanoid.Health = 40
	local had = sa.data.coins
	check("finding a camp is remembered and pays", wait(3, function() return sa.data.found.Frost end) and sa.data.coins > had)
	check("camps heal", wait(5, function() return a.Character.Humanoid.Health >= 80 end), a.Character.Humanoid.Health)
	task.wait(1)
	skill:Fire(a, "travel", "Town") task.wait(0.3)
	check("travel home", at(a).Z > 0, at(a))
	task.wait(2.1)
	skill:Fire(a, "travel", "Frost") task.wait(0.3)
	check("travel back to the camp", near(spot), at(a))
	task.wait(2.1)
	warp(a, Vector3.new(camp.x + 60, 3, camp.z))
	skill:Fire(a, "travel", "Frost") task.wait(0.3)
	check("no travel between camps from the open", not near(spot))
	local nest = Vector3.new(-250, 3, -720)
	warp(a, nest) eggNear(nest)(a)
	check("takes a cave egg", sa.carrying == "Cave", sa.carrying)
	skill:Fire(a, "travel", "Town") task.wait(0.3)
	check("no travel with an egg", sa.carrying == "Cave" and at(a).Z < -100)
	walk(a, Vector3.new(camp.x + 6, 3, camp.z), 22)
	check("a camp takes the egg", wait(1, function() return not sa.carrying end) and said("Hatched"), sa.carrying)
	local sight = Zones.Sights.Meadow
	warp(a, Vector3.new(sight.x + 20, 3, sight.z))
	check("sights are found", wait(3, function() return sa.data.found.MeadowSight end))
	sa.data = require(Shared.Rules).newData(Config)
	Journey.fillQuests(sa.data, math.random)
	warp(a, game_.plots[sa.plot].center + up)
	task.wait(1)
end

print(failed == 0 and "ALL PASSED" or `{failed} FAILED`)
return failed
