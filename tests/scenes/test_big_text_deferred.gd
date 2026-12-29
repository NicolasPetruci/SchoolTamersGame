extends GdUnitTestSuite
## Story 10.8, AC 4: a tela liberada antes do ajuste adiado não pode deixar erro
## no log ("Error calling deferred method: 'GDScript::fit'").

const Scene := preload("res://scenes/stable/stable_ui.tscn")
const BigText := preload("res://scenes/common/big_text.gd")


func test_freeing_the_stable_before_the_deferred_fit_logs_no_error() -> void:
	await assert_error(func() -> void:
		var screen = Scene.instantiate()
		add_child(screen)
		screen.open(PlayerData.new())
		screen.free()
		await get_tree().process_frame
		await get_tree().process_frame).is_success()


func test_freeing_the_list_before_the_deferred_reveal_logs_no_error() -> void:
	await assert_error(func() -> void:
		var panel := PanelContainer.new()
		var scroll := ScrollContainer.new()
		var rows := VBoxContainer.new()
		panel.add_child(scroll)
		scroll.add_child(rows)
		add_child(panel)
		## O fit adia o reveal_focus da própria rolagem.
		BigText.fit(scroll, rows, panel)
		BigText.reveal_focus.call_deferred(scroll)
		panel.free()
		await get_tree().process_frame
		await get_tree().process_frame).is_success()