class_name CardView3D
extends Node3D

signal selected(card_index: int)

var card_index: int = -1
var face_text: String = ""
var face_up: bool = true
var selectable: bool = true
var card_size := Vector2(0.72, 1.05)

func setup(index: int, text_value: String, is_face_up: bool = true) -> void:
    card_index = index
    face_text = text_value
    face_up = is_face_up
    _build()

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.48
    return mat

func _build() -> void:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(card_size.x, 0.055, card_size.y)
    body.mesh = mesh
    body.material_override = _material(Color("#f4efe4") if face_up else Color("#263c5a"))
    add_child(body)

    var area := Area3D.new()
    area.input_ray_pickable = true
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(card_size.x, 0.2, card_size.y)
    collision.shape = shape
    area.add_child(collision)
    add_child(area)
    area.input_event.connect(_on_input_event)

    if face_up:
        var label := Label3D.new()
        label.text = face_text
        label.font_size = 42
        label.pixel_size = 0.003
        label.position = Vector3(-0.25, 0.04, -0.34)
        label.rotation_degrees.x = -90.0
        label.modulate = Color("#a52f3b") if ("♥" in face_text or "♦" in face_text) else Color("#20252c")
        add_child(label)

func _on_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
    if not selectable:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        selected.emit(card_index)
