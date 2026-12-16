-- PocketMessenger - by GG Forge
-- La ventana: lista de conversaciones a la izquierda (estado y no leídos) y, a la
-- derecha, el historial y la caja para responder. Se crea al abrirla por primera
-- vez y solo se repinta con ella abierta. Enviar necesita que el jugador pulse
-- Enter en la caja: la ventana nunca envía nada sola.
local ADDON, ns = ...
local L = ns.L
local Brand = ns.Brand
local Store = ns.Store

local Window = {}
ns.Window = Window

local ROW_H, LIST_W = 16, 130
local TOP, BOTTOM = 24, 26  -- título arriba, crédito de GG Forge abajo
local BOX_H = 22            -- caja para escribir

local frame
local selected    -- clave de la conversación abierta
local offset = 0  -- primera fila visible de la lista
local sorted = {}

local GRAY = "|cff808080"

local function ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then
        local function Byte(v) return math.floor(v * 255 + 0.5) end
        return string.format("|cff%02x%02x%02x", Byte(c.r), Byte(c.g), Byte(c.b))
    end
    return "|cffffffff"
end
ns.ClassColor = ClassColor

local function WhisperColor(kind)
    local info = ChatTypeInfo and ChatTypeInfo[kind]
    if info and info.r then return info.r, info.g, info.b end
    return 1, 0.5, 1
end

-- "[12:30] [Nombre]: texto" con el color de los susurros del juego. El nombre es un
-- enlace de jugador, como en el chat: clic derecho abre el menú del jugador.
local function Line(conv, key, m)
    local stamp = GRAY .. "[" .. date("%H:%M", m[1]) .. "]|r "
    local dir = m[3]
    if dir == Store.SYS then return stamp .. m[2], 1, 0.3, 0.3 end
    local kind = conv.bn and "BN_WHISPER" or "WHISPER"
    if dir == Store.OUT then
        local r, g, b = WhisperColor(kind .. "_INFORM")
        return stamp .. L.YOU .. ": " .. m[2], r, g, b
    end
    local r, g, b = WhisperColor(kind)
    local name = "[" .. ClassColor(conv.class) .. conv.name .. "|r]"
    local ref = ns.PlayerRef(key, conv)
    if ref then name = "|H" .. ref .. "|h" .. name .. "|h" end
    return stamp .. name .. ": " .. m[2], r, g, b
end

local function Header(conv)
    local status = ns.Status(selected, conv)
    local text = ClassColor(conv.class) .. conv.name .. "|r"
    if status == true then
        text = text .. "  |cff40ff40" .. L.ONLINE .. "|r"
    elseif status == false then
        text = text .. "  " .. GRAY .. L.OFFLINE .. "|r"
    end
    frame.header:SetText(text)
end

------------------------------------------------------------------------
-- Lista: conversaciones arriba y, debajo, la sección de reclutamiento
-- (susurros de GuildHerald sin respuesta, 24 h), que se pliega con un clic.
------------------------------------------------------------------------

local pendingList = {}
local entries = {} -- filas de la lista: { kind = "conv" | "head" | "pending", key, conv }

-- La conversación de una clave: la guardada o, si es un reclutamiento pendiente,
-- una vista de solo lectura con tu mensaje.
local function View(key)
    if not key then return end
    local db = ns.db
    if db.convs[key] then return db.convs[key] end
    local p = db.pending[key]
    if p then return Store.PendingView(p) end
end

local function BuildEntries()
    local db = ns.db
    Store.Sorted(db, sorted)
    Store.SortedPending(db, pendingList, GetServerTime())
    local n = 0
    local function Push(kind, key, conv)
        n = n + 1
        local e = entries[n] or {}
        e.kind, e.key, e.conv = kind, key, conv
        entries[n] = e
    end
    for _, e in ipairs(sorted) do Push("conv", e.key, e.conv) end
    if #pendingList > 0 then
        Push("head")
        if not db.recruitsFolded then
            for _, e in ipairs(pendingList) do Push("pending", e.key, Store.PendingView(e.p)) end
        end
    end
    for i = #entries, n + 1, -1 do entries[i] = nil end
end

local function VisibleRows()
    return math.max(1, math.floor((frame:GetHeight() - TOP - BOTTOM) / ROW_H))
end

local function Ago(t)
    return math.max(1, math.floor((GetServerTime() - t) / 60))
end

local function RowEnter(row)
    if not row.kind then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if row.kind == "head" then
        GameTooltip:AddLine(L.RECRUITS_TIP, 1, 1, 1, true)
    else
        GameTooltip:AddLine(row.conv.name)
        if row.kind == "pending" then
            GameTooltip:AddLine(string.format(L.RECRUIT_AGO, Ago(row.conv.last)), 0.8, 0.8, 0.8, true)
        end
        GameTooltip:AddLine(L.ROW_TIP, 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end

local function RowLeave() GameTooltip:Hide() end

local RefreshList

local function RowClick(row, button)
    if not row.kind then return end
    if row.kind == "head" then
        ns.db.recruitsFolded = not ns.db.recruitsFolded or nil
        RefreshList()
        return
    end
    if button == "RightButton" then
        if IsShiftKeyDown() then
            ns.Delete(row.key)
        else
            ns.PlayerMenu(row.key, row.conv)
        end
        return
    end
    Window.Select(row.key)
    frame.box:SetFocus()
end

local function CreateRow(i)
    local row = CreateFrame("Button", nil, frame)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", 6, -TOP - (i - 1) * ROW_H)
    row:SetWidth(LIST_W - 6)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(1, 1, 1, 0.12)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetSize(6, 6)
    row.dot:SetPoint("LEFT", 3, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 13, 0)
    row.name:SetPoint("RIGHT", -22, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.count:SetPoint("RIGHT", -3, 0)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", RowLeave)
    row:SetScript("OnClick", RowClick)
    frame.rows[i] = row
    return row
end

local function FillRow(row, e)
    row.kind, row.key, row.conv = e.kind, e.key, e.conv
    if e.kind == "head" then
        local mark = ns.db.recruitsFolded and "+ " or "- "
        row.name:SetText("|cffe6b84d" .. mark .. string.format(L.RECRUITS, #pendingList) .. "|r")
        row.count:SetText("")
        row.sel:Hide()
        row.dot:Hide()
        return
    end
    local conv = e.conv
    if e.kind == "pending" then
        row.name:SetText(GRAY .. conv.name .. "|r") -- apagado: aún no ha contestado
    else
        row.name:SetText(ClassColor(conv.class) .. conv.name .. "|r")
    end
    row.count:SetText((conv.unread or 0) > 0 and conv.unread or "")
    row.sel:SetShown(e.key == selected)
    local status = ns.Status(e.key, conv)
    row.dot:SetShown(status ~= nil)
    if status then row.dot:SetColorTexture(0.25, 1, 0.25) else row.dot:SetColorTexture(0.5, 0.5, 0.5) end
end

RefreshList = function()
    BuildEntries()
    local rows = VisibleRows()
    offset = math.max(0, math.min(offset, #entries - rows))
    local shown = 0
    for i = 1, rows do
        local e = entries[offset + i]
        if not e then break end
        shown = i
        local row = frame.rows[i] or CreateRow(i)
        FillRow(row, e)
        row:Show()
    end
    for i = shown + 1, #frame.rows do
        frame.rows[i].kind, frame.rows[i].key = nil, nil
        frame.rows[i]:Hide()
    end
    local n = Store.Unread(ns.db)
    frame.title:SetText(n > 0 and (ADDON .. " (" .. n .. ")") or ADDON)
end

------------------------------------------------------------------------
-- Conversación abierta
------------------------------------------------------------------------

local function ShowConversation()
    local conv = View(selected)
    frame.history:Clear()
    if not conv then
        selected = nil
        frame.header:SetText("")
        frame.hint:SetText((next(ns.db.convs) or next(ns.db.pending)) and L.PICK or L.EMPTY)
        frame.hint:Show()
        frame.box:Hide()
        return
    end
    frame.hint:Hide()
    frame.box:Show()
    for _, m in ipairs(conv.msgs) do frame.history:AddMessage(Line(conv, selected, m)) end
    frame.history:ScrollToBottom()
    Header(conv)
end

function Window.Select(key)
    selected = key
    local conv = key and ns.db.convs[key]
    if conv then conv.unread = 0 end
    if frame and frame:IsShown() then
        ShowConversation()
        RefreshList()
    end
    ns.UpdateUnread()
end

-- Un mensaje nuevo en la conversación abierta se añade sin repintar el historial.
function Window.Added(key, m)
    if not frame or not frame:IsShown() then return end
    if selected and not View(selected) then ShowConversation() end -- se fue por el tope
    if key == selected then
        local conv = ns.db.convs[key]
        frame.history:AddMessage(Line(conv, key, m))
        Header(conv)
    end
    RefreshList()
end

function Window.Refresh()
    if not frame or not frame:IsShown() then return end
    if selected and not View(selected) then ShowConversation() end
    if selected then Header(View(selected)) end
    RefreshList()
end

-- El jugador la está leyendo: lo que llegue no cuenta como no leído.
function Window.Reading(key)
    return frame ~= nil and frame:IsShown() and selected == key
end

function Window.IsOpen() return frame ~= nil and frame:IsShown() end

------------------------------------------------------------------------
-- Creación
------------------------------------------------------------------------

local function SavePlace(self)
    local point, _, relPoint, x, y = self:GetPoint()
    ns.db.pos = { point, relPoint, x, y }
    ns.db.size = { self:GetWidth(), self:GetHeight() }
end

local function Send(box)
    local text = strtrim(box:GetText() or "")
    if text ~= "" and selected and ns.Send(selected, text) then
        box:SetText("")
    elseif text == "" then
        box:ClearFocus()
    end
end

local function CreateMainFrame()
    local db = ns.db
    local name = ADDON .. "Frame"
    local f = CreateFrame("Frame", name, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(db.size and db.size[1] or 440, db.size and db.size[2] or 260)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetResizable(true)
    if f.SetResizeBounds then
        f:SetResizeBounds(340, 180, 900, 700)
    else
        f:SetMinResize(340, 180)
        f:SetMaxResize(900, 700)
    end
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePlace(self)
    end)
    if db.pos then
        f:SetPoint(db.pos[1], UIParent, db.pos[2], db.pos[3], db.pos[4])
    else
        f:SetPoint("CENTER", 0, 80)
    end
    f:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    f:SetBackdropColor(0, 0, 0, 0.85)
    f:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.9)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(Brand.MEDIA .. "Icon")
    icon:SetSize(14, 14)
    icon:SetPoint("TOPLEFT", 6, -5)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.title:SetPoint("LEFT", icon, "RIGHT", 4, 0)
    f.title:SetText(ADDON)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", 1, 1)

    -- Lista (rueda del ratón para desplazarla)
    f.rows = {}
    local list = CreateFrame("Frame", nil, f)
    list:SetPoint("TOPLEFT", 4, -TOP)
    list:SetPoint("BOTTOMLEFT", 4, BOTTOM)
    list:SetWidth(LIST_W)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        offset = offset - delta
        RefreshList()
    end)
    local split = f:CreateTexture(nil, "ARTWORK")
    split:SetColorTexture(0.6, 0.6, 0.6, 0.3)
    split:SetWidth(1)
    split:SetPoint("TOPLEFT", LIST_W + 4, -TOP + 2)
    split:SetPoint("BOTTOMLEFT", LIST_W + 4, BOTTOM - 2)

    -- Conversación
    f.header = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.header:SetPoint("TOPLEFT", LIST_W + 12, -TOP + 2)
    f.header:SetPoint("RIGHT", -8, 0)
    f.header:SetJustifyH("LEFT")

    local history = CreateFrame("ScrollingMessageFrame", nil, f)
    history:SetPoint("TOPLEFT", LIST_W + 12, -TOP - 14)
    history:SetPoint("BOTTOMRIGHT", -8, BOTTOM + BOX_H + 4)
    history:SetFontObject(ChatFontNormal)
    history:SetJustifyH("LEFT")
    history:SetFading(false)
    history:SetMaxLines(Store.MAX_MSGS)
    history:SetHyperlinksEnabled(true)
    -- Nombre del jugador: clic izquierdo, responder aquí; clic derecho, el menú de
    -- PocketMessenger (no el del juego, que abierto desde un addon da errores).
    -- El resto de enlaces (objetos, hechizos...) se abren como en el chat.
    history:SetScript("OnHyperlinkClick", function(_, link, text, button)
        if link:match("^player:") or link:match("^BNplayer:") then
            if button == "RightButton" then
                ns.PlayerMenu(selected, View(selected))
            elseif button == "LeftButton" then
                frame.box:SetFocus()
            end
        elseif SetItemRef then
            SetItemRef(link, text, button, DEFAULT_CHAT_FRAME)
        end
    end)
    history:EnableMouseWheel(true)
    history:SetScript("OnMouseWheel", function(self, delta)
        if delta > 0 then self:ScrollUp() else self:ScrollDown() end
    end)
    f.history = history

    f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.hint:SetPoint("TOPLEFT", LIST_W + 12, -TOP - 14)
    f.hint:SetPoint("RIGHT", -8, 0)
    f.hint:SetJustifyH("LEFT")

    local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    box:SetHeight(BOX_H)
    box:SetPoint("BOTTOMLEFT", LIST_W + 16, BOTTOM)
    box:SetPoint("BOTTOMRIGHT", -10, BOTTOM)
    box:SetAutoFocus(false)
    box:SetMaxLetters(255)
    box:SetScript("OnEnterPressed", Send)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    f.box = box

    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMLEFT", 2, 2)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:GetNormalTexture():SetTexCoord(1, 0, 0, 1) -- esquina izquierda: la derecha es para la marca
    grip:GetHighlightTexture():SetTexCoord(1, 0, 0, 1)
    grip:GetPushedTexture():SetTexCoord(1, 0, 0, 1)
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMLEFT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        SavePlace(f)
        RefreshList()
    end)

    Brand.AddLogo(f, 0.06)
    Brand.AddCredit(f)

    f:SetScript("OnShow", function()
        ns.Opened()
        -- Abre la primera conversación sin leer, o la más reciente.
        if not View(selected) then
            Store.Sorted(db, sorted)
            selected = sorted[1] and sorted[1].key
            for _, e in ipairs(sorted) do
                if (e.conv.unread or 0) > 0 then selected = e.key break end
            end
        end
        Window.Select(selected)
    end)
    f:SetScript("OnHide", function()
        box:ClearFocus()
        ns.Closed()
    end)
    tinsert(UISpecialFrames, name) -- se cierra con Escape
    f:Hide()
    return f
end

function Window.Toggle()
    frame = frame or CreateMainFrame()
    frame:SetShown(not frame:IsShown())
end

function Window.Open(key, focus)
    frame = frame or CreateMainFrame()
    if key then selected = key end
    if frame:IsShown() then Window.Select(selected) else frame:Show() end
    if focus and frame.box:IsShown() then frame.box:SetFocus() end
end

-- Caja con un texto listo para Ctrl+C (los addons no pueden usar el portapapeles).
local copyBox
function Window.Copy(text)
    frame = frame or CreateMainFrame()
    if not frame:IsShown() then frame:Show() end
    if not copyBox then
        copyBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        copyBox:SetSize(200, 20)
        copyBox:SetPoint("TOPRIGHT", -30, -TOP - 12)
        copyBox:SetAutoFocus(false)
        copyBox:SetFrameLevel(frame.history:GetFrameLevel() + 5)
        local hint = copyBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        hint:SetPoint("TOPLEFT", copyBox, "BOTTOMLEFT", -4, -2)
        hint:SetText(L.COPY)
        local function Close(self)
            self:ClearFocus()
            self:Hide()
        end
        copyBox:SetScript("OnEscapePressed", Close)
        copyBox:SetScript("OnEnterPressed", Close)
        copyBox:SetScript("OnEditFocusLost", Close)
        copyBox:SetScript("OnTextChanged", function(self, userInput)
            if userInput then
                self:SetText(self.value)
                self:HighlightText()
            end
        end)
        frame.copy = copyBox
    end
    copyBox.value = text
    copyBox:SetText(text)
    copyBox:Show()
    copyBox:SetFocus()
    copyBox:HighlightText()
end
