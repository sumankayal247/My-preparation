-- with bots
-- Progress must survive slow saves, quick returns and a server that closes behind the last player.
local Data = require(server.Data)
local real, writing = Data.save, 0
local failed = 0
local function check(name, ok, more) if ok then print("PASS  " .. name) else failed += 1 print("FAIL  " .. name, more) end end
Data.save = function(...)
	writing += 1
	task.wait(3)
	local ok = real(...)
	writing -= 1
	return ok
end
local a = bot(1, "Ann")
join(a)
local s = game_.sessions[a]
check("a new save loads", s ~= nil and s.loaded)
s.data.coins, s.data.stage = 4321, 3
a.Parent = nil
task.spawn(function() fakePlayers.PlayerRemoving:Fire(a) end)
task.wait(0.2)
check("the save is still on its way", writing == 1, writing)
a:SetAttribute("Ready", nil)
join(a)
s = game_.sessions[a]
check("back at once, nothing lost", s.data.coins >= 4321 and s.data.stage == 3, s.data.coins)
s.data.coins = 9999
a.Parent = nil
task.spawn(function() fakePlayers.PlayerRemoving:Fire(a) end)
task.wait(0.2)
check("the server is empty", next(game_.sessions) == nil)
local t = os.clock()
shared.Mock.close()
check("closing waits for the last save", writing == 0 and os.clock() - t > 2, os.clock() - t)
a:SetAttribute("Ready", nil)
join(a)
check("the last player's progress is kept", game_.sessions[a].data.coins >= 9999, game_.sessions[a].data.coins)
-- someone who leaves before their save has loaded keeps the time they were last here
a.Parent = nil
fakePlayers.PlayerRemoving:Fire(a)
task.wait(4)
local b = bot(2, "Ben")
join(b)
check("others can still join", game_.sessions[b] ~= nil and game_.sessions[b].loaded)
print(failed == 0 and "ALL PASSED" or failed .. " FAILED")
