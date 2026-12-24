class_name QuestRules
extends RefCounted
## Regras puras das missões (Story 6.4): só static, sem sinal e sem autoload de
## estado. Quem guarda e anuncia é o autoload `Quests`.


## Distância de Chebyshev, a mesma do combate: chegar perto conta nas 8 direções.
static func is_near(cell: Vector2i, target: Vector2i, radius: int) -> bool:
	return maxi(absi(cell.x - target.x), absi(cell.y - target.y)) <= maxi(radius, 0)


## Último dia em que o prazo próprio vale; 0 = sem prazo.
static func due_day(quest: QuestData, entry: QuestState) -> int:
	if quest.deadline_days <= 0 or entry.accepted_day <= 0:
		return 0
	return entry.accepted_day + quest.deadline_days


## Último dia em que a missão ainda pode ser cumprida: o que vier antes entre o
## prazo dela e o fim da região. 0 = nenhum dos dois.
static func last_day(quest: QuestData, entry: QuestState, region_last_day: int) -> int:
	var own := due_day(quest, entry) if entry != null and entry.state == QuestState.State.ACTIVE else 0
	if own > 0 and (region_last_day <= 0 or own < region_last_day):
		return own
	return region_last_day


## O prazo próprio venceu hoje? Se ele acaba junto com a região (ou depois), quem
## manda é o fechamento: a missão expira, sem indenização.
static func is_overdue(quest: QuestData, entry: QuestState, today: int, region_last_day: int) -> bool:
	var due := due_day(quest, entry)
	if due <= 0 or (region_last_day > 0 and due >= region_last_day):
		return false
	return today > due


## Todos os pré-requisitos concluídos.
static func requirements_met(quest: QuestData, states: Dictionary) -> bool:
	for id in quest.requires:
		var entry := states.get(id) as QuestState
		if entry == null or entry.state != QuestState.State.COMPLETED:
			return false
	return true


## Entre as ofertas possíveis, a nunca ouvida (a primeira); senão, a ouvida há
## mais tempo, para as recusadas se revezarem.
static func pick_offer(found: Array[QuestData], states: Dictionary) -> QuestData:
	var best: QuestData = null
	var best_heard := 0
	for quest in found:
		var entry := states.get(quest.id) as QuestState
		var heard := entry.heard if entry != null else 0
		if best == null or heard < best_heard:
			best = quest
			best_heard = heard
	return best


## Quanto do objetivo já foi feito. `have` é o que há na bolsa (só para entregar).
static func progress_of(quest: QuestData, entry: QuestState, have: int = 0) -> int:
	if entry == null:
		return 0
	match quest.kind:
		QuestData.Kind.DELIVER:
			return clampi(have, 0, quest.needed())
		QuestData.Kind.TALK:
			return quest.talk_targets.filter(func(id: StringName) -> bool: return entry.talked.has(id)).size()
	return clampi(entry.progress, 0, quest.needed())


## Dá para voltar a quem pediu e concluir? O questionário está sempre pronto para
## ser respondido; a escolta nunca: ela acaba sozinha na chegada.
static func is_ready(quest: QuestData, entry: QuestState, have: int = 0) -> bool:
	if entry == null or entry.state != QuestState.State.ACTIVE:
		return false
	match quest.kind:
		QuestData.Kind.QUIZ:
			return true
		QuestData.Kind.ESCORT:
			return false
	return progress_of(quest, entry, have) >= quest.needed()
