# Critter Clash

- `src/`: the game. `src/shared/Build.luau` holds the model blueprints, `World.luau` the map, `Rules.luau` and `Journey.luau` (stages, levels, quests, boosts, shop) the tested rules, `Zones.luau` the areas, `Motion.luau` how beasts move. `src/server/Wild.luau` runs foes, bosses, chests and events.
- `tools/upload.sh [Saved|Published]`: check, build and send to Roblox.
- `tests/rules.luau`: rule tests (`lune run tests/rules`). `tests/cloud/`: tests that run on Roblox, all at once with `tests/cloud/all.sh VERSION`.
- Changing a sculpted model: `lune run tools/blueprints out.json`, `tools/make_meshes.py`, remove its id from `tools/mesh_ids.json`, `tools/upload_meshes.py`, `tools/pack_meshes.py`.
- `tools/dump.luau` + `tools/preview.mjs`: render the map without Roblox.

Needs `rojo`, `lune`, and Python with `bpy`, `numpy`, `scikit-image`. The Roblox key is never stored here.
