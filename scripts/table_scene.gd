class_name TableScene
extends Node3D

const FELT := Color("#176247")
const WOOD := Color("#4b2d1d")
const GOLD := Color("#c49a52")

func setup(mode: Dictionary) -> void:
    _create_floor()
    _create_table()
    _create_seats_and_players(int(mode.players))
    _create_demo_cards(int(mode.players), str(mode.game))

func _mat(color: Color, roughness: float = 0.72, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, bevel: float = 0.0) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh_instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh_instance.mesh = mesh
    mesh_instance.position = pos
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)
    return mesh_instance

func _create_floor() -> void:
    var floor := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(34.0, 34.0)
    floor.mesh = plane
    floor.position.y = -0.12
    floor.material_override = _mat(Color("#17212a"), 0.9)
    add_child(floor)

func _create_table() -> void:
    var wood := _mat(WOOD, 0.32)
    var felt := _mat(FELT, 0.95)
    var trim := _mat(GOLD, 0.28, 0.55)

    _box(self, Vector3(7.5, 0.34, 4.8), Vector3(0, 0.82, 0), wood)
    _box(self, Vector3(7.12, 0.045, 4.42), Vector3(0, 1.012, 0), felt)
    _box(self, Vector3(7.58, 0.07, 4.88), Vector3(0, 0.99, 0), trim)

    for x in [-3.0, 3.0]:
        for z in [-1.7, 1.7]:
            _box(self, Vector3(0.28, 1.55, 0.28), Vector3(x, 0.0, z), wood)

    _cylinder(self, 0.12, 0.035, Vector3(0, 1.045, 0), trim)

func _create_seats_and_players(player_count: int) -> void:
    var positions: Array[Vector3] = [
        Vector3(0, 0, 3.25),
        Vector3(4.05, 0, 0),
        Vector3(0, 0, -3.25),
        Vector3(-4.05, 0, 0)
    ]
    var seat_mat := _mat(Color("#302a29"), 0.65)
    var chair_back := _mat(Color("#584033"), 0.58)

    for i in range(player_count):
        var p: Vector3 = positions[i]
        var seat := Node3D.new()
        seat.position = p
        add_child(seat)
        _cylinder(seat, 0.62, 0.18, Vector3(0, 0.42, 0), seat_mat)
        _box(seat, Vector3(1.05, 1.0, 0.18), Vector3(0, 0.95, -0.48), chair_back)
        _create_avatar(seat, i)

func _create_avatar(parent: Node3D, index: int) -> void:
    var female := index % 2 == 0
    var clothing_colors := [Color("#8b526f"), Color("#355c80"), Color("#9b7045"), Color("#426b59")]
    var skin := _mat(Color("#c98f70"), 0.85)
    var clothes := _mat(clothing_colors[index], 0.82)
    var hair := _mat(Color("#30231f") if female else Color("#211d1b"), 0.9)
    var arm_mat := clothes

    _cylinder(parent, 0.39, 0.92, Vector3(0, 1.16, -0.03), clothes)
    _sphere(parent, 0.31, Vector3(0, 1.88, -0.03), skin)
    _sphere(parent, 0.32, Vector3(0, 2.06, -0.09), hair)
    _cylinder(parent, 0.105, 0.78, Vector3(-0.43, 1.25, 0.12), arm_mat)
    _cylinder(parent, 0.105, 0.78, Vector3(0.43, 1.25, 0.12), arm_mat)

    var marker := Label3D.new()
    marker.text = "بازیکن %d" % (index + 1)
    marker.font_size = 32
    marker.position = Vector3(0, 2.42, 0)
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.modulate = Color("#f5e7c9")
    parent.add_child(marker)

func _create_demo_cards(player_count: int, game: String) -> void:
    var back := _mat(Color("#263c5a"), 0.38)
    var white := _mat(Color("#f4efe4"), 0.48)
    var red := Color("#b43b42")
    var black := Color("#20252c")
    var ranks := ["A", "7", "K", "4", "Q"]
    var suits := ["♠", "♥", "♦", "♣", "♥"]

    for i in range(player_count):
        for j in range(5):
            var card := Node3D.new()
            var angle := 0.0
            var card_pos := Vector3((j - 2) * 0.48, 1.075, 2.05)
            if i == 1:
                card_pos = Vector3(2.85, 1.075, (j - 2) * 0.48)
                angle = PI / 2.0
            elif i == 2:
                card_pos = Vector3((2 - j) * 0.48, 1.075, -2.05)
                angle = PI
            elif i == 3:
                card_pos = Vector3(-2.85, 1.075, (2 - j) * 0.48)
                angle = -PI / 2.0
            card.position = card_pos
            card.rotation.y = angle
            add_child(card)

            var card_material: Material = white if i == 0 else back
            _box(card, Vector3(0.43, 0.035, 0.66), Vector3.ZERO, card_material)
            if i == 0:
                var label := Label3D.new()
                label.text = ranks[j] + "\n" + suits[j]
                label.font_size = 48
                label.position = Vector3(-0.14, 0.025, -0.2)
                label.rotation_degrees.x = -90
                label.pixel_size = 0.0018
                label.modulate = red if suits[j] in ["♥", "♦"] else black
                card.add_child(label)

    var center_label := Label3D.new()
    center_label.text = "ONLY WOLF CARD GAME 3D"
    center_label.font_size = 42
    center_label.position = Vector3(0, 1.07, -0.15)
    center_label.rotation_degrees.x = -90
    center_label.pixel_size = 0.002
    center_label.modulate = Color("#e6d5aa")
    add_child(center_label)
