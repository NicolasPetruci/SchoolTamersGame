class_name DialogueContext
extends RefCounted
## O que as falas podem ler (Story 6.1): os nomes abaixo são as variáveis das
## condições e das marcas {{...}} dos .dialogue. Só leitura: o diálogo não muda o
## jogo, só a fala (FR66). Sem aluno, valores neutros que não quebram.

## Nomes que um .dialogue pode usar (o validador acusa os outros).
const VARIABLES: Array[String] = ["ambicao", "raca", "nome", "nivel"]

const AMBITIONS := {
	StudentData.Ambition.MAIOR_DOMADOR: "domador",
	StudentData.Ambition.MILITAR: "militar",
	StudentData.Ambition.ESTUDANTE_COMUM: "estudante",
}

var _ambition := ""
var _race := ""
var _name := ""
var _level := 1

var ambicao: String:
	get:
		return _ambition
	set(_value):
		pass
var raca: String:
	get:
		return _race
	set(_value):
		pass
var nome: String:
	get:
		return _name
	set(_value):
		pass
var nivel: int:
	get:
		return _level
	set(_value):
		pass


## `level` é o nível de amizade com quem fala (1 até a Story 6.3).
static func from_player(data: PlayerData, level: int = 1) -> DialogueContext:
	var context := DialogueContext.new()
	context._level = level
	var student: StudentData = data.student if data != null else null
	if student != null:
		context._ambition = AMBITIONS.get(student.ambition, "")
		context._race = String(student.race_id)
		context._name = student.student_name.strip_edges()
	if context._name.is_empty():
		context._name = String(TranslationServer.translate("DIALOGUE.NAMELESS"))
	return context


## Troca as marcas {{nome}} etc. num texto cru (fala sem tradução).
func fill(text: String) -> String:
	for variable in VARIABLES:
		text = text.replace("{{%s}}" % variable, str(get(variable)))
	return text
