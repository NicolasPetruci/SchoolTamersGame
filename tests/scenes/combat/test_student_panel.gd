extends GdUnitTestSuite
## Painel do aluno no combate (Story 2.3, UX-DR7): retrato, Vida/Vigor/Energia,
## gema de ação e botão Intervir. Pelos widgets, não só pela API. Textos
## comparados com o literal do ui.csv (tr dos dois lados passaria sem tradução).

const StudentPanel := preload("res://scenes/combat/student_panel.gd")
const StudentLook := preload("res://scenes/common/student_look.gd")
const A := CombatAttributes.AttributeType


func _student() -> StudentData:
	## Curandeira: Vida 18, Vigor 10, Mana 30 (dados da classe, Story 2.2).
	return StudentFactory.create("Lia", 2, &"orc", [], [], &"curandeiro", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)


func _panel(student: StudentData) -> Node:
	var panel: Node = auto_free(StudentPanel.new())
	add_child(panel)
	panel.bind(student)
	return panel


func test_bars_show_class_resources() -> void:
	var student := _student()
	student.vigor.current_value = 4
	var panel := _panel(student)
	assert_that(panel.bar_values(&"vida")).is_equal(Vector2i(18, 18))
	assert_that(panel.bar_values(&"vigor")).is_equal(Vector2i(4, 10))
	assert_that(panel.bar_values(&"energia")).is_equal(Vector2i(30, 30))
	assert_str(panel.bar_text(&"vida")).is_equal("Vida 18/18")
	assert_str(panel.bar_text(&"vigor")).is_equal("Vigor 4/10")
	assert_str(panel.bar_text(&"energia")).is_equal("Mana 30/30")


func test_energy_without_key_uses_generic_label() -> void:
	var student := _student()
	student.energy_resource_key = ""
	assert_str(_panel(student).bar_text(&"energia")).is_equal("Energia 30/30")


func test_portrait_uses_appearance_color() -> void:
	var panel := _panel(_student())
	assert_that(panel.portrait_color()).is_equal(Color("#b07cc6"))


func test_one_color_per_appearance_preset() -> void:
	assert_int(StudentLook.APPEARANCE_COLORS.size()).is_equal(StudentData.APPEARANCE_COUNT)
	assert_that(StudentLook.appearance_color(99)).is_equal(StudentLook.APPEARANCE_COLORS[0])


func test_gem_and_button_follow_action() -> void:
	var panel := _panel(_student())
	panel.refresh(true)
	assert_bool(panel.is_action_lit()).is_true()
	assert_bool(panel.intervene_button().disabled).is_false()
	assert_str(panel.action_text()).is_equal("Ação pronta")
	panel.refresh(false)
	assert_bool(panel.is_action_lit()).is_false()
	assert_bool(panel.intervene_button().disabled).is_true()
	assert_str(panel.action_text()).is_equal("Ação gasta")


func test_gem_colors_follow_design() -> void:
	var panel := _panel(_student())
	panel.refresh(true)
	assert_that(panel.gem_color()).is_equal(Color("#7fe3ff"))
	panel.refresh(false)
	assert_that(panel.gem_color()).is_equal(Color("#3a4466"))


func test_refresh_reads_new_values() -> void:
	var student := _student()
	var panel := _panel(student)
	student.energia.current_value = 12
	panel.refresh(true)
	assert_that(panel.bar_values(&"energia")).is_equal(Vector2i(12, 30))


func test_intervene_button_emits_signal() -> void:
	var panel := _panel(_student())
	panel.refresh(true)
	var hits: Array = []
	panel.intervene_requested.connect(func() -> void: hits.append(true))
	panel.intervene_button().pressed.emit()
	assert_int(hits.size()).is_equal(1)
	assert_str(panel.intervene_button().text).is_equal("Intervir (R / Y)")


func test_spent_action_blocks_button_and_key() -> void:
	var panel := _panel(_student())
	panel.refresh(false)
	var hits: Array = []
	panel.intervene_requested.connect(func() -> void: hits.append(true))
	panel.intervene_button().pressed.emit()
	panel.request_intervene()
	assert_int(hits.size()).is_equal(0)
	panel.refresh(true)
	panel.request_intervene()
	assert_int(hits.size()).is_equal(1)


func test_combat_gate_blocks_intervene() -> void:
	var panel := _panel(_student())
	var open := [false]
	panel.can_intervene = func() -> bool: return open[0]
	panel.refresh(true)
	assert_bool(panel.is_action_lit()).is_true()
	assert_bool(panel.intervene_button().disabled).is_true()
	var hits: Array = []
	panel.intervene_requested.connect(func() -> void: hits.append(true))
	panel.request_intervene()
	assert_int(hits.size()).is_equal(0)
	open[0] = true
	panel.refresh(true)
	assert_bool(panel.intervene_button().disabled).is_false()
	panel.request_intervene()
	assert_int(hits.size()).is_equal(1)


func test_only_the_button_takes_mouse_and_it_takes_no_focus() -> void:
	var panel := _panel(_student())
	var button: Button = panel.intervene_button()
	assert_int(button.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_int(button.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var stack: Array = [panel]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Control and node != button:
			assert_int((node as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		stack.append_array(node.get_children())
