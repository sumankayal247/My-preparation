-- Everything that grows or lies about. Where each thing stands is worked out from the map alone,
-- square by square, so the server knows it without building it, and every player's device builds
-- only what is around them (client/Scenery).
local Build = require("./Build")
local Config = require("./Config")
local Zones = require("./Zones")

local Nature = { CELL = 64 }
local rgb = Color3.fromRGB
local at = CFrame.new
local noise = math.noise

local DARKWOOD, ROCK, DARKROCK = rgb(105, 72, 50), rgb(128, 128, 145), rgb(92, 92, 112)
local GREENS = { rgb(95, 180, 80), rgb(120, 195, 85), rgb(75, 160, 85) }

-- the same numbers every time, so the map never changes
local seed = 7
local function random(low, high)
	seed = (seed * 16807) % 2147483647
	return low + (high - low) * seed / 2147483647
end
Nature.random = random

-- pieces -----------------------------------------------------------------

function Nature.prop(parent, name, position, size, colors)
	return Build.mesh(name, at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent, colors)
end
local prop = Nature.prop

local HIDDEN = { transparency = 1, shadow = false }
-- kind: true for a dead tree, or the name of a model
function Nature.tree(parent, position, size, kind)
	local base = at(position) * CFrame.Angles(0, random(0, 6), 0)
	local made = Build.mesh(type(kind) == "string" and kind or kind and "DeadTree" or random(0, 1) < 0.5 and "TreeA" or "TreeB", base, size, parent)
	if made then
		made:AddTag("Sway")
		Build.disc(parent, 9 * size, 1.7 * size, base * at(0, 4.5 * size, 0), DARKWOOD, HIDDEN)
		return
	end
	Build.disc(parent, 9 * size, 1.7 * size, base * at(0, 4.5 * size, 0), DARKWOOD)
	local color = kind and rgb(150 + random(0, 40), 110, 190) or GREENS[math.floor(random(1, 3.99))]
	for i, blob in { { 0, 11, 0, 8.5 }, { 2.6, 9.4, 1, 6 }, { -2.4, 9.8, -1.4, 6.4 }, { 0.4, 14.4, 0.4, 5.6 } } do
		local s = blob[4] * size
		Build.part(parent, Vector3.new(s, s * 0.85, s), base * at(blob[1] * size, blob[2] * size, blob[3] * size), color:Lerp(rgb(255, 255, 200), i == 4 and 0.18 or i * 0.03), { shape = "Egg", solid = false })
	end
end
local tree = Nature.tree

function Nature.pine(parent, position, size, snowy)
	local made = Build.mesh(snowy and "SnowPine" or "Pine", at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent)
	if made then
		made:AddTag("Sway")
		Build.disc(parent, 9 * size, 1.5 * size, at(position) * at(0, 4.5 * size, 0), DARKWOOD, HIDDEN)
		return
	end
	Build.disc(parent, 5 * size, 1.5 * size, at(position) * at(0, 2.5 * size, 0), DARKWOOD)
	for i = 0, 4 do
		Build.disc(parent, 2.4 * size, (9 - i * 1.7) * size, at(position) * at(0, (5 + i * 2.2) * size, 0), rgb(45 + i * 9, 115 + i * 11, 90 + i * 4), { solid = false })
	end
end
local pine = Nature.pine

function Nature.rock(parent, position, size, color)
	if Build.mesh(color and color ~= ROCK and "RockB" or "RockA", at(position) * CFrame.Angles(0, random(0, 6), 0), size * 1.2, parent) then
		Build.part(parent, Vector3.new(size * 1.1, size * 1.1, size * 1.1), at(position) * at(0, size * 0.2, 0), ROCK, { shape = "Ball", transparency = 1, shadow = false })
		return
	end
	Build.part(parent, Vector3.new(size * 1.3, size, size), at(position) * at(0, size * 0.25, 0) * CFrame.Angles(random(-0.3, 0.3), random(0, 6), random(-0.3, 0.3)), color or ROCK, { material = "Slate" })
end
local rock = Nature.rock

local function spire(parent, position, size)
	Build.mesh("Spire", at(position) * CFrame.Angles(0, random(0, 6), 0), size, parent)
	Build.disc(parent, 8 * size, 4.5 * size, at(position) * at(0, 4 * size, 0), DARKROCK, HIDDEN)
end

-- pictures laid over a surface: dirt, cracks, moss, runes
function Nature.decal(target, face, texture, color, transparency)
	local d = Instance.new("Decal")
	d.Texture = Config.Textures[texture]
	d.Face = Enum.NormalId[face]
	d.Color3 = color or Color3.new(1, 1, 1)
	d.Transparency = transparency or 0
	d.Parent = target
	return d
end
function Nature.stain(parent, texture, x, z, size, turn, color)
	local y = math.max(Zones.height(x, z), 0)
	local p = Build.part(parent, Vector3.new(size, 0.05, size), at(x, y + 0.12, z) * CFrame.Angles(0, turn or 0, 0), rgb(255, 255, 255), { transparency = 1, solid = false, shadow = false, name = "Stain" })
	Nature.decal(p, "Top", texture, color)
	return p
end

-- what grows where: { chance, how much room it needs, what to place } -------

local PLANTS = {
	Meadow = {
		{ 0.66, 5, function(root, p) tree(root, p, random(0.8, 1.7)) end },
		{ 0.78, 3, function(root, p) prop(root, "Log", p, random(0.7, 1.1)) end },
		{ 1, 2, function(root, p) rock(root, p, random(1.5, 5)) end },
	},
	Blossom = {
		{ 0.85, 5, function(root, p) tree(root, p, random(0.8, 1.8), "TreeC") end },
		{ 1, 2, function(root, p) rock(root, p, random(1.5, 4)) end },
	},
	Marsh = {
		{ 0.5, 5, function(root, p) tree(root, p, random(0.8, 1.7), "Willow") end },
		{ 0.8, 1, function(root, p) prop(root, "Reeds", p, random(0.6, 1.1)) end },
		{ 0.9, 3, function(root, p) prop(root, "Log", p, random(0.7, 1.2)) end },
		{ 1, 2, function(root, p) rock(root, p, random(1.5, 3.5)) end },
	},
	Frost = {
		{ 0.66, 5, function(root, p) pine(root, p, random(0.9, 2), true) end },
		{ 0.82, 3, function(root, p) prop(root, "IceShard", p, random(0.5, 1.8)) end },
		{ 1, 2, function(root, p) rock(root, p, random(1.5, 6)) end },
	},
	Hollow = {
		{ 0.6, 5, function(root, p) pine(root, p, random(1, 2.1)) end },
		{ 0.7, 7, function(root, p) prop(root, "Ruin", p, random(0.7, 1.2)) end },
		{ 0.82, 5, function(root, p) spire(root, p, random(0.6, 1.5)) end },
		{ 1, 2, function(root, p) rock(root, p, random(1.5, 6)) end },
	},
	Canyon = {
		{ 0.5, 4, function(root, p) prop(root, "CrystalA", p, random(0.5, 2), { Glow = random(0, 1) < 0.5 and rgb(120, 220, 255) or rgb(255, 130, 230) }) end },
		{ 0.75, 5, function(root, p) spire(root, p, random(0.7, 2)) end },
		{ 1, 2, function(root, p) rock(root, p, random(2, 6), rgb(175, 120, 140)) end },
	},
	Ember = {
		{ 0.4, 4, function(root, p) prop(root, "LavaRock", p, random(0.6, 1.8), { Glow = rgb(255, 105, 30) }) end },
		{ 0.7, 5, function(root, p) spire(root, p, random(0.6, 2)) end },
		{ 1, 5, function(root, p) tree(root, p, random(0.7, 1.4), true) end },
	},
	Moor = {
		{ 0.5, 5, function(root, p) tree(root, p, random(0.8, 1.8), true) end },
		{ 0.87, 3, function(root, p) prop(root, "Mushroom", p, random(0.6, 2.4), { Glow = random(0, 1) < 0.5 and rgb(110, 255, 220) or rgb(200, 130, 255) }) end },
		{ 1, 7, function(root, p) prop(root, "Ruin", p, random(0.6, 1.1)) end },
	},
}
-- tall things stand close together in woods and far apart in clearings
local THICK = { Meadow = 16, Blossom = 21, Marsh = 18, Frost = 20, Hollow = 22, Canyon = 15, Ember = 14, Moor = 17 }

local COVER = { Town = "TuftFlower", Meadow = "TuftFlower", Blossom = "Tuft", Marsh = "Tuft", Hollow = "TuftDead", Moor = "TuftDead" }
local WEAR = { Town = "Leaves", Meadow = "Leaves", Blossom = "Leaves", Marsh = "Moss", Hollow = "Moss", Canyon = "Cracks", Ember = "Lava", Moor = "Cracks" }
local RING = Vector3.new(150, 0, 5)

local function start(cx, cz, layer)
	seed = (math.abs(cx * 73856093 + cz * 19349663 + layer * 83492791) + 11) % 2147483646 + 1
	for _ = 1, 3 do
		random(0, 1)
	end
end

-- the tall things of one square of the map: { x, y, z, room, make, seed }
local tallOf = {}
function Nature.tall(cx, cz)
	local key = cx * 1000 + cz
	local list = tallOf[key]
	if list then
		return list
	end
	list = {}
	tallOf[key] = list
	local x0, z0 = cx * Nature.CELL, cz * Nature.CELL
	if z0 > -48 or Zones.shore(x0 + 32, z0 + 32) > 50 then
		return list
	end
	start(cx, cz, 1)
	for _ = 1, 30 do
		local x, z, roll, luck, own = x0 + random(0, 64), z0 + random(0, 64), random(0, 1), random(0, 1), math.floor(random(1, 2e9))
		local zone = Zones.at(x, z)
		local wood = math.clamp(0.62 + noise(x * 0.011, z * 0.011, 12.4) * 1.5, 0.12, 1)
		if z > -50 or not PLANTS[zone] or luck > THICK[zone] / 24 * wood or Zones.shore(x, z) > -15 then
			continue
		end
		for _, plant in PLANTS[zone] do
			if roll <= plant[1] then
				local edge, pond = Zones.room(x, z)
				local lava = zone == "Ember" and math.sqrt((x - Zones.Sights.Ember.x) ^ 2 + (z - Zones.Sights.Ember.z) ^ 2) < Zones.Sights.Ember.r - 14
				local free = not pond and not lava and edge > plant[2] * 0.7 - 1
				for _, other in list do -- never one inside another
					free = free and (other.x - x) ^ 2 + (other.z - z) ^ 2 > (other.room + plant[2]) ^ 2 * 0.5
				end
				if free then
					table.insert(list, { x = x, y = Zones.height(x, z) - 0.3, z = z, room = plant[2], make = plant[3], seed = own })
				end
				break
			end
		end
	end
	return list
end

-- grass, flowers and litter of one square: only seen from close by
function Nature.small(cx, cz)
	local list = {}
	local x0, z0 = cx * Nature.CELL, cz * Nature.CELL
	if Zones.shore(x0 + 32, z0 + 32) > 50 then
		return list
	end
	start(cx, cz, 2)
	local function open(x, z, room)
		if Zones.shore(x, z) > -15 then
			return false
		elseif z > -48 then -- town: between the roads, never on a floor
			return z < 41 and math.abs(z + 40) > 3 and math.abs(x) > 8 + room and math.abs(math.abs(x) - 110) > 6 + room and Vector3.new(x, 0, z - 8).Magnitude > 34 + room and Vector3.new(math.abs(x) - 50, 0, z - 2).Magnitude > 22 + room
				and (Vector3.new(x, 0, z) - RING).Magnitude > 32 + room and not (x > 100 and x < 130 and math.abs(z - 5) < 7 + room) and not (x > 14 and x < 38 and z < -14)
		end
		return Zones.room(x, z) > room
	end
	for i = 1, 13 do
		local x, z, own = x0 + random(0, 64), z0 + random(0, 64), math.floor(random(1, 2e9))
		local kind = COVER[Zones.at(x, z)]
		if kind and open(x, z, -3) and Zones.road(x, z) > 6.5 then
			table.insert(list, { x = x, y = Zones.height(x, z) - 0.1, z = z, seed = own, make = function(root, p)
				local m = prop(root, i % 3 == 0 and kind == "TuftFlower" and "Tuft" or kind, p, random(0.4, 0.8))
				for _, piece in m and m:GetChildren() or {} do
					piece.CastShadow = false
				end
			end })
		end
	end
	for _ = 1, 3 do -- worn and littered patches, so no stretch of ground repeats
		local x, z, size, own = x0 + random(0, 64), z0 + random(0, 64), random(9, 20), math.floor(random(1, 2e9))
		local zone = Zones.at(x, z)
		-- only where it's level enough for a flat picture
		if WEAR[zone] and open(x, z, 2) then
			local h = Zones.height(x, z)
			if math.abs(Zones.height(x + 6, z) - h) < 0.15 and math.abs(Zones.height(x - 6, z) - h) < 0.15 and math.abs(Zones.height(x, z + 6) - h) < 0.15 and math.abs(Zones.height(x, z - 6) - h) < 0.15 then
				table.insert(list, { x = x, y = h, z = z, seed = own, make = function(root)
					Nature.stain(root, WEAR[zone], x, z, size, random(0, 6), zone == "Blossom" and rgb(255, 170, 200) or nil)
				end })
			end
		end
	end
	return list
end

function Nature.place(item, parent)
	seed = item.seed
	item.make(parent, Vector3.new(item.x, item.y, item.z))
end

-- is a spot clear of trees and boulders?
function Nature.clear(x, z, room)
	local cx, cz = x // Nature.CELL, z // Nature.CELL
	for i = cx - 1, cx + 1 do
		for k = cz - 1, cz + 1 do
			for _, item in Nature.tall(i, k) do
				if (item.x - x) ^ 2 + (item.z - z) ^ 2 < (item.room + room) ^ 2 then
					return false
				end
			end
		end
	end
	return true
end

return Nature
