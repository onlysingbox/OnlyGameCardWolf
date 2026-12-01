extends SceneTree

const CardScript = preload("res://scripts/card.gd")
const Hokm = preload("res://scripts/hokm_rules.gd")
const Pasur = preload("res://scripts/pasur_rules.gd")
const ControllerScript = preload("res://scripts/game_controller.gd")


func _play_hokm_to_hand_end(controller: CardGameController) -> void:
    var safety := 0
    while str(controller.state.get("phase", "")) == "play" and safety < 64:
        var player := int(controller.state.current_player)
        if player == 0:
            var hand: Array = controller.state.hakem_hand if int(controller.state.player_count) == 2 else controller.state.hands[0]
            var lead := ""
            if not controller.state.trick_cards.is_empty():
                lead = controller.state.trick_cards[0].card.suit
            var legal: Array = Hokm.legal_cards(hand, lead)
            assert(not legal.is_empty(), "human must always have a legal Hokm card")
            assert(controller.play_hokm_card(hand.find(legal[0])), "human Hokm play should succeed")
        else:
            controller.run_ai_turn()
        safety += 1
    assert(safety < 64, "Hokm hand must finish within the card limit")
    assert(["hand_finished", "finished"].has(str(controller.state.get("phase", ""))), "Hokm hand must reach a finished phase")

func _prepare_two_player_hokm_hand(controller: CardGameController) -> void:
    assert(controller.choose_trump("♠"))
    assert(controller.discard_hokm_cards([0, 1, 2]))
    controller.ai_discard_hokm_cards()
    var safety := 0
    while str(controller.state.get("phase", "")) == "stock_draft" and safety < 24:
        if int(controller.state.turn) == 0:
            assert(controller.draft_hokm_card(true))
        else:
            controller.run_ai_turn()
        safety += 1
    assert(str(controller.state.phase) == "play", "two-player Hokm draft must finish with thirteen cards each")

func _play_pasur_round(controller: CardGameController) -> void:
    var start_round := int(controller.state.round_number)
    var safety := 0
    while int(controller.state.get("round_number", start_round)) == start_round and str(controller.state.get("phase", "")) == "play" and safety < 180:
        if int(controller.state.current_player) == 0:
            assert(controller.play_pasur_card(0), "human Pasur card should be playable")
        else:
            controller.run_ai_turn()
        safety += 1
    assert(safety < 180, "Pasur round must finish within the deck limit")
    assert(int(controller.state.get("round_number", start_round)) > start_round or str(controller.state.get("phase", "")) == "finished", "Pasur round must score and advance")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var deck: Array[PlayingCard] = CardScript.full_deck()
    assert(deck.size() == 52, "standard deck must contain 52 cards")
    assert(Hokm.compare_cards(PlayingCard.new("♠", 1), PlayingCard.new("♠", 13), "♠", "♥"), "Ace must beat King in Hokm")
    assert(not Hokm.compare_cards(PlayingCard.new("♠", 13), PlayingCard.new("♠", 1), "♠", "♥"), "King must not beat Ace in Hokm")

    var four_hokm := Hokm.deal_four_player(deck, 0)
    assert(four_hokm.hands.size() == 4)
    for hand in four_hokm.hands:
        assert(hand.size() == 5, "each Hokm player must receive five initial cards")
    assert(four_hokm.cursor == 20)
    four_hokm = Hokm.finish_four_player_deal(four_hokm, deck, 0)
    for hand in four_hokm.hands:
        assert(hand.size() == 13, "each four-player Hokm hand must finish at thirteen cards")
    assert(four_hokm.cursor == 52)

    var two_hokm := Hokm.deal_two_player_start(deck, true)
    assert(two_hokm.hakem.size() == 5 and two_hokm.opponent.size() == 5)
    assert(two_hokm.stock.size() == 42)
    two_hokm["hakem_hand"] = [two_hokm.hakem[0], two_hokm.hakem[1]]
    two_hokm["opponent_hand"] = [two_hokm.opponent[0], two_hokm.opponent[1], two_hokm.opponent[2]]
    two_hokm["stock_cursor"] = 0
    var turn := 0
    for _i in range(21):
        var cursor: int = two_hokm.stock_cursor
        var keep: PlayingCard = two_hokm.stock[cursor]
        if turn == 0:
            two_hokm.hakem_hand.append(keep)
        else:
            two_hokm.opponent_hand.append(keep)
        two_hokm.stock_cursor = cursor + 2
        turn = 1 - turn
    assert(two_hokm.hakem_hand.size() == 13)
    assert(two_hokm.opponent_hand.size() == 13)
    assert(two_hokm.stock_cursor == 42)

    var four_pasur := Pasur.initial_deal(deck, 4)
    assert(four_pasur.stock.size() == 32, "four-player Pasur leaves 32 cards after the first deal")
    four_pasur = Pasur.deal_next_hands(four_pasur)
    for hand in four_pasur.hands:
        assert(hand.size() == 4)
    assert(four_pasur.stock.size() == 16)
    four_pasur = Pasur.deal_next_hands(four_pasur)
    for hand in four_pasur.hands:
        assert(hand.size() == 4, "the final four-player deal must distribute four cards each")
    assert(four_pasur.stock.is_empty())

    var two_pasur := Pasur.initial_deal(deck, 2)
    while not two_pasur.stock.is_empty():
        two_pasur = Pasur.deal_next_hands(two_pasur)
        for hand in two_pasur.hands:
            assert(hand.size() == 4, "two-player Pasur hands must be dealt evenly")

    var pasur_table: Array[PlayingCard] = [
        PlayingCard.new("♠", 2),
        PlayingCard.new("♦", 3),
        PlayingCard.new("♥", 12),
        PlayingCard.new("♣", 13)
    ]
    var sum_options: Array = Pasur.capture_options(PlayingCard.new("♣", 6), pasur_table)
    assert(sum_options.size() == 1, "a six must capture the 2+3 combination")
    assert(sum_options[0].size() == 2)
    var jack_options: Array = Pasur.capture_options(PlayingCard.new("♠", 11), pasur_table)
    assert(jack_options.size() == 1)
    assert(jack_options[0].size() == 2, "Jack captures number cards but leaves queen and king")


    var majority_a: Array[PlayingCard] = [
        PlayingCard.new("♠", 2), PlayingCard.new("♥", 3),
        PlayingCard.new("♦", 4), PlayingCard.new("♠", 5)
    ]
    var majority_b: Array[PlayingCard] = [
        PlayingCard.new("♥", 6), PlayingCard.new("♦", 7)
    ]
    var majority_state := {"player_count": 2, "captured": [majority_a, majority_b], "surs": [0, 0]}
    var majority_scores: Array = Pasur.score_round(majority_state)
    assert(majority_scores[0] == 3 and majority_scores[1] == 0, "Pasur majority of cards awards three points")

    var sur_state := {
        "hands": [[PlayingCard.new("♠", 2)], [PlayingCard.new("♥", 4)]],
        "table": [PlayingCard.new("♦", 9)],
        "captured": [[], []],
        "surs": [0, 0],
        "last_capture_player": -1,
        "stock": [],
        "player_count": 2,
        "current_player": 0
    }
    Pasur.play_card(sur_state, 0, 0)
    assert(sur_state.surs[0] == 1, "Sur is allowed before the final card even when stock is empty")

    var final_sur_state := {
        "hands": [[PlayingCard.new("♠", 2)], []],
        "table": [PlayingCard.new("♦", 9)],
        "captured": [[], []],
        "surs": [0, 0],
        "last_capture_player": -1,
        "stock": [],
        "player_count": 2,
        "current_player": 0
    }
    Pasur.play_card(final_sur_state, 0, 0)
    assert(final_sur_state.surs[0] == 0, "Sur is not awarded on the final card")

    var controller = ControllerScript.new()
    root.add_child(controller)
    controller.start_game({"game": "hokm", "players": 2}, "medium")
    assert(controller.state.phase == "choose_trump")
    assert(controller.choose_trump("♠"))
    assert(controller.state.phase == "discard")
    assert(controller.discard_hokm_cards([0, 1, 2]))
    controller.ai_discard_hokm_cards()
    assert(controller.state.phase == "stock_draft")
    for _i in range(21):
        if int(controller.state.turn) == 0:
            assert(controller.draft_hokm_card(true))
        else:
            controller.ai_draft_hokm_card()
    assert(controller.state.phase == "play")
    assert(controller.state.hakem_hand.size() == 13)
    assert(controller.state.opponent_hand.size() == 13)

    controller.start_game({"game": "hokm", "players": 4}, "medium")
    for hand in controller.state.hands:
        assert(hand.size() == 5)
    assert(controller.choose_trump("♥"))
    for hand in controller.state.hands:
        assert(hand.size() == 13)

    controller.start_game({"game": "hokm", "players": 2}, "medium")
    for hand_number in range(7):
        _prepare_two_player_hokm_hand(controller)
        _play_hokm_to_hand_end(controller)
        if hand_number < 6:
            assert(controller.start_next_hokm_hand(), "next match hand should start")
    assert(controller.state.phase == "finished", "seven Hokm hands must finish the match")

    controller.start_game({"game": "hokm", "players": 4}, "hard")
    assert(controller.choose_trump("♥"))
    _play_hokm_to_hand_end(controller)

    controller.start_game({"game": "pasur", "players": 2}, "medium")
    _play_pasur_round(controller)

    controller.start_game({"game": "pasur", "players": 4}, "hard")
    assert(controller.state.hands.size() == 4)
    for hand in controller.state.hands:
        assert(hand.size() == 4)
    _play_pasur_round(controller)
    controller.queue_free()

    print("RULES_SMOKE_TEST_OK")
    quit(0)
