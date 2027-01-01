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

check("every area has beasts and a boss", #Wild.foes == 8 * (Config.Packs * Config.PackSize + 1), #Wild.foes)
local spread = true
for _, foe in Wild.foes do
	local zone = require(Shared.Zones).at(foe.home.X, foe.home.Z)
	if zone ~= foe.zone then spread = false print("foe out of place", foe.title, foe.zone, zone, foe.home) end
end
check("each foe lives in its own area", spread)
local chests = 0
for _ in Wild.chests do chests += 1 end
check("hidden chests in every area", chests == 8 * Config.Chests, chests)
check("three quests from the start", #sa.data.quests == 3)

local foe = foeIn("Meadow", false)
warp(a, foe.at + up)
task.wait(1.2)
check("learners don't fight", foe.health == 1)
sa.data.step, sb.data.step = 4, 4
local coins, hunts = sa.data.coins, sa.data.hunts
check("the beast fights by itself", wait(3, function() return foe.health < 1 end), foe.health)
check("a fair fight takes several bites", not foe.dead)
check("wild beasts hit back", wait(8, function() return a.Character.Humanoid.Health < 100 or foe.dead end), a.Character.Humanoid.Health)
check("the hunt is won", wait(12, function() return foe.dead end))
check("hunting pays and counts", sa.data.coins > coins + 4 and sa.data.hunts > hunts and sa.data.xp + sa.data.level > 1, sa.data.hunts)

-- the special move, its aftermath, dodging, gear and talents
warp(a, game_.plots[sa.plot].center + up)
wait(3, function() return not foeIn("Marsh", false).dead end)
local prey = foeIn("Marsh", false)
sa.data.equipped, sa.data.creatures.Nibbin, sa.data.stage = "Nibbin", 1, 8
sa.data.level = 40
warp(a, prey.at + up + Vector3.new(0, 0, 20))
sa.nextBite = os.clock() + 60
remotes.Skill.OnServerEvent:Fire(a, "special")
check("a special lands", wait(2, function() -- on whichever foe wandered nearest
	for _, foe in Wild.foes do if foe.hurt[a] or foe.dead then prey = foe return true end end
	return false
end))
check("nature poisons", prey.dead or prey.marker:GetAttribute("Status") == "poison")
sa.special = nil
for _ = 1, 4 do task.wait(0.15) remotes.Skill.OnServerEvent:Fire(a, "special") end
check("mashing the special doesn't strengthen bites", sa.special == nil)
local ready = sa.specialReady
task.wait(0.2)
remotes.Skill.OnServerEvent:Fire(a, "special")
check("a special needs time to recover", sa.specialReady == ready)
warp(a, game_.plots[sa.plot].center + up)
sa.specialReady = 0
task.wait(0.2)
remotes.Skill.OnServerEvent:Fire(a, "special")
check("no special without a target", sa.specialReady == 0)
for _, junk in { 5, {}, "nonsense" } do remotes.Skill.OnServerEvent:Fire(a, junk, junk) end
remotes.Skill.OnServerEvent:Fire(a, "learn", "vigor")
check("talents add health", sa.data.talents.vigor == 1 and a.Character.Humanoid.MaxHealth == 104, a.Character.Humanoid.MaxHealth)
task.wait(0.15)
remotes.Skill.OnServerEvent:Fire(a, "learn", {})
sa.data.gear.fang = { tier = 2, plus = 0 }
sa.data.coins = 1e4
remotes.Skill.OnServerEvent:Fire(a, "forge", "fang")
check("gear is strengthened", sa.data.gear.fang.plus == 1 and sa.data.coins < 1e4)
remotes.Skill.OnServerEvent:Fire(a, "forget")
check("talents can be taken back", next(sa.data.talents) == nil and a.Character.Humanoid.MaxHealth == 100)
sa.data.equipped, sa.data.stage, sa.data.level, sa.data.gear = "Sparkit", 1, 1, {}
sa.nextBite = 0

-- a boss: no progress before the hunts are done, a new stage after
sa.data.train = 60
local boss = foeIn("Meadow", true)
sa.data.hunts = 0
warp(a, boss.at + up)
check("boss marks the ground before striking", wait(8, function()
	for _, m in sent do if m[1] == "Fight" and m[3] == "strike" then return true end end
	return false
end))
for _ = 1, 8 do if sa.dodgeReady == nil or os.clock() > sa.dodgeReady then remotes.Skill.OnServerEvent:Fire(a, "dodge") end task.wait(0.2) end
check("dodging gives a moment of safety", sa.dodgeReady ~= nil)
boss.health, sa.safe = 0.3, os.clock() + 90 -- most of the fight is skipped, and this bot never steps aside
check("boss falls", wait(25, function() return boss.dead end), boss.health)
check("no new stage without the hunts", sa.data.stage == 1, sa.data.stage)
warp(a, game_.plots[sa.plot].center + up)
task.wait(0.7) -- the helpers' last bites
boss.dead -= 100
task.wait(0.4)
check("boss returns", not boss.dead and boss.health == 1, `{boss.dead} {boss.health} {os.clock()} {a.Character.Humanoid.Health} {at(a)} {at(b)}`)
sa.data.hunts = Journey.hunts(1)
boss.health = 0.4
warp(a, boss.at + Vector3.new(0, 18, 0))
sa.nextBite, sa.specialReady = 0, 0
task.wait(1)
remotes.Skill.OnServerEvent:Fire(a, "special")
task.wait(0.8)
check("nobody fights from the sky", boss.health == 1 or boss.health == 0.4, boss.health)
boss.health = 0.4
warp(a, boss.at + up)
warp(b, boss.at + up + Vector3.new(4, 0, 0))
check("boss falls again", wait(25, function() return boss.dead end), boss.health)
check("beating it opens the next stage", sa.data.stage == 2 and sa.data.hunts == 0, sa.data.stage)
check("a helper who didn't hunt stays", sb.data.stage == 1)
check("first win gives a boss egg", said("Hatched"))
warp(b, game_.plots[sb.plot].center + up)

-- after the eighth boss, a new realm
sa.data.stage, sa.data.hunts, sa.data.train = 8, 99, 200
local last = foeIn("Moor", true)
warp(a, last.at + up)
last.health = 0.3
check("last boss of the realm falls", wait(25, function() return last.dead end), last.health)
check("the next realm begins", sa.data.stage == 9 and Journey.place(sa.data.stage) == 2, sa.data.stage)

-- a beginner is saved at the last moment
sb.data.stage, sb.data.level, sb.data.train = 1, 1, 0
local first = foeIn("Meadow", false)
b.Character.Humanoid.Health = 3
sb.safe = 0
warp(b, first.at + up)
check("beginners are never knocked out", wait(9, function() return b.Character.Humanoid.Health == 1 end) and wait(1, function() return sb.safe > os.clock() end), b.Character.Humanoid.Health)

-- dodging, knock-outs and invisibility
sb.data.stage, sb.data.train = 60, 0
sb.data.level = 1
local hard = foeIn("Frost", true)
warp(b, hard.at + up)
check("a boss far too strong knocks you out", wait(25, function() return b.Character.Humanoid.Health <= 0 end), b.Character.Humanoid.Health)
check("and you wake up at home", wait(8, function() return b.Character.Humanoid.Health > 0 end))
sb.data.stage = 1

-- chest
local chest
for zone, c in Wild.chests do if zone == "Blossom1" then chest = c end end
local open = prompts[chest.PrimaryPart.ProximityPrompt]
local before = sa.data.coins
warp(a, game_.plots[sa.plot].center + up)
open(a)
check("a chest can't be opened from afar", chest.Parent ~= nil)
warp(a, chest.PrimaryPart.Position + up)
open(a)
check("a chest pays once", chest.Parent == nil and sa.data.coins > before)

-- training, shop, daily
warp(a, game_.plots[sa.plot].center + up)
task.wait(0.2)
sa.data.coins, sa.data.train = 100, 0
remotes.Train.OnServerEvent:Fire(a)
check("training costs coins", sa.data.train == 0.5 and sa.data.coins < 100, sa.data.coins)
sa.data.coins = 0
task.wait(0.15)
remotes.Train.OnServerEvent:Fire(a)
check("no training without coins", sa.data.train == 0.5)
sa.data.coins = 1000 task.wait(0.15) remotes.Train.OnServerEvent:Fire(a, true)
check("train as often as the coins allow", sa.data.train > 3 and sa.data.coins >= 0 and sa.data.coins < require(game.ReplicatedStorage.Shared.Journey).trainCost(sa.data.train), sa.data.train)
sa.data.coins = 1e9
remotes.Shop.OnServerEvent:Fire(a, "xp30")
task.wait(0.15)
check("the shop needs a visit", not sa.data.boosts.xp)
warp(a, World.Npcs.shop.position + Vector3.new(0, 3, 6))
remotes.Shop.OnServerEvent:Fire(a, "xp30")
check("a boost can be bought", sa.data.boosts.xp and sa.data.boosts.xp > 1790 and sa.data.coins < 1e9, sa.data.boosts.xp)
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, "nonsense")
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, {})
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, "daily")
check("daily gift", sa.data.gifts == 1 and sa.data.boosts.coins ~= nil)
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, "daily")
check("only one gift a day", sa.data.gifts == 1)
local left = sa.data.boosts.xp
task.wait(2.2)
check("boosts run down", sa.data.boosts.xp < left)

-- the comeback gift waits for the second visit
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, "comeback")
check("no comeback gift on the first visit", sa.data.visits == 1 and not sa.data.comeback, sa.data.visits)
sa.data.visits = 2
task.wait(0.15)
remotes.Shop.OnServerEvent:Fire(a, "comeback")
check("the comeback gift can be claimed", sa.data.comeback)
-- away from home
fakePlayers.PlayerRemoving:Fire(b)
task.wait(1)
check("the save remembers when", sb.data.seen > 0)
-- events
for i, info in Wild.Events do
	Wild.begin(i)
	if info.name == "CoinRain" then
		local n, spot = 0
		for _, s in Wild.coins do n += 1 spot = s end
		local had = sa.data.earned
		warp(a, spot + Vector3.new(0, 1, 0))
		task.wait(0.4)
		check("coin rain pays", n == 45 and sa.data.earned > had, n)
	elseif info.name == "Invasion" then
		local titan = Wild.foes[#Wild.foes]
		sa.data.train = 200
		sa.safe = os.clock() + 60 -- this bot never steps aside
		warp(a, titan.at + Vector3.new(0, 3, 0))
		titan.health, titan.lastHurt = 0.15, os.clock()
		check("titan can be beaten", titan.invader and wait(40, function() return titan.dead end), `{titan.health} player health {a.Character.Humanoid.Health} apart {(titan.at - at(a)).Magnitude}`)
	else
		task.wait(0.3)
	end
	Wild.finish()
	check(info.title .. " cleans up", #Wild.foes == 8 * (Config.Packs * Config.PackSize + 1) and next(Wild.coins) == nil)
end

local stage, gifts = sa.data.stage, sa.data.gifts
leave(a)
join(a)
sa = game_.sessions[a]
check("the journey is saved", sa.data.stage == stage and sa.data.gifts == gifts and sa.data.boosts.xp ~= nil and #sa.data.quests == 3, sa.data.stage)

local t, n = os.clock(), 0
for _ = 1, 100 do Wild.step(0.1) end
print("fight step ms", (os.clock() - t) * 10)
print(failed == 0 and "ALL PASSED" or `{failed} FAILED`)
return failed
