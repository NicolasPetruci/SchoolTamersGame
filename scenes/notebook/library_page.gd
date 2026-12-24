extends Control
## Página Biblioteca do Caderno (Story 4.10, T4), aba 6: o bilhete e as cartas dos pais,
## da mais nova para a mais antiga. Esquerda: a lista; direita: o texto da escolhida.
## Só leitura: ler aqui não marca a carta como lida (quem pede resposta é a fila do hub).
## Construída em código; o Caderno a hospeda (como a BagPage). API:
## - `setup(button_factory, on_cancel)`: o `make_button` do Caderno e o cancelar dele
##   (o clique direito sobre o texto, que segura o mouse por causa da roda).
## - `refresh(data)`, `layout(left_rect, right_rect)`, `first_focus()`, `handle_left()`,
##   `handle_back()`: a mesma costura das outras páginas.
## A direita entra no texto, onde cima e baixo rolam (teclado e controle); a esquerda e
## o B voltam à lista. O cursor fica em `GameState.notebook_cursors` (fora do save).

const LetterText := preload("res://scenes/mail/letter_text.gd")

const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const COLOR_GOLD := Color("#f2c14e")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const MAX_FONT_SIZE := 14
const MIN_FONT_SIZE := 11
## Quanto cima e baixo rolam o texto.
const SCROLL_STEP := 32
const CURSOR_KEY := "library_cursor"

var _button_factory := Callable()
var _on_cancel := Callable()
## Da mais nova para a mais antiga.
var _letters: Array[LetterState] = []
var _rows: Array[Button] = []
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _text_scroll: ScrollContainer
var _text_column: VBoxContainer
var _text_title: Label
var _text: Label
var _empty: Label
var _font_size := MAX_FONT_SIZE


func _init() -> void:
	name = "LibraryPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_scroll = _make_scroll("List")
	_list_scroll.follow_focus = true
	_list = _make_column(_list_scroll, 4)
	_text_scroll = _make_scroll("Text")
	_text_scroll.focus_mode = Control.FOCUS_ALL
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = COLOR_INK
	ring.set_border_width_all(2)
	_text_scroll.add_theme_stylebox_override("focus", ring)
	_text_scroll.gui_input.connect(_on_text_gui_input)
	_text_column = _make_column(_text_scroll, 8)
	_text_title = _make_label(COLOR_INK_SOFT)
	_text_column.add_child(_text_title)
	_text = _make_label(COLOR_INK)
	_text_column.add_child(_text)
	_empty = _make_label(COLOR_INK_SOFT)
	_empty.name = "Empty"
	add_child(_empty)


# --- API pública ---

func setup(button_factory: Callable, on_cancel: Callable = Callable()) -> void:
	_button_factory = button_factory
	_on_cancel = on_cancel


## Relê as cartas e refaz a lista, mantendo o foco no mesmo índice.
func refresh(data: PlayerData) -> void:
	var focused := -1
	if is_inside_tree():
		focused = _rows.find(get_viewport().gui_get_focus_owner())
	_letters = []
	if data != null and data.mail != null:
		_letters.assign(data.mail.letters)
		_letters.reverse()
	_build_rows()
	var has_letters := not _letters.is_empty()
	_list_scroll.visible = has_letters
	_text_scroll.visible = has_letters
	_empty.visible = not has_letters
	_empty.text = tr("NOTEBOOK.EMPTY")
	_select(cursor())
	if focused >= 0 and has_letters:
		_rows[cursor() if focused >= _rows.size() else focused].grab_focus()


## Encaixa a página esquerda e a direita (coordenadas do pai).
func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_font_size = MIN_FONT_SIZE if left_rect.size.y < 280.0 else MAX_FONT_SIZE
	_list_scroll.position = left_rect.position
	_list_scroll.size = left_rect.size
	_list.custom_minimum_size.x = left_rect.size.x
	_text_scroll.position = right_rect.position
	_text_scroll.size = right_rect.size
	## Folga para a barra de rolagem não cobrir o texto.
	_text_column.custom_minimum_size.x = maxf(right_rect.size.x - 12.0, 0.0)
	_empty.position = right_rect.position
	_empty.size = right_rect.size
	for label in [_text_title, _text, _empty]:
		label.add_theme_font_size_override("font_size", _font_size)
	for row in _rows:
		row.add_theme_font_size_override("font_size", _font_size)


func first_focus() -> Control:
	return _rows[cursor()] if not _rows.is_empty() else null


## A esquerda no texto volta à lista; na lista, o Caderno volta às abas.
func handle_left() -> bool:
	return _leave_text()


func handle_back() -> bool:
	return _leave_text()


## A linha escolhida (0 = a carta mais nova).
func cursor() -> int:
	if _letters.is_empty():
		return 0
	return clampi(int(GameState.notebook_cursors.get(CURSOR_KEY, 0)), 0, _letters.size() - 1)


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
	for row in _rows:
		_list.remove_child(row)
		row.queue_free()
	_rows.clear()
	for i in _letters.size():
		var letter := _letters[i]
		var title := LetterText.title(letter)
		if not letter.read:
			title = tr("MAIL.UNREAD").format({"title": title})
		var row: Button = _button_factory.call(title) if _button_factory.is_valid() else Button.new()
		row.focus_mode = Control.FOCUS_ALL
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		row.add_theme_font_size_override("font_size", _font_size)
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			row.add_theme_color_override(color_name, COLOR_INK)
		row.focus_entered.connect(_select.bind(i))
		row.pressed.connect(_select.bind(i))
		_list.add_child(row)
		_rows.append(row)
	_link_rows()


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


## Mostra a carta da linha `index` e marca a linha.
func _select(index: int) -> void:
	if index < 0 or index >= _letters.size():
		_text_title.text = ""
		_text.text = ""
		return
	var changed := _text.text != LetterText.full(_letters[index])
	GameState.notebook_cursors[CURSOR_KEY] = index
	_text_title.text = LetterText.title(_letters[index])
	_text.text = LetterText.full(_letters[index])
	if changed:
		_text_scroll.scroll_vertical = 0
	for i in _rows.size():
		var style := StyleBoxFlat.new()
		style.bg_color = COLOR_GOLD if i == index else COLOR_PAPER_SHADE
		style.set_content_margin_all(3)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			_rows[i].add_theme_stylebox_override(state, style)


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


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	return label
