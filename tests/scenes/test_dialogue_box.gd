extends GdUnitTestSuite
## A caixa de diálogo (Story 6.1, T2): falas, escolha, o que cancelar e repetir
## não podem fazer, mouse, ícone no retrato, páginas e tamanho em 640x360.

const BoxScript := preload("res://scenes/dialogue/dialogue_box.gd")

var _previous_locale := ""
var _box: BoxScript
var _view: SubViewport
var _answers: Array = []
var _closed := 0


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_answers = []
	_closed = 0


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _make(size: Vector2i = Vector2i(1152, 648)) -> void:
	_view = auto_free(SubViewport.new())
	_view.size = size
	add_child(_view)
	_box = BoxScript.new()
	## Quem abre decide o ícone; aqui o sinal dos pontos acompanha o tom.
	_box.mood_resolver = func(_id: StringName, tone: StringName) -> int:
		return 1 if tone == &"positiva" else (-1 if tone == &"negativa" else 0)
	_view.add_child(_box)
	_box.answered.connect(func(id: StringName, tone: StringName) -> void: _answers.append([id, tone]))
	_box.closed.connect(func() -> void: _closed += 1)


func _open(cue: String = "n1_1", size: Vector2i = Vector2i(1152, 648)) -> void:
	_make(size)
	var data := PlayerData.new()
	assert_bool(_box.open_conversation(ContentDB.npc(&"teo_malaquias"), cue, DialogueContext.from_player(data))).is_true()


func _event(action: StringName, pressed: bool, echo: bool = false) -> void:
	var event: InputEvent
	if echo:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.physical_keycode = KEY_ENTER
		key.echo = true
		key.pressed = pressed
		event = key
	else:
		var act := InputEventAction.new()
		act.action = action
		act.pressed = pressed
		event = act
	_view.push_input(event)


func _push(action: StringName) -> void:
	_event(action, true)
	_event(action, false)


func _click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	control.gui_input.emit(click)


func _to_choice() -> void:
	for i in 10:
		if _box.is_choosing():
			return
		_push(&"ui_accept")
	fail("A escolha não chegou")


func _texts() -> Array:
	return _box.buttons().map(func(b: Button) -> String: return b.text)


func _focused() -> Control:
	return _view.gui_get_focus_owner()


func test_opens_with_name_portrait_and_first_line() -> void:
	_open()
	assert_int(_box.layer).is_equal(15)
	assert_str(_box.npc_name()).is_equal("Teo Malaquias")
	assert_str(_box.text()).is_equal("Cara de quem quer só estudar. Raro e bonito, colega.")
	assert_object(_box.portrait().npc()).is_same(ContentDB.npc(&"teo_malaquias"))
	assert_bool(_box.is_choosing()).is_false()
	assert_bool(_box.is_in_group(&"blocks_player_movement")).is_true()
	assert_bool(_box.is_in_group(&"overworld_dialog")).is_true()


func test_unknown_cue_does_not_open() -> void:
	_make()
	assert_bool(_box.open_conversation(ContentDB.npc(&"teo_malaquias"), "n9_9", DialogueContext.from_player(null))).is_false()
	assert_bool(_box.is_open()).is_false()


func test_confirm_advances_echo_and_release_do_not() -> void:
	_open()
	var first := _box.text()
	_event(&"ui_accept", false)
	_event(&"ui_accept", true, true)
	assert_str(_box.text()).is_equal(first)
	_push(&"ui_accept")
	assert_str(_box.text()).is_equal("Sou o Teo. Trabalho na loja pra pagar a bolsa.")


func test_three_answers_in_a_ring_without_points() -> void:
	_open()
	_to_choice()
	assert_str(_box.text()).is_equal("Quer ser meu primeiro cliente do dia? Tô precisando.")
	assert_array(_texts()).is_equal(["Vou olhar a vitrine e pensar.", "Claro. Bolsista ajuda bolsista.", "Cliente? Parece mais uma armadilha."])
	var buttons := _box.buttons()
	assert_object(_focused()).is_same(buttons[0])
	assert_object(buttons[0].get_node(buttons[0].focus_neighbor_top)).is_same(buttons[2])
	assert_object(buttons[2].get_node(buttons[2].focus_neighbor_bottom)).is_same(buttons[0])
	assert_int(_box.portrait().mood()).is_equal(0)


func test_cancel_advances_speech_and_is_swallowed_at_the_choice() -> void:
	_open()
	for i in 2:
		_push(&"ui_cancel")
	assert_bool(_box.is_choosing()).is_true()
	_push(&"ui_cancel")
	_click(_box.backdrop(), MOUSE_BUTTON_RIGHT)
	assert_bool(_box.is_open()).is_true()
	assert_bool(_box.is_choosing()).is_true()
	assert_array(_answers).is_empty()


func test_choosing_answers_once_and_shows_the_reaction() -> void:
	_open()
	_to_choice()
	var second := _box.buttons()[1]
	second.grab_focus()
	_push(&"ui_accept")
	assert_array(_answers).is_equal([[&"teo_malaquias", &"positiva"]])
	assert_int(_box.portrait().mood()).is_equal(1)
	assert_bool(_box.is_choosing()).is_false()
	assert_str(_box.text()).is_equal("Allora, finalmente alguém que entende! Gostei de você.")
	_box.choose(0)
	_push(&"ui_accept")
	assert_int(_answers.size()).is_equal(1)
	assert_int(_closed).is_equal(1)
	assert_bool(_box.is_open()).is_false()
	assert_bool(_box.is_in_group(&"blocks_player_movement")).is_false()
	assert_bool(_box.is_in_group(&"overworld_dialog")).is_false()


func test_negative_goes_down_and_neutral_shows_nothing() -> void:
	_open()
	_to_choice()
	_box.buttons()[2].pressed.emit()
	assert_array(_answers).is_equal([[&"teo_malaquias", &"negativa"]])
	assert_int(_box.portrait().mood()).is_equal(-1)
	_box.close()
	_box.open_conversation(ContentDB.npc(&"teo_malaquias"), "n1_1", DialogueContext.from_player(null))
	assert_int(_box.portrait().mood()).is_equal(0)
	_to_choice()
	_box.buttons()[0].pressed.emit()
	assert_array(_answers[1]).is_equal([&"teo_malaquias", &"neutra"])
	assert_int(_box.portrait().mood()).is_equal(0)


## O ícone segue os pontos devolvidos, e não o tom (Story 6.2).
func test_icon_follows_the_points_and_not_the_tone() -> void:
	_open()
	var asked: Array = []
	_box.mood_resolver = func(id: StringName, tone: StringName) -> int:
		asked.append([id, tone])
		return -1
	_to_choice()
	_box.buttons()[1].pressed.emit()
	assert_array(asked).is_equal([[&"teo_malaquias", &"positiva"]])
	assert_int(_box.portrait().mood()).is_equal(-1)


func test_without_a_resolver_there_is_no_icon() -> void:
	_open()
	_box.mood_resolver = Callable()
	_to_choice()
	_box.buttons()[1].pressed.emit()
	assert_int(_box.portrait().mood()).is_equal(0)


func test_interact_advances_but_never_chooses() -> void:
	_open()
	_push(&"interact")
	_push(&"interact")
	assert_bool(_box.is_choosing()).is_true()
	_push(&"interact")
	assert_array(_answers).is_empty()


func test_mouse_click_advances_and_picks() -> void:
	_open()
	_click(_box.backdrop())
	assert_str(_box.text()).contains("Sou o Teo")
	_click(_box.panel())
	assert_bool(_box.is_choosing()).is_true()
	## Clique fora das respostas não escolhe.
	_click(_box.backdrop())
	assert_array(_answers).is_empty()
	assert_int(_box.backdrop().mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	_box.buttons()[1].mouse_entered.emit()
	assert_object(_focused()).is_same(_box.buttons()[1])
	_box.buttons()[1].pressed.emit()
	assert_int(_answers.size()).is_equal(1)


func test_focus_returns_to_the_screen_below() -> void:
	_make()
	var below: Button = Button.new()
	_view.add_child(below)
	below.grab_focus()
	_box.open_conversation(ContentDB.npc(&"teo_malaquias"), "n1_1", DialogueContext.from_player(null))
	assert_object(_focused()).is_null()
	_box.cancel()
	assert_object(_focused()).is_same(below)


## Busca lenta: a linha chega quando o teste manda.
class SlowSource:
	signal released(line: DialogueLine)
	var calls := 0

	func fetch(_key: String) -> DialogueLine:
		calls += 1
		return await released


func _slow_line() -> DialogueLine:
	return await ContentDB.npc(&"teo_malaquias").dialogue.get_next_dialogue_line("n1_1", [DialogueContext.from_player(null)])


func test_double_press_while_fetching_and_close_in_the_middle() -> void:
	var line: DialogueLine = await _slow_line()
	_make()
	var slow := SlowSource.new()
	_box.line_source = slow.fetch
	_box.open_conversation(ContentDB.npc(&"teo_malaquias"), "n1_1", DialogueContext.from_player(null))
	_push(&"ui_accept")
	slow.released.emit(line)
	assert_str(_box.text()).is_equal(line.text)
	_push(&"ui_accept")
	_push(&"ui_accept")
	_box.advance()
	assert_int(slow.calls).is_equal(2)
	_box.close()
	slow.released.emit(line)
	assert_bool(_box.is_open()).is_false()
	assert_bool(_box.is_choosing()).is_false()
	assert_int(_closed).is_equal(1)


func test_listener_closing_on_answer_stops_the_conversation() -> void:
	_open()
	_box.answered.connect(func(_id: StringName, _tone: StringName) -> void: _box.close())
	_to_choice()
	_box.buttons()[0].pressed.emit()
	assert_bool(_box.is_open()).is_false()
	assert_int(_closed).is_equal(1)


## Um NPC de teste com o texto dado, sem tradução (a caixa mostra o original).
func _custom(speech: String) -> NpcData:
	var npc: NpcData = ContentDB.npc(&"teo_malaquias").duplicate()
	var text := "~ n1_1\nZed: %s [ID:SEM_CHAVE_{{x}}]\n=> END\n".replace("{{x}}", "1") % speech
	npc.dialogue = DialogueManager.create_resource_from_text(text)
	return npc


func test_missing_translation_shows_the_source_text() -> void:
	_make()
	_box.open_conversation(_custom("Oi, {{nome}}."), "n1_1", DialogueContext.from_player(null))
	assert_str(_box.text()).is_equal("Oi, colega.")
	_push(&"ui_accept")
	assert_bool(_box.is_open()).is_false()


func test_long_speech_is_paged_without_losing_words() -> void:
	var words: PackedStringArray = []
	for i in 120:
		words.append("palavra%d" % i)
	var speech := " ".join(words)
	_make(Vector2i(640, 360))
	_box.open_conversation(_custom(speech), "n1_1", DialogueContext.from_player(null))
	assert_int(_box.pages().size()).is_greater(1)
	assert_str(" ".join(_box.pages())).is_equal(speech)
	for i in _box.pages().size():
		assert_str(_box.text()).is_equal(_box.pages()[i])
		await await_idle_frame()
		assert_bool(Rect2(0, 0, 640, 360).encloses(_box.panel().get_global_rect())).is_true()
		_push(&"ui_accept")
	assert_bool(_box.is_open()).is_false()


## Toda conversa do Teo cabe na janela pequena, na escolha e na reação.
func test_every_conversation_fits_both_sizes() -> void:
	for size: Vector2i in [Vector2i(640, 360), Vector2i(1152, 648)]:
		for cue in ["n1_1", "n1_2", "n1_3"]:
			_open(cue, size)
			_to_choice()
			await await_idle_frame()
			await await_idle_frame()
			## Folga de 30% para a tradução: a resposta maior ainda cabe em 2 linhas.
			var font := _box.buttons()[0].get_theme_font("font")
			var font_size := _box.buttons()[0].get_theme_font_size("font_size")
			for button in _box.buttons():
				var width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				assert_float(width * 1.3).is_less(button.size.x * 2.0)
				assert_bool(Rect2(Vector2.ZERO, size).encloses(button.get_global_rect())).override_failure_message(button.text).is_true()
			assert_bool(Rect2(Vector2.ZERO, size).encloses(_box.panel().get_global_rect())).is_true()
			assert_int(_box.pages().size()).is_equal(1)
			_box.close()
