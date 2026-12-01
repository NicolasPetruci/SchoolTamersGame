extends GdUnitTestSuite
## Tela de criação do aluno (Story 2.1): avançar/voltar sem perder escolhas e
## confirmar entregando o aluno. Sem trocar de cena (on_finished/on_cancel).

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
	screen.select_ambition(StudentData.Ambition.MAIOR_DOMADOR)
	assert_bool(screen.go_next()).is_true()


func test_steps_in_order() -> void:
	assert_int(screen.step).is_equal(0)
	_fill_until_confirm()
	assert_int(screen.step).is_equal(4)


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
	for i in 4:
		screen.go_back()
	assert_int(screen.step).is_equal(0)
	assert_str(screen.student_name).is_equal("Lia")
	assert_int(screen.appearance_index).is_equal(3)
	assert_str(String(screen.race_id)).is_equal("humano")
	assert_array(screen.plus_choices).is_equal([A.COMBATE, A.MAGIA, A.SENTIDOS])
	assert_array(screen.minus_choices).is_equal([A.FORTUNA])
	assert_str(String(screen.class_id)).is_equal("curandeiro")
	assert_int(screen.ambition).is_equal(StudentData.Ambition.MAIOR_DOMADOR)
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
