extends Control

const MODES = [
    {"name":"حکم دونفره", "game":"hokm", "players":2},
    {"name":"حکم چهارنفره", "game":"hokm", "players":4},
    {"name":"چهاربرگ دونفره", "game":"pasur", "players":2},
    {"name":"چهاربرگ چهارنفره", "game":"pasur", "players":4}
]

var status_label: Label

func _ready() -> void:
    _build_menu()

func _build_menu() -> void:
    var bg := ColorRect.new()
    bg.color = Color("#101923")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var panel := VBoxContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.position = Vector2(-220, -260)
    panel.size = Vector2(440, 520)
    panel.add_theme_constant_override("separation", 18)
    add_child(panel)

    var title := Label.new()
    title.text = "ONLY CARD GAMES"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    panel.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "بازی‌خانه سه‌بعدی حکم و چهاربرگ"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(subtitle)

    for mode in MODES:
        var button := Button.new()
        button.text = mode.name
        button.custom_minimum_size = Vector2(420, 62)
        button.add_theme_font_size_override("font_size", 21)
        button.pressed.connect(_select_mode.bind(mode))
        panel.add_child(button)

    status_label = Label.new()
    status_label.text = "نسخه نمونه: منوی چهار حالت و موتور قوانین اولیه"
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    panel.add_child(status_label)

func _select_mode(mode: Dictionary) -> void:
    status_label.text = "%s انتخاب شد | بازیکنان: %d" % [mode.name, mode.players]
    print("Selected mode: ", mode)
    # Next milestone: 3D table scene, character seating, card animations and turn UI.
