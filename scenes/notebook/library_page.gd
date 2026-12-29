extends Control
## Página Biblioteca do Caderno (Story 4.10, T4; Story 10.6), aba 6: as cartas dos pais,
## da mais nova para a mais antiga, e os documentos de lore achados. Esquerda: "N de 10", a
## lista e um lugar vazio, sem dica nenhuma, para cada documento que falta; direita: a
## escolhida. O bilhete e a carta dos pais contam entre os 10 pela própria carta, sem
## aparecer duas vezes. Apertar uma linha abre o papel (o mesmo de quando se acha).
## Só leitura: ler aqui não marca a carta como lida (quem pede resposta é a fila do hub).
## Construída em código; o Caderno a hospeda (como a BagPage). API:
## - `setup(button_factory, on_cancel)`: o `make_button` do Caderno e o cancelar dele
##   (o clique direito sobre o texto, que segura o mouse por causa da roda).
## - `refresh(data)`, `layout(left_rect, right_rect)`, `first_focus()`, `handle_left()`,
##   `handle_back()`: a mesma costura das outras páginas.
## - `document_requested` e `letter_requested`: o Caderno abre o papel.
## A direita entra no texto, onde cima e baixo rolam (teclado e controle); a esquerda e
## o B voltam à lista. O cursor fica em `GameState.notebook_cursors` (fora do save).

signal document_requested(doc: Resource)
signal letter_requested(title: String, letter: LetterState)

const PageStyle := preload("res://scenes/notebook/page_style.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const LetterText := preload("res://scenes/mail/letter_text.gd")
const LoreDocuments := preload("res://systems/lore/lore_documents.gd")
const DocumentScript := preload("res://resources/document/lore_document_data.gd")
const DocumentText := preload("res://scenes/lore/document_text.gd")
const BigText := preload("res://scenes/common/big_text.gd")

const COLOR_INK := T.INK
const COLOR_INK_SOFT := T.INK_SOFT
const COLOR_PAPER_SHADE := T.PAPER_SHADE
## Quanto cima e baixo rolam o texto.
const SCROLL_STEP := 32
const CURSOR_KEY := "library_cursor"

var _button_factory := Callable()
var _on_cancel := Callable()
## Da mais nova para a mais antiga.
var _letters: Array[LetterState] = []
## Os documentos achados que não são carta, na ordem da tabela. Na lista, depois delas.
var _documents: Array[DocumentScript] = []
## Quantos dos 10 já se tem (as cartas contam aqui).
var _found := 0
var _count: Label
## Guardadas para reencaixar quando o texto da contagem muda de altura.
var _left_rect := Rect2()
var _right_rect := Rect2()
var _rows: Array[Button] = []
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _text_scroll: ScrollContainer
var _text_column: VBoxContainer
var _text_title: Label
var _text: Label
var _empty: Label


func _init() -> void:
	name = "LibraryPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_scroll = _make_scroll("List")
	_list_scroll.follow_focus = true
	_list = _make_column(_list_scroll, 4)
	_text_scroll = _make_scroll("Text")
	_text_scroll.focus_mode = Control.FOCUS_ALL
	_text_scroll.draw_focus_border = true
	_text_scroll.gui_input.connect(_on_text_gui_input)
	_text_column = _make_column(_text_scroll, 8)
	_text_title = _make_label(UiTheme.LABEL_MUTED)
	_text_column.add_child(_text_title)
	_text = _make_label(&"")
	_text_column.add_child(_text)
	_empty = _make_label(UiTheme.LABEL_MUTED)
	_empty.name = "Empty"
	add_child(_empty)
	_count = _make_label(UiTheme.LABEL_MUTED)
	_count.name = "Count"
	add_child(_count)


# --- API pública ---

func setup(button_factory: Callable, on_cancel: Callable = Callable()) -> void:
	_button_factory = button_factory
	_on_cancel = on_cancel


## Relê as cartas e os documentos e refaz a lista, mantendo o foco no mesmo índice.
func refresh(data: PlayerData) -> void:
	var focused := -1
	if is_inside_tree():
		focused = _rows.find(get_viewport().gui_get_focus_owner())
	_letters = []
	if data != null and data.mail != null:
		_letters.assign(data.mail.letters)
		_letters.reverse()
	_documents = []
	var found := LoreDocuments.found(data)
	_found = found.size()
	for doc: DocumentScript in found:
		if doc.source == DocumentScript.Source.PLACE or doc.source == DocumentScript.Source.STORY:
			_documents.append(doc)
	_count.text = tr("DOCS.COUNT").format({"n": _found, "total": LoreDocuments.total()})
	if _left_rect.has_area():
		layout(_left_rect, _right_rect)
	_build_rows()
	var has_rows := not _rows.is_empty()
	_text_scroll.visible = has_rows
	_empty.visible = not has_rows
	_empty.text = tr("NOTEBOOK.EMPTY")
	_select(cursor())
	if focused >= 0 and has_rows:
		_rows[cursor() if focused >= _rows.size() else focused].grab_focus()


## Encaixa a página esquerda e a direita (coordenadas do pai).
func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_left_rect = left_rect
	_right_rect = right_rect
	## A contagem fica fixa em cima: rolar a lista não a tira da vista.
	## Em idioma mais longo ela ocupa duas linhas, e a lista começa abaixo.
	var head := ceilf(_count.get_theme_font("font").get_multiline_string_size(_count.text,
			HORIZONTAL_ALIGNMENT_LEFT, left_rect.size.x, _count.get_theme_font_size("font_size")).y) + T.SPACE_2
	_count.position = left_rect.position
	_count.size = Vector2(left_rect.size.x, head - T.SPACE_2)
	_list_scroll.position = left_rect.position + Vector2(0, head)
	_list_scroll.size = Vector2(left_rect.size.x, maxf(left_rect.size.y - head, 0.0))
	_list.custom_minimum_size.x = left_rect.size.x
	_text_scroll.position = right_rect.position
	_text_scroll.size = right_rect.size
	## Folga para a barra de rolagem não cobrir o texto.
	_text_column.custom_minimum_size.x = maxf(right_rect.size.x - 12.0, 0.0)
	_empty.position = right_rect.position
	_empty.size = right_rect.size


func first_focus() -> Control:
	return _rows[cursor()] if not _rows.is_empty() else null


## A esquerda no texto volta à lista; na lista, o Caderno volta às abas.
func handle_left() -> bool:
	return _leave_text()


func handle_back() -> bool:
	return _leave_text()


## A linha escolhida (0 = a primeira: a carta mais nova, ou o primeiro documento).
func cursor() -> int:
	if _rows.is_empty():
		return 0
	return clampi(int(GameState.notebook_cursors.get(CURSOR_KEY, 0)), 0, _rows.size() - 1)


func count_text() -> String:
	return _count.text


## Os lugares vazios na lista, um por documento que falta.
func empty_slots() -> Array[Label]:
	var slots: Array[Label] = []
	for child in _list.get_children():
		if child.has_meta(&"empty_slot") and not child.is_queued_for_deletion():
			slots.append(child as Label)
	return slots


func rows() -> Array[Button]:
	return _rows


## O título e o texto da carta mostrada na direita.
func shown_title() -> String:
	return _text_title.text


func shown_text() -> String:
	return _text.text


func empty_text() -> String:
	return _empty.text if _empty.visible else ""


func text_scroll() -> ScrollContainer:
	return _text_scroll


# --- Interno ---

func _build_rows() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_rows.clear()
	if not _letters.is_empty():
		_add_header("DOCS.SECTION_LETTERS")
	for letter in _letters:
		var title := LetterText.title(letter)
		if not letter.read:
			title = tr("MAIL.UNREAD").format({"title": title})
		_add_row(title)
	var missing := LoreDocuments.total() - _found
	if not _documents.is_empty() or missing > 0:
		_add_header("DOCS.SECTION_FOUND")
	for doc in _documents:
		_add_row(DocumentText.title(doc))
	for i in missing:
		var slot := _make_label(UiTheme.LABEL_MUTED)
		slot.text = tr("DOCS.EMPTY_SLOT")
		slot.set_meta(&"empty_slot", true)
		_list.add_child(slot)
	_link_rows()


func _add_header(key: String) -> void:
	var header := _make_label(UiTheme.LABEL_MUTED)
	header.text = tr(key)
	_list.add_child(header)


func _add_row(title: String) -> void:
	var index := _rows.size()
	var row: Button = _button_factory.call(title) if _button_factory.is_valid() else Button.new()
	row.focus_mode = Control.FOCUS_ALL
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	## Título longo quebra a linha em vez de ser cortado.
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.focus_entered.connect(_select.bind(index))
	row.pressed.connect(_open.bind(index))
	_list.add_child(row)
	_rows.append(row)


## Apertar a linha: escolhe e pede o papel.
func _open(index: int) -> void:
	_select(index)
	if index < _letters.size():
		letter_requested.emit(LetterText.title(_letters[index]), _letters[index])
	else:
		document_requested.emit(_documents[index - _letters.size()])


## Cima e baixo dão a volta na lista; a direita entra no texto. O foco não sai da página
## (a esquerda é do Caderno).
func _link_rows() -> void:
	var count := _rows.size()
	for i in count:
		var row := _rows[i]
		var prev := row.get_path_to(_rows[(i - 1 + count) % count])
		var next := row.get_path_to(_rows[(i + 1) % count])
		row.focus_neighbor_top = prev
		row.focus_neighbor_bottom = next
		row.focus_previous = prev
		row.focus_next = next
		row.focus_neighbor_left = row.get_path_to(row)
		row.focus_neighbor_right = row.get_path_to(_text_scroll)
	var self_path := NodePath(".")
	for side in ["focus_neighbor_top", "focus_neighbor_bottom", "focus_neighbor_left", "focus_neighbor_right", "focus_previous", "focus_next"]:
		_text_scroll.set(side, self_path)


## Mostra a carta ou o documento da linha `index` e marca a linha. Do documento sai só
## o que ele é e onde foi achado: o texto se lê no papel.
func _select(index: int) -> void:
	if index < 0 or index >= _rows.size():
		_text_title.text = ""
		_text.text = ""
		return
	var title := ""
	var text := ""
	if index < _letters.size():
		title = LetterText.title(_letters[index])
		text = LetterText.full(_letters[index])
	else:
		var doc := _documents[index - _letters.size()]
		title = DocumentText.title(doc)
		text = "%s\n\n%s" % [DocumentText.about(doc), tr("DOCS.ROW_HINT")]
	var changed := _text.text != text
	GameState.notebook_cursors[CURSOR_KEY] = index
	_text_title.text = title
	_text.text = text
	if changed:
		_text_scroll.scroll_vertical = 0
	for i in _rows.size():
		PageStyle.skin(_rows[i], i == index)
	## O visual da escolhida muda as margens e pode quebrar mais uma linha: depois disso
	## a lista volta a mostrá-la inteira.
	_reveal_focus.call_deferred()


## Um quadro depois, com a altura nova da linha já valendo.
func _reveal_focus() -> void:
	if is_inside_tree():
		BigText.reveal_focus.call_deferred(_list_scroll)


func _leave_text() -> bool:
	if not is_inside_tree() or get_viewport().gui_get_focus_owner() != _text_scroll or _rows.is_empty():
		return false
	_rows[cursor()].grab_focus()
	return true


func _on_text_gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_down", true):
		_text_scroll.scroll_vertical += SCROLL_STEP
		_text_scroll.accept_event()
	elif event.is_action_pressed(&"ui_up", true):
		_text_scroll.scroll_vertical -= SCROLL_STEP
		_text_scroll.accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and _on_cancel.is_valid():
		_text_scroll.accept_event()
		_on_cancel.call()


func _make_scroll(node_name: String) -> ScrollContainer:
	var holder := ScrollContainer.new()
	holder.name = node_name
	holder.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(holder)
	return holder


func _make_column(parent: ScrollContainer, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(column)
	return column


func _make_label(variation: StringName) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	return label
