-- PocketMessenger - by GG Forge
-- El botón flotante: siempre en pantalla (salvo /pm button), redondo, con los no
-- leídos encima. Clic abre o cierra la ventana; Shift + arrastrar lo mueve.
-- Cuando llega un susurro con la ventana cerrada, una tarjeta a su lado enseña
-- quién y qué; se cierra con su X, al abrir la ventana o sola a los 20 s.
local ADDON, ns = ...
local L = ns.L
local Brand = ns.Brand

local Button = {}
ns.Button = Button

local TOAST_TIME = 20   -- s que se ve la tarjeta si nadie la toca
local TOAST_CHARS = 110 -- bytes del mensaje en la tarjeta (dos líneas)

local button, toast, toastToken

-- La tarjeta va al lado del botón que tenga más sitio.
local function Anchor()
    toast:ClearAllPoints()
    local x = button:GetCenter()
    local width = UIParent:GetWidth()
    if x and width and x > width / 2 then
        toast:SetPoint("RIGHT", button, "LEFT", -6, 0)
    else
        toast:SetPoint("LEFT", button, "RIGHT", 6, 0)
    end
end

local function SavePlace(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    ns.db.buttonPos = { point, relPoint, x, y }
    if toast and toast:IsShown() then Anchor() end
end

-- Corta el texto sin partir una letra de varios bytes (tildes, ñ).
local function Short(text)
    if #text <= TOAST_CHARS then return text end
    return (text:sub(1, TOAST_CHARS):gsub("[\192-\255][\128-\191]*$", "")) .. "..."
end

function Button.HideToast()
    toastToken = nil
    if toast then toast:Hide() end
end

local function Create()
    if button then return end
    local db = ns.db
    local b = CreateFrame("Button", ADDON .. "Button", UIParent)
    b:SetSize(40, 40)
    b:SetFrameStrata("MEDIUM")
    b:SetClampedToScreen(true)
    b:SetMovable(true)
    b:RegisterForDrag("LeftButton")
    if db.buttonPos then
        b:SetPoint(db.buttonPos[1], UIParent, db.buttonPos[2], db.buttonPos[3], db.buttonPos[4])
    else
        b:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -230, -200)
    end
    b:SetNormalTexture(Brand.MEDIA .. "Button")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    -- Contador encima, en un marco hijo para que quede por delante del botón.
    local badge = CreateFrame("Frame", nil, b)
    badge:SetSize(18, 18)
    badge:SetPoint("TOPRIGHT", 4, 4)
    badge:SetFrameLevel(b:GetFrameLevel() + 2)
    local dot = badge:CreateTexture(nil, "ARTWORK")
    dot:SetAllPoints()
    dot:SetTexture(Brand.MEDIA .. "Dot")
    b.count = badge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.count:SetPoint("CENTER", 0, 0)
    b.badge = badge

    b:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
    b:SetScript("OnDragStop", SavePlace)
    b:SetScript("OnClick", function() ns.Window.Toggle() end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(ADDON)
        GameTooltip:AddLine(string.format(L.UNREAD, ns.Store.Unread(ns.db)), 1, 1, 1)
        GameTooltip:AddLine(L.BUTTON_TIP, 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button = b
end

local function CreateToast()
    local t = CreateFrame("Button", ADDON .. "Toast", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    t:SetSize(230, 48)
    t:SetFrameStrata("MEDIUM")
    t:SetClampedToScreen(true)
    t:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    t:SetBackdropColor(0, 0, 0, 0.9)
    t:SetBackdropBorderColor(0.9, 0.72, 0.3, 0.9)
    t.name = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.name:SetPoint("TOPLEFT", 8, -7)
    t.name:SetPoint("RIGHT", -22, 0)
    t.name:SetJustifyH("LEFT")
    t.text = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.text:SetPoint("TOPLEFT", 8, -20)
    t.text:SetPoint("BOTTOMRIGHT", -8, 5)
    t.text:SetJustifyH("LEFT")
    t.text:SetJustifyV("TOP")
    local close = CreateFrame("Button", nil, t, "UIPanelCloseButton")
    close:SetSize(18, 18)
    close:SetPoint("TOPRIGHT", 1, 1)
    close:SetScript("OnClick", Button.HideToast)
    t.close = close
    -- Clic en la tarjeta: abre esa conversación.
    t:SetScript("OnClick", function(self)
        local key = self.key
        Button.HideToast()
        ns.Window.Open(key)
    end)
    t:Hide()
    return t
end

-- Un susurro nuevo con la ventana cerrada.
function Button.Toast(key, conv, text)
    if not ns.db.button or ns.Window.IsOpen() then return end
    Create()
    toast = toast or CreateToast()
    toast.key = key
    toast.name:SetText(ns.ClassColor(conv.class) .. conv.name .. "|r")
    toast.text:SetText(Short(text))
    Anchor()
    toast:Show()
    local token = {}
    toastToken = token
    C_Timer.After(TOAST_TIME, function()
        if toastToken == token then Button.HideToast() end
    end)
end

-- Enseña el botón (o lo quita con /pm button) y pone los no leídos.
function Button.Update(unread)
    if not ns.db.button then
        if button then button:Hide() end
        Button.HideToast()
        return
    end
    Create()
    button:Show()
    button.badge:SetShown(unread > 0)
    button.count:SetText(unread > 99 and "99+" or unread)
    if unread == 0 or ns.Window.IsOpen() then Button.HideToast() end
end
