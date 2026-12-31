-- Time of day, weather and the mood of each area. The clock follows the server's time, so
-- everyone sees the same sky without anything being sent.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Journey = require(Shared.Journey)
local Hud = require(script.Parent.Hud)

local player = Players.LocalPlayer
local Sky = { night = 0, zone = nil }
local rgb = Color3.fromRGB
local air, grade = Lighting:WaitForChild("Atmosphere"), Lighting:WaitForChild("Color")
local rays, bloom = Lighting:WaitForChild("SunRays"), Lighting:WaitForChild("Bloom")

-- Nights are lit the way films do it: strong blue moonlight, and shadows lifted to blue, never black.
-- a day lasts 14 minutes; at = share of the day. Sunset and blue hour are drawn out on purpose.
local DAY = Journey.DAY
local KEYS = {
	{ at = 0.00, clock = 8.5, sun = 2.93, outdoor = rgb(110, 114, 136), ambient = rgb(62, 59, 74), tint = rgb(255, 255, 255), haze = rgb(199, 222, 255), decay = rgb(242, 204, 178), night = 0 },
	{ at = 0.36, clock = 16.2, sun = 3.17, outdoor = rgb(110, 114, 136), ambient = rgb(62, 59, 74), tint = rgb(255, 255, 255), haze = rgb(199, 222, 255), decay = rgb(242, 204, 178), night = 0 },
	{ at = 0.50, clock = 17.6, sun = 2.68, outdoor = rgb(120, 101, 110), ambient = rgb(65, 53, 60), tint = rgb(255, 238, 220), haze = rgb(255, 200, 158), decay = rgb(255, 140, 92), night = 0.35 }, -- golden hour
	{ at = 0.58, clock = 18.15, sun = 2.2, outdoor = rgb(108, 110, 156), ambient = rgb(66, 68, 102), tint = rgb(234, 234, 255), haze = rgb(160, 162, 218), decay = rgb(225, 140, 155), night = 0.85 },
	{ at = 0.74, clock = 18.7, sun = 2.7, outdoor = rgb(100, 120, 176), ambient = rgb(62, 77, 122), tint = rgb(212, 228, 255), haze = rgb(108, 142, 214), decay = rgb(118, 128, 200), night = 1 }, -- blue hour
	{ at = 0.80, clock = 21, sun = 3.4, outdoor = rgb(96, 118, 174), ambient = rgb(60, 76, 122), tint = rgb(206, 225, 255), haze = rgb(88, 118, 190), decay = rgb(92, 112, 180), night = 1 },
	{ at = 0.90, clock = 28.6, sun = 3.4, outdoor = rgb(98, 118, 172), ambient = rgb(61, 76, 120), tint = rgb(210, 227, 255), haze = rgb(96, 124, 194), decay = rgb(110, 118, 184), night = 1 },
	{ at = 0.955, clock = 30.3, sun = 1.95, outdoor = rgb(107, 100, 122), ambient = rgb(56, 51, 66), tint = rgb(255, 240, 234), haze = rgb(240, 196, 190), decay = rgb(255, 160, 130), night = 0.4 }, -- dawn
	{ at = 1.00, clock = 32.5, sun = 2.93, outdoor = rgb(110, 114, 136), ambient = rgb(62, 59, 74), tint = rgb(255, 255, 255), haze = rgb(199, 222, 255), decay = rgb(242, 204, 178), night = 0 },
}

function Sky.timeOfDay(seconds)
	local share = (seconds % DAY) / DAY
	local a, b = KEYS[1], KEYS[2]
	for i = 2, #KEYS do
		a, b = KEYS[i - 1], KEYS[i]
		if share <= b.at then
			break
		end
	end
	local t = (share - a.at) / (b.at - a.at)
	local mixed = {}
	for key, value in a do
		mixed[key] = type(value) == "number" and value + (b[key] - value) * t or value:Lerp(b[key], t)
	end
	return mixed
end

-- a shower over town, meadow and grove for part of every seven minutes
function Sky.shower(seconds)
	local t = seconds % 420
	return math.clamp((t - 300) / 12, 0, 1) * math.clamp((400 - t) / 12, 0, 1)
end

-- weather around the camera ----------------------------------------------

local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local QUALITY = phone and 0.45 or 1
local KP, RANGE = NumberSequenceKeypoint.new, NumberRange.new

local function box(name, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.Parent = workspace
	return p
end
local above = box("SkyAbove", Vector3.new(80, 1, 80))
local around = box("SkyAround", Vector3.new(90, 26, 90))
local floor = box("SkyFloor", Vector3.new(64, 0.2, 64))

local function fade(peak)
	return NumberSequence.new({ KP(0, 1), KP(0.2, peak), KP(0.8, peak), KP(1, 1) })
end
local emitters = {}
local function emitter(name, parent, rate, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	for key, value in props do
		e[key] = value
	end
	e.Parent = parent
	emitters[name] = { item = e, rate = rate * QUALITY }
end
local T, DOWN = Config.Textures, Enum.NormalId.Bottom
emitter("rain", above, 520, { Texture = T.Streak, EmissionDirection = DOWN, Speed = RANGE(80, 95), Lifetime = RANGE(0.5, 0.6), Size = NumberSequence.new(1.5), Squash = NumberSequence.new(1.6), Transparency = NumberSequence.new(0.45), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Color = ColorSequence.new(rgb(205, 225, 245)), LightInfluence = 0.6 })
emitter("splash", floor, 110, { Texture = T.Ripple, Speed = RANGE(0.02), Lifetime = RANGE(0.3, 0.45), Size = NumberSequence.new(0.1, 1.5), Transparency = NumberSequence.new(0.4, 1), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = ColorSequence.new(rgb(220, 235, 250)), LightInfluence = 0.6 })
emitter("snow", above, 170, { Texture = T.Flake, EmissionDirection = DOWN, Speed = RANGE(7, 12), Lifetime = RANGE(4, 5), Size = NumberSequence.new(0.4), SpreadAngle = Vector2.new(25, 25), Rotation = RANGE(0, 360), RotSpeed = RANGE(-90, 90), Transparency = fade(0.1), LightInfluence = 0.5 })
emitter("petals", above, 55, { Texture = T.Petal, EmissionDirection = DOWN, Speed = RANGE(4, 7), Lifetime = RANGE(6, 8), Size = NumberSequence.new(0.5), SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(1.2, 0, 0.6), Rotation = RANGE(0, 360), RotSpeed = RANGE(-160, 160), Transparency = fade(0), LightInfluence = 0.7 })
emitter("leaves", above, 9, { Texture = T.Petal, EmissionDirection = DOWN, Speed = RANGE(3, 6), Lifetime = RANGE(6, 8), Size = NumberSequence.new(0.45), SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(1.6, 0, 0.8), Rotation = RANGE(0, 360), RotSpeed = RANGE(-200, 200), Color = ColorSequence.new(rgb(150, 190, 70), rgb(225, 170, 70)), Transparency = fade(0), LightInfluence = 1 })
emitter("ash", above, 45, { Texture = T.Puff, EmissionDirection = DOWN, Speed = RANGE(3, 6), Lifetime = RANGE(6, 8), Size = NumberSequence.new(0.35), SpreadAngle = Vector2.new(40, 40), Color = ColorSequence.new(rgb(70, 62, 64)), Transparency = fade(0.1), LightInfluence = 1 })
emitter("embers", around, 48, { EmissionDirection = Enum.NormalId.Top, Speed = RANGE(3, 7), Lifetime = RANGE(2, 4), Size = NumberSequence.new(0.35, 0), SpreadAngle = Vector2.new(30, 30), Color = ColorSequence.new(rgb(255, 170, 60), rgb(255, 60, 20)), LightEmission = 1, LightInfluence = 0 })
emitter("pollen", around, 30, { Speed = RANGE(0.4, 1.2), Lifetime = RANGE(4, 7), Size = NumberSequence.new(0.14), SpreadAngle = Vector2.new(180, 180), Color = ColorSequence.new(rgb(255, 244, 190)), Transparency = fade(0.35), LightEmission = 0.4 })
emitter("flies", around, 30, { Speed = RANGE(0.6, 2), Lifetime = RANGE(2.5, 4.5), Size = NumberSequence.new({ KP(0, 0), KP(0.3, 0.32), KP(0.5, 0.06), KP(0.75, 0.32), KP(1, 0) }), SpreadAngle = Vector2.new(180, 180), Color = ColorSequence.new(rgb(215, 255, 110)), LightEmission = 1, LightInfluence = 0 })
emitter("glitter", around, 26, { Speed = RANGE(0.2, 0.8), Lifetime = RANGE(1.5, 3), Size = NumberSequence.new({ KP(0, 0), KP(0.5, 0.4), KP(1, 0) }), SpreadAngle = Vector2.new(180, 180), Color = ColorSequence.new(rgb(150, 225, 255), rgb(255, 160, 240)), LightEmission = 1, LightInfluence = 0 })
emitter("wisps", around, 9, { Texture = T.Puff, Speed = RANGE(1, 3), Lifetime = RANGE(4, 6), Size = NumberSequence.new({ KP(0, 0.4), KP(0.5, 1.8), KP(1, 0.2) }), SpreadAngle = Vector2.new(180, 180), Color = ColorSequence.new(rgb(120, 255, 225), rgb(180, 130, 255)), Transparency = fade(0.35), LightEmission = 1, LightInfluence = 0 })
emitter("mist", floor, 12, { Texture = T.Puff, Speed = RANGE(0.6, 1.6), Lifetime = RANGE(6, 9), Size = NumberSequence.new(10, 17), SpreadAngle = Vector2.new(80, 80), Rotation = RANGE(0, 360), RotSpeed = RANGE(-8, 8), Color = ColorSequence.new(rgb(225, 232, 240)), Transparency = fade(0.8), LightInfluence = 1 })

-- blending ---------------------------------------------------------------

local WEATHER = { "rain", "snow", "petals", "leaves", "ash", "embers", "pollen", "flies", "glitter", "wisps", "mist" }
local mood = { air = Zones.List.Town.air, tint = Zones.List.Town.tint, thick = 0, dark = 0 }
for _, name in WEATHER do
	mood[name] = 0
end
local slow, shelter = 1, 1

local function setRate(name, amount)
	local e = emitters[name]
	local rate = math.floor(e.rate * amount + 0.5)
	if e.last ~= rate then
		e.last = rate
		e.item.Rate = rate
	end
end

local lampsAt
local function lamps(night)
	if lampsAt and math.abs(lampsAt - night) < 0.02 then
		return
	end
	lampsAt = night
	for _, bulb in CollectionService:GetTagged("Lamp") do
		local light = bulb:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = 0.25 + 2.1 * night
		end
	end
end

function Sky.step(dt, eye)
	above.CFrame = CFrame.new(eye + Vector3.new(0, 24, 0))
	around.CFrame = CFrame.new(eye)
	floor.CFrame = CFrame.new(eye.X, math.max(Zones.height(eye.X, eye.Z), -0.7) + 0.35, eye.Z)
	-- the rest changes slowly, so ten times a second is plenty
	slow += dt
	if slow < 0.1 then
		return
	end
	local step = math.min(slow, 0.5)
	slow = 0
	local name = Zones.at(eye.X, eye.Z)
	local zone = Zones.List[name]
	if name ~= Sky.zone then
		-- a moment to settle, so walking along a border doesn't flash names
		Sky.settling = Sky.next == name and (Sky.settling or 0) + step or 0
		Sky.next = name
		if Sky.settling > 0.8 or not Sky.zone then
			Hud.zone(zone.title, zone.note)
			Sky.zone = name
		end
	end
	local seconds = workspace:GetServerTimeNow()
	local now = Sky.timeOfDay(seconds)
	Sky.night = now.night
	local k = 1 - math.exp(-1.1 * step)
	mood.air = mood.air:Lerp(zone.air, k)
	mood.tint = mood.tint:Lerp(zone.tint, k)
	mood.thick += (zone.thick - mood.thick) * k
	mood.dark += (zone.dark - mood.dark) * k
	local shower = (name == "Town" or name == "Meadow" or name == "Blossom") and Sky.shower(seconds) * 0.7 or 0
	for _, kind in WEATHER do
		local want = zone[kind] or 0
		if kind == "rain" then
			want = math.max(want, shower)
		elseif kind == "flies" then
			want *= math.clamp(now.night * 1.4 - 0.4, 0, 1) -- fireflies come out at dusk
		elseif kind == "pollen" then
			want *= 1 - now.night
		end
		mood[kind] += (want - mood[kind]) * k
	end
	-- nothing falls through a cave roof
	local covered = workspace:Raycast(eye, Vector3.new(0, 45, 0)) ~= nil
	shelter += ((covered and 0 or 1) - shelter) * (1 - math.exp(-6 * step))
	for _, kind in WEATHER do
		local falls = kind == "rain" or kind == "snow" or kind == "petals" or kind == "leaves" or kind == "ash"
		setRate(kind, mood[kind] * (falls and shelter or 1))
	end
	setRate("splash", mood.rain * shelter)

	Lighting.ClockTime = now.clock % 24
	local gloom = mood.dark * (1 - 0.65 * now.night) -- a gloomy area at night must not go black
	Lighting.Brightness = now.sun * (1 - 0.45 * gloom)
	Lighting.ExposureCompensation = 0.3 * now.night
	Lighting.OutdoorAmbient = now.outdoor:Lerp(rgb(84, 82, 104), gloom * 0.5)
	Lighting.Ambient = now.ambient
	local wet = mood.rain
	air.Color = now.haze:Lerp(mood.air, (0.35 + 0.4 * mood.dark) * (1 - 0.5 * now.night)):Lerp(rgb(130, 145, 160), wet * 0.4)
	air.Decay = now.decay:Lerp(mood.air, 0.3)
	air.Density = 0.31 + mood.thick + 0.02 * now.night + 0.05 * wet
	air.Haze = 1.7 + 1.4 * mood.dark
	-- each realm has its own light, and a blood moon turns everything red
	local _, realm = Journey.realm((Journey.place(player:GetAttribute("Stage") or 1)))
	local blood = ReplicatedStorage:GetAttribute("Event") == "BloodMoon" and rgb(255, 150, 140) or realm
	mood.realm = (mood.realm or realm):Lerp(blood, k)
	grade.TintColor = Color3.new(now.tint.R * mood.tint.R * mood.realm.R, now.tint.G * mood.tint.G * mood.realm.G, now.tint.B * mood.tint.B * mood.realm.B)
	grade.Contrast = 0.13 + 0.08 * gloom - 0.09 * now.night
	grade.Brightness = 0.025 * now.night
	grade.Saturation = 0.16 - 0.12 * wet - 0.1 * now.night
	rays.Intensity = 0.13 * (1 - mood.dark) * (1 - wet)
	bloom.Intensity = 0.7 + 0.5 * now.night
	lamps(now.night)
end

return Sky
