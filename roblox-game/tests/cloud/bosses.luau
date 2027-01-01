-- with bots
-- Every boss uses all of its own moves on a player who never steps aside, and they hurt; warnings
-- come first; a hurt one is furious; the wild is full, and costs little while nobody is near.
local Shared = game.ReplicatedStorage.Shared
local Journey, Config, Attacks = require(Shared.Journey), require(Shared.Config), require(Shared.Attacks)
local Zones = require(Shared.Zones)
local Wild = game_.Wild
local Bosses = require(game.ServerScriptService.Server.Bosses)
local bots = {}
local up = Vector3.new(0, 3, 0)
for i = 1, 9 do bots[i] = bot(i, "Bot" .. i) join(bots[i]) end
local per, far = {}, 0
for _, foe in Wild.foes do
	per[foe.zone] = (per[foe.zone] or 0) + 1
	if Zones.campAt(foe.home.X, foe.home.Z, 34) then check("no beast at a camp", false, foe.title) end
end
-- how empty the wild feels: from spots all over it, how far to the nearest beast
local sum, n, worst = 0, 0, 0
for x = -560, 560, 40 do for z = -1260, -120, 40 do
	if Zones.shore(x, z) < -60 and Zones.height(x, z) >= 0 then
		local best = 1e9
		for _, foe in Wild.foes do best = math.min(best, ((foe.home - Vector3.new(x, 0, z)) * Vector3.new(1, 0, 1)).Magnitude) end
		sum += best n += 1 worst = math.max(worst, best)
	end
end end
check("beasts are never far", sum / n < 50, `{#Wild.foes} foes, nearest on average {sum / n // 1}, at worst {worst // 1}`)
local bosses = {}
for _, foe in Wild.foes do if foe.boss then table.insert(bosses, foe) end end
Wild.begin(3) table.insert(bosses, Wild.foes[#Wild.foes])
for i, foe in bosses do
	local s = game_.sessions[bots[i]]
	s.data.step, s.data.stage, s.data.level = 4, 200, 30
	s.nextBite = os.clock() + 1e6
	warp(bots[i], foe.at + up + Vector3.new(0, 0, 8))
end
local seen, hurt, lowest = {}, {}, {}
local function watch(seconds)
	local t = os.clock()
	while os.clock() - t < seconds do
		for i, foe in bosses do
			local h = bots[i].Character.Humanoid
			if h.Health < 99 and h.Health > 0 then hurt[i] = (hurt[i] or 0) + 1 end
			h.Health = 100
			seen[i] = seen[i] or {}
			local move = foe.marker:GetAttribute("Move")
			if move then seen[i][(foe.angry and "angry " or "") .. move] = true end
			foe.lastHurt = os.clock()
		end
		task.wait(0.05)
	end
end
watch(19)
for _, foe in bosses do foe.health, foe.lastHurt = 0.35, os.clock() end
watch(24)
for i, foe in bosses do
	local calm, angry = 0, 0
	for name in seen[i] do if name:match("^angry") then angry += 1 else calm += 1 end end
	local all = #Bosses[foe.invader and "Titan" or foe.zone]
	check(foe.title .. " uses all its moves", calm >= all and angry >= all, `{calm} calm, {angry} angry of {all}`)
	check(foe.title .. " hurts who stands still", (hurt[i] or 0) >= 3, hurt[i])
	check(foe.title .. " stays at home", (foe.at - foe.home).Magnitude < 46, (foe.at - foe.home).Magnitude)
end
-- kneeling stops everything
local foe = bosses[2]
foe.health = 1 foe.broken = os.clock() + 3 foe.guard = 0
local mark = #sent task.wait(1.5)
local more = 0 for i = mark + 1, #sent do local m = sent[i] if m[3] == "strike" and m[4] == foe.marker then more += 1 end end
check("a broken boss does nothing", more == 0, more)
Wild.finish()
for i = 1, 9 do warp(bots[i], game_.plots[game_.sessions[bots[i]].plot].center + up) end
task.wait(1)
local t0 = os.clock() for _ = 1, 100 do Wild.step(0.1) end
print("wild step ms with all asleep", (os.clock() - t0) * 10)
for i = 1, 9 do warp(bots[i], Journey.Zones[Journey.Order[(i - 1) % 8 + 1]].arena + up) game_.sessions[bots[i]].safe = os.clock() + 99 end
task.wait(1)
t0 = os.clock() for _ = 1, 100 do Wild.step(0.1) end
local ms = (os.clock() - t0) * 10
check("nine fights at once are cheap", ms < 4, ms)
