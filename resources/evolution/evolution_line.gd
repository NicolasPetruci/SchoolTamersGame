class_name EvolutionLineData
extends Resource

@export var line_name: String = ""

## Em ordem, do estagio 0 (inicial) em diante.
@export var stages: Array[EvolutionStageData] = []

## Indice do estagio correspondente ao nivel dado (o maior min_level <= level).
func stage_index_for_level(level: int) -> int:
	var best := 0
	for i in stages.size():
		if stages[i].min_level <= level:
			best = i
	return best
