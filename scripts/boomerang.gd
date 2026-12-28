extends Node2D

signal caught

enum State { IDLE, OUTBOUND, RETURNING }

const OUTBOUND_SPEED := 650.0
const RETURN_SPEED := 720.0
const MAX_DISTANCE := 430.0
const COLLISION_RADIUS := 13.0

var state: int = State.IDLE
var velocity := Vector2.ZERO
var distance_travelled := 0.0
var is_active := false
var radius := COLLISION_RADIUS


func _ready() -> void:
	visible = false
	queue_redraw()


func launch(origin: Vector2, direction: Vector2) -> void:
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT

	position = origin
	velocity = direction.normalized() * OUTBOUND_SPEED
	distance_travelled = 0.0
	state = State.OUTBOUND
	is_active = true
	visible = true
	rotation = 0.0
	queue_redraw()


func reset() -> void:
	state = State.IDLE
	is_active = false
	visible = false
	velocity = Vector2.ZERO
	distance_travelled = 0.0
	queue_redraw()


func update_boomerang(delta: float, player_position: Vector2, bounds: Rect2) -> void:
	if not is_active:
		return

	if state == State.OUTBOUND:
		position += velocity * delta
		distance_travelled += velocity.length() * delta
		rotation += delta * 14.0

		# The outbound leg ends at a fixed range or at the arena boundary.
		if distance_travelled >= MAX_DISTANCE or not bounds.grow(24.0).has_point(position):
			state = State.RETURNING

	elif state == State.RETURNING:
		var to_player := player_position - position
		if to_player.length() <= 30.0:
			reset()
			caught.emit()
			return

		# Home in on the player so the return remains reliable while moving.
		velocity = to_player.normalized() * RETURN_SPEED
		position += velocity * delta
		rotation += delta * 18.0


func _draw() -> void:
	if not is_active:
		return

	var left := Vector2(-15, -11)
	var center := Vector2.ZERO
	var right := Vector2(15, -11)

	# Two thick arms make a readable boomerang silhouette without assets.
	draw_line(left + Vector2(0, 3), center + Vector2(0, 3), Color(0.0, 0.0, 0.0, 0.25), 10.0, true)
	draw_line(center + Vector2(0, 3), right + Vector2(0, 3), Color(0.0, 0.0, 0.0, 0.25), 10.0, true)
	draw_line(left, center, Color(1.0, 0.72, 0.20, 1.0), 7.0, true)
	draw_line(center, right, Color(1.0, 0.72, 0.20, 1.0), 7.0, true)
	draw_circle(center, 4, Color(1.0, 0.94, 0.65, 1.0))
