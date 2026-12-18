import test from "node:test";
import assert from "node:assert/strict";
import { getMonthlyDrawStatus, MONTHLY_DRAW_MINIMUM } from "../cloudflare/worker/league_rules.js";

const players = (count, prefix = "p") => Array.from({ length: count }, (_, i) => ({
  playerId: `${prefix}${i + 1}`, points: 100 - i, wins: 3, mode: 4, leagueId: 2
}));

test("does not allow a draw below 70 unique eligible players", () => {
  const result = getMonthlyDrawStatus(players(69));
  assert.equal(result.drawAllowed, false);
  assert.equal(result.status, "waiting_for_70");
  assert.equal(result.eligibleCount, 69);
  assert.equal(result.remaining, 1);
});

test("allows the draw at exactly 70 unique eligible players", () => {
  const result = getMonthlyDrawStatus(players(MONTHLY_DRAW_MINIMUM));
  assert.equal(result.drawAllowed, true);
  assert.equal(result.eligibleCount, 70);
  assert.equal(result.remaining, 0);
});

test("carries candidates forward and counts a returning player only once", () => {
  const carried = players(40, "old");
  const current = [...players(30, "new"), { ...carried[0], points: 150, displayName: "Updated" }];
  const result = getMonthlyDrawStatus(current, carried);
  assert.equal(result.drawAllowed, true);
  assert.equal(result.eligibleCount, 70);
  assert.equal(result.candidates.find((p) => p.playerId === "old1").points, 150);
});

test("does not count missing or blank player IDs", () => {
  const result = getMonthlyDrawStatus([{ points: 100 }, { playerId: " " }, ...players(1)]);
  assert.equal(result.eligibleCount, 1);
  assert.equal(result.drawAllowed, false);
});
