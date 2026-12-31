-- The Style window: try hats and trails on your own beast and themes on your home, wear what
-- you own, see how to earn the rest, or buy a pack.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require(ReplicatedStorage.Shared.Build)
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Beasts = require(script.Parent.Beasts)
local play = require(script.Parent.Sounds)

local rgb = Color3.fromRGB
local INK, PAPER, YELLOW, GREEN, GREY = rgb(38, 42, 66), rgb(255, 252, 244), rgb(255, 208, 70), rgb(92, 200, 105), rgb(200, 196, 190)
local CENTER = Vector2.new(0.5, 0.5)
local ROBUX = utf8.char(0xE002)
local TABS = { { "hat", "Hats" }, { "trail", "Trails" }, { "home", "Home" } }

-- kit: the Hud's own drawing helpers; onWear(id) asks the server
return function(gui, kit, onWear)
	local make, round, outline, text = kit.make, kit.round, kit.outline, kit.text
	local Wardrobe = {}
	local data, packs = nil, {}
	local tab, chosen = "hat", nil
	local cards, stage, prices = {}, nil, {}

	local frame = round(make("Frame", gui, { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.8), BackgroundColor3 = PAPER, Visible = false, Active = true }), UDim.new(0, 18))
	make("UISizeConstraint", frame, { MaxSize = Vector2.new(640, 420) })
	outline(frame, INK, 4)
	local close = round(make("TextButton", frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(40, 34), BackgroundColor3 = rgb(255, 110, 100), Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = PAPER, Text = "X" }))

	-- left: the look on your beast or home
	local mirror = round(make("Frame", frame, { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(0.36, -12, 1, -20), BackgroundColor3 = rgb(222, 232, 250), ClipsDescendants = true }), UDim.new(0, 14))
	make("UIGradient", mirror, { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(196, 204, 236)) })
	local sparks = make("Frame", mirror, { Size = UDim2.new(1, 0, 1, -82), BackgroundTransparency = 1 })
	local showing = make("Frame", mirror, { Size = UDim2.new(1, 0, 1, -82), BackgroundTransparency = 1, ZIndex = 2 })
	local title = text(mirror, { Position = UDim2.new(0, 8, 1, -82), Size = UDim2.new(1, -16, 0, 20), Text = "", ZIndex = 3 })
	local note = text(mirror, { Position = UDim2.new(0, 8, 1, -61), Size = UDim2.new(1, -16, 0, 14), Text = "", TextColor3 = rgb(85, 90, 118), ZIndex = 3 })
	local act = round(make("TextButton", mirror, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -16, 0, 36), BackgroundColor3 = GREEN, Font = Enum.Font.FredokaOne, TextSize = 18, TextColor3 = PAPER, Text = "", ZIndex = 3 }))

	-- right: tabs and cards
	local buttons = {}
	for i, info in TABS do
		local b = round(make("TextButton", frame, { Position = UDim2.new(0.36, 8 + (i - 1) * 84, 0, 10), Size = UDim2.fromOffset(78, 32), Font = Enum.Font.FredokaOne, TextSize = 17, TextColor3 = INK, Text = info[2] }), UDim.new(1, 0))
		buttons[info[1]] = b
	end
	local grid = make("ScrollingFrame", frame, { Position = UDim2.new(0.36, 4, 0, 50), Size = UDim2.new(0.64, -14, 1, -58), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y })
	make("UIGridLayout", grid, { CellSize = UDim2.new(1 / 3, -9, 0, 106), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", grid, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) })

	local function viewport(parent, props)
		local view = make("ViewportFrame", parent, { BackgroundTransparency = 1, Ambient = rgb(190, 190, 200), LightColor = rgb(255, 250, 235), LightDirection = Vector3.new(0.4, -1, 0.8) })
		for key, value in props do
			view[key] = value
		end
		view.CurrentCamera = make("Camera", view, { FieldOfView = 35 })
		return view
	end

	-- a small model of a home in this theme; without one, as it is now
	local function diorama(id, view, whole)
		local theme = Style.Items[id]
		local m = make("Model", view, {})
		Build.part(m, Vector3.new(46, 1, 46), CFrame.new(0, -0.2, 0), theme.trim)
		Build.part(m, Vector3.new(43, 1, 43), CFrame.new(0, 0, 0), theme.floor, { material = theme.material })
		Build.part(m, Vector3.new(6, 1, 30), CFrame.new(0, 0.1, -7), rgb(236, 212, 158))
		Build.home(id, CFrame.new(), m)
		Build.house(whole and data and math.min(data.house, #Config.Houses) or 3, CFrame.new(0, 0.4, 13.5), theme.roof, m)
	end

	local function look(view, middle, distance, turn, high)
		view.CurrentCamera.CFrame = CFrame.lookAt(middle + Vector3.new(math.sin(turn), high, -math.cos(turn)).Unit * distance, middle)
	end

	local function showStage()
		showing:ClearAllChildren()
		sparks:ClearAllChildren()
		stage = nil
		if not data or not chosen then
			return
		end
		local view = viewport(showing, { Size = UDim2.fromScale(1, 1) })
		if tab == "home" then
			diorama(chosen, view, true)
			stage = { view = view, middle = Vector3.new(0, 3, 0), distance = 98, high = 0.62 }
			return
		end
		local worn = Style.worn(data, packs)
		local rig = Beasts.new(data.equipped, 1, view, data.forms[data.equipped], { hat = tab == "hat" and chosen or worn.hat })
		Beasts.place(rig, CFrame.new(0, -1.6, 0), true)
		local box, size = rig.model:GetBoundingBox()
		stage = { view = view, rig = rig, middle = box.Position, distance = math.max(size.Y, size.X * 0.8, size.Z * 0.7) * 2.1, high = 0.14 }
		local item = Style.Items[chosen]
		if tab == "trail" then
			stage.sparks = {}
			for i = 1, 14 do
				local color = item.colors[(i - 1) % #item.colors + 1]
				local dot = make(item.dust and "ImageLabel" or "Frame", sparks, { AnchorPoint = CENTER, BackgroundColor3 = color, BackgroundTransparency = item.dust and 1 or 0.2 })
				if item.dust then
					dot.Image = Config.Textures[item.dust] or "rbxasset://textures/particles/sparkles_main.dds"
					dot.ImageColor3 = color
				else
					round(dot, UDim.new(1, 0))
				end
				table.insert(stage.sparks, dot)
			end
		end
	end

	local function priceOf(pack)
		local id = Config.Passes[pack] or 0
		if prices[pack] == nil and id > 0 then
			prices[pack] = false
			task.spawn(function()
				local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.GamePass)
				prices[pack] = ok and info and info.PriceInRobux or nil
				if ok and frame.Visible then
					Wardrobe.refresh()
				end
			end)
		end
		return prices[pack] and `{ROBUX} {prices[pack]}` or ""
	end

	function Wardrobe.refresh()
		if not data or not frame.Visible then
			return
		end
		local worn = Style.worn(data, packs)
		for id, card in cards do
			local item = Style.Items[id]
			local mine = Style.owns(id, data, packs)
			local on = worn[tab] == id
			card.ring.Color = id == chosen and YELLOW or on and GREEN or INK
			card.ring.Thickness = (id == chosen or on) and 4 or 2
			card.note.Text = on and "WEARING" or mine and "Yours" or item.pack and Style.Packs[item.pack].title or "🔒 " .. item.how
			card.note.TextColor3 = (on or mine) and rgb(50, 140, 70) or rgb(95, 100, 125)
		end
		local item = Style.Items[chosen]
		if not item then
			return
		end
		local mine = Style.owns(chosen, data, packs)
		title.Text = item.title
		act.AutoButtonColor = true
		act.BackgroundColor3 = GREEN
		if mine then
			note.Text = "Looks only, never strength"
			act.Text = worn[tab] == chosen and (tab == "home" and "Use the normal home" or "Take off") or tab == "home" and "Use this home" or "Wear"
			act.BackgroundColor3 = worn[tab] == chosen and rgb(255, 150, 90) or GREEN
		elseif item.pack then
			note.Text = Style.Packs[item.pack].text
			act.Text = `Get {Style.Packs[item.pack].title}  {priceOf(item.pack)}`
		else
			note.Text = "Free: earn it by playing"
			act.Text = item.how
			act.BackgroundColor3 = GREY
			act.AutoButtonColor = false
		end
	end

	local function showTab(kind)
		tab = kind
		for name, b in buttons do
			b.BackgroundColor3 = name == kind and YELLOW or rgb(232, 226, 214)
		end
		for _, card in cards do
			card.frame:Destroy()
		end
		cards = {}
		local ids = Style.list(kind, Config.Passes, packs)
		chosen = Style.worn(data, packs)[kind] or ids[1]
		for i, id in ids do
			local item = Style.Items[id]
			local card = round(make("TextButton", grid, { Text = "", BackgroundColor3 = item.pack and rgb(255, 240, 205) or rgb(226, 240, 226), LayoutOrder = i }))
			local ring = outline(card, INK, 2)
			if kind == "trail" then
				for j, color in item.colors do
					local w = 0.8 / #item.colors
					round(make("Frame", card, { Position = UDim2.new(0.1 + (j - 1) * w, 0, 0, 26), Size = UDim2.new(w, 2, 0, 18), BackgroundColor3 = color }), UDim.new(0, 5))
				end
				if item.dust then
					for j = 1, 3 do
						make("ImageLabel", card, { AnchorPoint = CENTER, Position = UDim2.new(0.25 * j, 0, 0, 24 + j % 2 * 22), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Rotation = j * 40, Image = Config.Textures[item.dust] or "rbxasset://textures/particles/sparkles_main.dds", ImageColor3 = item.colors[1]:Lerp(PAPER, 0.35) })
					end
				end
			else
				local view = viewport(card, { Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 2) })
				if kind == "hat" then
					local hat = Build.mesh(item.mesh, CFrame.new(), 1, view, { Glow = item.glow })
					local box, size = hat:GetBoundingBox()
					look(view, box.Position, math.max(size.Y, size.X * 0.75) * 2, 0.5, 0.35)
				else
					diorama(id, view)
					look(view, Vector3.new(0, 1, 0), 78, 0.6, 0.65)
				end
			end
			text(card, { Position = UDim2.new(0, 4, 1, -35), Size = UDim2.new(1, -8, 0, 17), Text = item.title })
			cards[id] = { frame = card, ring = ring, note = text(card, { Position = UDim2.new(0, 4, 1, -18), Size = UDim2.new(1, -8, 0, 13), Text = "" }) }
			card.Activated:Connect(function()
				play("swap")
				chosen = id
				showStage()
				Wardrobe.refresh()
			end)
		end
		grid.CanvasPosition = Vector2.zero
		showStage()
		Wardrobe.refresh()
	end

	for _, info in TABS do
		buttons[info[1]].Activated:Connect(function()
			play("swap")
			showTab(info[1])
		end)
	end
	close.Activated:Connect(function()
		Wardrobe.open(false)
	end)
	act.Activated:Connect(function()
		local item = Style.Items[chosen]
		if not item or not data then
			return
		elseif Style.owns(chosen, data, packs) then
			play("ready")
			onWear(chosen)
		elseif item.pack and (Config.Passes[item.pack] or 0) > 0 then
			MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, Config.Passes[item.pack])
		end
	end)

	function Wardrobe.open(on, kind)
		if on and not data then
			return
		end
		frame.Visible = on
		if on then
			showTab(kind or tab)
			kit.pop(frame)
		else -- nothing is kept or drawn while it's shut
			for _, card in cards do
				card.frame:Destroy()
			end
			cards, stage = {}, nil
			showing:ClearAllChildren()
			sparks:ClearAllChildren()
		end
	end

	function Wardrobe.isOpen()
		return frame.Visible
	end

	function Wardrobe.update(newData, newPacks)
		local before = data
		local beast, form, house = before and before.equipped, before and before.forms[before.equipped], before and before.house
		local count = #Style.list(tab, Config.Passes, packs)
		data, packs = newData, newPacks or {}
		if not frame.Visible then
			return
		end
		if count ~= #Style.list(tab, Config.Passes, packs) then
			showTab(tab)
		elseif beast ~= data.equipped or form ~= data.forms[data.equipped] or house ~= data.house then
			showStage()
		end
		Wardrobe.refresh()
	end

	local turn = 0.5
	RunService.RenderStepped:Connect(function(dt)
		if not stage then
			return
		end
		turn += dt * 0.45
		if stage.rig then
			Beasts.place(stage.rig, CFrame.new(0, -1.6, 0), true)
		end
		-- beasts sway from side to side so the face stays in view; homes turn all the way
		look(stage.view, stage.middle, stage.distance, stage.rig and 0.45 + math.sin(turn * 1.3) * 0.6 or turn, stage.high)
		for i, dot in stage.sparks or {} do
			local t = (os.clock() * 0.55 + i * 0.381) % 1
			local size = (1 - t) * 30 + 8
			dot.Position = UDim2.fromScale(0.5 + t * 0.55, 0.62 + math.sin(i * 2.4) * 0.16 + t * 0.06)
			dot.Size = UDim2.fromOffset(size, Style.Items[chosen].dust and size or size * 0.45)
			dot.Rotation = Style.Items[chosen].dust and i * 50 + t * 120 or 0
		end
	end)

	return Wardrobe
end
