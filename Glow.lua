local _, addon = ...

local issecretvalue = issecretvalue or function() return false end
local InCombatLockdown = InCombatLockdown or function() return true end
addon.HasAlertVolume = type(C_Sound and C_Sound.PlaySoundWithOptions) == "function"
addon.HasRangeFlash = type(UnitIsInInteractRange) == "function"

-- Some client branches omit these APIs or reject a particular unit or asset.
-- Keep the first return intact, including false and restricted values.
local function TryRead(func, ...)
    if type(func) == "function" then
        local ok, value = pcall(func, ...)
        if ok then return value end
    end
    return nil
end

-- On Retail, access to a table's contents can be restricted independently
-- of the table reference returned by the API.
local function IsReadableTable(value)
    return not issecretvalue(value) and type(value) == "table"
        and (not canaccesstable or canaccesstable(value))
end

local interactUnit = "softinteract"
local refreshInterval = 0.15
local flareTexture = "Interface\\Cooldown\\star4"
local glowStyles = {
    herb = {
        color = { 0.30, 1.00, 0.35 },
        offset = -12,
    },
    ore = {
        color = { 0.36, 0.84, 1.00 },
        offset = -12,
    },
    skinning = {
        color = { 1.00, 0.62, 0.17 },
        offset = -24,
    },
}
-- WoW's built-in alert sounds. Corpses have no cue.
local gatheringChimes = {
    herb = 316447, -- Chime Ascending
    ore = 316528, -- Anvil Strike
}
local fallbackChimes = {
    herb = SOUNDKIT and SOUNDKIT.MAP_PING,
    ore = SOUNDKIT and SOUNDKIT.ITEM_REPAIR,
}

local function PlayGatheringSound(kind, volume)
    local sound = gatheringChimes[kind]
    if addon.HasAlertVolume then
        pcall(C_Sound.PlaySoundWithOptions, { soundKitID = sound, volumeOverride = volume / 100 })
        return
    end
    -- Classic's positional API uses the player's normal sound level. Some
    -- builds may lack a sound kit even when they have the playback API.
    local positional = C_Sound and C_Sound.PlaySound
    local play = positional or PlaySound
    if type(play) ~= "function" then return end
    local fallback = fallbackChimes[kind]
    local count = TryRead(GetSoundEntryCount, sound)
    if fallback and not issecretvalue(count) and count == 0 then
        pcall(play, fallback)
        return
    end
    local ok, played = pcall(play, sound)
    if not fallback or issecretvalue(played) then return end
    -- C_Sound returns a success boolean or nothing. A legacy global can
    -- return nothing even on success, so never replay it solely for nil.
    if not ok or played == false or (positional and played == nil) then
        pcall(play, fallback)
    end
end

local encounterGrace = 25
local anonymousGrace, identityDropoutGrace = 1, 3
local lastAlpha, lostGUID, lostAt
local chimeEncounters = {}
local recentChimeEncounter

local interactSetting = "softTargetInteract"
local objectSetting = "SoftTargetIconGameObject"
local corpseSetting = "SoftTargetNameplateInteract"
local rangeSetting = "SoftTargetInteractRange"
local objectRangeSetting = "nameplateGameObjectMaxDistance"
local inRangeSetting = "SoftTargetInteractOnlyInRange"
local arcSetting = "SoftTargetInteractArc"
local interactFlags = Enum and Enum.SoftTargetEnableFlags and Enum.SoftTargetEnableFlags.Any
local requiredValues = {
    [interactSetting] = interactFlags and tostring(interactFlags),
    [objectSetting] = "1",
    [corpseSetting] = "1",
    [rangeSetting] = "60",
    [objectRangeSetting] = "60",
    [inRangeSetting] = "0",
    [arcSetting] = "2",
}
local minimumSettings = { [rangeSetting] = true, [objectRangeSetting] = true, [arcSetting] = true }
local legacyApplied = { [arcSetting] = 1, [rangeSetting] = 30 }
local settingNames = {}
for name in pairs(requiredValues) do
    settingNames[name:lower()] = name
end

local events = CreateFrame("Frame")
local function RegisterOptionalEvent(name)
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(name) then
        return false
    end
    local ok, registered = pcall(events.RegisterEvent, events, name)
    return ok and registered ~= false
end
local observeSettings = RegisterOptionalEvent("CVAR_UPDATE")
local hasSoftEvent = RegisterOptionalEvent("PLAYER_SOFT_INTERACT_CHANGED")
-- Reading an existing cursor or plate can still work on a partial API. Only
-- request temporary settings when the client supports the whole target path.
local canConfigure = hasSoftEvent and observeSettings and type(interactFlags) == "number"
    and type(UnitIsGameObject) == "function" and type(SetUnitCursorTexture) == "function"
    and C_NamePlate and (C_NamePlate.GetNamePlateForUnit or C_NamePlate.GetNamePlates)
    and C_CVar and C_CVar.GetCVar and C_CVar.SetCVar

local cursor = events:CreateTexture()
cursor:Hide()

local glow = CreateFrame("Frame", nil, UIParent)
glow:SetSize(72, 72)
glow:EnableMouse(false)
glow:Hide()

local halo = glow:CreateTexture(nil, "ARTWORK")
halo:SetAllPoints()
halo:SetTexture(flareTexture)
halo:SetBlendMode("ADD")

local center = glow:CreateTexture(nil, "OVERLAY", nil, 2)
center:SetPoint("CENTER")
center:SetSize(44, 44)
center:SetBlendMode("BLEND")
center:SetAlpha(0.9)

local pulse = halo:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local fade = pulse:CreateAnimation("Alpha")
fade:SetFromAlpha(0.40)
fade:SetToAlpha(0.85)
fade:SetDuration(0.85)
fade:SetSmoothing("IN_OUT")

local flash = glow:CreateTexture(nil, "OVERLAY", nil, 1)
flash:SetPoint("CENTER")
flash:SetSize(84, 84)
flash:SetTexture(flareTexture)
flash:SetBlendMode("ADD")
flash:Hide()

local burst = flash:CreateAnimationGroup()
local burstFade = burst:CreateAnimation("Alpha")
burstFade:SetFromAlpha(1)
burstFade:SetToAlpha(0)
burstFade:SetDuration(0.28)
burst:SetScript("OnFinished", function() flash:Hide() end)

local enabled
local inWorld = true
local activePlate, activeKind, activeInRange, activeGUID
local sessionSettings = {}
local corpsePlateWanted
local writingSettings = {}
local deferredWrites = {}
local manualSettings = {}
local settingRetries = {}

local function SavedSettings()
    if not addon.db then
        return sessionSettings
    end
    if type(addon.db.glowCVars) ~= "table" then
        addon.db.glowCVars = {}
    end
    return addon.db.glowCVars
end

local function SettingNumber(value)
    if issecretvalue(value) or (type(value) ~= "string" and type(value) ~= "number") then
        return
    end
    local number = tonumber(value)
    if number and number == number and number ~= math.huge and number ~= -math.huge then
        return number
    end
end

local function WriteSetting(name, value, previous)
    if InCombatLockdown() then return previous, false end
    if C_CVar.GetCVarInfo then
        -- Secure CVars may be changed outside combat. Locked and read-only
        -- settings must be left alone even outside combat.
        local ok, current, _, _, _, locked, _, readOnly = pcall(C_CVar.GetCVarInfo, name)
        if not ok or SettingNumber(current) ~= SettingNumber(previous) or issecretvalue(locked) or locked
            or issecretvalue(readOnly) or readOnly then
            return previous, false
        end
    end
    local change = { requested = SettingNumber(value) }
    writingSettings[name] = change
    local ok, success = pcall(C_CVar.SetCVar, name, value)
    writingSettings[name] = nil
    if not ok or issecretvalue(success) then success = false end
    local applied = TryRead(C_CVar.GetCVar, name)
    local appliedNumber = SettingNumber(applied)
    if not appliedNumber and change.notifiedValue then
        applied, appliedNumber = tostring(change.notifiedValue), change.notifiedValue
    end
    if not change.notified and success ~= false
        and (not appliedNumber or appliedNumber ~= SettingNumber(previous)) then
        -- CVAR_UPDATE is synchronous in WoW, but remember accepted values for
        -- clients that deliver our acknowledgement after a later toggle.
        change.applied = appliedNumber
        local pending = deferredWrites[name] or {}
        pending[#pending + 1] = change
        if #pending > 32 then table.remove(pending, 1) end
        deferredWrites[name] = pending
    end
    return applied, success
end

local function ObserveSetting(name, value)
    if not canConfigure or enabled == nil or issecretvalue(name) or type(name) ~= "string" then
        return
    end
    name = settingNames[name:lower()]
    if not name then
        return
    end
    local writing = writingSettings[name]
    if writing then
        writing.notified = true
        writing.notifiedValue = SettingNumber(value)
        return
    end
    local currentNumber = SettingNumber(TryRead(C_CVar.GetCVar, name))
    -- The payload preserves an intervening manual edit even when the user has
    -- already changed back before a delayed notification is delivered.
    local number = SettingNumber(value) or currentNumber
    if not number then
        return
    end
    local settings = SavedSettings()
    local saved = settings[name]
    local pending = deferredWrites[name]
    if pending then
        for index, change in ipairs(pending) do
            if number == change.requested or number == change.applied then
                table.remove(pending, index)
                local ownedValue = type(saved) == "table" and SettingNumber(saved.applied)
                    or type(saved) == "string" and (legacyApplied[name] or SettingNumber(requiredValues[name]))
                if not enabled or not ownedValue or not currentNumber or currentNumber == ownedValue then
                    return
                end
                -- A stale own acknowledgement cannot conceal a newer manual
                -- value that the client now exposes instead of our override.
                break
            end
        end
    end
    settings[name] = nil
    deferredWrites[name] = nil
    settingRetries[name] = nil
    manualSettings[name] = true
end

local function SavedValues(name, saved)
    if type(saved) == "string" and SettingNumber(saved) then
        -- Older releases stored only the original value.
        return saved, legacyApplied[name] or tonumber(requiredValues[name])
    end
    if type(saved) == "table" and type(saved.original) == "string" and SettingNumber(saved.original) then
        local applied = SettingNumber(saved.applied)
        if applied then
            return saved.original, applied, SettingNumber(saved.previousApplied)
        end
    end
end

local function ApplySetting(name, previous)
    if manualSettings[name] then
        return true
    end
    if name ~= interactSetting and not SettingNumber(TryRead(C_CVar.GetCVar, interactSetting)) then
        return false, previous
    end
    local desired = requiredValues[name]
    local current = TryRead(C_CVar.GetCVar, name)
    local currentNumber = SettingNumber(current)
    local desiredNumber = tonumber(desired)
    if not currentNumber then
        return false, previous
    end
    -- Never overwrite a preference changed while a failed request was waiting.
    if (previous and currentNumber ~= previous) or currentNumber == desiredNumber
        or (minimumSettings[name] and currentNumber > desiredNumber) then
        return true
    end
    local settings = SavedSettings()
    local saved = settings[name]
    local original, owned, previousOwned = SavedValues(name, saved)
    if currentNumber ~= owned and currentNumber ~= previousOwned then original = nil end
    local change = { original = original or tostring(current), applied = desiredNumber }
    settings[name] = change
    local applied, success = WriteSetting(name, desired, current)
    local appliedNumber = SettingNumber(applied)
    if appliedNumber and appliedNumber ~= currentNumber then
        -- The client may clamp the request. Restore against what it actually accepted.
        change.applied = appliedNumber
        return true
    elseif appliedNumber or success == false then
        settings[name] = original and saved or nil
    elseif original then
        -- An upgrade may already own a different value. Keep that ownership
        -- too until a readable result tells us whether this request took effect.
        change.previousApplied = currentNumber
    end
    return false, currentNumber
end

local function RestoreSetting(name)
    local settings = SavedSettings()
    local original, owned, previousOwned = SavedValues(name, settings[name])
    if not original then
        settings[name] = nil
        return true
    end
    local current = TryRead(C_CVar.GetCVar, name)
    local currentNumber = SettingNumber(current)
    if not currentNumber then
        -- An unavailable read is not evidence that the player took control.
        return false
    end
    if (currentNumber == owned or currentNumber == previousOwned) and currentNumber ~= tonumber(original) then
        local restored = SettingNumber(WriteSetting(name, original, current))
        if not restored or restored == currentNumber then return false end
        if restored ~= tonumber(original) then
            settings[name] = { original = original, applied = restored }
            return false
        end
    end
    settings[name] = nil
    return true
end

local function RequestSetting(name, apply)
    if not canConfigure then return end
    local retry = settingRetries[name]
    if retry and retry.apply ~= apply then retry = nil end
    local done, previous
    if apply then
        done, previous = ApplySetting(name, retry and retry.previous)
    else
        done = RestoreSetting(name)
    end
    if done then
        settingRetries[name] = nil
        return
    end
    -- Allow one retry on the next update, then back off to once per 30 seconds.
    local delay = retry and math.min(30, math.max(1, retry.delay * 2)) or 0
    settingRetries[name] = { apply = apply, previous = previous, delay = delay, due = GetTime() + delay }
end

local function RestoreSettings()
    RequestSetting(corpseSetting, false)
    corpsePlateWanted = nil
    RequestSetting(objectSetting, false)
    RequestSetting(arcSetting, false)
    RequestSetting(inRangeSetting, false)
    RequestSetting(objectRangeSetting, false)
    RequestSetting(rangeSetting, false)
    RequestSetting(interactSetting, false)
end

local function IsKnownTrue(value)
    return not issecretvalue(value) and value == true
end

local cursorFileKinds = {}
local function RegisterCursorFile(fileID, kind)
    if not issecretvalue(fileID) and type(fileID) == "number" and fileID > 0 then
        cursorFileKinds[fileID] = kind
    end
end

-- Native cursor textures can expose a file ID even when no atlas name is readable.
local cursorNames = {
    GatherHerbs = "herb",
    Mine = "ore",
    Skin = "skinning",
    SkinAlliance = "skinning",
    SkinHorde = "skinning",
}
for name, kind in pairs(cursorNames) do
    for _, prefix in ipairs({ "", "Unable" }) do
        local cursorName = prefix .. name
        RegisterCursorFile(TryRead(GetFileIDFromPath, "Interface\\Cursor\\" .. cursorName .. ".blp"), kind)
        local atlasSuffix = cursorName:lower() .. "_32"
        for _, atlasPrefix in ipairs({ "cursor_", "crosshair_" }) do
            local info = TryRead(C_Texture and C_Texture.GetAtlasInfo, atlasPrefix .. atlasSuffix)
            if IsReadableTable(info) then
                RegisterCursorFile(info.file, kind)
            end
        end
    end
end

local function StopFlash()
    burst:Stop()
    flash:Hide()
end

local function UpdateGlowRange(unit)
    -- Classic can expose a gather cursor without exposing interaction range.
    -- Keep pulsing until WoW explicitly confirms that the target is in range.
    local reportedRange = TryRead(UnitIsInInteractRange, unit)
    local inRange
    if issecretvalue(reportedRange) or type(reportedRange) ~= "boolean" then
        -- An unavailable reading is not an exit. Only a known false re-arms this target.
        inRange = activeInRange or false
    else
        inRange = reportedRange
    end
    if activeInRange == inRange then
        return
    end

    activeInRange = inRange
    StopFlash()
    if inRange then
        pulse:Stop()
        halo:SetAlpha(0.9)
        flash:Show()
        burst:Play()
    else
        halo:SetAlpha(1)
        pulse:Play()
    end
end

local function CursorKind(name)
    if issecretvalue(name) then
        return
    end
    if type(name) == "number" then
        return cursorFileKinds[name]
    end
    if type(name) ~= "string" then
        return
    end
    name = string.lower(name)
    if name:find("herb", 1, true) then
        return "herb"
    elseif name:find("mine", 1, true) or name:find("mining", 1, true) then
        return "ore"
    elseif name:find("skin", 1, true) then
        return "skinning"
    end
end

local function ReadCursorKind(texture)
    return CursorKind(TryRead(texture.GetAtlas, texture))
        or CursorKind(TryRead(texture.GetTexture, texture))
        or CursorKind(TryRead(texture.GetTextureFileID, texture))
        or CursorKind(TryRead(texture.GetTextureFilePath, texture))
end

local function IsAccessible(frame)
    if not IsReadableTable(frame) and (issecretvalue(frame) or type(frame) ~= "userdata") then return false end
    if not frame.IsForbidden then return true end
    local forbidden = TryRead(frame.IsForbidden, frame)
    return not issecretvalue(forbidden) and forbidden == false
end

local function GetAccessiblePlate(unit)
    local plate = TryRead(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
    if IsAccessible(plate) then
        return plate
    end
end

local function GetInteractPlate()
    local plates = TryRead(C_NamePlate and C_NamePlate.GetNamePlates)
    if IsReadableTable(plates) then
        for _, plate in ipairs(plates) do
            if IsAccessible(plate) then
                local unit = TryRead(plate.GetUnit, plate)
                if not issecretvalue(unit) and unit == nil then unit = plate.unitToken end
                if not issecretvalue(unit) and type(unit) == "string"
                    and IsKnownTrue(TryRead(UnitIsUnit, unit, interactUnit)) then
                    return plate, unit
                end
            end
        end
    end
    local plate = GetAccessiblePlate(interactUnit)
    if plate then
        return plate, interactUnit
    end
end

local function IsCorpse(unit)
    if IsKnownTrue(TryRead(UnitIsDead, unit)) then
        local isPlayer = TryRead(UnitIsPlayer, unit)
        return not issecretvalue(isPlayer) and isPlayer == false
    end
end

local function UpdateCorpsePlate(corpse)
    if corpse and not addon.GetIconTexture("skinning") then corpse = false end
    local retry = settingRetries[corpseSetting]
    if corpsePlateWanted == corpse and (not retry or retry.due > GetTime()) then
        return
    end
    if InCombatLockdown() then return end
    corpsePlateWanted = corpse
    RequestSetting(corpseSetting, corpse)
end

local function ReadGUID(unit)
    local guid = TryRead(UnitGUID, unit)
    if not issecretvalue(guid) and type(guid) == "string" and guid ~= "" then
        return guid
    end
end

local function HasSkinnableTooltip(unit, guid)
    if not guid then return false end
    local data = TryRead(C_TooltipInfo and C_TooltipInfo.GetUnit, unit)
    if not IsReadableTable(data) then
        return
    end
    local lines = data.lines
    if not IsReadableTable(lines) then
        return
    end
    for _, line in ipairs(lines) do
        if IsReadableTable(line) then
            local text = line.leftText
            if not issecretvalue(text) and type(text) == "string" then
                text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                if text == UNIT_SKINNABLE_LEATHER or text == UNIT_SKINNABLE then
                    -- The tooltip alone can say Skinnable while loot remains.
                    -- Wait for a readable negative unless the cursor already confirms skinning.
                    local hasLoot = TryRead(CanLootUnit, guid)
                    return not issecretvalue(hasLoot) and hasLoot == false
                end
            end
        end
    end
end

local function GetUnitCursorKind(unit)
    if IsKnownTrue(TryRead(SetUnitCursorTexture, cursor, unit, nil, true)) then
        return ReadCursorKind(cursor)
    end
end

local function GetKind(plate, unit)
    local unitFrame = plate.UnitFrame
    local softTarget = IsAccessible(unitFrame) and unitFrame.SoftTargetFrame
    local icon = IsAccessible(softTarget) and softTarget.Icon
    if IsAccessible(icon) and IsKnownTrue(TryRead(icon.IsShown, icon)) then
        local kind = ReadCursorKind(icon)
        if kind then
            return kind
        end
    end
    return GetUnitCursorKind(unit)
end

local function ClearGlow()
    if activePlate then
        if enabled and inWorld and activeGUID and activeInRange and gatheringChimes[activeKind] then
            lostGUID, lostAt = activeGUID, GetTime()
        end
        activePlate, activeKind, activeInRange, activeGUID = nil, nil, nil, nil
        StopFlash()
        pulse:Stop()
        glow:Hide()
        glow:ClearAllPoints()
        glow:SetParent(UIParent)
    end
end

local function UpdateGatheringChime(plate, kind, guid)
    if not gatheringChimes[kind] then
        return
    end

    local now = GetTime()
    local encounter = guid and chimeEncounters[guid]
    local function CanReuse(previous)
        return previous and previous.kind == kind
            and now - previous.lastSeen < (previous.guid and identityDropoutGrace or anonymousGrace)
            and (not guid or not previous.guid or guid == previous.guid)
            and (not plate or not previous.plate or plate == previous.plate)
    end
    -- Keep the encounter when a plate or readable identity appears later.
    -- Prefer the current detection to an old record on a recycled plate.
    if not encounter then
        if CanReuse(recentChimeEncounter) then
            encounter = recentChimeEncounter
        elseif plate and CanReuse(chimeEncounters[plate]) then
            encounter = chimeEncounters[plate]
        end
    end

    if not encounter or now - encounter.lastSeen >= encounterGrace then
        for key, previous in pairs(chimeEncounters) do
            if now - previous.lastSeen >= encounterGrace then
                chimeEncounters[key] = nil
            end
        end
        encounter = { kind = kind }
    end
    encounter.lastSeen = now
    if plate then
        encounter.plate = plate
        chimeEncounters[plate] = encounter
    end
    if guid then
        encounter.guid = guid
        chimeEncounters[guid] = encounter
    end
    recentChimeEncounter = encounter

    -- Combat delays the current cue. Nothing is queued for targets we lose.
    if not encounter.chimed and not InCombatLockdown() then
        encounter.chimed = true
        local volume = addon.GetAlertVolume()
        if volume > 0 then
            PlayGatheringSound(kind, volume)
        end
    end
end

local function ShowGlow(plate, kind, guid)
    local texture = addon.GetIconTexture(kind)
    if not texture then
        ClearGlow()
        return false
    end
    -- Scale the common parent so the icon, halo and in-range flash stay matched.
    -- Refresh this before the same-target fast path for immediate slider updates.
    glow:SetScale(addon.GetMarkerScale())
    center:SetTexture(texture)
    -- A plate can move to another target and a target can move to another plate.
    -- Fall back to the plate only when we cannot compare both identities.
    local sameTarget = kind == activeKind and plate == activePlate
    if guid and activeGUID then
        sameTarget = kind == activeKind and guid == activeGUID
    end
    if sameTarget and plate == activePlate then
        activeGUID = guid or activeGUID
        return true
    end
    if not sameTarget then
        activeInRange = nil
        if guid and guid == lostGUID and GetTime() - lostAt < anonymousGrace then
            activeInRange = true
            halo:SetAlpha(0.9)
        end
    end
    lostGUID = nil
    activePlate, activeKind, activeGUID = plate, kind, guid
    local style = glowStyles[kind]
    if halo.SetVertexColor then
        halo:SetVertexColor(style.color[1], style.color[2], style.color[3])
    end
    glow:SetParent(plate)
    glow:ClearAllPoints()
    glow:SetPoint("CENTER", plate, "BOTTOM", 0, style.offset)
    glow:Show()
    return true
end

function addon.RefreshGlow()
    if not enabled or not inWorld then
        return
    end

    local alpha = addon.db and addon.db.combatFade and InCombatLockdown() and 0.35 or 1
    if alpha ~= lastAlpha then glow:SetAlpha(alpha); lastAlpha = alpha end
    local corpse = addon.HasProfession("skinning") and IsCorpse(interactUnit) == true
    UpdateCorpsePlate(corpse)

    -- The unit cursor can identify a node before its world nameplate exists.
    local gameObject = IsKnownTrue(TryRead(UnitIsGameObject, interactUnit))
    local kind = gameObject and GetUnitCursorKind(interactUnit) or nil
    local plate, unit = GetInteractPlate()
    unit = unit or interactUnit
    local guid = corpse and plate and ReadGUID(unit) or nil
    if plate then
        gameObject = gameObject or IsKnownTrue(TryRead(UnitIsGameObject, unit))
        kind = kind or GetKind(plate, unit)
        if corpse and kind ~= "skinning" and HasSkinnableTooltip(unit, guid) then
            kind = "skinning"
        end
    end
    if not addon.HasProfession(kind) then
        kind = nil
    end
    local gatheringObject = gameObject and (kind == "herb" or kind == "ore")
    if gatheringObject then
        -- Use the same identity for the flash and chime, including before a
        -- plate appears. Either unit token may be unavailable on its own.
        guid = ReadGUID(interactUnit)
        if not guid and unit ~= interactUnit then guid = ReadGUID(unit) end
        UpdateGatheringChime(plate, kind, guid)
    end
    if plate and ((kind == "skinning" and corpse) or gatheringObject) then
        if ShowGlow(plate, kind, guid) then
            UpdateGlowRange(interactUnit)
        end
        return
    end

    if gatheringObject and not plate then
        local range = TryRead(UnitIsInInteractRange, interactUnit)
        if not issecretvalue(range) and range == false then
            activeInRange, lostGUID = nil, nil
        end
    end

    -- Use the selected corpse's own visible nameplate when soft targeting
    -- doesn't supply a gathering marker.
    if addon.HasProfession("skinning") and IsCorpse("target") then
        local targetPlate = GetAccessiblePlate("target")
        local targetGUID = targetPlate and ReadGUID("target")
        -- Classic lacks structured unit tooltips. A skinning cursor is a
        -- positive signal on its own, unlike a generic dead or lootable unit.
        local cursorOnly = not (C_TooltipInfo and C_TooltipInfo.GetUnit)
        if targetPlate and (HasSkinnableTooltip("target", targetGUID)
            or (cursorOnly and GetUnitCursorKind("target") == "skinning")) then
            if ShowGlow(targetPlate, "skinning", targetGUID) then
                UpdateGlowRange("target")
            end
            return
        end
    end
    ClearGlow()
end

local function RetrySettings(force)
    if not next(settingRetries) or not inWorld or InCombatLockdown() then return end
    local now = GetTime()
    for name, retry in pairs(settingRetries) do
        if enabled and name == corpseSetting then
            -- RefreshGlow must recheck the current target before any corpse retry.
            if force then retry.due = now end
        elseif force or now >= retry.due then
            RequestSetting(name, retry.apply)
        end
    end
end

local elapsed = 0
local function OnUpdate(_, delta)
    elapsed = elapsed + delta
    if elapsed < refreshInterval then return end
    elapsed = 0
    RetrySettings(false)
    if enabled then
        addon.RefreshGlow()
    elseif not next(settingRetries) then
        events:SetScript("OnUpdate", nil)
    end
end

local setupPending
local function Configure()
    -- A toggle supersedes any pending writes in the opposite direction.
    settingRetries = {}
    corpsePlateWanted = nil
    setupPending = InCombatLockdown()
    if not setupPending and enabled then
        -- Ask for earlier detection and WoW's widest targeting angle. The client still
        -- decides how far away each object can be picked as an interact target.
        RequestSetting(rangeSetting, true)
        RequestSetting(objectRangeSetting, true)
        RequestSetting(inRangeSetting, true)
        RequestSetting(arcSetting, true)
        RequestSetting(interactSetting, true)
        RequestSetting(objectSetting, true)
    elseif not setupPending then
        RestoreSettings()
    end
    elapsed = 0
    events:SetScript("OnUpdate", (enabled or next(settingRetries)) and OnUpdate or nil)
end

function addon.SetGlowEnabled(value)
    value = value == true
    if enabled == value then
        return
    end
    enabled = value
    if not enabled then lostGUID = nil end
    if enabled then
        manualSettings = {}
    end
    Configure()

    if enabled then
        addon.RefreshGlow()
    else
        chimeEncounters = {}
        recentChimeEncounter = nil
        ClearGlow()
    end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LEAVING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event, name, value)
    if event == "CVAR_UPDATE" then
        ObserveSetting(name, value)
    elseif event == "PLAYER_LOGOUT" then
        if enabled ~= nil and not InCombatLockdown() then
            RestoreSettings()
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        inWorld = false
        chimeEncounters = {}
        recentChimeEncounter = nil
        ClearGlow()
        lostGUID = nil
        UpdateCorpsePlate(false)
    elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        if event == "PLAYER_ENTERING_WORLD" then inWorld = true end
        if setupPending then
            Configure()
        else
            RetrySettings(true)
        end
        addon.RefreshGlow()
    elseif activeKind == "skinning" or activeGUID then
        -- A soft target update may leave the same gathering node or selected
        -- corpse in range. Resolve the marker before resetting its flash.
        addon.RefreshGlow()
    else
        ClearGlow()
        if enabled and inWorld then
            UpdateCorpsePlate(addon.HasProfession("skinning") and IsCorpse(interactUnit) == true)
        end
    end
end)
