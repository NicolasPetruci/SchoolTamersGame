class_name InventoryData
extends Resource

const MAX_TAMED_CREATURES := 3

## 1. Monstros domados (ate 3)
@export var tamed_creatures: Array[CreatureData] = []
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

func _add_to_stack(list: Array[ItemStackData], item: ItemData, quantity: int) -> void:
	for stack in list:
		if stack.item == item:
			stack.quantity += quantity
			return
	var new_stack := ItemStackData.new()
	new_stack.item = item
	new_stack.quantity = quantity
	list.append(new_stack)
