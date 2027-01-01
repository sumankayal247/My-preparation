-- lune run tools/moves_dump OUT.json: every boss's moves as plain shapes, to draw or to compare
local fs, luau, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/serde"), require("@lune/process")
local Vector3 = require("@lune/roblox").Vector3
local Bosses = luau.load(fs.readFile("src/server/Bosses.luau"), { environment = { Vector3 = Vector3 }, injectGlobals = true })()
local out = {}
for zone, moves in Bosses do
	out[zone] = {}
	for i, move in moves do
		local shapes, time = {}, 0
		local b
		b = { foe = { at = Vector3.new(0, 0, 0) }, target = { at = Vector3.new(4, 0, 15) }, angry = false, aim = function() return math.atan2(4, 15) end, dash = function() end }
		function b.hit(a) a.x, a.z, a.delay = a.x or 0, a.z or 0, a.delay + time table.insert(shapes, a) end
		function b.later(s, run) local t = time time += s b.target = { at = Vector3.new(4 + s * 3, 0, 15 - s * 4) } run(b) time = t end
		move[2](b)
		out[zone][i] = { name = move[1], shapes = shapes }
	end
end
fs.writeFile(process.args[1], serde.encode("json", out))
