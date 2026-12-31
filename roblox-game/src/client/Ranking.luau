-- The live ranking board and the podium with the top three players' best beasts.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Config = require(Shared.Config)
local Rules = require(Shared.Rules)
local Journey = require(Shared.Journey)
local World = require(Shared.World)

local rgb = Color3.fromRGB
local MEDALS = { rgb(255, 208, 70), rgb(215, 225, 240), rgb(225, 145, 85) }
local ROWS = 10

local short = Journey.short

local function text(parent, x, width, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = rgb(245, 245, 255)
	t.Position = UDim2.fromScale(x, 0.14)
	t.Size = UDim2.fromScale(width, 0.72)
	t.TextXAlignment = Enum.TextXAlignment.Left
	for key, value in props or {} do
		t[key] = value
	end
	t.Parent = parent
	return t
end

-- the screen has the same list on both sides
local boards = {}
local function addScreen(screen)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.Brightness = 1.4
		gui.MaxDistance = 260
		text(gui, 0.05, 0.6, { Font = Enum.Font.LuckiestGuy, Text = "TOP PLAYERS", Position = UDim2.fromScale(0.05, 0.03), Size = UDim2.fromScale(0.6, 0.11), TextColor3 = MEDALS[1] })
		text(gui, 0.7, 0.25, { Text = "● LIVE", Position = UDim2.fromScale(0.7, 0.045), Size = UDim2.fromScale(0.25, 0.08), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = rgb(255, 90, 90) })
		local rows = {}
		for i = 1, ROWS do
			local row = Instance.new("Frame")
			row.Position = UDim2.fromScale(0.03, 0.155 + (i - 1) * 0.0825)
			row.Size = UDim2.fromScale(0.94, 0.076)
			row.BackgroundColor3 = MEDALS[i] and MEDALS[i]:Lerp(rgb(24, 22, 38), 0.7) or rgb(44, 42, 66)
			row.BorderSizePixel = 0
			row.Visible = false
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.25, 0)
			corner.Parent = row
			local face_ = Instance.new("ImageLabel")
			face_.BackgroundTransparency = 1
			face_.Position = UDim2.fromScale(0.075, 0.05)
			face_.Size = UDim2.fromScale(0.04, 0.9)
			face_.ScaleType = Enum.ScaleType.Fit
			face_.Parent = row
			rows[i] = {
				frame = row,
				face = face_,
				place = text(row, 0.015, 0.05, { Text = tostring(i), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = MEDALS[i] or rgb(200, 200, 220) }),
				name = text(row, 0.13, 0.32),
				beast = text(row, 0.47, 0.31),
				score = text(row, 0.79, 0.19, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = rgb(255, 225, 120) }),
			}
			row.Parent = gui
		end
		gui.Parent = screen
		table.insert(boards, rows)
	end
end
CollectionService:GetInstanceAddedSignal("Ranking"):Connect(addScreen)
for _, screen in CollectionService:GetTagged("Ranking") do
	addScreen(screen)
end

-- podium: a marker per place, which Beasts turns into the living beast
local places = {}
for i, spot in { { 0, 6 }, { 10.4, 4 }, { -10.4, 2.8 } } do
	places[i] = { cf = World.Podium * CFrame.new(spot[1], spot[2], 0) }
end

local function showPlace(place, i, entry)
	local key = entry and `{entry.player.UserId} {entry.beast} {entry.form} {entry.hat}`
	if place.key ~= key then
		place.key = key
		if place.marker then
			place.marker:Destroy()
			place.marker = nil
		end
		if entry then
			local info = Config.Creatures[entry.beast]
			local marker = Build.part(workspace, Vector3.one, place.cf, info.color, { transparency = 1, solid = false, shadow = false, name = "Winner" })
			marker:SetAttribute("Beast", entry.beast)
			marker:SetAttribute("Grow", 1)
			marker:SetAttribute("Form", entry.form)
			marker:SetAttribute("Hat", entry.hat)
			place.label = Build.label(marker, "", 4 + 5.2 * info.scale ^ 2, MEDALS[i])
			place.label.Parent.Size = UDim2.new(11, 40, 2.4, 10)
			place.label.Parent.MaxDistance = 170
			marker:AddTag("Critter")
			place.marker = marker
		end
	end
	if entry then
		place.label.Text = `#{i} {entry.player.DisplayName}\n{entry.beast} Lv.{entry.level}  ·  {short(entry.score)}`
	end
end

local function update()
	local list = {}
	for _, player in Players:GetPlayers() do
		local beast = player:GetAttribute("Best")
		if beast then
			table.insert(list, { player = player, beast = beast, level = player:GetAttribute("BestLevel") or 1, score = player:GetAttribute("Score") or 0, stage = player:GetAttribute("Stage") or 1, form = player:GetAttribute("BestForm") or 1, hat = player:GetAttribute("Hat"), order = player:GetAttribute("Order") or 0 })
		end
	end
	list = Rules.ranking(list)
	for _, rows in boards do
		for i, row in rows do
			local entry = list[i]
			row.frame.Visible = entry ~= nil
			if entry then
				local tier = Config.Creatures[entry.beast].tier
				row.name.Text = `{entry.player.DisplayName} · Stage {entry.stage}`
				row.beast.Text = `{entry.beast} Lv.{entry.level}`
				row.beast.TextColor3 = Config.Tiers[tier].color
				row.score.Text = short(entry.score)
				row.face.Image = `rbxthumb://type=AvatarHeadShot&id={entry.player.UserId}&w=48&h=48`
			end
		end
	end
	for i, place in places do
		showPlace(place, i, list[i])
	end
end

task.spawn(function()
	while true do
		update()
		task.wait(1)
	end
end)

return { update = update }
