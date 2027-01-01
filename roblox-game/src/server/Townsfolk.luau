-- The people in town: real avatars, dressed in clothes and hair made by Roblox.
-- They only stand here; each player's device moves them (client/People).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local World = require(game:GetService("ReplicatedStorage").Shared.World)

local rgb = Color3.fromRGB
local LOOKS = {
	shop = { skin = rgb(238, 196, 164), HairAccessory = "2956239660", NeckAccessory = "376527115", Shirt = 398634295, Pants = 398634487, HeightScale = 0.98, WidthScale = 0.84, BodyTypeScale = 0.55 },
	quests = { skin = rgb(160, 108, 76), HairAccessory = "376548738", Face = 31117267, Shirt = 144076358, Pants = 398633812, HeightScale = 1.05, WidthScale = 1, BodyTypeScale = 0.6 },
	smith = { skin = rgb(190, 132, 96), HairAccessory = "376527350", Face = 31117267, Shirt = 398635081, Pants = 382537569, HeightScale = 1.02, WidthScale = 1, BodyTypeScale = 0.6 },
	train = { skin = rgb(214, 158, 118), HairAccessory = "80922154", Shirt = 382537702, Pants = 382538503, HeightScale = 1.03, WidthScale = 0.94, BodyTypeScale = 0.5 },
}

local Townsfolk = {}

local function describe(look)
	local d = Instance.new("HumanoidDescription")
	for key, value in look do
		if key == "skin" then
			for _, limb in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" } do
				d[limb] = value
			end
		else
			d[key] = value
		end
	end
	return d
end

local function settle(spot, opens)
	local npc = World.Npcs[opens]
	for try = 1, 6 do
		local ok, model = pcall(Players.CreateHumanoidModelFromDescription, Players, describe(LOOKS[opens]), Enum.HumanoidRigType.R15)
		if ok and model then
			model.Name = npc.name
			local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
			for _, item in model:GetDescendants() do
				if item:IsA("LuaSourceContainer") or item:IsA("Sound") then
					item:Destroy()
				elseif item:IsA("BasePart") then
					item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
					item.Anchored = item == root
				end
			end
			humanoid.EvaluateStateMachine = false
			humanoid.BreakJointsOnDeath = false
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			if not humanoid:FindFirstChildOfClass("Animator") then
				Instance.new("Animator").Parent = humanoid
			end
			local ground = spot.CFrame * CFrame.new(0, -0.05, 0)
			model:PivotTo(ground * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
			model:SetAttribute("Opens", opens)
			model:AddTag("Person")
			model.Parent = workspace
			return
		end
		task.wait(4 * try) -- Roblox's avatar service was busy
	end
	warn("nobody came to stand at " .. opens)
end

function Townsfolk.start()
	for _, spot in CollectionService:GetTagged("Npc") do
		task.spawn(settle, spot, spot:GetAttribute("Opens"))
	end
end

return Townsfolk
