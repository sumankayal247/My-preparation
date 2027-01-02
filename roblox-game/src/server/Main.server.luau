-- Critter Clash: the server. Rules live in shared modules; this file joins them together.
local MarketplaceService = game:GetService("MarketplaceService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Combat = require(Shared.Combat)
local Config = require(Shared.Config)
local Rules = require(Shared.Rules)
local Style = require(Shared.Style)
local World = require(Shared.World)
local Zones = require(Shared.Zones)
local Swings = require(Shared.Swings)
local Journey = require(Shared.Journey)
local Data = require(script.Parent.Data)
local Duel = require(script.Parent.Duel)
local Wild = require(script.Parent.Wild)
local Townsfolk = require(script.Parent.Townsfolk)

-- players pass through each other, so nobody can block a gate or be used as a ladder
PhysicsService:RegisterCollisionGroup("Players")
PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
local UsePower, Equip, Train = remote("UsePower"), remote("Equip"), remote("Train")
local Fight, Shop, Skill = remote("Fight"), remote("Shop"), remote("Skill")
local State, Notice, Hatched, PowerUsed = remote("State"), remote("Notice"), remote("Hatched"), remote("PowerUsed")

local plots = World.build(workspace)
Zones.sculpt(workspace.Terrain)
local sessions = {}

-- helpers ---------------------------------------------------------------

local function rootOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return character:FindFirstChild("HumanoidRootPart"), humanoid
	end
	return nil
end

local drawPlot, arm
local function sync(player)
	local s = sessions[player]
	if s and s.ready then
		player:SetAttribute("Coins", s.data.coins)
		player:SetAttribute("Income", Rules.income(s.data, Config))
		player:SetAttribute("Beast", s.data.equipped)
		player:SetAttribute("Form", s.data.forms[s.data.equipped] or 1)
		local team = Rules.team(s.data, Rules.slots(s.packs), Config)
		for slot = 2, 3 do
			player:SetAttribute("Beast" .. slot, team[slot])
			player:SetAttribute("Form" .. slot, team[slot] and (s.data.forms[team[slot]] or 1))
		end
		player:SetAttribute("BestForm", s.data.forms[Rules.star(s.data, Config)] or 1)
		player:SetAttribute("Stage", s.data.stage)
		player:SetAttribute("Level", s.data.level)
		player:SetAttribute("Best", Rules.star(s.data, Config))
		player:SetAttribute("BestLevel", s.data.creatures[Rules.star(s.data, Config)])
		player:SetAttribute("Score", math.floor(s.data.earned))
		if s.winStat then
			s.winStat.Value = s.data.wins
		end
		local look = Style.worn(s.data, s.packs)
		player:SetAttribute("Hat", look.hat)
		player:SetAttribute("Trail", look.trail)
		if look.home ~= s.home then
			drawPlot(player)
		end
		-- say so when playing has earned a new look
		local known = s.known
		s.known = {}
		for id, item in Style.Items do
			s.known[id] = item.earned ~= nil and item.earned(s.data) or nil
			if known and s.known[id] and not known[id] then
				Notice:FireClient(player, `New look: {item.title}! Tap Beasts, then Style`, "upgrade")
			end
		end
		player:SetAttribute("Weapon", s.data.weapon)
		arm(player)
		State:FireClient(player, s.data, s.packs)
	end
end

-- puts the weapon in the player's hand, for everyone to see
function arm(player)
	local s, character = sessions[player], player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local id = s and s.ready and s.data.weapon
	if not hand or not id or (s.armed == id and s.armedOn == hand) then
		return
	end
	s.armed, s.armedOn = id, hand
	local old = character:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local model = Build.mesh(id, CFrame.new(), 1, nil, { Glow = Combat.Weapons[id].glow })
	if not model then
		return
	end
	model.Name = "Weapon"
	local grip = hand:FindFirstChild("RightGripAttachment")
	local hold = (grip and grip.CFrame or CFrame.new(0, -0.15, 0) * CFrame.Angles(-math.pi / 2, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0) * Swings.LEAN
	local top, main = 1, nil
	for _, piece in model:GetChildren() do
		if piece:IsA("BasePart") then
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = hand, piece
			weld.C0 = hold * piece.CFrame
			local up = piece.CFrame:VectorToObjectSpace(Vector3.yAxis)
			top = math.max(top, piece.Position.Y + (math.abs(up.X) * piece.Size.X + math.abs(up.Y) * piece.Size.Y + math.abs(up.Z) * piece.Size.Z) / 2)
			main = main or piece
			weld.Parent = piece
			piece.Massless = true
			piece.Anchored = false
		end
	end
	if main then -- the blade's trail runs between these
		for name, y in { Low = top * 0.45, Tip = top } do
			local spot = Instance.new("Attachment")
			spot.Name = name
			spot.CFrame = main.CFrame:ToObjectSpace(CFrame.new(0, y, 0))
			spot.Parent = main
		end
	end
	model.Parent = character
end

local function active(s, power)
	return s.activePower == power and s.power ~= nil and os.clock() < s.power.activeUntil
end

local function speedOf(s)
	return (s.carrying and Config.CarrySpeed or Config.WalkSpeed) + (active(s, "Speed") and Config.SpeedBonus or 0)
end

local function refresh(player)
	local s = sessions[player]
	local root, humanoid = rootOf(player)
	if s and root then
		humanoid.WalkSpeed = speedOf(s)
		local most = Combat.health(s.data)
		if humanoid.MaxHealth ~= most then -- keep the same share of health when the total changes
			local share = humanoid.Health / humanoid.MaxHealth
			humanoid.MaxHealth = most
			humanoid.Health = most * share
		end
		local hidden = active(s, "Invisible")
		player:SetAttribute("Invisible", hidden)
		humanoid.DisplayDistanceType = hidden and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
	end
end

-- makes the player's beast attack once on every screen; for show only
local function act(player)
	player:SetAttribute("Act", (player:GetAttribute("Act") or 0) + 1)
end

-- coins and XP from anything but the beasts at home
local function reward(player, coins, xp, position)
	local s = sessions[player]
	coins *= Journey.boost(s.data, "coins") * Combat.coins(s.data)
	xp *= (s.friends and Journey.FRIEND_XP or 1) * Journey.boost(s.data, "xp") * Combat.gearBonus(s.data, "charm")
	Rules.gain(s.data, coins)
	player:SetAttribute("Coins", s.data.coins)
	local gained = Journey.addXp(s.data, xp)
	Fight:FireClient(player, "loot", position, coins, xp)
	if gained > 0 then
		Fight:FireClient(player, "level", s.data.level)
		local _, humanoid = rootOf(player)
		if humanoid then
			humanoid.Health = humanoid.MaxHealth
		end
	end
end

local function whole(low, high)
	return math.random(low, high)
end

local function quest(player, kind)
	local s = sessions[player]
	local done = Journey.progress(s.data, kind, whole)
	if done then
		local coins, xp = Journey.questReward(s.data.stage, kind)
		local root = rootOf(player)
		reward(player, coins, xp, root and root.Position or Vector3.zero)
		Notice:FireClient(player, `Quest done! +{Journey.short(coins)} coins, +{Journey.short(xp)} XP`, "upgrade")
	end
end

local function moveHome(player)
	local s = sessions[player]
	if s and player.Character then
		player.Character:PivotTo(plots[s.plot].spawn.CFrame + Vector3.new(0, 3, 0))
	end
end

-- plots -----------------------------------------------------------------

function drawPlot(player)
	local s = sessions[player]
	local plot = plots[s.plot]
	if plot.live then
		plot.live:Destroy()
	end
	local live = Build.model("Live")
	plot.live = live
	s.home = Style.worn(s.data, s.packs).home
	local theme = Style.Items[s.home]
	plot.floor.Color = theme and theme.floor or plot.floorColor
	plot.floor.Material = theme and Enum.Material[theme.material] or Enum.Material.Grass
	plot.trim.Color = theme and theme.trim or plot.trimColor
	if theme then
		Build.home(s.home, CFrame.new(plot.center), live)
	end
	Build.house(math.min(s.data.house, #Config.Houses), plot.house, theme and theme.roof or plot.tint, live)
	local windows = Build.part(live, Vector3.one, plot.house, plot.tint, { transparency = 1, solid = false, shadow = false, name = "Windows" })
	windows:SetAttribute("Level", math.min(s.data.house, #Config.Houses))
	windows:AddTag("Windows")
	for slot, name in Rules.showcase(s.data, Config) do
		local info = Config.Creatures[name]
		-- only a marker: each player's device draws and moves the beast itself
		local spot = Build.part(live, Vector3.one, plot.slots[slot], info.color, { transparency = 1, solid = false, shadow = false, name = "BeastSpot" })
		spot:SetAttribute("Beast", name)
		local form = Config.Forms[s.data.forms[name] or 1]
		spot:SetAttribute("Form", s.data.forms[name] or 1)
		spot:AddTag("Critter")
		Build.label(spot, `{form.name} {name} Lv.{s.data.creatures[name]}\n{info.tier}`, 3 + 4.4 * info.scale ^ 2, Config.Tiers[info.tier].color)
	end
	live.Parent = workspace.Island

	local nextHouse = Rules.house(s.data.house + 1, Config)
	plot.prompt.Enabled = nextHouse ~= nil
	if nextHouse then
		plot.prompt.ObjectText = `{Journey.short(nextHouse.cost)} coins, earns x{nextHouse.multiplier}`
	end
end

for _, plot in plots do
	plot.trim = plot.floor.Parent.Trim
	plot.floorColor, plot.trimColor = plot.floor.Color, plot.trim.Color
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by client/Prompts
	prompt.ActionText = "Upgrade house"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = plot.board
	plot.prompt = prompt
	prompt.Triggered:Connect(function(player)
		local s = sessions[player]
		if not s or not s.ready or plots[s.plot] ~= plot then
			Notice:FireClient(player, "This isn't your house.")
		elseif Rules.upgradeHouse(s.data, Config) then
			drawPlot(player)
			sync(player)
			Notice:FireClient(player, `House upgraded! You now earn x{Rules.house(s.data.house, Config).multiplier}.`, "upgrade")
		else
			Notice:FireClient(player, "Not enough coins yet.")
		end
	end)
end

-- eggs ------------------------------------------------------------------

local function drop(player)
	local s = sessions[player]
	local kind = s and s.carrying
	if not kind then
		return nil
	end
	s.carrying = nil
	if s.eggModel then
		s.eggModel:Destroy()
		s.eggModel = nil
	end
	refresh(player)
	return kind
end

local function lose(player)
	if drop(player) then
		Rules.tutorial(sessions[player].data, "lost")
		sync(player)
	end
end

local function carry(player, kind)
	local s = sessions[player]
	local root = rootOf(player)
	if not root then
		return false
	end
	local egg = Build.egg(kind, root.CFrame * CFrame.new(0, 4.6, 0), 0.8)
	egg.Name = "CarriedEgg"
	for _, piece in egg:GetChildren() do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = piece
		weld.Parent = piece
		piece.Massless = true
		piece.CanQuery = false
		piece.Anchored = false
	end
	local glow = Instance.new("Highlight")
	glow.FillTransparency = 1
	glow.OutlineColor = Color3.fromRGB(255, 225, 90)
	glow.Parent = egg
	egg.Parent = player.Character
	s.eggModel = egg
	s.carrying = kind
	s.immuneUntil = os.clock() + Config.StealImmunity
	s.lastSpot, s.lastCheck = root.Position, os.clock()
	refresh(player)
	Rules.tutorial(s.data, "grab")
	sync(player)
	return true
end

for _, nest in World.Nests do
	local egg = Build.egg(nest.kind, CFrame.new(nest.position + Vector3.new(0, 2.9, 0)), 1, workspace)
	egg.Name = "NestEgg"
	egg:SetAttribute("Kind", nest.kind)
	egg:AddTag("NestEgg")
	Build.label(egg.PrimaryPart, Config.Eggs[nest.kind].name, 4.5, Config.Tiers[Config.Eggs[nest.kind].tier].color)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by client/Prompts
	prompt.ActionText = "Grab"
	prompt.ObjectText = Config.Eggs[nest.kind].name
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = egg.PrimaryPart
	prompt.Triggered:Connect(function(player)
		local s = sessions[player]
		local root = rootOf(player)
		if not s or not s.ready or not root or not egg.Parent then
			return
		end
		if s.carrying then
			Notice:FireClient(player, "You can only carry one egg.")
			return
		end
		local info = Config.Eggs[nest.kind]
		if s.data.stage < info.from then
			Notice:FireClient(player, `{info.name}s open for you at stage {info.from}. Beat more bosses!`)
			return
		end
		-- checks a cheater's client could otherwise skip
		if (root.Position - egg.PrimaryPart.Position).Magnitude > 16 or (nest.kind == "Tower" and not s.climbed) then
			return
		end
		if carry(player, nest.kind) then
			egg.Parent = nil
			task.delay(Config.EggRespawn, function()
				egg.Parent = workspace
			end)
			Notice:FireClient(player, s.data.step < 4 and "Run home! It's safe once you reach town." or "Carry it home, or to a camp's waystone!", "grab")
		end
	end)
end

local function hatch(player, kind)
	local s = sessions[player]
	local name = Rules.hatch(Journey.odds(s.data, kind, Config), math.random())
	local lucky = Wild.event ~= nil and Wild.event.name == "LuckyEggs"
	local form = Journey.form(math.random(), lucky and 5 or 1, Config)
	local isNew = s.data.creatures[name] == nil
	local better = Journey.hatched(s.data, name, form, Config)
	quest(player, "hatch")
	if lucky then
		Wild.joined(player, 1)
	end
	local learning = s.data.step
	Rules.tutorial(s.data, "hatch")
	if s.data.step == 3 and learning ~= 3 and s.power then -- the next lesson is the power, so it must be ready
		s.power, s.data.powerReady = nil, 0
		PowerUsed:FireClient(player, nil, 0, 0)
	end
	drawPlot(player)
	sync(player)
	Hatched:FireClient(player, name, s.data.creatures[name], isNew or better, kind, form)
	local tier = Config.Creatures[name].tier
	if Config.Tiers[tier].order >= Config.AnnounceTier or form >= 3 then
		for other in sessions do
			if other ~= player then
				Notice:FireClient(other, `{player.DisplayName} hatched {Config.Forms[form].name} {name} ({tier})!`, "upgrade")
			end
		end
	end
end

local function deliver(player)
	hatch(player, (drop(player)))
end

-- the first visit to a camp or a sight
local function find(player, s, root)
	local p = root.Position
	for name, camp in Zones.Camps do
		local sight = Zones.Sights[name]
		local inCamp = Zones.campAt(p.X, p.Z) == name
		local atSight = not inCamp and ((p.X - sight.x) ^ 2 + (p.Z - sight.z) ^ 2) < (sight.r + 14) ^ 2
		local id = inCamp and name or atSight and name .. "Sight"
		if id and not s.data.found[id] then
			s.data.found[id] = true
			local stage = s.data.stage
			reward(player, Journey.coins(stage) * Journey.FIND_COINS, Journey.xp(stage) * Journey.FIND_XP, p)
			Notice:FireClient(player, inCamp and `{camp.title} found! Travel here any time from the map` or `You found {sight.title}!`, "upgrade")
			sync(player)
		end
	end
end

-- to a camp you know, from town or any other camp; home, from anywhere quiet
local function travel(player, s, id)
	local root = rootOf(player)
	local camp = type(id) == "string" and Zones.Camps[id]
	if not root or s.data.step < 4 or not (camp or id == "Town") or not Journey.knows(s.data, id) then
		return
	end
	local p, now = root.Position, os.clock()
	if s.carrying then
		Notice:FireClient(player, "Not with an egg! Bring it to the waystone first.")
	elseif Duel.busy(player) then
		return
	elseif now - math.max(s.hurtAt or -9, s.fighting or -9) < 5 then
		Notice:FireClient(player, "Not in a fight! Get away first.")
	elseif id ~= "Town" and p.Z < World.Border and not Zones.campAt(p.X, p.Z) then
		Notice:FireClient(player, "Travel from town or from any camp.")
	elseif now - (s.travelled or -9) > 2 then
		s.travelled = now
		s.safe = now + 4
		if camp then
			local a = math.random() * math.pi * 2
			local spot = Vector3.new(camp.x + math.cos(a) * 9, 4, camp.z + math.sin(a) * 9)
			player.Character:PivotTo(CFrame.lookAt(spot, Vector3.new(camp.x, 4, camp.z)))
		else
			moveHome(player)
		end
		Fight:FireClient(player, "travel", camp and camp.title or "Hometown")
	end
end

-- powers ----------------------------------------------------------------

-- drops anything beyond ten requests a second from one player
local function allowed(player, stamp)
	stamp = "last_" .. (stamp or "request") -- its own name, or "special" would overwrite the strong bite
	local s = sessions[player]
	if not s or not s.ready then
		return nil
	end
	local now = os.clock()
	if now - (s[stamp] or 0) < 0.1 then
		return nil
	end
	s[stamp] = now
	return s
end

local function endInvisible(player)
	local s = sessions[player]
	if active(s, "Invisible") then
		s.activePower = nil
		refresh(player)
	end
end

UsePower.OnServerEvent:Connect(function(player)
	local s = allowed(player)
	if not s or not rootOf(player) or Duel.busy(player) then
		return
	end
	local state = Rules.activate(s.power, os.clock(), s.packs.Quick, Config)
	if not state then
		return
	end
	s.power = state
	s.activePower = Config.Creatures[s.data.equipped].power
	s.special = true -- the next bite hits four times as hard
	s.nextBite = 0
	s.data.powerReady = os.time() + math.ceil(state.readyAt - os.clock()) -- survives rejoining
	if s.activePower == "Climb" then
		s.climbed = true
	end
	refresh(player)
	act(player)
	Rules.tutorial(s.data, "power")
	sync(player)
	PowerUsed:FireClient(player, s.activePower, Config.PowerDuration, state.readyAt - os.clock())
	task.delay(Config.PowerDuration + 0.05, refresh, player)
end)

Equip.OnServerEvent:Connect(function(player, name)
	local s = allowed(player)
	if s and not Duel.busy(player) and Rules.assign(s.data, 1, name, Rules.slots(s.packs), Config) then
		sync(player)
	end
end)

Train.OnServerEvent:Connect(function(player, all)
	local s = allowed(player)
	local times = 0
	while s and times < (all == true and 50 or 1) and Journey.train(s.data) do
		times += 1
		quest(player, "train")
	end
	if times > 0 then
		sync(player)
	end
end)

-- fighting and growing: special, dodge, learn + talent, forget, forge + piece, wear + look
local SKILLS = {
	special = function(player)
		(Duel.busy(player) and Duel.special or Wild.special)(player)
	end,
	dodge = Wild.dodge,
	swing = function(player)
		if not Duel.busy(player) then
			Wild.swing(player)
		end
	end,
	hold = function(player, s, id)
		if Combat.hold(s.data, id) then
			sync(player)
		end
	end,
	travel = travel,
	duel = function(player, _, id)
		Duel.ask(player, id)
	end,
	accept = function(player, _, id)
		Duel.answer(player, id, true)
	end,
	refuse = function(player, _, id)
		Duel.answer(player, id, false)
	end,
	learn = function(player, s, id)
		-- "might5" spends up to five points at once
		local many = type(id) == "string" and id:sub(-1) == "5"
		id = many and id:sub(1, -2) or id
		local learned = false
		for _ = 1, many and 5 or 1 do
			learned = type(id) == "string" and Combat.learn(s.data, id) or learned
		end
		if learned then
			refresh(player)
			sync(player)
		end
	end,
	forget = function(player, s)
		s.data.talents = {}
		refresh(player)
		sync(player)
	end,
	wear = function(player, s, id)
		if Style.wear(s.data, s.packs, id) then
			sync(player)
		end
	end,
	-- "2 Shade" puts Shade in the second slot
	team = function(player, s, id)
		local slot, name = string.match(type(id) == "string" and id or "", "^(%d) (%w+)$")
		if not Duel.busy(player) and Rules.assign(s.data, tonumber(slot), name, Rules.slots(s.packs), Config) then
			sync(player)
		end
	end,
	show = function(player, s, id)
		local place, name = string.match(type(id) == "string" and id or "", "^(%w+) (%w+)$")
		if Rules.show(s.data, place, name, Config) then
			if place ~= "podium" then
				drawPlot(player)
			end
			sync(player)
		end
	end,
	forge = function(player, s, id)
		if type(id) == "string" and Combat.forge(s.data, id) then
			refresh(player)
			sync(player)
		end
	end,
}
Skill.OnServerEvent:Connect(function(player, action, id)
	local run = type(action) == "string" and SKILLS[action]
	local s = run and allowed(player, action)
	if s then
		run(player, s, id)
	end
end)

local function today()
	return os.time() // 86400
end

-- action is "daily" or the id of something the trader sells
Shop.OnServerEvent:Connect(function(player, action)
	local s = allowed(player)
	if not s or type(action) ~= "string" then
		return
	end
	if action == "daily" then
		local gift = s.loaded and Journey.claimDaily(s.data, today())
		if gift then
			Notice:FireClient(player, `Daily gift: {(gift.text:gsub("\n", " "))}!`, "upgrade")
			if gift.egg then
				hatch(player, gift.egg)
			end
			sync(player)
		end
		return
	end
	if action == "comeback" then
		local gift = s.loaded and Journey.claimComeback(s.data)
		if gift then
			Notice:FireClient(player, `Welcome back! {gift.text}`, "upgrade")
			hatch(player, gift.egg)
			sync(player)
		end
		return
	end
	local root = rootOf(player)
	local deal, id = string.match(action, "^(%l+):(%w+)$")
	if not root or (root.Position - World.Npcs[deal and "smith" or "shop"].position).Magnitude > 30 then
		return
	end
	if deal then -- the weaponsmith
		local income = Rules.base(s.data, Config)
		if deal == "buy" then
			local held, price = Journey.buyWeapon(s.data, id, income, today())
			if price then
				Fight:FireClient(player, "weapon", id, held, s.data.weapons[id])
			else
				Notice:FireClient(player, "You can't buy that right now.")
			end
		elseif deal == "sell" then
			local coins = Journey.sellWeapon(s.data, id, income)
			if coins then
				Notice:FireClient(player, `Sold for {Journey.short(coins)} coins`, "upgrade")
			end
		elseif deal == "copies" then -- every second copy of everything
			local sum = 0
			for name in table.clone(s.data.weapons) do
				while (s.data.weapons[name] or 0) > 1 do
					sum += Journey.sellWeapon(s.data, name, income) or 0
				end
			end
			if sum > 0 then
				Notice:FireClient(player, `Copies sold for {Journey.short(sum)} coins`, "upgrade")
			end
		end
		sync(player)
		return
	end
	local item = Journey.buy(s.data, action, Rules.base(s.data, Config), today())
	if not item then
		Notice:FireClient(player, action == "bossegg" and s.data.eggDay == today() and "Mira has one boss egg a day. Back tomorrow!" or "You can't buy that right now.")
		return
	end
	Notice:FireClient(player, `Bought: {item.title or Journey.Boosts[item.kind].title}!`, "upgrade")
	if item.egg then
		hatch(player, item.egg)
	end
	sync(player)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	local s = sessions[player]
	for pack, id in Config.Passes do
		if s and bought and id > 0 and passId == id then
			s.packs[pack] = true
			sync(player)
			Notice:FireClient(player, `{Style.Packs[pack].title} is yours. Thank you!`, "upgrade")
			-- a cheater can fake this message, so Roblox is asked as well; its answer may be late
			task.spawn(function()
				local asked = 0
				for _, pause in { 15, 30, 60 } do
					task.wait(pause)
					local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
					if sessions[player] ~= s or ok and owns then
						return
					end
					asked += ok and 1 or 0
				end
				if asked == 3 then
					s.packs[pack] = nil
					sync(player)
				end
			end)
		end
	end
end)

-- joining and leaving ---------------------------------------------------

local saving = {} -- saves still being written for people who left, by user id

local function onCharacter(player, character)
	local s = sessions[player]
	if not s then
		return
	end
	s.carrying, s.eggModel, s.climbed = nil, nil, false
	s.safe = os.clock() + 4 -- nobody is hit the moment they wake up
	local humanoid = character:WaitForChild("Humanoid")
	local function group(item)
		if item:IsA("BasePart") then
			item.CollisionGroup = "Players"
		end
	end
	character.DescendantAdded:Connect(group)
	for _, item in character:GetDescendants() do
		group(item)
	end
	refresh(player)
	character:WaitForChild("RightHand", 5)
	arm(player)
	humanoid.Died:Once(function()
		lose(player)
	end)
end

-- playing with a friend on the same server gives a little more XP
local function meetFriends()
	local list = {}
	for player, s in sessions do
		if s.ready then
			table.insert(list, player)
		end
	end
	local has = {}
	for i, a in list do
		for j = i + 1, #list do
			local b = list[j]
			local ok, friends = pcall(a.IsFriendsWithAsync, a, b.UserId)
			if ok and friends then
				has[a], has[b] = true, true
			end
		end
	end
	for _, player in list do
		local s = sessions[player]
		if s and s.friends ~= has[player] then
			s.friends = has[player]
			player:SetAttribute("WithFriend", s.friends)
			if s.friends then
				Notice:FireClient(player, "A friend is here: +10% XP together!", "upgrade")
			end
		end
	end
end

local function join(player)
	local taken = {}
	for _, s in sessions do
		taken[s.plot] = true
	end
	local index = 1
	while taken[index] do
		index += 1
	end
	if index > Config.PlotCount then
		player:Kick("This server is full. Please join another one.")
		return
	end
	local s = { plot = index, robbedBy = {}, packs = {} }
	sessions[player] = s

	local waited = os.clock()
	while saving[player.UserId] and os.clock() - waited < 20 do -- back before the last save was written
		task.wait(0.2)
	end
	local data = Data.load(player)
	if not player.Parent then
		if data then
			Data.save(player, data, true, data.seen)
		end
		sessions[player] = nil
		return
	end
	s.loaded = data ~= nil
	s.data = data or Rules.newData(Config)
	local wait = math.min(s.data.powerReady - os.time(), Config.PowerDuration + Config.Cooldown)
	if wait > 0 then
		s.power = { activeUntil = 0, readyAt = os.clock() + wait }
	end
	Journey.fillQuests(s.data, whole)
	if s.loaded and s.data.seen > 0 then
		local gone = os.time() - s.data.seen
		local earned = Journey.away(gone, Rules.base(s.data, Config))
		if earned > 0 then
			Rules.gain(s.data, earned)
			player:SetAttribute("AwayCoins", earned)
			player:SetAttribute("AwayTime", gone)
		end
	end
	s.data.seen = os.time()
	s.data.visits += 1
	s.ready = true

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("NumberValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local wins = Instance.new("IntValue")
	wins.Name = "Duel wins"
	wins.Parent = stats
	s.winStat = wins
	stats.Parent = player
	s.coinStat = coins

	local plot = plots[index]
	plot.sign.Text = player.DisplayName .. "'s home"
	for _, stand in plot.stands do
		stand:SetAttribute("Owner", player.UserId)
	end
	player:SetAttribute("Plot", index)
	player:SetAttribute("Order", os.clock())
	player.RespawnLocation = plot.spawn
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	drawPlot(player)
	player:LoadCharacter()
	sync(player)
	player:SetAttribute("Ready", true)
	task.spawn(meetFriends)
	-- what they bought arrives a moment later, so a slow answer never holds up joining
	for pack, id in Config.Passes do
		if id > 0 then
			task.spawn(function()
				for try = 1, 4 do
					local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
					if sessions[player] ~= s then
						return
					elseif ok then
						if owns and not s.packs[pack] then
							s.packs[pack] = true
							sync(player)
						end
						return
					end
					task.wait(3 * try)
				end
			end)
		end
	end
	if wait > 0 then
		PowerUsed:FireClient(player, nil, 0, wait)
	end
	if not s.loaded then
		Notice:FireClient(player, "Your save couldn't be loaded. Please rejoin: progress now won't be kept.")
	end
end

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if not s or not s.ready then
		return -- join() cleans up a player who leaves while loading
	end
	local plot = plots[s.plot]
	if plot.live then
		plot.live:Destroy()
		plot.live = nil
	end
	plot.sign.Text = "Empty plot"
	for _, stand in plot.stands do
		stand:SetAttribute("Owner", nil)
	end
	plot.floor.Color, plot.floor.Material, plot.trim.Color = plot.floorColor, Enum.Material.Grass, plot.trimColor
	plot.prompt.Enabled = false
	Duel.leave(player)
	sessions[player] = nil
	task.spawn(meetFriends)
	for _, other in sessions do
		other.robbedBy[s] = nil
	end
	if s.loaded then
		local id = player.UserId
		saving[id] = (saving[id] or 0) + 1
		Data.save(player, s.data, true)
		saving[id] = saving[id] > 1 and saving[id] - 1 or nil
	end
end)

game:BindToClose(function()
	local waiting = 0
	for player, s in sessions do
		if s.loaded then
			waiting += 1
			task.spawn(function()
				Data.save(player, s.data, true)
				waiting -= 1
			end)
		end
	end
	local started = os.clock()
	-- also the last person out, whose save may still be on its way
	while (waiting > 0 or next(saving)) and os.clock() - started < 25 do
		task.wait(0.1)
	end
end)

-- the Guardian ----------------------------------------------------------
-- The server moves one hidden part; each player's device draws the monster smoothly.

local guard = Build.part(workspace, Vector3.new(4, 4, 4), CFrame.new(World.Lair), Color3.new(), { solid = false, shadow = false, transparency = 1, name = "Guardian" })

local function guardStep(dt)
	local here = guard.Position
	local target, best, goal = nil, Config.GuardSight, World.Lair
	for player, s in sessions do
		local root = s.ready and rootOf(player)
		-- learners are ignored, and so is anyone it can't see or reach
		if root and s.data.step >= 3 and root.Position.Z < World.Border and root.Position.Y - math.max(Zones.height(root.Position.X, root.Position.Z), 0) < 15 and not active(s, "Invisible") and not Zones.campAt(root.Position.X, root.Position.Z)
			and ((root.Position - World.Lair) * Vector3.new(1, 0, 1)).Magnitude < Config.GuardRange then
			local flat = Vector3.new(root.Position.X, 0, root.Position.Z)
			local distance = (flat - here).Magnitude
			if distance < Config.GuardReach then
				lose(player)
				moveHome(player)
				Notice:FireClient(player, "The Guardian caught you!", "caught")
			elseif distance < Config.GuardSight then
				distance *= s.carrying and 0.6 or 1 -- of those it sees, it prefers egg thieves
				if distance < best and (s.carrying or distance < Config.GuardNear and os.clock() - (s.fighting or -9) > 5) then
					target, best, goal = player, distance, flat
				end
			end
		end
	end
	guard:SetAttribute("Chasing", target and target.UserId or 0)
	local offset = goal - here
	if offset.Magnitude > 0.5 then
		local step = math.min(Config.GuardSpeed * dt, offset.Magnitude)
		guard.CFrame = CFrame.lookAt(here + offset.Unit * step, here + offset.Unit * (step + 1))
	end
end

-- carrying: delivery, theft and movement checks -------------------------

local function carryStep()
	local now = os.clock()
	for player, s in sessions do
		local root = s.ready and rootOf(player)
		if not root then
			continue
		end
		if s.climbed and root.Position.Y < 10 and not active(s, "Climb") then
			s.climbed = false
		end
		if not s.carrying then
			continue
		end
		if not s.lastCheck then
			s.lastSpot, s.lastCheck = root.Position, now
		end
		local elapsed = now - s.lastCheck
		if elapsed >= 0.5 then
			local moved = (root.Position - s.lastSpot) * Vector3.new(1, 0, 1)
			if not Rules.moveOk(moved.Magnitude, elapsed, Config.CarrySpeed + Config.SpeedBonus) then
				lose(player)
				Notice:FireClient(player, "You dropped the egg.")
				continue
			end
			s.lastSpot, s.lastCheck = root.Position, now
		end
		local fromHome = root.Position - plots[s.plot].center
		-- beginners learn the whole way home first
		if math.abs(fromHome.X) < 21 and math.abs(fromHome.Z) < 21 or s.data.step >= 4 and Zones.campAt(root.Position.X, root.Position.Z, Zones.DROP) then
			-- the last hop counts too, or a teleport straight home would slip through
			local hop = (root.Position - s.lastSpot) * Vector3.new(1, 0, 1)
			if Rules.moveOk(hop.Magnitude, now - s.lastCheck, Config.CarrySpeed + Config.SpeedBonus) then
				deliver(player)
			else
				lose(player)
			end
			continue
		end
		for thief, other in sessions do
			local thiefRoot = thief ~= player and other.ready and rootOf(thief)
			if
				thiefRoot
				and (thiefRoot.Position - root.Position).Magnitude < Config.StealRange
				and not Zones.campAt(root.Position.X, root.Position.Z)
				and Rules.canSteal(s, other, now, root.Position.Z, thiefRoot.Position.Z, Config, World.Border)
			then
				local kind = drop(player)
				sync(player)
				endInvisible(thief) -- thieves don't stay hidden
				carry(thief, kind)
				act(thief)
				act(player)
				s.robbedBy[other] = now + Config.RepeatStealDelay
				other.robbedBy[s] = now + Config.StealImmunity * 2
				Notice:FireClient(player, `{thief.DisplayName} stole your egg! Chase them!`, "stolen")
				Notice:FireClient(thief, "Egg stolen! Get it to town!", "grab")
				break
			end
		end
	end
end

Townsfolk.start()
Wild.start({
	sessions = sessions,
	rootOf = rootOf,
	hidden = function(s)
		return active(s, "Invisible")
	end,
	tell = function(player, ...)
		Notice:FireClient(player, ...)
	end,
	fight = function(player, ...)
		Fight:FireClient(player, ...)
	end,
	reward = reward,
	quest = quest,
	hatch = hatch,
	act = act,
	sync = sync,
	gear = function(player, stage, odds)
		local s = sessions[player]
		local id = Combat.GearOrder[math.random(#Combat.GearOrder)]
		local tier = Combat.rollTier(math.random(), odds)
		local kept = Combat.found(s.data, id, tier)
		local coins = 0
		if kept then
			refresh(player)
		else -- no better than what's worn, so it's sold on the spot
			coins = Journey.coins(stage) * 4 * tier
			Rules.gain(s.data, coins)
		end
		Fight:FireClient(player, "gear", id, tier, kept, coins)
	end,
	weapon = function(player) -- what a hidden chest held
		local s = sessions[player]
		local tier = Combat.rollTier(math.random(), Combat.ChestOdds)
		local id = Combat.Designs[tier][math.random(#Combat.Designs[tier])]
		local held = Combat.addWeapon(s.data, id)
		Fight:FireClient(player, "weapon", id, held, s.data.weapons[id])
		if tier >= 4 then
			for other in sessions do
				if other ~= player then
					Notice:FireClient(other, `{player.DisplayName} found {Combat.Weapons[id].title} ({Combat.Tiers[tier]}) in a chest!`, "upgrade")
				end
			end
		end
	end,
	bounty = function(player)
		if Journey.bounty(sessions[player].data, today()) then
			Notice:FireClient(player, "Rook's bounty is done. Here's a boss egg!", "upgrade")
			hatch(player, "Boss")
		end
	end,
})

Duel.start({
	sessions = sessions,
	rootOf = rootOf,
	tell = function(player, ...)
		Notice:FireClient(player, ...)
	end,
	fight = function(player, ...)
		Fight:FireClient(player, ...)
	end,
	act = act,
	sync = sync,
	calm = function(player)
		local s = sessions[player]
		if s.power then
			s.power.activeUntil = math.min(s.power.activeUntil, os.clock())
		end
		refresh(player)
		PowerUsed:FireClient(player, nil, 0, s.power and math.max(s.power.readyAt - os.clock(), 0) or 0)
	end,
})

local since, wildSince = 0, 0
RunService.Heartbeat:Connect(function(dt)
	since += dt
	wildSince += dt
	if wildSince >= 0.1 then
		Wild.step(math.min(wildSince, 0.3))
		Duel.step(wildSince)
		wildSince = 0
	end
	if since >= 0.05 then
		guardStep(since)
		carryStep()
		since = 0
	end
end)

-- coins and autosave ----------------------------------------------------

while true do
	for _ = 1, 120 do
		task.wait(1)
		for player, s in sessions do
			if s.ready then
				Rules.earn(s.data, Config)
				if Journey.tickBoosts(s.data) then
					sync(player)
				end
				player:SetAttribute("Score", math.floor(s.data.earned))
				s.coinStat.Value = math.floor(s.data.coins)
				player:SetAttribute("Coins", s.data.coins)
				-- wounds close quickly in town, slowly after a fight
				local root, humanoid = rootOf(player)
				local sheltered = root and (root.Position.Z > World.Border or Zones.campAt(root.Position.X, root.Position.Z))
				if root and s.data.step >= 4 then
					find(player, s, root)
				end
				if root and humanoid.Health < humanoid.MaxHealth and (sheltered or os.clock() - (s.hurtAt or 0) > 4) then
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + (sheltered and 20 or 6))
				end
				-- respawn after about three seconds, however the character was lost
				s.deadFor = rootOf(player) and 0 or (s.deadFor or 0) + 1
				if s.deadFor >= 3 then
					s.deadFor = 0
					lose(player)
					task.spawn(player.LoadCharacter, player)
				end
			end
		end
	end
	for player, s in sessions do
		if s.loaded and s.ready then
			task.spawn(Data.save, player, s.data, false)
		end
	end
end
