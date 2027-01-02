-- with bots: friend duels: asking, refusing, a whole fight, leaving, and nothing lost.
local Config = require(game.ReplicatedStorage.Shared.Config)
local World = require(game.ReplicatedStorage.Shared.World)
local a, b, c = bot(1, "Ana"), bot(2, "Ben"), bot(3, "Cy")
for _, p in { a, b, c } do
	p.IsFriendsWithAsync = function(_, id) return p.UserId + id == 3 end
	join(p)
end
local S = game_.sessions
for _, p in { a, b, c } do S[p].data.step = 4 S[p].hurtAt = nil S[p].fighting = nil end
S[a].data.creatures = { Infernyx = 5 } S[a].data.equipped = "Infernyx" S[a].data.level = 40 S[a].data.stage = 20
local skill = remotes.Skill.OnServerEvent
local function send(p, ...) task.wait(0.12) skill:Fire(p, ...) end
local function got(p, kind)
	for i = #sent, 1, -1 do if sent[i][2] == p and sent[i][3] == kind then return sent[i] end end
	return nil
end
task.wait(0.5)
check("friends on one server are noticed", S[a].friends and S[b].friends and not S[c].friends)
local coins, beasts = S[b].data.coins, S[b].data.creatures
send(a, "duel", 2)
check("the other one is asked", got(b, "challenge") ~= nil and a:GetAttribute("Duel") == nil)
send(c, "accept", 1)
check("nobody can accept for someone else", a:GetAttribute("Duel") == nil)
send(b, "refuse", 1)
send(a, "duel", 2) send(b, "accept", 1)
check("no means no for a while", a:GetAttribute("Duel") == nil)
S[a].asked = nil
for _, bad in { "x", 99, 1, 0 / 0 } do send(a, "duel", bad) end
warp(b, World.Ring) S[b].carrying = "Meadow" send(a, "duel", 2) check("no duel while carrying an egg", (S[a].asked or {})[S[b]] == nil) S[b].carrying = nil
send(a, "duel", 2) send(b, "accept", 1)
task.wait(0.2)
check("both are brought to the ring", a:GetAttribute("Duel") == 2 and b:GetAttribute("Duel") == 1 and (at(a) - World.Ring).Magnitude < 16 and (at(b) - World.Ring).Magnitude < 16)
send(c, "duel", 1) check("the ring is for two", got(c, "duel") == nil)
local before = got(a, "duelhealth")
check("nobody is hurt during the countdown", before and before[4] == 1 and before[5] == 1)
task.wait(3.2)
send(a, "special") task.wait(1.2)
local hp = got(b, "duelhealth")
check("a special that lands takes a fifth", hp[4] < 0.85 and hp[4] > 0.6, hp[4])
-- Ben dodges the next one
task.wait(5.2)
send(a, "special") task.wait(0.35) send(b, "dodge") task.wait(0.6)
check("a dodge at the right moment is perfect", got(b, "perfect") ~= nil)
S[b].dodgeReady = 0
local t = os.clock()
while a:GetAttribute("Duel") and os.clock() - t < 62 do send(b, "special") task.wait(0.4) end
check("the fight ends with a winner", a:GetAttribute("Duel") == nil and S[a].data.wins + S[b].data.wins == 1, `{S[a].data.wins}:{S[b].data.wins} {math.round(os.clock() - t)}s`)
check("a much stronger beast has no edge", S[b].data.wins == 1)
check("nobody loses anything", S[b].data.coins >= coins and S[a].data.creatures.Infernyx == 5 and S[a].data.coins >= 0)
S[a].asked, S[b].asked = nil, nil
S[a].fighting, S[b].fighting, S[a].hurtAt, S[b].hurtAt = nil, nil, nil, nil
send(b, "duel", 1) send(a, "accept", 2) task.wait(3.4)
warp(a, World.Ring + Vector3.new(0, 3.6, 40)) task.wait(1.5)
local out = got(a, "duelhealth")
check("standing outside the ring costs health", out[4] < 0.95, out[4])
local wins = S[b].data.wins
leave(a)
check("leaving hands over the win", S[b].data.wins == wins + 1 and b:GetAttribute("Duel") == nil)
check("the laurel is earned at five wins", (function() S[b].data.wins = 5 send(b, "wear", "Laurel") return S[b].data.style.hat == "Laurel" end)())
print(failed == 0 and "ALL PASSED" or failed .. " FAILED")
return failed
