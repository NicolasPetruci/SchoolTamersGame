class_name EcosystemData
extends Resource
## Quem vive escondido no mato de uma região, por período (Story 5.2, FR41/FR42).
## Só ids de espécie: trocar o conteúdo de um id (o bestiário) não quebra save.
## Só dados e consultas puras; o sorteio é do EncounterTable.

## Espécies por grupo (o validador do ContentDB cobra o número).
const GROUP_SIZE := 4

@export var id: StringName = &""
@export var morning: Array[StringName] = []
@export var afternoon: Array[StringName] = []
@export var night: Array[StringName] = []
## Aparecem em qualquer período.
@export var any_time: Array[StringName] = []


## As que podem aparecer no `period` (CalendarState.Period): as dele e as de
## qualquer período. Cópia nova: quem recebe não mexe no dado.
func species_for(period: int) -> Array[StringName]:
	var result: Array[StringName] = []
	match period:
		CalendarState.Period.MANHA:
			result.append_array(morning)
		CalendarState.Period.TARDE:
			result.append_array(afternoon)
		CalendarState.Period.NOITE:
			result.append_array(night)
	result.append_array(any_time)
	return result


func all_species() -> Array[StringName]:
	var result: Array[StringName] = []
	result.append_array(morning)
	result.append_array(afternoon)
	result.append_array(night)
	result.append_array(any_time)
	return result
