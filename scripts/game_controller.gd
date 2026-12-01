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
            state = Hokm.deal_four_player(deck, 0)
            state["game"] = "hokm"
            state["player_count"] = 4
            state["deck"] = deck
            state["hakem"] = 0
            state["trump"] = ""
            state["tricks"] = [0, 0, 0, 0]
            state["current_player"] = 0
            state["trick_cards"] = []
        else:
            state = Hokm.deal_two_player_start(deck, true)
            state["game"] = "hokm"
            state["player_count"] = 2
            state["deck"] = deck
            state["hakem"] = 0
            state["trump"] = ""
            state["tricks"] = [0, 0]
            state["current_player"] = 0
    else:
        state = Pasur.initial_deal(deck, int(mode.players))
        state["game"] = "pasur"
        state["deck"] = deck
    _emit_state()

func choose_trump(suit: String) -> bool:
    if state.is_empty() or state.get("game") != "hokm":
        return false
    if not ["♠", "♥", "♦", "♣"].has(suit):
        return false
    if state.get("phase") != "choose_trump":
        return false
    state["trump"] = suit
    if int(state.player_count) == 4:
        state = Hokm.finish_four_player_deal(state, state.deck, int(state.hakem))
        state["current_player"] = int(state.hakem)
    else:
        state["phase"] = "discard"
        state["discard_counts"] = [3, 2]
        state["draft_counts"] = [0, 0]
        state["hakem_hand"] = state.hakem.duplicate()
        state["opponent_hand"] = state.opponent.duplicate()
        state["stock_cursor"] = 0
        state["turn"] = 0
    _emit_state()
    return true

func discard_hokm_cards(indices: Array[int]) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "discard":
        return false
    var player := int(state.turn)
    var hand: Array = state.hakem_hand if player == 0 else state.opponent_hand
    var required := int(state.discard_counts[player])
    if indices.size() != required:
        return false
    var unique := {}
    for idx in indices:
        if idx < 0 or idx >= hand.size() or unique.has(idx):
            return false
        unique[idx] = true
    indices.sort()
    indices.reverse()
    for idx in indices:
        hand.remove_at(idx)
    if player == 0:
        state["hakem_hand"] = hand
    else:
        state["opponent_hand"] = hand
    state["turn"] = 1 - player
    if state.hakem_hand.size() == 2 and state.opponent_hand.size() == 3:
        state["phase"] = "stock_draft"
        state["turn"] = 0
    _emit_state()
    return true

func draft_hokm_card(keep_first: bool) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "stock_draft":
        return false
    var cursor := int(state.stock_cursor)
    var stock: Array = state.stock
    if cursor + 1 >= stock.size():
        return false
    var player := int(state.turn)
    var first: PlayingCard = stock[cursor]
    var second: PlayingCard = stock[cursor + 1]
    var chosen: PlayingCard = first if keep_first else second
    if player == 0:
        state.hakem_hand.append(chosen)
    else:
        state.opponent_hand.append(chosen)
    state.stock_cursor = cursor + 2
    state.draft_counts[player] += 1
    state.turn = 1 - player
    if state.hakem_hand.size() == 13 and state.opponent_hand.size() == 13:
        state["phase"] = "play"
        state["current_player"] = 0
    _emit_state()
    return true

func play_hokm_card(card_index: int) -> bool:
    if state.get("game") != "hokm" or state.get("phase") != "play":
        return false
    var player := int(state.current_player)
    if player != human_seat:
        return false
    var hands: Array
    if int(state.player_count) == 2:
        hands = [state.hakem_hand, state.opponent_hand]
    else:
        hands = state.hands
    var hand: Array = hands[player]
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
        state["hakem_hand"] = hands[0]
        state["opponent_hand"] = hands[1]
    else:
        state["hands"] = hands
    if state.trick_cards.size() == int(state.player_count):
        _resolve_hokm_trick()
    else:
        state["current_player"] = (player + 1) % int(state.player_count)
    _emit_state()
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
    if remaining == 0:
        state["phase"] = "finished"
        var team_a := int(state.tricks[0])
        var team_b := int(state.tricks[1]) if int(state.player_count) == 2 else int(state.tricks[1]) + int(state.tricks[3])
        game_finished.emit({"winner": 0 if team_a > team_b else 1, "tricks": state.tricks.duplicate()})

func play_pasur_card(card_index: int, selected_table_indices: Array[int] = []) -> bool:
    if state.get("game") != "pasur":
        return false
    var player := int(state.current_player)
    if player != human_seat:
        return false
    var result := Pasur.play_card(state, player, card_index, selected_table_indices)
    state = result
    _emit_state()
    return true

func _emit_state() -> void:
    state_changed.emit(state.duplicate(true))
