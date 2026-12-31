# Critter Clash: design (approved in chat)

**Why:** a competitive Roblox game people return to and spend in. It must look finished, run smoothly on phones and PCs, and keep the screen uncluttered.

**Loop:** spawn on your own plot → raid wild nests past the Guardian → carry an egg home (slower, others can steal it in the wild) → hatch a critter → it earns coins and grants a power → coins upgrade the house, which multiplies earnings.

**Powers:** speed, invisibility, wall climb. 10s duration, then 40s cooldown. A paid pass shortens the cooldown to 25s.

**Approach:** map and logic from code with Rojo, versioned and publishable from the cloud. Rejected: building by hand in Studio (slow on Linux, not versioned).

**Version 1:** 12 plots, 9 critters in 3 rarities, 9 nests in 3 zones, 5 house levels, first-time guide, saving, loading screen, sounds.

**Next:** custom Blender meshes, uploaded sounds and music, timed mini-game events (extra coins only), shop, avatar items.

**Abuse and what stops it**

| Abuse | Protection |
|---|---|
| Camping homes or spawns | Eggs can only be stolen in the wild; town is safe |
| Picking on new players | No theft or Guardian until the guide is finished |
| Robbing the same person repeatedly | 3s immunity, 45s wait for the same thief |
| Unseen thieves | Stealing ends invisibility; carried eggs always show |
| Blocking gates, player ladders | Players pass through each other |
| Teleport or speed cheats | Carriers moving too fast lose the egg |
| Reaching tower eggs without climbing | Server requires a climb since last on the ground |
| Rejoining to reset cooldown | Cooldown is saved |
| Swapping critters to chain powers | One shared cooldown |
| Fake coin, critter or power requests | Server decides everything; requests are rate limited |
| Losing or duplicating saves | Save lock per server, retries, no overwrite after a failed load |

**Non-goals:** copying another game; stealing critters already at home; paid random items without shown odds.
