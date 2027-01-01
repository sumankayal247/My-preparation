-- Draws every beast on this player's device and moves it with shared/Motion: the one running
-- beside each player, the ones at home, and the winners on the podium.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Build = require(Shared.Build)
local Config = require(Shared.Config)
local Motion = require(Shared.Motion)

local Beasts = {}
local NEAR, FAR = 115, 145 -- built when closer than NEAR, put away beyond FAR
local ATTACK, JUMP = 1.05, 0.78 -- seconds
local moving, frames = {}, {} -- everything that moves this frame, sent to the engine in one go

-- one jointed beast ------------------------------------------------------

-- look = { hat = id, trail = id }, see shared/Style
function Beasts.new(name, scale, parent, form, look)
	local model = Build.critter(name, CFrame.new(), scale, nil, form)
	local rig = { name = name, scale = scale, model = model, parts = {}, bones = {}, offsets = {}, seed = math.random() * 60, phase = math.random(), move = 0, run = 0, turn = 0 }
	for _, p in model:GetChildren() do
		table.insert(rig.parts, p)
		table.insert(rig.bones, (p.Name:gsub("_Glow$", "")))
		table.insert(rig.offsets, p.CFrame)
	end
	local hat = look and look.hat and Build.hat(look.hat, name, scale)
	if hat then -- it moves as part of the head
		for _, p in hat:GetChildren() do
			table.insert(rig.parts, p)
			table.insert(rig.bones, "Head")
			table.insert(rig.offsets, p.CFrame)
			p.Name = "Hat"
			p.Parent = model
		end
	end
	rig.trail = look and look.trail and Build.trail(look.trail, model.PrimaryPart, scale) or {}
	model.Parent = parent
	return rig
end

-- feet is the spot on the ground it stands on; now = true places it at once (for menus)
function Beasts.place(rig, feet, now)
	local s = rig.scale
	local base = feet * CFrame.new(0, 1.6 * s + (rig.jump and Motion.jumpHeight(rig.jump, rig.leap or 3) or 0), 0)
	local pose = Motion.pose(rig.name, { time = os.clock() + rig.seed, phase = rig.phase, move = rig.move, run = rig.run, turn = rig.turn, jump = rig.jump, attack = rig.attack })
	local placed = {}
	for bone, cf in pose do
		placed[bone] = base * (CFrame.new(cf.Position * s) * cf.Rotation)
	end
	for i, p in rig.parts do
		local cf = placed[rig.bones[i]] * rig.offsets[i]
		if now then
			p.CFrame = cf
		else
			table.insert(moving, p)
			table.insert(frames, cf)
		end
	end
end

local function burst(rig)
	local spark = rig.spark
	if not spark then
		local info = Config.Creatures[rig.name]
		spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = ColorSequence.new(info.glow)
		spark.LightEmission = 1
		spark.Rate = 0
		spark.Lifetime = NumberRange.new(0.3, 0.6)
		spark.Speed = NumberRange.new(10, 20)
		spark.Drag = 4
		spark.SpreadAngle = Vector2.new(50, 50)
		spark.EmissionDirection = Enum.NormalId.Front
		spark.Size = NumberSequence.new(0.5 * rig.scale, 0)
		spark.Parent = rig.model:FindFirstChild("Head") or rig.model.PrimaryPart
		rig.spark = spark
	end
	spark:Emit(8 + 4 * Config.Tiers[Config.Creatures[rig.name].tier].order)
end

function Beasts.attack(rig)
	if not rig.attack then
		rig.attack = 0
	end
end

function Beasts.jump(rig, height)
	if not rig.jump then
		rig.jump, rig.leap = 0, height
	end
end

Beasts.burst = burst

-- moves the attack and jump along; aloft holds it in mid-air while its player is still falling
function Beasts.advance(rig, dt, aloft)
	if rig.attack then
		local before = rig.attack
		rig.attack += dt / ATTACK
		if before < 0.42 and rig.attack >= 0.42 then
			burst(rig)
		end
		if rig.attack >= 1 then
			rig.attack = nil
		end
	end
	if rig.jump then
		rig.jump += dt / JUMP
		if aloft then
			rig.jump = math.min(rig.jump, 0.5)
		end
		if rig.jump >= 1 then
			rig.jump = nil
		end
	end
end

-- beside each player -----------------------------------------------------

-- one table a slot: the leader, then the helpers (two for everyone, three with the pass)
local LOOKS = { { beast = "Beast", form = "Form" }, { beast = "Beast2", form = "Form2" }, { beast = "Beast3", form = "Form3" } }
local slots = { {}, {}, {} }
local companions = slots[1]
local CROWD = 75 -- other players' helpers are drawn only this close
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Include
ground.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Island") }

local function floorAt(position, fallback)
	local hit = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), ground)
	return hit and math.abs(hit.Position.Y - fallback) < 5 and hit.Position.Y or fallback
end

-- where each slot runs, so they never stand in each other or hide their player
local function place(slot, rig, lead)
	if slot == 1 then
		return Vector3.new(3 + rig.scale * 1.5, 0, 2.6)
	elseif slot == 2 then
		return Vector3.new(-3 - rig.scale * 1.5, 0, 2.6)
	end
	return Vector3.new(4 + lead * 3 + rig.scale * 1.5, 0, 4.6)
end

local function stepCompanion(other, pet, root, dt, slot, lead)
	local rig = pet.rig
	local humanoid = other.Character:FindFirstChildOfClass("Humanoid")
	local aloft = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air
	local feet = root.Position.Y - (humanoid and humanoid.HipHeight + root.Size.Y / 2 or 3)
	if not aloft or math.abs(feet - pet.floor) > 7 then
		pet.floor = feet
	end
	if aloft and not pet.aloft and root.AssemblyLinearVelocity.Y > 12 then
		Beasts.jump(rig, 3.2)
	end
	pet.aloft = aloft

	local goal = root.CFrame * place(slot, rig, lead)
	local before = pet.at
	if pet.prey then -- right up to what it's fighting, with its player behind it
		local away = (root.Position - pet.prey.at) * Vector3.new(1, 0, 1)
		away = away.Magnitude > 0.5 and away.Unit or Vector3.zAxis
		if slot > 1 then -- helpers come in from the sides
			away = CFrame.Angles(0, slot == 2 and -1.15 or 1.15, 0) * away
		end
		goal = pet.prey.at + away * (pet.prey.scale * 1.7 + rig.scale * 1.7)
	end
	local flat = Vector3.new(goal.X, 0, goal.Z)
	pet.at = (flat - before).Magnitude > 50 and flat or before:Lerp(flat, 1 - math.exp(-6 * dt))
	local travelled = pet.at - before
	local speed = travelled.Magnitude / dt
	pet.speed += (math.min(speed, 40) - pet.speed) * (1 - math.exp(-9 * dt))
	rig.move = math.clamp((pet.speed - 0.6) / 3, 0, 1)
	rig.run = math.clamp((pet.speed - 7) / 8, 0, 1)
	-- one stride per stride length, so feet grip the ground; very fast legs are capped
	rig.phase += math.min(travelled.Magnitude / (rig.scale * Motion.stride(rig.name, rig.run)), 4.5 * dt)
	Beasts.advance(rig, dt, aloft)
	local running = pet.speed > 3
	if running ~= pet.running then
		pet.running = running
		for _, item in rig.trail do
			item.Enabled = running
		end
	end

	-- face where it's going, the Guardian while fighting it, or where its player looks
	local look = root.CFrame.LookVector
	if pet.foe then
		look = pet.foe - pet.at
	elseif pet.speed > 2 and travelled.Magnitude > 1e-4 then
		look = travelled
	end
	local want = math.atan2(-look.X, -look.Z)
	local difference = (want - pet.yaw + math.pi) % (2 * math.pi) - math.pi
	local turned = difference * (1 - math.exp(-9 * dt))
	pet.yaw += turned
	rig.turn += (math.clamp(turned / dt / 4, -1, 1) - rig.turn) * (1 - math.exp(-8 * dt))

	local y = floorAt(Vector3.new(pet.at.X, pet.floor, pet.at.Z), pet.floor)
	pet.y = math.abs(y - pet.y) > 12 and y or pet.y + (y - pet.y) * (1 - math.exp(-14 * dt))
	Beasts.place(rig, CFrame.new(pet.at.X, pet.y, pet.at.Z) * CFrame.Angles(0, pet.yaw, 0))
end

-- the beast beside a player: { at, y, rig } or nil
function Beasts.beside(other)
	return companions[other]
end

local function dropCompanion(slot, other)
	slots[slot][other].rig.model:Destroy()
	slots[slot][other] = nil
end

-- one of a player's helpers by name, or nil
function Beasts.helper(other, name)
	for slot = 2, 3 do
		local pet = slots[slot][other]
		if pet and pet.rig.name == name then
			return pet
		end
	end
	return nil
end

local function stepSlot(slot, other, root, dt, eye, guardian, prey)
	local mine = other == Players.LocalPlayer
	local name = other:GetAttribute(LOOKS[slot].beast)
	if slot > 1 and other:GetAttribute("Duel") then
		name = nil -- duels are one against one
	end
	local pet = slots[slot][other]
	local form, hat = other:GetAttribute(LOOKS[slot].form), other:GetAttribute("Hat")
	local trail = slot == 1 and other:GetAttribute("Trail") or nil
	if pet and (pet.rig.name ~= name or pet.form ~= form or pet.hat ~= hat or pet.trail ~= trail or not root) then
		dropCompanion(slot, other)
		pet = nil
	end
	if not name or not root then
		return
	end
	local visible = other:GetAttribute("Invisible") ~= true and (root.Position - eye).Magnitude < ((slot == 1 or mine) and FAR * 1.2 or CROWD)
	if not pet then
		if slot > 1 and not visible then
			return
		end
		local rig = Beasts.new(name, Config.Creatures[name].scale, nil, form, { hat = hat, trail = trail })
		Build.aura(rig.model, name)
		if not mine then -- others see what you have, in the color of its tier
			local info = Config.Creatures[name]
			Build.label(rig.model.PrimaryPart, `{Config.Forms[form or 1].name} {name}`, 2 + 3 * info.scale, Config.Tiers[info.tier].color)
			rig.model.PrimaryPart.Label.Size = UDim2.new(5, 30, 0.9, 6)
		end
		local at = root.Position
		pet = { rig = rig, form = form, hat = hat, trail = trail, at = Vector3.new(at.X, 0, at.Z), y = at.Y - 3, floor = at.Y - 3, yaw = 0, speed = 0, act = other:GetAttribute("Act") }
		slots[slot][other] = pet
	end
	if visible ~= (pet.rig.model.Parent ~= nil) then
		pet.rig.model.Parent = visible and workspace or nil
	end
	if not visible then
		pet.at = Vector3.new(root.Position.X, 0, root.Position.Z)
		return
	end
	-- it snaps at the Guardian, and joins in when its player steals or uses a power
	local act = other:GetAttribute("Act")
	if act ~= pet.act then
		pet.act = act
		pet.strike = os.clock() + (slot - 1) * 0.22 -- one after another, as their bites land
	end
	if pet.strike and os.clock() >= pet.strike then
		pet.strike = nil
		Beasts.attack(pet.rig)
	end
	pet.prey = prey
	local close = (guardian - pet.at) * Vector3.new(1, 0, 1)
	pet.foe = close.Magnitude < 32 and pet.speed < 9 and guardian * Vector3.new(1, 0, 1) or pet.prey and pet.speed < 9 and pet.prey.at or nil
	if close.Magnitude < 32 and not pet.prey and os.clock() > (pet.rest or 0) then
		pet.rest = os.clock() + 1.7 + math.random() * 0.6
		Beasts.attack(pet.rig)
	end
	local lead = Config.Creatures[other:GetAttribute("Beast")]
	stepCompanion(other, pet, root, dt, slot, lead and lead.scale or 1)
end

local function stepCompanions(dt, eye, guardian)
	for slot, pets in slots do
		for other in pets do
			if not other.Parent then
				dropCompanion(slot, other)
			end
		end
	end
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local prey = root and Beasts.prey and Beasts.prey(root.Position) or nil
		local rival = other:GetAttribute("Duel")
		if rival then -- in the ring it goes for the other one's beast
			for against, theirs in companions do
				if against.UserId == rival then
					prey = { at = theirs.at, scale = theirs.rig.scale }
				end
			end
		end
		for slot = 1, 3 do
			stepSlot(slot, other, root, dt, eye, guardian, prey)
		end
	end
end

-- at home and on the podium ----------------------------------------------

local spots = {} -- marker part -> { rig, nextShow }
local function addSpot(part)
	spots[part] = { nextShow = os.clock() + math.random(4, 16) }
end
local function dropSpot(part)
	if spots[part] and spots[part].rig then
		spots[part].rig.model:Destroy()
	end
	spots[part] = nil
end
CollectionService:GetInstanceAddedSignal("Critter"):Connect(addSpot)
CollectionService:GetInstanceRemovedSignal("Critter"):Connect(dropSpot)
for _, part in CollectionService:GetTagged("Critter") do
	addSpot(part)
end

local function stepSpots(dt, eye)
	local built = false
	for part, spot in spots do
		local distance = (part.Position - eye).Magnitude
		if not spot.rig then
			if distance < NEAR and not built then
				built = true -- one a frame, so walking into town never stutters
				local name = part:GetAttribute("Beast")
				spot.rig = Beasts.new(name, Config.Creatures[name].scale * (part:GetAttribute("Grow") or 1), workspace, part:GetAttribute("Form"), { hat = part:GetAttribute("Hat") })
				Build.aura(spot.rig.model, name)
				Beasts.place(spot.rig, part.CFrame)
			end
		elseif distance > FAR then
			spot.rig.model:Destroy()
			spot.rig = nil
		else
			local now = os.clock()
			if now > spot.nextShow then
				spot.nextShow = now + math.random(7, 20)
				if math.random() < 0.6 then
					Beasts.attack(spot.rig)
				else
					Beasts.jump(spot.rig, 2)
				end
			end
			Beasts.advance(spot.rig, dt, false)
			-- far ones move at half rate
			spot.skip = distance > 60 and not spot.skip
			if not spot.skip then
				Beasts.place(spot.rig, part.CFrame)
			end
		end
	end
end

function Beasts.step(dt, eye, guardian)
	stepCompanions(dt, eye, guardian)
	stepSpots(dt, eye)
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moving)
		table.clear(frames)
	end
end

return Beasts
