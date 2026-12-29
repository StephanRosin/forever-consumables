-- Only the current player's carried consumables. Like Smart Buffs, each
-- reminder is a secure action and only the player's click uses an item.
local _, ns = ...
local Watch, Theme, Style, L = ns.RaidWatch, ns.WatchTheme, ns.Style, ns.L
local Window = {}
ns.WatchWindow = Window

local HEADER, PAD = 29, 8
local MAIN_HAND, REFRESH_SECONDS = 16, 1
local roleLabel = {tank="WATCH_TANK", heal="WATCH_HEALER", spell="WATCH_DAMAGER", physical="WATCH_DAMAGER"}
local frame, ticker, preview, fighting

local function place()
    local pos = ns.CharDB().watchPosition
    frame:ClearAllPoints()
    if pos then
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos.x/frame:GetScale(), pos.y/frame:GetScale())
    else
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30/frame:GetScale(), -210/frame:GetScale())
    end
end

local function stopDrag()
    if not frame.dragging then return end
    frame:StopMovingOrSizing()
    frame.dragging = nil
    frame:SetUserPlaced(false)
    local scale = frame:GetScale()
    ns.CharDB().watchPosition = { x=frame:GetLeft()*scale, y=frame:GetTop()*scale-UIParent:GetTop() }
    place()
end

local function create()
    -- A secure parent also hides the rows if lockdown has already started
    -- by the time PLAYER_REGEN_DISABLED arrives.
    local gate = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
    gate:SetSize(1,1)
    gate:SetPoint("CENTER")
    RegisterStateDriver(gate, "visibility", "[combat][dead] hide; show")
    frame = CreateFrame("Frame", "ForeverConsumablesWatcher", gate)
    frame:Hide()
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetDontSavePosition(true)
    frame.rows = {}
    local header = CreateFrame("Frame", nil, frame)
    frame.header = header
    header:SetPoint("TOPLEFT", PAD-2, -(PAD-2))
    header:SetPoint("TOPRIGHT", -(PAD-2), -(PAD-2))
    header:SetHeight(HEADER)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if not InCombatLockdown() then frame:StartMoving(); frame.dragging = true end
    end)
    header:SetScript("OnDragStop", function() if not InCombatLockdown() then stopDrag() end end)
    frame.title = Style.Text(header, 13, "accent")
    frame.title:SetJustifyH("LEFT")
    frame.title:SetWordWrap(false)
    frame.role = Style.Text(header, 12)
    frame.role:SetPoint("RIGHT", -10, 0)
    frame.empty = Style.Text(frame, 12)
    frame.empty:SetPoint("TOPLEFT", PAD+4, -PAD-HEADER-3)
    frame.empty:SetPoint("RIGHT", -PAD-4, 0)
    frame.empty:SetJustifyH("LEFT")
    Theme.Create(frame)
    place()
end

local function newRow(i)
    local b = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyDown","AnyUp")
    b:SetAttribute("*type2","")
    b:SetScript("PostClick", function(self, button, down)
        if button == "RightButton" and not down and not InCombatLockdown() then
            GameTooltip:Hide()
            Watch.HideItem(self.id, true)
        end
    end)
    b:SetAttribute("type1","item")
    b:SetAttribute("unit1","player")
    b.icon = b:CreateTexture(nil,"ARTWORK")
    b.icon:SetPoint("LEFT", 3, 0)
    b.icon:SetTexCoord(0.07,0.93,0.07,0.93)
    b.cooldown = Style.Text(b, 14)
    b.cooldown:SetPoint("CENTER", b.icon)
    b.cooldown:SetTextColor(1,1,1)
    b.cooldown:Hide()
    b.time = Style.Text(b,12)
    b.time:SetPoint("RIGHT", -5, 0)
    b.label = Style.Text(b,12)
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
    b.label:SetPoint("RIGHT", b.time, "LEFT", -4, 0)
    b.label:SetJustifyH("LEFT")
    b.label:SetWordWrap(false)
    b.hover = Style.Fill(b, "hover", "HIGHLIGHT")
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.id)
        GameTooltip:AddLine(L.WATCH_USE, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.rows[i] = b
    return b
end

-- The one-second buff tick is out of sync with item use. Only run this
-- clock while cooling down, and only repaint when the digit changes.
local function tickCooldown(b)
    local seconds = math.ceil(b.cooldownEnd - GetTime())
    if seconds <= 0 then
        b:SetScript("OnUpdate", nil)
        b.cooldown:Hide()
        b.icon:SetVertexColor(1,1,1)
        b.cooldownSeconds = nil
    elseif seconds ~= b.cooldownSeconds then
        b.cooldownSeconds = seconds
        b.cooldown:SetText(tostring(seconds))
    end
end

local function updateCooldown(b)
    local left = b.elixir and ns.Choice.Remaining(b.elixir) or 0
    if not b.cooldownSeconds then
        if left <= 0 then return end
        b.icon:SetVertexColor(0.35,0.35,0.35)
        b.cooldown:Show()
        b:SetScript("OnUpdate", tickCooldown)
    end
    b.cooldownEnd = GetTime() + left
    tickCooldown(b)
end

local function showRow(i, row)
    local b = frame.rows[i] or newRow(i)
    if b.width ~= frame.width or b.height ~= frame.rowHeight then
        b.width, b.height = frame.width, frame.rowHeight
        b:SetSize(b.width-2*PAD, b.height)
        b.icon:SetSize(b.height-5, b.height-5)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -PAD-HEADER-(i-1)*b.height)
    end
    local item = row.item
    if b.id ~= item.id or b.slot ~= row.slot then
        b.id, b.slot = item.id, row.slot
        b:SetAttribute("item", "item:" .. item.id)
        b:SetAttribute("target-slot", row.slot)
    end
    b.icon:SetTexture(item.icon)
    b.elixir = row.category == "elixirs" and item
    updateCooldown(b)
    if b.ink ~= frame.ink then
        b.ink = frame.ink
        b.label:SetFont(frame.body,frame.size,"")
        b.label:SetTextColor(unpack(frame.ink))
        b.label:SetShadowOffset(0,0)
        b.time:SetFont(frame.body,frame.size,"")
        b.time:SetShadowOffset(0,0)
    end
    local hand = row.slot and (row.slot == MAIN_HAND and L.WATCH_MAIN or L.WATCH_OFF)
    b.label:SetText(hand and (hand .. " · " .. item.name) or item.name)
    if row.left > 0 then
        local seconds = math.max(1,math.floor(row.left))
        b.time:SetTextColor(unpack(frame.warning))
        b.time:SetText(string.format("%d:%02d",math.floor(seconds/60),seconds%60))
    else
        b.time:SetTextColor(unpack(frame.ink))
        b.time:SetText("×" .. item.count)
    end
    b:Show()
end

local function hide()
    if not frame then return end
    stopDrag()
    frame:Hide()
end

local function draw()
    if fighting or InCombatLockdown() then return end
    if UnitIsDeadOrGhost("player") then return hide() end
    local role, class = Watch.Role()
    local rows = Watch.Missing(ns.Bar.ListOf("raidBuffs"), role, class)
    if #rows == 0 and not preview then return hide() end
    if not frame then create() end
    if frame.dragging then return end
    local scale = ns.Settings.Get("watchScale") / 100
    frame.width = ns.Settings.Get("watchWidth")
    frame.rowHeight = ns.Settings.Get("watchRow")
    local height = 2*PAD + HEADER + (#rows == 0 and 44 or #rows*frame.rowHeight)
    if frame:GetWidth() ~= frame.width or frame:GetHeight() ~= height then frame:SetSize(frame.width, height) end
    if frame:GetScale() ~= scale then frame:SetScale(scale); place() end
    Theme.Apply(frame)
    frame.empty:SetShown(#rows == 0)
    if #rows == 0 then
        frame.empty:SetText(L.WATCH_EMPTY)
        frame.empty:SetTextColor(unpack(frame.ink))
        frame.empty:SetFont(frame.body, frame.size, "")
        frame.empty:SetShadowOffset(0,0)
    end
    frame.title:SetText(L.WATCH_TITLE)
    frame.role:SetText(L[roleLabel[role]])
    for i, row in ipairs(rows) do showRow(i, row) end
    for i = #rows+1, #frame.rows do frame.rows[i]:Hide() end
    frame:Show()
end

-- Allowlist: even a manual preview cannot show in a battleground or arena.
local function enabled()
    if ns.Visibility.muted then return false end
    local inside, kind = IsInInstance()
    if kind == "raid" and inside then return ns.Settings.Get("raidWatch") end
    if kind == "party" and inside then return ns.Settings.Get("watchDungeon") end
    if kind ~= "none" or inside then return false end
    return preview or (ns.Settings.Get("watchSolo") and not IsInGroup())
end

-- Time passes without an aura event. Only tick in enabled zones.
-- Reuse the bar's scan instead of reading bags every second.
function Window.Update()
    local active = enabled()
    if not active or fighting or InCombatLockdown() then
        if ticker then ticker:Cancel(); ticker = nil end
        if not InCombatLockdown() then hide() end
        return
    end
    if not ticker then ticker = C_Timer.NewTicker(REFRESH_SECONDS, draw) end
    draw()
end

ns.On("PLAYER_ENTERING_WORLD", function() preview = false; Window.Update() end)
ns.On("GROUP_ROSTER_UPDATE", Window.Update)
ns.On("ZONE_CHANGED_NEW_AREA", function() preview = false; Window.Update() end)
ns.On("PLAYER_REGEN_DISABLED", function() fighting = true; Window.Update() end)
ns.On("PLAYER_REGEN_ENABLED", function() fighting = false; Window.Update() end)
ns.On("UNIT_AURA", function(unit) if unit == "player" and ticker then draw() end end)
ns.On("BAG_UPDATE_COOLDOWN", function()
    if not ticker or not frame or not frame:IsVisible() or InCombatLockdown() then return end
    for _, b in ipairs(frame.rows) do
        if b:IsShown() and b.elixir then updateCooldown(b) end
    end
end)
ns.On("WEAPON_ENCHANT_CHANGED", function() if ticker then draw() end end)
ns.On("PLAYER_TALENT_UPDATE", function() if ticker then draw() end end)
ns.Locale.OnChange(function() if ticker then draw() end end)

ns.Slash.watch = function(arg)
    if fighting or InCombatLockdown() then ns.Print(L.WATCH_COMBAT); return end
    if arg == "reset" then
        ns.CharDB().watchPosition = nil
        if frame then place() end
        return
    end
    local inside, kind = IsInInstance()
    if inside or kind ~= "none" then ns.Print(L.WATCH_RAID); return end
    preview = not preview
    Window.Update()
    ns.Print(preview and L.WATCH_PREVIEW or L.WATCH_END)
end
