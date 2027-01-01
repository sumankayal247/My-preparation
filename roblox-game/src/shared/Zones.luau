-- The island's areas: where each one is, what its ground is made of, and its mood.
-- Pure numbers, shared by the map builder, the sky and the previews.
local rgb = Color3.fromRGB
local noise, clamp, abs, max, min = math.noise, math.clamp, math.abs, math.max, math.min

local Zones = {}

-- air: haze colour; thick: extra haze; tint: colour grade; dark: how gloomy; the rest are
-- particle amounts, 0 to 1
Zones.List = {
	Town = { title = "Hometown", note = "Eggs are safe here", air = rgb(199, 222, 255), thick = 0, tint = rgb(255, 255, 255), dark = 0, pollen = 0.4, leaves = 0.6, flies = 0.6 },
	Meadow = { title = "Sunny Meadow", note = "Meadow eggs", air = rgb(205, 228, 255), thick = 0, tint = rgb(255, 252, 240), dark = 0, pollen = 1, leaves = 1, flies = 1 },
	Blossom = { title = "Blossom Grove", note = "Meadow eggs", air = rgb(255, 215, 232), thick = 0.03, tint = rgb(255, 243, 248), dark = 0, petals = 1, flies = 0.4 },
	Marsh = { title = "Weeping Marsh", note = "Meadow eggs, constant rain", air = rgb(140, 160, 160), thick = 0.14, tint = rgb(225, 238, 235), dark = 0.45, rain = 1, mist = 0.7 },
	Frost = { title = "Frostfang Slopes", note = "Cave eggs, from stage 4", air = rgb(215, 230, 250), thick = 0.12, tint = rgb(232, 242, 255), dark = 0.1, snow = 1, mist = 0.25 },
	Hollow = { title = "Guardian's Hollow", note = "Its lair. Keep moving.", air = rgb(112, 128, 122), thick = 0.16, tint = rgb(228, 236, 228), dark = 0.6, mist = 1, leaves = 0.8, flies = 0.5 },
	Canyon = { title = "Crystal Canyon", note = "Cave eggs, from stage 4", air = rgb(218, 178, 214), thick = 0.05, tint = rgb(252, 240, 255), dark = 0.15, glitter = 1 },
	Ember = { title = "Ember Wastes", note = "Tower eggs, from stage 7", air = rgb(176, 104, 84), thick = 0.17, tint = rgb(255, 232, 220), dark = 0.5, embers = 1, ash = 0.7 },
	Moor = { title = "Phantom Moor", note = "Tower eggs, from stage 7", air = rgb(118, 98, 158), thick = 0.17, tint = rgb(238, 230, 255), dark = 0.7, mist = 0.9, wisps = 1 },
}

-- Layout ------------------------------------------------------------------
-- The wild is about 1,300 studs wide and as deep. Everything below sits on a network of roads,
-- and land rises into hills wherever there is room between them.

-- a camp in every area: safe ground with a waystone to travel by
Zones.Camps = {
	Meadow = { title = "Meadow Camp", x = 30, z = -250 },
	Blossom = { title = "Petal Camp", x = -330, z = -240 },
	Marsh = { title = "Stilt Camp", x = 350, z = -250 },
	Frost = { title = "Frost Camp", x = -390, z = -620 },
	Hollow = { title = "Watcher's Camp", x = -20, z = -520 },
	Canyon = { title = "Prism Camp", x = 400, z = -640 },
	Ember = { title = "Cinder Camp", x = -330, z = -1010 },
	Moor = { title = "Lantern Camp", x = 320, z = -1060 },
}
Zones.CAMP = 26 -- inside this nobody is hunted or robbed
Zones.DROP = 15 -- an egg brought this close is sent home

-- one sight worth finding in every area; r is the room it takes
Zones.Sights = {
	Meadow = { title = "The Old Oak", x = 160, z = -340, r = 17 },
	Blossom = { title = "The Heart Tree", x = -575, z = -285, r = 17 },
	Marsh = { title = "Grandmother Willow", x = 600, z = -210, r = 17 },
	Frost = { title = "The Frozen Crown", x = -270, z = -480, r = 24 },
	Hollow = { title = "The Fallen Giant", x = 120, z = -770, r = 30 },
	Canyon = { title = "The Prism Heart", x = 590, z = -610, r = 20 },
	Ember = { title = "Mount Cinder", x = -330, z = -1200, r = 100 },
	Moor = { title = "The Broken Keep", x = 560, z = -1060, r = 28 },
}
local VOLCANO = Zones.Sights.Ember

Zones.Ponds = {
	{ x = -120, z = -330, r = 32 }, -- the meadow's lake
	{ x = -440, z = -130, r = 24 },
	{ x = 440, z = -160, r = 26 }, { x = 290, z = -350, r = 24 }, { x = 430, z = -380, r = 30 }, { x = 560, z = -410, r = 18 }, { x = 250, z = -215, r = 15 },
	{ x = -500, z = -450, r = 42, frozen = true }, { x = -600, z = -680, r = 24, frozen = true },
	{ x = 500, z = -860, r = 20 },
	{ x = -450, z = -900, r = 20, lava = true, frozen = true }, { x = -130, z = -1230, r = 24, lava = true, frozen = true },
	{ x = 420, z = -930, r = 22 }, { x = 250, z = -1240, r = 20 },
}

-- roads run through these points; where two share a point, they meet
local ROADS = {
	{ { 0, -48 }, { 0, -100 }, { -8, -180 }, { 30, -250 }, { 20, -380 }, { -20, -520 }, { -70, -600 }, { -80, -690 }, { -40, -790 }, { -20, -890 } },
	{ { -8, -180 }, { 70, -165 } },
	{ { -110, -48 }, { -115, -110 }, { -210, -190 }, { -330, -240 }, { -470, -330 } },
	{ { 110, -48 }, { 120, -110 }, { 225, -150 }, { 350, -250 }, { 520, -320 } },
	{ { 30, -250 }, { -90, -255 }, { -210, -190 } },
	{ { 30, -250 }, { 130, -250 }, { 225, -150 } },
	{ { -330, -240 }, { -350, -380 }, { -390, -500 }, { -390, -620 }, { -520, -760 } },
	{ { 350, -250 }, { 360, -400 }, { 380, -520 }, { 400, -640 }, { 530, -770 } },
	{ { -390, -620 }, { -300, -580 }, { -190, -560 }, { -20, -520 } },
	{ { -20, -520 }, { 110, -490 }, { 260, -520 }, { 380, -520 } },
	{ { -40, -790 }, { -130, -800 } },
	{ { -20, -890 }, { -170, -940 }, { -330, -1010 }, { -460, -1080 }, { -490, -1190 } },
	{ { -20, -890 }, { 130, -960 }, { 320, -1060 }, { 480, -1200 } },
	{ { -390, -620 }, { -400, -760 }, { -370, -890 }, { -330, -1010 } },
	{ { 400, -640 }, { 400, -760 }, { 340, -900 }, { 320, -1060 } },
}
Zones.Signs = { -- where a traveller has to choose
	{ x = 11, z = -62, to = { "Meadow", "Blossom", "Marsh" } },
	{ x = 47, z = -282, to = { "Hollow", "Blossom", "Marsh" } },
	{ x = -352, z = -272, to = { "Frost", "Meadow" } },
	{ x = 372, z = -282, to = { "Canyon", "Meadow" } },
	{ x = -32, z = -567, to = { "Frost", "Canyon", "Ember", "Moor" } },
	{ x = -6, z = -876, to = { "Ember", "Moor", "Hollow" } },
}

-- each road as a smooth line of points about 12 studs apart
Zones.Paths = {}
for _, road in ROADS do
	local line = {}
	for i = 1, #road - 1 do
		local p0, p1, p2, p3 = road[math.max(i - 1, 1)], road[i], road[i + 1], road[math.min(i + 2, #road)]
		local steps = math.ceil(math.sqrt((p2[1] - p1[1]) ^ 2 + (p2[2] - p1[2]) ^ 2) / 12)
		for k = i == 1 and 0 or 1, steps do
			local t = k / steps
			local function mix(axis)
				local a, b, c, d = p0[axis], p1[axis], p2[axis], p3[axis]
				return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ^ 3)
			end
			table.insert(line, { mix(1), mix(2) })
		end
	end
	table.insert(Zones.Paths, line)
end

-- crossing lines wander, so areas never meet in a straight edge
function Zones.at(x, z)
	if z > -44 then
		return "Town"
	end
	local deep = z + noise(x * 0.008, z * 0.008, 3.7) * 70 + noise(x * 0.03, z * 0.03, 1.1) * 16
	if deep > -425 then
		local side = x + noise(z * 0.011, 8.1) * 60
		return side < -200 and "Blossom" or side > 205 and "Marsh" or "Meadow"
	elseif deep > -860 then
		local side = x + noise(z * 0.011, 5.3) * 60
		return side < -200 and "Frost" or side > 205 and "Canyon" or "Hollow"
	end
	return x + noise(z * 0.009, 2.9) * 150 < 0 and "Ember" or "Moor"
end

local function smooth(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Level places ---------------------------------------------------------------
-- Everything flat is kept in squares of 64 studs, so a spot only looks at what is close to it.
local REACH, CELL = 95, 64
local places, squares = {}, nil -- { x, z, radius }: nests, arenas, camps, sights
function Zones.keepFlat(x, z, radius)
	table.insert(places, { x, z, radius })
	squares = nil
end
for _, camp in Zones.Camps do
	Zones.keepFlat(camp.x, camp.z, 30)
end
for _, sight in Zones.Sights do
	if sight ~= VOLCANO then
		Zones.keepFlat(sight.x, sight.z, sight.r)
	end
end

local function sort()
	squares = {}
	local function put(kind, item, x0, x1, z0, z1)
		for i = (x0 - REACH) // CELL, (x1 + REACH) // CELL do
			for k = (z0 - REACH) // CELL, (z1 + REACH) // CELL do
				local key = i * 1000 + k
				local square = squares[key]
				if not square then
					square = { flat = {}, road = {}, pond = {} }
					squares[key] = square
				end
				table.insert(square[kind], item)
			end
		end
	end
	for _, p in places do
		put("flat", p, p[1] - p[3], p[1] + p[3], p[2] - p[3], p[2] + p[3])
	end
	for _, p in Zones.Ponds do
		put("pond", p, p.x - p.r, p.x + p.r, p.z - p.r, p.z + p.r)
	end
	for _, line in Zones.Paths do
		for i = 2, #line do
			local a, b = line[i - 1], line[i]
			put("road", { a[1], a[2], b[1] - a[1], b[2] - a[2], (b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2 }, min(a[1], b[1]), max(a[1], b[1]), min(a[2], b[2]), max(a[2], b[2]))
		end
	end
end
local function squareAt(x, z)
	if not squares then
		sort()
	end
	return squares[x // CELL * 1000 + z // CELL]
end

-- how far to the middle of the nearest road; REACH when there is none about
function Zones.road(x, z)
	local square = squareAt(x, z)
	local best = REACH * REACH
	for _, s in square and square.road or {} do
		local dx, dz = x - s[1], z - s[2]
		local t = clamp((dx * s[3] + dz * s[4]) / s[5], 0, 1)
		best = min(best, (dx - s[3] * t) ^ 2 + (dz - s[4] * t) ^ 2)
	end
	return math.sqrt(best)
end

local ROAD = 9 -- level this far from the middle of a road
-- how far to the edge of the nearest level place, road or water (below zero inside), and that water
function Zones.room(x, z)
	local square = squareAt(x, z)
	if not square then
		return REACH, nil, REACH
	end
	local road = Zones.road(x, z)
	local edge, pond = road - ROAD, nil
	for _, p in square.flat do
		edge = min(edge, math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) - p[3])
	end
	for _, p in square.pond do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) - p.r
		edge = min(edge, d)
		if d < 4 then
			pond = p
		end
	end
	return edge, pond, road
end

-- the camp whose safe ground this is, if any
function Zones.campAt(x, z, reach)
	for name, camp in Zones.Camps do
		if (x - camp.x) ^ 2 + (z - camp.z) ^ 2 < (reach or Zones.CAMP) ^ 2 then
			return name
		end
	end
	return nil
end

-- Shape ------------------------------------------------------------------

-- distance outside the island's rounded outline (negative inside): town on a cape, the wild behind it
local function shore(x, z)
	local dx, dz = max(abs(x) - 175, 0), max(abs(z + 10) - 172, 0)
	local town = math.sqrt(dx * dx + dz * dz) - 40
	dx, dz = max(abs(x) - 480, 0), max(abs(z + 690) - 450, 0)
	local wild = math.sqrt(dx * dx + dz * dz) - 200 + max(noise(x * 0.007, z * 0.007, 4.9) * 75, -20) * smooth(-60, -130, z) -- bays and headlands
	return min(town, wild) + noise(x * 0.02, z * 0.02, 1.3) * 9
end
Zones.shore = shore

-- how high the hills of each area grow, flowing from one to the next
local function tall(x, z)
	local second, third = smooth(-370, -480, z), smooth(-800, -920, z)
	local left, right = 1 - smooth(-270, -130, x), smooth(130, 270, x)
	local middle = 1 - left - right
	local front = left * 15 + middle * 17 + right * 4
	local back = left * 46 + middle * 22 + right * 40
	local west = 1 - smooth(-70, 70, x)
	return (front + (back - front) * second) * (1 - third) + (west * 30 + (1 - west) * 20) * third, right * second * (1 - third)
end

local function cone(x, z)
	local d = math.sqrt((x - VOLCANO.x) ^ 2 + (z - VOLCANO.z) ^ 2)
	if d > VOLCANO.r then
		return 0, d
	end
	local rise = 84 * (1 - d / VOLCANO.r) ^ 1.35 * (1 + noise(x * 0.05, z * 0.05, 5.5) * 0.25)
	return d < 21 and 52 or rise, d
end

function Zones.height(x, z)
	local out = shore(x, z)
	if out > -4 then
		return max(-10, -(out + 4) * 0.22)
	elseif z > -48 then
		return 0
	end
	local edge, pond = Zones.room(x, z)
	local start, rim = smooth(-48, -66, z), smooth(-4, -26, out)
	local small = smooth(0, 15, edge) * start * rim
	local hills = ((noise(x * 0.018, z * 0.018, 9.2) + 0.5) * 6 + noise(x * 0.06, z * 0.06, 4.4) * 1.6) * small
	local grown = smooth(4, 80, edge)
	if grown > 0 then
		local most, steps = tall(x, z)
		local shape = clamp(noise(x * 0.0075, z * 0.0075, 2.6) * 1.3 + 0.55, 0, 1) + noise(x * 0.022, z * 0.022, 6.1) * 0.22
		local big = max(shape, 0) * most * grown * smooth(-54, -120, z) * smooth(-4, -70, out)
		if steps > 0 then -- the canyon stands in flat-topped steps
			local level = big / 11
			local stepped = (level // 1 + smooth(0.5, 0.85, level % 1)) * 11
			big += (stepped - big) * steps
		end
		hills += big
	end
	hills = max(hills, 0)
	if VOLCANO.x - VOLCANO.r < x and x < VOLCANO.x + VOLCANO.r and z < VOLCANO.z + VOLCANO.r then
		local peak, d = cone(x, z)
		hills = d < 21 and peak or max(hills * smooth(VOLCANO.r - 40, VOLCANO.r, d), peak)
	end
	if pond and not pond.frozen then
		local d = math.sqrt((x - pond.x) ^ 2 + (z - pond.z) ^ 2)
		return -min(3.4 + pond.r * 0.04, 5) * (1 - smooth(pond.r - 8, pond.r, d))
	end
	return hills
end

-- which material covers a spot: each area mixes three, chosen by layered noise
function Zones.surface(x, z)
	if shore(x, z) > -13 then
		return "Sand"
	end
	local _, pond, road = Zones.room(x, z)
	if pond then
		local d = math.sqrt((x - pond.x) ^ 2 + (z - pond.z) ^ 2) + noise(x * 0.2, z * 0.2) * 3
		if d < pond.r + 2 then
			return pond.lava and "CrackedLava" or pond.frozen and "Ice" or "Mud"
		end
	end
	local zone = Zones.at(x, z)
	local early = zone == "Meadow" or zone == "Blossom" or zone == "Marsh"
	if zone ~= "Town" and (road < 5.6 + noise(x * 0.15, z * 0.15, 3.3) * 1.5 or Zones.campAt(x, z, 17)) then
		return early and "Sand" or "Cobblestone"
	end
	local n = noise(x * 0.045, z * 0.045, 6.6) + noise(x * 0.13, z * 0.13, 2.2) * 0.5
	local vein = abs(noise(x * 0.035, z * 0.035, 7.7))
	if zone == "Town" or zone == "Meadow" then
		return n > 0.42 and "Ground" or "Grass"
	elseif zone == "Blossom" then
		return n > 0.02 and "LeafyGrass" or "Grass"
	elseif zone == "Marsh" then
		return n > 0.12 and "Mud" or "Grass"
	elseif zone == "Frost" then
		return n > 0.4 and "Glacier" or n < -0.45 and "Rock" or "Snow"
	elseif zone == "Hollow" then
		return n > 0.25 and "Rock" or n < -0.25 and "Mud" or "Ground"
	elseif zone == "Canyon" then
		return n > 0.3 and "Limestone" or "Sandstone"
	elseif zone == "Ember" then
		local _, d = cone(x, z)
		if d < 21 then
			return "CrackedLava"
		elseif d < VOLCANO.r then -- lava runs down the sides
			return abs(noise(math.atan2(z - VOLCANO.z, x - VOLCANO.x) * 3.2, d * 0.012, 8.8)) < 0.035 and "CrackedLava" or n > 0.3 and "Rock" or "Basalt"
		end
		return vein < 0.045 and "CrackedLava" or "Basalt"
	end
	return n > 0.3 and "Rock" or "Slate"
end

Zones.Colors = {
	Grass = rgb(106, 160, 74), Ground = rgb(98, 84, 58), LeafyGrass = rgb(214, 146, 166), Mud = rgb(74, 70, 52), Sand = rgb(236, 212, 158),
	Snow = rgb(232, 240, 250), Glacier = rgb(150, 200, 232), Ice = rgb(172, 214, 238), Rock = rgb(92, 92, 104), Sandstone = rgb(186, 118, 118),
	Limestone = rgb(158, 106, 138), Basalt = rgb(50, 43, 48), CrackedLava = rgb(255, 110, 40), Slate = rgb(82, 68, 108), Cobblestone = rgb(164, 152, 142),
}

-- Finding the way ------------------------------------------------------------

local nodes -- every point of every road: { x, z, links }
local function network()
	nodes = {}
	local known = {}
	for _, line in Zones.Paths do
		local before
		for _, p in line do
			local key = `{math.round(p[1])} {math.round(p[2])}`
			local node = known[key]
			if not node then
				node = { x = p[1], z = p[2], links = {} }
				known[key] = node
				table.insert(nodes, node)
			end
			if before then
				local d = math.sqrt((node.x - before.x) ^ 2 + (node.z - before.z) ^ 2)
				table.insert(node.links, { before, d })
				table.insert(before.links, { node, d })
			end
			before = node
		end
	end
end
local function nearest(x, z)
	local best, distance
	for _, node in nodes do
		local d = (node.x - x) ^ 2 + (node.z - z) ^ 2
		if not distance or d < distance then
			best, distance = node, d
		end
	end
	return best, math.sqrt(distance)
end
local goal, toward -- the last place asked for, and each point's next step to it

-- the next point to walk to, by road, on the way from one place to another
function Zones.way(from, to)
	if not nodes then
		network()
	end
	local last = nearest(to.X, to.Z)
	if goal ~= last then
		goal, toward = last, {}
		local far, queue, head = { [last] = 0 }, { last }, 1
		while queue[head] do
			local node = queue[head]
			head += 1
			for _, link in node.links do
				local d = far[node] + link[2]
				if d < (far[link[1]] or math.huge) then
					far[link[1]], toward[link[1]] = d, node
					table.insert(queue, link[1])
				end
			end
		end
	end
	local node, off = nearest(from.X, from.Z)
	while off < 36 and toward[node] do
		node = toward[node]
		off = math.sqrt((node.x - from.X) ^ 2 + (node.z - from.Z) ^ 2)
	end
	if node == last and off < 36 then
		return to
	end
	return Vector3.new(node.x, 2, node.z)
end

-- is anything laid on the ground here or a step away? Grass would grow straight through it
local NEAR = { { 0, 0 }, { 3.2, 0 }, { -3.2, 0 }, { 0, 3.2 }, { 0, -3.2 }, { 2.6, 2.6 }, { -2.6, 2.6 }, { 2.6, -2.6 }, { -2.6, -2.6 } }
local bare = {} -- { x, z, radius } where no grass grows: the egg nests; filled in by World
function Zones.keepBare(x, z, radius)
	table.insert(bare, { x, z, radius })
end
local function covered(x, z)
	for _, b in bare do
		if (x - b[1]) ^ 2 + (z - b[2]) ^ 2 < b[3] ^ 2 then
			return true
		end
	end
	for _, step in NEAR do
		local px, pz = x + step[1], z + step[2]
		if workspace:Raycast(Vector3.new(px, Zones.height(px, pz) + 2.2, pz), Vector3.new(0, -3.2, 0)) then
			return true
		end
	end
	return false
end

-- fills in the ground; the server does this once, after everything else is built
function Zones.sculpt(terrain)
	for name, color in Zones.Colors do
		terrain:SetMaterialColor(Enum.Material[name], color)
	end
	terrain.WaterColor = rgb(40, 124, 158)
	terrain.WaterTransparency = 0.35
	terrain.WaterReflectance = 0.9 -- calm water mirrors the sky and scenery
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	local SEA = -2.4
	-- how full a 4-stud cell is for a surface at this height; the surface sits 2 above the fill line
	local function fill(height, bottom)
		return clamp((height - 2 - bottom) / 4, 0, 1)
	end
	terrain:FillBlock(CFrame.new(0, SEA - 4, -576), Vector3.new(2048, 8, 2560), Enum.Material.Water)
	-- in squares of 32 cells, each only as tall as its own hills
	local X0, Z0, N, Y0 = -704, -1408, 32, -12
	for square = 0, 11 * 13 - 1 do
		local x0, z0 = X0 + square % 11 * N * 4, Z0 + square // 11 * N * 4
		local heights, top = table.create(N * N), -10
		for i = 1, N do
			for k = 1, N do
				local height = Zones.height(x0 + i * 4 - 2, z0 + k * 4 - 2)
				heights[(i - 1) * N + k] = height
				top = max(top, height)
			end
		end
		if top <= -10 then
			continue -- open sea
		end
		local NY = math.ceil((top + 2 - Y0) / 4) + 1
		local solid, liquid, material = table.create(N), table.create(N), table.create(N)
		for i = 1, N do
			solid[i], liquid[i], material[i] = {}, {}, {}
			for j = 1, NY do
				solid[i][j], liquid[i][j], material[i][j] = table.create(N, 0), table.create(N, 0), table.create(N, Enum.Material.Air)
			end
			for k = 1, N do
				local x, z = x0 + i * 4 - 2, z0 + k * 4 - 2
				local height, surface = heights[(i - 1) * N + k], Enum.Material[Zones.surface(x, z)]
				if surface == Enum.Material.Grass and (z > -60 or Zones.room(x, z) < 8) and covered(x, z) then
					surface = Enum.Material.Ground -- bare earth along paths and under floors
				end
				local wet = SEA
				for _, p in Zones.Ponds do
					if not p.frozen and (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.r + 3) ^ 2 then
						wet = -0.7
					end
				end
				for j = 1, NY do
					local bottom = Y0 + (j - 1) * 4
					local s = fill(height, bottom)
					if s > 0 then
						solid[i][j][k] = max(s, 1 / 256)
						material[i][j][k] = surface
					end
					if height < wet then
						liquid[i][j][k] = clamp((wet - bottom) / 4, 0, 1) -- water, unlike ground, sits right at its fill line
					end
				end
			end
		end
		terrain:WriteVoxelChannels(Region3.new(Vector3.new(x0, Y0, z0), Vector3.new(x0 + N * 4, Y0 + NY * 4, z0 + N * 4)), 4, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
	end
end

return Zones
