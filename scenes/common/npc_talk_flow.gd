extends Node
## Os NPCs de um mapa (Story 6.3, extraído do hub da 6.1): cria os bonecos e os
## objetos de missão a partir do NpcData, conduz a conversa e a missão de grau
## (pedido, espera, confirmação, feito e o aviso do nível). O hub e a região são
## os donos: bonecos, caixas e diálogos entram como filhos deles. Enquanto
## `is_busy()`, o mapa não abre mais nada. A regra é do autoload Friendship.

## A conversa (ou a missão) acabou.
signal finished

const Loc := preload("res://common/loc.gd")
const NpcActorScript := preload("res://scenes/common/npc_actor.gd")
const MissionObjectScript := preload("res://scenes/common/mission_object.gd")
const DialogueBoxScript := preload("res://scenes/dialogue/dialogue_box.gd")
const ItemIcon := preload("res://common/item_icon.gd")
const OverworldUiScript := preload("res://scenes/common/overworld_ui.gd")
const TrainingFightScript := preload("res://scenes/common/training_fight.gd")
const LessonFlowScript := preload("res://scenes/school/lesson_flow.gd")
const MissionScript := preload("res://resources/npc/grade_mission_data.gd")
const QuestFlowScript := preload("res://scenes/common/quest_flow.gd")
const TrialFlowScript := preload("res://scenes/common/trial_flow.gd")
const TrialServiceScript := preload("res://systems/trials/trial_service.gd")

## Preparo do mapa para uma luta por cima dele e a volta.
var enter_combat := Callable()
var exit_combat := Callable()

var _host: Node2D
var _map_id: StringName = &""
var _can_open := Callable()
var _busy := false
var _objects: Array[Node] = []
## Quantas vezes cada NPC trancado já provocou neste mapa (o rodízio das falas).
var _taunts := {}
## As missões de NPC (Story 6.4) de quem é NPC.
var quest_flow: QuestFlowScript
## A Provação (Story 7.1) de quem é xamã.
var trial_flow: TrialFlowScript


## Cria os NPCs de `map_id` como filhos de `host`. `can_open` é a guarda dos
## pontos de interação do mapa.
func setup(host: Node2D, map_id: StringName, can_open: Callable) -> void:
	_host = host
	_map_id = map_id
	_can_open = can_open
	quest_flow = QuestFlowScript.new()
	add_child(quest_flow)
	quest_flow.setup(host)
	trial_flow = TrialFlowScript.new()
	add_child(trial_flow)
	trial_flow.setup(host)
	for npc in ContentDB.npcs():
		if npc.map_id != map_id:
			continue
		var actor: StaticBody2D = NpcActorScript.new()
		actor.setup(npc)
		_place(actor, npc.cell)
		actor.open_requested.connect(talk.bind(npc.id))


func is_busy() -> bool:
	return _busy


## Balõezinhos, marcas e objetos de acordo com o jogador de agora (também depois
## de o save carregado ser registrado).
func refresh() -> void:
	if _host == null:
		return
	for child in _host.get_children():
		if child is NpcActorScript:
			child.refresh_bubble()
	_refresh_objects()


## Fala com o NPC. Ordem: itens de amizade guardados; no xamã, a escolha entre
## conversar e a Provação (Story 7.1); a missão de NPC (Story 6.4:
## oferta, lembrete, entrega ou a fala de quem foi procurado); e, ao fechar, a
## missão de grau (se os pontos travaram), a conversa do nível em rodízio ou o
## papo. Uma não esconde a outra.
func talk(id: StringName) -> void:
	if _busy or not _allowed():
		return
	var npc := ContentDB.npc(id)
	if npc == null:
		return
	_busy = true
	Friendship.meet(id)
	## Recompensa que não coube antes.
	var got := Friendship.deliver_pending(npc)
	var list := _reward_list(got["items"], got["skills"])
	if list != "":
		_notice(tr("FRIEND.DELIVERED").format({"name": tr(npc.name_key), "list": list}), _offer_trial.bind(npc),
				ItemIcon.of_ids(got["items"].keys()))
	else:
		_offer_trial(npc)


## Quem não conduz Provação (ou o aluno não tem com o que lutar) vai direto para
## a conversa. Na primeira vez não há escolha (Story 7.3).
func _offer_trial(npc: NpcData) -> void:
	var player := GameState.player
	var trial := TrialServiceScript.trial_of(npc.id)
	var status := TrialServiceScript.status(player, trial)
	if TrialServiceScript.is_mandatory(player, trial):
		trial_flow.open_mandatory(npc, trial, enter_combat, exit_combat, _end)
	elif TrialServiceScript.has_team(player) and (status == TrialServiceScript.Status.AVAILABLE
			or status == TrialServiceScript.Status.WAIT_WEEK):
		trial_flow.open(npc, trial, _quest_then_converse.bind(npc), enter_combat, exit_combat, _end)
	else:
		_quest_then_converse(npc)


## Chegando ao mapa com a primeira tentativa por fazer, o xamã dele chama sozinho.
func call_first_trial() -> void:
	for npc in ContentDB.npcs():
		if npc.map_id == _map_id \
				and TrialServiceScript.is_mandatory(GameState.player, TrialServiceScript.trial_of(npc.id)):
			talk(npc.id)
			return


func _quest_then_converse(npc: NpcData) -> void:
	if not quest_flow.talk(npc.id, _converse.bind(npc)):
		_converse(npc)


func _converse(npc: NpcData) -> void:
	if Friendship.is_closed(npc.id):
		_taunt(npc)
		return
	var level := Friendship.level_of(npc.id)
	match Friendship.mission_status(npc):
		Friendship.MissionStatus.NEW:
			Friendship.start_mission(npc)
			_refresh_objects()
			_say(npc, DialogueCatalog.mission_cue(level, "pedido"), _end)
		Friendship.MissionStatus.READY:
			_ask(npc)
		Friendship.MissionStatus.WAITING:
			_say(npc, DialogueCatalog.mission_cue(level, "espera"), _end)
		Friendship.MissionStatus.NIGHT:
			_notice(tr("FRIEND.NIGHT"), _end)
		Friendship.MissionStatus.TEAM_DOWN:
			_notice(tr("FRIEND.TEAM_DOWN"), _end)
		_:
			var cue := DialogueCatalog.PAPO_CUE
			if Friendship.can_earn(npc.id):
				cue = DialogueCatalog.cue_at(npc, level, Friendship.turn_of(npc.id))
			_say(npc, cue, _end)


## A amizade trancada: só falas, em rodízio, sem resposta nem pontos.
func _taunt(npc: NpcData) -> void:
	var cues := DialogueCatalog.closed_cues(npc.dialogue)
	var turn: int = _taunts.get(npc.id, 0)
	_taunts[npc.id] = turn + 1
	_say(npc, cues[turn % cues.size()] if not cues.is_empty() else DialogueCatalog.PAPO_CUE, _end)


# --- Missão de grau ---

## A escolha de confirmação. Recusar (ou cancelar) não perde nada.
func _ask(npc: NpcData) -> void:
	var mission := Friendship.mission_of(npc)
	var values := {"name": tr(npc.name_key)}
	var text := ""
	var yes := "FRIEND.BUTTON.GIVE"
	match mission.kind:
		MissionScript.Kind.PRESENTE:
			values["item"] = Loc.t(ContentDB.item(mission.item_id).item_name)
			values["amount"] = mission.amount
			text = tr("FRIEND.CONFIRM.PRESENT").format(values)
		MissionScript.Kind.PEGAR:
			values["object"] = tr(mission.object_name_key)
			## Sem ter pego (a região fechou antes), a pergunta explica de onde veio.
			var key := "FRIEND.CONFIRM.FETCH" if Friendship.is_map_open(mission.map_id) \
					or not Friendship.wants_object(npc) else "FRIEND.CONFIRM.FETCH_CLOSED"
			text = tr(key).format(values)
		MissionScript.Kind.LUTAR:
			text = tr("FRIEND.CONFIRM.FIGHT").format(values)
			yes = "FRIEND.BUTTON.FIGHT"
		MissionScript.Kind.TEMPO:
			text = tr("FRIEND.CONFIRM.TIME").format(values)
			yes = "FRIEND.BUTTON.TIME"
	var options: Array[String] = [tr(yes), tr("FRIEND.BUTTON.NOT_NOW")]
	var yes_index := 0
	var calendar := GameState.player.calendar
	if mission.kind == MissionScript.Kind.TEMPO:
		var at_risk := LessonService.lessons_at_risk(calendar, 1)
		if not at_risk.is_empty():
			## Vai custar aula: o aviso do hub junto, com o "Agora não" no foco.
			var warning := LessonFlowScript.skip_warning_text(calendar, at_risk)
			if warning != "":
				text = "%s\n\n%s" % [text, warning]
				options = [tr("FRIEND.BUTTON.NOT_NOW"), tr(yes)]
				yes_index = 1
	OverworldUiScript.open_choice(_host, text, options, _on_ask_chosen.bind(npc, yes_index, calendar.day, calendar.period))


func _on_ask_chosen(index: int, npc: NpcData, yes_index: int, day: int, period: int) -> void:
	var calendar := GameState.player.calendar
	if index != yes_index or calendar.day != day or calendar.period != period:
		_end.call_deferred()
		return
	_fulfil.call_deferred(npc)


func _fulfil(npc: NpcData) -> void:
	var mission := Friendship.mission_of(npc)
	if mission == null:
		_end()
		return
	if mission.kind == MissionScript.Kind.LUTAR:
		_fight(npc, mission)
		return
	_celebrate(npc, Friendship.complete_mission(npc))


## A tentativa do dia só é gasta se a luta puder abrir.
func _fight(npc: NpcData, mission: MissionScript) -> void:
	var enemies: Array[CreatureData] = []
	for i in mission.team_size:
		var enemy := CreatureFactory.from_species(mission.species_id, mission.species_level)
		if enemy != null:
			enemies.append(enemy)
	if enemies.is_empty() or not Friendship.register_fight(npc):
		_end()
		return
	TrainingFightScript.start(self, enemies, enter_combat, exit_combat, _on_fight_ended.bind(npc))


func _on_fight_ended(won: bool, npc: NpcData) -> void:
	if won:
		_celebrate(npc, Friendship.complete_mission(npc, null, true))
	else:
		_notice(tr("FRIEND.LOST"), _end)


## Já aplicado: a fala de feito e o aviso do nível novo.
func _celebrate(npc: NpcData, result: Dictionary) -> void:
	if result.is_empty():
		_end()
		return
	refresh()
	var level: int = result["level"]
	_say(npc, DialogueCatalog.mission_cue(level - 1, "feito"), _show_level_up.bind(npc, result))


func _show_level_up(npc: NpcData, result: Dictionary) -> void:
	var lines: Array[String] = [tr("FRIEND.LEVEL_UP").format({"name": tr(npc.name_key), "n": result["level"]})]
	var reward := npc.reward_at(result["level"])
	if reward != null:
		lines.append(tr(reward.description_key))
	var pending: Dictionary = result["pending"]
	var kept := _reward_list(pending["items"], pending["skills"])
	if kept != "":
		lines.append(tr("FRIEND.PENDING").format({"name": tr(npc.name_key), "list": kept}))
	var won: Array = reward.items.keys() if reward != null else []
	for id: StringName in pending["items"]:
		if not won.has(id):
			won.append(id)
	_notice("\n".join(lines), _end, ItemIcon.of_ids(won))


## "2 x Poção de Cura, habilidade Cura Rápida"; "" sem nada.
func _reward_list(items: Dictionary, skills: Array) -> String:
	var parts: Array[String] = []
	for id: StringName in items:
		parts.append(tr("FRIEND.ITEM").format({"amount": items[id], "item": Loc.t(ContentDB.item(id).item_name)}))
	for id: StringName in skills:
		parts.append(tr("FRIEND.SKILL").format({"skill": tr(ContentDB.student_skill(id).name_key)}))
	return ", ".join(parts)


# --- Objeto no mapa ---

func _refresh_objects() -> void:
	for object in _objects:
		if is_instance_valid(object) and not object.is_queued_for_deletion():
			object.get_parent().remove_child(object)
			object.queue_free()
	_objects.clear()
	for npc in ContentDB.npcs():
		if not Friendship.wants_object(npc):
			continue
		var mission := Friendship.mission_of(npc)
		if mission.map_id != _map_id:
			continue
		var object: StaticBody2D = MissionObjectScript.new()
		object.place_id = npc.id
		object.object_name_key = mission.object_name_key
		_place(object, mission.cell)
		object.open_requested.connect(_on_object_open_requested.bind(npc))
		_objects.append(object)


func _on_object_open_requested(npc: NpcData) -> void:
	if _busy or not _allowed():
		return
	var mission := Friendship.mission_of(npc)
	if not Friendship.pick_up(npc):
		return
	_busy = true
	_refresh_objects()
	_notice(tr("FRIEND.PICKED").format({"object": tr(mission.object_name_key), "name": tr(npc.name_key)}), _end)


# --- Interno ---

func _allowed() -> bool:
	return not _can_open.is_valid() or bool(_can_open.call())


func _place(node: StaticBody2D, cell: Vector2i) -> void:
	node.position = IsoGrid.to_world(cell.x, cell.y)
	node.z_index = int(node.position.y)
	node.can_open = _allowed
	_host.add_child(node)


## A caixa de diálogo com o cue; `after` roda depois de ela fechar.
func _say(npc: NpcData, cue: String, after: Callable) -> void:
	if cue.is_empty() or npc.dialogue == null or not npc.dialogue.cues.has(cue):
		after.call_deferred()
		return
	var box: DialogueBoxScript = DialogueBoxScript.new()
	_host.add_child(box)
	box.closed.connect(_on_box_closed.bind(box, after))
	box.mood_resolver = _answer_npc
	box.open_conversation(npc, cue, DialogueContext.from_player(GameState.player, Friendship.level_of(npc.id)))


func _on_box_closed(box: DialogueBoxScript, after: Callable) -> void:
	box.queue_free()
	## A caixa ainda está na árvore dentro do `closed`.
	after.call_deferred()


## A resposta vale pontos; o retrato só recebe o sinal deles.
func _answer_npc(id: StringName, tone: StringName) -> int:
	return signi(Friendship.answer(ContentDB.npc(id), tone))


func _notice(text: String, after: Callable, icons: Array[Texture2D] = []) -> void:
	OverworldUiScript.open_choice(_host, text, [tr("COMMON.OK")], _on_notice_chosen.bind(after)).show_icons(icons)


func _on_notice_chosen(_index: int, after: Callable) -> void:
	after.call_deferred()


func _end() -> void:
	if not _busy:
		return
	_busy = false
	finished.emit()
