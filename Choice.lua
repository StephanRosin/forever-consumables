--[[---------------------------------------------------------------------------
Choice.lua -- which item a category's button uses. By hand (stored per
character) while that item is in the bags, otherwise the best one: usable at
your level, conjured first, then the higher required level, then the higher
item level. Two settings change this: "conjuredFirst" off lets conjured items
compete by level alone, "autoWorst" takes the lowest level instead of the
highest. Buff food is never chosen automatically, except with "buffFoodUnfed"
while you lack Well Fed: then it comes first, plain food is the fallback.
The hearthstone button takes whatever is ready first (Choice.Readiest).
-----------------------------------------------------------------------------]]

local ADDON, ns = ...

local Choice = {}
ns.Choice = Choice

local function higher(a, b)
    if a.minLevel ~= b.minLevel then return a.minLevel > b.minLevel end
    if a.itemLevel ~= b.itemLevel then return a.itemLevel > b.itemLevel end
    return a.id > b.id
end

function Choice.Best(list, level, buffFirst)
    local conjuredFirst, worst = ns.Settings.Get("conjuredFirst"), ns.Settings.Get("autoWorst")
    local function better(a, b)
        if buffFirst and not a.buffFood ~= not b.buffFood then return a.buffFood end
        if conjuredFirst and a.conjured ~= b.conjured then return a.conjured end
        if worst then return higher(b, a) end
        return higher(a, b)
    end
    local best
    for _, e in ipairs(list) do
        if (buffFirst or not e.buffFood) and (e.minLevel or 0) <= level and (not best or better(e, best)) then best = e end
    end
    return best
end

-- Seconds until an entry is ready (0: ready, the global cooldown counts as
-- ready); nil while the client keeps the cooldown secret (in combat).
local function secret(v) return issecretvalue and issecretvalue(v) end
function Choice.Remaining(e)
    local start, duration
    if e.spell then
        local cd = C_Spell.GetSpellCooldown(e.id)
        if not cd or secret(cd.startTime) or secret(cd.duration) or secret(cd.isOnGCD) then return nil end
        if cd.isOnGCD then return 0 end
        start, duration = cd.startTime, cd.duration
    else
        start, duration = C_Container.GetItemCooldown(e.id)
        if secret(start) or secret(duration) then return nil end
    end
    return math.max(0, (start or 0) + (duration or 0) - GetTime())
end

-- Hearthstone category (GitHub #2, idea and first version jeremyregnerus):
-- the entry ready first, a spell (Astral Recall, 15 min) before the
-- Hearthstone when both are; nil when a cooldown is secret.
function Choice.Readiest(list)
    local best, bestLeft
    for _, e in ipairs(list) do
        local left = Choice.Remaining(e)
        if not left then return nil end
        if not best or left < bestLeft or (left == bestLeft and e.spell and not best.spell) then
            best, bestLeft = e, left
        end
    end
    return best
end

function Choice.Resolve(list, chosenID, level, buffFirst, cat)
    if chosenID then
        for _, e in ipairs(list) do
            if e.id == chosenID then return e, true end
        end
    end
    if cat == "hearthstone" then
        local best = Choice.Readiest(list)
        if best then return best, false end
    end
    return Choice.Best(list, level, buffFirst), false
end

function Choice.Get(cat)
    local choice = ns.CharDB().choice
    return choice and choice[cat]
end

-- nil: automatic.
function Choice.Set(cat, id)
    local db = ns.CharDB()
    db.choice = db.choice or {}
    db.choice[cat] = id
end
