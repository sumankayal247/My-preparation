-- Everything that moves but doesn't affect the rules, drawn on each player's own device.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require(ReplicatedStorage.Shared.Build)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local NEAR = 110 -- things farther than this aren't animated, to save phones

-- beasts and eggs
local bobbing = {}
local homes = setmetatable({}, { __mode = "k" }) -- kept when an egg goes and comes back, so it never drifts
local function watch(tag, height, speed, turn)
	local function add(model)
		bobbing[model] = { home = homes[model], height = height, speed = speed, turn = turn, offset = math.random() * 6 }
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(model)
		bobbing[model] = nil
	end)
	for _, model in CollectionService:GetTagged(tag) do
		add(model)
	end
end
watch("Critter", 0.1, 1.6, 0.12)
watch("NestEgg", 0.12, 2, 0.12)

-- the Guardian: follow the server's hidden marker smoothly
local marker = workspace:WaitForChild("Guardian")
local beast = Build.guardian(marker.CFrame, workspace)
local pieces = {}
local bodyHeight = 8
local center = marker.CFrame * CFrame.new(0, bodyHeight, 0)
for _, p in beast:GetChildren() do
	if p:IsA("BasePart") then
		pieces[p] = center:ToObjectSpace(p.CFrame)
	end
end
local SWING = { ArmL = 1, ArmR = -1, LegL = -1, LegR = 1 }
local shown, stride = marker.CFrame, 0
local parts, frames = {}, {}
for p in pieces do
	table.insert(parts, p)
end

local zzz = Build.label(beast.PrimaryPart, "z z z", 13)
local wasChasing = false

local function stepGuardian(dt)
	local before = shown.Position
	shown = shown:Lerp(marker.CFrame, 1 - math.exp(-9 * dt))
	stride += (shown.Position - before).Magnitude * 0.28
	local chasing = (marker:GetAttribute("Chasing") or 0) ~= 0
	local moving = (marker.Position - shown.Position).Magnitude > 0.3
	zzz.Text = chasing and "!" or moving and "" or "z z z"
	zzz.TextColor3 = chasing and Color3.fromRGB(255, 90, 60) or Color3.new(1, 1, 1)
	if chasing and not wasChasing and marker:GetAttribute("Chasing") == player.UserId then
		play("roar")
	end
	wasChasing = chasing

	local bounce = moving and math.abs(math.sin(stride)) * 0.7 or math.sin(os.clock() * 1.5) * 0.15
	local base = shown * CFrame.new(0, bodyHeight + bounce, 0) * CFrame.Angles(moving and -0.08 or 0, 0, moving and math.sin(stride) * 0.05 or 0)
	for i, p in parts do
		local offset = pieces[p]
		local side = SWING[p.Name]
		if side and moving then
			-- swing from the shoulder or hip
			local joint = CFrame.new(0, p.Name:sub(1, 3) == "Arm" and 3.5 or -3, 0)
			offset = joint * CFrame.Angles(math.sin(stride) * 0.6 * side, 0, 0) * joint:Inverse() * offset
		end
		frames[i] = base * offset
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- each player's equipped beast runs beside them
local Config = require(ReplicatedStorage.Shared.Config)
local companions = {}
local FOLLOW_SCALE = 0.7

local function stepCompanions(dt, eye)
	for other, pet in companions do
		if not other.Parent then
			pet.model:Destroy()
			companions[other] = nil
		end
	end
	for _, other in Players:GetPlayers() do
		local name = other:GetAttribute("Beast")
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local pet = companions[other]
		if pet and pet.name ~= name then
			pet.model:Destroy()
			pet = nil
			companions[other] = nil
		end
		if not name or not root then
			continue
		end
		if not pet then
			pet = { name = name, model = Build.critter(name, root.CFrame, FOLLOW_SCALE * Config.Creatures[name].scale), hover = Config.Creatures[name].power == "Invisible", run = 0 }
			Build.aura(pet.model, name)
			pet.at = root.CFrame
			companions[other] = pet
		end
		local visible = other:GetAttribute("Invisible") ~= true and (root.Position - eye).Magnitude < NEAR * 1.5
		pet.model.Parent = visible and workspace or nil
		if not visible then
			pet.at = root.CFrame
			continue
		end
		local goal = root.CFrame * CFrame.new(4.2, 1.6 * FOLLOW_SCALE * Config.Creatures[name].scale - 3, 3.2)
		local before = pet.at.Position
		pet.at = (goal.Position - before).Magnitude > 60 and goal or pet.at:Lerp(goal, 1 - math.exp(-7 * dt))
		local speed = (pet.at.Position - before).Magnitude / math.max(dt, 0.001)
		pet.run += math.min(speed, 30) * dt * 0.7
		local moving = math.min(speed / 14, 1)
		local lift = pet.hover and 0.6 + math.sin(os.clock() * 2) * 0.25 or math.abs(math.sin(pet.run)) * 0.45 * moving
		pet.model:PivotTo(pet.at * CFrame.new(0, lift, 0) * CFrame.Angles(math.sin(pet.run * 2) * 0.09 * moving, 0, 0))
	end
end

-- the air thickens and darkens the deeper you go into the wild
local Lighting = game:GetService("Lighting")
local air, grade = Lighting:WaitForChild("Atmosphere"), Lighting:WaitForChild("Color")
local CALM, GRIM = air.Color, Color3.fromRGB(120, 95, 150)
local depth = 0

local function stepMood(dt, eye)
	depth += (math.clamp((-70 - eye.Z) / 190, 0, 1) - depth) * (1 - math.exp(-1.5 * dt))
	air.Color = CALM:Lerp(GRIM, depth)
	air.Density = 0.28 + depth * 0.1
	grade.Brightness = -0.05 * depth
	grade.Contrast = 0.07 + 0.1 * depth
end

RunService.RenderStepped:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = os.clock()
	for model, item in bobbing do
		if not item.home then
			if not model.PrimaryPart then
				continue
			end
			item.home = model:GetPivot()
			homes[model] = item.home
		end
		if (item.home.Position - eye).Magnitude < NEAR then
			local t = now * item.speed + item.offset
			model:PivotTo(item.home * CFrame.new(0, model:GetAttribute("Hover") and 0.5 + math.sin(t) * 0.35 or math.abs(math.sin(t)) * item.height, 0) * CFrame.Angles(0, math.sin(t * 0.4) * item.turn, 0))
		end
	end
	stepGuardian(math.min(dt, 0.1))
	stepCompanions(math.min(dt, 0.1), eye)
	stepMood(math.min(dt, 0.1), eye)
end)

-- invisible players: gone for others, see-through for yourself
local hiddenLast = {}
RunService:BindToRenderStep("Invisible", Enum.RenderPriority.Last.Value, function()
	for _, other in Players:GetPlayers() do
		local hidden = other:GetAttribute("Invisible") == true
		if (hidden or hiddenLast[other]) and other.Character then
			local amount = hidden and (other == player and 0.6 or 1) or 0
			for _, item in other.Character:GetDescendants() do
				if (item:IsA("BasePart") or item:IsA("Decal")) and not item:FindFirstAncestor("CarriedEgg") then
					item.LocalTransparencyModifier = amount
				end
			end
		end
		hiddenLast[other] = hidden or nil
	end
end)
Players.PlayerRemoving:Connect(function(other)
	hiddenLast[other] = nil
end)

return {}
