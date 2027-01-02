-- The map window: where you are, every camp, boss and sight, and travel between the camps you know.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local World = require(Shared.World)
local Zones = require(Shared.Zones)
local Kit = require(script.Parent.Kit)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local make, round, text, title = Kit.make, Kit.round, Kit.text, Kit.title
local CENTER, LEFT, GOLD, GREY = Kit.CENTER, Enum.TextXAlignment.Left, Kit.GOLD, Kit.GREY

-- the square of land the picture shows (tools/make_map.py)
local X0, Z0, WIDE, DEEP = -704, -1376, 1408, 1600
local function place(x, z)
	return UDim2.fromScale(math.clamp((x - X0) / WIDE, 0.01, 0.99), math.clamp((z - Z0) / DEEP, 0.01, 0.99))
end

-- onTravel(name) moves the player, onGuide(name) shows the way there
return function(gui, onTravel, onGuide)
	local Chart = {}
	local frame, heading, picture, shut = Kit.window(gui, Vector2.new(720, 560))
	frame.Size = UDim2.fromScale(0.9, 0.9)
	heading.Text = "Map"
	Kit.setIcon(picture, "🗺")

	local sheet = round(make("ImageLabel", frame, { Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 1, -66), BackgroundColor3 = rgb(40, 104, 150), Image = Config.Textures.WorldMap, BorderSizePixel = 0 }), UDim.new(0, 10))
	make("UIAspectRatioConstraint", sheet, { AspectRatio = WIDE / DEEP })
	Kit.trim(sheet, GOLD, 2.5)

	-- right of the map: what you tapped
	local side = make("Frame", frame, { BackgroundTransparency = 1 })
	local names = {}
	local function layout()
		for _, label in names do -- too small to read on a phone; tapping a camp names it
			label.Visible = sheet.AbsoluteSize.Y > 330
		end
		local width = sheet.AbsoluteSize.X
		side.Position, side.Size = UDim2.fromOffset(width + 26, 54), UDim2.new(1, -width - 40, 1, -66)
	end
	sheet:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	local name = title(side, { Size = UDim2.new(1, 0, 0, 25), TextXAlignment = LEFT, TextColor3 = rgb(255, 226, 140), Text = "" }, 2)
	local lines = {}
	for i = 1, 4 do
		local row = make("Frame", side, { Position = UDim2.fromOffset(0, 6 + i * 31), Size = UDim2.new(1, 0, 0, 27), BackgroundTransparency = 1 })
		lines[i] = { icon = Kit.icon(row, nil, { Size = UDim2.fromOffset(27, 27) }), label = text(row, { Position = UDim2.fromOffset(33, 5), Size = UDim2.new(1, -33, 0, 17), TextXAlignment = LEFT, Text = "" }) }
	end
	local go = Kit.button(side, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(0.5, -4, 0, 42) }, "Travel", Kit.GREEN)
	local show = Kit.button(side, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 4, 1, 0), Size = UDim2.new(0.5, -4, 0, 42) }, "Show the way", Kit.BLUE)

	local data, chosen
	local pins = {}
	local function pin(id, x, z, symbol, size, tap)
		local b = make("Frame", sheet, { AnchorPoint = CENTER, Position = place(x, z), Size = UDim2.fromOffset(size, size), BackgroundColor3 = Kit.NIGHT, BorderSizePixel = 0, ZIndex = tap and 4 or 3 })
		round(b, Kit.ROUND)
		local ring = Kit.outline(b, GOLD, tap and 2.5 or 1.5)
		local image = Kit.icon(b, symbol, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), ZIndex = 2 })
		if tap then
			-- the finger may land a little beside it
			make("TextButton", b, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "", Name = "Tap", ZIndex = 3 }).Activated:Connect(function()
				play("swap")
				chosen = id
				Chart.refresh()
			end)
		end
		pins[id] = { frame = b, ring = ring, image = image }
	end
	for zone, camp in Zones.Camps do
		local arena, sight = Journey.Zones[zone].arena, Zones.Sights[zone]
		pin(zone .. "Boss", arena.X, arena.Z, "💀", 20)
		pin(zone .. "Sight", sight.x, sight.z, "✨", 20)
		pin(zone, camp.x, camp.z, "⛺", 27, true)
	end
	pin("Town", 0, 0, "🏠", 27, true)
	-- names straight on the map, in the quiet part of each area
	for zone, spot in { Meadow = { -110, -350 }, Blossom = { -440, -395 }, Marsh = { 480, -70 }, Frost = { -400, -850 }, Hollow = { 20, -905 }, Canyon = { 440, -470 }, Ember = { -380, -1290 }, Moor = { 300, -1290 } } do
		names[zone] = title(sheet, { AnchorPoint = CENTER, Position = place(spot[1], spot[2]), Size = UDim2.fromScale(0.34, 0.032), Text = Zones.List[zone].title, ZIndex = 2 }, 1.5)
	end
	local me = make("Frame", sheet, { AnchorPoint = CENTER, Size = UDim2.fromOffset(18, 18), BackgroundColor3 = rgb(90, 255, 130), BorderSizePixel = 0, ZIndex = 6 })
	round(me, Kit.ROUND)
	Kit.outline(me, Kit.INK, 2.5)
	local nose = make("Frame", me, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(9, 9), Rotation = 45, BackgroundColor3 = rgb(90, 255, 130), BorderSizePixel = 0, ZIndex = 0 })
	Kit.outline(nose, Kit.INK, 2)
	local others = {} -- a small dot for everyone else

	local function rootOf(who)
		local character = who.Character
		return character and character:FindFirstChild("HumanoidRootPart")
	end
	local function here()
		local root = rootOf(player)
		if not root then
			return nil
		end
		local p = root.Position
		return p.Z > World.Border and "Town" or Zones.campAt(p.X, p.Z)
	end

	function Chart.refresh()
		if not data then
			return
		end
		local _, goal = Journey.place(data.stage)
		chosen = chosen or goal
		for zone in Zones.Camps do
			local known = Journey.knows(data, zone)
			local p = pins[zone]
			Kit.setIcon(p.image, known and "⛺" or "🔒")
			p.frame.BackgroundColor3 = known and Kit.deep(World.Glow[zone]) or Kit.NIGHT
			p.ring.Color = chosen == zone and Kit.PAPER or known and World.Glow[zone] or GREY
			p.ring.Thickness = chosen == zone and 4 or 2.5
			local sight = pins[zone .. "Sight"]
			sight.frame.Visible = data.found[zone .. "Sight"] == true
			pins[zone .. "Boss"].ring.Color = zone == goal and Kit.RED or GREY
			pins[zone .. "Boss"].image.ImageTransparency = zone == goal and 0 or 0.35
		end
		pins.Town.ring.Color = chosen == "Town" and Kit.PAPER or GOLD
		pins.Town.ring.Thickness = chosen == "Town" and 4 or 2.5

		local found, all = 0, 0
		for zone in Zones.Camps do
			for _, id in { zone, zone .. "Sight" } do
				all += 1
				found += data.found[id] and 1 or 0
			end
		end
		local function say(i, symbol, words, color)
			Kit.setIcon(lines[i].icon, symbol)
			lines[i].label.Text = words or ""
			lines[i].label.TextColor3 = color or Kit.PAPER
		end
		local at = here()
		if chosen == "Town" then
			name.Text = "Hometown"
			say(1, "🏠", "Your home, shops and duels")
			say(2, "🥚", "Eggs are safe here")
			say(3, "✨", `Places found: {found} of {all}`)
			say(4, nil)
			Kit.dress(go, at == "Town" and "You are here" or "Go home", at == "Town" and GREY or Kit.GREEN, at == "Town")
			show.Visible = false
			return
		end
		local zone, info = Zones.List[chosen], Journey.Zones[chosen]
		name.Text = zone.title
		local stage = Journey.stageIn(data.stage, chosen)
		say(1, "💀", chosen == goal and `{info.boss}: your next boss` or `{info.boss}, stage {stage}`, chosen == goal and rgb(255, 190, 120) or nil)
		local nest = (chosen == "Ember" or chosen == "Moor") and Config.Eggs.Tower or (chosen == "Meadow" or chosen == "Blossom" or chosen == "Marsh") and Config.Eggs.Meadow or Config.Eggs.Cave
		say(2, "🥚", `{nest.name}s` .. (data.stage < nest.from and `, from stage {nest.from}` or ""))
		say(3, "✨", data.found[chosen .. "Sight"] and Zones.Sights[chosen].title or "A hidden sight to find", not data.found[chosen .. "Sight"] and Kit.MUTED or nil)
		local known = Journey.knows(data, chosen)
		local words, ready = `Travel to {Zones.Camps[chosen].title}`, true
		if not known then
			words, ready = "🔒 Walk there once", false
		elseif at == chosen then
			words, ready = "You are here", false
		elseif not at then
			words, ready = "From a camp or town", false
		end
		say(4, "⛺", known and "Camp: safe, and sends eggs home" or "Find its camp to travel here")
		Kit.dress(go, words, ready and Kit.GREEN or GREY, not ready)
		go:SetAttribute("Ready", ready)
		show.Visible = at ~= chosen
	end

	go.Activated:Connect(function()
		if chosen == "Town" and here() ~= "Town" or chosen ~= "Town" and go:GetAttribute("Ready") then
			Chart.open(false)
			onTravel(chosen)
		end
	end)
	show.Activated:Connect(function()
		play("swap")
		Chart.open(false)
		onGuide(chosen)
	end)
	shut.Activated:Connect(function()
		Chart.open(false)
	end)

	function Chart.open(on)
		if on and not frame.Visible then
			chosen = nil
			frame.Visible = true
			layout()
			Chart.refresh()
			Kit.pop(frame)
		elseif not on then
			frame.Visible = false
		end
	end
	function Chart.isOpen()
		return frame.Visible
	end
	function Chart.update(newData)
		data = newData
		if frame.Visible then
			Chart.refresh()
		end
	end

	local stood
	RunService.Heartbeat:Connect(function()
		if not frame.Visible or not data then
			return
		end
		local root = rootOf(player)
		if root then
			me.Position = place(root.Position.X, root.Position.Z)
			local look = root.CFrame.LookVector
			me.Rotation = math.deg(math.atan2(look.X, -look.Z))
		end
		for _, other in Players:GetPlayers() do
			local spot = other ~= player and not other:GetAttribute("Invisible") and rootOf(other)
			if spot and not others[other] then
				others[other] = round(make("Frame", sheet, { AnchorPoint = CENTER, Size = UDim2.fromOffset(11, 11), BackgroundColor3 = rgb(110, 190, 255), BorderSizePixel = 0, ZIndex = 5 }), Kit.ROUND)
				Kit.outline(others[other], Kit.INK, 2)
			end
			if others[other] then
				others[other].Visible = spot and true or false
				if spot then
					others[other].Position = place(spot.Position.X, spot.Position.Z)
				end
			end
		end
		for other, dot in others do
			if not other.Parent then
				dot:Destroy()
				others[other] = nil
			end
		end
		-- the next boss pulses
		local _, goal = Journey.place(data.stage)
		local size = 22 + math.sin(os.clock() * 5) * 4
		for zone in Zones.Camps do
			pins[zone .. "Boss"].frame.Size = UDim2.fromOffset(zone == goal and size or 16, zone == goal and size or 16)
		end
		local now = here()
		if now ~= stood then
			stood = now
			Chart.refresh()
		end
	end)
	return Chart
end
