extends GdUnitTestSuite
## Página do Calendário do Caderno (Story 4.8, T2): cabeçalho, grade 7x3 com ✓/✗/!,
## hoje com contorno star-gold, marca do período atual no texto, evento e beats já
## disparados (os futuros não), resumo (cota igual à da faixa, advertências, punição),
## a lista da direita e o encaixe nos retângulos em 1152x648 e 640x360.

const CalendarPageScript := preload("res://scenes/notebook/calendar_page.gd")
const P := CalendarState.Period
const S := ScheduledLesson.Status
const SERPENT_RED := Color("#c8343e")
const STAR_GOLD := Color("#f2c14e")
const LESSON_FILL := Color("#f7d98a")

var _previous_locale := ""
var _previous_player: PlayerData
var _previous_beats: Variant = null
var _page: Control


func before_test() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_previous_player = GameState.player
	_previous_beats = StoryDirector.beats_override
	var none: Array[StoryBeatData] = []
	StoryDirector.beats_override = none


func after_test() -> void:
	TranslationServer.set_locale(_previous_locale)
	GameState.player = _previous_player
	StoryDirector.beats_override = _previous_beats


func _lesson(day: int, period: int, id: StringName, status: int = S.PENDENTE, mandatory: bool = false) -> ScheduledLesson:
	var lesson := ScheduledLesson.new()
	lesson.day = day
	lesson.period = period
	lesson.lesson_id = id
	lesson.status = status
	lesson.mandatory = mandatory
	return lesson


func _beat(id: StringName, day: int, period: int) -> StoryBeatData:
	var beat := StoryBeatData.new()
	beat.id = id
	beat.day = day
	beat.period = period
	beat.title_key = "STORY.DEMO_PRIMEIRO_AVISO_TITLE"
	return beat


## Semana 2 (dias 8 a 14), hoje é o dia 10 (quarta), à tarde.
func _data() -> PlayerData:
	var data := PlayerData.new()
	var calendar := data.calendar
	calendar.day = 10
	calendar.period = P.TARDE
	calendar.schedule_week = 2
	calendar.lessons = [
		_lesson(8, P.MANHA, &"alquimia", S.ASSISTIDA),
		_lesson(9, P.TARDE, &"medicina", S.PERDIDA),
		_lesson(10, P.TARDE, &"ferraria"),
		_lesson(11, P.MANHA, &"geografia", S.PENDENTE, true),
	]
	var event := ScheduledEvent.new()
	event.day = 12
	event.period = P.NOITE
	event.event_id = &"feira_da_cantina"
	calendar.week_event = event
	return data


func _page_for(data: PlayerData, left: Rect2 = Rect2(20, 52, 300, 250), right: Rect2 = Rect2(340, 52, 300, 250)) -> Control:
	_page = auto_free(CalendarPageScript.new())
	add_child(_page)
	_page.layout(left, right)
	_page.refresh(data)
	return _page


func test_header_line_has_week_day_and_month() -> void:
	var page := _page_for(_data())
	assert_str(page.header_text()).is_equal("Semana 2 · dia 10 do mês 1")


func test_grid_marks_attended_missed_pending_and_mandatory() -> void:
	var page := _page_for(_data())
	var attended: String = page.cell_text(0, P.MANHA)
	assert_str(attended).contains("Alq")
	assert_str(attended).contains("✓")
	var missed: String = page.cell_text(1, P.TARDE)
	assert_str(missed).contains("Med")
	assert_str(missed).contains("✗")
	var pending: String = page.cell_text(2, P.TARDE)
	assert_str(pending).contains("Fer")
	assert_bool(pending.contains("✓") or pending.contains("✗")).is_false()
	var mandatory: String = page.cell_text(3, P.MANHA)
	assert_str(mandatory).contains("Geo")
	assert_str(mandatory).contains("!")
	assert_bool(String(page.cell_text(0, P.NOITE)).is_empty()).is_true()


func test_current_period_cell_has_a_text_mark() -> void:
	var page := _page_for(_data())
	assert_str(page.cell_text(2, P.TARDE)).contains("▸")
	assert_bool(String(page.cell_text(2, P.MANHA)).contains("▸")).is_false()
	assert_bool(String(page.cell_text(1, P.TARDE)).contains("▸")).is_false()


func test_today_column_has_the_gold_outline_and_lessons_the_lesson_fill() -> void:
	var page := _page_for(_data())
	assert_object(page.today_outline_color()).is_equal(STAR_GOLD)
	assert_int(page.today_weekday()).is_equal(2)
	var column: Rect2 = page.cell_rect(2, P.MANHA).merge(page.cell_rect(2, P.NOITE))
	assert_bool(page.today_outline_rect().encloses(column)).is_true()
	assert_object(page.cell_fill_color(0, P.MANHA)).is_equal(LESSON_FILL)
	assert_object(page.cell_fill_color(0, P.NOITE)).is_not_equal(LESSON_FILL)
	assert_object(page.today_outline_color()).is_not_equal(SERPENT_RED)


func test_week_event_shows_in_its_cell() -> void:
	var page := _page_for(_data())
	assert_str(page.cell_text(4, P.NOITE)).contains("+")
	assert_bool(String(page.cell_text(4, P.MANHA)).contains("+")).is_false()


func test_fired_beats_of_the_week_show_and_future_ones_do_not() -> void:
	var data := _data()
	var beats: Array[StoryBeatData] = [
		_beat(&"b_fired", 9, P.MANHA),
		_beat(&"b_future", 13, P.TARDE),
		_beat(&"b_old", 3, P.MANHA),
	]
	StoryDirector.beats_override = beats
	data.calendar.fired_beats = [&"b_fired", &"b_old"]
	var page := _page_for(data)
	assert_str(page.cell_text(1, P.MANHA)).contains("*")
	assert_bool(String(page.cell_text(5, P.TARDE)).contains("*")).is_false()
	var rows: Array[String] = page.right_rows()
	var joined := "\n".join(rows)
	assert_str(joined).contains("Ter · Manhã · Um bilhete na porta do dormitório")
	assert_int(rows.filter(func(r: String) -> bool: return r.contains("bilhete")).size()).is_equal(1)


func test_quota_matches_the_strip_marks() -> void:
	var data := _data()
	var page := _page_for(data)
	var marks := CalendarStrip.quota_marks(data.calendar)
	var done := marks.count(S.ASSISTIDA)
	assert_str(page.quota_text()).is_equal("Cota da semana: %d de %d aulas" % [done, marks.size()])
	assert_str(page.quota_text()).is_equal("Cota da semana: 1 de 4 aulas")


func test_warnings_line_is_the_strips_text() -> void:
	var data := _data()
	data.calendar.warnings = 8
	var page := _page_for(data)
	assert_str(page.warnings_line()).is_equal(CalendarStrip.warnings_text(8))
	assert_str(page.warnings_line()).is_equal("Advertências: 8/10 !")
	data.calendar.warnings = 2
	page.refresh(data)
	assert_str(page.warnings_line()).is_equal("Advertências: 2/10")


func test_detention_line_only_during_the_detention() -> void:
	var data := _data()
	var page := _page_for(data)
	assert_str(page.detention_line()).is_equal("")
	data.calendar.detention_until = 15
	page.refresh(data)
	assert_str(page.detention_line()).is_equal("Punição: faltam 5 dias")
	data.calendar.detention_until = 11
	page.refresh(data)
	assert_str(page.detention_line()).is_equal("Punição: falta 1 dia")
	data.calendar.detention_until = 9
	page.refresh(data)
	assert_str(page.detention_line()).is_equal("")


func test_right_list_has_the_lessons_in_order_with_day_period_name_and_state() -> void:
	var page := _page_for(_data())
	var rows: Array[String] = page.right_rows()
	var lessons: Array[String] = []
	for row in rows:
		if row.contains(" · ") and not row.begins_with("Evento"):
			lessons.append(row)
	assert_array(lessons).is_equal([
		"Seg · Manhã · Alquimia ✓",
		"Ter · Tarde · Medicina ✗",
		"Qua · Tarde · Ferraria",
		"Qui · Manhã · Geografia !",
	])
	assert_str("\n".join(rows)).contains("Evento: Feira na cantina")


func test_empty_week_has_no_lessons_and_a_note() -> void:
	var data := PlayerData.new()
	var page := _page_for(data)
	assert_str(page.quota_text()).is_equal("Cota da semana: 0 de 0 aulas")
	assert_str("\n".join(page.right_rows())).contains("Sem aulas nesta semana.")
	assert_str(page.header_text()).is_equal("Semana 1 · dia 1 do mês 1")


func test_null_data_does_not_break() -> void:
	var page := _page_for(null)
	assert_str(page.header_text()).is_equal("Semana 1 · dia 1 do mês 1")


func test_refresh_follows_the_data() -> void:
	var data := _data()
	var page := _page_for(data)
	data.calendar.lessons[2].status = S.ASSISTIDA
	page.refresh(data)
	assert_str(page.cell_text(2, P.TARDE)).contains("✓")
	assert_str(page.quota_text()).is_equal("Cota da semana: 2 de 4 aulas")


func test_every_lesson_has_a_short_name() -> void:
	for lesson in ContentDB.lessons():
		var key := "LESSON.%s.SHORT" % String(lesson.id).to_upper()
		assert_str(tr(key)).is_not_equal(key)
		assert_int(tr(key).length()).is_between(2, 4)


func _fits(page: Control, left: Rect2, right: Rect2) -> void:
	assert_bool(left.encloses(page.left_content_rect())).is_true()
	assert_bool(right.encloses(page.right_content_rect())).is_true()
	assert_int(page.cell_font_size()).is_greater_equal(8)


func test_fits_in_the_big_window_rects() -> void:
	var left := Rect2(40, 60, 408, 380)
	var right := Rect2(470, 60, 408, 380)
	var data := _data()
	data.calendar.warnings = 10
	data.calendar.detention_until = 15
	var page := _page_for(data, left, right)
	_fits(page, left, right)


func test_fits_in_the_640x360_window_rects() -> void:
	var left := Rect2(32, 56, 226, 190)
	var right := Rect2(270, 56, 226, 190)
	var data := _data()
	data.calendar.warnings = 10
	data.calendar.detention_until = 15
	var page := _page_for(data, left, right)
	_fits(page, left, right)
	assert_int(page.cell_rect(0, 0).size.x as int).is_greater_equal(20)


func test_relayout_after_the_window_changes() -> void:
	var page := _page_for(_data())
	var small := Rect2(10, 10, 200, 160)
	page.layout(small, Rect2(220, 10, 200, 160))
	_fits(page, small, Rect2(220, 10, 200, 160))


# --- Story 5.7: a região que fecha ---

func test_region_line_counts_down_and_then_says_closed() -> void:
	var data := PlayerData.new()
	var page := _page_for(data)
	var table := {
		105: "", 106: "Litoral da Vila Allegria: faltam 7 dias", 110: "Litoral da Vila Allegria: faltam 3 dias",
		112: "Litoral da Vila Allegria: falta 1 dia", 113: "Litoral da Vila Allegria: fechou",
		400: "Litoral da Vila Allegria: fechou",
	}
	for day: int in table:
		data.calendar.day = day
		page.refresh(data)
		assert_str(page.region_line()).override_failure_message(str(day)).is_equal(table[day])


func test_the_last_open_day_is_listed_only_in_its_week() -> void:
	var data := PlayerData.new()
	data.calendar.day = 106
	var page := _page_for(data)
	assert_str(page.right_rows()[0]).is_equal("Dom · último dia: Litoral da Vila Allegria")
	for day: int in [105, 113]:
		data.calendar.day = day
		page.refresh(data)
		assert_bool("\n".join(page.right_rows()).contains("último dia")).override_failure_message(str(day)).is_false()


## O pior caso da semana do fechamento: uma aula por dia, evento, advertências e punição.
func _closing_week(day: int) -> PlayerData:
	var data := PlayerData.new()
	var calendar := data.calendar
	calendar.day = day
	calendar.schedule_week = CalendarRules.week_of(day)
	var first := (calendar.schedule_week - 1) * CalendarRules.DAYS_PER_WEEK + 1
	for i in CalendarRules.DAYS_PER_WEEK:
		calendar.lessons.append(_lesson(first + i, P.MANHA, &"alquimia", S.PENDENTE, true))
	var event := ScheduledEvent.new()
	event.day = first + 2
	event.period = P.NOITE
	event.event_id = &"feira_da_cantina"
	calendar.week_event = event
	calendar.warnings = 10
	calendar.detention_until = day + 5
	return data


## Nas páginas de verdade do Caderno, nas duas janelas, tudo aparece.
func test_the_closing_week_fits_the_notebook_pages_at_both_sizes() -> void:
	for viewport: Vector2 in [Vector2(1152, 648), Vector2(640, 360)]:
		var notebook: CanvasLayer = auto_free(load("res://scenes/notebook/notebook_ui.gd").new())
		add_child(notebook)
		notebook.apply_layout(viewport)
		var rects: Array = notebook.page_rects()
		for day: int in [112, 113]:
			var page := _page_for(_closing_week(day), rects[0], rects[1])
			var where := "%s dia %d" % [viewport, day]
			assert_str(page.region_line()).is_not_empty()
			_fits(page, rects[0], rects[1])
			for label_name: String in ["Quota", "Warnings", "Detention", "Region"]:
				var label: Label = page.find_child(label_name, true, false)
				assert_bool(label.visible).override_failure_message(where + " " + label_name).is_true()
				## Com a fonte pixel (9.1) a linha comprida quebra: tem de caber a altura toda.
				var font_size := label.get_theme_font_size("font_size")
				var height := label.get_theme_default_font().get_multiline_string_size(label.text,
						HORIZONTAL_ALIGNMENT_LEFT, label.size.x, font_size).y
				assert_float(height).override_failure_message(where + " " + label_name).is_less_equal(label.size.y)
				assert_float(label.position.y + label.size.y).override_failure_message(where + " " + label_name).is_less_equal(rects[0].size.y)
			var shown := page.find_child("Right", true, false).get_children().filter(
					func(n: Node) -> bool: return not n.is_queued_for_deletion() and n.visible)
			assert_int(shown.size()).override_failure_message(where).is_equal(page.right_rows().size())


func test_trial_points_line_only_after_the_first_record() -> void:
	var player := PlayerData.new()
	_page = auto_free(CalendarPageScript.new())
	add_child(_page)
	_page.refresh(player)
	assert_str(_page.trial_points_line()).is_empty()
	player.trials.mastered.append(&"vila_allegria")
	_page.refresh(player)
	assert_str(_page.trial_points_line()).is_equal("Pontos de Provação: 0")
	player.trials.points = 13
	_page.layout(Rect2(0, 0, 230, 250), Rect2(250, 0, 230, 250))
	_page.refresh(player)
	assert_str(_page.trial_points_line()).is_equal("Pontos de Provação: 13")


func _trial_rows(player: PlayerData, day: int) -> Array:
	player.calendar.day = day
	_page.refresh(player)
	## Sem aulas, o que vem antes do título das aulas (fora o último dia da região).
	var rows: Array = _page.right_rows()
	return rows.slice(0, rows.find("Aulas da semana")).filter(func(row: String) -> bool:
		return not row.contains("último dia"))


func test_trial_note_follows_the_week_and_the_region() -> void:
	var player := PlayerData.new()
	_page = auto_free(CalendarPageScript.new())
	add_child(_page)
	_page.layout(Rect2(20, 52, 300, 250), Rect2(340, 52, 300, 250))
	assert_array(_trial_rows(player, 16)).is_empty()
	player.calendar.fired_beats.append(&"provacao")
	assert_array(_trial_rows(player, 17)).is_equal(["Provação: primeira tentativa", "esperando na Vila Allegria."])
	player.trials.last_attempt_days = {&"vila_allegria": 17}
	assert_array(_trial_rows(player, 21)).is_equal(["Nova tentativa: próxima semana"])
	assert_array(_trial_rows(player, 22)).is_equal(["Provação: nova tentativa", "disponível na Vila Allegria"])
	assert_array(_trial_rows(player, 106)).is_equal(["Provação: última chance.", "Não haverá outra."])
	player.trials.last_attempt_days = {&"vila_allegria": 106}
	assert_array(_trial_rows(player, 108)).is_equal(["Provação: a ilha vai partir", "sem outra tentativa."])
	assert_array(_trial_rows(player, 113)).is_empty()
	player.trials.mastered.append(&"vila_allegria")
	assert_array(_trial_rows(player, 22)).is_empty()
