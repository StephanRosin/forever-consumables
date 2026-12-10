--[[---------------------------------------------------------------------------
Data/Items.lua -- items sorted by hand: those the use spell and the item
subclass cannot place (runes, gems, healthstones, Juju, Zanza, the Blasted
Lands buffs, protection and combat potions). Checked in the client with
/fcon ids (build 70338, 2026-10-10: all IDs known). An item may stand in two lists (Major Rejuvenation Potion).
-----------------------------------------------------------------------------]]

local ADDON, ns = ...

local Items = {}
ns.Items = Items

Items.LISTS = {
    healing = {
        118, 858, 929, 1710, 3928, 13446,           -- Minor .. Major Healing Potion
        11951,                                      -- Whipper Root Tuber (Felwood)
        18253, 9144,                                -- Major Rejuvenation, Wildvine Potion
    },
    -- Own cooldown, usable next to a healing potion: its own button.
    healthstone = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 },
    mana = {
        2455, 3385, 3827, 6149, 13443, 13444,       -- Minor .. Major Mana Potion
        5514, 5513, 8007, 8008,                     -- Mana Agate, Jade, Citrine, Ruby
        11952,                                      -- Night Dragon's Breath (Felwood)
        18253, 9144,
        -- shortcut: health+mana potions only by ID, new (crafted) ones need an entry here.
        274935,                                     -- Tessa's Tonic (Forever quest reward, health and mana)
    },
    -- Own cooldowns: with their switch on they get a button each, off they stay under mana and elixirs (Bags.lua).
    runes = { 20520, 12662 },                       -- Dark Rune, Demonic Rune
    juju = { 12450, 12451, 12455, 12457, 12458, 12459, 12460 }, -- Juju Flurry, Power, Ember, Chill, Guile, Escape, Might
    potions = {
        5631, 5633, 13442,                          -- Rage, Great Rage, Mighty Rage Potion
        2459, 3823, 9172,                           -- Swiftness, Lesser Invisibility, Invisibility
        3387, 9036,                                 -- Limited Invulnerability, Magic Resistance
        7676,                                       -- Thistle Tea
        12190,                                      -- Dreamless Sleep Potion
    },
    flasks = { 13510, 13511, 13512, 13513, 13506 }, -- Titans, Distilled Wisdom, Supreme Power, Chromatic Resistance, Petrification
    elixirs = {
        20079, 20080, 20081,                        -- Spirit of Zanza, Sheen of Zanza, Swiftness of Zanza
        8410, 8411, 8412, 8423, 8424,               -- R.O.I.D.S., Lung Juice, Ground Scorpok Assay, Cerebral Cortex, Gizzard Gum
        12820,                                      -- Winterfall Firewater
        13452, 9206, 9187, 8949, 3390, 2457,        -- Mongoose, Greater Strength, Greater/-/Lesser/Minor Agility
        9179, 9264, 13454, 9155, 21546, 6373, 17708, -- Greater Intellect, Shadow Power, Greater Arcane, Arcane, Holy Power, Fire Power, Frost Power
        3825, 13445, 8951, 3389, 5997,              -- Lesser Fortitude, Greater/-/Lesser/Minor Defense
        13453, 20007, 20004, 3826, 3388, 3382,      -- Brute Force, Mageblood, Major/Mighty/Strong/Weak Troll's Blood
        9088, 9224, 9154, 9233, 6662, 5996, 18294,  -- Gift of Arthas, Demonslaying, Detect Undead, Detect Demon, Giant Growth, Water Breathing, Greater Water Breathing
        2454, 3391, 3383, 2458, 8529,               -- Lion's Strength, Ogre's Strength, Wisdom, Minor Fortitude, Noggenfogger
    },
    protection = {
        6049, 13457, 6050, 13456, 6052, 13458, 6048, 13459, 13461, 6051, -- Fire, Frost, Nature, Shadow (+Greater), Greater Arcane, Holy
        5634, 20008, 9030, 13462, 13455,            -- Free Action, Living Action, Restorative, Purification, Greater Stoneshield
    },
    scrolls = {
        3012, 1477, 4425, 10309, 955, 2290, 4419, 10308, 3013, 1478, 4421, 10305,
        1181, 1712, 4424, 10306, 1180, 1711, 4422, 10307, 954, 2289, 4426, 10310,
    },
    bandages = { 1251, 2581, 3530, 3531, 6450, 6451, 8544, 8545, 14529, 14530 },
    hearthstone = { 6948 },
    -- shortcut: IDs only, Forever's own oils and stones stay out; add them when reported.
    weapon = {
        2862, 2863, 2871, 7964, 12404, 18262, 23122, 23528, 23529, -- Sharpening stones: Rough .. Elemental, Consecrated, Fel, Adamantite
        3239, 3240, 3241, 7965, 12643, 28420, 28421, -- Weightstones: Rough .. Dense, Fel, Adamantite
        20744, 20746, 20750, 20749, 22522, 23123,    -- Wizard oils: Minor .. Brilliant, Superior, Blessed
        20745, 20747, 20748, 22521,                  -- Mana oils: Minor, Lesser, Brilliant, Superior
        3824, 3829,                                  -- Shadow Oil, Frost Oil
        -- shortcut: poison IDs from memory, not yet checked with /fcon ids.
        6947, 6949, 6950, 8926, 8927, 8928,          -- Instant Poison I .. VI
        2892, 2893, 8984, 8985, 20844,               -- Deadly Poison I .. V
        3775, 3776,                                  -- Crippling Poison I, II
        5237, 6951, 9186,                            -- Mind-numbing Poison I .. III
        10918, 10920, 10921, 10922,                  -- Wound Poison I .. IV
    },
    -- shortcut: IDs from memory, not yet checked with /fcon ids; Engineering devices are no consumables.
    other = { 7148, 18587 },                         -- Goblin Jumper Cables, Goblin Jumper Cables XL
}

-- Spells with a button of their own, shown only when the character knows them.
-- A table lists the ranks, lowest first: the highest known rank is used.
Items.SPELLS = {
    hearthstone = { 556 },                          -- Astral Recall (Shaman)
    other = { 20577 },                              -- Cannibalize (Undead)
    -- shortcut: rank IDs from memory, not yet checked in game.
    weapon = {                                      -- Shaman weapon imbues, main hand only
        { 8017, 8018, 8019, 10399, 16314, 16315, 16316 }, -- Rockbiter Weapon
        { 8024, 8027, 8030, 16339, 16341, 16342 },  -- Flametongue Weapon
        { 8033, 8038, 10456, 16355, 16356 },        -- Frostbrand Weapon
        { 8232, 8235, 10486, 16362 },               -- Windfury Weapon
    },
}

-- Conjured items go first: they vanish when you log out long enough.
Items.CONJURED = {}
for _, id in ipairs({
    5350, 2288, 2136, 3772, 8077, 8078, 8079,       -- Conjured Water .. Crystal Water
    5349, 1113, 1114, 1487, 8075, 8076,             -- Conjured Muffin .. Cinnamon Roll
    5514, 5513, 8007, 8008,                         -- mana gems
    5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013,
}) do Items.CONJURED[id] = true end

-- Buff food the automatic choice never takes.
Items.BUFF_FOOD = {}
for _, id in ipairs({
    21023, 20452, 13928, 13931, 18254, 12218, 21072, 21217, 18045, 12216, 12215, 6888, 2680, 13929, 13927,
}) do Items.BUFF_FOOD[id] = true end

Items.CATEGORY = {}
for cat, ids in pairs(Items.LISTS) do
    for _, id in ipairs(ids) do
        local cats = Items.CATEGORY[id] or {}
        cats[#cats + 1] = cat
        Items.CATEGORY[id] = cats
    end
end
-- Two lists: the category order decides the order of the result.
local rank = {}
for i, cat in ipairs(ns.Settings.CATEGORIES) do rank[cat] = i end
for _, cats in pairs(Items.CATEGORY) do
    table.sort(cats, function(a, b) return rank[a] < rank[b] end)
end
