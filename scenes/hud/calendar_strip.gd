class_name CalendarStrip
extends CanvasLayer
## Faixa do calendário no canto superior direito do overworld (Story 4.2):
## dia, mês e dia da semana, ícone do período, cota (uma bolinha por aula da
## grade: cheia assistida, com X perdida, vazia pendente) e moedas. Montada em
## código; não pega mouse nem foco. Some em
## combate (o main esconde) e atualiza a cada `GameEvents.period_changed`.
## Story 4.4: logo abaixo da faixa, à esquerda das moedas, um ícone de carta com
## "Algo aconteceu na escola" aparece enquanto houver beat pendente E o aluno
## estiver fora da escola (UX-DR21): na escola o hub apresenta a fila, então o
## ícone só avisa do que aconteceu lá enquanto se está fora. `beat_pending` e
## `beat_triggered` o atualizam.
## Story 4.5: as bolinhas da cota seguem a grade do jogador e se atualizam por
## `lesson_attended`, `lesson_missed`, `week_started` e `period_changed`. Uma bolinha
## por dia da semana: a semana de punição tem uma aula obrigatória por dia.
## Story 4.6: logo abaixo das moedas, uma etiqueta "Advertências: N/10", só com N > 0.
## A cor sobe com N (a DESIGN.md: texto claro, vigor, health-low) e, na faixa mais
## alta, o texto ganha " !" (nunca só cor). Segue `warnings_changed`, `detention_started`
## e `detention_ended`.
## Story 4.9: o saldo vem do `Economy` e segue o `coins_changed`.

const ItemIcon := preload("res://common/item_icon.gd")
const T := preload("res://resources/ui/ui_tokens.gd")
const UiTheme := preload("res://resources/ui/ui_theme_builder.gd")

const LAYER := 5
const MARGIN := float(T.SAFE_MARGIN)
const PANEL_SIZE := Vector2(156, 58)
const CUT := 14.0
const QUOTA_DOTS := CalendarRules.DAYS_PER_WEEK
## Bolinhas da cota: raio e passo entre os centros (o desenho e o teste leem daqui).
const QUOTA_DOT_RADIUS := 4.0
const QUOTA_DOT_STEP := 12.0
const COLOR_PANEL := T.NIGHT_900
const COLOR_ACCENT := T.STAR_GOLD
const COLOR_TEXT := T.TEXT_LIGHT
const COLOR_MUTED := T.MUTED
## Contador de advertências: vigor (alerta) e health-low (perigo) da DESIGN.md. O
## vermelho do vilão (serpent-red) não entra aqui.
const COLOR_WARNING_MID := T.VIGOR
const COLOR_WARNING_HIGH := T.HEALTH_LOW
const AccessState := preload("res://common/access_state.gd")
const Loc := preload("res://common/loc.gd")
const COINS_SIZE := Vector2(108, 18)
const WARNINGS_SIZE := Vector2(132, 18)
const PENDING_SIZE := Vector2(172, 18)
## Folga entre o aviso de beat pendente e o fundo das moedas.
const PENDING_GAP := float(T.SPACE_2)
## Os ícones foram desenhados em 44x44 (período) e 26x20 (carta): encolhem juntos.
const ICON_SCALE := 0.55

var _root: Control
var _date_label: Label
var _subtitle_label: Label
var _coins_label: Label
var _icon: Control
var _coins_background: ColorRect
var _pending_background: ColorRect
var _pending_label: Label
var _warnings_background: ColorRect
var _warnings_label: Label
var _period: int = CalendarState.Period.MANHA
var _last_period_text := ""
var _last_date_text := ""
var _quota_dots: Control
var _panel: Control
var _quota_label: Label
## Situação (ScheduledLesson.Status) de cada bolinha, na ordem dos dias.
var _quota_marks: Array[int] = []


func _init() -> void:
	layer = LAYER


## Textos da faixa para um estado de calendário e um saldo de moedas.
static func texts(calendar: CalendarState, coins: int) -> Dictionary:
	var day := calendar.day
	return {
		"date": TranslationServer.translate("CALENDAR.DATE").format({"day": CalendarRules.day_of_month(day)}),
		"subtitle": TranslationServer.translate("CALENDAR.SUBTITLE").format({
			"month": CalendarRules.month_of(day),
			"weekday": TranslationServer.translate("CALENDAR.WEEKDAY_%d" % CalendarRules.weekday_of(day))}),
		"period": TranslationServer.translate("CALENDAR.PERIOD_%d" % calendar.period),
		"coins": TranslationServer.translate("CALENDAR.COINS").format({"coins": coins}),
	}


## Texto do contador de advertências: "Advertências: N/10" e, a partir do limiar
## alto, " !" no fim (o aviso não depende só da cor).
static func warnings_text(count: int) -> String:
	var config := BalanceConfig.current()
	var text := TranslationServer.translate("CALENDAR.WARNINGS").format({"n": count, "limit": config.warnings_limit})
	if count >= config.warnings_notice_high:
		text += " !"
	return text


## Cor do contador: texto claro abaixo do limiar baixo, vigor até o alto, health-low daí em diante.
static func warnings_color(count: int) -> Color:
	var config := BalanceConfig.current()
	if count >= config.warnings_notice_high:
		return AccessState.color(&"health_low")
	if count >= config.warnings_notice_low:
		return AccessState.color(&"vigor")
	return COLOR_TEXT


## Centro da bolinha `index` dentro do Control das bolinhas: é onde ela é desenhada.
static func quota_dot_center(index: int) -> Vector2:
	return Vector2(QUOTA_DOT_RADIUS + 2.0 + index * QUOTA_DOT_STEP, 8.0)


## Situação de cada bolinha pela grade: uma por aula que existe, na ordem de (dia,
## período), até QUOTA_DOTS. Não completa com pendentes: semana com menos aulas
## mostra menos bolinhas. Grade nunca gerada para a semana do calendário, ou vazia,
## não mostra nenhuma.
static func quota_marks(calendar: CalendarState) -> Array[int]:
	var marks: Array[int] = []
	if calendar == null or calendar.schedule_week != CalendarRules.week_of(calendar.day):
		return marks
	var lessons: Array[ScheduledLesson] = []
	lessons.assign(calendar.lessons)
	lessons.sort_custom(func(a: ScheduledLesson, b: ScheduledLesson) -> bool:
		return a.day < b.day or (a.day == b.day and a.period < b.period))
	for lesson in lessons:
		if marks.size() < QUOTA_DOTS:
			marks.append(lesson.status)
	return marks


func _enter_tree() -> void:
	if not GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.connect(_on_game_events_period_changed)
	if not GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.connect(_on_game_events_beat_pending)
	if not GameEvents.beat_triggered.is_connected(_on_game_events_beat_triggered):
		GameEvents.beat_triggered.connect(_on_game_events_beat_triggered)
	if not GameEvents.lesson_attended.is_connected(_on_game_events_lesson_attended):
		GameEvents.lesson_attended.connect(_on_game_events_lesson_attended)
	if not GameEvents.lesson_missed.is_connected(_on_game_events_lesson_missed):
		GameEvents.lesson_missed.connect(_on_game_events_lesson_missed)
	if not GameEvents.week_started.is_connected(_on_game_events_week_started):
		GameEvents.week_started.connect(_on_game_events_week_started)
	if not GameEvents.warnings_changed.is_connected(_on_game_events_warnings_changed):
		GameEvents.warnings_changed.connect(_on_game_events_warnings_changed)
	if not GameEvents.detention_started.is_connected(_on_game_events_detention_started):
		GameEvents.detention_started.connect(_on_game_events_detention_started)
	if not GameEvents.detention_ended.is_connected(_on_game_events_detention_ended):
		GameEvents.detention_ended.connect(_on_game_events_detention_ended)
	if not GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.connect(_on_game_events_coins_changed)


func _ready() -> void:
	Access.changed.connect(_on_access_changed)
	_build_ui()


## A paleta trocou: o contador de advertências muda de cor na hora.
func _on_access_changed(_key: StringName) -> void:
	_refresh_warnings()
	_fit.call_deferred()


## As caixas crescem com o texto (Story 9.9); no tamanho normal ficam como são.
## Tudo encostado na direita.
func _fit() -> void:
	if _panel == null or _warnings_label == null:
		return
	var font := _coins_label.get_theme_font("font")
	var line := ceilf(font.get_height(T.FONT_BODY))
	var text_w := func(label: Label) -> float:
		return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, T.FONT_BODY).x
	var quota_y := 26.0 + line
	var quota_w: float = text_w.call(_quota_label)
	var dots_x := maxf(CUT + 38.0, ceilf(CUT + 6.0 + quota_w + 2.0))
	var height := maxf(PANEL_SIZE.y, quota_y + line + 4.0)
	var width := maxf(PANEL_SIZE.x, ceilf(maxf(dots_x + _quota_dots.size.x, CUT + 40.0 + text_w.call(_subtitle_label))))
	_panel.offset_left = -(MARGIN + width)
	_panel.offset_bottom = MARGIN + height
	_icon.position.x = width - 30.0
	_quota_label.position.y = quota_y
	_quota_dots.position = Vector2(dots_x, quota_y - 1.0 + floorf((line - 14.0) / 2.0))
	var row := maxf(COINS_SIZE.y, line + 2.0)
	_coins_background.size = Vector2(maxf(COINS_SIZE.x, 25.0 + text_w.call(_coins_label) + 4.0), row)
	_coins_background.position = Vector2(width - _coins_background.size.x, height)
	_pending_background.size = Vector2(maxf(PENDING_SIZE.x, 26.0 + text_w.call(_pending_label) + 4.0), row)
	_pending_background.position = Vector2(_coins_background.position.x - PENDING_GAP - _pending_background.size.x, height)
	_warnings_background.size = Vector2(maxf(WARNINGS_SIZE.x, 16.0 + text_w.call(_warnings_label)), row)
	_warnings_background.position = Vector2(width - _warnings_background.size.x, height + row)


func _exit_tree() -> void:
	if GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.disconnect(_on_game_events_period_changed)
	if GameEvents.beat_pending.is_connected(_on_game_events_beat_pending):
		GameEvents.beat_pending.disconnect(_on_game_events_beat_pending)
	if GameEvents.beat_triggered.is_connected(_on_game_events_beat_triggered):
		GameEvents.beat_triggered.disconnect(_on_game_events_beat_triggered)
	if GameEvents.lesson_attended.is_connected(_on_game_events_lesson_attended):
		GameEvents.lesson_attended.disconnect(_on_game_events_lesson_attended)
	if GameEvents.lesson_missed.is_connected(_on_game_events_lesson_missed):
		GameEvents.lesson_missed.disconnect(_on_game_events_lesson_missed)
	if GameEvents.week_started.is_connected(_on_game_events_week_started):
		GameEvents.week_started.disconnect(_on_game_events_week_started)
	if GameEvents.warnings_changed.is_connected(_on_game_events_warnings_changed):
		GameEvents.warnings_changed.disconnect(_on_game_events_warnings_changed)
	if GameEvents.detention_started.is_connected(_on_game_events_detention_started):
		GameEvents.detention_started.disconnect(_on_game_events_detention_started)
	if GameEvents.detention_ended.is_connected(_on_game_events_detention_ended):
		GameEvents.detention_ended.disconnect(_on_game_events_detention_ended)
	if GameEvents.coins_changed.is_connected(_on_game_events_coins_changed):
		GameEvents.coins_changed.disconnect(_on_game_events_coins_changed)


## A troca de idioma refaz a data, o período e as moedas (Story 10.7).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _root != null:
		refresh(GameState.player)


func refresh(data: PlayerData) -> void:
	var calendar := CalendarState.new()
	if data != null and data.calendar != null:
		calendar = data.calendar
	_show(calendar, Economy.coins(data))
	_set_marks(calendar)
	_set_warnings(calendar.warnings)
	if _pending_background != null:
		_pending_background.visible = not calendar.pending_beats.is_empty() and not GameState.at_school()
	_fit()


func _show(calendar: CalendarState, coins: int) -> void:
	var t := texts(calendar, coins)
	_period = calendar.period
	if _date_label != null:
		_date_label.text = t["date"]
		_subtitle_label.text = t["subtitle"]
		_coins_label.text = t["coins"]
		_icon.queue_redraw()
	_last_period_text = t["period"]
	_last_date_text = t["date"]


func _set_marks(calendar: CalendarState) -> void:
	_quota_marks = quota_marks(calendar)
	if _quota_dots != null:
		_quota_dots.queue_redraw()


## Mostra o contador (escondido em 0). Não mexe no texto do dia: o sinal do período
## traz um calendário só com dia e período.
func _set_warnings(count: int) -> void:
	if _warnings_background == null:
		return
	_warnings_background.visible = count > 0
	_warnings_label.text = warnings_text(count)
	_warnings_label.add_theme_color_override("font_color", warnings_color(count))
	_fit()


## O contador vem do jogador quando o sinal não o traz.
func _refresh_warnings() -> void:
	var data := GameState.player
	_set_warnings(data.calendar.warnings if data != null and data.calendar != null else 0)


## As bolinhas vêm sempre do jogador: o sinal do período não traz a grade.
func _refresh_marks() -> void:
	var data := GameState.player
	_set_marks(data.calendar if data != null else null)


## Situação das bolinhas, na ordem da tela (para os testes).
func marks() -> Array[int]:
	return _quota_marks


func date_text() -> String:
	return _last_date_text


func period_text() -> String:
	return _last_period_text


func period_index() -> int:
	return _period


func coins_label() -> Label:
	return _coins_label


func coins_background() -> Control:
	return _coins_background


## O aviso de beat pendente está à mostra (falso antes do `_build_ui`).
func pending_visible() -> bool:
	return _pending_background != null and _pending_background.visible


func pending_background() -> Control:
	return _pending_background


func pending_label() -> Label:
	return _pending_label


## O contador de advertências está à mostra (falso antes do `_build_ui`).
func warnings_visible() -> bool:
	return _warnings_background != null and _warnings_background.visible


func warnings_label() -> Label:
	return _warnings_label


func warnings_background() -> Control:
	return _warnings_background


func quota_dots() -> Control:
	return _quota_dots


## O sinal já traz o dia e o período novos: não relê o GameState.player.
func _on_game_events_period_changed(day: int, period: int) -> void:
	var calendar := CalendarState.new()
	calendar.day = day
	calendar.period = period
	_show(calendar, Economy.coins())
	_refresh_marks()


## O sinal só avisa que mudou: a lista de pendentes é lida do jogador.
func _on_game_events_beat_pending(_beat_id: StringName) -> void:
	refresh(GameState.player)


func _on_game_events_beat_triggered(_beat_id: StringName) -> void:
	refresh(GameState.player)


func _on_game_events_lesson_attended(_lesson_id: StringName) -> void:
	_refresh_marks()


func _on_game_events_lesson_missed(_lesson_id: StringName) -> void:
	_refresh_marks()


func _on_game_events_week_started(_week: int) -> void:
	_refresh_marks()


func _on_game_events_warnings_changed(count: int) -> void:
	_set_warnings(count)


func _on_game_events_detention_started(_until_day: int) -> void:
	_refresh_warnings()


func _on_game_events_detention_ended() -> void:
	_refresh_warnings()


## O sinal traz o saldo; a data e o período não mudam.
func _on_game_events_coins_changed(total: int) -> void:
	if _coins_label != null:
		_coins_label.text = tr("CALENDAR.COINS").format({"coins": total})
		_fit()


func _build_ui() -> void:
	_root = _ignore(Control.new())
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	## Ancorado ao canto superior direito: o layout segue o tamanho do viewport.
	var panel := _ignore(Control.new())
	_panel = panel
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -(MARGIN + PANEL_SIZE.x)
	panel.offset_right = -MARGIN
	panel.offset_top = MARGIN
	panel.offset_bottom = MARGIN + PANEL_SIZE.y
	_root.add_child(panel)

	var shape := _ignore(Control.new())
	shape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shape.draw.connect(_on_panel_draw.bind(shape))
	panel.add_child(shape)

	_date_label = _make_label("", UiTheme.LABEL_TITLE, Vector2(CUT + 6, 1))
	## A data é texto claro, não o dourado dos títulos de tela.
	_date_label.add_theme_color_override("font_color", COLOR_TEXT)
	panel.add_child(_date_label)
	_subtitle_label = _make_label("", UiTheme.LABEL_HINT, Vector2(CUT + 6, 24))
	panel.add_child(_subtitle_label)

	_icon = _ignore(Control.new())
	_icon.position = Vector2(PANEL_SIZE.x - 30, 4)
	_icon.scale = Vector2(ICON_SCALE, ICON_SCALE)
	_icon.size = Vector2(44, 44)
	_icon.draw.connect(_on_icon_draw)
	panel.add_child(_icon)

	var quota := _make_label("", UiTheme.LABEL_HINT, Vector2(CUT + 6, 40))
	Loc.bind(quota, "CALENDAR.QUOTA")
	_quota_label = quota
	quota.add_theme_color_override("font_color", COLOR_TEXT)
	panel.add_child(quota)
	_quota_dots = _ignore(Control.new())
	_quota_dots.position = Vector2(CUT + 38, 39)
	_quota_dots.size = Vector2(QUOTA_DOTS * QUOTA_DOT_STEP + 4.0, 16)
	_quota_dots.draw.connect(_on_quota_draw)
	panel.add_child(_quota_dots)

	## Moedas num fundo próprio, logo abaixo da faixa e alinhado à direita:
	## sem ele o texto some em chão claro.
	_coins_background = ColorRect.new()
	_coins_background.color = COLOR_PANEL
	_ignore(_coins_background)
	_coins_background.position = Vector2(PANEL_SIZE.x - COINS_SIZE.x, PANEL_SIZE.y)
	_coins_background.size = COINS_SIZE
	panel.add_child(_coins_background)
	## O desenho das moedas (Story 9.6) é mais alto que o fundo só nas bordas vazias.
	var coin := ItemIcon.rect(ItemIcon.coins())
	coin.position = Vector2(1, -4)
	coin.size = Vector2(ItemIcon.SIZE, ItemIcon.SIZE)
	_coins_background.add_child(coin)
	_coins_label = _make_label("", UiTheme.LABEL_ACCENT, Vector2(25, 1))
	_coins_background.add_child(_coins_label)

	## Beat pendente: no mesmo nível das moedas, à esquerda delas e sem sobrepor.
	_pending_background = ColorRect.new()
	_pending_background.color = COLOR_PANEL
	_ignore(_pending_background)
	_pending_background.size = PENDING_SIZE
	_pending_background.position = Vector2(
			_coins_background.position.x - PENDING_GAP - PENDING_SIZE.x, PANEL_SIZE.y)
	_pending_background.visible = false
	panel.add_child(_pending_background)
	var letter := _ignore(Control.new())
	letter.position = Vector2(6, 4)
	letter.size = Vector2(14, 10)
	letter.draw.connect(_on_letter_draw.bind(letter))
	_pending_background.add_child(letter)
	_pending_label = _make_label("", UiTheme.LABEL_HINT, Vector2(26, 2))
	Loc.bind(_pending_label, "STORY.PENDING")
	_pending_label.add_theme_color_override("font_color", COLOR_TEXT)
	_pending_background.add_child(_pending_label)

	## Advertências: logo abaixo das moedas, alinhado à direita e com o mesmo fundo.
	_warnings_background = ColorRect.new()
	_warnings_background.color = COLOR_PANEL
	_ignore(_warnings_background)
	_warnings_background.size = WARNINGS_SIZE
	_warnings_background.position = Vector2(PANEL_SIZE.x - WARNINGS_SIZE.x, PANEL_SIZE.y + COINS_SIZE.y)
	_warnings_background.visible = false
	panel.add_child(_warnings_background)
	_warnings_label = _make_label("", &"", Vector2(8, 1))
	_warnings_background.add_child(_warnings_label)
	refresh(GameState.player)


func _on_panel_draw(shape: Control) -> void:
	var s := shape.size
	var points := PackedVector2Array([Vector2(CUT, 0), Vector2(s.x, 0), Vector2(s.x, s.y), Vector2(0, s.y)])
	shape.draw_colored_polygon(points, COLOR_PANEL)
	shape.draw_polyline(PackedVector2Array([points[3], points[0], points[1]]), COLOR_ACCENT, 1.0)


## Carta: retângulo com o "V" do envelope, sem asset.
func _on_letter_draw(letter: Control) -> void:
	var s := letter.size
	letter.draw_rect(Rect2(Vector2.ZERO, s), COLOR_ACCENT, false, 2.0)
	letter.draw_polyline(PackedVector2Array([Vector2(1, 1), Vector2(s.x / 2.0, s.y * 0.6), Vector2(s.x - 1, 1)]), COLOR_ACCENT, 2.0)


## Assistida: cheia. Perdida: aro com X. Pendente: aro vazio.
func _on_quota_draw() -> void:
	for i in mini(QUOTA_DOTS, _quota_marks.size()):
		var center := quota_dot_center(i)
		match _quota_marks[i]:
			ScheduledLesson.Status.ASSISTIDA:
				_quota_dots.draw_circle(center, QUOTA_DOT_RADIUS, COLOR_ACCENT)
			ScheduledLesson.Status.PERDIDA:
				_quota_dots.draw_arc(center, QUOTA_DOT_RADIUS, 0.0, TAU, 20, COLOR_MUTED, 1.0)
				_quota_dots.draw_line(center + Vector2(-2, -2), center + Vector2(2, 2), COLOR_MUTED, 1.0)
				_quota_dots.draw_line(center + Vector2(-2, 2), center + Vector2(2, -2), COLOR_MUTED, 1.0)
			_:
				_quota_dots.draw_arc(center, QUOTA_DOT_RADIUS, 0.0, TAU, 20, COLOR_ACCENT, 1.0)


func _on_icon_draw() -> void:
	var c := Vector2(22, 24)
	match _period:
		CalendarState.Period.MANHA:
			## Sol nascente: meio círculo com raios.
			var pts := PackedVector2Array()
			for i in 17:
				var a := PI + PI * i / 16.0
				pts.append(c + Vector2(cos(a), sin(a)) * 11.0)
			_icon.draw_colored_polygon(pts, COLOR_ACCENT)
			_draw_rays(c, 15.0, 20.0, PI, TAU, 5)
			_icon.draw_line(Vector2(2, 24), Vector2(42, 24), COLOR_ACCENT, 2.0)
		CalendarState.Period.TARDE:
			_icon.draw_circle(c, 10.0, COLOR_ACCENT)
			_draw_rays(c, 14.0, 20.0, 0.0, TAU, 8)
		_:
			## Lua crescente: círculo claro menos um círculo deslocado na cor do painel.
			_icon.draw_circle(c, 12.0, COLOR_ACCENT)
			_icon.draw_circle(c + Vector2(6, -4), 10.0, COLOR_PANEL)


func _draw_rays(center: Vector2, from_r: float, to_r: float, a0: float, a1: float, count: int) -> void:
	for i in count:
		var a := a0 + (a1 - a0) * (i + 0.5) / count
		var dir := Vector2(cos(a), sin(a))
		_icon.draw_line(center + dir * from_r, center + dir * to_r, COLOR_ACCENT, 2.0)


func _make_label(content: String, variation: StringName, pos: Vector2) -> Label:
	var label := Label.new()
	label.text = content
	label.position = pos
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.focus_mode = Control.FOCUS_NONE
	label.theme_type_variation = variation
	return label


func _ignore(control: Control) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.focus_mode = Control.FOCUS_NONE
	return control
