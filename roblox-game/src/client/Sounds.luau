local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage.Shared.Config)

-- how the built-in ping is pitched until our own audio is uploaded
local PITCH = { grab = 1.2, hatch = 1.6, power = 0.9, stolen = 0.6, caught = 0.4, swap = 2, upgrade = 1.8, roar = 0.3 }

local sounds = {}
for name, id in Config.Sounds do
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = name == "music" and 0.18 or 0.5
	if id > 0 then
		sound.SoundId = `rbxassetid://{id}`
	elseif PITCH[name] then
		sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		sound.PlaybackSpeed = PITCH[name]
	end
	sound.Parent = SoundService
	sounds[name] = sound
end
if Config.Sounds.music > 0 then
	sounds.music.Looped = true
	sounds.music:Play()
end

return function(name)
	if sounds[name] then
		sounds[name]:Play()
	end
end
