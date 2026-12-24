class_name ItemUse
extends RefCounted
## Uso de item fora do combate (Story 4.8, FR55): só os de cura com efeito CURA têm
## efeito no mapa. Story 4.9: a cura pode ser de Vida, Vigor ou Energia
## (`HealingItemData.target`), e a regra de restaurar daqui vale também no combate. Só static e sem nó, para a bolsa do Caderno só ler o estado e
## chamar a regra (`systems/` não importa `scenes/`). No combate quem cura é o
## CombatController; aqui o item só é gasto se curou, porque criatura desmaiada volta
## no Dormitório e a vida cheia não precisa de poção.

## Motivos de recusa de `target_error`.
const ERROR_FAINTED := &"fainted"
const ERROR_FULL := &"full"
## Item de Energia numa criatura que não usa energia nenhuma.
const ERROR_NO_ENERGY := &"no_energy"


## Só o item de cura com efeito CURA faz algo fora do combate (buff, geral e chave não).
static func can_use_outside_combat(item: ItemData) -> bool:
	var healing := item as HealingItemData
	return healing != null and healing.effect != null \
			and healing.effect.effect_type == EffectData.EffectType.CURA


## O recurso que o item recupera (Vida para o que não é de cura).
static func target_of(item: ItemData) -> HealingItemData.Target:
	var healing := item as HealingItemData
	return healing.target if healing != null else HealingItemData.Target.VIDA


## O item recupera Vigor ou Energia: no combate não passa pelo efeito de Vida.
static func restores_resource(item: ItemData) -> bool:
	return can_use_outside_combat(item) and target_of(item) != HealingItemData.Target.VIDA


## As reservas da criatura que o recurso alcança. De energia, só as que ela usa
## (`max_value` > 0).
static func pools_of(creature: CreatureData, target: HealingItemData.Target) -> Array[Stat]:
	var pools: Array[Stat] = []
	if creature == null:
		return pools
	match target:
		HealingItemData.Target.VIGOR:
			pools.append(creature.vigor)
		HealingItemData.Target.ENERGIA:
			for pool_name in Stable.ENERGY_POOLS:
				var stat: Stat = creature.energia.get(pool_name)
				if stat != null and stat.max_value > 0:
					pools.append(stat)
		_:
			pools.append(creature.vida)
	return pools


static func current_total(creature: CreatureData, target: HealingItemData.Target) -> int:
	var total := 0
	for stat in pools_of(creature, target):
		total += stat.current_value
	return total


static func max_total(creature: CreatureData, target: HealingItemData.Target) -> int:
	var total := 0
	for stat in pools_of(creature, target):
		total += stat.max_value
	return total


## Por que a criatura não pode receber o item: `&"fainted"` (desmaiada ou nula),
## `&"no_energy"` (item de Energia e ela não usa nenhuma), `&"full"` (recurso cheio,
## na Energia todas as reservas) ou `&""` se pode. Para a lista do time desabilitar a linha.
static func target_error(item: ItemData, creature: CreatureData) -> StringName:
	if creature == null or not creature.is_alive():
		return ERROR_FAINTED
	var pools := pools_of(creature, target_of(item))
	if pools.is_empty():
		return ERROR_NO_ENERGY
	for stat in pools:
		if not stat.is_full():
			return &""
	return ERROR_FULL


## Soma `amount` em cada reserva do recurso e devolve o total realmente recuperado.
## Única regra de restaurar, usada no mapa e no combate.
static func restore(creature: CreatureData, target: HealingItemData.Target, amount: int) -> int:
	var healed := 0
	for stat in pools_of(creature, target):
		var before := stat.current_value
		stat.modify(amount)
		healed += stat.current_value - before
	return healed


## Usa o item da pilha na criatura: rola o efeito (1d`magnitude` pelo `rng`, ou o valor
## fixo se não usa dados), limita ao que falta do recurso e tira 1 da bolsa só se recuperou.
## Devolve {used: bool, healed: int}; recusa (item sem efeito, criatura recusada,
## argumento nulo) devolve {false, 0} sem mexer em nada. O rng entra por parâmetro para
## os testes semearem; o jogo usa os dados do mundo.
static func use_on(data: PlayerData, stack: ItemStackData, creature: CreatureData,
		rng: RandomNumberGenerator = Dice.world) -> Dictionary:
	var refused := {"used": false, "healed": 0}
	if data == null or data.inventory == null or stack == null or stack.item == null or creature == null:
		return refused
	if not can_use_outside_combat(stack.item) or target_error(stack.item, creature) != &"":
		return refused
	## Conferido antes de restaurar, para nunca recuperar sem gastar.
	if data.inventory.count_of(stack.item) < 1:
		return refused
	var effect := (stack.item as HealingItemData).effect
	var amount := effect.magnitude
	if effect.uses_dice:
		amount = rng.randi_range(1, maxi(effect.magnitude, 1))
	var healed := restore(creature, target_of(stack.item), maxi(amount, 0))
	if healed <= 0:
		return refused
	data.inventory.remove_item(stack.item, 1)
	GameEvents.inventory_changed.emit()
	return {"used": true, "healed": healed}
