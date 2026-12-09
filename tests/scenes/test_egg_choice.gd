extends GdUnitTestSuite
## Tela de escolha do ovo inicial (Story 3.1): os 4 cartões com classe de
## foco, chocagem e estrelas de sinergia; o nome da criatura; foco, anel,
## mouse e ui_cancel nos dois passos. Sem trocar de cena (on_finished/on_cancel).

const Scene := preload("res://scenes/egg_choice/egg_choice.tscn")

var screen
var finished: Array = []
var cancelled: int = 0


func after_test() -> void:
	GameState.pending_student = null
	GameState.pending_starter = null
	GameState.travel_arrival = TravelArrival.NONE


func _open(class_id: StringName) -> void:
	finished = []
	cancelled = 0
	screen = auto_free(Scene.instantiate())
	screen.student_class = class_id
	screen.on_finished = func(c: CreatureData) -> void: finished.append(c)
	screen.on_cancel = func() -> void: cancelled += 1
	add_child(screen)


func _cancel_event() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	return event


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_four_cards_in_gdd_order_with_names() -> void:
	_open(&"mago")
	var cards: Array = screen.cards()
	assert_int(cards.size()).is_equal(4)
	assert_str(cards[0].text).is_equal("Dragão do Fim")
	assert_str(cards[1].text).is_equal("Lobo Negro do Mar")
	assert_str(cards[2].text).is_equal("Serpente Basilisco de Duas Cabeças")
	assert_str(cards[3].text).is_equal("Tartaruga de Cristal")


func test_card_shows_focus_class_hatch_and_stars() -> void:
	_open(&"defensor")
	var lines: PackedStringArray = screen.card_lines(&"tartaruga_de_cristal")
	assert_bool(lines.has("Classe de foco: Defensor")).is_true()
	assert_bool(lines.has("Choca em 5 dias")).is_true()
	assert_bool(lines.has("Mago ★☆☆")).is_true()
	assert_bool(lines.has("Curandeiro ★★☆")).is_true()
	## A linha da classe do aluno vem destacada.
	assert_bool(lines.has("▶ Defensor ★★★")).is_true()
	var lobo: PackedStringArray = screen.card_lines(&"lobo_negro_do_mar")
	assert_bool(lobo.has("▶ Defensor ★★☆")).is_true()
	assert_bool(lobo.has("Espadachim ★★★")).is_true()


func test_initial_focus_on_the_class_focus_egg() -> void:
	_open(&"defensor")
	assert_object(_focus()).is_same(screen.cards()[3])
	_open(&"espadachim")
	assert_object(_focus()).is_same(screen.cards()[1])


func test_focus_ring_wraps_cards_and_back() -> void:
	_open(&"mago")
	var cards: Array = screen.cards()
	var back: Control = screen.back_button()
	assert_object(cards[0].get_node(cards[0].focus_neighbor_left)).is_same(back)
	assert_object(back.get_node(back.focus_neighbor_right)).is_same(cards[0])
	assert_object(cards[3].get_node(cards[3].focus_next)).is_same(back)


func test_mouse_gives_focus() -> void:
	_open(&"mago")
	screen.cards()[2].mouse_entered.emit()
	assert_object(_focus()).is_same(screen.cards()[2])


func test_select_egg_goes_to_name_with_default_name() -> void:
	_open(&"mago")
	screen.cards()[1].pressed.emit()
	assert_str(String(screen.selected_egg())).is_equal("lobo_negro_do_mar")
	assert_bool(screen.is_naming()).is_true()
	assert_str(screen.creature_name).is_equal("Maré")
	assert_object(_focus()).is_same(screen.name_edit())
	assert_int(screen.name_edit().max_length).is_equal(16)


func test_empty_name_refused_with_reason() -> void:
	_open(&"mago")
	screen.select_egg(&"serpente_basilisco")
	screen.set_creature_name("   ")
	assert_object(screen.confirm()).is_null()
	assert_str(screen.error_text()).is_equal("Dê um nome à criatura.")
	assert_bool(screen.confirm_button().disabled).is_true()
	assert_int(finished.size()).is_equal(0)


func test_confirm_hatches_named_creature_once() -> void:
	_open(&"defensor")
	screen.select_egg(&"lobo_negro_do_mar")
	screen.set_creature_name("Breu")
	var creature: CreatureData = screen.confirm()
	assert_object(creature).is_not_null()
	assert_str(creature.creature_name).is_equal("Breu")
	assert_str(String(creature.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(finished.size()).is_equal(1)
	assert_object(screen.confirm()).is_null()
	assert_int(finished.size()).is_equal(1)


func test_confirm_refused_on_cards_step() -> void:
	_open(&"mago")
	assert_object(screen.confirm()).is_null()
	assert_int(finished.size()).is_equal(0)


func test_name_ring_wraps_edit_confirm_back() -> void:
	_open(&"mago")
	screen.select_egg(&"dragao_do_fim_filhote")
	var edit: Control = screen.name_edit()
	var back: Control = screen.back_button()
	assert_object(edit.get_node(edit.focus_previous)).is_same(back)
	assert_object(back.get_node(back.focus_next)).is_same(edit)


func test_ui_cancel_on_name_returns_to_cards_keeping_choice() -> void:
	_open(&"mago")
	screen.select_egg(&"tartaruga_de_cristal")
	screen.set_creature_name("Pedra")
	screen._unhandled_input(_cancel_event())
	assert_bool(screen.is_naming()).is_false()
	assert_str(String(screen.selected_egg())).is_equal("tartaruga_de_cristal")
	assert_object(_focus()).is_same(screen.cards()[3])
	assert_bool(screen.cards()[3].button_pressed).is_true()
	assert_int(cancelled).is_equal(0)
	## Voltar ao mesmo ovo mantém o nome digitado.
	screen.select_egg(&"tartaruga_de_cristal")
	assert_str(screen.creature_name).is_equal("Pedra")


func test_other_egg_gets_its_default_name() -> void:
	_open(&"mago")
	screen.select_egg(&"tartaruga_de_cristal")
	screen.set_creature_name("Pedra")
	screen.go_back()
	screen.select_egg(&"serpente_basilisco")
	assert_str(screen.creature_name).is_equal("Sibila")


func test_ui_cancel_on_cards_leaves_the_screen() -> void:
	_open(&"mago")
	screen._unhandled_input(_cancel_event())
	assert_int(cancelled).is_equal(1)


func test_class_from_pending_student() -> void:
	var student := StudentData.new()
	student.set_student_class(&"curandeiro")
	GameState.pending_student = student
	screen = auto_free(Scene.instantiate())
	screen.on_finished = func(_c: CreatureData) -> void: pass
	add_child(screen)
	assert_str(String(screen.student_class)).is_equal("curandeiro")
	assert_object(_focus()).is_same(screen.cards()[2])


func test_after_confirm_back_and_select_do_nothing() -> void:
	_open(&"mago")
	screen.select_egg(&"lobo_negro_do_mar")
	assert_object(screen.confirm()).is_not_null()
	screen._unhandled_input(_cancel_event())
	screen.go_back()
	screen.go_back()
	screen.select_egg(&"serpente_basilisco")
	assert_bool(screen.is_naming()).is_true()
	assert_str(String(screen.selected_egg())).is_equal("lobo_negro_do_mar")
	assert_int(cancelled).is_equal(0)


func test_hover_on_buttons_does_not_steal_the_name_field() -> void:
	_open(&"mago")
	screen.select_egg(&"lobo_negro_do_mar")
	assert_object(_focus()).is_same(screen.name_edit())
	screen.back_button().mouse_entered.emit()
	screen.confirm_button().mouse_entered.emit()
	assert_object(_focus()).is_same(screen.name_edit())


func test_hover_on_back_gives_focus_on_cards() -> void:
	_open(&"mago")
	screen.back_button().mouse_entered.emit()
	assert_object(_focus()).is_same(screen.back_button())


## Esc de verdade (pela viewport) com o foco no campo do nome volta aos cartões.
func test_real_escape_on_name_field_returns_to_cards() -> void:
	_open(&"mago")
	screen.select_egg(&"tartaruga_de_cristal")
	assert_object(_focus()).is_same(screen.name_edit())
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key)
	assert_bool(screen.is_naming()).is_false()
	assert_int(cancelled).is_equal(0)


func test_leading_spaces_do_not_eat_letters() -> void:
	_open(&"mago")
	screen.select_egg(&"lobo_negro_do_mar")
	screen.set_creature_name("   Abcdefghijklmnop")
	var creature: CreatureData = screen.confirm()
	assert_object(creature).is_not_null()
	assert_str(creature.creature_name).is_equal("Abcdefghijklmnop")


func test_hatch_days_text_singular_and_plural() -> void:
	_open(&"mago")
	assert_str(screen.hatch_text(1)).is_equal("Choca em 1 dia")
	assert_str(screen.hatch_text(5)).is_equal("Choca em 5 dias")


## Sem o on_cancel da criação, a tela fecha e devolve o foco ao controle de antes.
func test_standalone_close_restores_previous_focus() -> void:
	var before: Button = auto_free(Button.new())
	add_child(before)
	before.grab_focus()
	var egg = Scene.instantiate()
	egg.student_class = &"mago"
	add_child(egg)
	assert_object(_focus()).is_not_same(before)
	egg.go_back()
	assert_object(_focus()).is_same(before)


func test_hand_off_clears_a_stale_travel_arrival() -> void:
	## Jogo novo não herda a chegada de uma viagem anterior (revisão da 4.3).
	GameState.travel_arrival = TravelArrival.SCHOOL_DOCK
	_open(&"mago")
	screen.hand_off(CreatureFactory.from_species(&"lobo_negro_do_mar"))
	assert_bool(GameState.travel_arrival == TravelArrival.NONE).is_true()
