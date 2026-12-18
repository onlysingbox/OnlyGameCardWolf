export const LEAGUES = [
  { id: 1, name: "Amateur", access: "free", roomCount: 5 },
  { id: 2, name: "Bronze", access: "paid", roomCount: 5 },
  { id: 3, name: "Silver", access: "paid", roomCount: 5 },
  { id: 4, name: "Gold", access: "paid", roomCount: 5 },
  { id: 5, name: "Platinum", access: "paid", roomCount: 5 },
  { id: 6, name: "Diamond", access: "paid", roomCount: 5 },
  { id: 7, name: "Expert", access: "paid", roomCount: 5 },
  { id: 8, name: "Master", access: "paid", roomCount: 5 }
];

export const MONTHLY_DRAW_MINIMUM = 70;

export function getLeagueCatalog(mode) {
  if (![2, 4].includes(Number(mode))) throw new Error("Mode must be 2 or 4.");
  return {
    mode: Number(mode),
    modeName: Number(mode) === 2 ? "Two Player" : "Four Player",
    leagues: LEAGUES.map((league) => ({
      ...league,
      entryFee: null,
      currency: null,
      paymentEnabled: false,
      rooms: Array.from({ length: league.roomCount }, (_, index) => ({
        id: `m${mode}-l${league.id}-r${index + 1}`,
        number: index + 1,
        status: "not_opened"
      }))
    }))
  };
}

// Ranking is calculated separately for each mode and each paid league.
// The top five in each of the 14 mode/league groups can qualify (70 slots).
// Amateur is excluded. A player appearing in both modes is still one person.
export function getMonthlyDrawCandidates(players) {
  const candidates = [];
  for (const mode of [2, 4]) {
    for (const league of LEAGUES.filter((item) => item.id > 1)) {
      const topFive = players
        .filter((player) => Number(player.mode) === mode && Number(player.leagueId) === league.id)
        .sort((a, b) =>
          Number(b.points) - Number(a.points) ||
          Number(b.wins) - Number(a.wins) ||
          String(a.playerId).localeCompare(String(b.playerId))
        )
        .slice(0, 5);
      for (const player of topFive) {
        if (player.playerId == null || String(player.playerId).trim() === "") continue;
        candidates.push({
          playerId: String(player.playerId),
          displayName: String(player.displayName ?? "Player"),
          mode,
          leagueId: league.id,
          leagueName: league.name,
          points: Number(player.points ?? 0),
          wins: Number(player.wins ?? 0)
        });
      }
    }
  }
  return candidates;
}

// Carry candidates forward when a month closes below the minimum.
// A repeated player is counted once; the newest qualifying record replaces
// their older snapshot. A draw is eligible only after 70 unique player IDs.
export function getMonthlyDrawStatus(currentCandidates, carriedCandidates = []) {
  const unique = new Map();
  for (const candidate of [...carriedCandidates, ...currentCandidates]) {
    if (candidate?.playerId == null) continue;
    const playerId = String(candidate.playerId).trim();
    if (!playerId) continue;
    unique.set(playerId, { ...candidate, playerId });
  }
  const candidates = [...unique.values()].sort((a, b) =>
    String(a.playerId).localeCompare(String(b.playerId))
  );
  const eligibleCount = candidates.length;
  return {
    status: eligibleCount >= MONTHLY_DRAW_MINIMUM ? "ready" : "waiting_for_70",
    drawAllowed: eligibleCount >= MONTHLY_DRAW_MINIMUM,
    minimumRequired: MONTHLY_DRAW_MINIMUM,
    eligibleCount,
    remaining: Math.max(0, MONTHLY_DRAW_MINIMUM - eligibleCount),
    candidates
  };
}
