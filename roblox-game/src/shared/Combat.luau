-- Fighting rules: elements, special moves, combos, stagger, talents and gear.
-- No Roblox services, so they can be tested on their own.
local Combat = {}
local rgb = Color3.fromRGB

-- elements ---------------------------------------------------------------
-- each beats the next one in the ring, and the last beats the first

Combat.Ring = { "Fire", "Nature", "Storm", "Spirit", "Shadow" }
Combat.Elements = {
	Fire = { icon = "🔥", color = rgb(255, 110, 40), status = "burn" },
	Nature = { icon = "🌿", color = rgb(120, 230, 80), status = "poison" },
	Storm = { icon = "⚡", color = rgb(255, 230, 90), status = "stun" },
	Spirit = { icon = "🌀", color = rgb(110, 225, 255), status = "slow" },
	Shadow = { icon = "🌑", color = rgb(185, 95, 255), status = "drain" },
}
local place = {}
for i, name in Combat.Ring do
	place[name] = i
end
Combat.STRONG, Combat.WEAK = 1.35, 0.8

function Combat.matchup(mine, theirs)
	local gap = (place[theirs] - place[mine]) % #Combat.Ring
	return gap == 1 and Combat.STRONG or gap == #Combat.Ring - 1 and Combat.WEAK or 1
end

-- special moves: every species has its own ---------------------------------

Combat.Moves = {
	Sparkit = { element = "Storm", name = "Spark Dance", text = "Lightning hops between foes and stuns them" },
	Mothkin = { element = "Spirit", name = "Moon Dust", text = "Glittering dust slows everything near" },
	Nibbin = { element = "Nature", name = "Acorn Rain", text = "Acorns pelt an area and leave poison" },
	Spineback = { element = "Nature", name = "Thorn Burst", text = "Thorns shoot out of the ground" },
	Voltfang = { element = "Storm", name = "Thunder Howl", text = "One huge bolt from the sky" },
	Shade = { element = "Shadow", name = "Shadow Rend", text = "Three dark claws that heal you" },
	Razorclaw = { element = "Fire", name = "Blade Storm", text = "A whirl of burning blades" },
	Venomire = { element = "Nature", name = "Venom Web", text = "A web that poisons all inside" },
	Wraithcoil = { element = "Spirit", name = "Tidal Coil", text = "A spinning wall of cold water" },
	Magmaw = { element = "Fire", name = "Magma Slam", text = "The ground splits and lava spikes rise" },
	Infernyx = { element = "Fire", name = "Inferno Breath", text = "A long breath of dragon fire" },
	Dreadlich = { element = "Shadow", name = "Soul Harvest", text = "A giant scythe that steals life" },
	Pebblit = { element = "Nature", name = "Shell Quake", text = "Spins on its shell until the ground shakes" },
	Hootlet = { element = "Storm", name = "Star Hoot", text = "A ring of stars that stuns all it meets" },
	Bubblup = { element = "Spirit", name = "Bubble Burst", text = "Big bubbles that pop and slow foes" },
	Tuskit = { element = "Fire", name = "Hot Hooves", text = "A burning charge straight through" },
	Clawdle = { element = "Spirit", name = "Coral Crush", text = "Coral snaps shut like a giant claw" },
	Gloombat = { element = "Shadow", name = "Echo Scream", text = "Waves of dark sound that heal you" },
	Frosthorn = { element = "Spirit", name = "Winter Crown", text = "A forest of ice grows in a heartbeat" },
	Emberwing = { element = "Fire", name = "Feather Storm", text = "Burning feathers rain from above" },
	Stingrax = { element = "Nature", name = "Death Sting", text = "One stab, a lake of poison" },
	Grimhorn = { element = "Fire", name = "Axe of Ruin", text = "Splits the ground in a burning line" },
	Thornmaw = { element = "Nature", name = "Hungry Garden", text = "Jaws of thorns bite from below" },
	Ironhide = { element = "Storm", name = "Iron Thunder", text = "Every stomp calls down lightning" },
	Cerbervex = { element = "Fire", name = "Three Hells", text = "Three fire blasts, one from each head" },
	Tempestrix = { element = "Storm", name = "Eye of the Storm", text = "A whirlwind full of lightning" },
	Krakenox = { element = "Shadow", name = "The Deep Below", text = "Dark arms drag foes down and feed you" },
	Hydravorn = { element = "Nature", name = "Five Poisons", text = "Five heads spit at once" },
	Obsidior = { element = "Storm", name = "Shatterpoint", text = "Glass towers burst and shock all near" },
	Nightmane = { element = "Shadow", name = "Nightmare Ride", text = "A wave of shadow fire that steals life" },
	Leviathorn = { element = "Spirit", name = "Sky Flood", text = "The sea falls out of the clouds" },
	Seraphex = { element = "Storm", name = "Judgement", text = "Six spears of light from heaven" },
	Anubrax = { element = "Fire", name = "Weigh the Heart", text = "A falling sun finds the guilty" },
	Voidmaw = { element = "Shadow", name = "Event Horizon", text = "A black hole swallows everything" },
	Solarion = { element = "Fire", name = "Supernova", text = "A second sun is born and bursts" },
	Ragnaroth = { element = "Storm", name = "End of Days", text = "Two swords and a sky full of thunder" },
}
Combat.SPECIAL_COOLDOWN = 8
Combat.SPECIAL_REACH = 26 -- how far away its target may be
Combat.SPECIAL_RADIUS = 11 -- everything this close to the target is hit too
Combat.SPECIAL_AT = 0.45 -- seconds until it lands
Combat.DODGE_TIME = 0.45 -- seconds nothing can hurt you
Combat.DODGE_COOLDOWN = 1.8

-- duels: everyone has the same health and strength, so only timing and dodging decide
Combat.Duel = { health = 100, seconds = 60, countdown = 3, bite = 2, every = 0.8, reach = 24, special = 20, radius = 7, delay = 0.7, wait = 6, outside = 8, ask = 20 }

-- a special counts as this many bites; it ranks up every ten levels
function Combat.rank(level)
	return math.min(1 + level // 10, 6)
end
function Combat.specialHits(level)
	return 2.6 + 0.4 * Combat.rank(level)
end

-- what each element leaves behind: bites is the damage spread over its ticks
Combat.Status = {
	burn = { seconds = 3, bites = 1.1 },
	poison = { seconds = 5, bites = 1.3 },
	stun = { seconds = 1.5 },
	slow = { seconds = 4 },
	drain = { heal = 0.2 }, -- share of the caster's health given back
}

-- hits without a pause build a combo; being hurt halves it
Combat.COMBO_TIME = 4.5
function Combat.comboBonus(count)
	return 1 + math.min(count, 30) * 0.01
end

-- a boss's guard breaks after enough hits; then it's helpless and takes double
Combat.BREAK_SECONDS = 5
Combat.Guard = { bite = 0.012, swing = 0.005, special = 0.09, storm = 0.15, dodge = 0.12 }

-- talents: one point a level ----------------------------------------------

Combat.TalentOrder = { "might", "vigor", "swift", "fortune" }
Combat.Talents = {
	might = { icon = "⚔", title = "Might", text = "+3% damage", most = 4000 },
	vigor = { icon = "❤", title = "Vigor", text = "+4% health", most = 4000 },
	swift = { icon = "💨", title = "Swift", text = "special 4% sooner", most = 10 },
	fortune = { icon = "🍀", title = "Fortune", text = "+2% coins, at home too", most = 50 },
}

function Combat.points(data)
	local spent = 0
	for _, n in data.talents do
		spent += n
	end
	return data.level - 1 - spent
end

function Combat.learn(data, id)
	local info = Combat.Talents[id]
	if not info or Combat.points(data) < 1 or (data.talents[id] or 0) >= info.most then
		return false
	end
	data.talents[id] = (data.talents[id] or 0) + 1
	return true
end

-- gear: three pieces, found on foes, better in every tier --------------------

Combat.GearOrder = { "fang", "shell", "charm" }
Combat.Gear = {
	fang = { icon = "🗡", title = "Fang", text = "damage", tier = 0.12, plus = 0.03 },
	shell = { icon = "🛡", title = "Shell", text = "health", tier = 0.1, plus = 0.03 },
	charm = { icon = "🔮", title = "Charm", text = "coins and XP", tier = 0.06, plus = 0.02 },
}
Combat.Tiers = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Demigod", "God" }
-- percent, shown to players as they are
Combat.GearOdds = {
	wild = { 60, 27, 10, 2.6, 0.36, 0.036, 0.0035, 0.0005 },
	boss = { 0, 52, 33, 12.5, 2.2, 0.27, 0.027, 0.003 },
}
Combat.GearChance = { wild = 0.04, alpha = 0.25, boss = 0.35, titan = 0.6 }

function Combat.gearBonus(data, id)
	local item, info = data.gear[id], Combat.Gear[id]
	return item and (1 + info.tier * item.tier) * (1 + info.plus * item.plus) or 1
end

function Combat.rollTier(roll, odds)
	local mark = roll * 100
	for tier, percent in odds do
		mark -= percent
		if mark < 0 then
			return tier
		end
	end
	for tier = #odds, 1, -1 do -- only rounding can bring us here
		if odds[tier] >= 1 then
			return tier
		end
	end
	return 1
end

-- true when it was put on; a better piece keeps the strengthening of the old one
function Combat.found(data, id, tier)
	local item = data.gear[id]
	if item and item.tier >= tier then
		return false
	end
	data.gear[id] = { tier = tier, plus = item and item.plus or 0 }
	return true
end

function Combat.plusMost(tier)
	return 10 * tier
end
function Combat.forgeCost(plus)
	return math.ceil(320 * 1.28 ^ plus)
end
function Combat.forge(data, id)
	local item = Combat.Gear[id] and data.gear[id]
	if not item or item.plus >= Combat.plusMost(item.tier) or data.coins < Combat.forgeCost(item.plus) then
		return false
	end
	data.coins -= Combat.forgeCost(item.plus)
	item.plus += 1
	return true
end

-- weapons: the player's own attack. Strength is a share of the beasts', so a good one is good for ever ---

Combat.Kinds = {
	sword = { icon = "⚔", every = 0.48, reach = 9, hit = 1, text = "fast" },
	heavy = { icon = "⚔", every = 0.8, reach = 9, hit = 1.06, text = "heavy hits" },
	pole = { icon = "⚔", every = 0.62, reach = 13, hit = 0.95, text = "long reach" },
}
-- what swinging without a pause adds, in beast bites a second, tier by tier
Combat.WeaponRate = { 0.35, 0.45, 0.58, 0.8, 1.1, 1.5, 2, 2.8 }
Combat.STARTER = "WoodSword"
Combat.Weapons = {
	WoodSword = { tier = 1, kind = "sword", title = "Wooden Sword", glow = rgb(255, 225, 170) },
	StoneHammer = { tier = 1, kind = "heavy", title = "Stone Hammer", glow = rgb(210, 215, 225) },
	IronSword = { tier = 2, kind = "sword", title = "Iron Sword", glow = rgb(225, 235, 255) },
	HunterAxe = { tier = 2, kind = "heavy", title = "Hunter's Axe", glow = rgb(190, 240, 170) },
	FrostSaber = { tier = 3, kind = "sword", title = "Frost Saber", glow = rgb(120, 215, 255) },
	TideSpear = { tier = 3, kind = "pole", title = "Tide Spear", glow = rgb(70, 255, 220) },
	CrystalBlade = { tier = 4, kind = "sword", title = "Crystal Blade", glow = rgb(205, 110, 255) },
	ShadowScythe = { tier = 4, kind = "pole", title = "Shadow Scythe", glow = rgb(165, 70, 255) },
	SunSword = { tier = 5, kind = "sword", title = "Sunfire Sword", glow = rgb(255, 150, 40) },
	ThunderHammer = { tier = 5, kind = "heavy", title = "Thunder Hammer", glow = rgb(255, 225, 70) },
	BloodReaver = { tier = 6, kind = "sword", title = "Blood Reaver", glow = rgb(255, 35, 60) },
	DragonAxe = { tier = 6, kind = "heavy", title = "Dragon Axe", glow = rgb(255, 95, 30) },
	MoonGlaive = { tier = 7, kind = "pole", title = "Moon Glaive", glow = rgb(150, 185, 255) },
	StormTrident = { tier = 7, kind = "pole", title = "Storm Trident", glow = rgb(70, 245, 255) },
	DawnSword = { tier = 8, kind = "sword", title = "Dawnbringer", glow = rgb(255, 235, 150) },
	WorldHammer = { tier = 8, kind = "heavy", title = "Worldbreaker", glow = rgb(255, 140, 235) },
	BoneClub = { tier = 1, kind = "heavy", title = "Bone Club", glow = rgb(255, 235, 190) },
	WoodSpear = { tier = 1, kind = "pole", title = "Hunter's Spear", glow = rgb(255, 200, 130) },
	Cutlass = { tier = 2, kind = "sword", title = "Pirate Cutlass", glow = rgb(255, 215, 120) },
	BronzeMace = { tier = 2, kind = "heavy", title = "Bronze Mace", glow = rgb(255, 180, 100) },
	EmberKatana = { tier = 3, kind = "sword", title = "Ember Katana", glow = rgb(255, 120, 45) },
	ThornMace = { tier = 3, kind = "heavy", title = "Thorn Mace", glow = rgb(150, 255, 80) },
	VenomFang = { tier = 4, kind = "sword", title = "Venom Fang", glow = rgb(120, 255, 60) },
	MagmaMaul = { tier = 4, kind = "heavy", title = "Magma Maul", glow = rgb(255, 90, 20) },
	PhoenixSpear = { tier = 5, kind = "pole", title = "Phoenix Spear", glow = rgb(255, 190, 60) },
	GlacierAxe = { tier = 5, kind = "heavy", title = "Glacier Axe", glow = rgb(130, 225, 255) },
	DemonScythe = { tier = 6, kind = "pole", title = "Demon Scythe", glow = rgb(255, 50, 40) },
	PrismSaber = { tier = 6, kind = "sword", title = "Prism Saber", glow = rgb(255, 160, 245) },
	StarMaul = { tier = 7, kind = "heavy", title = "Star Maul", glow = rgb(255, 240, 150) },
	VoidKatana = { tier = 7, kind = "sword", title = "Void Katana", glow = rgb(190, 60, 255) },
	GalaxyScythe = { tier = 8, kind = "pole", title = "Galaxy Scythe", glow = rgb(255, 130, 255) },
	InfinityEdge = { tier = 8, kind = "sword", title = "Infinity Edge", glow = rgb(110, 210, 255) },
}
-- strongest first, for lists; designs holds the four of each tier
Combat.WeaponOrder, Combat.Designs = {}, {}
for id, info in Combat.Weapons do
	table.insert(Combat.WeaponOrder, id)
	Combat.Designs[info.tier] = Combat.Designs[info.tier] or {}
	table.insert(Combat.Designs[info.tier], id)
end
table.sort(Combat.WeaponOrder, function(a, b)
	local x, y = Combat.Weapons[a].tier, Combat.Weapons[b].tier
	return x > y or (x == y and a < b)
end)
for _, four in Combat.Designs do
	table.sort(four)
end
-- what a hidden chest holds, in percent, shown to players as it is
Combat.ChestOdds = { 74, 21.7, 4, 0.25, 0.04, 0.008, 0.0017, 0.0003 }

-- one swing, in beast bites
function Combat.swing(id)
	local info = Combat.Weapons[id]
	local kind = Combat.Kinds[info.kind]
	return Combat.WeaponRate[info.tier] * kind.every * kind.hit
end
-- extra damage while swinging, next to one beast biting alone
function Combat.weaponGain(id, biteEvery)
	return Combat.WeaponRate[Combat.Weapons[id].tier] * Combat.Kinds[Combat.Weapons[id].kind].hit * biteEvery
end

-- true when it went straight into the hand: only for a better tier
function Combat.addWeapon(data, id)
	data.weapons[id] = (data.weapons[id] or 0) + 1
	if Combat.Weapons[id].tier > Combat.Weapons[data.weapon].tier then
		data.weapon = id
		return true
	end
	return false
end
function Combat.hold(data, id)
	if type(id) ~= "string" or not data.weapons[id] or data.weapon == id then
		return false
	end
	data.weapon = id
	return true
end
-- how many may go: the one in the hand stays
function Combat.spare(data, id)
	return math.max((data.weapons[id] or 0) - (data.weapon == id and 1 or 0), 0)
end
function Combat.takeWeapon(data, id)
	if Combat.spare(data, id) < 1 then
		return false
	end
	data.weapons[id] = data.weapons[id] > 1 and data.weapons[id] - 1 or nil
	return true
end

-- totals -----------------------------------------------------------------

function Combat.might(data)
	return (1 + 0.03 * (data.talents.might or 0)) * Combat.gearBonus(data, "fang")
end
function Combat.health(data)
	return math.floor(100 * (1 + 0.04 * (data.talents.vigor or 0)) * Combat.gearBonus(data, "shell"))
end
function Combat.cooldown(data)
	return Combat.SPECIAL_COOLDOWN * (1 - 0.04 * (data.talents.swift or 0))
end
function Combat.fortune(data)
	return 1 + 0.02 * (data.talents.fortune or 0)
end
function Combat.coins(data)
	return Combat.fortune(data) * Combat.gearBonus(data, "charm")
end

return Combat
