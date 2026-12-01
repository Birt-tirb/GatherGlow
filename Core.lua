local addonName, addon = ...

local settingsLayout
local loggedIn = false
local professionSkills = { herb = 182, ore = 186, skinning = 393, fishing = 356 }
local learnedProfessions = {}
local defaultAlertVolume = 100

function addon.GetAlertVolume()
    local volume = addon.db and addon.db.alertVolume
    if issecretvalue(volume) or type(volume) ~= "number" or volume ~= volume
        or volume == math.huge or volume == -math.huge then
        return defaultAlertVolume
    end
    return math.floor(math.max(0, math.min(100, volume)) + 0.5)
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

local function ApplyEnabled(enabled)
    RefreshProfessions()
    local gathering = addon.HasProfession("herb") or addon.HasProfession("ore")
        or addon.HasProfession("skinning")
    addon.SetGlowEnabled(enabled and gathering)
    addon.SetFishingEnabled(enabled and addon.HasProfession("fishing"))
    addon.RefreshGlow()
    RefreshSettings()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, argument)
    if event == "CVAR_UPDATE" then
        if argument:lower() == "nameplateshowenemies" then
            RefreshSettings()
        end
        return
    end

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
    addon.db = GatherGlowDB
    addon.db.alertVolume = addon.GetAlertVolume()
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
    for _, definition in ipairs(addon.IconSettings) do
        local iconSetting = Settings.RegisterAddOnSetting(
            category, "GATHERGLOW_" .. definition.kind:upper() .. "_ICON", definition.key,
            addon.db, Settings.VarType.String, definition.label, "default"
        )
        iconSetting:SetValueChangedCallback(function()
            addon.RefreshGlow()
        end)
        local function GetOptions()
            local options = Settings.CreateControlTextContainer()
            for _, option in ipairs(definition.options) do
                options:Add(option.id, "|T" .. option.texture .. ":16:16|t " .. option.label)
            end
            return options:GetData()
        end
        local initializer = Settings.CreateDropdown(category, iconSetting, GetOptions, definition.tooltip)
        initializer:SetParentInitializer(enableInitializer, function()
            return addon.db.enabled
        end)
    end
    local warning = CreateSettingsListSectionHeaderInitializer(
        "|cffffd100Skinning markers need Enemy Unit Nameplate|r",
        "Enable Enemy Unit Nameplate under Esc > Options > Gameplay > Nameplates so WoW can show corpse markers."
    )
    warning:AddShownPredicate(function()
        return addon.db.enabled and addon.HasProfession("skinning")
            and C_CVar.GetCVarBool("nameplateShowEnemies") == false
    end)
    layout:AddInitializer(warning)
    Settings.RegisterAddOnCategory(category)

    self:RegisterEvent("CVAR_UPDATE")
    self:RegisterEvent("PLAYER_LOGIN")
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("SKILL_LINES_CHANGED")
    self:RegisterEvent("SPELLS_CHANGED")
end)
