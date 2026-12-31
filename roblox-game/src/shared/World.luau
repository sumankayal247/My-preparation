-- Builds the island. Town is south (+Z), the wild is north (-Z).
local Build = require("./Build")
local Config = require("./Config")

local World = { Border = -40, Lair = Vector3.new(0, 0, -170) }

local rgb = Color3.fromRGB
local part, disc = Build.part, Build.disc
local at = CFrame.new

local WOOD, DARKWOOD = rgb(150, 105, 70), rgb(105, 72, 50)
local PATH, ROCK, DARKROCK = rgb(232, 208, 160), rgb(128, 128, 145), rgb(92, 92, 112)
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

-- same map on every server
local seed = 7
local function random(low, high)
	seed = (seed * 16807) % 2147483647
	return low + (high - low) * seed / 2147483647
end

local function tree(parent, position, size, autumn)
	local base = at(position) * CFrame.Angles(0, random(0, 6), 0)
	if Build.mesh(autumn and "DeadTree" or random(0, 1) < 0.5 and "TreeA" or "TreeB", base, size, parent) then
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

local function pine(parent, position, size)
	if Build.mesh("Pine", at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent) then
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

local function flower(parent, position)
	local tints = { rgb(255, 120, 150), rgb(255, 225, 100), rgb(250, 250, 255), rgb(170, 130, 255) }
	part(parent, Vector3.new(0.2, 1.2, 0.2), at(position) * at(0, 0.6, 0), rgb(70, 150, 70), { solid = false, shadow = false })
	part(parent, Vector3.new(0.9, 0.6, 0.9), at(position) * at(0, 1.3, 0), tints[math.floor(random(1, 4.99))], { shape = "Egg", solid = false, shadow = false })
end

local function lamp(parent, position)
	disc(parent, 0.8, 2, at(position) * at(0, 0.4, 0), DARKROCK)
	disc(parent, 9, 0.6, at(position) * at(0, 4.5, 0), DARKROCK)
	local bulb = part(parent, Vector3.new(1.8, 1.8, 1.8), at(position) * at(0, 9.6, 0), rgb(255, 225, 150), { shape = "Ball", material = "Neon", solid = false, shadow = false })
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 215, 140)
	light.Range = 18
	light.Brightness = 0.8
	light.Parent = bulb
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
	part(root, Vector3.new(400, 8, 580), at(0, -4, -100), rgb(118, 190, 88), { material = "Grass", name = "Ground" })
	part(root, Vector3.new(424, 8, 604), at(0, -5.5, -100), rgb(245, 222, 165), { material = "Sand" })
	-- soft coastline: overlapping discs around the edge, sand slightly wider than grass
	for i = 0, 27 do
		local a = i / 28 * math.pi * 2
		local x = math.clamp(math.cos(a) * 290, -200, 200)
		local z = math.clamp(math.sin(a) * 400, -290, 290) - 100
		local size = random(46, 84)
		disc(root, 8, size, at(x, -4.03 - i * 0.002, z), rgb(118, 190, 88), { material = "Grass" })
		disc(root, 8, size + 30, at(x, -5.53 - i * 0.002, z), rgb(245, 222, 165), { material = "Sand" })
	end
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
			part(root, Vector3.new(2048, 1, 2048), at(x * 2048, -7, -100 + z * 2048), rgb(62, 165, 220), { solid = false, shadow = false, name = "Water" })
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
	disc(root, 0.4, 58, at(0, 0.05, 8), rgb(222, 205, 180), { material = "Cobblestone", shadow = false })

	-- fountain
	local f = at(0, 0, 8)
	disc(root, 2.4, 20, f * at(0, 1.2, 0), rgb(205, 205, 220))
	disc(root, 0.3, 17.5, f * at(0, 2.4, 0), rgb(110, 205, 245), { solid = false, shadow = false })
	disc(root, 7, 3, f * at(0, 3.5, 0), rgb(205, 205, 220))
	disc(root, 0.9, 9, f * at(0, 7, 0), rgb(215, 215, 230))
	disc(root, 0.2, 7.6, f * at(0, 7.5, 0), rgb(110, 205, 245), { solid = false, shadow = false })
	Build.egg("Tower", f * at(0, 10, 0), 1.2, root)

	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + math.pi / 6
		lamp(root, Vector3.new(math.cos(a) * 26, 0, 8 + math.sin(a) * 26))
	end
	for _, side in { -1, 1 } do
		local bench = at(side * 17, 0, 8) * CFrame.Angles(0, side * math.pi / 2, 0)
		part(root, Vector3.new(7, 0.5, 2), bench * at(0, 1.8, 0), WOOD)
		part(root, Vector3.new(7, 1.8, 0.4), bench * at(0, 3.2, 1), WOOD)
		part(root, Vector3.new(0.5, 1.6, 1.8), bench * at(-2.8, 0.8, 0), DARKROCK)
		part(root, Vector3.new(0.5, 1.6, 1.8), bench * at(2.8, 0.8, 0), DARKROCK)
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
		for slot = 1, 9 do
			local side = slot <= 5 and -1 or 1
			local z = -17 + (slot <= 5 and slot - 1 or slot - 6) * 7
			local base = c * at(side * 16.5, 0, z)
			disc(m, 1.4, 5, base * at(0, 1, 0), rgb(235, 235, 245))
			disc(m, 0.3, 4.2, base * at(0, 1.75, 0), tint, { shadow = false })
			-- beasts look toward the path in the middle
			slots[slot] = base * at(0, 1.9, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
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
		local board = part(m, Vector3.new(4.5, 3, 0.5), c * at(9, 4, 5), WOOD, { name = "Board" })
		part(m, Vector3.new(0.7, 3, 0.7), c * at(9, 1.5, 5), DARKWOOD)
		part(m, Vector3.new(1.6, 1.6, 0.3), c * at(9, 4.1, 4.7) * CFrame.Angles(0, 0, math.pi / 4), rgb(255, 215, 90), { solid = false })
		result[i] = { center = center, floor = floor, spawn = spawn, board = board, slots = slots, house = c * at(0, 0.4, 13.5), tint = tint, sign = Build.label(floor, "Empty plot", 13) }
	end
	return result
end

local function wild(root)
	-- darker ground the deeper you go
	part(root, Vector3.new(392, 0.2, 130), at(0, 0, -215), rgb(72, 108, 88), { material = "Grass", shadow = false })
	part(root, Vector3.new(392, 0.2, 110), at(0, 0.02, -335), rgb(74, 62, 96), { material = "Grass", shadow = false })
	path(root, 10, Vector3.new(0, 0, World.Border), Vector3.new(0, 0, -130), 0.05)

	-- the Guardian's lair
	disc(root, 0.4, 52, at(World.Lair) * at(0, 0.1, 0), rgb(120, 110, 120), { material = "Slate", shadow = false })
	disc(root, 0.4, 30, at(World.Lair) * at(0, 0.2, 0), rgb(90, 80, 95), { material = "Slate", shadow = false })
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2 + 0.3
		local base = at(World.Lair) * CFrame.Angles(0, a, 0) * at(0, 0, 27)
		local height = random(8, 17)
		part(root, Vector3.new(4.5, height, 3), base * at(0, height / 2 - 0.5, 0) * CFrame.Angles(random(-0.1, 0.1), 0, random(-0.12, 0.12)), ROCK, { material = "Slate" })
		part(root, Vector3.new(1.6, 1.6, 0.3), base * at(0, height * 0.6, -1.6), rgb(255, 120, 60), { material = "Neon", solid = false, shadow = false })
	end

	for _, nest in World.Nests do
		local p = nest.position
		if nest.kind == "Cave" then
			local c = at(p)
			local sculpted = Build.mesh("Cave", c, 1, root) ~= nil
			local function part(parent, size, cf, color, options) -- the blocks become unseen colliders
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
		elseif nest.kind == "Tower" then
			local c = at(p.X, 0, p.Z)
			local brick, dark = rgb(190, 175, 205), rgb(140, 125, 165)
			disc(root, 4, 32, c * at(0, 2, 0), dark, { material = "Slate" })
			disc(root, 37, 25, c * at(0, 18.5, 0), brick, { material = "Brick" })
			for _, y in { 13, 25 } do
				disc(root, 1.4, 26.4, c * at(0, y, 0), dark, { material = "Slate" })
			end
			disc(root, 3, 30, c * at(0, 38.4, 0), dark, { material = "Slate" })
			for i = 0, 9 do
				local base = c * CFrame.Angles(0, i / 10 * math.pi * 2, 0)
				part(root, Vector3.new(4, 3.4, 2), base * at(0, 41.4, 13.6), brick, { material = "Brick" })
				if i % 2 == 0 then
					part(root, Vector3.new(2.4, 4.5, 0.5), base * at(0, 31, 12.5), rgb(255, 205, 110), { material = "Neon", solid = false, shadow = false })
					part(root, Vector3.new(3, 14, 0.3), base * CFrame.Angles(0, 0.31, 0) * at(0, 28, 13), rgb(195, 70, 95), { material = "Fabric", solid = false })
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
		for _, nest in World.Nests do
			if (Vector3.new(nest.position.X, 0, nest.position.Z) - Vector3.new(x, 0, z)).Magnitude < room + 20 then
				return false
			end
		end
		return (Vector3.new(x, 0, z) - World.Lair).Magnitude > room + 30 and math.abs(x) > room + 7 and math.abs(math.abs(x) - 110) > (z > -62 and room + 8 or 0) and math.abs(z - World.Border) > room + 3
	end
	for _ = 1, 150 do
		local x, z = random(-190, 190), random(-380, -48)
		local size = random(0.8, 1.5)
		if clear(x, z, 5) then
			if z > -150 then
				tree(root, Vector3.new(x, 0, z), size)
			elseif z > -280 then
				pine(root, Vector3.new(x, 0, z), size * 1.1)
			else
				tree(root, Vector3.new(x, 0, z), size, true)
			end
		end
	end
	for _ = 1, 70 do
		local x, z = random(-190, 190), random(-380, -48)
		if clear(x, z, 2) then
			rock(root, Vector3.new(x, 0, z), random(1.5, 5), z < -280 and rgb(145, 130, 165) or ROCK)
		end
	end
	for _ = 1, 34 do
		local x, z = random(-190, 190), random(-385, -150)
		if clear(x, z, 5) then
			local size = random(0.6, 1.5)
			if Build.mesh("Spire", at(x, 0, z) * CFrame.Angles(0, random(0, 6), 0), size, root) then
				disc(root, 8 * size, 4.5 * size, at(x, 4 * size, z), DARKROCK, { transparency = 1, shadow = false })
			end
		end
	end
	for _ = 1, 24 do
		local x, z = random(-185, 185), random(-380, -160)
		if clear(x, z, 3) then
			crystal(root, Vector3.new(x, 0, z), random(1.2, 2.6), z < -280 and rgb(255, 150, 220) or rgb(120, 200, 255))
		end
	end
	for _ = 1, 170 do
		local x, z = random(-190, 190), random(-150, 46)
		if clear(x, z, 0) and (z < World.Border or Vector3.new(x, 0, z - 8).Magnitude > 31) and math.abs(math.abs(x) - 110) > 6 and z < 42 then
			flower(root, Vector3.new(x, 0, z))
		end
	end
	for _, spot in { { -60, 5 }, { -85, 28 }, { 62, 0 }, { 82, 26 }, { -150, 10 }, { 155, 6 }, { -45, 30 }, { 46, 32 }, { -180, -15 }, { 180, -18 }, { -188, 180 }, { 188, 180 } } do
		tree(root, Vector3.new(spot[1], 0, spot[2]), random(0.9, 1.3))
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
