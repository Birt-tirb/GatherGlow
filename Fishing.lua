local _, addon = ...

local UPDATE_INTERVAL = 0.1
local PIN_SIZE = 14
local PIN_ALPHA = 0.5
local PIN_TOOLTIPS = {
    fishing = "Known fishing spot—may be empty",
    herb = "Known herb spot—may be empty",
    ore = "Known ore spot—may be empty",
}
local poolsByContinent = {}
local unresolvedPools = addon.PoolLocations
local retryTicks, retryDelay = 0, 1
local overlay, ticker
local pins = {}
local tooltipKind

local function isReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function finite(value)
    return isReadable(value) and type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

local function vectorXY(vector)
    if not isReadable(vector) then return end
    local kind = type(vector)
    if (kind ~= "table" and kind ~= "userdata") or type(vector.GetXY) ~= "function" then return end
    local x, y = vector:GetXY()
    if finite(x) and finite(y) then return x, y end
end

local function worldPosition(mapID, mapPosition)
    -- A readable vector may still contain restricted coordinates.
    local x, y = vectorXY(mapPosition)
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then return end
    local continent, position = C_Map.GetWorldPosFromMapPos(mapID, mapPosition)
    if not finite(continent) then return end
    local north, west = vectorXY(position)
    if north then return continent, north, west end
end

local function indexPools()
    -- Map data can be unavailable on login. Retry only failed conversions
    -- using the existing ticker, leaving resolved pools indexed exactly once.
    local failed
    for mapID, locations in pairs(unresolvedPools) do
        for _, packed in ipairs(locations) do
            local x = math.floor(packed / 10000) / 10000
            local y = (packed % 10000) / 10000
            local continent, north, west = worldPosition(mapID, CreateVector2D(x, y))
            if continent then
                local pools = poolsByContinent[continent] or {}
                poolsByContinent[continent] = pools
                pools[#pools + 1] = { north = north, west = west }
            else
                failed = failed or {}
                local remaining = failed[mapID] or {}
                failed[mapID] = remaining
                remaining[#remaining + 1] = packed
            end
        end
    end
    unresolvedPools = failed
    if failed then
        retryTicks = retryDelay / UPDATE_INTERVAL
        retryDelay = math.min(30, retryDelay * 2)
    end
end

local function getPin(index, kind, texture)
    local pin = pins[index]
    if not pin then
        pin = overlay:CreateTexture(nil, "OVERLAY")
        pin:SetSize(PIN_SIZE, PIN_SIZE)
        pin:SetAlpha(PIN_ALPHA)
        pins[index] = pin
    end
    pin.kind = kind
    pin:SetTexture(texture)
    return pin
end

local function hideTooltip()
    tooltipKind = nil
    if overlay then
        local owned = GameTooltip:IsOwned(overlay)
        if isReadable(owned) and owned then
            GameTooltip:Hide()
        end
    end
end

local function hidePins(visible)
    for index = visible + 1, #pins do
        pins[index]:Hide()
    end
    if visible == 0 then
        hideTooltip()
    end
end

local function updateTooltip(visible)
    -- Keep the pins click-through and leave native tracking tooltips in charge.
    local foci = GetMouseFoci()
    if not isReadable(foci) or type(foci) ~= "table"
        or not isReadable(foci[1]) or foci[1] ~= Minimap then
        hideTooltip()
        return
    end

    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = overlay:GetCenter()
    local scale = overlay:GetEffectiveScale()
    if not isReadable(cursorX) or not isReadable(cursorY)
        or not isReadable(centerX) or not isReadable(centerY) or not isReadable(scale)
        or not cursorX or not cursorY or not centerX or not centerY or not scale or scale <= 0 then
        hideTooltip()
        return
    end
    local x, y = cursorX / scale - centerX, cursorY / scale - centerY
    local halfSize = PIN_SIZE / 2
    local hoveredKind, nearest
    for index = 1, visible do
        local pin = pins[index]
        local dx, dy = x - pin.x, y - pin.y
        if math.abs(dx) <= halfSize and math.abs(dy) <= halfSize then
            local distance = dx * dx + dy * dy
            -- Break ties by kind so reordering the saved points can't flip the tooltip.
            if not nearest or distance < nearest or (distance == nearest and pin.kind > hoveredKind) then
                hoveredKind, nearest = pin.kind, distance
            end
        end
    end
    if not hoveredKind then
        hideTooltip()
        return
    end

    local shown = GameTooltip:IsShown()
    local owned = GameTooltip:IsOwned(overlay)
    if not isReadable(shown) or not isReadable(owned) or (shown and not owned) then
        return
    end
    if not shown then
        GameTooltip:SetOwner(overlay, "ANCHOR_LEFT")
    end
    if not shown or tooltipKind ~= hoveredKind then
        tooltipKind = hoveredKind
        GameTooltip:SetText(PIN_TOOLTIPS[hoveredKind])
        GameTooltip:Show()
    end
end

local function updatePins()
    local textures = {}
    for kind in pairs(PIN_TOOLTIPS) do
        if addon.HasProfession(kind) then
            textures[kind] = addon.GetMinimapIconTexture(kind)
        end
    end
    if not next(textures) or not Minimap:IsVisible() or IsInInstance() then
        hidePins(0)
        return
    end

    local mapID = C_Map.GetBestMapForUnit("player")
    if not finite(mapID) then
        hidePins(0)
        return
    end

    local continent, playerNorth, playerWest = worldPosition(mapID, C_Map.GetPlayerMapPosition(mapID, "player"))
    local radius = C_Minimap.GetViewRadius()
    local width, height = Minimap:GetSize()
    if not continent or not finite(radius) or radius <= 0
        or not finite(width) or not finite(height)
        or width <= PIN_SIZE + 2 or height <= PIN_SIZE + 2 then
        hidePins(0)
        return
    end

    if textures.fishing and unresolvedPools and retryTicks <= 0 then
        indexPools()
    end

    local facing = 0
    if C_CVar.GetCVarBool("rotateMinimap") and not C_Minimap.IsRotateMinimapIgnored() then
        facing = GetPlayerFacing()
        if not finite(facing) then
            hidePins(0)
            return
        end
    end

    local cosine, sine = math.cos(facing), math.sin(facing)
    local scaleX, scaleY = width / (2 * radius), height / (2 * radius)
    local inset = 1 - (PIN_SIZE + 2) / math.min(width, height)
    local insetRadius = radius * inset
    local radiusSquared = insetRadius * insetRadius
    local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
    local visible = 0

    local function drawSpots(defaultKind, spots, first, last)
        for index = first or 1, last or #spots do
            local spot = spots[index]
            local kind = defaultKind or spot.kind
            local texture = isReadable(kind) and textures[kind]
            if texture and isReadable(spot.north) and isReadable(spot.west)
                and type(spot.north) == "number" and type(spot.west) == "number" then
                -- World coordinates increase north and west; screen offsets east and north.
                local east, north = playerWest - spot.west, spot.north - playerNorth
                local x = east * cosine + north * sine
                local y = north * cosine - east * sine
                if (square and math.abs(x) <= insetRadius and math.abs(y) <= insetRadius)
                    or (not square and x * x + y * y <= radiusSquared) then
                    visible = visible + 1
                    local pin = getPin(visible, kind, texture)
                    pin.x, pin.y = x * scaleX, y * scaleY
                    pin:ClearAllPoints()
                    pin:SetPoint("CENTER", overlay, "CENTER", pin.x, pin.y)
                    pin:Show()
                end
            end
        end
    end
    if textures.fishing then
        drawSpots("fishing", poolsByContinent[continent] or {})
    end
    if textures.herb or textures.ore then
        if addon.GetGatherSpotsInRange then
            -- Project the square's corners onto the north axis before clipping.
            local reach = square and radius * (math.abs(cosine) + math.abs(sine)) or radius
            drawSpots(nil, addon.GetGatherSpotsInRange(continent, playerNorth - reach, playerNorth + reach))
        else
            drawSpots(nil, addon.GetGatherSpots(continent))
        end
    end

    hidePins(visible)
    if visible > 0 then
        updateTooltip(visible)
    end
end

function addon.RefreshFishing()
    if ticker then
        updatePins()
    end
end

function addon.SetFishingEnabled(enabled)
    if enabled and not ticker then
        if not overlay then
            overlay = CreateFrame("Frame", nil, Minimap)
            overlay:SetAllPoints(Minimap)
            overlay:SetFrameLevel(Minimap:GetFrameLevel() + 1)
            overlay:EnableMouse(false)
            overlay:SetScript("OnHide", hideTooltip)
        end
        retryTicks, retryDelay = 0, 1
        overlay:Show()
        updatePins()
        ticker = C_Timer.NewTicker(UPDATE_INTERVAL, function()
            if retryTicks > 0 then retryTicks = retryTicks - 1 end
            updatePins()
        end)
    elseif not enabled and ticker then
        ticker:Cancel()
        ticker = nil
        overlay:Hide()
        hidePins(0)
    end
end
