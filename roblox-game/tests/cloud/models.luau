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
for name, info in Config.Creatures do
	local m = Build.critter(name, CFrame.new(0, 1.6, 0), 1, workspace)
	local box, size = m:GetBoundingBox()
	local feet = box.Position.Y - size.Y / 2
	local ok = m.PrimaryPart and m:FindFirstChild("Glow") and m.Glow.Material == Enum.Material.Neon and math.abs(feet) < 0.6
	if not ok then bad += 1 end
	print(ok and "ok  " or "BAD ", name, "size", size, "feet", feet)
	Build.aura(m, name)
	m:Destroy()
end
for kind in Config.Eggs do assert(Build.egg(kind, cf, 0.8).PrimaryPart) end
for level = 1, 5 do compare("House" .. level, Build.house(level, cf, Color3.new(1, 0, 0)), Plain.house(level, cf, Color3.new(1, 0, 0)), 3) end
local g = Build.guardian(cf) for _, n in { "Body", "Glow", "ArmL", "ArmR", "LegL", "LegR" } do assert(g:FindFirstChild(n), n) end
local critter = Build.critter("Voltfang", cf, 1)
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
