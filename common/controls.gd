extends Node
## Autoload Controls (Story 9.8): o dispositivo em uso (teclado/mouse ou controle)
## e o mapa de controles remapeável. Os padrões são os do Input Map do projeto; o
## que o jogador troca fica em settings.cfg, seção "controls", uma chave por
## esquema e ação ("kb.interact", "pad.interact"). Valor que não se entende vale o
## padrão. Algumas teclas são a rede de segurança dos menus (setas, Enter, Esc e
## o analógico esquerdo) e não podem ser tiradas nem dadas a outra ação.

## O dispositivo ou um botão mudou: os glifos se redesenham.
signal glyphs_changed

const KEYBOARD := &"kb"
const PAD := &"pad"
const SECTION := "controls"
const VIBRATION_KEY := "vibration"
const FAMILY_XBOX := &"xbox"
const FAMILY_PLAYSTATION := &"ps"
## Alavanca com folga e mouse esbarrado não trocam o dispositivo (os glifos
## ficariam piscando).
const STICK_THRESHOLD := 0.5
const MOUSE_THRESHOLD := 6.0

const WORLD := &"world"
const MENU := &"menu"
const COMBAT := &"combat"
const CUTSCENE := &"cutscene"

## Ações remapeáveis, na ordem da tela, e onde cada uma vale: duas ações só
## brigam por um botão se valem no mesmo lugar.
const ACTIONS := {
	&"ui_accept": [MENU, COMBAT],
	&"ui_cancel": [MENU, COMBAT, CUTSCENE],
	&"move_up": [WORLD, COMBAT],
	&"move_down": [WORLD, COMBAT],
	&"move_left": [WORLD, COMBAT],
	&"move_right": [WORLD, COMBAT],
	&"interact": [WORLD],
	&"open_notebook": [WORLD, MENU],
	&"toggle_bag": [WORLD, MENU, COMBAT],
	&"notebook_tab_prev": [MENU],
	&"notebook_tab_next": [MENU],
	&"student_intervene": [COMBAT],
	&"combat_log": [COMBAT],
	&"cutscene_fast": [CUTSCENE],
	&"combat_cursor": [COMBAT],
	&"combat_details": [COMBAT],
	&"camera_up": [COMBAT],
	&"camera_down": [COMBAT],
	&"camera_left": [COMBAT],
	&"camera_right": [COMBAT],
	&"zoom_in": [COMBAT],
	&"zoom_out": [COMBAT],
	&"toggle_fullscreen": [WORLD, MENU, COMBAT],
}
## Só de teclado: é comando da janela, e no controle há a caixa nas Opções.
const KEYBOARD_ONLY: Array[StringName] = [&"toggle_fullscreen"]
## Pares que já dividem um botão de propósito (a câmera e o cursor no WASD; o
## Espaço que confirma no menu e abre a bolsa no mapa).
const SHARED := [
	[&"move_up", &"camera_up"], [&"move_down", &"camera_down"],
	[&"move_left", &"camera_left"], [&"move_right", &"camera_right"],
	[&"ui_accept", &"toggle_bag"],
]
## Enter, Enter do teclado numérico, Esc, setas e F11.
const RESERVED_KEYS: Array[int] = [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_F11]

var _pad := false
## O controle em uso (o da vibração e o do aviso de desconexão).
var pad_device := 0
var _family := FAMILY_XBOX
var _defaults := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action: StringName in ACTIONS:
		_defaults[action] = InputMap.action_get_events(action)
	Settings.loaded.connect(apply_all)
	apply_all()
	## Por último na raiz para ver o evento antes de alguma tela o consumir.
	get_tree().root.child_entered_tree.connect(_on_root_child_entered)
	_stay_last.call_deferred()


func _input(event: InputEvent) -> void:
	observe(event)


func _on_root_child_entered(node: Node) -> void:
	if node != self:
		_stay_last.call_deferred()


func _stay_last() -> void:
	if not is_inside_tree():
		return
	## O aviso do controle desconectado precisa ler antes das telas para as
	## segurar; este lê antes dele, e o WindowSetup se põe depois de todos.
	var pause := get_parent().get_node_or_null("ControllerPause")
	if pause != null:
		get_parent().move_child(pause, -1)
	get_parent().move_child(self, -1)


# --- Dispositivo em uso ---

func is_pad() -> bool:
	return _pad


func scheme() -> StringName:
	return PAD if _pad else KEYBOARD


func family() -> StringName:
	return _family


## Só a entrada que o jogador quis: aperto, alavanca além da folga, mouse andando.
func observe(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed \
			or event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_THRESHOLD:
		_set_device(true, event.device)
	elif event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed \
			or event is InputEventMouseMotion and event.relative.length() >= MOUSE_THRESHOLD:
		_set_device(false, pad_device)


static func family_of(joy_name: String) -> StringName:
	var lower := joy_name.to_lower()
	for mark: String in ["playstation", "dualshock", "dualsense", "sony", "ps3", "ps4", "ps5"]:
		if lower.contains(mark):
			return FAMILY_PLAYSTATION
	return FAMILY_XBOX


func _set_device(pad: bool, device: int) -> void:
	var new_family := _family
	if pad:
		new_family = family_of(Input.get_joy_name(maxi(device, 0)))
		pad_device = maxi(device, 0)
	if pad == _pad and new_family == _family:
		return
	_pad = pad
	_family = new_family
	glyphs_changed.emit()


# --- Mapa de controles ---

## "k:<tecla física>", "b:<botão>" ou "a:<eixo>:<sentido>".
static func code_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return "k:%d" % (event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	if event is InputEventJoypadButton:
		return "b:%d" % event.button_index
	if event is InputEventJoypadMotion:
		return "a:%d:%d" % [event.axis, 1 if event.axis_value >= 0.0 else -1]
	return ""


## Null se o texto não é um código válido.
static func event_of(code: String) -> InputEvent:
	var parts := code.split(":")
	if parts.size() < 2 or not parts[1].is_valid_int():
		return null
	var number := parts[1].to_int()
	match parts[0]:
		"k":
			if parts.size() != 2 or number <= 0 or OS.get_keycode_string(number as Key) == "":
				return null
			var key := InputEventKey.new()
			key.physical_keycode = number as Key
			key.device = -1
			return key
		"b":
			if parts.size() != 2 or number < 0 or number >= JOY_BUTTON_SDL_MAX:
				return null
			var button := InputEventJoypadButton.new()
			button.button_index = number as JoyButton
			button.device = -1
			return button
		"a":
			if parts.size() != 3 or number < 0 or number >= JOY_AXIS_SDL_MAX or not parts[2] in ["1", "-1"]:
				return null
			var motion := InputEventJoypadMotion.new()
			motion.axis = number as JoyAxis
			motion.axis_value = float(parts[2])
			motion.device = -1
			return motion
	return null


static func scheme_of(code: String) -> StringName:
	return KEYBOARD if code.begins_with("k:") else PAD


## A rede de segurança dos menus, o analógico esquerdo e o botão do sistema.
static func is_reserved(code: String) -> bool:
	if code.begins_with("k:"):
		return RESERVED_KEYS.has(code.substr(2).to_int())
	return code.begins_with("a:0:") or code.begins_with("a:1:") or code == "b:%d" % JOY_BUTTON_GUIDE


func actions_for(which: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for action: StringName in ACTIONS:
		if which == KEYBOARD or not KEYBOARD_ONLY.has(action):
			out.append(action)
	return out


## Os códigos da ação no esquema, o principal na frente.
func codes_of(action: StringName, which: StringName) -> Array[String]:
	var out: Array[String] = []
	if not InputMap.has_action(action):
		return out
	for event in InputMap.action_get_events(action):
		var code := code_of(event)
		if code != "" and scheme_of(code) == which and not (event is InputEventKey and event.alt_pressed):
			out.append(code)
	return out


## O que o glifo mostra. "" = a ação não tem nada neste esquema.
func primary_code(action: StringName, which: StringName) -> String:
	var codes := codes_of(action, which)
	return "" if codes.is_empty() else codes[0]


## O que o jogador pode trocar (o principal fora da rede de segurança).
func bound_code(action: StringName, which: StringName) -> String:
	for code in codes_of(action, which):
		if not is_reserved(code):
			return code
	return ""


## As outras ações que já usam `code` num lugar onde `action` também vale.
func conflicts(action: StringName, which: StringName, code: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for other: StringName in actions_for(which):
		if other == action or _share(action, other) or not codes_of(other, which).has(code):
			continue
		for context: StringName in ACTIONS[action]:
			if (ACTIONS[other] as Array).has(context):
				out.append(other)
				break
	return out


func rebind(action: StringName, code: String) -> bool:
	if event_of(code) == null or is_reserved(code):
		return false
	Settings.set_value(SECTION, "%s.%s" % [scheme_of(code), action], code)
	apply(action)
	glyphs_changed.emit()
	return true


## A troca do conflito: quem tinha `code` fica com o botão que `action` largou.
## Recusa (false) se alguma delas ficaria sem botão ou brigando com uma terceira.
func swap(action: StringName, code: String) -> bool:
	var which := scheme_of(code)
	var others := conflicts(action, which, code)
	var old := bound_code(action, which)
	for other in others:
		if old == "":
			## A outra só pode ficar sem este se ainda tiver o de segurança.
			if codes_of(other, which).all(func(c: String) -> bool: return c == code):
				return false
		elif conflicts(other, which, old).any(func(c: StringName) -> bool: return c != action):
			return false
	if not rebind(action, code):
		return false
	for other in others:
		Settings.set_value(SECTION, "%s.%s" % [which, other], old)
		apply(other)
	glyphs_changed.emit()
	return true


func restore_defaults(which: StringName) -> void:
	for action: StringName in ACTIONS:
		Settings.erase_value(SECTION, "%s.%s" % [which, action])
	apply_all()


func apply_all() -> void:
	for action: StringName in ACTIONS:
		apply(action)
	glyphs_changed.emit()


## Refaz os eventos da ação: o escolhido na frente, a rede de segurança atrás.
func apply(action: StringName) -> void:
	var events: Array[InputEvent] = []
	for which: StringName in [KEYBOARD, PAD]:
		var defaults: Array = _defaults[action].filter(func(e: InputEvent) -> bool: return scheme_of(code_of(e)) == which)
		## `false` = nada gravado (ConfigFile não aceita padrão nulo).
		var raw: Variant = Settings.get_value(SECTION, "%s.%s" % [which, action], false)
		if raw is bool:
			events.append_array(defaults)
			continue
		var fixed: Array = defaults.filter(func(e: InputEvent) -> bool:
			return is_reserved(code_of(e)) or (e is InputEventKey and e.alt_pressed))
		var chosen: InputEvent = null
		if raw is String and raw != "" and scheme_of(raw) == which and not is_reserved(raw):
			chosen = event_of(raw)
		if raw is String and raw == "" and not fixed.is_empty():
			## A troca deixou a ação só com a rede de segurança.
			events.append_array(fixed)
		elif chosen == null:
			events.append_array(defaults)
		else:
			events.append(chosen)
			events.append_array(fixed)
	InputMap.action_erase_events(action)
	for event in events:
		InputMap.action_add_event(action, event)


# --- Vibração ---

func vibration_enabled() -> bool:
	var raw: Variant = Settings.get_value(SECTION, VIBRATION_KEY, true)
	return raw if raw is bool else true


func set_vibration_enabled(enabled: bool) -> void:
	Settings.set_value(SECTION, VIBRATION_KEY, enabled)


static func _share(a: StringName, b: StringName) -> bool:
	return SHARED.any(func(pair: Array) -> bool: return pair.has(a) and pair.has(b))
