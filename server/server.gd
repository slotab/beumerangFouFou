extends Node

const Rules = preload("res://scripts/rules.gd")

const DEFAULT_PORT := 9080
const MAX_PLAYERS := 8
const SPAWNS = [
	Vector2(500.0, 360.0),
	Vector2(780.0, 360.0),
	Vector2(640.0, 250.0),
	Vector2(640.0, 470.0),
	Vector2(420.0, 360.0),
	Vector2(860.0, 360.0),
]

var server_peer: WebSocketMultiplayerPeer
var players: Dictionary = {}
var boomerangs: Dictionary = {}
var targets: Array = []
var wave := 1
var respawn_timer := 0.0
var snapshot_timer := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	_spawn_targets()

	var port := DEFAULT_PORT
	var port_text := OS.get_environment("BOOMERANG_PORT")
	if not port_text.is_empty():
		port = int(port_text)

	server_peer = WebSocketMultiplayerPeer.new()
	var error := server_peer.create_server(port)
	if error != OK:
		printerr("Impossible de démarrer le serveur WebSocket sur le port %d : %s" % [port, error])
		get_tree().quit(1)
		return

	multiplayer.multiplayer_peer = server_peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	print("SERVEUR DEDICACE PRET - WebSocket port %d" % port)


func _physics_process(delta: float) -> void:
	for peer_id in players.keys():
		var player_data: Dictionary = players[peer_id]
		player_data["input_age"] = float(player_data["input_age"]) + delta
		if float(player_data["input_age"]) > 0.5:
			player_data["move"] = Vector2.ZERO
		player_data["invulnerable"] = maxf(0.0, float(player_data["invulnerable"]) - delta)

		var movement: Vector2 = player_data["move"]
		var knockback: Vector2 = player_data["knockback"]
		var velocity := movement * Rules.PLAYER_SPEED + knockback
		var old_position: Vector2 = player_data["position"]
		player_data["position"] = Rules.clamp_to_arena(old_position + velocity * delta, Rules.PLAYER_RADIUS)
		player_data["knockback"] = knockback.move_toward(Vector2.ZERO, 900.0 * delta)
		players[peer_id] = player_data
		_update_boomerang(peer_id, delta)

	if not targets.is_empty() and _active_target_count() == 0 and respawn_timer <= 0.0:
		wave += 1
		respawn_timer = 1.0
		_broadcast_event("Vague %d !" % wave)

	if respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			_spawn_targets()

	snapshot_timer -= delta
	if snapshot_timer <= 0.0:
		_broadcast_snapshot()
		snapshot_timer = 1.0 / Rules.SNAPSHOT_RATE


func _on_peer_connected(peer_id: int) -> void:
	print("Client connecté : ", peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	if not players.has(peer_id):
		return
	var player_data: Dictionary = players[peer_id]
	players.erase(peer_id)
	boomerangs.erase(peer_id)
	_broadcast_event("%s a quitté la partie" % player_data["name"])
	print("Client déconnecté : ", peer_id)


@rpc("any_peer", "call_remote", "reliable")
func join(player_name: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 1 or players.has(sender):
		return
	if players.size() >= MAX_PLAYERS:
		event.rpc_id(sender, "Serveur complet")
		return

	var clean_name := player_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Joueur %d" % (players.size() + 1)
	clean_name = clean_name.substr(0, 16)

	var spawn := _spawn_position(players.size())
	players[sender] = {
		"name": clean_name,
		"position": spawn,
		"aim": Vector2.RIGHT,
		"move": Vector2.ZERO,
		"score": 0,
		"color": Rules.PLAYER_COLORS[players.size() % Rules.PLAYER_COLORS.size()],
		"invulnerable": 0.0,
		"knockback": Vector2.ZERO,
		"input_age": 0.0,
	}
	boomerangs[sender] = _new_boomerang(spawn)
	welcome.rpc_id(sender, sender, Rules.ARENA_RECT)
	_broadcast_snapshot()
	_broadcast_event("%s a rejoint la partie" % clean_name)
	print("Joueur ajouté : ", clean_name, " (", sender, ")")


@rpc("any_peer", "call_remote", "unreliable")
func update_input(move: Vector2, aim: Vector2) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not players.has(sender):
		return
	var player_data: Dictionary = players[sender]
	var safe_move := move
	if safe_move.length() > 1.0:
		safe_move = safe_move.normalized()
	player_data["move"] = safe_move
	if aim.length_squared() > 0.001:
		player_data["aim"] = aim.normalized()
	player_data["input_age"] = 0.0
	players[sender] = player_data


@rpc("any_peer", "call_remote", "reliable")
func request_throw(aim: Vector2) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if players.has(sender):
		_launch_boomerang(sender, aim)


func _spawn_position(index: int) -> Vector2:
	return SPAWNS[index % SPAWNS.size()]


func _new_boomerang(spawn: Vector2) -> Dictionary:
	return {
		"active": false,
		"position": spawn,
		"velocity": Vector2.ZERO,
		"state": 0,
		"distance": 0.0,
		"rotation": 0.0,
		"hit_targets": {},
		"hit_players": {},
	}


func _launch_boomerang(owner_id: int, aim: Vector2) -> void:
	var boomerang_data: Dictionary = boomerangs[owner_id]
	if boomerang_data["active"]:
		return
	var player_data: Dictionary = players[owner_id]
	var direction := aim
	if direction.length_squared() < 0.001:
		direction = Vector2.RIGHT
	else:
		direction = direction.normalized()
	player_data["aim"] = direction
	players[owner_id] = player_data

	boomerang_data["active"] = true
	boomerang_data["position"] = player_data["position"] + direction * 30.0
	boomerang_data["velocity"] = direction * Rules.OUTBOUND_SPEED
	boomerang_data["state"] = 1
	boomerang_data["distance"] = 0.0
	boomerang_data["rotation"] = 0.0
	boomerang_data["hit_targets"] = {}
	boomerang_data["hit_players"] = {}
	boomerangs[owner_id] = boomerang_data


func _update_boomerang(owner_id: int, delta: float) -> void:
	var boomerang_data: Dictionary = boomerangs[owner_id]
	if not boomerang_data["active"]:
		return
	var player_data: Dictionary = players[owner_id]
	var previous_position: Vector2 = boomerang_data["position"]

	if int(boomerang_data["state"]) == 1:
		var velocity: Vector2 = boomerang_data["velocity"]
		boomerang_data["position"] = previous_position + velocity * delta
		boomerang_data["distance"] = float(boomerang_data["distance"]) + velocity.length() * delta
		boomerang_data["rotation"] = float(boomerang_data["rotation"]) + delta * 14.0
		var current_position: Vector2 = boomerang_data["position"]
		if float(boomerang_data["distance"]) >= Rules.MAX_BOOMERANG_DISTANCE or not Rules.ARENA_RECT.grow(24.0).has_point(current_position):
			boomerang_data["state"] = 2

	elif int(boomerang_data["state"]) == 2:
		var player_position: Vector2 = player_data["position"]
		var current_position: Vector2 = boomerang_data["position"]
		var to_player := player_position - current_position
		if to_player.length() <= 30.0:
			boomerang_data["active"] = false
			boomerang_data["state"] = 0
			boomerang_data["velocity"] = Vector2.ZERO
			boomerangs[owner_id] = boomerang_data
			return
		boomerang_data["velocity"] = to_player.normalized() * Rules.RETURN_SPEED
		boomerang_data["position"] = current_position + boomerang_data["velocity"] * delta
		boomerang_data["rotation"] = float(boomerang_data["rotation"]) + delta * 18.0

	var current_position: Vector2 = boomerang_data["position"]
	var hit_targets: Dictionary = boomerang_data["hit_targets"]
	for target_index in range(targets.size()):
		var target: Dictionary = targets[target_index]
		var target_id := int(target["id"])
		if not target["active"] or hit_targets.has(target_id):
			continue
		var target_position: Vector2 = target["position"]
		if Rules.segment_hits_circle(previous_position, current_position, target_position, Rules.TARGET_RADIUS + Rules.BOOMERANG_RADIUS):
			hit_targets[target_id] = true
			target["active"] = false
			targets[target_index] = target
			var owner: Dictionary = players[owner_id]
			owner["score"] = int(owner["score"]) + 100
			players[owner_id] = owner

	var hit_players: Dictionary = boomerang_data["hit_players"]
	for other_id in players.keys():
		if other_id == owner_id or hit_players.has(other_id):
			continue
		var other: Dictionary = players[other_id]
		if float(other["invulnerable"]) > 0.0:
			continue
		var other_position: Vector2 = other["position"]
		if Rules.segment_hits_circle(previous_position, current_position, other_position, Rules.PLAYER_RADIUS + Rules.BOOMERANG_RADIUS):
			hit_players[other_id] = true
			var direction := (other_position - previous_position).normalized()
			if direction.length_squared() < 0.001:
				direction = Vector2.RIGHT
			other["knockback"] = direction * 340.0
			other["invulnerable"] = 0.8
			players[other_id] = other
			_broadcast_event("%s a touché %s" % [player_data["name"], other["name"]])

	boomerang_data["hit_targets"] = hit_targets
	boomerang_data["hit_players"] = hit_players
	boomerangs[owner_id] = boomerang_data


func _spawn_targets() -> void:
	targets.clear()
	respawn_timer = 0.0
	for index in range(Rules.TARGET_LAYOUT.size()):
		var normalized: Vector2 = Rules.TARGET_LAYOUT[index]
		var jitter := Vector2.ZERO
		if wave > 1:
			jitter = Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-24.0, 24.0))
		var point := Rules.ARENA_RECT.position + Vector2(
			normalized.x * Rules.ARENA_RECT.size.x,
			normalized.y * Rules.ARENA_RECT.size.y
		) + jitter
		targets.append({
			"id": index,
			"position": Rules.clamp_to_arena(point, 30.0),
			"active": true,
			"color": Rules.TARGET_COLORS[index % Rules.TARGET_COLORS.size()],
		})


func _active_target_count() -> int:
	var count := 0
	for target in targets:
		if target["active"]:
			count += 1
	return count


func _make_snapshot() -> Dictionary:
	var player_data: Array = []
	for peer_id in players.keys():
		var player: Dictionary = players[peer_id]
		player_data.append({
			"id": peer_id,
			"name": player["name"],
			"position": player["position"],
			"aim": player["aim"],
			"score": player["score"],
			"color": player["color"],
			"invulnerable": player["invulnerable"],
		})

	var boomerang_data: Array = []
	for owner_id in boomerangs.keys():
		var boomerang: Dictionary = boomerangs[owner_id]
		if boomerang["active"]:
			boomerang_data.append({
				"owner": owner_id,
				"position": boomerang["position"],
				"rotation": boomerang["rotation"],
			})

	var target_data: Array = []
	for target in targets:
		target_data.append({
			"id": target["id"],
			"position": target["position"],
			"active": target["active"],
			"color": target["color"],
		})

	return {
		"players": player_data,
		"boomerangs": boomerang_data,
		"targets": target_data,
		"wave": wave,
	}


func _broadcast_snapshot() -> void:
	if players.is_empty():
		return
	var data := _make_snapshot()
	for peer_id in players.keys():
		snapshot.rpc_id(peer_id, data)


func _broadcast_event(text: String) -> void:
	for peer_id in players.keys():
		event.rpc_id(peer_id, text)


# RPC declarations used by the dedicated server to call clients.
@rpc("authority", "call_remote", "reliable")
func welcome(_player_id: int, _arena: Rect2) -> void:
	pass


@rpc("authority", "call_remote", "unreliable")
func snapshot(_data: Dictionary) -> void:
	pass


@rpc("authority", "call_remote", "reliable")
func event(_text: String) -> void:
	pass
