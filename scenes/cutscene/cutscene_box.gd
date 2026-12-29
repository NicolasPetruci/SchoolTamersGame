extends "res://scenes/dialogue/dialogue_box.gd"
## A caixa de diálogo das cenas (Story 10.1): a mesma caixa das conversas (papel,
## retrato, plaqueta, páginas, texto Grande, avanço automático, voz), alimentada
## pela cena em vez do Dialogue Manager. O roteiro é um só arquivo de passos, com
## movimentos, câmera e falas em chaves do ui.csv; o .dialogue só daria as falas
## e prenderia a cena a um NPC do mapa. Cancelar não avança aqui: segurado, ele
## pula a cena (CutscenePlayer).

## A última página da fala foi confirmada.
signal line_done
signal option_chosen(index: int)

var _options: PackedStringArray = []
var _speaker: NpcData
## A fala está esperando o jogador.
var _waiting := false
var _narrator := NpcData.new()


func _init() -> void:
	super()
	dim_alpha = 0.0


## Mostra `content`; `who` nulo = o caderno narra (sem retrato nem nome).
func present(who: NpcData, content: String, options: PackedStringArray = PackedStringArray(),
		highlight: bool = false, expression: StringName = &"") -> void:
	_speaker = who
	_npc = who if who != null else _narrator
	if not is_open():
		open()
	_name.text = tr(who.name_key) if who != null else ""
	_name.get_parent().visible = who != null
	_portrait.visible = who != null
	if who != null:
		_portrait.setup(who, expression)
		Sfx.voice(who.id)
	_clear_responses()
	## O que está escrito num bilhete sai na cor de vilão do tema (Story 10.4).
	if highlight:
		_text.add_theme_color_override("font_color", T.SERPENT_RED)
	else:
		_text.remove_theme_color_override("font_color")
	_options = options
	_pages = _paginate(content)
	_page = 0
	_waiting = true
	_show_page()


## A expressão que o retrato mostra agora ("" sem retrato).
func expression() -> StringName:
	return _portrait.expression() if _speaker != null else &""


func speaker() -> NpcData:
	return _speaker


func is_waiting_line() -> bool:
	return _waiting


func advance() -> void:
	if not is_open() or not _waiting or is_choosing():
		return
	if _page < _pages.size() - 1:
		_page += 1
		_show_page()
		return
	_waiting = false
	line_done.emit()


func choose(index: int) -> void:
	if not is_open() or not _waiting or index < 0 or index >= _buttons.size():
		return
	_waiting = false
	_clear_responses()
	_options = PackedStringArray()
	option_chosen.emit(index)


## Quanto a página de agora pede de leitura.
func reading_seconds() -> float:
	return auto_seconds(_text.text)


func read_time() -> float:
	return _read_time


## O relógio da leitura é o da cena (advance_time), não o do quadro.
func _process(_delta: float) -> void:
	pass


func tick(delta: float) -> void:
	if not is_open() or not _waiting or is_choosing():
		return
	_read_time += delta
	if AccessState.auto_dialogue and _read_time >= reading_seconds():
		advance()


func _show_page() -> void:
	_read_time = 0.0
	_text.text = _pages[_page]
	if _page == _pages.size() - 1 and not _options.is_empty():
		_show_options()
	_hint.visible = not is_choosing()


func _show_options() -> void:
	_clear_responses()
	for i in _options.size():
		var button := make_button(_options[i])
		button.name = "Response%d" % i
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.x = _text_width
		button.theme_type_variation = UiTheme.BUTTON_RESPONSE
		button.pressed.connect(choose.bind(i))
		_responses.add_child(button)
		_buttons.append(button)
	var ring: Array[Control] = []
	ring.assign(_buttons)
	link_focus(ring)
	if not _buttons.is_empty() and _buttons[0].is_visible_in_tree():
		_buttons[0].grab_focus()


## O cancelar é da cena (segurar pula).
func _input(event: InputEvent) -> void:
	if event.is_action(&"ui_cancel"):
		return
	super._input(event)


func _on_cancel() -> void:
	pass
