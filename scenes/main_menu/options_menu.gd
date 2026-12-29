extends Control

## Tela de opções do menu principal: os volumes (Story 9.7, os mesmos da aba do
## Caderno, gravados no settings.cfg) e tela cheia, ainda sem gravar.
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const AudioOptions := preload("res://scenes/ui/audio_options.gd")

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

	panel.add_child(Label.new())

	var fullscreen_check := CheckBox.new()
	fullscreen_check.text = tr("OPTIONS.FULLSCREEN")
	fullscreen_check.button_pressed = WindowSetup.is_fullscreen()
	fullscreen_check.toggled.connect(WindowSetup.set_fullscreen)
	## F11 e Alt+Enter mudam o modo com a tela aberta: a caixa acompanha.
	get_window().size_changed.connect(func() -> void:
		fullscreen_check.set_pressed_no_signal(WindowSetup.is_fullscreen()))
	panel.add_child(fullscreen_check)

	panel.add_child(Label.new())

	var back_btn := Button.new()
	back_btn.text = tr("COMMON.BACK")
	back_btn.pressed.connect(_on_back_pressed)
	panel.add_child(back_btn)
	## Teclado e controle entram pelo primeiro volume.
	audio.sliders[0].grab_focus.call_deferred()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
