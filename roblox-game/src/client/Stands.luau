-- Choosing who is on show: a prompt at each of your own stands, and at your place on the podium.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Hud = require(script.Parent.Hud)
local Ranking = require(script.Parent.Ranking)
local play = require(script.Parent.Sounds)

local player = Players.LocalPlayer

local function offer(part, words, reach, place, mine)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Prompts
	prompt.ActionText = "Change beast"
	prompt.ObjectText = words
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	prompt.Triggered:Connect(function()
		play("swap")
		Hud.pick(place)
	end)
	local function check()
		prompt.Enabled = mine()
	end
	part.AttributeChanged:Connect(check)
	check()
end

local function addStand(part)
	local slot = part:GetAttribute("Slot")
	offer(part, `Stand {slot}`, 8, tostring(slot), function()
		return part:GetAttribute("Owner") == player.UserId
	end)
end
CollectionService:GetInstanceAddedSignal("Stand"):Connect(addStand)
for _, part in CollectionService:GetTagged("Stand") do
	addStand(part)
end
for i, place in Ranking.places do
	offer(place.sign, `Your podium, place {i}`, 11, "podium", function()
		return place.sign:GetAttribute("Mine") == true
	end)
end

return offer
