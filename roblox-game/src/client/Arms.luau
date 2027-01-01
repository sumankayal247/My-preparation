-- The player's own attack: the button, the swing of the arm, and everyone's blades leaving arcs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Combat = require(ReplicatedStorage.Shared.Combat)
local Beasts = require(script.Parent.Beasts)
local Moves = require(script.Parent.Moves)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer
local Arms = { holding = false }
local FLAT = Vector3.new(1, 0, 1)
-- Roblox's own R15 movements: the raised arm, and two cuts that take turns
local HOLD, CUTS = "rbxassetid://507768375", { "rbxassetid://522635514", "rbxassetid://522638767" }
local REPEAT = 0.02 -- after the weapon is ready again
local tracks, body = {}, nil
local ready, turn = 0, 0

local function load(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	body = character
	table.clear(tracks)
	for name, id in { hold = HOLD, CUTS[1], CUTS[2] } do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(animator.LoadAnimation, animator, animation)
		if ok then
			track.Priority = name == "hold" and Enum.AnimationPriority.Action or Enum.AnimationPriority.Action2
			track.Looped = name == "hold"
			tracks[name] = track
		end
	end
	if tracks.hold then
		tracks.hold:Play(0.2)
	end
end

-- the arc a blade draws, in the colour of the weapon; better ones draw bigger and brighter
local function arc(other, root, count)
	local info = Combat.Weapons[other:GetAttribute("Weapon") or Combat.STARTER] or Combat.Weapons[Combat.STARTER]
	local kind = info.kind
	local size = (kind == "pole" and 9 or kind == "heavy" and 7.5 or 6.5) + info.tier * 0.35
	local tilt = kind == "heavy" and 1.2 or (count % 2 == 0 and 0.45 or -0.45)
	Moves.slash(root.Position + root.CFrame.LookVector * (kind == "pole" and 4.2 or 3) + Vector3.new(0, 0.4, 0), root.CFrame.LookVector, info.glow, size, tilt, 0.1)
	if info.tier >= 4 then -- and sparks fly off the rare ones
		Moves.puff(root.Position + root.CFrame.LookVector * 3.5, info.glow, 2 + info.tier, { size = 0.5, grow = 0.4, speed = 9, light = 1, thin = 0.1, life = 0.4 })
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
	ready = now + kind.every
	turn += 1
	if body ~= character then
		load(character)
	end
	local track = tracks[kind == Combat.Kinds.pole and 2 or turn % 2 + 1] or tracks[1]
	if track then
		track:Play(0.05, 1, math.clamp(0.62 / kind.every, 0.8, 1.5))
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
	play("dodge", root.Position, 0.35, kind == Combat.Kinds.heavy and 0.8 or 1.25)
	arc(player, root, turn)
	send()
	return true
end

-- other players' swings
local seen = {}
RunService.Heartbeat:Connect(function()
	local character = player.Character
	if character and body ~= character then
		load(character)
	end
	local mine = character and character:FindFirstChild("HumanoidRootPart")
	for _, other in Players:GetPlayers() do
		local count = other:GetAttribute("Swing")
		if other ~= player and count ~= seen[other] then
			local first = seen[other] == nil
			seen[other] = count
			local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if not first and root and mine and (root.Position - mine.Position).Magnitude < 90 and not other:GetAttribute("Invisible") then
				arc(other, root, count)
			end
		end
	end
end)
Players.PlayerRemoving:Connect(function(other)
	seen[other] = nil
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
