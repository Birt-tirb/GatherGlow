local _, addon = ...

local MERGE_DISTANCE = 10
local MERGE_TENTHS = MERGE_DISTANCE * 10
local MAX_SPOTS = 10000
local MAX_CAST_SECONDS = 30
local LOOT_GRACE_SECONDS = 1
local MAX_COORDINATE = 1000000
local spellKinds = {
    [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb",
    [2575] = "ore", [2576] = "ore", [3564] = "ore", [10248] = "ore",
}
local roots = { herb = 2366, ore = 2575 }
local events, enabled, pending
local cachedDB, saved, byContinent
local empty = {}

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function finite(value)
    return readable(value) and type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

local function integer(value, minimum, maximum)
    return finite(value) and value >= minimum and value <= maximum and value == math.floor(value)
end

local function coordinate(value)
    return finite(value) and math.abs(value) <= MAX_COORDINATE
end

-- First point at or above the limit, or strictly above it for an upper bound.
local function northBound(spots, north, upper)
    local first, last = 1, #spots + 1
    while first < last do
        local middle = math.floor((first + last) / 2)
        local value = spots[middle].north
        if value < north or (upper and value == north) then
            first = middle + 1
        else
            last = middle
        end
    end
    return first
end

local function tenths(value)
    return math.floor(value * 10 + 0.5)
end

-- Saved coordinates are rounded to tenths. Use that same integer grid for
-- distance checks so two rounded points exactly ten yards apart always merge.
local function overlaps(spots, kind, north10, west10, first, last)
    for index = first or 1, last or #spots do
        local other = spots[index]
        if other.kind == kind then
            local dn, dw = tenths(other.north) - north10, tenths(other.west) - west10
            if dn * dn + dw * dw <= MERGE_TENTHS * MERGE_TENTHS then return true end
        end
    end
end

-- During a bulk load check only the nine cells touching a spot, keeping the
-- first saved position. The temporary grid can be released after sorting.
local function loadBucket(grid, continent, kind, north10, west10)
    local rows = grid[continent] or {}
    grid[continent] = rows
    local row = math.floor(north10 / MERGE_TENTHS)
    local column = math.floor(west10 / MERGE_TENTHS)
    for i = row - 1, row + 1 do
        local cells = rows[i]
        if cells then
            for j = column - 1, column + 1 do
                if cells[j] and overlaps(cells[j], kind, north10, west10) then return end
            end
        end
    end
    rows[row] = rows[row] or {}
    rows[row][column] = rows[row][column] or {}
    return rows[row][column]
end

local function addSpot(continent, kind, north, west, grid)
    local north10, west10 = tenths(north), tenths(west)
    local spots = byContinent[continent] or {}
    byContinent[continent] = spots
    local bucket
    if grid then
        bucket = loadBucket(grid, continent, kind, north10, west10)
        if not bucket then return false end
    else
        local first = northBound(spots, (north10 - MERGE_TENTHS) / 10)
        local last = northBound(spots, (north10 + MERGE_TENTHS) / 10, true) - 1
        if overlaps(spots, kind, north10, west10, first, last) then return false end
    end
    local spot = { kind = kind, north = north10 / 10, west = west10 / 10 }
    if bucket then
        bucket[#bucket + 1] = spot
        spots[#spots + 1] = spot
    else
        table.insert(spots, northBound(spots, spot.north), spot)
    end
    saved[#saved + 1] = { continent, kind, spot.north, spot.west }
    return true
end

local function loadSpots()
    local db = addon.db
    if not readable(db) or type(db) ~= "table" then return false end
    if cachedDB == db then return true end
    cachedDB, saved, byContinent = db, {}, {}
    local source = db.gatherSpots
    if readable(source) and type(source) == "table" then
        local grid = {}
        -- The length operator can stop at the first hole in a sparse save.
        -- Check every permitted slot, preserving the original recording order.
        for index = 1, MAX_SPOTS do
            local record = source[index]
            if readable(record) and type(record) == "table" then
                local continent, kind, north, west = record[1], record[2], record[3], record[4]
                if integer(continent, 0, 65535) and readable(kind) and (kind == "herb" or kind == "ore")
                    and coordinate(north) and coordinate(west) then
                    addSpot(continent, kind, north, west, grid)
                end
            end
        end
        for _, spots in pairs(byContinent) do
            table.sort(spots, function(a, b) return a.north < b.north end)
        end
    end
    db.gatherSpots = saved
    return true
end

-- Cached arrays are sorted northward and are read-only to consumers. Recording
-- and visibility have separate switches; hiding pins does not stop learning.
function addon.GetGatherSpots(continent)
    if not integer(continent, 0, 65535) or not loadSpots() then return empty end
    return byContinent[continent] or empty
end

-- Inclusive bounds over the cached array avoid copying points each map tick.
function addon.GetGatherSpotsInRange(continent, minimumNorth, maximumNorth)
    local spots = addon.GetGatherSpots(continent)
    if not finite(minimumNorth) or not finite(maximumNorth) or minimumNorth > maximumNorth then
        return spots, 1, 0
    end
    return spots, northBound(spots, minimumNorth), northBound(spots, maximumNorth, true) - 1
end

local function spellName(spellID)
    if not C_Spell or not C_Spell.GetSpellName then return end
    local name = C_Spell.GetSpellName(spellID)
    if readable(name) and type(name) == "string" and name ~= "" then return name end
end

local function gatherKind(spellID)
    if not integer(spellID, 1, 100000000) then return end
    if spellKinds[spellID] then return spellKinds[spellID] end
    -- Forever's additional profession ranks share the localized root name.
    -- Resolve lazily; unavailable spell data simply skips this attempt.
    local name = spellName(spellID)
    if not name then return end
    for kind, root in pairs(roots) do
        if spellName(root) == name then return kind end
    end
end

local function canRecord(kind)
    local db = addon.db
    return enabled and readable(db) and type(db) == "table"
        and readable(db.enabled) and db.enabled == true
        and addon.HasProfession and addon.HasProfession(kind) == true
end

local function vectorXY(vector)
    if not readable(vector) or not vector then return end
    local kind = type(vector)
    if (kind ~= "table" and kind ~= "userdata") or type(vector.GetXY) ~= "function" then return end
    local x, y = vector:GetXY()
    if finite(x) and finite(y) then return x, y end
end

local function playerPosition()
    if not IsInInstance or not C_Map or not C_Map.GetBestMapForUnit
        or not C_Map.GetPlayerMapPosition or not C_Map.GetWorldPosFromMapPos then return end
    local instance = IsInInstance()
    if not readable(instance) or instance ~= false then return end
    local mapID = C_Map.GetBestMapForUnit("player")
    if not integer(mapID, 1, 1000000) then return end
    local mapPosition = C_Map.GetPlayerMapPosition(mapID, "player")
    local x, y = vectorXY(mapPosition)
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then return end
    local continent, position = C_Map.GetWorldPosFromMapPos(mapID, mapPosition)
    if not integer(continent, 0, 65535) then return end
    local north, west = vectorXY(position)
    if coordinate(north) and coordinate(west) then return continent, north, west end
end

local function now()
    local value = GetTime()
    if finite(value) and value >= 0 then return value end
end

local function nearby(attempt)
    local continent, north, west = playerPosition()
    if continent ~= attempt.continent or not north then return false end
    local dn, dw = north - attempt.north, west - attempt.west
    return dn * dn + dw * dw <= MERGE_DISTANCE * MERGE_DISTANCE
end

local function saveAttempt(attempt)
    if not canRecord(attempt.kind) or not nearby(attempt) or not loadSpots() or #saved >= MAX_SPOTS then return end
    if addSpot(attempt.continent, attempt.kind, attempt.north, attempt.west) then
        if addon.RefreshFishing then addon.RefreshFishing() end
    end
end

local function confirm(attempt, currentTime)
    if not attempt.succeeded or not attempt.looted then return end
    -- An early unrelated window may predate the success by several seconds.
    -- Keep the success eligible for its own loot window.
    if attempt.succeeded - attempt.looted > LOOT_GRACE_SECONDS then
        attempt.looted = nil
        return
    end
    pending = nil
    if math.abs(attempt.succeeded - attempt.looted) <= LOOT_GRACE_SECONDS
        and currentTime - attempt.started <= MAX_CAST_SECONDS then
        saveAttempt(attempt)
    end
end

local function lootCanConfirm(isFromItem)
    if not readable(isFromItem) or isFromItem == true then return false end
    -- Readable sources can rule out unrelated corpse/container loot. Some
    -- clients/autoloot paths omit sources, so absence is not a requirement.
    if not GetLootSourceInfo or not GetNumLootItems then return true end
    local count = GetNumLootItems()
    if not readable(count) then return false end
    if count == nil then return true end
    if not integer(count, 0, 100) then return false end
    for slot = 1, count do
        local sources = { GetLootSourceInfo(slot) }
        for index = 1, #sources, 2 do
            local guid = sources[index]
            if not readable(guid) then return false end
            if guid ~= nil then
                if type(guid) ~= "string" or not guid:match("^GameObject%-") then return false end
            end
        end
    end
    return true
end

local function onEvent(_, event, unit, argument, spellID, sentSpellID)
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        pending = nil
        return
    end
    local currentTime = now()
    if not currentTime then pending = nil; return end
    if pending and currentTime - pending.started > MAX_CAST_SECONDS then pending = nil end
    if event == "LOOT_OPENED" then
        if not pending then return end
        -- LOOT_OPENED's arguments are autoLoot, isFromItem. Support either
        -- event order, but only this in-flight gathering cast may consume it.
        if pending.succeeded and currentTime - pending.succeeded > LOOT_GRACE_SECONDS then
            pending = nil
            return
        end
        if not lootCanConfirm(argument) then return end
        if not nearby(pending) then pending = nil; return end
        pending.looted = currentTime
        confirm(pending, currentTime)
        return
    end
    if not readable(unit) or unit ~= "player" then return end
    if event == "UNIT_SPELLCAST_SENT" then
        pending = nil
        local castGUID = spellID
        local kind = gatherKind(sentSpellID)
        if not kind or not canRecord(kind) or not readable(castGUID)
            or type(castGUID) ~= "string" or castGUID == "" then return end
        local continent, north, west = playerPosition()
        if not continent then return end
        pending = { kind = kind, spellID = sentSpellID, castGUID = castGUID,
            continent = continent, north = north, west = west, started = currentTime }
        return
    end
    if not pending then return end
    local castGUID = argument
    if not readable(castGUID) or not readable(spellID) then pending = nil; return end
    if castGUID ~= pending.castGUID or spellID ~= pending.spellID then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        pending.succeeded = currentTime
        confirm(pending, currentTime)
    else
        pending = nil
    end
end

function addon.SetSpotRecordingEnabled(value)
    enabled = readable(value) and value == true
    loadSpots()
    if not enabled then
        pending = nil
        if events then events:UnregisterAllEvents() end
        return
    end
    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", onEvent)
    end
    for _, event in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED",
        "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED",
        "LOOT_OPENED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
        events:RegisterEvent(event)
    end
end
