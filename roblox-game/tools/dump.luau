-- lune run tools/dump <out.json>: writes the map and a model line-up for tools/preview.mjs
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local load = require("./load")
local Build, World, Config = load("Build"), load("World"), load("Config")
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
		if slot <= i then
			Build.critter(name, plot.slots[slot] * CFrame.new(0, 1.6 * Config.Creatures[name].scale, 0), Config.Creatures[name].scale, map)
		end
	end
end
for _, nest in World.Nests do
	Build.egg(nest.kind, CFrame.new(nest.position + Vector3.new(0, 2.8, 0)), 1, map)
end
Build.guardian(CFrame.new(World.Lair) * CFrame.Angles(0, math.pi, 0), map)

local mapMeshes = takeMeshes()
local lineup = roblox.Instance.new("Folder")
for i, name in names do
	Build.critter(name, CFrame.new((i - 5) * 9, 1.6, 0), 1, lineup)
end
for level = 1, 5 do
	Build.house(level, CFrame.new((level - 3) * 25, 0, 22), Config.Creatures[names[level]].color, lineup)
end
Build.guardian(CFrame.new(32, 0, 0), lineup)
fs.writeFile(process.args[1], serde.encode("json", { map = collect(map), lineup = collect(lineup), mapMeshes = mapMeshes, lineupMeshes = takeMeshes() }))
print(#collect(map), "map parts")
