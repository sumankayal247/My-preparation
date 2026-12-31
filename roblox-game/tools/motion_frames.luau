-- lune run tools/motion_frames <out.json> <beast,...> <walk|run|jump|attack|idle> <frames>: poses for previews
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local load = require("./load")
local Motion, Config = load("Motion"), load("Config")
local out, names, action, count = process.args[1], process.args[2]:split(","), process.args[3], tonumber(process.args[4])
local list = {}
for i = 0, count - 1 do
	local t = i / count
	local beasts = {}
	for _, name in names do
		local s = { time = t * 3, phase = 0, move = 0, run = 0 }
		if action == "walk" or action == "run" then
			s.phase, s.move, s.run, s.time = t, 1, action == "run" and 1 or 0, t * 0.6
		elseif action == "jump" or action == "attack" then
			s[action] = t
			s.time = t
		end
		local parts = {}
		for bone, cf in Motion.pose(name, s) do
			parts[bone] = { cf:GetComponents() }
		end
		local g = Config.Creatures[name].glow
		beasts[name] = { parts = parts, y = action == "jump" and Motion.jumpHeight(t, 2.2) or 0, glow = { g.R, g.G, g.B } }
	end
	table.insert(list, beasts)
end
fs.writeFile(out, serde.encode("json", list))
