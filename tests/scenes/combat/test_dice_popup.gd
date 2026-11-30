extends GdUnitTestSuite
## DicePopup: o botão do log de rolagens abre e FECHA o log (o painel aberto
## não pode cobrir o botão).


func test_log_toggle_opens_and_closes() -> void:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	assert_bool(popup._log_panel.visible).is_false()
	popup.toggle_log()
	assert_bool(popup._log_panel.visible).is_true()
	popup.toggle_log()
	assert_bool(popup._log_panel.visible).is_false()


func test_open_log_does_not_cover_the_toggle() -> void:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	popup.toggle_log()
	await get_tree().process_frame
	var panel_rect: Rect2 = popup._log_panel.get_global_rect()
	var toggle_rect: Rect2 = popup._toggle.get_global_rect()
	assert_bool(panel_rect.intersects(toggle_rect)).is_false()
	# o botão vem depois do painel: desenhado e clicado por cima
	assert_int(popup._toggle.get_index()).is_greater(popup._log_panel.get_index())
