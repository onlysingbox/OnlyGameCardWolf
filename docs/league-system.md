# League, scoring and monthly draw rules

## Competition modes
- Two Player and Four Player Hokm have separate rankings.
- Eight tiers exist in each mode: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Five public room slots are allowed per league and mode. Private invite-code rooms are separate. Abandoned public waiting rooms expire after one hour.
- Amateur is free. Leagues 2-8 are designed around a fixed access fee only. Payments and paid access remain disabled until provider and legal review.

## No betting
There are no match stakes, no money deducted from a losing player, no player-to-player transfers, no wagering balance and no cash-out. A match affects only skill points and statistics.

## Match format and points
- A match consists of hands; the first side to win seven hands wins the match.
- The server validates the cards, turns, follow-suit rule, hand winners and match winner.
- Each player on the winning side receives 3 league points and one win. Each losing player receives 0 points and one loss. Losing does not subtract points. Three points per win is the initial configurable scoring default.
- For four players, seats 0 and 2 are one side; seats 1 and 3 are the other. In two-player mode, each seat is its own side.
- A completed match is recorded once using its room code as an idempotency key.

## Identity and persistence
- The current prototype uses a stable ID derived from a locally persisted anonymous device ID. It is not a verified account and can be lost if app data is cleared or the app is reinstalled.
- Player profiles, match results, statistics, public room listings and draw candidate carry-forward are stored in the central SQLite-backed LeagueStore Durable Object.
- This is a prototype identity model. Before public launch, add account authentication, recovery, abuse controls and stronger anti-cheat protections.

## Monthly draw
- Amateur is excluded.
- At monthly close, the top five players by points earned during that specific calendar month in each of the seven paid leagues are selected separately for Two Player and Four Player, creating up to 70 candidate slots.
- Candidate IDs are deduplicated across all leagues and both modes. One person can count only once.
- The threshold is 70 unique eligible player IDs, not 70 accounts or match entries.
- The Worker closes the previous calendar month on the first day of each month (UTC). If fewer than 70 unique candidates exist, no draw occurs; the existing candidate pool carries forward and is combined with the next monthly top-five lists.
- When 70 unique candidates exist, status becomes ready_pending_legal_review. This does not select a winner or transfer a prize.
- Actual random draw and all prize actions remain disabled pending legal review and explicit activation.

## Tie-break
Leaderboards sort by points descending, wins descending, matches played ascending, then stable player ID ascending.

## Current limitations
- Paid league access is disabled; all playable rooms are currently Amateur.
- The anonymous device ID is not an account and is not fraud-resistant.
- Public matchmaking is implemented as a basic waiting-room list, not a full queue/auto-fill system.
- The monthly candidate list is persisted in the LeagueStore SQLite database. Actual draw execution is intentionally not implemented.
- No cash prize, free paid-league entitlement, payment gateway, crypto, or money transfer is active.
