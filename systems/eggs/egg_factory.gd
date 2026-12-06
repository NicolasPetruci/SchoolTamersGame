class_name EggFactory
extends RefCounted
## Fábrica de ovos (Story 3.2; game-architecture.md, "EggFactory.from_species").
## O ovo vem do hatch_days da espécie no ContentDB, nunca escrito à mão.


## Ovo novo, fora da incubadora. null para espécie desconhecida ou sem ovo
## (hatch_days = 0, como as selvagens).
static func from_species(species_id: StringName) -> EggState:
	var template: CreatureData = ContentDB.species(species_id)
	if template == null or template.hatch_days <= 0:
		return null
	var egg := EggState.new()
	egg.species_id = species_id
	egg.days_left = template.hatch_days
	egg.incubator_type = EggState.NO_INCUBATOR
	return egg


## A incubadora que a espécie usa: o 1º dos tipos dela (FR28: uma por tipo).
## -1 para espécie desconhecida ou sem tipo.
static func incubator_type_for(species_id: StringName) -> int:
	var template: CreatureData = ContentDB.species(species_id)
	if template == null or template.types.is_empty():
		return -1
	return int(template.types[0])
