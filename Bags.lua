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

-- Every bag slot (with the reagent bag): fn(id, info).
local function eachBagItem(fn)
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID then fn(info.itemID, info) end
        end
    end
end

function Bags.Scan()
    local byCat, seen = { raidBuffs = {} }, {}
    local custom = {}
    for _, cat in ipairs(ns.Settings.CUSTOM) do
        for _, id in ipairs(ns.Settings.CustomItems(cat)) do
            custom[id] = custom[id] or {}
            table.insert(custom[id], cat)
        end
    end
    local mage = select(2, UnitClass("player")) == "MAGE"
    for _, cat in ipairs(ns.Settings.CATEGORIES) do byCat[cat] = {} end
    eachBagItem(function(id, info)
        if not seen[id] then
            seen[id] = true
            local cats = ns.Classify.Of(id)
            -- Forever's mage scrolls need the Comprehension skill: of no use to other classes.
            if cats[1] == "scrolls" and not mage and ns.Classify.NeedsSkill(id) then cats = {} end
            -- A custom slot takes any item, and the item keeps its own category too.
            for _, cat in ipairs(custom[id] or {}) do cats[#cats + 1] = cat end
            if #cats > 0 or ns.RaidBuffs.items[id] then
                local entry = newEntry(id, info)
                -- Only real bag entries, before the bar adds spells and equipped items.
                if ns.RaidBuffs.items[id] or entry.buffFood then
                    table.insert(byCat.raidBuffs, entry)
                end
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
    end)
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

-- An item ID from an ID, a name, or a link (pasted). The client only knows the names of
-- items it has loaded: shortcut: a name works for items in the bags (or cached), else the ID is needed.
function Bags.Resolve(text)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if text == "" then return nil end
    local id = tonumber(text:match("item:(%d+)") or text:match("^#?(%d+)$"))
    if id then return C_Item.GetItemInfoInstant(id) and id or nil end
    local want, found = text:lower(), nil
    eachBagItem(function(bagID, info)
        local name = info.itemName or C_Item.GetItemInfo(bagID)
        if not found and name and name:lower() == want then found = bagID end
    end)
    if found then return found end
    local ok, cached = pcall(C_Item.GetItemInfoInstant, text)
    return ok and type(cached) == "number" and cached or nil
end

-- Adds an item to a custom slot (switching the slot on); false when the text names no item.
function Bags.AddCustom(cat, text)
    local id = Bags.Resolve(text)
    if not id then
        ns.Print(ns.L.CUSTOM_NOT_FOUND:format(tostring(text)))
        return false
    end
    local ids = ns.Settings.CustomItems(cat)
    for _, have in ipairs(ids) do if have == id then return true end end
    ids[#ids + 1] = id
    -- Switch on first: the items change is what refreshes the options window.
    if not ns.Settings.Get("show_" .. cat) then ns.Settings.Set("show_" .. cat, true) end
    ns.Settings.SetCustomItems(cat, ids)
    return true
end

function Bags.RemoveCustom(cat, id)
    local ids = ns.Settings.CustomItems(cat)
    for i, have in ipairs(ids) do
        if have == id then table.remove(ids, i); return ns.Settings.SetCustomItems(cat, ids) end
    end
end

-- The name to show for an item; asks the client once to load one it does not know yet.
local requested = {}
function Bags.ItemName(id)
    local name = C_Item.GetItemInfo(id)
    if name then return name end
    if not requested[id] and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    requested[id] = true
    return "item:" .. id
end
