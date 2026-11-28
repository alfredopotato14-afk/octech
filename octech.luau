getgenv().octechLastError = nil
local __octechOk, __octechErr = pcall(function()
local OBELUS_URL = "https://raw.githubusercontent.com/i77lhm/Libraries/879012766768706f8e9b8220b61844b28c7df9eb/Obelus/Library.lua"
local obelusSource = game:HttpGet(OBELUS_URL)
local function srcReplace(src, from, to)
    local a, b = string.find(src, from, 1, true)
    if not a then return src end
    return string.sub(src, 1, a - 1) .. to .. string.sub(src, b + 1)
end
obelusSource = srcReplace(obelusSource, 'directory = "obels"', 'directory = "opencode.vip"')
obelusSource = srcReplace(
    obelusSource,
    '                    if type(v) == "table" and not v["active"] then\n'
        .. '                        function_set(hex(v["Color"]), v["Transparency"])',
    '                    if type(v) == "table" and v["key"] ~= nil then\n'
        .. '                        function_set(v)\n'
        .. '                    elseif type(v) == "table" and not v["active"] then\n'
        .. '                        function_set(hex(v["Color"]), v["Transparency"])'
)
obelusSource = srcReplace(obelusSource, "flags[cfg.flag] = button.text", "flags[cfg.flag] = button.Text")
obelusSource = srcReplace(obelusSource, "cfg.callback(button.text)", "cfg.callback(button.Text)")
obelusSource = srcReplace(obelusSource, "    getgenv().library = {", "    local library\n    library = {")
obelusSource = srcReplace(
    obelusSource,
    "\n    }\n\n    local themes",
    "\n    }\n    getgenv().library = library\n\n    local themes"
)
do
    local old = getgenv().library
    if old and type(old.unloadMenu) == "function" then
        pcall(function() old:unloadMenu() end)
    end
    getgenv().library = nil
end
local Library, Notifications, Themes = loadstring(obelusSource)()
Library.__index = Library
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer
local PREV = getgenv().opencode or getgenv().octech
if PREV then
    pcall(function()
        for _, conn in ipairs(PREV.conns or {}) do conn:Disconnect() end
    end)
    pcall(function()
        if PREV.espGui then PREV.espGui:Destroy() end
    end)
    pcall(function()
        if PREV.hbGui then PREV.hbGui:Destroy() end
    end)
    pcall(function()
        if PREV.watermarkGui then PREV.watermarkGui:Destroy() end
    end)
    pcall(function()
        for part, rec in pairs(PREV.hitboxApplied or {}) do
            if part.Parent then part.Size = rec.orig end
        end
    end)
    pcall(function()
        for p in pairs(PREV.marleyHidden or {}) do
            if p.Parent then p.CanQuery = true end
        end
    end)
    pcall(function()
        for s in pairs(PREV.marleyCharScripts or {}) do
            if s.Parent then s.Disabled = false end
        end
        for s in pairs(PREV.marleyUnitScripts or {}) do
            if s.Parent then s.Disabled = false end
        end
    end)
    pcall(function()
        if PREV.esp then
            for _, e in ipairs(PREV.esp.entries or {}) do
                for _, d in ipairs({ e.main, e.sub, e.box, e.tracer }) do
                    if d then pcall(function() d:Remove() end) end
                end
            end
        end
    end)
    pcall(function()
        if PREV.gui then PREV.gui:Destroy() end
    end)
    pcall(function()
        if PREV.obsidian then PREV.obsidian:Unload() end
    end)
end
local GEN = (getgenv().octechGen or 0) + 1
getgenv().octechGen = GEN
local SELF = {}
local conns = {}
local Window = Library:window({
    name = '<font color="rgb(170,85,235)">opencode.vip</font>',
    size = UDim2.new(0, 700, 0, 520),
})
SELF.library = Library
SELF.window = Window
SELF.gui = Library.gui
if SELF.gui then SELF.gui.ResetOnSpawn = false end
SELF.menuOpen = true
SELF.uiReady = false
local Pages = {
    Main = Window:tab({ name = "Main" }),
    ESP = Window:tab({ name = "ESP" }),
    Hitboxes = Window:tab({ name = "Hitboxes" }),
    HvH = Window:tab({ name = "HvH" }),
    Settings = Window:tab({ name = "Settings" }),
}
SELF.pages = Pages
local function flag(name)
    local v = Library.flags[name]
    if type(v) == "table" then
        if typeof(v.Color) == "Color3" then return v.Color end
    end
    return v
end
local function getGear()
    local ch = LP.Character
    if not ch then return nil end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    return hum:FindFirstChild("Gear")
end
local function getGearScript()
    local hold = workspace:FindFirstChild(LP.Name)
    if not hold then return nil end
    local g = hold:FindFirstChild("Gear")
    if g and g:IsA("LocalScript") then return g end
    return nil
end
local function getReloadRemote()
    local gearScript = getGearScript()
    local events = gearScript and gearScript:FindFirstChild("Events")
    return events and events:FindFirstChild("BladeReload")
end
local function rand(a, b)
    return a + math.random() * (b - a)
end
local function safeCall(fn)
    local ok, err = pcall(fn)
    if not ok then
        SELF.lastError = tostring(err)
        SELF.errorCount = (SELF.errorCount or 0) + 1
    end
end
local function inMatch()
    local team = LP.Team
    if not team or team.Name == "Choosing" or team.Name == "Training Corps" then
        return false
    end
    local gsv = workspace:FindFirstChild("GameStateValues")
    local loading = gsv and gsv:FindFirstChild("GameLoading")
    if loading and loading.Value == true then return false end
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return true
end
local function gearReady(gear)
    if not inMatch() or not gear then return false end
    local equipped = gear:FindFirstChild("GearEquipped")
    return equipped ~= nil and equipped.Value == true
end
local GAS_FLOOR = 900
local lastFill = 0
local function refillGas()
    local gear = getGear()
    if not gearReady(gear) then return end
    local gas = gear:FindFirstChild("Gas")
    if not gas then return end
    if gas.Value > GAS_FLOOR then return end
    if gas.Value <= 150 then
        gas.Value = math.floor(rand(1200, 1400))
        lastFill = os.clock()
        return
    end
    if os.clock() - lastFill < 0.45 then return end
    lastFill = os.clock()
    gas.Value = math.floor(rand(1500, 1940))
end
local nextReload = 0
local nextBladeTopUp = 0
local function sustainBlades()
    local gear = getGear()
    if not gearReady(gear) then return end
    local blades = gear:FindFirstChild("Blades")
    local dur = gear:FindFirstChild("BladeDurability")
    local up = gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    if not (blades and dur and eff) then return end
    local maxDur = eff.Value
    if maxDur <= 0 then return end
    if blades.Value <= 2 and os.clock() >= nextBladeTopUp then
        nextBladeTopUp = os.clock() + rand(0.18, 0.4)
        blades.Value = math.random(4, 7)
    end
    if dur.Value < maxDur * 0.35 and os.clock() >= nextReload then
        nextReload = os.clock() + rand(2.6, 4.4)
        local reload = getReloadRemote()
        if reload then pcall(function() reload:FireServer(eff or maxDur) end) end
        dur.Value = maxDur * rand(0.93, 1.0)
    end
end
local function applyNoTitanDetection()
    local ch = LP.Character
    if not ch then return end
    for _, name in ipairs({ "TitanDetector", "LocalTouchedTitanDetector" }) do
        local s = ch:FindFirstChild(name)
        if s and s:IsA("LocalScript") and not s.Disabled then
            s.Disabled = true
        end
    end
end
local MARLEY_SCRIPT_HINTS = {
    "marley", "marly", "detect", "detector", "spotted", "targeted", "sight",
}
local function marleyScriptMatches(name)
    local n = string.lower(name)
    for _, h in ipairs(MARLEY_SCRIPT_HINTS) do
        if string.find(n, h, 1, true) then return true end
    end
    return false
end
local function hideFromMarleyQueries(ch)
    if not SELF.marleyHidden then SELF.marleyHidden = {} end
    for _, p in ipairs(ch:GetDescendants()) do
        if p:IsA("BasePart") and p.CanQuery then
            SELF.marleyHidden[p] = true
            p.CanQuery = false
        end
    end
end
local function restoreMarleyScripts()
    for s in pairs(SELF.marleyCharScripts or {}) do
        if s.Parent then pcall(function() s.Disabled = false end) end
    end
    SELF.marleyCharScripts = nil
    for s in pairs(SELF.marleyUnitScripts or {}) do
        if s.Parent then pcall(function() s.Disabled = false end) end
    end
    SELF.marleyUnitScripts = nil
end
local function releaseNoMarleyDetection()
    for p in pairs(SELF.marleyHidden or {}) do
        if p.Parent then pcall(function() p.CanQuery = true end) end
    end
    SELF.marleyHidden = nil
    restoreMarleyScripts()
    SELF.marleyLastHealth = nil
    SELF.marleyLastScan = nil
    SELF.marleyUnitAlive = nil
    SELF.marleyLastRestore = nil
end
local function applyNoMarleyDetection()
    local ch = LP.Character
    if not ch then return end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local now = os.clock()
    if now - (SELF.marleyLastScan or 0) > 0.5 then
        SELF.marleyLastScan = now
        SELF.marleyCharScripts = SELF.marleyCharScripts or {}
        for _, s in ipairs(ch:GetDescendants()) do
            if s:IsA("LocalScript") and not s.Disabled and marleyScriptMatches(s.Name) then
                s.Disabled = true
                SELF.marleyCharScripts[s] = true
            end
        end
        local anyAlive = false
        local folder = workspace:FindFirstChild("OnGameMarleyUnits")
        if folder then
            SELF.marleyUnitScripts = SELF.marleyUnitScripts or {}
            for _, d in ipairs(folder:GetDescendants()) do
                if d:IsA("Humanoid") and d.Health > 0 then
                    anyAlive = true
                elseif d:IsA("LocalScript") and not d.Disabled then
                    d.Disabled = true
                    SELF.marleyUnitScripts[d] = true
                end
            end
        end
        SELF.marleyUnitAlive = anyAlive
        for _, v in ipairs(ch:GetDescendants()) do
            if v:IsA("BoolValue") and v.Value then
                local n = string.lower(v.Name)
                if n == "detected" or n == "spotted" or n == "targeted"
                    or n == "seen" or n == "marleydetected" then
                    v.Value = false
                end
            end
        end
        hideFromMarleyQueries(ch)
    end
    if SELF.marleyUnitAlive then
        local last = SELF.marleyLastHealth
        if last and hum.Health < last then
            pcall(function() hum.Health = last end)
        end
        SELF.marleyLastHealth = hum.Health
        local burning = hum:FindFirstChild("Burning")
        if burning and burning.Value then burning.Value = false end
        local burned = hum:FindFirstChild("Burned")
        if burned and burned.Value then burned.Value = false end
    else
        SELF.marleyLastHealth = hum.Health
    end
end
local STAMINA_MAX = 2400
local function applyInfiniteStamina()
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local st = hum:FindFirstChild("Stamina")
    if st and st.Value < STAMINA_MAX then st.Value = STAMINA_MAX end
end
SELF.applyInfiniteStamina = applyInfiniteStamina
local applyNoBurn
local HOOD_DUMMY = "octech_hood_dummy"
local lastHoodCheck = 0
local function hoodGui()
    local pg = LP:FindFirstChild("PlayerGui")
    return pg and pg:FindFirstChild("LowHealthGui")
end
local function blockHoodRemote()
    local gui = hoodGui()
    if not gui then return end
    local ev = gui:FindFirstChild("LoseHoodEvent")
    if ev and ev:GetAttribute(HOOD_DUMMY) then
        SELF.hoodBlocked = true
        return
    end
    if ev then
        local stale = gui:FindFirstChild("LoseHoodEvent_real")
        if stale and stale ~= ev then stale.Name = "LoseHoodEvent_old" end
        ev.Name = "LoseHoodEvent_real"
    end
    local dummy = Instance.new("RemoteEvent")
    dummy.Name = "LoseHoodEvent"
    dummy:SetAttribute(HOOD_DUMMY, true)
    dummy.Parent = gui
    SELF.hoodBlocked = true
end
local function releaseHoodRemote()
    local gui = hoodGui()
    if not gui then return end
    local ev = gui:FindFirstChild("LoseHoodEvent")
    if ev and ev:GetAttribute(HOOD_DUMMY) then ev:Destroy() end
    local real = gui:FindFirstChild("LoseHoodEvent_real")
    if real then real.Name = "LoseHoodEvent" end
    local old = gui:FindFirstChild("LoseHoodEvent_old")
    if old then old:Destroy() end
    SELF.hoodBlocked = false
end
local function requestHoodOn(force)
    local now = os.clock()
    if not force and now - (SELF.lastHoodRequest or 0) < 3.0 then return end
    SELF.lastHoodRequest = now
    if SELF.hoodRequestPending then return end
    local ch = LP.Character
    local cloak = ch and ch:FindFirstChild("Cloak")
    if not (cloak and cloak:FindFirstChild("HoodOn")) then return end
    local pg = LP:FindFirstChild("PlayerGui")
    local menu = pg and pg:FindFirstChild("MenuGui")
    local cc = menu and menu:FindFirstChild("ClothesChange")
    if not cc then return end
    SELF.hoodRequestPending = true
    task.spawn(function()
        pcall(function() cc:InvokeServer("Hood", nil, true) end)
        SELF.hoodRequestPending = false
    end)
end
local function bindHoodButtons()
    local pg = LP:FindFirstChild("PlayerGui")
    local menu = pg and pg:FindFirstChild("MenuGui")
    local cs = menu and menu:FindFirstChild("CustomizationScreen")
    if not cs then return end
    local hb = cs:FindFirstChild("HoodButton")
    if hb and SELF.hoodButtonInst ~= hb then
        if SELF.hoodButtonConn then pcall(function() SELF.hoodButtonConn:Disconnect() end) end
        SELF.hoodButtonInst = hb
        SELF.hoodButtonConn = hb.MouseButton1Click:Connect(function()
            SELF.hoodUserClick = os.clock()
        end)
    end
    local cb = cs:FindFirstChild("CloakButton")
    if cb and SELF.hoodCloakInst ~= cb then
        if SELF.hoodCloakConn then pcall(function() SELF.hoodCloakConn:Disconnect() end) end
        SELF.hoodCloakInst = cb
        SELF.hoodCloakConn = cb.MouseButton1Click:Connect(function()
            SELF.hoodUserClick = os.clock()
        end)
    end
end
local function hoodUserRemovalRecent()
    return SELF.hoodUserClick ~= nil and (os.clock() - SELF.hoodUserClick) < 3.0
end
local function bindHoodVisuals(cloak)
    if SELF.hoodCloakInst == cloak then return end
    if SELF.hoodOnConn then pcall(function() SELF.hoodOnConn:Disconnect() end) end
    if SELF.hoodOffConn then pcall(function() SELF.hoodOffConn:Disconnect() end) end
    SELF.hoodCloakInst = cloak
    SELF.hoodOnConn, SELF.hoodOffConn = nil, nil
    local on = cloak:FindFirstChild("HoodOn")
    local off = cloak:FindFirstChild("HoodOff")
    if on then
        SELF.hoodOnConn = on:GetPropertyChangedSignal("Transparency"):Connect(function()
            if flag("octech_nohood") and SELF.hoodArmed and on.Transparency > 0 then
                on.Transparency = 0
            end
        end)
    end
    if off then
        SELF.hoodOffConn = off:GetPropertyChangedSignal("Transparency"):Connect(function()
            if flag("octech_nohood") and SELF.hoodArmed and off.Transparency < 1 then
                off.Transparency = 1
            end
        end)
    end
end
local function bindHoodHealth(hum)
    if SELF.hoodHum ~= hum then
        if SELF.hoodConn then pcall(function() SELF.hoodConn:Disconnect() end) end
        SELF.hoodHum = hum
        local last = hum.Health
        SELF.hoodConn = hum.HealthChanged:Connect(function(h)
            local dropped = h < last
            last = h
            if dropped and flag("octech_nohood") and SELF.hoodArmed and not hoodUserRemovalRecent() then
                requestHoodOn(true)
            end
        end)
    end
    local hood = hum:FindFirstChild("Hood")
    if hood and SELF.hoodValueHum ~= hood then
        if SELF.hoodValueConn then pcall(function() SELF.hoodValueConn:Disconnect() end) end
        SELF.hoodValueHum = hood
        SELF.hoodValueConn = hood:GetPropertyChangedSignal("Value"):Connect(function()
            if hood.Value ~= false or not flag("octech_nohood") or not SELF.hoodArmed then return end
            if hoodUserRemovalRecent() then
                SELF.hoodArmed = nil
                return
            end
            hood.Value = true
            requestHoodOn(true)
        end)
    end
end
local function applyNoHoodLoss()
    local now = os.clock()
    if now - lastHoodCheck < 0.2 then return end
    lastHoodCheck = now
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local hood = hum:FindFirstChild("Hood")
    if not hood then return end
    blockHoodRemote()
    bindHoodButtons()
    bindHoodHealth(hum)
    if hood.Value then
        if not SELF.hoodArmed then
            SELF.hoodArmed = true
            requestHoodOn(true)
        else
            requestHoodOn(false)
        end
    elseif SELF.hoodArmed then
        if hoodUserRemovalRecent() then
            SELF.hoodArmed = nil
            return
        end
        hood.Value = true
        requestHoodOn(true)
    else
        return
    end
    local cloak = ch:FindFirstChild("Cloak")
    if cloak then
        bindHoodVisuals(cloak)
        local on = cloak:FindFirstChild("HoodOn")
        local off = cloak:FindFirstChild("HoodOff")
        if on and on.Transparency > 0 then on.Transparency = 0 end
        if off and off.Transparency < 1 then off.Transparency = 1 end
    end
end
conns[#conns + 1] = LP.CharacterAdded:Connect(function()
    SELF.hoodArmed = nil
    SELF.lastHoodRequest = nil
    SELF.hoodUserClick = nil
    if SELF.hoodConn then pcall(function() SELF.hoodConn:Disconnect() end) end
    if SELF.hoodValueConn then pcall(function() SELF.hoodValueConn:Disconnect() end) end
    if SELF.hoodOnConn then pcall(function() SELF.hoodOnConn:Disconnect() end) end
    if SELF.hoodOffConn then pcall(function() SELF.hoodOffConn:Disconnect() end) end
    SELF.hoodConn = nil
    SELF.hoodHum = nil
    SELF.hoodValueConn = nil
    SELF.hoodValueHum = nil
    SELF.hoodOnConn = nil
    SELF.hoodOffConn = nil
    SELF.hoodCloakInst = nil
    SELF.marleyHidden = nil
end)
local BURN_DUMMY = "octech_burn_dummy"
local lastBurnCheck = 0
local lastBurnDouse = 0
local function burnEvents()
    return workspace:FindFirstChild("HumanEvents")
end
local function blockBurnRemote()
    local hu = burnEvents()
    if not hu then return end
    local ev = hu:FindFirstChild("LocalBurningEvent")
    if ev and ev:GetAttribute(BURN_DUMMY) then
        SELF.burnBlocked = true
        return
    end
    if ev then
        local stale = hu:FindFirstChild("LocalBurningEvent_real")
        if stale and stale ~= ev then stale.Name = "LocalBurningEvent_old" end
        ev.Name = "LocalBurningEvent_real"
    end
    local dummy = Instance.new("RemoteEvent")
    dummy.Name = "LocalBurningEvent"
    dummy:SetAttribute(BURN_DUMMY, true)
    dummy.Parent = hu
    SELF.burnBlocked = true
end
local function releaseBurnRemote()
    local hu = burnEvents()
    if not hu then return end
    local ev = hu:FindFirstChild("LocalBurningEvent")
    if ev and ev:GetAttribute(BURN_DUMMY) then ev:Destroy() end
    local real = hu:FindFirstChild("LocalBurningEvent_real")
    if real then real.Name = "LocalBurningEvent" end
    local old = hu:FindFirstChild("LocalBurningEvent_old")
    if old then old:Destroy() end
    SELF.burnBlocked = false
end
local function douseBurn()
    local now = os.clock()
    if now - lastBurnDouse < 0.15 then return end
    lastBurnDouse = now
    local hu = burnEvents()
    local real = hu and hu:FindFirstChild("LocalBurningEvent_real")
    if real then
        pcall(function() real:FireServer(0, true) end)
    end
end
applyNoBurn = function()
    local now = os.clock()
    if now - lastBurnCheck < 0.1 then return end
    lastBurnCheck = now
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    blockBurnRemote()
    local burning = hum:FindFirstChild("Burning")
    if burning and burning.Value then
        burning.Value = false
        douseBurn()
    end
    local burned = hum:FindFirstChild("Burned")
    if burned and burned.Value then burned.Value = false end
    for _, d in ipairs(ch:GetDescendants()) do
        if d:IsA("Fire") then d:Destroy() end
    end
    local hrp = ch:FindFirstChild("HumanoidRootPart")
    if hrp then
        for _, d in ipairs(hrp:GetChildren()) do
            if d:IsA("ParticleEmitter") and string.find(string.lower(d.Name), "fire") and d.Enabled then
                d.Enabled = false
            end
        end
    end
end
local spoof = {
    table = nil,
    writer = nil,
    writerIndex = nil,
    script = nil,
    callback = nil,
    callbackIndex = nil,
    lastCat = "player",
    parked = false,
}
SELF.spoof = spoof
local spoofMouse = LP:GetMouse()
local function damageToVelocity(d)
    if d < 900 then
        return math.max(d, 0) / 10
    end
    return math.max(90, (d - 200) / 10)
end
local function findHitCallback(gearScript)
    local ok, env = pcall(getsenv, gearScript)
    if not ok or type(env) ~= "table" then return nil end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return nil end
    for _, f in ipairs(fns) do
        local hasEvents = false
        local tables = {}
        for i = 1, 32 do
            local okg, n, v = pcall(debug.getupvalue, f, i)
            if not okg or n == nil then break end
            local val = (v ~= nil) and v or n
            if typeof(val) == "Instance" and val.Name == "Events" then
                hasEvents = true
            elseif type(val) == "table" then
                tables[#tables + 1] = { i = i, t = val }
            end
        end
        if hasEvents and #tables == 2 then
            table.sort(tables, function(a, b) return a.i < b.i end)
            return f, tables[1].i, tables[1].t
        end
    end
    return nil
end
local function findWriter(gearScript, velocityTable)
    local ok, env = pcall(getsenv, gearScript)
    if not ok or type(env) ~= "table" then return nil end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return nil end
    for _, f in ipairs(fns) do
        local tableIdx = nil
        local hasPlayer = false
        for i = 1, 16 do
            local okg, n, v = pcall(debug.getupvalue, f, i)
            if not okg or n == nil then break end
            local val = (v ~= nil) and v or n
            if val == velocityTable then
                tableIdx = i
            elseif typeof(val) == "Instance" and val:IsA("Player") then
                hasPlayer = true
            end
        end
        if tableIdx and hasPlayer then
            return f, tableIdx
        end
    end
    return nil
end
local function installSpoof()
    local s = getGearScript()
    if not s then return false end
    if spoof.script == s and spoof.table then return true end
    local f, idx, velocityTable = findHitCallback(s)
    if not f then return false end
    local w, widx = findWriter(s, velocityTable)
    if w and widx then
        local ok = pcall(function() debug.setupvalue(w, widx, {}) end)
        if ok then
            spoof.writer = w
            spoof.writerIndex = widx
            spoof.parked = true
        end
    end
    spoof.script = s
    spoof.callback = f
    spoof.callbackIndex = idx
    spoof.table = velocityTable
    return true
end
local function restoreSpoof()
    if spoof.writer and spoof.writerIndex and spoof.table then
        pcall(function() debug.setupvalue(spoof.writer, spoof.writerIndex, spoof.table) end)
    end
    if spoof.table then
        local ch = LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local v = hrp and hrp.Velocity.Magnitude or 0.1
        if v <= 0 then v = 0.1 end
        for i = 1, 10 do spoof.table[i] = v end
    end
    spoof.table = nil
    spoof.writer = nil
    spoof.writerIndex = nil
    spoof.parked = false
    spoof.script = nil
    spoof.callback = nil
    spoof.callbackIndex = nil
end
local function classifyTarget()
    local part = spoofMouse and spoofMouse.Target
    if not part then return nil end
    local model = part:FindFirstAncestorOfClass("Model")
    if not model then return nil end
    if model:FindFirstChild("SEyes") or model:FindFirstChild("Nape") or model:FindFirstChild("SNape") then
        return "titan"
    end
    local titans = workspace:FindFirstChild("OnGameTitans")
    if titans and model:IsDescendantOf(titans) then
        return "titan"
    end
    if Players:GetPlayerFromCharacter(model) then
        return "player"
    end
    if model:FindFirstChildOfClass("Humanoid") then
        return "player"
    end
    return nil
end
local function spoofFrame()
    local playerOn = flag("spoof_player_on")
    local titanOn = flag("spoof_titan_on")
    if not (playerOn or titanOn) then
        if spoof.table then restoreSpoof() end
        return
    end
    if not installSpoof() then return end
    local section = classifyTarget() or spoof.lastCat or "player"
    spoof.lastCat = section
    if flag("spoof_" .. section .. "_on") then
        local lo = flag("spoof_" .. section .. "_min") or 100
        local hi = flag("spoof_" .. section .. "_max") or 300
        if hi < lo then lo, hi = hi, lo end
        local dmg = math.floor(lo + math.random() * (hi - lo) + 0.5)
        local v = damageToVelocity(dmg)
        for i = 1, 10 do spoof.table[i] = v end
    else
        local ch = LP.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local real = hrp and hrp.Velocity.Magnitude or 0.1
        if real <= 0 then real = 0.1 end
        for i = 1, 10 do spoof.table[i] = real end
    end
end
local SKILL_NAMES = { "Impulse", "Dodge", "Counter", "BladeThrow", "SuperJump", "HandCut", "HandCutMk2" }
local SKILL_HUD_GRADIENT = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 226, 130)),
})
local SKILL_CD_MAX = {
    Impulse = 100,
    Dodge = 25,
    BladeThrow = 100,
    SuperJump = 150,
    Counter = 2000,
    HandCut = 3000,
    HandCutMk2 = 3000,
}
local SKILL_READY_FIELDS = { "Wx3", "Sx2", "MMB", "B", "N", "M", "Mx2", "MM3" }
local function findSkillTable()
    local function scanFunction(f)
        if type(f) ~= "function" then return nil end
        for i = 1, 80 do
            local okg, a, b = pcall(debug.getupvalue, f, i)
            if not okg or a == nil then break end
            local v = (b ~= nil) and b or a
            if type(v) == "table" then
                local has = false
                pcall(function()
                    has = v.Wx3 ~= nil and v.Sx2 ~= nil
                end)
                if has then return v end
            end
        end
        return nil
    end
    local okn, direct = pcall(function()
        return filtergc("function", { Name = "SkillCooldown" }, true)
    end)
    if okn then
        local tbl = scanFunction(direct)
        if tbl then return tbl end
    end
    local s = getGearScript()
    if not s then return nil end
    local ok, env = pcall(getsenv, s)
    if not ok or type(env) ~= "table" then return nil end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return nil end
    for _, f in ipairs(fns) do
        local tbl = scanFunction(f)
        if tbl then return tbl end
    end
    return nil
end
local function applyNoCooldown()
    local gear = getGear()
    if not gearReady(gear) then return end
    local s = getGearScript()
    if not s then return end
    if not SELF.skillTable or SELF.skillTableScript ~= s then
        local now = os.clock()
        if SELF.skillTableScript ~= s or now - (SELF.skillTableAt or 0) > 1 then
            SELF.skillTableScript = s
            SELF.skillTableAt = now
            SELF.skillTable = findSkillTable()
        end
    end
    local tbl = SELF.skillTable
    if tbl then
        for _, k in ipairs(SKILL_READY_FIELDS) do
            if tbl[k] ~= false then tbl[k] = false end
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    local gui = pg and pg:FindFirstChild("SkillsGui")
    if gui then
        for name, max in pairs(SKILL_CD_MAX) do
            local el = gui:FindFirstChild(name)
            local cd = el and el:FindFirstChild("Cooldown")
            if cd and cd.Value < max then cd.Value = max end
        end
    end
    local ssl = s:FindFirstChild("SkillsSpamLimit")
    if ssl then
        for _, iv in ipairs(ssl:GetChildren()) do
            if iv:IsA("IntValue") and iv.Value > 0 then iv.Value = 0 end
        end
    end
end
local function applySkillUnlock()
    local gear = getGear()
    if not gearReady(gear) then return end
    local pd = workspace:FindFirstChild("PlayersDataFolder")
    local mine = pd and pd:FindFirstChild(LP.Name)
    if mine then
        for _, n in ipairs(SKILL_NAMES) do
            local v = mine:FindFirstChild(n .. "Skill")
            if v then v.Value = 1 end
        end
        local sp = mine:FindFirstChild("SkillPoints")
        if sp and sp.Value < 100 then sp.Value = 100 end
    end
    local skills = gear:FindFirstChild("Skills")
    if skills then
        for _, n in ipairs(SKILL_NAMES) do
            local b = skills:FindFirstChild(n)
            if b then b.Value = true end
        end
    end
    local pg = LP:FindFirstChild("PlayerGui")
    local sg = pg and pg:FindFirstChild("SkillsGui")
    if sg then
        for _, n in ipairs(SKILL_NAMES) do
            local el = sg:FindFirstChild(n)
            if el then
                if el:IsA("ScreenGui") and not el.Enabled then el.Enabled = true end
                local tl = el:FindFirstChild("TextLabel")
                if tl then
                    if tl.TextTransparency > 0.1 then tl.TextTransparency = 0.1 end
                    tl.TextColor3 = Color3.fromRGB(255, 255, 255)
                    local grad = tl:FindFirstChildOfClass("UIGradient")
                    if grad then grad.Color = SKILL_HUD_GRADIENT end
                end
            end
        end
    end
end
local function unlockAllSkills()
    SELF.skillsUnlocked = true
    SELF.lastSkillApply = os.clock()
    applySkillUnlock()
end
local skillKeyCache = { script = nil, table = nil, fn = nil }
local function findSkillKeyHandler()
    local gs = getGearScript()
    if not gs then return nil end
    if skillKeyCache.script == gs and skillKeyCache.fn then
        return skillKeyCache.fn
    end
    local tbl = findSkillTable()
    if not tbl then return nil end
    local ok, env = pcall(getsenv, gs)
    if not ok or type(env) ~= "table" then return nil end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return nil end
    for _, f in ipairs(fns) do
        local hasTable = false
        for i = 1, 40 do
            local okg, n, v = pcall(debug.getupvalue, f, i)
            if not okg or n == nil then break end
            local val = (v ~= nil) and v or n
            if val == tbl then
                hasTable = true
                break
            end
        end
        if hasTable then
            local isHandler = false
            local okc, consts = pcall(debug.getconstants, f)
            if okc and type(consts) == "table" then
                for i = 1, 120 do
                    local c = consts[i]
                    if type(c) == "string" and (c == "WTapped1" or c == "WTapped2" or c == "ApplyImpulse") then
                        isHandler = true
                        break
                    end
                end
            end
            if isHandler then
                skillKeyCache.script = gs
                skillKeyCache.table = tbl
                skillKeyCache.fn = f
                return f
            end
        end
    end
    return nil
end
local function prepareSkillState(gear)
    local gas = gear:FindFirstChild("Gas")
    if gas and gas.Value <= 0 then gas.Value = 2000 end
    local blades = gear:FindFirstChild("Blades")
    if blades and blades.Value < 1 then blades.Value = 8 end
    if SELF.reloadBladesNow then SELF.reloadBladesNow(gear) end
end
local function doImpulse()
    local gear = getGear()
    if gear then
        prepareSkillState(gear)
        local skills = gear:FindFirstChild("Skills")
        local imp = skills and skills:FindFirstChild("Impulse")
        if imp and not imp.Value then imp.Value = true end
    end
    local f = findSkillKeyHandler()
    if not f then return end
    local previousTeam = LP.Team
    local soldiers = game:GetService("Teams"):FindFirstChild("Soldiers")
    local switchedTeam = false
    if soldiers and previousTeam ~= soldiers then
        local equipped = gear and gear:FindFirstChild("GearEquipped")
        if not equipped or equipped.Value == true then
            local ok = pcall(function() LP.Team = soldiers end)
            if ok and LP.Team == soldiers then switchedTeam = true end
        end
    end
    for _ = 1, 3 do
        local fake = {
            UserInputType = Enum.UserInputType.Keyboard,
            KeyCode = Enum.KeyCode.W,
            UserInputState = Enum.UserInputState.Begin,
        }
        task.spawn(function() pcall(function() f(fake, false) end) end)
        task.wait(0.06)
    end
    if switchedTeam then
        task.delay(1.0, function()
            pcall(function() LP.Team = previousTeam end)
        end)
    end
end
SELF.doImpulse = doImpulse
local function impulseKey(input, processed)
    safeCall(function()
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if input.KeyCode ~= Enum.KeyCode.G then return end
    if UserInputService:GetFocusedTextBox() then return end
    if flag("octech_impulseg") then
        task.spawn(function() safeCall(doImpulse) end)
    end
    end)
end
SELF.impulseKey = impulseKey
conns[#conns + 1] = UserInputService.InputBegan:Connect(impulseKey)
local TENSION_CAP = 3
local function keepTensionLow(gear)
    local l = gear:FindFirstChild("HookTensionL")
    if l and l.Value > TENSION_CAP then
        l.Value = math.random(0, TENSION_CAP)
    end
    local r = gear:FindFirstChild("HookTensionR")
    if r and r.Value > TENSION_CAP then
        r.Value = math.random(0, TENSION_CAP)
    end
end
local boundGear
local boundConns = {}
local prevBlades, prevDur
local reloadHandler
local function getBladeReloadHandler()
    local s = getGearScript()
    if not s then return nil end
    if reloadHandler and reloadHandler.script == s then
        return reloadHandler.fn
    end
    local ok, env = pcall(getsenv, s)
    if not ok or type(env) ~= "table" then return nil end
    for _, c in ipairs(getconnections(LP:GetMouse().KeyDown)) do
        local ok2, fenv = pcall(getfenv, c.Function)
        if ok2 and fenv == env then
            reloadHandler = { script = s, fn = c.Function }
            return c.Function
        end
    end
    return nil
end
local function triggerBladeReload(maxDur)
    local reload = getReloadRemote()
    local gear = getGear()
    local up = gear and gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    if reload then
        pcall(function() reload:FireServer(eff or maxDur) end)
    end
    local h = getBladeReloadHandler()
    if h then
        local function isBool(i)
            local ok, a, b = pcall(debug.getupvalue, h, i)
            if not ok or a == nil then return false end
            local v = (b ~= nil) and b or a
            return type(v) == "boolean"
        end
        if isBool(4) and isBool(11) then
            pcall(function() debug.setupvalue(h, 4, true) end)
            pcall(function() debug.setupvalue(h, 11, true) end)
        else
            task.spawn(function()
                pcall(function() h("r") end)
            end)
        end
    end
end
local lastReloadAt = 0
local function reloadBladesNow(gear)
    if not gearReady(gear) then return end
    local blades = gear:FindFirstChild("Blades")
    local dur = gear:FindFirstChild("BladeDurability")
    local up = gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    if not (blades and dur and eff) then return end
    local maxDur = eff.Value
    if maxDur <= 0 then return end
    local now = os.clock()
    if now - lastReloadAt < 0.03 then return end
    lastReloadAt = now
    triggerBladeReload(maxDur)
    if dur.Parent and dur.Value < maxDur then
        dur.Value = maxDur
    end
    SELF.autoReloadCount = (SELF.autoReloadCount or 0) + 1
    task.spawn(function()
        safeCall(function()
        local stable = 0
        for _ = 1, 10 do
            task.wait(0.05)
            if not dur.Parent or not dur:IsDescendantOf(gear) then return end
            if dur.Value <= 0.02 then
                triggerBladeReload(maxDur)
                if dur.Parent then dur.Value = maxDur end
                stable = 0
            else
                stable = stable + 1
                if stable >= 4 then return end
            end
        end
        end)
    end)
end
SELF.reloadBladesNow = reloadBladesNow
local function autoBladeFlags(gear)
    local now = os.clock()
    if now - (SELF.lastFlagCheck or 0) < 0.05 then return end
    SELF.lastFlagCheck = now
    local h = getBladeReloadHandler()
    if not h then return end
    local ok, a, b = pcall(debug.getupvalue, h, 11)
    if not ok then return end
    local v = (b ~= nil) and b or a
    if v == false then
        local blades = gear:FindFirstChild("Blades")
        if blades and blades.Value > 0 then
            pcall(function() debug.setupvalue(h, 4, true) end)
            pcall(function() debug.setupvalue(h, 11, true) end)
            SELF.flagRestores = (SELF.flagRestores or 0) + 1
        end
    end
end
local function unbindBlades()
    for _, c in ipairs(boundConns) do pcall(function() c:Disconnect() end) end
    boundConns = {}
    boundGear = nil
end
local function bindBlades(gear)
    if boundGear == gear then return end
    unbindBlades()
    local blades = gear:FindFirstChild("Blades")
    local dur = gear:FindFirstChild("BladeDurability")
    local up = gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    if not (blades and dur and eff) then return end
    boundGear = gear
    prevBlades, prevDur = blades.Value, dur.Value
    local function onBladeCount()
        safeCall(function()
        local b = blades.Value
        local consumed = b < prevBlades
        prevBlades = b
        if consumed and flag("octech_autoreload") then
            reloadBladesNow(gear)
        end
        end)
    end
    local function onDurability()
        safeCall(function()
        local d = dur.Value
        local broke = d <= 0.02 and prevDur > 0.02
        prevDur = d
        if broke and flag("octech_autoreload") then
            reloadBladesNow(gear)
        end
        end)
    end
    boundConns[#boundConns + 1] = blades:GetPropertyChangedSignal("Value"):Connect(onBladeCount)
    boundConns[#boundConns + 1] = dur:GetPropertyChangedSignal("Value"):Connect(onDurability)
    local gearScript = getGearScript()
    local events = gearScript and gearScript:FindFirstChild("Events")
    local broken = events and events:FindFirstChild("BrokenBlades")
    if broken then
        boundConns[#boundConns + 1] = broken.OnClientEvent:Connect(function(a1, a2)
            safeCall(function()
            if a2 == true or a1 == true then return end
            if not flag("octech_autoreload") then return end
            prevBlades, prevDur = blades.Value, dur.Value
            reloadBladesNow(gear)
            end)
        end)
    end
end
local instant = { hooks = {}, lastSkip = 0, skipped = 0 }
SELF.instant = instant
conns[#conns + 1] = workspace.DescendantAdded:Connect(function(inst)
    safeCall(function()
    if inst.Name ~= "Hook" or not inst:IsA("BasePart") then return end
    local att = inst.Parent
    if not att then return end
    if att.Name ~= "EAttachmentLocal" and att.Name ~= "QAttachmentLocal" then return end
    if not flag("octech_instanthook") then return end
    if not gearReady(getGear()) then return end
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if hrp then
        if not instant.saved then
            instant.saved = hrp.CFrame
            instant.savedChar = ch
        end
        local wp = att.WorldPosition
        local delta = instant.saved.Position - wp
        local offset
        if delta.Magnitude > 0.5 then
            offset = delta.Unit * rand(1.5, 3)
        else
            offset = Vector3.new(0, 2, 0)
        end
        hrp.CFrame = CFrame.new(wp + offset) * (instant.saved - instant.saved.Position)
        if not instant.restoreQueued then
            instant.restoreQueued = true
            task.defer(function()
                local cur = LP.Character
                if instant.saved and cur and cur == instant.savedChar then
                    local curHrp = cur:FindFirstChild("HumanoidRootPart")
                    if curHrp then curHrp.CFrame = instant.saved end
                end
                instant.saved = nil
                instant.savedChar = nil
                instant.restoreQueued = false
            end)
        end
    end
    instant.hooks[#instant.hooks + 1] = { att = att, hook = inst, t = os.clock() }
    instant.skipped = instant.skipped + 1
    instant.lastSkip = os.clock()
    end)
end)
local function pinHooks()
    if not gearReady(getGear()) then return end
    local list = instant.hooks
    for i = #list, 1, -1 do
        local rec = list[i]
        local att = rec.att
        if not att.Parent or os.clock() - rec.t > 3 then
            table.remove(list, i)
        elseif flag("octech_instanthook") then
            local hook = rec.hook
            if not hook or not hook.Parent then hook = att:FindFirstChild("Hook") end
            if hook and hook:IsA("BasePart") then
                local wp = att.WorldPosition
                if hook.Position ~= wp then hook.Position = wp end
            end
        end
    end
end
local gasGradient
local lastBarSearch = 0
local function lockGasBar()
    if not gearReady(getGear()) then return end
    if not flag("octech_gas") then return end
    if not gasGradient or not gasGradient.Parent then
        gasGradient = nil
        local now = os.clock()
        if now - lastBarSearch < 0.5 then return end
        lastBarSearch = now
        local pg = LP:FindFirstChild("PlayerGui")
        if pg then
            for _, v in ipairs(pg:GetDescendants()) do
                if v:IsA("UIGradient")
                    and v.Parent and v.Parent.Name == "Bar"
                    and v.Parent.Parent and v.Parent.Parent.Name == "GasGui" then
                    gasGradient = v
                    break
                end
            end
        end
    end
    if gasGradient then
        local full = Vector2.new(1, 0)
        if gasGradient.Offset ~= full then gasGradient.Offset = full end
    end
end
local function pinHUD()
    if not gearReady(getGear()) then return end
    local pg = LP:FindFirstChild("PlayerGui")
    if not pg then return end
    if flag("octech_gas") then
        local gas = pg:FindFirstChild("GasGui")
        local bar = gas and gas:FindFirstChild("Bar")
        local grad = bar and bar:FindFirstChildOfClass("UIGradient")
        if grad then
            local full = Vector2.new(1, 0)
            if grad.Offset ~= full then grad.Offset = full end
        end
    end
    if flag("octech_blades") then
        local bg = pg:FindFirstChild("BladesGui")
        local label = bg and bg:FindFirstChild("TextLabel")
        if label and label.Text ~= "8/8" then label.Text = "8/8" end
    end
    if flag("octech_blades") or flag("octech_autoreload") then
        local dg = pg:FindFirstChild("BladeDGui")
        local bar = dg and dg:FindFirstChild("Bar")
        if bar then
            local fullSize = UDim2.new(0.133, 0, 0.029, 0)
            local fullPos = UDim2.new(0.081, 0, 0.954, 0)
            if bar.Size ~= fullSize then bar.Size = fullSize end
            if bar.Position ~= fullPos then bar.Position = fullPos end
        end
    end
end
SELF.pinHUD = pinHUD
local esp = { entries = {} }
SELF.esp = esp
local espGui = Instance.new("ScreenGui")
espGui.Name = "octech_esp"
espGui.IgnoreGuiInset = true
espGui.DisplayOrder = 5
espGui.ResetOnSpawn = false
espGui.Enabled = false
espGui.Parent = game:GetService("CoreGui")
SELF.espGui = espGui
local guiEntries = {}
local function guiEntry(i)
    local e = guiEntries[i]
    if e then return e end
    e = {}
    e.main = Instance.new("TextLabel")
    e.main.BackgroundTransparency = 1
    e.main.AnchorPoint = Vector2.new(0.5, 0.5)
    e.main.Font = Enum.Font.GothamBold
    e.main.TextSize = 15
    e.main.TextStrokeTransparency = 0.35
    e.main.TextStrokeColor3 = Color3.new(0, 0, 0)
    e.main.Text = ""
    e.main.Visible = false
    e.main.Parent = espGui
    e.sub = Instance.new("TextLabel")
    e.sub.BackgroundTransparency = 1
    e.sub.AnchorPoint = Vector2.new(0.5, 0.5)
    e.sub.Font = Enum.Font.Gotham
    e.sub.TextSize = 12
    e.sub.TextStrokeTransparency = 0.35
    e.sub.TextStrokeColor3 = Color3.new(0, 0, 0)
    e.sub.TextColor3 = Color3.fromRGB(205, 205, 205)
    e.sub.Text = ""
    e.sub.Visible = false
    e.sub.Parent = espGui
    e.box = Instance.new("Frame")
    e.box.BackgroundTransparency = 1
    e.box.Visible = false
    e.box.Parent = espGui
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = e.box
    e.stroke = stroke
    e.tracer = Instance.new("Frame")
    e.tracer.AnchorPoint = Vector2.new(0, 0.5)
    e.tracer.BorderSizePixel = 0
    e.tracer.Visible = false
    e.tracer.Parent = espGui
    guiEntries[i] = e
    return e
end
local espTargets = {}
local espCount = 0
local function pushTarget(pos, label, sub, color, boxOn, tracerOn, dist)
    espCount = espCount + 1
    local t = espTargets[espCount]
    if not t then
        t = {}
        espTargets[espCount] = t
    end
    t.pos = pos
    t.label = label
    t.sub = sub
    t.color = color
    t.boxOn = boxOn
    t.tracerOn = tracerOn
    t.dist = dist
end
local TITAN_TYPES = { "Mindless", "Aberrant", "Crawler", "Stomper", "Diver", "Spinner" }
local TITAN_TYPE_FLAGS = {}
for _, t in ipairs(TITAN_TYPES) do
    TITAN_TYPE_FLAGS[t] = "esp_titan_type_" .. string.lower(t)
end
TITAN_TYPE_FLAGS.Other = "esp_titan_type_other"
local SHIFTERS = { "Armored", "Female", "Colossal", "Jaw", "Beast", "Cart", "Warhammer", "Attack" }
local SHIFTER_FLAGS = {}
for _, s in ipairs(SHIFTERS) do
    SHIFTER_FLAGS[s] = "esp_war_shift_" .. string.lower(s)
end
local TITAN_COLOR   = Color3.fromRGB(255, 150, 60)
local WAR_COLOR     = Color3.fromRGB(255, 80, 80)
local WAR_HID_COLOR = Color3.fromRGB(205, 125, 255)
local MP_COLOR      = Color3.fromRGB(90, 170, 255)
local function collectTitans(camPos)
    local folder = workspace:FindFirstChild("OnGameTitans")
    if not folder then return end
    local maxd = flag("esp_titan_max") or 2000
    for _, model in ipairs(folder:GetChildren()) do
        local hum = model:FindFirstChildOfClass("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        if hum and root and hum.Health > 0 then
            local dist = (camPos - root.Position).Magnitude
            if dist <= maxd then
                local ty = model:FindFirstChild("Type")
                local tname = ty and ty.Value or "Titan"
                local f = TITAN_TYPE_FLAGS[tname] or TITAN_TYPE_FLAGS.Other
                if flag(f) ~= false then
                    local label = flag("esp_titan_name") and tname or "Titan"
                    if flag("esp_titan_hp") then
                        label = label .. "  " .. math.floor(hum.Health) .. "hp"
                    end
                    local sub = flag("esp_titan_dist") and (math.floor(dist) .. "m") or ""
                    pushTarget(root.Position, label, sub, TITAN_COLOR,
                        flag("esp_titan_box"), flag("esp_titan_tracer"), dist)
                end
            end
        end
    end
end
local function collectWarriors(camPos)
    local wc = workspace:FindFirstChild("WarriorsCandidatesFolder")
    local holders = wc and wc:FindFirstChild("ShifterHolders")
    if not holders then return end
    local spotted = false
    local gsv = workspace:FindFirstChild("GameStateValues")
    if gsv and gsv:FindFirstChild("ShiftersSpotted") then
        spotted = gsv.ShiftersSpotted.Value
    end
    local maxd = flag("esp_war_max") or 2000
    for _, holder in ipairs(holders:GetChildren()) do
        local pname = holder.Value
        if pname and pname ~= "" and pname ~= "None" then
            local pl = Players:FindFirstChild(pname)
            local ch = pl and pl.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local revealed = spotted or (pl.Team and pl.Team.Name == "Warriors")
                local allowed = (revealed and flag("esp_war_revealed"))
                    or (not revealed and flag("esp_war_unrevealed"))
                if allowed then
                    local sf = SHIFTER_FLAGS[holder.Name]
                    if not sf or flag(sf) ~= false then
                        local dist = (camPos - root.Position).Magnitude
                        if dist <= maxd then
                            local label = ""
                            if flag("esp_war_name") then label = pname end
                            if flag("esp_war_shifter") then
                                label = (label ~= "" and (label .. "  ") or "") .. "(" .. holder.Name .. ")"
                            end
                            if label == "" then label = "Warrior" end
                            local sub = flag("esp_war_dist") and (math.floor(dist) .. "m") or ""
                            pushTarget(root.Position, label, sub, revealed and WAR_COLOR or WAR_HID_COLOR,
                                flag("esp_war_box"), flag("esp_war_tracer"), dist)
                        end
                    end
                end
            end
        end
    end
end
local function collectMp(camPos)
    local maxd = flag("esp_mp_max") or 2000
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Team and string.lower(pl.Team.Name) == "interior police" then
            local ch = pl.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local dist = (camPos - root.Position).Magnitude
                if dist <= maxd then
                    local label = flag("esp_mp_name") and pl.Name or "MP"
                    local sub = flag("esp_mp_dist") and (math.floor(dist) .. "m") or ""
                    pushTarget(root.Position, label, sub, MP_COLOR,
                        flag("esp_mp_box"), flag("esp_mp_tracer"), dist)
                end
            end
        end
    end
end
local function guiRender()
    local cam = workspace.CurrentCamera
    local anyOn = flag("esp_titan_on") or flag("esp_war_on") or flag("esp_mp_on")
    if not anyOn or not cam then
        if espGui.Enabled then espGui.Enabled = false end
        return
    end
    espGui.Enabled = true
    espCount = 0
    local camPos = cam.CFrame.Position
    if flag("esp_titan_on") then collectTitans(camPos) end
    if flag("esp_war_on") then collectWarriors(camPos) end
    if flag("esp_mp_on") then collectMp(camPos) end
    local vp = cam.ViewportSize
    local used = 0
    for i = 1, espCount do
        local t = espTargets[i]
        local sp, on = cam:WorldToViewportPoint(t.pos)
        if on and sp.Z > 0 and sp.X >= -200 and sp.X <= vp.X + 200 and sp.Y >= -200 and sp.Y <= vp.Y + 200 then
            used = used + 1
            local e = guiEntry(used)
            e.main.Text = t.label
            e.main.TextColor3 = t.color
            e.main.Position = UDim2.fromOffset(sp.X, sp.Y - 34)
            e.main.Visible = true
            if t.sub ~= "" then
                e.sub.Text = t.sub
                e.sub.Position = UDim2.fromOffset(sp.X, sp.Y - 18)
                e.sub.Visible = true
            else
                e.sub.Visible = false
            end
            if t.boxOn then
                local h = math.clamp(2200 / math.max(t.dist, 10), 16, 320)
                local w = h * 0.55
                e.box.Size = UDim2.fromOffset(w, h)
                e.box.Position = UDim2.fromOffset(sp.X - w * 0.5, sp.Y - h * 0.5)
                e.stroke.Color = t.color
                e.box.Visible = true
            else
                e.box.Visible = false
            end
            if t.tracerOn then
                local from = Vector2.new(vp.X * 0.5, vp.Y)
                local to = Vector2.new(sp.X, sp.Y)
                local d = to - from
                e.tracer.Position = UDim2.fromOffset(from.X, from.Y)
                e.tracer.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), 1)
                e.tracer.Rotation = math.deg(math.atan2(d.Y, d.X))
                e.tracer.BackgroundColor3 = t.color
                e.tracer.Visible = true
            else
                e.tracer.Visible = false
            end
        end
    end
    for i = used + 1, #guiEntries do
        local e = guiEntries[i]
        if e.main.Visible then e.main.Visible = false end
        if e.sub.Visible then e.sub.Visible = false end
        if e.box.Visible then e.box.Visible = false end
        if e.tracer.Visible then e.tracer.Visible = false end
    end
end
local hbGui = Instance.new("ScreenGui")
hbGui.Name = "octech_hitbox"
hbGui.IgnoreGuiInset = true
hbGui.DisplayOrder = 6
hbGui.ResetOnSpawn = false
hbGui.Enabled = false
hbGui.Parent = game:GetService("CoreGui")
SELF.hbGui = hbGui
local hbEntries = {}
local function hbEntry(i)
    local e = hbEntries[i]
    if e then return e end
    e = {}
    e.box = Instance.new("Frame")
    e.box.BackgroundTransparency = 1
    e.box.AnchorPoint = Vector2.new(0.5, 0.5)
    e.box.Visible = false
    e.box.Parent = hbGui
    local bs = Instance.new("UIStroke")
    bs.Thickness = 1
    bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    bs.Parent = e.box
    e.boxStroke = bs
    e.circle = Instance.new("Frame")
    e.circle.BackgroundTransparency = 1
    e.circle.AnchorPoint = Vector2.new(0.5, 0.5)
    e.circle.Visible = false
    e.circle.Parent = hbGui
    local cc = Instance.new("UICorner")
    cc.CornerRadius = UDim.new(1, 0)
    cc.Parent = e.circle
    local cs = Instance.new("UIStroke")
    cs.Thickness = 1
    cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    cs.Parent = e.circle
    e.circleStroke = cs
    hbEntries[i] = e
    return e
end
local hitboxApplied = {}
SELF.hitboxApplied = hitboxApplied
local PLAYER_HITBOX_PARTS = {
    "HumanoidHitbox",
    "BulletsHitbox",
}
local PLAYER_HITBOX_VISUAL = { "HumanoidHitbox" }
local TITAN_GROUPS = {
    {
        key = "eyes",
        flag = "hb_titan_eyes",
        match = function(n)
            return n == "eyes" or n == "seyes" or n == "eye"
        end,
    },
    {
        key = "legs",
        flag = "hb_titan_legs",
        match = function(n)
            return string.find(n, "leg") ~= nil
                or string.find(n, "foot") ~= nil
        end,
    },
    {
        key = "nape",
        flag = "hb_titan_nape",
        match = function(n)
            return n == "nape" or n == "snape"
        end,
    },
}
local function usableHitVolume(p)
    return p:IsA("BasePart")
        and p.Transparency >= 0.9
        and p.CanQuery
        and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 0.5
end
local function titanGroupParts(model, group)
    local out = {}
    for _, d in ipairs(model:GetDescendants()) do
        if usableHitVolume(d) and group.match(string.lower(d.Name)) then
            out[#out + 1] = d
        end
    end
    if #out == 0 and group.key == "legs" then
        local col = model:FindFirstChild("TitanCollision", true)
        if col and usableHitVolume(col) then
            out[1] = col
        end
    end
    return out
end
local hbShow = {}
local lastHitboxRefresh = 0
local function isEnemyPlayer(pl)
    local team = pl.Team
    if not team then return false end
    if LP.Team and team == LP.Team then return false end
    local n = string.lower(team.Name)
    if n == "choosing" or n == "training corps" then return false end
    return true
end
local function isShifterForm(ch)
    if not ch then return false end
    if ch:FindFirstChild("Nape") or ch:FindFirstChild("SNape") then return true end
    if ch:FindFirstChild("SEyes") or ch:FindFirstChild("EyeBalls") then return true end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    local shifter = hum and hum:FindFirstChild("Shifter")
    local shift = shifter and shifter:FindFirstChild("Shift")
    if shift ~= nil and shift.Value == true then return true end
    return string.find(string.lower(ch.Name), "titan") ~= nil
end
local function shifterCharacters()
    local list = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and isEnemyPlayer(pl) then
            local ch = pl.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            if ch and hum and hum.Health > 0 and isShifterForm(ch) then
                list[#list + 1] = ch
            end
        end
    end
    return list
end
local function restoreHitboxPart(part)
    local rec = hitboxApplied[part]
    if rec then
        if part.Parent then
            pcall(function() part.Size = rec.orig end)
            if rec.collide ~= nil then
                pcall(function() part.CanCollide = rec.collide end)
            end
        end
        hitboxApplied[part] = nil
    end
end
local function applyHitboxPart(part, factor)
    if not part or not part:IsA("BasePart") then return end
    local rec = hitboxApplied[part]
    if not rec then
        rec = { orig = part.Size, collide = part.CanCollide }
        hitboxApplied[part] = rec
    end
    local target = rec.orig * factor
    if part.Size ~= target then
        part.Size = target
    end
    if part.CanCollide then
        part.CanCollide = false
    end
end
local function refreshHitboxes()
    if not gearReady(getGear()) then
        for part in pairs(hitboxApplied) do
            restoreHitboxPart(part)
        end
        hbShow = {}
        if hbGui.Enabled then hbGui.Enabled = false end
        return
    end
    local now = os.clock()
    if now - lastHitboxRefresh < 0.5 then return end
    lastHitboxRefresh = now
    local want = {}
    local playerOn = flag("hb_player_on")
    if playerOn then
        local factor = flag("hb_player_size") or 1.8
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and isEnemyPlayer(pl) then
                local ch = pl.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if ch and hum and hum.Health > 0 and not isShifterForm(ch) then
                    for _, name in ipairs(PLAYER_HITBOX_PARTS) do
                        local p = ch:FindFirstChild(name, true)
                        if p and p:IsA("BasePart") then
                            want[p] = factor
                        end
                    end
                end
            end
        end
    end
    local titanOn = flag("hb_titan_on")
    if titanOn then
        local factor = flag("hb_titan_size") or 1.8
        local folder = workspace:FindFirstChild("OnGameTitans")
        if folder then
            for _, model in ipairs(folder:GetChildren()) do
                local hum = model:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    for _, group in ipairs(TITAN_GROUPS) do
                        if flag(group.flag) then
                            for _, p in ipairs(titanGroupParts(model, group)) do
                                want[p] = factor
                            end
                        end
                    end
                end
            end
        end
    end
    if flag("hb_shifter_on") then
        local factor = flag("hb_shifter_size") or 1.8
        for _, ch in ipairs(shifterCharacters()) do
            for _, group in ipairs(TITAN_GROUPS) do
                local shifterFlag = "hb_shifter_" .. group.key
                if flag(shifterFlag) then
                    for _, p in ipairs(titanGroupParts(ch, group)) do
                        want[p] = factor
                    end
                end
            end
        end
    end
    for part in pairs(hitboxApplied) do
        if not want[part] then
            restoreHitboxPart(part)
        end
    end
    for part, factor in pairs(want) do
        applyHitboxPart(part, factor)
    end
    hbShow = {}
    if flag("hb_player_on") and flag("hb_player_show") then
        local color = flag("hb_player_color") or Color3.fromRGB(255, 80, 80)
        local shape = flag("hb_player_shape") or "Box"
        for _, pl in ipairs(Players:GetPlayers()) do
            if pl ~= LP and isEnemyPlayer(pl) then
                local ch = pl.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                if ch and hum and hum.Health > 0 and not isShifterForm(ch) then
                    for _, name in ipairs(PLAYER_HITBOX_VISUAL) do
                        local p = ch:FindFirstChild(name, true)
                        if p and p:IsA("BasePart") then
                            hbShow[#hbShow + 1] = { part = p, color = color, shape = shape }
                        end
                    end
                end
            end
        end
    end
    if flag("hb_titan_on") and flag("hb_titan_show") then
        local color = flag("hb_titan_color") or Color3.fromRGB(255, 150, 60)
        local shape = flag("hb_titan_shape") or "Box"
        local folder = workspace:FindFirstChild("OnGameTitans")
        if folder then
            for _, model in ipairs(folder:GetChildren()) do
                local hum = model:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    for _, group in ipairs(TITAN_GROUPS) do
                        if flag(group.flag) then
                            for _, p in ipairs(titanGroupParts(model, group)) do
                                hbShow[#hbShow + 1] = { part = p, color = color, shape = shape }
                            end
                        end
                    end
                end
            end
        end
    end
    if flag("hb_shifter_on") and flag("hb_shifter_show") then
        local color = flag("hb_shifter_color") or Color3.fromRGB(255, 120, 200)
        local shape = flag("hb_shifter_shape") or "Box"
        for _, ch in ipairs(shifterCharacters()) do
            for _, group in ipairs(TITAN_GROUPS) do
                local shifterFlag = "hb_shifter_" .. group.key
                if flag(shifterFlag) then
                    for _, p in ipairs(titanGroupParts(ch, group)) do
                        hbShow[#hbShow + 1] = { part = p, color = color, shape = shape }
                    end
                end
            end
        end
    end
end
local function renderHitboxes()
    local cam = workspace.CurrentCamera
    if not cam or (#hbShow == 0) then
        if hbGui.Enabled then hbGui.Enabled = false end
        return
    end
    hbGui.Enabled = true
    local vp = cam.ViewportSize
    local fov = math.rad(cam.FieldOfView)
    local used = 0
    for i = 1, #hbShow do
        local item = hbShow[i]
        local part = item.part
        if part and part.Parent then
            local sp, on = cam:WorldToViewportPoint(part.Position)
            if on and sp.Z > 0 then
                local dist = (cam.CFrame.Position - part.Position).Magnitude
                local pp = vp.Y / (2 * math.tan(fov * 0.5) * math.max(dist, 1))
                local size = math.max(part.Size.X, part.Size.Y, part.Size.Z) * pp
                size = math.clamp(size, 14, 500)
                used = used + 1
                local e = hbEntry(used)
                e.box.Position = UDim2.fromOffset(sp.X, sp.Y)
                e.box.Size = UDim2.fromOffset(size, size)
                e.boxStroke.Color = item.color
                e.circle.Position = UDim2.fromOffset(sp.X, sp.Y)
                e.circle.Size = UDim2.fromOffset(size, size)
                e.circleStroke.Color = item.color
                if item.shape == "Circle" then
                    e.box.Visible = false
                    e.circle.Visible = true
                else
                    e.box.Visible = true
                    e.circle.Visible = false
                end
            end
        end
    end
    for i = used + 1, #hbEntries do
        local e = hbEntries[i]
        if e.box.Visible then e.box.Visible = false end
        if e.circle.Visible then e.circle.Visible = false end
    end
end
local HVH_KICK    = { ["10893077401"] = true }
local HVH_BLADE   = {
    ["9415618092"] = true,
    ["9415625816"] = true,
    ["9415632441"] = true,
    ["9415644133"] = true,
    ["9415324870"] = true,
    ["9415650243"] = true,
}
local HVH_COUNTER = { ["9371222304"] = true }
local hvh = {
    animators = setmetatable({}, { __mode = "k" }),
    last = {},
    target = nil,
}
SELF.hvh = hvh
local hvhTrigger, hvhHookAnimator
local function animDigits(track)
    local a = track and track.Animation
    local id = a and a.AnimationId or ""
    return (string.gsub(id, "%D", ""))
end
local function hvhEnemyWithin(model, range)
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = model and model:FindFirstChildOfClass("Humanoid")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if not (hrp and hum and root and hum.Health > 0) then return false end
    return (root.Position - hrp.Position).Magnitude <= range
end
local function hvhFace(model)
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if hrp and root then
        local p = hrp.Position
        hrp.CFrame = CFrame.lookAt(Vector3.new(p.X, root.Position.Y, p.Z), root.Position)
    end
end
local function hvhGearInput(keyCode, userInputType)
    local gs = getGearScript()
    if not gs then return end
    local ok, env = pcall(getsenv, gs)
    if not ok or type(env) ~= "table" then return end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return end
    local fake = {
        UserInputType = userInputType or Enum.UserInputType.Keyboard,
        KeyCode = keyCode or Enum.KeyCode.Unknown,
        UserInputState = Enum.UserInputState.Begin,
    }
    for _, f in ipairs(fns) do
        local okl, line = pcall(function() return debug.info(f, "l") end)
        if okl and (line == 981 or line == 1463 or line == 2078) then
            pcall(function() f(fake, false) end)
        end
    end
end
SELF.hvhGearInput = hvhGearInput
local hvhEndedCache = { script = nil, fn = nil }
local function hvhEndedHandler()
    local gs = getGearScript()
    if not gs then return nil end
    if hvhEndedCache.script == gs then return hvhEndedCache.fn end
    hvhEndedCache.script = gs
    hvhEndedCache.fn = nil
    local ok, env = pcall(getsenv, gs)
    if not ok or type(env) ~= "table" then return nil end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return nil end
    for _, f in ipairs(fns) do
        local okl, line = pcall(function() return debug.info(f, "l") end)
        if okl and line == 1049 then
            hvhEndedCache.fn = f
            return f
        end
    end
    return nil
end
SELF.hvhEndedHandler = hvhEndedHandler
hvhTrigger = function(kind, model)
    local now = os.clock()
    local cooldown = (kind == "blade") and 0.2 or 0.35
    if now - (hvh.last[kind] or 0) < cooldown then
        SELF.hvhRejectCd = (SELF.hvhRejectCd or 0) + 1
        return
    end
    hvh.last[kind] = now
    SELF.hvhTriggered = (SELF.hvhTriggered or 0) + 1
    SELF.hvhLastTrigger = kind
    hvhFace(model)
    if kind == "blade" then
        local gear = getGear()
        if gear then
            local dur = gear:FindFirstChild("BladeDurability")
            local out = gear:FindFirstChild("BladesOut")
            local up = gear:FindFirstChild("Upgrades")
            local eff = up and up:FindFirstChild("BladesEfficiency")
            if dur and eff and dur.Value <= 0.02 and SELF.reloadBladesNow then
                SELF.reloadBladesNow(gear)
            end
            if out and out.Value == false then
                mouse1click()
                task.wait(0.04)
            end
        end
        mouse1click()
        hvhGearInput(nil, Enum.UserInputType.MouseButton1)
        local ended = hvhEndedHandler()
        if ended then
            pcall(function()
                debug.setupvalue(ended, 1, true)
                debug.setupvalue(ended, 2, true)
            end)
            pcall(function()
                ended({
                    UserInputType = Enum.UserInputType.MouseButton1,
                    UserInputState = Enum.UserInputState.End,
                    KeyCode = Enum.KeyCode.Unknown,
                }, false)
            end)
        end
    elseif kind == "kick" then
        task.spawn(function()
            safeCall(function()
                keypress(Enum.KeyCode.X.Value)
                task.wait(0.05)
                keyrelease(Enum.KeyCode.X.Value)
            end)
        end)
        hvhGearInput(Enum.KeyCode.X)
    elseif kind == "counter" then
        task.spawn(function()
            safeCall(function()
                keypress(Enum.KeyCode.V.Value)
                task.wait(0.05)
                keyrelease(Enum.KeyCode.V.Value)
            end)
        end)
        hvhGearInput(Enum.KeyCode.V)
    end
end
hvhHookAnimator = function(animator, model)
    if hvh.animators[animator] then return end
    hvh.animators[animator] = true
    animator.AnimationPlayed:Connect(function(track)
        safeCall(function()
        local id = animDigits(track)
        SELF.hvhSeen = (SELF.hvhSeen or 0) + 1
        SELF.hvhLastAnim = id
        local kind
        if HVH_KICK[id] then
            kind = "blade"
        elseif HVH_COUNTER[id] then
            kind = "kick"
        elseif HVH_BLADE[id] then
            kind = "counter"
        else
            return
        end
        SELF.hvhLastKind = kind
        local pl = Players:GetPlayerFromCharacter(model)
        if not pl or pl == LP or not isEnemyPlayer(pl) then
            SELF.hvhReject = (SELF.hvhReject or 0) + 1
            return
        end
        local onFlag = "hvh_auto" .. kind .. "_on"
        if not flag(onFlag) then
            SELF.hvhRejectOff = (SELF.hvhRejectOff or 0) + 1
            return
        end
        local range = flag("hvh_auto" .. kind .. "_range") or 25
        if not hvhEnemyWithin(model, range) then
            SELF.hvhRejectRange = (SELF.hvhRejectRange or 0) + 1
            return
        end
        hvhTrigger(kind, model)
        end)
    end)
end
hvh.trigger = hvhTrigger
hvh.hook = hvhHookAnimator
local function hvhKeepReady()
    local gear = getGear()
    if not gear then return end
    local dur = gear:FindFirstChild("BladeDurability")
    local out = gear:FindFirstChild("BladesOut")
    local up = gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    if not (dur and eff) then return end
    if dur.Value <= 0.02 then
        if SELF.reloadBladesNow then SELF.reloadBladesNow(gear) end
        return
    end
    if out and out.Value == false then
        local now = os.clock()
        if now - (SELF.lastHvHDraw or 0) > 0.5 then
            SELF.lastHvHDraw = now
            mouse1click()
        end
    end
end
SELF.hvhKeepReady = hvhKeepReady
local function hvhScan()
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and isEnemyPlayer(pl) then
            local ch = pl.Character
            if ch and not isShifterForm(ch) then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                local animator = hum and hum:FindFirstChildOfClass("Animator")
                if animator then hvhHookAnimator(animator, ch) end
            end
        end
    end
end
local function hvhNearest(maxDist)
    local ch = LP.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local best, bestD = nil, maxDist
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and isEnemyPlayer(pl) then
            local c = pl.Character
            if c and not isShifterForm(c) then
                local h = c:FindFirstChildOfClass("Humanoid")
                local r = c:FindFirstChild("HumanoidRootPart")
                if h and r and h.Health > 0 then
                    local d = (r.Position - hrp.Position).Magnitude
                    if d < bestD then best, bestD = c, d end
                end
            end
        end
    end
    return best
end
conns[#conns + 1] = UserInputService.InputBegan:Connect(function(input, processed)
    safeCall(function()
    SELF.hvhKeyCount = (SELF.hvhKeyCount or 0) + 1
    SELF.hvhLastKey = input.KeyCode.Name
    if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if not inMatch() then return end
    local kb = Library.flags["hvh_lock_key"]
    local key = type(kb) == "table" and kb.key or kb
    if not key then return end
    if typeof(key) == "EnumItem" then
        if input.KeyCode ~= key then return end
    elseif type(key) == "string" then
        if input.KeyCode.Name ~= key then return end
    else
        return
    end
    if hvh.target then
        hvh.target = nil
    else
        hvh.target = hvhNearest(flag("hvh_lock_dist") or 300)
    end
    end)
end)
local function hvhCamera(dt)
    safeCall(function()
    if getgenv().octechGen ~= GEN then return end
    if not inMatch() then
        hvh.target = nil
        return
    end
    local target = hvh.target
    if not target then return end
    local hum = target:FindFirstChildOfClass("Humanoid")
    local root = target:FindFirstChild("HumanoidRootPart")
    if not (hum and root and hum.Health > 0 and target.Parent) then
        hvh.target = nil
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local maxd = flag("hvh_lock_dist") or 300
    if (cam.CFrame.Position - root.Position).Magnitude > maxd * 1.25 then
        hvh.target = nil
        return
    end
    local aim = root.Position + Vector3.new(0, 1.2, 0)
    local smooth = flag("hvh_lock_smooth") or 12
    local alpha = math.clamp(dt * smooth, 0, 1)
    cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, aim), alpha)
    end)
end
pcall(function() RunService:UnbindFromRenderStep("octech_hvh_lock") end)
RunService:BindToRenderStep("octech_hvh_lock", Enum.RenderPriority.Camera.Value + 1, hvhCamera)
local function localShifterActive()
    local ch = LP.Character
    if not ch then return false end
    if ch:FindFirstChild("Nape") or ch:FindFirstChild("SNape") then return true end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local shifting = hum:FindFirstChild("Shifting")
    local active = shifting and shifting:FindFirstChild("Shifting")
    if active and active.Value == true then return true end
    local shift = shifting and shifting:FindFirstChild("Shift")
    if shift and shift.Value == true then return true end
    return hum.MaxHealth >= 1000
end
SELF.localShifterActive = localShifterActive
local blindCache = { gui = nil, frames = {}, hooked = setmetatable({}, { __mode = "k" }) }
local function hookBlindFrame(f)
    if blindCache.hooked[f] then return end
    blindCache.hooked[f] = true
    conns[#conns + 1] = f:GetPropertyChangedSignal("Visible"):Connect(function()
        if getgenv().octechGen ~= GEN then return end
        if flag("shifter_noblind") and f.Visible then f.Visible = false end
    end)
end
local function cacheBlindFrames()
    local sg = LP.PlayerGui and LP.PlayerGui:FindFirstChild("ShiftersGui")
    if not sg then
        blindCache.gui = nil
        blindCache.frames = {}
        return
    end
    if sg == blindCache.gui and #blindCache.frames > 0 then return end
    blindCache.gui = sg
    blindCache.frames = {}
    for _, d in ipairs(sg:GetDescendants()) do
        local n = d.Name
        if (n == "LBlind" or n == "RBlind" or n == "FullBlind") and d:IsA("GuiObject") then
            blindCache.frames[#blindCache.frames + 1] = d
            hookBlindFrame(d)
        end
    end
end
local function applyNoBlind()
    local cc = game.Lighting:FindFirstChild("BlindCC")
    if cc and cc.Enabled then cc.Enabled = false end
    cacheBlindFrames()
    local frames = blindCache.frames
    for i = 1, #frames do
        local f = frames[i]
        if f.Parent and f.Visible then f.Visible = false end
    end
end
SELF.applyNoBlind = applyNoBlind
local blindCC = game.Lighting:FindFirstChild("BlindCC")
if blindCC then
    conns[#conns + 1] = blindCC:GetPropertyChangedSignal("Enabled"):Connect(function()
        if getgenv().octechGen ~= GEN then return end
        if flag("shifter_noblind") and blindCC.Enabled then blindCC.Enabled = false end
    end)
end
local SHIFTER_STAMINA = 2400
local shifterStaminaCeil = 0
local shifterExtraStamina = {}
local lastShifterStaminaScan = 0
local function applyShifterStamina()
    local ch = LP.Character
    if not ch then return end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local st = hum:FindFirstChild("Stamina")
    if st then
        if st.Value > shifterStaminaCeil then shifterStaminaCeil = st.Value end
        local target = math.max(SHIFTER_STAMINA, shifterStaminaCeil)
        if st.Value < target then st.Value = target end
    end
    local now = os.clock()
    if now - lastShifterStaminaScan > 1 then
        lastShifterStaminaScan = now
        shifterExtraStamina = {}
        for _, d in ipairs(ch:GetDescendants()) do
            if d ~= st and d:IsA("ValueBase") and d.Name == "Stamina" then
                shifterExtraStamina[#shifterExtraStamina + 1] = d
            end
        end
    end
    for i = 1, #shifterExtraStamina do
        local d = shifterExtraStamina[i]
        if d.Parent and d.Value < SHIFTER_STAMINA then d.Value = SHIFTER_STAMINA end
    end
end
SELF.applyShifterStamina = applyShifterStamina
local SHIFTER_ABILITY_NAMES = {
    Roar = true, Jump = true, HeavyAttack = true, HighSpeed = true,
    HordeRoar = true, AreaImpale = true, SpikesRush = true, SpinalSpikes = true,
    BreakPlates = true, Charge = true, Berserker = true, FullHardening = true,
    Bite = true, MouthGrab = true, Swipe = true, Combustion = true,
    Warhammer = true, NapeHardening = true, LegHardening = true,
}
local shifterCooldownCache = { script = nil, fns = {}, at = 0 }
local function buildCooldownRunners(s)
    local ok, env = pcall(getsenv, s)
    if not ok or type(env) ~= "table" then return {} end
    local okf, fns = pcall(function()
        return filtergc("function", { Environment = env }, false)
    end)
    if not okf or type(fns) ~= "table" then return {} end
    local runners = {}
    for _, f in ipairs(fns) do
        local okc, consts = pcall(debug.getconstants, f)
        if okc and type(consts) == "table" then
            local nameHits = 0
            for i = 1, 100 do
                local c = consts[i]
                if type(c) == "string" and SHIFTER_ABILITY_NAMES[c] then nameHits = nameHits + 1 end
            end
            if nameHits >= 2 then
                local cdCount, bools = 0, {}
                for i = 1, 80 do
                    local okn, v = pcall(debug.getupvalue, f, i)
                    if not okn then break end
                    if typeof(v) == "Instance" and v.Name == "Cooldown" then
                        cdCount = cdCount + 1
                    end
                    if type(v) == "boolean" then
                        bools[#bools + 1] = i
                    end
                end
                if cdCount >= 2 and #bools >= 1 and #bools <= cdCount + 2 then
                    runners[#runners + 1] = { f = f, bools = bools }
                end
            end
        end
    end
    return runners
end
local function activeShifterScript()
    local ch = LP.Character
    if not ch then return nil end
    local s = SELF.shifterScript
    if s and s.Parent == ch then return s end
    s = nil
    for _, d in ipairs(ch:GetDescendants()) do
        if d:IsA("BaseScript") then
            local ev = d:FindFirstChild("Events")
            if ev and ev:FindFirstChild("BlockEvent") then
                s = d
                break
            end
        end
    end
    SELF.shifterScript = s
    return s
end
local function applyShifterCooldown()
    if not localShifterActive() then
        SELF.shifterRunnerCount = 0
        return
    end
    local s = activeShifterScript()
    if not s then return end
    local now = os.clock()
    local c = shifterCooldownCache
    if c.script ~= s or now - c.at > 2 then
        c.script = s
        c.at = now
        c.fns = buildCooldownRunners(s)
        SELF.shifterRunnerCount = #c.fns
    end
    for i = 1, #c.fns do
        local r = c.fns[i]
        for j = 1, #r.bools do
            pcall(debug.setupvalue, r.f, r.bools[j], true)
        end
    end
end
SELF.applyShifterCooldown = applyShifterCooldown
local function shifterBlockEvent()
    local s = activeShifterScript()
    local ev = s and s:FindFirstChild("Events")
    return ev and ev:FindFirstChild("BlockEvent")
end
SELF.shifterBlockEvent = shifterBlockEvent
local AB_RANGE = 70
local ab = {
    animators = setmetatable({}, { __mode = "k" }),
    blocking = false,
    untilAt = 0,
    lastScan = 0,
    lastAt = 0,
}
local AB_HEAVY = {
    "heavy", "medium", "roar", "charge", "berserk", "harden", "highspeed", "horde",
    "combustion", "jump", "breakplate", "grab", "bite", "stomp", "kick", "execute",
    "eat", "swallow", "counter", "stun", "taunt", "steam", "heal", "shift", "transform",
    "death", "hit", "grabbed", "recover", "idle", "walk", "run", "sprint", "dash", "fall",
    "land", "mount", "dismount", "emote",
}
local AB_LIGHT = { "light", "jab", "punch", "claw", "swipe", "slash", "attack" }
local function isLightAttackTrack(track)
    local a = track and track.Animation
    local name = string.lower((a and a.Name) or (track and track.Name) or "")
    if name ~= "" then
        for _, h in ipairs(AB_HEAVY) do
            if string.find(name, h, 1, true) then return false end
        end
        for _, h in ipairs(AB_LIGHT) do
            if string.find(name, h, 1, true) then return true end
        end
    end
    local len = track and track.Length or 0
    if len > 0 and len <= 1.5 then return true end
    return false
end
SELF.isLightAttackTrack = isLightAttackTrack
local function abBlockValue(hum)
    local v = hum:FindFirstChild("Blocking")
    if v and v:IsA("BoolValue") then return v end
    local sh = hum:FindFirstChild("Shifting")
    v = sh and sh:FindFirstChild("Blocking")
    if v and v:IsA("BoolValue") then return v end
    return nil
end
local function abSetBlock(on)
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local blockVal = abBlockValue(hum)
    local ev = shifterBlockEvent()
    local manual = UserInputService:IsKeyDown(Enum.KeyCode.F)
    if on then
        if not ab.blocking then
            ab.blocking = true
            if ev then pcall(function() ev:FireServer(true) end) end
        end
        if blockVal and blockVal.Value == false then blockVal.Value = true end
    else
        if ab.blocking then
            ab.blocking = false
            if ev then pcall(function() ev:FireServer(false) end) end
        end
        if not manual and blockVal and blockVal.Value == true then blockVal.Value = false end
    end
end
SELF.abSetBlock = abSetBlock
local function shifterAutoBlockHook(animator, model, pl)
    if ab.animators[animator] then return end
    ab.animators[animator] = true
    conns[#conns + 1] = animator.AnimationPlayed:Connect(function(track)
        safeCall(function()
        if getgenv().octechGen ~= GEN then return end
        if not flag("shifter_autoblock") then return end
        if not localShifterActive() then return end
        if not isEnemyPlayer(pl) then return end
        if not hvhEnemyWithin(model, AB_RANGE) then return end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return end
        local combat = hum:FindFirstChild("Combat")
        if combat and combat.Value == false then return end
        if UserInputService:IsKeyDown(Enum.KeyCode.F) then return end
        local id = animDigits(track)
        SELF.abSeen = SELF.abSeen or {}
        if #SELF.abSeen < 24 then
            SELF.abSeen[#SELF.abSeen + 1] = id .. ":" .. string.format("%.2f", track.Length or 0)
        end
        if not isLightAttackTrack(track) then
            SELF.abSkipped = (SELF.abSkipped or 0) + 1
            SELF.abSkipAnim = (track and track.Animation and track.Animation.Name) or "?"
            return
        end
        local now = os.clock()
        if now - ab.lastAt < 0.12 then return end
        ab.lastAt = now
        hvhFace(model)
        local dur = (track and track.Length) or 0.6
        ab.untilAt = now + math.clamp(dur + 0.3, 0.5, 1.8)
        abSetBlock(true)
        SELF.abCount = (SELF.abCount or 0) + 1
        SELF.abLastAnim = (track and track.Animation and track.Animation.Name) or "?"
        end)
    end)
end
local function abIsShifter(ch)
    if isShifterForm(ch) then return true end
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.MaxHealth >= 1000
end
local function shifterScan()
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and isEnemyPlayer(pl) then
            local ch = pl.Character
            if ch and abIsShifter(ch) then
                local hum = ch:FindFirstChildOfClass("Humanoid")
                local animator = hum and hum:FindFirstChildOfClass("Animator")
                if animator then shifterAutoBlockHook(animator, ch, pl) end
            end
        end
    end
end
local function shifterAutoBlockTick()
    if getgenv().octechGen ~= GEN then return end
    if not flag("shifter_autoblock") then
        if ab.blocking then abSetBlock(false) end
        return
    end
    local now = os.clock()
    if not localShifterActive() then
        if ab.blocking then abSetBlock(false) end
        return
    end
    if now - ab.lastScan > 0.5 then
        ab.lastScan = now
        shifterScan()
    end
    if now < ab.untilAt then
        abSetBlock(true)
    elseif ab.blocking then
        abSetBlock(false)
    end
end
SELF.shifterAutoBlockTick = shifterAutoBlockTick
local watermarkGui = Instance.new("ScreenGui")
watermarkGui.Name = "opencode_watermark"
watermarkGui.IgnoreGuiInset = false
watermarkGui.DisplayOrder = 9999
watermarkGui.ResetOnSpawn = false
watermarkGui.Enabled = false
watermarkGui.Parent = LP.PlayerGui
SELF.watermarkGui = watermarkGui
local wmBar = Instance.new("Frame")
wmBar.Position = UDim2.fromOffset(10, 10)
wmBar.Size = UDim2.fromOffset(220, 20)
wmBar.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
wmBar.BorderSizePixel = 0
wmBar.Parent = watermarkGui
local wmStroke = Instance.new("UIStroke")
wmStroke.Thickness = 1
wmStroke.Color = Themes.preset.accent
wmStroke.Parent = wmBar
local wmGradient = Instance.new("UIGradient")
wmGradient.Color = ColorSequence.new(Themes.preset.accent, Color3.fromRGB(223, 57, 137))
wmGradient.Parent = wmStroke
local wmLabel = Instance.new("TextLabel")
wmLabel.BackgroundTransparency = 1
wmLabel.Position = UDim2.fromOffset(4, 0)
wmLabel.Size = UDim2.new(1, -8, 1, 0)
wmLabel.Font = Enum.Font.Code
wmLabel.TextSize = 14
wmLabel.TextXAlignment = Enum.TextXAlignment.Left
wmLabel.RichText = true
wmLabel.TextColor3 = Themes.preset.accent
wmLabel.Parent = wmBar
local wmFps = 60
local wmLastUpdate = 0
local function updateWatermark(dt)
    if not flag("octech_watermark") then
        if watermarkGui.Enabled then watermarkGui.Enabled = false end
        return
    end
    watermarkGui.Enabled = true
    if dt and dt > 0 then
        wmFps = wmFps + ((1 / dt) - wmFps) * 0.1
    end
    local now = os.clock()
    if now - wmLastUpdate < 0.25 then return end
    wmLastUpdate = now
    local fps = math.floor(wmFps + 0.5)
    local time = os.date("%I:%M %p")
    local plain = string.format("opencode.vip | member | %d FPS | %s", fps, time)
    local width = 0
    pcall(function()
        width = game:GetService("TextService"):GetTextSize(plain, 14, Enum.Font.Code, Vector2.new(1000, 1000)).X
    end)
    wmLabel.Text = string.format(
        'opencode.vip <font color="#D2D2D2">|</font> member <font color="#D2D2D2">|</font> %d FPS <font color="#D2D2D2">|</font> %s',
        fps, time
    )
    wmBar.Size = UDim2.fromOffset(width + 12, 20)
    wmStroke.Color = Themes.preset.accent
    wmLabel.TextColor3 = Themes.preset.accent
    wmGradient.Color = ColorSequence.new(Themes.preset.accent, Color3.fromRGB(223, 57, 137))
end
conns[#conns + 1] = RunService.Heartbeat:Connect(function()
    safeCall(function()
    if getgenv().octechGen ~= GEN then
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        return
    end
    local gear = getGear()
    local ready = gearReady(gear)
    if ready and flag("octech_gas") then refillGas() end
    if ready and flag("octech_blades") then sustainBlades() end
    if ready and flag("octech_notitan") then applyNoTitanDetection() end
    if ready and flag("octech_nomarley") then
        applyNoMarleyDetection()
        SELF.marleyReleaseChecked = false
    elseif SELF.marleyHidden or not SELF.marleyReleaseChecked then
        releaseNoMarleyDetection()
        SELF.marleyReleaseChecked = true
    end
    if ready and flag("octech_noburn") then
        applyNoBurn()
        SELF.burnReleaseChecked = false
    elseif SELF.burnBlocked or not SELF.burnReleaseChecked then
        releaseBurnRemote()
        SELF.burnReleaseChecked = true
    end
    if ready and flag("octech_nohood") then
        applyNoHoodLoss()
        SELF.hoodReleaseChecked = false
    elseif SELF.hoodBlocked or not SELF.hoodReleaseChecked then
        releaseHoodRemote()
        SELF.hoodReleaseChecked = true
    end
    if ready and flag("octech_infstamina") then applyInfiniteStamina() end
    if ready and flag("octech_nocooldown") then applyNoCooldown() end
    if ready and flag("shifter_noblind") then applyNoBlind() end
    if ready and flag("shifter_infstamina") then applyShifterStamina() end
    if ready and flag("shifter_nocd") then applyShifterCooldown() end
    if ready then shifterAutoBlockTick() end
    if ready and SELF.skillsUnlocked then
        local now = os.clock()
        if now - (SELF.lastSkillApply or 0) > 0.5 then
            SELF.lastSkillApply = now
            applySkillUnlock()
        end
    end
    if ready then
        bindBlades(gear)
        if flag("octech_tension") then keepTensionLow(gear) end
        if flag("octech_autoreload") then autoBladeFlags(gear) end
    end
    refreshHitboxes()
    if ready and (flag("hvh_autoblade_on") or flag("hvh_autokick_on") or flag("hvh_autocounter_on")) then
        hvhScan()
        hvhKeepReady()
    end
    end)
end)
local function frameUpdate(dt)
    safeCall(function()
    if getgenv().octechGen ~= GEN then
        if SELF.frameConn then pcall(function() SELF.frameConn:Disconnect() end) end
        return
    end
    if SELF.menuOpen then
        if not UserInputService.MouseIconEnabled then UserInputService.MouseIconEnabled = true end
        SELF.cursorForced = true
    elseif SELF.cursorForced then
        UserInputService.MouseIconEnabled = false
        SELF.cursorForced = false
    end
    local customCursor = LP.PlayerGui and LP.PlayerGui:FindFirstChild("CustomCursor")
    if customCursor then
        local wantCursor = not SELF.menuOpen
        if customCursor.Enabled ~= wantCursor then customCursor.Enabled = wantCursor end
    end
    lockGasBar()
    pinHUD()
    pinHooks()
    guiRender()
    renderHitboxes()
    updateWatermark(dt)
    end)
end
local frameConn = RunService.RenderStepped:Connect(frameUpdate)
SELF.frameConn = frameConn
conns[#conns + 1] = frameConn
local function buildUI()
local function unloadScript()
    getgenv().octechGen = (getgenv().octechGen or 0) + 1
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, g in ipairs({ SELF.espGui, SELF.hbGui, SELF.watermarkGui, SELF.gui }) do
        if g then pcall(function() g:Destroy() end) end
    end
    getgenv().opencode = nil
    getgenv().octech = nil
    pcall(function()
        local cc = LP.PlayerGui and LP.PlayerGui:FindFirstChild("CustomCursor")
        if cc then cc.Enabled = true end
    end)
    pcall(function() UserInputService.MouseIconEnabled = false end)
end
local mainLeft = Pages.Main:column({ fill = true })
local mainRight = Pages.Main:column({ fill = true })
local odmSection = mainLeft:section({ name = "ODM" })
odmSection:addToggle({ name = "Infinite Gas", flag = "octech_gas", default = false })
odmSection:addToggle({ name = "Infinite Blades", flag = "octech_blades", default = false })
odmSection:addToggle({ name = "Auto-Reload Blades", flag = "octech_autoreload", default = false })
odmSection:addToggle({ name = "Impulse with G", flag = "octech_impulseg", default = false })
odmSection:addToggle({ name = "Instant Hook", flag = "octech_instanthook", default = false })
odmSection:addToggle({ name = "Infinite Tension", flag = "octech_tension", default = false })
local playerSection = mainRight:section({ name = "Player" })
playerSection:addToggle({ name = "No Titan Detection", flag = "octech_notitan", default = false })
playerSection:addToggle({ name = "No Marley Detection", flag = "octech_nomarley", default = false })
playerSection:addToggle({ name = "No Burn", flag = "octech_noburn", default = false })
playerSection:addToggle({ name = "No Hood Loss", flag = "octech_nohood", default = false })
playerSection:addToggle({ name = "Infinite Stamina", flag = "octech_infstamina", default = false })
playerSection:addToggle({ name = "No Skill Cooldown", flag = "octech_nocooldown", default = false })
playerSection:addButton({
    name = "Unlock All Skills",
    callback = function()
        safeCall(unlockAllSkills)
    end,
})
local espLeft = Pages.ESP:column({ fill = true })
local espRight = Pages.ESP:column({ fill = true })
local titanEsp = espLeft:section({ name = "Titan ESP" })
titanEsp:addToggle({ name = "Enabled", flag = "esp_titan_on", default = false })
titanEsp:addToggle({ name = "Show Type", flag = "esp_titan_name", default = true })
titanEsp:addToggle({ name = "Show Health", flag = "esp_titan_hp", default = true })
titanEsp:addToggle({ name = "Show Distance", flag = "esp_titan_dist", default = true })
titanEsp:addToggle({ name = "Box", flag = "esp_titan_box", default = false })
titanEsp:addToggle({ name = "Tracer", flag = "esp_titan_tracer", default = false })
titanEsp:addSlider({ name = "Max Distance", flag = "esp_titan_max", min = 100, max = 3000, default = 2000, interval = 1 })
local titanTypes = espRight:section({ name = "Titan Types" })
for _, t in ipairs(TITAN_TYPES) do
    titanTypes:addToggle({ name = t, flag = TITAN_TYPE_FLAGS[t], default = true })
end
titanTypes:addToggle({ name = "Other", flag = TITAN_TYPE_FLAGS.Other, default = true })
local warEsp = espLeft:section({ name = "Warrior ESP" })
warEsp:addToggle({ name = "Enabled", flag = "esp_war_on", default = false })
warEsp:addToggle({ name = "Username", flag = "esp_war_name", default = true })
warEsp:addToggle({ name = "Shifter Type", flag = "esp_war_shifter", default = true })
warEsp:addToggle({ name = "Distance", flag = "esp_war_dist", default = true })
warEsp:addToggle({ name = "Box", flag = "esp_war_box", default = false })
warEsp:addToggle({ name = "Tracer", flag = "esp_war_tracer", default = false })
warEsp:addSlider({ name = "Max Distance", flag = "esp_war_max", min = 100, max = 3000, default = 2000, interval = 1 })
local warFilters = espRight:section({ name = "Warrior Filters" })
warFilters:addToggle({ name = "Revealed", flag = "esp_war_revealed", default = true })
warFilters:addToggle({ name = "Unrevealed", flag = "esp_war_unrevealed", default = true })
for _, s in ipairs(SHIFTERS) do
    warFilters:addToggle({ name = s, flag = SHIFTER_FLAGS[s], default = true })
end
local mpEsp = espLeft:section({ name = "Military Police ESP" })
mpEsp:addToggle({ name = "Enabled", flag = "esp_mp_on", default = false })
mpEsp:addToggle({ name = "Username", flag = "esp_mp_name", default = true })
mpEsp:addToggle({ name = "Distance", flag = "esp_mp_dist", default = true })
mpEsp:addToggle({ name = "Box", flag = "esp_mp_box", default = false })
mpEsp:addToggle({ name = "Tracer", flag = "esp_mp_tracer", default = false })
mpEsp:addSlider({ name = "Max Distance", flag = "esp_mp_max", min = 100, max = 3000, default = 2000, interval = 1 })
local hbLeft = Pages.Hitboxes:column({ fill = true })
local hbRight = Pages.Hitboxes:column({ fill = true })
local playerHb = hbLeft:section({ name = "Player Hitbox Expander" })
playerHb:addToggle({ name = "Enabled", flag = "hb_player_on", default = false })
playerHb:addSlider({ name = "Hitbox Size", flag = "hb_player_size", min = 1, max = 20, default = 1.8, interval = 0.1 })
playerHb:addLabel({ name = "Enemy teams only" })
playerHb:addToggle({ name = "Show Hitboxes", flag = "hb_player_show", default = false })
playerHb:addDropdown({ name = "Shape", flag = "hb_player_shape", items = { "Box", "Circle" }, default = "Box" })
playerHb:addColorPicker({ name = "Hitbox Colour", flag = "hb_player_color", color = Color3.fromRGB(255, 80, 80) })
local titanHb = hbRight:section({ name = "Titan Expander" })
titanHb:addToggle({ name = "Enabled", flag = "hb_titan_on", default = false })
titanHb:addSlider({ name = "Hitbox Size", flag = "hb_titan_size", min = 1, max = 6, default = 1.8, interval = 0.1 })
titanHb:addLabel({ name = "Hit Areas" })
titanHb:addToggle({ name = "Eyes", flag = "hb_titan_eyes", default = true })
titanHb:addToggle({ name = "Legs", flag = "hb_titan_legs", default = true })
titanHb:addToggle({ name = "Nape", flag = "hb_titan_nape", default = true })
titanHb:addToggle({ name = "Show Hitboxes", flag = "hb_titan_show", default = false })
titanHb:addDropdown({ name = "Shape", flag = "hb_titan_shape", items = { "Box", "Circle" }, default = "Box" })
titanHb:addColorPicker({ name = "Hitbox Colour", flag = "hb_titan_color", color = Color3.fromRGB(255, 150, 60) })
local shifterHb = hbLeft:section({ name = "Shifter Expander" })
shifterHb:addToggle({ name = "Enabled", flag = "hb_shifter_on", default = false })
shifterHb:addSlider({ name = "Hitbox Size", flag = "hb_shifter_size", min = 1, max = 6, default = 1.8, interval = 0.1 })
shifterHb:addLabel({ name = "Hit Areas" })
shifterHb:addToggle({ name = "Eyes", flag = "hb_shifter_eyes", default = true })
shifterHb:addToggle({ name = "Legs", flag = "hb_shifter_legs", default = true })
shifterHb:addToggle({ name = "Nape", flag = "hb_shifter_nape", default = true })
shifterHb:addToggle({ name = "Show Hitboxes", flag = "hb_shifter_show", default = false })
shifterHb:addDropdown({ name = "Shape", flag = "hb_shifter_shape", items = { "Box", "Circle" }, default = "Box" })
shifterHb:addColorPicker({ name = "Hitbox Colour", flag = "hb_shifter_color", color = Color3.fromRGB(255, 120, 200) })
local hvLeft = Pages.HvH:column({ fill = true })
local hvRight = Pages.HvH:column({ fill = true })
local hvBlade = hvLeft:section({ name = "Auto-M1" })
hvBlade:addToggle({ name = "Enabled", flag = "hvh_autoblade_on", default = false })
hvBlade:addSlider({ name = "Range", flag = "hvh_autoblade_range", min = 5, max = 200, default = 50, interval = 1 })
local hvCounter = hvLeft:section({ name = "Auto-Counter" })
hvCounter:addToggle({ name = "Enabled", flag = "hvh_autocounter_on", default = false })
hvCounter:addSlider({ name = "Range", flag = "hvh_autocounter_range", min = 5, max = 200, default = 50, interval = 1 })
local hvKick = hvRight:section({ name = "Auto-Kick" })
hvKick:addToggle({ name = "Enabled", flag = "hvh_autokick_on", default = false })
hvKick:addSlider({ name = "Range", flag = "hvh_autokick_range", min = 5, max = 200, default = 50, interval = 1 })
local hvLock = hvRight:section({ name = "Lock On" })
local lockKeyRow = hvLock:addLabel({ name = "Lock Key" })
lockKeyRow:addKeyBind({ flag = "hvh_lock_key", key = Enum.KeyCode.C })
hvLock:addSlider({ name = "Max Distance", flag = "hvh_lock_dist", min = 10, max = 2000, default = 300, interval = 1 })
hvLock:addSlider({ name = "Smoothing", flag = "hvh_lock_smooth", min = 1, max = 50, default = 12, interval = 1 })
local settingsLeft = Pages.Settings:column({ fill = true })
local settingsRight = Pages.Settings:column({ fill = true })
local THEME_COLORS = {
    Purple = Color3.fromRGB(170, 85, 235),
    Blue = Color3.fromRGB(70, 130, 255),
    Red = Color3.fromRGB(255, 70, 90),
    Green = Color3.fromRGB(70, 220, 130),
    Pink = Color3.fromRGB(255, 105, 180),
    White = Color3.fromRGB(235, 235, 235),
}
local menuSection = settingsLeft:section({ name = "Menu" })
menuSection:addToggle({ name = "Watermark", flag = "octech_watermark", default = false })
menuSection:addDropdown({
    name = "Theme",
    flag = "ui_theme",
    items = { "Purple", "Blue", "Red", "Green", "Pink", "White" },
    default = "Purple",
    callback = function(v)
        local c = THEME_COLORS[v]
        if c then pcall(function() Library:updateTheme("accent", c) end) end
    end,
})
menuSection:addColorPicker({
    name = "Accent",
    flag = "ui_accent",
    color = Themes.preset.accent,
    callback = function(c)
        pcall(function() Library:updateTheme("accent", c) end)
    end,
})
local menuLabel = menuSection:addLabel({ name = "Menu keybind" })
menuLabel:addKeyBind({ key = Enum.KeyCode.K, flag = "MenuKeybind", default = true })
menuSection:addToggle({
    name = "Always On Top",
    flag = "ui_always_on_top",
    default = false,
    callback = function(v)
        pcall(function() Library.gui.DisplayOrder = v and 999 or 0 end)
    end,
})
menuSection:addButton({ name = "Unload", callback = unloadScript })
local configSection = settingsRight:section({ name = "Configs" })
local configListing = configSection:addList({ name = "Saved Configs", flag = "config_name_list", size = 100, items = {} })
local function refreshConfigs()
    local names = {}
    pcall(function()
        for _, file in ipairs(listfiles(Library.directory .. "/configs")) do
            local name = string.gsub(file, Library.directory .. "\\configs\\", "")
            name = string.gsub(name, "%.cfg$", "")
            names[#names + 1] = name
        end
    end)
    table.sort(names)
    pcall(function() configListing.refresh_options(names) end)
end
configSection:addTextBox({ name = "Config Name", flag = "config_name_text_box", default = "" })
configSection:addButton({
    name = "Create",
    callback = function()
        local name = Library.flags["config_name_text_box"]
        if not name or name == "" then return end
        pcall(function() writefile(Library.directory .. "/configs/" .. name .. ".cfg", Library:getConfig()) end)
        refreshConfigs()
    end,
})
configSection:addButton({
    name = "Save",
    callback = function()
        local name = Library.flags["config_name_list"]
        if not name or name == "" then return end
        pcall(function() writefile(Library.directory .. "/configs/" .. name .. ".cfg", Library:getConfig()) end)
        refreshConfigs()
    end,
})
configSection:addButton({
    name = "Load",
    callback = function()
        local name = Library.flags["config_name_list"]
        if not name or name == "" then return end
        pcall(function() Library:loadConfig(readfile(Library.directory .. "/configs/" .. name .. ".cfg")) end)
    end,
})
configSection:addButton({
    name = "Delete",
    callback = function()
        local name = Library.flags["config_name_list"]
        if not name or name == "" then return end
        pcall(function() delfile(Library.directory .. "/configs/" .. name .. ".cfg") end)
        refreshConfigs()
    end,
})
configSection:addButton({ name = "Refresh", callback = refreshConfigs })
SELF.refreshConfigs = refreshConfigs
SELF.configListing = configListing
refreshConfigs()
local function menuKey(input, processed)
    safeCall(function()
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if UserInputService:GetFocusedTextBox() then return end
        local kb = Library.flags["MenuKeybind"]
        local key = type(kb) == "table" and kb.key or kb
        if typeof(key) ~= "EnumItem" then return end
        if input.KeyCode ~= key then return end
        SELF.menuOpen = not SELF.menuOpen
        pcall(function() Library.gui.Enabled = SELF.menuOpen end)
    end)
end
SELF.menuKey = menuKey
conns[#conns + 1] = UserInputService.InputBegan:Connect(menuKey)
SELF.uiReady = true
end
buildUI()
SELF.esp = esp
SELF.conns = conns
getgenv().opencode = SELF
getgenv().octech = SELF
end)
if not __octechOk then
    getgenv().octechLastError = tostring(__octechErr)
end