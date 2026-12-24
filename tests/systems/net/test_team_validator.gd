extends GdUnitTestSuite
## Story 8.2: a conferência do time de PvP (systems/net/team_validator.gd). O que
## os sistemas do jogo produzem passa; o impossível não passa e não derruba nada.

const STUDENT_GEAR := {&"armor": &"colete_de_couro_de_arraia", &"main_weapon": &"arpao_de_pesca",
		&"secondary_weapon": &"broquel_de_concha", &"accessory_1": &"anel_da_mare", &"accessory_2": &"colar_de_buzios"}
const CREATURE_GEAR := {&"armor": &"peitoral_de_escamas", &"main_weapon": &"garras_de_coral", &"accessory_1": &"guizo_de_concha"}


func _student(race: StringName = &"orc", student_class: StringName = &"mago") -> StudentData:
	var plus := [0, 1, 2] if race == &"humano" else []
	var minus := [3] if race in [&"humano", &"elfo"] else []
	return StudentFactory.create("Lia", 1, race, plus, minus, student_class, StudentData.Ambition.MILITAR, {7: 4}, 4)


func _player(creature: CreatureData) -> PlayerData:
	var player := PlayerData.new()
	player.student = _student()
	player.inventory.add_creature(creature)
	return player


## O que a tela manda: o save lido de volta (JSON) e empacotado.
func _packed(player: PlayerData) -> Dictionary:
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveSerializer.player_to_dict(player)))
	return TeamValidator.pack(SaveSerializer.player_from_dict(saved))


func _assert_legit(player: PlayerData, what: String) -> void:
	assert_str(TeamValidator.check(TeamValidator.pack(player))).override_failure_message("recusado: " + what).is_equal("")
	assert_str(TeamValidator.check(_packed(player))).override_failure_message("recusado apos o save: " + what).is_equal("")


## Gasta todos os pontos pendentes no primeiro atributo com vaga.
func _spend(creature: CreatureData, first: int) -> void:
	var tries := 0
	while creature.pending_attribute_points > 0 and tries < 40:
		var attr := (first + tries / 6) % 8
		creature.apply_attribute_point(attr as CombatAttributes.AttributeType)
		tries += 1


func _creature() -> Dictionary:
	return TeamValidator.pack(_player(CreatureFactory.from_species(&"slime", 12)))


# --- Legítimos ---

func test_every_tamable_species_at_every_level() -> void:
	var refused: Array[String] = []
	for id in ContentDB.species_ids():
		if ContentDB.species(id).is_alpha:
			continue
		for level in range(1, CreatureData.MAX_LEVEL + 1):
			var problem := TeamValidator.check(TeamValidator.pack(_player(CreatureFactory.from_species(id, level))))
			if problem != "":
				refused.append("%s %d %s" % [id, level, problem])
	assert_array(refused).is_empty()


func test_grown_by_xp_with_every_point_spent_and_evolved() -> void:
	for id: StringName in StarterEggs.EGG_SPECIES + [&"slime", &"lobo_sombrio", &"fera_vermelha"]:
		for first in 8:
			var creature := CreatureFactory.from_species(id)
			for step in 40:
				creature.add_xp(1234)
				if step % 3 == first % 3:
					_spend(creature, first)
			_spend(creature, first)
			assert_int(creature.level).is_equal(CreatureData.MAX_LEVEL)
			_assert_legit(_player(creature), "%s atributo %d" % [id, first])


func test_hatched_with_attribute_adornments() -> void:
	for adornment_id in ContentDB.adornment_ids():
		var adornment := ContentDB.adornment(adornment_id)
		for species: StringName in StarterEggs.EGG_SPECIES:
			var player := _player(CreatureFactory.from_species(&"slime"))
			var egg := EggFactory.from_species(species)
			if not Hatchery.fits(egg, adornment):
				continue
			Hatchery.add_egg(player.hatchery, egg)
			var type := EggFactory.incubator_type_for(species)
			Hatchery.rent(player.hatchery, type)
			Hatchery.place(player.hatchery, egg, type)
			player.inventory.add_item(adornment)
			assert_str(Hatchery.apply_adornment(player.hatchery, egg, adornment, player.inventory)).is_equal("")
			while not Hatchery.is_ready(egg):
				Hatchery.on_day_advanced(player.hatchery)
			var born := Hatchery.hatch(player.hatchery, egg, "Nino", player.inventory)
			born.add_xp(50000)
			_spend(born, adornment.attribute)
			_assert_legit(player, "%s em %s" % [adornment_id, species])


func test_equipped_and_with_a_scroll() -> void:
	var player := _player(CreatureFactory.from_species(&"dragao_do_fim_filhote", 20))
	var creature := player.inventory.tamed_creatures[0]
	for slot: StringName in CREATURE_GEAR:
		player.inventory.add_item(ContentDB.item(CREATURE_GEAR[slot]))
		assert_str(EquipmentService.equip(player, creature, slot, CREATURE_GEAR[slot])).is_equal("")
	for slot: StringName in STUDENT_GEAR:
		player.inventory.add_item(ContentDB.item(STUDENT_GEAR[slot]))
		assert_str(EquipmentService.equip(player, player.student, slot, STUDENT_GEAR[slot])).is_equal("")
	var scroll := ContentDB.item(&"pergaminho_tubarao_alfa")
	for index in ScrollLearning.attacks_of(scroll).size():
		player.inventory.add_item(scroll)
		var forget := 0 if ScrollLearning.needs_forget(creature) else -1
		assert_str(ScrollLearning.learn(player, scroll, creature, index, forget)).is_equal("")
	_assert_legit(player, "equipado e com pergaminho")
	## Lista cheia: esquece um natural para aprender.
	var other := CreatureFactory.from_species(&"slime", 30)
	while other.attacks.size() < CreatureData.MAX_ATTACKS:
		other.add_attack(other.attacks[0].duplicate(true))
	other.attacks.resize(2)
	var full := _player(other)
	full.inventory.add_item(scroll)
	ScrollLearning.learn(full, scroll, other, 0, -1)
	ScrollLearning._put(other, &"tubarao_alfa", ScrollLearning.attacks_of(scroll)[1], 0)
	_assert_legit(full, "natural esquecido")


func test_three_starters_of_a_new_game_and_save_without_student() -> void:
	var player := PlayerData.new()
	for species: StringName in StarterEggs.EGG_SPECIES.slice(0, 3):
		player.inventory.add_creature(StarterEggs.hatch(species, "Nome"))
	_assert_legit(player, "sem aluno")
	assert_object(TeamValidator.read_student(_packed(player))).is_null()


func test_slime_grown_before_story_3_5_keeps_its_life() -> void:
	var slime := CreatureFactory.from_species(&"slime", 10)
	slime.vida.max_value = 24 + 3 * 7
	slime.vida.current_value = slime.vida.max_value
	_assert_legit(_player(slime), "slime antigo")
	slime.vida.max_value += 1
	assert_str(TeamValidator.check(TeamValidator.pack(_player(slime)))).is_equal(TeamValidator.ERR_RESOURCES)


func test_students_of_every_race_and_class_up_to_the_top() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for race in ContentDB.race_ids():
		for student_class in ContentDB.student_class_ids():
			var player := _player(CreatureFactory.from_species(&"slime"))
			player.student = _student(race, student_class)
			_assert_legit(player, "%s %s nv 1" % [race, student_class])
			StudentProgression.add_xp(player.student, 1000000, rng)
			assert_int(player.student.level).is_equal(BalanceConfig.current().student_max_level)
			for skill in ContentDB.student_skill_ids():
				player.student.learn_skill(skill)
			_assert_legit(player, "%s %s com pontos pendentes" % [race, student_class])
			var points := player.student.pending_attribute_points
			var spend := {}
			for attr in 8:
				var room := CombatAttributes.MAX_VALUE - player.student.attributes.get_value(attr)
				var used := mini(room, points)
				if used > 0:
					spend[attr] = used
					points -= used
			assert_bool(StudentProgression.spend_points(player.student, spend)).is_true()
			_assert_legit(player, "%s %s distribuido" % [race, student_class])


# --- Impossíveis ---

func _expect(team: Variant, reason: String, what: String) -> void:
	assert_str(TeamValidator.check(team)).override_failure_message(what).is_equal(reason)


func _with(path: Array, value: Variant) -> Dictionary:
	var team := _creature()
	var node: Variant = team
	for key: Variant in path.slice(0, -1):
		node = node[key]
	node[path[-1]] = value
	return team


func test_impossible_creatures_are_refused_with_the_reason() -> void:
	var c := ["creatures", 0]
	var cases := [
		[["species_id"], "dragao_de_ouro", TeamValidator.ERR_SPECIES],
		[["species_id"], "tubarao_alfa", TeamValidator.ERR_SPECIES],
		[["level"], 31, TeamValidator.ERR_LEVEL],
		[["level"], 0, TeamValidator.ERR_LEVEL],
		[["level"], 12.5, TeamValidator.ERR_LEVEL],
		## XP que subiria de nível ao montar.
		[["current_xp"], 999999, TeamValidator.ERR_LEVEL],
		[["attributes", "magia"], 6, TeamValidator.ERR_ATTRIBUTES],
		[["pending_attribute_points"], 6, TeamValidator.ERR_ATTRIBUTES],
		[["vida", "max"], 9999, TeamValidator.ERR_RESOURCES],
		[["vida", "max"], 0, TeamValidator.ERR_RESOURCES],
		[["vigor", "max"], 200, TeamValidator.ERR_RESOURCES],
		[["energia", "mana", "max"], 500, TeamValidator.ERR_RESOURCES],
		[["energia", "ki", "max"], 1, TeamValidator.ERR_RESOURCES],
		[["equipment"], {"armor": "arpao_de_pesca"}, TeamValidator.ERR_EQUIPMENT],
		[["equipment"], {"secondary_weapon": "garras_de_coral"}, TeamValidator.ERR_EQUIPMENT],
		[["equipment"], {"armor": "nada"}, TeamValidator.ERR_EQUIPMENT],
		[["learned_attacks"], [{"species": "slime", "attack": "Bola de Lodo"}], TeamValidator.ERR_ATTACKS],
		[["learned_attacks"], [{"species": "tubarao_alfa", "attack": "Nada"}], TeamValidator.ERR_ATTACKS],
		[["forgotten_attacks"], ["Bola de Lodo", "Explosão Ácida"], TeamValidator.ERR_ATTACKS],
	]
	for case: Array in cases:
		_expect(_with(c + case[0], case[1]), case[2], str(case[0]) + " " + str(case[1]))
	## Atributos somados além dos pontos que o nível deu.
	var team := _creature()
	for key in SaveSerializer.ATTRIBUTE_KEYS:
		team.creatures[0].attributes[key] = 5
	_expect(team, TeamValidator.ERR_ATTRIBUTES, "todos no teto")


func test_impossible_students_are_refused() -> void:
	var cases := [
		[["race_id"], "vampiro", TeamValidator.ERR_STUDENT],
		[["level"], 99, TeamValidator.ERR_STUDENT],
		[["ambition"], 9, TeamValidator.ERR_STUDENT],
		[["attributes", "combate"], 50, TeamValidator.ERR_ATTRIBUTES],
		[["pending_attribute_points"], 100, TeamValidator.ERR_ATTRIBUTES],
		[["vida", "max"], 999, TeamValidator.ERR_RESOURCES],
		[["known_skills"], ["bola_de_fogo"], TeamValidator.ERR_SKILLS],
		[["active_skills"], ["cura_rapida"], TeamValidator.ERR_SKILLS],
		[["known_skills"], ["atrapalhar", "atrapalhar"], TeamValidator.ERR_SKILLS],
		[["equipment"], {"armor": "peitoral_de_escamas"}, TeamValidator.ERR_EQUIPMENT],
	]
	for case: Array in cases:
		_expect(_with(["student"] + case[0], case[1]), case[2], str(case[0]) + " " + str(case[1]))


## Troca cada valor do time por lixo: nunca pode estourar, e quase sempre recusa.
func test_hostile_input_never_breaks_the_host() -> void:
	var deep := {}
	var node := deep
	for i in 200:
		node["a"] = {}
		node = node["a"]
	var big := {}
	for i in 5000:
		big[i] = i
	var junk: Array = [null, true, -1, 9223372036854775807, -9223372036854775807, 1e300, -1e300, NAN, INF, "", "x".repeat(100000),
			[], [1, 2, 3, 4, 5, 6, 7, 8, 9], {}, deep, big, Vector2.ZERO, &"slime", PackedByteArray([1])]
	for value: Variant in junk:
		TeamValidator.check(value)
	var base := _creature()
	for value: Variant in junk:
		for key: String in base:
			var team := base.duplicate(true)
			team[key] = value
			TeamValidator.check(team)
		for key: String in base.creatures[0]:
			var team := base.duplicate(true)
			team.creatures[0][key] = value
			TeamValidator.check(team)
			team = base.duplicate(true)
			team.creatures[0]["equipment"] = {value: value}
			team.creatures[0]["learned_attacks"] = [value, {"species": value, "attack": value}]
			team.creatures[0]["forgotten_attacks"] = [value]
			TeamValidator.check(team)
		for key: String in base.student:
			var team := base.duplicate(true)
			team.student[key] = value
			TeamValidator.check(team)
		for key in ["max", "current"]:
			var team := base.duplicate(true)
			team.creatures[0].vida[key] = value
			TeamValidator.check(team)
	assert_str(TeamValidator.check({"creatures": [], "student": {}})).is_equal(TeamValidator.ERR_SHAPE)
	assert_str(TeamValidator.check({"creatures": [1, 2, 3, 4], "student": {}})).is_equal(TeamValidator.ERR_SHAPE)


func test_every_reason_has_text() -> void:
	for key in TeamValidator.ERRORS:
		assert_str(tr(key)).is_not_equal(key)
