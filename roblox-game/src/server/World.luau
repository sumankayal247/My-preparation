local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local World = { plots = {}, nests = {} }

local function part(name, size, position, color, parent, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or workspace
	return p
end
World.part = part

local function label(adornee, text, height)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 50)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 200
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.Parent = gui
	gui.Parent = adornee
	return t
end
World.label = label

local GREY = Color3.fromRGB(110, 110, 120)
local BROWN = Color3.fromRGB(140, 100, 60)

local function oddsText(name)
	local list = {}
	for creature, percent in Config.Nests[name] do
		if percent > 0 then
			table.insert(list, `{creature} {percent}%`)
		end
	end
	return `{name} egg: {table.concat(list, ", ")}`
end

local function nest(name, position)
	part(name .. "Nest", Vector3.new(8, 1, 8), position, BROWN)
	local egg = part(name .. "Egg", Vector3.new(3, 4, 3), position + Vector3.new(0, 2.5, 0), Color3.fromRGB(245, 240, 220))
	egg.Shape = Enum.PartType.Ball
	egg.Size = Vector3.new(3.5, 3.5, 3.5)
	egg.CanCollide = false
	label(egg, oddsText(name), 5)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Grab egg"
	prompt.ObjectText = name
	prompt.HoldDuration = 1
	prompt.RequiresLineOfSight = false
	prompt.Parent = egg
	World.nests[name] = { egg = egg, prompt = prompt }
end

function World.build()
	part("Ground", Vector3.new(400, 4, 600), Vector3.new(0, -2, -100), Color3.fromRGB(90, 160, 80), nil, Enum.Material.Grass)

	-- home plots: two rows of six, south of the wild zone
	for i = 1, Config.PlotCount do
		local column = (i - 1) % 6
		local row = math.floor((i - 1) / 6)
		local center = Vector3.new(-150 + column * 60, 0.25, 80 + row * 60)
		local floor = part("Plot" .. i, Vector3.new(44, 0.5, 44), center, Color3.fromRGB(200, 180, 140))
		local spawn = Instance.new("SpawnLocation")
		spawn.Anchored = true
		spawn.Size = Vector3.new(6, 0.5, 6)
		spawn.Position = center + Vector3.new(0, 0.5, 12)
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Parent = workspace
		local folder = Instance.new("Folder")
		folder.Name = "Pets" .. i
		folder.Parent = workspace
		World.plots[i] = { floor = floor, spawn = spawn, pets = folder, sign = label(floor, "Empty plot", 12) }
	end

	-- wild zone border
	part("WildLine", Vector3.new(400, 0.2, 4), Vector3.new(0, 0.1, -40), Color3.fromRGB(220, 60, 60))

	nest("Meadow", Vector3.new(-90, 0.5, -130))

	-- cave: walls with a front opening
	local cave = Vector3.new(90, 0, -180)
	part("CaveBack", Vector3.new(40, 16, 2), cave + Vector3.new(0, 8, -20), GREY, nil, Enum.Material.Slate)
	part("CaveLeft", Vector3.new(2, 16, 40), cave + Vector3.new(-20, 8, 0), GREY, nil, Enum.Material.Slate)
	part("CaveRight", Vector3.new(2, 16, 40), cave + Vector3.new(20, 8, 0), GREY, nil, Enum.Material.Slate)
	nest("Cave", cave + Vector3.new(0, 0.5, -8))

	-- tower: only reachable with Climb
	part("Tower", Vector3.new(20, 40, 20), Vector3.new(0, 20, -300), GREY, nil, Enum.Material.Brick)
	nest("Tower", Vector3.new(0, 40.5, -300))
end

return World
