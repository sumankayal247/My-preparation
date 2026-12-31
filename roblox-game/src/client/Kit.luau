-- The look of every screen: night-blue lacquer, gold trim, chunky buttons that press in, and one
-- sheet of icons. (Icon art: Microsoft Fluent Emoji, MIT licence.)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)

local rgb = Color3.fromRGB
local Kit = {
	INK = rgb(24, 18, 44), NIGHT = rgb(44, 37, 82), CARD = rgb(68, 59, 116), PAPER = rgb(255, 250, 238), MUTED = rgb(196, 190, 230),
	GOLD = rgb(255, 205, 88), GREEN = rgb(94, 204, 78), RED = rgb(238, 82, 88), BLUE = rgb(84, 158, 255), PINK = rgb(214, 120, 255), ORANGE = rgb(255, 146, 60), GREY = rgb(112, 105, 150),
	TITLE = Enum.Font.LuckiestGuy, BODY = Enum.Font.FredokaOne,
	CENTER = Vector2.new(0.5, 0.5), ROUND = UDim.new(1, 0),
}
local INK, WHITE, BLACK = Kit.INK, Color3.new(1, 1, 1), Color3.new()

-- the order of tools/make_icons.mjs, six to a row
local CELL = 170
local ORDER = { "💰", "🐾", "👑", "⚔", "👥", "⭐", "❤", "💨", "💥", "⚡", "🔥", "🌿", "🌀", "🌑", "🍀", "🗡", "🛡", "🔮", "👻", "🧗", "🔒", "🎁", "👍", "🥚", "🌙", "☀", "🏆", "🎯", "💪", "📜", "💀", "🏠", "✨", "💎", "✅", "⚠" }
local cells = {}
for i, symbol in ORDER do
	cells[symbol] = Vector2.new((i - 1) % 6, (i - 1) // 6) * CELL
end

function Kit.make(class, parent, props)
	local item = Instance.new(class)
	for key, value in props or {} do
		item[key] = value
	end
	item.Parent = parent
	return item
end
local make = Kit.make

function Kit.round(item, radius)
	make("UICorner", item, { CornerRadius = radius or UDim.new(0, 12) })
	return item
end
local round = Kit.round

function Kit.outline(item, color, thickness)
	return make("UIStroke", item, { Color = color or INK, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- darkens or tints whatever colour is underneath, from top to bottom
function Kit.shade(item, top, bottom, turn)
	return make("UIGradient", item, { Rotation = turn or 90, Color = ColorSequence.new(top, bottom) })
end

-- a metal edge that catches the light twice
function Kit.trim(item, color, thickness)
	local stroke = Kit.outline(item, WHITE, thickness or 3)
	color = color or Kit.GOLD
	make("UIGradient", stroke, { Rotation = 65, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color:Lerp(WHITE, 0.55)), ColorSequenceKeypoint.new(0.35, color), ColorSequenceKeypoint.new(0.6, color:Lerp(rgb(110, 50, 30), 0.5)),
		ColorSequenceKeypoint.new(0.8, color), ColorSequenceKeypoint.new(1, color:Lerp(WHITE, 0.35)),
	}) })
	return stroke
end
function Kit.retrim(stroke, color)
	stroke:FindFirstChildOfClass("UIGradient"):Destroy()
	local again = Kit.trim(stroke.Parent, color, stroke.Thickness)
	stroke:Destroy()
	return again
end

-- a deep, rich version of a colour, for the ground under light letters
function Kit.deep(color)
	local hue = color:ToHSV()
	return Color3.fromHSV((hue - 0.018) % 1, 0.68, 0.58)
end

function Kit.text(parent, props)
	local t = make("TextLabel", parent, { BackgroundTransparency = 1, Font = Kit.BODY, TextColor3 = Kit.PAPER, TextScaled = true })
	for key, value in props do
		t[key] = value
	end
	return t
end

-- big letters with a dark edge
function Kit.title(parent, props, thickness)
	local t = Kit.text(parent, props)
	t.Font = Kit.TITLE
	make("UIStroke", t, { Color = INK, Thickness = thickness or 2 })
	return t
end
function Kit.fade(label, hidden, seconds)
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if seconds then
		TweenService:Create(label, TweenInfo.new(seconds), { TextTransparency = hidden }):Play()
		TweenService:Create(stroke, TweenInfo.new(seconds), { Transparency = hidden }):Play()
	else
		label.TextTransparency, stroke.Transparency = hidden, hidden
	end
end

function Kit.pop(item)
	local scale = item:FindFirstChildOfClass("UIScale") or make("UIScale", item)
	scale.Scale = 0.7
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

function Kit.icon(parent, symbol, props)
	local image = make("ImageLabel", parent, { BackgroundTransparency = 1, Image = Config.Textures.Icons, ImageRectSize = Vector2.new(CELL, CELL), ScaleType = Enum.ScaleType.Fit })
	for key, value in props or {} do
		image[key] = value
	end
	Kit.setIcon(image, symbol)
	return image
end
function Kit.setIcon(image, symbol)
	image.Visible = cells[symbol] ~= nil
	image.ImageRectOffset = cells[symbol] or Vector2.zero
end

-- "💰 80" becomes "💰" and "80"; text without a known icon comes back whole
function Kit.split(message)
	for symbol in cells do
		if message:sub(1, #symbol) == symbol then
			return symbol, (message:sub(#symbol + 1):gsub("^\u{FE0F}", ""):gsub("^%s+", ""))
		end
	end
	return nil, message
end

-- a button with a thick lower lip that sinks when touched ---------------------

local faces = setmetatable({}, { __mode = "k" })
function Kit.button(parent, props, message, color, radius)
	local b = make("TextButton", parent, { Text = "", AutoButtonColor = false, BorderSizePixel = 0 })
	for key, value in props do
		b[key] = value
	end
	radius = radius or UDim.new(0, 10)
	round(b, radius)
	Kit.outline(b, INK, 2)
	local face = round(make("Frame", b, { Name = "Face", Size = UDim2.new(1, 0, 1, -4), BorderSizePixel = 0 }), radius)
	Kit.shade(face, WHITE, rgb(196, 190, 205))
	local shine = round(make("Frame", face, { Position = UDim2.fromOffset(3, 2), Size = UDim2.new(1, -6, 0.42, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.74, BorderSizePixel = 0 }), radius)
	local label = Kit.title(face, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.new(1, -12, 0.62, 0), TextColor3 = WHITE, ZIndex = 2 }, 1.5)
	make("UITextSizeConstraint", label, { MaxTextSize = 19 })
	local image = Kit.icon(face, nil, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(0.8, 0, 0.8, 0), SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 2 })
	faces[b] = { face = face, label = label, image = image, shine = shine, on = true }
	local function press(down)
		face.Position = UDim2.fromOffset(0, down and faces[b].on and 3 or 0)
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			press(true)
		end
	end)
	b.InputEnded:Connect(function()
		press(false)
	end)
	Kit.dress(b, message, color or Kit.GREEN)
	return b
end

function Kit.dress(b, message, color, off)
	local f = faces[b]
	if message then
		local symbol, rest = Kit.split(message)
		f.label.Text = rest
		Kit.setIcon(f.image, symbol)
		f.label.Position = UDim2.new(0.5, symbol and rest ~= "" and 13 or 0, 0.5, 1)
		f.label.Size = UDim2.new(1, symbol and -44 or -12, 0.62, 0)
		local alone = rest == ""
		f.image.AnchorPoint, f.image.Position = Vector2.new(alone and 0.5 or 0, 0.5), UDim2.new(alone and 0.5 or 0, alone and 0 or 6, 0.5, 0)
	end
	if color then
		f.on = not off
		f.face.BackgroundColor3 = color
		b.BackgroundColor3 = color:Lerp(BLACK, 0.5)
		f.shine.Visible = not off
		f.label.TextTransparency = off and 0.25 or 0
	end
end

-- a square button with a large picture and its name along the bottom edge
function Kit.tile(parent, props, symbol, name, color)
	local b = Kit.button(parent, props, "", color, UDim.new(0, 14))
	local f = faces[b]
	Kit.setIcon(f.image, symbol)
	f.image.AnchorPoint, f.image.Position, f.image.Size = Kit.CENTER, UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.74, 0.74)
	Kit.title(b, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.new(1, 4, 0, 15), Text = name, ZIndex = 3 }, 2)
	return b
end

-- a round button for fighting; returns the button, its picture, its words and a function that
-- covers a share of it from the bottom
function Kit.orb(parent, size, color, symbol)
	local b = round(make("TextButton", parent, { AnchorPoint = Kit.CENTER, Size = UDim2.fromOffset(size, size), BackgroundColor3 = color, Text = "", AutoButtonColor = true }), Kit.ROUND)
	Kit.shade(b, rgb(255, 255, 255), rgb(150, 140, 170))
	Kit.trim(b, Kit.GOLD, 4)
	local rim = round(make("Frame", b, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 }), Kit.ROUND)
	Kit.outline(rim, INK, 2).Transparency = 0.45
	round(make("Frame", b, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.07), Size = UDim2.fromScale(0.66, 0.34), BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0 }), Kit.ROUND)
	local image = Kit.icon(b, symbol, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.66, 0.66), ZIndex = 2 })
	local cover = round(make("Frame", b, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 3, Visible = false }), Kit.ROUND)
	local edge = make("UIGradient", cover, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.495, 1), NumberSequenceKeypoint.new(0.505, 0.3), NumberSequenceKeypoint.new(1, 0.3) }) })
	local note = Kit.title(b, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.86), Size = UDim2.fromScale(1.1, 0.24), Text = "", ZIndex = 4 }, 2)
	note.Font = Kit.BODY -- in the title letters "5s" reads as 55
	return b, image, note, function(share)
		share = math.clamp(share, 0, 1)
		cover.Visible = share > 0
		edge.Offset = Vector2.new(0, 0.5 - share)
	end
end

function Kit.bar(parent, position, size, color)
	local back = round(make("Frame", parent, { Position = position, Size = size, BackgroundColor3 = INK, BorderSizePixel = 0 }), Kit.ROUND)
	Kit.outline(back, INK, 1.5)
	local fill = round(make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BorderSizePixel = 0 }), Kit.ROUND)
	Kit.shade(fill, WHITE, rgb(170, 160, 180))
	return fill
end

-- a dark plate with a coloured metal edge
function Kit.plate(parent, props, color, thickness, radius)
	local frame = round(make("Frame", parent, { BackgroundColor3 = Kit.CARD, BorderSizePixel = 0 }), radius or UDim.new(0, 14))
	for key, value in props do
		frame[key] = value
	end
	Kit.shade(frame, WHITE, rgb(128, 118, 150))
	return frame, Kit.trim(frame, color, thickness or 2.5)
end

-- a whole window: returns the frame, its heading, its picture and its close button
function Kit.window(gui, most)
	local frame = Kit.plate(gui, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.86, 0.84), BackgroundColor3 = rgb(62, 52, 112), Visible = false, Active = true, ZIndex = 3 }, Kit.GOLD, 4, UDim.new(0, 18))
	make("UISizeConstraint", frame, { MaxSize = most })
	-- the world and the rest of the screen step back while a window is open
	local dim = make("Frame", gui, { Name = "Dim", Position = UDim2.fromOffset(-100, -100), Size = UDim2.new(1, 200, 1, 200), BackgroundColor3 = INK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, ZIndex = 2 })
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		dim.Visible = frame.Visible
	end)
	local head = round(make("Frame", frame, { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = rgb(132, 92, 214), BorderSizePixel = 0 }), UDim.new(0, 18))
	make("UIGradient", head, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) }) })
	local line = make("Frame", frame, { Position = UDim2.new(0, 14, 0, 46), Size = UDim2.new(1, -28, 0, 2), BackgroundColor3 = Kit.GOLD, BorderSizePixel = 0 })
	make("UIGradient", line, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.9) }) })
	local picture = Kit.icon(frame, nil, { Position = UDim2.fromOffset(8, -8), Size = UDim2.fromOffset(56, 56), ZIndex = 2 })
	local heading = Kit.title(frame, { Position = UDim2.fromOffset(68, 11), Size = UDim2.new(1, -130, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 2 })
	local shut = Kit.button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 6, 0, -8), Size = UDim2.fromOffset(46, 44), ZIndex = 4 }, "X", Kit.RED, UDim.new(0, 14))
	return frame, heading, picture, shut
end

-- slow turning rays behind something special
function Kit.rays(parent, color, size, props)
	local holder = make("Frame", parent, { BackgroundTransparency = 1, AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size) })
	for key, value in props or {} do
		holder[key] = value
	end
	for i = 1, 7 do
		local ray = make("Frame", holder, { AnchorPoint = Kit.CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.09, 1), Rotation = i * 180 / 7, BackgroundColor3 = color, BorderSizePixel = 0 })
		make("UIGradient", ray, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(0.65, 0.55), NumberSequenceKeypoint.new(1, 1) }) })
	end
	return holder
end

return Kit
