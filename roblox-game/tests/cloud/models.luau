-- Sculpted models must sit exactly where their blueprints do.
local shared_ = game.ReplicatedStorage.Shared
local Build, Config, World = require(shared_.Build), require(shared_.Config), require(shared_.World)
local plain = shared_.Build:Clone()
plain.Source = plain.Source:gsub('script and script.Parent:FindFirstChild%("Meshes"%)', "nil")
plain.Parent = shared_
local Plain = require(plain)
local bad = 0
local function compare(name, a, b, slack)
	a.Parent, b.Parent = workspace, workspace
	local function box(m)
		local low, high = Vector3.one * 1e9, Vector3.one * -1e9
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local h, cf = p.Size / 2, p.CFrame
				for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
					local v = cf * (h * Vector3.new(x, y, z))
					low, high = low:Min(v), high:Max(v)
				end end end
			end
		end
		return low, high
	end
	local al, ah = box(a)
	local bl, bh = box(b)
	local off = math.max((al - bl).Magnitude, (ah - bh).Magnitude)
	if off > slack then bad += 1 end
	print(off <= slack and "ok  " or "BAD ", name, string.format("%.2f", off), #a:GetDescendants(), "vs", #b:GetDescendants())
	a:Destroy() b:Destroy()
end
local cf = CFrame.new(5, 10, -7) * CFrame.Angles(0, math.pi / 2, 0)
for name in Config.Creatures do compare(name, Build.critter(name, cf, 1), Plain.critter(name, cf, 1), 1.2) end
for kind in Config.Eggs do compare(kind, Build.egg(kind, cf, 0.8), Plain.egg(kind, cf, 0.8), 0.8) end
for level = 1, 5 do compare("House" .. level, Build.house(level, cf, Color3.new(1, 0, 0)), Plain.house(level, cf, Color3.new(1, 0, 0)), 3) end
compare("Guardian", Build.guardian(cf), Plain.guardian(cf), 3)
local critter = Build.critter("Zip", cf, 1)
critter:PivotTo(CFrame.new(0, 50, 0))
print("pivot ok", (critter:GetPivot().Position - Vector3.new(0, 50, 0)).Magnitude < 0.01)
local t = os.clock()
World.build(workspace)
print("map seconds", os.clock() - t, "objects", #workspace.Island:GetDescendants())
-- walk rays: open paths must be clear, caves enterable, towers climbable
local function clear(from, to) local hit = workspace:Raycast(from, to - from) return not hit, hit and hit.Instance:GetFullName() end
print("cave entrance clear", clear(Vector3.new(95, 3, -165), Vector3.new(95, 3, -193)))
print("main road clear", clear(Vector3.new(0, 3, -20), Vector3.new(0, 3, -130)))
print("plot exit clear", clear(Vector3.new(-150, 3, 80), Vector3.new(-150, 3, 52)))
print("tower solid", workspace:Raycast(Vector3.new(-70, 20, -280), Vector3.new(0, 0, -30)) ~= nil)
print(bad == 0 and "ALL PLACED" or bad .. " BAD")
return bad
