extends GdUnitTestSuite
## Tela do repertório (Story 2.6, FR20): lista as conhecidas com tipo, custo
## e efeito; marca até 4; a 5ª é recusada com motivo; Confirmar aplica,
## Cancelar e ui_cancel descartam; foco na primeira linha; e a Bolsa só mostra
## o botão fora de combate e com aluno.

const RepertoireUI := preload("res://scenes/repertoire/repertoire_ui.gd")
const BagScene := preload("res://scenes/bag_ui/bag_ui.tscn")

var ui: CanvasLayer
var confirmed: Array = []
var cancels := 0
var _previous_locale := ""
var _previous_player: PlayerData
var _previous_at_school := false


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_at_school = GameState.at_school()
	GameState.set_at_school(true)
	ui = auto_free(RepertoireUI.new())
	add_child(ui)
	confirmed = []
	cancels = 0
	ui.confirmed.connect(func(ids: Array[StringName]) -> void: confirmed.append(ids))
	ui.cancelled.connect(func() -> void: cancels += 1)


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	GameState.set_at_school(_previous_at_school)


## Mago (Mana) que conhece as 4 skills do conteúdo e mais `extra`.
func _student(extra: Array = []) -> StudentData:
	var s := StudentData.new()
	s.student_name = "Lia"
	s.energy_resource_key = "RESOURCE.MANA"
	for id in [&"cura_rapida", &"ataque_rapido", &"defesa_rapida", &"atrapalhar"]:
		s.learn_skill(id)
	for id in extra:
		s.learn_skill(id)
	return s


func _row_texts() -> Array:
	return ui.rows().map(func(b: Button) -> String: return b.text)


func test_starts_closed() -> void:
	assert_bool(ui.is_open()).is_false()
	assert_bool(ui.visible).is_false()
	assert_int(ui.layer).is_equal(20)


func test_lists_known_skills_with_kind_cost_and_mark() -> void:
	ui.open(_student())
	assert_bool(ui.visible).is_true()
	assert_str(ui.title_text()).is_equal("Meu repertório")
	assert_str(ui.counter_text()).is_equal("Ativas: 4 de 4")
	var texts := _row_texts()
	assert_int(texts.size()).is_equal(4)
	assert_str(texts[0]).is_equal("[x] Cura Rápida (Ativa · 10 Mana)")
	assert_str(texts[1]).is_equal("[x] Ataque Rápido (Reação · 10 Vigor)")


func test_effect_text_is_shown() -> void:
	ui.open(_student())
	var labels: Array = []
	for node in ui.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_bool(labels.has("Cura 10% da Vida máxima da criatura aliada.")).is_true()


func test_first_row_gets_focus() -> void:
	ui.open(_student())
	assert_object(get_viewport().gui_get_focus_owner()).is_same(ui.rows()[0])


func test_toggle_unmarks_and_marks() -> void:
	ui.open(_student())
	ui.toggle(0)
	assert_str(ui.counter_text()).is_equal("Ativas: 3 de 4")
	assert_str(_row_texts()[0]).starts_with("[  ] Cura Rápida")
	assert_array(ui.selected_ids()).is_equal([&"ataque_rapido", &"defesa_rapida", &"atrapalhar"])
	ui.rows()[0].pressed.emit()
	assert_str(ui.counter_text()).is_equal("Ativas: 4 de 4")


func test_fifth_is_refused_with_reason() -> void:
	ui.open(_student([&"extra"]))
	assert_str(_row_texts()[4]).is_equal("[  ] extra — skill desconhecida")
	ui.toggle(4)
	assert_str(ui.message_text()).is_equal("Já tenho 4 ativas. Tire uma antes.")
	assert_bool(ui.selected_ids().has(&"extra")).is_false()
	assert_str(ui.counter_text()).is_equal("Ativas: 4 de 4")


func test_confirm_applies_and_closes() -> void:
	var s := _student()
	ui.open(s)
	ui.toggle(0)
	ui.toggle(3)
	ui.confirm()
	assert_bool(ui.is_open()).is_false()
	assert_array(s.active_skill_ids()).is_equal([&"ataque_rapido", &"defesa_rapida"])
	assert_int(confirmed.size()).is_equal(1)
	assert_array(confirmed[0]).is_equal([&"ataque_rapido", &"defesa_rapida"])


func test_cancel_discards() -> void:
	var s := _student()
	ui.open(s)
	ui.toggle(0)
	ui.cancel()
	assert_bool(ui.is_open()).is_false()
	assert_int(cancels).is_equal(1)
	assert_array(s.active_skill_ids()).is_equal([&"cura_rapida", &"ataque_rapido", &"defesa_rapida", &"atrapalhar"])


func test_ui_cancel_discards() -> void:
	var s := _student()
	ui.open(s)
	ui.toggle(1)
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	ui._unhandled_input(event)
	assert_bool(ui.is_open()).is_false()
	assert_int(cancels).is_equal(1)
	assert_int(s.active_skill_ids().size()).is_equal(4)


func test_confirm_disabled_with_nothing_selected() -> void:
	var s := StudentData.new()
	s.learn_skill(&"cura_rapida")
	ui.open(s)
	ui.toggle(0)
	assert_bool(ui.confirm_button().disabled).is_true()
	assert_str(ui.message_text()).is_equal("Preciso levar pelo menos 1 skill.")
	ui.confirm()
	assert_bool(ui.is_open()).is_true()
	assert_array(s.active_skill_ids()).is_equal([&"cura_rapida"])


func test_locked_student_keeps_screen_open_with_reason() -> void:
	var s := _student()
	s.active_skills_locked = true
	ui.open(s)
	ui.toggle(0)
	ui.confirm()
	assert_bool(ui.is_open()).is_true()
	assert_str(ui.message_text()).is_equal("Não dá para trocar no meio da luta.")
	assert_int(s.active_skill_ids().size()).is_equal(4)


func test_empty_repertoire_message() -> void:
	ui.open(StudentData.new())
	assert_int(ui.rows().size()).is_equal(0)
	var labels: Array = []
	for node in ui.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	assert_bool(labels.has("Ainda não conheço nenhuma skill.")).is_true()
	assert_bool(ui.confirm_button().disabled).is_false()


func test_debug_learn_all_keeps_the_local_selection() -> void:
	var s := StudentData.new()
	s.learn_skill(&"atrapalhar")
	s.learn_skill(&"cura_rapida")
	ui.open(s)
	ui.toggle(0)  ## desmarca Atrapalhar, ainda sem confirmar
	ui.debug_button().pressed.emit()
	assert_bool(ui.selected_ids().has(&"atrapalhar")).is_false()
	assert_bool(ui.selected_ids().has(&"cura_rapida")).is_true()


func test_focus_ring_wraps_inside_the_screen() -> void:
	ui.open(_student())
	var rows: Array[Button] = ui.rows()
	var first := rows[0]
	var cancel: Button = ui.confirm_button().get_parent().get_child(1)
	assert_object(first.get_node(first.focus_neighbor_top)).is_same(cancel)
	assert_object(cancel.get_node(cancel.focus_neighbor_bottom)).is_same(first)
	assert_object(rows[1].get_node(rows[1].focus_neighbor_top)).is_same(first)


func test_open_screen_blocks_avatar_movement() -> void:
	ui.open(_student())
	assert_object(get_tree().get_first_node_in_group(&"blocks_player_movement")).is_same(ui)
	ui.cancel()
	assert_object(get_tree().get_first_node_in_group(&"blocks_player_movement")).is_null()


func test_debug_learn_all_teaches_every_content_skill() -> void:
	var s := StudentData.new()
	s.learn_skill(&"atrapalhar")
	ui.open(s)
	assert_bool(ui.debug_button().visible).is_equal(OS.is_debug_build())
	ui.debug_button().pressed.emit()
	assert_array(s.known_skills).contains_exactly_in_any_order(ContentDB.student_skill_ids())
	assert_int(ui.rows().size()).is_equal(ContentDB.student_skill_ids().size())


# --- Bolsa ---

func _bag(student: StudentData, combat := false) -> CanvasLayer:
	var player := PlayerData.new()
	player.student = student
	GameState.player = player
	var bag: CanvasLayer = auto_free(BagScene.instantiate())
	bag.combat_mode = combat
	add_child(bag)
	bag.open()
	return bag


func test_bag_shows_repertoire_button_out_of_combat() -> void:
	var bag := _bag(_student())
	assert_bool(bag.repertoire_button().visible).is_true()
	assert_str(bag.repertoire_button().text).is_equal("Repertório")
	bag.repertoire_button().pressed.emit()
	assert_bool(bag.repertoire_ui().is_open()).is_true()
	bag.close()
	assert_bool(bag.repertoire_ui().is_open()).is_false()


func test_bag_hides_repertoire_button_while_repertoire_is_locked() -> void:
	var s := _student()
	s.active_skills_locked = true
	var bag := _bag(s)
	assert_bool(bag.repertoire_button().visible).is_false()
	bag.open_repertoire()
	assert_object(bag.repertoire_ui()).is_null()


func test_bag_hides_repertoire_button_in_combat_or_without_student() -> void:
	var in_combat := _bag(_student(), true)
	assert_bool(in_combat.repertoire_button().visible).is_false()
	var no_student := _bag(null)
	assert_bool(no_student.repertoire_button().visible).is_false()
	no_student.open_repertoire()
	assert_object(no_student.repertoire_ui()).is_null()
