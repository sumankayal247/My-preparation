-- Plays the real server code on Roblox with simulated players.
-- python3 tests/cloud/run.py tests/cloud/server.luau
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
source = swap(source, "local function remote(name)", "local remote = shared.Mock.remote\nlocal function unused(name)")
source = source:gsub("prompt%.Triggered:Connect%(", "shared.Mock.hook(prompt, ")
source = swap(source, "stats.Parent = player", "stats.Parent = player.Holder")
source = swap(source, "\nwhile true do\n", "\ntask.spawn(function()\nwhile true do\n") .. "\nend)\nreturn { sessions = sessions, guard = guard, plots = plots }"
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

local a, b = bot(1, "Ana"), bot(2, "Ben")
join(a)
join(b)
local sa, sb = game_.sessions[a], game_.sessions[b]
check("players join with their own plots", sa and sb and sa.plot ~= sb.plot)
check("spawn on own plot", (at(a) - game_.plots[sa.plot].center).Magnitude < 10)
check("save system reachable", sa.loaded)

local MEADOW, MEADOW2 = Vector3.new(-35, 3, -80), Vector3.new(50, 3, -82)
local grab = eggNear(MEADOW)
grab(a)
check("cannot grab from far away", not sa.carrying)
warp(a, MEADOW)
grab(a)
check("grabs when close", sa.carrying == "Meadow")
check("egg shows above the carrier", a.Character:FindFirstChild("CarriedEgg") ~= nil)
check("carrier is slower", a.Character.Humanoid.WalkSpeed == 13, a.Character.Humanoid.WalkSpeed)
warp(b, MEADOW)
grab(b)
check("one egg cannot be taken twice", not sb.carrying)
task.wait(3.3)
check("new players cannot be robbed", sa.carrying and not sb.carrying)
warp(a, game_.plots[sa.plot].center + Vector3.new(0, 3, 0))
task.wait(0.3)
check("teleporting home loses the egg", not sa.carrying and not said("Hatched"))
check("guide goes back a step", sa.data.step == 1, sa.data.step)

warp(a, MEADOW2)
eggNear(MEADOW2)(a)
walk(a, game_.plots[sa.plot].center + Vector3.new(0, 3, 0), 22)
check("walking home hatches the egg", not sa.carrying and said("Hatched"))
check("guide moves on", sa.data.step == 3, sa.data.step)
remotes.UsePower.OnServerEvent:Fire(a)
check("speed power works", a.Character.Humanoid.WalkSpeed == 28, a.Character.Humanoid.WalkSpeed)
check("guide finishes", sa.data.step == 4)
local readyAt = sa.power.readyAt
task.wait(0.2)
remotes.UsePower.OnServerEvent:Fire(a)
check("no second use during cooldown", sa.power.readyAt == readyAt)

sb.data.step = 4
warp(b, Vector3.new(-160, 3, 0))
task.wait(math.max(0, 14))
check("egg came back", eggNear(MEADOW) ~= nil)
warp(a, MEADOW)
eggNear(MEADOW)(a)
warp(b, MEADOW + Vector3.new(2, 0, 0))
task.wait(1)
check("immune just after grabbing", sa.carrying and not sb.carrying)
sb.data.creatures.Shade = 1
task.wait(0.2)
remotes.Equip.OnServerEvent:Fire(b, "Shade")
task.wait(0.2)
remotes.UsePower.OnServerEvent:Fire(b)
check("invisibility turns on", b:GetAttribute("Invisible") == true)
task.wait(2.5)
check("theft works in the wild", sb.carrying == "Meadow" and not sa.carrying)
check("stealing ends invisibility", b:GetAttribute("Invisible") == false)
task.wait(6.5)
check("victim can steal back", sa.carrying == "Meadow", sa.carrying)
task.wait(4)
check("same thief must wait", sa.carrying == "Meadow")

warp(b, game_.guard.Position + Vector3.new(3, 3, 0))
task.wait(0.3)
check("Guardian sends players home", (at(b) - game_.plots[sb.plot].center).Magnitude < 10)
warp(a, Vector3.new(-35, 3, -110))
local start = game_.guard.Position
task.wait(1)
check("Guardian moves toward carriers", (game_.guard.Position - start).Magnitude > 5, (game_.guard.Position - start).Magnitude)

local TOWER = Vector3.new(-70, 43, -310)
warp(b, TOWER)
eggNear(TOWER)(b)
check("tower egg needs climbing", not sb.carrying)

local plot = game_.plots[sb.plot]
sb.data.coins = 0 -- the borrowed Shade has been earning
prompts[plot.prompt](b)
check("cannot upgrade without coins", sb.data.house == 1)
sb.data.coins = 200
prompts[plot.prompt](a)
check("cannot upgrade someone else's house", sb.data.house == 1)
prompts[plot.prompt](b)
check("house upgrades", sb.data.house == 2 and sb.data.coins < 100, sb.data.coins)
local before = sb.data.coins
task.wait(3.1)
check("ranking score and best beast are shared", b:GetAttribute("Score") > 0 and b:GetAttribute("Best") == "Shade", b:GetAttribute("Best"))
check("home beasts are placed", game_.plots[sb.plot].live:FindFirstChild("BeastSpot") ~= nil)
check("coins are earned", sb.data.coins > before, sb.data.coins - before)
remotes.Equip.OnServerEvent:Fire(b, "Magmaw")
check("cannot equip a critter you don't own", sb.data.equipped == "Shade")
remotes.Equip.OnServerEvent:Fire(b, { "x" })

sb.power = { activeUntil = 0, readyAt = os.clock() + 30 }
sb.data.powerReady = os.time() + 30
leave(b)
check("plot is cleared", game_.plots[2].live == nil)
join(b)
sb = game_.sessions[b]
check("progress is saved", sb.data.house == 2 and sb.data.creatures.Shade == 1)
check("rejoining keeps the cooldown", sb.power and sb.power.readyAt - os.clock() > 15, sb.power and sb.power.readyAt - os.clock())
local old = a.Character
old.HumanoidRootPart.Anchored = false
old.Humanoid.Health = 0
task.wait(6)
check("respawns at home after dying", a.Character.Humanoid.Health > 0 and not sa.carrying)
for i = 3, 13 do
	task.spawn(join, bot(i, "Bot" .. i))
end
task.wait(6)
local count = 0
for _ in game_.sessions do count += 1 end
check("13th player is turned away", count == 12, count)
print(failed == 0 and "ALL PASSED" or `{failed} FAILED`)
return failed
