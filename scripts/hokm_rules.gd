class_name HokmRules
extends RefCounted

# Shared trick-taking rules for two- and four-player Hokm.

static func choose_trump(hand: Array[PlayingCard]) -> String:
    var counts = {"♠":0, "♥":0, "♦":0, "♣":0}
    var strength = {"♠":0, "♥":0, "♦":0, "♣":0}
    for c in hand:
        counts[c.suit] += 1
        strength[c.suit] += c.rank
    var best = "♠"
    for s in counts:
        if counts[s] > counts[best] or (counts[s] == counts[best] and strength[s] > strength[best]):
            best = s
    return best

static func rank_strength(rank: int) -> int:
    return 14 if rank == 1 else rank

static func compare_cards(a: PlayingCard, b: PlayingCard, lead_suit: String, trump: String) -> bool:
    if a.suit == b.suit:
        return rank_strength(a.rank) > rank_strength(b.rank)
    if a.suit == trump:
        return true
    if b.suit == trump:
        return false
    return a.suit == lead_suit

static func legal_cards(hand: Array, lead_suit: String) -> Array:
    var follow: Array = []
    for c in hand:
        if c.suit == lead_suit:
            follow.append(c)
    return follow if not follow.is_empty() else hand.duplicate()

# Four-player deal: all seats receive five cards before the Hakem chooses trump.
# After trump selection, two further rounds of four cards go to every seat.
static func deal_four_player(deck: Array[PlayingCard], hakem_index: int) -> Dictionary:
    assert(deck.size() == 52)
    assert(hakem_index >= 0 and hakem_index < 4)
    var hands: Array = [[], [], [], []]
    var cursor := 0
    for _packet in range(5):
        for offset in range(4):
            var seat := (hakem_index + offset) % 4
            hands[seat].append(deck[cursor])
            cursor += 1
    return {"hands": hands, "cursor": cursor, "phase": "choose_trump"}

static func finish_four_player_deal(state: Dictionary, deck: Array[PlayingCard], hakem_index: int) -> Dictionary:
    assert(state.phase == "choose_trump")
    assert(state.cursor == 20)
    var hands: Array = state.hands
    var cursor: int = state.cursor
    for _round in range(2):
        for offset in range(4):
            var seat := (hakem_index + offset) % 4
            for _card in range(4):
                hands[seat].append(deck[cursor])
                cursor += 1
    state.hands = hands
    state.cursor = cursor
    state.phase = "play"
    return state

static func deal_two_player_start(deck: Array[PlayingCard], hakem_starts: bool = true) -> Dictionary:
    var hakem: Array[PlayingCard] = []
    var opponent: Array[PlayingCard] = []
    var cursor := 0
    for _i in range(5):
        hakem.append(deck[cursor]); cursor += 1
        opponent.append(deck[cursor]); cursor += 1
    return {
        "hakem": hakem,
        "opponent": opponent,
        "stock": deck.slice(cursor),
        "hakem_discards": [],
        "opponent_discards": [],
        "turn": 0 if hakem_starts else 1,
        "phase": "choose_trump"
    }

static func begin_two_player_stock(state: Dictionary) -> Dictionary:
    assert(state.hakem.size() == 5 and state.opponent.size() == 5)
    state.phase = "stock_draft"
    state.turn = 0
    state.stock_cursor = 0
    state.hakem_hand = state.hakem.duplicate()
    state.opponent_hand = state.opponent.duplicate()
    return state

static func draft_choice(state: Dictionary, player_index: int, keep_first: bool) -> Dictionary:
    var stock: Array = state.stock
    var cursor: int = state.stock_cursor
    if cursor + 1 >= stock.size():
        state.phase = "draft_finished"
        return state
    var first: PlayingCard = stock[cursor]
    var second: PlayingCard = stock[cursor + 1]
    var kept: PlayingCard = first if keep_first else second
    if player_index == 0:
        state.hakem_hand.append(kept)
        state.hakem_discards.append(second if keep_first else first)
    else:
        state.opponent_hand.append(kept)
        state.opponent_discards.append(second if keep_first else first)
    state.stock_cursor = cursor + 2
    state.turn = 1 - player_index
    if state.hakem_hand.size() >= 13 and state.opponent_hand.size() >= 13:
        state.phase = "play"
    return state
