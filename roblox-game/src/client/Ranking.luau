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
local GROW = 0.85 -- podium beasts are a little smaller, so their player has room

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

-- podium: each winner in person, with a marker beside them that Beasts turns into the living beast
local places = {}
for i, spot in { { 0, 6 }, { 10.4, 4 }, { -10.4, 2.8 } } do
	local cf = World.Podium * CFrame.new(spot[1], spot[2], 0)
	-- winners choose their beast here (the prompt shows only to the one who stands on it)
	local sign = Build.part(workspace, Vector3.one, cf * CFrame.new(0, 2 - spot[2], -5.4), Color3.new(), { transparency = 1, solid = false, shadow = false, name = "PodiumSign" })
	places[i] = { cf = cf, sign = sign }
end

local KEEP = { "BasePart", "Accessory", "Clothing", "ShirtGraphic", "BodyColors", "CharacterMesh", "Humanoid" }
-- a still copy of someone's avatar, breathing on the spot; nil while it isn't there yet
local function statue(player, cf)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.Health <= 0 or not character:FindFirstChild("Head") or not player:HasAppearanceLoaded() then
		return nil
	end
	local could = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = could
	if not copy then
		return nil
	end
	copy.Name = "WinnerAvatar"
	for _, item in copy:GetChildren() do
		local keep = false
		for _, class in KEEP do
			keep = keep or item:IsA(class)
		end
		if not keep then
			item:Destroy()
		end
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Sound") or item:IsA("ForceField") or item:IsA("BillboardGui") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CanCollide, item.CanTouch, item.CanQuery, item.Massless, item.Anchored = false, false, false, true, item.Name == "HumanoidRootPart"
		end
	end
	local body, base = copy:FindFirstChildOfClass("Humanoid"), copy.HumanoidRootPart
	body.EvaluateStateMachine = false
	body.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	body.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local feet = body.RigType == Enum.HumanoidRigType.R6 and 3 or body.HipHeight + base.Size.Y / 2
	copy:PivotTo(cf * CFrame.new(0, feet, 0))
	copy.Parent = workspace
	-- the same way of standing as the real one
	local animate = character:FindFirstChild("Animate")
	local idle = animate and animate:FindFirstChild("idle")
	idle = idle and idle:FindFirstChildOfClass("Animation")
	if idle then
		pcall(function()
			local track = (body:FindFirstChildOfClass("Animator") or Instance.new("Animator", body)):LoadAnimation(idle)
			track.Looped = true
			track:Play(0)
		end)
	end
	return copy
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
			-- the winner in front on one side, the beast behind on the other
			local marker = Build.part(workspace, Vector3.one, place.cf * CFrame.new(-1.7, 0, 1.2) * CFrame.Angles(0, -0.12, 0), info.color, { transparency = 1, solid = false, shadow = false, name = "Winner" })
			marker:SetAttribute("Beast", entry.beast)
			marker:SetAttribute("Grow", GROW)
			marker:SetAttribute("Form", entry.form)
			marker:SetAttribute("Hat", entry.hat)
			place.label = Build.label(marker, "", 7.4, MEDALS[i])
			place.label.Parent.StudsOffsetWorldSpace = Vector3.new(0, 7.4, 0)
			place.label.Parent.Size = UDim2.new(11, 40, 2.4, 10)
			place.label.Parent.MaxDistance = 170
			marker:AddTag("Critter")
			place.marker = marker
		end
	end
	-- the avatar is copied once per winner, and again when they come back in a new body
	local who = entry and entry.player
	if place.who ~= who or place.body and who and who.Character and place.from ~= who.Character then
		local fresh = who and statue(who, place.cf * CFrame.new(2.7, 0, -2.3) * CFrame.Angles(0, 0.12, 0))
		if fresh or place.who ~= who then
			if place.body then
				place.body:Destroy()
			end
			place.body = fresh
			place.who = fresh and who or nil
			place.from = fresh and who.Character or nil
		end
	end
	if entry then
		place.label.Text = `#{i} {entry.player.DisplayName}\n{entry.beast} Lv.{entry.level}  ·  {short(entry.score)}`
	end
	place.sign:SetAttribute("Mine", who == Players.LocalPlayer)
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

return { update = update, places = places }
