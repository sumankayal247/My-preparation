-- Draws the fighting: cursed beasts and bosses, their health, hit numbers, danger circles,
-- chests' and coins' sparkle, and who a companion should be fighting.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Combat = require(Shared.Combat)
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Motion = require(Shared.Motion)
local Beasts = require(script.Parent.Beasts)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Moves = require(script.Parent.Moves)
local Strikes = require(script.Parent.Strikes)
local play = require(script.Parent.Sounds)

local Fights = { shake = 0, near = false }
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local FLAT = Vector3.new(1, 0, 1)
local NEAR, FAR = 150, 180
local foes = {} -- marker -> { rig, at, yaw, ... }

local function put(foe)
	if foe.rig then
		foe.rig.model:Destroy()
		foe.rig, foe.bar, foe.aura, foe.dying, foe.push = nil, nil, nil, nil, nil
	end
end
local function add(marker)
	foes[marker] = { at = marker.Position, yaw = 0, speed = 0, act = marker:GetAttribute("Act") }
end
CollectionService:GetInstanceAddedSignal("Foe"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Foe"):Connect(function(marker)
	Strikes.cancel(marker)
	if foes[marker] then
		put(foes[marker])
		foes[marker] = nil
	end
end)
for _, marker in CollectionService:GetTagged("Foe") do
	add(marker)
end

-- name, advised power and health over each head
local function makeBar(foe, marker, scale)
	local boss = marker:GetAttribute("Boss")
	local gui = Instance.new("BillboardGui")
	gui.Size = boss and UDim2.new(12, 60, 2, 16) or UDim2.new(5, 40, 1.1, 12)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4 * scale + (boss and 3 or 1.6), 0)
	gui.MaxDistance = boss and 120 or 60
	gui.LightInfluence = 0
	local title = Kit.title(gui, { Size = UDim2.fromScale(1, 0.58), Text = "" }, boss and 2 or 1.5)
	local fill = Kit.bar(gui, UDim2.fromScale(0.12, 0.68), UDim2.fromScale(0.76, 0.2), boss and rgb(255, 64, 64) or rgb(255, 150, 60))
	Kit.trim(fill.Parent, boss and Kit.GOLD or rgb(190, 180, 215), boss and 2 or 1.5)
	Kit.icon(gui, boss and "💀" or Combat.Elements[Combat.Moves[marker:GetAttribute("Beast")].element].icon, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.1, 0.78), Size = UDim2.fromScale(0.7, 0.7), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 3 })
	fill.Size = UDim2.fromScale(1, 1)
	gui.Parent = foe.rig.model.PrimaryPart
	foe.bar, foe.title = fill, title
end

-- the stage this player meets a foe at
function Fights.stageFor(marker)
	local stage = player:GetAttribute("Stage") or 1
	return marker:GetAttribute("Title"):match("^Titan") and stage or Journey.stageIn(stage, marker:GetAttribute("Zone"))
end

-- what hangs around a foe while it burns, is stunned and so on
local MOODS = {
	burn = { rgb(255, 130, 40), 26, 7, Config.Textures.Puff, 1.1 },
	poison = { rgb(130, 240, 80), 16, 4, Config.Textures.Puff, 1 },
	stun = { rgb(255, 240, 120), 30, 1, nil, 0.7 },
	slow = { rgb(150, 230, 255), 18, -3, Config.Textures.Flake, 0.7 },
	broken = { rgb(255, 235, 110), 34, 3, nil, 1.1 },
	angry = { rgb(255, 50, 30), 20, 9, Config.Textures.Puff, 1 },
}
local function showMood(foe, mood)
	if foe.aura then
		foe.aura:Destroy()
		foe.aura = nil
	end
	local info = MOODS[mood]
	if not info then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = info[4] or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(info[1])
	e.LightEmission = 0.8
	e.Rate = info[2]
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(1, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, info[3], 0)
	e.Size = NumberSequence.new(info[5] * foe.rig.scale * 0.6, 0)
	e.Transparency = NumberSequence.new(0.25, 1)
	e.Parent = foe.rig.model.PrimaryPart
	foe.aura = e
end

local function stepFoe(marker, foe, dt, eye, allow)
	local distance = (marker.Position - eye).Magnitude
	if not foe.rig and distance > NEAR then
		return false -- most of the wild: far away and not drawn
	end
	local health = marker:GetAttribute("Health")
	local key = `{marker:GetAttribute("Beast")} {marker:GetAttribute("Scale")}`
	if health <= 0 and not foe.fell then
		foe.fell = true
		Strikes.cancel(marker)
	elseif health > 0 then
		foe.fell = false
	end
	if health <= 0 and foe.rig and distance < NEAR then -- it topples, sinks and fades
		foe.dying = (foe.dying or 0) + dt / 0.7
		if foe.dying < 1 then
			local x = foe.dying
			for _, p in foe.rig.parts do
				p.Transparency = math.max(p.Transparency, x ^ 2)
			end
			foe.bar.Parent.Parent.Enabled = false
			Beasts.place(foe.rig, CFrame.new(foe.at - Vector3.new(0, x ^ 3 * foe.rig.scale * 2, 0)) * CFrame.Angles(0, foe.yaw, 0) * CFrame.Angles(0, 0, math.min(x * 1.8, 1) * 1.3))
			return false
		end
	end
	if health <= 0 or distance > FAR or (foe.rig and foe.key ~= key) then
		put(foe)
		foe.at = marker.Position
		return false
	end
	if not foe.rig then
		if distance > NEAR or not allow then
			return false
		end
		local scale = marker:GetAttribute("Scale")
		foe.key = key
		foe.rig = Beasts.new(marker:GetAttribute("Beast"), scale, workspace, "Cursed")
		foe.at, foe.act = marker.Position, marker:GetAttribute("Act")
		makeBar(foe, marker, scale)
		return true
	end
	local rig = foe.rig
	local before = foe.at
	foe.at = (marker.Position - before).Magnitude > 25 and marker.Position or before:Lerp(marker.Position, 1 - math.exp(-9 * dt))
	local travelled = ((foe.at - before) * FLAT).Magnitude
	foe.speed += (math.min(travelled / dt, 30) - foe.speed) * (1 - math.exp(-9 * dt))
	rig.move = math.clamp((foe.speed - 0.4) / 2.5, 0, 1)
	rig.run = math.clamp((foe.speed - 6) / 5, 0, 1)
	rig.phase += math.min(travelled / (rig.scale * Motion.stride(rig.name, rig.run)), 4.5 * dt)
	local look = marker.CFrame.LookVector
	local turn = (math.atan2(-look.X, -look.Z) - foe.yaw + math.pi) % (2 * math.pi) - math.pi
	foe.yaw += turn * (1 - math.exp(-8 * dt))
	rig.turn += (math.clamp(turn, -1, 1) - rig.turn) * (1 - math.exp(-8 * dt))
	local act = marker:GetAttribute("Act")
	if act ~= foe.act then
		foe.act = act
		Beasts.attack(rig)
		if distance < 60 then
			play("snarl" .. math.random(2), foe.at, marker:GetAttribute("Boss") and 0.8 or 0.35, marker:GetAttribute("Boss") and 0.7 or 1.15)
		end
	end
	local broken = marker:GetAttribute("Broken") == true
	local status = marker:GetAttribute("Status")
	-- a stunned or broken beast stands still; a hard hit holds it for a blink
	foe.hold = math.max((foe.hold or 0) - dt, 0)
	local still = broken or status == "stun"
	if foe.hold == 0 then
		Beasts.advance(rig, dt * (still and 0.15 or status == "slow" and 0.5 or 1), false)
	end
	local mood = broken and "broken" or status or marker:GetAttribute("Angry") and "angry" or nil
	if mood ~= foe.mood or (mood and not foe.aura) then
		foe.mood = mood
		showMood(foe, mood)
	end
	foe.push = (foe.push or Vector3.zero) * math.exp(-11 * dt)
	foe.slump = (foe.slump or 0) + ((broken and 1 or 0) - (foe.slump or 0)) * (1 - math.exp(-7 * dt))
	local leap = 0
	if foe.leap then
		local x = (os.clock() - foe.leap.from) / foe.leap.seconds
		leap = x > 0 and x < 1 and foe.leap.high * 4 * x * (1 - x) or 0
		if x >= 1 then
			foe.leap = nil
		end
	end
	-- the farther away, the fewer frames it gets
	foe.skip = ((foe.skip or 0) + 1) % (distance > 110 and 4 or distance > 65 and 2 or 1)
	if foe.skip == 0 then
		Beasts.place(rig, CFrame.new(foe.at + foe.push + Vector3.new(0, leap, 0)) * CFrame.Angles(0, foe.yaw, 0) * CFrame.Angles(-0.32 * foe.slump, 0, math.sin(os.clock() * 5) * 0.05 * foe.slump))
	end
	if foe.health ~= health then
		foe.health = health
		foe.bar.Size = UDim2.fromScale(health, 1)
	end
	local stage = Fights.stageFor(marker)
	if foe.stage ~= stage then
		foe.stage = stage
		foe.title.Text = `{marker:GetAttribute("Title")}  {Journey.short(Journey.advised(stage))}`
		foe.title.TextColor3 = marker:GetAttribute("Boss") and rgb(255, 120, 110) or rgb(255, 235, 215)
	end
	return false
end

-- the nearest living foe to someone, as the server also picks it
function Beasts.prey(position)
	local best, nearest
	for _, foe in foes do
		if foe.rig then
			local distance = ((foe.at - position) * FLAT).Magnitude - foe.rig.scale * 1.6
			if distance < Config.BiteRange and (not nearest or distance < nearest) then
				best, nearest = foe, distance
			end
		end
	end
	return best and { at = best.at * FLAT, scale = best.rig.scale }
end

-- numbers that hop up and fade ---------------------------------------------
local showing = 0
local function float(position, text, color, big)
	if showing > 14 then
		return
	end
	showing += 1
	local holder = Build.part(workspace, Vector3.one, CFrame.new(position + Vector3.new(math.random() * 3 - 1.5, 0, math.random() * 3 - 1.5)), color, { transparency = 1, solid = false, shadow = false, name = "Number" })
	local label = Build.label(holder, text, 0, color)
	label.Font, label.TextStrokeTransparency = Kit.TITLE, 1
	local edge = Kit.make("UIStroke", label, { Color = Kit.INK, Thickness = big and 3 or 2 })
	local gui = label.Parent
	gui.Size = big and UDim2.new(5, 40, 2, 16) or UDim2.new(3.6, 24, 1.3, 9)
	gui.AlwaysOnTop = true
	TweenService:Create(gui, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 4, 0) }):Play()
	local out = TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.5)
	TweenService:Create(label, out, { TextTransparency = 1 }):Play()
	TweenService:Create(edge, out, { Transparency = 1 }):Play()
	task.delay(0.95, function()
		showing -= 1
		holder:Destroy()
	end)
end

local function sparks(position, color, count, size)
	local holder = Build.part(workspace, Vector3.new(2, 2, 2), CFrame.new(position), color, { transparency = 1, solid = false, shadow = false, name = "Burst" })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.5, 1.1)
	e.Speed = NumberRange.new(9, 24)
	e.Drag = 3
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(size, 0)
	e.Parent = holder
	e:Emit(count)
	task.delay(1.3, function()
		holder:Destroy()
	end)
end

-- a red circle fills up, then strikes
local function danger(spot, radius, delay)
	play("warn", spot, 0.6)
	local ground = CFrame.new(spot + Vector3.new(0, 0.5, 0))
	local edge = Build.disc(workspace, 0.15, radius * 2, ground, rgb(255, 50, 40), { material = "Neon", transparency = 0.72, solid = false, shadow = false, name = "Danger" })
	local fill = Build.disc(workspace, 0.2, 0.5, ground, rgb(255, 80, 40), { material = "Neon", transparency = 0.45, solid = false, shadow = false, name = "Danger" })
	TweenService:Create(fill, TweenInfo.new(delay, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, radius * 2, radius * 2) }):Play()
	task.delay(delay, function()
		edge:Destroy()
		fill.Color = rgb(255, 220, 150)
		TweenService:Create(fill, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(5, radius * 2.1, radius * 2.1) }):Play()
		sparks(spot + Vector3.new(0, 1.5, 0), rgb(255, 140, 60), 22, radius * 0.12)
		Moves.mark(spot, Config.Textures.Cracks, rgb(40, 25, 20), radius, radius * 2.1, 1.3)
		Moves.ring(spot, rgb(255, 130, 60), radius * 1.15, 0.4, 2)
		play("slam", spot, math.clamp(radius / 10, 0.5, 1))
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			Fights.shake = math.max(Fights.shake, math.clamp(1.2 - (root.Position - spot).Magnitude / 45, 0, 1))
		end
		task.wait(0.32)
		fill:Destroy()
	end)
end

-- the foe just hit lights up for a moment; one highlight is shared by all
local glow = Instance.new("Highlight")
glow.Name = "HitFlash"
glow.FillColor, glow.OutlineColor = rgb(255, 255, 255), rgb(255, 255, 255)
glow.DepthMode = Enum.HighlightDepthMode.Occluded
glow.Enabled = false
glow.Parent = workspace
local flashLeft, lastNear = 0, -99
local function flash(foe, hard)
	glow.Adornee = foe.rig.model
	glow.FillTransparency = hard and 0.1 or 0.55
	glow.OutlineTransparency = hard and 0 or 0.6
	flashLeft = hard and 0.11 or 0.06
end

local handle = {
	hit = function(marker, amount, crit, kind, match, combo, beast)
		local foe = marker and foes[marker]
		if kind == "help" then -- a second or third beast: smaller and quieter than the leader's
			if foe and foe.rig then
				local helper = Beasts.helper(player, beast)
				local tint = Config.Creatures[beast].glow
				local off = helper and (foe.at - helper.at) * FLAT or Vector3.zero
				float(foe.at + Vector3.new(0, foe.rig.scale * 1.5, 0), amount, tint:Lerp(rgb(255, 255, 255), 0.35), false)
				Moves.slash(foe.at + Vector3.new(0, foe.rig.scale * 1.2, 0), off.Magnitude > 0.1 and off.Unit or Vector3.xAxis, tint, 2.4 + foe.rig.scale, math.random() * 2 - 1)
			end
			return
		end
		Hud.combo(combo or 0)
		if not foe or not foe.rig then
			return
		end
		local pet = Beasts.beside(player)
		local color = pet and Config.Creatures[pet.rig.name].glow or rgb(255, 235, 190)
		local middle = foe.at + Vector3.new(0, foe.rig.scale * 1.5, 0)
		if kind == "swing" then -- the player's own blade
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local look = Combat.Weapons[player:GetAttribute("Weapon") or Combat.STARTER]
			local way = root and (foe.at - root.Position) * FLAT or Vector3.zero
			way = way.Magnitude > 0.1 and way.Unit or Vector3.zAxis
			float(foe.at + Vector3.new(0, foe.rig.scale * 2, 0) - way * foe.rig.scale, crit and amount .. "!" or amount, crit and rgb(255, 215, 70) or look.glow:Lerp(rgb(255, 255, 255), 0.5), crit)
			foe.push = way * (crit and 1.3 or look.kind == "heavy" and 0.9 or 0.5) * (marker:GetAttribute("Boss") and 0.3 or 1)
			foe.hold = look.kind == "heavy" and 0.06 or 0.03
			flash(foe, crit)
			sparks(middle - way * foe.rig.scale, look.glow, 4 + look.tier * 2, 0.45)
			play(crit and "crit" or look.kind == "heavy" and "heavy" or "hit" .. math.random(3), foe.at, look.kind == "heavy" and 0.5 or 0.75, 1.1)
			Fights.shake = math.max(Fights.shake, crit and 0.25 or look.kind == "heavy" and 0.14 or 0.06)
			return
		end
		if kind == "tick" then
			float(foe.at + Vector3.new(0, foe.rig.scale * 2.2, 0), amount, foe.mood and MOODS[foe.mood][1] or color, false)
			return
		end
		local strong = (match or 1) > 1
		float(foe.at + Vector3.new(0, foe.rig.scale * 2.6, 0), strong and `{amount} STRONG!` or crit and amount .. "!" or amount, crit and rgb(255, 215, 70) or strong and rgb(255, 140, 80) or (match or 1) < 1 and rgb(190, 195, 210) or rgb(255, 255, 255), crit or strong or kind == "special")
		local away = pet and (foe.at - pet.at) * FLAT or Vector3.zero
		away = away.Magnitude > 0.1 and away.Unit or Vector3.zero
		foe.push = away * (kind == "special" and 1.8 or crit and 1.2 or 0.5) * (marker:GetAttribute("Boss") and 0.35 or 1)
		foe.hold = kind == "special" and 0.1 or crit and 0.06 or 0
		flash(foe, crit or kind == "special")
		if kind == "bite" then
			Moves.slash(middle, away.Magnitude > 0 and away or Vector3.zAxis, color, 3.5 + foe.rig.scale * 1.6, math.random() * 2 - 1)
			sparks(middle, color, crit and 14 or 6, 0.5)
			play(crit and "crit" or "hit" .. math.random(3), foe.at, crit and 0.9 or 0.65, 1 + math.min(combo or 0, 24) * 0.012)
			if crit then
				Fights.shake = math.max(Fights.shake, 0.25)
			end
		else
			play("heavy", foe.at, 0.8)
		end
		if strong and kind == "special" then
			play("strong", foe.at, 0.7)
		end
	end,
	special = function(userId, beast, at, rank)
		local other = game:GetService("Players"):GetPlayerByUserId(userId)
		local pet = other and Beasts.beside(other)
		local from = pet and Vector3.new(pet.at.X, (pet.y or 0) + pet.rig.scale * 2.4, pet.at.Z) or at + Vector3.new(0, 3, 6)
		if pet then
			Beasts.attack(pet.rig)
			Beasts.jump(pet.rig, 1.6)
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local near = root and math.clamp(1.1 - (root.Position - at).Magnitude / 70, 0.1, 1) or 0.4
		Moves.cast(beast, from, at, rank, near)
		if other == player then
			Hud.move(Combat.Moves[beast], Config.Creatures[beast].glow)
		end
	end,
	cooldown = function(wait)
		Hud.cooldown(wait, true)
	end,
	perfect = function(left)
		Hud.cooldown(left, false)
		Hud.callout("PERFECT DODGE!", rgb(130, 240, 255))
		play("perfect")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			Moves.ring(root.Position, rgb(130, 240, 255), 7, 0.45, 1.5)
			sparks(root.Position, rgb(190, 250, 255), 24, 0.6)
		end
	end,
	hurt = function(_, combo)
		Hud.hurt()
		Hud.combo(combo)
		play("hurt", nil, 0.8)
		Fights.shake = math.max(Fights.shake, 0.55)
	end,
	strike = Strikes.show,
	leap = function(marker, wait, seconds, high)
		if marker and foes[marker] then
			foes[marker].leap = { from = os.clock() + wait, seconds = seconds, high = high }
		end
	end,
	blink = function(from, to, scale)
		for _, spot in { from, to } do
			Moves.puff(spot + Vector3.new(0, scale * 1.5, 0), rgb(45, 20, 70), 16, { texture = Config.Textures.Puff, area = scale * 2, size = scale * 1.4, grow = 1.7, speed = 7, light = 0, thin = 0.3, life = 0.9 })
			Moves.puff(spot + Vector3.new(0, scale * 1.5, 0), rgb(200, 90, 255), 18, { size = 0.9, speed = 22 })
		end
		play("Shadow", to, 0.9, 1.3)
	end,
	broken = function(marker)
		local foe = marker and foes[marker]
		if marker then
			Strikes.cancel(marker)
		end
		Hud.callout("BROKEN! DOUBLE DAMAGE!", rgb(255, 225, 90))
		play("shatter", marker and marker.Position, 1)
		if foe and foe.rig then
			sparks(foe.at + Vector3.new(0, foe.rig.scale * 2, 0), rgb(255, 240, 150), 50, 1.1)
			Moves.ring(foe.at, rgb(255, 235, 130), 14, 0.6, 3)
		end
		Fights.shake = 0.9
	end,
	angry = function(marker)
		Hud.callout("IT'S FURIOUS!", rgb(255, 90, 70))
		play("rage", marker and marker.Position, 1)
		if marker then
			Moves.ring(marker.Position, rgb(255, 60, 40), 18, 0.7, 3)
		end
		Fights.shake = 0.8
	end,
	weapon = function(id, held, count)
		play("gear")
		Hud.weapon(id, held, count)
	end,
	gear = function(id, tier, kept, coins)
		local info, name = Combat.Gear[id], Combat.Tiers[tier]
		if kept then
			play("gear")
			Hud.toast(`New {name} {info.title}: +{math.round(info.tier * tier * 100)}% {info.text}. It's on already!`)
		else
			Hud.toast(`{info.icon} {name} {info.title} sold for {Journey.short(coins)} coins`)
		end
	end,
	loot = function(position, coins, xp)
		float(position + Vector3.new(0, 3, 0), `+{Journey.short(coins)} 💰`, rgb(255, 215, 80), false)
		if xp > 0 then
			float(position + Vector3.new(0, 5, 0), `+{Journey.short(xp)} XP`, rgb(140, 220, 255), false)
		end
	end,
	danger = danger,
	down = function(position, scale, boss)
		sparks(position + Vector3.new(0, scale * 1.6, 0), rgb(255, 60, 50), boss and 60 or 18, scale * 0.5)
		sparks(position + Vector3.new(0, scale * 1.6, 0), rgb(255, 235, 170), boss and 50 or 14, scale * 0.35)
		Moves.puff(position + Vector3.new(0, scale, 0), rgb(50, 35, 60), boss and 16 or 6, { texture = Config.Textures.Puff, area = scale * 2, size = scale * 1.4, grow = 1.8, speed = 7, light = 0, thin = 0.4, life = 1.1 })
		play(boss and "fallboss" or "fall", position, boss and 1 or 0.7)
		if boss then
			Fights.shake = 1
			Moves.ring(position, rgb(255, 220, 140), 24, 0.9, 5)
			Moves.light(position + Vector3.new(0, 5, 0), rgb(255, 220, 160), 50, 1)
		end
	end,
	level = function(level)
		Hud.zone(`LEVEL {level}`, "Your beasts grow stronger")
		play("upgrade")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			sparks(root.Position, rgb(140, 220, 255), 40, 0.8)
		end
	end,
	stage = function(boss, stage)
		local realm, zone = Journey.place(stage)
		task.delay(1.2, function()
			play("hatch")
			if zone == Journey.Order[1] then
				Hud.zone((Journey.realm(realm)):upper(), "A new realm! Stronger beasts, triple income, better luck")
			else
				Hud.zone(`{boss:upper()} FALLS`, `Stage {stage} opens: {require(Shared.Zones).List[zone].title}`)
			end
		end)
	end,
	challenge = function(id, name, seconds)
		play("swap")
		Hud.challenge(id, name, seconds)
	end,
	duel = function(name, countdown, seconds)
		Hud.open(nil)
		Hud.duel(name, countdown, seconds)
		task.spawn(function()
			for i = countdown, 1, -1 do
				Hud.callout(tostring(i), rgb(255, 225, 120))
				play("warn", nil, 0.7)
				task.wait(1)
			end
			Hud.callout("FIGHT!", rgb(255, 110, 80))
			play("rage", nil, 0.8)
		end)
	end,
	duelhealth = function(mine, theirs)
		Hud.duelHealth(mine, theirs)
	end,
	duelhit = function(userId, amount, crit, kind)
		local other = game:GetService("Players"):GetPlayerByUserId(userId)
		local pet = other and Beasts.beside(other)
		if not pet then
			return
		end
		local top = Vector3.new(pet.at.X, (pet.y or 0) + pet.rig.scale * 3, pet.at.Z)
		float(top, crit and amount .. "!" or tostring(amount), other == player and rgb(255, 110, 100) or crit and rgb(255, 215, 70) or rgb(255, 255, 255), crit or kind == "special")
		sparks(top - Vector3.new(0, pet.rig.scale, 0), Config.Creatures[pet.rig.name].glow, kind == "special" and 24 or 6, 0.5)
		play(kind == "special" and "heavy" or "hit" .. math.random(3), pet.at, 0.6)
	end,
	duelend = function(result, name, why, wins)
		Hud.duel(nil)
		if result == "won" then
			play("hatch")
			Hud.zone("YOU WIN!", why == "left" and `{name} left the ring` or `You beat {name}. Duel wins: {wins}`)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				sparks(root.Position + Vector3.new(0, 4, 0), rgb(255, 215, 90), 60, 0.9)
				Moves.ring(root.Position, rgb(255, 220, 120), 16, 0.8, 3)
			end
		elseif result == "draw" then
			Hud.zone("DRAW!", `You and {name} are equally strong`)
		else
			play("caught")
			Hud.zone("GOOD FIGHT!", why == "left" and "You left the ring" or `{name} wins this time. Ask for a rematch!`)
		end
	end,
	event = function(title, note)
		Hud.toast(`{title}! {note}`, "roar")
	end,
}

function Fights.on(kind, ...)
	handle[kind](...)
end

local spin = 0
function Fights.step(dt, eye)
	local allow = true
	for marker, foe in foes do
		if stepFoe(marker, foe, dt, eye, allow) then
			allow = false -- build one a frame
		end
	end
	Strikes.step(dt, eye)
	spin += dt * 2.5
	for _, coin in CollectionService:GetTagged("Coin") do
		if (coin.Position - eye).Magnitude < 90 then
			coin.CFrame = CFrame.new(coin.Position) * CFrame.Angles(0, spin + coin.Position.X, 0)
		end
	end
	-- the boss you're facing gets a large bar on screen
	local near, distance
	for marker, foe in foes do
		if foe.rig and marker:GetAttribute("Boss") then
			local d = (foe.at - eye).Magnitude
			if d < 62 and (not distance or d < distance) then
				near, distance = marker, d
			end
		end
	end
	Hud.boss(near and near:GetAttribute("Title"), near and near:GetAttribute("Health"), near and near:GetAttribute("Guard"), near and near:GetAttribute("Broken"), near and near:GetAttribute("Move"))
	-- fighting buttons and music come and go with danger nearby
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	Fights.near = false
	for _, foe in foes do
		if root and foe.rig and not foe.dying and ((foe.at - root.Position) * FLAT).Magnitude < Combat.SPECIAL_REACH + foe.rig.scale * 1.6 then
			Fights.near = true
			break
		end
	end
	if player:GetAttribute("Duel") then
		Fights.near = true
	end
	if Fights.near then
		lastNear = os.clock()
	end
	play.battle(os.clock() - lastNear < 4)
	flashLeft -= dt
	glow.Enabled = flashLeft > 0
	Fights.shake = math.max(0, Fights.shake - dt * 2.2)
end

return Fights
