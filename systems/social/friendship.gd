extends Node
## Autoload Friendship (Story 6.2): os pontos de amizade. Sem estado próprio
## (D3): tudo opera no FriendshipState do PlayerData recebido. `data` omitido
## (null) usa o GameState.player; sem jogador nenhum, não faz nada. Sem
## class_name porque o nome do autoload já é `Friendship`.
## Story 6.3: a trava no limiar, a missão de grau, a subida de nível e as
## recompensas. A apresentação é do NpcTalkFlow.

const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const RewardScript := preload("res://resources/npc/friendship_reward_data.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")

## Em que pé está a missão de grau: NONE = não há; NEW = ainda não pedida;
## READY = dá para cumprir; WAITING = falta algo; NIGHT = passar tempo só antes
## do toque de recolher; TEAM_DOWN = ninguém em condição de lutar.
enum MissionStatus { NONE, NEW, READY, WAITING, NIGHT, TEAM_DOWN }


## Devolve o estado, criando-o se o save veio sem ele (nulo sem jogador).
func ensure_state(data: PlayerData = null) -> FriendshipState:
	data = _resolve(data)
	if data == null:
		return null
	if data.friendship == null:
		data.friendship = FriendshipState.new()
	return data.friendship


func level_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.level if npc != null else 1


func points_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.points if npc != null else 0


## Quantas conversas com o NPC já foram respondidas (a posição do rodízio).
func turn_of(id: StringName, data: PlayerData = null) -> int:
	var npc := _npc_state(id, data)
	return npc.rotation if npc != null else 0


## A amizade ainda não abriu (Story 6.7): falta ver algum dos beats que o NPC
## pede. Sem calendário, nada foi visto.
func is_closed(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if not ContentDB.has_npc(id):
		return false
	for beat in ContentDB.npc(id).unlock_beats:
		if data == null or data.calendar == null or not data.calendar.fired_beats.has(beat):
			return true
	return false


## A conversa com o NPC ainda vale pontos? Uma por NPC por dia, e no período só
## até o limite da balança (FR48).
func can_earn(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or data.calendar == null:
		return false
	var npc := _npc_state(id, data)
	if is_closed(id, data) or is_locked(id, data):
		return false
	if npc != null and npc.last_talk_day == data.calendar.day:
		return false
	return _talks_now(data) < FriendshipRules.talk_limit(data.calendar.period)


## O aluno respondeu: aplica os pontos (o saldo não passa de 0 para baixo) e
## gasta a conversa. Devolve o valor da tabela, mesmo que o saldo já estivesse em
## 0, para o ícone do retrato descer. Conversa que não vale: 0 e nada muda.
func answer(npc: NpcData, tone: StringName, data: PlayerData = null) -> int:
	data = _resolve(data)
	var tier := FriendshipRules.tier_of(tone)
	if npc == null or tier < 0 or not can_earn(npc.id, data):
		return 0
	var state := ensure_state(data)
	var talks := _talks_now(data)
	var entry := _npc_state(npc.id, data)
	if entry == null:
		entry = NpcFriendshipState.new()
		state.npcs[npc.id] = entry
	var found := FriendshipRules.attitudes(data.student, npc, entry.level)
	var delta := FriendshipRules.points_for(tier, found.x, found.y)
	entry.points = maxi(0, entry.points + delta)
	## Trava no limiar: o que passar se perde.
	var threshold := FriendshipRules.threshold_of(entry.level)
	if threshold > 0:
		entry.points = mini(entry.points, threshold)
	entry.last_talk_day = data.calendar.day
	entry.rotation += 1
	state.period_day = data.calendar.day
	state.period = data.calendar.period
	state.period_talks = talks + 1
	## Sai mesmo com o saldo igual: o balãozinho ouve este sinal.
	GameEvents.friendship_points_changed.emit(npc.id, entry.points)
	return delta


# --- Grau (Story 6.3) ---

## O aluno conheceu o NPC (abriu uma conversa, mesmo o papo): ele entra no
## Caderno.
func meet(id: StringName, data: PlayerData = null) -> void:
	## Amizade trancada: ele não entra no Caderno.
	if is_closed(id, data):
		return
	var state := ensure_state(data)
	if state != null and not state.npcs.has(id):
		state.npcs[id] = NpcFriendshipState.new()


func threshold_of(level: int) -> int:
	return FriendshipRules.threshold_of(level)


## Os pontos chegaram ao limiar: não sobem nem descem até a missão de grau.
func is_locked(id: StringName, data: PlayerData = null) -> bool:
	var npc := _npc_state(id, data)
	if npc == null:
		return false
	var threshold := FriendshipRules.threshold_of(npc.level)
	return threshold > 0 and npc.points >= threshold


## A missão de grau esperando o aluno (saldo travado e missão escrita).
func mission_of(npc: NpcData, data: PlayerData = null) -> MissionScript:
	if npc == null or is_closed(npc.id, data) or not is_locked(npc.id, data):
		return null
	return npc.mission_at(level_of(npc.id, data))


func mission_in_progress(npc: NpcData, data: PlayerData = null) -> bool:
	var mission := mission_of(npc, data)
	return mission != null and _npc_state(npc.id, data).mission_level == mission.level


func start_mission(npc: NpcData, data: PlayerData = null) -> bool:
	var mission := mission_of(npc, data)
	if mission == null or mission_in_progress(npc, data):
		return false
	var entry := _npc_state(npc.id, data)
	entry.mission_level = mission.level
	entry.mission_found = false
	entry.mission_fight_day = 0
	return true


func mission_status(npc: NpcData, data: PlayerData = null) -> MissionStatus:
	data = _resolve(data)
	var mission := mission_of(npc, data)
	if mission == null:
		return MissionStatus.NONE
	if not mission_in_progress(npc, data):
		return MissionStatus.NEW
	var entry := _npc_state(npc.id, data)
	match mission.kind:
		MissionScript.Kind.PRESENTE:
			if not ContentDB.has_item(mission.item_id) or data.inventory == null \
					or data.inventory.count_of(ContentDB.item(mission.item_id)) < mission.amount:
				return MissionStatus.WAITING
		MissionScript.Kind.PEGAR:
			## Região fechada: o objeto não fica preso lá (Story 6.6).
			if not entry.mission_found and is_map_open(mission.map_id, data):
				return MissionStatus.WAITING
		MissionScript.Kind.LUTAR:
			if data.calendar == null or entry.mission_fight_day == data.calendar.day:
				return MissionStatus.WAITING
			if not _can_fight(data):
				return MissionStatus.TEAM_DOWN
		MissionScript.Kind.TEMPO:
			if data.calendar == null:
				return MissionStatus.WAITING
			## De noite o período que passa vira o dia: fica para amanhã.
			if data.calendar.period == CalendarState.Period.NOITE:
				return MissionStatus.NIGHT
	return MissionStatus.READY


## O mapa ainda pode ser visitado? A escola sempre; uma região, até o último dia
## dela. Quem mora numa região fechada não pode mais ser visto, e o objeto de
## missão deixado lá vem com a escola (Story 6.6).
func is_map_open(map_id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	var region := ContentDB.region(map_id) if map_id != NpcData.MAP_SCHOOL else null
	if region == null or data == null or data.calendar == null:
		return true
	return RegionScheduleScript.is_open(region, data.calendar.day)


## O objeto da missão de pegar está esperando no mapa?
func wants_object(npc: NpcData, data: PlayerData = null) -> bool:
	var mission := mission_of(npc, data)
	return mission != null and mission.kind == MissionScript.Kind.PEGAR \
			and mission_in_progress(npc, data) and not _npc_state(npc.id, data).mission_found


func pick_up(npc: NpcData, data: PlayerData = null) -> bool:
	if not wants_object(npc, data):
		return false
	_npc_state(npc.id, data).mission_found = true
	return true


## Gasta a tentativa do dia da luta de grau, antes de a luta começar.
func register_fight(npc: NpcData, data: PlayerData = null) -> bool:
	data = _resolve(data)
	var mission := mission_of(npc, data)
	if mission == null or mission.kind != MissionScript.Kind.LUTAR \
			or mission_status(npc, data) != MissionStatus.READY:
		return false
	_npc_state(npc.id, data).mission_fight_day = data.calendar.day
	return true


## Cumpre a missão: cobra o que ela pede, sobe o nível e aplica as recompensas.
## {} (nada muda) se não dá, ou se já foi cumprida. A luta só conta com
## `fight_won`. Passar tempo gasta 1 período pelo Calendar.
func complete_mission(npc: NpcData, data: PlayerData = null, fight_won: bool = false) -> Dictionary:
	data = _resolve(data)
	var mission := mission_of(npc, data)
	if mission == null or not mission_in_progress(npc, data):
		return {}
	if mission.kind == MissionScript.Kind.LUTAR:
		## A tentativa já foi gasta: o que vale é o resultado.
		if not fight_won:
			return {}
	elif mission_status(npc, data) != MissionStatus.READY:
		return {}
	if mission.kind == MissionScript.Kind.PRESENTE:
		var item := ContentDB.item(mission.item_id)
		## Tudo ou nada: a quantidade já foi conferida no mission_status.
		for i in mission.amount:
			data.inventory.remove_item(item)
		GameEvents.inventory_changed.emit()
	var result := level_up(npc, data)
	if mission.kind == MissionScript.Kind.TEMPO:
		Calendar.advance_period(data)
	return result


## Sobe 1 nível: saldo zerado, missão limpa e recompensas do nível novo.
## Devolve {"level", "items", "skills", "pending"}; {} sem subir.
func level_up(npc: NpcData, data: PlayerData = null) -> Dictionary:
	data = _resolve(data)
	if npc == null or data == null or is_closed(npc.id, data):
		return {}
	meet(npc.id, data)
	var entry := _npc_state(npc.id, data)
	if entry.level >= FriendshipRules.MAX_LEVEL:
		return {}
	entry.level += 1
	entry.points = 0
	entry.mission_level = 0
	entry.mission_found = false
	entry.mission_fight_day = 0
	var reward := npc.reward_at(entry.level)
	if reward != null:
		for key in reward.items:
			var id := StringName(key)
			entry.pending_items[id] = int(entry.pending_items.get(id, 0)) + int(reward.items[key])
		if reward.skill_id != &"" and not entry.pending_skills.has(reward.skill_id):
			entry.pending_skills.append(reward.skill_id)
	var result := deliver_pending(npc, data)
	result["level"] = entry.level
	result["pending"] = {"items": entry.pending_items.duplicate(), "skills": entry.pending_skills.duplicate()}
	GameEvents.friendship_level_changed.emit(npc.id, entry.level)
	GameEvents.friendship_points_changed.emit(npc.id, entry.points)
	return result


## Entrega o que couber das recompensas guardadas. Devolve {"items", "skills"}
## com o que entrou agora. Habilidade já conhecida sai da espera sem aviso.
func deliver_pending(npc: NpcData, data: PlayerData = null) -> Dictionary:
	data = _resolve(data)
	var items := {}
	var skills: Array[StringName] = []
	var entry := _npc_state(npc.id, data) if npc != null else null
	if entry == null or data.inventory == null:
		return {"items": items, "skills": skills}
	for id: StringName in entry.pending_items.keys():
		if not ContentDB.has_item(id):
			continue
		var item := ContentDB.item(id)
		var wanted: int = entry.pending_items[id]
		var given := clampi(item.max_stack - data.inventory.count_of(item), 0, wanted)
		if given <= 0:
			continue
		data.inventory.add_item(item, given)
		items[id] = given
		if given >= wanted:
			entry.pending_items.erase(id)
		else:
			entry.pending_items[id] = wanted - given
	for id in entry.pending_skills.duplicate():
		if data.student == null or not ContentDB.has_student_skill(id):
			continue
		if data.student.known_skills.has(id):
			entry.pending_skills.erase(id)
		elif data.student.learn_skill(id):
			entry.pending_skills.erase(id)
			skills.append(id)
	if not items.is_empty():
		GameEvents.inventory_changed.emit()
	return {"items": items, "skills": skills}


## Algum NPC já liberou o serviço? Vem dos níveis: nada a mais para salvar.
func has_service(service_id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or data.friendship == null:
		return false
	for npc in ContentDB.npcs():
		var entry := _npc_state(npc.id, data)
		if entry == null:
			continue
		for reward in npc.friendship_rewards:
			if reward != null and reward.service_id == service_id and reward.level <= entry.level:
				return true
	return false


func _can_fight(data: PlayerData) -> bool:
	if data.inventory == null:
		return false
	return data.inventory.tamed_creatures.any(func(c: CreatureData) -> bool: return c.is_alive())


## Conversas que valeram no (dia, período) de agora.
func _talks_now(data: PlayerData) -> int:
	var state := ensure_state(data)
	if state.period_day != data.calendar.day or state.period != data.calendar.period:
		return 0
	return state.period_talks


func _npc_state(id: StringName, data: PlayerData) -> NpcFriendshipState:
	var state := ensure_state(data)
	return state.npcs.get(id) as NpcFriendshipState if state != null else null


func _resolve(data: PlayerData) -> PlayerData:
	return data if data != null else GameState.player
