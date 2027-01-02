local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Hud = require(script.Parent.Hud)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local function remote(name)
	return ReplicatedStorage:WaitForChild(name)
end
local UsePower, Equip = remote("UsePower"), remote("Equip")
local Train, Shop, Skill = remote("Train"), remote("Shop"), remote("Skill")

local data, packs
local activeName
local activeUntil, readyAt, coolTotal = 0, 0, Config.Cooldown

-- first-time guide ------------------------------------------------------

local GUIDE = {
	"1/3  Follow the green beam and grab an egg",
	"2/3  Carry the egg back to your home",
	"3/3  Tap the round button to use your power",
}
-- words for a keyboard, unless the screen can be touched
local KEYS = game:GetService("UserInputService").KeyboardEnabled and not game:GetService("UserInputService").TouchEnabled
if KEYS then
	GUIDE[3] = "3/3  Press Q to use your power"
	-- Roblox's chat would cover the goal at the top left
	local chat = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration")
	if chat then
		chat.VerticalAlignment = Enum.VerticalAlignment.Bottom
	end
end
local arrow = Instance.new("Part")
arrow.Name = "GuideArrow"
arrow.Anchored = true
arrow.CanCollide, arrow.CanQuery, arrow.CanTouch = false, false, false
arrow.Transparency = 1
arrow.Size = Vector3.one
local from, to = Instance.new("Attachment"), Instance.new("Attachment")
from.Parent, to.Parent = arrow, arrow
local beam = Instance.new("Beam")
beam.Attachment0, beam.Attachment1 = from, to
beam.Width0, beam.Width1 = 2.2, 2.2
beam.FaceCamera = true
beam.LightEmission = 0.6
beam.Color = ColorSequence.new(Color3.fromRGB(110, 255, 130))
beam.Transparency = NumberSequence.new(0.25)
beam.Enabled = false
beam.Parent = arrow
arrow.Parent = workspace

local step, lesson
local function showGuide(new)
	if new == step then
		return
	end
	local finished = step == 3 and new == 4
	step = new
	Hud.guide(GUIDE[new] or (finished and "Now hunt wild beasts! Your goal is at the top left") or nil)
	if finished then
		task.delay(7, function()
			if step == 4 and not lesson then
				Hud.guide(nil)
			end
		end)
	end
end

-- two more lessons, each given at the moment it's needed and gone once done
local lessons = { attack = KEYS and "Hold the left mouse button to attack!" or "Hold ATTACK to swing your weapon!", special = KEYS and "Press R for your beast's special move!" or "Tap SPECIAL for your beast's big move!", dodge = KEYS and "Red ground hurts! Move, or press F to dodge" or "Red ground hurts! Move, or tap DODGE" }
local function teach(name)
	if data and data.stage <= 2 and data.level < 12 and step == 4 and lessons[name] and not lesson then
		lesson = name
		Hud.guide(lessons[name])
		task.delay(12, function()
			if lesson == name then
				lesson = nil
				Hud.guide(nil)
			end
		end)
	end
end
local function learned(name)
	lessons[name] = nil
	if lesson == name then
		lesson = nil
		Hud.guide(nil)
	end
end

local guideUntil, wayTo = 0, nil
-- shows the way to the next hunt or boss, or to the named camp until you are there
function Hud.onGuide(name)
	wayTo = name
	guideUntil = os.clock() + 30
end
-- far things are reached by road
local function byRoad(goal, position)
	return ((goal - position) * Vector3.new(1, 0, 1)).Magnitude > 130 and Zones.way(position, goal) or goal
end

local function guideTarget(position)
	if step == 1 then
		local best, nearest
		for _, egg in CollectionService:GetTagged("NestEgg") do
			if egg:GetAttribute("Kind") == "Meadow" and egg:IsDescendantOf(workspace) then
				local distance = (egg:GetPivot().Position - position).Magnitude
				if not nearest or distance < nearest then
					best, nearest = egg:GetPivot().Position, distance
				end
			end
		end
		return best
	elseif step == 2 then
		local spawn = player.RespawnLocation
		return spawn and spawn.Position
	end
	local _, zone = Journey.place(data and data.stage or 1)
	local here = Zones.campAt(position.X, position.Z)
	if wayTo and here == wayTo then
		wayTo = nil
	end
	-- an area never seen before: lead the way until they arrive
	local new = step == 4 and data.stage > 1 and not Journey.knows(data, zone) and Zones.at(position.X, position.Z) ~= zone
	if data and step == 4 and (wayTo or new) then
		local camp = Zones.Camps[wayTo or zone]
		return byRoad(Vector3.new(camp.x, 2, camp.z), position)
	elseif data and step == 4 and (data.stage <= 2 or os.clock() < guideUntil) then
		-- to the hunting ground, then to its boss
		local info = Journey.Zones[zone]
		if data.hunts >= Journey.hunts(data.stage) then
			return (info.arena - position).Magnitude > 26 and byRoad(info.arena, position) or nil
		end
		local best, nearest
		for _, foe in CollectionService:GetTagged("Foe") do
			if foe:GetAttribute("Zone") == zone and not foe:GetAttribute("Boss") and foe:GetAttribute("Health") > 0 then
				local distance = (foe.Position - position).Magnitude
				if not nearest or distance < nearest then
					best, nearest = foe.Position, distance
				end
			end
		end
		return best and nearest > 20 and byRoad(best + Vector3.new(0, 2, 0), position) or nil
	end
	return nil
end

-- server updates --------------------------------------------------------

function Hud.refresh()
	if data then
		Hud.update(data, packs)
	end
end

-- the sign over every nest shows this player's own chances
local function nestSign(egg)
	local label = data and egg.PrimaryPart and egg.PrimaryPart:FindFirstChild("Label")
	if label then
		label.Text.Text = Journey.sign(data, egg:GetAttribute("Kind"), Config)
	end
end
CollectionService:GetInstanceAddedSignal("NestEgg"):Connect(function(egg)
	task.defer(nestSign, egg)
end)
local signed
local function nestSigns()
	local mark = data.stage * 2 + (data.dry >= Journey.PITY and 1 or 0)
	if signed ~= mark then
		signed = mark
		for _, egg in CollectionService:GetTagged("NestEgg") do
			nestSign(egg)
		end
	end
end

remote("State").OnClientEvent:Connect(function(newData, bought)
	data, packs = newData, bought or {}
	Hud.refresh()
	nestSigns()
	showGuide(data.step)
end)
remote("Notice").OnClientEvent:Connect(Hud.toast)
remote("Hatched").OnClientEvent:Connect(Hud.hatch)
remote("PowerUsed").OnClientEvent:Connect(function(name, duration, total)
	activeName = name
	activeUntil = os.clock() + duration
	readyAt = os.clock() + total
	coolTotal = math.max(total - duration, 1)
	if name then
		play("power")
	end
end)

local function showCoins()
	Hud.coins(player:GetAttribute("Coins") or 0, player:GetAttribute("Income") or 0)
end
player:GetAttributeChangedSignal("Coins"):Connect(showCoins)
player:GetAttributeChangedSignal("Income"):Connect(showCoins)
showCoins()

-- input -----------------------------------------------------------------

-- slot 1 leads, 2 and 3 help
function Hud.onEquip(name, slot)
	if player:GetAttribute("Duel") then
		Hud.toast("No swapping in a duel!")
	elseif data and data.creatures[name] then
		play("swap")
		if (slot or 1) > 1 then
			Skill:FireServer("team", `{slot} {name}`)
		else
			Equip:FireServer(name)
		end
	else
		Hud.toast("You haven't hatched this one yet.")
	end
end

function Hud.onTrain(all)
	Train:FireServer(all)
end
function Hud.onShop(id)
	Shop:FireServer(id)
end

function Hud.onSkill(action, id)
	Skill:FireServer(action, id)
end

-- talking to someone in town opens their panel
local function addNpc(spot)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by client/Prompts
	prompt.ActionText = "Talk"
	prompt.ObjectText = require(ReplicatedStorage.Shared.World).Npcs[spot:GetAttribute("Opens")].name
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function()
		play("swap")
		Hud.open(spot:GetAttribute("Opens"))
	end)
end
CollectionService:GetInstanceAddedSignal("Npc"):Connect(addNpc)
for _, spot in CollectionService:GetTagged("Npc") do
	addNpc(spot)
end

-- every waystone opens the map
local function addStone(spot)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by client/Prompts
	prompt.ActionText = "Travel"
	local camp = Zones.Camps[spot:GetAttribute("Place")]
	prompt.ObjectText = camp and camp.title or "Waystone"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = spot
	prompt.Triggered:Connect(function()
		if data and data.step >= 4 then
			play("swap")
			Hud.map()
		else
			Hud.toast("Bring home your first egg, then travel the world!")
		end
	end)
end
CollectionService:GetInstanceAddedSignal("Waystone"):Connect(addStone)
for _, spot in CollectionService:GetTagged("Waystone") do
	addStone(spot)
end

local function usePower()
	if player:GetAttribute("Duel") then
		Hud.toast("No powers in a duel: win with timing!")
	elseif os.clock() >= readyAt then
		UsePower:FireServer()
	end
end
Hud.power.Activated:Connect(usePower)
ContextActionService:BindAction("UsePower", function(_, state)
	if state == Enum.UserInputState.Begin then
		usePower()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)

-- the beast's special move, and a quick dash that nothing can hit
local Fights = require(script.Parent.Fights)
local Moves = require(script.Parent.Moves)
local function useSpecial()
	if Fights.near and Hud.canSpecial() then
		learned("special")
		Skill:FireServer("special")
	end
end
local function useDodge()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not Fights.near or not Hud.canDodge() or not root or not humanoid or humanoid.Health <= 0 or character:FindFirstChild("CarriedEgg") then
		return
	end
	Hud.dodged()
	learned("dodge")
	Skill:FireServer("dodge")
	play("dodge")
	local way = humanoid.MoveDirection
	way = way.Magnitude > 0.1 and way.Unit or -root.CFrame.LookVector * Vector3.new(1, 0, 1)
	Moves.puff(root.Position - Vector3.new(0, 2, 0), Color3.fromRGB(225, 235, 245), 8, { texture = Config.Textures.Puff, size = 1.4, grow = 2, speed = 8, light = 0.2, thin = 0.4 })
	local ends = os.clock() + 0.2
	while os.clock() < ends and root.Parent do
		root.AssemblyLinearVelocity = Vector3.new(way.X * 64, root.AssemblyLinearVelocity.Y, way.Z * 64)
		RunService.Heartbeat:Wait()
	end
end
local Arms = require(script.Parent.Arms)
Arms.bind(Hud.attack, function()
	if Arms.swing(function()
		Skill:FireServer("swing")
	end) then
		learned("attack")
	end
end)
Hud.special.Activated:Connect(useSpecial)
Hud.dodge.Activated:Connect(useDodge)
for name, action in { Special = { useSpecial, Enum.KeyCode.R, Enum.KeyCode.ButtonY }, Dodge = { useDodge, Enum.KeyCode.F, Enum.KeyCode.ButtonB } } do
	ContextActionService:BindAction(name, function(_, state)
		if state == Enum.UserInputState.Begin then
			task.spawn(action[1])
		end
		return Enum.ContextActionResult.Pass
	end, false, action[2], action[3])
end

-- every frame -----------------------------------------------------------

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.Heartbeat:Connect(function()
	if not data then
		return
	end
	local now = os.clock()
	local info = Config.Creatures[data.equipped]
	local running = now < activeUntil
	Hud.showPower(running and activeName or info.power, info.color, activeUntil - now, Config.PowerDuration, readyAt - now, coolTotal)

	Hud.fighting(Fights.near and data.step >= 3, data.equipped)
	Hud.showAttack(data.step >= 4 and not player:GetAttribute("Duel"), data.weapon)
	if Fights.near and lessons.attack then
		teach("attack")
	elseif Fights.near and Hud.canSpecial() then
		teach("special")
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		beam.Enabled = false
		return
	end

	local goal = not player:GetAttribute("Duel") and guideTarget(root.Position) or nil
	beam.Enabled = goal ~= nil
	if goal then
		from.WorldPosition = root.Position - Vector3.new(0, 1.5, 0)
		to.WorldPosition = goal
	end

	-- wall climb: rise while walking into something solid
	if running and activeName == "Climb" and humanoid.MoveDirection.Magnitude > 0.1 then
		rayParams.FilterDescendantsInstances = { character }
		local direction = humanoid.MoveDirection.Unit * 3
		if workspace:Raycast(root.Position, direction, rayParams) or workspace:Raycast(root.Position - Vector3.new(0, 2.5, 0), direction, rayParams) then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, Config.ClimbSpeed, v.Z)
		end
	end
end)

require(script.Parent.Effects)
require(script.Parent.Prompts)(player)
require(script.Parent.Stands)
require(script.Parent.People)
local Scenery = require(script.Parent.Scenery)
local Scene = require(script.Parent.Scene)
task.spawn(function()
	while not player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	Scene.opening()
	if data and data.step >= 4 and (Hud.dailyReady() or player:GetAttribute("AwayCoins") or Journey.comebackReady(data)) then
		Hud.offer(player:GetAttribute("AwayCoins") and "🎁 Welcome back! Tap to see your gifts" or "🎁 Your daily gift is ready. Tap here!", "daily")
	end
end)
-- once, on the first visit, in a quiet moment after the first boss: ask for a like, promise the next gift
task.spawn(function()
	local calm = 0
	while true do
		task.wait(1)
		if data and (data.visits > 1 or data.comeback) then
			return
		end
		local quiet = data and data.stage >= 2 and not Fights.near and not Hud.isOpen() and not Scene.filming
		calm = quiet and calm + 1 or 0
		if calm >= 5 then
			Hud.offer("👍 Having fun? Tap here!", "thanks")
			return
		end
	end
end)
remote("Fight").OnClientEvent:Connect(function(kind, ...)
	if kind == "travel" then
		play("power")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		Hud.veil(0.55)
		if root then
			Scenery.fill(root.Position, 0.05)
		end
		return
	elseif kind == "danger" or kind == "strike" then
		teach("dodge")
	end
	Fights.on(kind, ...)
end)
