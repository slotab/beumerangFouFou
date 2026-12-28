extends Node2D

const Rules = preload("res://scripts/rules.gd")
const PlayerScript = preload("res://scripts/player.gd")
const BoomerangScript = preload("res://scripts/boomerang.gd")
const TargetScript = preload("res://scripts/target.gd")
const NetworkClientScript = preload("res://scripts/network_client.gd")

var network
var local_player_id := 0
var local_player = null
var local_aim := Vector2.RIGHT
var local_boomerang_active := false
var player_nodes: Dictionary = {}
var boomerang_nodes: Dictionary = {}
var target_nodes: Dictionary = {}
var arena_rect := Rules.ARENA_RECT
var score := 0
var wave := 1
var input_accumulator := 0.0
var message_timer := 0.0

var hud: Control
var score_label: Label
var wave_label: Label
var status_label: Label
var scoreboard_label: Label
var message_label: Label
var instructions_label: Label


func _ready() -> void:
	network = NetworkClientScript.new()
	network.name = "NetworkClient"
	add_child(network)
	network.joined.connect(_on_joined)
	network.snapshot_received.connect(_on_snapshot)
	network.event_received.connect(_on_event)
	network.connection_failed.connect(_on_connection_failed)
	network.disconnected.connect(_on_disconnected)

	_create_hud()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_update_layout()
	queue_redraw()

	var server_url := "ws://127.0.0.1:9080"
	if get_tree().has_meta("boomerang_server_url"):
		server_url = str(get_tree().get_meta("boomerang_server_url"))
	status_label.text = "Connexion à %s..." % server_url
	network.connect_to_server(server_url)


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	hud = Control.new()
	hud.name = "HUDRoot"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	score_label = _make_label("TON SCORE  0", 24, Color(0.95, 0.97, 1.0, 1.0))
	wave_label = _make_label("VAGUE  01", 24, Color(0.95, 0.97, 1.0, 1.0))
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label = _make_label("Connexion...", 16, Color(0.72, 0.80, 0.90, 1.0))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scoreboard_label = _make_label("", 15, Color(0.85, 0.90, 1.0, 1.0))
	message_label = _make_label("Connexion au serveur...", 22, Color(1.0, 0.82, 0.25, 1.0))
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions_label = _make_label(
		"WASD / flèches : se déplacer   |   Souris : viser   |   Clic / Espace : lancer   |   Échap : menu",
		16,
		Color(0.72, 0.80, 0.90, 1.0)
	)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	hud.add_child(label)
	return label


func _process(delta: float) -> void:
	if network == null:
		return

	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""

	if local_player != null and is_instance_valid(local_player):
		var to_mouse: Vector2 = get_global_mouse_position() - local_player.position
		if to_mouse.length_squared() > 16.0:
			local_aim = to_mouse.normalized()
			local_player.set_aim_direction(local_aim)

	input_accumulator += delta
	if input_accumulator >= 1.0 / 30.0:
		network.send_input(_read_movement(), local_aim)
		input_accumulator = 0.0


func _read_movement() -> Vector2:
	var direction := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction.length_squared() > 0.0:
		direction = direction.normalized()
	return direction


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_request_throw()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		if key_event.physical_keycode == KEY_SPACE or key_event.keycode == KEY_SPACE:
			_request_throw()
			get_viewport().set_input_as_handled()
		elif key_event.physical_keycode == KEY_ESCAPE or key_event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			get_viewport().set_input_as_handled()


func _request_throw() -> void:
	if not network.connected or network.player_id == 0:
		_show_message("Pas connecté au serveur", 0.6)
		return
	if local_boomerang_active:
		_show_message("Boomerang en vol", 0.4)
		return
	network.send_throw(local_aim)


func _on_joined(id: int) -> void:
	local_player_id = id
	status_label.text = "Connecté"
	_show_message("Bienvenue dans l’arène !", 1.0)


func _on_snapshot(data: Dictionary) -> void:
	wave = int(data.get("wave", 1))
	local_boomerang_active = false
	_update_players(data.get("players", []))
	_update_boomerangs(data.get("boomerangs", []))
	_update_targets(data.get("targets", []))
	_update_hud()


func _update_players(player_data: Array) -> void:
	var seen := {}
	for data in player_data:
		var id := int(data["id"])
		seen[id] = true
		var node = player_nodes.get(id)
		if node == null:
			node = PlayerScript.new()
			node.name = "Player_%d" % id
			add_child(node)
			player_nodes[id] = node

		var player_position: Vector2 = data["position"]
		var player_aim: Vector2 = data["aim"]
		node.position = player_position
		node.aim_direction = player_aim
		node.body_color = data["color"]
		node.set_meta("player_name", str(data["name"]))
		node.set_meta("score", int(data["score"]))
		if float(data["invulnerable"]) > 0.0:
			node.modulate = Color(1.0, 1.0, 1.0, 0.45)
		else:
			node.modulate = Color.WHITE

		if id == local_player_id:
			local_player = node
			score = int(data["score"])

	for id in player_nodes.keys():
		if not seen.has(id):
			player_nodes[id].queue_free()
			player_nodes.erase(id)
			if id == local_player_id:
				local_player = null


func _update_boomerangs(boomerang_data: Array) -> void:
	var seen := {}
	for data in boomerang_data:
		var owner_id := int(data["owner"])
		seen[owner_id] = true
		var node = boomerang_nodes.get(owner_id)
		if node == null:
			node = BoomerangScript.new()
			node.name = "Boomerang_%d" % owner_id
			add_child(node)
			boomerang_nodes[owner_id] = node
		var boomerang_position: Vector2 = data["position"]
		node.position = boomerang_position
		node.rotation = float(data["rotation"])
		node.is_active = true
		node.visible = true
		if owner_id == local_player_id:
			local_boomerang_active = true

	for owner_id in boomerang_nodes.keys():
		if not seen.has(owner_id):
			var node = boomerang_nodes[owner_id]
			node.is_active = false
			node.visible = false
			if owner_id == local_player_id:
				local_boomerang_active = false


func _update_targets(target_data: Array) -> void:
	var seen := {}
	for data in target_data:
		var id := int(data["id"])
		seen[id] = true
		var node = target_nodes.get(id)
		if node == null:
			node = TargetScript.new()
			node.name = "Target_%d" % id
			add_child(node)
			target_nodes[id] = node
		var target_position: Vector2 = data["position"]
		node.position = target_position
		node.target_color = data["color"]
		node.active = bool(data["active"])
		node.visible = node.active
		node.queue_redraw()

	for id in target_nodes.keys():
		if not seen.has(id):
			target_nodes[id].queue_free()
			target_nodes.erase(id)


func _on_event(text: String) -> void:
	_show_message(text, 1.2)


func _on_connection_failed(message: String) -> void:
	status_label.text = message
	_show_message(message, 3.0)


func _on_disconnected(message: String) -> void:
	local_player_id = 0
	local_player = null
	status_label.text = message
	_show_message(message, 3.0)


func _show_message(text: String, duration: float) -> void:
	message_label.text = text
	message_timer = duration


func _update_hud() -> void:
	score_label.text = "TON SCORE  %d" % score
	wave_label.text = "VAGUE  %02d" % wave
	var board := ""
	for id in player_nodes.keys():
		var node = player_nodes[id]
		var entry := "%s  %d" % [str(node.get_meta("player_name", "?")), int(node.get_meta("score", 0))]
		if not board.is_empty():
			board += "   |   "
		board += entry
	scoreboard_label.text = board


func _on_viewport_resized() -> void:
	_update_layout()


func _update_layout() -> void:
	var viewport_size := get_viewport_rect().size
	score_label.position = Vector2(36.0, 24.0)
	wave_label.position = Vector2(viewport_size.x - 236.0, 24.0)
	wave_label.size = Vector2(200.0, 34.0)
	status_label.position = Vector2(0.0, 24.0)
	status_label.size = Vector2(viewport_size.x, 28.0)
	scoreboard_label.position = Vector2(36.0, 58.0)
	scoreboard_label.size = Vector2(viewport_size.x - 72.0, 28.0)
	message_label.position = Vector2(0.0, arena_rect.position.y + 18.0)
	message_label.size = Vector2(viewport_size.x, 36.0)
	instructions_label.position = Vector2(36.0, viewport_size.y - 42.0)
	instructions_label.size = Vector2(maxf(viewport_size.x - 72.0, 320.0), 30.0)
	queue_redraw()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.035, 0.047, 0.075, 1.0))
	draw_rect(arena_rect, Color(0.070, 0.095, 0.135, 1.0))
	var grid_color := Color(0.12, 0.17, 0.23, 0.65)
	for x in range(int(arena_rect.position.x) + 48, int(arena_rect.end.x), 64):
		draw_line(Vector2(x, arena_rect.position.y), Vector2(x, arena_rect.end.y), grid_color, 1.0)
	for y in range(int(arena_rect.position.y) + 48, int(arena_rect.end.y), 64):
		draw_line(Vector2(arena_rect.position.x, y), Vector2(arena_rect.end.x, y), grid_color, 1.0)
	draw_rect(arena_rect, Color(0.25, 0.42, 0.55, 1.0), false, 3.0)
