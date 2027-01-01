-- Run from the repository root with Lua 5.1: lua tests/gathering.lua
-- This file is not loaded by WoW.
local frames, animations, sounds = {}, {}, {}
local ui = {}
ui.__index = ui
local function widget() return setmetatable({}, ui) end
for _, method in ipairs({
    "RegisterEvent", "Hide", "Show", "EnableMouse", "SetSize", "SetAllPoints",
    "SetTexture", "SetBlendMode", "SetPoint", "SetAlpha", "SetLooping", "SetFromAlpha",
    "SetToAlpha", "SetDuration", "SetSmoothing", "SetScale", "SetVertexColor",
    "Stop", "ClearAllPoints",
}) do ui[method] = function() end end
function CreateFrame()
    frames[#frames + 1] = widget()
    return frames[#frames]
end
ui.CreateTexture, ui.CreateAnimation = widget, widget
function ui:CreateAnimationGroup()
    local group = widget()
    group.plays = 0
    animations[#animations + 1] = group
    return group
end
function ui:Play() self.plays = self.plays + 1 end
function ui:SetParent(parent) self.parent = parent end
function ui:SetScript(event, callback) self[event] = callback end

local plate, cursor, node, restricted, inRange, combat
local secret = {}
function issecretvalue(value) return value == secret end
function GetTime() return 100 end
function InCombatLockdown() return combat end
function UnitIsInInteractRange() return inRange end
function UnitGUID(unit) return unit == restricted and secret or node end
function UnitIsGameObject() return node ~= nil end
function UnitIsUnit(unit, other) return unit == "nameplate1" and other == "softinteract" end
function SetUnitCursorTexture(texture)
    texture.GetAtlas = function() return cursor end
    return true
end
C_NamePlate = { GetNamePlates = function() return {plate} end }
C_Sound = { PlaySoundWithOptions = function(options) sounds[#sounds + 1] = options.soundKitID end }
local addon = {
    HasProfession = function(kind) return kind == "herb" or kind == "ore" end,
    GetAlertVolume = function() return 50 end,
    GetIconTexture = function(kind) return kind end,
    GetMarkerScale = function() return 1 end,
}
assert(loadfile("Glow.lua"))("GatherGlow", addon)
addon.db = {combatFade=true}
function ui:SetAlpha(value) self.alpha = value end
local events, glow, flash = frames[1], frames[2], animations[2]
for _, case in ipairs({{"GatherHerbs", 316447}, {"Mine", 316528}}) do
    local flashes, cues = flash.plays, #sounds
    local function check(expectedFlashes, expectedCues)
        addon.RefreshGlow()
        assert(glow.parent == plate, "marker is on the wrong plate")
        assert(flash.plays == flashes + expectedFlashes, "wrong number of flashes for " .. cursor)
        assert(#sounds == cues + expectedCues and sounds[#sounds] == case[2], "wrong cue for " .. cursor)
    end
    plate, cursor, node = {unitToken = "nameplate1"}, case[1], "A"
    inRange, combat, restricted = true, false, nil
    addon.SetGlowEnabled(true)
    check(1, 1)
    node = "B"
    check(2, 2) -- same plate, different node
    plate = {unitToken = "nameplate1"}
    check(2, 2) -- new plate, same node
    restricted = "softinteract"
    events:OnEvent("PLAYER_SOFT_INTERACT_CHANGED")
    check(2, 2)
    restricted, node = "nameplate1", "C"
    check(3, 3)
    inRange = nil
    check(3, 3)
    inRange = true
    check(3, 3)
    inRange = false
    check(3, 3)
    inRange = true
    check(4, 3)
    combat, node = true, "D"
    check(5, 3)
    assert(glow.alpha == 0.35)
    combat = false
    events:OnEvent("PLAYER_REGEN_ENABLED")
    check(5, 4)
    assert(glow.alpha == 1)
    addon.SetGlowEnabled(false)
end
local clock = 200
function GetTime() return clock end
plate, cursor, node, combat = {unitToken="nameplate1"}, "GatherHerbs", "A", false
addon.SetGlowEnabled(true)
local plays = flash.plays
plate = nil
addon.RefreshGlow()
plate = {unitToken="nameplate1"}
addon.RefreshGlow()
assert(flash.plays == plays, "brief plate loss replayed the flash")
addon.SetGlowEnabled(false)
function UnitGUID() return secret end
addon.SetGlowEnabled(true)
local cues = #sounds
node = nil
addon.RefreshGlow()
clock, node = 202, "B"
addon.RefreshGlow()
assert(#sounds == cues+1, "anonymous node inherited a long cooldown")
print("PASS gathering flashes and sounds")
