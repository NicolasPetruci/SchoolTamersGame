class_name CreatureFactory
extends RefCounted
## Cria criaturas a partir do ContentDB (Story 1.11, arquitetura: Entity
## Patterns). Sempre devolve uma cópia profunda: o modelo da espécie nunca
## muda. Nada de load()/preload() de criatura espalhado.


## Cópia da espécie `id`, no nível `level` (0 ou não maior que o do modelo =
## nível do modelo). Subir de nível passa pelo level_up(): crescimento de
## vida/vigor/energias, pontos de atributo e evolução. Id desconhecido → null.
static func from_species(id: StringName, level: int = 0) -> CreatureData:
	var template: CreatureData = ContentDB.species(id)
	if template == null:
		return null
	var creature: CreatureData = template.duplicate(true)
	creature.species_id = id
	while creature.level < level and creature.level_up():
		pass
	return creature
