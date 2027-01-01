-- Looks: hats and trails for the beast beside you, and themes for your home. Never any strength.
-- Some are earned by playing; the rest come in packs bought once with Robux (see Config.Passes).
local Journey = require("./Journey")

local Style = {}
local rgb = Color3.fromRGB

Style.Kinds = { "hat", "trail", "home" }

local function visits(data) return data.visits >= 2 end
local function level(n) return function(data) return data.level >= n end end
local function stage(n) return function(data) return data.stage >= n end end
local function house(n) return function(data) return data.house >= n end end

-- pack = bought; earned = free once this is true, how = what to tell the player
Style.Items = {
	Flower = { kind = "hat", order = 1, title = "Flower Crown", mesh = "HatFlower", earned = level(5), how = "Reach level 5" },
	Party = { kind = "hat", order = 2, title = "Party Hat", mesh = "HatParty", earned = visits, how = "Play on a second visit" },
	Horns = { kind = "hat", order = 3, title = "Viking Helm", mesh = "HatHorns", earned = stage(9), how = `Reach {(Journey.realm(2))}` },
	Laurel = { kind = "hat", order = 3.5, title = "Champion Laurel", mesh = "HatLaurel", glow = rgb(255, 80, 90), earned = function(data) return data.wins >= 5 end, how = "Win 5 duels" },
	Crown = { kind = "hat", order = 4, title = "Royal Crown", mesh = "HatCrown", glow = rgb(255, 60, 90), pack = "Hats" },
	Wizard = { kind = "hat", order = 5, title = "Wizard Hat", mesh = "HatWizard", glow = rgb(255, 235, 140), pack = "Hats" },
	Pirate = { kind = "hat", order = 6, title = "Pirate Hat", mesh = "HatPirate", pack = "Hats" },
	Halo = { kind = "hat", order = 7, title = "Halo", mesh = "HatHalo", glow = rgb(255, 240, 170), pack = "Hats" },

	-- ribbon: colors along a glowing band; dust: little pictures left behind
	Leaves = { kind = "trail", order = 1, title = "Falling Leaves", dust = "Leaves", colors = { rgb(255, 190, 80), rgb(225, 110, 60) }, size = 0.55, fall = -3, rate = 14, earned = stage(3), how = "Reach stage 3" },
	Mist = { kind = "trail", order = 2, title = "Ghost Mist", dust = "Puff", colors = { rgb(170, 235, 255), rgb(120, 130, 255) }, size = 1.5, fall = 0.6, rate = 12, soft = true, earned = level(20), how = "Reach level 20" },
	Flames = { kind = "trail", order = 3, title = "Flames", ribbon = true, dust = "Puff", colors = { rgb(255, 225, 90), rgb(255, 110, 30), rgb(190, 30, 20) }, size = 0.8, fall = 5, rate = 20, bright = true, pack = "Trails" },
	Stars = { kind = "trail", order = 4, title = "Stardust", ribbon = true, dust = "Spark", colors = { rgb(255, 250, 200), rgb(150, 190, 255), rgb(120, 90, 255) }, size = 0.6, fall = -1, rate = 20, bright = true, pack = "Trails" },
	Rainbow = { kind = "trail", order = 5, title = "Rainbow", ribbon = true, colors = { rgb(255, 80, 90), rgb(255, 165, 60), rgb(255, 235, 80), rgb(90, 220, 110), rgb(80, 160, 255), rgb(180, 100, 255) }, pack = "Trails" },
	Petals = { kind = "trail", order = 6, title = "Blossom Petals", dust = "Petal", colors = { rgb(255, 205, 225), rgb(255, 140, 185) }, size = 0.5, fall = -2, rate = 18, pack = "Trails" },

	-- decor: { model, x, z, height } on the lawn, clear of the path, the beasts and the house
	Mushrooms = {
		kind = "home", order = 1, title = "Mushroom Grove", earned = house(3), how = "Upgrade your house to level 3",
		floor = rgb(96, 128, 82), material = "Grass", trim = rgb(170, 120, 190), roof = rgb(200, 70, 80), glow = rgb(160, 255, 190),
		decor = { { "Mushroom", -9, -16, 8.1 }, { "Mushroom", 9.4, -15, 5.4 }, { "Mushroom", -10, -4, 4.5 }, { "Log", 9.5, -5, 1.9 }, { "TuftFlower", -8, 3, 1.6 }, { "Mushroom", -12.6, 19.6, 6.6 } },
		air = { picture = "Spark", color = rgb(190, 255, 170), size = 0.25, fall = 0.4 },
	},
	Frost = {
		kind = "home", order = 2, title = "Frostland", pack = "Homes",
		floor = rgb(232, 241, 252), material = "Snow", trim = rgb(150, 200, 235), roof = rgb(80, 140, 215), glow = rgb(170, 230, 255),
		decor = { { "SnowPine", -9.4, -16, 13.5 }, { "SnowPine", 9.6, -14.5, 9.6 }, { "IceShard", 9.4, -5, 5.4 }, { "IceShard", -9.6, -4.4, 3.9 }, { "SnowPine", -12.6, 19.6, 12 }, { "RockA", -8.6, 3.4, 1.6 } },
		air = { picture = "Flake", color = rgb(255, 255, 255), size = 0.32, fall = -2.4 },
	},
	Volcano = {
		kind = "home", order = 3, title = "Volcano", pack = "Homes",
		floor = rgb(62, 52, 58), material = "Basalt", trim = rgb(255, 110, 40), roof = rgb(150, 36, 30), glow = rgb(255, 120, 30),
		decor = { { "LavaRock", -9.2, -15.6, 6 }, { "LavaRock", 9.6, -14.5, 4.5 }, { "Spire", 9.6, -5, 9 }, { "LavaRock", -9.8, -4, 3.3 }, { "Spire", -12.6, 19.6, 12 }, { "Lantern", -8.4, 3.6, 6.9 } },
		air = { picture = "Spark", color = rgb(255, 140, 50), size = 0.3, fall = 2.6 },
	},
	Moonlight = {
		kind = "home", order = 4, title = "Moonlight Garden", pack = "Homes",
		floor = rgb(92, 78, 142), material = "Grass", trim = rgb(200, 150, 255), roof = rgb(110, 70, 200), glow = rgb(200, 140, 255),
		decor = { { "CrystalA", -9.2, -15.8, 7.5 }, { "CrystalA", 9.6, -14.6, 5.4 }, { "TreeC", 9.8, -5, 10.5 }, { "Lantern", -9.4, -4, 7.5 }, { "TreeC", -12.6, 19.6, 15 }, { "TuftFlower", -8.2, 3.4, 1.6 } },
		air = { picture = "Petal", color = rgb(255, 185, 225), size = 0.35, fall = -1.2 },
	},
}

Style.Packs = {
	Hats = { title = "Hat Pack", text = "Royal Crown, Wizard Hat, Pirate Hat and Halo" },
	Trails = { title = "Trail Pack", text = "Flames, Stardust, Rainbow and Blossom Petals" },
	Homes = { title = "Home Pack", text = "Frostland, Volcano and Moonlight Garden" },
	Trio = { title = "Third Beast Slot", text = "A third beast runs and fights beside you" },
	Quick = { title = "Quick Powers", text = "Powers are ready sooner" },
}

-- where a hat sits on each head, on the unscaled beast: height, forward, width, lean
Style.Fit = {
	Sparkit = { 1, -0.68, 0.95, 0.05 }, Mothkin = { 0.98, -0.52, 0.95, 0.05 }, Nibbin = { 1.12, -0.36, 1, 0.05 }, Spineback = { 0.5, -1.12, 1, 0.1 },
	Voltfang = { 1.86, -1.72, 0.85, 0.1 }, Shade = { 2.92, -0.05, 1.15, -0.25 }, Razorclaw = { 3, -1, 0.72, 0.1 }, Venomire = { 0.55, -0.95, 0.8, 0 },
	Wraithcoil = { 3.36, -0.85, 0.85, 0.1 }, Magmaw = { 2.56, -0.85, 1.05, 0.1 }, Infernyx = { 3.44, -1.1, 0.8, 0.1 }, Dreadlich = { 3.85, -0.1, 1.3, 0.05 },
	Pebblit = { 0.62, -1.35, 0.95, 0.05 }, Hootlet = { 1.4, -0.05, 1.15, 0 }, Bubblup = { 1.02, -0.45, 1.1, 0 }, Tuskit = { 0.42, -1.2, 0.9, 0.1 },
	Clawdle = { 0.14, -0.1, 0.95, 0 }, Gloombat = { 1.2, -0.3, 0.85, 0.05 }, Frosthorn = { 2.2, -1.5, 0.5, 0.1 }, Emberwing = { 1.5, -1.15, 0.6, 0.1 },
	Stingrax = { -0.05, -1.1, 0.7, 0.05 }, Grimhorn = { 3.15, -0.8, 0.85, 0.1 }, Thornmaw = { 3.7, -1.3, 1.1, 0.1 }, Ironhide = { 0.95, -1.6, 0.8, 0.15 },
	Cerbervex = { 2.52, -1.75, 0.85, 0.1 }, Tempestrix = { 2.45, -1.45, 0.8, 0.05 }, Krakenox = { 3.7, 1.05, 1, -0.4 }, Hydravorn = { 4.3, -1, 0.7, 0.1 },
	Obsidior = { 3.65, -0.5, 0.85, 0.05 }, Nightmane = { 3.15, -1.85, 0.65, 0.15 }, Leviathorn = { 3.6, -1.75, 0.85, 0.1 }, Seraphex = { 3.8, -0.1, 0.75, 0 },
	Anubrax = { 4.05, -0.35, 0.7, 0.05 }, Voidmaw = { 4.1, 0.3, 1.7, 0 }, Solarion = { 3.2, -1.95, 1, 0.1 }, Ragnaroth = { 4.35, -0.5, 0.85, 0.05 },
}

-- packs: { Hats = true, ... } as checked by the server
function Style.owns(id, data, packs)
	local item = Style.Items[id]
	if not item then
		return false
	end
	return item.pack and packs[item.pack] == true or item.earned ~= nil and item.earned(data)
end

-- what is really shown: a saved choice counts only while it is owned
function Style.worn(data, packs)
	local look = {}
	for _, kind in Style.Kinds do
		local id = data.style[kind]
		look[kind] = id and Style.owns(id, data, packs) and id or nil
	end
	return look
end

-- puts it on, or takes it off when it's already on
function Style.wear(data, packs, id)
	if type(id) ~= "string" or not Style.owns(id, data, packs) then
		return false
	end
	local kind = Style.Items[id].kind
	data.style[kind] = data.style[kind] ~= id and id or nil
	return true
end

function Style.clean(saved)
	local style = {}
	for _, kind in Style.Kinds do
		local item = type(saved) == "table" and type(saved[kind]) == "string" and Style.Items[saved[kind]]
		if item and item.kind == kind then
			style[kind] = saved[kind]
		end
	end
	return style
end

-- everything of one kind, in order; packs that aren't on sale yet stay hidden
function Style.list(kind, passes, packs)
	local found = {}
	for id, item in Style.Items do
		if item.kind == kind and (not item.pack or (passes[item.pack] or 0) > 0 or packs[item.pack]) then
			table.insert(found, id)
		end
	end
	table.sort(found, function(a, b)
		return Style.Items[a].order < Style.Items[b].order
	end)
	return found
end

return Style
