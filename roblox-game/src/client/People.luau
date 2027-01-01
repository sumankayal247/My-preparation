-- Brings the townsfolk to life: they breathe, wave when you come near and turn to face you.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
-- Roblox's own R15 movements
local MOVES = { idle = "rbxassetid://507766666", wave = "rbxassetid://507770239", point = "rbxassetid://507770453" }
local people = {}

local function add(model)
	task.spawn(function()
		local humanoid = model:WaitForChild("Humanoid", 20)
		local root = model:WaitForChild("HumanoidRootPart", 20)
		local animator = humanoid and humanoid:WaitForChild("Animator", 20)
		if not root or not animator or not model.Parent then
			return
		end
		local person = { home = root.CFrame, yaw = 0, next = 0 }
		for name, id in MOVES do
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			local ok, track = pcall(animator.LoadAnimation, animator, animation)
			if ok then
				track.Looped = name == "idle"
				track.Priority = name == "idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Action
				person[name] = track
			end
		end
		if person.idle then
			person.idle:Play(0)
		end
		people[model] = person
	end)
end
CollectionService:GetInstanceAddedSignal("Person"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Person"):Connect(function(model)
	people[model] = nil
end)
for _, model in CollectionService:GetTagged("Person") do
	add(model)
end

local function act(person, name)
	if person[name] then
		person[name]:Play(0.25)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for model, person in people do
		local want, distance = 0, math.huge
		if mine then
			local offset = person.home:PointToObjectSpace(mine.Position)
			distance = offset.Magnitude
			if distance < 24 then -- as far as someone at a stall would turn
				want = math.clamp(math.atan2(-offset.X, -offset.Z), -1.1, 1.1)
			end
		end
		if distance > 150 then
			continue
		end
		local before = person.yaw
		person.yaw += (want - before) * (1 - math.exp(-5 * dt))
		if math.abs(person.yaw - before) > 1e-4 then
			model:PivotTo(person.home * CFrame.Angles(0, person.yaw, 0))
		end
		local near, now = distance < 17, os.clock()
		if near and not person.near and now > person.next then
			person.next = now + 12
			act(person, "wave")
		elseif near and now > person.next then -- keeps the talk going
			person.next = now + 9 + math.random() * 8
			act(person, "point")
		end
		person.near = near
	end
end)

return people
