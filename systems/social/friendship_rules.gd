class_name FriendshipRules
extends RefCounted
## Regras dos pontos de amizade (Story 6.2; arquitetura P3). Só funções static e
## puras; os números moram no BalanceConfig.

## Coluna da tabela de pontos.
const TIER_NEGATIVE := 0
const TIER_NEUTRAL := 1
const TIER_POSITIVE := 2
## Nível máximo de amizade (GDD M3).
const MAX_LEVEL := 7
## Serviços que uma recompensa pode liberar (Story 6.3).
const SERVICE_INCUBATOR_LOAN := &"incubator_loan"
const SERVICE_SHOP_DISCOUNT := &"shop_discount"
const SERVICES: Array[StringName] = [SERVICE_INCUBATOR_LOAN, SERVICE_SHOP_DISCOUNT]
## O saldo de atitudes vai de -2 a +2: são as linhas da tabela.
const MAX_NET := 2


## Coluna do tom de uma resposta; -1 para um tom desconhecido.
static func tier_of(tone: StringName) -> int:
	match tone:
		&"negativa":
			return TIER_NEGATIVE
		&"neutra":
			return TIER_NEUTRAL
		&"positiva":
			return TIER_POSITIVE
	return -1


## Pontos de uma resposta. Uma aversão e uma afinidade se anulam (A12).
static func points_for(tier: int, aversions: int, affinities: int) -> int:
	var table := BalanceConfig.current().friendship_points
	var row := clampi(affinities - aversions, -MAX_NET, MAX_NET) + MAX_NET
	if tier < TIER_NEGATIVE or tier > TIER_POSITIVE or row >= table.size():
		return 0
	return table[row][tier]


## Quantas atitudes do NPC o aluno acerta: x = aversões, y = afinidades. Sem
## aluno, nenhuma. A aversão de raça some a partir do nível da balança.
static func attitudes(student: StudentData, npc: NpcData, level: int) -> Vector2i:
	var result := Vector2i.ZERO
	if student == null or npc == null:
		return result
	if level < BalanceConfig.current().friendship_aversion_fade_level and npc.race_aversions.has(student.race_id):
		result.x += 1
	if npc.ambition_aversions.has(student.ambition):
		result.x += 1
	if npc.race_affinities.has(student.race_id):
		result.y += 1
	if npc.ambition_affinities.has(student.ambition):
		result.y += 1
	return result


## Com quantos NPCs uma conversa vale pontos no período (CalendarState.Period).
static func talk_limit(period: int) -> int:
	var config := BalanceConfig.current()
	return config.friendship_talks_night if period == CalendarState.Period.NOITE else config.friendship_talks_day


## Pontos que travam o nível; 0 = o nível não trava (o último).
static func threshold_of(level: int) -> int:
	var table := BalanceConfig.current().friendship_thresholds
	if level < 1 or level >= MAX_LEVEL or level > table.size():
		return 0
	return table[level - 1]


## Preço com o desconto de amigo, arredondado para baixo, nunca abaixo de 1.
static func discounted(price: int) -> int:
	var percent := BalanceConfig.current().friendship_shop_discount_percent
	return maxi(1, floori(price * (100 - percent) / 100.0))
