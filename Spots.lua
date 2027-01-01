local _, addon = ...

local MERGE_DISTANCE = 10
local MERGE_TENTHS = MERGE_DISTANCE * 10
local MAX_SPOTS = 10000
local MAX_CAST_SECONDS = 30
local LOOT_GRACE_SECONDS = 1
local MAX_COORDINATE = 1000000
-- Gathering casts, excluding the separate trainer spells. In particular,
-- recent Retail mining spells can have expansion-specific localized names.
local spellKinds = {
    -- Classic ranks through Pandaria, then Draenor and Legion.
    [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb",
    [28695] = "herb", [50300] = "herb", [74519] = "herb", [110413] = "herb",
    [158745] = "herb", [195114] = "herb",
    [2575] = "ore", [2576] = "ore", [3564] = "ore", [10248] = "ore",
    [29354] = "ore", [50310] = "ore", [74517] = "ore", [102161] = "ore",
    [158754] = "ore", [195122] = "ore",
    -- Retail's split skill lines, including both factions in Battle for Azeroth.
    [265819] = "herb", [265821] = "herb", [265823] = "herb", [265825] = "herb",
    [265827] = "herb", [265829] = "herb", [265834] = "herb", [265831] = "herb", [265835] = "herb",
    [265837] = "ore", [265839] = "ore", [265841] = "ore", [265843] = "ore",
    [265845] = "ore", [265847] = "ore", [265849] = "ore", [265851] = "ore", [265853] = "ore",
    -- Shadowlands, Dragon Isles, Khaz Algar and Midnight.
    [309780] = "herb", [366252] = "herb", [441327] = "herb", [471009] = "herb",
    [309835] = "ore", [366260] = "ore", [423341] = "ore", [471013] = "ore",
}
local roots = { herb = 2366, ore = 2575 }
local events, enabled, pending, awaiting
local completed, nextCast = {}, 1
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

-- Saved times must survive logout. GetTime() is only for the short cast and loot windows.
local function readTimestamp(clock)
    if type(clock) ~= "function" then return end
    local ok, value = pcall(clock)
    if ok and integer(value, 1, math.huge) then return value end
end

function addon.GetGatherTimestamp()
    return readTimestamp(GetServerTime) or readTimestamp(time)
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
local function nearestSpot(spots, kind, north10, west10, first, last)
    local nearest, distance
    for index = first or 1, last or #spots do
        local other = spots[index]
        if other.kind == kind then
            local dn, dw = tenths(other.north) - north10, tenths(other.west) - west10
            local squared = dn * dn + dw * dw
            if squared <= MERGE_TENTHS * MERGE_TENTHS and (not distance or squared < distance) then
                nearest, distance = other, squared
            end
        end
    end
    return nearest, distance
end

-- During a bulk load check only the nine cells touching a spot, keeping the
-- first saved position. The temporary grid can be released after sorting.
local function loadBucket(grid, continent, kind, north10, west10)
    local rows = grid[continent] or {}
    grid[continent] = rows
    local row = math.floor(north10 / MERGE_TENTHS)
    local column = math.floor(west10 / MERGE_TENTHS)
    local nearest, distance
    for i = row - 1, row + 1 do
        local cells = rows[i]
        if cells then
            for j = column - 1, column + 1 do
                if cells[j] then
                    local other, squared = nearestSpot(cells[j], kind, north10, west10)
                    if other and (not distance or squared < distance) then
                        nearest, distance = other, squared
                    end
                end
            end
        end
    end
    if nearest then return nil, nearest end
    rows[row] = rows[row] or {}
    rows[row][column] = rows[row][column] or {}
    return rows[row][column]
end

local function addSpot(continent, kind, north, west, lastGathered, grid, count)
    local north10, west10 = tenths(north), tenths(west)
    local spots = byContinent[continent] or {}
    byContinent[continent] = spots
    local bucket, existing
    if grid then
        bucket, existing = loadBucket(grid, continent, kind, north10, west10)
    else
        local first = northBound(spots, (north10 - MERGE_TENTHS) / 10)
        local last = northBound(spots, (north10 + MERGE_TENTHS) / 10, true) - 1
        existing = nearestSpot(spots, kind, north10, west10, first, last)
    end
    -- Keep the first position and the newest known time, even at the spot cap.
    -- Only the flat record is saved, so the sorted index never changes its order.
    if existing then
        -- Rebuilding the index must never count as another harvest.
        local increment = not grid and 1 or (integer(count, 1, 2147483647) and count or 0)
        if increment > 0 then
            existing.count = math.min(2147483647, existing.count + increment)
            existing.record[6] = existing.count
        end
        if lastGathered and (not existing.lastGathered or not grid or lastGathered > existing.lastGathered) then
            existing.lastGathered = lastGathered
            existing.record[5] = lastGathered
            return true
        end
        return not grid
    end
    if #saved >= MAX_SPOTS then return false end
    if not integer(count, 1, 2147483647) then count = 1 end
    local record = { continent, kind, north10 / 10, west10 / 10, lastGathered, count }
    local spot = { kind = kind, north = record[3], west = record[4],
        lastGathered = lastGathered, count = count, record = record }
    if bucket then
        bucket[#bucket + 1] = spot
        spots[#spots + 1] = spot
    else
        table.insert(spots, northBound(spots, spot.north), spot)
    end
    saved[#saved + 1] = record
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
        local current = addon.GetGatherTimestamp() or math.huge
        -- The length operator can stop at the first hole in a sparse save.
        -- Check every permitted slot, preserving the original recording order.
        for index = 1, MAX_SPOTS do
            local record = source[index]
            if readable(record) and type(record) == "table" then
                local continent, kind, north, west = record[1], record[2], record[3], record[4]
                if integer(continent, 0, 65535) and readable(kind) and (kind == "herb" or kind == "ore")
                    and coordinate(north) and coordinate(west) then
                    -- Existing four-field saves have no harvest date to display.
                    local stamp = record[5]
                    if not integer(stamp, 1, current) then stamp = nil end
                    addSpot(continent, kind, north, west, stamp, grid, record[6])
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
function addon.ClearGatherSpots()
    if not addon.db then return end
    pending, awaiting, cachedDB = nil, nil, nil
    addon.db.gatherSpots = {}
    loadSpots()
    addon.RefreshFishing()
end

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
    local getName = C_Spell and C_Spell.GetSpellName or GetSpellInfo
    if not getName then return end
    local name = getName(spellID)
    if readable(name) and type(name) == "string" and name ~= "" then return name end
end

local function gatherKind(spellID)
    if not integer(spellID, 1, 100000000) then return end
    if spellKinds[spellID] then return spellKinds[spellID] end
    -- Other ranks, including Forever's, can share the localized root name.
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
    if not canRecord(attempt.kind) or not nearby(attempt) or not loadSpots() then return end
    if addSpot(attempt.continent, attempt.kind, attempt.north, attempt.west, addon.GetGatherTimestamp()) then
        completed[nextCast] = attempt.castGUID
        nextCast = nextCast % 32 + 1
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
    if pending == attempt then pending = nil else awaiting = nil end
    if math.abs(attempt.succeeded - attempt.looted) <= LOOT_GRACE_SECONDS
        and currentTime - attempt.started <= MAX_CAST_SECONDS then
        saveAttempt(attempt)
    end
end

-- Only bind a readable game object that matches the named cast target.
local function castSource(target)
    if not UnitGUID or not UnitName or not readable(target) or type(target) ~= "string" or target == "" then return end
    local ok, name = pcall(UnitName, "softinteract")
    if not ok or not readable(name) or name ~= target then return end
    local valid, guid = pcall(UnitGUID, "softinteract")
    if valid and readable(guid) and type(guid) == "string" and guid:match("^GameObject%-") then return guid end
end

local function lootCanConfirm(isFromItem, attempt)
    if not readable(isFromItem) or isFromItem == true then return false end
    -- Readable sources can rule out unrelated corpse/container loot. Some
    -- clients/autoloot paths omit sources, so absence is not a requirement.
    if not GetNumLootItems then return true end
    local count = GetNumLootItems()
    if not readable(count) then return false end
    if count == nil then return true end
    if not integer(count, 1, 100) then return false end
    if not GetLootSourceInfo then return true end
    for slot = 1, count do
        local sources = { GetLootSourceInfo(slot) }
        for index = 1, #sources, 2 do
            local guid = sources[index]
            if not readable(guid) then return false end
            if guid ~= nil then
                if (attempt.source and guid ~= attempt.source) or type(guid) ~= "string" or not guid:match("^GameObject%-") then return false end
            end
        end
    end
    return true
end

local function onEvent(_, event, unit, argument, spellID, sentSpellID)
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        pending, awaiting = nil, nil
        return
    end
    local currentTime = now()
    if not currentTime then pending, awaiting = nil, nil; return end
    if awaiting and currentTime - awaiting.succeeded > LOOT_GRACE_SECONDS then awaiting = nil end
    if pending and currentTime - pending.started > MAX_CAST_SECONDS then pending = nil end
    if event == "LOOT_OPENED" then
        if awaiting and nearby(awaiting) and lootCanConfirm(argument, awaiting) then
            awaiting.looted = currentTime
            confirm(awaiting, currentTime)
            return
        end
        if not pending then return end
        -- Classic supplies only autoLoot. Retail and Forever add isFromItem.
        -- A matching success is still required in either event order.
        if pending.succeeded and currentTime - pending.succeeded > LOOT_GRACE_SECONDS then
            pending = nil
            return
        end
        if not lootCanConfirm(argument, pending) then return end
        if not nearby(pending) then pending = nil; return end
        pending.looted = currentTime
        confirm(pending, currentTime)
        return
    end
    if not readable(unit) or unit ~= "player" then return end
    if event == "UNIT_SPELLCAST_SENT" then
        local castGUID = spellID
        if not readable(castGUID) or type(castGUID) ~= "string" or castGUID == "" then return end
        for _, guid in ipairs(completed) do if guid == castGUID then return end end
        if (pending and pending.castGUID == castGUID) or (awaiting and awaiting.castGUID == castGUID) then return end
        -- Opening a container supersedes any unconfirmed harvest.
        if readable(sentSpellID) and sentSpellID == 3365 then
            awaiting = nil
        elseif pending and pending.succeeded and currentTime - pending.succeeded <= LOOT_GRACE_SECONDS then
            awaiting = pending
        end
        pending = nil
        local kind = gatherKind(sentSpellID)
        if not kind or not canRecord(kind) then return end
        local continent, north, west = playerPosition()
        if not continent then return end
        pending = { source = castSource(argument), kind = kind, spellID = sentSpellID, castGUID = castGUID,
            continent = continent, north = north, west = west, started = currentTime }
        return
    end
    if awaiting and readable(argument) and argument == awaiting.castGUID and event ~= "UNIT_SPELLCAST_SUCCEEDED" then
        awaiting = nil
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
    if pending and not canRecord(pending.kind) then pending = nil end
    if awaiting and not canRecord(awaiting.kind) then awaiting = nil end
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
        "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED" }) do
        if events.RegisterUnitEvent then
            events:RegisterUnitEvent(event, "player")
        else
            events:RegisterEvent(event)
        end
    end
    for _, event in ipairs({ "LOOT_OPENED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
        events:RegisterEvent(event)
    end
end
