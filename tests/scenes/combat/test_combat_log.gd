extends GdUnitTestSuite
## Log do combate (Story 9.5, UX-DR10): recolhido mostra o fim das mensagens,
## abre e fecha pelo botão, guarda as rolagens e rola por teclado e controle.

const CombatLog := preload("res://scenes/combat/hud/combat_log.gd")


func _log() -> CombatLog:
	var box: CombatLog = auto_free(CombatLog.new())
	add_child(box)
	return box


func test_starts_collapsed_and_the_button_opens_and_closes() -> void:
	var box := _log()
	box.toggle.pressed.connect(func() -> void: box.set_open(not box.is_open()))
	assert_bool(box.is_open()).is_false()
	assert_bool(box._rolls.visible).is_false()
	box.toggle.pressed.emit()
	assert_bool(box.is_open()).is_true()
	assert_bool(box._rolls.visible).is_true()
	box.toggle.pressed.emit()
	assert_bool(box.is_open()).is_false()


## Antes o painel aberto cobria o próprio botão e o log não fechava.
func test_open_log_does_not_cover_the_toggle() -> void:
	var box := _log()
	box.set_open(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(box.scroll_area().get_global_rect().intersects(box.toggle.get_global_rect())).is_false()


func test_collapsed_keeps_the_last_messages_and_open_shows_all() -> void:
	var box := _log()
	var lines := ["um", "dois", "tres", "quatro", "cinco", "seis", "sete"]
	box.show_messages(lines)
	assert_str(box.messages.text).contains("sete")
	assert_int(box.messages.lines_skipped).is_equal(lines.size() - CombatLog.COLLAPSED_LINES)
	box.set_open(true)
	assert_int(box.messages.lines_skipped).is_equal(0)
	box.show_rolls(["conta nova", "conta velha"])
	assert_str(box.rolls_text()).is_equal("conta nova\nconta velha")


func test_open_log_takes_focus_and_scrolls_with_the_arrows() -> void:
	var box := _log()
	box.open_height = 60.0
	var rolls: Array = []
	for i in 20:
		rolls.append("rolagem %d: d20 (10) = 10" % i)
	box.show_rolls(rolls)
	box.set_open(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(box.scroll_area().has_focus()).is_true()
	var down := InputEventAction.new()
	down.action = "ui_down"
	down.pressed = true
	get_viewport().push_input(down)
	await get_tree().process_frame
	assert_int(box.scroll_area().scroll_vertical).is_greater(0)
	box.set_open(false)
	assert_bool(box.scroll_area().has_focus()).is_false()
