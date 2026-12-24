extends Node
## Autoload Calendar (Story 4.2): serviço do tempo do jogo. Sem estado próprio
## (D3): tudo opera no CalendarState do PlayerData recebido. `data` omitido
## (null) usa o GameState.player; sem jogador nenhum, não faz nada. Sem
## class_name porque o nome do autoload já é `Calendar`.

const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")


## Avança um período (manhã -> tarde -> noite -> manhã do dia seguinte).
## Antes de andar, a aula pendente do período que acaba vira perdida e emite
## lesson_missed (Story 4.5), antes de qualquer outro sinal. A perda já mexeu nas
## advertências (Story 4.6): saem logo depois do lesson_missed o warnings_changed
## (se o contador mudou) e o detention_started (se a punição começou). Ao virar o
## ano letivo, o warnings_changed(0) sai antes dos sinais do dia. Ao virar o mês,
## a mesada é creditada (coins_changed, Story 4.9) e, logo depois, chega a carta dos
## pais do mês que acabou (coins_changed e letter_received, Story 4.10), tudo antes do
## day_advanced. Ordem fixa
## dos sinais do tempo: day_advanced (só se o dia virou, depois de contar os ovos)
## -> region_closed (só na virada em que a região fecha, Story 5.7; os ninhos
## colhidos dela já saíram do nests_taken antes de qualquer sinal do dia)
## -> week_started (só se a semana começou; a grade da semana nova já está
## pronta) -> period_changed (sempre).
func advance_period(data: PlayerData = null) -> void:
	data = _resolve(data)
	if data == null:
		return
	Hatchery.ensure_state(data)
	var missed := LessonService.mark_missed(data.calendar)
	if missed != null:
		Log.info("calendar", "Aula perdida: %s (dia %d, %s)" % [missed.lesson_id, data.calendar.day, period_name(data)])
		## O estado das advertências fica pronto antes de qualquer sinal (Story 4.6).
		var changes := WarningService.on_lesson_missed(data, missed)
		GameEvents.lesson_missed.emit(missed.lesson_id)
		WarningService.announce(data, changes)
	var old_day := data.calendar.day
	var result := CalendarRules.advance_period(data.calendar)
	var new_day := data.calendar.day
	var closing: Array[RegionMapData] = []
	if result["day_changed"]:
		closing = RegionScheduleScript.closing_between(ContentDB.regions(), old_day, new_day)
		## Antes de qualquer sinal: o ninho de uma região fechada não fica contando.
		for region in closing:
			for nest_id: StringName in region.nests:
				data.nests_taken.erase(nest_id)
	if WarningService.reset_school_year(data.calendar, old_day):
		GameEvents.warnings_changed.emit(0)
	if result["week_started"]:
		## Antes de qualquer sinal: quem ouve o week_started já vê a grade nova.
		LessonService.ensure_schedule(data)
	if CalendarRules.month_of(new_day) != CalendarRules.month_of(old_day):
		Economy.pay_allowance(data)
		ParentsMail.on_month_ended(data, CalendarRules.month_of(old_day))
	if result["day_changed"]:
		## A contagem dos ovos mora aqui (e não na cena) para valer sem o main.tscn.
		for egg in Hatchery.on_day_advanced(data.hatchery):
			Log.info("eggs", "Ovo pronto: %s" % egg.species_id)
		GameEvents.day_advanced.emit(new_day)
		for region in closing:
			Log.info("calendar", "Região fechada: %s" % region.id)
			GameEvents.region_closed.emit(region.id)
	if result["week_started"]:
		GameEvents.week_started.emit(CalendarRules.week_of(new_day))
	Log.info("calendar", "Dia %d, %s" % [new_day, period_name(data)])
	GameEvents.period_changed.emit(new_day, data.calendar.period)


## Avança até a manhã do dia seguinte (da manhã são 3 passos, da noite 1) e
## devolve o dia novo; 0 sem jogador. Cada passo emite o seu period_changed,
## para os beats agendados (4.4) não perderem um período pulado.
func advance_to_next_day(data: PlayerData = null) -> int:
	data = _resolve(data)
	if data == null:
		return 0
	Hatchery.ensure_state(data)
	var start_day := data.calendar.day
	while data.calendar.day == start_day:
		advance_period(data)
	return data.calendar.day


func day(data: PlayerData = null) -> int:
	data = _resolve(data)
	if data == null or data.calendar == null:
		return 0
	return data.calendar.day


func period(data: PlayerData = null) -> int:
	data = _resolve(data)
	if data == null or data.calendar == null:
		return CalendarState.Period.MANHA
	return data.calendar.period


func week(data: PlayerData = null) -> int:
	return CalendarRules.week_of(day(data))


func weekday(data: PlayerData = null) -> int:
	return CalendarRules.weekday_of(day(data))


func month(data: PlayerData = null) -> int:
	return CalendarRules.month_of(day(data))


func day_of_month(data: PlayerData = null) -> int:
	return CalendarRules.day_of_month(day(data))


## Nome do período atual, traduzido (CALENDAR.PERIOD_0..2).
func period_name(data: PlayerData = null) -> String:
	return tr("CALENDAR.PERIOD_%d" % period(data))


func _resolve(data: PlayerData) -> PlayerData:
	return data if data != null else GameState.player
