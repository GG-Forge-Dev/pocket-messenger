-- PocketMessenger - by GG Forge
-- Las conversaciones guardadas, sin nada de interfaz (se prueba fuera del juego).
--
-- db.convs[clave] = { name, to, bn, class, last, unread, msgs = { {t, texto, dir}, ... } }
--   clave: nombre en minúsculas sin el reino propio ("necro psia"), o "bn:" .. BattleTag.
--   to: nombre al que se responde (tal como llega del chat). bn: BattleTag si es de Battle.net.
--   dir: 1 recibido, 2 enviado, 0 aviso de PocketMessenger (p. ej. "no entregado").
-- db.pending[clave] = { t, texto, to }: susurros de reclutamiento de GuildHerald que
--   esperan respuesta; si el jugador contesta, pasan a la conversación.
--
-- Todo tiene tope: mensajes por conversación, número de conversaciones y caducidad.
local _, ns = ...

local Store = {}
ns.Store = Store

Store.IN, Store.OUT, Store.SYS = 1, 2, 0
Store.MAX_MSGS = 60          -- mensajes por conversación (los más viejos se borran)
Store.MAX_CONVS = 50         -- conversaciones (se borra la de actividad más antigua)
Store.KEEP = 30 * 86400      -- una conversación sin actividad en 30 días se borra
Store.PENDING_TTL = 86400    -- un susurro de reclutamiento sin respuesta se olvida en 1 día
Store.MAX_PENDING = 150      -- GuildHerald envía como mucho 99 cada 12 horas

-- "Necro Psia" -> "necro psia"; "Nombre-MiReino" -> "nombre"; otro reino se queda.
function Store.Key(name)
    if Ambiguate then name = Ambiguate(name, "none") end
    return strlower(name)
end

local function Oldest(list, field)
    local oldKey, oldT
    for key, v in pairs(list) do
        local t = v[field]
        if not oldT or t < oldT then oldKey, oldT = key, t end
    end
    return oldKey
end

local function Count(list)
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    return n
end

-- Devuelve la conversación (la crea si no existe) y si es nueva.
function Store.Open(db, key, name, to, now)
    local conv = db.convs[key]
    if conv then
        if to then conv.to = to end
        if name then conv.name = name end
        return conv, false
    end
    conv = { name = name, to = to, last = now, unread = 0, msgs = {} }
    db.convs[key] = conv
    if Count(db.convs) > Store.MAX_CONVS then
        local drop = Oldest(db.convs, "last")
        if drop ~= key then db.convs[drop] = nil end
    end
    return conv, true
end

-- Añade un mensaje. read: el jugador lo está viendo (no cuenta como no leído).
-- Responder marca la conversación como leída.
function Store.Add(conv, t, text, dir, read)
    local msgs = conv.msgs
    msgs[#msgs + 1] = { t, text, dir }
    while #msgs > Store.MAX_MSGS do table.remove(msgs, 1) end
    if t > (conv.last or 0) then conv.last = t end
    if dir == Store.OUT then
        conv.unread = 0
    elseif dir == Store.IN and not read then
        conv.unread = (conv.unread or 0) + 1
    end
    return msgs[#msgs]
end

-- Guarda un susurro de reclutamiento a la espera de respuesta.
function Store.Hold(db, key, t, text, to)
    db.pending[key] = { t, text, to }
    if Count(db.pending) > Store.MAX_PENDING then db.pending[Oldest(db.pending, 1)] = nil end
end

-- Pasa el susurro de reclutamiento pendiente (si lo hay) a la conversación.
function Store.Release(db, key, conv)
    local p = db.pending[key]
    if not p then return end
    db.pending[key] = nil
    Store.Add(conv, p[1], p[2], Store.OUT)
end

function Store.Unread(db)
    local n = 0
    for _, conv in pairs(db.convs) do n = n + (conv.unread or 0) end
    return n
end

-- Conversaciones de la más reciente a la más antigua, en la lista que se pasa
-- (se reutiliza para no crear tablas en cada repintado).
local function ByLast(a, b) return a.conv.last > b.conv.last end
function Store.Sorted(db, out)
    local n = 0
    for key, conv in pairs(db.convs) do
        n = n + 1
        local e = out[n] or {}
        e.key, e.conv = key, conv
        out[n] = e
    end
    for i = #out, n + 1, -1 do out[i] = nil end
    table.sort(out, ByLast)
    return out
end

-- Al entrar: borra lo caducado, lo vacío y lo que no tiene forma válida
-- (datos guardados viejos o editados a mano).
function Store.Prune(db, now)
    for key, conv in pairs(db.convs) do
        if type(conv) ~= "table" or type(conv.msgs) ~= "table" or #conv.msgs == 0
            or type(conv.last) ~= "number" or now - conv.last > Store.KEEP then
            db.convs[key] = nil
        else
            while #conv.msgs > Store.MAX_MSGS do table.remove(conv.msgs, 1) end
            if type(conv.unread) ~= "number" then conv.unread = 0 end
            if type(conv.name) ~= "string" then conv.name = key end
        end
    end
    while Count(db.convs) > Store.MAX_CONVS do db.convs[Oldest(db.convs, "last")] = nil end
    for key, p in pairs(db.pending) do
        if type(p) ~= "table" or type(p[1]) ~= "number" or now - p[1] > Store.PENDING_TTL then db.pending[key] = nil end
    end
end
