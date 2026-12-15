-- Textos en inglés, español y portugués. El idioma sale del cliente;
-- cualquier otro idioma usa el inglés.
local _, ns = ...

local locale = GetLocale()
-- 1 inglés, 2 español, 3 portugués.
ns.LANG = (locale == "esES" or locale == "esMX") and 2
    or (locale == "ptBR" or locale == "ptPT") and 3
    or 1

local TEXTS = {
    -- Inglés
    {
        DEVELOPED = "Developed by GG Forge",
        COPY = "Ctrl+C to copy, Escape to close",
        HELP = "/hush: open or close your whispers. /hush Name: talk to that player. /hush chat: whispers also in the chat window, or only here. /hush sound: sound on or off. /hush herald: hide GuildHerald recruiting whispers until the player answers, or not. /hush badge: the unread badge on or off. /hush minimap: show or hide the minimap icon. /hush mem: memory used.",
        TIP = "Click: open or close your whispers.",
        UNREAD = "Unread whispers: %d",
        BADGE_TIP = "Click: open your whispers.\nShift + drag: move.",
        ROW_TIP = "Click: open and reply.\nShift + right click: delete the conversation.",
        EMPTY = "No whispers yet.\n/hush Name starts a conversation.",
        PICK = "Pick a conversation.",
        YOU = "You",
        ONLINE = "online",
        OFFLINE = "offline",
        NOT_DELIVERED = "Not delivered (not online): %s",
        NO_BNET = "That Battle.net friend is not online.",
        DELETED = "Conversation with %s deleted.",
        CHAT_ON = "Whispers show in the chat window too.",
        CHAT_OFF = "Whispers only show in Hushbox (not in the chat window).",
        SOUND_ON = "Sound on.",
        SOUND_OFF = "Sound off. /hush sound turns it back on.",
        HERALD_ON = "GuildHerald recruiting whispers stay out of the list until the player answers.",
        HERALD_OFF = "GuildHerald recruiting whispers show in the list like any other.",
        BADGE_ON = "The unread badge shows when a whisper arrives with the window closed.",
        BADGE_OFF = "Unread badge off. The minimap icon still counts unread whispers.",
        MINIMAP_ON = "Minimap icon shown.",
        MINIMAP_OFF = "Minimap icon hidden. /hush minimap brings it back.",
        MEMORY = "%s uses %.0f KB of memory.",
    },
    -- Español
    {
        DEVELOPED = "Desarrollado por GG Forge",
        COPY = "Ctrl+C para copiar, Escape para cerrar",
        HELP = "/hush: abre o cierra tus susurros. /hush Nombre: habla con ese jugador. /hush chat: susurros también en la ventana de chat, o solo aquí. /hush sound: sonido sí o no. /hush herald: ocultar los susurros de reclutamiento de GuildHerald hasta que el jugador conteste, o no. /hush badge: el aviso de no leídos sí o no. /hush minimap: muestra u oculta el icono del minimapa. /hush mem: memoria que usa.",
        TIP = "Clic: abre o cierra tus susurros.",
        UNREAD = "Susurros sin leer: %d",
        BADGE_TIP = "Clic: abre tus susurros.\nShift + arrastrar: mover.",
        ROW_TIP = "Clic: abrir y responder.\nShift + clic derecho: borrar la conversación.",
        EMPTY = "Aún no hay susurros.\n/hush Nombre empieza una conversación.",
        PICK = "Elige una conversación.",
        YOU = "Tú",
        ONLINE = "conectado",
        OFFLINE = "desconectado",
        NOT_DELIVERED = "No entregado (no está conectado): %s",
        NO_BNET = "Ese amigo de Battle.net no está conectado.",
        DELETED = "Conversación con %s borrada.",
        CHAT_ON = "Los susurros salen también en la ventana de chat.",
        CHAT_OFF = "Los susurros solo salen en Hushbox (no en la ventana de chat).",
        SOUND_ON = "Sonido activado.",
        SOUND_OFF = "Sonido desactivado. /hush sound lo vuelve a activar.",
        HERALD_ON = "Los susurros de reclutamiento de GuildHerald no entran en la lista hasta que el jugador conteste.",
        HERALD_OFF = "Los susurros de reclutamiento de GuildHerald entran en la lista como cualquier otro.",
        BADGE_ON = "El aviso de no leídos sale cuando llega un susurro con la ventana cerrada.",
        BADGE_OFF = "Aviso de no leídos desactivado. El icono del minimapa sigue contando los no leídos.",
        MINIMAP_ON = "Icono del minimapa visible.",
        MINIMAP_OFF = "Icono del minimapa oculto. /hush minimap lo vuelve a mostrar.",
        MEMORY = "%s usa %.0f KB de memoria.",
    },
    -- Portugués
    {
        DEVELOPED = "Desenvolvido por GG Forge",
        COPY = "Ctrl+C para copiar, Escape para fechar",
        HELP = "/hush: abre ou fecha seus sussurros. /hush Nome: fala com esse jogador. /hush chat: sussurros também na janela de chat, ou só aqui. /hush sound: som ligado ou desligado. /hush herald: ocultar os sussurros de recrutamento do GuildHerald até o jogador responder, ou não. /hush badge: o aviso de não lidos ligado ou desligado. /hush minimap: mostra ou oculta o ícone do minimapa. /hush mem: memória usada.",
        TIP = "Clique: abre ou fecha seus sussurros.",
        UNREAD = "Sussurros não lidos: %d",
        BADGE_TIP = "Clique: abre seus sussurros.\nShift + arrastar: mover.",
        ROW_TIP = "Clique: abrir e responder.\nShift + clique direito: apagar a conversa.",
        EMPTY = "Ainda não há sussurros.\n/hush Nome começa uma conversa.",
        PICK = "Escolha uma conversa.",
        YOU = "Você",
        ONLINE = "online",
        OFFLINE = "offline",
        NOT_DELIVERED = "Não entregue (não está online): %s",
        NO_BNET = "Esse amigo do Battle.net não está online.",
        DELETED = "Conversa com %s apagada.",
        CHAT_ON = "Os sussurros aparecem também na janela de chat.",
        CHAT_OFF = "Os sussurros só aparecem no Hushbox (não na janela de chat).",
        SOUND_ON = "Som ligado.",
        SOUND_OFF = "Som desligado. /hush sound o liga de novo.",
        HERALD_ON = "Os sussurros de recrutamento do GuildHerald ficam fora da lista até o jogador responder.",
        HERALD_OFF = "Os sussurros de recrutamento do GuildHerald entram na lista como qualquer outro.",
        BADGE_ON = "O aviso de não lidos aparece quando chega um sussurro com a janela fechada.",
        BADGE_OFF = "Aviso de não lidos desligado. O ícone do minimapa continua contando os não lidos.",
        MINIMAP_ON = "Ícone do minimapa visível.",
        MINIMAP_OFF = "Ícone do minimapa oculto. /hush minimap o mostra de novo.",
        MEMORY = "%s usa %.0f KB de memória.",
    },
}

ns.L = TEXTS[ns.LANG]
