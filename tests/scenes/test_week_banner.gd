extends GdUnitTestSuite
## Banner "NOVA SEMANA" (Story 4.2, T6): transitório, não modal, some sozinho.

const AccessState := preload("res://common/access_state.gd")

var _finished := false


func _on_finished() -> void:
	_finished = true


func test_layer_and_subtitle() -> void:
	var banner: WeekBanner = auto_free(WeekBanner.new())
	add_child(banner)
	banner.setup(2)
	assert_int(banner.layer).is_equal(28)
	assert_str(banner.subtitle_text()).is_equal("Semana 2")


func test_all_controls_ignore_mouse_and_focus() -> void:
	var banner: WeekBanner = auto_free(WeekBanner.new())
	add_child(banner)
	banner.setup(2)
	var controls := banner.find_children("*", "Control", true, false)
	assert_int(controls.size()).is_greater(0)
	for node: Node in controls:
		var control := node as Control
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_int(control.focus_mode).is_equal(Control.FOCUS_NONE)


func test_banner_leaves_tree_by_itself() -> void:
	_finished = false
	## Ritmo Rápido (Story 9.12): a faixa com a duração de base, sem a suíte
	## esperar mais.
	var previous := AccessState.rhythm
	AccessState.rhythm = AccessState.Rhythm.FAST
	var banner := WeekBanner.new()
	add_child(banner)
	banner.finished.connect(_on_finished)
	banner.setup(3)
	AccessState.rhythm = previous
	await get_tree().create_timer(WeekBanner.DURATION + 0.3).timeout
	assert_bool(_finished).is_true()
	## Se o tween não terminou, o teste não deixa o nó órfão.
	if is_instance_valid(banner):
		banner.free()
		fail("o banner devia ter se liberado sozinho")
