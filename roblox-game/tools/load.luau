-- Runs the shared modules outside Roblox, for tests and map previews.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local cache = {}
local function load(name)
	if cache[name] == nil then
		local source = fs.readFile(`src/shared/{name}.luau`)
		-- Lune copies this table, so every global must be listed
		local env = { require = function(path)
			return load((path:gsub("^%./", "")))
		end }
		for _, global in { "Instance", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Vector2", "Enum", "Region3", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange" } do
			env[global] = roblox[global]
		end
		cache[name] = luau.load(source, { debugName = name, environment = env, injectGlobals = true })()
	end
	return cache[name]
end

return load
