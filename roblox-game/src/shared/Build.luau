-- Every model in the game comes from here. The part lists are the blueprints that
-- tools/make_meshes.py sculpts; in game the sculpted meshes are used, and the parts
-- remain as a fallback and as simple colliders.
local Config = require("./Config")
local Style = require("./Style")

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
	t.TextStrokeColor3 = Color3.fromRGB(24, 18, 44)
	t.TextStrokeTransparency = 0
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
		table.insert(Build.placed, { name = name, cf = cf, scale = scale, glow = colors and colors.Glow })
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
		local glows = p.Name:match("Glow$") ~= nil -- beasts have one per bone: Head_Glow
		local color = colors and colors[glows and "Glow" or p.Name]
		if color then
			p.Color = color
		end
		if glows then
			p.Material = Enum.Material.Neon
			p.CastShadow = false
		end
		p.Parent = m
	end
	m.PrimaryPart = m:FindFirstChild("Main") or m:FindFirstChild("Body")
	m.Parent = parent
	return m
end

-- beasts stand with their feet 1.6 * scale below cf, facing -Z
-- form is an index into Config.Forms; "Cursed" gives wild ones their burning red eyes
function Build.critter(name, cf, scale, parent, form)
	local special = Config.Forms[form] and form > 1 and Config.Forms[form]
	local m = Build.mesh(name, cf, scale, parent, { Glow = special and special.glow or form == "Cursed" and rgb(255, 45, 35) or Config.Creatures[name].glow })
	if special then
		for _, p in m:GetChildren() do
			if p.Material ~= Enum.Material.Neon then
				p.TextureID = ""
				p.Color = special.color
				p.Material = Enum.Material[special.material]
				p.Reflectance = 0.15
			end
		end
	end
	return m
end

-- the hat for a beast of this size, where its head is when it stands at the origin
function Build.hat(id, name, scale)
	local item, fit = Style.Items[id], Style.Fit[name]
	if not item or item.kind ~= "hat" then
		return nil
	end
	return Build.mesh(item.mesh, CFrame.new(0, fit[1] * scale, fit[2] * scale) * CFrame.Angles(fit[4], 0, 0), fit[3] * scale, nil, { Glow = item.glow })
end

local function colors(list)
	local points = {}
	for i, color in list do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#list - 1), color))
	end
	return ColorSequence.new(points)
end

local function dust(parent, picture, color, size, fall, rate)
	local p = Instance.new("ParticleEmitter")
	p.Texture = Config.Textures[picture] or "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = color
	p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.25, size), NumberSequenceKeypoint.new(1, size * 0.3) })
	p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 1) })
	p.Acceleration = Vector3.new(0, fall, 0)
	p.Rotation = NumberRange.new(0, 360)
	p.RotSpeed = NumberRange.new(-90, 90)
	p.Rate = rate
	p.Parent = parent
	return p
end

-- what a running beast leaves behind; returns the pieces to switch on and off
function Build.trail(id, body, scale)
	local item, made = Style.Items[id], {}
	if not item or item.kind ~= "trail" then
		return made
	end
	if item.ribbon then
		local ends = {}
		for i, y in { 0.45, -0.45 } do
			ends[i] = Instance.new("Attachment")
			ends[i].Position = Vector3.new(0, y * scale, 0)
			ends[i].Parent = body
		end
		local band = Instance.new("Trail")
		band.Attachment0, band.Attachment1 = ends[1], ends[2]
		band.Color = colors(item.colors)
		band.Transparency = NumberSequence.new(0.25, 1)
		band.WidthScale = NumberSequence.new(1, 0.25)
		band.Lifetime = 0.7
		band.LightEmission = 0.6
		band.FaceCamera = true
		band.Parent = body
		table.insert(made, band)
	end
	if item.dust then
		local p = dust(body, item.dust, colors(item.colors), item.size * (0.5 + scale * 0.5), item.fall, item.rate)
		p.Lifetime = NumberRange.new(0.7, 1.3)
		p.Speed = NumberRange.new(0.5, 2)
		p.SpreadAngle = Vector2.new(180, 180)
		p.LightEmission = item.bright and 1 or 0
		if item.soft then
			p.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
		end
		table.insert(made, p)
	end
	return made
end

-- dresses a home: decorations on the lawn and something in the air; c is the middle of the plot
function Build.home(id, c, parent)
	local item = Style.Items[id]
	for i, thing in item.decor do
		local source = meshes and meshes:FindFirstChild(thing[1])
		local tall = 0
		for _, p in source and source:GetChildren() or {} do
			tall = math.max(tall, p.Position.Y + p.Size.Y / 2)
		end
		if tall > 0 then
			Build.mesh(thing[1], c * CFrame.new(thing[2], 0.45, thing[3]) * CFrame.Angles(0, i * 2.1, 0), thing[4] / tall, parent, { Glow = item.glow })
		end
	end
	local sky = part(parent, Vector3.new(42, 1, 42), c * CFrame.new(0, item.air.fall < 0 and 15 or 1, 0), WHITE, { transparency = 1, solid = false, shadow = false, name = "Air" })
	local p = dust(sky, item.air.picture, ColorSequence.new(item.air.color), item.air.size, item.air.fall * 0.2, 14)
	p.Speed = NumberRange.new(math.abs(item.air.fall))
	p.EmissionDirection = item.air.fall < 0 and Enum.NormalId.Bottom or Enum.NormalId.Top
	p.SpreadAngle = Vector2.new(20, 20)
	p.Lifetime = NumberRange.new(4, 6)
	p.LightEmission = item.air.picture == "Spark" and 1 or 0.2
end

function Build.egg(kind, cf, scale, parent)
	local m = Build.mesh((Config.Eggs[kind].model or kind) .. "Egg", cf, scale, parent, { Glow = Config.Eggs[kind].glow })
	m.Name = "Egg"
	return m
end

function Build.guardian(cf, parent)
	return Build.mesh("Guardian", cf, 1, parent, { Glow = rgb(255, 80, 25) })
end

-- embers and light around stronger beasts
function Build.aura(model, name)
	local info = Config.Creatures[name]
	local order = Config.Tiers[info.tier].order
	if order < 3 then
		return
	end
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	p.Color = ColorSequence.new(info.glow)
	p.LightEmission = 1
	p.Rate = order * 3 - 5
	p.Lifetime = NumberRange.new(0.8, 1.6)
	p.Speed = NumberRange.new(0.5, 1.5)
	p.Acceleration = Vector3.new(0, 3, 0)
	p.Size = NumberSequence.new(0.2 + order * 0.07, 0)
	p.SpreadAngle = Vector2.new(180, 180)
	p.Parent = model.PrimaryPart
	if order >= 5 then
		local light = Instance.new("PointLight")
		light.Color = info.glow
		light.Range = 4 + order * 2
		light.Brightness = 1.6
		light.Parent = model.PrimaryPart
	end
end

function Build.chest(cf, parent)
	local m = Build.model("Chest")
	local wood, gold = rgb(122, 74, 44), rgb(255, 200, 70)
	m.PrimaryPart = part(m, Vector3.new(3.4, 1.7, 2.2), cf * CFrame.new(0, 0.85, 0), wood, { material = "Wood", name = "Main" })
	part(m, Vector3.new(3.4, 2.1, 2.1), cf * CFrame.new(0, 1.75, 0), wood:Lerp(BLACK, 0.15), { shape = "Cylinder", material = "Wood" })
	for _, x in { -1.35, 0, 1.35 } do
		part(m, Vector3.new(0.35, 2.3, 2.3), cf * CFrame.new(x, 1.75, 0), gold, { shape = "Cylinder", material = "Metal", solid = false })
		part(m, Vector3.new(0.35, 1.8, 2.3), cf * CFrame.new(x, 0.88, 0), gold, { material = "Metal", solid = false })
	end
	part(m, Vector3.new(0.8, 0.9, 0.3), cf * CFrame.new(0, 1.7, -1.15), rgb(255, 235, 140), { material = "Neon", solid = false, shadow = false })
	local shine = Instance.new("ParticleEmitter")
	shine.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	shine.Color = ColorSequence.new(gold)
	shine.LightEmission = 1
	shine.Rate = 9
	shine.Lifetime = NumberRange.new(1, 2)
	shine.Speed = NumberRange.new(2, 4)
	shine.Size = NumberSequence.new(0.5, 0)
	shine.SpreadAngle = Vector2.new(30, 30)
	shine.Parent = m.PrimaryPart
	m.Parent = parent
	return m
end

function Build.house(level, cf, tint, parent)
	local sculpted = Build.mesh("House" .. level, cf, 1, parent, { Roof = tint, Trim = tint:Lerp(BLACK, 0.3), Glow = rgb(255, 225, 140) })
	if sculpted then
		for _, p in sculpted:GetChildren() do
			if p.Name == "Roof" or p.Name == "Trim" then
				p.Material = Enum.Material[p.Name == "Roof" and level > 1 and "RoofShingles" or level > 1 and "WoodPlanks" or "Fabric"]
			end
		end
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
