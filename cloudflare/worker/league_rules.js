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

// Ranking is calculated separately for each mode and league.
// League 1 is intentionally excluded. Five candidates per paid league
// produce 35 candidates per mode and 70 overall.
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
        candidates.push({
          playerId: String(player.playerId),
          displayName: String(player.displayName ?? "Player"),
          mode,
          leagueId: league.id,
          leagueName: league.name,
          points: Number(player.points),
          wins: Number(player.wins ?? 0)
        });
      }
    }
  }
  return candidates;
}
