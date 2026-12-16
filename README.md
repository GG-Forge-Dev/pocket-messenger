# Pocket Messenger

[Español](README.es.md)

Addon for WoW Forever (client 1.60, Interface 16001), made by [GG Forge](https://gg-forge.com/en/?ref=pocketmessenger). In English, Spanish and Portuguese. A lightweight replacement for WhisperMessenger.

Every whisper in one small window:

- **One conversation per player** (and per Battle.net friend), most recent first, with the unread count next to the name.
- **History**: the last 60 messages of each conversation, kept for 30 days without activity (at most 50 conversations).
- **Online status**: a green or grey dot, from your friends list, your guild (while the window is open), Battle.net, and the last whisper ("not online" when a whisper bounces).
- **Reply from the window**: type and press Enter. Nothing is ever sent without your Enter.
- **Floating button**, always on screen: a round message button with the unread count on top. Click it to open or close the window; Shift + drag moves it (it remembers its place). When a whisper arrives with the window closed, a small card next to it shows who and what (click it to read, X to close; it goes away by itself after 20 s).
- By default whispers only show in PocketMessenger, not in the chat window (`/pm chat` shows them in both). PocketMessenger plays the whisper sound itself.
- **GuildHerald**: its recruiting whispers go to a **Recruiting** section below your conversations (greyed out, click to fold), for 24 hours. If the player answers, or you write to them, it becomes a normal conversation with your recruiting message on top.
- Whispers the game marks as secret (in some combat or instance situations) are not stored and still show in the chat window.

## Commands
- `/pm` (or `/pocketmessenger`) or the minimap icon: open or close the window.
- `/pm Name`: open (or start) the conversation with that player.
- `/pm chat`: whispers also in the chat window, or only in PocketMessenger.
- `/pm sound`: sound on or off.
- `/pm herald`: GuildHerald recruiting whispers in their own section, or mixed with the rest.
- `/pm button`: show or hide the floating button.
- `/pm minimap`: show or hide the minimap icon.
- `/pm mem`: memory used by PocketMessenger (and WhisperMessenger, if loaded).
- Right click on a name (in the list or in a message) opens a player menu: whisper, invite, add friend, ignore and copy name (in a box, for Ctrl+C). It is PocketMessenger's own menu: the game's menu opened by an addon breaks its protected options.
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
