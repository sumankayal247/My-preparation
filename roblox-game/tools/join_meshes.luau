-- joins the parts pack_meshes.py received into src/shared/Meshes.rbxm
local fs, process, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/roblox")
local whole
for _, path in process.args do
	local folder = roblox.deserializeModel(fs.readFile(path))[1]
	if whole then
		for _, model in folder:GetChildren() do
			model.Parent = whole
		end
	else
		whole = folder
	end
end
fs.writeFile("src/shared/Meshes.rbxm", roblox.serializeModel({ whole }))
