extends GdUnitTestSuite
## Faixa do calendário (Story 4.2, T5): textos em pt-BR, atualiza no período,
## não pega mouse e fica na camada 5.

const P := CalendarState.Period

var _saved_player: PlayerData
var _saved_at_school := false
var _saved_locale := ""


func before_test() -> void:
	_saved_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_saved_player = GameState.player
	_saved_at_school = GameState.at_school()
	## Fora da escola por padrão: é onde o ícone de beat pendente aparece.
	GameState.set_at_school(false)


func after_test() -> void:
	TranslationServer.set_locale(_saved_locale)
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


# --- Bolinhas da cota (Story 4.5) ---

const S := ScheduledLesson.Status


func _lesson(day: int, status: int) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.lesson_id = &"alquimia"
	lesson.status = status
	return lesson


func _with_lessons(lessons: Array[ScheduledLesson]) -> PlayerData:
	var data := PlayerData.new()
	data.calendar.lessons = lessons
	data.calendar.schedule_week = CalendarRules.week_of(data.calendar.day)
	GameState.player = data
	return data


func test_quota_marks_follow_the_day_order_one_dot_per_lesson() -> void:
	var calendar := CalendarState.new()
	var lessons: Array[ScheduledLesson] = [_lesson(5, S.PENDENTE), _lesson(2, S.ASSISTIDA), _lesson(3, S.PERDIDA)]
	calendar.lessons = lessons
	calendar.schedule_week = CalendarRules.week_of(calendar.day)
	assert_array(CalendarStrip.quota_marks(calendar)).is_equal([S.ASSISTIDA, S.PERDIDA, S.PENDENTE])


func test_quota_marks_stop_at_the_dot_limit() -> void:
	var calendar := CalendarState.new()
	var lessons: Array[ScheduledLesson] = []
	for day in range(1, 9):
		lessons.append(_lesson(day, S.PENDENTE))
	calendar.lessons = lessons
	calendar.schedule_week = CalendarRules.week_of(calendar.day)
	assert_int(CalendarStrip.QUOTA_DOTS).is_equal(CalendarRules.DAYS_PER_WEEK)
	assert_int(CalendarStrip.quota_marks(calendar).size()).is_equal(CalendarStrip.QUOTA_DOTS)


func test_quota_marks_of_an_empty_grid_or_null_are_none() -> void:
	var calendar := CalendarState.new()
	calendar.schedule_week = CalendarRules.week_of(calendar.day)
	assert_array(CalendarStrip.quota_marks(calendar)).is_empty()
	assert_array(CalendarStrip.quota_marks(CalendarState.new())).is_empty()
	assert_array(CalendarStrip.quota_marks(null)).is_empty()


func test_quota_marks_of_a_grid_not_generated_for_this_week_are_none() -> void:
	var calendar := CalendarState.new()
	var lessons: Array[ScheduledLesson] = [_lesson(2, S.ASSISTIDA)]
	calendar.lessons = lessons
	calendar.schedule_week = 0
	assert_array(CalendarStrip.quota_marks(calendar)).is_empty()
	calendar.day = 9
	calendar.schedule_week = 1
	assert_array(CalendarStrip.quota_marks(calendar)).is_empty()


func test_strip_shows_the_marks_of_the_player_grid() -> void:
	var lessons: Array[ScheduledLesson] = [_lesson(2, S.ASSISTIDA), _lesson(3, S.PERDIDA)]
	_with_lessons(lessons)
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_array(strip.marks()).is_equal([S.ASSISTIDA, S.PERDIDA])


func test_marks_update_with_the_lesson_and_week_signals() -> void:
	var lessons: Array[ScheduledLesson] = [_lesson(2, S.PENDENTE), _lesson(3, S.PENDENTE)]
	_with_lessons(lessons)
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	lessons[0].status = S.ASSISTIDA
	GameEvents.lesson_attended.emit(&"alquimia")
	assert_array(strip.marks()).is_equal([S.ASSISTIDA, S.PENDENTE])
	lessons[1].status = S.PERDIDA
	GameEvents.lesson_missed.emit(&"alquimia")
	assert_array(strip.marks()).is_equal([S.ASSISTIDA, S.PERDIDA])
	GameState.player.calendar.lessons = []
	GameEvents.week_started.emit(2)
	assert_array(strip.marks()).is_empty()


func test_period_changed_does_not_wipe_the_marks() -> void:
	var lessons: Array[ScheduledLesson] = [_lesson(2, S.ASSISTIDA)]
	_with_lessons(lessons)
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	GameEvents.period_changed.emit(9, P.NOITE)
	assert_array(strip.marks()).is_equal([S.ASSISTIDA])


func test_strip_disconnects_the_lesson_signals_when_leaving_the_tree() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	remove_child(strip)
	for event: Signal in [GameEvents.lesson_attended, GameEvents.lesson_missed, GameEvents.week_started]:
		assert_bool(event.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == strip)).is_false()
	add_child(strip)
	for event: Signal in [GameEvents.lesson_attended, GameEvents.lesson_missed, GameEvents.week_started]:
		assert_bool(event.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == strip)).is_true()


# --- Advertências (Story 4.6) ---

func test_warnings_text_and_color_across_thresholds() -> void:
	assert_str(CalendarStrip.warnings_text(0)).is_equal("Advertências: 0/10")
	assert_str(CalendarStrip.warnings_text(4)).is_equal("Advertências: 4/10")
	assert_str(CalendarStrip.warnings_text(5)).is_equal("Advertências: 5/10")
	assert_str(CalendarStrip.warnings_text(8)).is_equal("Advertências: 8/10 !")
	assert_str(CalendarStrip.warnings_text(10)).is_equal("Advertências: 10/10 !")

	assert_object(CalendarStrip.warnings_color(0)).is_equal(CalendarStrip.COLOR_TEXT)
	assert_object(CalendarStrip.warnings_color(4)).is_equal(CalendarStrip.COLOR_TEXT)
	assert_object(CalendarStrip.warnings_color(5)).is_equal(Color("#e8a33d"))
	assert_object(CalendarStrip.warnings_color(8)).is_equal(Color("#e0574f"))
	assert_object(CalendarStrip.warnings_color(10)).is_equal(Color("#e0574f"))


func test_warnings_label_visibility_position_and_region_presence() -> void:
	var data := PlayerData.new()
	data.calendar.warnings = 0
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_bool(strip.warnings_visible()).is_false()

	## Também aparece fora da escola (na região).
	GameState.set_at_school(false)
	data.calendar.warnings = 5
	strip.refresh(data)
	assert_bool(strip.warnings_visible()).is_true()
	assert_str(strip.warnings_label().text).is_equal("Advertências: 5/10")
	assert_object(strip.warnings_label().get_theme_color("font_color")).is_equal(Color("#e8a33d"))

	var bg := strip.warnings_background()
	var coins_bg := strip.coins_background()
	assert_int(bg.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_float(bg.position.y).is_equal(coins_bg.position.y + coins_bg.size.y)
	assert_float(bg.position.x + bg.size.x).is_equal(CalendarStrip.PANEL_SIZE.x)


func test_warnings_label_updates_on_signals_and_disconnects_on_exit() -> void:
	var data := PlayerData.new()
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_bool(strip.warnings_visible()).is_false()

	data.calendar.warnings = 8
	GameEvents.warnings_changed.emit(8)
	assert_bool(strip.warnings_visible()).is_true()
	assert_str(strip.warnings_label().text).is_equal("Advertências: 8/10 !")
	assert_object(strip.warnings_label().get_theme_color("font_color")).is_equal(Color("#e0574f"))

	data.calendar.warnings = 10
	GameEvents.detention_started.emit(11)
	assert_str(strip.warnings_label().text).is_equal("Advertências: 10/10 !")

	data.calendar.warnings = 0
	GameEvents.detention_ended.emit()
	assert_bool(strip.warnings_visible()).is_false()

	remove_child(strip)
	for event: Signal in [GameEvents.warnings_changed, GameEvents.detention_started, GameEvents.detention_ended]:
		assert_bool(event.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == strip)).is_false()
	add_child(strip)
	for event: Signal in [GameEvents.warnings_changed, GameEvents.detention_started, GameEvents.detention_ended]:
		assert_bool(event.get_connections().any(func(c: Dictionary) -> bool: return c["callable"].get_object() == strip)).is_true()


func test_seven_quota_dots_fit_inside_panel_width() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	var dots := strip.quota_dots()
	assert_float(dots.position.x + dots.size.x).is_less_equal(CalendarStrip.PANEL_SIZE.x)


## Onde as bolinhas são DESENHADAS (centro + raio, a partir do Control delas), e não
## só o retângulo do Control: a 7ª precisa terminar dentro do painel.
func test_seventh_quota_dot_is_drawn_inside_panel_width() -> void:
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	var last := CalendarStrip.QUOTA_DOTS - 1
	assert_int(CalendarStrip.QUOTA_DOTS).is_equal(7)
	var center := CalendarStrip.quota_dot_center(last)
	assert_float(center.x).is_equal(10.0 + last * 22.0)
	var right_edge := strip.quota_dots().position.x + center.x + CalendarStrip.QUOTA_DOT_RADIUS
	assert_float(right_edge).is_less_equal(CalendarStrip.PANEL_SIZE.x)
	var bottom_edge := strip.quota_dots().position.y + center.y + CalendarStrip.QUOTA_DOT_RADIUS
	assert_float(bottom_edge).is_less_equal(CalendarStrip.PANEL_SIZE.y)
	## Cada bolinha cabe sem tocar a vizinha.
	var gap := CalendarStrip.quota_dot_center(1).x - CalendarStrip.quota_dot_center(0).x
	assert_float(gap).is_greater_equal(CalendarStrip.QUOTA_DOT_RADIUS * 2.0)


## Story 4.9: a faixa mostra o saldo real e segue o coins_changed.
func test_coins_show_the_balance_and_follow_changes() -> void:
	var data := PlayerData.new()
	Economy.ensure_state(data).coins = 42
	GameState.player = data
	var strip: CalendarStrip = auto_free(CalendarStrip.new())
	add_child(strip)
	assert_str(strip.coins_label().text).is_equal("Moedas: 42")
	Economy.add_coins(8)
	assert_str(strip.coins_label().text).is_equal("Moedas: 50")
	GameEvents.period_changed.emit(2, P.TARDE)
	assert_str(strip.coins_label().text).is_equal("Moedas: 50")
