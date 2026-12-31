"""python3 tools/upload_meshes.py <dir> <userId> <ids.json>: uploads every new .glb as a Roblox model and .png as an image"""
import json, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
folder, user, store = sys.argv[1:4]
ids = json.load(open(store)) if os.path.exists(store) else {}

def curl(*args):
    out = subprocess.run(["curl", "-sS", *args], capture_output=True, text=True).stdout
    try:
        return json.loads(out)
    except ValueError:
        return {"raw": out}

def send(file):
    name, kind = os.path.splitext(file)
    asset, mime = {".glb": ("Model", "model/gltf-binary"), ".png": ("Image", "image/png"), ".wav": ("Audio", "audio/wav")}[kind]
    request = json.dumps({"assetType": asset, "displayName": f"CritterClash {name}", "description": "Game asset", "creationContext": {"creator": {"userId": user}}})
    op = curl("-X", "POST", "https://apis.roblox.com/assets/v1/assets", "-F", f"request={request}", "-F", f"fileContent=@{folder}/{file};type={mime}")
    if "operationId" not in op:
        return name, op
    for _ in range(25):
        time.sleep(2)
        r = curl(f"https://apis.roblox.com/assets/v1/operations/{op['operationId']}")
        if r.get("done"):
            return name, r.get("response", {}).get("assetId") or r
    return name, "timeout"

names = [f for f in sorted(os.listdir(folder)) if f[-4:] in (".glb", ".png", ".wav") and f[:-4] not in ids]
with ThreadPoolExecutor(4) as pool:
    for name, result in pool.map(send, names):
        print(name, result, flush=True)
        if isinstance(result, str) and result.isdigit():
            ids[name] = result
json.dump(ids, open(store, "w"), indent=1, sort_keys=True)
