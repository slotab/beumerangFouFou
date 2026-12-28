extends Node2D

const SPEED := 270.0
const RADIUS := 18.0

var aim_direction := Vector2.RIGHT
var body_color := Color(0.25, 0.82, 0.92, 1.0)


func _ready() -> void:
	queue_redraw()


func update_player(delta: float, bounds: Rect2) -> void:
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

	position += direction * SPEED * delta

	var minimum := bounds.position + Vector2(RADIUS, RADIUS)
	var maximum := bounds.end - Vector2(RADIUS, RADIUS)
	position.x = clampf(position.x, minimum.x, maximum.x)
	position.y = clampf(position.y, minimum.y, maximum.y)


func set_aim_direction(direction: Vector2) -> void:
	if direction.length_squared() > 0.001:
		aim_direction = direction.normalized()
		queue_redraw()


func _draw() -> void:
	# A small shadow and a bright body keep the player readable on the arena.
	draw_circle(Vector2(0, 5), RADIUS + 4, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(Vector2.ZERO, RADIUS + 3, Color(0.12, 0.16, 0.24, 1.0))
	draw_circle(Vector2.ZERO, RADIUS, body_color)
	draw_circle(Vector2(-5, -6), 5, body_color.lightened(0.35))

	# The line and dot show exactly where the next throw will go.
	var tip := aim_direction * (RADIUS + 15)
	draw_line(aim_direction * 10, tip, Color(0.95, 0.98, 1.0, 0.9), 3.0, true)
	draw_circle(tip, 4, Color(1.0, 0.82, 0.25, 1.0))
