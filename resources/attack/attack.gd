class_name AttackData
extends Resource

enum AttackKind { MAGIA, TECNICA }
enum CostType { NENHUM, VIGOR, MANA, KI, USOS, RUNAS, BRUXARIAS, FEITICARIAS }

@export var attack_name: String = ""
@export_multiline var description: String = ""
@export var kind: AttackKind = AttackKind.TECNICA

## Atributo usado para acerto/dano deste ataque.
@export var attribute_used: CombatAttributes.AttributeType = CombatAttributes.AttributeType.COMBATE

@export var cost_type: CostType = CostType.VIGOR
@export var cost_amount: int = 0

## Dano rolado como 1dX (ex: 6 = 1d6) somado ao atributo usado.
@export var damage_dice: int = 6
@export var range_squares: int = 1

## Se marcado, este ataque tem uma tipagem de especie associada: ganha +25% de
## dano se bater com um dos tipos da propria criatura, e sofre a
## vantagem/resistencia/imunidade normal contra os tipos do alvo. Ataque
## basico nunca usa isso (sempre neutro).
@export var has_damage_type: bool = false
@export var damage_type: CreatureType.Type = CreatureType.Type.BESTAS
