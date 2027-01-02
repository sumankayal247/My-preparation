-- Simulated players for server.luau and journey.luau; run.py puts this in front of them.
local results, failed = {}, 0
local function check(name, ok, extra)
	if not ok then
		failed += 1
	end
	print((ok and "PASS  " or "FAIL  ") .. name .. (extra ~= nil and `  ({extra})` or ""))
end

local function signal()
	local handlers = {}
	return {
		Connect = function(_, f) table.insert(handlers, f) end,
		Fire = function(_, ...) for _, f in handlers do task.spawn(f, ...) end end,
	}
end
local fakePlayers = { list = {}, PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end }
local remotes, prompts, sent = {}, {}, {}
shared.Mock = {
	Players = fakePlayers,
	remote = function(name)
		remotes[name] = { OnServerEvent = signal(), FireClient = function(_, player, ...) table.insert(sent, { name, player, ... }) end }
		return remotes[name]
	end,
	hook = function(prompt, f) prompts[prompt] = f end,
}

local server = game.ServerScriptService.Server
local function swap(source, from, to)
	local a, b = source:find(from, 1, true)
	assert(a, "not found: " .. from)
	return source:sub(1, a - 1) .. to .. source:sub(b + 1)
end
server.Data.Source = swap(server.Data.Source, "CritterClash_v1", "Test_" .. game:GetService("HttpService"):GenerateGUID(false):sub(1, 8))
local source = server.Main.Source
source = swap(source, 'game:GetService("Players")', "shared.Mock.Players")
local shop = { PromptGamePassPurchaseFinished = signal(), owned = {} }
function shop.UserOwnsGamePassAsync(_, user, id)
	return shop.owned[`{user} {id}`] == true
end
shared.Mock.shop = shop
source = swap(source, 'game:GetService("MarketplaceService")', "shared.Mock.shop")
shared.Mock.onClose = function(f) shared.Mock.close = f end
source = swap(source, "game:BindToClose(", "shared.Mock.onClose(")
source = swap(source, "local function remote(name)", "local remote = shared.Mock.remote\nlocal function unused(name)")
source = source:gsub("prompt%.Triggered:Connect%(", "shared.Mock.hook(prompt, ")
server.Wild.Source = server.Wild.Source:gsub("prompt%.Triggered:Connect%(", "shared.Mock.hook(prompt, ")
source = swap(source, "stats.Parent = player", "stats.Parent = player.Holder")
source = swap(source, "\nwhile true do\n", "\ntask.spawn(function()\nwhile true do\n") .. "\nend)\nreturn { sessions = sessions, guard = guard, plots = plots, Wild = Wild }"
local module = Instance.new("ModuleScript")
module.Source = source
module.Parent = server
local game_ = require(module)

local realPlayers = game:GetService("Players")
local function bot(id, name)
	local attributes = {}
	local p = { UserId = id, DisplayName = name, Name = name, Parent = true, Holder = Instance.new("Folder"), CharacterAdded = signal() }
	function p:SetAttribute(k, v) attributes[k] = v end
	function p:GetAttribute(k) return attributes[k] end
	function p:Kick(why) p.kicked = why end
	function p:LoadCharacter()
		if p.Character then p.Character:Destroy() end
		local c = realPlayers:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		c.Name = name
		c.HumanoidRootPart.Anchored = true -- moved by the test, not physics
		c:PivotTo(p.RespawnLocation.CFrame + Vector3.new(0, 3, 0))
		p.Character = c
		c.Parent = workspace
		p.CharacterAdded:Fire(c)
	end
	return p
end
local function join(p)
	p.Parent = true
	fakePlayers.PlayerAdded:Fire(p)
	local t = os.clock()
	while not p:GetAttribute("Ready") and os.clock() - t < 15 do task.wait() end
end
local function leave(p)
	p.Parent = nil
	fakePlayers.PlayerRemoving:Fire(p)
	p:SetAttribute("Ready", nil)
	task.wait(2)
end
local function at(p) return p.Character.HumanoidRootPart.Position end
local function warp(p, v) p.Character:PivotTo(CFrame.new(v)) end
local function walk(p, goal, speed)
	while (goal - at(p)).Magnitude > 1 do
		local dt = task.wait()
		local offset = goal - at(p)
		warp(p, at(p) + offset.Unit * math.min(offset.Magnitude, speed * dt))
	end
	task.wait(0.15)
end
local function eggNear(position)
	for prompt, f in prompts do
		if prompt:IsDescendantOf(workspace) and prompt.ActionText == "Grab" and (prompt.Parent.Position - position).Magnitude < 8 then
			return f
		end
	end
	return nil
end
local function said(name, text)
	for _, message in sent do
		if message[1] == name and (not text or tostring(message[3]):find(text, 1, true)) then return true end
	end
	return false
end

