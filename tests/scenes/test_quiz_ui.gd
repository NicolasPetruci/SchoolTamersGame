extends GdUnitTestSuite
## Tela do quiz da aula (Story 4.5, T5): foco, anel, teclas lidas no _input,
## acerto e erro, uma resposta por pergunta e o resultado emitido uma vez só.

## Conta o que chega ao _unhandled_input: o que a tela engole não pode vazar
## para o resto do jogo (bolsa, hub).
class Spy extends Node:
	var leaked := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"toggle_bag"):
			leaked += 1


## Respostas certas de Medicina (A no ui.csv), por pergunta, em pt-BR.
const RIGHT_TEXT := {
	"Quanto de Vida uma Poção de Cura recupera?": "1d20",
	"Quanto da Vida máxima a Cura Rápida devolve?": "10%",
}

var quiz: QuizUi
var finished: Array[int] = []
var anchor: Button
var anchor_presses := 0
var leak_spy: Spy
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	finished = []
	anchor_presses = 0
	anchor = auto_free(Button.new())
	anchor.pressed.connect(func() -> void: anchor_presses += 1)
	add_child(anchor)
	leak_spy = auto_free(Spy.new())
	add_child(leak_spy)
	anchor.grab_focus()


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	if is_instance_valid(quiz) and quiz.is_inside_tree():
		quiz.queue_free()


func _open(seed_value: int = 7) -> void:
	quiz = QuizUi.new()
	add_child(quiz)
	quiz.finished.connect(func(correct: int) -> void: finished.append(correct))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	quiz.open(ContentDB.lesson(&"medicina"), rng)


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _space() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.keycode = KEY_SPACE
	event.pressed = true
	return event


func _wrong_index() -> int:
	return (quiz.right_index() + 1) % 3


func _is_freed() -> bool:
	return not is_instance_valid(quiz) or quiz.is_queued_for_deletion()


## Joga as 3 perguntas acertando as `hits` primeiras e errando o resto.
func _play(hits: int) -> void:
	for i in LessonData.QUESTION_COUNT:
		quiz.answer(quiz.right_index() if i < hits else _wrong_index())
		quiz.continue_to_next()


func _assert_ring(enabled: Array[Control]) -> void:
	var count := enabled.size()
	for i in count:
		var control := enabled[i]
		for path: NodePath in [control.focus_neighbor_top, control.focus_neighbor_bottom, control.focus_neighbor_left, control.focus_neighbor_right, control.focus_previous, control.focus_next]:
			assert_bool(path.is_empty()).is_false()
			assert_bool(enabled.has(control.get_node(path))).is_true()
		assert_object(control.get_node(control.focus_previous)).is_same(enabled[(i - 1 + count) % count])
		assert_object(control.get_node(control.focus_next)).is_same(enabled[(i + 1) % count])


func test_layer_is_12() -> void:
	_open()
	assert_int(quiz.layer).is_equal(12)


func test_initial_focus_on_first_answer() -> void:
	_open()
	assert_int(quiz.answers().size()).is_equal(3)
	assert_bool(quiz.answers()[0].has_focus()).is_true()
	assert_bool(anchor.has_focus()).is_false()


func test_header_counter_and_question_texts() -> void:
	_open()
	var texts: Array[String] = []
	for node in quiz.find_children("*", "Label", true, false):
		texts.append((node as Label).text)
	assert_bool(texts.has("Medicina · Profa. Spica")).is_true()
	assert_bool(texts.has("Pergunta 1 de 3")).is_true()
	assert_bool(RIGHT_TEXT.has(quiz.question_text())).is_true()
	assert_int(quiz.question_number()).is_equal(1)


func test_continue_is_hidden_until_answered() -> void:
	_open()
	assert_bool(quiz.continue_button().visible).is_false()
	assert_str(quiz.continue_button().text).is_equal("Continuar")


func test_focus_ring_before_answering() -> void:
	_open()
	var ring: Array[Control] = []
	for button in quiz.answers():
		ring.append(button)
	_assert_ring(ring)


func test_backdrop_stops_mouse() -> void:
	_open()
	var found := false
	for node in quiz.get_children():
		if node is ColorRect:
			assert_int((node as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
			found = true
	assert_bool(found).is_true()


func test_group_enters_on_open_and_leaves_on_close() -> void:
	_open()
	assert_bool(quiz.is_in_group(&"blocks_player_movement")).is_true()
	var screen := quiz
	_play(3)
	assert_bool(screen.is_in_group(&"blocks_player_movement")).is_false()


func test_ui_cancel_does_not_close_and_does_not_leak() -> void:
	_open()
	quiz.get_viewport().push_input(_action(&"ui_cancel"))
	assert_bool(quiz.is_open()).is_true()
	assert_bool(_is_freed()).is_false()
	assert_array(finished).is_empty()
	assert_int(leak_spy.leaked).is_equal(0)


func test_ui_accept_answers_with_the_focused_button_only() -> void:
	_open()
	quiz.answers()[1].grab_focus()
	quiz.get_viewport().push_input(_action(&"ui_accept"))
	assert_bool(quiz.continue_button().visible).is_true()
	assert_bool(quiz.answers()[1].text.begins_with("[")).is_true()
	assert_int(anchor_presses).is_equal(0)
	assert_int(leak_spy.leaked).is_equal(0)


func test_space_does_not_leak_as_toggle_bag() -> void:
	_open()
	quiz.get_viewport().push_input(_space())
	assert_int(leak_spy.leaked).is_equal(0)
	assert_int(anchor_presses).is_equal(0)
	quiz.get_viewport().push_input(_action(&"toggle_bag"))
	assert_int(leak_spy.leaked).is_equal(0)


func test_right_answer_marks_and_feedback() -> void:
	_open()
	var right := quiz.right_index()
	var text := RIGHT_TEXT[quiz.question_text()] as String
	quiz.answer(right)
	assert_str(quiz.answers()[right].text).is_equal("[Certa] " + text)
	assert_str(quiz.feedback_text()).is_equal("Certo!")
	assert_int(quiz.correct_count()).is_equal(1)
	for button in quiz.answers():
		assert_bool(button.disabled).is_true()


func test_wrong_answer_marks_both_and_gives_the_right_one() -> void:
	_open()
	var right := quiz.right_index()
	var wrong := _wrong_index()
	var text := RIGHT_TEXT[quiz.question_text()] as String
	var wrong_text := quiz.answers()[wrong].text
	quiz.answer(wrong)
	assert_str(quiz.answers()[right].text).is_equal("[Certa] " + text)
	assert_str(quiz.answers()[wrong].text).is_equal("[Errada] " + wrong_text)
	assert_str(quiz.feedback_text()).is_equal("Não foi dessa vez. A resposta era: " + text)
	assert_int(quiz.correct_count()).is_equal(0)


func test_after_answering_continue_has_focus_and_is_the_whole_ring() -> void:
	_open()
	quiz.answer(quiz.right_index())
	var button := quiz.continue_button()
	assert_bool(button.visible).is_true()
	assert_bool(button.has_focus()).is_true()
	var ring: Array[Control] = [button]
	_assert_ring(ring)


func test_answering_twice_does_not_count() -> void:
	_open()
	quiz.answer(_wrong_index())
	quiz.answer(quiz.right_index())
	assert_int(quiz.correct_count()).is_equal(0)
	assert_str(quiz.feedback_text()).starts_with("Não foi dessa vez")


func test_continue_without_answer_does_nothing() -> void:
	_open()
	quiz.continue_to_next()
	assert_int(quiz.question_number()).is_equal(1)


func test_continue_goes_to_next_question_and_hides_continue() -> void:
	_open()
	quiz.answer(quiz.right_index())
	quiz.continue_to_next()
	assert_int(quiz.question_number()).is_equal(2)
	assert_bool(quiz.continue_button().visible).is_false()
	assert_str(quiz.feedback_text()).is_empty()
	assert_bool(quiz.answers()[0].has_focus()).is_true()
	assert_bool(quiz.answers()[0].disabled).is_false()


func test_zero_hits_emits_zero_once() -> void:
	_open()
	_play(0)
	quiz.continue_to_next()
	assert_array(finished).is_equal([0])
	assert_bool(_is_freed()).is_true()


func test_two_hits_emits_two_once() -> void:
	_open()
	_play(2)
	assert_array(finished).is_equal([2])


func test_three_hits_emits_three_once() -> void:
	_open(21)
	_play(3)
	assert_array(finished).is_equal([3])


func test_enter_on_continue_after_last_question_closes_once() -> void:
	_open()
	for i in LessonData.QUESTION_COUNT - 1:
		quiz.answer(quiz.right_index())
		quiz.continue_to_next()
	quiz.answer(quiz.right_index())
	quiz.get_viewport().push_input(_action(&"ui_accept"))
	quiz.get_viewport().push_input(_action(&"ui_accept"))
	assert_array(finished).is_equal([3])
	assert_int(anchor_presses).is_equal(0)


func test_previous_focus_is_restored_on_close() -> void:
	_open()
	assert_bool(anchor.has_focus()).is_false()
	_play(1)
	assert_bool(anchor.has_focus()).is_true()


func test_uses_world_rng_when_none_given() -> void:
	Dice.world.seed = 5
	quiz = QuizUi.new()
	add_child(quiz)
	quiz.open(ContentDB.lesson(&"medicina"))
	assert_int(quiz.answers().size()).is_equal(3)
	assert_bool(quiz.answers()[0].has_focus()).is_true()


func _scroll() -> ScrollContainer:
	return quiz.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer


func _column() -> VBoxContainer:
	return _scroll().get_child(0) as VBoxContainer


## A altura do painel acompanha o conteúdo (não estica até a janela) depois de
## o texto que quebra assentar em alguns quadros.
func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _assert_panel_follows_content() -> void:
	var scroll := _scroll()
	var limit := quiz.get_viewport().get_visible_rect().size.y - 100.0
	assert_float(scroll.custom_minimum_size.y).is_equal_approx(_column().get_combined_minimum_size().y, 2.0)
	assert_float(scroll.custom_minimum_size.y).is_less(limit)


func test_panel_height_follows_content_after_wrong_answer() -> void:
	_open()
	quiz.answer(_wrong_index())
	await _wait_frames(5)
	_assert_panel_follows_content()


func test_panel_height_shrinks_back_after_continue() -> void:
	_open()
	quiz.answer(_wrong_index())
	await _wait_frames(5)
	quiz.continue_to_next()
	await _wait_frames(5)
	_assert_panel_follows_content()
