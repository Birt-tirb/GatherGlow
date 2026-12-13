-- See PoolDataExpansion-LICENSE.txt for sources and attribution.
-- Each entry packs zone coordinates in ten-thousandths as x * 10000 + y.
local _, addon = ...

addon.PoolLocations = addon.PoolLocations or {}
local pools = addon.PoolLocations

pools[114] = { -- Borean Tundra
    31304740, 51603350, 84704860,
}

pools[115] = { -- Dragonblight
    12204920, 37406790,
}

pools[116] = { -- Grizzly Hills
    29505460, 33404340, 65305300,
}

pools[117] = { -- Howling Fjord
    21703260, 30203820, 33702630, 44501830, 52905110, 60503870, 63102070, 83004070,
}

pools[119] = { -- Sholazar Basin
    31506410, 35204030, 39203460, 44708060, 47705040, 48806980, 57905540,
}

pools[127] = { -- Crystalsong Forest
    33004530, 38605360, 49905610,
}
