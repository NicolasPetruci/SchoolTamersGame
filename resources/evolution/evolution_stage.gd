class_name EvolutionStageData
extends Resource

@export var stage_label: String = ""
@export var min_level: int = 1
@export var species_name: String = ""

## Vazio = mantem os tipos que a criatura ja tinha.
@export var types: Array[CreatureType.Type] = []

## Atributos que ganham +1 ao alcancar este estagio.
@export var attribute_bonuses: Array[CombatAttributes.AttributeType] = []

@export var passive_trait: PassiveTraitData
