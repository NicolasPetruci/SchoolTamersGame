class_name EquipmentService
extends RefCounted
## Regra do equipamento (Story 5.6): os espaços do aluno e da criatura, as peças
## da Bolsa que servem, equipar, tirar e o bônus. Só static. Quem veste (o
## `holder`) é um StudentData ou um CreatureData; os dois têm `attributes` e
## `equipment`. As recusas devolvem "" ou a chave do motivo, no padrão do Shop.

const EquipmentScript := preload("res://resources/equipment/equipment_data.gd")

const ERR_NOT_YOURS := "EQUIP.ERR_NOT_YOURS"
const ERR_SLOT := "EQUIP.ERR_SLOT"
const ERR_NOT_FIT := "EQUIP.ERR_NOT_FIT"
const ERR_NOT_IN_BAG := "EQUIP.ERR_NOT_IN_BAG"
const ERR_EMPTY := "EQUIP.ERR_EMPTY"

const STUDENT_SLOTS: Array[StringName] = [&"armor", &"main_weapon", &"secondary_weapon", &"accessory_1", &"accessory_2"]
const CREATURE_SLOTS: Array[StringName] = [&"armor", &"main_weapon", &"accessory_1"]


static func slots_of(holder: Resource) -> Array[StringName]:
	if holder is StudentData:
		return STUDENT_SLOTS
	if holder is CreatureData:
		return CREATURE_SLOTS
	return []


## Quem usa as peças de uma lista de espaços (só o aluno tem a arma secundária).
static func wearer_of_slots(slots: Array[StringName]) -> int:
	return EquipmentScript.Wearer.STUDENT if slots.has(&"secondary_weapon") else EquipmentScript.Wearer.CREATURE


## O tipo de peça que entra no espaço; -1 se o espaço não existe.
static func slot_kind(slot: StringName) -> int:
	match slot:
		&"armor":
			return EquipmentScript.Slot.ARMOR
		&"main_weapon":
			return EquipmentScript.Slot.MAIN_WEAPON
		&"secondary_weapon":
			return EquipmentScript.Slot.SECONDARY_WEAPON
		&"accessory_1", &"accessory_2":
			return EquipmentScript.Slot.ACCESSORY
	return -1


static func fits(item: ItemData, wearer: int, slot: StringName) -> bool:
	var piece := item as EquipmentScript
	return piece != null and piece.wearer == wearer and piece.slot == slot_kind(slot)


## A peça vestida no espaço; null se vazio ou se o id não é de equipamento.
static func equipped(holder: Resource, slot: StringName) -> EquipmentScript:
	if holder == null:
		return null
	return _piece(holder.get("equipment").get(slot, &""))


## As peças da Bolsa que servem no espaço de `holder`, sem repetir.
static func candidates(data: PlayerData, holder: Resource, slot: StringName) -> Array[EquipmentScript]:
	var result: Array[EquipmentScript] = []
	if data == null or data.inventory == null or not slots_of(holder).has(slot):
		return result
	var wearer := wearer_of_slots(slots_of(holder))
	for stack in data.inventory.general_items:
		if stack.quantity > 0 and fits(stack.item, wearer, slot) and not result.has(stack.item):
			result.append(stack.item as EquipmentScript)
	return result


## Soma dos bônus das peças de `equipment` no atributo. Id desconhecido vale 0.
static func bonus(equipment: Dictionary, attr: int) -> int:
	var total := 0
	for slot in equipment:
		var piece := _piece(equipment[slot])
		if piece != null:
			total += int(piece.bonuses.get(attr, 0))
	return total


## Atributo base + equipamento, sem teto: o +5 é do atributo, não da soma.
static func attribute_total(holder: Resource, attr: int) -> int:
	var attributes: CombatAttributes = holder.get("attributes")
	return attributes.get_value(attr) + bonus(holder.get("equipment"), attr)


## Veste a peça `item_id` da Bolsa; a que estava no espaço volta para a Bolsa.
## Confere tudo antes de mexer: uma recusa não muda nada.
static func equip(data: PlayerData, holder: Resource, slot: StringName, item_id: StringName) -> String:
	var problem := _holder_error(data, holder, slot)
	if problem != "":
		return problem
	var item: ItemData = null
	for stack in data.inventory.general_items:
		if stack.quantity > 0 and stack.item != null and stack.item.id == item_id:
			item = stack.item
			break
	if item == null:
		return ERR_NOT_IN_BAG
	if not fits(item, wearer_of_slots(slots_of(holder)), slot):
		return ERR_NOT_FIT
	var equipment: Dictionary = holder.get("equipment")
	var previous := _piece(equipment.get(slot, &""))
	data.inventory.remove_item(item)
	equipment[slot] = item_id
	## add_item não olha o max_stack: a peça devolvida nunca se perde.
	if previous != null:
		data.inventory.add_item(previous)
	GameEvents.inventory_changed.emit()
	return ""


## Tira a peça do espaço e a devolve à Bolsa.
static func unequip(data: PlayerData, holder: Resource, slot: StringName) -> String:
	var problem := _holder_error(data, holder, slot)
	if problem != "":
		return problem
	var equipment: Dictionary = holder.get("equipment")
	if not equipment.has(slot):
		return ERR_EMPTY
	var piece := _piece(equipment[slot])
	equipment.erase(slot)
	if piece != null:
		data.inventory.add_item(piece)
	GameEvents.inventory_changed.emit()
	return ""


## Só o aluno e as criaturas do time ou do estábulo do jogador: a confiscada
## está com a escola.
static func _holder_error(data: PlayerData, holder: Resource, slot: StringName) -> String:
	if data == null or data.inventory == null or holder == null:
		return ERR_NOT_YOURS
	var mine: bool = holder == data.student or (holder is CreatureData
			and (data.inventory.tamed_creatures.has(holder) or data.inventory.stable_creatures.has(holder)))
	if not mine:
		return ERR_NOT_YOURS
	return "" if slots_of(holder).has(slot) else ERR_SLOT


static func _piece(id: StringName) -> EquipmentScript:
	if id == &"" or not ContentDB.has_item(id):
		return null
	return ContentDB.item(id) as EquipmentScript
