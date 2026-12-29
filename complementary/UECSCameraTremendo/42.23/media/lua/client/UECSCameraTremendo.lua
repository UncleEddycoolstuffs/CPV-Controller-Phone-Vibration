-- UECS - Camera Shake v1.13
-- v1.13: VERTICAL shake, Eduardo's 2026-12-29 direction ("instead
-- of shaking left-to-right, shake up-and-down") after v1.12 tested
-- invisible: over-smoothing removed the oscillation, cut combat
-- amplitude ~30% and strangled the peak, so the camera only
-- drifted a little to one side and back. Fixes, motion only
-- (designs/options/cases unchanged): a real continuous sine at
-- ~3-4 Hz crossing zero on the VERTICAL axis (horizontal is only
-- a subtle left/right balance bias, vertical rules), continuous
-- phase across pulses/retriggers, combat amplitude restored to
-- the v1.11 grades (hurt/panic cut undone), filter compensation,
-- fast attack (tau ~18 ms) with no velocity cap, pattern level
-- smoothed between steps so the envelope never zeroes the
-- oscillation mid-design, ONE clock (OnRenderTick only), and a
-- log line with the peak offset actually written per shake.
-- v1.10: much more discreet/organic after Eduardo's 2026-12-29
-- report+video (v1.9 still shook too much; -15% was not enough).
-- Report evidence: ONE copy loaded, saved settings normal
-- (intensity 50, 10 Hz, 220 ms), but 479 'hurt' shakes in a row,
-- one every ~270 ms with 260 ms duration = camera shaking almost
-- non-stop while taking continuous damage. Fixes: internal factor
-- 0.85 -> 0.50, hurt scale 1.3 -> 0.85 (hurt amp 0.099 -> ~0.038
-- at intensity 50, ~61% weaker), 1500 ms cooldown between hurt/
-- damage shakes, effective frequency 0.7x the slider (10 -> 7 Hz)
-- and a smooth sin^1.5 envelope with no plateau. Slider/frequency/
-- duration options unchanged and still live; raise intensity to
-- ~85 for the old v1.9 feel.
-- Settings live in pause > Options > Mods > UECS - Controle Vibracao
-- Camera (PZAPI.ModOptions, saved by the game in ModOptions.ini) and
-- are read live on every shake, so changing intensity / frequency /
-- on-off in the pause menu applies at once, no restart, no new save.
-- The old sandbox page stays only as a fallback if ModOptions is
-- unavailable, so existing saves keep loading.
-- Uncle Eddy Cool Stuffs (UECS). Single player, gamepad friendly (no keys).
-- Isometric camera micro-shake that follows the vibration: a tiny
-- millimetre slip by default, pulsing back and forth; a long vibration
-- shakes long. Panic trembles, near death trembles.
-- With the CPV mod active, every CPV.pulse (hit, damage, panic, low
-- health, thunder, ...) also shakes the camera with the same duration,
-- pattern and relative strength. Without CPV, panic / low-health are
-- read directly (same moodle/health calls the CPV itself uses) and
-- hit/hurt shake alone. No vibration is promised without CPV + app.

UECSCameraTremendo = UECSCameraTremendo or {}
local M = UECSCameraTremendo
M.VERSION = "1.13"

local shake = nil        -- { t0, dur, amp, freq, pattern, kind, peak, peakX, peakY }
local lastDx, lastDy = 0, 0
-- v1.13 smooth-motion state: current offset, continuous phase and
-- last render time. Never reset on retrigger: a new pulse crossfades
-- from wherever the camera already is.
local smooth = { x = 0, y = 0, phase = 0, lastT = nil, balance = 0, level = 0 }
local probed = false
local testAt = nil
local ownCall = false    -- our own CPV.pulse: do not re-shake from it
local wrappedPulse = nil
local bridgeLogged = false
local lastCpvAt = {}     -- eventName -> ms, to avoid double panic/low
local lastHurtAt = 0     -- v1.10: cooldown so continuous damage cannot retrigger non-stop
local state = { panicAt = nil, lowAt = nil, nextPoll = 0 }

local function nowMs()
    if getTimestampMs then return getTimestampMs() end
    return os.time() * 1000
end

-- Options page: pause > Options > Mods > UECS - Controle Vibracao
-- Camera. Same PZAPI.ModOptions pattern as AnglersFishFight /
-- ContainerSpace in hand: page created when this client file loads
-- (the game builds the options screen from the main menu), values
-- persisted by the game in ModOptions.ini, read live with getValue()
-- so a change in the pause menu applies immediately.
local optionsPage = nil
local optionObjs = {}

local function registerOptions()
    if optionsPage then return end
    if not (PZAPI and PZAPI.ModOptions and PZAPI.ModOptions.create) then
        print("[UECS Camera Tremendo] PZAPI.ModOptions indisponivel; usando sandbox como reserva")
        return
    end
    local ok, page = pcall(function()
        local p = PZAPI.ModOptions:getOptions("UECSCameraTremendo")
            or PZAPI.ModOptions:create("UECSCameraTremendo", "IGUI_UECSCT_Options_Title")
        local function tick(id, default)
            optionObjs[id] = p:getOption(id)
                or p:addTickBox(id, "IGUI_UECSCT_Opt_" .. id, default,
                    "IGUI_UECSCT_Opt_" .. id .. "_tooltip")
        end
        local function slider(id, min, max, step, default)
            optionObjs[id] = p:getOption(id)
                or p:addSlider(id, "IGUI_UECSCT_Opt_" .. id, min, max, step, default,
                    "IGUI_UECSCT_Opt_" .. id .. "_tooltip")
        end
        tick("Enabled", true)
        slider("GlobalIntensity100", 0, 100, 5, 50)
        slider("FrequencyMicro", 4, 24, 1, 10)
        slider("DurationMicro", 80, 600, 20, 220)
        tick("OnHit", true)
        tick("OnHurt", true)
        tick("FollowVibration", true)
        tick("PanicShake", true)
        tick("DyingShake", true)
        tick("Vibrate", true)
        slider("VibrateIntensity", 0, 100, 5, 20)
        tick("TestOnStart", true)
        tick("ShowIndicator", true)
        tick("StateBite", true)
        tick("StatePanic", true)
        tick("StateScare", true)
        tick("StateDying", true)
        -- Individual common-case switches: turn these off in pause
        -- and leave only panic / hurt / near-death shaking if wanted.
        tick("CaseKill", true)
        tick("CaseDoor", true)
        tick("CasePush", true)
        tick("CaseWork", true)
        tick("CaseAction", true)
        tick("CaseItem", true)
        tick("CaseForageFish", true)
        tick("CaseMoodle", true)
        tick("CaseWeather", true)
        tick("CaseVehicle", true)
        tick("CaseGun", true)
        tick("CaseClimbFall", true)
        tick("CaseExplosion", true)
        return p
    end)
    if ok and page then
        optionsPage = page
        -- read ModOptions.ini now so saved values apply without
        -- having to open the options screen first
        pcall(function() PZAPI.ModOptions:load() end)
        print("[UECS Camera Tremendo] opcoes em pause > Opcoes > Mods > UECS - Controle Vibracao Camera")
    else
        print("[UECS Camera Tremendo] falha ao criar pagina de opcoes: " .. tostring(page))
    end
end

registerOptions()

local function opt(name, fallback)
    -- live read from Options first: pause-menu changes apply at once
    local o = optionObjs[name]
    if o and o.getValue then
        local ok, v = pcall(function() return o:getValue() end)
        if ok and v ~= nil then return v end
    end
    -- fallback: old sandbox values, so existing saves keep working
    local v = SandboxVars and SandboxVars.UECSCameraTremendo
        and SandboxVars.UECSCameraTremendo[name]
    if v == nil then return fallback end
    return v
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local function intensity()
    -- v1.7 scale (Eddy): 0..100, default 50, 0 = shake off.
    -- 100 is the ceiling: HALF of the v1.6 default strength.
    -- Renamed option id so the saved v1.6 value (100 on the old
    -- 0..200 scale) does not carry over; v1.7 starts at 50.
    return clamp(tonumber(opt("GlobalIntensity100", 50)) or 50, 0, 100)
end

-- Shake grades are direct PlayerCamera defered units at the v1.6
-- global 100. v1.7 applies intensity()/200, so the new ceiling
-- (100) is half of that and the default (50) is a quarter: light
-- actions stay a millimetre slip, amplitude grows with severity
-- and, for CPV, with pulse strength.
local GRADES = {
    rain=0.04, generator=0.05, actionDone=0.06, itemWear=0.06,
    push=0.08, swim=0.08, coldHeat=0.08, moodle=0.10, overload=0.10,
    forage=0.10, door=0.12, digSaw=0.14, hammer=0.16, chop=0.18,
    hit=0.20, stompHit=0.24, kill=0.30, gunshot=0.30,
    panic=0.14, panico=0.14, panicEntry=0.22, scare=0.38,
    bitePulse=0.18, dying=0.28, lowHealth=0.24, quaseMorte=0.28,
    hurt=0.36, damage=0.36, grab=0.38, fall=0.42,
    bite=0.49, crash=0.68, explosion=0.78, death=0.95, test=0.28,
}
local function gradeAmp(kind)
    local name=tostring(kind or ""):gsub("^vibracao:","")
    return GRADES[name] or 0.12
end

local function frequency()
    return clamp(tonumber(opt("FrequencyMicro", 10)) or 10, 4, 24)
end

-- v1.13: the 4-24 slider is reinterpreted into a smooth 3-4 Hz
-- vertical oscillation band (default 10 -> ~3.3 Hz). The old
-- effective 7 Hz aliased against the frame rate and read as
-- judder; the v1.12 2.5-4 Hz band never crossed zero at all.
local function smoothFrequency()
    return 3.0 + (frequency() - 4) / 20 * 1.0
end

local function player0()
    if getSpecificPlayer then return getSpecificPlayer(0) end
    return nil
end

local function probe()
    if probed then return end
    probed = true
    local cam = IsoCamera
    print(string.format(
        "[UECS Camera Tremendo] v%s ativo | IsoCamera=%s getOffX=%s setOffX=%s | CPV=%s CPV.pulse=%s | intensidade=%s frequencia=%s duracao=%s seguirVibracao=%s panico=%s quaseMorte=%s vibrar=%s",
        M.VERSION, tostring(cam ~= nil),
        tostring(cam and type(cam.getOffX) or "nil"),
        tostring(cam and type(cam.setOffX) or "nil"),
        tostring(CPV ~= nil),
        tostring(CPV and type(CPV.pulse) or "nil"),
        tostring(intensity()), tostring(frequency()),
        tostring(opt("DurationMicro", 220)),
        tostring(opt("FollowVibration", true)),
        tostring(opt("PanicShake", true)),
        tostring(opt("DyingShake", true)),
        tostring(opt("Vibrate", true))))
    print("[UECS Camera Tremendo] bridge Java UECSCameraJ=" .. tostring(UECSCameraJ ~= nil) .. " setOffset=" .. tostring(UECSCameraJ and type(UECSCameraJ.setOffset) or "nil"))
end

-- Log the peak offset actually written for a finished shake, so
-- the next report shows real on-screen displacement, not just
-- the nominal target amplitude.
local function finishShake()
    if not shake then return end
    print(string.format(
        "[UECS Camera Tremendo] tremida fim %s picoEscrito=%.3f picoY=%.3f picoX=%.3f defered",
        tostring(shake.kind), shake.peak or 0, shake.peakY or 0,
        shake.peakX or 0))
    shake = nil
end

-- Start a shake. scale is relative strength (1 = a normal hit).
-- pattern, when given, is the CPV pattern {{l, r, ms}, ...}: the camera
-- follows each step's strength and left/right balance, for as long as
-- the vibration lasts. Without a pattern it pulses back and forth at
-- the chosen frequency for dur ms (long duration = long tremble).
local function startShake(kind, scale, dur, pattern, cpvStrength)
    probe()
    if not opt("Enabled", true) then return false end
    local inten = intensity()
    if inten <= 0 then return false end
    local grade = gradeAmp(kind)
    local factor
    if cpvStrength ~= nil then
        -- Micro on a light CPV pulse, growing with its strength:
        -- 0.10 -> 0.54x grade, 0.40 -> 0.79x, 1.00 -> 1.30x.
        factor = 0.45 + 0.85 * clamp(tonumber(cpvStrength) or 0, 0, 1)
    else
        factor = clamp(tonumber(scale) or 1, 0.65, 1.30)
    end
    -- v1.10: 0.50 = half the v1.8 shake, ~41% weaker than v1.9,
    -- proportions between events unchanged, saved slider respected.
    local amp = grade * factor * (inten / 200) * 0.50
    local total = dur
    local maxLevel = 0
    if pattern and #pattern > 0 then
        total = 0
        for _, step in ipairs(pattern) do
            total = total + (step[3] or 100)
            maxLevel = math.max(maxLevel, step[1] or 0, step[2] or 0)
        end
    end
    total = clamp(tonumber(total) or 220, 60, 2500)
    -- Do not let repeated damage/action ticks restart a long shake
    -- every few frames (the v1.5 log flooded hurt at 10px/1100ms).
    -- A clearly stronger event (bite/death) may still override.
    local name = tostring(kind or ""):gsub("^vibracao:","")
    -- v1.10: continuous damage (bleeding/grab ticks every ~270 ms)
    -- retriggered hurt the moment the 260 ms shake ended, so the
    -- camera never stopped. Hard cooldown, independent of the
    -- current shake object. Bite/grab/death are other kinds and
    -- still come through at once.
    if (name == "hurt" or name == "damage")
        and nowMs() - lastHurtAt < 1500 then
        return false
    end
    if shake then
        local elapsed = nowMs() - shake.t0
        local oldName = tostring(shake.kind or ""):gsub("^vibracao:","")
        local function combat(n)
            return n == "hurt" or n == "damage" or n == "panic"
                or n == "panico" or n == "panicEntry"
        end
        -- Repeated panic/hurt coalesce into the running envelope
        -- instead of restarting the phase: keep t0/pattern/phase,
        -- take the larger amp, extend a little.
        if combat(name) and combat(oldName) and elapsed < shake.dur then
            shake.amp = math.max(shake.amp, amp)
            shake.dur = math.max(shake.dur, elapsed + total * 0.6)
            if name == "hurt" or name == "damage" then lastHurtAt = nowMs() end
            return true
        end
        local guard = (name == "hurt" or name == "damage") and 900 or 420
        if elapsed < guard and amp <= shake.amp * 1.45 then
            return false
        end
    end
    if name == "hurt" or name == "damage" then lastHurtAt = nowMs() end
    -- v1.13: vertical oscillation crossing zero; phase, offset,
    -- level and balance all carry over, so a retrigger crossfades
    -- from wherever the camera already is instead of jumping.
    finishShake()
    shake = {
        t0 = nowMs(), dur = total, amp = amp, freq = smoothFrequency(),
        pattern = (pattern and #pattern > 0) and pattern or nil,
        maxLevel = maxLevel > 0 and maxLevel or 1,
        kind = kind,
        peak = 0, peakX = 0, peakY = 0,
    }
    print(string.format("[UECS Camera Tremendo] tremida %s amp=%.3f defered freq=%.1fHz vertical dur=%dms%s",
        tostring(kind), amp, shake.freq, total,
        shake.pattern and " (segue padrao da vibracao)" or ""))
    return true
end

-- Send our own vibration for hit/hurt, pattern built from the same
-- frequency/duration as the shake so both pulse together.
local function vibrate(kind, scale, dur)
    if not opt("Vibrate", true) then return end
    if not (CPV and type(CPV.pulse) == "function") then return end
    local inten = clamp(tonumber(opt("VibrateIntensity", 20)) or 25, 0, 100) / 100
    local strength = clamp(inten * clamp(scale or 1, 0.4, 1.3), 0.03, 0.65)
    local step = math.max(60, math.floor(500 / smoothFrequency()))
    local pattern = {}
    local left = dur
    local flip = false
    while left > 0 and #pattern < 12 do
        local ms = math.min(step, left)
        if flip then
            pattern[#pattern + 1] = { strength * 0.4, strength, ms }
        else
            pattern[#pattern + 1] = { strength, strength * 0.4, ms }
        end
        flip = not flip
        left = left - ms
    end
    ownCall = true
    local ok, err = pcall(CPV.pulse, strength, dur, pattern,
        "cameraShake_" .. tostring(kind), true)
    ownCall = false
    print(string.format("[UECS Camera Tremendo] vibracao CPV %s forca=%.2f ok=%s %s",
        tostring(kind), strength, tostring(ok), ok and "" or tostring(err)))
end

local function trigger(kind, scale)
    if kind == "hit" and not opt("OnHit", true) then return end
    if kind == "hurt" and not opt("OnHurt", true) then return end
    -- CPV already shook/vibrated for this same action: do not stack
    -- a second, longer own shake on top of it.
    local t = nowMs()
    if kind == "hit" then
        for _, ev in ipairs({"hit", "chop", "stompHit", "kill"}) do
            if lastCpvAt[ev] and t - lastCpvAt[ev] < 500 then return end
        end
    elseif kind == "hurt" then
        for _, ev in ipairs({"damage", "hurt", "grab", "bite"}) do
            if lastCpvAt[ev] and t - lastCpvAt[ev] < 700 then return end
        end
    end
    local base = clamp(tonumber(opt("DurationMicro", 220)) or 220, 80, 600)
    local dur = base
    if kind == "hit" then dur = math.min(base, 220)
    elseif kind == "hurt" then dur = clamp(math.max(base, 260), 260, 420)
    elseif kind == "test" then dur = 420
    elseif kind == "death" then dur = 1300 end
    if startShake(kind, scale, dur, nil) then
        -- CPV sends its own test pulse at the same moment; do not double it
        if not (kind == "test" and CPV and type(CPV.pulse) == "function") then
            vibrate(kind, scale, dur)
        end
    end
end

-- Follow every CPV vibration with the camera: same duration, same
-- pattern steps, amplitude from the pulse strength. This is what makes
-- a long vibration shake long and a pulsing one pulse back and forth,
-- including CPV's own panic and low-health pulses.
local CASE_TOGGLE = {
    kill="CaseKill",
    door="CaseDoor", doorStart="CaseDoor", carDoor="CaseDoor", forceDoor="CaseDoor",
    push="CasePush", pushCar="CasePush",
    chop="CaseWork", hammer="CaseWork", digSaw="CaseWork", unbarricade="CaseWork",
    actionDone="CaseAction", levelUp="CaseAction",
    itemWear="CaseItem", itemBreak="CaseItem",
    forage="CaseForageFish", fishing="CaseForageFish",
    moodle="CaseMoodle", overload="CaseMoodle", fever="CaseMoodle",
    rain="CaseWeather", thunder="CaseWeather", coldHeat="CaseWeather",
    engine="CaseVehicle", engineFail="CaseVehicle", flatTire="CaseVehicle", alarm="CaseVehicle",
    gunshot="CaseGun", emptyGun="CaseGun", jam="CaseGun",
    climb="CaseClimbFall", fall="CaseClimbFall", swim="CaseClimbFall",
    explosion="CaseExplosion", generator="CaseExplosion",
    hit="OnHit", stompHit="OnHit",
    damage="OnHurt", grab="OnHurt", bite="OnHurt",
    panic="PanicShake", panicEntry="PanicShake", scare="StateScare",
    bitePulse="StateBite", dying="DyingShake", lowHealth="DyingShake",
}
local function caseAllowed(eventName)
    local name = tostring(eventName or "")
    if name == "bite" or name == "bitePulse" then
        if not opt("StateBite", true) then return false end
    elseif name == "panic" or name == "panicEntry" then
        if not opt("StatePanic", true) then return false end
    elseif name == "scare" then
        if not opt("StateScare", true) then return false end
    elseif name == "dying" or name == "lowHealth" then
        if not opt("StateDying", true) then return false end
    end
    local id = CASE_TOGGLE[name]
    if not id then return true end
    return opt(id, true) and true or false
end

local function tryWrapCPV()
    if not (CPV and type(CPV.pulse) == "function") then return end
    if wrappedPulse == CPV.pulse then return end
    local original = CPV.pulse
    local wrapper = function(strength, durationMs, pattern, eventName, force)
        local result = original(strength, durationMs, pattern, eventName, force)
        if not ownCall and opt("Enabled", true) and opt("FollowVibration", true)
            and caseAllowed(eventName) then
            local s = CPV.Settings
            local cap = 1
            if s then
                if s.enabled == false then return result end
                cap = clamp(tonumber(s.maxIntensity) or 100, 0, 100) / 100
            end
            local eff = clamp(tonumber(strength) or 0.5, 0, cap)
            if eff > 0 then
                lastCpvAt[tostring(eventName or "pulse")] = nowMs()
                startShake("vibracao:" .. tostring(eventName or "pulse"),
                    1, durationMs, pattern, eff)
            end
        end
        return result
    end
    CPV.pulse = wrapper
    wrappedPulse = wrapper
    print("[UECS Camera Tremendo] seguindo vibracao do CPV (camera treme junto)")
end


-- Pulse state designs, identical to CPV (same triggers/timing/envelope).
-- When CPV is active its pulses already shake the camera through the
-- wrapper and this poll stays out of the way (shared registry +
-- lastCpvAt); without CPV, or with a CPV state off, the camera runs
-- the same design on its own. Priority dying > bite > panic > scare.
local S = {
    bittenCount = nil, biteNextAt = 0, biteImpactUntil = 0,
    panicLevel = 0, panicNextAt = 0, panicHist = {},
    scareCooldownUntil = 0, dyingNextAt = 0,
}
local HEART = {
    [1] = { interval = 1100, strength = 0.45 },
    [2] = { interval = 900,  strength = 0.60 },
    [3] = { interval = 700,  strength = 0.80 },
    [4] = { interval = 520,  strength = 1.00 },
}
local function registry()
    _G.UECS_StatePulseAt = _G.UECS_StatePulseAt or {}
    return _G.UECS_StatePulseAt
end
local function cpvDid(name, withinMs)
    local t = nowMs()
    local reg = registry()[name]
    if reg and t - reg < withinMs then return true end
    local last = lastCpvAt[name]
    return last and t - last < withinMs or false
end
local function panicLevelOf(p)
    if not (MoodleType and MoodleType.PANIC and p.getMoodles) then return 0 end
    local m = p:getMoodles()
    if not (m and m.getMoodleLevel) then return 0 end
    local ok, lvl = pcall(function() return m:getMoodleLevel(MoodleType.PANIC) end)
    if ok and type(lvl) == "number" then return clamp(lvl, 0, 4) end
    return 0
end
local function healthOf(p)
    if not p.getBodyDamage then return nil end
    local bd = p:getBodyDamage()
    if not (bd and bd.getHealth) then return nil end
    local ok, h = pcall(function() return bd:getHealth() end)
    if ok and type(h) == "number" then return h end
    return nil
end
local function biteUntreated(p)
    if not p.getBodyDamage then return false end
    local bd = p:getBodyDamage()
    if not (bd and bd.getBodyParts) then return false end
    local ok, result = pcall(function()
        local parts = bd:getBodyParts()
        if not parts then return false end
        for i = 0, parts:size() - 1 do
            local part = parts:get(i)
            local bitten = false
            if part.bitten then bitten = part:bitten()
            elseif part.isBitten then bitten = part:isBitten() end
            if bitten then
                local bandaged = false
                if part.bandaged then bandaged = part:bandaged()
                elseif part.isBandaged then bandaged = part:isBandaged() end
                if not bandaged then return true end
            end
        end
        return false
    end)
    return ok and result and true or false
end
local function bittenCountOf(p)
    if not p.getBodyDamage then return nil end
    local bd = p:getBodyDamage()
    if not (bd and bd.getNumPartsBitten) then return nil end
    local ok, n = pcall(function() return bd:getNumPartsBitten() end)
    if ok and type(n) == "number" then return n end
    return nil
end

local function pollStates()
    if not opt("Enabled", true) then return end
    local t = nowMs()
    if t < state.nextPoll then return end
    state.nextPoll = t + 100
    local p = player0()
    if not p then return end
    local okDead, dead = pcall(function() return p:isDead() end)
    if okDead and dead then return end
    local due = {}

    local health = healthOf(p)
    if opt("StateDying", true) and opt("DyingShake", true)
        and health and health > 0 and health < 30 then
        if t >= S.dyingNextAt and not cpvDid("dying", 600) then
            local k = clamp(1 - health / 30, 0, 1)
            local interval = math.floor(1600 - 1050 * k)
            local strength = 0.35 + 0.60 * k
            S.dyingNextAt = t + interval
            due[#due + 1] = { prio = 1, name = "dying", fn = function()
                startShake("dying", 1, 290, {
                    { strength, strength, 110 }, { 0, 0, 90 },
                    { strength * 0.65, strength * 0.65, 90 },
                }, strength)
            end }
        end
    else
        S.dyingNextAt = 0
    end

    if opt("StateBite", true) and opt("OnHurt", true) then
        local count = bittenCountOf(p)
        if count ~= nil then
            if S.bittenCount ~= nil and count > S.bittenCount
                and not cpvDid("bite", 900) then
                S.biteImpactUntil = t + 790
                S.biteNextAt = t + 790 + 900
                due[#due + 1] = { prio = 2, name = "bite", fn = function()
                    startShake("bite", 1, 790, {
                        { 0.85, 0.85, 180 }, { 0, 0, 60 },
                        { 0.72, 0.72, 160 }, { 0, 0, 60 },
                        { 0.55, 0.55, 140 }, { 0, 0, 70 },
                        { 0.38, 0.38, 120 },
                    }, 0.85)
                end }
            end
            S.bittenCount = count
        end
        if t >= S.biteNextAt and t >= S.biteImpactUntil and biteUntreated(p)
            and not cpvDid("bitePulse", 900) then
            S.biteNextAt = t + 1400
            due[#due + 1] = { prio = 2, name = "bitePulse", fn = function()
                startShake("bitePulse", 1, 280, {
                    { 0.22, 0.22, 90 }, { 0, 0, 110 }, { 0.14, 0.14, 80 },
                }, 0.22)
            end }
        end
    end

    local level = panicLevelOf(p)
    local prevLevel = S.panicLevel
    S.panicHist[#S.panicHist + 1] = { t = t, level = level }
    while #S.panicHist > 0 and t - S.panicHist[1].t > 1200 do
        table.remove(S.panicHist, 1)
    end
    local minRecent = level
    for _, h in ipairs(S.panicHist) do
        if h.level < minRecent then minRecent = h.level end
    end
    local scare = opt("StateScare", true)
        and level - minRecent >= 2 and level >= 2
        and t >= S.scareCooldownUntil and not cpvDid("scare", 900)
    if scare then
        S.scareCooldownUntil = t + 6000
        S.panicNextAt = t + 900
        due[#due + 1] = { prio = 4, name = "scare", fn = function()
            startShake("scare", 1, 770, {
                { 0.9, 0.9, 160 }, { 0, 0, 60 },
                { 0.65, 0.65, 140 }, { 0, 0, 90 },
                { 0.4, 0.4, 110 }, { 0, 0, 120 },
                { 0.22, 0.22, 90 },
            }, 0.9)
        end }
    elseif opt("StatePanic", true) and opt("PanicShake", true) and level >= 1 then
        if prevLevel == 0 and not cpvDid("panicEntry", 900) then
            S.panicNextAt = t + 800
            due[#due + 1] = { prio = 3, name = "panicEntry", fn = function()
                startShake("panicEntry", 1, 370, {
                    { 0.8, 0.8, 140 }, { 0, 0, 70 }, { 0.5, 0.5, 160 },
                }, 0.8)
            end }
        elseif t >= S.panicNextAt and not cpvDid("panic", 600) then
            local cfg = HEART[level] or HEART[1]
            S.panicNextAt = t + cfg.interval
            local str = cfg.strength
            due[#due + 1] = { prio = 3, name = "panic", fn = function()
                startShake("panic", 1, 220, {
                    { str, str, 70 }, { 0, 0, 90 }, { str * 0.6, str * 0.6, 60 },
                }, str)
            end }
        end
    end
    S.panicLevel = level

    if #due > 0 then
        table.sort(due, function(a, b) return a.prio < b.prio end)
        registry()[due[1].name] = t
        due[1].fn()
        if #due > 1 then
            S.dyingNextAt = math.max(S.dyingNextAt, t + 350)
            S.biteNextAt = math.max(S.biteNextAt, t + 350)
            S.panicNextAt = math.max(S.panicNextAt, t + 350)
        end
    end
end

-- v1.13: ONE clock (OnRenderTick). A continuous sine at ~3-4 Hz
-- crosses zero on the VERTICAL axis (up-and-down, Eduardo's
-- direction); horizontal is only a subtle balance bias. Phase,
-- level, balance and offset are continuous across pulses and
-- retriggers, the pattern level is smoothed between steps so
-- the envelope never zeroes the oscillation mid-design, and a
-- fast filter (tau ~18 ms, no velocity cap) plus compensation
-- make the nominal amplitude become real written displacement.
local FILTER_COMP = 1.35 -- compensates filter/sine peak loss
local function applyShake()
    local t = nowMs()
    local dt = 16
    if smooth.lastT then dt = clamp(t - smooth.lastT, 1, 50) end
    smooth.lastT = t

    local tx, ty = 0, 0
    local ampNow = 0
    local targetLevel = 0
    if shake then
        local elapsed = t - shake.t0
        if elapsed >= shake.dur then
            finishShake()
        else
            smooth.phase = smooth.phase + 6.2831853 * shake.freq * dt / 1000
            if smooth.phase > 628.31853 then
                smooth.phase = smooth.phase - 628.31853
            end
            local env = 1
            if shake.pattern then
                local acc = 0
                targetLevel = 0
                for _, step in ipairs(shake.pattern) do
                    local ms = step[3] or 100
                    if elapsed < acc + ms then
                        local l, r = step[1] or 0, step[2] or 0
                        targetLevel = math.max(l, r) / shake.maxLevel
                        if targetLevel > 0 then
                            -- left/right balance only biases the
                            -- horizontal axis a little, smoothed;
                            -- vertical oscillation rules
                            local bal = clamp((r - l) / math.max(l, r), -1, 1)
                            smooth.balance = smooth.balance
                                + (bal - smooth.balance) * clamp(dt / 90, 0, 1)
                        end
                        break
                    end
                    acc = acc + ms
                end
            else
                targetLevel = 1
                local k = clamp(elapsed / shake.dur, 0, 1)
                env = math.sin(math.pi * k) ^ 0.8
            end
            -- smooth the design level between steps: rest steps
            -- decay gently and strong steps attack fast, but the
            -- oscillation is never zeroed between steps
            local levelTau = (targetLevel > smooth.level) and 18 or 55
            smooth.level = smooth.level + (targetLevel - smooth.level)
                * (1 - math.exp(-dt / levelTau))
            ampNow = shake.amp * FILTER_COMP * smooth.level * env
            -- VERTICAL predominant: full sine up-and-down crossing
            -- zero; horizontal only the subtle balance bias
            ty = ampNow * math.sin(smooth.phase)
            tx = ampNow * smooth.balance * 0.06
        end
    end
    if not shake then
        -- design over: level and balance relax back to rest
        smooth.level = smooth.level * math.exp(-dt / 55)
        smooth.balance = smooth.balance * math.exp(-dt / 90)
    end

    -- fast exponential glide while shaking (tau ~18 ms, no
    -- velocity cap: smoothness comes from the continuous sine,
    -- not from strangling the peak); gentle return to rest
    local tau = shake and 18 or 60
    local a = 1 - math.exp(-dt / tau)
    local nx = smooth.x + (tx - smooth.x) * a
    local ny = smooth.y + (ty - smooth.y) * a
    smooth.x, smooth.y = nx, ny
    if shake then
        local written = math.sqrt(nx * nx + ny * ny)
        if written > (shake.peak or 0) then shake.peak = written end
        if math.abs(ny) > (shake.peakY or 0) then shake.peakY = math.abs(ny) end
        if math.abs(nx) > (shake.peakX or 0) then shake.peakX = math.abs(nx) end
    end
    if not shake and math.abs(nx) < 0.0004 and math.abs(ny) < 0.0004 then
        if lastDx == 0 and lastDy == 0 then return end
        smooth.x, smooth.y = 0, 0
        nx, ny = 0, 0
    end

    -- Real mechanism (Camera Shake B42): bridge writes
    -- IsoCamera.cameras[0].deferedX/deferedY every render tick.
    local ok, result = false, "bridge ausente"
    if UECSCameraJ and UECSCameraJ.setOffset then
        ok, result = pcall(UECSCameraJ.setOffset, nx, ny)
    end
    if (not ok or result ~= "ok") and not bridgeLogged then
        bridgeLogged = true
        print("[UECS Camera Tremendo] bridge defered falhou: " .. tostring(result))
    end
    lastDx, lastDy = nx, ny
end

local function onWeaponHitCharacter(attacker, target, weapon, damage)
    local p = player0()
    if not p or attacker ~= p then return end
    local scale = 0.8 + math.min(0.8, (tonumber(damage) or 0) * 2)
    trigger("hit", scale)
end

local function onPlayerGetDamage(character, damageType, damage)
    local p = player0()
    if not p or character ~= p then return end
    trigger("hurt", 0.85)
end

local function onPlayerDeath(character)
    local p = player0()
    if p and character ~= p then return end
    if startShake("death", 1, 2340, {{1,1,500},{0,0,100},{0.85,0.85,420},{0,0,100},{0.7,0.7,380},{0,0,100},{0.5,0.5,340},{0,0,100},{0.32,0.32,300}}) then
        if not (CPV and type(CPV.pulse) == "function") then
            vibrate("death", 1.3, 2340)
        end
    end
end

local function onGameStart()
    registerOptions()
    if PZAPI and PZAPI.ModOptions and PZAPI.ModOptions.load then
        pcall(function() PZAPI.ModOptions:load() end)
    end
    probe()
    tryWrapCPV()
    if opt("TestOnStart", true) then
        testAt = nowMs() + 2000
    end
end

local function onTick()
    tryWrapCPV()
    pollStates()
    if testAt and nowMs() >= testAt then
        testAt = nil
        if M.showIndicator then M.showIndicator() end
        trigger("test", 1)
    end
    -- fallback only; the render tick below does the real work
    if not (Events and Events.OnRenderTick) then applyShake() end
end

if Events then
    if Events.OnWeaponHitCharacter then Events.OnWeaponHitCharacter.Add(onWeaponHitCharacter) end
    if Events.OnPlayerGetDamage then Events.OnPlayerGetDamage.Add(onPlayerGetDamage) end
    if Events.OnPlayerDeath then Events.OnPlayerDeath.Add(onPlayerDeath) end
    if Events.OnGameStart then Events.OnGameStart.Add(onGameStart) end
    if Events.OnRenderTick then Events.OnRenderTick.Add(applyShake) end
    if Events.OnTick then Events.OnTick.Add(onTick) end
end

-- ------------------------------------------------------- start indicator
-- Small green screen shaking just RIGHT of centre when entering the
-- world (CPV draws its little gamepad just left of centre, side by
-- side, never overlapping). Grey with a red X when disabled.
local hud, hudUntil, hudShownAt = nil, 0, 0
local function drawScreenIcon(ui, cx, cy, scale, alpha, enabled)
    local r, g, b = 0.25, 0.9, 0.35
    if not enabled then r, g, b = 0.45, 0.45, 0.45 end
    local w, h = 52 * scale, 34 * scale
    local x, y = cx - w / 2, cy - h / 2
    ui:drawRect(x, y, w, h, alpha, r * 0.3, g * 0.3, b * 0.3)
    ui:drawRectBorder(x, y, w, h, alpha, r, g, b)
    ui:drawRect(x + 4 * scale, y + 4 * scale, w - 8 * scale, h - 8 * scale,
        alpha * 0.85, r * 0.55, g * 0.55, b * 0.55)
    ui:drawRect(cx - 3 * scale, y + h, 6 * scale, 6 * scale, alpha, r, g, b)
    ui:drawRect(cx - 14 * scale, y + h + 6 * scale, 28 * scale, 4 * scale, alpha, r, g, b)
    if not enabled then
        for i = 0, 8 do
            ui:drawRect(x + i * w / 9, y + i * h / 9, 4 * scale, 4 * scale, alpha, 0.9, 0.25, 0.25)
            ui:drawRect(x + w - (i + 1) * w / 9, y + i * h / 9, 4 * scale, 4 * scale, alpha, 0.9, 0.25, 0.25)
        end
    end
end
function M.showIndicator()
    if not opt("ShowIndicator", true) then return end
    if not (ISUIElement and ISUIElement.derive) then
        print("[UECS Camera Tremendo] indicador: ISUIElement indisponivel")
        return
    end
    if hud then pcall(function() hud:removeFromUIManager() end); hud = nil end
    local ok, err = pcall(function()
        local core = getCore()
        local sw, sh = core:getScreenWidth(), core:getScreenHeight()
        local scale = clamp(sw / 1280, 0.8, 1.6)
        local W, H = 96 * scale, 84 * scale
        local Hud = ISUIElement:derive("UECSCameraIndicatorHud")
        function Hud:render()
            local t = nowMs()
            local remain = hudUntil - t
            if remain <= 0 then
                self:removeFromUIManager()
                if hud == self then hud = nil end
                return
            end
            local alpha = clamp(remain / 900, 0, 1)
            local age = t - hudShownAt
            if age < 250 then alpha = alpha * (age / 250) end
            local amp = (t - hudShownAt < 700) and 3 or 1.2
            -- vertical predominant, same as the shake itself
            local wob = math.sin(t / 28) * amp * 0.25
            local wobY = math.sin(t / 28) * amp
            local enabled = opt("Enabled", true) and intensity() > 0
                and UECSCameraJ ~= nil
            self:drawRect(0, 0, self.width, self.height, alpha * 0.55, 0.03, 0.05, 0.04)
            self:drawRectBorder(0, 0, self.width, self.height, alpha * 0.8, 0.25, 0.9, 0.35)
            drawScreenIcon(self, self.width / 2 + wob,
                self.height / 2 - 10 * scale + wobY, scale, alpha, enabled)
            local font = UIFont and UIFont.Small or nil
            if font then
                self:drawTextCentre(enabled and "Camera OK" or "Camera OFF",
                    self.width / 2 + wob, self.height - 24 * scale,
                    0.85, 1, 0.85, alpha, font)
            end
        end
        -- just right of centre: CPV gamepad sits just left of centre
        local o = ISUIElement.new(Hud, sw / 2 + 6 * scale, (sh - H) / 2, W, H)
        o:initialise()
        o:addToUIManager()
        hud = o
        hudShownAt = nowMs()
        hudUntil = hudShownAt + 4500
        print("[UECS Camera Tremendo] indicador direita do centro: enabled="
            .. tostring(opt("Enabled", true)) .. " bridge=" .. tostring(UECSCameraJ ~= nil))
    end)
    if not ok then print("[UECS Camera Tremendo] indicador falhou: " .. tostring(err)) end
end
