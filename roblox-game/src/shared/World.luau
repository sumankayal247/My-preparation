-- Builds the island. Town is south (+Z), the wild is north (-Z).
local Build = require("./Build")
local Combat = require("./Combat")
local Config = require("./Config")
local Zones = require("./Zones")
local Journey = require("./Journey")
local Nature = require("./Nature")
local Rules = require("./Rules")

local World = { Border = -40, Lair = Vector3.new(40, 0, -680), Titan = Vector3.new(-40, 0, -210), Ring = Vector3.new(150, 0, 5), RingSize = 22, Podium = CFrame.new(0, 0.3, 10) * CFrame.Angles(0, math.pi, 0) }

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
	{ kind = "Meadow", position = Vector3.new(-45, 0, -92) },
	{ kind = "Meadow", position = Vector3.new(60, 0, -95) },
	{ kind = "Meadow", position = Vector3.new(-50, 0, -375) },
	{ kind = "Meadow", position = Vector3.new(-250, 0, -115) },
	{ kind = "Meadow", position = Vector3.new(-500, 0, -215) },
	{ kind = "Meadow", position = Vector3.new(310, 0, -120) },
	{ kind = "Meadow", position = Vector3.new(530, 0, -185) },
	{ kind = "Cave", position = Vector3.new(-575, 0, -560) },
	{ kind = "Cave", position = Vector3.new(-250, 0, -720) },
	{ kind = "Cave", position = Vector3.new(150, 0, -620) },
	{ kind = "Cave", position = Vector3.new(560, 0, -500) },
	{ kind = "Cave", position = Vector3.new(270, 0, -730) },
	{ kind = "Tower", position = Vector3.new(-120, 40, -1110) },
	{ kind = "Tower", position = Vector3.new(-570, 40, -990) },
	{ kind = "Tower", position = Vector3.new(130, 40, -1180) },
	{ kind = "Tower", position = Vector3.new(560, 40, -950) },
}

for _, nest in World.Nests do
	Zones.keepFlat(nest.position.X, nest.position.Z, 24)
	Zones.keepBare(nest.position.X, nest.position.Z, 9)
end
Zones.keepFlat(World.Lair.X, World.Lair.Z, 36)
Zones.keepFlat(World.Titan.X, World.Titan.Z, 18)
-- the people in town; opens = the panel they show
World.Npcs = {
	shop = { name = "Mira", job = "Trader", position = Vector3.new(-31, 0, 37), says = "Shiny things for shiny coins!" },
	quests = { name = "Rook", job = "Hunt Master", position = Vector3.new(31, 0, 37), says = "The curse won't hunt itself." },
	smith = { name = "Brynn", job = "Weaponsmith", position = Vector3.new(-60, 0, 36), says = "Steel has a price. A high one." },
	train = { name = "Fen", job = "Trainer", position = Vector3.new(26, 0, -27), says = "Again! Faster!" },
}
for _, zone in Journey.Zones do
	Zones.keepFlat(zone.arena.X, zone.arena.Z, 27) -- room to dodge
end

local random, decal, stain, tree, pine, prop = Nature.random, Nature.decal, Nature.stain, Nature.tree, Nature.pine, Nature.prop

-- cloth hung or flown by each player's device; right is the edge that stays straight
local function cloth(parent, cf, width, length, color, kind)
	local p = part(parent, Vector3.new(0.2, 0.2, 0.2), cf, color, { transparency = 1, solid = false, shadow = false, name = "Cloth" })
	p:SetAttribute("Width", width)
	p:SetAttribute("Length", length)
	p:SetAttribute("Kind", kind)
	p:AddTag("Cloth")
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
	for _, wall in { { 0, 192, 404, 4 }, { 0, -1326, 1332, 4 }, { 202, 70, 4, 244 }, { -202, 70, 4, 244 }, { 434, -50, 464, 4 }, { -434, -50, 464, 4 }, { 666, -688, 4, 1276 }, { -666, -688, 4, 1276 } } do
		local w = part(root, Vector3.new(wall[3], 180, wall[4]), at(wall[1], 80, wall[2]), WOOD, { transparency = 1, shadow = false, name = "Edge" })
		w.CanQuery = false
	end
end

-- scenery beyond the reachable island, fading into the haze
local function horizon(root)
	local MIDDLE = -600
	for x = -1, 1 do
		for z = -1, 1 do
			part(root, Vector3.new(2048, 1, 2048), at(x * 2048, -8, MIDDLE + z * 2048), rgb(46, 132, 168), { solid = false, shadow = false, name = "Water" })
		end
	end
	local far = { solid = false, shadow = false, shape = "Egg" }
	local function hill(x, y, z, width, height, color, snowy)
		if Build.mesh(snowy and "MountainA" or "MountainB", at(x, y, z) * CFrame.Angles(0, random(0, 6), 0), Vector3.new(width * 1.5, height * 0.62, width * 1.3), root) then
			return
		end
		part(root, Vector3.new(width, height, width * 0.8), at(x, y, z) * CFrame.Angles(0, random(0, 6), 0), color, far)
	end
	local hasMeshes = Build.mesh("CloudA", at(0, 320, -1500), 28, root) ~= nil
	if hasMeshes then
		for i = 1, 20 do
			local a = i / 20 * math.pi * 2
			local distance = random(500, 1900)
			Build.mesh(i % 2 == 0 and "CloudA" or "CloudB", at(math.cos(a) * distance, random(230, 400), MIDDLE + math.sin(a) * distance) * CFrame.Angles(0, random(0, 6), 0), random(12, 30), root)
		end
	end
	-- mountain ranges: the farther ring is taller and bluer
	for ring = 1, 2 do
		local count = ring == 1 and 15 or 19
		for i = 1, count do
			local a = (i + random(-0.25, 0.25)) / count * math.pi * 2
			local distance = (ring == 1 and 1500 or 2250) + random(-90, 90)
			local x, z = math.cos(a) * distance, MIDDLE + math.sin(a) * distance
			local width, height = random(380, 600) * ring ^ 0.6, random(230, 420) * ring ^ 1.1
			local base = ring == 1 and rgb(92, 150, 120) or rgb(125, 155, 195)
			hill(x, -10, z, width, height, base, ring == 2 or height > 320)
			hill(x + width * 0.42, -10, z + width * 0.2, width * 0.75, height * 0.6, base:Lerp(rgb(150, 200, 140), 0.25))
			hill(x - width * 0.4, -10, z - width * 0.15, width * 0.7, height * 0.72, base:Lerp(rgb(80, 110, 130), 0.25))
			if height > 360 and not hasMeshes then
				hill(x, height * 0.29, z, width * 0.62, height * 0.44, rgb(240, 246, 255))
			end
		end
	end
	-- nearby islets with real detail
	for i = 1, 11 do
		local a = i / 11 * math.pi * 2 + 0.35
		local center = Vector3.new(math.cos(a) * random(860, 1000), 0, MIDDLE + math.sin(a) * random(960, 1080))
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
	for _, spot in { { -330, 70 }, { 800, -430 }, { -790, -700 }, { 60, 380 }, { 420, 190 }, { 200, -1480 } } do
		local b = at(spot[1], -6, spot[2]) * CFrame.Angles(0, random(0, 6), 0)
		part(root, Vector3.new(9, 6, 26), b * at(0, 1.5, 0), WOOD, far)
		part(root, Vector3.new(0.8, 26, 0.8), b * at(0, 16, 0), DARKWOOD, { solid = false, shadow = false })
		part(root, Vector3.new(0.5, 18, 12), b * at(0, 17, 6.5) * CFrame.Angles(0, math.pi, 0), rgb(255, 250, 240), { solid = false, shadow = false, shape = "Wedge" })
	end
	for i, spot in { { -260, 150, -60 }, { 290, 190, -260 }, { -420, 210, -430 }, { 160, 170, 330 }, { 180, 230, -900 } } do
		local b = at(spot[1], spot[2], spot[3])
		local color = PLOT_TINTS[i * 2 % 12 + 1]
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

-- travel by these, from one to any other you have found (see Main's travel)
local function waystone(root, name, cf, color)
	Build.mesh("Waystone", cf, 1, root, { Glow = color })
	disc(root, 1.4, 7.4, cf * at(0, 0.7, 0), DARKROCK, { transparency = 1, shadow = false })
	part(root, Vector3.new(3.8, 11, 2.6), cf * at(0, 6, 0), DARKROCK, { transparency = 1, shadow = false })
	local spot = part(root, Vector3.one, cf * at(0, 4, -2), color, { transparency = 1, solid = false, shadow = false, name = "Waystone" })
	spot:SetAttribute("Place", name)
	spot:AddTag("Waystone")
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 18, 1
	light.Parent = spot
	return spot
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
		local tint = opens == "shop" and rgb(205, 70, 80) or opens == "quests" and rgb(70, 105, 190) or opens == "smith" and rgb(215, 120, 50) or rgb(80, 150, 85)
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
		if opens == "smith" then -- her best work on the wall, an anvil and a glowing forge
			for id, spot in { IronSword = { -2.3, 2.9, 0.2 }, FrostSaber = { 2.2, 3, -0.2 }, HunterAxe = { 0.6, 4, 1.35 } } do
				Build.mesh(id, c * at(spot[1], spot[2], 3.1) * CFrame.Angles(0, 0, spot[3]), 0.8, root, { Glow = Combat.Weapons[id].glow })
			end
			part(root, Vector3.new(1.3, 1.5, 1.3), c * at(-3.6, 0.75, -1.2), DARKWOOD)
			part(root, Vector3.new(2.3, 0.7, 1), c * at(-3.6, 1.85, -1.2), rgb(78, 82, 98), { material = "Metal" })
			part(root, Vector3.new(0.9, 0.45, 0.7), c * at(-5.1, 1.95, -1.2), rgb(78, 82, 98), { material = "Metal" })
			part(root, Vector3.new(2.6, 1.9, 2.2), c * at(3.9, 0.95, -0.9), DARKROCK, { material = "Brick" })
			part(root, Vector3.new(1.9, 0.3, 1.5), c * at(3.9, 1.95, -0.9), rgb(255, 120, 40), { material = "Neon", solid = false, shadow = false })
		end
		local spot = part(root, Vector3.one, c * at(0, 0.3, -1.3), tint, { transparency = 1, solid = false, shadow = false, name = "Npc" })
		spot:SetAttribute("Opens", opens) -- the person standing here: server/Townsfolk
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

	waystone(root, "Town", at(-27, 0, -25) * CFrame.Angles(0, math.pi + 0.7, 0), rgb(110, 235, 255))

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
			path(root, 10, Vector3.new(x, 0, 50), Vector3.new(x, 0, World.Border - 8), 0.03)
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

local GLOW = { Meadow = rgb(150, 255, 90), Blossom = rgb(255, 150, 210), Marsh = rgb(120, 235, 200), Frost = rgb(130, 215, 255), Hollow = rgb(255, 150, 80), Canyon = rgb(235, 130, 255), Ember = rgb(255, 110, 40), Moor = rgb(170, 130, 255) }
World.Glow = GLOW

-- a safe place in every area: waystone, tents around a fire, lamps and banners
local function camp(root, name, info)
	local color = GLOW[name]
	local c = at(info.x, 0, info.z)
	waystone(root, name, c, color)
	Build.label(part(root, Vector3.one, c * at(0, 14, 0), color, { transparency = 1, solid = false, shadow = false }), `{info.title}\nSafe ground`, 4, color:Lerp(Color3.new(1, 1, 1), 0.45)).Parent.MaxDistance = 170
	stain(root, "Rune", info.x, info.z, 31, 0, color)
	local cloths = color:Lerp(rgb(240, 225, 200), 0.45)
	local placed = 0
	for i = 0, 11 do -- around the clearing, wherever no road comes in
		local a = i / 12 * math.pi * 2 + 0.26
		local x, z = info.x + math.sin(a) * 20, info.z + math.cos(a) * 20
		if Zones.road(x, z) < 12 then
			continue
		end
		placed += 1
		local spot = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(info.x, 0, info.z))
		if placed % 4 == 1 and placed < 10 then
			Build.mesh("Tent", spot, 0.95, root, { Trim = cloths })
			for _, side in { -1, 1 } do
				part(root, Vector3.new(0.4, 9.4, 10), spot * at(side * 2.7, 4, 0) * CFrame.Angles(0, 0, side * 0.56), WOOD, { transparency = 1, shadow = false })
			end
		elseif placed % 4 == 3 then
			lamp(root, spot.Position, math.atan2(x - info.x, z - info.z))
		elseif placed == 2 then
			local fire = spot * at(0, 0, -6)
			Build.mesh("Firepit", fire, 1, root, { Glow = rgb(255, 140, 40) })
			disc(root, 1.2, 6, fire * at(0, 0.5, 0), DARKROCK, { transparency = 1, shadow = false })
			vapor(root, fire.Position + Vector3.new(0, 3, 0), Vector3.new(1.5, 1, 1.5), rgb(190, 180, 175), 3)
			local glow = part(root, Vector3.one, fire * at(0, 3, 0), rgb(255, 150, 60), { transparency = 1, solid = false, shadow = false, name = "Fire" })
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = rgb(255, 150, 70), 24, 1.4
			light.Parent = glow
			for _, side in { -1, 1 } do
				prop(root, "Log", (fire * at(side * 5.4, 0, 1)).Position, 0.7)
			end
		elseif placed == 4 then
			for _, crate in { { -1.5, 1.2, 0, 2.4 }, { 1.4, 1, 0.5, 2 }, { -1.2, 3.1, 0.2, 1.5 } } do
				part(root, Vector3.one * crate[4], spot * at(crate[1], crate[2], crate[3]) * CFrame.Angles(0, crate[1], 0), WOOD, { material = "WoodPlanks" })
			end
		else
			part(root, Vector3.new(0.5, 13, 0.5), spot * at(0, 6.5, 0), DARKWOOD, { solid = false })
			part(root, Vector3.new(4, 0.4, 0.4), spot * at(0, 12.6, 0), DARKWOOD, { solid = false, shadow = false })
			cloth(root, spot * at(0, 12.3, -0.4), 3, 7, color:Lerp(rgb(60, 30, 50), 0.35), "Banner")
		end
	end
end

-- the one sight of each area, big enough to steer by
local SIGHTS = {
	Meadow = function(root, c)
		Build.mesh("GreatOak", c, 3.1, root)
		disc(root, 34, 11, c * at(0, 17, 0), DARKWOOD, { transparency = 1, shadow = false })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			prop(root, i % 2 == 0 and "Mushroom" or "TuftFlower", (c * at(math.cos(a) * 20, 0, math.sin(a) * 20)).Position, i % 2 == 0 and 0.6 or 1.3, { Glow = rgb(190, 255, 120) })
		end
	end,
	Blossom = function(root, c)
		Build.mesh("GreatBlossom", c, 3.4, root)
		disc(root, 36, 12, c * at(0, 18, 0), DARKWOOD, { transparency = 1, shadow = false })
		for i = 0, 7 do
			local base = c * CFrame.Angles(0, i / 8 * math.pi * 2, 0) * at(0, 0, 21)
			part(root, Vector3.new(1.6, 4 + i % 3, 1.4), base * at(0, 1.8, 0), ROCK)
			part(root, Vector3.new(0.7, 0.7, 0.2), base * at(0, 2.6, -0.75) * CFrame.Angles(0, 0, math.pi / 4), GLOW.Blossom, { material = "Neon", solid = false, shadow = false })
		end
	end,
	Marsh = function(root, c)
		Build.mesh("GreatWillow", c, 3, root)
		disc(root, 34, 11, c * at(0, 17, 0), DARKWOOD, { transparency = 1, shadow = false })
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2
			prop(root, i % 3 == 0 and "Lantern" or "Reeds", (c * at(math.cos(a) * 21, 0, math.sin(a) * 21)).Position, 1.1, { Glow = GLOW.Marsh })
		end
	end,
	Frost = function(root, c)
		for i = 0, 8 do
			local base = c * CFrame.Angles(0, i / 9 * math.pi * 2, 0) * at(0, -1, 20) * CFrame.Angles(-0.16, i, 0)
			local size = 4.4 + i % 3 * 1.3
			Build.mesh("IceShard", base, size, root)
			disc(root, 9 * size / 2, size * 1.5, base * at(0, size * 2, 0), ROCK, { transparency = 1, shadow = false })
		end
		disc(root, 0.3, 24, c * at(0, 0.1, 0), rgb(190, 225, 250), { material = "Ice", shadow = false })
		stain(root, "Rune", c.X, c.Z, 23, 0, GLOW.Frost).CFrame *= at(0, 0.3, 0)
		crystal(root, c.Position, 4, rgb(150, 220, 255))
	end,
	Hollow = function(root, c)
		local b = c * CFrame.Angles(0, 0.5, 0)
		Build.mesh("Bones", b, 1, root)
		part(root, Vector3.new(7, 7, 14), b * at(1, 4, -30), ROCK, { transparency = 1, shadow = false })
		vapor(root, c.Position + Vector3.new(0, 1, 0), Vector3.new(20, 1, 36), rgb(170, 190, 180), 5)
		for i = -1, 1, 2 do
			prop(root, "Mushroom", (b * at(i * 15, 0, i * 9)).Position, 1, { Glow = GLOW.Hollow })
		end
	end,
	Canyon = function(root, c)
		Build.mesh("CrystalA", c * at(0, -2, 0), 8.5, root, { Glow = rgb(255, 140, 235) })
		disc(root, 30, 13, c * at(0, 15, 0), DARKROCK, { transparency = 1, shadow = false })
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			prop(root, "CrystalA", (c * at(math.cos(a) * 19, 0, math.sin(a) * 19)).Position, 1.6 + i % 2, { Glow = i % 2 == 0 and rgb(120, 220, 255) or rgb(255, 130, 230) })
		end
	end,
	Ember = function(root, c)
		for i = 0, 2 do
			vapor(root, c.Position + Vector3.new(i * 9 - 9, 56, i % 2 * 8), Vector3.new(14, 1, 14), i == 1 and rgb(255, 130, 60) or rgb(80, 66, 66), 8)
		end
		local glow = part(root, Vector3.one, c * at(0, 60, 0), rgb(255, 120, 40), { transparency = 1, solid = false, shadow = false })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rgb(255, 120, 40), 60, 3
		light.Parent = glow
	end,
	Moor = function(root, c)
		for i = 0, 7 do
			local base = c * CFrame.Angles(0, i / 8 * math.pi * 2 + 0.2, 0) * at(0, 0, 24)
			if i % 2 == 0 then
				Build.mesh("Ruin", base, 2.1 + i % 3 * 0.3, root)
				for _, side in { -1, 1 } do
					part(root, Vector3.new(6, 18, 6), base * at(side * 11, 9, 0), ROCK, { transparency = 1, shadow = false })
				end
			else
				disc(root, 20 + i * 2, 9, base * at(0, 9 + i, 0), rgb(120, 108, 150), { material = "Brick" })
				disc(root, 2, 10.6, base * at(0, 19.6 + i * 2, 0), rgb(92, 82, 120), { material = "Slate" })
				part(root, Vector3.new(1.6, 3.4, 0.4), base * at(0, 13, -4.5), GLOW.Moor, { material = "Neon", solid = false, shadow = false })
			end
		end
		disc(root, 0.4, 34, c * at(0, 0.1, 0), rgb(86, 74, 112), { material = "Slate", shadow = false })
		stain(root, "Rune", c.X, c.Z, 30, 0, GLOW.Moor).CFrame *= at(0, 0.35, 0)
		prop(root, "Mushroom", c.Position, 2.8, { Glow = rgb(110, 255, 220) })
	end,
}

-- a post with an arrow toward each place, one under another
local function signpost(root, sign)
	local c = at(sign.x, Zones.height(sign.x, sign.z), sign.z)
	Build.mesh("Signpost", c, 1, root)
	disc(root, 10, 1, c * at(0, 5, 0), WOOD, { transparency = 1, shadow = false })
	for i, name in sign.to do
		local goal = Zones.Camps[name]
		local first = Zones.way(c.Position, Vector3.new(goal.x, 0, goal.z)) -- the way the road goes, not as the bird flies
		local turn = math.atan2(-(first.Z - sign.z), first.X - sign.x)
		local board = c * at(0, 10.2 - i * 1.75, 0) * CFrame.Angles(0, turn, 0) * at(2.2, 0, 0)
		Build.mesh("SignBoard", board, 1, root)
		local face = part(root, Vector3.new(6.4, 1.4, 0.44), board * at(-0.3, 0, 0), WOOD, { transparency = 1, solid = false, shadow = false, name = "Sign" })
		for _, side in { "Front", "Back" } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId[side]
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0.6
			gui.MaxDistance = 90
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, -14, 1, -8)
			t.Position = UDim2.fromOffset(7, 4)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = rgb(255, 240, 205)
			t.TextStrokeColor3 = rgb(50, 30, 20)
			t.TextStrokeTransparency = 0.2
			t.Text = Zones.List[name].title
			t.Parent = gui
			gui.Parent = face
		end
	end
end

local function wild(root)
	for _, name in Journey.Order do
		camp(root, name, Zones.Camps[name])
		local sight = Zones.Sights[name]
		SIGHTS[name](root, at(sight.x, 0, sight.z))
	end
	for _, sign in Zones.Signs do
		signpost(root, sign)
	end
	-- lamps beside the roads
	for _, line in Zones.Paths do
		for i = 6, #line - 3, 9 do
			local p, ahead = line[i], line[i + 1]
			local way = Vector3.new(ahead[1] - p[1], 0, ahead[2] - p[2]).Unit
			local side = i % 2 == 0 and 1 or -1
			local x, z = p[1] - way.Z * 7.6 * side, p[2] + way.X * 7.6 * side
			if Zones.road(x, z) > 7 and not Zones.campAt(x, z, 30) then
				lamp(root, Vector3.new(x, 0, z), math.atan2(x - p[1], z - p[2]))
			end
		end
	end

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
			local zone = Zones.at(p.X, p.Z)
			local sculpted = Build.mesh(zone == "Frost" and "CaveFrost" or zone == "Canyon" and "CaveCanyon" or "Cave", c, 1, root) ~= nil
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

-- what isn't built by each player's device (see Nature): pond life, steam and town's own trees
local function scenery(root)
	for _, p in Zones.Ponds do
		if not p.frozen then
			for i = 1, math.floor(p.r / 5) do
				local a = random(0, 6)
				prop(root, "Lily", Vector3.new(p.x + math.cos(a) * p.r * (0.3 + i % 3 * 0.14), -0.66, p.z + math.sin(a) * p.r * (0.3 + i % 3 * 0.14)), random(0.9, 1.4))
			end
			for i = 1, math.floor(p.r / 3) do
				local a = i * 2.4 + random(0, 0.8)
				local x, z = p.x + math.cos(a) * (p.r - 1), p.z + math.sin(a) * (p.r - 1)
				prop(root, "Reeds", Vector3.new(x, Zones.height(x, z) - 0.3, z), random(0.6, 1))
			end
		end
	end
	-- steaming pools in the wastes
	for _, p in Zones.Ponds do
		if p.lava then
			vapor(root, Vector3.new(p.x, 1, p.z), Vector3.new(p.r, 1, p.r), rgb(150, 100, 85), 6)
			local glow = part(root, Vector3.one, at(p.x, 3, p.z), rgb(255, 120, 40), { transparency = 1, solid = false, shadow = false })
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = rgb(255, 110, 40), 40, 2
			light.Parent = glow
		end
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
