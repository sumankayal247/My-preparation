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
	local size = m:GetExtentsSize()
	local feet = math.huge
	for _, p in m:GetChildren() do feet = math.min(feet, p.Position.Y - p.Size.Y / 2) end
	local lit = false
	for _, p in m:GetChildren() do lit = lit or p.Name:match("_Glow$") ~= nil end
	local ok = m.PrimaryPart and lit and math.abs(feet) < (name == "Leviathorn" and 1.3 or 0.6)
	for _, b in require(shared_.Rigs)[name].bones do if not m:FindFirstChild(b[1]) and not m:FindFirstChild(b[1] .. "_Glow") then ok = false print("missing bone", b[1]) end end
	-- the owner's rule: below Epic always smaller than a player (about 5 studs tall), above it never huge
	local tier = Config.Tiers[info.tier].order
	local most = tier < Config.Tiers.Epic.order and 4.9 or 9
	local tall = size.Y * info.scale -- built here at full size
	if tall > most then ok = false print("too tall", name, info.tier, tall) end
	if not ok then bad += 1 end
	print(ok and "ok  " or "BAD ", name, "tall in game", tall, "size", size, "feet", feet)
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
print("built by the server", #workspace.Island:GetDescendants(), os.clock() - t)
local Nature = require(shared_.Nature)
local grown, grow = 0, os.clock()
for cx = -11, 10 do for cz = -21, 0 do for _, item in Nature.tall(cx, cz) do grown += 1 end end end
print("trees", grown, "worked out in", os.clock() - grow)
local Zones = require(shared_.Zones)
local t2 = os.clock()
Zones.sculpt(workspace.Terrain)
print("terrain seconds", os.clock() - t2)
print("map seconds", os.clock() - t, "objects", #workspace.Island:GetDescendants())
task.wait(1)
-- no grass may grow through the paths
local grassy, seen = 0, 0
for _, p in workspace.Island:GetDescendants() do
	if p:IsA("BasePart") and (p.Material == Enum.Material.Sand or p.Material == Enum.Material.Cobblestone) and p.Size.Y < 0.7 and p.Position.Y < 1 then
		for u = -0.5, 0.5, 0.1 do for w = -0.5, 0.5, 0.02 do
			local at_ = p.CFrame * Vector3.new(u * p.Size.X, 0, w * p.Size.Z)
			local cell = workspace.Terrain:ReadVoxels(Region3.new(Vector3.new(at_.X // 4 * 4, -4, at_.Z // 4 * 4), Vector3.new(at_.X // 4 * 4 + 4, 4, at_.Z // 4 * 4 + 4)), 4)
			seen += 1
			if cell[1][1][1] == Enum.Material.Grass or cell[1][2][1] == Enum.Material.Grass then grassy += 1 end
		end end
	end
end
print("path spots", seen, "with grass", grassy)
if grassy > 0 or seen < 500 then bad += 1 end
-- the ground must be where the numbers say, so props and beasts neither float nor sink
local worst, where = 0, nil
local only = RaycastParams.new() only.FilterType = Enum.RaycastFilterType.Include only.FilterDescendantsInstances = { workspace.Terrain } only.IgnoreWater = true
local count, off1 = 0, 0
for x = -600, 600, 19 do for z = -1290, 170, 17 do
	if z > -50 and math.abs(x) > 180 or Zones.shore(x, z) > -14 then continue end
	local hit = workspace:Raycast(Vector3.new(x, 120, z), Vector3.new(0, -160, 0), only)
	local off = hit and math.abs(hit.Position.Y - Zones.height(x, z)) or 99
	count += 1 if off > 1.2 then off1 += 1 end
	if off > worst then worst, where = off, Vector3.new(x, hit and hit.Position.Y or -99, z) end
end end
print("ground error at most", worst, where, where and Zones.height(where.X, where.Z))
print("over 1.2 off", off1, "of", count)
if off1 > count * 0.01 or worst > 5 then bad += 1 end
for _, spot in { Vector3.new(0, 0, 60), Vector3.new(30, 0, -240), Vector3.new(150, 0, -620), Vector3.new(-320, 0, -1010), Vector3.new(-150, 0, 50) } do
	local hit = workspace:Raycast(spot + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), only)
	if not hit or math.abs(hit.Position.Y) > 0.12 then bad += 1 print("BAD level ground", spot, hit and hit.Position.Y) end
end
only.IgnoreWater = false
for _, p in Zones.Ponds do local hit = workspace:Raycast(Vector3.new(p.x, 30, p.z), Vector3.new(0, -60, 0), only) print("pond", p.frozen, hit and hit.Material, hit and hit.Position.Y) end
local sea = workspace:Raycast(Vector3.new(900, 30, 0), Vector3.new(0, -60, 0), only) print("sea", sea and sea.Material, sea and sea.Position.Y)
sea = workspace:Raycast(Vector3.new(245, 30, 0), Vector3.new(0, -60, 0), only) print("near sea", sea and sea.Material, sea and sea.Position.Y)
-- walk rays: open paths must be clear, caves enterable, towers climbable
local function clear(from, to) local hit = workspace:Raycast(from, to - from) return not hit, hit and `{hit.Instance:GetFullName()} at {hit.Position}, size {hit.Instance.Size}` end
print("cave entrance clear", clear(Vector3.new(150, 3, -605), Vector3.new(150, 3, -630)))
print("main road clear", clear(Vector3.new(0, 3, -20), Vector3.new(0, 3, -75)))
for name, camp in Zones.Camps do -- every road, all the way, at head height
	local spot, steps, block = Vector3.new(0, 3, -60), 0, nil
	local goal = Vector3.new(camp.x, 3, camp.z)
	while (spot - goal).Magnitude > 16 and steps < 90 do
		local nextSpot = Zones.way(spot, goal) * Vector3.new(1, 0, 1) + Vector3.new(0, 3, 0)
		if (nextSpot - goal).Magnitude > 8 and not (Zones.campAt(nextSpot.X, nextSpot.Z, 8)) and not Zones.campAt(spot.X, spot.Z, 8) then
			local free, what = clear(spot, nextSpot) if not free then block = what end
		end
		spot = nextSpot steps += 1
	end
	if block then bad += 1 end
	print("road to", name, steps, block or "clear")
end
print("plot exit clear", clear(Vector3.new(-150, 3, 80), Vector3.new(-150, 3, 52)))
print("tower solid", workspace:Raycast(Vector3.new(-120, 20, -1080), Vector3.new(0, 0, -30)) ~= nil)
print(bad == 0 and "ALL PLACED" or bad .. " BAD")
return bad
