-- error firewall: ScriptContext.Error is scanned by the client anticheat, so
-- nothing from this script is allowed to escape as an uncaught error.
getgenv().octechLastError = nil
local __octechOk, __octechErr = pcall(function()
-- octech :: Atlanta
-- ODM / ESP / Player / Hitboxes / HvH / Settings

local ATLANTA_URL = "https://raw.githubusercontent.com/i77lhm/Libraries/0e05d2f637bec7991abb338f192338fa1a6da8d9/Atlanta/Library.lua"
local okAtlanta, atlantaSource = pcall(function() return game:HttpGet(ATLANTA_URL) end)
if not okAtlanta or type(atlantaSource) ~= "string" or #atlantaSource < 1000 then
    atlantaSource = game:HttpGet("https://raw.githubusercontent.com/i77lhm/Libraries/refs/heads/main/Atlanta/Library.lua")
end

local function srcReplace(src, from, to)
    local a, b = string.find(src, from, 1, true)
    if not a then return src end
    return string.sub(src, 1, a - 1) .. to .. string.sub(src, b + 1)
end

atlantaSource = string.gsub(atlantaSource, "Atlanta", "octech")
atlantaSource = srcReplace(
    atlantaSource,
    "https://github.com/weasely111/beta/raw/refs/heads/main/fs-tahoma-8px.ttf",
    "https://github.com/i77lhm/storage/raw/refs/heads/main/fonts/fs-tahoma-8px.ttf"
)
atlantaSource = srcReplace(
    atlantaSource,
    'writefile("ffff.ttf", game:HttpGet("https://github.com/i77lhm/storage/raw/refs/heads/main/fonts/fs-tahoma-8px.ttf"))',
    'local __octechFontData; pcall(function() __octechFontData = game:HttpGet("https://github.com/i77lhm/storage/raw/refs/heads/main/fonts/fs-tahoma-8px.ttf") end); writefile("ffff.ttf", __octechFontData or "")'
)
atlantaSource = srcReplace(
    atlantaSource,
    'library.font = Font.new(getcustomasset("dddd.ttf"), Enum.FontWeight.Regular)',
    'local __octechFontOk, __octechFont = pcall(function() return Font.new(getcustomasset("dddd.ttf"), Enum.FontWeight.Regular) end); library.font = __octechFontOk and __octechFont or Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.Regular)'
)
atlantaSource = srcReplace(atlantaSource, "flags[cfg.flag] = button.text", "flags[cfg.flag] = button.Text")
atlantaSource = srcReplace(atlantaSource, "cfg.callback(button.text)", "cfg.callback(button.Text)")
-- the built-in playerlist panel keys playerlist_data by name but reads it back
-- with the selected_player field, so prioritize/remove_player hit a nil path and
-- throw into ScriptContext.Error. guard both entry points.
atlantaSource = srcReplace(
    atlantaSource,
    "function library.prioritize(text)",
    "function library.prioritize(text) if not library.playerlist_data[tostring(library.selected_player)] then return end"
)
atlantaSource = srcReplace(
    atlantaSource,
    "function cfg.remove_player(player)",
    "function cfg.remove_player(player) if not library.playerlist_data[tostring(player)] then return end"
)
-- the window ships a 15px full-screen blur; start it off so the game stays sharp
atlantaSource = string.gsub(
    atlantaSource,
    "Enabled = true;%s*\n%s*Size = 15",
    "Enabled = false;\n\t\t\t\tSize = 0;\n\t\t\t\tName = \"octech_blur\"",
    1
)
atlantaSource = srcReplace(
    atlantaSource,
    "watermark.change_text(os.date('octech - Beta - %b %d %Y - %H:%M:%S'))",
    "watermark.change_text(os.date('octech - Beta - %b %d %Y - %H:%M:%S'))\n\t\t\t\twatermark.set_visible(false)"
)

do
    local old = getgenv().library
    if old and type(old.unloadMenu) == "function" then
        pcall(function() old:unloadMenu() end)
    end
    getgenv().library = nil
end

local Library, Themes = loadstring(atlantaSource)()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LP = Players.LocalPlayer

------------------------------------------------------------------------
-- lifecycle: tear the previous octech run down
------------------------------------------------------------------------
local PREV = getgenv().octech
if PREV then
    pcall(function()
        for _, conn in ipairs(PREV.conns or {}) do conn:Disconnect() end
    end)
    pcall(function()
        if PREV.library and PREV.library.connections then
            for _, conn in ipairs(PREV.library.connections) do
                pcall(function() conn:Disconnect() end)
            end
        end
    end)
    pcall(function()
        if PREV.guis then
            for _, gui in ipairs(PREV.guis) do
                if gui then pcall(function() gui:Destroy() end) end
            end
        end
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
end

-- generation guard: any older instance's loops see the bumped value on their
-- next tick and disconnect themselves, so reloads never leave writers behind
local GEN = (getgenv().octechGen or 0) + 1
getgenv().octechGen = GEN

local SELF = {}
local conns = {}

-- previous generations leave a Lighting blur behind; clear ours before the new
-- window builds its own
pcall(function()
    for _, effect in ipairs(game:GetService("Lighting"):GetChildren()) do
        if effect:IsA("BlurEffect") and effect.Name == "octech_blur" then
            effect:Destroy()
        end
    end
end)

local Window = Library:window({
    name = "octech",
    size = UDim2.new(0, 700, 0, 520),
})
SELF.library = Library
SELF.window = Window
SELF.guis = Library.guis
for _, gui in ipairs(Library.guis) do
    if gui then pcall(function() gui.ResetOnSpawn = false end) end
end
SELF.menuOpen = true
SELF.uiReady = false
Library.flags["Blur Size"] = 0
pcall(function() Window.set_menu_visibility(true) end)

local Pages = {
    Main = Window:tab({ name = "Main" }),
    ESP = Window:tab({ name = "ESP" }),
    Hitboxes = Window:tab({ name = "Hitboxes" }),
    HvH = Window:tab({ name = "HvH" }),
}
SELF.pages = Pages

local function flag(name)
    local v = Library.flags[name]
    if type(v) == "table" then
        if typeof(v.Color) == "Color3" then return v.Color end
    end
    return v
end

------------------------------------------------------------------------
-- helpers
------------------------------------------------------------------------
local gearCache, gearCacheAt = nil, 0

local function getGear()
    local now = os.clock()
    if gearCache and now - gearCacheAt < 0.2 and gearCache.Parent then
        return gearCache
    end
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    gearCache, gearCacheAt = hum and hum:FindFirstChild("Gear"), now
    return gearCache
end

conns[#conns + 1] = LP.CharacterAdded:Connect(function()
    gearCache = nil
end)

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

-- ScriptContext.Error is watched by the client anticheat. nothing from this
-- script may reach it, so every callback body goes through this and a failure
-- is kept in SELF instead of being raised.
local function safeCall(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then
        SELF.lastError = tostring(err)
        SELF.errorCount = (SELF.errorCount or 0) + 1
    end
end

-- Labyrinth is server-side. its checks key off gear values, health writes and
-- remote frequency, and it bans in Campaign but not Practice. every feature
-- that touches replicated state is held until the player is actually in a
-- round and the gear is equipped; in the lobby the script is inert.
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
SELF.gearReady = gearReady
SELF.getGear = getGear

------------------------------------------------------------------------
-- infinite gas
------------------------------------------------------------------------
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
SELF.refillGas = refillGas

------------------------------------------------------------------------
-- infinite blades (floor)
------------------------------------------------------------------------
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
SELF.sustainBlades = sustainBlades

------------------------------------------------------------------------
-- player protections
------------------------------------------------------------------------
local function applyNoTitanDetection()
    local ch = LP.Character
    if not ch then return end
    SELF.notitanDisabled = SELF.notitanDisabled or {}
    for _, name in ipairs({ "TitanDetector", "LocalTouchedTitanDetector" }) do
        local s = ch:FindFirstChild(name)
        if s and s:IsA("LocalScript") and not s.Disabled then
            s.Disabled = true
            SELF.notitanDisabled[s] = true
        end
    end
end

-- only scripts this feature turned off get turned back on, so anything the game
-- disabled on purpose stays disabled
local function releaseNoTitanDetection()
    for s in pairs(SELF.notitanDisabled or {}) do
        if s.Parent then pcall(function() s.Disabled = false end) end
    end
    SELF.notitanDisabled = nil
end

------------------------------------------------------------------------
-- stamina
------------------------------------------------------------------------
local STAMINA_MAX = 2400

local function applyInfiniteStamina()
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local st = hum:FindFirstChild("Stamina")
    if st and st.Value < STAMINA_MAX then st.Value = STAMINA_MAX end
end


local applyNoBurn

------------------------------------------------------------------------
-- no hood loss
------------------------------------------------------------------------
-- the hood drops when LowHealthLocal fires LoseHoodEvent on a health loss.
-- the remote is swapped for a local dummy so the server never hears it, the
-- hood flag is held true, and the cloak meshes are pinned to the on state.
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
        -- a fresh server remote can appear after a respawn; keep the newest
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

-- the local flag is only a mirror; the server decides who is anonymous.
-- ClothesChange "Hood" is the game's own equip call, so it is re-sent to keep
-- the server-side hood on, not just the screen.
local function requestHoodOn(force)
    local now = os.clock()
    if not force and now - (SELF.lastHoodRequest or 0) < 3.0 then return end
    SELF.lastHoodRequest = now

    if SELF.hoodRequestPending then return end
    -- the server handler indexes Cloak.HoodOn; calling it without a cloak up
    -- throws inside MenuServerScript and can break the customization flow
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

-- a click on the hood or cloak button is the one allowed way for the hood to
-- come off; everything else is a forced drop and gets reverted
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

-- pin the cloak mesh the frame anything flips it, not on the next poll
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
            -- the server drops the hood on damage; put it back before the kill lands
            if dropped and flag("octech_nohood") and SELF.hoodArmed and not hoodUserRemovalRecent() then
                requestHoodOn(true)
            end
        end)
    end

    local hood = hum:FindFirstChild("Hood")
    if hood and SELF.hoodValueHum ~= hood then
        if SELF.hoodValueConn then pcall(function() SELF.hoodValueConn:Disconnect() end) end
        SELF.hoodValueHum = hood
        -- react the frame the server pushes a drop instead of on the 0.2 s poll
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

    -- the event only fires when a hood is on, so blocking it unconditionally
    -- costs nothing and closes the one-frame gap before the first read
    blockHoodRemote()
    bindHoodButtons()
    bindHoodHealth(hum)

    -- only protect a hood that was actually worn; never force one on
    if hood.Value then
        if not SELF.hoodArmed then
            SELF.hoodArmed = true
            requestHoodOn(true) -- sync the server the first time it is seen on
        else
            requestHoodOn(false) -- slow re-assert in case a drop slipped through
        end
    elseif SELF.hoodArmed then
        if hoodUserRemovalRecent() then
            SELF.hoodArmed = nil
            return
        end
        hood.Value = true
        requestHoodOn(true) -- server pushed a drop; put it back on the server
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
end)

------------------------------------------------------------------------
-- no burn
------------------------------------------------------------------------
-- burning is a server state. the only client-side lever is the game's own
-- LocalBurningEvent: the same call the river uses to douse (0, true) is sent
-- whenever the server marks the humanoid burning. it is also swapped for a
-- dummy so client-side ignition requests never reach the server.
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

    -- kill any local fire visuals still parented to the character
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

local SKILL_NAMES = { "Impulse", "Dodge", "Counter", "BladeThrow", "SuperJump", "HandCut", "HandCutMk2" }

-- the HUD skill list only brightens once the game's own unlock signal reaches
-- it. this is the colour an unlocked entry carries; forcing it keeps all seven
-- visible the moment Unlock All Skills is used.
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
    local now = os.clock()
    if now - (SELF.ncdAt or 0) < 0.033 then return end
    SELF.ncdAt = now
    local gear = getGear()
    if not gearReady(gear) then return end

    local s = getGearScript()
    if not s then return end

    -- the gear's own ready table is what the input handler reads. hold every
    -- skill flag false so the cooldown loop can never re-arm.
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

    -- zero the spam limiter every tick; it is a child of the gear script, so
    -- this is client-only and cannot be seen by the server.
    local ssl = s:FindFirstChild("SkillsSpamLimit")
    if ssl then
        for _, iv in ipairs(ssl:GetChildren()) do
            if iv:IsA("IntValue") and iv.Value > 0 then iv.Value = 0 end
        end
    end
end
SELF.applyNoCooldown = applyNoCooldown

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

    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local skills = gear:FindFirstChild("Skills")
    if skills then
        for _, n in ipairs(SKILL_NAMES) do
            local b = skills:FindFirstChild(n)
            if b then b.Value = true end
        end
    end

    -- force the HUD list bright even if the game's own unlock refresh has not
    -- fired, so all seven entries appear the moment the button is pressed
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

------------------------------------------------------------------------
-- skill keys: infinite blade throw / impulse on F
------------------------------------------------------------------------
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
            -- many closures capture the tap table. the input handler is the one
            -- whose constants name the W tap fields; the first capture can be a
            -- render/update closure that ignores an injected key event.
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

    -- the game's own W handler refuses the impulse branch unless the local
    -- team reads Soldiers. practice/rogue sessions run the same gear but fail
    -- that one guard, so hold the team name for the tap window and put it back.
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

    -- the impulse branch is triple-W: three inputs inside the double-tap window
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

------------------------------------------------------------------------
-- infinite tension
------------------------------------------------------------------------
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

------------------------------------------------------------------------
-- auto-reload blades
------------------------------------------------------------------------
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

local lastReloadRemoteAt = 0

local function triggerBladeReload(maxDur)
    local reload = getReloadRemote()
    local gear = getGear()
    local up = gear and gear:FindFirstChild("Upgrades")
    local eff = up and up:FindFirstChild("BladesEfficiency")
    -- one BladeReload per break. the server only needs the notice once; extra
    -- sends are pure rate-limit noise.
    local now = os.clock()
    if reload and now - lastReloadRemoteAt >= 0.2 then
        lastReloadRemoteAt = now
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

-- instant reload: the same BladeReload remote the game fires on R, sent the
-- moment a blade is consumed. no key press, no 0.5 s ChangeBlade wait.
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

    -- if replication pushes a zero back over the mirror, re-send for a short
    -- window only. bounded, not an infinite-durability loop.
    task.spawn(function()
        safeCall(function()
        local stable = 0
        for _ = 1, 10 do
            task.wait(0.05)
            if not dur.Parent or not dur:IsDescendantOf(gear) then return end
            if dur.Value <= 0.02 then
                -- local top-up only; the remote already went out this break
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

    -- a blade leaving the rack: break or throw. both decrement Blades.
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

    -- durability exhausted without a count change (last blade, edge cases)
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

    -- the server's break signal lands before the value replication on some
    -- frames; reload off it directly so there is no wait at all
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

------------------------------------------------------------------------
-- instant hook
------------------------------------------------------------------------
local instant = { hooks = {} }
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
        -- two hooks in the same frame used to stack their saved CFrames: the
        -- second restore put the player on the first hook point. one shared
        -- original per burst, restored once, is what keeps it from drifting.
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

------------------------------------------------------------------------
-- gas bar pin
------------------------------------------------------------------------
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

-- pure HUD cosmetics: the real Gas/Blades/durability values still move, only
-- the bars and the count label are held at full while their feature is on
local function pinHUD()
    if not (flag("octech_gas") or flag("octech_blades") or flag("octech_autoreload")) then return end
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

------------------------------------------------------------------------
-- ESP engine: pooled CoreGui frames, 1px strokes, Atlanta font
------------------------------------------------------------------------
local espGui = Instance.new("ScreenGui")
espGui.Name = "octech_esp"
espGui.IgnoreGuiInset = true
espGui.DisplayOrder = 5
espGui.ResetOnSpawn = false
espGui.Enabled = false
espGui.Parent = game:GetService("CoreGui")
SELF.espGui = espGui

local CLASS_COLORS = {
    titan = Color3.fromRGB(255, 150, 60),
    warrior = Color3.fromRGB(255, 80, 80),
    hidden = Color3.fromRGB(205, 125, 255),
    mp = Color3.fromRGB(90, 170, 255),
}

local DEFAULT_TEXT = Color3.fromRGB(235, 235, 235)
local DEFAULT_MUTED = Color3.fromRGB(200, 200, 200)

local function espColor(name, fallback)
    local v = flag(name)
    if typeof(v) == "Color3" then return v end
    if type(v) == "table" and typeof(v.Color) == "Color3" then return v.Color end
    return fallback
end

local espEntries = {}

local CORNER_SHAPES = {
    { anchor = Vector2.new(0, 0), position = UDim2.fromScale(0, 0), size = UDim2.new(0.26, 0, 0, 1) },
    { anchor = Vector2.new(0, 0), position = UDim2.fromScale(0, 0), size = UDim2.new(0, 1, 0.22, 0) },
    { anchor = Vector2.new(1, 0), position = UDim2.fromScale(1, 0), size = UDim2.new(0.26, 0, 0, 1) },
    { anchor = Vector2.new(1, 0), position = UDim2.fromScale(1, 0), size = UDim2.new(0, 1, 0.22, 0) },
    { anchor = Vector2.new(0, 1), position = UDim2.fromScale(0, 1), size = UDim2.new(0.26, 0, 0, 1) },
    { anchor = Vector2.new(0, 1), position = UDim2.fromScale(0, 1), size = UDim2.new(0, 1, 0.22, 0) },
    { anchor = Vector2.new(1, 1), position = UDim2.fromScale(1, 1), size = UDim2.new(0.26, 0, 0, 1) },
    { anchor = Vector2.new(1, 1), position = UDim2.fromScale(1, 1), size = UDim2.new(0, 1, 0.22, 0) },
}

local function espLabel(parent, anchorPoint)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.AnchorPoint = anchorPoint
    label.FontFace = Library.font
    label.TextSize = 12
    label.TextStrokeTransparency = 0.4
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.Text = ""
    label.Visible = false
    label.ZIndex = 3
    label.Parent = parent
    return label
end

local function espEntry(i)
    local e = espEntries[i]
    if e then return e end

    e = {}

    local root = Instance.new("Frame")
    root.BackgroundTransparency = 1
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Visible = false
    root.ZIndex = 2
    root.Parent = espGui
    e.root = root

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.Size = UDim2.fromScale(1, 1)
    box.Visible = false
    box.Parent = root
    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = box
    e.box = box
    e.stroke = stroke

    local corners = Instance.new("Frame")
    corners.BackgroundTransparency = 1
    corners.Size = UDim2.fromScale(1, 1)
    corners.Visible = false
    corners.Parent = root
    e.corners = {}
    for _, shape in ipairs(CORNER_SHAPES) do
        local line = Instance.new("Frame")
        line.AnchorPoint = shape.anchor
        line.Position = shape.position
        line.Size = shape.size
        line.BorderSizePixel = 0
        line.Parent = corners
        e.corners[#e.corners + 1] = line
    end

    local healthBack = Instance.new("Frame")
    healthBack.AnchorPoint = Vector2.new(1, 0)
    healthBack.Position = UDim2.new(1, -5, 0, 4)
    healthBack.Size = UDim2.new(0, 3, 1, -8)
    healthBack.BackgroundColor3 = Color3.new(0, 0, 0)
    healthBack.BorderSizePixel = 0
    healthBack.Visible = false
    healthBack.Parent = root
    local healthFill = Instance.new("Frame")
    healthFill.AnchorPoint = Vector2.new(0, 1)
    healthFill.Position = UDim2.fromScale(0, 1)
    healthFill.Size = UDim2.new(1, -2, 1, -2)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthBack
    e.healthBack = healthBack
    e.healthFill = healthFill

    e.name = espLabel(root, Vector2.new(0.5, 1))
    e.name.Position = UDim2.new(0.5, 0, 0, -4)

    e.dist = espLabel(root, Vector2.new(0.5, 0))
    e.dist.Position = UDim2.new(0.5, 0, 1, 4)

    e.weapon = espLabel(root, Vector2.new(0.5, 0))
    e.weapon.Position = UDim2.new(0.5, 0, 1, 18)

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0, 0.5)
    tracer.BorderSizePixel = 0
    tracer.Visible = false
    tracer.Parent = espGui
    e.tracer = tracer

    espEntries[i] = e
    return e
end

local espTargets = {}
local espCount = 0
local espScanAt = 0

local function pushTarget(part, cls, clsColor, name, weapon, healthFraction)
    espCount = espCount + 1
    local t = espTargets[espCount]
    if not t then
        t = {}
        espTargets[espCount] = t
    end
    t.part = part
    t.cls = cls
    t.clsColor = clsColor
    t.name = name
    t.weapon = weapon or ""
    t.hp = healthFraction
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

local function gearName(character, humanoid)
    local gear = humanoid and humanoid:FindFirstChild("Gear")
    if gear then
        local tool = gear:FindFirstChildOfClass("Tool")
        if tool then return tool.Name end
        if gear.Name ~= "" then return gear.Name end
    end
    local tool = character and character:FindFirstChildOfClass("Tool")
    return tool and tool.Name or ""
end

local function collectTitans(camPos)
    local folder = workspace:FindFirstChild("OnGameTitans")
    if not folder then return end
    local maxd = flag("esp_max_dist") or 2000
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
                    local label = tname
                    local maxHealth = math.max(hum.MaxHealth, 1)
                    pushTarget(root, "titan", CLASS_COLORS.titan, label,
                        "", hum.Health / maxHealth)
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

    local maxd = flag("esp_max_dist") or 2000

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
                            local label = pname .. "  (" .. holder.Name .. ")"
                            local maxHealth = math.max(hum.MaxHealth, 1)
                            pushTarget(root, revealed and "warrior" or "hidden",
                                revealed and CLASS_COLORS.warrior or CLASS_COLORS.hidden,
                                label, gearName(ch, hum), hum.Health / maxHealth)
                        end
                    end
                end
            end
        end
    end
end

local function collectMp(camPos)
    local maxd = flag("esp_max_dist") or 2000
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Team and string.lower(pl.Team.Name) == "interior police" then
            local ch = pl.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local root = ch and ch:FindFirstChild("HumanoidRootPart")
            if hum and root and hum.Health > 0 then
                local dist = (camPos - root.Position).Magnitude
                if dist <= maxd then
                    local label = pl.Name
                    local maxHealth = math.max(hum.MaxHealth, 1)
                    pushTarget(root, "mp", CLASS_COLORS.mp, label,
                        gearName(ch, hum), hum.Health / maxHealth)
                end
            end
        end
    end
end

local function guiRender()
    local cam = workspace.CurrentCamera
    if not flag("Enabled") or not cam then
        if espGui.Enabled then espGui.Enabled = false end
        return
    end
    espGui.Enabled = true

    -- the scene is rescanned 5x a second; positions are read live per frame
    local now = os.clock()
    if now - espScanAt >= 0.2 then
        espScanAt = now
        espCount = 0
        local scanPos = cam.CFrame.Position
        if flag("esp_titan_on") then collectTitans(scanPos) end
        if flag("esp_war_on") then collectWarriors(scanPos) end
        if flag("esp_mp_on") then collectMp(scanPos) end
    end
    local camPos = cam.CFrame.Position

    local classColors = flag("Class_Colors") ~= false
    local showNames = flag("Names") ~= false
    local showBoxes = flag("Boxes") ~= false
    local showHealth = flag("Healthbar") ~= false
    local showDistance = flag("Distance") ~= false
    local showWeapon = flag("Weapon") == true
    local showTracers = flag("Tracers") == true
    local boxType = flag("Box_Type") or "Corner"
    local textSize = math.floor(tonumber(flag("Text_Size")) or 12)

    local nameColor = espColor("Name_Color", DEFAULT_TEXT)
    local boxColor = espColor("Box_Color", Themes.preset.accent)
    local distColor = espColor("Distance_Color", DEFAULT_MUTED)
    local weaponColor = espColor("Weapon_Color", DEFAULT_MUTED)
    local tracerColor = espColor("Tracer_Color", Themes.preset.accent)
    local lowHealth = espColor("Health_Low", Color3.fromRGB(255, 70, 90))
    local highHealth = espColor("Health_High", Color3.fromRGB(70, 220, 130))

    local vp = cam.ViewportSize
    local used = 0

    for i = 1, espCount do
        local t = espTargets[i]
        local part = t.part
        local pos = part and part.Parent and part.Position
        local sp, onScreen
        if pos then
            sp, onScreen = cam:WorldToViewportPoint(pos)
        end
        if onScreen and sp.Z > 0 and sp.X >= -200 and sp.X <= vp.X + 200 and sp.Y >= -200 and sp.Y <= vp.Y + 200 then
            used = used + 1
            local e = espEntry(used)

            local dist = (camPos - pos).Magnitude
            local height = math.clamp(2600 / math.max(dist, 10), 26, 420)
            local width = height * 0.52

            e.root.Position = UDim2.fromOffset(sp.X, sp.Y)
            e.root.Size = UDim2.fromOffset(width, height)
            e.root.Visible = true

            local tint = classColors and t.clsColor or nil

            e.name.Text = t.name
            e.name.TextColor3 = nameColor
            e.name.TextSize = textSize
            e.name.Visible = showNames

            e.dist.Text = math.floor(dist) .. "m"
            e.dist.TextColor3 = distColor
            e.dist.TextSize = math.max(textSize - 2, 8)
            e.dist.Visible = showDistance

            e.weapon.Text = t.weapon ~= "" and ("[ " .. t.weapon .. " ]") or ""
            e.weapon.TextColor3 = weaponColor
            e.weapon.TextSize = math.max(textSize - 2, 8)
            e.weapon.Visible = showWeapon and t.weapon ~= ""

            if showBoxes then
                if boxType == "Full" then
                    e.box.Visible = true
                    e.corners.Visible = false
                    e.stroke.Color = tint or boxColor
                else
                    e.box.Visible = false
                    e.corners.Visible = true
                    local color = tint or boxColor
                    for _, line in ipairs(e.corners) do line.BackgroundColor3 = color end
                end
            else
                e.box.Visible = false
                e.corners.Visible = false
            end

            if showHealth and t.hp then
                local fraction = math.clamp(t.hp, 0, 1)
                e.healthBack.Visible = true
                e.healthFill.Size = UDim2.new(1, -2, fraction, -2)
                e.healthFill.BackgroundColor3 = lowHealth:Lerp(highHealth, fraction)
            else
                e.healthBack.Visible = false
            end

            if showTracers then
                local from = Vector2.new(vp.X * 0.5, vp.Y)
                local to = Vector2.new(sp.X, sp.Y + height * 0.5)
                local delta = to - from
                e.tracer.Position = UDim2.fromOffset(from.X, from.Y)
                e.tracer.Size = UDim2.fromOffset(math.max(delta.Magnitude, 1), 1)
                e.tracer.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                e.tracer.BackgroundColor3 = tint or tracerColor
                e.tracer.Visible = true
            else
                e.tracer.Visible = false
            end
        end
    end

    for i = used + 1, #espEntries do
        local e = espEntries[i]
        if e.root.Visible then e.root.Visible = false end
        if e.tracer.Visible then e.tracer.Visible = false end
    end
end
------------------------------------------------------------------------
-- hitboxes: expand + visualise (client-side part sizes only, never replicated)
------------------------------------------------------------------------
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

-- the rigs carry dedicated invisible hit volumes. scaling those raises reach
-- without touching a single visible mesh, so bodies keep their shape, weight
-- and animation.
local PLAYER_HITBOX_PARTS = {
    "HumanoidHitbox",
    "BulletsHitbox",
}

-- both volumes are expanded, but one body volume is drawn so the overlay
-- shows a single box per player instead of one box inside another
local PLAYER_HITBOX_VISUAL = { "HumanoidHitbox" }

-- hittable titan areas only: eyes, legs, nape. DamageRegion / AttackRegion are the
-- titan's own attack volumes, not weak points, so they are never touched.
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
    -- invisible, raycastable, and big enough to matter once scaled
    return p:IsA("BasePart")
        and p.Transparency >= 0.9
        and p.CanQuery
        and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 0.5
end

local function titanGroupParts(model, group)
    local out = {}
    for _, d in ipairs(model:GetDescendants()) do
        -- invisible only: a visible MeshPart resized is a deformed body part,
        -- and a mesh welded under another scaled part deforms twice
        if usableHitVolume(d) and group.match(string.lower(d.Name)) then
            out[#out + 1] = d
        end
    end
    -- rigs without dedicated lower-body volumes still have their collision
    -- box, which is invisible; better a body-sized reach than a glitched mesh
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
    -- scan live characters, not just ShifterHolders: practice and rogue modes
    -- run without the holder folder populated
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
    -- a scaled collision volume is an invisible wall around the target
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

    if not (flag("hb_player_on") or flag("hb_titan_on") or flag("hb_shifter_on") or next(hitboxApplied)) then
        if #hbShow > 0 then hbShow = {} end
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
                -- shifted players are handled by the shifter expander, never here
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

------------------------------------------------------------------------
-- HvH: counter-chain reactions + camera lock
------------------------------------------------------------------------
-- enemy animation ids from Gear.Animations: kick, blade releases, counter.
-- the chain is blade > kick > counter > blade, so the enemy's move picks ours.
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

-- simulated keys are not always delivered by every executor, so the gear's
-- own input handlers are also called with a synthetic input object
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

-- the release half of an M1 lives in the gear's InputEnded handler. calling it
-- directly (with its two swing flags forced true) executes the real attack
-- sequence even when injected mouse input is not delivered.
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
            kind = "blade"      -- enemy kicked, blade beats kick
        elseif HVH_COUNTER[id] then
            kind = "kick"       -- enemy countered, kick beats counter
        elseif HVH_BLADE[id] then
            kind = "counter"    -- enemy bladed, counter beats blade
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

-- a reaction is useless if the blade is broken or sheathed. keep the gear
-- attack-ready while any HvH toggle is on: reload a spent blade, draw a
-- sheathed one, and the click lands as a swing instead of a draw.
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

------------------------------------------------------------------------
-- watermark: standalone bar in the screenshot's style
-- octech | member | 61 FPS | 10:20 PM
------------------------------------------------------------------------
local watermarkGui = Instance.new("ScreenGui")
watermarkGui.Name = "octech_watermark"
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
    -- driven by Atlanta's built-in Style -> Other -> Watermark toggle
    if not flag("watermark") then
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
    local plain = string.format("octech | member | %d FPS | %s", fps, time)
    local width = 0
    pcall(function()
        width = game:GetService("TextService"):GetTextSize(plain, 14, Enum.Font.Code, Vector2.new(1000, 1000)).X
    end)

    wmLabel.Text = string.format(
        'octech <font color="#D2D2D2">|</font> member <font color="#D2D2D2">|</font> %d FPS <font color="#D2D2D2">|</font> %s',
        fps, time
    )
    wmBar.Size = UDim2.fromOffset(width + 12, 20)

    wmStroke.Color = Themes.preset.accent
    wmLabel.TextColor3 = Themes.preset.accent
    wmGradient.Color = ColorSequence.new(Themes.preset.accent, Color3.fromRGB(223, 57, 137))
end

------------------------------------------------------------------------
-- driver
------------------------------------------------------------------------
local function driverBody()
    if getgenv().octechGen ~= GEN then
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        return
    end
    local gear = getGear()
    local ready = gearReady(gear)
    if ready and flag("octech_gas") then refillGas() end
    if ready and flag("octech_blades") then sustainBlades() end
    if ready and flag("octech_notitan") then
        applyNoTitanDetection()
        SELF.notitanReleaseChecked = false
    elseif SELF.notitanDisabled or not SELF.notitanReleaseChecked then
        releaseNoTitanDetection()
        SELF.notitanReleaseChecked = true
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
end
conns[#conns + 1] = RunService.Heartbeat:Connect(function()
    safeCall(driverBody)
end)

local function frameUpdate(dt)
    if getgenv().octechGen ~= GEN then
        if SELF.frameConn then pcall(function() SELF.frameConn:Disconnect() end) end
        return
    end
    -- the game hides the native cursor; show it while the menu is open and put
    -- it back when the menu is closed so gameplay is unchanged.
    SELF.menuOpen = Window.opened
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
end

local frameConn = RunService.RenderStepped:Connect(frameUpdate)
SELF.frameConn = frameConn
conns[#conns + 1] = frameConn

local function buildUI()
------------------------------------------------------------------------
-- unload
------------------------------------------------------------------------
local function unloadScript()
    getgenv().octechGen = (getgenv().octechGen or 0) + 1
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    for _, g in ipairs({ SELF.espGui, SELF.hbGui, SELF.watermarkGui }) do
        if g then pcall(function() g:Destroy() end) end
    end
    for _, g in ipairs(SELF.guis or Library.guis or {}) do
        if g then pcall(function() g:Destroy() end) end
    end
    for _, c in ipairs(Library.connections or {}) do
        pcall(function() c:Disconnect() end)
    end
    getgenv().octech = nil
    pcall(function()
        local cc = LP.PlayerGui and LP.PlayerGui:FindFirstChild("CustomCursor")
        if cc then cc.Enabled = true end
    end)
    pcall(function() UserInputService.MouseIconEnabled = false end)
end

------------------------------------------------------------------------
-- Main page
------------------------------------------------------------------------
local mainLeft = Pages.Main:column()
local mainRight = Pages.Main:column()

local odmSection = mainLeft:section({ name = "ODM" })
odmSection:toggle({ name = "Infinite Gas", flag = "octech_gas", default = false })
odmSection:toggle({ name = "Infinite Blades", flag = "octech_blades", default = false })
odmSection:toggle({ name = "Auto-Reload Blades", flag = "octech_autoreload", default = false })
odmSection:toggle({ name = "Impulse with G", flag = "octech_impulseg", default = false })
odmSection:toggle({ name = "Instant Hook", flag = "octech_instanthook", default = false })
odmSection:toggle({ name = "Infinite Tension", flag = "octech_tension", default = false })

local playerSection = mainRight:section({ name = "Player" })
playerSection:toggle({ name = "No Titan Detection", flag = "octech_notitan", default = false })
playerSection:toggle({ name = "No Burn", flag = "octech_noburn", default = false })
playerSection:toggle({ name = "No Hood Loss", flag = "octech_nohood", default = false })
playerSection:toggle({ name = "Infinite Stamina", flag = "octech_infstamina", default = false })
playerSection:toggle({ name = "No Skill Cooldown", flag = "octech_nocooldown", default = false })
playerSection:button_holder({})
playerSection:button({
    name = "Unlock All Skills",
    callback = function()
        safeCall(unlockAllSkills)
    end,
})

------------------------------------------------------------------------
-- ESP page
------------------------------------------------------------------------
local espLeft = Pages.ESP:column()
local espRight = Pages.ESP:column()

local refreshPreview
local function callPreview()
    if refreshPreview then refreshPreview() end
end

local espMain = espLeft:section({ name = "ESP" })
espMain:toggle({ name = "Enabled", flag = "Enabled", default = false })
espMain:toggle({ name = "Names", flag = "Names", default = true, callback = callPreview })
    :colorpicker({ name = "Name Colour", flag = "Name_Color", color = Color3.fromRGB(235, 235, 235), callback = callPreview })
local boxToggle = espMain:toggle({ name = "Boxes", flag = "Boxes", default = true, callback = callPreview })
espMain:dropdown({
    name = "Box Type",
    flag = "Box_Type",
    items = { "Corner", "Full" },
    default = "Corner",
    callback = callPreview,
})
boxToggle:colorpicker({ name = "Box Colour", flag = "Box_Color", color = Themes.preset.accent, callback = callPreview })
local hpToggle = espMain:toggle({ name = "Healthbar", flag = "Healthbar", default = true, callback = callPreview })
hpToggle:colorpicker({ name = "High HP Colour", flag = "Health_High", color = Color3.fromRGB(70, 220, 130), callback = callPreview })
hpToggle:colorpicker({ name = "Low HP Colour", flag = "Health_Low", color = Color3.fromRGB(255, 70, 90), callback = callPreview })
espMain:toggle({ name = "Distance", flag = "Distance", default = true, callback = callPreview })
    :colorpicker({ name = "Distance Colour", flag = "Distance_Color", color = Color3.fromRGB(200, 200, 200), callback = callPreview })
espMain:toggle({ name = "Weapon", flag = "Weapon", default = false, callback = callPreview })
    :colorpicker({ name = "Weapon Colour", flag = "Weapon_Color", color = Color3.fromRGB(200, 200, 200), callback = callPreview })
espMain:toggle({ name = "Tracers", flag = "Tracers", default = false, callback = callPreview })
    :colorpicker({ name = "Tracer Colour", flag = "Tracer_Color", color = Themes.preset.accent, callback = callPreview })
espMain:toggle({ name = "Class Colours", flag = "Class_Colors", default = true, callback = callPreview })
espMain:slider({ name = "Text Size", flag = "Text_Size", min = 9, max = 20, default = 12, interval = 1, callback = callPreview })

-- one tabbed block keeps the filter lists off the page until opened
local targetSection, titanTypes, warFilters = espRight:multi_section({
    names = { "Targets", "Titan Types", "Warrior Filters" },
})

targetSection:toggle({ name = "Titans", flag = "esp_titan_on", default = false })
targetSection:toggle({ name = "Warriors", flag = "esp_war_on", default = false })
targetSection:toggle({ name = "Military Police", flag = "esp_mp_on", default = false })
targetSection:slider({ name = "Max Distance", flag = "esp_max_dist", min = 100, max = 10000, default = 2000, interval = 10 })

for _, t in ipairs(TITAN_TYPES) do
    titanTypes:toggle({ name = t, flag = TITAN_TYPE_FLAGS[t], default = true })
end
titanTypes:toggle({ name = "Other", flag = TITAN_TYPE_FLAGS.Other, default = true })

warFilters:toggle({ name = "Revealed", flag = "esp_war_revealed", default = true })
warFilters:toggle({ name = "Unrevealed", flag = "esp_war_unrevealed", default = true })
for _, s in ipairs(SHIFTERS) do
    warFilters:toggle({ name = s, flag = SHIFTER_FLAGS[s], default = true })
end


------------------------------------------------------------------------
-- ESP preview: dummy rig in Atlanta's ESP Preview panel, live to the flags
------------------------------------------------------------------------
local function buildEspPreview()
    local section = Window.esp_section
    local holder = section and section.holder
    if not holder then return end

    local viewport = Instance.new("ViewportFrame")
    viewport.Name = "octech_esp_preview"
    viewport.BackgroundTransparency = 1
    viewport.Size = UDim2.new(1, -8, 0, 250)
    viewport.Position = UDim2.fromOffset(4, 4)
    viewport.Parent = holder

    local world = Instance.new("WorldModel")
    world.Parent = viewport

    local dummy = Instance.new("Model")
    dummy.Name = "Dummy"
    dummy.Parent = world

    -- classic R6 noob: yellow head and arms, blue torso, green legs
    local NOOB_YELLOW = Color3.fromRGB(253, 234, 141)
    local NOOB_BLUE = Color3.fromRGB(0, 16, 176)
    local NOOB_GREEN = Color3.fromRGB(75, 151, 75)

    local function bodyPart(name, size, cframe, color)
        local part = Instance.new("Part")
        part.Name = name
        part.Size = size
        part.CFrame = cframe
        part.Color = color
        part.Material = Enum.Material.SmoothPlastic
        part.Anchored = true
        part.CanCollide = false
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        part.Parent = dummy
        return part
    end

    bodyPart("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), NOOB_BLUE)
    bodyPart("Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 3, 0), NOOB_YELLOW)
    bodyPart("Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 3, 0), NOOB_YELLOW)
    bodyPart("Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), NOOB_GREEN)
    bodyPart("Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), NOOB_GREEN)

    local head = bodyPart("Head", Vector3.new(2, 1, 1), CFrame.new(0, 4.6, 0), NOOB_YELLOW)
    local headMesh = Instance.new("SpecialMesh")
    headMesh.MeshType = Enum.MeshType.Head
    headMesh.Scale = Vector3.new(1.25, 1.25, 1.25)
    headMesh.Parent = head
    local face = Instance.new("Decal")
    face.Name = "Face"
    face.Texture = "rbxasset://textures/face.png"
    face.Face = Enum.NormalId.Front
    face.Parent = head

    local camera = Instance.new("Camera")
    camera.FieldOfView = 40
    camera.Parent = viewport
    viewport.CurrentCamera = camera

    local overlay = Instance.new("Frame")
    overlay.BackgroundTransparency = 1
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.Parent = viewport

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.AnchorPoint = Vector2.new(0.5, 0.5)
    box.Position = UDim2.fromScale(0.5, 0.5)
    box.Size = UDim2.fromScale(0.42, 0.56)
    box.Parent = overlay

    local boxFrame = Instance.new("Frame")
    boxFrame.BackgroundTransparency = 1
    boxFrame.Size = UDim2.fromScale(1, 1)
    boxFrame.Visible = false
    boxFrame.Parent = box
    local boxStroke = Instance.new("UIStroke")
    boxStroke.Thickness = 1
    boxStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    boxStroke.Parent = boxFrame

    local corners = Instance.new("Frame")
    corners.BackgroundTransparency = 1
    corners.Size = UDim2.fromScale(1, 1)
    corners.Parent = box
    local cornerLines = {}
    for _, shape in ipairs(CORNER_SHAPES) do
        local line = Instance.new("Frame")
        line.AnchorPoint = shape.anchor
        line.Position = shape.position
        line.Size = shape.size
        line.BorderSizePixel = 0
        line.Parent = corners
        cornerLines[#cornerLines + 1] = line
    end

    local healthBack = Instance.new("Frame")
    healthBack.AnchorPoint = Vector2.new(1, 0)
    healthBack.Position = UDim2.new(1, -5, 0, 4)
    healthBack.Size = UDim2.new(0, 3, 1, -8)
    healthBack.BackgroundColor3 = Color3.new(0, 0, 0)
    healthBack.BorderSizePixel = 0
    healthBack.Parent = box
    local healthFill = Instance.new("Frame")
    healthFill.AnchorPoint = Vector2.new(0, 1)
    healthFill.Position = UDim2.fromScale(0, 1)
    healthFill.Size = UDim2.new(1, -2, 1, -2)
    healthFill.BorderSizePixel = 0
    healthFill.Parent = healthBack

    local function previewLabel(anchorPoint, position)
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.AnchorPoint = anchorPoint
        label.Position = position
        label.FontFace = Library.font
        label.TextSize = 12
        label.TextStrokeTransparency = 0.4
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
        label.Text = ""
        label.ZIndex = 3
        label.Parent = box
        return label
    end

    local nameLabel = previewLabel(Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0, -4))
    nameLabel.Text = "Dummy"

    local distLabel = previewLabel(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 4))
    distLabel.Text = "24m"

    local weaponLabel = previewLabel(Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 18))
    weaponLabel.Text = "[ ODM Gear ]"

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 1)
    tracer.Position = UDim2.fromScale(0.5, 1)
    tracer.Size = UDim2.new(0, 1, 0.22, 0)
    tracer.BorderSizePixel = 0
    tracer.Parent = overlay

    local function previewColor(name, fallback)
        local v = flag(name)
        if typeof(v) == "Color3" then return v end
        if type(v) == "table" and typeof(v.Color) == "Color3" then return v.Color end
        return fallback
    end

    function refreshPreview()
        local showBoxes = flag("Boxes") ~= false
        local boxType = flag("Box_Type") or "Corner"
        local showNames = flag("Names") ~= false
        local showHealth = flag("Healthbar") ~= false
        local showDistance = flag("Distance") ~= false
        local showWeapon = flag("Weapon") == true
        local showTracers = flag("Tracers") == true
        local textSize = math.floor(tonumber(flag("Text_Size")) or 12)

        local boxColor = previewColor("Box_Color", Themes.preset.accent)

        boxFrame.Visible = showBoxes and boxType == "Full"
        corners.Visible = showBoxes and boxType ~= "Full"
        boxStroke.Color = boxColor
        for _, line in ipairs(cornerLines) do line.BackgroundColor3 = boxColor end

        healthBack.Visible = showHealth

        nameLabel.Visible = showNames
        nameLabel.TextColor3 = previewColor("Name_Color", Color3.fromRGB(235, 235, 235))
        nameLabel.TextSize = textSize

        distLabel.Visible = showDistance
        distLabel.TextColor3 = previewColor("Distance_Color", Color3.fromRGB(200, 200, 200))
        distLabel.TextSize = math.max(textSize - 2, 8)

        weaponLabel.Visible = showWeapon
        weaponLabel.TextColor3 = previewColor("Weapon_Color", Color3.fromRGB(200, 200, 200))
        weaponLabel.TextSize = math.max(textSize - 2, 8)

        tracer.Visible = showTracers
        tracer.BackgroundColor3 = previewColor("Tracer_Color", Themes.preset.accent)
    end

    local lowHealth = Color3.fromRGB(255, 70, 90)
    local highHealth = Color3.fromRGB(70, 220, 130)

    local spin = 0
    local connection
    local frameSkip = 0
    connection = RunService.RenderStepped:Connect(function(dt)
        if getgenv().octechGen ~= GEN or not viewport.Parent then
            connection:Disconnect()
            return
        end
        if viewport.AbsoluteSize.Y < 10 then return end
        frameSkip = frameSkip + 1
        if frameSkip % 2 == 0 then return end
        spin = spin + dt * 64
        local radians = math.rad(spin)
        camera.CFrame = CFrame.lookAt(
            Vector3.new(math.sin(radians) * 13, 5.4, math.cos(radians) * 13),
            Vector3.new(0, 2.6, 0)
        )
        local fraction = 0.25 + 0.7 * math.abs(math.sin(os.clock() * 1.4))
        healthFill.Size = UDim2.new(1, -2, fraction, -2)
        lowHealth = previewColor("Health_Low", Color3.fromRGB(255, 70, 90))
        highHealth = previewColor("Health_High", Color3.fromRGB(70, 220, 130))
        healthFill.BackgroundColor3 = lowHealth:Lerp(highHealth, fraction)
    end)
    conns[#conns + 1] = connection

        refreshPreview()
end

buildEspPreview()
------------------------------------------------------------------------
-- Hitboxes page
------------------------------------------------------------------------
local hbLeft = Pages.Hitboxes:column()
local hbRight = Pages.Hitboxes:column()

local playerHb = hbLeft:section({ name = "Player Hitbox Expander" })
playerHb:toggle({ name = "Enabled", flag = "hb_player_on", default = false })
playerHb:slider({ name = "Hitbox Size", flag = "hb_player_size", min = 1, max = 20, default = 1.8, interval = 0.1 })
playerHb:label({ name = "Enemy teams only" })
playerHb:toggle({ name = "Show Hitboxes", flag = "hb_player_show", default = false })
playerHb:dropdown({ name = "Shape", flag = "hb_player_shape", items = { "Box", "Circle" }, default = "Box" })
playerHb:colorpicker({ name = "Hitbox Colour", flag = "hb_player_color", color = Color3.fromRGB(255, 80, 80) })

local titanHb = hbRight:section({ name = "Titan Expander" })
titanHb:toggle({ name = "Enabled", flag = "hb_titan_on", default = false })
titanHb:slider({ name = "Hitbox Size", flag = "hb_titan_size", min = 1, max = 6, default = 1.8, interval = 0.1 })
titanHb:label({ name = "Hit Areas" })
titanHb:toggle({ name = "Eyes", flag = "hb_titan_eyes", default = true })
titanHb:toggle({ name = "Legs", flag = "hb_titan_legs", default = true })
titanHb:toggle({ name = "Nape", flag = "hb_titan_nape", default = true })
titanHb:toggle({ name = "Show Hitboxes", flag = "hb_titan_show", default = false })
titanHb:dropdown({ name = "Shape", flag = "hb_titan_shape", items = { "Box", "Circle" }, default = "Box" })
titanHb:colorpicker({ name = "Hitbox Colour", flag = "hb_titan_color", color = Color3.fromRGB(255, 150, 60) })

local shifterHb = hbLeft:section({ name = "Shifter Expander" })
shifterHb:toggle({ name = "Enabled", flag = "hb_shifter_on", default = false })
shifterHb:slider({ name = "Hitbox Size", flag = "hb_shifter_size", min = 1, max = 6, default = 1.8, interval = 0.1 })
shifterHb:label({ name = "Hit Areas" })
shifterHb:toggle({ name = "Eyes", flag = "hb_shifter_eyes", default = true })
shifterHb:toggle({ name = "Legs", flag = "hb_shifter_legs", default = true })
shifterHb:toggle({ name = "Nape", flag = "hb_shifter_nape", default = true })
shifterHb:toggle({ name = "Show Hitboxes", flag = "hb_shifter_show", default = false })
shifterHb:dropdown({ name = "Shape", flag = "hb_shifter_shape", items = { "Box", "Circle" }, default = "Box" })
shifterHb:colorpicker({ name = "Hitbox Colour", flag = "hb_shifter_color", color = Color3.fromRGB(255, 120, 200) })

------------------------------------------------------------------------
-- HvH page
------------------------------------------------------------------------
local hvLeft = Pages.HvH:column()
local hvRight = Pages.HvH:column()

local hvBlade = hvLeft:section({ name = "Auto-M1" })
hvBlade:toggle({ name = "Enabled", flag = "hvh_autoblade_on", default = false })

local hvCounter = hvLeft:section({ name = "Auto-Counter" })
hvCounter:toggle({ name = "Enabled", flag = "hvh_autocounter_on", default = false })

local hvKick = hvRight:section({ name = "Auto-Kick" })
hvKick:toggle({ name = "Enabled", flag = "hvh_autokick_on", default = false })

local hvLock = hvRight:section({ name = "Lock On" })
local lockKeyRow = hvLock:label({ name = "Lock Key" })
lockKeyRow:keybind({ flag = "hvh_lock_key", key = Enum.KeyCode.C })
hvLock:slider({ name = "Max Distance", flag = "hvh_lock_dist", min = 10, max = 2000, default = 300, interval = 1 })
hvLock:slider({ name = "Smoothing", flag = "hvh_lock_smooth", min = 1, max = 50, default = 12, interval = 1 })

------------------------------------------------------------------------
-- menu hotkey: K. Atlanta's built-in panels cover theme, accent, blur,
-- configs and its own Insert bind, so nothing octech-specific is drawn here.
------------------------------------------------------------------------
local MENU_KEY = Enum.KeyCode.K

local function menuKey(input, processed)
    safeCall(function()
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode ~= MENU_KEY then return end
        -- the game emits synthetic K presses through its own input path; only
        -- act on one that is actually held on the keyboard
        local held = false
        for _, key in ipairs(UserInputService:GetKeysPressed()) do
            if key.KeyCode == MENU_KEY then held = true break end
        end
        if not held then return end
        SELF.menuOpen = not SELF.menuOpen
        SELF.menuUserToggled = true
        pcall(function() Window.set_menu_visibility(SELF.menuOpen) end)
    end)
end

SELF.menuKey = menuKey
SELF.unload = unloadScript
conns[#conns + 1] = UserInputService.InputBegan:Connect(menuKey)

SELF.uiReady = true
-- keep the game sharp: the library's blur starts at 0 and the slider defaults to 0
pcall(function()
    if Library.config_flags["Blur Size"] then Library.config_flags["Blur Size"](0) end
    Library.flags["Blur Size"] = 0
    for _, effect in ipairs(game:GetService("Lighting"):GetChildren()) do
        if effect:IsA("BlurEffect") and (effect.Name == "octech_blur" or effect.Size == 0) then
            effect.Enabled = false
            effect.Size = 0
        end
    end
end)
-- land on the main page every load
pcall(function() Pages.Main.open_tab() end)
task.delay(1.6, function()
    if getgenv().octechGen ~= GEN then return end
    pcall(function()
        Library.flags["Blur Size"] = 0
        for _, effect in ipairs(game:GetService("Lighting"):GetChildren()) do
            if effect:IsA("BlurEffect") and effect.Name == "octech_blur" then
                effect.Enabled = false
                effect.Size = 0
            end
        end
    end)
end)
-- Atlanta's built-in menu keybind runs its callback once its own deferred tasks
-- settle, which can land after this script's first open and close the menu.
-- re-assert the open state until the player takes over the key.
for _, delaySeconds in ipairs({ 0.4, 1.0, 2.0 }) do
    task.delay(delaySeconds, function()
        if SELF.menuUserToggled or getgenv().octechGen ~= GEN then return end
        if not Window.opened then
            SELF.menuOpen = true
            pcall(function() Window.set_menu_visibility(true) end)
        end
    end)
end
end
buildUI()


SELF.conns = conns
getgenv().octech = SELF

end)

if not __octechOk then
    getgenv().octechLastError = tostring(__octechErr)
end
