extends Node3D

const TableSceneScript = preload("res://scripts/table_scene.gd")

const MODES := [
    {"name":"حکم دونفره", "game":"hokm", "players":2},
    {"name":"حکم چهارنفره", "game":"hokm", "players":4},
    {"name":"چهاربرگ دونفره", "game":"pasur", "players":2},
    {"name":"چهاربرگ چهارنفره", "game":"pasur", "players":4}
]

var camera: Camera3D
var ui_layer: CanvasLayer
var menu_root: Control
var game_root: Control
var status_label: Label
var active_table: Node3D

func _ready() -> void:
    _create_world()
    _create_camera()
    _create_ui()
    _show_menu()

func _create_world() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#18232e")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#b7c5d4")
    environment.ambient_light_energy = 0.65
    world_env.environment = environment
    add_child(world_env)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    key_light.light_energy = 1.25
    key_light.shadow_enabled = true
    add_child(key_light)

func _create_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0.0, 8.6, 10.8)
    camera.fov = 43.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)
    camera.current = true

func _create_ui() -> void:
    ui_layer = CanvasLayer.new()
    add_child(ui_layer)

    menu_root = Control.new()
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(menu_root)

    var dim := ColorRect.new()
    dim.color = Color(0.025, 0.045, 0.065, 0.92)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(460, 540)
    center.add_child(panel)

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 14)
    panel.add_child(stack)

    var title := Label.new()
    title.text = "ONLY WOLF CARD GAME 3D"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 27)
    stack.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "بازی‌خانه سه‌بعدی حکم و چهاربرگ"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 18)
    stack.add_child(subtitle)

    var spacer := Control.new()
    spacer.custom_minimum_size.y = 12
    stack.add_child(spacer)

    for mode in MODES:
        var button := Button.new()
        button.text = mode.name
        button.custom_minimum_size = Vector2(410, 64)
        button.add_theme_font_size_override("font_size", 21)
        button.pressed.connect(_start_game.bind(mode))
        stack.add_child(button)

    var note := Label.new()
    note.text = "نسخه آزمایشی محیط سه‌بعدی"
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_color_override("font_color", Color("#b7c5d4"))
    stack.add_child(note)

    game_root = Control.new()
    game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(game_root)
    game_root.visible = false

func _show_menu() -> void:
    menu_root.visible = true
    game_root.visible = false

func _start_game(mode: Dictionary) -> void:
    if is_instance_valid(active_table):
        active_table.queue_free()

    var table := TableSceneScript.new()
    active_table = table
    add_child(table)
    table.setup(mode)

    menu_root.visible = false
    game_root.visible = true
    _build_game_overlay(mode)

func _build_game_overlay(mode: Dictionary) -> void:
    for child in game_root.get_children():
        child.queue_free()

    var top_bar := HBoxContainer.new()
    top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top_bar.offset_left = 18
    top_bar.offset_top = 18
    top_bar.offset_right = -18
    top_bar.offset_bottom = 72
    game_root.add_child(top_bar)

    var mode_label := Label.new()
    mode_label.text = mode.name + "  |  میز آزمایشی"
    mode_label.add_theme_font_size_override("font_size", 22)
    top_bar.add_child(mode_label)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_bar.add_child(spacer)

    var back_button := Button.new()
    back_button.text = "بازگشت به منو"
    back_button.custom_minimum_size = Vector2(160, 48)
    back_button.pressed.connect(_return_to_menu)
    top_bar.add_child(back_button)

    var hint := Label.new()
    hint.text = "چیدمان سه‌بعدی اولیه؛ منطق نوبت و قوانین در مرحله بعد به رابط بازی متصل می‌شود."
    hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    hint.offset_left = 20
    hint.offset_top = -54
    hint.offset_right = -20
    hint.offset_bottom = -18
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint.add_theme_color_override("font_color", Color.WHITE)
    game_root.add_child(hint)

func _return_to_menu() -> void:
    if is_instance_valid(active_table):
        active_table.queue_free()
    active_table = null
    _show_menu()
