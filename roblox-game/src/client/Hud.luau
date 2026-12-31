-- Phone first: the middle of the screen stays empty. Coins and the critter book sit at the
-- top right, short messages at the top, and one power button next to the jump button.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Build = require(ReplicatedStorage.Shared.Build)
local Config = require(ReplicatedStorage.Shared.Config)
local Beasts = require(script.Parent.Beasts)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Hud = {}

local rgb = Color3.fromRGB
local INK, PAPER, YELLOW, GREEN = rgb(38, 42, 66), rgb(255, 252, 244), rgb(255, 208, 70), rgb(92, 200, 105)
local CENTER = Vector2.new(0.5, 0.5)

local function make(class, parent, props)
	local item = Instance.new(class)
	for key, value in props or {} do
		item[key] = value
	end
	item.Parent = parent
	return item
end

local function round(item, radius)
	make("UICorner", item, { CornerRadius = radius or UDim.new(0, 12) })
	return item
end

local function outline(item, color, thickness)
	return make("UIStroke", item, { Color = color or INK, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function text(parent, props)
	local t = make("TextLabel", parent, { BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextColor3 = INK, TextScaled = true })
	for key, value in props do
		t[key] = value
	end
	return t
end

local function pop(item)
	local scale = item:FindFirstChildOfClass("UIScale") or make("UIScale", item)
	scale.Scale = 0.7
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local gui = make("ScreenGui", nil, { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

-- coins and critter book
local top = make("Frame", gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(190, 84), BackgroundTransparency = 1 })
local purse = outline(round(make("Frame", top, { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = PAPER }), UDim.new(1, 0))).Parent
outline(round(make("Frame", purse, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = YELLOW }), UDim.new(1, 0)), rgb(210, 150, 30), 2)
local coinText = text(purse, { Position = UDim2.new(0, 38, 0, 3), Size = UDim2.new(1, -50, 0, 19), TextXAlignment = Enum.TextXAlignment.Left, Text = "0" })
local incomeText = text(purse, { Position = UDim2.new(0, 38, 0, 22), Size = UDim2.new(1, -50, 0, 12), TextXAlignment = Enum.TextXAlignment.Left, Text = "", TextColor3 = rgb(70, 160, 80) })
local bookButton = round(make("TextButton", top, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 46), Size = UDim2.fromOffset(112, 36), BackgroundColor3 = YELLOW, Font = Enum.Font.FredokaOne, TextSize = 19, TextColor3 = INK, Text = "Beasts" }), UDim.new(1, 0))
outline(bookButton)

-- messages
local function banner(y, color)
	local frame = round(make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(0.44, 0, 0, 36), BackgroundColor3 = color, Visible = false }), UDim.new(1, 0))
	make("UISizeConstraint", frame, { MaxSize = Vector2.new(430, 36) })
	outline(frame)
	local label = text(frame, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -28, 1, -10), Text = "" })
	make("UITextSizeConstraint", label, { MaxTextSize = 20 })
	return frame, label
end
local guide, guideText = banner(8, rgb(190, 245, 175))
local toast, toastText = banner(52, PAPER)

local toastId = 0
function Hud.toast(message, sound)
	toastId += 1
	local mine = toastId
	toastText.Text = message
	toast.Visible = true
	pop(toast)
	if sound then
		play(sound)
	end
	task.delay(4, function()
		if toastId == mine then
			toast.Visible = false
		end
	end)
end

function Hud.guide(message)
	if message and guideText.Text ~= message then
		guideText.Text = message
		pop(guide)
	end
	guide.Visible = message ~= nil
end

-- the name of the area you just walked into, large but brief
local zoneTitle = text(gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.new(0.6, 0, 0, 44), TextColor3 = PAPER, Text = "", TextTransparency = 1 })
local zoneNote = text(gui, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.27, 34), Size = UDim2.new(0.6, 0, 0, 20), TextColor3 = rgb(225, 230, 245), Text = "", TextTransparency = 1 })
for _, label in { zoneTitle, zoneNote } do
	label.TextStrokeColor3 = INK
end
local zoneId = 0
function Hud.zone(title, note)
	zoneId += 1
	local mine = zoneId
	zoneTitle.Text, zoneNote.Text = title, note
	local function show(hidden, seconds)
		for _, label in { zoneTitle, zoneNote } do
			TweenService:Create(label, TweenInfo.new(seconds), { TextTransparency = hidden, TextStrokeTransparency = 0.4 + hidden * 0.6 }):Play()
		end
	end
	show(0, 0.4)
	task.delay(2.4, function()
		if zoneId == mine then
			show(1, 0.8)
		end
	end)
end

-- power button with a cooldown that drains
local power = round(make("TextButton", gui, { AnchorPoint = CENTER, Size = UDim2.fromOffset(76, 76), BackgroundColor3 = YELLOW, Text = "", AutoButtonColor = true, ClipsDescendants = true }), UDim.new(1, 0))
local powerRing = outline(power, INK, 4)
local shade = round(make("Frame", power, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0 }), UDim.new(1, 0))
local powerIcon = text(power, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.5, 0.5), Text = "", ZIndex = 2 })
local powerText = text(power, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.fromScale(0.8, 0.2), Text = "", ZIndex = 2 })
Hud.power = power

function Hud.showPower(name, color, activeLeft, activeTotal, coolLeft, coolTotal)
	power.BackgroundColor3 = color
	powerRing.Color = activeLeft > 0 and rgb(255, 255, 255) or INK
	powerIcon.Text = Config.Powers[name].icon
	if activeLeft > 0 then
		powerText.Text = `{math.ceil(activeLeft)}s`
		shade.Size = UDim2.fromScale(1, 1 - activeLeft / activeTotal)
	elseif coolLeft > 0 then
		powerText.Text = `{math.ceil(coolLeft)}s`
		shade.Size = UDim2.fromScale(1, coolLeft / coolTotal)
	else
		powerText.Text = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled and "Q" or name
		shade.Size = UDim2.fromScale(1, 0)
	end
	powerText.TextColor3 = (coolLeft > 0 and activeLeft <= 0) and PAPER or INK
end

-- beast book
local function portrait(parent, name, props)
	local view = make("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = rgb(190, 190, 200), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(0.4, -1, 0.8) })
	for key, value in props do
		view[key] = value
	end
	local rig = Beasts.new(name, 1, view)
	local beast = rig.model
	rig.seed = -os.clock() -- same neutral pose in every card
	Beasts.place(rig, CFrame.new(0, -1.6, 0), true)
	-- every species is a different size, so back off until it fits
	local box, size = beast:GetBoundingBox()
	local middle = box.Position
	local distance = math.max(size.Y, size.X * 0.8, size.Z * 0.6) * 1.75
	view.CurrentCamera = make("Camera", view, { FieldOfView = 35, CFrame = CFrame.lookAt(middle + Vector3.new(0.45, 0.12, -0.9).Unit * distance, middle) })
	return view, beast, rig
end

local book = round(make("Frame", gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.8), BackgroundColor3 = PAPER, Visible = false, Active = true }), UDim.new(0, 18))
make("UISizeConstraint", book, { MaxSize = Vector2.new(640, 420) })
outline(book, INK, 4)
text(book, { Position = UDim2.new(0, 18, 0, 8), Size = UDim2.new(0.6, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Text = "Pick your power" })
local close = round(make("TextButton", book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(40, 34), BackgroundColor3 = rgb(255, 110, 100), Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = PAPER, Text = "X" }))
local offer = round(make("TextButton", book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 6), Size = UDim2.fromOffset(170, 34), BackgroundColor3 = GREEN, Font = Enum.Font.FredokaOne, TextSize = 17, TextColor3 = PAPER, Text = `Cooldown {Config.PassCooldown}s`, Visible = false }))
offer.Activated:Connect(function()
	MarketplaceService:PromptGamePassPurchase(player, Config.CooldownPassId)
end)
local grid = make("ScrollingFrame", book, { Position = UDim2.new(0, 12, 0, 46), Size = UDim2.new(1, -24, 1, -56), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
make("UIGridLayout", grid, { CellSize = UDim2.new(1 / 3, -10, 0, 108), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
make("UIPadding", grid, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })

local cards = {}
local POWER_ORDER = { Speed = 1, Invisible = 2, Climb = 3 }
local function buildCards()
	for name, info in Config.Creatures do
		local tier = Config.Tiers[info.tier]
		local card = round(make("TextButton", grid, { Text = "", BackgroundColor3 = tier.color:Lerp(PAPER, 0.6), LayoutOrder = tier.order * 10 + POWER_ORDER[info.power] }))
		local ring = outline(card, tier.color, 3)
		local view = portrait(card, name, { Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 2) })
		text(card, { Position = UDim2.new(0, 6, 0, 4), Size = UDim2.fromOffset(24, 22), Text = Config.Powers[info.power].icon })
		local title = text(card, { Position = UDim2.new(0, 4, 1, -34), Size = UDim2.new(1, -8, 0, 17), Text = "" })
		local detail = text(card, { Position = UDim2.new(0, 4, 1, -17), Size = UDim2.new(1, -8, 0, 13), Text = "", TextColor3 = rgb(95, 100, 125) })
		cards[name] = { ring = ring, view = view, title = title, detail = detail, tier = tier }
		card.Activated:Connect(function()
			if Hud.onEquip then
				Hud.onEquip(name)
			end
		end)
	end
end

function Hud.update(data, hasPass)
	for name, card in cards do
		local info = Config.Creatures[name]
		local level = data.creatures[name]
		local equipped = data.equipped == name
		card.view.ImageColor3 = level and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		card.view.ImageTransparency = level and 0 or 0.45
		card.title.Text = level and `{name} Lv.{level}` or "???"
		card.detail.Text = equipped and "IN USE" or level and `{info.tier} +{info.income * level}/s` or info.tier
		card.ring.Color = equipped and GREEN or card.tier.color
		card.ring.Thickness = equipped and 5 or 3
	end
	offer.Visible = Config.CooldownPassId > 0 and not hasPass
end

local function toggleBook(open)
	if open and next(cards) == nil then
		buildCards()
		Hud.refresh()
	end
	book.Visible = open
	if open then
		pop(book)
	end
end
bookButton.Activated:Connect(function()
	play("swap")
	toggleBook(not book.Visible)
end)
close.Activated:Connect(function()
	toggleBook(false)
end)

-- hatching reveal
local reveal
function Hud.hatch(name, level, isNew, kind)
	if reveal then
		reveal:Destroy()
	end
	toggleBook(false)
	local info = Config.Creatures[name]
	local tier = Config.Tiers[info.tier]
	local card = round(make("TextButton", gui, { Text = "", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(230, 250), BackgroundColor3 = PAPER }), UDim.new(0, 20))
	reveal = card
	outline(card, tier.color, 6)
	make("UIGradient", card, { Rotation = 90, Color = ColorSequence.new(tier.color:Lerp(PAPER, 0.35), PAPER) })
	pop(card)

	local eggView = make("ViewportFrame", card, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 170), Position = UDim2.fromOffset(0, 8), Ambient = rgb(190, 190, 200), LightDirection = Vector3.new(0.4, -1, 0.8) })
	eggView.CurrentCamera = make("Camera", eggView, { FieldOfView = 35, CFrame = CFrame.lookAt(Vector3.new(0, 1, -9), Vector3.zero) })
	local egg = Build.egg(kind, CFrame.new(), 1, eggView)
	for i = 1, 14 do
		egg:PivotTo(CFrame.Angles(0, 0, math.sin(i * 1.6) * 0.04 * i))
		task.wait(0.06)
	end
	if reveal ~= card then
		return
	end
	eggView:Destroy()
	play("hatch")
	local view, _, rig = portrait(card, name, { Size = UDim2.new(1, 0, 0, 160), Position = UDim2.fromOffset(0, 10) })
	pop(view)
	text(card, { Position = UDim2.new(0, 10, 0, 168), Size = UDim2.new(1, -20, 0, 32), Text = name })
	text(card, { Position = UDim2.new(0, 10, 0, 200), Size = UDim2.new(1, -20, 0, 18), Text = (isNew and "NEW! " or `Level {level}! `) .. info.tier, TextColor3 = tier.color:Lerp(INK, 0.35) })
	text(card, { Position = UDim2.new(0, 10, 0, 221), Size = UDim2.new(1, -20, 0, 17), Text = `{Config.Powers[info.power].icon} {Config.Powers[info.power].text}`, TextColor3 = rgb(95, 100, 125) })
	card.Activated:Connect(function()
		card:Destroy()
	end)
	local started = os.clock()
	while card.Parent and os.clock() - started < 4.5 do
		-- it shows its attack once, then looks around
		local t = os.clock() - started
		rig.attack = t > 0.8 and t < 1.85 and (t - 0.8) / 1.05 or nil
		Beasts.place(rig, CFrame.new(0, -1.6, 0) * CFrame.Angles(0, math.sin(t * 1.3) * 0.6, 0), true)
		task.wait()
	end
	card:Destroy()
end

function Hud.coins(coins, income)
	local amount = tostring(math.floor(coins))
	if coins >= 1e6 then
		amount = string.format("%.2fM", coins / 1e6)
	elseif coins >= 1e4 then
		amount = string.format("%.1fK", coins / 1e3)
	end
	coinText.Text = amount
	incomeText.Text = `+{income}/s`
end

-- keep the power button beside Roblox's own jump button, whatever the screen
local function layout()
	local size = camera.ViewportSize
	if not UserInputService.TouchEnabled then
		power.Position = UDim2.new(0.5, 0, 1, -60)
	elseif math.min(size.X, size.Y) <= 500 then
		power.Position = UDim2.new(1, -144, 1, -56)
	else
		power.Position = UDim2.new(1, -232, 1, -150)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(layout)
layout()
GuiService.AutoSelectGuiEnabled = false

gui.Parent = player:WaitForChild("PlayerGui")
return Hud
