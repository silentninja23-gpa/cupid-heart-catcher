-- music.lua: Procedural romantic chiptune loop for LÖVE (Love2D)

local music = {}

local rate = 44100
local bpm = 108
local beatDuration = 60 / bpm
local stepDuration = beatDuration / 2 -- Eighth-note steps

-- Warm major-7th / 6th arpeggio notes (frequencies in Hz)
-- C major 7 -> A minor 7 -> F major 7 -> G6 feel
local melody = {
    523.25, 659.25, 783.99, 987.77, -- C5, E5, G5, B5
    440.00, 523.25, 659.25, 783.99, -- A4, C5, E5, G5
    349.23, 440.00, 523.25, 659.25, -- F4, A4, C5, E5
    392.00, 493.88, 587.33, 659.25  -- G4, B4, D5, E5
}

local bass = {
    130.81, 130.81, 130.81, 130.81, -- C3
    110.00, 110.00, 110.00, 110.00, -- A2
     87.31,  87.31,  87.31,  87.31, -- F2
     98.00,  98.00,  98.00,  98.00  -- G2
}

-- Soft triangle-like wave blended with a sine harmonic for a warm pad/bell tone
local function warmTone(phase)
    local sine = math.sin(phase)
    local overtone = math.sin(phase * 2) * 0.18
    return (sine + overtone) / 1.18
end

local function createLoopSource()
    local totalSteps = #melody
    local loopDuration = totalSteps * stepDuration
    local totalSamples = math.floor(loopDuration * rate)
    local soundData = love.sound.newSoundData(totalSamples, rate, 16, 1)

    local melPhase = 0
    local bassPhase = 0
    local twoPi = math.pi * 2

    for i = 0, totalSamples - 1 do
        local t = i / rate
        local stepIndex = math.floor(t / stepDuration) % totalSteps + 1
        local stepTime = t % stepDuration
        local stepProgress = stepTime / stepDuration

        -- Gentle pluck/bell envelope per note
        local env = math.min(1, stepTime / 0.015) * (1 - stepProgress * 0.85)
        env = math.max(0, env)

        local mFreq = melody[stepIndex]
        local bFreq = bass[stepIndex]

        melPhase = (melPhase + twoPi * mFreq / rate) % twoPi
        bassPhase = (bassPhase + twoPi * bFreq / rate) % twoPi

        local melSample = warmTone(melPhase) * 0.16 * env
        local bassSample = math.sin(bassPhase) * 0.14 * (1 - stepProgress * 0.4)

        local sample = math.max(-1, math.min(1, melSample + bassSample))
        soundData:setSample(i, sample)
    end

    local source = love.audio.newSource(soundData, "static")
    source:setLooping(true)
    source:setVolume(0.65)
    return source
end

music.source = createLoopSource()
music.muted = false

function music.start()
    if not music.muted and not music.source:isPlaying() then
        music.source:play()
    end
end

function music.toggleMute()
    music.muted = not music.muted
    if music.muted then
        music.source:pause()
    else
        music.source:play()
    end
end

return music
