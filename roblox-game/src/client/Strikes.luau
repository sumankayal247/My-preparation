-- Draws what bosses do: red warnings on the ground that grow clearer until the blow lands, then the
-- blow itself in the boss's own way: thorns, webs, water, ice, claws, crystal, fire or souls.
-- Warnings are always drawn, however much else is going on; only the decoration may be left out.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Attacks = require(Shared.Attacks)
local Build = require(Shared.Build)
local Config = require(Shared.Config)
local Zones = require(Shared.Zones)
local Moves = require(script.Parent.Moves)
local play = require(script.Parent.Sounds)

local Strikes = {}
local rgb = Color3.fromRGB
local T = Config.Textures
local RED, HOT, WHITE = rgb(255, 45, 40), rgb(255, 120, 50), Color3.new(1, 1, 1)
local sin, cos, pi = math.sin, math.cos, math.pi

-- color: what stays and glows; sound and its pitch; spike: what shoots out of the ground
local LOOKS = {
	thorn = { color = rgb(170, 230, 70), sound = "Nature", pitch = 1.1, spike = { rgb(120, 170, 60), "SmoothPlastic" } },
	web = { color = rgb(225, 255, 225), sound = "Nature", pitch = 1.4, mark = T.Ripple },
	poison = { color = rgb(110, 255, 110), sound = "Nature", pitch = 0.8, puff = true },
	rock = { color = rgb(255, 150, 70), sound = "slam", pitch = 1, mark = T.Cracks, dust = true },
	water = { color = rgb(90, 215, 255), sound = "Spirit", pitch = 1, spout = true },
	ice = { color = rgb(175, 235, 255), sound = "shatter", pitch = 1.3, spike = { rgb(185, 235, 255), "Neon" } },
	claw = { color = rgb(200, 90, 255), sound = "Shadow", pitch = 1.2, slash = true },
	bone = { color = rgb(215, 205, 180), sound = "Shadow", pitch = 0.8, spike = { rgb(225, 215, 190), "SmoothPlastic" } },
	crystal = { color = rgb(255, 120, 235), sound = "shatter", pitch = 1, spike = { rgb(255, 150, 240), "Neon" } },
	fire = { color = rgb(255, 120, 30), sound = "Fire", pitch = 1.1, puff = true },
	meteor = { color = rgb(255, 110, 30), sound = "Fire", pitch = 0.8, puff = true, falls = true, mark = T.Cracks },
	soul = { color = rgb(140, 255, 110), sound = "Shadow", pitch = 1, spike = { rgb(120, 255, 120), "Neon" } },
}
local live = {}

local function floor(x, z, up)
	return Vector3.new(x, math.max(Zones.height(x, z), 0) + (up or 0.45), z)
end
local function piece(item, size, cf, color, transparency, options)
	options = options or {}
	options.solid, options.shadow, options.name, options.transparency = false, false, "Strike", transparency
	options.material = options.material or "Neon"
	local p = Build.part(workspace, size, cf, color, options)
	table.insert(item.parts, p)
	return p
end
-- a flat plank from one spot on the ground to another
local function plank(item, x0, z0, x1, z1, wide, transparency)
	local a, b = floor(x0, z0), floor(x1, z1)
	return piece(item, Vector3.new(wide, 0.15, (b - a).Magnitude + 0.1), CFrame.lookAt((a + b) / 2, b), RED, transparency)
end
-- a flat triangle lying on the ground, out of two wedges
local function triangle(item, a, b, c)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Dot(ab) > ac:Dot(ac) and ab:Dot(ab) > bc:Dot(bc) then
		c, a = a, c
	elseif ac:Dot(ac) > bc:Dot(bc) and ac:Dot(ac) > ab:Dot(ab) then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	return piece(item, Vector3.new(0.15, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back), RED, 0.8, { shape = "Wedge" }),
		piece(item, Vector3.new(0.15, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back), RED, 0.8, { shape = "Wedge" })
end

-- the server sees this player a moment late, so warnings run that much ahead
local function lag()
	local ok, ping = pcall(function()
		return Players.LocalPlayer:GetNetworkPing()
	end)
	return ok and math.clamp(ping, 0, 0.25) or 0
end

local function begin(a, head)
	local look = LOOKS[a.look]
	local item = { a = a, look = look, t = lag(), parts = {}, body = {} }
	if a.shape == "circle" then
		local cf = CFrame.new(floor(a.x, a.z, 0.5)) * CFrame.Angles(0, 0, pi / 2)
		item.edge = piece(item, Vector3.new(0.15, a.radius * 2, a.radius * 2), cf, RED, 0.74, { shape = "Cylinder" })
		item.fill = piece(item, Vector3.new(0.2, 0.5, 0.5), cf, HOT, 0.45, { shape = "Cylinder" })
		if look.falls then
			item.rock = piece(item, Vector3.one * a.radius * 0.7, CFrame.new(0, -50, 0), rgb(255, 150, 60), 0, { shape = "Ball" })
		end
	elseif a.shape == "donut" then
		local n, middle, wide = 24, (a.inner + a.radius) / 2, a.radius - a.inner
		for i = 1, n do
			local turn = i / n * 2 * pi
			local cf = CFrame.new(floor(a.x + sin(turn) * middle, a.z + cos(turn) * middle)) * CFrame.Angles(0, turn, 0)
			table.insert(item.body, piece(item, Vector3.new(2 * pi * middle / n, 0.15, wide), cf, RED, 0.8))
		end
	elseif a.shape == "cone" then
		local n = math.ceil(a.spread * 2 / 0.35)
		local tip = floor(a.x, a.z, 0.5)
		local last
		for i = 0, n do
			local turn = a.angle - a.spread + i / n * a.spread * 2
			local spot = floor(a.x + sin(turn) * a.length, a.z + cos(turn) * a.length, 0.5)
			if last then
				for _, p in { triangle(item, tip, last, spot) } do
					table.insert(item.body, p)
				end
			end
			last = spot
		end
	elseif a.shape == "line" or a.shape == "beam" then
		local n = a.shape == "beam" and 4 or math.ceil(a.length / 8)
		for i = 1, n do
			local r0, r1 = a.length * (i - 1) / n, a.length * i / n
			table.insert(item.body, plank(item, a.x + sin(a.angle) * r0, a.z + cos(a.angle) * r0, a.x + sin(a.angle) * r1, a.z + cos(a.angle) * r1, a.half * 2, 0.78))
		end
	else -- waves: a glowing mark where they start, and how far they go
		local r = a.shape == "pull" and a.radius or 7
		for i = 1, 24 do
			local turn = i / 24 * 2 * pi
			local cf = CFrame.new(floor(a.x + sin(turn) * r, a.z + cos(turn) * r)) * CFrame.Angles(0, turn, 0)
			table.insert(item.body, piece(item, Vector3.new(2 * pi * r / 24, 0.3, 1.2), cf, RED, 0.6))
		end
	end
	item.head = head
	table.insert(live, item)
end

-- the blow lands: near is 0 to 1, how close the watcher stands
local function land(item, near)
	local a, look = item.a, item.look
	local middle = floor(a.x, a.z, 0)
	local spot = middle
	if a.shape == "line" or a.shape == "cone" then
		spot = floor(a.x + sin(a.angle) * a.length / 2, a.z + cos(a.angle) * a.length / 2, 0)
	end
	local now = os.clock()
	if now > (Strikes.quiet or 0) then -- many small ones at once are one sound
		Strikes.quiet = now + 0.09
		play(look.sound, spot, a.shape == "circle" and a.radius < 6 and 0.45 or 0.9, look.pitch * (0.94 + math.random() * 0.12))
	end
	Moves.shake = math.max(Moves.shake, (a.shape == "circle" and a.radius < 6 and 0.2 or 0.55) * near)
	local function burst(p, r)
		if look.spike then
			Moves.spikes(p, look.spike[1], r * 0.8, r > 5 and 7 or 3, math.min(r * 1.1, 7), look.spike[2])
		elseif look.spout then
			Moves.puff(p, look.color, 14, { size = 1.1, speed = 34, spread = 14, up = -50, life = 0.8 })
			Moves.ring(p, look.color, r * 1.1, 0.4, 2)
		elseif look.puff then
			Moves.puff(p + Vector3.new(0, 1, 0), look.color, 9, { texture = T.Puff, area = r, size = r * 0.5, grow = 1.6, speed = 12, life = 0.7, thin = 0.3 })
			Moves.puff(p + Vector3.new(0, 1, 0), look.color:Lerp(WHITE, 0.4), 8, { size = 0.7, speed = 26 })
		elseif look.dust then
			Moves.puff(p, rgb(120, 100, 80), 9, { texture = T.Puff, area = r, size = 2.4, grow = 2, speed = 12, light = 0, thin = 0.4 })
			Moves.ring(p, look.color, r * 1.15, 0.4, 2)
		end
		if look.mark then
			Moves.mark(p, look.mark, look.mark == T.Cracks and rgb(40, 25, 20) or look.color, r, r * 2, 1.2)
		end
	end
	if a.shape == "circle" then
		burst(middle, a.radius)
	elseif a.shape == "line" then
		local way = Vector3.new(sin(a.angle), 0, cos(a.angle))
		if look.slash then
			Moves.slash(spot + Vector3.new(0, 2.5, 0), way, look.color, a.length * 0.8, 0.3)
			Moves.puff(spot, look.color, 12, { area = a.length * 0.5, size = 0.7, speed = 16 })
		else
			for i = 1, 4 do
				burst(floor(a.x + way.X * a.length * i / 4.5, a.z + way.Z * a.length * i / 4.5, 0), a.half * 1.3)
			end
		end
	elseif a.shape == "cone" then
		for i = -1, 1 do
			local turn = a.angle + i * a.spread * 0.66
			local way = Vector3.new(sin(turn), 0, cos(turn))
			if look.slash then
				Moves.slash(middle + way * a.length * 0.55 + Vector3.new(0, 2.5, 0), way, look.color, a.length * 0.9, i * 0.2)
			else
				for r = 1, 3 do
					burst(floor(a.x + way.X * a.length * r / 3.4, a.z + way.Z * a.length * r / 3.4, 0), 2 + r)
				end
			end
		end
	elseif a.shape == "donut" then
		for i = 1, 8 do
			local turn, r = i / 8 * 2 * pi, (a.inner + a.radius) / 2
			burst(floor(a.x + sin(turn) * r, a.z + cos(turn) * r, 0), 4)
		end
	end
end

local function drop(i)
	for _, p in live[i].parts do
		p:Destroy()
	end
	live[i] = live[#live]
	live[#live] = nil
end

-- a boss's move: list is made of the shapes in shared/Attacks
function Strikes.show(marker, list)
	for _, a in list do
		begin(a, marker)
	end
	play("warn", Vector3.new(list[1].x, 3, list[1].z), 0.6)
end

-- a boss that falls or kneels takes its warnings with it
function Strikes.cancel(marker)
	for i = #live, 1, -1 do
		if live[i].head == marker then
			drop(i)
		end
	end
end
function Strikes.count()
	return #live
end

function Strikes.step(dt, eye)
	for i = #live, 1, -1 do
		local item = live[i]
		local a, look = item.a, item.look
		item.t += dt
		local past = item.t - a.delay
		if past > Attacks.ends(a) - a.delay + 0.25 then
			drop(i)
			continue
		end
		local x = math.clamp(item.t / a.delay, 0, 1)
		if past >= 0 and not item.landed then
			item.landed = true
			land(item, math.clamp(1.2 - (Vector3.new(a.x, eye.Y, a.z) - eye).Magnitude / 60, 0, 1))
			if item.rock then
				item.rock.Transparency = 1
			end
		end
		if a.shape == "circle" then
			if past < 0 then
				local w = math.max(a.radius * 2 * x, 0.5)
				item.fill.Size = Vector3.new(0.2, w, w)
				if item.rock then
					item.rock.CFrame = CFrame.new(floor(a.x, a.z, 1 + 60 * (1 - x)))
				end
			elseif a.stay then
				local left = math.clamp((a.stay - past) / 0.5, 0, 1)
				item.edge.Color, item.fill.Color = look.color, look.color
				item.edge.Transparency = 1 - 0.5 * left
				item.fill.Transparency = 1 - (0.35 + 0.1 * sin(item.t * 7)) * left
			else
				item.edge.Transparency, item.fill.Transparency = math.min(0.5 + past * 2.2, 1), math.min(0.3 + past * 3, 1)
			end
		elseif a.shape == "wave" or a.shape == "pull" then
			if past < 0 then
				for _, p in item.body do
					p.Transparency = 0.8 - 0.55 * x
				end
			else
				local r = a.shape == "wave" and math.min(a.speed * past, a.radius) or math.max(a.radius - a.speed * past, 0)
				local over = math.clamp((past - a.radius / a.speed) / 0.2, 0, 1)
				for k, p in item.body do
					local turn = k / #item.body * 2 * pi
					p.Size = Vector3.new(2 * pi * r / #item.body + 0.3, 2.4, 1.1)
					p.CFrame = CFrame.new(floor(a.x + sin(turn) * r, a.z + cos(turn) * r, 1)) * CFrame.Angles(0, turn, 0)
					p.Color = look.color
					p.Transparency = 0.15 + 0.85 * over
				end
			end
		elseif a.shape == "beam" then
			local turn = a.angle + a.spin * math.clamp(past, 0, a.sweep)
			local over = math.clamp((past - a.sweep) / 0.2, 0, 1)
			for k, p in item.body do
				local r0, r1 = a.length * (k - 1) / #item.body, a.length * k / #item.body
				if past >= 0 then
					local up = a.high and 2.2 or 1.2
					local from, to = floor(a.x + sin(turn) * r0, a.z + cos(turn) * r0, up), floor(a.x + sin(turn) * r1, a.z + cos(turn) * r1, up)
					local thick = a.half * (1.1 + sin(item.t * 38 + k) * 0.15)
					p.Size = Vector3.new(a.half * 2, thick, (to - from).Magnitude + 0.3)
					p.CFrame = CFrame.lookAt((from + to) / 2, to)
					p.Color = look.color:Lerp(WHITE, 0.25)
					p.Transparency = 0.1 + 0.9 * over
				else
					p.Transparency = 0.85 - 0.5 * x
				end
			end
		else
			for k, p in item.body do
				if past < 0 then
					-- a line fills from the boss outward; the others grow clearer all over
					local share = a.shape == "line" and math.clamp(x * #item.body - k + 1, 0, 1) or x ^ 2
					p.Transparency = 0.8 - 0.4 * share
					p.Color = RED:Lerp(HOT, share)
				elseif a.stay then
					p.Color = look.color
					p.Transparency = 1 - (0.6 + 0.12 * sin(item.t * 8 + k)) * math.clamp((a.stay - past) / 0.5, 0, 1)
				else
					p.Color = look.color
					p.Transparency = math.min(0.35 + past * 3, 1)
				end
			end
		end
	end
end

return Strikes
