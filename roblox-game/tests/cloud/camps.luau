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

do -- beast slots and townsfolk
	local skill = remotes.Skill.OnServerEvent
	sa.data.step = 4
	sa.data.creatures = { [Config.Starter] = 1, Shade = 1, Voltfang = 1 }
	sa.data.equipped = Config.Starter
	skill:Fire(a, "team", "2 Shade") task.wait(0.2)
	check("a helper is chosen", a:GetAttribute("Beast2") == "Shade" and a:GetAttribute("Beast3") == nil, a:GetAttribute("Beast2"))
	skill:Fire(a, "team", "3 Voltfang") task.wait(0.2)
	check("the third slot is closed without the pass", a:GetAttribute("Beast3") == nil)
	sa.packs.Trio = true
	skill:Fire(a, "team", "3 Voltfang") task.wait(0.2)
	check("and open with it", a:GetAttribute("Beast3") == "Voltfang")
	remotes.Equip.OnServerEvent:Fire(a, "Shade") task.wait(0.2)
	check("a helper takes the lead", a:GetAttribute("Beast") == "Shade" and a:GetAttribute("Beast2") == Config.Starter)
	local foe = foeIn("Canyon", false)
	sa.data.stage = 40
	local helped, seen = {}, #sent
	warp(a, foe.at + up)
	check("every beast bites", wait(6, function()
		for i = seen + 1, #sent do local m = sent[i] if m[3] == "hit" and m[7] == "help" then helped[m[10]] = true end end
		return helped.Voltfang and helped[Config.Starter]
	end))
	warp(a, game_.plots[sa.plot].center + up)
	sa.fighting, sa.hurtAt = nil, nil
	sa.packs.Trio, sa.data = nil, require(Shared.Rules).newData(Config)
	check("four people in town", wait(20, function() return #game:GetService("CollectionService"):GetTagged("Person") == 4 end))
	for _, m in game:GetService("CollectionService"):GetTagged("Person") do
		local low, kinds = math.huge, {}
		for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Name:match("Foot") then low = math.min(low, p.Position.Y - p.Size.Y / 2) end kinds[p.ClassName] = (kinds[p.ClassName] or 0) + 1 end
		local size = m:GetExtentsSize()
		check(m.Name .. " stands dressed on the ground", math.abs(low) < 0.5 and kinds.Shirt and kinds.Pants and kinds.Accessory and size.Y < 7.5, `{low} {size} {kinds.Accessory}`)
	end
end
do -- the player's own attack, chests and the weaponsmith
	local Combat = require(Shared.Combat)
	local skill, shop = remotes.Skill.OnServerEvent, remotes.Shop.OnServerEvent
	sa.data.step, sa.data.stage = 4, 3
	local weapon = a.Character:FindFirstChild("Weapon")
	check("a wooden sword in the hand", weapon ~= nil and a:GetAttribute("Weapon") == "WoodSword")
	local piece = weapon and weapon:FindFirstChildWhichIsA("BasePart")
	local hand = a.Character:FindFirstChild("RightHand") or a.Character:FindFirstChild("Right Arm")
	check("held, not dropped", piece and not piece.Anchored and (piece.Position - hand.Position).Magnitude < 4, piece and hand and (piece.Position - hand.Position).Magnitude)
	local function swings(from) local n = 0 for i = from + 1, #sent do local m = sent[i] if m[3] == "hit" and m[7] == "swing" then n += 1 end end return n end
	local mark = #sent
	skill:Fire(a, "swing") task.wait(0.2)
	check("nothing near, nothing hit", swings(mark) == 0 and a:GetAttribute("Swing") == 1, a:GetAttribute("Swing"))
	local foe = foeIn("Frost", false)
	warp(a, foe.at + up + Vector3.new(5, 0, 0)) task.wait(0.6)
	mark = #sent
	skill:Fire(a, "swing")
	check("the sword bites", wait(1, function() return swings(mark) == 1 end), swings(mark))
	local before = a:GetAttribute("Swing")
	for _ = 1, 12 do skill:Fire(a, "swing") task.wait(0.05) end
	check("no faster than the weapon allows", a:GetAttribute("Swing") - before <= 3, a:GetAttribute("Swing") - before)
	sa.carrying = "Meadow" task.wait(0.6)
	before = a:GetAttribute("Swing") skill:Fire(a, "swing")
	check("not with an egg", a:GetAttribute("Swing") == before) sa.carrying = nil
	-- the chest
	local _, chest = next(Wild.chests)
	for _, c in Wild.chests do if c.Parent then chest = c end end
	warp(a, chest.PrimaryPart.Position + up)
	mark = #sent
	local count = 0 for _, n in sa.data.weapons do count += n end
	prompts[chest.PrimaryPart.ProximityPrompt](a) task.wait(0.3)
	local now = 0 for _, n in sa.data.weapons do now += n end
	check("a chest holds a weapon", now == count + 1, `{count} {now}`)
	-- the smith
	sa.data.weapons.StormTrident = 3
	skill:Fire(a, "hold", "StormTrident") task.wait(0.2)
	local held = a.Character:FindFirstChild("Weapon")
	check("the new weapon is in the hand", a:GetAttribute("Weapon") == "StormTrident" and held and held ~= weapon and held:FindFirstChild("Glow") ~= nil)
	shop:Fire(a, "sell:StormTrident") task.wait(0.15)
	check("no selling from afar", sa.data.weapons.StormTrident == 3)
	warp(a, World.Npcs.smith.position + up) task.wait(0.15)
	local coins = sa.data.coins
	shop:Fire(a, "sell:StormTrident") task.wait(0.15)
	check("sold", sa.data.weapons.StormTrident == 2 and sa.data.coins > coins)
	shop:Fire(a, "copies:all") task.wait(0.15)
	check("copies sold", sa.data.weapons.StormTrident == 1 and sa.data.weapon == "StormTrident")
	shop:Fire(a, "sell:StormTrident") task.wait(0.15)
	check("never the one in the hand", sa.data.weapons.StormTrident == 1)
	local id = Journey.weaponStock(os.time() // 86400)[2]
	sa.data.coins = 10 shop:Fire(a, "buy:" .. id) task.wait(0.15)
	local had = sa.data.weapons[id] or 0
	check("too dear", sa.data.coins < 1000 and had <= 1, sa.data.coins)
	sa.data.coins = 1e9 shop:Fire(a, "buy:" .. id) task.wait(0.15)
	check("bought", sa.data.weapons[id] == had + 1 and sa.data.coins < 1e9)
	shop:Fire(a, "buy:WorldHammer") shop:Fire(a, "buy:") shop:Fire(a, "sell:Nope") task.wait(0.15)
	check("the best are never sold", sa.data.weapons.WorldHammer == nil)
	sa.fighting, sa.hurtAt, sa.data = nil, nil, require(Shared.Rules).newData(Config)
	warp(a, game_.plots[sa.plot].center + up)
end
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
