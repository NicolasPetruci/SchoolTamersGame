class_name StudentData
extends Resource
## O aluno do jogador (Story 2.1, FR24). Criado na criação do aluno pela
## StudentFactory e guardado em PlayerData.student. Vida/Vigor/Energia e a
## rolagem 1d4 vêm na Story 2.2.

## Valor novo sempre no fim (enum salvo).
enum Ambition { MAIOR_DOMADOR, MILITAR, ESTUDANTE_COMUM }

## Presets provisórios de aparência até a arte do Epic 9 (decisão 2026-11-30).
const APPEARANCE_COUNT := 4

@export var student_name: String = ""
## Preset de aparência (provisório até a arte do Epic 9).
@export var appearance_index: int = 0
@export var race_id: StringName = &""
## Classe fixa: só por set_student_class, uma vez.
@export var student_class_id: StringName = &""
@export var ambition: Ambition = Ambition.ESTUDANTE_COMUM
## Atributos com os bônus de raça aplicados (base 0).
@export var attributes: CombatAttributes = CombatAttributes.new()
## Skills conhecidas (ids); a da classe entra na criação.
@export var known_skills: Array[StringName] = []
@export var level: int = 1

## Recursos próprios do aluno (Story 2.2, FR16), separados das criaturas.
@export var vida: Stat = Stat.new()
@export var vigor: Stat = Stat.new()
## Energia da classe (Mana ou Ki); o tipo em energy_resource_key.
@export var energia: Stat = Stat.new()
@export var energy_resource_key: String = ""
## Pontos de atributo rolados na subida de nível e ainda não distribuídos.
@export var pending_attribute_points: int = 0


## Define a classe uma vez só (classe fixa). Recusa (false) se já houver
## classe ou se o id for vazio.
func set_student_class(class_id: StringName) -> bool:
	if student_class_id != &"" or class_id == &"":
		return false
	student_class_id = class_id
	return true
