"""python3 tools/pack_icons.py: writes src/shared/Icons.luau from the uploaded pictures' numbers"""
import json, os, re
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ids = json.load(open(f"{root}/tools/icon_ids.json"))
names = re.search(r"const NAMES = '([^']+)'", open(f"{root}/tools/make_icons.mjs").read())[1].split()
symbols = "💰 🐾 👑 ⚔ 👥 ⭐ ❤ 💨 💥 ⚡ 🔥 🌿 🌀 🌑 🍀 🗡 🛡 🔮 👻 🧗 🔒 🎁 👍 🥚 🌙 ☀ 🏆 🎯 💪 📜 💀 🏠 ✨ 💎 ✅ ⚠ 🏃 👟 ⬆ 🗺 ⛺".split()
assert len(names) == len(symbols)
lines = [f'\t["{s}"] = "rbxassetid://{ids["Icon_" + n.lower().replace("-", "_")]}",' for s, n in zip(symbols, names)]
open(f"{root}/src/shared/Icons.luau", "w").write("-- Made by tools/pack_icons.py: the picture for each symbol.\nreturn {\n" + "\n".join(lines) + "\n}\n")
