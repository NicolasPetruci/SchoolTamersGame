class_name LessonData
extends Resource
## Disciplina da escola (Story 4.5): uma das 20 Áreas do Conhecimento, com o grupo de
## disciplinas, o tipo de atividade e a skill que ela ensina (se houver). O id é
## o nome do arquivo em data/lessons/. As chaves de texto são do ui.csv.

enum Group { MANUAIS, COMUNICATIVAS, ESPIRITUAIS, ESTUDO, ESTRATEGICAS }
enum Activity { QUIZ, TREINO }

const QUESTION_COUNT := 3
## A "A" é sempre a certa no ui.csv; a tela embaralha as respostas.
const ANSWER_SUFFIXES: Array[String] = ["A", "B", "C"]

@export var id: StringName
@export var group: Group = Group.MANUAIS
@export var activity: Activity = Activity.QUIZ
@export var name_key: String
@export var teacher_key: String
## Vazio = a aula só dá XP. Senão, a skill do aluno que esta disciplina ensina.
@export var skill_id: StringName


## Chave da pergunta `number` (1 a QUESTION_COUNT) no ui.csv.
func question_key(number: int) -> String:
	return "LESSON.%s.Q%d" % [String(id).to_upper(), number]


## Chave da resposta `suffix` ("A", "B" ou "C") da pergunta `number`.
func answer_key(number: int, suffix: String) -> String:
	return question_key(number) + "_" + suffix
