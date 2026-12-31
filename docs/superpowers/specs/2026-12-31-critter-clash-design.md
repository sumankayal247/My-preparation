# Critter Clash: design (approved in chat)

**Why:** a competitive Roblox game people return to and spend in. It must look finished, run smoothly on phones and PCs, and keep the screen uncluttered.

**Loop:** spawn on your own plot → raid wild nests past the Guardian → carry an egg home (slower, others can steal it in the wild) → hatch a beast → it earns coins and grants a power → coins upgrade the house, which multiplies earnings.

**Powers:** speed, invisibility, wall climb. 10s duration, then 40s cooldown. A paid pass shortens the cooldown to 25s.

**Approach:** map and logic from code with Rojo, versioned and publishable from the cloud. Rejected: building by hand in Studio (slow on Linux, not versioned).

**Version 1:** 12 plots, 9 beasts, each its own species, in 8 tiers (Common, Uncommon, Rare, Epic, Legendary, Mythical, Demigod, God), 9 nests in 3 zones, 5 house levels, first-time guide, saving, loading screen, sounds.

**Look:** beasts are intimidating and overpowered-looking, never cute. Tiers live in `Config.Tiers` and apply to every collectible, including weapons once they exist.

**Next:** weapons (not designed yet), timed mini-game events (extra coins only), shop, avatar items.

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

## Endless journey (added later; replaces anything above that disagrees)

- Eight areas, each with wild cursed beasts and one boss. Hunt, beat the boss, open the next stage. After eight, a new realm: same island, new light, stronger foes, triple income, better luck. No last stage.
- Foes keep health as a share, so each player fights at their own stage and mixed groups can hunt together. A share of the fight is needed for rewards; a boss only opens a stage for someone who did the hunts and at least a fifth of the damage.
- One number, power: beast × form × level × training × boost. Coins feed training, whose price outgrows income slowly.
- Boost time runs only while playing. The daily gift never resets. Prices follow the buyer's stage.
- Commons are small and cute on purpose; each tier up is larger and fiercer.
- Guards: shop needs to be near the trader, chests need to be near, one gift a day by server clock, all saved numbers are clamped, gifts are only given when the save loaded.
