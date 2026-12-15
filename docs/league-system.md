# League and monthly ranking rules

## Game modes
- Online Two Player and Four Player are separate competitions.
- Each mode has eight leagues: Amateur, Bronze, Silver, Gold, Platinum, Diamond, Expert, Master.
- Every league is configured with five room slots.
- Amateur (league 1) is free and is excluded from the monthly draw.
- Leagues 2-8 are marked as paid-access tiers. Payment collection is deliberately disabled until a compliant payment provider and legal review are completed. No player-to-player stake, loss deduction, cash balance, or cash-out exists in this design.

## Monthly draw eligibility
- Ranking is separate within each mode and each paid league.
- The top five by points from each paid league qualify.
- Two Player: 7 x 5 = 35 candidates.
- Four Player: 7 x 5 = 35 candidates.
- Total: 70 candidates maximum.
- The draw is monthly, not weekly.
- Cash/crypto prize payout and random winner selection are not activated in the current build. The application can display eligibility and retain a prize-history design, but any cash-prize feature must remain disabled pending legal review.
- First recorded win: organizer-funded prize (disabled).
- Second recorded win: one-time free access entitlement to a user-selected league except Master (non-cash entitlement; disabled until eligibility rules are approved).
- Third and later wins: organizer-funded prize (disabled).

## Rooms
- Five room slots are configured per league and mode. A room is not considered open until matchmaking/room lifecycle is implemented.
- Current live gameplay still uses private room codes. League room matchmaking is a separate unfinished integration.

## Integrity
- Scores and qualification must be calculated server-side from completed, verified matches.
- Never accept client-submitted score totals as authoritative.
- Ties must use a deterministic documented tie-break rule; current draft uses wins and then stable player ID.
