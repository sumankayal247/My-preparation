local load = require("../tools/load")
local Rules, Config = load("Rules"), load("Config")

-- power timing
local s = Rules.activate(nil, 100, false, Config)
assert(s.activeUntil == 110 and s.readyAt == 150, "10s active then 40s cooldown")
assert(Rules.activate(s, 149, false, Config) == nil, "blocked during cooldown")
assert(Rules.activate(s, 150, false, Config), "ready again")
assert(Rules.activate(nil, 0, true, Config).readyAt == 35, "pass cooldown 25s")

-- every egg's shown odds add to 100 and match what actually hatches
for kind, egg in Config.Eggs do
	local total, seen = 0, {}
	for name, percent in egg.odds do
		assert(Config.Creatures[name] and Config.Tiers[Config.Creatures[name].tier], `{kind} has unknown creature {name}`)
		total += percent
	end
	assert(math.abs(total - 100) < 1e-6, `{kind} odds add to {total}`)
	for i = 0, 9999 do
		local name = Rules.hatch(egg.odds, i / 10000)
		seen[name] = (seen[name] or 0) + 1
	end
	for name, percent in egg.odds do
		assert(math.abs(seen[name] - percent * 100) <= 1, `{kind} {name}`)
	end
end

-- levels, income, house
local data = Rules.newData(Config)
Rules.addCreature(data, "Voltfang")
Rules.addCreature(data, "Spineback")
assert(data.creatures.Voltfang == 2 and Rules.income(data, Config) == 5)
assert(not Rules.upgradeHouse(data, Config), "cannot afford")
data.coins = 200
assert(Rules.upgradeHouse(data, Config) and data.coins == 50 and data.house == 2)
assert(Rules.income(data, Config) == 7.5)
data.house, data.coins = #Config.Houses, 1e9
assert(not Rules.upgradeHouse(data, Config), "already at the top")

-- damaged saves are repaired
assert(Rules.sanitize(nil, Config).coins == 0)
local fixed = Rules.sanitize({ coins = 0 / 0, house = 99, step = "x", creatures = { Nope = 3, Spineback = "a", Razorclaw = 4 }, equipped = "Nope" }, Config)
assert(fixed.coins == 0 and fixed.house == #Config.Houses and fixed.step == 1)
assert(fixed.creatures.Nope == nil and fixed.creatures.Voltfang == 1 and fixed.creatures.Spineback == 1 and fixed.creatures.Razorclaw == 4)
assert(fixed.equipped == "Voltfang")

-- tutorial
local t = Rules.newData(Config)
Rules.tutorial(t, "power")
assert(t.step == 1, "out of order events are ignored")
Rules.tutorial(t, "grab")
Rules.tutorial(t, "lost")
assert(t.step == 1, "losing the egg goes back")
for _, event in { "grab", "hatch", "power" } do
	Rules.tutorial(t, event)
end
assert(t.step == 4 and Rules.sanitize(t, Config).step == 4, "shown once")

-- stealing protections
local function pair()
	return { carrying = "Meadow", data = { step = 4 } }, { data = { step = 4 } }
end
local victim, thief = pair()
local function steal(now, victimZ, thiefZ)
	return Rules.canSteal(victim, thief, now, victimZ or -100, thiefZ or -100, Config, -40)
end
assert(steal(10))
assert(not steal(10, -30), "victim safe in town")
assert(not steal(10, -41, -39), "no reaching across the fence")
victim.immuneUntil = 12
assert(not steal(11) and steal(12))
victim.robbedBy = { [thief] = 50 }
assert(not steal(49) and steal(50))
victim.data.step = 2
assert(not steal(60), "new players cannot be robbed")
victim, thief = pair()
thief.carrying = "Cave"
assert(not steal(10), "one egg at a time")

-- movement check: honest sprinting passes, teleporting does not
assert(Rules.moveOk(28 * 0.5, 0.5, 28) and Rules.moveOk(25, 0.5, 28))
assert(not Rules.moveOk(150, 0.5, 28))
print("rules ok")
