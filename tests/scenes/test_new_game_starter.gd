extends GdUnitTestSuite
## Encaixe do ovo inicial no jogo novo (Story 3.1, AC 6/7): a criação do aluno
## abre a escolha do ovo por cima; voltar devolve à confirmação; o player.gd
## consome GameState.pending_starter no lugar da Fagulha.

const A := CombatAttributes.AttributeType
const CreationScene := preload("res://scenes/character_creation/character_creation.tscn")


func after_test() -> void:
	GameState.pending_student = null
	GameState.pending_starter = null
	GameState.pending_intro = false


## Confirma o aluno e pula a história até a escolha do ovo (Story 10.1).
func _confirm_to_egg(screen: Node) -> StudentData:
	var student: StudentData = screen.confirm()
	while screen.egg_choice() == null:
		screen.cutscene().skip()
	return student


func _player() -> Node:
	return auto_free(load("res://scenes/player/player.gd").new())


func test_pending_starter_replaces_the_default() -> void:
	var breu := StarterEggs.hatch(&"lobo_negro_do_mar", "Breu")
	GameState.pending_starter = breu
	var starter: CreatureData = _player()._take_starter()
	assert_object(starter).is_same(breu)
	assert_object(GameState.pending_starter).is_null()


func test_without_pending_starter_the_default_stays() -> void:
	var starter: CreatureData = _player()._take_starter()
	assert_str(starter.creature_name).is_equal("Fagulha")
	assert_str(String(starter.species_id)).is_equal("dragao_do_fim_filhote")


func _creation_at_confirm() -> Node:
	var screen = auto_free(CreationScene.instantiate())
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	screen.roll_rng = rng
	add_child(screen)
	screen.set_student_name("Lia")
	screen.go_next()
	screen.select_race(&"humano")
	screen.set_plus_choice(0, A.COMBATE)
	screen.set_plus_choice(1, A.MAGIA)
	screen.set_plus_choice(2, A.SENTIDOS)
	screen.set_minus_choice(0, A.FORTUNA)
	screen.go_next()
	screen.select_class(&"defensor")
	screen.go_next()
	screen.go_next()
	screen.select_ambition(StudentData.Ambition.MAIOR_DOMADOR)
	screen.go_next()
	return screen


func test_confirming_the_student_opens_the_egg_choice() -> void:
	var screen := _creation_at_confirm()
	var student := _confirm_to_egg(screen)
	assert_object(student).is_not_null()
	assert_object(GameState.pending_student).is_same(student)
	var egg: Control = screen.egg_choice()
	assert_object(egg).is_not_null()
	assert_str(String(egg.student_class)).is_equal("defensor")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(egg.cards()[3])


func test_egg_confirm_hatches_into_pending_starter() -> void:
	var screen := _creation_at_confirm()
	_confirm_to_egg(screen)
	var egg: Control = screen.egg_choice()
	var picked: Array = []
	egg.on_finished = func(c: CreatureData) -> void:
		picked.append(c)
		egg.hand_off(c)
	egg.select_egg(&"lobo_negro_do_mar")
	egg.set_creature_name("Breu")
	var creature: CreatureData = egg.confirm()
	assert_str(creature.creature_name).is_equal("Breu")
	assert_str(String(creature.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(picked.size()).is_equal(1)
	## O destino padrão deixa a criatura pendente para o player.gd.
	assert_object(GameState.pending_starter).is_same(creature)


func test_back_from_cards_returns_to_confirm_step() -> void:
	var screen := _creation_at_confirm()
	_confirm_to_egg(screen)
	var egg: Control = screen.egg_choice()
	egg.go_back()
	assert_object(screen.egg_choice()).is_null()
	assert_int(screen.step).is_equal(5)
	assert_object(GameState.pending_student).is_null()
	## O foco volta ao Confirmar da criação (guia de foco: devolução).
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen._next)
	## O aluno pode ser confirmado de novo.
	assert_object(screen.confirm()).is_not_null()
	## O embarque não repete: a próxima cena já é a do ovo.
	screen.cutscene().skip()
	assert_object(screen.egg_choice()).is_not_null()


func test_open_egg_choice_twice_returns_the_same_screen() -> void:
	var screen := _creation_at_confirm()
	_confirm_to_egg(screen)
	var first: Control = screen.egg_choice()
	var student := GameState.pending_student
	assert_object(screen.open_egg_choice(student)).is_same(first)
	var count := screen.get_children().filter(func(n: Node) -> bool: return n.scene_file_path.ends_with("egg_choice.tscn")).size()
	assert_int(count).is_equal(1)
