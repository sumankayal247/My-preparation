local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local Config = require(ReplicatedStorage.Shared.Config)
local player = Players.LocalPlayer
local UsePower = ReplicatedStorage:WaitForChild("UsePower")
local Equip = ReplicatedStorage:WaitForChild("Equip")
local State = ReplicatedStorage:WaitForChild("State")
local Notice = ReplicatedStorage:WaitForChild("Notice")

local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent or gui
	return item
end

local style = { BackgroundColor3 = Color3.fromRGB(30, 30, 40), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextScaled = true }
local function box(class, position, size, parent)
	local props = table.clone(style)
	props.Position, props.Size, props.AnchorPoint = position, size, Vector2.new(0.5, 0.5)
	local item = make(class, props, parent)
	make("UICorner", {}, item)
	return item
end

-- phones: text stays thin at the top; two buttons sit beside the jump button
local function banner(y, height)
	local item = box("TextLabel", UDim2.fromScale(0.5, y), UDim2.new(0.6, 0, 0, height))
	item.BackgroundTransparency = 0.25
	make("UISizeConstraint", { MaxSize = Vector2.new(440, height) }, item)
	make("UITextSizeConstraint", { MaxTextSize = 20 }, item)
	return item
end

local coins = box("TextLabel", UDim2.new(1, -70, 0, 24), UDim2.fromOffset(120, 30))
local message = banner(0.2, 30)
message.Visible = false
local power = box("TextButton", UDim2.new(1, -150, 1, -60), UDim2.fromOffset(72, 72))
power:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local swap = box("TextButton", UDim2.new(1, -70, 1, -150), UDim2.fromOffset(80, 34))
swap.Visible = false

-- tutorial for new players: instruction plus an arrow trail to the target
local guide = banner(0.11, 40)
guide.BackgroundColor3 = Color3.fromRGB(40, 110, 60)
guide.Visible = false

local marker = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one }, workspace)
local from = make("Attachment", {}, marker)
local to = make("Attachment", {}, marker)
local beam = make("Beam", { Attachment0 = from, Attachment1 = to, Width0 = 1.5, Width1 = 0.2, FaceCamera = true, Color = ColorSequence.new(Color3.fromRGB(80, 255, 120)), Enabled = false }, marker)

local TEXT = {
	"Step 1 of 3: follow the green line and grab an egg",
	"Step 2 of 3: carry it to your plot. Avoid other players!",
	"Step 3 of 3: tap the round power button (or press Q)",
}
local tutorialStep

local function showTutorial(step)
	if step == tutorialStep then
		return
	end
	local finished = tutorialStep == 3 and step == 4
	tutorialStep = step
	guide.Visible = TEXT[step] ~= nil or finished
	guide.Text = TEXT[step] or "Done! Rarer eggs are farther out. The red Guardian chases you."
	if finished then
		task.delay(8, function()
			guide.Visible = false
		end)
	end
end

local function target()
	if tutorialStep == 1 then
		local egg = workspace:FindFirstChild("MeadowEgg")
		return egg and egg.Position
	elseif tutorialStep == 2 then
		local plot = workspace:FindFirstChild(`Plot{player:GetAttribute("Plot")}`)
		return plot and plot.Position
	end
	return nil
end

local SoundService = game:GetService("SoundService")
local sounds = {}
for name, id in Config.Sounds do
	local sound = make("Sound", { Volume = 0.6 }, SoundService)
	if id > 0 then
		sound.SoundId = `rbxassetid://{id}`
	else
		sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		sound.PlaybackSpeed = ({ grab = 1.2, hatch = 1.6, power = 0.9, stolen = 0.6, caught = 0.4, swap = 2 })[name]
	end
	sounds[name] = sound
end

local data
local activeName, activeUntil, readyAt = nil, 0, 0

State.OnClientEvent:Connect(function(newData, used)
	data = newData
	coins.Text = `Coins: {math.floor(data.coins)}`
	showTutorial(data.step)
	if used and used.name then
		sounds.power:Play()
		activeName = used.name
		activeUntil = os.clock() + used.duration
		readyAt = os.clock() + used.total
	end
	swap.Visible = next(data.creatures, next(data.creatures)) ~= nil -- only with 2+ creatures
	swap.Text = `⇄ {data.equipped}`
	power.BackgroundColor3 = Config.Creatures[data.equipped].color
end)

swap.Activated:Connect(function()
	sounds.swap:Play()
	local owned = {}
	for name in data.creatures do
		table.insert(owned, name)
	end
	table.sort(owned)
	Equip:FireServer(owned[table.find(owned, data.equipped) % #owned + 1])
end)

local shown = 0
Notice.OnClientEvent:Connect(function(text, sound)
	if sound then
		sounds[sound]:Play()
	end
	shown += 1
	local mine = shown
	message.Text, message.Visible = text, true
	task.delay(4, function()
		if shown == mine then
			message.Visible = false
		end
	end)
end)

local function use()
	UsePower:FireServer()
end
power.Activated:Connect(use)
ContextActionService:BindAction("UsePower", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		use()
	end
end, false, Enum.KeyCode.Q, Enum.KeyCode.ButtonX)

RunService.Heartbeat:Connect(function()
	if not data then
		return
	end
	local goal = target()
	local body = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	beam.Enabled = goal ~= nil and body ~= nil
	if beam.Enabled then
		from.WorldPosition = body.Position - Vector3.new(0, 2, 0)
		to.WorldPosition = goal
	end
	local now = os.clock()
	if now < activeUntil then
		power.Text = `{math.ceil(activeUntil - now)}s\nON`
	elseif now < readyAt then
		power.Text = `{math.ceil(readyAt - now)}s\nwait`
	else
		power.Text = Config.Creatures[data.equipped].power
	end

	-- wall climb: push upward while walking into a wall
	if activeName == "Climb" and now < activeUntil then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.MoveDirection.Magnitude > 0 then
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { character }
			params.FilterType = Enum.RaycastFilterType.Exclude
			if workspace:Raycast(root.Position, root.CFrame.LookVector * 3, params) then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X, Config.ClimbSpeed, v.Z)
			end
		end
	end
end)
