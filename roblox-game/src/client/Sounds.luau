-- Every sound. Names in Config.Sounds are whole files; names in SoundMap are pieces of the one
-- battle file, played from a small pool so a crowded fight never piles up.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local SoundMap = require(ReplicatedStorage.Shared.SoundMap)

local MUSIC, BATTLE_MUSIC = 0.18, 0.26
local sounds = {}
for name, id in Config.Sounds do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = 0.5
	sound.SoundId = `rbxassetid://{id}`
	sound.Parent = SoundService
	sounds[name] = sound
end
for _, name in { "music", "battlemusic" } do
	sounds[name].Looped = true
	sounds[name].Volume = 0
end
sounds.music.Volume = MUSIC
sounds.music:Play()

-- the battle pool: each voice hangs on its own point in the world, so fights sound from where they are
local VOICES = 14
local voices, turn, last = {}, 0, {}
for i = 1, VOICES do
	local at = Instance.new("Attachment")
	at.Name = "Voice"
	at.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{Config.Sounds.battle}`
	sound.PlaybackRegionsEnabled = true
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 18
	sound.RollOffMaxDistance = 140
	sound.Parent = at
	voices[i] = { at = at, sound = sound, ends = 0 }
end
task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { voices[1].sound, sounds.battlemusic })
end)

local Sounds = {}

-- position is optional; without one it plays right at the listener. pitch varies a little by itself
function Sounds.play(name, position, volume, pitch)
	local region = SoundMap[name]
	if not region then
		if sounds[name] then
			sounds[name]:Play()
		end
		return
	end
	local now = os.clock()
	if now - (last[name] or 0) < 0.05 then
		return
	end
	last[name] = now
	-- the next free voice, or else the oldest
	local pick
	for i = 1, VOICES do
		local voice = voices[(turn + i - 1) % VOICES + 1]
		if voice.ends < now then
			pick = voice
			turn = (turn + i) % VOICES
			break
		elseif not pick or voice.ends < pick.ends then
			pick = voice
		end
	end
	local speed = (pitch or 1) * (0.95 + math.random() * 0.1)
	local sound = pick.sound
	sound:Stop()
	pick.at.WorldPosition = position or workspace.CurrentCamera.CFrame.Position
	pick.ends = now + (region[2] - region[1]) / speed
	sound.PlaybackRegion = NumberRange.new(region[1], region[2])
	sound.PlaybackSpeed = speed
	sound.Volume = (volume or 1) * 0.8
	sound:Play()
end

-- the music changes while you fight
local fighting = false
function Sounds.battle(on)
	if on == fighting then
		return
	end
	fighting = on
	if on then
		sounds.battlemusic:Play()
	end
	TweenService:Create(sounds.music, TweenInfo.new(on and 0.8 or 2.5), { Volume = on and 0 or MUSIC }):Play()
	TweenService:Create(sounds.battlemusic, TweenInfo.new(on and 0.6 or 2.5), { Volume = on and BATTLE_MUSIC or 0 }):Play()
end

return setmetatable(Sounds, {
	__call = function(_, ...)
		Sounds.play(...)
	end,
})
