-- Builds the island. Town is south (+Z), the wild is north (-Z).
local Build = require("./Build")
local Config = require("./Config")
local Zones = require("./Zones")
local Journey = require("./Journey")
local Rules = require("./Rules")

local World = { Border = -40, Lair = Vector3.new(0, 0, -170), Ring = Vector3.new(150, 0, 5), RingSize = 22, Podium = CFrame.new(0, 0.3, 10) * CFrame.Angles(0, math.pi, 0) }

local rgb = Color3.fromRGB
local at = CFrame.new

local WOOD, DARKWOOD = rgb(150, 105, 70), rgb(105, 72, 50)
local PATH, ROCK, DARKROCK = rgb(232, 208, 160), rgb(128, 128, 145), rgb(92, 92, 112)
-- plain parts take the surface their colour stands for, so nothing looks like bare plastic
local SURFACE = { { WOOD, "Wood" }, { DARKWOOD, "Wood" }, { ROCK, "Slate" }, { DARKROCK, "Slate" }, { rgb(205, 205, 220), "Limestone" }, { rgb(215, 215, 230), "Limestone" }, { rgb(235, 235, 245), "Limestone" } }
local function dress(color, options)
	if not options or not options.material and not options.shape then
		for _, pair in SURFACE do
			if color == pair[1] then
				options = options and table.clone(options) or {}
				options.material = pair[2]
				break
			end
		end
	end
	return options
end
local function part(parent, size, cf, color, options)
	return Build.part(parent, size, cf, color, dress(color, options))
end
local function disc(parent, height, width, cf, color, options)
	return Build.disc(parent, height, width, cf, color, dress(color, options))
end
local GREENS = { rgb(95, 180, 80), rgb(120, 195, 85), rgb(75, 160, 85) }
local PLOT_TINTS = {
	rgb(235, 95, 90), rgb(255, 160, 70), rgb(250, 205, 80), rgb(120, 200, 100), rgb(70, 190, 170), rgb(80, 165, 240),
	rgb(110, 120, 235), rgb(170, 110, 230), rgb(240, 120, 190), rgb(190, 130, 90), rgb(120, 150, 170), rgb(230, 80, 130),
}

World.Nests = {
	{ kind = "Meadow", position = Vector3.new(-35, 0, -80) },
	{ kind = "Meadow", position = Vector3.new(50, 0, -82) },
	{ kind = "Meadow", position = Vector3.new(-115, 0, -95) },
	{ kind = "Meadow", position = Vector3.new(130, 0, -100) },
	{ kind = "Cave", position = Vector3.new(95, 0, -195) },
	{ kind = "Cave", position = Vector3.new(-110, 0, -205) },
	{ kind = "Cave", position = Vector3.new(10, 0, -255) },
	{ kind = "Tower", position = Vector3.new(-70, 40, -310) },
	{ kind = "Tower", position = Vector3.new(80, 40, -315) },
}

for _, nest in World.Nests do
	Zones.keepFlat(nest.position.X, nest.position.Z, 24)
	Zones.keepBare(nest.position.X, nest.position.Z, 9)
end
Zones.keepFlat(World.Lair.X, World.Lair.Z, 36)
-- friendly talking beasts in town; opens = the panel they show
World.Npcs = {
	shop = { name = "Mira", job = "Trader", beast = "Mothkin", grow = 2.3, position = Vector3.new(-31, 0, 37), says = "Shiny things for shiny coins!" },
	quests = { name = "Rook", job = "Hunt Master", beast = "Voltfang", grow = 1.35, position = Vector3.new(31, 0, 37), says = "The curse won't hunt itself." },
	train = { name = "Fen", job = "Trainer", beast = "Nibbin", grow = 2, position = Vector3.new(26, 0, -27), says = "Again! Faster!" },
}
for _, zone in Journey.Zones do
	Zones.keepFlat(zone.arena.X, zone.arena.Z, 19)
end

-- same map on every server
local seed = 7
local function random(low, high)
	seed = (seed * 16807) % 2147483647
	return low + (high - low) * seed / 2147483647
end

-- pictures laid over a surface: dirt, cracks, moss, runes
local function decal(target, face, texture, color, transparency)
	local d = Instance.new("Decal")
	d.Texture = Config.Textures[texture]
	d.Face = Enum.NormalId[face]
	d.Color3 = color or Color3.new(1, 1, 1)
	d.Transparency = transparency or 0
	d.Parent = target
	return d
end

local function stain(parent, texture, x, z, size, turn, color)
	local y = math.max(Zones.height(x, z), 0)
	local p = part(parent, Vector3.new(size, 0.05, size), at(x, y + 0.12, z) * CFrame.Angles(0, turn or 0, 0), rgb(255, 255, 255), { transparency = 1, solid = false, shadow = false, name = "Stain" })
	decal(p, "Top", texture, color)
	return p
end

-- cloth hung or flown by each player's device; right is the edge that stays straight
local function cloth(parent, cf, width, length, color, kind)
	local p = part(parent, Vector3.new(0.2, 0.2, 0.2), cf, color, { transparency = 1, solid = false, shadow = false, name = "Cloth" })
	p:SetAttribute("Width", width)
	p:SetAttribute("Length", length)
	p:SetAttribute("Kind", kind)
	p:AddTag("Cloth")
end

-- small plants and props that only need looks
local function prop(parent, name, position, size, colors)
	local m = Build.mesh(name, at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent, colors)
	return m
end

local function vapor(parent, position, size, color, amount)
	local p = part(parent, size, at(position), color, { transparency = 1, solid = false, shadow = false, name = "Vapor" })
	local e = Instance.new("ParticleEmitter")
	e.Texture = Config.Textures.Puff
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(3, 5)
	e.Rate = amount
	e.Speed = NumberRange.new(1, 2.5)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.EmissionDirection = Enum.NormalId.Top
	e.LightInfluence = 0.8
	e.Parent = p
end

local function tree(parent, position, size, autumn)
	local base = at(position) * CFrame.Angles(0, random(0, 6), 0)
	local made = Build.mesh(type(autumn) == "string" and autumn or autumn and "DeadTree" or random(0, 1) < 0.5 and "TreeA" or "TreeB", base, size, parent)
	if made then
		made:AddTag("Sway")
		disc(parent, 9 * size, 1.7 * size, base * at(0, 4.5 * size, 0), DARKWOOD, { transparency = 1, shadow = false })
		return
	end
	disc(parent, 9 * size, 1.7 * size, base * at(0, 4.5 * size, 0), DARKWOOD)
	local color = autumn and rgb(150 + random(0, 40), 110, 190) or GREENS[math.floor(random(1, 3.99))]
	for i, blob in { { 0, 11, 0, 8.5 }, { 2.6, 9.4, 1, 6 }, { -2.4, 9.8, -1.4, 6.4 }, { 0.4, 14.4, 0.4, 5.6 } } do
		local s = blob[4] * size
		part(parent, Vector3.new(s, s * 0.85, s), base * at(blob[1] * size, blob[2] * size, blob[3] * size), color:Lerp(rgb(255, 255, 200), i == 4 and 0.18 or i * 0.03), { shape = "Egg", solid = false })
	end
end

local function pine(parent, position, size, snowy)
	local made = Build.mesh(snowy and "SnowPine" or "Pine", at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent)
	if made then
		made:AddTag("Sway")
		disc(parent, 9 * size, 1.5 * size, at(position) * at(0, 4.5 * size, 0), DARKWOOD, { transparency = 1, shadow = false })
		return
	end
	disc(parent, 5 * size, 1.5 * size, at(position) * at(0, 2.5 * size, 0), DARKWOOD)
	for i = 0, 4 do
		disc(parent, 2.4 * size, (9 - i * 1.7) * size, at(position) * at(0, (5 + i * 2.2) * size, 0), rgb(45 + i * 9, 115 + i * 11, 90 + i * 4), { solid = false })
	end
end

local function rock(parent, position, size, color)
	if Build.mesh(color and color ~= ROCK and "RockB" or "RockA", at(position) * CFrame.Angles(0, random(0, 6), 0), size * 1.2, parent) then
		part(parent, Vector3.new(size * 1.1, size * 1.1, size * 1.1), at(position) * at(0, size * 0.2, 0), ROCK, { shape = "Ball", transparency = 1, shadow = false })
		return
	end
	part(parent, Vector3.new(size * 1.3, size, size), at(position) * at(0, size * 0.25, 0) * CFrame.Angles(random(-0.3, 0.3), random(0, 6), random(-0.3, 0.3)), color or ROCK, { material = "Slate" })
end

local function crystal(parent, position, size, color)
	for i = -1, 1 do
		part(parent, Vector3.new(size * 0.45, size * (2.2 - math.abs(i) * 0.8), size * 0.45), at(position) * at(i * size * 0.45, size * 0.8, 0) * CFrame.Angles(0, i, -i * 0.4), color, { material = "Neon", transparency = 0.1, solid = false, shadow = false })
	end
end

local function lamp(parent, position, turn)
	local cf = at(position) * CFrame.Angles(0, turn or 0, 0)
	Build.mesh("Lantern", cf, 1, parent, { Glow = rgb(255, 205, 120) })
	disc(parent, 9, 0.8, cf * at(0, 4.5, 0), DARKROCK, { transparency = 1, shadow = false })
	local bulb = part(parent, Vector3.new(1, 1, 1), cf * at(0, 7, -2.2), rgb(255, 225, 150), { transparency = 1, solid = false, shadow = false, name = "Bulb" })
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 200, 120)
	light.Range = 26
	light.Brightness = 0.8
	light.Parent = bulb
	bulb:AddTag("Lamp")
end

local function fence(parent, from, to)
	local length = (to - from).Magnitude
	local count = math.max(1, math.floor(length / 6 + 0.5))
	for i = 0, count do
		part(parent, Vector3.new(0.9, 3.6, 0.9), at(from:Lerp(to, i / count)) * at(0, 1.8, 0), WOOD)
	end
	local middle = CFrame.lookAt(from:Lerp(to, 0.5), to)
	for _, y in { 1.4, 2.7 } do
		part(parent, Vector3.new(0.35, 0.6, length), middle * at(0, y, 0), rgb(180, 130, 90))
	end
end

local function ground(root)
	-- unseen walls keep players out of the water; not queryable, so Climb can't grip them
	for _, wall in { { 0, 192, 404, 4 }, { 0, -392, 404, 4 }, { 202, -100, 4, 584 }, { -202, -100, 4, 584 } } do
		local w = part(root, Vector3.new(wall[3], 120, wall[4]), at(wall[1], 60, wall[2]), WOOD, { transparency = 1, shadow = false, name = "Edge" })
		w.CanQuery = false
	end
end

-- scenery beyond the reachable island, fading into the haze
local function horizon(root)
	for x = -1, 1 do
		for z = -1, 1 do
			part(root, Vector3.new(2048, 1, 2048), at(x * 2048, -8, -100 + z * 2048), rgb(46, 132, 168), { solid = false, shadow = false, name = "Water" })
		end
	end
	local far = { solid = false, shadow = false, shape = "Egg" }
	local function hill(x, y, z, width, height, color, snowy)
		if Build.mesh(snowy and "MountainA" or "MountainB", at(x, y, z) * CFrame.Angles(0, random(0, 6), 0), Vector3.new(width * 1.5, height * 0.62, width * 1.3), root) then
			return
		end
		part(root, Vector3.new(width, height, width * 0.8), at(x, y, z) * CFrame.Angles(0, random(0, 6), 0), color, far)
	end
	local hasMeshes = Build.mesh("CloudA", at(0, 260, -900), 22, root) ~= nil
	if hasMeshes then
		for i = 1, 15 do
			local a = i / 15 * math.pi * 2
			local distance = random(500, 1300)
			Build.mesh(i % 2 == 0 and "CloudA" or "CloudB", at(math.cos(a) * distance, random(190, 330), -100 + math.sin(a) * distance) * CFrame.Angles(0, random(0, 6), 0), random(9, 22), root)
		end
	end
	-- mountain ranges: the farther ring is taller and bluer
	for ring = 1, 2 do
		local count = ring == 1 and 13 or 17
		for i = 1, count do
			local a = (i + random(-0.25, 0.25)) / count * math.pi * 2
			local distance = (ring == 1 and 950 or 1650) + random(-90, 90)
			local x, z = math.cos(a) * distance, -100 + math.sin(a) * distance
			local width, height = random(260, 420) * ring ^ 0.6, random(170, 330) * ring ^ 1.1
			local base = ring == 1 and rgb(92, 150, 120) or rgb(125, 155, 195)
			hill(x, -10, z, width, height, base, ring == 2 or height > 230)
			hill(x + width * 0.42, -10, z + width * 0.2, width * 0.75, height * 0.6, base:Lerp(rgb(150, 200, 140), 0.25))
			hill(x - width * 0.4, -10, z - width * 0.15, width * 0.7, height * 0.72, base:Lerp(rgb(80, 110, 130), 0.25))
			if height > 270 and not hasMeshes then
				hill(x, height * 0.29, z, width * 0.62, height * 0.44, rgb(240, 246, 255))
			end
		end
	end
	-- nearby islets with real detail
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + 0.35
		local center = Vector3.new(math.cos(a) * random(400, 560), 0, -100 + math.sin(a) * random(560, 700))
		local size = random(50, 95)
		disc(root, 5, size + 18, at(center) * at(0, -6, 0), rgb(245, 222, 165), { solid = false, shadow = false })
		disc(root, 6, size, at(center) * at(0, -5, 0), rgb(118, 190, 88), { solid = false, shadow = false })
		for _ = 1, 4 do
			local spot = center + Vector3.new(random(-0.3, 0.3) * size, -2, random(-0.3, 0.3) * size)
			if i % 3 == 0 then
				pine(root, spot, random(1.4, 2.2))
			else
				tree(root, spot, random(1.3, 2))
			end
		end
	end
	-- lighthouse
	local l = at(330, -2, 90)
	disc(root, 6, 60, l * at(0, -3, 0), DARKROCK, { solid = false, shadow = false })
	for i = 0, 5 do
		disc(root, 11, 17 - i * 1.5, l * at(0, 5 + i * 11, 0), i % 2 == 0 and rgb(250, 250, 250) or rgb(225, 75, 70), { solid = false, shadow = false })
	end
	disc(root, 1.5, 15, l * at(0, 66, 0), DARKROCK, { solid = false, shadow = false })
	disc(root, 6, 7, l * at(0, 69, 0), rgb(255, 235, 150), { solid = false, shadow = false, material = "Neon" })
	disc(root, 2, 10, l * at(0, 73, 0), rgb(225, 75, 70), { solid = false, shadow = false })
	-- sailing boats and balloons
	for _, spot in { { -330, 60 }, { 300, -330 }, { -380, -320 }, { 60, 380 } } do
		local b = at(spot[1], -6, spot[2]) * CFrame.Angles(0, random(0, 6), 0)
		part(root, Vector3.new(9, 6, 26), b * at(0, 1.5, 0), WOOD, far)
		part(root, Vector3.new(0.8, 26, 0.8), b * at(0, 16, 0), DARKWOOD, { solid = false, shadow = false })
		part(root, Vector3.new(0.5, 18, 12), b * at(0, 17, 6.5) * CFrame.Angles(0, math.pi, 0), rgb(255, 250, 240), { solid = false, shadow = false, shape = "Wedge" })
	end
	for i, spot in { { -260, 150, -60 }, { 290, 190, -200 }, { -120, 230, -560 }, { 160, 170, 330 } } do
		local b = at(spot[1], spot[2], spot[3])
		local color = PLOT_TINTS[i * 2]
		part(root, Vector3.new(34, 40, 34), b, color, far)
		part(root, Vector3.new(35, 9, 35), b * at(0, 2, 0), rgb(255, 250, 235), far)
		part(root, Vector3.new(6, 5, 6), b * at(0, -29, 0), WOOD, { solid = false, shadow = false })
		for _, side in { -1, 1 } do
			part(root, Vector3.new(0.4, 12, 0.4), b * at(side * 3, -21.5, 0), DARKWOOD, { solid = false, shadow = false })
		end
	end
end

local function path(root, width, from, to, y)
	local middle = CFrame.lookAt(from:Lerp(to, 0.5), to)
	part(root, Vector3.new(width, 0.3, (to - from).Magnitude), middle * at(0, y or 0, 0), PATH, { material = "Sand", shadow = false })
	disc(root, 0.3, width, at(to) * at(0, y or 0, 0), PATH, { material = "Sand", shadow = false })
end

local function town(root)
	path(root, 14, Vector3.new(0, 0, 176), Vector3.new(0, 0, World.Border), 0)
	path(root, 12, Vector3.new(-178, 0, 110), Vector3.new(178, 0, 110), 0.02)
	path(root, 12, Vector3.new(-178, 0, 50), Vector3.new(178, 0, 50), 0.04)
	disc(root, 0.4, 66, at(0, 0.05, 8), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })

	-- fountain
	local f = at(-50, 0, 2)
	disc(root, 0.4, 40, at(-50, 0.04, 2), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })
	path(root, 9, Vector3.new(-24, 0, 6), Vector3.new(-36, 0, 3), 0.06)
	disc(root, 2.4, 20, f * at(0, 1.2, 0), rgb(205, 205, 220))
	disc(root, 0.3, 17.5, f * at(0, 2.4, 0), rgb(110, 205, 245), { solid = false, shadow = false, material = "Glass", transparency = 0.25 }).Reflectance = 0.35
	disc(root, 7, 3, f * at(0, 3.5, 0), rgb(205, 205, 220))
	disc(root, 0.9, 9, f * at(0, 7, 0), rgb(215, 215, 230))
	disc(root, 0.2, 7.6, f * at(0, 7.5, 0), rgb(110, 205, 245), { solid = false, shadow = false })
	Build.egg("Tower", f * at(0, 10, 0), 1.2, root)
	vapor(root, Vector3.new(-50, 3, 2), Vector3.new(14, 1, 14), rgb(225, 240, 255), 5)

	-- the winners' podium, facing the homes
	local p = World.Podium
	disc(root, 0.5, 46, p * at(0, 0.1, 0), rgb(120, 116, 140), { material = "Slate", shadow = false })
	stain(root, "Rune", p.X, p.Z, 40, 0, rgb(255, 214, 120)).CFrame *= at(0, 0.35, 0)
	Build.mesh("Podium", p, 1, root, { Glow = rgb(255, 214, 120) })
	for i, x in { 0, 10.4, -10.4 } do
		local height = ({ 6, 4, 2.8 })[i]
		disc(root, height, ({ 9.6, 9, 9 })[i], p * at(x, height / 2, 0), DARKROCK, { transparency = 1, shadow = false })
	end
	-- the live ranking stands beside it, turned toward the crossroads
	disc(root, 0.4, 40, at(50, 0.04, 2), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })
	path(root, 9, Vector3.new(24, 0, 6), Vector3.new(36, 0, 3), 0.06)
	local b = at(50, 0.2, -4) * CFrame.Angles(0, math.pi - 0.3, 0)
	Build.mesh("Scoreboard", b, 1, root, { Glow = rgb(255, 170, 70) })
	part(root, Vector3.new(31, 19, 2.4), b * at(0, 9.5, 0), DARKWOOD, { transparency = 1, shadow = false })
	local screen = part(root, Vector3.new(26, 13, 0.9), b * at(0, 11, 0), rgb(24, 22, 38), { solid = false, shadow = false, name = "Ranking" })
	screen:AddTag("Ranking")
	for _, side in { -1, 1 } do
		cloth(root, b * at(side * 17.4, 18.6, 0), 3, 10, side < 0 and rgb(190, 50, 60) or rgb(60, 80, 180), "Banner")
		part(root, Vector3.new(4, 0.4, 0.4), b * at(side * 17.2, 18.7, 0), DARKWOOD, { solid = false, shadow = false })
	end

	-- the duel ring, open toward town
	local r = at(World.Ring)
	path(root, 9, Vector3.new(110, 0, 5), World.Ring - Vector3.new(24, 0, 0), 0.05)
	disc(root, 0.4, World.RingSize * 2 + 5, r * at(0, 0.05, 0), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })
	disc(root, 0.4, World.RingSize * 2, r * at(0, 0.12, 0), rgb(96, 88, 120), { material = "Slate", shadow = false })
	disc(root, 0.4, 10, r * at(0, 0.16, 0), rgb(150, 60, 70), { material = "Slate", shadow = false })
	stain(root, "Rune", World.Ring.X, World.Ring.Z, 40, 0, rgb(255, 120, 90)).CFrame *= at(0, 0.34, 0)
	for i = 0, 11 do
		local post = r * CFrame.Angles(0, (i + 0.5) / 12 * math.pi * 2, 0) * at(-World.RingSize - 2.4, 0, 0)
		if i % 3 == 0 then
			Build.mesh("Lantern", post * CFrame.Angles(0, -math.pi / 2, 0), 0.9, root, { Glow = rgb(255, 130, 80) })
		else
			Build.mesh("Thorn", post * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(6, 6.5, 6), root, { Trim = i % 2 == 0 and rgb(240, 225, 195) or rgb(70, 60, 90) })
		end
	end
	for _, side in { -1, 1 } do -- a gate with banners on the side facing town
		local g = r * at(-World.RingSize - 5, 0, side * 6.5)
		part(root, Vector3.new(1.6, 13, 1.6), g * at(0, 6.5, 0), DARKWOOD)
		cloth(root, g * CFrame.Angles(0, math.pi / 2, 0) * at(side * -2, 10.6, 0.9), 2.4, 6, side < 0 and rgb(200, 60, 60) or rgb(60, 95, 200), "Banner")
		local bench = r * at(0, 0, side * (World.RingSize + 6))
		part(root, Vector3.new(12, 0.6, 2.4), bench * at(0, 1.7, 0), WOOD)
		part(root, Vector3.new(0.6, 1.5, 2), bench * at(-5, 0.75, 0), DARKROCK)
		part(root, Vector3.new(0.6, 1.5, 2), bench * at(5, 0.75, 0), DARKROCK)
	end
	local arch = part(root, Vector3.new(1.8, 1.8, 16), r * at(-World.RingSize - 5, 13.6, 0), DARKWOOD)
	Build.label(arch, "DUEL RING", 2.6, rgb(255, 220, 150))

	-- townsfolk, each at a stall with a striped awning
	for opens, npc in World.Npcs do
		local c = at(npc.position) * CFrame.Angles(0, opens == "train" and 2.5 or math.pi, 0)
		local tint = opens == "shop" and rgb(205, 70, 80) or opens == "quests" and rgb(70, 105, 190) or rgb(80, 150, 85)
		disc(root, 0.4, 17, c * at(0, 0.06, 0), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })
		for _, x in { -5, 5 } do
			part(root, Vector3.new(0.6, 9, 0.6), c * at(x, 4.5, 3.4), DARKWOOD)
			part(root, Vector3.new(0.6, 7.6, 0.6), c * at(x, 3.8, -2.6), DARKWOOD)
			Build.mesh("Lantern", c * at(x, 5.6, -3.1), 0.7, root, { Glow = rgb(255, 205, 120) })
		end
		for i = 0, 6 do
			part(root, Vector3.new(1.7, 0.25, 7.6), c * at(-5.1 + i * 1.7, 8.3, 0.2) * CFrame.Angles(-0.23, 0, 0), i % 2 == 0 and tint or rgb(250, 240, 220), { material = "Fabric" })
			part(root, Vector3.new(1.7, 1.1, 0.2), c * at(-5.1 + i * 1.7, 6.95, -3.5), i % 2 == 0 and tint or rgb(250, 240, 220), { material = "Fabric", solid = false })
		end
		part(root, Vector3.new(10, 5.4, 0.4), c * at(0, 2.7, 3.5), WOOD, { material = "WoodPlanks" })
		for _, crate in { { -4, 1.1, 1.6, 2.2 }, { 4.1, 0.9, 1.8, 1.8 }, { -3.8, 2.9, 1.8, 1.4 } } do
			part(root, Vector3.new(crate[4], crate[4], crate[4]), c * at(crate[1], crate[2], crate[3]) * CFrame.Angles(0, crate[1], 0), WOOD, { material = "WoodPlanks" })
		end
		if opens == "shop" then
			Build.egg("Cave", c * at(4.1, 2.8, 1.8), 0.45, root)
			Build.egg("Meadow", c * at(-3.8, 4.5, 1.8), 0.4, root)
		end
		local spot = part(root, Vector3.one, c * at(0, 0.3, -1.3), tint, { transparency = 1, solid = false, shadow = false, name = "Npc" })
		spot:SetAttribute("Beast", npc.beast)
		spot:SetAttribute("Grow", npc.grow)
		spot:SetAttribute("Opens", opens)
		spot:SetAttribute("Calm", true)
		spot:AddTag("Critter")
		spot:AddTag("Npc")
		Build.label(spot, `{npc.name}\n{npc.job}`, 10.4, rgb(255, 240, 200))
	end

	for i = 0, 7 do -- between the roads, never on them
		local a = i / 8 * math.pi * 2 + math.pi / 8
		lamp(root, Vector3.new(math.cos(a) * 31, 0, 8 + math.sin(a) * 31), -a + math.pi / 2)
	end
	for _, side in { -1, 1 } do
		local bench = at(-50 + side * 15, 0, 2) * CFrame.Angles(0, side * math.pi / 2, 0)
		part(root, Vector3.new(7, 0.5, 2), bench * at(0, 1.8, 0), WOOD)
		part(root, Vector3.new(7, 1.8, 0.4), bench * at(0, 3.2, 1), WOOD)
		part(root, Vector3.new(0.5, 1.6, 1.8), bench * at(-2.8, 0.8, 0), DARKROCK)
		part(root, Vector3.new(0.5, 1.6, 1.8), bench * at(2.8, 0.8, 0), DARKROCK)
	end

	for _, x in { -110, 110 } do
		lamp(root, Vector3.new(x + 8, 0, 20), math.pi / 2)
		lamp(root, Vector3.new(x - 8, 0, -12), -math.pi / 2)
	end
	for _, x in { -150, -90, -30, 30, 90, 150 } do -- street lights between the rows of homes
		lamp(root, Vector3.new(x + 28, 0, 102), x % 60 == 0 and 0 or 0.4)
	end

	-- border fence with three gates
	local gates = { -110, 0, 110 }
	local edges = { -196, -124, -96, -14, 14, 96, 124, 196 }
	for i = 1, #edges, 2 do
		fence(root, Vector3.new(edges[i], 0, World.Border), Vector3.new(edges[i + 1], 0, World.Border))
	end
	for _, x in gates do
		local g = at(x, 0, World.Border)
		for _, side in { -1, 1 } do
			part(root, Vector3.new(2.4, 15, 2.4), g * at(side * 14, 7.5, 0), WOOD)
			part(root, Vector3.new(3.2, 1, 3.2), g * at(side * 14, 15.4, 0), DARKWOOD)
			part(root, Vector3.new(1.4, 1.4, 1.4), g * at(side * 14, 16.6, 0), rgb(255, 120, 60), { shape = "Ball", material = "Neon", solid = false, shadow = false })
		end
		for _, side in { -1, 1 } do
			cloth(root, g * at(side * 10.5, 12.4, 1.1), 3, 6.5, rgb(170, 45, 50), "Banner")
		end
		part(root, Vector3.new(32, 2, 1.8), g * at(0, 13.4, 0), DARKWOOD)
		local board = part(root, Vector3.new(15, 4, 1), g * at(0, 11, 0), rgb(190, 60, 55), { solid = false })
		Build.label(board, "⚠ THE WILD ⚠", 0, rgb(255, 235, 200)).Parent.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
		if x ~= 0 then
			path(root, 10, Vector3.new(x, 0, 50), Vector3.new(x, 0, World.Border - 14), 0.03)
		end
	end
end

local function plots(root)
	local result = {}
	for i = 1, Config.PlotCount do
		local column, row = (i - 1) % 6, math.floor((i - 1) / 6)
		local center = Vector3.new(-150 + column * 60, 0, 80 + row * 60)
		local c, tint = at(center), PLOT_TINTS[i]
		local m = Build.model("Plot" .. i, root)
		part(m, Vector3.new(46, 0.6, 46), c * at(0, 0.1, 0), tint:Lerp(rgb(255, 255, 255), 0.25), { name = "Trim", shadow = false })
		local floor = part(m, Vector3.new(43, 0.6, 43), c * at(0, 0.2, 0), rgb(150, 210, 110), { material = "Grass", name = "Floor", shadow = false })
		part(m, Vector3.new(6, 0.6, 30), c * at(0, 0.26, -7), PATH, { material = "Sand", shadow = false })
		fence(m, center + Vector3.new(-22, 0, 22), center + Vector3.new(22, 0, 22))
		for _, side in { -1, 1 } do
			fence(m, center + Vector3.new(side * 22, 0, -22), center + Vector3.new(side * 22, 0, 22))
			fence(m, center + Vector3.new(side * 22, 0, -22), center + Vector3.new(side * 6, 0, -22))
			part(m, Vector3.new(1.4, 6, 1.4), c * at(side * 5.5, 3, -22), tint)
			part(m, Vector3.new(1.8, 1.8, 1.8), c * at(side * 5.5, 6.8, -22), rgb(255, 255, 255), { shape = "Ball" })
		end
		local slots = {}
		local stands = {}
		for slot = 1, Rules.STANDS do
			local side = slot % 2 == 1 and -1 or 1
			local base = c * at(side * 15.4, 0, -12 + math.floor((slot - 1) / 2) * 13)
			disc(m, 0.7, 8.6, base * at(0, 0.7, 0), rgb(205, 205, 220))
			disc(m, 1.4, 7, base * at(0, 1.1, 0), rgb(235, 235, 245))
			disc(m, 0.3, 6.1, base * at(0, 1.85, 0), tint, { shadow = false })
			-- beasts look toward the path in the middle
			slots[slot] = base * at(0, 2, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
			-- its owner chooses who stands here (client/Stands)
			local sign = part(m, Vector3.one, base * at(side * -3, 3, 0), tint, { transparency = 1, solid = false, shadow = false, name = "Stand" })
			sign:SetAttribute("Slot", slot)
			sign:AddTag("Stand")
			stands[slot] = sign
			for k = -1, 1 do
				Build.mesh(k == 0 and "Tuft" or "TuftFlower", base * at(side * 2, -0.1, 5.8 + k * 1.1) * CFrame.Angles(0, k * 2 + slot, 0), 0.6, m)
			end
		end
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.Transparency = 1
		spawn.Size = Vector3.new(5, 0.4, 5)
		spawn.CFrame = c * at(0, 0.9, 0)
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Parent = m
		Build.mesh("Flagpole", c * at(19, 0, 18.5), 1, m)
		cloth(m, c * at(18.8, 15.6, 18.5), 4, 7, tint, "Flag")
		local board = part(m, Vector3.new(4.5, 3, 0.5), c * at(9, 4, 5), WOOD, { name = "Board" })
		part(m, Vector3.new(0.7, 3, 0.7), c * at(9, 1.5, 5), DARKWOOD)
		part(m, Vector3.new(1.6, 1.6, 0.3), c * at(9, 4.1, 4.7) * CFrame.Angles(0, 0, math.pi / 4), rgb(255, 215, 90), { solid = false })
		result[i] = { center = center, floor = floor, spawn = spawn, board = board, slots = slots, stands = stands, house = c * at(0, 0.4, 13.5), tint = tint, sign = Build.label(floor, "Empty plot", 13) }
	end
	return result
end

local function wild(root)
	path(root, 10, Vector3.new(0, 0, World.Border), Vector3.new(0, 0, -130), 0.05)

	-- the Guardian's lair
	disc(root, 0.4, 52, at(World.Lair) * at(0, 0.1, 0), rgb(120, 110, 120), { material = "Slate", shadow = false })
	disc(root, 0.4, 30, at(World.Lair) * at(0, 0.2, 0), rgb(90, 80, 95), { material = "Slate", shadow = false })
	stain(root, "Rune", World.Lair.X, World.Lair.Z, 50, 0, rgb(255, 110, 50)).CFrame *= at(0, 0.45, 0)
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2 + 0.3
		local base = at(World.Lair) * CFrame.Angles(0, a, 0) * at(0, 0, 27)
		local height = random(8, 17)
		part(root, Vector3.new(4.5, height, 3), base * at(0, height / 2 - 0.5, 0) * CFrame.Angles(random(-0.1, 0.1), 0, random(-0.12, 0.12)), ROCK, { material = "Slate" })
		part(root, Vector3.new(1.6, 1.6, 0.3), base * at(0, height * 0.6, -1.6), rgb(255, 120, 60), { material = "Neon", solid = false, shadow = false })
	end

	-- where each area's boss waits: a ring of broken teeth around a burning rune
	for name, zone in Journey.Zones do
		local color = Config.Creatures[zone.beast].glow
		disc(root, 0.4, 32, at(zone.arena) * at(0, 0.02, 0), Zones.Colors[Zones.surface(zone.arena.X, zone.arena.Z)]:Lerp(DARKROCK, 0.6), { material = "Slate", shadow = false })
		stain(root, "Rune", zone.arena.X, zone.arena.Z, 31, 0, color).CFrame *= at(0, 0.32, 0)
		for i = 0, 7 do
			local base = at(zone.arena) * CFrame.Angles(0, i / 8 * math.pi * 2 + 0.2, 0) * at(0, 0, 17.5)
			local height = random(2.5, 5.5)
			local tooth = Build.mesh("RockA", base * at(0, height / 2 - 0.4, 0) * CFrame.Angles(random(0.1, 0.3), random(-0.4, 0.4), 0), 1, root)
			for _, p in tooth and tooth:GetChildren() or {} do -- a boulder pulled up into a standing stone
				p.Size = Vector3.new(2.4, height * 1.15, 2.1)
				p.Color = color:Lerp(Color3.new(1, 1, 1), 0.55)
			end
			part(root, Vector3.new(1.8, height, 1.5), base * at(0, height / 2 - 0.4, 0), DARKROCK, { material = "Slate", transparency = tooth and 1 or 0, shadow = not tooth })
			if i % 2 == 0 then
				part(root, Vector3.new(0.7, 0.7, 0.2), base * at(0, height * 0.6, -0.75) * CFrame.Angles(0, 0, math.pi / 4), color, { material = "Neon", solid = false, shadow = false })
			end
		end
	end

	for _, nest in World.Nests do
		local p = nest.position
		if nest.kind == "Cave" then
			local c = at(p)
			local sculpted = Build.mesh(p.X < -56 and "CaveFrost" or p.X > 48 and "CaveCanyon" or "Cave", c, 1, root) ~= nil
			local function part(parent, size, cf, color, options) -- the blocks become unseen colliders
				options = options or {}
				if sculpted then
					options.transparency = 1
					options.shadow = false
				end
				return Build.part(parent, size, cf, color, options)
			end
			part(root, Vector3.new(34, 18, 6), c * at(0, 8, -15), DARKROCK, { material = "Slate" })
			for _, side in { -1, 1 } do
				part(root, Vector3.new(6, 17, 28), c * at(side * 15, 7.5, -3) * CFrame.Angles(0, 0, side * 0.08), DARKROCK, { material = "Slate" })
				part(root, Vector3.new(8, 11, 9), c * at(side * 17, 4, 12) * CFrame.Angles(0.1, side * 0.5, side * 0.15), ROCK, { material = "Slate" })
				crystal(root, p + Vector3.new(side * 10, 0, 9), 2.6, side < 0 and rgb(110, 200, 255) or rgb(190, 130, 255))
				crystal(root, p + Vector3.new(side * 9, 0, -9), 3.4, rgb(120, 170, 255))
			end
			part(root, Vector3.new(38, 6, 32), c * at(0, 18, -3), DARKROCK, { material = "Slate" })
			part(root, Vector3.new(26, 5, 20), c * at(-2, 22.5, -5) * CFrame.Angles(0, 0.3, 0.05), ROCK, { material = "Slate" })
			part(root, Vector3.new(30, 0.8, 24), c * at(1, 21.4, -4), rgb(95, 150, 75), { material = "Grass" })
			vapor(root, p + Vector3.new(0, 1, 0), Vector3.new(22, 1, 20), rgb(190, 215, 255), 4)
		elseif nest.kind == "Tower" then
			local c = at(p.X, 0, p.Z)
			local brick, dark = rgb(190, 175, 205), rgb(140, 125, 165)
			disc(root, 4, 32, c * at(0, 2, 0), dark, { material = "Slate" })
			disc(root, 37, 25, c * at(0, 18.5, 0), brick, { material = "Brick" })
			-- years of weather on the walls
			for i = 0, 5 do
				local wall = part(root, Vector3.new(11, 15, 0.1), c * CFrame.Angles(0, i / 6 * math.pi * 2 + 0.3, 0) * at(0, i % 2 == 0 and 29 or 17, -12.62), brick, { transparency = 1, solid = false, shadow = false, name = "Stain" })
				decal(wall, "Front", i % 3 == 2 and "Cracks" or "Grime")
			end
			for _, y in { 13, 25 } do
				disc(root, 1.4, 26.4, c * at(0, y, 0), dark, { material = "Slate" })
			end
			disc(root, 3, 30, c * at(0, 38.4, 0), dark, { material = "Slate" })
			for i = 0, 9 do
				local base = c * CFrame.Angles(0, i / 10 * math.pi * 2, 0)
				part(root, Vector3.new(4, 3.4, 2), base * at(0, 41.4, 13.6), brick, { material = "Brick" })
				if i % 2 == 0 then
					part(root, Vector3.new(2.4, 4.5, 0.5), base * at(0, 31, 12.5), rgb(255, 205, 110), { material = "Neon", solid = false, shadow = false })
					cloth(root, base * CFrame.Angles(0, 0.31, 0) * at(0, 36.2, 13.6), 3.4, 13, p.X < 0 and rgb(200, 70, 40) or rgb(110, 70, 190), "Banner")
				end
			end
		end
		-- twig nest
		local c = at(p)
		disc(root, 0.8, 6.4, c * at(0, 0.4, 0), DARKWOOD, { solid = false })
		for i = 0, 13 do
			part(root, Vector3.new(4.4, 0.7, 0.7), c * CFrame.Angles(0, i / 14 * math.pi * 2, 0) * at(0, 0.7 + i % 3 * 0.45, 3.5) * CFrame.Angles(0, 0.2, i % 2 * 0.3 - 0.15), i % 2 == 0 and WOOD or DARKWOOD, { solid = false, shadow = false })
		end
	end
end

local function scenery(root)
	local function clear(x, z, room)
		if (Vector3.new(x, 0, z) - World.Ring).Magnitude < World.RingSize + 10 + room or x > 100 and x < 130 and math.abs(z - 5) < 7 + room then
			return false
		end
		for _, nest in World.Nests do
			if (Vector3.new(nest.position.X, 0, nest.position.Z) - Vector3.new(x, 0, z)).Magnitude < room + 20 then
				return false
			end
		end
		return (Vector3.new(x, 0, z) - World.Lair).Magnitude > room + 30 and math.abs(x) > room + 7 and math.abs(math.abs(x) - 110) > (z > -62 and room + 8 or 0) and math.abs(z - World.Border) > room + 3
	end
	local clearNests = clear
	clear = function(x, z, room) -- boss grounds stay open too
		for _, zone in Journey.Zones do
			if (zone.arena - Vector3.new(x, 0, z)).Magnitude < room + 17 then
				return false
			end
		end
		return clearNests(x, z, room)
	end
	local function dry(x, z, room)
		for _, p in Zones.Ponds do
			if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.r + room) ^ 2 then
				return false
			end
		end
		return math.abs(x) < 182
	end
	local function spot(x, z, sink)
		return Vector3.new(x, Zones.height(x, z) - (sink or 0.3), z)
	end
	-- { chance, how much room it needs, what to place }
	local PLANTS = {
		Meadow = {
			{ 0.6, 5, function(p) tree(root, p, random(0.8, 1.5)) end },
			{ 0.75, 3, function(p) prop(root, "Log", p, random(0.7, 1.1)) end },
			{ 1, 2, function(p) rock(root, p, random(1.5, 4)) end },
		},
		Blossom = {
			{ 0.85, 5, function(p) tree(root, p, random(0.8, 1.5), "TreeC") end },
			{ 1, 2, function(p) rock(root, p, random(1.5, 4)) end },
		},
		Marsh = {
			{ 0.4, 5, function(p) tree(root, p, random(0.8, 1.4), "Willow") end },
			{ 0.8, 1, function(p) prop(root, "Reeds", p, random(0.6, 1)) end },
			{ 0.9, 3, function(p) prop(root, "Log", p, random(0.7, 1.1)) end },
			{ 1, 2, function(p) rock(root, p, random(1.5, 3.5)) end },
		},
		Frost = {
			{ 0.6, 5, function(p) pine(root, p, random(0.9, 1.7), true) end },
			{ 0.8, 3, function(p) prop(root, "IceShard", p, random(0.5, 1.4)) end },
			{ 1, 2, function(p) rock(root, p, random(1.5, 5)) end },
		},
		Hollow = {
			{ 0.5, 5, function(p) pine(root, p, random(1, 1.8)) end },
			{ 0.68, 7, function(p) prop(root, "Ruin", p, random(0.7, 1.1)) end },
			{ 0.8, 5, function(p)
				local size = random(0.6, 1.3)
				Build.mesh("Spire", at(p) * CFrame.Angles(0, random(0, 6), 0), size, root)
				disc(root, 8 * size, 4.5 * size, at(p) * at(0, 4 * size, 0), DARKROCK, { transparency = 1, shadow = false })
			end },
			{ 1, 2, function(p) rock(root, p, random(1.5, 5)) end },
		},
		Canyon = {
			{ 0.55, 4, function(p) prop(root, "CrystalA", p, random(0.5, 1.7), { Glow = random(0, 1) < 0.5 and rgb(120, 220, 255) or rgb(255, 130, 230) }) end },
			{ 0.75, 5, function(p)
				local size = random(0.6, 1.4)
				Build.mesh("Spire", at(p) * CFrame.Angles(0, random(0, 6), 0), size, root)
				disc(root, 8 * size, 4.5 * size, at(p) * at(0, 4 * size, 0), DARKROCK, { transparency = 1, shadow = false })
			end },
			{ 1, 2, function(p) rock(root, p, random(2, 5), rgb(175, 120, 140)) end },
		},
		Ember = {
			{ 0.4, 4, function(p) prop(root, "LavaRock", p, random(0.6, 1.5), { Glow = rgb(255, 105, 30) }) end },
			{ 0.7, 5, function(p)
				local size = random(0.6, 1.6)
				Build.mesh("Spire", at(p) * CFrame.Angles(0, random(0, 6), 0), size, root)
				disc(root, 8 * size, 4.5 * size, at(p) * at(0, 4 * size, 0), DARKROCK, { transparency = 1, shadow = false })
			end },
			{ 1, 5, function(p) tree(root, p, random(0.7, 1.2), true) end },
		},
		Moor = {
			{ 0.45, 5, function(p) tree(root, p, random(0.8, 1.5), true) end },
			{ 0.85, 3, function(p) prop(root, "Mushroom", p, random(0.6, 1.8), { Glow = random(0, 1) < 0.5 and rgb(110, 255, 220) or rgb(200, 130, 255) }) end },
			{ 1, 7, function(p) prop(root, "Ruin", p, random(0.6, 1)) end },
		},
	}
	for _ = 1, 430 do
		local x, z, roll = random(-186, 186), random(-370, -48), random(0, 1)
		for _, plant in PLANTS[Zones.at(x, z)] or {} do
			if roll <= plant[1] then
				if clear(x, z, plant[2]) and dry(x, z, plant[2]) then
					plant[3](spot(x, z))
				end
				break
			end
		end
	end
	-- ground cover
	local COVER = { Town = "TuftFlower", Meadow = "TuftFlower", Blossom = "Tuft", Marsh = "Tuft", Hollow = "TuftDead", Moor = "TuftDead" }
	for i = 1, 420 do
		local x, z = random(-186, 186), random(-370, 46)
		local kind = COVER[Zones.at(x, z)]
		if kind and clear(x, z, 0) and dry(x, z, 1) and (z < World.Border or Vector3.new(x, 0, z - 8).Magnitude > 34 and Vector3.new(math.abs(x) - 50, 0, z - 2).Magnitude > 22) and math.abs(math.abs(x) - 110) > 6 and z < 42 then
			local m = prop(root, i % 3 == 0 and kind == "TuftFlower" and "Tuft" or kind, spot(x, z, 0.1), random(0.4, 0.75))
			for _, piece in m and m:GetChildren() or {} do
				piece.CastShadow = false
			end
		end
	end
	-- worn and littered patches, so no stretch of ground repeats
	local WEAR = { Town = "Leaves", Meadow = "Leaves", Blossom = "Leaves", Marsh = "Moss", Hollow = "Moss", Canyon = "Cracks", Ember = "Lava", Moor = "Cracks" }
	for _ = 1, 150 do
		local x, z = random(-180, 180), random(-370, 40)
		local texture = WEAR[Zones.at(x, z)]
		-- only where it's level enough for a flat picture
		if texture and dry(x, z, 8) and Zones.height(x, z) < 0.1 and Zones.height(x + 5, z) < 0.1 and Zones.height(x, z + 5) < 0.1 then
			local size = random(9, 20)
			if clear(x, z, size / 2 - 8) then
				stain(root, texture, x, z, size, random(0, 6), texture == "Leaves" and Zones.at(x, z) == "Blossom" and rgb(255, 170, 200) or nil)
			end
		end
	end
	for _, p in Zones.Ponds do
		if not p.frozen then
			for _ = 1, 3 do
				local a = random(0, 6)
				prop(root, "Lily", Vector3.new(p.x + math.cos(a) * p.r * 0.45, -0.66, p.z + math.sin(a) * p.r * 0.45), random(0.9, 1.4))
			end
			for i = 1, 6 do
				local a = i + random(0, 0.8)
				local x, z = p.x + math.cos(a) * (p.r - 1), p.z + math.sin(a) * (p.r - 1)
				prop(root, "Reeds", spot(x, z), random(0.6, 1))
			end
		end
	end
	-- steaming cracks in the wastes
	for _, p in { { -150, -320 }, { -125, -350 }, { -30, -345 }, { -20, -300 }, { -160, -365 } } do
		vapor(root, Vector3.new(p[1], 1, p[2]), Vector3.new(8, 1, 8), rgb(120, 90, 85), 4)
		stain(root, "Lava", p[1], p[2], 16, p[1])
	end
	for _, corner in { { -82, 0 }, { -85, 28 }, { 84, -8 }, { 82, 26 }, { -150, 10 }, { -48, 32 }, { -180, -15 }, { 180, -18 }, { -188, 180 }, { 188, 180 } } do
		tree(root, Vector3.new(corner[1], 0, corner[2]), random(0.9, 1.3))
	end
end

function World.build(parent)
	local root = Build.model("Island", parent)
	ground(root)
	horizon(root)
	town(root)
	local result = plots(root)
	wild(root)
	scenery(root)
	return result
end

return World
