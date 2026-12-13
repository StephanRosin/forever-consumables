--[[---------------------------------------------------------------------------
Choice.lua -- which item a category's button uses. By hand (stored per
character) while that item is in the bags, otherwise the best one: usable at
your level, conjured first, then the higher required level, then the higher
item level. Two settings change this: "conjuredFirst" off lets conjured items
compete by level alone, "autoWorst" takes the lowest level instead of the
highest. Buff food is never chosen automatically, except with "buffFoodUnfed"
while you lack Well Fed: then it comes first, plain food is the fallback.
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

-- Prefer Astral Recall when ready, otherwise use Hearthstone.
function Choice.BestHearthstone(list)
    local astral, hearthstone

    for _, e in ipairs(list) do
        if e.spell and e.id == 556 then
            astral = e
        elseif not e.spell and e.id == 6948 then
            hearthstone = e
        end
    end

    if not astral then return hearthstone end
    if not hearthstone then return astral end

    local cd = C_Spell.GetSpellCooldown(astral.id)
	local astralRemaining = 0

	-- Defer selection while cooldown values are restricted.
	if not cd then return nil end

	if issecretvalue and (
		issecretvalue(cd.startTime) or
		issecretvalue(cd.duration) or
		issecretvalue(cd.isOnGCD)
	) then
		return nil
	end

	if not cd.isOnGCD then
		astralRemaining = math.max(
			0, cd.startTime + cd.duration - GetTime()
		)
	end

	local start, duration = C_Container.GetItemCooldown(hearthstone.id)

	-- Item cooldown values may also be restricted.
	if issecretvalue and (
		issecretvalue(start) or
		issecretvalue(duration)
	) then
		return nil
	end

	local hearthRemaining = math.max(
		0, (start or 0) + (duration or 0) - GetTime()
	)

    if astralRemaining == 0 then return astral end
    if hearthRemaining == 0 then return hearthstone end

    -- Both on cooldown: select whichever is ready first.
    if astralRemaining <= hearthRemaining then
        return astral
    end

    return hearthstone
end

function Choice.Resolve(list, chosenID, level, buffFirst, cat)
    if chosenID then
        for _, e in ipairs(list) do
            if e.id == chosenID then return e, true end
        end
    end
    if cat == "hearthstone" then
        local best = Choice.BestHearthstone(list)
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
