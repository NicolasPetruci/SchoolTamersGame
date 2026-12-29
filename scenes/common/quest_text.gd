extends RefCounted
## Os textos das missões (Story 6.4), comuns ao mapa, ao hub e ao Caderno: nomes,
## recompensa, progresso e os avisos. Só static; entra por preload.

const Loc := preload("res://common/loc.gd")
const VillagerScript := preload("res://scenes/region/region_npc.gd")


## Nome de quem dá (morador ou NPC).
static func person_name(id: StringName) -> String:
	if ContentDB.has_npc(id):
		return _t(ContentDB.npc(id).name_key)
	return _t(VillagerScript.NAME_KEYS.get(id, String(id)))


static func item_list(items: Dictionary) -> String:
	var parts: Array[String] = []
	for key in items:
		var id := StringName(key)
		parts.append(_t("FRIEND.ITEM").format({"amount": items[key], "item": Loc.t(ContentDB.item(id).item_name)}))
	return ", ".join(parts)


static func reward(quest: QuestData) -> String:
	var parts: Array[String] = []
	if quest.reward_coins > 0:
		parts.append(_t("QUEST.COINS").format({"n": quest.reward_coins}))
	if not quest.reward_items.is_empty():
		parts.append(item_list(quest.reward_items))
	if quest.reward_egg != &"":
		parts.append(_t("QUEST.EGG").format({"species": Loc.t(ContentDB.species(quest.reward_egg).species)}))
	return ", ".join(parts)


## Recompensa, prazo e o que se paga na falha: o que o aluno sabe antes de aceitar.
static func terms(quest: QuestData) -> String:
	var lines: Array[String] = [_t("QUEST.REWARD").format({"reward": reward(quest)})]
	if quest.deadline_days > 0:
		lines.append(_t("QUEST.DEADLINE_AFTER").format({"n": quest.deadline_days}))
	if quest.indemnity > 0:
		lines.append(_t("QUEST.IF_FAIL").format({"n": quest.indemnity}))
	return "\n".join(lines)


## "2 de 3" nos objetivos que contam; "" nos outros.
static func progress(quest: QuestData, data: PlayerData = null) -> String:
	if quest.needed() <= 1:
		return ""
	return _t("QUEST.PROGRESS").format({"done": Quests.progress_of(quest, data), "total": quest.needed()})


## O aviso do que aconteceu com a missão: concluída, falhada ou expirada.
static func notice(quest: QuestData, data: PlayerData = null) -> String:
	var title := _t(quest.title_key)
	var entry := Quests.entry_of(quest.id, data)
	match Quests.state_of(quest.id, data):
		QuestState.State.COMPLETED:
			var lines: Array[String] = [_t("QUEST.DONE_NOTICE").format({"title": title, "reward": reward(quest)})]
			if entry != null and not entry.pending_items.is_empty():
				lines.append(_t("QUEST.STORED").format({"name": person_name(quest.giver_id), "list": item_list(entry.pending_items)}))
			return "\n".join(lines)
		QuestState.State.FAILED:
			var lines: Array[String] = [_t("QUEST.FAILED_NOTICE").format({"title": title}), _t(quest.fail_key)]
			if quest.indemnity > 0:
				lines.append(_t("QUEST.PAID").format({"n": quest.indemnity}))
			return "\n".join(lines)
		_:
			return _t("QUEST.EXPIRED_NOTICE").format({"title": title})


static func _t(key: String) -> String:
	return TranslationServer.translate(key)
