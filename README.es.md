# Hushbox

[English](README.md)

Addon para WoW Forever (cliente 1.60, Interface 16001), hecho por [GG Forge](https://gg-forge.com/?ref=hushbox). En inglés, español y portugués. Sustituto ligero de WhisperMessenger.

Todos tus susurros en una ventana pequeña:

- **Una conversación por jugador** (y por amigo de Battle.net), la más reciente arriba, con los no leídos junto al nombre.
- **Historial**: los últimos 60 mensajes de cada conversación, guardados 30 días sin actividad (como mucho 50 conversaciones).
- **Estado en línea**: un punto verde o gris, sacado de tu lista de amigos, tu hermandad (con la ventana abierta), Battle.net y el último susurro ("no está conectado" cuando un susurro rebota).
- **Responder desde la ventana**: escribe y pulsa Enter. Nunca se envía nada sin tu Enter.
- **Aviso de no leídos**: un icono pequeño con la cuenta cuando llega un susurro con la ventana cerrada. Clic para leer. Shift + arrastrar lo mueve.
- Por defecto los susurros solo salen en Hushbox, no en la ventana de chat (`/hush chat` los saca en las dos). Hushbox hace sonar el susurro.
- **GuildHerald**: sus susurros de reclutamiento no entran en la lista hasta que el jugador contesta; entonces la conversación se abre con tu mensaje de reclutamiento arriba.
- Los susurros que el juego marca como secretos (en algunas situaciones de combate o instancia) no se guardan y siguen saliendo en la ventana de chat.

## Comandos
- `/hush` (o `/hushbox`) o el icono del minimapa: abre o cierra la ventana.
- `/hush Nombre`: abre (o empieza) la conversación con ese jugador.
- `/hush chat`: susurros también en la ventana de chat, o solo en Hushbox.
- `/hush sound`: sonido sí o no.
- `/hush herald`: ocultar los susurros de reclutamiento de GuildHerald hasta que el jugador conteste, o no.
- `/hush badge`: el aviso de no leídos sí o no.
- `/hush minimap`: muestra u oculta el icono del minimapa.
- `/hush mem`: memoria que usa Hushbox (y WhisperMessenger, si está cargado).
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
