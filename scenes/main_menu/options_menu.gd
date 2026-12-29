extends Control

## Tela de opções do menu principal: o mesmo componente da aba do Caderno
## (Story 9.9), numa coluna que rola, com o Voltar sempre à vista.
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const OptionsPanel := preload("res://scenes/ui/options_panel.gd")
const Loc := preload("res://common/loc.gd")
const MAX_WIDTH := 460.0

var panel: OptionsPanel
var _title: Label
var _back: Button


func _ready() -> void:
	MusicDirector.play_menu()
	anchor_right = 1.0
	anchor_bottom = 1.0
	_build_ui()
	resized.connect(_layout)
	Access.changed.connect(_on_access_changed)
	Settings.language_changed.connect(_on_access_changed)
	_layout()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = T.NIGHT_900
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	add_child(background)

	_title = Label.new()
	Loc.bind(_title, "MENU.OPTIONS")
	_title.theme_type_variation = UiTheme.LABEL_TITLE
	add_child(_title)

	panel = OptionsPanel.new(1)
	add_child(panel)

	_back = Button.new()
	Loc.bind(_back, "COMMON.BACK")
	_back.pressed.connect(_on_back_pressed)
	add_child(_back)
	panel.link([_back])
	## Teclado e controle entram pelo primeiro volume.
	panel.audio.sliders[0].grab_focus.call_deferred()


func _layout() -> void:
	var margin := float(T.SAFE_MARGIN)
	var width := minf(MAX_WIDTH, size.x - 2.0 * margin)
	var left := floorf((size.x - width) / 2.0)
	_title.position = Vector2(left, T.SPACE_3)
	_back.size = _back.get_combined_minimum_size()
	_back.position = Vector2(left, size.y - T.SPACE_3 - _back.size.y)
	var top := _title.position.y + _title.get_combined_minimum_size().y + T.SPACE_2
	panel.place([Rect2(left, top, width, _back.position.y - T.SPACE_2 - top)])


func _on_access_changed(_key: StringName) -> void:
	_layout.call_deferred()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
