extends Control
## Página do Calendário do Caderno (Story 4.8, T2), aba 0. Construída em código; o Caderno
## a hospeda e a mantém atualizada. API:
## - `refresh(data)`: relê o PlayerData (calendário, grade, evento, beats) e refaz os textos.
## - `layout(left_rect, right_rect)`: encaixa a página esquerda e a direita em dois
##   retângulos dados em coordenadas do PAI desta página (o Caderno passa o interior das
##   duas páginas do livro, já sem o título "Calendário", que o Caderno desenha). O tamanho
##   da fonte e a altura das linhas saem desses retângulos, com piso, para caber em 640x360.
## O Control em si não ocupa nada nem pega mouse: o clique direito chega ao fundo do Caderno.
## Esquerda: semana e dia, grade 7x3 (Seg a Dom por Manhã, Tarde, Noite) e o resumo (cota,
## advertências, punição, a região que fecha, Story 5.7, e os pontos de Provação, 7.2). Direita: o último dia da
## região (na semana dele), as aulas da semana em ordem, o evento e os beats já
## disparados. Beats futuros ficam em segredo (decisão do Project Lead). Sem estado novo.
## Story 6.4: a missão aceita (ou recusada) a 7 dias ou menos de expirar ganha uma
## linha no alto da direita e uma marca na noite do último dia, se ele é desta semana.
## Story 7.3: a Provação já anunciada e sem maestria ganha uma linha no alto da
## direita, com o que dá para fazer (ou esperar).

const CalendarStripScript := preload("res://scenes/hud/calendar_strip.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const TrialServiceScript := preload("res://systems/trials/trial_service.gd")
const TrialScript := preload("res://resources/trial/trial_data.gd")

## Cores da DESIGN.md (as mesmas do Caderno). A aula é `#f7d98a`; o serpent-red nunca entra.
const COLOR_PAPER := Color("#efe4c8")
const COLOR_PAPER_SHADE := Color("#d9caa3")
const COLOR_INK := Color("#2b2118")
const COLOR_INK_SOFT := Color("#5a4a3a")
const COLOR_TODAY := Color("#f2c14e")
const COLOR_LESSON := Color("#f7d98a")

const MAX_FONT_SIZE := 14
const MIN_FONT_SIZE := 8
const MIN_LIST_FONT_SIZE := 9
const TODAY_BORDER := 2
## Marcas no texto: o período atual, o evento da semana e o beat que já disparou. O
## estado da aula (✓, ✗) e o "!" da obrigatória vêm do ui.csv.
const MARK_NOW := "▸"
const MARK_EVENT := "+"
const MARK_BEAT := "*"
const MARK_MANDATORY := "!"
const MARK_QUEST := "◆"
## A partir de quantos dias (contando hoje) a missão aparece.
const QUEST_WARNING_DAYS := 7

var _data: PlayerData
var _left_rect := Rect2()
var _right_rect := Rect2()
var _left: Control
var _right: Control
var _header: Label
var _day_headers: Array[Label] = []
var _period_headers: Array[Label] = []
## Células por [dia da semana][período]: o painel (fundo e linha) e o texto dentro dele.
var _cell_panels: Array = []
var _cell_labels: Array = []
var _cell_styles: Array = []
var _today_outline: Panel
var _today_style: StyleBoxFlat
var _quota: Label
var _warnings: Label
var _detention: Label
var _region: Label
var _trial_points: Label
var _list_rows: Array[Label] = []
var _row_texts: Array[String] = []
var _cell_font_size := MAX_FONT_SIZE
var _left_content := Rect2()
var _right_content := Rect2()
var _today_weekday := -1


func _init() -> void:
	name = "CalendarPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left = _make_holder("Left")
	_right = _make_holder("Right")
	_header = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_header.name = "Header"
	_left.add_child(_header)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		var label := _make_label(COLOR_INK_SOFT, MAX_FONT_SIZE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = TranslationServer.translate("CALENDAR.WEEKDAY_%d" % weekday)
		_left.add_child(label)
		_day_headers.append(label)
	for period in CalendarRules.PERIOD_COUNT:
		var label := _make_label(COLOR_INK_SOFT, MAX_FONT_SIZE)
		_left.add_child(label)
		_period_headers.append(label)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		var panels: Array[Panel] = []
		var labels: Array[Label] = []
		var styles: Array[StyleBoxFlat] = []
		for period in CalendarRules.PERIOD_COUNT:
			var panel := Panel.new()
			panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0, 0, 0, 0)
			style.border_color = COLOR_PAPER_SHADE
			style.set_border_width_all(1)
			panel.add_theme_stylebox_override("panel", style)
			var label := _make_label(COLOR_INK, MAX_FONT_SIZE)
			label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			label.offset_left = 2.0
			label.offset_right = -1.0
			panel.add_child(label)
			_left.add_child(panel)
			panels.append(panel)
			labels.append(label)
			styles.append(style)
		_cell_panels.append(panels)
		_cell_labels.append(labels)
		_cell_styles.append(styles)
	## O contorno de hoje fica por cima das células: um painel só com a borda.
	_today_outline = Panel.new()
	_today_outline.name = "TodayOutline"
	_today_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_today_style = StyleBoxFlat.new()
	_today_style.draw_center = false
	_today_style.border_color = COLOR_TODAY
	_today_style.set_border_width_all(TODAY_BORDER)
	_today_outline.add_theme_stylebox_override("panel", _today_style)
	_left.add_child(_today_outline)
	_quota = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_quota.name = "Quota"
	_warnings = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_warnings.name = "Warnings"
	_detention = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_detention.name = "Detention"
	_region = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_region.name = "Region"
	_trial_points = _make_label(COLOR_INK, MAX_FONT_SIZE)
	_trial_points.name = "TrialPoints"
	for label in [_quota, _warnings, _detention, _region, _trial_points]:
		_left.add_child(label)


# --- API pública ---

## Relê o jogador e refaz tudo. `data` nulo mostra uma semana vazia.
func refresh(data: PlayerData) -> void:
	_data = data
	_apply()


## Encaixa a página esquerda e a direita (coordenadas do pai) e mede a fonte e as alturas.
func layout(left_rect: Rect2, right_rect: Rect2) -> void:
	_left_rect = left_rect
	_right_rect = right_rect
	_apply()


## "Semana N · dia D do mês M".
func header_text() -> String:
	return _header.text


## O texto da célula (dia da semana 0 a 6, período 0 a 2): disciplina, estado e marcas.
func cell_text(weekday: int, period: int) -> String:
	return _cell_label(weekday, period).text if _valid_cell(weekday, period) else ""


## O retângulo da célula, em coordenadas do pai da página.
func cell_rect(weekday: int, period: int) -> Rect2:
	if not _valid_cell(weekday, period):
		return Rect2()
	var panel: Panel = _cell_panels[weekday][period]
	return Rect2(_left.position + panel.position, panel.size)


## A cor de fundo da célula: `#f7d98a` com aula, transparente sem.
func cell_fill_color(weekday: int, period: int) -> Color:
	if not _valid_cell(weekday, period):
		return Color(0, 0, 0, 0)
	return (_cell_styles[weekday][period] as StyleBoxFlat).bg_color


## O contorno de hoje (a coluna do dia, com o cabeçalho), em coordenadas do pai.
func today_outline_rect() -> Rect2:
	return Rect2(_left.position + _today_outline.position, _today_outline.size)


func today_outline_color() -> Color:
	return _today_style.border_color


## O dia da semana de hoje (0 = Seg); -1 enquanto não houve refresh.
func today_weekday() -> int:
	return _today_weekday


func quota_text() -> String:
	return _quota.text


func warnings_line() -> String:
	return _warnings.text


## "Punição: faltam N dias"; vazio fora da punição.
func detention_line() -> String:
	return _detention.text


## Os dias que faltam para a região fechar, ou que ela fechou; vazio antes da janela.
func region_line() -> String:
	return _region.text


## O saldo de pontos de Provação (Story 7.2); vazio antes da primeira maestria.
func trial_points_line() -> String:
	return _trial_points.text


## As linhas da página direita, de cima para baixo (inclui os títulos das seções).
func right_rows() -> Array[String]:
	return _row_texts.duplicate()


## O tamanho da fonte das células (o menor entre o da altura e o da largura), para os testes.
func cell_font_size() -> int:
	return _cell_font_size


## O retângulo realmente ocupado pelo conteúdo de cada página (dentro do dado em `layout`).
func left_content_rect() -> Rect2:
	return _left_content


func right_content_rect() -> Rect2:
	return _right_content


## O nome curto da disciplina (3 letras, `LESSON.<ID>.SHORT`); sem chave, as 3 primeiras
## letras do nome inteiro.
static func short_name(lesson_id: StringName) -> String:
	var key := "LESSON.%s.SHORT" % String(lesson_id).to_upper()
	var text := TranslationServer.translate(key)
	if text != key:
		return text
	return _full_name(lesson_id).substr(0, 3)


# --- Interno ---

static func _full_name(lesson_id: StringName) -> String:
	if ContentDB.has_lesson(lesson_id):
		return TranslationServer.translate(ContentDB.lesson(lesson_id).name_key)
	return String(lesson_id)


func _make_holder(holder_name: String) -> Control:
	var holder := Control.new()
	holder.name = holder_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	return holder


func _make_label(color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


func _valid_cell(weekday: int, period: int) -> bool:
	return weekday >= 0 and weekday < CalendarRules.DAYS_PER_WEEK and period >= 0 and period < CalendarRules.PERIOD_COUNT


func _cell_label(weekday: int, period: int) -> Label:
	return _cell_labels[weekday][period]


func _calendar() -> CalendarState:
	if _data != null and _data.calendar != null:
		return _data.calendar
	return CalendarState.new()


## Aula, evento e beats da semana do calendário, em textos prontos.
func _apply() -> void:
	var calendar := _calendar()
	var week := CalendarRules.week_of(calendar.day)
	var first_day := (week - 1) * CalendarRules.DAYS_PER_WEEK + 1
	_today_weekday = CalendarRules.weekday_of(calendar.day)
	_header.text = TranslationServer.translate("CALENDAR_PAGE.HEADER").format({
		"week": week, "day": CalendarRules.day_of_month(calendar.day), "month": CalendarRules.month_of(calendar.day)})
	for period in CalendarRules.PERIOD_COUNT:
		_period_headers[period].text = TranslationServer.translate("CALENDAR_PAGE.PERIOD_SHORT_%d" % period)

	var beats := _beats_of_week(calendar, first_day)
	var event := calendar.week_event
	var event_here := event != null and CalendarRules.week_of(event.day) == week
	var expiring := _expiring_quests(calendar.day)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		var day := first_day + weekday
		for period in CalendarRules.PERIOD_COUNT:
			var lesson := LessonService.lesson_at(calendar, day, period)
			var line_one := ""
			var marks := ""
			if lesson != null:
				line_one = short_name(lesson.lesson_id) + _state_mark(lesson)
			if day == calendar.day and period == calendar.period:
				marks += MARK_NOW
			if event_here and event.day == day and event.period == period:
				marks += MARK_EVENT
			for beat: StoryBeatData in beats:
				if StoryRules.day_of(beat, calendar) == day and beat.period == period:
					marks += MARK_BEAT
					break
			if period == CalendarState.Period.NOITE and expiring.any(func(item: Array) -> bool: return item[1] == day):
				marks += MARK_QUEST
			var text := line_one
			if not marks.is_empty():
				text += ("\n" if not line_one.is_empty() else "") + marks
			_cell_label(weekday, period).text = text
			(_cell_styles[weekday][period] as StyleBoxFlat).bg_color = COLOR_LESSON if lesson != null else Color(0, 0, 0, 0)

	var marks := CalendarStripScript.quota_marks(calendar)
	_quota.text = TranslationServer.translate("CALENDAR_PAGE.QUOTA").format({
		"done": marks.count(ScheduledLesson.Status.ASSISTIDA), "total": marks.size()})
	_warnings.text = CalendarStripScript.warnings_text(calendar.warnings)
	_warnings.add_theme_color_override("font_color", COLOR_INK)
	var days_left := WarningService.detention_days_left(calendar)
	if days_left <= 0:
		_detention.text = ""
	elif days_left == 1:
		_detention.text = TranslationServer.translate("CALENDAR_PAGE.DETENTION_ONE")
	else:
		_detention.text = TranslationServer.translate("CALENDAR_PAGE.DETENTION").format({"days": days_left})
	_detention.visible = days_left > 0
	_region.text = _region_text(calendar.day)
	_region.visible = not _region.text.is_empty()
	_trial_points.text = TranslationServer.translate("CALENDAR_PAGE.TRIAL_POINTS").format({
		"points": TrialPoints.balance(_data)}) if TrialPoints.has_record(_data) else ""
	_trial_points.visible = not _trial_points.text.is_empty()

	_build_right_rows(calendar, first_day, week, beats, event_here, expiring)
	_place()


## [missão, último dia] do que expira dentro da janela: as ativas e as que o aluno
## ouviu e recusou, pela que acaba primeiro.
func _expiring_quests(today: int) -> Array:
	var found: Array = []
	for quest in ContentDB.quests():
		var entry := Quests.entry_of(quest.id, _data) if _data != null else null
		if entry == null or not ContentDB.has_region(quest.region_id):
			continue
		if entry.state != QuestState.State.ACTIVE and (entry.state != QuestState.State.AVAILABLE or entry.heard == 0):
			continue
		var last := QuestRules.last_day(quest, entry, ContentDB.region(quest.region_id).last_open_day)
		if last >= today and last - today < QUEST_WARNING_DAYS:
			found.append([quest, last])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return found


## A região que fecha primeiro dentro da janela de aviso; sem nenhuma na janela, uma
## que já fechou.
func _region_text(day: int) -> String:
	var closing: RegionMapData = null
	var closed: RegionMapData = null
	for region in ContentDB.regions():
		if not RegionScheduleScript.is_open(region, day):
			closed = region
		elif RegionScheduleScript.warning_due(region, day) > 0 and (closing == null or region.last_open_day < closing.last_open_day):
			closing = region
	if closing != null:
		var left := RegionScheduleScript.days_left(closing, day)
		var key := "CALENDAR_PAGE.REGION_ONE" if left == 1 else "CALENDAR_PAGE.REGION_MANY"
		return TranslationServer.translate(key).format({"region": TranslationServer.translate(closing.name_key), "n": left})
	if closed != null:
		return TranslationServer.translate("CALENDAR_PAGE.REGION_CLOSED").format({"region": TranslationServer.translate(closed.name_key)})
	return ""


## O que o Calendário anota da Provação; vazio antes do beat, com maestria ou
## com a região fechada.
func _trial_note(trial: TrialScript) -> String:
	var key := ""
	var last_week := TrialServiceScript.is_last_week(_data, trial)
	match TrialServiceScript.status(_data, trial):
		TrialServiceScript.Status.WAIT_WEEK:
			key = "CALENDAR_PAGE.TRIAL_NO_MORE" if last_week else "CALENDAR_PAGE.TRIAL_WAIT"
		TrialServiceScript.Status.AVAILABLE:
			if last_week:
				key = "CALENDAR_PAGE.TRIAL_LAST"
			elif TrialServiceScript.last_attempt_day(_data, trial) == 0:
				key = "CALENDAR_PAGE.TRIAL_FIRST"
			else:
				key = "CALENDAR_PAGE.TRIAL_AGAIN"
	if key.is_empty():
		return ""
	return TranslationServer.translate(key).format({"place": TranslationServer.translate(trial.place_key)})


## ✓ assistida, ✗ faltada, nada se pendente; "!" na aula obrigatória da punição.
func _state_mark(lesson: ScheduledLesson) -> String:
	var mark := ""
	match lesson.status:
		ScheduledLesson.Status.ASSISTIDA:
			mark = TranslationServer.translate("CALENDAR_PAGE.MARK_DONE")
		ScheduledLesson.Status.PERDIDA:
			mark = TranslationServer.translate("CALENDAR_PAGE.MARK_MISSED")
	if lesson.mandatory:
		mark += MARK_MANDATORY
	return mark


## Os beats que já dispararam (`fired_beats`) e caem nesta semana; os pendentes e os
## futuros não entram. Ordenados por (dia, período).
func _beats_of_week(calendar: CalendarState, first_day: int) -> Array[StoryBeatData]:
	var found: Array[StoryBeatData] = []
	for id in calendar.fired_beats:
		var beat := StoryDirector.beat_data(id)
		if beat == null:
			continue
		var day := StoryRules.day_of(beat, calendar)
		if day >= first_day and day < first_day + CalendarRules.DAYS_PER_WEEK:
			found.append(beat)
	found.sort_custom(func(a: StoryBeatData, b: StoryBeatData) -> bool:
		var day_a := StoryRules.day_of(a, calendar)
		var day_b := StoryRules.day_of(b, calendar)
		return day_a < day_b or (day_a == day_b and a.period < b.period))
	return found


func _row(day: int, period: int, text: String) -> String:
	return TranslationServer.translate("CALENDAR_PAGE.ROW").format({
		"day": TranslationServer.translate("CALENDAR.WEEKDAY_%d" % CalendarRules.weekday_of(day)),
		"period": TranslationServer.translate("CALENDAR.PERIOD_%d" % period),
		"text": text})


## A lista da direita: cada aula da semana, o evento e os beats já disparados.
func _build_right_rows(calendar: CalendarState, first_day: int, week: int, beats: Array[StoryBeatData], event_here: bool, expiring: Array) -> void:
	_row_texts = []
	## O último dia da região vem no topo: a lista corta o que não cabe, por baixo.
	for region in ContentDB.regions():
		if CalendarRules.week_of(region.last_open_day) == week:
			_row_texts.append(TranslationServer.translate("CALENDAR_PAGE.REGION_LAST_DAY").format({
				"day": TranslationServer.translate("CALENDAR.WEEKDAY_%d" % CalendarRules.weekday_of(region.last_open_day)),
				"region": TranslationServer.translate(region.name_key)}))
	for trial: TrialScript in ContentDB.trials():
		## Uma linha da lista por linha do texto: a página estreita cortaria a frase.
		for line in _trial_note(trial).split("\n", false):
			_row_texts.append(line)
	for item: Array in expiring:
		var left: int = item[1] - calendar.day + 1
		var key := "CALENDAR_PAGE.QUEST_ONE" if left == 1 else "CALENDAR_PAGE.QUEST_MANY"
		_row_texts.append(TranslationServer.translate(key).format({
			"title": TranslationServer.translate((item[0] as QuestData).title_key), "n": left}))
	_row_texts.append(TranslationServer.translate("CALENDAR_PAGE.LESSONS"))
	var lessons: Array[ScheduledLesson] = []
	for lesson in calendar.lessons:
		if CalendarRules.week_of(lesson.day) == week:
			lessons.append(lesson)
	lessons.sort_custom(func(a: ScheduledLesson, b: ScheduledLesson) -> bool:
		return a.day < b.day or (a.day == b.day and a.period < b.period))
	if lessons.is_empty():
		_row_texts.append(TranslationServer.translate("CALENDAR_PAGE.NO_LESSONS"))
	for lesson in lessons:
		var state := _state_mark(lesson)
		var text := _full_name(lesson.lesson_id) + ((" " + state) if not state.is_empty() else "")
		_row_texts.append(_row(lesson.day, lesson.period, text))
	if event_here:
		var event := calendar.week_event
		var title := String(event.event_id)
		if ContentDB.has_school_event(event.event_id):
			title = TranslationServer.translate(ContentDB.school_event(event.event_id).title_key)
		_row_texts.append(TranslationServer.translate("CALENDAR_PAGE.EVENT").format({"title": title}))
	if not beats.is_empty():
		_row_texts.append(TranslationServer.translate("CALENDAR_PAGE.HAPPENED"))
		for beat in beats:
			_row_texts.append(_row(StoryRules.day_of(beat, calendar), beat.period, TranslationServer.translate(beat.title_key)))
	for row in _list_rows:
		_right.remove_child(row)
		row.queue_free()
	_list_rows.clear()
	for text in _row_texts:
		var label := _make_label(COLOR_INK, MAX_FONT_SIZE)
		label.text = text
		_right.add_child(label)
		_list_rows.append(label)
	## Os títulos das seções em ink-soft, as linhas em ink.
	for i in _list_rows.size():
		var heading := _row_texts[i] == TranslationServer.translate("CALENDAR_PAGE.LESSONS") \
				or _row_texts[i] == TranslationServer.translate("CALENDAR_PAGE.HAPPENED")
		_list_rows[i].add_theme_color_override("font_color", COLOR_INK_SOFT if heading else COLOR_INK)


## Mede fontes e alturas pelos retângulos e posiciona tudo.
func _place() -> void:
	_left.position = _left_rect.position
	_left.size = _left_rect.size
	_right.position = _right_rect.position
	_right.size = _right_rect.size
	var w := _left_rect.size.x
	var h := _left_rect.size.y
	var font := _header.get_theme_default_font()
	var line_one_texts: Array[String] = []
	for weekday in CalendarRules.DAYS_PER_WEEK:
		for period in CalendarRules.PERIOD_COUNT:
			line_one_texts.append(String(_cell_label(weekday, period).text).get_slice("\n", 0))
	var summary: Array[Label] = [_quota, _warnings]
	if _detention.visible:
		summary.append(_detention)
	if _region.visible:
		summary.append(_region)
	if _trial_points.visible:
		summary.append(_trial_points)

	var fs := MAX_FONT_SIZE
	var cfs := MAX_FONT_SIZE
	var row_header_w := 0.0
	var col_w := 0.0
	var cell_h := 0.0
	var gap := 4.0
	## Em retângulo muito baixo, depois da fonte mínima, a célula vira uma linha só (as marcas
	## vão para o fim da primeira linha).
	var compact := false
	while true:
		var lh := ceilf(font.get_height(fs))
		## A fonte das células: a maior que cabe a pior linha (um nome curto, ✓ e !) na coluna.
		cfs = fs
		while true:
			row_header_w = 0.0
			for label in _period_headers:
				row_header_w = maxf(row_header_w, font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x)
			row_header_w = ceilf(row_header_w) + 4.0
			col_w = floorf((w - row_header_w) / CalendarRules.DAYS_PER_WEEK)
			var widest := 0.0
			for text in line_one_texts:
				widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x)
			## O "▸+*◆" da segunda linha também tem de caber.
			widest = maxf(widest, font.get_string_size(MARK_NOW + MARK_EVENT + MARK_BEAT + MARK_QUEST, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x)
			if widest + 4.0 <= col_w or cfs <= MIN_FONT_SIZE:
				break
			cfs -= 1
		var cell_line := ceilf(font.get_height(cfs))
		cell_h = (1.0 if compact else 2.0) * cell_line + 2.0
		var summary_h := summary.size() * (lh + 1.0)
		var widest_summary := 0.0
		for label in summary:
			widest_summary = maxf(widest_summary, font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		var total := (lh + 2.0) + (lh + 2.0) + 3.0 * cell_h + summary_h + 3.0 * gap
		if total <= h and widest_summary <= w:
			break
		if fs <= MIN_FONT_SIZE:
			if compact:
				break
			compact = true
			continue
		fs -= 1
	_cell_font_size = cfs
	if compact:
		for weekday in CalendarRules.DAYS_PER_WEEK:
			for period in CalendarRules.PERIOD_COUNT:
				var label := _cell_label(weekday, period)
				label.text = label.text.replace("\n", "")
	var lh_final := ceilf(font.get_height(fs))
	## Sobra de altura vira altura de célula, até 1,6 vezes a mínima.
	var summary_total := summary.size() * (lh_final + 1.0)
	var fixed := (lh_final + 2.0) + (lh_final + 2.0) + summary_total + 3.0 * gap
	cell_h = clampf(floorf((h - fixed) / 3.0), cell_h, cell_h * 1.6)

	_header.add_theme_font_size_override("font_size", fs)
	_header.position = Vector2.ZERO
	_header.size = Vector2(w, lh_final + 2.0)
	var grid_y := lh_final + 2.0 + gap
	for weekday in CalendarRules.DAYS_PER_WEEK:
		var label := _day_headers[weekday]
		label.add_theme_font_size_override("font_size", cfs)
		label.position = Vector2(row_header_w + weekday * col_w, grid_y)
		label.size = Vector2(col_w, lh_final + 2.0)
	var cells_y := grid_y + lh_final + 2.0
	for period in CalendarRules.PERIOD_COUNT:
		var label := _period_headers[period]
		label.add_theme_font_size_override("font_size", cfs)
		label.position = Vector2(0.0, cells_y + period * cell_h)
		label.size = Vector2(row_header_w, cell_h)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		for period in CalendarRules.PERIOD_COUNT:
			var panel: Panel = _cell_panels[weekday][period]
			panel.position = Vector2(row_header_w + weekday * col_w, cells_y + period * cell_h)
			panel.size = Vector2(col_w, cell_h)
			_cell_label(weekday, period).add_theme_font_size_override("font_size", cfs)
	var today := clampi(_today_weekday, 0, CalendarRules.DAYS_PER_WEEK - 1)
	_today_outline.position = Vector2(row_header_w + today * col_w, grid_y)
	_today_outline.size = Vector2(col_w, (cells_y - grid_y) + 3.0 * cell_h)
	var summary_y := cells_y + 3.0 * cell_h + 2.0 * gap
	for i in summary.size():
		summary[i].add_theme_font_size_override("font_size", fs)
		summary[i].position = Vector2(0.0, summary_y + i * (lh_final + 1.0))
		summary[i].size = Vector2(w, lh_final + 1.0)
	var left_bottom := summary_y + summary_total
	_left_content = Rect2(_left_rect.position, Vector2(w, left_bottom))

	var list_fs := MAX_FONT_SIZE
	var list_h := _right_rect.size.y
	while list_fs > MIN_LIST_FONT_SIZE and _list_rows.size() * (ceilf(font.get_height(list_fs)) + 1.0) > list_h:
		list_fs -= 1
	var row_h := ceilf(font.get_height(list_fs)) + 1.0
	var shown := mini(_list_rows.size(), maxi(int(floorf(list_h / row_h)), 0))
	for i in _list_rows.size():
		var label := _list_rows[i]
		label.add_theme_font_size_override("font_size", list_fs)
		label.position = Vector2(0.0, i * row_h)
		label.size = Vector2(_right_rect.size.x, row_h)
		label.visible = i < shown
	_right_content = Rect2(_right_rect.position, Vector2(_right_rect.size.x, shown * row_h))
