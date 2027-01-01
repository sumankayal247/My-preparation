-- How the beasts of tools/herd.py move: a few families of movement, each tuned to its species, and an
-- attack of their own for everyone. Used by Motion.luau, which explains p and its helpers.
return function(Style, GAITS, kit)
	local sin, cos, pi, abs, max = math.sin, math.cos, math.pi, math.abs, math.max
	local TAU = pi * 2
	local mix, ease, bump, step, bounce, fourLegs, tail, curious, haunt = kit.mix, kit.ease, kit.bump, kit.step, kit.bounce, kit.fourLegs, kit.tail, kit.curious, kit.haunt

	local function gait(name, stride, duty, lift, bouncing)
		GAITS[name] = { stride = stride, duty = duty, lift = lift, bounce = bouncing }
	end
	gait("Pebblit", { 1.5, 3 }, { 0.64, 0.45 }, { 0.2, 0.3 }, { 0.04, 0.14 })
	gait("Hootlet", { 1.3, 2.8 }, { 0.55, 0.4 }, { 0.25, 0.4 }, { 0.08, 0.3 })
	gait("Bubblup", { 2.4, 4.6 }, { 0.4, 0.26 }, { 0.3, 0.45 }, { 0.6, 0.9 })
	gait("Tuskit", { 2, 4.6 }, { 0.56, 0.3 }, { 0.25, 0.42 }, { 0.05, 0.2 })
	gait("Clawdle", { 1.8, 3.2 }, { 0.58, 0.45 }, { 0.3, 0.45 }, { 0.04, 0.1 })
	gait("Gloombat", { 4, 7 })
	gait("Frosthorn", { 3.4, 8 }, { 0.56, 0.25 }, { 0.4, 0.75 }, { 0.06, 0.4 })
	gait("Emberwing", { 5, 9 })
	gait("Stingrax", { 2, 3.6 }, { 0.6, 0.46 }, { 0.32, 0.5 }, { 0.03, 0.07 })
	gait("Grimhorn", { 3.2, 6 }, { 0.58, 0.36 }, { 0.4, 0.7 }, { 0.1, 0.26 })
	gait("Thornmaw", { 3, 5 })
	gait("Ironhide", { 3, 6 }, { 0.62, 0.36 }, { 0.32, 0.5 }, { 0.05, 0.16 })
	gait("Cerbervex", { 3.4, 7.4 }, { 0.56, 0.28 }, { 0.38, 0.7 }, { 0.07, 0.3 })
	gait("Tempestrix", { 3.4, 7.4 }, { 0.56, 0.28 }, { 0.38, 0.7 }, { 0.06, 0.25 })
	gait("Krakenox", { 5, 8 })
	gait("Hydravorn", { 3, 5.4 }, { 0.62, 0.42 }, { 0.38, 0.6 }, { 0.05, 0.14 })
	gait("Obsidior", { 3, 5.2 }, { 0.62, 0.42 }, { 0.4, 0.6 }, { 0.14, 0.24 })
	gait("Nightmane", { 3.8, 9 }, { 0.56, 0.24 }, { 0.45, 0.85 }, { 0.07, 0.4 })
	gait("Leviathorn", { 6, 10 })
	gait("Seraphex", { 6, 10 })
	gait("Anubrax", { 3.2, 6.6 }, { 0.56, 0.32 }, { 0.4, 0.75 }, { 0.07, 0.22 })
	gait("Voidmaw", { 5, 8 })
	gait("Solarion", { 3.8, 8 }, { 0.58, 0.28 }, { 0.42, 0.75 }, { 0.07, 0.3 })
	gait("Ragnaroth", { 3.6, 6.4 }, { 0.6, 0.38 }, { 0.45, 0.75 }, { 0.12, 0.26 })

	-- wind-up and hit of an attack, and how far it lunges
	local function strike(p, back, leap, lift, low)
		local a = p.attack
		if not a then
			return 0, 0
		end
		local w, h = bump(a, 0, 0.28, 0.43), bump(a, 0.34, 0.47, 0.94)
		p.y += (lift or 0) * h - (low or 0) * w
		p.z += back * w - leap * h
		return w, h
	end

	-- four legs ------------------------------------------------------------

	local function beast(p, o)
		local s = fourLegs(p, "Fore", "Hind", o.flex)
		local m, u, t = p.move, p.run, p.time
		if o.neck then
			p.add("Neck", -(o.stoop or 0.3) * u * m - p.pitch * 0.5 - 0.09 * s * u * m + 0.05 * sin(TAU * 2 * p.phase) * m * (1 - u) + 0.04 * sin(t * 1.3) * (1 - m), p.turn * 0.2, 0)
			p.add("Head", (o.stoop or 0.3) * 0.8 * u * m - p.pitch * 0.4, 0, 0)
			curious(p, "Neck", o.look or 0.4)
		else
			p.add("Head", -p.pitch * 0.8 - 0.1 * s * u * m, 0, 0)
			curious(p, "Head", o.look or 0.35)
		end
		p.add("Jaw", -0.06 - 0.06 * max(0, sin(t * 1.7)) - 0.14 * u * m, 0, 0)
		tail(p, { "Tail1", "Tail2" }, o.tail or 0.22, 0.2)
		p.add("Tail1", -(o.stream or 0.3) * u * m, 0, 0)
		p.both("Ear", -0.25 * u * m * (1.3 + s), 0, 0.06 * sin(t * 1.9) + 0.25 * max(0, sin(t * 2.3) - 0.94) * 8 * (1 - m))
		p.tuck("Fore", -0.5, 0.5, -0.2)
		p.tuck("Hind", 0.5, 0.3, 0.4)
		return s
	end
	local function paws(p, h, up, far)
		for _, side in { "L", "R" } do
			p.foot("Fore" .. side, 0, up * h, -far * h, 0.4 * h)
			p.foot("Hind" .. side, 0, 0, -far * 0.5 * h, 0)
		end
	end

	function Style.Pebblit(p)
		beast(p, { flex = 0.06, tail = 0.4, stream = 0, look = 0.55 })
		p.roll += 0.1 * sin(TAU * p.phase) * p.move -- a proud waddle
		if p.attack then -- pulls in its head, spins on its shell
			local a = p.attack
			local w, h = bump(a, 0, 0.2, 0.5), ease(0.25, 0.8, a)
			p.y += bump(a, 0.22, 0.5, 0.82) * 0.55 - 0.2 * w
			p.z -= bump(a, 0.28, 0.5, 0.95) * 0.9
			p.yaw += h * TAU * 2
			p.add("Head", -0.5 * w, 0, 0)
		end
	end

	function Style.Tuskit(p)
		beast(p, { flex = 0.16, tail = 0.5, stream = -0.2 })
		local w, h = strike(p, 0.45, 1.5, 0.2, 0.12)
		p.yaw += w * sin((p.attack or 0) * 50) * 0.05
		p.pitch += -0.12 * w + 0.1 * h
		p.add("Head", -0.35 * w + 0.75 * h, 0, 0) -- scoops up with its tusks
		paws(p, h, 0.25, 0.7)
	end

	function Style.Frosthorn(p)
		beast(p, { flex = 0.3, neck = true, stoop = 0.25, tail = 0.3 })
		local w, h = strike(p, 0.3, 1.4, 0.35)
		p.pitch += 0.4 * w - 0.12 * h
		p.add("Neck", 0.15 * w - 0.75 * h, 0, 0) -- antlers first
		p.add("Head", -0.1 * w - 0.55 * h, 0, 0)
		for _, side in { "L", "R" } do
			p.foot("Fore" .. side, 0, 1.1 * w, -0.4 * w - 0.7 * h, 0)
		end
	end

	function Style.Ironhide(p)
		beast(p, { flex = 0.08, tail = 0.28, stream = 0.1, look = 0.25 })
		p.roll += 0.045 * sin(TAU * p.phase) * p.move
		local w, h = strike(p, 0.55, 1.7, 0.1, 0.15)
		p.pitch += -0.1 * w + 0.1 * h
		p.add("Head", -0.35 * w + 0.5 * h, 0.15 * sin((p.attack or 0) * 24) * h, 0)
		p.add("Tail1", 0.3 * w, 0, 0)
		paws(p, h, 0.2, 0.8)
	end

	function Style.Cerbervex(p)
		local s = beast(p, { flex = 0.28, neck = true, tail = 0.3 })
		local m, u, t, a = p.move, p.run, p.time, p.attack
		for i, side in { "L", "R" } do -- each head has a mind of its own
			p.one("Neck", side, -0.22 * u * m - p.pitch * 0.5 - 0.08 * s * u * m + 0.07 * sin(t * 1.5 + i * 2), 0.18 * sin(t * (0.6 + i * 0.17) + i) * (1 - m), 0)
			p.one("Head", side, 0.16 * u * m - p.pitch * 0.4 + 0.08 * sin(t * 1.9 + i * 1.4), 0, 0.1 * sin(t * 0.8 + i * 2))
			p.one("Jaw", side, -0.1 - 0.14 * max(0, sin(t * 2.2 + i * 2.1)), 0, 0)
		end
		local w, h = strike(p, 0.45, 1.6, 0.45, 0.3)
		p.pitch += 0.12 * w + 0.15 * h
		paws(p, h, 0.7, 0.8)
		if a then -- three bites, one after another
			p.add("Neck", 0.3 * w - 0.4 * h, 0, 0)
			p.add("Jaw", -0.6 * bump(a, 0.1, 0.36, 0.5), 0, 0)
			for i, side in { "L", "R" } do
				local late = i * 0.08
				p.one("Neck", side, 0.25 * w - 0.45 * bump(a, 0.34 + late, 0.47 + late, 0.96), -0.3 * h, 0)
				p.one("Jaw", side, -0.6 * bump(a, 0.12 + late, 0.38 + late, 0.52 + late), 0, 0)
			end
		end
	end

	function Style.Tempestrix(p)
		beast(p, { flex = 0.26, neck = true, stoop = 0.2, tail = 0.28 })
		local m, u, t = p.move, p.run, p.time
		local w, h = strike(p, 0.4, 1.4, 0.8)
		local glide = m * ease(0.4, 0.9, u)
		local open = math.clamp(max(glide * 0.75, p.air, w, h) + 0.08 * (1 + sin(t * 0.8)), 0, 1)
		local beat = sin(t * 9) * max(p.air, h, glide * 0.35)
		p.both("Wing1", 0, -0.85 * (1 - open), -0.35 * (1 - open) + 0.45 * beat + 0.3 * w - 0.5 * h)
		p.both("Wing2", 0, -0.6 * (1 - open), -0.75 * (1 - open) + 0.4 * sin(t * 9 - 0.9) * max(p.air, h, glide * 0.35))
		p.pitch += 0.45 * w - 0.1 * h
		for _, side in { "L", "R" } do -- rises and rakes
			p.foot("Fore" .. side, 0, 1.5 * w + 0.4 * h, -0.5 * w - 1.1 * h, 0)
		end
		p.add("Jaw", -0.5 * w, 0, 0)
	end

	function Style.Nightmane(p)
		beast(p, { flex = 0.28, neck = true, stoop = 0.35, tail = 0.35, stream = 0.1 })
		p.add("Neck", 0, 0, 0.05 * sin(p.time * 1.1))
		local w, h = strike(p, 0.3, 1.5, 0.3)
		p.pitch += 0.7 * w - 0.1 * h -- rears up and comes down on its hooves
		p.y += 0.4 * w
		p.add("Neck", 0.1 * w - 0.35 * h, 0, 0)
		p.add("Head", -0.35 * w, 0, 0)
		p.add("Jaw", -0.5 * w, 0, 0)
		local kick = sin((p.attack or 0) * 40) * 0.3 * w
		p.foot("ForeL", 0, 2.4 * w, -0.4 * w - 0.9 * h + kick, 0)
		p.foot("ForeR", 0, 2.4 * w, -0.4 * w - 0.9 * h - kick, 0)
	end

	function Style.Solarion(p)
		beast(p, { flex = 0.3, neck = true, stoop = 0.3, tail = 0.35 })
		p.add("Halo", 0, 0, p.time * 0.5 % TAU) -- the sun never stops turning
		local w, h = strike(p, 0.5, 1.8, 0.6, 0.3)
		p.pitch += 0.2 * w + 0.12 * h
		paws(p, h, 0.9, 1)
		p.add("Neck", 0.3 * w - 0.35 * h, 0, 0)
		p.add("Jaw", -0.7 * bump(p.attack or 0, 0.08, 0.38, 0.75) * (p.attack and 1 or 0), 0, 0)
	end

	function Style.Hydravorn(p)
		beast(p, { flex = 0.06, tail = 0.3, stream = -0.1, look = 0 })
		p.roll += 0.04 * sin(TAU * p.phase) * p.move
		local t, m, a = p.time, p.move, p.attack
		for i, tag in { "", "BL", "BR", "CL", "CR" } do
			local k = i * 1.7
			-- a strike runs through the heads
			local w, h = 0, 0
			if a then
				local late = (i - 1) * 0.055
				w, h = bump(a, 0, 0.22 + late, 0.36 + late), bump(a, 0.26 + late, 0.38 + late, 0.74 + late)
			end
			p.add("Neck" .. tag, 0.09 * sin(t * 1.1 + k) - 0.08 * m + 0.25 * w - 0.55 * h, 0.12 * sin(t * 0.8 + k), 0.06 * sin(t * 0.9 + k))
			p.add("Crook" .. tag, 0.12 * sin(t * 1.1 + k - 0.9) + 0.25 * w - 0.45 * h, 0.14 * sin(t * 0.8 + k - 0.8), 0)
			p.add("Head" .. tag, -0.16 * sin(t * 1.1 + k - 1.5) + 0.08 * m - 0.4 * w + 0.75 * h, 0.16 * sin(t * 0.7 + k), 0.08 * sin(t * 1.3 + k))
		end
		local w, h = strike(p, 0.3, 0.9)
		p.pitch += 0.15 * w - 0.06 * h
	end

	-- hops -------------------------------------------------------------------

	function Style.Bubblup(p)
		local f, m, u, t = p.phase, p.move, p.run, p.time
		for _, side in { "L", "R" } do
			step(p, "Hind", side, f)
			step(p, "Fore", side, f + 0.22)
		end
		local leap = cos(TAU * (f - 0.5))
		p.y += bounce(p) * max(0, 0.35 + leap * 0.65)
		p.pitch += m * 0.3 * sin(TAU * (f - 0.5)) + 0.08 * m
		curious(p, "Head", 0.4)
		p.add("Head", -p.pitch * 0.6, 0, 0)
		p.add("Belly", 0.14 * sin(t * 5) * (1 - m), 0, 0) -- croaking
		p.y += 0.04 * sin(t * 5) * (1 - m)
		local w, h = strike(p, 0.3, 1.3, 1, 0.3)
		p.pitch += 0.25 * w - 0.2 * h
		p.add("Head", 0.15 * w + 0.1 * h, 0, 0)
		paws(p, h, 0.9, 0.8)
		p.tuck("Fore", -0.3, 0.3, -0.25)
		p.tuck("Hind", 0.6, 0.1, 0.5)
	end

	-- many legs ----------------------------------------------------------------

	local function crawl(p, pairs)
		local f, m, t = p.phase, p.move, p.time
		for i = 1, pairs do
			step(p, "Leg" .. i, "L", f + (i % 2) * 0.5 + i * 0.04)
			step(p, "Leg" .. i, "R", f + ((i + 1) % 2) * 0.5 + i * 0.04)
			p.tuck("Leg" .. i, 0, 0.55, 0.1)
		end
		p.y += bounce(p) * cos(2 * TAU * f) + 0.04 * sin(t * 1.7)
		p.yaw += 0.05 * sin(TAU * f) * m
	end

	function Style.Clawdle(p)
		crawl(p, 3)
		local t, m, a = p.time, p.move, p.attack
		p.roll += 0.06 * sin(TAU * p.phase) * m
		p.both("Eye", 0.12 * sin(t * 1.3), 0.15 * sin(t * 0.9), 0.1 * sin(t * 1.7))
		-- waves its big claw at friends
		local wave = max(0, sin(t * 0.7)) * (1 - m)
		p.one("ArmU", "R", 0.05 * sin(t * 1.5) + 0.25 * wave, 0, 0.35 * wave)
		p.one("ArmD", "R", 0.3 * wave + 0.12 * wave * sin(t * 8), 0, 0)
		p.one("ArmU", "L", 0.06 * sin(t * 1.5 + 1), 0, 0)
		p.both("Claw", 0.12 + 0.16 * max(0, sin(t * 2.4)), 0, 0)
		if a then
			local w, h = strike(p, 0.3, 1.1, 0, 0.1)
			p.both("ArmU", 0.3 * w - 0.1 * h, -0.3 * w + 0.35 * h, 0.4 * w)
			p.both("ArmD", 0.3 * w - 0.2 * h, 0.15 * h, 0)
			p.both("Claw", 0.6 * w - 0.12 * h, 0, 0)
			p.pitch += 0.15 * w
		end
	end

	function Style.Stingrax(p)
		crawl(p, 4)
		local t, m, a = p.time, p.move, p.attack
		for i = 1, 4 do
			p.add("Tail" .. i, 0.04 * sin(t * 1.3 - i * 0.6) + 0.03 * m, 0.07 * sin(t * 0.9 - i * 0.7) - p.turn * 0.08, 0)
		end
		p.add("Sting", 0.1 * sin(t * 2.1), 0, 0)
		p.both("ArmU", 0.06 * sin(t * 1.4), 0.06 * sin(t * 1.1), 0.05 * sin(t * 1.6))
		p.both("Claw", 0, 0.1 + 0.14 * max(0, sin(t * 2.6)), 0)
		curious(p, "Head", 0.2)
		if a then -- holds with its claws, stabs over its head
			local w, h = strike(p, 0.35, 1, 0, 0.12)
			p.pitch += -0.06 * w - 0.06 * h
			p.both("ArmU", 0, -0.3 * w + 0.3 * h, 0)
			p.both("Claw", 0, 0.4 * w - 0.1 * h, 0)
			for i = 1, 4 do
				p.add("Tail" .. i, 0.16 * w - ({ 0.75, 0.55, 0.15, -0.1 })[i] * h, 0, 0)
			end
			p.add("Sting", 0.4 * w + 0.55 * h, 0, 0)
		end
	end

	-- two legs -------------------------------------------------------------------

	local function walker(p, o)
		local f, m, u, t = p.phase, p.move, p.run, p.time
		step(p, "Leg", "L", f)
		step(p, "Leg", "R", f + 0.5)
		local s = sin(TAU * f)
		p.y += -abs(s) * bounce(p) + 0.04 * sin(t * 1.5) * (1 - m)
		p.pitch -= (o.lean or 0.25) * u * m
		p.roll += (o.sway or 0.05) * s * m
		p.yaw += 0.07 * cos(TAU * f) * m
		curious(p, "Head", o.look or 0.4)
		p.add("Head", -p.pitch * 0.8, -0.06 * cos(TAU * f) * m, 0)
		p.add("Jaw", -0.05 - 0.06 * max(0, sin(t * 1.4)), 0, 0)
		local swing = (o.swing or 0.35) * m * (0.6 + 0.5 * u)
		p.one("ArmU", "L", swing * cos(TAU * f) + 0.05 * sin(t * 1.5), 0, 0.03 * sin(t * 1.5))
		p.one("ArmU", "R", -swing * (o.right or 1) * cos(TAU * f) + 0.05 * sin(t * 1.5), 0, 0.03 * sin(t * 1.5))
		p.both("ArmD", 0.1 * m * u + 0.04 * sin(t * 1.5 - 0.7), 0, 0)
		tail(p, { "Tail1", "Tail2" }, 0.25, 0.15)
		p.tuck("Leg", -0.1, 0.5, 0.35)
		p.both("ArmU", 0.3 * p.air, 0, 0.35 * p.air)
		return s
	end

	function Style.Hootlet(p)
		walker(p, { lean = 0.3, sway = 0.16, swing = 0, look = 0.9 })
		local t, m, a = p.time, p.move, p.attack
		p.add("Head", 0, 0, 0.3 * max(0, sin(t * 0.6) - 0.6) * 2 * (1 - m)) -- tilts its head like owls do
		p.both("Ear", 0, 0, 0.1 * sin(t * 2.2))
		local flap = max(m * p.run, p.air)
		p.both("ArmU", 0, 0, 0.1 + 0.05 * sin(t * 2) + flap * (0.7 + 0.6 * sin(t * 22)))
		if a then
			local w, h = strike(p, 0.3, 1.2, 0.7, 0.2)
			p.both("ArmU", 0, 0, (0.9 + 0.5 * sin(a * 60)) * max(w, h))
			p.pitch += 0.2 * w - 0.55 * h
			p.add("Head", 0.1 * w - 0.2 * h, 0, 0)
		end
	end

	function Style.Grimhorn(p)
		walker(p, { lean = 0.4, sway = 0.05, right = 0.25 })
		p.add("Head", -0.12 * p.run * p.move, 0, 0)
		if p.attack then -- the axe goes up and comes down
			local w, h = strike(p, 0.3, 1.2, 0.1)
			p.pitch += 0.25 * w - 0.3 * h
			p.yaw += -0.25 * w + 0.3 * h
			p.one("ArmU", "R", 2 * w - 0.35 * h, 0.1 * h, 0)
			p.one("ArmD", "R", 0.7 * w - 0.25 * h, 0, 0)
			p.one("ArmU", "L", 0.5 * w - 0.4 * h, 0, 0.2 * w)
			p.add("Head", 0.2 * w, 0, 0)
			p.add("Jaw", -0.45 * w, 0, 0)
			p.foot("LegL", 0, 0.1 * h, -0.9 * h, 0)
		end
	end

	function Style.Obsidior(p)
		walker(p, { lean = 0.16, sway = 0.09, swing = 0.3, look = 0.25 })
		if p.attack then -- both fists, straight down
			local w, h = strike(p, 0.2, 1, -0.2)
			p.y += 0.3 * w
			p.pitch += 0.3 * w - 0.4 * h
			p.both("ArmU", 2.3 * w + 0.55 * h, -0.1 * w, 0.15 * w)
			p.both("ArmD", 0.5 * w + 0.2 * h, 0, 0)
			p.foot("LegL", 0, 0, -0.7 * h, 0)
		end
	end

	function Style.Anubrax(p)
		walker(p, { lean = 0.28, sway = 0.03, right = 0.15, swing = 0.3 })
		local t, m, u = p.time, p.move, p.run
		p.add("Neck", 0.1 * u * m + 0.03 * sin(t * 1.3), 0, 0)
		p.both("Ear", -0.2 * u * m, 0, 0.05 * sin(t * 1.7) + 0.3 * max(0, sin(t * 1.9) - 0.95) * 10 * (1 - m))
		p.add("Skirt", -0.25 * u * m + 0.05 * sin(t * 2), 0, 0.06 * sin(TAU * p.phase) * m)
		if p.attack then -- the staff sweeps round, the heart burns
			local w, h = strike(p, 0.35, 1.4, 0.25, 0.15)
			p.yaw += -0.55 * w + 0.65 * h
			p.pitch += 0.1 * w - 0.2 * h
			p.one("ArmU", "R", 0.5 * w + 0.3 * h, -0.5 * w + 0.75 * h, 0.3 * w)
			p.one("ArmD", "R", 0.2 * w - 0.9 * h, 0, 0)
			p.one("ArmU", "L", 0.3 * w + 0.9 * h, 0.2 * h, 0)
			p.add("Jaw", -0.5 * w, 0, 0)
			p.foot("LegL", 0, 0, -0.9 * h, 0)
		end
	end

	function Style.Ragnaroth(p)
		walker(p, { lean = 0.22, sway = 0.05, swing = 0.18 })
		local t, m, u, a = p.time, p.move, p.run, p.attack
		p.both("HandU", 0.08 * sin(t * 1.2 + 1) - 0.15 * m * u, 0, 0.06 * sin(t * 1.2))
		p.both("HandD", 0.08 * sin(t * 1.2), 0, 0)
		p.add("Skirt", -0.12 - 0.45 * u * m + 0.05 * sin(t * 1.9) + 0.05 * sin(t * 9) * m * u, 0, 0.05 * sin(t * 1.1))
		if a then -- one sword, then the other, while the lower hands throw lightning
			local w = bump(a, 0, 0.26, 0.42)
			local right, left = bump(a, 0.28, 0.42, 0.82), bump(a, 0.42, 0.56, 0.97)
			p.y += 0.25 * w
			p.z += 0.3 * w - 1.2 * max(right, left)
			p.pitch += 0.18 * w - 0.25 * max(right, left)
			p.yaw += 0.3 * right - 0.5 * left
			p.one("ArmU", "R", 0.7 * w - 0.5 * right, 0.45 * right, 0.3 * w)
			p.one("ArmD", "R", 0.5 * w - 1.1 * right, 0, 0)
			p.one("ArmU", "L", 0.7 * bump(a, 0, 0.4, 0.55) - 0.5 * left, 0.45 * left, 0.3 * w)
			p.one("ArmD", "L", 0.5 * bump(a, 0, 0.4, 0.55) - 1.1 * left, 0, 0)
			p.both("HandU", -0.4 * w + 0.9 * max(right, left), 0, 0.3 * w)
			p.add("Jaw", -0.4 * w, 0, 0)
			p.foot("LegL", 0, 0, -0.8 * max(right, left), 0)
		end
	end

	-- wings --------------------------------------------------------------------------

	local function flier(p, speed, high, sweep)
		local t, m, u = p.time, p.move, p.run
		local rate = mix(speed, speed * 1.4, m)
		local beat = sin(t * rate)
		p.y += high + 0.14 * sin(t * 1.5) - beat * 0.12
		p.pitch -= sweep * m * (0.4 + 0.6 * u)
		p.roll += p.turn * 0.45 + 0.04 * sin(t * 1.1)
		p.both("Wing1", 0, 0.12 * cos(t * rate), 0.12 + 0.6 * beat)
		p.both("Wing2", 0, 0.08 * cos(t * rate), 0.05 + 0.5 * sin(t * rate - 0.9))
		p.both("Paw", -0.5 * m + 0.1 * sin(t * 2), 0, 0)
		p.y += p.air * 0.3
		return beat
	end

	function Style.Gloombat(p)
		flier(p, 9, 0.8, 0.5)
		local t, m = p.time, p.move
		curious(p, "Head", 0.4)
		p.add("Head", -p.pitch * 0.75, 0, 0.07 * sin(t * 1.1))
		p.both("Ear", -0.2 * m, 0, 0.08 * sin(t * 2.7) + 0.3 * max(0, sin(t * 1.7) - 0.9) * 5)
		local w, h = strike(p, 0.5, 1.5, -0.35)
		p.y += 0.6 * w
		p.pitch += 0.4 * w - 0.35 * h
		p.both("Wing1", 0, 0.5 * h, 0.5 * w - 0.3 * h)
		p.both("Paw", 1.1 * h, 0, 0)
	end

	function Style.Emberwing(p)
		flier(p, 6.5, 1.2, 0.35)
		local t, m = p.time, p.move
		p.add("Neck", -p.pitch * 0.4 + 0.05 * sin(t * 1.4), 0, 0)
		p.add("Head", -p.pitch * 0.4, 0, 0)
		curious(p, "Neck", 0.45)
		p.add("Tail1", 0.1 * sin(t * 2.2) + 0.1 * m, 0.1 * sin(t * 1.3) - p.turn * 0.3, 0.1 * p.turn)
		p.add("Tail2", 0.16 * sin(t * 2.2 - 0.9), 0.16 * sin(t * 1.3 - 0.7) - p.turn * 0.25, 0)
		local w, h = strike(p, 0.6, 1.8, -0.6)
		p.y += 0.9 * w
		p.pitch += 0.55 * w - 0.35 * h -- drops with its claws out
		p.both("Paw", 0.3 * w + 1.3 * h, 0, 0)
		p.both("Wing1", 0, 0.3 * h, 0.55 * w + 0.35 * h)
		p.add("Head", -0.3 * h, 0, 0)
	end

	function Style.Seraphex(p)
		haunt(p, 0.08)
		local t, m, a = p.time, p.move, p.attack
		p.y += 0.35
		for i, wing in { "WingA", "WingB", "WingC" } do
			local lag = (i - 1) * 0.7
			p.both(wing, 0, 0.1 * cos(t * 2.4 - lag) - 0.25 * m * p.run, ({ 0.2, 0.16, 0.1 })[i] * sin(t * 2.4 - lag))
		end
		p.add("Halo", 0, 0, t * 0.6 % TAU)
		p.both("ArmU", 0.05 * sin(t * 1.3), 0, 0.03 * sin(t * 1.1))
		if a then -- folds in, then bursts open
			local w, h = strike(p, 0.3, 0.9, 0.2)
			p.y += 0.5 * w
			p.pitch += -0.1 * w + 0.15 * h
			p.both("WingA", 0, 0.55 * w - 0.3 * h, 0.35 * w - 0.25 * h)
			p.both("WingB", 0, 0.7 * w - 0.35 * h, 0)
			p.both("WingC", 0, 0.6 * w - 0.3 * h, -0.2 * w + 0.35 * h)
			p.both("ArmU", -0.2 * w + 0.9 * h, -0.4 * h, 0.5 * h)
			p.both("ArmD", 0.3 * w, -0.5 * h, 0)
		end
	end

	-- arms in all directions -----------------------------------------------------------

	local function arms(p, count, sway, curl)
		local t, m = p.time, p.move
		for i = 1, count do
			local k = i * 1.1
			local pull = sin(TAU * p.phase + k) * m
			p.add("Ten" .. i, sway * sin(t * 1.4 + k) + 0.12 * pull, sway * 0.8 * sin(t * 0.9 + k * 1.3), sway * cos(t * 1.2 + k))
			p.add("Tip" .. i, curl * sin(t * 1.4 + k - 0.9) + 0.16 * pull, curl * 0.9 * sin(t * 1.1 + k), curl * cos(t * 1.2 + k - 0.9))
		end
	end

	function Style.Thornmaw(p)
		arms(p, 6, 0.06, 0.12)
		local t, m, a = p.time, p.move, p.attack
		p.y += 0.07 * abs(sin(TAU * p.phase)) * m
		p.roll += 0.07 * sin(TAU * p.phase) * m
		-- sways like a snake that smells something
		p.add("Rise", -0.16 * m * (0.5 + p.run) + 0.06 * sin(t * 1.2), 0.1 * sin(t * 0.7) + p.turn * 0.2, 0.09 * sin(t * 0.9))
		p.add("Neck", 0.08 * sin(t * 1.2 - 0.9), 0.12 * sin(t * 0.7 - 0.8), 0.1 * sin(t * 0.9 - 0.9))
		p.add("Head", 0.12 * m + 0.1 + 0.05 * sin(t * 1.7), 0.14 * sin(t * 0.6), 0)
		p.add("Jaw", -0.16 - 0.14 * max(0, sin(t * 1.7)), 0, 0)
		p.both("ArmU", 0.1 * sin(t * 1.3), 0.08 * sin(t), 0.1 * sin(t * 1.1))
		p.both("ArmD", 0.14 * sin(t * 1.3 - 0.8), 0, 0)
		if a then
			local w, h = strike(p, 0.15, 0.6)
			p.add("Rise", 0.35 * w - 0.5 * h, 0, 0)
			p.add("Neck", 0.3 * w - 0.55 * h, 0, 0)
			p.add("Head", 0.2 * w + 0.6 * h, 0, 0)
			p.add("Jaw", -0.85 * bump(a, 0.08, 0.38, 0.52), 0, 0)
			p.both("ArmU", 0.3 * w - 0.2 * h, -0.3 * w + 0.5 * h, 0.35 * w)
		end
		p.y += 0.2 * p.air
	end

	function Style.Krakenox(p)
		arms(p, 8, 0.1, 0.24)
		local t, m, a = p.time, p.move, p.attack
		-- swims through the air in pulses
		local pulse = sin(t * mix(1.6, 5, m))
		p.y += 0.75 + 0.16 * pulse
		p.pitch -= 0.45 * m * p.run + 0.1 * m
		p.roll += p.turn * 0.3 + 0.04 * sin(t * 0.8)
		for i = 1, 8 do -- the arms close behind it at speed
			p.add("Ten" .. i, 0.2 * m * pulse * (i <= 4 and -1 or 1), 0, 0)
		end
		p.add("Head", -p.pitch * 0.35 + 0.05 * sin(t * 1.4), 0.06 * sin(t * 0.7) + p.turn * 0.2, 0.05 * sin(t))
		p.both("Fin", 0, 0.15 * sin(t * 3), 0.25 * sin(t * 3))
		if a then
			local w, h = strike(p, 0.3, 1.2)
			p.y += 0.5 * w - 0.2 * h
			p.pitch += 0.45 * w - 0.25 * h
			for i = 5, 8 do -- the front four whip forward
				local side = i < 7 and 1 or -1
				p.add("Ten" .. i, 0.9 * w + 0.5 * h, 0.25 * side * h, 0)
				p.add("Tip" .. i, 0.6 * w + 0.5 * h, 0, 0)
			end
		end
	end

	function Style.Voidmaw(p)
		arms(p, 8, 0.1, 0.2)
		local t, m, a = p.time, p.move, p.attack
		p.y += 0.7 + 0.2 * sin(t * 1.1)
		p.pitch -= 0.18 * m * (0.5 + p.run)
		p.roll += p.turn * 0.25 + 0.04 * sin(t * 0.7)
		-- the eye looks for you by itself, in jumps
		local where = math.floor(t * 0.7)
		local ease_ = ease(0, 0.16, t * 0.7 - where)
		local function glance(k, size)
			local before, now = sin((where - 1) * k), sin(where * k)
			return mix(before, now, ease_) * size
		end
		p.add("Head", glance(12.9, 0.16) - p.pitch, glance(7.7, 0.38) * (1 - 0.7 * m), 0)
		p.add("Jaw", -0.08 - 0.1 * max(0, sin(t * 1.3)), 0, 0)
		p.add("Halo", 0, 0, t * 0.35 % TAU)
		for i = 1, 6 do
			p.add("Stalk" .. i, 0.12 * sin(t * 1.5 + i), 0.14 * sin(t * 1.1 + i * 2), 0.12 * sin(t * 1.3 + i * 1.6))
		end
		if a then
			local w, h = strike(p, 0.5, 1.5)
			p.y += 0.35 * w
			p.pitch += 0.3 * w - 0.1 * h
			p.add("Jaw", -0.75 * bump(a, 0.05, 0.36, 0.52), 0, 0)
			for i = 1, 6 do
				p.add("Stalk" .. i, 0.25 * w - 0.5 * h, 0, 0)
			end
			for i = 5, 8 do
				p.add("Ten" .. i, 0.5 * w + 0.8 * h, 0, 0)
			end
		end
	end

	function Style.Leviathorn(p)
		-- a wave runs down its whole length, always
		local t, m, u, a = p.time, p.move, p.run, p.attack
		local w0 = t * mix(1.5, 4.5, m)
		p.y += 1 + 0.2 * sin(t * 1.2)
		p.x += 0.15 * sin(w0)
		p.pitch += -0.5 * m * (0.5 + 0.5 * u)
		p.yaw += 0.1 * sin(w0)
		p.roll += p.turn * 0.4
		p.add("Neck", 0.3 * m + 0.06 * sin(t * 1.2), -0.1 * sin(w0), 0)
		p.add("Head", 0.15 * m - 0.05 * sin(t * 1.2), -0.06 * sin(w0), 0)
		curious(p, "Neck", 0.35)
		p.add("Jaw", -0.06 - 0.1 * max(0, sin(t * 1.5)), 0, 0)
		for i = 1, 6 do
			p.add("S" .. i, 0.1 * sin(w0 * 0.8 - i * 0.8) + (i < 3 and 0.18 * m or 0), 0.2 * sin(w0 - i * 0.75) - p.turn * 0.15, 0)
		end
		p.both("Fin", 0, 0.15 * cos(t * 2.6), 0.3 * sin(t * 2.6))
		p.both("Beard", 0.25 * sin(t * 1.9) - 0.3 * m, 0.1 * sin(t * 1.3), 0.15 * sin(t * 1.7))
		if a then -- rears, then dives through
			local w, h = strike(p, 0.6, 1.8)
			p.y += 0.7 * w - 0.4 * h
			p.pitch += 0.35 * w - 0.25 * h
			p.add("Neck", 0.3 * w - 0.05 * h, 0, 0)
			p.add("Head", 0.25 * h, 0, 0)
			p.add("Jaw", -0.8 * bump(a, 0.08, 0.38, 0.55), 0, 0)
			p.both("Fin", 0, 0, 0.5 * w - 0.3 * h)
		end
	end
end
