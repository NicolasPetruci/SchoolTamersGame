class_name CreatureFactory
extends RefCounted
## Cria criaturas a partir do ContentDB (Story 1.11, arquitetura: Entity
## Patterns). Sempre devolve uma cópia profunda: o modelo da espécie nunca
## muda. Nada de load()/preload() de criatura espalhado.

const NameMatch := preload("res://common/name_match.gd")


## Cópia da espécie `id`, no nível `level` (0 ou não maior que o do modelo =
## nível do modelo). Subir de nível passa pelo level_up(): crescimento de
## vida/vigor/energias, pontos de atributo e evolução. O XP fica no piso do
## nível (XpCurve). Id desconhecido → null.
static func from_species(id: StringName, level: int = 0) -> CreatureData:
	var template: CreatureData = ContentDB.species(id)
	if template == null:
		return null
	var creature: CreatureData = template.duplicate(true)
	creature.species_id = id
	while creature.level < level and creature.level_up():
		pass
	## XP do começo do nível (Story 3.5): não refaz o XP desde 0. O level_up
	## já põe no piso; isto cobre o modelo que nasce acima do Nv 1 (slime Nv 3).
	XpCurve.floor_xp(creature)
	return creature


## Save antigo (Story 2.7): a criatura sem species_id ganha o id da espécie do
## ContentDB que tem a mesma linha de evolução (o mesmo .tres em todos os
## estágios) ou, sem linha, o mesmo nome de espécie (sem contar acento e caixa). Devolve true se preencheu.
## Sem espécie que bata, nada muda (sem sinergia até a migração da Story 4.1).
static func backfill_species_id(creature: CreatureData) -> bool:
	if creature == null or creature.species_id != &"":
		return false
	var line_path := creature.evolution_line.resource_path if creature.evolution_line != null else ""
	for id in ContentDB.species_ids():
		var template: CreatureData = ContentDB.species(id)
		var template_line := template.evolution_line.resource_path if template.evolution_line != null else ""
		var same_line := line_path != "" and line_path == template_line
		var same_species := line_path == "" and template_line == "" and creature.species != "" and NameMatch.same(creature.species, template.species)
		if same_line or same_species:
			creature.species_id = id
			Log.info("content", "Save antigo: '%s' ganhou species_id '%s'" % [creature.creature_name, id])
			return true
	return false
