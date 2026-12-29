extends VBoxContainer
## O que a aba Opções do Caderno e a tela de Opções do menu têm de controles
## (Story 9.8): a tela de remapeamento, a vibração e a tela cheia. Entra por
## preload.

const ControlsScreen := preload("res://scenes/ui/controls_screen.gd")
const Loc := preload("res://common/loc.gd")

var remap: Button
var vibration: CheckBox
var fullscreen: CheckBox
var _screen: ControlsScreen


func _init() -> void:
	name = "ControlOptions"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)


func _ready() -> void:
	vibration.set_pressed_no_signal(Controls.vibration_enabled())
	fullscreen.set_pressed_no_signal(WindowSetup.is_fullscreen())
	## F11 e Alt+Enter mudam o modo com a tela aberta: a caixa acompanha.
	get_window().size_changed.connect(func() -> void:
		fullscreen.set_pressed_no_signal(WindowSetup.is_fullscreen()))


## Os três controles, na ordem da tela (para o anel do foco de quem os usa).
func items() -> Array[Control]:
	if remap == null:
		_build()
	return [remap, vibration, fullscreen]


func screen() -> ControlsScreen:
	return _screen


func open_screen() -> void:
	if _screen == null:
		_screen = ControlsScreen.new()
		add_child(_screen)
		_screen.closed.connect(func() -> void:
			if is_inside_tree() and remap.is_visible_in_tree():
				remap.grab_focus())
	_screen.open()


func _enter_tree() -> void:
	if remap == null:
		_build()


func _build() -> void:
	remap = Button.new()
	remap.name = "Remap"
	Loc.bind(remap, "OPTIONS.CONTROLS")
	remap.pressed.connect(open_screen)
	add_child(remap)
	vibration = CheckBox.new()
	vibration.name = "Vibration"
	Loc.bind(vibration, "OPTIONS.VIBRATION")
	vibration.toggled.connect(Controls.set_vibration_enabled)
	add_child(vibration)
	fullscreen = CheckBox.new()
	fullscreen.name = "Fullscreen"
	Loc.bind(fullscreen, "OPTIONS.FULLSCREEN")
	fullscreen.toggled.connect(WindowSetup.set_fullscreen)
	add_child(fullscreen)
	for button: Button in [remap, vibration, fullscreen]:
		button.focus_mode = Control.FOCUS_ALL
		button.mouse_entered.connect(button.grab_focus)
