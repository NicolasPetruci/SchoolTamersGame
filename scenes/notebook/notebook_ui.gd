class_name NotebookUi
extends "res://scenes/common/modal_screen.gd"
## Caderno do Aluno (Story 4.7): o menu do jogo, uma página dupla de papel com 8 abas na
## lateral direita. Esta story entrega só a moldura: toda aba mostra o título e o estado
## vazio, porque o conteúdo vem das próximas stories. Herda da ModalScreen (fundo STOP,
## foco, ui_cancel, clique direito); aqui ficam as abas, o visual e a memória da aba.
## Q/E, LB/RB e o direcional trocam de aba (dando a volta); Tab/Start fecham. A aba e o
## cursor de cada aba ficam em GameState (estado de execução, fora do save).
## Story 4.8: a aba 0 hospeda a página do Calendário e a aba 1 a da Bolsa (as outras seguem
## com o estado vazio); o título continua desenhado aqui. A direita, a partir das abas, entra
## na página; a esquerda e o B voltam um nível (primeiro o da página, depois as abas), e o
## B nas abas fecha. O Espaço (`toggle_bag`) fecha. A página aberta se refaz nos sinais do
## GameEvents enquanto o Caderno está aberto.
## Story 4.10: a aba 6 hospeda a Biblioteca (o bilhete e as cartas dos pais).
## Story 10.6: a Biblioteca junta os documentos de lore e abre cada um no papel.
## Story 5.6: a aba 2 hospeda as Criaturas (o equipamento do aluno e do time).
## Story 6.3: a aba 4 hospeda as Amizades.
## Story 6.4: a aba 5 hospeda as Missões.
## Story 9.7: a aba 7 hospeda as Opções (os volumes).

const InputGlyph := preload("res://scenes/ui/input_glyph.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
const TAB_COUNT := 8
const CalendarPageScript := preload("res://scenes/notebook/calendar_page.gd")
const BagPageScript := preload("res://scenes/notebook/bag_page.gd")
const LibraryPageScript := preload("res://scenes/notebook/library_page.gd")
const CreaturesPageScript := preload("res://scenes/notebook/creatures_page.gd")
const FriendsPageScript := preload("res://scenes/notebook/friends_page.gd")
const QuestsPageScript := preload("res://scenes/notebook/quests_page.gd")
const OptionsPageScript := preload("res://scenes/notebook/options_page.gd")
const DocumentUiScript := preload("res://scenes/lore/document_ui.gd")
## As abas que têm página própria.
const TAB_CALENDAR := 0
const TAB_BAG := 1
const TAB_CREATURES := 2
const TAB_FRIENDS := 4
const TAB_QUESTS := 5
const TAB_LIBRARY := 6
const TAB_OPTIONS := 7
## Cores da DESIGN.md.
const PAPER_THEME := preload(UiTheme.PAPER_PATH)
const NIGHT_THEME := preload(UiTheme.NIGHT_PATH)
const COLOR_PAPER_SHADE := T.PAPER_SHADE  ## paper-shade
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
const TAB_H_PADDING := float(T.SPACE_3)
## Piso para janelas pequenas: a aba encolhe em vez de passar do livro.
const MIN_TAB_HEIGHT := 18.0
const MAX_TAB_HEIGHT := 28.0
## Sombra dura da página de 1 px (DESIGN.md: "sombra de 1px dura", profundidade em pixel, nunca
## desfocada; os docs têm precedência sobre o mockup): um retângulo sólido deslocado atrás do livro.
const SHADOW_OFFSET := 1.0

var _tab_buttons: Array[Button] = []
var _root: Control
var _book: Panel
var _shadow: ColorRect
var _spine: ColorRect
var _title: Label
var _empty: Label
var _footer_left: Label
var _footer_right: Label
var _hint: HBoxContainer
var _viewport_size := Vector2.ZERO
var _tab_width := 0.0
var _tab_height := 0.0
var _tab_top := 12.0
## A janela que avisa mudança de tamanho enquanto o Caderno está aberto.
var _watched_viewport: Viewport
var _selecting := false
var _calendar_page: Control
var _bag_page: Control
var _library_page: Control
var _creatures_page: Control
var _friends_page: Control
var _quests_page: Control
var _options_page: Control
## A leitura de um documento aberta por cima da Biblioteca.
var _document_ui: DocumentUiScript
var _page_rects: Array[Rect2] = [Rect2(), Rect2()]
## Os sinais do GameEvents ligados enquanto aberto: pares [sinal, callable].
var _signal_links: Array = []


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


## Abre já na aba `tab` (o Espaço abre na Bolsa). Aberto, só troca de aba. Fora de 0 a 7,
## não faz nada.
func open_on(tab: int) -> void:
	if tab < 0 or tab >= TAB_COUNT:
		return
	if is_open():
		select_tab(tab)
		return
	GameState.notebook_tab = tab
	open()


func calendar_page() -> Control:
	return _calendar_page


func bag_page() -> Control:
	return _bag_page


func library_page() -> Control:
	return _library_page


func document_ui() -> DocumentUiScript:
	return _document_ui


func creatures_page() -> Control:
	return _creatures_page


func friends_page() -> Control:
	return _friends_page


func quests_page() -> Control:
	return _quests_page


func options_page() -> Control:
	return _options_page


## Os retângulos das duas páginas do livro onde as páginas de conteúdo se encaixam: [esquerda
## (abaixo do título), direita], em coordenadas da tela.
func page_rects() -> Array[Rect2]:
	return _page_rects.duplicate()


func tab_buttons() -> Array[Button]:
	return _tab_buttons


func title_text() -> String:
	return _title.text if _title != null else ""


func empty_text() -> String:
	return _empty.text if _empty != null else ""


func hint_text() -> String:
	return InputGlyph.row_text(_hint) if _hint != null else ""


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


func _on_access_changed(_key: StringName) -> void:
	if not is_open():
		return
	## Depois de o tema remedir o texto.
	_relayout.call_deferred()


func _on_language_changed(_locale: String) -> void:
	if not is_open():
		return
	_refresh()
	## A largura das abas sai do nome delas.
	_relayout()


func _relayout() -> void:
	if is_open() and _viewport_size != Vector2.ZERO:
		apply_layout(_viewport_size)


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

	var widest := 0.0
	var widest_plain := 0.0
	for i in TAB_COUNT:
		var name := tr("NOTEBOOK.TAB_%d" % i)
		widest = maxf(widest, font.get_string_size(ACTIVE_MARK + name, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_BODY).x)
		widest_plain = maxf(widest_plain, font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_BODY).x)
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

	var top_left := y0 + PAGE_PADDING + 34.0
	var top_right := y0 + PAGE_PADDING
	var bottom := footer_y - 4.0
	_page_rects = [
		Rect2(x0 + PAGE_PADDING, top_left, page_w, maxf(bottom - top_left, 0.0)),
		Rect2(x0 + half + 12.0, top_right, page_w, maxf(bottom - top_right, 0.0)),
	]
	if _calendar_page != null:
		_calendar_page.layout(_page_rects[0], _page_rects[1])
		_bag_page.layout(_page_rects[0], _page_rects[1])
		_library_page.layout(_page_rects[0], _page_rects[1])
		_creatures_page.layout(_page_rects[0], _page_rects[1])
		_friends_page.layout(_page_rects[0], _page_rects[1])
		_quests_page.layout(_page_rects[0], _page_rects[1])
		_options_page.layout(_page_rects[0], _page_rects[1])


# --- Ganchos da ModalScreen ---

func _build_content() -> void:
	## Texto maior e paleta trocam com o Caderno aberto (aba Opções).
	Access.changed.connect(_on_access_changed)
	## O idioma troca pela própria aba Opções (Story 10.7).
	Settings.language_changed.connect(_on_language_changed)
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = PAPER_THEME
	add_child(_root)

	## Tudo da página deixa o mouse passar: o clique direito chega ao fundo e fecha.
	_shadow = ColorRect.new()
	_shadow.name = "Shadow"
	_shadow.color = T.scrim(0.5)
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shadow)

	_book = Panel.new()
	_book.name = "Book"
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.theme_type_variation = UiTheme.PANEL_BOOK
	_root.add_child(_book)

	_spine = ColorRect.new()
	_spine.name = "Spine"
	_spine.color = T.PAPER_SHADE
	_spine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_spine)

	_title = _make_label(UiTheme.LABEL_TITLE)
	_title.name = "Title"
	_empty = _make_label(UiTheme.LABEL_MUTED)
	_empty.name = "Empty"
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_left = _make_label(UiTheme.LABEL_MUTED)
	_footer_left.name = "FooterLeft"
	_footer_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_right = _make_label(UiTheme.LABEL_MUTED)
	_footer_right.name = "FooterRight"
	_footer_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	## A dica fica fora do livro, sobre o fundo escurecido.
	_hint = HBoxContainer.new()
	_hint.theme = NIGHT_THEME
	_hint.name = "Hint"
	_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var ring: Array[Control] = []
	for i in TAB_COUNT:
		## Sem foco pelo mouse: focar a aba troca a página, e passar o mouse não pode trocar.
		var button := make_button("", false)
		button.name = "Tab%d" % i
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = false
		button.pressed.connect(_on_tab_pressed.bind(i))
		button.focus_entered.connect(_on_tab_focus_entered.bind(i))
		_root.add_child(button)
		_tab_buttons.append(button)
		ring.append(button)
	## As labels entram depois das abas e do livro, por cima da página.
	for label in [_title, _empty, _footer_left, _footer_right, _hint]:
		_root.add_child(label)
	_calendar_page = CalendarPageScript.new()
	_root.add_child(_calendar_page)
	_bag_page = BagPageScript.new()
	_bag_page.setup(make_button)
	_root.add_child(_bag_page)
	_library_page = LibraryPageScript.new()
	_library_page.setup(make_button, _on_cancel)
	_library_page.document_requested.connect(_on_library_document_requested)
	_library_page.letter_requested.connect(_on_library_letter_requested)
	_root.add_child(_library_page)
	_creatures_page = CreaturesPageScript.new()
	_creatures_page.setup(make_button)
	_root.add_child(_creatures_page)
	_friends_page = FriendsPageScript.new()
	_friends_page.setup(make_button, _on_cancel)
	_root.add_child(_friends_page)
	_quests_page = QuestsPageScript.new()
	_quests_page.setup(make_button, _on_cancel)
	_root.add_child(_quests_page)
	_options_page = OptionsPageScript.new()
	_root.add_child(_options_page)
	_options_page.setup(_on_cancel)
	link_focus(ring)
	_document_ui = DocumentUiScript.new()
	add_child(_document_ui)


func _on_library_document_requested(doc: Resource) -> void:
	_document_ui.open_document(doc)


func _on_library_letter_requested(title: String, letter: LetterState) -> void:
	_document_ui.open_letter(title, letter)


func _on_opened() -> void:
	## Mede a janela a cada abertura (ela pode ter mudado de tamanho) e acompanha as
	## mudanças enquanto aberto.
	var size := Vector2(T.BASE_SIZE)
	if is_inside_tree():
		size = get_viewport().get_visible_rect().size
		_watch_viewport(get_viewport())
	apply_layout(size)
	_refresh()
	_connect_signals()


func _on_closed() -> void:
	_watch_viewport(null)
	_disconnect_signals()
	## O repertório é de outra camada: fecha junto, sem aplicar.
	if _bag_page != null and _bag_page.overlay_open():
		_bag_page.close_overlay()
	if _document_ui != null:
		_document_ui.close()


func _exit_tree() -> void:
	_watch_viewport(null)
	_disconnect_signals()


## Com o repertório ou um documento aberto por cima, o Caderno não reage a tecla nenhuma (o
## ui_cancel é deles): a base nem chega a ler o evento.
func _input(event: InputEvent) -> void:
	if (_bag_page != null and _bag_page.overlay_open()) or (_document_ui != null and _document_ui.is_open()):
		return
	super(event)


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
	## O Espaço também fecha (o hub e o main o abrem na Bolsa pelo mesmo botão).
	if event.is_action(&"toggle_bag"):
		if event.is_pressed() and not event.is_echo():
			close()
		return true
	if event.is_action_pressed(&"ui_right") and not event.is_echo():
		var page := _active_page()
		if page != null and page.has_method("first_focus") and _focus_on_tab():
			var target: Control = page.first_focus()
			if target != null:
				target.grab_focus()
				return true
	## Numa página de controles deslizantes a esquerda é do controle.
	if event.is_action(&"ui_left") and _focus_in_page() and _active_page().has_method("keeps_horizontal"):
		return false
	if event.is_action_pressed(&"ui_left") and not event.is_echo() and _focus_in_page():
		var page := _active_page()
		if not page.handle_left():
			_focus_active_tab()
		return true
	## O interagir (E / X) e o intervir (R / Y) não passam: o mapa por baixo abriria a
	## estação. Vem depois das abas porque o E é das duas ações (a aba seguinte ganha).
	if (event.is_action(&"interact") and not event.is_action(&"ui_accept")) or event.is_action(&"student_intervene"):
		return true
	return false


## B/Esc e o clique direito: dentro da página voltam um nível (o da página, depois as
## abas); nas abas fecham.
func _on_cancel() -> void:
	if _focus_in_page():
		var page := _active_page()
		if page.has_method("handle_back") and page.handle_back():
			return
		_focus_active_tab()
		return
	super()


# --- Interno ---

## A página da aba aberta (null nas abas sem página).
func _active_page() -> Control:
	match current_tab():
		TAB_CALENDAR:
			return _calendar_page
		TAB_BAG:
			return _bag_page
		TAB_LIBRARY:
			return _library_page
		TAB_CREATURES:
			return _creatures_page
		TAB_FRIENDS:
			return _friends_page
		TAB_QUESTS:
			return _quests_page
		TAB_OPTIONS:
			return _options_page
	return null


func _focus_on_tab() -> bool:
	return is_inside_tree() and _tab_buttons.has(get_viewport().gui_get_focus_owner())


func _focus_in_page() -> bool:
	var page := _active_page()
	if page == null or not is_inside_tree():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	return owner != null and page.is_ancestor_of(owner)


func _focus_active_tab() -> void:
	var button := _tab_buttons[current_tab()]
	if is_inside_tree() and get_viewport().gui_get_focus_owner() != button:
		_selecting = true
		button.grab_focus()
		_selecting = false


## Liga os sinais que mudam o que as páginas mostram (só enquanto aberto).
func _connect_signals() -> void:
	_disconnect_signals()
	var links: Array = [
		[GameEvents.inventory_changed, _on_data_changed],
		[GameEvents.day_advanced, _on_data_changed.unbind(1)],
		[GameEvents.week_started, _on_data_changed.unbind(1)],
		[GameEvents.period_changed, _on_data_changed.unbind(2)],
		[GameEvents.lesson_attended, _on_data_changed.unbind(1)],
		[GameEvents.lesson_missed, _on_data_changed.unbind(1)],
		[GameEvents.warnings_changed, _on_data_changed.unbind(1)],
		[GameEvents.detention_started, _on_data_changed.unbind(1)],
		[GameEvents.detention_ended, _on_data_changed],
		[GameEvents.beat_triggered, _on_data_changed.unbind(1)],
		[GameEvents.letter_received, _on_data_changed],
		[GameEvents.friendship_points_changed, _on_data_changed.unbind(2)],
		[GameEvents.friendship_level_changed, _on_data_changed.unbind(2)],
		[GameEvents.quest_state_changed, _on_data_changed.unbind(2)],
		[GameEvents.quest_progressed, _on_data_changed.unbind(1)],
	]
	for link in links:
		var game_signal: Signal = link[0]
		var callable: Callable = link[1]
		game_signal.connect(callable)
		_signal_links.append(link)


func _disconnect_signals() -> void:
	for link in _signal_links:
		var game_signal: Signal = link[0]
		var callable: Callable = link[1]
		if game_signal.is_connected(callable):
			game_signal.disconnect(callable)
	_signal_links.clear()


func _on_data_changed() -> void:
	if is_open():
		_refresh_page()


## Refaz a página da aba aberta com o jogador de agora.
func _refresh_page() -> void:
	var page := _active_page()
	if page != null:
		page.refresh(GameState.player)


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


func _make_label(variation: StringName) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	return label


## Texto, estilo e conteúdo da aba atual.
func _refresh() -> void:
	var active := current_tab()
	for i in TAB_COUNT:
		var button := _tab_buttons[i]
		var name := tr("NOTEBOOK.TAB_%d" % i)
		button.text = (ACTIVE_MARK + name) if i == active else name
		button.theme_type_variation = UiTheme.BUTTON_TAB_ACTIVE if i == active else UiTheme.BUTTON_TAB
	_title.text = tr("NOTEBOOK.TAB_%d" % active)
	_empty.text = tr("NOTEBOOK.EMPTY")
	_footer_left.text = tr("NOTEBOOK.PAGE").format({"n": 2 * active + 1})
	_footer_right.text = tr("NOTEBOOK.PAGE").format({"n": 2 * active + 2})
	InputGlyph.fill(_hint, [&"notebook_tab_prev", &"notebook_tab_next", tr("NOTEBOOK.HINT_TABS"),
			&"ui_cancel", tr("NOTEBOOK.HINT_CLOSE")], UiTheme.LABEL_HUD_HINT)
	## As abas com página escondem o estado vazio (o texto fica guardado).
	_empty.visible = active != TAB_CALENDAR and active != TAB_BAG \
			and active != TAB_CREATURES and active != TAB_LIBRARY and active != TAB_FRIENDS \
			and active != TAB_QUESTS and active != TAB_OPTIONS
	if _calendar_page != null:
		_calendar_page.visible = active == TAB_CALENDAR
		_bag_page.visible = active == TAB_BAG
		_library_page.visible = active == TAB_LIBRARY
		_creatures_page.visible = active == TAB_CREATURES
		_friends_page.visible = active == TAB_FRIENDS
		_quests_page.visible = active == TAB_QUESTS
		_options_page.visible = active == TAB_OPTIONS
		_refresh_page()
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
