class_name PasurRules
extends RefCounted

const TARGET_SCORE := 62
const SUR_POINTS := 5

static func initial_deal(deck: Array[PlayingCard], player_count: int) -> Dictionary:
    assert(player_count == 2 or player_count == 4)
    var hands: Array = []
    for _i in range(player_count):
        hands.append([])
    var cursor := 0
    for _packet in range(4):
        for p in range(player_count):
            hands[p].append(deck[cursor]); cursor += 1
    var table: Array[PlayingCard] = []
    for _i in range(4):
        table.append(deck[cursor]); cursor += 1
    return {
        "hands": hands,
        "table": table,
        "stock": deck.slice(cursor),
        "captured": _empty_piles(player_count),
        "surs": _zeroes(player_count),
        "last_capture_player": -1,
        "current_player": 0,
        "deal_number": 1,
        "player_count": player_count
    }

static func _empty_piles(n: int) -> Array:
    var out := []
    for _i in range(n): out.append([])
    return out

static func _zeroes(n: int) -> Array:
    var out := []
    for _i in range(n): out.append(0)
    return out

static func _sum_combinations(cards: Array[PlayingCard], target: int) -> Array:
    var results: Array = []
    var chosen: Array = []
    _search_sum_combinations(cards, target, 0, 0, chosen, results)
    return results

static func _search_sum_combinations(cards: Array, target: int, start_index: int, current_total: int, chosen: Array, results: Array) -> void:
    if current_total == target:
        results.append(chosen.duplicate())
        return
    if current_total > target:
        return
    for i in range(start_index, cards.size()):
        var card: PlayingCard = cards[i]
        if not card.is_number() or current_total + card.rank > target:
            continue
        chosen.append(card)
        _search_sum_combinations(cards, target, i + 1, current_total + card.rank, chosen, results)
        chosen.pop_back()

static func capture_options(played: PlayingCard, table: Array[PlayingCard]) -> Array:
    if played.rank == 11:
        var jack_take := []
        for c in table:
            if c.rank != 12 and c.rank != 13:
                jack_take.append(c)
        return [jack_take] if not jack_take.is_empty() else []
    if played.rank == 12 or played.rank == 13:
        for c in table:
            if c.rank == played.rank:
                return [[c]]
        return []
    if played.is_number():
        return _sum_combinations(table, 11 - played.rank)
    return []

static func play_card(state: Dictionary, player: int, card_index: int, selected_table_indices: Array = []) -> Dictionary:
    var hand: Array = state.hands[player]
    var played: PlayingCard = hand[card_index]
    var options := capture_options(played, state.table)
    var captured: Array = []
    if not options.is_empty():
        var chosen: Array = []
        if selected_table_indices.is_empty():
            chosen = options[0]
        else:
            for idx in selected_table_indices:
                chosen.append(state.table[idx])
        captured = chosen
    hand.remove_at(card_index)
    if not captured.is_empty():
        state.captured[player].append(played)
        for c in captured:
            state.captured[player].append(c)
            state.table.erase(c)
        state.last_capture_player = player
        if state.table.is_empty() and played.rank != 11 and not _all_hands_empty(state.hands):
            state.surs[player] += 1
    else:
        state.table.append(played)
    state.current_player = (player + 1) % state.player_count
    return state

static func deal_next_hands(state: Dictionary) -> Dictionary:
    if state.stock.is_empty():
        return state
    var cards_each: int = mini(4, int(state.stock.size() / int(state.player_count)))
    if cards_each <= 0:
        return state
    for p in range(state.player_count):
        state.hands[p].clear()
        for _i in range(cards_each):
            state.hands[p].append(state.stock.pop_front())
    state.deal_number += 1
    return state

static func _all_hands_empty(hands: Array) -> bool:
    for hand in hands:
        if not hand.is_empty():
            return false
    return true

static func collect_last_table(state: Dictionary) -> Dictionary:
    if state.last_capture_player >= 0:
        for c in state.table:
            state.captured[state.last_capture_player].append(c)
    state.table.clear()
    return state

static func score_round(state: Dictionary) -> Array:
    var scores := _zeroes(state.player_count)
    var clubs := _zeroes(state.player_count)
    var card_counts := _zeroes(state.player_count)
    for p in range(state.player_count):
        card_counts[p] = state.captured[p].size()
        for c in state.captured[p]:
            if c.suit == "♣": clubs[p] += 1
            if c.rank == 1 or c.rank == 11: scores[p] += 1
            if c.suit == "♣" and c.rank == 2: scores[p] += 2
            if c.suit == "♦" and c.rank == 10: scores[p] += 3
        scores[p] += state.surs[p] * SUR_POINTS
    if state.player_count == 2:
        if clubs[0] >= 7: scores[0] += 7
        elif clubs[1] >= 7: scores[1] += 7
        if card_counts[0] > card_counts[1]: scores[0] += 3
        elif card_counts[1] > card_counts[0]: scores[1] += 3
    else:
        var team0: int = int(clubs[0]) + int(clubs[2])
        var team1: int = int(clubs[1]) + int(clubs[3])
        var cards_team0: int = int(card_counts[0]) + int(card_counts[2])
        var cards_team1: int = int(card_counts[1]) + int(card_counts[3])
        if team0 > team1: scores[0] += 7; scores[2] += 7
        elif team1 > team0: scores[1] += 7; scores[3] += 7
        if cards_team0 > cards_team1: scores[0] += 3; scores[2] += 3
        elif cards_team1 > cards_team0: scores[1] += 3; scores[3] += 3
    return scores
