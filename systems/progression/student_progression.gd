class_name StudentProgression
extends RefCounted
## Pontos de atributo do aluno (Story 2.2, FR25; GDD [A9]): na criação e a
## cada nível o aluno rola 1d`student_attribute_die` (1d4) e distribui os
## pontos livremente; a classe sugere uma distribuição padrão. Puro: o RNG
## vem de quem chama (no jogo, Dice.world). Crescimento dos recursos por
## nível (Story 4.5, em level_up) e a tela de subir de nível: Epic 4.



## 1d`student_attribute_die` pontos.
static func roll_points(rng: RandomNumberGenerator, config: BalanceConfig = null) -> int:
	if config == null:
		config = BalanceConfig.current()
	return rng.randi_range(1, maxi(1, config.student_attribute_die))


## Sugestão da classe: 1 ponto por atributo, em ciclo pela ordem da classe,
## pulando quem passaria do teto. AttributeType → pontos.
static func suggested_distribution(student_class: StudentClassData, attributes: CombatAttributes, points: int) -> Dictionary:
	var result := {}
	var order := student_class.suggested_attributes
	if order.is_empty():
		return result
	var given := 0
	var stalled := 0
	var i := 0
	while given < points and stalled < order.size():
		var attr := order[i % order.size()]
		i += 1
		if attributes.get_value(attr) + result.get(attr, 0) < CombatAttributes.MAX_VALUE:
			result[attr] = result.get(attr, 0) + 1
			given += 1
			stalled = 0
		else:
			stalled += 1
	return result


## Quantos pontos ainda cabem nos 8 atributos (até o teto).
static func capacity(attributes: CombatAttributes) -> int:
	var room := 0
	for attr in CombatAttributes.AttributeType.values():
		room += maxi(0, CombatAttributes.MAX_VALUE - attributes.get_value(attr))
	return room


## Quantos dos `points` precisam ser gastos: todos, ou só o que cabe. O que
## não cabe se perde (decisão da revisão da 2.2, para nunca travar pontos
## pendentes quando os atributos chegam ao teto).
static func spendable(attributes: CombatAttributes, points: int) -> int:
	return mini(points, capacity(attributes))


## "" se a distribuição gasta exatamente os pontos que cabem (ver spendable)
## sem passar do teto; senão, a chave de tradução do motivo.
static func validate_distribution(attributes: CombatAttributes, distribution: Dictionary, points: int) -> String:
	var valid := CombatAttributes.AttributeType.values()
	var total := 0
	for attr in distribution:
		if not valid.has(attr) or int(distribution[attr]) < 0:
			return "CREATION.ERR_ATTRIBUTE"
		if attributes.get_value(attr) + int(distribution[attr]) > CombatAttributes.MAX_VALUE:
			return "CREATION.ERR_POINTS_OVER"
		total += int(distribution[attr])
	if total > points:
		return "CREATION.ERR_POINTS_TOO_MANY"
	if total < spendable(attributes, points):
		return "CREATION.ERR_POINTS_LEFT"
	return ""


static func apply_distribution(attributes: CombatAttributes, distribution: Dictionary) -> void:
	for attr in distribution:
		attributes.add_value(attr, int(distribution[attr]))


## Sobe 1 nível (até `student_max_level`) e rola os pontos, que ficam em
## pending_attribute_points. Devolve os pontos ganhos (0 no nível máximo).
static func level_up(student: StudentData, rng: RandomNumberGenerator, config: BalanceConfig = null) -> int:
	if config == null:
		config = BalanceConfig.current()
	if student.level >= config.student_max_level:
		return 0
	student.level += 1
	var points := roll_points(rng, config)
	student.pending_attribute_points += points
	## Crescimento por nível (Story 4.5): increase_max soma ao máximo e ao atual.
	if student.vida != null:
		student.vida.increase_max(config.student_vida_per_level)
	if student.vigor != null:
		student.vigor.increase_max(config.student_vigor_per_level)
	if student.energia != null:
		student.energia.increase_max(config.student_energy_per_level)
	return points


## XP total para chegar ao `level` (curva do config; nível 1 custa 0).
static func xp_for_level(level: int, config: BalanceConfig = null) -> int:
	if config == null:
		config = BalanceConfig.current()
	if level <= 1:
		return 0
	return config.student_xp_curve_factor * level * (level - 1)


## Soma XP e sobe os níveis que ela alcança. Devolve {"levels", "points"}: níveis
## ganhos e pontos rolados. No nível máximo o XP trava no piso dele, para não
## guardar excesso que nunca será usado.
static func add_xp(student: StudentData, amount: int, rng: RandomNumberGenerator, config: BalanceConfig = null) -> Dictionary:
	var gained := {"levels": 0, "points": 0}
	if student == null or amount <= 0:
		return gained
	if config == null:
		config = BalanceConfig.current()
	student.current_xp += amount
	while student.level < config.student_max_level and student.current_xp >= xp_for_level(student.level + 1, config):
		gained["points"] += level_up(student, rng, config)
		gained["levels"] += 1
	if student.level >= config.student_max_level:
		student.current_xp = mini(student.current_xp, xp_for_level(config.student_max_level, config))
	return gained


## Aluno salvo sem XP (ou com XP abaixo do nível): sobe o XP até o piso do nível
## atual. true = mexeu.
static func floor_xp(student: StudentData, config: BalanceConfig = null) -> bool:
	if student == null:
		return false
	if config == null:
		config = BalanceConfig.current()
	var floor_value := xp_for_level(student.level, config)
	if student.current_xp >= floor_value:
		return false
	student.current_xp = floor_value
	return true


## Cura Vida, Vigor e Energia até o máximo, sem mexer nos máximos. Não usar
## apply_class_resources para isso: ela volta aos recursos base e apaga o
## crescimento por nível.
static func restore(student: StudentData) -> void:
	if student == null:
		return
	for stat: Stat in [student.vida, student.vigor, student.energia]:
		if stat != null:
			stat.current_value = stat.max_value


## Gasta os pontos pendentes com uma distribuição válida; o que não cabe nos
## atributos (todos no teto) se perde. Sem pontos pendentes, não faz nada.
static func spend_points(student: StudentData, distribution: Dictionary) -> bool:
	if student.pending_attribute_points <= 0:
		return false
	if validate_distribution(student.attributes, distribution, student.pending_attribute_points) != "":
		return false
	apply_distribution(student.attributes, distribution)
	student.pending_attribute_points = 0
	return true


## Aluno salvo antes da Story 2.2 carrega com Vida/Vigor/Energia em 0/0: dá os
## recursos base da classe (cheios) para o painel do combate não mostrar zero
## (Story 2.3). Basta um dos três faltar (nulo ou máximo 0) para reaplicar os
## três, cheios. Não mexe em quem já tem todos. true = preencheu.
static func ensure_resources(student: StudentData) -> bool:
	if student == null or not _missing_resources(student):
		return false
	## Conferido antes do lookup: classe desconhecida num save é aviso, não o
	## erro que o ContentDB registra.
	if not ContentDB.student_class_ids().has(student.student_class_id):
		Log.warn("save", "Aluno sem classe conhecida ('%s'); recursos ficam em 0" % student.student_class_id)
		return false
	var student_class: StudentClassData = ContentDB.student_class(student.student_class_id)
	apply_class_resources(student, student_class)
	## Os recursos base são os do nível 1: um save de nível maior ganha de volta o
	## crescimento dos níveis que já subiu (cheio, como o resto).
	var config := BalanceConfig.current()
	for _gained in maxi(0, student.level - 1):
		student.vida.increase_max(config.student_vida_per_level)
		student.vigor.increase_max(config.student_vigor_per_level)
		student.energia.increase_max(config.student_energy_per_level)
	return true


static func _missing_resources(student: StudentData) -> bool:
	for stat: Stat in [student.vida, student.vigor, student.energia]:
		if stat == null or stat.max_value <= 0:
			return true
	return false


## Recursos base da classe, cheios (nível 1; o crescimento por nível é do level_up, Story 4.5).
static func apply_class_resources(student: StudentData, student_class: StudentClassData) -> void:
	student.vida = Stat.new(student_class.base_vida)
	student.vigor = Stat.new(student_class.base_vigor)
	student.energia = Stat.new(student_class.base_energy)
	student.energy_resource_key = student_class.energy_resource_key
