-- Tests de los susurros: guardar, topes, caducidad, secretos, filtro del chat,
-- GuildHerald y Battle.net.
local T = {}

local function Reset(ns, WOW)
    wipe(ns.db.convs)
    wipe(ns.db.pending)
    _G.GuildHeraldDB = nil
    WOW.friends, WOW.bnet, WOW.classes = {}, {}, {}
    local frame = _G[ADDON_NAME .. "Frame"]
    if frame then frame:Hide() end
end

T["un susurro recibido crea la conversación y cuenta como no leído"] = function(ns, WOW)
    Reset(ns, WOW)
    WOW.classes["Player-1-AA"] = "MAGE"
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia", "Player-1-AA")
    local conv = ns.db.convs["necro psia"]
    assert(conv and conv.name == "Necro Psia" and conv.to == "Necro Psia", "conversación por persona")
    assert(conv.unread == 1 and conv.class == "MAGE", "no leído y clase")
    assert(conv.msgs[1][2] == "hola" and conv.msgs[1][3] == ns.Store.IN, "mensaje guardado")
    assert(ns.Status("necro psia", conv) == true, "si te susurra, está conectado")
end

T["el reino propio no separa conversaciones"] = function(ns, WOW)
    Reset(ns, WOW)
    WOW.chat("CHAT_MSG_WHISPER", "a", "Pepe-MiReino")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "b", "Pepe")
    assert(#ns.db.convs["pepe"].msgs == 2, "misma conversación")
end

T["responder marca la conversación como leída"] = function(ns, WOW)
    Reset(ns, WOW)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "qué tal", "Necro Psia")
    assert(ns.db.convs["necro psia"].unread == 0, "leída")
end

T["el historial tiene tope por conversación"] = function(ns, WOW)
    Reset(ns, WOW)
    for i = 1, ns.Store.MAX_MSGS + 15 do WOW.chat("CHAT_MSG_WHISPER", "m" .. i, "Charla Mucho") end
    local msgs = ns.db.convs["charla mucho"].msgs
    assert(#msgs == ns.Store.MAX_MSGS, "tope " .. #msgs)
    assert(msgs[#msgs][2] == "m" .. (ns.Store.MAX_MSGS + 15) and msgs[1][2] == "m16", "se borran los más viejos")
end

T["el número de conversaciones tiene tope"] = function(ns, WOW)
    Reset(ns, WOW)
    for i = 1, ns.Store.MAX_CONVS + 5 do
        WOW.now = WOW.now + 1
        WOW.chat("CHAT_MSG_WHISPER", "hola", "Jugador" .. i)
    end
    local n = 0
    for _ in pairs(ns.db.convs) do n = n + 1 end
    assert(n == ns.Store.MAX_CONVS, "tope " .. n)
    assert(not ns.db.convs["jugador1"] and ns.db.convs["jugador" .. (ns.Store.MAX_CONVS + 5)], "se va la más antigua")
end

T["al entrar se borra lo caducado y lo vacío"] = function(ns, WOW)
    Reset(ns, WOW)
    local now = WOW.now
    local db = ns.db
    db.convs.vieja = { name = "Vieja", last = now - ns.Store.KEEP - 1, unread = 0, msgs = { { now - ns.Store.KEEP - 1, "x", 1 } } }
    db.convs.vacia = { name = "Vacia", last = now, unread = 0, msgs = {} }
    db.convs.rota = "texto"
    db.convs.buena = { name = "Buena", last = now - 60, msgs = { { now - 60, "hola", 1 } } }
    db.pending.viejo = { now - ns.Store.PENDING_TTL - 1, "recluta", "Viejo" }
    db.pending.nuevo = { now - 60, "recluta", "Nuevo" }
    ns.Store.Prune(db, now)
    assert(not db.convs.vieja and not db.convs.vacia and not db.convs.rota, "fuera lo caducado, vacío y roto")
    assert(db.convs.buena and db.convs.buena.unread == 0, "se queda lo bueno, arreglado")
    assert(not db.pending.viejo and db.pending.nuevo, "pendientes caducan en un día")
end

T["un susurro secreto no se guarda y sigue saliendo en el chat"] = function(ns, WOW)
    Reset(ns, WOW)
    local hidden = WOW.chat("CHAT_MSG_WHISPER", WOW.secret("hola"), "Necro Psia")
    assert(not next(ns.db.convs), "no se guarda nada")
    assert(not hidden, "el chat lo enseña")
    hidden = WOW.chat("CHAT_MSG_WHISPER", "hola", WOW.secret("Necro Psia"))
    assert(not next(ns.db.convs) and not hidden, "remitente secreto tampoco")
end

T["los susurros salen solo en PocketMessenger o también en el chat"] = function(ns, WOW)
    Reset(ns, WOW)
    assert(ns.db.chat == false, "por defecto, solo en PocketMessenger")
    local sounds = #WOW.sounds
    WOW.now = WOW.now + 10
    assert(WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia"), "el chat lo oculta")
    assert(#WOW.sounds == sounds + 1, "suena el susurro")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "ya voy", "Necro Psia")
    assert(#WOW.sounds == sounds + 1, "lo que envías no suena")
    WOW.slash("/pm", "chat")
    assert(not WOW.chat("CHAT_MSG_WHISPER", "otra", "Necro Psia"), "/pm chat lo vuelve a enseñar")
    assert(#ns.db.convs["necro psia"].msgs == 3, "y PocketMessenger lo sigue guardando")
    WOW.slash("/pm", "chat")
end

T["los susurros de GuildHerald esperan a que el jugador conteste"] = function(ns, WOW)
    Reset(ns, WOW)
    local text = "¡Hola! <The Fallen Empire> recluta jugadores"
    _G.GuildHeraldDB = { guilds = { ["The Fallen Empire"] = { whisper = { sent = { ["Pasosh Romero"] = WOW.now } } } } }
    WOW.chat("CHAT_MSG_WHISPER_INFORM", text, "Pasosh Romero")
    assert(not ns.db.convs["pasosh romero"], "no llena la lista")
    assert(ns.db.pending["pasosh romero"], "queda pendiente")
    WOW.now = WOW.now + 120
    WOW.chat("CHAT_MSG_WHISPER", "cuantos son rey", "Pasosh Romero")
    local conv = ns.db.convs["pasosh romero"]
    assert(conv and #conv.msgs == 2, "al contestar entra la conversación con el contexto")
    assert(conv.msgs[1][2] == text and conv.msgs[1][3] == ns.Store.OUT, "primero el reclutamiento")
    assert(conv.msgs[2][2] == "cuantos son rey" and conv.unread == 1, "luego la respuesta, sin leer")
    assert(not ns.db.pending["pasosh romero"], "ya no está pendiente")
    _G.GuildHeraldDB = nil
end

T["un susurro propio a quien no anotó GuildHerald sí entra"] = function(ns, WOW)
    Reset(ns, WOW)
    _G.GuildHeraldDB = { guilds = { G = { whisper = { sent = { ["Otro"] = WOW.now, ["Viejo Amigo"] = WOW.now - 3600 } } } } }
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "hola", "Viejo Amigo")
    assert(ns.db.convs["viejo amigo"], "un susurro de hace una hora no es de GuildHerald")
    WOW.slash("/pm", "herald")
    WOW.chat("CHAT_MSG_WHISPER_INFORM", "recluta", "Otro")
    assert(ns.db.convs["otro"], "/pm herald los deja entrar")
    WOW.slash("/pm", "herald")
    _G.GuildHeraldDB = nil
end

T["Battle.net: conversación por BattleTag, respuesta y estado"] = function(ns, WOW)
    Reset(ns, WOW)
    WOW.bnet[7] = { battleTag = "Amigo#1234", isOnline = true }
    WOW.chat("CHAT_MSG_BN_WHISPER", "hey", "|Kq7|k", nil, 7)
    local conv = ns.db.convs["bn:amigo#1234"]
    assert(conv and conv.name == "Amigo" and conv.bn == "Amigo#1234", "conversación de Battle.net")
    assert(ns.Status("bn:amigo#1234", conv) == true, "conectado")
    assert(ns.Send("bn:amigo#1234", "hola"), "se envía")
    local s = WOW.bnSent[#WOW.bnSent]
    assert(s[1] == 7 and s[2] == "hola", "al identificador de Battle.net")
    local labels = {}
    for _, o in ipairs(ns.MenuOptions("bn:amigo#1234", conv)) do labels[#labels + 1] = o[1] end
    assert(#labels == 2 and labels[1] == ns.L.MENU_WHISPER and labels[2] == ns.L.MENU_COPY, "Battle.net: susurrar y copiar")
    local ref = ns.PlayerRef("bn:amigo#1234", conv)
    assert(ref and ref:match("^BNplayer:[^:]+:7:"), "enlace de Battle.net para el menú: " .. tostring(ref))
    WOW.bnet[7].isOnline = false
    assert(ns.Status("bn:amigo#1234", conv) == false, "desconectado")
end

T["los amigos dicen si están conectados"] = function(ns, WOW)
    Reset(ns, WOW)
    WOW.chat("CHAT_MSG_WHISPER", "hola", "Necro Psia")
    WOW.friends["Necro Psia"] = { connected = false }
    assert(ns.Status("necro psia", ns.db.convs["necro psia"]) == false, "la lista de amigos manda")
end

T["los datos de Hushbox se añaden sin pisar lo que hay"] = function(ns, WOW)
    Reset(ns, WOW)
    local db = ns.db
    db.convs.ya = { name = "Ya", last = WOW.now, unread = 0, msgs = { { WOW.now, "nuevo", 1 } } }
    ns.Store.Merge(db, {
        convs = {
            ya = { name = "Ya", last = WOW.now, unread = 0, msgs = { { WOW.now, "viejo", 1 } } },
            otra = { name = "Otra", last = WOW.now, unread = 0, msgs = { { WOW.now, "hola", 1 } } },
        },
        pending = { otra = { WOW.now, "recluta", "Otra" }, sola = { WOW.now, "recluta", "Sola" } },
    })
    assert(db.convs.ya.msgs[1][2] == "nuevo", "no pisa")
    assert(db.convs.otra and db.pending.sola, "añade lo que falta")
    assert(not db.pending.otra, "no duplica en pendientes lo que ya es conversación")
    ns.Store.Merge(db, "basura")
end

return T
