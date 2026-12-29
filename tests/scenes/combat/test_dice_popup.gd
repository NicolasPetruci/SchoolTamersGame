extends GdUnitTestSuite
## DicePopup (Story 9.5): o d20 gira e assenta, o natural se lê pela cor, pela
## forma e por escrito, e o histórico guarda as contas. O log que as mostra é do
## combate (test_combat_log).

const Timing := preload("res://scenes/combat/hud/hud_timing.gd")

var _previous_locale := ""


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)


func _popup() -> DicePopup:
	var popup: DicePopup = auto_free(DicePopup.new())
	add_child(popup)
	return popup


func _roll(natural: int, kind: StringName = &"hit", against: Dictionary = {}) -> Dictionary:
	return {"kind": kind, "actor": null, "actor_name": "Lia", "target": null, "natural": natural, "terms": [],
			"total": natural, "against": against, "outcome": &"hit"}


func _settled() -> void:
	await get_tree().create_timer(Timing.DIE_SPIN_SECONDS + 0.2).timeout


func test_the_die_settles_on_the_natural_and_keeps_the_math() -> void:
	var popup := _popup()
	popup.show_roll(_roll(14, &"hit", {"value": 12}))
	assert_bool(popup.is_showing()).is_true()
	assert_str(popup._math.text).is_equal(popup.history[0])
	await _settled()
	assert_str(popup._die_attacker.number.text).is_equal("14")
	assert_bool(popup._die_attacker.has_stars()).is_false()
	assert_bool(popup._die_attacker.is_tilted()).is_false()
	assert_bool(popup._tag.visible).is_false()
	assert_bool(popup._die_defender.visible).is_false()


func test_natural_20_and_1_differ_by_shape_and_text_not_only_color() -> void:
	var popup := _popup()
	popup.show_roll(_roll(20))
	await _settled()
	assert_bool(popup._die_attacker.has_stars()).is_true()
	assert_str(popup._tag.text).is_equal("CRÍTICO!")
	popup.skip()
	popup.show_roll(_roll(1))
	await _settled()
	assert_bool(popup._die_attacker.is_tilted()).is_true()
	assert_str(popup._tag.text).is_equal("FALHA CRÍTICA")


func test_opposed_roll_shows_two_dice() -> void:
	var popup := _popup()
	popup.show_roll(_roll(17, &"opposed", {"actor": null, "actor_name": "Bia", "natural": 11, "terms": [], "total": 11}))
	await _settled()
	assert_bool(popup._die_defender.visible).is_true()
	assert_str(popup._die_attacker.number.text).is_equal("17")
	assert_str(popup._die_defender.number.text).is_equal("11")


## O 1d100 do ovo não tem crítico: nem flash, nem estrela, nem aviso.
func test_percent_rolls_have_no_critical_marks() -> void:
	var popup := _popup()
	popup.show_roll(_roll(20, &"egg_drop", {"value": 10}))
	await _settled()
	assert_bool(popup._tag.visible).is_false()
	assert_bool(popup._flash.visible).is_false()


## Um flash só, curto: rolagens seguidas não piscam a tela.
func test_flash_happens_once_for_rolls_in_a_row() -> void:
	var popup := _popup()
	popup.show_roll(_roll(20))
	await _settled()
	assert_bool(popup._flash.visible).is_true()
	await get_tree().create_timer(Timing.FLASH_SECONDS).timeout
	assert_bool(popup._flash.visible).is_false()
	popup._last_flash_msec = Time.get_ticks_msec()
	popup.skip()
	popup.show_roll(_roll(20))
	await _settled()
	assert_bool(popup._flash.visible).is_false()


## Story 9.12: a rolagem nova espera a atual ser lida.
func test_a_new_roll_waits_for_the_current_one_and_history_grows() -> void:
	var popup := _popup()
	var heard: Array = []
	popup.history_changed.connect(func() -> void: heard.append(true))
	popup.show_roll(_roll(5))
	popup.show_roll(_roll(9))
	assert_int(popup.history.size()).is_equal(2)
	assert_int(heard.size()).is_equal(2)
	await _settled()
	assert_str(popup._die_attacker.number.text).is_equal("5")
	popup._process(popup.time_left() + 0.01)
	await _settled()
	assert_str(popup._die_attacker.number.text).is_equal("9")


func test_release_waits_for_the_last_roll() -> void:
	var popup: DicePopup = DicePopup.new()
	add_child(popup)
	popup.show_roll(_roll(5), 0.1)
	popup.release()
	assert_bool(popup.is_queued_for_deletion()).is_false()
	await get_tree().create_timer(0.1 + DicePopup.FADE_SECONDS + 0.2).timeout
	assert_bool(is_instance_valid(popup)).is_false()


## Story 9.9: quem age e o alvo ficam fora do popup; com o miolo apertado ele
## muda de forma.
func test_the_popup_goes_where_it_does_not_cover_the_actor_or_the_target() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = Vector2i(640, 360)
	add_child(screen)
	var popup: DicePopup = auto_free(DicePopup.new())
	screen.add_child(popup)
	var focus: Array[Rect2] = [Rect2(310, 90, 36, 40), Rect2(420, 180, 36, 40)]
	var sides: Array[Rect2] = [Rect2(16, 16, 180, 328), Rect2(444, 16, 180, 328)]
	popup.avoid = func(_r: Dictionary) -> Dictionary: return {"focus": focus, "hud": sides}
	popup.show_roll(_roll(14, &"hit", {"value": 12}))
	for i in 4:
		await get_tree().process_frame
	for zone in focus + sides:
		assert_bool(popup.popup_rect().intersects(zone)).override_failure_message(
				"%s cobre %s" % [popup.popup_rect(), zone]).is_false()
	## O alvo passa para baixo do popup (a câmera andou): ele sai de cima.
	focus[1] = Rect2(popup.popup_rect().get_center() - Vector2(18, 20), Vector2(36, 40))
	for i in 4:
		await get_tree().process_frame
	assert_bool(popup.popup_rect().intersects(focus[1])).is_false()
