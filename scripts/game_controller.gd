class_name CardGameController
extends Node

signal state_changed(state: Dictionary)
signal game_finished(result: Dictionary)

const CardScript = preload("res://scripts/card.gd")
const Hokm = preload("res://scripts/hokm_rules.gd")
const Pasur = preload("res://scripts/pasur_rules.gd")

var mode: Dictionary = {}
var state: Dictionary = {}
var difficulty: String = "medium"
var human_seat: int = 0

func start_game(selected_mode: Dictionary, ai_level: String = "medium") -> void:
    mode = selected_mode.duplicate(true)
    difficulty = ai_level
    var deck: Array[PlayingCard] = CardScript.shuffled_deck()
    if str(mode.game) == "hokm":
        if int(mode.players) == 4:
            state = Hokm.deal_four_player(deck, human_seat)
            state["game"] = "hokm"
            state["player_count"] = 4
            state["deck"] = deck
            state["hakem"] = human_seat
            state["trump"] = ""
            state["tricks"] = [0, 0, 0, 0]
            state["current_player"] = human_seat
            state["trick_cards"] = []
        else:
            state = Hokm.deal_two_player_start(deck, true)
            state["game"] = "hokm"
            state["player_count"] = 2
            state["deck"] = deck
            state["hakem"] = human_seat
            state["trump"] = ""
            state["tricks"] = [0, 0]
            state["trick_cards"] = []
    else:
        state = Pasur.initial_deal(deck, int(mode.players))
        state["game"] = "pasur"
        state["phase"] = "play"
        state["stock"] = deck.slice(4 * int(mode.players) + 4)
        state["total_scores"] = []
        for _seat in range(int(mode.players)):
            state.total_scores.append(0)
        state["round_number"] = 1
        state["deck"] = deck
    if str(mode.game) == "hokm":
        state["match_hand_number"] = 1
        state["match_hands_won"] = [0, 0]
    _emit_state()

func start_next_hokm_hand() -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "hand_finished":
        return false
    if int(state.get("match_hand_number", 1)) >= 7:
        return false
    var next_number := int(state.match_hand_number) + 1
    var player_count := int(state.player_count)
    # The human remains the Hakem so the existing human-facing trump UI stays valid.
    var next_hakem := human_seat
    var deck: Array[PlayingCard] = CardScript.shuffled_deck()
    var wins: Array = state.match_hands_won.duplicate()
    if player_count == 4:
        state = Hokm.deal_four_player(deck, next_hakem)
        state["player_count"] = 4
        state["hakem"] = next_hakem
        state["hands"] = state.hands
        state["tricks"] = [0, 0, 0, 0]
        state["current_player"] = next_hakem
        state["trick_cards"] = []
    else:
        state = Hokm.deal_two_player_start(deck, next_hakem == 0)
        state["player_count"] = 2
        state["hakem"] = next_hakem
        state["tricks"] = [0, 0]
        state["trick_cards"] = []
    state["game"] = "hokm"
    state["deck"] = deck
    state["trump"] = ""
    state["match_hand_number"] = next_number
    state["match_hands_won"] = wins
    _emit_state()
    return true

func choose_trump(suit: String) -> bool:
    if state.is_empty() or state.get("game") != "hokm":
        return false
    if not ["♠", "♥", "♦", "♣"].has(suit) or state.get("phase") != "choose_trump":
        return false
    state["trump"] = suit
    if int(state.player_count) == 4:
        state = Hokm.finish_four_player_deal(state, state.deck, int(state.hakem))
        state["current_player"] = int(state.hakem)
    else:
        state["phase"] = "discard"
        state["discard_counts"] = [3, 2]
        state["hakem_hand"] = state.hakem.duplicate()
        state["opponent_hand"] = state.opponent.duplicate()
        state["turn"] = 0
    _emit_state()
    return true

func discard_hokm_cards(indices: Array[int]) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "discard" or int(state.turn) != human_seat:
        return false
    if not _discard_for_player(human_seat, indices):
        return false
    _emit_state()
    return true

func _discard_for_player(player: int, indices: Array[int]) -> bool:
    var key := "hakem_hand" if player == 0 else "opponent_hand"
    var hand: Array = state[key]
    var required := int(state.discard_counts[player])
    if indices.size() != required:
        return false
    var seen := {}
    for idx in indices:
        if idx < 0 or idx >= hand.size() or seen.has(idx):
            return false
        seen[idx] = true
    var sorted_indices := indices.duplicate()
    sorted_indices.sort()
    sorted_indices.reverse()
    for idx in sorted_indices:
        hand.remove_at(idx)
    state[key] = hand
    if player == 0:
        state["hakem_discards"] = indices.duplicate()
        state["phase"] = "ai_discard"
    else:
        state["opponent_discards"] = indices.duplicate()
        state["phase"] = "stock_draft"
        state["stock_cursor"] = 0
        state["draft_counts"] = [0, 0]
        state["turn"] = 0
    return true

func ai_discard_hokm_cards() -> void:
    if state.get("phase") != "ai_discard":
        return
    var hand: Array = state.opponent_hand
    var indices: Array[int] = []
    while indices.size() < int(state.discard_counts[1]):
        var weakest := -1
        var weakest_score := 999
        for i in range(hand.size()):
            if indices.has(i):
                continue
            var card: PlayingCard = hand[i]
            var score := card.rank
            if card.rank == 1:
                score += 30
            if card.suit == str(state.trump):
                score += 8
            if score < weakest_score:
                weakest_score = score
                weakest = i
        indices.append(weakest)
    _discard_for_player(1, indices)
    _emit_state()

func draft_hokm_card(keep_first: bool) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "stock_draft" or int(state.turn) != human_seat:
        return false
    if not _draft_for_player(human_seat, keep_first):
        return false
    _emit_state()
    return true

func _draft_for_player(player: int, keep_first: bool) -> bool:
    var cursor := int(state.stock_cursor)
    var stock: Array = state.stock
    if cursor + 1 >= stock.size():
        return false
    var first: PlayingCard = stock[cursor]
    var second: PlayingCard = stock[cursor + 1]
    var chosen: PlayingCard = first if keep_first else second
    var discarded: PlayingCard = second if keep_first else first
    var key := "hakem_hand" if player == 0 else "opponent_hand"
    var discard_key := "hakem_discards" if player == 0 else "opponent_discards"
    state[key].append(chosen)
    state[discard_key].append(discarded)
    state.stock_cursor = cursor + 2
    state.draft_counts[player] += 1
    state.turn = 1 - player
    if state.hakem_hand.size() == 13 and state.opponent_hand.size() == 13:
        state["phase"] = "play"
        state["current_player"] = human_seat
    return true

func ai_draft_hokm_card() -> void:
    if state.get("phase") != "stock_draft" or int(state.turn) == human_seat:
        return
    var cursor := int(state.stock_cursor)
    if cursor + 1 >= state.stock.size():
        return
    var first: PlayingCard = state.stock[cursor]
    var second: PlayingCard = state.stock[cursor + 1]
    var hand: Array = state.opponent_hand
    var first_score := _hokm_card_value(first, hand)
    var second_score := _hokm_card_value(second, hand)
    _draft_for_player(1, first_score >= second_score)
    _emit_state()

func play_hokm_card(card_index: int) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "play" or int(state.current_player) != human_seat:
        return false
    if not _play_hokm_for_player(human_seat, card_index):
        return false
    _emit_state()
    return true

func ai_play_hokm_card() -> void:
    if state.get("phase") != "play" or int(state.current_player) == human_seat:
        return
    var player := int(state.current_player)
    var hand: Array = _hokm_hand(player)
    var lead := ""
    if not state.trick_cards.is_empty():
        lead = state.trick_cards[0].card.suit
    var legal: Array = Hokm.legal_cards(hand, lead)
    var best_index := 0
    var best_score := -999
    for i in range(legal.size()):
        var card: PlayingCard = legal[i]
        var score := Hokm.rank_strength(card.rank)
        if not state.trick_cards.is_empty() and card.suit == str(state.trump):
            score += 16
        if difficulty == "easy":
            score = -Hokm.rank_strength(card.rank)
        elif difficulty == "hard":
            score += _partner_or_winner_bonus(card, player)
        if score > best_score:
            best_score = score
            best_index = i
    var actual_index := hand.find(legal[best_index])
    _play_hokm_for_player(player, actual_index)
    _emit_state()

func _partner_or_winner_bonus(card: PlayingCard, player: int) -> int:
    if int(state.player_count) != 4 or state.trick_cards.is_empty():
        return 0
    var lead_card: PlayingCard = state.trick_cards[0].card
    var lead_player := int(state.trick_cards[0].player)
    var same_team := (player % 2) == (lead_player % 2)
    if same_team and Hokm.rank_strength(card.rank) < Hokm.rank_strength(lead_card.rank):
        return -10
    return 3

func _hokm_card_value(card: PlayingCard, hand: Array) -> int:
    var value := card.rank
    if card.rank == 1:
        value += 30
    if card.suit == str(state.trump):
        value += 12
    for held in hand:
        if held.suit == card.suit:
            value += 2
    return value

func _hokm_hand(player: int) -> Array:
    if int(state.player_count) == 2:
        return state.hakem_hand if player == 0 else state.opponent_hand
    return state.hands[player]

func _play_hokm_for_player(player: int, card_index: int) -> bool:
    var hand: Array = _hokm_hand(player)
    if card_index < 0 or card_index >= hand.size():
        return false
    var lead := ""
    if not state.trick_cards.is_empty():
        lead = state.trick_cards[0].card.suit
    var legal: Array = Hokm.legal_cards(hand, lead)
    var chosen: PlayingCard = hand[card_index]
    if not legal.has(chosen):
        return false
    hand.remove_at(card_index)
    state.trick_cards.append({"player": player, "card": chosen})
    if int(state.player_count) == 2:
        if player == 0:
            state["hakem_hand"] = hand
        else:
            state["opponent_hand"] = hand
    else:
        state.hands[player] = hand
    if state.trick_cards.size() == int(state.player_count):
        _resolve_hokm_trick()
    else:
        state["current_player"] = (player + 1) % int(state.player_count)
    return true

func _resolve_hokm_trick() -> void:
    var cards: Array = state.trick_cards
    var lead_suit: String = cards[0].card.suit
    var winning_index := 0
    for i in range(1, cards.size()):
        if Hokm.compare_cards(cards[i].card, cards[winning_index].card, lead_suit, str(state.trump)):
            winning_index = i
    var winner := int(cards[winning_index].player)
    state.tricks[winner] += 1
    state["current_player"] = winner
    state["trick_cards"] = []
    var remaining := 0
    if int(state.player_count) == 2:
        remaining = state.hakem_hand.size() + state.opponent_hand.size()
    else:
        for hand in state.hands:
            remaining += hand.size()
    var team_a := int(state.tricks[0])
    var team_b := int(state.tricks[1])
    if int(state.player_count) == 4:
        team_a += int(state.tricks[2])
        team_b += int(state.tricks[3])
    # A Hokm hand ends as soon as one side wins seven tricks.
    if team_a >= 7 or team_b >= 7 or remaining == 0:
        var hand_winner := 0 if team_a > team_b else 1
        state.match_hands_won[hand_winner] += 1
        var hand_result := {
            "hand_number": int(state.match_hand_number),
            "hand_winner": hand_winner,
            "tricks": state.tricks.duplicate(),
            "team_a": team_a,
            "team_b": team_b,
            "match_hands_won": state.match_hands_won.duplicate()
        }
        state["last_hand_result"] = hand_result
        if int(state.match_hand_number) >= 7:
            state["phase"] = "finished"
            var match_winner := 0 if int(state.match_hands_won[0]) > int(state.match_hands_won[1]) else 1
            var result := hand_result.duplicate(true)
            result["winner"] = match_winner
            result["match_hands_won"] = state.match_hands_won.duplicate()
            game_finished.emit(result)
        else:
            state["phase"] = "hand_finished"

func play_pasur_card(card_index: int, selected_table_indices: Array[int] = []) -> bool:
    if state.get("game") != "pasur" or state.get("phase") != "play" or int(state.current_player) != human_seat:
        return false
    if card_index < 0 or card_index >= state.hands[human_seat].size():
        return false
    var played: PlayingCard = state.hands[human_seat][card_index]
    var options: Array = Pasur.capture_options(played, state.table)
    if not options.is_empty():
        var chosen: Array = []
        if selected_table_indices.is_empty():
            chosen = options[0]
        else:
            for idx in selected_table_indices:
                if idx < 0 or idx >= state.table.size():
                    return false
                chosen.append(state.table[idx])
            if not _same_card_set(chosen, options):
                return false
        if chosen.is_empty():
            return false
    elif not selected_table_indices.is_empty():
        return false
    state = Pasur.play_card(state, human_seat, card_index, _indices_for_cards(state.table, selected_table_indices, options))
    _advance_pasur_round()
    _emit_state()
    return true

func ai_play_pasur_card() -> void:
    if state.get("game") != "pasur" or state.get("phase") != "play" or int(state.current_player) == human_seat:
        return
    var player := int(state.current_player)
    var hand: Array = state.hands[player]
    var best_card := 0
    var best_options: Array = []
    var best_score := -999
    for i in range(hand.size()):
        var card: PlayingCard = hand[i]
        var options: Array = Pasur.capture_options(card, state.table)
        var score := 0
        if not options.is_empty():
            score += 20
            if card.rank == 11:
                score += 5
            score += options[0].size()
        else:
            score = -card.rank
        if difficulty == "easy":
            score = -i
        elif difficulty == "hard" and not options.is_empty():
            for captured_card in options[0]:
                if captured_card.rank == 1 or captured_card.rank == 11:
                    score += 2
                if captured_card.suit == "♣" and captured_card.rank == 2:
                    score += 4
                if captured_card.suit == "♦" and captured_card.rank == 10:
                    score += 5
                if captured_card.suit == "♣" and captured_card.rank == 7:
                    score += 8
            if card.rank == 11 and state.table.size() >= 3:
                score += 4
        if score > best_score:
            best_score = score
            best_card = i
            best_options = options
    var chosen_indices: Array = []
    if not best_options.is_empty():
        chosen_indices = _indices_for_cards(state.table, [], best_options)
    state = Pasur.play_card(state, player, best_card, chosen_indices)
    _advance_pasur_round()
    _emit_state()

func _same_card_set(chosen: Array, options: Array) -> bool:
    for option in options:
        if option.size() != chosen.size():
            continue
        var matched := true
        for card in chosen:
            if not option.has(card):
                matched = false
                break
        if matched:
            return true
    return false

func _indices_for_cards(table: Array, selected: Array, options: Array) -> Array:
    if not selected.is_empty():
        return selected.duplicate()
    var result: Array[int] = []
    if options.is_empty():
        return result
    for card in options[0]:
        result.append(table.find(card))
    return result

func _advance_pasur_round() -> void:
    var all_empty := true
    for hand in state.hands:
        if not hand.is_empty():
            all_empty = false
            break
    if all_empty:
        if not state.stock.is_empty():
            state = Pasur.deal_next_hands(state)
        else:
            state = Pasur.collect_last_table(state)
            var round_scores: Array = Pasur.score_round(state)
            for seat in range(state.total_scores.size()):
                state.total_scores[seat] += int(round_scores[seat])
            var team_scores: Array = state.total_scores.duplicate()
            if int(state.player_count) == 4:
                team_scores = [
                    int(state.total_scores[0]) + int(state.total_scores[2]),
                    int(state.total_scores[1]) + int(state.total_scores[3])
                ]
            if max(int(team_scores[0]), int(team_scores[1])) >= Pasur.TARGET_SCORE and int(team_scores[0]) != int(team_scores[1]):
                state["phase"] = "finished"
                game_finished.emit({
                    "round_scores": round_scores,
                    "total_scores": state.total_scores.duplicate(),
                    "team_scores": team_scores,
                    "winner": 0 if team_scores[0] > team_scores[1] else 1
                })
            else:
                var next_deck: Array[PlayingCard] = CardScript.shuffled_deck()
                var next_state: Dictionary = Pasur.initial_deal(next_deck, int(state.player_count))
                next_state["game"] = "pasur"
                next_state["phase"] = "play"
                next_state["deck"] = next_deck
                next_state["total_scores"] = state.total_scores.duplicate()
                next_state["round_number"] = int(state.round_number) + 1
                state = next_state

func run_ai_turn() -> void:
    if state.is_empty() or state.get("phase") == "finished":
        return
    if state.get("game") == "hokm":
        if state.get("phase") == "ai_discard":
            ai_discard_hokm_cards()
        elif state.get("phase") == "stock_draft" and int(state.turn) != human_seat:
            ai_draft_hokm_card()
        elif state.get("phase") == "play" and int(state.current_player) != human_seat:
            ai_play_hokm_card()
    elif state.get("game") == "pasur" and state.get("phase") == "play" and int(state.current_player) != human_seat:
        ai_play_pasur_card()

func _emit_state() -> void:
    state_changed.emit(state.duplicate(true))
