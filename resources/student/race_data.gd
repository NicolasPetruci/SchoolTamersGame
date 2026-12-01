class_name RaceData
extends Resource
## Raça do aluno (Story 2.1; GDD, Character System). Conteúdo em
## data/races/<id>.tres, lido pelo ContentDB. Toda raça soma +3 e −1:
## os fixos + as escolhas do jogador (Humano escolhe 3 de +1 e 1 de −1; Elfo
## escolhe 1 de −1). Valores [ASSUMPTION] do GDD, a validar em playtest.

@export var id: StringName = &""
## Chave de tradução do nome (ui.csv).
@export var name_key: String = ""
## AttributeType → +n.
@export var fixed_bonuses: Dictionary = {}
## AttributeType → n (positivo; é subtraído).
@export var fixed_penalties: Dictionary = {}
## Quantos +1 o jogador escolhe (atributos diferentes).
@export var choice_plus_count: int = 0
## Quantos −1 o jogador escolhe.
@export var choice_minus_count: int = 0


## Soma dos aumentos (fixos + escolhas); toda raça dá 3.
func total_plus() -> int:
	var total := choice_plus_count
	for v in fixed_bonuses.values():
		total += int(v)
	return total


## Soma das diminuições (fixas + escolhas); toda raça dá 1.
func total_minus() -> int:
	var total := choice_minus_count
	for v in fixed_penalties.values():
		total += int(v)
	return total
