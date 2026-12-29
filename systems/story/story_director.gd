extends Node
## Autoload StoryDirector (Story 4.4): agenda os beats da história. Escuta o
## `period_changed`; o beat devido entra SEMPRE na fila `pending_beats` (na escola
## ou fora dela) e emite `beat_pending`: só passa para `fired_beats` quando o
## jogador o vê e fecha (`mark_seen`), então o beat não se perde por troca de cena,
## save ou load. O hub pega o próximo da fila com `next_pending` e o apresenta.
## Sem estado próprio (D3): tudo mora no CalendarState do jogador. Só emite
## sinais: quem apresenta a cena é o hub (`systems/` não importa `scenes/`). Sem
## class_name porque o nome do autoload já é `StoryDirector`.

## Gancho só de teste: null = os beats do ContentDB; um Array[StoryBeatData], mesmo
## vazio, substitui o conteúdo (vazio = zero beats). É um desvio consciente do D3
## (autoload sem estado): não é estado do jogo nem vai para o save, só a escolha da
## fonte, para os testes montarem os beats em código sem depender do conteúdo real.
var beats_override: Variant = null


func _ready() -> void:
	if not GameEvents.period_changed.is_connected(_on_game_events_period_changed):
		GameEvents.period_changed.connect(_on_game_events_period_changed)


## Os beats em vigor: o override dos testes ou o conteúdo do ContentDB.
func _beats() -> Array[StoryBeatData]:
	if beats_override != null:
		var overridden: Array[StoryBeatData] = beats_override
		return overridden
	return ContentDB.story_beats()


## Dado do beat pelo id, na mesma fonte de `_beats()` (o hub apresenta com ele,
## e o override dos testes não está no ContentDB). Null se não existir.
func beat_data(id: StringName) -> StoryBeatData:
	for beat in _beats():
		if beat.id == id:
			return beat
	return null


## Põe na fila os beats devidos no (dia, período) novo. Usa o GameState.player,
## mas o sinal pode vir de outro PlayerData que fez o tempo andar: se o calendário
## do jogador não está no (dia, período) recebido, o sinal não é dele e é ignorado.
func _on_game_events_period_changed(day: int, period: int) -> void:
	var data := GameState.player
	if data == null or data.calendar == null:
		return
	if data.calendar.day != day or data.calendar.period != period:
		return
	for beat in StoryRules.due_beats(_beats(), data.calendar, day, period):
		if not StoryRules.condition_met(beat, data):
			continue
		StoryRules.mark_pending(data.calendar, beat.id)
		if beat.id == EggTheft.BEAT:
			## Story 10.4: o ovo some junto com o aviso, antes de qualquer tela.
			EggTheft.apply(data)
		Log.info("story", "Beat %s pendente (dia %d, %s)" % [beat.id, day, Calendar.period_name(data)])
		GameEvents.beat_pending.emit(beat.id)


## O próximo beat a mostrar: o primeiro da fila que tem dado. Id sem dado (conteúdo
## que saiu) sai da fila com aviso e o laço segue. Null se a fila esvaziar. Não
## remove o beat válido: ele só sai da fila no `mark_seen`.
func next_pending(data: PlayerData = null) -> StoryBeatData:
	if data == null:
		data = GameState.player
	if data == null or data.calendar == null:
		return null
	while not data.calendar.pending_beats.is_empty():
		var id: StringName = data.calendar.pending_beats[0]
		var beat := beat_data(id)
		if beat != null and StoryRules.condition_met(beat, data):
			return beat
		Log.warn("story", "Beat %s pendente sem dado ou sem motivo: sai da fila" % id)
		data.calendar.pending_beats.pop_front()
	return null


## O jogador viu o beat e fechou o diálogo: passa de pendente para visto e emite
## `beat_triggered`. Ignora id que não está na fila (já visto, ou nunca pendente).
func mark_seen(data: PlayerData, beat_id: StringName) -> void:
	if data == null or data.calendar == null or not data.calendar.pending_beats.has(beat_id):
		return
	StoryRules.mark_fired(data.calendar, beat_id)
	Log.info("story", "Beat %s disparado (dia %d, %s)" % [beat_id, Calendar.day(data), Calendar.period_name(data)])
	GameEvents.beat_triggered.emit(beat_id)


## Uma cena sem data (o começo do jogo, o nascimento) foi vista ou pulada.
func mark_scene_seen(data: PlayerData, scene_id: StringName) -> void:
	if data == null or data.calendar == null or data.calendar.fired_beats.has(scene_id):
		return
	StoryRules.mark_fired(data.calendar, scene_id)
	Log.info("story", "Cena %s vista (dia %d, %s)" % [scene_id, Calendar.day(data), Calendar.period_name(data)])
	GameEvents.beat_triggered.emit(scene_id)


## Resultado da luta de um beat: perdida e com `retry_next_day`, o beat volta no
## dia seguinte ao do beat (e não ao de hoje: o desmaio já pode ter avançado o
## dia), no mesmo período. Só age em beat já visto (`fired_beats`). Ganha, ou sem
## retry, nada muda.
func resolve_beat(data: PlayerData, beat_id: StringName, won: bool) -> void:
	if won or data == null or data.calendar == null or not data.calendar.fired_beats.has(beat_id):
		return
	var beat := beat_data(beat_id)
	if beat != null and beat.retry_next_day:
		var retry_day := maxi(StoryRules.day_of(beat, data.calendar) + 1, data.calendar.day)
		StoryRules.reschedule(data.calendar, beat, retry_day)
		Log.info("story", "Beat %s reagendado para o dia %d" % [beat_id, retry_day])


## Períodos bloqueados por beats ainda não vistos (para a grade de aulas). Usa
## `_beats()`, então o override dos testes vale. Sem jogador, nada bloqueado.
func blocked_slots(data: PlayerData) -> Dictionary:
	if data == null or data.calendar == null:
		return {}
	return StoryRules.blocked_slots(_beats(), data.calendar)

