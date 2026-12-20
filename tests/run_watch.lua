local M = dofile("mock.lua")
print("Consumables Watcher")
local check = M.check
local step, group, assigned, spec, points, form
local auras, enchants = {}, {}
C_Timer.NewTicker = function(_, fn)
    assert(not step)
    step = fn
    return { Cancel = function() step = nil end }
end
C_UnitAuras = {
    GetUnitAuras = function() assert(not M.combat); return auras end,
    GetAuraDataBySpellName = function() end,
}
C_SpecializationInfo = {
    GetSpecialization = function() return spec end,
    GetSpecializationInfo = function(i)
        return i, "", "", nil, "NONE", nil, points and points[i]
    end,
}
Enum = { ItemEnchantType = { Temporary = 2, Imbue = 3 } }
C_Item.GetWeaponEnchantInfo = function(slot) return enchants[slot] or {} end
function IsInGroup() return group end
function UnitGroupRolesAssigned() return assigned end
DRUID_BEAR_FORM = 8
function GetShapeshiftFormID() return form end

local ns = M.LoadAddon()
local S, Watch = ns.Settings, ns.RaidWatch
M.spells[19705] = "Well Fed"
M.Fire("ADDON_LOADED", "ForeverConsumables")
M.Fire("PLAYER_LOGIN")
M.flush()
local function carry(items)
    M.bags = items
    for id in pairs(items) do
        M.items[id] = M.items[id] or {name = "Consumable " .. id, icon = id}
    end
    M.Fire("BAG_UPDATE_DELAYED")
end
local function zone(instance)
    M.instance = instance
    M.Fire("PLAYER_ENTERING_WORLD")
end
local function buff(id, seconds)
    auras = id and {{spellId=id, expirationTime=seconds and (GetTime()+seconds)}} or {}
    M.Fire("UNIT_AURA", "player")
end
local function visible(id, slot)
    local frame = M.byName.ForeverConsumablesWatcher
    if frame and frame:IsVisible() then
        for _, b in ipairs(frame.rows) do
            if b:IsVisible() and b.id == id and b.slot == slot then return b end
        end
    end
end
local function count()
    local n = 0
    for _, b in ipairs(ForeverConsumablesWatcher.rows) do if b:IsVisible() then n = n+1 end end
    return n
end

carry({[13511]=3})
check("solo off", step, nil)
zone("party")
check("dungeon off", step, nil)
zone("pvp")
ns.Slash.watch("")
check("no preview in battleground", step, nil)
zone("raid")
local f = ForeverConsumablesWatcher
check("raid defaults on", f:IsVisible(), true)
check("secure combat fallback", M.drivers[f:GetParent()].visibility, "[combat][dead] hide; show")
check("stock", visible(13511).time:GetText(), "×3")
S.Set("raidWatch", false)
check("raid disabled", f:IsVisible(), false)
S.Set("raidWatch", true)
zone("party")
S.Set("watchDungeon", true)
check("dungeon opt-in", f:IsVisible(), true)
zone(false)
S.Set("watchSolo", true)
check("solo opt-in", f:IsVisible(), true)
group = true
M.Fire("GROUP_ROSTER_UPDATE")
check("grouped outdoors", f:IsVisible(), false)
ns.Slash.watch("")
check("preview outdoors", f:IsVisible(), true)
for _, kind in ipairs({"arena","pvp","scenario"}) do
    zone(kind)
    ns.Slash.watch("")
    check(kind .. " blocked", f:IsVisible(), false)
    check(kind .. " clock stopped", step, nil)
end
zone(false)
check("preview ends at zone change", f:IsVisible(), false)
zone("raid")
M.setCombat(true)
check("combat hidden", f:IsVisible(), false)
check("no timer during combat", step, nil)
carry({})
M.Fire("UNIT_AURA", "player")
ns.Slash.watch("")
M.setCombat(false)
check("empty after combat", f:IsVisible(), false)
carry({[13511]=1})
M.setCombat(true)
M.setCombat(false)
check("returns after combat", f:IsVisible(), true)
M.dead = true
step()
check("dead", f:IsVisible(), false)
M.dead = false
step()
check("revived", f:IsVisible(), true)

S.Set("watchWidth", 390)
S.Set("watchScale", 120)
S.Set("watchRow", 34)
check("width", f:GetWidth(), 390)
check("scale", f:GetScale(), 1.2)
check("row", visible(13511):GetHeight(), 34)
function UIParent:GetTop() return 1000 end
function f:GetLeft() return 50 end
function f:GetTop() return 750 end
f.header:GetScript("OnDragStart")()
f.header:GetScript("OnDragStop")()
check("saved top", ns.CharDB().watchPosition.y, -100)
S.Set("watchScale", 100)
check("keep left on rescale", select(4, f:GetPoint()), 60)
ns.Slash.watch("reset")
check("reset", ns.CharDB().watchPosition, nil)

-- A flask always occupies the same slot, even after its last bottle.
spec = 2
carry({[13510]=1,[13511]=1,[13512]=1})
check("single flask", count(), 1)
check("holy", Watch.Role(), "heal")
M.Click(visible(13511))
check("use", M.used[1], "item:13511")
M.Click(visible(13511), "RightButton")
check("hide without using", #M.used, 1)
check("hidden", visible(13511), nil)
check("fallback flask", count(), 1)
for _, row in ipairs(ns.OptionsSpec()) do
    if row.settingKey == "watchHidden" then
        check("restore choice", row.choices()[2].value, 13511)
        row.set(13511)
    end
end
check("restored", visible(13511) ~= nil, true)
S.Set("watch_flasks", false)
check("category hidden", count(), 0)
S.Set("watch_flasks", true)
spec = 3
M.Fire("PLAYER_TALENT_UPDATE")
check("shadow", visible(13512) ~= nil, true)
M.class = "WARRIOR"
step()
check("protection", visible(13510) ~= nil, true)
M.class = "DRUID"
spec = 2
check("cat", Watch.Role(), "physical")
form = DRUID_BEAR_FORM
check("bear", Watch.Role(), "tank")
assigned = "DAMAGER"
check("assigned cat", Watch.Role(), "physical")
form, assigned = nil, "TANK"
check("assigned bear", Watch.Role(), "tank")
spec, assigned, M.class, points = nil, nil, "SHAMAN", {0,10,41}
check("talent points", Watch.Role(), "heal")
S.Set("watchRole", "TANK")
check("manual override", Watch.Role(), "tank")
S.Set("watchRole", "AUTO")
spec, points, M.class = 2, nil, "PRIEST"
carry({[13511]=2})
buff(17628,300)
check("other flask, exact 5 minutes", count(), 0)
M.now = GetTime() + 1
step()
check("cross threshold without event", visible(13511).time:GetText(), "4:59")
M.now = GetTime() + 250
step()
check("countdown", visible(13511).time:GetText(), "0:49")
buff(17627,7200)
check("fresh flask", count(), 0)
buff(17627)
check("unknown duration", count(), 0)
buff({},1)
check("unreadable aura", count(), 0)
buff(nil)
carry({[13511]=0,[13446]=3})
check("zero stock and instant potion", count(), 0)
M.items[13511].minLevel = 61
carry({[13511]=1})
check("above level", count(), 0)
M.items[13511].minLevel = 1
M.items[13511].uncached = true
carry({[13511]=1})
check("unloaded", count(), 0)
M.items[13511].uncached = nil

-- Only the active 2% crit elixir can be refreshed, even below five minutes.
local mongoose, owl, sages, whale, grizzly = 13452, 250337, 250338, 250348, 250351
carry({[mongoose]=1})
check("healer can use Mongoose", visible(mongoose) ~= nil, true)
spec = 3
step()
check("caster can use Mongoose", visible(mongoose) ~= nil, true)
buff(17535,900)
check("plain Intellect/Spirit Sages has no crit", visible(mongoose) ~= nil, true)
buff(nil)
carry({[mongoose]=1,[owl]=1,[sages]=1,[whale]=1,[grizzly]=1})
check("one crit elixir for casters", count(), 1)
check("caster prefers Owl", visible(owl) ~= nil, true)
auras = {{spellId=1459},{spellId=14752}}
M.Fire("UNIT_AURA","player")
check("Intellect and Spirit covered, use Mongoose", visible(mongoose) ~= nil, true)
for item, aura in pairs({[mongoose]=17538,[owl]=1250940,[sages]=1250941,[whale]=1250981}) do
    buff(aura,900)
    check("no alternatives while active " .. item, count(), 0)
    buff(aura,120)
    check("single refresh " .. item, count(), 1)
    local row = visible(item)
    check("refresh same elixir " .. item, row and row.time:GetText(), "2:00")
end
buff(1250986,60)
check("active Grizzly blocks caster alternatives", count(), 0)
carry({[owl]=1,[sages]=1})
buff(17538,15)
check("last Mongoose consumed, no early replacement", count(), 0)
buff(nil)
check("alternatives return on expiry", visible(owl) ~= nil, true)
spec = 2
step()
check("healer prefers Sages", visible(sages) ~= nil, true)

-- Drinking one elixir removes its row. The remaining icons share the
-- cooldown, independently of the stock or buff time on the right.
carry({[250333]=1,[9179]=5,[13445]=4,[13511]=2})
buff(1250926,1800)
check("used elixir disappears", visible(250333), nil)
local started = GetTime()
for _, id in ipairs({9179,13445,13511}) do M.cooldowns[id] = {started,3.5} end
M.Fire("BAG_UPDATE_COOLDOWN")
local intellect, armor = visible(9179), visible(13445)
check("immediate cooldown", intellect.cooldown:GetText(), "4")
check("shared cooldown", armor.cooldown:GetText(), "4")
check("stock during cooldown", armor.time:GetText(), "×4")
check("no flask countdown", visible(13511).cooldown:IsShown(), false)
buff(11396,100)
check("reused row clears countdown", visible(250333).cooldown:IsShown(), false)
intellect = visible(9179)
check("countdown follows item", intellect.cooldown:GetText(), "4")
check("buff time during cooldown", intellect.time:GetText(), "1:40")
M.now = started + 0.6
intellect:GetScript("OnUpdate")(intellect)
check("fraction rounds up", intellect.cooldown:GetText(), "3")
M.now = started + 3.49
intellect:GetScript("OnUpdate")(intellect)
check("last fraction", intellect.cooldown:GetText(), "1")
M.now = started + 3.5
intellect:GetScript("OnUpdate")(intellect)
check("ready without event", intellect.cooldown:IsShown(), false)
check("ready stops clock", intellect:GetScript("OnUpdate"), nil)
check("ready restores icon", intellect.icon._vertex[1], 1)
M.cooldowns[9179] = {{},{}}
step()
check("unreadable cooldown", intellect.cooldown:IsShown(), false)
M.cooldowns = {}
buff(nil)

carry({[13511]=1,[250337]=1,[250338]=1,[250333]=1,[249870]=1,[13931]=1,[13930]=1})
check("flask, one crit elixir, healing and one food", count(), 4)
check("healing food", visible(249870) ~= nil, true)
-- The short eating aura arrives before Well Fed, even when eating from a bag.
M.spells[433], M.spells[1248377], M.spells[1249914] = "Essen", "Nahrhaftes Essen", "Nahrhaftes Getränk"
local function eating(id, name, oldBuff)
    auras = {{spellId=id, name=name, expirationTime=GetTime()+18}}
    if oldBuff then auras[2] = {spellId=1249520, expirationTime=GetTime()+60} end
    M.Fire("UNIT_AURA","player")
end
eating(1249503, "Nahrhaftes Essen")
check("hide all food while eating", visible(249870), nil)
check("other reminders remain", count(), 3)
buff(nil)
check("interrupted meal", visible(249870) ~= nil, true)
eating(1249925, "Nahrhaftes Getränk", true)
check("buff drink overrides expiring Well Fed", visible(249870), nil)
buff(1249520,60)
check("interrupted refresh keeps old time", visible(249870).time:GetText(), "1:00")
eating(430, "Trinken")
check("ordinary water still needs food", visible(249870).time:GetText(), "×1")
eating(1131, "Essen")
check("classic eating aura", visible(249870), nil)
buff(1249520,900)
check("other Well Fed", visible(249870), nil)
carry({[249870]=1})
buff(nil)
eating(1249925, "Nahrhaftes Getränk")
check("last reminder hides window", f:IsVisible(), false)
buff(nil)
check("interruption brings window back", f:IsVisible(), true)
carry({[955]=1,[9179]=1,[12458]=1})
check("one intellect source", count(), 1)
buff(1459,20)
check("class buff blocks even when expiring", count(), 0)
buff(nil)
S.Set("watch_juju",false)
S.Set("watch_elixirs",false)
check("scroll targets the player", visible(955):GetAttribute("unit1"), "player")
S.Set("watch_scrolls",false)
check("scroll disabled", count(), 0)
S.Set("watch_scrolls",true)
carry({[211954]=1})
check("mage scroll ignored on priest", count(), 0)
M.class = "MAGE"
step()
check("mage scroll on mage", count(), 1)
M.class = "PRIEST"
carry({[20748]=1,[20749]=1,[23123]=1})
check("no weapon", count(), 0)
M.worn[16], M.items[35] = 35, {classID=2,subclassID=10}
M.Fire("PLAYER_EQUIPMENT_CHANGED")
check("one oil", count(), 1)
check("healer uses mana oil on main hand", visible(20748,16):GetAttribute("target-slot"), 16)
spec = 3
step()
check("caster uses wizard oil", visible(20749,16) ~= nil, true)
enchants[0] = {{hasEnchant=true,enchantType=2,timeLeft=310000}}
M.Fire("WEAPON_ENCHANT_CHANGED")
check("any active oil", count(), 0)
enchants[0][1].timeLeft = 121000
step()
check("oil milliseconds", visible(20749,16).time:GetText(), "2:01")
M.class = "ROGUE"
M.items[36] = {classID=2,subclassID=15}
M.worn[16], M.worn[17] = 36, 36
enchants[0][1].timeLeft = 1000000
carry({[12404]=2,[12643]=1,[8928]=2})
check("only off hand needs sharpening", visible(12404,17):GetAttribute("target-slot"), 17)
check("no blunt stone on dagger", visible(12643,17), nil)
check("poison independent of stone", count(), 3)
enchants[1] = {{hasEnchant=true,enchantType=3,timeLeft=800000}}
step()
check("off hand poisoned", visible(8928,17), nil)
check("main hand needs poison", visible(8928,16) ~= nil, true)
enchants = {}
carry({[12404]=1})
check("one stone for two weapons", count(), 1)
zone(false)
carry({})
ns.Slash.watch("")
check("preview can move even empty", f.empty:IsVisible(), true)
check("no invented buttons", count(), 0)
ns.Slash.watch("")
check("end preview", f:IsVisible(), false)
M.done()
