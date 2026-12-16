-- Tests de la ventana y los comandos. Cada función recibe ns (la tabla común del
-- addon) y WOW (las ayudas de wow_mock.lua). Un error o un assert que falla = test en rojo.
local T = {}

local function Reset(ns)
    wipe(ns.db.convs)
    wipe(ns.db.pending)
    local frame = _G[ADDON_NAME .. "Frame"]
    if frame then frame:Hide() end
    ns.UpdateUnread()
end

T["/pm (sin nada) crea la ventana al abrirla y la cierra"] = function(ns, WOW)
    Reset(ns)
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame == nil, "la ventana no debe existir antes de abrirla")
    WOW.slash("/pm")
    frame = _G[ADDON_NAME .. "Frame"]
    assert(frame and frame:IsShown(), "la ventana debería estar abierta")
    assert(frame.hint:IsShown() and frame.hint:GetText() == ns.L.EMPTY, "sin susurros lo dice")
    assert(not frame.box:IsShown(), "sin conversación no hay caja para escribir")
    WOW.slash("/pm")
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
    WOW.slash("/pm")
    local frame = _G[ADDON_NAME .. "Frame"]
    if not frame:IsShown() then WOW.slash("/pm") end
    local credit = WOW.find(frame, function(o)
        return o.kind == "Button" and WOW.find(o, function(c) return c.text == ns.L.DEVELOPED end)
    end)
    assert(credit, "falta el crédito 'Desarrollado por GG Forge'")
    credit:Click()
    local box = WOW.find(credit, function(o) return o.kind == "EditBox" end)
        or WOW.find(frame, function(o) return o.kind == "EditBox" and o ~= frame.box and o ~= frame.copy end)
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
    WOW.slash("/pm")
    local frame = _G[ADDON_NAME .. "Frame"]
    if not frame:IsShown() then WOW.slash("/pm") end
    local logo = WOW.find(frame, function(o) return o.texture and o.texture:match("\\Logo$") end)
    assert(logo, "el logo debería estar cargado")
    frame:Hide()
    assert(logo.texture == nil, "el logo se descarga al cerrar")
end

T["ayuda en el idioma del cliente"] = function(ns, WOW)
    WOW.slash("/pm", "help")
    assert(WOW.lastPrint():find(ns.L.HELP, 1, true), WOW.lastPrint())
end

T["/pm Nombre abre una conversación con ese jugador"] = function(ns, WOW)
    Reset(ns)
    WOW.slash("/pm", "Necro Psia")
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
    WOW.slash("/pm")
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
    WOW.slash("/pm")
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

T["el botón flotante está siempre y abre o cierra la ventana"] = function(ns, WOW)
    Reset(ns)
    local button = _G[ADDON_NAME .. "Button"]
    assert(button and button:IsShown(), "el botón está en pantalla desde que entras")
    assert(not button.badge:IsShown(), "sin no leídos no hay contador")
    button:Click()
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame:IsShown(), "clic abre la ventana")
    button:Click()
    assert(not frame:IsShown(), "otro clic la cierra")
    assert(button:IsShown(), "el botón sigue")
end

T["el botón cuenta los no leídos y la tarjeta enseña el susurro"] = function(ns, WOW)
    Reset(ns)
    WOW.classes["Player-1-MG"] = "MAGE"
    WOW.chat("CHAT_MSG_WHISPER", "uno", "Taure Naitor", "Player-1-MG")
    WOW.chat("CHAT_MSG_WHISPER", "dos", "Taure Naitor", "Player-1-MG")
    local button = _G[ADDON_NAME .. "Button"]
    assert(button.badge:IsShown() and button.count:GetText() == 2, "contador con 2")
    local toast = _G[ADDON_NAME .. "Toast"]
    assert(toast and toast:IsShown(), "la tarjeta sale")
    assert(toast.name:GetText():find("Taure Naitor", 1, true) and toast.name:GetText():find("|cff", 1, true), "nombre con color de clase")
    assert(toast.text:GetText() == "dos", "el último mensaje")
    toast.close:Click()
    assert(not toast:IsShown(), "la X la cierra")
    WOW.chat("CHAT_MSG_WHISPER", "tres", "Taure Naitor")
    assert(toast:IsShown(), "vuelve con otro susurro")
    toast:Click()
    local frame = _G[ADDON_NAME .. "Frame"]
    assert(frame:IsShown() and not toast:IsShown(), "clic en la tarjeta abre la ventana")
    assert(not button.badge:IsShown(), "leído: sin contador")
    WOW.chat("CHAT_MSG_WHISPER", "cuatro", "Taure Naitor")
    assert(ns.db.convs["taure naitor"].unread == 0 and not toast:IsShown(), "con la ventana abierta no hay tarjeta ni no leídos")
    frame:Hide()
end

T["la tarjeta se va sola y no corta letras"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", string.rep("á", 80), "Necro Psia")
    local toast = _G[ADDON_NAME .. "Toast"]
    local text = toast.text:GetText()
    assert(#text < 160 and text:sub(-3) == "..." and not text:sub(1, -4):find("[\192-\255]$"), "cortada en una letra entera")
    WOW.advance(21)
    assert(not toast:IsShown(), "se oculta a los 20 s")
end

T["/pm button oculta el botón y sus tarjetas"] = function(ns, WOW)
    Reset(ns)
    local button = _G[ADDON_NAME .. "Button"]
    WOW.slash("/pm", "button")
    assert(not button:IsShown(), "oculto")
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia")
    local toast = _G[ADDON_NAME .. "Toast"]
    assert(not (toast and toast:IsShown()), "sin tarjeta")
    WOW.slash("/pm", "button")
    assert(button:IsShown() and button.count:GetText() == 1, "vuelve con su contador")
end

T["el botón recuerda su sitio"] = function(ns, WOW)
    local button = _G[ADDON_NAME .. "Button"]
    WOW.shift = true
    button:Fire("OnDragStart")
    WOW.shift = false
    button:Fire("OnDragStop")
    assert(type(ns.db.buttonPos) == "table" and ns.db.buttonPos[1], "sitio guardado")
end

T["clic derecho en la lista abre el menú del jugador"] = function(ns, WOW)
    Reset(ns)
    local L = ns.L
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Naifer Trn")
    WOW.slash("/pm")
    local frame = _G[ADDON_NAME .. "Frame"]
    local row = frame.rows[1]
    WOW.menu = nil
    local refs = #WOW.itemRefs
    row:Click("RightButton")
    assert(WOW.menu and WOW.menu.title == "Naifer Trn", "menú propio con el nombre")
    assert(#WOW.itemRefs == refs, "no abre el menú del juego (daría error de función protegida)")
    assert(ns.db.convs["naifer trn"], "no borra nada")
    WOW.menuButton(L.MENU_INVITE)()
    assert(WOW.invited[#WOW.invited] == "Naifer Trn", "invitar")
    WOW.menuButton(L.MENU_FRIEND)()
    assert(WOW.friendsAdded[#WOW.friendsAdded] == "Naifer Trn", "añadir amigo")
    WOW.menuButton(L.MENU_IGNORE)()
    assert(WOW.ignored["Naifer Trn"], "ignorar")
    row:Click("RightButton")
    assert(WOW.menuButton(L.MENU_UNIGNORE), "si ya está ignorado, ofrece dejar de ignorar")
    WOW.menuButton(L.MENU_UNIGNORE)()
    WOW.menuButton(L.MENU_COPY)()
    assert(frame.copy:IsShown() and frame.copy:GetText() == "Naifer Trn" and frame.copy:HasFocus(), "caja para copiar")
    frame.copy:SetText("otra cosa")
    frame.copy:Fire("OnTextChanged", true)
    assert(frame.copy:GetText() == "Naifer Trn", "el nombre no se puede cambiar")
    frame.copy:Fire("OnEscapePressed")
    assert(not frame.copy:IsShown(), "Escape la cierra")
    frame.box:ClearFocus()
    WOW.menuButton(L.MENU_WHISPER)()
    assert(frame.box:HasFocus(), "susurrar: responder en la ventana")
    frame.box:ClearFocus()
    row:Click("LeftButton")
    assert(frame.box:HasFocus(), "clic izquierdo sigue abriendo la conversación")
    frame.box:ClearFocus()
    frame:Hide()
end

T["el nombre de cada mensaje es un enlace de jugador"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Erian Draein")
    WOW.slash("/pm")
    local frame = _G[ADDON_NAME .. "Frame"]
    local line = frame.history.lines[#frame.history.lines]
    assert(line:find("|Hplayer:Erian Draein|h[", 1, true), line)
    local refs = #WOW.itemRefs
    WOW.menu = nil
    frame.history:Fire("OnHyperlinkClick", "player:Erian Draein", "[Erian Draein]", "RightButton")
    assert(WOW.menu and WOW.menu.title == "Erian Draein" and #WOW.itemRefs == refs, "clic derecho: menú propio")
    frame.history:Fire("OnHyperlinkClick", "player:Erian Draein", "[Erian Draein]", "LeftButton")
    assert(#WOW.itemRefs == refs and frame.box:HasFocus(), "clic izquierdo: responder aquí")
    frame.box:ClearFocus()
    frame.history:Fire("OnHyperlinkClick", "item:19019", "[Thunderfury]", "LeftButton")
    assert(#WOW.itemRefs == refs + 1 and WOW.itemRefs[#WOW.itemRefs][1] == "item:19019", "otros enlaces, como en el chat")
    frame:Hide()
end

T["los reclutamientos se ven 24 h en su propia sección"] = function(ns, WOW)
    Reset(ns)
    local text = "¡Hola! <The Fallen Empire> recluta"
    _G.GuildHeraldDB = { guilds = { G = { whisper = { sent = { ["Sor Rona"] = WOW.now, ["Nel Fran"] = WOW.now } } } } }
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Erian Draein")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", text, "Sor Rona")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", text, "Nel Fran")
    _G.GuildHeraldDB = nil
    assert(not ns.db.convs["sor rona"], "no es una conversación todavía")
    WOW.slash("/pm")
    local frame = _G[ADDON_NAME .. "Frame"]
    local rows = frame.rows
    assert(rows[1].kind == "conv" and rows[1].key == "erian draein", "primero las conversaciones")
    assert(rows[2].kind == "head" and rows[2].name:GetText():find("(2)", 1, true), "luego la sección con cuántos hay")
    assert(rows[3].kind == "pending" and rows[4].kind == "pending", "y los reclutamientos")
    -- Abrir uno enseña tu mensaje y deja escribirle.
    local row = rows[3]
    local key = row.key
    row:Click("LeftButton")
    assert(frame.history.lines[1]:find(text, 1, true) and frame.box:IsShown(), "se ve tu mensaje")
    frame.box:SetText("¿te interesa?")
    frame.box:Fire("OnEnterPressed")
    assert(ns.db.convs[key] and not ns.db.pending[key], "escribirle lo pasa a conversación")
    assert(ns.db.convs[key].msgs[1][2] == text, "con el reclutamiento delante")
    frame.box:ClearFocus()
    assert(rows[1].kind == "conv" and rows[2].kind == "conv", "ya está con las conversaciones")
    -- Plegar la sección.
    local head = rows[3]
    assert(head.kind == "head" and head.name:GetText():find("(1)", 1, true), "queda uno")
    head:Click("LeftButton")
    assert(ns.db.recruitsFolded and not (rows[4] and rows[4]:IsShown()), "plegada")
    head:Click("LeftButton")
    assert(not ns.db.recruitsFolded and rows[4]:IsShown() and rows[4].kind == "pending", "desplegada")
    -- Shift + clic derecho lo quita.
    WOW.shift = true
    rows[4]:Click("RightButton")
    WOW.shift = false
    assert(not next(ns.db.pending), "borrado")
    -- Pasadas 24 h ya no se enseña.
    ns.db.pending.viejo = { WOW.now - ns.Store.PENDING_TTL - 1, text, "Viejo" }
    frame:Hide()
    WOW.slash("/pm")
    for _, r in ipairs(rows) do assert(not (r:IsShown() and r.key == "viejo"), "caducado fuera") end
    frame:Hide()
end

T["shift + clic derecho borra la conversación"] = function(ns, WOW)
    Reset(ns)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia")
    WOW.slash("/pm")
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

T["/pm mem dice la memoria de PocketMessenger y de WhisperMessenger si está"] = function(_, WOW)
    WOW.memory = { [ADDON_NAME] = 30, WhisperMessenger = 4000 }
    local count = #WOW.printed
    WOW.slash("/pm", "mem")
    assert(#WOW.printed == count + 2, "dos líneas")
    assert(WOW.lastPrint():find("WhisperMessenger", 1, true), WOW.lastPrint())
    WOW.memory = {}
end

return T
