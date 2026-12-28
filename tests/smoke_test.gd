extends SceneTree

var failures: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)

	_check(game.targets.size() == 8, "the first wave contains eight targets")
	_check(game.score == 0, "the score starts at zero")

	# Keep one distant dummy active so this throw cannot trigger a new wave.
	var target = game.targets[4]
	var dummy = game.targets[0]
	for other in game.targets:
		if other != target and other != dummy:
			other.queue_free()
	dummy.position = game.arena_rect.end - Vector2(40.0, 40.0)
	game.targets = [target, dummy]
	game.player.position = target.position - Vector2(150.0, 0.0)
	game.player.aim_direction = Vector2.RIGHT
	game._throw_boomerang()

	for frame in range(240):
		game._physics_process(1.0 / 60.0)

	_check(not target.active, "a thrown boomerang disables a target")
	_check(game.score == 100, "one target awards exactly 100 points")
	_check(not game.boomerang.is_active, "the boomerang returns and is caught")

	game._reset_game()
	_check(game.score == 0 and game.wave == 1, "reset restores score and wave")
	_check(game._active_target_count() == 8, "reset restores all targets")

	for current_target in game.targets:
		current_target.hit()
	game._physics_process(1.0 / 60.0)
	_check(game.wave == 2, "clearing a wave advances the wave counter")

	for frame in range(70):
		game._physics_process(1.0 / 60.0)
	_check(game._active_target_count() == 8, "the next wave respawns after a short delay")

	game.queue_free()
	if failures.is_empty():
		print("SMOKE TEST: PASS")
		quit(0)
	else:
		printerr("SMOKE TEST: FAIL")
		quit(1)


func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures.append(description)
		printerr("FAIL: ", description)
