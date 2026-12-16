-- PocketMessenger - by GG Forge
-- Recoge los susurros (solo eventos de chat, nada por fotograma), los guarda por
-- persona, decide si salen también en la ventana de chat, envía las respuestas
-- que el jugador escribe y pulsa con Enter, y enseña el aviso de no leídos.
--
-- Idea de la ventana de mensajería y del filtro de chat: WhisperMessenger
-- (F0rty_tw0, MIT). El código es propio; ver THIRD_PARTY_NOTICES.txt.
local ADDON, ns = ...
local L = ns.L
local Brand = ns.Brand
local Store = ns.Store
local Window = ns.Window

local PREFIX = "|cffe6b84d" .. ADDON .. "|r: "
local WHISPER_EVENTS = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }
local OPEN_EVENTS = { "FRIENDLIST_UPDATE", "GUILD_ROSTER_UPDATE" } -- solo con la ventana abierta
local HERALD_WINDOW = 60   -- s entre que GuildHerald anota un susurro y el chat lo confirma
local WATCH_SEND = 5       -- s esperando el "no está conectado" tras enviar
local SOUND_GAP = 2        -- s mínimos entre dos sonidos

local db
local events = CreateFrame("Frame")
local online = {}   -- clave -> true/false según el último susurro (no se guarda)
local guildOnline   -- clave -> true/false, leído del gremio con la ventana abierta
local bnLive = {}   -- clave -> identificador de Battle.net de esta sesión (false: no está)
local sending = {}  -- destinatario -> { clave, texto } de lo enviado hace menos de 5 s
local lastSound = -SOUND_GAP

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end
ns.Print = Print

-- En combate y en algunas instancias el cliente da valores "secretos" que un
-- addon no puede comparar, guardar ni usar como clave. Esos susurros no se tocan:
-- siguen saliendo en la ventana de chat del juego.
local issecretvalue = _G.issecretvalue
local function Secret(...)
    if not issecretvalue then return false end
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then return true end
    end
    return false
end
ns.Secret = Secret

local function IsBN(event) return event == "CHAT_MSG_BN_WHISPER" or event == "CHAT_MSG_BN_WHISPER_INFORM" end

-- Quién es el otro jugador. Devuelve clave, nombre visible, destinatario y
-- BattleTag (solo Battle.net), o nada si el susurro no se puede guardar.
local function Who(event, text, sender, bnid)
    if Secret(text, sender, bnid) or type(text) ~= "string" or type(sender) ~= "string" or sender == "" then return end
    if not IsBN(event) then
        return Store.Key(sender), Ambiguate and Ambiguate(sender, "none") or sender, sender
    end
    if type(bnid) ~= "number" or not C_BattleNet or not C_BattleNet.GetAccountInfoByID then return end
    local account = C_BattleNet.GetAccountInfoByID(bnid)
    local tag = type(account) == "table" and account.battleTag
    if Secret(tag) or type(tag) ~= "string" or tag == "" then return end
    return "bn:" .. strlower(tag), tag:match("^[^#]+") or tag, nil, tag
end

-- ¿Lo acaba de enviar GuildHerald? Anota el jugador en su lista justo antes de
-- enviar, así que basta con mirar si está con la hora de ahora.
local function IsHerald(target, now)
    local hdb = _G.GuildHeraldDB
    if type(hdb) ~= "table" or type(hdb.guilds) ~= "table" then return false end
    local short = Ambiguate and Ambiguate(target, "none") or target
    for _, guild in pairs(hdb.guilds) do
        local w = type(guild) == "table" and guild.whisper
        local sent = type(w) == "table" and type(w.sent) == "table" and (w.sent[target] or w.sent[short])
        if type(sent) == "number" and math.abs(now - sent) <= HERALD_WINDOW then return true end
    end
    return false
end

------------------------------------------------------------------------
-- No leídos: el texto del icono del minimapa y el contador del botón flotante.
------------------------------------------------------------------------

function ns.UpdateUnread()
    if not db then return end
    local n = Store.Unread(db)
    if ns.launcher then ns.launcher.text = n > 0 and (ADDON .. " (" .. n .. ")") or ADDON end
    ns.Button.Update(n)
end

------------------------------------------------------------------------
-- Estado en línea: amigos, gremio, Battle.net o el último susurro.
------------------------------------------------------------------------

local function BNetID(key, conv)
    local id = bnLive[key]
    if id ~= nil or not C_BattleNet or not C_BattleNet.GetFriendAccountInfo or not BNGetNumFriends then return id end
    id = false
    for i = 1, BNGetNumFriends() or 0 do
        local a = C_BattleNet.GetFriendAccountInfo(i)
        if type(a) == "table" and not Secret(a.battleTag) and a.battleTag == conv.bn then
            id = a.bnetAccountID
            break
        end
    end
    bnLive[key] = id
    return id
end

function ns.Status(key, conv)
    if conv.bn then
        local id = BNetID(key, conv)
        local a = id and C_BattleNet.GetAccountInfoByID(id)
        local game = type(a) == "table" and a.gameAccountInfo
        if type(game) ~= "table" or Secret(game.isOnline) then return id and online[key] or false end
        return game.isOnline == true
    end
    if C_FriendList and C_FriendList.GetFriendInfo and conv.to then
        local info = C_FriendList.GetFriendInfo(conv.to)
        if type(info) == "table" and not Secret(info.connected) then return info.connected == true end
    end
    if guildOnline and guildOnline[key] ~= nil then return guildOnline[key] end
    return online[key]
end

local function ReadGuild()
    guildOnline = nil
    if not IsInGuild or not IsInGuild() or not GetNumGuildMembers or not GetGuildRosterInfo then return end
    local map = {}
    for i = 1, GetNumGuildMembers() or 0 do
        local name, _, _, _, _, _, _, _, isOnline = GetGuildRosterInfo(i)
        if type(name) == "string" and not Secret(name, isOnline) then
            local key = Store.Key(name)
            if db.convs[key] then map[key] = isOnline and true or false end
        end
    end
    guildOnline = map
end

local guildPlanned
local function GuildChanged()
    if guildPlanned then return end
    guildPlanned = true
    C_Timer.After(2, function()
        guildPlanned = false
        if Window.IsOpen() then
            ReadGuild()
            Window.Refresh()
        end
    end)
end

function ns.Opened()
    for _, e in ipairs(OPEN_EVENTS) do pcall(events.RegisterEvent, events, e) end
    ReadGuild()
    if C_GuildInfo and C_GuildInfo.GuildRoster and IsInGuild and IsInGuild() then C_GuildInfo.GuildRoster() end
end

function ns.Closed()
    for _, e in ipairs(OPEN_EVENTS) do pcall(events.UnregisterEvent, events, e) end
    guildOnline = nil
    ns.UpdateUnread()
end

------------------------------------------------------------------------
-- Susurros que llegan y que salen
------------------------------------------------------------------------

-- Sin la ventana de chat, el juego no suena ni hace parpadear el icono: lo hace
-- PocketMessenger. (No toca a quién responde la tecla R: escribir en las variables del
-- chat del juego lo "contaminaría" y podría bloquear tus envíos en combate.)
local function Alert()
    if db.sound and GetTime() - lastSound >= SOUND_GAP and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then
        lastSound = GetTime()
        PlaySound(SOUNDKIT.TELL_MESSAGE)
    end
    if FlashClientIcon then FlashClientIcon() end
end

local function ClassOf(guid)
    if type(guid) ~= "string" or Secret(guid) or not GetPlayerInfoByGUID or not guid:match("^Player%-") then return end
    local _, class = GetPlayerInfoByGUID(guid)
    if type(class) == "string" and not Secret(class) then return class end
end

local function OnWhisper(event, text, sender, guid, bnid)
    local key, name, to, tag = Who(event, text, sender, bnid)
    if not key then return end
    local out = event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_BN_WHISPER_INFORM"
    local now = GetServerTime()
    online[key] = true
    if tag then bnLive[key] = bnid end
    if not out and not db.chat then Alert() end

    -- Reclutamiento de GuildHerald a alguien sin conversación: va a la sección de
    -- reclutamiento hasta que conteste.
    if out and db.herald and to and not db.convs[key] and not db.pending[key] and IsHerald(to, now) then
        Store.Hold(db, key, now, text, to, ClassOf(guid))
        Window.Refresh()
        return
    end

    local conv = Store.Open(db, key, name, to, now)
    conv.bn = tag
    conv.class = ClassOf(guid) or conv.class
    Store.Release(db, key, conv)
    local m = Store.Add(conv, now, text, out and Store.OUT or Store.IN, Window.Reading(key))
    Window.Added(key, m)
    if not out then ns.Button.Toast(key, conv, text) end
    ns.UpdateUnread()
end

-- Filtro de la ventana de chat del juego: true = no lo enseña allí. Se llama una
-- vez por cada ventana de chat, así que solo decide; no guarda nada.
local function Filter(_, event, text, sender, ...)
    if not db or db.chat then return false end
    return Who(event, text, sender, (select(11, ...))) ~= nil
end

local function AddFilters()
    local add = ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
    if not add then return end
    for _, e in ipairs(WHISPER_EVENTS) do add(e, Filter) end
end

------------------------------------------------------------------------
-- Enviar: solo desde la caja de la ventana, al pulsar Enter el jugador.
------------------------------------------------------------------------

local function WatchFailure(key, to, text)
    local entry = { key, text }
    sending[to] = entry
    events:RegisterEvent("CHAT_MSG_SYSTEM")
    C_Timer.After(WATCH_SEND, function()
        if sending[to] == entry then sending[to] = nil end
        if not next(sending) then events:UnregisterEvent("CHAT_MSG_SYSTEM") end
    end)
end

local function OnSystem(msg)
    local pattern = ERR_CHAT_PLAYER_NOT_FOUND_S
    if Secret(msg) or type(msg) ~= "string" or type(pattern) ~= "string" then return end
    for to, entry in pairs(sending) do
        if msg == string.format(pattern, to) then
            sending[to] = nil
            local key = entry[1]
            online[key] = false
            local conv = db.convs[key]
            if conv then
                local m = Store.Add(conv, GetServerTime(), string.format(L.NOT_DELIVERED, entry[2]), Store.SYS)
                Window.Added(key, m)
            end
            return
        end
    end
end

-- La llama la caja de texto al pulsar Enter. Devuelve true si se envió.
function ns.Send(key, text)
    local conv = db.convs[key]
    local p = db.pending[key]
    if not conv and p and text ~= "" then
        -- Le escribes a alguien de la sección de reclutamiento: pasa a conversación.
        conv = Store.Open(db, key, Ambiguate and Ambiguate(p[3], "none") or p[3], p[3], GetServerTime())
        conv.class = p[4]
        Store.Release(db, key, conv)
        Window.Refresh()
    end
    if not conv or text == "" then return false end
    if conv.bn then
        local id = BNetID(key, conv)
        local send = C_BattleNet and C_BattleNet.SendWhisper or BNSendWhisper
        if not id or not send then
            Print(L.NO_BNET)
            return false
        end
        send(id, text)
        return true
    end
    local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    send(text, "WHISPER", nil, conv.to)
    WatchFailure(key, conv.to, text)
    return true
end

------------------------------------------------------------------------
-- Menú del jugador. Es propio: el del juego, abierto desde un addon, queda
-- "contaminado" y sus opciones protegidas (Copiar nombre) dan error. Aquí solo
-- hay llamadas permitidas a los addons (comprobado en el API de Forever 1.60.1),
-- con los textos del propio juego.
------------------------------------------------------------------------

-- Datos del enlace de jugador que se pone en el nombre de cada mensaje
-- ("player:Nombre" o "BNplayer:Nombre:id:0:BN_WHISPER:Nombre"), o nada si no se
-- puede (un amigo de Battle.net que no está en tu lista).
function ns.PlayerRef(key, conv)
    if not conv.bn then return conv.to and ("player:" .. conv.to) end
    local id = BNetID(key, conv)
    if not id then return end
    local account = C_BattleNet.GetAccountInfoByID(id)
    local name = type(account) == "table" and account.accountName
    if type(name) ~= "string" or Secret(name) or name == "" then name = conv.name end
    return ("BNplayer:%s:%d:0:BN_WHISPER:%s"):format(name, id, name)
end

local function Text(global, fallback) return _G[global] or L[fallback] end

-- Las opciones del menú: { texto, función }. Separado para poder probarlo.
function ns.MenuOptions(key, conv)
    local options = {
        { Text("WHISPER", "MENU_WHISPER"), function() Window.Open(key, true) end },
    }
    local to = conv.to
    if not conv.bn and to then
        if C_PartyInfo and C_PartyInfo.InviteUnit then
            options[#options + 1] = { Text("PARTY_INVITE", "MENU_INVITE"), function() C_PartyInfo.InviteUnit(to) end }
        end
        if C_FriendList and C_FriendList.AddFriend then
            options[#options + 1] = { Text("ADD_FRIEND", "MENU_FRIEND"), function() C_FriendList.AddFriend(to) end }
        end
        if C_FriendList and C_FriendList.AddOrDelIgnore then
            local ignored = C_FriendList.IsOnIgnoredList and C_FriendList.IsOnIgnoredList(to)
            local label = ignored == true and Text("IGNORE_REMOVE", "MENU_UNIGNORE") or Text("IGNORE", "MENU_IGNORE")
            options[#options + 1] = { label, function() C_FriendList.AddOrDelIgnore(to) end }
        end
    end
    local copy = conv.bn or (Ambiguate and to and Ambiguate(to, "none")) or conv.name
    options[#options + 1] = { Text("COPY_CHARACTER_NAME", "MENU_COPY"), function() Window.Copy(copy) end }
    return options
end

function ns.PlayerMenu(key, conv)
    if not MenuUtil or not MenuUtil.CreateContextMenu then return end
    local options = ns.MenuOptions(key, conv)
    MenuUtil.CreateContextMenu(UIParent, function(_, root)
        root:CreateTitle(conv.name)
        for _, o in ipairs(options) do root:CreateButton(o[1], o[2]) end
    end)
end

------------------------------------------------------------------------
-- Conversaciones a mano
------------------------------------------------------------------------

-- /pm Nombre: abre (o empieza) la conversación con ese jugador.
local function Talk(name)
    local key = Store.Key(name)
    Store.Open(db, key, Ambiguate and Ambiguate(name, "none") or name, name, GetServerTime())
    Window.Open(key)
end

function ns.Delete(key)
    local conv = db.convs[key] or db.pending[key] and Store.PendingView(db.pending[key])
    if not conv then return end
    db.convs[key], db.pending[key] = nil, nil
    Print(string.format(L.DELETED, conv.name))
    Window.Refresh()
    ns.UpdateUnread()
end

------------------------------------------------------------------------
-- Icono del minimapa (LibDBIcon: lo recogen los addons que agrupan iconos)
------------------------------------------------------------------------

local function MinimapLibs()
    local stub = _G.LibStub
    if not stub then return nil, nil end
    return stub:GetLibrary("LibDataBroker-1.1", true), stub:GetLibrary("LibDBIcon-1.0", true)
end

local function CreateMinimapIcon()
    local ldb, dbicon = MinimapLibs()
    if not ldb or not dbicon then return end
    ns.launcher = ldb:NewDataObject(ADDON, {
        type = "launcher",
        text = ADDON,
        icon = Brand.MEDIA .. "Icon",
        OnClick = Window.Toggle,
        OnTooltipShow = function(tip)
            tip:AddLine(ADDON)
            tip:AddLine(string.format(L.UNREAD, Store.Unread(db)), 1, 1, 1)
            tip:AddLine(L.TIP, 0.8, 0.8, 0.8, true)
            Brand.TooltipLine(tip)
        end,
    })
    dbicon:Register(ADDON, ns.launcher, db.minimap)
end

local function ToggleMinimapIcon()
    local _, dbicon = MinimapLibs()
    if not dbicon then return end
    db.minimap.hide = not db.minimap.hide or nil
    if db.minimap.hide then
        dbicon:Hide(ADDON)
        Print(L.MINIMAP_OFF)
    else
        dbicon:Show(ADDON)
        Print(L.MINIMAP_ON)
    end
end

------------------------------------------------------------------------
-- Eventos: solo ADDON_LOADED al principio; el resto después de cargar.
------------------------------------------------------------------------

local DEFAULTS = { chat = false, sound = true, herald = true, button = true }

local function Place(p)
    return type(p) == "table" and type(p[1]) == "string" and type(p[3]) == "number" and type(p[4]) == "number"
end

local function LoadSettings()
    PocketMessengerDB = type(PocketMessengerDB) == "table" and PocketMessengerDB or {}
    db = PocketMessengerDB
    for key, value in pairs(DEFAULTS) do
        if type(db[key]) ~= "boolean" then db[key] = value end
    end
    for _, key in ipairs({ "minimap", "convs", "pending" }) do
        if type(db[key]) ~= "table" then db[key] = {} end
    end
    if not Place(db.pos) then db.pos = nil end
    if not Place(db.buttonPos) then db.buttonPos = nil end
    if type(db.size) ~= "table" or type(db.size[1]) ~= "number" or type(db.size[2]) ~= "number" then db.size = nil end
    -- Una sola vez: lo guardado cuando el addon se llamaba Hushbox (Import.lua, que
    -- no viene con el addon publicado).
    if ns.import and not db.imported then
        Store.Merge(db, ns.import)
        db.imported = true
    end
    ns.import = nil
    Store.Prune(db, GetServerTime())
    ns.db = db
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "CHAT_MSG_SYSTEM" then
        OnSystem((...))
    elseif event == "FRIENDLIST_UPDATE" then
        Window.Refresh()
    elseif event == "GUILD_ROSTER_UPDATE" then
        GuildChanged()
    elseif event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        self:UnregisterEvent("ADDON_LOADED")
        LoadSettings()
        CreateMinimapIcon()
        AddFilters()
        for _, e in ipairs(WHISPER_EVENTS) do pcall(self.RegisterEvent, self, e) end
        ns.UpdateUnread()
    else
        local text, sender = ...
        OnWhisper(event, text, sender, (select(12, ...)), (select(13, ...)))
    end
end)

------------------------------------------------------------------------
-- Comandos
------------------------------------------------------------------------

-- Memoria de PocketMessenger (y de WhisperMessenger si está cargado), para comparar.
local function Memory()
    local update = UpdateAddOnMemoryUsage
    local get = GetAddOnMemoryUsage or (C_AddOns and C_AddOns.GetAddOnMemoryUsage)
    if not update or not get then return end
    collectgarbage("collect")
    update()
    for _, addon in ipairs({ ADDON, "WhisperMessenger" }) do
        local ok, kb = pcall(get, addon)
        if ok and type(kb) == "number" and kb > 0 then Print(string.format(L.MEMORY, addon, kb)) end
    end
end

local SWITCHES = {
    chat = { "CHAT_ON", "CHAT_OFF" },
    sound = { "SOUND_ON", "SOUND_OFF" },
    herald = { "HERALD_ON", "HERALD_OFF" },
    button = { "BUTTON_ON", "BUTTON_OFF" },
}

SLASH_POCKETMESSENGER1 = "/pm"
SLASH_POCKETMESSENGER2 = "/pocketmessenger"
SlashCmdList.POCKETMESSENGER = function(msg)
    if not db then return end
    msg = strtrim(msg or "")
    local cmd = strlower(msg)
    local switch = SWITCHES[cmd]
    if cmd == "" then
        Window.Toggle()
    elseif switch then
        db[cmd] = not db[cmd]
        Print(L[db[cmd] and switch[1] or switch[2]])
        ns.UpdateUnread()
    elseif cmd == "minimap" then
        ToggleMinimapIcon()
    elseif cmd == "mem" then
        Memory()
    elseif cmd == "?" or cmd == "help" or cmd == "ayuda" or cmd == "ajuda" then
        Print(L.HELP)
    else
        Talk(msg)
    end
end
