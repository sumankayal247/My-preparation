local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Hud = require(script.Parent.Hud)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local function remote(name)
	return ReplicatedStorage:WaitForChild(name)
end
local UsePower, Equip = remote("UsePower"), remote("Equip")

local data, hasPass
local activeName
local activeUntil, readyAt, coolTotal = 0, 0, Config.Cooldown

-- first-time guide ------------------------------------------------------

local GUIDE = {
	"1/3  Follow the green beam and grab an egg",
	"2/3  Carry the egg back to your home",
	"3/3  Tap the round button to use your power",
}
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

local step
local function showGuide(new)
	if new == step then
		return
	end
	local finished = step == 3 and new == 4
	step = new
	Hud.guide(GUIDE[new] or (finished and "Now watch out for the Guardian and egg thieves!") or nil)
	if finished then
		task.delay(7, function()
			Hud.guide(nil)
		end)
	end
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
	return nil
end

-- server updates --------------------------------------------------------

function Hud.refresh()
	if data then
		Hud.update(data, hasPass)
	end
end

remote("State").OnClientEvent:Connect(function(newData, pass)
	data, hasPass = newData, pass
	Hud.refresh()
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

function Hud.onEquip(name)
	if data and data.creatures[name] then
		play("swap")
		Equip:FireServer(name)
	else
		Hud.toast("You haven't hatched this one yet.")
	end
end

local function usePower()
	if os.clock() >= readyAt then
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

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		beam.Enabled = false
		return
	end

	local goal = guideTarget(root.Position)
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
local Scene = require(script.Parent.Scene)
task.spawn(function()
	while not player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	Scene.opening()
end)
