# OnlyGameCardWolf online backend

Cloudflare Worker + SQLite-backed Durable Objects for real-time Hokm rooms.

## Implemented in this foundation
- Create 2-player or 4-player Hokm rooms with private room codes.
- Stable install ID returns the same seat and reconnect token after a reconnect.
- WebSocket room connection using the Durable Objects Hibernation API.
- Server-authoritative trump selection, turn order, follow-suit validation, trick winner calculation and match result.
- Each player receives only their own cards; opponents' hands are represented by card counts.
- Chat is blocked while a match is active.
- Room, players and game state are persisted in SQLite-backed Durable Objects.

## API
- GET /health
- POST /api/rooms with {"game":"hokm","players":4,"visibility":"private"}
- POST /api/rooms/{CODE}/ticket with {"displayName":"Wolf","clientId":"stable-install-id"}
- GET /api/rooms/{CODE}
- GET /ws/{CODE}?token=...

WebSocket messages:
- {"type":"start"} (seat 0; all seats must be filled)
- {"type":"choose_trump","suit":"S|H|D|C"} (seat 0)
- {"type":"play_card","cardId":"14_S"}
- {"type":"chat","text":"..."} (not during active play)
- {"type":"ping"}

The Godot connector is scripts/online_client.gd. Update API_BASE to the deployed workers.dev URL.

## Not yet included
Public room discovery, automatic random matchmaking, account authentication, moderation, rate limits, full reconnect UX, and production load testing remain follow-up work. Confirm local rule variations before ranked matches.
