local addonName, addon = ...

local textureDirectory = "Interface\\AddOns\\" .. addonName .. "\\"

addon.IconSettings = {
    {
        kind = "herb", key = "herbIcon", label = "Herb icon",
        tooltip = "Choose the icon used for herb markers and saved minimap pins. None hides only the world marker; minimap pins use the GatherGlow leaf and follow Show minimap pins. Herb sounds still use Alert volume.",
        options = {
            { id = "default", label = "GatherGlow leaf", texture = textureDirectory .. "HerbLeaf.tga" },
            { id = "profession", label = "Herbalism", texture = 136246 },
            { id = "resource", label = "Herb", texture = 134187 },
            { id = "sunbloom", label = "Sunbloom", texture = textureDirectory .. "HerbSunbloom.tga" },
            { id = "sprout", label = "Twin sprout", texture = textureDirectory .. "HerbSprout.tga" },
            { id = "lotus", label = "Violet lotus", texture = textureDirectory .. "HerbLotus.tga" },
            { id = "none", label = "None" },
        },
    },
    {
        kind = "ore", key = "oreIcon", label = "Ore icon",
        tooltip = "Choose the icon used for mining markers and saved minimap pins. None hides only the world marker; minimap pins use the GatherGlow crystal and follow Show minimap pins. Ore sounds still use Alert volume.",
        options = {
            { id = "default", label = "GatherGlow crystal", texture = textureDirectory .. "OreCrystal.tga" },
            { id = "profession", label = "Mining", texture = 136248 },
            { id = "resource", label = "Copper ore", texture = 134566 },
            { id = "ruby", label = "Ruby", texture = textureDirectory .. "OreRuby.tga" },
            { id = "gold", label = "Gold nugget", texture = textureDirectory .. "OreGold.tga" },
            { id = "amethyst", label = "Amethyst cluster", texture = textureDirectory .. "OreAmethyst.tga" },
            { id = "none", label = "None" },
        },
    },
    {
        kind = "skinning", key = "skinningIcon", label = "Skinning icon",
        tooltip = "Choose the icon used for skinnable corpse markers. None hides GatherGlow's marker and glow. Skinning stays silent.",
        options = {
            { id = "default", label = "GatherGlow hide", texture = textureDirectory .. "SkinningHide.tga" },
            { id = "profession", label = "Skinning", texture = 134366 },
            { id = "resource", label = "Leather scraps", texture = 134250 },
            { id = "paw", label = "Paw print", texture = textureDirectory .. "SkinningPaw.tga" },
            { id = "claw", label = "Claw marks", texture = textureDirectory .. "SkinningClaw.tga" },
            { id = "fang", label = "Ivory fang", texture = textureDirectory .. "SkinningFang.tga" },
            { id = "none", label = "None" },
        },
    },
    {
        kind = "fishing", key = "fishingIcon", label = "Fishing icon",
        tooltip = "Choose the icon used for fishing pins on the minimap. None hides GatherGlow's saved fishing pins.",
        options = {
            { id = "default", label = "GatherGlow fish", texture = textureDirectory .. "FishingPoolFish.tga" },
            { id = "profession", label = "Fishing", texture = 136245 },
            { id = "resource", label = "Fish", texture = 133888 },
            { id = "bobber", label = "Bobber", texture = textureDirectory .. "FishingBobber.tga" },
            { id = "wave", label = "Wave", texture = textureDirectory .. "FishingWave.tga" },
            { id = "goldfish", label = "Goldfish", texture = textureDirectory .. "FishingGoldfish.tga" },
            { id = "none", label = "None" },
        },
    },
}

local settingsByKind = {}
for _, definition in ipairs(addon.IconSettings) do
    definition.byID = {}
    for _, option in ipairs(definition.options) do
        definition.byID[option.id] = option
    end
    settingsByKind[definition.kind] = definition
end

function addon.GetIconTexture(kind)
    local definition = settingsByKind[kind]
    if not definition then
        return
    end
    local choice = addon.db and definition.byID[addon.db[definition.key]]
    return (choice or definition.byID.default).texture
end

function addon.GetMinimapIconTexture(kind)
    if kind ~= "herb" and kind ~= "ore" and kind ~= "fishing" then
        return
    end
    local texture = addon.GetIconTexture(kind)
    if not texture and (kind == "herb" or kind == "ore") then
        return settingsByKind[kind].byID.default.texture
    end
    return texture
end
