-- Phone first: the middle of the screen stays empty. Coins and the critter book sit at the
-- top right, every message in a small column at the left edge, fighting words at the right edge,
-- and one power button next to the jump button.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Build = require(ReplicatedStorage.Shared.Build)
local Combat = require(ReplicatedStorage.Shared.Combat)
local Rules = require(ReplicatedStorage.Shared.Rules)
local Config = require(ReplicatedStorage.Shared.Config)
local Journey = require(ReplicatedStorage.Shared.Journey)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Beasts = require(script.Parent.Beasts)
local Kit = require(script.Parent.Kit)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Hud = {}

local rgb = Color3.fromRGB
local INK, PAPER, MUTED, GOLD, GREEN = Kit.INK, Kit.PAPER, Kit.MUTED, Kit.GOLD, Kit.GREEN
local CENTER, LEFT, RIGHT = Kit.CENTER, Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local make, round, outline, text, title, pop, bar = Kit.make, Kit.round, Kit.outline, Kit.text, Kit.title, Kit.pop, Kit.bar

local gui = make("ScreenGui", nil, { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

-- coins, and four doors: map, friends, hero, beasts
local top = make("Frame", gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(242, 104), BackgroundTransparency = 1 })
local purse = Kit.plate(top, { Position = UDim2.new(1, -160, 0, 0), Size = UDim2.fromOffset(160, 38) }, GOLD, 2.5, Kit.ROUND)
local purseIcon = Kit.icon(purse, "💰", { AnchorPoint = CENTER, Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(50, 50), ZIndex = 2 })
local coinText = title(purse, { Position = UDim2.fromOffset(40, 4), Size = UDim2.new(1, -54, 0, 19), TextXAlignment = LEFT, TextColor3 = rgb(255, 232, 150), Text = "0" }, 1.5)
local incomeText = text(purse, { Position = UDim2.fromOffset(40, 23), Size = UDim2.new(1, -54, 0, 12), TextXAlignment = LEFT, Text = "", TextColor3 = rgb(150, 240, 130) })
local function door(place, symbol, name, color)
	return Kit.tile(top, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -place * 62, 0, 48), Size = UDim2.fromOffset(54, 54) }, symbol, name, color)
end
local bookButton = door(0, "🐾", "Beasts", rgb(120, 84, 210))
local heroButton = door(1, "⚔", "Hero", rgb(64, 132, 226))
local friendsButton = door(2, "👥", "Friends", rgb(226, 92, 142))
local mapButton = door(3, "🗺", "Map", rgb(70, 170, 120))
heroButton.Visible, friendsButton.Visible, mapButton.Visible = false, false, false
local dotFrame = round(make("Frame", heroButton, { AnchorPoint = CENTER, Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Kit.RED, Visible = false, ZIndex = 5 }), Kit.ROUND)
outline(dotFrame, PAPER, 2)
local heroDot = title(dotFrame, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.86, 0.7), Text = "" }, 1)

-- messages: one narrow column at the left edge, below the goal. Nothing in it ever covers the middle.
-- From the top: the lesson, a duel request, a card for something won, then up to three short lines
local feed = make("Frame", gui, { Name = "Feed", Position = UDim2.fromOffset(12, 98), Size = UDim2.fromOffset(212, 0), BackgroundTransparency = 1, ZIndex = 6 })
make("UIListLayout", feed, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
local MOST_LINES = 3
local TONES = { caught = rgb(255, 105, 90), stolen = rgb(255, 105, 90), roar = rgb(255, 160, 80), grab = GREEN }

-- a small dark strip with a coloured edge; its height follows its words
local function strip(accent, order)
	local line = round(make("CanvasGroup", feed, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = INK, BackgroundTransparency = 0.45, BorderSizePixel = 0, LayoutOrder = order }), UDim.new(0, 7))
	local edge = make("Frame", line, { Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = accent, BorderSizePixel = 0 })
	local picture = Kit.icon(line, nil, { Position = UDim2.fromOffset(7, 3), Size = UDim2.fromOffset(18, 18) })
	local label = text(line, { Position = UDim2.fromOffset(29, 0), Size = UDim2.new(1, -35, 0, 24), AutomaticSize = Enum.AutomaticSize.Y, TextScaled = false, TextSize = 13, TextWrapped = true, TextXAlignment = LEFT, Text = "" })
	make("UIPadding", label, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })
	return line, label, picture, edge
end
local function slide(line) -- fades in without moving anything else
	line.GroupTransparency = 1
	TweenService:Create(line, TweenInfo.new(0.2), { GroupTransparency = 0 }):Play()
end

local guide, guideText, guideIcon = strip(rgb(120, 230, 110), 0)
guide.Visible = false
guide.BackgroundTransparency = 0.25

local lines, lineOrder = {}, 10
local function dismiss(item)
	local index = table.find(lines, item)
	if index then
		table.remove(lines, index)
		TweenService:Create(item.line, TweenInfo.new(0.3), { GroupTransparency = 1 }):Play()
		task.delay(0.32, item.line.Destroy, item.line)
	end
end
function Hud.toast(message, sound, seconds)
	if sound then
		play(sound)
	end
	seconds = seconds or math.clamp(1.8 + #message * 0.045, 2.8, 5)
	for _, item in lines do -- the same words again only stay a little longer
		if item.says == message then
			item.ends = os.clock() + seconds
			return
		end
	end
	if #lines >= MOST_LINES then
		dismiss(lines[1])
	end
	lineOrder += 1
	local symbol, rest = Kit.split(message)
	local line, label, picture = strip(TONES[sound] or GOLD, lineOrder)
	label.Text = rest
	Kit.setIcon(picture, symbol or sound == "caught" and "⚠" or "✨")
	local item = { line = line, says = message, ends = os.clock() + seconds }
	table.insert(lines, item)
	slide(line)
	task.spawn(function()
		while os.clock() < item.ends do
			task.wait(item.ends - os.clock())
		end
		dismiss(item)
	end)
end

function Hud.guide(message)
	if message and guide:GetAttribute("Says") ~= message then
		guide:SetAttribute("Says", message)
		local symbol, rest = Kit.split(message)
		guideText.Text = rest
		Kit.setIcon(guideIcon, symbol or message:find("💨") and "💨" or message:find("egg") and "🥚" or "🎯")
		slide(guide)
	end
	guide.Visible = message ~= nil and not player:GetAttribute("Duel")
end

-- something waiting in a window: the player opens it, it never opens itself
local offered
function Hud.offer(message, name)
	if offered then
		offered:Destroy()
	end
	local line, label, picture = strip(GREEN, 1)
	offered = line
	line.BackgroundTransparency = 0.25
	local symbol, rest = Kit.split(message)
	Kit.setIcon(picture, symbol)
	picture.Position = UDim2.fromOffset(7, 11)
	label.Text, label.Size = rest, UDim2.new(1, -35, 0, 40)
	make("TextButton", line, { Name = "Tap", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3 }).Activated:Connect(function()
		line:Destroy()
		play("swap")
		Hud.open(name)
	end)
	slide(line)
	play("swap")
	task.delay(20, line.Destroy, line)
end

-- bigger news, such as a new area, a level or a beaten boss: a heading and one line under it
local news, newsId
function Hud.zone(heading, note)
	if news then
		news:Destroy()
	end
	local mine = {}
	newsId = mine
	local line, label, picture, edge = strip(GOLD, 2)
	news = line
	picture.Visible = false
	edge.Size = UDim2.new(0, 4, 1, 0)
	label.Position, label.Size = UDim2.fromOffset(12, 18), UDim2.new(1, -18, 0, 20)
	label.Text, label.TextSize, label.TextColor3 = note, 12, MUTED
	title(line, { Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -18, 0, 18), TextXAlignment = LEFT, TextColor3 = rgb(255, 226, 140), Text = heading }, 1.5)
	slide(line)
	task.delay(3.4, function()
		if newsId == mine then
			TweenService:Create(line, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
			task.wait(0.42)
			line:Destroy()
			if news == line then
				news = nil
			end
		end
	end)
end

-- a flash of light that clears again, to travel behind
local veil = make("Frame", gui, { Position = UDim2.fromOffset(-100, -100), Size = UDim2.new(1, 200, 1, 200), BackgroundColor3 = rgb(225, 245, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 })
function Hud.veil(seconds)
	veil.BackgroundTransparency = 0
	TweenService:Create(veil, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.15), { BackgroundTransparency = 1 }):Play()
end

-- power button with a cooldown that drains
local power, powerRing, powerIcon, powerText, powerCover = Kit.orb(gui, 78, GOLD, "👟")
Hud.power = power

function Hud.showPower(name, color, activeLeft, activeTotal, coolLeft, coolTotal)
	powerRing.BackgroundColor3 = color
	Kit.setIcon(powerIcon, Config.Powers[name].icon)
	powerText.TextColor3 = activeLeft > 0 and rgb(150, 255, 130) or PAPER
	if activeLeft > 0 then
		powerText.Text = `{math.ceil(activeLeft)}s`
		powerCover(1 - activeLeft / activeTotal)
	elseif coolLeft > 0 then
		powerText.Text = `{math.ceil(coolLeft)}s`
		powerCover(coolLeft / coolTotal)
	else
		powerText.Text = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled and "Q" or name
		powerCover(0)
	end
end

-- fighting buttons: only there while something is near to fight
local special, specialRing, specialIcon, specialNote, specialCover = Kit.orb(gui, 78, rgb(255, 120, 60), "💥")
local dodge, _, _, dodgeNote, dodgeCover = Kit.orb(gui, 64, rgb(110, 200, 255), "🏃")
special.Visible, dodge.Visible = false, false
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
-- the player's own weapon: the biggest button, as it's used the most
local attack, attackRing, _, attackNote = Kit.orb(gui, 92, rgb(255, 84, 84), "⚔")
attack.Visible = false
Hud.attack = attack
function Hud.showAttack(on, weapon)
	attack.Visible = on
	if on then
		attackRing.BackgroundColor3 = Config.Tiers[Combat.Tiers[Combat.Weapons[weapon].tier]].color:Lerp(rgb(255, 84, 84), 0.45)
		attackNote.Text = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled and "CLICK" or "ATTACK"
	end
end

function Hud.fighting(on, beast)
	special.Visible, dodge.Visible = on, on
	if not on then
		return
	end
	local keys = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local info = Combat.Elements[Combat.Moves[beast].element]
	local left, rest = coolEnds - os.clock(), dodgeEnds - os.clock()
	specialRing.BackgroundColor3 = info.color
	Kit.setIcon(specialIcon, info.icon)
	specialCover(left / coolFull)
	specialNote.Text = left > 0 and `{math.ceil(left)}s` or keys and "R" or "SPECIAL"
	dodgeCover(rest / Combat.DODGE_COOLDOWN)
	dodgeNote.Text = keys and "F" or "DODGE"
	if left <= 0 and not wasReady then
		wasReady = true
		pop(special)
		play("ready")
	end
end

-- combo and fighting words at the right edge, red edges when hurt
local comboText = title(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.4, 0), Size = UDim2.fromOffset(120, 42), TextXAlignment = RIGHT, TextColor3 = PAPER, Text = "" }, 3)
Kit.shade(comboText, rgb(255, 236, 120), rgb(255, 130, 40))
local comboNote = title(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.4, 30), Size = UDim2.fromOffset(120, 16), TextXAlignment = RIGHT, Text = "" }, 2)
local callout = title(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -78, 0.4, -31), Size = UDim2.fromOffset(210, 20), TextXAlignment = RIGHT, Text = "" }, 2)
Kit.fade(callout, 1)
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
	Kit.fade(callout, 0)
	pop(callout)
	task.delay(1.1, function()
		if calloutId == mine then
			Kit.fade(callout, 1, 0.4)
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

-- a weapon turned so that all of it fits
local function weaponView(parent, id, props)
	local view = make("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = rgb(200, 200, 210), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(0.4, -1, 0.8) })
	for key, value in props do
		view[key] = value
	end
	local model = Build.mesh(id, CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, 0.72), 1, view, { Glow = Combat.Weapons[id].glow })
	if model then
		local box, size = model:GetBoundingBox()
		local middle = box.Position
		-- the box lies along the weapon, so its longest side decides
		view.CurrentCamera = make("Camera", view, { FieldOfView = 25, CFrame = CFrame.lookAt(middle + Vector3.new(0, 0, -1) * math.max(size.X, size.Y, size.Z) * 1.75, middle) })
	end
	return view, model
end

local book, bookTitle, bookIcon, close = Kit.window(gui, Vector2.new(640, 420))
Kit.setIcon(bookIcon, "🐾")
bookTitle.Size = UDim2.new(1, -350, 0, 26)
local offer = Kit.button(book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -158, 0, 6), Size = UDim2.fromOffset(118, 34), Visible = false, ZIndex = 2 }, `⚡ {Config.PassCooldown} sec powers`, GREEN)
offer.Activated:Connect(function()
	MarketplaceService:PromptGamePassPurchase(player, Config.Passes.Quick)
end)
local styleButton = Kit.button(book, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 6), Size = UDim2.fromOffset(100, 34), ZIndex = 2 }, "👑 Style", Kit.PINK)
local Wardrobe = require(script.Parent.Wardrobe)(gui, function(id)
	Hud.onSkill("wear", id)
end)
Hud.style = Wardrobe
local Chart = require(script.Parent.Chart)(gui, function(name)
	Hud.onSkill("travel", name)
end, function(name)
	Hud.onGuide(name)
end)
local grid = make("ScrollingFrame", book, { Position = UDim2.new(0, 12, 0, 54), Size = UDim2.new(1, -24, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
make("UIGridLayout", grid, { CellSize = UDim2.new(1 / 3, -10, 0, 108), CellPadding = UDim2.fromOffset(9, 9), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
make("UIPadding", grid, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })

-- the team above the cards: tap a slot, then the beast that should fill it
local slotRow = make("Frame", book, { Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 0, 42), BackgroundTransparency = 1 })
local slotAt, slotButtons = 1, {}
local SLOT_NAMES = { "LEADER", "HELPER", "THIRD BEAST" }
local function buyThird()
	MarketplaceService:PromptGamePassPurchase(player, Config.Passes.Trio)
end
for slot = 1, 3 do
	local b = round(make("TextButton", slotRow, { Text = "", Name = "Slot" .. slot, BackgroundColor3 = Kit.CARD, AutoButtonColor = true }))
	local item = { b = b, ring = outline(b, INK, 2.5), icon = Kit.icon(b, nil, { Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(32, 32) }) }
	item.role = text(b, { Position = UDim2.fromOffset(42, 5), Size = UDim2.new(1, -48, 0, 12), TextXAlignment = LEFT, TextColor3 = GOLD, Text = SLOT_NAMES[slot] })
	item.name = text(b, { Position = UDim2.fromOffset(42, 19), Size = UDim2.new(1, -48, 0, 17), TextXAlignment = LEFT, Text = "" })
	slotButtons[slot] = item
	b.Activated:Connect(function()
		play("swap")
		if item.locked then
			buyThird()
		else
			slotAt = slot
			Hud.refresh()
		end
	end)
end

-- the team on screen: tap a helper and it takes the lead, with its own power and special move
local crew = make("Frame", gui, { Name = "Crew", Position = UDim2.fromOffset(12, 99), Size = UDim2.fromOffset(160, 46), BackgroundTransparency = 1, Visible = false })
local crewSpots = {}
for slot = 1, 3 do
	local size = slot == 1 and 46 or 40
	local b = round(make("TextButton", crew, { Text = "", Name = "Crew" .. slot, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, slot == 1 and 0 or 6 + (slot - 1) * 46, 0.5, 0), Size = UDim2.fromOffset(size, size), BackgroundColor3 = Kit.NIGHT, AutoButtonColor = true }), Kit.ROUND)
	local item = { b = b, ring = outline(b, slot == 1 and GOLD or rgb(150, 170, 230), slot == 1 and 3 or 2.5) }
	item.lock = Kit.icon(b, "🔒", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), Visible = false })
	crewSpots[slot] = item
	Kit.press(b)
	b.Activated:Connect(function()
		if item.lock.Visible then
			play("swap")
			buyThird()
		elseif slot == 1 then
			Hud.book()
		elseif item.beast then
			Hud.onEquip(item.beast, 1)
			pop(crewSpots[1].b)
		end
	end)
end
function Hud.showTeam(data, team, locked)
	crew.Visible = data.step >= 4 and team[2] ~= nil and not player:GetAttribute("Duel")
	feed.Position = UDim2.fromOffset(12, crew.Visible and 150 or 98)
	for slot, item in crewSpots do
		local name = team[slot]
		local form = name and (data.forms[name] or 1)
		if item.beast ~= name or item.form ~= form then
			if item.view then
				item.view:Destroy()
			end
			item.beast, item.form = name, form
			item.view = name and portrait(item.b, name, { Size = UDim2.fromScale(1, 1) }, form) or nil
			if name then
				item.b.BackgroundColor3 = Config.Tiers[Config.Creatures[name].tier].color:Lerp(Kit.NIGHT, 0.55)
				round(item.view, Kit.ROUND)
			end
		end
		item.lock.Visible = slot == 3 and locked and name == nil
		item.b.Visible = name ~= nil or item.lock.Visible
		if item.lock.Visible then
			item.b.BackgroundColor3 = Kit.NIGHT
		end
	end
end
player:GetAttributeChangedSignal("Duel"):Connect(function()
	Hud.refresh()
end)

local cards = {}
local latest -- the last data from the server
local POWER_ORDER = { Speed = 1, Invisible = 2, Climb = 3 }
local picking -- the place a beast is being chosen for: "1" to "4" or "podium"
local function paintCard(card, level)
	if card.view then
		card.view.ImageColor3 = level and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		card.view.ImageTransparency = level and 0 or 0.25
	end
end
local function drawCard(name)
	local card = cards[name]
	if card.view then
		card.view:Destroy()
	end
	card.view = portrait(card.card, name, { Size = UDim2.new(1, 0, 1, -34), Position = UDim2.fromOffset(0, 2) }, card.form)
	paintCard(card, latest and latest.creatures[name])
end
local function buildCards()
	local names = {}
	for name in Config.Creatures do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		local x, y = Config.Creatures[a], Config.Creatures[b]
		local i, j = Config.Tiers[x.tier].order * 10 + POWER_ORDER[x.power], Config.Tiers[y.tier].order * 10 + POWER_ORDER[y.power]
		return i < j or i == j and a < b
	end)
	for index, name in names do
		local info = Config.Creatures[name]
		local tier = Config.Tiers[info.tier]
		local card = round(make("TextButton", grid, { Text = "", BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, LayoutOrder = index }))
		Kit.shade(card, tier.color:Lerp(PAPER, 0.15), tier.color:Lerp(Kit.INK, 0.72))
		local ring = outline(card, tier.color, 3)
		round(make("Frame", card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2 }), UDim.new(0, 9))
		Kit.icon(card, Config.Powers[info.power].icon, { Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(28, 28), ZIndex = 3 })
		Kit.icon(card, Combat.Elements[Combat.Moves[name].element].icon, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 3), Size = UDim2.fromOffset(28, 28), ZIndex = 3 })
		local title = text(card, { Position = UDim2.new(0, 7, 1, -35), Size = UDim2.new(1, -14, 0, 17), Text = "", ZIndex = 3 })
		local detail = text(card, { Position = UDim2.new(0, 7, 1, -18), Size = UDim2.new(1, -14, 0, 13), Text = "", TextColor3 = tier.color:Lerp(PAPER, 0.55), ZIndex = 3 })
		cards[name] = { card = card, form = 1, ring = ring, title = title, detail = detail, tier = tier }
		card.Activated:Connect(function()
			if picking then
				if latest and latest.creatures[name] then
					play("swap")
					Hud.onSkill("show", `{picking} {name}`)
					Hud.pick(nil)
				else
					Hud.toast("You haven't hatched this one yet.")
				end
			elseif Hud.onEquip then
				Hud.onEquip(name, slotAt)
			end
		end)
	end
	task.spawn(function() -- the models come a few each frame, top of the page first, so opening never stutters
		for index, name in names do
			drawCard(name)
			if index % 2 == 0 then
				task.wait()
			end
		end
	end)
end

function Hud.update(data, packs)
	Wardrobe.update(data, packs)
	Chart.update(data)
	local slots = Rules.slots(packs)
	local team = Rules.team(data, slots, Config)
	local third = slots > 2 or Config.Passes.Trio > 0 -- without the pass on sale there is nothing to show
	Hud.showTeam(data, team, third and slots < 3)
	slotAt = slotAt <= slots and slotAt or 1
	slotRow.Visible = picking == nil
	grid.Position = UDim2.fromOffset(12, picking and 54 or 104)
	grid.Size = UDim2.new(1, -24, 1, picking and -64 or -114)
	for slot, item in slotButtons do
		local name, count = team[slot], third and 3 or 2
		item.locked = slot > slots
		item.b.Visible = slot <= count
		item.b.Position = UDim2.new((slot - 1) / count, slot > 1 and 4 or 0, 0, 0)
		item.b.Size = UDim2.new(1 / count, -6, 1, 0)
		item.b.BackgroundColor3 = name and Config.Tiers[Config.Creatures[name].tier].color:Lerp(Kit.NIGHT, 0.6) or item.locked and GREEN:Lerp(Kit.NIGHT, 0.35) or Kit.CARD
		item.name.Text = item.locked and "Unlock" or name or "Hatch one more"
		Kit.setIcon(item.icon, item.locked and "🔒" or name and Combat.Elements[Combat.Moves[name].element].icon or "🥚")
		item.ring.Color = slot == slotAt and rgb(130, 255, 110) or INK
		item.ring.Thickness = slot == slotAt and 4 or 2.5
	end
	for name, card in cards do
		local info = Config.Creatures[name]
		local level = data.creatures[name]
		local slot = table.find(team, name)
		local equipped = slot == slotAt
		if picking then
			equipped = (picking == "podium" and Rules.star(data, Config) or Rules.showcase(data, Config)[tonumber(picking)]) == name
		end
		local form = data.forms[name] or 1
		if form ~= card.form then
			card.form = form
			if card.view then
				drawCard(name)
			end
		end
		paintCard(card, level)
		card.title.Text = level and `{Config.Forms[form].name} {name} Lv.{level}` or "???"
		card.detail.Text = level and `{(equipped or slot and not picking) and (picking and "ON SHOW" or slot == 1 and "LEADER" or "HELPER") or info.tier}  ·  {Journey.short(Journey.beastPower(data, name, Config))} power` or info.tier
		local inTeam = slot and not picking
		card.ring.Color = equipped and rgb(130, 255, 110) or inTeam and rgb(120, 200, 255) or card.tier.color
		card.ring.Thickness = (equipped or inTeam) and 5 or 3
	end
	local found = 0
	for name in data.creatures do
		found += data.forms[name] or 1
	end
	local total = 0
	for _ in Config.Creatures do
		total += #Config.Forms
	end
	bookTitle.Text = picking == "podium" and "Choose your podium beast" or picking and `Choose a beast for stand {picking}` or `Your beasts  {found}/{total}`
	bookTitle.Size = UDim2.new(1, picking and -130 or -350, 0, 26)
	Kit.setIcon(bookIcon, picking == "podium" and "🏆" or picking and "🏠" or "🐾")
	styleButton.Visible = picking == nil
	Hud.showJourney(data)
	offer.Visible = not picking and Config.Passes.Quick > 0 and not (packs and packs.Quick)
end

local function toggleBook(open)
	if open and next(cards) == nil then
		buildCards()
		Hud.refresh()
	end
	book.Visible = open
	if not open then
		picking = nil
	end
	if open then
		Wardrobe.open(false)
		Chart.open(false)
		pop(book)
	end
end
-- choose who stands at home or on the podium; nil closes it
function Hud.pick(place)
	Hud.open(nil)
	toggleBook(false)
	if place then
		picking = place
		toggleBook(true)
		Hud.refresh()
	end
end
function Hud.book()
	play("swap")
	local was = book.Visible
	Hud.open(nil)
	toggleBook(false)
	if not was then
		toggleBook(true)
		Hud.refresh()
	end
end
bookButton.Activated:Connect(Hud.book)
close.Activated:Connect(function()
	toggleBook(false)
end)
styleButton.Activated:Connect(function()
	play("swap")
	Hud.open(nil)
	toggleBook(false)
	Chart.open(false)
	Wardrobe.open(true)
end)

-- hatching reveal
local reveal
-- a found or bought weapon, shown for a moment without stopping the game
local found
function Hud.weapon(id, held, count)
	if found then
		found:Destroy()
	end
	local info = Combat.Weapons[id]
	local name = Combat.Tiers[info.tier]
	local color = Config.Tiers[name].color
	local card = make("TextButton", feed, { Text = "", Name = "WeaponCard", Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, LayoutOrder = 3 })
	found = card
	Kit.plate(card, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color:Lerp(Kit.NIGHT, 0.5) }, color, 2.5, UDim.new(0, 10))
	local view = weaponView(card, id, { Size = UDim2.fromOffset(56, 50), Position = UDim2.fromOffset(4, 4), ZIndex = 2 })
	title(card, { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -70, 0, 17), TextXAlignment = LEFT, Text = info.title, ZIndex = 3 }, 1.5)
	title(card, { Position = UDim2.fromOffset(64, 23), Size = UDim2.new(1, -70, 0, 13), TextXAlignment = LEFT, Text = name, TextColor3 = color:Lerp(PAPER, 0.35), ZIndex = 3 }, 1.5)
	text(card, { Position = UDim2.fromOffset(64, 38), Size = UDim2.new(1, -70, 0, 12), TextXAlignment = LEFT, Text = held and "Now in your hand!" or count > 1 and `You have {count}. Brynn buys spares` or "In your bag", TextColor3 = MUTED, ZIndex = 3 })
	pop(card)
	pop(view)
	card.Activated:Connect(function()
		card:Destroy()
	end)
	task.delay(info.tier >= 4 and 5 or 2.8, function()
		card:Destroy()
	end)
end

function Hud.hatch(name, level, isNew, kind, form)
	form = form or 1
	if reveal then
		reveal:Destroy()
	end
	local info = Config.Creatures[name]
	local tier = Config.Tiers[info.tier]
	local card = make("TextButton", feed, { Text = "", Name = "HatchCard", Size = UDim2.new(1, 0, 0, 84), BackgroundTransparency = 1, LayoutOrder = 3 })
	reveal = card
	local plate = Kit.plate(card, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = tier.color:Lerp(Kit.NIGHT, 0.45), ClipsDescendants = true }, tier.color, 3, UDim.new(0, 12))
	local rays = Kit.rays(plate, PAPER, 110, { Position = UDim2.new(0, 42, 0.5, 0) })
	pop(card)

	local eggView = make("ViewportFrame", card, { ZIndex = 2, BackgroundTransparency = 1, Size = UDim2.fromOffset(80, 80), Position = UDim2.fromOffset(2, 2), Ambient = rgb(190, 190, 200), LightDirection = Vector3.new(0.4, -1, 0.8) })
	eggView.CurrentCamera = make("Camera", eggView, { FieldOfView = 35, CFrame = CFrame.lookAt(Vector3.new(0, 1, -9), Vector3.zero) })
	local egg = Build.egg(kind, CFrame.new(), 1, eggView)
	for i = 1, 14 do
		rays.Rotation = i * 2
		egg:PivotTo(CFrame.Angles(0, 0, math.sin(i * 1.6) * 0.04 * i))
		task.wait(0.06)
	end
	if reveal ~= card then
		return
	end
	eggView:Destroy()
	play("hatch")
	local view, _, rig = portrait(card, name, { Size = UDim2.fromOffset(82, 82), Position = UDim2.fromOffset(1, 1), ZIndex = 2 }, form)
	pop(view)
	title(card, { Position = UDim2.fromOffset(86, 10), Size = UDim2.new(1, -94, 0, 19), TextXAlignment = LEFT, Text = form == 1 and name or `{Config.Forms[form].name} {name}`, ZIndex = 3 }, 1.5)
	title(card, { Position = UDim2.fromOffset(86, 31), Size = UDim2.new(1, -94, 0, 15), TextXAlignment = LEFT, Text = (isNew and "NEW! " or `Level {level}! `) .. info.tier, TextColor3 = tier.color:Lerp(PAPER, 0.35), ZIndex = 3 }, 1.5)
	text(card, { Position = UDim2.fromOffset(86, 52), Size = UDim2.new(1, -94, 0, 24), TextXAlignment = LEFT, TextWrapped = true, TextScaled = false, TextSize = 11, Text = Config.Powers[info.power].text, TextColor3 = MUTED, ZIndex = 3 })
	card.Activated:Connect(function()
		card:Destroy()
	end)
	local started = os.clock()
	while card.Parent and os.clock() - started < 4.5 do
		-- it shows its attack once, then looks around
		local t = os.clock() - started
		rays.Rotation = 28 + t * 24
		rig.attack = t > 0.8 and t < 1.85 and (t - 0.8) / 1.05 or nil
		Beasts.place(rig, CFrame.new(0, -1.6, 0) * CFrame.Angles(0, math.sin(t * 1.3) * 0.6, 0), true)
		task.wait()
	end
	card:Destroy()
end

local lastCoins = 0
function Hud.coins(coins, income)
	local now = Journey.short(coins)
	if coinText.Text ~= now and coins > lastCoins * 1.02 + 5 then
		pop(purseIcon) -- a real gain, not the slow drip
	end
	lastCoins = coins
	coinText.Text = now
	incomeText.Text = `+{Journey.short(income)}/s`
end

-- the journey: one small card says what to do next; tapping it opens the full journal --------

local goal = round(make("TextButton", gui, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(212, 54), BackgroundColor3 = Kit.CARD, Text = "", AutoButtonColor = true, Visible = false }), UDim.new(0, 14))
Kit.shade(goal, Color3.new(1, 1, 1), rgb(128, 118, 150))
Kit.trim(goal, GOLD, 2.5)
local badge = Kit.plate(goal, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 5, 0.5, 0), Size = UDim2.fromOffset(44, 44), BackgroundColor3 = rgb(84, 158, 255) }, GOLD, 2.5, Kit.ROUND)
text(badge, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.new(1, -16, 0, 10), Text = "LV" })
local levelText = title(badge, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.new(1, -10, 0, 21), Text = "1" }, 1.5)
local goalTitle = text(goal, { Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -64, 0, 15), TextXAlignment = LEFT })
local goalText = text(goal, { Position = UDim2.fromOffset(56, 22), Size = UDim2.new(1, -64, 0, 14), TextXAlignment = LEFT, TextColor3 = GOLD })
local xpBar = bar(goal, UDim2.new(0, 56, 1, -14), UDim2.new(1, -66, 0, 7), rgb(110, 200, 255))

-- running boosts and the current event: small chips below
local chipRow = make("Frame", gui, { Position = UDim2.fromOffset(12, 71), Size = UDim2.fromOffset(300, 22), BackgroundTransparency = 1 })
make("UIListLayout", chipRow, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
local chips = {}
local function showChips(entries)
	for i = 1, math.max(#entries, #chips) do
		local entry, chip = entries[i], chips[i]
		if entry and not chip then
			local frame = round(make("Frame", chipRow, { BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, LayoutOrder = i }), Kit.ROUND)
			chip = { frame = frame, icon = Kit.icon(frame, nil, { Position = UDim2.fromOffset(1, 0), Size = UDim2.fromOffset(22, 22) }), label = text(frame, { Position = UDim2.fromOffset(25, 4), Size = UDim2.new(1, -32, 1, -8), TextXAlignment = LEFT, Text = "" }) }
			chips[i] = chip
		end
		chip.frame.Visible = entry ~= nil
		if entry then
			Kit.setIcon(chip.icon, entry[1])
			chip.label.Text = entry[2]
			chip.frame.Size = UDim2.fromOffset(entry[2] == "" and 24 or 34 + #entry[2] * 7.4, 22)
		end
	end
end

-- a duel: your health on the left, theirs on the right, the clock in between
local duelFrame = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.44, 0, 0, 40), BackgroundTransparency = 1, Visible = false })
make("UISizeConstraint", duelFrame, { MaxSize = Vector2.new(440, 40) })
local duelMe = title(duelFrame, { Size = UDim2.new(0.42, 0, 0, 18), TextColor3 = PAPER, TextXAlignment = Enum.TextXAlignment.Left, Text = "You" })
local duelThem = title(duelFrame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.42, 0, 0, 18), TextColor3 = rgb(255, 215, 205), TextXAlignment = Enum.TextXAlignment.Right, Text = "" })
local duelClock = title(duelFrame, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.14, 0, 0, 30), TextColor3 = GOLD, Text = "" })
local duelMine = bar(duelFrame, UDim2.fromOffset(0, 21), UDim2.new(0.42, 0, 0, 14), GREEN)
local duelTheirs = bar(duelFrame, UDim2.new(0.58, 0, 0, 21), UDim2.new(0.42, 0, 0, 14), rgb(255, 64, 64))
Kit.trim(duelMine.Parent, rgb(150, 240, 130), 2)
Kit.trim(duelTheirs.Parent, rgb(255, 120, 90), 2)
local duelId = 0
function Hud.duel(name, countdown, seconds)
	duelId += 1
	local mine = duelId
	duelFrame.Visible, goal.Visible = name ~= nil, name == nil
	if not name then
		return
	end
	duelThem.Text = name
	guide.Visible = false
	Hud.duelHealth(1, 1)
	task.spawn(function()
		local ends = os.clock() + countdown + seconds
		while duelId == mine do
			duelClock.Text = tostring(math.clamp(math.ceil(ends - os.clock()), 0, seconds))
			task.wait(0.25)
		end
	end)
end
function Hud.duelHealth(mine, theirs)
	duelMine.Size, duelTheirs.Size = UDim2.fromScale(math.max(mine, 0.01), 1), UDim2.fromScale(math.max(theirs, 0.01), 1)
end

local bossFrame = make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.new(0.3, 0, 0, 34), BackgroundTransparency = 1, Visible = false })
make("UISizeConstraint", bossFrame, { MaxSize = Vector2.new(360, 34) })
Kit.icon(bossFrame, "💀", { AnchorPoint = CENTER, Position = UDim2.fromOffset(16, 25), Size = UDim2.fromOffset(44, 44), ZIndex = 3 })
local bossName = title(bossFrame, { Size = UDim2.new(1, 0, 0, 16) }, 1.5)
local bossBar = bar(bossFrame, UDim2.fromOffset(16, 20), UDim2.new(1, -16, 0, 13), rgb(255, 64, 64))
Kit.trim(bossBar.Parent, rgb(255, 120, 90), 2)
local guardBar = bar(bossFrame, UDim2.fromOffset(38, 37), UDim2.new(1, -44, 0, 6), rgb(255, 215, 80))
function Hud.boss(title, health, guard, broken, move)
	bossFrame.Visible = title ~= nil and not duelFrame.Visible
	if title then
		bossName.Text = broken and "BROKEN! HIT IT NOW!" or move and `{title}  ·  {move}` or title
		bossName.TextColor3 = broken and GOLD or rgb(255, 215, 205)
		guardBar.Size = UDim2.fromScale(math.max(guard or 1, 0.01), 1)
		bossBar.Size = UDim2.fromScale(math.max(health, 0.02), 1)
	end
end

-- someone asks for a duel: small, at the left edge, gone by itself
local askFrame = Kit.plate(feed, { Size = UDim2.new(1, 0, 0, 74), Visible = false, Active = true, LayoutOrder = 1 }, Kit.RED, 2.5)
Kit.icon(askFrame, "⚔", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(22, 22), ZIndex = 2 })
local askText = text(askFrame, { Position = UDim2.fromOffset(32, 8), Size = UDim2.new(1, -40, 0, 15), TextXAlignment = LEFT, Text = "" })
local askId, asker = 0, nil
for i, choice in { { "accept", "Fight!", GREEN }, { "refuse", "Not now", Kit.GREY } } do
	Kit.button(askFrame, { Position = UDim2.new((i - 1) * 0.5, 8 - (i - 1) * 4, 0, 30), Size = UDim2.new(0.5, -12, 0, 38) }, choice[2], choice[3]).Activated:Connect(function()
		askFrame.Visible = false
		play("swap")
		if asker then
			Hud.onSkill(choice[1], asker)
			asker = nil
		end
	end)
end
function Hud.challenge(id, name, seconds)
	askId += 1
	local mine = askId
	asker = id
	askText.Text = `{name} wants to duel you!`
	askFrame.Visible = true
	pop(askFrame)
	task.delay(seconds, function()
		if askId == mine then
			askFrame.Visible, asker = false, nil
		end
	end)
end

-- panels share one frame: journal, shop, training and the daily gift
local panel, panelTitle, panelIcon, panelClose = Kit.window(gui, Vector2.new(580, 410))
local list = make("ScrollingFrame", panel, { Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -20, 1, -64), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
make("UIListLayout", list, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", list, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6) })
local function heading(symbol, words)
	Kit.setIcon(panelIcon, symbol)
	panelTitle.Text = words
end

local shown, stamp -- which panel is open, and when the last data came
local rows = 0
-- sure: the button asks once more before it acts
local function row(words, note, share, button, color, onPress, sure)
	rows += 1
	local item = round(make("Frame", list, { Size = UDim2.new(1, -14, 0, share and 60 or 52), BackgroundColor3 = color and Kit.deep(color) or Kit.CARD, LayoutOrder = rows, BorderSizePixel = 0 }))
	Kit.shade(item, Color3.new(1, 1, 1), rgb(190, 182, 205))
	outline(item, color and color:Lerp(INK, 0.15) or rgb(100, 90, 158), 1.5)
	local symbol, rest = Kit.split(words)
	if symbol then
		local seat = round(make("Frame", item, { Position = UDim2.fromOffset(7, 6), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Kit.NIGHT, BorderSizePixel = 0 }), Kit.ROUND)
		outline(seat, color or rgb(130, 116, 196), 2)
		Kit.icon(seat, symbol, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38) })
	end
	local left = symbol and 57 or 14
	local width = -left - (button and 142 or 14)
	text(item, { Position = UDim2.fromOffset(left, 7), Size = UDim2.new(1, width, 0, 20), TextXAlignment = LEFT, Text = rest })
	if note then
		text(item, { Position = UDim2.fromOffset(left, 29), Size = UDim2.new(1, width, 0, 15), TextXAlignment = LEFT, Text = note, TextColor3 = MUTED })
	end
	if share then
		bar(item, UDim2.new(0, left, 1, -12), UDim2.new(1, width, 0, 7), share >= 1 and GREEN or GOLD).Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	end
	if button then
		local b = Kit.button(item, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(122, 40) }, button, onPress and GREEN or Kit.GREY)
		if not onPress then
			Kit.dress(b, nil, Kit.GREY, true)
		else
			local asked = 0
			b.Activated:Connect(function()
				if not sure or os.clock() - asked < 3 then
					onPress()
					return
				end
				asked = os.clock()
				Kit.dress(b, "Sure?", Kit.ORANGE)
				task.delay(3, function()
					if b.Parent then
						Kit.dress(b, button, GREEN)
					end
				end)
			end)
		end
	end
	return item
end

-- longer reading in full-size letters, over as many lines as it needs
local function reading(words, body)
	rows += 1
	local lines = math.ceil(#body / 56)
	local symbol, rest = Kit.split(words)
	local item = round(make("Frame", list, { Size = UDim2.new(1, -14, 0, 38 + lines * 18), BackgroundColor3 = Kit.NIGHT, LayoutOrder = rows, BorderSizePixel = 0 }))
	outline(item, rgb(100, 90, 158), 1.5)
	if symbol then
		Kit.icon(item, symbol, { Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(28, 28) })
	end
	text(item, { Position = UDim2.fromOffset(symbol and 42 or 14, 7), Size = UDim2.new(1, -56, 0, 19), TextXAlignment = LEFT, Text = rest, TextColor3 = GOLD })
	text(item, { Position = UDim2.fromOffset(14, 31), Size = UDim2.new(1, -28, 0, lines * 18), TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextScaled = false, TextSize = 15, Text = body, TextColor3 = MUTED })
end

-- the week of gifts side by side, today's lifted and lit
local function week(data, taken)
	rows += 1
	local item = make("Frame", list, { Size = UDim2.new(1, -14, 0, 122), BackgroundTransparency = 1, LayoutOrder = rows })
	local nextGift = data.gifts % 7 + 1
	for day, gift in Journey.Daily do
		local mine, past = day == nextGift, day < nextGift
		local tone = mine and GOLD or past and GREEN or rgb(130, 116, 196)
		local tile, edge = Kit.plate(item, { Position = UDim2.new((day - 1) / 7, 3, 0, mine and 0 or 8), Size = UDim2.new(1 / 7, -6, 0, mine and 118 or 104), BackgroundColor3 = mine and Kit.deep(GOLD) or Kit.CARD:Lerp(tone, 0.12) }, tone, mine and 3.5 or 2, UDim.new(0, 12))
		title(tile, { Position = UDim2.fromOffset(4, 7), Size = UDim2.new(1, -8, 0, 15), Text = mine and not taken and "TODAY" or `DAY {day}`, TextColor3 = mine and rgb(255, 240, 170) or PAPER }, 1.5)
		local kind = gift.egg and "🥚" or Journey.Boosts[next(gift.boosts)].icon
		if mine and not taken then
			Kit.rays(tile, PAPER, 76, { Position = UDim2.new(0.5, 0, 0, 48) })
		end
		Kit.icon(tile, past and "✅" or kind, { AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.fromOffset(mine and 50 or 42, mine and 50 or 42), ZIndex = 2 })
		text(tile, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, -7), Size = UDim2.new(1, -10, 0, 26), Text = gift.egg == "Boss" and "Boss egg\n+ all boosts" or gift.text, TextColor3 = mine and PAPER or MUTED, ZIndex = 2 })
		edge.Transparency = past and 0.4 or 0
	end
end

local function clock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function today()
	return workspace:GetServerTimeNow() // 86400
end

local function trainRow(data)
	local cost = Journey.trainCost(data.train)
	row(`💪 Training {data.train / Journey.STEP}`, "+5% power for every beast, forever", nil, `💰 {Journey.short(cost)}`, nil, data.coins >= cost and function()
		play("power")
		Hud.onTrain()
	end or nil)
	-- saves a lot of tapping after a good fight
	local times, sum, train = 0, 0, data.train
	while times < 50 and sum + Journey.trainCost(train) <= data.coins do
		sum += Journey.trainCost(train)
		train += Journey.STEP
		times += 1
	end
	if times >= 3 then
		row(`💪 Train {times} times`, "All your coins can buy", nil, `💰 {Journey.short(sum)}`, GOLD, function()
			play("power")
			Hud.onTrain(true)
		end)
	end
end

local function comebackRow(data)
	if data.comeback then
		return
	end
	local ready = Journey.comebackReady(data)
	row("🎁 Comeback gift for everyone", Journey.Comeback.text, nil, ready and "Claim!" or "Next visit", GOLD, ready and function()
		play("hatch")
		Hud.open(nil)
		Hud.onShop("comeback")
		task.delay(6, function() -- today's gift comes after it
			if Hud.dailyReady() then
				Hud.offer("🎁 Today's gift is ready. Tap here!", "daily")
			end
		end)
	end or nil)
end

local invites -- nil until asked, then whether this player may send invites
local function friendRow(other)
	local power = other:GetAttribute("Level") or 1
	local item = row(`⚔ {other.DisplayName}`, `Level {power} · {other:GetAttribute("Beast") or "?"}`, nil, "Duel!", Kit.RED, function()
		Hud.open(nil)
		Hud.onSkill("duel", other.UserId)
	end)
	local add = Kit.button(item, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -138, 0.5, 0), Size = UDim2.fromOffset(92, 40) }, "+ Friend", Kit.BLUE)
	for _, label in item:GetChildren() do
		if label:IsA("TextLabel") then
			label.Size = UDim2.new(1, -300, 0, label.Size.Y.Offset)
		end
	end
	add.Activated:Connect(function()
		pcall(StarterGui.SetCore, StarterGui, "PromptSendFriendRequest", other)
	end)
	task.spawn(function() -- no need to offer it to friends
		local ok, already = pcall(player.IsFriendsWithAsync, player, other.UserId)
		if ok and already and add.Parent then
			add.Active = false
			Kit.dress(add, "Friends", Kit.GREY, true)
		end
	end)
end

-- a row with the weapon itself in the round seat
local function weaponRow(id, note, button, onPress, sure)
	local info = Combat.Weapons[id]
	local item = row(`⚔ {info.title}`, note, nil, button, Config.Tiers[Combat.Tiers[info.tier]].color, onPress, sure)
	for _, seat in item:GetChildren() do
		if seat:IsA("Frame") and seat.Size == UDim2.fromOffset(40, 40) then
			for _, icon in seat:GetChildren() do
				if icon:IsA("GuiObject") then
					icon:Destroy()
				end
			end
			weaponView(seat, id, { Size = UDim2.fromScale(1, 1) })
		end
	end
	return item
end
local function weaponNote(id)
	local info = Combat.Weapons[id]
	return `{Combat.Tiers[info.tier]} · +{math.round(Combat.weaponGain(id, Config.BiteEvery) * 100)}% damage · {Combat.Kinds[info.kind].text}`
end
local function bag(data)
	weaponRow(data.weapon, weaponNote(data.weapon), "In hand")
	for _, id in Combat.WeaponOrder do
		if data.weapons[id] and id ~= data.weapon then
			weaponRow(id, weaponNote(id), "Use", function()
				play("gear")
				Hud.onSkill("hold", id)
			end)
		end
	end
end

local PANELS = {
	smith = function(data)
		heading("⚔", "Brynn, the Weaponsmith")
		local income = Rules.base(data, Config)
		weaponRow(data.weapon, weaponNote(data.weapon), "In hand")
		local copies, worth = 0, 0
		for id, count in data.weapons do
			copies += count - 1
			worth += (count - 1) * Journey.weaponWorth(data.stage, Combat.Weapons[id].tier, income)
		end
		if copies > 0 then
			row(`💰 Sell all {copies} extra copies`, "Keeps one of each weapon", nil, `+{Journey.short(worth)}`, GREEN, function()
				play("upgrade")
				Hud.onShop("copies:all")
			end, true)
		end
		for _, id in Combat.WeaponOrder do
			local spare = Combat.spare(data, id)
			if spare > 0 then
				weaponRow(id, `{Combat.Tiers[Combat.Weapons[id].tier]} · {spare} to sell`, `+{Journey.short(Journey.weaponWorth(data.stage, Combat.Weapons[id].tier, income))}`, function()
					play("upgrade")
					Hud.onShop("sell:" .. id)
				end, true)
			end
		end
		reading("💎 For sale today", "New designs every day. Prices grow with you. God weapons are never sold: they only hide in chests.")
		for tier, id in Journey.weaponStock(today()) do
			local price = Journey.weaponPrice(data.stage, tier, income)
			weaponRow(id, weaponNote(id), `💰 {Journey.short(price)}`, data.coins >= price and function()
				Hud.onShop("buy:" .. id)
			end or nil, true)
		end
		local odds = {}
		for tier, percent in Combat.ChestOdds do
			table.insert(odds, `{Combat.Tiers[tier]} {percent}%`)
		end
		reading("🎁 Chances in a hidden chest", table.concat(odds, " · "))
	end,
	friends = function(data)
		heading("👥", "Play together")
		if invites == nil then
			invites = false
			task.spawn(function()
				local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
				invites = ok and can
				if invites and shown == "friends" then
					Hud.open("friends")
				end
			end)
		end
		row("👥 Invite friends", player:GetAttribute("WithFriend") and "A friend is here: +10% XP for both!" or "+10% XP while a friend plays with you", nil, invites and "Invite" or nil, GOLD, invites and function()
			play("swap")
			pcall(SocialService.PromptGameInvite, SocialService, player)
		end or nil)
		local others = 0
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("Beast") then
				others += 1
				friendRow(other)
			end
		end
		if others == 0 then
			row("🎯 Nobody else is here yet", "Invite a friend, then challenge them to a duel!")
		end
		row(`🏆 Duel wins: {data.wins}`, data.wins >= 5 and "The Champion Laurel is yours" or "Win 5 to earn the Champion Laurel hat", math.min(data.wins / 5, 1), nil, Kit.BLUE)
		reading("⚔ How duels work", "Both beasts are equally strong. Use your special move often. Red circle under you? Dodge or step out. Stay inside the ring!")
	end,
	thanks = function(data)
		heading("👍", "Having fun?")
		reading("👍 Like Critter Clash", "A like on the game's page helps new players find us. Thank you!")
		comebackRow(data)
		row("✅ Your progress is saved", "See you next time, or keep playing!", nil, "Play on", nil, function()
			Hud.open(nil)
		end)
	end,
	quests = function(data)
		local realm, zone = Journey.place(data.stage)
		local info = Journey.Zones[zone]
		local need = Journey.hunts(data.stage)
		heading("📜", `{(Journey.realm(realm))} · Stage {data.stage}`)
		local power, advised = Journey.power(data, Config), Journey.advised(data.stage)
		row(`⚔ Power {Journey.short(power)}  ·  Level {data.level}`, `This stage needs {Journey.short(advised)} power` .. (power < advised and ". Train or hunt more!" or ". You're ready!"), power / advised, nil, power < advised and Kit.RED or GREEN)
		row(data.hunts < need and `🎯 Hunt in {Zones.List[zone].title}` or `💀 Defeat {info.boss}`, data.hunts < need and `{data.hunts} of {need} wild beasts, then {info.boss}` or "It waits in the burning circle", data.hunts / need, "Show me", nil, function()
			Hud.open(nil)
			Hud.onGuide()
		end)
		trainRow(data)
		for _, quest in data.quests do
			local coins, xp = Journey.questReward(data.stage, quest.kind)
			row(`{quest.have >= quest.need and "✅" or "📜"} {Journey.questText(quest)}`, `{quest.have}/{quest.need}   reward 💰{Journey.short(coins)}  ⭐{Journey.short(xp)}`, quest.have / quest.need)
		end
		local finished = Journey.bountyDone(data, today())
		local have = (finished or data.bounty < Journey.BOUNTY) and data.bounty or 0
		row(`💀 Rook's daily bounty: defeat {Journey.BOUNTY}`, finished and "Done! A new one tomorrow" or `{have}/{Journey.BOUNTY}   reward a boss egg`, have / Journey.BOUNTY, nil, Kit.BLUE)
		local asleep, from = Journey.nextTier(data.stage, Config)
		row(`🍀 Luck x{Journey.luck(data.stage)} for Legendary and up`, Journey.awake(data.stage, "Epic", Config) and `An Epic or better is certain within {math.max(Journey.PITY - data.dry, 0) + 1} eggs` or "Every realm makes you luckier")
		if asleep then
			row(`🌙 {asleep} beasts are asleep`, `They can hatch for you from stage {from}`, (data.stage - 1) / (from - 1), nil, Config.Tiers[asleep].color)
		end
		reading("✨ Special forms", "Golden 1 in 100 (x2) · Void 1 in 1,000 (x4) · Prismatic 1 in 10,000 (x10)")
		row("🎁 Daily gifts", Hud.dailyReady() and "Today's gift is waiting" or "Come back tomorrow for the next", nil, "Open", nil, function()
			Hud.open("daily")
		end)
	end,
	train = function(data)
		heading("💪", "Fen, the Trainer")
		row(`⚔ Power {Journey.short(Journey.power(data, Config))}`, `Your stage needs {Journey.short(Journey.advised(data.stage))}`)
		trainRow(data)
	end,
	hero = function(data)
		local points = Combat.points(data)
		heading("⚔", `Level {data.level} hero`)
		row(`❤ {Combat.health(data)} health  ·  {Journey.short(Journey.power(data, Config))} power`, points > 0 and `{points} free upgrades to pick` or "Every level gives one free upgrade", nil, next(data.talents) and "Reset" or nil, points > 0 and GOLD or GREEN, next(data.talents) and function()
			Hud.onSkill("forget")
		end or nil, true)
		local move = Combat.Moves[data.equipped]
		local element = Combat.Elements[move.element]
		local index = table.find(Combat.Ring, move.element)
		local beats, loses = Combat.Ring[index % 5 + 1], Combat.Ring[(index - 2) % 5 + 1]
		row(`{element.icon} {move.name}  rank {Combat.rank(data.level)}`, `{move.text}. Strong against {Combat.Elements[beats].icon}, weak against {Combat.Elements[loses].icon}`, nil, nil, element.color)
		for _, id in Combat.TalentOrder do
			local info, have = Combat.Talents[id], data.talents[id] or 0
			row(`{info.icon} {info.title} {have}`, info.text .. " each", nil, have >= info.most and "Full" or points >= 5 and "+5" or "+1", nil, points > 0 and have < info.most and function()
				play("ready")
				Hud.onSkill("learn", points >= 5 and id .. "5" or id)
			end or nil)
		end
		bag(data)
		for _, id in Combat.GearOrder do
			local info, item = Combat.Gear[id], data.gear[id]
			if item then
				local tier = Combat.Tiers[item.tier]
				local full = item.plus >= Combat.plusMost(item.tier)
				local cost = Combat.forgeCost(item.plus)
				row(`{info.icon} {tier} {info.title} +{item.plus}`, `+{math.round((Combat.gearBonus(data, id) - 1) * 100)}% {info.text}`, nil, full and "Full" or `💰 {Journey.short(cost)}`, Config.Tiers[tier].color, not full and data.coins >= cost and function()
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
		reading("💎 Boss gear odds", table.concat(odds, " · "))
	end,
	shop = function(data)
		heading("💎", "Mira, the Trader")
		row("👑 Hats, trails and home themes", "Dress up your beast and your home", nil, "Try on", Kit.PINK, function()
			play("swap")
			Hud.open(nil)
			Chart.open(false)
	Wardrobe.open(true)
		end)
		local base = Rules.base(data, Config)
		local eggs = {}
		for _, item in Journey.Shop do
			local price = Journey.price(data.stage, item, base)
			local sold = item.daily and data.eggDay == today()
			local boost = item.kind and Journey.Boosts[item.kind]
			local left = item.kind and data.boosts[item.kind]
			if item.egg then
				table.insert(eggs, { `🥚 {item.title}: your chances`, table.concat(Journey.chances(data, item.egg, Config), " · ") })
			end
			row(boost and `{boost.icon} {boost.title}` or `🥚 {item.title}`, boost and `{item.minutes} minutes` .. (left and `, {left // 60 + 1} left now` or "") or `{item.note}. Chances are listed below`, nil, sold and "Tomorrow" or `💰 {Journey.short(price)}`, nil, data.coins >= price and not sold and function()
				Hud.onShop(item.id)
			end or nil, true)
		end
		for _, egg in eggs do
			reading(egg[1], egg[2])
		end
	end,
	daily = function(data)
		heading("🎁", "Daily gifts")
		local away = player:GetAttribute("AwayCoins")
		if away then
			heading("🎁", "Welcome back!")
			local gone = math.min(player:GetAttribute("AwayTime"), Journey.AWAY_MOST) // 60
			row(`💰 Your beasts earned {Journey.short(away)}`, `while you were away ({gone >= 60 and `{gone // 60} h {gone % 60} min` or `{gone} min`}, up to 4 h)`, nil, nil, GREEN)
		end
		local taken = data.dailyDay >= today()
		row(taken and "🎁 Next gift tomorrow" or "🎁 Today's gift is ready", "Come back every day: day 7 is a boss egg!", nil, taken and "Tomorrow" or "Claim!", GOLD, not taken and function()
			play("hatch")
			Hud.open(nil)
			Hud.onShop("daily")
		end or nil)
		week(data, taken)
		comebackRow(data)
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
		Chart.open(false)
		fill()
		list.CanvasPosition = Vector2.zero
		pop(panel)
	end
end
friendsButton.Activated:Connect(function()
	play("swap")
	Hud.open(shown ~= "friends" and "friends" or nil)
end)
heroButton.Activated:Connect(function()
	play("swap")
	Hud.open(shown ~= "hero" and "hero" or nil)
end)
panelClose.Activated:Connect(function()
	Hud.open(nil)
end)
function Hud.map(on)
	local open = on ~= false
	Hud.open(nil)
	toggleBook(false)
	Wardrobe.open(false)
	Chart.open(open)
end
mapButton.Activated:Connect(function()
	play("swap")
	Hud.map(not Chart.isOpen())
end)
goal.Activated:Connect(function()
	play("swap")
	Hud.open(shown ~= "quests" and "quests" or nil)
end)

function Hud.isOpen()
	return shown ~= nil or book.Visible or Wardrobe.isOpen() or Chart.isOpen() or reveal ~= nil and reveal.Parent ~= nil
end

function Hud.dailyReady()
	return latest ~= nil and latest.dailyDay < today()
end

function Hud.showJourney(data)
	latest, stamp = data, os.clock()
	goal.Visible = data.step >= 4 and not player:GetAttribute("Duel")
	heroButton.Visible, friendsButton.Visible, mapButton.Visible = data.step >= 4, data.step >= 4, data.step >= 4
	local points = Combat.points(data)
	heroDot.Parent.Visible = points > 0
	heroDot.Text = points > 9 and "9+" or tostring(points)
	local _, zone = Journey.place(data.stage)
	local need = Journey.hunts(data.stage)
	goalTitle.Text = `Stage {data.stage} · {Zones.List[zone].title}`
	goalText.Text = data.hunts < need and `Hunt wild beasts {data.hunts}/{need}` or `Defeat {Journey.Zones[zone].boss}!`
	levelText.Text = tostring(data.level)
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
			local line = { { Journey.isNight(workspace:GetServerTimeNow()) and "🌙" or "☀", "" } }
			local passed = os.clock() - stamp
			for kind, info in Journey.Boosts do
				local left = (latest.boosts[kind] or 0) - passed
				if left > 0 then
					table.insert(line, { info.icon, `x2 {clock(left)}` })
				end
			end
			local ends = ReplicatedStorage:GetAttribute("EventEnds")
			if ReplicatedStorage:GetAttribute("Event") and ends and latest.stage >= 2 then
				table.insert(line, { "✨", `{ReplicatedStorage:GetAttribute("EventTitle")} {clock(math.max(ends - workspace:GetServerTimeNow(), 0))}` })
			end
			showChips(line)
		end
	end
end)

-- Roblox's own jump button, dressed like the rest
function Hud.dressJump(jump)
	if jump:FindFirstChild("Ring") then
		return
	end
	jump.ImageTransparency = 1
	local _, _, note = Kit.jewel(jump, rgb(120, 225, 150), "⬆")
	note.Text = "JUMP"
	Kit.press(jump)
	-- small, above the attack button; Roblox puts it back whenever the screen changes
	local function fit()
		local small = math.min(camera.ViewportSize.X, camera.ViewportSize.Y) <= 500
		local size = small and 52 or 74
		local at = small and UDim2.new(1, -44 - size / 2, 1, -152 - size / 2) or UDim2.new(1, -78 - size / 2, 1, -222 - size / 2)
		if jump.Position ~= at or jump.Size ~= UDim2.fromOffset(size, size) then
			jump.Size, jump.Position = UDim2.fromOffset(size, size), at
		end
	end
	fit()
	jump:GetPropertyChangedSignal("Position"):Connect(fit)
	jump:GetPropertyChangedSignal("Size"):Connect(fit)
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end

-- attack in the corner under the thumb, the others around it, whatever the screen
local function layout()
	local size = camera.ViewportSize
	-- on a phone the words sit under the doors, left of the jump button, the combo left of the special
	local small = math.min(size.X, size.Y) <= 500
	callout.Position, callout.Size = small and UDim2.new(1, -106, 0, 124) or UDim2.new(1, -78, 0.4, -31), UDim2.fromOffset(210, small and 17 or 20)
	comboText.Position = small and UDim2.new(1, -188, 0, 158) or UDim2.new(1, -78, 0.4, 0)
	comboNote.Position = small and UDim2.new(1, -188, 0, 184) or UDim2.new(1, -78, 0.4, 30)
	if not UserInputService.TouchEnabled then
		power.Position, attack.Position = UDim2.new(0.5, -45, 1, -60), UDim2.new(0.5, 46, 1, -66)
		special.Position, dodge.Position = UDim2.new(0.5, 138, 1, -60), UDim2.new(0.5, -126, 1, -60)
	elseif math.min(size.X, size.Y) <= 500 then
		power.Position, attack.Position = UDim2.new(1, -240, 1, -54), UDim2.new(1, -66, 1, -66)
		special.Position, dodge.Position = UDim2.new(1, -135, 1, -137), UDim2.new(1, -160, 1, -50)
	else
		power.Position, attack.Position = UDim2.new(1, -306, 1, -108), UDim2.new(1, -110, 1, -116)
		special.Position, dodge.Position = UDim2.new(1, -184, 1, -208), UDim2.new(1, -218, 1, -98)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(layout)
layout()
GuiService.AutoSelectGuiEnabled = false

local playerGui = player:WaitForChild("PlayerGui")
gui.Parent = playerGui
playerGui.DescendantAdded:Connect(function(item)
	if item.Name == "JumpButton" and item:IsA("ImageButton") then
		task.defer(Hud.dressJump, item)
	end
end)
for _, item in playerGui:GetDescendants() do
	if item.Name == "JumpButton" and item:IsA("ImageButton") then
		Hud.dressJump(item)
	end
end
return Hud
