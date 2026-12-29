extends GdUnitTestSuite
## Prompt de reação (Story 2.5, UX-DR8): opções lado a lado com nome, custo,
## efeito e motivo; foco na primeira; aceitar avisa a skill, Recusar e
## ui_cancel avisam a recusa. Navegável por foco (controle/teclado).

const ReactionPrompt := preload("res://scenes/combat/reaction_prompt.gd")

var prompt: Node
var accepted: Array = []
var declines := 0
var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	prompt = auto_free(ReactionPrompt.new())
	add_child(prompt)
	accepted = []
	declines = 0
	prompt.accepted.connect(func(skill_id: StringName) -> void: accepted.append(skill_id))
	prompt.declined.connect(func() -> void: declines += 1)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _options() -> Array:
	return [
		{"skill_id": &"ataque_rapido", "name": "Ataque Rápido", "cost": "10 Vigor", "effect": "Ataca quem errou.", "reason": "Lobo errou o ataque."},
		{"skill_id": &"atrapalhar", "name": "Atrapalhar", "cost": "10 Mana", "effect": "−1d4 no próximo golpe.", "reason": "Lobo acertou 2 vezes seguidas."},
	]


func test_starts_closed() -> void:
	assert_bool(prompt.is_open()).is_false()
	assert_bool(prompt.visible).is_false()


func test_options_side_by_side_with_name_cost_effect_and_reason() -> void:
	prompt.open(_options())
	assert_bool(prompt.visible).is_true()
	assert_str(prompt.title_text()).is_equal("Reação!")
	assert_object(prompt.cards()).is_instanceof(HBoxContainer)
	assert_int(prompt.cards().get_child_count()).is_equal(2)
	assert_int(prompt.option_buttons().size()).is_equal(2)
	var texts: PackedStringArray = prompt.card_texts(0)
	assert_bool(texts.has("Ataque Rápido (10 Vigor)")).is_true()
	assert_bool(texts.has("Ataca quem errou.")).is_true()
	assert_bool(texts.has("Lobo errou o ataque.")).is_true()
	assert_str(prompt.decline_button().text).is_equal("Recusar")


func test_first_option_gets_focus() -> void:
	prompt.open(_options())
	assert_object(get_viewport().gui_get_focus_owner()).is_same(prompt.option_buttons()[0])


func test_accept_emits_the_skill_and_closes() -> void:
	prompt.open(_options())
	prompt.press(1)
	assert_array(accepted).is_equal([&"atrapalhar"])
	assert_int(declines).is_equal(0)
	assert_bool(prompt.is_open()).is_false()


func test_decline_button_emits_declined() -> void:
	prompt.open(_options())
	prompt.decline_button().pressed.emit()
	assert_int(declines).is_equal(1)
	assert_array(accepted).is_empty()
	assert_bool(prompt.is_open()).is_false()


func test_ui_cancel_declines() -> void:
	prompt.open(_options())
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	prompt._unhandled_input(event)
	assert_int(declines).is_equal(1)
	assert_bool(prompt.is_open()).is_false()


func test_focus_wraps_between_options_and_decline() -> void:
	prompt.open(_options())
	var buttons: Array[Button] = prompt.option_buttons()
	var first: Button = buttons[0]
	var decline: Button = prompt.decline_button()
	assert_object(first.get_node(first.focus_neighbor_right)).is_same(buttons[1])
	assert_object(first.get_node(first.focus_neighbor_left)).is_same(decline)
	assert_object(decline.get_node(decline.focus_neighbor_right)).is_same(first)


## Revisão da 2.5: o verbo de aceitar fica no botão ("Usar").
func test_accept_button_says_use() -> void:
	prompt.open(_options())
	for button: Button in prompt.option_buttons():
		assert_str(button.text).is_equal("Usar")


func test_focus_returns_to_the_previous_control_on_close() -> void:
	var before: Button = auto_free(Button.new())
	before.focus_mode = Control.FOCUS_ALL
	add_child(before)
	before.grab_focus()
	prompt.open(_options())
	prompt.press(0)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(before)


func test_focus_is_not_returned_to_a_freed_button() -> void:
	var before: Button = Button.new()
	before.focus_mode = Control.FOCUS_ALL
	add_child(before)
	before.grab_focus()
	before.queue_free()
	prompt.open(_options())
	prompt.press(0)
	assert_object(get_viewport().gui_get_focus_owner()).is_not_same(before)


## Story 9.13: o botão grande aceita a opção em foco, no mesmo tempo para todas.
func test_two_skills_share_the_time_and_the_big_button_takes_the_focused_one() -> void:
	prompt.open(_options())
	prompt.show_time(10.0, 10.0)
	prompt.option_buttons()[1].grab_focus()
	assert_float(prompt.seconds_left()).is_equal(10.0)
	prompt.big_button().pressed.emit()
	assert_array(accepted).is_equal([&"atrapalhar"])


func test_the_last_seconds_are_written_not_only_colored() -> void:
	prompt.open(_options())
	prompt.show_time(4.0, 10.0)
	assert_bool(prompt.warning_visible()).is_false()
	prompt.show_time(3.0, 10.0)
	assert_bool(prompt.warning_visible()).is_true()
	prompt.show_time(0.0, 0.0)
	assert_bool(prompt.warning_visible()).is_false()
	assert_bool(prompt.ring_visible()).is_false()


func test_first_instants_ignore_confirm_and_cancel() -> void:
	prompt.open(_options())
	assert_bool(prompt.is_armed()).is_false()
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	get_viewport().push_input(event)
	assert_int(declines).is_equal(0)
	prompt._process(prompt.arm_seconds)
	assert_bool(prompt.is_armed()).is_true()
	get_viewport().push_input(event)
	assert_int(declines).is_equal(1)


## Com 10 s ninguém rola texto: cada skill de reação tem uma frase curta.
func test_every_reaction_skill_has_a_short_effect() -> void:
	for id: StringName in [&"ataque_rapido", &"defesa_rapida", &"atrapalhar"]:
		var key: String = ContentDB.student_skill(id).effect_key + "_SHORT"
		assert_str(tr(key)).override_failure_message("sem frase curta: %s" % id).is_not_equal(key)
		assert_int(tr(key).length()).is_less_equal(45)
