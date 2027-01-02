-- How a body swings each sort of weapon: poses in degrees, and the joints they turn. Pure, so it can be tested and drawn offline.
-- Shoulder: out is the turn across the body (+ to the left), up lifts the arm forward (90 is level, 180 overhead),
-- roll turns the fist. elbow bends, wrist above 0 cocks the blade back. Waist: twist + to the left, bend forward, side + leans left.
-- left is how firmly the left hand holds the shaft; all how much of the body joins in (the rest keeps walking).
local Swings = {}
local sqrt, max, min, clamp, rad = math.sqrt, math.max, math.min, math.clamp, math.rad

local FIELDS = { "twist", "bend", "side", "out", "up", "roll", "elbow", "wrist", "lout", "lup", "lelbow", "step", "left", "all" }
local function pose(p)
	for _, field in FIELDS do
		p[field] = p[field] or 0
	end
	return p
end
-- a moment of a swing: everything joins in
local function key(t, p)
	p.all = p.all or 1
	return { t = t, pose = pose(p) }
end

-- the weapon leans forward in the fist, like a real grip
Swings.LEAN = CFrame.Angles(0, 0, rad(-35))

-- each cut: the wind-up, the blow (from `from` to `to`, when the blade leaves its trail) and the follow-through
local SWORD = {
	{ from = 0.2, to = 0.6, -- from the right shoulder down to the left hip
		key(0.24, { twist = -38, bend = -6, side = -5, out = -42, up = 138, roll = -35, elbow = 85, wrist = 20, lout = -10, lup = 45, lelbow = 60, step = -0.3 }),
		key(0.42, { twist = 8, bend = 8, side = 2, out = 0, up = 98, roll = -60, elbow = 18, wrist = -25, lout = 25, lup = 10, lelbow = 60, step = 0.8 }),
		key(0.58, { twist = 42, bend = 14, side = 6, out = 46, up = 56, roll = -70, elbow = 22, wrist = -40, lout = 35, lup = -35, lelbow = 50, step = 1 }),
		key(1, { twist = 34, bend = 8, side = 4, out = 50, up = 58, roll = -62, elbow = 55, wrist = -20, lout = 30, lup = -25, lelbow = 50, step = 0.7 }),
	},
	{ from = 0.2, to = 0.6, -- backhand, from the left hip up to the right
		key(0.22, { twist = 46, bend = 10, side = 6, out = 62, up = 66, roll = 40, elbow = 80, wrist = 10, lout = 25, lup = -20, lelbow = 60, step = 0.6 }),
		key(0.4, { twist = 2, bend = 5, out = 12, up = 84, roll = 72, elbow = 22, wrist = -30, lout = 20, lup = 15, lelbow = 60, step = 0.9 }),
		key(0.56, { twist = -40, bend = 0, side = -6, out = -62, up = 100, roll = 80, elbow = 14, wrist = -40, lout = -5, lup = 40, lelbow = 65, step = 0.6 }),
		key(1, { twist = -32, bend = -2, side = -4, out = -50, up = 108, roll = 50, elbow = 50, wrist = -10, lout = -5, lup = 40, lelbow = 65, step = 0.3 }),
	},
	{ from = 0.24, to = 0.64, -- straight down from overhead
		key(0.28, { twist = -18, bend = -14, out = -8, up = 170, roll = 0, elbow = 62, wrist = 5, lout = -5, lup = 70, lelbow = 50, step = -0.2 }),
		key(0.46, { twist = 6, bend = 14, out = 10, up = 104, roll = 0, elbow = 14, wrist = -25, lout = 20, lup = 10, lelbow = 60, step = 1 }),
		key(0.62, { twist = 16, bend = 22, out = 18, up = 54, roll = 0, elbow = 12, wrist = -35, lout = 30, lup = -40, lelbow = 45, step = 1.2 }),
		key(1, { twist = 8, bend = 14, out = 8, up = 42, roll = 0, elbow = 45, wrist = -15, lout = 20, lup = -25, lelbow = 45, step = 0.7 }),
	},
}
local HEAVY = {
	{ from = 0.28, to = 0.56, slam = true, -- both hands, over the head and into the ground
		key(0.3, { twist = -14, bend = -20, out = 14, up = 172, roll = 0, elbow = 88, wrist = 20, left = 1, step = -0.3 }),
		key(0.43, { twist = 4, bend = 12, out = 24, up = 104, roll = 0, elbow = 20, wrist = -20, left = 1, step = 0.9 }),
		key(0.55, { twist = 8, bend = 36, out = 26, up = 54, roll = 0, elbow = 12, wrist = -30, left = 1, step = 1.4 }),
		key(0.72, { twist = 8, bend = 34, out = 26, up = 55, roll = 0, elbow = 16, wrist = -28, left = 1, step = 1.4 }),
		key(1, { twist = 2, bend = 14, out = 20, up = 62, roll = 0, elbow = 50, wrist = 0, left = 1, step = 0.7 }),
	},
	{ from = 0.26, to = 0.6, -- a wide sweep from the right
		key(0.3, { twist = -58, bend = 4, side = -6, out = -6, up = 72, roll = -60, elbow = 62, wrist = 10, left = 1, step = -0.2 }),
		key(0.44, { twist = 0, bend = 10, out = 18, up = 76, roll = -78, elbow = 24, wrist = -25, left = 1, step = 0.9 }),
		key(0.58, { twist = 56, bend = 12, side = 6, out = 34, up = 72, roll = -82, elbow = 20, wrist = -35, left = 1, step = 1.1 }),
		key(1, { twist = 40, bend = 8, side = 4, out = 32, up = 66, roll = -60, elbow = 55, wrist = -10, left = 1, step = 0.6 }),
	},
}
local THRUST = { from = 0.24, to = 0.52, -- drawn back to the hip, then driven straight forward
	key(0.26, { twist = -42, bend = 4, out = 6, up = -38, roll = 0, elbow = 92, wrist = -18, left = 1, step = -0.4 }),
	key(0.46, { twist = 24, bend = 16, out = 14, up = 74, roll = 0, elbow = 12, wrist = -50, left = 0.6, step = 1.4 }),
	key(0.62, { twist = 24, bend = 16, out = 14, up = 72, roll = 0, elbow = 14, wrist = -50, left = 0.6, step = 1.4 }),
	key(1, { twist = -14, bend = 4, out = 6, up = 6, roll = 0, elbow = 70, wrist = -20, left = 1, step = 0.5 }),
}
local SWEEP = { from = 0.24, to = 0.6,
	key(0.28, { twist = -60, bend = 4, side = -6, out = -12, up = 70, roll = -62, elbow = 60, wrist = 0, left = 1, step = -0.2 }),
	key(0.44, { twist = 0, bend = 10, out = 16, up = 72, roll = -82, elbow = 24, wrist = -35, left = 1, step = 0.9 }),
	key(0.6, { twist = 58, bend = 12, side = 6, out = 34, up = 66, roll = -88, elbow = 20, wrist = -45, left = 0.8, step = 1.1 }),
	key(1, { twist = 38, bend = 8, side = 4, out = 30, up = 60, roll = -60, elbow = 55, wrist = -15, left = 1, step = 0.6 }),
}
local REAP = { from = 0.28, to = 0.62, -- a scythe coming down across
	key(0.3, { twist = -30, bend = -12, side = -6, out = 0, up = 150, roll = -25, elbow = 80, wrist = 15, left = 1, step = -0.3 }),
	key(0.46, { twist = 8, bend = 12, out = 18, up = 96, roll = -45, elbow = 22, wrist = -25, left = 1, step = 0.9 }),
	key(0.6, { twist = 40, bend = 26, side = 4, out = 32, up = 62, roll = -55, elbow = 16, wrist = -30, left = 0.9, step = 1.2 }),
	key(1, { twist = 20, bend = 12, out = 26, up = 56, roll = -40, elbow = 50, wrist = -5, left = 1, step = 0.6 }),
}
Swings.Cuts = { sword = SWORD, heavy = HEAVY, spear = { THRUST, SWEEP }, scythe = { SWEEP, REAP } }
-- between fights; only the right arm is held, the rest walks as it likes
Swings.Hold = {
	sword = pose({ out = -8, up = 14, elbow = 58, wrist = 8 }),
	heavy = pose({ out = -4, up = 32, elbow = 105, wrist = 18 }),
	spear = pose({ out = -6, up = 4, elbow = 62, wrist = 42 }),
	scythe = pose({ out = -6, up = 4, elbow = 62, wrist = 42 }),
}
-- where the left hand holds the shaft, above the right one
Swings.Second = { sword = 0, heavy = 0.95, spear = 1.15, scythe = 1.15 }

function Swings.style(id, kind)
	return kind ~= "pole" and kind or (id:find("Scythe") or id:find("Glaive")) and "scythe" or "spear"
end
function Swings.cut(style, count)
	local cuts = Swings.Cuts[style]
	return cuts[(count - 1) % #cuts + 1]
end

function Swings.mix(a, b, t)
	local p = {}
	for _, field in FIELDS do
		p[field] = a[field] + (b[field] - a[field]) * t
	end
	return p
end

-- the pose at x (0 to 1), starting from any pose; speeds carry over between keys, so the blow never stutters
function Swings.at(cut, x, start)
	local n = #cut
	local i = 0
	while i < n - 1 and x > cut[i + 1].t do
		i += 1
	end
	local function of(k)
		return k == 0 and start or cut[k].pose, k == 0 and 0 or cut[k].t
	end
	local a, t0 = of(i)
	local b, t1 = of(i + 1)
	local before, tb = of(max(i - 1, 0))
	local after, ta = of(min(i + 2, n))
	local span = t1 - t0
	local u = clamp((x - t0) / span, 0, 1)
	local u2, u3 = u * u, u * u * u
	local p = {}
	for _, field in FIELDS do
		local v0, v1 = a[field], b[field]
		-- a speed only where the movement goes on the same way; it stops where it turns
		local d = (v1 - v0) / span
		local function slope(other, t, from, to)
			local e = from and (v0 - other) / max(t0 - t, 1e-3) or (other - v1) / max(t - t1, 1e-3)
			return to and d * e > 0 and 2 * d * e / (d + e) or 0
		end
		local m0, m1 = slope(before[field], tb, true, i > 0), slope(after[field], ta, false, i + 2 <= n)
		p[field] = v0 * (2 * u3 - 3 * u2 + 1) + m0 * span * (u3 - 2 * u2 + u) + v1 * (3 * u2 - 2 * u3) + m1 * span * (u3 - u2)
	end
	return p
end

local function turn(x, y, z)
	return CFrame.Angles(0, rad(y), 0) * CFrame.Angles(rad(x), 0, 0) * CFrame.Angles(0, 0, rad(z or 0))
end
local function arm(out, up, roll)
	return CFrame.Angles(0, rad(out), 0) * CFrame.Angles(rad(up), 0, 0) * CFrame.Angles(0, rad(roll), 0)
end
-- axes along v, leaning toward h
local function frame(v, h)
	local x = v.Unit
	local z = x:Cross(h).Unit
	return CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
end

-- the right hand, seen from the upper body. g[joint] = { C0, C1 }, g.hold is the weapon in the hand
local function hand(g, joints)
	local cf = CFrame.new()
	for _, name in { "RightShoulder", "RightElbow", "RightWrist" } do
		cf = cf * g[name][1] * joints[name] * g[name][2]:Inverse()
	end
	return cf
end
function Swings.weapon(g, joints)
	return hand(g, joints) * g.hold
end

-- turns a pose into joints. second: where on the shaft the left hand goes, or 0
function Swings.joints(p, g, second)
	local j = {
		Waist = turn(-p.bend, p.twist, p.side),
		Neck = turn(p.bend * 0.7, -p.twist * 0.8, -p.side * 0.6), -- eyes stay on the foe
		RightShoulder = arm(p.out, p.up, p.roll),
		RightElbow = CFrame.Angles(rad(p.elbow), 0, 0),
		RightWrist = CFrame.Angles(rad(p.wrist), 0, 0),
		LeftShoulder = arm(p.lout, p.lup, 0),
		LeftElbow = CFrame.Angles(rad(p.lelbow), 0, 0),
		LeftWrist = CFrame.new(),
		-- a step into the blow: left foot forward, right leg braced
		LeftHip = CFrame.Angles(rad(p.step * 26), 0, rad(-3)),
		LeftKnee = CFrame.Angles(rad(-math.abs(p.step) * 30), 0, 0),
		LeftAnkle = CFrame.Angles(rad(p.step * 6), 0, 0),
		RightHip = CFrame.Angles(rad(-p.step * 22), 0, rad(3)),
		RightKnee = CFrame.Angles(rad(-math.abs(p.step) * 12), 0, 0),
		RightAnkle = CFrame.Angles(rad(p.step * 20), 0, 0),
		Root = CFrame.new(0, -0.14 * math.abs(p.step), -0.12 * p.step),
	}
	if second > 0 and p.left > 0.01 then
		local shoulder = g.LeftShoulder[1].Position
		local to = (Swings.weapon(g, j) * CFrame.new(0, second, 0)).Position - shoulder
		local a = g.LeftElbow[1].Position - g.LeftShoulder[2].Position -- shoulder to elbow
		local low = g.LeftElbow[2].Position.Y - g.LeftWrist[1].Position.Y + g.LeftWrist[2].Position.Y + 0.16 -- elbow to palm
		local far = clamp(to.Magnitude, 0.7, a.Magnitude + low - 0.02)
		local bend = math.acos(clamp((far * far - a:Dot(a) - low * low) / (2 * math.abs(a.Y) * low), -1, 1))
		local v = a + Vector3.new(0, -low * math.cos(bend), -low * math.sin(bend))
		-- the elbow points down and out
		local reach = frame(to, Vector3.new(-0.6, -1, 0.2)) * frame(v, a + Vector3.new(0, 0, 0.3)):Inverse()
		j.LeftShoulder = j.LeftShoulder:Lerp(reach, p.left)
		j.LeftElbow = j.LeftElbow:Lerp(CFrame.Angles(bend, 0, 0), p.left)
	end
	return j
end

-- which joints follow only while the whole body swings, and which only while standing
Swings.Body = { Waist = true, Neck = true, LeftShoulder = true, LeftElbow = true, LeftWrist = true }
Swings.Legs = { LeftHip = true, LeftKnee = true, LeftAnkle = true, RightHip = true, RightKnee = true, RightAnkle = true, Root = true }

return Swings
