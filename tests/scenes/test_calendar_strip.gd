extends GdUnitTestSuite
## Faixa do calendário (Story 4.2, T5): textos em pt-BR, atualiza no período,
## não pega mouse e fica na camada 5.

const P := CalendarState.Period

var _saved_player: PlayerData


func before_test() -> void:
	_saved_player = GameState.player


func after_test() -> void:
	GameState.player = _saved_player


func _state(day: int, period: int) -> CalendarState:
	var state := CalendarState.new()
	state.day = day
	state.period = period
	return state


func test_texts_day_one_morning() -> void:
	var t := CalendarStrip.texts(_state(1, P.MANHA), 0)
	assert_str(t["date"]).is_equal("Dia 1")
	assert_str(t["subtitle"]).is_equal("Mês 1 · Seg")
	assert_str(t["period"]).is_equal("Manhã")
	assert_str(t["coins"]).is_equal("Moedas: 0")


func test_texts_day_31_night() -> void:
	var t := CalendarStrip.texts(_state(31, P.NOITE), 0)
	assert_str(t["date"]).is_equal("Dia 3")
	assert_str(t["subtitle"]).is_equal("Mês 2 · Qua")
	assert_str(t["period"]).is_equal("Noite")


func test_layer_is_5() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	assert_int(strip.layer).is_equal(5)


func test_strip_refreshes_on_period_changed() -> void:
	var data := PlayerData.new()
	data.calendar = _state(2, P.TARDE)
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_str(strip.date_text()).is_equal("Dia 2")
	## O sinal traz o estado novo; o GameState.player fica de propósito diferente.
	GameEvents.period_changed.emit(9, P.NOITE)
	assert_str(strip.date_text()).is_equal("Dia 9")
	assert_str(strip.period_text()).is_equal("Noite")
	assert_int(strip.period_index()).is_equal(P.NOITE)


func test_strip_keeps_listening_after_leaving_and_reentering_tree() -> void:
	var data := PlayerData.new()
	data.calendar = _state(1, P.MANHA)
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	remove_child(strip)
	add_child(strip)
	GameEvents.period_changed.emit(5, P.TARDE)
	assert_str(strip.date_text()).is_equal("Dia 5")
	assert_int(strip.period_index()).is_equal(P.TARDE)


func test_coins_label_sits_inside_its_own_background() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	var bg := strip.coins_background()
	assert_object(bg).is_not_null()
	assert_int(bg.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_bool(bg.is_ancestor_of(strip.coins_label())).is_true()
	var label := strip.coins_label()
	assert_float(label.position.x).is_greater_equal(0.0)
	assert_float(label.position.x + label.get_minimum_size().x).is_less_equal(bg.size.x)
	assert_float(label.position.y + label.get_minimum_size().y).is_less_equal(bg.size.y)


func test_all_controls_ignore_mouse_and_focus() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	var controls := strip.find_children("*", "Control", true, false)
	assert_int(controls.size()).is_greater(0)
	for node: Node in controls:
		var control := node as Control
		assert_int(control.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_int(control.focus_mode).is_equal(Control.FOCUS_NONE)
