-- with bots
-- Real R15 bodies with every real weapon: joints move, the blade travels, stays out of the ground and comes to rest.
local Combat, Swings = require(game.ReplicatedStorage.Shared.Combat), require(game.ReplicatedStorage.Shared.Swings)
local failed = 0
local function check(name, ok, more) if ok then print("PASS  " .. name) else failed += 1 print("FAIL  " .. name, more) end end
local a, b = bot(1, "Ann"), bot(2, "Ben")
join(a) join(b)
local frame = Instance.new("BindableEvent")
shared.Mock.Run = setmetatable({ PreSimulation = frame.Event, Heartbeat = frame.Event, RenderStepped = frame.Event, BindToRenderStep = function() end }, { __index = function() end })
fakePlayers.LocalPlayer = a
fakePlayers.GetPlayers = function() return { a, b } end
local client = game.StarterPlayer.StarterPlayerScripts.Client
for _, item in client:GetDescendants() do
	if item:IsA("ModuleScript") then item.Source = item.Source:gsub('game:GetService%("Players"%)', "shared.Mock.Players"):gsub('game:GetService%("RunService"%)', "shared.Mock.Run"):gsub("%.Parent = SoundService", ".Parent = nil") end
end
local Arms = require(client.Arms)
warp(a, Vector3.new(0, 6, 60)) warp(b, Vector3.new(8, 6, 60))
b.Character:PivotTo(CFrame.new(8, 6, 60))
a.Character:PivotTo(CFrame.new(0, 6, 60))
local clock = os.clock()
local function step() local now = os.clock() frame:Fire(now - clock) clock = now task.wait() end
local function tipOf(p) return p.Character.Weapon:FindFirstChild("Tip", true) end
-- no physics here, so the body is put together from its joints
local function place(p)
	local c = p.Character
	local cf = c.HumanoidRootPart.CFrame
	for _, j in { { "LowerTorso", "Root" }, { "UpperTorso", "Waist" }, { "RightUpperArm", "RightShoulder" }, { "RightLowerArm", "RightElbow" }, { "RightHand", "RightWrist" } } do
		local joint = c[j[1]][j[2]]
		cf = cf * joint.Attachment0.CFrame * joint.Transform * joint.Attachment1.CFrame:Inverse()
	end
	local tip = tipOf(p)
	return (cf * tip.Parent:FindFirstChildOfClass("Weld").C0 * tip.CFrame).Position
end
for _ = 1, 30 do step() end
check("joints are found", a.Character.RightHand:FindFirstChild("RightWrist") ~= nil, "no wrist")
print("joint type", a.Character.RightHand.RightWrist.ClassName)
local sa, lengths = game_.sessions[a], {}
local worst, slow = 0, 0
for _, id in Combat.WeaponOrder do
	sa.data.weapons[id] = 1
	task.wait(0.11) remotes.Skill.OnServerEvent:Fire(a, "hold", id)
	local t = os.clock() while sa.armed ~= id and os.clock() - t < 1 do task.wait() end
	if sa.armed ~= id then check("holds " .. id, false, sa.armed) continue end
	for _ = 1, 3 do step() end
	local tip = tipOf(a)
	if not tip then check("blade of " .. id, false) continue end
	local long = (a.Character.RightHand.CFrame:PointToObjectSpace(tip.WorldPosition)).Magnitude
	local root = a.Character.HumanoidRootPart
	local every = Combat.Kinds[Combat.Weapons[id].kind].every
	local ground = root.Position.Y - 3.2
	local way, low, last, trail = 0, 99, place(a), false
	Arms.swing(function() end)
	local began = os.clock()
	while os.clock() - began < every + 0.02 do
		local t0 = os.clock() frame:Fire(t0 - clock) slow = math.max(slow, os.clock() - t0) clock = t0
		task.wait()
		local now = place(a) way += (now - last).Magnitude last = now
		low = math.min(low, last.Y - ground)
		for _, item in a.Character.Weapon:GetChildren() do if item:IsA("Trail") and item.Enabled then trail = true end end
	end
	worst = math.min(worst, low)
	print(string.format("%-14s long %.1f  travels %.1f  lowest %.1f  trail %s", id, long, way, low, tostring(trail)))
	if long < 1.5 or long > 8 or way < 6 or not trail or low < -0.8 then check("swing of " .. id, false) end
end
check("every weapon swings", failed == 0)
-- someone else's swing
b:SetAttribute("Swing", 1) step() b:SetAttribute("Swing", 2)
local way, last = 0, place(b)
for _ = 1, 25 do step() local now = place(b) way += (now - last).Magnitude last = now end
check("others are seen swinging", way > 5, way)
-- at rest
local t = os.clock() while os.clock() - t < 1.2 do step() end
local spot = place(a) step()
check("comes to rest", (place(a) - spot).Magnitude < 0.3)
check("legs stand again", a.Character.LeftUpperLeg.LeftHip.Transform.Rotation:Orthonormalize().LookVector.Z < -0.97)
-- with an egg the arm is free
local egg = Instance.new("Model") egg.Name = "CarriedEgg" egg.Parent = a.Character
check("no swing with an egg", not Arms.swing(function() end))
egg:Destroy()
print("slowest frame ms", slow * 1000)
print(failed == 0 and "ALL PASSED" or failed .. " FAILED")
