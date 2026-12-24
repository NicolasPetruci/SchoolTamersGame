class_name ItemUse
extends RefCounted
## Uso de item fora do combate (Story 4.8, FR55): só os de cura com efeito CURA têm
## efeito no mapa. Só static e sem nó, para a bolsa do Caderno só ler o estado e
## chamar a regra (`systems/` não importa `scenes/`). No combate quem cura é o
## CombatController; aqui o item só é gasto se curou, porque criatura desmaiada volta
## no Dormitório e a vida cheia não precisa de poção.

## Motivos de recusa de `target_error`.
const ERROR_FAINTED := &"fainted"
const ERROR_FULL := &"full"


## Só o item de cura com efeito CURA faz algo fora do combate (buff, geral e chave não).
static func can_use_outside_combat(item: ItemData) -> bool:
	var healing := item as HealingItemData
	return healing != null and healing.effect != null \
			and healing.effect.effect_type == EffectData.EffectType.CURA


## Por que a criatura não pode receber o item: `&"fainted"` (desmaiada ou nula),
## `&"full"` (vida cheia) ou `&""` se pode. Para a lista do time desabilitar a linha.
static func target_error(_item: ItemData, creature: CreatureData) -> StringName:
	if creature == null or not creature.is_alive():
		return ERROR_FAINTED
	if creature.vida.is_full():
		return ERROR_FULL
	return &""


## Usa o item da pilha na criatura: rola o efeito (1d`magnitude` pelo `rng`, ou o valor
## fixo se não usa dados), limita ao que falta da vida e tira 1 da bolsa só se curou.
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
	var effect := (stack.item as HealingItemData).effect
	var amount := effect.magnitude
	if effect.uses_dice:
		amount = rng.randi_range(1, maxi(effect.magnitude, 1))
	var before := creature.vida.current_value
	creature.vida.modify(amount)
	var healed := creature.vida.current_value - before
	if healed <= 0 or not data.inventory.remove_item(stack.item, 1):
		creature.vida.current_value = before
		return refused
	GameEvents.inventory_changed.emit()
	return {"used": true, "healed": healed}
