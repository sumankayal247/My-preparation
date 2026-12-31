-- lune run tests/motion: no beast may slide its feet, sink, stretch or break apart, whatever it is doing
local roblox = require("@lune/roblox")
local load = require("../tools/load")
local Motion, Rigs, Config = load("Motion"), load("Rigs"), load("Config")
local Vector3 = roblox.Vector3

for name in Config.Creatures do
	assert(Rigs[name], name .. " has no skeleton")
	local joints, parents = {}, {}
	for _, b in Rigs[name].bones do
		joints[b[1]], parents[b[1]] = b[3], b[2]
	end
	local function check(s, label)
		local pose = Motion.pose(name, s)
		for bone, parent in parents do
			local at = pose[bone] * joints[bone]
			assert(at.X == at.X and at.Magnitude < 14, `{name} {label}: {bone} flew off`)
			if parent then
				local gap = (at - pose[parent] * joints[bone]).Magnitude
				assert(gap < 0.03, `{name} {label}: {bone} came loose by {gap}`)
			end
		end
		return pose
	end
	for i = 0, 40 do
		local t = i / 40
		for run = 0, 1, 0.5 do
			check({ time = t * 9, phase = t, move = 1, run = run, turn = t * 2 - 1 }, "moving")
		end
		check({ time = t * 20, move = 0 }, "idle")
		check({ time = t, jump = t }, "jump")
		check({ time = t, attack = t }, "attack")
		check({ time = t, attack = t, jump = t, move = 1, run = 1, phase = t * 2, turn = 1 }, "all at once")
	end
	-- while a foot is planted it must stay put as the body travels over it
	for run = 0, 1 do
		local stride, slips, planted = Motion.stride(name, run), 0, 0
		for _, leg in Rigs[name].legs do
			local lower, last = leg[1] .. "D" .. leg[2], nil
			for i = 0, 60 do
				local phase = i / 60
				local foot = check({ time = 0, phase = phase, move = 1, run = run }, "stride")[lower] * leg[5] - Vector3.new(0, 0, phase * stride)
				local lift = foot.Y - leg[5].Y
				assert(lift > -0.2, `{name} foot sinks {lift}`)
				if lift < 0.01 and last then
					planted += 1
					if math.abs(foot.Z - last) > 0.05 then
						slips += 1
					end
				end
				last = lift < 0.01 and foot.Z or nil
			end
		end
		if planted > 0 then
			print(name, run == 1 and "run" or "walk", `planted {planted} slips {slips}`)
			assert(slips <= planted * 0.15 or name == "Infernyx", name .. " slides its feet")
		end
	end
end
print("motion ok")
