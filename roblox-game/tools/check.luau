-- syntax-checks every script
local fs = require("@lune/fs")
local luau = require("@lune/luau")
for _, folder in { "shared", "server", "client", "first" } do
	for _, file in fs.readDir("src/" .. folder) do
		if file:sub(-5) == ".luau" then
			luau.compile(fs.readFile(`src/{folder}/{file}`))
		end
	end
end
print("syntax ok")
