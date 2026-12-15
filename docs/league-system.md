# League and monthly ranking rules

## Game modes and access
- Online Two Player and Four Player are separate competitions with separate league rankings.
- Each mode has eight leagues: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Every league is configured with five room slots.
- Amateur (league 1) is free and is excluded from the monthly draw.
- Leagues 2-8 use a fixed league-access fee only. There is no match stake, no deduction from a losing player, no player-to-player transfer, no betting balance, and no cash-out.
- Payment collection remains disabled until a compliant payment provider and legal review are completed. The app must not pretend a paid entitlement exists while payment is disabled.

## Monthly draw: 70 unique eligible players required
- There is no draw in month one or month two merely because a calendar month ended.
- At each monthly ranking close, the top five players in each of the seven paid leagues are selected separately for Two Player and Four Player.
- This creates up to 35 candidate places per mode and 70 candidate places overall.
- A person is counted only once across both modes and all leagues. The draw threshold is **70 unique eligible player IDs**, not 70 accounts, matches, or duplicate ranking entries.
- If fewer than 70 unique eligible players have qualified, **no draw is performed**. Those qualifying players are carried forward into the next month.
- At the next monthly close, new qualifying players are combined with the carried list. If a player qualifies again, their record is updated rather than counted twice.
- The first draw may therefore happen in month three or later. It happens only at a monthly close where the accumulated list contains at least 70 unique eligible players.
- Once the threshold is reached, the draw may proceed from the accumulated eligible list, subject to the separate legal and prize-feature activation gate.
- The draw is not weekly. Amateur is never included.

## Match scoring and prizes
- Matches are skill/points based. Match outcomes affect points and rankings only; no money is wagered or taken from a losing player.
- First recorded draw win: organizer-funded prize (feature disabled pending legal review).
- Second recorded draw win: one-time free access to a league selected by the player, except Master (entitlement feature not active yet).
- Third and later draw wins: organizer-funded prize (feature disabled pending legal review).
- Random winner selection and cash/crypto prize payout are not active in this build. Do not activate them before legal review and explicit implementation/testing.

## Rooms
- Five room slots are configured per league and mode. A room is not considered open until matchmaking and room lifecycle are implemented.
- Current gameplay still uses private room codes. League room matchmaking is a separate unfinished integration.

## Integrity and persistence
- Scores and qualification must be calculated server-side from completed, verified matches.
- Never accept client-submitted score totals as authoritative.
- Ties use points descending, then wins descending, then stable player ID ascending.
- Carried monthly candidates must be persisted server-side and deduplicated by immutable player ID. The current helper implements the threshold and carry-forward merge, but durable storage for profiles, rankings, and the carry list is not yet implemented.
