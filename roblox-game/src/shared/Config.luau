return {
	PowerDuration = 10,
	Cooldown = 40,
	PassCooldown = 25,
	CooldownPassId = 0, -- set after creating the game pass; 0 = not on sale
	WalkSpeed = 16,
	CarrySpeed = 13,
	BoostSpeed = 28,
	ClimbSpeed = 18,
	PlotCount = 12,
	EggRespawn = 30,
	StealRange = 5,
	StealImmunity = 3,
	Starter = "Zip",
	-- uploaded audio asset ids; 0 = use the built-in Roblox ping as a stand-in
	Sounds = { grab = 0, hatch = 0, power = 0, stolen = 0, caught = 0, swap = 0 },
	Creatures = {
		Zip = { power = "Speed", income = 1, color = Color3 and Color3.fromRGB(255, 200, 40) },
		Shade = { power = "Invisible", income = 2, color = Color3 and Color3.fromRGB(120, 80, 200) },
		Gecko = { power = "Climb", income = 3, color = Color3 and Color3.fromRGB(60, 200, 90) },
	},
	-- hatch odds in percent, per nest
	Nests = {
		Meadow = { Zip = 60, Shade = 35, Gecko = 5 },
		Cave = { Zip = 25, Shade = 45, Gecko = 30 },
		Tower = { Zip = 0, Shade = 30, Gecko = 70 },
	},
}
