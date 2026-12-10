--[[---------------------------------------------------------------------------
Bags.lua -- the consumables in the bags, per category. One entry per item
ID with its total count over all bags; an item of two categories stands in
both lists. Known spells of Items.SPELLS join their category (no count).
-----------------------------------------------------------------------------]]

local ADDON, ns = ...

local Bags = {}
ns.Bags = Bags

Bags.TRINKET_SLOTS = { trinket1 = 13, trinket2 = 14 }   -- INVSLOT_TRINKET1/2

local function newEntry(id, info)
    local name, _, _, itemLevel, minLevel = C_Item.GetItemInfo(id)
    return {
        id = id,
        name = name or info.itemName or ("item:" .. id),
        icon = info.iconFileID,
        count = C_Item.GetItemCount(id) or 0,
        minLevel = minLevel or 0,
        itemLevel = itemLevel or 0,
        conjured = ns.Classify.IsConjured(id),
        buffFood = ns.Classify.IsBuffFood(id),
    }
end

function Bags.Scan()
    local byCat, seen = {}, {}
    local mage = select(2, UnitClass("player")) == "MAGE"
    for _, cat in ipairs(ns.Settings.CATEGORIES) do byCat[cat] = {} end
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do   -- with the reagent bag
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id and not seen[id] then
                seen[id] = true
                local cats = ns.Classify.Of(id)
                -- Forever's mage scrolls need the Comprehension skill: of no use to other classes.
                if cats[1] == "scrolls" and not mage and ns.Classify.NeedsSkill(id) then cats = {} end
                if #cats > 0 then
                    local entry = newEntry(id, info)
                    local conjured = entry.conjured and ns.Settings.Get("show_conjured")
                    for _, cat in ipairs(cats) do
                        -- Conjured food and water (also both at once) stand once in their own category.
                        if conjured and (cat == "food" or cat == "drink") then cat = "conjured" end
                        -- Runes and Juju keep their old place until their own button is on.
                        if cat == "runes" and not ns.Settings.Get("show_runes") then cat = "mana" end
                        if cat == "juju" and not ns.Settings.Get("show_juju") then cat = "elixirs" end
                        if byCat[cat][#byCat[cat]] ~= entry then table.insert(byCat[cat], entry) end
                    end
                end
            end
        end
    end
    byCat.elixirs2 = byCat.elixirs
    -- The trinket worn in each slot heads its list; the bag ones can replace it.
    for cat, slot in pairs(Bags.TRINKET_SLOTS) do
        local id = GetInventoryItemID("player", slot)
        if id then
            local entry = newEntry(id, { iconFileID = GetInventoryItemTexture("player", slot) })
            entry.slot = slot
            table.insert(byCat[cat], 1, entry)
        end
    end
    for cat, ids in pairs(ns.Items.SPELLS) do
        for _, ranks in ipairs(ids) do
            local id
            for _, r in ipairs(type(ranks) == "table" and ranks or { ranks }) do
                if C_SpellBook.IsSpellKnown(r) then id = r end
            end
            if id then
                table.insert(byCat[cat], { id = id, spell = true, name = C_Spell.GetSpellName(id) or ("spell:" .. id),
                    icon = C_Spell.GetSpellTexture(id), minLevel = 0, itemLevel = 0, conjured = false })
            end
        end
    end
    for _, list in pairs(byCat) do
        table.sort(list, function(a, b)
            if (a.slot ~= nil) ~= (b.slot ~= nil) then return a.slot ~= nil end
            return a.name < b.name
        end)
    end
    return byCat
end
