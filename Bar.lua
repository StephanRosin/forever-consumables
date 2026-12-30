--[[---------------------------------------------------------------------------
Bar.lua -- the frames. A holder (moved, scaled, shown by the state driver)
carries the toggle and the bar; the bar carries one secure item button per
category, each with an arrow beside it for choosing.

Protected things (attributes, points, sizes, show/hide) change only out of
combat: Refresh in combat only updates icons, counts and cooldowns and
remembers to run fully when combat ends. Collapsing is a secure click
snippet on the toggle, so it works in combat too; PostClick saves it.
-----------------------------------------------------------------------------]]

local ADDON, ns = ...
local L = ns.L
local S = ns.Settings

local Bar = {}
ns.Bar = Bar

Bar.ICONS = {
    food = "Interface\\Icons\\INV_Misc_Food_14", drink = "Interface\\Icons\\INV_Drink_07",
    conjured = "Interface\\Icons\\INV_Drink_18",
    healing = "Interface\\Icons\\INV_Potion_54", healthstone = "Interface\\Icons\\INV_Stone_04", mana = "Interface\\Icons\\INV_Potion_76",
    runes = "Interface\\Icons\\INV_Misc_Rune_04", juju = "Interface\\Icons\\INV_Misc_MonsterScales_11",
    potions = "Interface\\Icons\\INV_Potion_41", flasks = "Interface\\Icons\\INV_Potion_62",
    elixirs = "Interface\\Icons\\INV_Potion_32", elixirs2 = "Interface\\Icons\\INV_Potion_32", protection = "Interface\\Icons\\INV_Potion_16",
    scrolls = "Interface\\Icons\\INV_Scroll_03", bandages = "Interface\\Icons\\INV_Misc_Bandage_15",
    weapon = "Interface\\Icons\\INV_Stone_SharpeningStone_01",
    quest = "Interface\\Icons\\INV_Misc_Note_01",
    trinket1 = "Interface\\Icons\\INV_Jewelry_Talisman_07", trinket2 = "Interface\\Icons\\INV_Jewelry_Talisman_07",
    hearthstone = "Interface\\Icons\\INV_Misc_Rune_01", other = "Interface\\Icons\\INV_Misc_QuestionMark",
}
for _, cat in ipairs(S.CUSTOM) do Bar.ICONS[cat] = "Interface\\Icons\\INV_Misc_Bag_10" end
local MAIN_HAND_SLOT, OFF_HAND_SLOT = 16, 17
Bar.MAIN_HAND_SLOT, Bar.OFF_HAND_SLOT = MAIN_HAND_SLOT, OFF_HAND_SLOT   -- the picker's rows aim the same way
local TOGGLE_OPEN = "Interface\\Buttons\\UI-MinusButton-Up"
local TOGGLE_CLOSED = "Interface\\Buttons\\UI-PlusButton-Up"
local ARROW_ATLAS = { RIGHT = "friendslist-categorybutton-arrow-right", BELOW = "friendslist-categorybutton-arrow-down" }
local ARROW_ICON = 12

local GREY = { 0.5, 0.5, 0.5, 1 }   -- count text at zero
local NOT_IN_COMBAT = { food = true, drink = true }   -- eating and drinking need you out of combat
local NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
local MANA_ONLY = { drink = true, mana = true, runes = true }   -- hidden for the classes above
local buttons = {}      -- cat -> button
local lastScan = {}     -- cat -> entries
local dirty = false
local wellFed = false    -- last Well Fed state seen by Refresh
-- In combat for display purposes. PLAYER_REGEN_DISABLED fires before
-- InCombatLockdown() turns true, so alpha and arrows follow this flag;
-- InCombatLockdown() alone decides whether protected calls are allowed.
local inCombat = InCombatLockdown() and true or false

local COLLAPSE = [[
    local bar = self:GetFrameRef("bar")
    if self:GetAttribute("collapsed") then
        self:SetAttribute("collapsed", false)
        if self:GetAttribute("hasItems") then bar:Show() end
    else
        self:SetAttribute("collapsed", true)
        bar:Hide()
    end
]]

-- Without its button the bar could never be opened again: hidden means expanded.
local function collapsed() return S.Get("showToggle") and ns.CharDB().collapsed == true end

local function paintToggle()
    Bar.toggle.icon:SetTexture(collapsed() and TOGGLE_CLOSED or TOGGLE_OPEN)
end

-- Optional Masque skinning. A button joins the group the first time it is sized,
-- because Masque scales its skin from the button's size. Count stays ours (false
-- keeps Masque off it), so the count options keep working. Never runs in combat.
local function applySkin(b, size)
    if not Bar.skins or b.skinnedSize == size then return end
    if b.skinnedSize then
        Bar.skins:ReSkin(b)
    else
        Bar.skins:AddButton(b, { Icon = b.icon, Cooldown = b.cooldown, Count = false, HotKey = false }, "Item")
    end
    b.skinnedSize = size
end

-- The flash on a use: from FLASH_ALPHA to nothing in FLASH_TIME seconds.
Bar.FLASH_ALPHA = 0.6
Bar.FLASH_TIME = 0.35

-- A press comes as a down and an up click (both registered): one flash for
-- both, the second finds it still playing. Nothing to use, no flash.
function Bar.Flash(b)
    if not b:GetAttribute("item") or b.flashAnim:IsPlaying() then return end
    b.flashAnim:Play()
end

local function newButton(cat)
    local b = CreateFrame("Button", "ForeverConsumablesButton_" .. cat, Bar.bar, "SecureActionButtonTemplate")
    b.cat = cat
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "item")
    if cat == "weapon" then
        -- Oils and stones ask for a target: the template answers with this slot.
        b:SetAttribute("target-slot", MAIN_HAND_SLOT)
        -- The client looks up modifier-name-button: without "*" a shift attribute never matches.
        b:SetAttribute("shift-target-slot*", OFF_HAND_SLOT)
    end
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints(b)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cooldown:SetAllPoints(b)
    -- A use (click or key) lights the icon up and lets it fade: the bar's
    -- own answer that the press arrived. Plain textures, fine in combat.
    b.flash = b:CreateTexture(nil, "OVERLAY")
    b.flash:SetAllPoints(b)
    b.flash:SetColorTexture(1, 1, 1)
    b.flash:SetBlendMode("ADD")
    b.flash:SetAlpha(0)
    b.flashAnim = b.flash:CreateAnimationGroup()
    local fade = b.flashAnim:CreateAnimation("Alpha")
    fade:SetFromAlpha(Bar.FLASH_ALPHA)
    fade:SetToAlpha(0)
    fade:SetDuration(Bar.FLASH_TIME)
    b.count = b:CreateFontString(nil, "OVERLAY")
    b.hotkey = b:CreateFontString(nil, "OVERLAY")
    b.hotkey:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
    b.hotkey:SetPoint("TOPRIGHT", b, "TOPRIGHT", -2, -2)
    b.hotkey:SetJustifyH("RIGHT")
    b.hotkey:SetWordWrap(false)
    b.arrow = CreateFrame("Button", nil, Bar.bar)
    b.arrow.icon = b.arrow:CreateTexture(nil, "ARTWORK")
    b.arrow.icon:SetSize(ARROW_ICON, ARROW_ICON)
    b.arrow.icon:SetPoint("CENTER")
    b.arrow:SetScript("OnClick", function(self)
        if not InCombatLockdown() and Bar.onPick then Bar.onPick(self, cat) end
    end)
    b:SetScript("PostClick", function(self, mouse, down)
        local picks = mouse == "RightButton" and not IsModifierKeyDown() and S.Get("arrowMode") == "RIGHTCLICK"
        if not picks then Bar.Flash(self) end
        if down or not picks then return end
        if not InCombatLockdown() and Bar.onPick then Bar.onPick(self, cat) end
    end)
    b:SetScript("OnEnter", function(self) if Bar.onEnter then Bar.onEnter(self) end end)
    b:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    buttons[cat] = b
    return b
end

function Bar.Create()
    if Bar.holder then return end
    local Masque = LibStub and LibStub("Masque", true)
    Bar.skins = Masque and Masque:Group("Forever Consumables")   -- fixed name: Masque saves the skin under it
    local holder = CreateFrame("Frame", "ForeverConsumablesHolder", UIParent, "SecureHandlerStateTemplate")
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder:SetDontSavePosition(true)   -- we place it ourselves from the saved x/y
    Bar.holder = holder

    local bar = CreateFrame("Frame", "ForeverConsumablesBar", holder, "SecureHandlerBaseTemplate")
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints(bar)
    bar.border = {}
    for i = 1, 4 do bar.border[i] = bar:CreateTexture(nil, "BORDER") end
    Bar.bar = bar

    local toggle = CreateFrame("Button", "ForeverConsumablesToggle", holder, "SecureHandlerClickTemplate")
    toggle:SetSize(ns.Layout.TOGGLE, ns.Layout.TOGGLE)
    toggle.icon = toggle:CreateTexture(nil, "ARTWORK")
    toggle.icon:SetAllPoints(toggle)
    toggle:RegisterForClicks("AnyUp")
    toggle:SetFrameRef("bar", bar)
    toggle:SetAttribute("_onclick", COLLAPSE)
    toggle:SetAttribute("collapsed", collapsed())
    toggle:SetScript("PostClick", function(self)
        ns.CharDB().collapsed = self:GetAttribute("collapsed") and true or false
        paintToggle()
    end)
    toggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.ADDON_NAME)
        GameTooltip:AddLine(collapsed() and L.TIP_EXPAND or L.TIP_COLLAPSE)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    Bar.toggle = toggle

    -- The mover: a green cover while unlocked.
    local mover = CreateFrame("Frame", "ForeverConsumablesMover", holder)
    mover:SetAllPoints(holder)
    mover:SetFrameStrata("DIALOG")
    mover.tex = mover:CreateTexture(nil, "OVERLAY")
    mover.tex:SetAllPoints(mover)
    mover.tex:SetColorTexture(0.2, 0.8, 0.3, 0.35)
    mover:EnableMouse(true)
    mover:RegisterForDrag("LeftButton")
    mover:SetScript("OnDragStart", function() if not InCombatLockdown() then holder:StartMoving() end end)
    mover:SetScript("OnDragStop", function()
        ns.AfterCombat("drag", function()
            holder:StopMovingOrSizing()
            Bar.SavePosition()
        end)
    end)
    mover:Hide()
    Bar.mover = mover

    for _, cat in ipairs(S.CATEGORIES) do newButton(cat) end
    holder:SetScript("OnUpdate", function(self, elapsed)
        if not S.Get("fadeMouseover") then return end
        self.since = (self.since or 0) + elapsed
        if self.since < 0.1 then return end
        self.since = 0
        Bar.ApplyAlpha()
    end)
end

-- The holder's offset from its point on the screen, in its own scale. Without
-- left and bottom: where it is now.
function Bar.SavePosition(left, bottom)
    local holder, point = Bar.holder, S.Get("point")
    if not left then left, bottom = holder:GetLeft(), holder:GetBottom() end
    if not left then return end
    local w, h = holder:GetWidth(), holder:GetHeight()
    local s = holder:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local function coord(p, lo)
        if p:find(lo == "x" and "LEFT" or "BOTTOM") then return 0 end
        if p:find(lo == "x" and "RIGHT" or "TOP") then return 1 end
        return 0.5
    end
    local fx, fy = coord(point, "x"), coord(point, "y")
    local x = (left + w * fx) - UIParent:GetWidth() * fx / s
    local y = (bottom + h * fy) - UIParent:GetHeight() * fy / s
    S.Set("x", math.floor(x + 0.5))
    S.Set("y", math.floor(y + 0.5))
end

local function applyBorder()
    local bar, size, c = Bar.bar, S.Get("borderSize"), S.Get("borderColor")
    local edges = bar.border
    local show = S.Get("borderShow")
    local spec = {
        { "TOPLEFT", "TOPRIGHT", nil, size }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, size },
        { "TOPLEFT", "BOTTOMLEFT", size, nil }, { "TOPRIGHT", "BOTTOMRIGHT", size, nil },
    }
    for i, e in ipairs(edges) do
        e:ClearAllPoints()
        e:SetPoint(spec[i][1], bar, spec[i][1])
        e:SetPoint(spec[i][2], bar, spec[i][2])
        if spec[i][3] then e:SetWidth(spec[i][3]) else e:SetHeight(spec[i][4]) end
        e:SetColorTexture(c[1], c[2], c[3], c[4])
        e:SetShown(show)
    end
    local bg = S.Get("backgroundColor")
    bar.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4])
    bar.bg:SetShown(S.Get("backgroundShow"))
end

local function applyCountFont(b)
    local flags = S.Get("countOutline")
    b.count:SetFont(ns.Media.FontPath(S.Get("countFont")), S.Get("countSize"), flags == "NONE" and "" or flags)
    local c = S.Get("countColor")
    b.count:SetTextColor(c[1], c[2], c[3], c[4])
    b.count:ClearAllPoints()
    local p = S.Get("countPoint")
    b.count:SetPoint(p, b, p, S.Get("countX"), S.Get("countY"))
    b.hotkey:SetFont(ns.Media.FontPath(S.Get("countFont")), S.Get("countSize"), flags == "NONE" and "" or flags)
end

-- Only shown buttons: a font string that has no font yet refuses text.
local function updateHotkeys()
    local show = S.Get("showKeybind")
    for _, b in pairs(buttons) do
        if b:IsShown() then
            local key = show and GetBindingKey("CLICK " .. b:GetName() .. ":LeftButton")
            b.hotkey:SetText(key and GetBindingText(key, 1) or "")
        end
    end
end

function Bar.ApplyVisibility()
    if not Bar.holder then return end
    ns.AfterCombat("visibility", function()
        Bar.driver = ns.Visibility.Driver(S.Get, ns.Visibility.Env())
        RegisterStateDriver(Bar.holder, "visibility", Bar.driver)
    end)
end

function Bar.ApplyAlpha()
    if not Bar.holder then return end
    local over = Bar.holder:IsMouseOver()
    Bar.holder:SetAlpha(ns.Visibility.Alpha(S.Get, inCombat, over))
end

-- Icons, counts, cooldowns, greying, arrows: allowed in combat.
-- The arrows are implicitly protected (anchored to the secure buttons): SetEnabled
-- only when not locked down, i.e. at combat start (explicit inCombat) and after it.
function Bar.UpdateDisplay()
    local combat = inCombat
    local locked = InCombatLockdown()
    for cat, b in pairs(buttons) do
        if b:IsShown() then
            local e = b.entry
            if e and e.spell then
                b.icon:SetTexture(e.icon)
                b.icon:SetDesaturated(false)
                b.count:SetText("")
                -- Spell cooldowns are secret in combat: only the duration object may reach the widget.
                local dur = C_Spell.GetSpellCooldownDuration(e.id)
                if dur then b.cooldown:SetCooldownFromDurationObject(dur) else b.cooldown:Clear() end
            elseif e then
                -- A worn trinket is not counted (GetItemCount skips equipped items) and needs no count.
                local count = e.slot and 1 or C_Item.GetItemCount(e.id) or 0
                b.icon:SetTexture(e.icon)
                b.icon:SetDesaturated(count == 0 or (combat and NOT_IN_COMBAT[cat] == true))
                b.count:SetText(e.slot and "" or tostring(count))
                local c = count == 0 and GREY or S.Get("countColor")
                b.count:SetTextColor(c[1], c[2], c[3], c[4])
                local start, duration = C_Container.GetItemCooldown(e.id)
                if duration and duration > 0 then b.cooldown:SetCooldown(start, duration) else b.cooldown:Clear() end
            else
                b.icon:SetTexture(Bar.ICONS[cat])
                b.icon:SetDesaturated(true)
                b.count:SetText("")
                b.cooldown:Clear()
            end
            if not locked then b.arrow:SetEnabled(not combat) end
            b.arrow.icon:SetDesaturated(combat)
        end
    end
end

function Bar.Refresh()
    if not Bar.holder then return end
    if InCombatLockdown() then
        dirty = true
        Bar.UpdateDisplay()
        return
    end
    dirty = false
    lastScan = ns.Bags.Scan()
    local level = UnitLevel("player") or 1
    local noMana = NO_MANA[select(2, UnitClass("player"))]
    wellFed = ns.Classify.IsWellFed()
    local buffFirst = S.Get("buffFoodUnfed") and not wellFed
    local visible = {}
    for _, cat in ipairs(S.Order()) do
        -- The second elixir button needs a second elixir.
        local n = #lastScan[cat] - (cat == "elixirs2" and 1 or 0)
        if S.Get("show_" .. cat) and not (noMana and MANA_ONLY[cat]) and (n > 0 or not S.Get("hideEmpty")) then
            visible[#visible + 1] = cat
        end
    end

    local arrowMode = S.Get("arrowMode")
    local g = ns.Layout.Compute({ count = #visible, perRow = S.Get("perRow"), size = S.Get("size"),
        showBuffTimers = S.Get("showBuffTimers"),
        spacing = S.Get("spacing"), orientation = S.Get("orientation"), arrowMode = arrowMode,
        growX = S.Get("growX"), growY = S.Get("growY"), toggle = S.Get("showToggle") })
    local size = S.Get("size")
    local shownCat = {}
    for i, cat in ipairs(visible) do
        local b = buttons[cat]
        shownCat[cat] = true
        if ns.Bags.TRINKET_SLOTS[cat] then
            -- A trinket button uses its slot; the picker swaps what is worn there.
            local first = lastScan[cat][1]
            b.entry = first and first.slot and first or nil
        elseif cat == "elixirs2" then
            -- Elixirs stack: the second button skips what the first one uses.
            local first = ns.Choice.Resolve(lastScan.elixirs, ns.Choice.Get("elixirs"), level)
            local rest = {}
            for _, e in ipairs(lastScan[cat]) do if e ~= first then rest[#rest + 1] = e end end
            b.entry = ns.Choice.Resolve(rest, ns.Choice.Get(cat), level)
        else
            b.entry = ns.Choice.Resolve(lastScan[cat], ns.Choice.Get(cat), level, cat == "food" and buffFirst, cat)
        end
        local e = b.entry
        b:SetAttribute("type", e and e.spell and "spell" or "item")
        b:SetAttribute("spell", e and e.spell and e.id or nil)
        b:SetAttribute("item", e and not e.spell and (e.slot and tostring(e.slot) or ("item:" .. e.id)) or nil)
        b:SetAttribute("*type2", arrowMode == "RIGHTCLICK" and "" or nil)
        b:SetSize(size, size)
        applySkin(b, size)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", Bar.bar, "TOPLEFT", g.cells[i].x, g.cells[i].y)
        b:Show()
        applyCountFont(b)
        b.arrow:ClearAllPoints()
        if g.arrow == "RIGHT" then
            b.arrow:SetSize(ns.Layout.ARROW, size)
            b.arrow:SetPoint("LEFT", b, "RIGHT", 0, 0)
            b.arrow.icon:SetAtlas(ARROW_ATLAS.RIGHT)
        elseif g.arrow == "BELOW" then
            b.arrow:SetSize(size, ns.Layout.ARROW)
            b.arrow:SetPoint("TOP", b, "BOTTOM", 0, -g.timer)
            b.arrow.icon:SetAtlas(ARROW_ATLAS.BELOW)
        end
        b.arrow:SetShown(g.arrow ~= nil)
    end
    for cat, b in pairs(buttons) do
        if not shownCat[cat] then
            b.entry = nil
            b:Hide()
            b.arrow:Hide()
        end
    end

    local holder, bar = Bar.holder, Bar.bar
    holder:SetScale(S.Get("scale") / 100)
    holder:SetSize(g.width, g.height)
    holder:ClearAllPoints()
    holder:SetPoint(S.Get("point"), UIParent, S.Get("point"), S.Get("x"), S.Get("y"))
    bar:SetSize(math.max(1, g.barWidth), math.max(1, g.barHeight))
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", holder, "TOPLEFT", g.barX, g.barY)
    Bar.toggle:ClearAllPoints()
    Bar.toggle:SetPoint("TOPLEFT", holder, "TOPLEFT", g.toggleX, g.toggleY)
    Bar.toggle:SetShown(S.Get("showToggle"))
    Bar.toggle:SetAttribute("hasItems", #visible > 0)
    Bar.toggle:SetAttribute("collapsed", collapsed())
    bar:SetShown(#visible > 0 and not collapsed())
    paintToggle()
    applyBorder()
    Bar.mover:SetShown(not S.Get("locked"))
    updateHotkeys()
    ns.BuffTimers.Bind(bar, buttons, g.timer > 0, size)
    Bar.UpdateDisplay()
    Bar.ApplyAlpha()
    ns.WatchWindow.Update()
end

function Bar.ListOf(cat) return lastScan[cat] or {} end
function Bar.ButtonOf(cat) return buttons[cat] end

-- Events ------------------------------------------------------------------------

-- Spell names and item data can still be missing right after login or a
-- loading screen: scan again a little later (Refresh defers itself in combat).
local function rescanLater()
    C_Timer.After(1, Bar.Refresh)
    C_Timer.After(5, Bar.Refresh)
end

ns.On("PLAYER_LOGIN", function()
    ns.AfterCombat("create", function()
        Bar.Create()
        Bar.Refresh()
        Bar.ApplyVisibility()
    end)
    rescanLater()
end)
ns.On("PLAYER_ENTERING_WORLD", rescanLater)
local spellsSeen = false
ns.On("SPELLS_CHANGED", function()
    if spellsSeen then return end
    spellsSeen = true
    Bar.Refresh()
end)
ns.On("BAG_UPDATE_DELAYED", Bar.Refresh)
-- Auras change constantly: rebuild only when Well Fed comes or goes.
ns.On("UNIT_AURA", function(unit)
    if unit == "player" and S.Get("buffFoodUnfed") and ns.Classify.IsWellFed() ~= wellFed then Bar.Refresh() end
end)
ns.On("PLAYER_LEVEL_UP", function() C_Timer.After(0.5, Bar.Refresh) end)
ns.On("PLAYER_EQUIPMENT_CHANGED", function() Bar.Refresh() end)

-- The automatic hearthstone choice follows the cooldowns: on their events,
-- after combat, and once when the next entry comes off cooldown (that
-- sends no event).
local hearthTimer = false
local function refreshHearthstone()
    if InCombatLockdown() or inCombat then return end
    local b = buttons.hearthstone
    if not b or not b:IsShown() or ns.Choice.Get("hearthstone") then return end
    local list = lastScan.hearthstone or {}
    if ns.Choice.Resolve(list, nil, UnitLevel("player") or 1, false, "hearthstone") ~= b.entry then Bar.Refresh() end
    local soonest
    for _, e in ipairs(list) do
        local left = ns.Choice.Remaining(e)
        if left and left > 0 and (not soonest or left < soonest) then soonest = left end
    end
    if soonest and not hearthTimer then
        hearthTimer = true
        C_Timer.After(soonest + 0.1, function()
            hearthTimer = false
            refreshHearthstone()
        end)
    end
end
Bar.RefreshHearthstone = refreshHearthstone

ns.On("BAG_UPDATE_COOLDOWN", function()
    refreshHearthstone()
    Bar.UpdateDisplay()
end)
ns.On("SPELL_UPDATE_COOLDOWN", function()
    refreshHearthstone()
    Bar.UpdateDisplay()
end)
ns.On("UPDATE_BINDINGS", updateHotkeys)
ns.On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    Bar.UpdateDisplay()
    Bar.ApplyAlpha()
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    if dirty then
        Bar.Refresh()
    else
        refreshHearthstone()
        Bar.UpdateDisplay()
    end
    Bar.ApplyAlpha()
end)
-- Item data that was not cached at login arrives later: rescan, at most
-- one pending rescan at a time.
local infoPending = false
ns.On("GET_ITEM_INFO_RECEIVED", function()
    if infoPending then return end
    infoPending = true
    C_Timer.After(0.5, function()
        infoPending = false
        Bar.Refresh()
    end)
end)
-- Instance and taxi: the driver is rebuilt a moment after they change.
local function later() C_Timer.After(0.2, Bar.ApplyVisibility) end
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_LOST",
    "PLAYER_CONTROL_GAINED" }) do
    ns.On(event, later)
end

local VISIBILITY = { visMode = true, visInstance = true, visGroup = true, visHideDead = true, visHideTaxi = true }
local MINIMAP = { minimapShow = true, minimapAngle = true }
local ALPHA = { alphaCombat = true, alphaNoCombat = true, fadeMouseover = true }
S.OnChange(function(key)
    if not Bar.holder or MINIMAP[key] then return end
    if key == nil or VISIBILITY[key] then Bar.ApplyVisibility() end
    if key ~= nil and ALPHA[key] then Bar.ApplyAlpha(); return end
    if key == nil or not VISIBILITY[key] then ns.AfterCombat("refresh", Bar.Refresh) end
end)

-- /fcon debug: one line, for bug reports on a bar that is not showing.
function Bar.DebugLine()
    local holder = Bar.holder
    if not holder then return "FC no holder" end
    local parts = { "FC", "holder=" .. (holder:IsShown() and "shown" or "hidden"),
        "alpha=" .. tostring(holder:GetAlpha()), "bar=" .. (Bar.bar:IsShown() and "shown" or "hidden") }
    local items = 0
    for _, b in pairs(buttons) do if b:IsShown() then items = items + 1 end end
    parts[#parts + 1] = "items=" .. items
    parts[#parts + 1] = "collapsed=" .. (collapsed() and "yes" or "no")
    parts[#parts + 1] = "driver=" .. tostring(Bar.driver)
    for _, cat in ipairs(S.CATEGORIES) do
        if S.Get("show_" .. cat) then parts[#parts + 1] = cat .. "=" .. #(lastScan[cat] or {}) end
    end
    return table.concat(parts, " ")
end

ns.Slash.debug = function() ns.Print(Bar.DebugLine()) end

-- The names in the game's key bindings for Bindings.xml, which the client loads by itself.
local function labelBindings()
    BINDING_HEADER_FOREVERCONSUMABLES = L.ADDON_NAME
    for _, cat in ipairs(S.CATEGORIES) do
        _G["BINDING_NAME_CLICK ForeverConsumablesButton_" .. cat .. ":LeftButton"] = L["CAT_" .. cat:upper()]
    end
end
labelBindings()
ns.Locale.OnChange(labelBindings)
