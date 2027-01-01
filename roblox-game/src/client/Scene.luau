-- Living scenery and the camera: cloth, swaying trees, rooms behind windows, window light,
-- the opening shot and a camera that follows with a little weight.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Build = require(Shared.Build)
local Sky = require(script.Parent.Sky)

local Scene = {}
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local parts, frames = {}, {}

local function tagged(tag, add, remove)
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
	for _, item in CollectionService:GetTagged(tag) do
		add(item)
	end
end

-- wind: slow gusts with quick flutter on top
local function wind(t, position)
	local gust = 0.55 + 0.45 * math.noise(t * 0.25, position.X * 0.01, position.Z * 0.01) * 2
	return Vector3.new(gust * 9 + math.sin(t * 5 + position.X) * 2, math.sin(t * 7 + position.Z) * 1.5, gust * 4 + math.cos(t * 6 + position.Z) * 2.5)
end

-- cloth: a column of points under gravity and wind, held at one end and kept at length ----
local SEGMENTS = 7
local cloths = {}
tagged("Cloth", function(marker)
	cloths[marker] = false
end, function(marker)
	if cloths[marker] then
		cloths[marker].model:Destroy()
	end
	cloths[marker] = nil
end)

local function makeCloth(marker)
	local flag = marker:GetAttribute("Kind") == "Flag"
	local width, length = marker:GetAttribute("Width"), marker:GetAttribute("Length")
	local c = { model = Build.model("ClothStrips", workspace), flag = flag, piece = length / SEGMENTS, points = {}, last = {}, strips = {} }
	c.edge = flag and Vector3.yAxis or marker.CFrame.RightVector
	local out = flag and Vector3.new(0.9, 0, 0.4).Unit or -Vector3.yAxis
	local origin = marker.Position - (flag and Vector3.new(0, width / 2, 0) or Vector3.zero)
	for i = 0, SEGMENTS do
		c.points[i] = origin + out * c.piece * i
		c.last[i] = c.points[i]
	end
	for i = 1, SEGMENTS do
		-- a darker band near the end and a slight taper, like a sewn banner
		local color = i == SEGMENTS - 1 and marker.Color:Lerp(Color3.new(1, 0.9, 0.6), 0.6) or marker.Color:Lerp(Color3.new(), i % 2 * 0.06)
		local taper = i == SEGMENTS and 0.7 or 1
		c.strips[i] = Build.part(c.model, Vector3.new(width * taper, c.piece * 1.12, 0.1), marker.CFrame, color, { material = "Fabric", solid = false })
	end
	return c
end

local function stepCloth(c, dt, t)
	local push = wind(t, c.points[0]) * (c.flag and 5 or 1.3) + Vector3.new(0, c.flag and -11 or -34, 0)
	local h = dt * dt
	for i = 1, SEGMENTS do
		local p = c.points[i]
		local ripple = c.flag and Vector3.new(-0.4, 0, 0.9) * math.sin(t * 9 - i * 1.1) * 26 or Vector3.zero
		c.points[i] = p + (p - c.last[i]) * 0.965 + (push + ripple) * h
		c.last[i] = p
	end
	for _ = 1, 4 do
		for i = 1, SEGMENTS do
			local a, b = c.points[i - 1], c.points[i]
			local d = b - a
			local fix = d * (1 - c.piece / math.max(d.Magnitude, 1e-3))
			if i == 1 then
				c.points[i] = b - fix
			else
				c.points[i - 1], c.points[i] = a + fix / 2, b - fix / 2
			end
		end
	end
	for i = 1, SEGMENTS do
		local a, b = c.points[i - 1], c.points[i]
		local down = (a - b).Unit
		local right = c.edge - down * c.edge:Dot(down)
		right = right.Magnitude > 0.05 and right.Unit or down:Cross(Vector3.xAxis).Unit
		table.insert(parts, c.strips[i])
		table.insert(frames, CFrame.fromMatrix((a + b) / 2, right, down))
	end
end

-- trees lean with the wind -----------------------------------------------
local trees, swaying = {}, {}
local homes = setmetatable({}, { __mode = "k" }) -- each tree at rest, so swaying never drifts
tagged("Sway", function(model)
	trees[model] = true
end, function(model)
	trees[model] = nil
end)

local function pickTrees(eye)
	local near = {}
	for model in trees do
		local home = homes[model]
		if not home then
			home = { cf = model:GetPivot(), pieces = {} }
			for _, p in model:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(home.pieces, { p, home.cf:ToObjectSpace(p.CFrame) })
				end
			end
			homes[model] = home
		end
		local cf = home.cf
		local distance = (cf.Position - eye).Magnitude
		if distance < 95 then
			table.insert(near, { model = model, distance = distance, cf = cf, pieces = home.pieces })
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	table.clear(swaying)
	for i = 1, math.min(#near, 24) do
		swaying[i] = near[i]
	end
end

-- rooms behind windows ---------------------------------------------------
-- Flat layers slide and shrink exactly as a real room at that depth would, so each window
-- looks into a furnished room that isn't there.
local PX = 50
local WINDOW = Vector3.new(2, 2.2, 0.05)
local PAPERS = { rgb(214, 150, 96), rgb(120, 150, 175), rgb(176, 112, 118), rgb(140, 160, 112) }
local houses = {}
tagged("Windows", function(marker)
	houses[marker] = false
end, function(marker)
	if houses[marker] then
		houses[marker].folder:Destroy()
	end
	houses[marker] = nil
end)

local function panel(parent, x, y, width, height, color, round)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(width, height)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(round, 0)
		corner.Parent = f
	end
	f.Parent = parent
	return f
end

local function makeRoom(folder, cf, style)
	local pane = Build.part(folder, WINDOW, cf, rgb(255, 225, 140), { transparency = 1, solid = false, shadow = false, name = "Pane" })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PX
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.MaxDistance = 80
	-- side walls, ceiling and floor show around the back wall
	local shell = panel(gui, 0.5, 0.5, 1, 1, rgb(255, 255, 255))
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(120, 88, 66)), ColorSequenceKeypoint.new(0.6, rgb(150, 108, 76)), ColorSequenceKeypoint.new(1, rgb(88, 58, 42)) })
	gradient.Parent = shell

	local paper = PAPERS[style % #PAPERS + 1]
	local wall = panel(gui, 0.5, 0.5, 1, 1, paper)
	for i = 0, 5 do
		panel(wall, 0.08 + i * 0.168, 0.5, 0.05, 1, paper:Lerp(rgb(255, 240, 210), 0.18))
	end
	panel(wall, 0.5, 0.97, 1, 0.08, rgb(92, 60, 42))
	if style % 2 == 0 then -- bookshelf
		panel(wall, 0.27, 0.55, 0.36, 0.72, rgb(96, 62, 42))
		for row = 0, 2 do
			for book = 0, 5 do
				panel(wall, 0.125 + book * 0.056, 0.34 + row * 0.225, 0.042, 0.13 + (book * 7 % 3) * 0.02, Color3.fromHSV((book * 0.17 + row * 0.31 + style * 0.1) % 1, 0.5, 0.75))
			end
		end
		panel(wall, 0.74, 0.36, 0.3, 0.26, rgb(222, 180, 90))
		panel(wall, 0.74, 0.36, 0.26, 0.21, rgb(90, 140, 160))
	else -- fireplace
		panel(wall, 0.5, 0.74, 0.44, 0.5, rgb(122, 112, 118))
		panel(wall, 0.5, 0.82, 0.28, 0.32, rgb(40, 24, 22))
		panel(wall, 0.5, 0.88, 0.17, 0.17, rgb(255, 150, 50), 0.5)
		panel(wall, 0.5, 0.91, 0.09, 0.1, rgb(255, 230, 130), 0.5)
		panel(wall, 0.5, 0.28, 0.28, 0.2, rgb(222, 180, 90))
		panel(wall, 0.5, 0.28, 0.24, 0.16, rgb(170, 90, 110))
	end
	local near = Instance.new("Frame") -- table, plant and lamp closer to the glass
	near.AnchorPoint = Vector2.new(0.5, 0.5)
	near.BackgroundTransparency = 1
	panel(near, 0.5, 0.86, 0.6, 0.05, rgb(118, 76, 50))
	panel(near, 0.28, 0.95, 0.04, 0.16, rgb(96, 60, 40))
	panel(near, 0.72, 0.95, 0.04, 0.16, rgb(96, 60, 40))
	panel(near, 0.36, 0.79, 0.09, 0.1, rgb(196, 104, 70), 0.2)
	panel(near, 0.36, 0.67, 0.17, 0.17, rgb(84, 150, 80), 0.5)
	panel(near, 0.65, 0.75, 0.02, 0.18, rgb(70, 60, 60))
	panel(near, 0.65, 0.62, 0.16, 0.12, rgb(255, 232, 170), 0.3)
	near.Parent = gui
	gui.Parent = pane

	-- light falling out through the glass after dusk
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 80
	spot.Range = 15
	spot.Color = rgb(255, 205, 130)
	spot.Parent = pane
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -3.6, -6)
	top.Parent, bottom.Parent = pane, pane
	local shaft = Instance.new("Beam")
	shaft.Attachment0, shaft.Attachment1 = top, bottom
	shaft.Width0, shaft.Width1 = 1.9, 3.8
	shaft.FaceCamera = true
	shaft.Texture = Config.Textures.Shaft
	shaft.TextureMode = Enum.TextureMode.Stretch
	shaft.Color = ColorSequence.new(rgb(255, 214, 140))
	shaft.LightEmission = 1
	shaft.LightInfluence = 0
	shaft.Parent = pane
	return { pane = pane, gui = gui, layers = { { wall, 4.5, 6.4, 4.6 }, { near, 2.2, 4.6, 3.6 } }, spot = spot, shaft = shaft }
end

local function makeHouse(marker)
	local level = marker:GetAttribute("Level")
	local folder = Build.model("Rooms", workspace)
	local rooms = {}
	if level >= 2 then
		local width = level == 2 and 13 or 17
		for floor = 1, level >= 4 and 2 or 1 do
			for _, side in { -1, 1 } do
				local cf = marker.CFrame * CFrame.new(side * width * 0.32, floor * 7 - 2.2, -5.46)
				table.insert(rooms, makeRoom(folder, cf, floor + (side + 1) + level))
			end
		end
	end
	return { folder = folder, rooms = rooms }
end

local function stepRoom(room, eye)
	local e = room.pane.CFrame:PointToObjectSpace(eye)
	local distance = -e.Z
	room.gui.Enabled = distance > 0.2
	if distance <= 0.2 then
		return
	end
	for _, layer in room.layers do
		local depth = layer[2]
		local shrink, slide = distance / (distance + depth), depth / (distance + depth)
		layer[1].Size = UDim2.fromOffset(layer[3] * shrink * PX, layer[4] * shrink * PX)
		layer[1].Position = UDim2.new(0.5, -e.X * slide * PX, 0.5, -e.Y * slide * PX)
	end
end

local function light(room, night)
	room.spot.Brightness = 1.6 * night
	room.spot.Enabled = night > 0.05
	room.shaft.Transparency = NumberSequence.new(1 - 0.45 * night, 1)
	room.shaft.Enabled = night > 0.05
end

-- camera -----------------------------------------------------------------

-- a smooth path through all the points
local function curve(points, t)
	local x = math.clamp(t, 0, 1) * (#points - 1)
	local i = math.min(math.floor(x) + 1, #points - 1)
	local f = x - (i - 1)
	local a, b = points[math.max(i - 1, 1)], points[i]
	local c, d = points[i + 1], points[math.min(i + 2, #points)]
	return 0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ^ 3)
end

-- opening shot: toward the volcano, over the lake and the meadow, past the podium, down to the player's home
function Scene.opening()
	local camera = workspace.CurrentCamera
	local home = player.RespawnLocation
	if not home then
		return
	end
	local spot = home.Position
	local eyes = { Vector3.new(-60, 130, -620), Vector3.new(-120, 78, -430), Vector3.new(-30, 44, -200), Vector3.new(30, 19, 34), spot + Vector3.new(0, 18, -34) }
	local looks = { Vector3.new(-330, 30, -1200), Vector3.new(40, 10, -300), Vector3.new(0, 6, -20), Vector3.new(0, 9, 8), spot + Vector3.new(0, 4, 6) }
	local skipped = false
	local tap = UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Keyboard then
			skipped = true
		end
	end)
	Scene.filming = true
	camera.CameraType = Enum.CameraType.Scriptable
	local started, length = os.clock(), (player:GetAttribute("Level") or 1) > 1 and 4 or 8 -- shorter for those who know it
	while os.clock() - started < length and not skipped do
		local t = (os.clock() - started) / length
		t = t * t * (3 - 2 * t)
		camera.CFrame = CFrame.lookAt(curve(eyes, t), curve(looks, t))
		task.wait()
	end
	tap:Disconnect()
	camera.CameraType = Enum.CameraType.Custom
	Scene.filming = false
end

local baseView, lag = nil, Vector3.zero
local function follow(dt, guardian)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	if not root or not humanoid or Scene.filming then
		return
	end
	baseView = baseView or camera.FieldOfView
	-- the view opens up at speed, trails a touch behind, and trembles as the Guardian nears
	local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local wide = baseView + math.clamp((v.Magnitude - 17) / 11, 0, 1) * 9
	camera.FieldOfView += (wide - camera.FieldOfView) * (1 - math.exp(-5 * dt))
	lag = lag:Lerp(root.CFrame:VectorToObjectSpace(-v * 0.03), 1 - math.exp(-6 * dt))
	local fear = math.clamp(1 - (guardian - root.Position).Magnitude / 38, 0, 1)
	local t = os.clock() * 18
	humanoid.CameraOffset = lag + Vector3.new(math.noise(t, 1), math.noise(t, 7), 0) * (fear * 0.5 + (Scene.shake or 0) * 0.9)
end

-- every frame ------------------------------------------------------------

local pickAt, lightAt = 0, nil
function Scene.step(dt, eye, guardian)
	follow(dt, guardian)
	local t = os.clock()
	if dt <= 0 then
		return
	end
	for marker, c in cloths do
		local near = (marker.Position - eye).Magnitude < 130
		if near and not c then
			cloths[marker] = makeCloth(marker)
		elseif c and not near then
			c.model:Destroy()
			cloths[marker] = false
		elseif c then
			stepCloth(c, math.min(dt, 1 / 30), t)
		end
	end
	if t > pickAt then
		pickAt = t + 1
		pickTrees(eye)
	end
	for _, item in swaying do
		if item.model.Parent then
			local w = wind(t * 0.6, item.cf.Position)
			local cf = CFrame.new(item.cf.Position) * CFrame.Angles(w.Z * 0.0022, 0, -w.X * 0.0022) * item.cf.Rotation
			for _, piece in item.pieces do
				table.insert(parts, piece[1])
				table.insert(frames, cf * piece[2])
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(frames)
	end
	local relight = not lightAt or math.abs(lightAt - Sky.night) > 0.03
	if relight then
		lightAt = Sky.night
	end
	for marker, house in houses do
		local distance = (marker.Position - eye).Magnitude
		if distance < 75 and not house then
			house = makeHouse(marker)
			houses[marker] = house
			for _, room in house.rooms do
				light(room, Sky.night)
			end
		elseif house and distance > 95 then
			house.folder:Destroy()
			houses[marker] = false
			house = false
		end
		for _, room in house and house.rooms or {} do
			stepRoom(room, eye)
			if relight then
				light(room, Sky.night)
			end
		end
	end
end

return Scene
