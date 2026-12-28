extends Control

var server_edit: LineEdit
var status_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_interface()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.047, 0.075, 1.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	panel.add_theme_constant_override("separation", 18)
	center.add_child(panel)

	var title := Label.new()
	title.text = "BEUMERANG FOUFOU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.25, 0.82, 0.92, 1.0))
	panel.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Prototype multijoueur compétitif"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 20)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.90, 1.0, 1.0))
	panel.add_child(subtitle)

	var server_label := Label.new()
	server_label.text = "Adresse du serveur dédié (WebSocket)"
	server_label.add_theme_font_size_override("font_size", 17)
	panel.add_child(server_label)

	server_edit = LineEdit.new()
	server_edit.text = "ws://127.0.0.1:9080"
	server_edit.placeholder_text = "ws://127.0.0.1:9080"
	server_edit.custom_minimum_size = Vector2(560.0, 44.0)
	panel.add_child(server_edit)

	var online_button := Button.new()
	online_button.text = "Rejoindre en ligne"
	online_button.custom_minimum_size = Vector2(560.0, 46.0)
	online_button.pressed.connect(_on_online_pressed)
	panel.add_child(online_button)

	var solo_button := Button.new()
	solo_button.text = "Jouer en solo"
	solo_button.custom_minimum_size = Vector2(560.0, 46.0)
	solo_button.pressed.connect(_on_solo_pressed)
	panel.add_child(solo_button)

	status_label = Label.new()
	status_label.text = "Pour tester : lance le serveur dédié, puis deux clients avec cette adresse."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90, 1.0))
	panel.add_child(status_label)


func _on_online_pressed() -> void:
	var url := server_edit.text.strip_edges()
	if not url.begins_with("ws://") and not url.begins_with("wss://"):
		status_label.text = "Utilise une adresse ws:// ou wss://."
		return
	get_tree().set_meta("boomerang_server_url", url)
	get_tree().change_scene_to_file("res://scenes/online_game.tscn")


func _on_solo_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
