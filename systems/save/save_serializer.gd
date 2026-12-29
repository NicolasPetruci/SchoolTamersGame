class_name SaveSerializer
extends RefCounted
## PlayerData ↔ Dictionary para o save em JSON (Story 4.1, AC 2/3/5).
## Só ids e números da instância: o conteúdo (espécie, item, skill) volta do
## ContentDB no load. Nada de res:// nem de Resource no texto.
## O dicionário de ida só tem String/int/Array/Dictionary, para o JSON voltar
## igual (números do JSON voltam float: o load converte com int()).
## Id que saiu do conteúdo: aviso no Log "save" e o item/criatura/skill fica
## de fora; o load nunca falha por isso. Valor de tipo errado (null, texto,
## objeto) cai no padrão, e as regras da bolsa e da chocadeira valem de novo
## (revisão da 4.1: save editado à mão ou de outra versão).

const ATTRIBUTE_KEYS: Array[String] = ["combate", "magia", "conhecimento", "pericia", "resistencia", "carisma", "fortuna", "sentidos"]
const ENERGY_KEYS: Array[String] = ["mana", "ki", "usos", "runas", "bruxarias", "feiticarias"]
const EquipmentServiceScript := preload("res://systems/progression/equipment_service.gd")
const RegionScheduleScript := preload("res://systems/exploration/region_schedule.gd")
const ITEM_LISTS: Array[String] = ["healing_items", "general_items", "key_items"]


# --- Jogador ---

static func player_to_dict(player: PlayerData) -> Dictionary:
	var d := {
		"player_name": player.player_name,
		"inventory": inventory_to_dict(player.inventory),
		"calendar": {
			"day": player.calendar.day if player.calendar != null else 1,
			"period": player.calendar.period if player.calendar != null else CalendarState.Period.MANHA,
			"last_exploration_day": player.calendar.last_exploration_day if player.calendar != null else 0,
			"fired_beats": _ids_to_strings(player.calendar.fired_beats) if player.calendar != null else [],
			"pending_beats": _ids_to_strings(player.calendar.pending_beats) if player.calendar != null else [],
			"beat_retry_days": _retry_days_to_dict(player.calendar.beat_retry_days) if player.calendar != null else {},
			"schedule_week": player.calendar.schedule_week if player.calendar != null else 0,
			"lessons": _lessons_to_list(player.calendar.lessons) if player.calendar != null else [],
			"seen_disciplines": _ids_to_strings(player.calendar.seen_disciplines) if player.calendar != null else [],
			"week_event": _week_event_to_dict(player.calendar.week_event) if player.calendar != null else {},
			"warnings": player.calendar.warnings if player.calendar != null else 0,
			"warnings_seen": player.calendar.warnings_seen if player.calendar != null else 0,
			"detention_until": player.calendar.detention_until if player.calendar != null else 0,
			"detention_announced": player.calendar.detention_announced if player.calendar != null else false,
			"region_warnings_seen": _region_warnings_to_dict(player.calendar.region_warnings_seen) if player.calendar != null else {},
		},
		"hatchery": hatchery_to_dict(player.hatchery),
		"economy": _economy_to_dict(player.economy),
		"mail": _mail_to_dict(player.mail),
		"documents": _documents_to_dict(player.documents),
		"revealed_areas": _ids_to_strings(player.revealed_areas),
		"nests_taken": _nests_to_dict(player.nests_taken),
		"friendship": _friendship_to_dict(player.friendship),
		"quests": _quests_to_dict(player.quests),
		"trials": _trials_to_dict(player.trials),
		"ranked": RankedRules.to_dict(player.ranked),
	}
	if player.student != null:
		d["student"] = student_to_dict(player.student)
	return d


## Monta o PlayerData com as regras de save antigo da Story 2.x/3.x
## (ensure_resources, estábulo vazio, ensure_state, XP no piso do nível).
static func player_from_dict(d: Dictionary) -> PlayerData:
	var player := PlayerData.new()
	player.player_name = _str(d.get("player_name"))
	player.inventory = inventory_from_dict(_dict(d.get("inventory")))
	if d.get("student") is Dictionary:
		var returned: Array[ItemData] = []
		player.student = student_from_dict(d["student"], returned)
		for item in returned:
			player.inventory.add_item(item)
	var calendar := CalendarState.new()
	calendar.day = maxi(1, _int(_dict(d.get("calendar")).get("day"), 1))
	## Chave opcional com padrão (Story 4.2): save sem `period` ou com valor
	## fora do enum abre na manhã. Por isso não sobe a versão do save.
	var period := _int(_dict(d.get("calendar")).get("period"), CalendarState.Period.MANHA)
	calendar.period = period if period >= 0 and period < CalendarRules.PERIOD_COUNT else CalendarState.Period.MANHA
	## Chave opcional com padrão (Story 4.3): save sem `last_exploration_day`
	## ou negativo lê 0 (nunca explorou). Também não sobe a versão do save.
	calendar.last_exploration_day = maxi(0, _int(_dict(d.get("calendar")).get("last_exploration_day"), 0))
	## Chaves opcionais com padrão vazio (Story 4.4): save sem elas abre sem
	## beat visto nem pendente. Também não sobe a versão do save. Beat em
	## `fired_beats` e em `pending_beats` (save de outra versão ou editado) fica só
	## como visto: senão tocaria de novo.
	calendar.fired_beats = _beat_ids(_dict(d.get("calendar")).get("fired_beats"))
	calendar.pending_beats = _beat_ids(_dict(d.get("calendar")).get("pending_beats"))
	for fired in calendar.fired_beats:
		calendar.pending_beats.erase(fired)
	calendar.beat_retry_days = _retry_days_from(_dict(d.get("calendar")).get("beat_retry_days"))
	## Chaves opcionais com padrão vazio (Story 4.5): save sem elas abre sem grade, e o
	## hub gera a semana ao entrar. Também não sobe a versão do save. Semana maior que
	## a do dia carregado não existe: volta a 0. Aula e evento de outra semana saem.
	calendar.schedule_week = maxi(0, _int(_dict(d.get("calendar")).get("schedule_week"), 0))
	if calendar.schedule_week > CalendarRules.week_of(calendar.day):
		calendar.schedule_week = 0
	var raw_lessons: Variant = _dict(d.get("calendar")).get("lessons")
	var lessons := _lessons_from(_array(raw_lessons))
	for lesson in lessons:
		if CalendarRules.week_of(lesson.day) == calendar.schedule_week:
			## Aula pendente de um (dia, período) que já passou não tem mais como ser
			## assistida: vira perdida, sem sinal (o load não é um período que passou).
			if lesson.status == ScheduledLesson.Status.PENDENTE and _is_before_now(calendar, lesson):
				lesson.status = ScheduledLesson.Status.PERDIDA
			calendar.lessons.append(lesson)
	## Sem lista (chave ausente ou de outro tipo), ou com itens dos quais nada sobrou:
	## a grade não serve. Semana 0 faz o hub gerar de novo. Lista salva vazia é uma
	## semana sem vaga (legítima) e fica.
	var lost_all: bool = raw_lessons is Array and not raw_lessons.is_empty() and calendar.lessons.is_empty()
	if not raw_lessons is Array or lost_all:
		calendar.schedule_week = 0
	calendar.seen_disciplines = _seen_disciplines_from(_dict(d.get("calendar")).get("seen_disciplines"))
	var event := _week_event_from(_dict(d.get("calendar")).get("week_event"))
	if event != null and CalendarRules.week_of(event.day) == calendar.schedule_week:
		calendar.week_event = event
	## Chaves opcionais (Story 4.6): save sem elas abre com 0 advertências e sem punição.
	## Sem punição o contador para em uma a menos que o limite, porque a décima já
	## começa a punição; com ela, trava no limite. Também não sobe a versão do save.
	var raw_calendar := _dict(d.get("calendar"))
	var config := BalanceConfig.current()
	calendar.detention_until = clampi(_int(raw_calendar.get("detention_until"), 0), 0, calendar.day + config.detention_days)
	var warnings_cap := config.warnings_limit if calendar.detention_until > 0 else config.warnings_limit - 1
	calendar.warnings = clampi(_int(raw_calendar.get("warnings"), 0), 0, warnings_cap)
	calendar.warnings_seen = clampi(_int(raw_calendar.get("warnings_seen"), 0), 0, calendar.warnings)
	var announced: Variant = raw_calendar.get("detention_announced")
	calendar.detention_announced = announced is bool and announced and calendar.detention_until > 0
	## Chave opcional (Story 5.7): save sem ela não viu aviso de região. Também não
	## sobe a versão do save.
	calendar.region_warnings_seen = _region_warnings_from(raw_calendar.get("region_warnings_seen"), calendar.day)
	player.calendar = calendar
	## Punição vencida sem criatura recolhida (save editado ou perdido): não há o que
	## escolher, então acaba aqui. Direto nos campos e sem sinal, porque o load não é
	## um evento do jogo.
	if calendar.detention_until > 0 and calendar.day > calendar.detention_until and player.inventory.seized_creatures.is_empty():
		calendar.warnings = 0
		calendar.warnings_seen = 0
		calendar.detention_until = 0
		calendar.detention_announced = false
	## Chave opcional (Story 4.9): save sem ela abre com o saldo inicial. Também não
	## sobe a versão do save.
	player.economy = _economy_from(_dict(d.get("economy")))
	## Chave opcional (Story 4.10): save sem ela abre sem cartas (e sem o bilhete,
	## que é só do jogo novo). Também não sobe a versão do save.
	player.mail = _mail_from(_dict(d.get("mail")))
	## Chave opcional (Story 10.6): save sem ela abre sem documentos achados. Também
	## não sobe a versão do save.
	player.documents = _documents_from(d.get("documents"), calendar.day)
	## Chave opcional (Story 5.1): save sem ela abre sem área revelada. Lixo e
	## repetição saem, como nos beats. Também não sobe a versão do save.
	player.revealed_areas = _beat_ids(d.get("revealed_areas"))
	## Chave opcional (Story 5.3): save sem ela abre com os ninhos cheios. Também
	## não sobe a versão do save.
	player.nests_taken = _nests_from(d.get("nests_taken"), calendar.day)
	## Chave opcional (Story 6.2): save sem ela abre sem amizades. Também não sobe a
	## versão do save.
	player.friendship = _friendship_from(_dict(d.get("friendship")), calendar)
	## Chave opcional (Story 6.4): save sem ela abre sem missões. Também não sobe a
	## versão do save.
	player.quests = _quests_from(_dict(d.get("quests")), calendar)
	## Chave opcional (Story 7.2): save sem ela abre com 0 pontos e nenhuma
	## maestria. Também não sobe a versão do save.
	player.trials = _trials_from(_dict(d.get("trials")), player.calendar.day)
	## Chave opcional (Story 8.2): save sem ela abre em Ferro, 0 e 0. Também não
	## sobe a versão do save.
	player.ranked = RankedRules.from_dict(d.get("ranked"))
	player.hatchery = hatchery_from_dict(_dict(d.get("hatchery")))
	Hatchery.ensure_state(player)
	_mark_old_second_egg(player)
	return player


## Missão da Agatha concluída antes da marca existir (Story 10.2): se o ovo dela
## ainda não chocou, ganha a marca. Já chocado, não dá para saber qual criatura é.
static func _mark_old_second_egg(player: PlayerData) -> void:
	var quest: QuestState = player.quests.get(StoryRules.SECOND_EGG_QUEST)
	if quest == null or quest.state != QuestState.State.COMPLETED \
			or StoryRules.second_egg(player)["state"] != StoryRules.EGG_UNKNOWN:
		return
	var species := ContentDB.quest(StoryRules.SECOND_EGG_QUEST).reward_egg
	for egg in player.hatchery.eggs:
		if egg.species_id == species:
			egg.story_id = StoryRules.SECOND_EGG
			return


static func _region_warnings_to_dict(seen: Dictionary) -> Dictionary:
	var d := {}
	for id: StringName in seen:
		d[String(id)] = int(seen[id])
	return d


## Sai região que não existe, valor que não é um dos avisos e aviso que o dia
## salvo ainda não alcançou (save mexido), para o aviso de verdade não sumir.
static func _region_warnings_from(raw: Variant, today: int) -> Dictionary:
	var seen := {}
	var table := _dict(raw)
	for key in table:
		var id := _id(key)
		var level := _int(table[key], 0)
		if id == &"" or not ContentDB.has_region(id) or not RegionScheduleScript.WARNING_DAYS.has(level):
			continue
		if RegionScheduleScript.days_left(ContentDB.region(id), today) <= level:
			seen[id] = level
	return seen


static func _nests_to_dict(nests: Dictionary) -> Dictionary:
	var d := {}
	for id: StringName in nests:
		d[String(id)] = int(nests[id])
	return d


## Id vazio ou dia inválido (não número, antes do Dia 1 ou no futuro) sai: o
## ninho volta cheio, em vez de ficar preso vazio.
static func _nests_from(raw: Variant, today: int) -> Dictionary:
	var nests := {}
	var table := _dict(raw)
	for key in table:
		var id := _id(key)
		var day := _int(table[key], 0)
		if id != &"" and day >= 1 and day <= today:
			nests[id] = day
	return nests


# --- Documentos de lore ---

static func _documents_to_dict(documents: Dictionary) -> Dictionary:
	var d := {}
	for id: StringName in documents:
		d[String(id)] = int(documents[id])
	return d


## Documento que saiu do conteúdo fica de fora, com aviso. Dia estranho (save
## editado) vira o Dia 1: o achado não se perde.
static func _documents_from(raw: Variant, today: int) -> Dictionary:
	var documents := {}
	var table := _dict(raw)
	for key in table:
		var id := _id(key)
		if id == &"" or not ContentDB.has_lore_document(id):
			Log.warn("save", "Documento '%s' não existe: fica de fora" % id)
			continue
		var day := _int(table[key], 1)
		documents[id] = day if day >= 1 and day <= today else 1
	return documents


# --- Amizades ---

static func _friendship_to_dict(state: FriendshipState) -> Dictionary:
	if state == null:
		state = FriendshipState.new()
	var npcs := {}
	for id: StringName in state.npcs:
		var npc: NpcFriendshipState = state.npcs[id]
		var entry := {"level": npc.level, "points": npc.points, "last_talk_day": npc.last_talk_day, "rotation": npc.rotation}
		## Story 6.3: chaves opcionais, só quando há o que guardar.
		if npc.mission_level > 0:
			entry["mission_level"] = npc.mission_level
			entry["mission_found"] = npc.mission_found
			entry["mission_fight_day"] = npc.mission_fight_day
		if not npc.pending_items.is_empty():
			var items := {}
			for item_id: StringName in npc.pending_items:
				items[String(item_id)] = npc.pending_items[item_id]
			entry["pending_items"] = items
		if not npc.pending_skills.is_empty():
			entry["pending_skills"] = _ids_to_strings(npc.pending_skills)
		npcs[String(id)] = entry
	return {"npcs": npcs, "period_day": state.period_day, "period": state.period, "period_talks": state.period_talks}


## NPC que saiu do conteúdo fica de fora; número negativo, não finito ou de outro
## tipo cai no padrão; dia ou período que ainda não chegou não conta (senão a
## conversa ficaria presa sem valer).
static func _friendship_from(d: Dictionary, calendar: CalendarState) -> FriendshipState:
	var state := FriendshipState.new()
	var npcs := _dict(d.get("npcs"))
	for key in npcs:
		var id := _id(key)
		if not ContentDB.has_npc(id) or not npcs[key] is Dictionary:
			continue
		var raw: Dictionary = npcs[key]
		var npc := NpcFriendshipState.new()
		npc.level = clampi(_int(raw.get("level"), 1), 1, FriendshipRules.MAX_LEVEL)
		npc.points = maxi(0, _int(raw.get("points"), 0))
		var day := _int(raw.get("last_talk_day"), 0)
		npc.last_talk_day = day if day >= 0 and day <= calendar.day else 0
		npc.rotation = maxi(0, _int(raw.get("rotation"), 0))
		var threshold := FriendshipRules.threshold_of(npc.level)
		if threshold > 0:
			npc.points = mini(npc.points, threshold)
		_mission_from(npc, ContentDB.npc(id), raw, calendar)
		state.npcs[id] = npc
	var day := _int(d.get("period_day"), 0)
	var period := _int(d.get("period"), -1)
	if day >= 1 and period >= 0 and period < CalendarRules.PERIOD_COUNT \
			and (day < calendar.day or (day == calendar.day and period <= calendar.period)):
		state.period_day = day
		state.period = period
		state.period_talks = maxi(0, _int(d.get("period_talks"), 0))
	return state


## Missão em andamento e recompensas guardadas. Missão que não existe mais (ou de
## outro nível, ou sem o saldo travado) é esquecida; item ou habilidade que saiu
## do conteúdo também.
static func _mission_from(npc: NpcFriendshipState, data: NpcData, raw: Dictionary, calendar: CalendarState) -> void:
	var threshold := FriendshipRules.threshold_of(npc.level)
	var mission := data.mission_at(npc.level)
	if _int(raw.get("mission_level"), 0) == npc.level and mission != null and threshold > 0 and npc.points >= threshold:
		npc.mission_level = npc.level
		var found: Variant = raw.get("mission_found")
		npc.mission_found = found is bool and found
		var day := _int(raw.get("mission_fight_day"), 0)
		npc.mission_fight_day = day if day >= 0 and day <= calendar.day else 0
	var items := _dict(raw.get("pending_items"))
	for key in items:
		var item_id := _id(key)
		var amount := _int(items[key], 0)
		if amount > 0 and ContentDB.has_item(item_id):
			npc.pending_items[item_id] = amount
	var skills: Variant = raw.get("pending_skills")
	if skills is Array:
		for value: Variant in skills:
			var skill_id := _id(value)
			if ContentDB.has_student_skill(skill_id) and not npc.pending_skills.has(skill_id):
				npc.pending_skills.append(skill_id)


# --- Missões ---

static func _quests_to_dict(quests: Dictionary) -> Dictionary:
	var d := {}
	for id: StringName in quests:
		var entry: QuestState = quests[id]
		var out := {"state": int(entry.state), "progress": entry.progress, "accepted_day": entry.accepted_day, "heard": entry.heard}
		if not entry.talked.is_empty():
			out["talked"] = _ids_to_strings(entry.talked)
		if entry.notice:
			out["notice"] = true
		if not entry.pending_items.is_empty():
			var items := {}
			for item_id: StringName in entry.pending_items:
				items[String(item_id)] = entry.pending_items[item_id]
			out["pending_items"] = items
		d[String(id)] = out
	return d


## Missão que saiu do conteúdo, ou com estado que não existe, fica de fora (volta a
## disponível). Números fora da faixa caem no padrão. Ativa numa região já fechada
## expira; escolta ativa não existe num save (só se salva na escola, e sair da
## região a encerra), então também volta a disponível, sem cobrar.
static func _quests_from(d: Dictionary, calendar: CalendarState) -> Dictionary:
	var quests := {}
	for key in d:
		var id := _id(key)
		if not ContentDB.has_quest(id) or not d[key] is Dictionary:
			continue
		var raw: Dictionary = d[key]
		var quest := ContentDB.quest(id)
		var state := _int(raw.get("state"), -1)
		if not QuestState.State.values().has(state):
			continue
		var entry := QuestState.new()
		entry.state = state
		entry.heard = maxi(0, _int(raw.get("heard"), 0))
		entry.progress = clampi(_int(raw.get("progress"), 0), 0, quest.needed())
		var day := _int(raw.get("accepted_day"), 0)
		entry.accepted_day = day if day >= 0 and day <= calendar.day else calendar.day
		for value: Variant in _array(raw.get("talked")):
			var target := _id(value)
			if quest.talk_targets.has(target) and not entry.talked.has(target):
				entry.talked.append(target)
		var notice: Variant = raw.get("notice")
		entry.notice = notice is bool and notice
		var items := _dict(raw.get("pending_items"))
		for item_key in items:
			var item_id := _id(item_key)
			var amount := _int(items[item_key], 0)
			if amount > 0 and ContentDB.has_item(item_id):
				entry.pending_items[item_id] = amount
		if entry.state == QuestState.State.ACTIVE:
			if ContentDB.has_region(quest.region_id) \
					and not RegionScheduleScript.is_open(ContentDB.region(quest.region_id), calendar.day):
				entry.state = QuestState.State.EXPIRED
				entry.notice = true
			elif quest.kind == QuestData.Kind.ESCORT:
				entry.state = QuestState.State.AVAILABLE
		quests[id] = entry
	return quests


# --- Provações ---

static func _trials_to_dict(state: TrialState) -> Dictionary:
	if state == null:
		state = TrialState.new()
	var attempts := {}
	for id: StringName in state.last_attempt_days:
		attempts[String(id)] = int(state.last_attempt_days[id])
	return {"points": state.points, "mastered": _ids_to_strings(state.mastered), "last_attempts": attempts}


## Pontos negativos ou de outro tipo viram 0; Provação que saiu do conteúdo ou
## repetida sai. `last_attempts` é opcional (Story 7.3): sem a chave, nenhuma
## tentativa; dia que não é número, menor que 1 ou depois de `today` é ignorado.
static func _trials_from(d: Dictionary, today: int) -> TrialState:
	var state := TrialState.new()
	state.points = maxi(0, _int(d.get("points"), 0))
	var known: Array = ContentDB.trials().map(func(trial: Resource) -> StringName: return trial.id)
	for value: Variant in _array(d.get("mastered")):
		var id := _id(value)
		if known.has(id) and not state.mastered.has(id):
			state.mastered.append(id)
	var attempts := _dict(d.get("last_attempts"))
	for key: Variant in attempts:
		var trial_id := _id(key)
		var day := _int(attempts[key], 0)
		if known.has(trial_id) and day >= 1 and day <= today:
			state.last_attempt_days[trial_id] = day
	return state


# --- Criatura ---

static func creature_to_dict(c: CreatureData) -> Dictionary:
	var d := {
		"species_id": String(c.species_id),
		"creature_name": c.creature_name,
		"level": c.level,
		"current_xp": c.current_xp,
		"pending_attribute_points": c.pending_attribute_points,
		"attributes": _attributes_to_dict(c.attributes),
		"vida": _stat_to_dict(c.vida),
		"vigor": _stat_to_dict(c.vigor),
		"energia": {},
		"birth_adornment_id": String(c.birth_adornment_id),
	}
	for key in ENERGY_KEYS:
		d["energia"][key] = _stat_to_dict(c.energia.get(key))
	## Chave opcional (Story 10.2): só na criatura de um ovo da história.
	if c.story_id != &"":
		d["story_id"] = String(c.story_id)
	_equipment_to_dict(d, c.equipment)
	_attacks_to_dict(d, c)
	return d


## Chaves opcionais (Story 7.4), só para quem usou um Pergaminho: os ataques da
## espécie vêm do conteúdo. Não sobe a versão do save.
static func _attacks_to_dict(d: Dictionary, c: CreatureData) -> void:
	var learned: Array = []
	for attack in c.attacks:
		if c.learned_attacks.has(attack.attack_name):
			learned.append({"species": String(c.learned_attacks[attack.attack_name]), "attack": attack.attack_name})
	if not learned.is_empty():
		d["learned_attacks"] = learned
	if not c.forgotten_attacks.is_empty():
		d["forgotten_attacks"] = Array(c.forgotten_attacks)


## A espécie no nível salvo (crescimento e evolução da fábrica) e, por cima,
## os números da instância. Espécie desconhecida → null (com aviso). `returned`
## recebe as peças que têm de voltar para a Bolsa (Story 5.6).
static func creature_from_dict(d: Dictionary, returned: Array[ItemData] = []) -> CreatureData:
	var species_id := _id(d.get("species_id"))
	if not ContentDB.has_species(species_id):
		Log.warn("save", "Espécie '%s' não existe mais: '%s' fica de fora" % [species_id, _str(d.get("creature_name"))])
		## A criatura sai, mas as peças dela não: voltam para a Bolsa.
		_equipment_from(d.get("equipment"), [], returned)
		return null
	## 0 = nível do modelo; acima do teto, o teto.
	var level := clampi(_int(d.get("level"), 0), 0, CreatureData.MAX_LEVEL)
	var c := CreatureFactory.from_species(species_id, level)
	c.creature_name = _str(d.get("creature_name"))
	c.current_xp = maxi(0, _int(d.get("current_xp"), c.current_xp))
	c.pending_attribute_points = maxi(0, _int(d.get("pending_attribute_points"), c.pending_attribute_points))
	if d.get("attributes") is Dictionary:
		_attributes_from_dict(c.attributes, d["attributes"])
	_stat_from_dict(c.vida, d.get("vida"))
	_stat_from_dict(c.vigor, d.get("vigor"))
	var energia := _dict(d.get("energia"))
	for key in ENERGY_KEYS:
		_stat_from_dict(c.energia.get(key), energia.get(key))
	c.birth_adornment_id = _id(d.get("birth_adornment_id"))
	c.story_id = _id(d.get("story_id"))
	_reapply_birth_skill(c)
	c.equipment = _equipment_from(d.get("equipment"), EquipmentServiceScript.slots_of(c), returned)
	ScrollLearning.restore(c, _array(d.get("learned_attacks")), _array(d.get("forgotten_attacks")))
	XpCurve.settle(c)
	return c


## O adorno de skill dá a habilidade especial no nascimento; ela não vai no
## save (é conteúdo), então volta daqui. O de atributo já está nos atributos.
static func _reapply_birth_skill(c: CreatureData) -> void:
	if c.birth_adornment_id == &"":
		return
	if not ContentDB.has_adornment(c.birth_adornment_id):
		Log.warn("save", "Adorno '%s' de '%s' não existe mais: fica sem o efeito" % [c.birth_adornment_id, c.creature_name])
		return
	var adornment := ContentDB.adornment(c.birth_adornment_id)
	if adornment.kind == AdornmentData.Kind.SKILL and adornment.ability != null:
		c.special_ability = adornment.ability.duplicate(true)


# --- Aluno ---

static func student_to_dict(s: StudentData) -> Dictionary:
	var d := {
		"student_name": s.student_name,
		"appearance_index": s.appearance_index,
		"race_id": String(s.race_id),
		"student_class_id": String(s.student_class_id),
		"ambition": int(s.ambition),
		"attributes": _attributes_to_dict(s.attributes),
		"known_skills": _ids_to_strings(s.known_skills),
		"active_skills": _ids_to_strings(s.active_skills),
		"level": s.level,
		"current_xp": s.current_xp,
		"energy_resource_key": s.energy_resource_key,
		"pending_attribute_points": s.pending_attribute_points,
	}
	for key in ["vida", "vigor", "energia"]:
		var stat: Stat = s.get(key)
		if stat != null:
			d[key] = _stat_to_dict(stat)
	_equipment_to_dict(d, s.equipment)
	return d


## Raça/classe desconhecida fica com aviso (o aluno não some); skill
## desconhecida sai do repertório. Sem recursos: os da classe (2.3).
static func student_from_dict(d: Dictionary, returned: Array[ItemData] = []) -> StudentData:
	var s := StudentData.new()
	s.student_name = _str(d.get("student_name"))
	s.appearance_index = clampi(_int(d.get("appearance_index"), 0), 0, StudentData.APPEARANCE_COUNT - 1)
	s.race_id = _id(d.get("race_id"))
	if s.race_id != &"" and not ContentDB.race_ids().has(s.race_id):
		Log.warn("save", "Raça '%s' do aluno não existe mais" % s.race_id)
	s.student_class_id = _id(d.get("student_class_id"))
	if s.student_class_id != &"" and not ContentDB.student_class_ids().has(s.student_class_id):
		Log.warn("save", "Classe '%s' do aluno não existe mais" % s.student_class_id)
	var ambition := _int(d.get("ambition"), StudentData.Ambition.ESTUDANTE_COMUM)
	s.ambition = ambition if StudentData.Ambition.values().has(ambition) else StudentData.Ambition.ESTUDANTE_COMUM
	if d.get("attributes") is Dictionary:
		_attributes_from_dict(s.attributes, d["attributes"])
	s.known_skills = _known_skills(d.get("known_skills"))
	if s.known_skills.size() > StudentData.MAX_KNOWN_SKILLS:
		Log.warn("save", "Aluno com %d skills: ficam as %d primeiras" % [s.known_skills.size(), StudentData.MAX_KNOWN_SKILLS])
		s.known_skills = s.known_skills.slice(0, StudentData.MAX_KNOWN_SKILLS)
	var actives: Array[StringName] = []
	for id in _known_skills(d.get("active_skills"), false):
		if s.known_skills.has(id) and actives.size() < StudentData.ACTIVE_SKILL_SLOTS:
			actives.append(id)
	s.active_skills = actives
	## Nível acima do teto da balança vira o teto (Story 4.5). O XP sobe ao piso do
	## nível (save sem `current_xp` ou abaixo dele) e, no nível máximo, não passa do
	## piso dele, como o add_xp.
	var config := BalanceConfig.current()
	s.level = clampi(_int(d.get("level"), 1), 1, config.student_max_level)
	s.current_xp = maxi(0, _int(d.get("current_xp"), 0))
	StudentProgression.floor_xp(s, config)
	if s.level >= config.student_max_level:
		s.current_xp = mini(s.current_xp, StudentProgression.xp_for_level(config.student_max_level, config))
	s.energy_resource_key = _str(d.get("energy_resource_key"))
	s.pending_attribute_points = maxi(0, _int(d.get("pending_attribute_points"), 0))
	for key in ["vida", "vigor", "energia"]:
		if d.get(key) is Dictionary:
			var stat := Stat.new()
			_stat_from_dict(stat, d[key])
			s.set(key, stat)
	StudentProgression.ensure_resources(s)
	s.equipment = _equipment_from(d.get("equipment"), EquipmentServiceScript.slots_of(s), returned)
	return s


static func _known_skills(raw: Variant, warn := true) -> Array[StringName]:
	var ids: Array[StringName] = []
	if not raw is Array:
		return ids
	for value in raw:
		var id := _id(value)
		if not ContentDB.has_student_skill(id):
			if warn:
				Log.warn("save", "Skill '%s' não existe mais: sai do repertório" % id)
			continue
		if not ids.has(id):
			ids.append(id)
	return ids


# --- Equipamento (Story 5.6) ---

## Chave opcional `equipment`: sem peça nenhuma, nem entra no dicionário. Não
## sobe a versão do save.
static func _equipment_to_dict(d: Dictionary, equipment: Dictionary) -> void:
	if equipment.is_empty():
		return
	var out := {}
	for slot: StringName in equipment:
		out[String(slot)] = String(equipment[slot])
	d["equipment"] = out


## Só fica vestido o que cabe num espaço de `slots`. Lixo e id que saiu do
## conteúdo somem com aviso; item que existe mas não cabe (ou está num espaço
## que não há) vai para `returned`, porque nada pode se perder.
static func _equipment_from(raw: Variant, slots: Array[StringName], returned: Array[ItemData]) -> Dictionary:
	var equipment := {}
	if raw == null:
		return equipment
	if not raw is Dictionary:
		Log.warn("save", "Equipamento ilegível no save: fica sem peças")
		return equipment
	for key in raw:
		var slot := _id(key)
		var id := _id(raw[key])
		if not ContentDB.has_item(id):
			Log.warn("save", "Peça '%s' do espaço '%s' não existe mais: sai do equipamento" % [id, slot])
			continue
		var item := ContentDB.item(id)
		if slots.has(slot) and EquipmentServiceScript.fits(item, EquipmentServiceScript.wearer_of_slots(slots), slot):
			equipment[slot] = id
		else:
			Log.warn("save", "Peça '%s' não cabe no espaço '%s': volta para a bolsa" % [id, slot])
			returned.append(item)
	return equipment


# --- Bolsa ---

static func inventory_to_dict(inv: InventoryData) -> Dictionary:
	var d := {
		"tamed_creatures": inv.tamed_creatures.map(creature_to_dict),
		"stable_creatures": inv.stable_creatures.map(creature_to_dict),
		"seized_creatures": inv.seized_creatures.map(creature_to_dict),
	}
	for list_name in ITEM_LISTS:
		var stacks: Array = []
		for stack: ItemStackData in inv.get(list_name):
			if stack.item == null or stack.item.id == &"":
				Log.warn("save", "Item sem id na bolsa: não vai para o save")
				continue
			stacks.append({"id": String(stack.item.id), "quantity": stack.quantity})
		d[list_name] = stacks
	return d


## As listas voltam na ordem. Time acima do limite: as de sobra vão para o
## fim do estábulo. O item volta pelo ContentDB e entra pelo add_item, que
## escolhe a aba pelo tipo e junta pilhas repetidas; quantidade < 1 sai.
static func inventory_from_dict(d: Dictionary) -> InventoryData:
	var inv := InventoryData.new()
	var overflow: Array[CreatureData] = []
	var returned: Array[ItemData] = []
	for raw in _array(d.get("tamed_creatures")):
		var c := creature_from_dict(raw, returned) if raw is Dictionary else null
		if c == null:
			continue
		if not inv.add_creature(c):
			overflow.append(c)
	for raw in _array(d.get("stable_creatures")):
		var c := creature_from_dict(raw, returned) if raw is Dictionary else null
		if c != null:
			inv.stable_creatures.append(c)
	## Confiscadas (Story 4.6): mesma leitura do estábulo; save antigo abre sem nenhuma.
	for raw in _array(d.get("seized_creatures")):
		var seized := creature_from_dict(raw, returned) if raw is Dictionary else null
		if seized != null:
			inv.seized_creatures.append(seized)
	if not overflow.is_empty():
		Log.warn("save", "Time com mais de %d: %d criatura(s) foram para o estábulo" % [InventoryData.MAX_TAMED_CREATURES, overflow.size()])
		inv.stable_creatures.append_array(overflow)
	for list_name in ITEM_LISTS:
		for raw in _array(d.get(list_name)):
			if not raw is Dictionary:
				continue
			var id := _id(raw.get("id"))
			if not ContentDB.has_item(id):
				Log.warn("save", "Item '%s' não existe mais: sai da bolsa" % id)
				continue
			var quantity := _int(raw.get("quantity"), 1)
			if quantity < 1:
				Log.warn("save", "Pilha de '%s' com quantidade %d: sai da bolsa" % [id, quantity])
				continue
			inv.add_item(ContentDB.item(id), quantity)
	## Depois das pilhas salvas, para a peça devolvida juntar na pilha dela.
	for item in returned:
		inv.add_item(item)
	return inv


# --- Chocadeira ---

static func hatchery_to_dict(h: HatcheryState) -> Dictionary:
	if h == null:
		return {"eggs": [], "rented_incubators": []}
	var eggs: Array = []
	for egg in h.eggs:
		eggs.append(_egg_to_dict(egg))
	var d := {"eggs": eggs, "rented_incubators": Array(h.rented_incubators)}
	## Chave opcional (Story 10.4): só existe depois do arrombamento.
	if h.theft != &"":
		d["theft"] = {"kind": String(h.theft), "species": String(h.theft_species), "returned": h.theft_returned}
		if h.stolen != null:
			d["theft"]["egg"] = _egg_to_dict(h.stolen)
	return d


static func _egg_to_dict(egg: EggState) -> Dictionary:
	var d := {
		"species_id": String(egg.species_id),
		"days_left": egg.days_left,
		"incubator_type": egg.incubator_type,
		"adornment_id": String(egg.adornment_id),
	}
	if egg.story_id != &"":
		d["story_id"] = String(egg.story_id)
	return d


## Ovo de espécie que saiu do conteúdo fica, com aviso: o Hatchery já recusa
## chocar com motivo (ERR_NO_SPECIES), e o jogador vê o ovo em vez de ele
## sumir. Adorno sumido também fica (nasce sem o efeito, com aviso). Dias
## negativos viram 0; incubadora de tipo inválido, fora da incubadora.
static func hatchery_from_dict(d: Dictionary) -> HatcheryState:
	var h := HatcheryState.new()
	for raw in _array(d.get("eggs")):
		if raw is Dictionary:
			h.eggs.append(_egg_from(raw))
	for value in _array(d.get("rented_incubators")):
		var type := _int(value, -1)
		if Hatchery.is_valid_type(type) and not h.rented_incubators.has(type):
			h.rented_incubators.append(type)
	_read_theft(h, _dict(d.get("theft")))
	return h


static func _read_theft(h: HatcheryState, d: Dictionary) -> void:
	var kind := _id(d.get("kind"))
	if not EggTheft.KINDS.has(kind):
		return
	h.theft = kind
	h.theft_species = _id(d.get("species"))
	h.theft_returned = d.get("returned") == true
	if not h.theft_returned and d.get("egg") is Dictionary:
		h.stolen = _egg_from(d["egg"])
		h.stolen.incubator_type = EggState.NO_INCUBATOR


static func _egg_from(raw: Dictionary) -> EggState:
	var egg := EggState.new()
	egg.species_id = _id(raw.get("species_id"))
	if not ContentDB.has_species(egg.species_id):
		Log.warn("save", "Ovo de espécie '%s', que não existe mais: fica sem chocar" % egg.species_id)
	egg.days_left = maxi(0, _int(raw.get("days_left"), 0))
	egg.incubator_type = _int(raw.get("incubator_type"), EggState.NO_INCUBATOR)
	if egg.incubator_type != EggState.NO_INCUBATOR and not Hatchery.is_valid_type(egg.incubator_type):
		Log.warn("save", "Ovo em incubadora de tipo %d, que não existe: sai da incubadora" % egg.incubator_type)
		egg.incubator_type = EggState.NO_INCUBATOR
	egg.adornment_id = _id(raw.get("adornment_id"))
	## Chave opcional (Story 10.2).
	egg.story_id = _id(raw.get("story_id"))
	if egg.adornment_id != &"" and not ContentDB.has_adornment(egg.adornment_id):
		Log.warn("save", "Adorno '%s' do ovo não existe mais: nasce sem o efeito" % egg.adornment_id)
	return egg


# --- Economia ---

static func _economy_to_dict(e: EconomyState) -> Dictionary:
	if e == null:
		return {"coins": BalanceConfig.current().starting_coins, "allowance_notice": 0}
	return {"coins": e.coins, "allowance_notice": e.allowance_notice}


## Valor de tipo errado cai no padrão. O saldo negativo é dívida de indenização
## (Story 6.4) e fica; o aviso da mesada negativo vira 0.
static func _economy_from(d: Dictionary) -> EconomyState:
	var e := EconomyState.new()
	e.coins = _int(d.get("coins"), BalanceConfig.current().starting_coins)
	e.allowance_notice = maxi(0, _int(d.get("allowance_notice"), 0))
	return e


# --- Cartas dos pais ---

static func _mail_to_dict(mail: MailState) -> Dictionary:
	var letters: Array = []
	if mail != null:
		for letter in mail.letters:
			letters.append({
				"kind": String(letter.kind),
				"month": letter.month,
				"coins": letter.coins,
				"gift_id": String(letter.gift_id),
				"gift_amount": letter.gift_amount,
				"read": letter.read,
				"request_id": String(letter.request_id),
				"request_answered": letter.request_answered,
			})
	return {"letters": letters}


## Carta de tipo desconhecido, mês impossível ou repetido (um bilhete, uma carta por
## mês) sai com aviso. A ordem volta a ser a da chegada (bilhete, depois os meses).
static func _mail_from(d: Dictionary) -> MailState:
	var mail := MailState.new()
	var seen := {}
	for raw in _array(d.get("letters")):
		if not raw is Dictionary:
			continue
		var kind := _id(raw.get("kind"))
		var month := _int(raw.get("month"), -1)
		var is_farewell := kind == LetterState.FAREWELL
		if is_farewell:
			month = 0
		elif kind != LetterState.MONTHLY or month < 1:
			Log.warn("save", "Carta '%s' do mês %d não é válida: fica de fora" % [kind, month])
			continue
		if seen.has(month):
			Log.warn("save", "Carta repetida do mês %d: fica de fora" % month)
			continue
		seen[month] = true
		var letter := LetterState.new()
		letter.kind = kind
		letter.month = month
		letter.coins = maxi(0, _int(raw.get("coins"), 0))
		letter.gift_id = _letter_item(raw.get("gift_id"))
		letter.gift_amount = maxi(0, _int(raw.get("gift_amount"), 0)) if letter.gift_id != &"" else 0
		var read: Variant = raw.get("read")
		letter.read = read is bool and read
		if ParentsMail.asks_for_item(letter):
			var answered: Variant = raw.get("request_answered")
			letter.request_answered = answered is bool and answered
			if letter.request_answered:
				letter.request_id = _letter_item(raw.get("request_id"))
			## Lida sem resposta (save editado): volta a perguntar.
			letter.read = letter.read and letter.request_answered
		mail.letters.append(letter)
	mail.letters.sort_custom(func(a: LetterState, b: LetterState) -> bool: return a.month < b.month)
	return mail


## Id de item citado numa carta: o que saiu do conteúdo vira vazio, com aviso.
static func _letter_item(raw: Variant) -> StringName:
	var id := _id(raw)
	if id != &"" and not ContentDB.has_item(id):
		Log.warn("save", "Item '%s' de uma carta não existe mais" % id)
		return &""
	return id


# --- Partes ---

static func _attributes_to_dict(a: CombatAttributes) -> Dictionary:
	var d := {}
	for key in ATTRIBUTE_KEYS:
		d[key] = a.get(key)
	return d


static func _attributes_from_dict(a: CombatAttributes, d: Dictionary) -> void:
	for key in ATTRIBUTE_KEYS:
		if d.has(key):
			a.set(key, clampi(_int(d[key], a.get(key)), CombatAttributes.MIN_VALUE, CombatAttributes.MAX_VALUE))


static func _stat_to_dict(stat: Stat) -> Dictionary:
	return {"max": stat.max_value, "current": stat.current_value}


static func _stat_from_dict(stat: Stat, raw: Variant) -> void:
	if stat == null or not raw is Dictionary:
		return
	stat.max_value = maxi(0, _int(raw.get("max"), stat.max_value))
	stat.current_value = clampi(_int(raw.get("current"), stat.current_value), 0, stat.max_value)


static func _ids_to_strings(ids: Array[StringName]) -> Array:
	var out: Array = []
	for id in ids:
		out.append(String(id))
	return out


## Leitura de uma lista de beats: id vazio ou que não é texto sai (lixo do save). Sem
## duplicar, para a lista não crescer a cada load. Id desconhecido fica.
static func _beat_ids(raw: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	for value in _array(raw):
		if not value is String or value == "":
			continue
		var id := StringName(value)
		if not ids.has(id):
			ids.append(id)
	return ids


## Escrita de beat_retry_days: id (StringName) vira texto, para o JSON aceitar a
## chave; o dia é inteiro.
static func _retry_days_to_dict(days: Dictionary) -> Dictionary:
	var out := {}
	for id in days:
		out[String(id)] = int(days[id])
	return out


## Leitura de beat_retry_days (id → dia): entrada cuja chave não é texto ou cujo
## valor não é número sai; o dia vem pelo _int (JSON devolve float). Dia menor que
## 1 não existe no calendário e também sai.
static func _retry_days_from(raw: Variant) -> Dictionary:
	var days := {}
	var source := _dict(raw)
	for key in source:
		var value: Variant = source[key]
		if not key is String or key == "":
			continue
		if not (value is int or (value is float and is_finite(value))):
			continue
		var day := _int(value, 0)
		if day < 1:
			continue
		days[StringName(key)] = day
	return days


## O (dia, período) da aula vem antes do que o calendário marca.
static func _is_before_now(calendar: CalendarState, lesson: ScheduledLesson) -> bool:
	return lesson.day < calendar.day or (lesson.day == calendar.day and lesson.period < calendar.period)


## Aulas da grade (Story 4.5). Aula com id que saiu do conteúdo, dia < 1 ou período
## fora do calendário sai, com aviso. Skill que saiu vira aula de XP (&""), com aviso.
## Status fora do enum vira pendente. Duas aulas no mesmo (dia, período): fica a primeira.
## Quem chama descarta as de outra semana.
static func _lessons_from(raw: Array) -> Array[ScheduledLesson]:
	var lessons: Array[ScheduledLesson] = []
	for value in raw:
		if not value is Dictionary:
			continue
		var lesson_id := _id(value.get("lesson_id"))
		if not ContentDB.has_lesson(lesson_id):
			Log.warn("save", "Aula '%s' não existe mais: sai da grade" % lesson_id)
			continue
		var day := _int(value.get("day"), 0)
		var period := _int(value.get("period"), -1)
		if day < 1 or period < 0 or period >= CalendarRules.PERIOD_COUNT:
			Log.warn("save", "Aula '%s' em dia %d, período %d, fora do calendário: sai da grade" % [lesson_id, day, period])
			continue
		var skill_id := _id(value.get("skill_id"))
		if skill_id != &"" and not ContentDB.has_student_skill(skill_id):
			Log.warn("save", "Skill '%s' da aula '%s' não existe mais: vira aula de XP" % [skill_id, lesson_id])
			skill_id = &""
		var status := _int(value.get("status"), ScheduledLesson.Status.PENDENTE)
		if not ScheduledLesson.Status.values().has(status):
			status = ScheduledLesson.Status.PENDENTE
		var duplicate := false
		for lesson in lessons:
			if lesson.day == day and lesson.period == period:
				duplicate = true
		if duplicate:
			Log.warn("save", "Aula '%s' no mesmo horário de outra: sai da grade" % lesson_id)
			continue
		var scheduled := ScheduledLesson.new()
		scheduled.day = day
		scheduled.period = period
		scheduled.lesson_id = lesson_id
		scheduled.skill_id = skill_id
		scheduled.status = status
		## Aula da punição (Story 4.6): só vale se o save diz true de verdade.
		var mandatory: Variant = value.get("mandatory")
		scheduled.mandatory = mandatory is bool and mandatory
		lessons.append(scheduled)
	return lessons


static func _lessons_to_list(lessons: Array[ScheduledLesson]) -> Array:
	var out: Array = []
	for lesson in lessons:
		if lesson == null:
			continue
		out.append({
			"day": lesson.day,
			"period": lesson.period,
			"lesson_id": String(lesson.lesson_id),
			"skill_id": String(lesson.skill_id),
			"status": int(lesson.status),
			"mandatory": lesson.mandatory,
		})
	return out


## Evento da semana (Story 4.5). Vazio ou sem evento = null, sem aviso. Id que saiu do
## conteúdo, dia < 1 ou período fora do calendário = null, com aviso. `done` volta
## como inteiro (1 = respondeu), para o JSON ficar com 0/1.
static func _week_event_from(raw: Variant) -> ScheduledEvent:
	var source := _dict(raw)
	if source.is_empty():
		return null
	var event_id := _id(source.get("event_id"))
	if not ContentDB.has_school_event(event_id):
		Log.warn("save", "Evento '%s' não existe mais: fica de fora da semana" % event_id)
		return null
	var day := _int(source.get("day"), 0)
	var period := _int(source.get("period"), -1)
	if day < 1 or period < 0 or period >= CalendarRules.PERIOD_COUNT:
		Log.warn("save", "Evento '%s' em dia %d, período %d, fora do calendário: fica de fora da semana" % [event_id, day, period])
		return null
	var event := ScheduledEvent.new()
	event.day = day
	event.period = period
	event.event_id = event_id
	event.done = _int(source.get("done"), 0) == 1
	return event


static func _week_event_to_dict(event: ScheduledEvent) -> Dictionary:
	if event == null:
		return {}
	return {
		"day": event.day,
		"period": event.period,
		"event_id": String(event.event_id),
		"done": 1 if event.done else 0,
	}


## Disciplinas já sorteadas no ciclo: sem repetir, e só as que existem no ContentDB.
static func _seen_disciplines_from(raw: Variant) -> Array[StringName]:
	var ids: Array[StringName] = []
	for value in _array(raw):
		var id := _id(value)
		if id == &"" or ids.has(id) or not ContentDB.has_lesson(id):
			continue
		ids.append(id)
	return ids


static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


static func _array(value: Variant) -> Array:
	return value if value is Array else []


## Número do JSON (volta float) ou o padrão: null, texto, lista ou objeto
## nunca chegam ao int(), que quebraria o load.
static func _int(value: Variant, default: int) -> int:
	if value is int:
		return value
	if value is float and is_finite(value):
		return int(value)
	return default


## Texto do JSON ou "" (str(null) daria "<null>").
static func _str(value: Variant) -> String:
	return value if value is String else ""


static func _id(value: Variant) -> StringName:
	return StringName(_str(value))
