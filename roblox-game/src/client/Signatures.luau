-- The special moves of the twenty-four later beasts, made from the shapes in Moves.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.Combat)
local Config = require(ReplicatedStorage.Shared.Config)

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local T = Config.Textures
local HIT, R = Combat.SPECIAL_AT, Combat.SPECIAL_RADIUS
local TAU = math.pi * 2

return function(Cast, Moves, kit)
	local shape, animate, ground, later = kit.shape, kit.animate, kit.ground, kit.later
	local puff, ring, mark, bolt, spikes, slash, throw = Moves.puff, Moves.ring, Moves.mark, Moves.bolt, Moves.spikes, Moves.slash, Moves.throw

	local function up(y)
		return Vector3.new(0, y, 0)
	end
	local function around(center, i, n, r) -- the i-th of n places on a circle
		local a = i / n * TAU
		return ground(center + Vector3.new(math.cos(a), 0, math.sin(a)) * r, 0.5)
	end
	local function near(center, r)
		return ground(center + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * r * 2, 0.5)
	end
	local function toward(from, to)
		local look = (to - from) * Vector3.new(1, 0, 1)
		return look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	end
	local function quake(amount)
		Moves.shake = math.max(Moves.shake, amount)
	end
	local function smoke(at, color, count, size)
		puff(at, color, count, { texture = T.Puff, area = R, size = size or 3, grow = 1.8, speed = 7, light = 0, thin = 0.4, life = 1.2 })
	end
	-- a ball that swells and is gone; hold keeps it a while
	local function ball(at, color, from, to, seconds, delay, material, clear)
		local p = shape(Vector3.one * from, CFrame.new(at), color, { shape = "Ball", transparency = 1, material = material })
		animate(p, seconds, function(_, x)
			p.Size = Vector3.one * (from + (to - from) * (1 - (1 - x) ^ 3))
			p.Transparency = x == 0 and 1 or (clear or 0.15) + (1 - (clear or 0.15)) * x ^ 3
		end, delay)
	end
	-- a shaft of light that stabs down at a place
	local function spear(at, color, width, high, delay)
		local p = shape(Vector3.new(high, width, width), CFrame.new(at + up(high / 2)) * CFrame.Angles(0, 0, math.pi / 2), color, { shape = "Cylinder", transparency = 1 })
		animate(p, 0.55, function(_, x)
			local fall = math.min(x / 0.22, 1)
			local w = width * (1 - math.max(0, x - 0.22) / 0.78)
			p.Size = Vector3.new(high, w, w)
			p.CFrame = CFrame.new(at + up(high / 2 + (1 - fall) * 40)) * CFrame.Angles(0, 0, math.pi / 2)
			p.Transparency = x == 0 and 1 or 0.1 + 0.9 * x ^ 2
		end, delay)
	end

	-- common ---------------------------------------------------------------

	function Cast.Pebblit(_, to, c, k)
		for i = 1, 3 do
			ring(to, i == 2 and WHITE or c, R * (0.5 + i * 0.2), 0.45, 1, HIT - 0.2 + i * 0.12)
		end
		mark(to, T.Cracks, rgb(70, 60, 45), 4, R * 1.8, 1.3, HIT - 0.05)
		spikes(to, c, R * 0.7, 6 + k, 3.4, "Neon", HIT - 0.05)
		later(HIT, smoke, to, rgb(130, 110, 80), 8, 2)
	end

	function Cast.Hootlet(_, to, c, k)
		local n = 7 + k
		for i = 1, n do -- stars circle, then fall in together
			throw(around(to, i, n, R) + up(7), ground(to, 1), i % 2 == 0 and WHITE or c, 0.7, HIT, 2, i * 0.02, "Block")
		end
		later(HIT, function()
			ring(to, c, R, 0.55, 1.4)
			puff(to + up(2), c, 30, { size = 1, speed = 26, up = -12 })
		end)
	end

	function Cast.Bubblup(from, to, c, k)
		for i = 1, 6 + k do
			local at = near(to, R * 0.75) + up(1 + math.random() * 2)
			throw(from, at, c, 0.7, HIT, 3, i * 0.03)
			ball(at, c:Lerp(WHITE, math.random() * 0.5), 0.6, 2 + math.random() * 2, 0.7, HIT + i * 0.06, "Glass", 0.45)
		end
		later(HIT + 0.1, function()
			mark(to, T.Ripple, c, 4, R * 2, 1)
			puff(to + up(1), WHITE, 22, { size = 0.4, speed = 20, up = -25 })
		end)
	end

	-- uncommon -------------------------------------------------------------

	function Cast.Tuskit(from, to, c, k)
		local look = toward(from, to)
		for i = 1, 6 do -- hoof prints on fire
			local at = ground(from:Lerp(to, i / 6), 0.6)
			later(HIT * i / 6, puff, at, c, 5, { texture = T.Puff, size = 1.8, grow = 0.3, speed = 5, up = 10, spread = 40, life = 0.9 })
		end
		slash(to + up(2), look, c, 12 + k, 0.5, HIT - 0.06)
		slash(to + up(2), look, rgb(255, 220, 130), 12 + k, -0.5, HIT)
		later(HIT, function()
			mark(to, T.Cracks, rgb(60, 30, 20), 4, R * 1.7, 1.3)
			ring(to, c, R * 0.9, 0.45, 1.8)
		end)
	end

	function Cast.Clawdle(_, to, c, k)
		for side = -1, 1, 2 do -- two halves of a giant claw close
			for i = 1, 5 do
				local a = side * (0.35 + i * 0.5)
				local p = shape(Vector3.new(0.9, 4.6 - i * 0.5, 0.9), CFrame.new(to), i % 2 == 0 and rgb(255, 130, 110) or c, { transparency = 1, material = "SmoothPlastic" })
				animate(p, 0.95, function(_, x)
					local shut = math.min(x / 0.35, 1) ^ 3
					local r = R * (1 - shut * 0.55)
					p.CFrame = CFrame.new(ground(to) + Vector3.new(math.sin(a) * r, 1.6 * math.min(x * 5, 1), math.cos(a) * r)) * CFrame.Angles(0, a, 0) * CFrame.Angles(-0.25 - shut * 0.5, 0, 0)
					p.Transparency = x == 0 and 1 or math.max(0, x - 0.55) / 0.45
				end, HIT - 0.33)
			end
		end
		later(HIT, function()
			ring(to, c, R * 0.9, 0.5, 1.2)
			puff(to + up(1.5), c, 22 + k, { size = 0.6, speed = 26, up = -20 })
		end)
	end

	function Cast.Gloombat(from, to, c, k)
		for i = 1, 5 do -- sound you can see
			local at = from:Lerp(to + up(1.5), i / 5)
			local look = toward(from, to)
			slash(at, look, i % 2 == 0 and c or rgb(120, 60, 190), 3 + i * 1.8 + k * 0.4, 0, HIT * i / 6)
		end
		later(HIT, function()
			ring(to, c, R, 0.5, 1)
			ring(to, rgb(110, 50, 180), R * 0.7, 0.6, 2)
			for i = 1, 4 do
				throw(near(to, R * 0.5) + up(1), from, c, 0.5, 0.6, 3, i * 0.06)
			end
		end)
	end

	-- rare -----------------------------------------------------------------

	function Cast.Frosthorn(from, to, c, k)
		local ice = rgb(200, 240, 255)
		for i = 1, 4 do -- ice runs there first
			spikes(from:Lerp(to, i / 5), ice, 1.5, 3, 2 + i * 0.5, "Glass", HIT * i / 5)
		end
		spikes(to, ice, R * 0.9, 9 + k, 6.5, "Glass", HIT - 0.05)
		spikes(to, c, R * 0.5, 5, 8, "Neon", HIT)
		later(HIT, function()
			ring(to, c, R * 1.1, 0.6, 1.5)
			puff(to + up(4), WHITE, 26, { texture = T.Flake, area = R, size = 0.9, speed = 8, up = -5, life = 1.5 })
		end)
	end

	function Cast.Emberwing(_, to, c, k)
		for i = 1, 10 + k do
			local at = near(to, R * 0.85)
			throw(at + Vector3.new(3, 26, -3), at, i % 3 == 0 and rgb(255, 240, 170) or c, 0.8, 0.34, 0, HIT - 0.34 + i * 0.045, "Wedge", function(p)
				puff(p, rgb(255, 120, 40), 5, { texture = T.Puff, size = 1.6, grow = 0.4, speed = 7, up = 9, life = 0.8 })
			end)
		end
		later(HIT, mark, to, T.Lava, c, 4, R * 1.8, 1.4)
	end

	function Cast.Stingrax(_, to, c, k)
		spear(ground(to), c, 1.6, 12, HIT - 0.12)
		later(HIT, function()
			mark(to, T.Ripple, c, 3, R * 2.3, 1.7)
			mark(to, T.Moss, rgb(120, 255, 60), 3, R * 2, 2)
			ring(to, c, R, 0.5, 1)
			for i = 1, 5 + k do -- the lake boils
				ball(near(to, R * 0.7), c, 0.3, 1.8, 0.6, 0.15 + i * 0.1, "Glass", 0.3)
			end
			smoke(to + up(1), rgb(110, 200, 70), 9)
		end)
	end

	-- epic -----------------------------------------------------------------

	function Cast.Grimhorn(from, to, c, k)
		local look = toward(from, to)
		slash(to + up(4), look, c, 16 + k, math.pi / 2, HIT - 0.14)
		for i = 0, 5 do -- the line opens
			local at = to + look * (i - 2) * 3.2
			spikes(at, i % 2 == 0 and c or rgb(70, 40, 35), 1.6, 3, 4.5, i % 2 == 0 and "Neon" or "Slate", HIT + i * 0.04)
			later(HIT + i * 0.04, puff, ground(at, 1), c, 6, { texture = T.Puff, size = 2.4, grow = 0.3, speed = 8, up = 14, spread = 30, life = 1 })
		end
		later(HIT, function()
			mark(to, T.Cracks, rgb(40, 20, 15), 6, R * 2.3, 1.8)
			ring(to, c, R * 1.1, 0.5, 2.4)
			quake(0.9)
		end)
	end

	function Cast.Thornmaw(_, to, c, k)
		mark(to, T.Moss, rgb(70, 160, 50), 3, R * 2.2, 1.9, HIT - 0.35)
		local n = 9 + k
		for i = 1, n do -- a mouth of thorns shuts over them
			local at = around(to, i, n, R * 0.8)
			local p = shape(Vector3.new(0.9, 7, 0.9), CFrame.new(at), i % 2 == 0 and rgb(210, 40, 100) or rgb(240, 235, 200), { transparency = 1, material = "SmoothPlastic" })
			animate(p, 1, function(_, x)
				local rise, shut = math.min(x / 0.22, 1), math.clamp((x - 0.2) / 0.12, 0, 1)
				local sink = math.max(0, x - 0.7) / 0.3
				p.CFrame = CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z)) * CFrame.new(0, -3.5 + rise * 3.5 - sink * 6, 0) * CFrame.Angles(-0.95 * shut, 0, 0) * CFrame.new(0, 3, 0)
				p.Transparency = x == 0 and 1 or 0
			end, HIT - 0.3)
		end
		later(HIT, function()
			puff(to + up(3), c, 30, { size = 0.9, speed = 24, up = -18 })
			ring(to, c, R, 0.5, 1.5)
		end)
	end

	function Cast.Ironhide(_, to, c, k)
		for i = 1, 3 do
			local at = HIT - 0.3 + i * 0.15
			later(at, function()
				local p = near(to, R * 0.4)
				bolt(p + Vector3.new(4, 60, 3), p, i == 3 and WHITE or c, 1.1, 0, 0.35)
				ring(to, c, R * (0.5 + i * 0.22), 0.4, 1 + i * 0.5)
				quake(0.4 + i * 0.15)
			end)
		end
		later(HIT, function()
			mark(to, T.Cracks, rgb(45, 48, 62), 6, R * 2.2, 1.7)
			spikes(to, rgb(120, 125, 150), R * 0.9, 7 + k, 4.5, "Slate")
			smoke(to, rgb(120, 115, 110), 10)
		end)
	end

	-- legendary ------------------------------------------------------------

	function Cast.Cerbervex(from, to, c, k)
		local look = toward(from, to)
		local side = look:Cross(Vector3.yAxis)
		for i = -1, 1 do
			local at = ground(to + side * i * R * 0.55, 0.6)
			local when = HIT + i * 0.1
			throw(from + side * i * 1.4, at, i == 0 and rgb(255, 210, 90) or c, 2, when, 1.5, 0, "Ball", function(p)
				ball(p, rgb(255, 190, 80), 1, 7, 0.4)
				ring(p, c, R * 0.6, 0.45, 2)
				mark(p, T.Lava, c, 3, R * 1.2, 1.6)
				puff(p + up(1), rgb(255, 120, 40), 9 + k, { texture = T.Puff, size = 3, grow = 0.3, speed = 11, up = 12, life = 1 })
				quake(0.6)
			end)
		end
	end

	function Cast.Tempestrix(_, to, c, k)
		Moves.whirl(to, c, R * 0.9, 12 + k, 1.3, HIT - 0.35)
		Moves.whirl(to, WHITE, R * 0.5, 15, 1.2, HIT - 0.25)
		for i = 1, 5 + k do
			bolt(to + up(13), around(to, i * 2, 5 + k, R * (0.5 + 0.5 * math.random())), i % 2 == 0 and WHITE or c, 0.55, HIT - 0.1 + i * 0.09)
		end
		later(HIT, function()
			ring(to, c, R * 1.2, 0.6, 2.5)
			smoke(to + up(2), rgb(150, 165, 190), 9, 4)
			quake(0.7)
		end)
	end

	function Cast.Krakenox(from, to, c, k)
		ball(ground(to) - up(0.9), rgb(25, 10, 45), 4, R * 1.9, 1.5, HIT - 0.3, "SmoothPlastic", 0.25)
		for i = 1, 6 do -- arms rise, curl and pull under
			local base = around(to, i, 6, R * 0.7)
			for j = 1, 5 do
				local w = 1.7 - j * 0.24
				local p = shape(Vector3.new(w, 2, w), CFrame.new(base), rgb(110, 50, 150):Lerp(c, j / 9), { transparency = 1, material = "SmoothPlastic" })
				animate(p, 1.15, function(_, x)
					local rise = math.sin(math.pi * math.min(x * 1.05, 1)) ^ 0.6
					local cf = CFrame.lookAt(base, Vector3.new(to.X, base.Y, to.Z)) * CFrame.new(0, rise * 9 - 9.5, 0)
					local bend = -0.32 * math.clamp((x - 0.2) * 3, 0, 1)
					for _ = 1, j do
						cf *= CFrame.new(0, 1.7, 0) * CFrame.Angles(bend, 0, 0.08 * math.sin(x * 9 + i))
					end
					p.CFrame = cf
					p.Transparency = x == 0 and 1 or 0
				end, HIT - 0.3 + i * 0.02)
			end
		end
		later(HIT, function()
			ring(to, c, R, 0.6, 2)
			for i = 1, 4 + k do
				throw(near(to, R * 0.6), from, c, 0.8, 0.7, 5, i * 0.07)
			end
			quake(0.6)
		end)
	end

	-- mythical -------------------------------------------------------------

	function Cast.Hydravorn(from, to, c, k)
		local tones = { c, rgb(110, 255, 90), rgb(60, 220, 120), rgb(230, 255, 110), rgb(150, 230, 40) }
		for i, tone in tones do
			local at = i == 1 and ground(to, 0.6) or around(to, i, 4, R * 0.75)
			throw(from + Vector3.new(i - 3, (i % 2) * 1.5, 0), at, tone, 1.7, HIT, 5 + i, (i - 1) * 0.07, "Ball", function(p)
				mark(p, T.Ripple, tone, 2, R * 1.1, 1.6)
				ball(p, tone, 0.8, 4.5, 0.45, 0, "Glass", 0.3)
				puff(p + up(0.5), tone, 7 + k, { texture = T.Puff, size = 2.4, grow = 1.7, speed = 6, thin = 0.4, life = 1.4, light = 0.3 })
			end)
		end
		later(HIT + 0.2, function()
			mark(to, T.Moss, rgb(110, 190, 40), R, R * 2.4, 1.8)
			ring(to, c, R * 1.2, 0.6, 1.8)
			quake(0.6)
		end)
	end

	function Cast.Obsidior(_, to, c, k)
		local glass = rgb(40, 70, 85)
		spikes(to, glass, R * 0.95, 9 + k, 10, "Glass", HIT - 0.1)
		spikes(to, c, R * 0.7, 6, 7, "Neon", HIT - 0.04)
		later(HIT, function()
			mark(to, T.Cracks, c, 6, R * 2.5, 1.6)
			ring(to, c, R * 1.1, 0.5, 3)
			quake(1)
		end)
		later(HIT + 0.45, function() -- and then they burst
			for i = 1, 9 do
				throw(ground(to, 4), around(to, i, 9, R * 1.3), i % 2 == 0 and c or glass, 0.9, 0.55, 4, 0, "Wedge")
			end
			for i = 1, 4 do
				bolt(ground(to, 4), around(to, i, 4, R), c, 0.5, i * 0.03)
			end
			puff(to + up(4), c, 30, { size = 0.7, speed = 40, up = -20 })
		end)
	end

	function Cast.Nightmane(from, to, c, k)
		local look = toward(from, to)
		local side = look:Cross(Vector3.yAxis)
		for i = 1, 7 do -- a front of shadow fire gallops through
			local at = to + look * (i - 4) * 2.6
			later(HIT - 0.25 + i * 0.07, function()
				for j = -1, 1 do
					local p = ground(at + side * j * 3.4, 0.8)
					puff(p, j == 0 and c or rgb(90, 40, 170), 5, { texture = T.Puff, size = 2.8, grow = 0.3, speed = 7, up = 16, spread = 30, life = 0.9 })
				end
			end)
		end
		slash(to + up(3), look, c, 18 + k, 0, HIT - 0.06)
		slash(to + up(1.6), look, rgb(80, 30, 160), 14, 0, HIT)
		later(HIT, function()
			mark(to, T.Rune, c, R, R * 2.2, 1)
			ring(to, c, R * 1.1, 0.55, 2)
			for i = 1, 4 do
				throw(near(to, R * 0.6) + up(1), from, c:Lerp(WHITE, 0.3), 0.7, 0.7, 4, i * 0.06)
			end
			quake(0.6)
		end)
	end

	-- demigod --------------------------------------------------------------

	function Cast.Leviathorn(_, to, c, k)
		spear(ground(to), rgb(120, 220, 255), R * 1.1, 46, HIT - 0.13)
		spear(ground(to), WHITE, R * 0.5, 46, HIT - 0.1)
		later(HIT, function()
			for i = 1, 3 do
				ring(to, i == 2 and WHITE or c, R * (0.7 + i * 0.25), 0.7, 4.5 - i, (i - 1) * 0.14)
				mark(to, T.Ripple, c, 4, R * (1.6 + i * 0.5), 1.1, i * 0.12)
			end
			puff(to + up(2), rgb(210, 245, 255), 40 + k * 4, { size = 0.9, speed = 42, up = -55, spread = 50, light = 0.5, life = 1.3 })
			Moves.whirl(to, c, R, 7, 0.9)
			quake(0.9)
		end)
	end

	function Cast.Seraphex(_, to, c, k)
		mark(to, T.Rune, c, R * 2.4, R * 2, 1.3)
		for i = 1, 6 do
			spear(around(to, i, 6, R * 0.75), i % 2 == 0 and WHITE or c, 1.3, 34, HIT - 0.35 + i * 0.06)
		end
		spear(ground(to), rgb(255, 250, 225), 3.4, 46, HIT + 0.08)
		later(HIT + 0.12, function()
			ring(to, c, R * 1.2, 0.6, 3.5)
			puff(to + up(5), c, 30 + k * 3, { texture = T.Flake, area = R, size = 0.9, speed = 10, up = -4, life = 1.6 })
			ball(ground(to, 1), rgb(255, 250, 220), 2, R * 1.1, 0.45, 0, nil, 0.35)
			quake(0.8)
		end)
	end

	function Cast.Anubrax(_, to, c, k)
		local gold = rgb(255, 190, 70)
		mark(to, T.Rune, gold, R * 1.2, R * 2.3, 1.2)
		throw(to + Vector3.new(-5, 34, 5), ground(to, 2), gold, 5.5, HIT, 0, 0, "Ball", function(p)
			ball(p, rgb(255, 240, 180), 5, R * 1.7, 0.5)
			mark(to, T.Lava, gold, 6, R * 2.4, 2)
			mark(to, T.Cracks, rgb(50, 30, 15), 6, R * 2.6, 2)
			ring(to, gold, R * 1.25, 0.55, 3.5)
			ring(to, c, R * 0.9, 0.7, 2, 0.12)
			puff(p, rgb(255, 140, 50), 20 + k * 2, { texture = T.Puff, size = 4, grow = 0.3, speed = 18, up = 8, life = 1.1 })
			quake(1)
		end)
	end

	-- god ------------------------------------------------------------------

	function Cast.Voidmaw(_, to, c, k)
		local core = ground(to, 4.5)
		local hole = shape(Vector3.one, CFrame.new(core), rgb(8, 0, 16), { shape = "Ball", transparency = 1, material = "SmoothPlastic" })
		animate(hole, 1.25, function(_, x)
			local size = x < 0.7 and 8 * math.min(x / 0.25, 1) or 8 * (1 - (x - 0.7) / 0.3) + 0.1
			hole.Size = Vector3.one * math.max(size, 0.1)
			hole.Transparency = x == 0 and 1 or 0
		end, HIT - 0.4)
		for i = 1, 20 do -- what it swallows, in a flat spiral
			local a, r = i * 2.4, R * (0.8 + math.random() * 0.7)
			local p = shape(Vector3.new(0.3, 0.3, 2.4), CFrame.new(core), i % 3 == 0 and WHITE or c, { transparency = 1 })
			animate(p, 0.95, function(_, x)
				local d = r * (1 - x) ^ 0.7 + 1
				p.CFrame = CFrame.new(core) * CFrame.Angles(0.28, a + x * x * 7, 0) * CFrame.new(d, 0, 0)
				p.Transparency = x == 0 and 1 or 0.1
			end, HIT - 0.35 + i * 0.012)
		end
		mark(to, T.Rune, c, R * 2.8, R, 1.1, HIT - 0.35)
		later(HIT + 0.55, function() -- and gives back as light
			ball(core, c, 2, R * 2, 0.5, 0, nil, 0.3)
			ring(to, c, R * 1.4, 0.6, 4)
			ring(to, WHITE, R, 0.5, 2)
			puff(core, WHITE, 36 + k * 3, { size = 0.9, speed = 52 })
			quake(1)
		end)
	end

	function Cast.Solarion(from, to, c, k)
		local high = ground(to, 9)
		throw(from, high, rgb(255, 250, 210), 1.5, HIT * 0.5, 1)
		ball(high, rgb(255, 225, 120), 1.5, 7, 0.4, HIT * 0.5, nil, 0)
		later(HIT, function()
			ball(high, rgb(255, 250, 220), 4, R * 2.1, 0.6)
			ball(high, rgb(255, 150, 40), 2, R * 2.7, 0.75, 0.05, nil, 0.45)
			for i = 1, 10 do
				bolt(high, around(to, i, 10, R * 1.1), i % 2 == 0 and rgb(255, 170, 60) or c, 0.8, i * 0.015, 0.4)
			end
			mark(to, T.Lava, rgb(255, 190, 80), 8, R * 2.6, 2.2)
			ring(to, c, R * 1.4, 0.6, 4)
			ring(to, rgb(255, 130, 40), R * 1.1, 0.8, 2.5, 0.12)
			puff(high, rgb(255, 210, 110), 36 + k * 3, { size = 0.9, speed = 46, up = -14, life = 1.3 })
			quake(1)
		end)
	end

	function Cast.Ragnaroth(from, to, c, k)
		local look = toward(from, to)
		slash(to + up(4), look, rgb(255, 80, 50), 21 + k, 0.75, HIT - 0.16)
		slash(to + up(4), look, c, 21 + k, -0.75, HIT - 0.04)
		for i = 1, 7 + k do
			local at = around(to, i * 3, 7 + k, R * (0.35 + math.random() * 0.75))
			bolt(at + Vector3.new(5, 62, -4), at, i % 3 == 0 and rgb(255, 120, 80) or c, 1.2, HIT - 0.05 + i * 0.07, 0.36)
		end
		later(HIT, function()
			mark(to, T.Cracks, rgb(35, 20, 25), 8, R * 2.7, 2.2)
			mark(to, T.Rune, c, R * 2.6, R * 2, 1.2)
			ring(to, c, R * 1.3, 0.55, 4)
			ring(to, rgb(255, 80, 50), R, 0.7, 2.4, 0.16)
			spikes(to, rgb(80, 40, 45), R, 8, 6, "Slate")
			smoke(to, rgb(70, 50, 60), 12, 4)
			quake(1)
		end)
	end
end
