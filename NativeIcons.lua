local _, addon = ...

local iconSetting = "SoftTargetIconInteract"
local hidden
local pending = false

local function ReadSetting()
    local value = C_CVar.GetCVar(iconSetting)
    if issecretvalue(value) or type(value) ~= "string" or not tonumber(value) then
        return nil
    end
    return value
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
        C_CVar.SetCVar(iconSetting, "0")
        local applied = ReadSetting()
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
            C_CVar.SetCVar(iconSetting, saved.original)
            if tonumber(ReadSetting()) ~= tonumber(saved.original) then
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

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGOUT" then
        hidden = false
        Apply()
    elseif pending then
        Apply()
    end
end)
