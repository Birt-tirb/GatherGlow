-- Run from the addon root with Lua 5.1.
local addon = {db={enabled=true,gatherSpots={{1,"herb",10,20,9999999999,3},{1,"herb",10,21,110,5}}}}
local allowed = true
function addon.HasProfession(kind) return kind=="ore" or allowed end
function GetTime() return 10 end
function IsInInstance() return false end
local v={GetXY=function() return 0.5,0.5 end}
C_Map={GetBestMapForUnit=function() return 1 end, GetPlayerMapPosition=function() return v end,
    GetWorldPosFromMapPos=function() return 1,{GetXY=function() return 10,20 end} end}
local fire
function CreateFrame() return {RegisterEvent=function() end,SetScript=function(_,_,fn) fire=fn end} end
local loot,source=0,"GameObject-1"
function GetNumLootItems() return loot end
function GetLootSourceInfo() return source,1 end
function UnitName() return "Herb" end
function UnitGUID() return "GameObject-1" end
assert(loadfile("Spots.lua"))("GatherGlow",addon)
addon.SetSpotRecordingEnabled(true)
local spot=addon.db.gatherSpots[1]
assert(spot[6]==8 and #addon.db.gatherSpots==1)
function GetServerTime() return 1800000000 end
local function cast(id)
    fire(nil,"UNIT_SPELLCAST_SENT","player","Herb",id,2366)
    fire(nil,"UNIT_SPELLCAST_SUCCEEDED","player",id,2366)
end
local function collect() fire(nil,"LOOT_OPENED",true,false) end
cast("A")
collect()
assert(spot[6]==8)
loot,source=1,"GameObject-2"
collect()
assert(spot[6]==8)
fire(nil,"UNIT_SPELLCAST_SENT","player","Other","B",123)
source="GameObject-1"
collect()
assert(spot[6]==9 and spot[5]==1800000000)
cast("A")
collect()
assert(spot[6]==9)
cast("C")
allowed=false
addon.SetSpotRecordingEnabled(true)
allowed=true
addon.SetSpotRecordingEnabled(true)
collect()
assert(spot[6]==9)
print("PASS loot attribution, delayed loot, duplicate casts, toggle, count merge and clock recovery")
