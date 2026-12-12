local addonName, addon = ...

local settingsLayout
local loggedIn = false
local professionSkills = { herb = 182, ore = 186, skinning = 393, fishing = 356 }
local learnedProfessions = {}
local defaultAlertVolume = 100
local defaultMarkerSize = 100

function addon.GetAlertVolume()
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

local function RefreshProfessions()
    for kind, skillID in pairs(professionSkills) do
        local info
        if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
            info = C_SkillInfo.GetSkillLineInfoByID(skillID)
        end
        local rank
        if not issecretvalue(info) and type(info) == "table" then
            rank = info.rank
        end
        learnedProfessions[kind] = not issecretvalue(rank) and type(rank) == "number" and rank > 0
    end
end

function addon.HasProfession(kind)
    return learnedProfessions[kind] == true
end

local function RefreshSettings()
    if settingsLayout and SettingsPanel:GetCurrentLayout() == settingsLayout then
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
    addon.SetBlizzardIconsHidden(enabled and addon.db.hideBlizzardIcons)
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
    addon.db.alertVolume = addon.GetAlertVolume()
    addon.db.markerSize = GetMarkerSize()
    RefreshProfessions()
    for _, definition in ipairs(addon.IconSettings) do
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
        "Show known herb, ore and fishing spots for your learned professions. Spots may be empty. Turning pins off still lets GatherGlow save new herb and ore spots while it is enabled.")
    minimapInitializer:SetParentInitializer(enableInitializer, function()
        return addon.db.enabled
    end)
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
    local volumeSetting = Settings.RegisterAddOnSetting(
        category, "GATHERGLOW_ALERT_VOLUME", "alertVolume", addon.db,
        Settings.VarType.Number, "Alert volume", defaultAlertVolume
    )
    local volumeOptions = Settings.CreateSliderOptions(0, 100, 5)
    volumeOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%d%%", value)
    end)
    local volumeInitializer = Settings.CreateSlider(category, volumeSetting, volumeOptions,
        "Volume of herb and ore alerts. Set to 0% to mute alerts while keeping the markers. Skinning stays silent.")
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
    local sizeInitializer = Settings.CreateSlider(category, sizeSetting, sizeOptions,
        "Size of herb, ore and skinning markers, including their glow and range flash. Fishing pins keep their usual size.")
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
        local initializer = Settings.CreateDropdown(category, iconSetting, GetOptions, definition.tooltip)
        initializer:SetParentInitializer(enableInitializer, function()
            return addon.db.enabled
        end)
    end
    -- Blizzard's global Options search calls section-header visibility directly.
    -- Keep this note static so searching never enters an addon-owned predicate.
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
