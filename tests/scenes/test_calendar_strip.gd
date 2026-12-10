extends GdUnitTestSuite
## Faixa do calendário (Story 4.2, T5): textos em pt-BR, atualiza no período,
## não pega mouse e fica na camada 5.

const P := CalendarState.Period

var _saved_player: PlayerData
var _saved_at_school := false


func before_test() -> void:
	_saved_player = GameState.player
	_saved_at_school = GameState.at_school()
	## Fora da escola por padrão: é onde o ícone de beat pendente aparece.
	GameState.set_at_school(false)


func after_test() -> void:
	GameState.player = _saved_player
	GameState.set_at_school(_saved_at_school)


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


func test_pending_beat_icon_follows_the_beat_signals() -> void:
	var data := PlayerData.new()
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_bool(strip.pending_visible()).is_false()
	data.calendar.pending_beats.append(&"aviso")
	GameEvents.beat_pending.emit(&"aviso")
	assert_bool(strip.pending_visible()).is_true()
	data.calendar.pending_beats.clear()
	GameEvents.beat_triggered.emit(&"aviso")
	assert_bool(strip.pending_visible()).is_false()


func test_pending_beat_icon_is_hidden_at_school_even_with_pending_beats() -> void:
	## Na escola o hub mostra a fila: o ícone é "algo aconteceu na escola" e só vale
	## fora dela.
	var data := PlayerData.new()
	data.calendar.pending_beats.append(&"aviso")
	GameState.player = data
	GameState.set_at_school(true)
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_bool(strip.pending_visible()).is_false()
	GameEvents.beat_pending.emit(&"aviso")
	assert_bool(strip.pending_visible()).is_false()
	GameState.set_at_school(false)
	GameEvents.beat_pending.emit(&"aviso")
	assert_bool(strip.pending_visible()).is_true()


func test_pending_beat_icon_is_hidden_before_building_and_without_player() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	assert_bool(strip.pending_visible()).is_false()
	GameState.player = null
	add_child(strip)
	assert_bool(strip.pending_visible()).is_false()


func test_pending_beat_label_is_translated_and_sits_left_of_the_coins() -> void:
	var previous_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var data := PlayerData.new()
	data.calendar.pending_beats.append(&"aviso")
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	TranslationServer.set_locale(previous_locale)
	assert_bool(strip.pending_visible()).is_true()
	assert_str(strip.pending_label().text).is_equal("Algo aconteceu na escola")
	var bg := strip.pending_background()
	assert_int(bg.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_float(bg.position.x + bg.size.x).is_less_equal(strip.coins_background().position.x)
	assert_float(bg.position.y).is_equal(strip.coins_background().position.y)


func test_strip_disconnects_its_signals_when_leaving_the_tree() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	remove_child(strip)
	for event: Signal in [GameEvents.beat_pending, GameEvents.beat_triggered, GameEvents.period_changed]:
		assert_bool(event.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == strip)).is_false()
