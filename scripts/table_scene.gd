class_name TableScene
extends Node3D

const FELT := Color("#176247")
const CARD_BACK := Color("#183b68")
const CARD_FRONT := Color("#f8f4e9")
const RED := Color("#b52d3a")
const INK := Color("#20252c")
var card_root: Node3D

func setup(_mode: Dictionary) -> void:
    var floor := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(32.0, 32.0)
    floor.mesh = plane
    floor.position.y = -0.15
    floor.material_override = _mat(Color("#101820"), 0.95)
    add_child(floor)
    _box(self, Vector3(8.15, 0.32, 5.35), Vector3(0, 0.80, 0), _mat(Color("#382319"), 0.34))
    _box(self, Vector3(7.92, 0.045, 5.12), Vector3(0, 0.985, 0), _mat(Color("#c49a52"), 0.28, 0.35))
    _box(self, Vector3(7.78, 0.035, 4.98), Vector3(0, 1.025, 0), _mat(FELT, 0.98))
    card_root = Node3D.new()
    card_root.name = "LiveCards"
    add_child(card_root)

func _mat(color: Color, roughness: float = 0.72, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)
    return instance

func render_state(s: Dictionary, mode: Dictionary) -> void:
    if not is_instance_valid(card_root):
        return
    for child in card_root.get_children():
        card_root.remove_child(child)
        child.queue_free()
    if s.is_empty():
        return
    var player_count := int(s.get("player_count", int(mode.get("players", 2))))
    var game := str(s.get("game", mode.get("game", "hokm")))
    var own_hand: Array = []
    var opponents: Array = []
    if game == "hokm":
        if player_count == 2:
            own_hand = s.get("hakem_hand", s.get("hakem", []))
            opponents.append(s.get("opponent_hand", s.get("opponent", [])))
        else:
            var hands: Array = s.get("hands", [])
            if not hands.is_empty():
                own_hand = hands[0]
                for i in range(1, hands.size()):
                    opponents.append(hands[i])
    else:
        var pasur_hands: Array = s.get("hands", [])
        if not pasur_hands.is_empty():
            own_hand = pasur_hands[0]
            for i in range(1, pasur_hands.size()):
                opponents.append(pasur_hands[i])
    _draw_hand(own_hand, Vector3(0, 1.085, 1.82), 0.0)
    if opponents.size() == 1:
        _draw_back_hand(opponents[0].size(), Vector3(0, 1.085, -1.82), 0.0)
    elif opponents.size() >= 3:
        _draw_back_hand(opponents[0].size(), Vector3(0, 1.085, -1.82), 0.0)
        _draw_back_hand(opponents[1].size(), Vector3(-3.05, 1.085, 0), PI / 2.0)
        _draw_back_hand(opponents[2].size(), Vector3(3.05, 1.085, 0), PI / 2.0)
    elif opponents.size() == 2:
        _draw_back_hand(opponents[0].size(), Vector3(-2.75, 1.085, -1.2), 0.0)
        _draw_back_hand(opponents[1].size(), Vector3(2.75, 1.085, -1.2), 0.0)
    if game == "hokm":
        var trick: Array = s.get("trick_cards", [])
        for i in range(trick.size()):
            var entry: Dictionary = trick[i]
            var card: PlayingCard = entry.card
            var pos := Vector3((float(i) - float(trick.size() - 1) * 0.5) * 0.82, 1.105, -0.05)
            var angle := 0.0
            if player_count == 4:
                match int(entry.player):
                    1:
                        pos = Vector3(0.95, 1.105, 0)
                        angle = PI / 2.0
                    2:
                        pos = Vector3(0, 1.105, -0.72)
                    3:
                        pos = Vector3(-0.95, 1.105, 0)
                        angle = PI / 2.0
                    _:
                        pos = Vector3(0, 1.105, 0.72)
            _make_card(card.label(), true, pos, angle, 0.72, 1.02)
    else:
        var table_cards: Array = s.get("table", [])
        for i in range(table_cards.size()):
            var col := i % 6
            var row := int(i / 6)
            var x := (float(col) - minf(float(table_cards.size()), 6.0) * 0.5 + 0.5) * 0.62
            var z := (float(row) - 0.5) * 0.82
            _make_card(table_cards[i].label(), true, Vector3(x, 1.105, z), 0.0, 0.55, 0.78)
    if str(s.get("phase", "")) == "stock_draft":
        var stock: Array = s.get("stock", [])
        var cursor := int(s.get("stock_cursor", 0))
        if cursor + 1 < stock.size() and int(s.get("turn", 0)) == 0:
            _make_card(stock[cursor].label(), true, Vector3(-0.42, 1.13, -0.05), 0.0, 0.72, 1.02)
            _make_card(stock[cursor + 1].label(), true, Vector3(0.42, 1.13, -0.05), 0.0, 0.72, 1.02)

func _draw_hand(hand: Array, center: Vector3, angle: float) -> void:
    var count := hand.size()
    if count == 0:
        return
    var spacing := minf(0.53, 6.35 / maxf(1.0, float(count - 1)))
    for i in range(count):
        var card: PlayingCard = hand[i]
        var x := (float(i) - float(count - 1) * 0.5) * spacing
        var tilt := (float(i) - float(count - 1) * 0.5) * -0.018
        _make_card(card.label(), true, center + Vector3(x, 0, 0), angle + tilt, 0.66, 0.96)

func _draw_back_hand(count: int, center: Vector3, angle: float) -> void:
    if count <= 0:
        return
    var visible_count := mini(count, 13)
    var spacing := minf(0.34, 3.9 / maxf(1.0, float(visible_count - 1)))
    for i in range(visible_count):
        var x := (float(i) - float(visible_count - 1) * 0.5) * spacing
        _make_card("", false, center + Vector3(x, 0, 0), angle, 0.58, 0.84)

func _make_card(value: String, face_up: bool, pos: Vector3, angle: float, width: float, height: float) -> void:
    var card := Node3D.new()
    card.position = pos
    card.rotation.y = angle
    card_root.add_child(card)
    _box(card, Vector3(width, 0.035, height), Vector3.ZERO, _mat(CARD_FRONT if face_up else CARD_BACK, 0.42))
    if face_up:
        var label := Label3D.new()
        label.text = value
        label.font_size = 54
        label.pixel_size = 0.0032
        label.position = Vector3(-width * 0.34, 0.022, -height * 0.30)
        label.rotation_degrees.x = -90.0
        label.modulate = RED if ("♥" in value or "♦" in value) else INK
        card.add_child(label)
    else:
        _box(card, Vector3(width * 0.82, 0.008, height * 0.86), Vector3(0, 0.022, 0), _mat(Color("#d4bd87"), 0.55))
        _box(card, Vector3(width * 0.72, 0.008, height * 0.76), Vector3(0, 0.028, 0), _mat(CARD_BACK, 0.48))
