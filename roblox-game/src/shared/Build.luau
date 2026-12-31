-- Every model in the game comes from here. The part lists are the blueprints that
-- tools/make_meshes.py sculpts; in game the sculpted meshes are used, and the parts
-- remain as a fallback and as simple colliders.
local Config = require("./Config")

local Build = {}
local rgb = Color3.fromRGB
local WHITE, BLACK = rgb(250, 250, 250), rgb(25, 25, 35)
local GOLD = rgb(255, 205, 70)

local meshes = script and script.Parent:FindFirstChild("Meshes")
Build.placed = nil -- preview tools set this to a list to learn where meshes go

-- options: shape = "Ball" | "Cylinder" | "Wedge" | "Egg", material, transparency, solid, shadow, name
function Build.part(parent, size, cf, color, options)
	options = options or {}
	local p = Instance.new(options.shape == "Wedge" and "WedgePart" or "Part")
	p.Name = options.name or "Part"
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material[options.material or "SmoothPlastic"]
	p.Transparency = options.transparency or 0
	p.CanCollide = options.solid ~= false
	p.CastShadow = options.shadow ~= false
	-- scenery never needs touch events, and rays only care about solid things
	p.CanTouch = false
	p.CanQuery = options.solid ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape == "Ball" or options.shape == "Cylinder" then
		p.Shape = Enum.PartType[options.shape]
	elseif options.shape == "Egg" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end
local part = Build.part

-- upright cylinder; Roblox cylinders lie along X
function Build.disc(parent, height, width, cf, color, options)
	options = options and table.clone(options) or {}
	options.shape = "Cylinder"
	return part(parent, Vector3.new(height, width, width), cf * CFrame.Angles(0, 0, math.pi / 2), color, options)
end
local disc = Build.disc

function Build.model(name, parent)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function Build.label(parent, text, height, color)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.new(9, 40, 1.6, 10)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.TextColor3 = color or WHITE
	t.TextStrokeTransparency = 0.3
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.Text = text
	t.Parent = gui
	gui.Parent = parent
	return t
end

-- places a sculpted model; scale is a number or Vector3. Returns nil when there is none.
function Build.mesh(name, cf, scale, parent, colors)
	if Build.placed then
		table.insert(Build.placed, { name = name, cf = cf, scale = scale })
		return Build.model(name, parent)
	end
	local source = meshes and meshes:FindFirstChild(name)
	if not source then
		return nil
	end
	local stretch = typeof(scale) == "Vector3" and scale or Vector3.new(scale, scale, scale)
	local m = Build.model(name)
	for _, template in source:GetChildren() do
		local p = template:Clone()
		-- importer pieces only ever have half-turn rotations, so size stays axis aligned
		p.Size = template.Size * stretch
		p.CFrame = cf * CFrame.new(template.Position * stretch) * template.CFrame.Rotation
		p.PivotOffset = p.CFrame:ToObjectSpace(cf)
		local color = colors and colors[p.Name]
		if color then
			p.Color = color
		end
		if p.Name == "Glow" then
			p.Material = Enum.Material.Neon
			p.CastShadow = false
		end
		p.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("Main") or m:FindFirstChild("Body")
	m.Parent = parent
	return m
end

function Build.critter(name, cf, scale, parent)
	local sculpted = Build.mesh(name, cf, scale, parent)
	if sculpted then
		return sculpted
	end
	local info = Config.Creatures[name]
	local m = Build.model(name, parent)
	local color = info.color
	local light = color:Lerp(WHITE, 0.55)
	local dark = color:Lerp(BLACK, 0.35)
	local legendary, rare = info.rarity == "Legendary", info.rarity ~= "Common"
	local ghost = info.power == "Invisible"

	local function add(size, x, y, z, tint, options, angles)
		options = options or {}
		options.solid = false
		options.shape = options.shape or "Egg"
		return part(m, Vector3.new(size[1], size[2], size[3]) * scale, cf * CFrame.new(x * scale, y * scale, z * scale) * (angles or CFrame.new()), tint, options)
	end

	-- the face looks along -Z
	local body = add({ 3.2, 3, 3 }, 0, 0, 0, color, { name = "Body", transparency = ghost and 0.15 or 0 })
	m.PrimaryPart = body
	add({ 2.3, 2, 1 }, 0, -0.35, -1.08, light, { shadow = false })
	for _, side in { -1, 1 } do
		add({ 0.8, 1, 0.45 }, 0.68 * side, 0.45, -1.3, WHITE, { shadow = false })
		add({ 0.48, 0.68, 0.3 }, 0.62 * side, 0.42, -1.48, BLACK, { shadow = false })
		add({ 0.18, 0.2, 0.12 }, 0.52 * side, 0.58, -1.63, WHITE, { shadow = false })
		add({ 0.5, 0.28, 0.25 }, 1.1 * side, -0.2, -1.17, rgb(255, 140, 150), { shadow = false })
		if not ghost then
			add({ 1, 0.7, 1.3 }, 0.8 * side, -1.45, -0.3, dark)
		end
	end
	add({ 0.45, 0.18, 0.2 }, 0, -0.12, -1.6, BLACK, { shadow = false })

	if info.power == "Speed" then
		for _, side in { -1, 1 } do
			add({ 0.7, 2.1, 0.5 }, 0.85 * side, 1.95, 0.2, color, {}, CFrame.Angles(0.25, 0, -0.35 * side))
			add({ 0.4, 1.4, 0.3 }, 0.83 * side, 1.95, 0.02, light, { shadow = false }, CFrame.Angles(0.25, 0, -0.35 * side))
		end
		add({ 0.7, 0.7, 1.7 }, 0, 0.05, 1.8, color, {}, CFrame.Angles(-0.7, 0, 0))
		add({ 0.9, 0.9, 1.3 }, 0, 0.8, 2.45, light, {}, CFrame.Angles(-1.1, 0, 0))
	elseif ghost then
		add({ 2.4, 1.5, 2.2 }, 0, -1.2, 0.35, color, { transparency = 0.25 })
		add({ 1.5, 1.1, 1.4 }, 0.15, -1.9, 0.8, color, { transparency = 0.4 })
		add({ 0.8, 0.7, 0.8 }, -0.1, -2.4, 1.3, light, { transparency = 0.5 })
		for _, side in { -1, 1 } do
			add({ 0.5, 1.1, 0.5 }, 0.8 * side, 1.6, -0.1, dark, {}, CFrame.Angles(0, 0, -0.45 * side))
			add({ 0.6, 1.1, 0.6 }, 1.75 * side, -0.3, -0.3, color, { transparency = 0.2 }, CFrame.Angles(0, 0, 0.7 * side))
		end
	else
		for i = 0, 3 do
			add({ 0.35, 0.95 - i * 0.1, 0.8 }, 0, 1.55 - i * i * 0.17, 0.05 + i * 0.52, rare and GOLD or dark, {}, CFrame.Angles(0.3 * i, 0, 0))
		end
		for i = 0, 3 do
			local width = 1.3 - i * 0.28
			add({ width, width, 1.2 }, math.sin(i * 0.8) * 0.45, -0.75 + i * 0.12, 1.6 + i * 0.65, i % 2 == 0 and color or light)
		end
	end

	if legendary then
		for i = 0, 4 do
			local angle = i / 5 * math.pi * 2
			add({ 0.3, 0.75, 0.3 }, math.cos(angle) * 0.62, 1.85, math.sin(angle) * 0.62, GOLD, { material = "Neon", shadow = false })
		end
		disc(m, 0.3 * scale, 1.5 * scale, cf * CFrame.new(0, 1.55 * scale, 0), GOLD, { solid = false, material = "Metal" })
	elseif rare then
		add({ 0.4, 0.55, 0.25 }, 0, 1.2, -1.02, light, { material = "Neon", shadow = false })
	end
	return m
end

function Build.egg(kind, cf, scale, parent)
	local sculpted = Build.mesh(kind .. "Egg", cf, scale, parent)
	if sculpted then
		sculpted.Name = "Egg"
		return sculpted
	end
	local info = Config.Eggs[kind]
	local m = Build.model("Egg", parent)
	local shell = part(m, Vector3.new(3, 3.9, 3) * scale, cf, info.color, { shape = "Egg", solid = false, name = "Shell" })
	m.PrimaryPart = shell
	for i = 1, 9 do
		local around, up = i * 2.4, -0.75 + i * 0.165
		local flat = math.sqrt(1 - up * up)
		local out = Vector3.new(math.cos(around) * flat * 1.5, up * 1.95, math.sin(around) * flat * 1.5) * scale
		local size = (0.5 + i % 3 * 0.18) * scale
		part(m, Vector3.new(size, size, size), cf * CFrame.new(out * 0.9), info.spots, { shape = "Ball", solid = false, shadow = false })
	end
	return m
end

function Build.guardian(cf, parent)
	local sculpted = Build.mesh("Guardian", cf, 1, parent, { Glow = rgb(255, 110, 50) })
	if sculpted then
		return sculpted
	end
	local m = Build.model("GuardianBody", parent)
	local stone, darkStone, moss, glow = rgb(120, 118, 135), rgb(85, 83, 100), rgb(95, 150, 75), rgb(255, 110, 50)
	local function add(size, x, y, z, color, options, angles)
		options = options or {}
		options.solid = false
		return part(m, size, cf * CFrame.new(x, y, z) * (angles or CFrame.new()), color, options)
	end
	m.PrimaryPart = add(Vector3.new(8, 7, 6), 0, 8, 0, stone, { name = "Body", material = "Slate" })
	add(Vector3.new(9.4, 3, 6.8), 0, 11.4, 0, darkStone, { material = "Slate" })
	add(Vector3.new(9.6, 0.7, 7), 0, 13, 0, moss, { material = "Grass" })
	add(Vector3.new(2.6, 2.6, 1.2), 0, 8.4, -3.5, glow, { material = "Neon", shadow = false }, CFrame.Angles(0, 0, math.pi / 4))
	add(Vector3.new(5, 4, 4.6), 0, 14.6, -1.6, stone, { material = "Slate" })
	add(Vector3.new(5.6, 1.1, 1.4), 0, 15.9, -3.9, darkStone, { material = "Slate" })
	add(Vector3.new(4.2, 1.3, 1), 0, 13, -4, darkStone, { material = "Slate" })
	add(Vector3.new(5.2, 0.6, 4.8), 0, 16.8, -1.4, moss, { material = "Grass" })
	for _, side in { -1, 1 } do
		add(Vector3.new(1.1, 0.8, 0.4), 1.25 * side, 14.9, -4, glow, { material = "Neon", shadow = false })
		add(Vector3.new(1.2, 3.6, 1.2), 2.7 * side, 18, -1.2, rgb(225, 215, 190), {}, CFrame.Angles(0, 0, -0.45 * side))
		local arm = side < 0 and "ArmL" or "ArmR"
		add(Vector3.new(2.8, 7, 3), 6.1 * side, 8.6, 0, stone, { name = arm, material = "Slate" })
		add(Vector3.new(3.8, 3.4, 4), 6.2 * side, 3.9, -0.2, darkStone, { name = arm, material = "Slate" })
		local leg = side < 0 and "LegL" or "LegR"
		add(Vector3.new(3, 4.6, 3.4), 2.3 * side, 2.5, 0, darkStone, { name = leg, material = "Slate" })
	end
	return m
end

function Build.house(level, cf, tint, parent)
	local sculpted = Build.mesh("House" .. level, cf, 1, parent, { Roof = tint, Trim = tint:Lerp(BLACK, 0.3), Glow = rgb(255, 225, 140) })
	if sculpted then
		local size = ({ Vector3.new(8, 6, 10), Vector3.new(14, 11, 11), Vector3.new(18, 11, 11), Vector3.new(18, 18, 11), Vector3.new(18, 18, 11) })[level]
		part(sculpted, size, cf * CFrame.new(0, size.Y / 2, 0), WHITE, { transparency = 1, shadow = false })
		if level == 5 then
			for _, side in { -1, 1 } do
				disc(sculpted, 26, 5.4, cf * CFrame.new(side * 9, 13, -4), WHITE, { transparency = 1, shadow = false })
			end
		end
		return sculpted
	end
	local m = Build.model("House", parent)
	local wood, cream, stone = rgb(150, 105, 70), rgb(250, 235, 205), rgb(165, 165, 180)
	local roof = tint
	local trim = tint:Lerp(BLACK, 0.3)
	local function add(size, x, y, z, color, options, angles)
		return part(m, size, cf * CFrame.new(x, y, z) * (angles or CFrame.new()), color, options)
	end
	-- two wedges back to back; the tall side of a wedge is +Z
	local function gable(width, height, depth, y, z, color)
		add(Vector3.new(width, height, depth / 2), 0, y + height / 2, z - depth / 4, color, { shape = "Wedge" })
		add(Vector3.new(width, height, depth / 2), 0, y + height / 2, z + depth / 4, color, { shape = "Wedge" }, CFrame.Angles(0, math.pi, 0))
	end
	local function window(x, y, z)
		add(Vector3.new(2.6, 2.8, 0.3), x, y, z, WHITE, { solid = false, shadow = false })
		add(Vector3.new(2, 2.2, 0.4), x, y, z - 0.05, rgb(255, 225, 140), { solid = false, shadow = false, material = "Neon", transparency = 0.15 })
		add(Vector3.new(3, 0.7, 1), x, y - 1.6, z - 0.4, wood, { solid = false })
		for i = -1, 1 do
			add(Vector3.new(0.8, 0.8, 0.8), x + i * 0.9, y - 1.1, z - 0.4, i == 0 and rgb(255, 230, 120) or rgb(255, 130, 160), { shape = "Ball", solid = false, shadow = false })
		end
	end

	if level == 1 then
		-- striped tent
		for i = 0, 5 do
			local color = i % 2 == 0 and roof or cream
			for _, side in { -1, 1 } do
				add(Vector3.new(0.4, 9.2, 1.7), side * 2.8, 3.6, -4.2 + i * 1.7, color, {}, CFrame.Angles(0, 0, side * 0.66))
			end
		end
		add(Vector3.new(0.5, 0.5, 11.4), 0, 7.3, 0, wood)
		add(Vector3.new(6, 0.8, 7), 0, 0.4, 0.5, tint:Lerp(WHITE, 0.4))
		return m
	end

	local width, depth = level == 2 and 13 or 17, 10
	local floors = level >= 4 and 2 or 1
	local wall = level >= 4 and stone:Lerp(WHITE, 0.45) or cream
	local height = floors * 7
	add(Vector3.new(width + 1, 1, depth + 1), 0, 0.5, 0, stone, { material = "Slate" })
	add(Vector3.new(width, height, depth), 0, 1 + height / 2, 0, wall)
	for _, x in { -width / 2, width / 2 } do
		for _, z in { -depth / 2, depth / 2 } do
			add(Vector3.new(0.9, height, 0.9), x, 1 + height / 2, z, wood)
		end
	end
	if floors == 2 then
		add(Vector3.new(width + 0.6, 0.7, depth + 0.6), 0, 8, 0, wood)
	end
	gable(width + 2.4, 5.5, depth + 3, 1 + height, 0, roof)
	add(Vector3.new(width + 2.8, 0.7, 0.9), 0, height + 6.5, 0, trim)

	local front = -depth / 2
	add(Vector3.new(4.2, 6, 0.3), 0, 4, front - 0.05, trim, { solid = false })
	add(Vector3.new(3.4, 5.4, 0.4), 0, 3.7, front - 0.12, wood, { solid = false })
	add(Vector3.new(0.4, 0.4, 0.4), 1.1, 3.6, front - 0.4, GOLD, { shape = "Ball", solid = false, shadow = false })
	add(Vector3.new(5, 0.5, 2.4), 0, 0.75, front - 1.4, stone, { material = "Slate" })
	for floor = 1, floors do
		for _, side in { -1, 1 } do
			window(side * width * 0.32, floor * 7 - 2.2, front - 0.1)
		end
	end
	if level >= 3 then
		add(Vector3.new(2, 6, 2), width * 0.3, height + 5.5, 2.5, stone, { material = "Brick" })
		add(Vector3.new(2.5, 0.7, 2.5), width * 0.3, height + 8.6, 2.5, trim)
		add(Vector3.new(6.4, 0.5, 3.4), 0, 7.4, front - 1.6, roof, {}, CFrame.Angles(-0.25, 0, 0))
	end
	if level >= 5 then
		for _, side in { -1, 1 } do
			local tower = cf * CFrame.new(side * (width / 2 + 0.5), 0, front + 1)
			disc(m, 19, 5.4, tower * CFrame.new(0, 9.5, 0), wall)
			disc(m, 1, 6.6, tower * CFrame.new(0, 19, 0), trim)
			for i = 0, 5 do
				disc(m, 1.2, 6 - i, tower * CFrame.new(0, 20 + i * 1.1, 0), roof)
			end
			part(m, Vector3.new(0.3, 5, 0.3), tower * CFrame.new(0, 28, 0), GOLD, { solid = false })
			part(m, Vector3.new(2.6, 1.5, 0.15), tower * CFrame.new(1.4, 29.6, 0), roof, { solid = false })
		end
	end
	return m
end

return Build
