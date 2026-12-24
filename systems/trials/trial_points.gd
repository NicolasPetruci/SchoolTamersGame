class_name TrialPoints
extends RefCounted
## Os pontos de Provação (Story 7.2, FR58), sem UI e sem estado próprio: saldo,
## resgate de criatura confiscada e compra de skill. O gasto é atômico: se a
## entrega não acontece, nada é cobrado. As funções `*_error` devolvem "" ou a
## chave do motivo, no padrão do Stable.

const ERR_GONE := "TRIAL.SHOP.ERR_GONE"
const ERR_PUNISHED := "TRIAL.SHOP.PUNISHED"
const ERR_POINTS := "TRIAL.SHOP.MISSING"
const ERR_REPERTOIRE_FULL := "TRIAL.SHOP.FULL"


## O estado das Provações do jogador, criado se faltar (save .tres sem o campo).
static func state_of(player: PlayerData) -> TrialState:
	if player.trials == null:
		player.trials = TrialState.new()
	return player.trials


static func balance(player: PlayerData) -> int:
	return state_of(player).points if player != null else 0


## Já houve maestria ou há pontos: é quando o saldo passa a aparecer.
static func has_record(player: PlayerData) -> bool:
	if player == null:
		return false
	var state := state_of(player)
	return state.points > 0 or not state.mastered.is_empty()


static func creature_price() -> int:
	return BalanceConfig.current().seized_creature_trial_points


static func skill_price() -> int:
	return BalanceConfig.current().skill_unlock_trial_points


## Quantos pontos faltam para pagar `price`; 0 se já dá.
static func missing(player: PlayerData, price: int) -> int:
	return maxi(0, price - balance(player))


# --- Resgate ---

static func redeem_error(player: PlayerData, creature: CreatureData) -> String:
	if player == null or player.inventory == null or creature == null:
		return ERR_GONE
	var inventory := player.inventory
	## Criatura que já está com o jogador (lista repetida num save mexido) não
	## seria entregue: não pode ser cobrada.
	if not inventory.seized_creatures.has(creature) or inventory.tamed_creatures.has(creature) \
			or inventory.stable_creatures.has(creature):
		return ERR_GONE
	## Durante a punição das advertências a escola não devolve nada.
	if WarningService.is_punished(player.calendar):
		return ERR_PUNISHED
	if missing(player, creature_price()) > 0:
		return ERR_POINTS
	return ""


## Devolve a criatura confiscada, curada, ao time (com vaga) ou ao estábulo.
static func redeem(player: PlayerData, creature: CreatureData) -> String:
	var problem := redeem_error(player, creature)
	if problem != "":
		return problem
	player.inventory.seized_creatures.erase(creature)
	Stable.heal(creature)
	Stable.receive(player.inventory, creature)
	state_of(player).points -= creature_price()
	return ""


# --- Skill ---

## As skills que o aluno pode comprar. O conteúdo não separa skill por classe: a
## regra de hoje é a das aulas (o que alguma disciplina ensina e o aluno ainda
## não sabe), e a skill que só vem de recompensa fica de fora.
static func purchasable_skills(player: PlayerData) -> Array[StringName]:
	if player == null:
		return [] as Array[StringName]
	return LessonService.teachable_skills(player.student)


## O motivo que fecha a compra inteira ("" se há o que comprar), sem olhar o saldo.
static func shop_error(player: PlayerData) -> String:
	if player == null or player.student == null:
		return ERR_GONE
	if WarningService.is_punished(player.calendar):
		return ERR_PUNISHED
	if player.student.known_skills.size() >= StudentData.MAX_KNOWN_SKILLS:
		return ERR_REPERTOIRE_FULL
	return ""


static func skill_error(player: PlayerData, skill_id: StringName) -> String:
	var problem := shop_error(player)
	if problem != "":
		return problem
	if not purchasable_skills(player).has(skill_id):
		return ERR_GONE
	if missing(player, skill_price()) > 0:
		return ERR_POINTS
	return ""


static func buy_skill(player: PlayerData, skill_id: StringName) -> String:
	var problem := skill_error(player, skill_id)
	if problem != "":
		return problem
	if not player.student.learn_skill(skill_id):
		return ERR_GONE
	state_of(player).points -= skill_price()
	return ""
