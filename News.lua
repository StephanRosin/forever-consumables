-- Update this version and NEWS_TEXT only for releases with an announcement.
local _, ns = ...
local L = ns.L
local VERSION = "1.12.0"
local DIALOG = "FOREVERCONSUMABLES_NEWS"
local pending = false

local function openWatcher()
    local page = 0
    for _, row in ipairs(ns.OptionsSpec()) do
        if row.type == "tab" then
            page = page + 1
            if row.label == "TAB_WATCH" then return ns.Window.Open(page) end
        end
    end
end

StaticPopupDialogs[DIALOG] = {
    text = "", button1 = "", button2 = CLOSE or "Close",
    OnAccept = openWatcher, timeout = 0, hideOnEscape = true,
}

local function show()
    local _, kind = IsInInstance()
    if kind == "pvp" or kind == "arena" then return end
    local popup = StaticPopupDialogs[DIALOG]
    popup.text = ("|cffffcc55%s %s|r\n\n|cffffffff%s|r"):format(L.ADDON_NAME, VERSION, L.NEWS_TEXT)
    popup.button1 = L.NEWS_OPEN
    if StaticPopup_Show(DIALOG) then ns.AccountDB().newsSeen = VERSION end
end

ns.Slash.news = function() ns.AfterCombat("newsManual", show) end

ns.On("PLAYER_LOGIN", function()
    local account = ns.AccountDB()
    if ns.freshInstall then account.newsSeen = VERSION end
end)

-- The loading screen closes open dialogs. Wait until the UI has settled,
-- and retry on a later screen if all popup slots were occupied.
ns.On("LOADING_SCREEN_DISABLED", function()
    if pending or ns.AccountDB().newsSeen == VERSION then return end
    pending = true
    C_Timer.After(3, function()
        ns.AfterCombat("news", function()
            pending = false
            if ns.AccountDB().newsSeen ~= VERSION then show() end
        end)
    end)
end)
