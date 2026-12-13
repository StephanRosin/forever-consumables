-- Choosing an item and the tooltip.
local M = dofile("mock.lua")
print("Picker")
M.spells = { [441] = "Healing Potion" }
M.items = {
    [929] = { name = "Healing Potion", spell = "Healing Potion", minLevel = 12, itemLevel = 22, icon = 2 },
    [13446] = { name = "Major Healing Potion", spell = "Healing Potion", minLevel = 45, itemLevel = 55, icon = 3 },
}
M.bags = { [929] = 2, [13446] = 1 }
local ns = M.LoadAddon()
M.Fire("ADDON_LOADED", "ForeverConsumables")
M.Fire("PLAYER_LOGIN")
local Bar, S = ns.Bar, ns.Settings
local heal = Bar.ButtonOf("healing")

local P = ns.Picker
local function open(owner) owner = owner or heal.arrow; owner:GetScript("OnClick")(owner) end
local function row(i) return P.frame and select(i, unpack(P.rows())) end
open()
M.check("flyout shown", P.frame:IsShown(), true)
M.check("title", P.frame.title:GetText(), "Healing")
M.check("automatic first", row(1).text:GetText(), "Automatic (best)")
M.check("automatic selected", row(1).mark:IsShown(), true)
M.check("two items", #P.rows(), 3)
M.check("item text has count", row(2).text:GetText(), "Healing Potion (2)")
M.check("automatic not usable", row(1):GetAttribute("*type2"), nil)
M.check("item usable", row(2):GetAttribute("*type2"), "item")

-- Right click uses once: the bar keeps its choice.
M.used = {}
M.Click(row(2), "RightButton", true)
M.Click(row(2), "RightButton", false)
M.check("right click uses the row", M.used[1], "item:929")
M.check("used once", #M.used, 1)
M.check("choice unchanged", ns.Choice.Get("healing"), nil)
M.check("bar unchanged", heal:GetAttribute("item"), "item:13446")
M.check("closed after use", P.frame:IsShown(), false)

-- Left click chooses and uses nothing.
open()
M.used = {}
M.Click(row(2), "LeftButton", true)
M.check("down does nothing", P.frame:IsShown(), true)
M.Click(row(2), "LeftButton", false)
M.check("left click: nothing used", #M.used, 0)
M.check("chosen stored", ns.Choice.Get("healing"), 929)
M.check("button follows", heal:GetAttribute("item"), "item:929")
M.check("closed after choosing", P.frame:IsShown(), false)
open()
M.check("chosen selected", row(2).mark:IsShown(), true)
M.check("automatic not selected", row(1).mark:IsShown(), false)
M.Click(row(1), "RightButton", false)
M.check("right click on automatic keeps it open", P.frame:IsShown(), true)
M.Click(row(1), "LeftButton", false)
M.check("back to automatic", heal:GetAttribute("item"), "item:13446")

-- Opening again from the same owner closes; a click elsewhere closes.
open()
open()
M.check("second open closes", P.frame:IsShown(), false)
open()
M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
M.check("click outside closes", P.frame:IsShown(), false)
open()
P.frame._mouseOver = true
M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
M.check("click inside keeps it", P.frame:IsShown(), true)
P.frame._mouseOver = false

-- Combat: closes as it starts (still allowed then), and does not open.
M.setCombat(true)
M.check("combat closes", P.frame:IsShown(), false)
open()
M.check("combat: no flyout", P.frame:IsShown(), false)
M.setCombat(false)

-- Weapon rows aim like the bar button: main hand, shift for the off hand.
M.items[2862] = { name = "Rough Sharpening Stone", icon = 5 }
M.bags[2862] = 1
Bar.Refresh()
local weapon = Bar.ButtonOf("weapon")
open(weapon.arrow)
local stone = row(2)
M.check("stone row usable", stone:GetAttribute("*type2"), "item")
M.check("stone row: main hand", M.Modified(stone, "target-slot", "", "2"), 16)
M.check("stone row: shift for off hand", M.Modified(stone, "target-slot", "shift-", "2"), 17)
open(weapon.arrow)
open()
M.check("healing rows have no target", row(2):GetAttribute("target-slot"), nil)
open()
M.items[2862], M.bags[2862] = nil, nil
Bar.Refresh()

-- Right-click mode: right click picks, never uses; modifiers do nothing.
S.Set("arrowMode", "RIGHTCLICK")
M.check("arrow hidden", heal.arrow:IsShown(), false)
M.check("no-op type2", heal:GetAttribute("*type2"), "")
M.used = {}
M.Click(heal, "RightButton", true)
M.Click(heal, "RightButton", false)
M.check("right click: not used", #M.used, 0)
M.check("right click: flyout", P.frame:IsShown(), true)
M.Click(row(2), "RightButton", false)
M.check("right click in flyout uses", M.used[1], "item:929")
M.modifier = true
M.Click(heal, "RightButton", false)
M.check("shift right: no flyout", P.frame:IsShown(), false)
M.modifier = false
S.Set("arrowMode", "RIGHT")
M.check("type2 cleared", heal:GetAttribute("*type2"), nil)

-- Tooltip.
heal:GetScript("OnEnter")(heal)
M.check("tooltip item", GameTooltip._item, 13446)
M.check("tooltip hint", GameTooltip._lines[#GameTooltip._lines], "Arrow: choose")
S.Set("tooltip", false)
GameTooltip._item = nil
heal:GetScript("OnEnter")(heal)
M.check("tooltip off", GameTooltip._item, nil)

-- Trinket slots: the worn one is used by slot, picking a bag one wears it.
M.items[11] = { name = "Worn Trinket", equipLoc = "INVTYPE_TRINKET", classID = 4, spell = "Use", icon = 11 }
M.items[12] = { name = "Bag Trinket", equipLoc = "INVTYPE_TRINKET", classID = 4, spell = "Use", icon = 12 }
M.items[13] = { name = "Passive Trinket", equipLoc = "INVTYPE_TRINKET", classID = 4, icon = 13 }
M.items[14] = { name = "Quest Rod", classID = 12, spell = "Use", icon = 14 }
M.items[15] = { name = "Quest Letter", classID = 12, icon = 15 }
M.worn[13], M.bags[12], M.bags[13], M.bags[14], M.bags[15] = 11, 1, 1, 1, 1
S.Set("show_trinket1", true)
Bar.Refresh()
local t1 = Bar.ButtonOf("trinket1")
M.check("trinket uses its slot", t1:GetAttribute("item"), "13")
M.check("trinket2 off by default", Bar.ButtonOf("trinket2"):IsShown(), false)
M.check("trinket list: worn + both bag ones", #Bar.ListOf("trinket1"), 3)
M.check("worn trinket first", Bar.ListOf("trinket1")[1].id, 11)
M.check("quest item with use", Bar.ListOf("quest")[1] and Bar.ListOf("quest")[1].id, 14)
M.check("quest item without use left out", #Bar.ListOf("quest"), 1)
open(t1.arrow)
M.check("trinket list: no automatic", #P.rows(), 3)
M.check("worn one selected", row(1).mark:IsShown(), true)
M.check("worn one usable by slot", row(1):GetAttribute("item"), "13")
M.check("bag trinket not usable", row(2):GetAttribute("*type2"), nil)
M.Click(row(2), "LeftButton", false)
M.Fire("PLAYER_EQUIPMENT_CHANGED", 13, true)
M.check("picked trinket worn", M.worn[13], 12)
M.check("button shows the new one", t1.entry.id, 12)
M.check("worn trinket has no count", t1.count:GetText(), "")

M.done()
