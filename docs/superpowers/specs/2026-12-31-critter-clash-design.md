# Critter Clash: design (approved)

**Why:** a competitive Roblox game people return to and spend in.

**Loop:** spawn on your own plot → raid wild nests → grab an egg → carry it home (slower, others can steal it) → hatch a creature → it earns coins and grants a power.

**Powers:** 10s duration, 40s cooldown after it ends. Paid pass shortens cooldown to 25s.

**Approaches**
1. Build the map and logic from code with Rojo (picked: publishable from the cloud, versioned).
2. Build in Studio by hand (slow on Linux, not versioned).

**Version 1:** 12 plots, one wild zone, one guard, three creatures (Zip: speed, Shade: invisibility, Gecko: wall climb), stealing, saving, HUD, first-time tutorial (saved, shown once).

**Later:** timed mini-game events (extra coins only), shop, avatar items, more zones, coin upgrades.

**Non-goals:** copying another game; stealing creatures already at home; paid random items without shown odds.
