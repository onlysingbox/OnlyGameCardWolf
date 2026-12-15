import { DurableObject } from "cloudflare:workers";
import { getLeagueCatalog } from "./league_rules.js";
import { LeagueStore } from "./league_store.js";
export { LeagueStore };

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type,Authorization",
  "Content-Type": "application/json; charset=utf-8"
};
const reply = (data, status = 200) => new Response(JSON.stringify(data), { status, headers });
const code6 = () => crypto.randomUUID().replaceAll("-", "").slice(0, 6).toUpperCase();
async function stablePlayerId(clientId) {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(clientId));
  return "p_" + Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("");
}

export default {
  async scheduled(controller, env, ctx) {
    const scheduled = new Date(controller.scheduledTime);
    const previousMonth = new Date(Date.UTC(scheduled.getUTCFullYear(), scheduled.getUTCMonth(), 0));
    const monthId = previousMonth.toISOString().slice(0, 7);
    ctx.waitUntil(env.LEAGUES.getByName("global").closeMonth(monthId));
  },

  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
    if (url.pathname === "/health") return reply({ ok: true, service: "OnlyWolfCardGame" });

    if (url.pathname === "/api/leagues" && request.method === "GET") {
      const mode = Number(url.searchParams.get("mode") ?? 4);
      try {
        const catalog = getLeagueCatalog(mode);
        const store = env.LEAGUES.getByName("global");
        for (const league of catalog.leagues) {
          const listed = await store.listPublicRooms({ mode, leagueId: league.id });
          const active = listed.rooms ?? [];
          league.rooms = Array.from({ length: league.roomCount }, (_, index) => ({
            id: "m" + mode + "-l" + league.id + "-r" + (index + 1),
            number: index + 1,
            status: active[index]?.status ?? "not_opened",
            roomCode: active[index]?.roomCode ?? null,
            playerCount: Number(active[index]?.playerCount ?? 0)
          }));
        }
        return reply({ ok: true, ...catalog });
      } catch (error) { return reply({ ok: false, error: error.message }, 400); }
    }

    if (url.pathname === "/api/rooms" && request.method === "GET") {
      const mode = Number(url.searchParams.get("mode") ?? 4);
      const leagueId = Number(url.searchParams.get("leagueId") ?? 1);
      if (![2, 4].includes(mode) || !Number.isInteger(leagueId) || leagueId < 1 || leagueId > 8) {
        return reply({ ok: false, error: "حالت بازی یا لیگ معتبر نیست." }, 400);
      }
      return reply(await env.LEAGUES.getByName("global").listPublicRooms({ mode, leagueId }));
    }

    if (url.pathname === "/api/profile" && request.method === "GET") {
      const clientId = String(url.searchParams.get("clientId") ?? "");
      if (!/^[A-Za-z0-9_-]{16,80}$/.test(clientId)) return reply({ ok: false, error: "شناسه دستگاه معتبر نیست." }, 400);
      const playerId = await stablePlayerId(clientId);
      return reply(await env.LEAGUES.getByName("global").getProfile(playerId));
    }

    if (url.pathname === "/api/leaderboard" && request.method === "GET") {
      const mode = Number(url.searchParams.get("mode") ?? 4);
      const leagueId = Number(url.searchParams.get("leagueId") ?? 1);
      if (![2, 4].includes(mode) || !Number.isInteger(leagueId) || leagueId < 1 || leagueId > 8) {
        return reply({ ok: false, error: "حالت بازی یا لیگ معتبر نیست." }, 400);
      }
      return reply(await env.LEAGUES.getByName("global").getLeaderboard({ mode, leagueId, limit: Number(url.searchParams.get("limit") ?? 50) }));
    }

    if (url.pathname === "/api/draw/status" && request.method === "GET") {
      return reply(await env.LEAGUES.getByName("global").getDrawStatus());
    }

    if (url.pathname === "/api/rooms" && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return reply({ error: "درخواست نامعتبر است." }, 400); }
      const players = Number(body.players ?? 4);
      if (![2, 4].includes(players)) return reply({ error: "تعداد بازیکنان باید ۲ یا ۴ باشد." }, 400);
      const leagueId = Number(body.leagueId ?? 1);
      if (!Number.isInteger(leagueId) || leagueId < 1 || leagueId > 8) return reply({ error: "لیگ انتخاب‌شده معتبر نیست." }, 400);
      if (leagueId !== 1) return reply({ error: "دسترسی لیگ‌های پولی هنوز فعال نشده است." }, 403);
      if (String(body.game ?? "hokm") !== "hokm") return reply({ error: "فعلاً فقط حکم آنلاین فعال است." }, 400);
      const visibility = body.visibility === "public" ? "public" : "private";
      const code = code6();
      const reserved = await env.LEAGUES.getByName("global").reserveRoom({ roomCode: code, mode: players, leagueId, visibility });
      if (!reserved.ok) return reply(reserved, 409);
      const stub = env.ROOMS.getByName(code);
      await stub.initialize({ code, players, game: "hokm", visibility, leagueId });
      return reply({ ok: true, roomCode: code, players, leagueId, game: "hokm", visibility });
    }

    const ticket = url.pathname.match(/^\/api\/rooms\/([A-Z0-9]+)\/ticket$/i);
    if (ticket && request.method === "POST") {
      let body;
      try { body = await request.json(); } catch { return reply({ error: "درخواست نامعتبر است." }, 400); }
      const roomCode = ticket[1].toUpperCase();
      const roomStub = env.ROOMS.getByName(roomCode);
      const result = await roomStub.createTicket({
        displayName: String(body.displayName ?? "بازیکن").slice(0, 24),
        clientId: String(body.clientId ?? crypto.randomUUID()).slice(0, 80)
      });
      if (result.ok) {
        const info = await roomStub.getInfo();
        await env.LEAGUES.getByName("global").updateRoom({
          roomCode, status: info.status ?? "waiting", playerCount: info.members?.length ?? 0
        });
      }
      return reply(result, result.ok ? 200 : (result.status ?? 400));
    }

    const info = url.pathname.match(/^\/api\/rooms\/([A-Z0-9]+)$/i);
    if (info && request.method === "GET") {
      const result = await env.ROOMS.getByName(info[1].toUpperCase()).getInfo();
      return reply(result, result.ok ? 200 : 404);
    }

    const ws = url.pathname.match(/^\/ws\/([A-Z0-9]+)$/i);
    if (ws) {
      if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket") return reply({ error: "WebSocket upgrade required." }, 426);
      return env.ROOMS.getByName(ws[1].toUpperCase()).fetch(request);
    }
    return reply({ error: "مسیر پیدا نشد." }, 404);
  }
};

export class GameRoom extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.env = env;
    this.ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS room (
          code TEXT PRIMARY KEY, game TEXT NOT NULL, max_players INTEGER NOT NULL,
          league_id INTEGER NOT NULL DEFAULT 1,
          visibility TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'waiting',
          state_json TEXT, created_at INTEGER NOT NULL
        )`);
      try { this.ctx.storage.sql.exec("ALTER TABLE room ADD COLUMN league_id INTEGER NOT NULL DEFAULT 1"); } catch {}
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS players (
          player_id TEXT PRIMARY KEY, client_id TEXT NOT NULL UNIQUE,
          token TEXT NOT NULL UNIQUE, display_name TEXT NOT NULL,
          seat INTEGER NOT NULL, connected INTEGER NOT NULL DEFAULT 0,
          last_seen INTEGER NOT NULL
        )`);
    });
  }

  async initialize(data) {
    if (this._room()) return { ok: true };
    this.ctx.storage.sql.exec(
      "INSERT INTO room (code,game,max_players,league_id,visibility,status,created_at) VALUES (?,?,?,?,?, 'waiting',?)",
      data.code, data.game, data.players, Number(data.leagueId ?? 1), data.visibility, Date.now()
    );
    return { ok: true };
  }

  async createTicket({ displayName, clientId }) {
    const room = this._room();
    if (!room) return { ok: false, status: 404, error: "اتاق پیدا نشد." };
    const old = this.ctx.storage.sql.exec("SELECT player_id,token,seat FROM players WHERE client_id=?", clientId).toArray()[0];
    if (old) {
      this.ctx.storage.sql.exec("UPDATE players SET display_name=?,last_seen=? WHERE player_id=?", displayName, Date.now(), old.player_id);
      await this.env.LEAGUES.getByName("global").registerPlayer({ playerId: old.player_id, clientId, displayName });
      return { ok: true, playerId: old.player_id, token: old.token, seat: Number(old.seat), roomCode: room.code };
    }
    if (room.status !== "waiting") return { ok: false, status: 409, error: "بازی شروع شده است." };
    const seats = this._players().map(p => Number(p.seat));
    let seat = -1;
    for (let i = 0; i < Number(room.max_players); i++) if (!seats.includes(i)) { seat = i; break; }
    if (seat < 0) return { ok: false, status: 409, error: "ظرفیت اتاق تکمیل است." };
    const playerId = await stablePlayerId(clientId);
    const token = crypto.randomUUID() + crypto.randomUUID();
    this.ctx.storage.sql.exec(
      "INSERT INTO players (player_id,client_id,token,display_name,seat,connected,last_seen) VALUES (?,?,?,?,?,0,?)",
      playerId, clientId, token, displayName, seat, Date.now()
    );
    await this.env.LEAGUES.getByName("global").registerPlayer({ playerId, clientId, displayName });
    return { ok: true, playerId, token, seat, roomCode: room.code };
  }

  async getInfo() {
    await this._recordFinishedMatch();
    const r = this._room();
    if (!r) return { ok: false, error: "اتاق پیدا نشد." };
    return { ok: true, roomCode: r.code, game: r.game, players: Number(r.max_players), leagueId: Number(r.league_id ?? 1), visibility: r.visibility, status: r.status,
      members: this._players().map(p => ({ displayName: p.display_name, seat: Number(p.seat), connected: !!p.connected })) };
  }

  async fetch(request) {
    await this._recordFinishedMatch();
    const token = new URL(request.url).searchParams.get("token") ?? "";
    const p = this.ctx.storage.sql.exec("SELECT player_id,seat FROM players WHERE token=?", token).toArray()[0];
    if (!p) return new Response("Unauthorized", { status: 401 });
    const pair = new WebSocketPair();
    const client = pair[0], server = pair[1];
    this.ctx.acceptWebSocket(server);
    server.serializeAttachment({ playerId: p.player_id, seat: Number(p.seat) });
    this.ctx.storage.sql.exec("UPDATE players SET connected=1,last_seen=? WHERE player_id=?", Date.now(), p.player_id);
    this._broadcast("room_update");
    this._sendSnapshot(server, p.player_id);
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws, message) {
    const a = ws.deserializeAttachment();
    if (!a) return;
    let data;
    try { data = JSON.parse(typeof message === "string" ? message : new TextDecoder().decode(message)); }
    catch { this._send(ws, { type: "error", message: "پیام نامعتبر است." }); return; }
    try { await this._action(ws, a, data); }
    catch (e) { this._send(ws, { type: "error", message: e instanceof Error ? e.message : "خطای سرور" }); }
  }

  async webSocketClose(ws) {
    const a = ws.deserializeAttachment();
    if (a?.playerId) {
      this.ctx.storage.sql.exec("UPDATE players SET connected=0,last_seen=? WHERE player_id=?", Date.now(), a.playerId);
      this._broadcast("room_update");
    }
  }

  async webSocketError(ws) {
    const a = ws.deserializeAttachment();
    if (a?.playerId) this.ctx.storage.sql.exec("UPDATE players SET connected=0,last_seen=? WHERE player_id=?", Date.now(), a.playerId);
  }

  async _action(ws, attachment, data) {
    const room = this._room();
    const player = this.ctx.storage.sql.exec("SELECT * FROM players WHERE player_id=?", attachment.playerId).toArray()[0];
    if (!room || !player) throw new Error("بازیکن یا اتاق پیدا نشد.");
    const seat = Number(player.seat);

    if (data.type === "start") {
      if (seat !== 0) throw new Error("فقط سازنده اتاق می‌تواند بازی را شروع کند.");
      if (room.status !== "waiting") throw new Error("بازی قبلاً شروع شده است.");
      if (this._players().length !== Number(room.max_players)) throw new Error("هنوز همه صندلی‌ها پر نشده‌اند.");
      const deck = [];
      for (const suit of ["S","H","D","C"]) for (let rank = 2; rank <= 14; rank++) deck.push({ suit, rank });
      for (let i = deck.length - 1; i > 0; i--) {
        const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1);
        [deck[i], deck[j]] = [deck[j], deck[i]];
      }
      const hands = Array.from({ length: Number(room.max_players) }, () => []);
      for (let n = 0; n < 5; n++) for (let s = 0; s < hands.length; s++) hands[s].push(deck.pop());
      const hakemSeat = crypto.getRandomValues(new Uint32Array(1))[0] % hands.length;
      this._save({ phase: "choose_trump", hands, remaining: deck, trump: null, hakemSeat, currentPlayer: hakemSeat,
        trick: [], tricksWon: Array(hands.length).fill(0), tricksPlayed: 0,
        maxTricks: hands.length === 4 ? 13 : 26, winner: null, statsRecorded: false, handNumber: 1, matchScore: [0, 0], handWinner: null }, "playing");
      await this.env.LEAGUES.getByName("global").updateRoom({ roomCode: room.code, status: "playing", playerCount: this._players().length });
      this._broadcast("game_state");
      return;
    }

    const state = this._state();
    if (!state) throw new Error("بازی هنوز شروع نشده است.");

    if (data.type === "next_hand") {
      if (state.phase !== "hand_finished") throw new Error("دست قبلی هنوز تمام نشده است.");
      if (seat !== 0) throw new Error("فقط سازنده اتاق می‌تواند دست بعدی را شروع کند.");
      const deck = [];
      for (const suit of ["S","H","D","C"]) for (let rank = 2; rank <= 14; rank++) deck.push({ suit, rank });
      for (let i = deck.length - 1; i > 0; i--) {
        const j = crypto.getRandomValues(new Uint32Array(1))[0] % (i + 1);
        [deck[i], deck[j]] = [deck[j], deck[i]];
      }
      const hands = Array.from({ length: Number(room.max_players) }, () => []);
      for (let n = 0; n < 5; n++) for (let s = 0; s < hands.length; s++) hands[s].push(deck.pop());
      const hakemSeat = crypto.getRandomValues(new Uint32Array(1))[0] % hands.length;
      state.phase = "choose_trump";
      state.hands = hands;
      state.remaining = deck;
      state.trump = null;
      state.hakemSeat = hakemSeat;
      state.currentPlayer = hakemSeat;
      state.trick = [];
      state.tricksWon = Array(hands.length).fill(0);
      state.tricksPlayed = 0;
      state.maxTricks = hands.length === 4 ? 13 : 26;
      state.winner = null;
      state.handWinner = null;
      state.handNumber = Number(state.handNumber ?? 1) + 1;
      this._save(state, "playing");
      this._broadcast("game_state");
      return;
    }

    if (data.type === "choose_trump") {
      if (state.phase !== "choose_trump" || seat !== state.hakemSeat) throw new Error("فقط حاکم می‌تواند حکم را انتخاب کند.");
      if (!["S","H","D","C"].includes(data.suit)) throw new Error("خال حکم نامعتبر است.");
      state.trump = data.suit;
      const extra = state.hands.length === 4 ? 8 : 21;
      for (let n = 0; n < extra; n++) for (let s = 0; s < state.hands.length; s++) state.hands[s].push(state.remaining.pop());
      state.remaining = [];
      state.phase = "play";
      state.currentPlayer = 0;
      this._save(state, "playing");
      this._broadcast("game_state");
      return;
    }

    if (data.type === "play_card") {
      if (state.phase !== "play" || seat !== state.currentPlayer) throw new Error("نوبت شما نیست.");
      const hand = state.hands[seat];
      const index = hand.findIndex(c => `${c.rank}_${c.suit}` === String(data.cardId ?? ""));
      if (index < 0) throw new Error("این کارت در دست شما نیست.");
      const card = hand[index];
      if (state.trick.length) {
        const lead = state.trick[0].card.suit;
        if (card.suit !== lead && hand.some(c => c.suit === lead)) throw new Error("باید از خال شروع‌شده پیروی کنید.");
      }
      hand.splice(index, 1);
      state.trick.push({ seat, card });
      if (state.trick.length === state.hands.length) {
        const winner = this._trickWinner(state.trick, state.trump);
        state.tricksWon[winner]++;
        state.tricksPlayed++;
        state.lastTrickWinner = winner;
        state.trick = [];
        state.currentPlayer = winner;
        if (state.tricksPlayed >= state.maxTricks) {
          const a = state.hands.length === 4 ? state.tricksWon[0] + state.tricksWon[2] : state.tricksWon[0];
          const b = state.hands.length === 4 ? state.tricksWon[1] + state.tricksWon[3] : state.tricksWon[1];
          state.handWinner = a === b ? -1 : (a > b ? 0 : 1);
          state.matchScore = state.matchScore ?? [0, 0];
          if (state.handWinner >= 0) {
            state.matchScore[state.handWinner] = Number(state.matchScore[state.handWinner] ?? 0) + 1;
          }
          if (state.handWinner >= 0 && state.matchScore[state.handWinner] >= 7) {
            state.phase = "finished";
            state.winner = state.handWinner;
            state.statsRecorded = false;
            this._save(state, "finished");
            await this._recordFinishedMatch();
            this._broadcast("game_finished");
          } else {
            state.phase = "hand_finished";
            state.winner = null;
            this._save(state, "playing");
            this._broadcast("game_state");
          }
          return;
        }
      } else {
        state.currentPlayer = (seat + 1) % state.hands.length;
      }
      this._save(state, "playing");
      this._broadcast("game_state");
      return;
    }

    if (data.type === "chat") {
      if (room.status === "playing") throw new Error("چت هنگام بازی غیرفعال است.");
      const text = String(data.text ?? "").trim().slice(0, 240);
      if (text) this._broadcast("chat", { seat, displayName: player.display_name, text, sentAt: Date.now() });
      return;
    }
    if (data.type === "ping") { this._send(ws, { type: "pong", at: Date.now() }); return; }
    throw new Error("نوع پیام پشتیبانی نمی‌شود.");
  }

  _trickWinner(trick, trump) {
    const lead = trick[0].card.suit;
    let best = trick[0];
    const power = c => (c.suit === trump ? 100 : c.suit === lead ? 50 : 0) + c.rank;
    for (const item of trick.slice(1)) if (power(item.card) > power(best.card)) best = item;
    return best.seat;
  }

  async _recordFinishedMatch() {
    const room = this._room();
    const state = this._state();
    if (!room || !state || state.phase !== "finished" || state.statsRecorded) return;
    const players = this._players().map(player => ({
      playerId: player.player_id,
      displayName: player.display_name,
      won: Number(room.max_players) === 4
        ? Number(player.seat) % 2 === Number(state.winner)
        : Number(player.seat) === Number(state.winner)
    }));
    try {
      await this.env.LEAGUES.getByName("global").recordMatch({
        matchId: room.code,
        mode: Number(room.max_players),
        leagueId: Number(room.league_id ?? 1),
        winnerTeam: Number(state.winner),
        players
      });
      state.statsRecorded = true;
      this._save(state, "finished");
    } catch (error) {
      console.error("Unable to persist finished match:", error);
    }
  }

  _room() { return this.ctx.storage.sql.exec("SELECT * FROM room LIMIT 1").toArray()[0] ?? null; }
  _players() { return this.ctx.storage.sql.exec("SELECT * FROM players ORDER BY seat").toArray(); }
  _state() { const r = this._room(); return r?.state_json ? JSON.parse(r.state_json) : null; }
  _save(state, status) { this.ctx.storage.sql.exec("UPDATE room SET state_json=?,status=? WHERE code=?", JSON.stringify(state), status, this._room().code); }
  _send(ws, data) { try { ws.send(JSON.stringify(data)); } catch {} }

  _sendSnapshot(ws, playerId) {
    const p = this.ctx.storage.sql.exec("SELECT * FROM players WHERE player_id=?", playerId).toArray()[0];
    const r = this._room();
    if (!p || !r) return;
    const state = this._state();
    const players = this._players().map(x => ({ seat: Number(x.seat), displayName: x.display_name, connected: !!x.connected }));
    let game = null;
    if (state) game = { phase: state.phase, hand: state.hands[Number(p.seat)], handCounts: state.hands.map(h => h.length),
      trump: state.trump, hakemSeat: state.hakemSeat, currentPlayer: state.currentPlayer, trick: state.trick,
      tricksWon: state.tricksWon, tricksPlayed: state.tricksPlayed, winner: state.winner, handWinner: state.handWinner, handNumber: state.handNumber, matchScore: state.matchScore };
    this._send(ws, { type: "snapshot", room: { code: r.code, status: r.status, maxPlayers: Number(r.max_players), visibility: r.visibility },
      self: { playerId, seat: Number(p.seat), displayName: p.display_name }, players, game });
  }

  _broadcast(type, extra = {}) {
    for (const ws of this.ctx.getWebSockets()) {
      const a = ws.deserializeAttachment();
      if (!a?.playerId) continue;
      this._sendSnapshot(ws, a.playerId);
      if (type !== "room_update" && type !== "game_state") this._send(ws, { type, ...extra });
    }
  }
}
