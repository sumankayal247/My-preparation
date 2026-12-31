-- Covers the screen until the map and assets are ready, so nothing pops in.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local gone = false
local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false
local back = Instance.new("CanvasGroup")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.new(1, 1, 1)
back.BorderSizePixel = 0
back.Parent = gui
local COVER = "rbxassetid://121471201643958" -- the same picture as Config.Textures.Cover
local INK, GOLD = Color3.fromRGB(24, 18, 44), Color3.fromRGB(255, 205, 88)
back.BackgroundColor3 = Color3.fromRGB(44, 37, 82)
local picture = Instance.new("ImageLabel")
picture.AnchorPoint = Vector2.new(0.5, 0.5)
picture.Position = UDim2.fromScale(0.5, 0.5)
picture.Size = UDim2.fromScale(1.04, 1.04)
picture.BackgroundTransparency = 1
picture.ScaleType = Enum.ScaleType.Crop
picture.ImageTransparency = 1
picture.Image = COVER
picture.Parent = back
local dim = Instance.new("Frame") -- dark at the bottom, where the words are
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = INK
dim.BorderSizePixel = 0
dim.Parent = back
local fall = Instance.new("UIGradient")
fall.Rotation = 90
fall.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.45, 0.8), NumberSequenceKeypoint.new(1, 0.05) })
fall.Parent = dim
task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { picture })
	TweenService:Create(picture, TweenInfo.new(0.5), { ImageTransparency = 0 }):Play()
	TweenService:Create(picture, TweenInfo.new(14, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.16, 1.16) }):Play()
end)

local function text(content, y, height, font, color, thickness)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.fromScale(0.86, height)
	t.BackgroundTransparency = 1
	t.Font = font
	t.TextColor3 = color
	t.TextScaled = true
	t.Text = content
	t.Parent = back
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Color = INK
	stroke.Parent = t
	return t
end
local name = text("CRITTER CLASH", 0.68, 0.17, Enum.Font.LuckiestGuy, Color3.new(1, 1, 1), 5)
local metal = Instance.new("UIGradient")
metal.Rotation = 90
metal.Color = ColorSequence.new(Color3.fromRGB(255, 244, 170), Color3.fromRGB(255, 150, 40))
metal.Parent = name
local TIPS = { "Red circle under you? Dodge!", "Rarer beasts look fiercer and hit harder.", "Night pays 50% more, if you dare.", "The Guardian can't follow you into town.", "Duel your friends in the ring in town.", "An Epic or better always comes in the end. Keep hatching!" }
local tip = text(TIPS[math.random(#TIPS)], 0.8, 0.05, Enum.Font.FredokaOne, Color3.fromRGB(255, 250, 238), 2)

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.9)
track.Size = UDim2.new(0.46, 0, 0, 18)
track.BackgroundColor3 = INK
track.Parent = back
local rim = Instance.new("UIStroke")
rim.Thickness = 3
rim.Color = GOLD
rim.Parent = track
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0.05, 1)
fill.BackgroundColor3 = GOLD
fill.Parent = track
local glow = Instance.new("UIGradient")
glow.Rotation = 90
glow.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 90))
glow.Parent = fill
for _, bar in { track, fill } do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = bar
end
task.spawn(function()
	while not gone do
		task.wait(3.5)
		tip.Text = TIPS[math.random(#TIPS)]
	end
end)
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local function progress(amount)
	TweenService:Create(fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(amount, 1) }):Play()
end

local started = os.clock()
if not game:IsLoaded() then
	game.Loaded:Wait()
end
progress(0.4)
workspace:WaitForChild("Island", 15)
progress(0.6)
-- never hold the player hostage to a slow download
local finished = false
task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { game:GetService("SoundService"), workspace:FindFirstChild("Island") })
	finished = true
end)
while not (finished and player:GetAttribute("Ready")) and os.clock() - started < 15 do
	task.wait(0.1)
end
progress(1)
task.wait(0.4)
local fade = TweenService:Create(back, TweenInfo.new(0.5), { GroupTransparency = 1 })
fade:Play()
fade.Completed:Wait()
gone = true
gui:Destroy()
