extends Node

const Rules = preload("res://scripts/rules.gd")

signal joined(player_id: int)
signal snapshot_received(data: Dictionary)
signal event_received(text: String)
signal connection_failed(message: String)
signal disconnected(message: String)

var server_url := "ws://127.0.0.1:9080"
var player_name := ""
var player_id := 0
var arena_rect := Rules.ARENA_RECT
var peer: WebSocketMultiplayerPeer
var connected := false


func connect_to_server(url: String) -> void:
	server_url = url
	peer = WebSocketMultiplayerPeer.new()
	var error := peer.create_client(url)
	if error != OK:
		connection_failed.emit("Adresse WebSocket invalide")
		return

	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func send_input(move: Vector2, aim: Vector2) -> void:
	if connected and player_id != 0:
		update_input.rpc_id(1, move, aim)


func send_throw(aim: Vector2) -> void:
	if connected and player_id != 0:
		request_throw.rpc_id(1, aim)


func _on_connected() -> void:
	connected = true
	join.rpc_id(1, player_name)


func _on_connection_failed() -> void:
	connected = false
	connection_failed.emit("Serveur inaccessible ou connexion refusée")


func _on_server_disconnected() -> void:
	connected = false
	player_id = 0
	disconnected.emit("Connexion perdue avec le serveur")


@rpc("authority", "call_remote", "reliable")
func welcome(id: int, arena: Rect2) -> void:
	player_id = id
	arena_rect = arena
	joined.emit(id)


@rpc("authority", "call_remote", "unreliable")
func snapshot(data: Dictionary) -> void:
	snapshot_received.emit(data)


@rpc("authority", "call_remote", "reliable")
func event(text: String) -> void:
	event_received.emit(text)


# Declarations needed to call the corresponding server RPCs.
@rpc("any_peer", "call_remote", "reliable")
func join(_player_name: String) -> void:
	pass


@rpc("any_peer", "call_remote", "unreliable")
func update_input(_move: Vector2, _aim: Vector2) -> void:
	pass


@rpc("any_peer", "call_remote", "reliable")
func request_throw(_aim: Vector2) -> void:
	pass
