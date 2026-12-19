class_name NotebookUi
extends "res://scenes/common/modal_screen.gd"
## Caderno do Aluno (Story 4.7): o menu do jogo, uma página dupla de papel com 8 abas na
## lateral direita. Esta story entrega só a moldura: toda aba mostra o título e o estado
## vazio, porque o conteúdo vem das próximas stories. Herda da ModalScreen (fundo STOP,
## foco, ui_cancel, clique direito); aqui ficam as abas, o visual e a memória da aba.
## Q/E, LB/RB e o direcional trocam de aba (dando a volta); Tab/Start fecham. A aba e o
## cursor de cada aba ficam em GameState (estado de execução, fora do save).

## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
const TAB_COUNT := 8
## Cores da DESIGN.md.
const COLOR_PAPER := Color("#efe4c8")        ## paper
const COLOR_PAPER_SHADE := Color("#d9caa3")  ## paper-shade
const COLOR_INK := Color("#2b2118")          ## ink
const COLOR_INK_SOFT := Color("#5a4a3a")     ## ink-soft
const COLOR_ACTIVE := Color("#f2c14e")       ## star-gold
const COLOR_HINT := Color("#f2ecdd")         ## text-light
## Marca da aba ativa: o texto também diz qual é, não só a cor.
const ACTIVE_MARK := "▸ "
## Respiro da página até a borda da janela (DESIGN.md: safe-margin 16, menos no mínimo).
const SCREEN_MARGIN := 12.0
const HINT_HEIGHT := 24.0
const MAX_BOOK_WIDTH := 880.0
const MAX_BOOK_HEIGHT := 520.0
const PAGE_PADDING := 20.0
## Quanto a aba ativa sai a mais que as outras, e quanto as abas entram sob a borda.
const ACTIVE_EXTRA := 12.0
const TAB_OVERLAP := 2.0
const TAB_GAP := 4.0
const TAB_H_PADDING := 8.0
const TAB_FONT_SIZE := 14
## Pisos para janelas pequenas: a aba encolhe (e a fonte junto) em vez de passar do livro.
const MIN_TAB_HEIGHT := 18.0
const MAX_TAB_HEIGHT := 36.0
const MIN_TAB_FONT_SIZE := 10
## Sombra dura da página de 1 px (DESIGN.md: "sombra de 1px dura", profundidade em pixel, nunca
## desfocada; os docs têm precedência sobre o mockup): um retângulo sólido deslocado atrás do livro.
const SHADOW_OFFSET := 1.0
const COLOR_SHADOW := Color(0, 0, 0, 0.5)
const TITLE_FONT_SIZE := 20
const BODY_FONT_SIZE := 16
const SMALL_FONT_SIZE := 14

var _tab_buttons: Array[Button] = []
var _root: Control
var _book: Panel
var _shadow: ColorRect
var _spine: ColorRect
var _title: Label
var _empty: Label
var _footer_left: Label
var _footer_right: Label
var _hint: Label
var _style_active: StyleBoxFlat
var _style_inactive: StyleBoxFlat
var _viewport_size := Vector2.ZERO
var _tab_width := 0.0
var _tab_height := 0.0
var _tab_top := 12.0
var _tab_font_size := TAB_FONT_SIZE
## A janela que avisa mudança de tamanho enquanto o Caderno está aberto.
var _watched_viewport: Viewport
var _selecting := false


func _init() -> void:
	super()
	layer = LAYER
	dim_alpha = 0.6


# --- API pública ---

## A aba aberta (0 a 7), lida do GameState.
func current_tab() -> int:
	return clampi(GameState.notebook_tab, 0, TAB_COUNT - 1)


## Mostra a aba `index` e a guarda no GameState. Fora de 0 a 7, não faz nada. Com o
## Caderno aberto, o foco vai para o botão da aba.
func select_tab(index: int) -> void:
	if index < 0 or index >= TAB_COUNT:
		return
	GameState.notebook_tab = index
	if _tab_buttons.is_empty():
		return
	_refresh()
	if is_open() and is_inside_tree() and not _selecting:
		_selecting = true
		var button := _tab_buttons[index]
		if get_viewport().gui_get_focus_owner() != button:
			button.grab_focus()
		_selecting = false


## Guarda a posição do cursor da aba `tab` (para as abas com conteúdo usarem). Aba
## inválida ou índice negativo não fazem nada.
func remember_cursor(tab: int, index: int) -> void:
	if tab < 0 or tab >= TAB_COUNT or index < 0:
		return
	GameState.notebook_cursors[tab] = index


## A posição guardada do cursor da aba `tab`; 0 se nunca foi guardada.
func cursor_of(tab: int) -> int:
	return int(GameState.notebook_cursors.get(tab, 0))


## Avança (`delta` > 0) ou volta a aba, dando a volta nas pontas.
func cycle_tab(delta: int) -> void:
	select_tab(posmod(current_tab() + delta, TAB_COUNT))


func tab_buttons() -> Array[Button]:
	return _tab_buttons


func title_text() -> String:
	return _title.text if _title != null else ""


func empty_text() -> String:
	return _empty.text if _empty != null else ""


func hint_text() -> String:
	return _hint.text if _hint != null else ""


## Os números do rodapé, da página esquerda e da direita.
func page_footer_texts() -> Array[String]:
	return [_footer_left.text, _footer_right.text]


## A página dupla, em coordenadas da tela.
func book_rect() -> Rect2:
	return Rect2(_book.position, _book.size)


## As abas juntas (inclui a ativa, que é a mais larga).
func tabs_rect() -> Rect2:
	var result := Rect2()
	for i in _tab_buttons.size():
		var rect := Rect2(_tab_buttons[i].position, _tab_buttons[i].size)
		result = rect if i == 0 else result.merge(rect)
	return result


func hint_rect() -> Rect2:
	return Rect2(_hint.position, _hint.size)


## Mede e posiciona tudo para uma janela de `viewport_size`. Chamada a cada abertura
## com o tamanho real da janela e quando ela muda com o Caderno aberto: nada tem tamanho
## fixo (stretch é canvas_items/expand). Em janela pequena a aba encolhe (altura e fonte)
## até um piso, para a coluna de abas nunca passar da página nem da tela.
func apply_layout(viewport_size: Vector2) -> void:
	_viewport_size = viewport_size
	var available_h := maxf(viewport_size.y - 2.0 * SCREEN_MARGIN - HINT_HEIGHT, 0.0)
	var book_h := minf(available_h, MAX_BOOK_HEIGHT)

	var by_height := floorf((book_h - 24.0 - TAB_GAP * (TAB_COUNT - 1)) / TAB_COUNT)
	_tab_height = clampf(by_height, MIN_TAB_HEIGHT, MAX_TAB_HEIGHT)
	var font := _tab_buttons[0].get_theme_font("font")
	_tab_font_size = TAB_FONT_SIZE
	## A fonte tem de caber na altura da aba (senão o botão cresce além do que reservamos).
	while _tab_font_size > MIN_TAB_FONT_SIZE and font.get_height(_tab_font_size) > _tab_height:
		_tab_font_size -= 1
	var margin_v := clampf(floorf((_tab_height - font.get_height(_tab_font_size)) * 0.5), 0.0, 4.0)
	for style in [_style_active, _style_inactive]:
		style.content_margin_top = margin_v
		style.content_margin_bottom = margin_v
	for button in _tab_buttons:
		button.add_theme_font_size_override("font_size", _tab_font_size)

	var widest := 0.0
	var widest_plain := 0.0
	for i in TAB_COUNT:
		var name := tr("NOTEBOOK.TAB_%d" % i)
		widest = maxf(widest, font.get_string_size(ACTIVE_MARK + name, HORIZONTAL_ALIGNMENT_LEFT, -1, _tab_font_size).x)
		widest_plain = maxf(widest_plain, font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, _tab_font_size).x)
	var active_width := ceilf(widest) + 2.0 * TAB_H_PADDING + 2.0
	_tab_width = maxf(ceilf(widest_plain) + 2.0 * TAB_H_PADDING + 2.0, active_width - ACTIVE_EXTRA)
	## A coluna reservada é a da aba mais larga de verdade: a ativa, com o extra.
	var tabs_column := _tab_width + ACTIVE_EXTRA

	var book_w := maxf(minf(viewport_size.x - 2.0 * SCREEN_MARGIN - tabs_column + TAB_OVERLAP, MAX_BOOK_WIDTH), 0.0)
	var group_w := book_w - TAB_OVERLAP + tabs_column
	var x0 := floorf((viewport_size.x - group_w) * 0.5)
	var y0 := floorf(SCREEN_MARGIN + (available_h - book_h) * 0.5)
	_book.position = Vector2(x0, y0)
	_book.size = Vector2(book_w, book_h)
	_shadow.position = _book.position + Vector2(SHADOW_OFFSET, SHADOW_OFFSET)
	_shadow.size = _book.size

	var half := book_w * 0.5
	var page_w := maxf(half - PAGE_PADDING - 12.0, 0.0)
	_spine.position = Vector2(x0 + half - 1.0, y0 + 8.0)
	_spine.size = Vector2(2.0, maxf(book_h - 16.0, 0.0))
	var footer_y := y0 + book_h - PAGE_PADDING - 18.0
	_title.position = Vector2(x0 + PAGE_PADDING, y0 + PAGE_PADDING)
	_title.size = Vector2(page_w, 32.0)
	_empty.position = Vector2(x0 + half + 12.0, y0 + PAGE_PADDING)
	_empty.size = Vector2(page_w, maxf(book_h - 2.0 * PAGE_PADDING - 28.0, 20.0))
	_footer_left.position = Vector2(x0 + PAGE_PADDING, footer_y)
	_footer_left.size = Vector2(page_w, 18.0)
	_footer_right.position = Vector2(x0 + half + 12.0, footer_y)
	_footer_right.size = Vector2(page_w, 18.0)
	_hint.position = Vector2(SCREEN_MARGIN, viewport_size.y - SCREEN_MARGIN - HINT_HEIGHT)
	_hint.size = Vector2(maxf(viewport_size.x - 2.0 * SCREEN_MARGIN, 0.0), HINT_HEIGHT)

	## As abas descem do topo da página; se faltar altura, o respiro de cima encolhe.
	var tabs_needed := TAB_COUNT * _tab_height + TAB_GAP * (TAB_COUNT - 1)
	_tab_top = clampf((book_h - tabs_needed) * 0.5, 0.0, 12.0)
	_layout_tabs()


# --- Ganchos da ModalScreen ---

func _build_content() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	## Tudo da página deixa o mouse passar: o clique direito chega ao fundo e fecha.
	_shadow = ColorRect.new()
	_shadow.name = "Shadow"
	_shadow.color = COLOR_SHADOW
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shadow)

	_book = Panel.new()
	_book.name = "Book"
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var page_style := StyleBoxFlat.new()
	page_style.bg_color = COLOR_PAPER
	page_style.border_color = COLOR_PAPER_SHADE
	page_style.set_border_width_all(2)
	_book.add_theme_stylebox_override("panel", page_style)
	_root.add_child(_book)

	_spine = ColorRect.new()
	_spine.name = "Spine"
	_spine.color = COLOR_PAPER_SHADE
	_spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_spine)

	_title = _make_label(COLOR_INK, TITLE_FONT_SIZE)
	_title.name = "Title"
	_empty = _make_label(COLOR_INK_SOFT, BODY_FONT_SIZE)
	_empty.name = "Empty"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_left = _make_label(COLOR_INK_SOFT, SMALL_FONT_SIZE)
	_footer_left.name = "FooterLeft"
	_footer_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_right = _make_label(COLOR_INK_SOFT, SMALL_FONT_SIZE)
	_footer_right.name = "FooterRight"
	_footer_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _make_label(COLOR_HINT, SMALL_FONT_SIZE)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_style_active = _tab_style(COLOR_ACTIVE)
	_style_inactive = _tab_style(COLOR_PAPER_SHADE)
	var ring: Array[Control] = []
	for i in TAB_COUNT:
		## Sem foco pelo mouse: focar a aba troca a página, e passar o mouse não pode trocar.
		var button := make_button("", false)
		button.name = "Tab%d" % i
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = false
		button.add_theme_font_size_override("font_size", TAB_FONT_SIZE)
		for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(color_name, COLOR_INK)
		## Anel de foco em ink: o dourado sumiria sobre a aba ativa.
		var focus_style := StyleBoxFlat.new()
		focus_style.draw_center = false
		focus_style.border_color = COLOR_INK
		focus_style.set_border_width_all(FOCUS_RING_WIDTH)
		button.add_theme_stylebox_override("focus", focus_style)
		button.pressed.connect(_on_tab_pressed.bind(i))
		button.focus_entered.connect(_on_tab_focus_entered.bind(i))
		_root.add_child(button)
		_tab_buttons.append(button)
		ring.append(button)
	## As labels entram depois das abas e do livro, por cima da página.
	for label in [_title, _empty, _footer_left, _footer_right, _hint]:
		_root.add_child(label)
	link_focus(ring)


func _on_opened() -> void:
	## Mede a janela a cada abertura (ela pode ter mudado de tamanho) e acompanha as
	## mudanças enquanto aberto.
	var size := Vector2(1152, 648)
	if is_inside_tree():
		size = get_viewport().get_visible_rect().size
		_watch_viewport(get_viewport())
	apply_layout(size)
	_refresh()


func _on_closed() -> void:
	_watch_viewport(null)


func _exit_tree() -> void:
	_watch_viewport(null)


func _first_focus() -> Control:
	return _tab_buttons[current_tab()]


## Q/E e LB/RB trocam de aba; Tab e Start fecham. Consome todo evento dessas ações
## (soltar e repetir também), para a tecla não chegar ao foco nem ao jogo.
func _handle_input(event: InputEvent) -> bool:
	if event.is_action(&"open_notebook"):
		if event.is_pressed() and not event.is_echo():
			close()
		return true
	if event.is_action(&"notebook_tab_prev"):
		if event.is_pressed() and not event.is_echo():
			cycle_tab(-1)
		return true
	if event.is_action(&"notebook_tab_next"):
		if event.is_pressed() and not event.is_echo():
			cycle_tab(1)
		return true
	## O interagir (E / X) e o intervir (R / Y) não passam: o mapa por baixo abriria a
	## estação. Vem depois das abas porque o E é das duas ações (a aba seguinte ganha).
	if event.is_action(&"interact") or event.is_action(&"student_intervene"):
		return true
	return false


# --- Interno ---

## Liga o aviso de tamanho da janela só enquanto aberto (`null` desliga).
func _watch_viewport(viewport: Viewport) -> void:
	if _watched_viewport == viewport:
		return
	if is_instance_valid(_watched_viewport) and _watched_viewport.size_changed.is_connected(_on_viewport_size_changed):
		_watched_viewport.size_changed.disconnect(_on_viewport_size_changed)
	_watched_viewport = viewport
	if viewport != null:
		viewport.size_changed.connect(_on_viewport_size_changed)


## A janela mudou de tamanho com o Caderno aberto: refaz a medida.
func _on_viewport_size_changed() -> void:
	if is_open() and is_inside_tree():
		apply_layout(get_viewport().get_visible_rect().size)


func _on_tab_pressed(index: int) -> void:
	select_tab(index)


## Focar uma aba (setas, mouse sobre ela) mostra a aba.
func _on_tab_focus_entered(index: int) -> void:
	if _selecting or index == current_tab():
		return
	_selecting = true
	select_tab(index)
	_selecting = false


func _make_label(color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _tab_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = COLOR_INK_SOFT
	style.set_border_width_all(1)
	style.set_content_margin_all(0)
	style.content_margin_left = TAB_H_PADDING
	style.content_margin_right = TAB_H_PADDING
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	return style


## Texto, estilo e conteúdo da aba atual.
func _refresh() -> void:
	var active := current_tab()
	for i in TAB_COUNT:
		var button := _tab_buttons[i]
		var name := tr("NOTEBOOK.TAB_%d" % i)
		var style := _style_active if i == active else _style_inactive
		button.text = (ACTIVE_MARK + name) if i == active else name
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(state, style)
	_title.text = tr("NOTEBOOK.TAB_%d" % active)
	_empty.text = tr("NOTEBOOK.EMPTY")
	_footer_left.text = tr("NOTEBOOK.PAGE").format({"n": 2 * active + 1})
	_footer_right.text = tr("NOTEBOOK.PAGE").format({"n": 2 * active + 2})
	_hint.text = tr("NOTEBOOK.HINT")
	_layout_tabs()


## Abas em coluna na lateral direita da página; a ativa é mais larga.
func _layout_tabs() -> void:
	if _viewport_size == Vector2.ZERO or _tab_buttons.is_empty():
		return
	var active := current_tab()
	var x := _book.position.x + _book.size.x - TAB_OVERLAP
	var y := _book.position.y + _tab_top
	for i in TAB_COUNT:
		var button := _tab_buttons[i]
		button.position = Vector2(x, y + i * (_tab_height + TAB_GAP))
		var width := _tab_width + (ACTIVE_EXTRA if i == active else 0.0)
		button.size = Vector2(width, _tab_height)
