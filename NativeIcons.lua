local _, addon = ...

local issecretvalue = issecretvalue or function() return false end
local iconSetting = "SoftTargetIconInteract"
local hidden
local pending = false
local writing
local deferredWrites = {}

local function ReadSetting()
    local ok, value = pcall(C_CVar.GetCVar, iconSetting)
    if not ok or issecretvalue(value) or type(value) ~= "string" or not tonumber(value) then
        return nil
    end
    return value
end

local function CanChangeSetting()
    if not C_CVar.GetCVarInfo then return true end
    local ok, current, _, _, _, locked, _, readOnly = pcall(C_CVar.GetCVarInfo, iconSetting)
    return ok and not issecretvalue(current) and current ~= nil
        and not issecretvalue(locked) and not locked and not issecretvalue(readOnly) and not readOnly
end

-- Don't take ownership if we cannot observe the player's subsequent edits.
local events = CreateFrame("Frame")
local function SupportsIcons()
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar and InCombatLockdown) then return false end
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid("CVAR_UPDATE") then
        return false
    end
    local ok, registered = pcall(events.RegisterEvent, events, "CVAR_UPDATE")
    return ok and registered ~= false and ReadSetting() ~= nil and CanChangeSetting()
end

addon.HasNativeIcons = SupportsIcons()
if not addon.HasNativeIcons then
    function addon.SetBlizzardIconsHidden() end
    return
end

local function WriteSetting(value, previous)
    if InCombatLockdown() or not CanChangeSetting() then return previous end
    local change = { requested = tonumber(value) }
    writing = change
    local ok, success = pcall(C_CVar.SetCVar, iconSetting, value)
    writing = nil
    local applied = ReadSetting()
    if ok and not issecretvalue(success) and success ~= false and not change.notified
        and (not applied or tonumber(applied) ~= tonumber(previous)) then
        -- Normally synchronous, but an acknowledgement may arrive after a later
        -- toggle. Remember both the request and the value accepted by the client.
        change.applied = tonumber(applied)
        deferredWrites[#deferredWrites + 1] = change
        if #deferredWrites > 32 then table.remove(deferredWrites, 1) end
    end
    return applied
end

local function ObserveSetting(name, value)
    if hidden == nil or issecretvalue(name) or type(name) ~= "string" or name:lower() ~= iconSetting:lower() then
        return
    end
    if writing then
        writing.notified = true
        return
    end

    local currentNumber = tonumber(ReadSetting())
    local number = not issecretvalue(value) and type(value) == "string" and tonumber(value)
    if not number then
        number = currentNumber
    end
    if not number then
        return
    end
    for index, change in ipairs(deferredWrites) do
        if number == change.requested or number == change.applied then
            table.remove(deferredWrites, index)
            if not hidden or not currentNumber or currentNumber == 0
                or (change.requested == 0 and currentNumber == change.applied) then
                return
            end
            -- A delayed older acknowledgement cannot hide a newer visible
            -- manual choice that is already reflected by the client.
            break
        end
    end

    -- A later manual choice ends our ownership, even if it comes back to zero
    -- before the addon is disabled. Keep that choice through combat and logout.
    if addon.db then
        addon.db.blizzardIconCVar = nil
    end
    pending = false
end

local function Apply()
    if not addon.db then
        pending = true
        return
    end
    if InCombatLockdown() then
        pending = true
        return
    end
    pending = false

    local current = ReadSetting()
    if not current then
        pending = true
        return
    end
    local saved = addon.db.blizzardIconCVar
    if type(saved) ~= "table" or type(saved.original) ~= "string"
        or not tonumber(saved.original) or saved.applied ~= 0 then
        saved = nil
        addon.db.blizzardIconCVar = nil
    end

    if hidden then
        if tonumber(current) == 0 then
            return
        end
        addon.db.blizzardIconCVar = { original = current, applied = 0 }
        local applied = WriteSetting("0", current)
        if not applied then
            -- Keep the original until a later readable update confirms the write.
            pending = true
        elseif tonumber(applied) ~= 0 then
            addon.db.blizzardIconCVar = saved
            pending = true
        end
    elseif saved then
        -- Restore only a value we still own; preserve later user changes.
        if tonumber(current) == saved.applied then
            if tonumber(WriteSetting(saved.original, current)) ~= tonumber(saved.original) then
                pending = true
                return
            end
        end
        addon.db.blizzardIconCVar = nil
    end
end

function addon.SetBlizzardIconsHidden(value)
    value = value == true
    if hidden == value and not pending then
        return
    end
    hidden = value
    Apply()
end

events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event, name, value)
    if event == "CVAR_UPDATE" then
        ObserveSetting(name, value)
    elseif event == "PLAYER_LOGOUT" then
        hidden = false
        Apply()
    elseif pending then
        Apply()
    end
end)
