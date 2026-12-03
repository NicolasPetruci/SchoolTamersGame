extends GdUnitTestSuite
## Tela de criação do aluno (Stories 2.1 e 2.2): avançar/voltar sem perder
## escolhas, passo Atributos (1d4) e confirmar entregando o aluno. Sem trocar
## de cena (on_finished/on_cancel).

const A := CombatAttributes.AttributeType
const Scene := preload("res://scenes/character_creation/character_creation.tscn")

var screen
var finished: Array = []
var cancelled: Array = []


func before_test() -> void:
	finished = []
	cancelled = []
	screen = auto_free(Scene.instantiate())
	screen.on_finished = func(s: StudentData) -> void: finished.append(s)
	screen.on_cancel = func() -> void: cancelled.append(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	screen.roll_rng = rng
	add_child(screen)


func _fill_until_confirm() -> void:
	screen.set_student_name("Lia")
	screen.set_appearance(3)
	assert_bool(screen.go_next()).is_true()
	screen.select_race(&"humano")
	screen.set_plus_choice(0, A.COMBATE)
	screen.set_plus_choice(1, A.MAGIA)
	screen.set_plus_choice(2, A.SENTIDOS)
	screen.set_minus_choice(0, A.FORTUNA)
	assert_bool(screen.go_next()).is_true()
	screen.select_class(&"curandeiro")
	assert_bool(screen.go_next()).is_true()
	assert_bool(screen.go_next()).is_true()  # Atributos: a sugestão já gasta os pontos
	screen.select_ambition(StudentData.Ambition.MAIOR_DOMADOR)
	assert_bool(screen.go_next()).is_true()


func test_steps_in_order() -> void:
	assert_int(screen.step).is_equal(0)
	_fill_until_confirm()
	assert_int(screen.step).is_equal(5)


func test_cannot_advance_with_invalid_step() -> void:
	assert_bool(screen.go_next()).is_false()
	assert_str(screen.step_error()).is_equal("CREATION.ERR_NAME")
	screen.set_student_name("   ")
	assert_bool(screen.go_next()).is_false()
	screen.set_student_name("Lia")
	assert_bool(screen.go_next()).is_true()
	assert_bool(screen.go_next()).is_false()  # sem raça
	screen.select_race(&"humano")
	screen.set_plus_choice(0, A.COMBATE)
	assert_bool(screen.go_next()).is_false()  # escolhas incompletas
	assert_str(screen.step_error()).is_equal("CREATION.ERR_PLUS_COUNT")


func test_back_keeps_choices() -> void:
	_fill_until_confirm()
	var rolled: int = screen.rolled_points
	for i in 5:
		screen.go_back()
	assert_int(screen.step).is_equal(0)
	assert_str(screen.student_name).is_equal("Lia")
	assert_int(screen.appearance_index).is_equal(3)
	assert_str(String(screen.race_id)).is_equal("humano")
	assert_array(screen.plus_choices).is_equal([A.COMBATE, A.MAGIA, A.SENTIDOS])
	assert_array(screen.minus_choices).is_equal([A.FORTUNA])
	assert_str(String(screen.class_id)).is_equal("curandeiro")
	assert_int(screen.ambition).is_equal(StudentData.Ambition.MAIOR_DOMADOR)
	assert_int(screen.rolled_points).is_equal(rolled)
	assert_array(cancelled).is_empty()
	screen.go_back()  # no primeiro passo: volta ao título
	assert_array(cancelled).has_size(1)


func test_changing_race_resets_choices() -> void:
	screen.set_student_name("Lia")
	screen.go_next()
	screen.select_race(&"humano")
	screen.set_plus_choice(0, A.COMBATE)
	screen.select_race(&"elfo")
	assert_array(screen.plus_choices).is_empty()
	assert_array(screen.minus_choices).is_equal([-1])


func test_preview_shows_race_bonuses() -> void:
	screen.select_race(&"anao")
	var preview: Dictionary = screen.preview_attributes()
	assert_int(preview[A.RESISTENCIA]).is_equal(2)
	assert_int(preview[A.PERICIA]).is_equal(1)
	assert_int(preview[A.MAGIA]).is_equal(-1)


func test_confirm_creates_the_student() -> void:
	_fill_until_confirm()
	var student: StudentData = screen.confirm()
	assert_object(student).is_not_null()
	assert_array(finished).has_size(1)
	assert_object(finished[0]).is_same(student)
	assert_str(student.student_name).is_equal("Lia")
	assert_str(String(student.student_class_id)).is_equal("curandeiro")
	assert_int(student.attributes.combate).is_equal(1)
	assert_int(student.attributes.fortuna).is_equal(-1)
	assert_array(student.known_skills).is_equal([&"cura_rapida"])


func test_confirm_only_on_last_step() -> void:
	screen.set_student_name("Lia")
	assert_object(screen.confirm()).is_null()
	assert_array(finished).is_empty()


# --- Pelos widgets (revisão 2.1) ---

func _picker(key: String) -> OptionButton:
	return screen._find_focus_key(key) as OptionButton


func _pick(picker: OptionButton, id: int) -> void:
	var index := picker.get_item_index(id)
	picker.select(index)
	picker.item_selected.emit(index)


func _to_race_step() -> void:
	screen.set_student_name("Lia")
	screen.go_next()
	screen.select_race(&"humano")
	screen._render()


func test_picker_starts_on_none_and_stores_combate() -> void:
	_to_race_step()
	var picker := _picker("plus_0")
	assert_str(picker.get_item_text(picker.selected)).is_equal(tr("CREATION.NONE"))
	_pick(picker, A.COMBATE)
	assert_int(screen.plus_choices[0]).is_equal(A.COMBATE)
	picker = _picker("plus_0")  # o passo foi redesenhado
	assert_int(picker.get_selected_id()).is_equal(A.COMBATE)
	assert_str(picker.get_item_text(picker.selected)).is_equal(tr("ATTR.COMBATE"))


func test_picker_none_clears_the_slot() -> void:
	_to_race_step()
	_pick(_picker("plus_1"), A.MAGIA)
	assert_int(screen.plus_choices[1]).is_equal(A.MAGIA)
	_pick(_picker("plus_1"), screen.PICKER_NONE_ID)
	assert_int(screen.plus_choices[1]).is_equal(-1)


func test_next_button_follows_validation() -> void:
	_to_race_step()
	assert_bool(screen._next.disabled).is_true()
	_pick(_picker("plus_0"), A.COMBATE)
	_pick(_picker("plus_1"), A.PERICIA)
	_pick(_picker("plus_2"), A.SENTIDOS)
	_pick(_picker("minus_0"), A.COMBATE)  # pode cair num +
	assert_bool(screen._next.disabled).is_false()
	_pick(_picker("plus_1"), A.COMBATE)  # + repetido
	assert_bool(screen._next.disabled).is_true()
	assert_str(screen._error.text).is_equal(tr("CREATION.ERR_PLUS_REPEATED"))


func test_focus_returns_to_the_used_picker() -> void:
	_to_race_step()
	_pick(_picker("plus_2"), A.SENTIDOS)
	await get_tree().process_frame
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	assert_object(focused).is_not_null()
	assert_str(str(focused.get_meta("focus_key", ""))).is_equal("plus_2")


func test_race_button_press_selects_race() -> void:
	screen.set_student_name("Lia")
	screen.go_next()
	var btn: Button = screen._find_focus_key("race_fada")
	btn.pressed.emit()
	assert_str(String(screen.race_id)).is_equal("fada")


func test_hand_off_leaves_student_pending() -> void:
	_fill_until_confirm()
	screen.on_finished = screen.hand_off
	var student: StudentData = screen.confirm()
	assert_object(GameState.pending_student).is_same(student)
	GameState.pending_student = null


func test_confirm_only_once() -> void:
	_fill_until_confirm()
	assert_object(screen.confirm()).is_not_null()
	assert_object(screen.confirm()).is_null()
	assert_array(finished).has_size(1)


func test_failed_confirm_shows_why() -> void:
	_fill_until_confirm()
	screen.class_id = &"nao_existe"
	assert_object(screen.confirm()).is_null()
	assert_str(screen._error.text).is_equal(tr("CREATION.ERR_CONFIRM"))
	assert_array(finished).is_empty()


## Bug visto no jogo (2026-11-30): a tela não ocupava a janela, a área do meio
## ficava com altura 0 e o campo do nome não aparecia. Como no jogo, a tela
## fica direto na raiz (a cena atual).
func test_screen_fills_the_window_and_shows_the_name_field() -> void:
	var standalone = Scene.instantiate()
	get_tree().root.add_child(standalone)
	await get_tree().process_frame
	await get_tree().process_frame
	var window_size := get_tree().root.get_visible_rect().size
	assert_vector(standalone.size).is_equal(window_size)
	assert_float(standalone._scroll.size.y).is_greater(40.0)
	var name_field: Control = standalone._find_focus_key("name")
	assert_bool(name_field.is_visible_in_tree()).is_true()
	assert_float(name_field.size.y).is_greater(0.0)
	assert_bool(standalone._scroll.get_global_rect().encloses(name_field.get_global_rect())).is_true()
	standalone.queue_free()


# --- Passo Atributos (Story 2.2) ---

func _to_attributes_step(class_name_id: StringName = &"mago") -> void:
	screen.set_student_name("Lia")
	screen.go_next()
	screen.select_race(&"fada")
	screen.go_next()
	screen.select_class(class_name_id)
	assert_bool(screen.go_next()).is_true()
	assert_int(screen.step).is_equal(screen.Step.ATTRIBUTES)


func test_attributes_step_rolls_1d4_once() -> void:
	_to_attributes_step()
	var rolled: int = screen.rolled_points
	assert_int(rolled).is_between(1, 4)
	screen.go_back()
	screen.go_next()
	screen.go_back()
	screen.go_next()
	assert_int(screen.rolled_points).is_equal(rolled)
	# o RNG foi usado uma vez só: o próximo número é o de um gêmeo que rolou uma vez
	var twin := RandomNumberGenerator.new()
	twin.seed = 2
	twin.randi_range(1, 4)
	assert_int(screen.roll_rng.randi()).is_equal(twin.randi())


func test_suggestion_spends_all_points_in_class_order() -> void:
	_to_attributes_step(&"mago")  # Magia, Conhecimento, Sentidos, em ciclo
	assert_int(screen.points_left()).is_equal(0)
	var order := [A.MAGIA, A.CONHECIMENTO, A.SENTIDOS, A.MAGIA]
	var expected := {}
	for i in screen.rolled_points:
		expected[order[i]] = expected.get(order[i], 0) + 1
	assert_dict(screen.distribution).is_equal(expected)
	assert_bool(screen._next.disabled).is_false()


func test_manual_points_and_next_button() -> void:
	_to_attributes_step()
	for attr in screen.distribution.keys():
		while screen.distribution.get(attr, 0) > 0:
			screen.remove_point(attr)
	assert_int(screen.points_left()).is_equal(screen.rolled_points)
	screen._render()
	assert_bool(screen._next.disabled).is_true()
	assert_str(screen._error.text).is_equal(tr("CREATION.ERR_POINTS_LEFT"))
	for i in screen.rolled_points:
		screen.add_point(A.SENTIDOS)
	screen.add_point(A.SENTIDOS)  # sem pontos sobrando: não soma
	assert_int(screen.distribution[A.SENTIDOS]).is_equal(screen.rolled_points)
	screen._render()
	assert_bool(screen._next.disabled).is_false()


func test_point_cannot_pass_the_cap() -> void:
	_to_attributes_step()  # fada: Magia +2
	screen.rolled_points = 4
	screen.distribution = {}
	for i in 4:
		screen.add_point(A.MAGIA)
	assert_int(screen.distribution[A.MAGIA]).is_equal(3)  # 2 + 3 = +5, o 4º barra
	assert_int(screen.points_left()).is_equal(1)
	screen._render()
	var plus: Button = screen._find_focus_key("plus_point_%d" % A.MAGIA)
	assert_bool(plus.disabled).is_true()


func test_plus_button_adds_a_point() -> void:
	_to_attributes_step()
	var attr: int = screen.distribution.keys()[0]
	screen.remove_point(attr)
	screen._render()
	var btn: Button = screen._find_focus_key("plus_point_%d" % A.FORTUNA)
	btn.pressed.emit()
	assert_int(screen.distribution.get(A.FORTUNA, 0)).is_greater_equal(1)
	assert_int(screen.points_left()).is_equal(0)


func test_changing_class_reapplies_suggestion() -> void:
	_to_attributes_step(&"mago")
	screen.go_back()
	screen.select_class(&"espadachim")
	var expected := StudentProgression.suggested_distribution(ContentDB.student_class(&"espadachim"), screen.race_attributes(), screen.rolled_points)
	assert_dict(screen.distribution).is_equal(expected)


func test_confirm_gives_class_resources() -> void:
	_fill_until_confirm()
	var student: StudentData = screen.confirm()
	assert_int(student.vida.max_value).is_equal(18)
	assert_int(student.vida.current_value).is_equal(18)
	assert_int(student.vigor.max_value).is_equal(10)
	assert_int(student.energia.max_value).is_equal(30)
	assert_str(student.energy_resource_key).is_equal("RESOURCE.MANA")


func test_minus_and_suggestion_buttons() -> void:
	_to_attributes_step(&"mago")
	var given: int = screen.distribution[A.MAGIA]
	var minus: Button = screen._find_focus_key("minus_point_%d" % A.MAGIA)
	minus.pressed.emit()
	assert_int(screen.distribution.get(A.MAGIA, 0)).is_equal(given - 1)
	assert_int(screen.points_left()).is_equal(1)
	assert_bool(screen._next.disabled).is_true()
	var suggestion: Button = screen._find_focus_key("suggestion")
	suggestion.pressed.emit()
	assert_int(screen.points_left()).is_equal(0)
	assert_bool(screen._next.disabled).is_false()


func test_focus_returns_to_enabled_point_button() -> void:
	_to_attributes_step(&"mago")
	screen.rolled_points = 2
	screen.distribution = {A.MAGIA: 2}
	screen._render()
	var minus: Button = screen._find_focus_key("minus_point_%d" % A.MAGIA)
	minus.pressed.emit()  # Magia fica com 1: o "−" continua ativo
	await get_tree().process_frame
	await get_tree().process_frame
	var focused := get_viewport().gui_get_focus_owner()
	assert_str(str(focused.get_meta("focus_key", ""))).is_equal("minus_point_%d" % A.MAGIA)
	var plus: Button = screen._find_focus_key("plus_point_%d" % A.FORTUNA)
	plus.pressed.emit()  # gasta o último ponto: o "+" de Fortuna fica desabilitado
	await get_tree().process_frame
	await get_tree().process_frame
	focused = get_viewport().gui_get_focus_owner()
	assert_bool(focused is BaseButton and focused.disabled).is_false()


func test_race_change_keeps_a_valid_manual_distribution() -> void:
	_to_attributes_step(&"mago")
	screen.distribution = {A.FORTUNA: screen.rolled_points}
	screen.go_back()
	screen.go_back()
	screen.select_race(&"orc")  # não mexe em Fortuna: continua válida
	assert_dict(screen.distribution).is_equal({A.FORTUNA: screen.rolled_points})


func test_human_choice_that_breaks_the_cap_restores_suggestion() -> void:
	screen.set_student_name("Lia")
	screen.go_next()
	screen.select_race(&"humano")
	screen.set_plus_choice(0, A.COMBATE)
	screen.set_plus_choice(1, A.PERICIA)
	screen.set_plus_choice(2, A.SENTIDOS)
	screen.set_minus_choice(0, A.CARISMA)
	screen.go_next()
	screen.select_class(&"mago")
	screen.go_next()
	screen.rolled_points = 4
	screen.distribution = {A.FORTUNA: 4}
	screen.set_plus_choice(0, A.FORTUNA)  # Fortuna +1 + 4 = +5: ainda cabe
	assert_dict(screen.distribution).is_equal({A.FORTUNA: 4})
	screen.distribution = {A.MAGIA: 4}
	screen.race_id = &"fada"  # força uma base com Magia +2 (2 + 4 > +5)
	screen.set_minus_choice(0, A.CARISMA)
	assert_bool(screen.distribution.get(A.MAGIA, 0) < 4).is_true()
