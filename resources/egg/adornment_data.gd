class_name AdornmentData
extends ItemData
## Adorno de ovo (Story 3.3, FR29): opcional, um por tipo de criatura. É item
## da bolsa (aba Gerais, pelo InventoryData.add_item) e conteúdo do ContentDB
## (data/adornments/<id>.tres). Aplicado ao ovo pelo Hatchery; o efeito de
## atributo e de skill entra no nascimento, o de chocar ao aplicar.
## Valores de cada adorno: [ASSUMPTION], a validar no balanceamento.

## Valor novo sempre no fim (o número vai para o .tres).
enum Kind { ATRIBUTO, SKILL, CHOCAR }

## Igual ao nome do arquivo (o validador confere).
@export var id: StringName = &""
@export var kind: Kind = Kind.ATRIBUTO
## Tipo de criatura do adorno: serve em ovo de espécie com esse tipo (qualquer
## um dos tipos dela — decisão 4 da Story 3.3).
@export var creature_type: CreatureType.Type = CreatureType.Type.BESTAS
## ATRIBUTO: o atributo e quanto soma no nascimento (teto do CombatAttributes).
@export var attribute: CombatAttributes.AttributeType = CombatAttributes.AttributeType.COMBATE
@export var attribute_bonus: int = 1
## SKILL: a habilidade especial com que a criatura nasce (uma cópia).
@export var ability: AbilityData
## CHOCAR: dias a menos ao aplicar, nunca abaixo de 1 dia restante.
@export var hatch_days_cut: int = 1
