-- The player's own attack: the button, and the swing of everyone's body and blade (poses in shared/Swings).
-- Each device moves the joints itself, just after Roblox's own walking and standing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Shared.Combat)
local Swings = require(ReplicatedStorage.Shared.Swings)
local Beasts = require(script.Parent.Beasts)
local Moves = require(script.Parent.Moves)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local Arms = { holding = false }
local FLAT = Vector3.new(1, 0, 1)
local REPEAT = 0.02 -- after the weapon is ready again
local SETTLE = 0.3 -- seconds from the end of a swing back to rest
local NEAR = 90
local ready, turn = 0, 0

-- every joint and the part that holds it
local JOINTS = { Root = "LowerTorso", Waist = "UpperTorso", Neck = "Head" }
for _, side in { "Left", "Right" } do
	for joint, part in { Shoulder = "UpperArm", Elbow = "LowerArm", Wrist = "Hand", Hip = "UpperLeg", Knee = "LowerLeg", Ankle = "Foot" } do
		JOINTS[side .. joint] = side .. part
	end
end

-- which weapon it is, and its trail; asked again before every swing, as pieces may arrive late
local function know(rig, other)
	local id = other:GetAttribute("Weapon")
	rig.info = Combat.Weapons[id] or Combat.Weapons[Combat.STARTER]
	rig.style = Swings.style(Combat.Weapons[id] and id or Combat.STARTER, rig.info.kind)
	local low, tip = rig.weapon:FindFirstChild("Low", true), rig.weapon:FindFirstChild("Tip", true)
	if rig.trail or not low or not tip then
		return
	end
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = low, tip
	trail.Color = ColorSequence.new(rig.info.glow, rig.info.glow:Lerp(Color3.new(1, 1, 1), 0.4))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = 0.13 + rig.info.tier * 0.008
	trail.LightEmission, trail.LightInfluence = 0.8, 0
	trail.MinLength = 0.02
	trail.Enabled = false
	trail.Parent = rig.weapon
	rig.trail, rig.tip = trail, tip
end

-- reads a body: its joints, their places, and the weapon in the hand. nil until all of it is there
local function read(character, other)
	local humanoid, weapon = character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("Weapon")
	local hand = character:FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGripAttachment")
	if not humanoid or not weapon or not hand then
		return nil
	end
	local rig = { character = character, humanoid = humanoid, weapon = weapon, joints = {}, last = {}, base = {}, held = 0, still = 1 }
	local g = { hold = (grip and grip.CFrame or CFrame.new(0, -0.15, 0) * CFrame.Angles(-math.pi / 2, 0, 0)) * CFrame.Angles(0, math.pi / 2, 0) * Swings.LEAN }
	for name, part in JOINTS do
		local holder = character:FindFirstChild(part)
		local joint = holder and holder:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then
			g[name] = { joint.C0, joint.C1 }
		elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
			g[name] = { joint.Attachment0.CFrame, joint.Attachment1.CFrame }
		else
			return nil
		end
		rig.joints[name] = joint
	end
	rig.g = g
	know(rig, other)
	rig.pose = Swings.Hold[rig.style]
	return rig
end

local rigs = {}
local function rigOf(other)
	local character, rig = other.Character, rigs[other]
	if not character then
		rigs[other] = nil
		return nil
	end
	-- a new body or a new weapon; clothes that load late change the joints too
	if not rig or rig.character ~= character or rig.weapon.Parent ~= character or rig.joints.RightWrist.Parent ~= character:FindFirstChild("RightHand") then
		rig = read(character, other)
		rigs[other] = rig
	end
	return rig
end

local function start(rig, other, count, seconds)
	know(rig, other)
	rig.cut, rig.from, rig.began, rig.seconds = Swings.cut(rig.style, count), rig.pose, os.clock(), seconds
	rig.struck = false
end

local EASE = Enum.EasingStyle.Sine
local REST = { [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Ragdoll] = true }

-- poses one body, over whatever Roblox's own walking and standing did this frame
local function move(rig, dt)
	local hold, blowing = Swings.Hold[rig.style], false
	if rig.cut then
		local x = (os.clock() - rig.began) / rig.seconds
		if x <= 1 then
			rig.pose = Swings.at(rig.cut, x, rig.from)
			blowing = x >= rig.cut.from and x <= rig.cut.to
			if x >= rig.cut.from and not rig.struck then
				rig.struck = true
				play("dodge", rig.character:GetPivot().Position, 0.35, rig.style == "heavy" and 0.8 or 1.25)
				if rig.tip and rig.info.tier >= 4 then -- sparks fly off the rare ones
					Moves.puff(rig.tip.WorldPosition, rig.info.glow, 2 + rig.info.tier, { size = 0.5, grow = 0.4, speed = 9, light = 1, thin = 0.1, life = 0.4 })
				end
			end
		else
			local back = (x - 1) * rig.seconds / SETTLE
			if back < 1 then
				rig.pose = Swings.mix(rig.cut[#rig.cut].pose, hold, TweenService:GetValue(back, EASE, Enum.EasingDirection.InOut))
			else
				rig.cut, rig.pose = nil, hold
			end
		end
	end
	if rig.trail and rig.trail.Enabled ~= blowing then
		rig.trail.Enabled = blowing
	end
	local free = not REST[rig.humanoid:GetState()] and not rig.character:FindFirstChild("CarriedEgg")
	rig.held += math.clamp((free and 1 or 0) - rig.held, -dt * 6, dt * 6)
	local still = rig.humanoid.MoveDirection.Magnitude < 0.1 and rig.humanoid.FloorMaterial ~= Enum.Material.Air
	rig.still += math.clamp((still and 1 or 0) - rig.still, -dt * 8, dt * 8)
	local p = rig.pose
	for name, turned in Swings.joints(p, rig.g, Swings.Second[rig.style]) do
		local weight = rig.held * (Swings.Legs[name] and p.all * rig.still or Swings.Body[name] and p.all or 0.85 + 0.15 * p.all)
		local joint = rig.joints[name]
		local was = joint.Transform
		if rig.last[name] ~= was then -- Roblox moved it; when it skips a frame, start from the same place again
			rig.base[name] = was
		end
		if weight > 0.001 then
			joint.Transform = rig.base[name]:Lerp(turned, weight)
			rig.last[name] = joint.Transform
		else
			rig.last[name] = nil
		end
	end
end

-- carried out at once on this screen; the server decides what it hits
function Arms.swing(send)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if now < ready or not root or not humanoid or humanoid.Health <= 0 or character:FindFirstChild("CarriedEgg") or player:GetAttribute("Duel") then
		return false
	end
	local kind = Combat.Kinds[Combat.Weapons[player:GetAttribute("Weapon") or Combat.STARTER].kind]
	turn = now - ready > 1 and 1 or turn + 1 -- after a pause, the first cut again
	ready = now + kind.every
	local rig = rigOf(player)
	if rig then
		start(rig, player, turn, kind.every)
	end
	-- turn to the foe, and step in when it's a little too far
	local prey = Beasts.prey and Beasts.prey(root.Position)
	if prey then
		local way = (prey.at - root.Position) * FLAT
		local gap = way.Magnitude - prey.scale * 1.6
		if way.Magnitude > 0.5 and gap < kind.reach + 5 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + way)
			if gap > 4 and not root.Anchored then
				root.AssemblyLinearVelocity = way.Unit * math.min(gap * 5, 46) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
			end
		end
	end
	send()
	return true
end

-- everyone near, each frame
local seen = {}
RunService.PreSimulation:Connect(function(dt)
	local character = player.Character
	local mine = character and character:FindFirstChild("HumanoidRootPart")
	if not mine then
		return
	end
	for _, other in Players:GetPlayers() do
		local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		local rig = root and (root.Position - mine.Position).Magnitude < NEAR and rigOf(other)
		local count = other:GetAttribute("Swing")
		if other ~= player and count ~= seen[other] then
			if rig and seen[other] and not other:GetAttribute("Invisible") then
				start(rig, other, count, Combat.Kinds[rig.info.kind].every)
			end
			seen[other] = count
		end
		if rig then
			move(rig, dt)
		end
	end
end)
Players.PlayerRemoving:Connect(function(other)
	seen[other], rigs[other] = nil, nil
end)

-- keeps swinging for as long as the button, mouse or trigger is held
function Arms.bind(button, try)
	local function start()
		if Arms.holding then
			return
		end
		Arms.holding = true
		task.spawn(function()
			while Arms.holding do
				try()
				task.wait(math.max(ready - os.clock(), 0) + REPEAT)
			end
		end)
	end
	local pressed
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = input
			start()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, used)
		if not used and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2) and button.Visible then
			pressed = input
			start()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == pressed or input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
			Arms.holding = false
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		Arms.holding = false
	end)
end

return Arms
