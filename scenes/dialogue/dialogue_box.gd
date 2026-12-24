extends "res://scenes/common/modal_screen.gd"
## A caixa de diálogo (Story 6.1, UX-DR12): papel na parte de baixo, retrato à
## esquerda, plaqueta com o nome, a fala e as respostas em lista. Confirmar (ou
## clicar) avança; nas respostas, escolhe. Cancelar nunca foge da escolha nem
## escolhe: durante as falas também avança, e nas respostas é engolido. A caixa
## só informa o tom escolhido (`answered`): quem abre decide o que ele rende e,
## por `mood_resolver`, qual ícone o retrato mostra (Story 6.2).
## Entra por preload.

## Sai uma vez por conversa, na escolha. `tone`: &"negativa", &"neutra" ou &"positiva".
signal answered(npc_id: StringName, tone: StringName)

const NpcPortrait := preload("res://scenes/dialogue/npc_portrait.gd")

const LAYER := 15
## Como os ChoiceDialog: o mapa sabe que há um diálogo aberto e a luta que
## começa o tira da frente (cancel).
const OVERWORLD_DIALOG_GROUP := &"overworld_dialog"
## Cores da DESIGN.md.
const COLOR_PAPER := Color("#efe4c8")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const COLOR_HOVER := Color("#e6dab8")
const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const MAX_WIDTH := 760.0
const SCREEN_MARGIN := 8.0
const PADDING := 8.0
const SEPARATION := 10
## Fala maior que isto vira páginas (folga para as traduções mais longas).
const MAX_LINES := 3
## Janela baixa (640x360): letra e retrato menores.
const SMALL_HEIGHT := 500.0
const FONT_SIZE := 16
const SMALL_FONT_SIZE := 12
const PORTRAIT := Vector2(112, 140)
const SMALL_PORTRAIT := Vector2(72, 90)

## Quem busca a próxima fala: `func(key: String) -> DialogueLine`. Vazio = o
## Dialogue Manager; os testes injetam um lento.
var line_source := Callable()
## `func(npc_id: StringName, tone: StringName) -> int`, chamado uma vez na
## escolha: -1, 0 ou 1 é o ícone do retrato (perdeu, nada, ganhou pontos). Vazio
## = sem ícone. A caixa não conhece a amizade.
var mood_resolver := Callable()

var _npc: NpcData
var _context: DialogueContext
var _line: DialogueLine
var _pages: PackedStringArray = []
var _page := 0
## Esperando o Dialogue Manager: nada avança nem escolhe.
var _busy := false
var _answered := false
## Muda a cada abertura e fechamento: a fala que chega atrasada é descartada.
var _generation := 0
var _font_size := FONT_SIZE
var _text_width := 0.0
var _panel: PanelContainer
var _portrait: NpcPortrait
var _name: Label
var _text: Label
var _hint: Label
var _responses: VBoxContainer
var _buttons: Array[Button] = []


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.25


# --- API pública ---

## Abre a conversa `cue` de `npc`. false (nada abre) se já está aberta ou o cue
## não existe.
func open_conversation(npc: NpcData, cue: String, context: DialogueContext) -> bool:
	if is_open() or npc == null or npc.dialogue == null or not npc.dialogue.cues.has(cue):
		return false
	_npc = npc
	_context = context
	open()
	_fetch(cue)
	return true


## Fecha sem escolher: a luta que começa (OverworldUi.cancel_dialogs).
func cancel() -> void:
	close()


func npc_name() -> String:
	return _name.text if _name != null else ""


## A página da fala que está na tela.
func text() -> String:
	return _text.text if _text != null else ""


func pages() -> PackedStringArray:
	return _pages


## Os botões das respostas; vazio fora da escolha.
func buttons() -> Array[Button]:
	return _buttons


func is_choosing() -> bool:
	return not _buttons.is_empty()


func portrait() -> NpcPortrait:
	return _portrait


func panel() -> PanelContainer:
	return _panel


## Avança uma página ou uma fala; na escolha não faz nada.
func advance() -> void:
	if not is_open() or _busy or _line == null or is_choosing():
		return
	if _page < _pages.size() - 1:
		_page += 1
		_show_page()
		return
	## O addon devolve "" no fim; com "" ele recomeçaria o arquivo.
	if _line.next_id.is_empty():
		close()
		return
	_fetch(_line.next_id)


func choose(index: int) -> void:
	if not is_open() or _busy or _answered or index < 0 or index >= _buttons.size():
		return
	_answered = true
	var response: DialogueResponse = _line.responses[index]
	var tone := &""
	for tag: String in response.tags:
		if DialogueCatalog.TONES.has(tag):
			tone = StringName(tag)
	_clear_responses()
	var mood := NpcPortrait.MOOD_NONE
	if mood_resolver.is_valid():
		mood = mood_resolver.call(_npc.id, tone)
	_portrait.set_mood(mood)
	var generation := _generation
	answered.emit(_npc.id, tone)
	## Quem ouviu pode ter fechado a caixa.
	if generation == _generation:
		_fetch(response.next_id)


# --- Ganchos da ModalScreen ---

func _build_content() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_PAPER
	style.border_color = COLOR_PAPER_SHADE
	style.set_border_width_all(3)
	style.set_content_margin_all(PADDING)
	_panel.add_theme_stylebox_override("panel", style)
	## Preso embaixo, no meio, crescendo para cima.
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = -SCREEN_MARGIN
	_panel.offset_bottom = -SCREEN_MARGIN
	## O clique no papel vale como no fundo.
	_panel.gui_input.connect(_on_backdrop_gui_input)
	add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SEPARATION)
	_panel.add_child(row)

	_portrait = NpcPortrait.new()
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_portrait)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)

	var plate := PanelContainer.new()
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = COLOR_FOCUS
	plate_style.border_color = COLOR_INK
	plate_style.set_border_width_all(1)
	plate_style.content_margin_left = 8.0
	plate_style.content_margin_right = 8.0
	plate.add_theme_stylebox_override("panel", plate_style)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(plate)
	_name = _make_label()
	plate.add_child(_name)

	_text = _make_label()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text)

	_responses = VBoxContainer.new()
	_responses.add_theme_constant_override("separation", 3)
	column.add_child(_responses)

	_hint = _make_label()
	_hint.text = "▼"
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(_hint)


func _on_opened() -> void:
	add_to_group(OVERWORLD_DIALOG_GROUP)
	_generation += 1
	_busy = false
	_answered = false
	_line = null
	_pages = PackedStringArray()
	_page = 0
	_clear_responses()
	_name.text = tr(_npc.name_key)
	_text.text = ""
	_hint.visible = false
	_portrait.setup(_npc)
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1152, 648)
	var small := view.y < SMALL_HEIGHT
	_font_size = SMALL_FONT_SIZE if small else FONT_SIZE
	var portrait_size := SMALL_PORTRAIT if small else PORTRAIT
	_portrait.custom_minimum_size = portrait_size
	var width := minf(MAX_WIDTH, view.x - 2.0 * SCREEN_MARGIN)
	_panel.custom_minimum_size.x = width
	_panel.offset_left = -width / 2.0
	_panel.offset_right = width / 2.0
	_text_width = width - 2.0 * PADDING - portrait_size.x - SEPARATION
	for label: Label in [_name, _text, _hint]:
		label.add_theme_font_size_override("font_size", _font_size)
	_text.custom_minimum_size.x = _text_width


func _on_closed() -> void:
	remove_from_group(OVERWORLD_DIALOG_GROUP)
	_generation += 1
	_busy = false
	_line = null
	_clear_responses()


func _on_cancel() -> void:
	advance()


## Confirmar (Enter, Espaço, A) avança ou escolhe; `interact` (E, X) só avança,
## para quem abriu a conversa com ele. Pressionar e soltar são consumidos, para o
## botão nunca ser apertado pela GUI; só o primeiro aperto vale (eco não).
func _handle_input(event: InputEvent) -> bool:
	var accept := event.is_action(&"ui_accept")
	if not accept and not event.is_action(&"interact"):
		return false
	var action := &"ui_accept" if accept else &"interact"
	if event.is_action_pressed(action) and not event.is_echo():
		if not is_choosing():
			advance()
		elif accept:
			choose(_buttons.find(get_viewport().gui_get_focus_owner() as Button))
	return true


## Clique esquerdo avança (a base cuida do direito).
func _on_backdrop_gui_input(event: InputEvent) -> void:
	super._on_backdrop_gui_input(event)
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			advance()


# --- Interno ---

func _make_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", COLOR_INK)
	return label


## A próxima fala. A busca é assíncrona: se a caixa fechar (ou for liberada) no
## meio, a resposta é descartada.
func _fetch(key: String) -> void:
	_busy = true
	var generation := _generation
	var line: DialogueLine
	if line_source.is_valid():
		line = await line_source.call(key)
	else:
		## Skip: o diálogo nunca muda o jogo.
		line = await _npc.dialogue.get_next_dialogue_line(key, [_context], DMConstants.MutationBehaviour.Skip)
	if not is_instance_valid(self) or generation != _generation:
		return
	_busy = false
	if line == null:
		close()
		return
	_line = line
	_pages = _paginate(_translated(line.text, line.static_id))
	_page = 0
	_show_page()


## Sem tradução da chave o addon devolve o próprio id: mostra o texto original.
func _translated(shown: String, static_id: String) -> String:
	if shown != static_id:
		return shown
	var source := DialogueCatalog.source_text(_npc.dialogue, static_id)
	return shown if source.is_empty() else _context.fill(source)


func _show_page() -> void:
	_text.text = _pages[_page]
	var last := _page == _pages.size() - 1
	if last and not _line.responses.is_empty():
		_show_responses()
	_hint.visible = not is_choosing()


## Parte a fala em páginas de até MAX_LINES linhas na largura da caixa.
func _paginate(content: String) -> PackedStringArray:
	var paragraph := TextParagraph.new()
	paragraph.width = _text_width
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(content, _text.get_theme_font("font"), _font_size)
	var count := paragraph.get_line_count()
	if count <= MAX_LINES:
		return PackedStringArray([content])
	var result := PackedStringArray()
	for first in range(0, count, MAX_LINES):
		var from := paragraph.get_line_range(first).x
		var to := paragraph.get_line_range(mini(first + MAX_LINES, count) - 1).y
		result.append(content.substr(from, to - from).strip_edges())
	return result


func _show_responses() -> void:
	_clear_responses()
	for i in _line.responses.size():
		var response: DialogueResponse = _line.responses[i]
		var button := make_button(_translated(response.text, response.static_id))
		button.name = "Response%d" % i
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.x = _text_width
		_skin(button)
		button.pressed.connect(choose.bind(i))
		_responses.add_child(button)
		_buttons.append(button)
	var ring: Array[Control] = []
	ring.assign(_buttons)
	link_focus(ring)
	if not _buttons.is_empty() and _buttons[0].is_visible_in_tree():
		_buttons[0].grab_focus()


## Linhas do caderno: papel, um risco embaixo e a tinta.
func _skin(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COLOR_PAPER
	normal.border_color = COLOR_PAPER_SHADE
	normal.border_width_bottom = 1
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 2.0
	normal.content_margin_bottom = 2.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_HOVER
	for state: String in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	for state: String in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, hover)
	## O anel dourado sozinho some no papel: o foco também tem fundo e contorno.
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = COLOR_INK
	focus.set_border_width_all(1)
	focus.border_width_left = 5
	button.add_theme_stylebox_override("focus", focus)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, COLOR_INK)
	button.add_theme_font_size_override("font_size", _font_size)


func _clear_responses() -> void:
	for button in _buttons:
		_responses.remove_child(button)
		button.queue_free()
	_buttons.clear()
