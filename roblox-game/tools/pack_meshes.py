"""python3 tools/pack_meshes.py: turns the uploaded models into src/shared/Meshes.rbxm, on Roblox's servers"""
import base64, concurrent.futures, json, os, re, subprocess, sys
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ids = json.load(open(f"{root}/tools/mesh_ids.json"))

def pack(part, names):
    script = TEMPLATE % json.dumps({n: ids[n] for n in names})
    open(f"/tmp/pack{part}.luau", "w").write(script)
    out = subprocess.run([sys.executable, f"{root}/tests/cloud/run.py", f"/tmp/pack{part}.luau"], capture_output=True, text=True).stdout
    found = re.match(r'COMPLETE \{"results": \["([^"]+)"\]\}', out)
    if not found:
        sys.exit(out[:1500])
    open(f"/tmp/pack{part}.rbxm", "wb").write(base64.b64decode(found[1]))

TEMPLATE = """
local ids = game:GetService("HttpService"):JSONDecode([==[%s]==])
local folder = Instance.new("Folder")
folder.Name = "Meshes"
local left = 0
for name, id in ids do
	left += 1
	task.spawn(function()
		local model = game:GetService("InsertService"):LoadAsset(tonumber(id))
		local group = Instance.new("Folder")
		group.Name = name
		for _, d in model:GetDescendants() do
			if d:IsA("MeshPart") then
				local p = d:Clone()
				p:ClearAllChildren()
				p.CFrame = CFrame.Angles(0, math.pi, 0) * d.CFrame -- undo the importer's half turn
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				p.Color = Color3.new(1, 1, 1)
				p.Material = Enum.Material.SmoothPlastic
				p.CollisionFidelity = Enum.CollisionFidelity.Box
				if p.Name == "Roof" or p.Name == "Trim" or p.Name == "Glow" then
					p.TextureID = "" -- coloured by the game
				end
				p.Parent = group
			end
		end
		group.Parent = folder
		left -= 1
	end)
end
local t = os.clock()
while left > 0 and os.clock() - t < 60 do task.wait() end
assert(left == 0, "some models did not load")
local data = game:GetService("SerializationService"):SerializeInstancesAsync({ folder })
return buffer.tostring(game:GetService("EncodingService"):Base64Encode(data))
"""
names, parts = sorted(ids), 3  # a reply may hold 4 MB, so the models come in parts and Lune joins them
with concurrent.futures.ThreadPoolExecutor(parts) as pool:
    list(pool.map(lambda k: pack(k, names[k::parts]), range(parts)))
subprocess.run(["lune", "run", "tools/join_meshes", *(f"/tmp/pack{k}.rbxm" for k in range(parts))], cwd=root, check=True)
print("packed", len(ids), "models,", os.path.getsize(f"{root}/src/shared/Meshes.rbxm"), "bytes")
