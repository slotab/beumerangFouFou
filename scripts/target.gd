extends Node2D

var radius := 18.0
var active := true
var target_color := Color(1.0, 0.42, 0.48, 1.0)


func _ready() -> void:
	queue_redraw()


func hit() -> void:
	active = false
	visible = false


func _draw() -> void:
	if not active:
		return

	draw_circle(Vector2(0, 4), radius + 6, Color(0.0, 0.0, 0.0, 0.22))
	draw_circle(Vector2.ZERO, radius + 4, Color(0.12, 0.16, 0.24, 1.0))
	draw_circle(Vector2.ZERO, radius, target_color)
	draw_circle(Vector2.ZERO, radius * 0.55, Color(0.98, 0.96, 0.88, 1.0))
	draw_circle(Vector2.ZERO, radius * 0.25, target_color.darkened(0.25))
