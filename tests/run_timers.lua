local M = dofile("mock.lua")
print("Bar buff timers")
local check = M.check
local auras, restricted, scans = {}, false, 0
C_Secrets = { ShouldAurasBeSecret = function() return restricted end }
C_UnitAuras = {
    GetUnitAuras = function(unit, filter)
        assert(unit == "player" and filter == "HELPFUL" and not restricted)
        scans = scans + 1
        return auras
    end,
    GetAuraDataBySpellName = function() end,
}
M.spells[433] = "Food"
M.items = {
    [13452] = { name = "Mongoose", minLevel = 46, icon = 1 },
    [9179] = { name = "Greater Intellect", minLevel = 37, icon = 2 },
    [21023] = { name = "Dirge's Chops", spell = "Food", spellID = 433, icon = 3 },
    [9999] = { name = "Custom", spell = "Special", spellID = 98765, icon = 4 },
}
M.bags = { [13452] = 2, [9179] = 3, [21023] = 4, [9999] = 1 }
local ns = M.LoadAddon()
local S, Bar = ns.Settings, ns.Bar
M.Fire("ADDON_LOADED", "ForeverConsumables")
M.Fire("PLAYER_LOGIN")
M.flush()
S.Set("show_elixirs2", true)
local first, second = Bar.ButtonOf("elixirs"), Bar.ButtonOf("elixirs2")
local custom = Bar.ButtonOf("custom8")
local function aura(id, seconds)
    return { spellId = id, expirationTime = GetTime() + seconds }
end
local function buffs(...)
    auras = {...}
    M.Fire("UNIT_AURA", "player")
end
local function advance(seconds)
    M.now = GetTime() + seconds
    Bar.bar:GetScript("OnUpdate")(Bar.bar, seconds)
end

check("optional slots", #S.CUSTOM, 8)
for i = 4, 8 do check("new slot off " .. i, S.Get("show_custom" .. i), false) end
check("fill last slot", ns.Bags.AddCustom("custom8", "9179"), true)
check("secure item", custom:GetAttribute("item"), "item:9179")
check("binding", _G["BINDING_NAME_CLICK ForeverConsumablesButton_custom8:LeftButton"], "Custom 8")
ns.Locale.Set("deDE")
check("localized binding", _G["BINDING_NAME_CLICK ForeverConsumablesButton_custom8:LeftButton"], "Eigene 8")
M.Click(custom)
check("last slot usable", M.used[1], "item:9179")
buffs(aura(17538, 2510), aura(11396, 31.2))
check("no scans by default", scans, 0)
local height = Bar.bar:GetHeight()
S.Set("showBuffTimers", true)
check("one line below icons", Bar.bar:GetHeight(), height + ns.Layout.TIMER)
check("long buff", first.buffTime:GetText(), "41:50")
check("short buff", second.buffTime:GetText(), "0:32")
check("same item on custom", custom.buffTime:GetText(), "0:32")
check("count intact", custom.count:GetText(), "3")
local before = scans
M.Fire("UNIT_AURA", "target")
advance(1)
check("counts down", custom.buffTime:GetText(), "0:31")
check("no scan on tick or target change", scans, before)
advance(31)
check("expires without event", custom.buffTime:GetText(), "")
check("other buff continues", first.buffTime:GetText(), "41:18")

buffs(aura(1250940, 600), aura(11396, 300))
check("other crit elixir does not match Mongoose", first.buffTime:GetText(), "")
check("refresh", custom.buffTime:GetText(), "5:00")
ns.Choice.Set("elixirs", 9179)
Bar.Refresh()
check("new selection", first.buffTime:GetText(), "5:00")
check("old selection cleared", second.buffTime:GetText(), "")
S.Set("arrowMode", "BELOW")
check("arrow leaves room", select(5, first.arrow:GetPoint()), -ns.Layout.TIMER)
S.Set("size", 20)
check("narrow button", first.buffTime:GetText(), "5m")
S.Set("size", 36)

M.setCombat(true)
buffs(aura({}, 25), {spellId=11396, expirationTime={}}, aura(17538, 100))
check("hidden duration cleared", first.buffTime:GetText(), "")
check("other readable aura", second.buffTime:GetText(), "1:40")
restricted = true
advance(1)
check("lockdown after combat event clears cached time", second.buffTime:GetText(), "")
buffs(aura(17538, 60))
check("restricted scan cleared", second.buffTime:GetText(), "")
restricted = false
M.setCombat(false)
check("resumes after combat", second.buffTime:GetText(), "1:00")
buffs({spellId=17538, expirationTime=0}, {spellId=11396})
check("permanent", second.buffTime:GetText(), "")
check("no expiration", first.buffTime:GetText(), "")

ns.Bags.AddCustom("custom7", "9999")
ns.Choice.Set("food", 21023)
Bar.Refresh()
buffs(aura(98765, 15), aura(433, 10), aura(25661, 600))
check("custom use spell", Bar.ButtonOf("custom7").buffTime:GetText(), "0:15")
check("food uses Well Fed", Bar.ButtonOf("food").buffTime:GetText(), "10:00")
M.bags[9999] = 0
M.Fire("BAG_UPDATE_DELAYED")
check("no stale label", Bar.ButtonOf("custom7").buffTime:GetText(), "")
S.Set("showBuffTimers", false)
check("disabled clears", Bar.ButtonOf("food").buffTime:GetText(), "")
check("disabled stops ticking", Bar.bar:GetScript("OnUpdate"), nil)
M.done()
