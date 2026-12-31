local addonName, addon = ...
local issecretvalue = issecretvalue or function() return false end

local settingsLayout
local loggedIn = false
local professionSkills = { herb = 182, ore = 186, skinning = 393, fishing = 356 }
local skillKinds = {}
for kind, id in pairs(professionSkills) do skillKinds[id] = kind end
-- Era and Anniversary have skill headers that can be collapsed. Check the
-- character's learned spells without opening headers or changing tracking.
local classicSpells = {
    herb = { 2383, 2366, 2368, 3570, 11993, 28695, 50300 },
    ore = { 2580, 2575, 2576, 3564, 10248, 29354, 50310 },
    skinning = { 8613, 8617, 8618, 10768, 32678, 50305 },
    fishing = { 7620, 7731, 7732, 18248, 33095, 51294 },
}
local learnedProfessions = {}
local defaultAlertVolume = 100
local defaultMarkerSize = 100

function addon.GetAlertVolume()
    if addon.HasAlertVolume == false and addon.db and type(addon.db.gatheringSounds) == "boolean" then
        return addon.db.gatheringSounds and 100 or 0
    end
    local volume = addon.db and addon.db.alertVolume
    if issecretvalue(volume) or type(volume) ~= "number" or volume ~= volume
        or volume == math.huge or volume == -math.huge then
        return defaultAlertVolume
    end
    return math.floor(math.max(0, math.min(100, volume)) + 0.5)
end

local function GetMarkerSize()
    local size = addon.db and addon.db.markerSize
    if issecretvalue(size) or type(size) ~= "number" or size ~= size
        or size == math.huge or size == -math.huge then
        return defaultMarkerSize
    end
    return math.floor(math.max(75, math.min(175, size)) + 0.5)
end

function addon.GetMarkerScale()
    return GetMarkerSize() / 100
end

local function PositiveNumber(value)
    return not issecretvalue(value) and type(value) == "number" and value > 0 and value < math.huge
end

local function ReadProfessionBook()
    -- Slots are sparse. A character can know Fishing without any primary skills.
    local slots = { GetProfessions() }
    for slot = 1, 6 do
        local index = slots[slot]
        if PositiveNumber(index) then
            local _, _, rank, _, _, _, id = GetProfessionInfo(index)
            if PositiveNumber(id) and PositiveNumber(rank) then
                local kind = skillKinds[id]
                -- An expansion-specific skill line can belong to a gathering profession.
                if not kind and C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID then
                    local info = C_TradeSkillUI.GetProfessionInfoBySkillLineID(id)
                    if not issecretvalue(info) and type(info) == "table" and PositiveNumber(info.parentProfessionID) then
                        kind = skillKinds[info.parentProfessionID]
                    end
                end
                if kind then learnedProfessions[kind] = true end
            end
        end
    end
end

local function ReadClassicSkills()
    -- Read localized skill names in visible rows. Never expand the player's
    -- skill headers. The spell book also works when a header is closed.
    if GetNumSkillLines and GetSkillLineInfo and C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
        local byName = {}
        for kind, id in pairs(professionSkills) do
            local name = C_TradeSkillUI.GetTradeSkillDisplayName(id)
            if not issecretvalue(name) and type(name) == "string" and name ~= "" then
                byName[name] = kind
            end
        end
        local count = GetNumSkillLines()
        if PositiveNumber(count) then
            for index = 1, count do
                local name, header, _, rank = GetSkillLineInfo(index)
                if not issecretvalue(header) and not header and not issecretvalue(name)
                    and byName[name] and PositiveNumber(rank) then
                    learnedProfessions[byName[name]] = true
                end
            end
        end
    end
    local known = C_SpellBook and (C_SpellBook.IsSpellKnownOrInSpellBook or C_SpellBook.IsSpellKnown)
        or IsPlayerSpell or IsSpellKnown
    if not known then return end
    for kind, spells in pairs(classicSpells) do
        for _, id in ipairs(spells) do
            local result = known(id)
            if not issecretvalue(result) and result == true then
                learnedProfessions[kind] = true
                break
            end
        end
    end
end

local function RefreshProfessions()
    local skillByID = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
    for kind, id in pairs(professionSkills) do
        local info = skillByID and skillByID(id)
        learnedProfessions[kind] = not issecretvalue(info) and type(info) == "table" and PositiveNumber(info.rank)
    end
    if GetProfessions and GetProfessionInfo then
        ReadProfessionBook()
    end
    if not skillByID and (not GetProfessions or not GetProfessionInfo
        or (WOW_PROJECT_ID and (WOW_PROJECT_ID == WOW_PROJECT_CLASSIC
            or WOW_PROJECT_ID == WOW_PROJECT_BURNING_CRUSADE_CLASSIC))) then
        ReadClassicSkills()
    end
end

function addon.HasProfession(kind)
    return learnedProfessions[kind] == true and (not addon.db or addon.db[kind .. "Enabled"] ~= false)
end

local function RefreshSettings()
    if settingsLayout and SettingsPanel and SettingsPanel.GetCurrentLayout and SettingsInbound
        and SettingsInbound.RepairDisplay and SettingsPanel:GetCurrentLayout() == settingsLayout then
        SettingsInbound.RepairDisplay()
    end
end

local function ApplyMinimap(enabled)
    local hasPins = addon.HasProfession("herb") or addon.HasProfession("ore")
        or addon.HasProfession("fishing")
    addon.SetFishingEnabled(enabled and addon.db.showMinimapPins and hasPins)
    addon.RefreshFishing()
end

local function ApplyEnabled(enabled)
    RefreshProfessions()
    local gathering = addon.HasProfession("herb") or addon.HasProfession("ore")
        or addon.HasProfession("skinning")
    addon.SetGlowEnabled(enabled and gathering)
    addon.SetSpotRecordingEnabled(enabled and (addon.HasProfession("herb") or addon.HasProfession("ore")))
    ApplyMinimap(enabled)
    addon.SetBlizzardIconsHidden(enabled and addon.HasNativeIcons ~= false and addon.db.hideBlizzardIcons)
    addon.RefreshGlow()
    RefreshSettings()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, argument)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        loggedIn = true
        ApplyEnabled(addon.db.enabled)
        return
    end

    if event == "PLAYER_ENTERING_WORLD" or event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" then
        if loggedIn then
            ApplyEnabled(addon.db.enabled)
        else
            RefreshProfessions()
        end
        return
    end

    if argument ~= addonName then
        return
    end

    self:UnregisterEvent("ADDON_LOADED")
    if type(GatherGlowDB) ~= "table" then
        GatherGlowDB = {}
    end
    if type(GatherGlowDB.enabled) ~= "boolean" then
        GatherGlowDB.enabled = true
    end
    if type(GatherGlowDB.hideBlizzardIcons) ~= "boolean" then
        GatherGlowDB.hideBlizzardIcons = false
    end
    if type(GatherGlowDB.showMinimapPins) ~= "boolean" then
        GatherGlowDB.showMinimapPins = true
    end
    addon.db = GatherGlowDB
    if addon.HasAlertVolume == false then
        addon.db.gatheringSounds = addon.GetAlertVolume() > 0
    else
        addon.db.alertVolume = addon.GetAlertVolume()
    end
    addon.db.markerSize = GetMarkerSize()
    local size = addon.db.pinSize
    if type(size) ~= "number" or size ~= size or size < 8 or size > 28 then size = 14 end
    addon.db.pinSize = math.floor(size + 0.5)
    if type(addon.db.combatFade) ~= "boolean" then addon.db.combatFade = false end
    RefreshProfessions()
    for _, definition in ipairs(addon.IconSettings) do
        local key = definition.kind .. "Enabled"
        if type(addon.db[key]) ~= "boolean" then addon.db[key] = true end
        if not definition.byID[addon.db[definition.key]] then
            addon.db[definition.key] = "default"
        end
    end

    local category, layout = Settings.RegisterVerticalLayoutCategory("GatherGlow")
    settingsLayout = layout
    local setting = Settings.RegisterAddOnSetting(
        category, "GATHERGLOW_ENABLED", "enabled", addon.db,
        Settings.VarType.Boolean, "Enable GatherGlow", true
    )
    setting:SetValueChangedCallback(function(_, enabled)
        ApplyEnabled(enabled)
    end)
    local enableInitializer = Settings.CreateCheckbox(category, setting,
        "Show markers and sounds for learned professions. Fishing pins need Fishing; skinning needs Enemy Unit Nameplate enabled.")
    local minimapSetting = Settings.RegisterAddOnSetting(
        category, "GATHERGLOW_MINIMAP_PINS", "showMinimapPins", addon.db,
        Settings.VarType.Boolean, "Show minimap pins", true
    )
    minimapSetting:SetValueChangedCallback(function()
        ApplyMinimap(addon.db.enabled)
    end)
    local minimapInitializer = Settings.CreateCheckbox(category, minimapSetting,
        "Show known herb, ore and fishing spots for your learned professions. Spots may be empty. Hover over an herb or ore pin to see when you last gathered there. GatherGlow keeps recording gathers while pins are hidden.")
    minimapInitializer:SetParentInitializer(enableInitializer, function()
        return addon.db.enabled
    end)
    if addon.HasNativeIcons ~= false then
        local nativeIconSetting = Settings.RegisterAddOnSetting(
            category, "GATHERGLOW_HIDE_BLIZZARD_ICONS", "hideBlizzardIcons", addon.db,
            Settings.VarType.Boolean, "Hide WoW interaction icons", false
        )
        nativeIconSetting:SetValueChangedCallback(function(_, hide)
            addon.SetBlizzardIconsHidden(addon.db.enabled and hide)
        end)
        local nativeIconInitializer = Settings.CreateCheckbox(category, nativeIconSetting,
            "Hide WoW's Interact Key icons for NPCs, vendors, furniture, corpses, herbs and ore while GatherGlow is enabled. GatherGlow's markers and sounds are unaffected. Your previous WoW setting is restored when this option or GatherGlow is turned off. Changes wait until combat ends. Move away and back if an existing icon remains visible.")
        nativeIconInitializer:SetParentInitializer(enableInitializer, function()
            return addon.db.enabled
        end)
    end
    local volumeInitializer
    if addon.HasAlertVolume == false then
        local sounds = Settings.RegisterAddOnSetting(
            category, "GATHERGLOW_SOUNDS", "gatheringSounds", addon.db,
            Settings.VarType.Boolean, "Gathering sounds", true
        )
        volumeInitializer = Settings.CreateCheckbox(category, sounds,
            "Play herb and ore alerts at the game's sound effects volume. Skinning stays silent.")
    else
        local volumeSetting = Settings.RegisterAddOnSetting(
            category, "GATHERGLOW_ALERT_VOLUME", "alertVolume", addon.db,
            Settings.VarType.Number, "Alert volume", defaultAlertVolume
        )
        local volumeOptions = Settings.CreateSliderOptions(0, 100, 5)
        volumeOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
            return string.format("%d%%", value)
        end)
        volumeInitializer = Settings.CreateSlider(category, volumeSetting, volumeOptions,
            "Volume of herb and ore alerts. Set to 0% to mute alerts while keeping the markers. Skinning stays silent.")
    end
    volumeInitializer:SetParentInitializer(enableInitializer, function()
        return addon.db.enabled
    end)
    local sizeSetting = Settings.RegisterAddOnSetting(
        category, "GATHERGLOW_MARKER_SIZE", "markerSize", addon.db,
        Settings.VarType.Number, "Marker size", defaultMarkerSize
    )
    sizeSetting:SetValueChangedCallback(function()
        addon.RefreshGlow()
    end)
    local sizeOptions = Settings.CreateSliderOptions(75, 175, 5)
    sizeOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%d%%", value)
    end)
    local sizeTooltip = addon.HasRangeFlash == false
        and "Size of herb, ore and skinning markers and their glow. Fishing pins keep their usual size."
        or "Size of herb, ore and skinning markers, including their glow and range flash. Fishing pins keep their usual size."
    local sizeInitializer = Settings.CreateSlider(category, sizeSetting, sizeOptions, sizeTooltip)
    sizeInitializer:SetParentInitializer(enableInitializer, function()
        return addon.db.enabled
    end)
    for _, definition in ipairs(addon.IconSettings) do
        local iconSetting = Settings.RegisterAddOnSetting(
            category, "GATHERGLOW_" .. definition.kind:upper() .. "_ICON", definition.key,
            addon.db, Settings.VarType.String, definition.label, "default"
        )
        iconSetting:SetValueChangedCallback(function()
            addon.RefreshGlow()
            addon.RefreshFishing()
        end)
        local function GetOptions()
            local options = Settings.CreateControlTextContainer()
            for _, option in ipairs(definition.options) do
                local label = option.label
                if option.texture then
                    label = "|T" .. option.texture .. ":16:16|t " .. label
                end
                options:Add(option.id, label)
            end
            return options:GetData()
        end
        local tooltip = definition.tooltip
        if addon.HasAlertVolume == false then
            tooltip = tooltip:gsub("Alert volume", "Gathering sounds")
        end
        local initializer = Settings.CreateDropdown(category, iconSetting, GetOptions, tooltip)
        initializer:SetParentInitializer(enableInitializer, function()
            return addon.db.enabled
        end)
    end
    -- Blizzard's global Options search calls section-header visibility directly.
    -- Keep this note static so searching never enters an addon-owned predicate.
    local function option(key, label, default, description, callback)
        local entry = Settings.RegisterAddOnSetting(category, "GATHERGLOW_" .. key:upper(),
            key, addon.db, Settings.VarType.Boolean, label, default)
        entry:SetValueChangedCallback(callback)
        Settings.CreateCheckbox(category, entry, description):SetParentInitializer(enableInitializer, function()
            return addon.db.enabled
        end)
    end
    for _, pair in ipairs({{"herb","Herbalism"}, {"ore","Mining"}, {"skinning","Skinning"}, {"fishing","Fishing"}}) do
        option(pair[1] .. "Enabled", pair[2], true,
            "Enable GatherGlow for this profession when learned. Turning it off preserves saved spots.",
            function() ApplyEnabled(addon.db.enabled) end)
    end
    option("combatFade", "Dim markers in combat", false,
        "Reduce world marker brightness during combat. Minimap pins stay unchanged.", function() addon.RefreshGlow() end)
    local pinSetting = Settings.RegisterAddOnSetting(category, "GATHERGLOW_PIN_SIZE", "pinSize",
        addon.db, Settings.VarType.Number, "Minimap pin size", 14)
    pinSetting:SetValueChangedCallback(function() addon.RefreshFishing() end)
    local pinOptions = Settings.CreateSliderOptions(8, 28, 1)
    pinOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value) return tostring(value) end)
    Settings.CreateSlider(category, pinSetting, pinOptions, "Size of saved herb, ore and fishing pins."):SetParentInitializer(minimapInitializer, function()
        return addon.db.enabled and addon.db.showMinimapPins
    end)
    if CreateSettingsButtonInitializer and StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs.GATHERGLOW_CLEAR_SPOTS = {
            text = "Clear all GatherGlow herb and ore locations, times and counts for all characters on this account and client? Fishing spots and settings will stay. This cannot be undone.",
            button1 = "Clear locations", button2 = CANCEL, timeout = 0, whileDead = true, hideOnEscape = true,
            OnAccept = function() addon.ClearGatherSpots() end,
        }
        layout:AddInitializer(CreateSettingsButtonInitializer("Saved locations", "Clear locations",
            function() StaticPopup_Show("GATHERGLOW_CLEAR_SPOTS") end,
            "Remove saved herbs and ore for this account and client.", true))
    end
    local skinningHelp = CreateSettingsListSectionHeaderInitializer(
        "Skinning setup",
        "For characters with Skinning, enable Enemy Unit Nameplate under Esc > Options > Gameplay > Nameplates so WoW can show corpse markers."
    )
    layout:AddInitializer(skinningHelp)
    Settings.RegisterAddOnCategory(category)

    self:RegisterEvent("PLAYER_LOGIN")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("SKILL_LINES_CHANGED")
    self:RegisterEvent("SPELLS_CHANGED")
end)
