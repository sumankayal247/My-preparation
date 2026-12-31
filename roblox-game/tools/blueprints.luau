-- lune run tools/blueprints <out.json>: part lists that tools/make_meshes.py sculpts into meshes
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local load = require("./load")
local Build, Config = load("Build"), load("Config")
local CFrame, Color3 = roblox.CFrame, roblox.Color3

local function collect(model)
	local list = {}
	for _, p in model:GetDescendants() do
		if p.ClassName == "Part" or p.ClassName == "WedgePart" then
			table.insert(list, {
				name = p.Name,
				shape = p.ClassName == "WedgePart" and "Wedge" or p:FindFirstChildOfClass("SpecialMesh") and "Egg" or p.Shape.Name,
				size = { p.Size.X, p.Size.Y, p.Size.Z },
				cf = { p.CFrame:GetComponents() },
				color = { p.Color.R, p.Color.G, p.Color.B },
				material = p.Material.Name,
			})
		end
	end
	return list
end

local out = {}
for name in Config.Creatures do
	out[name] = collect(Build.critter(name, CFrame.new(), 1))
end
for kind in Config.Eggs do
	out[kind .. "Egg"] = collect(Build.egg(kind, CFrame.new(), 1))
end
out.Guardian = collect(Build.guardian(CFrame.new()))
for level = 1, 5 do
	-- the roof is dyed per plot in game, so mark it with an unmistakable colour
	out["House" .. level] = collect(Build.house(level, CFrame.new(), Color3.new(1, 0, 1)))
end
fs.writeFile(process.args[1], serde.encode("json", out))
