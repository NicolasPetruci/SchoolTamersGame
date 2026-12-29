class_name EquipmentData
extends ItemData
## Arma, armadura ou acessório (Story 5.5, FR56): quem usa, em que espaço e o
## bônus de atributo. Só dados e o texto deles; equipar é da Story 5.6. Fica no
## bolso de itens gerais (InventoryData.add_item).

## Valores novos sempre no fim (o número vai para o .tres).
enum Wearer { STUDENT, CREATURE }
enum Slot { ARMOR, MAIN_WEAPON, SECONDARY_WEAPON, ACCESSORY }

@export var wearer := Wearer.STUDENT
@export var slot := Slot.ARMOR
## CombatAttributes.AttributeType -> int (o que soma).
@export var bonuses: Dictionary = {}


## Criatura não tem arma secundária.
static func slot_allowed(who: int, where: int) -> bool:
	return Wearer.values().has(who) and Slot.values().has(where) \
			and not (who == Wearer.CREATURE and where == Slot.SECONDARY_WEAPON)


## "Aluno · Arma principal · Combate +1". Os bônus saem na ordem dos atributos.
func summary() -> String:
	var parts: Array[String] = [
		tr("EQUIP.WEARER_" + String(Wearer.keys()[wearer])),
		tr("EQUIP.SLOT_" + String(Slot.keys()[slot])),
	]
	parts.append(bonus_text())
	return " · ".join(parts)


## Só os bônus, "Combate +1 · Magia +1" (a lista de peças do Caderno).
func bonus_text() -> String:
	var parts: Array[String] = []
	var keys := bonuses.keys()
	keys.sort()
	for attr: int in keys:
		parts.append(tr("EQUIP.BONUS").format({
			"attribute": tr("ATTR." + String(CombatAttributes.AttributeType.keys()[attr])),
			"n": int(bonuses[attr])}))
	return " · ".join(parts)


func detail_text() -> String:
	return "%s\n%s" % [Loc.t(description), summary()]
