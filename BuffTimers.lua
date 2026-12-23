-- Buff time belongs to the item on the button, independent of the Watcher's
-- role and overlap rules. Several buttons can point to the same aura.
local _, ns = ...
local Timers = {}
ns.BuffTimers = Timers

local tracked, expires = {}, {}
local nextTick
local TICK_SECONDS = 1
local FONT_SIZE, LABEL_GAP, MAX_MINUTES = 11, 3, 99
local FONT = ns.Media.FontPath("DEFAULT")

local function auraFor(entry)
    if not entry or entry.spell or entry.slot then return end
    -- Food in particular grants a different aura from its use spell.
    local aura = ns.RaidBuffs.itemAura[entry.id]
    if aura then return aura end
    local _, spell = C_Item.GetItemSpell(entry.id)
    return spell
end

local function compact(seconds)
    if seconds < 60 then return seconds .. "s" end
    if seconds > MAX_MINUTES * 60 then return math.ceil(seconds / 3600) .. "h" end
    return math.ceil(seconds / 60) .. "m"
end

local function paint(now)
    nextTick = nil
    for b, id in pairs(tracked) do
        local left = math.ceil((expires[id] or 0) - now)
        local label = b.buffTime
        if left > 0 then
            label:SetText(("%d:%02d"):format(math.floor(left / 60), left % 60))
            if label:GetStringWidth() + LABEL_GAP > b:GetWidth() then label:SetText(compact(left)) end
            if left < ns.RaidWatch.WARNING then label:SetTextColor(1, 0.74, 0.23)
            else label:SetTextColor(0.45, 1, 0.65) end
            nextTick = now + TICK_SECONDS
        else
            label:SetText("")
        end
    end
end

local function secret(v) return issecretvalue and issecretvalue(v) end

local function restricted()
    return C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
end

local function refresh()
    if not next(tracked) then return end
    expires = {}
    if not restricted() then
        for _, aura in ipairs(C_UnitAuras.GetUnitAuras("player", "HELPFUL") or {}) do
            local id, t = aura.spellId, aura.expirationTime
            if not secret(id) and id and not secret(t) and t and t > (expires[id] or 0) then
                expires[id] = t
            end
        end
    end
    paint(GetTime())
end

local function tick()
    if not nextTick then return end
    local now = GetTime()
    if now < nextTick then return end
    -- Restrictions can start after PLAYER_REGEN_DISABLED, without a new aura.
    if restricted() then expires = {} end
    paint(now)
end

-- Only a full bar refresh (out of combat) binds items and positions labels.
function Timers.Bind(bar, buttons, enabled, size)
    tracked = {}
    local fontSize = math.min(FONT_SIZE, math.floor(size * 0.4))
    for _, b in pairs(buttons) do
        local id = enabled and auraFor(b.entry)
        if id then
            if not b.buffTime then
                b.buffTime = b:CreateFontString(nil, "OVERLAY")
                b.buffTime:SetPoint("TOP", b, "BOTTOM", 0, -1)
            end
            b.buffTime:SetFont(FONT, fontSize, "OUTLINE")
            tracked[b] = id
        elseif b.buffTime then
            b.buffTime:SetText("")
        end
    end
    bar:SetScript("OnUpdate", next(tracked) and tick or nil)
    refresh()
end

ns.On("UNIT_AURA", function(unit) if unit == "player" then refresh() end end)
ns.On("PLAYER_REGEN_DISABLED", refresh)
ns.On("PLAYER_REGEN_ENABLED", refresh)
