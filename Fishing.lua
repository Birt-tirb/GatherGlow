local _, addon = ...

local UPDATE_INTERVAL = 0.1
local pinSize = 14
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
local tooltipText, tooltipYards, pinTip

local function isReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function finite(value)
    return isReadable(value) and type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

-- Classic has six zoom levels and separate indoor and outdoor scales.
-- Compare the active zoom with the saved levels without changing either.
local indoorRadii = { [0] = 150, 120, 90, 60, 40, 25 }
local function minimapRadius()
    if C_Minimap and C_Minimap.GetViewRadius then
        return C_Minimap.GetViewRadius()
    end
    if not Minimap.GetZoom then return end
    local zoom = Minimap:GetZoom()
    if not finite(zoom) or not indoorRadii[zoom] then return end
    local getCVar = C_CVar and C_CVar.GetCVar or GetCVar
    local outside = getCVar and getCVar("minimapZoom")
    local inside = getCVar and getCVar("minimapInsideZoom")
    if not isReadable(outside) or not isReadable(inside) then return end
    outside, inside = tonumber(outside), tonumber(inside)
    local indoors
    if outside and outside ~= inside then
        indoors = outside ~= zoom
    elseif IsIndoors then
        indoors = IsIndoors()
        if not isReadable(indoors) then return end
    end
    if indoors then return indoorRadii[zoom] end
    return (7 - zoom) * 100 / 3
end

local function minimapFacing()
    local getBool = C_CVar and C_CVar.GetCVarBool or GetCVarBool
    local rotating = getBool and getBool("rotateMinimap")
    if not isReadable(rotating) then return end
    if not rotating then return 0 end
    if C_Minimap and C_Minimap.IsRotateMinimapIgnored then
        local ignored = C_Minimap.IsRotateMinimapIgnored()
        if not isReadable(ignored) then return end
        if ignored then return 0 end
    end
    if GetPlayerFacing then return GetPlayerFacing() end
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

local visiblePins = 0
local function getPin(index, kind, texture)
    local pin = pins[index]
    if not pin then
        pin = overlay:CreateTexture(nil, "OVERLAY")
        pins[index] = pin
    end
    pin.kind = kind
    if pin.lastTexture ~= texture then pin:SetTexture(texture); pin.lastTexture = texture end
    return pin
end

local function hideTooltip()
    tooltipText = nil
    if pinTip then
        pinTip:Hide()
    elseif overlay then
        local owned = GameTooltip:IsOwned(overlay)
        if isReadable(owned) and owned then
            GameTooltip:Hide()
        end
    end
end

local function hidePins(visible)
    for index = visible + 1, visiblePins do
        pins[index]:Hide()
    end
    visiblePins = visible
    if visible == 0 then
        hideTooltip()
    end
end

local function pinTooltip(pin)
    local text = PIN_TOOLTIPS[pin.kind]
    if pin.count then text = text .. "\nTimes gathered: " .. pin.count end
    local stamp = pin.lastGathered
    if pin.kind == "fishing" or not finite(stamp) or stamp <= 0 then return text end
    local current = addon.GetGatherTimestamp()
    if not current or current < stamp then return text end

    local seconds = current - stamp
    if seconds < 60 then return text .. "\nLast gathered just now" end
    local count, unit
    if seconds < 3600 then
        count, unit = math.floor(seconds / 60), "minute"
    elseif seconds < 86400 then
        count, unit = math.floor(seconds / 3600), "hour"
    else
        count, unit = math.floor(seconds / 86400), "day"
    end
    return text .. "\nLast gathered " .. count .. " " .. unit .. (count == 1 and "" or "s") .. " ago"
end

-- Mouse-enabled minimap layers can precede the map in the focus list.
local function onMap(frame)
    for depth = 1, 8 do
        if not isReadable(frame) or not frame then return false end
        if frame == Minimap or frame == overlay then return true end
        if type(frame) ~= "table" or not frame.GetParent then return false end
        if frame.IsForbidden and frame:IsForbidden() then return false end
        frame = frame:GetParent()
    end
    return false
end

local function overMinimap()
    -- Check the actual drawing area even when a map skin owns mouse focus.
    if overlay.IsMouseOver then
        local inside = overlay:IsMouseOver()
        return isReadable(inside) and inside
    end
    if GetMouseFoci then
        local foci = GetMouseFoci()
        if not isReadable(foci) or type(foci) ~= "table" then return false end
        for i = 1, #foci do
            if onMap(foci[i]) then return true end
        end
        if #foci > 0 then return false end
    elseif GetMouseFocus then
        local focus = GetMouseFocus()
        if not isReadable(focus) then return false end
        if focus then return onMap(focus) end
    end
    local over = Minimap.IsMouseOver and Minimap:IsMouseOver()
    return isReadable(over) and over
end

local function updateTooltip(visible)
    if not overMinimap() then
        hideTooltip()
        return
    end

    local cursorX, cursorY = GetCursorPosition()
    local centerX, centerY = overlay:GetCenter()
    local scale = overlay:GetEffectiveScale()
    if not finite(cursorX) or not finite(cursorY) or not finite(centerX)
        or not finite(centerY) or not finite(scale) or scale <= 0 then
        hideTooltip()
        return
    end
    local x, y = cursorX / scale - centerX, cursorY / scale - centerY
    local halfSize = pinSize / 2
    local hovered, nearest
    for index = 1, visible do
        local pin = pins[index]
        local dx, dy = x - pin.x, y - pin.y
        if math.abs(dx) <= halfSize and math.abs(dy) <= halfSize then
            local distance = dx * dx + dy * dy
            -- Break ties by kind so reordering the saved points can't flip the tooltip.
            if not nearest or distance < nearest or (distance == nearest and pin.kind > hovered.kind) then
                hovered, nearest = pin, distance
            end
        end
    end
    if not hovered then
        hideTooltip()
        return
    end

    -- The minimap refreshes the shared tooltip independently while tracking.
    if not pinTip and UIParent then
        pinTip = CreateFrame("GameTooltip", "GatherGlowPinTooltip", UIParent, "GameTooltipTemplate")
        pinTip:EnableMouse(false)
        pinTip:SetFrameStrata("TOOLTIP")
        pinTip:Hide()
    end
    local tip = pinTip or GameTooltip
    local shown = tip:IsShown()
    if not isReadable(shown) then return end
    if shown and not pinTip then
        local owned = tip:IsOwned(overlay)
        if not isReadable(owned) or not owned then return end
    end
    if not shown then
        tip:SetOwner(overlay, "ANCHOR_LEFT")
    end
    -- Moving between two herbs or staying over a pin for another minute
    -- can change the text without changing the kind of pin under the cursor.
    local text = pinTooltip(hovered)
    local yards = math.floor(math.sqrt(hovered.distanceSquared) + 0.5)
    if not shown or tooltipText ~= text or tooltipYards ~= yards then
        tooltipYards = yards
        tooltipText = text
        tip:SetText(text)
        tip:AddLine("Distance to spot ~" .. yards .. " yd", 0.8, 0.9, 1)
        tip:Show()
    end
end

local function updatePins()
    pinSize = addon.db and addon.db.pinSize or 14
    local textures = {}
    for kind in pairs(PIN_TOOLTIPS) do
        if addon.HasProfession(kind) then
            textures[kind] = addon.GetMinimapIconTexture(kind)
        end
    end
    if not next(textures) or not IsInInstance or not C_Map or not C_Map.GetBestMapForUnit
        or not C_Map.GetPlayerMapPosition or not C_Map.GetWorldPosFromMapPos then
        hidePins(0)
        return
    end
    local visibleMap, instance = Minimap:IsVisible(), IsInInstance()
    if not isReadable(visibleMap) or not visibleMap or not isReadable(instance) or instance ~= false then
        hidePins(0)
        return
    end

    local mapID = C_Map.GetBestMapForUnit("player")
    if not finite(mapID) or mapID < 1 or mapID ~= math.floor(mapID) then
        hidePins(0)
        return
    end

    local continent, playerNorth, playerWest = worldPosition(mapID, C_Map.GetPlayerMapPosition(mapID, "player"))
    local radius = minimapRadius()
    local facing = minimapFacing()
    local width, height = Minimap:GetSize()
    if not continent or not finite(radius) or radius <= 0
        or not finite(facing) or not finite(width) or not finite(height)
        or width <= pinSize + 2 or height <= pinSize + 2 then
        hidePins(0)
        return
    end

    if textures.fishing and unresolvedPools and retryTicks <= 0 and CreateVector2D then
        indexPools()
    end

    local cosine, sine = math.cos(facing), math.sin(facing)
    local scaleX, scaleY = width / (2 * radius), height / (2 * radius)
    local inset = 1 - (pinSize + 2) / math.min(width, height)
    local insetRadius = radius * inset
    local radiusSquared = insetRadius * insetRadius
    local shape = GetMinimapShape and GetMinimapShape()
    local square = isReadable(shape) and shape == "SQUARE"
    local visible = 0

    local now = addon.GetGatherTimestamp and addon.GetGatherTimestamp()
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
                    pin.lastGathered, pin.count = spot.lastGathered, spot.count
                    local alpha = PIN_ALPHA
                    if now and finite(spot.lastGathered) and spot.lastGathered > 0 and now >= spot.lastGathered then
                        local age = now - spot.lastGathered
                        if age < 300 then alpha = 0.15 + 0.35 * math.max(0, age - 120) / 180 end
                    end
                    if pin.lastSize ~= pinSize then pin:SetSize(pinSize, pinSize); pin.lastSize = pinSize end
                    if pin.lastAlpha ~= alpha then pin:SetAlpha(alpha); pin.lastAlpha = alpha end
                    pin.distanceSquared = east * east + north * north
                    pin.x, pin.y = x * scaleX, y * scaleY
                    pin:ClearAllPoints()
                    pin:SetPoint("CENTER", overlay, "CENTER", pin.x, pin.y)
                    if visible > visiblePins then pin:Show() end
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
