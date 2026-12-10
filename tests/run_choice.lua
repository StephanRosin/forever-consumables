-- Bag scan and the automatic choice.
local M = dofile("mock.lua")
print("Bags and choice")
M.spells = { [433] = "Food", [430] = "Drink", [441] = "Healing Potion" }
M.items = {
    [118] = { name = "Minor Healing Potion", spell = "Healing Potion", minLevel = 1, itemLevel = 5, icon = 1 },
    [929] = { name = "Healing Potion", spell = "Healing Potion", minLevel = 12, itemLevel = 22, icon = 2 },
    [13446] = { name = "Major Healing Potion", spell = "Healing Potion", minLevel = 45, itemLevel = 55, icon = 3 },
    [5512] = { name = "Minor Healthstone", minLevel = 0, itemLevel = 1, icon = 4 },
    [4599] = { name = "Cured Ham Steak", spell = "Food", minLevel = 35, itemLevel = 45, icon = 5 },
    [21023] = { name = "Dirge's Chops", spell = "Food", minLevel = 55, itemLevel = 65, icon = 6 },
    [8079] = { name = "Conjured Crystal Water", spell = "Drink", minLevel = 55, itemLevel = 65, icon = 7 },
    [8766] = { name = "Morning Glory Dew", spell = "Drink", minLevel = 45, itemLevel = 55, icon = 8 },
    [20520] = { name = "Dark Rune", minLevel = 0, itemLevel = 1, icon = 9 },
    [12451] = { name = "Juju Power", minLevel = 0, itemLevel = 1, icon = 10 },
    [4390] = { name = "Iron Grenade", classID = 7, minLevel = 0, itemLevel = 1, icon = 11 },   -- no category of its own
    [9999] = { name = "Far Away Thing", classID = 7, icon = 12 },                              -- known, not in the bags
}
M.bags = { [118] = 4, [929] = 2, [13446] = 1, [4599] = 10, [21023] = 3, [8079] = 20, [8766] = 5, [20520] = 2, [12451] = 3, [4390] = 6 }
local ns = M.LoadAddon()
local B, C = ns.Bags, ns.Choice

M.level = 30
local scan = B.Scan()
M.check("every category present", scan.flasks ~= nil and #scan.flasks, 0)
M.check("healing entries", #scan.healing, 3)
M.check("sorted by name", scan.healing[1].name, "Healing Potion")
M.check("count", scan.food[1].count, 10)
M.check("conjured flag", scan.drink[1].conjured, true)
M.check("buff food flag", scan.food[2].buffFood, true)

M.check("conjured category off by default", #scan.conjured, 0)
ns.Settings.Set("show_conjured", true)
local own = B.Scan()
M.check("conjured: in its own category", own.conjured[1] and own.conjured[1].id, 8079)
M.check("conjured: no longer under drink", #own.drink, 1)
ns.Settings.Set("show_conjured", false)

M.check("runes under mana by default", scan.mana[1] and scan.mana[1].id, 20520)
M.check("juju under elixirs by default", scan.elixirs[1] and scan.elixirs[1].id, 12451)
M.check("runes and juju buttons off by default", #scan.runes + #scan.juju, 0)
ns.Settings.Set("show_runes", true)
ns.Settings.Set("show_juju", true)
own = B.Scan()
M.check("runes: own button", own.runes[1] and own.runes[1].id, 20520)
M.check("runes: no longer under mana", #own.mana, 0)
M.check("juju: own button", own.juju[1] and own.juju[1].id, 12451)
M.check("juju: no longer under elixirs", #own.elixirs, 0)
ns.Settings.Set("show_runes", false)
ns.Settings.Set("show_juju", false)

M.check("hearthstone own category", #scan.hearthstone, 0)
M.check("unknown spell not listed", #scan.other, 0)
M.known, M.spells[20577] = { [20577] = true }, "Cannibalize"
M.items[6948], M.bags[6948] = { name = "Hearthstone", classID = 15, icon = 9 }, 1
scan = B.Scan()
M.check("hearthstone listed", scan.hearthstone[1] and scan.hearthstone[1].id, 6948)
M.check("known spell in other", scan.other[1] and scan.other[1].name, "Cannibalize")
M.check("spell entry flagged", scan.other[1].spell, true)
M.check("spell chosen automatically", C.Best(scan.other, 30).id, 20577)
M.known, M.spells[20577], M.items[6948], M.bags[6948] = nil, nil, nil, nil
-- Ranked spells: the highest known rank, one entry per spell.
M.known = { [8017] = true, [8018] = true, [8019] = true }
M.spells[8017], M.spells[8018], M.spells[8019] = "Rockbiter Weapon", "Rockbiter Weapon", "Rockbiter Weapon"
scan = B.Scan()
M.check("ranks: one entry", #scan.weapon, 1)
M.check("ranks: highest known", scan.weapon[1].id, 8019)
M.known, M.spells[8017], M.spells[8018], M.spells[8019] = nil, nil, nil, nil
M.check("best: highest usable level", C.Best(scan.healing, 30).id, 929)
M.level = 60
scan = B.Scan()
M.check("best at 60", C.Best(scan.healing, 60).id, 13446)
M.check("conjured first", C.Best(scan.drink, 60).id, 8079)
M.check("buff food never automatic", C.Best(scan.food, 60).id, 4599)
M.check("only buff food: none", C.Best({ scan.food[2] }, 60), nil)

-- Buff food while not Well Fed; plain food stays the fallback.
M.check("buff first: buff food", C.Best(scan.food, 60, true).id, 21023)
M.check("buff first: too high a level", C.Best(scan.food, 50, true).id, 4599)
M.check("buff first: only plain food", C.Best({ scan.food[1] }, 60, true).id, 4599)
M.check("buff first: not for a hand choice", C.Resolve(scan.food, 4599, 60, true).id, 4599)
C_UnitAuras = { GetAuraDataBySpellName = function(unit, name) return unit == "player" and name == M.aura and {} or nil end }
M.spells[19705] = "Well Fed"
ns.Classify.Reset()
M.check("not well fed", ns.Classify.IsWellFed(), false)
M.aura = "Well Fed"
M.check("well fed", ns.Classify.IsWellFed(), true)
M.aura, M.spells[19705], C_UnitAuras = nil, nil, nil
ns.Classify.Reset()

-- The two options of the automatic choice. 8766 is the lower, unconjured drink.
ns.Settings.Set("autoWorst", true)
M.check("worst: lowest level", C.Best(scan.healing, 60).id, 118)
M.check("worst: conjured still first", C.Best(scan.drink, 60).id, 8079)
M.check("worst: never too high a level", C.Best(scan.healing, 1).id, 118)
M.check("worst: buff food never automatic", C.Best(scan.food, 60).id, 4599)
ns.Settings.Set("conjuredFirst", false)
M.check("worst, conjured not first", C.Best(scan.drink, 60).id, 8766)
ns.Settings.Set("autoWorst", false)
local lowConjured = { { id = 1, conjured = true, minLevel = 5, itemLevel = 5 }, { id = 2, conjured = false, minLevel = 50, itemLevel = 50 } }
M.check("best, conjured not first", C.Best(lowConjured, 60).id, 2)
ns.Settings.Set("conjuredFirst", true)
M.check("best, conjured first even when lower", C.Best(lowConjured, 60).id, 1)

-- Conjured by tooltip: Forever's own items stand in no list.
ITEM_CONJURED = "Conjured Item"
local tooltipCalls = 0
C_TooltipInfo = { GetItemByID = function(id)
    tooltipCalls = tooltipCalls + 1
    return { lines = { { leftText = "Item" }, { leftText = id == 4599 and ITEM_CONJURED or "Other" } } }
end }
ns.Classify.Reset()
M.check("tooltip: conjured", ns.Classify.IsConjured(4599), true)
M.check("tooltip: not conjured", ns.Classify.IsConjured(8766), false)
M.check("list needs no tooltip", ns.Classify.IsConjured(8079), true)
ns.Classify.IsConjured(4599)
M.check("tooltip asked once per item", tooltipCalls, 2)
C_TooltipInfo = nil
ns.Classify.Reset()

-- A chosen item while in the bags; automatic otherwise.
local e, chosen = C.Resolve(scan.healing, 118, 60)
M.check("chosen used", e.id, 118)
M.check("chosen flag", chosen, true)
e, chosen = C.Resolve(scan.healing, 99999, 60)
M.check("gone: automatic", e.id, 13446)
M.check("gone: not chosen", chosen, false)

C.Set("healing", 118)
M.check("stored per character", ns.CharDB().choice.healing, 118)
M.check("get", C.Get("healing"), 118)
C.Set("healing", nil)
M.check("back to automatic", C.Get("healing"), nil)

-- Custom slots: any item, added by name, ID or link, shown under its own category too.
local S = ns.Settings
local printed = {}
ns.Print = function(msg) printed[#printed + 1] = msg end
M.check("custom off by default", S.Get("show_custom1"), false)
M.check("grenade in no category", B.Scan().custom1[1], nil)
M.check("add by name, any case", B.AddCustom("custom1", "  iron GRENADE "), true)
M.check("adding switches the slot on", S.Get("show_custom1"), true)
M.check("add by link", B.AddCustom("custom1", "|cffffffff|Hitem:12451::::|h[Juju Power]|h|r"), true)
M.check("add by ID", B.AddCustom("custom1", "9999"), true)
M.check("no duplicate", B.AddCustom("custom1", "4390"), true)
M.check("stored", S.Get("items_custom1"), "4390,12451,9999")
M.check("unknown name refused", B.AddCustom("custom1", "Nothing Like This"), false)
M.check("unknown name told", printed[1] ~= nil and printed[1]:find("Nothing Like This", 1, true) ~= nil, true)
M.check("unknown ID refused", B.AddCustom("custom1", "123456"), false)
local cs = B.Scan()
M.check("custom: bag items only", #cs.custom1, 2)
M.check("custom: grenade", cs.custom1[1].id, 4390)
M.check("juju keeps its own category", cs.elixirs[1] and cs.elixirs[1].id, 12451)
M.check("item name for the list", B.ItemName(9999), "Far Away Thing")
M.check("unknown item shows its ID", B.ItemName(424242), "item:424242")
B.RemoveCustom("custom1", 12451)
M.check("removed", S.Get("items_custom1"), "4390,9999")
S.Set("items_custom1", "4390;x,,abc 9999")
M.check("junk in imported text dropped", table.concat(S.CustomItems("custom1"), ","), "4390,9999")
S.Set("items_custom1", "")

M.done()
