-- Forever 1.60.1.71427, ItemXItemEffect -> ItemEffect and SpellEffect.
-- Item IDs decide what we can offer. Aura IDs are independent of the bags:
-- a flask keeps blocking the other flasks after its last bottle is gone.
local _, ns = ...
local Data = { items = {}, itemAura = {}, auras = {}, classBuffs = {} }
ns.RaidBuffs = Data

-- Priorities within overlapping effects. Spell and physical are the two
-- damage profiles. A missing key means the effect is not useful to that role.
local all = { heal=1, spell=1, physical=1, tank=1 }
local mana = { heal=2, spell=2 }
local melee = { physical=2, tank=2 }
local tank = { tank=2 }
local healing = { heal=3 }
local caster = { spell=3 }
local function add(keys, scores, pairsOfIDs)
    local rule = { effects = {}, scores = scores }
    for key in keys:gmatch("%S+") do table.insert(rule.effects, key) end
    for i = 1, #pairsOfIDs, 2 do
        local item, aura = pairsOfIDs[i], pairsOfIDs[i+1]
        Data.items[item] = rule
        Data.itemAura[item] = aura
        Data.auras[aura] = rule.effects
    end
end

-- Effects which occupy several slots, e.g. Phalanx = health AND armour.
add("flask", {tank=6,physical=4,spell=1,heal=1}, {13510,17626})
add("flask", {heal=6,spell=2}, {13511,17627})
add("flask", {spell=6,PALADIN=4}, {13512,17628})
add("flask", all, {13513,17629})
add("flask", {spell=4,physical=3,HUNTER=5}, {274273,1293740})
add("flask", {spell=3,physical=5,heal=4}, {274274,1293741})
add("flask", {physical=6,tank=3}, {274275,1293742})
add("flask", {spell=5,heal=5,physical=3}, {274276,1293743})
Data.auras[17624] = {"flask"} -- Petrification is never a maintenance buff.

add("health armor", {tank=6,heal=2,spell=2,physical=2}, {250329,1250920})
add("health", all, {2458,2378,3825,3593,250334,1250928,250335,1250931})
add("armor", all, {5997,673,3389,3220,8951,11349,13445,11348,1177,673})
add("healing", healing, {250330,1250922,250331,1250924,250332,1250925,250333,1250926})
add("spellpower", caster, {247754,1245244,250342,1250971,217398,439959,9155,11390,13454,17539})
add("shadow", {WARLOCK=3,PRIEST=3}, {9264,11474})
add("fire", {MAGE=3,WARLOCK=3,SHAMAN=2}, {6373,7844})
add("frost", {MAGE=3,SHAMAN=2}, {17708,21920})
add("nature", {DRUID_spell=3,SHAMAN=3}, {250343,1250972})
add("holy", {PALADIN=3,PRIEST=2}, {21546,1310077})
add("mp5", {heal=2,spell=2,HUNTER=1,PALADIN=1,SHAMAN=1}, {250339,1250942,250340,1250944,20007,24363,250341,1250948})
add("hp5", all, {3382,3219,3388,3222,3826,3223,20004,24361})
add("hp5 mp5", {heal=1,spell=1,tank=2}, {250336,1250932})
add("intellect", {heal=2,spell=2,HUNTER=1}, {3383,3166,250353,1250988,250354,1250989,9179,11396,12458,16327})
add("spirit", mana, {250344,1250974,250345,1250976,250346,1250978,250347,1250979})
add("intellect spirit", mana, {13447,17535}) -- Elixir of the Sages, without crit
add("agility intellect", {physical=1,HUNTER=3}, {250328,1250918})

-- Only one elixir's 2% crit counts. Mongoose also grants spell crit,
-- but casters and healers prefer the Intellect or Spirit variants.
Data.critElixirs = {}
local function critElixir(stat, scores, item, aura)
    add(stat .. " crit", scores, {item,aura})
    Data.critElixirs[aura] = item
end
critElixir("intellect", {heal=4,spell=5}, 250337,1250940) -- Owl
critElixir("spirit", {heal=5,spell=4}, 250338,1250941) -- Sages
critElixir("spirit", {heal=5,spell=4}, 250348,1250981) -- Whale
critElixir("agility", {physical=5,tank=5,heal=3,spell=3}, 13452,17538) -- Mongoose
critElixir("strength", {physical=4,tank=4,WARRIOR=6}, 250351,1250986) -- Grizzly

add("strength agility", {physical=3,tank=3}, {250350,1250985})
add("strength stamina", melee, {13453,17537})
add("strength", melee, {2454,2367,3391,3164,250349,1250984,9206,11405})
add("strength", {physical=3,tank=3}, {12451,16323})
add("agility", melee, {2457,2374,3390,3160,8949,11328,9187,11334})
add("attack", melee, {12820,17038,246948,17038})
add("attack", {physical=3,tank=3}, {12460,16329})
add("damage", melee, {5206,5665,247755,1245249})
add("arthas", tank, {9088,11371})
add("dodge", tank, {22192,27653})
add("resistance", all, {22193,27652})
add("fireResist", all, {12455,16326})
add("frostResist", all, {12457,16325})
add("chili", melee, {12217,15852})
add("alcohol", all, {23164,29006,17048,20875,20709,25037,21114,25722,287972,25722,21151,25804,227286,460332})
add("alcohol", healing, {18284,22790})
add("zanza", all, {20079,24382,20080,24417,20081,24383})
add("blasted", {physical=3,WARRIOR=5}, {8410,10667})
add("blasted", {tank=5,physical=1,spell=1,heal=1}, {8411,10668})
add("blasted", {physical=4,tank=3}, {8412,10669})
add("blasted", {spell=5,heal=3}, {8423,10692})
add("blasted", healing, {8424,10693})

-- Percentage bonuses have separate auras from the flat stat buffs.
add("endlessIntellect", mana, {289082,1327736})
add("endlessPower", {spell=2,physical=2,tank=1}, {289083,1327737})
add("endlessHealing", healing, {289084,1327738})
add("endlessHaste", all, {289086,1327751})
add("endlessCrit", all, {289087,1327753})
add("endlessMana", mana, {289321,1328032})

-- Scrolls yield to the corresponding class buffs and stronger elixirs.
local scroll = { heal=0, spell=0, tank=0, physical=0 }
add("strength", {physical=0,tank=0}, {954,8118,2289,8119,4426,8120,10310,12179})
add("agility", {physical=0,tank=0}, {3012,8115,1477,8116,4425,8117,10309,12174})
add("intellect", {heal=0,spell=0}, {955,8096,2290,8097,4419,8098,10308,12176})
add("spirit", {heal=0,spell=0}, {1181,8112,1712,8113,4424,8114,10306,12177})
add("stamina", scroll, {1180,8099,1711,8100,4422,8101,10307,12178})
add("armor", scroll, {3013,8091,1478,8094,4421,8095,10305,12175})
add("endlessFortitude", scroll, {289088,1327754})
add("mp5", {MAGE=0}, {211953,430948})
add("spellHit", {MAGE=0}, {211954,430949})
add("fireResist", {MAGE=0}, {211955,430950})
add("frostResist", {MAGE=0}, {211956,430951})
add("crit", {MAGE=0}, {211957,430952})
for _, id in ipairs({289088,211953,211954,211955,211956,211957}) do
    Data.items[id].category = "scrolls"
end
for effect, ids in pairs({
    intellect={1459,1460,1461,10156,10157,23028}, spirit={14752,14818,14819,27841,27681},
    stamina={1243,1244,1245,2791,10937,10938,21562,21564},
}) do
    for _, id in ipairs(ids) do Data.classBuffs[id] = effect end
end

-- Track the long buff here. RaidWatch handles the short eating aura separately.
local function food(scores, aura, ids)
    local rule = {effects={"food"}, scores=scores}
    Data.auras[aura] = rule.effects
    for _, id in ipairs(ids) do
        Data.items[id] = rule
        Data.itemAura[id] = aura
    end
end
food({tank=6,physical=1,spell=1,heal=1}, 1248406, {3663,3665,3666,3729,5472,5474,5479,5525,5526,5527,6038,6888,12213,12214,12215,12218,16766,17222,250068,250078,250080,250081,263509,268912,268913})
food({physical=5,tank=4}, 1248420, {1017,2680,2684,3662,3664,3727,3728,12209,12212,13851,18045,20074,250069,250072,287973})
food(mana, 1248421, {1082,2682,2683,4457,5477,12210,12216,12224,18254,250066,250067,250073,250075,250076,250077,250079,263512})
food({physical=4,tank=2,WARRIOR=6}, 1248422, {724,2681,2685,2687,2888,3220,3726,5480,6890,20452,250065,250070,250071,250074,274976})
food(melee, 1249519, {787,4592,6290,8364,13927,13932,13934,246916})
food({spell=6}, 1249520, {5095,6887,13931,13933,13935,21072,21217,274971})
food({spell=4,physical=4,tank=3,heal=2}, 1249523, {13928,13929,287974})
food({heal=4,spell=2}, 1249926, {249871,249872,249873,249874,249875,249876})
food({heal=6}, 1249927, {249865,249866,249867,249868,249869,249870})
food(tank, 1319310, {286152})
food({tank=7,physical=1,spell=1,heal=1}, 25661, {21023})
food(melee, 1225778, {238637})
food(melee, 1225779, {238638})
food(mana, 1225780, {238639})
food({physical=4,tank=2,WARRIOR=6}, 1302064, {277313})
food(all, 19705, {7806,7807,7808,11584,17197,17198,17199,206177})
food(all, 19709, {12211})
food(all, 19710, {16971})
Data.otherFood = {effects={"food"}, scores=all}
-- Gathering skills and zone-only bonuses occupy Well Fed but are
-- never suggested as combat food, even if the tooltip says "Well Fed".
food({}, 1248688, {733})
food({}, 1249521, {8957,13930})
food({}, 1249907, {10841})
food({}, 1294007, {267341})

local function weapon(kind, scores, ids)
    for _, id in ipairs(ids) do Data.items[id] = {weapon=kind, scores=scores} end
end
weapon("oil", {spell=6,heal=3}, {20744,20746,287979,20750,20749,22522})
weapon("oil", {heal=6,spell=3}, {20745,20747,20748,22521})
weapon("oil", melee, {3824,3829})
weapon("sharp", {physical=4,tank=4}, {2862,287978,2863,2871,7964,12404,23528,23529})
weapon("blunt", {physical=4,tank=4}, {3239,3240,3241,7965,12643,28420,28421})
weapon("stone", {physical=5,tank=5}, {18262,287980})
-- Situational anti-undead consumables come after general-purpose ones.
weapon("sharp", {physical=1,tank=1}, {23122})
weapon("oil", {spell=1}, {23123})
weapon("poison", {ROGUE=4}, {6947,6949,6950,8926,8927,8928,2892,2893,8984,8985,20844})
weapon("poison", {ROGUE=1}, {3775,3776,5237,6951,9186,10918,10920,10921,10922})
