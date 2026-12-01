extends Node3D

const TableSceneScript = preload("res://scripts/table_scene.gd")
const ControllerScript = preload("res://scripts/game_controller.gd")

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
var game_content: VBoxContainer
var active_table: Node3D
var controller: CardGameController
var selected_discards: Array[int] = []
var status_label: Label
var result_label: Label
var active_mode: Dictionary = {}
var selected_difficulty: String = "medium"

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
    camera.position = Vector3(0.0, 8.5, 0.0)
    camera.fov = 39.0
    add_child(camera)
    camera.look_at(Vector3(0.0, 0.95, 0.0), Vector3(0.0, 0.0, -1.0))
    camera.current = true

func _create_ui() -> void:
    ui_layer = CanvasLayer.new()
    add_child(ui_layer)
    menu_root = Control.new()
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(menu_root)
    var dim := ColorRect.new()
    dim.color = Color(0.025, 0.045, 0.065, 0.94)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_root.add_child(center)
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(460, 560)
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
    spacer.custom_minimum_size.y = 10
    stack.add_child(spacer)
    var difficulty_label := Label.new()
    difficulty_label.text = "سطح هوش مصنوعی"
    difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(difficulty_label)
    var difficulty_picker := OptionButton.new()
    difficulty_picker.add_item("آسان")
    difficulty_picker.add_item("متوسط")
    difficulty_picker.add_item("حرفه‌ای")
    difficulty_picker.select(1)
    difficulty_picker.item_selected.connect(_on_difficulty_selected)
    stack.add_child(difficulty_picker)
    for mode in MODES:
        var button := Button.new()
        button.text = mode.name
        button.custom_minimum_size = Vector2(410, 64)
        button.add_theme_font_size_override("font_size", 21)
        button.pressed.connect(_start_game.bind(mode))
        stack.add_child(button)
    var note := Label.new()
    note.text = "بازی آفلاین در برابر هوش مصنوعی"
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(note)

    game_root = Control.new()
    game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_layer.add_child(game_root)
    game_root.visible = false

func _on_difficulty_selected(index: int) -> void:
    var levels := ["easy", "medium", "hard"]
    selected_difficulty = levels[clampi(index, 0, levels.size() - 1)]

func _show_menu() -> void:
    menu_root.visible = true
    game_root.visible = false

func _start_game(mode: Dictionary) -> void:
    if is_instance_valid(active_table):
        active_table.queue_free()
    active_mode = mode.duplicate(true)
    selected_discards.clear()
    active_table = TableSceneScript.new()
    add_child(active_table)
    active_table.setup(mode)
    controller = ControllerScript.new()
    add_child(controller)
    controller.state_changed.connect(_on_state_changed)
    controller.game_finished.connect(_on_game_finished)
    controller.start_game(mode, selected_difficulty)
    menu_root.visible = false
    game_root.visible = true
    _build_game_overlay()
    _refresh_game()

func _build_game_overlay() -> void:
    for child in game_root.get_children():
        child.queue_free()
    var background := ColorRect.new()
    background.color = Color(0.015, 0.025, 0.035, 0.18)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game_root.add_child(background)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 22)
    margin.add_theme_constant_override("margin_right", 22)
    margin.add_theme_constant_override("margin_top", 18)
    margin.add_theme_constant_override("margin_bottom", 18)
    game_root.add_child(margin)
    var outer := VBoxContainer.new()
    outer.add_theme_constant_override("separation", 12)
    margin.add_child(outer)
    var top := HBoxContainer.new()
    outer.add_child(top)
    var heading := Label.new()
    heading.text = str(active_mode.name)
    heading.add_theme_font_size_override("font_size", 24)
    top.add_child(heading)
    var fill := Control.new()
    fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(fill)
    var back := Button.new()
    back.text = "بازگشت به منو"
    back.pressed.connect(_return_to_menu)
    top.add_child(back)
    status_label = Label.new()
    status_label.add_theme_font_size_override("font_size", 19)
    outer.add_child(status_label)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_SHRINK_END
    scroll.custom_minimum_size.y = 175
    outer.add_child(scroll)
    game_content = VBoxContainer.new()
    game_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    game_content.add_theme_constant_override("separation", 12)
    scroll.add_child(game_content)
    result_label = Label.new()
    result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    result_label.add_theme_font_size_override("font_size", 22)
    outer.add_child(result_label)

func _on_state_changed(_new_state: Dictionary) -> void:
    _refresh_game()
    call_deferred("_run_ai_until_human")

func _refresh_game() -> void:
    if controller == null or game_content == null:
        return
    for child in game_content.get_children():
        child.queue_free()
    var s: Dictionary = controller.state
    if is_instance_valid(active_table):
        active_table.render_state(s, active_mode)
    if s.is_empty():
        return
    var phase := str(s.get("phase", ""))
    var player_count := int(s.get("player_count", int(active_mode.players)))
    if phase == "choose_trump":
        status_label.text = "پنج کارت اولیه را بررسی کن و حکم را انتخاب کن."
        _add_heading("انتخاب خال حکم")
        for suit in ["♠", "♥", "♦", "♣"]:
            _add_action_button(suit, _on_trump_selected.bind(suit))
        _show_human_hand()
    elif phase == "discard":
        status_label.text = "سه کارت را برای کنار گذاشتن انتخاب کن. کارت‌های باقی‌مانده وارد مرحله انتخاب از stock می‌شوند."
        _add_heading("کارت‌های خودت: سه کارت را انتخاب کن")
        _show_discard_hand()
        _add_action_button("تأیید کنارگذاری", _confirm_discards, selected_discards.size() != 3)
    elif phase == "ai_discard":
        status_label.text = "حریف در حال کنار گذاشتن کارت‌هاست..."
    elif phase == "stock_draft":
        if int(s.turn) == 0:
            status_label.text = "از دو کارت رو شده فقط یکی را بردار؛ کارت دیگر کنار گذاشته می‌شود."
            var cursor := int(s.stock_cursor)
            if cursor + 1 < s.stock.size():
                var first: PlayingCard = s.stock[cursor]
                var second: PlayingCard = s.stock[cursor + 1]
                _add_heading("کدام کارت را نگه می‌داری؟")
                _add_action_button("اول: " + first.label(), _on_draft_choice.bind(true))
                _add_action_button("دوم: " + second.label(), _on_draft_choice.bind(false))
        else:
            status_label.text = "حریف در حال انتخاب از دو کارت است..."
    elif phase == "play":
        if str(s.game) == "hokm":
            status_label.text = "خال حکم: %s | نوبت بازیکن %d" % [str(s.trump), int(s.current_player) + 1]
            _add_heading("دست تو")
            _show_human_hand()
            _add_heading("کارت‌های بازی‌شده در این دور")
            _show_trick_cards()
            _add_heading("تعداد دست‌های برده‌شده در مسابقه")
            _add_plain_text("%s از ۷ دست | تریک‌های این دست: %s" % [str(s.get("match_hands_won", [0, 0])), str(s.tricks)])
        else:
            status_label.text = "دور %d | نوبت بازیکن %d | امتیاز فعلی: %s" % [int(s.round_number), int(s.current_player) + 1, str(s.total_scores)]
            _add_heading("کارت‌های وسط میز")
            _show_pasur_table()
            _add_heading("دست تو")
            _show_human_hand()
    elif phase == "hand_finished":
        var last_result: Dictionary = s.get("last_hand_result", {})
        var wins: Array = s.get("match_hands_won", [0, 0])
        status_label.text = "دست %d از ۷ تمام شد." % int(s.match_hand_number)
        _add_heading("نتیجه این دست")
        _add_plain_text("تریک‌ها: %d - %d" % [int(last_result.get("team_a", 0)), int(last_result.get("team_b", 0))])
        _add_plain_text("برد دست‌ها در مسابقه: %d - %d" % [int(wins[0]), int(wins[1])])
        _add_action_button("شروع دست بعدی", _start_next_hokm_hand)
    elif phase == "finished":
        status_label.text = "مسابقه هفت‌دستی تمام شد."
        _add_heading("نتیجه نهایی حکم")
        _add_plain_text("برد دست‌ها: %s" % str(s.get("match_hands_won", [])))
        _add_plain_text("برای شروع دوباره به منو برگرد.")

func _add_heading(value: String) -> void:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", 19)
    game_content.add_child(label)

func _add_plain_text(value: String) -> void:
    var label := Label.new()
    label.text = value
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    game_content.add_child(label)

func _add_action_button(value: String, action: Callable, disabled: bool = false) -> void:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(0, 54)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.disabled = disabled
    button.pressed.connect(action)
    game_content.add_child(button)

func _show_human_hand() -> void:
    var s: Dictionary = controller.state
    var hand: Array = []
    if str(s.game) == "pasur":
        hand = s.hands[0]
    elif int(s.player_count) == 2:
        if s.has("hakem_hand"):
            hand = s.hakem_hand
        else:
            hand = s.hakem
    else:
        hand = s.hands[0]
    var phase := str(s.get("phase", ""))
    var cards_row := HFlowContainer.new()
    cards_row.add_theme_constant_override("h_separation", 5)
    cards_row.add_theme_constant_override("v_separation", 4)
    game_content.add_child(cards_row)
    for i in range(hand.size()):
        var card: PlayingCard = hand[i]
        if phase == "play":
            var button := Button.new()
            button.text = card.label()
            button.custom_minimum_size = Vector2(58, 68)
            button.add_theme_font_size_override("font_size", 17)
            button.pressed.connect(_on_hand_card_pressed.bind(i))
            cards_row.add_child(button)
        else:
            var label := Label.new()
            label.text = card.label()
            label.custom_minimum_size = Vector2(52, 36)
            label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
            cards_row.add_child(label)

func _show_discard_hand() -> void:
    var hand: Array = controller.state.hakem_hand
    var cards_row := HFlowContainer.new()
    cards_row.add_theme_constant_override("h_separation", 5)
    game_content.add_child(cards_row)
    for i in range(hand.size()):
        var selected := selected_discards.has(i)
        var prefix := "✓ " if selected else ""
        var button := Button.new()
        button.text = prefix + hand[i].label()
        button.custom_minimum_size = Vector2(58, 68)
        button.pressed.connect(_toggle_discard.bind(i))
        cards_row.add_child(button)

func _show_trick_cards() -> void:
    var cards: Array = controller.state.trick_cards
    if cards.is_empty():
        _add_plain_text("هنوز کارتی بازی نشده است.")
        return
    for entry in cards:
        _add_plain_text("بازیکن %d: %s" % [int(entry.player) + 1, entry.card.label()])

func _show_pasur_table() -> void:
    var cards: Array = controller.state.table
    var display := ""
    for card in cards:
        if not display.is_empty():
            display += "   "
        display += card.label()
    _add_plain_text(display if not display.is_empty() else "میز خالی است.")

func _toggle_discard(index: int) -> void:
    if selected_discards.has(index):
        selected_discards.erase(index)
    elif selected_discards.size() < 3:
        selected_discards.append(index)
    _refresh_game()

func _confirm_discards() -> void:
    if controller.discard_hokm_cards(selected_discards):
        selected_discards.clear()

func _on_trump_selected(suit: String) -> void:
    controller.choose_trump(suit)

func _on_draft_choice(keep_first: bool) -> void:
    controller.draft_hokm_card(keep_first)

func _on_hand_card_pressed(index: int) -> void:
    if str(controller.state.game) == "hokm":
        controller.play_hokm_card(index)
    else:
        controller.play_pasur_card(index)

func _run_ai_until_human() -> void:
    if controller == null or controller.state.is_empty():
        return
    var safety := 0
    while safety < 64:
        var s: Dictionary = controller.state
        var phase := str(s.get("phase", ""))
        var needs_ai := false
        if phase == "ai_discard":
            needs_ai = true
        elif str(s.get("game", "")) == "hokm" and phase == "stock_draft" and int(s.turn) != 0:
            needs_ai = true
        elif phase == "play":
            needs_ai = int(s.current_player) != 0
        if not needs_ai:
            break
        controller.run_ai_turn()
        safety += 1
    _refresh_game()

func _start_next_hokm_hand() -> void:
    if controller != null:
        controller.start_next_hokm_hand()

func _on_game_finished(result: Dictionary) -> void:
    if result.has("match_hands_won"):
        var winner_name := "بازیکن اول" if int(result.winner) == 0 else "بازیکن دوم"
        if int(active_mode.players) == 4:
            winner_name = "تیم اول" if int(result.winner) == 0 else "تیم دوم"
        result_label.text = "برنده مسابقه هفت‌دستی: %s | نتیجه: %s" % [winner_name, str(result.match_hands_won)]
    elif result.has("team_scores"):
        result_label.text = "امتیاز تیم‌ها: %s" % str(result.team_scores)
    elif result.has("team_a"):
        result_label.text = "نتیجه حکم: تیم اول %d - تیم دوم %d" % [int(result.team_a), int(result.team_b)]
    else:
        result_label.text = "نتیجه: %s" % str(result)
    _refresh_game()

func _return_to_menu() -> void:
    if is_instance_valid(active_table):
        active_table.queue_free()
    if is_instance_valid(controller):
        controller.queue_free()
    active_table = null
    controller = null
    _show_menu()
