local M = dofile("mock.lua")
print("Release announcement")
local check = M.check
local function login(profiles)
    ForeverConsumablesProfiles = profiles
    local ns = M.LoadAddon()
    M.Fire("ADDON_LOADED", "ForeverConsumables")
    M.Fire("PLAYER_LOGIN")
    M.flush()
    return ns
end
local function loaded()
    M.Fire("LOADING_SCREEN_DISABLED")
    M.flush()
end

local original = StaticPopup_Show
local available = false
function StaticPopup_Show(...)
    original(...)
    if available then return {} end
end
local ns = login({ profiles = {Default = {size = 42}}, language = "deDE" })
check("silent at login", #M.popups, 0)
M.instance = "pvp"
loaded()
check("skip battleground", #M.popups, 0)
M.instance = false
M.Fire("LOADING_SCREEN_DISABLED")
M.Fire("LOADING_SCREEN_DISABLED")
M.setCombat(true)
M.flush()
check("defer through combat", #M.popups, 0)
M.setCombat(false)
check("one attempt", #M.popups, 1)
check("occupied slots do not mark seen", ns.AccountDB().newsSeen, nil)
available = true
loaded()
check("retry", #M.popups, 2)
check("account wide", ns.AccountDB().newsSeen, "1.12.0")
local popup = StaticPopupDialogs[M.popups[2].which]
check("localized", popup.button1, ns.Locales.deDE.NEWS_OPEN)
check("release in heading", popup.text:find("1.12.0",1,true) ~= nil, true)
local page
ns.Window.Open = function(i) page = i end
popup.OnAccept()
check("opens watcher", page, 6)
check("keeps settings", ns.DB().size, 42)
ns.SwitchProfile("Raid")
loaded()
check("once across profiles", #M.popups, 2)
ns.Locale.Set("frFR")
SlashCmdList.FOREVERCONSUMABLES("news")
check("manual replay", #M.popups, 3)
check("replay in new language", popup.button1, ns.Locales.frFR.NEWS_OPEN)
M.done()
