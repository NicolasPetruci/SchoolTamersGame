class_name StudentFactory
extends RefCounted
## Cria o StudentData da criação do aluno (Story 2.1): raça e classe pelo
## ContentDB, bônus de raça pelo RaceBonus, skill inicial da classe.


## O aluno pronto, ou null (com erro no log) se algo for inválido.
static func create(student_name: String, appearance_index: int, race_id: StringName, plus_choices: Array, minus_choices: Array, class_id: StringName, ambition: int) -> StudentData:
	var clean_name := student_name.strip_edges()
	if clean_name.is_empty():
		Log.error("content", "Aluno sem nome")
		return null
	if not StudentData.Ambition.values().has(ambition):
		Log.error("content", "Ambicao invalida: %d" % ambition)
		return null
	if appearance_index < 0 or appearance_index >= StudentData.APPEARANCE_COUNT:
		Log.error("content", "Aparencia invalida: %d" % appearance_index)
		return null
	var race: RaceData = ContentDB.race(race_id)
	var student_class: StudentClassData = ContentDB.student_class(class_id)
	if race == null or student_class == null:
		return null
	var problem := RaceBonus.validate(race, plus_choices, minus_choices)
	if problem != "":
		Log.error("content", "Escolhas de raca invalidas para '%s': %s" % [race_id, problem])
		return null

	var student := StudentData.new()
	student.student_name = clean_name
	student.appearance_index = appearance_index
	student.race_id = race_id
	student.set_student_class(class_id)
	student.ambition = ambition as StudentData.Ambition
	student.attributes = CombatAttributes.new()
	RaceBonus.apply(student.attributes, RaceBonus.deltas(race, plus_choices, minus_choices))
	student.known_skills.append(student_class.initial_skill)
	return student
