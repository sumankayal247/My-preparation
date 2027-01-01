-- How every special move looks: signatures put together from a few cheap shapes. Shapes are
-- moved by one stepper and removed by themselves; nothing here changes the rules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Combat = require(Shared.Combat)
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local play = require(script.Parent.Sounds)

local Moves = { shake = 0, flash = nil }
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local T = Config.Textures
local HIT = Combat.SPECIAL_AT

-- the stepper ------------------------------------------------------------

local live = {}
local MOST = 260 -- shapes at once; past this, new ones are skipped to protect phones

local function animate(item, seconds, step, delay)
	if #live >= MOST then
		item:Destroy()
		return
	end
	table.insert(live, { item = item, t = -(delay or 0), seconds = seconds, step = step })
	step(item, 0)
end

function Moves.step(dt)
	for i = #live, 1, -1 do
		local l = live[i]
		l.t += dt
		if l.t >= l.seconds or not l.item.Parent then
			l.item:Destroy()
			live[i] = live[#live]
			live[#live] = nil
		elseif l.t > 0 then
			l.step(l.item, l.t / l.seconds)
		end
	end
	Moves.shake = math.max(0, Moves.shake - dt * 2.4)
end
function Moves.count()
	return #live
end

local function shape(size, cf, color, options)
	options = options or {}
	options.solid, options.shadow, options.name = false, false, "Fx"
	options.material = options.material or "Neon"
	return Build.part(workspace, size, cf, color, options)
end
local function ground(p, up)
	return Vector3.new(p.X, math.max(Zones.height(p.X, p.Z), 0) + (up or 0), p.Z)
end
local function out(x) -- fast, then settling
	return 1 - (1 - x) ^ 3
end

-- the shapes -------------------------------------------------------------

-- a burst of particles; options: texture, size, speed, life, spread, up, light, drag, dir
function Moves.puff(position, color, count, options)
	local o = options or {}
	if #live >= MOST then
		return
	end
	local holder = shape(Vector3.new(1, 1, 1) * (o.area or 1), CFrame.new(position), WHITE, { transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = o.texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = typeof(color) == "ColorSequence" and color or ColorSequence.new(color)
	e.LightEmission = o.light or 1
	e.Rate = 0
	e.Lifetime = NumberRange.new((o.life or 0.8) * 0.6, o.life or 0.8)
	e.Speed = NumberRange.new((o.speed or 18) * 0.4, o.speed or 18)
	e.Drag = o.drag or 3
	e.Acceleration = Vector3.new(0, o.up or 0, 0)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.EmissionDirection = Enum.NormalId.Top
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	local size = o.size or 0.6
	e.Size = NumberSequence.new(size, o.grow and size * o.grow or 0)
	e.Transparency = NumberSequence.new(o.thin or 0, 1)
	e.Parent = holder
	e:Emit(count)
	animate(holder, (o.life or 0.8) + 0.1, function() end)
end
local puff = Moves.puff

-- a flat picture that spreads over the ground
function Moves.mark(position, texture, color, from, to, seconds, delay)
	local p = shape(Vector3.new(from, 0.1, from), CFrame.new(ground(position, 0.35)) * CFrame.Angles(0, math.random() * 6, 0), color, { transparency = 1, material = "SmoothPlastic" })
	local d = Instance.new("Decal")
	d.Texture = texture
	d.Color3 = color
	d.Face = Enum.NormalId.Top
	d.Transparency = 1
	d.Parent = p
	animate(p, seconds, function(_, x)
		local w = from + (to - from) * out(x)
		p.Size = Vector3.new(w, 0.1, w)
		d.Transparency = x == 0 and 1 or x ^ 2
	end, delay)
end

-- a wall of light rolling outward
function Moves.ring(position, color, radius, seconds, height, delay, steady)
	local n = radius > 12 and 24 or 18
	local center = ground(position)
	for i = 1, n do
		local a = CFrame.new(center) * CFrame.Angles(0, i / n * math.pi * 2, 0)
		local p = shape(Vector3.new(1, 0.1, 0.4), a, color, { transparency = 1 })
		animate(p, seconds, function(_, x)
			local r = radius * (steady and x or out(x))
			local h = (height or 1.6) * 0.6 * (steady and 1 - x ^ 4 or 1 - x) + 0.05
			p.Size = Vector3.new(r * 2 * math.tan(math.pi / n) + 0.05, h, 0.25)
			p.CFrame = a * CFrame.new(0, h / 2, -r)
			p.Transparency = x == 0 and 1 or (steady and 0.2 or 0.4) + x * 0.6
		end, delay)
	end
	Moves.mark(position, T.Ripple, color, radius * 0.4, radius * 2.3, seconds * 1.2, delay)
end

function Moves.bolt(from, to, color, thick, delay, seconds)
	local steps = math.clamp(math.floor((to - from).Magnitude / 4), 3, 8)
	local a = from
	for i = 1, steps do
		local b = i == steps and to or from:Lerp(to, i / steps) + Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 0.4, math.random() - 0.5) * (to - from).Magnitude * 0.16
		local length = (b - a).Magnitude
		local p = shape(Vector3.new(thick, thick, length + thick * 0.5), CFrame.lookAt((a + b) / 2, b), color, { transparency = 1 })
		animate(p, seconds or 0.26, function(_, x)
			p.Transparency = x == 0 and 1 or (x > 0.35 and x < 0.5) and 0.7 or x ^ 2 * 0.9
			p.Size = Vector3.new(thick * (1 - x * 0.7), thick * (1 - x * 0.7), length + thick * 0.5)
		end, delay)
		a = b
	end
end

local thorn = Shared:FindFirstChild("Meshes") and Shared.Meshes:FindFirstChild("Thorn")
thorn = thorn and thorn:FindFirstChildWhichIsA("BasePart")

-- spikes that shoot up in a circle, then sink back
function Moves.spikes(position, color, radius, count, height, material, delay)
	for i = 1, count do
		local a = i / count * math.pi * 2 + math.random() * 0.4
		local r = radius * (0.25 + 0.75 * math.random())
		local h = height * (0.55 + math.random() * 0.6)
		local base = CFrame.new(ground(position + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))) * CFrame.Angles(0, -a - math.pi / 2, 0) * CFrame.Angles(0.35 * r / radius, 0, 0)
		local size = thorn and thorn.Size * Vector3.new(h * 1.5, h, h * 1.5) or Vector3.new(h * 0.2, h, h * 0.2)
		local p = thorn and thorn:Clone() or shape(size, base, color)
		p.Name, p.Size, p.Color, p.Material, p.CastShadow = "Fx", size, color:Lerp(WHITE, math.random() * 0.2), Enum.Material[material or "Neon"], false
		p.Parent = workspace
		animate(p, 0.75, function(_, x)
			local up = x < 0.18 and x / 0.18 or x < 0.6 and 1 or 1 - (x - 0.6) / 0.4
			p.CFrame = base * CFrame.new(0, h * (up - 0.62), 0)
		end, (delay or 0) + math.random() * 0.12)
	end
end

-- a crescent that sweeps past; angle tilts it
function Moves.slash(position, look, color, width, angle, delay)
	local cf = CFrame.lookAt(position, position + look) * CFrame.Angles(0, 0, angle)
	local holder = shape(Vector3.new(0.2, 0.2, 0.2), cf, color, { transparency = 1 })
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame = CFrame.new(-width / 2, 0, 0) * CFrame.Angles(0, math.pi / 2.6, 0)
	b.CFrame = CFrame.new(width / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2.6, 0)
	a.Parent, b.Parent = holder, holder
	local beams = {}
	for i, c in { color, WHITE } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.CurveSize0, beam.CurveSize1 = width * 0.55, -width * 0.55
		beam.Segments = 14
		beam.FaceCamera = true
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(c)
		beam.Width0, beam.Width1 = 0, 0
		beam.Enabled = false
		beam.Parent = holder
		beams[i] = beam
	end
	animate(holder, 0.36, function(_, x)
		for i, beam in beams do
			beam.Enabled = x > 0
			local w = width * (i == 1 and 0.27 or 0.09) * math.sin(math.pi * math.min(x * 1.25 + 0.15, 1))
			-- the thick end runs along the arc, so the eye reads a swing
			beam.Width0, beam.Width1 = w * (1 - x), w * x
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.clamp(x * 1.6 - 0.2, 0, 1)), NumberSequenceKeypoint.new(0.5, math.clamp(x - 0.2, 0, 1)), NumberSequenceKeypoint.new(1, math.clamp(0.6 - x, 0, 1)) })
		end
		holder.CFrame = cf * CFrame.Angles(0, (0.5 - x) * 1.1, 0) * CFrame.new(0, 0, -x * 1.5)
	end, delay)
end

-- something thrown in an arc; land runs when it arrives
function Moves.throw(from, to, color, size, seconds, high, delay, shapeName, land)
	local p = shape(Vector3.new(size, size, size), CFrame.new(from), color, { shape = shapeName or "Ball", transparency = 1 })
	local trail = Instance.new("Trail")
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, size * 0.4, 0), Vector3.new(0, -size * 0.4, 0)
	a.Parent, b.Parent = p, p
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(color)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime = 0.25
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Parent = p
	local done = false
	animate(p, seconds, function(_, x)
		p.Transparency = x == 0 and 1 or 0
		p.CFrame = CFrame.new(from:Lerp(to, x) + Vector3.new(0, high * 4 * x * (1 - x), 0)) * CFrame.Angles(x * 9, x * 7, 0)
		if land and not done and x > 0.9 then
			done = true
			land(to)
		end
	end, delay)
end

function Moves.light(position, color, range, seconds, delay)
	local p = shape(Vector3.new(0.2, 0.2, 0.2), CFrame.new(position), color, { transparency = 1 })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, 0
	l.Parent = p
	animate(p, seconds, function(_, x)
		l.Brightness = x == 0 and 0 or 7 * (1 - x) ^ 2
	end, delay)
end

-- a spinning funnel
function Moves.whirl(position, color, radius, height, seconds, delay)
	local base = ground(position)
	for i = 1, 14 do
		local up = i / 14
		local p = shape(Vector3.new(2.6, 0.35, 0.35), CFrame.new(base), color:Lerp(WHITE, math.random() * 0.5), { transparency = 1 })
		animate(p, seconds, function(_, x)
			local r = radius * (0.45 + 0.55 * up) * math.sin(math.pi * math.min(x + 0.12, 1)) ^ 0.5
			p.CFrame = CFrame.new(base) * CFrame.Angles(0, x * 13 + i * 2.4, 0) * CFrame.new(0, up * height * out(math.min(x * 2, 1)) + 0.3, -r) * CFrame.Angles(0, 0, 0.25)
			p.Transparency = x == 0 and 1 or 0.2 + 0.8 * x ^ 3
		end, delay)
	end
end

local function later(seconds, f, ...)
	task.delay(seconds, f, ...)
end

-- the first twelve signatures (the others are in Signatures.luau): from is the beast's mouth, to the ground under its target ----------

local R = Combat.SPECIAL_RADIUS
local Cast = {}

function Cast.Sparkit(from, to, c, k)
	local a = from
	for i = 1, 3 + k do
		local b = ground(to + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.5, 1.5)
		Moves.bolt(a, b, i % 2 == 0 and WHITE or c, 0.4, HIT - 0.12 + i * 0.05)
		a = b
	end
	later(HIT, function()
		puff(to + Vector3.new(0, 2, 0), c, 26, { size = 0.7, speed = 30 })
		Moves.ring(to, c, R * 0.7, 0.4, 1)
	end)
end

function Cast.Mothkin(_, to, c, k)
	puff(to + Vector3.new(0, 9, 0), c, 40 + k * 6, { area = R * 1.6, size = 0.5, speed = 5, life = 1.6, up = -9 })
	puff(to + Vector3.new(0, 7, 0), rgb(255, 235, 255), 16, { texture = T.Flake, area = R * 1.4, size = 1, speed = 4, life = 1.5, up = -7 })
	Moves.mark(to, T.Ripple, c, 4, R * 2.3, 1.1, HIT - 0.1)
	later(HIT, function()
		Moves.ring(to, c, R, 0.7, 0.8)
	end)
end

function Cast.Nibbin(from, to, c, k)
	for i = 1, 6 + k do
		local spot = ground(to + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.5, 0.4)
		Moves.throw(from, spot, rgb(170, 105, 50), 1, HIT - 0.05, 8, i * 0.05, "Ball", function(p)
			puff(p, c, 5, { size = 0.6, speed = 14 })
			puff(p, rgb(140, 110, 70), 3, { texture = T.Puff, size = 1.4, grow = 2, speed = 6, light = 0, thin = 0.4 })
		end)
	end
	later(HIT, function()
		Moves.mark(to, T.Moss, c, 5, R * 2, 1.6)
	end)
end

function Cast.Spineback(_, to, c, k)
	Moves.mark(to, T.Cracks, rgb(60, 80, 30), 5, R * 2, 1.4, HIT - 0.15)
	Moves.spikes(to, rgb(150, 210, 70), R * 0.9, 9 + k, 5.5, "SmoothPlastic", HIT - 0.06)
	later(HIT, function()
		puff(to, rgb(120, 95, 60), 12, { texture = T.Puff, area = R, size = 2.4, grow = 2, speed = 10, light = 0, thin = 0.4 })
		puff(to + Vector3.new(0, 2, 0), c, 18, { size = 0.6, speed = 24 })
	end)
end

function Cast.Voltfang(_, to, c, k)
	Moves.mark(to, T.Rune, c, R * 2, R * 1.2, HIT, 0)
	Moves.bolt(to + Vector3.new(6, 70, -4), ground(to), WHITE, 1.7, HIT - 0.03, 0.4)
	Moves.bolt(to + Vector3.new(-5, 70, 6), ground(to), c, 1.1, HIT, 0.42)
	for i = 1, 4 + k do
		local a = i / (4 + k) * math.pi * 2
		Moves.bolt(ground(to, 1), ground(to + Vector3.new(math.cos(a), 0, math.sin(a)) * R, 0.6), c, 0.35, HIT + 0.05 + i * 0.02)
	end
	later(HIT, function()
		Moves.ring(to, c, R * 1.1, 0.5, 3)
		Moves.mark(to, T.Cracks, rgb(40, 40, 50), R, R * 1.6, 1.6)
		puff(to + Vector3.new(0, 2, 0), WHITE, 34, { size = 0.8, speed = 44 })
		Moves.shake = math.max(Moves.shake, 0.8)
	end)
end

function Cast.Shade(from, to, c, k)
	local look = (to - from) * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	puff(to + Vector3.new(0, 2, 0), rgb(40, 20, 60), 14, { texture = T.Puff, area = 7, size = 4, grow = 1.6, speed = 5, light = 0, thin = 0.3, life = 1 })
	for i = 1, 4 do
		Moves.slash(to + Vector3.new(0, 1.4 + i * 1.1, 0), look, c, 11 + k, -0.5 + (i - 2) * 0.14, HIT - 0.12 + i * 0.08)
	end
	later(HIT, function()
		Moves.mark(to, T.Rune, c, 4, R * 1.6, 0.9)
		puff(to + Vector3.new(0, 3, 0), c, 26, { size = 0.8, speed = 26 })
	end)
end

function Cast.Razorclaw(from, to, c, k)
	for i = 1, 5 + k do
		local a = i * 2.4
		Moves.slash(to + Vector3.new(0, 1.5 + (i % 3) * 1.3, 0), Vector3.new(math.cos(a), 0, math.sin(a)), i % 2 == 0 and c or rgb(255, 90, 40), 9 + math.random() * 5, math.random() * 2 - 1, HIT - 0.2 + i * 0.05)
	end
	later(HIT, function()
		puff(to + Vector3.new(0, 2, 0), c, 30, { size = 0.7, speed = 34, up = -20 })
		Moves.ring(to, c, R * 0.9, 0.45, 1.2)
	end)
end

function Cast.Venomire(from, to, c, k)
	for i = 1, 3 do
		Moves.throw(from, ground(to + Vector3.new(i - 2, 0, (i % 2) * 2 - 1) * 3, 0.4), c, 1.3, HIT, 5, (i - 1) * 0.03)
	end
	later(HIT, function()
		-- threads: spokes, then rings between them
		local n, center = 8, ground(to, 0.5)
		local function thread(a, b)
			local p = shape(Vector3.new(0.16, 0.16, (a - b).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(215, 255, 230), {})
			animate(p, 1.7, function(_, x)
				p.Transparency = 0.15 + 0.85 * x ^ 3
			end)
		end
		for i = 1, n do
			local function at(j, r)
				local a = j / n * math.pi * 2
				return ground(center + Vector3.new(math.cos(a), 0, math.sin(a)) * r, 0.5)
			end
			thread(center, at(i, R))
			thread(at(i, R * 0.45), at(i + 1, R * 0.45))
			thread(at(i, R * 0.85), at(i + 1, R * 0.85))
		end
		puff(to + Vector3.new(0, 1, 0), c, 14 + k, { texture = T.Puff, area = R, size = 3, grow = 1.8, speed = 5, thin = 0.45, life = 1.4, light = 0.3 })
	end)
end

function Cast.Wraithcoil(_, to, c, k)
	Moves.whirl(to, c, R * 0.85, 9 + k, 1.15, HIT - 0.3)
	Moves.mark(to, T.Ripple, c, 3, R * 2.4, 0.9, HIT - 0.1)
	Moves.mark(to, T.Ripple, WHITE, 3, R * 1.8, 0.9, HIT + 0.15)
	later(HIT, function()
		puff(to + Vector3.new(0, 2, 0), rgb(200, 245, 255), 34, { size = 0.6, speed = 32, up = -45, spread = 50, light = 0.5 })
		Moves.ring(to, c, R, 0.6, 2.4)
	end)
end

function Cast.Magmaw(from, to, c, k)
	later(HIT, function()
		Moves.mark(to, T.Lava, rgb(255, 150, 70), 6, R * 2.2, 2)
		Moves.mark(to, T.Cracks, rgb(30, 15, 10), 6, R * 2.4, 2.2)
		Moves.spikes(to, rgb(70, 38, 32), R * 0.9, 7, 6, "Slate")
		Moves.spikes(to, c, R * 0.7, 6 + k, 4.5)
		Moves.ring(to, c, R * 1.2, 0.55, 2.6)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2
			Moves.throw(ground(to, 1), ground(to + Vector3.new(math.cos(a), 0, math.sin(a)) * R * 1.3), rgb(80, 45, 38), 1 + math.random(), 0.7, 7, 0, "Block")
		end
		puff(to, rgb(70, 55, 55), 14, { texture = T.Puff, area = R, size = 4, grow = 1.8, speed = 9, light = 0, thin = 0.4, life = 1.3 })
		Moves.shake = math.max(Moves.shake, 1)
	end)
end

function Cast.Infernyx(from, to, c, k)
	local fire = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 245, 190)), ColorSequenceKeypoint.new(0.3, rgb(255, 170, 50)), ColorSequenceKeypoint.new(0.7, rgb(235, 60, 20)), ColorSequenceKeypoint.new(1, rgb(60, 30, 30)) })
	local reach = math.max((to - from).Magnitude, 4)
	local holder = shape(Vector3.new(1, 1, 1), CFrame.lookAt(from, to + Vector3.new(0, 1, 0)), c, { transparency = 1 })
	local e = Instance.new("ParticleEmitter")
	e.Texture = T.Puff
	e.Color = fire
	e.LightEmission = 0.9
	e.Rate = 110
	e.Lifetime = NumberRange.new(0.4, 0.55)
	e.Speed = NumberRange.new(reach / 0.5 * 0.8, reach / 0.5 * 1.2)
	e.SpreadAngle = Vector2.new(13, 13)
	e.EmissionDirection = Enum.NormalId.Front
	e.Size = NumberSequence.new(0.8, 5)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-160, 160)
	e.Parent = holder
	animate(holder, 1.5, function(_, x)
		e.Enabled = x < 0.62
	end)
	later(HIT, function()
		for _ = 1, 3 + k do
			puff(ground(to + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.4, 1), fire, 6, { texture = T.Puff, size = 3, grow = 0.3, speed = 6, up = 12, spread = 30, life = 1.1 })
		end
		Moves.mark(to, T.Lava, c, 5, R * 2, 1.8)
		puff(to + Vector3.new(0, 2, 0), rgb(255, 200, 90), 26, { size = 0.5, speed = 22, up = 14, life = 1.4 })
		Moves.shake = math.max(Moves.shake, 0.6)
	end)
end

function Cast.Dreadlich(from, to, c, k)
	local look = (to - from) * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	Moves.mark(to, T.Rune, c, R * 2.4, R * 2, 1.1)
	Moves.slash(to + Vector3.new(0, 3.5, 0), look, c, 21 + k, 0.35, HIT - 0.08)
	Moves.slash(to + Vector3.new(0, 4.5, 0), look, rgb(225, 255, 200), 16, 0.35, HIT - 0.04)
	later(HIT, function()
		for i = 1, 6 + k do -- souls fly home to the caster
			local start = ground(to + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.4, 1.5)
			Moves.throw(start, from, c:Lerp(WHITE, 0.35), 0.8, 0.7, 5 + math.random() * 3, i * 0.06)
		end
		puff(to + Vector3.new(0, 2, 0), rgb(30, 22, 45), 14, { texture = T.Puff, area = R, size = 4, grow = 1.6, speed = 4, light = 0, thin = 0.3, life = 1.4 })
		Moves.ring(to, c, R * 1.1, 0.6, 2)
		Moves.shake = math.max(Moves.shake, 0.7)
	end)
end

require(script.Parent.Signatures)(Cast, Moves, { shape = shape, animate = animate, ground = ground, later = later })

-- from: where the beast's head is; near is how close the watcher stands, 0 to 1
function Moves.cast(beast, from, to, rank, near)
	local color = Config.Creatures[beast].glow
	local element = Combat.Moves[beast].element
	to = ground(to)
	-- it draws in power first
	puff(from, color, 12, { size = 0.5, speed = 9, life = 0.45 })
	Moves.light(from, color, 14, 0.45)
	Cast[beast](from, to, color, rank or 1)
	Moves.light(to + Vector3.new(0, 4, 0), color, 30, 0.6, HIT)
	play(element, to, 1)
	task.delay(HIT, function()
		Moves.shake = math.max(Moves.shake * near, 0.45 * near)
	end)
end

-- a boss's marked strip and its rolling wave --------------------------------

function Moves.line(from, way, length, half, delay)
	local cf = CFrame.lookAt(ground(from, 0.45), ground(from, 0.45) + way)
	local edge = shape(Vector3.new(half * 2, 0.15, length), cf * CFrame.new(0, 0, -length / 2), rgb(255, 50, 40), { transparency = 0.72 })
	animate(edge, delay, function() end)
	local fill = shape(Vector3.new(half * 2, 0.2, 0.5), cf, rgb(255, 80, 40), { transparency = 0.45 })
	animate(fill, delay, function(_, x)
		local l = math.max(length * x, 0.5)
		fill.Size = Vector3.new(half * 2, 0.2, l)
		fill.CFrame = cf * CFrame.new(0, 0, -l / 2)
	end)
	task.delay(delay, function()
		play("slam", from + way * 8, 0.9, 1.15)
		for i = 1, 5 do
			local spot = from + way * (length * i / 5.5)
			puff(ground(spot, 1), rgb(255, 150, 70), 8, { size = 0.8, speed = 24 })
			Moves.spikes(spot, rgb(255, 110, 50), half, 3, 4, "Neon", i * 0.03)
		end
		Moves.shake = math.max(Moves.shake, 0.5)
	end)
end

function Moves.wave(center, reach, delay)
	Moves.mark(center, T.Rune, rgb(255, 80, 60), reach * 0.8, reach * 0.3, delay)
	task.delay(delay, function()
		play("wave", center, 1)
		Moves.ring(center, rgb(255, 120, 60), reach, 0.9, 3, 0, true) -- as fast as the one that hurts
		Moves.shake = math.max(Moves.shake, 0.4)
	end)
end

return Moves
