-- How each boss fights. Every one has its own moves and its own trick to learn; nobody shares one.
-- A move is a function of b, the fight it happens in (built by Wild):
--   b.foe, b.target   who strikes, and the person it is after ({ at })
--   b.angry           below 40% health
--   b.aim()           the angle from the boss to its target, now
--   b.hit(shape)      warns, then strikes; see shared/Attacks. x, z default to the boss
--   b.later(s, f)     goes on after s seconds, unless the boss fell or its guard broke
--   b.dash(x, z, from, to)   the boss itself moves there between two moments
-- and returns how long the boss is busy with it
local Bosses = {}
local sin, cos, pi, random = math.sin, math.cos, math.pi, math.random

local function toward(p, angle, far)
	return p.X + sin(angle) * far, p.Z + cos(angle) * far
end
local function gap(b)
	return ((b.target.at - b.foe.at) * Vector3.new(1, 0, 1)).Magnitude
end

-- Old Thornback, the first boss: everything comes in straight lines, so step sideways
Bosses.Meadow = {
	{ "Thorn Trail", function(b)
		for side = b.angry and -1 or 0, b.angry and 1 or 0 do
			local a = b.aim() + side * 0.55
			for i = 1, 6 do
				local x, z = toward(b.foe.at, a, 2 + i * 5)
				b.hit({ shape = "circle", x = x, z = z, radius = 4.2, delay = 1.1 + i * 0.15, damage = 24, look = "thorn" })
			end
		end
		return 2.2
	end },
	{ "Quill Fan", function(b)
		local a, n = b.aim(), b.angry and 2 or 1
		for i = -n, n do
			b.hit({ shape = "line", angle = a + i * 0.5, length = 32, half = 2, delay = 1.25, damage = 24, look = "thorn" })
		end
		return 1.6
	end },
	{ "Rolling Charge", function(b)
		local function roll()
			local a, far = b.aim(), math.min(gap(b) + 12, 34)
			b.hit({ shape = "line", angle = a, length = far, half = 4, delay = 1.15, damage = 30, look = "rock" })
			local x, z = toward(b.foe.at, a, far - 3)
			b.dash(x, z, 1, 1.45)
		end
		roll()
		if b.angry then
			b.later(1.7, roll)
		end
		return b.angry and 3.4 or 1.8
	end },
}

-- The Bloom Widow: webs take the ground away, then she jumps at whoever is left on it
Bosses.Blossom = {
	{ "Web Garden", function(b)
		local turn, n = random() * 6, b.angry and 6 or 4
		b.hit({ shape = "circle", x = b.target.at.X, z = b.target.at.Z, radius = 5, delay = 1.1, stay = 5, damage = 15, look = "web" })
		for i = 1, n do
			local x, z = toward(b.target.at, turn + i / n * 2 * pi, 13)
			b.hit({ shape = "circle", x = x, z = z, radius = 4.5, delay = 1.1 + i * 0.08, stay = 5, damage = 15, look = "web" })
		end
		return 1.8
	end },
	{ "Pounce", function(b)
		local function jump()
			local p = b.target.at
			b.hit({ shape = "circle", x = p.X, z = p.Z, radius = 8, delay = 1.35, damage = 30, look = "rock" })
			b.dash(p.X, p.Z, 0.95, 1.35, 9)
		end
		jump()
		b.later(1.7, jump)
		if b.angry then
			b.later(3.4, jump)
		end
		return b.angry and 4.8 or 3.1
	end },
	{ "Hatching Ring", function(b)
		local turn = b.aim()
		for i = 0, 9 do -- they burst one after another, so run with them
			local x, z = toward(b.foe.at, turn + i / 10 * 2 * pi, 11)
			b.hit({ shape = "circle", x = x, z = z, radius = 4.4, delay = 1 + i * 0.16, damage = 22, look = "poison" })
			if b.angry then
				x, z = toward(b.foe.at, turn - i / 10 * 2 * pi, 20)
				b.hit({ shape = "circle", x = x, z = z, radius = 5, delay = 1.2 + i * 0.16, damage = 22, look = "poison" })
			end
		end
		return 2.9
	end },
}

-- Mire King: the water itself attacks. Jump the waves, and never stand still
Bosses.Marsh = {
	{ "Tide", function(b)
		for i = 0, b.angry and 3 or 1 do
			b.hit({ shape = "wave", radius = 32, speed = 30, delay = 1.1 + i * 0.95, damage = 22, look = "water" })
		end
		return b.angry and 5 or 3
	end },
	{ "Undertow", function(b)
		b.hit({ shape = "pull", radius = 32, speed = 30, delay = 1.1, damage = 20, look = "water" })
		b.hit({ shape = "circle", radius = 11, delay = 2.5, damage = 32, look = "water" })
		if b.angry then
			b.hit({ shape = "wave", radius = 32, speed = 30, delay = 3.1, damage = 22, look = "water" })
		end
		return b.angry and 4 or 2.8
	end },
	{ "Chasing Spouts", function(b)
		local n = b.angry and 9 or 6
		for i = 0, n - 1 do
			b.later(i * 0.42, function()
				b.hit({ shape = "circle", x = b.target.at.X, z = b.target.at.Z, radius = 5, delay = 0.85, damage = 22, look = "water" })
			end)
		end
		return n * 0.42 + 0.9
	end },
}

-- Frostmaw: breath in front, ice from above, and three dashes in a row
Bosses.Frost = {
	{ "Frozen Breath", function(b)
		local a = b.aim()
		b.hit({ shape = "cone", angle = a, spread = 0.62, length = 28, delay = 1.2, damage = 30, look = "ice" })
		if b.angry then -- and both sides right after
			b.hit({ shape = "cone", angle = a + 1.25, spread = 0.6, length = 28, delay = 2, damage = 30, look = "ice" })
			b.hit({ shape = "cone", angle = a - 1.25, spread = 0.6, length = 28, delay = 2, damage = 30, look = "ice" })
		end
		return b.angry and 2.5 or 1.7
	end },
	{ "Icefall", function(b)
		local p = b.target.at
		b.hit({ shape = "circle", x = p.X, z = p.Z, radius = 5, delay = 1, damage = 22, look = "ice" })
		for i = 1, b.angry and 14 or 9 do
			local x, z = toward(p, random() * 6.3, 6 + random() * 14)
			b.hit({ shape = "circle", x = x, z = z, radius = 4.4, delay = 1 + i * 0.13, damage = 22, look = "ice" })
		end
		return b.angry and 3 or 2.4
	end },
	{ "Triple Dash", function(b)
		for i = 0, b.angry and 3 or 2 do
			b.later(i * 1.05, function()
				local a = b.aim()
				local far = math.min(gap(b) + 9, 30)
				b.hit({ shape = "line", angle = a, length = far, half = 3.2, delay = 0.8, damage = 24, look = "ice" })
				local x, z = toward(b.foe.at, a, far - 2)
				b.dash(x, z, 0.72, 0.95)
			end)
		end
		return b.angry and 4.3 or 3.3
	end },
}

-- Gravetalon: it is suddenly behind you, and claws cross where you stand
Bosses.Hollow = {
	{ "Crossing Claws", function(b)
		for cut = 0, b.angry and 2 or 1 do
			b.later(cut * 0.75, function()
				local p, turn = b.target.at, random() * pi
				for i = 0, 1 do
					local a = turn + i * pi / 2
					local x, z = toward(p, a, -14)
					b.hit({ shape = "line", x = x, z = z, angle = a, length = 28, half = 2.3, delay = 0.95, damage = 26, look = "claw" })
				end
			end)
		end
		return b.angry and 2.9 or 2.1
	end },
	{ "Grave Cage", function(b)
		local p, turn = b.target.at, random() * 6
		for i = 1, 9 do
			if i ~= 9 or b.angry then -- one gap in the cage, until it is furious
				local x, z = toward(p, turn + i / 9 * 2 * pi, 10)
				b.hit({ shape = "circle", x = x, z = z, radius = 3.6, delay = 1, stay = 1.6, damage = 18, look = "bone" })
			end
		end
		b.hit({ shape = "circle", x = p.X, z = p.Z, radius = 5.5, delay = 2.1, damage = 34, look = "bone" })
		return 2.6
	end },
	{ "Shadow Step", function(b)
		for i = 0, b.angry and 2 or 0 do
			b.later(i * 1.5, function()
				local x, z = toward(b.target.at, b.aim(), 7)
				b.dash(x, z, 0, 0.01)
				b.later(0.15, function()
					b.hit({ shape = "cone", angle = b.aim(), spread = 1.1, length = 15, delay = 0.85, damage = 30, look = "claw" })
				end)
			end)
		end
		return b.angry and 4.4 or 1.5
	end },
}

-- Prism Brute: turning beams to jump, then stand close, then far
Bosses.Canyon = {
	{ "Prism Beams", function(b)
		local n, a = b.angry and 4 or 3, b.aim() + 0.5
		local way = random() < 0.5 and -1 or 1
		for i = 1, n do
			b.hit({ shape = "beam", angle = a + i / n * 2 * pi, length = 32, half = 0.9, spin = way * (b.angry and 1 or 0.85), sweep = 3.4, delay = 1.3, damage = 24, look = "crystal" })
		end
		return 4.9
	end },
	{ "In and Out", function(b)
		local first = random() < 0.5
		for i = 0, b.angry and 2 or 1 do
			if (i % 2 == 0) == first then
				b.hit({ shape = "circle", radius = 12, delay = 1.25 + i * 1.1, damage = 30, look = "crystal" })
			else
				b.hit({ shape = "donut", inner = 11, radius = 27, delay = 1.25 + i * 1.1, damage = 30, look = "crystal" })
			end
		end
		return b.angry and 3.8 or 2.7
	end },
	{ "Shatter Star", function(b)
		local a = b.aim()
		for round = 0, b.angry and 2 or 1 do
			for i = 1, 6 do
				b.hit({ shape = "line", angle = a + (i + round / 2) / 6 * 2 * pi, length = 30, half = 2.4, delay = 1.15 + round * 0.85, damage = 26, look = "crystal" })
			end
		end
		return b.angry and 3.2 or 2.4
	end },
}

-- Cinderwing: what it burns keeps burning, so there is less and less room
Bosses.Ember = {
	{ "Burning Lanes", function(b)
		local a = b.aim()
		for i = -1, 1 do
			local x, z = toward(b.target.at, a + pi / 2, i * 11)
			x, z = toward(Vector3.new(x, 0, z), a, -18)
			b.hit({ shape = "line", x = x, z = z, angle = a, length = 36, half = 2.6, delay = 1.1, stay = 3, damage = 18, look = "fire" })
			if b.angry then
				x, z = toward(b.target.at, a, i * 11 + 5.5)
				x, z = toward(Vector3.new(x, 0, z), a + pi / 2, -18)
				b.hit({ shape = "line", x = x, z = z, angle = a + pi / 2, length = 36, half = 2.2, delay = 2, damage = 18, look = "fire" })
			end
		end
		return b.angry and 3 or 2
	end },
	{ "Meteor Hunt", function(b)
		local n = b.angry and 6 or 4
		for i = 0, n - 1 do
			b.later(i * 0.65, function()
				b.hit({ shape = "circle", x = b.target.at.X, z = b.target.at.Z, radius = 6.5, delay = 1.15, stay = 2.6, damage = 24, look = "meteor" })
			end)
		end
		return n * 0.65 + 1
	end },
	{ "Dragon Breath", function(b)
		local way = random() < 0.5 and -1 or 1
		b.hit({ shape = "beam", angle = b.aim() - way * 1.5, length = 30, half = 3, spin = way * 1.35, sweep = b.angry and 4.4 or 2.2, high = true, delay = 1.2, damage = 32, look = "fire" })
		return b.angry and 5.8 or 3.6
	end },
}

-- The Hollow King: rings, his scythe in front and behind, and a spiral of souls
Bosses.Moor = {
	{ "Soul Rings", function(b)
		local out = random() < 0.5
		for i = 0, 2 do
			local ring, delay = out and i or 2 - i, 1.2 + i * (b.angry and 0.6 or 0.8)
			if ring == 0 then
				b.hit({ shape = "circle", radius = 9, delay = delay, damage = 28, look = "soul" })
			else
				b.hit({ shape = "donut", inner = ring * 9, radius = ring * 9 + 9, delay = delay, damage = 28, look = "soul" })
			end
		end
		return 3.1
	end },
	{ "Reaping", function(b)
		local a = b.aim()
		for i = 0, b.angry and 3 or 1 do
			b.hit({ shape = "cone", angle = a + i * pi, spread = 1.5, length = 19, delay = 1.4 + i * 0.85, damage = 34, look = "claw" })
		end
		return b.angry and 4.3 or 2.7
	end },
	{ "Soul Spiral", function(b)
		local a = b.aim()
		for arm = 0, b.angry and 2 or 1 do
			for i = 1, 9 do
				local x, z = toward(b.foe.at, a + arm * 2 * pi / (b.angry and 3 or 2) + i * 0.38, 3 + i * 2.7)
				b.hit({ shape = "circle", x = x, z = z, radius = 3.7, delay = 0.9 + i * 0.15, damage = 24, look = "soul" })
			end
		end
		return 2.7
	end },
	{ "Grasp of the Dead", function(b)
		b.hit({ shape = "pull", radius = 32, speed = 26, delay = 1.1, damage = 22, look = "soul" })
		b.hit({ shape = "wave", radius = 32, speed = 30, delay = 2.7, damage = 22, look = "soul" })
		return 4
	end },
}

-- a titan is fought by many at once: everything is huge
Bosses.Titan = {
	{ "World Breaker", function(b)
		b.hit({ shape = "circle", radius = 17, delay = 1.6, damage = 36, look = "rock" })
		b.hit({ shape = "wave", radius = 44, speed = 32, delay = 1.7, damage = 24, look = "rock" })
		return 3.4
	end },
	{ "Falling Sky", function(b)
		for i = 1, b.angry and 18 or 12 do
			local x, z = toward(b.foe.at, random() * 6.3, 8 + random() * 30)
			b.hit({ shape = "circle", x = x, z = z, radius = 6, delay = 1.1 + i * 0.12, damage = 24, look = "meteor" })
		end
		b.hit({ shape = "circle", x = b.target.at.X, z = b.target.at.Z, radius = 6, delay = 1.2, damage = 24, look = "meteor" })
		return 3.2
	end },
	{ "Titan's Gaze", function(b)
		local a = b.aim() + 0.7
		for i = 0, b.angry and 3 or 1 do
			b.hit({ shape = "beam", angle = a + i * 2 * pi / (b.angry and 4 or 2), length = 42, half = 1.2, spin = 0.8, sweep = 3.2, delay = 1.4, damage = 26, look = "fire" })
		end
		return 4.8
	end },
}

return Bosses
