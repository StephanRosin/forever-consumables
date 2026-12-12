--[[---------------------------------------------------------------------------
Picker.lua -- the list behind a button's arrow (or its right click):
"Automatic (best)" and every item of the category in the bags with its
count. Left click on a row chooses it for the bar, right click uses it once.
Out of combat only, as it changes secure buttons. Also the buttons' tooltip.
-----------------------------------------------------------------------------]]

local ADDON, ns = ...
local L = ns.L
local S, Choice, Bar = ns.Settings, ns.Choice, ns.Bar

local Picker = {}
ns.Picker = Picker

local function catLabel(cat) return L["CAT_" .. cat:upper()] end

local function choose(cat, id)
    Choice.Set(cat, id)
    Bar.Refresh()
end

-- The list is a column of secure buttons rather than a Blizzard menu: only a
-- secure button may use an item. Left click puts the row on the bar, right
-- click uses it once and leaves the bar as it was. The frame holds protected
-- children, so it is filled out of combat only and closes before combat starts.
local ROW_H, ICON, PAD, GAP = 20, 16, 6, 4
local flyout, rows = nil, {}

local function close()
    if flyout and not InCombatLockdown() then flyout:Hide() end
end

local function rowTooltip(r)
    GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
    local e = r.entry
    if e and e.spell then GameTooltip:SetSpellByID(e.id)
    elseif e then GameTooltip:SetItemByID(e.id)
    else GameTooltip:SetText(r.text:GetText()) end
    GameTooltip:AddLine(L.TIP_FLY_PICK, 1, 1, 1)
    if r:GetAttribute("*type2") then GameTooltip:AddLine(L.TIP_FLY_USE, 1, 1, 1) end
    GameTooltip:Show()
end

local function create()
    flyout = CreateFrame("Frame", "ForeverConsumablesPicker", Bar.holder, "BackdropTemplate")
    flyout:SetFrameStrata("DIALOG")
    flyout:SetClampedToScreen(true)
    flyout:SetIgnoreParentAlpha(true)   -- the bar may be faded; the list never is
    flyout:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    flyout:SetBackdropColor(0, 0, 0, 0.9)
    flyout.title = flyout:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    flyout.title:SetPoint("TOPLEFT", flyout, "TOPLEFT", PAD + 2, -PAD - 2)
    flyout:Hide()
    flyout:RegisterEvent("PLAYER_REGEN_DISABLED")   -- fires before the lockdown: still allowed to hide
    flyout:RegisterEvent("GLOBAL_MOUSE_DOWN")
    flyout:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" then return close() end
        if self:IsShown() and not self:IsMouseOver() and not (self.owner and self.owner:IsMouseOver()) then close() end
    end)
    Picker.frame = flyout
end

local function row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Button", nil, flyout, "SecureActionButtonTemplate")
    r:RegisterForClicks("AnyUp", "AnyDown")
    r:SetHeight(ROW_H)
    r.mark = r:CreateTexture(nil, "BACKGROUND")
    r.mark:SetAllPoints(r)
    r.mark:SetColorTexture(1, 0.82, 0, 0.25)
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(ICON, ICON)
    r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
    r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.text:SetPoint("LEFT", r.icon, "RIGHT", GAP, 0)
    -- Down and up both arrive: act once, on up, after the secure use has run.
    r:SetScript("PostClick", function(self, mouse, down)
        if down then return end
        if mouse == "LeftButton" then
            close()
            self.pick()
        elseif mouse == "RightButton" and self:GetAttribute("*type2") then
            close()
        end
    end)
    r:SetScript("OnEnter", rowTooltip)
    r:SetScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    rows[i] = r
    return r
end

-- items: { icon, text, selected, pick, entry, use } in order; use = the item
-- attribute for a right click, nil when the row cannot be used.
local function show(owner, cat, items)
    if not flyout then create() end
    flyout.owner = owner
    flyout.title:SetText(catLabel(cat))
    local width = flyout.title:GetStringWidth()
    for i, it in ipairs(items) do
        local r = row(i)
        r.entry, r.pick = it.entry, it.pick
        r.icon:SetTexture(it.icon)
        r.text:SetText(it.text)
        r.mark:SetShown(it.selected)
        local spell = it.entry and it.entry.spell
        r:SetAttribute("*type2", it.use and (spell and "spell" or "item") or nil)
        r:SetAttribute("spell", it.use and spell and it.entry.id or nil)
        r:SetAttribute("item", it.use and not spell and it.use or nil)
        -- Oils and stones: main hand, shift for the off hand, as on the bar.
        local weapon = cat == "weapon" and it.use and not spell
        r:SetAttribute("target-slot", weapon and Bar.MAIN_HAND_SLOT or nil)
        r:SetAttribute("shift-target-slot*", weapon and Bar.OFF_HAND_SLOT or nil)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", flyout, "TOPLEFT", PAD, -PAD - ROW_H * i)
        r:Show()
        width = math.max(width, ICON + GAP + r.text:GetStringWidth() + 4)
    end
    for i = #items + 1, #rows do rows[i]:Hide() end
    for i = 1, #items do rows[i]:SetWidth(width) end
    flyout:SetSize(width + PAD * 2, ROW_H * (#items + 1) + PAD * 2)
    -- At the owner (arrow or button), so the list never covers the arrow that opened it.
    flyout:ClearAllPoints()
    if S.Get("growY") == "UP" then
        flyout:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 2)
    else
        flyout:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
    end
    flyout:Show()
end

local function label(e)
    if e.spell then return e.name end
    return ("%s (%d)"):format(e.name, C_Item.GetItemCount(e.id) or 0)
end

-- A trinket slot: the worn trinket and those in the bags; picking one wears it
-- there. Only the worn one can be used.
local function openTrinkets(owner, cat, list)
    local slot = ns.Bags.TRINKET_SLOTS[cat]
    local items = {}
    for _, e in ipairs(list) do
        items[#items + 1] = { icon = e.icon, text = e.name, selected = e.slot ~= nil, entry = e,
            use = e.slot and tostring(e.slot) or nil,
            pick = function() if not e.slot then C_Item.EquipItemByName(e.id, slot) end end }
    end
    show(owner, cat, items)
end

function Picker.Open(owner, cat)
    if InCombatLockdown() then return end
    if flyout and flyout:IsShown() and flyout.owner == owner then return close() end
    local list = Bar.ListOf(cat)
    if ns.Bags.TRINKET_SLOTS[cat] then return openTrinkets(owner, cat, list) end
    local chosen = Choice.Get(cat)
    local found = false
    for _, e in ipairs(list) do if e.id == chosen then found = true end end
    local items = { { icon = Bar.ICONS[cat], text = S.Get("autoWorst") and L.PICK_AUTO_WORST or L.PICK_AUTO,
        selected = not found, pick = function() choose(cat, nil) end } }
    for _, e in ipairs(list) do
        items[#items + 1] = { icon = e.icon, text = label(e), selected = found and e.id == chosen, entry = e,
            use = e.spell and tostring(e.id) or ("item:" .. e.id), pick = function() choose(cat, e.id) end }
    end
    show(owner, cat, items)
end

-- The rows on show, for the tests.
function Picker.rows()
    local shown = {}
    for _, r in ipairs(rows) do if r:IsShown() then shown[#shown + 1] = r end end
    return shown
end

function Picker.Tooltip(button)
    if not S.Get("tooltip") then return end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    if button.entry and button.entry.spell then
        GameTooltip:SetSpellByID(button.entry.id)
    elseif button.entry then
        GameTooltip:SetItemByID(button.entry.id)
    else
        GameTooltip:SetText(catLabel(button.cat))
    end
    GameTooltip:AddLine(L.TIP_USE, 1, 1, 1)
    if button.cat == "weapon" and not (button.entry and button.entry.spell) then GameTooltip:AddLine(L.TIP_OFF_HAND, 1, 1, 1) end
    GameTooltip:AddLine(S.Get("arrowMode") == "RIGHTCLICK" and L.TIP_PICK_RIGHT or L.TIP_PICK_ARROW, 1, 1, 1)
    GameTooltip:Show()
end

Bar.onPick = Picker.Open
Bar.onEnter = Picker.Tooltip
