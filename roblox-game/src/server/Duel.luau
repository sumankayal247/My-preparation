-- Friendly one-on-one fights in the ring in town. Both must say yes; nobody loses anything.
-- Health and strength are the same for everyone: timing and dodging decide.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Combat = require(Shared.Combat)
local World = require(Shared.World)

local Duel = { now = nil } -- the duel in the ring: { sides = { a, b }, starts, ends }
local RULES = Combat.Duel
local FLAT = Vector3.new(1, 0, 1)
local ctx -- sessions, rootOf, tell, fight, act, sync, calm

local function other(duel, side)
	return duel.sides[1] == side and duel.sides[2] or duel.sides[1]
end

local function sideOf(player)
	for _, side in Duel.now and Duel.now.sides or {} do
		if side.player == player then
			return side
		end
	end
	return nil
end

function Duel.busy(player)
	return sideOf(player) ~= nil
end

-- why someone can't fight right now, or nil
local function reason(player, now)
	local s = ctx.sessions[player]
	if not s or not s.ready or not ctx.rootOf(player) or s.data.step < 4 then
		return "isn't ready to duel yet"
	elseif Duel.busy(player) then
		return "is already in a duel"
	elseif s.carrying then
		return "is carrying an egg"
	elseif now - (s.fighting or -9) < 5 or now - (s.hurtAt or -9) < 5 then
		return "is busy fighting"
	end
	return nil
end

local function check(player, rival, now)
	local mine, theirs = reason(player, now), reason(rival, now)
	if mine then
		ctx.tell(player, "You can't duel while fighting or carrying an egg.")
	elseif theirs then
		ctx.tell(player, `{rival.DisplayName} {theirs}.`)
	elseif Duel.now then
		ctx.tell(player, "The ring is in use. Try again in a moment!")
	else
		return true
	end
	return false
end

local function find(id)
	for player in ctx.sessions do
		if type(id) == "number" and player.UserId == id then
			return player
		end
	end
	return nil
end

function Duel.ask(player, id)
	local rival, s, now = find(id), ctx.sessions[player], os.clock()
	if not rival or rival == player or not check(player, rival, now) then
		return
	end
	local r = ctx.sessions[rival]
	s.asked, r.askedBy = s.asked or {}, r.askedBy or {}
	if now < (s.asked[r] or 0) then
		ctx.tell(player, `Give {rival.DisplayName} a moment before asking again.`)
		return
	end
	s.asked[r] = now + RULES.ask
	r.askedBy[player] = now + RULES.ask
	ctx.fight(rival, "challenge", player.UserId, player.DisplayName, RULES.ask)
	ctx.tell(player, `You challenged {rival.DisplayName}!`)
end

function Duel.answer(player, id, yes)
	local rival, s, now = find(id), ctx.sessions[player], os.clock()
	local open = rival and s.askedBy and now < (s.askedBy[rival] or 0)
	if not open then
		return
	end
	s.askedBy[rival] = nil
	if not yes then
		ctx.sessions[rival].asked[s] = now + 60 -- no means no, for a while
		ctx.tell(rival, `{player.DisplayName} doesn't want to duel right now.`)
		return
	end
	if not check(player, rival, now) then
		return
	end
	local duel = { sides = {}, starts = now + RULES.countdown, ends = now + RULES.countdown + RULES.seconds, told = 0 }
	for i, fighter in { rival, player } do
		local mine = ctx.sessions[fighter]
		duel.sides[i] = { player = fighter, s = mine, health = RULES.health, nextBite = duel.starts + 0.3, ready = duel.starts, beast = mine.data.equipped }
	end
	Duel.now = duel
	for i, side in duel.sides do
		ctx.calm(side.player) -- powers end: this is a fair fight
		local root = ctx.rootOf(side.player)
		local spot = World.Ring + Vector3.new(i == 1 and -11 or 11, 3.6, 0)
		root.Parent:PivotTo(CFrame.lookAt(spot, Vector3.new(World.Ring.X, spot.Y, World.Ring.Z)))
		local foe = other(duel, side).player
		side.player:SetAttribute("Duel", foe.UserId)
		ctx.fight(side.player, "duel", foe.DisplayName, RULES.countdown, RULES.seconds)
		ctx.fight(side.player, "cooldown", RULES.countdown)
	end
end

local function finish(winner, why)
	local duel = Duel.now
	Duel.now = nil
	for _, side in duel.sides do
		side.player:SetAttribute("Duel", nil)
		local s = side.s
		s.specialReady = 0
		if ctx.sessions[side.player] == s then
			local won = side == winner
			if won then
				s.data.wins += 1
			end
			ctx.fight(side.player, "duelend", winner == nil and "draw" or won and "won" or "lost", other(duel, side).player.DisplayName, why, s.data.wins)
			ctx.sync(side.player)
		end
	end
end

-- everyone close enough to watch sees it too
local function show(...)
	for player, s in ctx.sessions do
		local root = s.ready and ctx.rootOf(player)
		if root and (root.Position - World.Ring).Magnitude < 110 then
			ctx.fight(player, ...)
		end
	end
end

local function hurt(side, amount, crit, kind)
	side.health = math.max(side.health - amount, 0)
	show("duelhit", side.player.UserId, math.round(amount), crit, kind)
	if kind == "special" then
		ctx.fight(side.player, "hurt", World.Ring, 0)
	end
end

function Duel.special(player)
	local duel, side, now = Duel.now, sideOf(player), os.clock()
	if not side or now < duel.starts or now < side.ready then
		return
	end
	local foe = other(duel, side)
	local mine, theirs = ctx.rootOf(player), ctx.rootOf(foe.player)
	if not mine or not theirs or ((mine.Position - theirs.Position) * FLAT).Magnitude > Combat.SPECIAL_REACH + 6 then
		return
	end
	side.ready = now + RULES.wait
	side.nextBite = now + 1
	ctx.fight(player, "cooldown", RULES.wait)
	-- it lands where they stand now: walk out of the circle or dodge
	local spot = theirs.Position * FLAT
	ctx.fight(foe.player, "danger", spot, RULES.radius, RULES.delay)
	task.delay(RULES.delay - Combat.SPECIAL_AT, function()
		if Duel.now == duel then
			show("special", player.UserId, side.beast, spot, Combat.rank(side.s.data.level))
		end
	end)
	task.delay(RULES.delay, function()
		local root, when = ctx.rootOf(foe.player), os.clock()
		if Duel.now ~= duel or not root or (root.Position * FLAT - spot).Magnitude > RULES.radius then
			return
		elseif when < (foe.s.dodging or 0) then
			foe.focus = when + 4 -- a perfect dodge: critical bites, and the special comes back sooner
			foe.ready = math.max(foe.ready - 3, when)
			ctx.fight(foe.player, "perfect", foe.ready - when)
			return
		end
		local match = Combat.matchup(Combat.Moves[side.beast].element, Combat.Moves[foe.beast].element)
		hurt(foe, RULES.special * (match > 1 and 1.1 or match < 1 and 0.9 or 1), false, "special")
	end)
end

function Duel.leave(player)
	local side = sideOf(player)
	if side then
		finish(other(Duel.now, side), "left")
	end
end

function Duel.step(dt)
	local duel, now = Duel.now, os.clock()
	if not duel then
		return
	end
	local a, b = duel.sides[1], duel.sides[2]
	local spots = {}
	for i, side in duel.sides do
		local root = ctx.rootOf(side.player)
		local away = root and ((root.Position - World.Ring) * FLAT).Magnitude
		if not root or away > 70 then
			finish(other(duel, side), "left")
			return
		end
		spots[i] = root.Position * FLAT
		if now > duel.starts and away > World.RingSize + 1.5 then
			side.health = math.max(side.health - RULES.outside * dt, 0)
			if now > (side.warned or 0) then
				side.warned = now + 2
				ctx.tell(side.player, "Get back in the ring!", "caught")
			end
		end
	end
	if now >= duel.starts then
		local close = (spots[1] - spots[2]).Magnitude < RULES.reach
		-- both bite in the same step, so nobody gains from being listed first
		for _, side in duel.sides do
			if close and now >= side.nextBite then
				side.nextBite = now + RULES.every
				local foe = other(duel, side)
				ctx.act(side.player)
				if now >= (foe.s.dodging or 0) then
					local crit = now < (side.focus or 0) or math.random() < 0.1
					hurt(foe, RULES.bite * (crit and 2 or 1), crit, "bite")
				end
			end
		end
	end
	if now > duel.told then
		duel.told = now + 0.2
		for _, side in duel.sides do
			ctx.fight(side.player, "duelhealth", side.health / RULES.health, other(duel, side).health / RULES.health)
		end
	end
	if a.health <= 0 or b.health <= 0 or now >= duel.ends then
		local gap = a.health - b.health
		finish(math.abs(gap) >= 0.5 and (gap > 0 and a or b) or nil, now >= duel.ends and "time" or "down")
	end
end

function Duel.start(context)
	ctx = context
end

return Duel
