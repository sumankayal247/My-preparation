-- with bots
-- Plays the real server code on Roblox with simulated players.
-- python3 tests/cloud/run.py tests/cloud/server.luau VERSION
local a, b = bot(1, "Ana"), bot(2, "Ben")
join(a)
join(b)
local sa, sb = game_.sessions[a], game_.sessions[b]
check("players join with their own plots", sa and sb and sa.plot ~= sb.plot)
check("spawn on own plot", (at(a) - game_.plots[sa.plot].center).Magnitude < 10)
check("save system reachable", sa.loaded)

local MEADOW, MEADOW2 = Vector3.new(-45, 3, -92), Vector3.new(60, 3, -95)
local grab = eggNear(MEADOW)
grab(a)
check("cannot grab from far away", not sa.carrying)
warp(a, MEADOW)
grab(a)
check("grabs when close", sa.carrying == "Meadow")
check("egg shows above the carrier", a.Character:FindFirstChild("CarriedEgg") ~= nil)
check("carrier is slower", a.Character.Humanoid.WalkSpeed == 13, a.Character.Humanoid.WalkSpeed)
warp(b, MEADOW)
grab(b)
check("one egg cannot be taken twice", not sb.carrying)
task.wait(3.3)
check("new players cannot be robbed", sa.carrying and not sb.carrying)
warp(a, game_.plots[sa.plot].center + Vector3.new(0, 3, 0))
task.wait(0.3)
check("teleporting home loses the egg", not sa.carrying and not said("Hatched"))
check("guide goes back a step", sa.data.step == 1, sa.data.step)

warp(a, MEADOW2)
eggNear(MEADOW2)(a)
walk(a, game_.plots[sa.plot].center + Vector3.new(0, 3, 0), 22)
check("walking home hatches the egg", not sa.carrying and said("Hatched"))
check("guide moves on", sa.data.step == 3, sa.data.step)
remotes.UsePower.OnServerEvent:Fire(a)
check("speed power works", a.Character.Humanoid.WalkSpeed == 28, a.Character.Humanoid.WalkSpeed)
check("guide finishes", sa.data.step == 4)
local readyAt = sa.power.readyAt
task.wait(0.2)
remotes.UsePower.OnServerEvent:Fire(a)
check("no second use during cooldown", sa.power.readyAt == readyAt)

sb.data.step = 4
sa.data.stage, sb.data.stage = 3, 3 -- below that nobody can be robbed
warp(b, Vector3.new(-160, 3, 0))
task.wait(math.max(0, 14))
check("egg came back", eggNear(MEADOW) ~= nil)
warp(a, MEADOW)
eggNear(MEADOW)(a)
warp(b, MEADOW + Vector3.new(2, 0, 0))
task.wait(1)
check("immune just after grabbing", sa.carrying and not sb.carrying)
sb.data.creatures.Shade = 1
task.wait(0.2)
remotes.Equip.OnServerEvent:Fire(b, "Shade")
task.wait(0.2)
remotes.UsePower.OnServerEvent:Fire(b)
check("invisibility turns on", b:GetAttribute("Invisible") == true)
task.wait(2.5)
check("theft works in the wild", sb.carrying == "Meadow" and not sa.carrying)
check("stealing ends invisibility", b:GetAttribute("Invisible") == false)
task.wait(6.5)
check("victim can steal back", sa.carrying == "Meadow", sa.carrying)
task.wait(4)
check("same thief must wait", sa.carrying == "Meadow")

warp(b, game_.guard.Position + Vector3.new(3, 3, 0))
task.wait(0.3)
check("Guardian sends players home", (at(b) - game_.plots[sb.plot].center).Magnitude < 10)
warp(a, Vector3.new(88, 3, -640)) sa.lastSpot = Vector3.new(88, 3, -640)
local start = game_.guard.Position
task.wait(1)
check("Guardian moves toward carriers", (game_.guard.Position - start).Magnitude > 5, (game_.guard.Position - start).Magnitude)

local TOWER = Vector3.new(-120, 43, -1110)
warp(b, TOWER)
eggNear(TOWER)(b)
check("tower egg needs climbing", not sb.carrying)

local plot = game_.plots[sb.plot]
sb.data.coins = 0 -- the borrowed Shade has been earning
prompts[plot.prompt](b)
check("cannot upgrade without coins", sb.data.house == 1)
sb.data.coins = 200
prompts[plot.prompt](a)
check("cannot upgrade someone else's house", sb.data.house == 1)
prompts[plot.prompt](b)
check("house upgrades", sb.data.house == 2 and sb.data.coins < 100, sb.data.coins)
local before = sb.data.coins
task.wait(3.1)
check("ranking score and best beast are shared", b:GetAttribute("Score") > 0 and b:GetAttribute("Best") == "Shade", b:GetAttribute("Best"))
check("home beasts are placed", game_.plots[sb.plot].live:FindFirstChild("BeastSpot") ~= nil)
check("coins are earned", sb.data.coins > before, sb.data.coins - before)
remotes.Equip.OnServerEvent:Fire(b, "Magmaw")
check("cannot equip a critter you don't own", sb.data.equipped == "Shade")
remotes.Equip.OnServerEvent:Fire(b, { "x" })

sb.power = { activeUntil = 0, readyAt = os.clock() + 30 }
sb.data.powerReady = os.time() + 30
leave(b)
check("plot is cleared", game_.plots[2].live == nil)
join(b)
sb = game_.sessions[b]
check("progress is saved", sb.data.house == 2 and sb.data.creatures.Shade == 1)
check("rejoining keeps the cooldown", sb.power and sb.power.readyAt - os.clock() > 15, sb.power and sb.power.readyAt - os.clock())
local old = a.Character
old.HumanoidRootPart.Anchored = false
old.Humanoid.Health = 0
task.wait(6)
check("respawns at home after dying", a.Character.Humanoid.Health > 0 and not sa.carrying)
-- looks
do
	local passes = require(game.ReplicatedStorage.Shared.Config).Passes
	passes.Hats, passes.Homes = 701, 702
	local function skill(...) task.wait(0.15) remotes.Skill.OnServerEvent:Fire(...) end
	local plot = game_.plots[sa.plot]
	local grass = plot.floor.Color
	sa.data.level = 1
	skill(a, "wear", "Flower") skill(a, "wear", "Crown") skill(a, "wear", "Frost") skill(a, "wear", { "Crown" })
	check("looks not owned are refused", next(sa.data.style) == nil)
	sa.data.level = 6
	skill(a, "wear", "Flower")
	check("an earned hat is worn", a:GetAttribute("Hat") == "Flower" and said("Notice", "Flower Crown"))
	shop.PromptGamePassPurchaseFinished:Fire(a, 701, false)
	skill(a, "wear", "Crown")
	check("a cancelled purchase gives nothing", a:GetAttribute("Hat") == "Flower")
	shop.PromptGamePassPurchaseFinished:Fire(a, 701, true)
	skill(a, "wear", "Crown")
	check("a bought hat is worn", a:GetAttribute("Hat") == "Crown" and not sb.packs.Hats)
	shop.PromptGamePassPurchaseFinished:Fire(a, 702, true)
	skill(a, "wear", "Frost")
	check("a home theme redraws the home", plot.floor.Material == Enum.Material.Snow and plot.live:FindFirstChild("SnowPine") ~= nil and plot.live:FindFirstChild("Air") ~= nil)
	local solid = 0
	for _, p in plot.live:GetChildren() do
		if p.Name == "SnowPine" or p.Name == "IceShard" then
			for _, q in p:GetChildren() do solid += q.CanCollide and 1 or 0 end
		end
	end
	check("decorations never block the way", solid == 0)
	leave(a)
	check("the plot goes back to grass", plot.floor.Color == grass and plot.floor.Material == Enum.Material.Grass)
	shop.owned["1 701"] = true
	join(a)
	task.wait(0.5)
	sa = game_.sessions[a]
	check("looks come back only while owned", a:GetAttribute("Hat") == "Crown" and game_.plots[sa.plot].floor.Material == Enum.Material.Grass and sa.data.style.home == "Frost")
end
do -- the far nests wait for their stage, and the trader sells one boss egg a day
	local Shared = game.ReplicatedStorage.Shared
	local Config, World = require(Shared.Config), require(Shared.World)
	local s = game_.sessions[a]
	local stage, coins, step = s.data.stage, s.data.coins, s.data.step
	s.data.stage, s.data.coins = 1, 1e12
	s.climbed = true
	for _, nest in World.Nests do
		if nest.kind ~= "Meadow" then
			local info = Config.Eggs[nest.kind]
			warp(a, nest.position + Vector3.new(0, 4, 3)) task.wait(0.1) s.climbed = true
			local grab = eggNear(nest.position)
			s.data.stage = info.from - 1 grab(a)
			local early = s.carrying
			s.data.stage = info.from s.climbed = true grab(a)
			check(`{nest.kind} nest opens at stage {info.from}`, early == nil and s.carrying == nest.kind, s.carrying)
			s.carrying = nil
			if s.eggModel then s.eggModel:Destroy() s.eggModel = nil end
		end
	end
	s.data.stage = 1
	warp(a, World.Npcs.shop.position + Vector3.new(0, 3, 0))
	local had = s.data.eggDay
	for _ = 1, 3 do task.wait(0.15) remotes.Shop.OnServerEvent:Fire(a, "bossegg") end
	local n = 0 for _, c in s.data.creatures do n += c end
	check("one boss egg a day", s.data.eggDay ~= had and 1e12 - s.data.coins < 2 * require(Shared.Journey).price(1, { price = 1500, income = 3600 }, 1e5), s.data.coins)
	s.data.stage, s.data.coins, s.data.step = stage, coins, step
end
do -- choosing who is on show
	local s = game_.sessions[a]
	s.data.creatures = { Sparkit = 1, Voltfang = 2, Shade = 1, Magmaw = 1, Dreadlich = 1, Nibbin = 1 }
	local plot = game_.plots[s.plot]
	local function shown()
		local list = {}
		for _, p in plot.live:GetChildren() do if p.Name == "BeastSpot" then table.insert(list, p:GetAttribute("Beast")) end end
		return list
	end
	task.wait(0.15) remotes.Skill.OnServerEvent:Fire(a, "show", "2 Nibbin")
	local list = shown()
	check("four stands at home, the owner chooses", #list == 4 and list[2] == "Nibbin", table.concat(list, " "))
	check("stands belong to their owner", plot.stands[1]:GetAttribute("Owner") == a.UserId)
	task.wait(0.15) remotes.Skill.OnServerEvent:Fire(a, "show", "podium Sparkit")
	check("the podium beast is the owner's choice", a:GetAttribute("Best") == "Sparkit")
	for _, bad in { "podium Infernyx", "9 Shade", "podium", 5 } do task.wait(0.12) remotes.Skill.OnServerEvent:Fire(a, "show", bad) end
	check("a beast you don't own can't be shown", a:GetAttribute("Best") == "Sparkit" and #shown() == 4)
end
for i = 3, 13 do
	task.spawn(join, bot(i, "Bot" .. i))
end
task.wait(6)
local count = 0
for _ in game_.sessions do count += 1 end
check("13th player is turned away", count == 12, count)
print(failed == 0 and "ALL PASSED" or `{failed} FAILED`)
return failed
