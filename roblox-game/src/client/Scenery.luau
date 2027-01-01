-- Grows the wild around this player: trees, rocks and grass of the squares nearby (shared/Nature),
-- a few at a time so nothing stutters, and puts far ones away again. Phones see a little less far.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Nature = require(ReplicatedStorage.Shared.Nature)
require(ReplicatedStorage.Shared.World) -- tells Zones which ground is level

local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local CELL = Nature.CELL
local island = workspace:WaitForChild("Island")

-- kind: what to ask Nature for, and how far it is seen
local LAYERS = {
	{ list = Nature.tall, far = phone and 290 or 430, grown = {} },
	{ list = Nature.small, far = phone and 90 or 150, grown = {} },
}
local Scenery = { built = 0 }
local queue = {} -- squares still to grow, nearest first
local gone = {} -- squares left behind, cleared one a frame
local lastX, lastZ

local function distance(x, z, cx, cz)
	local dx = math.max(cx * CELL - x, x - (cx + 1) * CELL, 0)
	local dz = math.max(cz * CELL - z, z - (cz + 1) * CELL, 0)
	return math.sqrt(dx * dx + dz * dz)
end

local function survey(eye)
	table.clear(queue)
	for _, layer in LAYERS do
		for key, square in layer.grown do
			if distance(eye.X, eye.Z, square.cx, square.cz) > layer.far + CELL then
				Scenery.built -= square.done
				table.insert(gone, square.model)
				layer.grown[key] = nil
			end
		end
		for cx = (eye.X - layer.far) // CELL, (eye.X + layer.far) // CELL do
			for cz = (eye.Z - layer.far) // CELL, (eye.Z + layer.far) // CELL do
				local off = distance(eye.X, eye.Z, cx, cz)
				local square = layer.grown[cx * 1000 + cz]
				if off < layer.far and not (square and square.items and square.done >= #square.items) then
					table.insert(queue, { layer = layer, cx = cx, cz = cz, off = off })
				end
			end
		end
	end
	table.sort(queue, function(a, b)
		return a.off < b.off
	end)
end

-- spends at most this many seconds growing
local function grow(budget)
	local ends = os.clock() + budget
	while queue[1] and os.clock() < ends do
		local want = queue[1]
		local key = want.cx * 1000 + want.cz
		local square = want.layer.grown[key]
		if not square then
			local model = Instance.new("Model")
			model.Name = "Grown"
			model.Parent = island
			square = { cx = want.cx, cz = want.cz, model = model, done = 0 }
			want.layer.grown[key] = square
			square.items = want.layer.list(want.cx, want.cz)
		end
		while square.done < #square.items and os.clock() < ends do
			square.done += 1
			Scenery.built += 1
			Nature.place(square.items[square.done], square.model)
		end
		if square.done >= #square.items then
			table.remove(queue, 1)
		end
	end
end

function Scenery.step(eye)
	if not lastX or (eye.X - lastX) ^ 2 + (eye.Z - lastZ) ^ 2 > 24 ^ 2 then
		lastX, lastZ = eye.X, eye.Z
		survey(eye)
	end
	local old = table.remove(gone)
	if old then
		old:Destroy()
	end
	if queue[1] then
		-- hurry when something close is missing: on arrival, or after travelling
		grow(queue[1].off < 110 and 0.006 or phone and 0.0015 or 0.0025)
	end
end

-- everything around a place at once, for the moment before it is first seen
function Scenery.fill(eye, seconds)
	survey(eye)
	lastX, lastZ = eye.X, eye.Z
	grow(seconds)
end
function Scenery.ready()
	return not queue[1] or queue[1].off > 140
end

RunService.RenderStepped:Connect(function()
	Scenery.step(workspace.CurrentCamera.CFrame.Position)
end)

return Scenery
