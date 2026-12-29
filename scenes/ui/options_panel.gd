extends Control
## As Opções do jogo (Story 9.9): o mesmo componente na aba do Caderno (duas
## colunas, uma por página) e no menu principal (uma). Quatro grupos, cada opção
## com uma linha que a explica; cada coluna rola e a rolagem segue o foco. Mouse,
## teclado e controle; tudo vale na hora e fica gravado. Entra por preload.

const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const AudioOptions := preload("res://scenes/ui/audio_options.gd")
const ControlOptions := preload("res://scenes/ui/control_options.gd")
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const Loc := preload("res://common/loc.gd")
## Caixas de ligar e desligar da seção Acessibilidade.
const TOGGLES: Array[StringName] = [&"reduce_effects", &"captions", &"hold_toggle", &"auto_dialogue"]
## As escolhas, na ordem da tela.
const CHOICES: Array[StringName] = [&"rhythm", &"reaction_time", &"text_size", &"colorblind", &"dice_speed"]

var audio: AudioOptions
var controls: ControlOptions
## O idioma do jogo (Story 10.7).
var language: Button
## chave -> Button (escolhas) ou CheckBox (caixas).
var choices := {}
var toggles := {}
var _scrolls: Array[ScrollContainer] = []
var _ring: Array[Control] = []


func _init(columns: int = 1) -> void:
	name = "OptionsPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lists: Array[VBoxContainer] = []
	for i in columns:
		var scroll := ScrollContainer.new()
		scroll.name = "Column%d" % i
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		add_child(scroll)
		StickScroll.attach(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll.add_child(list)
		_scrolls.append(scroll)
		lists.append(list)
	_build(lists[0], lists[columns - 1])


## Os controles focáveis, na ordem em que o foco anda.
func ring() -> Array[Control]:
	return _ring


func scrolls() -> Array[ScrollContainer]:
	return _scrolls


## Uma coluna por retângulo, nas coordenadas de quem contém este nó.
func place(rects: Array[Rect2]) -> void:
	position = Vector2.ZERO
	for i in _scrolls.size():
		_scrolls[i].position = rects[i].position
		_scrolls[i].size = rects[i].size


## Um anel só, de cima a baixo e de uma coluna para a outra.
func link(extra: Array[Control] = []) -> void:
	var all: Array[Control] = []
	all.append_array(_ring)
	all.append_array(extra)
	for i in all.size():
		var item := all[i]
		var previous := item.get_path_to(all[(i - 1 + all.size()) % all.size()])
		var next := item.get_path_to(all[(i + 1) % all.size()])
		item.focus_neighbor_top = previous
		item.focus_neighbor_bottom = next
		item.focus_previous = previous
		item.focus_next = next


## Os valores de agora, sem som nem gravação.
func refresh() -> void:
	audio.refresh()
	language.text = language_text()
	for key: StringName in choices:
		var button: Button = choices[key]
		button.text = choice_text(key)
	for key: StringName in toggles:
		(toggles[key] as CheckBox).set_pressed_no_signal(Access.value(key))


func language_text() -> String:
	return tr("OPTIONS.CHOICE").format({"name": tr("OPTIONS.LANGUAGE"),
			"value": Settings.LANGUAGE_NAMES[Settings.language()]})


## Anda nos idiomas, dando a volta.
func cycle_language(step: int) -> void:
	var at := Settings.LOCALES.find(Settings.language())
	Settings.set_language(Settings.LOCALES[posmod(at + step, Settings.LOCALES.size())])


func choice_text(key: StringName) -> String:
	var prefix := "OPTIONS." + String(key).to_upper()
	return tr("OPTIONS.CHOICE").format({"name": tr(prefix), "value": tr("%s.%d" % [prefix, Access.value(key)])})


## Anda nas escolhas, dando a volta.
func cycle(key: StringName, step: int) -> void:
	var count: int = Access.CHOICES[key]
	Access.set_value(key, posmod(Access.value(key) + step, count))
	(choices[key] as Button).text = choice_text(key)


func _ready() -> void:
	Access.changed.connect(_on_access_changed)
	Settings.language_changed.connect(_on_language_changed)
	refresh()


func _on_access_changed(_key: StringName) -> void:
	refresh()


func _on_language_changed(_locale: String) -> void:
	refresh()


func _on_language_input(event: InputEvent) -> void:
	for entry: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action(entry[0]):
			language.accept_event()
			if event.is_action_pressed(entry[0]):
				cycle_language(entry[1])
			return


func _build(left: VBoxContainer, right: VBoxContainer) -> void:
	_header(left, "OPTIONS.GROUP.SOUND", "OPTIONS.AUDIO.HINT")
	audio = AudioOptions.new()
	left.add_child(audio)
	for slider in audio.sliders:
		_follow(slider, slider)
		_ring.append(slider)
	controls = ControlOptions.new()
	left.add_child(controls)
	controls.items()
	_header(left, "OPTIONS.GROUP.VIDEO")
	_move(controls.fullscreen, left, "OPTIONS.FULLSCREEN_HINT")
	_header(left, "OPTIONS.GROUP.CONTROLS")
	_move(controls.remap, left, "OPTIONS.CONTROLS_HINT")
	_move(controls.vibration, left, "OPTIONS.VIBRATION_HINT")
	_header(left, "OPTIONS.GROUP.LANGUAGE")
	language = Button.new()
	language.name = "Language"
	language.alignment = HORIZONTAL_ALIGNMENT_LEFT
	language.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	language.pressed.connect(cycle_language.bind(1))
	language.gui_input.connect(_on_language_input)
	_row(left, language, "OPTIONS.LANGUAGE_HINT")
	_header(right, "OPTIONS.GROUP.ACCESS")
	for key in CHOICES:
		var button := Button.new()
		button.name = "Choice" + String(key).to_pascal_case()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(cycle.bind(key, 1))
		button.gui_input.connect(_on_choice_input.bind(key, button))
		choices[key] = button
		_row(right, button, "OPTIONS.%s_HINT" % String(key).to_upper())
	for key in TOGGLES:
		var box := CheckBox.new()
		box.name = "Toggle" + String(key).to_pascal_case()
		Loc.bind(box, "OPTIONS." + String(key).to_upper())
		box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.toggled.connect(func(on: bool) -> void: Access.set_value(key, on))
		toggles[key] = box
		_row(right, box, "OPTIONS.%s_HINT" % String(key).to_upper())


## Esquerda e direita trocam o valor sem tirar o foco.
func _on_choice_input(event: InputEvent, key: StringName, button: Button) -> void:
	for entry: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action(entry[0]):
			button.accept_event()
			if event.is_action_pressed(entry[0]):
				cycle(key, entry[1])
			return


func _header(list: VBoxContainer, key: String, hint_key: String = "") -> void:
	var title := Label.new()
	title.theme_type_variation = UiTheme.LABEL_ACCENT
	Loc.bind(title, key, true)
	list.add_child(title)
	list.add_child(HSeparator.new())
	if hint_key != "":
		list.add_child(_hint(hint_key))


func _hint(key: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = UiTheme.LABEL_MUTED
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Loc.bind(label, key)
	return label


## O controle e a linha que o explica, juntos para a rolagem mostrar os dois.
func _row(list: VBoxContainer, control: Control, hint_key: String) -> void:
	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	list.add_child(row)
	control.focus_mode = Control.FOCUS_ALL
	control.mouse_entered.connect(control.grab_focus)
	row.add_child(control)
	row.add_child(_hint(hint_key))
	_follow(control, row)
	_ring.append(control)


## Os botões que o ControlOptions monta vão para os grupos deles.
func _move(control: Button, list: VBoxContainer, hint_key: String) -> void:
	control.get_parent().remove_child(control)
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	list.add_child(row)
	row.add_child(control)
	row.add_child(_hint(hint_key))
	_follow(control, row)
	_ring.append(control)


## Depois de a rolagem seguir o foco, mostra também a explicação (e o título do
## primeiro grupo).
func _follow(control: Control, block: Control) -> void:
	control.focus_entered.connect(_show_block.bind(block), CONNECT_DEFERRED)


func _show_block(block: Control) -> void:
	for scroll in _scrolls:
		if not scroll.is_ancestor_of(block):
			continue
		if not _ring.is_empty() and block == _ring[0]:
			scroll.scroll_vertical = 0
		elif block.is_inside_tree():
			scroll.ensure_control_visible(block)
