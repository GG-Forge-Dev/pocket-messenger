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
        HELP = "/pm: open or close your whispers. /pm Name: talk to that player. /pm chat: whispers also in the chat window, or only here. /pm sound: sound on or off. /pm herald: hide GuildHerald recruiting whispers until the player answers, or not. /pm button: show or hide the floating button. /pm minimap: show or hide the minimap icon. /pm mem: memory used.",
        TIP = "Click: open or close your whispers.",
        UNREAD = "Unread whispers: %d",
        BUTTON_TIP = "Click: open or close your whispers.\nShift + drag: move.",
        ROW_TIP = "Click: open and reply.\nRight click: player menu (invite, add friend...).\nShift + right click: delete the conversation.",
        EMPTY = "No whispers yet.\n/pm Name starts a conversation.",
        PICK = "Pick a conversation.",
        YOU = "You",
        ONLINE = "online",
        OFFLINE = "offline",
        NOT_DELIVERED = "Not delivered (not online): %s",
        NO_BNET = "That Battle.net friend is not online.",
        DELETED = "Conversation with %s deleted.",
        CHAT_ON = "Whispers show in the chat window too.",
        CHAT_OFF = "Whispers only show in PocketMessenger (not in the chat window).",
        SOUND_ON = "Sound on.",
        SOUND_OFF = "Sound off. /pm sound turns it back on.",
        HERALD_ON = "GuildHerald recruiting whispers stay out of the list until the player answers.",
        HERALD_OFF = "GuildHerald recruiting whispers show in the list like any other.",
        BUTTON_ON = "Floating button shown.",
        BUTTON_OFF = "Floating button hidden. /pm button brings it back; the minimap icon still opens your whispers.",
        MINIMAP_ON = "Minimap icon shown.",
        MINIMAP_OFF = "Minimap icon hidden. /pm minimap brings it back.",
        MEMORY = "%s uses %.0f KB of memory.",
    },
    -- Español
    {
        DEVELOPED = "Desarrollado por GG Forge",
        COPY = "Ctrl+C para copiar, Escape para cerrar",
        HELP = "/pm: abre o cierra tus susurros. /pm Nombre: habla con ese jugador. /pm chat: susurros también en la ventana de chat, o solo aquí. /pm sound: sonido sí o no. /pm herald: ocultar los susurros de reclutamiento de GuildHerald hasta que el jugador conteste, o no. /pm button: muestra u oculta el botón flotante. /pm minimap: muestra u oculta el icono del minimapa. /pm mem: memoria que usa.",
        TIP = "Clic: abre o cierra tus susurros.",
        UNREAD = "Susurros sin leer: %d",
        BUTTON_TIP = "Clic: abre o cierra tus susurros.\nShift + arrastrar: mover.",
        ROW_TIP = "Clic: abrir y responder.\nClic derecho: menú del jugador (invitar, añadir amigo...).\nShift + clic derecho: borrar la conversación.",
        EMPTY = "Aún no hay susurros.\n/pm Nombre empieza una conversación.",
        PICK = "Elige una conversación.",
        YOU = "Tú",
        ONLINE = "conectado",
        OFFLINE = "desconectado",
        NOT_DELIVERED = "No entregado (no está conectado): %s",
        NO_BNET = "Ese amigo de Battle.net no está conectado.",
        DELETED = "Conversación con %s borrada.",
        CHAT_ON = "Los susurros salen también en la ventana de chat.",
        CHAT_OFF = "Los susurros solo salen en PocketMessenger (no en la ventana de chat).",
        SOUND_ON = "Sonido activado.",
        SOUND_OFF = "Sonido desactivado. /pm sound lo vuelve a activar.",
        HERALD_ON = "Los susurros de reclutamiento de GuildHerald no entran en la lista hasta que el jugador conteste.",
        HERALD_OFF = "Los susurros de reclutamiento de GuildHerald entran en la lista como cualquier otro.",
        BUTTON_ON = "Botón flotante visible.",
        BUTTON_OFF = "Botón flotante oculto. /pm button lo vuelve a mostrar; el icono del minimapa sigue abriendo tus susurros.",
        MINIMAP_ON = "Icono del minimapa visible.",
        MINIMAP_OFF = "Icono del minimapa oculto. /pm minimap lo vuelve a mostrar.",
        MEMORY = "%s usa %.0f KB de memoria.",
    },
    -- Portugués
    {
        DEVELOPED = "Desenvolvido por GG Forge",
        COPY = "Ctrl+C para copiar, Escape para fechar",
        HELP = "/pm: abre ou fecha seus sussurros. /pm Nome: fala com esse jogador. /pm chat: sussurros também na janela de chat, ou só aqui. /pm sound: som ligado ou desligado. /pm herald: ocultar os sussurros de recrutamento do GuildHerald até o jogador responder, ou não. /pm button: mostra ou oculta o botão flutuante. /pm minimap: mostra ou oculta o ícone do minimapa. /pm mem: memória usada.",
        TIP = "Clique: abre ou fecha seus sussurros.",
        UNREAD = "Sussurros não lidos: %d",
        BUTTON_TIP = "Clique: abre ou fecha seus sussurros.\nShift + arrastar: mover.",
        ROW_TIP = "Clique: abrir e responder.\nClique direito: menu do jogador (convidar, adicionar amigo...).\nShift + clique direito: apagar a conversa.",
        EMPTY = "Ainda não há sussurros.\n/pm Nome começa uma conversa.",
        PICK = "Escolha uma conversa.",
        YOU = "Você",
        ONLINE = "online",
        OFFLINE = "offline",
        NOT_DELIVERED = "Não entregue (não está online): %s",
        NO_BNET = "Esse amigo do Battle.net não está online.",
        DELETED = "Conversa com %s apagada.",
        CHAT_ON = "Os sussurros aparecem também na janela de chat.",
        CHAT_OFF = "Os sussurros só aparecem no PocketMessenger (não na janela de chat).",
        SOUND_ON = "Som ligado.",
        SOUND_OFF = "Som desligado. /pm sound o liga de novo.",
        HERALD_ON = "Os sussurros de recrutamento do GuildHerald ficam fora da lista até o jogador responder.",
        HERALD_OFF = "Os sussurros de recrutamento do GuildHerald entram na lista como qualquer outro.",
        BUTTON_ON = "Botão flutuante visível.",
        BUTTON_OFF = "Botão flutuante oculto. /pm button o mostra de novo; o ícone do minimapa continua abrindo seus sussurros.",
        MINIMAP_ON = "Ícone do minimapa visível.",
        MINIMAP_OFF = "Ícone do minimapa oculto. /pm minimap o mostra de novo.",
        MEMORY = "%s usa %.0f KB de memória.",
    },
}

ns.L = TEXTS[ns.LANG]
