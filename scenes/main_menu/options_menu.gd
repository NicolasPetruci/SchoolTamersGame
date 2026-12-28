extends Control

## Tela de opcoes bem simples de proposito (nao e' o foco do pedido) — so'
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## volume master e tela cheia, sem persistir a escolha entre sessoes ainda.
var _master_bus_index: int = AudioServer.get_bus_index("Master")

func _ready() -> void:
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
	panel.position = Vector2(48, 40)
	panel.custom_minimum_size = Vector2(320, 0)
	add_child(panel)

	var title := Label.new()
	title.text = tr("MENU.OPTIONS")
	title.theme_type_variation = UiTheme.LABEL_TITLE
	panel.add_child(title)
	panel.add_child(Label.new())

	var volume_label := Label.new()
	volume_label.text = tr("OPTIONS.VOLUME")
	panel.add_child(volume_label)

	var volume_slider := HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.01
	volume_slider.value = db_to_linear(AudioServer.get_bus_volume_db(_master_bus_index))
	volume_slider.value_changed.connect(_on_volume_changed)
	panel.add_child(volume_slider)

	panel.add_child(Label.new())

	var fullscreen_check := CheckBox.new()
	fullscreen_check.text = tr("OPTIONS.FULLSCREEN")
	fullscreen_check.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	panel.add_child(fullscreen_check)

	panel.add_child(Label.new())

	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_on_back_pressed)
	panel.add_child(back_btn)

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(_master_bus_index, linear_to_db(maxf(value, 0.0001)))

func _on_fullscreen_toggled(pressed: bool) -> void:
	var mode := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
