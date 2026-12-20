-- Raid reminders are separate from the bar's manual choices. First account
-- for active effects, then choose compatible items from this bag scan only.
local _, ns = ...
local Data = ns.RaidBuffs
local Watch = { WARNING = 5 * 60 }
ns.RaidWatch = Watch

local function secret(v) return issecretvalue and issecretvalue(v) end

-- Forever TalentTab order. A client without a primary tree may still
-- report the points in each tree of the active talent group.
local trees = {
    WARRIOR = {"physical", "physical", "tank"},
    PALADIN = {"heal", "tank", "physical"},
    PRIEST = {"heal", "heal", "spell"},
    SHAMAN = {"spell", "physical", "heal"},
    DRUID = {"spell", "physical", "heal"},
}
local damage = { MAGE="spell", WARLOCK="spell", PRIEST="spell" }
local roles = { TANK="tank", HEALER="heal" }

local function specialization()
    local api = C_SpecializationInfo
    if not api or not api.GetSpecializationInfo then return end
    local ok, index = pcall(api.GetSpecialization)
    if not ok or secret(index) then index = nil end
    local best, bestRole, most = nil, nil, 0
    for i = 1, 3 do
        local valid, _, _, _, _, role, _, points = pcall(api.GetSpecializationInfo, i)
        if not valid then break end
        if secret(role) then role = nil end
        if not secret(points) then
            if i == index and points ~= 0 then return i, role end
            if points and points > most then best, bestRole, most = i, role, points end
        end
    end
    return best, bestRole
end

function Watch.Role()
    local _, class = UnitClass("player")
    local index, specRole = specialization()
    local tree = trees[class] and trees[class][index]
    local dps = (tree == "spell" or tree == "physical") and tree or damage[class] or "physical"
    local override = ns.Settings.Get("watchRole")
    if override ~= "AUTO" then return roles[override] or dps, class end
    local assigned = UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")
    if secret(assigned) then assigned = nil end
    -- Bear and cat share Feral Combat. A raid assignment disambiguates it.
    if class == "DRUID" and index == 2 then
        if assigned == "TANK" or (assigned ~= "DAMAGER" and DRUID_BEAR_FORM and GetShapeshiftFormID
            and GetShapeshiftFormID() == DRUID_BEAR_FORM) then return "tank", class end
        return "physical", class
    end
    if tree then return tree, class end
    local role = specRole and specRole ~= "NONE" and specRole or assigned
    if not role or role == "NONE" then
        if class == "PRIEST" or class == "SHAMAN" or class == "PALADIN" or class == "DRUID" then
            return "heal", class
        end
    end
    return roles[role] or dps, class
end

-- Forever uses separate "Nutritious Food" and "Nutritious Drink" auras.
-- Match their localized names across ranks, as for regular food and Well Fed.
local NUTRITIOUS_FOOD, NUTRITIOUS_DRINK = 1248377, 1249914

-- Keep the longest remaining effect per stat. Unknown durations and class
-- buffs block a recommendation, even if the matching elixir is in the bags.
local function readAuras(now)
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    local active, hidden = {}, {}
    local fed = C_Spell.GetSpellName(ns.Classify.SPELLS.wellFed)
    local food = C_Spell.GetSpellName(ns.Classify.SPELLS.food)
    local meal = C_Spell.GetSpellName(NUTRITIOUS_FOOD)
    local drink = C_Spell.GetSpellName(NUTRITIOUS_DRINK)
    local auras = C_UnitAuras.GetUnitAuras("player", "HELPFUL")
    if not auras then return end
    for _, aura in ipairs(auras) do
        local id = aura.spellId
        if secret(id) then return end
        local blocked = Data.classBuffs[id]
        if blocked then active[blocked] = math.huge end
        local name = not secret(aura.name) and aura.name
        -- A short eating aura would itself trigger the five-minute warning.
        -- Suppress food only for this scan so standing up restores the reminder.
        if name and (name == food or name == meal or name == drink) then active.food = math.huge end
        local keys = Data.auras[id]
        if not keys and fed and name == fed then keys = Data.otherFood.effects end
        if keys then
            local expires = aura.expirationTime
            local left = not secret(expires) and expires and expires > 0 and expires - now or math.huge
            for _, key in ipairs(keys) do active[key] = math.max(active[key] or 0, left) end
            -- During the warning period only offer to renew the actual
            -- crit elixir, never a substitute with the same bonus.
            if left > 0 and Data.critElixirs[id] then
                for auraID, itemID in pairs(Data.critElixirs) do
                    if auraID ~= id then hidden[itemID] = true end
                end
            end
        end
    end
    return active, hidden
end

-- WeaponSlot is zero-based. Secure item actions use inventory slots 16/17.
-- An imbue (e.g. a poison) can coexist with a temporary stone/oil in Forever.
local MAIN_HAND = 16
local sharp = { [0]=true, [1]=true, [6]=true, [7]=true, [8]=true, [15]=true }
local blunt = { [4]=true, [5]=true, [10]=true, [13]=true }
local function weapons(active)
    local hands = {}
    for slot = 0, 1 do
        local item = GetInventoryItemID("player", MAIN_HAND + slot)
        if item then
            local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(item)
            local kind = sharp[sub] and "sharp" or blunt[sub] and "blunt"
            if class == 2 and kind then
                hands[slot] = kind
                for _, enchant in pairs(C_Item.GetWeaponEnchantInfo(slot) or {}) do
                    local t = enchant.enchantType
                    if enchant.hasEnchant and (t == Enum.ItemEnchantType.Temporary or t == Enum.ItemEnchantType.Imbue) then
                        local key = (t == Enum.ItemEnchantType.Imbue and "poison" or "coat") .. slot
                        local ms = enchant.timeLeft
                        active[key] = not secret(ms) and ms and ms > 0 and ms / 1000 or math.huge
                    end
                end
            end
        end
    end
    return hands
end

local function better(a, b)
    if a.score ~= b.score then return a.score > b.score end
    local x, y = a.item, b.item
    if x.itemLevel ~= y.itemLevel then return x.itemLevel > y.itemLevel end
    if x.minLevel ~= y.minLevel then return x.minLevel > y.minLevel end
    if x.id ~= y.id then return x.id > y.id end
    return (a.slot or 0) < (b.slot or 0)
end

local function priority(rule, role, class)
    local scores = rule.scores
    if role == "physical" or role == "spell" then
        return scores[class .. "_" .. role] or scores[class] or scores[role]
    end
    return scores[role]
end

function Watch.Hidden()
    local ids = {}
    for raw in ns.Settings.Get("watchHidden"):gmatch("%d+") do
        local id = tonumber(raw)
        if id > 0 and id < 2147483648 then ids[#ids+1] = id end
    end
    return ids
end

function Watch.HideItem(id, hide)
    local ids = {}
    for _, previous in ipairs(Watch.Hidden()) do
        if previous ~= id then ids[#ids+1] = previous end
    end
    if hide then ids[#ids+1] = id end
    ns.Settings.Set("watchHidden", table.concat(ids, ","))
end

local extras = { alcohol=true, zanza=true, blasted=true, chili=true }
local function category(item, rule)
    if rule.category then return rule.category end
    if rule.weapon then return "weapon" end
    local effect = rule.effects[1]
    if effect == "flask" then return "flasks" end
    if effect == "food" then return "food" end
    if extras[effect] then return "other" end
    local cats = ns.Items.CATEGORY[item.id]
    if cats and (cats[1] == "scrolls" or cats[1] == "juju") then return cats[1] end
    return "elixirs"
end

local function candidates(list, role, class, hands, hidden)
    local out, level = {}, UnitLevel("player")
    for _, id in ipairs(Watch.Hidden()) do hidden[id] = true end
    for _, item in ipairs(list) do
        local rule = Data.items[item.id] or (item.buffFood and Data.otherFood)
        local score = rule and priority(rule, role, class)
        local cat = score and category(item, rule)
        if cat and not hidden[item.id] and ns.Settings.Get("watch_" .. cat)
            and item.count > 0 and item.minLevel <= level and C_Item.IsItemDataCachedByID(item.id) then
            local kind = rule.weapon
            if not kind then
                out[#out+1] = {item=item, score=score, keys=rule.effects, category=cat}
            else
                for slot = 0, 1 do
                    if hands[slot] and (kind == hands[slot] or kind == "stone" or kind == "poison"
                        or (kind == "oil" and slot == 0)) then
                        local key = (kind == "poison" and "poison" or "coat") .. slot
                        out[#out+1] = {item=item, score=score, keys={key}, slot=MAIN_HAND+slot}
                    end
                end
            end
        end
    end
    table.sort(out, better)
    return out
end

function Watch.Missing(list, role, class)
    if #list == 0 or InCombatLockdown() then return {} end
    local active, hidden = readAuras(GetTime())
    if not active then return {} end
    local rows, used = {}, {}
    for _, row in ipairs(candidates(list, role, class, weapons(active), hidden)) do
        local left = 0
        for _, key in ipairs(row.keys) do left = math.max(left, active[key] or 0) end
        local id = row.item.id
        if left < Watch.WARNING and (used[id] or 0) < row.item.count then
            for _, key in ipairs(row.keys) do active[key] = math.huge end
            used[id] = (used[id] or 0) + 1
            row.left = left
            rows[#rows+1] = row
        end
    end
    return rows
end
