class_name PlayingCard
extends RefCounted

var suit: String
var rank: int

func _init(p_suit: String, p_rank: int) -> void:
    suit = p_suit
    rank = p_rank

func label() -> String:
    var names = {1:"A", 11:"J", 12:"Q", 13:"K"}
    return "%s%s" % [names.get(rank, str(rank)), suit]

func is_number() -> bool:
    return rank >= 1 and rank <= 10

static func full_deck() -> Array[PlayingCard]:
    var deck: Array[PlayingCard] = []
    for suit in ["♠", "♥", "♦", "♣"]:
        for rank in range(1, 14):
            deck.append(PlayingCard.new(suit, rank))
    return deck

static func shuffled_deck() -> Array[PlayingCard]:
    var deck := full_deck()
    deck.shuffle()
    return deck
