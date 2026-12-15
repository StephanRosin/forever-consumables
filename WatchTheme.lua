-- The watcher follows the central theme. Without the hub it borrows
-- Unit Frames' current theme, or another loaded Forever window's.
local _, ns = ...
local Style = ns.Style
local Theme = {}
ns.WatchTheme = Theme

local function current(lib)
    if not lib or not lib.THEMES then return "CLASSIC" end
    local hub = lib.Hub and lib.Hub()
    if hub and hub.Theme then return hub.Theme(), hub.Color() end
    local registry = _G.ForeverThemes or {}
    local source = registry.ForeverUnitFrames or registry.ForeverCombatMeter or registry.ForeverQuestLog
    if source then return source.Current(), source.Color and source.Color() end
    return "CLASSIC"
end

local function tiled(region, path)
    region:SetTexture(path, "REPEAT", "REPEAT")
    region:SetHorizTile(true)
    region:SetVertTile(true)
end

local function paintEdges(frame, lib, art, rim)
    for _, edge in ipairs(frame.edges) do edge:SetColorTexture(unpack(rim)) end
    local size = art.frameSize or 1
    for i, edge in ipairs(frame.trim) do
        edge:SetShown(art.frame ~= nil)
        if art.frame then
            if i <= 2 then edge:SetHeight(size) else edge:SetWidth(size) end
            tiled(edge, lib.Texture(art.frame))
        end
    end
    for i, corner in ipairs(frame.corners) do
        corner:Hide()
        for _, n in ipairs(art.corners or {}) do
            if i == n and art.ornament then
                corner:SetTexture(lib.Texture(art.ornament))
                corner:SetVertexColor(unpack(art.ornamentColor or {1,1,1,1}))
                corner:Show()
            end
        end
    end
end

function Theme.Create(frame)
    frame.back = frame:CreateTexture(nil, "BACKGROUND")
    frame.back:SetAllPoints()
    frame.shade = Style.Fill(frame, "bg", "BACKGROUND")
    frame.band = Style.Fill(frame.header, "panel")
    frame.wedge = frame.header:CreateTexture(nil, "ARTWORK")
    frame.wedge:SetPoint("TOPLEFT")
    frame.line = frame.header:CreateTexture(nil, "BORDER")
    frame.line:SetPoint("BOTTOMLEFT")
    frame.line:SetPoint("BOTTOMRIGHT")
    frame.line:SetHeight(1)
    frame.trim = Style.Border(frame)
    Style.Border(frame)
    frame.corners = {}
    for i, point in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"}) do
        local t = frame:CreateTexture(nil, "OVERLAY")
        t:SetPoint(point)
        t:SetSize(14, 14)
        local x, y = (i-1)%2, i > 2 and 1 or 0
        t:SetTexCoord(x, 1-x, y, 1-y)
        frame.corners[i] = t
    end
end

local function font(lib, name)
    if name and lib.LatinClient() then return lib.FontPath(name) or ns.Media.FontPath(name) end
    return ns.Media.FontPath("Friz Quadrata")
end

local function paint(frame, lib, id, color)
    local art = lib and lib.THEMES and lib.THEMES[id] or {}
    local rim = art.back and (lib.Rim(id,color) or art.rim) or Style.COLORS.border
    local accent = art.back and lib.Accent(id,color) or nil
    local base = art.back and lib.BaseTheme(id) or "CLASSIC"
    local light = base == "PARCHMENT" or (base == "COMIC" and not lib.DarkPaper(id,color))
    local ink = {0.10,0.075,0.06}
    frame.ink = light and ink or Style.COLORS.text
    frame.warning = light and {0.63,0.09,0.02} or {1,0.54,0.19}
    frame.body = font(lib, art.bodyFont or art.font)
    frame.size = 12 + (not art.bodyFont and art.fontSizeAdd or 0)
    frame.back:SetShown(art.back ~= nil)
    if art.back then
        tiled(frame.back, lib.Texture(lib.Back(art,id,color)))
        frame.back:SetVertexColor(unpack(lib.Tint(art,id,color) or {1,1,1,1}))
    end
    local shade = base == "GLASS" and 0.68 or base == "FROST" and 0.50 or 0
    frame.shade:SetColorTexture(0,0,0,art.back and shade or 0.80)
    paintEdges(frame, lib, art, rim)

    local height = frame.header:GetHeight()
    local inset = 10
    frame.wedge:SetShown(art.wedge ~= nil)
    if art.wedge then
        frame.wedge:SetSize(height, height)
        frame.wedge:SetTexture(lib.Texture(art.wedge))
        frame.wedge:SetTexCoord(0,lib.WEDGE_PART,0,1)
        frame.wedge:SetVertexColor(unpack(lib.WedgeColor(art,id,color)))
        inset = lib.WedgeReach(height, height/2) + lib.TITLE_GAP
    end
    if art.banner and not art.bannerTile then
        frame.band:SetTexture(lib.Texture(art.banner))
    else
        frame.band:SetColorTexture(0,0,0,art.strip and 1 or light and 0.09 or 0.32)
    end
    frame.line:SetHeight(art.ruleSize or 1)
    frame.line:SetColorTexture(unpack(art.rule or rim))
    frame.title:ClearAllPoints()
    frame.title:SetPoint("LEFT", frame.header, "LEFT", inset, 0)
    frame.title:SetPoint("RIGHT", frame.role, "LEFT", -5, 0)
    frame.title:SetTextColor(unpack(light and ink or accent or Style.COLORS.accent))
    frame.title:SetFont(font(lib,art.font), 13 + (art.fontSizeAdd or 0), "")
    frame.role:SetFont(frame.body, frame.size, "")
    frame.role:SetTextColor(unpack(frame.ink))
    frame.title:SetShadowOffset(0,0)
    frame.role:SetShadowOffset(0,0)
end

function Theme.Apply(frame)
    local lib = _G.LibForeverThemes
    local id, color = current(lib)
    if frame.theme == id and frame.color == color then return end
    paint(frame, lib, id, color)
    frame.theme, frame.color = id, color
end
