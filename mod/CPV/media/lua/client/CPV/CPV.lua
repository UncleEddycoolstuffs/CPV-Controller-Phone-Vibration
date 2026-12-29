-- CPV - Controller & Phone Vibration
-- Original code by Uncle Eddy Cool Stuffs (UECS). MIT License.
-- Sends vibration pulses to the CPV Android companion app through the
-- ZombieBuddy Java bridge (CPVJ). The app vibrates the phone OR a
-- connected controller, as selected in the app.
require "ISUI/ISModalDialog"

CPV = CPV or {}
local CPV = CPV
CPV.VERSION = "1.2.0"
CPV.DOWNLOAD_URL = "https://github.com/UncleEddycoolstuffs/CPV-Controller-Phone-Vibration/releases"

CPV.Defaults = {
    enabled = true,          -- Habilitar vibracao (master on/off)
    maxIntensity = 100,      -- global ceiling 0..100: no pulse exceeds this
    destination = 0,         -- 0 auto (phone, controller if detected), 1 phone, 2 controller
    bothTogether = false,    -- vibrate phone + controller together
    directMode = 0,          -- 0 auto (direct, app fallback), 1 direct no app, 2 app only
    showIndicator = true,    -- green gamepad indicator left of centre on start
    stateBite = true, statePanic = true, stateScare = true, stateDying = true,
    showAppPopup = true,     -- warn when the companion app does not answer
    testOnStart = true,
    onDamage = true, onBite = true, onDeath = true, onLowHealth = true,
    onPanic = true, onOverload = true, onMoodle = true,
    onHit = true, onKill = true, onGunshot = true, onJam = true,
    onFall = true, onClimb = true, onVehicle = true, onCrash = true,
    onItemBreak = true, onLevelUp = true, onForage = true,
    onActionDone = true, onFishing = true, onWeather = true,
    onHammer = true, onGrab = true,
    onDoor = true, onAlarm = true, onColdHeat = true, onFever = true, onExtreme = true, onDigSaw = true, onForceDoor = true, onUnbarricade = true, onEmptyGun = true, onItemWear = true, onDistantShot = true, onExplosion = true, onGenerator = true, onPushCar = true, onSwim = true, onFlatTire = true, onEngineFail = true, onRain = true, onPush = true, onStomp = true,
}
CPV.Settings = {}
for k, v in pairs(CPV.Defaults) do CPV.Settings[k] = v end

-- seq starts from the clock so a new game session does not reuse the
-- previous session's ids (the app would dedupe them as repeats).
local seq = (os.time() % 100000) * 1000
local lastPulseAt = 0
local function nowMs() return getTimestampMs and getTimestampMs() or (os.time() * 1000) end

--- Send one pulse. strength 0..1, durationMs, pattern = {{l,r,ms},...} or nil.
--- The global intensity ceiling caps every pulse, whatever the event asks.
function CPV.pulse(strength, durationMs, pattern, eventName, force)
    local s = CPV.Settings
    if not s.enabled then return end
    local cap = math.max(0, math.min(100, tonumber(s.maxIntensity) or 100)) / 100
    if cap <= 0 then return end
    strength = math.max(0, math.min(strength or 0.5, cap))
    if strength <= 0 then return end
    local t = nowMs()
    if not force and t - lastPulseAt < 60 then return end
    lastPulseAt = t
    seq = seq + 1
    local pat = "-"
    if pattern and #pattern > 0 then
        local parts = {}
        for _, step in ipairs(pattern) do
            local l = math.min(step[1] or 0, cap)
            local r = math.min(step[2] or 0, cap)
            parts[#parts + 1] = string.format("%.2f/%.2f/%d", l, r, step[3] or 100)
        end
        pat = table.concat(parts, ",")
    end
    local dest = "auto"
    if s.bothTogether then dest = "both"
    elseif tonumber(s.destination) == 1 then dest = "phone"
    elseif tonumber(s.destination) == 2 then dest = "controller" end
    local mode = "auto"
    if tonumber(s.directMode) == 1 then mode = "direct"
    elseif tonumber(s.directMode) == 2 then mode = "app" end
    local line = string.format("CPV1 %d %.3f %d %s %s dest=%s mode=%s", seq, strength,
        math.floor(durationMs or 200), pat, eventName or "pulse", dest, mode)
    if CPVJ and CPVJ.rumble then
        pcall(CPVJ.rumble, line)
    end
end

-- ------------------------------------------------------------------ options
local options = nil
local function buildOptions()
    if not (PZAPI and PZAPI.ModOptions) then return end
    options = PZAPI.ModOptions:create("CPV", getText("UI_CPV_Name"))
    options:addTitle(getText("UI_CPV_Name"))
    options:addDescription(getText("UI_CPV_Desc"))
    options:addTickBox("enabled", getText("UI_CPV_Enabled"), CPV.Defaults.enabled, "")
    options:addSlider("maxIntensity", getText("UI_CPV_MaxIntensity"), 0, 100, 5, CPV.Defaults.maxIntensity, getText("UI_CPV_MaxIntensityTip"))
    options:addSlider("destination", getText("UI_CPV_Destination"), 0, 2, 1, CPV.Defaults.destination, getText("UI_CPV_DestinationTip"))
    options:addTickBox("bothTogether", getText("UI_CPV_BothTogether"), CPV.Defaults.bothTogether, getText("UI_CPV_BothTogetherTip"))
    options:addSlider("directMode", getText("UI_CPV_DirectMode"), 0, 2, 1, CPV.Defaults.directMode, getText("UI_CPV_DirectModeTip"))
    options:addTickBox("showIndicator", getText("UI_CPV_ShowIndicator"), CPV.Defaults.showIndicator, "")
    options:addTickBox("stateBite", getText("UI_CPV_StateBite"), CPV.Defaults.stateBite, "")
    options:addTickBox("statePanic", getText("UI_CPV_StatePanic"), CPV.Defaults.statePanic, "")
    options:addTickBox("stateScare", getText("UI_CPV_StateScare"), CPV.Defaults.stateScare, "")
    options:addTickBox("stateDying", getText("UI_CPV_StateDying"), CPV.Defaults.stateDying, "")
    options:addTickBox("showAppPopup", getText("UI_CPV_ShowPopup"), CPV.Defaults.showAppPopup, "")
    options:addTickBox("testOnStart", getText("UI_CPV_TestOnStart"), CPV.Defaults.testOnStart, "")
    local events = {
        "onDamage","onBite","onDeath","onLowHealth","onPanic","onOverload","onMoodle",
        "onHit","onKill","onGunshot","onJam","onFall","onClimb","onVehicle","onCrash",
        "onItemBreak","onLevelUp","onForage","onActionDone","onFishing","onWeather",
        "onHammer","onGrab","onDoor","onAlarm","onColdHeat","onFever","onExtreme","onDigSaw","onForceDoor","onUnbarricade","onEmptyGun","onItemWear","onDistantShot","onExplosion","onGenerator","onPushCar","onSwim","onFlatTire","onEngineFail","onRain","onPush","onStomp",
    }
    for _, key in ipairs(events) do
        options:addTickBox(key, getText("UI_CPV_" .. key), CPV.Defaults[key], "")
    end
end

local loadedFromFile = false
local function loadOwnValues()
    local reader = getFileReader("ModOptions.ini", false)
    if not reader then return end
    local seen = {}
    while true do
        local line = reader:readLine()
        if line == nil then break end
        local kind, id, key, value = line:match("^(%a+)|([^|]+)|([^|]+)|([^|]*)$")
        local opt = (id == "CPV" and not seen[key] and options) and options.dict[key] or nil
        if opt then
            if kind == "tickbox" and (value == "true" or value == "false") then
                opt.value = (value == "true"); seen[key] = true
            elseif kind == "slider" and tonumber(value) then
                opt.value = tonumber(value); seen[key] = true
            end
        end
    end
    reader:close()
end

function CPV.refreshSettings()
    if not options then return end
    if not loadedFromFile then
        loadedFromFile = true
        pcall(loadOwnValues)
    end
    for key in pairs(CPV.Defaults) do
        local opt = options:getOption(key)
        if opt then CPV.Settings[key] = opt:getValue() end
    end
end
pcall(buildOptions)

-- ------------------------------------------------------- companion app check
-- ACKs are read as text (ackCount/status): a Java long return does not
-- reliably convert in Kahlua, which made the popup fire even with the
-- app answering. Only ACKs arriving AFTER the hello count (baseline),
-- hello is retried for 10s, and the warning popup only shows if the
-- app never answers in that window. On ACK: small "vibration OK" note.
local appCheck = nil
local popupShown = false
local function readAcks()
    if not CPVJ then return 0 end
    if CPVJ.ackCount then
        local ok, v = pcall(CPVJ.ackCount)
        if ok and tonumber(v) then return tonumber(v) end
    end
    if CPVJ.status then
        local ok, v = pcall(CPVJ.status)
        if ok and v then
            local n = tostring(v):match("acksFromApp=(%d+)")
            if n then return tonumber(n) end
        end
    end
    if CPVJ.acks then
        local ok, v = pcall(CPVJ.acks)
        if ok and tonumber(v) then return tonumber(v) end
    end
    return 0
end

local function showAppPopup()
    if popupShown or not CPV.Settings.showAppPopup then return end
    popupShown = true
    local text = getText("UI_CPV_AppNotAnswering") .. "\n\n" .. CPV.DOWNLOAD_URL
    local w, h = ISModalDialog.CalcSize(460, 140, text)
    local core = getCore()
    local modal = ISModalDialog:new((core:getScreenWidth() - w) / 2,
        (core:getScreenHeight() - h) / 2, w, h, text, false, nil, function() end)
    modal:initialise()
    modal:addToUIManager()
end

local function showVibrationOk()
    print("[CPV] vibration OK (app ACK)")
    local p = getSpecificPlayer and getSpecificPlayer(0) or nil
    if p and p.Say then pcall(function() p:Say(getText("UI_CPV_VibrationOk")) end) end
end

local function checkApp()
    if not appCheck then return end
    if readAcks() > appCheck.baseline then
        appCheck = nil
        showVibrationOk()
        return
    end
    local t = nowMs()
    if t >= appCheck.deadline then
        appCheck = nil
        local directOk = false
        if CPVJ and CPVJ.status then
            local ok, v = pcall(CPVJ.status)
            if ok and v and tostring(v):find("android=ok", 1, true) then directOk = true end
        end
        if directOk then
            print("[CPV] direct vibration OK (no app needed)")
            showVibrationOk()
        elseif tonumber(CPV.Settings.directMode) == 1 then
            print("[CPV] direct-only mode: app not answering is expected")
        else
            print("[CPV] app did not answer hello (no ACK in 10s)")
            showAppPopup() -- only warn when the app is really off/absent
        end
    elseif t >= appCheck.nextHello then
        appCheck.nextHello = t + 2000
        if CPVJ and CPVJ.hello then pcall(CPVJ.hello) end
    end
end

-- ------------------------------------------------------------------- events
local state = {}
local function player0() return getSpecificPlayer and getSpecificPlayer(0) or nil end

local function safe(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then print("[CPV] " .. tostring(err)) end
    end
end

local function onTick()
    CPV.refreshSettings()
    checkApp()
    local p = player0()
    if not p or p:isDead() then return end
    local s = CPV.Settings
    local t = nowMs()
    if state.nextPoll and t < state.nextPoll then return end
    state.nextPoll = t + 250

    local bd = p:getBodyDamage()
    if bd then
        local health = bd:getHealth()
        if state.health and health < state.health - 0.5 and s.onDamage
            and (not state.damageAt or t - state.damageAt > 900) then
            state.damageAt = t
            local drop = state.health - health
            CPV.pulse(math.min(1, 0.35 + drop / 25), 260, nil, "damage", true)
        end
        state.health = health
    end

    if p:getMoodles() and MoodleType then
        local heavy = MoodleType.HEAVY_LOAD or MoodleType.HeavyLoad
        if s.onOverload and heavy then
            local lvl = p:getMoodles():getMoodleLevel(heavy)
            local moving = p:getVariableBoolean("isMoving") or (p.isPlayerMoving and p:isPlayerMoving())
            if lvl >= 2 and moving and (not state.loadAt or t - state.loadAt > 900) then
                state.loadAt = t
                CPV.pulse(0.18 + lvl * 0.06, 420, nil, "overload")
            end
        end
        if s.onMoodle then
            local total = 0
            for _, name in ipairs({"HUNGRY","THIRST","TIRED","SICK","BLEEDING","PAIN","STRESS"}) do
                local mt = MoodleType[name]
                if mt then total = total + p:getMoodles():getMoodleLevel(mt) end
            end
            if state.moodles and total > state.moodles then
                CPV.pulse(0.25, 160, nil, "moodle")
            end
            state.moodles = total
        end
    end

    local down = p:isOnFloor() or p:isKnockedDown() or p:getVariableBoolean("BumpFall")
    if down and not state.down and s.onFall then
        CPV.pulse(0.9, 420, nil, "fall", true)
    end
    state.down = down

    local climbing = p:getVariableBoolean("ClimbFence") or p:getVariableBoolean("ClimbWindow")
        or p:getVariableBoolean("VaultOver")
    if climbing and not state.climbing and s.onClimb then
        CPV.pulse(0.45, 300, {{0.45,0.45,120},{0,0,70},{0.45,0.45,140}}, "climb")
    end
    state.climbing = climbing

    local grabbed = p:getVariableBoolean("isGrabbed") or p:getVariableBoolean("Grabbed")
    if grabbed and not state.grabbed and s.onGrab then
        CPV.pulse(0.8, 380, {{0.8,0.8,140},{0,0,60},{0.8,0.8,180}}, "grab", true)
    end
    state.grabbed = grabbed

    local vehicle = p:getVehicle()
    if vehicle then
        local speed = math.abs(vehicle:getCurrentSpeedKmHour())
        if state.speed and state.speed - speed > 18 and s.onCrash then
            CPV.pulse(math.min(1, (state.speed - speed) / 60), 520, nil, "crash", true)
        end
        state.speed = speed
        local running = vehicle:isEngineRunning()
        if running and not state.engine and s.onVehicle then
            CPV.pulse(0.6, 380, {{0.3,0.3,90},{0,0,50},{0.6,0.6,240}}, "engine")
        end
        state.engine = running
    else
        state.speed = nil; state.engine = false
    end

    local hand = p:getPrimaryHandItem()
    if hand then
        local cond = hand:getCondition()
        if state.hand == hand and state.cond and cond < state.cond then
            if cond <= 0 and s.onItemBreak then
                CPV.pulse(0.95, 420, nil, "itemBreak", true)
            end
        end
        state.hand = hand; state.cond = cond
        if s.onJam and hand.isJammed and hand:isJammed() and not state.jammed then
            CPV.pulse(0.65, 240, {{0.65,0.65,70},{0,0,50},{0.5,0.5,110}}, "jam", true)
        end
        state.jammed = hand.isJammed and hand:isJammed() or false
    else
        state.hand = nil; state.jammed = false
    end

    if s.onWeather then
        local cm = getClimateManager and getClimateManager() or nil
        local thunder = cm and cm.getThunderStorm and cm:getThunderStorm() or nil
        local storming = thunder ~= nil
        if storming and not state.storm then
            CPV.pulse(0.4, 700, {{0.25,0.25,220},{0,0,90},{0.4,0.4,380}}, "thunder")
        end
        state.storm = storming
    end
end

local function onCreatePlayer(playerNum)
    if playerNum ~= 0 then return end
    CPV.refreshSettings()
    print("[CPV] v" .. CPV.VERSION .. " loaded")
    appCheck = { baseline = readAcks(), deadline = nowMs() + 10000,
                 nextHello = nowMs() + 2000 }
    if CPVJ and CPVJ.hello then pcall(CPVJ.hello) end
    if CPV.scheduleStart then CPV.scheduleStart() end
end

local function onWeaponSwing(character, weapon)
    if character ~= player0() or not weapon then return end
    if CPV.Settings.onGunshot and weapon.isRanged and weapon:isRanged() then
        local heavy = weapon:getType() and weapon:getType():find("Shotgun") ~= nil
        CPV.pulse(heavy and 1.0 or 0.65, heavy and 420 or 240, nil, "gunshot", true)
    end
end

local function onHitZombie(zombie, character)
    if character ~= player0() then return end
    if CPV.Settings.onHit then CPV.pulse(0.4, 170, nil, "hit") end
end

local function onZombieDead(zombie)
    if not CPV.Settings.onKill or not zombie then return end
    local p = player0()
    if p and zombie:getAttackedBy() == p then
        CPV.pulse(0.72, 380, nil, "kill", true) -- ~15% weaker (fine tuning)
    end
end

local function onLevelPerk(character, perk, level, increased)
    if character ~= player0() or increased == false then return end
    if CPV.Settings.onLevelUp then
        CPV.pulse(0.5, 460, {{0.4,0.4,110},{0,0,70},{0.55,0.55,130},{0,0,70},{0.7,0.7,180}}, "levelUp")
    end
end

local function onPlayerDeath(player)
    if player ~= player0() then return end
    if CPV.Settings.onDeath then
        -- last long vibration, tapering down to stillness
        CPV.pulse(1.0, 2340, {{1,1,500},{0,0,100},{0.85,0.85,420},{0,0,100},{0.7,0.7,380},{0,0,100},{0.5,0.5,340},{0,0,100},{0.32,0.32,300}}, "death", true)
    end
end

local function onEnterVehicle(character)
    if character == player0() and CPV.Settings.onVehicle then
        CPV.pulse(0.35, 220, {{0.35,0.35,80},{0,0,60},{0.45,0.45,120}}, "carDoor")
    end
end

local function onChop(character)
    if character == player0() and CPV.Settings.onHammer then
        CPV.pulse(0.45, 180, nil, "chop")
    end
end

local function addEvent(name, fn)
    if Events[name] and Events[name].Add then Events[name].Add(safe(fn)) end
end
addEvent("OnTick", onTick)
addEvent("OnCreatePlayer", onCreatePlayer)
addEvent("OnWeaponSwing", onWeaponSwing)
addEvent("OnHitZombie", onHitZombie)
addEvent("OnZombieDead", onZombieDead)
addEvent("LevelPerk", onLevelPerk)
addEvent("OnPlayerDeath", onPlayerDeath)
addEvent("OnEnterVehicle", onEnterVehicle)
addEvent("OnExitVehicle", onEnterVehicle)
addEvent("OnWeaponHitTree", onChop)
addEvent("OnWeaponHitThumpable", onChop)

-- ------------------------------------------------------- extra events v1.1
-- Same pulse line goes to the app whatever destination is selected
-- there (phone OR controller): no event is phone-only or pad-only.
local xstate = {}
local function moodleLvl(p, names)
    if not (p.getMoodles and MoodleType) then return 0 end
    local m = p:getMoodles(); if not m then return 0 end
    for _, n in ipairs(names) do
        if MoodleType[n] then return m:getMoodleLevel(MoodleType[n]) end
    end
    return 0
end
local function timed(fn, key, gap)
    local t = nowMs()
    if xstate[key] and t - xstate[key] < gap then return end
    xstate[key] = t; fn()
end

local function extraTick()
    local p = player0()
    if not p or p:isDead() then return end
    local s = CPV.Settings; local t = nowMs()
    if xstate.next and t < xstate.next then return end
    xstate.next = t + 300
    -- cold / heat shivering & sweating, fever, extreme hunger/thirst
    if s.onColdHeat and moodleLvl(p, {"COLD","HYPERTHERMIA","HYPOTHERMIA"}) >= 3 then
        timed(function() CPV.pulse(0.22, 300, {{0.22,0.22,70},{0,0,50},{0.22,0.22,70},{0,0,50},{0.22,0.22,90}}, "coldHeat") end, "coldHeat", 2600)
    end
    if s.onFever and moodleLvl(p, {"SICK"}) >= 3 then
        timed(function() CPV.pulse(0.3, 420, nil, "fever") end, "fever", 3400)
    end
    if s.onExtreme and (moodleLvl(p, {"HUNGRY"}) >= 4 or moodleLvl(p, {"THIRST"}) >= 4) then
        timed(function() CPV.pulse(0.35, 360, {{0.35,0.35,140},{0,0,90},{0.3,0.3,160}}, "extreme") end, "extreme", 4200)
    end
    -- rain on the character
    if s.onRain and getClimateManager then
        local cm = getClimateManager()
        local rain = cm and cm.getPrecipitationIntensity and cm:getPrecipitationIntensity() or 0
        local outside = p:getCurrentSquare() and not p:getCurrentSquare():isInARoom()
        if rain and rain > 0.25 and outside then
            timed(function() CPV.pulse(0.14, 260, nil, "rain") end, "rain", 2800)
        end
    end
    -- swimming strokes
    local sq = p:getCurrentSquare()
    local inWater = sq and sq:getProperties() and sq:getProperties():has(IsoFlagType.water)
    if s.onSwim and inWater and (p:getVariableBoolean("isMoving") or (p.isPlayerMoving and p:isPlayerMoving())) then
        timed(function() CPV.pulse(0.3, 340, {{0.3,0.3,150},{0,0,70},{0.25,0.25,150}}, "swim") end, "swim", 1100)
    end
    -- house alarm nearby
    if s.onAlarm and sq and sq.getBuilding and sq:getBuilding() then
        local b = sq:getBuilding()
        local alarmed = b.isAlarmed and b:isAlarmed()
        if alarmed and not xstate.alarmed then
            CPV.pulse(0.7, 650, {{0.7,0.7,180},{0,0,90},{0.7,0.7,180},{0,0,90},{0.7,0.7,180}}, "alarm", true)
        end
        xstate.alarmed = alarmed
    end
    -- generator humming nearby (3x3 squares, guarded)
    if s.onGenerator and sq then
        local found = false
        for dx = -2, 2 do for dy = -2, 2 do
            local cell = getCell and getCell() or nil
            local n = cell and cell:getGridSquare(sq:getX()+dx, sq:getY()+dy, sq:getZ()) or nil
            if n and n.getObjects then
                local objs = n:getObjects()
                for i = 0, objs:size()-1 do
                    local o = objs:get(i)
                    if o and o.isGenerator and o:isGenerator() and o.isRunning and o:isRunning() then found = true end
                end
            end
        end end
        if found then timed(function() CPV.pulse(0.16, 380, nil, "generator") end, "generator", 2200) end
    end
    -- vehicle: flat tire thump, engine failing, pushing the car
    local v = p:getVehicle()
    if v then
        local speed = math.abs(v:getCurrentSpeedKmHour())
        if s.onFlatTire and speed > 8 and v.getPartById then
            for _, id in ipairs({"TireFrontLeft","TireFrontRight","TireRearLeft","TireRearRight"}) do
                local part = v:getPartById(id)
                if part and part.getContainerContentAmount and part:getContainerContentAmount() <= 0 then
                    timed(function() CPV.pulse(0.5, 200, nil, "flatTire") end, "flatTire", 650)
                    break
                end
            end
        end
        if s.onEngineFail and v.isEngineRunning and v:isEngineRunning() and v.getEngineCondition then
            local cond = v:getEngineCondition()
            if cond and cond < 25 then
                timed(function() CPV.pulse(0.4, 300, {{0.4,0.4,90},{0,0,70},{0.3,0.3,110}}, "engineFail") end, "engineFail", 1700)
            end
        end
    elseif s.onPushCar and sq then
        -- next to a vehicle, moving, engine off: pushing effort
        local cell = getCell and getCell() or nil
        local nearVeh = false
        if cell then
            for dx = -1, 1 do for dy = -1, 1 do
                local n = cell:getGridSquare(sq:getX()+dx, sq:getY()+dy, sq:getZ())
                if n and n.getVehicleContainer and n:getVehicleContainer() then nearVeh = true end
            end end
        end
        if nearVeh and p:getVariableBoolean("isMoving") then
            timed(function() CPV.pulse(0.3, 420, nil, "pushCar") end, "pushCar", 1000)
        end
    end
    -- item wear (condition drop that is not a break)
    local hand = p:getPrimaryHandItem()
    if hand and s.onItemWear then
        local cond = hand:getCondition()
        if xstate.hand == hand and xstate.cond and cond < xstate.cond and cond > 0 then
            timed(function() CPV.pulse(0.2, 140, nil, "itemWear") end, "itemWear", 900)
        end
        xstate.hand = hand; xstate.cond = cond
    end
end
addEvent("OnTick", extraTick)

-- distant gunshot / explosion: swings by someone else, far away
local function onOtherSwing(character, weapon)
    local p = player0()
    if not p or character == p or not weapon then return end
    if not (weapon.isRanged and weapon:isRanged()) then return end
    local d = math.abs(character:getX() - p:getX()) + math.abs(character:getY() - p:getY())
    if d > 12 and CPV.Settings.onDistantShot then
        CPV.pulse(math.max(0.15, 0.6 - d / 120), 300, nil, "distantShot")
    end
end
addEvent("OnWeaponSwing", onOtherSwing)
addEvent("OnExplosion", function()
    if CPV.Settings.onExplosion then CPV.pulse(0.9, 700, nil, "explosion", true) end
end)

-- timed actions: door open/close/locked, hammer, dig, saw, force,
-- unbarricade, forage, fishing, action finished. One hook, own code.
local function className(action)
    local mt = getmetatable(action)
    if mt and mt.__type then return tostring(mt.__type) end
    return tostring(action.Type or "")
end
local function hookTimed()
    if not (ISBaseTimedAction and ISBaseTimedAction.perform) then return end
    local origPerform = ISBaseTimedAction.perform
    ISBaseTimedAction.perform = function(self, ...)
        local ok, err = pcall(function()
            local p = player0()
            if not p or self.character ~= p then return end
            local s = CPV.Settings
            local name = className(self)
            local function has(sub) return name:find(sub, 1, true) ~= nil end
            if has("Door") or has("Gate") or has("Window") then
                if s.onDoor then CPV.pulse(0.38, 230, {{0.38,0.38,90},{0,0,50},{0.3,0.3,110}}, "door") end
            elseif has("Barricade") and (has("Remove") or has("Unbarricade")) then
                if s.onUnbarricade then CPV.pulse(0.5, 260, nil, "unbarricade") end
            elseif has("Barricade") or has("Hammer") or has("Build") then
                if s.onHammer then CPV.pulse(0.5, 220, nil, "hammer") end
            elseif has("Dig") or has("Saw") or has("Chop") or has("Cut") then
                if s.onDigSaw then CPV.pulse(0.42, 240, nil, "digSaw") end
            elseif has("Forage") or has("Search") then
                if s.onForage then CPV.pulse(0.3, 300, {{0.3,0.3,110},{0,0,70},{0.45,0.45,150}}, "forage") end
            elseif has("Fish") then
                if s.onFishing then CPV.pulse(0.55, 420, {{0.3,0.3,100},{0,0,60},{0.55,0.55,220}}, "fishing", true) end
            elseif has("Force") or has("Pry") or has("Break") then
                if s.onForceDoor then CPV.pulse(0.75, 380, nil, "forceDoor", true) end
            elseif s.onActionDone then
                CPV.pulse(0.18, 150, nil, "actionDone")
            end
        end)
        if not ok then print("[CPV] " .. tostring(err)) end
        return origPerform(self, ...)
    end
    -- locked door/window rattle + empty gun click start here
    if ISBaseTimedAction.start then
        local origStart = ISBaseTimedAction.start
        ISBaseTimedAction.start = function(self, ...)
            local ok, err = pcall(function()
                local p = player0()
                if p and self.character == p and CPV.Settings.onDoor then
                    local name = className(self)
                    if name:find("Door", 1, true) or name:find("Window", 1, true) then
                        CPV.pulse(0.3, 190, {{0.3,0.3,70},{0,0,50},{0.35,0.35,90}}, "doorStart")
                    end
                end
            end)
            if not ok then print("[CPV] " .. tostring(err)) end
            return origStart(self, ...)
        end
    end
end
pcall(hookTimed)

-- empty gun click + shove/stomp feel through weapon swing with no ammo
local function onSwingExtra(character, weapon)
    if character ~= player0() or not weapon then return end
    local s = CPV.Settings
    if weapon.isRanged and weapon:isRanged() then
        local ammo = weapon.getCurrentAmmoCount and weapon:getCurrentAmmoCount() or nil
        if ammo == 0 and s.onEmptyGun then
            CPV.pulse(0.35, 160, {{0.35,0.35,60},{0,0,45},{0.25,0.25,70}}, "emptyGun", true)
        end
    elseif s.onPush then
        -- melee swing/shove whoosh-thump (hit itself pulses separately)
        timed(function() CPV.pulse(0.22, 150, nil, "push") end, "push", 350)
    end
end
addEvent("OnWeaponSwing", onSwingExtra)
addEvent("OnWeaponHitXp", function(owner, weapon, hitObject)
    if owner == player0() and CPV.Settings.onStomp then
        timed(function() CPV.pulse(0.42, 200, nil, "stompHit") end, "stompHit", 300) -- ~15% weaker
    end
end)

-- ------------------------------------------------------- pulse state designs
-- Eduardo's drawings, shared with Camera Shake (same triggers, timing
-- and envelope, static rest between pulses, one state at a time):
--   BITE   strong impact tapering down, then a weak rhythmic pulse
--          until the bite is treated; treated = stops.
--   PANIC  one strong pulse, a medium one, then pulsing while it lasts.
--   SCARE  a peak that fades away on its own back to stillness.
--   DYING  pulses get closer together and stronger as health drops;
--          death is the last long vibration tapering to stillness.
local S = {
    nextPoll = 0, bittenCount = nil, biteNextAt = 0, biteImpactUntil = 0,
    panicLevel = 0, panicNextAt = 0, panicHist = {},
    scareCooldownUntil = 0, dyingNextAt = 0,
}
local HEART = {
    [1] = { interval = 1100, strength = 0.45 },
    [2] = { interval = 900,  strength = 0.60 },
    [3] = { interval = 700,  strength = 0.80 },
    [4] = { interval = 520,  strength = 1.00 },
}
local function clampN(v, lo, hi) return math.max(lo, math.min(hi, v)) end
local function panicLevelOf(p)
    -- Existence-checked calls only: calling a missing Java method makes
    -- Kahlua log a stack trace even inside pcall (the getPanic lesson).
    if not (MoodleType and MoodleType.PANIC and p.getMoodles) then return 0 end
    local m = p:getMoodles()
    if not (m and m.getMoodleLevel) then return 0 end
    local ok, lvl = pcall(function() return m:getMoodleLevel(MoodleType.PANIC) end)
    if ok and type(lvl) == "number" then return clampN(lvl, 0, 4) end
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
    local t = nowMs()
    if t < S.nextPoll then return end
    S.nextPoll = t + 100
    CPV.refreshSettings()
    local s = CPV.Settings
    if not s.enabled then return end
    local p = player0()
    if not p then return end
    local okDead, dead = pcall(function() return p:isDead() end)
    if okDead and dead then return end
    local due = {}

    -- DYING: health < 30, spacing shrinks, strength grows
    local health = healthOf(p)
    if s.stateDying and s.onLowHealth and health and health > 0 and health < 30 then
        if t >= S.dyingNextAt then
            local k = clampN(1 - health / 30, 0, 1)
            local interval = math.floor(1600 - 1050 * k)
            local strength = 0.35 + 0.60 * k
            S.dyingNextAt = t + interval
            due[#due + 1] = { prio = 1, name = "dying", fn = function()
                CPV.pulse(strength, 290, {
                    { strength, strength, 110 }, { 0, 0, 90 },
                    { strength * 0.65, strength * 0.65, 90 },
                }, "dying", true)
            end }
        end
    else
        S.dyingNextAt = 0
    end

    -- BITE: strong impact tapering, weak pulse until treated
    if s.stateBite and s.onBite then
        local count = bittenCountOf(p)
        if count ~= nil then
            if S.bittenCount ~= nil and count > S.bittenCount then
                -- peak 0.85: ~15% weaker than the old full-strength bite
                local steps = {
                    { 0.85, 0.85, 180 }, { 0, 0, 60 },
                    { 0.72, 0.72, 160 }, { 0, 0, 60 },
                    { 0.55, 0.55, 140 }, { 0, 0, 70 },
                    { 0.38, 0.38, 120 },
                }
                S.biteImpactUntil = t + 790
                S.biteNextAt = t + 790 + 900
                due[#due + 1] = { prio = 2, name = "bite", fn = function()
                    CPV.pulse(0.85, 790, steps, "bite", true)
                end }
                print("[CPV] bite: impact + pulse until treated")
            end
            S.bittenCount = count
        end
        if t >= S.biteNextAt and t >= S.biteImpactUntil and biteUntreated(p) then
            S.biteNextAt = t + 1400
            due[#due + 1] = { prio = 2, name = "bitePulse", fn = function()
                CPV.pulse(0.22, 280, {
                    { 0.22, 0.22, 90 }, { 0, 0, 110 }, { 0.14, 0.14, 80 },
                }, "bitePulse", true)
            end }
        end
    end

    -- PANIC + SCARE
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
    local scare = s.stateScare and level - minRecent >= 2 and level >= 2
        and t >= S.scareCooldownUntil
    if scare then
        S.scareCooldownUntil = t + 6000
        S.panicNextAt = t + 900
        due[#due + 1] = { prio = 4, name = "scare", fn = function()
            CPV.pulse(0.9, 770, {
                { 0.9, 0.9, 160 }, { 0, 0, 60 },
                { 0.65, 0.65, 140 }, { 0, 0, 90 },
                { 0.4, 0.4, 110 }, { 0, 0, 120 },
                { 0.22, 0.22, 90 },
            }, "scare", true)
        end }
        print("[CPV] scare: peak fading to stillness")
    elseif s.statePanic and s.onPanic and level >= 1 then
        if prevLevel == 0 then
            S.panicNextAt = t + 800
            due[#due + 1] = { prio = 3, name = "panicEntry", fn = function()
                CPV.pulse(0.8, 370, {
                    { 0.8, 0.8, 140 }, { 0, 0, 70 }, { 0.5, 0.5, 160 },
                }, "panicEntry", true)
            end }
        elseif t >= S.panicNextAt then
            local cfg = HEART[level] or HEART[1]
            S.panicNextAt = t + cfg.interval
            local str = cfg.strength
            due[#due + 1] = { prio = 3, name = "panic", fn = function()
                CPV.pulse(str, 220, {
                    { str, str, 70 }, { 0, 0, 90 }, { str * 0.6, str * 0.6, 60 },
                }, "panic", true)
            end }
        end
    end
    S.panicLevel = level

    -- one state at a time, most important first; rest wait a beat
    if #due > 0 then
        table.sort(due, function(a, b) return a.prio < b.prio end)
        _G.UECS_StatePulseAt = _G.UECS_StatePulseAt or {}
        if due[1].name then _G.UECS_StatePulseAt[due[1].name] = t end
        due[1].fn()
        if #due > 1 then
            S.dyingNextAt = math.max(S.dyingNextAt, t + 350)
            S.biteNextAt = math.max(S.biteNextAt, t + 350)
            S.panicNextAt = math.max(S.panicNextAt, t + 350)
        end
    end
end
addEvent("OnTick", pollStates)

-- ------------------------------------------------------- start indicator
-- Small green gamepad shaking just LEFT of centre when entering the
-- world (Camera Shake draws its little screen just right of centre,
-- side by side, never overlapping). Grey with a red X when disabled.
local hud, hudUntil, hudShownAt, startAt = nil, 0, 0, nil
local function drawGamepad(ui, cx, cy, scale, alpha, enabled)
    local r, g, b = 0.25, 0.9, 0.35
    if not enabled then r, g, b = 0.45, 0.45, 0.45 end
    local w, h = 54 * scale, 30 * scale
    local x, y = cx - w / 2, cy - h / 2
    ui:drawRect(x, y, w, h, alpha, r * 0.35, g * 0.35, b * 0.35)
    ui:drawRectBorder(x, y, w, h, alpha, r, g, b)
    ui:drawRect(x - 6 * scale, y + h * 0.45, 10 * scale, 16 * scale, alpha, r * 0.35, g * 0.35, b * 0.35)
    ui:drawRect(x + w - 4 * scale, y + h * 0.45, 10 * scale, 16 * scale, alpha, r * 0.35, g * 0.35, b * 0.35)
    ui:drawRect(x + w * 0.18, y + h * 0.42, 14 * scale, 5 * scale, alpha, r, g, b)
    ui:drawRect(x + w * 0.18 + 4.5 * scale, y + h * 0.42 - 4.5 * scale, 5 * scale, 14 * scale, alpha, r, g, b)
    ui:drawRect(x + w * 0.72, y + h * 0.25, 6 * scale, 6 * scale, alpha, r, g, b)
    ui:drawRect(x + w * 0.84, y + h * 0.45, 6 * scale, 6 * scale, alpha, r, g, b)
    ui:drawRect(x + w * 0.72, y + h * 0.65, 6 * scale, 6 * scale, alpha, r, g, b)
    if not enabled then
        for i = 0, 8 do
            ui:drawRect(x + i * w / 9, y + i * h / 9, 4 * scale, 4 * scale, alpha, 0.9, 0.25, 0.25)
            ui:drawRect(x + w - (i + 1) * w / 9, y + i * h / 9, 4 * scale, 4 * scale, alpha, 0.9, 0.25, 0.25)
        end
    end
end
local function showIndicator()
    if not CPV.Settings.showIndicator then return end
    if not (ISUIElement and ISUIElement.derive) then
        print("[CPV] indicator: ISUIElement unavailable")
        return
    end
    if hud then pcall(function() hud:removeFromUIManager() end); hud = nil end
    local ok, err = pcall(function()
        local core = getCore()
        local sw, sh = core:getScreenWidth(), core:getScreenHeight()
        local scale = clampN(sw / 1280, 0.8, 1.6)
        local W, H = 96 * scale, 84 * scale
        local Hud = ISUIElement:derive("CPVIndicatorHud")
        function Hud:render()
            local t = nowMs()
            local remain = hudUntil - t
            if remain <= 0 then
                self:removeFromUIManager()
                if hud == self then hud = nil end
                return
            end
            local alpha = clampN(remain / 900, 0, 1)
            local age = t - hudShownAt
            if age < 250 then alpha = alpha * (age / 250) end
            local amp = (t - hudShownAt < 700) and 3 or 1.2
            local wob = math.sin(t / 28) * amp
            local wobY = math.cos(t / 34) * amp * 0.6
            local enabled = CPV.Settings.enabled and CPVJ ~= nil
            self:drawRect(0, 0, self.width, self.height, alpha * 0.55, 0.03, 0.05, 0.04)
            self:drawRectBorder(0, 0, self.width, self.height, alpha * 0.8, 0.25, 0.9, 0.35)
            drawGamepad(self, self.width / 2 + wob, self.height / 2 - 10 * scale + wobY,
                scale, alpha, enabled)
            local font = UIFont and UIFont.Small or nil
            if font then
                self:drawTextCentre(enabled and "CPV OK" or "CPV OFF",
                    self.width / 2 + wob, self.height - 24 * scale,
                    0.85, 1, 0.85, alpha, font)
            end
        end
        -- just left of centre: Camera Shake sits just right of centre
        local o = ISUIElement.new(Hud, sw / 2 - W - 6 * scale, (sh - H) / 2, W, H)
        o:initialise()
        o:addToUIManager()
        hud = o
        hudShownAt = nowMs()
        hudUntil = hudShownAt + 4500
        print("[CPV] indicator left of centre: enabled="
            .. tostring(CPV.Settings.enabled) .. " bridge=" .. tostring(CPVJ ~= nil))
    end)
    if not ok then print("[CPV] indicator failed: " .. tostring(err)) end
end
function CPV.scheduleStart()
    if startAt then return end
    startAt = nowMs() + 2000
end
local function startTick()
    if not startAt or nowMs() < startAt then return end
    startAt = nil
    CPV.refreshSettings()
    print("[CPV] v" .. CPV.VERSION .. " active | bridge CPVJ=" .. tostring(CPVJ ~= nil)
        .. " rumble=" .. tostring(CPVJ and type(CPVJ.rumble) or "nil"))
    showIndicator()
    if CPV.Settings.testOnStart then
        CPV.pulse(0.7, 420, {{0.7,0.7,150},{0,0,80},{0.7,0.7,220}}, "test", true)
    end
end
addEvent("OnTick", startTick)
addEvent("OnGameStart", function() CPV.scheduleStart() end)
