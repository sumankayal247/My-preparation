local rgb = Color3.fromRGB

local config = {
	PowerDuration = 10,
	Cooldown = 40,
	PassCooldown = 25,
	-- game pass numbers from the Creator Dashboard; 0 keeps that offer hidden
	Passes = { Trio = 0, Hats = 2136174334, Trails = 2135785136, Homes = 2136004458, Quick = 2135504025 },

	WalkSpeed = 16,
	CarrySpeed = 13,
	SpeedBonus = 12,
	ClimbSpeed = 20,

	GuardSpeed = 14,
	GuardSight = 85,
	GuardRange = 330, -- it never goes farther from its lair
	GuardReach = 8,
	GuardNear = 34, -- it notices people without an egg only this close

	BiteEvery = 0.8, -- seconds between a beast's attacks
	BiteRange = 17,
	Helpers = { 0.25, 0.15 }, -- how hard the second and third beast bite, as a share of their own strength
	Packs = 11, -- groups of wild beasts in every area
	PackSize = 4,
	Chests = 3, -- hidden in every area
	WildRespawn = 18,
	BossRespawn = 60,
	EventGap = 150,
	EventLength = 75,

	PlotCount = 12,
	EggRespawn = 20,
	StealRange = 5,
	StealImmunity = 3,
	RepeatStealDelay = 45, -- before the same thief can rob the same player again
	Starter = "Sparkit",

	-- shared by everything collectible: beasts and eggs now, weapons later.
	-- a tier with `from` sleeps, and can't hatch, until its player reaches that stage
	Tiers = {
		Common = { attack = 10, order = 1, color = rgb(185, 195, 205) },
		Uncommon = { attack = 13, order = 2, color = rgb(95, 215, 95) },
		Rare = { attack = 18, order = 3, color = rgb(70, 155, 255) },
		Epic = { attack = 27, order = 4, from = 5, color = rgb(180, 90, 255) },
		Legendary = { attack = 42, order = 5, from = 9, color = rgb(255, 185, 35) },
		Mythical = { attack = 70, order = 6, from = 17, color = rgb(255, 65, 90) },
		Demigod = { attack = 120, order = 7, from = 25, color = rgb(60, 245, 225) },
		God = { attack = 220, order = 8, from = 33, color = rgb(255, 245, 170) },
	},
	AnnounceTier = 5, -- hatching this tier or better is told to the whole server
	-- below Epic a pet is always smaller than its player; a wild one is never tiny
	WildSize = 0.85,
	-- small and friendly at the bottom, bigger and more frightening every tier up
	Creatures = {
		Sparkit = { power = "Speed", tier = "Common", income = 1, color = rgb(255, 205, 80), glow = rgb(255, 235, 90), scale = 0.62 },
		Mothkin = { power = "Invisible", tier = "Common", income = 1, color = rgb(200, 175, 240), glow = rgb(150, 235, 255), scale = 0.62 },
		Nibbin = { power = "Climb", tier = "Common", income = 1, color = rgb(225, 125, 70), glow = rgb(160, 255, 80), scale = 0.62 },
		Spineback = { power = "Climb", tier = "Uncommon", income = 3, color = rgb(110, 180, 70), glow = rgb(200, 255, 60), scale = 0.72 },
		Voltfang = { power = "Speed", tier = "Rare", income = 7, color = rgb(95, 110, 190), glow = rgb(255, 225, 60), scale = 0.78 },
		Shade = { power = "Invisible", tier = "Rare", income = 7, color = rgb(130, 90, 210), glow = rgb(190, 90, 255), scale = 0.78 },
		Razorclaw = { power = "Speed", tier = "Epic", income = 16, color = rgb(240, 120, 50), glow = rgb(255, 150, 40), scale = 1 },
		Venomire = { power = "Climb", tier = "Epic", income = 18, color = rgb(40, 135, 120), glow = rgb(60, 255, 150), scale = 1 },
		Wraithcoil = { power = "Invisible", tier = "Legendary", income = 45, color = rgb(60, 170, 210), glow = rgb(60, 255, 240), scale = 1.05 },
		Magmaw = { power = "Climb", tier = "Mythical", income = 120, color = rgb(190, 85, 60), glow = rgb(255, 85, 20), scale = 1.08 },
		Infernyx = { power = "Speed", tier = "Demigod", income = 320, color = rgb(215, 45, 45), glow = rgb(255, 120, 20), scale = 1.1 },
		Dreadlich = { power = "Invisible", tier = "God", income = 900, color = rgb(90, 70, 150), glow = rgb(140, 255, 90), scale = 1.1 },
		-- three more for every tier, sculpted by tools/herd.py and moved by Herd.luau
		Pebblit = { power = "Climb", tier = "Common", income = 1, color = rgb(130, 200, 140), glow = rgb(120, 255, 190), scale = 0.62 },
		Hootlet = { power = "Speed", tier = "Common", income = 1, color = rgb(140, 165, 230), glow = rgb(255, 240, 140), scale = 0.62 },
		Bubblup = { power = "Invisible", tier = "Common", income = 1, color = rgb(90, 210, 190), glow = rgb(150, 240, 255), scale = 0.62 },
		Tuskit = { power = "Speed", tier = "Uncommon", income = 3, color = rgb(175, 105, 70), glow = rgb(255, 130, 40), scale = 0.72 },
		Clawdle = { power = "Climb", tier = "Uncommon", income = 3, color = rgb(245, 115, 85), glow = rgb(110, 255, 235), scale = 0.72 },
		Gloombat = { power = "Invisible", tier = "Uncommon", income = 3, color = rgb(115, 80, 155), glow = rgb(230, 90, 255), scale = 0.72 },
		Frosthorn = { power = "Invisible", tier = "Rare", income = 7, color = rgb(190, 215, 245), glow = rgb(130, 225, 255), scale = 0.78 },
		Emberwing = { power = "Speed", tier = "Rare", income = 7, color = rgb(240, 95, 35), glow = rgb(255, 190, 50), scale = 0.78 },
		Stingrax = { power = "Climb", tier = "Rare", income = 7, color = rgb(190, 140, 55), glow = rgb(140, 255, 70), scale = 0.78 },
		Grimhorn = { power = "Speed", tier = "Epic", income = 16, color = rgb(150, 70, 50), glow = rgb(255, 90, 40), scale = 1 },
		Thornmaw = { power = "Invisible", tier = "Epic", income = 16, color = rgb(185, 35, 95), glow = rgb(190, 255, 70), scale = 1 },
		Ironhide = { power = "Climb", tier = "Epic", income = 17, color = rgb(135, 140, 170), glow = rgb(90, 200, 255), scale = 1 },
		Cerbervex = { power = "Speed", tier = "Legendary", income = 45, color = rgb(95, 58, 68), glow = rgb(255, 70, 30), scale = 1.05 },
		Tempestrix = { power = "Climb", tier = "Legendary", income = 45, color = rgb(195, 155, 105), glow = rgb(110, 190, 255), scale = 1.05 },
		Krakenox = { power = "Invisible", tier = "Legendary", income = 45, color = rgb(135, 70, 170), glow = rgb(255, 110, 220), scale = 1.05 },
		Hydravorn = { power = "Invisible", tier = "Mythical", income = 120, color = rgb(65, 145, 90), glow = rgb(190, 255, 50), scale = 1.08 },
		Obsidior = { power = "Climb", tier = "Mythical", income = 120, color = rgb(70, 120, 130), glow = rgb(70, 235, 255), scale = 1.08 },
		Nightmane = { power = "Speed", tier = "Mythical", income = 120, color = rgb(68, 58, 92), glow = rgb(175, 80, 255), scale = 1.08 },
		Leviathorn = { power = "Climb", tier = "Demigod", income = 320, color = rgb(40, 150, 180), glow = rgb(120, 255, 245), scale = 1.1 },
		Seraphex = { power = "Invisible", tier = "Demigod", income = 320, color = rgb(240, 240, 255), glow = rgb(255, 225, 130), scale = 1.1 },
		Anubrax = { power = "Speed", tier = "Demigod", income = 320, color = rgb(50, 75, 120), glow = rgb(70, 220, 255), scale = 1.1 },
		Voidmaw = { power = "Invisible", tier = "God", income = 900, color = rgb(78, 38, 120), glow = rgb(255, 70, 200), scale = 1.1 },
		Solarion = { power = "Speed", tier = "God", income = 900, color = rgb(255, 205, 110), glow = rgb(255, 225, 110), scale = 1.1 },
		Ragnaroth = { power = "Climb", tier = "God", income = 900, color = rgb(165, 50, 45), glow = rgb(110, 170, 255), scale = 1.1 },
	},
	-- any beast can hatch in a special form, worth more and stronger; bodies are recoloured
	Forms = {
		{ name = "", multiplier = 1 },
		{ name = "Golden", chance = 0.01, multiplier = 2, color = rgb(255, 196, 60), glow = rgb(255, 245, 190), material = "Metal" },
		{ name = "Void", chance = 0.001, multiplier = 4, color = rgb(30, 18, 48), glow = rgb(235, 60, 255), material = "SmoothPlastic" },
		{ name = "Prismatic", chance = 0.0001, multiplier = 10, color = rgb(235, 245, 255), glow = rgb(110, 255, 245), material = "Glass" },
	},
	Powers = {
		Speed = { icon = "👟", text = "Run much faster" },
		Invisible = { icon = "👻", text = "The Guardian can't see you" },
		Climb = { icon = "🧗", text = "Walk into a wall to climb it" },
	},

	-- hatch odds in percent. Beasts of a tier that is still asleep for a player are left out and the rest
	-- share their part, so what a player sees is Journey.chances. A nest opens at stage `from`
	Eggs = {
		Meadow = { name = "Meadow egg", from = 1, tier = "Common", glow = rgb(150, 255, 90), share = { Common = 69, Uncommon = 26.8, Rare = 4, Epic = 0.2 } },
		Cave = { name = "Cave egg", from = 4, tier = "Epic", glow = rgb(90, 170, 255), share = { Common = 24, Uncommon = 53.4, Rare = 21, Epic = 1.49, Legendary = 0.1, Mythical = 0.009, Demigod = 0.001 } },
		Tower = { name = "Tower egg", from = 7, tier = "Mythical", glow = rgb(255, 140, 40), share = { Uncommon = 58, Rare = 38.71, Epic = 3, Legendary = 0.26, Mythical = 0.025, Demigod = 0.004, God = 0.001 } },
		-- the very first boss leaves a sure Rare, so nobody's first visit ends without one
		First = { name = "First win egg", from = 1, tier = "Rare", model = "Cave", glow = rgb(90, 170, 255), share = { Rare = 100 } },
		-- won from bosses; hatches on the spot
		Boss = { name = "Boss egg", from = 1, tier = "Legendary", model = "Tower", glow = rgb(255, 60, 90), share = { Rare = 71.9, Epic = 25.5, Legendary = 2.35, Mythical = 0.21, Demigod = 0.032, God = 0.008 } },
	},

	-- cost to reach the level, and the coin multiplier it gives
	Houses = {
		{ cost = 0, multiplier = 1 },
		{ cost = 600, multiplier = 1.5 },
		{ cost = 8000, multiplier = 2 },
		{ cost = 80000, multiplier = 3 },
		{ cost = 900000, multiplier = 5 },
	},

	-- uploaded audio; battle holds every fighting sound, see SoundMap
	Sounds = { grab = 138080898948389, hatch = 88174782745797, power = 132988215752881, stolen = 96846968219656, caught = 120665236817970, swap = 86156251253575, upgrade = 98254170156785, roar = 83220938995155, music = 71623469113520, battle = 97717867128623, battlemusic = 138878600507338 },

	-- painted by tools/make_textures.py
	Textures = { WorldMap = "rbxassetid://130188486702410", Cover = "rbxassetid://121471201643958", Cracks = "rbxassetid://123644285024621", Flake = "rbxassetid://119594051301435", Grime = "rbxassetid://105057092321795", Lava = "rbxassetid://73355783192490", Leaves = "rbxassetid://126763892005489", Moss = "rbxassetid://77673146015745", Petal = "rbxassetid://109732373929316", Puff = "rbxassetid://131377429684256", Ripple = "rbxassetid://85057778647842", Rune = "rbxassetid://137138453944204", Shaft = "rbxassetid://101288944891038", Streak = "rbxassetid://124715434828228" },
}

-- each egg gives every tier a share in percent, split evenly between that tier's species
for _, egg in config.Eggs do
	egg.odds = {}
	for tier, share in egg.share do
		local names = {}
		for name, info in config.Creatures do
			if info.tier == tier then
				table.insert(names, name)
			end
		end
		for _, name in names do
			egg.odds[name] = share / #names
		end
	end
end

return config
