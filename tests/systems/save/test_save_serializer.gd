extends GdUnitTestSuite
## SaveSerializer (Story 4.1): PlayerData ↔ Dictionary para o save em JSON.
## Só ids e números da instância; conteúdo vem do ContentDB no load.

const A := CombatAttributes.AttributeType


## Um jogo no meio: aluno, time de 2, estábulo, bolsa nas 3 abas, dia 4 e
## ovos na chocadeira.
func _player() -> PlayerData:
	var p := PlayerData.new()
	p.player_name = "Lia"
	p.student = StudentFactory.create("Lia", 2, &"fada", [], [], &"defensor", StudentData.Ambition.MILITAR, {A.SENTIDOS: 1}, 1)
	StudentProgression.ensure_resources(p.student)
	p.student.vida.current_value = 3
	p.student.pending_attribute_points = 2
	var lobo := CreatureFactory.from_species(&"lobo_negro_do_mar", 9)
	lobo.creature_name = "Breu"
	lobo.add_xp(37)
	lobo.vida.current_value = 4
	lobo.apply_attribute_point(A.SENTIDOS)
	var serpente := CreatureFactory.from_species(&"serpente_basilisco")
	serpente.creature_name = "Maré"
	p.inventory.tamed_creatures.append(lobo)
	p.inventory.tamed_creatures.append(serpente)
	var tartaruga := CreatureFactory.from_species(&"tartaruga_de_cristal", 3)
	tartaruga.creature_name = "Pedra"
	p.inventory.stable_creatures.append(tartaruga)
	p.inventory.add_item(ContentDB.item(&"pocao_pequena"), 3)
	p.inventory.add_item(ContentDB.item(&"tocha"))
	p.inventory.add_item(ContentDB.item(&"entalhe_de_bestas"), 2)
	p.calendar.day = 4
	var egg := EggState.new()
	egg.species_id = &"lobo_negro_do_mar"
	egg.days_left = 2
	egg.incubator_type = 1
	egg.adornment_id = &"entalhe_de_bestas"
	p.hatchery.eggs.append(egg)
	p.hatchery.rented_incubators.append(1)
	return p


## Ida e volta pelo texto JSON, como no disco (números voltam float).
func _through_json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))


func test_round_trip_is_stable() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_dict(SaveSerializer.player_to_dict(back)).is_equal(d)


func test_round_trip_keeps_creatures_order_and_combat_numbers() -> void:
	var original := _player()
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.inventory.tamed_creatures.size()).is_equal(2)
	assert_int(back.inventory.stable_creatures.size()).is_equal(1)
	var a: CreatureData = original.inventory.tamed_creatures[0]
	var b: CreatureData = back.inventory.tamed_creatures[0]
	assert_str(b.creature_name).is_equal("Breu")
	assert_str(String(b.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(b.level).is_equal(a.level)
	assert_int(b.current_xp).is_equal(a.current_xp)
	assert_str(b.species).is_equal(a.species)
	assert_array(b.types).is_equal(a.types)
	assert_int(b.attacks.size()).is_equal(a.attacks.size())
	assert_int(b.evolution_stage_index).is_equal(a.evolution_stage_index)
	for attr in A.values():
		assert_int(b.attributes.get_value(attr)).is_equal(a.attributes.get_value(attr))
	assert_int(b.vida.current_value).is_equal(4)
	assert_int(b.vida.max_value).is_equal(a.vida.max_value)
	assert_int(b.vigor.max_value).is_equal(a.vigor.max_value)
	assert_str(back.inventory.tamed_creatures[1].creature_name).is_equal("Maré")
	assert_str(back.inventory.stable_creatures[0].creature_name).is_equal("Pedra")


func test_round_trip_keeps_student_bag_calendar_and_eggs() -> void:
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(_player())))
	assert_str(back.player_name).is_equal("Lia")
	assert_str(back.student.student_name).is_equal("Lia")
	assert_str(String(back.student.race_id)).is_equal("fada")
	assert_str(String(back.student.student_class_id)).is_equal("defensor")
	assert_int(back.student.ambition).is_equal(StudentData.Ambition.MILITAR)
	assert_array(back.student.known_skills).is_equal([&"defesa_rapida"])
	assert_int(back.student.vida.current_value).is_equal(3)
	assert_int(back.student.pending_attribute_points).is_equal(2)
	assert_object(back.inventory.healing_items[0].item).is_same(ContentDB.item(&"pocao_pequena"))
	assert_int(back.inventory.healing_items[0].quantity).is_equal(3)
	assert_object(back.inventory.key_items[0].item).is_same(ContentDB.item(&"tocha"))
	assert_object(back.inventory.general_items[0].item).is_same(ContentDB.item(&"entalhe_de_bestas"))
	assert_int(back.inventory.general_items[0].quantity).is_equal(2)
	assert_int(back.calendar.day).is_equal(4)
	var egg: EggState = back.hatchery.eggs[0]
	assert_str(String(egg.species_id)).is_equal("lobo_negro_do_mar")
	assert_int(egg.days_left).is_equal(2)
	assert_int(egg.incubator_type).is_equal(1)
	assert_str(String(egg.adornment_id)).is_equal("entalhe_de_bestas")
	assert_array(back.hatchery.rented_incubators).is_equal([1])


func test_json_has_only_ids_no_resources() -> void:
	var text := JSON.stringify(SaveSerializer.player_to_dict(_player()))
	assert_str(text).not_contains("res://")
	assert_str(text).not_contains("uid://")
	assert_str(text).not_contains("Resource")
	assert_str(text).contains("\"species_id\":\"lobo_negro_do_mar\"")
	assert_str(text).contains("\"id\":\"pocao_pequena\"")


func test_unknown_ids_are_dropped_not_fatal() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["inventory"]["tamed_creatures"][1]["species_id"] = "especie_sumida"
	d["inventory"]["healing_items"][0]["id"] = "item_sumido"
	d["student"]["known_skills"].append("skill_sumida")
	d["student"]["active_skills"].append("skill_sumida")
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.inventory.tamed_creatures.size()).is_equal(1)
	assert_str(back.inventory.tamed_creatures[0].creature_name).is_equal("Breu")
	assert_array(back.inventory.healing_items).is_empty()
	assert_array(back.student.known_skills).is_equal([&"defesa_rapida"])
	assert_array(back.student.active_skills).is_equal([&"defesa_rapida"])


func test_missing_keys_fall_back_to_defaults() -> void:
	## Save antigo: sem aluno, sem estábulo, sem calendário nem chocadeira,
	## criatura com XP abaixo do piso do nível.
	var lobo := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"lobo_negro_do_mar", 5))
	lobo.erase("birth_adornment_id")
	lobo["current_xp"] = 0
	var d := {"player_name": "Velho", "inventory": {"tamed_creatures": [lobo]}}
	var back := SaveSerializer.player_from_dict(d)
	assert_object(back.student).is_null()
	assert_array(back.inventory.stable_creatures).is_empty()
	assert_array(back.inventory.healing_items).is_empty()
	assert_int(back.calendar.day).is_equal(1)
	assert_array(back.hatchery.eggs).is_empty()
	assert_int(back.inventory.tamed_creatures[0].level).is_equal(5)
	assert_int(back.inventory.tamed_creatures[0].current_xp).is_equal(XpCurve.total_for_level(5))


func test_student_without_resources_gets_the_class_ones() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["student"].erase("vida")
	d["student"].erase("vigor")
	d["student"].erase("energia")
	var back := SaveSerializer.player_from_dict(d)
	assert_int(back.student.vida.max_value).is_greater(0)
	assert_int(back.student.vigor.max_value).is_greater(0)


func test_skill_adornment_is_reapplied_from_birth_adornment_id() -> void:
	var c := CreatureFactory.from_species(&"dragao_do_fim_filhote")
	c.creature_name = "Fagulha"
	c.birth_adornment_id = &"amuleto_draconico"
	c.special_ability = ContentDB.adornment(&"amuleto_draconico").ability.duplicate(true)
	var back := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(c)))
	assert_str(String(back.birth_adornment_id)).is_equal("amuleto_draconico")
	assert_str(back.special_ability.ability_name).is_equal("Sopro Quente")


func test_attribute_adornment_is_not_applied_twice() -> void:
	var c := CreatureFactory.from_species(&"lobo_negro_do_mar")
	c.birth_adornment_id = &"entalhe_de_bestas"
	c.attributes.add_value(A.COMBATE, 1)
	var combate := c.attributes.combate
	var back := SaveSerializer.creature_from_dict(_through_json(SaveSerializer.creature_to_dict(c)))
	assert_int(back.attributes.combate).is_equal(combate)


func test_hatch_records_the_birth_adornment() -> void:
	var state := HatcheryState.new()
	var inv := InventoryData.new()
	inv.tamed_creatures.append(CreatureFactory.from_species(&"serpente_basilisco"))
	var egg := EggState.new()
	egg.species_id = &"dragao_do_fim_filhote"
	egg.days_left = 0
	egg.incubator_type = 0
	egg.adornment_id = &"amuleto_draconico"
	state.eggs.append(egg)
	var born := Hatchery.hatch(state, egg, "Fagulha", inv)
	assert_object(born).is_not_null()
	assert_str(String(born.birth_adornment_id)).is_equal("amuleto_draconico")


func test_actives_survive_and_the_lock_is_not_saved() -> void:
	var s := StudentData.new()
	for id in [&"defesa_rapida", &"ataque_rapido", &"cura_rapida"]:
		s.learn_skill(id)
	var ids: Array[StringName] = [&"cura_rapida"]
	s.set_active_skills(ids)
	s.lock_repertoire(self)
	var back := SaveSerializer.student_from_dict(_through_json(SaveSerializer.student_to_dict(s)))
	assert_array(back.active_skill_ids()).is_equal([&"cura_rapida"])
	assert_bool(back.active_skills_locked).is_false()


# --- Revisão da 4.1 ---

func _log_text() -> String:
	return FileAccess.get_file_as_string(Log._file.get_path_absolute())


func test_wrong_value_types_fall_back_instead_of_crashing() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["player_name"] = null
	d["calendar"]["day"] = {}
	var lobo: Dictionary = d["inventory"]["tamed_creatures"][0]
	lobo["level"] = null
	lobo["current_xp"] = {}
	lobo["creature_name"] = null
	lobo["attributes"]["combate"] = []
	lobo["vida"] = {"max": null, "current": "x"}
	d["inventory"]["healing_items"][0]["quantity"] = null
	d["student"]["level"] = null
	d["hatchery"]["eggs"][0]["days_left"] = null
	var back := SaveSerializer.player_from_dict(d)
	assert_str(back.player_name).is_equal("")
	assert_int(back.calendar.day).is_equal(1)
	var c: CreatureData = back.inventory.tamed_creatures[0]
	assert_str(c.creature_name).is_equal("")
	assert_int(c.level).is_greater_equal(1)
	assert_int(back.inventory.healing_items[0].quantity).is_equal(1)
	assert_int(back.student.level).is_equal(1)
	assert_int(back.hatchery.eggs[0].days_left).is_equal(0)


func test_load_keeps_the_bag_and_hatchery_rules() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	var inv: Dictionary = d["inventory"]
	inv["healing_items"].append({"id": "pocao_pequena", "quantity": 0})
	inv["healing_items"].append({"id": "pocao_pequena", "quantity": -4})
	## Tocha salva na aba errada volta para a dos itens chave.
	inv["key_items"] = []
	inv["general_items"].append({"id": "tocha", "quantity": 1})
	## Time com 4: a quarta vai para o estábulo.
	var extra := SaveSerializer.creature_to_dict(CreatureFactory.from_species(&"slime"))
	extra["creature_name"] = "Quarta"
	inv["tamed_creatures"].append(inv["tamed_creatures"][0].duplicate(true))
	inv["tamed_creatures"].append(extra)
	inv["tamed_creatures"][0]["level"] = 99
	d["student"]["pending_attribute_points"] = -5
	d["hatchery"]["eggs"][0]["days_left"] = -3
	d["hatchery"]["eggs"][0]["incubator_type"] = 77
	d["hatchery"]["rented_incubators"] = [1, 1, 77]
	var back := SaveSerializer.player_from_dict(_through_json(d))
	assert_int(back.inventory.healing_items.size()).is_equal(1)
	assert_int(back.inventory.healing_items[0].quantity).is_equal(3)
	assert_object(back.inventory.key_items[0].item).is_same(ContentDB.item(&"tocha"))
	assert_int(back.inventory.general_items.size()).is_equal(1)
	assert_int(back.inventory.tamed_creatures.size()).is_equal(InventoryData.MAX_TAMED_CREATURES)
	assert_str(back.inventory.stable_creatures.back().creature_name).is_equal("Quarta")
	assert_int(back.inventory.tamed_creatures[0].level).is_equal(CreatureData.MAX_LEVEL)
	assert_int(back.student.pending_attribute_points).is_equal(0)
	assert_int(back.hatchery.eggs[0].days_left).is_equal(0)
	assert_int(back.hatchery.eggs[0].incubator_type).is_equal(EggState.NO_INCUBATOR)
	assert_array(back.hatchery.rented_incubators).is_equal([1])


func test_unknown_class_and_egg_ids_are_warned() -> void:
	var d := SaveSerializer.player_to_dict(_player())
	d["student"]["student_class_id"] = "classe_sumida"
	d["hatchery"]["eggs"][0]["species_id"] = "ovo_sumido"
	d["hatchery"]["eggs"][0]["adornment_id"] = "adorno_sumido"
	var back := SaveSerializer.player_from_dict(_through_json(d))
	var text := _log_text()
	assert_str(text).contains("[WARN][save] Classe 'classe_sumida'")
	assert_str(text).contains("[WARN][save] Ovo de espécie 'ovo_sumido'")
	assert_str(text).contains("[WARN][save] Adorno 'adorno_sumido' do ovo")
	## O ovo fica (o Hatchery recusa chocar com motivo).
	assert_int(back.hatchery.eggs.size()).is_equal(1)


# --- Story 4.2 (T4): período do calendário no save ---

func test_period_round_trip_keeps_day_and_period() -> void:
	var original := _player()
	original.calendar.day = 9
	original.calendar.period = CalendarState.Period.NOITE
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.day).is_equal(9)
	assert_int(back.calendar.period).is_equal(CalendarState.Period.NOITE)


func test_save_without_period_opens_in_the_morning() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_int(back.calendar.day).is_equal(3)
	assert_int(back.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_invalid_period_falls_back_to_morning() -> void:
	for raw in [7, -1, "x", null]:
		var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "period": raw}})
		assert_int(back.calendar.period).is_equal(CalendarState.Period.MANHA)


func test_period_as_json_float_is_read_as_int() -> void:
	## O JSON devolve números como float: 1.0 tem que virar 1 (TARDE).
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "period": 1.0}})
	assert_int(back.calendar.period).is_equal(CalendarState.Period.TARDE)


# --- Story 4.3 (T2): último dia de exploração no save ---

func test_last_exploration_day_round_trip() -> void:
	var original := _player()
	original.calendar.last_exploration_day = 5
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_int(back.calendar.last_exploration_day).is_equal(5)


func test_save_without_last_exploration_day_is_zero() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_int(back.calendar.last_exploration_day).is_equal(0)


func test_invalid_last_exploration_day_falls_back_to_zero() -> void:
	for raw in [-3, "x", null]:
		var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "last_exploration_day": raw}})
		assert_int(back.calendar.last_exploration_day).is_equal(0)


func test_last_exploration_day_as_json_float_is_read_as_int() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3, "last_exploration_day": 5.0}})
	assert_int(back.calendar.last_exploration_day).is_equal(5)


# --- Story 4.4 (T5): beats da história no calendário ---

func test_beat_state_round_trip() -> void:
	var original := _player()
	original.calendar.fired_beats = [&"demo_primeiro_aviso"]
	original.calendar.pending_beats = [&"outro_beat"]
	original.calendar.beat_retry_days = {&"terceiro": 4}
	var back := SaveSerializer.player_from_dict(_through_json(SaveSerializer.player_to_dict(original)))
	assert_array(back.calendar.fired_beats).is_equal([&"demo_primeiro_aviso"])
	assert_array(back.calendar.pending_beats).is_equal([&"outro_beat"])
	assert_int(back.calendar.beat_retry_days.size()).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"terceiro", -1))).is_equal(4)


func test_save_without_beat_keys_opens_empty() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"day": 3}})
	assert_array(back.calendar.fired_beats).is_empty()
	assert_array(back.calendar.pending_beats).is_empty()
	assert_bool(back.calendar.beat_retry_days.is_empty()).is_true()


func test_unknown_beat_ids_are_kept_for_later_content() -> void:
	## O conteúdo pode chegar depois: id que ainda não existe não some do save.
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["id_do_futuro"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"id_do_futuro"])


func test_garbage_beat_keys_are_ignored_without_crashing() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {
		"day": 3,
		"fired_beats": 5,
		"pending_beats": ["ok", 7, null, {"x": 1}],
		"beat_retry_days": {"a": "x", "b": 2.0, "c": null},
	}})
	assert_array(back.calendar.fired_beats).is_empty()
	assert_array(back.calendar.pending_beats).is_equal([&"ok"])
	assert_int(back.calendar.beat_retry_days.size()).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"b", -1))).is_equal(2)


func test_beat_retry_days_as_a_list_is_ignored() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"beat_retry_days": [1, 2]}})
	assert_bool(back.calendar.beat_retry_days.is_empty()).is_true()


func test_duplicate_beat_ids_become_one() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["a", "a"], "pending_beats": ["b", "b"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"a"])
	assert_array(back.calendar.pending_beats).is_equal([&"b"])


func test_beat_in_fired_and_pending_loads_only_as_fired() -> void:
	## Save de outra versão ou editado à mão: o beat visto não pode tocar de novo.
	var back := SaveSerializer.player_from_dict({"calendar": {"fired_beats": ["a", "b"], "pending_beats": ["b", "c"]}})
	assert_array(back.calendar.fired_beats).is_equal([&"a", &"b"])
	assert_array(back.calendar.pending_beats).is_equal([&"c"])


func test_beat_retry_day_below_one_is_discarded() -> void:
	var back := SaveSerializer.player_from_dict({"calendar": {"beat_retry_days": {"zero": 0, "negativo": -3, "um": 1, "quatro": 4.0}}})
	assert_bool(back.calendar.beat_retry_days.has(&"zero")).is_false()
	assert_bool(back.calendar.beat_retry_days.has(&"negativo")).is_false()
	assert_int(int(back.calendar.beat_retry_days.get(&"um", -1))).is_equal(1)
	assert_int(int(back.calendar.beat_retry_days.get(&"quatro", -1))).is_equal(4)
	assert_int(back.calendar.beat_retry_days.size()).is_equal(2)
