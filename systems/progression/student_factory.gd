class_name StudentFactory
extends RefCounted
## Cria o StudentData da criação do aluno: raça e classe pelo ContentDB, bônus
## de raça pelo RaceBonus (2.1), pontos rolados distribuídos e recursos da
## classe (2.2), skill inicial da classe (já ativa, 2.6).


## O aluno pronto, ou null (com erro no log) se algo for inválido.
## `points` é o 1d4 rolado na criação e `distribution` (AttributeType → pontos)
## precisa gastá-los todos, por cima dos bônus de raça.
static func create(student_name: String, appearance_index: int, race_id: StringName, plus_choices: Array, minus_choices: Array, class_id: StringName, ambition: int, distribution: Dictionary, points: int) -> StudentData:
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
	var points_problem := StudentProgression.validate_distribution(student.attributes, distribution, points)
	if points < 1 or points > BalanceConfig.current().student_attribute_die or points_problem != "":
		Log.error("content", "Distribuicao de pontos invalida (%d pontos): %s" % [points, points_problem])
		return null
	StudentProgression.apply_distribution(student.attributes, distribution)
	StudentProgression.apply_class_resources(student, student_class)
	## Aprende pela regra do repertório: a skill inicial já sai ativa (2.6).
	if not student.learn_skill(student_class.initial_skill):
		Log.error("content", "Skill inicial invalida na classe '%s': '%s'" % [class_id, student_class.initial_skill])
		return null
	return student
