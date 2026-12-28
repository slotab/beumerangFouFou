extends "res://scripts/network_client.gd"

var probe_role := "1"
var elapsed := 0.0
var input_timer := 0.0
var snapshot_count := 0
var throw_sent := false
var pvp_observed := false
var last_snapshot: Dictionary = {}


func _ready() -> void:
	probe_role = OS.get_environment("PROBE_ROLE")
	if probe_role.is_empty():
		probe_role = "1"
	joined.connect(_on_joined)
	snapshot_received.connect(_on_snapshot)
	event_received.connect(_on_event)
	connection_failed.connect(_on_failed)
	disconnected.connect(_on_disconnected)
	connect_to_server("ws://127.0.0.1:9080")
	get_tree().create_timer(6.0).timeout.connect(_finish)


func _process(delta: float) -> void:
	elapsed += delta
	input_timer += delta
	if input_timer >= 0.1:
		send_input(Vector2.ZERO, Vector2.RIGHT)
		input_timer = 0.0


func _on_joined(id: int) -> void:
	print("PROBE JOINED role=", probe_role, " id=", id)


func _on_snapshot(data: Dictionary) -> void:
	snapshot_count += 1
	last_snapshot = data
	if snapshot_count == 1 or snapshot_count % 20 == 0:
		print("PROBE SNAPSHOT role=", probe_role, " count=", snapshot_count, " players=", data.get("players", []).size())
	for player in data.get("players", []):
		if float(player["invulnerable"]) > 0.0:
			pvp_observed = true

	if probe_role != "1" or throw_sent:
		return
	var players: Array = data.get("players", [])
	var me: Dictionary = {}
	var other: Dictionary = {}
	for player in players:
		if int(player["id"]) == player_id:
			me = player
		elif other.is_empty():
			other = player
	if me.is_empty() or other.is_empty():
		return
	var direction: Vector2 = other["position"] - me["position"]
	if direction.length_squared() < 0.001:
		return
	throw_sent = true
	send_throw(direction.normalized())
	print("PROBE THROW role=", probe_role, " toward=", other["name"])


func _on_event(text: String) -> void:
	print("PROBE EVENT role=", probe_role, " text=", text)


func _on_failed(message: String) -> void:
	printerr("PROBE FAILED role=", probe_role, " ", message)


func _on_disconnected(message: String) -> void:
	print("PROBE DISCONNECTED role=", probe_role, " ", message)


func _finish() -> void:
	var player_count: int = last_snapshot.get("players", []).size()
	print("PROBE FINISH role=", probe_role, " snapshots=", snapshot_count, " players=", player_count, " throw_sent=", throw_sent, " pvp_observed=", pvp_observed)
	var success := snapshot_count > 0
	if probe_role == "1" and not pvp_observed:
		success = false
	get_tree().quit(0 if success else 1)
