extends Node2D

const OnlineClientScript = preload("res://scripts/online_client.gd")

var online: OnlineGameClient
var ui: Control
var page: String = "menu"
var player_name: String = "Wolf"
var room_code: String = ""
var player_count: int = 4
var snapshot: Dictionary = {}
var chat_messages: Array[String] = []
var notice: String = ""
var name_input: LineEdit
var count_picker: OptionButton
var join_code_input: LineEdit
var room_info_label: Label
var content: VBoxContainer
var notice_label: Label
var league_catalog: Array = []
var league_mode: int = 4
var selected_league_id: int = 1
var public_room_rows: Array = []
var leaderboard_rows: Array = []
var draw_status: Dictionary = {}
var profile_data: Dictionary = {}

const BG := Color("#0b1715")
const PANEL := Color("#142723")
const PANEL_LIGHT := Color("#1d3931")
const GREEN := Color("#176b4c")
const GOLD := Color("#d9b66e")
const TEXT := Color("#f5f1e7")
const MUTED := Color("#a8b9ae")
const RED := Color("#d96b72")

func _ready() -> void:
    online = OnlineClientScript.new()
    add_child(online)
    online.room_created.connect(_on_room_created)
    online.ticket_received.connect(_on_ticket_received)
    online.server_message.connect(_on_server_message)
    online.connection_changed.connect(_on_connection_changed)
    online.request_failed.connect(_on_request_failed)
    online.leagues_received.connect(_on_leagues_received)
    online.public_rooms_received.connect(_on_public_rooms_received)
    online.leaderboard_received.connect(_on_leaderboard_received)
    online.draw_status_received.connect(_on_draw_status_received)
    online.profile_received.connect(_on_profile_received)
    _build_shell()
    _show_menu()

func _build_shell() -> void:
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(ui)
    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.add_child(background)
    var top_glow := ColorRect.new()
    top_glow.color = Color("#10251f")
    top_glow.anchor_right = 1.0
    top_glow.offset_bottom = 8
    top_glow.custom_minimum_size.y = 8
    ui.add_child(top_glow)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 24)
    margin.add_theme_constant_override("margin_right", 24)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    ui.add_child(margin)
    content = VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)
    margin.add_child(content)

func _panel_style(color: Color = PANEL, border_color: Color = Color("#315449")) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border_color
    style.set_border_width_all(1)
    style.set_corner_radius_all(18)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    return style

func _button(parent: Node, label: String, action: Callable, accent: bool = false) -> Button:
    var b := Button.new()
    b.text = label
    b.custom_minimum_size = Vector2(0, 54)
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size", 19)
    b.add_theme_color_override("font_color", TEXT)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    var normal := _panel_style(GREEN if accent else PANEL_LIGHT, GOLD if accent else Color("#315449"))
    normal.set_corner_radius_all(14)
    b.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color("#25815d") if accent else Color("#29483e")
    b.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = Color("#12543c") if accent else Color("#10231f")
    b.add_theme_stylebox_override("pressed", pressed)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _label(parent: Node, value: String, size: int = 18, color: Color = TEXT, centered: bool = false) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    if centered:
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(l)
    return l

func _clear_page() -> void:
    for child in content.get_children():
        child.queue_free()
    notice_label = null

func _header(title_text: String, back_action: Callable = Callable()) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    content.add_child(row)
    _label(row, title_text, 25, GOLD)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)
    if back_action.is_valid():
        var back := Button.new()
        back.text = "بازگشت"
        back.custom_minimum_size = Vector2(100, 44)
        back.pressed.connect(back_action)
        row.add_child(back)

func _show_menu() -> void:
    if page != "menu" and online != null:
        online.close_connection()
    page = "menu"
    snapshot.clear()
    _clear_page()
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(spacer)
    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(520, 0)
    card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    card.add_theme_stylebox_override("panel", _panel_style())
    content.add_child(card)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 14)
    card.add_child(stack)
    _label(stack, "ONLY WOLF", 16, GOLD, true)
    _label(stack, "حکم آنلاین", 36, TEXT, true)
    _label(stack, "یک میز، چهار بازیکن، یک برنده", 16, MUTED, true)
    var line := HSeparator.new()
    stack.add_child(line)
    _label(stack, "نام بازیکن", 15, MUTED)
    name_input = LineEdit.new()
    name_input.text = player_name
    name_input.placeholder_text = "نام نمایشی"
    name_input.custom_minimum_size.y = 48
    stack.add_child(name_input)
    _label(stack, "تعداد بازیکنان", 15, MUTED)
    count_picker = OptionButton.new()
    count_picker.add_item("۴ نفره")
    count_picker.add_item("۲ نفره")
    count_picker.custom_minimum_size.y = 46
    count_picker.select(0 if player_count == 4 else 1)
    count_picker.item_selected.connect(func(index: int): player_count = 4 if index == 0 else 2)
    stack.add_child(count_picker)
    _button(stack, "مشاهده لیگ‌ها", _open_leagues, true)
    _button(stack, "ساخت اتاق خصوصی در آماتور", _create_room)
    _button(stack, "ساخت اتاق عمومی در آماتور", _create_public_room)
    _button(stack, "اتاق‌های عمومی آماتور", _open_public_rooms)
    _button(stack, "جدول امتیازات", _open_leaderboard)
    _button(stack, "وضعیت قرعه‌کشی ماهانه", _open_draw_status)
    _button(stack, "پروفایل بازیکن", _open_profile)
    _label(stack, "یا ورود به اتاق با کد", 15, MUTED, true)
    join_code_input = LineEdit.new()
    join_code_input.placeholder_text = "کد ۶ رقمی اتاق"
    join_code_input.max_length = 6
    join_code_input.custom_minimum_size.y = 48
    join_code_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
    stack.add_child(join_code_input)
    _button(stack, "ورود به اتاق", _join_room)
    if not notice.is_empty():
        _label(stack, notice, 14, RED, true)
    var footer := Control.new()
    footer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(footer)

func _create_room() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    online.create_room(player_count, "private", player_name)
    notice = "در حال ساخت اتاق و اتصال به سرور..."

func _create_public_room() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    online.create_room(player_count, "public", player_name, 1)
    notice = "در حال ساخت اتاق عمومی آماتور..."

func _join_room() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    room_code = join_code_input.text.strip_edges().to_upper()
    if room_code.length() != 6:
        notice = "کد اتاق باید ۶ کاراکتر باشد."
        _show_menu()
        return
    online.join_room(room_code, player_name)
    notice = "در حال ورود به اتاق..."

func _on_room_created(data: Dictionary) -> void:
    room_code = str(data.get("roomCode", ""))
    notice = "اتاق ساخته شد. کد را برای دوستانت بفرست."
    _show_lobby()

func _on_ticket_received(data: Dictionary) -> void:
    room_code = str(data.get("roomCode", room_code))
    _show_lobby()

func _on_connection_changed(connected: bool) -> void:
    notice = "اتصال برقرار شد." if connected else "اتصال قطع شد؛ برای اتصال مجدد تلاش کن."
    if page == "lobby":
        _render_lobby()
    elif page == "game":
        _render_game()

func _on_request_failed(message: String) -> void:
    notice = message
    if page == "menu":
        _show_menu()
    elif page == "lobby":
        _render_lobby()
    elif page == "leagues":
        _render_leagues()
    elif page == "public_rooms":
        _render_public_rooms()
    elif page == "leaderboard":
        _render_leaderboard()
    elif page == "draw_status":
        _render_draw_status()
    elif page == "profile":
        _render_profile()
    else:
        _show_menu()

func _on_server_message(data: Dictionary) -> void:
    var kind := str(data.get("type", ""))
    if kind == "chat":
        chat_messages.append("%s: %s" % [str(data.get("displayName", "بازیکن")), str(data.get("text", ""))])
        if chat_messages.size() > 30:
            chat_messages.pop_front()
        if page == "lobby":
            _render_lobby()
    if kind == "snapshot":
        snapshot = data
        room_code = str(data.get("room", {}).get("code", room_code))
        var game = data.get("game")
        if game is Dictionary and not game.is_empty():
            page = "game"
            _render_game()
        else:
            page = "lobby"
            _render_lobby()
    elif kind == "game_finished":
        page = "game"
        _render_game()
    elif kind == "error":
        notice = str(data.get("message", "خطا"))
        if page == "game":
            _render_game()
        else:
            _render_lobby()

func _open_leagues() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    league_mode = player_count
    page = "loading_leagues"
    notice = "در حال دریافت لیگ‌ها..."
    _clear_page()
    _header("لیگ‌ها", _show_menu)
    _label(content, notice, 18, GOLD, true)
    online.get_leagues(league_mode)


func _open_public_rooms() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    league_mode = player_count
    selected_league_id = 1
    page = "loading_rooms"
    _clear_page()
    _header("اتاق‌های عمومی آماتور", _show_menu)
    _label(content, "در حال دریافت اتاق‌های منتظر...", 17, GOLD, true)
    online.get_public_rooms(league_mode, selected_league_id)

func _on_public_rooms_received(data: Dictionary) -> void:
    public_room_rows = data.get("rooms", [])
    page = "public_rooms"
    _render_public_rooms()

func _render_public_rooms() -> void:
    page = "public_rooms"
    _clear_page()
    _header("اتاق‌های عمومی آماتور", _show_menu)
    _label(content, "حالت: %s  •  حداکثر ۵ اتاق عمومی" % ("دونفره" if league_mode == 2 else "چهارنفره"), 14, MUTED, true)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    if public_room_rows.is_empty():
        _label(list, "فعلاً اتاق عمومی بازی‌باز وجود ندارد.", 18, MUTED, true)
    for room in public_room_rows:
        var panel := PanelContainer.new()
        panel.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT))
        list.add_child(panel)
        var row := HBoxContainer.new()
        panel.add_child(row)
        var code := str(room.get("roomCode", ""))
        _label(row, "اتاق %s  |  %d از %d بازیکن" % [code, int(room.get("playerCount", 0)), league_mode], 16, GOLD)
        var spacer := Control.new()
        spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(spacer)
        var join := Button.new()
        join.text = "ورود"
        join.pressed.connect(Callable(self, "_join_public_room").bind(code))
        row.add_child(join)
    _button(content, "به‌روزرسانی فهرست", _open_public_rooms)

func _join_public_room(code: String) -> void:
    online.join_room(code, player_name)
    notice = "در حال ورود به اتاق عمومی..."

func _open_leaderboard() -> void:
    player_name = name_input.text.strip_edges()
    if player_name.is_empty():
        player_name = "Wolf"
    league_mode = player_count
    selected_league_id = 1
    page = "loading_leaderboard"
    _clear_page()
    _header("جدول امتیازات", _show_menu)
    _label(content, "در حال دریافت رتبه‌بندی...", 17, GOLD, true)
    online.get_leaderboard(league_mode, selected_league_id)

func _on_leaderboard_received(data: Dictionary) -> void:
    leaderboard_rows = data.get("leaderboard", [])
    page = "leaderboard"
    _render_leaderboard()

func _render_leaderboard() -> void:
    page = "leaderboard"
    _clear_page()
    _header("جدول امتیازات آماتور", _show_menu)
    _label(content, "امتیاز هر برد: ۳ | باخت: بدون کسر امتیاز", 14, MUTED, true)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    if leaderboard_rows.is_empty():
        _label(list, "هنوز مسابقه ثبت‌شده‌ای وجود ندارد.", 17, MUTED, true)
    for i in range(leaderboard_rows.size()):
        var p: Dictionary = leaderboard_rows[i]
        _label(list, "%d. %s   |   %s امتیاز   |   %s برد از %s بازی" % [i + 1, str(p.get("displayName", "Player")), str(p.get("points", 0)), str(p.get("wins", 0)), str(p.get("matches", 0))], 16, GOLD if i < 3 else TEXT)

func _open_draw_status() -> void:
    page = "loading_draw"
    _clear_page()
    _header("قرعه‌کشی ماهانه", _show_menu)
    _label(content, "در حال بررسی تعداد واجدان شرایط...", 17, GOLD, true)
    online.get_draw_status()

func _on_draw_status_received(data: Dictionary) -> void:
    draw_status = data
    page = "draw_status"
    _render_draw_status()

func _render_draw_status() -> void:
    page = "draw_status"
    _clear_page()
    _header("قرعه‌کشی ماهانه", _show_menu)
    var count := int(draw_status.get("eligibleCount", 0))
    var remaining := int(draw_status.get("remaining", maxi(0, 70 - count)))
    _label(content, "%d از ۷۰ بازیکن واجد شرایط" % count, 25, GOLD, true)
    _label(content, "برای رسیدن به حدنصاب، %d بازیکن یکتای دیگر لازم است." % remaining, 16, MUTED, true)
    var state_text := "آماده بررسی قانونی، اما اجرای قرعه‌کشی غیرفعال است." if bool(draw_status.get("drawAllowed", false)) else "هنوز حدنصاب ۷۰ بازیکن یکتا تکمیل نشده است."
    _label(content, state_text, 16, TEXT, true)
    _label(content, "ماه آخرین بررسی: %s" % str(draw_status.get("month", "هنوز شروع نشده")), 13, MUTED, true)
    _label(content, "لیگ آماتور در قرعه‌کشی شرکت ندارد. باخت باعث کسر پول یا امتیاز نمی‌شود.", 13, MUTED, true)
    _button(content, "به‌روزرسانی وضعیت", _open_draw_status)

func _open_profile() -> void:
    page = "loading_profile"
    _clear_page()
    _header("پروفایل بازیکن", _show_menu)
    _label(content, "در حال دریافت پروفایل...", 17, GOLD, true)
    online.get_profile()

func _on_profile_received(data: Dictionary) -> void:
    profile_data = data
    page = "profile"
    _render_profile()

func _render_profile() -> void:
    page = "profile"
    _clear_page()
    _header("پروفایل بازیکن", _show_menu)
    if not bool(profile_data.get("ok", false)):
        _label(content, str(profile_data.get("error", "پروفایل هنوز ساخته نشده است. برای ساخت پروفایل وارد یک اتاق شوید.")), 16, MUTED, true)
        return
    var p: Dictionary = profile_data.get("profile", {})
    _label(content, str(p.get("displayName", "Player")), 24, GOLD, true)
    var stats: Array = profile_data.get("stats", [])
    if stats.is_empty():
        _label(content, "هنوز مسابقه‌ای ثبت نشده است.", 16, MUTED, true)
    for s in stats:
        _label(content, "%s نفره | لیگ %s | %s امتیاز | %s برد | %s باخت" % [str(s.get("mode", "")), str(s.get("leagueId", "")), str(s.get("points", 0)), str(s.get("wins", 0)), str(s.get("losses", 0))], 16, TEXT)

func _on_leagues_received(data: Dictionary) -> void:
    league_catalog = data.get("leagues", [])
    page = "leagues"
    _render_leagues()

func _render_leagues() -> void:
    page = "leagues"
    _clear_page()
    _header("لیگ‌های %s" % ("دونفره" if league_mode == 2 else "چهارنفره"), _show_menu)
    _label(content, "آماتور رایگان است. لیگ‌های ۲ تا ۸ فقط کارمزد ثابت دسترسی دارند؛ پرداخت هنوز فعال نشده است. مسابقه‌ها کاملاً امتیازی هستند.", 14, MUTED, true)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 10)
    scroll.add_child(list)
    for league in league_catalog:
        var league_id := int(league.get("id", 0))
        var panel := PanelContainer.new()
        panel.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, GOLD if league_id == 1 else Color("#315449")))
        list.add_child(panel)
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        panel.add_child(row)
        var details := VBoxContainer.new()
        details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(details)
        _label(details, "%d. %s" % [league_id, str(league.get("name", "League"))], 18, GOLD)
        var access_text := "رایگان" if str(league.get("access", "")) == "free" else "کارمزد ثابت دسترسی | پرداخت غیرفعال"
        _label(details, "%s  •  ۵ جایگاه اتاق" % access_text, 13, MUTED)
        var enter := Button.new()
        enter.custom_minimum_size = Vector2(190, 48)
        if league_id == 1:
            enter.text = "ورود به آماتور"
            enter.pressed.connect(Callable(self, "_enter_league").bind(league_id))
        else:
            enter.text = "فعلاً قفل است"
            enter.disabled = true
        row.add_child(enter)

func _enter_league(league_id: int) -> void:
    if league_id != 1:
        notice = "دسترسی پولی تا زمان فعال‌شدن درگاه و تأییدهای لازم غیرفعال است."
        _render_leagues()
        return
    online.create_room(player_count, "private", player_name, league_id)
    notice = "در حال ساخت اتاق آماتور..."

func _show_lobby() -> void:
    page = "lobby"
    _render_lobby()

func _render_lobby() -> void:
    page = "lobby"
    _clear_page()
    _header("اتاق حکم", _show_menu)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _panel_style())
    content.add_child(panel)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 12)
    panel.add_child(stack)
    _label(stack, "کد اتاق", 16, MUTED, true)
    var code := _label(stack, room_code if not room_code.is_empty() else "در انتظار اتصال...", 32, GOLD, true)
    code.mouse_filter = Control.MOUSE_FILTER_STOP
    code.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed:
            DisplayServer.clipboard_set(room_code)
            notice = "کد اتاق کپی شد."
            _render_lobby()
    )
    var room: Dictionary = snapshot.get("room", {})
    var self_data: Dictionary = snapshot.get("self", {})
    var members: Array = snapshot.get("players", [])
    var seats := int(room.get("maxPlayers", player_count))
    _label(stack, "بازیکنان %d از %d" % [members.size(), seats], 17, TEXT, true)
    for seat_index in range(seats):
        var found := false
        for member in members:
            if int(member.get("seat", -1)) == seat_index:
                var state_text := "متصل" if bool(member.get("connected", false)) else "در انتظار اتصال"
                _label(stack, "صندلی %d  |  %s  |  %s" % [seat_index + 1, str(member.get("displayName", "بازیکن")), state_text], 16, TEXT)
                found = true
                break
        if not found:
            _label(stack, "صندلی %d  |  خالی" % (seat_index + 1), 16, MUTED)
    if int(self_data.get("seat", -1)) == 0:
        _button(stack, "شروع بازی", func(): online.start_game(), true)
    else:
        _label(stack, "منتظر شروع بازی توسط سازنده اتاق بمان.", 15, MUTED, true)
    _chat_panel(stack, str(room.get("status", "waiting")) != "playing")
    if not notice.is_empty():
        _label(stack, notice, 14, GOLD, true)

func _chat_panel(parent: Node, enabled: bool) -> void:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT))
    parent.add_child(panel)
    var stack := VBoxContainer.new()
    panel.add_child(stack)
    _label(stack, "گفت‌وگوی اتاق", 15, GOLD)
    for line in chat_messages.slice(maxi(0, chat_messages.size() - 4), chat_messages.size()):
        _label(stack, line, 13, MUTED)
    var row := HBoxContainer.new()
    stack.add_child(row)
    var input := LineEdit.new()
    input.placeholder_text = "پیام..."
    input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    input.editable = enabled
    row.add_child(input)
    var send := Button.new()
    send.text = "ارسال"
    send.disabled = not enabled
    send.pressed.connect(func():
        online.send_chat(input.text)
        input.clear()
    )
    row.add_child(send)

func _render_game() -> void:
    page = "game"
    _clear_page()
    var room: Dictionary = snapshot.get("room", {})
    var me: Dictionary = snapshot.get("self", {})
    var game: Dictionary = snapshot.get("game", {})
    var my_seat := int(me.get("seat", -1))
    _header("حکم آنلاین  •  اتاق %s" % room_code, _show_menu)
    var players_row := HBoxContainer.new()
    players_row.add_theme_constant_override("separation", 8)
    content.add_child(players_row)
    var members: Array = snapshot.get("players", [])
    for member in members:
        var seat := int(member.get("seat", -1))
        var active := seat == int(game.get("currentPlayer", -2))
        var player_panel := PanelContainer.new()
        player_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        player_panel.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, GOLD if active else Color("#315449")))
        players_row.add_child(player_panel)
        var label := "%s\n%d کارت" % [str(member.get("displayName", "بازیکن")), int(game.get("handCounts", [])[seat]) if seat < game.get("handCounts", []).size() else 0]
        _label(player_panel, label, 14, GOLD if active else TEXT, true)
    var table := PanelContainer.new()
    table.size_flags_vertical = Control.SIZE_EXPAND_FILL
    table.custom_minimum_size.y = 210
    table.add_theme_stylebox_override("panel", _panel_style(Color("#12563f"), Color("#c7a65f")))
    content.add_child(table)
    var table_stack := VBoxContainer.new()
    table_stack.alignment = BoxContainer.ALIGNMENT_CENTER
    table_stack.add_theme_constant_override("separation", 12)
    table.add_child(table_stack)
    var phase := str(game.get("phase", ""))
    var trump := str(game.get("trump", ""))
    var trump_text := "بدون حکم"
    if not trump.is_empty():
        trump_text = _suit_label(trump)
    _label(table_stack, "دست شماره %s  |  امتیاز دست‌ها: %s-%s  |  حکم: %s" % [str(game.get("handNumber", 1)), str(game.get("matchScore", [0, 0])[0]), str(game.get("matchScore", [0, 0])[1]), trump_text], 17, GOLD, true)
    var trick_row := HBoxContainer.new()
    trick_row.alignment = BoxContainer.ALIGNMENT_CENTER
    trick_row.add_theme_constant_override("separation", 14)
    table_stack.add_child(trick_row)
    var trick: Array = game.get("trick", [])
    if trick.is_empty():
        _label(trick_row, "کارت‌های این دور اینجا نمایش داده می‌شوند", 15, MUTED, true)
    else:
        for entry in trick:
            var card: Dictionary = entry.get("card", {})
            _card_face(trick_row, card, 72, 98, false)
    if phase == "choose_trump" and my_seat == int(game.get("hakemSeat", -1)):
        _label(table_stack, "تو حاکمی؛ خال حکم را انتخاب کن.", 16, TEXT, true)
        var suits := HBoxContainer.new()
        suits.alignment = BoxContainer.ALIGNMENT_CENTER
        table_stack.add_child(suits)
        for suit in ["S", "H", "D", "C"]:
            _button(suits, _suit_label(suit), func(): online.choose_trump(suit), suit == "S")
    elif phase == "choose_trump":
        _label(table_stack, "منتظر انتخاب خال توسط حاکم...", 16, MUTED, true)
    elif phase == "hand_finished":
        var hand_winner := int(game.get("handWinner", -1))
        _label(table_stack, "این دست مساوی شد." if hand_winner < 0 else ("این دست تمام شد؛ برنده: %s" % ("تیم اول" if hand_winner == 0 else "تیم دوم")), 20, GOLD, true)
        if my_seat == 0:
            _button(table_stack, "شروع دست بعدی", func(): online.next_hand(), true)
        else:
            _label(table_stack, "منتظر شروع دست بعدی توسط سازنده اتاق...", 15, MUTED, true)
    elif phase == "finished":
        var winner := int(game.get("winner", -1))
        _label(table_stack, "مسابقه تمام شد؛ برنده: %s" % ("تیم اول" if winner == 0 else "تیم دوم"), 23, GOLD, true)
        _chat_panel(table_stack, true)
    else:
        _label(table_stack, "نوبت بازیکن %d" % (int(game.get("currentPlayer", -1)) + 1), 16, TEXT, true)
    var hand_panel := PanelContainer.new()
    hand_panel.add_theme_stylebox_override("panel", _panel_style())
    content.add_child(hand_panel)
    var hand_stack := VBoxContainer.new()
    hand_stack.add_theme_constant_override("separation", 8)
    hand_panel.add_child(hand_stack)
    _label(hand_stack, "کارت‌های تو", 16, GOLD, true)
    var hand_row := HFlowContainer.new()
    hand_row.alignment = FlowContainer.ALIGNMENT_CENTER
    hand_row.add_theme_constant_override("h_separation", 5)
    hand_row.add_theme_constant_override("v_separation", 5)
    hand_stack.add_child(hand_row)
    var hand: Array = game.get("hand", [])
    var can_play := phase == "play" and int(game.get("currentPlayer", -1)) == my_seat
    for card in hand:
        _card_face(hand_row, card, 54, 74, can_play, func(): online.play_card(int(card.get("rank", 0)), str(card.get("suit", ""))))
    if phase == "finished":
        _button(hand_stack, "بازگشت به منو", _show_menu)
    if str(room.get("status", "")) != "playing":
        _chat_panel(hand_stack, true)
    if not notice.is_empty():
        _label(hand_stack, notice, 13, RED, true)

func _card_face(parent: Node, card: Dictionary, width: float, height: float, clickable: bool, action: Callable = Callable()) -> void:
    var button := Button.new()
    button.custom_minimum_size = Vector2(width, height)
    button.disabled = not clickable
    button.text = _card_label(card)
    button.add_theme_font_size_override("font_size", 19)
    var is_red := str(card.get("suit", "")) in ["H", "D"]
    button.add_theme_color_override("font_color", Color("#a72d42") if is_red else Color("#18231f"))
    var style := _panel_style(Color("#f6f1e5"), Color("#d6c7a6"))
    style.set_corner_radius_all(9)
    style.content_margin_left = 2
    style.content_margin_right = 2
    style.content_margin_top = 2
    style.content_margin_bottom = 2
    button.add_theme_stylebox_override("normal", style)
    button.add_theme_stylebox_override("disabled", style)
    button.add_theme_stylebox_override("hover", style)
    if action.is_valid():
        button.pressed.connect(action)
    parent.add_child(button)

func _card_label(card: Dictionary) -> String:
    var rank := int(card.get("rank", 0))
    var rank_text := str(rank)
    if rank == 14: rank_text = "A"
    elif rank == 13: rank_text = "K"
    elif rank == 12: rank_text = "Q"
    elif rank == 11: rank_text = "J"
    return "%s\n%s" % [rank_text, _suit_label(str(card.get("suit", "")))]

func _suit_label(suit: String) -> String:
    match suit:
        "S": return "♠"
        "H": return "♥"
        "D": return "♦"
        "C": return "♣"
    return suit

