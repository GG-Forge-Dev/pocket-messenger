-- Tests de la ventana y los comandos. Cada función recibe ns (la tabla común del
-- addon) y WOW (las ayudas de wow_mock.lua). Un error o un assert que falla = test en rojo.
local T = {}

local function Reset(ns)
    wipe(ns.db.convs)
    wipe(ns.db.pending)
    local frame = _G[ADDON_NAME .. "Frame"]
    if frame then frame:Hide() end
end

T["/hush (sin nada) crea la ventana al abrirla y la cierra"] = function(ns, WOW)
    Reset(ns)
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame == nil, "la ventana no debe existir antes de abrirla")
    WOW.slash("/hush")
    frame = _G[ADDON_NAME .. "Frame"]
    assert(frame and frame:IsShown(), "la ventana debería estar abierta")
    assert(frame.hint:IsShown() and frame.hint:GetText() == ns.L.EMPTY, "sin susurros lo dice")
    assert(not frame.box:IsShown(), "sin conversación no hay caja para escribir")
    WOW.slash("/hush")
    assert(not frame:IsShown(), "la ventana debería estar cerrada")
end

T["la ventana se cierra con Escape"] = function()
    local found = false
    for _, name in ipairs(UISpecialFrames) do
        if name == ADDON_NAME .. "Frame" then found = true end
    end
    assert(found, "falta en UISpecialFrames")
end

T["la marca enseña la web de GG Forge para copiar"] = function(ns, WOW)
    WOW.slash("/hush")
    local frame = _G[ADDON_NAME .. "Frame"]
    if not frame:IsShown() then WOW.slash("/hush") end
    local credit = WOW.find(frame, function(o)
        return o.kind == "Button" and WOW.find(o, function(c) return c.text == ns.L.DEVELOPED end)
    end)
    assert(credit, "falta el crédito 'Desarrollado por GG Forge'")
    credit:Click()
    local box = WOW.find(credit, function(o) return o.kind == "EditBox" end)
        or WOW.find(frame, function(o) return o.kind == "EditBox" and o ~= frame.box end)
    assert(box and box:IsShown(), "la caja con la web debería verse")
    local url = box:GetText()
    assert(url:match("^https://gg%-forge%.com/") and url:match("%?ref=" .. ADDON_NAME:lower() .. "$"), url)
    box:SetText("otra cosa")
    box:Fire("OnTextChanged", true)
    assert(box:GetText() == url, "la web no debe poder cambiarse")
    box:Fire("OnEscapePressed")
    assert(not box:IsShown(), "Escape cierra la caja")
    frame:Hide()
end

T["el logo solo se carga con la ventana abierta"] = function(_, WOW)
    WOW.slash("/hush")
    local frame = _G[ADDON_NAME .. "Frame"]
    if not frame:IsShown() then WOW.slash("/hush") end
    local logo = WOW.find(frame, function(o) return o.texture and o.texture:match("\\Logo$") end)
    assert(logo, "el logo debería estar cargado")
    frame:Hide()
    assert(logo.texture == nil, "el logo se descarga al cerrar")
end

T["ayuda en el idioma del cliente"] = function(ns, WOW)
    WOW.slash("/hush", "help")
    assert(WOW.lastPrint():find(ns.L.HELP, 1, true), WOW.lastPrint())
end

T["/hush Nombre abre una conversación con ese jugador"] = function(ns, WOW)
    Reset(ns)
    WOW.slash("/hush", "Necro Psia")
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame:IsShown(), "la ventana se abre")
    assert(ns.db.convs["necro psia"], "la conversación existe")
    assert(frame.box:IsShown(), "se puede escribir")
    assert(frame.header:GetText():find("Necro Psia", 1, true), frame.header:GetText())
    frame:Hide()
end

T["responder solo envía al pulsar Enter con texto"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Pasosh Romero")
    WOW.slash("/hush")
    local frame = _G[ADDON_NAME .. "Frame"]
    local before = #WOW.sent
    frame.box:SetText("   ")
    frame.box:Fire("OnEnterPressed")
    assert(#WOW.sent == before, "vacío no envía")
    frame.box:SetText("hola, ¿qué tal?")
    assert(#WOW.sent == before, "escribir no envía")
    frame.box:Fire("OnEnterPressed")
    local s = WOW.sent[#WOW.sent]
    assert(#WOW.sent == before + 1 and s[1] == "hola, ¿qué tal?" and s[2] == "WHISPER" and s[3] == "Pasosh Romero",
        "Enter envía el susurro al jugador de la conversación")
    assert(frame.box:GetText() == "", "la caja se vacía")
    -- El juego confirma el envío: entra en el historial una sola vez.
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "hola, ¿qué tal?", "Pasosh Romero")
    local msgs = ns.db.convs["pasosh romero"].msgs
    assert(#msgs == 2 and msgs[2][3] == ns.Store.OUT, "lo enviado sale una vez")
    assert(frame.history.lines[#frame.history.lines]:find("hola, ¿qué tal?", 1, true), "y se ve en el historial")
    frame:Hide()
end

T["un susurro no entregado lo dice en la conversación"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "hey", "Gordo Lechon")
    WOW.slash("/hush")
    local frame = _G[ADDON_NAME .. "Frame"]
    frame.box:SetText("¿sigues ahí?")
    frame.box:Fire("OnEnterPressed")
    WOW.fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format("Gordo Lechon"))
    local conv = ns.db.convs["gordo lechon"]
    local last = conv.msgs[#conv.msgs]
    assert(last[3] == ns.Store.SYS and last[2]:find("¿sigues ahí?", 1, true), "aviso de no entregado con el texto")
    assert(ns.Status("gordo lechon", conv) == false, "queda como desconectado")
    -- Pasados unos segundos, el mismo mensaje del sistema ya no se atribuye al envío.
    frame.box:SetText("otra vez")
    frame.box:Fire("OnEnterPressed")
    WOW.advance(6)
    local count = #conv.msgs
    WOW.fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format("Gordo Lechon"))
    assert(#conv.msgs == count, "solo se mira el sistema justo después de enviar")
    frame:Hide()
end

T["el aviso de no leídos sale con la ventana cerrada y se va al leer"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "uno", "Taure Naitor")
    WOW.chat("CHAT_MSG_WHISPER", "dos", "Taure Naitor")
    local badge = _G[ADDON_NAME .. "Badge"]
    assert(badge and badge:IsShown() and badge.count:GetText() == 2, "aviso con 2")
    badge:Click()
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame:IsShown(), "el aviso abre la ventana")
    assert(not badge:IsShown(), "y desaparece")
    assert(ns.db.convs["taure naitor"].unread == 0, "la conversación abierta queda leída")
    WOW.chat("CHAT_MSG_WHISPER", "tres", "Taure Naitor")
    assert(ns.db.convs["taure naitor"].unread == 0, "lo que llega a la conversación abierta no cuenta")
    frame:Hide()
    WOW.slash("/hush", "badge")
    WOW.chat("CHAT_MSG_WHISPER", "cuatro", "Taure Naitor")
    assert(not badge:IsShown(), "/hush badge lo apaga")
    WOW.slash("/hush", "badge")
end

T["shift + clic derecho borra la conversación"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia")
    WOW.slash("/hush")
    local frame = _G[ADDON_NAME .. "Frame"]
    local row = frame.rows[1]
    assert(row and row.key == "necro psia", "la fila es la conversación")
    row:Click("RightButton")
    assert(ns.db.convs["necro psia"], "sin Shift no borra")
    WOW.shift = true
    row:Click("RightButton")
    WOW.shift = false
    assert(not ns.db.convs["necro psia"], "con Shift borra")
    assert(not row:IsShown(), "la fila desaparece")
    frame:Hide()
end

T["/hush mem dice la memoria de Hushbox y de WhisperMessenger si está"] = function(_, WOW)
    WOW.memory = { [ADDON_NAME] = 30, WhisperMessenger = 4000 }
    local count = #WOW.printed
    WOW.slash("/hush", "mem")
    assert(#WOW.printed == count + 2, "dos líneas")
    assert(WOW.lastPrint():find("WhisperMessenger", 1, true), WOW.lastPrint())
    WOW.memory = {}
end

return T
