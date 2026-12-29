class_name Hatchery
extends RefCounted
## Chocagem (Story 3.2, FR28). Funções puras sobre o HatcheryState: alugar a
## incubadora, pôr o ovo, contar os dias e chocar. O autoload Calendar
## (Story 4.2) chama `on_day_advanced` ao virar o dia; este sistema não escuta sinal.


## Save de antes da 3.2 (ou jogo novo): sem calendário ou sem incubadora,
## cria os dois (dia 1, sem ovos). true se mudou algo.
static func ensure_state(data: PlayerData) -> bool:
	var changed := false
	if data.calendar == null:
		data.calendar = CalendarState.new()
		changed = true
	if data.hatchery == null:
		data.hatchery = HatcheryState.new()
		changed = true
	return changed


const ERR_BAD_TYPE := "HATCHERY.ERR_BAD_TYPE"
const ERR_ALREADY_RENTED := "HATCHERY.ERR_ALREADY_RENTED"
const ERR_NO_EGG := "HATCHERY.ERR_NO_EGG"
const ERR_NOT_RENTED := "HATCHERY.ERR_NOT_RENTED"
const ERR_WRONG_TYPE := "HATCHERY.ERR_WRONG_TYPE"
const ERR_OCCUPIED := "HATCHERY.ERR_OCCUPIED"
const ERR_EGG_READY := "HATCHERY.ERR_EGG_READY"
const ERR_NOT_READY := "HATCHERY.ERR_NOT_READY"
## A espécie do ovo saiu do conteúdo (save antigo): não choca, com motivo.
const ERR_NO_SPECIES := "HATCHERY.ERR_NO_SPECIES"
## Adornos (Story 3.3).
const ERR_NO_ADORNMENT := "HATCHERY.ERR_NO_ADORNMENT"
const ERR_ADORNMENT_TYPE := "HATCHERY.ERR_ADORNMENT_TYPE"
const ERR_HAS_ADORNMENT := "HATCHERY.ERR_HAS_ADORNMENT"
const ERR_LAST_DAY := "HATCHERY.ERR_LAST_DAY"
const ERR_NOT_IN_INCUBATOR := "HATCHERY.ERR_NOT_IN_INCUBATOR"
## Aluguel sem moedas (Story 4.9); o texto tem {n}, o quanto falta.
const ERR_NO_COINS := "HATCHERY.ERR_NO_COINS"


static func is_valid_type(type: int) -> bool:
	return CreatureType.Type.values().has(type)


## Guarda um ovo novo do jogador (fora da incubadora). Ignora nulo e repetido.
static func add_egg(state: HatcheryState, egg: EggState) -> void:
	if egg != null and not state.eggs.has(egg):
		state.eggs.append(egg)


## Aluga a incubadora do tipo sem cobrar: a regra de estado. O jogo aluga pelo
## `rent_paid`.
static func rent(state: HatcheryState, type: int) -> String:
	if not is_valid_type(type):
		return ERR_BAD_TYPE
	if state.rented_incubators.has(type):
		return ERR_ALREADY_RENTED
	state.rented_incubators.append(type)
	return ""


## Quanto o aluguel custa para este jogador: de graça com o empréstimo de um
## amigo (Story 6.3).
static func rent_cost(data: PlayerData) -> int:
	if Friendship.has_service(FriendshipRules.SERVICE_INCUBATOR_LOAN, data):
		return 0
	return BalanceConfig.current().incubator_rent_cost


## "" se o jogador pode alugar agora, pagando; senão, a chave do motivo.
static func rent_error_paid(data: PlayerData, type: int) -> String:
	if not is_valid_type(type):
		return ERR_BAD_TYPE
	if data.hatchery.rented_incubators.has(type):
		return ERR_ALREADY_RENTED
	var cost := rent_cost(data)
	if cost > 0 and not Economy.can_afford(cost, data):
		return ERR_NO_COINS
	return ""


## Confere, cobra `incubator_rent_cost` e aluga (Story 4.9). Recusa não muda nada.
static func rent_paid(data: PlayerData, type: int) -> String:
	var error := rent_error_paid(data, type)
	if error != "":
		return error
	var cost := rent_cost(data)
	if cost > 0:
		Economy.spend(cost, data)
	return rent(data.hatchery, type)


## O ovo que ocupa a incubadora do tipo, ou null.
static func occupant(state: HatcheryState, type: int) -> EggState:
	for egg in state.eggs:
		if egg.incubator_type == type:
			return egg
	return null


## Põe o ovo na incubadora (alugada, livre e do tipo da espécie). Um ovo que
## já está noutra incubadora muda de lugar; ovo pronto não sai mais.
static func place(state: HatcheryState, egg: EggState, type: int) -> String:
	if egg == null or not state.eggs.has(egg):
		return ERR_NO_EGG
	if is_ready(egg):
		return ERR_EGG_READY
	if not is_valid_type(type):
		return ERR_BAD_TYPE
	if not state.rented_incubators.has(type):
		return ERR_NOT_RENTED
	if EggFactory.incubator_type_for(egg.species_id) != type:
		return ERR_WRONG_TYPE
	var current := occupant(state, type)
	if current != null and current != egg:
		return ERR_OCCUPIED
	egg.incubator_type = type
	return ""


## Tira o ovo da incubadora (ele fica com o jogador e para de contar). A regra
## aceita ovo pronto (revisão da 3.2), mas desde a 3.4 a tela não oferece:
## ovo pronto sempre choca (decisão da revisão da 3.4).
static func remove(_state: HatcheryState, egg: EggState) -> void:
	if egg != null:
		egg.incubator_type = EggState.NO_INCUBATOR


static func is_ready(egg: EggState) -> bool:
	return egg != null and egg.days_left <= 0


## O ovo está num lugar que conta dias: na incubadora alugada do tipo dele, ou
## no clima dele (climate -1 = sem clima no jogo, Story 3.2).
static func is_counting(state: HatcheryState, egg: EggState, climate: int = -1) -> bool:
	if egg.incubator_type != EggState.NO_INCUBATOR:
		return state.rented_incubators.has(egg.incubator_type) and egg.incubator_type == EggFactory.incubator_type_for(egg.species_id)
	if climate < 0:
		return false
	var template: CreatureData = ContentDB.species(egg.species_id)
	return template != null and template.hatch_climate == climate


## Um dia passou: tira 1 dia de cada ovo em lugar válido. Devolve os ovos
## que ficaram prontos agora (dias nunca negativos).
static func on_day_advanced(state: HatcheryState, climate: int = -1) -> Array[EggState]:
	var ready: Array[EggState] = []
	for egg in state.eggs:
		if is_ready(egg) or not is_counting(state, egg, climate):
			continue
		egg.days_left -= 1
		if is_ready(egg):
			ready.append(egg)
	return ready


## "" se o ovo pode chocar agora com esse nome; senão, a chave do motivo.
## O `_inventory` fica na assinatura: desde a 3.4 o time cheio não recusa (a
## criatura vai para o estábulo), mas os chamadores continuam iguais.
static func hatch_error(state: HatcheryState, egg: EggState, creature_name: String, _inventory: InventoryData) -> String:
	if egg == null or not state.eggs.has(egg):
		return ERR_NO_EGG
	if not ContentDB.has_species(egg.species_id):
		return ERR_NO_SPECIES
	if not is_ready(egg):
		return ERR_NOT_READY
	return StarterEggs.name_error(creature_name)


## Choca o ovo pronto: a criatura nasce pela CreatureFactory com o nome e entra
## no time, ou no estábulo com o time cheio (Story 3.4); o ovo sai e a
## incubadora fica livre. null se hatch_error recusa.
## Quem chama emite GameEvents.egg_hatched.
static func hatch(state: HatcheryState, egg: EggState, creature_name: String, inventory: InventoryData) -> CreatureData:
	if hatch_error(state, egg, creature_name, inventory) != "":
		return null
	var creature := CreatureFactory.from_species(egg.species_id)
	if creature == null:
		return null
	creature.creature_name = creature_name.strip_edges()
	creature.story_id = egg.story_id
	_apply_birth_effect(creature, egg.adornment_id)
	Stable.receive(inventory, creature)
	state.eggs.erase(egg)
	return creature


# --- Adornos (Story 3.3, FR29) ---

## O adorno serve no ovo se o tipo dele for qualquer um dos tipos da espécie.
static func fits(egg: EggState, adornment: AdornmentData) -> bool:
	if egg == null or adornment == null or not ContentDB.has_species(egg.species_id):
		return false
	return ContentDB.species(egg.species_id).types.has(adornment.creature_type)


## Os adornos da bolsa que servem no ovo (pelo tipo), sem repetir, em ordem de id.
static func adornments_for(egg: EggState, inventory: InventoryData) -> Array[AdornmentData]:
	var found: Array[AdornmentData] = []
	for stack in inventory.general_items:
		var adornment := stack.item as AdornmentData
		if adornment != null and stack.quantity > 0 and fits(egg, adornment) and not found.has(adornment):
			found.append(adornment)
	found.sort_custom(func(a: AdornmentData, b: AdornmentData) -> bool: return String(a.id) < String(b.id))
	return found


## Os adornos da bolsa que dá para aplicar no ovo agora (servem e passam no
## adornment_error). A tela só abre o passo com algum (revisão da 3.3).
static func usable_adornments(state: HatcheryState, egg: EggState, inventory: InventoryData) -> Array[AdornmentData]:
	return adornments_for(egg, inventory).filter(func(a: AdornmentData) -> bool: return adornment_error(state, egg, a, inventory) == "")


## "" se o adorno pode ir no ovo agora; senão, a chave do motivo.
static func adornment_error(state: HatcheryState, egg: EggState, adornment: AdornmentData, inventory: InventoryData) -> String:
	if egg == null or not state.eggs.has(egg):
		return ERR_NO_EGG
	if is_ready(egg):
		return ERR_EGG_READY
	## Ordem do UX: ovo → incubadora → adorno (decisão da revisão da 3.3).
	if egg.incubator_type == EggState.NO_INCUBATOR:
		return ERR_NOT_IN_INCUBATOR
	if egg.adornment_id != &"":
		return ERR_HAS_ADORNMENT
	if adornment == null or inventory.count_of(adornment) <= 0:
		return ERR_NO_ADORNMENT
	if not fits(egg, adornment):
		return ERR_ADORNMENT_TYPE
	if adornment.kind == AdornmentData.Kind.CHOCAR and egg.days_left <= 1:
		return ERR_LAST_DAY
	return ""


## Aplica o adorno: tira 1 da bolsa e grava no ovo. Chocar corta os dias já
## (nunca abaixo de 1); atributo e skill entram no nascimento.
static func apply_adornment(state: HatcheryState, egg: EggState, adornment: AdornmentData, inventory: InventoryData) -> String:
	var problem := adornment_error(state, egg, adornment, inventory)
	if problem != "":
		return problem
	if not inventory.remove_item(adornment):
		return ERR_NO_ADORNMENT
	egg.adornment_id = adornment.id
	if adornment.kind == AdornmentData.Kind.CHOCAR:
		egg.days_left = maxi(1, egg.days_left - adornment.hatch_days_cut)
	return ""


## Efeito do adorno na criatura que nasce. Adorno que saiu do conteúdo: nasce
## sem o efeito, com aviso (o nascimento não falha).
static func _apply_birth_effect(creature: CreatureData, adornment_id: StringName) -> void:
	if adornment_id == &"":
		return
	if not ContentDB.has_adornment(adornment_id):
		Log.warn("eggs", "Adorno '%s' nao existe mais: '%s' nasce sem o efeito" % [adornment_id, creature.creature_name])
		return
	var adornment := ContentDB.adornment(adornment_id)
	creature.birth_adornment_id = adornment_id
	match adornment.kind:
		AdornmentData.Kind.ATRIBUTO:
			creature.attributes.add_value(adornment.attribute, adornment.attribute_bonus)
		AdornmentData.Kind.SKILL:
			if adornment.ability != null:
				creature.special_ability = adornment.ability.duplicate(true)
