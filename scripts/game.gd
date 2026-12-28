extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const BoomerangScript = preload("res://scripts/boomerang.gd")
const TargetScript = preload("res://scripts/target.gd")

const TARGET_LAYOUT = [
	Vector2(0.16, 0.22),
	Vector2(0.50, 0.16),
	Vector2(0.84, 0.24),
	Vector2(0.20, 0.74),
	Vector2(0.50, 0.58),
	Vector2(0.80, 0.76),
	Vector2(0.34, 0.42),
	Vector2(0.66, 0.40),
]
const TARGET_COLORS = [
	Color(1.0, 0.42, 0.48, 1.0),
	Color(0.65, 0.55, 1.0, 1.0),
	Color(0.35, 0.85, 0.65, 1.0),
	Color(1.0, 0.68, 0.25, 1.0),
]

var player
var boomerang
var targets: Array = []

var score := 0
var wave := 1
var arena_rect := Rect2()
var layout_ready := false
var respawn_timer := 0.0
var message_timer := 0.0
var rng := RandomNumberGenerator.new()

var hud: Control
var score_label: Label
var wave_label: Label
var message_label: Label
var instructions_label: Label


func _ready() -> void:
	rng.randomize()
	_create_world()
	_create_hud()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_update_layout(true)
	_spawn_targets()
	_update_hud()
	queue_redraw()


func _create_world() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)

	boomerang = BoomerangScript.new()
	boomerang.name = "Boomerang"
	add_child(boomerang)
	boomerang.caught.connect(_on_boomerang_caught)


func _create_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)

	hud = Control.new()
	hud.name = "HUDRoot"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	score_label = _make_label("SCORE  0", 24, Color(0.95, 0.97, 1.0, 1.0))
	wave_label = _make_label("VAGUE  01", 24, Color(0.95, 0.97, 1.0, 1.0))
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message_label = _make_label("Clique pour lancer le boomerang", 22, Color(1.0, 0.82, 0.25, 1.0))
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instructions_label = _make_label(
		"WASD / flèches : se déplacer   |   Souris : viser   |   Clic / Espace : lancer   |   R : recommencer",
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
	if player == null:
		return

	var to_mouse: Vector2 = get_global_mouse_position() - player.position
	if to_mouse.length_squared() > 16.0:
		player.set_aim_direction(to_mouse)

	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0:
			message_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_throw_boomerang()
			get_viewport().set_input_as_handled()

	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return

		if key_event.physical_keycode == KEY_SPACE or key_event.keycode == KEY_SPACE:
			_throw_boomerang()
			get_viewport().set_input_as_handled()
		elif key_event.physical_keycode == KEY_R or key_event.keycode == KEY_R:
			_reset_game()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if player == null:
		return

	player.update_player(delta, arena_rect)

	if boomerang.is_active:
		var previous_position: Vector2 = boomerang.position
		boomerang.update_boomerang(delta, player.position, arena_rect)

		for target in targets:
			if target.active and _segment_hits_target(previous_position, boomerang.position, target):
				target.hit()
				score += 100
				_show_message("+100", 0.45)

	if not targets.is_empty() and _active_target_count() == 0 and respawn_timer <= 0.0:
		wave += 1
		respawn_timer = 1.0
		_show_message("Vague %d !" % wave, 1.0)

	if respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_spawn_targets()
			_show_message("Vague %d" % wave, 0.8)

	_update_hud()


func _throw_boomerang() -> void:
	if boomerang.is_active:
		_show_message("Le boomerang est encore en vol", 0.45)
		return

	var direction: Vector2 = player.aim_direction
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT

	boomerang.launch(player.position + direction * 30.0, direction)
	message_label.text = ""
	message_timer = 0.0


func _reset_game() -> void:
	score = 0
	wave = 1
	respawn_timer = 0.0
	message_timer = 0.0
	boomerang.reset()
	player.position = arena_rect.get_center()
	player.aim_direction = Vector2.RIGHT
	player.queue_redraw()
	_spawn_targets()
	_show_message("À toi de jouer !", 1.0)
	_update_hud()
	queue_redraw()


func _spawn_targets() -> void:
	for target in targets:
		target.queue_free()
	targets.clear()
	respawn_timer = 0.0

	for index in range(TARGET_LAYOUT.size()):
		var normalized: Vector2 = TARGET_LAYOUT[index]
		var jitter := Vector2.ZERO
		if wave > 1:
			jitter = Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-24.0, 24.0))

		var point := arena_rect.position + Vector2(
			normalized.x * arena_rect.size.x,
			normalized.y * arena_rect.size.y
		) + jitter

		var target = TargetScript.new()
		target.position = _clamp_point(point, 30.0)
		target.radius = 18.0
		target.target_color = TARGET_COLORS[index % TARGET_COLORS.size()]
		add_child(target)
		targets.append(target)


func _active_target_count() -> int:
	var count := 0
	for target in targets:
		if target.active:
			count += 1
	return count


func _segment_hits_target(start: Vector2, end: Vector2, target) -> bool:
	var segment := end - start
	var length_squared := segment.length_squared()
	var amount := 0.0
	if length_squared > 0.0001:
		amount = clampf((target.position - start).dot(segment) / length_squared, 0.0, 1.0)
	var closest := start + segment * amount
	return closest.distance_to(target.position) <= target.radius + boomerang.radius


func _show_message(text: String, duration: float) -> void:
	message_label.text = text
	message_timer = duration


func _on_boomerang_caught() -> void:
	_show_message("Rattrapé !", 0.35)


func _update_hud() -> void:
	score_label.text = "SCORE  %d" % score
	wave_label.text = "VAGUE  %02d" % wave


func _on_viewport_resized() -> void:
	_update_layout()


func _update_layout(initial_layout: bool = false) -> void:
	var viewport_size := get_viewport_rect().size
	var margin := Vector2(36.0, 96.0)
	arena_rect = Rect2(margin, viewport_size - margin - Vector2(0.0, 64.0))
	arena_rect.size.x = maxf(arena_rect.size.x, 320.0)
	arena_rect.size.y = maxf(arena_rect.size.y, 240.0)

	if initial_layout or not layout_ready:
		player.position = arena_rect.get_center()
		layout_ready = true
	else:
		player.position = _clamp_point(player.position, 24.0)

	for target in targets:
		target.position = _clamp_point(target.position, target.radius + 8.0)

	score_label.position = Vector2(36.0, 24.0)
	wave_label.position = Vector2(viewport_size.x - 236.0, 24.0)
	wave_label.size = Vector2(200.0, 34.0)
	message_label.position = Vector2(0.0, arena_rect.position.y + 18.0)
	message_label.size = Vector2(viewport_size.x, 36.0)
	instructions_label.position = Vector2(36.0, viewport_size.y - 42.0)
	instructions_label.size = Vector2(maxf(viewport_size.x - 72.0, 320.0), 30.0)
	queue_redraw()


func _clamp_point(point: Vector2, margin: float) -> Vector2:
	var minimum := arena_rect.position + Vector2(margin, margin)
	var maximum := arena_rect.end - Vector2(margin, margin)
	if maximum.x < minimum.x or maximum.y < minimum.y:
		return arena_rect.get_center()
	return Vector2(
		clampf(point.x, minimum.x, maximum.x),
		clampf(point.y, minimum.y, maximum.y)
	)


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.035, 0.047, 0.075, 1.0))
	if arena_rect.size.x <= 0.0 or arena_rect.size.y <= 0.0:
		return

	draw_rect(arena_rect, Color(0.070, 0.095, 0.135, 1.0))

	var grid_color := Color(0.12, 0.17, 0.23, 0.65)
	for x in range(int(arena_rect.position.x) + 48, int(arena_rect.end.x), 64):
		draw_line(Vector2(x, arena_rect.position.y), Vector2(x, arena_rect.end.y), grid_color, 1.0)
	for y in range(int(arena_rect.position.y) + 48, int(arena_rect.end.y), 64):
		draw_line(Vector2(arena_rect.position.x, y), Vector2(arena_rect.end.x, y), grid_color, 1.0)

	draw_rect(arena_rect, Color(0.25, 0.42, 0.55, 1.0), false, 3.0)
