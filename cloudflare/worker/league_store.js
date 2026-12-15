import { DurableObject } from "cloudflare:workers";

export class LeagueStore extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.ctx.blockConcurrencyWhile(async () => {
      const sql = this.ctx.storage.sql;
      sql.exec(`CREATE TABLE IF NOT EXISTS player_profiles (
        player_id TEXT PRIMARY KEY,
        client_id TEXT NOT NULL UNIQUE,
        display_name TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS player_stats (
        player_id TEXT NOT NULL,
        mode INTEGER NOT NULL,
        league_id INTEGER NOT NULL,
        points INTEGER NOT NULL DEFAULT 0,
        wins INTEGER NOT NULL DEFAULT 0,
        losses INTEGER NOT NULL DEFAULT 0,
        matches INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY(player_id, mode, league_id)
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS player_monthly_stats (
        player_id TEXT NOT NULL,
        mode INTEGER NOT NULL,
        league_id INTEGER NOT NULL,
        month_id TEXT NOT NULL,
        points INTEGER NOT NULL DEFAULT 0,
        wins INTEGER NOT NULL DEFAULT 0,
        losses INTEGER NOT NULL DEFAULT 0,
        matches INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY(player_id, mode, league_id, month_id)
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS match_results (
        match_id TEXT PRIMARY KEY,
        mode INTEGER NOT NULL,
        league_id INTEGER NOT NULL,
        winner_team INTEGER NOT NULL,
        completed_at INTEGER NOT NULL,
        players_json TEXT NOT NULL
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS public_rooms (
        room_code TEXT PRIMARY KEY,
        mode INTEGER NOT NULL,
        league_id INTEGER NOT NULL,
        status TEXT NOT NULL,
        player_count INTEGER NOT NULL DEFAULT 0,
        visibility TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS draw_candidates (
        player_id TEXT PRIMARY KEY,
        display_name TEXT NOT NULL,
        mode INTEGER NOT NULL,
        league_id INTEGER NOT NULL,
        league_name TEXT NOT NULL,
        points INTEGER NOT NULL,
        wins INTEGER NOT NULL,
        qualified_month TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )`);
      sql.exec(`CREATE TABLE IF NOT EXISTS draw_cycles (
        month_id TEXT PRIMARY KEY,
        status TEXT NOT NULL,
        eligible_count INTEGER NOT NULL,
        required_count INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )`);
    });
  }

  async registerPlayer({ playerId, clientId, displayName }) {
    const now = Date.now();
    this.ctx.storage.sql.exec(
      `INSERT INTO player_profiles(player_id,client_id,display_name,created_at,updated_at)
       VALUES(?,?,?,?,?)
       ON CONFLICT(player_id) DO UPDATE SET display_name=excluded.display_name,updated_at=excluded.updated_at`,
      playerId, clientId, displayName, now, now
    );
    return { ok: true, playerId };
  }

  async reserveRoom({ roomCode, mode, leagueId, visibility }) {
    const sql = this.ctx.storage.sql;
    sql.exec("DELETE FROM public_rooms WHERE status='waiting' AND updated_at<?", Date.now() - 60 * 60 * 1000);
    if (visibility === "public") {
      const open = sql.exec(
        "SELECT COUNT(*) AS n FROM public_rooms WHERE mode=? AND league_id=? AND visibility='public' AND status='waiting'",
        mode, leagueId
      ).toArray()[0];
      if (Number(open?.n ?? 0) >= 5) {
        return { ok: false, error: "ظرفیت پنج اتاق عمومی این لیگ تکمیل است." };
      }
    }
    const now = Date.now();
    sql.exec(
      "INSERT INTO public_rooms(room_code,mode,league_id,status,player_count,visibility,created_at,updated_at) VALUES(?,?,?,'waiting',0,?,?,?)",
      roomCode, mode, leagueId, visibility, now, now
    );
    return { ok: true };
  }

  async updateRoom({ roomCode, status, playerCount }) {
    this.ctx.storage.sql.exec(
      "UPDATE public_rooms SET status=?,player_count=?,updated_at=? WHERE room_code=?",
      status, playerCount, Date.now(), roomCode
    );
    return { ok: true };
  }

  async listPublicRooms({ mode, leagueId }) {
    this.ctx.storage.sql.exec("DELETE FROM public_rooms WHERE status='waiting' AND updated_at<?", Date.now() - 60 * 60 * 1000);
    const rows = this.ctx.storage.sql.exec(
      "SELECT room_code AS roomCode,mode,league_id AS leagueId,status,player_count AS playerCount,created_at AS createdAt FROM public_rooms WHERE mode=? AND league_id=? AND visibility='public' AND status='waiting' AND player_count<? ORDER BY created_at ASC LIMIT 5",
      mode, leagueId, mode
    ).toArray();
    return { ok: true, rooms: rows };
  }

  async recordMatch({ matchId, mode, leagueId, winnerTeam, players }) {
    const sql = this.ctx.storage.sql;
    const now = Date.now();
    sql.exec(
      "INSERT OR IGNORE INTO match_results(match_id,mode,league_id,winner_team,completed_at,players_json) VALUES(?,?,?,?,?,?)",
      matchId, mode, leagueId, winnerTeam, now, JSON.stringify(players)
    );
    const inserted = Number(sql.exec("SELECT changes() AS n").toArray()[0]?.n ?? 0);
    if (!inserted) return { ok: true, duplicate: true };

    for (const player of players) {
      const won = Boolean(player.won);
      sql.exec(
        `INSERT INTO player_stats(player_id,mode,league_id,points,wins,losses,matches,updated_at)
         VALUES(?,?,?,?,?,?,1,?)
         ON CONFLICT(player_id,mode,league_id) DO UPDATE SET
           points=player_stats.points+excluded.points,
           wins=player_stats.wins+excluded.wins,
           losses=player_stats.losses+excluded.losses,
           matches=player_stats.matches+1,
           updated_at=excluded.updated_at`,
        player.playerId, mode, leagueId, won ? 3 : 0, won ? 1 : 0, won ? 0 : 1, now
      );
      sql.exec(
        `INSERT INTO player_monthly_stats(player_id,mode,league_id,month_id,points,wins,losses,matches,updated_at)
         VALUES(?,?,?,?,?,?,?,1,?)
         ON CONFLICT(player_id,mode,league_id,month_id) DO UPDATE SET
           points=player_monthly_stats.points+excluded.points,
           wins=player_monthly_stats.wins+excluded.wins,
           losses=player_monthly_stats.losses+excluded.losses,
           matches=player_monthly_stats.matches+1,
           updated_at=excluded.updated_at`,
        player.playerId, mode, leagueId, new Date(now).toISOString().slice(0, 7),
        won ? 3 : 0, won ? 1 : 0, won ? 0 : 1, now
      );
      sql.exec("UPDATE player_profiles SET display_name=?,updated_at=? WHERE player_id=?",
        String(player.displayName ?? "Player").slice(0, 24), now, player.playerId);
    }
    sql.exec("UPDATE public_rooms SET status='finished',updated_at=? WHERE room_code=?", now, matchId);
    return { ok: true, duplicate: false };
  }

  async getProfile(playerId) {
    const profile = this.ctx.storage.sql.exec(
      "SELECT player_id AS playerId,display_name AS displayName,created_at AS createdAt FROM player_profiles WHERE player_id=?",
      playerId
    ).toArray()[0] ?? null;
    if (!profile) return { ok: false, error: "پروفایل پیدا نشد." };
    const stats = this.ctx.storage.sql.exec(
      "SELECT mode,league_id AS leagueId,points,wins,losses,matches FROM player_stats WHERE player_id=? ORDER BY mode,league_id",
      playerId
    ).toArray();
    return { ok: true, profile, stats };
  }

  async getLeaderboard({ mode, leagueId, limit = 50 }) {
    const rows = this.ctx.storage.sql.exec(
      `SELECT p.player_id AS playerId,p.display_name AS displayName,
        s.points,s.wins,s.losses,s.matches
       FROM player_stats s JOIN player_profiles p ON p.player_id=s.player_id
       WHERE s.mode=? AND s.league_id=?
       ORDER BY s.points DESC,s.wins DESC,s.matches ASC,s.player_id ASC
       LIMIT ?`,
      mode, leagueId, Math.min(100, Math.max(1, limit))
    ).toArray();
    return { ok: true, mode, leagueId, leaderboard: rows };
  }

  async closeMonth(monthId) {
    const sql = this.ctx.storage.sql;
    const oldCycle = sql.exec("SELECT * FROM draw_cycles ORDER BY month_id DESC LIMIT 1").toArray()[0];
    if (oldCycle && oldCycle.status === "ready_pending_legal_review") {
      return this.getDrawStatus();
    }
    const now = Date.now();
    const leagueNames = { 2:"Bronze",3:"Silver",4:"Gold",5:"Platinum",6:"Diamond",7:"Expert",8:"Master" };
    for (const mode of [2, 4]) {
      for (let leagueId = 2; leagueId <= 8; leagueId++) {
        const top = sql.exec(
          `SELECT s.player_id AS playerId,p.display_name AS displayName,s.points,s.wins
           FROM player_monthly_stats s JOIN player_profiles p ON p.player_id=s.player_id
           WHERE s.mode=? AND s.league_id=? AND s.month_id=?
           ORDER BY s.points DESC,s.wins DESC,s.player_id ASC LIMIT 5`,
          mode, leagueId, monthId
        ).toArray();
        for (const player of top) {
          sql.exec(
            `INSERT INTO draw_candidates(player_id,display_name,mode,league_id,league_name,points,wins,qualified_month,updated_at)
             VALUES(?,?,?,?,?,?,?,?,?)
             ON CONFLICT(player_id) DO UPDATE SET
               display_name=excluded.display_name,mode=excluded.mode,league_id=excluded.league_id,
               league_name=excluded.league_name,points=excluded.points,wins=excluded.wins,
               qualified_month=excluded.qualified_month,updated_at=excluded.updated_at`,
            player.playerId, player.displayName, mode, leagueId, leagueNames[leagueId],
            Number(player.points), Number(player.wins), monthId, now
          );
        }
      }
    }
    const eligibleCount = Number(sql.exec("SELECT COUNT(*) AS n FROM draw_candidates").toArray()[0]?.n ?? 0);
    const status = eligibleCount >= 70 ? "ready_pending_legal_review" : "waiting_for_70";
    sql.exec(
      `INSERT INTO draw_cycles(month_id,status,eligible_count,required_count,created_at,updated_at)
       VALUES(?,?,?,?,?,?)
       ON CONFLICT(month_id) DO UPDATE SET status=excluded.status,eligible_count=excluded.eligible_count,updated_at=excluded.updated_at`,
      monthId, status, eligibleCount, 70, now, now
    );
    return this.getDrawStatus();
  }

  async getDrawStatus() {
    const sql = this.ctx.storage.sql;
    const cycle = sql.exec("SELECT * FROM draw_cycles ORDER BY month_id DESC LIMIT 1").toArray()[0] ?? null;
    const eligibleCount = Number(sql.exec("SELECT COUNT(*) AS n FROM draw_candidates").toArray()[0]?.n ?? 0);
    const candidates = sql.exec(
      "SELECT player_id AS playerId,display_name AS displayName,mode,league_id AS leagueId,league_name AS leagueName,points,wins,qualified_month AS qualifiedMonth FROM draw_candidates ORDER BY player_id LIMIT 100"
    ).toArray();
    return {
      ok: true,
      status: cycle?.status ?? "not_started",
      month: cycle?.month_id ?? null,
      eligibleCount,
      minimumRequired: 70,
      remaining: Math.max(0, 70 - eligibleCount),
      drawAllowed: eligibleCount >= 70 && cycle?.status === "ready_pending_legal_review",
      drawExecutionEnabled: false,
      candidates
    };
  }
}
