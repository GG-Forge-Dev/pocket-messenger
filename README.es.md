# Pocket Messenger

[English](README.md)

Addon para WoW Forever (cliente 1.60, Interface 16001), hecho por [GG Forge](https://gg-forge.com/?ref=pocketmessenger). En inglés, español y portugués. Sustituto ligero de WhisperMessenger.

Todos tus susurros en una ventana pequeña:

- **Una conversación por jugador** (y por amigo de Battle.net), la más reciente arriba, con los no leídos junto al nombre.
- **Historial**: los últimos 60 mensajes de cada conversación, guardados 30 días sin actividad (como mucho 50 conversaciones).
- **Estado en línea**: un punto verde o gris, sacado de tu lista de amigos, tu hermandad (con la ventana abierta), Battle.net y el último susurro ("no está conectado" cuando un susurro rebota).
- **Responder desde la ventana**: escribe y pulsa Enter. Nunca se envía nada sin tu Enter.
- **Botón flotante**, siempre en pantalla: un botón redondo de mensaje con los no leídos encima. Clic abre o cierra la ventana; Shift + arrastrar lo mueve (recuerda su sitio). Cuando llega un susurro con la ventana cerrada, una tarjeta pequeña a su lado enseña quién y qué (clic para leer, X para cerrarla; se va sola a los 20 s).
- Por defecto los susurros solo salen en PocketMessenger, no en la ventana de chat (`/pm chat` los saca en las dos). PocketMessenger hace sonar el susurro.
- **GuildHerald**: sus susurros de reclutamiento van a una sección **Reclutamiento** debajo de tus conversaciones (en gris, se pliega con un clic), durante 24 horas. Si el jugador contesta, o le escribes tú, pasa a ser una conversación normal con tu mensaje de reclutamiento arriba.
- Los susurros que el juego marca como secretos (en algunas situaciones de combate o instancia) no se guardan y siguen saliendo en la ventana de chat.

## Comandos
- `/pm` (o `/pocketmessenger`) o el icono del minimapa: abre o cierra la ventana.
- `/pm Nombre`: abre (o empieza) la conversación con ese jugador.
- `/pm chat`: susurros también en la ventana de chat, o solo en PocketMessenger.
- `/pm sound`: sonido sí o no.
- `/pm herald`: los susurros de reclutamiento de GuildHerald en su propia sección, o mezclados con el resto.
- `/pm button`: muestra u oculta el botón flotante.
- `/pm minimap`: muestra u oculta el icono del minimapa.
- `/pm mem`: memoria que usa PocketMessenger (y WhisperMessenger, si está cargado).
- Clic derecho en un nombre (en la lista o en un mensaje) abre un menú del jugador: susurrar, invitar, añadir amigo, ignorar y copiar nombre (en una caja, para Ctrl+C). Es un menú propio de PocketMessenger: el del juego, abierto desde un addon, rompe sus opciones protegidas.
- En la lista, Shift + clic derecho borra una conversación.

## Ligero
Solo eventos de chat: nada por fotograma y ningún temporizador en segundo plano. La ventana se crea la primera vez que la abres. El estado de amigos y hermandad solo se lee con ella abierta. Lo guardado tiene tope por conversación, en número de conversaciones y en tiempo.

## Desarrollo
```
cd tools && npm ci && cd ..
node tools/check.js
node tools/test.js
```
Se publica subiendo un tag `vX.Y.Z` (ver `docs/publicar.md`).
