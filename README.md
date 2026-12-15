# Hushbox

[Español](README.es.md)

Addon for WoW Forever (client 1.60, Interface 16001), made by [GG Forge](https://gg-forge.com/en/?ref=hushbox). In English, Spanish and Portuguese. A lightweight replacement for WhisperMessenger.

Every whisper in one small window:

- **One conversation per player** (and per Battle.net friend), most recent first, with the unread count next to the name.
- **History**: the last 60 messages of each conversation, kept for 30 days without activity (at most 50 conversations).
- **Online status**: a green or grey dot, from your friends list, your guild (while the window is open), Battle.net, and the last whisper ("not online" when a whisper bounces).
- **Reply from the window**: type and press Enter. Nothing is ever sent without your Enter.
- **Unread badge**: a small icon with the count when a whisper arrives with the window closed. Click it to read. Shift + drag moves it.
- By default whispers only show in Hushbox, not in the chat window (`/hush chat` shows them in both). Hushbox plays the whisper sound itself.
- **GuildHerald**: its recruiting whispers stay out of the list until the player answers; then the conversation opens with your recruiting message on top.
- Whispers the game marks as secret (in some combat or instance situations) are not stored and still show in the chat window.

## Commands
- `/hush` (or `/hushbox`) or the minimap icon: open or close the window.
- `/hush Name`: open (or start) the conversation with that player.
- `/hush chat`: whispers also in the chat window, or only in Hushbox.
- `/hush sound`: sound on or off.
- `/hush herald`: hide GuildHerald recruiting whispers until the player answers, or not.
- `/hush badge`: the unread badge on or off.
- `/hush minimap`: show or hide the minimap icon.
- `/hush mem`: memory used by Hushbox (and WhisperMessenger, if loaded).
- In the list, Shift + right click deletes a conversation.

## Lightweight
Only chat events: nothing runs every frame and there are no timers in the background. The window is created the first time you open it. Friends and guild status are only read while it is open. Saved data has caps per conversation, in number of conversations and in time.

## Development
```
cd tools && npm ci && cd ..
node tools/check.js
node tools/test.js
```
Releases are published to CurseForge and Wago by pushing a `vX.Y.Z` tag (see `docs/publicar.md`).
