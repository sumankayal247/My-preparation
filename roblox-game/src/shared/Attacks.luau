-- The shapes a boss can strike with, and who they hit. Pure numbers, no Roblox services.
--
-- every shape: { shape, x, z, delay, damage, look } plus
--   circle  radius                          donut  inner, radius: safe close by and far away
--   line    angle, length, half             cone   angle, spread (half of it), length
--   wave    radius, speed: rolls outward    pull   radius, speed: rolls inward; jump over both
--   beam    angle, length, half, spin, sweep: turns for `sweep` seconds; jump over it unless `high`
--   stay    seconds a circle or line goes on hurting
-- an angle points along (sin, cos) on the ground
local Attacks = {}
local sin, cos, abs, max, min, sqrt, pi = math.sin, math.cos, math.abs, math.max, math.min, math.sqrt, math.pi

Attacks.JUMP = 4.6 -- a player's middle is this far up only while jumping
Attacks.TALL = 10 -- and above this nothing on the ground reaches them

-- seconds after which a shape can't hurt any more
function Attacks.ends(a)
	return a.delay + (a.stay or a.sweep or a.speed and a.radius / a.speed or 0)
end

-- did it hit someone at x, z (up above the ground) between two moments after its warning began?
function Attacks.struck(a, from, to, x, z, up)
	if to <= a.delay or from > Attacks.ends(a) or up > Attacks.TALL then
		return false
	end
	local moving = a.stay or a.sweep or a.speed
	if not moving and from > a.delay then
		return false -- it struck once, and that has passed
	end
	local dx, dz = x - a.x, z - a.z
	local far = sqrt(dx * dx + dz * dz)
	local t0, t1 = max(from - a.delay, 0), to - a.delay
	if a.shape == "circle" then
		return far <= a.radius
	elseif a.shape == "donut" then
		return far >= a.inner and far <= a.radius
	elseif a.shape == "wave" then
		return up < Attacks.JUMP and far <= a.radius and far >= a.speed * t0 - 1 and far <= a.speed * t1 + 1
	elseif a.shape == "pull" then
		return up < Attacks.JUMP and far <= a.radius + 1 and far <= a.radius - a.speed * t0 + 1 and far >= a.radius - a.speed * t1 - 1
	elseif a.shape == "line" then
		local along, across = dx * sin(a.angle) + dz * cos(a.angle), abs(dx * cos(a.angle) - dz * sin(a.angle))
		return across <= a.half and along >= -1 and along <= a.length
	end
	if far > a.length then
		return false
	end
	local way = math.atan2(dx, dz)
	if a.shape == "cone" then
		return abs((way - a.angle + pi) % (2 * pi) - pi) <= a.spread or far < 2
	end
	if not a.high and up >= Attacks.JUMP then
		return false
	end
	local first, last = a.angle + a.spin * t0, a.angle + a.spin * min(t1, a.sweep)
	local middle, half = (first + last) / 2, abs(last - first) / 2
	return abs((way - middle + pi) % (2 * pi) - pi) <= half + math.atan2(a.half, max(far, 1))
end

return Attacks
