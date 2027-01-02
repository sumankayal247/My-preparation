local PART = "all" -- "a" areas and hats, "b" and "c" special moves, "d" weapons: side by side they finish in time
local OTHERS = PART ~= "all" and PART ~= "a"
-- Runs the real phone/PC screen code on Roblox against a stand-in player, to catch errors.
local rs = game.ReplicatedStorage
local World = require(rs.Shared.World)
World.build(workspace)
local Build, Config = require(rs.Shared.Build), require(rs.Shared.Config)
for _, name in { "UsePower", "Equip", "Train", "Shop", "Skill" } do local r = Instance.new("RemoteEvent") r.Name = name r.Parent = rs end
local events = {}
for _, name in { "State", "Notice", "Hatched", "PowerUsed", "Fight" } do
	local r = Instance.new("BindableEvent") r.Name = name r.Parent = rs events[name] = r
end
local guard = Build.part(workspace, Vector3.new(4, 4, 4), CFrame.new(World.Lair), Color3.new(), { name = "Guardian" })
local egg = Build.egg("Meadow", CFrame.new(0, 3, -80), 1, workspace) egg:SetAttribute("Kind", "Meadow") egg:AddTag("NestEgg")
for i, name in { "Voltfang", "Sparkit", "Magmaw" } do local m = Build.part(workspace, Vector3.one, CFrame.new(i * 8, 0, 60), Color3.new(), { solid = false }) m:SetAttribute("Beast", name) m:AddTag("Critter") end
local home = Build.part(workspace, Vector3.one, CFrame.new(-20, 0, 90), Color3.new()) home:SetAttribute("Level", 5) home:AddTag("Windows")
local Zones = require(rs.Shared.Zones)
Zones.sculpt(workspace.Terrain)

local me = Instance.new("Folder")
local guiHolder = Instance.new("Folder") guiHolder.Name = "PlayerGui" guiHolder.Parent = me
me.Parent = game.ReplicatedStorage -- or its beasts would be taken for a leaver's
local character = game.Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
character.Parent = workspace
local face = setmetatable({ Character = character, UserId = 1, DisplayName = "Ana" }, { __index = function(_, k)
	if k == "RespawnLocation" then return workspace.Island.Plot1.Spawn end
	if k == "HasAppearanceLoaded" then return function() return true end end
	if k == "IsFriendsWithAsync" then return function() return false end end
	local v = me[k]
	if type(v) == "function" then return function(_, ...) return v(me, ...) end end
	return v
end })
local frame = Instance.new("BindableEvent")
shared.Mock = {
	Players = { LocalPlayer = face, GetPlayers = function() return { face, shared.Mock.rival } end, GetPlayerByUserId = function() return face end, PlayerRemoving = Instance.new("BindableEvent").Event },
	Run = { Heartbeat = frame.Event, RenderStepped = frame.Event, PreSimulation = frame.Event, BindToRenderStep = function(_, _, _, f) frame.Event:Connect(f) end },
}
local client = game.StarterPlayer.StarterPlayerScripts.Client
for _, item in client:GetChildren() do
	local s = item.Source
	s = s:gsub('game:GetService%("Players"%)', "shared.Mock.Players"):gsub('game:GetService%("RunService"%)', "shared.Mock.Run")
	s = s:gsub('game:GetService%("ContextActionService"%)', "{ BindAction = function() end }")
	s = s:gsub("OnClientEvent", "Event"):gsub("%.Parent = SoundService", ".Parent = nil")
	s = s:gsub('player:WaitForChild%("PlayerGui"%)', "shared.Mock.Gui")
	s = s:gsub("UsePower:FireServer%(%)", "shared.Mock.used = true"):gsub("Equip:FireServer%(name%)", "shared.Mock.equipped = name")
	item.Source = item:IsA("ModuleScript") and s or s .. "\nreturn true"
end
shared.Mock.Gui = guiHolder
me:SetAttribute("Beast", "Sparkit") me:SetAttribute("Best", "Infernyx") me:SetAttribute("BestLevel", 3) me:SetAttribute("Score", 54321)
me:SetAttribute("Coins", 12345) me:SetAttribute("Income", 7)
local errors = 0
game:GetService("LogService").MessageOut:Connect(function(text, kind)
	if kind == Enum.MessageType.MessageError then errors += 1 end
end)
local main = Instance.new("ModuleScript") main.Source = client.Main.Source main.Parent = client
require(main)
local Hud = require(client.Hud)
local data = require(rs.Shared.Rules).newData(Config)
data.creatures = { Voltfang = 2, Spineback = 1 } data.equipped = "Voltfang" data.forms.Voltfang = 2
require(rs.Shared.Journey).fillQuests(data, math.random)
local function frames(n) for _ = 1, n do frame:Fire(1 / 60) task.wait() end end
events.State:Fire(data, false) frames(3)
for step = 2, 4 do data.step = step events.State:Fire(data, false) frames(3) end
events.Notice:Fire("Run home!", "grab") frames(3)
data.equipped = "Spineback" events.State:Fire(data, false)
events.PowerUsed:Fire("Climb", 10, 50) frames(5)
guard:SetAttribute("Chasing", 1) guard.CFrame = CFrame.new(20, 0, -150) frames(20)
me:SetAttribute("Invisible", true) frames(3) me:SetAttribute("Invisible", false) frames(3)
for _, kind in { "Meadow", "Cave", "Tower" } do
	task.spawn(Hud.hatch, "Dreadlich", 1, true, kind, #kind - 2)
	frames(120)
end
Hud.onEquip("Voltfang") Hud.onEquip("Magmaw")
assert(shared.Mock.equipped == "Voltfang")
egg.Parent = nil frames(2) egg.Parent = workspace frames(3)
-- run past every area with each beast in turn, jumping, fighting, by day and night
local Config_ = Config
local root = character.HumanoidRootPart
root.Anchored = true
workspace.CurrentCamera = workspace.CurrentCamera or Instance.new("Camera", workspace)
local n = 0
for name in Config_.Creatures do
	if OTHERS and n > 3 then break end
	n += 1
	me:SetAttribute("Beast", name)
	for i = 1, 25 do
		root.CFrame = CFrame.new(-150 + n * 24, 3 + (i % 9 == 0 and 4 or 0), 40 - n * 34 + i)
		workspace.CurrentCamera.CFrame = root.CFrame * CFrame.new(0, 6, 14)
		if i == 10 then me:SetAttribute("Act", n) end
		frame:Fire(1 / 60)
	end
	task.wait(0.15)
end
do -- running from area to area: the wild grows ahead, never stutters, and is cleared behind
	local Scenery = require(client.Scenery)
	local slow, most, slowest = 0, 0, 0
	for lap, line in Zones.Paths do
		if OTHERS and lap > 1 then break end
		for i = 1, #line, 2 do
			root.CFrame = CFrame.new(line[i][1], 3, line[i][2])
			workspace.CurrentCamera.CFrame = root.CFrame * CFrame.new(0, 6, 14)
			for _ = 1, 6 do
				local t0 = os.clock() Scenery.step(workspace.CurrentCamera.CFrame.Position) local ms = (os.clock() - t0) * 1000
				slowest = math.max(slowest, ms) if ms > 9 then slow += 1 end
			end
			most = math.max(most, Scenery.built)
		end
		task.wait()
	end
	print("scenery: most things at once", most, "slowest step ms", slowest, "over 9 ms", slow)
	if not OTHERS and most < 300 or most > 3500 then errors += 1 end
	local t0 = os.clock() Scenery.fill(Vector3.new(-330, 10, -1010), 5) print("everything around a camp ms", (os.clock() - t0) * 1000, Scenery.ready())
	if not Scenery.ready() then errors += 1 end
end
local loose = 0
for _, m in workspace:GetChildren() do
	if m:IsA("Model") and Config_.Creatures[m.Name] then
		local size = m:GetExtentsSize()
		if size.Magnitude > 22 or size ~= size then loose += 1 print("SCATTERED", m.Name, size) end
	end
end
print("beasts in one piece", loose == 0)
errors += loose
root.CFrame = CFrame.new(20, 3, 70) workspace.CurrentCamera.CFrame = CFrame.new(20, 8, 84)
frames(60)
local board = 0
for _, d in workspace:GetDescendants() do if d:IsA("TextLabel") and d.Text == "54.3K" then board += 1 end end
print("ranking shows score", board >= 2, "podium beast", workspace:FindFirstChild("Winner") ~= nil, "rooms", workspace:FindFirstChild("Rooms") and #workspace.Rooms:GetChildren())
do -- the winner stands on the podium beside every beast, and may choose it
	local avatar = workspace:FindFirstChild("WinnerAvatar")
	local places = require(client.Ranking).places
	if not avatar or not places[1].sign:FindFirstChildOfClass("ProximityPrompt").Enabled then errors += 1 print("no avatar or prompt on the podium", avatar) end
	if avatar then
		local feet, top = math.huge, places[1].cf.Position.Y
		for _, p in avatar:GetChildren() do if p:IsA("BasePart") then feet = math.min(feet, p.Position.Y - p.Size.Y / 2) end end
		print("podium avatar: feet above the step", feet - top, "from the middle", (avatar.HumanoidRootPart.Position - places[1].cf.Position).Magnitude)
		if math.abs(feet - top) > 0.5 then errors += 1 end
		for name in Config.Creatures do
			if OTHERS then break end
			me:SetAttribute("Best", name) require(client.Ranking).update() frames(8)
			local inside, widest = 0, 0
			for _, m in workspace:GetChildren() do
				if m.Name == name and m:IsA("Model") and (m:GetPivot().Position - places[1].cf.Position).Magnitude < 8 then
					for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then
						local q = p.CFrame:PointToObjectSpace(avatar.HumanoidRootPart.Position)
						if math.abs(q.X) < p.Size.X / 2 and math.abs(q.Y) < p.Size.Y / 2 and math.abs(q.Z) < p.Size.Z / 2 then inside += 1 end
						widest = math.max(widest, ((p.Position - places[1].cf.Position) * Vector3.new(1, 0, 1)).Magnitude + math.max(p.Size.X, p.Size.Z) / 2)
					end end
				end
			end
			print("podium", name, "boxes over the avatar", inside, "reach", widest)
		end
		me:SetAttribute("Best", "Infernyx")
	end
end
do -- every button keeps a picture or a symbol on it, the jump button too
	local jump = Instance.new("ImageButton") jump.Parent = guiHolder Hud.dressJump(jump) Hud.dressJump(jump)
	local bare = 0
	for _, b in { Hud.power, Hud.special, Hud.dodge, jump } do
		local picture = b.Ring:FindFirstChildOfClass("ImageLabel")
		if not picture.Visible or picture.Image == "" or not (picture.IsLoaded or picture:FindFirstChild("Glyph")) then bare += 1 end
	end
	print("buttons without an icon", bare) errors += bare jump:Destroy()
end
Hud.pick("podium") frames(3) if not Hud.isOpen() then errors += 1 end Hud.pick(nil) frames(2)
if board < 2 or not workspace:FindFirstChild("Winner") then errors += 1 end
-- a fight: foes near, hits, danger circles, a kill, every panel
local foes = {}
for i, name in { "Spineback", "Shade", "Dreadlich", "Voltfang", "Wraithcoil", "Razorclaw" } do
	local f = Build.part(workspace, Vector3.one, CFrame.new(i * 9, 0, 40), Color3.new(), { solid = false, name = "Foe" })
	for k, v in { Beast = name, Scale = i == 3 and 2.7 or 1.2, Title = "Cursed " .. name, Boss = i == 3, Zone = "Meadow", Health = 1, Act = 0 } do f:SetAttribute(k, v) end
	f:AddTag("Foe") foes[i] = f
end
Build.disc(workspace, 0.4, 2.6, CFrame.new(10, 2, 50), Color3.new(), { name = "Coin" }):AddTag("Coin")
frames(30)
for i, f in foes do f:SetAttribute("Act", 1) f:SetAttribute("Health", 0.6) f.CFrame *= CFrame.new(0, 0, -4) events.Fight:Fire("hit", f, "1.2K", i == 2) end
local worstMove, mostShapes = 0, 0
local turn = 0
for name in Config.Creatures do
	turn += 1
	if PART == "a" or PART == "d" or PART == "b" and turn % 2 == 0 or PART == "c" and turn % 2 == 1 then continue end
	me:SetAttribute("Beast", name) frames(3)
	events.Fight:Fire("special", 1, name, Vector3.new(18, 0, 40), 6)
	for _ = 1, 50 do local t0 = os.clock() frame:Fire(1 / 60) worstMove = math.max(worstMove, os.clock() - t0) mostShapes = math.max(mostShapes, require(client.Moves).count()) task.wait(1 / 60) end
end
print("special moves: slowest frame ms", worstMove * 1000, "most shapes", mostShapes)
local names = { "burn", "poison", "stun", "slow", "burn", "poison" }
for i, f in foes do f:SetAttribute("Status", names[i]) events.Fight:Fire("hit", f, "99", i % 2 == 0, i % 3 == 0 and "special" or i == 5 and "tick" or "bite", i % 2 == 0 and 1.35 or 0.8, i * 4) end
foes[3]:SetAttribute("Guard", 0) foes[3]:SetAttribute("Broken", true) foes[3]:SetAttribute("Angry", true)
frames(20)
for _, e in { { "broken", foes[3] }, { "angry", foes[3] }, { "leap", foes[3], 0.1, 0.4, 9 }, { "blink", Vector3.new(0, 0, 40), Vector3.new(9, 0, 40), 2.7 }, { "cooldown", 7 }, { "perfect", 2 }, { "hurt", Vector3.zero, 4 }, { "gear", "fang", 4, true, 0 }, { "gear", "shell", 1, false, 50 } } do events.Fight:Fire(table.unpack(e)) frames(8) end
frames(90)
Hud.fighting(true, "Infernyx") frames(5)
events.Fight:Fire("danger", Vector3.new(10, 0, 40), 8, 0.5) events.Fight:Fire("loot", Vector3.new(0, 3, 50), 1234, 50)
frames(45)
events.Fight:Fire("down", Vector3.new(10, 0, 40), 2.7, true) foes[1]:SetAttribute("Health", 0)
events.Fight:Fire("level", 5) events.Fight:Fire("stage", "Frostmaw", 9) events.Fight:Fire("event", "Coin Rain", "Grab!")
rs:SetAttribute("Event", "BloodMoon") rs:SetAttribute("EventTitle", "Blood Moon") rs:SetAttribute("EventEnds", workspace:GetServerTimeNow() + 30)
data.level = 12 data.talents = { might = 2 } data.gear = { fang = { tier = 4, plus = 3 } } data.coins = 1e7 data.boosts = { xp = 500 } events.State:Fire(data, false)
me:SetAttribute("Duel", 1)
for _, e in { { "challenge", 2, "Ben", 20 }, { "duel", "Ben", 1, 60 }, { "duelhealth", 0.6, 0.4 }, { "duelhit", 1, 6, true, "bite" }, { "duelhit", 1, 20, false, "special" } } do events.Fight:Fire(table.unpack(e)) frames(8) end
if not require(client.Fights).near then errors += 1 print("no fight buttons in a duel") end
me:SetAttribute("Duel", nil)
for _, e in { "won", "lost", "draw" } do events.Fight:Fire("duelend", e, "Ben", "down", 3) frames(4) end
local rival = { UserId = 2, DisplayName = "Ben", GetAttribute = function(_, k) return ({ Beast = "Voltfang", Level = 9 })[k] end }
for _, name in { "quests", "hero", "shop", "train", "daily", "thanks", "friends" } do
	shared.Mock.rival = name == "friends" and rival or nil
	Hud.open(name) frames(4)
	shared.Mock.rival = nil
	local lines = {}
	for _, d in guiHolder:GetDescendants() do if d:IsA("ScrollingFrame") then for _, r in d:GetChildren() do if r:IsA("Frame") and r:FindFirstChildOfClass("TextLabel") then local t = {} for _, x in r:GetChildren() do if x:IsA("TextLabel") or x:IsA("TextButton") then table.insert(t, x.Text) end end table.insert(lines, table.concat(t, " | ")) end end end end
	print("PANEL", name, "\n   " .. table.concat(lines, "\n   "))
	if #lines < 2 then errors += 1 end
end
do -- every boss's every move, calm and furious, drawn and cleared; then the messages at the side
	local Strikes = require(client.Strikes)
	local source = game.ServerScriptService.Server.Bosses:Clone() source.Parent = rs
	local names, slowest, most, moves = {}, 0, 0, 0
	for zone, list in require(source) do
		for _, move in list do
			moves += 1
			assert(not names[move[1]], "two bosses share " .. move[1]) names[move[1]] = true
			for _, angry in { false, true } do
				if OTHERS and angry then continue end
				local shapes = {}
				local b b = { foe = { at = Vector3.new(0, 0, 40) }, target = { at = Vector3.new(6, 0, 55) }, angry = angry, aim = function() return 0.4 end, dash = function() end,
					later = function(_, run) run(b) end, hit = function(a) a.x, a.z = a.x or 0, a.z or 40 table.insert(shapes, a) end }
				local busy = move[2](b)
				local ends = 0
				for _, a in shapes do ends = math.max(ends, require(rs.Shared.Attacks).ends(a)) a.delay = math.min(a.delay, 0.5) if a.sweep then a.sweep = 0.5 end if a.stay then a.stay = 0.5 end end
				if busy < 1 or busy > 7 or #shapes == 0 then errors += 1 print("odd move", zone, move[1], busy, #shapes) end
				events.Fight:Fire("strike", foes[3], shapes)
				for _ = 1, 14 do local t0 = os.clock() frame:Fire(1 / 10) slowest = math.max(slowest, os.clock() - t0) most = math.max(most, #workspace:GetChildren()) end
				task.wait()
				for _ = 1, 12 do frame:Fire(1 / 10) end
				if Strikes.count() > 0 then errors += 1 print("left on the ground", zone, move[1], Strikes.count()) end
			end
		end
	end
	events.Fight:Fire("strike", foes[3], { { shape = "circle", x = 0, z = 40, radius = 5, delay = 3, look = "ice" } })
	events.Fight:Fire("broken", foes[3]) if Strikes.count() > 0 then errors += 1 print("a broken boss still strikes") end
	print("boss moves", moves, "slowest frame ms", slowest * 1000, "most in the world", most)
	task.wait(6)
	local feed = guiHolder:FindFirstChild("Feed", true)
	local function shown_() local n = 0 for _, c in feed:GetChildren() do if c:IsA("CanvasGroup") and c.Visible then n += 1 end end return n end
	local before = shown_()
	for i = 1, 6 do events.Notice:Fire("Message " .. i) end
	events.Notice:Fire("Message 6")
	task.wait(0.6)
	print("messages at once", shown_() - before) if shown_() - before ~= 3 then errors += 1 end
	Hud.zone("LEVEL 9", "Stronger") Hud.zone("LEVEL 10", "Stronger") task.wait(6)
	if shown_() ~= before then errors += 1 print("messages stay", shown_(), before) end
	if feed.Position.X.Scale ~= 0 or feed.Size.X.Offset > 230 then errors += 1 print("messages reach the middle") end
end
-- the map: new player, then one who knows every place, from home and from a camp
do
	local Chart = nil
	for round_ = 1, 2 do
		Hud.map() frames(3)
		if not Hud.isOpen() then errors += 1 print("map did not open") end
		for name, camp in Zones.Camps do
			data.found[name] = round_ == 2 or nil data.found[name .. "Sight"] = round_ == 2 or nil
			root.CFrame = CFrame.new(camp.x, 3, camp.z) frames(2)
		end
		events.State:Fire(data, false) frames(2)
		local words = {}
		for _, d in guiHolder:GetDescendants() do if d.Name == "Tap" then
			table.insert(words, d.Name)
		end end
		print("map pins", #words) if #words ~= 9 then errors += 1 end
		Hud.map(false) frames(1) if Hud.isOpen() then errors += 1 end
	end
	Hud.onGuide("Moor") root.CFrame = CFrame.new(0, 3, -60) frames(20)
	events.Fight:Fire("travel", "Hometown") frames(20)
	local stones = game:GetService("CollectionService"):GetTagged("Waystone")
	local asked = 0 for _, s in stones do if s:FindFirstChildOfClass("ProximityPrompt") then asked += 1 end end
	print("waystones", #stones, "with prompts", asked) if asked ~= 9 then errors += 1 end
	root.CFrame = CFrame.new(20, 3, 70) frames(4)
end
do -- the team: two helpers beside the leader, and its buttons
	data.creatures = { Voltfang = 2, Spineback = 1, Magmaw = 1 } data.equipped = "Voltfang"
	me:SetAttribute("Beast", "Voltfang") me:SetAttribute("Beast2", "Magmaw") me:SetAttribute("Beast3", "Spineback")
	Config.Passes.Trio = 1 events.State:Fire(data, {}) frames(40)
	local Beasts = require(client.Beasts)
	local lead, two, three = Beasts.beside(face), Beasts.helper(face, "Magmaw"), Beasts.helper(face, "Spineback")
	local gap = lead and two and three and math.min((lead.at - two.at).Magnitude, (lead.at - three.at).Magnitude, (two.at - three.at).Magnitude) or 0
	print("three beasts, closest pair", gap, lead and lead.at, two and two.at, three and three.at, root.Position, lead and lead.prey and lead.prey.at, workspace.CurrentCamera.CFrame.Position) if gap < 2.5 then errors += 1 end
	local crew = 0
	for _, d in guiHolder:GetDescendants() do if d.Name:match("^Crew%d") and d.Visible then crew += 1 end end
	print("team buttons", crew) if crew ~= 3 then errors += 1 end
	events.Fight:Fire("hit", foes[1], "12", false, "help", 1, 3, "Magmaw") frames(5)
	me:SetAttribute("Duel", 1) frames(3) if Beasts.helper(face, "Magmaw") then errors += 1 print("helper in a duel") end
	me:SetAttribute("Duel", nil) me:SetAttribute("Beast2", nil) me:SetAttribute("Beast3", nil) frames(3)
	Config.Passes.Trio = 0
	local d = Instance.new("HumanoidDescription")
	local npc = game.Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15) npc.HumanoidRootPart.Anchored = true npc.Parent = workspace npc:PivotTo(root.CFrame * CFrame.new(3, 0, -6)) npc:AddTag("Person") task.wait(1) frames(30)
	local n = 0 for _ in require(client.People) do n += 1 end print("people", n) if n ~= 1 then errors += 1 end
end
do -- weapons: the button, the card, the smith's panel
	local Combat = require(rs.Shared.Combat)
	data.step = 4 events.State:Fire(data, {}) frames(3)
	if not Hud.attack.Visible then errors += 1 print("no attack button") end
	for _, id in Combat.WeaponOrder do
		if PART ~= "all" and PART ~= "d" then break end
		me:SetAttribute("Weapon", id) data.weapon, data.weapons[id] = id, 2
		events.Fight:Fire("weapon", id, true, 1) frames(2)
		local before, sentOnce = me:GetAttribute("Weapon"), false
		task.wait(0.05) require(client.Arms).swing(function() sentOnce = true end) frames(3)
		if foes[1] then events.Fight:Fire("hit", foes[1], "12", id == "SunSword", "swing", 1, 3, "Voltfang") frames(2) end
		task.wait(Combat.Kinds[Combat.Weapons[id].kind].every)
		if not sentOnce then errors += 1 print("swing not sent", id) end
	end
	events.State:Fire(data, {}) Hud.open("smith") frames(3) Hud.open("hero") frames(3) Hud.open(nil)
	local jump = Instance.new("ImageButton") jump.Name = "JumpButton" jump.Size = UDim2.fromOffset(120, 120) jump.Parent = guiHolder frames(3) task.wait(0.1)
	print("jump button", jump.Size) if jump.Size.X.Offset > 74 then errors += 1 end
	jump.Size = UDim2.fromOffset(120, 120) task.wait(0.05) if jump.Size.X.Offset > 74 then errors += 1 end jump:Destroy()
end
-- the wardrobe: every look on every beast, owned or not
do
	local Style = require(rs.Shared.Style)
	for pack in Config.Passes do Config.Passes[pack] = 1 end
	data.house = 4
	for name in Config.Creatures do data.creatures[name] = 1 data.equipped = name
		events.State:Fire(data, {}) Hud.style.open(true, "hat") frames(3)
	end
	local shown_ = 0
	for _, kind in Style.Kinds do
		Hud.style.open(true, kind) frames(6)
		for _, d in guiHolder:GetDescendants() do if d:IsA("TextButton") and d.Visible and d:FindFirstChildOfClass("UIStroke") and d.Parent:IsA("ScrollingFrame") then shown_ += 1 end end
	end
	print("looks offered", shown_ >= 17, shown_)
	if shown_ < 17 or not Hud.isOpen() then errors += 1 end
	events.State:Fire(data, { Hats = true, Trails = true, Homes = true }) frames(3)
	Hud.style.open(false) frames(3)
	local back = root.CFrame
	root.CFrame = CFrame.new(-60, 3, 150) workspace.CurrentCamera.CFrame = CFrame.new(-60, 8, 164) frames(20) -- away from the fight
	for id, item in Style.Items do
		if item.kind == "hat" then
			for name in Config.Creatures do me:SetAttribute("Beast", name) me:SetAttribute("Hat", id) frames(1)
				if OTHERS then break end
				local hats = 0
				for _, m in workspace:GetChildren() do if m.Name == name and m:FindFirstChild("Hat") then hats += 1 end end
				if hats == 0 then errors += 1 print("no hat", id, name) end
			end
		elseif item.kind == "trail" then
			me:SetAttribute("Trail", id)
			for i = 1, 8 do root.CFrame *= CFrame.new(0, 0, -1.5) frames(1) end
			local on = 0
			for _, d in workspace:GetDescendants() do if d.Parent:IsA("BasePart") and (d:IsA("Trail") or d:IsA("ParticleEmitter") and d.Rate == item.rate) and d.Enabled then on += 1 end end
			if on == 0 then errors += 1 print("no trail", id) end
		end
	end
	root.CFrame = back workspace.CurrentCamera.CFrame = CFrame.new(20, 8, 84)
end
Hud.open(nil) Hud.onGuide() frames(30)
local drawn = 0
for _, m in workspace:GetChildren() do if m:IsA("Model") and m.PrimaryPart and m.PrimaryPart:FindFirstChildOfClass("BillboardGui") then drawn += 1 end end
print("foes drawn", drawn) if drawn < 4 then errors += 1 end
local Scene = require(client.Scene)
task.spawn(Scene.opening) frames(10)
print("zone", require(client.Sky).zone)
local t = os.clock()
for _ = 1, 200 do frame:Fire(1 / 60) end
print("client work per frame ms", (os.clock() - t) / 200 * 1000)
print("errors", errors, "gui items", #guiHolder:GetDescendants())
return errors
