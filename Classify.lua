--[[---------------------------------------------------------------------------
Classify.lua -- an item's categories. Many Classic consumables carry the
subclass "Consumable" (0), so the subclass alone cannot sort them. In order:
the hand-made lists (Data/Items.lua), the use spell's name compared with
reference spells in the client's language (Food, Drink, Refreshment,
Healing Potion, Restore Mana, First Aid), then the subclass. Any other
potion goes to "potions", so new potions show without a list update.
-----------------------------------------------------------------------------]]

local ADDON, ns = ...
local Items = ns.Items

local Classify = {}
ns.Classify = Classify

Classify.SPELLS = { food = 433, drink = 430, refreshment = 167152, healingPotion = 441, restoreMana = 437,
    firstAid = 746, wellFed = 19705 }

-- Retail-style consumable subclasses; Forever's data uses them (checked
-- with /fcon scan: potions 1, food and drink 5).
local QUEST_CLASS = 12   -- Enum.ItemClass.Questitem
local SUBCLASS = { [1] = "potions", [2] = "elixirs", [3] = "flasks", [4] = "scrolls", [5] = "food", [7] = "bandages" }

local names, cache = nil, {}

-- The reference names, and whether all of them resolved. The client may
-- not know some spells right after login; a table with holes is not kept,
-- so the next call asks again.
local function Names()
    if names then return names, true end
    local found, complete = {}, true
    for key, id in pairs(Classify.SPELLS) do
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or nil
        found[key] = name
        if not name then complete = false end
    end
    if complete then names = found end
    return found, complete
end

local conjured, needsSkill = {}, {}

function Classify.Reset() names, cache, conjured, needsSkill = nil, {}, {}, {} end

local BY_SPELL = {
    { "refreshment", { "food", "drink" } },
    { "food", { "food" } },
    { "drink", { "drink" } },
    { "healingPotion", { "healing" } },
    { "restoreMana", { "mana" } },
    { "firstAid", { "bandages" } },
}

local function copy(t) local c = {} for i, v in ipairs(t) do c[i] = v end return c end

local function compute(id)
    if Items.CATEGORY[id] then return copy(Items.CATEGORY[id]), true end
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
    local spell = C_Item.GetItemSpell(id)
    -- An item the client has not loaded yet reports no spell: water would pass as food.
    local complete = spell ~= nil or not C_Item.IsItemDataCachedByID or C_Item.IsItemDataCachedByID(id)
    -- Only quest items with a use effect; every trinket, the slot menu also swaps passive ones.
    if classID == QUEST_CLASS then return spell and { "quest" } or {}, complete end
    if equipLoc == "INVTYPE_TRINKET" then return { "trinket1", "trinket2" }, true end
    if classID ~= 0 then return {}, classID ~= nil end
    if spell then
        local n
        n, complete = Names()
        for _, rule in ipairs(BY_SPELL) do
            if n[rule[1]] and spell == n[rule[1]] then return copy(rule[2]), true end
        end
    end
    -- Without all reference names the subclass guess may be wrong: not final.
    local cat = SUBCLASS[subclassID]
    if cat then return { cat }, complete end
    return {}, spell ~= nil and complete
end

-- Cached once the client knows the item well enough to decide.
function Classify.Of(id)
    if cache[id] then return copy(cache[id]) end
    local cats, sure = compute(id)
    if sure then cache[id] = cats end
    return copy(cats)
end

-- Listed, or its tooltip says "Conjured Item": Forever adds items no list knows.
-- A sell price of 0 would not do, unsellable quest and event food has that too.
function Classify.IsConjured(id)
    if Items.CONJURED[id] then return true end
    if conjured[id] ~= nil then return conjured[id] end
    local tooltip = C_TooltipInfo and C_TooltipInfo.GetItemByID(id)
    local found = false
    for _, line in ipairs(tooltip and tooltip.lines or {}) do
        if line.leftText == ITEM_CONJURED then found = true end
    end
    -- An item the client has not loaded yet has an empty tooltip: ask again.
    if C_Item.IsItemDataCachedByID(id) then conjured[id] = found end
    return found
end

local function skillPattern(format)
    -- Strip argument positions before escaping '$' so Lua never reads %1 as a capture.
    local pattern = format:gsub("%%%d+%$([sd])", "%%%1")
    -- Escape all pattern characters, then expand only the escaped placeholders.
    pattern = pattern:gsub("[%%%(%)%.%-%+%*%?%[%]%^%$]", "%%%0")
    return "^" .. pattern:gsub("%%%%([sd])", { s = ".+", d = "%d+" }) .. "$"
end

-- The tooltip names a skill the item requires ("Requires Comprehension (175)").
function Classify.NeedsSkill(id)
    if needsSkill[id] ~= nil then return needsSkill[id] end
    local pattern = skillPattern(ITEM_MIN_SKILL or "Requires %s (%d)")
    local tooltip = C_TooltipInfo and C_TooltipInfo.GetItemByID(id)
    local found = false
    for _, line in ipairs(tooltip and tooltip.lines or {}) do
        if type(line.leftText) == "string" and line.leftText:find(pattern) then found = true end
    end
    if C_Item.IsItemDataCachedByID(id) then needsSkill[id] = found end
    return found
end

function Classify.IsWellFed()
    local wellFed = Names().wellFed
    return wellFed ~= nil and C_UnitAuras.GetAuraDataBySpellName("player", wellFed, "HELPFUL") ~= nil
end

-- Listed, or its use spell's text names the "Well Fed" buff.
function Classify.IsBuffFood(id)
    if Items.BUFF_FOOD[id] then return true end
    local _, spellID = C_Item.GetItemSpell(id)
    local wellFed = Names().wellFed
    if not spellID or not wellFed then return false end
    local desc = C_Spell.GetSpellDescription(spellID)
    return type(desc) == "string" and desc:lower():find(wellFed:lower(), 1, true) ~= nil
end
