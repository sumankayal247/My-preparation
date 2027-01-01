-- How every beast moves. Pure maths, no Roblox services, so it can be tested and previewed
-- outside the game. Positions are in the model's own space: feet on y = -1.6, face along -Z.
--
-- pose(name, s) returns { bone = CFrame }, each a change from the sculpted pose. s holds
--   time    seconds, for breathing and other small movements
--   phase   strides taken so far (add distance / (scale * stride(name, run)))
--   move    0 standing .. 1 moving          run    0 walking .. 1 running
--   turn    -1 .. 1, turning right .. left  jump   0 .. 1 through a jump, or nil
--   attack  0 .. 1 through an attack, or nil
local Rigs = require("./Rigs")

local Motion = {}
local sin, cos, pi, abs, max, min, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp
local V, ID = Vector3.new, CFrame.new()
local TAU = pi * 2

local function mix(a, b, t)
	return a + (b - a) * t
end
local function ease(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- rises from a to b, falls back by c
local function bump(x, a, b, c)
	return x < b and ease(a, b, x) or 1 - ease(b, c, x)
end

-- the shortest turn that takes direction a to direction b
local function between(a, b)
	a, b = a.Unit, b.Unit
	local axis, dot = a:Cross(b), a:Dot(b)
	if axis.Magnitude < 1e-5 then
		return ID
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(dot, -1, 1)))
end

-- gait: distance per stride, share of it each foot spends planted, foot lift and body bounce,
-- each as { walking, running }
local GAITS = {
	Sparkit = { stride = { 2.4, 4.6 }, duty = { 0.5, 0.24 }, lift = { 0.28, 0.42 }, bounce = { 0.07, 0.3 } },
	Nibbin = { stride = { 2.2, 4.6 }, duty = { 0.42, 0.22 }, lift = { 0.25, 0.4 }, bounce = { 0.3, 0.55 } },
	Mothkin = { stride = { 4, 6 } },
	Spineback = { stride = { 2.4, 4 }, duty = { 0.62, 0.42 }, lift = { 0.25, 0.4 }, bounce = { 0.03, 0.1 } },
	Voltfang = { stride = { 3.2, 7 }, duty = { 0.56, 0.27 }, lift = { 0.35, 0.65 }, bounce = { 0.06, 0.28 } },
	Shade = { stride = { 5, 8 } },
	Razorclaw = { stride = { 3.2, 6.6 }, duty = { 0.56, 0.3 }, lift = { 0.5, 0.9 }, bounce = { 0.08, 0.24 } },
	Venomire = { stride = { 2.6, 4.4 }, duty = { 0.6, 0.45 }, lift = { 0.5, 0.75 }, bounce = { 0.03, 0.08 } },
	Wraithcoil = { stride = { 3.5, 5.5 } },
	Magmaw = { stride = { 3.6, 6.4 }, duty = { 0.58, 0.32 }, lift = { 0.4, 0.75 }, bounce = { 0.1, 0.32 } },
	Infernyx = { stride = { 3, 5.5 }, duty = { 0.6, 0.45 }, lift = { 0.4, 0.5 }, bounce = { 0.1, 0.1 } },
	Dreadlich = { stride = { 5, 8 } },
}

function Motion.stride(name, run)
	local g = GAITS[name].stride
	return mix(g[1], g[2], run)
end

-- each style fills in p: body offset (x, y, z), body turn (pitch up, yaw left, roll left),
-- joint turns through p.add / p.both, and feet through p.foot
local Style = {}

-- where a planted-then-swung foot is, f being how far through its stride (0 = touches down)
local function step(p, leg, side, f, spread)
	local g, u, m = p.gait, p.run, p.move
	f %= 1
	local duty = mix(g.duty[1], g.duty[2], u)
	local reach = mix(g.stride[1], g.stride[2], u) * duty * (spread or 1)
	local z, y, tip
	if f < duty then
		z, y, tip = mix(-0.5, 0.5, f / duty) * reach, 0, 0
	else
		local t = (f - duty) / (1 - duty)
		z = mix(0.5, -0.5, t - sin(TAU * t) / TAU) * reach
		y = sin(pi * t) * mix(g.lift[1], g.lift[2], u)
		tip = -sin(pi * t) * 0.7 * (1 - t) + sin(pi * t) * 0.25 * t
	end
	p.foot(leg .. side, 0, y * m, z * m, tip * m)
end

local function bounce(p)
	return mix(p.gait.bounce[1], p.gait.bounce[2], p.run) * p.move
end

-- trot that opens into a gallop as it speeds up; flex bends the spine
local function fourLegs(p, front, back, flex)
	local u, m, f = p.run, p.move, p.phase
	step(p, back, "L", f)
	step(p, back, "R", f + mix(0.5, 0.88, u))
	step(p, front, "L", f + mix(0.5, 0.52, u))
	step(p, front, "R", f + mix(1, 0.62, u))
	local stretch = cos(TAU * (f - 0.42))
	local a = bounce(p)
	p.y += mix(-abs(sin(TAU * f)) * a, stretch * a * 0.5 + a * 0.35, u)
	p.pitch += m * u * flex * 0.55 * cos(TAU * (f - 0.2))
	p.add("Chest", m * u * flex * stretch, m * (1 - u) * 0.07 * sin(TAU * f), 0)
	p.roll += m * (1 - u) * 0.03 * sin(TAU * f)
	return stretch
end

-- tail that lags behind the body
local function tail(p, bones, sway, lift)
	for i, bone in bones do
		p.add(bone, lift * (sin(TAU * p.phase - i * 0.9) * 0.6 + 0.2) * p.move, sway * sin(p.time * 1.7 - i * 0.8) * (1 - p.move) + sway * sin(TAU * p.phase - i * 0.9) * p.move * 0.6 - p.turn * 0.25, 0)
	end
end

-- looking around while idle
local function curious(p, bone, amount)
	local t, rest = p.time, 1 - p.move
	p.add(bone, sin(t * 0.9) * 0.05 * rest, (sin(t * 0.53) + sin(t * 1.31)) * 0.5 * amount * rest + p.turn * 0.25, sin(t * 0.7) * 0.05 * rest)
end

function Style.Sparkit(p)
	local s = fourLegs(p, "Fore", "Hind", 0.3)
	local a, t = p.attack, p.time
	curious(p, "Head", 0.4)
	p.add("Head", -p.pitch * 0.8 - 0.15 * p.move * p.run * s, 0, sin(t * 0.8) * 0.13 * (1 - p.move))
	-- ears trail behind the bounce, and flick now and then
	local flick = max(0, sin(t * 2.3) - 0.93) * 8 * (1 - p.move)
	p.both("Ear", -0.2 * p.run * p.move * (1.6 + s) - p.air * p.rise * 0.5, 0, 0.09 * sin(TAU * p.phase * 2) * p.move)
	p.add("EarR", 0, 0, -flick * 0.5)
	tail(p, { "Tail1", "Tail2" }, 0.45, 0.25)
	p.add("Tail1", -0.5 * p.run * p.move, 0, 0)
	if a then -- crouch, wiggle, headbutt
		local w, h = bump(a, 0, 0.25, 0.42), bump(a, 0.34, 0.46, 0.9)
		p.y -= 0.22 * w
		p.z += 0.3 * w - 0.9 * h
		p.yaw += w * sin(a * 60) * 0.12
		p.pitch += -0.15 * w + 0.12 * h
		p.add("Head", 0.25 * w - 0.5 * h, 0, 0)
		p.both("Ear", -0.5 * h, 0, 0)
		p.add("Tail1", 0.5 * w, 0, 0)
	end
	p.tuck("Fore", -0.35, 0.3, -0.25)
	p.tuck("Hind", 0.35, 0.15, 0.25)
end

function Style.Nibbin(p)
	-- sits up to look around; moves in squirrel bounds
	local u, m, f, t, a = p.run, p.move, p.phase, p.time, p.attack
	step(p, "Hind", "L", f)
	step(p, "Hind", "R", f + 0.05)
	local leap = cos(TAU * (f - 0.45))
	p.y += bounce(p) * (0.5 + leap * 0.5)
	p.pitch -= m * mix(0.45, 0.8, u) + m * 0.22 * sin(TAU * (f - 0.1))
	p.z -= 0.15 * m
	p.both("ArmU", m * (0.35 + 0.8 * leap), 0, 0)
	p.both("ArmD", m * (-0.2 + 0.4 * leap), 0, 0)
	curious(p, "Head", 0.6)
	p.add("Head", -p.pitch * 0.85, 0, 0)
	-- nibbling
	local nib = max(0, sin(t * 0.8)) * (1 - m)
	p.both("ArmU", nib * (0.25 + 0.05 * sin(t * 22)), 0, 0)
	p.add("Head", -nib * (0.1 + 0.04 * sin(t * 22)), 0, 0)
	p.both("Ear", -0.25 * m * (1 + leap), 0, 0.05 * sin(t * 1.9))
	for i, bone in { "Tail1", "Tail2", "Tail3" } do
		p.add(bone, (i == 1 and -p.pitch + 0.25 or 0.12) * m + 0.16 * m * sin(TAU * f - i * 0.8) + 0.05 * sin(t * 1.6 - i), 0.12 * sin(t * 1.3 - i * 0.7) - p.turn * 0.15, 0)
	end
	if a then -- spins and swats with its tail
		local w, h = bump(a, 0, 0.22, 0.4), ease(0.28, 0.72, a)
		p.y += bump(a, 0.25, 0.5, 0.78) * 0.7 - 0.2 * w
		p.yaw += h * TAU
		p.z -= bump(a, 0.28, 0.5, 0.95) * 0.6
		p.add("Tail1", -0.7 * bump(a, 0.25, 0.5, 0.8), 0, 0)
		p.add("Tail2", -0.6 * bump(a, 0.25, 0.5, 0.8), 0, 0)
	end
	p.tuck("Hind", 0.3, 0.15, 0.35)
	p.both("ArmU", p.air * 1.1, 0, 0)
end

function Style.Mothkin(p)
	local t, m, a = p.time, p.move, p.attack
	local beat = sin(t * mix(9, 17, m))
	p.y += 0.55 + 0.16 * sin(t * 1.8) + beat * 0.05
	p.x += 0.12 * sin(t * 1.1)
	p.pitch -= 0.35 * m * (0.5 + p.run)
	p.roll += p.turn * 0.4 + 0.05 * sin(t * 1.3)
	p.both("WingA", 0, -0.15 + 0.2 * cos(t * mix(9, 17, m)), 0.2 + 0.75 * beat)
	p.both("WingB", 0, -0.1, 0.1 + 0.55 * sin(t * mix(9, 17, m) - 0.7))
	p.both("Paw", -0.5 * m + 0.2 * sin(t * 2.2), 0, 0.1)
	p.add("Belly", 0.12 * sin(t * 1.8 - 1) - 0.25 * m, 0, 0)
	curious(p, "Head", 0.35)
	p.add("Head", -p.pitch * 0.7, 0, 0.1 * sin(t * 0.9))
	p.both("Horn", -0.15 * m + 0.1 * sin(t * 2.6), 0, 0.12 * sin(t * 2.1))
	if a then -- swoops through in a cloud of glitter
		local w, h = bump(a, 0, 0.28, 0.45), bump(a, 0.35, 0.5, 0.95)
		p.y += 0.7 * w - 0.35 * h
		p.z += 0.4 * w - 1.2 * h
		p.pitch += 0.4 * w - 0.35 * h
		p.both("WingA", 0, 0.7 * h, 0.6 * w)
		p.both("WingB", 0, 0.5 * h, 0.3 * w)
	end
	p.y += p.air * 0.3
end

function Style.Spineback(p)
	-- sprawled legs: the spine snakes from side to side to help each step
	local f, m, u, t, a = p.phase, p.move, p.run, p.time, p.attack
	step(p, "Hind", "L", f)
	step(p, "Fore", "R", f + 0.06)
	step(p, "Hind", "R", f + 0.5)
	step(p, "Fore", "L", f + 0.56)
	local s = sin(TAU * (f + 0.12))
	p.y -= bounce(p) * (0.5 + 0.5 * cos(2 * TAU * f))
	p.yaw += m * 0.12 * s
	p.roll += m * 0.05 * cos(TAU * f)
	p.add("Chest", 0, -m * 0.24 * s, 0)
	p.add("Head", 0, m * 0.1 * s, 0)
	curious(p, "Head", 0.45)
	p.add("Tail1", 0.1 * u * m, -m * 0.4 * sin(TAU * f - 0.4) + 0.2 * sin(t * 1.3) * (1 - m) - p.turn * 0.3, 0)
	p.add("Tail2", 0.1 * u * m, -m * 0.45 * sin(TAU * f - 1.3) + 0.25 * sin(t * 1.3 - 0.8) * (1 - m) - p.turn * 0.3, 0)
	p.add("Jaw", -0.1 * u * m - 0.05 * max(0, sin(t * 1.1)), 0, 0)
	if a then -- whips the tail club right round
		local w, h = bump(a, 0, 0.28, 0.42), bump(a, 0.32, 0.5, 0.95)
		p.y -= 0.12 * w
		p.yaw += -0.5 * w + 1.5 * h
		p.add("Tail1", 0.15 * h, -0.6 * w + 0.8 * h, 0)
		p.add("Tail2", 0.1 * h, -0.6 * w + 0.7 * h, 0)
		p.add("Head", 0.15 * h, -0.5 * h, 0)
		p.add("Jaw", -0.35 * h, 0, 0)
	end
	p.tuck("Fore", -0.2, 0.25, 0.15)
	p.tuck("Hind", 0.25, 0.2, 0.15)
end

function Style.Voltfang(p)
	local s = fourLegs(p, "Fore", "Hind", 0.34)
	local m, u, t, a = p.move, p.run, p.time, p.attack
	-- head low and level when hunting
	p.add("Neck", -0.35 * u * m - p.pitch * 0.5 - 0.1 * s * u * m + 0.05 * sin(TAU * 2 * p.phase) * m * (1 - u), p.turn * 0.2, 0)
	p.add("Head", 0.3 * u * m - p.pitch * 0.4, 0, 0)
	curious(p, "Neck", 0.45)
	p.add("Jaw", -(0.12 + 0.08 * sin(t * 6)) * (0.35 + 0.65 * u * m), 0, 0)
	tail(p, { "Tail1", "Tail2" }, 0.22, 0.2)
	p.add("Tail1", -0.45 * u * m, 0, 0)
	if a then -- pounce and bite
		local w, h = bump(a, 0, 0.27, 0.42), bump(a, 0.33, 0.47, 0.95)
		p.y += -0.35 * w + 0.45 * h
		p.z += 0.45 * w - 1.5 * h
		p.pitch += 0.12 * w + 0.22 * h
		p.add("Neck", 0.3 * w - 0.35 * h, 0, 0)
		p.add("Jaw", -0.55 * bump(a, 0.1, 0.36, 0.48), 0, 0)
		p.foot("ForeL", 0, 0.7 * h, -0.8 * h, 0.4 * h)
		p.foot("ForeR", 0, 0.7 * h, -0.8 * h, 0.4 * h)
		p.foot("HindL", 0, 0, -0.5 * h, 0)
		p.foot("HindR", 0, 0, -0.5 * h, 0)
	end
	p.tuck("Fore", -0.6, 0.55, -0.2)
	p.tuck("Hind", 0.6, 0.3, 0.45)
end

-- hooded things that never touch the ground
local function haunt(p, sway)
	local t, m = p.time, p.move
	p.y += 0.45 + 0.18 * sin(t * 1.5)
	p.pitch -= m * mix(0.16, 0.42, p.run)
	p.roll += p.turn * 0.25 + 0.03 * sin(t * 0.9)
	-- the hem trails behind and flutters
	p.add("Skirt", -m * mix(0.2, 0.5, p.run) + 0.07 * sin(t * 2.1) + m * 0.06 * sin(t * 11), sway * sin(t * 1.2), 0.05 * sin(t * 1.7) - p.turn * 0.2)
	curious(p, "Head", 0.4)
	p.add("Head", -p.pitch * 0.8, 0, 0)
end

function Style.Shade(p)
	haunt(p, 0.15)
	local t, m, a = p.time, p.move, p.attack
	for _, side in { "L", "R" } do
		local k = side == "L" and 0 or 1.4
		p.one("ArmU", side, 0.12 * sin(t * 1.4 + k) - 0.55 * m * p.run, 0, 0.08 * sin(t * 1.1 + k) - 0.15 * m)
		p.one("ArmD", side, 0.18 * sin(t * 1.4 + k - 0.8) - 0.3 * m * p.run, 0, 0)
	end
	if a then -- arms rise, then rake down
		local w, h = bump(a, 0, 0.3, 0.45), bump(a, 0.36, 0.48, 0.92)
		p.y += 0.45 * w
		p.z += 0.3 * w - 1.1 * h
		p.pitch += 0.2 * w - 0.3 * h
		p.both("ArmU", 1.5 * w - 0.5 * h, -0.3 * w + 0.6 * h, 0)
		p.both("ArmD", 0.5 * w - 0.4 * h, 0, 0)
	end
	p.both("ArmU", 0.5 * p.air, 0, 0.4 * p.air)
end

function Style.Dreadlich(p)
	haunt(p, 0.12)
	local t, m, a = p.time, p.move, p.attack
	p.both("ArmU", 0.06 * sin(t * 1.3) - 0.3 * m * p.run, 0, 0.05 * sin(t * 0.9))
	p.both("ArmD", 0.06 * sin(t * 1.3 - 0.9), 0, 0)
	if a then -- scythes cross, one then the other
		local w = bump(a, 0, 0.26, 0.4)
		local right, left = bump(a, 0.28, 0.42, 0.85), bump(a, 0.44, 0.58, 0.98)
		p.y += 0.5 * w
		p.z += 0.3 * w - 1.1 * max(right, left)
		p.pitch += 0.15 * w - 0.22 * max(right, left)
		p.yaw += 0.35 * right - 0.6 * left
		p.one("ArmU", "R", 1.1 * w - 0.55 * right, 0.7 * right, 0.25 * w)
		p.one("ArmU", "L", 1.1 * bump(a, 0, 0.4, 0.55) - 0.55 * left, 0.7 * left, 0.25 * w)
		p.both("ArmD", 0.35 * w, 0, 0)
		p.add("Head", 0.2 * w, 0, 0.15 * sin(a * 30) * w)
	end
	p.both("ArmU", 0.35 * p.air, 0, 0.3 * p.air)
end

function Style.Razorclaw(p)
	local f, m, u, t, a = p.phase, p.move, p.run, p.time, p.attack
	step(p, "Leg", "L", f)
	step(p, "Leg", "R", f + 0.5)
	local s = sin(TAU * f)
	p.y += bounce(p) * (cos(2 * TAU * (f - 0.4)) * 0.5) - 0.12 * m * u
	p.pitch -= 0.28 * u * m
	p.yaw += 0.08 * s * m
	p.roll += 0.04 * cos(TAU * f) * m
	-- the head stays level and steady like a bird's
	p.add("Neck", -p.pitch * 0.3 - 0.12 * u * m + 0.08 * m * cos(2 * TAU * f), -0.05 * s * m, 0)
	p.add("Head", -p.pitch * 0.7 + 0.12 * u * m - 0.08 * m * cos(2 * TAU * f), -0.03 * s * m, 0)
	curious(p, "Neck", 0.5)
	p.add("Jaw", -0.08 - 0.06 * sin(t * 2) - 0.15 * u * m, 0, 0)
	p.add("Tail1", 0.2 * u * m + 0.05 * sin(t * 1.4), -0.16 * s * m + 0.12 * sin(t * 1.1) * (1 - m) - p.turn * 0.3, 0)
	p.add("Tail2", 0.05 * sin(t * 1.4 - 0.8), -0.2 * sin(TAU * f - 0.8) * m + 0.16 * sin(t * 1.1 - 0.7) * (1 - m) - p.turn * 0.3, 0)
	p.both("ArmU", 0.08 * sin(t * 1.6) - 0.25 * u * m, -0.35 * u * m, 0)
	p.one("ArmU", "L", 0.12 * s * m, 0, 0)
	p.one("ArmU", "R", -0.12 * s * m, 0, 0)
	if a then -- leaps in with both scythes
		local w, h = bump(a, 0, 0.27, 0.42), bump(a, 0.34, 0.48, 0.95)
		p.y += -0.3 * w + 0.35 * h
		p.z += 0.4 * w - 1.4 * h
		p.pitch += 0.35 * w - 0.2 * h
		p.both("ArmU", 1.25 * w - 0.7 * h, -0.3 * w + 0.45 * h, 0.3 * w)
		p.both("ArmD", 0.5 * w - 0.35 * h, 0, 0)
		p.add("Neck", 0.2 * w - 0.3 * h, 0, 0)
		p.add("Jaw", -0.5 * bump(a, 0.15, 0.4, 0.7), 0, 0)
		p.foot("LegL", 0, 0, -0.75 * h, 0)
	end
	p.tuck("Leg", -0.15, 0.6, 0.45)
	p.both("ArmU", 0.5 * p.air, 0, 0.3 * p.air)
end

function Style.Venomire(p)
	-- two sets of four legs take turns
	local f, m, t, a = p.phase, p.move, p.time, p.attack
	for i = 1, 4 do
		step(p, "Leg" .. i, "L", f + (i % 2) * 0.5 + i * 0.03)
		step(p, "Leg" .. i, "R", f + ((i + 1) % 2) * 0.5 + i * 0.03)
	end
	p.y += bounce(p) * cos(2 * TAU * f) + 0.05 * sin(t * 1.6)
	p.yaw += 0.04 * sin(TAU * f) * m
	p.roll += 0.03 * sin(TAU * f) * m
	p.add("Belly", 0.06 * sin(t * 1.6 - 0.8) + 0.05 * cos(2 * TAU * f) * m, -0.06 * sin(TAU * f - 0.6) * m - p.turn * 0.15, 0)
	curious(p, "Head", 0.25)
	p.both("Fang", 0.12 * sin(t * 4), 0, 0.14 * max(0, sin(t * 2.7)))
	-- one leg taps the ground while it waits
	p.foot("Leg1R", 0, max(0, sin(t * 7)) * 0.35 * max(0, sin(t * 0.6)) * (1 - m), 0, 0)
	if a then -- rears up, then stabs with the front legs
		local w, h = bump(a, 0, 0.3, 0.46), bump(a, 0.36, 0.48, 0.92)
		p.y += 0.35 * w - 0.2 * h
		p.z += 0.4 * w - 0.9 * h
		p.pitch += 0.5 * w - 0.2 * h
		for _, side in { "L", "R" } do
			p.foot("Leg1" .. side, 0, 2.3 * w, -0.2 * w - 0.8 * h, 0)
			p.foot("Leg2" .. side, 0, 1.1 * w, -0.5 * w - 0.7 * h, 0)
		end
		p.both("Fang", 0.6 * w - 0.3 * h, 0, 0.35 * w)
	end
	for i = 1, 4 do
		p.tuck("Leg" .. i, 0, 0.7, 0.1)
	end
end

function Style.Wraithcoil(p)
	-- the coils pull and push while the raised body counters them
	local f, m, u, t, a = p.phase, p.move, p.run, p.time, p.attack
	local s, c = sin(TAU * f), cos(TAU * f)
	p.yaw += m * 0.3 * s + 0.05 * sin(t * 0.8)
	p.x += m * 0.22 * c
	p.y += m * 0.05 * (1 + cos(2 * TAU * f))
	p.roll += m * 0.05 * c
	p.add("Tip", 0, 0.3 * sin(t * 2.4) * (1 - m) + 0.35 * m * sin(TAU * f - 1), 0)
	p.add("Rise", -m * mix(0.2, 0.42, u) + 0.04 * sin(t * 1.4), -m * 0.22 * s + 0.1 * sin(t * 0.9) * (1 - m) + p.turn * 0.15, 0.1 * sin(t * 0.9 - 0.5) * (1 - m) + 0.1 * c * m)
	p.add("Hood", 0.05 * sin(t * 1.4 - 0.6) + m * 0.1, -m * 0.12 * s + p.turn * 0.15, 0.09 * sin(t * 0.9 - 1.1) * (1 - m))
	p.add("Head", m * mix(0.12, 0.3, u) - 0.05 * sin(t * 1.4 - 0.6), 0.04 * sin(t * 0.9), 0)
	p.add("Jaw", -0.06 - 0.12 * max(0, sin(t * 1.9)), 0, 0)
	if a then -- draws back, strikes long
		local w, h = bump(a, 0, 0.32, 0.44), bump(a, 0.36, 0.46, 0.92)
		p.z += 0.25 * w - 0.7 * h
		p.add("Rise", 0.4 * w - 0.75 * h, 0, 0)
		p.add("Hood", 0.35 * w - 0.45 * h, 0, 0)
		p.add("Head", -0.55 * w + 1.0 * h, 0, 0)
		p.add("Jaw", -0.7 * bump(a, 0.18, 0.42, 0.62), 0, 0)
	end
	p.add("Rise", 0.25 * p.air * p.rise, 0, 0)
end

function Style.Magmaw(p)
	-- knuckle walk; bounds on its fists at speed
	local f, m, u, t, a = p.phase, p.move, p.run, p.time, p.attack
	step(p, "Leg", "L", f, 0.75)
	step(p, "Leg", "R", f + mix(0.5, 0.9, u), 0.75)
	step(p, "Arm", "L", f + mix(0.55, 0.5, u))
	step(p, "Arm", "R", f + mix(1.05, 0.58, u))
	local s = cos(TAU * (f - 0.42))
	p.y += mix(-abs(sin(TAU * f)) * bounce(p), s * bounce(p) * 0.6, u)
	p.pitch += m * u * 0.2 * cos(TAU * (f - 0.2)) - 0.08 * u * m
	p.roll += m * (1 - u) * 0.07 * sin(TAU * f)
	p.yaw += m * (1 - u) * 0.07 * cos(TAU * f)
	p.y += 0.05 * sin(t * 1.5) * (1 - m)
	curious(p, "Head", 0.4)
	p.add("Head", -p.pitch * 0.8, -m * (1 - u) * 0.07 * cos(TAU * f), 0)
	p.add("Jaw", -0.05 - 0.05 * sin(t * 1.5) - 0.12 * u * m, 0, 0)
	if a then -- rises, both fists overhead, slams the ground
		local w, h = bump(a, 0, 0.36, 0.5), bump(a, 0.4, 0.5, 0.92)
		p.y += 0.45 * w - 0.25 * h
		p.z += 0.2 * w - 0.6 * h
		p.pitch += 0.55 * w - 0.22 * h
		for _, side in { "L", "R" } do
			local k = side == "L" and 1 or -1
			p.foot("Arm" .. side, k * 0.9 * w + k * 0.5 * h, 5 * w, -0.9 * w - 1.1 * h, 0)
		end
		p.add("Head", 0.2 * w, 0, 0)
		p.add("Jaw", -0.45 * bump(a, 0.05, 0.36, 0.8), 0, 0)
	end
	p.tuck("Arm", -0.7, 0.7, -0.3)
	p.tuck("Leg", 0.4, 0.3, 0.3)
end

-- the wing folds along its middle finger, so the skin never tears
local FINGER = V(1.0, -2.5, 0.9).Unit
function Style.Infernyx(p)
	-- stomps on two legs; at speed it takes off and flies low
	local f, m, u, t, a = p.phase, p.move, p.run, p.time, p.attack
	local fly = m * ease(0.35, 0.8, u)
	local beat = t * 9
	step(p, "Leg", "L", f)
	step(p, "Leg", "R", f + 0.5)
	p.y += -abs(sin(TAU * f)) * bounce(p) * (1 - fly) + fly * (0.9 - 0.18 * sin(beat))
	p.pitch += -0.75 * fly - 0.1 * m
	p.roll += 0.07 * sin(TAU * f) * m * (1 - fly) + p.turn * 0.35 * fly
	p.yaw += 0.06 * cos(TAU * f) * m * (1 - fly)
	p.air = max(p.air, fly)
	p.add("Neck", -p.pitch * 0.35 + 0.05 * sin(t * 1.4), 0, 0)
	p.add("Head", -p.pitch * 0.55 - 0.04 * sin(t * 1.4), 0, 0)
	curious(p, "Neck", 0.4)
	p.add("Jaw", -0.05 - 0.07 * max(0, sin(t * 1.3)), 0, 0)
	p.add("Tail1", 0.35 * fly + 0.05 * sin(t * 1.2), 0.2 * sin(t * 1.2) - 0.15 * sin(TAU * f) * m - p.turn * 0.3, 0)
	p.add("Tail2", 0.1 * fly, 0.28 * sin(t * 1.2 - 0.9) - p.turn * 0.3, 0)
	p.both("ArmU", 0.1 * sin(t * 1.4) - 0.7 * fly, 0, 0)
	p.both("ArmD", 0.35 * fly, 0, 0)
	-- wings: folded at rest, spread in the air or to attack
	local w, h = 0, 0
	if a then
		w, h = bump(a, 0, 0.32, 0.5), bump(a, 0.36, 0.48, 0.95)
	end
	local open = clamp(max(fly, p.air, w, h) + 0.12 * (1 + sin(t * 0.7)) * 0.5, 0, 1)
	local flap = max(fly, p.air) * 0.6
	p.both("Wing1", 0, -0.75 * (1 - open), -0.1 * (1 - open) + flap * sin(beat) + 0.35 * w - 0.4 * h)
	p.fold("Wing2", FINGER, 1.15 * (1 - open) - flap * 0.5 * sin(beat - 0.9))
	if a then -- rears back and breathes fire
		p.y += 0.3 * w
		p.z += 0.4 * w - 0.7 * h
		p.pitch += 0.28 * w - 0.25 * h
		p.add("Neck", 0.4 * w - 0.55 * h, 0, 0)
		p.add("Head", -0.35 * w + 0.35 * h, 0.12 * sin(a * 40) * h, 0)
		p.add("Jaw", -0.6 * bump(a, 0.2, 0.42, 0.95), 0, 0)
	end
	p.tuck("Leg", 0.55, 0.35, 0.5)
end

require("./Herd")(Style, GAITS, { mix = mix, ease = ease, bump = bump, step = step, bounce = bounce, fourLegs = fourLegs, tail = tail, curious = curious, haunt = haunt })

-- height above the ground during a jump, for a jump of this height
function Motion.jumpHeight(t, height)
	local k = clamp((t - 0.14) / 0.7, 0, 1)
	return 4 * k * (1 - k) * height
end

local parsed = {}
local function rigOf(name)
	local rig = parsed[name]
	if not rig then
		rig = { bones = {}, legs = {}, solved = {} }
		for _, b in Rigs[name].bones do
			table.insert(rig.bones, { name = b[1], parent = b[2], joint = b[3], to = CFrame.new(b[3]), from = CFrame.new(-b[3]), side = b[1]:sub(-1) })
		end
		for _, l in Rigs[name].legs do
			local parent
			for _, b in rig.bones do
				if b.name == l[1] .. "U" .. l[2] then
					parent = b.parent
				end
			end
			local key = l[1] .. l[2]
			table.insert(rig.legs, { key = key, name = l[1], parent = parent, hip = l[3], knee = l[4], foot = l[5], upper = l[1] .. "U" .. l[2], lower = l[1] .. "D" .. l[2], toe = l[6] and l[1] .. "F" .. l[2] or nil })
			for _, part in { "U", "D", "F" } do
				rig.solved[l[1] .. part .. l[2]] = true
			end
		end
		parsed[name] = rig
	end
	return rig
end

function Motion.pose(name, s)
	local rig = rigOf(name)
	local turns, feet, tucks = {}, {}, {}
	local j = s.jump
	local p = {
		gait = GAITS[name], time = s.time, phase = s.phase or 0, move = s.move or 0, run = s.run or 0, turn = s.turn or 0, attack = s.attack,
		x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0,
		air = j and ease(0.12, 0.26, j) * (1 - ease(0.76, 0.86, j)) or 0, -- how much it is off the ground
		rise = j and cos(pi * clamp((j - 0.14) / 0.7, 0, 1)) or 0, -- 1 going up, -1 coming down
	}
	local squash = j and bump(j, 0, 0.09, 0.2) + bump(j, 0.8, 0.88, 1) or 0
	function p.add(bone, x, y, z)
		local r = turns[bone]
		if r then
			r[1] += x
			r[2] += y
			r[3] += z
		else
			turns[bone] = { x, y, z }
		end
	end
	-- turns are written for the right side and mirrored for the left
	function p.one(bone, side, x, y, z)
		local k = side == "R" and 1 or -1
		p.add(bone .. side, x, y * k, z * k)
	end
	function p.both(bone, x, y, z)
		p.add(bone .. "R", x, y, z)
		p.add(bone .. "L", x, -y, -z)
	end
	local folds = {}
	function p.fold(bone, axis, angle)
		folds[bone .. "R"] = CFrame.fromAxisAngle(axis, angle)
		folds[bone .. "L"] = CFrame.fromAxisAngle(V(-axis.X, axis.Y, axis.Z), -angle)
	end
	function p.foot(leg, x, y, z, tip)
		local o = feet[leg]
		if o then
			o[1] += x
			o[2] += y
			o[3] += z
			o[4] += tip
		else
			feet[leg] = { x, y, z, tip }
		end
	end
	-- where feet go while jumping: z going up, y pulled in, z added coming down
	function p.tuck(leg, z, y, back)
		tucks[leg] = { z, y, back }
	end

	Style[name](p)
	p.y += -squash * 0.3 + sin(p.time * 2.1) * 0.025 * (1 - p.move)
	p.pitch += p.air * p.rise * 0.28

	local world = {}
	for i, b in rig.bones do
		if i == 1 then
			world[b.name] = CFrame.new(b.joint + V(p.x, p.y, p.z)) * CFrame.Angles(0, p.yaw, 0) * CFrame.Angles(p.pitch, 0, p.roll) * b.from
		elseif not rig.solved[b.name] then
			local r, fold = turns[b.name], folds[b.name]
			local cf = world[b.parent]
			if r or fold then
				cf = cf * b.to
				if r then
					cf = cf * CFrame.Angles(0, r[2], 0) * CFrame.Angles(r[1], 0, r[3])
				end
				if fold then
					cf = cf * fold
				end
				cf = cf * b.from
			end
			world[b.name] = cf
		end
	end

	-- legs: put the foot where it belongs, then bend the knee to match
	for _, leg in rig.legs do
		local base = world[leg.parent]
		local o, k = feet[leg.key], tucks[leg.name]
		local target = leg.foot + (o and V(o[1], o[2], o[3]) or V(0, 0, 0))
		if p.air > 0 and k then
			local hung = base * (leg.foot + V(0, k[2], mix(k[3], k[1], p.rise * 0.5 + 0.5)))
			target = target:Lerp(hung, p.air)
		end
		local hip = base * leg.hip
		local thigh, shin = leg.knee - leg.hip, leg.foot - leg.knee
		local a, b = thigh.Magnitude, shin.Magnitude
		local line = target - hip
		local reach = clamp(line.Magnitude, abs(a - b) + 0.02, (a + b) * 0.998)
		local along = line.Unit
		local rest = (leg.foot - leg.hip).Unit
		local pole = base.Rotation * (thigh - rest * thigh:Dot(rest))
		pole = pole - along * pole:Dot(along)
		pole = pole.Magnitude > 1e-4 and pole.Unit or V(0, 0, -1)
		local x = (a * a - b * b + reach * reach) / (2 * reach)
		local knee = hip + along * x + pole * math.sqrt(max(0, a * a - x * x))
		local ankle = hip + along * reach
		local r1 = between(base.Rotation * thigh, knee - hip) * base.Rotation
		local r2 = between(r1 * shin, ankle - knee) * r1
		world[leg.upper] = CFrame.new(hip) * r1 * CFrame.new(-leg.hip)
		world[leg.lower] = CFrame.new(knee) * r2 * CFrame.new(-leg.knee)
		if leg.toe then
			-- soles stay flat on the ground and droop in the air
			local flat = CFrame.Angles(0, p.yaw, 0) * CFrame.Angles((o and o[4] or 0) - p.air * 0.6, 0, 0)
			world[leg.toe] = CFrame.new(ankle) * flat * CFrame.new(-leg.foot)
		end
	end
	return world
end

return Motion
