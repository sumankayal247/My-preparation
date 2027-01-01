-- "Talk", "Grab" and the like, in the game's own style: a round key or tap badge and a dark plate.
local ProximityPromptService = game:GetService("ProximityPromptService")

local Kit = require(script.Parent.Kit)

local ICONS = { Talk = "📜", Grab = "🥚", Open = "💎", Change = "🐾", Upgrade = "🏠", Travel = "🗺" }

return function(player)
	local playerGui = player:WaitForChild("PlayerGui")
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		local gui = Kit.make("BillboardGui", nil, { Name = "Prompt", Adornee = prompt.Parent, AlwaysOnTop = true, Active = true, ResetOnSpawn = false, LightInfluence = 0, Size = UDim2.fromOffset(210, 60), SizeOffset = Vector2.new(prompt.UIOffset.X / 210, prompt.UIOffset.Y / 60) })
		local b = Kit.make("TextButton", gui, { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		local plate = Kit.plate(b, { Position = UDim2.fromOffset(28, 7), Size = UDim2.new(1, -34, 0, 46) }, Kit.GOLD, 2.5, Kit.ROUND)
		Kit.title(plate, { Position = UDim2.fromOffset(34, 6), Size = UDim2.new(1, -48, 0, 19), TextXAlignment = Enum.TextXAlignment.Left, Text = prompt.ActionText }, 1.5)
		Kit.text(plate, { Position = UDim2.fromOffset(34, 26), Size = UDim2.new(1, -48, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, Text = prompt.ObjectText, TextColor3 = Kit.MUTED })
		local badge = Kit.plate(b, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = Kit.GREEN, ZIndex = 2 }, Kit.GOLD, 3, Kit.ROUND)
		if input == Enum.ProximityPromptInputType.Touch then
			Kit.icon(badge, ICONS[prompt.ActionText:match("^%a+")] or "✨", { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84) })
		else
			local key = input == Enum.ProximityPromptInputType.Gamepad and prompt.GamepadKeyCode.Name:gsub("^Button", "") or prompt.KeyboardKeyCode.Name
			Kit.title(badge, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromScale(0.7, 0.52), Text = key }, 2)
		end
		-- holding fills a line along the plate
		local fill = prompt.HoldDuration > 0 and Kit.bar(plate, UDim2.new(0, 34, 1, -3), UDim2.new(1, -60, 0, 6), Kit.GREEN) or nil
		local held = false
		b.InputBegan:Connect(function(touch)
			if (touch.UserInputType == Enum.UserInputType.Touch or touch.UserInputType == Enum.UserInputType.MouseButton1) and touch.UserInputState ~= Enum.UserInputState.Change then
				held = true
				prompt:InputHoldBegin()
			end
		end)
		b.InputEnded:Connect(function(touch)
			if held and (touch.UserInputType == Enum.UserInputType.Touch or touch.UserInputType == Enum.UserInputType.MouseButton1) then
				held = false
				prompt:InputHoldEnd()
			end
		end)
		local links = {}
		local tween
		local function slide(size, seconds)
			if fill then
				if tween then
					tween:Cancel()
				end
				tween = game:GetService("TweenService"):Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = size })
				tween:Play()
			end
		end
		table.insert(links, prompt.PromptButtonHoldBegan:Connect(function()
			slide(UDim2.fromScale(1, 1), prompt.HoldDuration)
		end))
		table.insert(links, prompt.PromptButtonHoldEnded:Connect(function()
			slide(UDim2.fromScale(0, 1), 0.1)
		end))
		gui.Parent = playerGui
		Kit.pop(plate)
		Kit.pop(badge)
		prompt.PromptHidden:Wait()
		if held then
			prompt:InputHoldEnd()
		end
		for _, link in links do
			link:Disconnect()
		end
		gui:Destroy()
	end)
end
