-- Draws the fighting: cursed beasts and bosses, their health, hit numbers, danger circles,
-- chests' and coins' sparkle, and who a companion should be fighting.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Config = require(Shared.Config)
local Journey = require(Shared.Journey)
local Motion = require(Shared.Motion)
local Beasts = require(script.Parent.Beasts)
local Hud = require(script.Parent.Hud)
local play = require(script.Parent.Sounds)

local Fights = { shake = 0 }
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local FLAT = Vector3.new(1, 0, 1)
local NEAR, FAR = 115, 145
local foes = {} -- marker -> { rig, at, yaw, ... }

local function put(foe)
	if foe.rig then
		foe.rig.model:Destroy()
		foe.rig, foe.bar = nil, nil
	end
end
local function add(marker)
	foes[marker] = { at = marker.Position, yaw = 0, speed = 0, act = marker:GetAttribute("Act") }
end
CollectionService:GetInstanceAddedSignal("Foe"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Foe"):Connect(function(marker)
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
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(1, 0.62)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextStrokeTransparency = 0.3
	title.Parent = gui
	local back = Instance.new("Frame")
	back.Position = UDim2.fromScale(0.1, 0.68)
	back.Size = UDim2.fromScale(0.8, 0.26)
	back.BackgroundColor3 = rgb(35, 28, 40)
	back.BorderSizePixel = 0
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = boss and rgb(255, 70, 70) or rgb(255, 150, 60)
	fill.Parent = back
	gui.Parent = foe.rig.model.PrimaryPart
	foe.bar, foe.title = fill, title
end

-- the stage this player meets a foe at
function Fights.stageFor(marker)
	local stage = player:GetAttribute("Stage") or 1
	return marker:GetAttribute("Title"):match("^Titan") and stage or Journey.stageIn(stage, marker:GetAttribute("Zone"))
end

local function stepFoe(marker, foe, dt, eye, allow)
	local health = marker:GetAttribute("Health")
	local distance = (marker.Position - eye).Magnitude
	local key = `{marker:GetAttribute("Beast")} {marker:GetAttribute("Scale")}`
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
	end
	Beasts.advance(rig, dt, false)
	-- far ones move at half rate
	foe.skip = distance > 65 and not foe.skip
	if not foe.skip then
		Beasts.place(rig, CFrame.new(foe.at) * CFrame.Angles(0, foe.yaw, 0))
	end
	if foe.health ~= health then
		foe.health = health
		foe.bar.Size = UDim2.fromScale(health, 1)
	end
	local stage = Fights.stageFor(marker)
	if foe.stage ~= stage then
		foe.stage = stage
		foe.title.Text = `{marker:GetAttribute("Title")}  ⚔{Journey.short(Journey.advised(stage))}`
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
	local gui = label.Parent
	gui.Size = big and UDim2.new(5, 40, 2, 16) or UDim2.new(3.6, 24, 1.3, 9)
	gui.AlwaysOnTop = true
	TweenService:Create(gui, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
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
	local ground = CFrame.new(spot + Vector3.new(0, 0.5, 0))
	local edge = Build.disc(workspace, 0.15, radius * 2, ground, rgb(255, 50, 40), { material = "Neon", transparency = 0.72, solid = false, shadow = false, name = "Danger" })
	local fill = Build.disc(workspace, 0.2, 0.5, ground, rgb(255, 80, 40), { material = "Neon", transparency = 0.45, solid = false, shadow = false, name = "Danger" })
	TweenService:Create(fill, TweenInfo.new(delay, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, radius * 2, radius * 2) }):Play()
	task.delay(delay, function()
		edge:Destroy()
		fill.Color = rgb(255, 220, 150)
		TweenService:Create(fill, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(5, radius * 2.1, radius * 2.1) }):Play()
		sparks(spot + Vector3.new(0, 1.5, 0), rgb(255, 140, 60), 22, radius * 0.12)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			Fights.shake = math.max(Fights.shake, math.clamp(1.2 - (root.Position - spot).Magnitude / 45, 0, 1))
		end
		task.wait(0.32)
		fill:Destroy()
	end)
end

local handle = {
	hit = function(marker, amount, big)
		local foe = marker and foes[marker]
		if foe and foe.rig then
			float(foe.at + Vector3.new(0, foe.rig.scale * 2.6, 0), big and amount .. "!" or amount, big and rgb(255, 215, 70) or rgb(255, 255, 255), big)
			sparks(foe.at + Vector3.new(0, foe.rig.scale * 1.4, 0), rgb(255, 235, 190), big and 14 or 5, 0.5)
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
		if boss then
			Fights.shake = 1
			play("roar")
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
	Hud.boss(near and near:GetAttribute("Title"), near and near:GetAttribute("Health"))
	Fights.shake = math.max(0, Fights.shake - dt * 2.2)
end

return Fights
