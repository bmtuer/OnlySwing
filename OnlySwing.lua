-- OnlySwing
-- Shows WoW: Forever's native swing timer bars only for the attack type in use:
--   melee auto-attack  -> main hand (+ off hand if dual wielding)
--   Auto Shot / wand   -> ranged
--   nothing / out of combat -> all hidden
--
-- OnlySwing only ever HIDES bars. It never forces a bar to show that Blizzard
-- wanted hidden, so the native Edit Mode visibility setting still applies on top.

local ADDON_NAME = ...

-- Saved settings and their defaults.
--   grace: seconds to keep a bar up after auto-attack stops. Avoids flicker when
--          a target dies and you attack the next one. 0 hides instantly.
local DEFAULTS = { enabled = true, grace = 1.5 }
local GRACE_MIN, GRACE_MAX = 0, 3
local TAG = "|cffffd100OnlySwing:|r "
local warnedMissing = false

local BAR_NAMES = {
    mh     = "SwingTimerMainHandFrame",
    oh     = "SwingTimerOffHandFrame",
    ranged = "SwingTimerRangedFrame",
}

local SPELL_ATTACK    = 6603 -- melee auto-attack
local SPELL_AUTO_SHOT = 75
local SPELL_SHOOT     = 5019 -- wand

local state = {
    melee    = false, -- melee auto-attack toggled on
    ranged   = false, -- Auto Shot / wand auto-repeat on
    combat   = false, -- player is in combat
    dual     = false, -- a weapon is in the off-hand slot
    editMode = false, -- Edit Mode open: leave everything alone
}

local bars      = {} -- key -> frame
local wantShown = {} -- frame -> did Blizzard want it shown?
local blocked   = {} -- frame -> are we hiding it?
local guard     = false
local meleeToken, rangedToken = 0, 0

-- ---------------------------------------------------------------------------
-- Helpers

local function SpellCheck(fnName, spellID)
    local fn = (C_Spell and C_Spell[fnName]) or _G[fnName]
    if not fn then return false end
    local ok, result = pcall(fn, spellID)
    return ok and result and true or false
end

local function HasOffhandWeapon()
    local itemID = GetInventoryItemID("player", 17)
    if not itemID then return false end
    local getInfo = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not getInfo then return false end
    local classID = select(6, getInfo(itemID))
    local weaponClass = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
    return classID == weaponClass -- shields and held off-hands are armor, not weapons
end

local function Enabled()
    return not OnlySwingDB or OnlySwingDB.enabled ~= false
end

local function Grace()
    local g = OnlySwingDB and tonumber(OnlySwingDB.grace) or DEFAULTS.grace
    return math.max(GRACE_MIN, math.min(GRACE_MAX, g))
end

local function NativeTimerOff()
    local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
    if not getCVar then return false end
    local ok, value = pcall(getCVar, "showSwingTimer")
    return ok and value == "0"
end

local function InitDB()
    OnlySwingDB = OnlySwingDB or {}
    for k, v in pairs(DEFAULTS) do
        if OnlySwingDB[k] == nil then OnlySwingDB[k] = v end
    end
end

-- ---------------------------------------------------------------------------
-- Show/hide without losing track of what Blizzard wants

local function SafeHide(bar)
    guard = true
    bar:Hide()
    guard = false
end

local function SafeShow(bar)
    guard = true
    bar:Show()
    guard = false
end

local function SetBlocked(bar, shouldBlock)
    blocked[bar] = shouldBlock
    if shouldBlock then
        if bar:IsShown() then SafeHide(bar) end
    elseif wantShown[bar] and not bar:IsShown() then
        SafeShow(bar)
    end
end

local function Refresh()
    local allowAll = state.editMode or not Enabled()
    local allowed = {
        mh     = allowAll or (state.combat and state.melee),
        oh     = allowAll or (state.combat and state.melee and state.dual),
        ranged = allowAll or (state.combat and state.ranged),
    }
    for key, bar in pairs(bars) do
        SetBlocked(bar, not allowed[key])
    end
end

local function HookBar(key)
    if bars[key] then return true end
    local bar = _G[BAR_NAMES[key]]
    if not bar then return false end

    bars[key] = bar
    wantShown[bar] = bar:IsShown()

    -- Track Blizzard's intent. Our own Show/Hide calls are guarded out.
    hooksecurefunc(bar, "Show", function(self)
        if guard then return end
        wantShown[self] = true
        if blocked[self] then SafeHide(self) end
    end)
    hooksecurefunc(bar, "Hide", function(self)
        if guard then return end
        wantShown[self] = false
    end)
    hooksecurefunc(bar, "SetShown", function(self, shown)
        if guard then return end
        wantShown[self] = shown and true or false
        if shown and blocked[self] then SafeHide(self) end
    end)
    -- Backstop for anything that makes it visible without calling Show.
    bar:HookScript("OnShow", function(self)
        if not guard and blocked[self] then SafeHide(self) end
    end)
    return true
end

local function HookAllBars()
    local any = false
    for key in pairs(BAR_NAMES) do
        if HookBar(key) then any = true end
    end
    return any
end

-- ---------------------------------------------------------------------------
-- State changes

local function SetMelee(on)
    meleeToken = meleeToken + 1
    local grace = Grace()
    if on or grace <= 0 then
        state.melee = on
        Refresh()
        return
    end
    local token = meleeToken
    C_Timer.After(grace, function()
        if token == meleeToken then
            state.melee = false
            Refresh()
        end
    end)
end

local function SetRanged(on)
    rangedToken = rangedToken + 1
    local grace = Grace()
    if on or grace <= 0 then
        state.ranged = on
        Refresh()
        return
    end
    local token = rangedToken
    C_Timer.After(grace, function()
        if token == rangedToken then
            state.ranged = false
            Refresh()
        end
    end)
end

local function SyncAll()
    state.combat = UnitAffectingCombat("player") and true or false
    state.melee  = SpellCheck("IsCurrentSpell", SPELL_ATTACK)
    state.ranged = SpellCheck("IsAutoRepeatSpell", SPELL_AUTO_SHOT)
                or SpellCheck("IsAutoRepeatSpell", SPELL_SHOOT)
    state.dual   = HasOffhandWeapon()
    state.editMode = EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive
                     and EditModeManagerFrame:IsEditModeActive() or false
    Refresh()
end

-- Explain, once per session, why nothing is showing. Most "it doesn't work"
-- reports will be the native swing timer being switched off.
local function CheckSetup()
    local found = HookAllBars()
    if warnedMissing then return end
    if NativeTimerOff() then
        warnedMissing = true
        print(TAG .. "WoW's built-in swing timer is turned off, so there's nothing for OnlySwing to manage. "
            .. "Turn it on in the game's Options, or type |cffffffff/console showSwingTimer 1|r and then |cffffffff/reload|r.")
    elseif not found then
        warnedMissing = true
        print(TAG .. "couldn't find WoW's swing timer bars. This addon only works on WoW: Forever. "
            .. "If you're on Forever, a game patch may have renamed them: please report it with |cffffffff/onlyswing status|r.")
    end
end

-- ---------------------------------------------------------------------------
-- Events

local f = CreateFrame("Frame")

f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            InitDB()
        elseif arg1 == "Blizzard_SwingTimer" then
            HookAllBars()
            SyncAll()
        end

    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        CheckSetup()
        SyncAll()

    elseif event == "CVAR_UPDATE" then
        -- Swing timer switched on or off mid-session: pick the bars up again.
        if arg1 and tostring(arg1):lower() == "showswingtimer" then
            warnedMissing = false
            HookAllBars()
            SyncAll()
        end

    -- Despite the names, these two fire when melee auto-attack toggles on/off.
    elseif event == "PLAYER_ENTER_COMBAT" then
        SetMelee(true)
    elseif event == "PLAYER_LEAVE_COMBAT" then
        SetMelee(false)

    elseif event == "START_AUTOREPEAT_SPELL" then
        SetRanged(true)
    elseif event == "STOP_AUTOREPEAT_SPELL" then
        SetRanged(false)

    -- Actual combat state.
    elseif event == "PLAYER_REGEN_DISABLED" then
        state.combat = true
        Refresh()
    elseif event == "PLAYER_REGEN_ENABLED" then
        state.combat = false
        Refresh()

    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        state.dual = HasOffhandWeapon()
        Refresh()
    end
end)

for _, e in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE",
    "PLAYER_ENTER_COMBAT", "PLAYER_LEAVE_COMBAT",
    "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_EQUIPMENT_CHANGED",
}) do
    pcall(f.RegisterEvent, f, e) -- pcall: don't break if an event is ever removed
end

-- Let all bars show while Edit Mode is open so they can still be moved.
if EventRegistry and EventRegistry.RegisterCallback then
    local owner = {}
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        state.editMode = true
        Refresh()
    end, owner)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        state.editMode = false
        Refresh()
    end, owner)
end

-- ---------------------------------------------------------------------------
-- Slash command: /onlyswing [on | off | grace <seconds> | status]

local function Version()
    local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local v = getMeta and getMeta(ADDON_NAME, "Version")
    if not v or v:find("@") then v = "dev" end
    return v
end

local function PrintHelp()
    print(TAG .. "v" .. Version())
    print("   |cffffffff/onlyswing on|r / |cffffffffoff|r: turn OnlySwing on or off")
    print(("   |cffffffff/onlyswing grace <seconds>|r: delay before hiding after you stop attacking (%d to %d, now %.1f)")
        :format(GRACE_MIN, GRACE_MAX, Grace()))
    print("   |cffffffff/onlyswing status|r: show what OnlySwing currently sees")
end

SLASH_ONLYSWING1 = "/onlyswing"
SlashCmdList.ONLYSWING = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")

    if cmd == "on" or cmd == "off" then
        OnlySwingDB.enabled = (cmd == "on")
        Refresh()
        print(TAG .. (OnlySwingDB.enabled and "enabled" or "disabled (native behavior restored)"))

    elseif cmd == "grace" then
        local n = tonumber(rest)
        if not n then
            print(TAG .. ("grace is %.1f seconds. Usage: /onlyswing grace <%d to %d>"):format(Grace(), GRACE_MIN, GRACE_MAX))
            return
        end
        OnlySwingDB.grace = math.max(GRACE_MIN, math.min(GRACE_MAX, n))
        print(TAG .. ("bars now hide %.1f seconds after you stop attacking"):format(OnlySwingDB.grace))

    elseif cmd == "status" then
        local function yn(v) return v and "|cff00ff00yes|r" or "|cffff4040no|r" end
        print(TAG .. "v" .. Version() .. ", enabled " .. yn(Enabled())
            .. (", grace %.1fs"):format(Grace()))
        print("   combat " .. yn(state.combat)
            .. ", melee " .. yn(state.melee)
            .. ", ranged " .. yn(state.ranged)
            .. ", dual wield " .. yn(state.dual)
            .. ", edit mode " .. yn(state.editMode)
            .. ", native timer on " .. yn(not NativeTimerOff()))
        for _, key in ipairs({ "mh", "oh", "ranged" }) do
            print("   " .. BAR_NAMES[key] .. ": " .. (bars[key] and "found" or "|cffff4040missing|r"))
        end

    else
        PrintHelp()
    end
end
