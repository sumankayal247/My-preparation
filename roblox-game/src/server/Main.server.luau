local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage.Shared.Config)
local Rules = require(ReplicatedStorage.Shared.Rules)
local World = require(script.Parent.World)

World.build()

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = ReplicatedStorage
	return r
end
local UsePower = remote("UsePower")
local Equip = remote("Equip")
local State = remote("State")
local Notice = remote("Notice")

local storeOk, store = pcall(DataStoreService.GetDataStore, DataStoreService, "CritterClash_v1")
local sessions = {}

local function send(player)
	local s = sessions[player]
	if s then
		State:FireClient(player, s.data, s.power)
	end
end

local function humanoidOf(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid, character:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

local function active(s, power)
	return s.activePower == power and s.power ~= nil and os.clock() < s.power.activeUntil
end

local function refreshSpeed(player)
	local s, humanoid = sessions[player], humanoidOf(player)
	if not s or not humanoid then
		return
	end
	local speed = s.carrying and Config.CarrySpeed or Config.WalkSpeed
	if active(s, "Speed") then
		speed = Config.BoostSpeed - (s.carrying and 4 or 0)
	end
	humanoid.WalkSpeed = speed
end

local function setVisible(character, visible)
	for _, item in character:GetDescendants() do
		if (item:IsA("BasePart") or item:IsA("Decal")) and item.Name ~= "HumanoidRootPart" and item.Name ~= "CarriedEgg" then
			if not visible and item:GetAttribute("Shown") == nil then
				item:SetAttribute("Shown", item.Transparency)
				item.Transparency = 1
			elseif visible and item:GetAttribute("Shown") ~= nil then
				item.Transparency = item:GetAttribute("Shown")
				item:SetAttribute("Shown", nil)
			end
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = visible and Enum.HumanoidDisplayDistanceType.Viewer or Enum.HumanoidDisplayDistanceType.None
	end
end

local function drawPets(player)
	local s = sessions[player]
	local plot = World.plots[s.plot]
	plot.pets:ClearAllChildren()
	local index = 0
	for name, level in s.data.creatures do
		local position = plot.floor.Position + Vector3.new(-12 + index * 12, 2, -10)
		local pet = World.part(name, Vector3.new(3, 3, 3), position, Config.Creatures[name].color, plot.pets)
		World.label(pet, `{name} Lv.{level}`, 3)
		index += 1
	end
end

local function dropCarried(player)
	local s = sessions[player]
	if not s or not s.carrying then
		return nil
	end
	local nestName = s.carrying
	s.carrying = nil
	Rules.tutorial(s.data, "lost")
	local egg = player.Character and player.Character:FindFirstChild("CarriedEgg")
	if egg then
		egg:Destroy()
	end
	refreshSpeed(player)
	send(player)
	return nestName
end

local function respawnEgg(nestName)
	task.delay(Config.EggRespawn, function()
		local nest = World.nests[nestName]
		nest.egg.Transparency = 0
		nest.egg:FindFirstChildOfClass("BillboardGui").Enabled = true
		nest.prompt.Enabled = true
	end)
end

local function carry(player, nestName)
	local s = sessions[player]
	local humanoid, root = humanoidOf(player)
	if not s or not humanoid or not root then
		return false
	end
	s.carrying = nestName
	s.immuneUntil = os.clock() + Config.StealImmunity
	local egg = Instance.new("Part")
	egg.Name = "CarriedEgg"
	egg.Shape = Enum.PartType.Ball
	egg.Size = Vector3.new(3, 3, 3)
	egg.Color = Color3.fromRGB(245, 240, 220)
	egg.CanCollide = false
	egg.Massless = true
	egg.CFrame = root.CFrame * CFrame.new(0, 4, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = egg
	weld.Parent = egg
	egg.Parent = player.Character
	refreshSpeed(player)
	Rules.tutorial(s.data, "grab")
	send(player)
	return true
end

for nestName, nest in World.nests do
	nest.prompt.Triggered:Connect(function(player)
		local s = sessions[player]
		if not nest.prompt.Enabled or not s or s.carrying or not carry(player, nestName) then
			return
		end
		nest.prompt.Enabled = false
		nest.egg.Transparency = 1
		nest.egg:FindFirstChildOfClass("BillboardGui").Enabled = false
		respawnEgg(nestName)
		Notice:FireClient(player, "Run home! Others can steal it.", "grab")
	end)
end

UsePower.OnServerEvent:Connect(function(player)
	local s = sessions[player]
	if not s or not humanoidOf(player) then
		return
	end
	local state = Rules.activate(s.power, os.clock(), s.hasPass, Config)
	if not state then
		return
	end
	s.power = state
	s.activePower = Config.Creatures[s.data.equipped].power
	local character = player.Character
	if s.activePower == "Invisible" then
		setVisible(character, false)
	end
	refreshSpeed(player)
	Rules.tutorial(s.data, "power")
	State:FireClient(player, s.data, {
		name = s.activePower,
		duration = Config.PowerDuration,
		total = state.readyAt - os.clock(),
	})
	task.delay(Config.PowerDuration, function()
		if player.Character == character then
			setVisible(character, true)
			refreshSpeed(player)
		end
	end)
end)

Equip.OnServerEvent:Connect(function(player, name)
	local s = sessions[player]
	if s and type(name) == "string" and s.data.creatures[name] then
		s.data.equipped = name
		send(player)
	end
end)

local function save(player)
	local s = sessions[player]
	-- never overwrite a save we failed to read
	if s and s.loaded and storeOk then
		local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), s.data)
		if not ok then
			warn("Save failed: " .. tostring(err))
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
	local s = { plot = index, data = Rules.newData(Config), loaded = false }
	sessions[player] = s

	if storeOk then
		local ok, saved = pcall(store.GetAsync, store, tostring(player.UserId))
		if ok then
			s.data = Rules.sanitize(saved, Config)
			s.loaded = true
		end
	end
	if Config.CooldownPassId > 0 then
		local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Config.CooldownPassId)
		s.hasPass = ok and owns
	end
	if not player.Parent then
		sessions[player] = nil
		return
	end

	local plot = World.plots[index]
	plot.sign.Text = player.DisplayName .. "'s plot"
	player.RespawnLocation = plot.spawn
	player.CharacterAdded:Connect(function(character)
		s.carrying = nil
		local humanoid = character:WaitForChild("Humanoid")
		humanoid.Died:Connect(function()
			dropCarried(player)
			task.delay(3, function()
				if player.Parent then
					player:LoadCharacter()
				end
			end)
		end)
	end)
	player:SetAttribute("Plot", index)
	player:LoadCharacter()
	drawPets(player)
	send(player)
end

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if not s then
		return
	end
	save(player)
	World.plots[s.plot].pets:ClearAllChildren()
	World.plots[s.plot].sign.Text = "Empty plot"
	sessions[player] = nil
end)

game:BindToClose(function()
	for player in sessions do
		save(player)
	end
end)

-- guard: chases the nearest visible player in the wild zone
local HOME = Vector3.new(0, 5, -170)
local guard = World.part("Guardian", Vector3.new(10, 10, 10), HOME, Color3.fromRGB(180, 40, 40))
guard.CanCollide = false
World.label(guard, "Guardian", 8)

local function sendHome(player)
	local s = sessions[player]
	local _, root = humanoidOf(player)
	if s and root then
		dropCarried(player)
		player.Character:PivotTo(World.plots[s.plot].spawn.CFrame + Vector3.new(0, 4, 0))
		Notice:FireClient(player, "The Guardian caught you!", "caught")
	end
end

RunService.Heartbeat:Connect(function(dt)
	local target, best, targetPosition = nil, 90, HOME
	for player, s in sessions do
		local _, root = humanoidOf(player)
		if root and root.Position.Z < -40 and root.Position.Y < 15 and not active(s, "Invisible") then
			local distance = (root.Position - guard.Position).Magnitude
			if distance < best then
				target, best, targetPosition = player, distance, root.Position
			end
		end
	end
	local offset = Vector3.new(targetPosition.X, HOME.Y, targetPosition.Z) - guard.Position
	if offset.Magnitude > 0.5 then
		guard.Position += offset.Unit * math.min(14 * dt, offset.Magnitude)
	end
	if target and best < 8 then
		sendHome(target)
	end

	-- delivering and stealing
	for player, s in sessions do
		local _, root = humanoidOf(player)
		if not s.carrying or not root then
			continue
		end
		local offsetHome = root.Position - World.plots[s.plot].floor.Position
		if math.abs(offsetHome.X) < 22 and math.abs(offsetHome.Z) < 22 then
			Rules.tutorial(s.data, "hatch") -- before dropping, which counts as losing it
			local nestName = dropCarried(player)
			local creature = Rules.hatch(Config.Nests[nestName], math.random())
			Rules.addCreature(s.data, creature)
			drawPets(player)
			send(player)
			Notice:FireClient(player, `Your egg hatched: {creature}!`, "hatch")
		elseif os.clock() >= s.immuneUntil then
			for thief, other in sessions do
				local _, thiefRoot = humanoidOf(thief)
				if thief ~= player and not other.carrying and thiefRoot and (thiefRoot.Position - root.Position).Magnitude < Config.StealRange then
					local nestName = dropCarried(player)
					carry(thief, nestName)
					Notice:FireClient(player, `{thief.DisplayName} stole your egg!`, "stolen")
					Notice:FireClient(thief, "Egg stolen! Run home!", "grab")
					break
				end
			end
		end
	end
end)

-- coins and autosave
task.spawn(function()
	local ticks = 0
	while true do
		task.wait(1)
		ticks += 1
		for player, s in sessions do
			s.data.coins += Rules.income(s.data, Config)
			State:FireClient(player, s.data)
			if ticks % 120 == 0 then
				task.spawn(save, player)
			end
		end
	end
end)
