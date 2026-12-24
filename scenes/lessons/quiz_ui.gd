class_name QuizUi
extends CanvasLayer
## Quiz da aula (Story 4.5, T5): 3 perguntas de 3 respostas, uma por vez, montado
## em código. Mostra se acertou, qual era a certa e um "Continuar". Depois da
## 3ª, `finished(acertos)` sai uma vez só e a tela se libera; o resultado da
## aula é de quem abriu. Tela obrigatória: ui_cancel é engolido e NÃO fecha.
## Segue as regras de "tela por cima de outra": o fundo pega o mouse (STOP), as
## teclas são lidas no _input e o foco fica em anel entre os controles ativos.

## Acertos do quiz (0 a LessonData.QUESTION_COUNT).
signal finished(correct: int)

## Telas do mapa: acima da bolsa (10), abaixo do diálogo (15).
const LAYER := 12
## O avatar não anda enquanto a tela está aberta (player.gd).
const MOVEMENT_BLOCKER_GROUP := &"blocks_player_movement"
## Cores da DESIGN.md.
const COLOR_BACKGROUND := Color("#141a2e")  ## night-900
const COLOR_TEXT := Color("#f2ecdd")        ## text-light
const COLOR_FOCUS := Color("#f2c14e")       ## star-gold
const COLOR_MUTED := Color("#9aa3bf")       ## texto secundário
const BACKDROP_COLOR := Color(0, 0, 0, 0.6)
## Largura do painel (px): o texto longo quebra em vez de alargar. Recalculada
## a cada pergunta, pela mais larga das linhas.
const MAX_WIDTH := 520.0
const MIN_WIDTH := 240.0
## Folga do botão (borda interna e o prefixo "[Errada] ") na conta da largura.
const BUTTON_PADDING := 90.0
## Respiro do painel até a borda da janela, para decidir se precisa rolar.
const SCREEN_MARGIN := 40.0

var _open := false
var _built := false
var _answered := false
var _header_text := ""
var _questions: Array[Dictionary] = []
var _index := 0
var _correct := 0
var _answer_texts: Array[String] = []
var _backdrop: ColorRect
var _scroll: ScrollContainer
var _column: VBoxContainer
var _header: Label
var _counter: Label
var _question: Label
var _answers_box: VBoxContainer
var _answer_buttons: Array[Button] = []
var _feedback: Label
var _continue: Button
var _previous_focus: Control


func _init() -> void:
	layer = LAYER
	## Fechada até o open(): a tela não aparece sozinha ao entrar na árvore.
	visible = false


func _ready() -> void:
	if not _built:
		_build_ui()


## Abre o quiz da disciplina. `rng` nulo usa o Dice.world. Sem efeito se já está
## aberto ou sem disciplina.
func open(lesson: LessonData, rng: RandomNumberGenerator = null) -> void:
	if _open or lesson == null:
		return
	if rng == null:
		rng = Dice.world
	open_questions(tr("LESSON_UI.HEADER").format({"lesson": tr(lesson.name_key), "teacher": tr(lesson.teacher_key)}),
			LessonService.quiz(lesson, rng))


## Abre com perguntas já montadas ({"question", "answers", "right"}, chaves do
## ui.csv): o questionário de missão (Story 6.4) usa a mesma tela da aula.
func open_questions(header: String, questions: Array[Dictionary]) -> void:
	if _open or questions.is_empty():
		return
	if not _built:
		_build_ui()
	_header_text = header
	_questions = questions
	_index = 0
	_correct = 0
	if is_inside_tree():
		var owner_focus := get_viewport().gui_get_focus_owner()
		var keep := owner_focus != null and not owner_focus.is_queued_for_deletion()
		_previous_focus = owner_focus if keep else null
	_open = true
	visible = true
	add_to_group(MOVEMENT_BLOCKER_GROUP)
	if is_inside_tree():
		## Nenhum botão da tela de baixo fica com foco (Enter não vaza).
		get_viewport().gui_release_focus()
	_show_question()


func is_open() -> bool:
	return _open


## Responde a pergunta atual com a resposta `index`. Uma por pergunta: depois da
## primeira, as outras chamadas não contam.
func answer(index: int) -> void:
	if not _open or _answered or index < 0 or index >= _answer_buttons.size():
		return
	_answered = true
	var right := right_index()
	if index == right:
		_correct += 1
		_feedback.text = tr("LESSON_UI.RIGHT")
	else:
		_feedback.text = tr("LESSON_UI.WRONG").format({"answer": _answer_texts[right]})
		_answer_buttons[index].text = tr("LESSON_UI.MARK_WRONG").format({"text": _answer_texts[index]})
	## Símbolo + texto, não só cor (a fonte padrão não tem ✓ nem ✗).
	_answer_buttons[right].text = tr("LESSON_UI.MARK_RIGHT").format({"text": _answer_texts[right]})
	for button in _answer_buttons:
		button.disabled = true
	_feedback.visible = true
	_continue.visible = true
	_link_focus()
	_continue.grab_focus()
	_fit_later()


## Segue para a próxima pergunta, ou fecha depois da última. Sem efeito antes de
## responder.
func continue_to_next() -> void:
	if not _open or not _answered:
		return
	if _index + 1 >= _questions.size():
		_finish()
		return
	_index += 1
	_show_question()


## Botões de resposta da pergunta atual, na ordem da tela (para os testes).
func answers() -> Array[Button]:
	return _answer_buttons


func continue_button() -> Button:
	return _continue


## Índice (em answers()) da resposta certa da pergunta atual; -1 sem quiz.
func right_index() -> int:
	if _index >= _questions.size():
		return -1
	return _questions[_index]["right"]


## Pergunta atual, de 1 a LessonData.QUESTION_COUNT.
func question_number() -> int:
	return _index + 1


func correct_count() -> int:
	return _correct


func question_text() -> String:
	return _question.text if _question != null else ""


func feedback_text() -> String:
	return _feedback.text if _feedback != null else ""


# --- Interno ---

## ui_accept aperta o botão com foco; ui_cancel e toggle_bag são engolidos (a
## tela é obrigatória, e o Espaço também é toggle_bag). Lidas aqui, antes da
## GUI, para não chegarem à tela de baixo.
func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_press_focused()
	elif event.is_action(&"ui_cancel") or event.is_action(&"toggle_bag"):
		get_viewport().set_input_as_handled()


func _press_focused() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == _continue and _continue.visible:
		continue_to_next()
		return
	var index := _answer_buttons.find(focused)
	if index >= 0:
		answer(index)


## Monta a pergunta atual: texto, 3 respostas novas e o foco na 1ª.
func _show_question() -> void:
	_answered = false
	var current := _questions[_index]
	_header.text = _header_text
	_counter.text = tr("LESSON_UI.QUESTION_COUNTER").format({"n": _index + 1, "total": _questions.size()})
	_question.text = tr(current["question"])
	for button in _answer_buttons:
		_answers_box.remove_child(button)
		button.queue_free()
	_answer_buttons.clear()
	_answer_texts.clear()
	var keys: Array[String] = []
	keys.assign(current["answers"])
	for i in keys.size():
		var text := tr(keys[i])
		_answer_texts.append(text)
		var button := _make_button(text)
		button.name = "Answer%d" % i
		button.pressed.connect(answer.bind(i))
		_answers_box.add_child(button)
		_answer_buttons.append(button)
	_feedback.text = ""
	_feedback.visible = false
	_continue.visible = false
	_continue.text = tr("LESSON_UI.CONTINUE")
	_fit_width()
	_link_focus()
	if is_inside_tree() and not _answer_buttons.is_empty():
		_answer_buttons[0].grab_focus()
	_fit_later()


## Largura do painel: a mais larga das linhas, entre MIN_WIDTH e MAX_WIDTH.
## Recalculada a cada pergunta; o que passar de MAX_WIDTH quebra.
func _fit_width() -> void:
	var width := maxf(_text_width(_header.text), _text_width(_question.text))
	for text in _answer_texts:
		width = maxf(width, _text_width(text) + BUTTON_PADDING)
	width = clampf(ceilf(width), MIN_WIDTH, MAX_WIDTH)
	_column.custom_minimum_size.x = width
	_scroll.custom_minimum_size.x = width


func _text_width(content: String) -> float:
	var font := _question.get_theme_font("font")
	var font_size := _question.get_theme_font_size("font_size")
	return font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## A rolagem só aparece se o conteúdo não cabe na janela. Adiado um quadro para
## o texto que quebra já ter a altura final.
func _fit_later() -> void:
	if is_inside_tree():
		_fit_height.call_deferred()


## A altura só é gravada se mudou, para não virar laço com o sinal da coluna.
func _fit_height() -> void:
	if not is_inside_tree() or _scroll == null:
		return
	var limit := get_viewport().get_visible_rect().size.y - SCREEN_MARGIN
	var height := minf(_column.get_combined_minimum_size().y, limit)
	if _scroll.custom_minimum_size.y != height:
		_scroll.custom_minimum_size.y = height


## Mede de novo quando a coluna muda de tamanho mínimo. A medida adiada pode ter
## sido feita com o texto que quebra ainda sem largura (letra a letra), e sem
## este sinal a altura enorme ficaria gravada até a próxima pergunta.
func _on_column_minimum_size_changed() -> void:
	_fit_later()


## Anel de foco só entre os controles habilitados; os travados ou escondidos
## apontam para dentro do anel, nunca para fora.
func _link_focus() -> void:
	var ring: Array[Control] = []
	var others: Array[Control] = []
	for button in _answer_buttons:
		(others if button.disabled else ring).append(button)
	(ring if _continue.visible else others).append(_continue)
	if ring.is_empty():
		return
	var count := ring.size()
	for i in count:
		_link(ring[i], ring[(i - 1 + count) % count], ring[(i + 1) % count])
	for control in others:
		_link(control, ring[0], ring[0])


func _link(control: Control, prev: Control, next: Control) -> void:
	var prev_path := control.get_path_to(prev)
	var next_path := control.get_path_to(next)
	control.focus_neighbor_top = prev_path
	control.focus_neighbor_bottom = next_path
	control.focus_neighbor_left = prev_path
	control.focus_neighbor_right = next_path
	control.focus_previous = prev_path
	control.focus_next = next_path


## Fecha uma vez só: sai do grupo, devolve o foco, avisa e se libera.
func _finish() -> void:
	if not _open:
		return
	_open = false
	visible = false
	remove_from_group(MOVEMENT_BLOCKER_GROUP)
	if is_instance_valid(_previous_focus) and not _previous_focus.is_queued_for_deletion() and _previous_focus.is_inside_tree() and _previous_focus.is_visible_in_tree() and _previous_focus.focus_mode != Control.FOCUS_NONE:
		_previous_focus.grab_focus()
	_previous_focus = null
	finished.emit(_correct)
	queue_free()


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var focus_style := StyleBoxFlat.new()
	focus_style.draw_center = false
	focus_style.border_color = COLOR_FOCUS
	focus_style.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus_style)
	## Mouse sobre o item equivale ao foco (EXPERIENCE.md); travado não toma foco.
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.grab_focus())
	return button


func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label


func _build_ui() -> void:
	_built = true
	_backdrop = ColorRect.new()
	_backdrop.color = BACKDROP_COLOR
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BACKGROUND
	style.border_color = COLOR_FOCUS
	style.set_border_width_all(2)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	panel.add_child(_scroll)

	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 8)
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.minimum_size_changed.connect(_on_column_minimum_size_changed)
	_scroll.add_child(_column)

	_header = _make_label(COLOR_MUTED)
	_column.add_child(_header)
	_counter = _make_label(COLOR_MUTED)
	_column.add_child(_counter)
	_question = _make_label(COLOR_TEXT)
	_column.add_child(_question)

	_answers_box = VBoxContainer.new()
	_answers_box.add_theme_constant_override("separation", 4)
	_column.add_child(_answers_box)

	_feedback = _make_label(COLOR_TEXT)
	_feedback.visible = false
	_column.add_child(_feedback)

	_continue = _make_button("")
	_continue.name = "Continue"
	_continue.visible = false
	_continue.pressed.connect(continue_to_next)
	_column.add_child(_continue)
