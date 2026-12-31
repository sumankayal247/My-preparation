-- Phone first: the middle of the screen stays empty. Coins and the critter book sit at the
-- top right, short messages at the top, and one power button next to the jump button.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Build = require(ReplicatedStorage.Shared.Build)
local Combat = require(ReplicatedStorage.Shared.Combat)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Zones = require(ReplicatedStorage.Shared.Zones)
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
local bookButton = round(make("TextButton", top, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 46), Size = UDim2.fromOffset(92, 36), BackgroundColor3 = YELLOW, Font = Enum.Font.FredokaOne, TextSize = 19, TextColor3 = INK, Text = "Beasts" }), UDim.new(1, 0))
outline(bookButton)
local heroButton = round(make("TextButton", top, { Position = UDim2.new(0, 0, 0, 46), Size = UDim2.fromOffset(92, 36), BackgroundColor3 = rgb(150, 215, 255), Font = Enum.Font.FredokaOne, TextSize = 19, TextColor3 = INK, Text = "Hero", Visible = false }), UDim.new(1, 0))
outline(heroButton)
local heroDot = text(round(make("Frame", heroButton, { AnchorPoint = CENTER, Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = rgb(255, 80, 70), Visible = false }), UDim.new(1, 0)), { Size = UDim2.fromScale(1, 1), TextColor3 = PAPER, Text = "" })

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
	task.delay(5.5, function()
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
local zoneTitle = text(gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0.6, 0, 0, 40), TextColor3 = PAPER, Text = "", TextTransparency = 1 })
local zoneNote = text(gui, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.3, 30), Size = UDim2.new(0.6, 0, 0, 20), TextColor3 = rgb(225, 230, 245), Text = "", TextTransparency = 1 })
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

-- fighting buttons: only there while something is near to fight
local function fightButton(size, color, icon)
	local b = round(make("TextButton", gui, { AnchorPoint = CENTER, Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, Text = "", ClipsDescendants = true, Visible = false }), UDim.new(1, 0))
	outline(b, INK, 4)
	local cover = round(make("Frame", b, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0 }), UDim.new(1, 0))
	local face = text(b, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.5, 0.5), Text = icon, ZIndex = 2 })
	local note = text(b, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.79), Size = UDim2.fromScale(0.8, 0.2), Text = "", ZIndex = 2 })
	return b, cover, face, note
end
local special, specialShade, _, specialNote = fightButton(76, rgb(255, 120, 60), "💥")
local dodge, dodgeShade, _, dodgeNote = fightButton(62, rgb(150, 225, 255), "💨")
Hud.special, Hud.dodge = special, dodge
local coolEnds, coolFull, dodgeEnds, wasReady = 0, 1, 0, true
function Hud.cooldown(left, whole)
	coolEnds = os.clock() + left
	if whole then
		coolFull = math.max(left, 0.1)
	end
	wasReady = false
end
function Hud.canSpecial()
	return os.clock() >= coolEnds
end
function Hud.dodged()
	dodgeEnds = os.clock() + Combat.DODGE_COOLDOWN
end
function Hud.canDodge()
	return os.clock() >= dodgeEnds
end
function Hud.fighting(on, beast)
	special.Visible, dodge.Visible = on, on
	if not on then
		return
	end
	local keys = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local info = Combat.Elements[Combat.Moves[beast].element]
	local left, rest = coolEnds - os.clock(), dodgeEnds - os.clock()
	special.BackgroundColor3 = info.color
	specialShade.Size = UDim2.fromScale(1, math.clamp(left / coolFull, 0, 1))
	specialNote.Text = left > 0 and `{math.ceil(left)}s` or keys and "R" or "SPECIAL"
	specialNote.TextColor3 = left > 0 and PAPER or INK
	dodgeShade.Size = UDim2.fromScale(1, math.clamp(rest / Combat.DODGE_COOLDOWN, 0, 1))
	dodgeNote.Text = keys and "F" or "DODGE"
	if left <= 0 and not wasReady then
		wasReady = true
		pop(special)
		play("ready")
	end
end

-- combo at the right, big words in the middle, red edges when hurt
local comboText = text(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.36, 0), Size = UDim2.fromOffset(120, 40), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = YELLOW, Text = "" })
local comboNote = text(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.36, 28), Size = UDim2.fromOffset(120, 16), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = PAPER, Text = "" })
local callout = text(gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(0.6, 0, 0, 34), Text = "", TextTransparency = 1 })
for _, label in { comboText, comboNote, callout } do
	label.TextStrokeColor3 = INK
	label.TextStrokeTransparency = 0.3
end
local comboId = 0
function Hud.combo(count)
	comboId += 1
	local mine = comboId
	comboText.Text = count >= 3 and `x{count}` or ""
	comboNote.Text = count >= 3 and `COMBO +{math.min(count, 30)}%` or ""
	if count >= 3 then
		pop(comboText)
	end
	task.delay(Combat.COMBO_TIME, function()
		if comboId == mine then
			comboText.Text, comboNote.Text = "", ""
		end
	end)
end
local calloutId = 0
function Hud.callout(message, color)
	calloutId += 1
	local mine = calloutId
	callout.Text, callout.TextColor3 = message, color
	callout.TextTransparency, callout.TextStrokeTransparency = 0, 0.2
	pop(callout)
	task.delay(1.1, function()
		if calloutId == mine then
			TweenService:Create(callout, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end
function Hud.move(move, color)
	Hud.callout(`{move.name}!`, color:Lerp(PAPER, 0.25))
end
local edges = {}
for i, side in { { UDim2.fromScale(0, 0), UDim2.fromScale(0.12, 1), 0 }, { UDim2.fromScale(0.88, 0), UDim2.fromScale(0.12, 1), 180 }, { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.14), 90 }, { UDim2.fromScale(0, 0.86), UDim2.fromScale(1, 0.14), 270 } } do
	edges[i] = make("Frame", gui, { Position = side[1], Size = side[2], BackgroundColor3 = rgb(230, 30, 30), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 })
	make("UIGradient", edges[i], { Rotation = side[3], Transparency = NumberSequence.new(0, 1) })
end
function Hud.hurt()
	for _, edge in edges do
		edge.BackgroundTransparency = 0.35
		TweenService:Create(edge, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	end
end

-- beast book
local function portrait(parent, name, props, form)
	local view = make("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = rgb(190, 190, 200), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(0.4, -1, 0.8) })
	for key, value in props do
		view[key] = value
	end
	local rig = Beasts.new(name, 1, view, form)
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
local bookTitle = text(book, { Position = UDim2.new(0, 18, 0, 8), Size = UDim2.new(0.4, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Text = "Your beasts" })
local close = round(make("TextButton", book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(40, 34), BackgroundColor3 = rgb(255, 110, 100), Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = PAPER, Text = "X" }))
local offer = round(make("TextButton", book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -164, 0, 6), Size = UDim2.fromOffset(140, 34), BackgroundColor3 = GREEN, Font = Enum.Font.FredokaOne, TextSize = 17, TextColor3 = PAPER, Text = `Cooldown {Config.PassCooldown}s`, Visible = false }))
offer.Activated:Connect(function()
	MarketplaceService:PromptGamePassPurchase(player, Config.Passes.Quick)
end)
local styleButton = round(make("TextButton", book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 6), Size = UDim2.fromOffset(100, 34), BackgroundColor3 = rgb(225, 170, 255), Font = Enum.Font.FredokaOne, TextSize = 18, TextColor3 = INK, Text = "👑 Style" }))
local Wardrobe = require(script.Parent.Wardrobe)(gui, { make = make, round = round, outline = outline, text = text, pop = pop }, function(id)
	Hud.onSkill("wear", id)
end)
Hud.style = Wardrobe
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
		cards[name] = { card = card, form = 1, ring = ring, view = view, title = title, detail = detail, tier = tier }
		card.Activated:Connect(function()
			if Hud.onEquip then
				Hud.onEquip(name)
			end
		end)
	end
end

function Hud.update(data, packs)
	Wardrobe.update(data, packs)
	for name, card in cards do
		local info = Config.Creatures[name]
		local level = data.creatures[name]
		local equipped = data.equipped == name
		local form = data.forms[name] or 1
		if form ~= card.form then
			card.form = form
			card.view:Destroy()
			card.view = portrait(card.card, name, { Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 2) }, form)
		end
		card.view.ImageColor3 = level and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		card.view.ImageTransparency = level and 0 or 0.45
		card.title.Text = level and `{Config.Forms[form].name} {name} Lv.{level}` or "???"
		card.detail.Text = level and `{Combat.Elements[Combat.Moves[name].element].icon} {equipped and "IN USE" or info.tier}  ⚔{Journey.short(Journey.beastPower(data, name, Config))}` or info.tier
		card.ring.Color = equipped and GREEN or card.tier.color
		card.ring.Thickness = equipped and 5 or 3
	end
	local found = 0
	for name in data.creatures do
		found += data.forms[name] or 1
	end
	local total = 0
	for _ in Config.Creatures do
		total += #Config.Forms
	end
	bookTitle.Text = `Your beasts  {found}/{total}`
	Hud.showJourney(data)
	offer.Visible = Config.Passes.Quick > 0 and not (packs and packs.Quick)
end

local function toggleBook(open)
	if open and next(cards) == nil then
		buildCards()
		Hud.refresh()
	end
	book.Visible = open
	if open then
		Wardrobe.open(false)
		pop(book)
	end
end
bookButton.Activated:Connect(function()
	play("swap")
	Hud.open(nil)
	toggleBook(not book.Visible)
end)
close.Activated:Connect(function()
	toggleBook(false)
end)
styleButton.Activated:Connect(function()
	play("swap")
	Hud.open(nil)
	toggleBook(false)
	Wardrobe.open(true)
end)

-- hatching reveal
local reveal
function Hud.hatch(name, level, isNew, kind, form)
	form = form or 1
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
	local view, _, rig = portrait(card, name, { Size = UDim2.new(1, 0, 0, 160), Position = UDim2.fromOffset(0, 10) }, form)
	pop(view)
	text(card, { Position = UDim2.new(0, 10, 0, 168), Size = UDim2.new(1, -20, 0, 32), Text = `{Config.Forms[form].name} {name}` })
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
	coinText.Text = Journey.short(coins)
	incomeText.Text = `+{Journey.short(income)}/s`
end

-- the journey: one small card says what to do next; tapping it opens the full journal --------

local goal = round(make("TextButton", gui, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(204, 54), BackgroundColor3 = PAPER, Text = "", AutoButtonColor = true, Visible = false }))
outline(goal)
local goalTitle = text(goal, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 16), TextXAlignment = Enum.TextXAlignment.Left })
local goalText = text(goal, { Position = UDim2.fromOffset(10, 20), Size = UDim2.new(1, -20, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rgb(200, 70, 60) })
local function bar(parent, position, size, color)
	local back = round(make("Frame", parent, { Position = position, Size = size, BackgroundColor3 = rgb(222, 216, 206), BorderSizePixel = 0 }), UDim.new(1, 0))
	return round(make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BorderSizePixel = 0 }), UDim.new(1, 0))
end
local xpBar = bar(goal, UDim2.new(0, 48, 1, -14), UDim2.new(1, -58, 0, 8), rgb(90, 175, 255))
local levelText = text(goal, { Position = UDim2.new(0, 10, 1, -17), Size = UDim2.fromOffset(34, 14), TextXAlignment = Enum.TextXAlignment.Left })

-- running boosts and the current event, in one quiet line below
local status = text(gui, { Position = UDim2.fromOffset(12, 66), Size = UDim2.new(0.27, -16, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = PAPER, Text = "" })
status.TextStrokeTransparency = 0.3
status.TextStrokeColor3 = INK

local bossFrame = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.44, 0, 0, 34), BackgroundTransparency = 1, Visible = false })
make("UISizeConstraint", bossFrame, { MaxSize = Vector2.new(430, 34) })
local bossName = text(bossFrame, { Size = UDim2.new(1, 0, 0, 18), TextColor3 = rgb(255, 215, 205), TextStrokeTransparency = 0.2, TextStrokeColor3 = INK })
local bossBar = bar(bossFrame, UDim2.fromOffset(0, 20), UDim2.new(1, 0, 0, 12), rgb(240, 60, 60))
local guardBar = bar(bossFrame, UDim2.fromOffset(0, 35), UDim2.new(1, 0, 0, 6), rgb(255, 215, 80))
function Hud.boss(title, health, guard, broken)
	bossFrame.Visible = title ~= nil and not guide.Visible
	if title then
		bossName.Text = broken and "BROKEN! HIT IT NOW!" or title
		bossName.TextColor3 = broken and YELLOW or rgb(255, 215, 205)
		guardBar.Size = UDim2.fromScale(math.max(guard or 1, 0.01), 1)
		bossBar.Size = UDim2.fromScale(math.max(health, 0.02), 1)
	end
end

-- panels share one frame: journal, shop, training and the daily gift
local panel = round(make("Frame", gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.82), BackgroundColor3 = PAPER, Visible = false, Active = true, ZIndex = 3 }), UDim.new(0, 18))
make("UISizeConstraint", panel, { MaxSize = Vector2.new(560, 400) })
outline(panel, INK, 4)
local panelTitle = text(panel, { Position = UDim2.fromOffset(18, 8), Size = UDim2.new(1, -80, 0, 28), TextXAlignment = Enum.TextXAlignment.Left })
local panelClose = round(make("TextButton", panel, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(40, 34), BackgroundColor3 = rgb(255, 110, 100), Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = PAPER, Text = "X" }))
local list = make("ScrollingFrame", panel, { Position = UDim2.fromOffset(12, 46), Size = UDim2.new(1, -24, 1, -56), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

local shown, latest, stamp -- which panel is open, the last data, and when it came
local rows = 0
-- sure: the button asks once more before it acts
local function row(title, note, share, button, color, onPress, sure)
	rows += 1
	local item = round(make("Frame", list, { Size = UDim2.new(1, -8, 0, 46), BackgroundColor3 = color or rgb(240, 234, 222), LayoutOrder = rows, BorderSizePixel = 0 }))
	local width = button and -150 or -24
	text(item, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, width, 0, 19), TextXAlignment = Enum.TextXAlignment.Left, Text = title })
	if note then
		text(item, { Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, width, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Text = note, TextColor3 = rgb(95, 100, 125) })
	end
	if share then
		bar(item, UDim2.new(0, 12, 1, -6), UDim2.new(1, -24, 0, 4), GREEN).Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	end
	if button then
		local b = round(make("TextButton", item, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(122, 34), BackgroundColor3 = onPress and GREEN or rgb(200, 196, 190), Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = PAPER, Text = button, AutoButtonColor = onPress ~= nil }))
		if onPress then
			local asked = 0
			b.Activated:Connect(function()
				if not sure or os.clock() - asked < 3 then
					onPress()
					return
				end
				asked = os.clock()
				b.Text, b.BackgroundColor3 = "Sure?", rgb(255, 140, 60)
				task.delay(3, function()
					if b.Parent then
						b.Text, b.BackgroundColor3 = button, GREEN
					end
				end)
			end)
		end
	end
end

-- longer reading in full-size letters, over as many lines as it needs
local function reading(title, body)
	rows += 1
	local lines = math.ceil(#body / 52)
	local item = round(make("Frame", list, { Size = UDim2.new(1, -8, 0, 32 + lines * 18), BackgroundColor3 = rgb(240, 234, 222), LayoutOrder = rows, BorderSizePixel = 0 }))
	text(item, { Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -24, 0, 19), TextXAlignment = Enum.TextXAlignment.Left, Text = title })
	text(item, { Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, lines * 18), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextScaled = false, TextSize = 15, Text = body, TextColor3 = rgb(95, 100, 125) })
end

local function clock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function today()
	return workspace:GetServerTimeNow() // 86400
end

local function trainRow(data)
	local cost = Journey.trainCost(data.train)
	row(`Training {data.train}`, "+10% power for every beast, forever", nil, `💰 {Journey.short(cost)}`, nil, data.coins >= cost and function()
		play("power")
		Hud.onTrain()
	end or nil)
end

local function comebackRow(data)
	if data.comeback then
		return
	end
	local ready = Journey.comebackReady(data)
	row("🎁 Comeback gift for everyone", Journey.Comeback.text, nil, ready and "Claim!" or "Next visit", rgb(255, 238, 180), ready and function()
		play("hatch")
		Hud.open(nil)
		Hud.onShop("comeback")
		task.delay(6, function() -- today's gift comes after it
			if not shown and Hud.dailyReady() then
				Hud.open("daily")
			end
		end)
	end or nil)
end

local PANELS = {
	thanks = function(data)
		panelTitle.Text = "Having fun?"
		reading("👍 Like Critter Clash", "A like on the game's page helps new players find us. Thank you!")
		comebackRow(data)
		row("Your progress is saved", "See you next time, or keep playing!", nil, "Play on", nil, function()
			Hud.open(nil)
		end)
	end,
	quests = function(data)
		local realm, zone = Journey.place(data.stage)
		local info = Journey.Zones[zone]
		local need = Journey.hunts(data.stage)
		panelTitle.Text = `{(Journey.realm(realm))} · Stage {data.stage}`
		local power, advised = Journey.power(data, Config), Journey.advised(data.stage)
		row(`Power {Journey.short(power)}  ·  Level {data.level}`, `This stage needs {Journey.short(advised)} power` .. (power < advised and ". Train or hunt more!" or ". You're ready!"), power / advised, nil, power < advised and rgb(255, 226, 214) or rgb(218, 244, 212))
		row(data.hunts < need and `Hunt in {Zones.List[zone].title}` or `Defeat {info.boss}`, data.hunts < need and `{data.hunts} of {need} wild beasts, then {info.boss}` or "It waits in the burning circle", data.hunts / need, "Show me", nil, function()
			Hud.open(nil)
			Hud.onGuide()
		end)
		trainRow(data)
		for _, quest in data.quests do
			local coins, xp = Journey.questReward(data.stage, quest.kind)
			row(Journey.questText(quest), `{quest.have}/{quest.need}   reward 💰{Journey.short(coins)}  ⭐{Journey.short(xp)}`, quest.have / quest.need)
		end
		local have = data.bountyDay == today() and data.bounty or 0
		row(`Rook's daily bounty: defeat {Journey.BOUNTY}`, have >= Journey.BOUNTY and "Done! A new one tomorrow" or `{have}/{Journey.BOUNTY}   reward a boss egg`, have / Journey.BOUNTY, nil, rgb(226, 232, 250))
		local luck = math.min(1 + 0.25 * (realm - 1), 5)
		row(`Luck x{luck} for Legendary and up`, `An Epic or better is certain within {math.max(Journey.PITY - data.dry, 0) + 1} eggs`)
		reading("Special forms", "Golden 1 in 100 (x2) · Void 1 in 1,000 (x4) · Prismatic 1 in 10,000 (x10)")
		row("Daily gifts", Hud.dailyReady() and "Today's gift is waiting" or "Come back tomorrow for the next", nil, "Open", nil, function()
			Hud.open("daily")
		end)
	end,
	train = function(data)
		panelTitle.Text = "Fen, the Trainer"
		row(`Power {Journey.short(Journey.power(data, Config))}`, `Your stage needs {Journey.short(Journey.advised(data.stage))}`)
		trainRow(data)
	end,
	hero = function(data)
		local points = Combat.points(data)
		panelTitle.Text = `Level {data.level} hero`
		row(`❤ {Combat.health(data)}   ⚔ {Journey.short(Journey.power(data, Config))}`, points > 0 and `{points} free upgrades to pick` or "Every level gives one free upgrade", nil, next(data.talents) and "Reset" or nil, points > 0 and rgb(255, 238, 180) or rgb(218, 244, 212), next(data.talents) and function()
			Hud.onSkill("forget")
		end or nil, true)
		local move = Combat.Moves[data.equipped]
		local element = Combat.Elements[move.element]
		local index = table.find(Combat.Ring, move.element)
		local beats, loses = Combat.Ring[index % 5 + 1], Combat.Ring[(index - 2) % 5 + 1]
		row(`{element.icon} {move.name}  rank {Combat.rank(data.level)}`, `{move.text}. Strong against {Combat.Elements[beats].icon}, weak against {Combat.Elements[loses].icon}`, nil, nil, element.color:Lerp(PAPER, 0.65))
		for _, id in Combat.TalentOrder do
			local info, have = Combat.Talents[id], data.talents[id] or 0
			row(`{info.icon} {info.title} {have}`, info.text .. " each", nil, have >= info.most and "Full" or points >= 5 and "+5" or "+1", nil, points > 0 and have < info.most and function()
				play("ready")
				Hud.onSkill("learn", points >= 5 and id .. "5" or id)
			end or nil)
		end
		for _, id in Combat.GearOrder do
			local info, item = Combat.Gear[id], data.gear[id]
			if item then
				local tier = Combat.Tiers[item.tier]
				local full = item.plus >= Combat.plusMost(item.tier)
				local cost = Combat.forgeCost(item.plus)
				row(`{info.icon} {tier} {info.title} +{item.plus}`, `+{math.round((Combat.gearBonus(data, id) - 1) * 100)}% {info.text}`, nil, full and "Full" or `💰 {Journey.short(cost)}`, Config.Tiers[tier].color:Lerp(PAPER, 0.6), not full and data.coins >= cost and function()
					play("forge")
					Hud.onSkill("forge", id)
				end or nil)
			else
				row(`{info.icon} No {info.title} yet`, `Foes drop it: more {info.text}`)
			end
		end
		local odds = {}
		for tier, percent in Combat.GearOdds.boss do
			if percent > 0 then
				table.insert(odds, `{Combat.Tiers[tier]} {percent}%`)
			end
		end
		reading("Boss gear odds", table.concat(odds, " · "))
	end,
	shop = function(data)
		panelTitle.Text = "Mira, the Trader"
		row("👑 Hats, trails and home themes", "Dress up your beast and your home", nil, "Try on", rgb(244, 226, 255), function()
			play("swap")
			Hud.open(nil)
			Wardrobe.open(true)
		end)
		local base = Rules.base(data, Config)
		local eggs = {}
		for _, item in Journey.Shop do
			local price = Journey.price(data.stage, item, base)
			local boost = item.kind and Journey.Boosts[item.kind]
			local left = item.kind and data.boosts[item.kind]
			local odds, weights, sum = {}, item.egg and Journey.odds(data, item.egg, Config) or {}, 0
			for _, weight in weights do
				sum += weight
			end
			for name, weight in weights do -- this player's real chances, luck included
				table.insert(odds, { weight, string.format("%s %.3g%%", name, weight / sum * 100) })
			end
			table.sort(odds, function(a, b)
				return a[1] > b[1] or (a[1] == b[1] and a[2] < b[2])
			end)
			for i, entry in odds do
				odds[i] = entry[2]
			end
			if item.egg then
				table.insert(eggs, { `{item.title}: your chances`, table.concat(odds, " · ") })
			end
			row(boost and `{boost.icon} {boost.title}` or `🥚 {item.title}`, boost and `{item.minutes} minutes` .. (left and `, {left // 60 + 1} left now` or "") or `{item.note}. Chances are listed below`, nil, `💰 {Journey.short(price)}`, nil, data.coins >= price and function()
				Hud.onShop(item.id)
			end or nil, true)
		end
		for _, egg in eggs do
			reading(egg[1], egg[2])
		end
	end,
	daily = function(data)
		panelTitle.Text = "Daily gifts"
		local away = player:GetAttribute("AwayCoins")
		if away then
			panelTitle.Text = "Welcome back!"
			local gone = math.min(player:GetAttribute("AwayTime"), Journey.AWAY_MOST) // 60
			row(`Your beasts earned 💰{Journey.short(away)}`, `while you were away ({gone >= 60 and `{gone // 60} h {gone % 60} min` or `{gone} min`}, up to 4 h)`, nil, nil, rgb(218, 244, 212))
		end
		comebackRow(data)
		local taken = data.dailyDay >= today()
		local nextGift = data.gifts % 7 + 1
		for day, gift in Journey.Daily do
			local mine = day == nextGift
			local past = day < nextGift
			row(`Day {day}`, (gift.text:gsub("\n", " ")), nil, past and "Taken" or mine and (taken and "Tomorrow" or "Claim!") or nil, mine and rgb(255, 238, 180) or nil, mine and not taken and function()
				play("hatch")
				Hud.open(nil)
				Hud.onShop("daily")
			end or nil)
		end
	end,
}

local function fill()
	for _, item in list:GetChildren() do
		if item:IsA("Frame") then
			item:Destroy()
		end
	end
	rows = 0
	if shown and latest then
		PANELS[shown](latest)
	end
end

function Hud.open(name)
	if shown == "daily" and name ~= "daily" then
		player:SetAttribute("AwayCoins", nil) -- seen once is enough
	end
	shown = name
	panel.Visible = name ~= nil
	if name then
		toggleBook(false)
		Wardrobe.open(false)
		fill()
		list.CanvasPosition = Vector2.zero
		pop(panel)
	end
end
heroButton.Activated:Connect(function()
	play("swap")
	Hud.open(shown ~= "hero" and "hero" or nil)
end)
panelClose.Activated:Connect(function()
	Hud.open(nil)
end)
goal.Activated:Connect(function()
	play("swap")
	Hud.open(shown ~= "quests" and "quests" or nil)
end)

function Hud.isOpen()
	return shown ~= nil or book.Visible or Wardrobe.isOpen() or reveal ~= nil and reveal.Parent ~= nil
end

function Hud.dailyReady()
	return latest ~= nil and latest.dailyDay < today()
end

function Hud.showJourney(data)
	latest, stamp = data, os.clock()
	goal.Visible = data.step >= 4
	heroButton.Visible = data.step >= 4
	local points = Combat.points(data)
	heroDot.Parent.Visible = points > 0
	heroDot.Text = points > 9 and "9+" or tostring(points)
	local _, zone = Journey.place(data.stage)
	local need = Journey.hunts(data.stage)
	goalTitle.Text = `Stage {data.stage} · {Zones.List[zone].title}`
	goalText.Text = data.hunts < need and `Hunt wild beasts {data.hunts}/{need}` or `Defeat {Journey.Zones[zone].boss}!`
	levelText.Text = `Lv {data.level}`
	xpBar.Size = UDim2.fromScale(math.clamp(data.xp / Journey.xpNeed(data.level), 0, 1), 1)
	if shown then
		fill()
	end
end

-- once a second: boosts tick down, the event counts down
task.spawn(function()
	while true do
		task.wait(1)
		if latest then
			local line = { Journey.isNight(workspace:GetServerTimeNow()) and "🌙" or "☀" }
			local passed = os.clock() - stamp
			for kind, info in Journey.Boosts do
				local left = (latest.boosts[kind] or 0) - passed
				if left > 0 then
					table.insert(line, `{info.icon}x2 {clock(left)}`)
				end
			end
			local ends = ReplicatedStorage:GetAttribute("EventEnds")
			if ReplicatedStorage:GetAttribute("Event") and ends and latest.stage >= 2 then
				table.insert(line, `{ReplicatedStorage:GetAttribute("EventTitle")} {clock(math.max(ends - workspace:GetServerTimeNow(), 0))}`)
			end
			status.Text = table.concat(line, "  ")
		end
	end
end)

-- keep the power button beside Roblox's own jump button, whatever the screen
local function layout()
	local size = camera.ViewportSize
	if not UserInputService.TouchEnabled then
		power.Position = UDim2.new(0.5, 0, 1, -60)
		special.Position, dodge.Position = UDim2.new(0.5, 88, 1, -60), UDim2.new(0.5, -82, 1, -60)
	elseif math.min(size.X, size.Y) <= 500 then
		power.Position = UDim2.new(1, -144, 1, -56)
		special.Position, dodge.Position = UDim2.new(1, -120, 1, -142), UDim2.new(1, -226, 1, -50)
	else
		power.Position = UDim2.new(1, -232, 1, -150)
		special.Position, dodge.Position = UDim2.new(1, -170, 1, -252), UDim2.new(1, -318, 1, -140)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(layout)
layout()
GuiService.AutoSelectGuiEnabled = false

gui.Parent = player:WaitForChild("PlayerGui")
return Hud
