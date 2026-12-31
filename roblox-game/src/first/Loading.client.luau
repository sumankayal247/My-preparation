-- Covers the screen until the map and assets are ready, so nothing pops in.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ResetOnSpawn = false
local back = Instance.new("CanvasGroup")
back.Size = UDim2.fromScale(1, 1)
back.BackgroundColor3 = Color3.new(1, 1, 1)
back.BorderSizePixel = 0
back.Parent = gui
local gradient = Instance.new("UIGradient")
gradient.Rotation = 90
gradient.Color = ColorSequence.new(Color3.fromRGB(90, 190, 255), Color3.fromRGB(120, 205, 110))
gradient.Parent = back

local function text(content, y, height)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.fromScale(0.8, height)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Text = content
	t.Parent = back
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(40, 60, 90)
	stroke.Parent = t
end
text("CRITTER CLASH", 0.4, 0.16)
text("Grab eggs. Outrun the Guardian. Build your home.", 0.54, 0.05)

local track = Instance.new("Frame")
track.AnchorPoint = Vector2.new(0.5, 0.5)
track.Position = UDim2.fromScale(0.5, 0.68)
track.Size = UDim2.new(0.4, 0, 0, 14)
track.BackgroundColor3 = Color3.fromRGB(40, 60, 90)
track.Parent = back
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0.05, 1)
fill.BackgroundColor3 = Color3.fromRGB(255, 215, 80)
fill.Parent = track
for _, bar in { track, fill } do
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = bar
end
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
gui:Destroy()
