extends CanvasLayer
## Aviso de controle desconectado (Story 8.5; arquitetura: UI Layer Map). Só
## aparece para quem estava jogando no controle (o último dispositivo usado) e
## some quando ele volta ou quando se usa teclado ou mouse.
##
## No solo a árvore pausa. Numa partida em rede (há um nó no grupo
## `keeps_running`) só a entrada daqui é bloqueada: a rede, o host e o relógio
## da reação continuam.

const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")

## Acima dos saves (30) e abaixo do debug (40).
const LAYER := 35
## Alavanca parada com folga não conta como uso do controle.
const STICK_DEADZONE := 0.5
## Mouse esbarrado não conta como troca de dispositivo (pixels).
const MOUSE_NUDGE := 2.0

var _using_joypad := false
var _paused_before := false
var _pausing := false
var _root: Control


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func is_showing() -> bool:
	return visible


## O texto do aviso (para os testes).
func message() -> String:
	return (_root.find_child("Message", true, false) as Label).text


func _build_ui() -> void:
	_root = ColorRect.new()
	(_root as ColorRect).color = T.scrim(0.9)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", T.SPACE_3)
	_root.add_child(column)
	for entry: Array in [["Message", UiTheme.LABEL_TITLE], ["Hint", &""]]:
		var label := Label.new()
		label.name = entry[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.theme_type_variation = entry[1]
		column.add_child(label)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		dismiss()
	elif _using_joypad:
		_show_warning()


func _show_warning() -> void:
	if visible:
		return
	(_root.find_child("Message", true, false) as Label).text = tr("CONTROLLER.RECONNECT")
	(_root.find_child("Hint", true, false) as Label).text = tr("CONTROLLER.RECONNECT_HINT")
	visible = true
	_pausing = get_tree().get_first_node_in_group(&"keeps_running") == null
	if _pausing:
		_paused_before = get_tree().paused
		get_tree().paused = true


func dismiss() -> void:
	if not visible:
		return
	visible = false
	if _pausing:
		get_tree().paused = _paused_before
		_pausing = false


func _input(event: InputEvent) -> void:
	var joypad: bool = event is InputEventJoypadButton and event.pressed \
			or event is InputEventJoypadMotion and absf(event.axis_value) > STICK_DEADZONE
	var desktop: bool = event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed \
			or event is InputEventMouseMotion and event.relative.length() > MOUSE_NUDGE
	if joypad:
		_using_joypad = true
	elif desktop:
		_using_joypad = false
	if not visible:
		return
	## Com o aviso na tela nada chega ao jogo; o toque que o fecha também não.
	get_viewport().set_input_as_handled()
	if joypad or desktop:
		dismiss()
