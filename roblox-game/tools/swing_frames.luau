-- lune run tools/swing_frames <out.json> <frames>: every cut with a real body's joints, for tools/swing_sheet.mjs
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local CFrame, Vector3 = require("@lune/roblox").CFrame, require("@lune/roblox").Vector3
local load = require("./load")
local Swings, Combat = load("Swings"), load("Combat")
-- child, parent, C0, C1, size: read from Roblox's own R15 body
local function v(x, y, z) return CFrame.new(x, y, z) end
local RIG = {
	{ "Root", "LowerTorso", nil, v(0, -1, 0), v(0, -0.2, 0), { 1.99, 0.4, 1 } },
	{ "Waist", "UpperTorso", "LowerTorso", v(0, 0.2, 0), v(0, -0.849, 0), { 1.94, 1.7, 1 } },
	{ "Neck", "Head", "UpperTorso", v(0, 0.849, 0), v(0, -0.576, 0), { 1.16, 1.18, 1.16 } },
}
for side, s in { Left = -1, Right = 1 } do
	table.insert(RIG, { side .. "Shoulder", side .. "UpperArm", "UpperTorso", v(0.9716 * s, 0.5975, 0), v(-0.5005 * s, 0.4189, 0), { 1, 1.24, 1 } })
	table.insert(RIG, { side .. "Elbow", side .. "LowerArm", side .. "UpperArm", v(0, -0.355, 0), v(0, 0.2747, 0), { 1, 1.12, 1 } })
	table.insert(RIG, { side .. "Wrist", side .. "Hand", side .. "LowerArm", v(0, -0.5322, 0), v(0, 0.1316, 0), { 0.98, 0.32, 1.03 } })
	table.insert(RIG, { side .. "Hip", side .. "UpperLeg", "LowerTorso", v(0.4979 * s, -0.2, 0), v(0, 0.4714, 0), { 0.99, 1.36, 0.97 } })
	table.insert(RIG, { side .. "Knee", side .. "LowerLeg", side .. "UpperLeg", v(0, -0.4493, 0), v(0, 0.4132, 0), { 0.99, 1.3, 0.97 } })
	table.insert(RIG, { side .. "Ankle", side .. "Foot", side .. "LowerLeg", v(0, -0.5965, 0), v(0, 0.106, 0), { 1.01, 0.31, 1 } })
end
local g = { hold = v(0, -0.158, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) * Swings.LEAN }
for _, r in RIG do g[r[1]] = { r[4], r[5] } end
local out, frames = process.args[1], tonumber(process.args[2])
local only = process.args[3]
local function draw(p, style, still)
	local joints, at, parts = Swings.joints(p, g, Swings.Second[style]), {}, {}
	for _, r in RIG do
		local turned = (still and not r[1]:find("^Right[SEW]")) and CFrame.new() or joints[r[1]]
		at[r[2]] = (at[r[3]] or CFrame.new()) * r[4] * turned * r[5]:Inverse()
		table.insert(parts, { name = r[2], cf = { at[r[2]]:GetComponents() }, size = r[6] })
	end
	return { parts = parts, weapon = { (at.RightHand * g.hold):GetComponents() } }
end
local rows = {}
for _, id in (only and only:split(",") or { "IronSword", "StoneHammer", "TideSpear", "ShadowScythe" }) do
	local style = Swings.style(id, Combat.Weapons[id].kind)
	local last = Swings.Hold[style]
	for n, cut in Swings.Cuts[style] do
		local row = { id = id, name = `{style} {n}`, from = cut.from, to = cut.to, frames = {} }
		for i = 0, frames - 1 do
			local x = i / (frames - 1)
			local p = Swings.at(cut, x, last)
			local f = draw(p, style, i == 0 and n == 1)
			f.x = x
			table.insert(row.frames, f)
		end
		last = cut[#cut].pose
		table.insert(rows, row)
	end
end
fs.writeFile(out, serde.encode("json", rows))
