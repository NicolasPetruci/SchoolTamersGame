class_name StudentClassData
extends Resource
## Classe do aluno (Story 2.1; GDD M1): Mago, Espadachim, Curandeiro ou
## Defensor. Conteúdo em data/classes/<id>.tres, lido pelo ContentDB. A skill
## inicial só é descrita aqui; o efeito em combate vem na Story 2.5.

@export var id: StringName = &""
@export var name_key: String = ""
## Id da skill inicial (ex.: &"cura_rapida").
@export var initial_skill: StringName = &""
@export var skill_name_key: String = ""
## Ativa ou Reação.
@export var skill_kind_key: String = ""
## Gatilho / efeito.
@export var skill_effect_key: String = ""
## Custo como no GDD (ex.: 10 Mana): quantidade + chave do recurso.
@export var skill_cost_amount: int = 0
@export var skill_cost_resource_key: String = ""
