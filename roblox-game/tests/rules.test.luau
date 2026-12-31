local Rules = require("../src/shared/Rules")
local Config = require("../src/shared/Config")

-- power timing
local s = Rules.activate(nil, 100, false, Config)
assert(s and s.activeUntil == 110 and s.readyAt == 150, "10s active then 40s cooldown")
assert(Rules.activate(s, 149, false, Config) == nil, "blocked during cooldown")
assert(Rules.activate(s, 150, false, Config), "ready again")
assert(Rules.activate(nil, 0, true, Config).readyAt == 35, "pass cooldown 25s")

-- hatching follows odds
assert(Rules.hatch({ Zip = 60, Shade = 35, Gecko = 5 }, 0) == "Gecko")
assert(Rules.hatch({ Zip = 60, Shade = 35, Gecko = 5 }, 0.999) == "Zip")
assert(Rules.hatch({ Zip = 0, Shade = 30, Gecko = 70 }, 0.999) == "Shade")

-- duplicates level up and earn more
local data = Rules.newData(Config)
assert(data.creatures.Zip == 1 and data.equipped == "Zip" and data.coins == 0)
Rules.addCreature(data, "Zip")
Rules.addCreature(data, "Gecko")
assert(data.creatures.Zip == 2 and data.creatures.Gecko == 1)
assert(Rules.income(data, Config) == 5)

-- bad saved data is repaired
local fixed = Rules.sanitize({ coins = 7, creatures = { Nope = 3 }, equipped = "Nope" }, Config)
assert(fixed.coins == 7 and fixed.creatures.Zip == 1 and fixed.creatures.Nope == nil and fixed.equipped == "Zip")
-- tutorial: 1 grab, 2 bring home, 3 use power, 4 finished
local t = Rules.newData(Config)
assert(t.step == 1)
Rules.tutorial(t, "power")
assert(t.step == 1, "out of order events are ignored")
Rules.tutorial(t, "grab")
Rules.tutorial(t, "lost")
assert(t.step == 1, "losing the egg goes back")
Rules.tutorial(t, "grab")
Rules.tutorial(t, "hatch")
Rules.tutorial(t, "power")
assert(t.step == 4)
assert(Rules.sanitize({ step = 4 }, Config).step == 4, "not repeated for returning players")
print("rules ok")
