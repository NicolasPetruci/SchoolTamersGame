extends Control

## Tela de opções do menu principal: os volumes (Story 9.7, os mesmos da aba do
## Caderno, gravados no settings.cfg), o remapeamento, a vibração e a tela cheia.
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const AudioOptions := preload("res://scenes/ui/audio_options.gd")
const ControlOptions := preload("res://scenes/ui/control_options.gd")

func _ready() -> void:
	MusicDirector.play_menu()
	anchor_right = 1.0
	anchor_bottom = 1.0
	_build_ui()

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.NIGHT_900
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	var panel := VBoxContainer.new()
	panel.position = Vector2(48, 16)
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)

	var title := Label.new()
	title.text = tr("MENU.OPTIONS")
	title.theme_type_variation = UiTheme.LABEL_TITLE
	panel.add_child(title)

	var audio := AudioOptions.new()
	panel.add_child(audio)

	var controls := ControlOptions.new()
	panel.add_child(controls)

	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_on_back_pressed)
	panel.add_child(back_btn)
	var ring: Array[Control] = []
	ring.append_array(audio.sliders)
	ring.append_array(controls.items())
	ring.append(back_btn)
	for i in ring.size():
		var previous := ring[i].get_path_to(ring[(i - 1 + ring.size()) % ring.size()])
		var next := ring[i].get_path_to(ring[(i + 1) % ring.size()])
		ring[i].focus_neighbor_top = previous
		ring[i].focus_neighbor_bottom = next
		ring[i].focus_previous = previous
		ring[i].focus_next = next
	## Teclado e controle entram pelo primeiro volume.
	audio.sliders[0].grab_focus.call_deferred()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
