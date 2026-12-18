class_name OnlineGameClient
extends Node

signal room_created(data: Dictionary)
signal ticket_received(data: Dictionary)
signal server_message(data: Dictionary)
signal connection_changed(connected: bool)
signal request_failed(message: String)
signal leagues_received(data: Dictionary)
signal leaderboard_received(data: Dictionary)
signal draw_status_received(data: Dictionary)
signal public_rooms_received(data: Dictionary)
signal profile_received(data: Dictionary)

# Replace with the workers.dev URL shown after deployment.
const API_BASE := "https://onlywolfcardgame-api.onlysingbox.workers.dev"

var http: HTTPRequest
var socket := WebSocketPeer.new()
var room_code := ""
var player_token := ""
var player_id := ""
var seat := -1
var display_name := "بازیکن"
var client_id := ""
var pending_request := ""
var was_connected := false
var request_in_flight := false

func _ready() -> void:
    http = HTTPRequest.new()
    http.timeout = 15.0
    add_child(http)
    http.request_completed.connect(_on_request_completed)
    _load_client_id()

func _process(_delta: float) -> void:
    var state := socket.get_ready_state()
    if state == WebSocketPeer.STATE_CONNECTING or state == WebSocketPeer.STATE_OPEN:
        socket.poll()
        if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
            if not was_connected:
                was_connected = true
                connection_changed.emit(true)
            while socket.get_available_packet_count() > 0:
                var parsed = JSON.parse_string(socket.get_packet().get_string_from_utf8())
                if parsed is Dictionary:
                    server_message.emit(parsed)
        elif socket.get_ready_state() == WebSocketPeer.STATE_CLOSED and was_connected:
            was_connected = false
            connection_changed.emit(false)

func _load_client_id() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://online.cfg") == OK:
        client_id = str(cfg.get_value("identity", "client_id", ""))
    if client_id.is_empty():
        client_id = Crypto.new().generate_random_bytes(16).hex_encode()
        cfg.set_value("identity", "client_id", client_id)
        cfg.save("user://online.cfg")

func _request_get(path: String, action: String) -> void:
    if request_in_flight:
        request_failed.emit("درخواست قبلی هنوز تمام نشده است.")
        return
    pending_request = action
    request_in_flight = true
    var err := http.request(API_BASE + path)
    if err != OK:
        request_in_flight = false
        request_failed.emit("ارتباط با سرور انجام نشد.")

func get_leagues(mode: int = 4) -> void:
    _request_get("/api/leagues?mode=%d" % mode, "leagues")

func get_public_rooms(mode: int = 4, league_id: int = 1) -> void:
    _request_get("/api/rooms?mode=%d&leagueId=%d" % [mode, league_id], "public_rooms")

func get_leaderboard(mode: int = 4, league_id: int = 1) -> void:
    _request_get("/api/leaderboard?mode=%d&leagueId=%d&limit=50" % [mode, league_id], "leaderboard")

func get_draw_status() -> void:
    _request_get("/api/draw/status", "draw_status")

func get_profile() -> void:
    _request_get("/api/profile?clientId=%s" % client_id.uri_encode(), "profile")

func create_room(player_count: int = 4, visibility: String = "private", name: String = "بازیکن", league_id: int = 1) -> void:
    display_name = name
    _post("/api/rooms", {"game":"hokm","players":player_count,"visibility":visibility,"leagueId":league_id}, "create")

func join_room(code: String, name: String = "بازیکن") -> void:
    room_code = code.strip_edges().to_upper()
    display_name = name
    _post("/api/rooms/%s/ticket" % room_code, {"displayName":display_name,"clientId":client_id}, "ticket")

func _post(path: String, payload: Dictionary, action: String) -> void:
    if request_in_flight:
        request_failed.emit("درخواست قبلی هنوز تمام نشده است.")
        return
    pending_request = action
    request_in_flight = true
    var err := http.request(API_BASE + path, PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(payload))
    if err != OK:
        request_in_flight = false
        request_failed.emit("ارسال درخواست به سرور انجام نشد.")

func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    request_in_flight = false
    var data = JSON.parse_string(body.get_string_from_utf8())
    if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300 or not (data is Dictionary):
        request_failed.emit(str(data.get("error", "ارتباط با سرور ناموفق بود.")) if data is Dictionary else "ارتباط با سرور ناموفق بود.")
        return
    if pending_request == "leagues":
        leagues_received.emit(data)
    elif pending_request == "public_rooms":
        public_rooms_received.emit(data)
    elif pending_request == "leaderboard":
        leaderboard_received.emit(data)
    elif pending_request == "draw_status":
        draw_status_received.emit(data)
    elif pending_request == "profile":
        profile_received.emit(data)
    elif pending_request == "create":
        room_code = str(data.get("roomCode", ""))
        room_created.emit(data)
        join_room(room_code, display_name)
    elif pending_request == "ticket":
        player_token = str(data.get("token", ""))
        player_id = str(data.get("playerId", ""))
        seat = int(data.get("seat", -1))
        ticket_received.emit(data)
        _connect_socket()

func _connect_socket() -> void:
    socket = WebSocketPeer.new()
    was_connected = false
    var base := API_BASE.replace("https://", "wss://").replace("http://", "ws://")
    var err := socket.connect_to_url("%s/ws/%s?token=%s" % [base, room_code, player_token])
    if err != OK:
        request_failed.emit("اتصال زنده به اتاق برقرار نشد.")

func send_action(action: String, payload: Dictionary = {}) -> void:
    if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
        request_failed.emit("اتصال بازی برقرار نیست.")
        return
    var message := payload.duplicate(true)
    message["type"] = action
    socket.send_text(JSON.stringify(message))

func start_game() -> void:
    send_action("start")

func next_hand() -> void:
    send_action("next_hand")

func choose_trump(suit: String) -> void:
    send_action("choose_trump", {"suit":suit})

func play_card(rank: int, suit: String) -> void:
    send_action("play_card", {"cardId":"%d_%s" % [rank,suit]})

func send_chat(message: String) -> void:
    send_action("chat", {"text":message})

func reconnect() -> void:
    if not room_code.is_empty():
        join_room(room_code, display_name)

func close_connection() -> void:
    socket.close()
    was_connected = false
