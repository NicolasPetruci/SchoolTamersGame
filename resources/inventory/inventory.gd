class_name InventoryData
extends Resource

const MAX_TAMED_CREATURES := 3

## 1. Monstros domados: o time (ate 3)
@export var tamed_creatures: Array[CreatureData] = []
## Criaturas guardadas no estábulo (Story 3.4), na ordem em que entraram. Sem
## limite por enquanto. Save antigo (sem o campo) abre com o estábulo vazio.
@export var stable_creatures: Array[CreatureData] = []
## Criaturas confiscadas pela escola (Story 4.6), fora do time e do estábulo, na
## ordem em que foram recolhidas. Save antigo (sem o campo) abre sem nenhuma.
@export var seized_creatures: Array[CreatureData] = []
## 2. Itens de cura
@export var healing_items: Array[ItemStackData] = []
## 3. Itens gerais
@export var general_items: Array[ItemStackData] = []
## 4. Itens chave
@export var key_items: Array[ItemStackData] = []

func add_creature(creature: CreatureData) -> bool:
	if tamed_creatures.size() >= MAX_TAMED_CREATURES:
		return false
	tamed_creatures.append(creature)
	return true

func remove_creature(creature: CreatureData) -> void:
	tamed_creatures.erase(creature)

func add_item(item: ItemData, quantity: int = 1) -> void:
	if item is HealingItemData:
		_add_to_stack(healing_items, item, quantity)
	elif item is KeyItemData:
		_add_to_stack(key_items, item, quantity)
	else:
		_add_to_stack(general_items, item, quantity)

## Tira `quantity` do item (a pilha vazia sai). false se não houver o bastante.
func remove_item(item: ItemData, quantity: int = 1) -> bool:
	if item == null or quantity <= 0:
		return false
	for list in [healing_items, general_items, key_items]:
		for stack in list:
			## Pilha do item sem o bastante (ex.: vazia num save antigo): tenta a
			## próxima, para a remoção bater com o count_of (revisão da 3.3).
			if stack.item == item and stack.quantity >= quantity:
				stack.quantity -= quantity
				if stack.quantity <= 0:
					list.erase(stack)
				return true
	return false

## Quantos do item há na bolsa (0 se nenhum).
func count_of(item: ItemData) -> int:
	if item == null:
		return 0
	var total := 0
	for list in [healing_items, general_items, key_items]:
		for stack in list:
			if stack.item == item:
				total += stack.quantity
	return total

func _add_to_stack(list: Array[ItemStackData], item: ItemData, quantity: int) -> void:
	for stack in list:
		if stack.item == item:
			stack.quantity += quantity
			return
	var new_stack := ItemStackData.new()
	new_stack.item = item
	new_stack.quantity = quantity
	list.append(new_stack)
