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

const Loc := preload("res://common/loc.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")
const CalendarStripScript := preload("res://scenes/hud/calendar_strip.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const TrialServiceScript := preload("res://systems/trials/trial_service.gd")
const TrialScript := preload("res://resources/trial/trial_data.gd")

## Cores da DESIGN.md (as mesmas do Caderno). A aula é `#f7d98a`; o serpent-red nunca entra.
const COLOR_PAPER := T.PAPER
const COLOR_PAPER_SHADE := T.PAPER_SHADE
const COLOR_INK := T.INK
const COLOR_INK_SOFT := T.INK_SOFT
const COLOR_TODAY := T.STAR_GOLD
const COLOR_LESSON := T.PAPER_LESSON

const MAX_FONT_SIZE := T.FONT_BODY
const SCROLL_ROOM := 10.0
const StickScroll := preload("res://scenes/ui/stick_scroll.gd")
const AccessState := preload("res://common/access_state.gd")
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
## Cada página rola quando o conteúdo (com o texto maior) passa da altura.
var _left_scroll: ScrollContainer
var _right_scroll: ScrollContainer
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
var _missing: Label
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
	_left_scroll = _left.get_parent()
	_right_scroll = _right.get_parent()
	_header = _make_label(&"")
	_header.name = "Header"
	_left.add_child(_header)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		var label := _make_label(UiTheme.LABEL_MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Loc.bind(label, "CALENDAR.WEEKDAY_%d" % weekday)
		_left.add_child(label)
		_day_headers.append(label)
	for period in CalendarRules.PERIOD_COUNT:
		var label := _make_label(UiTheme.LABEL_MUTED)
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
			var label := _make_label(&"")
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
	_quota = _make_label(&"")
	_quota.name = "Quota"
	_warnings = _make_label(&"")
	_warnings.name = "Warnings"
	_detention = _make_label(&"")
	_detention.name = "Detention"
	_region = _make_label(&"")
	_region.name = "Region"
	_trial_points = _make_label(&"")
	_trial_points.name = "TrialPoints"
	_missing = _make_label(&"")
	_missing.name = "Missing"
	for label in [_quota, _warnings, _detention, _region, _trial_points, _missing]:
		_left.add_child(label)


## A página não tem o que focar: Page Up e Page Down rolam o que passou da
## altura (o mouse e o direcional direito já rolam).
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var step := 0
	if event.is_action_pressed(&"ui_page_down", true):
		step = 1
	elif event.is_action_pressed(&"ui_page_up", true):
		step = -1
	if step == 0:
		return
	for scroll in [_left_scroll, _right_scroll]:
		scroll.scroll_vertical += step * int(scroll.size.y / 2.0)
	get_viewport().set_input_as_handled()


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
	return Rect2(_left_scroll.position + panel.position, panel.size)


## A cor de fundo da célula: `#f7d98a` com aula, transparente sem.
func cell_fill_color(weekday: int, period: int) -> Color:
	if not _valid_cell(weekday, period):
		return Color(0, 0, 0, 0)
	return (_cell_styles[weekday][period] as StyleBoxFlat).bg_color


## O contorno de hoje (a coluna do dia, com o cabeçalho), em coordenadas do pai.
func today_outline_rect() -> Rect2:
	return Rect2(_left_scroll.position + _today_outline.position, _today_outline.size)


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


## Por que falta um ovo (Story 10.4); vazio sem roubo ou depois que ele volta.
func missing_line() -> String:
	return _missing.text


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
	var scroll := ScrollContainer.new()
	scroll.name = holder_name + "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	StickScroll.attach(scroll)
	var holder := Control.new()
	holder.name = holder_name
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(holder)
	return holder


## Só o que passa da altura rola (e pega a roda do mouse); o resto deixa o
## mouse passar, como o Caderno todo. A barra usa o respiro da página.
func _fit_scroll(scroll: ScrollContainer, holder: Control, rect: Rect2, content_height: float) -> void:
	var overflow := content_height > rect.size.y
	scroll.position = rect.position
	scroll.size = Vector2(rect.size.x + (SCROLL_ROOM if overflow else 0.0), rect.size.y)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS if overflow else Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(rect.size.x, content_height if overflow else 0.0)


func _make_label(variation: StringName) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = variation
	label.clip_text = true
	return label


## Altura de `text` quebrado em `width`, com o 1 px de folga entre as linhas.
func _wrapped_height(font: Font, text: String, width: float, font_size: int) -> float:
	var lines := roundf(font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, font_size).y
			/ font.get_height(font_size))
	return maxf(lines, 1.0) * (ceilf(font.get_height(font_size)) + 1.0)


func _place_wrapped(label: Label, font_size: int, where: Vector2, extent: Vector2) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	## `clip_text` segue ligado: sem ele a altura mínima é calculada com a largura
	## antiga e o rótulo nasce esticado.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = where
	label.size = extent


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
				line_one = short_name(lesson.lesson_id)
				## ✓, ✗ e ! vão na segunda linha: a coluna só dá para o nome curto.
				marks = _state_mark(lesson)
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
	_warnings.remove_theme_color_override("font_color")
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
	_missing.text = EggTheft.note(_data)
	_missing.visible = not _missing.text.is_empty()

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
		var label := _make_label(&"")
		label.text = text
		_right.add_child(label)
		_list_rows.append(label)
	## Os títulos das seções em ink-soft, as linhas em ink.
	for i in _list_rows.size():
		var heading := _row_texts[i] == TranslationServer.translate("CALENDAR_PAGE.LESSONS") \
				or _row_texts[i] == TranslationServer.translate("CALENDAR_PAGE.HAPPENED")
		_list_rows[i].theme_type_variation = UiTheme.LABEL_MUTED if heading else &""


## Mede fontes e alturas pelos retângulos e posiciona tudo.
func _place() -> void:
	## Com o texto grande a grade fica com a letra alta e estreita: sete colunas
	## não têm como alargar.
	var narrow: Font = AccessState.narrow_font if AccessState.text_size == AccessState.TextSize.LARGE else null
	var grid_labels: Array[Label] = []
	grid_labels.append_array(_day_headers)
	grid_labels.append_array(_period_headers)
	for weekday in CalendarRules.DAYS_PER_WEEK:
		for period in CalendarRules.PERIOD_COUNT:
			grid_labels.append(_cell_label(weekday, period))
	for label in grid_labels:
		if narrow != null:
			label.add_theme_font_override("font", narrow)
		else:
			label.remove_theme_font_override("font")
	var w := _left_rect.size.x
	var h := _left_rect.size.y
	var font := _header.get_theme_default_font()
	var line_one_texts: Array[String] = []
	for weekday in CalendarRules.DAYS_PER_WEEK:
		for period in CalendarRules.PERIOD_COUNT:
			line_one_texts.append(String(_cell_label(weekday, period).text).get_slice("\n", 0))
	var summary: Array[Label] = []
	## O ovo que falta vem primeiro: com o texto grande, o fim da lista só aparece rolando.
	if _missing.visible:
		summary.append(_missing)
	summary.append_array([_quota, _warnings])
	if _detention.visible:
		summary.append(_detention)
	if _region.visible:
		summary.append(_region)
	if _trial_points.visible:
		summary.append(_trial_points)

	## A fonte pixel não encolhe (só é nítida em 11 px): o que não cabe na largura
	## quebra a linha, e a grade perde altura antes de qualquer texto ser cortado.
	var fs := MAX_FONT_SIZE
	var cfs := MAX_FONT_SIZE
	var lh := ceilf(font.get_height(fs))
	var row_header_w := 0.0
	for label in _period_headers:
		row_header_w = maxf(row_header_w, label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x)
	row_header_w = ceilf(row_header_w) + 2.0
	var col_w := floorf((w - row_header_w) / CalendarRules.DAYS_PER_WEEK)
	var gap := 4.0
	var summary_heights: Array[float] = []
	var summary_total := 0.0
	for label in summary:
		summary_heights.append(_wrapped_height(font, label.text, w, fs))
		summary_total += summary_heights.back()
	var header_h := _wrapped_height(font, _header.text, w, fs) + 1.0
	var fixed := header_h + (lh + 2.0) + summary_total + 3.0 * gap
	var cell_h := 2.0 * lh + 2.0
	## Em retângulo muito baixo a célula vira uma linha só (as marcas vão para o
	## fim da primeira linha).
	var compact := fixed + 3.0 * cell_h > h
	if compact:
		cell_h = lh + 2.0
		fixed -= 3.0 * (gap - 1.0)
		gap = 1.0
	_cell_font_size = cfs
	if compact:
		for weekday in CalendarRules.DAYS_PER_WEEK:
			for period in CalendarRules.PERIOD_COUNT:
				var label := _cell_label(weekday, period)
				label.text = label.text.replace("\n", "")
	var lh_final := lh
	## Sobra de altura vira altura de célula, até 1,6 vezes a mínima.
	cell_h = clampf(floorf((h - fixed) / 3.0), cell_h, floorf(cell_h * 1.6))

	_place_wrapped(_header, fs, Vector2.ZERO, Vector2(w, header_h))
	var grid_y := header_h + gap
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
	var line_y := summary_y
	for i in summary.size():
		_place_wrapped(summary[i], fs, Vector2(0.0, line_y), Vector2(w, summary_heights[i]))
		line_y += summary_heights[i]
	var left_bottom := summary_y + summary_total
	_left_content = Rect2(_left_rect.position, Vector2(w, minf(left_bottom, h)))
	_fit_scroll(_left_scroll, _left, _left_rect, left_bottom)

	var list_w := _right_rect.size.x
	var row_y := 0.0
	for label in _list_rows:
		var row_h := _wrapped_height(font, label.text, list_w, fs)
		_place_wrapped(label, fs, Vector2(0.0, row_y), Vector2(list_w, row_h))
		row_y += row_h
	_right_content = Rect2(_right_rect.position, Vector2(list_w, minf(row_y, _right_rect.size.y)))
	_fit_scroll(_right_scroll, _right, _right_rect, row_y)
