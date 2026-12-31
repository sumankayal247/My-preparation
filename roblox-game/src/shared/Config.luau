local rgb = Color3.fromRGB

return {
	PowerDuration = 10,
	Cooldown = 40,
	PassCooldown = 25,
	CooldownPassId = 0, -- set after creating the game pass; 0 hides the offer

	WalkSpeed = 16,
	CarrySpeed = 13,
	SpeedBonus = 12,
	ClimbSpeed = 20,

	GuardSpeed = 14,
	GuardSight = 85,
	GuardReach = 8,

	PlotCount = 12,
	EggRespawn = 20,
	StealRange = 5,
	StealImmunity = 3,
	RepeatStealDelay = 45, -- before the same thief can rob the same player again
	Starter = "Zip",

	Rarities = {
		Common = { order = 1, color = rgb(170, 190, 205) },
		Rare = { order = 2, color = rgb(70, 160, 255) },
		Legendary = { order = 3, color = rgb(255, 190, 40) },
	},
	Creatures = {
		Zip = { power = "Speed", rarity = "Common", income = 1, color = rgb(255, 196, 61) },
		Bolt = { power = "Speed", rarity = "Rare", income = 5, color = rgb(255, 120, 60) },
		Comet = { power = "Speed", rarity = "Legendary", income = 24, color = rgb(255, 70, 110) },
		Shade = { power = "Invisible", rarity = "Common", income = 2, color = rgb(150, 120, 220) },
		Wisp = { power = "Invisible", rarity = "Rare", income = 6, color = rgb(100, 210, 240) },
		Phantom = { power = "Invisible", rarity = "Legendary", income = 27, color = rgb(75, 60, 130) },
		Gecko = { power = "Climb", rarity = "Common", income = 2, color = rgb(110, 205, 95) },
		Mossy = { power = "Climb", rarity = "Rare", income = 7, color = rgb(40, 160, 130) },
		Titan = { power = "Climb", rarity = "Legendary", income = 30, color = rgb(215, 85, 60) },
	},
	Powers = {
		Speed = { icon = "⚡", text = "Run much faster" },
		Invisible = { icon = "👻", text = "The Guardian can't see you" },
		Climb = { icon = "🧗", text = "Walk into a wall to climb it" },
	},

	-- hatch odds in percent
	Eggs = {
		Meadow = { color = rgb(190, 235, 150), spots = rgb(95, 175, 80), odds = { Zip = 45, Shade = 25, Gecko = 15, Bolt = 8, Wisp = 5, Mossy = 2 } },
		Cave = { color = rgb(150, 200, 255), spots = rgb(80, 110, 220), odds = { Shade = 20, Gecko = 20, Bolt = 22, Wisp = 20, Mossy = 15, Comet = 1, Phantom = 1, Titan = 1 } },
		Tower = { color = rgb(255, 215, 110), spots = rgb(225, 100, 60), odds = { Bolt = 25, Wisp = 25, Mossy = 25, Comet = 9, Phantom = 8, Titan = 8 } },
	},

	-- cost to reach the level, and the coin multiplier it gives
	Houses = {
		{ cost = 0, multiplier = 1 },
		{ cost = 150, multiplier = 1.5 },
		{ cost = 750, multiplier = 2 },
		{ cost = 3000, multiplier = 3 },
		{ cost = 12000, multiplier = 5 },
	},

	-- uploaded audio asset ids; 0 = built-in ping as a stand-in (music stays silent)
	Sounds = { grab = 138080898948389, hatch = 88174782745797, power = 132988215752881, stolen = 96846968219656, caught = 120665236817970, swap = 86156251253575, upgrade = 98254170156785, roar = 83220938995155, music = 71623469113520 },
}
