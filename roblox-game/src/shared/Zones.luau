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

Zones.Ponds = {
	{ x = 166, z = -72, r = 15 }, { x = 172, z = -132, r = 15 }, { x = 92, z = -128, r = 13 },
	{ x = -168, z = -236, r = 20, frozen = true },
}

-- crossing lines wander, so areas never meet in a straight edge
function Zones.at(x, z)
	local wobble = noise(x * 0.021, z * 0.021, 3.7) * 26
	local deep = z + wobble
	if z > -44 then
		return "Town"
	elseif deep > -150 then
		local side = x + noise(z * 0.03, 8.1) * 20
		return side < -72 and "Blossom" or side > 86 and "Marsh" or "Meadow"
	elseif deep > -280 then
		local side = x + noise(z * 0.03, 5.3) * 18
		return side < -56 and "Frost" or side > 48 and "Canyon" or "Hollow"
	end
	return x + noise(z * 0.03, 2.9) * 18 < 4 and "Ember" or "Moor"
end

local flat = {} -- { x, z, radius } kept level: nests and the lair; filled in by World
function Zones.keepFlat(x, z, radius)
	table.insert(flat, { x, z, radius })
end

local function smooth(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- distance outside the island's rounded outline (negative inside)
local function shore(x, z)
	local dx, dz = max(abs(x) - 175, 0), max(abs(z + 100) - 262, 0)
	return math.sqrt(dx * dx + dz * dz) - 40 + noise(x * 0.02, z * 0.02, 1.3) * 9
end

function Zones.height(x, z)
	local out = shore(x, z)
	if out > -4 then
		return max(-10, -(out + 4) * 0.22)
	end
	local level = smooth(-48, -66, z) * smooth(-4, -26, out)
	if z > -148 then
		level *= smooth(9, 24, abs(x))
	end
	if z > -72 then
		level *= smooth(9, 22, abs(abs(x) - 110))
	end
	for _, spot in flat do
		local dx, dz = x - spot[1], z - spot[2]
		level *= smooth(spot[3], spot[3] + 18, math.sqrt(dx * dx + dz * dz))
	end
	local pond = 0
	for _, p in Zones.Ponds do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
		level *= smooth(p.r, p.r + 14, d)
		if not p.frozen then
			pond = max(pond, 1 - smooth(p.r - 7, p.r, d))
		end
	end
	local hills = (noise(x * 0.018, z * 0.018, 9.2) + 0.5) * 6 + noise(x * 0.06, z * 0.06, 4.4) * 1.6
	return max(0, hills) * level - pond * 3.4
end

-- which material covers a spot: each area mixes three, chosen by layered noise
function Zones.surface(x, z)
	if shore(x, z) > -13 then
		return "Sand"
	end
	for _, p in Zones.Ponds do
		local d = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) + noise(x * 0.2, z * 0.2) * 3
		if d < p.r + 2 then
			return p.frozen and "Ice" or "Mud"
		end
	end
	local zone = Zones.at(x, z)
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
		return vein < 0.045 and "CrackedLava" or "Basalt"
	end
	return n > 0.3 and "Rock" or "Slate"
end

Zones.Colors = {
	Grass = rgb(106, 160, 74), Ground = rgb(98, 84, 58), LeafyGrass = rgb(214, 146, 166), Mud = rgb(74, 70, 52), Sand = rgb(236, 212, 158),
	Snow = rgb(232, 240, 250), Glacier = rgb(150, 200, 232), Ice = rgb(172, 214, 238), Rock = rgb(92, 92, 104), Sandstone = rgb(186, 118, 118),
	Limestone = rgb(158, 106, 138), Basalt = rgb(50, 43, 48), CrackedLava = rgb(255, 110, 40), Slate = rgb(82, 68, 108),
}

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
	terrain:FillBlock(CFrame.new(0, SEA - 4, -100), Vector3.new(2048, 8, 2048), Enum.Material.Water)
	local X0, Z0, NX, NZ, Y0, NY = -260, -460, 130, 180, -12, 6
	for part = 0, 5 do -- in strips, so joining players aren't held up by one long step
		local nz = NZ / 6
		local z0 = Z0 + part * nz * 4
		local solid, liquid, material = table.create(NX), table.create(NX), table.create(NX)
		for i = 1, NX do
			solid[i], liquid[i], material[i] = {}, {}, {}
			for j = 1, NY do
				solid[i][j], liquid[i][j], material[i][j] = table.create(nz, 0), table.create(nz, 0), table.create(nz, Enum.Material.Air)
			end
			for k = 1, nz do
				local x, z = X0 + i * 4 - 2, z0 + k * 4 - 2
				local height, surface = Zones.height(x, z), Enum.Material[Zones.surface(x, z)]
				if surface == Enum.Material.Grass and covered(x, z) then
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
		terrain:WriteVoxelChannels(Region3.new(Vector3.new(X0, Y0, z0), Vector3.new(X0 + NX * 4, Y0 + NY * 4, z0 + nz * 4)), 4, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
	end
end

return Zones
