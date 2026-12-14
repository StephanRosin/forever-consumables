-- The hearthstone button (GitHub #2): Astral Recall while it is ready,
-- else whatever is ready first; back to Astral Recall when it is ready again.
local M = dofile("mock.lua")
print("Hearthstone")
M.spells = { [556] = "Astral Recall" }
M.known = { [556] = true }
M.items = { [6948] = { name = "Hearthstone", classID = 15, icon = 9 } }
M.bags = { [6948] = 1 }
M.now = 1000
local ns = M.LoadAddon()
M.cooldowns.spell556 = { 0, 0 }
local Bar, C = ns.Bar, ns.Choice
M.Fire("ADDON_LOADED", "ForeverConsumables")
M.Fire("PLAYER_LOGIN")
M.flush()
local b = Bar.ButtonOf("hearthstone")
local function using() return b:GetAttribute("type") == "spell" and "astral" or "hearth" end

M.check("both ready: Astral Recall", using(), "astral")
M.cooldowns.spell556 = { 1000, 900 }
M.Fire("SPELL_UPDATE_COOLDOWN")
M.check("Astral Recall cooling: Hearthstone", using(), "hearth")
M.check("one timer for its end", #M.timers, 1)
M.now = 1000 + 901
M.flush()
M.check("ready again: back to Astral Recall", using(), "astral")
M.cooldowns.spell556, M.cooldowns[6948] = { 1901, 900 }, { 1901 - 100, 3600 }
M.Fire("BAG_UPDATE_COOLDOWN")
M.check("both cooling: the one ready first", using(), "astral")
M.cooldowns.spell556 = nil
M.check("secret cooldown: no readiest", C.Readiest(ns.Bags.Scan().hearthstone), nil)
C.Set("hearthstone", 6948)
M.cooldowns.spell556 = { 1000, 0 }
M.Fire("SPELL_UPDATE_COOLDOWN")
ns.Bar.Refresh()
M.check("by hand: stays", using(), "hearth")
M.done()
