extends Node
## Autoload Quests (Story 6.4): as missões de NPC. Sem estado próprio (D3): tudo
## opera em PlayerData.quests (id -> QuestState). `data` omitido (null) usa o
## GameState.player; sem jogador nenhum, não faz nada. Sem class_name porque o
## nome do autoload já é `Quests`. A apresentação é do QuestFlow.
## Transição inválida não faz nada; concluída, falhada e expirada são finais.
## O progresso vem de quem já conhece o fato (a região avisa a luta, o ninho, a
## célula pisada e a conversa): nada é consultado por quadro, e nada conta antes
## de aceitar.

enum Interaction { NONE, OFFER, REMIND, READY }

const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")


func _ready() -> void:
	GameEvents.day_advanced.connect(_on_game_events_day_advanced)
	GameEvents.region_closed.connect(_on_game_events_region_closed)


# --- Consultas ---

func entry_of(id: StringName, data: PlayerData = null) -> QuestState:
	data = _resolve(data)
	if data == null:
		return null
	return data.quests.get(id) as QuestState


## Sem entrada, a missão está disponível.
func state_of(id: StringName, data: PlayerData = null) -> QuestState.State:
	var entry := entry_of(id, data)
	return entry.state if entry != null else QuestState.State.AVAILABLE


## Disponível, no dia dela em diante, com os pré-requisitos cumpridos e a região aberta.
func can_offer(quest: QuestData, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if quest == null or data == null or data.calendar == null or data.calendar.day < quest.offer_from_day:
		return false
	if state_of(quest.id, data) != QuestState.State.AVAILABLE or not QuestRules.requirements_met(quest, data.quests):
		return false
	return ContentDB.has_region(quest.region_id) \
			and RegionScheduleScript.is_open(ContentDB.region(quest.region_id), data.calendar.day)


## A missão ativa de quem dá; null se nenhuma. Cada um tem no máximo uma.
func active_of(giver_id: StringName, data: PlayerData = null) -> QuestData:
	for quest in ContentDB.quests():
		if quest.giver_id == giver_id and state_of(quest.id, data) == QuestState.State.ACTIVE:
			return quest
	return null


## O que quem dá tem para o aluno: {"kind": Interaction, "quest": QuestData}.
## Com uma missão ativa dele, só ela (lembrete ou entrega); sem, uma oferta.
func interaction(giver_id: StringName, data: PlayerData = null) -> Dictionary:
	data = _resolve(data)
	var none := {"kind": Interaction.NONE, "quest": null}
	if data == null:
		return none
	var active := active_of(giver_id, data)
	if active != null:
		var ready := QuestRules.is_ready(active, entry_of(active.id, data), have_of(active, data))
		return {"kind": Interaction.READY if ready else Interaction.REMIND, "quest": active}
	var found: Array[QuestData] = []
	for quest in ContentDB.quests():
		if quest.giver_id == giver_id and can_offer(quest, data):
			found.append(quest)
	var offer := QuestRules.pick_offer(found, data.quests)
	return none if offer == null else {"kind": Interaction.OFFER, "quest": offer}


## Quantos do item pedido há na bolsa (0 fora da entrega).
func have_of(quest: QuestData, data: PlayerData = null) -> int:
	data = _resolve(data)
	if quest == null or data == null or data.inventory == null or quest.kind != QuestData.Kind.DELIVER \
			or not ContentDB.has_item(quest.item_id):
		return 0
	return data.inventory.count_of(ContentDB.item(quest.item_id))


func progress_of(quest: QuestData, data: PlayerData = null) -> int:
	return QuestRules.progress_of(quest, entry_of(quest.id, data), have_of(quest, data))


## A marca no mapa: OFFER (missão nova), READY (dá para entregar) ou NONE.
func mark_for(giver_id: StringName, data: PlayerData = null) -> Interaction:
	var kind: Interaction = interaction(giver_id, data)["kind"]
	return Interaction.NONE if kind == Interaction.REMIND else kind


## A escolta em andamento na região; null se nenhuma.
func escort_of(region_id: StringName, data: PlayerData = null) -> QuestData:
	for quest in ContentDB.quests():
		if quest.kind == QuestData.Kind.ESCORT and quest.region_id == region_id \
				and state_of(quest.id, data) == QuestState.State.ACTIVE:
			return quest
	return null


# --- Aceitar e concluir ---

## O aluno ouviu a oferta (mesmo que recuse): ela entra no Caderno.
func mark_heard(id: StringName, data: PlayerData = null) -> void:
	data = _resolve(data)
	if data == null or not ContentDB.has_quest(id) or not can_offer(ContentDB.quest(id), data):
		return
	var last := 0
	for other: QuestState in data.quests.values():
		last = maxi(last, other.heard)
	var entry := _ensure_entry(id, data)
	entry.heard = last + 1


func accept(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or not ContentDB.has_quest(id):
		return false
	var quest := ContentDB.quest(id)
	if not can_offer(quest, data) or active_of(quest.giver_id, data) != null:
		return false
	if state_of(id, data) == QuestState.State.AVAILABLE and (entry_of(id, data) == null or entry_of(id, data).heard == 0):
		mark_heard(id, data)
	var entry := _ensure_entry(id, data)
	entry.state = QuestState.State.ACTIVE
	entry.progress = 0
	entry.talked.clear()
	entry.accepted_day = data.calendar.day
	GameEvents.quest_state_changed.emit(id, entry.state)
	return true


## Conclui a missão pronta: cobra os itens (tudo ou nada) e paga. Devolve false
## sem mudar nada. O questionário só conclui pelo `answer_quiz`.
func complete(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or not ContentDB.has_quest(id):
		return false
	var quest := ContentDB.quest(id)
	if quest.kind == QuestData.Kind.QUIZ \
			or not QuestRules.is_ready(quest, entry_of(id, data), have_of(quest, data)):
		return false
	if quest.kind == QuestData.Kind.DELIVER:
		if data.inventory == null:
			return false
		var item := ContentDB.item(quest.item_id)
		for i in quest.needed():
			data.inventory.remove_item(item)
		GameEvents.inventory_changed.emit()
	_reward(quest, data)
	return true


## O resultado do questionário: conclui ou falha.
func answer_quiz(id: StringName, correct: int, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or not ContentDB.has_quest(id):
		return false
	var quest := ContentDB.quest(id)
	if quest.kind != QuestData.Kind.QUIZ or state_of(id, data) != QuestState.State.ACTIVE:
		return false
	if correct >= quest.min_correct:
		_reward(quest, data)
		return true
	fail(id, data)
	return false


## Só missão ativa que pode falhar. Cobra a indenização uma vez.
func fail(id: StringName, data: PlayerData = null) -> bool:
	data = _resolve(data)
	if data == null or not ContentDB.has_quest(id):
		return false
	var quest := ContentDB.quest(id)
	if not quest.can_fail() or state_of(id, data) != QuestState.State.ACTIVE:
		return false
	var entry := entry_of(id, data)
	entry.state = QuestState.State.FAILED
	entry.notice = true
	Economy.charge(quest.indemnity, data)
	GameEvents.quest_state_changed.emit(id, entry.state)
	return true


## A região fechou: ativas e disponíveis dela expiram, sem cobrar. Só as que o
## aluno tinha aceitado viram aviso.
func expire_region(region_id: StringName, data: PlayerData = null) -> void:
	data = _resolve(data)
	if data == null:
		return
	for quest in ContentDB.quests():
		if quest.region_id != region_id:
			continue
		var current := state_of(quest.id, data)
		if current != QuestState.State.AVAILABLE and current != QuestState.State.ACTIVE:
			continue
		var entry := _ensure_entry(quest.id, data)
		entry.state = QuestState.State.EXPIRED
		entry.notice = current == QuestState.State.ACTIVE
		GameEvents.quest_state_changed.emit(quest.id, entry.state)


# --- Fatos do mundo ---

## Criaturas vencidas numa luta selvagem da região.
func report_defeated(region_id: StringName, species_ids: Array[StringName], data: PlayerData = null) -> void:
	for quest in _active_of_kind(region_id, QuestData.Kind.DEFEAT, data):
		var count := species_ids.filter(func(id: StringName) -> bool:
			return quest.species_id == &"" or id == quest.species_id).size()
		_advance(quest, count, data)


## Um ninho da região foi colhido.
func report_nest(region_id: StringName, data: PlayerData = null) -> void:
	for quest in _active_of_kind(region_id, QuestData.Kind.NEST, data):
		_advance(quest, 1, data)


## O aluno entrou numa célula: marca o lugar achado e conclui a escolta que chegou.
func report_cell(region_id: StringName, cell: Vector2i, data: PlayerData = null) -> void:
	for quest in _active_of_kind(region_id, QuestData.Kind.PLACE, data):
		if QuestRules.is_near(cell, quest.cell, quest.radius):
			_advance(quest, 1, data)
	for quest in _active_of_kind(region_id, QuestData.Kind.ESCORT, data):
		if QuestRules.is_near(cell, quest.cell, quest.radius):
			var resolved := _resolve(data)
			entry_of(quest.id, resolved).progress = 1
			## Ninguém está conversando com quem pediu: o aviso vai para a fila.
			_reward(quest, resolved, true)


## O aluno falou com `target_id`: as missões de falar que contaram agora.
func report_talk(target_id: StringName, data: PlayerData = null) -> Array[QuestData]:
	data = _resolve(data)
	var counted: Array[QuestData] = []
	if data == null:
		return counted
	for quest in ContentDB.quests():
		if quest.kind != QuestData.Kind.TALK or not quest.talk_targets.has(target_id) \
				or state_of(quest.id, data) != QuestState.State.ACTIVE:
			continue
		var entry := entry_of(quest.id, data)
		if entry.talked.has(target_id):
			continue
		entry.talked.append(target_id)
		counted.append(quest)
		GameEvents.quest_progressed.emit(quest.id)
	return counted


## O aluno saiu da região (voltando ou desmaiado): a escolta falha.
func report_left(region_id: StringName, data: PlayerData = null) -> void:
	for quest in _active_of_kind(region_id, QuestData.Kind.ESCORT, data):
		fail(quest.id, data)


# --- Avisos e itens guardados ---

## A próxima missão com aviso que o jogador não viu; null se nenhuma.
func next_notice(data: PlayerData = null) -> QuestData:
	data = _resolve(data)
	if data == null:
		return null
	for id: StringName in data.quests:
		if (data.quests[id] as QuestState).notice and ContentDB.has_quest(id):
			return ContentDB.quest(id)
	return null


func clear_notice(id: StringName, data: PlayerData = null) -> void:
	var entry := entry_of(id, data)
	if entry != null:
		entry.notice = false


## Entrega o que couber dos itens guardados de uma missão concluída. Devolve o
## que entrou agora (id -> quantidade).
func deliver_pending(id: StringName, data: PlayerData = null) -> Dictionary:
	data = _resolve(data)
	var given := {}
	var entry := entry_of(id, data)
	if entry == null or data.inventory == null:
		return given
	for item_id: StringName in entry.pending_items.keys():
		if not ContentDB.has_item(item_id):
			continue
		var item := ContentDB.item(item_id)
		var wanted: int = entry.pending_items[item_id]
		var amount := clampi(item.max_stack - data.inventory.count_of(item), 0, wanted)
		if amount <= 0:
			continue
		data.inventory.add_item(item, amount)
		given[item_id] = amount
		if amount >= wanted:
			entry.pending_items.erase(item_id)
		else:
			entry.pending_items[item_id] = wanted - amount
	if not given.is_empty():
		GameEvents.inventory_changed.emit()
	return given


# --- Interno ---

func _reward(quest: QuestData, data: PlayerData, notify: bool = false) -> void:
	var entry := entry_of(quest.id, data)
	entry.state = QuestState.State.COMPLETED
	entry.notice = notify
	Economy.add_coins(quest.reward_coins, data)
	for key in quest.reward_items:
		entry.pending_items[StringName(key)] = int(quest.reward_items[key])
	deliver_pending(quest.id, data)
	## Ovo ganho fora da escola: a regra dos ovos de ninho e de drop.
	if quest.reward_egg != &"":
		var egg := EggFactory.from_species(quest.reward_egg)
		if egg != null:
			egg.story_id = quest.reward_egg_story_id
			Hatchery.ensure_state(data)
			Hatchery.add_egg(data.hatchery, egg)
			GameEvents.egg_found.emit(egg, &"quest")
	GameEvents.quest_state_changed.emit(quest.id, entry.state)


func _advance(quest: QuestData, amount: int, data: PlayerData) -> void:
	var entry := entry_of(quest.id, data)
	if amount <= 0 or entry == null or entry.progress >= quest.needed():
		return
	entry.progress = mini(entry.progress + amount, quest.needed())
	GameEvents.quest_progressed.emit(quest.id)


func _active_of_kind(region_id: StringName, kind: QuestData.Kind, data: PlayerData) -> Array[QuestData]:
	var found: Array[QuestData] = []
	if _resolve(data) == null:
		return found
	for quest in ContentDB.quests():
		if quest.kind == kind and quest.region_id == region_id \
				and state_of(quest.id, data) == QuestState.State.ACTIVE:
			found.append(quest)
	return found


func _ensure_entry(id: StringName, data: PlayerData) -> QuestState:
	var entry := data.quests.get(id) as QuestState
	if entry == null:
		entry = QuestState.new()
		data.quests[id] = entry
	return entry


## O prazo de cada missão é conferido na virada do dia.
func _on_game_events_day_advanced(_day: int) -> void:
	var data := GameState.player
	if data == null or data.calendar == null:
		return
	for quest in ContentDB.quests():
		var entry := entry_of(quest.id, data)
		if entry == null:
			continue
		if entry.state == QuestState.State.ACTIVE and ContentDB.has_region(quest.region_id):
			if QuestRules.is_overdue(quest, entry, data.calendar.day, ContentDB.region(quest.region_id).last_open_day):
				fail(quest.id, data)
		elif entry.state == QuestState.State.COMPLETED and not entry.pending_items.is_empty() \
				and ContentDB.has_region(quest.region_id) \
				and not RegionScheduleScript.is_open(ContentDB.region(quest.region_id), data.calendar.day):
			## Não há mais como voltar lá: o que faltava chega quando couber.
			deliver_pending(quest.id, data)


func _on_game_events_region_closed(region_id: StringName) -> void:
	expire_region(region_id)


func _resolve(data: PlayerData) -> PlayerData:
	return data if data != null else GameState.player
