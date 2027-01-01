-- lune run tools/dump <out.json>: writes the map and a model line-up for tools/preview.mjs
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local load = require("./load")
local Build, World, Config = load("Build"), load("World"), load("Config")
local Zones = load("Zones")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

Build.placed = {}
local function takeMeshes()
	local list = {}
	for _, m in Build.placed do
		local s = type(m.scale) == "number" and { m.scale, m.scale, m.scale } or { m.scale.X, m.scale.Y, m.scale.Z }
		table.insert(list, { name = m.name, cf = { m.cf:GetComponents() }, scale = s, glow = m.glow and { m.glow.R, m.glow.G, m.glow.B } })
	end
	Build.placed = {}
	return list
end

local function collect(root)
	local list = {}
	for _, p in root:GetDescendants() do
		if p.ClassName == "Part" or p.ClassName == "WedgePart" then
			local shape = p.ClassName == "WedgePart" and "Wedge" or p.Shape.Name
			if p:FindFirstChildOfClass("SpecialMesh") then
				shape = "Egg"
			end
			table.insert(list, {
				shape = shape,
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = { p.CFrame:GetComponents() },
				color = { p.Color.R, p.Color.G, p.Color.B },
				material = p.Material.Name,
				alpha = 1 - p.Transparency,
			})
		end
	end
	return list
end

local names = {}
for name in Config.Creatures do
	table.insert(names, name)
end
table.sort(names)

local map = roblox.Instance.new("Folder")
local plots = World.build(map)
for i, plot in plots do
	Build.house((i - 1) % 5 + 1, plot.house, plot.tint, map)
	for slot, name in names do
		if slot <= #plot.slots then
			Build.critter(name, plot.slots[slot] * CFrame.new(0, 1.6 * Config.Creatures[name].scale, 0), Config.Creatures[name].scale, map)
		end
	end
end
for _, nest in World.Nests do
	Build.egg(nest.kind, CFrame.new(nest.position + Vector3.new(0, 2.8, 0)), 1, map)
end
Build.guardian(CFrame.new(World.Lair) * CFrame.Angles(0, math.pi, 0), map)

for i, name in { "Dreadlich", "Infernyx", "Sparkit" } do
	local spot = ({ { 0, 6 }, { 10.4, 4 }, { -10.4, 2.8 } })[i]
	local s = Config.Creatures[name].scale * 1.15
	Build.critter(name, World.Podium * CFrame.new(spot[1], spot[2] + 1.6 * s, 0), s, map)
end
local Journey = load("Journey")
for opens, npc in World.Npcs do -- the real ones are avatars, made by server/Townsfolk; blocks stand in for them here
	local c = CFrame.new(npc.position) * CFrame.Angles(0, opens == "train" and 2.5 or math.pi, 0) * CFrame.new(0, 0.3, -1.3)
	Build.part(map, Vector3.new(1.8, 2.2, 1), c * CFrame.new(0, 3.2, 0), roblox.Color3.fromRGB(70, 90, 140), {})
	Build.part(map, Vector3.new(1.8, 2.1, 1), c * CFrame.new(0, 1.05, 0), roblox.Color3.fromRGB(50, 50, 60), {})
	Build.part(map, Vector3.new(1.2, 1.3, 1.2), c * CFrame.new(0, 4.95, 0), roblox.Color3.fromRGB(215, 165, 130), {})
end
for _, zone in Journey.Zones do
	Build.critter(zone.beast, CFrame.new(zone.arena + Vector3.new(0, 1.6 * 2.7, 0)) * CFrame.Angles(0, math.pi, 0), 2.7, map, "Cursed")
end
-- what each player's device would grow around them
local Nature = load("Nature")
for cx = -11, 10 do
	for cz = -21, 0 do
		for _, list in { Nature.tall(cx, cz), Nature.small(cx, cz) } do
			for _, item in list do
				Nature.place(item, map)
			end
		end
	end
end
local mapMeshes = takeMeshes()
local lineup = roblox.Instance.new("Folder")
for i, name in names do
	Build.critter(name, CFrame.new((i - 6) * 9, 1.6, 0), 1, lineup)
end
for level = 1, 5 do
	Build.house(level, CFrame.new((level - 3) * 25, 0, 22), Config.Creatures[names[level]].color, lineup)
end
Build.guardian(CFrame.new(32, 0, 0), lineup)
local ground = { x0 = -704, z0 = -1376, step = 4, nx = 353, nz = 401, points = {}, ponds = Zones.Ponds }
for k = 0, ground.nz - 1 do
	for i = 0, ground.nx - 1 do
		local x, z = ground.x0 + i * 4, ground.z0 + k * 4
		local color = Zones.Colors[Zones.surface(x, z)]
		table.insert(ground.points, { Zones.height(x, z), color.R, color.G, color.B })
	end
end
fs.writeFile(process.args[1], serde.encode("json", { ground = ground, map = collect(map), lineup = collect(lineup), mapMeshes = mapMeshes, lineupMeshes = takeMeshes() }))
print(#collect(map), "map parts")
